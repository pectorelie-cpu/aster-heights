local pl=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local context=game:GetService("ContextActionService")
local prompts=game:GetService("ProximityPromptService")
local light=game.Lighting
local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local gui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
gui.ResetOnSpawn=false gui.Name="Aster" gui.IgnoreGuiInset=true gui.DisplayOrder=10
local halves={}
for i=0,1 do
 local p=Instance.new("Frame",gui) p.BackgroundColor3=C("020509")
 p.BorderSizePixel=0 p.ZIndex=20 p.AnchorPoint=Vector2.new(0,i)
 p.Position=UDim2.fromScale(0,i) p.Size=UDim2.fromScale(1,.51)
 table.insert(halves,p)
end
local function ui(parent,text,x,y,w,h,button)
 local p=Instance.new(button and "TextButton" or "TextLabel")
 p.BackgroundColor3=C(button and "233942" or "101d27") p.BorderSizePixel=0
 p.Font=Enum.Font.GothamMedium p.TextSize=15 p.TextColor3=C("f4ede0") p.Text=text
 p.Size=UDim2.fromOffset(w,h) p.Position=UDim2.fromOffset(x,y)
 if button then p.Activated:Connect(button) end
 p.Parent=parent return p
end
local caption=ui(gui,"",0,0,610,46)
caption.AnchorPoint=Vector2.new(.5,1) caption.TextWrapped=true caption.BackgroundTransparency=.1
caption.BackgroundColor3=C("0b151f") caption.Font=Enum.Font.GothamBold
Instance.new("UICorner",caption).CornerRadius=UDim.new(0,10)
local capStroke=Instance.new("UIStroke",caption) capStroke.Color=C("ffb971") capStroke.Thickness=1.5 capStroke.Transparency=.3
caption.Position=UDim2.fromScale(.5,.925) caption.Visible=false
task.delay(12,function()
 if pl.Character and (gui:GetAttribute("Started") or pl.PlayerGui:FindFirstChild("Immigration")) then return end
 for _,p in halves do p.Size=UDim2.fromScale(1,0) end
 caption.Text="Waiting for hotel check-in… If this persists, check the server Output."
 caption.Visible=true
end)
local serial=0
local function say(txt)
 serial+=1 local ticket=serial
 caption.Text=txt caption.Visible=true
 task.delay(4.5,function()if serial==ticket then caption.Visible=false end end)
end
local signal=game.ReplicatedStorage:WaitForChild("AsterSignal")
local waking,scope,token=true,nil,0
local wrist=require(script.Parent:WaitForChild("Wrist"))
local sky=light:FindFirstChildOfClass("Sky") or Instance.new("Sky",light)
sky.MoonAngularSize=0 sky.SunAngularSize=0 sky.StarCount=4500 sky.CelestialBodiesShown=true
light.ClockTime=0 light.Brightness=1.65 light.Ambient=C("414557") light.OutdoorAmbient=C("65718b")
light.EnvironmentSpecularScale=.6 light.EnvironmentDiffuseScale=.33 light.GlobalShadows=true
local glow=Instance.new("BloomEffect",light) glow.Intensity=.18 glow.Size=19 glow.Threshold=1.42
local grade=Instance.new("ColorCorrectionEffect",light) grade.Contrast=.085 grade.Saturation=-.12
local awake=require(script.Parent:WaitForChild("Awakening")).wake
local body=require(script.Parent:WaitForChild("Body"))
local life=require(script.Parent:WaitForChild("HotelLife"))
local findShip
task.spawn(function()findShip=require(script.Parent:WaitForChild("Traffic"))end)
local function leaveScope()
 if scope then
  scope=nil workspace.CurrentCamera.CameraType=Enum.CameraType.Custom workspace.CurrentCamera.FieldOfView=73
  context:UnbindAction("AsterScope") prompts.Enabled=true caption.Visible=false
 end
