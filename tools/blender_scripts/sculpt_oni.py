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

def gem(p,s,c,tilt=0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,location=p)
    obj=paint(c)
    obj.scale=s
    obj.rotation_euler.y=tilt
purple='391b97'
dark='170d4a'
ice='47dfff'
gem((0,0,0),(.79,.52,.85),purple)
gem((0,0,.98),(.80,.62,.78),purple)
gem((0,-.44,.84),(.69,.29,.48),dark)
for i in range(3):
    gem((0,-.06,.30+i*.085),(.65,.57,.15),red if i%2 else 'b01138')
for side in (-1,1):
    def v(x,y,z): return (x*side,y,z)
    def spike(a,b,r,c): rod(v(*a),v(*b),r,.006,c)
    gem(v(.43,0,-.82),(.32,.31,.50),purple)
    gem(v(.49,-.18,-1.18),(.41,.55,.25),dark)
    gem(v(.98,0,.24),(.47,.48,.48),'1260bf')
    gem(v(1.14,0,-.24),(.32,.36,.52),purple)
    gem(v(1.32,-.17,-.73),(.43,.46,.53),purple)
    for j in range(3):
        spike((1.10+.21*j,-.46,-.78),(1.02+.21*j,-.56,-1.31+.06*j),.145,dark)
        spike((.30+.2*j,-.46,-1.19),(.34+.23*j,-.92,-1.34),.13,'6974c9')
        spike((.88+.15*j,0,.37-j*.09),(1.03+j*.32,.02,1.10-.28*j),.21,ice if j!=1 else '1098f8')
    for j in range(7):
        a=j*pi*2/7
        for x,z,r in [(1.23,-.35,.36),(.45,-.99,.28)]:
            gem(v(x+cos(a)*r,sin(a)*r,z),(.17,.18,.18),snow)
        gem(v(.51+.06*j,-.36,.39+.067*j),(.18,.18,.23),snow)
    gem(v(.31,-.697,.96),(.24,.055,.116),'4dfff9',-.46*side)
    gem(v(.34,-.70,1.17),(.37,.08,.09),'13072d',-.52*side)
    spike((.25,-.66,.59),(.22,-.81,.85),.085,snow)
    spike((.56,0,.98),(1.15,.04,1.27),.19,purple)
    last=v(.45,-.06,1.44)
    for j in range(1,14):
        a=2.68-j*.31
        p=v(1.02+.53*cos(a),-.08-.028*j,1.39+.54*sin(a))
        rod(last,p,.32-.022*j,.30-.022*j,'ffcf41' if j%3 else 'e48516')
        last=p
    spike((.12,-.50,.28),(.23,-.62,-.61),.16,red)
for i in range(5):
    a=i*2*pi/5
    rod((0,-.72,.10),(.42*sin(a),-.72,.1+.42*cos(a)),.175,.01,gold)
gem((0,-.81,.1),(.13,.1,.13),'fff78a')
bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=str((out/'Oni.blend').resolve()))
bpy.ops.export_scene.fbx(filepath=str((out/'Oni.fbx').resolve()))
v,f=[],[]
for obj in bpy.context.scene.objects:
    mesh=obj.data
    mesh.calc_loop_triangles()
    for tri in mesh.loop_triangles:
        f.append(struct.pack('<HHH',*(len(v)+i for i in tri.vertices))+bytes.fromhex(obj.active_material.name))
    for vertex in mesh.vertices:
        x,y,z=obj.matrix_world@vertex.co
        v.append(struct.pack('<hhh',*(round(i*1000) for i in (-x,z,y))))
data=struct.pack('<H',len(v))+b''.join(v+f)
Path('src/client/Modules/OniData.luau').write_text('return "'+base64.b64encode(data).decode()+'"\n')
print(len(v),len(f),len(data))
