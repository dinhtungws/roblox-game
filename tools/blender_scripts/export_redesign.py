"""Run in Blender after shape_redesign.py. Coordinates are studs for native Studio import."""
import bpy, bmesh, json
from pathlib import Path
from mathutils import Vector
root=Path.cwd()
folder=root/'assets/models/weapon_redesign'
folder.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
report={}
for path in sorted((root/'.mapcheck/solids').glob('*.json')):
    code=path.stem
    data=json.loads(path.read_text())
    name=data['name']
    verts=data['verts']
    # Midpoint of the palm cross-section, excluding guards and chains.
    dx={'07':.065,'10':-.025,'11':-.066,'12':-.1065}.get(code,0)
    for point in verts:point[0]-=dx
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([p[:3] for p in verts],[],data['faces'])
    mesh.validate()
    mesh.update()
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert all(e.is_manifold for e in bm.edges),name
    assert bm.calc_volume()>0
    bm.free()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    uv=mesh.uv_layers.new(name='UVMap')
    for loop in mesh.loops:uv.data[loop.index].uv=verts[loop.vertex_index][3:]
    for poly in mesh.polygons:poly.use_smooth=True
    mat=bpy.data.materials.new('Finish'+code)
    mat.use_nodes=True
    bs=mat.node_tree.nodes.get('Principled BSDF')
    tex=mat.node_tree.nodes.new('ShaderNodeTexImage')
    tex.image=bpy.data.images.load(str(path.with_suffix('.png')))
    tex.image.name='Color'+code
    tex.image.pack()
    mat.node_tree.links.new(tex.outputs[0],bs.inputs['Base Color'])
    bs.inputs['Metallic'].default_value=.32
    bs.inputs['Roughness'].default_value=.44
    mesh.materials.append(mat)
    bpy.context.view_layer.update()
    lo,hi=map(Vector,(obj.bound_box[0],obj.bound_box[6]))
    center=(lo+hi)/2
    report[code]=dict(name=name,center=[center.x,center.z,-center.y],triangles=len(mesh.polygons),size=[obj.dimensions.x,obj.dimensions.z,obj.dimensions.y])
    print('SOLID',code,len(mesh.polygons),flush=True)
    obj.location.x=len(report)*6
assert len(report)==12
(folder/'manifest.json').write_text(json.dumps(report,indent=2))
bpy.ops.export_scene.gltf(filepath=str(folder/'Armory.glb'),export_format='GLB',export_yup=True,export_materials='EXPORT',export_image_format='AUTO')
