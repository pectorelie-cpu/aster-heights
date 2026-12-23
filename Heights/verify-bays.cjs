const fs=require('fs'),cp=require('child_process')
const pre=fs.readFileSync('tools/check-flow.cjs','utf8').split("const pre=`")[1].split("`.replace")[0]
const source=fs.readFileSync('Heights/Bays.lua','utf8').replace('(root.Position-panels[j].Position).Magnitude','vector.magnitude(root.Position-panels[j].Position)')
const file='Heights/check-bays.tmp.luau'
fs.writeFileSync(file,pre+`
local time=0
cf.__add=function(a,b)return CFrame.new(a.Position+b)end
task.spawn=function(f)f()end
local heartbeat=event()
heartbeat.Wait=function()return .05 end
game.RunService={Heartbeat=heartbeat}
local script={Parent={Registry={blueprint=function(p,plan)if plan then p.plan=table.clone(plan) return true end return p.plan end}}}
local function require(f)return f end
script.Parent.Airframe=(function()
${fs.readFileSync('Heights/Airframe.lua','utf8').replace(/^\uFEFF/,'')}
end)()
script.Parent.Cockpit=(function()
${fs.readFileSync('Heights/Cockpit.lua','utf8').replace(/^\uFEFF/,'').replace('(root.Position-seat.Position).Magnitude','vector.magnitude(root.Position-seat.Position)')}
end)()
function methods:GetPropertyChangedSignal(k)return event()end
script.Parent.LocalLift=(function()
${fs.readFileSync("Heights/LocalLift.lua","utf8").replace(/^\uFEFF/,'').replace('(root.Position-a.Position).Magnitude','vector.magnitude(root.Position-a.Position)').replace('Velocity=V()','Velocity=V(0,0,0)')}
end)()
script.Parent.Concourse=(function()
${fs.readFileSync("Heights/Concourse.lua","utf8").replace(/^\uFEFF/,'').replace('(root.Position-a.Position).Magnitude','vector.magnitude(root.Position-a.Position)')}
end)()
Enum.KeyCode={F=1}
function workspace:GetServerTimeNow()time+=.1 return time end
task.wait=function()end
Color3.fromHex=function(c)assert(c:match("^%x+$") and #c==6) return c end
local setup=(function()
${source}
end)()
local signal=Instance.new("RemoteEvent")
setup(signal)
local main=workspace:FindFirstChild("Dry docks")
local function guest(n)
 local pl=Instance.new("Player",workspace)
 pl:SetAttribute("RegistryReady",true) pl.UserId=n pl.Name="P"..n
 pl.Character=Instance.new("Model",pl)
 local r=Instance.new("Part",pl.Character)
 pl.Character.PrimaryPart=r r.Position=V(46,1604,-398)
 return pl,r
end
local function send(pl,key,n,v)signal.OnServerEvent.callback(pl,"Dock",key,n,v)end
task.delay=function(_,fn)fn()end
function methods:Sit(h)self.Occupant=h h.Sit=true end
function methods:GetStateEnabled()return true end
function methods:SetStateEnabled()end
local visitor,rider=guest(100)
local car=main:FindFirstChild("L2")
local button
for _,a in car.children do button=a:FindFirstChild("ProximityPrompt") or button end
game.Players.GetPlayers=function()return {visitor}end
rider.Position=V(16,1604,-475) rider.CFrame=CFrame.new(rider.Position)
button.Triggered.callback(visitor)
assert(not rider.Anchored and rider.CFrame.Position.Y==1536)
assert(car.PrimaryPart.Position.Y<1532)
print("Local elevator: cabin, passenger and release passed")
rider.Position=V(46,1604,-398)
for n=1,12 do
 local pl,r=guest(n)
 send(pl,"Claim",n)
 assert(pl.attrs.Bay==n)
 local second=guest(n+30)
 send(second,"Claim",n) assert(not second.attrs.Bay)
 send(visitor,"Visit",n) assert(rider.CFrame.Position.Y<1540)
 rider.Position=V((n-6.5)*56+12,1536,-488)
 send(visitor,"Example") assert(pl.attrs.Used==0)
 send(visitor,"Return",n) assert(rider.CFrame.Position.Y>1600)
 rider.Position=V(46,1604,-398)
 send(pl,"Go") assert(r.CFrame.Position.Y<1540 and not r.Anchored)
 send(pl,"Example") assert(pl.attrs.Used==0)
 r.Position=V((n-6.5)*56+12,1536,-488)
 send(pl,"Example") assert(pl.attrs.Used==6 and pl.attrs.Stock5==1)
 send(pl,"Assemble") assert(pl.attrs.Assembled)
 send(pl,"Edit",0,{0,0,0,0}) assert(pl.attrs.Used==6)
 local fleet=workspace:FindFirstChild("Ships")
 local hull=fleet:FindFirstChild("Ship "..pl.UserId)
 assert(hull.Parent==fleet and hull.attrs.HomeBay==n and hull.attrs.OwnerUserId==pl.UserId)
 assert(not main:FindFirstChild(hull.Name))
 local seat=hull:FindFirstChild("PilotSeat")
 local board=seat:FindFirstChild("ProximityPrompt")
 board.Enabled=true
 local hum=Instance.new("Humanoid",pl.Character) hum.Health=100 hum.Sit=false
 board.Triggered.callback(visitor) assert(not seat.Occupant)
 local old=r.Position r.Position=seat.Position
 board.Triggered.callback(pl)
 assert(seat.Occupant==hum and pl.Character.attrs.Piloting)
 send(pl,"Exit") assert(not pl.Character.attrs.Piloting and not hum.Sit)
 r.Position=old
 send(pl,"Save") send(pl,"Clear") assert(not hull.Parent) assert(not pl.attrs.Assembled and pl.attrs.Stock2==1 and pl.attrs.Stock9==1)
 send(pl,"Edit",0,{0,0,0,2}) send(pl,"Edit",0,{0,1,0,1}) assert(pl.attrs.Used==1)
 send(pl,"Edit",0,{0,2,0,4}) send(pl,"Edit",0,{0,0,1,3})
 send(pl,"Edit",0,{0,0,-1,9}) assert(pl.attrs.Used==4 and pl.attrs.Stock9==0)
 send(pl,"Assemble") assert(pl.attrs.Assembled)
 send(pl,"Save") send(pl,"Clear") assert(pl.attrs.Used==0 and pl.attrs.Stock9==1)
 send(pl,"Load") assert(pl.attrs.Used==4 and pl.attrs.Stock9==0)
 send(pl,"Edit",0,{0,0,-1,0}) assert(pl.attrs.Used==3 and pl.attrs.Stock9==1)
 send(pl,"Edit",0,{0,0,-1,9}) assert(pl.attrs.Used==4 and pl.attrs.Stock9==0)
 send(pl,"Edit",0,{0,0,-1,0}) assert(pl.attrs.Used==3 and pl.attrs.Stock9==1)
 send(pl,"Edit",0,{0,0,0,0}) assert(pl.attrs.Used==2)
 send(pl,"Clear") assert(pl.attrs.Used==0 and pl.attrs.Stock9==1)
 send(pl,"Example") assert(pl.attrs.Used==6 and pl.attrs.Stock9==1)
 send(pl,"Save") send(pl,"Clear") assert(pl.attrs.Used==0)
 send(pl,"Load") assert(pl.attrs.Used==6)
 send(pl,"Edit",0,{0,0,-2,0}) assert(pl.attrs.Stock5==2)
 send(pl,"Edit",0,{0,0,0,0}) assert(pl.attrs.Used==4)
 send(pl,"Edit",0,{9,1,1,2}) assert(pl.attrs.Used==4)
 for i=0,30 do send(pl,"Edit",0,{i%9-4,2,math.floor(i/9),1})end
 assert(pl.attrs.Used==4 and pl.attrs.Stock1==0)
 send(pl,"Return") assert(r.CFrame.Position.Y>1600)
 r.Position=r.CFrame.Position send(pl,"Release") assert(not pl.attrs.Bay)
 send(second,"Claim",n) assert(second.attrs.Bay==n)
end
print("12 bays: occupancy, return, transfer, mining drill kind 9 save/load/refund, save / reload, assembly lock, double-height collision, pilot access, exit and refund OK")
`)
try{cp.execFileSync('tools/luau.exe',[file],{stdio:'inherit'})}finally{fs.unlinkSync(file)}
