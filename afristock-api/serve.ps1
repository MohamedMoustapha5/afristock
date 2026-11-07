# Lance l'API AfriStock en développement (Windows / WAMP).
# - ajoute PostgreSQL au PATH pour que pdo_pgsql se charge ;
# - démarre PHP sans Xdebug : avec Xdebug + opcache + intl + pgsql, PHP 8.4.27 (WAMP) plante sur
#   « CarbonPeriod::getIterator() must be compatible with DatePeriod::getIterator() ».
# Usage :  .\serve.ps1            (port 8080)   |   .\serve.ps1 -Port 8090
# Le port 8000 est volontairement évité : un autre projet Laravel l'utilise sur ce PC.
param([int]$Port = 8080, [string]$Php = 'C:\wamp64\bin\php\php8.4.27\php.exe', [string]$Pg = 'C:\Program Files\PostgreSQL\17\bin')

# Un autre serveur sur ce port répondrait à la place d'AfriStock sans que rien ne le signale.
# On tente de se connecter a 127.0.0.1:port, comme le fera l'application. Les listes de ports
# (Get-NetTCPConnection, GetActiveTcpListeners) sont incompletes sur ce PC, et un essai de liaison
# reussirait quand meme sur 0.0.0.0 a cote d'un serveur lie a 127.0.0.1.
$sonde = New-Object System.Net.Sockets.TcpClient
try { $occupe = $sonde.ConnectAsync('127.0.0.1', $Port).Wait(700) -and $sonde.Connected } catch { $occupe = $false } finally { $sonde.Dispose() }
if ($occupe) {
    # Messages sans accents : PowerShell 5.1 lit mal les scripts UTF-8 sans BOM.
    Write-Host "Le port $Port est deja utilise par un autre programme. Relancez avec un autre port : .\serve.ps1 -Port 8090" -ForegroundColor Red
    exit 1
}

$env:PATH = "$Pg;$env:PATH"
$ini = Join-Path $PSScriptRoot 'storage\php-dev.ini'
Get-Content (Join-Path (Split-Path $Php) 'php.ini') |
    Where-Object { $_ -notmatch '^\s*zend_extension.*xdebug' } |
    Set-Content $ini

Write-Host "AfriStock API : http://127.0.0.1:$Port/api/v1/ping  (Ctrl+C pour arreter)"
$public = Join-Path $PSScriptRoot 'public'
Set-Location $public  # le routeur de Laravel charge index.php depuis le dossier courant
& $Php -c $ini -S "0.0.0.0:$Port" -t $public (Join-Path $PSScriptRoot 'vendor\laravel\framework\src\Illuminate\Foundation\resources\server.php')
