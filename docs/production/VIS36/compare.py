from pathlib import Path
import bpy as b
def snapshot():
 return {o['RigName']:([v.co[:] for v in o.data.vertices], [x.uv[:] for x in o.data.uv_layers.active.data] if o.data.uv_layers.active else []) for o in b.context.scene.objects if o.type=='MESH' and o['RigName'].endswith(('_L','_R'))}
old=snapshot()
b.ops.wm.open_mainfile(filepath=str(Path('RootColossus.blend').resolve()))
assert old==snapshot()
for name in ['Bark.png','Canopy.png']:
 assert Path(name).read_bytes()==Path('../VIS35',name).read_bytes()
print('Same arm, wing, leg positions + UV, same texture files',len(old))
