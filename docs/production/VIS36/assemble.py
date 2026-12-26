from pathlib import Path
a=Path('../VIS35/build.py').read_text()
Path('build.py').write_text(Path('form.txt').read_text()+a[a.index('s.frame_set(1)'):a.index('cam.ortho_scale=')]+"""
cam.ortho_scale=.71
eye.location=(0,-3,.74)
eye.rotation_euler=(V((0,-.1,.67))-eye.location).to_track_quat('-Z','Y').to_euler()
still('Test')
""")
