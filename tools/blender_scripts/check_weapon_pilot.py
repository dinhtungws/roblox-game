"""Offline round-trip checks. Run with Blender --background --python-exit-code 1 --python."""
import bpy
import json
from pathlib import Path
from mathutils import Vector

root=Path(__file__).resolve().parents[2]/'assets/models/weapon_pilot'
for manifest in sorted(root.glob('*/manifest.json')):
    data=json.loads(manifest.read_text())
    code=data['variant']
    file=manifest.parent/manifest.parent.name
    expected={p['name']:p for p in data['parts']}
    assert 6000 <= data['triangles'] <= 12000
    sizes=[]
    for ext in ('.blend','.glb','.fbx'):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        path=str(file.with_suffix(ext))
        if ext=='.blend':
            bpy.ops.wm.open_mainfile(filepath=path,load_ui=False)
        elif ext=='.glb':
            bpy.ops.import_scene.gltf(filepath=path)
        else:
            bpy.ops.import_scene.fbx(filepath=path)
        objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
        assert set(expected)=={o.name for o in objs}, [code,ext,[o.name for o in objs]]
        pts=[]
        for o in objs:
            me=o.data
            part=expected[o.name]
            assert len(me.loop_triangles)==part['triangles']
            assert len(me.uv_layers)>=1 and me.materials[0]
            assert all(-.001<=min(v.uv) and max(v.uv)<=1.001 for v in me.uv_layers[0].data)
            tiny=sum(p.area<1e-13 for p in me.polygons)
            assert not tiny, (code,ext,o.name,tiny)
            assert (o.matrix_world.translation-Vector(part['origin_m'])).length<.00005,(code,o.name,o.location)
            pts.extend(o.matrix_world@v.co for v in me.vertices)
        textures=[n.image for n in objs[0].data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image]
        if ext!='.fbx':
            assert len(textures)>=3 and all(tuple(im.size)==(1024,1024) for im in textures)
            assert all(im.packed_file for im in textures)
        dims=Vector(max(a)-min(a) for a in zip(*pts))
        sizes.append(dims)
        print('ROUNDTRIP',code,ext,'triangles',data['triangles'],'images',len(textures),'meters',tuple(round(v,4) for v in dims),flush=True)
    assert all((s-sizes[0]).length<.0001 for s in sizes)
print('All pilot exports verified.')
