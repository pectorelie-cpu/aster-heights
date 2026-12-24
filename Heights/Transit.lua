-- T1 runs on the shared station clock. Travellers are server-owned during the trip.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local mat=Enum.Material
local navy,slate,bone,bronze,gold,ice,glass="12202c","394954","d8d2bb","a26943","ffb971","8fedef","31596b"
local map=workspace:FindFirstChild("Map")
local line=map and map:FindFirstChild("Aster T1") or Instance.new("Folder")
line.Name="Aster T1"
local target=line
local function p(x,y,z,w,h,d,c,m,solid)
 local a=Instance.new("Part")
 a.Anchored=true a.CanCollide=solid or false a.CanTouch=false a.CanQuery=a.CanCollide
 a.Color=C(c) a.Size=V(w,h,d) a.Position=V(x,1600+y,z) a.Material=m or mat.Metal
 if m==mat.Glass then a.Transparency=.64 end
 if m==mat.Glass or m==mat.Neon then a.CastShadow=false end
 a.Parent=target return a
end
local function lit(x,y,z,w,h,d,c)return p(x,y,z,w,h,d,c,mat.Neon)end
local function lamp(part,color,range)
 local l=Instance.new("PointLight",part) l.Color=C(color) l.Range=range l.Brightness=1.2
end
local faces=Enum.NormalId
local function sign(x,y,z,w,h,str,c,face)
 local side=face==faces.Left or face==faces.Right
 local a=p(x,y,z,side and .22 or w,h,side and w or .22,navy)
 local gui=Instance.new("SurfaceGui",a) gui.Face=face gui.LightInfluence=.07
 gui.CanvasSize=Vector2.new(w*40,h*40)
 local t=Instance.new("TextLabel",gui)
 t.Position=UDim2.fromScale(.04,.12) t.Size=UDim2.fromScale(.92,.76) t.TextScaled=true
 t.Font=Enum.Font.GothamMedium t.BackgroundTransparency=1 t.TextColor3=C(c) t.Text=str
 return t
end
local T=require(game.ReplicatedStorage:WaitForChild("LineT1"))
local from,to=T.origin,T.finish
local stops={}
local car
if map then
 car=line:FindFirstChild("Meridian")
 for i=1,#T.stations do
  local gate=line:FindFirstChild("Platform gate "..i,true)
  if not gate then
   gate=p(0,0,0,.3,12,10,navy,nil,true)
   gate.Name="Platform gate "..i gate.Transparency=1 gate.CastShadow=false
   gate.CFrame=T.frame(i-1)*F(8,6,0)
  end
  stops[i]={gate=gate}
 end
else
-- Three-dimensional rails follow the same curve as the car.
for n=-5,42 do
 local u,v=n/38,(n+1)/38
 local function rail(offset,y,width,height,color,neon)
  local a=(T.frame(u)*F(offset,y,0)).Position
  local b=(T.frame(v)*F(offset,y,0)).Position
  local stripe=p(0,0,0,width,height,(a-b).Magnitude+.07,color,neon and mat.Neon)
  stripe.CFrame=F((a+b)*.5,b)
 end
 rail(0,-5,11,2.7,slate)
 for _,s in {-1,1} do
  rail(4*s,-3,1.3,1.72,bronze)
  rail(4*s,-2.11,.36,.11,ice,true)
 end
 if n%4==0 then
  local at=T.point(u)
  p(at.X,(at.Y-1676)/2,at.Z,4,at.Y-1610+66,5,slate,nil,true)
  p(at.X,at.Y-1608,at.Z,10,3,7,navy)
  lit(at.X,at.Y-1609.6,at.Z,9.7,.22,6.6,ice)
 end
end
local function barrier(x,y,z,w,h,d)
 local a=p(x,y,z,w,h,d,navy,nil,true)
 a.Transparency=1 a.CastShadow=false return a
