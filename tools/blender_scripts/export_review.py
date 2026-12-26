"""Run with Blender -b -P tools/blender_scripts/export_review.py. Stage before syncing."""
from pathlib import Path
import bpy, numpy as np, re, sys, json
root=Path(__file__).resolve().parents[2]
review=root/'assets/MonsterReview'
vox=root/'src/replicated/Shared/Voxels'
names=json.loads((review/'names.json').read_text())
ids=re.findall(r'build\("([^"]+)", (\d+), .*? -- (.+)',(vox/'VoxelMonsterBlueprints.luau').read_text())
assert len(ids)==32
def joint(i,x,z):
    side='L' if x<0 else 'R'
    a=abs(x)
    if i in [5,18,27,32] and z>.53 and a>.225:return 'Wing_'+side
    if i in [1,2,3,6,8,10,12,13,14,16,17,19,20,21,24,26,28,30,31] and a>.295 and .16<z<.75:return 'Arm_'+side
    if i in [1,2,3,6,8,14,16,17,19,21,28,31,32] and z<.29:return 'Leg_F'+side
    if z>{4:.55,5:.61,9:.72,15:.72,22:.66,23:.55,25:.59,29:.57}.get(i,.74):return 'Head'
    return 'Body'
def bake(i,path):
    bpy.ops.wm.open_mainfile(filepath=str(path))
    bpy.ops.object.select_all(action='DESELECT')
    items=[o for o in bpy.context.scene.objects if o.type=='MESH' and not o.name.startswith('Presentation') and not (o.active_material and o.active_material.name.startswith(('Jade','Slate')))]
    for o in items:o.select_set(True)
    obj=max(items,key=lambda o:len(o.data.vertices))
    bpy.context.view_layer.objects.active=obj
    if len(items)>1:bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    m=obj.data
    # Soften voxel steps before collapsing, while the narrow features still have support.
    if i!=1:
        smooth=obj.modifiers.new('Relax','SMOOTH')
        smooth.factor=.55
        smooth.iterations=4
        bpy.ops.object.modifier_apply(modifier=smooth.name)
    mod=obj.modifiers.new('Gameplay','DECIMATE')
    target=2250 if i==1 else (1390 if i in (3,5,9,14,18,23,25,27,29,32) else 1210)
    mod.ratio=min(1,target/sum(len(p.vertices)-2 for p in m.polygons))
    mod.use_collapse_triangulate=True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    m=obj.data
    m.calc_loop_triangles()
    v=np.array([v.co[:] for v in m.vertices])
    lo=v.min(0);span=np.ptp(v,axis=0)
    v-=lo+span*(.5,.5,0)
    coords=np.rint(v[:,[0,2,1]]*min(3.38/span[2],4.35/span[0])*10000).astype(int)
    pictures={}
    for k,mat in enumerate(m.materials):
        if not mat or not mat.node_tree:continue
        for n in mat.node_tree.nodes:
            if n.type=='TEX_IMAGE' and n.image:
                im=n.image;w,h=im.size
                arr=np.empty(w*h*4,np.float32);im.pixels.foreach_get(arr)
                pictures[k]=arr.reshape(h,w,4)
    assert pictures,(i,'no texture')
    uv=m.uv_layers.active.data
    attr=m.color_attributes[0] if m.color_attributes else None
    groups={}
    projection={}
    for t in m.loop_triangles:
        a,b,c=t.vertices
        if len({tuple(coords[j]) for j in (a,b,c)})<3:continue
        p=(v[a]+v[b]+v[c])/3/span
        g=joint(i,p[0],p[2])
        k=t.material_index
        if k in pictures:
            for vertex,loop in zip(t.vertices,t.loops):
                u0,v0=uv[loop].uv
                projection[vertex]=round(max(0,min(1,u0))*4095)*4096+round(max(0,min(1,1-v0))*4095)
            img=pictures[k];h,w,_=img.shape
            u,y=np.mean([uv[j].uv[:] for j in t.loops],0)
            pixel=img[max(0,min(h-1,int(y*h))),max(0,min(w-1,int(u*w)))]
            blend=min(1,max(0,(-t.normal.y+.12)*1.7))*pixel[3]
            rgb=np.mean([attr.data[j].color_srgb[:3] for j in (t.vertices if attr.domain=='POINT' else t.loops)],0)
            rgb=rgb*(1-blend)+pixel[:3]**(1/2.2)*blend
        else:
            mat=m.materials[k]
            bs=mat.node_tree.nodes.get('Principled BSDF') if mat.node_tree else None
            rgb=np.array((bs.inputs['Base Color'].default_value if bs else mat.diffuse_color)[:3])**(1/2.2)
            if bs and bs.inputs['Emission Strength'].default_value>0:
                rgb=np.array(bs.inputs['Emission Color'].default_value[:3])**.45
                g='Light_'+g
        r,s,bv=[int(round(float(q)*15))*17 for q in np.clip(rgb,0,1)]
        color=r*65536+s*256+bv
        if k in pictures and t.normal.y < -.04:
            color=-color-1
        groups.setdefault(g,[]).append((color,a,c,b))
    assert 'Body' in groups and 'Head' in groups
    rows=[]
    for g,faces in groups.items():
        if g.startswith('Light_') and g[6:] not in groups:g='Light_Body'
        ix=dict.fromkeys(j for f in faces for j in f[1:])
        ix={j:n+1 for n,j in enumerate(ix)}
        xyz=','.join(str(d) for j in ix for d in coords[j])
        tris=','.join(str(d) for color,a,b,c in faces for d in (color,ix[a],ix[b],ix[c]))
        mapping=','.join(str(projection.get(j,0)) for j in ix)
        rows.append('{"'+g+'",{'+xyz+'},{'+tris+'},{'+mapping+'}}')
    return '--!strict\n-- Review mesh '+str(i)+' | '+names[i-1]+'\nreturn {\n'+',\n'.join(rows)+'\n}\n'
for key,num,name in ids:
    i=int(num)
    assert name==names[i-1]
    dest=review/'SmoothMesh'/(key+'.luau')
    dest.parent.mkdir(exist_ok=True)
    if dest.exists():continue
    path=next((review/'models').glob(f'{i:02} *.blend')) if i>1 else root/'assets/models/RootColossus-Trial/RootColossus.blend'
    data=bake(i,path)
    dest.write_text(data)
    print('Export',i,key,len(data),flush=True)

