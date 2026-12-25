local V,F=Vector3.new,CFrame.new
local run=game:GetService("RunService")
local remote=Instance.new("RemoteEvent")
remote.Name="VectorControl"
remote.Parent=game.ReplicatedStorage
local function mag(v) return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end
local function unit(v) local m=mag(v) return m>1e-5 and v/m or V(0,1,0) end
local function vdot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local P_CENTER,P_RAD,P_SOI,P_ATMO,P_NAME,P_HAS_O2=V(0,2200,-10000),560,1500,720,"NOVA-9",false
local J_CENTER,J_RAD,J_SOI,J_ATMO,J_NAME,J_HAS_O2=V(-6500,2400,-6800),500,1400,680,"JAVA-7",true
local A_CENTER,A_NAME,A_PAD_RAD=V(2200,2650,-3200),"AETHERIA",240
local BM_CENTER,BM_NAME,BM_PAD_RAD,BM_SAFE_RAD=V(-18500,28500,-135000),"OBSIDIAN RIFT",260,240
local PLANET_LIST={
 {name="NOVA-9",center=V(0,2200,-10000),radius=560,soi=1500,atmo=720,gravity=128,coffee="Alba",hasOxygen=false,minToolTier=1},
 {name="JAVA-7",center=V(-6500,2400,-6800),radius=500,soi=1400,atmo=680,gravity=118,coffee="Java",hasOxygen=true,minToolTier=1},
 {name="CRYO-4",center=V(16500,17800,-24500),radius=1050,soi=2600,atmo=1320,gravity=162,coffee="Cryo",hasOxygen=false,minToolTier=2},
 {name="PYRO-X",center=V(-21500,-14500,-26500),radius=1280,soi=3100,atmo=1600,gravity=188,coffee="Pyro",hasOxygen=false,minToolTier=3},
 {name="AETHER-9",center=V(21500,11800,28000),radius=1450,soi=3500,atmo=1820,gravity=205,coffee="Aether",hasOxygen=true,minToolTier=4},
}
local TITAN_SORTIE_BASE,TITAN_SORTIE_PER_BLOCK,TITAN_SORTIE_CAP,TITAN_COOP_BONUS,TITAN_MINING_MULT=120,4,650,0.50,1.5
local SELL_PRICES={
 Ore=5,Coffee=4,RoastedCoffee=12,GroundCoffee=24,InfusedCoffee=52,RefinedAlloy=20,
 AlbaRaw=5,AlbaRoasted=85,AlbaGround=170,AlbaInfused=340,
 JavaRaw=9,JavaRoasted=155,JavaGround=310,JavaInfused=620,
 CryoRaw=18,CryoRoasted=320,CryoGround=640,CryoInfused=1280,
 PyroRaw=32,PyroRoasted=560,PyroGround=1120,PyroInfused=2240,
 AetherRaw=55,AetherRoasted=950,AetherGround=1900,AetherInfused=3800,
}
do
 local ok,cat=pcall(function()return require(game.ReplicatedStorage.Origins)end)
 if ok and type(cat)=="table" then
  if type(cat.commodities)=="table" then
   for _,it in cat.commodities do
    if type(it)=="table" and it.key and type(it.sell)=="number" then SELL_PRICES[it.key]=it.sell end
   end
  end
  if type(cat.coffeeGrades)=="table" then
   for _,it in cat.coffeeGrades do
    if type(it)=="table" and it.key and type(it.sellPerKg)=="number" then SELL_PRICES[it.key]=it.sellPerKg end
   end
  end
  if type(cat.planet)=="table" then
   local p=cat.planet
   P_CENTER=V(p.center[1],p.center[2],p.center[3])
   P_RAD=p.radius P_SOI=p.soi P_ATMO=p.atmo P_NAME=p.name
   if p.hasOxygen~=nil then P_HAS_O2=p.hasOxygen==true end
  end
  if type(cat.planets)=="table" then
   local loaded={}
   for _,p in cat.planets do
    if type(p)=="table" and type(p.center)=="table" then
     local ctr=V(p.center[1],p.center[2],p.center[3])
     table.insert(loaded,{
      name=p.name or "PLANET",
      center=ctr,
      radius=p.radius or 500,
      soi=p.soi or 1400,
      atmo=p.atmo or 680,
      gravity=p.gravity or 128,
      coffee=p.coffee or "Alba",
      hasOxygen=p.hasOxygen==true,
      minToolTier=tonumber(p.minToolTier) or 1,
     })
     if p.name=="NOVA-9" then
      P_CENTER=ctr P_RAD=p.radius or P_RAD P_SOI=p.soi or P_SOI P_ATMO=p.atmo or P_ATMO P_NAME=p.name
      if p.hasOxygen~=nil then P_HAS_O2=p.hasOxygen==true end
     elseif p.name=="JAVA-7" then
      J_CENTER=ctr J_RAD=p.radius or J_RAD J_SOI=p.soi or J_SOI J_ATMO=p.atmo or J_ATMO J_NAME=p.name
      if p.hasOxygen~=nil then J_HAS_O2=p.hasOxygen==true end
     end
    end
   end
   if #loaded>0 then PLANET_LIST=loaded end
  end
  if type(cat.blackMarket)=="table" then
   local bm=cat.blackMarket
   if type(bm.center)=="table" then BM_CENTER=V(bm.center[1],bm.center[2],bm.center[3]) end
   BM_NAME=bm.name or BM_NAME
   BM_PAD_RAD=bm.padRadius or BM_PAD_RAD
   BM_SAFE_RAD=bm.safeRadius or BM_SAFE_RAD
  end
  if type(cat.station)=="table" then
   local s=cat.station
   A_CENTER=V(s.center[1],s.center[2],s.center[3])
   A_NAME=s.name or A_NAME
   A_PAD_RAD=s.padRadius or A_PAD_RAD
  end
  if type(cat.titanYard)=="table" then
   local ty=cat.titanYard
   TITAN_SORTIE_BASE=ty.sortieBase or TITAN_SORTIE_BASE
   TITAN_SORTIE_PER_BLOCK=ty.sortiePerBlock or TITAN_SORTIE_PER_BLOCK
   TITAN_SORTIE_CAP=ty.sortieCap or TITAN_SORTIE_CAP
   TITAN_COOP_BONUS=ty.coopBonus or TITAN_COOP_BONUS
   TITAN_MINING_MULT=ty.miningMult or TITAN_MINING_MULT
  end
 end
end
local function nearestPlanet(pos)
 local best=PLANET_LIST[1]
 local bestD=mag(pos-best.center)
 local bestAlt=bestD-best.radius
 for i=2,#PLANET_LIST do
  local p=PLANET_LIST[i]
  local d=mag(pos-p.center)
  local alt=d-p.radius
  if alt<bestAlt then
   best=p bestD=d bestAlt=alt
  end
 end
 return best.center,best.radius,best.soi,best.atmo,best.name,bestD,best
end
local CB
do
 local ok,mod=pcall(function()return require(game.ReplicatedStorage.CapitalBlocks)end)
 if ok and type(mod)=="table" then CB=mod end
end
local SW
do
 local ok,mod=pcall(function()return require(script.Parent.ShipWeapons)end)
 if ok and type(mod)=="table" then SW=mod end
end
local function isHelm(k)
 if CB and CB.isHelm then return CB.isHelm(k) end
 return k==2 or k==59 or k==60
end
local function isEngine(k)
 if CB and CB.isEngine then return CB.isEngine(k) end
 return k==3 or (k>=47 and k<=52) or k==148 or k==149 or k==150 or k==151
end
local function isDrill(k)
 if CB and CB.isDrill then return CB.isDrill(k) end
 return k==9 or k==89 or k==90 or (k>=143 and k<=147) or k==152
end
local function isRetro(k)
 if CB and CB.isRetro then return CB.isRetro(k) end
 return k==5 or k==53 or k==54
end
local function isGyro(k)
 if CB and CB.isGyro then return CB.isGyro(k) end
 return k==4 or (k>=55 and k<=57)
end
local function isFuelTank(k)
 return k==7 or k==86 or k==87 or k==165 or k==166
end
local function isO2Tank(k)
 return k==6 or k==84 or k==85 or k==163 or k==164
end
local ENGINE_PIPE_MIN_BLOCKS=(CB and CB.ENGINE_PIPE_MIN_BLOCKS) or 8
local function blockSpec(k)
 return CB and CB.get and CB.get(k) or nil
end
local FALLBACK_MASS={
 [1]=2.5,[2]=3.0,[3]=1.5,[4]=1.0,[5]=1.0,[6]=2.0,[7]=2.0,[8]=2.5,
 [9]=3.0,[10]=2.0,[11]=1.2,[12]=1.2,[13]=3.0,[14]=3.0,[15]=0.6,[16]=1.4,[17]=3.2,
 [143]=2.2,[144]=6.5,[145]=5.0,[146]=15.0,[147]=22.0,[148]=10.0,[149]=24.0,
 [150]=14.0,[151]=28.0,[152]=16.0,[153]=24.0,[154]=14.0,[155]=18.0,
 [156]=8.0,[157]=10.5,[158]=14.0,[159]=8.5,[160]=11.0,[161]=15.0,
 [162]=12.0,[163]=9.0,[164]=12.5,[165]=9.0,[166]=12.5,
 [167]=16.0,[168]=20.0,[169]=26.0
}
local function blockMass(k)
 if CB and CB.mass then
  local m=CB.mass(k)
  if type(m)=="number" and m>0 then return m end
 end
 local s=blockSpec(k)
 if s and type(s.mass)=="number" and s.mass>0 then return s.mass end
 return FALLBACK_MASS[k] or 2.0
end
local FALLBACK_MAX_SPEED={
 [3]=300,[48]=380,[49]=400,[50]=480,[51]=450,[52]=600,[148]=450,[149]=520,[150]=680,[151]=960
}
local function engineMaxSpeed(k)
 if CB and CB.maxSpeed then
  local ms=CB.maxSpeed(k)
  if type(ms)=="number" and ms>0 then return ms end
 end
 local s=blockSpec(k)
 if s and type(s.maxSpeed)=="number" and s.maxSpeed>0 then return s.maxSpeed end
 return FALLBACK_MAX_SPEED[k] or 300
end
local FALLBACK_DRILL={
 [9]={yield=1,range=95,bore=9,bean=1,tier=4},
 [89]={yield=3,range=95,bore=9,bean=1,tier=3},
 [90]={yield=5,range=160,bore=9,bean=1,tier=4},
 [143]={yield=1,range=85,bore=7,bean=1,tier=1},
 [144]={yield=3,range=105,bore=10,bean=1.25,tier=2},
 [145]={yield=6,range=185,bore=8,bean=1.5,tier=3},
 [146]={yield=7,range=125,bore=14,bean=1,tier=4},
 [147]={yield=10,range=240,bore=16,bean=1.75,tier=4},
 [152]={yield=18,range=280,bore=18,bean=2.25,tier=5},
}
local function drillProps(k)
 local s=blockSpec(k)
 local fb=FALLBACK_DRILL[k] or FALLBACK_DRILL[9]
 local dy=(s and (s.drillYield or s.yield)) or fb.yield
 local dr=(s and s.range) or fb.range
 local bore=(s and (s.boreRadius or s.bore)) or fb.bore
 local bean=(s and (s.beanBonus or s.bean)) or fb.bean
 local dtier=(s and s.miningTier) or fb.tier or 1
 return dy,dr,bore,bean,dtier
end
local function blockMaxHp(k)
 local s=blockSpec(k)
 if s and s.hp then return s.hp end
 return (k==16) and 220 or 100
end
local okCockpit,cockpitMod=pcall(function()return require(script.Parent.Cockpit)end)
if not okCockpit then cockpitMod=nil end
local pilots={}
local crewStates={}
local copilotStates={}
local function pushTrigger(tbl,ch)
 if type(ch)=="number" and ch%1==0 and ch>=1 and ch<=4 then
  tbl.triggerQueue=tbl.triggerQueue or {}
  if #tbl.triggerQueue<8 then
   table.insert(tbl.triggerQueue,ch)
  end
 end
