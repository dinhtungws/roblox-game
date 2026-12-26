import bpy as b
for fmt in ('fbx','glb'):
 b.ops.wm.read_factory_settings(use_empty=True)
 b.context.scene.render.fps=30
 if fmt=='fbx':b.ops.import_scene.fbx(filepath='RootColossus.fbx',anim_offset=0)
 else:b.ops.import_scene.gltf(filepath='RootColossus.glb')
 obs=b.context.scene.objects
 tris=sum(len(a.data.polygons) for a in obs if a.type=='MESH' and a.name!='Icosphere')
 print(fmt,tris,[(len(a.data.bones),a.animation_data.action.frame_range[:]) for a in obs if a.type=='ARMATURE'])
 print([(o.name,len(o.data.polygons)) for o in obs if o.type=='MESH'])
 assert tris==7970
 print('MAPS',[(im.name,tuple(im.size)) for im in b.data.images])




