# Verifie qu'une sauvegarde est RESTAURABLE : la restaure dans une base temporaire, compare le nombre de lignes
# des tables principales avec la base en service, puis supprime la base temporaire.
# Une sauvegarde jamais restauree n'est pas une sauvegarde. A lancer apres chaque changement important, et au moins une fois par mois.
# Usage : .\scripts\restauration-test.ps1 [-Fichier chemin.dump]   (par defaut : la plus recente de storage\backups)
param(
    [string]$Fichier,
    [string]$Pg = 'C:\Program Files\PostgreSQL\17\bin'
)
$ErrorActionPreference = 'Stop'

if (-not $Fichier) {
    $dernier = Get-ChildItem (Join-Path $PSScriptRoot '..\storage\backups') -Filter 'afristock-*.dump' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $dernier) { throw 'Aucune sauvegarde trouvee : lancez d''abord .\scripts\sauvegarde.ps1' }
    $Fichier = $dernier.FullName
}

$env_ = @{}
Get-Content (Join-Path $PSScriptRoot '..\.env') | Where-Object { $_ -match '^\s*DB_\w+=' } | ForEach-Object {
    $k, $v = $_ -split '=', 2
    $env_[$k.Trim()] = $v.Trim().Trim('"')
}
$env:PGPASSWORD = $env_['DB_PASSWORD']
$h = $env_['DB_HOST']; $p = $env_['DB_PORT']; $u = $env_['DB_USERNAME']
$source = $env_['DB_DATABASE']
$temp = 'afristock_restauration_test'
$psql = Join-Path $Pg 'psql.exe'

function Sql([string]$base, [string]$requete) {
    $r = & $psql -h $h -p $p -U $u -d $base -t -A -c $requete
    if ($LASTEXITCODE -ne 0) { throw "Requete SQL echouee sur $base" }
    return ($r -join '').Trim()
}

Write-Host "Restauration de $Fichier dans la base temporaire $temp ..."
Sql 'postgres' "DROP DATABASE IF EXISTS $temp" | Out-Null
Sql 'postgres' "CREATE DATABASE $temp" | Out-Null
try {
    & (Join-Path $Pg 'pg_restore.exe') -h $h -p $p -U $u -d $temp --no-owner $Fichier
    if ($LASTEXITCODE -ne 0) { throw "pg_restore a echoue (code $LASTEXITCODE)" }

    $ok = $true
    foreach ($table in 'entreprises', 'users', 'produits', 'ventes', 'lignes_vente', 'paiements', 'clients', 'dettes', 'remboursements', 'mouvements_stock', 'migrations') {
        $restaure = [int](Sql $temp "SELECT COUNT(*) FROM $table")
        $origine = [int](Sql $source "SELECT COUNT(*) FROM $table")
        $etat = if ($restaure -le $origine -and $restaure -gt 0 -or ($restaure -eq 0 -and $origine -eq 0)) { 'OK' } else { 'ECART' }
        # La base en service a pu recevoir des donnees depuis la sauvegarde : le restaure ne doit jamais depasser l'origine.
        if ($etat -ne 'OK') { $ok = $false }
        Write-Host ("  {0,-18} restaure={1,-6} en service={2,-6} {3}" -f $table, $restaure, $origine, $etat)
    }
    if (-not $ok) { throw 'Echec : la restauration ne correspond pas a la base en service' }
    Write-Host 'Restauration verifiee : la sauvegarde est exploitable.' -ForegroundColor Green
}
finally {
    Sql 'postgres' "DROP DATABASE IF EXISTS $temp" | Out-Null
}