end
-- Walk from the base of the stairs to the blue line.
for _,x in {5,13} do lit(x,.058,-81,.086,.04,79,ice) end
sign(9,9,-119,18,3.8,"T1   /   HANGARS",ice,faces.Back)
for _,x in {0,18} do p(x,5,-119,.48,10,.48,bronze,nil,true) end
for i,z in {from,to} do
 local departure=i==1
 local destination=departure and "HANGARS" or "ASTER HOTEL"
 p(9,-2,z,22,4,68,slate,mat.Slate,true)
 p(9,-35,z,14,62,54,navy,nil,true)
 p(9,11,z,24,1,56,navy,nil,true)
 for j=-3,3 do
  local a=z+j*8
  if departure or math.abs(j)>1 then
   p(18,5.25,a,.86,10.5,1.12,bronze,nil,true)
   lit(17.53,5.7,a,.08,7,.16,gold)
  end
  p(9,10.32,a,22,.35,.76,slate)
  lit(9,10.12,a,14,.08,.23,gold)
 end
 for _,s in {-1,1} do
  lamp(lit(7,10,z+s*13,1,.1,4,gold),gold,20)
  p(-1,2,z+s*19,.35,4,30,glass,mat.Glass,true)
  lit(-1,4,z+s*19,.39,.1,30,ice)
  p(18,2,z+s*22,.32,4,24,glass,mat.Glass,true)
  p(15,.87,z+s*17,4,1.74,9,bronze,mat.Wood,true)
  p(16.7,2.4,z+s*17,.6,1.8,9,slate,mat.Fabric,true)
  for k=-1,1 do
   local seat=Instance.new("Seat",line)
   seat.Size=V(2.84,.32,2.88) seat.Anchored=true seat.Material=mat.Fabric seat.Color=C("437478")
   seat.CFrame=F(14.86,1601.9,z+s*17+2.96*k)*A(0,math.pi/2,0)
  end
  if not departure or s<0 then p(9,2,z+s*33.8,20,4,.4,glass,mat.Glass,true) end
 end
 if departure then p(18,2,z,.32,4,22,glass,mat.Glass,true) end
 lit(.5,.041,z,.31,.06,66,gold)
 local gate=barrier(-1,6,z,.3,12,10)
 local ramp=p(-2.33,-.18,z,3.55,.32,9.9,slate,nil,true)
 ramp.Transparency=1
 -- Only static contact geometry carries free-moving avatars during a station stop.
 barrier(-9,-.47,z,12,.94,39)
 barrier(-9,8.5,z,12,.74,39)
 barrier(-14.79,4,z,.42,8,39)
 for _,side in {-1,1} do
  barrier(-9,4,z+side*19,12,8,.35)
  barrier(-3.21,4,z+side*12,.42,8,14)
  barrier(-1,7,z+side*19.5,.3,18,29)
  p(-1,5,z+side*5.3,.76,10,.66,slate,nil,true)
  lit(-.6,5,z+side*5.3,.07,8,.11,ice)
 end
 for n=1,8 do
  local v=T.seat(n).Position
  barrier(-9+v.X,1.1,z+v.Z,2.45,2.2,3.5)
 end
 local board=p(-.93,8.9,z,.54,2.9,19,navy)
 board.Name="Route"..i
 for _,side in {-1,1} do
  lit(-.64,8.9,z+side*9.38,.05,2.72,.1,ice)
 end
 gate.Name="Platform gate "..i
 stops[i]={gate=gate,z=z}
end
-- Hangar customs, exterior only. The pressure doors remain shut.
local z=to
p(46,-2,z,52,4,47,slate,mat.Slate,true)
p(47,-36,z,50,64,43,navy,nil,true)
p(98,-9,z,62,90,104,navy,nil,true)
p(98,36,z,69,2,110,slate,nil,true)
p(98,39,z,57,4,92,navy)
p(59,18,z,33,1.6,61,bone,nil,true)
lit(42.4,17.74,z,.28,.4,59,gold)
for _,s in {-1,1} do
 for _,v in (s<0 and {{24,9},{56,33}} or {{46,53}}) do
  p(v[1],2,z+s*23,v[2],4,.6,glass,mat.Glass,true)
  lit(v[1],4,z+s*23,v[2],.13,.61,ice)
 end
 p(66,6,z+s*5,2,12,9.85,slate,nil,true)
 for n=1,5 do p(64.93,n*1.93,z+s*5,.22,.11,9,navy) end
 p(63,7.4,z+s*11,5,14.8,2,bone,nil,true)
 lit(60.43,7.4,z+s*11,.18,12,.46,gold)
 lit(43,.064,z+s*5,46,.045,.19,ice)
 for j=0,5 do
  local a=z+s*(17+j*6)
  p(64,16,a,6,33,4,j%3==0 and bronze or slate,nil,true)
  lit(60.87,26,a,.32,9,1,ice)
 end
 for j=0,3 do
  local x=69+j*17
  p(x,23,z+s*52,5,32,4,bone)
  lit(x,39.4,z+s*52,1,.8,1,"ff7351")
 end
 lamp(lit(54,17,z+s*9,13,.4,.6,gold),gold,26)
