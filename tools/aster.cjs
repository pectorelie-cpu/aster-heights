const fs=require('node:fs'),path=require('node:path'),cp=require('node:child_process'),crypto=require('node:crypto')
const root=path.resolve(__dirname,'..')
process.chdir(root)
function check(ok,msg){if(!ok)throw Error(msg)}
function run(cmd,args,out=false){
 const r=cp.spawnSync(cmd,args,{encoding:'utf8',stdio:out?'pipe':'inherit',windowsHide:true})
 check(r.status===0,r.error?.message||r.stderr||cmd+' failed')
 return (r.stdout||'').trim()
}
const git=(...args)=>run('git',args,true)
const main=path.dirname(path.resolve(git('rev-parse','--git-common-dir')))
const rojo781=path.join(process.env.USERPROFILE,'.aftman/tool-storage/rojo-rbx/rojo/7.8.1/rojo.exe')
const rojo770=path.join(process.env.USERPROFILE,'.aftman/tool-storage/rojo-rbx/rojo/7.7.0-rc.1/rojo.exe')
const rojo=fs.existsSync(rojo781)?rojo781:rojo770
const gh=path.join(process.env.LOCALAPPDATA,'AsterDev/gh/bin/gh.exe')
const remote=()=>git('remote').split('\n').includes('origin')
function clean(){check(!git('status','--porcelain'),'Uncommitted changes. Inspect git status.')}
function primary(){check(root===main && git('branch','--show-current')==='main','Run in primary main checkout only')}
function privateOrigin(){
 const match=git('remote','get-url','origin').match(/^https:\/\/github\.com\/([\w.-]+\/[\w.-]+?)(?:\.git)?$/)
 check(match && git('remote','get-url','--push','origin')===match[0],'Unexpected origin')
 check(run(gh,['repo','view',match[1],'--json','visibility','-q','.visibility'],true)==='PRIVATE','Private repository required')
}
function fetchMain(){
 if(!remote())return
 privateOrigin()
 git('fetch','origin')
 git('merge-base','--is-ancestor','origin/main','main')
}
function prepare(dir){
 const hashes={'luau.exe':'74500071f0c2f02e199fefc4b48472bb7e83b9fe7d9b7059dff68b2098559189','luau-compile.exe':'3cee501c9ce6f2f08253194de624521d42e14545a2dee9aac51eac05527a7da7'}
 for(const [name,hash] of Object.entries(hashes)){
  let dest=path.join(dir,'tools',name)
  if(!fs.existsSync(dest))fs.copyFileSync(path.join(main,'tools',name),dest,fs.constants.COPYFILE_EXCL)
  check(crypto.createHash('sha256').update(fs.readFileSync(dest)).digest('hex')===hash,'Check Luau toolchain '+name)
 }
}
function mapping(){
 const nodes={}
 function visit(node,key){
  check(node.$ignoreUnknownInstances===true && !node.$properties,'Unsafe mapping '+key)
  if(node.$path){
   check(/^Heights\/[\w.-]+\.lua$/.test(node.$path),'Unexpected path')
   nodes[key]=node.$path
  }
  for(const [name,value] of Object.entries(node))if(!name.startsWith('$'))visit(value,key?key+'.'+name:name)
 }
 const project=require('../live.project.json')
 check(JSON.stringify(project.servePlaceIds)==='[136325499654443]','Wrong live place')
 const tree=project.tree
 check(Object.keys(tree).filter(k=>!k.startsWith('$')).every(k=>['ReplicatedStorage','ServerScriptService','StarterPlayer'].includes(k)),'Unexpected service')
 visit(tree,'')
 check(Object.keys(nodes).length===38 && new Set(Object.values(nodes)).size===38,'Review managed scripts')
 return nodes
}
function test(){
 prepare(root)
 const nodes=mapping()
 run('tools/luau-compile.exe',['--null',...Object.values(nodes)])
 for(const file of fs.readdirSync('Heights').filter(x=>x.endsWith('.cjs')))run(process.execPath,['Heights/'+file])
}
function decodeMsgpack(buf){
 let pos=0
 const view=new DataView(buf.buffer,buf.byteOffset,buf.byteLength)
 const readStr=n=>{const s=buf.subarray(pos,pos+n).toString('utf8');pos+=n;return s}
 const readBin=n=>{const b=buf.subarray(pos,pos+n);pos+=n;return b}
 const readArr=n=>{const a=new Array(n);for(let i=0;i<n;i++)a[i]=dec();return a}
 const readMap=n=>{const o={};for(let i=0;i<n;i++){const k=dec();o[k]=dec()}return o}
 function dec(){
  const b=buf[pos++]
  if(b<=0x7f)return b
  if(b>=0xe0)return b-0x100
  if((b&0xe0)===0xa0)return readStr(b&0x1f)
  if((b&0xf0)===0x90)return readArr(b&0x0f)
  if((b&0xf0)===0x80)return readMap(b&0x0f)
  if(b===0xc0)return null
  if(b===0xc2)return false
  if(b===0xc3)return true
  if(b===0xc4)return readBin(buf[pos++])
  if(b===0xc5){const n=view.getUint16(pos);pos+=2;return readBin(n)}
  if(b===0xc6){const n=view.getUint32(pos);pos+=4;return readBin(n)}
  if(b===0xca){const v=view.getFloat32(pos);pos+=4;return v}
  if(b===0xcb){const v=view.getFloat64(pos);pos+=8;return v}
  if(b===0xcc)return buf[pos++]
  if(b===0xcd){const v=view.getUint16(pos);pos+=2;return v}
  if(b===0xce){const v=view.getUint32(pos);pos+=4;return v}
  if(b===0xcf){const v=Number(view.getBigUint64(pos));pos+=8;return v}
  if(b===0xd0){const v=view.getInt8(pos);pos+=1;return v}
  if(b===0xd1){const v=view.getInt16(pos);pos+=2;return v}
  if(b===0xd2){const v=view.getInt32(pos);pos+=4;return v}
  if(b===0xd3){const v=Number(view.getBigInt64(pos));pos+=8;return v}
  if(b===0xd9)return readStr(buf[pos++])
  if(b===0xda){const n=view.getUint16(pos);pos+=2;return readStr(n)}
  if(b===0xdb){const n=view.getUint32(pos);pos+=4;return readStr(n)}
  if(b===0xdc){const n=view.getUint16(pos);pos+=2;return readArr(n)}
  if(b===0xdd){const n=view.getUint32(pos);pos+=4;return readArr(n)}
  if(b===0xde){const n=view.getUint16(pos);pos+=2;return readMap(n)}
  if(b===0xdf){const n=view.getUint32(pos);pos+=4;return readMap(n)}
  throw Error('Unsupported msgpack byte 0x'+b.toString(16)+' at '+(pos-1))
 }
 return dec()
}
async function audit(){
 const read=async s=>{
  const r=await fetch('http://127.0.0.1:34872/api/'+s,{signal:AbortSignal.timeout(3000)})
  check(r.ok,'Rojo unavailable')
  const ct=r.headers.get('content-type')||''
  if(ct.includes('msgpack'))return decodeMsgpack(Buffer.from(await r.arrayBuffer()))
  return r.json()
 }
 const info=await read('rojo')
 check(info.protocolVersion===5 && info.projectName==='Aster Live','Other Rojo server detected')
 const {instances}=await read('read/'+info.rootInstanceId)
 const nodes=mapping()
 function visit(id,key){
  let n=instances[id]
  check(n.Metadata?.ignoreUnknownInstances,'Unsafe node '+key)
  if(n.Properties?.Source){
   let raw=n.Properties.Source
   let src=typeof raw==='string'?raw:(raw.String??'')
   const norm=s=>s.replace(/^\uFEFF/,'').replaceAll('\r','')
   check(nodes[key]&&norm(src)===norm(fs.readFileSync(nodes[key],'utf8')),'Drift '+key)
   delete nodes[key]
  }
  for(let child of n.Children||[])visit(child,(key?key+'.':'')+instances[child].Name)
 }
 visit(info.rootInstanceId,'')
 check(!Object.keys(nodes).length,'Missing scripts')
 console.log('Aster Live verified: 38 matching sources, unknown children preserved.')
}
async function cli(){
 const [cmd,name]=process.argv.slice(2)
 if(cmd==='test')return test()
 if(cmd==='audit')return audit()
 if(cmd==='serve'){
  primary();mapping()
  try{return await audit()}catch(e){if(e.cause?.code!=='ECONNREFUSED')throw e}
  clean()
  check(fs.existsSync(rojo),'Install matching Rojo 7.8.1 or 7.7.0-rc.1 first')
  return run(rojo,['serve','live.project.json','--address','127.0.0.1','--port','34872'])
 }
 if(cmd==='github'){
  primary();clean();test()
  if(!remote()){
   const owner=run(gh,['api','user','--jq','.login'],true)
   run(gh,['repo','create',owner+'/aster-heights','--private','--source=.','--remote=origin'])
  }
  privateOrigin()
  git('config','--local','--replace-all','credential.https://github.com.helper','')
  git('config','--local','--add','credential.https://github.com.helper','!"'+gh.replaceAll('\\','/')+'" auth git-credential')
  run('git',['push','-u','origin','main','--tags'])
  return
 }
 if(cmd==='publish'){
  const branch=git('branch','--show-current')
  check(/^ai\/[\w-]+$/.test(branch),'Agent branch only')
  clean();test();privateOrigin();run('git',['push','-u','origin',branch]);return
 }
 primary();clean()
 check(name&&/^[a-z0-9][a-z0-9-]{1,48}$/.test(name),'Use a unique lower-case task name')
 const dir=path.join(path.dirname(main),'Aster-tasks',name),branch='ai/'+name
 if(cmd==='begin'){
  let base='main'
  if(remote()){
   privateOrigin();git('fetch','origin')
   if(git('rev-list','--count','main..origin/main')!=='0'){
    git('merge-base','--is-ancestor','main','origin/main')
    base='origin/main'
   }
  }
  run('git',['worktree','list'])
  run('git',['worktree','add','-b',branch,dir,base]);prepare(dir)
  console.log(dir);return
 }
 if(cmd==='integrate'){
  fetchMain()
  check(git('-C',dir,'branch','--show-current')===branch&&!git('-C',dir,'status','--porcelain'),'Check task worktree')
  const target=git('rev-parse',branch)
  git('merge-base','--is-ancestor','main',target)
  git('diff','--check','main',target)
  run(process.execPath,[path.join(dir,'tools/aster.cjs'),'test'])
  clean()
  run('git',['merge','--ff-only',target])
  if(remote())run('git',['push','origin','main'])
  return
 }
 throw Error('Unknown command')
}
cli().catch(e=>{console.error(e.message,e.cause?.code||'');process.exitCode=1})
