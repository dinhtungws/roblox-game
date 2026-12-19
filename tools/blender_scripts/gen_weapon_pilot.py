"""Build the six independent armory studies in Blender 5.x, offline.
blender -b --factory-startup --python-exit-code 1 -P tools/blender_scripts/gen_weapon_pilot.py -- 01A 01B
Omit the names to build all. Pass --render after the separator for front and oblique plates.
"""
import bpy, bmesh, json, math, sys, time
import numpy as np
from math import sin, cos, pi, tau
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "assets/models/weapon_pilot"
IN = ROOT / 'assets/concepts_clean'
RENDERS = ROOT / 'docs/weapon-pilot'
# Crop coordinates from approved paintings. All geometry is authored in these spaces.
SPECS = {
 '01':('dawn_katana', 'wooden_katana', (672,148,400,2320), (211,1940), 4.62/1924),
 '08':('rime_fangs','twin_fang_blades', (480,110,460,1820), (214,1450),4.36/1424),
 '13':('astral_chakram','astral_chakram', (0,0,2048,2048),(512,655),2.72/580)
}
LABELS = {'01A':'First Light','01B':'Solar Crown','08A':'Wolf Song',
          '08B':'Winter Hunt','13A':'Meridian','13B':'Eclipse'}
# Side and trim paint. Each entry has a shadow, middle, edge, metalness, roughness, emission.
PAINT = {
 'gold':('633219','ce8c3b','ffeca1',.76,.32,0),
 'bronze':('3a1822','995026','f4a245',.69,.4,0),
 'silk':('270d20','832239','e45b51',.08,.68,0),
 'leather':('080f23','1c2639','615562',.04,.71,0),
 'sun':('d52c04','ff8c0c','fff28b',.15,.26,.89),
 'flare':('be3010','ff5334','ffba54',.22,.29,.58),
 'silver':('243451','86a7cb','f3ffff',.59,.31,0),
 'night':('081128','243853','6881a8',.53,.39,0),
 'ice':('1f4785','62c8f4','edffff',.19,.25,.16),
 'frost':('116dca','15dafa','bdffff',.12,.23,.92),
 'wrap':('0a1027','1c365b','4871a1',.04,.68,0),
 'tide':('072133','164b69','55a0b8',.07,.63,0),
 'star':('172696','1f80ee','44faff',.16,.26,.71),
 'ivory':('9d5c2c','f2c371','fffbd2',.61,.32,0)
}
def color(h):
 return np.array([int(h[i:i+2],16) for i in (0,2,4)],np.float32)/255

def image_file(name,a,linear=False):
    h,w=a.shape[:2]
    im=bpy.data.images.new(name,width=w,height=h,alpha=False)
    im.colorspace_settings.name='Non-Color'
    data=np.ones((h,w,4),np.float32)
    data[:,:,:3]=a[::-1] if a.ndim==3 else a[::-1,:,None]
    im.pixels.foreach_set(np.ascontiguousarray(data).ravel())
    im.filepath_raw=str(folder/(name+'.png'))
    im.file_format='PNG'
    im.save()
    im.colorspace_settings.name='Non-Color' if linear else 'sRGB'
    im.reload()
    return im

