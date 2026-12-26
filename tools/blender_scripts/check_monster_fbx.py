import bpy,json
from pathlib import Path
base=Path(__file__).resolve().parents[2]/'assets/models/monsters'
counts=json.loads((base/'triangles.json').read_text())
assert len(counts)==32
for name,expected in counts.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(base/(name.replace(' ','_')+'.fbx')))
    objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
    assert {'Body','Head'}<={o.get('RigName') for o in objects},name
    actual=sum(len(o.data.loop_triangles) for o in objects)
    assert actual==expected,(name,actual,expected)
print('Verified',len(counts),'FBX files,',sum(counts.values()),'triangles')
