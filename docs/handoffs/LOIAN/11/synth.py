"""Loi An • score and foley. Deterministic NumPy synthesis, no samples or imports from game audio."""
from pathlib import Path
import wave, csv, math
import numpy as np

S = 48000
N = 18 * S
TAU = math.tau
rng = np.random.default_rng(9781)
here = Path(__file__).parent
mix = np.zeros((2,N),np.float32)
send = np.zeros_like(mix)
events = []
def mark(frame,name):
    events.append((frame, round(frame/30,6), frame*1600, name))
def time(d):
    return np.arange(round(S*d),dtype=np.float32)/S
def play(at,w,level,pan=0,wet=.22):
    a=round(at*S)
    n=min(len(w),N-a)
    if n<1:return
    for k,sgn in enumerate((-1,1)):
        gain=np.sqrt(1+sgn*np.clip(pan,-1,1))*level
        src=w[:n]*(gain if np.ndim(gain)==0 else gain[:n])
        mix[k,a:a+n]+=src
        send[k,a:a+n]+=src*wet
def bp(t,low,high):
    n=len(t)
    z=rng.standard_normal(n,dtype=np.float32)
    c=np.fft.rfft(z)
    f=np.arange(len(c),dtype=np.float32)*(S/n)
    c*=1/np.sqrt(1+(low/(f+1))**6)
    c*=1/np.sqrt(1+(f/high)**6)
    r=np.fft.irfft(c,n).astype(np.float32)
    return r/(np.std(r)+1.e-7)
def env(t,attack,release):
    return np.minimum(1,t/max(.00002,attack))*np.minimum(1,(t[-1]-t)/max(.00002,release))
def tail(t,decay,attack=.0008):
    return np.exp(-t/decay)*env(t,attack,.04*t[-1])
def chirp(t,f,h,fall):
    return np.sin(TAU*(t*f+h*fall*(1-np.exp(-t/fall))))
def pitched_noise(at,d,lo,hi,amp,pan=0,decay=.09,wet=.18):
    t=time(d)
    play(at,bp(t,lo,hi)*tail(t,decay,.001),amp,pan,wet)
def slam(at,amp=1,pitch=1,pan=0):
    t=time(.78)
    sub=chirp(t,50*pitch,152*pitch,.031)*tail(t,.15,.001)
    drum=chirp(t,104*pitch,177,.022)*tail(t,.113)
    body=bp(t,90*pitch,285*pitch)*tail(t,.058)
    bite=bp(t,442,2400)*tail(t,.015,.0003)
    play(at,np.tanh(1.7*sub+.89*drum+.44*body+.4*bite),amp,pan,.19)
def metal(at,f,amp,sustain=.43,pan=0,wet=.33):
    t=time(sustain)
    out=np.zeros_like(t)
    for i,(mul,g) in enumerate(((1,1),(1.007,.47),(1.483,.42),(2.23,.38),(3.62,.27),(4.18,.18),(6.81,.13),(8.7,.07))):
        if f*mul>16000:break
        a=f*mul*rng.uniform(.998,1.002)
        out+=g*np.sin(TAU*(a*t+.09*np.sin(t*29+i))+i)*tail(t,sustain/(3+.45*i),.001)
    play(at,out,amp,pan,wet)
    pitched_noise(at,.061,1200,9000,amp*.65,pan,.01,.11)
def splash(at,p,amp=1):
    t=time(.51)
    play(at,(bp(t,650,6800)*.4+bp(t,120,1200))*tail(t,.085,.016),.065*amp,p,.14)
    for _ in range(12):
        length=rng.uniform(.009,.05)
        x=time(length)
        base=rng.uniform(1300,4200)
        play(at+rng.uniform(.018,.339),np.sin(TAU*(x*base+x*x*base*6))*tail(x,.007),rng.uniform(.002,.012)*amp,p+rng.uniform(-.25,.25))
def droplet(at,p=0,amp=1):
    t=time(.27)
    play(at,(chirp(t,1620,-980,.039)+.28*chirp(t,2600,-1210,.026))*tail(t,.035,.001),.115*amp,p,.6)
    pitched_noise(at,.081,320,1100,.06*amp,p,.014)
    pitched_noise(at+.09,.31,910,3500,.011*amp,p,.056)
