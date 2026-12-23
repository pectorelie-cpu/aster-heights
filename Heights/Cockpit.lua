local V,C=Vector3.new,Color3.fromHex
local M=Enum.Material
local dark,metal,bone,gold,cyan="131e27","354953","d8d6c6","d78d48","68ede7"
local module={}
function module.exit(b,char)
 if not char then return end
 char:SetAttribute("Piloting",nil)
 local h=char:FindFirstChild("Humanoid")
 if h then
  local weld=b.seat and b.seat:FindFirstChild("SeatWeld")
  if weld and weld.Part1 and weld.Part1:IsDescendantOf(char) then weld:Destroy() end
  h.Sit=false h.AutoRotate=true
  h:SetStateEnabled(Enum.HumanoidStateType.Jumping,b.jump~=false)
 end
 if b.prompt and b.prompt.Parent then b.prompt.Enabled=true end
 b.pilot=nil
end
function module.exitCrew(seat,char)
 if not char then return end
 char:SetAttribute("CrewShip",nil)
 char:SetAttribute("CrewSeatModule",nil)
 local h=char:FindFirstChild("Humanoid")
 if h then
  local weld=seat and seat:FindFirstChild("SeatWeld")
  if weld and weld.Part1 and weld.Part1:IsDescendantOf(char) then weld:Destroy() end
  h.Sit=false h.AutoRotate=true
  h:SetStateEnabled(Enum.HumanoidStateType.Jumping,true)
 end
end
function module.fit(b,index,v,part,signal)
 local function piece(x,y,z,w,h,d,c,m)
  local a=part(x,y,z,w,h,d,c,m)
  if y>1.49 then a:SetAttribute("Cell",V(v[1],v[2]+1,v[3])) end
  return a
 end
 piece(0,-1.23,0,2.99,.53,2.99,metal)
 piece(0,4.31,0,2.99,.36,2.99,bone)
 piece(0,1.58,1.39,2.84,5.1,.2,dark)
 piece(0,1.57,1.08,1.94,3.8,.34,metal,M.Fabric)
 piece(0,3.01,.94,1.37,.79,.38,dark,M.Fabric)
 piece(0,-.55,-1.31,2.87,.87,.32,bone)
 piece(0,-.31,-1.48,2.36,.1,.036,cyan,M.Neon)
 for _,s in {-1,1} do
  piece(1.38*s,-.41,0,.2,1.11,2.9,bone)
  for _,z in {-1.34,1.34} do
   piece(1.38*s,1.53,z,.18,5.35,.2,metal)
   piece(1.38*s,3.75,z,.2,.39,.22,gold)
  end
  for j=0,1 do
   local y=.77+j*2.18
   piece(s*1.416,y,0,.049,2.18,2.54,"508298",M.Glass).Transparency=.83
  end
  piece(s*.81,.38,-1.05,.43,2.1,.5,dark)
  piece(s*.81,1.44,-1.05,.45,.08,.52,gold)
  local stick=piece(s*.81,1.76,-1.05,.145,.58,.15,metal)
  stick:SetAttribute("Stick",s)
 end
 for j=0,1 do
  piece(0,.94+j*2.11,-1.373,2.61,2.11,.065,"568299",M.Glass).Transparency=.86
 end
 piece(0,4.03,-1.35,2.57,.1,.13,b.assembled and cyan or gold,M.Neon)
 local base=piece(0,-.75,.28,2.15,.42,1.7,dark,M.Fabric)
 if not b.assembled then return end
 local seat=Instance.new("Seat")
 seat.Name="PilotSeat" seat.Size=V(2,.22,1.64) seat.Position=base.Position+V(0,.29,0)
 seat.Anchored=true seat.CanCollide=false seat.CanTouch=false seat.Transparency=1
 seat:SetAttribute("Module",index) seat.Parent=b.build b.seat=seat
 local q=Instance.new("ProximityPrompt",seat)
 b.prompt=q q.KeyboardKeyCode=Enum.KeyCode.F q.HoldDuration=.22 q.RequiresLineOfSight=false
 q.ObjectText="Cockpit   /   Flight ready" q.ActionText="Board" q.MaxActivationDistance=10
 q.Triggered:Connect(function(pl)
  if pl~=b.owner or not b.assembled or seat.Occupant or (not q.Enabled and not b.planetParked) then return end
  local char=pl.Character local root=char and char.PrimaryPart local h=char and char:FindFirstChild("Humanoid")
  if not h or h.Health<=0 or h.Sit or not root or root.Anchored or (root.Position-seat.Position).Magnitude>11 then return end
  q.Enabled=false
  h.PlatformStand=false
  seat:Sit(h)
  task.delay(.25,function()
   if not seat.Parent or b.seat~=seat then return end
   if seat.Occupant~=h then
    q.Enabled=true signal:FireClient(pl,"Seat unavailable. Step closer and press F again.","Chime") return
   end
   b.jump=h:GetStateEnabled(Enum.HumanoidStateType.Jumping)
   h:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
   b.pilot=char h.AutoRotate=false
   char:SetAttribute("PlanetLanded",nil)
   char:SetAttribute("ZeroGEVA",nil)
   char:SetAttribute("Piloting",true)
  end)
 end)
 seat:GetPropertyChangedSignal("Occupant"):Connect(function()
  if not seat.Occupant and seat.Parent then
   q.Enabled=true
   if b.pilot and not b.pilot:GetAttribute("Flying") then module.exit(b,b.pilot) end
  end
 end)
end
return module
