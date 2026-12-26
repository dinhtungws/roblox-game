const fs=require('fs'),assert=require('assert')
const elements={}
const document={getElementById(id){return elements[id]??={value:'',open:false,showModal(){this.open=true},close(){this.open=false}}}}
const code=fs.readFileSync('Review.html','utf8').split('<script>')[1].split('</script>')[0]
eval(code+`
assert.equal(visible.length,31)
for(let i=0;i<31;i++){
 for(mode=0;mode<6;mode++){
  openModel(i)
  for(const match of (el('media').innerHTML+el('links').innerHTML).matchAll(/(?:href|src)="([^"]+)"/g))assert(fs.existsSync(match[1]),match[1])
 }
}
for(area=0;area<6;area++){filter();assert.equal(visible.length,[5,6,6,6,6,2][area])}
area=-1;el('search').value='wild_rabbit';filter();assert.equal(visible[0].name,'Bloom Golem')
console.log('PASS 31 entries, six views, filters, ID search and file paths')
`)
