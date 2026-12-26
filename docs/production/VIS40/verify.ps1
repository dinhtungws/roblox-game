$ErrorActionPreference='Stop'
./assemble.ps1
$shots=Get-ChildItem Angles/*.png
if ($shots.Count -ne 45 -or (Get-ChildItem Scenes/*.blend).Count -ne 15) { throw 'Missing asset' }
foreach($p in $shots){
 $im=[Drawing.Bitmap]::new($p.FullName)
 for($i=0;$i -lt $im.Height;$i++){
  if($im.GetPixel(0,$i).A -gt 60 -or $im.GetPixel(($im.Width-1),$i).A -gt 60){Write-Warning $p.Name;break}
 }
 $im.Dispose()
}
Compress-Archive -Path Angles,Scenes,Review.html,Overview.jpg,??_*.png,README.md,refs.py,assemble.ps1 -DestinationPath BladeHunt-References.zip -Force
Get-Item BladeHunt-References.zip | Select-Object Length