end
local function freeze(key)
 context:BindActionAtPriority(key,function()return Enum.ContextActionResult.Sink end,false,4000,unpack(Enum.PlayerActions:GetEnumItems()))
end
local tablet=require(script.Parent:WaitForChild("Tablet"))(signal,life,freeze,function()
 return not waking and not scope and not wrist.active()
end)
signal.OnClientEvent:Connect(function(txt,key,data)
 if waking then return end
 if key=="Transfer" or key=="Flight" or key=="DockStatus" then return end
 if key=="Bays" then tablet.open(key,data)
 elseif key=="Floors" or key=="Room" then
  if not scope then
   caption.Visible=false
   tablet.open(key,data)
  end
 elseif key=="Scope" and findShip then
  local vessel,kind=findShip()
  scope=vessel freeze("AsterScope") prompts.Enabled=false
  say(kind.."   /   Press E or Space to exit")
 else
  if key=="Door" then tablet.close(true) end
  say(txt) life.sound(key,data) if key=="Cup" then life.cup() end
 end
end)
local account=game.ReplicatedStorage:WaitForChild("RegisterCitizen")
local catalog=require(game.ReplicatedStorage:WaitForChild("Origins"))
-- Developer / Owner admin tools state (strictly gated by server-verified Developer attribute)
local noclip,flySpeed,coordsOn,devTab=false,80,false,2
local savedCollide={}
local coordsHud=ui(gui,"",16,16,320,58)
coordsHud.BackgroundColor3=C("0b151f") coordsHud.BackgroundTransparency=.15
coordsHud.Font=Enum.Font.GothamBold coordsHud.TextSize=13 coordsHud.TextColor3=C("84f5ed")
coordsHud.TextWrapped=true coordsHud.Visible=false
Instance.new("UICorner",coordsHud).CornerRadius=UDim.new(0,8)
local chStroke=Instance.new("UIStroke",coordsHud) chStroke.Color=C("84f5ed") chStroke.Thickness=1.5 chStroke.Transparency=.3
local function setNoclip(on)
 if on and not pl:GetAttribute("Developer") then return end
 local char=pl.Character local root=char and char.PrimaryPart
 if on and (not root or char:GetAttribute("Flying")) then return end
 noclip=on
 if not char or not root then return end
 if on then
  savedCollide={}
  for _,p in char:GetDescendants() do
   if p:IsA("BasePart") then savedCollide[p]=p.CanCollide p.CanCollide=false end
  end
  root.Anchored=true
  say("DEV NOCLIP   •   ON  (WASD + Space/E up, Ctrl/Q down, Shift boost, N toggle)")
 else
  root.Anchored=false root.AssemblyLinearVelocity=V() root.AssemblyAngularVelocity=V()
  for p,v in pairs(savedCollide) do if p and p.Parent then p.CanCollide=v end end
  savedCollide={}
  say("DEV NOCLIP   •   OFF")
 end
end
local function devTeleport(pos,air)
 if not pl:GetAttribute("Developer") then return end
 local char=pl.Character local root=char and char.PrimaryPart
 if not root or char:GetAttribute("Flying") then return end
 if air and not noclip then setNoclip(true) end
 root.CFrame=F(pos)
 root.AssemblyLinearVelocity=V()
