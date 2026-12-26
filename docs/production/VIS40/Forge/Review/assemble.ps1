Add-Type -AssemblyName System.Drawing
$sheet=[Drawing.Bitmap]::new(1350,1750)
$g=[Drawing.Graphics]::FromImage($sheet)
$g.Clear([Drawing.Color]::FromArgb(12,23,30))
$g.InterpolationMode='HighQualityBicubic'
$font=[Drawing.Font]::new('Segoe UI',13,[Drawing.FontStyle]::Bold)
$html='<meta charset="utf-8"><title>Blade Hunt · VIS40</title><style>body{background:#0c171e;color:#e0c08b;font:18px Segoe UI;text-align:center}img{max-width:96%;max-height:83vh}section{padding:20px;border-bottom:1px solid #354044}</style><h1>Blade Hunt</h1>VIS40 · 0° / 57° / 149°'
[IO.Directory]::CreateDirectory("$PWD/Angles") | Out-Null
foreach($file in Get-ChildItem -Filter '??_*.png' | Sort-Object Name){
 $im=[Drawing.Bitmap]::new($file.FullName)
 $n=[int]$file.Name.Substring(0,2)-1
 $x=450*($n%3)
 $y=350*[math]::Floor($n/3)
 $f=[math]::Min(420/$im.Width,303/$im.Height)
 $g.DrawImage($im,[int]($x+225-$im.Width*$f/2),[int]($y+150-$im.Height*$f/2),[int]($im.Width*$f),[int]($im.Height*$f))
 $label=$file.BaseName.Replace('_','   ')
 $g.DrawString($label,$font,[Drawing.Brushes]::Wheat,[float]($x+225-$g.MeasureString($label,$font).Width/2),[float]($y+300))
 $src=if($n -in 0,4,12,14){'Tripo H2.5 · Blender'}else{'Blender'}
 $html+="<section id='item$($n+1)'><h2>$label</h2><p>$src · <a style='color:#96ccdb' href='Models/$($file.BaseName).glb'>GLB</a> · <a style='color:#96ccdb' href='Scenes/$($file.BaseName).blend'>Blender</a></p>"
 $html+="<a href='$($file.Name)'><img src='$($file.Name)'></a></section>"
 foreach($k in 0..2){
 $w=$im.Width/3
 $cut=$im.Clone([Drawing.Rectangle]::new(($k*$w),0,$w,$im.Height),$im.PixelFormat)
 $cut.Save("$PWD/Angles/$($file.BaseName)_$k.png",[Drawing.Imaging.ImageFormat]::Png)
 $cut.Dispose()
 }
 $im.Dispose()
}
$sheet.Save("$PWD/Overview.jpg",[Drawing.Imaging.ImageFormat]::Jpeg)
$mini=[Drawing.Bitmap]::new($sheet,540,700)
$mini.Save("$PWD/check.jpg",[Drawing.Imaging.ImageFormat]::Jpeg)
$mini.Dispose()
$g.Dispose()
$font.Dispose()
$sheet.Dispose()
$html | Set-Content Review.html

