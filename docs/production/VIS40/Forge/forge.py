import bpy as b, math,sys,re
from pathlib import Path
from mathutils import Vector,Matrix
D=Path.cwd()
root=D.parents[3]
assets=root/'assets/models'
names=re.findall(r"\('\w+', '([\w ]+)', \w+, '[0-9A-F ]+'\)",(root/'tools/blender_scripts/gen_weapon_collection.py').read_text(encoding='utf8'))
assert len(names)==15
for no,name in enumerate(names,1):
 stem=f'{no:02}_{name}'
 if (D/(stem+'.png')).exists():continue
 tr=no in [1,5,13,15]
 file=D/'Tripo'/('VIS40_'+name.replace(' ','')+'.glb') if tr else next((assets/'weapon_pilot').glob('08A*/*.glb')) if no==8 else assets/'weapon_redesign/Armory.glb'
 if not file.exists():continue
 b.ops.wm.read_factory_settings(use_empty=True)
 s=b.context.scene
 b.ops.import_scene.gltf(filepath=str(file))
 for o in list(s.objects):
  if not tr and no!=8 and not o.name.startswith(stem[:2]):b.data.objects.remove(o,do_unlink=True)
 b.ops.object.select_all(action='SELECT')
 b.context.view_layer.objects.active=list(s.objects)[0]
 if len(s.objects)>1:b.ops.object.join()
 o=b.context.object;o.name=stem;o.location=(0,0,0)
 o.scale.y=1.12 if tr else 1.45
 b.ops.object.transform_apply(location=False,rotation=True,scale=True)
 for im in b.data.images:
  if im.users and max(im.size)>1024:
   im.scale(1024,1024);im.pack()
 for m in set(o.data.materials):
  t=m.node_tree;p=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED')
  for key,v in [('Metallic',.88),('Roughness',.29)]:
   for link in list(p.inputs[key].links):t.links.remove(link)
   p.inputs[key].default_value=v
 # Preserve proportions in the offline study. Export one lightweight copy before staging.
 def tris():return sum(len(f.vertices)-2 for f in o.data.polygons)
 initial=tris()
 if initial>2980:
  mod=o.modifiers.new('Silhouette','DECIMATE');mod.ratio=2900/initial
  b.ops.object.modifier_apply(modifier=mod.name)
 print('AUDIT',stem,initial,tris(),flush=True)
 b.ops.export_scene.gltf(filepath=str(D/'Models'/(stem+'.glb')),use_selection=True,export_image_format='AUTO')
 for m in set(o.data.materials):
  t=m.node_tree;N=t.nodes.new;L=t.links.new;p=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED')
  color=p.inputs['Base Color'].links[0].from_socket
  tex=N('ShaderNodeTexCoord');mp=N('ShaderNodeMapping');mp.inputs['Scale'].default_value=(4,2,.27)
  L(tex.outputs['Generated'],mp.inputs[0]);noise=N('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=77;L(mp.outputs[0],noise.inputs[0])
  r=N('ShaderNodeMapRange');r.inputs[3].default_value=.11;r.inputs[4].default_value=.49;L(noise.outputs[0],r.inputs[0]);L(r.outputs[0],p.inputs['Roughness'])
  bump=N('ShaderNodeBump');bump.inputs['Distance'].default_value=o.dimensions.z*.00065;bump.inputs['Strength'].default_value=.23
  if p.inputs['Normal'].links:L(p.inputs['Normal'].links[0].from_socket,bump.inputs['Normal'])
  L(color,bump.inputs['Height']);L(bump.outputs[0],p.inputs['Normal'])
  L(color,p.inputs['Emission Color']);p.inputs['Emission Strength'].default_value=.19
  if no!=13:
   z=N('ShaderNodeSeparateXYZ');L(tex.outputs['Generated'],z.inputs[0]);mask=N('ShaderNodeMapRange')
   cut={1:.26,5:.57,9:.60,2:.34,8:.30}.get(no,.23)
   for k,val in enumerate([cut-.035,cut,.18,.93],1):mask.inputs[k].default_value=val
   L(z.outputs[2],mask.inputs[0]);L(mask.outputs[0],p.inputs['Metallic'])
 h=o.dimensions.z;w=max(o.dimensions.x*1.18,h*.36)
 o.data.transform(Matrix.Translation(-sum((Vector(c) for c in o.bound_box),Vector())/8))
 for k,angle in enumerate([0,49,154]):
  q=o if k==0 else o.copy()
  if k:s.collection.objects.link(q)
  q.rotation_mode='XYZ';q.location.x=(k-1)*w;q.rotation_euler.z=math.radians(angle)
  if k==1:q.rotation_euler.x=.20
 def point(x,pos):
  x.location=Vector(pos)*h;x.rotation_euler=(-x.location).to_track_quat('-Z','Y').to_euler()
 for pos,power,size,tint in [((-.65,-1,.72),55,1.7,(1,.83,.64)),((1,-.6,.02),44,1.35,(.55,.82,1)),((0,.7,.56),58,1.3,(.62,.85,1)),((.07,-1,-.18),14,1.1,(1,.96,.9))]:
  b.ops.object.light_add(type='AREA');l=b.context.object;l.data.energy=power*h*h;l.data.shape='RECTANGLE';l.data.size=size*h;l.data.size_y=.22*h;l.data.color=tint;point(l,pos)
 b.ops.object.camera_add();s.camera=b.context.object;point(s.camera,(0,-5,0));s.camera.data.type='ORTHO';s.camera.data.ortho_scale=w*3
 s.world=b.data.worlds.new('Softbox');s.world.color=(.48,.54,.67)
 s.render.engine='CYCLES';s.cycles.samples=3;s.cycles.max_bounces=2;s.render.film_transparent=True
 s.render.resolution_y=960;s.render.resolution_x=3*round(865*w/h)
 s.render.filepath='//../'+stem+'.png'
 b.context.preferences.filepaths.save_version=0
 b.ops.file.pack_all()
 b.ops.wm.save_as_mainfile(filepath=str(D/'Scenes'/(stem+'.blend')),compress=True,relative_remap=False)
 s.render.filepath=str(D/(stem+'.png'))
 b.ops.render.render(write_still=True)

