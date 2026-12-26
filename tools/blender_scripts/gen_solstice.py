import bpy, base64, struct
from math import sin,cos,pi
from mathutils import Vector
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
out=Path('assets/models/solstice')
out.mkdir(exist_ok=True,parents=True)
gold='ffb11b'
snow='efffff'
red='f52a42'
def paint(c):
    o=bpy.context.object
    m=bpy.data.materials.get(c) or bpy.data.materials.new(c)
    m.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(c))+(1,)
    o.data.materials.append(m)
    return o
def orb(p,s,c):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,location=p)
    paint(c).scale=s
def rod(a,b,r,t,c):
    a,b=Vector(a),Vector(b)
    bpy.ops.mesh.primitive_cone_add(vertices=8,radius1=r,radius2=t,depth=(b-a).length,location=(a+b)/2)
    paint(c).rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
orb((0,0,0),(1,1,1.24),'132b74')
orb((0,0,.36),(.955,.955,1.07),red)
for i in range(16):
    a=i*pi/8
    orb((.94*sin(a),.94*cos(a),.12+.13*cos(2*a)),(.26,.26,.22),snow)
    orb((.83*sin(a),.83*cos(a),-.64),(.087,)*3,gold)
for s in [-1,1]:
    rod((s*.45,0,1),(s*.84,0,1.46),.29,.14,gold)
    rod((s*.84,0,1.44),(s*.85,0,1.95),.15,0,'fff78a')
    for i in range(3):
        a=(s*.81,.17,.28-i*.21)
        b=(s*(1.88-i*.21),.25,1.05-i*.47)
        rod(a,b,.29,.015,'18eac8' if i!=1 else '1097c2')
        rod((a[0],0,a[2]+.21),b,.085,.02,gold)
    for i in range(3):
        a=i*pi/3
        d=Vector((.17*sin(a),0,.17*cos(a)))
        p=Vector((s*.51,-.84,.76))
        rod(p-d,p+d,.035,.035,snow)
for i in range(5):
    a=i*2*pi/5
    rod((0,-1.19,.14),(.52*sin(a),-1.19,.14+.52*cos(a)),.24,.012,gold)
orb((0,-1.37,.14),(.16,.09,.16),'89ffff')
bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=str((out/'Starwing.blend').resolve()))
bpy.ops.export_scene.fbx(filepath=str((out/'Starwing.fbx').resolve()))
v,f=[],[]
for obj in bpy.context.scene.objects:
    mesh=obj.data
    mesh.calc_loop_triangles()
    for tri in mesh.loop_triangles:
        f.append(struct.pack('<HHH',*(len(v)+i for i in tri.vertices))+bytes.fromhex(obj.active_material.name))
    for vertex in mesh.vertices:
        x,y,z=obj.matrix_world@vertex.co
        v.append(struct.pack('<hhh',*(round(i*1000) for i in (x,z,-y))))
data=struct.pack('<H',len(v))+b''.join(v+f)
Path('src/client/Modules/StarwingData.luau').write_text('return "'+base64.b64encode(data).decode()+'"\n')
print(len(v),len(f),len(data))
