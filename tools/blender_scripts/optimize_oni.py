"""Build a small vertex-colour viewport mesh from the downloaded GLB."""
import bpy, sys, struct, base64
from pathlib import Path
from mathutils import Vector
from array import array

bpy.ops.wm.read_factory_settings(use_empty=True)
folder = Path('assets/models/solstice')
bpy.ops.import_scene.gltf(filepath=sys.argv[-1])
objects = [o for o in bpy.context.scene.objects if o.type=='MESH']
total = sum(len(o.data.polygons) for o in objects)
print("Input",total,flush=True)
verts, faces = [], []
for obj in objects:
    bpy.context.view_layer.objects.active=obj
    mod=obj.modifiers.new('Viewport','DECIMATE')
    mod.ratio=min(1,9300/total)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mesh=obj.data
    mesh.calc_loop_triangles()
    images={}
    for index,m in enumerate(mesh.materials):
        shader=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
        tex=shader.inputs['Base Color'].links[0].from_node.image
        tex.scale(512,512)
        pixels=array('f',[0.0])*len(tex.pixels)
        tex.pixels.foreach_get(pixels)
        images[index]=pixels
    for tri in mesh.loop_triangles:
        uv=sum((mesh.uv_layers.active.data[i].uv for i in tri.loops),Vector((0,0)))/3
        p=4*(int(uv.x*512)%512+512*(int(uv.y*512)%512))
        rgb=images[tri.material_index][p:p+3]
        faces.append(struct.pack('<HHH',*(len(verts)+i for i in tri.vertices))+bytes(min(255,round(v*275)) for v in rgb))
    verts.extend(obj.matrix_world@v.co for v in mesh.vertices)
lo,hi=[Vector([fn(v[i] for v in verts) for i in range(3)]) for fn in (min,max)]
packed=[]
for v in verts:
    x,y,z=(v-(lo+hi)/2)*(3000/max(hi-lo))
    packed.append(struct.pack('<hhh',round(x),round(z),round(-y)))
data=struct.pack('<H',len(verts))+b''.join(packed+faces)
print('Viewport',len(verts),len(faces),lo,hi,len(data),flush=True)
assert len(data)<145000
Path('src/client/Modules/OniData.luau').write_text('return "'+base64.b64encode(data).decode()+'"\n')
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str((folder/'BlizzardOni.blend').resolve()))
bpy.ops.export_scene.gltf(filepath=str((folder/'BlizzardOni.glb').resolve()))
