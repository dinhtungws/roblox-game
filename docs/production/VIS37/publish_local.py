import json,csv,re
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
root=Path('Collection')
data=[]
notes=Path('notes.txt').read_text(encoding='utf-8-sig').splitlines()
assert len(notes)==31
for f in sorted(Path().glob('[0-9]*.json')):
 m=json.loads(f.read_text());m.pop('tex');i=m['i'];m['area']=(i-1)//6;m['note']=notes[i-2]
 data.append(m)
assert [a['i'] for a in data]==list(range(2,33))
assert len(set(m['sid'] for m in data))==31
with open('Models.csv','w',encoding='utf-8-sig',newline='') as fh:
 w=csv.DictWriter(fh,fieldnames=list(data[0]));w.writeheader();w.writerows(data)
Path('Review.html').write_text(Path('gallery.template').read_text(encoding='utf-8-sig').replace('DATA_HERE',json.dumps(data,ensure_ascii=False)),encoding='utf8')
im=Image.new('RGB',(1500,6*301+96),'#0b1417');d=ImageDraw.Draw(im)
font=lambda px: ImageFont.truetype('arialbd.ttf',px)
d.text((22,19),'BLADE HUNT    /    02 – 32',fill='#cced94',font=font(37))
d.text((1466,27),'31 MODELS    •    6 REGIONS & EVENTS',fill='#a8bfc1',anchor='ra',font=font(21))
for g,title in enumerate(['STARTER MEADOW','DESERT CANYON','SNOW PEAK','ROBOT CITY','ALIEN PLANET','BLIZZARD']):
 y=82+301*g;d.text((20,y),title,fill='#bbe89d',font=font(18))
 entries=[m for m in data if m['area']==g]
 for n,m in enumerate(entries):
  x=n*250
  pic=Image.open(root/m['key']/'Portrait.png').resize((244,244),Image.Resampling.LANCZOS)
  im.paste(pic,(x+3,y+26));d.text((x+125,y+271),m['name'],anchor='ma',font=font(17),fill='#f8f2da')
im.save('Bestiary.jpg',quality=94)
im.resize((960,1217),Image.Resampling.LANCZOS).save('Overview.jpg',quality=92)
print(min(m['tris'] for m in data),max(m['tris'] for m in data),sum(m['tris'] for m in data))
