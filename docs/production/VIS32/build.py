from pathlib import Path
exec((Path(__file__).parent/'base.py').read_text().split("still('Base')")[0])
from math import sin,cos,pi
import bmesh
for side,label in [(-1,'L'),(1,'R')]:
 for limb in ['Arm','Leg']:
  o=parts[limb+'_'+label]
  bm=bmesh.new();bm.from_mesh(o.data)
  idx=len(o.data.materials)
  for rgb in [(.87,.47,.021),(.59,.68,.025),(.21,.4,.019),(.35,.14,.046),(.53,.27,.077)]:
   m=b.data.materials.new('Canopy');m.diffuse_color=(*rgb,1);o.data.materials.append(m)
  def patch(vs,faces,c):
   vs=[bm.verts.new((side*x,y,z)) for x,y,z in vs]
   for f in faces:
    face=bm.faces.new([vs[i] for i in f]);face.material_index=idx+c
  if limb=='Arm':
   for tier in range(2):
    for k in range(7):
     a=(k-3)*.47+.19*tier
     d=V((cos(a),sin(a),0));u=V((-sin(a),cos(a),0))
     origin=V((.218,-.018,.653+.017*tier))
     v=[origin]
     for t,w in [(.27,.028),(.56,.041),(.77,.026)]:
      mid=origin+d*t*(.207-.047*tier)+V((0,0,.043*sin(t*pi)-(.106-.062*tier)*t*t))
      v.extend([mid-u*w,mid+V((0,0,.018)),mid+u*w])
     v.append(origin+d*(.207-.047*tier)-V((0,0,.106-.062*tier)))
     f=[(0,1,2),(0,2,3),(7,10,8),(8,10,9)]
     for i in (1,2,4,5):f.extend([(i,i+3,i+4),(i,i+4,i+1)])
     patch(v,f,(k%2)+1-tier)
  else:
   for q in (0,1):
    v=[];f=[]
    for i in range(18):
     t=i/17;a=t*8*(1-2*q)+q
     for j in range(5):
      r=.062+.015*cos(j*2*pi/5)+.005*q
      v.append((.139-.037*t+r*cos(a),-.019+r*sin(a),.045+.174*t+.015*sin(j*2*pi/5)))
      if i:
       h=i*5+j;l=i*5+(j+1)%5
       f.extend([(h-5,l-5,l),(l,h,h-5)])
    patch(v,f,3+q)
  bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
  bm.to_mesh(o.data);bm.free()
for m in parts['Light_Body'].data.materials:
 m.diffuse_color=(.56,1,.025,1)
arm=b.data.armatures.new('Root Colossus');rig=b.data.objects.new('Guardian',arm);s.collection.objects.link(rig)
b.context.view_layer.objects.active=rig
b.ops.object.mode_set(mode='EDIT')
def bone(n,pt,parent):
 x=arm.edit_bones.new(n);x.head=pt;x.tail=V(pt)+V((0,0,.09))
 if parent:x.parent=arm.edit_bones[parent]
bone('Root',(0,0,0),None);bone('Body',(0,0,.34),'Root');bone('Head',(0,-.04,.61),'Body')
for k,x in [('L',-1),('R',1)]:
 for j,pt in [('Arm',(.216*x,0,.58)),('Wing',(.092*x,.085,.57)),('Leg',(.068*x,0,.35))]:
  bone(j+'_'+k,pt,'Root' if j=='Leg' else 'Body')
b.ops.object.mode_set(mode='OBJECT')
for j,o in parts.items():
 o.parent=rig
 g=o.vertex_groups.new(name=j.removeprefix('Light_'));g.add(list(range(len(o.data.vertices))),1,'REPLACE')
 o.modifiers.new('Guardian','ARMATURE').object=rig
tris=sum(len(o.data.polygons) for o in parts.values());print('TRIS',tris);assert tris<=8000
s.render.fps=30;s.frame_end=240
for t in range(240):
 a=t*pi/45
 def pulse(start,end):
  return sin(pi*(t-start)/(end-start))**2 if start<t<end else 0
 wind=pulse(143,192);hit=pulse(180,219)
 for x in rig.pose.bones:
  n=x.name;sign=-1 if n.endswith('L') else 1
  rx=ry=rz=0
  if n=='Body':rx=.035*sin(a)-.24*wind+.91*hit;rz=.28*wind-.12*hit
  if n=='Head':rx=-.07*sin(a)-.56*hit;rz=.22*sin(a*.5)
  if n.startswith('Arm'):rx=-.09*sin(a+.45)+(-2.35*wind-.29*hit if sign<0 else .51*wind+.26*hit);ry=sign*(-.09-.2*wind)
  if n.startswith('Wing'):ry=sign*(.12*sin(a-.6)+.66*wind)
  if n=='Body':x.location.y=-.097*hit;x.keyframe_insert('location',frame=t+1)
  x.rotation_mode='XYZ';x.rotation_euler=(rx,ry,rz);x.keyframe_insert('rotation_euler',frame=t+1)
for f,n in [(1,'Idle'),(144,'Windup'),(200,'Impact'),(220,'Recover')]:s.timeline_markers.new(n,frame=f)
s.frame_set(1)
b.ops.object.select_all(action='DESELECT')
for o in [rig,*parts.values()]:o.select_set(True)
b.ops.export_scene.fbx(filepath=str(p/'RootColossus.fbx'),use_selection=True,add_leaf_bones=False,bake_anim_use_all_actions=False,bake_anim_use_nla_strips=False)
b.ops.export_scene.gltf(filepath=str(p/'RootColossus.glb'),use_selection=True,export_animation_mode='SCENE')
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(p/'RootColossus.blend'),compress=True)
s.render.resolution_x=s.render.resolution_y=900
for k,a in enumerate([0,pi/2,pi]):
 view(a,.045);still('Angle'+str(k))
s.render.resolution_x=960;s.render.resolution_y=720;cam.ortho_scale=1.67
s.display.render_aa='FXAA'
for t in range(240):
 s.frame_set(t+1);view(.35+2*pi*min(1,t/145),.13);still('frames/%03d'%t)