end
sign(60.66,25,z,30,8,"H A N G A R S",bone,faces.Left)
sign(64,8,z,15,2,"BAY DIRECTORY    /    01 - 12",gold,faces.Left)
sign(28,8,z,16,3.5,"T1   /   HOTEL",ice,faces.Right)
for _,s in {-1,1} do p(28,4,z+s*8,.44,8,.44,bronze,nil,true) end

-- Observation car. All panels are visual, with client interpolation on a fixed route.
car=Instance.new("Model") car.Name="Meridian" target=car
car.PrimaryPart=p(-9,-.47,from,12,.94,39,navy)
p(-9,.02,from,11.8,.12,38,slate,mat.Slate)
p(-9,8.5,from,12,.74,39,bone)
p(-9,9,from,9,.5,32,slate)
for _,s in {-1,1} do
 local x=-9+s*5.79
 -- Right side has a ten-stud boarding aperture.
 for _,k in {-1,1} do
  local dz=from+k*(s==1 and 12 or 9.5)
  local len=s==1 and 14 or 19
  p(x,1,dz,.46,2,len,bone)
  p(x,4.7,dz,.2,5.45,len,glass,mat.Glass)
  lit(x+s*.27,1.58,dz,.09,.19,len,ice)
 end
 p(x,7.74,from,.48,.94,38,navy)
 lit(-9+s*3,8.04,from,.34,.1,36,gold)
 local a=from+s*19
 p(-9,4.87,a,11.8,6.2,.26,glass,mat.Glass)
 p(-9,1,a,12,2.7,2,slate)
 p(-9,7.98,a,12,.9,1.7,navy)
 lit(-9,1.63,a+s*1.04,9,.26,.12,ice)
 for _,j in {-19,-5,5,19} do p(x,4.7,from+j,.47,5.6,.41,slate) end
 for j=1,4 do
  local az=from+T.seat(j).Position.Z
  local ax=-9+s*3.82
  p(ax,1.07,az,2.48,2,3.55,navy)
  p(ax,2.03,az,2.55,.46,3.62,"436368",mat.Fabric)
  p(ax+s*1.12,3,az,.49,2.6,3.58,"436368",mat.Fabric)
  p(ax+s,4.54,az,.63,.74,2.8,bronze,mat.Fabric)
 end
end
lamp(lit(-9,8,from,1,.1,8,gold),gold,19)
car.Parent=line
end
-- Each train owns its seats. A second train can carry another passenger in seat 1.
local legacy=not map
local count=legacy and 1 or T.fleet
car.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
local riders,occupied,frames={},{},{}
for id=1,count do
 occupied[id]={}
 if id>1 then
  local copy=car:Clone()
  copy.Name="Meridian "..id
  copy:PivotTo(T.frame(id-1)*F(0,-.47,0))
  copy.Parent=line
 end
end
local event=Instance.new("RemoteEvent",line) event.Name="CabinSeat"
local pose=T.bind(line,count,true)
local epoch=workspace:GetServerTimeNow()
pose(0)
for id=1,count do
 local body=line:FindFirstChild(id==1 and "Meridian" or "Meridian "..id)
 if body and body.PrimaryPart then body:SetAttribute("RestPivot",body.PrimaryPart.CFrame) end
end
line:SetAttribute("Trains",count)
line:SetAttribute("Epoch",epoch)
if not map then line.Parent=workspace end
local function board(pl,root,h,id)
 local r={root=root,char=pl.Character,h=h,rotate=h.AutoRotate,id=id}
 root.Anchored=true h.AutoRotate=false riders[pl]=r
 r.char:SetAttribute("TransitTrain",id)
 return r
