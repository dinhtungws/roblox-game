import numpy as np
from PIL import Image
from numpy import sin,cos,pi,exp
rng=np.random.default_rng(45)
N=1024
y,x=np.mgrid[0:N,0:N]/N
def noise(w,h):
 a=rng.random((h,w)).astype('float32')
 return np.asarray(Image.fromarray(a).resize((N,N),Image.Resampling.BICUBIC))-.5
def write(name,rgb,a):
 Image.fromarray((np.clip(np.dstack([rgb,a]),0,1)*255).astype('uint8')).save(name+'.png')
v=x+.089*noise(7,5)+.018*noise(20,10)+.006*noise(55,18)
for u,t,r in [(.2,.34,.057),(.58,.72,.04),(.8,.19,.034)]:
 d=np.hypot(x-u,(y-t)*.51)/r
 v+=.021*sin(d*5)*exp(-d*d*.57)
w=v*2*pi
light=.98+.14*sin(17*w)+.09*sin(41*w)+.06*sin(98*w)+.24*noise(120,18)+.18*noise(600,150)
for k in range(42):
 u=k/42+.007*sin(10*y+k)+.01
 f=(v-u)*340
 light+=(-.68*exp(-f*f)+.28*exp(-(f-1.8)**2))*(.55+.45*sin(y*9+k))
write('Bark',light[:,:,None]*[.58,.344,.174],x*0+1)
# Each quadrant is a distinct oak leaf with a central fold and branching veins.
t=1-(y*2)%1
s=(x*2)%1*2-1
id=np.floor(x*2)+2*np.floor(y*2)
u=s-.06*sin(t*pi*2+id)
a=abs(u)
phase=t*(5+id%2)*pi-a*1.9+id*.7+np.sign(u)*.38
edge=(sin(pi*t)**.61)*(.66+.33*sin(phase)**2+.055*sin(phase*2.1))*(.82+.28*t)
mask=(a<edge+.012*noise(90,90)) & (t>.012) & (t<.988)
rib=exp(-(u*61)**2)
vein=exp(-(sin(phase-1.37)*15)**2)
l=.67+.3*t+.11*np.sign(u)+.23*noise(22,28)+.1*noise(250,250)+.09*cos(phase*2)
l+=.45*exp(-((edge-a)*48)**2)+.48*rib+.26*vein+.09*exp(-(sin(phase*5)*5)**2)
color=np.array([[1,.714,.095],[.77,.845,.076],[.37,.64,.059],[.18,.44,.066]])[id.astype(int)]
write('Canopy',l[:,:,None]*color+(.25*rib+.09*vein)[:,:,None],mask)

