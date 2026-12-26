import bpy as b, math
from math import sin,cos,pi
from mathutils import Vector,Euler
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
mats=[]
for name,c,metal in [('Ink',0x073b35,.32),('Jade',0x0b8460,.48),('Spring',0x44ce88,.4),('Mint',0xb7ffdc,.65),('Gold',0xf4b644,.72),('Lime',0xc9ec73,.45),('Pine',0x125946,.32)]:
 m=b.data.materials.new(name);m.use_nodes=True
 p=m.node_tree.nodes['Principled BSDF'].inputs
 p['Base Color'].default_value=tuple(((c>>k&255)/255)**2.2 for k in [16,8,0])+(1,)
 p['Metallic'].default_value=metal;p['Roughness'].default_value=.29
 mats.append(m)
V=[];F=[];M=[]
def loft(rows,colors):
 n=len(rows[0]);a=len(V)
 for r in rows:V.extend(r)
 F.append(tuple(reversed(range(a,a+n))));M.append(colors[0])
 for i in range(len(rows)-1):
  for j in range(n):
   x=a+i*n+j;y=a+i*n+(j+1)%n
   F.append((x,y,y+n,x+n));M.append(colors[i] if len(colors)==len(rows)-1 else colors[j])
 F.append(tuple(range(len(V)-n,len(V))));M.append(colors[-1])
def turn(rows,colors,n=10):
 loft([[(r*cos(j*2*pi/n),r*sin(j*2*pi/n),z) for j in range(n)] for z,r in rows],colors)
turn([(-.175,.039),(-.17,.046),(-.16,.046),(-.153,.04),(-.13,.032),(.123,.032),(.139,.043),(.15,.042)],[5,4,2,1,0,1,4])
for z in [-.087,0,.087]:
 turn([(z-.006,.032),(z-.003,.035),(z+.003,.035),(z+.006,.032)],[1,2,1])
for side in [0,pi]:
 for k in [-1,0,1]:
  for d in [-1,1]:
   rows=[]
   for t,w in [(0,.002),(.44,.010),(1,.0003)]:
    a=side-.5+t*(.6+d*.84)
    rows.append([((.032+r)*sin(a)+x*cos(a),-(.032+r)*cos(a)+x*sin(a),k*.087-.037+.073*t) for x,r in [(w,0),(0,.004),(-w,0),(0,-.003)]])
   loft(rows,[2,1,0,0])
turn([(.139,.038),(.143,.081),(.147,.091),(.15,.093),(.158,.093),(.162,.089),(.165,.08),(.169,.046),(.19,.039),(.197,.039)],[0,1,5,4,5,1,0,1,4],16)
profile=[(1,0),(.81,.43),(.19,.73),(.12,.94),(0,1),(-.12,.94),(-.19,.73),(-.81,.43),(-1,0),(-.81,-.43),(-.19,-.73),(-.12,-.94),(0,-1),(.12,-.94),(.19,-.73),(.81,-.43)]
loft([[(x*w,y*h,z) for x,y in profile] for z,w,h in [(.184,.035,.021),(.214,.051,.023),(.25,.048,.022),(1.04,.038,.017),(1.135,.027,.013),(1.24,.0002,.0001)]],[3,1,0,2,1,0,1,3,3,1,0,2,1,0,1,3])
for i in range(6):
 z=.32+i*.137;h=.022-(z-.25)*.0063
 loft([[(r*.011*cos(j*pi/4),r*h*sin(j*pi/4),z+dz) for j in range(8)] for dz,r in [(-.007,.91),(-.003,1.12),(.002,1.13),(.006,.95)]],[1,2,1])
mesh=b.data.meshes.new('ThanhTruc');mesh.from_pydata(V,[],F)
for m in mats:mesh.materials.append(m)
for f,i in zip(mesh.polygons,M):f.material_index=i
print('tris',sum(len(f)-2 for f in F))
ob=b.data.objects.new('ThanhTruc',mesh);s.collection.objects.link(ob)
b.context.preferences.filepaths.save_version=0;b.ops.wm.save_as_mainfile(filepath=b.path.abspath('//ThanhTruc.blend') if b.data.filepath else __import__('os').path.abspath('ThanhTruc.blend'))
b.ops.export_scene.gltf(filepath=b.path.abspath('//ThanhTruc.glb'))
s.world=b.data.worlds.new('Studio');s.world.color=(.38,.46,.5)
s.render.engine='CYCLES';s.cycles.samples=3;s.world.color=(.008,.022,.026);s.view_settings.view_transform="Khronos PBR Neutral"
def point(o,pos):
 o.location=pos;o.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
for pos,power,size in [((-1,-1,2),90,1.4),((1,-2,-1),65,1),((0,1,1),120,1)]:
 b.ops.object.light_add(type='AREA');l=b.context.object;l.data.energy=power;l.data.size=size;point(l,pos)
b.ops.object.camera_add();s.camera=b.context.object;point(s.camera,(0,-4,0));s.camera.data.type='ORTHO';s.camera.data.ortho_scale=1.58
for i,(z,tilt,roll) in enumerate([(.29,0,.22),(0,0,1.48),(-.30,.81,.49)]):
 o=ob.copy();s.collection.objects.link(o);o.rotation_euler=Euler((0,pi/2,tilt)).to_quaternion().to_euler()
 o.rotation_mode='QUATERNION';o.rotation_quaternion=Euler((0,pi/2,tilt)).to_quaternion()@Euler((0,0,roll)).to_quaternion()
 o.location=Vector((0,0,z))-o.rotation_quaternion@Vector((0,0,.5325))
ob.hide_render=True
s.render.resolution_x=1600;s.render.resolution_y=875;s.render.filepath='//Views.png'
b.ops.render.render(write_still=True)
im=b.data.images.load(b.path.abspath('//Views.png'));im.scale(768,420);im.save(filepath=b.path.abspath('//Check.png'))

