local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local M=Enum.Material
local dark,metal,bone,gold,cyan="131e27","354953","d8d6c6","d78d48","68ede7"
local module={}
local function sqDist(a,b)
 local d=a-b
 return d.X*d.X+d.Y*d.Y+d.Z*d.Z
end
local function rotXZ(dx,dz,rot)
 local r=(rot or 0)%4
 if r==1 then return dz,-dx
 elseif r==2 then return -dx,-dz
 elseif r==3 then return -dz,dx
 end
 return dx,dz
end
local function applySeatCF(seat,pos,rot)
 seat.Position=pos
 local r=(rot or 0)%4
 if r~=0 and CFrame and CFrame.Angles then
  seat.CFrame=F(pos)*CFrame.Angles(0,r*(math.pi*0.5),0)
 else
  seat.CFrame=F(pos)
 end
end
local function resolveSeatPos(baseOrPos,ox,oy,oz,rot)
 if type(baseOrPos)=="function" then
  local rdx,rdz=rotXZ(ox or 0,oz or 0,rot)
  local tmp=baseOrPos(rdx,oy or 0,rdz,0.1,0.1,0.1,dark)
  local pos=tmp and tmp.Position or V(0,0,0)
  if tmp and tmp.Destroy then tmp:Destroy() end
  return pos
 elseif type(baseOrPos)=="table" or typeof and typeof(baseOrPos)=="Instance" then
  if baseOrPos.Position then return baseOrPos.Position+V(ox or 0,oy or 0.29,oz or 0) end
 elseif typeof and typeof(baseOrPos)=="Vector3" then
  return baseOrPos
 elseif type(baseOrPos)=="vector" then
  return baseOrPos
 end
 return V(0,0,0)
end
local function canBoardCrew(pl,b)
 if not b or not b.owner then return true end
 if pl==b.owner then return true end
 local uid=pl and pl.UserId
 if not uid then return false end
 if b.builders and b.builders[uid]==true then return true end
 if b.invited and b.invited[uid]==true then return true end
 return false
