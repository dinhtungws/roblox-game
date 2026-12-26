const fs=require('fs'),z=require('zlib'),{sin,cos,exp,abs,pow,PI}=Math
const u=n=>{let b=Buffer.alloc(4);b.writeUInt32BE(n>>>0);return b}
function chunk(k,...d){let b=Buffer.concat([Buffer.from(k),...d]);return Buffer.concat([u(b.length-4),b,u(z.crc32(b))])}
let out=Buffer.alloc(4097*1024), tau=2*PI,g=x=>exp(-x*x)
for(let f=0;f<16;f++){
 let t=f*tau/16
 for(let j=0;j<256;j++){
 let h=(236-j)/216, envelope=sin(PI*h)**.8
 if(!(h>0&&h<1))continue
 for(let i=5;i<251;i++){
 let x=i-128, a=.17*g(x/28)*envelope
 for(let k=0;k<7;k++){
 let p=h*(12+k*1.3)-t*(1+k%2)+k*4.12
 let r=sin(p*.5+t*.5*(1+k%2)+k)*6+10+k*3
 let d=x-r*sin(p)-4*sin(2*p+h*9)-6*sin(h*9-t)
 let w=(1.2+4*(1-h))*(1+.56*cos(p+h*4))
 let b=envelope*(.51+.44*cos(p+h*6+k))*(k<3?1:.46)
 a+=b*(.92*g(d/w)+.47*g((d-w)/1.1)+.32*g(d/(w+9)))
 }
 for(let k=0;k<27;k++){
 let q=(f/16+k*.618034)%1,dy=j-(221-188*q+12*sin(k*82))
 if(abs(dy)>12)continue
 let dx=x-((k%2?1:-1)*(14+(21+44*abs(sin(k*32)))*q)+7*sin(k+q*6))+.28*dy*sin(k)
 a+=sin(q*PI)**2*(2.7*g(dx/.85)*g(dy/(1.2+k%3))+.28*g(dx/3)*g(dy/4))
 }
 let n=(j+256*(f>>2))*4097+1+(i+256*(f%4))*4
 out[n]=255;out[n+1]=78+166*(1-exp(-a*1.35));out[n+2]=12+189*(1-exp(-a*a*.42));out[n+3]=Math.round(255*(1-exp(-a*1.55)))
 }
 }
}
fs.writeFileSync('VFX_Solar_Wisp_01.png',Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',u(1024),u(1024),Buffer.from([8,6,0,0,0])),chunk('IDAT',z.deflateSync(out)),chunk('IEND')]))
let diffs=[]
for(let f=0;f<16;f++){
 let delta=0
 for(let j=0;j<256;j++)for(let i=0;i<256;i++){
 let alpha=k=>out[(j+256*(k>>2))*4097+4+(i+256*(k%4))*4]
 if(Math.min(i,j,255-i,255-j)<5&&alpha(f))throw Error('border')
 delta+=abs(alpha(f)-alpha((f+1)%16))
 }
 diffs.push(delta)
}
console.log(diffs)
let sample=Buffer.alloc(769*256)
for(let j=0;j<256;j++)for(let i=0;i<256;i++){
 let n=j*4097+i*4+1,a=out[n+3]/255
 for(let c=0;c<3;c++)sample[j*769+i*3+1+c]=out[n+c]*a+[17,21,28][c]*(1-a)
}
fs.writeFileSync('sample.png',Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',u(256),u(256),Buffer.from([8,2,0,0,0])),chunk('IDAT',z.deflateSync(sample)),chunk('IEND')]))
