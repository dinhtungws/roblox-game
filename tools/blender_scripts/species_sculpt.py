"""Species-specific anatomy. Inputs use the unscaled local space from gen_monster_collection."""
def finish_species(i):
    H,B='Head','Body'
    pal.update(L='ACDC68',D='323143',I='D8FBFF',O='E4B359',F='FFF3AC',X='9B66E6')
    def thorn(j,c,p,q,r):
        blade(j,c,p,q,r,r*.68,5)
    def arc(j,c,origin,rx,rz,start,sweep,r,n=9):
        x,y,z=origin
        pipe(j,c,[(x+rx*cos(start+sweep*k/n),y,z+rz*sin(start+sweep*k/n)) for k in range(n+1)],[r]*(n+1),5)
    def shaft(j,c,a,b,r):pipe(j,c,[a,b],[r,r],6)
    def tuft(j,c,x,y,z,s,r):
        for k in range(5):
            t=(k-2)*.39
            thorn(j,c,(x,y,z),(x+s*r*sin(t),y-.09*cos(3*t),z+r*cos(t)),r*.163)
    def armour(j,x,y,z,r,s,c='A',edge='C'):
        shield(j,c,edge,x,y,z,[(r*u,r*v) for u,v in [(-.86,.43),(-.15,.92),(.92,.52),(.72,-.43),(.03,-1.19),(-.79,-.41)]],s,r*.32)
    def digit(j,x,y,z,s):
        for k in range(-1,2):
            xx=x+.135*k
            pipe(j,'C',[(xx,y,z),(xx+.045*k,y-.179,z-.207),(xx-.083*s,y-.281,z-.372)],[.073,.052,.005],5)
    # Shape the thorax, stance and reach independently of pigment and ornaments.
    if i in (2,3,6,8,12,13,14,16,17,19,20,21,24,27,28,30,31,32):
        width,reach,lean,stance={
            2:(1.12,1.10,.06,1.28),3:(.88,.87,.03,.82),6:(.91,1.27,.17,1.25),8:(1.07,.95,0,1),
            12:(.96,1.27,.13,.87),13:(1.06,.97,0,1.08),14:(.88,1.39,.43,1.19),16:(1.18,1.21,.41,1.14),
            17:(1.31,1.18,.15,1.34),19:(1.09,1.02,.03,1.39),20:(.87,1.01,.07,1.05),
            21:(1,.94,0,.85),24:(1.19,1.11,.16,1.23),27:(.95,.98,.06,.91),28:(1.19,1.05,.21,1.12),
            30:(1,.95,.04,.88),31:(1,1.17,.12,1.44),32:(.94,.99,.01,.76)}[i]
        for j,(vs,_) in groups.items():
            part=j.removeprefix('Light_')
            for p in vs:
                if part.startswith('Leg'):
                    p.x*=1+(stance-1)*max(0,1-p.z/1.42)
                else:
                    p.x*=width
                    p.y-=lean*max(0,p.z-1.71)
                    if part.startswith('Arm'):
                        p.z-=max(0,2.01-p.z)*(reach-1)
    for s in sides:
        j='Arm'+lr(s)
        if i==1:
            for k in range(4):
                x=s*(1.16+k*.12)
                thorn(j,'M' if k%2 else 'C',(x,-.297,3.78),(x+s*.23,-.428,4.11+.077*sin(k*4)),.116)
            pipe(H,'M',[(s*.65,-.224,4.79),(s*.806,-.172,4.986),(s*.924,-.101,5.019),(s*.962,.048,5.192)],[.045,.042,.031,.009],5)
            for k in range(3):
                thorn('Leg'+lr(s),'M',(.68*s,-.192,.855),((.64+.12*k)*s,-.366,1.12+.072*k),.09)
        elif i==2:
            # Layered lotus shoulders, projecting geodes and climbing roots.
            x=1.35*s
            for k in range(5):
                t=(k-2)*.55
                thorn(j,'M' if k%2 else 'L',(x,-.125,2.36),(x+s*.73*sin(t),-.36,2.44+.59*cos(t)),.186)
            armour(j,1.67*s,-.55,1.19,.425,s,'A','M')
            pipe(j,'L',[(1.68*s,-.716,.962),(1.57*s,-.726,1.145),(1.76*s,-.703,1.356)],[.026,.047,.016])
        elif i==3:
            thorn(H,'L',(.36*s,-.11,2.49),(1.14*s,.19,2.82),.149)
            for k in range(3):
                thorn(B,'M' if k%2 else 'L',(s*.29,.14,1.65),((.53+.11*k)*s,.26,.63+.18*k),.168)
            if s==1:
                pipe(j,'B',[(.71,-.21,.02),(.734,-.262,1.102),(.99,-.15,2.39),(.877,-.08,2.78)],[.049,.071,.065,.022])
                flower(j,(.925,-.181,2.654),.324)
        elif i==4:
            for k in range(6):
                t=s*(k+.5)*pi/6
                thorn(H,'F',(.48*sin(t),-.48*cos(t),1.91),(1.26*sin(t),-1.26*cos(t),1.925),.098)
            for k in range(3):
                orb(H,'F',(.19*s+k*.206*s,-.55+.087*k,1.4+.047*k),(.04,.035,.04),4,1)
            thorn(B,'L',(.21*s,0,.67),(.933*s,-.09,.322),.184)
        elif i in (5,18):
            if i==5:
                for k in range(6):
                    thorn('Wing'+lr(s),'L' if k%2 else 'M',(s*(.81+.23*k),.46,2.36+.1*k),(s*(1.05+.28*k),.286,1.202+.131*k),.174)
                for k in range(3):thorn(H,'C',(s*.398,-.234,2.75-k*.123),(s*(.99-.07*k),.079,3.047-k*.219),.131)
            else:
                pipe(H,'I',[(s*.428,-.968,2.57),(s*.741,-1.04,2.217),(s*.824,-1.235,2.044),(s*1.121,-1.115,2.276)],[.045,.031,.021,.003])
                for k in range(4):thorn(H,'C',(.17*s,-.49+.179*k,3.18),(.35*s,.11+.26*k,3.66+.14*k),.147)
            thorn(H,'B',(s*.143,-1.464,2.585),(s*.303,-1.449,2.646),.044)
        elif i==6:
            for k in range(3):
                x=s*(.39+.17*k)
                pipe('Leg'+lr(s),'A',[(.37*s,-.072,.861),(x,-.247,.264),(x*1.42,-.58+.32*k,.048)],[.118,.136,.012])
            pipe(j,'A',[(.81*s,0,2.216),(1.253*s,0,2.688),(1.657*s,-.066,2.724),(1.76*s,.09,3.141)],[.171,.094,.059,.013])
            tuft(j,'C',1.667*s,0,2.891,s,.356)
            for k in range(3):thorn(B,'B',((.11+.17*k)*s,-.63+.064*k,.831),((.159+.183*k)*s,-.623+.056*k,2.319-.191*k),.083)
        elif i==7:
            for k in range(4):
                thorn(B,'B' if k%2 else 'O',(.318*s,-.78,1.075),((.827+k*.124)*s,.89+.08*k,1.881-k*.241),.165)
            armour('Leg_F'+lr(s),s*.558,-1.714,.317,.216,s,'O','B')
            for k in range(3):thorn('Leg_F'+lr(s),'F',(s*.559+.133*k-.137,-1.757,.222),(s*.559+.143*k-.144,-2.119,.094),.072)
        elif i==8:
            for k in range(4):
                t=s*(.38+k*.696)
                pipe(B,'A',[(sin(t)*r,-cos(t)*r,z) for r,z in [(.48,.81),(.741,1.24),(.77,1.76),(.641,2.201)]],[.06,.087,.087,.046])
            flower(j,(s*1.323,-.202,2.37),.224)
        elif i==9:
            j='PincerArm'+lr(s)
            for k in range(4):thorn(j,'C',(s*1.48,-1.16-k*.16,.843),(s*1.817,-1.35-k*.185,1.056),.115)
            for k in range(3):disc(H,'G',s*(.291+.102*k),-1.021+.05*k,.951,.041,.028,5)
            for k in range(4):thorn(B,'C',(s*.28,k*.354-.47,.897),(s*.726,k*.388-.29,1.169),.118)
        elif i==10:
            for k in range(4):
                pipe(B,'B' if k%2 else 'A',[(s*.45,.041,1.897),(s*(.673+k*.129),.4,1.193),(s*(.657+k*.23),.88,.671),(s*(.331+k*.227),1.312,.254+k*.168)],[.147,.171,.091,.008])
            blade(H,'C',(s*.13,-.739,2.401),(s*.056,-.961,1.973),.086)
            armour(j,s*1.009,-.547,1.297,.276,s,'B','O')
        elif i==11:
            for k in range(3):
                y=-1.137+k*.273
                shaft(B if k<2 else H,'B',(0,y,.729+.54*k),(s*(1.101-k*.26),y,.729+.54*k),.033)
            for k in range(2):
                j='Satellite'+str(k)+lr(s)
                core(j,s*(1.51-.27*k),-.23,.841+1.014*k,.159)
            thorn(H,'O',(.23*s,0,2.368),(0,0,3.271),.202)
        elif i in (12,14):
            if i==12:
                arc(H,'C',(s*.66,.06,3.36),.484,.536,.04 if s>0 else pi-.04,s*4.3,.091)
                for k in range(3):thorn(j,'C',(.945*s,0,2.687),((1.166+.161*k)*s,.031,3.371-.19*k),.129)
                digit(j,1.081*s,-.41,.936,s)
            else:
                for k in range(3):
                    thorn(H,'C',(.61*s,0,3.289),((1.19+.326*k)*s,.05,3.812+.149*k),.081)
                for k in range(4):thorn(j,'A',(.847*s,0,2.32-.121*k),((1.36+.045*k)*s,-.26,1.972-.161*k),.164)
                digit(j,.912*s,-.379,.37,s)
        elif i==13:
            armour(j,1.06*s,-.432,2.49,.423,s)
            tuft(j,'I',1.086*s,0,2.569,s,.773)
            if s<0:
                shaft(j,'C',(-1.33,-.334,.028),(-1.33,-.334,3.168),.071)
                arc(j,'C',(-1.33,-.334,3.46),.306,.393,0,tau,.056)
                thorn(j,'G',(-1.33,-.334,3.166),(-1.33,-.334,3.84),.161)
        elif i==15:
            for k in range(3):
                x=s*(.99+k*.167)
                pipe(B,'I' if k%2 else 'C',[(x*.72,0,.649),(x,-.2,1.365),(x*1.21,-.155,1.937+.187*k)],[.013,.102,.005],5)
            arc(B,'G',(0,.131,1.831),1.008,1.19,0 if s>0 else pi,2.481,.023)
        elif i==16:
            for k in range(8):
                thorn(j,'W' if k%3 else 'C',(s*(1.34+.078*sin(k)),.31*cos(k*2),2.568-.119*k),(s*(1.897+.136*cos(k)),.39*cos(k*2),2.092-.128*k),.179)
            for k in range(4):thorn(B,'A',(.369*s,-.842,2.529),((.364+.151*k)*s,-.911,1.48+.084*k),.204)
        elif i==17:
            for k in range(3):
                armour(j,(1.65+.113*k)*s,-.57,2.09-.491*k,.512,s,'A','C')
                thorn(j,'C',(1.917*s,-.104,2.008-.483*k),(2.586*s,-.162,2.428-.48*k),.242)
            armour('Leg'+lr(s),.734*s,-.482,.72,.336,s)

        elif i==19:
            for k in range(4):
                shaft(B,'C',(.62*s,-.753,1.411+k*.111),(.189*s,-.879,1.368+k*.111),.034)
            if s<0:
                for k in range(5):
                    x=-1.51+.264*sin(tau*k/5);z=1.283+.264*cos(tau*k/5)
                    shaft(j,'D',(x,-.355,z),(x,-1.369,z),.118)
                    disc(j,'K',x,-1.378,z,.082,.03)
            else:
                armour(j,1.278,-.521,2.426,.521,s,'B','C')
                pipe(j,'B',[(1.25,.01,2.64),(1.456,.03,3.569),(1.498,-.039,3.822)],[.192,.144,.164],8)
        elif i==20:
            for k in range(3):
                thorn(B,'C' if k==1 else 'A',(s*.386,.297,2.106),((.902+.32*k)*s,.619,3.297-.506*k),.125)
            thorn(j,'G',(.838*s,-.238,1.448),(1.483*s,-.685,.148),.079)
            armour('Leg'+lr(s),.37*s,-.284,.878,.243,s,'A','B')
        elif i==21:
            disc(j,'B',1.093*s,-.395,2.267,.36,.083)
            for k in range(8):
                a=k*pi/4
                thorn(j,'O',(1.093*s+.296*sin(a),-.441,2.267+.296*cos(a)),(1.093*s+.52*sin(a),-.45,2.267+.52*cos(a)),.113)
            disc(j,'G',s*1.093,-.501,2.267,.113)
            pipe(B,'O',[(s*.529,.2,1.322),(s*.934,.47,1.614),(s*.973,.386,2.571),(s*.412,.217,2.672)],[.08]*4)
        elif i==22:
            for k in range(4):
                x=.94*s
                shaft(B,'B',(x-.328,-.974+.63*k,.758),(x+.328,-.974+.63*k,.758),.111)
            armour(B,.521*s,-1.202,.986,.343,s,'A','B')
            shaft(H,'B',(.753*s,0,1.593),(.773*s,-1.423,1.696),.185)
            disc(H,'K',.773*s,-1.425,1.699,.143)
            disc(H,'G',.773*s,-1.514,1.699,.063,.036)
        elif i==23:
            x=1.469*s
            pipe(B,'B',[(x+.819*cos(k*pi/10),.819*sin(k*pi/10),2.179) for k in range(21)],[.051]*21,5)
            shaft(B,'C',(.57*s,0,1.67),(.65*s,0,2.172),.066)
            digit(j,1.136*s,-.469,.429,s)
        elif i==24:
            if s==1:
                for k in range(3):
                    armour(j,1.69,-.527,2.38-.531*k,.524,s,'A','D')
                    shaft(j,'C',(1.403,-.718,2.152-.531*k),(1.951,-.718,2.583-.531*k),.06)
                thorn(j,'B',(1.897,0,1.951),(2.682,.024,2.739),.287)
            else:
                arc(j,'A',(-1.683,-.252,.744),.511,.582,-.94,5.609,.113)
                for k in range(10):
                    t=k*tau/10
                    thorn(j,'C',(-1.683+.447*sin(t),-.248,.744+.539*cos(t)),(-1.683+.707*sin(t+.29),-.248,.744+.782*cos(t+.29)),.103)
        elif i==25:
            for k in range(5):
                j='Tendril'+str(k+1)+lr(s)
                for m in range(3):
                    t=.42+.154*m
                    disc(j,'X',s*(.24+.676*t),-.283,1.47+(k-2)*.259*t,.074,.042,6)
            for k in range(3):
                thorn(H,'A',(s*.54,.035,2.512),(s*(.638+k*.29),.09,3.73-.338*k),.166)
        elif i==26:
            for k in range(6):
                shaft(H,'C',(.391*s,-.546,2.971+k*.066),(.521*s,.56+.123*k,2.991+k*.063),.027)
                thorn(H,'I',(.066*s*k,-1.079,2.678),(.073*s*k,-1.149,2.411+.024*k),.046)
            pipe(B,'B',[(.25*s,.207,1.58),(.79*s,.475,2.26),(.93*s,.441,3.121)],[.183,.119,.031])
        elif i==27:
            arc(H,'G',(0,.397,2.969),.913,.874,0 if s>0 else pi,2.72,.036)
            for k in range(4):
                thorn('Wing'+lr(s),'C' if k%2 else 'A',((.721+k*.317)*s,.417,2.283),((1.733+k*.38)*s,.611,1.147+.398*k),.173)
            thorn(B,'B',(.239*s,.073,1.573),(.924*s,.455,.179),.273)
        elif i==28:
            for k in range(4):
                orb(j,'B',(s*(1.429+.19*sin(k*4)),.146*cos(k),1.063+.433*k),(.54,.512,.471),5,1)
                thorn(j,'G',(s*1.362,-.556,1.028+.433*k),(s*1.719,-.543,1.183+.433*k),.087)
            for k in range(3):
                thorn(B,'B',(.635*s,.311,2.024),((1.238-.36*k)*s,.426,3.302+.233*k),.234)
        elif i==29:
            for k in range(6):
                t=s*(k+.5)*pi/6
                pipe(H,'C',[(r*sin(t),-r*cos(t),z) for r,z in [(.13,3.244),(.76,3.052),(1.194,2.716),(1.312,2.377)]],[.031,.046,.039,.012],4)
            pipe(B,'X',[(.63*s,0,1.877),(1.189*s,-.215,1.116),(1.481*s,.031,.853),(1.73*s,.046,1.38)],[.134,.091,.063,.008])
        elif i==30:
            for k in range(4):
                thorn(B,'B' if k%2 else 'A',(.362*s,.233,2.471),((.644+.337*k)*s,.622,.097+k*.136),.358)
                thorn(j,'C' if k%2 else 'B',(.913*s,-.125,2.391),((1.472+.223*k)*s,-.121,3.246-.326*k),.17)
            pipe(B,'G',[(s*1.984,0,1.257),(s*1.984,0,1.749),(s*1.984,0,2.272)],[.008,.166,.008],5)
        elif i==31:
            armour(H,0,-.621,2.62,.309,1,'B','A') if s==1 else None
            for k in range(3):
                armour(j,s*(1.206+k*.066),-.393,2.454-.211*k,.344,s,'A','B')
            for k in range(4):
                thorn(j,'C',(s*1.167,0,2.432),((1.54+.129*k)*s,.018,3.352-.193*k),.111)
            if s>0:
                shaft(j,'B',(1.365,-.367,.171),(1.114,-.423,1.952),.092)
                shaft(j,'A',(1.371,-.367,.153),(1.246,-.393,.923),.225)
                for k in range(3):shaft(j,'C',(1.367-.041*k,-.367,.208+k*.257),(1.354-.041*k,-.367,.281+k*.257),.242)
        elif i==32:
            for k in range(5):
                thorn(B,'A' if k%2 else 'C',(.326*s,.104,1.674),((.24+.231*k)*s,.471,.067+.099*k),.212)
            arc(H,'G',(0,.31,3.143),1.042,1.036,0 if s>0 else pi,pi,.021)
            if s<0:
                shaft(j,'O',(-.867,-.301,0),(-.867,-.301,2.739),.047)
                arc(j,'O',(-.867,-.301,3.056),.284,.379,0,tau,.038)
                core(j,-.867,-.301,3.056,.158)
    # Give adjacent facets slight value variation, avoiding random noise on lit eyes.
    for key in ('A','B','C'):
        pal[key+'o']=''.join('%02X'%min(255,round(channel*1.105)) for channel in bytes.fromhex(pal[key]))
        pal[key+'u']=''.join('%02X'%round(channel*.86) for channel in bytes.fromhex(pal[key]))
    for _,(vs,fs) in groups.items():
        for idx,(c,a,b,d) in enumerate(fs):
            if c in ('A','B','C'):
                slope=(vs[b]-vs[a]).cross(vs[d]-vs[a]).normalized().z
                fs[idx]=(c+('o' if slope>.43 else 'u' if slope<-.32 else ''),a,b,d)

    # Break up the silhouettes of the heavy classes after their plates are seated.
    if i==17:
        for s in sides:
            for k in range(3):
                thorn(B,'C' if k%2 else 'A',(.66*s,.27,1.94),((1.02+.61*k)*s,.86,3.82-.266*k),.281)
        for j,(vs,_) in groups.items():
            if j.removeprefix('Light_').startswith('Arm'):
                for p in vs:
                    d=max(0,2.06-p.z)
                    p.x+=math.copysign(.39*d,p.x)
                    p.y+=.25*d
    elif i==28:
        for j,(vs,_) in groups.items():
            if j.removeprefix('Light_')=='Arm_L':
                for p in vs:
                    p.x=-1.06+(p.x+1.06)*1.51
                    p.z=2.25+(p.z-2.25)*1.22
                    p.y=p.y*1.39-.177
        for k in range(4):
            thorn('Arm_L','B',(-1.65,0,1.19+.26*k),(-2.96+.22*k,.19,1.17+.59*k),.22)
    elif i==12:
        for s in sides:
            pipe(H,'C',[(s*.49,0,3.23),(s*.908,.062,3.165),(s*1.393,.23,3.56),(s*1.653,.41,4.22)],[.21,.171,.112,.01])
        for j,(vs,_) in groups.items():
            if j.removeprefix('Light_').startswith('Arm'):
                for p in vs:
                    p.y-=max(0,2.18-p.z)*.62
