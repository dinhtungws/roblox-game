import bpy,bmesh,math,sys,json,numpy as np
from pathlib import Path
from mathutils import Vector
base=Path(__file__).resolve().parent
names=json.loads((base/'names.json').read_text())
for i in map(int,sys.argv[sys.argv.index('--')+1:]):
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.ply_import(filepath=str(base/'solid'/f'{i}.ply'),import_colors='SRGB')
 body=bpy.context.object
 name=names[i-1]
 body.name=name
 body.rotation_euler.z=-math.pi/2
 bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
 mesh=body.data
 texfile=base/'maps'/f'{i}.png'
 pic=bpy.data.images.load(str(texfile))
 xyz=np.empty(len(mesh.vertices)*3,np.float32)
 mesh.vertices.foreach_get('co',xyz)
 xyz=xyz.reshape(-1,3)
 span=np.ptp(xyz,axis=0)
 W,H=np.rint(np.array(pic.size[:])*188/max(pic.size))
 coords=(xyz[:,[0,2]]+.5)/(W,H)
 h=min(3,3.65*span[2]/span[0])
 xyz-=xyz.min(0)+span*(.5,.5,0)
 xyz*=h/span[2]
 mesh.vertices.foreach_set('co',xyz.ravel())
 uv=mesh.uv_layers.new(name='Front detail')
 ids=np.empty(len(mesh.loops),np.int32)
 mesh.loops.foreach_get('vertex_index',ids)
 uv.data.foreach_set('uv',coords[ids].astype(np.float32).ravel())
 mesh.update()
 mesh.polygons.foreach_set('use_smooth',np.ones(len(mesh.polygons),bool))
 mat=bpy.data.materials.new('Surface | image projection + AI vertex color')
 mat.use_nodes=True
 nt=mat.node_tree
 def node(name,x,y):
     a=nt.nodes.new('ShaderNode'+name);a.location=(x,y);return a
 def link(a,b):nt.links.new(a,b)
 bs=nt.nodes.get('Principled BSDF');bs.location=(690,0)
 nt.nodes.get('Material Output').location=(1010,0)
 vc=node('VertexColor',-1070,180);vc.layer_name=mesh.color_attributes[0].name
 tex=node('TexImage',-1080,-135)
 tex.image=pic;tex.image.pack()
 geo=node('NewGeometry',-1260,592)
 dot=node('VectorMath',-1020,598);dot.operation='DOT_PRODUCT';dot.inputs[1].default_value=(0,-1,0)
 tr=node('VectorTransform',-1150,800);tr.vector_type='NORMAL';tr.convert_from='WORLD';tr.convert_to='OBJECT'
 link(geo.outputs['Normal'],tr.inputs[0]);link(tr.outputs[0],dot.inputs[0])
 fac=node('MapRange',-787,578)
 for k,t in enumerate([-.16,.52,0,.95],1):fac.inputs[k].default_value=t
 link(dot.outputs['Value'],fac.inputs[0])
 mix=node('MixRGB',-456,273)
 mask=node('Math',-650,440);mask.operation='MULTIPLY'
 link(fac.outputs[0],mask.inputs[0]);link(tex.outputs[1],mask.inputs[1]);link(mask.outputs[0],mix.inputs[0]);link(vc.outputs[0],mix.inputs[1]);link(tex.outputs[0],mix.inputs[2])
 link(mix.outputs[0],bs.inputs['Base Color'])
 bs.inputs['Roughness'].default_value=.71
 bump=node('Bump',278,-348);bump.inputs['Strength'].default_value=.25;bump.inputs['Distance'].default_value=.036
 link(mix.outputs[0],bump.inputs['Height']);link(bump.outputs[0],bs.inputs['Normal'])
 green=node('VectorMath',-207,252);green.operation='DOT_PRODUCT';green.inputs[1].default_value=[(-.45,1,-.55),(1,-.45,-.55),(-.8,-.2,1),(-.8,-.2,1),(.5,-1,.5),(-.8,-.2,1)][(i-1)//6]
 link(mix.outputs[0],green.inputs[0])
 power=node('MapRange',99,288)
 for k,t in enumerate([.12,.49,.0,0.62],1):power.inputs[k].default_value=t
 link(green.outputs['Value'],power.inputs[0]);link(power.outputs[0],bs.inputs['Emission Strength'])
 link(mix.outputs[0],bs.inputs['Emission Color'])
 mesh.materials.append(mat)
 
 if 19<=i<=24:bs.inputs['Metallic'].default_value=.35;bs.inputs['Roughness'].default_value=.46
 if (base/'details.py').exists():exec((base/'details.py').read_text(encoding='utf-8-sig'))
 bpy.ops.wm.save_as_mainfile(filepath=str(base/'models'/f'{i:02} {name}.blend'),compress=True)


