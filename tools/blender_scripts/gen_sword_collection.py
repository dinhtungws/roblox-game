"""Rebuild the legacy sword archive. Use gen_weapon_collection.py for the live game."""
import bpy
import json
from math import hypot, pi
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[2]
out = root / 'assets/models/swords'
out.mkdir(exist_ok=True, parents=True)

# Gunmetal, facet, filigree, energy, white-hot, secondary energy.
# Each station is (centre x, height from guard, half width) in studs.
designs = {
    'wooden_katana': ('301B28 9B492C F1A846 FF951C FFF0A6 FF6114',
        [(0,0,.16),(-.09,1.86,.19),(.01,2.94,.16),(.35,3.55,0)]),
    'iron_kunai_blade': ('101731 365280 B7DDF5 627DFF E0FFFF 47BDFF',
        [(0,0,.14),(0,.82,.43),(0,1.2,.28),(0,2.8,.16),(0,3.4,0)]),
    'gale_wind_katana': ('072338 0C6679 7EEBDA 0DFBC2 DFFFFF 19BCFF',
        [(0,0,.22),(-.2,1.57,.17),(-.13,2.57,.28),(.15,3.26,.22),(.78,3.86,0)]),
    'sunstone_cleaver': ('320F22 9D2132 F59B29 FF4800 FFF28C FFB500',
        [(0,0,.24),(-.18,1.26,.31),(.01,2.24,.29),(.02,3.1,.48),(.71,3.9,0)]),
    'frostbite_greatsword': ('081537 173E92 8AABF4 0773FF D4FFFF 00D4FF',
        [(0,0,.22),(.11,1.12,.39),(.01,2.86,.32),(-.15,3.55,.45),(-.74,4.21,0)]),
    'twin_fang_blades': ('0D2625 167452 D5B54F 19FD76 EDFFA3 A5FF26',
        [(0,0,.18),(-.18,.85,.22),(-.09,1.94,.32),(.2,2.59,.19),(.71,2.96,0)]),
    'stormbreaker_odachi': ('20132E 8D481A FFD34C FFA400 FFFFAC FFE715',
        [(0,0,.22),(-.21,1.6,.29),(.21,2.05,.27),(.04,3.35,.25),(.55,4.34,0)]),
    'void_rift_katana': ('140D23 422067 B370EE 9B23FF FFD6FF F540FF',
        [(0,0,.2),(0,1.32,.33),(0,2.25,.21),(0,3.13,.45),(0,4.15,0)]),
    'crimson_demon_blade': ('1E0A1C 700E32 E1533D FF0029 FFE3A5 FF491E',
        [(0,0,.19),(.34,1.06,.36),(.34,2.36,.27),(-.02,3.3,.46),(-.9,4.09,0)]),
    'celestial_rail_blade': ('151241 4155B9 EEC573 02E6FF FFFEEA FA50FF 9382FF FFC825 70FFA9',
        [(0,0,.17),(0,.98,.36),(0,1.45,.23),(0,3.59,.23),(0,4.5,0)]),
    'glacial_sovereign': ('0A2153 167ABC F1C276 00CDFF F5FFFF 71FFFF',
        [(0,0,.23),(0,1.27,.29),(0,1.67,.18),(0,3.44,.25),(0,3.83,.31),(0,4.52,0)]),
}

# Polygons use three or four vertices and are extruded on both faces.
def poly(mat, depth, *points):
    assert len(points) in (3, 4)
    shapes.append((mat, depth, points))


def line(m, d, a, b, width):
    x, y = a
    u, v = b
    r = width/(2*hypot(u-x, v-y))
    p, q = (v-y)*r, (x-u)*r
    poly(m, d, (x+p,y+q), (u+p,v+q), (u-p,v-q), (x-p,y-q))


def jewel(m, d, x, y, w, h):
    poly(m, d, (x-w,y), (x,y+h), (x+w,y), (x,y-h))


def quill(a, b, width, m=2, edge=3, d=.22):
    """Two opposed facets of an elongated, pointed crystal."""
    x,y = a
    u,v = b
    f = width/hypot(u-x,v-y)
    p,q = (v-y)*f, (x-u)*f
    cx,cy = x+(u-x)*.38, y+(v-y)*.38
    poly(m,d,a,(cx+p,cy+q),b)
    poly(0,d,a,(cx-p,cy-q),b)
    poly(edge,d+.012,(cx+p*.85,cy+q*.85),(cx+p*.38,cy+q*.38),b)


