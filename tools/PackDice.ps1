Add-Type -AssemblyName System.Drawing
foreach($row in @(
@('Normal','24ef3d33ff805f29','140371b5642c66d3',495,455,753,757,655,1024,1036,1380),
@('Gold','24ef3d33ff805f29 (1)','b0b825cb276009bc',457,439,791,786,670,1024,1024,1280),
@('Rainbow','7f0f5b71f44f0927','eb0ee1e3cf500b13',455,448,793,767,675,1024,1024,1330))){
$name,$sheet,$icon,$x,$y,$dx,$dy,$w,$cx,$cy,$iw=$row
foreach($kind in 'Faces','Icon'){
$isFace=$kind -eq 'Faces'
$id=if($isFace){$sheet}else{$icon}
$src=[Drawing.Bitmap]::new("D:\Downloads\Gemini_Generated_Image_$id.png")
$dst=if($isFace){[Drawing.Bitmap]::new(768,512)}else{[Drawing.Bitmap]::new(384,384)}
$g=[Drawing.Graphics]::FromImage($dst)
$g.InterpolationMode='HighQualityBicubic'
if($isFace){
foreach($i in 0..5){
$a=$i%3;$b=[math]::Floor($i/3)
$g.DrawImage($src,[Drawing.Rectangle]::new(256*$a,256*$b,256,256),[Drawing.Rectangle]::new(($x+$a*$dx-$w/2),($y+$b*$dy-$w/2),$w,$w),[Drawing.GraphicsUnit]::Pixel)
}
}else{
$g.DrawImage($src,[Drawing.Rectangle]::new(0,0,384,384),[Drawing.Rectangle]::new(($cx-$iw/2),($cy-$iw/2),$iw,$iw),[Drawing.GraphicsUnit]::Pixel)
# Keep the central opaque silhouette between the two outline pixels on each row.
for($j=0;$j -lt 384;$j++){
foreach($dir in 1,-1){
for($i=0;$i -lt 192;$i++){
$u=if($dir -eq 1){$i}else{383-$i}
$c=$dst.GetPixel($u,$j)
if($c.R -lt 181 -or $c.G -lt 181 -or $c.B -lt 165){break}
$dst.SetPixel($u,$j,[Drawing.Color]::Transparent)
}
}
}
}
$dst.Save("$pwd\assets\textures\dice\$name$kind.png",[Drawing.Imaging.ImageFormat]::Png)
$g.Dispose();$src.Dispose();$dst.Dispose()
}
}
