import bpy as b,bmesh
from mathutils import Vector as V
def islands(bm):
 left=set(bm.verts)
 while left:
  group={left.pop()};queue=list(group)
  while queue:
   for e in queue.pop().link_edges:
    for v in e.verts:
     if v in left:left.remove(v);group.add(v);queue.append(v)
  yield group
for o in b.context.scene.objects:
 if o.type!='MESH':continue
 j=o['RigName']
 if j not in ('Arm_R','Body','Leg_R'):continue
 bm=bmesh.new();bm.from_mesh(o.data)
 for g in sorted(islands(bm),key=len,reverse=True):
  if len(g)<20:continue
  print(j,len(g),o.data.materials[next(iter(g)).link_faces[0].material_index].name,[(round(min(v.co[i] for v in g),3),round(max(v.co[i] for v in g),3)) for i in range(3)])
