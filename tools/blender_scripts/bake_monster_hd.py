"""Bake close-range Roblox textures. Run with Root3D Python (torch, scipy, Pillow, zstandard)."""
import base64,json,os,re,sys
from pathlib import Path
import numpy as np, torch, torch.nn as nn, zstandard
from PIL import Image
from scipy import ndimage
root=Path(__file__).resolve().parents[2]
review=root/'assets/MonsterReview'
tools=Path(os.environ.get('ROOT3D','D:/Tools/Root3D'))
vox=root/'src/replicated/Shared/Voxels'
dest=vox/'MonsterHD'
dest.mkdir(exist_ok=True)
cache=review/'HD'
cache.mkdir(exist_ok=True)
torch.set_num_threads(4)
params=torch.load(tools/'realesr-animevideov3.pth',weights_only=True,map_location='cpu')['params']
layers=[]
for j in range(35):
    weight=params[f'body.{j}.weight']
    layers.append(nn.PReLU(64) if j%2 else nn.Conv2d(weight.shape[1],weight.shape[0],3,padding=1))
net=nn.Sequential(*layers)
net.load_state_dict({k[5:]:v for k,v in params.items()})
net.eval()
@torch.inference_mode()
def upscale(a):
    t=torch.from_numpy(a.copy()).permute(2,0,1)[None].float()/255
    out=nn.functional.pixel_shuffle(net(t),4)+nn.functional.interpolate(t,scale_factor=4,mode='nearest')
    return Image.fromarray((out[0].permute(1,2,0).clamp(0,1)*255).round().byte().numpy())
def art(num):
    if num==1:
        return Image.open(tools/'reference.png').convert('RGB')
    if num==7:
        return Image.open(cache/'SphinxAtlas.png').convert('RGB')
    if num>30:
        a=Image.open(review/f'rounded{num}.png').convert('RGBA')
        a=a.crop(a.getbbox())
    else:
        a=Image.open(review/'maps'/f'{num}.png').convert('RGBA')
    pix=np.array(a)
    mask=pix[:,:,3]>100
    if num not in (13,14,15,16,17,18,31,32):mask &= pix[:,:,:3].min(2)<195
    color=pix[tuple(ndimage.distance_transform_edt(~mask,return_indices=True,return_distances=False))][:,:,:3]
    if num>30:return Image.fromarray(color)
    return upscale(color)
ids=re.findall(r'build\("([^"]+)", (\d+), .*? -- (.+)',(vox/'VoxelMonsterBlueprints.luau').read_text())
for key,num,name in ids:
    num=int(num)
    if sys.argv[1:] and str(num) not in sys.argv[1:]:continue
    if num==7 and not (cache/'SphinxAtlas.png').exists():continue
    target=cache/f'{num:02}.png'
    if target.exists() and num!=7:
        im=Image.open(target)
    else:
        im=art(num).resize((768,768),Image.Resampling.LANCZOS)
        im.save(target)
    rgba=np.array(im.quantize(256,dither=Image.Dither.NONE).convert('RGBA'))
    rgba[:18,:18]=255
    data=zstandard.ZstdCompressor(level=10).compress(rgba.tobytes())
    assert zstandard.ZstdDecompressor().decompress(data)==rgba.tobytes()
    enc=base64.b64encode(data).decode()
    (dest/f'{key}.luau').write_text('--!strict\n-- 768x768 RGBA, zstd. '+name+'\n-- stylua: ignore\nreturn "'+enc+'"\n')
    print(num,name,len(enc),flush=True)
