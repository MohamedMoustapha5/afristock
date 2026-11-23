<#
.SYNOPSIS
  Construit AfriStock pour une ou plusieurs plateformes, depuis Windows, et prépare les fichiers à distribuer.

.EXAMPLE
  .\scripts\build.ps1 -Cible windows -ApiUrl https://api.votre-domaine.com/api/v1   # installateur AfriStock-Setup-x.y.z.exe
  .\scripts\build.ps1 -Cible all -ApiUrl https://api.votre-domaine.com/api/v1
  .\scripts\build.ps1 -Cible web -Essai          # essai local : vise l'API du PC (127.0.0.1:8080)

.NOTES
  Cibles possibles depuis Windows : web, windows, apk, aab, all (= web + windows + apk + aab).
  Linux (.deb) et iOS ne se construisent PAS sous Windows : voir .github/workflows/build.yml et docs/BUILD.md.
  Résultats dans le dossier « dist » (non versionné) :
    AfriStock-Setup-<version>.exe   installateur Windows (Inno Setup requis : winget install JRSoftware.InnoSetup)
    AfriStock-<version>.apk         Android, à installer directement sur un téléphone
    AfriStock-<version>.aab         Android, pour Google Play
    web\                            site à déposer sur un serveur HTTPS
    windows\                        application Windows sans installation (dossier complet à copier)
#>
param(
    [Parameter(Mandatory)][ValidateSet('web', 'windows', 'apk', 'aab', 'all')][string]$Cible,
    # Adresse HTTPS de l'API de production. Obligatoire, sauf avec -Essai.
    [string]$ApiUrl,
    # Autorise un build sans adresse d'API : l'application visera alors le PC (127.0.0.1:8080), inutilisable chez un client.
    [switch]$Essai,
    # Joue les tests et l'analyse avant de construire.
    [switch]$Verifier
)

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot)

if (-not $ApiUrl -and -not $Essai) {
    throw "Indiquez -ApiUrl https://api.votre-domaine.com/api/v1 (sans cela, l'application construite viserait votre PC et ne marcherait chez personne). Pour un simple essai local, ajoutez -Essai."
}
if ($ApiUrl -and $ApiUrl -notmatch '^https://' -and -not $Essai) {
    throw "L'adresse de l'API doit commencer par https:// (Android et les navigateurs refusent le HTTP simple en production). Reçu : $ApiUrl"
}

$defines = @()
if ($ApiUrl) { $defines += "--dart-define=API_URL=$ApiUrl" }

$version = (Select-String -Path pubspec.yaml -Pattern '^version:\s*(\d+\.\d+\.\d+)').Matches[0].Groups[1].Value

function Executer([string]$Titre, [scriptblock]$Commande) {
    Write-Host "`n=== $Titre ===" -ForegroundColor Cyan
    # Out-Host : la sortie de Flutter s'affiche toujours (sinon l'erreur serait invisible dans un tube ou un journal).
    & $Commande | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "Échec : $Titre (code $LASTEXITCODE)" }
}

if ($Verifier) {
    Executer 'Analyse' { flutter analyze }
    Executer 'Tests' { flutter test }
}

$dist = Join-Path (Get-Location) 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null
$cibles = if ($Cible -eq 'all') { 'web', 'windows', 'apk', 'aab' } else { @($Cible) }

foreach ($c in $cibles) {
    switch ($c) {
        'web' {
            Executer 'Web' { flutter build web --release @defines }
            $sortie = Join-Path $dist 'web'
            if (Test-Path $sortie) { Remove-Item $sortie -Recurse -Force }
            Copy-Item 'build\web' $sortie -Recurse
        }
        'windows' {
            Executer 'Windows' { flutter build windows --release @defines }
            $sortie = Join-Path $dist 'windows'
            if (Test-Path $sortie) { Remove-Item $sortie -Recurse -Force }
            Copy-Item 'build\windows\x64\runner\Release' $sortie -Recurse
            Write-Host "`n=== Installateur Windows ===" -ForegroundColor Cyan
            & (Join-Path $PSScriptRoot 'installateur-windows.ps1') -Source $sortie -Sortie $dist
        }
        'apk' {
            Executer 'APK Android' { flutter build apk --release @defines }
            Copy-Item 'build\app\outputs\flutter-apk\app-release.apk' (Join-Path $dist "AfriStock-$version.apk") -Force
        }
        'aab' {
            Executer 'Bundle Android (Google Play)' { flutter build appbundle --release @defines }
            Copy-Item 'build\app\outputs\bundle\release\app-release.aab' (Join-Path $dist "AfriStock-$version.aab") -Force
        }
    }
}

Write-Host "`nTerminé. Fichiers dans : $dist" -ForegroundColor Green
Get-ChildItem $dist -File | ForEach-Object { Write-Host ("  {0}  ({1} Mo)" -f $_.Name, [math]::Round($_.Length / 1MB, 1)) }
if (-not $ApiUrl) {
    Write-Host "Attention : build d'ESSAI, l'application vise l'API de ce PC (127.0.0.1:8080). Ne pas distribuer." -ForegroundColor Yellow
}
if (-not (Test-Path 'android\key.properties') -and ($cibles -contains 'apk' -or $cibles -contains 'aab')) {
    Write-Host "Attention : android\key.properties est absent, l'APK/AAB est signé avec la clé de TEST (refusé par Google Play). Voir docs\BUILD.md." -ForegroundColor Yellow
}
