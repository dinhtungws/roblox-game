from pathlib import Path
import sys
P=Path(__file__).resolve().parent
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
base=P.parents[2]/'tools/blender_scripts/gen_monster_collection.py'
src=base.read_text(encoding='utf-8-sig')
src=src[:src.index('    allv=')].replace('for folder in (out,data): folder.mkdir(parents=True,exist_ok=True)','').replace('    i=int(number);groups={}',"""    i=int(number);groups={}
    if i==1 or args and str(i) not in args:continue""").replace('    finish_species(i)','    detail(i)\n    finish_species(i)')
src=src.replace('stats={}',"exec((P/'faces.py').read_text())\nstats={}").replace('        feet(w*.6','        refine(i,w,h,f)\n        feet(w*.6')
src+="    deliver()\n"
__file__=str(base)
exec((P/'detail.py').read_text())
def deliver():
 print(i,name,sum(len(fs) for vs,fs in groups.values()),','.join(j for j in groups if not j.startswith('Light_')),flush=True)
if (P/'export.py').exists():exec((P/'export.py').read_text())
exec(compile(src,str(base),'exec'))
