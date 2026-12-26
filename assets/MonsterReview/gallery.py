import bpy,sys,math,json
from pathlib import Path
from mathutils import Vector
base=Path(__file__).resolve().parent
names=json.loads((base/'names.json').read_text())
g,side,res=map(int,sys.argv[-3:])
titles=['MEADOW','DESERT','SNOW','ROBOT','ALIEN','WINTER EVENT']
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.render.engine='CYCLES';s.cycles.samples=3 if res>320 else 1;s.cycles.use_denoising=True
s.view_settings.look='AgX - Medium High Contrast'
s.world=bpy.data.worlds.new('Night');s.world.color=(.018,.033,.062)
cols=2 if g==5 else 3
bpy.ops.object.camera_add(location=(0,-20,0),rotation=(math.pi/2,0,0))
s.camera=bpy.context.object;s.camera.data.type='ORTHO';s.camera.data.ortho_scale=4.25*cols
s.render.resolution_x=res*cols;s.render.resolution_y=res*(1 if g==5 else 2);s.render.resolution_percentage=100
def light(p,w,c):
 bpy.ops.object.light_add(type='AREA',location=p)
 o=bpy.context.object;o.rotation_euler=(-Vector(p)).to_track_quat('-Z','Y').to_euler()
 o.data.energy=w;o.data.size=10;o.data.color=c
light((-6,-9,7),2040,(1,.9,.78));light((6,-7,2),1260,(.7,.86,1));light((0,4,6),2300,(.58,.79,1))
def label(t,x,z,size,c):
 bpy.ops.object.text_add(location=(x,-4,z),rotation=(math.pi/2,0,0))
 f=bpy.context.object.data;f.body=t;f.align_x='CENTER';f.align_y='CENTER';f.size=size
 m=bpy.data.materials.new(t);m.use_nodes=True;n=m.node_tree;e=n.nodes.new('ShaderNodeEmission');e.inputs[0].default_value=(*c,1);n.links.new(e.outputs[0],n.nodes['Material Output'].inputs[0]);f.materials.append(m)
accent=[(.4,1,.52),(1,.65,.25),(.31,.88,1),(.96,.54,.26),(.87,.43,1),(.36,.94,.9)][g]
for j in range(2 if g==5 else 6):
 i=g*6+j+1
 x=(j%cols-(cols-1)/2)*4.25;z=(0 if g==5 else 2.125-4.25*(j//3))
 if i==1:
    label('MONSTER',x,z+.28,.63,(1,1,1));label('MEADOW   /   02 - 06',x,z-.32,.27,accent);continue
 with bpy.data.libraries.load(str(next((base/'models').glob(f'{i:02} *.blend')))) as (a,b):b.objects=a.objects
 bpy.ops.object.empty_add(location=(x,0,z+.19))
 root=bpy.context.object
 for o in b.objects:
    s.collection.objects.link(o);o.parent=root
    if o.name==names[i-1]:h=o.dimensions.z
 for o in b.objects:o.location.z-=h*.5
 root.rotation_euler=(.07,0,1.18 if side else .18)
 label(names[i-1],x,z-1.57,.282,(1,1,1))
 label(f'{i:02}    /    '+titles[g],x,z-1.91,.16,accent)
s.render.filepath=str(base/'renders'/(titles[g]+('_side' if side else '')+'.png'))
bpy.ops.render.render(write_still=True)
