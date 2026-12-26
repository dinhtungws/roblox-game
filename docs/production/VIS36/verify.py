import bpy as b
from mathutils.bvhtree import BVHTree
s=b.context.scene
parts={o['RigName']:o for o in s.objects if o.type=='MESH'}
print('tris',sum(len(o.data.polygons) for o in parts.values()))
print('leaf',sum(sum(o.data.materials[f.material_index].name=='Canopy' for f in o.data.polygons) for o in parts.values()))
hits=0
mx=0
for t in range(1,181):
 s.frame_set(t)
 dg=b.context.evaluated_depsgraph_get()
 for sign in ('L','R'):
  leg=BVHTree.FromObject(parts['Leg_'+sign],dg)
  for key in ('Arm_','Light_Arm_'):
   o=parts[key+sign]
   if leg.overlap(BVHTree.FromObject(o,dg)):hits+=1
   mx=max(mx,max(v.co.xy.length for v in o.evaluated_get(dg).data.vertices))
print('overlap',hits,'radius',mx)
assert all(len(v.groups)==1 and v.groups[0].weight>.999 for o in parts.values() for v in o.data.vertices)
assert hits==0
print('Rig PASS')
