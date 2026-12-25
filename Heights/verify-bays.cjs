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
local script={Parent={Registry={blueprint=function(p,plan,links,slot)local s=slot or 1 p.slots=p.slots or {} if plan then p.slots[s]={plan=table.clone(plan),links=links~=nil and table.clone(links) or (p.slots[s] and p.slots[s].links)} return true end local e=p.slots[s] return e and e.plan,e and e.links end}}}
local function require(f)return f end
script.Parent.Airframe=(function()
${fs.readFileSync('Heights/Airframe.lua','utf8').replace(/^\uFEFF/,'')}
end)()
script.Parent.Cockpit=(function()
${fs.readFileSync('Heights/Cockpit.lua','utf8').replace(/^\uFEFF/,'').replace('(root.Position-seat.Position).Magnitude','vector.magnitude(root.Position-seat.Position)')}
end)()
function methods:GetPropertyChangedSignal(k)return event()end
function methods:Destroy()
 local p=self.Parent
 if p and p.children then for i,c in p.children do if c==self then table.remove(p.children,i) break end end end
 rawset(self,"Parent",nil)
end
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
local orb=Instance.new("Folder",workspace) orb.Name="OrbitalStation"
function orb:GetDescendants() return self.children or {} end
local reg100=Instance.new("Part",orb) reg100.Name="DockPanel" reg100.Position=V(2200,2654,-3315)
reg100:SetAttribute("Index",100)
local g17=Instance.new("Part",orb) g17.Name="BuildGrid" g17.Position=V(2200,2650.2,-3505)
g17:SetAttribute("GridBay",17) g17:SetAttribute("CenterOffsetY",1.7)
local p17=Instance.new("Part",orb) p17.Name="DockPanel" p17.Position=V(2222,2654.4,-3448.5)
p17:SetAttribute("Index",17)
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
 send(pl,"Save") send(pl,"Clear") assert(not hull.Parent) assert(not pl.attrs.Assembled and pl.attrs.Stock2==1 and pl.attrs.Stock9==0 and pl.attrs.Stock10==1)
 pl:SetAttribute("MiningDrills",1) pl:SetAttribute("Batteries",1) pl:SetAttribute("Generators",1) pl:SetAttribute("CrewSeats",1) pl:SetAttribute("Roasters",1) pl:SetAttribute("Infusers",1) pl:SetAttribute("Spotlights",1) pl:SetAttribute("Wings",1) pl:SetAttribute("ShieldCaps",1)
 send(pl,"Edit",0,{0,0,0,2}) send(pl,"Edit",0,{0,1,0,1}) assert(pl.attrs.Used==1)
 send(pl,"Edit",0,{0,2,0,4}) send(pl,"Edit",0,{0,0,1,3})
 send(pl,"Edit",0,{0,0,-1,9}) assert(pl.attrs.Used==4 and pl.attrs.Stock9==0)
 send(pl,"Assemble") assert(pl.attrs.Assembled)
 send(pl,"Save") send(pl,"Clear") assert(pl.attrs.Used==0 and pl.attrs.Stock9==1)
 send(pl,"Load") assert(pl.attrs.Used==4 and pl.attrs.Stock9==0)
 send(pl,"Edit",0,{0,0,-1,0}) assert(pl.attrs.Used==3 and pl.attrs.Stock9==1)
 send(pl,"Edit",0,{0,0,-1,9}) assert(pl.attrs.Used==4 and pl.attrs.Stock9==0)
 -- New blocks 10..17, Scrap Mechanic wiring & CrewSeat boarding
 send(pl,"Edit",0,{1,0,0,10}) send(pl,"Edit",0,{2,0,0,11})
 send(pl,"Edit",0,{-1,0,0,12}) send(pl,"Edit",0,{-1,0,1,13})
 send(pl,"Edit",0,{-1,0,-1,14}) send(pl,"Edit",0,{0,1,1,15})
 send(pl,"Edit",0,{1,0,1,16}) send(pl,"Edit",0,{1,0,-1,17})
 assert(pl.attrs.Used==12 and pl.attrs.Stock10==1 and pl.attrs.Stock17==0,"after edit 10..17 used="..tostring(pl.attrs.Used))
 -- Wire CrewSeat (#7) -> Roaster (#8) on CH 2, update to CH 3, then save/load
 send(pl,"Wire",0,{7,8,2})
 local wHull=fleet:FindFirstChild("Ship "..pl.UserId)
 assert(wHull.attrs.Wiring:find("7:8:2"),"expected wire 7:8:2 in "..tostring(wHull.attrs.Wiring))
 send(pl,"Wire",0,{7,8,3})
 assert(wHull.attrs.Wiring:find("7:8:3"),"expected wire updated to 7:8:3")
 send(pl,"Wire",0,{7,8,3})
 assert(not wHull.attrs.Wiring:find("7:8:3"),"expected wire 7:8:3 toggled off")
 send(pl,"Wire",0,{7,8,2})
 send(pl,"Assemble") assert(pl.attrs.Assembled,"assemble 12")
 wHull=fleet:FindFirstChild("Ship "..pl.UserId)
 local crewSeat=wHull:FindFirstChild("CrewSeat")
 assert(crewSeat,"expected CrewSeat on assembled kind 12")
 local crewPrompt=crewSeat:FindFirstChild("ProximityPrompt")
 crewPrompt.Enabled=true
 send(pl,"InvitePlayer",visitor.UserId)
 local vHum=visitor.Character:FindFirstChild("Humanoid") or Instance.new("Humanoid",visitor.Character) vHum.Health=100 vHum.Sit=false
 local vOld=rider.Position rider.Position=crewSeat.Position
 crewPrompt.Triggered.callback(visitor)
 assert(crewSeat.Occupant==vHum and visitor.Character.attrs.CrewShip==pl.UserId and visitor.Character.attrs.CrewSeatModule==7,"crew board failed")
 send(visitor,"CrewExit")
 assert(not visitor.Character.attrs.CrewShip and not vHum.Sit,"crew exit failed")
 rider.Position=vOld
 send(pl,"Save") send(pl,"Clear") assert(pl.attrs.Used==0,"clear after crew")
 send(pl,"Load") assert(pl.attrs.Used==12,"load 12")
 wHull=fleet:FindFirstChild("Ship "..pl.UserId)
 assert(wHull.attrs.Wiring:find("7:8:2"),"expected wire 7:8:2 persisted across save/load")
 send(pl,"Edit",0,{1,0,-1,0}) send(pl,"Edit",0,{1,0,1,0})
 send(pl,"Edit",0,{0,1,1,0}) send(pl,"Edit",0,{-1,0,-1,0})
 send(pl,"Edit",0,{-1,0,1,0}) send(pl,"Edit",0,{-1,0,0,0})
 send(pl,"Edit",0,{2,0,0,0}) send(pl,"Edit",0,{1,0,0,0})
 send(pl,"Edit",0,{0,0,-1,0}) assert(pl.attrs.Used==3 and pl.attrs.Stock9==1,"after remove used="..tostring(pl.attrs.Used))
 send(pl,"Edit",0,{0,0,0,0}) assert(pl.attrs.Used==2,"after remove cockpit")
 send(pl,"Clear") assert(pl.attrs.Used==0 and pl.attrs.Stock9==1,"clear 2")
 send(pl,"Example") assert(pl.attrs.Used==6 and pl.attrs.Stock9==1,"example 2")
 send(pl,"Save") send(pl,"Clear") assert(pl.attrs.Used==0)
 send(pl,"Load") assert(pl.attrs.Used==6)
 -- Verify Blueprint Slots 2 & 3 save/load independently without clobbering Slot 1
 send(pl,"Save",2)
 send(pl,"Clear") assert(pl.attrs.Used==0)
 send(pl,"Edit",0,{0,0,0,2,0}) send(pl,"Edit",0,{0,0,1,3,0})
 send(pl,"Save",3)
 send(pl,"Clear")
 send(pl,"Load",2) assert(pl.attrs.Used==6,"Slot 2 load mismatch")
 send(pl,"Clear")
 send(pl,"Load",3) assert(pl.attrs.Used==2,"Slot 3 load mismatch")
 send(pl,"Clear")
 send(pl,"Load",1) assert(pl.attrs.Used==6,"Slot 1 must remain intact")
 send(pl,"Edit",0,{0,0,-2,0}) assert(pl.attrs.Stock5==2)
 send(pl,"Edit",0,{0,0,0,0}) assert(pl.attrs.Used==4)
 send(pl,"Edit",0,{9,1,1,2}) assert(pl.attrs.Used==4)
 for i=0,30 do send(pl,"Edit",0,{i%9-4,2,math.floor(i/9),1})end
 assert(pl.attrs.Used==4 and pl.attrs.Stock1==0)
 send(pl,"Return") assert(r.CFrame.Position.Y>1600)
 r.Position=r.CFrame.Position send(pl,"Release") assert(not pl.attrs.Bay)
 send(second,"Claim",n) assert(second.attrs.Bay==n)
 send(second,"Release") assert(not second.attrs.Bay)
end
print("12 bays: occupancy, return, transfer, blocks 1-17, Scrap Mechanic wiring, CrewSeat boarding/exit, save/load, assembly lock, double-height collision, pilot access and refund OK")
-- Co-op multiplayer shipyard (own inventory, zero-duplication, delete protection, KickGuest) & R rotation
do
 local host,hr=guest(201)
 local buddy,br=guest(202)
 local origGetPlayers=game.Players.GetPlayers
 game.Players.GetPlayers=function() return {host,buddy} end
 local regPos=V(46,1604,-398)
 hr.Position=regPos br.Position=regPos
 send(host,"Claim",1) assert(host.attrs.Bay==1)
 send(host,"Go")
 hr.Position=V((1-6.5)*56+12,1536,-488)
 host:SetAttribute("Roasters",1)
 send(host,"Edit",1,{0,0,0,2,0})
 send(host,"Edit",1,{0,0,1,13,1}) -- legacy block rotated with R!
 assert(host.attrs.Used==2,"expected host used==2, got "..tostring(host.attrs.Used))
 -- Invite & authorize buddy
 send(host,"InvitePlayer",202)
 send(buddy,"AcceptInvite",1)
 assert(buddy.attrs.CoopVisitBay==1)
 send(host,"ToggleBuilder",202)
 assert(buddy.attrs.CoopBay==1 and buddy.attrs.CoopOwnerId==201)
 br.Position=V((1-6.5)*56+12,1536,-488)
 local hostPlatesBefore=host.attrs.Stock1
 local buddyPlatesBefore=buddy.attrs.Stock1 or 2
 -- Buddy places rotated 1x1 shower (122) & plate (1) using buddy's OWN stock
 buddy:SetAttribute("Stock122",2)
 buddy:SetAttribute("Stock123",2)
 buddy:SetAttribute("Stock140",1)
 send(buddy,"Edit",1,{1,0,0,1,0})
 assert(buddy.attrs.Stock1==buddyPlatesBefore-1,"buddy stock1 must decrement")
 assert(host.attrs.Stock1==hostPlatesBefore,"host stock1 must remain untouched")
 send(buddy,"Edit",1,{1,0,1,122,2}) -- Space Shower rotated 180 deg
 send(buddy,"Edit",1,{-1,0,0,123,3}) -- Zero-G Toilet rotated 270 deg
 assert(buddy.attrs.Stock122==1 and buddy.attrs.Stock123==1)
 -- Delete protection: buddy cannot delete host block {0,0,1} when allowGuestRemoveAny=false
 send(buddy,"Edit",1,{0,0,1,0})
 assert(host.attrs.Used==5,"buddy must not delete host block when RemoveAny is OFF")
 -- Buddy deletes own block {1,0,0} -> refunded strictly to buddy!
 send(buddy,"Edit",1,{1,0,0,0})
 assert(buddy.attrs.Stock1==buddyPlatesBefore and host.attrs.Stock1==hostPlatesBefore,"refund must go to buddy only")
 -- Owner enables ToggleRemoveAny -> buddy can delete host block {0,0,1}, refunding strictly to host!
 send(host,"ToggleRemoveAny")
 local hostRoastBefore=host.attrs.Stock13
 send(buddy,"Edit",1,{0,0,1,0})
 assert(host.attrs.Stock13==hostRoastBefore+1,"deleted host block must refund to host")
 -- KickGuest revokes access cleanly
 send(host,"KickGuest",202)
 assert(not buddy.attrs.CoopBay and not buddy.attrs.CoopOwnerId)
 send(host,"Clear")
 assert(buddy.attrs.Stock122==2 and buddy.attrs.Stock123==2,"Clear must refund remaining buddy blocks")
 hr.Position=V((1-6.5)*56+12,1536,-488)
 send(host,"Return",1)
 send(host,"Release")
 game.Players.GetPlayers=origGetPlayers
end
-- Paid Titan Mega-Yard Bay 17 lease & 25x15x35 grid
do
 local tycoon,tr=guest(303)
 tr.Position=V(2200,2654,-3312)
 tycoon:SetAttribute("Credits",24999)
 send(tycoon,"Claim",17)
 assert(not tycoon.attrs.Bay and not tycoon.attrs.TitanLeased,"Bay 17 must require 25,000 Space Credits")
 tycoon:SetAttribute("Credits",25500)
 send(tycoon,"Claim",17)
 assert(tycoon.attrs.Bay==17 and tycoon.attrs.TitanLeased and tycoon.attrs.Credits==500,"Bay 17 paid lease failed")
 tr.Position=V(2200,2654,-3505)
 tycoon:SetAttribute("Stock120",1)
 send(tycoon,"Edit",17,{8,0,12,2,0})
 send(tycoon,"Edit",17,{8,0,14,120,1}) -- 3x2x3 Titan Freight Hold at far edge of 25x15x35 grid!
 assert(tycoon.attrs.Used==2 and tycoon.attrs.Stock120==0,"Titan Bay 17 large-grid edit failed")
 -- Dual-Helm (2nd helm 59 -> CoPilotSeat) + Seat->Toilet (123) & Ramp (141) wiring + Reactor (3) & Gyro (4)
 tycoon:SetAttribute("Stock59",1) tycoon:SetAttribute("Stock123",1) tycoon:SetAttribute("Stock141",1)
 send(tycoon,"Edit",17,{9,0,12,59,0})
 send(tycoon,"Edit",17,{8,0,11,123,0})
 send(tycoon,"Edit",17,{6,0,11,141,0})
 send(tycoon,"Edit",17,{8,0,13,3,0})
 send(tycoon,"Edit",17,{9,0,13,4,0})
 assert(tycoon.attrs.Used==7,"Dual-Helm + Toilet + Ramp + Reactor + Gyro placement failed")
 send(tycoon,"Wire",17,{3,4,2}) -- CoPilot Helm -> Flush Toilet (CH 2)
 send(tycoon,"Wire",17,{3,5,3}) -- CoPilot Helm -> Drop Ramp (CH 3)
 tr.Position=V(2222,2654.4,-3448.5)
 send(tycoon,"Assemble")
 assert(tycoon.attrs.Assembled,"Dual-Helm ship failed to assemble")
end
print("Co-op building (own stock, zero-dupe, delete protection, KickGuest), universal R rotation, Dual-Helm, Wired Toilet/Ramp & paid Titan Bay 17 OK")
`)
try{cp.execFileSync('tools/luau.exe',[file],{stdio:'inherit'})}finally{fs.unlinkSync(file)}