end
local function hasBit(mask,ch)
 return math.floor((mask or 0)/(2^(ch-1)))%2==1
end
local function decodeWiring(str)
 if type(str)~="string" or str=="" then return nil end
 local out={}
 for entry in string.gmatch(str,"[^;]+") do
  local s,d,c=string.match(entry,"^(%d+):(%d+):(%d+)$")
  if s and d and c then
   table.insert(out,{tonumber(s),tonumber(d),tonumber(c)})
  end
 end
 return #out>0 and out or nil
end
if game.Players and game.Players.PlayerRemoving then
 game.Players.PlayerRemoving:Connect(function(pl) crewStates[pl]=nil copilotStates[pl]=nil end)
end
remote.OnServerEvent:Connect(function(pl,dir,thrust,home,braking,request,vertical,land,disembark,roll,autoLand,drill,chMask,fireWeapon,aimDir,reloadReq,triggerCh)
 local st=pilots[pl]
 if not st then
  local c=pl.Character
  if c and c.GetAttribute then
   local coOwnerId=c:GetAttribute("CoPiloting")
   if coOwnerId~=nil then
    local seatMod=c:GetAttribute("CrewSeatModule")
    local prev=copilotStates[pl]
    local validDir=(typeof(dir)=="Vector3" and mag(dir)>.99 and mag(dir)<1.01) and unit(dir) or (prev and prev.dir or nil)
    local mask=(type(chMask)=="number") and math.clamp(math.floor(chMask),0,15) or (prev and prev.chMask or 0)
    local aim=(typeof(aimDir)=="Vector3" and mag(aimDir)>0.1) and unit(aimDir) or (prev and prev.aim or validDir)
    local cp=prev or {}
    cp.shipOwnerId=coOwnerId
    cp.seatMod=seatMod
    cp.dir=validDir
    cp.gas=thrust==true
    cp.brake=braking==true
    cp.vertical=(vertical==1 and 1) or (vertical==-1 and -1) or 0
    cp.roll=(roll==1 and 1) or (roll==-1 and -1) or 0
    cp.request=cp.request or request==true
    cp.land=cp.land or land==true
    cp.autoLand=cp.autoLand or autoLand==true
    cp.drill=drill==true
    cp.chMask=mask
    cp.fire=fireWeapon==true
    cp.aim=aim
    cp.reloadReq=cp.reloadReq or (reloadReq==true)
    cp.updated=os.clock()
    pushTrigger(cp,triggerCh)
    copilotStates[pl]=cp
    return
   end
   local shipOwnerId=c:GetAttribute("CrewShip")
   local seatMod=c:GetAttribute("CrewSeatModule")
   if shipOwnerId~=nil and seatMod~=nil then
    local prev=crewStates[pl]
    local mask=(type(chMask)=="number") and math.clamp(math.floor(chMask),0,15) or (prev and prev.chMask or 0)
    local aim=(typeof(aimDir)=="Vector3" and mag(aimDir)>0.1) and unit(aimDir) or (prev and prev.aim or nil)
    local cs=prev or {}
    cs.shipOwnerId=shipOwnerId
    cs.seatMod=seatMod
    cs.chMask=mask
    cs.fire=fireWeapon==true
    cs.aim=aim
    cs.reloadReq=cs.reloadReq or (reloadReq==true)
    cs.updated=os.clock()
    pushTrigger(cs,triggerCh)
    crewStates[pl]=cs
   end
  end
  return
 end
 if typeof(dir)~="Vector3" or not (dir.Magnitude>.99 and dir.Magnitude<1.01) then return end
 st.land=st.land or land==true
 st.disembark=st.disembark or disembark==true
 st.roll=(roll==1 and 1) or (roll==-1 and -1) or 0
 st.autoLand=st.autoLand or autoLand==true
 st.drill=drill==true
 st.brake=braking==true st.request=st.request or request==true
 st.vertical=vertical==1 and 1 or vertical==-1 and -1 or 0
 st.dir=dir.Unit st.gas=thrust==true st.home=home==true st.updated=os.clock()
 if type(chMask)=="number" then
  st.chMask=math.clamp(math.floor(chMask),0,15)
 else
  st.chMask=st.chMask or 0
 end
 st.fireWeapon=fireWeapon==true
 if typeof(aimDir)=="Vector3" and mag(aimDir)>0.1 then
  st.aimDir=unit(aimDir)
 else
  st.aimDir=st.dir
 end
 st.reloadReq=st.reloadReq or (reloadReq==true)
 pushTrigger(st,triggerCh)
end)
local function cell(v)return V(v[1],v[2],v[3])end
return function(pl,b,x,signal,say)
 local char=pl.Character local root=char.PrimaryPart
 local cockpit,engine,gyro
 for i,v in b.blocks do
  if isHelm(v[4]) then cockpit=i elseif isEngine(v[4]) then engine=i elseif isGyro(v[4]) then gyro=i end
 end
 if not cockpit then say(pl,"Fit a cockpit or helm before launch.") return end
 local isTitan=(b.isTitan==true) or (b.bayIndex==17)
 local bayCenter,entry,gateHalfW,gateHalfH,bayHalfZ
 if b.bayIndex and b.bayIndex>=13 and b.center then
  bayCenter=b.center
  local gateDist=isTitan and 62 or 36.2
  gateHalfW=isTitan and 38 or 23
  gateHalfH=isTitan and 27 or 18
  bayHalfZ=gateDist
  entry=bayCenter+V(0,gateHalfH,-gateDist)
 else
  bayCenter=V(x,1533.9,-521)
  entry=V(x,1551,-569)
  gateHalfW=21
  gateHalfH=19
  bayHalfZ=48
 end
 local bayMidZ=bayCenter.Z
 local gateZ=entry.Z
 local bayBackZ=bayMidZ+bayHalfZ
 local origin=bayCenter+cell(b.blocks[cockpit])*3
 if (root.Position-origin).Magnitude>12 then say(pl,"Move within 12 studs of your cockpit.") return end
 local airframeMod=require(script.Parent.Airframe)
 local valid,reason=airframeMod.validate(b.blocks)
 if not valid then say(pl,reason) return end
 local analysis=airframeMod.analyze and airframeMod.analyze(b.blocks) or nil
 local c=b.blocks[cockpit]
 local sawCrew=false
 local coopUserIds={}
 local hp={} local pieces={} local spotLights={} local drillTips={}
 for i,v in b.blocks do
  local maxHp=blockMaxHp(v[4])
  if analysis and analysis.unconnected and analysis.unconnected[i] then
   hp[i]=math.max(1,math.floor(maxHp*0.55))
  else
   hp[i]=maxHp
  end
  pieces[i]={}
 end
 for _,a in b.build:GetChildren() do
  local mod=a:GetAttribute("Module")
  if mod and pieces[mod] then
   table.insert(pieces[mod],a)
   if a:IsA("BasePart") and (a.Name=="DrillTip" or a:GetAttribute("DrillTip")) then
    table.insert(drillTips,{part=a,mod=mod})
   end
   if a.GetDescendants then
    for _,d in a:GetDescendants() do
     if d:IsA("SpotLight") and d.Name=="ShipSpotLight" then
      table.insert(spotLights,{light=d,mod=mod})
     elseif d:IsA("BasePart") and (d.Name=="DrillTip" or d:GetAttribute("DrillTip")) then
      table.insert(drillTips,{part=d,mod=mod})
     end
    end
   end
  end
 end
 local filter=RaycastParams.new()
 local ignored={char,b.build,b.shield}
 local crewChars={}
 if type(b.crewSeats)=="table" then
  for _,cs in b.crewSeats do
   local occ=cs and cs.Occupant
   local occChar=occ and occ.Parent
   if occChar and not crewChars[occChar] then
    crewChars[occChar]=true
    table.insert(ignored,occChar)
   end
  end
 end
 local map=workspace:FindFirstChild("Map")
 if map then
  for _,area in {"Dry docks","Aster T1"} do
   local zone=map:FindFirstChild(area)
   if zone then for _,a in zone:GetDescendants() do
    if a:IsA("BasePart") and a.Transparency==1 and not a:GetAttribute("ShieldBay") then table.insert(ignored,a) end
   end end
  end
 end
 filter.FilterDescendantsInstances=ignored
 filter.RespectCanCollide=true
 local overlap=OverlapParams.new()
 overlap.FilterDescendantsInstances=filter.FilterDescendantsInstances
 overlap.RespectCanCollide=true overlap.MaxParts=1
 local boxes={}
 local radius=0
 for i,v in b.blocks do
  local bx0,bx1,by0,by1,bz0,bz1
  if CB and CB.bounds then
   bx0,bx1,by0,by1,bz0,bz1=CB.bounds(v)
  else
   bx0,bx1,by0,by1,bz0,bz1=v[1],v[1],v[2],v[2]+((i==cockpit) and 1 or 0),v[3],v[3]
  end
  local off=V((bx0+bx1)*0.5-c[1],(by0+by1)*0.5-c[2],(bz0+bz1)*0.5-c[3])*3
  local sz=V((bx1-bx0+1)*3-0.04,(by1-by0+1)*3-0.04,(bz1-bz0+1)*3-0.04)
  boxes[i]={offset=F(off),size=sz}
  radius=math.max(radius,mag(off)+mag(sz)*0.5+2)
 end
 local function rotate(from,to)
  local _,angle=from:ToObjectSpace(to):ToAxisAngle()
  if angle<.00001 then return from end
  local steps=math.max(1,math.ceil(angle*radius/.85))
  local safe=from
  for k=1,steps do
   local candidate=from:Lerp(to,k/steps)
   for i,box in boxes do
    if hp[i]<=0 then continue end
    local prev=safe*box.offset
    local goal=candidate*box.offset
    local sweep=goal.Position-prev.Position
    if #workspace:GetPartBoundsInBox(goal,box.size,overlap)>0 or
     (sweep.Magnitude>.0001 and workspace:Blockcast(prev,box.size,sweep,filter)) then return safe end
   end
   safe=candidate
  end
  return safe
 end
 local st={dir=V(0,0,-1),updated=os.clock(),vertical=0,roll=0,chMask=0}
 pilots[pl]=st
 local seat=b.seat
 local function seated()
  local hum=char and char.FindFirstChildOfClass and char:FindFirstChildOfClass("Humanoid") or (char and char.Humanoid)
  return seat and seat.Parent and hum and seat.Occupant==hum
 end
 if not seated() then pilots[pl]=nil say(pl,"Board the cockpit first.") return end
 char:SetAttribute("Flying",true)
 b.build.WorldPivot=F(origin)
 local vel=V() local cf=F(origin) local t=0 local last=-1 local impact=0
 local gate,cleared,crossed,landed=0,false,false,false
 local planetLanded=false
 local aetheriaLanded=false
 local autoLandTarget="NOVA9"
 local departed=false
 local shipParked=false
 local autoLanding=false
 local gravOn=false
 local gearDown=true
 local nextDrill=0
 local nextRoast=0
 local nextInfuse=0
 local genRate=1.5
 local drillHit=nil
 local drillActiveUntil=0
 local releasing=true
 local controls={}
 for _,p in b.build:GetChildren() do
  if p:GetAttribute("Stick") then table.insert(controls,p) end
 end
 local function computeLivePipeGraph()
  if not (CB and CB.computeConveyorGraph) then return nil end
  local activeBlocks={}
  local origToNew={}
  local newToOrig={}
  for i,blk in b.blocks do
   if hp[i] and hp[i]>0 then
    local ni=#activeBlocks+1
    activeBlocks[ni]=blk
    origToNew[i]=ni
    newToOrig[ni]=i
   end
  end
  local okG,raw=pcall(CB.computeConveyorGraph,activeBlocks)
  if not okG or type(raw)~="table" then return nil end
  local function remapFed(src)
   local out={}
   if type(src)=="table" then
    for ni,fed in pairs(src) do
     local oi=newToOrig[ni]
     if oi~=nil then out[oi]=fed end
    end
   end
   return out
  end
  local remappedComp={}
  if type(raw.compOf)=="table" then
   for ni,cid in pairs(raw.compOf) do
    local oi=newToOrig[ni]
    if oi~=nil then remappedComp[oi]=cid end
   end
  end
  return {
   compOf=remappedComp,
   networkCount=raw.networkCount,
   drillFed=remapFed(raw.drillFed),
   engineFuelFed=remapFed(raw.engineFuelFed),
   fuelTankFed=remapFed(raw.fuelTankFed),
   o2TankFed=remapFed(raw.o2TankFed),
   roasterFed=remapFed(raw.roasterFed),
   infuserFed=remapFed(raw.infuserFed),
   weaponFed=remapFed(raw.weaponFed),
   refineryFed=remapFed(raw.refineryFed),
   o2GenFed=remapFed(raw.o2GenFed),
   warnings=raw.warnings or {},
   isConnected=function(a,d)
    local na,nd=origToNew[a],origToNew[d]
    if not (na and nd) or not raw.isConnected then return false end
    return raw.isConnected(na,nd)
   end,
   hasSource=function(oi,roleSet)
    local ni=origToNew[oi]
    if not ni or not raw.hasSource then return false end
    return raw.hasSource(ni,roleSet)
   end,
  }
 end
 local pipeGraph=computeLivePipeGraph()
 local hasExtFuel=false
 local function calcShipCargoKg()
  local usedG=0
  if type(b.shipCargo)=="table" then
   for ck,cv in pairs(b.shipCargo) do
    if type(cv)=="number" and cv>0 then
     if string.find(ck,"Raw$") or string.find(ck,"Roasted$") or string.find(ck,"Ground$") or string.find(ck,"Infused$") then
      usedG+=cv
     else
      usedG+=cv*1000
     end
    end
   end
  end
  return usedG/1000
 end
 -- Each row is a physical module index, quantity and limit. Keep the cockpit
 -- reserves for last, so losing a full external tank actually costs its contents.
 local bins={{{cockpit,180,180}},{{cockpit,100,100}},{{cockpit,0,5}},{{cockpit,40,40}}}
 for i,v in b.blocks do
  local k=v[4]
  local spec=blockSpec(k)
  if isO2Tank(k) then
   if not pipeGraph or not pipeGraph.o2TankFed or pipeGraph.o2TankFed[i]~=false then
    local limit=(spec and spec.o2) or (k==84 and 60 or k==85 and 450 or k==163 and 750 or k==164 and 1500 or 120)
    table.insert(bins[1],{i,limit,limit})
   end
  elseif isFuelTank(k) then
   hasExtFuel=true
   if not pipeGraph or not pipeGraph.fuelTankFed or pipeGraph.fuelTankFed[i]~=false then
    local limit=(spec and spec.fuel) or (k==86 and 45 or k==87 and 340 or k==165 and 550 or k==166 and 1200 or 80)
    table.insert(bins[2],{i,limit,limit})
   end
  elseif k==8 or k==92 or k==93 or (k>=116 and k<=121) or k==153 then
   local limit=(spec and spec.cargo) or (k==8 and 100 or k==92 and 12 or k==93 and 180 or k==116 and 20 or k==117 and 25 or k==118 and 250 or k==119 and 500 or k==120 and 1000 or k==121 and 35 or k==153 and 2000 or 100)
   table.insert(bins[3],{i,0,limit})
  end
  local eCap=(spec and spec.energy) or (k==10 and 150 or k==37 and 60 or k==38 and 420 or k==39 and 950 or k==42 and 80 or k==43 and 220 or k==44 and 500 or k==45 and 1800 or k==58 and 150 or k==154 and 1200 or k==162 and 2400 or 0)
  if eCap>0 then
   table.insert(bins[4],{i,eCap,eCap})
  end
 end
 local function tankConnected(bank,modIdx)
  if modIdx==cockpit or not pipeGraph then return true end
  if bank==bins[1] and pipeGraph.o2TankFed and pipeGraph.o2TankFed[modIdx]==false then return false end
  if bank==bins[2] and pipeGraph.fuelTankFed and pipeGraph.fuelTankFed[modIdx]==false then return false end
  return true
 end
 local function adjust(bank,delta)
  local fill=delta>0
  for i=fill and 1 or #bank,fill and #bank or 1,fill and 1 or -1 do
   local row=bank[i]
   if hp[row[1]]<=0 or not tankConnected(bank,row[1]) then continue end
   local nextAmount=math.clamp(row[2]+delta,0,row[3])
   delta-=nextAmount-row[2]
   row[2]=nextAmount
   if math.abs(delta)<.000001 then break end
  end
 end
 local function totals(bank)
  local amount,limit=0,0
  for _,row in bank do
   if hp[row[1]]<=0 then row[2]=-1 continue end
   if not tankConnected(bank,row[1]) then continue end
   amount+=row[2] limit+=row[3]
  end
  return amount,limit
 end
 local function syncShipCargoBin()
  if type(b.shipCargo)~="table" then return end
  local kg=calcShipCargoKg()
  if kg<=0 then return end
  local cur=totals(bins[3])
  local diff=kg-cur
  if math.abs(diff)>0.001 then adjust(bins[3],diff) end
 end
 local function wipeShipCargo()
  local lostKg=calcShipCargoKg()
  b.shipCargo={}
  for _,row in bins[3] do row[2]=0 end
  pcall(function() pl:SetAttribute("ShipCargoKg",0) end)
  if b.build and b.build.SetAttribute then
   pcall(function() b.build:SetAttribute("ShipCargoKg",0) end)
  end
  return lostKg
 end
 local function trimShipCargoToMax()
  if type(b.shipCargo)~="table" then return end
  local _,maxKg=totals(bins[3])
  local usedKg=calcShipCargoKg()
  if usedKg<=maxKg+0.001 then return end
  local excessKg=usedKg-maxKg
  for ck,cv in pairs(b.shipCargo) do
   if excessKg<=0.0001 then break end
   if type(cv)=="number" and cv>0 then
    local isGram=string.find(ck,"Raw$") or string.find(ck,"Roasted$") or string.find(ck,"Ground$") or string.find(ck,"Infused$")
    if isGram then
     local dropG=math.min(cv,math.ceil(excessKg*1000))
     local rem=cv-dropG
     b.shipCargo[ck]=rem>0 and rem or nil
     excessKg-=dropG/1000
    else
     local dropKg=math.min(cv,math.ceil(excessKg-1e-6))
     local rem=cv-dropKg
     b.shipCargo[ck]=rem>0 and rem or nil
     excessKg-=dropKg
    end
   end
  end
  local newKg=math.floor(math.max(0,calcShipCargoKg())*100+0.5)/100
  pcall(function() pl:SetAttribute("ShipCargoKg",newKg) end)
  if b.build and b.build.SetAttribute then
   pcall(function() b.build:SetAttribute("ShipCargoKg",newKg) end)
  end
  syncShipCargoBin()
 end
 if calcShipCargoKg()>0 then
  syncShipCargoBin()
 else
  adjust(bins[3],pl:GetAttribute("Coffee") or 0)
 end
 local function atmosphere(p)
  if p.Y>=1588 and (p.X*p.X+p.Z*p.Z)/540^2+((p.Y-1588)/379)^2<=1 then return "DOME" end
  if gate==0 and not cleared and math.abs(p.X-entry.X)<=(gateHalfW+1) and math.abs(p.Y-entry.Y)<=gateHalfH and math.abs(p.Z-bayMidZ)<=bayHalfZ then return "BAY" end
  if mag(p-P_CENTER)<=P_ATMO then return P_NAME end
  if mag(p-J_CENTER)<=J_ATMO then return J_NAME end
  for i=3,#PLANET_LIST do local pl2=PLANET_LIST[i] if mag(p-pl2.center)<=pl2.atmo then return pl2.name end end
  if mag(p-A_CENTER)<=130 then return A_NAME end
  if mag(p-BM_CENTER)<=BM_SAFE_RAD then return BM_NAME end
  return "VACUUM"
 end
 local notice,untilTime="",0
 local function notify(msg)notice=msg untilTime=t+2.4 end
 if analysis and analysis.warnings and #analysis.warnings>0 then
  say(pl,"Ship penalties: "..table.concat(analysis.warnings," | "))
  notify(analysis.warnings[1])
 end
 local swSess=nil
 if SW and SW.newSession then
  local okSW,s=pcall(SW.newSession,pl,b,cockpit,signal,notify)
  if okSW and s then swSess=s end
 end
 local function isBreathableEnv(src)
  return src=="DOME" or src=="BAY" or src==A_NAME or src==BM_NAME or src=="JAVA-7 O2" or src=="NOVA-9 O2" or src=="AETHER-9 O2"
 end
 local function o2Source(p)
  local src=atmosphere(p)
  if src==BM_NAME then return BM_NAME end
  for _,pl2 in PLANET_LIST do
   if src==pl2.name then
    if pl2.hasOxygen then return pl2.name.." O2" end
    if swSess and swSess.pressurized then return "CABIN" end
    return pl2.name.." (NO O2)"
   end
  end
  if src=="VACUUM" and aetheriaLanded then return A_NAME end
  if src=="VACUUM" and swSess and swSess.pressurized then return "CABIN" end
  return src
 end
 local bottomClearance=math.max(4.2,-(swSess and swSess.bbox and swSess.bbox.minY or -3.0)+1.2)
 local function applyBlockDamage(idx,amount)
  if not hp[idx] or hp[idx]<=0 or amount<=0 then return false end
  hp[idx]=math.max(0,hp[idx]-amount)
  if hp[idx]==0 then
   nextManifest=0
   for _,sl in spotLights do
    if sl.mod==idx and sl.light and sl.light.Parent then sl.light.Enabled=false end
   end
   for _,a in pieces[idx] do
    if a==seat and root and root.Parent then root.Anchored=true end
    if a and a.Parent then a:Destroy() end
   end
   pieces[idx]={}
   return true
  end
  local maxHp=blockMaxHp(b.blocks[idx] and b.blocks[idx][4] or 1)
  local dmgColor=hp[idx]<maxHp*.38 and Color3.fromHex("6e2218") or Color3.fromHex("b14730")
  for _,a in pieces[idx] do
   if a and a.Parent and a.IsA and a:IsA("BasePart") then a.Color=dmgColor end
  end
  return false
 end
 local moduleActive
 local function absorbWithShield(dmg)
  local activeShieldPow=0
  local hasCapShield=false
  local hasApexShield=false
  for i,v in b.blocks do
   local k=v[4]
   if hp[i]>0 and (k==17 or k==80 or (k>=167 and k<=169)) and moduleActive(i,k) then
    local spec=blockSpec(k)
    activeShieldPow+=(spec and spec.shield) or (k==169 and 0.85 or k==168 and 0.65 or k==167 and 0.50 or k==80 and 0.45 or 0.25)
    if k==80 or k==167 then hasCapShield=true end
    if k==168 or k==169 then hasApexShield=true end
   end
  end
  local shieldEnergy=totals(bins[4])
  if activeShieldPow>0 and shieldEnergy>0 then
   local maxAbsorb=hasApexShield and 0.90 or (hasCapShield and 0.75 or 0.55)
   local absorbFrac=math.min(maxAbsorb,activeShieldPow)
   local wanted=dmg*absorbFrac
   local affordable=math.min(wanted,shieldEnergy/1.4)
   if affordable>0 then
    adjust(bins[4],-affordable*1.4)
    dmg=math.max(0,dmg-affordable)
    notify("SHIELD ABSORBED "..math.floor(affordable).." DMG")
   end
  end
  return dmg
 end
 local function findAetheriaPad(pos)
  local bestPos,bestDist=nil,math.huge
  local stModel=workspace and workspace.FindFirstChild and workspace:FindFirstChild("OrbitalStation")
  if stModel and stModel.GetDescendants then
   for _,d in stModel:GetDescendants() do
    if d.IsA and d:IsA("BasePart") and (string.find(d.Name,"LandingPad") or (d.GetAttribute and d:GetAttribute("LandingPad"))) then
     local dp=d.Position+V(0,d.Size.Y*0.5,0)
     local dist=mag(pos-dp)
     if dist<bestDist then bestDist=dist bestPos=dp end
    end
   end
  end
  if not bestPos then
   for i=0,5 do
    local ang=i*(math.pi/3)
    local dp=A_CENTER+V(math.cos(ang)*135,0,math.sin(ang)*135)
    local dist=mag(pos-dp)
    if dist<bestDist then bestDist=dist bestPos=dp end
   end
  end
  return bestPos,bestDist
 end
 local function parseLinks()
  if type(b.links)=="table" and #b.links>0 then return b.links end
  if b.build and b.build.GetAttribute then
   local raw=b.build:GetAttribute("Wiring")
   if type(raw)=="string" and raw~="" then return decodeWiring(raw) end
  end
  return nil
 end
 local function getCrewPlayer(seatObj)
  if not seatObj or not seatObj.Occupant or not seatObj.Occupant.Parent then return nil end
  local okP,crewPl=pcall(function()
   return game.Players and game.Players.GetPlayerFromCharacter and game.Players:GetPlayerFromCharacter(seatObj.Occupant.Parent)
  end)
  return okP and crewPl or nil
 end
 local function getCrewMask(srcIdx)
  if type(b.crewSeats)~="table" then return 0 end
  local seatObj=b.crewSeats[srcIdx]
  local crewPl=getCrewPlayer(seatObj)
  if not crewPl then return 0 end
  local cs=crewStates[crewPl] or copilotStates[crewPl]
  if not cs or (os.clock()-(cs.updated or 0))>=0.6 then return 0 end
  return cs.chMask or 0
 end
 moduleActive=function(idx,kind)
  local links=parseLinks()
  local hasTarget=false
  if links then
   for _,lnk in links do
    if type(lnk)=="table" and lnk[2]==idx then
     hasTarget=true
     local src,ch=lnk[1],lnk[3]
     if type(ch)=="number" and ch>=1 and ch<=4 then
      if src==cockpit then
       if hasBit(st.chMask,ch) or (isDrill(kind) and ch==1 and st.drill) then return true end
      elseif type(b.crewSeats)=="table" and b.crewSeats[src] then
       if hasBit(getCrewMask(src),ch) then return true end
      end
     end
    end
   end
  end
  if hasTarget then return false end
  if isDrill(kind) then return st.drill or hasBit(st.chMask,1)
  elseif kind==91 then return hasBit(st.chMask,1)
  elseif kind==13 or kind==14 or kind==94 or kind==95 or kind==67 or (kind>=156 and kind<=161) then return hasBit(st.chMask,2)
  elseif kind==15 or kind==32 or kind==33 or kind==34 or kind==35 or kind==68 then return hasBit(st.chMask,3)
  elseif (kind>=69 and kind<=77) or kind==83 then return true
  elseif kind==17 or kind==80 or (kind>=167 and kind<=169) or kind==58 or kind==88 or kind==96 or kind==100 then return hasBit(st.chMask,4) end
  return false
 end
 local function updateSpotlights(dt)
  if #spotLights==0 then return end
  local energy=totals(bins[4])
  for _,sl in spotLights do
   local on=sl.light and sl.light.Parent and hp[sl.mod] and hp[sl.mod]>0 and moduleActive(sl.mod,15) and energy>0
   if on then
    sl.light.Enabled=true
    adjust(bins[4],-1.5*dt)
    energy=totals(bins[4])
   elseif sl.light and sl.light.Parent then
    sl.light.Enabled=false
   end
  end
 end
 local nextManifest=0
 local lastTotalMass,lastShipMaxSpeed,lastAccelRate=0,65,0
 local lastDrillPipeOk,lastFuelPipeOk,lastO2PipeOk=true,true,true
 local lastPipeWarn=""
 local function telemetry()
  local air,airMax=totals(bins[1])
  local fuel,fuelMax=totals(bins[2])
  local cargo,cargoMax=totals(bins[3])
  local energy,energyMax=totals(bins[4])
  local roasters,infusers,lights,shields,crewCount=0,0,0,0,0
  for i,v in b.blocks do
   if hp[i]<=0 then continue end
   local k=v[4]
   if k==13 or k==94 or (k>=156 and k<=158) then roasters+=1
   elseif k==14 or k==95 or (k>=159 and k<=161) then infusers+=1
   elseif k==15 then lights+=1
   elseif k==17 or k==80 or (k>=167 and k<=169) then shields+=1 end
  end
  if type(b.crewSeats)=="table" then
   for _,cs in b.crewSeats do
    if cs and cs.Occupant then crewCount+=1 end
   end
  end
  local wCount,tCount=0,0
  if swSess then
   for idx in pairs(swSess.weapons or {}) do if hp[idx] and hp[idx]>0 then wCount+=1 end end
   for idx in pairs(swSess.turrets or {}) do if hp[idx] and hp[idx]>0 then tCount+=1 end end
  end
  local curO2Env=o2Source(cf.Position)
  local summary={air,fuel,fuelMax,cargo,cargoMax,airMax,curO2Env}
  if t>=nextManifest then
   summary[8]=bins
   nextManifest=t+.25
  end
  summary[9]=math.floor(energy)
  summary[10]=energyMax
  summary[11]=genRate
  summary[12]=st.chMask or 0
  summary[13]={roasters,infusers,lights,shields,crewCount}
  local swPipeOk=not (swSess and swSess.pipeOk==false)
  local pipeOk=swPipeOk and lastDrillPipeOk and lastFuelPipeOk and lastO2PipeOk
  local pipeWarn=(lastPipeWarn~="" and lastPipeWarn) or (swSess and type(swSess.pipeWarn)=="string" and swSess.pipeWarn) or ""
  local ammoLoaded,ammoMagMax,ammoReserve=0,0,0
  if swSess then
   for idx,tur in pairs(swSess.turrets or {}) do
    if hp[idx] and hp[idx]>0 then
     ammoLoaded+=tur.mag or 0
     ammoMagMax+=tur.magMax or 0
    end
   end
   for idx,wpn in pairs(swSess.weapons or {}) do
    if hp[idx] and hp[idx]>0 then
     ammoLoaded+=wpn.mag or 0
     ammoMagMax+=wpn.magMax or 0
    end
   end
   ammoReserve=swSess.ammoReserve or 0
  end
  local cabinPressure=swSess and math.floor(swSess.cabinPressure or 0) or 0
  local hasCoPilot=false
  if b.copilotSeat and b.copilotSeat.Occupant then
   hasCoPilot=true
  else
   local nowClk=os.clock()
   for _,cState in copilotStates do
    if cState and cState.shipOwnerId==pl.UserId and (nowClk-(cState.updated or 0))<0.6 then
     hasCoPilot=true
     break
    end
   end
  end
  local atmoO2Code
  if curO2Env=="BAY" then
   atmoO2Code="BAY"
  elseif curO2Env=="DOME" then
   atmoO2Code="DOME"
  elseif curO2Env==A_NAME then
   atmoO2Code="AETHERIA"
  elseif curO2Env==BM_NAME then
   atmoO2Code="OBSIDIAN RIFT"
  elseif curO2Env=="JAVA-7 O2" or curO2Env=="JAVA-7 (NO O2)" then
   atmoO2Code="JAVA-7"
  elseif curO2Env=="NOVA-9 O2" or curO2Env=="NOVA-9 (NO O2)" then
   atmoO2Code="NOVA-9"
  elseif curO2Env=="CRYO-4 O2" or curO2Env=="CRYO-4 (NO O2)" then
   atmoO2Code="CRYO-4"
  elseif curO2Env=="PYRO-X O2" or curO2Env=="PYRO-X (NO O2)" then
   atmoO2Code="PYRO-X"
  elseif curO2Env=="AETHER-9 O2" or curO2Env=="AETHER-9 (NO O2)" then
   atmoO2Code="AETHER-9"
  elseif curO2Env=="CABIN" or air>0 then
   atmoO2Code="SHIP_O2"
  else
   atmoO2Code="VACUUM"
  end
  summary[14]={swSess and swSess.pressurized or false,gravOn or false,gearDown or false,swSess and swSess.ammo or 0,wCount,tCount,pipeOk,pipeWarn,ammoLoaded,ammoMagMax,ammoReserve,cabinPressure,hasCoPilot}
  summary[15]={math.floor(lastTotalMass*10+0.5)/10,math.floor(lastShipMaxSpeed+0.5),math.floor(lastAccelRate+0.5),atmoO2Code,lastDrillPipeOk,lastFuelPipeOk,lastO2PipeOk}
  return summary
 end
 local depleted=false
 local function shutter(u)
  gate=math.clamp(u,0,1)
  if b.moveGate and b.owner==pl then b.moveGate(gate) end
 end
 local ok,err=pcall(function()
  while pl.Parent and char==pl.Character and root.Parent and char.Humanoid.Health>0 and not st.home do
   if hp[cockpit]>0 and not shipParked and not b.planetParked and not seated() then break end
   local dt=math.min(.05,run.Heartbeat:Wait()) t+=dt
   if b.owner~=pl or not b.build then break end
   if (shipParked or b.planetParked) and seated() then
    shipParked=false
    b.planetParked=false
    char:SetAttribute("PlanetLanded",nil)
    char:SetAttribute("ZeroGEVA",nil)
    char:SetAttribute("Flying",true)
    st.disembark=false st.land=false st.autoLand=false
    st.gas=false st.brake=false st.dir=cf.LookVector st.vertical=0 st.roll=0
    st.updated=os.clock()
    notify("SYSTEMS ONLINE")
   end
   -- Consume PendingDamage written on ship parts by weapons
   do
    local pendingBroken=0
    local pendingHitPos=nil
    local pendingCat=false
    for i=1,#b.blocks do
     if hp[i] and hp[i]>0 and pieces[i] then
      local totalPd=0
      for _,a in pieces[i] do
       if a and a.Parent and a.GetAttribute then
        local pd=a:GetAttribute("PendingDamage")
        if type(pd)=="number" and pd>0 then
         totalPd+=pd
         a:SetAttribute("PendingDamage",0)
         if not pendingHitPos and a.IsA and a:IsA("BasePart") then pendingHitPos=a.Position end
        end
       end
      end
      if totalPd>0 then
       local finalDmg=absorbWithShield(totalPd)
       local broke=applyBlockDamage(i,finalDmg)
       if broke then
        pendingBroken+=1
        local ik=b.blocks[i] and b.blocks[i][4]
        if ik and (isEngine(ik) or ik==7 or ik==86 or ik==87) then pendingCat=true end
       end
      end
     end
    end
    if pendingBroken>0 then
     pipeGraph=computeLivePipeGraph()
     trimShipCargoToMax()
     if swSess and SW and SW.recomputePressure then
      pcall(SW.recomputePressure,swSess,b,hp)
     end
     notify(pendingBroken>1 and (pendingBroken.." MODULES DESTROYED") or "MODULE DESTROYED")
    end
    if pendingHitPos and signal.FireAllClients then
     signal:FireAllClients("","ShipExplosion",{pendingHitPos,math.clamp(0.6+pendingBroken*0.45,0.6,2.2),pendingCat or pendingBroken>=2 or hp[cockpit]==0,pendingBroken})
    end
   end
   local brakes,engines,drills,solars=0,0,0,0
   local blockedLiveEngines=0
   local engineThrust,gyroTorque,solarGen,reactorGen,drillYieldSum,activeDrillYield,drillRange=0,0,0,0,0,0,95
   local connActiveYield,connActiveRange,connActiveBore,connActiveBean,connActiveTier=0,0,7,1,0
   local connAllYield,connAllRange,connAllBore,connAllBean,connAllTier=0,0,7,1,0
   local totalMass,shipMaxSpeed=0,0
   local drillPipeOkNow,fuelPipeOkNow,o2PipeOkNow=true,true,true
   local livePipeWarn=""
   for i,v in b.blocks do
    if hp[i]<=0 then continue end
    local k=v[4]
    local spec=blockSpec(k)
    totalMass+=blockMass(k)
    if isO2Tank(k) then
     if pipeGraph and pipeGraph.o2TankFed and pipeGraph.o2TankFed[i]==false then
      o2PipeOkNow=false
      if livePipeWarn=="" then livePipeWarn="O2 TANK NOT PIPED TO COCKPIT" end
     end
    elseif isFuelTank(k) then
     if pipeGraph and pipeGraph.fuelTankFed and pipeGraph.fuelTankFed[i]==false then
      fuelPipeOkNow=false
      if livePipeWarn=="" then livePipeWarn="FUEL TANK NOT PIPED TO COCKPIT" end
     end
    end
    if isRetro(k) then
     local br=(spec and spec.brake) or (k==53 and 0.7 or k==54 and 2.5 or 1)
     if analysis and analysis.blockedRetros and analysis.blockedRetros[i] then
      br*=0.40
     end
     brakes+=br
    elseif isEngine(k) then
     engines+=1
     local th=((spec and spec.thrust) or (k==47 and 24 or k==48 and 48 or k==49 and 160 or k==50 and 115 or k==51 and 240 or k==52 and 520 or k==148 and 185 or k==149 and 420 or 47))/47
     if analysis and analysis.blockedEngines and analysis.blockedEngines[i] then
      th*=0.50
      blockedLiveEngines+=1
     end
     if pipeGraph and pipeGraph.engineFuelFed and pipeGraph.engineFuelFed[i]==false and (hasExtFuel or #b.blocks>ENGINE_PIPE_MIN_BLOCKS) then
      th*=0.55
      fuelPipeOkNow=false
      if livePipeWarn=="" then livePipeWarn="ENGINE #"..tostring(i).." NEEDS FUEL PIPE" end
     end
     engineThrust+=th
     local ms=engineMaxSpeed(k)
     if ms>shipMaxSpeed then shipMaxSpeed=ms end
     if not engine or hp[i]>(hp[engine] or 0) then engine=i end
    elseif isGyro(k) then
     gyroTorque+=(spec and spec.torque) or (k==55 and 0.8 or k==56 and 3 or k==57 and 7 or 1)
     if not gyro or hp[i]>(hp[gyro] or 0) then gyro=i end
    elseif isDrill(k) then
     drills+=1
     local dy,dr,bore,bean,dtier=drillProps(k)
     drillYieldSum+=dy
     if dr>drillRange then drillRange=dr end
     local fed=(not pipeGraph or not pipeGraph.drillFed or pipeGraph.drillFed[i]==true)
     if not fed then
      drillPipeOkNow=false
      if livePipeWarn=="" then livePipeWarn="DRILL #"..tostring(i).." NOT PIPED TO CARGO" end
     else
      connAllYield+=dy
      if dr>connAllRange then connAllRange=dr end
      if bore>connAllBore then connAllBore=bore end
      if bean>connAllBean then connAllBean=bean end
      if dtier>connAllTier then connAllTier=dtier end
     end
     if moduleActive(i,k) then
      activeDrillYield+=dy
      if fed then
       connActiveYield+=dy
       if dr>connActiveRange then connActiveRange=dr end
       if bore>connActiveBore then connActiveBore=bore end
       if bean>connActiveBean then connActiveBean=bean end
       if dtier>connActiveTier then connActiveTier=dtier end
      end
     end
    elseif k==11 or k==40 then
     solars+=1
     solarGen+=(spec and spec.genRate) or (k==40 and 32 or 18)
    elseif (k>=41 and k<=45) or k==154 then
     reactorGen+=(spec and (spec.genRate or spec.powerGen)) or (k==41 and 28 or k==42 and 45 or k==43 and 140 or k==44 and 280 or k==45 and 750 or k==154 and 800 or 0)
    end
   end
   if type(b.crewSeats)=="table" then
    local addedCrew=false
    for _,cs in b.crewSeats do
     local occ=cs and cs.Occupant
     local occChar=occ and occ.Parent
     if occChar and not crewChars[occChar] then
      crewChars[occChar]=true
      table.insert(ignored,occChar)
      addedCrew=true
     end
     local crewPl=getCrewPlayer(cs)
     if crewPl and crewPl~=pl then
      sawCrew=true
      coopUserIds[crewPl.UserId]=true
     end
    end
    if addedCrew then
     filter.FilterDescendantsInstances=ignored
     overlap.FilterDescendantsInstances=filter.FilterDescendantsInstances
    end
   end
   local shipCargoKg=calcShipCargoKg()
   totalMass+=shipCargoKg*0.015
   local hasEngine=(engine~=nil and (hp[engine] or 0)>0 and engines>0 and engineThrust>0)
   local hasGyro=(gyro~=nil and (hp[gyro] or 0)>0 and gyroTorque>0)
   shipMaxSpeed=hasEngine and math.max(300,shipMaxSpeed) or 65
   local massMult=math.clamp(26.5/(totalMass+14),0.15,1.15)
   local activeEngines=math.min(24,engineThrust)
   local accelRate=hasEngine and (47*activeEngines*massMult) or (47*0.22)
   lastTotalMass=totalMass
   lastShipMaxSpeed=shipMaxSpeed
   lastAccelRate=accelRate
   lastDrillPipeOk=drillPipeOkNow
   lastFuelPipeOk=fuelPipeOkNow
   lastO2PipeOk=o2PipeOkNow
   lastPipeWarn=livePipeWarn
   local fuelBurnMult=(blockedLiveEngines>0 and engines>0) and (1+0.35*(blockedLiveEngines/math.max(1,engines))) or 1
   local curSource=atmosphere(cf.Position)
   local o2Env=o2Source(cf.Position)
   if seated() and totals(bins[1])>0 and char and char.SetAttribute then
    pcall(function()
     char:SetAttribute("SuitO2",100)
     char:SetAttribute("CabinO2State","SHIP O2")
    end)
   end
   genRate=1.5+((curSource=="BAY" or curSource=="DOME") and (solarGen/3) or solarGen)+reactorGen
   adjust(bins[4],genRate*dt)
   updateSpotlights(dt)
   local fuel=totals(bins[2])
   local live=os.clock()-st.updated<.5 and hp[cockpit]>0
   local cp,cpPl=nil,nil
   local nowClk=os.clock()
   for cPl,cState in copilotStates do
    if cState and cState.shipOwnerId==pl.UserId and (nowClk-(cState.updated or 0))<0.6 then
     cp=cState
     cpPl=cPl
     if cPl~=pl then sawCrew=true coopUserIds[cPl.UserId]=true end
     break
    end
   end
   local effGas=(st.gas==true) or (cp and cp.gas==true) or false
   local effBrake=(st.brake==true) or (cp and cp.brake==true) or false
   local effVert=math.clamp((st.vertical or 0)+(cp and cp.vertical or 0),-1,1)
   local effRoll=math.clamp((st.roll or 0)+(cp and cp.roll or 0),-1,1)
   local effDir=st.dir
   if cp and cp.dir then
    if cp.gas and not st.gas then
     effDir=cp.dir
    elseif cp.gas or cp.brake then
     effDir=unit(V(
      st.dir.X*0.55+cp.dir.X*0.45,
      st.dir.Y*0.55+cp.dir.Y*0.45,
      st.dir.Z*0.55+cp.dir.Z*0.45
     ))
    end
   end
   local effRequest=(st.request==true) or (cp and cp.request==true) or false
   local effAutoLand=(st.autoLand==true) or (cp and cp.autoLand==true) or false
   local effLand=(st.land==true) or (cp and cp.land==true) or false
   local effDrill=(st.drill==true) or (cp and cp.drill==true) or false
   local distance=(cf.Position-entry).Magnitude
   local nCenter,nRad,nSOI,nAtmo,nName,pDist,nPlanet=nearestPlanet(cf.Position)
   local pVec=cf.Position-nCenter
   local aDist=mag(cf.Position-A_CENTER)
   local bmDist=mag(cf.Position-BM_CENTER)
   local localUp=unit(pVec)
   local prevCF=cf
   local braking=false
   if shipParked then
    if isBreathableEnv(o2Env) then
     adjust(bins[1],(o2Env=="JAVA-7 O2" and 18 or 14)*dt)
    elseif o2Env~="CABIN" then
     adjust(bins[1],-1*dt)
    end
    vel=V()
    st.disembark=false st.autoLand=false st.drill=false st.land=false st.gas=false st.brake=false autoLanding=false
    if cp then cp.autoLand=false cp.land=false cp.request=false end
   else
    if st.disembark then
     st.disembark=false
     if seated() then
      autoLanding=false st.autoLand=false st.drill=false
      st.gas=false st.brake=false st.dir=cf.LookVector st.vertical=0 st.roll=0
      if cp then cp.autoLand=false cp.land=false cp.request=false end
      vel=V()
      shipParked=true
      b.planetParked=true
      if cockpitMod and cockpitMod.exit then cockpitMod.exit(b,char) end
      char:SetAttribute("Flying",nil)
      if planetLanded or (pDist < nRad + 60) then
       char:SetAttribute("PlanetLanded",true)
      elseif aDist < 180 then
       char:SetAttribute("PlanetLanded",true)
      else
       local envNow=atmosphere(cf.Position)
       if envNow~="BAY" and envNow~="DOME" then
        char:SetAttribute("ZeroGEVA",true)
       end
      end
      local exitX=(swSess and swSess.bbox and (swSess.bbox.maxX+3.2)) or 5.5
      local exitY=(swSess and swSess.bbox and math.max(1.2,swSess.bbox.minY+3.2)) or 3.2
      local exitZ=0
      if swSess and swSess.doors then
       for _,d in pairs(swSess.doors) do
        if d.open and d.pos then
         exitX=d.pos.X exitY=d.pos.Y+2.0 exitZ=d.pos.Z+(d.isRamp and -3.0 or 0)
         break
        end
       end
      end
      if root and root.Parent then
       root.Anchored=false
       root.AssemblyLinearVelocity=V()
       root.CFrame=cf*F(exitX,exitY,exitZ)
      end
     end
    end
    if not shipParked then
    braking=not planetLanded and not autoLanding and live and fuel>0 and effBrake and brakes>0
    if (effDrill or activeDrillYield>0) and live and drills>0 and not shipParked and t>=nextDrill then
     nextDrill=t+.72
     local connectedDrillYield=effDrill and connAllYield or connActiveYield
     local connectedDrillRange=effDrill and connAllRange or connActiveRange
     local connectedBoreRadius=effDrill and connAllBore or connActiveBore
     local connectedBeanBonus=effDrill and connAllBean or connActiveBean
     local useRange=(connectedDrillYield>0 and connectedDrillRange>0) and connectedDrillRange or drillRange
     local hit
     if workspace.Raycast then
      local okR,pr=pcall(function()
       local rp=RaycastParams.new()
       rp.FilterType=Enum.RaycastFilterType.Include
       rp.FilterDescendantsInstances={workspace.Terrain}
       return rp
      end)
      if okR and pr then
       local tipFound=false
       for _,tipEntry in drillTips do
        local tp,tm=tipEntry.part,tipEntry.mod
        if tp and tp.Parent and hp[tm] and hp[tm]>0 and (effDrill or moduleActive(tm,b.blocks[tm] and b.blocks[tm][4] or 9)) then
         tipFound=true
         local h=workspace:Raycast(tp.Position,cf.LookVector*useRange,pr)
         if h and (not hit or h.Distance<hit.Distance) then hit=h end
        end
       end
       if not tipFound then
        hit=workspace:Raycast(cf.Position,cf.LookVector*useRange,pr)
       end
      end
     end
     if hit then
      local hp0=hit.Position
      local inDryDocks=mag(hp0-V(0,1550,-500))<420
      local hitPlanet=nil
      for _,pl2 in PLANET_LIST do
       if mag(hp0-pl2.center)<=pl2.atmo then hitPlanet=pl2 break end
      end
      local inOuterAster=hp0.X*hp0.X+hp0.Z*hp0.Z>460*460 or hp0.Y<1515
      if not inDryDocks and (hitPlanet~=nil or inOuterAster) then
       if totals(bins[4])<3.5 then
        notify("LOW ENERGY — ADD BATTERIES / GENERATORS")
       else
        adjust(bins[4],-3.5)
        drillHit=hp0
        drillActiveUntil=t+.36
        local drillTierUsed=effDrill and connAllTier or connActiveTier
        local reqPlanetTier=hitPlanet and (tonumber(hitPlanet.minToolTier) or 1) or 1
        if connectedDrillYield<=0 then
         notify("DRILL NOT PIPED TO CARGO POD OR COCKPIT — MATERIALS LOST!")
        elseif hitPlanet~=nil and drillTierUsed<reqPlanetTier then
         notify("DRILL TOO WEAK FOR "..hitPlanet.name.." (NEED TIER "..reqPlanetTier.." DRILL)")
        else
         pcall(function() workspace.Terrain:FillBall(hp0,connectedBoreRadius,Enum.Material.Air) end)
         local dy=math.min(20,connectedDrillYield)
         local yield=2*dy
         if isTitan then yield=math.ceil(yield*TITAN_MINING_MULT) end
         pl:SetAttribute("Ore",(pl:GetAttribute("Ore") or 0)+yield)
         if hitPlanet~=nil then
          local beanKey=(hitPlanet.coffee or "Alba").."Raw"
          local beans=math.floor(math.random(110,220)*dy*connectedBeanBonus)
          if isTitan then beans=math.ceil(beans*TITAN_MINING_MULT) end
          local _,cargoMax=totals(bins[3])
          local usedG=math.floor(calcShipCargoKg()*1000+0.5)
          b.shipCargo=b.shipCargo or {}
          local roomG=math.max(0,math.floor(cargoMax*1000-usedG))
          local toShip=math.min(beans,roomG)
          if toShip>0 then
           b.shipCargo[beanKey]=(b.shipCargo[beanKey] or 0)+toShip
           syncShipCargoBin()
           local newKg=math.floor((usedG+toShip)/10+0.5)/100
           if b.build and b.build.SetAttribute then
            pcall(function() b.build:SetAttribute("ShipCargoKg",newKg) end)
           end
           if pl and pl.SetAttribute then
            pcall(function() pl:SetAttribute("ShipCargoKg",newKg) end)
           end
          end
          local overflow=beans-toShip
          local hasCargoPod=false
          for ci,cv in b.blocks do
           if hp[ci]>0 then
            local ck=cv[4]
            if ck==8 or ck==92 or ck==93 or (ck>=116 and ck<=121) or ck==153 then hasCargoPod=true break end
           end
          end
          local POCKET_CAP_G=50000
          if overflow>0 then
           if hasCargoPod then
            local curPocket=pl:GetAttribute(beanKey) or 0
            local pocketAdd=math.min(overflow,math.max(0,POCKET_CAP_G-curPocket))
            if pocketAdd>0 then
             pl:SetAttribute(beanKey,curPocket+pocketAdd)
            else
             notify("SHIP & POCKET HOLD FULL!")
            end
           else
            notify("COCKPIT HOLD FULL — PIPE A CARGO POD!")
           end
          end
          if overflow<=0 or hasCargoPod then
           notify(string.format("+%d Ore  +%dg %s",yield,beans,beanKey))
          end
         end
        end
       end
      end
     end
    end
    if not swSess and live and not shipParked and t>=nextRoast then
     nextRoast=t+2.0
     for i,v in b.blocks do
      if hp[i]>0 and v[4]==13 and moduleActive(i,13) then
       local beans=pl:GetAttribute("Coffee") or 0
       if beans>=1 and totals(bins[3])>=1 and totals(bins[4])>=12 then
        adjust(bins[4],-12)
        adjust(bins[3],-1)
        pl:SetAttribute("Coffee",beans-1)
        pl:SetAttribute("RoastedCoffee",(pl:GetAttribute("RoastedCoffee") or 0)+1)
        notify(string.format("ROASTED +1 kg COFFEE (%d SC/kg)",SELL_PRICES.RoastedCoffee or 18))
       end
      end
     end
    end
    if not swSess and live and not shipParked and t>=nextInfuse then
     nextInfuse=t+2.5
     for i,v in b.blocks do
      if hp[i]>0 and v[4]==14 and moduleActive(i,14) then
       local roasted=pl:GetAttribute("RoastedCoffee") or 0
       if roasted>=1 then
        local ore=pl:GetAttribute("Ore") or 0
        if ore>=1 and totals(bins[4])>=24 then
         adjust(bins[4],-24)
         pl:SetAttribute("RoastedCoffee",roasted-1)
         pl:SetAttribute("Ore",ore-1)
         pl:SetAttribute("InfusedCoffee",(pl:GetAttribute("InfusedCoffee") or 0)+1)
         notify(string.format("BREWED +1 kg NOVA-INFUSED RESERVE (%d SC/kg)",SELL_PRICES.InfusedCoffee or 72))
        elseif totals(bins[4])>=16 then
         adjust(bins[4],-16)
         pl:SetAttribute("RoastedCoffee",roasted-1)
         pl:SetAttribute("GroundCoffee",(pl:GetAttribute("GroundCoffee") or 0)+1)
         notify(string.format("GROUND +1 kg ESPRESSO (%d SC/kg)",SELL_PRICES.GroundCoffee or 34))
        end
       end
      end
     end
    end
   if planetLanded then
    local source=o2Source(cf.Position)
    adjust(bins[1],(isBreathableEnv(source) and (source=="JAVA-7 O2" and 18 or 14) or (source=="CABIN" and 0 or -1))*dt)
    vel=V()
    st.inside=false
    st.autoLand=false
    if cp then cp.autoLand=false end
    if effLand or effGas then
     if fuel<=0 then
      st.land=false
      if cp then cp.land=false end
      notify("NO FUEL FOR LIFTOFF")
     else
      local liftUp=aetheriaLanded and V(0,1,0) or localUp
      local blockedLift=false
      if workspace.Blockcast then
       local liftStep=liftUp*2.5
       for i,box in boxes do
        if hp[i]<=0 then continue end
        local h=workspace:Blockcast(cf*box.offset,box.size,liftStep,filter)
        if h then blockedLift=true break end
       end
      end
      planetLanded=false aetheriaLanded=false st.land=false st.disembark=false autoLanding=false
      if cp then cp.land=false end
      vel=liftUp*24
      if not blockedLift then cf+=liftUp*2.5 end
      notify("LIFTOFF")
     end
    end
   else
    if effAutoLand then
     st.autoLand=false
     if cp then cp.autoLand=false end
     if (aDist<350 or bmDist<420 or pDist<(nRad+1640)) and live and not hasGyro then
      notify("GYRO REQUIRED")
     elseif bmDist<420 and live and hasGyro then
      autoLanding=not autoLanding
      autoLandTarget="BM"
      notify(autoLanding and "OBSIDIAN RIFT AUTO-LAND ENGAGED" or "AUTO-LAND CANCELLED")
     elseif aDist<350 and live and hasGyro then
      autoLanding=not autoLanding
      autoLandTarget="AETHERIA"
      notify(autoLanding and "AETHERIA AUTO-LAND ENGAGED" or "AUTO-LAND CANCELLED")
     elseif pDist<(nRad+1640) and live and hasGyro then
      autoLanding=not autoLanding
      autoLandTarget=nName
      notify(autoLanding and (nName.." AUTO-LAND ENGAGED") or "AUTO-LAND CANCELLED")
     else
      notify("APPROACH A PLANET, AETHERIA OR OBSIDIAN RIFT")
     end
    end
    local inDoor=math.abs(cf.Position.Z-gateZ)<radius+1 and math.abs(cf.Position.X-entry.X)<(gateHalfW+1)+radius and math.abs(cf.Position.Y-entry.Y)<gateHalfH+radius
    if effRequest then
     st.request=false
     if cp then cp.request=false end
     if not live then notify("LINK LOST")
     elseif distance>300 then notify("RANGE 300 SU")
     elseif cleared and inDoor then notify("GATE BLOCKED")
     else
      cleared=not cleared untilTime=0
     end
    end
    if distance>500 and not inDoor then cleared=false end
    shutter(gate+(cleared and 1 or -1)*dt/.95)
    local source=o2Source(cf.Position)
    adjust(bins[1],(isBreathableEnv(source) and (source=="JAVA-7 O2" and 18 or 14) or (source=="CABIN" and 0 or -1))*dt)
    local oxygen=totals(bins[1])
    if oxygen<=0 and hp[cockpit]>0 then depleted=true break end
    local approach=distance<125
    if autoLanding and (effGas or effLand or not hasGyro or not live) then
     autoLanding=false
     if effGas or effLand then st.land=false if cp then cp.land=false end notify("AUTO-LAND CANCELLED") end
    end
    if autoLanding and autoLandTarget=="BM" then
     local fwd=cf.LookVector-V(0,cf.LookVector.Y,0)
     if mag(fwd)<.01 then fwd=V(0,0,-1) end
     local levelTarget=CFrame.lookAt(cf.Position,cf.Position+unit(fwd),V(0,1,0))
     cf=rotate(cf,cf:Lerp(levelTarget,1-math.exp(-4.0*dt)))
     local toPad=(BM_CENTER+V(0,18+bottomClearance,60))-cf.Position
     local distGoal=mag(toPad)
     if distGoal<=3.5 then
      local park=BM_CENTER+V(0,18+bottomClearance,60)
      cf=CFrame.lookAt(park,park+unit(fwd),V(0,1,0))
      vel=V() planetLanded=true aetheriaLanded=true autoLanding=false departed=true notify("OBSIDIAN RIFT LANDED")
     else
      local desired=unit(toPad)*math.clamp(distGoal*0.9,8,65)
      local dv=desired-vel
      local dvm=mag(dv)
      if dvm>42*dt then dv=unit(dv)*(42*dt) end
      vel+=dv
     end
    elseif autoLanding and autoLandTarget=="AETHERIA" then
     local padPos,padDist=findAetheriaPad(cf.Position)
     local fwd=cf.LookVector-V(0,cf.LookVector.Y,0)
     if mag(fwd)<.01 then fwd=V(0,0,-1) end
     local levelTarget=CFrame.lookAt(cf.Position,cf.Position+unit(fwd),V(0,1,0))
     cf=rotate(cf,cf:Lerp(levelTarget,1-math.exp(-4.0*dt)))
     local toPad=(padPos+V(0,bottomClearance,0))-cf.Position
     local distGoal=mag(toPad)
     if distGoal<=3.2 or padDist<=bottomClearance+1.4 then
      local park=padPos+V(0,bottomClearance,0)
      cf=CFrame.lookAt(park,park+unit(fwd),V(0,1,0))
      vel=V() planetLanded=true aetheriaLanded=true autoLanding=false departed=true notify("AETHERIA PAD LANDED")
     else
      local desired=unit(toPad)*math.clamp(distGoal*0.9,8,65)
      local dv=desired-vel
      local dvm=mag(dv)
      if dvm>42*dt then dv=unit(dv)*(42*dt) end
      vel+=dv
     end
    elseif autoLanding then
     local hit
     if workspace.Raycast then
      local okR,pr=pcall(function()
       local rp=RaycastParams.new()
       rp.FilterType=Enum.RaycastFilterType.Include
       rp.FilterDescendantsInstances={workspace.Terrain}
       return rp
      end)
      if okR and pr then hit=workspace:Raycast(cf.Position,-localUp*1600,pr) end
     end
     local fwd=cf.LookVector-localUp*vdot(cf.LookVector,localUp)
     if mag(fwd)<.01 then
      fwd=cf.RightVector-localUp*vdot(cf.RightVector,localUp)
      if mag(fwd)<.01 then fwd=V(0,0,-1)-localUp*vdot(V(0,0,-1),localUp) end
     end
     local levelTarget=CFrame.lookAt(cf.Position,cf.Position+unit(fwd),localUp)
     cf=rotate(cf,cf:Lerp(levelTarget,1-math.exp(-4.0*dt)))
     local radSpeed=vdot(vel,localUp)
     local lateral=vel-localUp*radSpeed
     lateral*=math.exp(-3.2*dt)
     if hit and hit.Distance<=bottomClearance+1.4 then
      local park=hit.Position+localUp*bottomClearance
      cf=CFrame.lookAt(park,park+unit(fwd),localUp)
      vel=V() planetLanded=true aetheriaLanded=false autoLanding=false departed=true notify(nName.." LANDED")
     else
      local alt=hit and hit.Distance or math.max(0,pDist-nRad)
      local targetDown=math.clamp((alt-bottomClearance)*.65,6,65)
      local nextRad=radSpeed+math.clamp(-targetDown-radSpeed,-42*dt,42*dt)
      vel=lateral+localUp*nextRad
     end
    else
     if live and not releasing then
      local rollRate=hasGyro and 1.65 or 0.55
      if effRoll~=0 then
       cf=rotate(cf,cf*CFrame.Angles(0,0,-effRoll*rollRate*dt))
      end
      local upRef=cf.UpVector-effDir*vdot(cf.UpVector,effDir)
      if mag(upRef)<.05 then
       upRef=V(0,1,0)-effDir*vdot(V(0,1,0),effDir)
       if mag(upRef)<.05 then upRef=V(1,0,0)-effDir*vdot(V(1,0,0),effDir) end
      end
      local target=CFrame.lookAt(cf.Position,cf.Position+effDir,unit(upRef))
      local turnRate=hasGyro and math.clamp(3.2+gyroTorque*1.2,4.4,8.5) or 1.6
      if analysis and analysis.obstructedHelm then
       turnRate*=0.85
      end
      cf=rotate(cf,cf:Lerp(target,1-math.exp(-turnRate*dt)))
     end
     if braking then
      adjust(bins[2],-1.6*dt)
      local lift=approach and V(0,vel.Y,0) or V()
      vel-=lift
      local speed=vel.Magnitude
      if speed>0 then vel*=math.max(0,1-(52*brakes*dt)/speed) end
      vel+=lift
     elseif live and fuel>0 and effGas then
      if hasEngine then
       adjust(bins[2],-3.4*math.min(4,engineThrust)*fuelBurnMult*dt)
       vel+=cf.LookVector*accelRate*dt
       if mag(vel)>shipMaxSpeed then vel=unit(vel)*shipMaxSpeed end
      else
       adjust(bins[2],-0.8*dt)
       vel+=cf.LookVector*47*0.22*dt
       if mag(vel)>65 then vel=unit(vel)*65 end
      end
     end
     if pDist<nSOI then
      local gScale=(nPlanet and nPlanet.gravity or 128)/128
      local gPull=(14*gScale)*math.clamp(1-(pDist-nRad)/(nSOI-nRad),0,1)^1.5
      vel-=localUp*gPull*dt
      if pDist<(nRad+200) and hasGyro and live then
       vel+=localUp*(effVert*18*dt)
      end
     end
     if releasing and (t>=.68 or effVert~=0 or hp[cockpit]<=0) then releasing=false end
     if releasing or (approach and hasGyro) then
      local lift=releasing and 5 or live and fuel>0 and effVert*6 or 0
      if lift~=0 then adjust(bins[2],-.6*dt) end
      vel+=V(0,math.clamp(lift-vel.Y,-32*dt,32*dt),0)
     end
     if live and effBrake and brakes==0 then notify("NO RETRO") end
    end
    local inside=not releasing and hp[cockpit]>0 and cf.Position.Z> gateZ and cf.Position.Z< bayBackZ
    if inside then
     for i,box in boxes do
      if hp[i]<=0 then continue end
      local center=(cf*box.offset).Position
      local half=box.size*.5
      local function extent(axis)
       return math.abs(cf.RightVector[axis])*half.X+math.abs(cf.UpVector[axis])*half.Y+math.abs(cf.LookVector[axis])*half.Z
      end
      if math.abs(center.Z-bayMidZ)+extent("Z")>(bayHalfZ-0.1) or math.abs(center.X-entry.X)+extent("X")>(gateHalfW+1.1)
       or math.abs(center.Y-entry.Y)+extent("Y")>(gateHalfH+0.1) then inside=false break end
     end
    end
    st.inside=inside
    if effLand then
     st.land=false
     if cp then cp.land=false end
     if bmDist<BM_PAD_RAD+120 then
      if bmDist<=BM_PAD_RAD and mag(vel)<45 and live then
       local fwd=cf.LookVector-V(0,cf.LookVector.Y,0)
       if mag(fwd)<.01 then fwd=V(0,0,-1) end
       local park=BM_CENTER+V(0,18+bottomClearance,60)
       cf=CFrame.lookAt(park,park+unit(fwd),V(0,1,0))
       vel=V() planetLanded=true aetheriaLanded=true departed=true notify("OBSIDIAN RIFT LANDED")
      else notify("SLOW < 45 / PRESS G TO LAND") end
     elseif aDist<350 then
      local padPos,padDist=findAetheriaPad(cf.Position)
      if padDist<=42 and mag(vel)<45 and live then
       local fwd=cf.LookVector-V(0,cf.LookVector.Y,0)
       if mag(fwd)<.01 then fwd=V(0,0,-1) end
       local park=padPos+V(0,bottomClearance,0)
       cf=CFrame.lookAt(park,park+unit(fwd),V(0,1,0))
       vel=V() planetLanded=true aetheriaLanded=true departed=true notify("AETHERIA PAD LANDED")
      else notify("SLOW < 45 / PAD < 42") end
     elseif pDist<(nRad+200) then
      local hit
      if workspace.Raycast then
       local okR,pr=pcall(function()
        local rp=RaycastParams.new()
        rp.FilterType=Enum.RaycastFilterType.Include
        rp.FilterDescendantsInstances={workspace.Terrain}
        return rp
       end)
       if okR and pr then hit=workspace:Raycast(cf.Position,-localUp*120,pr) end
      end
      if hit and hit.Distance<=bottomClearance+38 and mag(vel)<45 and live then
       local fwd=cf.LookVector-localUp*vdot(cf.LookVector,localUp)
       if mag(fwd)<.01 then
        fwd=cf.RightVector-localUp*vdot(cf.RightVector,localUp)
        if mag(fwd)<.01 then fwd=V(0,0,-1)-localUp*vdot(V(0,0,-1),localUp) end
       end
       local park=hit.Position+localUp*bottomClearance
       cf=CFrame.lookAt(park,park+unit(fwd),localUp)
       vel=V() planetLanded=true aetheriaLanded=false departed=true notify(nName.." LANDED")
      elseif mag(vel)>=45 then
       notify("SLOW DOWN < 45 SU/s")
      else
       notify("DESCEND CLOSER TO LAND")
      end
     elseif not inside or not live then notify("ENTER YOUR BAY")
     else
      vel=V()
      local startPose=cf
      local hub=F(V(entry.X,entry.Y,bayMidZ))
      local approachPose=F(origin+V(0,math.min(7,entry.Y-origin.Y),0))
      local elapsed=0
      local initialGate=gate
      while elapsed<3 and seated() and b.owner==pl and pl.Character==char and char.Humanoid.Health>0 do
       elapsed+=run.Heartbeat:Wait()
       if b.owner~=pl or not b.build then break end
       local u=math.min(1,elapsed/3)
       local function smooth(v)return v*v*(3-2*v) end
       if u<.42 then
        cf=startPose:Lerp(startPose+(hub.Position-startPose.Position),smooth(u/.42))
       elseif u<.72 then
        cf=(startPose+(hub.Position-startPose.Position)):Lerp(approachPose,smooth((u-.42)/.3))
       else cf=approachPose:Lerp(F(origin),smooth((u-.72)/.28)) end
       b.build:PivotTo(cf)
       shutter(initialGate*(1-smooth(u)))
       signal:FireClient(pl,"","Flight",{cf,vel,hp[cockpit],engine and (hp[engine] or 0) or 0,gyro and (hp[gyro] or 0) or 0,"TOUCHDOWN",100,brakes,false,nil,"LANDING",false,false,departed,gate,distance,false,telemetry(),nil,drills})
      end
      landed=elapsed>=3
      break
     end
    end
    if not planetLanded then
     local travel=vel*dt
     local struck
     if travel.Magnitude>.0001 then
      for i,v in b.blocks do
       if hp[i]<=0 then continue end
       local box=cf*boxes[i].offset
       local size=boxes[i].size
       local hit=workspace:Blockcast(box,size,travel,filter)
       if hit and (not struck or hit.Distance<struck.Distance) then struck=hit impact=i end
      end
     end
     if struck then
      local closing=math.min(0,vel:Dot(struck.Normal))
      local speed=-closing
      if speed>=60 then
       local excess=(speed-60)/100
       local dmg=math.floor(22+(speed-60)*1.4+excess*excess*220)
       dmg=absorbWithShield(dmg)
       local blocksBroken=0
       local catastrophic=false
       local impactBroke=applyBlockDamage(impact,dmg)
       if impactBroke then blocksBroken+=1 end
       if speed>=150 then
        local blastCells=speed>=190 and 2.2 or 1.45
        local originCell=cell(b.blocks[impact])
        for j,blk in b.blocks do
         if j~=impact and hp[j]>0 then
          local d=mag(cell(blk)-originCell)
          if d<=blastCells then
           local splash=math.floor((speed-140)*1.65*(1-d/(blastCells+.6)))
           if splash>0 and applyBlockDamage(j,splash) then blocksBroken+=1 end
          end
         end
        end
       end
       if blocksBroken>0 then
        pipeGraph=computeLivePipeGraph()
        trimShipCargoToMax()
        if swSess and SW and SW.recomputePressure then
         pcall(SW.recomputePressure,swSess,b,hp)
        end
       end
       local impactKind=b.blocks[impact] and b.blocks[impact][4] or 0
       if impactBroke and (isEngine(impactKind) or impactKind==7 or impactKind==86 or impactKind==87) and speed>=145 then
        catastrophic=true
       end
       local blastPos=struck.Position or (cf*boxes[impact].offset).Position
       local intensity=math.clamp((speed-50)/75+blocksBroken*.35,.55,2.6)
       catastrophic=catastrophic or blocksBroken>=2 or speed>=150 or hp[cockpit]==0
       if signal.FireAllClients then
        signal:FireAllClients("","ShipExplosion",{blastPos,intensity,catastrophic,blocksBroken})
       end
       if blocksBroken>0 then
        notify(blocksBroken>1 and (blocksBroken.." MODULES DESTROYED") or "MODULE DESTROYED")
       end
      end
      vel-=closing*struck.Normal
      if vel.Magnitude<.05 then vel=V() end
      if struck.Distance>.05 then cf+=travel.Unit*(struck.Distance-.05) end
     else
      local before=cf.Position
      local after=before+travel
      -- The pressure field only spans this doorway. Other bays have their own solid shields.
      local outbound=before.Z>=gateZ and after.Z< gateZ
      local inbound=before.Z< gateZ and after.Z>=gateZ
      local blocked=false
      if outbound or inbound then
       local at=before:Lerp(after,(gateZ-before.Z)/travel.Z)
       if math.abs(at.X-entry.X)<=gateHalfW and math.abs(at.Y-entry.Y)<=gateHalfH then
        if gate<.999 or not cleared then
         blocked=true vel=V(vel.X,vel.Y,0)
         notify(outbound and "OPEN GATE" or "ACCESS DENIED")
        elseif outbound then departed=true crossed=false
        else crossed=true end
       end
      end
      if not blocked then cf+=travel end
      if cf.Position.Z< gateZ-1 then crossed=false end
     end
    end
    end
    end
   end
   b.build:PivotTo(cf)
   if swSess then
    pcall(function()
     local activePlayers=(game.Players and game.Players.GetPlayers and game.Players:GetPlayers()) or {}
     local eDrain,gActive=SW.stepGravity(swSess,b,prevCF,cf,hp,totals(bins[4]),dt,activePlayers)
     gravOn=gActive==true
     if eDrain and eDrain>0 then adjust(bins[4],-eDrain) end
     if SW.stepOxygen then
      local inSafeAtmo=isBreathableEnv(o2Env) or (not departed and o2Env~=P_NAME.." (NO O2)" and o2Env~=J_NAME.." (NO O2)")
      SW.stepOxygen(swSess,b,cf,hp,bins,adjust,dt,activePlayers,inSafeAtmo)
     end
     SW.stepSensors(swSess,b,cf,t,activePlayers)
     gearDown=planetLanded or releasing or distance<120 or pDist<(nRad+90) or aDist<200
     SW.stepLandingGear(swSess,b,gearDown,dt)
     if SW.triggerChannelActions then
      if st.triggerQueue and #st.triggerQueue>0 then
       local q=st.triggerQueue
       st.triggerQueue={}
       for _,ch in q do
        SW.triggerChannelActions(swSess,b,cockpit,ch,pl,cf,t)
       end
      end
      if cp and cp.triggerQueue and #cp.triggerQueue>0 then
       local q=cp.triggerQueue
       cp.triggerQueue={}
       for _,ch in q do
        SW.triggerChannelActions(swSess,b,cp.seatMod,ch,cpPl,cf,t)
       end
      end
      for cPl,cs in crewStates do
       if cs and cs.shipOwnerId==pl.UserId and (nowClk-(cs.updated or 0))<0.6 and cs.triggerQueue and #cs.triggerQueue>0 then
        local q=cs.triggerQueue
        cs.triggerQueue={}
        for _,ch in q do
         SW.triggerChannelActions(swSess,b,cs.seatMod,ch,cPl,cf,t)
        end
       end
      end
     end
     if SW.requestReload then
      local wantReload=st.reloadReq==true
      st.reloadReq=false
      if cp and cp.reloadReq then wantReload=true cp.reloadReq=false end
      for _,cs in crewStates do
       if cs and cs.shipOwnerId==pl.UserId and (nowClk-(cs.updated or 0))<0.6 and cs.reloadReq then
        wantReload=true
        cs.reloadReq=false
       end
      end
      if wantReload then
       SW.requestReload(swSess,nil,t)
      end
     end
     if live or shipParked then
      local gunnerInputs={}
      if type(b.crewSeats)=="table" then
       for seatIdx,seatObj in b.crewSeats do
        local crewPl=getCrewPlayer(seatObj)
        local cs=crewPl and (crewStates[crewPl] or copilotStates[crewPl])
        if cs and cs.shipOwnerId==pl.UserId and (nowClk-(cs.updated or 0))<0.6 then
         gunnerInputs[seatIdx]={fire=cs.fire==true,aim=cs.aim}
        end
       end
      end
      local wRes=SW.stepWeapons(swSess,b,cf,t,dt,hp,totals(bins[4]),(not shipParked) and st.fireWeapon or false,st.aimDir or cf.LookVector,moduleActive,signal,gunnerInputs)
      if type(wRes)=="table" and wRes.energyUsed and wRes.energyUsed>0 then
       adjust(bins[4],-wRes.energyUsed)
      end
      SW.stepIndustry(swSess,b,pl,t,hp,totals(bins[4]),bins,adjust,totals,moduleActive,notify)
     end
    end)
   end
   if hp[cockpit]==0 and root and root.Parent then root.CFrame=cf end
   if not shipParked and t-last>.05 then
    for _,p in controls do
     if p.Parent then
      local side=p:GetAttribute("Stick")
      local stick=cf*F(side*.81,1.47,-1.05)
      local axis=cf:VectorToObjectSpace(effDir)
      local tilt=side==1 and math.clamp(-axis.Y,-.34,.34) or (braking and -.4 or effGas and .32 or 0)
      p.CFrame=stick*CFrame.Angles(tilt,0,side==1 and math.clamp(-axis.X,-.3,.3) or 0)*F(0,.29,0)
     end
    end
    last=t
    local state=planetLanded and "PLANET LANDED" or autoLanding and "AUTO-LANDING" or hp[cockpit]<=0 and "STRANDED" or not departed and "POWER ON" or "INERTIAL"
    local nav=planetLanded and "O LIFTOFF / X EXIT" or autoLanding and "AUTO-LANDING / W CANCEL" or (cleared and (gate<.999 and "OPENING" or "GATE OPEN") or (gate>0 and "CLOSING" or distance>300 and "OUT OF RANGE" or "GATE CLOSED"))
    if releasing then nav="RELEASING"
    end
    if t<untilTime then nav=notice end
    local supplies=telemetry()
    if not planetLanded and supplies[2]<=0 then nav="NO FUEL / HOLD BACKSPACE" end
    if supplies[1]<20 then nav="LOW OXYGEN" end
    local drillBeam=t<drillActiveUntil and drillHit or nil
    signal:FireClient(pl,"","Flight",{cf,vel,hp[cockpit],engine and (hp[engine] or 0) or 0,gyro and (hp[gyro] or 0) or 0,state,impact>0 and hp[impact] or 100,brakes,braking,entry,nav,cleared,crossed,departed,gate,distance,st.inside,supplies,drillBeam,drills})
   end
  end
 end)
 pilots[pl]=nil
 for _,sl in spotLights do
  if sl.light and sl.light.Parent then sl.light.Enabled=false end
 end
 local bayExitCF=(b.bayIndex and b.bayIndex>=13) and F(bayCenter.X+4,bayCenter.Y+2.1,bayCenter.Z+(isTitan and 56 or 34)) or F(x+4,1536,-498)
 if b.copilot then
  local cpChar=b.copilot
  local cpRoot=cpChar.PrimaryPart
  if cockpitMod and cockpitMod.exitCoPilot then
   pcall(function() cockpitMod.exitCoPilot(b,cpChar) end)
  end
  cpChar:SetAttribute("OnShipGravity",nil)
  cpChar:SetAttribute("CabinO2State",nil)
  if cpRoot and cpRoot.Parent then
   pcall(function()
    cpRoot.Anchored=false
    cpRoot.CFrame=bayExitCF
   end)
  end
 end
 if type(b.crewSeats)=="table" then
  for _,cs in b.crewSeats do
   local occ=cs and cs.Occupant
   local occChar=occ and occ.Parent
   if occChar then
    local crewPl=getCrewPlayer(cs)
    if crewPl then crewStates[crewPl]=nil copilotStates[crewPl]=nil end
    if cockpitMod and cockpitMod.exitCrew then
     pcall(function() cockpitMod.exitCrew(cs,occChar) end)
    end
    occChar:SetAttribute("OnShipGravity",nil)
    occChar:SetAttribute("CabinO2State",nil)
    local cRoot=occChar.PrimaryPart
    if cRoot and cRoot.Parent then
     pcall(function()
      cRoot.Anchored=false
      cRoot.CFrame=bayExitCF
     end)
    end
   end
  end
 end
 -- Evacuate walking passengers inside gravity field / tagged OnShipGravity
 do
  local evacSeen={}
  local function evacPlayer(p)
   if not p or p==pl or evacSeen[p] then return end
   evacSeen[p]=true
   local pc=p.Character
   if not pc then return end
   if pc:GetAttribute("OnShipGravity")==pl.UserId or (swSess and swSess.gravPlayers and swSess.gravPlayers[p]) then
    pc:SetAttribute("OnShipGravity",nil)
    pc:SetAttribute("CabinO2State",nil)
    local pr=pc.PrimaryPart
    if pr and pr.Parent then
     pcall(function()
      pr.Anchored=false
      pr.AssemblyLinearVelocity=V()
      pr.CFrame=bayExitCF
     end)
    end
   end
  end
  if swSess and swSess.gravPlayers then
   for p in pairs(swSess.gravPlayers) do evacPlayer(p) end
  end
  if game.Players and game.Players.GetPlayers then
   local okP,plist=pcall(function() return game.Players:GetPlayers() end)
   if okP and type(plist)=="table" then
    for _,p in plist do evacPlayer(p) end
   end
  end
 end
 for crewPl,cs in crewStates do
  if cs.shipOwnerId==pl.UserId then crewStates[crewPl]=nil end
 end
 for cpPl,cpState in copilotStates do
  if cpState.shipOwnerId==pl.UserId then copilotStates[cpPl]=nil end
 end
 b.planetParked=nil
 char:SetAttribute("PlanetLanded",nil)
 char:SetAttribute("ZeroGEVA",nil)
 char:SetAttribute("Flying",nil)
 char:SetAttribute("OnShipGravity",nil)
 char:SetAttribute("CabinO2State",nil)
 if root and root.Parent then root.Anchored=false end
 if pl.Parent and b.owner==pl then
  if type(b.contribs)=="table" then
   for _,uid in b.contribs do
    if type(uid)=="number" and uid~=pl.UserId then coopUserIds[uid]=true end
   end
  end
  local hasCoop=sawCrew or next(coopUserIds)~=nil
  local oldToNew={}
  local newBlocks={}
  local newContribs=type(b.contribs)=="table" and {} or nil
  for i=1,#b.blocks do
   if (hp[i] or 0)>0 then
    local ni=#newBlocks+1
    oldToNew[i]=ni
    newBlocks[ni]=b.blocks[i]
    if newContribs and b.contribs[i]~=nil then
     newContribs[ni]=b.contribs[i]
    end
   end
  end
  b.blocks=newBlocks
  if newContribs then b.contribs=newContribs end
  if type(b.links)=="table" then
   local newLinks={}
   for _,lnk in b.links do
    if type(lnk)=="table" then
     local ns,nd=oldToNew[lnk[1]],oldToNew[lnk[2]]
     if ns and nd then
      table.insert(newLinks,{ns,nd,lnk[3]})
     end
    end
   end
   b.links=newLinks
  end
  if depleted then
   local lostKg=wipeShipCargo()
   say(pl,"Oxygen depleted. Emergency return to bay."..(lostKg>0 and string.format(" Lost %.1f kg ship cargo!",lostKg) or ""))
  elseif hp[cockpit]<=0 then
   local lostKg=wipeShipCargo()
   say(pl,"Ship destroyed! Emergency return to bay."..(lostKg>0 and string.format(" Lost %.1f kg ship cargo!",lostKg) or ""))
  elseif landed and departed then
   if isTitan then
    local base=math.min(TITAN_SORTIE_CAP,TITAN_SORTIE_BASE+#b.blocks*TITAN_SORTIE_PER_BLOCK)
    if hasCoop then base=math.floor(base*(1+TITAN_COOP_BONUS)) end
    pl:SetAttribute("Credits",(pl:GetAttribute("Credits") or 0)+base)
    say(pl,"TITAN CONTRACT COMPLETE  /  +"..base.." Space Credits"..(hasCoop and " (CO-OP +50%!)" or ""))
    if hasCoop and game.Players and game.Players.GetPlayers then
     local okP,list=pcall(function() return game.Players:GetPlayers() end)
     if okP and type(list)=="table" then
      local share=math.floor(base*TITAN_COOP_BONUS)
      for _,cPl in list do
       if cPl and cPl~=pl and cPl.Parent and coopUserIds[cPl.UserId] then
        cPl:SetAttribute("Credits",(cPl:GetAttribute("Credits") or 0)+share)
        say(cPl,"TITAN CO-OP PAYOUT  /  +"..share.." Space Credits")
       end
      end
     end
    end
   else
    pl:SetAttribute("Credits",(pl:GetAttribute("Credits") or 0)+25)
    say(pl,"Manual landing complete   /   +25 Space Credits")
   end
  elseif not landed and st.home then
   local msg="Emergency return to your bay."
   if departed and t>6 and hp[cockpit]>0 then
    if isTitan then
     pl:SetAttribute("Credits",(pl:GetAttribute("Credits") or 0)+180)
     msg="TITAN SORTIE RETURN  /  +180 Space Credits"
    else
     pl:SetAttribute("Credits",(pl:GetAttribute("Credits") or 0)+15)
     msg=msg.."   /   +15 Space Credits"
    end
   end
   say(pl,msg)
  end
 end
 if not ok then warn(err) end
end