end
local function bindPilotSeat(b,index,kind,seatPos,rot,signal,objText,actionText)
 local hasPilot=b.seat~=nil and b.seat.Parent~=nil
 local hasCoPilot=b.copilotSeat~=nil and b.copilotSeat.Parent~=nil
 if hasPilot and hasCoPilot then
  return module.fitCrewSeat(b,index,{0,0,0,kind or 2,rot or 0},seatPos,"Crew",signal,rot)
 end
 local isCoPilot=hasPilot
 local seat=Instance.new("Seat")
 seat.Name=isCoPilot and "CoPilotSeat" or "PilotSeat"
 seat.Size=V(2,.22,1.64)
 applySeatCF(seat,seatPos,rot)
 seat.Anchored=true seat.CanCollide=false seat.CanTouch=false seat.Transparency=1
 seat:SetAttribute("Module",index)
 seat:SetAttribute("ModuleKind",kind or 2)
 if isCoPilot then
  seat:SetAttribute("SeatRole","CoPilot")
  seat.Parent=b.build
  b.copilotSeat=seat
  b.crewSeats=b.crewSeats or {}
  b.crewSeats[index]=seat
  local q=Instance.new("ProximityPrompt",seat)
  b.copilotPrompt=q q.KeyboardKeyCode=Enum.KeyCode.F q.HoldDuration=.22 q.RequiresLineOfSight=false
  q.ObjectText="Co-Pilot Helm   /   Dual Flight Control"
  q.ActionText="Board Co-Pilot Helm"
  q.MaxActivationDistance=10
  q.Triggered:Connect(function(pl)
   if not b.assembled or seat.Occupant or (not q.Enabled and not b.planetParked) then return end
   if not canBoardCrew(pl,b) then
    if signal then signal:FireClient(pl,"Ask the ship owner for an invite to sit here!","Chime") end
    return
   end
   local char=pl.Character local root=char and char.PrimaryPart local h=char and char:FindFirstChild("Humanoid")
   if not h or h.Health<=0 or h.Sit or not root or root.Anchored or sqDist(root.Position,seat.Position)>121 then return end
   if b.seat and b.seat.Occupant==h then return end
   q.Enabled=false
   h.PlatformStand=false
   seat:Sit(h)
   task.delay(.25,function()
    if not seat.Parent or b.copilotSeat~=seat then return end
    if seat.Occupant~=h then
     q.Enabled=true
     if signal then signal:FireClient(pl,"Seat unavailable. Step closer and press F again.","Chime") end
     return
    end
    h:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
    h.AutoRotate=false
    b.copilot=char
    if b.owner then char:SetAttribute("CoPiloting",b.owner.UserId) char:SetAttribute("CrewShip",b.owner.UserId) end
    char:SetAttribute("CrewSeatModule",index)
    char:SetAttribute("CrewRole","CoPilot")
    char:SetAttribute("PlanetLanded",nil)
    char:SetAttribute("ZeroGEVA",nil)
   end)
  end)
  seat:GetPropertyChangedSignal("Occupant"):Connect(function()
   if not seat.Occupant and seat.Parent then
    q.Enabled=true
    if b.copilot and not b.copilot:GetAttribute("Flying") then module.exitCoPilot(b,b.copilot) end
   end
  end)
  return seat
 end
 seat.Parent=b.build b.seat=seat
 local q=Instance.new("ProximityPrompt",seat)
 b.prompt=q q.KeyboardKeyCode=Enum.KeyCode.F q.HoldDuration=.22 q.RequiresLineOfSight=false
 q.ObjectText=objText or "Cockpit   /   Flight ready"
 q.ActionText=actionText or "Board"
 q.MaxActivationDistance=10
 q.Triggered:Connect(function(pl)
  if not b.assembled or seat.Occupant or (not q.Enabled and not b.planetParked) then return end
  if pl~=b.owner then
   if signal then signal:FireClient(pl,"Only the ship owner can fly from the pilot seat!","Chime") end
   return
  end
  local char=pl.Character local root=char and char.PrimaryPart local h=char and char:FindFirstChild("Humanoid")
  if not h or h.Health<=0 or h.Sit or not root or root.Anchored or sqDist(root.Position,seat.Position)>121 then return end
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
 return seat
end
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
function module.exitCoPilot(b,char)
 if not char then return end
 char:SetAttribute("CoPiloting",nil)
 char:SetAttribute("CrewShip",nil)
 char:SetAttribute("CrewSeatModule",nil)
 char:SetAttribute("CrewRole",nil)
 local h=char:FindFirstChild("Humanoid")
 if h then
  local weld=b and b.copilotSeat and b.copilotSeat:FindFirstChild("SeatWeld")
  if weld and weld.Part1 and weld.Part1:IsDescendantOf(char) then weld:Destroy() end
  h.Sit=false h.AutoRotate=true
  h:SetStateEnabled(Enum.HumanoidStateType.Jumping,true)
 end
 if b then
  if b.copilotPrompt and b.copilotPrompt.Parent then b.copilotPrompt.Enabled=true end
  b.copilot=nil
 end
end
function module.exitCrew(seat,char)
 if not char then return end
 char:SetAttribute("CoPiloting",nil)
 char:SetAttribute("CrewShip",nil)
 char:SetAttribute("CrewSeatModule",nil)
 char:SetAttribute("CrewRole",nil)
 local h=char:FindFirstChild("Humanoid")
 if h then
  local weld=seat and seat:FindFirstChild("SeatWeld")
  if weld and weld.Part1 and weld.Part1:IsDescendantOf(char) then weld:Destroy() end
  h.Sit=false h.AutoRotate=true
  h:SetStateEnabled(Enum.HumanoidStateType.Jumping,true)
 end
end
function module.fitHelm(b,index,v,part,signal,kind,rot)
 kind=kind or (v and v[4]) or 2
 rot=rot~=nil and rot or (v and v[5]) or 0
 if not b.assembled then return end
 local ox,oy,oz=0,0,0
 if kind==59 then
  ox,oy,oz=0,-0.82,0.1
 elseif kind==60 then
  ox,oy,oz=0,-1.82,0.1
 else
  ox,oy,oz=0,-0.46,0.28
 end
 local seatPos=resolveSeatPos(part,ox,oy,oz,rot)
 local objText=kind==59 and "Captain's Bridge Chair   /   Flight ready"
  or kind==60 and "Armored Bridge Cockpit   /   Flight ready"
  or "Cockpit   /   Flight ready"
 local actionText=(kind==59 or kind==60) and "Board helm" or "Board"
 return bindPilotSeat(b,index,kind,seatPos,rot,signal,objText,actionText)
end
function module.fitCrewSeat(b,index,v,part,role,signal,rot)
 if not b.assembled then return end
 role=role or "Crew"
 local kind=v and v[4] or 12
 rot=rot~=nil and rot or (v and v[5]) or 0
 local seatPos
 if type(part)=="function" then
  local ox,oy,oz=0,-0.44,0.1
  if kind==12 then ox,oy,oz=-0.2,-0.5,0.2
  elseif kind==63 then ox,oy,oz=0,-0.32,0.24
  end
  seatPos=resolveSeatPos(part,ox,oy,oz,rot)
 else
  seatPos=resolveSeatPos(part,0,0.28,0,0)
 end
 local seat=Instance.new("Seat")
 seat.Name="CrewSeat"
 seat.Size=(kind==63) and V(4.4,.24,1.45) or V(1.85,.24,1.55)
 applySeatCF(seat,seatPos,rot)
 seat.Anchored=true seat.CanCollide=false seat.CanTouch=false seat.Transparency=1
 seat:SetAttribute("Module",index)
 seat:SetAttribute("ModuleKind",kind)
 seat:SetAttribute("SeatRole",role)
 seat.Parent=b.build
 b.crewSeats=b.crewSeats or {}
 b.crewSeats[index]=seat
 local q=Instance.new("ProximityPrompt",seat)
 q.KeyboardKeyCode=Enum.KeyCode.F q.HoldDuration=.22 q.RequiresLineOfSight=false
 if role=="Gunner" then
  q.ObjectText="Gunner station" q.ActionText="Board gunner seat"
 elseif role=="Engineer" then
  q.ObjectText="Engineer station" q.ActionText="Board engineer seat"
 else
  q.ObjectText=kind==63 and "Passenger bench" or "Crew station"
  q.ActionText="Board crew seat"
 end
 q.MaxActivationDistance=10
 local occupant
 q.Triggered:Connect(function(pl)
  if not b.assembled or seat.Occupant or (not q.Enabled and not b.planetParked) then return end
  if not canBoardCrew(pl,b) then
   if signal then signal:FireClient(pl,"Ask the ship owner for an invite to sit here!","Chime") end
   return
  end
  local char=pl.Character local root=char and char.PrimaryPart local h=char and char:FindFirstChild("Humanoid")
  if not h or h.Health<=0 or h.Sit or not root or root.Anchored then return end
  if sqDist(root.Position,seat.Position)>121 then return end
  q.Enabled=false
  h.PlatformStand=false
  seat:Sit(h)
  task.delay(.25,function()
   if not seat.Parent or not b.crewSeats or b.crewSeats[index]~=seat then return end
   if seat.Occupant~=h then
    q.Enabled=true
    if signal then signal:FireClient(pl,"Seat unavailable. Step closer and press F again.","Chime") end
    return
   end
   h:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
   h.AutoRotate=false
   occupant=char
   if b.owner then char:SetAttribute("CrewShip",b.owner.UserId) end
   char:SetAttribute("CrewSeatModule",index)
   char:SetAttribute("CrewRole",role)
   char:SetAttribute("PlanetLanded",nil)
   char:SetAttribute("ZeroGEVA",nil)
  end)
 end)
 seat:GetPropertyChangedSignal("Occupant"):Connect(function()
  if not seat.Occupant and seat.Parent then
   q.Enabled=true
   if occupant then
    local c=occupant occupant=nil
    if not c:GetAttribute("Flying") then module.exitCrew(seat,c) end
   end
  end
 end)
 return seat
end
function module.fit(b,index,v,part,signal,kind,rot)
 local k=kind or (v and v[4]) or 2
 rot=rot~=nil and rot or (v and v[5]) or 0
 if k==59 or k==60 then
  return module.fitHelm(b,index,v,part,signal,k,rot)
 end
 local function piece(x,y,z,w,h,d,c,m)
  local rx,rz=rotXZ(x,z,rot)
  local rw,rd=w,d
  if (rot%2)==1 then rw,rd=d,w end
  local a=part(rx,y,rz,rw,h,rd,c,m)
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
 return bindPilotSeat(b,index,2,base.Position+V(0,.29,0),rot,signal,"Cockpit   /   Flight ready","Board")
end
return module