end
run.RenderStepped:Connect(function(dt)
 local char=pl.Character local root=char and char.PrimaryPart
 if coordsOn and pl:GetAttribute("Developer") and root then
  local p=root.Position
  local where=wrist.location(p)
  coordsHud.Text=string.format("%s   |   %s\nX %.1f   Y %.1f   Z %.1f",where,noclip and ("NOCLIP "..flySpeed) or "WALK",p.X,p.Y,p.Z)
  coordsHud.Visible=true
 elseif coordsHud.Visible then
  coordsHud.Visible=false
 end
 if not noclip then return end
 if not pl:GetAttribute("Developer") or not root or not char.Parent or char:GetAttribute("Flying") then setNoclip(false) return end
 if menu or tablet.active() or wrist.active() then return end
 local cam=workspace.CurrentCamera
 local move=V()
 if input:IsKeyDown(Enum.KeyCode.W) then move+=cam.CFrame.LookVector end
 if input:IsKeyDown(Enum.KeyCode.S) then move-=cam.CFrame.LookVector end
 if input:IsKeyDown(Enum.KeyCode.D) then move+=cam.CFrame.RightVector end
 if input:IsKeyDown(Enum.KeyCode.A) then move-=cam.CFrame.RightVector end
 if input:IsKeyDown(Enum.KeyCode.Space) or input:IsKeyDown(Enum.KeyCode.E) then move+=V(0,1,0) end
 if input:IsKeyDown(Enum.KeyCode.LeftControl) or input:IsKeyDown(Enum.KeyCode.Q) then move-=V(0,1,0) end
 if move.Magnitude>.001 then
  local mult=input:IsKeyDown(Enum.KeyCode.LeftShift) and 2 or 1
  local pos=root.Position+move.Unit*flySpeed*mult*dt
  local look=cam.CFrame.LookVector*V(1,0,1)
  root.CFrame=look.Magnitude>.01 and F(pos,pos+look) or F(pos)
 end
end)
local menu
local function closeMenu()
 if not menu then return end
 menu:Destroy() menu=nil
 context:UnbindAction("ProfilePanel")
 prompts.Enabled=not waking
 pl.CameraMode=Enum.CameraMode.LockFirstPerson input.MouseIconEnabled=false
