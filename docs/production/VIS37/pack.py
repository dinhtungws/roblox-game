import json,subprocess,zipfile
from pathlib import Path
from PIL import Image
files=[]
for p in sorted(Path('Collection').iterdir()):
 if not p.is_dir():continue
 paths=list(p.glob('*'))
 assert len(paths)==11,(p,len(paths))
 for f in paths:
  if f.suffix=='.png':Image.open(f).verify()
  if f.suffix=='.mp4':
   a=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_entries','stream=width,height,nb_frames,duration','-of','json',str(f)]))['streams'][0]
   assert (a['width'],a['height'],int(a['nb_frames']),float(a['duration']))==(800,800,180,6)
  files.append(f)
assert len(files)==341
assert len([x for x in Path('verify.log').read_text().splitlines() if x.startswith('PASS ')])==62
for name in ['Review.html','Models.csv','Readme.txt','Bestiary.jpg','Showcase.mp4']:files.append(Path(name))
with zipfile.ZipFile('BladeHunt-31.zip','w',compression=zipfile.ZIP_DEFLATED,compresslevel=1) as z:
 for f in files:z.write(f)
with zipfile.ZipFile('BladeHunt-31.zip') as z:assert z.testzip()==None
print('PASS',len(files),Path('BladeHunt-31.zip').stat().st_size)

