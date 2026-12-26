from pathlib import Path
exec((Path(__file__).parent.parent/'VIS32/base.py').read_text().split("still('Base')")[0])
from math import sin,cos,pi
import bmesh,random
rng=random.Random(37)
for j,o in parts.items():
 for v in o.data.vertices:
  x,y,z=v.co
  sign=1 if x>0 else -1
  if 'Head' in j:v.co=(x*1.14,y*1.13-.043,.589+(z-.58)*.94)
  if 'Body' in j:v.co=(x*1.22,y*1.12,z)
  if 'Wing' in j:v.co=(x*1.22,y*1.15,z-.02)
  if 'Leg' in j:
   sign=-1 if j.endswith('L') else 1
   v.co=(x*1.42+sign*.031*(1-z/.38),y*1.48,z)
  if 'Arm' in j:
   w=max(0,min(1,(.58-z)/.38))
   v.co=(x*(1.14+.29*w)+sign*.014,y*(1.12+.24*w)-.101*w,z-.044*w+.018)
for side,label in [(-1,'L'),(1,'R')]:
 for limb in ['Arm','Leg']:
  o=parts[limb+'_'+label]
  bm=bmesh.new();bm.from_mesh(o.data)
  idx=len(o.data.materials)
  for name,rgb in zip(['Honey','Chartreuse','Fern','Cedar','Oak','Moss','Sun'],[(1,.565,.024),(.6,.76,.025),(.193,.38,.012),(.29,.105,.028),(.47,.208,.063),(.065,.19,.015),(1,.795,.085)]):
   m=b.data.materials.new(name);m.diffuse_color=(*rgb,1);m.use_nodes=True;m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=m.diffuse_color;o.data.materials.append(m)
  def patch(vs,faces,c):
   vs=[bm.verts.new((side*x,y,z)) for x,y,z in vs]
   for i,f in enumerate(faces):
    face=bm.faces.new([vs[t] for t in (f if side==1 else f[::-1])]);face.material_index=idx+(c[i] if type(c)==list else c)
  if limb=='Arm':
   for branch in [[(.257,-.019,.662),(.31,-.04,.723),(.353,-.058,.77),(.376,-.046,.816)],[(.31,-.04,.72),(.37,-.045,.751),(.414,-.037,.758),(.438,-.031,.782)]]:
    v=[];f=[]
    for i,pt in enumerate(branch):
     for k in range(5):
      a=k*pi*.4;r=[.019,.013,.008,.001][i]
      v.append(V(pt)+V((r*cos(a),r*sin(a),-r*cos(a))))
      if i:
       h=i*5+k;l=i*5+(k+1)%5;f.extend([(h-5,l-5,l),(h-5,l,h)])
    patch(v,f,3)
   for x,y,z in [(.359,-.058,.781),(.414,-.037,.758)]:
    patch([(x,y,z),(x-.019,y,z+.025),(x,y-.009,z+.026),(x+.012,y,z+.021),(x-.013,y,z+.053)],[(0,2,1),(0,3,2),(1,2,4),(2,3,4)],1)
   for tier,count in enumerate([9,8,7]):
    for k in range(count):
     a=(k/(count-1)-.5)*4.08+.09*tier+rng.uniform(-.07,.07)
     d=V((cos(a),sin(a),0));u=V((-sin(a),cos(a),0))
     origin=V((.256,-.001,.66+.007*tier))
     length=(.313-.036*tier)*rng.uniform(.93,1.07)*(1-.34*abs(sin(a)))
     drop=(.13-.060*tier)*rng.uniform(.8,1.13)
     def mid(t):
      return origin+d*t*length+V((0,0,.064*sin(t*pi)-drop*t*t))+u*.024*t*t
     v=[origin];f=[];colors=[]
     tone=[[5,2],[2,1],[0,6]][tier][(k+int(side>0))%2]
     for i,width in enumerate([.62,1,.78,1.02,.66,.81,.44]):
      t=.12+i*.119
      pt=mid(t);w=width*(.055+.007*cos(a))
      v.extend([pt-u*w,pt+V((0,0,.016)),pt+u*w])
      l=1+i*3
      if i==0:f.extend([(0,1,2),(0,2,3)]);colors.extend([tone,tone])
      else:
       for h in (l-3,l-2):
        f.extend([(h,h+3,h+4),(h,h+4,h+1)]);colors.extend([tone,6 if tier==2 and h==l-3 else tone])
     v.append(mid(1));f.extend([(19,22,20),(20,22,21)]);colors.extend([tone,tone])
     patch(v,f,colors)
  else:
   for q in range(3):
    v=[];f=[];colors=[]
    for i in range(14):
     t=i/13;a=t*(7.2 if q!=1 else -6.7)+q*2.5
     for j in range(5):
      bta=j*2*pi/5+.24*i
      radius=.024+.005*sin(a*3+q)
      r=.088+radius*cos(bta)+.008*sin(a*2)
      v.append((.228-.044*t+r*cos(a),-.024+r*sin(a),.046+.14*t+radius*sin(bta)))
      if i:
       h=i*5+j;l=i*5+(j+1)%5
       f.extend([(h-5,l-5,l),(l,h,h-5)]);colors.extend([4 if j==1 or q==1 and j==3 else 3]*2)
    patch(v,f,colors)
  bm.to_mesh(o.data);bm.free()