end
local function profileMenu(dev)
 if menu then closeMenu() return end
 if dev and not pl:GetAttribute("Developer") then return end
 menu=Instance.new("Frame",gui) menu.Name="Outfitter" menu.Size=UDim2.fromOffset(640,560)
 menu.AnchorPoint=Vector2.new(.5,.5) menu.Position=UDim2.fromScale(.5,.5)
 menu.BackgroundColor3=C("0b151f") menu.BorderSizePixel=0
 Instance.new("UICorner",menu).CornerRadius=UDim.new(0,12)
 local mStroke=Instance.new("UIStroke",menu) mStroke.Color=C(dev and "ffb971" or "84f5ed") mStroke.Thickness=2 mStroke.Transparency=.25
 local scale=Instance.new("UIScale",menu)
 local size=workspace.CurrentCamera.ViewportSize scale.Scale=math.min(1.18,size.X/680,size.Y/610)
 local head=ui(menu,dev and "ASTER   /   DEVELOPER CONSOLE" or "ASTER   /   SUIT LOCKER",24,18,520,42)
 head.TextColor3=C(dev and "ffb971" or "84f5ed") head.Font=Enum.Font.GothamBlack
 local exit=ui(menu,"X",560,18,56,42,closeMenu) exit.Modal=true
 Instance.new("UICorner",exit).CornerRadius=UDim.new(0,8)
 local status=ui(menu,"",24,496,592,46)
 Instance.new("UICorner",status).CornerRadius=UDim.new(0,8)
 local function refresh()
  status.Text=string.format("%s   •   %d SC   •   Bank %d SC   •   Noclip: %s",pl:GetAttribute("RegistryOnline") and "ONLINE" or "SESSION",pl:GetAttribute("Credits") or 0,pl:GetAttribute("Bank") or 0,noclip and "ON" or "OFF")
 end
 refresh()
 local hook=account.OnClientEvent:Connect(function(msg)status.Text=msg end)
 menu.Destroying:Connect(function()hook:Disconnect()end)
 if dev then
  local body=Instance.new("Frame",menu) body.Size=UDim2.fromOffset(592,366) body.Position=UDim2.fromOffset(24,120)
  body.BackgroundTransparency=1
  local tabHooks={}
  local function clearHooks() for _,h in tabHooks do h:Disconnect() end table.clear(tabHooks) end
  menu.Destroying:Connect(clearHooks)
  local tabBtns={}
  local function renderTab(idx)
   devTab=idx clearHooks()
   for _,c in body:GetChildren() do c:Destroy() end
   for i,b in tabBtns do
    b.BackgroundColor3=C(i==idx and "ffb971" or "162635")
    b.TextColor3=C(i==idx and "0b151f" or "f4ede0")
   end
   if idx==1 then
    for i,n in {100,1000,10000} do
     local b=ui(body,"+ "..n.." SC",0+(i-1)*200,0,192,48,function()account:FireServer("Credit",n)end)
     Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    end
    local items={}
    for i,v in catalog.products do table.insert(items,{idx=i,item=v}) end
    for i,v in catalog.devParts do table.insert(items,{idx=#catalog.products+i,item=v}) end
    for slot,entry in ipairs(items) do
     local item=entry.item
     local col=(slot-1)%3 local row=math.floor((slot-1)/3)
     local b=ui(body,"",col*200,58+row*58,192,50,function()account:FireServer("Grant",entry.idx)end)
     b.TextSize=13 Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
     local attr=item[5] and ("Stock"..item[5]) or item[3]
     local function stock() b.Text="+ "..item[1].."\n"..(pl:GetAttribute(attr) or 0).." owned" end
     stock() table.insert(tabHooks,pl:GetAttributeChangedSignal(attr):Connect(stock))
    end
    local reset=ui(body,"RESET MY DATA   /   double confirmation",0,308,592,48,function()account:FireServer("Reset")end)
    reset.BackgroundColor3=C("743b40") Instance.new("UICorner",reset).CornerRadius=UDim.new(0,8)
   elseif idx==2 then
    local ncBtn=ui(body,"",0,0,592,54,function() setNoclip(not noclip) refresh() renderTab(2) end)
    ncBtn.Text=noclip and "NOCLIP FLY  :  ON   (Click or press N to disable)" or "NOCLIP FLY  :  OFF   (Click or press N to fly)"
    ncBtn.BackgroundColor3=C(noclip and "2b7a52" or "1b3344") ncBtn.Font=Enum.Font.GothamBlack
    Instance.new("UICorner",ncBtn).CornerRadius=UDim.new(0,8)
    ui(body,"FLIGHT SPEED",0,64,140,42)
    for i,sp in {{"SLOW",35},{"NORMAL",80},{"FAST",160},{"TURBO",320}} do
     local b=ui(body,sp[1].." ("..sp[2]..")",148+(i-1)*112,64,106,42,function() flySpeed=sp[2] renderTab(2) end)
     b.BackgroundColor3=C(flySpeed==sp[2] and "ffb971" or "162635") b.TextColor3=C(flySpeed==sp[2] and "0b151f" or "f4ede0")
     b.TextSize=12 Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    end
    ui(body,"WALK SPEED",0,118,140,42)
    for i,ws in {{"NORMAL 16",16},{"FAST 36",36},{"SPRINT 75",75}} do
     local b=ui(body,ws[1],148+(i-1)*150,118,142,42,function()
      local h=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid") if h then h.WalkSpeed=ws[2] say("WalkSpeed = "..ws[2]) end
     end)
     b.TextSize=13 Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    end
    ui(body,"JUMP POWER",0,172,140,42)
    for i,jp in {{"NORMAL 50",50},{"HIGH 110",110},{"MOON 180",180}} do
     local b=ui(body,jp[1],148+(i-1)*150,172,142,42,function()
      local h=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid") if h then h.UseJumpPower=true h.JumpPower=jp[2] say("JumpPower = "..jp[2]) end
     end)
     b.TextSize=13 Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    end
    ui(body,"TIME OF DAY",0,226,140,42)
    for i,tm in {{"NIGHT 0h",0},{"DAWN 6h",6},{"DAY 12h",12},{"DUSK 18h",18}} do
     local b=ui(body,tm[1],148+(i-1)*112,226,106,42,function() light.ClockTime=tm[2] say("Local ClockTime = "..tm[2].."h") end)
     b.TextSize=12 Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    end
    local hudBtn=ui(body,coordsOn and "COORDS HUD  :  ON" or "COORDS HUD  :  OFF",0,284,290,50,function() coordsOn=not coordsOn renderTab(2) end)
    hudBtn.BackgroundColor3=C(coordsOn and "2b7a52" or "1b3344") Instance.new("UICorner",hudBtn).CornerRadius=UDim.new(0,8)
    local clearBtn=ui(body,"CLEAR FOG / MAX VISIBILITY",302,284,290,50,function() light.FogEnd=100000 say("Local fog cleared") end)
    Instance.new("UICorner",clearBtn).CornerRadius=UDim.new(0,8)
   else
    local spots={
     {"SAKURA PLAZA",V(0,1604,-55),false},{"HOTEL LOBBY",V(0,1616,30),false},
     {"ROOFTOP NIGHT MARKET",V(0,1784,70),false},{"BAY REGISTRY (HANGAR)",V(46,1604,-393),false},
     {"DRY DOCKS (BAY 07)",V(0,1536,-505),false},{"ORBIT BANK",V(-396,1705,-256),false},
     {"VECTOR PARTS",V(-396,1705,136),false},{"OBSERVATORY DECK",V(-63,1604,-103),false},
     {"CHESS PLAZA",V(66,1604,-104),false},{"NORTH SKYLINE (AIR)",V(-18,1735,220),true},
    }
    for i,sp in ipairs(spots) do
     local col=(i-1)%2 local row=math.floor((i-1)/2)
     local b=ui(body,sp[1],col*302,row*64,290,54,function() closeMenu() devTeleport(sp[2],sp[3]) say("Teleported  •  "..sp[1]) end)
     b.TextSize=14 Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    end
   end
  end
  for i,label in {"MOVEMENT & NOCLIP","TELEPORT","ECONOMY & PARTS"} do
   local mapIdx=i==1 and 2 or i==2 and 3 or 1
   local b=ui(menu,label,24+(i-1)*200,70,192,40,function() renderTab(mapIdx) end)
   b.Font=Enum.Font.GothamBold b.TextSize=13 Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
   tabBtns[mapIdx]=b
  end
  renderTab(devTab)
 else
  local suit=pl:GetAttribute("Suit") or 1
  local glove=1
  for i,g in catalog.colors do if g[2]==pl:GetAttribute("GloveColor") then glove=i end end
  local function show() status.Text=catalog.suits[suit][1].."    /    "..catalog.colors[glove][1] end
  for i,v in catalog.suits do
   local b=ui(menu,v[1],24+(i-1)%2*300,95+math.floor((i-1)/2)*86,292,72,function()suit=i show()end)
   b.BackgroundColor3=C(v[2]) b.TextColor3=C(i<=2 and "0d1924" or "ffffff")
   Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
  end
  for i,v in catalog.colors do
   local b=ui(menu,v[1],24+(i-1)*100,282,92,59,function()glove=i show()end)
   b.BackgroundColor3=C(v[2]) b.TextColor3=C((i==2 or i==3) and "0d1924" or "ffffff")
   Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
  end
  local applyBtn=ui(menu,"Apply suit and gloves",24,376,592,60,function()account:FireServer("Style",glove,suit)end)
  Instance.new("UICorner",applyBtn).CornerRadius=UDim.new(0,8)
  show()
 end
 prompts.Enabled=false freeze("ProfilePanel")
 pl.CameraMode=Enum.CameraMode.Classic input.MouseBehavior=Enum.MouseBehavior.Default input.MouseIconEnabled=true
end
pl.CharacterRemoving:Connect(function() setNoclip(false) closeMenu() end)
pl:GetAttributeChangedSignal("SaveFailed"):Connect(function()if pl:GetAttribute("SaveFailed") then say("Profile save delayed. Check your connection.") end end)
local target
local hint=ui(gui,"",0,0,286,38)
hint.Position=UDim2.fromScale(.5,.615) hint.AnchorPoint=Vector2.new(.5,.5)
hint.BackgroundColor3=C("0b151f") hint.Font=Enum.Font.GothamBold hint.TextSize=14
hint.TextColor3=C("84f5ed") hint.BackgroundTransparency=.12 hint.Visible=false
Instance.new("UICorner",hint).CornerRadius=UDim.new(0,8)
local hintStroke=Instance.new("UIStroke",hint) hintStroke.Color=C("84f5ed") hintStroke.Thickness=2 hintStroke.Transparency=.2
local reticle=Instance.new("Frame",gui)
reticle.Size=UDim2.fromOffset(6,6) reticle.Position=UDim2.fromScale(.5,.5) reticle.AnchorPoint=Vector2.new(.5,.5)
reticle.BackgroundColor3=C("84f5ed") reticle.BorderSizePixel=0 reticle.Visible=false
Instance.new("UICorner",reticle).CornerRadius=UDim.new(1,0)
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Exclude
local function available()
 local char=pl.Character
 return char and not menu and not char:GetAttribute("Flying") and not pl:GetAttribute("Editing") and not waking and not scope and not tablet.active()
end
run:BindToRenderStep("AsterGaze",Enum.RenderPriority.Camera.Value+22,function()
 target=nil hint.Visible=false reticle.Visible=false
 if not available() or not prompts.Enabled or wrist.active() then return end
 local cam=workspace.CurrentCamera
 if cam.CameraType==Enum.CameraType.Scriptable then return end
 params.FilterDescendantsInstances={pl.Character}
 local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*9,params)
 if not hit then return end
 local a=hit.Instance
 local accent="84f5ed"
 if a:GetAttribute("Commerce") then hint.Text="[ F ]   ACCESS   •   "..a:GetAttribute("Dock") accent="ffb971"
 elseif a.Name=="Suite access" and a:GetAttribute("RoomKey")==pl:GetAttribute("Suite") then
  local isOpen=a:GetAttribute("Open")
  hint.Text=isOpen and "[ F ]   CYCLE DOOR   •   SEAL" or "[ F ]   CYCLE DOOR   •   OPEN"
  accent=isOpen and "66e896" or "ffb971"
 elseif a.Name=="Suite terminal "..(pl:GetAttribute("Suite") or "") then hint.Text="[ F ]   SUITE CONTROLS"
 elseif a.Name=="AsterLiftPad" then hint.Text="[ F ]   SELECT FLOOR"
 elseif a.Name=="Call terminal" then hint.Text="[ F ]   CALL ELEVATOR"
 else return end
 hint.TextColor3=C(accent) hintStroke.Color=C(accent) reticle.BackgroundColor3=C(accent)
 target=a hint.Visible=true reticle.Visible=true
end)
input.InputBegan:Connect(function(k,used)
 if menu then
  if k.KeyCode==Enum.KeyCode.X or k.KeyCode==Enum.KeyCode.J or k.KeyCode==Enum.KeyCode.P then closeMenu() end
  return
 end
 if not used and k.KeyCode==Enum.KeyCode.N and pl:GetAttribute("Developer") and available() and prompts.Enabled and not wrist.active() and workspace.CurrentCamera.CameraType==Enum.CameraType.Custom then
  setNoclip(not noclip) return
 end
 if not used and (k.KeyCode==Enum.KeyCode.P or k.KeyCode==Enum.KeyCode.J) and available() and prompts.Enabled and not wrist.active() and workspace.CurrentCamera.CameraType==Enum.CameraType.Custom then
  profileMenu(k.KeyCode==Enum.KeyCode.P) return
 end
 if not used and k.KeyCode==Enum.KeyCode.K and (wrist.active() or (available() and not life.drinking())) then
  wrist.toggle(signal,freeze) life.sound("Chime") return
 end
 if wrist.active() then return end
 if not used and k.KeyCode==Enum.KeyCode.F and target and available() and prompts.Enabled then
  if target:GetAttribute("Commerce") then tablet.open("Commerce",target)
  elseif target.Name=="Suite access" then signal:FireServer("Door",target:GetAttribute("RoomKey"))
  elseif target.Name=="AsterLiftPad" then signal:FireServer("Pad")
  elseif target.Name=="Call terminal" then tablet.open("Call",target)
  else signal:FireServer("SuitePanel",pl:GetAttribute("Suite")) end
  return
 end
 if k.KeyCode==Enum.KeyCode.E or k.KeyCode==Enum.KeyCode.Space then
  if scope then leaveScope() prompts.Enabled=false task.delay(.32,function()if not scope and not waking then prompts.Enabled=true end end)end
 end
 if tablet.active() and not used then tablet.key(k.KeyCode) end
end)
run:BindToRenderStep("Observatory",Enum.RenderPriority.Camera.Value+10,function()
 if scope then
  local cam=workspace.CurrentCamera cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=26
  local pos=scope:GetPivot().Position
  local view=pos+V(47,22,61)
  cam.CFrame=F(view,pos) cam.Focus=F(pos)
 end
end)
local last
local function spawnGuest(char)
 if last==char then return end
 last=char token+=1 local generation=token
 while generation==token and not char.Parent do task.wait() end
 if generation~=token or pl.Character~=char then return end
 local function valid()return generation==token and char.Parent~=nil and char==pl.Character end
 wrist.close() leaveScope() tablet.close(true) life.ready(false)
 waking=true prompts.Enabled=false caption.Visible=false
 for _,p in halves do p.Size=UDim2.fromScale(1,.51) end
 context:UnbindAction("AsterWakeInput") freeze("AsterWakeInput")
 local registered,problem=pcall(function()require(script.Parent:WaitForChild("Passport"))(valid)end)
 if not registered then
  warn(problem)
  local broken=pl.PlayerGui:FindFirstChild("Immigration")
  if broken then broken:Destroy() end
 end
 if not valid() then return end
 pl.CameraMode=Enum.CameraMode.LockFirstPerson
 gui:SetAttribute("Started",true)
 local complete=false
 local function finish()
  if not valid() or complete then return end
  complete=true waking=false
  for _,p in halves do p.Size=UDim2.fromScale(1,0) end
  context:UnbindAction("AsterWakeInput")
  workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
  prompts.Enabled=true life.ready(true)
  say("SUITE "..(pl:GetAttribute("Suite") or "").."    /    Look at the door and press F. Lift to the right. K for wrist link.")
 end
 task.delay(14,finish)
 local hum=char:WaitForChild("Humanoid",8)
 if not hum or not valid() then return end
 workspace.CurrentCamera.CameraSubject=hum
 body(char,function()return valid() and not waking and not scope and not tablet.active() and not char:GetAttribute("Flying") end,life.drinking,wrist.active)
 local start=os.clock()
 while valid() and not char:GetAttribute("CheckedIn") and os.clock()-start<5 do task.wait() end
 if not valid() or complete then return end
 local ok,err=pcall(awake,halves,life.sound,finish,char,valid)
 if not ok then warn(err) finish() end
end
pl.CharacterAdded:Connect(spawnGuest)
if pl.Character then task.spawn(spawnGuest,pl.Character) end
life.init(say) life.active(true)
task.spawn(function()require(script.Parent:WaitForChild("CityView"))end)
task.spawn(function()require(script.Parent:WaitForChild("TransitView"))end)
