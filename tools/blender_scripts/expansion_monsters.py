"""Expansion monster sculpts. Loaded by gen_monster_collection.py -- expansion.
X horizontal, Y depth, Z elevation. No external models or textures.
"""
out=root/'assets/models/expansion/monsters'
out.mkdir(exist_ok=True,parents=True)
names=re.findall(r'Name = "([^"]+)", Rarity = "',(root/'src/replicated/Config/Rarities.luau').read_text())
assert len(names)==30
pigments=[
'EFDFC0 776572 F08291 49FFFF','DDD1AF 173642 5E975E 43EFFF','364E75 774B92 E9DAAF 2AEFFF','F6DCBF 365369 FF8590 4FFFFF','214576 142544 E5B768 56FFFF','32355C 181830 EC8399 45FFFF',
'494453 251F2D A65039 FF6B13','595569 272432 C48550 FF9217','38333F 221D2D A97753 FF580B','524E5A 211E26 B67B43 FF730D','59454A 272431 CE8E46 FF7003','362F3D 1D1827 C5854A FF5802',
'674232 281D30 75499B 45FFCC','765032 392334 5EC685 FFBB32','558646 2B4F39 AB61B9 4AFFBB','755191 30273F AD8CCC 57FFD2','533A5E 281F37 CE9F53 FFC239','805032 3F2B36 9360AB 62FFDE',
'F8EACC 903731 E24E3C FF3316','AA3035 241F2E EBAE56 FF4A13','CD9165 593F34 F5E1BC F9B640','B8342A 382634 E6A950 FFD135','F7EAC8 322533 ECB549 FFEB57','403B4A 201E30 E4AF57 FFF380',
'373652 151525 EDBC59 FFC533','393453 231B38 E6AC4A FFDE74','322C49 191936 E4AB52 FFE364','39294F 1E182F EEB652 FFD467','343249 18152A F3C056 FFF082','322B49 130F23 FFC35A FFDB49']
specs=[(name.lower().replace(' ','_'),str(k+1),*pigments[k].split(),name) for k,name in enumerate(names)]
B,H='Body','Head'
fallback={}
transforms={}
base_geom=geom
def geom(j,c,points,faces):
    base_geom(j,c,points,faces)
    lo=V(tuple(map(min,zip(*points))))
    hi=V(tuple(map(max,zip(*points))))
    approx.setdefault(j,[]).append((c,(hi+lo)/2,hi-lo))
def halo(j,z,r,c='C',y=.42,tilt=1):
    for s in sides:
        pipe(j,c,[(s*r*sin(a*.24+.11),y+r*sin(a*.24)*(.38 if tilt<1 else 0),z+r*tilt*cos(a*.24+.11)) for a in range(13)],[.078*r]*13,5)
def shoot(j,x,y,z,s,c,h):
    pipe(j,c,[(x,y,z),(x+s*.23,y,z+.27*h),(x+s*.4,y,z+.6*h),(x+s*.32,y,z+h)],[.15,.127,.085,.008],6)
def branch(j,x,z,s,c,y=0):
    shoot(j,x,y,z,s,c,.86)
    for t in sides:
        blade(j,c,(x+s*.3,y,z+.34),(x+s*.32+t*.31,y,z+.8),.08,.08)
def cap(j,x,y,z,r,c):
    pipe(j,'W',[(x,y,z-r*.65),(x,y,z)],[r*.2,r*.13])
    pipe(j,c,[(x,y,z-.08*r),(x,y,z),(x,y,z+.28*r),(x,y,z+.43*r)],[.87*r,r,.7*r,.26*r],10)
    for s in sides:orb(j,'W',(x+s*.32*r,y-.59*r,z+.27*r),(.13*r,.13*r,.055*r),5)
def teeth(j,z,y,r):
    disc(j,'K',0,y,z,r,.1,14)
    for q in range(14):
        a=q*tau/14
        blade(j,'W',(r*cos(a),y-.04,z+r*sin(a)),(.61*r*cos(a),y-.18,z+.6*r*sin(a)),r*.155,.075,4)
