const fs=require("fs"),cp=require("child_process")
const load=n=>fs.readFileSync("Heights/"+n+".lua","utf8").replace(/^\uFEFF/,"")
const code=`
local catalog=(function()
${load("Origins")}
end)()
local function require(_)return catalog end
local handler
local Enum={CreatorType={User="User"}}
local now=0 local os={clock=function()now+=.25 return now end}
local close
local location=vector.create(0,0,0)
local workspace={FindFirstChild=function(self,name) if name=="BankTerminal" or name=="PartsTerminal" then return {Position=location} end return self end}
local Instance={new=function()return {FireClient=function(_,p,msg)p.msg=msg end,OnServerEvent={Connect=function(_,f)handler=f end}}end}
local saved={}
local store={}
function store:GetAsync(k)return saved[k]end
function store:UpdateAsync(k,fn)local value=fn(saved[k]) if value then saved[k]=value end return value end
local game={GameId=1,CreatorId=7300278,Players={PlayerRemoving={Connect=function(_,fn)close=fn end}},ReplicatedStorage={WaitForChild=function()end}}
function game:BindToClose()end
local token=0
function game:GetService()return {GetDataStore=function()return store end,IsStudio=function()return false end,
 GenerateGUID=function()token+=1 return token end,GetGroupInfoAsync=function()return {Owner={Id=7}}end,
 GetRolesInGroupAsync=function(_,id)return {Roles={{Name="Développeur",Rank=id==8 and 254 or 1}}} end}end
local task={delay=function()end,spawn=function(fn,...)fn(...)end,wait=function()return nil end}
local register=(function()
${load("Registry").replace("(root.Position-a.Position).Magnitude","vector.magnitude(root.Position-a.Position)")}
end)()
local function guest(id)
 return {Character={PrimaryPart={Position=location},GetAttribute=function()end},LoadCharacterAsync=function(self)self.respawn=true end,Parent=true,UserId=id,SetAttribute=function(self,k,v) self[k]=v end,GetAttribute=function(self,k)return self[k]end}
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
local dev=guest(8) register(dev) assert(dev.Developer)
assert(dev.Stock9==1 and dev.Ore==0)
handler(dev,2,4,3) handler(dev,"Credit",5000) handler(dev,"Deposit",1200)
assert(dev.Credits==3800 and dev.Bank==1200)
handler(dev,"Withdraw",-7) handler(dev,"Withdraw",0/0) assert(dev.Bank==1200)
handler(dev,"Withdraw",200) handler(dev,"Buy",3) handler(dev,"Grant",5)
assert(dev.Bank==1000 and dev.Credits==3320 and dev.Stock6==1 and dev.Stock8==1)
handler(dev,"Buy",7) assert(dev.Credits==2370 and dev.CompanionBots==1)
handler(dev,"Buy",8) assert(dev.Credits==1620 and dev.MiningDrills==1 and dev.Stock9==2)
for i=9,11 do handler(dev,"Buy",i) assert(dev["Stock"..(i-7)]==1) handler(dev,"Grant",i) assert(dev["Stock"..(i-7)]==2) end
dev:SetAttribute("Ore",42)
dev.Character.PrimaryPart.Position=vector.create(99,0,0)
handler(dev,"Deposit","All") assert(dev.Bank==1000)
register.blueprint(dev,{{1,2,3,6}}) close(dev)
local back=guest(8) register(back)
assert(back.Stock2==2 and back.Stock3==2 and back.Stock4==2 and back.Stock9==2 and back.MiningDrills==1 and back.Ore==42 and back.CompanionBots==1)
assert(back.Bank==1000 and back.Credits==1620 and back.Suit==3 and back.GloveColor==catalog.colors[4][2])
assert(register.blueprint(back)[1][4]==6)
handler(back,"Reset") assert(not back.respawn) handler(back,"Reset") assert(back.respawn and not back.Faction)
close(back)
local clean=guest(8) register(clean) assert(clean.Bank==0 and clean.Stock6==0 and clean.Stock9==1 and clean.Ore==0 and clean.CompanionBots==0 and not clean.Faction and not register.blueprint(clean))
saved.guest_99={f=1,g=4}
local normal=guest(99) register(normal) assert(normal.Faction==1 and normal.Stock9==1 and normal.Ore==0)
handler(normal,"Grant",9) assert(normal.Stock2==1)
handler(normal,"Credit",10000) handler(normal,"Grant",4) handler(normal,"Reset") handler(normal,"Reset")
assert(normal.Credits==0 and normal.Stock7==0 and normal.Stock9==1 and normal.Ore==0 and normal.Faction==1)
local owner=guest(7) register(owner) assert(owner.Developer)
print("Bank, shop, mining drill, ore persistence, proximity, migration, access control, reset, blueprint and reconnect OK")
local offline=guest(-1) register(offline) handler(offline,2,4)
assert(offline.Faction==2 and not offline.RegistryOnline)
print("Registry: 18 persisted combinations, invalid requests, offline fallback passed")
`
let tmp="Heights/registry.tmp.luau"
fs.writeFileSync(tmp,code)
try{cp.execFileSync("tools/luau.exe",[tmp],{stdio:"inherit"})}finally{fs.unlinkSync(tmp)}
