"""Blender 5: faceted fantasy bestiary. Coordinates are X, depth, height. Front is -Y."""
import bpy, math, re, json, sys
from math import sin,cos,pi,tau
from mathutils import Vector as V
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
root=Path(__file__).resolve().parents[2]
out=root/'assets/models/eclipse/monsters'
vox=root/'src/replicated/Shared/Voxels'
data=vox/'MonsterGeometry'
for folder in (out,data): folder.mkdir(parents=True,exist_ok=True)
specs=re.findall(r'build\("(.+?)", (\d+), "(.+?)", "(.+?)", "(.+?)", "(.+?)"\) -- (.+)',(vox/'VoxelMonsterBlueprints.luau').read_text())
assert len(specs)==32
sides=(-1,1)
def lr(s):return '_L' if s<0 else '_R'
def geom(j,c,points,faces):
    j='Light_'+j if not expansion and c=='G' and not j.startswith(('Wing','Rotor')) else j
    vs,fs=groups.setdefault(j,([],[]))
    base=len(vs); vs.extend(map(V,points))
    for f in faces:
        for k in range(1,len(f)-1):fs.append((c,base+f[0],base+f[k],base+f[k+1]))
def rings(j,c,rows,n=7,angle=0):
    if i==32: n=max(4,n-2)
    if i==1 and n==8:n=7
    vs=[];fs=[]
    for k,(p,u,v) in enumerate(rows):
        for a in range(n):
            t=a*tau/n+angle
            vs.append(V(p)+u*cos(t)+v*sin(t))
            if k:
                x=(k-1)*n+a;y=(k-1)*n+(a+1)%n
                fs.append((x,y,y+n,x+n))
    fs.extend([tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))])
    geom(j,c,vs,fs)
def orb(j,c,p,r,n=7,style=0):
    x,y,z=p;w,d,h=r
    rows=[(-1,.26),(-.47,.87),(.24,1),(.78,.7),(1,.24)] if not style else [(-1,.59),(-.54,1),(.65,.97),(1,.65)]
    rings(j,c,[((x,y,z+t*h),V((w*a,0,0)),V((0,d*a,0))) for t,a in rows],n,pi/n)
def pipe(j,c,ps,rs,n=6):
    ps=list(map(V,ps));rows=[];u=None
    for k,p in enumerate(ps):
        tangent=(ps[min(k+1,len(ps)-1)]-ps[max(0,k-1)]).normalized()
        if u is None:u=tangent.orthogonal()
        v=tangent.cross(u).normalized()
        if v.length<.01:v=tangent.orthogonal().normalized()
        u=v.cross(tangent).normalized()
        rows.append((p,u*rs[k],v*rs[k]))
    rings(j,c,rows,n)
def blade(j,c,a,b,w,d=None,n=5):
    a,b=V(a),V(b);v=b-a
    if d is None:d=w*.5
    u=V((v.z,0,-v.x)).normalized()
    if u.length<.1:u=V((1,0,0))
    f=v.normalized().cross(u)
    rings(j,c,[(a+v*t,u*w*r,f*d*r) for t,r in [(0,.42),(.38,1),(1,.025)]],n)
def disc(j,c,x,y,z,r,d=.09,n=10):
    pipe(j,c,[(x,y+d,z),(x,y,z),(x,y-d,z)],[r*.84,r,r*.84],n)
def core(j,x,y,z,r):
    for k,(c,a) in enumerate([('B',1),('C',.82),('K',.65),('G',.48),('W',.22)]):
        disc(j,c,x,y-k*r*.14,z,r*a,r*.12,8 if k<3 else 5)
def eyes(z,y,w=.48,h=.13):
    for s in sides:
        x=s*w*.54
        z0=z+h*.38
        for c,dy,width,height in [('K',0,.52,.195),('G',-.065,.375,.132),('K',-.111,.117,.098)]:
            p=V((x,y+dy,z0))
            u=V((s*w*width,.018,h*width))*s
            v=V((0,0,height))
            rings('Head',c,[(p+V((0,d,0)),u*r,v*r) for d,r in [(.047,.94),(-.041,1),(-.058,.76)]],4,pi/4)
        disc('Head','W',x-.029,y-.174,z0+.046,.029,.012,4)
        blade('Head','C',(s*w*.11,y-.061,z0+.091-h*.4),(s*w*1.24,y+.062,z0+.218+h*.73),.074,.055,4)