end
local function release(pl)
 local r=riders[pl] if not r then return end
 if r.seat then occupied[r.id][r.seat]=nil end
 riders[pl]=nil
 r.char:SetAttribute("TransitOffset",nil)
 r.char:SetAttribute("TransitSeat",nil)
 r.char:SetAttribute("TransitTrain",nil)
 if r.root.Parent then
  r.h.Sit=false r.h.AutoRotate=r.rotate
  r.root.Anchored=false
  r.root.AssemblyLinearVelocity=V(0,0,0)
 end
end
game.Players.PlayerRemoving:Connect(release)
local function setOffset(r,offset,n)
 r.offset=offset r.seat=n r.h.Sit=n~=nil
 r.char:SetAttribute("TransitOffset",offset)
 r.char:SetAttribute("TransitSeat",n)
end
local closing=T.dwell-1.1
event.OnServerEvent:Connect(function(pl,n,id)
 if type(id)~="number" or id%1~=0 or not occupied[id] then return end
 local _,s,u=T.travel(workspace:GetServerTimeNow()-epoch,id,legacy)
 local root=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
 local h=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
 if not root or not h or h.Health<=0 then return end
 local cf=T.trainFrame(u)
 local r=riders[pl]
 if r and (r.id~=id or r.char~=pl.Character) then return end
 if r and r.seat then
  local seat=r.seat
  occupied[id][seat]=nil
  local p=T.seat(seat).Position
  setOffset(r,F(math.sign(p.X),3.2,p.Z),nil)
  root.CFrame=cf*r.offset
  if s>=1.1 and s<closing then release(pl) end
  return
 end
 if type(n)~="number" or n%1~=0 or n<1 or n>8 or occupied[id][n] or (not r and (root.Anchored or h.Sit or s>=closing)) then return end
 local seat=T.seat(n)
 local localPos=cf:PointToObjectSpace(root.Position)
 if (localPos-seat.Position).Magnitude>6 or math.abs(localPos.X)>5.9 then return end
 occupied[id][n]=pl
 r=r or board(pl,root,h,id)
 setOffset(r,seat,n)
 root.CFrame=cf*seat
end)
local function collect(id,platform)
 for _,pl in game.Players:GetPlayers() do
  local char=pl.Character
  local root=char and char:FindFirstChild("HumanoidRootPart")
  local h=char and char:FindFirstChildOfClass("Humanoid")
  if not riders[pl] and root and not root.Anchored and h and h.Health>0 and not h.Sit then
   local v=platform:PointToObjectSpace(root.Position)
   if math.abs(v.Z)<19 and v.Y>0 and v.Y<8 and v.X> -5.9 and v.X<9.5 then
    if v.X<6.2 then
     local x=math.clamp(v.X,-4.8,4.8)
     local y=math.clamp(v.Y,2.8,5.35)
     local rotation=platform.Rotation:ToObjectSpace(root.CFrame.Rotation)
     setOffset(board(pl,root,h,id),F(x,y,v.Z)*rotation,nil)
    else
     root.CFrame+=platform:VectorToWorldSpace(V(10-v.X,0,0))
    end
   end
  end
 end
