# Sauvegarde de la base PostgreSQL d'AfriStock (format compressé pg_dump, restaurable avec pg_restore).
# Usage : .\scripts\sauvegarde.ps1 [-Dossier D:\sauvegardes] [-Garder 14]
# À planifier chaque nuit (Planificateur de tâches Windows ou cron) ET à copier hors du serveur.
# Les messages n'ont volontairement pas d'accents : PowerShell 5.1 lit mal les scripts UTF-8 sans BOM.
param(
    [string]$Dossier = (Join-Path $PSScriptRoot '..\storage\backups'),
    [int]$Garder = 14,
    [string]$Pg = 'C:\Program Files\PostgreSQL\17\bin'
)
$ErrorActionPreference = 'Stop'

$env_ = @{}
Get-Content (Join-Path $PSScriptRoot '..\.env') | Where-Object { $_ -match '^\s*DB_\w+=' } | ForEach-Object {
    $k, $v = $_ -split '=', 2
    $env_[$k.Trim()] = $v.Trim().Trim('"')
}
foreach ($cle in 'DB_HOST', 'DB_PORT', 'DB_DATABASE', 'DB_USERNAME', 'DB_PASSWORD') {
    if (-not $env_.ContainsKey($cle)) { throw "Variable $cle absente de .env" }
}

New-Item -ItemType Directory -Force -Path $Dossier | Out-Null
$fichier = Join-Path $Dossier ("afristock-{0}.dump" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))

$env:PGPASSWORD = $env_['DB_PASSWORD']
& (Join-Path $Pg 'pg_dump.exe') -h $env_['DB_HOST'] -p $env_['DB_PORT'] -U $env_['DB_USERNAME'] -d $env_['DB_DATABASE'] -Fc --no-owner -f $fichier
if ($LASTEXITCODE -ne 0) { Remove-Item $fichier -ErrorAction SilentlyContinue; throw "pg_dump a echoue (code $LASTEXITCODE)" }

$taille = [math]::Round((Get-Item $fichier).Length / 1KB)
Write-Host "Sauvegarde creee : $fichier ($taille Ko)"

# Rotation : on garde les N plus recentes.
Get-ChildItem $Dossier -Filter 'afristock-*.dump' | Sort-Object LastWriteTime -Descending | Select-Object -Skip $Garder | ForEach-Object {
    Write-Host "Ancienne sauvegarde supprimee : $($_.Name)"
    $_ | Remove-Item
}
