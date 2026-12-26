import bpy as b,math
from mathutils import Vector as V
from pathlib import Path
p=Path(__file__).parent
s=b.context.scene
col=b.data.collections['01 Root Colossus']
for c in list(b.data.collections):
 if c!=col:b.data.collections.remove(c)
parts={o['RigName']:o for o in col.objects}
for j,o in parts.items():
 print(j,[tuple(round(i,3) for i in o.bound_box[k]) for k in [0,6]])
cam=b.data.cameras.new('Portrait')
eye=b.data.objects.new('Camera',cam);s.collection.objects.link(eye);s.camera=eye
cam.type='ORTHO';cam.ortho_scale=1.28
def view(a,h=.12):
 eye.location=(3*math.sin(a),-3*math.cos(a),.47+3*h)
 eye.rotation_euler=(V((0,0,.47))-eye.location).to_track_quat('-Z','Y').to_euler()
view(.38)
s.render.engine='BLENDER_WORKBENCH'
sh=s.display.shading;sh.light='STUDIO';sh.color_type='MATERIAL';sh.show_cavity=True;sh.cavity_type='BOTH'
s.world=b.data.worlds.new('Forest');s.world.color=(.012,.024,.028)
s.render.resolution_x=s.render.resolution_y=600
s.render.resolution_percentage=100
def still(n):
 s.render.filepath=str(p/(n+'.png'));b.ops.render.render(write_still=True)
still('Base')
