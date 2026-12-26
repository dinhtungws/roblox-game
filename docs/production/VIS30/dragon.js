function dragon(){
const rows=[],ice=0xe5eeff,white=0xfffaff,shade=0xb2b8fc,cyan=0x32ffff,ink=0x11133d
function box(x,y,z,a,b,c,h,r=0){
let v=[],f=[]
for(let i=0;i<8;i++){let X=(i&1?1:-1)*a/2,Y=(i&2?1:-1)*b/2;v.push(x+X*Math.cos(r)-Y*Math.sin(r),y+X*Math.sin(r)+Y*Math.cos(r),z+(i&4?1:-1)*c/2)}
for(let [i,j,k,l] of [[1,3,4,2],[5,6,8,7],[1,2,6,5],[3,7,8,4],[1,5,7,3],[2,4,8,6]])f.push(h,i,j,k,h,i,k,l)
rows.push(['Ref',v,f])}
box(0,1.22,0,2.35,1.68,3.5,ice)
box(0,1.12,-1.52,2,1.36,.86,shade)
box(0,2.52,-1.69,2.25,1.46,1.7,white)
box(0,2.07,-2.56,1.28,.58,.68,ice)
box(0,1.78,-2.52,1.12,.18,.56,shade)
box(0,3.25,-1.56,1.72,.23,1.45,ice)
for(let s of [-1,1]){
box(.29*s,2.15,-2.91,.075,.13,.03,ink)
box(.65*s,2.55,-2.57,.69,.64,.17,ink)
box(.61*s,2.54,-2.67,.4,.48,.05,cyan)
box(.58*s,2.54,-2.71,.25,.42,.05,ink)
box(.64*s,2.64,-2.75,.07,.08,.04,white)
for(let i=0;i<6;i++)box(s*(.8+.085*i),3.16+i*.21,-1.39+i*.09,.48-.04*i,.26,.55-i*.05,i>3?cyan:i%2?white:shade,-s*.17)
for(let z of [-1.27,1.24]){
box(1.32*s,1.12,z,.83,1.43,1,ice)
box(1.32*s,.55,z,.86,.17,1.04,cyan)
box(1.32*s,.28,z-.12,.96,.49,1.29,white)
for(let k=-1;k<=1;k++)box(1.32*s+k*.31,.14,z-.83,.19,.28,.34,ink)}
for(let i=0;i<22;i++){
let x=1.11+i*.279,y=i<7?2.01+i*.481:i<15?5.35+(i-7)*.09:5.97-(i-15)*.211
let depth=(.4+Math.sin(i/22*Math.PI)*2.53)*(1-.33*(i%4)/4)
let z=.05+i*.052
let colors=[0x5844ec,0x9228ff,0xef5dff,0x378efe,0x3ceaff]
for(let j=0;j<4;j++)box(x*s,y-depth*(j+.5)/4,z+j*.08,.34,depth*.25+.05,.29,colors[(Math.floor(i/3)+j)%5])
box(x*s,y,z-.2,.42,.52-i*.012,.54,white,s*(i<7?1.03:i<15?.29:-.64))
if(i%3===1)box(x*s,y-depth*.76,z-.25,.14,.14,.14,cyan,.78)
}}
for(let i=0;i<13;i++)box(Math.sin(i*.19)*i*.12,1.32+.33*Math.sin(i*.58),1.72+i*.24,1.03-i*.065,.85-i*.05,.44,i>10?cyan:ice)
return rows}
