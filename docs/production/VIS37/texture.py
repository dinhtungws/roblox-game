from pathlib import Path
import numpy as np
from PIL import Image
rng=np.random.default_rng(37)
N=512
y,x=np.mgrid[:N,:N]/N
def noise(a,b):
 return np.array(Image.fromarray(rng.random((b,a)).astype('f')).resize((N,N),Image.Resampling.BICUBIC))-.5
v=noise(8,8);fine=noise(360,360)
def save(name,f):
 Image.fromarray(np.clip(f*185,0,255).astype('uint8')).save(name+'.png')
save('Granite',1+.29*v+.22*noise(48,48)+.32*fine+.3*noise(160,160))
save('Silk',1+.24*noise(86,8)+.15*noise(200,40)+.12*np.sin(73*x+5*v))
save('Sandstone',1+.17*np.sin(85*y+v*6)+.14*noise(13,130)+.29*fine)
save('Alloy',1+.09*noise(16,300)+.28*v-.24*(np.minimum(x%0.25,y%0.5)<.004)+.14*(x%.25<.01))
save('Nebula',1+.54*v+.24*noise(29,29)+.1*fine+.75*(fine>.493))
save('Crystal',1+.19*noise(25,6)+.21*v+.27*(np.abs(np.sin(x*22+y*12+v*4))<.055)+.12*fine)
save('Fur',1+.35*noise(180,14)+.34*noise(310,56)+.16*v+.18*fine)
save('Bark',np.asarray(Image.open('../VIS34/Bark.png').convert('L').resize((N,N)))/101)
save('Leaf',1+.21*np.sin(75*x+np.abs(2*y-1)*12)+.18*v+.12*fine)
