import bpy as b
for c in sorted(b.data.collections,key=lambda c:c.name):
 print(c.name,','.join(o['RigName'] for o in c.objects if not o['RigName'].startswith('Light')))
