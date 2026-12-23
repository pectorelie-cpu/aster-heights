// Exercise the actual server event handlers with small stand-ins for Studio objects.
const fs=require("fs"),cp=require("child_process")
const names=['Blueprint','Air','Factory','Market','Arcade','Modules','Landscape','Hull','Hotel','Station','Trade','Deck']
const src=n=>fs.readFileSync(n+'.lua','utf8').replace(/^\uFEFF/,'').replace(/require\((?:script\.Parent|game\.ReplicatedStorage)\.(\w+)\)/g,'packages.$1')
const pre=`
local packages={}
local V=vector.create
local Vector3={new=V,zero=V(0,0,0)}
local CFrame={}
local cf={}
function CFrame.new(x,y,z)
 local pos=type(x)=="vector" and x or V(x or 0,y or 0,z or 0)
 return setmetatable({Position=pos,VectorToWorldSpace=function(_,p)return p end},cf)
end
cf.__mul=function(a,b)return CFrame.new(a.Position+b.Position)end
CFrame.Angles=function()return CFrame.new()end
local Color3={fromHex=function(a)return a end}
local UDim2={fromScale=V,fromOffset=V}
local Vector2={new=V}
local function enum()return setmetatable({},{__index=function()return enum()end})end
local Enum=enum()
local Random={new=function()return {NextNumber=function(_,a,b)return ((a or 0)+(b or 1))/2 end}end}
local function event()
 return {Connect=function(self,f)self.callback=f end}
end
local Instance={}
local methods={}
local mt={__index=methods}
function Instance.new(class,parent)
 local o=setmetatable({ClassName=class,children={},Position=V(0,0,0),CFrame=CFrame.new(),Triggered=event(),OnServerEvent=event(),Name=class,attrs={}},mt)
 o.Parent=parent
 return o
end
mt.__newindex=function(o,k,v)
 if k=="Parent" and v then table.insert(v.children,o) end
 rawset(o,k,v)
end
function methods:PivotTo(cf)self.cf=cf if self.PrimaryPart then self.PrimaryPart.Position=cf.Position end end
function methods:GetPivot()return self.cf or CFrame.new()end
function methods:GetChildren()return self.children end
function methods:ClearAllChildren()self.children={}end
function methods:Destroy()self.Parent=nil end
function methods:ScaleTo()end
function methods:GetAttribute(k)return self.attrs[k]end
function methods:SetAttribute(k,v)self.attrs[k]=v end
function methods:FindFirstChild(n)for _,p in self.children do if p.Name==n then return p end end end
methods.FindFirstChildOfClass=methods.FindFirstChild
methods.WaitForChild=methods.FindFirstChild
function methods:Sit(h) h.SeatPart=self self.Occupant=h end
function methods:FireClient(p,data)p.last=data end
local workspace=Instance.new("Workspace")
local game={Players={PlayerAdded=event(),PlayerRemoving=event(),GetPlayers=function()return {}end},ReplicatedStorage=Instance.new("Folder")}
function game:GetService(name)return self[name]end local queued={}
local task={wait=function()return false end,spawn=function(f)f()end,delay=function(_,f)table.insert(queued,f)end}
local function advance()local q=queued queued={} for _,f in q do f() end end
local warn=error
`.replace("local V=vector.create","local function V(x,y,z)return vector.create(x or 0,y or 0,z or 0)end")
const test=`
local player={SetAttribute=methods.SetAttribute,attrs={},Name="Test",UserId=1,CharacterAdded=event()}
function player:LoadCharacterAsync()
 local char=Instance.new("Model")
 local h=Instance.new("Humanoid",char)
 h.Died=event() h.Health=100 h.MaxHealth=100
 char.PrimaryPart=Instance.new("HumanoidRootPart",char)
 Instance.new("Head",char)
 self.Character=char self.CharacterAdded.callback(char)
end
setup(player)
local u=Deck.get(player)
local state=pilots[player]
local hotel=packages.Hotel
local occupants={}
local pads={}
local suites={}
for n=1,16 do
 local guest={attrs={},SetAttribute=methods.SetAttribute}
 local room=hotel.assign(guest)
 assert(room==hotel.assign(guest))
 assert(not suites[room.number] and room.number~=player.attrs.Suite)
 assert(not pads[room.pad] and room.pad~=player.RespawnLocation)
 occupants[n]=guest suites[room.number]=true pads[room.pad]=true
 assert(guest.attrs.Berth.Y==room.pad.Position.Y+2.11 or math.abs(guest.attrs.Berth.Y-room.pad.Position.Y-2.11)<.01)
end
local free=occupants[6].attrs.Suite
hotel.release(occupants[6])
local replacement=hotel.assign({attrs={},SetAttribute=methods.SetAttribute})
assert(replacement.number==free)
print("Aster OK | 17 arrivées, 4 niveaux, lits exclusifs, chambre libérée et réattribuée")

assert(u.role=="Hôtel" and player.RespawnLocation and u.helmet)
for i=1,120 do Deck.step(.5) end
assert(u.tank==100 and player.Character.PrimaryPart.Position.Y>1600)
packages.Station.enter(player,1)
assert(u.role=="Chantier")
for i=1,240 do Deck.step(.5) end
assert(u.tank==100 and u.role=="Chantier")
net.OnServerEvent.callback(player,"Construire",B.pack(B.starter()))
advance()
assert(player.last.msg=="Vaisseau assemblé",player.last.msg)
assert(u.role=="Pilote",u.role)
for i=1,240 do Deck.step(.5) end
assert(u.pressure==100 and u.tank==100 and u.room.powered)
print("Flow OK | hotel > chantier > navette > pilotage, 120 s d'autonomie en cabine")
`
let script=pre+names.map(n=>'\npackages.'+n+'=(function()\n'+src(n)+'\nend)()').join('\n')+'\n'+src("Orbit.server")+test
fs.writeFileSync("tools/flow.tmp.luau",script)
const r=cp.spawnSync("tools/luau.exe",["tools/flow.tmp.luau"],{stdio:'inherit'})
if(!r.status)fs.unlinkSync("tools/flow.tmp.luau")
process.exitCode=r.status


