local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local players=game.Players
local run=game:GetService("RunService")
local base=V(0,1600,0)
local dark,bronze,gold,blue="192933","ae7447","ffd79b","9fdcec"
local function height(i)return 12+14*(i-1) end
return function(signal)
 local map=workspace:FindFirstChild("Map")
 local shaft=map and map:FindFirstChild("East elevator") or Instance.new("Folder",workspace) shaft.Name="East elevator"
 local car=shaft:FindFirstChild("Glass car") or Instance.new("Model",shaft) car.Name="Glass car"
 local function p(parent,x,y,z,w,h,d,c,mat)
  local a=Instance.new("Part") a.Anchored=true a.Size=V(w,h,d) a.Position=base+V(x,y,z)
  a.Material=mat or Enum.Material.Metal a.Color=C(c)
  if mat==Enum.Material.Glass then a.Transparency=.78 a.CastShadow=false end
  a.Parent=parent return a
 end
 local function label(a,text,face)
  local g=Instance.new("SurfaceGui",a) g.Face=face g.LightInfluence=.07 g.CanvasSize=Vector2.new(470,152)
  local l=Instance.new("TextLabel",g) l.BackgroundTransparency=1 l.Text=text l.TextColor3=C(gold)
  l.Size=UDim2.fromScale(1,1) l.Font=Enum.Font.GothamBold l.TextSize=87
  return l
 end
 local roof=(workspace:GetAttribute("SuiteLevels") or 5)+1
 local current,busy=1,false
 local landings={} local displays={} local hall={}
 local queue={} local requested={}
 local function call(i)
  if requested[i] or (i==current and not busy) then return end
  requested[i]=true table.insert(queue,i)
 end
 local function door(parent,x,y,landing)
  local pair={}
  for _,side in {-1,1} do
   local a=p(parent,x,y+4.7,63+side*2, .28,9.4,4,dark)
   local stripe=p(parent,x-.17,y+4.7,63+side*.17,.08,9.1,.09,gold,Enum.Material.Neon)
   for _,v in {a,stripe} do
    v:SetAttribute("DoorFloor",landing) v:SetAttribute("DoorOffset",v==a and side*2 or side*.17)
   end
   table.insert(pair,{a,side*2}) table.insert(pair,{stripe,side*.17})
  end
  return pair
 end
 local function slide(pair,ratio)
  for _,v in pair do
   local a,d=v[1],v[2]
   a.Position=V(a.Position.X,a.Position.Y,63+d+math.sign(d)*4.12*ratio)
  end
 end
 local floor,keypad,inner
 if map then
  floor=car.PrimaryPart keypad=car:FindFirstChild("AsterLiftPad")
  inner={}
  for i=1,roof do landings[i]={} end
  for _,node in shaft:GetDescendants() do
   local i=node:GetAttribute("DoorFloor")
   if i then
    local bucket=i==0 and inner or landings[i]
    if bucket then table.insert(bucket,{node,node:GetAttribute("DoorOffset")}) end
   elseif node.Name=="Call terminal" then hall[node:GetAttribute("Landing")]=node
   elseif node:GetAttribute("FloorDisplay") then displays[node:GetAttribute("FloorDisplay")]=node end
  end
 else
 for i=1,roof do
  local h=height(i)
  p(shaft,64.9,h-.5,63,3.8,1,12,dark)
  p(shaft,66,h+11.7,63,.68,4.6,12,dark)
  for _,s in {-1,1} do p(shaft,66,h+4.7,63+s*5,.7,9.4,2,bronze) end
  landings[i]=door(shaft,66,h,i)
  local title=p(shaft,65.58,h+10.7,63,.13,1.87,8,dark)
  displays[i]=label(title,"LIFT    01",Enum.NormalId.Left)
  displays[i]:SetAttribute("FloorDisplay",i)
  p(shaft,65.48,h+4.2,58.13,.37,3.34,2.52,bronze)
  local button=p(shaft,65.15,h+4.2,58.13,.35,3.06,2.295,dark)
  button.Name="Call terminal" button:SetAttribute("Landing",i) hall[i]=button
 end
 for _,s in {-1,1} do
  for _,x in {67,79} do p(shaft,x,53+(roof-6)*7,63+6.6*s,.7,86+(roof-6)*14,.7,bronze) end
 end
 floor=p(car,73,11.67,63,12.6,.66,11.8,dark) car.PrimaryPart=floor
 p(car,73,22.26,63,12.6,.64,11.8,dark)
 p(car,79,17,63,.3,10,11.8,blue,Enum.Material.Glass)
 for _,s in {-1,1} do
  p(car,73,17,63+s*5.8,12,.3+9.7,.32,blue,Enum.Material.Glass)
  p(car,73,15.2,63+s*5.45,12,.21,.23,bronze)
  p(car,73,21.82,63+s*4.85,11,.12,.19,gold,Enum.Material.Neon)
  p(car,66.8,17,63+s*4.9,.27,10,1.82,dark)
 end
 keypad=p(car,78.45,16,63,.85,4,3,dark)
 keypad.Name="AsterLiftPad"
 local lamp=Instance.new("PointLight",keypad) lamp.Range=14 lamp.Color=C(gold) lamp.Brightness=1.6
 inner=door(car,66.8,12,0)
 end
 slide(inner,1) slide(landings[1],1)
 local function inside(root)
  local v=root.Position-floor.Position
  return math.abs(v.X)<6.16 and math.abs(v.Z)<5.86 and v.Y>0 and v.Y<10.5
 end
 signal.OnServerEvent:Connect(function(pl,verb,i)
  if verb=="Pad" then
   local r=pl.Character and pl.Character.PrimaryPart
   if not busy and r and inside(r) then signal:FireClient(pl,"","Floors",current) end
   return
  end
  if verb=="Call" and type(i)=="number" and hall[i] then
   local r=pl.Character and pl.Character.PrimaryPart
   if r and r.Position.X<66.2 and (r.Position-hall[i].Position).Magnitude<=12 then
    call(i) signal:FireClient(pl,not busy and current==i and "The elevator is here." or string.format("Elevator requested on level %02d",i),"Chime")
   end
   return
  end
  if verb~="Lift" or busy or type(i)~="number" or not landings[i] then return end
  local root=pl.Character and pl.Character.PrimaryPart
  if root and inside(root) then call(i) end
 end)
 local function animate(seconds,fn)
  local elapsed=0
  repeat
   elapsed+=run.Heartbeat:Wait()
   local t=math.min(1,elapsed/seconds)
   fn(t*t*(3-2*t))
  until elapsed>=seconds
 end
 local function trip(target)
  busy=true
  local riders={}
  local y0=height(current) local y1=height(target)
  for _,pl in players:GetPlayers() do
   local char=pl.Character local root=char and char:FindFirstChild("HumanoidRootPart")
   if root and inside(root) and not root.Anchored then
    root.Anchored=true riders[root]=root.CFrame
    root:SetAttribute("LiftOffset",root.Position.Y-floor.Position.Y)
    signal:FireClient(pl,string.format("Level %02d   /   %s",target,target==roof and "Rooftop party" or target==1 and "Lobby" or "Guest suites"),"Door")
   end
  end
  local function release()
   for root in pairs(riders) do
    if root.Parent then root:SetAttribute("LiftOffset",nil) root.Anchored=false root.AssemblyLinearVelocity=V() end
   end
  end
  local ok,err=pcall(function()
   animate(.64,function(t)slide(landings[current],1-t) slide(inner,1-t)end)
   local duration=.85+math.abs(target-current)*.49
   car:SetAttribute("Route",V(1600+y0-.33,1600+y1-.33,duration))
   car:SetAttribute("Departure",workspace:GetServerTimeNow())
   -- The server sends only the departure and final pose. A replicated CFrame
   -- every Heartbeat would compete with local display-rate interpolation.
   local last
   animate(duration,function(t)
    local level=math.round(current+(target-current)*t)
    if level~=last then
     last=level shaft:SetAttribute("Floor",level)
     for _,l in displays do l.Text=string.format("LIFT    %02d",level) end
    end
   end)
   car:PivotTo(F(base+V(73,y1-.33,63)))
   for root,cf in pairs(riders) do if root.Parent then root.CFrame=cf+V(0,y1-y0,0) end end
   current=target
   animate(.64,function(t)slide(landings[current],t) slide(inner,t)end)
  end)
  if not ok then
   warn(err) car:PivotTo(F(base+V(73,height(current)-.33,63)))
   slide(inner,1) slide(landings[current],1)
  end
  car:SetAttribute("Departure",nil)
  release()
  busy=false
 end
 local blockerWarn=setmetatable({},{__mode="k"})
 task.spawn(function()
  while task.wait(.18) do
   if #queue==0 then continue end
   local to=table.remove(queue,1) requested[to]=nil
   if to~=current then
    -- Wait until both door tracks are clear.
    local blocked=false
    local blocker
    for _,pl in players:GetPlayers() do
     local root=pl.Character and pl.Character.PrimaryPart
     if root then
      local rel=root.Position-floor.Position
      if math.abs(rel.X+6.6)<1.7 and math.abs(rel.Z)<4.4 and rel.Y>0 and rel.Y<10 then blocked=true blocker=pl end
     end
    end
    if blocked then
     if blocker and os.clock()>=(blockerWarn[blocker] or 0) then
      blockerWarn[blocker]=os.clock()+2.5
      signal:FireClient(blocker,"Step clear of elevator doors","Chime")
     end
     call(to)
    else
     trip(to)
     task.wait(1.2)
    end
   end
  end
 end)
end
