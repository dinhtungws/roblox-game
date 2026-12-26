from pathlib import Path
import bpy as b,json,sys
p=Path(__file__).parent
for meta in sorted(p.glob('[0-9]*.json')):
 m=json.loads(meta.read_text());key=m['key']
 for ext in ['glb','fbx']:
  b.ops.wm.read_factory_settings(use_empty=True);s=b.context.scene;s.render.fps=30
  path=str(p/'Collection'/key/(key+'.'+ext))
  if ext=='fbx':b.ops.import_scene.fbx(filepath=path,anim_offset=0)
  else:b.ops.import_scene.gltf(filepath=path)
  meshes=[o for o in s.objects if o.type=='MESH' and o.name!='Icosphere']
  rigs=[o for o in s.objects if o.type=='ARMATURE']
  tri=sum(len(o.data.loop_triangles) for o in meshes)
  bones=len(rigs[0].data.bones);frames=rigs[0].animation_data.action.frame_range[:]
  images=[im for im in b.data.images if im.type=='IMAGE']
  ok=tri==m['tris'] and tri<=8000 and len(rigs)==1 and bones==m['bones'] and abs(frames[1]-180)<.01 and len(images)>=2 and all(0<im.size[0]<=1024 for im in images)
  print('PASS' if ok else 'FAIL',key,ext,tri,bones,frames,len(images),flush=True)
