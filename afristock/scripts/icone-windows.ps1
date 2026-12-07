<#
.SYNOPSIS
  Fabrique l'icône Windows avec des coins arrondis et transparents (windows\runner\resources\app_icon.ico)
  à partir de l'icône de l'application (web\icons\Icon-512.png).
  À relancer si le logo change. Chaque taille est stockée en PNG dans le .ico (format accepté depuis Windows Vista).
#>
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$racine = Split-Path $PSScriptRoot
$source = [System.Drawing.Image]::FromFile((Join-Path $racine 'web\icons\Icon-512.png'))
$tailles = 16, 24, 32, 48, 64, 128, 256

$images = foreach ($t in $tailles) {
    $bmp = New-Object System.Drawing.Bitmap $t, $t
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.Clear([System.Drawing.Color]::Transparent)

    $rayon = [int][Math]::Round($t * 0.18)
    $diametre = $rayon * 2
    $chemin = New-Object System.Drawing.Drawing2D.GraphicsPath
    $chemin.AddArc(0, 0, $diametre, $diametre, 180, 90)
    $chemin.AddArc($t - $diametre, 0, $diametre, $diametre, 270, 90)
    $chemin.AddArc($t - $diametre, $t - $diametre, $diametre, $diametre, 0, 90)
    $chemin.AddArc(0, $t - $diametre, $diametre, $diametre, 90, 90)
    $chemin.CloseFigure()
    $g.SetClip($chemin)
    $g.DrawImage($source, 0, 0, $t, $t)
    $g.ResetClip()
    $chemin.Dispose()
    $g.Dispose()
    $flux = New-Object System.IO.MemoryStream
    $bmp.Save($flux, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    , $flux.ToArray()
}
$source.Dispose()

$sortie = New-Object System.IO.MemoryStream
$w = New-Object System.IO.BinaryWriter $sortie
$w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$tailles.Count)   # en-tête ICO
$decalage = 6 + 16 * $tailles.Count
for ($i = 0; $i -lt $tailles.Count; $i++) {
    $t = $tailles[$i]
    $cote = if ($t -ge 256) { 0 } else { $t }                                  # 0 signifie 256
    $w.Write([byte]$cote); $w.Write([byte]$cote); $w.Write([byte]0); $w.Write([byte]0)
    $w.Write([uint16]1); $w.Write([uint16]32)
    $w.Write([uint32]$images[$i].Length); $w.Write([uint32]$decalage)
    $decalage += $images[$i].Length
}
foreach ($octets in $images) { $w.Write($octets) }
$w.Flush()
$cible = Join-Path $racine 'windows\runner\resources\app_icon.ico'
[System.IO.File]::WriteAllBytes($cible, $sortie.ToArray())
Write-Host "Icône écrite : $cible ($([math]::Round($sortie.Length / 1KB)) Ko, tailles $($tailles -join ', '))"
