from pathlib import Path
exec(Path('../VIS35/inspectmodel.py').read_text().split('for o in b.context')[0])
for o in b.context.scene.objects:
 if o.type!='MESH':continue
 j=o['RigName']
 if j not in ['Head','Light_Head','Body','Light_Body']:continue
 bm=bmesh.new();bm.from_mesh(o.data)
 print(j,[m.name for m in o.data.materials])
 for g in sorted(islands(bm),key=len,reverse=True):
  if max(v.co.x for v in g)<0 or len(g)<5:continue
  print(len(g),next(iter(g)).link_faces[0].material_index,' '.join('%d:%d'%(min(v.co[i] for v in g)*1000,max(v.co[i] for v in g)*1000) for i in range(3)))