def forge(i, stations):
    line(0,.21,(0,-.52),(0,.52),.22)
    for j in range(5):
        line(2 if j in (0,4) else 1,.228,(-.112,-.42+j*.19),(.112,-.376+j*.19),.052)
    line(2,.24,(-.15,-.48),(.15,-.48),.075)
    jewel(2,.248,0,-.62,.15,.205)
    jewel(0,.26,0,-.62,.11,.152)
    jewel(3,.27,0,-.62,.061,.1)

    # Tapered light channel, cutting bevel and opposing dark spine.
    for j, ((x,y,w),(u,v,k)) in enumerate(zip(stations,stations[1:])):
        y += .56
        v += .56
        def strip(lo,hi,m,d):
            top = [(u+hi*k,v),(u+lo*k,v)] if k else [(u,v)]
            poly(m,d,(x+lo*w,y),(x+hi*w,y),*top)
        strip(-1,1,0,.127)
        strip(.04,.98,1,.14)
        strip(.7,1,3 if i else 2,.15)
        if i in (4,7,9,10):
            strip(-1,-.82,5 if i!=9 else 6,.152)
        line(5 if i in (3,6,8) else 3,.164,(x,y),(u,v),.035 if i<3 else .058)
        if j>0 and i!=0:
            jewel(4,.177,x,y,.064,.142)
    if i==0:
        # A lacquered knuckle bow with trailing maple leaves.
        for a,b in zip([(-.44,.56),(-.51,.02),(-.39,-.34)],
                       [(-.51,.02),(-.39,-.34),(0,-.52)]):
            line(2,.192,a,b,.07)
        line(2,.24,(-.54,.58),(.44,.58),.104)
        quill((-.12,.52),(-.61,.96),.105)
        quill((.09,.54),(.56,.32),.08)
        for x,y in [(-.035,1.27),(-.055,1.63)]:
            jewel(4,.175,x,y,.063,.118)
    elif i==1:
        # Open cage and an arrow-shaped shoulder.
        for s in (-1,1):
            line(2,.207,(0,.24),(s*.68,.67),.084)
            quill((s*.68,.67),(s*.26,1.39),.117,1,5)
            poly(2,.185,(0,.62),(s*.54,1.06),(s*.19,1.03))
            jewel(5,.238,s*.65,.692,.063,.116)
        jewel(2,.185,0,1.43,.226,.54)
        jewel(0,.193,0,1.43,.182,.45)
        jewel(5,.2,0,1.43,.078,.297)
    elif i==2:
        # Asymmetric pinions following the backswept cutting edge.
        for s in (-1,1):
            for j in range(3):
                quill((0,.41+j*.11),(s*(.98-j*.18),.37+s*.34+j*.36),.098,
                      2 if j==1 else 1,5 if j==1 else 3,.194+.022*j)
        for j in range(2):
            poly(5,.176,(-.3,2.24+j*.48),(-.24,2.58+j*.48),(-.63,2.88+j*.51))
    elif i==3:
        # Serrated flame tongue, split sunburst.
        for j,(x,y) in enumerate([(-.14,1.12),(-.28,1.86),(-.12,2.67)]):
            quill((x,y),(x-.53,y+.99),.185,1,5,.18+.016*j)
            poly(3,.128,(x-.4,y+.53),(x-.67,y+.76),(x-.64,y+1.25))
        for s in (-1,1):
            quill((0,.46),(s*.8,1.33),.19,1,3)
            quill((0,.63),(s*.72,.19),.112,2,5,.25)
        poly(4,.17,(-.19,3.09),(.36,3.76),(.05,3.27))
    elif i==4:
        # A hooked glacial cleaver with fractured teeth on its back.
        for j in range(3):
            x,y = .23-j*.045,1.28+j*.76
            quill((x,y),(x+.49,y+.83),.167,1,5,.17+.012*j)
            jewel(5,.164,x+.55,y+.56,.047,.12)
        for s in (-1,1):
            quill((0,.38),(s*.96,1.08),.18,1,5)
            quill((s*.32,.62),(s*.62,1.6),.124,2,3,.245)
            poly(2,.254,(0,.57),(s*.39,.67),(s*.67,.25))
        poly(5,.183,(-.54,4.13),(-.04,3.37),(-.17,3.87))
        poly(4,.19,(-.54,4.13),(-.17,3.87),(-.23,4.02))
    elif i==5:
        for j in range(3):
            quill((-.13,1.02+j*.51),(-.56+.04*j,1.62+j*.58),.112,1,5,.174+.015*j)
        for s in (-1,1):
            quill((0,.38),(s*.65,.98+.4*s),.157,2,3)
            quill((0,.61),(s*.55,.12+.16*s),.092,1,5,.25)
        poly(5,.178,(-.24,2.38),(.24,2.93),(.06,2.55))
    elif i==6:
        for s in (-1,1):
            line(2,.206,(0,.54),(s*.55,.25),.115)
            poly(1,.212,(s*.28,.41),(s*.63,.16),(s*.97,1.08))
            poly(5,.23,(s*.53,.27),(s*.56,.58),(s*.97,1.08))
            quill((0,.44),(s*.47,1.44),.14,1,3,.24)
        for s,y in [(-1,1.31),(1,2.39)]:
            poly(2,.18,(0,y),(s*.62,y+.74),(s*.06,y+.52))
            poly(5,.19,(s*.62,y+.74),(s*.32,y+.58),(s*.08,y+1.34))
        poly(4,.2,(-.42,1.92),(.53,2.77),(.1,2.2))
    elif i==7:
        # Forked void crown around a suspended eye.
        for s in (-1,1):
            quill((0,.42),(s*.84,.96),.19,1,3)
            quill((s*.52,.66),(s*.37,1.54),.12,2,5,.24)
            quill((s*.14,2.68),(s*.53,4.42),.163,1,5,.184)
            jewel(5,.16,s*.69,3.74,.066,.22)
        jewel(2,.2,0,3.58,.324,.684)
        jewel(0,.21,0,3.58,.27,.61)
        jewel(5,.226,0,3.58,.149,.336)
        jewel(0,.24,0,3.58,.047,.25)
        for j in range(2):
            jewel(5,.179,0,1.22+j*.36,.086,.132)
    elif i==8:
        # Obsidian talons with a red feather fan.
        for j in range(3):
            y = 1.05+j*.59
            quill((.26,y),(-.38-j*.035,y+.74),.148,0,3,.18+j*.015)
        for s in (-1,1):
            for j in range(3):
                quill((0,.3+j*.14),(s*(1.02-j*.16),.59+j*.48+.13*s),.155,
                      0 if j!=1 else 1,3 if j!=1 else 5,.221+j*.018)
        poly(3,.182,(-.82,4.56),(-.35,3.61),(-.15,3.82))
        poly(4,.19,(-.82,4.56),(-.15,3.82),(-.17,3.96))
    elif i==9:
        # A pair of prismatic rails and a six-colour constellation.
        for s in (-1,1):
            line(2,.216,(0,.28),(s*.91,1.04),.083)
            for j in range(3):
                x=s*(.48+.205*j)
                m=([3,8,7] if s>0 else [6,5,3])[j]
                quill((x,.58+j*.15),(x,1.96-.22*j),.098,2,m,.228)
                jewel(m,.16,x,2.15-.22*j,.048,.1)
            line(5 if s<0 else 3,.11,(s*.39,1.42),(s*.39,3.97),.044)
            poly(2,.128,(s*.36,3.97),(s*.43,3.97),(0,4.95))
        for j,m in enumerate([5,6,3,8,7]):
            jewel(m,.18,0,2.34+j*.31,.118,.152)
    elif i==10:
        # Snowflake guard and floating icicles flanking the long point.
        for s in (-1,1):
            quill((0,.46),(s*1.06,.97),.143,2,5)
            quill((0,.58),(s*.64,.04),.116,1,3,.244)
            quill((s*.21,.49),(s*.67,1.99),.168,1,5,.237)
            quill((s*.65,.79),(s*.89,1.55),.093,2,3,.255)
            quill((s*.32,2.75),(s*.5,4.53),.109,1,5,.148)
            jewel(4,.21,s*.624,3.81,.051,.17)
            line(2,.183,(s*.34,1.15),(0,2.02),.039)
        jewel(2,.199,0,1.57,.17,.625)
        jewel(5,.22,0,1.57,.095,.457)
    # A recessed socket with a hot core and two metal claws.
    r = .197 if i==0 else .258 if i<6 else .316
    jewel(2,.28,0,.56,r,r*1.43)
    jewel(0,.294,0,.56,r*.82,r*1.23)
    jewel(3,.31,0,.56,r*.54,r*.87)
    jewel(4,.326,0,.56,r*.237,r*.615)
    if i>2:
        for s in [-1,1]:
            poly(2,.318,(s*r*.94,.52),(s*r*.61,.4),(s*r*.31,.61))

