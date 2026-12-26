import bpy, numpy as np, json,hashlib,itertools,sys
from pathlib import Path
base=Path(__file__).resolve().parent
out=[]
masks=[]
for path in sorted((base/'models').glob('*.blend')):
 bpy.ops.wm.open_mainfile(filepath=str(path))
 o=next(x for x in bpy.context.scene.objects if x.type=='MESH')
 mesh=o.data
 assert any(img.packed_file for img in bpy.data.images)
 assert mesh.uv_layers and mesh.color_attributes
 v=np.empty(len(mesh.vertices)*3,np.float32)
 mesh.vertices.foreach_get('co',v)
 assert np.isfinite(v).all()
 v=v.reshape(-1,3)
 extent=np.ptp(v,axis=0)
 p=np.rint((v-v.min(0))/extent.max()*95).astype(int)
 grids=[]
 for col in [0,1]:
    view=np.zeros((96,96),bool)
    view[p[:,2],p[:,col]]=True
    grids.append(view)
 masks.append(np.stack(grids))
 out.append(dict(name=o.name,triangles=len(mesh.polygons),bounds=extent.tolist(),hash=hashlib.sha256(np.unique(p,axis=0).tobytes()).hexdigest()))
assert len(set(k['hash'] for k in out))==len(out)
pairs=[]
for a,b in itertools.combinations(range(len(out)),2):
 u,v=masks[a],masks[b]
 pairs.append((float((u&v).sum()/(u|v).sum()),out[a]['name'],out[b]['name']))
report=dict(models=out,pairs=len(pairs),most_similar=sorted(pairs,reverse=True)[:8])
(base/'review.json').write_text(json.dumps(report,indent=2))
print('CHECKED',len(out),len(pairs),max(pairs))