end
local last={}
local nextPose=0
local stepT2=nil
game:GetService("RunService").Heartbeat:Connect(function()
 local t=workspace:GetServerTimeNow()-epoch
 -- Low-rate server proxy updates for late joiners/checks; clients animate locally.
 if t>=nextPose then pose(t,true) nextPose=t+.25 end
 for id=1,count do
  local station,s=T.travel(t,id,legacy)
  local phase=station*2+(s>=closing and 1 or 0)
  if last[id]~=phase then
   last[id]=phase
   if s>=closing and s<T.dwell then collect(id,T.frame(station-1)) end
  end
 end
 for j,stop in stops do
  local s=T.arrival(t,j,legacy)
  stop.gate.CanCollide=not (s>=1.1 and s<closing)
 end
 table.clear(frames)
 for pl,r in riders do
  if r.char~=pl.Character or r.h.Health<=0 or not r.root.Parent then release(pl)
  else
   if not frames[r.id] then
    local _,_,u=T.travel(t,r.id,legacy)
    frames[r.id]=T.trainFrame(u)
   end
   r.root.CFrame=frames[r.id]*r.offset
   local _,s=T.travel(t,r.id,legacy)
   if not r.seat and s>=1.1 and s<closing then release(pl)
   elseif r.seat and not r.h.Sit then r.h.Sit=true end
  end
 end
 if stepT2 then pcall(stepT2,workspace:GetServerTimeNow()) end
end)
-- === Line T2: Aster Hotel East <-> Aster Coffee Exchange ===
pcall(function()
 local T2=T and T.t2
 if not T2 or type(T2.schedule)~="function" then return end
 local isRealStudio=(type(typeof)=="function" and typeof(CFrame.new())=="CFrame")
 local t2Map=workspace:FindFirstChild("Map")
 local line2=t2Map and t2Map:FindFirstChild("Aster T2")
 if not line2 and not isRealStudio then return end
 if not line2 and isRealStudio then
  local deadline=os.clock()+3
  while not line2 and os.clock()<deadline do
   task.wait(0.25)
   t2Map=workspace:FindFirstChild("Map")
   line2=t2Map and t2Map:FindFirstChild("Aster T2")
  end
  if not line2 then
   line2=Instance.new("Folder")
   line2.Name="Aster T2"
   local parent=t2Map or workspace
   line2.Parent=parent
   -- Minimal elevated sky-rail fallback so T2 runs even without prebuilt map geometry.
   for seg=0,23 do
    local u0,u1=seg/24,(seg+1)/24
    local a0,a1=T2.point(u0),T2.point(u1)
    local mid=(a0+a1)*0.5
    local len=(a1-a0).Magnitude+0.25
    local beam=Instance.new("Part")
    beam.Name="T2Rail_"..seg
    beam.Anchored=true beam.CanCollide=false beam.CanTouch=false beam.CanQuery=false
    beam.Size=V(8,1.2,len) beam.Color=C("394954") beam.Material=mat.Metal
    beam.CFrame=F(mid,a1)*F(0,-1.8,0)
    beam.Parent=line2
    for _,side in {-1,1} do
     local strip=Instance.new("Part")
     strip.Anchored=true strip.CanCollide=false strip.CanTouch=false strip.CanQuery=false
     strip.Size=V(0.28,0.16,len) strip.Color=C(gold) strip.Material=mat.Neon strip.CastShadow=false
     strip.CFrame=F(mid,a1)*F(side*3.2,-1.15,0)
     strip.Parent=line2
    end
   end
   for idx=1,2 do
    local board=Instance.new("Part")
    board.Name="RouteT2_"..idx
    board.Anchored=true board.CanCollide=false board.CanTouch=false board.CanQuery=false
    board.Size=V(0.4,2.4,10) board.Color=C(navy) board.Material=mat.Metal
    local stCF=T2.frame(idx-1)
    board.CFrame=stCF*F(0,7.5,idx==1 and -10 or 10)
    board.Parent=line2
   end
  end
 end
 if not line2 then return end
 local t2Count=T2.trains or 2
 local t2Offset=T2.trainOffset or F(0,-0.47,0)
 local t2Rot=T2.trainRot or A(0,0,0)
 local function makeEspressoCar(name,u0)
  local m=Instance.new("Model")
  m.Name=name
  local cf0=T2.frame(u0)
  local floor=Instance.new("Part")
  floor.Name="Floor" floor.Anchored=true floor.CanCollide=false floor.CanTouch=false floor.CanQuery=true
  floor.Size=V(9,0.8,22) floor.Color=C("2c1e16") floor.Material=mat.Metal
  floor.CFrame=cf0*F(0,-0.4,0) floor.Parent=m
  m.PrimaryPart=floor
  local function addSub(dx,dy,dz,sx,sy,sz,hex,mType)
   local pt=Instance.new("Part")
   pt.Anchored=true pt.CanCollide=false pt.CanTouch=false pt.CanQuery=false
   pt.Size=V(sx,sy,sz) pt.Color=C(hex) pt.Material=mType or mat.Metal
   if mType==mat.Glass then pt.Transparency=0.55 pt.CastShadow=false end
   if mType==mat.Neon then pt.CastShadow=false end
   pt.CFrame=cf0*F(dx,dy,dz) pt.Parent=m
   return pt
  end
  addSub(0,6.6,0,9.2,0.6,22.2,"a26943",mat.Metal)
  addSub(0,7.0,0,7.0,0.3,18.0,"394954",mat.Metal)
  addSub(0,6.2,0,0.4,0.12,18.0,gold,mat.Neon)
  for _,s in {-1,1} do
   addSub(s*4.35,0.8,0,0.35,1.6,22.0,"523526",mat.Metal)
   addSub(s*4.35,3.7,0,0.2,4.2,21.0,glass,mat.Glass)
   addSub(s*4.56,1.2,0,0.08,0.18,21.6,gold,mat.Neon)
   addSub(0,0.9,s*10.7,9.0,2.2,0.6,"2c1e16",mat.Metal)
   addSub(0,3.8,s*10.7,8.8,3.8,0.25,glass,mat.Glass)
   addSub(0,1.4,s*11.05,6.4,0.2,0.12,gold,mat.Neon)
  end
  m.Parent=line2
  return m
 end
 local t2Cars={}
 for id=1,t2Count do
  local name="T2_Meridian "..id
  local body=line2:FindFirstChild(name)
  if not body then body=line2:FindFirstChild("Espresso "..id) end
  if not body and id==1 then body=line2:FindFirstChild("Espresso") end
  if not body and isRealStudio then
   body=makeEspressoCar(name,id-1)
  end
  if body then
   if not body.PrimaryPart then
    local anyPart=body:FindFirstChildWhichIsA("BasePart")
    if anyPart then body.PrimaryPart=anyPart end
   end
   body.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
   local sc=T2.schedule(0,id,t2Count)
   local cf0=T2.frame(sc.u)
   if body.PrimaryPart then
    body:PivotTo(cf0*t2Offset*t2Rot)
    body:SetAttribute("RestPivot",body.PrimaryPart.CFrame)
   end
   t2Cars[id]=body
  end
 end
 if not t2Cars[1] then return end
 local t2Event=line2:FindFirstChild("CabinSeat")
 if not t2Event then
  t2Event=Instance.new("RemoteEvent")
  t2Event.Name="CabinSeat"
  t2Event.Parent=line2
 end
 local t2Epoch=workspace:GetServerTimeNow()
 line2:SetAttribute("Trains",t2Count)
 line2:SetAttribute("Epoch",t2Epoch)
 local t2Riders,t2Occupied,t2Frames={},{},{}
 for id=1,t2Count do t2Occupied[id]={} end
 local function t2Release(pl,placeOnPlatform)
  local r=t2Riders[pl] if not r then return end
  if r.seat then t2Occupied[r.id][r.seat]=nil end
  t2Riders[pl]=nil
  if r.char then
   r.char:SetAttribute("T2Offset",nil)
   r.char:SetAttribute("T2Seat",nil)
   r.char:SetAttribute("T2Train",nil)
  end
  if r.root and r.root.Parent then
   if r.h then r.h.Sit=false r.h.AutoRotate=r.rotate end
   r.root.Anchored=false
   r.root.AssemblyLinearVelocity=V(0,0,0)
   if placeOnPlatform then
    local sc=T2.schedule(workspace:GetServerTimeNow()-t2Epoch,r.id,t2Count)
    if sc.state~="IN_TRANSIT" then
     local stIdx=sc.stationIndex or 1
     local sideOffset=(stIdx==1) and 7.5 or -7.5
     r.root.CFrame=T2.frame(stIdx-1)*F(sideOffset,3.2,0)
    end
   end
  end
 end
 game.Players.PlayerRemoving:Connect(t2Release)
 local function t2Board(pl,root,h,id,seatIdx)
  local r={root=root,char=pl.Character,h=h,rotate=h.AutoRotate,id=id,seat=seatIdx}
  local off=T2.seat(seatIdx)
  r.offset=off
  root.Anchored=true h.AutoRotate=false h.Sit=true
  t2Occupied[id][seatIdx]=pl
  t2Riders[pl]=r
  r.char:SetAttribute("T2Train",id)
  r.char:SetAttribute("T2Seat",seatIdx)
  r.char:SetAttribute("T2Offset",off)
  local sc=T2.schedule(workspace:GetServerTimeNow()-t2Epoch,id,t2Count)
  root.CFrame=T2.frame(sc.u)*off
 end
 t2Event.OnServerEvent:Connect(function(pl,n,id)
  if type(id)~="number" or id%1~=0 or not t2Occupied[id] then return end
  local char=pl.Character
  local root=char and char:FindFirstChild("HumanoidRootPart")
  local h=char and char:FindFirstChildOfClass("Humanoid")
  if not root or not h or h.Health<=0 then return end
  local r=t2Riders[pl]
  if r and (r.id~=id or r.char~=char) then return end
  local sc=T2.schedule(workspace:GetServerTimeNow()-t2Epoch,id,t2Count)
  if r then
   if sc.state=="IN_TRANSIT" then
    return
   end
   t2Release(pl,true)
   return
  end
  if type(n)~="number" or n%1~=0 or n<1 or n>8 or t2Occupied[id][n] then return end
  if root.Anchored or h.Sit or sc.state=="IN_TRANSIT" then return end
  local cf=T2.frame(sc.u)
  local seat=T2.seat(n)
  local lp=cf:PointToObjectSpace(root.Position)
  local diff=lp-seat.Position
  if math.sqrt(diff.X*diff.X+diff.Y*diff.Y+diff.Z*diff.Z)>10 then return end
  t2Board(pl,root,h,id,n)
 end)
 local t2Prompts={}
 for id,body in t2Cars do
  if body.PrimaryPart then
   local prompt=body.PrimaryPart:FindFirstChildOfClass("ProximityPrompt")
   if not prompt then
    prompt=Instance.new("ProximityPrompt")
    prompt.Name="BoardEspressoPrompt"
    prompt.ActionText="Board "..body.Name
    prompt.ObjectText="Aster T2 Express"
    prompt.KeyboardKeyCode=Enum.KeyCode.F
    prompt.MaxActivationDistance=11
    prompt.RequiresLineOfSight=false
    prompt.HoldDuration=0.1
    prompt.Parent=body.PrimaryPart
    prompt.Triggered:Connect(function(pl)
     local r=t2Riders[pl]
     if r then
      if r.id==id then
       local sc=T2.schedule(workspace:GetServerTimeNow()-t2Epoch,id,t2Count)
       if sc.state~="IN_TRANSIT" then t2Release(pl,true) end
      end
      return
     end
     local char=pl.Character
     local root=char and char:FindFirstChild("HumanoidRootPart")
     local h=char and char:FindFirstChildOfClass("Humanoid")
     if not root or not h or h.Health<=0 or root.Anchored or h.Sit then return end
     local sc=T2.schedule(workspace:GetServerTimeNow()-t2Epoch,id,t2Count)
     if sc.state=="IN_TRANSIT" then return end
     for s=1,8 do
      if not t2Occupied[id][s] then
       t2Board(pl,root,h,id,s)
       return
      end
     end
    end)
   end
   t2Prompts[id]=prompt
  end
 end
 local t2NextProxy=0
 stepT2=function(now)
  local t=now-t2Epoch
  if t>=t2NextProxy then
   t2NextProxy=t+0.25
   for id,body in t2Cars do
    if body and body.PrimaryPart then
     local sc=T2.schedule(t,id,t2Count)
     local cf=T2.frame(sc.u)
     body.PrimaryPart.CFrame=cf*t2Offset*t2Rot
     local pr=t2Prompts[id]
     if pr then
      local docked=(sc.state~="IN_TRANSIT")
      if pr.Enabled~=docked then pr.Enabled=docked end
      if docked then
       local label="Board T2 ("..sc.nextStation..")"
       if pr.ActionText~=label then pr.ActionText=label end
      end
     end
    end
   end
  end
  table.clear(t2Frames)
  for pl,r in t2Riders do
   if r.char~=pl.Character or not r.h or r.h.Health<=0 or not r.root or not r.root.Parent then
    t2Release(pl)
   else
    if not t2Frames[r.id] then
     local sc=T2.schedule(t,r.id,t2Count)
     t2Frames[r.id]=T2.frame(sc.u)
    end
    r.root.CFrame=t2Frames[r.id]*r.offset
    if r.seat and not r.h.Sit then r.h.Sit=true end
   end
  end
 end
end)
return line
