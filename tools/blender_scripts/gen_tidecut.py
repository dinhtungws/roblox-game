import bpy
from math import sin, cos, pi
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
out = Path(__file__).resolve().parents[2] / "assets/models/TideCut"
s = bpy.context.scene
mesh = bpy.data.meshes.new("Foam")
verts, faces, colors = [], [], []
for k in range(3):
    for start, span, radius, width, color in [
        (0, 1.99, .85, .105, 0), (.04, 1.92, .89, .036, 1),
        (.38, 1.10, .97, .016, 2), (-.26, 1.61, .76, .021, 1),
        (.1, .46, .71, .013, 2)
    ]:
        for j in range(25):
            t = j / 24
            a = k * 2*pi/3 + start + span*t
            r = radius + .054*(t-.5)
            n = len(verts)
            for sign in (-1,1):
                d = r + sign * width * sin(pi*t)**.73 / 2
                verts.append((d*cos(a), d*sin(a), .009*color + .04*sin(3*a)))
            if j:
                faces.append((n-2,n-1,n+1,n))
                colors.append(color)
mesh.from_pydata(verts, [], faces)
obj = bpy.data.objects.new("TideCut", mesh)
s.collection.objects.link(obj)
for name, rgb in [('Surf',(.005,.45,1)), ('Ice',(.74,1,1)), ('Sun',(1,.62,.09))]:
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb,1)
    mat.use_nodes = True
    tree = mat.node_tree
    emit = tree.nodes.new('ShaderNodeEmission')
    emit.inputs[0].default_value = (*rgb,1)
    tree.links.new(emit.outputs[0], tree.nodes.get('Material Output').inputs[0])
    mesh.materials.append(mat)
for p,c in zip(mesh.polygons, colors):
    p.material_index = c
bpy.ops.export_scene.fbx(filepath=str(out/'TideCut.fbx'),axis_forward='-Z',axis_up='Y',bake_space_transform=True)
bpy.ops.object.camera_add(location=(0,0,4))
s.camera = bpy.context.object
s.camera.data.type='ORTHO'
s.camera.data.ortho_scale=2.06
s.render.engine='CYCLES'
s.cycles.samples=8
s.cycles.use_denoising=False
s.view_settings.view_transform='Standard'
s.render.film_transparent=True
s.render.resolution_x=s.render.resolution_y=384
s.render.filepath=str(out/'Foam.png')
bpy.ops.wm.save_as_mainfile(filepath=str(out/'TideCut.blend'))
bpy.ops.render.render(write_still=True)
