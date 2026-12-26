const fs=require('fs'),z=require('zlib'),{sin,cos,exp,PI,abs,min,max}=Math
const u=n=>{let b=Buffer.alloc(4);b.writeUInt32BE(n>>>0);return b}
function chunk(k,...d){let b=Buffer.concat([Buffer.from(k),...d]);return Buffer.concat([u(b.length-4),b,u(z.crc32(b))])}
function png(file,w,h,b){fs.writeFileSync(file+'.png',Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',u(w),u(h),Buffer.from([8,6,0,0,0])),chunk('IDAT',z.deflateSync(b)),chunk('IEND')]))}
let big=Buffer.alloc(8193*2048),small=Buffer.alloc(4097*1024),tau=PI*2,g=x=>exp(-x*x),sat=x=>min(1,max(0,x)),seed=937,rnd=()=>((seed=seed*16807%2147483647)/2147483647)
let sparks=Array.from({length:108},()=>[rnd(),rnd(),rnd(),rnd(),rnd(),rnd()])
let power=[]
for(let f=0;f<64;f++){
 let t=tau*f/64,heat=(.5-.5*cos(t+.45))**1.3,A=new Float32Array(65536)
 for(let y=8;y<248;y++){
 let h=(238-y)/220,mask=sat(h*18)*sat((1-h)*9),r=1-.42*h**4
 for(let i=31;i<225;i++){
 let x=i-128,a=.26*g(x/16)+.12*g(x/29)*heat
 let d=x+3.5+1.7*sin(h*40-3*t+sin(h*27-2*t))+1.1*sin(h*77-5*t)
 a+=(.55+.32*sin(h*17-2*t))*(g(d/1.05)+.6*g(d/4))
 A[y*256+i]=a*mask
 }
 for(let k=0;k<6;k++){
 let p=h*(12+k*1.21)-t*(2+k%3)+k*4.3+.55*sin(11*h-t*2+k)+.17*sin(47*h-t*5+k*3)
 let radius=r*(11+1.3*k+heat*(5+k)+4*sin(h*13-t*2+k))
 let mid=radius*sin(p)+3*sin(h*31-t*3+k)
 let w=1.5+2*(1+sin(h*27-t*4+k*5)),b=mask*(k<2?.94:.18+heat*.23)*(.025+.975*(.5+.5*cos(p-.85))**3)*(.15+.85*(.5+.5*sin(h*12-t*2+k*3)))
 for(let i=40;i<216;i++){
 let x=i-128-mid
 A[y*256+i]+=b*(1.05*g(x/1.18)+.84*g(x/w)+.44*g(x/9)+.4*g((x+2*sin(p*2))/1.35))
 }
 }
 }
 for(let [a,b,c,d,e,l] of sparks){
 let q=(a+f/64*(1+Math.floor(c*3)))%1,Y=231-b*169-q*54,X=128+(d>.5?1:-1)*(9+q*(12+54*e))+4*sin(q*6+b*79)
 let gain=sin(q*PI)**2*(l<.32?1:heat**2)*(.55+3*e)*sat((Y-9)/20)
 for(let j=max(6,Math.floor(Y)-6);j<min(250,Y+7);j++)for(let i=Math.floor(X)-6;i<X+7;i++){
 let dy=j-Y,dx=i-X+dy*(d-.5)
 A[j*256+i]+=gain*(g(dx/(.38+.35*l))*g(dy/(.52+1.26*e))+.12*g(dx/2.2)*g(dy/2.7))
 }
 }
 let sum=0
 for(let j=0;j<256;j++)for(let i=0;i<256;i++){
 let a=A[j*256+i],alpha=Math.round(255*(1-exp(-a*1.4)))
 if(!alpha)continue
 if(min(i,j,255-i,255-j)<5)throw Error('edge')
 let col=[255,100+145*(1-exp(-a*1.2)),25+181*(1-exp(-a*.72)),alpha]
 big.set(col,(j+256*(f>>3))*8193+1+(i+256*(f%8))*4)
 if(f%4===0)small.set(col,(j+256*(f>>4))*4097+1+(i+256*((f>>2)%4))*4)
 sum+=alpha
 }
 power.push(sum)
}
console.log(power[0],power[63],Math.max(...power))
png('Solar64',2048,2048,big);png('Solar16',1024,1024,small)
let W=240,H=420,word=n=>[n&255,n>>8],buf=[],put=(...a)=>buf.push(Buffer.from(a))
buf.push(Buffer.from('GIF89a'));put(...word(W),...word(H),247,0,0)
for(let i=0;i<256;i++){
 let v=i%64/63,b=i>>6
 put(16+239*sat(v*1.36),20+224*v**(1.32-.18*b),24+170*v**(2.7-.31*b))
}
put(33,255,11,...Buffer.from('NETSCAPE2.0'),3,1,0,0,0)
for(let f=0;f<64;f++){
 let data=[],sample=Buffer.alloc((W*4+1)*H)
 for(let j=0;j<H;j++)for(let i=0;i<W;i++){
 let x=i-104+.29*(j-278),y=278-j+.29*(i-104),h=y/263
 let blade=x+9*sin(PI*h),w=9.6*min(1,Math.sqrt(max(0,(1-h)*8))),v=0
 if(y>=0&&y<263&&abs(blade)<w)v=blade<0?.62+.32*(-blade/w):.16+.19*(blade/w)+.36*(blade>w-1.5)
 if(y<0&&y>-117&&abs(x)<9)v=.08+.18*(abs(sin(.25*y+x*.32))**7)+.12*g(x/6)
 if((x/30)**2+((y+6)/7)**2<1)v=.28+.29*g((y+4)/2)+.12*sin(x*.4)
 if(abs(x)<10&&(abs(y+116)<4||abs(y+14)<3||abs(y-2)<5))v=.42+.28*cos(x*.24)
 let a=Math.round(128+blade*.81),b=Math.round(238-y*.837),n=(b+256*(f>>3))*8193+1+(a+256*(f%8))*4
 let k=a>=0&&a<256&&b>=0&&b<256?big[n+3]/255:0
 let level=sat(v+k*(.52+.43*(big[n+1]||0)/255)*(1-v*.72)),tone=k>.45?2:k>.15?1:0
 data.push(tone*64+Math.round(63*level))
 let l=Math.round(63*level)/63
 sample.set([16+239*sat(l*1.36),20+224*l**(1.32-.18*tone),24+170*l**(2.7-.31*tone),255],j*(W*4+1)+1+4*i)
 }
 if(f===32)png('Sample',W,H,sample)
 put(33,249,4,4,5,0,0,0,44,0,0,0,0,...word(W),...word(H),0,8)
 let codes=[],dict=new Map(),next=258,bits=0,acc=0,width=9
 function emit(n){acc|=n<<bits;bits+=width;while(bits>=8){codes.push(acc&255);acc>>>=8;bits-=8}}
 emit(256);let p=data[0]
 for(let i=1;i<data.length;i++){
 let c=data[i],key=p*256+c
 if(dict.has(key)){p=dict.get(key);continue}
 emit(p);if(next===1<<width)width++
 dict.set(key,next++);p=c
 if(next===4095){emit(256);dict.clear();width=9;next=258}
 }
 emit(p);emit(257);if(bits)codes.push(acc)
 for(let i=0;i<codes.length;i+=255)put(min(255,codes.length-i),...codes.slice(i,i+255))
 put(0)
}
put(59);fs.writeFileSync('Preview.gif',Buffer.concat(buf))