def crest(a,b,r,family,rank,n):
    # Paired carved leaves, gilded blades, ice prongs, vents, barbs and wind-swept fur.
    v=b-a
    u=V((v.z,0,-v.x)).normalized()
    f=v.normalized().cross(u)
    broad=(.32,.30,.245,.26,.31,.35)[family]*r*(1-.065*n)
    neck=(.49,.65,.32,.79,.62,.38)[family]
    bend=(.15,0,0,0,-.21,.18)[family]*r
    if v.x<0:bend=-bend
    for pigment,width,depth,offset in [('B',1,.17,0),('C',.73,.115,.104)]:
        rows=[]
        for t,k in [(0,.51),(neck,1),(1,.36 if family==3 else .045)]:
            p=a+v*t+u*(bend*4*t*(1-t))-V((0,offset*r*(1-t*.6),0))
            rows.append((p,u*broad*k*width,f*depth*r*k))
        rings('Head',pigment,rows,4)
    p=a+v*neck+u*bend-V((0,.195*r,0))
    blade('Head','G',p-v*.19,p+v*.22,.071*r,.038*r,4)
def crown(z,r=.45,count=5):
    for k in range(count):
        a=tau*k/count
        blade('Head','C' if k%2 else 'A',(r*sin(a),-r*cos(a),z),(r*1.55*sin(a),-r*1.55*cos(a),z+.64+.19*cos(a*2)),.17,.13)
def horns(z,w,h,tree=False):
    for s in sides:
        ps=[(.29*s,0,z),(.68*s,.04,z+.15),(w*s,.11,z+h*.58),((w-.13)*s,.18,z+h)]
        pipe('Head','B' if tree else 'C',ps,[.19,.154,.1,.009])
        if tree:
            for k in (1,2):
                a=ps[k]
                tip=(a[0]+s*.4,0,a[2]+.38)
                pipe('Head','A',[a,(a[0]+s*.31,.05,a[2]+.1),tip],[.084,.065,.008],5)
                if i!=14:blade('Head','C',tip,(tip[0]+s*.16,-.02,tip[2]+.24),.09,.034)
def flower(j,p,r):
    x,y,z=p
    for k in range(8):
        a=k*pi/4
        blade(j,'C' if k%2 else 'P',p,(x+r*sin(a),y+.095,z+r*cos(a)),r*.265,.104,4)
    disc(j,'G',x,y-.07,z,r*.31)
def feet(w,z,fat):
    for s in sides:
        j='Leg'+lr(s);x=w*s
        pipe(j,'B',[(x*.71,0,z),(x,-.13,z*.55),(x,.015,.22)],[fat*.94,fat*.75,fat*.68])
        orb(j,'A',(x,-.01,.49),(fat,fat,.36),6,1)
        orb(j,'B',(x,-.17,.18),(fat*1.24,fat*1.58,.18),7,1)
        blade(j,'C',(x,-fat,.35),(x,-fat-.035,.86),fat*.67,.09,4)
def mantle(z,w,cosmic=False):
    feather=i in (2,3,7,10,13,18,20,27,32)
    for s in sides:
        j='Wing'+lr(s)
        def pt(x,h,d=0):
            return V((s*w*x,.23+w*(.14*x+d),z+w*h))
        base=pt(.105,0)
        elbow=pt(.39,.21)
        wrist=pt(.61,.54)
        tip=pt(1,.43 if not feather else .68,.08)
        pipe(j,'B',[base,elbow,wrist,tip],[.155,.127,.106,.008],5)
        pipe(j,'C',[p+V((0,-.072,.038)) for p in (base,elbow,wrist,tip)],[.093,.078,.072,.004],4)
        blade(j,'C',wrist,pt(.663,.73),.092,.065,4)
        disc(j,'G',wrist.x,wrist.y-.092,wrist.z,.073,.047,5)
        if feather:
            for k in range(7):
                t=k/6
                a=base.lerp(wrist,.42+.52*t)
                b=pt(.48+.55*t,-.32+.88*t,.088)
                blade(j,'B' if k%2==0 else 'A',a,b,w*.095,w*.032,4)
                blade(j,'C' if k%2 else 'G',a+V((0,-.055,0)),b,w*.039,w*.021,4)
            continue
        fan=[base,pt(.44,-.29),pt(.742,-.18,.06),pt(.927,.072,.09),tip]
        for k,(a,b) in enumerate(zip(fan,fan[1:])):
            scallop=a.lerp(b,.5).lerp(wrist,.24)
            ridge=(a+b+wrist*2)*.25+V((0,-.106,0))
            pts=[wrist,a,scallop,b,ridge,ridge+V((0,.184,0))]
            fs=[]
            for m in range(4):
                n=(m+1)%4
                fs.extend([(m,n,4),(n,m,5)])
            if s<0:fs=[f[::-1] for f in fs]
            geom(j,'A' if k%2 else 'E',pts,fs)
            if k:
                pipe(j,'B',[wrist,a],[.071,.015],4)
                blade(j,'G',wrist.lerp(a,.34)+V((0,-.051,0)),a,.032,.024,4)