def bake():
    global panel,pw,ph
    # Project each painting onto its shaped panels. Bleed edges into the UV gutter,
    # keeping the alpha cutout out of the opaque material.
    orig=bpy.data.images.load(str(IN/(key+'_'+slug+'.png')))
    orig.colorspace_settings.name='Non-Color'
    w,h=orig.size
    a=np.empty(w*h*4,np.float32)
    orig.pixels.foreach_get(a)
    x,y,sw,sh=crop
    a=a.reshape(h,w,4)[::-1][y:y+sh,x:x+sw].copy()
    bpy.data.images.remove(orig)
    pw,ph=((296,1008) if key=='01' else (352,1008) if key=='08' else (1008,886))
    # Ring source includes empty corners. Only used surface regions are sampled.
    yy,xx=np.ogrid[:ph,:pw]
    u=(xx+.5)*(sw/pw)-.5
    v=(yy+.5)*(sh/ph)-.5
    i=u.astype(int)
    j=v.astype(int)
    tex=sum(a[j+dy,i+dx]*(1-np.abs(u-i-dx))[:,:,None]*(1-np.abs(v-j-dy))[:,:,None]
            for dy in (0,1) for dx in (0,1)).astype(np.float32)
    valid=tex[:,:,3]>.6
    for _ in range(11):
        fresh=valid.copy()
        for axis,direction in [(0,-1),(0,1),(1,-1),(1,1)]:
            ids=~fresh & np.roll(valid,direction,axis)
            tex[ids]=np.roll(tex,direction,axis)[ids]
            fresh|=ids
        valid=fresh
    rgb=tex[:,:,:3]
    R,G,B=rgb.transpose(2,0,1)
    nx,ny=(xx+.5)/pw,(yy+.5)/ph
    if key=='01':
        ember=np.clip((R-G-.17)*5,0,1)*np.clip((R-.64)*4,0,1)
        light=ember*.78
        metal=.55+.16*(R>G)
        rough=.42-.16*G
    else:
        light=np.clip((G-R-.15)*4,0,1)*np.clip((G-.60)*5,0,1)*np.clip((B-.72)*4,0,1)
        if key=='13':
            radius=np.hypot(nx-.5,ny-.5)*1024
            light=np.maximum(light,np.clip((B-.50)*3,0,1)*(radius<38))
            if alt:
                light=np.maximum(light,((radius>284)&(radius<328))*np.clip((.55-R)*3,0,1)*.55)
        metal=.45+.26*(R>B)
        rough=.43-.15*G
    atlas=np.zeros((1024,1024,3),np.float32)
    atlas[:]=color('172235')
    emit=np.zeros_like(atlas)
    mr=np.ones_like(atlas)
    mr[:,:,1]=.46
    mr[:,:,2]=.4
    panel={}
    src=np.s_[8:8+ph,8:8+pw]
    atlas[src]=rgb
    emit[src]=rgb*light[:,:,None]
    if key=='13' and alt:
        engr=(radius>284)&(radius<328)&(R<.5)
        emit[src][engr]=color('28bfff')*.69
        emit[src][(radius>223)&(radius<227)]=color('2fabff')*.85
    mr[src+(1,)]=rough
    mr[src+(2,)]=metal*(1-.7*light)
    # Paint side channels along the grain with broken highlights and hammered flecks.
    rng=np.random.default_rng(4876)
    for k,(name,(c0,c1,c2,m,r,e)) in enumerate(PAINT.items()):
        if key=='13':
            x0,y0,W,H=6+144*(k%7),902+61*(k//7),140,57
        else:
            x0,y0,W,H=380+320*(k%2),7+144*(k//2),312,138
        panel[name]=(x0+4,y0+4,W-8,H-8)
        fy,fx=np.mgrid[0:1:H*1j,0:1:W*1j]
        fibres=.035*np.sin(82*fy+2*np.sin(6*fx))+.017*np.cos(151*fy+7*fx)
        patina=.06*np.sin(7*fx+fy*2)+.04*np.cos(17*fx-5*fy)
        val=np.clip(.29+.38*np.sin(pi*fy)+.28*np.exp(-((fy-.18)/.068)**2)
                    +fibres+patina+rng.normal(0,.014,(H,W)),.04,1.)
        val=np.clip(val+.23*((fy<.1)&(np.cos(56*fx)>0)),0,1)
        col=color(c0)+(color(c1)-color(c0))*np.minimum(1,val/.56)[:,:,None]
        col+=(color(c2)-color(c1))*np.clip((val-.56)/.44,0,1)[:,:,None]
        rect=np.s_[y0:y0+H,x0:x0+W]
        atlas[rect]=col
        emit[rect]=col*e
        mr[rect+(1,)]=np.clip(r+.15*(.5-val),0,1)
        mr[rect+(2,)]=m
    maps={n:image_file(n,data,lin) for n,data,lin in [
        ('BaseColor',atlas,False),('Emissive',emit,False),('MetalRough',mr,True),
        ('Metalness',mr[:,:,2],True),('Roughness',mr[:,:,1],True)]}
    mat=bpy.data.materials.new(slug+' • painted enamel')
    mat.use_nodes=True
    tree=mat.node_tree
    p=tree.nodes.get('Principled BSDF')
    p.inputs['Emission Strength'].default_value=1.6 if alt else 1.27
    for n,pos,pin in [('BaseColor',350,'Base Color'),('Emissive',-360,'Emission Color'),('MetalRough',0,None)]:
        t=tree.nodes.new('ShaderNodeTexImage')
        t.image=maps[n]
        t.location=(-790,pos)
        if pin:tree.links.new(t.outputs[0],p.inputs[pin])
        else:
            sep=tree.nodes.new('ShaderNodeSeparateColor')
            sep.location=(-400,0)
            tree.links.new(t.outputs[0],sep.inputs[0])
            tree.links.new(sep.outputs[1],p.inputs['Roughness'])
            tree.links.new(sep.outputs[2],p.inputs['Metallic'])
    return mat


def uv(p,paint,u,v):
    if paint=='art':
        w,h=(1024,1024) if key=='13' else crop[2:]
        return ((8+pw*p[0]/w)/1024,1-(8+ph*p[1]/h)/1024)
    x,y,w,h=panel[paint]
    return (x/1024+w/1024*u,1-(y+h*v)/1024)

class Part:
    def __init__(self,name,origin=None):
        global active
        active=self
        self.name=name
        self.origin=origin or pivot
        self.verts=[]
        self.faces=[]
        self.uv=[]
        self.smooth=[]
        parts.append(self)

    def grid(self,rows,paint,loop=False,closed=False,cap=True,smooth=True):
        # Sweep a cyclic section over an open or closed path.
        n,m=len(rows),len(rows[0])
        start=len(self.verts)
        for row in rows:
            assert len(row)==m
            self.verts.extend(row)
        def f(indices,coords,p,s):
            self.faces.append(indices)
            self.uv.append([uv(self.verts[idx],p,*t) for idx,t in zip(indices,coords)])
            self.smooth.append(s)
        for j in range(n if loop else n-1):
            for k in range(m):
                ids=[(j,k),(j,k+1),(j+1,k+1),(j+1,k)]
                coords=[(y/(n if loop else n-1),x/m) for y,x in ids]
                idx=[start+(y%n)*m+x%m for y,x in ids]
                f(idx,coords,paint[k] if isinstance(paint,list) else paint,smooth)
        if not loop and cap:
            for j in [0,n-1]:
                ids=[start+j*m+k for k in range(m)]
                center=tuple(sum(self.verts[a][i] for a in ids)/m for i in range(3))
                c=len(self.verts)
                self.verts.append(center)
                for k in range(m):
                    f([ids[k],ids[(k+1)%m],c],[(0,.23),(1,.23),(.5,.78)],
                      paint[0] if isinstance(paint,list) else paint,False)

    def build(self):
        ox,oy=self.origin
        def xyz(p):return ((p[0]-ox)*scale,-p[2]*scale,(oy-p[1])*scale)
        mesh=bpy.data.meshes.new(self.name)
        mesh.from_pydata([xyz(p) for p in self.verts],[],self.faces)
        mesh.materials.append(material)
        layer=mesh.uv_layers.new(name='Enamel')
        for poly,coords,s in zip(mesh.polygons,self.uv,self.smooth):
            poly.use_smooth=s
            for i,co in zip(poly.loop_indices,coords):layer.data[i].uv=co
        bm=bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.triangulate(bm,faces=list(bm.faces),quad_method='BEAUTY')
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        for ed in bm.edges:
            if ed.calc_face_angle(0)>math.radians(44):ed.smooth=False
        assert all(e.is_manifold for e in bm.edges),self.name
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        obj=bpy.data.objects.new(self.name,mesh)
        obj.location=((ox-pivot[0])*scale,0,(pivot[1]-oy)*scale)
        bpy.context.collection.objects.link(obj)
        obj['role']=self.name
        obj['weapon_id']=gameid
        return obj

def tube(path,r,paint,n=8,squash=1,loop=False,smooth=True):
    rows=[]
    last=None
    for j,p in enumerate(path):
        q=Vector(path[(j+1)%len(path) if loop else min(j+1,len(path)-1)])
        t=(q-Vector(path[j-1 if loop or j else 0])).normalized()
        axis=Vector((0,0,1)) if abs(t.z)<.91 else Vector((1,0,0))
        normal=t.cross(axis).normalized()
        if last is not None and normal.dot(last)<0:normal.negate()
        last=normal
        side=t.cross(normal)
        rad=r[j] if isinstance(r,list) else r
        rows.append([tuple(Vector(p)+rad*(normal*cos(k*tau/n)+side*sin(k*tau/n)*squash)) for k in range(n)])
    active.grid(rows,paint,loop=loop,smooth=smooth)

def lathe(x,y,profile,paint,n=24,axis='y',z=0,ratio=1,angle=0,smooth=True):
    # (axial displacement, radius) pairs, around grip axis or face normal
    rows=[]
    for h,r in profile:
        row=[]
        for k in range(n):
            a=tau*k/n+angle
            dx,d=r*cos(a),r*sin(a)
            row.append((x+dx,y+h,z+d*ratio) if axis=='y' else (x+dx,y+d*ratio,z+h))
        rows.append(row)
    active.grid(rows,paint,smooth=smooth)

def collar(x,y,r,t,paint='gold',n=20,ratio=.85):
    lathe(x,y,[(-t*.5,r*.92),(-t*.28,r),(t*.28,r),(t*.5,r*.92)],paint,n,ratio=ratio)

def gem(x,y,z,r,paint,ratio=1,n=10,frame='gold',height=1):
    sign=1 if z>0 else -1
    if frame:
        lathe(x,y,[(0,r*1.25),(sign*r*.23,r*1.23),(sign*r*.39,r*.98)],frame,n,'z',z,ratio,0,False)
    lathe(x,y,[(sign*r*.18,r),(sign*r*.52*height,r*.9),(sign*r*.82*height,r*.43)],
          paint,n,'z',z,ratio,0,False)

def annulus(x,y,section,paint,n=48,axis='z',z=0):
    rows=[]
    for j in range(n):
        a=tau*j/n
        rows.append([(x+rad*cos(a), y+rad*sin(a), z+d) if axis=='z' else
                     (x+rad*cos(a),y+d,z+rad*sin(a)) for rad,d in section])
    active.grid(rows,paint,loop=True)

def band(x,y,r,w,d,paint,n=48,axis='z',z=0):
    a,b=r-w/2,r+w/2
    annulus(x,y,[(a,0),(a+w*.17,d),(b-w*.17,d),(b,0),(b-w*.17,-d),(a+w*.17,-d)],paint,n,axis,z)

def leaf(path,paint,face=1,smooth=False):
    # centers, depth, half-width and dorsal rise. A solid lance with six sided cross section.
    rows=[]
    for j,(x,y,d,w,h) in enumerate(path):
        a,b=path[max(0,j-1)],path[min(len(path)-1,j+1)]
        dx,dy=b[0]-a[0],b[1]-a[1]
        l=math.hypot(dx,dy)
        rows.append([(x+dy/l*s*w,y-dx/l*s*w,(d+t*h)*face) for s,t in
                     [(-1,0),(-.66,.62),(.05,1),(.69,.47),(1,0),(0,-.45)]])
    active.grid(rows,paint,smooth=smooth)

def blade(profile,thick,sections=None):
    cross=sections or [(0,0),(.09,.42),(.45,.92),(.62,1),(.8,.74),(.96,.42),(1,0),(.96,-.42),(.8,-.74),(.62,-1),(.45,-.92),(.09,-.42)]
    rows=[]
    for y,x1,x2,h in profile:
        rows.append([(x1+(x2-x1)*f,y,thick*h*r) for f,r in cross])
    active.grid(rows,'art')

def grip(cx,y0,y1,r,paint,count,base='leather'):
    # Offset overlapping wraps, on an elliptical core, with the knot on the reverse.
    rows=[]
    for j in range(9):
        y=y0+(y1-y0)*j/8
        rad=r*(.94-.065*sin(j*pi/8))
        rows.append([(cx(y)+rad*cos(tau*k/16),y,rad*.81*sin(tau*k/16)) for k in range(16)])
    active.grid(rows,base)
    pitch=(y1-y0)/count
    for j in range(count):
        for side in [-1,1]:
            rows=[]
            steps=8 if key=='13' else 12
            for k in range(steps+1):
                a=tau*k/steps
                t=(j+.5)/count
                y=y0+pitch*(j+.5+.29*side*cos(a))
                rad=r*(.98-.063*sin(pi*t))+(2 if side>0 else 0)
                rows.append([(cx(y+dy*pitch)+(rad+dr)*cos(a),y+dy*pitch,(rad+dr)*.82*sin(a))
                             for dy,dr in [(-.23,-4),(-.204,3),(.01,5),(.204,3),(.23,-4),(.0,-9)]])
            active.grid(rows[:-1],paint,loop=True)


def dawn():
    Part("Edge")
    # The blade thins sharply through the last fifth. The mune stays blunt.
    prof=[(17,372,375,.035),(41,338,368,.26),(72,307,360,.52),(109,278,351,.71),
          (149,255,342,.8),(192,239,332,.86),(230,229,324,.9),(315,212,307,.94),
          (410,197,294,.96),(510,184,283,.98),(600,173,275,1),(700,162,268,1),
          (810,151,261,1),(920,143,256,1),(1040,136,252,1),(1160,131,250,1),
          (1290,129,249,1),(1390,128,250,1),(1490,130,254,1),(1540,130,254,1)]
    blade(prof,32 if alt else 24,[(0,0),(.105,.45),(.53,.88),(.6,1),(.69,.81),(.9,.81),(.98,.65),
         (1,.42),(1,-.42),(.98,-.65),(.9,-.81),(.69,-.81),(.6,-1),(.53,-.88),(.105,-.45)])
    # Raised inlaid spine with a dark separator.
    for side in [-1,1]:
        tube([(a+(b-a)*.924,y,side*h*(25 if alt else 18.4)) for y,a,b,h in prof[3:]],3.4,'gold' if alt else 'bronze',6)
    Part("Hilt")
    cx=lambda y:195+46*((y-1660)/555)**1.7
    grip(cx,1674,2210,65,'silk',9)
    collar(195,1667,76,59)
    collar(195,1688,75,12,'bronze')
    lathe(239,2213,[(-25,61),(-10,71),(7,68),(59,66),(78,56),(89,28)],'gold',24,ratio=.85)
    collar(239,2212,73,14,'bronze')
    collar(239,2270,70,18)
    # Ferrule and pierced guard, with a genuine air gap between spokes.
    lathe(194,1552,[(-68,64),(-54,71),(22,73),(60,79),(89,68)],'gold',24,ratio=.70)
    collar(194,1495,71,15,'ivory',24,.71)
    collar(194,1594,89,40,'bronze')
    collar(194,1592,90,14,'ivory')
    band(194,1613,160,29,16,'gold',48,'y')
    for k in range(10 if alt else 8):
        a=tau*k/(10 if alt else 8)
        tube([(194+r*cos(a),1613,r*sin(a)) for r in (55,91,142,158)],[18,13,8,12],'gold',6)
    if alt:
        band(194,1632,129,14,9,'bronze',32,'y')
        for s in [-1,1]:
            leaf([(194+s*99,1615,0,27,34),(194+s*175,1581,0,38,39),
                (194+s*221,1514,0,27,24),(194+s*239,1420,0,1,2)],'gold')
            leaf([(194+s*108,1608,1,29,32),(194+s*220,1600,0,22,24),(194+s*301,1552,0,1,2)],'bronze')
            for sign in [-1,1]:
                leaf([(194+s*143,1591,32,11,6),(194+s*187,1542,31,10,6),(194+s*223,1484,16,1,2)],'flare',sign)
        # partial solar corona behind the habaki
        for side in [-1,1]:
            tube([(194+100*cos(a),1541-100*sin(a),side*23) for a in np.linspace(-.62,pi+.62,29)],8,'ivory',6)
            for j in range(7):
                a=.16+j*(pi-.32)/6
                leaf([(194+r*cos(a),1541-r*sin(a),25,w,h) for r,w,h in [(97,10,10),(115,11,12),(150 if j%2 else 135,.8,.8)]],'gold',side)
    Part("Sunstone")
    for side in [-1,1]:
        gem(194,1550,side*46,47,'sun',.89,16,'bronze')
        gem(239,2244,side*53,23,'sun' if alt else 'bronze',1,10,'ivory')
        for j in (1,4,7):
            y=1674+(j+.5)*536/9
            gem(cx(y),y,side*51,25,'sun' if alt else 'gold',.52,4,'bronze')
        if alt:
            for s in [-1,1]:
                gem(194+s*172,1574,side*34,20,'sun',1,8,'gold')
    if alt:
        Part('DawnFilament')
        for s in [-1,1]:
            tube([(a+.605*(b-a),y,s*h*32) for y,a,b,h in prof[2:]],2.8,'sun',6)
    return (374,17)

def rime():
    Part('Fang')
    prof=[(26,68,70,.045),(42,79,98,.21),(75,94,144,.48),(112,107,185,.64),
          (155,120,222,.73),(201,127,254,.81),(236,132,263,.87),(238,133,278,.87),
          (292,139,302,.92),(301,147,306,.94),(307,141,309,.94),(362,142,331,.96),
          (409,140,345,1),(459,134,357,1),(502,124,366,1),(539,112,372,1),
          (577,122,379,1),(605,128,355,1),(640,132,337,1),(680,136,326,1),
          (695,138,312,1),(711,139,322,1),(795,138,316,1),(874,136,324,1),
          (893,134,318,1),(907,133,331,1),(966,137,354,1),(1024,142,384,1),
          (1045,149,355,1),(1074,148,335,.96),(1120,143,322,.89),(1160,137,334,.82),
          (1200,149,311,.81),(1240,162,270,.75),(1278,160,260,.57)]
    blade(prof,44 if alt else 37,[(0,0),(.09,.5),(.29,.81),(.4,.74),(.49,.69),(.66,.77),(.76,1),(.94,.26),(1,0),
                          (.94,-.26),(.76,-1),(.66,-.77),(.49,-.69),(.4,-.74),(.29,-.81),(.09,-.5)])
    Part('WolfGuard')
    # A sculpted wolf mask layered over a swept quillon and two separate tufts.
    blade([(1122,152,247,.68),(1148,119,281,.87),(1172,111,348,1),(1210,100,381,.97),
           (1234,143,330,.87),(1258,150,287,.78),(1290,161,265,.74)],49)
    for s in [-1,1]:
        leaf([(172,1136,39,65,23),(237,1175,45,48,19),(306,1190,42,57,24),
              (370,1208,36,57,21),(391,1265,25,35,25),(382,1330,15,23,15),(366,1385,2,1,1)],'art',s,True)
        leaf([(151,1038,54,50,28),(120,1122,50,65,38),(86,1183,34,42,29),
              (51,1220,12,22,13),(23,1241,2,.8,1)],'art',s)
        leaf([(140,1072,50,42,32),(155,1163,55,52,31),(190,1211,46,40,20),(222,1256,29,1,1)],'art',s)
        leaf([(126,799,16,2,1),(153,844,36,39,20),(158,924,49,51,26),
              (144,994,59,79,35),(138,1062,60,79,44),(151,1110,52,64,31),(184,1162,36,1,2)],'art',s,True)
        leaf([(150,842,42,5,4),(174,901,55,26,20),(199,982,71,24,17),
              (245,1019,59,2,3)],'silver',s)
        leaf([(116,950,56,6,4),(94,1015,65,22,22),(80,1083,55,23,17),(38,1120,14,1,1)],'silver',s)
        if alt:
            leaf([(135,1082,41,41,26),(53,1032,31,34,21),(20,944,12,20,15),(0,824,1,1,1)],'ice',s)
            leaf([(132,969,40,27,21),(87,896,28,34,28),(93,765,13,17,15),(73,692,2,1,1)],'silver',s)
            leaf([(310,1194,48,32,22),(385,1144,33,31,20),(433,1051,2,1,1)],'ice',s)
            tube([(122,1045,s*79),(60,1011,s*52),(28,934,s*26),(6,861,s*8)],4,'frost',5)
    Part('Hilt')
    cx=lambda y:207+27*((y-1275)/328)**2
    grip(cx,1280,1610,56,'wrap',6,'night')
    collar(208,1277,69,28,'silver',16)
    collar(236,1609,65,25,'silver',16)
    lathe(242,1645,[(-40,52),(-20,63),(22,72),(40,61)],'night',16,ratio=.83)
    collar(243,1675,69,13,'silver',16)
    blade([(1627,246,306,.42),(1673,202,333,.81),(1737,222,339,.78),
           (1772,282,364,.55),(1800,333,382,.19),(1803,373,384,.06)],48)
    Part('WolfEyes')
    for s in [-1,1]:
        gem(134,1007,s*91,19,'art',1.65,8,'night')
        if alt:
            gem(243,1642,s*48,24,'frost',1.18,6,'silver')
            leaf([(215,1228,62,14,9),(281,1247,41,19,13),(314,1313,11,1,1)],'ice',s)
    return (68,26)


def astral():
    center=(512,512)
    Part('Orbit',center)
    sec=[(271,-14),(271,14),(279,24),(286,29),(326,29),(338,24),(355,13),(377,0),
         (355,-13),(338,-24),(326,-29),(286,-29),(279,-24)]
    annulus(512,512,sec,['bronze']+['art']*12,88)
    for k in range(8 if alt else 4):
        angle=k*pi/2
        # Swept double-bevel blades. Each root sits inside the broad engraved ring.
        rows=[]
        for px,top,bottom,h in [(364,193,202,4),(410,148,195,19),(458,111,184,28),
            (501,88,173,30),(540,77,168,28),(568,74,150,23),(584,74,100,12),(605,77,87,6),(626,81,82,.4)]:
            row=[]
            for t,d in [(0,0),(.12,.44),(.45,1),(.91,.48),(1,0),(.91,-.48),(.45,-1),(.12,-.44)]:
                x=px-512
                y=top+(bottom-top)*t-512
                row.append((512+x*cos(angle)-y*sin(angle),512+x*sin(angle)+y*cos(angle),h*d))
            rows.append(row)
        start=len(active.verts)
        active.grid(rows,'art')
        if k>=4:
            # Duplicate the painted blade at a diagonal as a smaller second row.
            for ix in range(start,len(active.verts)):
                x,y,z=active.verts[ix]
                a0=angle-pi/2
                rr=365+.80*(math.hypot(x-512,y-512)-365)
                ang=a0+.80*math.remainder(math.atan2(y-512,x-512)-a0,tau)+pi/4
                active.verts[ix]=(512+rr*cos(ang),512+rr*sin(ang),z*.95)
        if alt and k<4:
            a=angle+pi/4
            for s in [-1,1]:
                gem(512+318*cos(a),512+318*sin(a),s*26,16,'star',1,8,'gold')
    Part('Carrier')
    annulus(512,512,[(218,-11),(218,11),(222,17),(235,20),(251,14),(254,0),(251,-14),(235,-20),(222,-17)],'art',56)
    for k in range(8):
        a=k*tau/8
        tube([(512+r*cos(a),512+r*sin(a),0) for r in [240,254,264,280]],[13,10,10,16],'gold',8)
        if k in (0,4,6):
            rows=[]
            for r,w,h in [(43,46,25),(72,29,19),(105,18,15),(165,15,14),(199,19,16),(236,38,18)]:
                rows.append([(512+r*cos(a)-w*u*sin(a),512+r*sin(a)+w*u*cos(a),d*h)
                    for u,d in [(-1,0),(-.84,.66),(0,1),(.84,.66),(1,0),(.84,-.66),(0,-1),(-.84,-.66)]])
            active.grid(rows,'art')
        for s in [-1,1]:
            gem(512+235*cos(a),512+235*sin(a),s*14,15 if k%2==0 else 6,'gold' if not alt else 'star',1,6,'bronze')
    grip(lambda y:512,590,723,24,'tide',4)
    collar(512,587,34,22,'gold',16,1)
    collar(512,726,31,20,'gold',16,1)
    lathe(512,752,[(-18,22),(-1,21),(10,29),(24,10)],'gold',16)
    lathe(512,512,[(-33,49),(-22,65),(0,72),(22,65),(33,49)],'night',32,'z')
    Part('Polaris',center)
    for s in [-1,1]:
        band(512,512,65,12,8,'gold',24,'z',s*20)
        for j in range(8):
            a=tau*j/8
            leaf([(512+cos(a)*r,512+sin(a)*r,35,w,h) for r,w,h in
                 [(32,9,9),(46,12,12),(93 if alt and j%2==0 else 68,1,1)]],'ivory',s)
        gem(512,512,30*s,37,'art',1,16,'gold')
        for j in range(4):
            a=tau*j/4
            leaf([(512+cos(a)*r,512+sin(a)*r,d,w,h)
                  for r,d,w,h in [(1,61,4,3),(9,60,4,3),(28,54,.5,.5)]],'frost',s)
    if alt:
        Part('StarTracks',center)
        for s in [-1,1]:
            annulus(512,512,[(338,0),(340,3.6),(344,0),(340,-3.6)],'frost',64,z=s*22)
    return (512,74)

def build(code):
    global key,alt,pivot,parts,material,crop,scale,folder,slug,gameid
    bpy.ops.wm.read_factory_settings(use_empty=True)
    key=code[:2]
    alt=code[-1]=='B'
    slug,gameid,crop,pivot,studs=SPECS[key]
    scale=studs/3.57
    folder=BASE/(code+'_'+slug)
    folder.mkdir(exist_ok=True,parents=True)
    parts=[]
    material=bake()
    tip={'01':dawn,'08':rime,'13':astral}[key]()
    objects=[part.build() for part in parts]
    if key=='08':
        for obj in objects.copy():
            twin=obj.copy()
            twin.data=obj.data.copy()
            twin.name='Left_'+obj.name
            obj.name='Right_'+obj.name
            for v in twin.data.vertices:v.co.x=-v.co.x
            twin.data.flip_normals()
            bpy.context.collection.objects.link(twin)
            twin.location.x=-obj.location.x+600*scale
            objects.append(twin)
    # Editable master. The two hand pivots are separate, the orbit spins around local Y.
    for obj in objects:obj.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.context.view_layer.update()
    count=sum(len(o.data.polygons) for o in objects)
    print('PILOT',code,count,[(o.name,len(o.data.polygons)) for o in objects],flush=True)
    file=folder/(code+'_'+slug)
    bpy.ops.export_scene.gltf(filepath=str(file)+'.glb',export_format='GLB',export_yup=True,
       export_materials='EXPORT',export_extras=True,export_image_format='AUTO',use_selection=True)
    bpy.ops.export_scene.fbx(filepath=str(file)+'.fbx',use_selection=True,object_types={'MESH'},
       axis_forward='-Z',axis_up='Y',apply_unit_scale=True,apply_scale_options='FBX_SCALE_UNITS',
       use_mesh_modifiers=True,bake_anim=False,path_mode='COPY',embed_textures=True)
    info=dict(variant=code,name=LABELS[code],id=gameid,source='assets/concepts_clean/'+key+'_'+slug+'.png',
              triangles=count,units='meters',studs_per_meter=3.57,blade_axis_blender='+Z',grip_origin=[0,0,0],
              tip_studs=[round((tip[0]-pivot[0])*studs,4),round((pivot[1]-tip[1])*studs,4),0],
              parts=[dict(name=o.name,triangles=len(o.data.polygons),origin_m=[round(c,6) for c in o.location]) for o in objects])
    (folder/'manifest.json').write_text(json.dumps(info,indent=2),encoding='utf8')
    setup(objects)
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.preferences.filepaths.file_preview_type='NONE'
    bpy.ops.wm.save_as_mainfile(filepath=str(file)+'.blend',compress=True)
    if '--render' in args:
        render(code,objects)


def frame(objs,yaw,pitch,aspect):
    sc=bpy.context.scene
    pts=[o.matrix_world @ v.co for o in objs for v in o.data.vertices]
    cam=sc.camera
    view=Vector((sin(yaw)*cos(pitch),-cos(yaw)*cos(pitch),sin(pitch)))
    q=(-view).to_track_quat('-Z','Y')
    p=np.array([q.inverted() @ pt for pt in pts])
    mid=Vector((p.min(0)+p.max(0))*.5)
    cam.rotation_euler=q.to_euler()
    cam.location=q@mid+view*5
    span=p.max(0)-p.min(0)
    cam.data.ortho_scale=max(span[0]/aspect,span[1])*1.115*max(1,aspect)

def setup(objs):
    sc=bpy.context.scene
    sc.render.engine='CYCLES'
    sc.cycles.samples=5
    sc.cycles.use_denoising=True
    sc.cycles.max_bounces=3
    sc.world=bpy.data.worlds.new('Indigo studio')
    sc.world.color=(.42,.48,.61)
    sc.view_settings.view_transform='AgX'
    sc.view_settings.look='AgX - Medium High Contrast'
    sc.render.film_transparent=True
    sc.render.image_settings.file_format='PNG'
    sc.render.image_settings.color_mode='RGBA'
    sc.render.resolution_percentage=100
    sc.render.resolution_x=1200 if key!='01' else 720
    sc.render.resolution_y=1500
    for loc,watts,size,col in [
       ((-2,-3,3),152,3.6,(1,.85,.69)),((2,-2,1.2),88,2.7,(.60,.82,1)),
       ((-1.2,.8,1.1),110,1.4,(.32,.65,1)),((1,.7,-.8),64,1.6,(1,.64,.4))]:
        bpy.ops.object.light_add(type='AREA',location=loc)
        l=bpy.context.object
        l.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
        l.data.energy=watts
        l.data.color=col
        l.data.size=size
    bpy.ops.object.camera_add()
    sc.camera=bpy.context.object
    sc.camera.data.type='ORTHO'
    frame(objs,.26,.18,sc.render.resolution_x/sc.render.resolution_y)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]

def render(code,objs):
    RENDERS.mkdir(parents=True,exist_ok=True)
    sc=bpy.context.scene
    for suffix,yaw,pitch in [('front',.065,.16 if key=='01' else .035),('angle',-.92,.33)]:
        if '--draft' in args:
            sc.cycles.samples=2
            sc.render.resolution_percentage=55
        if '--draft' not in args and suffix=='angle':sc.render.resolution_percentage=72
        if key=='13':sc.render.resolution_x=1500
        frame(objs,yaw,pitch,sc.render.resolution_x/sc.render.resolution_y)
        sc.render.filepath=str(RENDERS/(code+'_'+suffix+'.png'))
        bpy.ops.render.render(write_still=True)

args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
if __name__=='__main__':
    for choice in [arg for arg in args if arg in LABELS] or list(LABELS):
        build(choice)