def weapon(j,p,k,s):
    x,y,z=p;y-=.08
    if k in ('sword','sabre'):
        r=1 if k=='sword' else -1
        blade(j,'C',p,(x+s*1.04,y,z+r*1.6),.2,.075)
        blade(j,'G' if i in (12,23) else 'W',(x,y-.07,z),(x+s*1.02,y-.07,z+r*1.55),.068)
        pipe(j,'C',[(x-.28,y,z+r*s*.16),(x+.28,y,z-r*s*.16)],[.07,.07])
        return
    tip=3.92 if k=='fork' else .58
    pipe(j,'C' if k=='fork' else 'B',[(x,y,.11),(x,y,tip if k=='fork' else z+.35)],[.067,.09])
    if k=='fork':
        for a in (-1,0,1):
            pipe(j,'C',[(x,y,3.2),(x+.35*a,y,3.46),(x+.35*a,y,3.9)],[.095,.085,.06])
            blade(j,'C',(x+.35*a,y,3.76),(x+.35*a,y,4.4-.25*abs(a)),.14,.086)
    if k=='hammer':
        pipe(j,'A',[(x+.48*a,y,.52) for a in (-1,-.8,.8,1)],[.32,.43,.43,.32],5)
        disc(j,'C',x,y-.34,.52,.15)
    if k=='club':
        pipe(j,'B',[(x,y,z),(x+s*.73,y,.29)],[.085,.24],8)
        for a in range(4):orb(j,'C',(x+s*(.38+.1*a),y-.18,.78-a*.135),(.09,.1,.095),5)
    if k in ('scythe','axe'):
        for a in (sides if k=='axe' else [s]):
            pipe(j,'C',[(x,y,.6),(x+.34*a,y,.69),(x+.59*a,y,.44),(x+.63*a,y,.05)],[.16,.19,.15,.01])
