from pathlib import Path
import bpy, json
here=Path.cwd()/'tools/blender_scripts'
script=(here/'monster_vis40.py').read_text(encoding='utf-8-sig')
exec(script[script.index('render=(here/'):])
folder=Path(bpy.data.filepath).parent
stats=json.loads((folder/'counts.json').read_text())
stats['chick']={'source':5602}
for key,info in stats.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(folder/'FBX'/(key+'.fbx')))
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
    assert {'Head','Body'}<={o.get('RigName') for o in meshes},key
    assert sum(len(o.data.loop_triangles) for o in meshes)==info['source'],key
print('PASS',len(stats),'FBX')
