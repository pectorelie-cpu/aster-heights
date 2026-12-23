local V,F=Vector3.new,CFrame.new
local run=game:GetService("RunService")
local remote=Instance.new("RemoteEvent")
remote.Name="VectorControl"
remote.Parent=game.ReplicatedStorage
local function mag(v) return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end
local function unit(v) local m=mag(v) return m>1e-5 and v/m or V(0,1,0) end
local function vdot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local P_CENTER,P_RAD,P_SOI,P_ATMO,P_NAME=V(0,2200,-10000),560,1500,720,"NOVA-9"
do
 local ok,cat=pcall(function()return require(game.ReplicatedStorage.Origins)end)
 if ok and type(cat)=="table" and type(cat.planet)=="table" then
  local p=cat.planet
  P_CENTER=V(p.center[1],p.center[2],p.center[3])
  P_RAD=p.radius P_SOI=p.soi P_ATMO=p.atmo P_NAME=p.name
 end
end
local okCockpit,cockpitMod=pcall(function()return require(script.Parent.Cockpit)end)
if not okCockpit then cockpitMod=nil end
local pilots={}
local crewStates={}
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
 game.Players.PlayerRemoving:Connect(function(pl) crewStates[pl]=nil end)
end
remote.OnServerEvent:Connect(function(pl,dir,thrust,home,braking,request,vertical,land,disembark,roll,autoLand,drill,chMask)
 local st=pilots[pl]
 if not st then
  local c=pl.Character
  if c and c.GetAttribute then
   local shipOwnerId=c:GetAttribute("CrewShip")
   local seatMod=c:GetAttribute("CrewSeatModule")
   if shipOwnerId~=nil and seatMod~=nil and type(chMask)=="number" then
    crewStates[pl]={
     shipOwnerId=shipOwnerId,
     seatMod=seatMod,
     chMask=math.clamp(math.floor(chMask),0,15),
     updated=os.clock()
    }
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
end)
local function cell(v)return V(v[1],v[2],v[3])end
return function(pl,b,x,signal,say)
 local char=pl.Character local root=char.PrimaryPart
 local cockpit,engine,gyro
 for i,v in b.blocks do
  if v[4]==2 then cockpit=i elseif v[4]==3 then engine=i elseif v[4]==4 then gyro=i end
 end
 if not cockpit or not engine or not gyro then say(pl,"Fit a cockpit, gyroscope and reactor before launch.") return end
 local origin=V(x,1533.9,-521)+cell(b.blocks[cockpit])*3
 if (root.Position-origin).Magnitude>12 then say(pl,"Move within 12 studs of your cockpit.") return end
 local valid,reason=require(script.Parent.Airframe).validate(b.blocks)
 if not valid then say(pl,reason) return end
 local c=b.blocks[cockpit]
 local entry=V(x,1551,-569)
 local hp={} local pieces={} local spotLights={}
 for i,v in b.blocks do hp[i]=(v[4]==16) and 220 or 100 pieces[i]={} end
 for _,a in b.build:GetChildren() do
  local mod=a:GetAttribute("Module")
  if mod and pieces[mod] then
   table.insert(pieces[mod],a)
   if a.GetDescendants then
    for _,d in a:GetDescendants() do
     if d:IsA("SpotLight") and d.Name=="ShipSpotLight" then
      table.insert(spotLights,{light=d,mod=mod})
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
  local off=(cell(v)-cell(c))*3
  local h=i==cockpit and 2.98 or 1.48
  if i==cockpit then off+=V(0,1.5,0) end
  boxes[i]={offset=F(off),size=V(2.96,2*h,2.96)}
  radius=math.max(radius,off.Magnitude+h+2)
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
 local function seated()return seat and seat.Parent and seat.Occupant==char.Humanoid end
 if not seated() then pilots[pl]=nil say(pl,"Board the cockpit first.") return end
 char:SetAttribute("Flying",true)
 b.build.WorldPivot=F(origin)
 local vel=V() local cf=F(origin) local t=0 local last=-1 local impact=0
 local gate,cleared,crossed,landed=0,false,false,false
 local planetLanded=false
 local departed=false
 local shipParked=false
 local autoLanding=false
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
 -- Each row is a physical module index, quantity and limit. Keep the cockpit
 -- reserves for last, so losing a full external tank actually costs its contents.
 local bins={{{cockpit,180,180}},{{cockpit,100,100}},{{cockpit,0,5}},{{cockpit,40,40}}}
 for i,v in b.blocks do
  local kind=v[4]-5
  if kind>=1 and kind<=3 then
   local limit=({120,80,25})[kind]
   table.insert(bins[kind],{i,kind==3 and 0 or limit,limit})
  elseif v[4]==10 then
   table.insert(bins[4],{i,150,150})
  end
 end
 local function adjust(bank,delta)
  local fill=delta>0
  for i=fill and 1 or #bank,fill and #bank or 1,fill and 1 or -1 do
   local row=bank[i]
   if hp[row[1]]<=0 then continue end
   local nextAmount=math.clamp(row[2]+delta,0,row[3])
   delta-=nextAmount-row[2]
   row[2]=nextAmount
   if math.abs(delta)<.000001 then break end
  end
 end
 adjust(bins[3],pl:GetAttribute("Coffee") or 0)
 local function totals(bank)
  local amount,limit=0,0
  for _,row in bank do
   if hp[row[1]]<=0 then row[2]=-1 continue end
   amount+=row[2] limit+=row[3]
  end
  return amount,limit
 end
 local function atmosphere(p)
  if p.Y>=1588 and (p.X*p.X+p.Z*p.Z)/540^2+((p.Y-1588)/379)^2<=1 then return "DOME" end
  if gate==0 and not cleared and math.abs(p.X-x)<=22 and math.abs(p.Y-1551)<=19 and math.abs(p.Z+521)<=48 then return "BAY" end
  if mag(p-P_CENTER)<=P_ATMO then return P_NAME end
  return "VACUUM"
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
  local cs=crewStates[crewPl]
  return cs and cs.chMask or 0
 end
 local function moduleActive(idx,kind)
  local links=parseLinks()
  local hasTarget=false
  if links then
   for _,lnk in links do
    if type(lnk)=="table" and lnk[2]==idx then
     hasTarget=true
     local src,ch=lnk[1],lnk[3]
     if type(ch)=="number" and ch>=1 and ch<=4 then
      if src==cockpit then
       if hasBit(st.chMask,ch) or (kind==9 and ch==1 and st.drill) then return true end
      elseif type(b.crewSeats)=="table" and b.crewSeats[src] then
       if hasBit(getCrewMask(src),ch) then return true end
      end
     end
    end
   end
  end
  if hasTarget then return false end
  if kind==9 then return st.drill or hasBit(st.chMask,1)
  elseif kind==13 or kind==14 then return hasBit(st.chMask,2)
  elseif kind==15 then return hasBit(st.chMask,3)
  elseif kind==17 then return hasBit(st.chMask,4) end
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
 local function telemetry()
  local air,airMax=totals(bins[1])
  local fuel,fuelMax=totals(bins[2])
  local cargo,cargoMax=totals(bins[3])
  local energy,energyMax=totals(bins[4])
  local roasters,infusers,lights,shields,crewCount=0,0,0,0,0
  for i,v in b.blocks do
   if hp[i]<=0 then continue end
   local k=v[4]
   if k==13 then roasters+=1
   elseif k==14 then infusers+=1
   elseif k==15 then lights+=1
   elseif k==17 then shields+=1 end
  end
  if type(b.crewSeats)=="table" then
   for _,cs in b.crewSeats do
    if cs and cs.Occupant then crewCount+=1 end
   end
  end
  local summary={air,fuel,fuelMax,cargo,cargoMax,airMax,atmosphere(cf.Position)}
  if t>=nextManifest then
   summary[8]=bins
   nextManifest=t+.25
  end
  summary[9]=math.floor(energy)
  summary[10]=energyMax
  summary[11]=genRate
  summary[12]=st.chMask or 0
  summary[13]={roasters,infusers,lights,shields,crewCount}
  return summary
 end
 local depleted=false
 local notice,untilTime="",0
 local function notify(msg)notice=msg untilTime=t+2.4 end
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
    st.updated=os.clock()
    notify("SYSTEMS ONLINE")
   end
   local brakes,engines,drills,solars=0,0,0,0
   for i,v in b.blocks do
    if hp[i]<=0 then continue end
    if v[4]==5 and v[3]<c[3] then brakes+=1
    elseif v[4]==3 then
     engines+=1
     if hp[i]>hp[engine] then engine=i end
    elseif v[4]==4 and hp[i]>hp[gyro] then gyro=i
    elseif v[4]==9 then drills+=1
    elseif v[4]==11 then solars+=1 end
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
    end
    if addedCrew then
     filter.FilterDescendantsInstances=ignored
     overlap.FilterDescendantsInstances=filter.FilterDescendantsInstances
    end
   end
   local curSource=atmosphere(cf.Position)
   genRate=1.5+((curSource=="BAY" or curSource=="DOME") and 6 or 18)*solars
   adjust(bins[4],genRate*dt)
   updateSpotlights(dt)
   local fuel=totals(bins[2])
   local live=os.clock()-st.updated<.5 and hp[cockpit]>0
   local distance=(cf.Position-entry).Magnitude
   local pVec=cf.Position-P_CENTER
   local pDist=mag(pVec)
   local localUp=unit(pVec)
   if shipParked then
    if curSource~="VACUUM" then adjust(bins[1],12*dt) end
    vel=V()
    st.disembark=false st.autoLand=false st.drill=false st.land=false autoLanding=false
    continue
   end
   if st.disembark then
    st.disembark=false
    if seated() then
     autoLanding=false st.autoLand=false st.drill=false
     vel=V()
     shipParked=true
     b.planetParked=true
     if cockpitMod and cockpitMod.exit then cockpitMod.exit(b,char) end
     char:SetAttribute("Flying",nil)
     if planetLanded or pDist<P_SOI then
      char:SetAttribute("PlanetLanded",true)
     else
      char:SetAttribute("ZeroGEVA",true)
     end
     root.Anchored=false
     root.AssemblyLinearVelocity=V()
     root.CFrame=cf*F(5.5,3.2,0)
     continue
    end
   end
   local braking=not planetLanded and not autoLanding and live and fuel>0 and st.brake and brakes>0
   local activeDrills=0
   for i,v in b.blocks do
    if hp[i]>0 and v[4]==9 and moduleActive(i,9) then activeDrills+=1 end
   end
   if (st.drill or activeDrills>0) and live and drills>0 and not shipParked and t>=nextDrill then
    nextDrill=t+.30
    if totals(bins[4])<2.5 then
     notify("LOW ENERGY — ADD BATTERIES / GENERATORS")
    else
     adjust(bins[4],-2.5)
     local hit
     if workspace.Raycast then
      local okR,pr=pcall(function()
       local rp=RaycastParams.new()
       rp.FilterType=Enum.RaycastFilterType.Include
       rp.FilterDescendantsInstances={workspace.Terrain}
       return rp
      end)
      if okR and pr then hit=workspace:Raycast(cf.Position,cf.LookVector*95,pr) end
     end
     if hit then
      local hp0=hit.Position
      local inNova=mag(hp0-P_CENTER)<=720
      local inOuterAster=hp0.X*hp0.X+hp0.Z*hp0.Z>460*460 or hp0.Y<1515
      if inNova or inOuterAster then
       pcall(function() workspace.Terrain:FillBall(hp0,9,Enum.Material.Air) end)
       local yield=3*math.min(3,activeDrills>0 and activeDrills or drills)
       pl:SetAttribute("Ore",(pl:GetAttribute("Ore") or 0)+yield)
       drillHit=hp0
       drillActiveUntil=t+.36
      end
     end
    end
   end
   if live and not shipParked and t>=nextRoast then
    nextRoast=t+2.0
    for i,v in b.blocks do
     if hp[i]>0 and v[4]==13 and moduleActive(i,13) then
      local beans=pl:GetAttribute("Coffee") or 0
      if beans>=1 and totals(bins[3])>=1 and totals(bins[4])>=12 then
       adjust(bins[4],-12)
       adjust(bins[3],-1)
       pl:SetAttribute("Coffee",beans-1)
       pl:SetAttribute("RoastedCoffee",(pl:GetAttribute("RoastedCoffee") or 0)+1)
       notify("ROASTED +1 kg COFFEE (32 SC/kg)")
      end
     end
    end
   end
   if live and not shipParked and t>=nextInfuse then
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
        notify("BREWED +1 kg NOVA-INFUSED RESERVE (125 SC/kg)")
       elseif totals(bins[4])>=16 then
        adjust(bins[4],-16)
        pl:SetAttribute("RoastedCoffee",roasted-1)
        pl:SetAttribute("GroundCoffee",(pl:GetAttribute("GroundCoffee") or 0)+1)
        notify("GROUND +1 kg ESPRESSO (58 SC/kg)")
       end
      end
     end
    end
   end
   if planetLanded then
    local source=atmosphere(cf.Position)
    adjust(bins[1],(source=="VACUUM" and -1 or 12)*dt)
    vel=V()
    st.inside=false
    st.autoLand=false
    if st.land or st.gas then
     planetLanded=false st.land=false st.disembark=false autoLanding=false
     vel=localUp*24
     cf+=localUp*2.5
     notify("LIFTOFF")
    end
   else
    if st.autoLand then
     st.autoLand=false
     if pDist<2200 and live and hp[gyro]>0 then
      autoLanding=not autoLanding
      notify(autoLanding and "AUTO-LAND ENGAGED" or "AUTO-LAND CANCELLED")
     elseif pDist>=2200 then
      notify("APPROACH NOVA-9 FIRST")
     end
    end
    local inDoor=math.abs(cf.Position.Z+569)<radius+1 and math.abs(cf.Position.X-x)<22+radius and math.abs(cf.Position.Y-1551)<19+radius
    if st.request then
     st.request=false
     if not live then notify("LINK LOST")
     elseif distance>300 then notify("RANGE 300 SU")
     elseif cleared and inDoor then notify("GATE BLOCKED")
     else
      cleared=not cleared untilTime=0
     end
    end
    if distance>500 and not inDoor then cleared=false end
    shutter(gate+(cleared and 1 or -1)*dt/.95)
    local source=atmosphere(cf.Position)
    adjust(bins[1],(source=="VACUUM" and -1 or 12)*dt)
    local oxygen=totals(bins[1])
    if oxygen<=0 and hp[cockpit]>0 then depleted=true break end
    local approach=distance<125
    if autoLanding and (st.gas or st.land or hp[gyro]<=0 or not live) then
     autoLanding=false
     if st.gas or st.land then st.land=false notify("AUTO-LAND CANCELLED") end
    end
    if autoLanding then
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
     if hit and hit.Distance<=5.6 then
      local park=hit.Position+localUp*4.2
      cf=CFrame.lookAt(park,park+unit(fwd),localUp)
      vel=V() planetLanded=true autoLanding=false departed=true notify("PLANET LANDED")
     else
      local alt=hit and hit.Distance or math.max(0,pDist-P_RAD)
      local targetDown=math.clamp((alt-4.2)*.65,6,65)
      local nextRad=radSpeed+math.clamp(-targetDown-radSpeed,-42*dt,42*dt)
      vel=lateral+localUp*nextRad
     end
    else
     if live and hp[gyro]>0 and not releasing then
      if st.roll and st.roll~=0 then
       cf=rotate(cf,cf*CFrame.Angles(0,0,-st.roll*1.65*dt))
      end
      local upRef=cf.UpVector-st.dir*vdot(cf.UpVector,st.dir)
      if mag(upRef)<.05 then
       upRef=V(0,1,0)-st.dir*vdot(V(0,1,0),st.dir)
       if mag(upRef)<.05 then upRef=V(1,0,0)-st.dir*vdot(V(1,0,0),st.dir) end
      end
      local target=CFrame.lookAt(cf.Position,cf.Position+st.dir,unit(upRef))
      cf=rotate(cf,cf:Lerp(target,1-math.exp(-4.4*dt)))
     end
     if braking then
      adjust(bins[2],-1.6*dt)
      local lift=approach and V(0,vel.Y,0) or V()
      vel-=lift
      local speed=vel.Magnitude
      if speed>0 then vel*=math.max(0,1-(52*brakes*dt)/speed) end
      vel+=lift
     elseif live and fuel>0 and hp[engine]>0 and st.gas then
      local active=math.min(4,engines)
      adjust(bins[2],-3*active*dt)
      vel+=cf.LookVector*47*active*dt
      if vel.Magnitude>210 then vel=vel.Unit*210 end
     end
     if pDist<P_SOI then
      local gPull=14*math.clamp(1-(pDist-P_RAD)/(P_SOI-P_RAD),0,1)^1.5
      vel-=localUp*gPull*dt
      if pDist<760 and hp[gyro]>0 and live then
       vel+=localUp*(st.vertical*18*dt)
      end
     end
     if releasing and (t>=.68 or st.vertical~=0 or hp[cockpit]<=0) then releasing=false end
     if releasing or (approach and hp[gyro]>0) then
      local lift=releasing and 5 or live and fuel>0 and st.vertical*6 or 0
      if lift~=0 then adjust(bins[2],-.6*dt) end
      vel+=V(0,math.clamp(lift-vel.Y,-32*dt,32*dt),0)
     end
     if live and st.brake and brakes==0 then notify("NO RETRO") end
    end
    local inside=not releasing and hp[cockpit]>0 and cf.Position.Z> -569 and cf.Position.Z< -473
    if inside then
     for i,box in boxes do
      if hp[i]<=0 then continue end
      local center=(cf*box.offset).Position
      local half=box.size*.5
      local function extent(axis)
       return math.abs(cf.RightVector[axis])*half.X+math.abs(cf.UpVector[axis])*half.Y+math.abs(cf.LookVector[axis])*half.Z
      end
      if math.abs(center.Z+521)+extent("Z")>47.9 or math.abs(center.X-x)+extent("X")>22.1
       or math.abs(center.Y-1551)+extent("Y")>19.1 then inside=false break end
     end
    end
    st.inside=inside
    if st.land then
     st.land=false
     if pDist<760 then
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
      if hit and hit.Distance<=42 and mag(vel)<45 and live then
       local fwd=cf.LookVector-localUp*vdot(cf.LookVector,localUp)
       if mag(fwd)<.01 then
        fwd=cf.RightVector-localUp*vdot(cf.RightVector,localUp)
        if mag(fwd)<.01 then fwd=V(0,0,-1)-localUp*vdot(V(0,0,-1),localUp) end
       end
       local park=hit.Position+localUp*4.2
       cf=CFrame.lookAt(park,park+unit(fwd),localUp)
       vel=V() planetLanded=true departed=true notify("PLANET LANDED")
      else notify("SLOW < 45 / ALT < 42") end
     elseif not inside or not live then notify("ENTER YOUR BAY")
     else
      vel=V()
      local startPose=cf
      local hub=F(V(x,1551,-521))
      local approachPose=F(origin+V(0,math.min(7,1551-origin.Y),0))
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
       signal:FireClient(pl,"","Flight",{cf,vel,hp[cockpit],hp[engine],hp[gyro],"TOUCHDOWN",100,brakes,false,nil,"LANDING",false,false,departed,gate,distance,false,telemetry(),nil,drills})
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
       local dmg=math.floor(18+(speed-60)*1.15+excess*excess*185)
       local activeShields=0
       for i,v in b.blocks do
        if hp[i]>0 and v[4]==17 and moduleActive(i,17) then activeShields+=1 end
       end
       local shieldEnergy=totals(bins[4])
       if activeShields>0 and shieldEnergy>0 then
        local absorbFrac=math.min(0.55,0.25*activeShields)
        local wanted=dmg*absorbFrac
        local affordable=math.min(wanted,shieldEnergy/1.4)
        if affordable>0 then
         adjust(bins[4],-affordable*1.4)
         dmg=math.max(0,dmg-affordable)
         notify("SHIELD ABSORBED "..math.floor(affordable).." DMG")
        end
       end
       local blocksBroken=0
       local catastrophic=false
       local function applyBlockDamage(idx,amount)
        if hp[idx]<=0 or amount<=0 then return false end
        hp[idx]=math.max(0,hp[idx]-amount)
        if hp[idx]==0 then
         nextManifest=0
         blocksBroken+=1
         for _,sl in spotLights do
          if sl.mod==idx and sl.light and sl.light.Parent then sl.light.Enabled=false end
         end
         for _,a in pieces[idx] do
          if a==seat then root.Anchored=true end
          if a and a.Parent then a:Destroy() end
         end
         pieces[idx]={}
         return true
        end
        local maxHp=(b.blocks[idx] and b.blocks[idx][4]==16) and 220 or 100
        local dmgColor=hp[idx]<maxHp*.38 and Color3.fromHex("6e2218") or Color3.fromHex("b14730")
        for _,a in pieces[idx] do
         if a and a.Parent then a.Color=dmgColor end
        end
        return false
       end
       local impactBroke=applyBlockDamage(impact,dmg)
       if speed>=150 then
        local blastCells=speed>=190 and 2.2 or 1.45
        local originCell=cell(b.blocks[impact])
        for j,blk in b.blocks do
         if j~=impact and hp[j]>0 then
          local d=mag(cell(blk)-originCell)
          if d<=blastCells then
           local splash=math.floor((speed-140)*1.65*(1-d/(blastCells+.6)))
           if splash>0 then applyBlockDamage(j,splash) end
          end
         end
        end
       end
       if impactBroke and (b.blocks[impact][4]==3 or b.blocks[impact][4]==7) and speed>=145 then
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
      local outbound=before.Z>=-569 and after.Z< -569
      local inbound=before.Z< -569 and after.Z>=-569
      local blocked=false
      if outbound or inbound then
       local at=before:Lerp(after,(-569-before.Z)/travel.Z)
       if math.abs(at.X-x)<=21 and math.abs(at.Y-1551)<=19 then
        if gate<.999 or not cleared then
         blocked=true vel=V(vel.X,vel.Y,0)
         notify(outbound and "OPEN GATE" or "ACCESS DENIED")
        elseif outbound then departed=true crossed=false
        else crossed=true end
       end
      end
      if not blocked then cf+=travel end
      if cf.Position.Z< -570 then crossed=false end
     end
    end
   end
   b.build:PivotTo(cf)
   if hp[cockpit]==0 then root.CFrame=cf end
   if not shipParked and t-last>.05 then
    for _,p in controls do
     if p.Parent then
      local side=p:GetAttribute("Stick")
      local stick=cf*F(side*.81,1.47,-1.05)
      local axis=cf:VectorToObjectSpace(st.dir)
      local tilt=side==1 and math.clamp(-axis.Y,-.34,.34) or (braking and -.4 or st.gas and .32 or 0)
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
    if not planetLanded and supplies[2]<=0 then nav="NO FUEL / HOLD R" end
    if supplies[1]<20 then nav="LOW OXYGEN" end
    local drillBeam=t<drillActiveUntil and drillHit or nil
    signal:FireClient(pl,"","Flight",{cf,vel,hp[cockpit],hp[engine],hp[gyro],state,impact>0 and hp[impact] or 100,brakes,braking,entry,nav,cleared,crossed,departed,gate,distance,st.inside,supplies,drillBeam,drills})
   end
  end
 end)
 pilots[pl]=nil
 for _,sl in spotLights do
  if sl.light and sl.light.Parent then sl.light.Enabled=false end
 end
 if type(b.crewSeats)=="table" then
  for _,cs in b.crewSeats do
   local occ=cs and cs.Occupant
   local occChar=occ and occ.Parent
   if occChar then
    local crewPl=getCrewPlayer(cs)
    if crewPl then crewStates[crewPl]=nil end
    if cockpitMod and cockpitMod.exitCrew then
     pcall(function() cockpitMod.exitCrew(b,occChar) end)
    end
    local cRoot=occChar.PrimaryPart
    if cRoot and cRoot.Parent then
     pcall(function()
      cRoot.Anchored=false
      cRoot.CFrame=F(x+4,1536,-498)
     end)
    end
   end
  end
 end
 for crewPl,cs in crewStates do
  if cs.shipOwnerId==pl.UserId then crewStates[crewPl]=nil end
 end
 b.planetParked=nil
 char:SetAttribute("PlanetLanded",nil)
 char:SetAttribute("ZeroGEVA",nil)
 char:SetAttribute("Flying",nil)
 if root.Parent then root.Anchored=false end
 if pl.Parent and b.owner==pl then
  for i=#hp,1,-1 do if hp[i]<=0 then table.remove(b.blocks,i) end end
  if depleted then say(pl,"Oxygen depleted. Emergency return to bay.")
  elseif landed and departed then pl:SetAttribute("Credits",(pl:GetAttribute("Credits") or 0)+25) say(pl,"Manual landing complete   /   +25 SC")
  elseif not landed and st.home then
   local msg="Emergency return to your bay."
   if departed and t>6 and hp[cockpit]>0 then
    pl:SetAttribute("Credits",(pl:GetAttribute("Credits") or 0)+15)
    msg=msg.."   /   +15 SC"
   end
   say(pl,msg)
  end
 end
 if not ok then warn(err) end
end
