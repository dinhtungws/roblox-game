import numpy as np
from mathutils import Matrix
pat=np.load(P/'patterns.npz')
def deliver():
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.context.preferences.filepaths.save_version=0
 scene=bpy.context.scene;scene.render.fps=30;scene.frame_end=180
 key=f'{i:02}_'+name.replace(' ','_')
 folder=P/'Collection'/key;folder.mkdir(parents=True,exist_ok=True)
 def file(suffix):return str(folder/(key+suffix))
 allv=[p for vs,fs in groups.values() for p in vs]
 low=min(v.z for v in allv)
 unit=min(3.38/(max(v.z for v in allv)-low),4.35/(max(v.x for v in allv)-min(v.x for v in allv)))/3.57
 for vs,fs in groups.values():
  for n,(c,a,b,d) in enumerate(fs):
   if c in ('Au','Ao','Cu','Co','Bu','Bo'):fs[n]=(c[0],a,b,d)
 parts={};mats={};tex=[];anchors={}
 grain=('Granite','Silk','Silk','Leaf','Bark','Sandstone','Leaf','Sandstone','Silk','Sandstone','Sandstone','Crystal','Fur','Crystal','Fur','Crystal','Crystal','Alloy','Alloy','Alloy','Alloy','Alloy','Alloy','Nebula','Nebula','Nebula','Granite','Nebula','Nebula','Crystal','Silk')[i-2]
 types={'A':grain,'C':('Leaf' if i in (2,3,6) else 'Crystal' if i in (13,15,18,32) else 'Alloy' if 19<=i<=24 else 'Silk')}
 # Subtle gradients on major surfaces, saturated trim and emissive channels.
 for c in dict.fromkeys(f[0] for vs,fs in groups.values() for f in fs):
  m=material(c);mats[c]=m
  if c in types:
   arr=np.ones((512,512,4),dtype='f')
   arr[:,:,:3]=np.clip(pat[types[c]][:,:,None]**1.45*np.array(linear(pal[c])[:3]),0,1)
   img=bpy.data.images.new(types[c]+'_'+c,512,512,alpha=False)
   img.pixels.foreach_set(arr.ravel());img.filepath_raw=str(folder/(types[c]+'_'+c+'.png'));img.file_format='PNG';img.save();img.pack()
   node=m.node_tree.nodes.new('ShaderNodeTexImage');node.image=img;node.location=(-430,220)
   m.node_tree.links.new(node.outputs[0],m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
   m.node_tree.nodes.active=node
  tex.append((rgb(pal[c]),types.get(c,''),c=='G'))
 for j,(vs,fs) in groups.items():
  coords=[(v-V((0,0,low)))*unit for v in vs]
  me=bpy.data.meshes.new(j);me.from_pydata(coords,[],[f[1:] for f in fs])
  assert not me.validate(),(j,i)
  keys=list(dict.fromkeys(f[0] for f in fs))
  for c in keys:me.materials.append(mats[c])
  uv=me.uv_layers.new()
  for face,f in zip(me.polygons,fs):
   face.material_index=keys.index(f[0])
   face.use_smooth=f[0] in ('A','B','M','L','F','Snow') and i not in (11,15,19,20,21,22,23,24,28)
   for l in face.loop_indices:
    x,y,z=vs[me.loops[l].vertex_index]
    uv.data[l].uv=(x*.72+y*.41+z*.08,z*.62+y*.19)
  me.update()
  o=bpy.data.objects.new(j,me);scene.collection.objects.link(o);o['RigName']=j;parts[j]=o
  mn=V([min(v[k] for v in coords) for k in range(3)]);mx=V([max(v[k] for v in coords) for k in range(3)])
  pt=(mn+mx)*.5
  if j.startswith(('Arm','Leg','Tendril')):pt.z=mn.z*.22+mx.z*.78
  if j.startswith('Wing'):pt.x*=.42
  if j.startswith('Tail'):pt=sum(coords[:5],V())/5
  if j=='Head':pt.z=mn.z*.78+mx.z*.22
  anchors[j]=pt
 joints=[j for j in parts if not j.startswith('Light_')]
 rigdata=bpy.data.armatures.new(name);rig=bpy.data.objects.new('Guardian',rigdata);scene.collection.objects.link(rig)
 bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT')
 for j in ['Root']+joints:
  bone=rigdata.edit_bones.new(j);bone.head=anchors.get(j,V());bone.tail=bone.head+V((0,0,.08))
 for j in joints:
  parent={'Tail2':'Tail1','TailTip':'Tail2'}.get(j,'Root' if j.startswith(('Leg','Body')) else 'Body')
  rigdata.edit_bones[j].parent=rigdata.edit_bones[parent]
 bpy.ops.object.mode_set(mode='OBJECT')
 rows=[]
 for j,o in parts.items():
  n=j.removeprefix('Light_');o.parent=rig
  me=o.data;vg=o.vertex_groups.new(name=n);vg.add(list(range(len(me.vertices))),1,'REPLACE')
  o.modifiers.new('Skin','ARMATURE').object=rig
  normal=me.corner_normals
  for face in me.polygons:
   mi=list(mats).index(groups[j][1][face.index][0])
   for l in face.loop_indices:
    rows.append([*me.vertices[me.loops[l].vertex_index].co,*normal[l].vector,*me.uv_layers.active.data[l].uv,mi,joints.index(n)])
 count=len(rows)//3
 assert count<=8000 and count==sum(len(fs) for vs,fs in groups.values())
 floating=i in (10,11,15,23,25,29,32)
 for t in list(range(0,180,3))+[179]:
  a=t*tau/180
  for bn in rig.pose.bones:
   n=bn.name;sgn=-1 if n.endswith('L') else 1
   rx=ry=rz=0
   if n=='Body':
    rx=.019*sin(a*2)
    bn.location.y=(.022*(1-cos(a*2)) if floating else .004*(1-cos(2*a)))
    bn.keyframe_insert('location',frame=t+1)
   if n=='Head':rx=-.056*sin(a*2-.41);rz=.165*sin(a) if i not in (11,15,23) else .049*sin(a)
   if n.startswith('Arm'):rx=.088*sin(2*a+.55*sgn);ry=.039*sgn*sin(2*a)
   if n.startswith('Pincer'):rz=sgn*.104*sin(a*3)
   if n.startswith('Wing'):ry=sgn*(.16 if i in (3,5,18,27,32) else .074)*sin(3*a);rz=sgn*.084*cos(3*a)
   if n.startswith('Tail'):rx=.091*sin(a*2+joints.index(n)*.63);rz=.14*sin(a+joints.index(n)*.5)
   if n.startswith('Tendril'):rx=.138*sin(2*a+joints.index(n));ry=.163*cos(a*2+joints.index(n))
   if n.startswith('Satellite'):rz=a;bn.location.y=.053*sin(a*2+joints.index(n));bn.keyframe_insert('location',frame=t+1)
   if n.startswith('Rotor'):rz=sgn*a*8
   bn.rotation_mode='XYZ';bn.rotation_euler=(rx,ry,rz);bn.keyframe_insert('rotation_euler',frame=t+1)
 rig.animation_data.action.name=key+'_Idle'
 scene.timeline_markers.new('Idle',frame=1)
 poses=[]
 inv=[rigdata.bones[j].matrix_local.inverted() for j in joints]
 for t in range(180):
  scene.frame_set(t+1)
  poses.append([np.array(rig.pose.bones[j].matrix@inv[k]) for k,j in enumerate(joints)])
 scene.frame_set(1)
 np.savez(P/(key+'.npz'),rows=np.array(rows,'f'),poses=np.array(poses,'f'))
 bpy.ops.object.select_all(action='SELECT')
 bpy.ops.export_scene.fbx(filepath=file('.fbx'),use_selection=True,add_leaf_bones=False,bake_anim_use_all_actions=False,bake_anim_use_nla_strips=False)
 bpy.ops.export_scene.gltf(filepath=file('.glb'),use_selection=True,export_animation_mode='SCENE')
 bpy.ops.wm.save_as_mainfile(filepath=file('.blend'),compress=True)
 (P/(key+'.json')).write_text(json.dumps(dict(key=key,sid=sid,name=name,i=i,tris=count,bones=len(joints)+1,tex=tex,grain=grain)))
 print('DONE',key,count,flush=True)
