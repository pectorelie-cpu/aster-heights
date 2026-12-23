local pl=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
input.MouseIconEnabled=false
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
local function corner(p,r)
 local c=Instance.new("UICorner",p) c.CornerRadius=UDim.new(0,r) return c
end
local function hairline(p,hex,trans)
 local s=Instance.new("UIStroke",p)
 s.Color=C(hex) s.Thickness=1 s.Transparency=trans
 s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 return s
end
local function accentBar(parent,hex,trans,side)
 local b=Instance.new("Frame",parent)
 b.BackgroundColor3=C(hex) b.BackgroundTransparency=trans or .1 b.BorderSizePixel=0
 if side=="top" then
  b.Size=UDim2.new(1,-4,0,2) b.Position=UDim2.fromOffset(2,0)
 elseif side=="bottom" then
  b.Size=UDim2.new(1,-4,0,2) b.Position=UDim2.new(0,2,1,-2)
 else
  b.Size=UDim2.new(0,2,1,-2) b.Position=UDim2.fromOffset(0,1)
 end
 return b
end
local function glassBtn(p,active,accentHex,activeTextHex)
 local s=p:FindFirstChildOfClass("UIStroke") or hairline(p,accentHex or "84f5ed",.74)
 p.BackgroundColor3=C(active and "132433" or "0f1d29")
 p.BackgroundTransparency=active and .16 or .28
 p.TextColor3=C(active and (activeTextHex or "f2f6fa") or "dce6ef")
 s.Color=C(accentHex or "84f5ed")
 s.Transparency=active and .38 or .74
 local bar=p:FindFirstChild("ActiveBar")
 if active then
  if not bar then
   bar=accentBar(p,accentHex or "84f5ed",.08,"bottom")
   bar.Name="ActiveBar"
  else
   bar.BackgroundColor3=C(accentHex or "84f5ed")
  end
  bar.Visible=true
 elseif bar then
  bar.Visible=false
 end
end
local function ui(parent,text,x,y,w,h,button)
 local p=Instance.new(button and "TextButton" or "TextLabel")
 p.BackgroundColor3=C(button and "0f1d29" or "0a1520")
 p.BackgroundTransparency=button and .28 or .36
 p.BorderSizePixel=0
 p.Font=Enum.Font.GothamMedium p.TextSize=14 p.TextColor3=C("edf3f7") p.Text=text
 p.Size=UDim2.fromOffset(w,h) p.Position=UDim2.fromOffset(x,y)
 if button then
  p.AutoButtonColor=true
  p.Activated:Connect(button)
 end
 p.Parent=parent return p
end
local caption=Instance.new("Frame",gui)
caption.Name="Caption" caption.Size=UDim2.fromOffset(610,46)
caption.AnchorPoint=Vector2.new(.5,1) caption.Position=UDim2.fromScale(.5,.925)
caption.BackgroundColor3=C("060d14") caption.BackgroundTransparency=.3
caption.BorderSizePixel=0 caption.Visible=false
corner(caption,3)
hairline(caption,"ffb971",.72)
accentBar(caption,"ffb971",.1)
local captionText=Instance.new("TextLabel",caption)
captionText.BackgroundTransparency=1 captionText.Size=UDim2.fromScale(1,1)
captionText.Font=Enum.Font.GothamMedium captionText.TextSize=14
captionText.TextColor3=C("edf3f7") captionText.TextWrapped=true captionText.Text=""
local capPad=Instance.new("UIPadding",captionText)
capPad.PaddingLeft=UDim.new(0,16) capPad.PaddingRight=UDim.new(0,14)
capPad.PaddingTop=UDim.new(0,6) capPad.PaddingBottom=UDim.new(0,6)
task.delay(12,function()
 if pl.Character and (gui:GetAttribute("Started") or pl.PlayerGui:FindFirstChild("Immigration")) then return end
 for _,p in halves do p.Size=UDim2.fromScale(1,0) end
 captionText.Text="Waiting for hotel check-in… If this persists, check the server Output."
 caption.Visible=true
end)
local serial=0
local function say(txt)
 serial+=1 local ticket=serial
 captionText.Text=txt caption.Visible=true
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
  input.MouseIconEnabled=false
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
-- 360-degree spherical gravity on-foot controller for NOVA-9
local pSpec=catalog.planet or {center={0,2200,-10000},radius=560,soi=1500,gravity=128}
local pc=pSpec.center or {0,2200,-10000}
local P_CENTER=V(pc[1],pc[2],pc[3])
local P_SOI=pSpec.soi or 1500
local P_GRAV=pSpec.gravity or 128
local function tangentRight(fwd,up)
 local r=fwd:Cross(up)
 return r.Magnitude>1e-4 and r.Unit or V(1,0,0)
