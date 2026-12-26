from pathlib import Path
exec((Path(__file__).parent/'shoot.py').read_text().split("exec((p/'lighting")[0])
sh=s.display.shading
s.render.engine='BLENDER_WORKBENCH'
sh.color_type='TEXTURE';sh.studio_light='paint.sl'
s.display.render_aa='FXAA'
s.render.resolution_x=1280;s.render.resolution_y=960;cam.ortho_scale=1.56
for t in range(180):
 s.frame_set(t+1);view(.24+2*math.pi*t/180,.115+.05*math.cos(4*math.pi*t/180));still('frames/%03d'%t)
