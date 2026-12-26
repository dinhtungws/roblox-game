from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys
def gallery(start,end,n,size,out):
 base=Image.new('RGB',(n*size,((end-start)//n+1)*(size+24)),(11,20,23))
 draw=ImageDraw.Draw(base)
 for i in range(start,end+1):
  path=next(Path('Collection').glob(f'{i:02}_*'))
  if not (path/'Front.png').exists():continue
  x=(i-start)%n*size;y=(i-start)//n*(size+24)
  base.paste(Image.open(path/'Front.png').resize((size,size),Image.Resampling.LANCZOS),(x,y))
  draw.text((x+8,y+size+4),path.name.replace('_',' '),fill='#dcf1d3',font=ImageFont.truetype('arial.ttf',14))
 base.save(out+'.jpg',quality=94)
gallery(2,32,6,212,'Grid')
