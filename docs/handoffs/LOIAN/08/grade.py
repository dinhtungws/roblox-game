from pathlib import Path
from PIL import Image,ImageChops as C,ImageFilter
import subprocess,sys
def lut(x,k):
 return x.point([min(255,round(i*k)) for i in range(256)])
def grade(im,f):
 if 438<=f<=442:return im
 r,g,b=im.split()
 red=C.subtract(r,C.lighter(g,b)).point([min(255,max(0,(i-105)*2.12)) for i in range(256)])
 small=red.resize((802,321),Image.Resampling.BOX)
 medium=small.resize((401,161),Image.Resampling.BOX)
 wide=medium.resize((201,81),Image.Resampling.BOX)
 glow1=small.filter(ImageFilter.GaussianBlur(1.7))
 glow2=medium.filter(ImageFilter.GaussianBlur(3.7))
 glow3=wide.filter(ImageFilter.GaussianBlur(6.7))
 glow=C.add(lut(glow1,.91),C.add(lut(glow2,1.08),lut(glow3,0.86).resize(glow2.size)).resize(small.size)).resize(im.size)
 heart=red.filter(ImageFilter.GaussianBlur(.91))
 # Localized bloom around the narrow red hot edges
 col=Image.merge("RGB",(C.screen(r,glow),C.screen(g,C.add(lut(glow,.045),lut(heart,.29))),C.screen(b,C.add(lut(glow,.062),lut(heart,.16)))))
 return col
if len(sys.argv)>1:
 for fn in sys.argv[1:]:
  src=Path(fn)
  grade(Image.open(src),int(src.stem)).save('check'+src.stem+'.jpg',quality=97,subsampling=0)
 sys.exit()
import hashlib
from PIL import ImageDraw, ImageFont
src=Path("Frames")
assert all((src/f'{i:03}.jpg').is_file() for i in range(540))
shots=[7,34,58,88,126,185,217,258,275,315,382,399,433,440,449,485,536]
contact=Image.new("RGB",(1230,6*189+56),'#090f1d')
draw=ImageDraw.Draw(contact)
face=ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf",20)
caption=ImageFont.truetype("C:/Windows/Fonts/arial.ttf",14)
draw.text((12,12),'LÔI ẤN    /    VỰC GƯƠNG',font=face,fill="#f5f9ff")
draw.text((1217,16),'BLADE HUNT    /    17 CẢNH    /    18 GIÂY',font=caption,fill="#b9cde6",anchor='ra')
names=["Bóng đến trước","Lọt dưới hàm","Vết thứ nhất","Đòn trả tay","Bị ép lùi","Phá trụ","Đổi hướng","Khoảng trống trên cao","Dấu cuối cùng","Nó vẫn đứng dậy","Hai bên cùng lao","Xuyên","Điện chạy ngược","Đứt mạch","Sét bung từ bên trong","Dư âm","Giọt sáng"]
draw.text((832,1040),'05   /   VẾT CHÉM',font=face,fill='#ff493d')
draw.text((832,1070),'F396    Xuyên qua tâm quái',font=caption,fill='#f5f9ff')
draw.text((832,1094),'F438    Năm hình va chạm',font=caption,fill='#f5f9ff')
draw.text((832,1118),'F443    Nổ trễ',font=caption,fill='#f5f9ff')
cmd=['ffmpeg','-y','-hide_banner','-loglevel','error','-threads','1','-filter_threads','1','-f','rawvideo','-pixel_format','rgb24','-framerate','30','-video_size','1604x642','-i','-','-i','../11/LoiAn.wav','-vf','scale=in_range=full:out_range=tv:out_color_matrix=bt709:flags=lanczos+accurate_rnd+full_chroma_int,format=yuv420p','-c:v','libx264','-threads','2','-tune','zerolatency','-preset','veryfast','-crf','13','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-movflags','+faststart','-c:a','aac','-b:a','256k','-t','18','LoiAn.mp4']
seen={}
p=subprocess.Popen(cmd,stdin=subprocess.PIPE)
for i in range(540):
 file=src/f'{i:03}.jpg'
 key=hashlib.sha256(file.read_bytes()).hexdigest()
 if key in seen: print('Duplicate',i,seen[key])
 seen[key]=i
 with Image.open(file) as raw:
  assert raw.size==(1604,642)
  im=grade(raw,i) if any(a<=i<=b for a,b in [(54,104),(180,200),(213,232),(270,286),(368,437),(443,481)]) else raw
  if i in shots:
   j=shots.index(i)
   x=12+(j%3)*406
   y=50+(j//3)*189
   contact.paste(im.resize((395,158),Image.Resampling.LANCZOS),(x,y))
   draw.text((x,y+161),'F%03d'%i,font=caption,fill='#ff655b')
   draw.text((x+47,y+161),names[j],font=caption,fill='#ecf3ff')
  if i in (58,88,184,275,399,448,449,451):
   im.save(f'Poster-{i:03}.jpg',quality=96,subsampling=0)
  p.stdin.write(im.tobytes())
p.stdin.close()
assert p.wait()==0
contact.save('LoiAn-Shots.jpg',quality=95,subsampling=0)
print(len(seen),'unique source images encoded')

