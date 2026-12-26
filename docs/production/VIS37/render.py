from pathlib import Path
import numpy as np,numba as nb,subprocess,json,sys,time
from PIL import Image
from math import sin,cos,pi,sqrt
P=Path(__file__).parent
maps=np.load(P/'patterns.npz')
names=list(maps.keys())
patterns=np.asarray([maps[x] for x in names],dtype='f')
@nb.njit(cache=True,fastmath=True)
def raster(data,poses,view,colors,tex,N,scale,mid,back):
 buf=back.copy()
 zbuf=np.full((N,N),-1e5,np.float32)
 norm=np.zeros((3,3))
 pt=np.zeros((3,3))
 for idx in range(0,len(data),3):
  group=poses[int(data[idx,9])]
  mat=colors[int(data[idx,8])]
  for k in range(3):
   v=data[idx+k]
   for axis in range(3):
    pos=0.;nm=0.
    for m in range(3):
     row=group[m]
     pos+=view[axis,m]*(v[0]*row[0]+v[1]*row[1]+v[2]*row[2]+row[3]-mid[m])
     nm+=view[axis,m]*(v[3]*row[0]+v[4]*row[1]+v[5]*row[2])
    pt[k,axis]=pos*scale+N*.5
    norm[k,axis]=nm
  ax,ay,az=pt[0];bx,by,bz=pt[1];cx,cy,cz=pt[2]
  area=(by-cy)*(ax-cx)+(cx-bx)*(ay-cy)
  if abs(area)<.0001:continue
  for y in range(max(0,int(min(ay,by,cy))),min(N,1+int(max(ay,by,cy)))):
   for x in range(max(0,int(min(ax,bx,cx))),min(N,1+int(max(ax,bx,cx)))):
    a=((by-cy)*(x-cx)+(cx-bx)*(y-cy))/area
    b=((cy-ay)*(x-cx)+(ax-cx)*(y-cy))/area
    c=1-a-b
    if min(a,b,c)<-.00001:continue
    z=az*a+bz*b+cz*c
    if z<=zbuf[y,x]:continue
    zbuf[y,x]=z
    nx=norm[0,0]*a+norm[1,0]*b+norm[2,0]*c
    ny=norm[0,1]*a+norm[1,1]*b+norm[2,1]*c
    nz=norm[0,2]*a+norm[1,2]*b+norm[2,2]*c
    inv=(1 if nz>=0 else -1)/sqrt(nx*nx+ny*ny+nz*nz+.00001)
    nx*=inv;ny*=inv;nz*=inv
    sun=max(0.,-.48*nx-.73*ny+.48*nz)
    rim=max(0.,.83*nx-.55*ny-.105*nz)**3
    spec=max(0.,-.27*nx-.45*ny+.85*nz)**22
    f=.5+.63*sun+.18*max(0.,nx)+.12*max(0.,-ny)
    if mat[3]>=0:
     u=int((a*data[idx,6]+b*data[idx+1,6]+c*data[idx+2,6])*512)%512
     v=int((a*data[idx,7]+b*data[idx+1,7]+c*data[idx+2,7])*512)%512
     f*=tex[int(mat[3]),511-v,u]**.71
    for k in range(3):
     col=mat[k]*f*(1.04-k*.034)+(39+k*24)*rim+36*spec+(k*5+3)*(1-sun)
     if mat[4]:col=mat[k]*1.13+35
     buf[y,x,k]=min(255,max(0,col))
 # screen-space contact shadows
 for y in range(12,N-12):
  for x in range(12,N-12):
   z=zbuf[y,x]
   if z<0:continue
   occ=0.
   for d in (3,10):
    for yy,xx in ((-d,0),(0,-d),(d,0),(0,d),(-d,d),(-d,-d),(d,d),(d,-d)):
     dz=zbuf[y+yy,x+xx]-z
     if dz>d*1.1 and dz<.21*N:occ+=1-dz/(.21*N)
   if occ>0:
    for k in range(3):buf[y,x,k]*=1-.031*occ
 return buf
def model(meta):
 m=json.loads(meta.read_text());key=m['key'];path=P/'Collection'/key
 ar=np.load(P/(key+'.npz'));data=ar['rows'];poses=ar['poses']
 colors=np.asarray([[*(np.array(rgb)*255),names.index(t) if t else -1,float(g)] for rgb,t,g in m['tex']],dtype='f')
 points=data[:,:3]
 center=(points.min(0)+points.max(0))*.5
 # sample animated bounds for a constant orthographic camera
 extent=0;front=0
 for t in range(0,180,6):
  q=np.einsum('nij,nj->ni',poses[t,data[:,9].astype(int),:3,:3],points)+poses[t,data[:,9].astype(int),:3,3]-center
  extent=max(extent,np.linalg.norm(q[:,:2],axis=1).max(),np.abs(q[:,2]).max()+.1*np.abs(q[:,:2]).max())
  front=max(front,np.abs(q).max())
 backgrounds={}
 def frame(a,t,n,still=False):
  if n not in backgrounds:
   y,x=np.mgrid[:n,:n]/n
   r=np.exp(-((x-.5)**2+(y-.56)**2)*4.7)
   haze=np.exp(-((y-.92)/.17)**2)
   floor=np.exp(-((y-(.5+center[2]*.438/(front if still else extent)))/.025)**2-((x-.5)/.26)**2)
   backgrounds[n]=np.asarray(np.dstack([9+22*r+11*haze,16+33*r+22*haze,20+35*r+16*haze])*(1-.56*floor[:,:,None]),dtype=np.uint8)
  h=.079 if still else .118+.055*cos(2*a)
  view=np.array([[cos(a),sin(a),0],[sin(a)*sin(h),-cos(a)*sin(h),-cos(h)],[sin(a)*cos(h),-cos(a)*cos(h),sin(h)]],dtype='f')
  return raster(data,poses[t],view,colors,patterns,n,n*.438/(front if still else extent),center,backgrounds[n])
 if 'movie' not in sys.argv:
  pictures=[]
  for i,a in enumerate([0,pi*.5,pi,.54]):
   im=Image.fromarray(frame(a,0,1440,True if i!=3 else False)).resize((900,900),Image.Resampling.LANCZOS)
   im.save(path/['Front.png','Side.png','Back.png','Portrait.png'][i])
   if i!=3:pictures.append(np.asarray(im))
  Image.fromarray(np.hstack(pictures)).resize((1800,600),Image.Resampling.LANCZOS).save(path/'Views.png')
 else:
  n=800
  proc=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s',f'{n}x{n}','-framerate','30','-i','-','-threads','3','-preset','veryfast','-c:v','libx264','-crf','16','-pix_fmt','yuv420p','-movflags','+faststart',str(path/(key+'.mp4'))],stdin=subprocess.PIPE)
  for t in range(180):proc.stdin.write(frame(t*pi/90+.285,t,n).tobytes())
  proc.stdin.close();assert proc.wait()==0
 print(key,round(time.time()-start,2),flush=True)
start=time.time()
for meta in sorted(P.glob('[0-9]*.json')):
 if len(sys.argv)>2 and str(int(meta.name[:2])) not in sys.argv[2:]:continue
 model(meta)
