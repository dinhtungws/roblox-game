"""Sample the cleaned concept contours and sculpt thickness in grip coordinates.
Requires pillow, numpy, opencv-python-headless, triangle. Run from repository root."""
from pathlib import Path
import json, sys
sys.path.insert(0,'.mapcheck/geometry')
import cv2 as cv, triangle, numpy as np
from PIL import Image
out=Path('.mapcheck/solids')
out.mkdir(exist_ok=True,parents=True)
# Horizontal palm center, vertical palm center, tip height in studs and max half-depth
spec={"10":[0.51,0.816,4.92,0.17],"11":[0.5,0.812,4.63,0.22],"12":[0.73,0.793,4.92,0.155],"14":[0.5,0.836,5.54,0.185],"15":[0.5,0.822,5.78,0.17],"02":[0.5,0.814,3.42,0.15],"03":[0.5,0.833,4.86,0.132],"04":[0.5,0.81,5.25,0.165],"05":[0.5,0.755,3.88,0.31],"06":[0.56,0.838,4.22,0.17],"07":[0.45,0.813,5.36,0.205],"09":[0.5,0.71,3.377,0.64]}
for code,(gx,gy,height,cap) in spec.items():
    path=next(Path('assets/concepts_clean').glob(code+'_*.png'))
    im=Image.open(path).convert('RGBA')
    im=im.crop(im.getbbox())
    im.thumbnail((990,990),Image.Resampling.LANCZOS)
    w,h=im.size
    u=(1024-w)//2; v=(1024-h)//2
    buf=np.zeros((1024,1024,4),np.uint8)
    buf[v:v+h,u:u+w]=np.array(im)
    mask=cv.morphologyEx((buf[:,:,3]>120).astype('uint8'),cv.MORPH_CLOSE,np.ones((3,3),np.uint8))
    contours,tree=cv.findContours(mask,cv.RETR_CCOMP,cv.CHAIN_APPROX_SIMPLE)
    solids=[i for i,c in enumerate(contours) if tree[0,i,3]<0 and cv.contourArea(c)>80]
    # A padded base color prevents black seams under mip filtering.
    _,labels=cv.distanceTransformWithLabels((buf[:,:,3]<170).astype('uint8'),cv.DIST_L2,5,labelType=cv.DIST_LABEL_PIXEL)
    lut=np.zeros((labels.max()+1,3),np.uint8)
    good=buf[:,:,3]>=170
    lut[labels[good]]=buf[:,:,:3][good]
    Image.fromarray(lut[labels]).save(out/(code+'.png'))
    verts=[]; faces=[]
    rng=np.random.default_rng(int(code))
    for i in solids:
        outer=contours[i]
        area=cv.contourArea(outer)
        holes=[j for j in range(len(contours)) if tree[0,j,3]==i and cv.contourArea(contours[j])>40]
        m=np.zeros_like(mask)
        rings=[]; points=[]; edges=[]; seeds=[]
        for j in [i]+holes:
            poly=cv.approxPolyDP(contours[j],1.35,True).reshape(-1,2)
            if len(poly)<3:continue
            if j!=i:
                hole=cv.fillPoly(np.zeros_like(mask),[poly],1)
                _,maxd,_,seed=cv.minMaxLoc(cv.distanceTransform(hole,cv.DIST_L2,3))
                if maxd<2.0:continue
                seeds.append(seed)
            cv.fillPoly(m,[poly],int(j==i))
            start=len(points)
            points.extend(poly.tolist())
            edges.extend((start+k,start+(k+1)%len(poly)) for k in range(len(poly)))
        dist=cv.distanceTransform(m,cv.DIST_L2,5)
        y,x=np.where(dist>2.1)
        n=min(len(x),int(1750*area/sum(cv.contourArea(contours[k]) for k in solids)))
        pick=rng.choice(len(x),n,replace=False)
        points.extend(zip(x[pick],y[pick]))
        inp=dict(vertices=np.array(points,dtype=float),segments=np.array(edges))
        if seeds:inp['holes']=np.array(seeds)
        mesh=triangle.triangulate(inp,'pQ')
        xy=mesh['vertices']
        base=len(verts); count=len(xy); scale=height/(gy*h)
        boundary=set(mesh['segments'].flatten())
        for sign in (1,-1):
            for k,(a,b) in enumerate(xy):
                t=(b-v)/h
                d=0 if k in boundary else float(dist[round(b),round(a)])*scale
                grip=abs(t-gy)<.105 and abs((a-u-w*gx)*scale)<.22
                head=code in ('05','09') and t<(.34 if code=='09' else .48)
                limit=.12 if grip else cap if head else min(cap,.22) if t>gy-.17 else min(cap,.12)
                z=(.012 if not head else .043)+(limit-.012)*(1-np.exp(-d*(13 if grip else 6)))
                verts.append([(a-u-w*gx)*scale, -sign*z, (v+gy*h-b)*scale,a/1024,1-b/1024])
        border={}
        for tri in mesh['triangles']:
            a,b,c=map(int,tri)
            faces.extend([[base+c,base+b,base+a],[base+count+a,base+count+b,base+count+c]])
            for e,f in [(a,b),(b,c),(c,a)]:
                if (f,e) in border:del border[(f,e)]
                else:border[(e,f)]=1
        for e,f in border:
            a,b=base+e,base+f
            faces.extend([[a,b,b+count],[a,b+count,a+count]])
    assert 0<len(faces)<=12000,(code,len(faces))
    print(code,len(faces),len(solids),flush=True)
    (out/(code+'.json')).write_text(json.dumps(dict(name=path.stem,verts=verts,faces=faces)))
