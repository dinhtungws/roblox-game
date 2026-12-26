from pathlib import Path
import numpy as np,sys,trimesh
from scipy import ndimage as nd
from skimage.measure import marching_cubes
from PIL import Image
base=Path(__file__).resolve().parent
(base/'solid').mkdir(exist_ok=True)
def solid(i):
 a=np.asarray(Image.open(base/'maps'/f'{i}.png')).astype(float)
 h,w=a.shape[:2]
 rgb=a[:,:,:3]
 mask=a[:,:,3]>100
 if 13<=i<=18:
    y,x=np.indices(mask.shape)
    if i==16:
        mask |= ((x-101)/32)**2+((y-29)/26)**2<1
    if i==15:mask[161:]=False
    seeds={13:[(130,142),(46,137)],14:[(42,121),(132,124)],15:[],16:[(47,136),(151,137),(99,157)],17:[(108,159)],18:[(190,151)]}
    for xx,yy in seeds[i]:
        available=(rgb.min(2)>164)&(np.ptp(rgb,2)<35)
        start=np.zeros_like(mask);start[yy,xx]=True
        region=nd.binary_propagation(start,mask=available)
        if region.sum()<4800:mask &= ~region
    mask=nd.binary_closing(np.pad(mask,2),iterations=1)[2:-2,2:-2]
    lab,_=nd.label(mask)
    mask &= np.bincount(lab.ravel())[lab]>42

 if i<31 and i not in (13,14,15,16,17,18):
    bg=np.median(rgb[~mask],axis=0)
    dist=np.linalg.norm(rgb-bg,axis=-1)
    mask &= (dist> (15 if 13<=i<=18 else 26)) | (rgb.min(2)<160)
    if i==25:mask[124:147,137:165]=False
    if i==19:mask[:31]=False
    if i==21:mask[:23,146:]=False
    if i==10:mask &= (rgb.min(2)<155)|(np.indices(mask.shape)[1]<105)
    mask=nd.binary_closing(np.pad(mask,2),iterations=1)[2:-2,2:-2]
    for m,n in [(mask,28),(~mask,190 if i in [13,14,16,17,18] else 26)]:
        lab,_=nd.label(m);counts=np.bincount(lab.ravel())
        mask[(lab>0)&(counts[lab]<n)]=not (m is mask)
 # Fit the reconstructed volume to the reference contour.
 mesh=trimesh.load(base/'raw'/f'{i}.ply',process=False)
 q=mesh.vertices.copy()
 N=188
 H,W=round(h*N/max(h,w)),round(w*N/max(h,w))
 q-=q.min(0)
 ext=q.max(0)
 x,y,z=q.T
 X=np.rint(y/ext[1]*(W-1)).astype(int)+4
 Z=np.rint((1-z/ext[2])*(H-1)).astype(int)+4
 d=(x-ext[0]/2)*(H/ext[2])
 shape=(H+8,W+8)
 front=np.full(shape,-150.);back=-front
 np.maximum.at(front,(Z,X),d);np.minimum.at(back,(Z,X),d)
 front=nd.maximum_filter(front,5);back=nd.minimum_filter(back,5)
 near=nd.distance_transform_edt(front<-140,return_indices=True,return_distances=False)
 def blur(a,r):return nd.gaussian_filter(a,r)
 mid=blur(((front+back)/2)[tuple(near)],3)
 radius=blur(((front-back)/2)[tuple(near)],2)
 outline=np.pad(nd.zoom(mask.astype(float),(H/h,W/w),order=1),4)
 inside=outline>.46
 edge=nd.distance_transform_edt(inside)
 ramp=blur(edge,.9)
 # Preserve network depth and expand thin sections around their medial axis.
 extra=1.48 if i in [2,5,6,13,17,19,24,28] else 1.19
 thick=np.maximum(radius*.92,np.sqrt(ramp*blur(ramp,6))*extra+np.sqrt(ramp)*1.45)
 thick=np.minimum(thick,64)*np.minimum(1,np.sqrt(ramp/8))
 mid-=np.median(mid[inside])
 mid=mid.clip(-39,39)
 half=int(np.max((np.abs(mid)+thick)[inside]))+5
 field=np.empty((*shape,half*2+1),np.float32)
 boundary=blur(outline,.64)
 for j in range(-half,half+1):
    field[:,:,j+half]=np.minimum(thick-np.abs(j-mid),(boundary-.46)*16)
 v,f,_,_=marching_cubes(blur(field,.87),0,allow_degenerate=False)
 row,col,depth=v.T
 points=np.stack([depth-half,col-4,H+3-row],1)
 # Blend TripoSR vertex albedo with nearest interior pigment for repaired edges.
 from scipy.spatial import cKDTree
 idx=cKDTree(np.stack([d,X-4,H+3-Z],1)).query(points)[1]
 ai=mesh.visual.vertex_colors[idx,:3].astype(float)
 fill=nd.distance_transform_edt(~mask,return_indices=True,return_distances=False)
 color=rgb[tuple(fill)][np.clip(np.rint((row-4)*h/H).astype(int),0,h-1),np.clip(np.rint((col-4)*w/W).astype(int),0,w-1)]
 mix=np.where(ai.min(1)>180,.2,.62)[:,None]
 colors=ai*mix+color*(1-mix)
 m=trimesh.Trimesh(points,f,vertex_colors=colors.clip(0,255).astype('uint8'),process=False)
 if m.volume<0:m.invert()
 m.export(base/'solid'/f'{i}.ply')
 print(i,len(f),m.extents,flush=True)
import gc
for num in sys.argv[1:]:solid(int(num));gc.collect()