def sculpt_new(i):
    bulk=i in (1,4,6,7,8,10,11,12,16,18,22,23,28,30)
    w=1.03 if bulk else .72
    if i in (13,14,17,21,25):w=.57
    d=w*.57
    z=2.32 if bulk else 2.67
    t=z+.78
    if i in (3,27):
        orb(B,'A',(0,0,2),(1.18,1,1.18),12)
        disc(H,'C',0,-.87,2,.76,.15)
        core(H,0,-1,2,.73)
        disc(H,'G',0,-1.28,2,.47,.08)
        disc(H,'K',0,-1.4,2,.22,.05)
        for q in range(8 if i==3 else 4):
            a=tau*q/(8 if i==3 else 4)
            pipe(B,'B',[(.76*cos(a),.64*sin(a),1.68),(1.4*cos(a),1.2*sin(a),.73),(1.68*cos(a),1.5*sin(a),.52),(1.84*cos(a),1.6*sin(a),.9 if i==3 else .12)],[.17,.14,.088,.01])
        for q in range(8):
            a=tau*q/8
            blade(B,'P' if i==3 else 'C',(.98*cos(a),0,2+.98*sin(a)),(1.62*cos(a),0,2+1.62*sin(a)),.177,.16)
        if i==27:
            for r in (-.49,.49):halo(B,2,1.46,y=0,tilt=r)
            halo(B,3.45,.6,y=0,tilt=.24)
        else:
            disc(H,'W',0,-.77,2.84,.22)
            for s in sides:pipe(B,'W',[(s*.7,0,2.8),(s*.95,0,3.47)],[.18,.13])
        return
    if i in (6,15,18):
        for s in sides:
            for a in sides:
                j='Leg'+lr(s) if a<0 else 'Rear'+lr(s)
                pipe(j,'B' if i!=18 else 'A',[(0,0,1.54),(s*.9,a*.43,1.13),(s*1.17,a*.62,.35),(s*1.54,a*.76,.09)],[.39,.28,.15,.025])
    else:
        feet(.66 if bulk else .46,1.68,.34 if bulk else .236)
    orb(B,'B',(0,0,1.74),(w*.78,d*.86,.64),8)
    orb(B,'A',(0,0,z),(w,d,.83),8,1)
    for q in range(3):
        orb(B,'C' if q==0 and i>18 else 'A',(0,-.05,z-.84+.21*q),(w*(.72+.07*q),d*.98,.18),7,1)
    if i!=6:core(B,0,-d,z,.36 if bulk else .24)
    if i in (1,6,8):t=z+.12
    f=-.62 if i in (1,6,8) else -.12
    orb(H,'A' if i not in (13,17,19,21,24,29,30) else ('K' if i in (13,30) else 'W'),(0,f,t),(.48,.45,.56),8,1)
    if i==1:core(H,0,-1.06,t,.36)
    elif i==30:
        halo(H,t,.83)
        halo(H,t,.55,'G',f,.21)
        disc(B,'K',0,-d-.25,z,.21)
    elif i==15:
        teeth(H,t,-.68,.38)
        for a in range(6):
            x=sin(a*pi/3);v=cos(a*pi/3)
            blade(H,'C',(0,-.4,t),(1.1*x,-.38,t+1.1*v),.29,.16)
            disc(H,'G',x*.56,-.59,t+v*.56,.08)
    elif i==6:teeth(H,t,-1.08,.56)
    elif i in (24,29):blade(H,'G',(0,-.54,t-.15),(0,-.56,t+.29),.095)
    else:
        for s in sides:
            blade(H,'G',(s*.07,f-.48,t),(s*.39,f-.45,t+.139),.093,.05)
            blade(H,'B' if i<19 else 'C',(s*.035,f-.47,t+.065),(s*.5,f-.38,t+.32),.105,.069)
        if i in (7,13,14,19,22):teeth(H,t-.215,f-.43,.193)
        if i in (5,9,10,11,20,23,26,28):
            blade(H,'C',(0,f-.51,t-.35),(0,f-.49,t+.59),.09,.065)
            for s in sides:blade(H,'B',(s*.31,f-.331,t+.01),(s*.275,f-.441,t-.5),.151,.09)
    if i in (13,17):cap(H,0,0,t+.34,1.02,'C' if i==13 else 'A')
    if i==30:
        halo(H,t,.54,'G',-.18)
        disc(H,'K',0,-.26,t,.49,.19)
    if i==11:
        for s in sides:
            pipe(B,'A',[(s*.69,-.34,z+.38),(0,-.73,z),(s*-.64,-.45,z-.39)],[.071,.091,.066])
    if i in (13,18,16,22,12,14):
        disc(H,'G',0,-.52,t+.226,.078)
    if i in (16,18):
        cap(B,.16,.31,t+.67,.71,'C')
        if i==18:
            for s in sides:branch(H,s*.63,t+.58,s,'A')
    if i in (17,20,23,24,26,28,29,30):
        blade(B,'P' if i in (20,23,24) else 'A',(0,-.39,z-.57),(0,-.44,.42),.334,.095)
        disc(B,'C',0,-.51,z-.79,.197,.06,4)
        disc(B,'A',0,-.57,z-.79,.129,.06,4)
    if i in (9,11,20,23,26,28):
        pipe(H,'B',[(0,0,t+.13),(0,0,t+.3),(0,0,t+.52)],[.56,.49,.25],10)
    if i in (17,21):
        blade(H,'C',(0,-.55,t+.23),(0,-.61,t-.47),.091)
    if i==22:
        orb(H,'B',(0,.19,t+.2),(.61,.51,.58))
    if i==8:
        for q in range(7):
            disc(B,'C',(q-3)*.197,-.64,z+.47,.047,.053,5)
    if i==12:
        halo(B,t+.12,.91)
        teeth(B,z-.43,-.66,.28)
        disc(B,'G',0,-.76,z-.43,.13)
    if i in (18,25,29):halo(B,t,.85 if i!=18 else 1.58)
    if i==8:teeth(B,z-.47,-.91,.48)
    for s in sides:
        j='Arm'+lr(s)
        x=w*s
        if i in (2,4,5,6,7,9,10,11,12,16,17,18,19,20,22,23,24,26,28,29,30):
            for q in range(2):
                a=(s*.093,-d-.061,z-.45+.22*q)
                b=(s*w*.86,-d*.794,z-.148+.26*q)
                blade(B,'C' if i in (5,11,17,18,19,23,24,29,30) else 'B',a,b,.112,.083)
        if i in (10,11,12,17,20,22,23,26,28,29,30):
            for q in range(2):
                orb(j,'A' if i!=23 else 'P',(x*1.092,0,z-.09*q),(.49 if bulk else .35,.44,.14),6,1)
                disc(j,'C',x*1.092,-.445,z-.095*q,.047,.03,5)
        if i in (5,12,21,30):
            for q in (-1,0,1):
                blade(j,'C' if i!=21 else 'A',(s*(w+1.02),-.48,z-.39),(s*(w+1.05+q*.19),-.52,z-.91),.067,.064)
        if i in (14,18):
            branch(j,x,z+.21,s,'A')
            branch(B,x*.57,z+.73,s,'A',.46)
        if i==13:
            blade(j,'C',(x,0,z+.29),(x+s*.43,0,z+.75),.15)
        if i in (16,18):
            cap(j,x*1.38,-.187,z+.32,.27,'G')
            for a in (0,1):
                disc(j,'G',x*1.39,-.337,1.43+.19*a,.094)
        if i in (7,22,23):
            blade(H,'W',(s*.18,-.58,t-.38),(s*.37,-.63,t-.05),.086)
        if i==28:
            blade(j,'C',(x,0,z+.31),(x+s*.65,-.147,z+.71),.19)
        if i in (1,4,5):
            for a in (-1,0,1):
                blade(j,'W' if i!=1 else 'A',(x,-.38,z+.04),(x+s*.21+a*.26,-.45,z+.69),.147,.09)
        if i in (9,17,20,23,26,28,29,30):
            blade('Leg'+lr(s),'C',(s*(.66 if bulk else .46),-.281,.36),(s*(.66 if bulk else .46),-.319,1.12),.095,.044)
        if i==25:
            blade(j,'A',(x,0,z),(x+s*.55,0,z+.73),.23)
        hand=V((x*1.47,-.36,1.23 if i!=1 else .32))
        pipe(j,'B',[(x*.75,0,z+.24),(x*1.35,.04,z-.34),hand],[.31,.19,.22] if not bulk else [.44,.36,.32])
        orb(j,'A',(x,0,z+.25),(.53,.54,.43) if bulk else (.34,.39,.29),7,1)
        if i in (4,5,8,9,10,11,12,17,20,22,23,24,26,28,29,30):
            orb(j,'C' if i!=4 else 'W',(x,0,z+.12),(.56,.56,.105) if bulk else (.38,.4,.082),7,1)
            disc(j,'C',x,-(.51 if bulk else .37),z+.26,.106,.066,5)
        orb(j,'A',hand+V((0,.055,.26)),(.365,.345,.44) if bulk else (.216,.24,.3),6,1)
        orb(j,'B',hand,(.296,.28,.28) if bulk else (.17,.18,.18))
        for a in (-1,0,1):
            u=hand+V((.14*a,-.1,0))
            pipe(j,'A',[u,u+V((.056*a,-.101,-.221)),u+V((.11*a,-.3,-.28))],[.098,.08,.012],5)
        if i in (1,2,4,5,6):branch(j,x,z+.39,s,'P')
        if i==2:
            pipe(j,'M',[(x,0,z+.51),(x*.68,-.43,z+.37),(x*.92,-.4,z-.12),(x*1.22,-.31,z-.67)],[.11,.089,.057,.01])
        if i==4:
            if s==1:blade(j,'W',hand,(1.44,-.7,.1),.365,.26)
            else:
                orb(j,'P',hand,(.47,.4,.42))
                for a in range(4):blade(j,'P',hand,hand+V((-.65,-.19,.32-a*.21)),.141,.14)
        if i in (5,14,18):
            branch(H,.28*s,t+.2,s,'P' if i==5 else 'A')
        if i in (5,12,21,23,30):
            u=V((s*(w+1.02),-.48,z-.39))
            pipe(j,'A',[(x,0,z),(x*1.58,0,z-.59),u],[.23,.19,.16])
            orb(j,'B',u,(.18,.18,.18))
            if i==5 and s<0:weapon(j,u,'fork',s)
            elif i in (12,23,30):weapon(j,u,'sword',s)
        if i==6:
            for h in range(3):disc(H,'G',s*(.54-h*.05),-.87,t+.37-h*.26,.095)
            pipe(B,'A',[(x,0,z),(x*1.87,0,z-.13),(x*2.2,0,z+.24)],[.107,.08,.01])
            pipe(B,'W',[(s*.36,0,t+.45),(s*.36,0,t+1.16),(0,0,t+1.16)],[.088,.092,.091])
        if i in (7,9,11,12,19,20,22,23,24,28):
            shoot(H,.23*s,0,t+.29,s,'C' if i not in (7,9,12) else 'B',.69)
        if i in (7,10,12,16,25,30):
            for a in range(3):
                blade(j,'A' if a!=1 else 'C',(x,0,z+.2),(x+s*(.24+a*.23),0,z+1.13-a*.24),.19,.17)
        if i in (7,9,12,25):
            for a in range(3):
                blade(B,'G',(0,-d-.036,z-.085*a),(s*w*.74,-d*.78,z+.26-.18*a),.052)
        if i in (8,10):
            pipe(B,'A',[(x*.48,.32,z+.29),(x*.68,.44,z+1.05),(x*.71,.45,z+1.16)],[.22,.144,.18],8)
        if i==9 and s>0:
            for a in range(5):disc(j,'C',1.2,-.44,1.45-a*.14,.104,.041,7)
        if s<0 and i in (9,10,11,17,20,22,26,28):
            weapon(j,hand,{9:'axe',10:'hammer',11:'hammer',17:'scythe',20:'sabre',22:'club',26:'sabre',28:'axe'}[i],s)
        if i==11 and s>0:
            pipe(j,'C',[(x*1.51,-.43,.59),(x*1.51,-.43,.74),(x*1.51,-.43,1.12),(x*1.51,-.43,1.57)],[.63,.53,.4,.36],10)
            orb(j,'C',(x*1.51,-.43,.53),(.14,.14,.18))
            blade(j,'G',(x*1.51,-.91,.65),(x*1.42,-.81,1.44),.062)
        if i==16 and s>0:blade(j,'W',hand,(x*2,-.42,.29),.217,.2)
        if i in (14,16,18):
            cap(j,x,0,z+.61,.37 if i!=18 else .755,'G' if i==14 else 'C')
            if i==16:cap(B,s*.55,0,t+.43,.48,'A')
        if i in (19,21,24,29):
            wing='Wing'+lr(s)
            for k in range(3 if i in (24,29) else 1):
                a=V((s*.29,.42,z+.27))
                b=V((s*(2.19 if i!=21 else 1.52),.46,z+1.57-k*1.24))
                if i==21:b.z=z+.44
                u=V((s*1.27,.46,b.z-.72))
                v=V((s*1.24,.46,b.z+.37)) if i!=21 else V((0,.46,t+1.22))
                if i==21:a.z=z-1.03;a.x=0
                c='P' if i==24 else 'A'
                geom(wing,c,[a,u,b,v,(a+b+u+v)/4-V((0,.15,0))],[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(3,2,1),(3,1,0)])
                pipe(wing,'C',[a,v,b],[.075,.065,.012],5)
                pipe(wing,'C',[a,b],[.057,.017],5)
                if i==29:
                    for n in range(4):blade(wing,'A',a,b-V((n*.121*s,.04,.198*n)),.16)
                if i==24:
                    blade(wing,'C',a,u,.062)
                    disc(wing,'C',1.36*s,.22,b.z-.187,.103,.026,4)
                if i==21:pipe(wing,'G',[b,hand],[.018,.018],4)
        if i==23:
            weapon(j,hand,'sabre',s)
            pipe(B,'C',[(s*.57,.49,z),(s*1.03,.49,t+1.06)],[.05,.05])
            blade(B,'P',(s*.74,.49,z+.26),(s*1.03,.49,t+1.16),.345,.06)
        if i==26 and s>0:
            disc(j,'C',hand.x,-.65,1.36,.62,.13)
            disc(j,'A',hand.x,-.76,1.36,.52,.1)
            disc(j,'C',hand.x,-.87,1.36,.29,.09)
        if i==29:weapon(j,hand,'sword',s)

def collect_boxes():
    # Conservative block proxy for Studio/device mesh budget exhaustion.
    rows=[]
    pivot={}
    for j in [B,H]+[j for j in approx if j not in (B,H)]:
        for n,(c,p,size) in enumerate(approx[j]):
            if n and min(size)<.09 and c!='G':continue
            if n and len(rows)>75:continue
            if not n:pivot[j]=p
            q=p-(pivot[j] if n else pivot[B])
            coord=lambda v:','.join('%.4f'%(u*unit) for u in (v.x,v.z,v.y))
            rows.append('{"%s","%s","%s",%s,%s}'%(j if not n else 'Plate'+str(len(rows)),j if n else B,c,coord(q),coord(size)))
    fallback[sid]='{palette={'+','.join(k+'="'+v+'"' for k,v in pal.items())+'},boxes={'+','.join(rows)+'}}'
def save_boxes():
    (vox/'ExpansionBoxes.luau').write_text('--!strict\n-- stylua: ignore\nreturn {\n'+',\n'.join(k+'='+v for k,v in fallback.items())+'\n}\n')