end
local function projectTangent(vec,up)
 local t=vec-up*vec:Dot(up)
 if t.Magnitude<1e-4 then
  local ref=math.abs(up.X)<.9 and V(1,0,0) or V(0,0,1)
  t=ref-up*ref:Dot(up)
 end
 return t.Unit
end
local planetActive,planetUp,planetFwd,planetPitch=false,V(0,1,0),V(0,0,-1),0
local planetAtt,planetForce,planetAlign,planetJumpCd=nil,nil,nil,0
local planetChar,planetHum,lastPlanetUpAttr=nil,nil,nil
local planetRayParams=RaycastParams.new()
planetRayParams.FilterType=Enum.RaycastFilterType.Exclude
local function planetLookActive()
 return planetActive and not wrist.active() and not tablet.active() and not menu and not scope
end
local function exitPlanet(keepCam)
 if not planetActive then return end
 planetActive=false
 if planetForce then planetForce:Destroy() planetForce=nil end
 if planetAlign then planetAlign:Destroy() planetAlign=nil end
 if planetAtt then planetAtt:Destroy() planetAtt=nil end
 if planetHum and planetHum.Parent then
  planetHum.PlatformStand=false
  planetHum.AutoRotate=true
  planetHum:SetStateEnabled(Enum.HumanoidStateType.FallingDown,true)
  planetHum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,true)
 end
 if planetChar and planetChar.Parent then
  planetChar:SetAttribute("PlanetUp",nil)
 end
 planetChar=nil planetHum=nil lastPlanetUpAttr=nil
 if not keepCam then
  local c=pl.Character
  local inCraft=c and (c:GetAttribute("Piloting") or c:GetAttribute("Flying"))
  if not scope and not wrist.active() and not tablet.active() and not menu and not inCraft then
   workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
  end
 end
end
-- Developer / Owner admin tools state (strictly gated by server-verified Developer attribute)
local noclip,flySpeed,coordsOn,devTab=false,80,false,2
local savedCollide={}
local coordsHud=Instance.new("Frame",gui)
coordsHud.Name="CoordsHUD" coordsHud.Position=UDim2.fromOffset(16,16)
coordsHud.Size=UDim2.fromOffset(320,54) coordsHud.BackgroundColor3=C("060d14")
coordsHud.BackgroundTransparency=.32 coordsHud.BorderSizePixel=0 coordsHud.Visible=false
corner(coordsHud,3)
hairline(coordsHud,"84f5ed",.74)
accentBar(coordsHud,"84f5ed",.1)
local coordsText=Instance.new("TextLabel",coordsHud)
coordsText.BackgroundTransparency=1 coordsText.Size=UDim2.fromScale(1,1)
coordsText.Font=Enum.Font.GothamMedium coordsText.TextSize=12
coordsText.TextColor3=C("cfeef0") coordsText.TextXAlignment=Enum.TextXAlignment.Left
coordsText.TextWrapped=true coordsText.Text=""
local chPad=Instance.new("UIPadding",coordsText)
chPad.PaddingLeft=UDim.new(0,12) chPad.PaddingRight=UDim.new(0,12)
chPad.PaddingTop=UDim.new(0,6) chPad.PaddingBottom=UDim.new(0,6)
local function setNoclip(on)
 if on and not pl:GetAttribute("Developer") then return end
 local char=pl.Character local root=char and char.PrimaryPart
 if on and (not root or char:GetAttribute("Flying")) then return end
 if on and planetActive then exitPlanet() end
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
  coordsText.Text=string.format("%s   |   %s\nX %.1f   Y %.1f   Z %.1f",where,noclip and ("NOCLIP "..flySpeed) or "WALK",p.X,p.Y,p.Z)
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
 pl.CameraMode=Enum.CameraMode.LockFirstPerson input.MouseBehavior=Enum.MouseBehavior.LockCenter input.MouseIconEnabled=false
