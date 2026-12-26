from pathlib import Path
p=Path(__file__).parent
exec((p/'inspectmodel.py').read_text().split('for o in b.context')[0])
s=b.context.scene
def ramp(t):
 t=max(0,min(1,t));return t*t*(3-2*t)
for o in s.objects:
 if o.type!='MESH':continue
 j=o['RigName'];name=j.removeprefix('Light_')
 me=o.data;bm=bmesh.new();bm.from_mesh(me)
 sign=-1 if j.endswith('_L') else 1
 for group in islands(bm):
  mat=me.materials[next(iter(group)).link_faces[0].material_index].name
  for v in group:
   x,y,z=v.co
   if name.startswith('Arm'):
    if mat=='Canopy':
     v.co=(x+sign*.042,y*1.16,z+.026)
    else:
     high=ramp((z-.385)/.175);fist=ramp((.325-z)/.11)
     mid=.406-.129*high
     scale=1.34+.052*fist-.09*high
     xx=(sign*x-mid)*scale+mid+.055+.009*fist
     yy=y*(1.35-.14*high)-.039*(1-high)
     zz=z+.032*high-.027*(1-high)+.12*(z-.576)*high-.009*fist
     v.co=(sign*xx,yy,zz)
   elif name=='Body':
    top=ramp((z-.33)/.185)
    v.co=(x*(1.02+.165*top),y*(1.09+.08*top),z+.012*top)
   elif name=='Head':v.co=(x*1.036,y-.033,z-.016)
   elif name.startswith('Leg'):
    t=ramp((z-.18)/.15)
    v.co=(x+sign*(.029-.017*t)+(x-sign*.15)*.124*t,y*(1+.17*t),z)
   elif name.startswith('Wing'):v.co=(x*1.09,y,z+.018)
  if mat!='Canopy' and not j.startswith(('Light','Wing')):
   faces={f for v in group for f in v.link_faces}
   if len(group)>=12:
    if all(e.is_manifold for v in group for e in v.link_edges):bmesh.ops.recalc_face_normals(bm,faces=list(faces))
    for f in faces:f.smooth=True
 if j=='Body' or j.startswith('Arm'):
  plates=[v for v in bm.verts if len(v.link_faces)<=2 and len(v.link_edges)<=3 and v.co.y<-.086 and v.co.z>.45 and me.materials[v.link_faces[0].material_index].name!='Canopy']
  bmesh.ops.remove_doubles(bm,verts=plates,dist=.00001)
  for f in bm.faces:
   if all(v.co.y<-.094 and v.co.z>.45 for v in f.verts):f.smooth=True
 if j.startswith('Arm'):
  # rounded upper arm follows shoulder-to-elbow line, UV along bark
  layer=bm.loops.layers.uv.active
  index=next(i for i,m in enumerate(me.materials) if m.name=='Bark')
  rings=[]
  from math import sin,cos,tau
  for cx,cy,cz,r in [(.361,-.005,.569,.082),(.401,-.031,.512,.111),(.429,-.06,.464,.103),(.448,-.091,.427,.071)]:
   rings.append([bm.verts.new((sign*(cx+r*cos(k*tau/7)),cy+r*sin(k*tau/7),cz+r*(.43*cos(k*tau/7)-.26*sin(k*tau/7)))) for k in range(7)])
  for i in range(3):
   for k in range(7):
    for tri in [[(i,k),(i+1,k),(i+1,k+1)],[(i,k),(i+1,k+1),(i,k+1)]]:
     if sign<0:tri=tri[::-1]
     f=bm.faces.new([rings[h][a%7] for h,a in tri]);f.smooth=True;f.material_index=index
     for loop,(h,a) in zip(f.loops,tri):loop[layer].uv=(a/7,.64-.145*h)

 bm.normal_update()
 for e in bm.edges:
  if e.is_manifold and e.calc_face_angle(0)>1.52:e.smooth=False
 bm.to_mesh(me);bm.free();me.update()
 if j.startswith('Arm'):o.vertex_groups[j].add(list(range(len(me.vertices))),1,'REPLACE')
rig=b.data.objects['Guardian']
b.context.view_layer.objects.active=rig
b.ops.object.mode_set(mode='EDIT')
for n in ('Arm_L','Arm_R'):
 bone=rig.data.edit_bones[n];bone.translate(V((.05 if n.endswith('R') else -.05,0,.032)))
b.ops.object.mode_set(mode='OBJECT')
s.frame_set(1)
b.context.preferences.filepaths.save_version=0
b.ops.object.select_all(action='DESELECT')
for o in s.objects:
 if o.type in ('MESH','ARMATURE'):o.select_set(True)
b.ops.export_scene.fbx(filepath=str(p/'RootColossus.fbx'),use_selection=True,add_leaf_bones=False,bake_anim_use_all_actions=False,bake_anim_use_nla_strips=False)
b.ops.export_scene.gltf(filepath=str(p/'RootColossus.glb'),use_selection=True,export_animation_mode='SCENE')
b.ops.wm.save_as_mainfile(filepath=str(p/'RootColossus.blend'),compress=True)
exec((p/'shoot.py').read_text().split("exec((p/'lighting")[0])
s.display.shading.color_type='TEXTURE';s.display.shading.studio_light='paint.sl'
cam.ortho_scale=1.35
view(0,.06);still('Test')
view(1.12,.1);still('Side')

