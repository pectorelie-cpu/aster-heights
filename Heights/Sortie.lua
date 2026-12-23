local V,F=Vector3.new,CFrame.new
local run=game:GetService("RunService")
local remote=Instance.new("RemoteEvent")
remote.Name="VectorControl"
remote.Parent=game.ReplicatedStorage
local pilots={}
remote.OnServerEvent:Connect(function(pl,dir,thrust,home)
 local st=pilots[pl]
 if not st or typeof(dir)~="Vector3" or not (dir.Magnitude>.99 and dir.Magnitude<1.01) then return end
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
 local hp={} local pieces={}
 for i,v in b.blocks do hp[i]=100 pieces[i]={} end
 for _,a in b.build:GetChildren() do table.insert(pieces[a:GetAttribute("Module")],a) end
 local filter=RaycastParams.new()
 filter.FilterDescendantsInstances={char,b.build,b.shield}
 filter.RespectCanCollide=true
 local st={dir=V(0,0,-1),updated=os.clock()}
 pilots[pl]=st
 local seat=b.seat
 local function seated()return seat and seat.Parent and seat.Occupant==char.Humanoid end
 if not seated() then pilots[pl]=nil say(pl,"Board the cockpit first.") return end
 char:SetAttribute("Flying",true)
 b.build.WorldPivot=F(origin)
 local vel=V() local cf=F(origin) local t=0 local last=-1 local impact=0
 local ok,err=pcall(function()
  while pl.Parent and char==pl.Character and root.Parent and char.Humanoid.Health>0 and not st.home do
   if hp[cockpit]>0 and not seated() then break end
   local dt=math.min(.05,run.Heartbeat:Wait()) t+=dt
   if t<2.8 then
    local u=math.min(1,t/.85) local a=math.clamp((t-.85)/1.95,0,1)
    cf=F(origin:Lerp(departure,u*u*(3-2*u))+V(0,0,-107*a*a))
    vel=V(0,0,-109*a)
   else
    if hp[cockpit]>0 and hp[gyro]>0 then
     local target=CFrame.lookAt(cf.Position,cf.Position+st.dir)
     cf=cf:Lerp(target,1-math.exp(-4.4*dt))
    end
    if hp[cockpit]>0 and hp[engine]>0 and st.gas and os.clock()-st.updated<.5 then
     vel+=cf.LookVector*47*dt
     if vel.Magnitude>210 then vel=vel.Unit*210 end
    end
    local travel=vel*dt
    local struck
    if travel.Magnitude>.0001 then
     for i,v in b.blocks do
      if hp[i]<=0 then continue end
      local box=cf*F((cell(v)-cell(b.blocks[cockpit]))*3)
      local size=V(2.85,2.85,2.85)
      if i==cockpit then box=box*F(0,1.5,0) size=V(2.85,5.85,2.85) end
      local hit=workspace:Blockcast(box,size,travel,filter)
      if hit and (not struck or hit.Distance<struck.Distance) then struck=hit impact=i end
     end
    end
    if struck then
     local speed=math.abs(vel:Dot(struck.Normal))
     hp[impact]=math.max(0,hp[impact]-math.max(5,math.floor(speed*.87)))
     for _,a in pieces[impact] do
      if hp[impact]==0 then if a==seat then root.Anchored=true end a:Destroy() else a.Color=Color3.fromHex("b14730") end
     end
     vel=(vel-1.42*vel:Dot(struck.Normal)*struck.Normal)*.78
     cf+=struck.Normal*.22
    else cf+=travel end
    if cf.Position.Magnitude>12000 or cf.Position.Y<100 then break end
   end
   b.build:PivotTo(cf)
   if hp[cockpit]==0 then root.CFrame=cf end
   if t-last>.1 then
    last=t
    local state=t<2.8 and "LAUNCH" or hp[cockpit]<=0 and "STRANDED" or "INERTIAL"
    signal:FireClient(pl,"","Flight",{cf,vel,hp[cockpit],hp[engine],hp[gyro],state,impact>0 and hp[impact] or 100})
   end
  end
 end)
 pilots[pl]=nil
 char:SetAttribute("Flying",nil)
 if root.Parent then root.Anchored=false end
 if pl.Parent and b.owner==pl then
  for i=#hp,1,-1 do if hp[i]<=0 then table.remove(b.blocks,i) end end
  if t>6 and hp[cockpit]>0 then pl:SetAttribute("Credits",(pl:GetAttribute("Credits") or 0)+15) say(pl,"Test sortie complete   /   +15 SC") end
 end
 if not ok then warn(err) end
end
