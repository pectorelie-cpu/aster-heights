local V,F=Vector3.new,CFrame.new
local run=game:GetService("RunService")
local remote=Instance.new("RemoteEvent")
remote.Name="VectorControl"
remote.Parent=game.ReplicatedStorage
local pilots={}
remote.OnServerEvent:Connect(function(pl,dir,thrust,home,braking,request,vertical)
 local st=pilots[pl]
 if not st or typeof(dir)~="Vector3" or not (dir.Magnitude>.99 and dir.Magnitude<1.01) then return end
 st.brake=braking==true st.request=st.request or request==true
 st.vertical=vertical==1 and 1 or vertical==-1 and -1 or 0
 st.dir=dir.Unit st.gas=thrust==true st.home=home==true st.updated=os.clock()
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
 -- Center the ship envelope in the bay opening, even for an offset pilot seat.
 local low,high=0,0
 local left,right=0,0
 local c=b.blocks[cockpit]
 for _,v in b.blocks do
  low=math.min(low,v[2]-c[2]) high=math.max(high,v[2]-c[2]+(v[4]==2 and 1 or 0))
  left=math.min(left,v[1]-c[1]) right=math.max(right,v[1]-c[1])
 end
 local departure=V(x-1.5*(left+right),1551-1.5*(low+high),-521)
 local front,back=0,0
 for _,v in b.blocks do front=math.min(front,v[3]-c[3]) back=math.max(back,v[3]-c[3]) end
 local pad=V(x+1.5*(left+right),1533.9-3*low,-521+1.5*(front+back))
 local entry=V(pad.X,departure.Y,-569)
 local hp={} local pieces={}
 for i,v in b.blocks do hp[i]=100 pieces[i]={} end
 for _,a in b.build:GetChildren() do table.insert(pieces[a:GetAttribute("Module")],a) end
 local filter=RaycastParams.new()
 filter.FilterDescendantsInstances={char,b.build,b.shield}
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
 local function dome(p)
  if p.Y<1585 then return false end
  return (p.X*p.X+p.Z*p.Z)/543^2+(math.max(0,p.Y-1588)/382)^2<1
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
    if dome(goal.Position) or #workspace:GetPartBoundsInBox(goal,box.size,overlap)>0 or
     (sweep.Magnitude>.0001 and workspace:Blockcast(prev,box.size,sweep,filter)) then return safe end
   end
   safe=candidate
  end
  return safe
 end
 local st={dir=V(0,0,-1),updated=os.clock(),vertical=0}
 pilots[pl]=st
 local seat=b.seat
 local function seated()return seat and seat.Parent and seat.Occupant==char.Humanoid end
 if not seated() then pilots[pl]=nil say(pl,"Board the cockpit first.") return end
 char:SetAttribute("Flying",true)
 b.build.WorldPivot=F(origin)
 local vel=V() local cf=F(origin) local t=0 local last=-1 local impact=0
 local gate,cleared,crossed,landed=0,false,false,false
 local departed=false
 local notice,untilTime="",0
 local function notify(msg)notice=msg untilTime=t+2.4 end
 local function shutter(u)
  gate=math.clamp(u,0,1)
  if b.moveGate and b.owner==pl then b.moveGate(gate) end
 end
 local ok,err=pcall(function()
  while pl.Parent and char==pl.Character and root.Parent and char.Humanoid.Health>0 and not st.home do
   if hp[cockpit]>0 and not seated() then break end
   local dt=math.min(.05,run.Heartbeat:Wait()) t+=dt
   local brakes=0
   for i,v in b.blocks do
    if v[4]==5 and v[3]<c[3] and hp[i]>0 then brakes+=1 end
   end
   local live=os.clock()-st.updated<.5 and hp[cockpit]>0
   local braking=live and st.brake and brakes>0
   local distance=(cf.Position-entry).Magnitude
   do
    local inDoor=math.abs(cf.Position.Z+569)<radius+1
    if st.request then
     st.request=false
     if not live then notify("LINK LOST")
     elseif distance>100 then notify("RANGE 100 SU")
     elseif cleared and inDoor then notify("GATE BLOCKED")
     else
      cleared=not cleared untilTime=0
     end
    end
    if distance>110 and not inDoor then cleared=false end
    shutter(gate+(cleared and 1 or -1)*dt/.95)
    local approach=distance<125 and live
    if live and hp[gyro]>0 then
     local target=CFrame.lookAt(cf.Position,cf.Position+st.dir)
     cf=rotate(cf,cf:Lerp(target,1-math.exp(-4.4*dt)))
    end
    if braking then
     local lift=approach and V(0,vel.Y,0) or V()
     vel-=lift
     local speed=vel.Magnitude
     if speed>0 then vel*=math.max(0,1-(52*brakes*dt)/speed) end
     vel+=lift
    elseif live and hp[engine]>0 and st.gas then
     vel+=cf.LookVector*47*dt
     if vel.Magnitude>210 then vel=vel.Unit*210 end
    end
    if approach and hp[gyro]>0 then
     local lift=st.vertical*6
     vel+=V(0,math.clamp(lift-vel.Y,-32*dt,32*dt),0)
    end
    if live and st.brake and brakes==0 then notify("NO RETRO") end
    local offset=cf.Position-pad
    local aligned=cf.LookVector.Z>.975
    local onPad=crossed and math.abs(offset.X)<=5 and math.abs(offset.Z)<=6
    if onPad and aligned and live and st.vertical<0 and vel.Magnitude<=10 and offset.Y<=1.05 and offset.Y>=-.35 then
     landed=true
     vel=V()
     local startPose=cf
     local touchdown=CFrame.lookAt(pad,pad+V(0,0,1))
     local elapsed=0
     while elapsed<1.2 and seated() and b.owner==pl do
      elapsed+=run.Heartbeat:Wait()
      local u=math.min(1,elapsed/1.2)
      cf=startPose:Lerp(touchdown,u*u*(3-2*u))
      b.build:PivotTo(cf)
      shutter(1-u)
      signal:FireClient(pl,"","Flight",{cf,vel,hp[cockpit],hp[engine],hp[gyro],"TOUCHDOWN",100,brakes,false,pad,"DOCKED"})
     end
     break
    end
    local travel=vel*dt
    local struck
    if travel.Magnitude>.0001 then
     for i,v in b.blocks do
      if hp[i]<=0 then continue end
      local box=cf*boxes[i].offset
      local size=boxes[i].size
      local hit=workspace:Blockcast(box,size,travel,filter)
      if dome(box.Position+travel) then
       local p=box.Position
       local n=p.Y<1588 and V(0,-1,0) or V(p.X,(p.Y-1588)*2.02,p.Z).Unit
       hit={Normal=n,Distance=0,shield=true}
      end
      if hit and (not struck or hit.Distance<struck.Distance) then struck=hit impact=i end
     end
    end
    if struck then
     local speed=math.abs(vel:Dot(struck.Normal))
     if type(struck)=="table" and struck.shield then notify("DOME EXCLUSION")
     elseif speed>3 then hp[impact]=math.max(0,hp[impact]-math.floor(speed*.87)) end
     for _,a in pieces[impact] do
      if hp[impact]==100 then continue end
      if hp[impact]==0 then if a==seat then root.Anchored=true end a:Destroy() else a.Color=Color3.fromHex("b14730") end
     end
     vel=(vel-1.42*vel:Dot(struck.Normal)*struck.Normal)*.78
     if struck.Distance>.05 then cf+=travel.Unit*(struck.Distance-.05) end
    else
     local before=cf.Position
     local after=before+travel
     if before.Z>=-569 and after.Z< -569 then
      if gate<.999 or not cleared then vel=V(vel.X,vel.Y,0) notify("OPEN GATE")
      else departed=true crossed=false cf+=travel end
     elseif before.Z< -569 and after.Z>=-569 then
      local at=before:Lerp(after,(-569-before.Z)/travel.Z)
      if not cleared or gate<.999 or math.abs(at.X-x)>20 or math.abs(at.Y-1551)>18 then
       vel=V(vel.X,vel.Y,-math.abs(vel.Z)*.36) notify("ACCESS DENIED")
      else crossed=true cf+=travel end
     else
      if after.Z< -570 then crossed=false end
      cf+=travel
     end
    end
    if cf.Position.Magnitude>12000 or cf.Position.Y<100 then break end
   end
   b.build:PivotTo(cf)
   if hp[cockpit]==0 then root.CFrame=cf end
   if t-last>.1 then
    last=t
    local state=hp[cockpit]<=0 and "STRANDED" or not departed and "POWER ON" or "INERTIAL"
    local nav=cleared and (gate<.999 and "OPENING" or "GATE OPEN") or (gate>0 and "CLOSING" or distance>100 and "OUT OF RANGE" or "GATE CLOSED")
    if crossed then
     local off=cf.Position-pad
     if math.abs(off.X)>5 or math.abs(off.Z)>6 then nav="CENTER ON PAD"
     elseif cf.LookVector.Z<=.975 then nav="FACE +Z"
     elseif vel.Magnitude>10 then nav="SLOW DOWN"
     else nav="Q DESCEND" end
    end
    if t<untilTime then nav=notice end
    signal:FireClient(pl,"","Flight",{cf,vel,hp[cockpit],hp[engine],hp[gyro],state,impact>0 and hp[impact] or 100,brakes,braking,crossed and pad or entry,nav,cleared,crossed,departed,gate,distance})
   end
  end
 end)
 pilots[pl]=nil
 char:SetAttribute("Flying",nil)
 if root.Parent then root.Anchored=false end
 if pl.Parent and b.owner==pl then
  for i=#hp,1,-1 do if hp[i]<=0 then table.remove(b.blocks,i) end end
  if landed then pl:SetAttribute("Credits",(pl:GetAttribute("Credits") or 0)+25) say(pl,"Manual landing complete   /   +25 SC")
  elseif departed and t>6 and hp[cockpit]>0 then pl:SetAttribute("Credits",(pl:GetAttribute("Credits") or 0)+15) say(pl,"Test sortie complete   /   +15 SC") end
 end
 if not ok then warn(err) end
end