def gust(at,length,amp,pan,pitch=1):
    t=time(length)
    x=t/length
    envelope=np.sin(math.pi*x)**2.2
    ground=bp(t,64*pitch,306*pitch)
    air=bp(t,390*pitch,1880*pitch)
    trail=bp(t,1840,8000)
    play(at,(.65*ground+.30*air*(1-.7*x)+.075*trail)*envelope,amp,np.linspace(-pan,pan,len(t),dtype=np.float32),.27)
    play(at,chirp(t,94*pitch,620*pitch,length*.27)*envelope,.32*amp,pan,.19)
def growl(at,d,p):
    t=time(d)
    x=t/d
    lfo=2*np.sin(TAU*t*7.36)+4*np.sin(TAU*t*4.77)
    fundamental=58+32*np.sin(math.pi*x)+lfo
    phase=np.cumsum(fundamental,dtype=np.float64)*(TAU/S)
    q=np.zeros_like(t)
    for k in range(1,17):
        form=np.exp(-((fundamental*k-410)/195)**2)+.27*np.exp(-((fundamental*k-900)/230)**2)
        q+=np.sin(phase*k+rng.uniform(0,TAU))*form*.62
    q+=.46*bp(t,180,1150)
    q+=np.sin(phase*.5)
    play(at,np.tanh(q*(1+.45*np.sin(phase*.36)))*np.sin(math.pi*x)**1.7,.088,p,.24)
def zap(at,p,amp=1,span=.33):
    t=time(span)
    x=t/span
    hiss=bp(t,820,7500)
    # Discharge channel refreshes irregularly behind the sharp leading crack.
    mod=np.maximum(0,bp(t,57,140))**1.4
    crack=np.tanh(1.6*hiss*mod)+.26*bp(t,380,2100)
    play(at,crack*tail(t,.084,.0002),amp*.127,p*(1-1.62*x),.19)
    for k in range(6):
        dt=rng.uniform(.009,.192) if k else 0
        local_pan=rng.uniform(-.75,.75)
        pitched_noise(at+dt,.054,390,4500,.126*amp*np.exp(-dt/.09),local_pan,.005,.27)
        if k%2==0:
            v=time(.058)
            play(at+dt,chirp(v,177,1600,.009)*tail(v,.013),.062*amp,local_pan,.14)
def slash(frame,i,p,pitch,gain):
    at=frame/30
    mark(frame,"Sword %d"%i)
    gust(at-.21,.295,.205*gain,p,pitch)
    # Scrape ending at actual blade contact
    t=time(.16)
    sweep=np.sin(TAU*(170*t+1250*t*t))*np.sin(t*math.pi/.16)**2
    play(at-.153,sweep,.036*gain,-p,.16)
    slam(at,.235*gain,pitch,p*.28)
    pitched_noise(at,.14,240,2600,.213*gain,p,.022)
    metal(at+.002,1075*pitch,.072*gain,.51,p)
    metal(at+.005,1780*pitch,.025*gain,.37,-p)
    mark(frame+1,"Lightning %d"%i)
    zap((frame+1)/30,p,gain)
    pitched_noise(at+.05,.54,49,195,.09*gain,-p*.2,.093,.24)
def gong(at,frequency,amp,d,pan):
    t=time(d)
    q=np.zeros_like(t)
    for mult,level in [(1,.8),(2.01,.26),(2.982,.18),(4.13,.065),(5.47,.032)]:
        q+=np.sin(TAU*frequency*mult*t+.14*np.sin(21*t))*level*tail(t,d/3.8,.004)
    play(at,q,amp,pan,.49)
def pad(start,end,notes,vol):
    t=time(end-start)
    for k,hz in enumerate(notes):
        q=np.zeros_like(t)
        for j in range(3):
            phase=TAU*hz*(1+(j-1)*.0047)*t+rng.uniform(0,TAU)+.16*np.sin(t*9+k)
            q+=(np.sin(phase)+.4*np.sin(2*phase)+.14*np.sin(3*phase)+.07*np.sin(4*phase))/3
        q+=.033*bp(t,hz*2,hz*6)
        play(start,q*env(t,.44,.93),vol*(-.08*k+1),(-1)**k*(.24+k*.085),.3)
