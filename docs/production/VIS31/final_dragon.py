import bpy as b, math as m, random, os
from mathutils import Vector
from pathlib import Path
os.chdir(Path(__file__).parent)
Path("Final").mkdir(exist_ok=True)
os.chdir("Final")
b.ops.wm.read_factory_settings(use_empty=True)
S=b.context.scene
S.render.engine='CYCLES'
S.cycles.samples=2
S.render.threads_mode="FIXED"
S.render.threads=12
S.view_settings.exposure=-.6
S.render.resolution_x=1200
S.render.resolution_y=675
S.view_settings.view_transform='Standard'
S.world=b.data.worlds.new('Dusk')
S.world.node_tree.nodes.get("Background").inputs[0].default_value=(.035,.12,.48,1)
random.seed(8)
def mat(name,h,e=0):
 a=b.data.materials.new(name);a.use_nodes=True
 c=tuple((i/255)**2.2 for i in bytes.fromhex(h))+(1,)
 a.diffuse_color=c
 p=a.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=c
 p.inputs['Roughness'].default_value=.65
 p.inputs['Emission Color'].default_value=c
 p.inputs['Emission Strength'].default_value=e
 return a
white=mat('Pearl','fffaff',.23);ice=mat('Glacier','c6ccff',.19);shadow=mat('Lilac','9899df',.18);ink=mat('Obsidian','100d2f');black=mat('Pupil','020212');cyan=mat('Aurora','03ebff',2);glint=mat('Starlight','fff4ff',8);pink=mat('Nova','ff42ee',5)
pal=[mat('Nebula'+str(i),h,.46) for i,h in enumerate(['91fdff','608aff','7143ed','da36fb','9825ee','4421b9','21107e','100b52'])]
part='Body'
def point(x,y,d):return Vector((x,d,545-y))*.01
def make(v,f,c):
 mesh=b.data.meshes.new(part);mesh.from_pydata(v,[],f);mesh.update()
 obj=b.data.objects.new(part,mesh);S.collection.objects.link(obj);obj.data.materials.append(c);obj['joint']=part
 return obj
def cube(x,y,d,w,h,l,c=white,r=0):
 v=[]
 for i in range(8):
  a=(i%2-.5)*w;q=((i>>1)%2-.5)*h
  v.append(point(x+a*m.cos(r)-q*m.sin(r),y+a*m.sin(r)+q*m.cos(r),d+((i>>2)-.5)*l))
 make(v,[(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)],c)
def bar(s,x,y,X,Y,d,w,l,c):
 cube(s*(x+X)/2,(y+Y)/2,d,m.hypot(X-x,Y-y)+1,w,l,c,m.atan2(Y-y,s*(X-x)))
def jewel(x,y,d,w,h,c):
 v=[point(x+w*m.cos(i*m.pi/2),y+h*m.sin(i*m.pi/2),d) for i in range(4)]+[point(x,y,d-w*.6),point(x,y,d+w*.6)]
 make(v,[(i,4,(i+1)%4) for i in range(4)]+[(i,(i+1)%4,5) for i in range(4)],c)
cube(0,456,27,122,84,193,ice)
cube(0,445,10,135,61,140,white)
cube(0,464,-67,102,54,21,ice)
cube(0,439,-78,111,16,13)
cube(0,486,-55,88,20,36,shadow)
for i in range(15):
 cube(42*m.sin(i*.28),464+25*m.sin(i*.37),126+14*i,66-i*4,55-i*3,20,cyan if i>12 else ice)
