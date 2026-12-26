import bpy as b,math,time
from pathlib import Path
D=Path.cwd()
for i in [6,9]:
 for _ in range(180):
  files=list((D/'Scenes').glob(f'{i:02}_*.blend'))
  if files and (D/(files[0].stem+'.png')).exists():break
  time.sleep(2)
 f=files[0]
 b.ops.wm.open_mainfile(filepath=str(f))
 s=b.context.scene
 objects=sorted([o for o in s.objects if o.type=='MESH'],key=lambda o:o.location.x)
 assert len(objects)==3
 for k,q in enumerate(objects):
  q.rotation_mode='XYZ'
  q.rotation_euler=(.27 if k==1 else 0,0,math.radians([0,57,149][k]))
 w=s.camera.data.ortho_scale/3
 s.render.resolution_x=3*round(s.render.resolution_x/3*1.35)
 s.camera.data.ortho_scale*=1.35
 b.context.view_layer.update()
 for k,q in enumerate(objects):
  xs=[(q.matrix_world@v.co).x for v in q.data.vertices]
  q.location.x+=(k-1)*w*1.35-(min(xs)+max(xs))/2
 print('ANGLES',f.stem,[tuple(o.rotation_euler) for o in objects],flush=True)
 s.render.filepath='//../'+f.stem+'.png'
 s.render.threads_mode='FIXED';s.render.threads=8
 b.context.preferences.filepaths.save_version=0
 b.ops.wm.save_as_mainfile(filepath=str(D/'Review'/'Scenes'/f.name),compress=True,relative_remap=False)
 s.render.filepath=str(D/'Review'/(f.stem+'.png'))
 b.ops.render.render(write_still=True)

