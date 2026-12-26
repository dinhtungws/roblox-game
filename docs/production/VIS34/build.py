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
  bm.to_mesh(o.data);bm.free()
def material(name,alpha=False):
 m=b.data.materials.new(name);m.use_nodes=True
 nt=m.node_tree;bs=nt.nodes.get('Principled BSDF')
 tex=nt.nodes.new('ShaderNodeTexImage');tex.image=b.data.images.load(str(p/(name+'.png')));tex.image.pack()
 tex.location=(-420,200);nt.links.new(tex.outputs[0],bs.inputs['Base Color'])
 if alpha:nt.links.new(tex.outputs[1],bs.inputs['Alpha'])
 bs.inputs['Roughness'].default_value=.75
 return m
wood=material('Bark');leaves=material('Canopy',True)
for j,o in parts.items():
 if j.startswith('Light'):continue
 me=o.data;uv=me.uv_layers.new()
 for i,m in enumerate(me.materials):
  if m.name.endswith(('_A','_P')) or m.name.startswith('Cedar'):me.materials[i]=wood
 for f in me.polygons:
  for l in f.loop_indices:
   x,y,z=me.vertices[me.loops[l].vertex_index].co
   uv.data[l].uv=((x+.52*y+.18*z)*2.4+.5,z*1.35+.37*y)
 if not j.startswith(('Arm','Leg')):continue
 side=1 if j.endswith('R') else -1
 idx=len(me.materials);me.materials.append(wood);me.materials.append(leaves)
 bm=bmesh.new();bm.from_mesh(me);layer=bm.loops.layers.uv.active
 def join(a,c,mat,reverse=False):
  for k in range(len(a)-1):
   for tri in [(a[k],c[k],c[k+1]),(a[k],c[k+1],a[k+1])]:
    if (side<0)!=reverse:tri=tri[::-1]
    f=bm.faces.new([pt for pt,uv in tri]);f.material_index=idx+mat;f.smooth=True
    for loop,(_,uv) in zip(f.loops,tri):loop[layer].uv=uv
 def point(pt,u,v):
  return bm.verts.new((side*pt.x,pt.y,pt.z)),(u,v)
 def leaf(origin,d,w,length,drop,hue,tilt):
  tangent=V((-d.y,d.x,0));curl=rng.uniform(-.038,.038);roll=rng.uniform(-.6,.6)
  for i in range(5):
   t=i/4;theta=tilt+roll*t
   mid=origin+length*t*d+tangent*curl*t*t+V((0,0,.046*sin(pi*t)-drop*t*t))
   row=[]
   for k in (-1,0,1):
    pt=mid+k*w*(tangent*cos(theta)+V((0,0,sin(theta))))+V((0,0,.014*(1-abs(k))*sin(pi*t)))
    row.append(point(pt,((hue%2)+.5+k*.499)/2,(1-hue//2+.001+.998*t)/2))
   if i:join(prev,row,1)
   prev=row
 if j.startswith('Arm'):
  for tier,n in enumerate([10,9,7]):
   for k in range(n):
    a=(k/(n-1)-.5)*4.24+rng.uniform(-.11,.11)+tier*.08
    d=V((cos(a),sin(a),0))
    base=V((.246,-.009,.67+.017*tier))+d*.035
    leaf(base,d,rng.uniform(.051,.072),(.325-.038*tier)*rng.uniform(.91,1.07)*(1-.34*abs(d.y)),.142-.066*tier+rng.uniform(-.03,.028),rng.choice([[2,3,2],[1,2,1],[0,0,1]][tier]),rng.uniform(-.38,.38))
 else:
  for q,(steps,num,thick) in enumerate([(20,5,.037),(20,5,.028),(12,4,.016),(12,4,.013)]):
   def path(t):
    angle=[-2.96,.08,-.6,-2.4][q]+[5.96,-6.35,-3.8,3.85][q]*t+.19*sin(9*t+q)+side*.33
    z=.044+.162*t+.021*sin(t*8+q+side*.43)+(.027 if q==2 else 0)
    r=.076+.023*sin(pi*t)+.013*sin(9*t+q)+(.013 if q>1 else 0)
    return V((.228-.043*t+r*cos(angle),-.029+r*sin(angle),z))
   for i in range(steps+1):
    t=i/steps;pt=path(t);axis=(path(t+.001)-path(t-.001)).normalized()
    u=axis.cross(V((0,0,1))).normalized();v=axis.cross(u)
    radius=thick*(.36+.7*sin(pi*t)**.5)*(.95+.12*sin(14*t+q))
    row=[]
    for k in range(num):
     a=k*2*pi/num+1.57*t
     row.append(point(pt+radius*(cos(a)*u+sin(a)*v),k/num*.54,t*1.19+q*.22))
    row.append((row[0][0],(.54,t*1.19+q*.22)))
    if i:join(prev,row,0,True)
    prev=row
  for k in range(4):
   a=-2.1+.54*k;d=V((cos(a),sin(a),0))
   leaf(V((.203,-.029,.1+.043*(k%2)))+d*.087,d,.012,.041,-.009,1+k%3,.28)
 bm.to_mesh(me);bm.free()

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
s.render.engine='BLENDER_WORKBENCH'
sh.color_type='TEXTURE';sh.studio_light='paint.sl'
cam.ortho_scale=1.35
view(.26,.12);still('Fast')
