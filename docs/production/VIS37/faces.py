# Slanted gem eyes and carved brows. Smaller woodland creatures keep round pupils.
def eyes(z,y,w=.48,h=.13):
 H='Head'
 for s in sides:
  x=w*.54*s
  if i in (3,4,8,7):
   for k,(c,r) in enumerate([('B',.215),('G',.166),('K',.097)]):
    disc(H,c,x,y-.072*k,z+.034,r,.041,8)
   disc(H,'W',x-.032,y-.203,z+.084,.037,.012,5)
   blade(H,'C',(s*w*.09,y-.091,z+.165),(s*w*1.16,y-.035,z+.296),.084)
  else:
   for c,dy,scale in [('K',0,1.25),('G',-.065,.91),('W',-.091,.53)]:
    a=V((x,y+dy,z+.027))
    u=V((s*w*.54,.028,.111))*scale*s
    v=V((0,0,.102*scale))
    rings(H,c,[(a+V((0,d,0)),u*t,v*t) for d,t in [(.063,.89),(-.026,1),(-.048,.68)]],4)
   blade(H,'C',(s*w*.038,y-.103,z+.033),(s*w*1.32,y-.015,z+.359),.089,.071)
   blade(H,'A',(s*w*.858,y-.061,z-.031),(s*w*.687,y-.086,z-.377),.097,.056)
 if i in (6,10,13,17,25,27,30,32):blade(H,'T',(0,y-.14,z+.28),(0,y-.176,z-.126),.092,.037)
def refine(i,w,h,fat):
 for s in sides:
  j='Arm'+lr(s);x=s*(w+.2)
  if i in (2,6,16,17,19,24,28,31):
   orb(j,'B',(x*1.21,-.263,h-1.58),(fat*.97,fat*.92,fat*.71),8)
   for k in range(4):
    dx=fat*(k-1.5)*.422
    orb(j,'A',(x*1.21+dx,-.273-fat*.68,h-1.63+.046*abs(k-1.5)),(fat*.224,fat*.32,fat*.404),5,1)
    blade(j,'C',(x*1.21+dx,-.286-fat*.93,h-1.625),(x*1.19+dx,-.322-fat*.93,h-1.86),fat*.132)
   for k in range(3):
    pet=(x*1.19+s*(.61+.091*k)*fat,-.126-fat*.533,h-1.43+.199*k)
    blade(j,'C' if i!=16 else 'Snow',pet,(pet[0]+s*fat*.73,pet[1],pet[2]+fat*.87),.134,.097)
  if i in (12,14):
   for k in range(3):blade('Head','F',(s*(.067+.066*k),-.686,h-.09),(s*(.048+.068*k),-.826,h-.423+.044*k),.068)
  if i in (3,13,20,27,30,32):
   for k in range(4):
    blade('Body','C' if k%2 else 'B',(s*w*.59,.231,h-.484),(s*w*(.68+.29*k),.498+.156*k,.51+.22*k),.203,.09)
  if i in (2,16,17,28,31):
   for k in range(3):
    blade(j,'A' if k%2 else 'C',(x+s*fat*.5,-.12,h-.246),(x+s*fat*(.93+.59*k),-.295,h+.64-.24*k),fat*.43,fat*.27)
 if i==2:
  for s in sides:
   disc('Head','K',s*.21,-.671,h+.151,.149,.06,7)
   disc('Head','G',s*.21,-.756,h+.151,.104,.04,6)
 if i==30:core('Head',0,-.651,h+.51,.177)
