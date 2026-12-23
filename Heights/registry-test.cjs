const fs=require("fs"),cp=require("child_process")
const load=n=>fs.readFileSync("Heights/"+n+".lua","utf8").replace(/^\uFEFF/,"")
const code=`
local catalog=(function()
${load("Origins")}
end)()
local function require(_)return catalog end
local handler
local Instance={new=function()return {OnServerEvent={Connect=function(_,f)handler=f end}}end}
local saved={}
local store={}
function store:GetAsync(k)return saved[k]end
function store:UpdateAsync(k,fn)saved[k]=fn(saved[k])end
local game={GameId=1,ReplicatedStorage={WaitForChild=function()end}}
function game:BindToClose()end
function game:GetService()return {GetDataStore=function()return store end}end
local task={delay=function()end}
local register=(function()
${load("Registry")}
end)()
local function guest(id)
 return {Parent=true,UserId=id,SetAttribute=function(self,k,v) self[k]=v end,GetAttribute=function(self,k)return self[k]end}
end
for f=1,3 do for g=1,6 do
 local id=f*10+g
 local p=guest(id)
 handler(p,1,1) assert(not p.Faction)
 register(p)
 handler(p,0,g) handler(p,f,9) handler(p,{},2) handler(p,f,1.5)
 assert(not p.Faction)
 handler(p,f,g) handler(p,1,1)
 local q=guest(id) register(q)
 assert(q.Faction==f and q.GloveColor==catalog.colors[g][2] and q.OriginCity==catalog.houses[f][2])
end end
local offline=guest(-1) register(offline) handler(offline,2,4)
assert(offline.Faction==2 and not offline.RegistryOnline)
print("Registry: 18 persisted combinations, invalid requests, offline fallback passed")
`
let tmp="Heights/registry.tmp.luau"
fs.writeFileSync(tmp,code)
try{cp.execFileSync("tools/luau.exe",[tmp],{stdio:"inherit"})}finally{fs.unlinkSync(tmp)}
