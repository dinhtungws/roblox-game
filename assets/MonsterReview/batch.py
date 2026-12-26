from pathlib import Path
import os,sys,time,json
work=Path(__file__).resolve().parent
sys.path.insert(0,'D:/Tools/Root3D')
import infer
from infer import torch,TSR,OmegaConf,np,Image
from scipy import ndimage as nd
from skimage.measure import marching_cubes
import trimesh
sheet=Image.open('D:/Downloads/Gemini_Generated_Image_e09c0153f8ac0956.png').convert('RGB')
names=['Root Colossus','Bloom Golem','Sprite Druid','Fungal Spore','Leaf Wyrm','Treant Guardian','Sand Sphinx','Cactus Brute','Sand Scorpion','Dune Wraith','Pyramid Sentinel','Bone-Dust Titan','Frost King','Wendigo Frost','Ice Crystal','Snow Yeti','Avalanche Golem','Glacier Wyrm','Forge Mech','Cyber Sentry','Clockwork Titan','Tread Tanker','Drone Overlord','Scrap Juggernaut','Void Horror','Xeno Behemoth','Nebula Archon','Meteorite Golem','Bio-Parasite','Abyssal Lord','Blizzard Oni','Aurora Oracle']
(work/'names.json').write_text(json.dumps(names))
for d in ['scenes','raw','maps','models','renders']:(work/d).mkdir(exist_ok=True)
boxes=[
(721,244,948,454),(1051,246,1253,455),(1345,254,1530,437),(1619,244,1887,455),(1961,249,2188,457),
(410,544,629,739),(704,546,927,744),(1006,542,1242,747),(1349,547,1533,732),(1625,547,1885,741),(1962,535,2188,743),
(419,835,612,1045),(707,830,947,1041),(1036,835,1220,1027),(1325,835,1556,1042),(1642,842,1869,1039),(1917,841,2234,1038),
(394,1120,632,1335),(736,1121,905,1328),(1027,1125,1234,1336),(1301,1138,1560,1331),(1612,1147,1892,1327),(1963,1123,2188,1337),
(397,1424,623,1617),(717,1421,937,1612),(995,1419,1260,1614),(1321,1433,1542,1616),(1668,1423,1840,1603),(1976,1412,2172,1614)]
def input_for(i):
    if i>30:
        a=Image.open(work/f'event{i}.png').convert('RGBA')
        mask=np.asarray(a)[:,:,3]>100
        img=np.asarray(a)[:,:,:3]
    else:
        img=np.asarray(sheet.crop(boxes[i-2]))
        h,w=img.shape[:2]; yy,xx=np.mgrid[:h,:w]
        color=img.astype(float)
        # Infer edge background gradient and flood only outside the contour.
        bg=np.median(np.concatenate([color[:,:4],color[:,-4:]],axis=1),axis=1)
        delta=np.linalg.norm(color-nd.median_filter(bg,size=(13,1))[:,None,:],axis=-1)
        mask=(delta>37)|(color.min(2)<110)
        if i not in [4,10,11,15,20,23,24,27,30]:
            mask &= yy<h-1-((abs(xx-w/2)/(w/2))**1.4*13)
        mask=nd.binary_fill_holes(nd.binary_closing(mask,iterations=1))
        ids,n=nd.label(mask)
        counts=np.bincount(ids.ravel());counts[0]=0
        mask=(counts[ids]>max(40,counts.max()*.011))
    y,x=np.where(mask)
    a,b,c,d=x.min(),y.min(),x.max()+1,y.max()+1
    img=img[b:d,a:c];mask=mask[b:d,a:c]
    rgba=Image.fromarray(np.dstack([img,mask.astype(np.uint8)*255]))
    rgba.save(work/'maps'/f'{i}.png')
    length=int(max(rgba.size)/.86)
    canvas=Image.new('RGB',(length,length),(128,)*3)
    canvas.paste(rgba,((length-rgba.width)//2,(length-rgba.height)//2),rgba)
    return canvas.resize((512,512),Image.Resampling.LANCZOS)
@torch.inference_mode()
def run():
    config=OmegaConf.load('config.yaml')
    config.image_tokenizer.pretrained_model_name_or_path=str(infer.home/'config.json')
    OmegaConf.resolve(config)
    with torch.device('meta'):model=TSR(config)
    model.load_state_dict(torch.load('verified.ckpt',map_location='cpu',weights_only=True,mmap=True),assign=True,strict=True)
    for key,value in [('image_mean',[.485,.456,.406]),('image_std',[.229,.224,.225])]:
        setattr(model.image_tokenizer,key,torch.tensor(value).reshape(1,1,3,1,1))
    model.eval()
    order=list(map(int,sys.argv[1:])) or list(range(2,33))
    for i in order:
        if (work/'raw'/f'{i}.ply').exists():continue
        print(time.ctime(),'encode',i,names[i-1],flush=True)
        tensor=input_for(i)
        path=work/'scenes'/f'{i}.pt'
        if not path.exists():torch.save(model(tensor,device='cpu')[0].contiguous(),path)
        scene=torch.load(path,weights_only=True)
        def query(v,key):return model.renderer.query_triplane(model.decoder,v,scene)[key].numpy()
        r=model.renderer.cfg.radius
        n=144
        axis=torch.linspace(-r,r,n)
        grid=np.empty((n,n,n),np.float32)
        def sample(x,y,z):
            q=torch.stack(torch.meshgrid(x,y,z,indexing='ij'),-1).reshape(-1,3)
            return query(q,'density_act').reshape(len(x),len(y),len(z))
        # Locate occupied cells on a coarser grid, evaluate full density in their neighbourhood.
        small=axis[::4]
        coarse=np.stack([sample(t[None],small,small)[0] for t in small])
        near=nd.maximum_filter(coarse,size=5)>2
        grid.fill(0)
        for k in range(0,n,4):
            ij=np.argwhere(near[k//4])
            if not len(ij):continue
            lo=ij.min(0)*4;hi=(ij.max(0)+1)*4
            for start in range(k,k+4):
                grid[start,lo[0]:hi[0],lo[1]:hi[1]]=sample(axis[start:start+1],axis[lo[0]:hi[0]],axis[lo[1]:hi[1]])[0]
        v,f,_,_=marching_cubes(grid,25,allow_degenerate=False)
        v=v.copy()*(2*r/(n-1))-r
        colors=np.concatenate([query(p,'color') for p in torch.from_numpy(v).split(16384)])
        m=trimesh.Trimesh(v,f,vertex_colors=np.clip(colors*255,0,255).astype('uint8'),process=False)
        if m.volume<0:m.invert()
        m.export(work/'raw'/f'{i}.ply')
        print(time.ctime(),'done',i,len(f),flush=True)
if __name__=='__main__':run()
