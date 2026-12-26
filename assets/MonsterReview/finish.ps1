Set-Location $PSScriptRoot
D:/Tools/Root3D/.venv/Scripts/python.exe volume.py 10 *> redo.log
if($LASTEXITCODE){throw "volume"}
blender -b -t 3 --factory-startup --python-exit-code 1 -P build.py -- 10 *> redoBuild.log
if($LASTEXITCODE){throw "build"}
blender -b -t 5 --factory-startup --python-exit-code 1 -P gallery.py -- 1 0 380 *> redoRender.log
if($LASTEXITCODE){throw "render"}
blender -b -t 4 --factory-startup --python-exit-code 1 -P verify.py *> verify.log
if($LASTEXITCODE){throw "check"}
foreach($g in 0..5){
 blender -b -t 5 --factory-startup --python-exit-code 1 -P gallery.py -- $g 1 232 *> "profile$g.log"
 if($LASTEXITCODE){throw "side $g"}
}

