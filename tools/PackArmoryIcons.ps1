Add-Type -AssemblyName System.Drawing
$root = Split-Path $PSScriptRoot
$out = New-Item -ItemType Directory -Force "$root/assets/textures/backpack_armory"
$renders = @{ '01'='01B'; '08'='08A'; '13'='13B' }
foreach ($file in Get-ChildItem "$root/assets/concepts_clean/*.png") {
    $id = $file.Name.Substring(0,2)
    $source = if ($renders[$id]) { "$root/docs/weapon-pilot/$($renders[$id])_front.png" } else { $file.FullName }
    $im = [Drawing.Bitmap]::FromFile($source)
    $canvas = [Drawing.Bitmap]::new(512,512)
    $g = [Drawing.Graphics]::FromImage($canvas)
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.TranslateTransform(256,256)
    if ($id -ne '13') { $g.RotateTransform(42) }
    $h = if ($id -eq '13') { 500 } elseif ($id -in '05','08','09','11') { 510 } else { 640 }
    $w = [int]($h * $im.Width / $im.Height)
    $g.DrawImage($im,[int](-$w/2),[int](-$h/2),$w,$h)
    $canvas.Save("$out/$id.png",[Drawing.Imaging.ImageFormat]::Png)
    $im.Dispose()
    $g.Dispose()
    $canvas.Dispose()
}