for i in range(6):cube(0,401+i*3,2+i*22,15,22,16,white)
part='Head'
cube(0,384,-99,113,71,80,ice)
cube(0,368,-110,103,51,73)
cube(0,344,-95,84,12,63)
cube(0,339,-89,55,10,54,ice)
cube(0,391,-144,45,57,21,white)
cube(0,405,-159,43,44,31,ice)
cube(0,427,-149,45,9,39,shadow)
cube(0,371,-154,29,19,15)
cube(0,361,-149,21,9,10)
for s in (-1,1):
 part='Head'
 cube(s*32,386,-149,39,33,8,ink)
 cube(s*29,387,-154,23,27,5,cyan)
 cube(s*26,387,-158,14,22,4,black)
 cube(s*25,384,-161,3,4,2,cyan)
 cube(s*15,405,-175,4,10,2,ink)
 cube(s*42,411,-126,26,14,44,white,-s*.28)
 cube(s*53,383,-128,8,42,31)
 cube(s*32,365,-150,41,10,10,white,s*.05)
 for i in range(7):
  cube(s*[35,37,40,42,44,44,42][i],338-8*i,-89+i*4,28-i*1.9,11,28-i*1.8,[white,ice,white,ice,cyan,cyan,cyan][i],s*(.22 if i>=5 else 0))
 for back in (0,1):
  part=('Hind' if back else 'Fore')+str(s)
  d=91 if back else -43
  x=54 if back else 76
  cube(s*x,450,d,43,62,55,white)
  cube(s*x,472,d,37,46,44,ice)
  cube(s*x,501,d,38,49,43,ice)
  cube(s*x,527,d-8,47,18,60,white)
  for k in [-1,0,1]:cube(s*x+15*k,536,d-37,10,16,20,ink)
  if not back:
   for i in range(3):cube(s*(74+i*3),424+i*9,d,40,11,62,white if i%2==0 else ice)
   cube(s*81,495,d,38,6,48,cyan)
   cube(s*88,501,d,22,5,48,cyan)
 part='Wing'+str(s)
 for i in range(22):
  x=61+i*15
  y=410-(x-61)*1.33 if x<196 else 230-(x-196)*.145 if x<306 else 214+(x-306)*.81
  base=421-(x-61)*.38
  height=max(8,base-y+random.uniform(-15,13))
  if i in [6,13,17]:height+=34
  d=19+21*m.sin(i*.22)
  for j in range(6):
   col=pal[max(0,min(7,int(j+1.65*m.sin(i*.66+j*.48)+1)))]
   cube(s*x,y+height*(j+.5)/6,d+random.uniform(-5,5),17,height/6+3,14,col)
  if height>60:
   jewel(s*x,y+height,d,8,14,pal[6])
   for j in range(2):
    yy=y+random.uniform(.22,.94)*height
    xx=s*(x+random.uniform(-6,6));w=random.uniform(2,7)
    jewel(xx,yy,d-22,w*.22,w*1.72,glint)
    jewel(xx,yy,d-22,w*1.35,w*.21,pink if j else cyan)
 for x,y,X,Y,w in [(57,408,161,249,27),(161,249,184,226,30),(184,226,302,209,27),(302,209,383,279,16)]:
  bar(s,x,y,X,Y,-5,w,37,ice)
  bar(s,x,y-7,X,Y-7,-24,w*.5,6,white)
 for x,y in [(161,246),(184,224),(301,209)]:cube(s*x,y,-7,27,26,40,white)
 for j in range(20):
  a=j*.32
  cube(s*(110+30*m.sin(a)),286-30*m.cos(a),-1,15,16,16,pal[5],s*a)
 bar(s,110,256,155,261,0,12,14,pal[5])
 for j in range(25):
  x=64+j*7
  cube(s*x,423-49*(j/24)**1.8,-7,10,5,6,pink,-s*.42*j/24)
for s in [-1,1]:
 part='Wing'+str(s)
 for j in range(15):
  cube(s*(82+j*6),412-26*m.sin(j*.24),-10,9,4,5,cyan,-s*.67*m.cos(j*.24))
for joint in sorted(set(o['joint'] for o in S.objects)):
 b.ops.object.select_all(action='DESELECT')
 for o in S.objects:
  if o['joint']==joint:o.select_set(True);b.context.view_layer.objects.active=o
 b.ops.object.join();b.context.object.name=joint
print('TRIS',sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in S.objects))
b.ops.export_scene.fbx(filepath=os.path.abspath('WhiteDragon.fbx'),object_types={'MESH'},bake_anim=False)
def aim(o,target):o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
for pos,power,color in [((-4,-5,8),620,(1,.89,1)),((5,-3,6),450,(.64,.8,1)),((0,4,6),790,(.6,.52,1))]:
 b.ops.object.light_add(type='AREA',location=pos);o=b.context.object;o.data.energy=power;o.data.color=color;o.data.shape='DISK';o.data.size=5;aim(o,(0,0,1))
b.ops.object.camera_add();cam=b.context.object;S.camera=cam;cam.data.type='ORTHO'
tree=b.data.node_groups.new('Glow','CompositorNodeTree');S.compositing_node_group=tree
tree.interface.new_socket(name='Image',in_out='OUTPUT',socket_type='NodeSocketColor')
a=tree.nodes.new('CompositorNodeRLayers');g=tree.nodes.new('CompositorNodeGlare');g.inputs['Type'].default_value='Fog Glow';out=tree.nodes.new('NodeGroupOutput')
tree.links.new(a.outputs[0],g.inputs[0]);tree.links.new(g.outputs[0],out.inputs[0])
for name,pos,scale in [('Front',(0,-14,1.78),8.6),('ThreeQuarter',(7,-12,5),8.9),('Back',(0,14,4),9),('Side',(14,0,3),7.6),('Top',(0,-.01,15),10)]:
 cam.location=pos;cam.data.ortho_scale=scale;aim(cam,(0,.3,1.72))
 S.render.filepath=os.path.abspath(name+'.png')
 if name=='Front':b.ops.wm.save_as_mainfile(filepath=os.path.abspath('WhiteDragon.blend'))
 b.ops.render.render(write_still=True)
