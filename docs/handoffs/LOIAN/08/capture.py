import subprocess,os,sys,time
from pathlib import Path
from PIL import Image
folder=Path(sys.argv[1])
folder.mkdir(exist_ok=True)
wanted=set(map(int,sys.argv[2].split(',')))
n=1880*680*4
cmd=['ffmpeg','-nostdin','-loglevel','error','-filter_threads','1','-draw_mouse','0','-f','gdigrab','-framerate','23','-i','hwnd=1706442','-vf','crop=1880:680:4:248','-fps_mode','passthrough','-threads','1','-c:v','rawvideo','-pix_fmt','bgra','-f','rawvideo','-']
t=time.time()
limit=float(sys.argv[3])
p=subprocess.Popen(cmd,stdout=subprocess.PIPE)
buf=bytearray(n)
seen=set()
prev=-1
while time.time()-t<limit:
 if p.stdout.readinto(buf)!=n: break
 marker=[buf[4*(9*1880+229+15*j)]>128 for j in range(12)]
 if not marker[0] or marker[1]: continue
 f=sum((1<<i) for i in range(10) if marker[i+2])
 if f!=prev:
  prev=f
  continue
 if f not in wanted: continue
 img=Image.frombytes("RGB",(1880,680),bytes(buf),"raw","BGRX")
 img.crop((138,20,1742,662)).save(folder/f'{f:03}.jpg',quality=97,subsampling=0)
 wanted.remove(f)
 seen.add(f)
 if not wanted: break
p.terminate()
p.wait()
print('Frames',len(seen),'missed',len(wanted),sorted(wanted)[:30])