def linear(h):
    return tuple((int(h[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)


lua=['--!strict','-- Generated by tools/blender_scripts/gen_sword_collection.py.','return {']
for i,(name,(palette,stations)) in enumerate(designs.items()):
    colors=palette.split()
    shapes=[]
    forge(i,stations)
    verts,faces,slots=[],[],[]
    lua += [f'  {name} = {{ Tier = {i+1}, Tip = Vector3.new({stations[-1][0]}, {stations[-1][1]+.56:.3f}, 0),',
            '    Palette = {'+', '.join('Color3.fromHex("'+h+'")' for h in colors)+'},','    Shapes = {']
    path = ', '.join(f'Vector2.new({x},{y/stations[-1][1]:.6f})' for x,y,w in stations)
    lua.insert(-1, '    Spine = {'+path+'},')
    for m,d,pts in shapes:
        n=len(pts)
        k=len(verts)
        for z in [-d/2,d/2]:
            verts.extend((x/3.57,z/3.57,y/3.57) for x,y in pts)
        faces.extend([list(range(k,k+n)),list(reversed(range(k+n,k+2*n)))])
        for a in range(n):
            b=(a+1)%n
            faces.append([k+a,k+b,k+b+n,k+a+n])
        slots.extend([m]*(n+2))
        lua.append('      {'+f'{m+1}, {d}, '+', '.join(f'{x:.5f}, {y:.5f}' for x,y in pts)+'},')
    lua.append('    }, },')
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    assert not mesh.validate()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    for j,c in enumerate(colors):
        mat=bpy.data.materials.new(name+str(j))
        mat.diffuse_color=linear(c)
        mat.use_nodes=True
        bs=mat.node_tree.nodes.get('Principled BSDF')
        bs.inputs['Base Color'].default_value=linear(c)
        bs.inputs['Metallic'].default_value=.76 if j<3 else .14
        bs.inputs['Roughness'].default_value=.29
        if j>=3:
            bs.inputs['Emission Color'].default_value=linear(c)
            bs.inputs['Emission Strength'].default_value=3 if j==4 else 1.6
        mesh.materials.append(mat)
    for face,m in zip(mesh.polygons,slots):
        face.material_index=m
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    bpy.ops.export_scene.fbx(filepath=str(out/(name+'.fbx')),use_selection=True,axis_forward='-Z',
        axis_up='Y',bake_space_transform=True,mesh_smooth_type='FACE',apply_scale_options='FBX_SCALE_ALL')
    tris=sum(len(f)-2 for f in faces)
    assert tris<1500
    manifest={'id':name,'mesh_count':1,'triangles':tris,
              'extents_meters':dict(zip('xyz',[round(v,4) for v in obj.dimensions])),
              'expected_studs_length':round(obj.dimensions.z*3.57,3),'fbx':'assets/models/swords/'+name+'.fbx'}
    (out/(name+'.manifest.json')).write_text(json.dumps(manifest,indent=2)+'\n')
    obj.location.x=(i-5)*.67
    obj.rotation_euler.z=.18
(out/'BladeGeometry.luau').write_text('\n'.join(lua+['}'])+'\n', newline='\n')
scene=bpy.context.scene
scene.world=bpy.data.worlds.new("Night")
scene.world.color=(.011,.016,.038)
scene.render.engine='CYCLES'
scene.cycles.samples=8
scene.render.resolution_x=2475
scene.render.resolution_y=630
scene.render.resolution_percentage=100
scene.view_settings.view_transform='Khronos PBR Neutral'
bpy.ops.object.camera_add(location=(0,-6,.60), rotation=(pi/2,0,0))
scene.camera=bpy.context.object
scene.camera.data.type='ORTHO'
scene.camera.data.ortho_scale=7.44
for x in [-2,2]:
    bpy.ops.object.light_add(type='AREA',location=(x,-2,2.3),rotation=(1,0,0))
    lamp=bpy.context.object.data
    lamp.energy=120
    lamp.size=4
scene.render.filepath=str(out/'collection.png')
bpy.ops.render.render(write_still=True)
