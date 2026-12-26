param([int[]]$Groups=1..5)
Set-Location $PSScriptRoot
foreach($g in $Groups){
 $first=6*$g+1
 $last=[math]::Min(32,$first+5)
 $ids=$first..$last
 while(!(Test-Path "raw/$last.ply")){Start-Sleep -Seconds 6}
 Start-Sleep -Seconds 2
 Write-Output "Processing $g $(Get-Date)"
 D:/Tools/Root3D/.venv/Scripts/python.exe volume.py @ids *> "solid$g.log"
 if($LASTEXITCODE){throw "volume $g"}
 blender -b -t 3 --factory-startup --python-exit-code 1 -P build.py -- @ids *> "b$g.log"
 if($LASTEXITCODE){throw "build $g"}
 blender -b -t 3 --factory-startup --python-exit-code 1 -P gallery.py -- $g 0 380 *> "g$g.log"
 if($LASTEXITCODE){throw "render $g"}
 Write-Output "Finished $g $(Get-Date)"
}