def torso(w,h,thick,plated=True):
    pipe('Body','B',[(0,0,1.03),(0,0,1.42),(0,0,h-.27),(0,0,h)],[w*.5,w*.58,w,w*.71],8)
    for s in sides:
        if plated:
            orb('Body','A',(w*.39*s,-w*.48,h-.37),(w*.6,w*.48,.39),6,1)
            blade('Body','C',(w*.15*s,-w*.89,h-.62),(w*.88*s,-w*.77,h-.13),.092,.062)
        j='Arm'+lr(s);x=s*(w+.2)
        pipe(j,'B',[(x*.8,0,h-.21),(x*1.22,0,h-.9),(x*1.19,-.22,h-1.5)],[thick*.79,thick*.58,thick*.63])
        orb(j,'A',(x,.01,h-.24),(thick*1.24,thick*1.21,thick*1.05),7,1)
        orb(j,'A',(x*1.24,-.13,h-1.2),(thick,thick,thick*1.36),7,1)
        pipe(j,'C',[(x*1.2,-.18,h-1.44),(x*1.2,-.2,h-1.54)],[thick*.96,thick*.84])
        for k in range(3):
            xx=x*1.19+(k-1)*thick*.48
            pipe(j,'B',[(xx,-.19,h-1.5),(xx,-.32,h-1.77),(xx,-.49,h-1.86)],[thick*.27,thick*.22,.015],4)
    if plated:core('Body',0,-w*.88,h-.45,w*.39)
def helmet(z,w=.51):
    orb('Head','A',(0,0,z),(w,w*.92,.55),8,1)
    orb('Head','K',(0,-w*.65,z-.02),(w*.86,.19,.36),7,1)
    eyes(z,-w*.65-.16,w*.86)
    for s in sides:
        blade('Head','A',(s*w*.96,-w*.46,z+.22),(s*w*.48,-w*.93,z-.53),.156,.13)
        blade('Head','C',(s*.02,-w*1.08,z+.06),(s*w*1.2,-w*.72,z+.44),.11,.09)
    blade('Head','A',(0,-w*.99,z+.38),(0,-w*1.22,z-.16),.135,.095)
def mane(j,z,r,c):
    for k in range(11):
        a=k*tau/11
        blade(j,c,(r*.66*sin(a),-r*.66*cos(a),z),(r*1.24*sin(a),-r*1.24*cos(a),z-.53-.19*sin(3*a)),r*.235,.17)

