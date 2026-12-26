from pathlib import Path
import subprocess as sp
folders=sorted(Path('Collection').glob('*'))
groups=['Starter Meadow','Desert Canyon','Snow Peak','Robot City','Alien Planet','Blizzard']
for g,label in enumerate(groups):
 paths=[f for f in folders if (int(f.name[:2])-1)//6==g]
 args=['ffmpeg','-y','-loglevel','error','-filter_complex_threads','2'];filters=[];xy=[]
 for i,f in enumerate(paths):
  args+=['-threads','1','-i',str(f/(f.name+'.mp4'))]
  w=400 if g!=5 else 600
  filters.append(f"[{i}:v]scale={w}:{w},drawtext=fontfile='C\\:/Windows/Fonts/arialbd.ttf':text='{f.name.replace('_',' ')}':fontcolor=white:fontsize=17:x=(w-text_w)/2:y=h-22:shadowx=1:shadowy=1[v{i}]")
  xy.append(str(i%3*w+(100 if g==0 and i>=3 else 0))+'_'+str(i//3*w))
 filters.append(''.join(f'[v{i}]' for i in range(len(paths)))+'xstack=inputs='+str(len(paths))+':layout='+'|'.join(xy)+":fill=0x0b1417,pad=1200:864:0:"+str(164 if g==5 else 64)+":color=0x0b1417,drawtext=fontfile='C\\:/Windows/Fonts/arialbd.ttf':text='BLADE HUNT    /    "+label.upper()+"':fontcolor=0xc8eb88:fontsize=26:x=32:y=17")
 sp.run(args+['-filter_complex',';'.join(filters),'-threads','3','-c:v','libx264','-preset','veryfast','-crf','18','-pix_fmt','yuv420p',f'group{g}.mp4'],check=True)
Path('segments.txt').write_text(''.join(f"file 'group{g}.mp4'\n" for g in range(6)))
sp.run(['ffmpeg','-loglevel','error','-y','-f','concat','-safe','0','-i','segments.txt','-c','copy','-movflags','+faststart','Showcase.mp4'],check=True)
