import bpy as b
from pathlib import Path
base=Path.cwd().parents[3]/'assets/models'
for file in [base/'weapon_redesign/Armory.glb',*[next((base/'weapon_pilot').glob(k+'*/*.glb')) for k in ['01B','08A','13B']]]:
 b.ops.wm.read_factory_settings(use_empty=True)
 b.ops.import_scene.gltf(filepath=str(file))
 print('inspect',file.stem,len(b.context.scene.objects))
 for o in list(b.context.scene.objects)[:2]:
  print('inspect',o.name,o.dimensions,o.rotation_euler,len(o.material_slots),o.location)
  if o.type=='MESH':print('inspect',[(n.type,n.image.size[:] if n.type=='TEX_IMAGE' else '') for n in o.data.materials[0].node_tree.nodes])