def sculpt(i):
    H='Head';B='Body'
    if i in (1,2,3,6,12,13,14,16,17,19,20,21,24,27,28,30,31,32):
        w,h,f={
        1:(.93,2.74,.44),2:(1,2.37,.49),3:(.45,2.2,.205),6:(.65,2.48,.259),
        12:(.74,2.88,.3),13:(.79,2.71,.34),14:(.68,2.57,.31),16:(1,2.49,.52),
        17:(1.08,2.31,.5),19:(.94,2.62,.43),20:(.59,2.51,.26),21:(.86,2.55,.36),
        24:(1.03,2.58,.46),27:(.58,2.55,.24),28:(.93,2.64,.43),30:(.72,2.72,.27),
        31:(.86,2.52,.41),32:(.54,2.48,.21)}[i]
        feet(w*.6,1.39,f*.92)
        torso(w,h,f,i not in (6,12,14,16,21))
        z=h+.29
        if i in (1,3,6,14,32):horns(z+.27,1.03 if i==1 else .89,1.12 if i in (1,14) else .77,True)
        if i==1:
            helmet(z,.594)
            flower(H,(.26,-.26,z+.54),.26)
            for s in sides:
                j='Arm'+lr(s);x=1.13*s
                for k in range(3):
                    blade(j,'C',(x,.05,h+.07),(x+s*(k-1)*.42,-.14,h+.42-.09*k),.124,.085)
                for xx,yy,zz,r in [(x,-.54,h-.24,.21),(x*1.24,-.58,h-1.2,.16)]:
                    pipe(j,'G',[(xx+s*a*r,yy,zz+b*r) for a,b in [(-1,.9),(1,.9),(1,-1),(-.65,-1),(-.65,.15),(.12,.15)]],[.037]*6,4)
                blade(j,'A',(x*1.18,-.27,h-1.41),(x*1.52,-.14,h-.49),.15,.12)
            core(H,0,-.54,z-.28,.19)
        elif i==2:
            orb(H,'B',(0,0,z-.2),(.55,.48,.4)); flower(H,(0,-.32,z+.12),.83)
            for s in sides:
                for k in range(3):blade('Arm'+lr(s),'M',(1.24*s,0,h-.02),((1.16+.23*k)*s,0,h+.4-k*.095),.155)
        elif i==3:
            orb(H,'A',(0,0,z),(.51,.45,.55),9);eyes(z,-.421,.39)
            for s in sides:blade(H,'A',(s*.33,0,z),(s*.92,.12,z+.42),.165)
            mane(B,1.49,.47,'M')
            flower(H,(-.34,-.32,z+.37),.23)
        elif i==6:
            pipe(B,'A',[(0,0,.76),(0,0,1.92),(0,0,2.39)],[.71,.6,.65],10)
            pipe(H,'A',[(0,0,2.26),(0,0,3.24),(0,0,3.4)],[.65,.64,.6],10)
            eyes(z,-.628,.52,-.06)
            pipe(H,'K',[(-.26,-.59,z-.38),(0,-.64,z-.24),(.26,-.59,z-.38)],[.04,.083,.04])
            for k in range(9):
                a=k*tau/9;blade(H,'B',(.58*sin(a),.58*cos(a),3.08),(.69*sin(a),.69*cos(a),3.56+.24*sin(k*4)),.17)
        elif i in (12,14):
            orb(H,'C',(0,0,z),(.52,.46,.54),8,1)
            pipe(H,'C',[(0,-.2,z),(0,-.55,z-.28),(0,-.73,z-.64)],[.36,.26,.15],7)
            for s in sides:
                orb(H,'K',(s*.275,-.363,z+.04),(.175,.119,.19),6)
                disc(H,'G',s*.275,-.49,z+.035,.065,.023,5)
                for k in range(4):
                    y=h-.34-.205*k
                    pipe(B,'C',[(s*w*.83,0,y+.09),(s*w*.63,-w*.74,y),(s*.07,-w*.95,y-.17)],[.08,.089,.044],5)
            if i==12:horns(z+.18,.87,.83)
            else:mane(B,h+.15,.89,'A')
        elif i in (13,30,32):
            helmet(z);crown(z+.29,.39,7)
            if i==32:mantle(h-.48,2.02,True)
            if i==13:
                for k in range(-3,4):blade(H,'W',(.119*k,-.38,z-.12),(.083*k,-.66,z-1.04+abs(k)*.15),.145)
            else:
                for s in sides:
                    for k in range(3):blade('Arm'+lr(s),'B',((w+.16)*s,0,h-.32),((w+.5+k*.22)*s,.03,h+.49-.23*k),.21)
            mane(B,1.57,.64,'B')
        elif i in (16,31):
            orb(H,'A',(0,0,z),(.63,.54,.68))
            orb(H,'B',(0,-.4,z-.08),(.46,.25,.44))
            eyes(z,-.64,.38)
            mane(B,h+.19,1.03,'A')
            for s in sides:
                blade(H,'W',(s*.28,-.59,z-.39),(s*.32,-.72,z-.097),.084)
            if i==31:horns(z+.21,.84,.84)
        elif i in (17,28):
            orb(H,'B',(0,-.16,z-.07),(.5,.54,.48),6,1);eyes(z,-.675)
            for s in sides:
                for k in range(3):
                    blade('Arm'+lr(s),'C' if i==17 else 'G',((w+.18)*s,-.11,h-.3),((w+.36+.18*k)*s,-.2,h+.61-k*.23),.194,.15)
                if i==28:disc(B,'G',s*.44,-.867,h-.24,.146,.051,5)
        elif i==27:
            helmet(z,.39);mantle(h-.39,2.35,True);horns(z+.31,.64,.71)
            blade(H,'G',(0,-.54,z+.096),(0,-.44,z+.62),.115)
        else:
            orb(H,'A',(0,0,z),(.51,.44,.48),8,1)
            if i==21:
                for s in sides:disc(H,'G',s*.194,-.435,z,.09)
                core(B,0,-.8,h-.47,.51)
                for k in range(12):
                    a=k*pi/6;blade(B,'C',(.4*sin(a),-.82,h-.47+.4*cos(a)),(.64*sin(a),-.82,h-.47+.64*cos(a)),.11,.088,4)
            else:
                for c,r,y in [('K',.162,-.386),('G',.074,-.476)]:
                    pipe(H,c,[(-.41,y+.13,z+.08),(0,y,z),(.41,y+.13,z+.08)],[r*.57,r,r*.57])
            if i==20:
                for s in sides:blade(H,'C',(s*.38,0,z),(s*.63,.29,z+.76),.104)
            else:
                for s in sides:
                    x=s*.7
                    pipe(B,'B',[(x,.4,h-.51),(x,.4,h+.51),(x,.5,h+.76)],[.17,.157,.145],8)
                    pipe(B,'C',[(x,.47,h+.68),(x,.52,h+.81)],[.169,.165],8)
                if i==19:core('Arm_L',-1.38,-.58,h-1.3,.32)
                if i==24:
                    for k in range(3):blade('Arm_R','C',(1.28,-.55,h-1.5+.18*k),(1.79,-.55,h-1.28+.18*k),.087)
    elif i in (4,29):
        h=1.6 if i==4 else 1.97
        orb(B,'C' if i==4 else 'B',(0,0,h-.52),(.61,.52,.87),10)
        orb(H,'C' if i==4 else 'B',(0,0,h),(.66,.57,.57),9)
        eyes(h,-.56,.48,.037)
        rings(H,'A',[((0,0,h+t),V((r,0,0)),V((0,r,0))) for t,r in [(.26,.68),(.34,1.29),(.51,1.32),(.88,1.07),(1.17,.63),(1.28,.23)]],14)
        for k in range(12):
            a=k*tau/12
            orb(H,'W' if i==4 else 'G',(1.146*sin(a),1.146*cos(a),h+.762),(.13,.128,.108),5,1)
        for k in range(9):
            a=k*tau/9
            if i==29:
                pipe('Tendril'+str(k+1)+lr(1 if sin(a)>0 else -1),'A' if k%2 else 'C',[(r*sin(a)+.1*sin(t*6),r*cos(a),h+t) for t,r in [(.31,.92),(-.42,1.02),(-.92,.77),(-1.38,1.02),(-1.88,.77)]],[.136,.111,.076,.06,.01])
            else:blade(B,'C',(.37*sin(a),.37*cos(a),1),(.52*sin(a),.52*cos(a),.31+.21*cos(3*a)),.187)
        if i==4:
            for s in sides:pipe('Arm'+lr(s),'C',[(s*.48,0,1.51),(s*.88,0,.86),(s*.8,-.1,.52)],[.157,.12,.065])
    elif i in (5,18,26):
        pipe(B,'A',[(0,.12,.33),(.36,0,.89),(.31,0,1.53),(0,0,2.18),(0,-.36,2.66)],[.41,.53,.5,.43,.41],10)
        pipe('Tail1','A',[(0,.12,.33),(-.81,.24,.31),(-1.25,.6,.45),(-1.04,.96,.86),(-.74,.91,1.08)],[.39,.31,.213,.118,.018],8)
        for k in range(6):orb(B,'C',(.36*sin(k*.71),-.39,.55+k*.304),(.32,.15,.209),6,1)
        orb(H,'A',(0,-.41,2.78),(.62,.69,.59),9);eyes(2.86,-1.036,.57)
        if i==26:
            orb(H,'B',(0,.18,3.19),(.64,1.29,.54),10)
            for s in sides:
                j='Arm'+lr(s)
                pipe(j,'B',[(s*.36,0,2.12),(s*1.13,0,1.89),(s*1.44,-.44,1.21)],[.339,.234,.139])
                for k in range(3):blade(j,'C',(1.43*s,-.44,1.32),((1.22+k*.19)*s,-.64,.74),.083)
                for k in range(3):blade(B,'B',(s*.28,0,2.12-k*.18),(s*.96,.33,2.77-k*.16),.18)
        else:
            mantle(1.92,2.43);horns(3.04,.89,.71)
            orb(H,'A',(0,-1.01,2.56),(.49,.54,.248),8,1)
            for s in sides:
                for k in range(3):blade(H,'W',(s*.36,-1.29+.18*k,2.53),(s*.33,-1.29+.18*k,2.19),.078)
                if i==18:
                    for k in range(4):blade('Wing'+lr(s),'C',((1+k*.28)*s,.51,2.11),((1.11+k*.28)*s,.55,1.19+k*.174),.135)

    elif i==7:
        orb(B,'A',(0,.2,.69),(.81,1.41,.663),10)
        orb(H,'A',(0,-.73,1.68),(.697,.646,.711),10)
        eyes(1.81,-1.319,.52)
        orb(H,'C',(0,-1.24,1.484),(.399,.311,.249));core(H,0,-1.322,2.13,.145)
        for s in sides:
            blade(H,'A',(s*.38,-.68,2.03),(s*.69,-.54,2.95),.25,.21)
            pipe(H,'B',[(s*.49,-.6,2.15),(s*.85,-.56,1.61),(s*.67,-.73,.82)],[.22,.352,.223])
            for k in range(4):disc(H,'C',s*(.78-.036*k),-.926,1.64-k*.173,.107,.032,5)
            orb('Leg_B'+lr(s),'A',(s*.61,.84,.55),(.45,.79,.54))
            orb('Leg_F'+lr(s),'A',(s*.559,-.99,.27),(.343,.972,.275))
        pipe('Tail1','A',[(0,1.23,.71),(1.09,1.49,.34),(1.39,.48,.32),(1.14,.07,.44)],[.19,.14,.107,.079])
    elif i==8:
        orb(B,'M',(0,0,1.55),(.78,.72,1.143),11)
        orb(H,'A',(0,0,2.22),(.739,.7,.813),10)
        eyes(2.29,-.67,.56,-.045)
        feet(.372,1.04,.247)
        for s in sides:
            j='Arm'+lr(s)
            pipe(j,'A',[(s*.5,0,1.71),(s*1.04,0,1.21),(s*1.21,0,1.37),(s*1.24,0,2.23)],[.322,.329,.35,.236],8)
            orb(j,'A',(s*1.24,0,2.21),(.236,.239,.244))
            for k in range(5):blade(j,'C',(s*1.45,0,1.37+k*.2),(s*1.67,-.084,1.54+k*.2),.056)
        for k in range(8):
            a=k*tau/8
            for z in (1.21,1.76,2.66):blade(B if z<2 else H,'C',(.6*sin(a),.6*cos(a),z),(.93*sin(a),.93*cos(a),z+.174),.073)
        flower(H,(-.23,-.15,2.95),.322)
    elif i==9:
        for k in range(4):orb(B,'A' if k%2 else 'B',(0,k*.39-.47,.653),(.66-k*.072,.487,.44),8,1)
        orb(H,'A',(0,-.78,.7),(.611,.507,.401));eyes(.72,-1.23,.49)
        for s in sides:
            for k in range(3):
                y=k*.53-.36
                pipe('Leg'+str(k)+lr(s),'A',[(s*.39,y,.71),(s*1.15,y,.89),(s*1.56,y-.19,.04)],[.175,.115,.024])
            j='PincerArm'+lr(s)
            pipe(j,'B',[(s*.37,-.46,.63),(s*1.18,-.78,.73),(s*1.16,-1.36,.68)],[.22,.18,.264])
            orb(j,'A',(s*1.18,-1.52,.68),(.51,.515,.372))
            for t in sides:pipe(j,'A',[(s*1.18+t*.27,-1.63,.68),(s*1.18+t*.319,-2.06,.68),(s*1.18+t*.03,-2.39,.68)],[.25,.136,.018])
        pts=[(0,1,.75),(0,1.52,1.41),(0,1.42,2.11),(0,.87,2.466),(0,.19,2.43),(0,-.219,1.98)]
        for k in range(5):
            j=['Tail1','Tail1','Tail2','Tail2','TailTip'][k]
            pipe(j,'A' if k!=4 else 'C',[pts[k],V(pts[k]).lerp(V(pts[k+1]),.45),pts[k+1]],[.174,.218,.151 if k<4 else .009],8)
    elif i==10:
        pipe(B,'A',[(0,0,.49),(0,0,1.55),(0,0,2.11)],[.49,.55,.793],9)
        mane(B,.97,.814,'A')
        orb(H,'B',(0,0,2.357),(.847,.664,.856),9)
        orb(H,'K',(0,-.368,2.32),(.583,.371,.65),9)
        eyes(2.38,-.731)
        pipe(H,'C',[(.71*cos(t*pi/8),-.57,2.21+.84*sin(t*pi/8)) for t in range(9)],[.103]*9)
        for s in sides:
            j='Arm'+lr(s)
            pipe(j,'A',[(s*.53,0,1.961),(s*.98,-.15,1.36),(s*1.053,-.346,.99)],[.286,.341,.354])
            for k in range(3):blade(j,'B',(s*(.875+.153*k),-.37,1.096),(s*(.864+.212*k),-.56,.432),.093)
    elif i in (11,15):
        if i==11:
            for k in range(4):
                r=1.65-k*.371;t=.65+k*.541
                rings(B if k<2 else H,'A' if k!=2 else 'C',[((0,0,t),V((r,0,0)),V((0,r,0))),((0,0,t+.517),V((r-.365,0,0)),V((0,r-.365,0)))],4,pi/4)
            core(B,0,-1,1.264,.339)
        else:
            rings(B,'A',[((0,0,z),V((r,0,0)),V((0,r,0))) for z,r in [(.09,.03),(1,.823),(2.15,.89),(2.57,.558)]],7)
            pipe(H,'C',[(0,0,2.56),(0,0,3.37)],[.565,.01],7)
            blade(B,'G',(0,-.85,.89),(0,-.86,2.37),.218,.084)
        for s in sides:
            for k in range(2):
                j='Satellite'+str(k)+lr(s);x=s*(1.51-.27*k);z=.841+1.014*k
                if i==11:orb(j,'A',(x,0,z),(.34,.34,.356),4,1)
                else:pipe(j,'C',[(x,0,z-.39),(x,0,z),(x,0,z+.51)],[.02,.222,.012])
    elif i==22:
        orb(B,'A',(0,0,.914),(1.12,1.36,.612),8,1)
        orb(H,'A',(0,-.15,1.63),(.79,.88,.469),8,1)
        eyes(1.631,-.966,.62,.024)
        for s in sides:
            x=s*.938
            orb(B,'K',(x,0,.416),(.394,1.49,.429),8,1)
            for k in range(4):pipe(B,'A',[(x,-.913+k*.61,.412),(s*1.323,-.913+k*.61,.412)],[.286,.286],9)
            for k in range(5):pipe(B,'B',[(x-.3,-1.233,.159*k+.1),(x+.3,-1.233,.159*k+.1)],[.074,.074],4)
        pipe(H,'B',[(0,-.39,1.93),(0,-1.93,2.114),(0,-2.11,2.137)],[.222,.156,.247],9)
        disc(H,'G',0,-2.14,2.14,.157)
    elif i==23:
        orb(B,'A',(0,0,1.42),(.879,.75,.71),10)
        orb(H,'B',(0,-.43,1.59),(.67,.41,.52),9);core(H,0,-.84,1.59,.455)
        for s in sides:
            x=s*1.469
            pipe(B,'B',[(.52*s,0,1.6),(x,0,1.794)],[.19,.124])
            orb(B,'A',(x,0,1.84),(.32,.35,.328))
            for t in sides:blade('Rotor'+lr(s),'G',(x,0,2.181),(x+t*.827,0,2.181),.048,.144)
            j='Arm'+lr(s)
            pipe(j,'A',[(s*.66,0,1.32),(s*1.01,0,.94),(s*1.12,-.391,.533)],[.17,.221,.142])
            for t in sides:blade(j,'B',(s*1.11,-.39,.59),(s*1.12+t*.192,-.549,.148),.112)
    elif i==25:
        orb(H,'A',(0,0,2.18),(.957,.766,.976),11);eyes(2.14,-.731,.724,.22)
        core(H,0,-.695,2.613,.181)
        orb(B,'B',(0,0,1.329),(.517,.487,.572))
        for s in sides:
            for k in range(5):
                x=s*(1.33+.574*sin(k*.96));z=.095+k*.711
                pipe('Tendril'+str(k+1)+lr(s),'A' if k%2 else 'B',[(s*.24,0,1.47),(s*.916,-.12,1.47+(k-2)*.259),(x,0,z),(x+s*.17,-.13,z+.341),(x-s*.068,-.16,z+.418)],[.231,.176,.112,.072,.009],7)
            for k in range(2):blade(H,'A',(s*(.124+.248*k),-.51,1.97),(s*(.169+.233*k),-.686,1.142+.28*k),.164)

