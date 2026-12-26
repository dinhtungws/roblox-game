if i>=31:
    bpy.context.view_layer.update()
    armor=bpy.data.materials.new('Frost silver')
    armor.use_nodes=True
    metal=armor.node_tree.nodes['Principled BSDF']
    metal.inputs['Base Color'].default_value=(.35,.58,.8,1)
    metal.inputs['Metallic'].default_value=.7
    metal.inputs['Roughness'].default_value=.26
    gem=bpy.data.materials.new('Polar fire')
    gem.use_nodes=True
    crystal=gem.node_tree.nodes['Principled BSDF']
    glow=(1,.085,.22,1) if i==31 else (.05,1,.73,1)
    for channel in ['Base Color','Emission Color']:crystal.inputs[channel].default_value=glow
    crystal.inputs['Emission Strength'].default_value=1.9
    crystal.inputs['Roughness'].default_value=.18
    def inlay(x,z,r):
        ok,pos,normal,face=body.ray_cast((x,-4,z),(0,1,0))
        if not ok:return
        for outer in [True,False]:
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=r,location=pos+Vector((0,-r*(.04 if outer else .35),0)))
            obj=bpy.context.object;obj.name='Silver bezel' if outer else 'Runestone'
            obj.scale=(.92,.43,1.37) if outer else (.62,.33,.96)
            obj.data.materials.append(armor if outer else gem)
    if i==31:
        inlay(0,1.98,.114)
        for sign in [-1,1]:
            inlay(sign*.84,2.27,.105)
            for k in range(3):inlay(sign*(1+.024*k),1.51-k*.15,.061-.008*k)
    else:
        gold=bpy.data.materials.new('Sun metal');gold.use_nodes=True
        bsdf=gold.node_tree.nodes['Principled BSDF']
        bsdf.inputs['Base Color'].default_value=(.95,.56,.17,1)
        bsdf.inputs['Metallic'].default_value=.52
        bpy.ops.mesh.primitive_torus_add(major_radius=.478,minor_radius=.017,major_segments=64,minor_segments=8,location=(0,.17,2.48),rotation=(math.pi/2,0,0))
        bpy.context.object.data.materials.append(gem)
        start=Vector((-.785,-.32,-.015));end=Vector((-.641,-.32,2.27))
        bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=.029,depth=(end-start).length,location=(start+end)*.5)
        bpy.context.object.rotation_euler=(end-start).to_track_quat('Z','Y').to_euler()
        bpy.context.object.data.materials.append(gold)
        for pt in (start,end):
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=.068,location=pt)
            bpy.context.object.data.materials.append(gem)


        for sign in [-1,1]:
            for k in range(3):inlay(sign*(.79+.151*k),1.98+.098*k,.063-.009*k)
            inlay(sign*.59,1.28,.064)
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=body
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    bpy.ops.object.join()


