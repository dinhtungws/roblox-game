"""Overlap cut edges just inside neighbouring parts to keep the sculpt closed during motion."""
from pathlib import Path
import json, collections, base64
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
root=Path(__file__).resolve().parents[2]
stage=root/'assets/MonsterReview/SmoothMesh'
out=root/'src/replicated/Shared/Voxels/MonsterGeometry'
assert len(list(stage.glob('*.luau')))==32
def smooth_skin(rows,num):
    # Weld for shading only. Motor joints keep their own local positions at runtime.
    points,index=np.unique(np.concatenate([np.reshape(r[1],(-1,3)) for r in rows]),axis=0,return_inverse=True)
    index=index.ravel()
    sections=np.split(index,np.cumsum([len(r[1])//3 for r in rows])[:-1])
    f=np.concatenate([idx[np.reshape(r[2],(-1,4))[:,1:]-1] for r,idx in zip(rows,sections)])
    rgb=np.concatenate([np.array(r[2][::4]) for r in rows])
    rgb=np.where(rgb<0,-1-rgb,rgb)
    rgb=(rgb[:,None]>>[16,8,0])&255
    vertices=points.astype(float)
    # Two low-pass passes with a compensating negative step, clamped to protect tips.
    edges=np.vstack((f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]))
    a,b=np.unique(np.vstack((edges,edges[:,::-1])),axis=0).T
    weights=1/np.maximum(10,np.linalg.norm(vertices[a]-vertices[b],axis=1))
    def average(values):
        sums=np.zeros_like(values,dtype=float)
        np.add.at(sums,a,values[b]*weights[:,None])
        return sums/np.maximum(np.bincount(a,weights,minlength=len(points))[:,None],1e-9)
    for step in (.38,-.30,.34,-.27):
        delta=average(vertices)-vertices
        vertices+=step*delta/np.maximum(1,np.linalg.norm(delta,axis=1)[:,None]/270)
    vertices=np.rint(vertices).astype(int)
    vertices[:,1]-=vertices[:,1].min()
    normals=np.zeros_like(points,dtype=float)
    colors=np.zeros_like(normals)
    scale=np.zeros(len(points))
    for k in range(3):
        i,j,l=np.roll(f,k,axis=1).T
        e1,e2=vertices[j]-vertices[i],vertices[l]-vertices[i]
        cross=np.cross(e1,e2)
        length=np.linalg.norm(cross,axis=1)
        w=np.arctan2(length,(e1*e2).sum(axis=1))
        np.add.at(normals,i,cross*(w/np.maximum(length,1))[:,None])
        np.add.at(colors,i,rgb*w[:,None])
        np.add.at(scale,i,w)
    colors/=np.maximum(scale[:,None],1e-6)
    colors=colors*.74+average(colors)*.26
    normals=normals*.76+average(normals)*.24
    normals/=np.maximum(np.linalg.norm(normals,axis=1)[:,None],1e-6)
    normals=np.rint(normals*127+127).astype(int)@[65536,256,1]
    colors=(np.rint(colors/8).clip(0,31).astype(int)*8+3)@[65536,256,1]
    for row,idx in zip(rows,sections):
        row[1]=vertices[idx].ravel().tolist()
        row.extend([normals[idx].tolist(),colors[idx].tolist()])
    # Restore a single planar UV transform after edge collapses to avoid ripple.
    if num!=1:
        p=np.concatenate([vertices[idx] for idx in sections])
        codes=np.concatenate([np.asarray(r[3]) for r in rows])
        for axis,mapping in [(0,codes//4096),(1,codes%4096)]:
            valid=(codes!=0)&(mapping>0)&(mapping<4095)
            slope,bias=np.polyfit(p[valid,axis],mapping[valid],1)
            for row,idx in zip(rows,sections):
                q=np.asarray(row[3])
                updated=np.rint(vertices[idx,axis]*slope+bias).clip(30,4065).astype(int)
                new=updated*4096+q%4096 if axis==0 else q//4096*4096+updated
                row[3]=np.where(q==0,0,new).tolist()

def oracle_staff():
    # Recreate the slender shaft and circular crown after reduction. The original
    # shaft is narrower than the collapse tolerance and otherwise breaks in two.
    vertices,faces=[],[]
    def band(path,loop=False):
        base=len(vertices)//3+1
        for j,(x,y,r) in enumerate(path):
            prev=path[(j-1)%len(path)] if j or loop else path[0]
            nxt=path[(j+1)%len(path)] if j+1<len(path) or loop else path[-1]
            a=np.arctan2(nxt[1]-prev[1],nxt[0]-prev[0])
            for k in range(8):
                t=k*np.pi/4
                vertices.extend([round(x-r*np.cos(t)*np.sin(a)),round(y+r*np.cos(t)*np.cos(a)),round(-5550+r*np.sin(t))])
                if j or loop:
                    n=base+j*8
                    m=base+(j-1)%len(path)*8
                    p=(k+1)%8
                    faces.extend([0xFFD276,m+k,m+p,n+k,0xFFD276,n+k,m+p,n+p])
    band([(-8500,100,65),(-8470,750,430),(-8410,1510,275),(-6960,25180,300),(-6910,25500,440)])
    band([(-6800+1830*np.cos(t),27800+2580*np.sin(t),195) for t in np.arange(24)*np.pi/12],True)
    return ['Staff',vertices,faces,[0]*(len(vertices)//3)]

results={}
for path in stage.glob('*.luau'):
    strict,title,content=path.read_text().split('\n',2)
    if int(title.split()[3])==7:
        import runpy
        runpy.run_path(str(Path(__file__).with_name('sand_sphinx.py')))
        continue
    rows=json.loads(content[7:].replace('{','[').replace('}',']'))
    names=[r[0] for r in rows]
    assert len(names)==len(set(names)) and 'Body' in names and 'Head' in names
    count=0
    num=int(title.split()[3])
    if num==32:
        rows=[r for r in rows if r[0]!='Light_Leg_FL']
        rows.append(oracle_staff())
    smooth_skin(rows,num)
    for name,xyz,faces,uv,normals,colors in rows:
        assert len(xyz)%3==0 and len(faces)%4==0 and faces
        edges={}
        for k in range(0,len(faces),4):
            col,a,b,c=faces[k:k+4]
            assert 1<=min(a,b,c)<=max(a,b,c)<=len(xyz)//3
            for l,r in [(a,b),(b,c),(c,a)]:
                if (r,l) in edges:del edges[r,l]
                else:edges[l,r]=col
        # Extend each exposed edge towards the opposite side of the cut.
        pts=[tuple(xyz[j:j+3]) for j in range(0,len(xyz),3)]
        center=[sum(v)/len(pts) for v in zip(*pts)]
        adj=collections.defaultdict(set)
        for a,b in edges:adj[a].add(b);adj[b].add(a)
        tips={}
        for key in adj:
            if key in tips:continue
            group={key};todo=[key]
            while todo:
                for j in adj[todo.pop()]:
                    if j not in group:todo.append(j);group.add(j)
            mid=[sum(v)/len(group) for v in zip(*(pts[j-1] for j in group))]
            # Long concave cuts through arms and torsos cannot be closed by a
            # single triangle fan: it spans the empty space below the shoulder.
            if max(abs(pts[j-1][k]-mid[k]) for j in group for k in (0,1))>4400:
                for j in group:
                    x,y,z=pts[j-1]
                    xyz.extend([round(x*.984),round(y*.984+center[1]*.016),round(z*.78)])
                    tips[j]=len(xyz)//3
            else:
                xyz.extend(round(x+max(-750,min(750,(x-y)*.13))) for x,y in zip(mid,center))
                for j in group:tips[j]=len(xyz)//3
        for (a,b),col in edges.items():
            tint=col if col>=0 else -1-col
            faces.extend([tint,b,a,tips[a]])
            if tips[a]!=tips[b]:faces.extend([tint,b,tips[a],tips[b]])
        count+=len(faces)//4
    results[path.name]=count
    text=json.dumps(rows,separators=(',',':')).replace('[','{').replace(']','}').replace('}},{','}},\n{')
    source=stage.parent/'maps'/f'{num}.png' if num!=1 else Path('D:/Tools/Root3D/reference.png')
    pixels=np.array(Image.open(source).convert('RGBA'))
    if num in (31,32):
        rounded=Image.open(stage.parent/f'rounded{num}.png').convert('RGBA')
        pixels=np.array(rounded.crop(rounded.getbbox()))
    if num!=1:
        mask=pixels[:,:,3]>100
        if num not in (13,14,15,16,17,18,31,32):mask &= pixels[:,:,:3].min(2)<195
        nearest=ndimage.distance_transform_edt(~mask,return_indices=True,return_distances=False)
        pixels=pixels[tuple(nearest)]
    side=320 if num==1 else 224
    art=Image.fromarray(pixels[:,:,:3]).resize((side,side),Image.Resampling.LANCZOS)
    pixels=np.array(art.filter(ImageFilter.UnsharpMask(radius=1.25,percent=82,threshold=4)))
    pixels[:6,:6]=255
    pixels=pixels.astype(np.uint16)
    packed=((pixels[:,:,0]>>3)<<11)|((pixels[:,:,1]>>2)<<5)|(pixels[:,:,2]>>3)
    encoded=base64.b64encode(packed.astype('<u2').tobytes()).decode()
    (out/path.name).write_text(strict+'\n'+title+'\n-- stylua: ignore\nreturn {sections='+text+',side='+str(side)+',texture="'+encoded+'"}\n')
print(len(results),min(results.values()),max(results.values()),sum(results.values()))
