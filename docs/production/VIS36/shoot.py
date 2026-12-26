from pathlib import Path
import bpy as b, math
from mathutils import Vector as V
p=Path(__file__).parent;s=b.context.scene;eye=s.camera;cam=eye.data
code=(p.parent/'VIS32/base.py').read_text()
exec(code[code.index('def view'):code.index('view(.38')])
exec(code[code.index('def still'):code.index("still('Base')")])
exec((p/'lighting.txt').read_text())
cam.ortho_scale=1.43
view(.37,.12);still('Proof')
s.render.resolution_x=s.render.resolution_y=1024
s.cycles.samples=7
for k,a in enumerate([0,math.pi*.5,math.pi]):
 view(a,.066);still('Angle'+str(k))
cam.ortho_scale=.736
eye.location=(.15,-3,.91)
eye.rotation_euler=(V((0,-.1,.668))-eye.location).to_track_quat('-Z','Y').to_euler()
still('Detail0')
cam.ortho_scale=.77
eye.location=(1.56,-3,.89)
eye.rotation_euler=(V((0,-.1,.67))-eye.location).to_track_quat('-Z','Y').to_euler()
still('Detail1')