def rgb(c):return tuple(int(c[n:n+2],16)/255 for n in (0,2,4))
def linear(c):return tuple(((x+.055)/1.055)**2.4 if x>.04045 else x/12.92 for x in rgb(c))+(1,)
def material(c):
    m=bpy.data.materials.new(name+'_'+c)
    m.diffuse_color=linear(pal[c])
    m.use_nodes=True
    bs=m.node_tree.nodes.get("Principled BSDF")
    bs.inputs['Base Color'].default_value=m.diffuse_color
    bs.inputs['Roughness'].default_value=.34 if 19<=i<=24 else .66
    bs.inputs['Metallic'].default_value=.62 if 19<=i<=24 else .12
    if c=='G':
        bs.inputs['Emission Color'].default_value=m.diffuse_color
        bs.inputs['Emission Strength'].default_value=3
    return m
exec(Path(__file__).with_name("root_sculpt.py").read_text(encoding="utf-8-sig"))
exec(Path(__file__).with_name("species_sculpt.py").read_text(encoding="utf-8-sig"))
expansion='expansion' in sys.argv
if expansion:exec(Path(__file__).with_name('expansion_monsters.py').read_text())
stats={}
for sid,number,a,b,c,g,name in specs:
    i=int(number);groups={}
    pal=dict(A=a,B=b,C=c,G=g,K='100E24',W='FFF5D8',M='55953C',P='D03577')
    if expansion:
        approx={}
        pal.update(P='CD4237' if i>=19 else 'FF889C',M='306A54')
        sculpt_new(i)
    else:
        if i==1:sentinel()
        else:sculpt(i)
        finish_species(i)
        spans={1:(2.56,2.64),2:(2.12,2.42),3:(1.87,1.96),6:(2.14,2.11),
               7:(1.53,2.27),10:(1.72,2.13),12:(2.42,2.53),13:(2.27,2.48),
               14:(2.17,2.35),20:(2.18,2.26),24:(2.13,2.71),26:(1.97,2.56),
               30:(2.32,2.83),31:(2.08,2.36)}
        if i in spans:mantle(*spans[i])
        for side in sides:
            j='Leg'+lr(side)
            if j not in groups or i==1:continue
            foot=[v for v in groups[j][0] if v.z<.27]
            if not foot:continue
            x=sum(v.x for v in foot)/len(foot)
            y=min(v.y for v in foot)
            r=min(.17,(max(v.x for v in foot)-min(v.x for v in foot))*.15)
            for n in (-1,0,1):
                pipe(j,'C' if n else 'W',[(x+n*r*1.61,y+.127,.155),(x+n*r*1.71,y-.035,.123),(x+n*r*1.84,y-r*1.7,.022)],[r*.72,r*.77,.011],4)
        proportions(i)
        # Profile swept cheek fins and dorsal crests to each sculpt's actual bounds.
        head=groups['Head'][0]
        lo=V([min(p[k] for p in head) for k in range(3)])
        hi=V([max(p[k] for p in head) for k in range(3)])
        mid=(hi+lo)*.5
        r=min(.68,(hi.x-lo.x)*.46,(hi.z-lo.z)*.68)
        family=(i-1)//6
        rank=(i-1)%6
        if i in (23,24,29,30):
            pal['G']='FF1431' if rank==4 else '902EFF'
        import colorsys
        for key in ('A','B','C','G'):
            hue,sat,value=colorsys.rgb_to_hsv(*rgb(pal[key]))
            v=min(1,value*dict(A=1.25,B=.76,C=1.1,G=1.25)[key])
            pal[key]=''.join('%02X'%round(t*255) for t in colorsys.hsv_to_rgb(hue,min(1,sat*1.36),v))
        pal['E']=('18D98B','F84519','247AFF','EA1B40','A32EFF','40BFFF')[family]
        for s in sides:
            for n in range(1+rank%3):
                a=mid+V((s*.61,-.23,.15-.35*n))*r
                b=a+V((s*(.68+.13*rank-.09*n),.48+.17*n,(.83,.08,1.24,.36,-.58,1)[family]-.26*n))*r
                crest(a,b,r,family,rank,n)
            if family==3:
                for k in range(2+rank%2):
                    x=mid+V((s*(.63+.18*k),.22,.1))*r
                    pipe('Head','K',[x,x+V((0,.25,.82+.24*k))*r],[.14*r,.11*r])
                    orb('Head','G',x+V((0,.25,.82+.24*k))*r,V((.11,.11,.11))*r)
        if family in (0,2,4,5):
            for k in range(-1,2):
                a=mid+V((.33*k,.24,.48))*r
                b=a+V((.34*k,.59+.08*rank,(1.28-.35*abs(k))*(.56+.09*rank)))*r
                blade('Head','C' if family!=4 else 'K',a,b,.184*r)
                blade('Head','G',a+V((0,-.1*r,0)),b,.082*r)
    assert all(k[6:] in groups for k in groups if k.startswith('Light_'))
    assert 'Head' in groups and 'Body' in groups
    allv=[p for vs,fs in groups.values() for p in vs]
    low=min(v.z for v in allv); height=max(v.z for v in allv)-low
    unit=min(3.38/height,4.35/(max(v.x for v in allv)-min(v.x for v in allv)))
    if expansion: collect_boxes()
    objs=[];mats={k:material(k) for k in pal}
    col=bpy.data.collections.new(f'{i:02} {name}');bpy.context.scene.collection.children.link(col)
    bpy.ops.object.select_all(action='DESELECT')
    payload=[]
    for j,(vs,fs) in groups.items():
        coords=[(v-V((0,0,low)))*unit for v in vs]
        me=bpy.data.meshes.new(j);me.from_pydata([v/3.57 for v in coords],[],[f[1:] for f in fs])
        assert not me.validate(),(name,j)
        keys=list(dict.fromkeys(f[0] for f in fs))
        for k in keys:me.materials.append(mats[k])
        for face,f in zip(me.polygons,fs):face.material_index=keys.index(f[0])
        me.update()
        obj=bpy.data.objects.new(j,me);col.objects.link(obj);obj.select_set(True);objs.append(obj)
        obj['RigName']=j
        # Simplify only the in-game copy. Preserve the separate rig and light groups.
        import bmesh
        bm=bmesh.new()
        mod=obj.modifiers.new("Runtime","DECIMATE")
        mod.ratio=.62 if j.startswith(("Head","Light_","Wing")) else (.39 if i!=1 else .29)
        if expansion:
            mod.ratio=.45 if j.startswith(("Head","Wing")) else .22
        mod.use_collapse_triangulate=True
        bpy.context.view_layer.update()
        evaluated=obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        bm.from_mesh(evaluated.data)
        obj.modifiers.remove(mod)
        bm.verts.index_update()
        coords=[v.co*3.57 for v in bm.verts]
        fs=[(keys[f.material_index],*(v.index for v in f.verts)) for f in bm.faces]
        assert fs and all(len(f)==4 for f in fs)
        bm.free()
        vertices=','.join(str(round(x*10000)) for v in coords for x in (v.x,v.z,v.y))
        faces=','.join(str(x) for k,a1,b1,c1 in fs for x in (int(pal[k],16),a1+1,c1+1,b1+1))
        payload.append('{"'+j+'",{'+vertices+'},{'+faces+'}}')
    stats[name]=sum(len(f) for v,f in groups.values())
    if expansion:
        transforms[sid]=(unit,low)
    assert stats[name]<=8000,(name,stats[name])
    (data/(sid+'.luau')).write_text('--!strict\n-- Generated by gen_monster_collection.py\n-- stylua: ignore\nreturn {\n'+',\n'.join(payload)+'\n}\n')
    bpy.context.view_layer.objects.active=objs[0]
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    bpy.ops.export_scene.fbx(filepath=str(out/(name.replace(' ','_')+'.fbx')),use_selection=True,axis_forward='-Z',axis_up='Y',apply_unit_scale=True,add_leaf_bones=False,bake_anim=False,object_types={'MESH'},use_custom_props=True)
    for o in objs:o.location=(((i-1)%6)*2,-((i-1)//6)*2,0)
(out/'triangles.json').write_text(json.dumps(stats,indent=2))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'SlashForMonster.blend'),compress=True)



if expansion:
    save_boxes()
    (out/'runtime_scale.json').write_text(json.dumps(transforms))