def beat(at,vol):
    slam(at,vol,.81)
    pitched_noise(at,.61,61,127,vol*.44,.2,.134)

# Rain / air / steel wind (deliberately narrow low-mid stage; transients roam)
for side in [-.83,.83]:
    for i in range(7):
        t=time(3.6)
        q=(bp(t,71,310)*.010+bp(t,1300,6900)*.004)*env(t,.4,.48)
        play(i*3,q,1,side,.11)

# C minor shifting to Ab and F, suspending the top D over the approaching charge
pad(.0,3.84,[65.41,98,155.56,293.66],.065)
pad(2.83,6.07,[51.91,103.83,130.81,233.08],.077)
pad(5.46,8.54,[87.31,130.81,207.65,261.63],.085)
pad(7.93,11.72,[97.99,146.83,196,261.63],.069)
pad(10.79,14.46,[65.4,98,123.47,293.66],.073)
pad(14.85,18,[65.41,98,155.56,261.63,392],.071)
for t,f,g,d,p in [(.05,392,.06,2.32,.45),(.61,587.33,.045,1.77,-.33),(2.99,523.25,.04,1.65,.21),(4.43,392,.04,1.57,-.4),(6.49,415.3,.049,1.61,.32),(7.86,587.33,.054,2.34,-.34),(8.32,784,.034,1.49,.22),(10.24,261.63,.058,2.13,-.35),(11.34,392,.047,1.7,.5),(15.68,392,.065,2.14,-.34),(16.51,523.25,.042,1.49,.54),(17.33,784,.045,.67,.09)]:
    gong(t,f,g,d,p)
for at,vol in [(.13,.126),(.97,.085),(2.53,.076),(3.47,.1),(3.74,.067),(5.38,.093),(6.52,.088),(7.67,.111),(9.56,.11),(11.54,.061),(11.79,.076),(12.06,.065),(12.34,.084),(12.56,.093),(12.75,.086),(12.91,.093)]:
    beat(at,vol)

# Physical movement
mark(7,"Claw and water")
for n,p in [(7,.46),(19,.18),(26,-.17),(107,.25),(142,-.4),(162,-.2),(224,.1),(236,-.34),(365,.42),(375,.24),(384,.02)]:
    a=n/30
    slam(a,.106,1.52,p)
    splash(a+.018,p,.84)
growl(.32,1.08,.28)
mark(34,"Duck")
gust(.81,.57,.247,-.8,.9)
splash(1.195,-.46,.88)
slash(54,1,.58,1.15,1)
slash(84,2,-.66,.93,1.04)
splash(2.91,-.63,1.1)
growl(3.11,1.05,.16)
gust(3.88,.4,.16,-.58,.72)
mark(124,"Parry")
slam(124/30,.29,.76,-.16)
metal(124/30,686,.133,.86,-.3,.34)
metal(124/30+.003,1491,.047,.61,.32)
splash(4.17,-.52,1.51)
for i in range(12):
    pitched_noise(4.31+i*.031,.096,107,1370,.043,-.56,.022)
mark(148,"Missed lunge")
gust(4.68,.48,.21,-.54)
growl(4.7,.77,-.06)
slash(180,3,.58,.84,1.035)
splash(6.09,.48,1.37)
slash(213,4,-.62,1.37,.88)
mark(236,"Vault")
gust(7.74,.46,.14,.4,1.35)
gust(8.12,.49,.084,-.2,1.81)
mark(258,"Jaw snap")
slam(8.6,.102,1.83,.4)
pitched_noise(8.6,.12,393,1790,.108,.32,.027)
slash(270,5,.48,.76,1.32)
for i,p in enumerate([.74,-.65,.15]):
    zap(9.09+i*.062,p,.74)
    splash(9.15+i*.072,p,1.23)
