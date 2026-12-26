# Insert before the canonical species stance and size transforms.
def detail(idx):
 H='Head';B='Body'
 pal.update(T='CE9450',J='92EDCF',Y='FFF4C2',Violet='7757CA',Rose='FF5997',Ink='19152E',Snow='DEF9FF')
 def petal(j,c,o,end,r):
  org=V(o);vec=V(end)-org;u=V((vec.z,0,-vec.x)).normalized()
  if u.length<.1:u=V((1,0,0))
  v=vec.normalized().cross(u)
  rings(j,c,[(org+t*vec+V((0,-sin(pi*t)*r*.47,0)),u*r*w,v*r*.24*w) for t,w in [(0,.18),(.31,.81),(.62,1),(.86,.61),(1,.014)]],4)
 def wreath(j,o,rad,n,c,d,lift=0):
  x,y,z=o
  for k in range(n):
   a=tau*k/n
   petal(j,c if k%2 else d,o,(x+rad*sin(a),y-.17+lift*cos(a),z+rad*cos(a)),rad*3.44/n)
  disc(j,'T',x,y-.21,z,rad*.267,.066,8);disc(j,'G',x,y-.286,z,rad*.172,.04,6)
 def wire(j,c,pts,r=.028):pipe(j,c,pts,[r]*len(pts),4)
 def gear(j,o,r,n):
  x,y,z=o
  for k in range(n):
   t=tau*k/n
   pipe(j,'T' if k%2 else 'C',[(x+sin(t)*r*f,y,z+cos(t)*r*f) for f in [.8,1.21]],[r*.138]*2,4)
  for k,c in enumerate(['B','T','Ink','G']):
   disc(j,c,x,y-.036*k,z,r*[.96,.82,.64,.33][k],.041,10)
 def circ(j,o,rx,rz,c,thick=.043):
  x,y,z=o
  wire(j,c,[(x+rx*cos(tau*k/24),y,z+rz*sin(tau*k/24)) for k in range(25)],thick)
 def shell(j,p,r,s,fill,trim):
  x,y,z=p
  shield(j,fill,trim,x,y,z,[(r*u,r*v) for u,v in [(-.85,.32),(-.42,.82),(.56,.99),(.96,.36),(.69,-.52),(-.16,-.92),(-.79,-.47)]],s,r*.29)
  wire(j,'G',[(x+s*r*u,y-r*.306,z+r*v) for u,v in [(-.34,.35),(.03,.55),(.45,.16),(-.016,-.39),(-.33,.02),(-.06,.17)]],r*.044)
 def hook(j,c,pts,r):
  pipe(j,c,pts,[r*(1-.96*k/(len(pts)-1)) for k in range(len(pts))],6)
 def fan(j,origin,r,s,c,d,num=5):
  x,y,z=origin
  for k in range(num):
   a=k*1.9/(num-1)-.36
   petal(j,c if k%2 else d,(x-.07*s,y+.11,z),(x+s*r*sin(a),y-.12-.04*k,z+r*cos(a)),r*.192)
 def streamer(j,o,s,r,c):
  x,y,z=o
  for k in range(3):
   hook(j,c if k%2 else 'G',[(x+s*(t*.81+.12*k),y+.38*t+sin(5*t)*.086,z-r*t+.16*sin(7*t+k)) for t in [0,.2,.4,.66,.9,1.12]],.053+.023*k)
 def sprout(j,origin,s,r):
  x,y,z=origin
  hook(j,'A',[origin,(x+.24*s*r,y,z+.42*r),(x+.65*s*r,y,z+.53*r),(x+.78*s*r,y,z+.91*r)],.11*r)
  for k in range(3):petal(j,'L' if k!=1 else 'F',(x+.61*s*r,y,z+.57*r),(x+(1.05-.22*k)*s*r,y-.09,z+(.55+.29*k)*r),.11*r)
 def crownice(j,origin,r,n):
  x,y,z=origin
  for k in range(n):
   a=tau*k/n
   a1=(x+r*sin(a),y-r*cos(a),z)
   blade(j,'Snow' if k%2 else 'C',a1,(x+1.45*r*sin(a),y-1.45*r*cos(a),z+r*(1+.77*(k%2))),.22*r,.166*r,6)
 heights={2:2.37,3:2.2,6:2.48,12:2.88,13:2.71,14:2.57,16:2.49,17:2.31,19:2.62,20:2.51,21:2.55,24:2.58,27:2.55,28:2.64,30:2.72,31:2.52,32:2.48}
 widths={2:1,3:.45,6:.65,12:.74,13:.79,14:.68,16:1,17:1.08,19:.94,20:.59,21:.86,24:1.03,27:.58,28:.93,30:.72,31:.86,32:.54}
 h=heights.get(i,2.3);w=widths.get(i,.76);z=h+.29
 # large forms first, keeping the attachment zones in local joint space
 if i in (2,6,12,16,17,19,24,28,31):
  for j,(vs,fs) in groups.items():
   if j.removeprefix('Light_').startswith('Arm'):
    for p in vs:
     p.x*=1.09;p.y*=1.14
 if i==2:
  wreath(H,(0,-.56,2.73),.51,11,'Rose','W')
  wreath(B,(0,-1.04,1.89),.42,9,'Rose','T')
 if i==3:
  circ(H,(0,.23,z+.13),.78,.77,'T',.026)
  wreath(H,(.017,-.487,z+.286),.218,7,'Rose','F')
 if i in (4,29):
  cap=1.6 if i==4 else 1.97
  for k in range(20):
   a=tau*k/20
   wire(H,'F' if i==4 else 'G',[(sin(a)*r,cos(a)*r,cap+t) for r,t in [(.58,.255),(.88,.27),(1.279,.334)]],.025)
   if k%2==0:
    orb(H,'W' if i==4 else 'Rose',(.85*sin(a),.85*cos(a),cap+1.011),(.096,.09,.07),5,1)
  if i==4:wreath(B,(0,-.554,1.08),.23,7,'C','T')
  else:
   circ(H,(0,.23,cap+.57),1.56,1.16,'Violet')
   for k in range(9):
    a=tau*k/9
    wire(H,'C',[(r*sin(a),r*cos(a),cap+t) for t,r in [(.366,1.306),(.52,1.34),(.89,1.104),(1.158,.7),(1.29,.23)]],.034)
 if i in (5,18,26):
  for k in range(7):
   t=k/6
   x=.36*sin(t*3.27);zz=.48+1.72*t
   blade(B,'L' if i==5 else 'C',(x,.29,zz),(x,.94+.24*sin(t*3),zz+.43),.147,.13,6)
  if i==18:crownice(H,(0,-.34,3.12),.39,8)
  if i==26:
   for k in range(4):
    x=(k-1.5)*.148
    blade(H,'F',(x,-1.481,2.511),(x,-1.49,2.232+.08*abs(x)),.059)
 if i==7:
  for k in range(3):
   wire(B,'T' if k!=1 else 'C',[(.69*sin(a*.16),-1.01+.106*k,1.42-.578*cos(a*.16)+.102*k) for a in range(-8,9)],.063)
  core(B,0,-1.113,1,.212)
 if i==8:
  for k in range(10):
   a=tau*k/10
   wire(B,'L',[(r*sin(a),r*cos(a),z1) for r,z1 in [(.4,.68),(.701,.99),(.794,1.55),(.667,2.14)]],.036)
  wreath(H,(.14,-.432,2.923),.282,8,'Rose','C')
 if i==9:
  for k in range(4):
   shell(B,(0,k*.39-.38,1.053-.024*k),.232,1,'B','T')
  blade(H,'T',(0,-1.26,.75),(0,-1.7,.57),.098)
 if i==10:
  circ(H,(0,.252,2.42),1.086,1.086,'T')
  for k in range(7):
   a=(k-3)*.44
   blade(H,'T',(.91*sin(a),-.15,2.36+.91*cos(a)),(1.27*sin(a),-.102,2.36+1.27*cos(a)),.12)
  core(B,0,-.663,1.56,.241)
 if i==11:
  for k in range(4):
   t=k*.541+.684;r=(1.65-.371*k)*.697
   for q in range(4):
    a=q*pi/2
    wire(B if k<2 else H,'T' if k%2 else 'B',[(x*cos(a)+r*sin(a),x*sin(a)-r*cos(a),t) for x in (-r,r)],.046)
  circ(H,(0,.335,2.41),.89,.89,'T')
  core(H,0,-.423,2.196,.193)
 if i in (12,14):
  for k in range(4):
   disc(B,'T' if i==12 else 'I',0,-w*.98,h-.25-k*.223,.099,.081,6)
  core(H,0,-.483,z+.31,.166)
 if i==13:
  crownice(H,(0,.02,z+.35),.498,10)
  circ(H,(0,.31,z+.21),1.01,1.01,'C',.028)
 if i==15:
  for n in range(2):
   wire(B,'Snow' if n else 'B',[(1.04*sin(k*pi/16),1.04*cos(k*pi/16),1.59+(-1)**n*.46*sin(k*pi/16+.2)) for k in range(33)],.044)
  core(B,0,-.951,1.641,.361);crownice(H,(0,0,2.59),.478,9)
 if i==16:
  for k in range(-3,4):blade(H,'Snow',(.082*k,-.569,z-.26),(.114*k,-.636,z-.95+.132*abs(k)),.134)
 if i==17:
  for k in range(7):
   x=(k-3)*.27
   blade(B,'A',(x,.39,2.28),(x*1.6,.79,3.41-.163*abs(k-3)),.214,.23)
 if i==19:
  for k in range(4):wire(B,'C',[(-.39,-.816,h-.79-.109*k),(0,-.896,h-.867-.109*k),(.39,-.816,h-.79-.109*k)],.035)
 if i==20:
  for k in range(3):blade(H,'G' if k==1 else 'C',(.12*(k-1),-.29,z+.262),(.17*(k-1),.39,z+.946-.155*abs(k-1)),.106)
 if i==21:
  gear(B,(0,-.875,h-.47),.518,12)
  circ(H,(-.194,-.56,z),.154,.154,'T',.032)
 if i==22:
  for k in range(7):
   x=.171*(k-3);wire(B,'B',[(x,-1.307,.729),(x,-1.337,1.176)],.054)
  for t in range(3):pipe(H,'C' if t==2 else 'A',[(0,-1.21-.3*t,2.03+.04*t),(0,-1.28-.3*t,2.04+.04*t)],[.223,.223],8)
 if i==23:
  circ(H,(0,-.87,1.59),.492,.49,'G',.023)
  for k in range(5):blade(B,'C',((k-2)*.121,.31,1.24),((k-2)*.207,1.59,1.694),.096)
 if i==24:
  for k in range(3):wire(B,'T',[(-.5,-.84,h-.43-.17*k),(.42,-.921,h-.77-.17*k)],.063)
 if i in (25,27,30,32):
  rad={25:1.22,27:.91,30:1.02,32:1.14}[i];cent=2.21 if i==25 else z+.24
  circ(H,(0,.291,cent),rad,rad,'Violet' if i!=32 else 'T',.042)
  for k in range(9):
   a=(k-4)*.513;x=rad*sin(a);zz=cent+rad*cos(a)
   blade(H,'G' if k%2 else 'C',(x,.288,zz-.152),(x,.288,zz+.204),.078)
 if i==25:
  for k in range(5):
   a=(k-2)*.526
   disc(H,'G',.61*sin(a),-.676+.116*abs(a),2.18+.604*cos(a),.057,.058,6)
 if i==28:
  for k in range(5):
   a=k*1.256
   wire(B,'G',[(r*sin(a+.12*sin(18*r)),-.888+.19*r,h-.46+r*cos(a)) for r in [.28,.48,.59,.72]],.039)
 if i==31:
  pipe(H,'E',[(-.36,-.65,z-.18),(0,-.72,z-.248),(.36,-.65,z-.18)],[.083,.051,.083])
 if i==32:
  for k in range(4):
   wire(B,'J' if k%2 else 'Violet',[(.406*sin(t),.516*cos(t),.61+.42*t+.072*k) for t in [m*.31 for m in range(12)]],.033)
 for s in sides:
  j='Arm'+lr(s);x=s*(w+.2)
  if i in heights:
   if i not in (12,14):
    shell(B,(s*w*.571,-w*.889,h-.382),w*.366,s,'A','T' if i in (19,21,24,32) else 'C')
   if i not in (3,6,32):
    blade(H,'T' if i in (12,21) else 'C',(.29*s,-.412,z-.083),(.487*s,-.49,z-.554),.113,.081)
   if i in (2,6,12,13,16,17,19,21,24,28,31):
    shell(j,(x*1.24,-.554,h-1.2),.294,s,'B','C')
  if i==2:
   wreath(j,(x,-.481,h-.153),.479,9,'C','Rose')
   sprout(j,(x,0,h-.22),s,.84)
  if i==3:
   fan(j,(x,-.119,h-.113),.549,s,'L','J')
   streamer(B,(s*.28,.29,1.91),s,1.14,'C')
  if i in (4,29):
   for k in range(3):disc(H,'Rose' if i==4 else 'G',s*(.28+.092*k),-.584+.054*k,cap-.186+.039*k,.039,.019,5)
   if i==4:fan(B,(s*.27,-.28,.72),.396,s,'L','M')
  if i in (5,18,26):
   hook(H,'C',[(s*.38,-.52,3.06),(s*.664,-.311,3.412),(s*.72,.1,3.709),(s*1.08,.226,3.95)],.138)
   if i==5:fan(H,(s*.46,-.525,2.626),.723,s,'L','M')
   if i==18:streamer(H,(s*.38,-1.286,2.5),s,.64,'C')
   if i==26:
    hook(H,'C',[(s*.392,-.903,2.584),(s*.503,-1.409,2.372),(s*.357,-1.659,2.611)],.124)
    for k in range(4):disc(H,'G',s*.604,.231*k-.391,3.14,.071,.044,6)
  if i==6:
   sprout(H,(s*.29,.03,3.21),s,1.27)
   fan(j,(x,0,h-.32),.82,s,'L','M')
   for k in range(2):
    wire('Leg'+lr(s),'T',[(s*(.421+.289*sin(a)),.29*cos(a),.23+.088*a+.093*k) for a in [q*.637 for q in range(15)]],.052)
  if i==7:
   for k in range(4):pipe(H,'T' if k%2 else 'C',[(s*.69,-.86,1.25+k*.162),(s*.69,-.862,1.31+k*.162)],[.34,.34],8)
   blade(H,'B',(s*.38,-.612,2.02),(s*.687,-.411,2.715),.24)
  if i==8:
   for k in range(6):
    a=tau*k/6;blade(j,'F',(s*1.24+.19*sin(a),.19*cos(a),2.09),(s*1.24+.438*sin(a),.438*cos(a),2.26),.054)
   wreath(j,(s*1.24,-.19,2.311),.244,7,'Rose','F')
  if i==9:
   j='PincerArm'+lr(s)
   shell(j,(s*1.19,-1.924,.742),.318,s,'B','T')
   hook(j,'T',[(s*1.43,-1.67,.633),(s*1.57,-2.142,.671),(s*1.381,-2.44,.849),(s*1.18,-2.53,.864)],.187)
   for k in range(3):blade(j,'F',(s*(1.29+.101*k),-1.692-.121*k,.548),(s*(1.214+.093*k),-1.991-.101*k,.433),.094)
  if i==10:streamer(B,(s*.358,0,1.749),s,1.134,'A')
  if i in (11,15):
   for k in range(2):
    j='Satellite'+str(k)+lr(s)
    circ(j,(s*(1.51-.27*k),.041,.841+1.014*k),.402,.489,'C' if i==15 else 'T',.029)
  if i in (12,14,31):
   hook(H,'C' if i!=31 else 'E',[(s*.351,0,z+.28),(s*.76,.069,z+.503),(s*.976,.176,z+1.019),(s*.813,.028,z+1.38)],.186)
   if i==14:
    for k in range(3):blade(H,'C',(s*(.68+.095*k),0,z+.52+.19*k),(s*(1.237+.134*k),.138,z+.63+.337*k),.106)
   if i!=14:blade(H,'F',(s*.183,-.641,z-.406),(s*.281,-.751,z-.043),.084)
  if i in (13,16,17,31):fan(j,(x,-.191,h-.187),.796,s,'Snow','A',7)
  if i==16:
   hook(H,'F',[(s*.267,-.483,z-.36),(s*.426,-.712,z-.144),(s*.411,-.746,z+.026)],.088)
   for k in range(6):petal(j,'Snow',(x*1.19+s*.118*(k-2.5),-.49,h-.903),(x*1.23+s*.163*(k-2.5),-.611,h-1.442+.06*cos(k)),.126)
  if i in (19,21,24):
   gear(j,(x,-.472,h-.22),.294,9)
   for k in range(3):pipe(B,'C',[(s*.721,.41,h+.16*k),(s*.721,.41,h+.16*k+.06)],[.194,.194],7)
  if i==20:
   for k in range(3):blade(j,'C' if k==1 else 'G',(x*1.13,-.32,h-1.05),(x*1.66,-.682,h-2.18+.191*k),.092)
   streamer(B,(s*.464,.233,1.811),s,1.106,'C')
  if i==22:
   for k in range(4):
    y=-.914+k*.61
    pipe(B,'C',[(s*1.309,y,.412),(s*1.377,y,.412)],[.186,.181],8)
   gear(B,(s*.784,-1.203,1.039),.241,8)
  if i==23:
   for k in range(4):
    a=k*pi/2
    blade('Rotor'+lr(s),'C',(s*1.47,0,2.181),(s*1.47+.549*sin(a),.549*cos(a),2.181),.102)
   hook(j,'B',[(s*.751,0,1.52),(s*1.013,-.297,.827),(s*.934,-.622,.59)],.11)
  if i in (25,27,30,32):
   streamer(B,(s*.36,.136,1.498),s,1.037,'Violet' if i!=32 else 'J')
   if i!=25:fan(j,(x,.03,h-.158),.775,s,'C','B')
  if i==28:
   for k in range(4):
    a=k*.526
    blade(j,'Rose' if k==1 else 'C',(x,0,h-.19),(x+s*.917*sin(a),-.201,h-.16+.92*cos(a)),.181,.156)
  if i==30:hook(H,'Violet',[(s*.32,0,z+.19),(s*.872,-.242,z+.669),(s*.709,-.444,z+1.284),(s*.392,-.246,z+1.423)],.207)
