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
     table.insert(doorway.panels,{a,a.Position.Z,a:GetAttribute("Slide")})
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
    table.insert(doorway.panels,{plate,z,s})
    table.insert(doorway.panels,{line,z-s*2.34,s})
    lit(h+s*2.1,-56,-485,.28,.18,10,amber)
   end
   for j,row in doorway.panels do
    row[1].Name="Passage "..i.."/"..j row[1]:SetAttribute("Slide",row[3])
   end
  else p(x+27,-62,-485,2,12,10,navy,true) end
  if i==1 then p(x-27,-62,-485,2,12,10,navy,true) end
  -- Hovering maintenance guide.
  local a=x-12
  local z=-493
  body=p(a,-64.7,z,2.1,2.4,1.6,bone,true)
  p(a,-65.94,z,1.5,.4,1.25,slate)
  lit(a,-66.2,z,1.05,.13,1,ice)
  p(a,-63.28,z,2.55,1.42,1.89,navy)
  lit(a,-63.3,z+.96,1.85,.21,.08,ice)
  p(a,-62.48,z,2.4,.24,1.67,bone)
  for _,s in {-1,1} do
   p(a+s*1.35,-64.8,z,.55,1.67,.81,slate)
   lit(a+s*1.36,-65.4,z+.44,.43,.14,.08,amber)
  end
  sign(a,-61,z,7,1.42,"PIP    /    FLIGHT CREW")
  box=p(x-17,-66.5,-504,4,3,3,slate,true)
  for _,s in {-1,1} do p(x-17+s*1.46,-66.47,-504,.29,3.2,3.17,amber) end
  lit(x-17,-66.3,-502.45,2.4,.24,.14,ice)
  sign(x-17,-65.5,-502.39,2.61,.64,"SALVAGE")
  body.Name="Guide "..i box.Name="Salvage "..i
  end
  local instructions={"Walk to the deck. Press B, select a module and click the grid.","Fit one cockpit, gyro and reactor. Click a face to attach another part.","Exit build mode. Select Assemble at the shipyard, then press F at the cockpit.","O releases the ship. Rise with E, open the gate with L, then thrust with Z.","L operates the gate within 300 SU. Fly fully inside and press O to land.","A manual landing earns 25 SC. Buy hull plates at your terminal."}
  local step=setmetatable({},{__mode="k"})
  interact(body,"PIP    /    Flight crew","Ask for next tip",function(pl)
   local n=(step[pl] or 0)%#instructions+1 step[pl]=n
   signal:FireClient(pl,"PIP   "..n.."/"..#instructions.."    "..instructions[n],"Chime")
  end)
  interact(box,"Supply cache","Open",function(pl)
   if opened[pl] then signal:FireClient(pl,"One supply cache per pilot per session.","Chime") return end
   opened[pl]=true
   local amount=math.random(15,35)
   pl:SetAttribute("Credits",(pl:GetAttribute("Credits") or 0)+amount)
   signal:FireClient(pl,"Salvage recovered    /    +"..amount.." SC","Chime")
  end)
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
    for _,v in door.panels do v[1].Position=V(door.x,1538,v[2]+5.1*v[3]*nextRatio) end
   end
  end
 end)
end
