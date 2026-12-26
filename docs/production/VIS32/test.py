import bpy as b
s=b.context.scene
for f in (1,168,190,200,205):
 s.frame_set(f)
 dg=b.context.evaluated_depsgraph_get()
 print(f,[(o.name,round(min((o.matrix_world@v.co).z for v in o.evaluated_get(dg).data.vertices),3)) for o in s.objects if o.type=='MESH' and 'Arm' in o.name])
