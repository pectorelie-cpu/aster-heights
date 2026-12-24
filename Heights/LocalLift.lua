-- Pedestrian route to the bay 07 concourse. Opposite landing doors.
local V,F=Vector3.new,CFrame.new
local run=game:GetService("RunService")
local ink,metal,white,ice="172533","455765","c3c0ae","77eae5"
return function(yard,p,lit,sign)
 local car=yard:FindFirstChild("L2")
 local placed=car~=nil
 if not placed and workspace:GetAttribute("AsterMap") then return end
 if not placed then
 local function deck(x,z,w,d)
  p(x,-.55,z,w,1.1,d,metal,true)
  p(x,11,z,w,1,d,ink,true)
  lit(x,10.4,z,w*.65,.12,.19,ice)
 end
 deck(33.5,-421.75,11,10.5)
 deck(25,-432.5,28,11)
 deck(16,-453.5,10,31)
 for _,v in {{27.8,-421.75,.4,10.5},{39.2,-427.25,.4,21.5},{19.5,-426.8,17,.4},{10.8,-448,.4,42},{30,-438.2,18,.4},{21.2,-453.5,.4,31}} do
  local a=p(v[1],5,v[2],v[3],10,v[4],metal,true,Enum.Material.Glass) a.Transparency=.58
  lit(v[1],2.7,v[2],v[3]+.03,.12,v[4]+.03,ice)
 end
 for j=0,4 do
  local z=-440-j*6
  for _,s in {-1,1} do
   p(16+s*4.85,5,z,.28,10,.53,white,true)
   lit(16+s*3.7,.04,z,.1,.06,5.9,ice)
  end
 end
 sign(33.5,8,-417,10,1.9,"L2    /    WALK TO BAYS")
 sign(33,6,-437.6,10,2,"<   LIFT   07")
 for _,s in {-1,1} do p(16+s*5.25,-28,-475,.5,80,12,metal,true,Enum.Material.Concrete) end
 p(16,-23,-480.7,10,70,.6,ink,true)
 p(16,-29,-469.3,10,58,.6,metal,true)
 for j=1,10 do lit(16,-6*j,-480.32,9,.27,.12,ice) end
 car=Instance.new("Model",yard) car.Name="L2"
 local function cab(dx,y,z,w,h,d,c,solid,m)return p(16+dx,y,-475+z,w,h,d,c,solid,m,car)end
 car.PrimaryPart=cab(0,-.4,0,9.95,.8,11,ink,true)
 cab(0,9.6,0,9.95,.65,11,metal,true)
 for _,s in {-1,1} do
  cab(s*4.8,4.6,0,.32,9.2,11,white,true)
  cab(s*4.55,3,0,.15,.18,11,metal)
  cab(s*4.52,8.6,0,.1,.13,10,ice,false,Enum.Material.Neon)
 end
 cab(0,9.1,0,8,.1,.3,ice,false,Enum.Material.Neon)
 cab(-4.52,4,0,.19,2,2,ice,true,Enum.Material.Neon).Name="L2 control"
 end
 local current,busy=0,false
 local function trip(target)
  if busy or current==target then return end
  busy=true
  task.wait(.45)
  local riders={}
  for _,pl in game.Players:GetPlayers() do
   local r=pl.Character and pl.Character.PrimaryPart
   if r and not r.Anchored and math.abs(r.Position.X-16)<4.8 and math.abs(r.Position.Z+475)<5.35 and math.abs(r.Position.Y-current-1604)<6 then
    riders[r]=r.CFrame r.Anchored=true r:SetAttribute("L2Height",r.Position.Y-current)
   end
  end
  if car then
   car:SetAttribute("From",current)
   car:SetAttribute("Start",workspace:GetServerTimeNow()+.48)
  end
  local elapsed=0
  repeat
   elapsed+=run.Heartbeat:Wait()
   local t=math.clamp((elapsed-.48)/4,0,1)
   local y=current+(target-current)*t*t*(3-2*t)
   if t==1 then
    if car then car:PivotTo(F(16,1599.6+y,-475)) end
    for r,cf in riders do if r.Parent then r.CFrame=cf+V(0,y-current,0) end end
   end
  until elapsed>=4.48
  current=target if car then car:SetAttribute("Start",nil) end
  task.wait(.18)
  for r in riders do if r.Parent then r:SetAttribute("L2Height",nil) r.Anchored=false r.AssemblyLinearVelocity=V() end end
  busy=false
 end
 local function control(a,name,target)
  if not a then return end
  local q=a:FindFirstChildOfClass("ProximityPrompt") or Instance.new("ProximityPrompt",a)
  q.KeyboardKeyCode=Enum.KeyCode.F q.ObjectText="L2    /    Concourse" q.ActionText=name
  q.MaxActivationDistance=7 q.RequiresLineOfSight=false
  q.Triggered:Connect(function(pl)
   local root=pl.Character and pl.Character.PrimaryPart
   if root and (root.Position-a.Position).Magnitude<=8 and (target or root.Position.Z< -469.2) then trip(target or -68-current) end
  end)
 end
 local ctrl=car and car:FindFirstChild("L2 control")
 if ctrl then control(ctrl,"Change level",nil) end
 for _,y in {0,-68} do
  local z=y==0 and -469.18 or -480.82
  local a,doors=nil,{}
  if placed then
   a=yard:FindFirstChild("L2 call "..y,true)
   for _,s in {-1,1} do doors[s]=yard:FindFirstChild("L2 door "..y.."/"..s,true) end
  else
  sign(16,y+8.8,y==0 and -468.84 or -481.35,8,1.5,y==0 and "L2   /   BAY 07" or "L2   /   REGISTRY",y==0 and Enum.NormalId.Back or Enum.NormalId.Front)
  a=p(20.3,y+4,y==0 and -468.7 or -481.3,.84,1.6,.4,ice,true,Enum.Material.Neon)
  a.Name="L2 call "..y
  for _,s in {-1,1} do
   doors[s]=p(16+s*2.35,y+4,z,4.7,8,.27,metal,true)
   doors[s].Name="L2 door "..y.."/"..s
  end
  end
  if a then control(a,"Call lift",y) end
  local open=0
  run.Heartbeat:Connect(function(dt)
   local near=false
   if current==y and not busy then
    for _,pl in game.Players:GetPlayers() do
     local r=pl.Character and pl.Character.PrimaryPart
     if r and (r.Position-V(16,1604+y,z)).Magnitude<12 then near=true break end
    end
   end
   local nextOpen=math.clamp(open+(near and 1 or -1)*dt*2.5,0,1)
   if open==nextOpen then return end
   open=nextOpen
   for s,d in doors do if d then d.Position=V(16+s*(2.35+4.4*open),1604+y,z) end end
  end)
 end
end
