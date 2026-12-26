"""Parametric Sand Sphinx: closed ring lofts, a swept tail and a dedicated wrap atlas."""
from pathlib import Path
import numpy as np, math,json,base64
from PIL import Image
from math import pi,sin,cos
root=Path(__file__).resolve().parents[2]
cache=root/'assets/MonsterReview/HD'
cache.mkdir(exist_ok=True)
atlas=np.zeros((768,768,3),np.uint8)
u=np.linspace(0,1,768)[None,:,None]
v=np.linspace(1,0,96)[:,None,None]
def ramp(a,b,t):return np.array(a)*(1-t)+np.array(b)*t
aureate=ramp((143,76,28),(255,221,133),v**.65)*(1-.14*np.sin(2*pi*u)**2)
sand=ramp((164,97,45),(255,208,133),v**.65)*(1-.11*np.sin(2*pi*u)**2)
band=(v*5.5)%1
lapis=ramp((9,29,70),(45,133,196),band)
woven=np.where(band<.47,lapis,np.where((band<.54)|(band>.92),(100,58,25),aureate))
inner=np.where((abs(u-.5)<.18*(1-v*.58)) & (v>.14),ramp((93,44,25),(215,131,61),v),aureate)
trim=np.where((v>.3)&(v<.7),lapis,np.where((v>.2)&(v<.78),(113,56,18),aureate))
trim=np.where((abs((u*22)%1-.5)+abs(v-.5)*2.6)<.37,(255,210,97),trim)
for k,color in enumerate([sand,woven,inner,aureate,(44,23,26),(255,247,116),ramp((8,34,115),(58,215,255),v),trim]):
    atlas[k*96:(k+1)*96]=color
atlas[:18,:18]=255
Image.fromarray(atlas).save(cache/'SphinxAtlas.png')
parts={}
def emit(name,mat,rings,flip=False):
    verts,faces,uv,norms,colors=parts.setdefault(name,[[],[],[],[],[]])
    start=len(uv)+1
    positions=np.array(rings)
    h,w,_=positions.shape
    poles={j for j,r in enumerate(positions) if np.ptp(r,axis=0).max()<.003}
    indices={}
    for j in range(h):
        for i in range(w+1):
            if j in poles and i:
                indices[j,i]=indices[j,0]
                continue
            indices[j,i]=len(uv)+1
            a=i%w
            pt=positions[j,a]
            x=.04+.92*i/w
            y=(mat+.94-.88*j/(h-1))/8
            uv.append(round(x*4095)*4096+round(y*4095))
            verts.extend(np.rint(pt*10000).astype(int).tolist())
            tangent=positions[j,(a+1)%w]-positions[j,a-1]
            up=positions[min(h-1,j+1),a]-positions[max(j-1,0),a]
            n=np.cross(up,tangent)*(-1 if flip else 1)
            n/=max(1e-9,np.linalg.norm(n))
            norms.append(int(np.rint(127+127*n)@[65536,256,1]))
            color=int(atlas[int(y*768),int(x*768)].astype(int)@[65536,256,1])
            colors.append(color)
    for j in range(1,h):
        for i in range(1,w+1):
            p,b,c,d=indices[j-1,i-1],indices[j,i-1],indices[j,i],indices[j-1,i]
            for p,b,c in [(p,b,c),(p,c,d)]:
                if len({p,b,c})<3:continue
                color=colors[p-1]
                faces.extend([-1-color,p,c,b] if flip else [-1-color,p,b,c])
def loft(name,mat,profile,res=12):
    emit(name,mat,[[(x+rx*sin(a),y,z-rz*cos(a)) for a in np.arange(res)*2*pi/res-pi] for y,x,z,rx,rz in profile])
def orb(name,mat,x,y,z,rx,ry,rz,n=10,m=6):
    if n>8:n-=1
    loft(name,mat,[(y+ry*sin(t),x,z,max(.001,rx*cos(t)),max(.001,rz*cos(t))) for t in np.linspace(-pi/2,pi/2,m)],n)
