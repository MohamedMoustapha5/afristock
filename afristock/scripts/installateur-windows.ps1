<#
.SYNOPSIS
  Fabrique l'installateur Windows « AfriStock-Setup-<version>.exe » à partir du build Release de Flutter.

.DESCRIPTION
  1. Ajoute au dossier les bibliothèques Visual C++ dont l'application a besoin (msvcp140.dll, vcruntime140*.dll) :
     sans elles, AfriStock ne démarre pas sur un PC où elles ne sont pas déjà installées.
     Microsoft autorise cette distribution « à côté de l'application ».
  2. Compile installer\windows\afristock.iss avec Inno Setup (ISCC.exe).

  Utilisé par scripts\build.ps1 (cible windows) et par le workflow GitHub.

.EXAMPLE
  .\scripts\installateur-windows.ps1 -Source build\windows\x64\runner\Release -Sortie dist
#>
param(
    [Parameter(Mandatory)][string]$Source,
    [Parameter(Mandatory)][string]$Sortie
)

$ErrorActionPreference = 'Stop'
$racine = Split-Path $PSScriptRoot
$Source = (Resolve-Path $Source).Path
New-Item -ItemType Directory -Force $Sortie | Out-Null
$Sortie = (Resolve-Path $Sortie).Path
$iconSource = Join-Path $racine 'windows\runner\resources\app_icon.ico'
if (-not (Test-Path $iconSource)) { throw "Icône Windows introuvable : $iconSource" }

# Version lue dans pubspec.yaml : « 1.0.0+3 » → version 1.0.0, version de fichier 1.0.0.3.
$ligne = Select-String -Path (Join-Path $racine 'pubspec.yaml') -Pattern '^version:\s*(\d+\.\d+\.\d+)(?:\+(\d+))?' | Select-Object -First 1
if (-not $ligne) { throw "Version introuvable dans pubspec.yaml" }
$version = $ligne.Matches[0].Groups[1].Value
$build = if ($ligne.Matches[0].Groups[2].Success) { $ligne.Matches[0].Groups[2].Value } else { '0' }

# 1. Bibliothèques Visual C++ (fournies avec Visual Studio, dossier « Redist »).
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path $vswhere)) { throw "vswhere.exe introuvable : Visual Studio (Développement Desktop en C++) est nécessaire." }
$vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
$crt = Get-ChildItem (Join-Path $vs 'VC\Redist\MSVC') -Directory |
    Where-Object { $_.Name -match '^\d' } | Sort-Object { [version]$_.Name } -Descending |
    ForEach-Object { Get-ChildItem (Join-Path $_.FullName 'x64') -Directory -Filter 'Microsoft.VC14*.CRT' -ErrorAction SilentlyContinue } |
    Select-Object -First 1
if (-not $crt) { throw "Bibliothèques Visual C++ (Microsoft.VC14*.CRT) introuvables dans $vs" }
Copy-Item (Join-Path $crt.FullName '*.dll') $Source -Force
Write-Host "Bibliothèques Visual C++ ajoutées depuis $($crt.FullName)"

# 2. Inno Setup.
$iscc = @(
    (Get-Command ISCC.exe -ErrorAction SilentlyContinue).Source,
    (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
    (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $iscc) { throw "Inno Setup introuvable. Installez-le : winget install JRSoftware.InnoSetup" }

& $iscc /Q "/DVersionApp=$version" "/DVersionFichier=$version.$build" "/DSource=$Source" "/DIconSource=$iconSource" "/DSortie=$Sortie" (Join-Path $racine 'installer\windows\afristock.iss') | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Échec d'Inno Setup (code $LASTEXITCODE)" }

$setup = Join-Path $Sortie "AfriStock-Setup-$version.exe"
Write-Host "Installateur : $setup ($([math]::Round((Get-Item $setup).Length / 1MB, 1)) Mo)" -ForegroundColor Green
