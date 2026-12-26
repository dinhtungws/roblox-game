"""Run after Blender expansion export. Bake the supplied concepts onto front facets."""
from pathlib import Path
import sys, json, base64
import numpy as np
from PIL import Image

root = Path(__file__).resolve().parents[2]
src = Path(sys.argv[1])
dest = root / 'src/replicated/Shared/Voxels/MonsterGeometry'
scales = json.loads((root/'assets/models/expansion/monsters/runtime_scale.json').read_text())
refs = ['f2c26abd37892666','af61e656e1f23c2a','6f1302b19b628fe3','394a544aeda081d1','b7df3dea07137b54']
# Landmarks in each 896x756 cell. Face and breastplate center, half width and half height.
marks = [
 (394,326,95,103,450,456,134,94),(457,165,48,64,458,291,105,83),(450,351,200,180,450,351,248,232),
 (456,233,66,64,436,361,150,137),(464,211,53,69,467,343,98,99),(438,406,99,94,440,315,165,148),
 (415,290,86,78,439,414,123,97),(445,274,128,70,445,408,130,106),(453,182,48,58,449,285,99,76),
 (446,202,57,62,440,332,145,106),(453,186,62,65,455,321,133,101),(447,198,51,53,443,333,111,106),
 (440,294,91,81,445,408,96,56),(448,246,68,88,458,354,108,75),(433,269,110,104,457,437,123,87),
 (491,303,57,53,457,436,134,93),(445,177,39,51,450,278,89,72),(446,260,66,77,452,394,122,105),
 (419,269,73,65,438,359,92,69),(440,159,52,64,438,276,90,81),(442,178,48,66,436,292,79,65),
 (452,224,68,70,453,340,118,89),(453,231,49,52,451,339,92,86),(451,204,33,61,449,325,94,94),
 (450,272,61,72,453,366,94,77),(443,145,48,64,443,282,99,89),(456,356,160,106,456,356,229,220),
 (433,202,54,53,448,311,115,90),(449,191,37,52,451,303,78,75),(435,173,46,48,442,294,104,93)]
for idx,(key,(unit,low)) in enumerate(scales.items()):
    i=idx+1
    if idx%6==0:
        sheet=Image.open(src/f'Gemini_Generated_Image_{refs[idx//6]}.png').convert('RGB').resize((2688,1512))
    atlas=Image.new('RGB',(48,48),'white')
    path=dest/(key+'.luau')
    text=path.read_text()
    if 'texture=' in text: continue
    rows=json.loads(text.split('return ',1)[1].replace('{','[').replace('}',']'))
    heavy=i in (1,4,6,7,8,10,11,12,16,18,22,23,28,30)
    z=2.32 if heavy else 2.67
    w=1.03 if heavy else (.57 if i in (13,14,17,21,25) else .72)
    for j,verts,faces in rows:
        if j!='Head':continue
        h=j=='Head'
        offset=0 if h else 4
        x,y,a,b=marks[idx][offset:offset+4]
        x+=896*(idx%3)
        y+=756*((idx//3)%2)
        top=3
        atlas.paste(sheet.crop((x-a,y-b,x+a,y+b)).resize((44,44),Image.Resampling.LANCZOS),(2,top))
        pts=np.array(verts).reshape(-1,3)/(unit*10000)
        pts[:,1]+=low
        mid=z+(.12 if i in (1,6,8) else .78) if h else z
        rx,rz=(.48,.54) if h else (w,.84)
        if i in (3,27):rx=rz=.71 if h else 1.18;mid=2
        if i==6 and h:rx=rz=.57
        uv=[]
        for px,py,_ in pts:
            u=max(3,min(45,24+21*px/rx))
            v=max(top+1,min(top+43,top+22-21*(py-mid)/rz))
            uv.append(round(u*4095/48)*4096+round(v*4095/48))
        for k in range(0,len(faces),4):
            p=pts[np.array(faces[k+1:k+4])-1]
            px,py,pz=p.mean(axis=0)
            if abs(px)<rx and abs(py-mid)<rz and pz<(-.24 if h else -.14):
                faces[k]=-1-faces[k]
        next(r for r in rows if r[0]==j).append(uv)
    rgb=np.asarray(atlas,dtype=np.uint16)
    rgb565=((rgb[:,:,0]>>3)<<11)|((rgb[:,:,1]>>2)<<5)|(rgb[:,:,2]>>3)
    packed=base64.b64encode(rgb565.astype('<u2').tobytes()).decode()
    data=json.dumps(rows,separators=(',',':')).replace('[','{').replace(']','}')
    path.write_text('--!strict\n-- stylua: ignore\nreturn {side=48,texture="'+packed+'",sections='+data+'}\n')