B='Body';H='Head'
orb(B,0,0,.62,.32,.82,.61,1.37,14,8)
orb(B,0,0,1,-.52,.73,.9,.67,12,7)
loft(B,7,[(1.13,0,-.59,.75,.72),(1.19,0,-.59,.78,.735),(1.36,0,-.59,.73,.68),(1.42,0,-.59,.68,.66)],20)
orb(B,6,0,1.26,-1.305,.132,.146,.061,8,5)
loft(H,0,[(1.19,0,-.6,.43,.43),(1.5,0,-.66,.54,.54),(1.64,0,-.72,.53,.55),(1.81,0,-.85,.44,.5),(2,0,-.82,.42,.44)],14)
orb(H,0,0,2.18,-.83,.617,.61,.625,18,10)
orb(H,0,0,1.936,-1.31,.341,.239,.333,12,7)
orb(H,4,0,1.991,-1.641,.132,.074,.05,10,5)
orb(H,7,0,2.689,-.82,.535,.152,.539,16,6)
orb(H,6,0,2.627,-1.303,.117,.148,.062,8,5)
for s in (-1,1):
    orb(B,0,s*.59,.542,.88,.44,.536,.79,10,7)
    orb(B,0,s*.64,.23,.54,.38,.22,.72,10,5)
    orb(B,0,s*.46,.43,-.99,.293,.397,.815,10,6)
    orb(B,0,s*.46,.208,-1.67,.345,.21,.446,10,6)
    for d in (-1,0,1):
        orb(B,0,s*.46+d*.172,.145,-1.99,.115,.126,.172,7,4)
    loft(H,1,[(1.20,s*.52,-.88,.08,.13),(1.38,s*.607,-.80,.16,.34),(1.89,s*.635,-.646,.27,.471),(2.14,s*.616,-.62,.30,.494),(2.52,s*.499,-.65,.225,.389),(2.71,s*.385,-.63,.117,.19)],12)
    loft(H,2,[(2.55,s*.405,-.805,.18,.145),(2.74,s*.472,-.803,.201,.151),(3.05,s*.52,-.78,.138,.104),(3.34,s*.574,-.717,.053,.048),(3.42,s*.58,-.70,.006,.006)],10)
    # Almond-shaped eyes and sloping kohl lines follow the rounded cheek.
    for mat,depth,width,height in [(4,0,.205,.112),(5,-.024,.149,.072)]:
        loops=[]
        for t in np.linspace(-1,1,7):
            rad=max(.02,1-t*t)**.7
            x=.295+t*width
            z=-.83-.625*math.sqrt(max(.05,1-(x/.617)**2-((.102+t*.065)/.61)**2))
            loops.append([(s*x,2.282+t*.065+height*rad*sin(a),z+depth+.032*rad*cos(a)) for a in np.arange(8)*pi/4])
        emit(H if mat==4 else 'Light_Head',mat,loops,s<0)
    orb(H,4,s*.29,2.28,-1.429,.021,.064,.013,6,4)
    mouth=[]
    for t in np.linspace(0,1,7):
        x=t*.211
        y=1.936-.082*math.sin(t*pi*.77)
        z=-1.31-.333*math.sqrt(1-(x/.341)**2-((y-1.936)/.239)**2)
        mouth.append([(s*x,y+.011*sin(a),z+.015*cos(a)) for a in np.arange(5)*2*pi/5])
    emit(H,4,mouth,s<0)
# Continuous curling tail emerges above the folded rear legs.
path=[]
for t in np.linspace(0,1,20):
    a=-pi*.55+t*pi*2.04
    r=.65-.44*t
    path.append(np.array([.62+r*cos(a),1.60+r*sin(a),1.23+.26*t]))
rings=[]
for j,p in enumerate(path):
    d=path[min(j+1,len(path)-1)]-path[max(j-1,0)]
    n=np.array([-d[1],d[0],0]);n/=np.linalg.norm(n)
    rings.append([p+(.112-.104*j/19)*(n*cos(a)+np.array([0,0,sin(a)])) for a in np.arange(6)*pi/3])
emit('Tail1',3,rings,True)
rows=[[name,*values] for name,values in parts.items()]
text=json.dumps(rows,separators=(',',':')).replace('[','{').replace(']','}').replace('}},{','}},\n{')
pixels=np.asarray(Image.fromarray(atlas).resize((224,224),Image.Resampling.LANCZOS)).astype(np.uint16)
packed=((pixels[:,:,0]>>3)<<11)|((pixels[:,:,1]>>2)<<5)|(pixels[:,:,2]>>3)
encoded=base64.b64encode(packed.astype('<u2').tobytes()).decode()
out=root/'src/replicated/Shared/Voxels/MonsterGeometry/sand_viper.luau'
out.write_text('--!strict\n-- Review mesh 7 | Sand Sphinx\n-- stylua: ignore\nreturn {sections='+text+',side=224,texture="'+encoded+'"}\n')
print(sum(len(r[2])//4 for r in rows))