end
local function profileMenu(dev)
 if menu then closeMenu() return end
 if dev and not pl:GetAttribute("Developer") then return end
 local accentHex=dev and "ffb971" or "84f5ed"
 menu=Instance.new("Frame",gui) menu.Name="Outfitter" menu.Size=UDim2.fromOffset(640,560)
 menu.AnchorPoint=Vector2.new(.5,.5) menu.Position=UDim2.fromScale(.5,.5)
 menu.BackgroundColor3=C("060d14") menu.BackgroundTransparency=.2 menu.BorderSizePixel=0
 corner(menu,4)
 hairline(menu,accentHex,.68)
 accentBar(menu,accentHex,.1,"top")
 local scale=Instance.new("UIScale",menu)
 local size=workspace.CurrentCamera.ViewportSize scale.Scale=math.min(1.18,size.X/680,size.Y/610)
 local head=ui(menu,dev and "ASTER   /   DEVELOPER CONSOLE" or "ASTER   /   SUIT LOCKER",24,16,520,38)
 head.BackgroundTransparency=1 head.TextXAlignment=Enum.TextXAlignment.Left
 head.TextColor3=C(accentHex) head.Font=Enum.Font.GothamBold head.TextSize=15
 local divider=Instance.new("Frame",menu)
 divider.Size=UDim2.new(1,-48,0,1) divider.Position=UDim2.fromOffset(24,58)
 divider.BackgroundColor3=C(accentHex) divider.BackgroundTransparency=.8 divider.BorderSizePixel=0
 local exit=ui(menu,"X",576,18,40,34,closeMenu) exit.Modal=true
 exit.Font=Enum.Font.GothamBold exit.TextSize=13 exit.TextColor3=C("dce6ef")
 exit.BackgroundColor3=C("0f1d29") exit.BackgroundTransparency=.28
 corner(exit,2) hairline(exit,accentHex,.7)
 local status=ui(menu,"",24,498,592,42)
 status.BackgroundColor3=C("0a1520") status.BackgroundTransparency=.32
 status.Font=Enum.Font.GothamMedium status.TextSize=12 status.TextColor3=C("b8cddb")
 status.TextXAlignment=Enum.TextXAlignment.Left
 corner(status,2) hairline(status,accentHex,.78) accentBar(status,accentHex,.18)
 local stPad=Instance.new("UIPadding",status) stPad.PaddingLeft=UDim.new(0,12) stPad.PaddingRight=UDim.new(0,12)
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
    glassBtn(b,i==idx,accentHex,"f2f6fa")
   end
   if idx==1 then
    for i,n in {100,1000,10000} do
     local b=ui(body,"+ "..n.." SC",0+(i-1)*200,0,192,48,function()account:FireServer("Credit",n)end)
     b.Font=Enum.Font.GothamBold b.TextSize=13 corner(b,2) glassBtn(b,false,accentHex)
    end
    local items={}
    for i,v in catalog.products do table.insert(items,{idx=i,item=v}) end
    for i,v in catalog.devParts do table.insert(items,{idx=#catalog.products+i,item=v}) end
    for slot,entry in ipairs(items) do
     local item=entry.item
     local col=(slot-1)%3 local row=math.floor((slot-1)/3)
     local b=ui(body,"",col*200,58+row*58,192,50,function()account:FireServer("Grant",entry.idx)end)
     b.Font=Enum.Font.GothamMedium b.TextSize=12 corner(b,2) glassBtn(b,false,"84f5ed")
     local attr=item[5] and ("Stock"..item[5]) or item[3]
     local function stock() b.Text="+ "..item[1].."\n"..(pl:GetAttribute(attr) or 0).." owned" end
     stock() table.insert(tabHooks,pl:GetAttributeChangedSignal(attr):Connect(stock))
    end
    local reset=ui(body,"RESET MY DATA   /   double confirmation",0,308,592,48,function()account:FireServer("Reset")end)
    reset.BackgroundColor3=C("2a1114") reset.BackgroundTransparency=.24
    reset.Font=Enum.Font.GothamBold reset.TextSize=13 reset.TextColor3=C("f5b8bc")
    corner(reset,2) hairline(reset,"e05c64",.55)
   elseif idx==2 then
    local ncBtn=ui(body,"",0,0,592,52,function() setNoclip(not noclip) refresh() renderTab(2) end)
    ncBtn.Text=noclip and "NOCLIP FLY  :  ON   (Click or press N to disable)" or "NOCLIP FLY  :  OFF   (Click or press N to fly)"
    ncBtn.Font=Enum.Font.GothamBold ncBtn.TextSize=13 corner(ncBtn,2)
    glassBtn(ncBtn,noclip,noclip and "66e896" or "84f5ed",noclip and "9af5bc" or "f2f6fa")
    local function sectionLabel(txt,y)
     local l=ui(body,txt,0,y,140,42)
     l.BackgroundTransparency=1 l.Font=Enum.Font.GothamMedium l.TextSize=12
     l.TextColor3=C("8fa8b8") l.TextXAlignment=Enum.TextXAlignment.Left
    end
    sectionLabel("FLIGHT SPEED",64)
    for i,sp in {{"SLOW",35},{"NORMAL",80},{"FAST",160},{"TURBO",320}} do
     local b=ui(body,sp[1].." ("..sp[2]..")",148+(i-1)*112,64,106,42,function() flySpeed=sp[2] renderTab(2) end)
     b.Font=Enum.Font.GothamMedium b.TextSize=12 corner(b,2)
     glassBtn(b,flySpeed==sp[2],accentHex)
    end
    sectionLabel("WALK SPEED",118)
    for i,ws in {{"NORMAL 16",16},{"FAST 36",36},{"SPRINT 75",75}} do
     local b=ui(body,ws[1],148+(i-1)*150,118,142,42,function()
      local h=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid") if h then h.WalkSpeed=ws[2] say("WalkSpeed = "..ws[2]) end
     end)
     b.Font=Enum.Font.GothamMedium b.TextSize=12 corner(b,2) glassBtn(b,false,"84f5ed")
    end
    sectionLabel("JUMP POWER",172)
    for i,jp in {{"NORMAL 50",50},{"HIGH 110",110},{"MOON 180",180}} do
     local b=ui(body,jp[1],148+(i-1)*150,172,142,42,function()
      local h=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid") if h then h.UseJumpPower=true h.JumpPower=jp[2] say("JumpPower = "..jp[2]) end
     end)
     b.Font=Enum.Font.GothamMedium b.TextSize=12 corner(b,2) glassBtn(b,false,"84f5ed")
    end
    sectionLabel("TIME OF DAY",226)
    for i,tm in {{"NIGHT 0h",0},{"DAWN 6h",6},{"DAY 12h",12},{"DUSK 18h",18}} do
     local b=ui(body,tm[1],148+(i-1)*112,226,106,42,function() light.ClockTime=tm[2] say("Local ClockTime = "..tm[2].."h") end)
     b.Font=Enum.Font.GothamMedium b.TextSize=12 corner(b,2) glassBtn(b,false,"84f5ed")
    end
    local hudBtn=ui(body,coordsOn and "COORDS HUD  :  ON" or "COORDS HUD  :  OFF",0,284,290,50,function() coordsOn=not coordsOn renderTab(2) end)
    hudBtn.Font=Enum.Font.GothamBold hudBtn.TextSize=12 corner(hudBtn,2)
    glassBtn(hudBtn,coordsOn,coordsOn and "66e896" or "84f5ed",coordsOn and "9af5bc" or "f2f6fa")
    local clearBtn=ui(body,"CLEAR FOG / MAX VISIBILITY",302,284,290,50,function() light.FogEnd=100000 say("Local fog cleared") end)
    clearBtn.Font=Enum.Font.GothamBold clearBtn.TextSize=12 corner(clearBtn,2) glassBtn(clearBtn,false,"84f5ed")
   else
    local spots={
     {"SAKURA PLAZA",V(0,1604,-55),false},{"HOTEL LOBBY",V(0,1616,30),false},
     {"ROOFTOP NIGHT MARKET",V(0,1784,70),false},{"BAY REGISTRY (HANGAR)",V(46,1604,-393),false},
     {"DRY DOCKS (BAY 07)",V(0,1536,-505),false},{"ORBIT BANK",V(-396,1705,-256),false},
     {"VECTOR PARTS",V(-396,1705,136),false},{"OBSERVATORY DECK",V(-63,1604,-103),false},
     {"CHESS PLAZA",V(66,1604,-104),false},{"NORTH SKYLINE (AIR)",V(-18,1735,220),true},
     {"NOVA-9 PLANET (NORTH)",V(0,2772,-10000),false},{"NOVA-9 PLANET (SOUTH)",V(0,1628,-10000),false},
    }
    for i,sp in ipairs(spots) do
     local col=(i-1)%2 local row=math.floor((i-1)/2)
     local b=ui(body,sp[1],col*302,row*58,290,48,function() closeMenu() devTeleport(sp[2],sp[3]) say("Teleported  •  "..sp[1]) end)
     b.Font=Enum.Font.GothamMedium b.TextSize=13 corner(b,2) glassBtn(b,false,sp[3] and accentHex or "84f5ed")
    end
   end
  end
  for i,label in {"MOVEMENT & NOCLIP","TELEPORT","ECONOMY & PARTS"} do
   local mapIdx=i==1 and 2 or i==2 and 3 or 1
   local b=ui(menu,label,24+(i-1)*200,70,192,38,function() renderTab(mapIdx) end)
   b.Font=Enum.Font.GothamBold b.TextSize=12 corner(b,2)
   tabBtns[mapIdx]=b
  end
  renderTab(devTab)
 else
  local suit=pl:GetAttribute("Suit") or 1
  local glove=1
  for i,g in catalog.colors do if g[2]==pl:GetAttribute("GloveColor") then glove=i end end
  local suitBtns,gloveBtns={},{}
  local function show()
   status.Text=catalog.suits[suit][1].."    /    "..catalog.colors[glove][1]
   for i,b in suitBtns do
    local s=b:FindFirstChildOfClass("UIStroke")
    if s then s.Color=C(i==suit and accentHex or "84f5ed") s.Transparency=i==suit and .12 or .76 end
   end
   for i,b in gloveBtns do
    local s=b:FindFirstChildOfClass("UIStroke")
    if s then s.Color=C(i==glove and accentHex or "84f5ed") s.Transparency=i==glove and .12 or .76 end
   end
  end
  for i,v in catalog.suits do
   local b=ui(menu,v[1],24+(i-1)%2*300,95+math.floor((i-1)/2)*86,292,72,function()suit=i show()end)
   b.BackgroundColor3=C(v[2]) b.BackgroundTransparency=.08
   b.Font=Enum.Font.GothamBold b.TextSize=13 b.TextColor3=C(i<=2 and "0d1924" or "f2f6fa")
   corner(b,2) hairline(b,accentHex,.76)
   suitBtns[i]=b
  end
  for i,v in catalog.colors do
   local b=ui(menu,v[1],24+(i-1)*100,282,92,59,function()glove=i show()end)
   b.BackgroundColor3=C(v[2]) b.BackgroundTransparency=.08
   b.Font=Enum.Font.GothamMedium b.TextSize=12 b.TextColor3=C((i==2 or i==3) and "0d1924" or "f2f6fa")
   corner(b,2) hairline(b,accentHex,.76)
   gloveBtns[i]=b
  end
  local applyBtn=ui(menu,"APPLY SUIT & GLOVES",24,376,592,52,function()account:FireServer("Style",glove,suit)end)
  applyBtn.Font=Enum.Font.GothamBold applyBtn.TextSize=13 corner(applyBtn,2)
  glassBtn(applyBtn,true,accentHex,"f2f6fa")
  show()
 end
 prompts.Enabled=false freeze("ProfilePanel")
 pl.CameraMode=Enum.CameraMode.Classic input.MouseBehavior=Enum.MouseBehavior.Default input.MouseIconEnabled=true
end
pl.CharacterRemoving:Connect(function() exitPlanet(true) setNoclip(false) closeMenu() end)
pl:GetAttributeChangedSignal("SaveFailed"):Connect(function()if pl:GetAttribute("SaveFailed") then say("Profile save delayed. Check your connection.") end end)
local target
local idleWhite=C("e8eff6")
local gazeAlpha=0
local lastAccent=C("84f5ed")

-- Minimalist Star Citizen "Inner Thought" reticle (3x3 dot + four 1px corner L-ticks)
local reticle=Instance.new("Frame",gui)
reticle.Name="GazeReticle" reticle.Size=UDim2.fromOffset(0,0)
reticle.Position=UDim2.fromScale(.5,.5) reticle.AnchorPoint=Vector2.new(.5,.5)
reticle.BackgroundTransparency=1 reticle.Visible=false
local reticleDot=Instance.new("Frame",reticle)
reticleDot.Size=UDim2.fromOffset(3,3) reticleDot.Position=UDim2.fromScale(.5,.5)
reticleDot.AnchorPoint=Vector2.new(.5,.5) reticleDot.BackgroundColor3=idleWhite
reticleDot.BackgroundTransparency=.25 reticleDot.BorderSizePixel=0
corner(reticleDot,1)
local reticleTicks={}
for _,sy in {-1,1} do
 for _,sx in {-1,1} do
  local ax,ay=sx<0 and 0 or 1,sy<0 and 0 or 1
  local h=Instance.new("Frame",reticle)
  h.Size=UDim2.fromOffset(6,1) h.AnchorPoint=Vector2.new(ax,ay)
  h.BackgroundColor3=idleWhite h.BackgroundTransparency=.25 h.BorderSizePixel=0
  local v=Instance.new("Frame",reticle)
  v.Size=UDim2.fromOffset(1,6) v.AnchorPoint=Vector2.new(ax,ay)
  v.BackgroundColor3=idleWhite v.BackgroundTransparency=.25 v.BorderSizePixel=0
  table.insert(reticleTicks,{h=h,v=v,sx=sx,sy=sy})
 end
end

-- Minimalist Star Citizen glass interaction prompt
local hint=Instance.new("Frame",gui)
hint.Name="GazeHint" hint.Size=UDim2.fromOffset(0,44)
hint.AutomaticSize=Enum.AutomaticSize.X
hint.Position=UDim2.new(.5,0,.615,6) hint.AnchorPoint=Vector2.new(.5,.5)
hint.BackgroundColor3=C("060d14") hint.BackgroundTransparency=1
hint.BorderSizePixel=0 hint.Visible=false
corner(hint,2)
local hintSize=Instance.new("UISizeConstraint",hint)
hintSize.MinSize=Vector2.new(172,44)
local hintStroke=hairline(hint,"84f5ed",1)
local hintBar=accentBar(hint,"84f5ed",1)
local hintRow=Instance.new("Frame",hint)
hintRow.BackgroundTransparency=1 hintRow.Size=UDim2.fromOffset(0,44)
hintRow.AutomaticSize=Enum.AutomaticSize.X
local hintPad=Instance.new("UIPadding",hintRow)
hintPad.PaddingLeft=UDim.new(0,11) hintPad.PaddingRight=UDim.new(0,14)
local hintLayout=Instance.new("UIListLayout",hintRow)
hintLayout.FillDirection=Enum.FillDirection.Horizontal
hintLayout.VerticalAlignment=Enum.VerticalAlignment.Center
hintLayout.SortOrder=Enum.SortOrder.LayoutOrder
hintLayout.Padding=UDim.new(0,10)

local keycap=Instance.new("Frame",hintRow)
keycap.LayoutOrder=1 keycap.Size=UDim2.fromOffset(24,22)
keycap.BackgroundColor3=C("0c1926") keycap.BackgroundTransparency=1
keycap.BorderSizePixel=0
corner(keycap,2)
local keycapStroke=hairline(keycap,"84f5ed",1)
local keycapText=Instance.new("TextLabel",keycap)
keycapText.BackgroundTransparency=1 keycapText.Size=UDim2.fromScale(1,1)
keycapText.Font=Enum.Font.GothamBold keycapText.TextSize=12
keycapText.TextColor3=C("f2f6fa") keycapText.TextTransparency=1 keycapText.Text="F"

local labelStack=Instance.new("Frame",hintRow)
labelStack.LayoutOrder=2 labelStack.BackgroundTransparency=1
labelStack.Size=UDim2.fromOffset(0,0) labelStack.AutomaticSize=Enum.AutomaticSize.XY
local stackLayout=Instance.new("UIListLayout",labelStack)
stackLayout.FillDirection=Enum.FillDirection.Vertical
stackLayout.VerticalAlignment=Enum.VerticalAlignment.Center
stackLayout.SortOrder=Enum.SortOrder.LayoutOrder
stackLayout.Padding=UDim.new(0,1)
local hintAction=Instance.new("TextLabel",labelStack)
hintAction.LayoutOrder=1 hintAction.BackgroundTransparency=1
hintAction.Size=UDim2.fromOffset(0,0) hintAction.AutomaticSize=Enum.AutomaticSize.XY
hintAction.Font=Enum.Font.GothamBold hintAction.TextSize=12
hintAction.TextColor3=C("f2f6fa") hintAction.TextTransparency=1
hintAction.TextXAlignment=Enum.TextXAlignment.Left hintAction.Text=""
local hintSub=Instance.new("TextLabel",labelStack)
hintSub.LayoutOrder=2 hintSub.BackgroundTransparency=1
hintSub.Size=UDim2.fromOffset(0,0) hintSub.AutomaticSize=Enum.AutomaticSize.XY
hintSub.Font=Enum.Font.GothamMedium hintSub.TextSize=10
hintSub.TextColor3=C("8fa8b8") hintSub.TextTransparency=1
hintSub.TextXAlignment=Enum.TextXAlignment.Left hintSub.Text=""

local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Exclude
local function available()
 local char=pl.Character
 return char and not menu and not char:GetAttribute("Flying") and not pl:GetAttribute("Editing") and not waking and not scope and not tablet.active()
end
run:BindToRenderStep("AsterPlanetGravity",Enum.RenderPriority.Camera.Value-1,function(dt)
 dt=math.clamp(dt,0,.1)
 local char=pl.Character
 local root=char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 if planetActive and char~=planetChar then exitPlanet(true) end
 local dist=root and (root.Position-P_CENTER).Magnitude or math.huge
 local want=char~=nil and root~=nil and hum~=nil and hum.Health>0 and dist<P_SOI
  and not char:GetAttribute("Flying") and not char:GetAttribute("Piloting")
  and not noclip and not waking and not scope
 if not want then
  if planetActive then exitPlanet(false) end
  return
 end
 if not planetActive then
  planetActive=true
  planetChar=char
  planetHum=hum
  hum.PlatformStand=true
  hum.AutoRotate=false
  hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown,false)
  hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,false)
  planetAtt=Instance.new("Attachment")
  planetAtt.Name="PlanetGravAtt"
  planetAtt.Parent=root
  planetForce=Instance.new("VectorForce")
  planetForce.Name="PlanetGravForce"
  planetForce.Attachment0=planetAtt
  planetForce.ApplyAtCenterOfMass=true
  planetForce.RelativeTo=Enum.ActuatorRelativeTo.World
  planetForce.Force=V()
  planetForce.Parent=root
  planetAlign=Instance.new("AlignOrientation")
  planetAlign.Name="PlanetAlign"
  planetAlign.Mode=Enum.OrientationAlignmentMode.OneAttachment
  planetAlign.Attachment0=planetAtt
  planetAlign.MaxTorque=1e6
  planetAlign.Responsiveness=45
  planetAlign.RigidityEnabled=false
  planetAlign.Parent=root
  planetUp=dist>1e-3 and (root.Position-P_CENTER).Unit or V(0,1,0)
  planetFwd=projectTangent(workspace.CurrentCamera.CFrame.LookVector,planetUp)
  planetPitch=0
  planetJumpCd=0
  lastPlanetUpAttr=nil
 end
 local rel=root.Position-P_CENTER
 local localUp=rel.Magnitude>1e-3 and rel.Unit or planetUp
 planetUp=localUp
 planetFwd=projectTangent(planetFwd,localUp)
 local modalOpen=menu~=nil or tablet.active() or wrist.active() or pl:GetAttribute("CommsOpen")==true
 local typing=input:GetFocusedTextBox()~=nil
 if not modalOpen then
  input.MouseBehavior=Enum.MouseBehavior.LockCenter
  input.MouseIconEnabled=false
  local delta=input:GetMouseDelta()
  if math.abs(delta.X)>0 then
   planetFwd=projectTangent(CFrame.fromAxisAngle(localUp,-delta.X*.003):VectorToWorldSpace(planetFwd),localUp)
  end
  planetPitch=math.clamp(planetPitch-delta.Y*.003,-1.42,1.42)
 end
 local mass=math.max(1,root.AssemblyMass)
 planetForce.Force=V(0,mass*workspace.Gravity,0)-localUp*(mass*P_GRAV)
 planetAlign.CFrame=CFrame.lookAt(V(),planetFwd,localUp)
 local right=tangentRight(planetFwd,localUp)
 local cam=workspace.CurrentCamera
 if not wrist.active() and not tablet.active() and not menu and not scope then
  cam.CameraType=Enum.CameraType.Scriptable
  local lookDir=CFrame.fromAxisAngle(right,planetPitch):VectorToWorldSpace(planetFwd)
  local eye=root.Position+localUp*1.55
  cam.CFrame=CFrame.lookAt(eye,eye+lookDir,localUp)
 end
 local move=V()
 if not modalOpen and not typing then
  if input:IsKeyDown(Enum.KeyCode.W) then move+=planetFwd end
  if input:IsKeyDown(Enum.KeyCode.S) then move-=planetFwd end
  if input:IsKeyDown(Enum.KeyCode.D) then move+=right end
  if input:IsKeyDown(Enum.KeyCode.A) then move-=right end
 end
 local vRad=root.AssemblyLinearVelocity:Dot(localUp)
 local walkSpd=hum.WalkSpeed>0 and hum.WalkSpeed or 16
 local tangentVel=move.Magnitude>1e-4 and (move.Unit*walkSpd) or V()
 local suitModel=workspace:FindFirstChild("Flight suit")
 planetRayParams.FilterDescendantsInstances=suitModel and {char,suitModel} or {char}
 local hit=workspace:Raycast(root.Position,-localUp*4.2,planetRayParams)
 local grounded=hit~=nil
 if grounded and hit.Distance<2.8 then
  local deficit=2.8-hit.Distance
  if vRad<0 then vRad=0 end
  vRad=math.max(vRad,math.min(deficit*16,24))
 end
 if grounded and not modalOpen and not typing and input:IsKeyDown(Enum.KeyCode.Space) and os.clock()>planetJumpCd then
  vRad=48
  planetJumpCd=os.clock()+.35
 end
 root.AssemblyLinearVelocity=tangentVel+localUp*vRad
 if not lastPlanetUpAttr or lastPlanetUpAttr:Dot(localUp)<.998 then
  lastPlanetUpAttr=localUp
  char:SetAttribute("PlanetUp",localUp)
 end
end)
run:BindToRenderStep("AsterGaze",Enum.RenderPriority.Camera.Value+22,function(dt)
 local cam=workspace.CurrentCamera
 local canGaze=available() and prompts.Enabled and not wrist.active() and (cam.CameraType~=Enum.CameraType.Scriptable or planetLookActive())
 if canGaze and not pl:GetAttribute("CommsOpen") then
  if input.MouseIconEnabled then input.MouseIconEnabled=false end
 end
 target=nil
 local action,sub,accentHex
 if canGaze then
  params.FilterDescendantsInstances={pl.Character}
  local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*9,params)
  if hit then
   local a=hit.Instance
   accentHex="84f5ed"
   if a:GetAttribute("Commerce") then
    action="ACCESS TERMINAL"
    sub=string.upper(tostring(a:GetAttribute("Dock") or "COMMERCE"))
    accentHex="ffb971"
    target=a
   elseif a.Name=="Suite access" and a:GetAttribute("RoomKey")==pl:GetAttribute("Suite") then
    local isOpen=a:GetAttribute("Open")
    action=isOpen and "SEAL DOOR" or "OPEN DOOR"
    sub=isOpen and "SUITE ACCESS  •  OPEN" or "SUITE ACCESS  •  LOCKED"
    accentHex=isOpen and "66e896" or "ffb971"
    target=a
   elseif a.Name=="Suite terminal "..(pl:GetAttribute("Suite") or "") then
    action="SUITE CONTROLS"
    sub="SUITE "..tostring(pl:GetAttribute("Suite") or "").."  •  SYSTEM"
    target=a
   elseif a.Name=="AsterLiftPad" then
    action="SELECT FLOOR"
    sub="ELEVATOR  •  DIRECTORY"
    target=a
   elseif a.Name=="Call terminal" then
    action="CALL ELEVATOR"
    sub="LANDING CALL"
    target=a
   end
  end
 end
 if target then
  hintAction.Text=action
  hintSub.Text=sub
  lastAccent=C(accentHex)
 end
 local goal=target and 1 or 0
 local step=1-math.exp(-16*math.min(dt or 1/60,.1))
 gazeAlpha=gazeAlpha+(goal-gazeAlpha)*step
 if math.abs(goal-gazeAlpha)<.004 then gazeAlpha=goal end

 reticle.Visible=canGaze
 if canGaze then
  local radius=10+4*gazeAlpha
  local rColor=idleWhite:Lerp(lastAccent,gazeAlpha)
  local rTrans=.25-.06*gazeAlpha
  reticleDot.BackgroundColor3=rColor
  reticleDot.BackgroundTransparency=.28-.16*gazeAlpha
  for _,t in reticleTicks do
   local pos=UDim2.fromOffset(t.sx*radius,t.sy*radius)
   t.h.Position=pos t.v.Position=pos
   t.h.BackgroundColor3=rColor t.v.BackgroundColor3=rColor
   t.h.BackgroundTransparency=rTrans t.v.BackgroundTransparency=rTrans
  end
 end

 if not canGaze then
  gazeAlpha=0
  hint.Visible=false
  return
 end
 if gazeAlpha>.004 then
  hint.Visible=true
  hint.Position=UDim2.new(.5,0,.615,(1-gazeAlpha)*6)
  hint.BackgroundTransparency=1-(1-.32)*gazeAlpha
  hintStroke.Color=lastAccent
  hintStroke.Transparency=1-(1-.74)*gazeAlpha
  hintBar.BackgroundColor3=lastAccent
  hintBar.BackgroundTransparency=1-(1-.10)*gazeAlpha
  keycap.BackgroundTransparency=1-(1-.25)*gazeAlpha
  keycapStroke.Color=lastAccent
  keycapStroke.Transparency=1-(1-.55)*gazeAlpha
  keycapText.TextTransparency=1-gazeAlpha
  hintAction.TextTransparency=1-gazeAlpha
  hintSub.TextTransparency=1-.92*gazeAlpha
 else
  hint.Visible=false
 end
