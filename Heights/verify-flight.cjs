const fs=require('fs'),cp=require('child_process')
const pre=fs.readFileSync('tools/check-flow.cjs','utf8').split("const pre=`")[1].split("`.replace")[0].replace('local V=vector.create','local function V(x,y,z)return vector.create(x or 0,y or 0,z or 0)end')
const assert=require('assert')
const rawSortie=fs.readFileSync('Heights/Sortie.lua','utf8').replace(/^\uFEFF/,'')
assert(!/limitReached/.test(rawSortie),'Sortie.lua must not contain limitReached')
assert(!/>16000/.test(rawSortie),'Sortie.lua must not contain >16000 flight limit')
assert(!/>12000/.test(rawSortie),'Sortie.lua must not contain >12000 flight limit')
assert(!/FLIGHT LIMIT/.test(rawSortie),'Sortie.lua must not contain FLIGHT LIMIT')
const planetSetup=(rawSortie.match(/local function mag\([\s\S]*?\r?\nend\r?\n/)||[])[0]
assert(planetSetup,'Could not extract NOVA-9 planet setup from Sortie.lua')
const atmoFn=(rawSortie.match(/local function atmosphere\(p\)[\s\S]*?\r?\n end/)||[])[0]
assert(atmoFn,'Could not extract atmosphere() from Sortie.lua')
const originsSrc=fs.readFileSync('Heights/Origins.lua','utf8').replace(/^\uFEFF/,'')
const src=rawSortie
.replaceAll('dir.Magnitude','vector.magnitude(dir)').replace('dir.Unit','vector.normalize(dir)')
.replace('(cell(a)-cell(b.blocks[j])).Magnitude','vector.magnitude(cell(a)-cell(b.blocks[j]))')
.replace('(root.Position-origin).Magnitude','vector.magnitude(root.Position-origin)')
.replaceAll('off.Magnitude','vector.magnitude(off)').replace('sweep.Magnitude','vector.magnitude(sweep)').replace('travel.Unit','vector.normalize(travel)').replaceAll('(cf.Position-entry).Magnitude','vector.magnitude(cf.Position-entry)').replace('before:Lerp(','vector.lerp(before,').replace('origin:Lerp(','vector.lerp(origin,').replaceAll('travel.Magnitude','vector.magnitude(travel)').replaceAll('vel.Magnitude','vector.magnitude(vel)').replace('vel.Unit','vector.normalize(vel)').replace('cf.Position.Magnitude','vector.magnitude(cf.Position)').replace('travel.Magnitude','vector.magnitude(travel)').replaceAll('vel:Dot(','vector.dot(vel,').replace('typeof(dir)~="Vector3"','typeof(dir)~="vector"')
let file='Heights/flight.tmp.luau'
fs.writeFileSync(file,pre+`
local script={Parent={Airframe=(function()
${fs.readFileSync('Heights/Airframe.lua','utf8').replace(/^\uFEFF/,'')}
end)()}}
local function require(m)return m end
local origins=(function()
${originsSrc}
end)()
assert(type(origins.planet)=="table","Origins.planet missing")
do
 local p=origins.planet
 assert(p.name=="NOVA-9","Origins.planet.name must be NOVA-9")
 assert(p.radius==560,"Origins.planet.radius must be 560")
 assert(p.soi==1500,"Origins.planet.soi must be 1500")
 assert(p.atmo==720,"Origins.planet.atmo must be 720")
 assert(p.gravity==128,"Origins.planet.gravity must be 128")
 assert(type(p.center)=="table" and p.center[1]==0 and p.center[2]==2200 and p.center[3]==-10000,"Origins.planet.center must be {0,2200,-10000}")
end
do
 local d=origins.products[8]
 assert(type(d)=="table" and d[1]=="Mining drill" and d[2]==5500 and d[3]=="MiningDrills" and d[4]==8 and d[5]==9 and d[6]==4,"Origins.products[8] must be Mining drill requiring ToolTier 4")
 assert(#origins.products==16,"Origins.products must have 16 items")
 assert(#origins.handTools==5 and origins.handTools[1].name=="Pickaxe Tier I" and origins.handTools[4].unlocksShipDrill and origins.handTools[5].blackMarketOnly,"Origins.handTools must have 5 tiers (V = Black Market)")
 assert(#origins.commodities==6 and origins.commodities[5].sell==52 and origins.commodities[6].key=="RefinedAlloy" and origins.commodities[6].sell==20,"Origins.commodities must have 6 grades including RefinedAlloy")
 assert(type(origins.station)=="table" and origins.station.name=="AETHERIA" and origins.station.bonus==1.15,"Origins.station AETHERIA missing")
 assert(type(origins.planets)=="table" and #origins.planets==5 and origins.planets[2].name=="JAVA-7" and origins.planets[3].name=="CRYO-4" and origins.planets[4].name=="PYRO-X" and origins.planets[5].name=="AETHER-9","Origins.planets must include all 5 planets")
 assert(type(origins.blackMarket)=="table" and origins.blackMarket.name=="OBSIDIAN RIFT" and origins.blackMarket.bonus==1.65,"Origins.blackMarket missing")
 assert(type(origins.coffeeGrades)=="table" and #origins.coffeeGrades==20 and origins.coffeeGrades[2].sellPerKg==85 and origins.coffeeGrades[6].sellPerKg==155,"Origins.coffeeGrades must have 20 5-planet grades (harder economy)")
 assert(#origins.channels==4,"Origins.channels must have 4 wiring channels")
end
game.ReplicatedStorage.Origins=origins
do
${planetSetup}
 local gate,cleared,x=1,true,0
${atmoFn}
 assert(P_NAME=="NOVA-9" and P_RAD==560 and P_SOI==1500 and P_ATMO==720 and P_CENTER==V(0,2200,-10000))
 assert(atmosphere(V(0,2200,-10000))=="NOVA-9","center not in NOVA-9 atmosphere")
 assert(atmosphere(V(0,2200,-10000+720))=="NOVA-9","720 boundary not in NOVA-9 atmosphere")
 assert(atmosphere(V(720,2200,-10000))=="NOVA-9","X 720 boundary not in NOVA-9 atmosphere")
 assert(atmosphere(V(0,2200,-10000+720.1))=="VACUUM","720.1 should be VACUUM")
 assert(atmosphere(V(0,2200+721,-10000))=="VACUUM","721 should be VACUUM")
 assert(atmosphere(V(0,1700,0))=="DOME","dome check broken")
 assert(atmosphere(V(2200,2650,-3200))=="AETHERIA","AETHERIA center check broken")
 assert(atmosphere(V(2200+130,2650,-3200))=="AETHERIA","AETHERIA 130 boundary check broken")
 assert(atmosphere(V(2200+131,2650,-3200))=="VACUUM","AETHERIA 131 should be VACUUM")
 assert(atmosphere(V(-6500,2400,-6800))=="JAVA-7","JAVA-7 center check broken")
 assert(atmosphere(V(-6500+680,2400,-6800))=="JAVA-7","JAVA-7 680 boundary check broken")
 assert(atmosphere(V(-6500+681,2400,-6800))=="VACUUM","JAVA-7 681 should be VACUUM")
 assert(atmosphere(V(16500,17800,-24500))=="CRYO-4","CRYO-4 center check broken")
 assert(atmosphere(V(-21500,-14500,-26500))=="PYRO-X","PYRO-X center check broken")
 assert(atmosphere(V(21500,11800,28000))=="AETHER-9","AETHER-9 center check broken")
 assert(atmosphere(V(-18500,28500,-135000))=="OBSIDIAN RIFT","OBSIDIAN RIFT Black Market Meteor check broken")
end
local deck=(function()
local C=Color3.fromHex local D={}
${fs.readFileSync('Heights/FlightDeck.lua','utf8').split("function D.new")[0].split("local D={}")[1]}
return D
end)()
local parts={}
for i,kind in {2,3,4,6,7,8,8,6} do
 for _=1,3 do
  local p=Instance.new("Part")
  p:SetAttribute("Module",i) p:SetAttribute("ModuleKind",kind) table.insert(parts,p)
 end
end
local preview=deck.parked(parts,32)
assert(preview[1]==420 and preview[2]==180 and preview[4]==32 and preview[5]==205)
assert(preview[8][3][1][2]==5 and preview[8][3][2][2]==27 and preview[8][3][3][2]==0)
assert(preview[9]==40 and preview[10]==1.5,"expected base cockpit energy 40 kWh and 1.5 kWh/s")
do
 local p2=table.clone(parts)
 local bat=Instance.new("Part") bat:SetAttribute("Module",9) bat:SetAttribute("ModuleKind",10) table.insert(p2,bat)
 local gen=Instance.new("Part") gen:SetAttribute("Module",10) gen:SetAttribute("ModuleKind",11) table.insert(p2,gen)
 local pv2=deck.parked(p2,0)
 assert(pv2[9]==190 and pv2[10]==19.5,"expected 190 kWh and 19.5 kWh/s with battery + solar generator")
end

local panel,update=deck.manifest(Instance.new("ScreenGui"))
local function hasLabel(text)
 for _,card in panel.children do
  if card.Text==text then return true end
  if card.Visible then for _,node in card.children do if node.Text==text then return true end end end
 end
 return false
end
panel.Visible=true update(preview,preview[8])
assert(hasLabel("32 / 205 kg") and hasLabel("27 / 100 kg"))
for j=1,5 do table.insert(preview[8][3],{10+j,0,25}) end
update(preview,preview[8],1)
assert(hasLabel("#15") and not hasLabel("CAB"))
update(preview,preview[8],-1)
assert(hasLabel("CAB"))
local OverlapParams={new=function()return {}end}
function workspace:GetPartBoundsInBox()return {}end
local RaycastParams={new=function()return {}end}
cf.__add=function(a,b)return CFrame.new(a.Position+b)end
cf.__index={RightVector=V(1,0,0),UpVector=V(0,1,0),ToObjectSpace=function()return {ToAxisAngle=function()return nil,0 end}end,LookVector=V(0,0,-1),Lerp=function(a,b,t)return a end}
local returning=false
local mission=0
local telemetryZ,telemetryY=0,0
local velocity=0
local gate=0
local passed=false
local stopped=false
local rejection=false
local landing=false
local openRequest,rangeDenied,softHit,autoClosed=false,false,false,false
CFrame.lookAt=function(at,goal)
 cf.__index.LookVector=vector.normalize(goal-at)
 return CFrame.new(at)
end
function methods:IsA(n)return self.ClassName==n end
function methods:GetDescendants()return self.children end
local warn=error
local clock=0
local os={clock=function()return clock end}
local pl=Instance.new("Player",workspace)
local char=Instance.new("Model",workspace)
pl.Character=char char.Humanoid={Health=100}
local root=Instance.new("Part",char)
char.PrimaryPart=root root.Position=V(0,1534,-521)
local b={owner=pl,seat={Parent=true,Occupant=char.Humanoid},build=Instance.new("Model",workspace),shield={}}
b.moveGate=function(u)gate=u end
local signal=Instance.new("RemoteEvent")
local explosions={}
function signal:FireAllClients(_,key,data)
 if key=="ShipExplosion" then
  table.insert(explosions,{pos=data[1],intensity=data[2],catastrophic=data[3],blocksBroken=data[4]})
 end
end
local sawBay,sawDome,sawBins,sawLoss,sawThrust=false,false,false,false,false
local moderateHp,moderateFx=nil,nil
local prevOxygen=0
local crash=false local previous=0 local coast=false local damaged=false
function signal:FireClient(_,_,_,state)
 if state[6]~="TOUCHDOWN" then assert(type(state[16])=="number" and state[16]>=0) end
 local summary=state[18]
 if summary[7]=="BAY" and summary[1]>prevOxygen and clock>1 then sawBay=true end
 if mission==6 and summary[7]=="DOME" and summary[1]>prevOxygen then sawDome=true end
 if mission==9 and clock>6 and clock<7 then assert(state[2].Z< -79) sawThrust=true end
 if mission==10 and clock>7.1 and clock<8 then
  assert(state[3]>0 and state[3]<100 and state[2].Z==0)
  moderateHp=state[3]
 end
 prevOxygen=summary[1]
 if mission==7 then
  local info=state[18]
  assert(info[1]>280 and info[3]==180 and info[4]==19 and info[5]==105)
  if clock>7.2 then
   assert(info[2]<180 and info[7]=="VACUUM")
   if info[8] then
    local air,fuel,coffee=unpack(info[8])
    assert(air[1][2]==180 and air[2][2]<120 and fuel[1][2]==100 and fuel[2][2]<80)
    assert(coffee[1][2]==5 and coffee[2][2]==14)
    sawBins=true
   end
  end
 end
 if mission==8 and clock>7.3 then
  assert(summary[3]==100)
  if summary[8] then update(summary,summary[8]) assert(summary[8][2][2][2]==-1 and hasLabel("LOST")) sawLoss=true end
 end
 if clock<.4 then assert(state[1].Position.Z==-521 and state[2].Z==0 and gate==0) end
 if clock>2.65 and clock<2.95 then assert(gate==0) end
 if clock>4.1 and clock<4.4 then assert(gate==1 and state[1].Position.Y>1541) end
 if clock>.31 and clock<.4 then assert(state[1].Position.Y>1534.5) end
 if mission==4 and clock>7.1 and clock<8 then
  assert(state[3]==100 and state[2].Z==0) softHit=true
 end
 if mission==5 then
  if state[16]>320 and state[16]<490 then
   assert(state[12] and gate==1)
   if state[11]=="RANGE 300 SU" then rangeDenied=true end
  end
  if state[16]>560 and gate==0 then autoClosed=true end
 end
 if mission>0 then
  telemetryZ=state[1].Position.Z telemetryY=state[1].Position.Y
  velocity=state[2].Z
  if state[13] then passed=true end
  if state[6]=="TOUCHDOWN" then landing=true end
  if state[11]=="NO RETRO" then rejection=true end
  if clock>9 and state[9] and math.abs(velocity)<.01 then stopped=true end
  return
 end
 if mission<0 then velocity=state[2].Z return end
 if state[6]=="STRANDED" then damaged=true end
 if not crash and clock>6 and clock<7 then
  assert(state[2].Z< -39)
  if previous~=0 then assert(math.abs(previous-state[2].Z)<.01) coast=true end
  previous=state[2].Z
 end
end
game.RunService={Heartbeat={Wait=function()
 clock+=.025
 local remote=game.ReplicatedStorage.children[1]
 local function pulse(n)return clock>=n and clock<n+.025 end
 if clock<.45 then return .025 end
 if mission==10 then
  remote.OnServerEvent.callback(pl,V(0,0,-1),clock>=4 and clock<5.65,clock>8.3,false,pulse(.5) or pulse(1.6) or pulse(3),clock>.5 and clock<2.4 and 1 or 0)
  assert(clock<9)
  return .025
 end
 if mission==12 then
  remote.OnServerEvent.callback(pl,V(0,0,-1),false,clock>7.5,false,pulse(.5) or pulse(1.6) or pulse(3),clock>.5 and clock<2.4 and 1 or 0,false,false,0,false,false,2)
  assert(clock<8.5)
  return .025
 end
 if mission==11 then
  remote.OnServerEvent.callback(pl,V(0,0,-1),clock>=4 and clock<10.5,clock>11,false,pulse(.5) or pulse(1.6) or pulse(3),clock>.5 and clock<2.4 and 1 or 0)
  assert(clock<12)
  return .025
 end
 if mission>=7 and clock>=9 then
  remote.OnServerEvent.callback(pl,V(0,0,-1),false,true,false,false,0)
  return .025
 end
 if mission==6 and clock>=9 then
  -- Return through the same Z coordinate high above a closed bay, then cross back.
  local dir=clock<16 and V(0,.99,-.1) or clock<25 and V(0,0,1) or V(0,0,-1)
  local gas=(clock>=10 and clock<10.8) or (clock>=20 and clock<22) or clock>=26
  local brake=clock<10 or (clock>=15 and clock<20) or (clock>=24 and clock<26)
  if pulse(25) then assert(telemetryY>1650 and telemetryZ> -560 and gate==0) end
  remote.OnServerEvent.callback(pl,dir,gas,clock>30,brake,pulse(9),0)
  return .025
 end
 if mission==5 and clock>=9 then
  remote.OnServerEvent.callback(pl,V(0,0,-1),false,clock>21,false,pulse(13.5),0,pulse(10))
  return .025
 end
 if clock<9 then
  remote.OnServerEvent.callback(pl,V(0,0,-1),clock>=4 and clock<(crash and 6.7 or 4.9),mission<=0 and clock>8.3,false,pulse(.5) or pulse(1.6) or pulse(3),clock>.5 and clock<2.4 and 1 or 0)
  return .025
 end
 if mission>0 then
  local burn=false local brake=false local request=false local lift=0
  if mission==1 then brake=true
  elseif not stopped then brake=true
  elseif not passed then burn=velocity<19 if mission==3 and telemetryZ> -655 and not openRequest then request=true openRequest=true end
  elseif telemetryZ< -525 then burn=velocity<9 brake=velocity>11
  else brake=true lift=-1 end
  remote.OnServerEvent.callback(pl,V(0,0,1),burn,clock>40 or (mission==1 and clock>10) or (mission>=3 and clock>26),brake,request,lift,mission==2 and passed and telemetryZ> -550)
  assert(clock<42)
  return .025
 end
 remote.OnServerEvent.callback(pl,V(0,0,-1),clock<3.7,clock>7)
 assert(clock<9)
 return .025
end}}
function workspace:Blockcast(cf,size,travel,filter)
 if mission==11 and clock>=7 and clock<7.2 and cf.Position.X>2.9 and travel.Z<0 then return {Distance=.2,Normal=V(0,0,1)} end
 if mission==11 and clock>=10.2 and travel.Z<0 then return {Distance=.2,Normal=V(0,0,1)} end
 if mission==10 and clock>7 and travel.Z<0 then return {Distance=.2,Normal=V(0,0,1)} end
 if mission==8 and clock>7 and cf.Position.X>2.9 and travel.Z<0 then return {Distance=.2,Normal=V(0,0,1)} end
 if mission~=8 and mission<10 and (crash or mission==4) and clock>7 and travel.Z<0 then return {Distance=.2,Normal=V(0,0,1)} end
end
local fly=(function()
${src}
end)()
local function test() fly(pl,b,0,signal,function(_,msg)pl.last=msg end)end
local originsHasNovaO2=origins.planet.hasOxygen
local originsHasJavaO2=origins.java7.hasOxygen
assert(originsHasNovaO2==false and originsHasJavaO2==true,"NOVA-9 must have no O2 and JAVA-7 must be breathable")
-- Unrestricted building: helm-only & loose-block ships now launch with penalty warnings instead of hard refusal
mission=-1
b.blocks={{0,0,0,2}}
assert(script.Parent.Airframe.validate(b.blocks),"helm-only ship must pass validate")
do local an=script.Parent.Airframe.analyze(b.blocks) assert(an.propCount==0 and an.gyroCount==0 and #an.warnings>=2,"helm-only analyze must warn about missing engine and gyro") end
clock=0 velocity=0 test()
assert(velocity< -4 and velocity>= -65.1,"helm-only ship should fly slowly on emergency thrusters (<=65 SU/s)")
b.blocks={{0,0,0,2},{0,0,3,3},{0,0,1,4}}
assert(script.Parent.Airframe.validate(b.blocks),"loose-block ship must pass validate")
do local an=script.Parent.Airframe.analyze(b.blocks) assert(an.unconnectedCount==1,"loose engine must be flagged unconnected") end
clock=0 test()
mission=0 pl.attrs.Credits=0
b.blocks[2][3]=2 clock=0 previous=0 test()
assert(pl.attrs.Credits==15 and coast and not root.Anchored and not char.attrs.Flying)
clock=0 previous=0 crash=true explosions={} test()
assert(damaged and #b.blocks==2 and pl.attrs.Credits==15 and not root.Anchored)
assert(#explosions>=1 and explosions[1].intensity>0.5,"mission 0 expected ShipExplosion with intensity > 0.5")
local m0Removed=3-#b.blocks
local m0Intensity=explosions[1].intensity
clock=0 crash=false mission=1
b.blocks={{0,0,0,2},{0,0,2,3},{0,0,1,4}}
test() assert(rejection and not stopped and velocity< -39)
do
 local blockedEx={{0,0,0,2},{0,0,1,3},{0,0,2,4},{0,0,3,5}}
 local valid=script.Parent.Airframe.validate(blockedEx)
 assert(valid,"unrestricted build: blocked retro behind hull must be allowed")
 local an=script.Parent.Airframe.analyze(blockedEx)
 assert(an.blockedRetroCount==1 and an.blockedEngineCount>=1,"analyze() must flag blocked retro & blocked engine")
end
local retroFree={{0,0,0,2},{0,0,1,3},{0,0,2,4},{1,0,1,5}}
assert(script.Parent.Airframe.validate(retroFree),"relaxed rule: retro beside/behind cockpit with clear exhaust should pass")
table.insert(b.blocks,{0,0,-1,5})
mission=2 clock=0
test()
assert(stopped and passed and landing and gate==0)
mission=3 clock=0 passed=false landing=false stopped=false
test()
assert(not passed and not landing)
mission=4 clock=0 passed=false stopped=false explosions={}
test() assert(softHit and #b.blocks==4 and not landing and #explosions==0)
mission=5 clock=0 landing=false
test() assert(rangeDenied and autoClosed and not landing)
mission=6 clock=0 passed=false
test() assert(not passed and telemetryZ< -580 and telemetryY>1650)
mission=7 clock=0 pl.attrs.Coffee=19
table.insert(b.blocks,{-1,0,0,6}) table.insert(b.blocks,{1,0,0,7}) table.insert(b.blocks,{0,1,1,8})
test()
mission=8 clock=0 crash=true explosions={} test()
assert(#b.blocks==6 and #explosions>=1,"mission 8 expected #b.blocks==6 and >=1 explosion")
mission=9 crash=false clock=0
table.insert(b.blocks,{1,0,2,3}) table.insert(b.blocks,{1,0,1,4})
test()
mission=10 crash=false clock=0 explosions={}
b.blocks={{0,0,0,2},{0,0,2,3},{0,0,1,4},{0,0,-1,5}}
test()
assert(moderateHp and moderateHp>0 and moderateHp<100,"mission 10 expected partial cockpit damage")
assert(#b.blocks==4,"mission 10 expected no blocks destroyed")
assert(#explosions>=1,"mission 10 expected ShipExplosion")
moderateFx=explosions[1]
assert(not moderateFx.catastrophic and moderateFx.blocksBroken==0,"mission 10 expected non-catastrophic explosion with 0 blocks broken")
mission=11 crash=false clock=0 explosions={}
b.blocks={{0,0,0,2},{0,0,2,3},{0,0,1,4},{0,0,-1,5},{1,0,0,3},{2,0,0,4},{1,0,1,3},{1,1,0,6}}
local m11Initial=#b.blocks
test()
local m11Removed=m11Initial-#b.blocks
local m11MaxBlocks=0 local m11MaxIntensity=0 local m11Catastrophic=false
for _,fx in explosions do
 if fx.blocksBroken>m11MaxBlocks then m11MaxBlocks=fx.blocksBroken end
 if fx.intensity>m11MaxIntensity then m11MaxIntensity=fx.intensity end
 if fx.catastrophic then m11Catastrophic=true end
end
assert(#explosions>=1 and m11Catastrophic and m11MaxBlocks>=2,"mission 11 expected catastrophic multi-block splash explosion")
assert(m11Removed>m0Removed,"mission 11 expected strictly more blocks removed than mission 0")
assert(m11MaxIntensity>moderateFx.intensity and m11MaxIntensity>m0Intensity,"mission 11 expected higher explosion intensity than moderate and mission 0 impacts")
mission=12 crash=false clock=0 explosions={}
pl.attrs.Coffee=3 pl.attrs.Ore=2 pl.attrs.RoastedCoffee=0 pl.attrs.GroundCoffee=0 pl.attrs.InfusedCoffee=0
b.blocks={{0,0,0,2},{0,0,1,3},{0,0,2,4},{1,0,0,10},{2,0,0,11},{-1,0,0,13},{-1,0,1,14}}
b.links={{1,6,2},{1,7,2}}
test()
assert((pl.attrs.RoastedCoffee or 0)>=1 or (pl.attrs.InfusedCoffee or 0)>=1,"mission 12 expected coffee roasting/infusion")
assert((pl.attrs.InfusedCoffee or 0)>=1 or (pl.attrs.GroundCoffee or 0)>=1,"mission 12 expected infused or ground coffee")
assert(pl.attrs.Coffee<3,"mission 12 expected raw coffee consumed from cargo")
-- Verify Ship Suit O2 protection while seated with O2
assert((char.attrs.SuitO2 or 0)==100,"seated pilot SuitO2 must stay protected at 100 while ship has O2")
print("Energy, Solar Gen, Coffee Roaster & Grinder/Infuser (CH 2 wiring) OK")
assert(sawBay,"no closed bay recharge") assert(sawDome,"no dome recharge")
assert(sawBins and sawLoss and sawThrust)
print("Kinetic destruction: softHit 0 dmg/0 FX, moderate dmg/FX < high-speed splash multi-block catastrophic FX OK")
print("NOVA-9: Origins.planet config, Origins.products[8] Mining drill, no auto-teleport flight limit, and dist<=720 atmosphere check OK")
print("Closed bay and dome refill, parked and live module inventory, multi-engine flight OK")
print("O2, fuel, coffee, burn and loss of tank capacity on impact OK")
print("Closed bay blocks its own opening only. Both crossings above the roof OK")
print("O release without directional input, soft contact, range lockout, automatic closure and exterior landing refusal OK")
print("Approach: no retro, wrong mounting, braking to rest, clearance, gate crossing, O landing, denial OK")
print("Flight: incomplete, disconnected, launch, thrust, inertia, reward, simulated collision, cockpit loss and recovery passed")
`)
try{cp.execFileSync('tools/luau.exe',[file],{stdio:'inherit'})}finally{fs.unlinkSync(file)}
