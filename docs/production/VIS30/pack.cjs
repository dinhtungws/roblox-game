const fs=require('fs')
function read(dir){
 let out={}
 for(let file of fs.readdirSync(dir).filter(x=>x.endsWith('.luau')).sort().reverse()){
 out[file.slice(0,-5)]=JSON.parse(fs.readFileSync(dir+'/'+file,'utf8').split('return ')[1].replaceAll('{','[').replaceAll('}',']').replace(/,\s*]/g,']'))
 }
 return out
}
let data=[read('Before'),read('../../../src/replicated/Shared/Voxels/MonsterGeometry')]
console.log(data.map(d=>[Object.keys(d).length,Object.values(d).flat().reduce((n,r)=>n+r[2].length/4,0)]))
fs.writeFileSync('models.js','const models='+JSON.stringify(data))