end)
input.InputBegan:Connect(function(k,used)
 if menu then
  if k.KeyCode==Enum.KeyCode.X or k.KeyCode==Enum.KeyCode.J or k.KeyCode==Enum.KeyCode.P then closeMenu() end
  return
 end
 if not used and k.KeyCode==Enum.KeyCode.N and pl:GetAttribute("Developer") and available() and prompts.Enabled and not wrist.active() and (workspace.CurrentCamera.CameraType==Enum.CameraType.Custom or planetLookActive()) then
  setNoclip(not noclip) return
 end
 if not used and (k.KeyCode==Enum.KeyCode.P or k.KeyCode==Enum.KeyCode.J) and available() and prompts.Enabled and not wrist.active() and (workspace.CurrentCamera.CameraType==Enum.CameraType.Custom or planetLookActive()) then
  profileMenu(k.KeyCode==Enum.KeyCode.P) return
 end
 if not used and k.KeyCode==Enum.KeyCode.K and (wrist.active() or (available() and not life.drinking())) then
  if planetActive and not wrist.active() then workspace.CurrentCamera.CameraType=Enum.CameraType.Custom end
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
 pl.CameraMode=Enum.CameraMode.LockFirstPerson input.MouseIconEnabled=false input.MouseBehavior=Enum.MouseBehavior.LockCenter
 gui:SetAttribute("Started",true)
 local complete=false
 local function finish()
  if not valid() or complete then return end
  complete=true waking=false
  for _,p in halves do p.Size=UDim2.fromScale(1,0) end
  context:UnbindAction("AsterWakeInput")
  workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
  prompts.Enabled=true life.ready(true)
  input.MouseIconEnabled=false input.MouseBehavior=Enum.MouseBehavior.LockCenter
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
