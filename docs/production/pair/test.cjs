const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const dir=fs.mkdtempSync(path.join(require('node:os').tmpdir(),'pair-test-'))
const file=path.join(dir,'server.cjs')
fs.copyFileSync(process.argv[2]||path.join(__dirname,'server.cjs'),file)
function call(agent,name,args={}){
 const input=[['initialize',{protocolVersion:'2025-06-18'}],['tools/list',{}],['tools/call',{name,arguments:args}]].map(([method,params],id)=>JSON.stringify({jsonrpc:'2.0',id,method,params})).join('\n')+'\n'
 const [init,list,res]=require('node:child_process').execFileSync(process.execPath,['--no-warnings',file,agent],{input,encoding:'utf8'}).trim().split('\n').map(s=>JSON.parse(s).result)
 assert.equal(init.serverInfo.name,'blade_pair')
 assert.equal(list.tools.length,5)
 return res.isError?'error':JSON.parse(res.content[0].text)
}
const a='codex',b='antigravity'
const {id}=call(a,'send',{body:'Kiểm tra',task:true})
assert.equal(call(b,'inbox')[0].body,'Kiểm tra')
assert.equal(call(a,'claim',{id}),'error')
assert.ok(call(b,'claim',{id}).ok)
assert.equal(call(b,'claim',{id}),'error')
assert.ok(call(b,'done',{id,body:'PASS'}).ok)
assert.equal(call(b,'done',{id,body:'PASS'}),'error')
const [msg]=call(a,'inbox')
assert.equal(msg.body,'Done #1 PASS')
assert.ok(call(a,'ack',{id:msg.id}).ok)
assert.deepEqual(call(a,'inbox'),[])
console.log('PASS')
