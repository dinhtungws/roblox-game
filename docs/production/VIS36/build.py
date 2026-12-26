from pathlib import Path
import math
p=Path(__file__).parent
exec((p.parent/'VIS35/inspectmodel.py').read_text().split('for o in b.context')[0])
s=b.context.scene
def mat(name,rgb,em=0):
 m=b.data.materials.new(name);m.diffuse_color=(*rgb,1);m.use_nodes=True
 bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=m.diffuse_color
 if em:bs.inputs['Emission Color'].default_value=m.diffuse_color;bs.inputs['Emission Strength'].default_value=em
 return m
dark=mat('Obsidian',(.027,.017,.014))
ash=mat('Burnished ash',(.29,.084,.027));amber=mat('Amber',(.64,.25,.086));ivory=mat('Sandalwood',(.81,.53,.285))
rock=mat('Limestone',(.30,.264,.193));edge=mat('Cut stone',(.44,.375,.28));shade=mat('Basalt',(.157,.126,.094))
glow=mat('Sap',(.35,1,.007),1.6);core=mat('Heartwood',(.81,1,.23),4)
bark=b.data.materials['Bark']
for o in s.objects:
 if o.type!='MESH':continue
 j=o['RigName']
 if j not in ['Head','Light_Head','Body','Light_Body']:continue
 me=o.data;bm=bmesh.new();bm.from_mesh(me)
 layer=bm.loops.layers.uv.verify()
 drop=[]
 for g in islands(bm):
  lo=min(v.co.z for v in g);hi=max(v.co.z for v in g);y=min(v.co.y for v in g)
  if j=='Head':
   if len(g)==45:
    for v in g:v.co.x*=1.12;v.co.y-=.014
   elif lo>.743 and hi<.89:continue
   else:drop.extend(g)
  if j=='Light_Head' and lo<.74:drop.extend(g)
  if j=='Body' and len(g)==22:drop.extend(g)
  if j=='Light_Body' and y<-.221:drop.extend(g)
 bmesh.ops.delete(bm,geom=drop,context='VERTS')
 def face(vs,m):
  if m.name not in me.materials:me.materials.append(m)
  f=bm.faces.new(vs);f.material_index=me.materials.find(m.name)
  for l in f.loops:
   x,y,z=l.vert.co;l[layer].uv=(x*2.4+y+.18*z,z*1.35+.37*y)
 def vertex(pt):
  x,y,z=pt;return bm.verts.new((side*x,y,z))
 def plate(points,mid,material,trim,depth=.012,bevel=.82):
  c=V(mid);n=len(points)
  rings=[]
  for t,d in ([(.92,depth),(1,0)] if material in [dark,glow,ivory] else [(.92,depth),(1,0),(bevel,-.006)]):
   rings.append([vertex((c.x+(x-c.x)*t,y+d,c.z+(z-c.z)*t)) for x,y,z in points])
  peak=vertex(mid)
  for i in range(n):
   k=(i+1)%n
   for a1,a2 in zip(rings,rings[1:]):
    for tri in [[a1[i],a1[k],a2[k]],[a1[i],a2[k],a2[i]]]:face(tri,trim if a1==rings[1] else material)
   face([rings[-1][i],rings[-1][k],peak],material)
  for k in range(1,n-1):face([rings[0][0],rings[0][k+1],rings[0][k]],material)
 def pipe(points,radii,m,n=5,highlight=None):
  pts=list(map(V,points));prev=None;u=V((0,1,0))
  for i,pt in enumerate(pts):
   axis=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
   v=axis.cross(u).normalized();u=v.cross(axis).normalized()
   row=[vertex(pt+radii[i]*(u*math.cos(math.tau*k/n)+v*math.sin(math.tau*k/n))) for k in range(n)]
   if prev:
    for k in range(n):
     mm=highlight if highlight and k==n//2 else m
     face([prev[k-1],prev[k],row[k]],mm);face([prev[k-1],row[k],row[k-1]],mm)
   if i in [0,len(pts)-1]:
    for k in range(1,n-1):face([row[0],row[k],row[k+1]],m)
   prev=row
 def flat(out,y):return [(x,y,z) for x,z in out]
 for side in [-1,1]:
  if j=='Head':
   pipe([(.046,-.096,.729),(.118,-.091,.76),(.154,-.081,.8),(.18,-.056,.843),(.165,-.043,.876),(.209,-.02,.935)],[.049,.041,.032,.022,.014,.001],bark,6,ash)
   pipe([(.131,-.087,.771),(.213,-.076,.799),(.238,-.072,.839)],[.022,.013,.002],ash,5,amber)
   pipe([(.226,-.075,.82),(.257,-.07,.831)],[.008,.001],bark,4)
   for x,z,dx in [(.237,.836,-.007),(.251,.83,.019)]:
    base=vertex((x,-.072,z));tip=vertex((x+dx,-.069,z+.032))
    ring=[vertex((x+dx*.45+u,-.073+v,z+.015)) for u,v in [(-.008,0),(.003,-.006),(.008,.003)]]
    for k in range(3):
     face([base,ring[k],ring[k-1]],me.materials[8]);face([tip,ring[k-1],ring[k]],me.materials[8])
   plate(flat([(.008,.693),(.053,.687),(.105,.736),(.069,.739)],-.229),(.054,-.238,.707),dark,dark)
   plate([(.002,-.235,.707),(.044,-.226,.716),(.126,-.191,.789),(.042,-.222,.754),(.002,-.228,.744)],(.05,-.25,.736),ash,amber,.019,.94)
   plate([(.048,-.23,.681),(.112,-.199,.722),(.102,-.186,.653),(.069,-.211,.592)],(.077,-.253,.67),ash,amber,.026,.9)
   for z in [.641,.674]:
    pipe([(.038,-.228,z-.012),(.045,-.231,z),(.041,-.229,z+.013)],[.004,.011,.002],rock,4,ivory)
  if j=='Light_Head':
   plate(flat([(.014,.696),(.051,.705),(.079,.724),(.056,.698),(.03,.689)],-.241),(.044,-.248,.703),glow,glow,.004,.86)
   pipe([(.021,-.249,.696),(.045,-.251,.704),(.068,-.247,.716)],[.001,.0035,.0004],core,3)
  if j=='Body':
   outline=[(.033,.56),(.088,.6),(.191,.625),(.251,.575),(.235,.507),(.14,.466),(.051,.492)]
   plate([(x,-.226+.09*x,z) for x,z in outline],(.144,-.25,.55),rock,edge,.055,.78)
   pipe([(.049,-.207,.496),(.146,-.209,.458),(.247,-.172,.488)],[.006,.015,.003],shade,4)
  if j=='Light_Body':
   coords=[(.108,.599),(.074,.555),(.12,.495),(.199,.535),(.16,.582),(.116,.556),(.135,.536),(.157,.549)]
   pipe([(x,-.255+.076*abs(x-.14),z) for x,z in coords],[.001,.004,.005,.005,.005,.004,.004,.001],glow,3)
 side=1
 if j=='Head':
  plate(flat([(-.041,.677),(0,.696),(.041,.677),(.04,.635),(0,.609),(-.04,.635)],-.227),(0,-.235,.651),dark,shade)
  plate(flat([(-.037,.763),(.037,.763),(.014,.724),(0,.686),(-.014,.724)],-.236),(0,-.251,.742),rock,ivory,.016)
  plate(flat([(0,.739),(.019,.711),(0,.67),(-.019,.711)],-.253),(0,-.268,.711),ivory,amber,.022)
 if j=='Light_Head':
  for k in range(3):
   a=k*math.tau/3
   pipe([(r*math.cos(t+a),-.24,.653+r*math.sin(t+a)) for t,r in [(0,.038),(.65,.032),(1.4,.024),(2,.016),(2.33,.009)]],[.001,.002,.0025,.002,.0008],glow,3)
 if j=='Light_Body':
  pipe([(0,-.245,.442),(0,-.255,.478),(0,-.244,.539)],[.001,.036,.001],glow,4,core)
 bmesh.ops.recalc_face_normals(bm,faces=[f for f in bm.faces if f.index<0])
 bm.to_mesh(me);bm.free();me.update()
 o.vertex_groups[j.removeprefix('Light_')].add(list(range(len(me.vertices))),1,'REPLACE')
print('TRIS',sum(len(o.data.polygons) for o in s.objects if o.type=='MESH'))
s.frame_set(1)
b.context.preferences.filepaths.save_version=0
b.ops.object.select_all(action='DESELECT')
for o in s.objects:
 if o.type in ('MESH','ARMATURE'):o.select_set(True)
b.ops.export_scene.fbx(filepath=str(p/'RootColossus.fbx'),use_selection=True,add_leaf_bones=False,bake_anim_use_all_actions=False,bake_anim_use_nla_strips=False)
b.ops.export_scene.gltf(filepath=str(p/'RootColossus.glb'),use_selection=True,export_animation_mode='SCENE')
b.ops.wm.save_as_mainfile(filepath=str(p/'RootColossus.blend'),compress=True)
exec((p/'shoot.py').read_text().split("exec((p/'lighting")[0])
s.display.shading.color_type='TEXTURE';s.display.shading.studio_light='paint.sl'

cam.ortho_scale=.71
eye.location=(0,-3,.74)
eye.rotation_euler=(V((0,-.1,.67))-eye.location).to_track_quat('-Z','Y').to_euler()
still('Test')
