local V=Vector3.new
local navy,slate,bone,amber,ice="10202d","354b59","c3cabe","ffbd6f","85efe5"
local front=Enum.NormalId.Front
return function(yard,p,lit,sign,signal)
 local doors={}
 local function interact(a,title,action,callback)
  local q=a:FindFirstChildOfClass("ProximityPrompt") or Instance.new("ProximityPrompt",a)
  q.ObjectText=title q.ActionText=action q.KeyboardKeyCode=Enum.KeyCode.F
  q.MaxActivationDistance=8 q.HoldDuration=.16 q.RequiresLineOfSight=false
  q.Triggered:Connect(function(pl)
   local root=pl.Character and pl.Character.PrimaryPart
   if root and (root.Position-a.Position).Magnitude<10 then callback(pl) end
  end)
 end
 local opened={}
 game.Players.PlayerRemoving:Connect(function(pl)opened[pl]=nil end)
 local placed=yard:GetAttribute("BuiltConcourse")
 for i=1,12 do
  local x=(i-6.5)*56
  local body,box
  if placed then
   body=yard:FindFirstChild("Guide "..i,true)
   box=yard:FindFirstChild("Salvage "..i,true)
   if i<12 then
    local doorway={x=x+28,ratio=0,panels={}}
    for j=1,4 do
     local a=yard:FindFirstChild("Passage "..i.."/"..j,true)
     if a then
      local isPlate=(j==1 or j==3)
      a.CanCollide=isPlate
      table.insert(doorway.panels,{a,a.Position.Z,a:GetAttribute("Slide") or 1,isPlate})
     end
    end
    table.insert(doors,doorway)
   end
  else
  lit(x,-67.92,-482,56,.05,.11,ice)
  lit(x,-67.92,-488,56,.05,.11,ice)
  if i<12 then
   local doorway={x=x+28,ratio=0,panels={}}
   table.insert(doors,doorway)
   for _,s in {-1,1} do
    local h=x+28
    local z=-485+s*2.5
    local plate=p(h,-62,z,.55,12,5,slate,true)
    local line=lit(h,-62,z-s*2.34,.62,9,.13,ice)
    table.insert(doorway.panels,{plate,z,s,true})
    table.insert(doorway.panels,{line,z-s*2.34,s,false})
    lit(h+s*2.1,-56,-485,.28,.18,10,amber)
   end
   for j,row in doorway.panels do
    row[1].Name="Passage "..i.."/"..j row[1]:SetAttribute("Slide",row[3])
   end
  else p(x+27,-62,-485,2,12,10,navy,true) end
  if i==1 then p(x-27,-62,-485,2,12,10,navy,true) end
  -- Articulated hovering PIP tutorial droid (stationary anchor + animated PipRig_i).
  local a=x-12
  local z=-493
  local rig=Instance.new("Model",yard)
  rig.Name="PipRig_"..i
  body=p(a,-64.7,z,2.1,2.4,1.6,bone,true,nil,rig)
  body.Transparency=1
  body.Name="Guide "..i
  local function weldDeco(name,parentPart,dx,dy,dz,w,h,d,col,mat,shape,trans)
   local dp=Instance.new("Part")
   dp.Name=name
   dp.Anchored=false dp.Massless=true dp.CanCollide=false dp.CanTouch=false dp.CanQuery=false
   dp.CastShadow=mat~=Enum.Material.Neon
   dp.Size=V(w,h,d) dp.Color=Color3.fromHex(col)
   dp.Material=mat or Enum.Material.Metal
   if shape then dp.Shape=shape end
   if trans then dp.Transparency=trans end
   dp.CFrame=parentPart.CFrame*CFrame.new(dx,dy,dz)
   dp.Parent=rig
   local wc=Instance.new("WeldConstraint")
   wc.Part0=parentPart wc.Part1=dp wc.Parent=dp
   return dp
  end
  local torso=p(a,-64.7,z,2.1,2.35,1.58,bone,false,Enum.Material.SmoothPlastic,rig)
  torso.Name="PipBody" torso.CanQuery=false
  weldDeco("PipBodyBase",torso,0,-1.22,0,1.5,.42,1.25,slate,Enum.Material.Metal)
  weldDeco("PipBodyChest",torso,0,-.02,.81,1.3,.92,.14,navy,Enum.Material.Metal)
  weldDeco("PipBodyGlow",torso,0,.02,.89,.86,.16,.06,ice,Enum.Material.Neon)
  weldDeco("PipBodyCollar",torso,0,1.08,0,1.15,.22,1.05,slate,Enum.Material.Metal)
  weldDeco("PipBodyPack",torso,0,.1,-.86,1.26,1.25,.38,slate,Enum.Material.Metal)
  local ring=lit(a,-66.22,z,.14,2.15,2.15,ice)
  ring.Name="PipRing" ring.Shape=Enum.PartType.Cylinder
  ring.CFrame=CFrame.new(a,1533.78,z)*CFrame.Angles(0,0,math.pi/2)
  ring.Transparency=.24 ring.Parent=rig
  local head=p(a,-63.16,z,2.46,1.36,1.82,navy,false,Enum.Material.SmoothPlastic,rig)
  head.Name="PipHead" head.CanQuery=false
  weldDeco("PipHeadVisor",head,0,-.02,.94,1.88,.24,.1,ice,Enum.Material.Neon)
  weldDeco("PipHeadCap",head,0,.76,0,2.32,.22,1.64,bone,Enum.Material.SmoothPlastic)
  weldDeco("PipHeadEyeL",head,-.52,.08,.93,.22,.14,.08,"ffffff",Enum.Material.Neon)
  weldDeco("PipHeadEyeR",head,.52,.08,.93,.22,.14,.08,"ffffff",Enum.Material.Neon)
  local ant1=p(a-.68,-61.95,z-.08,.11,.92,.11,amber,false,Enum.Material.Metal,rig)
  ant1.Name="PipAnt1" ant1.CanQuery=false
  weldDeco("PipAnt1Tip",ant1,0,.49,0,.22,.22,.22,ice,Enum.Material.Neon,Enum.PartType.Ball)
  local ant2=p(a+.68,-62.06,z-.08,.11,.74,.11,bone,false,Enum.Material.Metal,rig)
  ant2.Name="PipAnt2" ant2.CanQuery=false
  weldDeco("PipAnt2Tip",ant2,0,.4,0,.2,.2,.2,amber,Enum.Material.Neon,Enum.PartType.Ball)
  local armL=p(a+1.38,-64.62,z,.54,1.68,.8,slate,false,Enum.Material.Metal,rig)
  armL.Name="PipArmL" armL.CanQuery=false
  weldDeco("PipArmLCuff",armL,0,-.62,.43,.4,.15,.1,amber,Enum.Material.Neon)
  weldDeco("PipArmLShoulder",armL,0,.64,0,.62,.48,.86,bone,Enum.Material.SmoothPlastic)
  local armR=p(a-1.38,-64.62,z,.54,1.68,.8,slate,false,Enum.Material.Metal,rig)
  armR.Name="PipArmR" armR.CanQuery=false
  weldDeco("PipArmRCuff",armR,0,-.62,.43,.4,.15,.1,amber,Enum.Material.Neon)
  weldDeco("PipArmRShoulder",armR,0,.64,0,.62,.48,.86,bone,Enum.Material.SmoothPlastic)
  local holo=lit(a,-61.72,z+1.22,1.65,.92,.08,ice)
  holo.Name="PipHolo" holo.Transparency=.86 holo.Parent=rig
  rig.PrimaryPart=body
  sign(a,-60.4,z,7,1.42,"PIP    /    FLIGHT CREW")
  box=p(x-17,-66.5,-504,4,3,3,slate,true)
  for _,s in {-1,1} do p(x-17+s*1.46,-66.47,-504,.29,3.2,3.17,amber) end
  lit(x-17,-66.3,-502.45,2.4,.24,.14,ice)
  sign(x-17,-65.5,-502.39,2.61,.64,"SALVAGE")
  box.Name="Salvage "..i
  end
  local instructions={
   "Press B on deck to build! 1-9 picks a slot, E opens all blocks, Right-Click deletes, and R rotates! Hold Shift to Sprint & Ctrl/C to Crouch.",
   "Visit the Mining Shop for personal gear (Pickaxes & Suits, Tiers I–IV) and the Parts Shop for ship parts (Tiers I–IV)!",
   "Mine Tier I–IV planets: NOVA-9 & JAVA-7 (Tier I, JAVA-7 fresh air), CRYO-4 (Tier II), PYRO-X (Tier III), and AETHER-9 (Tier IV, fresh air)!",
   "Rumor says smugglers built the OBSIDIAN RIFT Black Market hidden in deep space — talk to Riven in the Aster Hotel Courtyard to unlock its [M] Star Map coordinates (+65% SC)!",
   "Connect 1x1 Pipes from your Cockpit or Cargo Pod to your Roaster, Grinder, and Drills — upgrade them up to Tier V!",
   "Use Slots 1-4 at your bay terminal to save 4 ships. Click UNLOCK TO EDIT anytime!",
   "Press C in Build Mode to wire buttons, seats, and sensors to Doors, Ramps, and Lights!",
   "Visit Aetheria Orbital Yard for big 15x11x21 bays and Titan Bay 17 (25x15x35 +25% sales)!",
  }
  local emotes={"Wave","Point","Explain"}
  local step=setmetatable({},{__mode="k"})
  if body then
   body:SetAttribute("Emote","Idle")
   body:SetAttribute("ChatLine","")
   body:SetAttribute("ChatUntil",0)
   interact(body,"PIP    /    Flight crew","Ask for next tip",function(pl)
    local n=(step[pl] or 0)%#instructions+1 step[pl]=n
    body:SetAttribute("Emote",emotes[(n-1)%3+1])
    body:SetAttribute("ChatLine",instructions[n])
    body:SetAttribute("ChatUntil",workspace:GetServerTimeNow()+6.5)
    signal:FireClient(pl,"PIP   "..n.."/"..#instructions.."    "..instructions[n],"Chime")
   end)
  end
  if box then
   interact(box,"Supply cache","Open",function(pl)
    if opened[pl] then signal:FireClient(pl,"One supply cache per pilot per session.","Chime") return end
    opened[pl]=true
    local amount=math.random(15,35)
    pl:SetAttribute("Credits",(pl:GetAttribute("Credits") or 0)+amount)
    signal:FireClient(pl,"Found supplies! +"..amount.." Space Credits","Chime")
   end)
  end
 end
 if not placed then
 -- Lined vertical shaft behind the transfer cabin.
 p(46,-26,-439,19,64,1,slate,true,Enum.Material.Concrete)
 for _,s in {-1,1} do
  p(46+s*9.3,-26,-450,1,62,20,slate,true,Enum.Material.Concrete)
  lit(46+s*7,-26,-459.7,.22,60,.18,ice)
 end
 yard:SetAttribute("BuiltConcourse",true)
 end
 game:GetService("RunService").Heartbeat:Connect(function(dt)
  local guests=game.Players:GetPlayers()
  for _,door in doors do
   local open=false
   for _,pl in guests do
    local root=pl.Character and pl.Character.PrimaryPart
    if root and (root.Position-V(door.x,1536,-485)).Magnitude<12 then open=true break end
   end
   local nextRatio=math.clamp(door.ratio+(open and 1 or -1)*dt*2,0,1)
   if nextRatio~=door.ratio then
    door.ratio=nextRatio
    for _,v in door.panels do
     v[1].Position=V(door.x,1538,v[2]+5.1*v[3]*nextRatio)
     if v[4] then v[1].CanCollide=(nextRatio<0.35) end
    end
   end
  end
 end)
end
