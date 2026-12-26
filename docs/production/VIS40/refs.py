import bpy as b,re,math
from pathlib import Path
from mathutils import Vector
root=Path.cwd().parents[2]
items=re.findall(r"\('([\w]+)', '([\w ]+)', \w+, '([0-9A-F ]+)'\)",(root/'tools/blender_scripts/gen_weapon_collection.py').read_text(encoding='utf8'))
assert len(items)==15
for no,(key,name,pal) in enumerate(items,1):
 b.ops.wm.read_factory_settings(use_empty=True)
 s=b.context.scene
 b.ops.import_scene.fbx(filepath=str(root/f'assets/models/weapons/{key}.fbx'))
 o=next(x for x in s.objects if x.type=='MESH')
 b.context.view_layer.objects.active=o
 b.ops.object.transform_apply(location=True,rotation=True,scale=True)
 print(name,o.dimensions,[m.name for m in o.data.materials],flush=True)
 for j,m in enumerate(o.data.materials):
  i=int(m.name.split('.')[0][-1])
  rgb=tuple((v/255)**2.2 for v in bytes.fromhex(pal.split()[i]))+(1,)
  m.use_nodes=True;t=m.node_tree;t.nodes.clear();N=t.nodes.new;L=t.links.new
  p=N('ShaderNodeBsdfPrincipled');L(p.outputs[0],N('ShaderNodeOutputMaterial').inputs[0])
  p.inputs['Base Color'].default_value=rgb
  p.inputs['Metallic'].default_value=[.7,.86,.95,.45,.35,.55][i]
  if i>=3:
   p.inputs['Emission Color'].default_value=rgb;p.inputs['Emission Strength'].default_value=.48
  noise=N('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=95
  mp=N('ShaderNodeMapping');mp.inputs['Scale'].default_value=(4,3,.4)
  L(N('ShaderNodeTexCoord').outputs['Generated'],mp.inputs[0]);L(mp.outputs[0],noise.inputs[0])
  r=N('ShaderNodeMapRange');r.inputs[3].default_value=.12;r.inputs[4].default_value=[.95,.64,.43,.48,.46,.56][i]
  L(noise.outputs[0],r.inputs[0]);L(r.outputs[0],p.inputs['Roughness'])
  bump=N('ShaderNodeBump');bump.inputs['Strength'].default_value=.23;bump.inputs['Distance'].default_value=.001
  L(noise.outputs[0],bump.inputs['Height']);L(bump.outputs[0],p.inputs['Normal'])
 h=o.dimensions.z
 o.data.transform(__import__('mathutils').Matrix.Translation(-sum((Vector(c) for c in o.bound_box),Vector())/8))
 mod=o.modifiers.new('Honed edges','BEVEL');mod.width=.002*h;mod.segments=2;mod.harden_normals=True
 w=max(o.dimensions.x*1.22,h*.39)
 for k,angle in enumerate([0,53,151]):
  q=o if k==0 else o.copy()
  if k:s.collection.objects.link(q)
  q.location.x=(k-1)*w;q.rotation_euler.z=math.radians(angle)
  if k==1:q.rotation_euler.x=.23
 def point(x,pos):
  x.location=Vector(pos)*h;x.rotation_euler=(-x.location).to_track_quat('-Z','Y').to_euler()
 for pos,power,size,tint in [((-.85,-1,1),55,1,(1,.84,.69)),((1,-.5,.1),36,.45,(.58,.79,1)),((0,1,1),85,1,(.6,.86,1)),((0,-1,-.32),15,.5,(1,.94,.85))]:
  b.ops.object.light_add(type='AREA');l=b.context.object;l.data.energy=power*h*h;l.data.size=size*h;l.data.color=tint;point(l,pos)
 b.ops.object.camera_add();s.camera=b.context.object;point(s.camera,(0,-5,0));s.camera.data.type='ORTHO';s.camera.data.ortho_scale=w*3
 s.world=b.data.worlds.new('Studio');s.world.color=(.2,.24,.31)
 s.render.engine='CYCLES';s.cycles.samples=4;s.cycles.max_bounces=2;s.render.film_transparent=True
 s.render.resolution_y=1000;s.render.resolution_x=3*round(890*w/h)
 s.render.filepath=str(Path.cwd()/f'{no:02}_{name}.png')
 if '--save' in __import__('sys').argv:
  folder=Path.cwd()/'Scenes'
  folder.mkdir(exist_ok=True)
  b.context.preferences.filepaths.save_version=0
  b.ops.wm.save_as_mainfile(filepath=str(folder/f'{no:02}_{name}.blend'),compress=True)
 else:
  b.ops.render.render(write_still=True)

