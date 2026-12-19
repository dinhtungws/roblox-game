import numpy as np,struct,json,io
from PIL import Image,ImageDraw
from pathlib import Path
p=Path("assets/models/weapon_redesign/Armory.glb")
b=p.read_bytes();n=struct.unpack_from("<I",b,12)[0];g=json.loads(b[20:20+n])
def view(i):
 v=g['bufferViews'][i];s=28+n+v.get('byteOffset',0);return b[s:s+v['byteLength']]
def acc(i):
 a=g['accessors'][i];return np.frombuffer(view(a['bufferView']),{5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],offset=a.get('byteOffset',0))
for mesh in g['meshes']:
 m=mesh['primitives'][0];name=mesh['name'];tri=acc(m['indices']).reshape(-1,3)
 pos=acc(m['attributes']['POSITION']).reshape(-1,3)
 uv=acc(m['attributes']['TEXCOORD_0']).reshape(-1,2)*1024
 im=Image.open('assets/concepts_clean/'+name+'.png');im=im.crop(im.getbbox());im.thumbnail((990,990),Image.Resampling.LANCZOS)
 base=Image.new('L',(1024,1024));base.paste(im.getchannel(3),((1024-im.width)//2,(1024-im.height)//2))
 mask=Image.new('L',(1024,1024));d=ImageDraw.Draw(mask)
 for f in uv[tri]:d.polygon(f.flatten().tolist(),fill=255)
 a=np.array(mask)>0;c=np.array(base)>120
 palm=pos[abs(pos[:,1])<.055,0]
 print(name[:2],round((a&c).sum()/(a|c).sum(),3),round(float(palm.min()),3),round(float(palm.max()),3))
 assert len(tri)<=12000
 assert (a&c).sum()/(a|c).sum()>.96
for im in g['images']:assert max(Image.open(io.BytesIO(view(im['bufferView']))).size)<=1024
