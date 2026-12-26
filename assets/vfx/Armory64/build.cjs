const fs=require('fs'),z=require('zlib'),{sin,cos,PI,exp,abs,max,min,round,sqrt}=Math
const u=n=>{let b=Buffer.alloc(4);b.writeUInt32BE(n>>>0);return b}
function chunk(k,...d){let b=Buffer.concat([Buffer.from(k),...d]);return Buffer.concat([u(b.length-4),b,u(z.crc32(b))])}
const names='- - Moonfang Gale Dusk Sunfire Tidal Frostfang Rime Storm Rift Dragon Phoenix Astral Seraph Glacial'.split(' ')
const colors='- - 79baff 32eacc 9830ff ff6709 22c5ef 55baff 83cdff 428aff b729ff ff3306 ff6408 4d83ff 21ff85 23baff'.split(' ')
const T=2*PI,G=x=>exp(-x*x)
for(let id=2;id<=15;id++){
let rgb=colors[id].match(/../g).map(c=>parseInt(c,16)),out=Buffer.alloc(8193*2048),frames=new Set()
for(let f=0;f<64;f++){
let t=f*T/64,A=new Float32Array(65536),seed=317*id,rand=()=>((seed=seed*16807%2147483647)/2147483647)
function dot(x,y,r,s){
 let d=1.9*r
 for(let j=max(6,Math.ceil(y-d));j<=min(249,y+d);j++)for(let i=max(6,Math.ceil(x-d));i<=min(249,x+d);i++)
 A[j*256+i]+=s*exp(-((x-i)**2+(y-j)**2)/(r*r))
}
function line(x,y,X,Y,s,w=1){
 let n=Math.ceil(Math.hypot(X-x,Y-y))
 for(let i=0;i<n;i++){let a=x+(X-x)*i/n,b=y+(Y-y)*i/n;dot(a,b,w,s*.72);dot(a,b,w*4,s*.055)}
}
function star(x,y,r,s){dot(x,y,r,s*.33);for(let k=0;k<4;k++)line(x,y,x+r*cos(k*PI/2),y+r*sin(k*PI/2),s)}
if(id===13||id===5){
 let axe=id===5
 dot(128,128,26,1+.45*cos(t*3));star(128,128,15,1)
 for(let k=0;k<7;k++)for(let j=0;j<400;j++){
 let a=j*T/400,r=(axe?88:96)+k*1.7+3*sin(5*a-3*t+k*.43),s=axe?max(0,abs(cos(a))-.42)**2*2:.42
 let x=128+r*cos(a),y=128+r*sin(a)
 dot(x,y,1.2,s*(.5+.5*sin(4*a-3*t+k*.34))**3);if(j%4===0)dot(x,y,7,s*.12)
 }
 if(!axe)for(let i=0;i<6;i++){let a=t+i*T/6;star(128+104*cos(a),128+104*sin(a),6+4*sin(t*5+i),1.7)}
}else if(id===9||id===10){
 let hammer=id===9
 dot(128,hammer?128:218,18,1)
 for(let k=0;k<7;k++){
 let side=k%2?1:-1,x=128,y=hammer?128:222,amp=.08+1.5*(.5+.5*sin(t*7+k*4))**5
 for(let j=1;j<=42;j++){
 let h=j/42,b=sin(h*PI),noise=sin(j*37+k+4*t)+.5*sin(j*17+k*5-11*t)
 let X=128+side*(hammer?105*h:b*(14+k*4+11*sin(h*11+t*2+k))+h*10)+(hammer?2:5)*noise
 let Y=hammer?128+b*(41*sin(k*7+2)+17*sin(h*10+k+t))+6*noise:222-192*h
 line(x,y,X,Y,amp*(1-h**5),.88)
 if(j%11===0)line(X,Y,X+12*side,Y+noise*17,amp*.46,.7)
 x=X;y=Y
 }
 }
}else{
 let ice=[7,8,15].includes(id),fire=id===11||id===12
 let R=({2:30,3:17,4:28,6:33,7:33,8:24,11:32,12:20,14:26,15:32})[id]
 for(let k=0;k<7;k++)for(let j=0;j<212;j++){
 let h=j/212,y=234-j,p=h*(id===6?7:id===3?14:10+k*.6)-t*(k<4?2:3)+k*.37+sin(h*17-2*t+k*.2)*.43
 let x=128+(R+k*1.4)*sin(p)*(1-.52*h**4)+3*sin(35*h-3*t+k)
 if(fire)x=128+(k%2?1:-1)*(R+6*sin(p*2)+3*sin(45*h-4*t+k))*(1-h**4)
 let s=sin(h*PI)**.67*(.52+.48*cos(p+k*.55))**2
 if(id===6)s*=1.4
 dot(x,y,1.3,s*(ice?.11:.31));if(j%3===0)dot(x,y,6+k*.8,s*(ice?.09:.12))
 if(k===0)dot(128,y,ice?13:8,(id===4?.105:.041)*sin(h*PI))
 }
 if(id===14||id===4||id===15)star(128,225,10,.95+.4*sin(4*t))
}
for(let k=0;k<74;k++){
 let h=(rand()+f/64*(1+(k%2)))%1,a=rand(),b=rand(),s=sin(PI*h)**2*(.2+1.9*b),side=k%2?1:-1
 let x=128+side*(16+a*42+7*sin(h*6+k)),y=234-h*210
 if([5,9,13].includes(id)){x=128+(60+51*h)*cos(T*a);y=128+(id===9?69:109)*h*sin(T*a)}
 dot(x,y,.55+b*.85,s);dot(x,y,3,.12*s)
 if(k<9&&[7,15].includes(id))for(let n=0;n<6;n++)line(x,y,x+5*cos(n*T/6+t),y+5*sin(n*T/6+t),s*.6,.63)
 if(k<6&&id===2)for(let n=0;n<30;n++){let p=n*.14+t;dot(x+6*cos(p),y+6*sin(p),1.65,s*.46*sin(n*PI/30))}
 if(k<13&&id===6)for(let n=0;n<20;n++)dot(x+3*cos(n*T/20),y+3*sin(n*T/20),.73,s*.48)
 if(k<15&&[8,11,12,14].includes(id))line(x,y,x+side*2,y-5,s*.72,id===14?1.5:.79)
}
for(let j=0;j<256;j++)for(let i=0;i<256;i++){
 let v=A[j*256+i]*min(1,i/16,j/16,(255-i)/16,(255-j)/16)
 if(v<.002)continue
 let n=((f>>3)*256+j)*8193+1+((f%8)*256+i)*4
 for(let c=0;c<3;c++)out[n+c]=rgb[c]+(255-rgb[c])*(1-exp(-v*v*.48))
 out[n+3]=round(255*(1-exp(-v*1.35)))
}
frames.add(z.crc32(Buffer.from(A.buffer)))
}
if(frames.size!==64)throw Error('duplicate')
fs.writeFileSync(names[id]+'.png',Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',u(2048),u(2048),Buffer.from([8,6,0,0,0])),chunk('IDAT',z.deflateSync(out)),chunk('IEND')]))
console.log(names[id])
}