for m in parts['Light_Body'].data.materials:m.diffuse_color=(.68,1,.012,1)
arm=b.data.armatures.new('Root Colossus');rig=b.data.objects.new('Guardian',arm);s.collection.objects.link(rig)
b.context.view_layer.objects.active=rig
b.ops.object.mode_set(mode='EDIT')
def bone(n,pt,parent):
 x=arm.edit_bones.new(n);x.head=pt;x.tail=V(pt)+V((0,0,.09))
 if parent:x.parent=arm.edit_bones[parent]
bone('Root',(0,0,0),None);bone('Body',(0,0,.34),'Root');bone('Head',(0,-.04,.61),'Body')
for k,x in [('L',-1),('R',1)]:
 for j,pt in [('Arm',(.26*x,0,.58)),('Wing',(.092*x,.085,.57)),('Leg',(.1*x,0,.35))]:
  bone(j+'_'+k,pt,'Root' if j=='Leg' else 'Body')
b.ops.object.mode_set(mode='OBJECT')
for j,o in parts.items():
 o.parent=rig
 g=o.vertex_groups.new(name=j.removeprefix('Light_'));g.add(list(range(len(o.data.vertices))),1,'REPLACE')
 o.modifiers.new('Guardian','ARMATURE').object=rig
tris=sum(len(o.data.polygons) for o in parts.values());print('TRIS',tris);assert tris<=8000
s.render.fps=30;s.frame_end=180
for t in range(180):
 a=t*pi/45
 for x in rig.pose.bones:
  n=x.name;sign=-1 if n.endswith('L') else 1
  rx=ry=rz=0
  if n=='Body':rx=.035*sin(a);rz=.028*sin(a/2)
  if n=='Head':rx=-.07*sin(a);rz=.22*sin(a*.5)
  if n.startswith('Arm'):rx=-.09*sin(a+.45);ry=sign*(-.09)
  if n.startswith('Wing'):ry=sign*(.12*sin(a-.6))
  x.rotation_mode='XYZ';x.rotation_euler=(rx,ry,rz);x.keyframe_insert('rotation_euler',frame=t+1)
s.timeline_markers.new('Idle',frame=1)
s.frame_set(1)
b.ops.object.select_all(action='DESELECT')
for o in [rig,*parts.values()]:o.select_set(True)
b.ops.export_scene.fbx(filepath=str(p/'RootColossus.fbx'),use_selection=True,add_leaf_bones=False,bake_anim_use_all_actions=False,bake_anim_use_nla_strips=False)
b.ops.export_scene.gltf(filepath=str(p/'RootColossus.glb'),use_selection=True,export_animation_mode='SCENE')
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(p/'RootColossus.blend'),compress=True)
sh.studio_light='paint.sl'
sh.show_specular_highlight=True
sh.cavity_ridge_factor=1.45
cam.ortho_scale=1.34
view(0,.04);still('Front')
view(.67,.12);still('Hero')
s.render.engine='CYCLES';s.cycles.samples=5;s.cycles.use_denoising=True
s.world.color=(.07,.12,.15)
for pos,power,color in [((-2,-3,4),210,(1,.86,.64)),((1,1,2),135,(1,.9,.54)),((3,-2,1),95,(.62,.82,1))]:
 light=b.data.lights.new('Sunlight','AREA');light.energy=power;light.color=color;light.shape='DISK';light.size=2
 lamp=b.data.objects.new('Sunlight',light);s.collection.objects.link(lamp)
 lamp.location=pos;lamp.rotation_euler=(V((0,0,.45))-lamp.location).to_track_quat('-Z','Y').to_euler()
s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast'
b.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.001))
ground=b.context.object
mat=b.data.materials.new('Slate');mat.diffuse_color=(.016,.045,.044,1);mat.use_nodes=True;mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=mat.diffuse_color;ground.data.materials.append(mat)
view(.21,.1);still('Preview')
s.render.resolution_x=s.render.resolution_y=960
s.cycles.samples=8
for k,a in enumerate([0,pi/2,pi]):
 view(a,.066);still('Angle'+str(k))
ground.hide_render=True
s.render.engine='BLENDER_WORKBENCH'
s.world.color=(.012,.024,.028)
sh.studio_light='studio.sl'
s.display.render_aa='FXAA'
s.render.resolution_x=1280;s.render.resolution_y=960;cam.ortho_scale=1.56
for t in range(180):
 s.frame_set(t+1);view(.24+2*pi*t/180,.105);still('frames/%03d'%t)