pitched_noise(9.11,.99,35,157,.138,0,.338)
growl(9.24,.79,.22)
mark(318,"Grip")
pitched_noise(10.6,.18,221,1240,.047,-.39,.036)
metal(10.66,665,.027,.42,-.44)
mark(329,"Droplet")
droplet(329/30,-.37,.91)
growl(11.03,1.36,.32)
mark(365,"Charge")
t=time(1.11)
x=t/t[-1]
play(12.04,(bp(t,120,520)*.054+bp(t,1303,4900)*.025+chirp(t,744,-651,.86)*.028)*x**1.7*env(t,.1,.04),1,-.17)
for j in range(4):
    zap(12.34+j*.156,(-1)**j*.5,.22+j*.06,.15)
mark(391,"Launch")
gust(12.97,.27,.171,.88,1.33)
mark(396,"Cross")
metal(13.2,1332,.111,.61,.23,.085)
pitched_noise(13.2,.066,293,4700,.23,0,.013,.066)
slam(13.2,.211,1.3)
zap(397/30,.35,.73)
mark(404,"Skid")
splash(404/30,.54,.94)
mark(430,"Heel")
slam(430/30,.142,1.42,.53)
gust(13.83,.778,.094,-.52,1.67)
for i in range(5):
    pitched_noise(14.05+i*.092,.09,700,6830,.031,.68-i*.31,.039)
# printed latching click and single discharge
mark(436,"Drop out")
mark(442,"Latch")
metal(442/30,2251,.084,.135,-.24,.2)
mark(443,"Detonation")
a=443/30
slam(a,.34,.71,-.1)
pitched_noise(a,.23,321,6180,.24,-.14,.039)
for p in (-.68,.68):
    pitched_noise(a+.008,.91,197,1670,.155,p,.245,.39)
    pitched_noise(a+.023,1.86,65,227,.16,p,.529,.39)
for j in range(5):
    zap(a+j*.048,(-1)**j*.77,.75)
mark(446,"Pressure")
t=time(1.86)
play(446/30,(chirp(t,39,62,.122)+.59*chirp(t,78,124,.122))*tail(t,.51,.029),.28)
for i in range(27):
    x=rng.uniform(15.12,16.77)
    pitched_noise(x,.19,170,3700,.048*math.exp(-(x-15.12)/1.26),rng.uniform(-.88,.88),.013)
    if i%3==0:
        splash(x+.052,rng.uniform(-.85,.85),.29)
mark(523,"Spark becomes water")
droplet(523/30,.21,1.2)
gong(523/30,1046.5,.033,.56,.21)

# Diffuse after-reflections. Cross-channel delays, prefiltered; no feedback buildup.
for c in range(2):
    src=send[c]
    pad4=np.pad(src,(3,0))
    soft=.25*(pad4[0:N]+pad4[1:N+1]+pad4[2:N+2]+src)
    for j in range(38):
        dly=.027+.67*(j/37)**1.28+rng.uniform(0,.009)
        n=round(dly*S)
        mix[(c+j)%2,n:]+=soft[:-n]*rng.choice([1,-1])*.217*np.exp(-dly/.32)
del send,soft,pad4
# F436–F441 anticipation break
for t0,t1,lv0,lv1 in [(0,.12,0,1),(14.425,436/30,1,.025),(436/30,442/30,.025,.025),(17.76,18,1,0)]:
    i,j=round(t0*S),round(t1*S)
    mix[:,i:j]*=np.linspace(lv0,lv1,j-i,dtype=np.float32)
for chan in mix:
    chan-=np.mean(chan)
    np.tanh(1.56*chan,out=chan)
mix*=10**(-1.82/20)/np.max(np.abs(mix))
def db(x):return round(20*math.log10(max(x,1e-8)),3)
with wave.open(str(here/'LoiAn.wav'),'wb') as wav:
    wav.setparams((2,2,S,N,'NONE','NONE'))
    wav.writeframes(np.round(mix.T*32767).astype('<i2').tobytes())
with open(here/'Cues.csv','w',encoding='utf-8-sig',newline='') as f:
    w=csv.writer(f);w.writerow(['Frame','Seconds','Sample','Cue']);w.writerows(sorted(events))
print('Length',N/S,'peak',db(np.max(np.abs(mix))),'RMS',db(np.sqrt(np.mean(mix**2))),'dBFS')
print('F436–F441 quiet RMS',db(np.sqrt(np.mean(mix[:,436*1600:442*1600]**2))))

