from pathlib import Path
old=Path('../VIS33/build.py').read_text()
start=old[:old.index('   for tier,count')]
end=old[old.index('for m in parts'):old.index("sh.studio_light=")]
Path('build.py').write_text(start+Path('detail.txt').read_text()+end+Path('render.txt').read_text())
