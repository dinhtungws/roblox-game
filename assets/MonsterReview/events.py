import bpy,math
from mathutils import Vector
from pathlib import Path
w=Path(__file__).parent
for i in (31,32):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(str(w.parent/'models/monsters/SlashForMonster.blend')) as (a,b):
        b.collections=[n for n in a.collections if n.startswith(str(i)+' ')]
    col=b.collections[0];bpy.context.scene.collection.children.link(col)
    for o in col.objects:o.location=(0,0,0)
    pts=[v.co for o in col.objects for v in o.data.vertices]
    size=max(max(p[j] for p in pts)-min(p[j] for p in pts) for j in (0,2))
    h=max(p.z for p in pts)*.5
    def aim(o):o.rotation_euler=(Vector((0,0,h))-o.location).to_track_quat('-Z','Y').to_euler()
    for pos,en in [((-2,-3,4),282),((2,-2,2),187),((1,2,3),260)]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        l=bpy.context.object;l.data.energy=en;l.data.size=3;aim(l)
    bpy.ops.object.camera_add(location=(.74,-6,h+.32))
    scene=bpy.context.scene;cam=scene.camera=bpy.context.object;aim(cam)
    cam.data.type='ORTHO';cam.data.ortho_scale=size*1.08
    scene.render.engine='CYCLES';scene.cycles.samples=5;scene.cycles.use_denoising=True
    scene.render.resolution_x=448;scene.render.resolution_y=448;scene.render.resolution_percentage=100
    scene.render.film_transparent=True;scene.render.filepath=str(w/f'event{i}.png')
    bpy.ops.render.render(write_still=True)
