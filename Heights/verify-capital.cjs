const fs=require('fs'),cp=require('child_process')
const pre=fs.readFileSync('tools/check-flow.cjs','utf8').split("const pre=`")[1].split("`.replace")[0]
const load=n=>fs.readFileSync('Heights/'+n+'.lua','utf8').replace(/^\uFEFF/,'')
const file='Heights/verify-capital.tmp.luau'
fs.writeFileSync(file,pre+`
cf.__add=function(a,b)return CFrame.new(a.Position+b)end
local _origV=V
V=function(x,y,z) if type(x)=="vector" then return x elseif type(x)=="table" then return x.Position or _origV(0,0,0) end return _origV(x or 0,y or 0,z or 0) end
Vector3.new=V
CFrame.new=function(x,y,z)
 local pos=type(x)=="vector" and x or (type(x)=="table" and x.Position) or _origV(x or 0,y or 0,z or 0)
 return setmetatable({Position=pos,VectorToWorldSpace=function(_,p)return p end},cf)
end
CFrame.fromMatrix=function(pos) return CFrame.new(pos) end
UDim2.new=function() return {} end
function methods:GetDescendants()
 local out={}
 local function walk(node)
  for _,c in node.children or {} do table.insert(out,c) walk(c) end
 end
 walk(self)
 return out
end
cf.__index={RightVector=V(1,0,0),UpVector=V(0,1,0),LookVector=V(0,0,-1),Rotation=CFrame.new(),Inverse=function(a)return CFrame.new(-a.Position)end,PointToObjectSpace=function(a,p)return p-a.Position end,PointToWorldSpace=function(a,p)return a.Position+p end,VectorToObjectSpace=function(_,v)return v end,VectorToWorldSpace=function(_,v)return v end,ToObjectSpace=function(a,b)return CFrame.new(b.Position-a.Position)end}
CFrame.Angles=function()return CFrame.new()end
CFrame.lookAt=function(at)return CFrame.new(at)end
local origReq=require
local CB=(function()
${load('CapitalBlocks')}
end)()
local origins=(function()
${load('Origins')}
end)()
game.ReplicatedStorage.CapitalBlocks=CB
game.ReplicatedStorage.Origins=origins
do
 local _origGS=game.GetService
 game.GetService=function(self,name)
  if name=="ReplicatedStorage" then return game.ReplicatedStorage end
  return _origGS and _origGS(self,name)
 end
end
game.ReplicatedStorage.FindFirstChild=function(self,name) return rawget(self,name) end
local script={Parent={CapitalBlocks=CB}}
local function require(m) if m==CB then return CB elseif m==origins then return origins end return m end
local Airframe=(function()
${load('Airframe')}
end)()
local SW=(function()
${load('ShipWeapons')}
end)()
local OS=(function()
${load('OrbitalStation')}
end)()

-- 1. Verify exact 169 unique blocks across 8 categories (incl. Tier I-V families 1..169)
assert(#CB.categories==8,"expected 8 categories")
assert(#CB.blocks==169,"expected EXACTLY 169 blocks, got "..#CB.blocks)
local seenCats={}
for i=1,169 do
 local sp=CB.get(i)
 assert(sp and sp.id==i and type(sp.name)=="string" and sp.price>0,"invalid block "..i)
 assert(type(CB.mass(i))=="number" and CB.mass(i)>0,"block "..i.." must have strictly positive CB.mass")
 local fd=CB.friendlyDesc(i)
 assert(type(fd)=="string" and #fd>0,"block "..i.." must have non-empty CB.friendlyDesc")
 assert(type(CB.tier)=="function" and type(CB.statsLines)=="function","CB.tier / CB.statsLines missing")
 seenCats[sp.cat]=true
end
for _,depId in {9,37,40,41,45,47,49,51,53,55,84,86,89,90,92,93,116,117,121,146,148,149,150} do
 assert(CB.get(depId).deprecated==true,"legacy block "..depId.." must be deprecated=true")
end
assert(CB.tier(151)==5 and CB.tier(158)==5 and CB.tier(161)==5 and CB.tier(169)==5 and CB.get(169).blackMarketOnly,"Tier V BM blocks mismatch")
assert(#CB.statsLines(151)>=2,"CB.statsLines must return stat lines")
assert(type(CB.renderPreview)=="function" and type(CB.renderItemPreview)=="function" and type(CB.friendlyDesc)=="function","CB universal preview helpers missing")
assert(CB.ENGINE_PIPE_MIN_BLOCKS==6 and CB.get(41).conveyor==true and CB.get(77).conveyor==true,"CB pipe threshold or 41/77 conveyor flags missing")
assert(origins.coffeeGrades[2].sellPerKg==85 and origins.coffeeGrades[6].sellPerKg==155,"harder coffeeGrades sellPerKg mismatch")
assert(#origins.coffeeGrades==20 and #origins.planets==5 and origins.blackMarket.bonus==1.65,"5 planets / 20 coffee grades / Black Market +65% mismatch")
assert(origins.planets[1].minToolTier==1 and origins.planets[2].minToolTier==1 and origins.planets[3].minToolTier==2 and origins.planets[4].minToolTier==3 and origins.planets[5].minToolTier==4,"planet minToolTier mismatch")
assert(type(origins.suitUpgrades)=="table" and #origins.suitUpgrades==5 and origins.suitUpgrades[5].maxO2==550,"suitUpgrades I-V mismatch")
assert(#origins.handTools==5 and origins.handTools[5].blackMarketOnly==true,"handTools I-V mismatch")
assert(CB.get(143).miningTier==1 and CB.get(144).miningTier==2 and CB.get(145).miningTier==3 and CB.get(147).miningTier==4 and CB.get(152).miningTier==5,"drill miningTier I-V mismatch")
assert(CB.get(8).cargo==100 and CB.get(118).cargo==250 and CB.get(119).cargo==500 and CB.get(120).cargo==1000 and CB.get(153).cargo==2000,"cargo tier capacities mismatch")
assert(origins.PLAYER_CARGO_CAP_KG==25 and origins.BLACK_MARKET_MAP_COST==40000,"player cap or BM map cost mismatch")
-- Verify all 169 blocks conveyorPort grid-cell center alignment
do
 local portCount,badPorts=0,0
 local convPortCounts={}
 local function validCenters(s)
  if s==1 then return {0} elseif s==2 then return {-1.5,1.5} else return {-3,0,3} end
 end
 local function nearAny(val,list)
  for _,c in list do if math.abs(val-c)<=0.001 then return true end end
  return false
 end
 for i=1,169 do
  local sp=CB.get(i)
  convPortCounts[i]=0
  CB.sculpt(i,0,0,0,0,function() return Instance.new("Part") end,{
   onPort=function(kind,dx,dy,dz,face,sx,sy,sz)
    portCount+=1
    convPortCounts[kind]=(convPortCounts[kind] or 0)+1
    local expectedN
    if face=="+X" or face=="-X" then
     expectedN=(face=="+X" and 1 or -1)*(sx*1.5-0.06)
     if math.abs(dx-expectedN)>0.001 or not nearAny(dy,validCenters(sy)) or not nearAny(dz,validCenters(sz)) then badPorts+=1 end
    elseif face=="+Y" or face=="-Y" then
     expectedN=(face=="+Y" and 1 or -1)*(sy*1.5-0.06)
     if math.abs(dy-expectedN)>0.001 or not nearAny(dx,validCenters(sx)) or not nearAny(dz,validCenters(sz)) then badPorts+=1 end
    else
     expectedN=(face=="+Z" and 1 or -1)*(sz*1.5-0.06)
     if math.abs(dz-expectedN)>0.001 or not nearAny(dx,validCenters(sx)) or not nearAny(dy,validCenters(sy)) then badPorts+=1 end
    end
   end
  })
  if sp.conveyor then
   assert((convPortCounts[i] or 0)>=1,"conveyor block "..i.." ("..sp.name..") has 0 conveyorPorts")
  end
 end
 assert(portCount>=100 and badPorts==0,"conveyorPort grid-center audit failed: ports="..portCount.." bad="..badPorts)
end
-- Verify engine maxSpeed progression (Tier I-V: 300 -> 380 -> 480 -> 600 -> 960 SU/s)
assert(CB.maxSpeed(3)==300 and CB.maxSpeed(48)==380,"Tier I/II thruster maxSpeed mismatch")
assert(CB.maxSpeed(50)==480 and CB.maxSpeed(52)==600 and CB.maxSpeed(151)==960,"Tier III-V thruster maxSpeed mismatch")
assert(CB.isEngine(151) and CB.get(151).blackMarketOnly and CB.get(151).tier==5,"Tier V engine 151 flags mismatch")
-- Verify new drills 143..147 + starter-friendly 143 (no requiresTool gate) + sculpt geometry
for i=143,149 do
 local count=0
 CB.sculpt(i,0,0,0,0,function() count+=1 return Instance.new("Part") end)
 assert(count>=3,"new block "..i.." did not sculpt cleanly")
end
for i=143,147 do
 local sp=CB.get(i)
 assert(CB.isDrill(i) and sp.conveyor==true and sp.role=="drill","new drill "..i.." missing flags")
 assert(CB.defaultChannel(i)==1,"new drill "..i.." should default to CH 1")
end
assert(CB.get(143).requiresTool==nil,"Mining Drill Tier I (143) must have NO requiresTool gate")
assert((CB.get(144).beanBonus or 1)>=1.25 and (CB.get(147).beanBonus or 1)>=1.75 and (CB.get(152).beanBonus or 1)>=2.25,"bonus bean drills mismatch")
-- Verify Origins O2 atmosphere & Coffee Exchange metadata
assert(origins.planet.hasOxygen==false and origins.java7.hasOxygen==true,"planet hasOxygen flags mismatch")
assert(origins.coffeeExchange and origins.coffeeExchange.bonus==1.25,"coffeeExchange bonus metadata missing")
for i=101,105 do
 local sp=CB.get(i)
 assert(sp.isPipe and sp.conveyor and sp.role=="pipe","pipe block "..i.." missing flags")
end
for i=106,115 do
 local sp=CB.get(i)
 assert(sp.isDecor and sp.role=="decor","decor block "..i.." missing flags")
 if i<=110 then
  assert(sp.decorSize=="1×1" and CB.sizeLabel(i)=="1×1","decor block "..i.." should be 1×1")
 else
  assert(sp.decorSize=="2×2" and CB.sizeLabel(i)=="2×2","decor block "..i.." should be 2×2")
 end
 local count=0
 local function partFn() count+=1 return Instance.new("Part") end
 CB.sculpt(i,0,0,0,0,partFn)
 assert(count>=1,"decor block "..i.." did not sculpt any parts")
end
for i=116,121 do
 local sp=CB.get(i)
 assert(sp.isStorage and sp.role=="cargo" and sp.conveyor and (sp.cargo or 0)>=20,"storage block "..i.." missing flags/cargo")
 for r=0,3 do
  local count=0
  local function partFn() count+=1 return Instance.new("Part") end
  CB.sculpt(i,r,0,0,0,partFn)
  assert(count>=4,"storage block "..i.." rot "..r.." did not sculpt cleanly")
 end
end
for i=122,140 do
 local sp=CB.get(i)
 assert(sp.isDecor and sp.role=="decor","interior block "..i.." missing decor flags")
 for r=0,3 do
  local count=0
  local function partFn() count+=1 return Instance.new("Part") end
  CB.sculpt(i,r,0,0,0,partFn)
  assert(count>=4,"interior block "..i.." rot "..r.." did not sculpt cleanly")
 end
end
assert(CB.get(139).airtight==true,"Panoramic Glass Wall 139 must be airtight")
-- Verify Drop-Down Boarding Ramp Doors 141 & 142 + Dual-Helm Airframe + Action Wiring
for i=141,142 do
 local sp=CB.get(i)
 assert(sp.role=="rampDoor" and sp.airtight==true,"ramp door "..i.." missing flags")
 local sawRamp=false
 CB.sculpt(i,0,0,0,0,function()
  local pt=Instance.new("Part")
  local origSet=pt.SetAttribute
  pt.SetAttribute=function(self,k,v) if k=="RampPart" and v==true then sawRamp=true end origSet(self,k,v) end
  return pt
 end)
 assert(sawRamp,"ramp door "..i.." did not tag RampPart")
end
assert(CB.isControllable(123) and CB.isControllable(141) and CB.isControllable(142) and CB.isControllable(82),"wireable action kinds missing")
assert(CB.actionLabel(123)=="FLUSH TOILET" and CB.actionLabel(141)=="DROP RAMP","actionLabel mismatch")
assert(CB.weaponMagSize(74)==24 and CB.weaponMagSize(75)==10,"weaponMagSize mismatch")
for _,cat in CB.categories do assert(seenCats[cat.id],"empty category "..cat.id) end
-- 1b. Verify pure-Luau Conveyor Graph BFS (incl. drill, fuel, O2, engine, airVent, cargo chains)
do
 local unpiped={{0,0,0,2},{0,0,1,3},{0,0,2,4},{5,0,0,13},{8,0,0,74},{12,0,0,143},{16,0,0,7},{20,0,0,6}}
 local g0=CB.computeConveyorGraph(unpiped)
 assert(not g0.roasterFed[4] and not g0.weaponFed[5] and not g0.drillFed[6] and not g0.fuelTankFed[7] and not g0.o2TankFed[8] and #g0.warnings>=5,"unpiped modules should warn")
 local piped={{0,0,0,2},{1,0,0,101},{2,0,0,13},{3,0,0,101},{4,0,0,14},{5,0,0,101},{6,0,0,74},{7,0,0,78},{8,0,0,101},{9,0,0,143},{10,0,0,8},{11,0,0,7},{12,0,0,3},{13,0,0,6},{14,0,0,82}}
 local g1=CB.computeConveyorGraph(piped)
 assert(g1.roasterFed[3] and g1.infuserFed[5] and g1.weaponFed[7] and g1.drillFed[10] and g1.drillTarget[10]=="CARGO" and g1.fuelTankFed[12] and g1.engineFuelFed[13] and g1.o2TankFed[14] and g1.airVentFed[15] and #g1.warnings==0,"piped network should feed all modules cleanly")
 local cockpitOnly={{0,0,0,2},{1,0,0,101},{2,0,0,143}}
 local g2=CB.computeConveyorGraph(cockpitOnly)
 assert(g2.drillFed[3] and g2.drillTarget[3]=="COCKPIT","drill piped only to cockpit should report COCKPIT target")
 local anLight=Airframe.analyze({{0,0,0,2},{0,0,1,3},{0,0,2,4}})
 local anHeavy=Airframe.analyze({{0,0,0,2},{0,0,1,3},{0,0,2,4},{1,0,0,21},{2,0,0,21},{3,0,0,21},{4,0,0,21}})
 assert(anLight.totalMass>0 and anHeavy.totalMass>anLight.totalMass and anHeavy.accelPreview<anLight.accelPreview,"heavier ship must have lower accelPreview")
 local anFast=Airframe.analyze({{0,0,0,2},{0,0,1,149},{0,0,2,4}})
 assert(anLight.maxSpeed==300 and anFast.maxSpeed==520,"Airframe.analyze maxSpeed mismatch")
end

-- 2. Verify unrestricted Airframe rules + penalties via analyze() + multi-cell + rotations + Bridge Chair
-- Retro behind cockpit passes when exhaust is clear
assert(Airframe.validate({{0,0,0,2},{0,0,1,3},{0,0,2,4},{1,0,1,5}}),"retro beside/behind cockpit should pass when clear")
-- Retro blocked directly in front is now ALLOWED, but analyze() reports blockedRetroCount penalty!
do
 local blockedShip={{0,0,0,2},{0,0,1,3},{0,0,2,4},{0,0,3,5}}
 assert(Airframe.validate(blockedShip),"unrestricted build: blocked retro should still be allowed")
 local info=Airframe.analyze(blockedShip)
 assert(info.blockedRetroCount==1 and info.blockedEngineCount>=1,"analyze() must flag blocked retro and blocked engine exhaust")
 assert(#info.warnings>=2,"analyze() must emit penalty warnings for blocked retro/engine")
end
-- Captain's Bridge Chair (59) & Armored Bridge Cockpit (60) accepted as helm
assert(Airframe.validate({{0,0,0,59},{0,0,1,3},{0,0,2,4}}),"Bridge Chair 59 should be valid helm")
assert(Airframe.validate({{0,0,0,60},{0,0,2,3},{0,0,3,4}}),"Armored Cockpit 60 should be valid helm")
-- Open Bridge Chair ignores front block windscreen check
assert(Airframe.validate({{0,0,0,59},{0,0,-1,1},{0,0,1,3},{0,0,2,4}}),"Open Bridge Chair should ignore windscreen check")
-- Unrestricted helms: 2 or 3 helms both pass now!
assert(Airframe.validate({{0,0,0,2},{1,0,0,59},{0,0,1,3},{0,0,2,4}}),"Dual helm (2+59) must pass")
assert(Airframe.validate({{0,0,0,2},{1,0,0,59},{-1,0,0,59},{0,0,1,3},{0,0,2,4}}),"3 helms must pass under unrestricted building")
assert(Airframe.analyze({{0,0,0,2},{1,0,0,59},{-1,0,0,59},{0,0,1,3},{0,0,2,4}}).helmCount==3,"analyze() must count all 3 helms")
-- Multi-cell overlap detection (2x2x2 Fusion Reactor 44 vs Hull 1) still fails!
assert(not Airframe.validate({{0,0,0,59},{0,0,1,44},{1,1,2,1},{0,0,-1,4}}),"overlapping 2x2x2 block should fail")
-- Rotation footprint swaps sx and sz on odd rotations (Hangargate 33 is 3x2x1 -> 1x2x3 at rot=1)
local sx0,sy0,sz0=CB.size(33,0)
local sx1,sy1,sz1=CB.size(33,1)
assert(sx0==3 and sz0==1 and sx1==1 and sz1==3,"rotation should swap X/Z footprint")

-- 3. Verify 3D BFS flood-fill pressurization
local room={}
for x=-1,1 do for y=-1,1 do for z=-1,1 do
 if x==0 and y==0 and z==0 then
  table.insert(room,{x,y,z,82}) -- Air Vent inside!
 elseif x==0 and y==0 and z==-1 then
  table.insert(room,{x,y,z,32}) -- Airlock Door!
 else
  table.insert(room,{x,y,z,18}) -- Airtight hull shell
 end
end end end
local doorIdx
for i,blk in room do if blk[4]==32 then doorIdx=i end end
local pClosed=CB.computePressurization(room,{})
assert(pClosed.cellCount>=1 and pClosed.sealedPockets>=1 and not pClosed.breached,"sealed room with closed door + vent must be pressurized")
local pOpen=CB.computePressurization(room,{[doorIdx]=true})
assert(pOpen.cellCount==0 and pOpen.breached,"opening airlock door must depressurize room!")
-- Remove a center face wall block (1,0,0) -> depressurized!
local roomBreach={}
for _,blk in room do
 if not (blk[1]==1 and blk[2]==0 and blk[3]==0) then table.insert(roomBreach,blk) end
end
local pBreach=CB.computePressurization(roomBreach,{})
assert(pBreach.cellCount==0 and pBreach.breached,"removing hull wall must depressurize room!")

-- 4. Verify Aetheria Orbital Yard + 6 Landing Pads + 4 Mega-Bays + Line S1 Shuttle
local hb=event()
game.RunService={Heartbeat=hb}
workspace.GetServerTimeNow=function()return 0 end
local signal=Instance.new("RemoteEvent")
OS(signal)
local station=workspace:FindFirstChild("OrbitalStation")
assert(station,"Workspace.OrbitalStation missing")
assert(#OS.landingPads==6,"expected 6 Aetheria landing pads")
local bayCount=0 for k=13,16 do if OS.capitalBays[k] then bayCount+=1 end end
assert(bayCount==4,"expected 4 Aetheria mega-bays 13..16")
assert(OS.titanBay==17 and OS.titanLeaseFee==25000 and OS.capitalBays[17],"expected Titan Mega-Yard Bay 17 (25,000 fee)")
local tlim=OS.capitalBays[17].gridLimits
assert(tlim[1]==12 and tlim[2]==14 and tlim[3]==17,"Titan Bay 17 gridLimits mismatch")
local foundBay17=false
for _,d in station:GetDescendants() do if d.Name=="CapitalBay_17" then foundBay17=true break end end
assert(foundBay17,"expected CapitalBay_17 model")
local foundTerms={}
for _,d in station:GetDescendants() do
 if d.Name=="CapitalFoundry" or d.Name=="ArmoryTerminal" or d.Name=="OrbitalExchange" then foundTerms[d.Name]=true end
end
assert(foundTerms.CapitalFoundry and foundTerms.ArmoryTerminal and foundTerms.OrbitalExchange,"expected all 3 orbital commerce terminals")
local shuttle
for _,d in station:GetDescendants() do if d.Name=="LineS1_Shuttle" then shuttle=d break end end
assert(shuttle,"expected LineS1_Shuttle")
local seatCount=0
for _,c in shuttle:GetDescendants() do if c.ClassName=="Seat" then seatCount+=1 end end
assert(seatCount==8,"expected 8 seats on LineS1_Shuttle, got "..seatCount)

-- 4b. Titan Bay 17 East-Wing relocation & north launch corridor anti-obstruction check
assert(OS.capitalBays[17].center.X==2460 and OS.capitalBays[17].center.Z==-3395,"Titan Bay 17 must sit in East Wing (2460, -3395), got "..tostring(OS.capitalBays[17].center.X)..","..tostring(OS.capitalBays[17].center.Z))
local bc17=station:GetAttribute("BayCenter17")
assert(bc17 and math.abs(bc17.X-2460)<0.05 and math.abs(bc17.Y-2650.4)<0.05 and math.abs(bc17.Z-(-3395))<0.05,"station BayCenter17 must match (2460, 2650.4, -3395)")
local bs17=station:GetAttribute("BaySpawn17")
assert(bs17 and bs17.X>=2450,"station BaySpawn17 X must be >= 2450, got "..tostring(bs17 and bs17.X))
local bayHW={[13]=28,[14]=28,[15]=28,[16]=28,[17]=46}
local bayZBounds={[13]={-3411,-3339},[14]={-3411,-3339},[15]={-3411,-3339},[16]={-3411,-3339},[17]={-3458,-3332}}
for a=13,17 do
 local ba=OS.capitalBays[a]
 assert(ba and ba.center,"missing capitalBay "..a)
 assert(ba.center.Z>=bayZBounds[a][1] and ba.center.Z<=bayZBounds[a][2],"capitalBay "..a.." Z out of expected bounds: "..tostring(ba.center.Z))
 for b=13,17 do
  if a~=b then
   local bb=OS.capitalBays[b]
   if bb.center.Z<ba.center.Z then
    local dx=math.abs(ba.center.X-bb.center.X)
    assert(dx>=bayHW[a]+bayHW[b],"north launch corridor obstructed: bay "..b.." overlaps bay "..a.." (dx="..tostring(dx).." < "..tostring(bayHW[a]+bayHW[b])..")")
   end
  end
 end
end

-- 4c. Line S1 Skybus, Captain Milo, Doors/Ramp, Ticket Gates, Kiosks & Boards contract
local s1=station:FindFirstChild("LineS1_ShuttleSystem")
assert(s1,"expected LineS1_ShuttleSystem inside OrbitalStation")
assert(type(s1:GetAttribute("Epoch"))=="number","LineS1_ShuttleSystem Epoch must be a number")
assert(s1:GetAttribute("Cycle")==90,"LineS1_ShuttleSystem Cycle must be 90")
assert(s1:GetAttribute("DockTime")==18,"LineS1_ShuttleSystem DockTime must be 18")
assert(s1:GetAttribute("FlightTime")==27,"LineS1_ShuttleSystem FlightTime must be 27")
assert(s1:GetAttribute("TicketPrice")==15,"LineS1_ShuttleSystem TicketPrice must be 15")
local s1ByName,s1GateCount,s1SeatRemote={},0,nil
for _,d in s1:GetDescendants() do
 s1ByName[d.Name]=d
 if d.Name=="S1Seat" and d.ClassName=="RemoteEvent" then s1SeatRemote=d end
 if d.Name=="TicketGateWall" and d:GetAttribute("S1TicketGate")==true then s1GateCount+=1 end
end
assert(s1SeatRemote,"expected S1Seat RemoteEvent under LineS1_ShuttleSystem")
assert(s1ByName.LineS1_Shuttle,"expected LineS1_Shuttle under LineS1_ShuttleSystem")
local shuttleByName,s1ShuttleSeats={},0
for _,d in s1ByName.LineS1_Shuttle:GetDescendants() do
 shuttleByName[d.Name]=d
 if d.ClassName=="Seat" then
  s1ShuttleSeats+=1
  assert(d.Disabled==true,"LineS1_Shuttle Seat "..d.Name.." must be Disabled=true so players use S1Seat like Meridian T1")
 end
end
assert(s1ShuttleSeats==8,"expected exact 8 Seat instances on LineS1_Shuttle, got "..s1ShuttleSeats)
-- Anti-clipping clearance: nacelle outer edge (-7.775) must stay clear outside pier curb & Bezier P1/P2 swing east
local s1p0,s1p1,s1p2,s1p3=s1:GetAttribute("P0"),s1:GetAttribute("P1"),s1:GetAttribute("P2"),s1:GetAttribute("P3")
assert(s1p0 and s1p0.X-7.775>=110.0,"Skybus P0 nacelle clips Aster pier curb: "..tostring(s1p0 and s1p0.X))
assert(s1p3 and s1p3.X-7.775>=2206.5,"Skybus P3 nacelle clips Aetheria pier curb: "..tostring(s1p3 and s1p3.X))
assert(s1p1 and s1p1.X>s1p0.X,"Skybus P1 must clear east of Aster pier")
assert(s1p2 and s1p2.X>s1p3.X,"Skybus P2 must approach east of Aetheria pier")
for _,reqName in {"BusDriver","DriverHead","DriverWaveArm","DoorL","DoorR","BoardRamp"} do
 assert(shuttleByName[reqName],"LineS1_Shuttle missing required part/model: "..reqName)
end
assert(s1GateCount==2,"expected exact 2 TicketGateWall parts with S1TicketGate==true, got "..s1GateCount)
for _,reqName in {"S1TicketKiosk_Aster","S1TicketKiosk_Aetheria","S1Board_1","S1Board_2"} do
 assert(s1ByName[reqName],"LineS1_ShuttleSystem missing required object: "..reqName)
end
assert(OS.asterShuttlePos and OS.asterShuttlePos.X>90 and OS.asterShuttlePos.Z>-100,"old Dry Docks shuttle pad must be gone (X>90, Z>-100), got "..tostring(OS.asterShuttlePos and OS.asterShuttlePos.X)..","..tostring(OS.asterShuttlePos and OS.asterShuttlePos.Z))

-- 5. Verify ShipWeapons session, door toggle, gravity, weapons, piped refinery & XL Alba/Java coffee
local shipPl=Instance.new("Player") shipPl.UserId=42
shipPl:SetAttribute("Ore",10) shipPl:SetAttribute("Coffee",10) shipPl:SetAttribute("RoastedCoffee",0) shipPl:SetAttribute("GroundCoffee",0) shipPl:SetAttribute("InfusedCoffee",0) shipPl:SetAttribute("RefinedAlloy",0)
shipPl:SetAttribute("AlbaRaw",1000) shipPl:SetAttribute("AlbaRoasted",0) shipPl:SetAttribute("JavaRaw",1000) shipPl:SetAttribute("JavaRoasted",0)
local b={owner=shipPl,blocks=room,doorStates={},build=Instance.new("Model")}
table.insert(b.blocks,{2,0,0,8}) -- Cargo pod conveyor source!
table.insert(b.blocks,{3,0,0,101}) -- 1x1 Conveyor Pipe!
table.insert(b.blocks,{4,0,0,91}) -- Refinery (piped!)
table.insert(b.blocks,{6,0,0,101}) -- 1x1 Conveyor Pipe!
table.insert(b.blocks,{7,0,0,94}) -- XL Roaster (piped!)
table.insert(b.blocks,{9,0,0,81}) -- Gravity Gen
local sess=SW.newSession(shipPl,b,1,signal,function()end)
assert(sess.pressurized,"ShipWeapons session should start pressurized")
SW.toggleDoor(sess,b,doorIdx,true)
assert(not sess.pressurized and sess.breachAlert,"opening door via ShipWeapons must breach pressure")
SW.toggleDoor(sess,b,doorIdx,false)
assert(sess.pressurized,"closing door must re-pressurize")
local bins={{{1,180,180}},{{1,100,100}},{{1,10,25}},{{1,500,500}}}
local function adjust(bank,delta) bank[1][2]=math.clamp(bank[1][2]+delta,0,bank[1][3]) end
local function totals(bank) return bank[1][2],bank[1][3] end
local hp={} for i=1,#b.blocks do hp[i]=100 end
SW.stepIndustry(sess,b,shipPl,10,hp,500,bins,adjust,totals,function()return true end,function()end)
SW.stepIndustry(sess,b,shipPl,14,hp,500,bins,adjust,totals,function()return true end,function()end)
assert((shipPl:GetAttribute("RefinedAlloy") or 0)>=1,"Refinery should produce RefinedAlloy")
assert((shipPl:GetAttribute("JavaRoasted") or 0)==100 and (shipPl:GetAttribute("JavaRaw") or 0)==0,"XL Roaster should roast 1000g JavaRaw -> 100g JavaRoasted")
assert((shipPl:GetAttribute("AlbaRoasted") or 0)==100 and (shipPl:GetAttribute("AlbaRaw") or 0)==0,"XL Roaster should roast 1000g AlbaRaw -> 100g AlbaRoasted")

-- 6. Verify Unified Pooled Ammo (10/1200+), Drop-Down Ramp breach, Wired Toilet Flush & StepOxygen
do
 local fxLog={}
 local fxSig={FireAllClients=function(_,_,k,d) table.insert(fxLog,{k,d}) end,FireClient=function()end}
 local shipModel=Instance.new("Model")
 local rampLeaf=Instance.new("Part",shipModel) rampLeaf.Name="RampLeaf" rampLeaf:SetAttribute("Module",4) rampLeaf:SetAttribute("RampPart",true) rampLeaf.CanCollide=true
 local dShip={
  owner=shipPl,
  build=shipModel,
  blocks={{0,0,0,2},{1,0,0,12},{2,0,0,123},{3,0,0,141},{4,0,0,75},{5,0,0,78},{6,0,0,120},{7,0,0,82}},
  doorStates={},
  links={{2,3,2},{2,4,3},{2,8,1}},
 }
 local ds=SW.newSession(shipPl,dShip,1,fxSig,function()end)
 assert(ds.ammoReserveMax>=1920,"expected pooled ammo reserve >= 1920 (120+600+1200), got "..tostring(ds.ammoReserveMax))
 assert(ds.turrets[5] and ds.turrets[5].magMax==10 and ds.turrets[5].mag==10,"turret 75 should have mag 10")
 -- Fire wired toilet flush (CH 2) and drop-down ramp (CH 3)
 local trigT=SW.triggerChannelActions(ds,dShip,2,2,shipPl,CFrame.new(),10)
 assert(trigT==1 and fxLog[1][1]=="ShipActionFX" and fxLog[1][2][1]=="ToiletFlush","toilet flush trigger failed")
 local trigR=SW.triggerChannelActions(ds,dShip,2,3,shipPl,CFrame.new(),11)
 assert(trigR==1 and ds.doors[4].open==true and rampLeaf.CanCollide==true,"ramp door must open and stay walkable")
 -- StepOxygen drains SuitO2 in vacuum and recharges when safe
 local o2Char=Instance.new("Model")
 local o2Root=Instance.new("Part",o2Char) o2Root.Position=V(0,0,0) o2Char.PrimaryPart=o2Root
 local o2Hum=Instance.new("Humanoid",o2Char) o2Hum.Health=100
 local o2Pl={Character=o2Char,UserId=42}
 o2Char:SetAttribute("SuitO2",100)
 SW.stepOxygen(ds,dShip,CFrame.new(),{100,100,100,100,100,100,100,100},bins,adjust,2.0,{o2Pl},false)
 assert((o2Char:GetAttribute("SuitO2") or 100)<100 and o2Char:GetAttribute("CabinO2State")=="VACUUM","SuitO2 should drain in vacuum")
 local drained=o2Char:GetAttribute("SuitO2")
 SW.stepOxygen(ds,dShip,CFrame.new(),{100,100,100,100,100,100,100,100},bins,adjust,1.0,{o2Pl},true)
 assert((o2Char:GetAttribute("SuitO2") or 0)>drained and o2Char:GetAttribute("CabinO2State")=="PRESSURIZED","SuitO2 should recharge in safe atmo")
end

print("Capital: 169 blocks (Tiers I-V, 23 deprecated), CB.tier/statsLines, Mass/Speed tiers, Full Pipe Graph, Dual-Helm, Pooled Ammo, Wired Toilet/Ramp, Titan Bay 17 (25k) & 5-planet coffee OK")
`)
try{
 cp.execFileSync('tools/luau.exe',[file],{stdio:'inherit'})
 const transitView=fs.readFileSync('Heights/TransitView.lua','utf8')
 for(const tok of ['Line T2','Espresso','S1 local skybus','DriverWaveArm','CommuterBot_','S1TicketGate']){
  if(!transitView.includes(tok)) throw new Error(`TransitView.lua missing required marker: ${JSON.stringify(tok)}`)
 }
 const s1Idx=transitView.indexOf('S1 local skybus')
 const guard='if workspace:GetAttribute("AsterMap") then return true end'
 const guardIdx=transitView.indexOf(guard)
 if(guardIdx<0) throw new Error(`TransitView.lua missing guard: ${guard}`)
 if(s1Idx>=guardIdx) throw new Error(`TransitView.lua "S1 local skybus" block (idx ${s1Idx}) must appear before ${guard} (idx ${guardIdx})`)
 console.log('TransitView: Line T2, Espresso, S1 local skybus (pre-AsterMap), DriverWaveArm, CommuterBot_, S1TicketGate OK')
 const visitSrc=fs.readFileSync('Heights/Visit.client.lua','utf8')
 for(const tok of ['TonemapperPreset.Default','Threshold=2.6','ExposureCompensation=-0.35']){
  if(!visitSrc.includes(tok)) throw new Error(`Visit.client.lua missing anti-flash lighting marker: ${JSON.stringify(tok)}`)
 }
 if(visitSrc.includes('safeVoice(')) throw new Error('Visit.client.lua still contains undefined safeVoice(')
 const cabinSrc=fs.readFileSync('Heights/Cabin.client.lua','utf8')
 if(cabinSrc.includes(':WaitForChild("L2")')) throw new Error('Cabin.client.lua still has unbounded WaitForChild("L2")')
 console.log('Visit.client: ACES TonemapperPreset.Default, Bloom Threshold=2.6, ExposureCompensation=-0.35, no safeVoice, Cabin safe L2 OK')
}finally{fs.unlinkSync(file)}
