$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot

./assemble.ps1
$shots=Get-ChildItem Angles/*.png
if ($shots.Count -ne 45 -or (Get-ChildItem Scenes/*.blend).Count -ne 15 -or (Get-ChildItem Models/*.glb).Count -ne 15) {throw 'Missing files'}
$counts=foreach($p in $shots){
 $im=[Drawing.Bitmap]::new($p.FullName)
 $count=0
 for($i=0;$i -lt $im.Height;$i+=2){
  if($im.GetPixel(0,$i).A -gt 60 -or $im.GetPixel(($im.Width-1),$i).A -gt 60){Write-Warning $p.Name;break}
  for($x=0;$x -lt $im.Width;$x+=5){if($im.GetPixel($x,$i).A -gt 128){$count++}}
 }
 $im.Dispose()
 [PSCustomObject]@{name=$p.Name;coverage=$count}
}
$counts | Export-Csv coverage.csv
foreach($f in Get-ChildItem Models/*.glb){
 $buf=[IO.File]::ReadAllBytes($f.FullName)
 $j=[Text.Encoding]::UTF8.GetString($buf,20,[BitConverter]::ToInt32($buf,12))|ConvertFrom-Json
 $tris=0
 foreach($mesh in $j.meshes){foreach($prim in $mesh.primitives){$tris+=$j.accessors[$prim.indices].count/3}}
 if($tris -gt 3000 -or $tris -lt 1){Write-Warning "$($f.Name) $tris"}
 "$($f.Name) $tris"
}

