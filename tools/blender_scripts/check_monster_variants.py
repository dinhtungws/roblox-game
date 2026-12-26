"""Check the actual Rojo geometry, ignoring palette, labels, translation and scale."""
import re,json,itertools
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
root=Path(__file__).resolve().parents[2]
out=root/'assets/MonsterReview'
v=root/'src/replicated/Shared/Voxels'
names=dict(re.findall(r'build\("(.+?)", .*? -- (.+)',(v/'VoxelMonsterBlueprints.luau').read_text()))
masks={};seen={};counts={}
for key,name in names.items():
    src=(v/'MonsterGeometry'/(key+'.luau')).read_text()
    tris=[]
    payload=src.split('sections=',1)[1].split(',side=',1)[0]
    for part,vertices,faces,uv,normals,colors in json.loads(payload.replace('{','[').replace('}',']')):
        pts=np.asarray(vertices).reshape(-1,3)
        data=np.asarray(faces).reshape(-1,4)
        idx=data[:,1:]-1
        assert len(uv)==len(normals)==len(colors)<=len(pts)
        assert np.all(idx[data[:,0]<0]<len(uv)),(name,part)
        assert idx.min()>=0 and idx.max()<len(pts)
        tris.extend(pts[idx])
    counts[name]=len(tris)
    xyz=np.array(tris,dtype=float)
    xyz-=xyz.min(axis=(0,1))
    xyz/=xyz.max(axis=(0,1))
    signature=tuple(sorted(tuple(sorted(map(tuple,t))) for t in np.round(xyz*10000).astype(int)))
    assert signature not in seen,(name,seen.get(signature))
    seen[signature]=name
    masks[name]=[]
    for x in (0,2):
        im=Image.new('1',(160,160));pen=ImageDraw.Draw(im)
        for tri in np.rint(xyz[:,:,[x,1]]*159).astype(int):
            pen.polygon(tri.flatten().tolist(),fill=1)
        masks[name].append(np.asarray(im))
pairs=[]
for a,b in itertools.combinations(masks,2):
    def similarity(u,w):return float((u&w).sum()/(u|w).sum())
    values=[similarity(u,w) for u,w in zip(masks[a],masks[b])]
    pairs.append(dict(first=a,second=b,front=round(values[0],4),side=round(values[1],4),mean=round(sum(values)/2,4)))
assert len(pairs)==496
pairs.sort(key=lambda p:-p['mean'])
print(len(seen),len(pairs),pairs[:4])
(out/'geometry-review.json').write_text(json.dumps(pairs,indent=2))
(out/'triangles.json').write_text(json.dumps(counts,indent=2))
