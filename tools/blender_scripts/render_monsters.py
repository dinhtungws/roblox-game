import bpy,math
from mathutils import Vector
from pathlib import Path
scene=bpy.context.scene
folder=Path(bpy.data.filepath).parent
scene.render.engine='CYCLES'
scene.cycles.samples=2
scene.cycles.use_denoising=True
scene.render.image_settings.file_format='PNG'
scene.world=bpy.data.worlds.new("Night")
scene.world.color=(.036,.054,.095)
bpy.ops.object.camera_add()
cam=bpy.context.object
scene.camera=cam;cam.data.type='ORTHO'
def aim(o,point):
    o.rotation_euler=(Vector(point)-o.location).to_track_quat('-Z','Y').to_euler()
for xyz,power,col in [((-3,-4,5),470,(1,.88,.75)),((2,1,3),360,(.47,.75,1)),((3,-4,1),152,(.85,.87,1))]:
    bpy.ops.object.light_add(type='AREA',location=xyz)
    light=bpy.context.object;light.data.energy=power;light.data.color=col;light.data.shape='DISK';light.data.size=3;aim(light,(0,0,0))
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
def render(ids,cols,rows,width,height,name):
    dx=1.64 if cols>1 else 1.17;dy=dx*cols*height/width/rows
    for k,col in enumerate(sorted(scene.collection.children,key=lambda x:x.name)):
        col.hide_render=k+1 not in ids
        if col.hide_render:continue
        l=ids.index(k+1)
        pts=[v.co for o in col.objects for v in o.data.vertices]
        x=(l%cols-(cols-1)*.5)*dx
        z=((rows-1)*.5-l//cols)*dy
        for o in col.objects:
            o.rotation_euler=(.135,0,.31)
            o.location=(x,.068,z-max(v.z for v in pts)*.495)
    cam.location=(0,-9,0);aim(cam,(0,0,0));cam.data.ortho_scale=dx*cols
    scene.render.resolution_x=width;scene.render.resolution_y=height;scene.render.resolution_percentage=100
    scene.render.filepath=str(folder/(name+'.png'));bpy.ops.render.render(write_still=True)
if 'sheet' not in __import__('sys').argv:render([1],1,1,768,840,'GuardianStudy')
render(list(range(1,33)),6,6,1800,1548,'Collection')
if 'sheet' not in __import__('sys').argv:render([1,9,18,25],2,2,1400,1100,'Closeups')
