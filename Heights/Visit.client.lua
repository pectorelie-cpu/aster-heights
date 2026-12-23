local pl=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
input.MouseIconEnabled=false
local context=game:GetService("ContextActionService")
local prompts=game:GetService("ProximityPromptService")
local starterGui=game:GetService("StarterGui")
local tweenService=game:GetService("TweenService")
local debris=game:GetService("Debris")
task.spawn(function()
 for _=1,20 do
  local ok=pcall(function() starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false) end)
  if ok then break end
  task.wait(.25)
 end
end)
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
local acoustics
task.spawn(function()
 local m=script.Parent:FindFirstChild("Acoustics")
 if m then local ok,mod=pcall(require,m) if ok then acoustics=mod end end
end)
local equippedTool,invOpen,invFrame,digging,lastDigAt="Hands",false,nil,false,0
local oreFlashUntil,oreFlashText=0,nil
local closeInv,setEquippedTool,stopDigging,exitEVA,updateHotbar
local lbOpen,lbFrame,lbRows,lbOnline,lbFooter,closeLb,openLb,refreshLb=false
local evaActive=false
local shakeEnd,shakeAmp=0,0
run:BindToRenderStep("AsterShake",Enum.RenderPriority.Camera.Value+40,function()
 local now=os.clock()
 if now>=shakeEnd then shakeAmp=0 return end
 local cam=workspace.CurrentCamera
 if not cam then return end
 local a=shakeAmp*math.clamp((shakeEnd-now)/.55,0,1)
 cam.CFrame=cam.CFrame*F((math.random()-.5)*a,(math.random()-.5)*a,0)
end)
local function spawnExplosion(pos,intensity,catastrophic,blocksBroken)
 if typeof(pos)~="Vector3" then return end
 local scale=math.clamp(tonumber(intensity) or 1,.5,2.8)
 local function mkFx(shape,size,col,trans,mat)
  local p=Instance.new("Part")
  p.Shape=shape
  p.Size=size
  p.Color=C(col)
  p.Transparency=trans or 0
  p.Material=mat or Enum.Material.Neon
  p.Anchored=true
  p.CanCollide=false
  p.CanQuery=false
  p.CanTouch=false
  p.CastShadow=false
  p.Parent=workspace
  return p
 end
 -- 1) Core blinding flash + point light
 local core=mkFx(Enum.PartType.Ball,V(2,2,2)*scale,"e8ffff",0,Enum.Material.Neon)
 core.Position=pos
 local lightFx=Instance.new("PointLight",core)
 lightFx.Color=C("fff0c8")
 lightFx.Range=48*scale
 lightFx.Brightness=14*scale
 tweenService:Create(core,TweenInfo.new(.24,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(16,16,16)*scale,Transparency=1}):Play()
 tweenService:Create(lightFx,TweenInfo.new(.24,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Brightness=0}):Play()
 debris:AddItem(core,.3)
 -- 2) Expanding fiery fireball
 local ball=mkFx(Enum.PartType.Ball,V(3,3,3)*scale,"ff8a34",.08,Enum.Material.Neon)
 ball.Position=pos
 tweenService:Create(ball,TweenInfo.new(.58,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(22,22,22)*scale,Color=C("a82c18"),Transparency=1}):Play()
 debris:AddItem(ball,.65)
 -- 3) 4 dark charcoal smoke puffs
 for i=1,4 do
  local puff=mkFx(Enum.PartType.Ball,V(3.2,3.2,3.2)*scale,"1f1c1c",.28,Enum.Material.SmoothPlastic)
  local dir=V(math.random()-.5,math.random()*.55+.2,math.random()-.5)
  dir=dir.Magnitude>1e-3 and dir.Unit or V(0,1,0)
  puff.Position=pos+dir*(2.2*scale)
  local targetPos=pos+dir*((12+math.random()*10)*scale)+V(0,4*scale,0)
  tweenService:Create(puff,TweenInfo.new(1.25,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
   Position=targetPos,
   Size=V(14,14,14)*scale,
   Transparency=1,
  }):Play()
  debris:AddItem(puff,1.35)
 end
 -- 4) Expanding shockwave ring (flat horizontal disc)
 local ring=mkFx(Enum.PartType.Cylinder,V(.55*scale,4*scale,4*scale),catastrophic and "ffb971" or "84f5ed",.18,Enum.Material.Neon)
 ring.CFrame=F(pos)*CFrame.Angles(0,0,math.pi/2)
 local ringDia=(catastrophic and 48 or 34)*scale
 tweenService:Create(ring,TweenInfo.new(.42,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{
  Size=V(.16*scale,ringDia,ringDia),
  Transparency=1,
 }):Play()
 debris:AddItem(ring,.48)
 -- 5) Shrapnel streaks
 local count=catastrophic and 14 or 8
 for i=1,count do
  local dir=V(math.random()-.5,math.random()-.5,math.random()-.5)
  dir=dir.Magnitude>1e-3 and dir.Unit or V(0,1,0)
  local streakLen=(3.2+math.random()*3.4)*scale
  local spark=mkFx(Enum.PartType.Block,V(.26*scale,.26*scale,streakLen),i%2==0 and "ffb971" or "ffe9a8",0,Enum.Material.Neon)
  spark.CFrame=CFrame.lookAt(pos+dir*(1.8*scale),pos+dir*4)
  local dist=(18+math.random()*26)*scale
  tweenService:Create(spark,TweenInfo.new(.68,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
   CFrame=CFrame.lookAt(pos+dir*dist,pos+dir*(dist+4)),
   Size=V(0,0,0),
   Transparency=1,
  }):Play()
  debris:AddItem(spark,.74)
 end
 -- 6) Spatial SFX
 local sndPart=Instance.new("Part")
 sndPart.Size=V(.2,.2,.2)
 sndPart.Transparency=1
 sndPart.Anchored=true
 sndPart.CanCollide=false
 sndPart.CanQuery=false
 sndPart.CanTouch=false
 sndPart.Position=pos
 sndPart.Parent=workspace
 debris:AddItem(sndPart,2.2)
 if acoustics and acoustics.voice then
  acoustics.voice(sndPart,"bang",.95,.72,1.35,420)
  acoustics.voice(sndPart,"thud",.75,.58,.85,420)
  acoustics.voice(sndPart,"air",.55,.92,1.45,420)
 end
 -- 7) Camera micro-shake
 local cam=workspace.CurrentCamera
 if cam then
  local dist=(cam.CFrame.Position-pos).Magnitude
  if dist<240 then
   local falloff=1-dist/240
   shakeAmp=math.max(shakeAmp,(catastrophic and 2.1 or 1.15)*scale*falloff)
   shakeEnd=math.max(shakeEnd,os.clock()+(catastrophic and .65 or .38))
  end
 end
end
local function fmtVal(n)
 n=tonumber(n) or 0
 if math.abs(n-math.floor(n+.5))<.05 then return tostring(math.floor(n+.5)) end
 return string.format("%.1f",n)
end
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
 return not waking and not scope and not wrist.active() and not invOpen
end)
signal.OnClientEvent:Connect(function(txt,key,data)
 if waking then return end
 if key=="Transfer" or key=="Flight" or key=="DockStatus" then return end
 if key=="ShipExplosion" then
  if type(data)=="table" then spawnExplosion(data[1],data[2],data[3],data[4]) end
  return
 end
 if key=="DigHit" then
  local gain=(type(data)=="number" and data) or (type(data)=="table" and (data.gain or data.delta or data.amount))
  if gain and gain>0 then
   oreFlashText="+"..fmtVal(gain).." kg ORE"
  else
   oreFlashText=nil
  end
  oreFlashUntil=os.clock()+.9
  if updateHotbar then updateHotbar() end
  return
 end
 if key=="Bays" then
  if invOpen and closeInv then closeInv() end
  if lbOpen and closeLb then closeLb() end
  tablet.open(key,data)
 elseif key=="Floors" or key=="Room" then
  if not scope then
   if invOpen and closeInv then closeInv() end
   if lbOpen and closeLb then closeLb() end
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
 return planetActive and not wrist.active() and not tablet.active() and not menu and not invOpen and not scope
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
 if on and evaActive and exitEVA then exitEVA() end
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
 if menu or invOpen or tablet.active() or wrist.active() then return end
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
 if invOpen and closeInv then closeInv() end
 if lbOpen and closeLb then closeLb() end
 if stopDigging then stopDigging() end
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
pl.CharacterRemoving:Connect(function()
 if stopDigging then stopDigging() end
 if closeInv then closeInv() end
 if closeLb then closeLb() end
 if exitEVA then exitEVA() end
 exitPlanet(true) setNoclip(false) closeMenu()
end)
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
 return char and not menu and not invOpen and not char:GetAttribute("Flying") and not pl:GetAttribute("Editing") and not waking and not scope and not tablet.active()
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
 local modalOpen=menu~=nil or invOpen or tablet.active() or wrist.active() or pl:GetAttribute("CommsOpen")==true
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
 if not wrist.active() and not tablet.active() and not menu and not invOpen and not scope then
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
  local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*11,params)
  if hit then
   local a=hit.Instance
   accentHex="84f5ed"
   if a:GetAttribute("Commerce") then
    action="ACCESS TERMINAL"
    sub=string.upper(tostring(a:GetAttribute("Dock") or "COMMERCE"))
    accentHex="ffb971"
    target=a
   elseif a:GetAttribute("InteractId") then
    action=tostring(a:GetAttribute("InteractAction") or "INTERACT")
    local subTxt=tostring(a:GetAttribute("InteractSub") or "STATION PROP")
    local cost=tonumber(a:GetAttribute("InteractCost")) or 0
    sub=cost>0 and (subTxt.."  •  "..cost.." SC") or subTxt
    accentHex=tostring(a:GetAttribute("InteractAccent") or "84f5ed")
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
 if invOpen then
  if k.KeyCode==Enum.KeyCode.X or k.KeyCode==Enum.KeyCode.I then
   if closeInv then closeInv() end
   return
  elseif k.KeyCode==Enum.KeyCode.P or k.KeyCode==Enum.KeyCode.J then
   if closeInv then closeInv() end
   profileMenu(k.KeyCode==Enum.KeyCode.P)
   return
  elseif k.KeyCode==Enum.KeyCode.K then
   if closeInv then closeInv() end
   if planetActive and not wrist.active() then workspace.CurrentCamera.CameraType=Enum.CameraType.Custom end
   wrist.toggle(signal,freeze) life.sound("Chime")
   return
  end
  return
 end
 if not used and not input:GetFocusedTextBox() then
  local char=pl.Character
  local onFoot=char~=nil and available() and prompts.Enabled and not wrist.active() and not char:GetAttribute("Piloting") and not pl:GetAttribute("CommsOpen")
  if k.KeyCode==Enum.KeyCode.One and onFoot then
   if setEquippedTool then setEquippedTool("Hands") end
   return
  elseif k.KeyCode==Enum.KeyCode.Two and onFoot then
   if setEquippedTool then setEquippedTool(equippedTool=="HandDrill" and "Hands" or "HandDrill") end
   return
  elseif k.UserInputType==Enum.UserInputType.MouseButton1 and equippedTool=="HandDrill" and onFoot then
   digging=true
   return
  end
 end
 if not used and k.KeyCode==Enum.KeyCode.N and pl:GetAttribute("Developer") and available() and prompts.Enabled and not wrist.active() and (workspace.CurrentCamera.CameraType==Enum.CameraType.Custom or planetLookActive()) then
  setNoclip(not noclip) return
 end
 if not used and (k.KeyCode==Enum.KeyCode.P or k.KeyCode==Enum.KeyCode.J) and available() and prompts.Enabled and not wrist.active() and (workspace.CurrentCamera.CameraType==Enum.CameraType.Custom or planetLookActive()) then
  profileMenu(k.KeyCode==Enum.KeyCode.P) return
 end
 if not used and k.KeyCode==Enum.KeyCode.K and (wrist.active() or (available() and not life.drinking())) then
  if stopDigging then stopDigging() end
  if planetActive and not wrist.active() then workspace.CurrentCamera.CameraType=Enum.CameraType.Custom end
  wrist.toggle(signal,freeze) life.sound("Chime") return
 end
 if wrist.active() then return end
 if not used and k.KeyCode==Enum.KeyCode.F and target and available() and prompts.Enabled then
  if target:GetAttribute("Commerce") then tablet.open("Commerce",target)
  elseif target:GetAttribute("InteractId") then signal:FireServer("PropInteract",target:GetAttribute("InteractId"))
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
input.InputEnded:Connect(function(k)
 if k.UserInputType==Enum.UserInputType.MouseButton1 then digging=false end
end)

-- Minimalist Star Citizen Hotbar + Inventory Drawer + Sculpted Hand Mining Drill + Zero-G EVA
do
 local invRefreshTools
 local function isOnFootHud()
  local char=pl.Character
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  return char~=nil and hum~=nil and hum.Health>0
   and not waking and not menu and not invOpen and not scope
   and not char:GetAttribute("Piloting") and not char:GetAttribute("Flying")
   and not pl:GetAttribute("Editing") and not tablet.active() and not wrist.active()
 end
 local function isDrillVisible()
  return isOnFootHud() and equippedTool=="HandDrill" and not pl:GetAttribute("CommsOpen")
 end

 -- 1. Bottom-Center Hotbar
 local hotbar=Instance.new("Frame",gui)
 hotbar.Name="Hotbar"
 hotbar.AnchorPoint=Vector2.new(.5,1)
 hotbar.Position=UDim2.new(.5,0,1,-12)
 hotbar.Size=UDim2.fromOffset(0,34)
 hotbar.AutomaticSize=Enum.AutomaticSize.X
 hotbar.BackgroundTransparency=1
 hotbar.Visible=false
 local hbLayout=Instance.new("UIListLayout",hotbar)
 hbLayout.FillDirection=Enum.FillDirection.Horizontal
 hbLayout.VerticalAlignment=Enum.VerticalAlignment.Center
 hbLayout.SortOrder=Enum.SortOrder.LayoutOrder
 hbLayout.Padding=UDim.new(0,6)

 local function makeSlot(order,text,width,onClick)
  local btn=Instance.new("TextButton",hotbar)
  btn.LayoutOrder=order
  btn.Size=UDim2.fromOffset(width,34)
  btn.BackgroundColor3=C("060d14")
  btn.BackgroundTransparency=.34
  btn.BorderSizePixel=0
  btn.AutoButtonColor=false
  btn.Font=Enum.Font.GothamBold
  btn.TextSize=11
  btn.TextColor3=C("a7bccb")
  btn.Text=text
  corner(btn,2)
  local st=hairline(btn,"84f5ed",.72)
  local bar=accentBar(btn,"84f5ed",.06,"bottom")
  bar.Name="ActiveBar"
  bar.Visible=false
  if onClick then btn.Activated:Connect(onClick) end
  return btn,st,bar
 end

 local slotHands,stHands,barHands=makeSlot(1,"[1]  HANDS",104,function() setEquippedTool("Hands") end)
 local slotDrill,stDrill,barDrill=makeSlot(2,"[2]  HAND DRILL",132,function() setEquippedTool(equippedTool=="HandDrill" and "Hands" or "HandDrill") end)
 local chipInv,stInv=makeSlot(3,"[I] INV  •  0 kg ORE",182,function()
  if not invOpen and isOnFootHud() and prompts.Enabled then
   -- toggled via openInv below
   local fn=gui:GetAttribute("_InvToggleReq")
   gui:SetAttribute("_InvToggleReq",(fn or 0)+1)
  end
 end)
 chipInv.AutomaticSize=Enum.AutomaticSize.X
 local chipPad=Instance.new("UIPadding",chipInv)
 chipPad.PaddingLeft=UDim.new(0,12)
 chipPad.PaddingRight=UDim.new(0,12)

 local function styleSlot(btn,st,bar,active)
  btn.BackgroundColor3=C(active and "0d1d2a" or "060d14")
  btn.BackgroundTransparency=active and .22 or .34
  btn.TextColor3=C(active and "f2f6fa" or "9ab0c0")
  st.Color=C("84f5ed")
  st.Transparency=active and .32 or .72
  bar.Visible=active
 end

 updateHotbar=function()
  local isHands=equippedTool=="Hands"
  styleSlot(slotHands,stHands,barHands,isHands)
  styleSlot(slotDrill,stDrill,barDrill,not isHands)
  local ore=fmtVal(pl:GetAttribute("Ore") or 0)
  local now=os.clock()
  if now<oreFlashUntil then
   local alpha=math.clamp((oreFlashUntil-now)/.9,0,1)
   local flashCol=C("66e896"):Lerp(C("84f5ed"),1-alpha)
   chipInv.Text=oreFlashText and ("[I] INV  •  "..oreFlashText.." ("..ore.." kg)") or ("[I] INV  •  "..ore.." kg ORE")
   chipInv.TextColor3=C("e8fff2"):Lerp(C("d8e6f0"),1-alpha)
   chipInv.BackgroundColor3=C("0a231c"):Lerp(C("060d14"),1-alpha)
   chipInv.BackgroundTransparency=.22+.12*(1-alpha)
   stInv.Color=flashCol
   stInv.Transparency=.22+.50*(1-alpha)
  else
   oreFlashText=nil
   chipInv.Text="[I] INV  •  "..ore.." kg ORE"
   chipInv.TextColor3=C("c9dbe8")
   chipInv.BackgroundColor3=C("060d14")
   chipInv.BackgroundTransparency=.34
   stInv.Color=C("84f5ed")
   stInv.Transparency=.72
  end
 end
 pl:GetAttributeChangedSignal("Ore"):Connect(updateHotbar)
 updateHotbar()

 -- 2. Hand Mining Drill Model + Beam & Spark Orb
 local drillModel=Instance.new("Model")
 drillModel.Name="HandMiningDrill"
 local augerGroup={}
 local glowCells={}
 local function drillPart(name,size,hex,mat,shape,trans)
  local p=Instance.new("Part")
  p.Name=name
  p.Size=size
  p.Color=C(hex)
  p.Material=mat or Enum.Material.Metal
  p.Shape=shape or Enum.PartType.Block
  p.Transparency=trans or 0
  p.Anchored=true
  p.CanCollide=false
  p.CanQuery=false
  p.CanTouch=false
  p.CastShadow=false
  p.Parent=drillModel
  return p
 end
 local staticParts={}
 local function addStatic(name,localCF,size,hex,mat,shape,trans)
  local p=drillPart(name,size,hex,mat,shape,trans)
  table.insert(staticParts,{part=p,cf=localCF})
  return p
 end
 local function addAuger(name,localCF,size,hex,mat,shape)
  local p=drillPart(name,size,hex,mat,shape,0)
  table.insert(augerGroup,{part=p,cf=localCF})
  return p
 end
 local A=CFrame.Angles
 -- Ergonomic slate grip & pommel
 addStatic("Grip",F(0,-.24,.18)*A(.28,0,0),V(.105,.34,.135),"1e2832",Enum.Material.SmoothPlastic)
 addStatic("GripPommel",F(0,-.41,.22)*A(.28,0,0),V(.122,.05,.165),"334250",Enum.Material.Metal)
 -- Trigger guard & amber trigger
 addStatic("GuardBottom",F(0,-.24,-.02),V(.044,.024,.22),"283440",Enum.Material.Metal)
 addStatic("GuardFront",F(0,-.17,-.12),V(.044,.13,.024),"283440",Enum.Material.Metal)
 addStatic("Trigger",F(0,-.15,.03)*A(.24,0,0),V(.036,.085,.036),"d9873e",Enum.Material.Metal)
 -- Brushed metal receiver chassis
 addStatic("Chassis",F(0,0,0),V(.20,.21,.58),"4c5b69",Enum.Material.Metal)
 addStatic("ChassisTop",F(0,.12,.02),V(.12,.048,.50),"6e7e8c",Enum.Material.Metal)
 addStatic("ChassisSideL",F(-.11,-.01,.02),V(.03,.13,.46),"2b3742",Enum.Material.Metal)
 addStatic("ChassisSideR",F(.11,-.01,.02),V(.03,.13,.46),"2b3742",Enum.Material.Metal)
 -- 3 copper cooling ribs
 for i,z in {-0.14,-0.22,-0.30} do
  addStatic("CoolRib"..i,F(0,.005,z),V(.24,.195,.038),"c9743b",Enum.Material.Metal)
 end
 -- Glowing cyan power-cell cylinder + end caps + rear status LED
 local pCell=addStatic("PowerCell",F(0,.11,.10)*A(0,math.pi/2,0),V(.29,.10,.10),"4cf5e8",Enum.Material.Neon,Enum.PartType.Cylinder)
 table.insert(glowCells,pCell)
 addStatic("CellCapRear",F(0,.11,.25)*A(0,math.pi/2,0),V(.04,.118,.118),"222d38",Enum.Material.Metal,Enum.PartType.Cylinder)
 addStatic("CellCapFront",F(0,.11,-.05)*A(0,math.pi/2,0),V(.04,.118,.118),"222d38",Enum.Material.Metal,Enum.PartType.Cylinder)
 local statusLed=addStatic("StatusLED",F(0,.05,.295),V(.075,.028,.018),"84f5ed",Enum.Material.Neon)
 table.insert(glowCells,statusLed)
 -- Forward shroud collar + side prongs
 addStatic("Shroud",F(0,0,-.38)*A(0,math.pi/2,0),V(.16,.23,.23),"33414f",Enum.Material.Metal,Enum.PartType.Cylinder)
 addStatic("ShroudRim",F(0,0,-.455)*A(0,math.pi/2,0),V(.036,.245,.245),"1b242e",Enum.Material.Metal,Enum.PartType.Cylinder)
 addStatic("ProngL",F(-.115,-.03,-.50),V(.028,.03,.17),"5c6b78",Enum.Material.Metal)
 addStatic("ProngR",F(.115,-.03,-.50),V(.028,.03,.17),"5c6b78",Enum.Material.Metal)
 -- Rotating tapered conical auger + 3 spiral flutes + glowing emitter core
 addAuger("AugerRing",F(0,0,-.49)*A(0,math.pi/2,0),V(.08,.18,.18),"5a6975",Enum.Material.Metal,Enum.PartType.Cylinder)
 addAuger("AugerTaper1",F(0,0,-.57)*A(0,math.pi/2,0),V(.11,.145,.145),"768694",Enum.Material.Metal,Enum.PartType.Cylinder)
 addAuger("AugerTaper2",F(0,0,-.67)*A(0,math.pi/2,0),V(.11,.108,.108),"8c9ca8",Enum.Material.Metal,Enum.PartType.Cylinder)
 addAuger("AugerTaper3",F(0,0,-.77)*A(0,math.pi/2,0),V(.11,.072,.072),"a0b0bc",Enum.Material.Metal,Enum.PartType.Cylinder)
 addAuger("AugerNose",F(0,0,-.86)*A(0,math.pi/2,0),V(.09,.044,.044),"687784",Enum.Material.Metal,Enum.PartType.Cylinder)
 for fi=0,2 do
  local baseAng=fi*(math.pi*2/3)
  for si=0,2 do
   local zPos=-.52-si*.12
   local rOff=.072-si*.016
   local twist=baseAng+si*.68
   local fluteCF=F(math.cos(twist)*rOff,math.sin(twist)*rOff,zPos)*A(0,0,twist)*A(.48,0,0)
   addAuger("Flute"..fi.."_"..si,fluteCF,V(.036,.018,.125),"d68942",Enum.Material.Metal)
  end
 end
 local emitterCore=addAuger("EmitterCore",F(0,0,-.925),V(.072,.072,.072),"5ff7ee",Enum.Material.Neon,Enum.PartType.Ball)
 table.insert(glowCells,emitterCore)

 local beamPart=Instance.new("Part")
 beamPart.Name="MiningBeam"
 beamPart.Shape=Enum.PartType.Cylinder
 beamPart.Material=Enum.Material.Neon
 beamPart.Color=C("5ff7ee")
 beamPart.Anchored=true beamPart.CanCollide=false beamPart.CanQuery=false beamPart.CanTouch=false beamPart.CastShadow=false

 local sparkPart=Instance.new("Part")
 sparkPart.Name="MiningSpark"
 sparkPart.Shape=Enum.PartType.Ball
 sparkPart.Material=Enum.Material.Neon
 sparkPart.Color=C("ffb95c")
 sparkPart.Size=V(.7,.7,.7)
 sparkPart.Anchored=true sparkPart.CanCollide=false sparkPart.CanQuery=false sparkPart.CanTouch=false sparkPart.CastShadow=false
 local sparkLight=Instance.new("PointLight",sparkPart)
 sparkLight.Color=C("84f5ed") sparkLight.Range=11 sparkLight.Brightness=2.2

 local digRayParams=RaycastParams.new()
 digRayParams.FilterType=Enum.RaycastFilterType.Include
 digRayParams.FilterDescendantsInstances={workspace.Terrain}

 stopDigging=function()
  digging=false
  beamPart.Parent=nil
  sparkPart.Parent=nil
 end

 setEquippedTool=function(tool)
  tool=tool=="HandDrill" and "HandDrill" or "Hands"
  if equippedTool==tool then return end
  equippedTool=tool
  if tool~="HandDrill" then stopDigging() end
  local char=pl.Character
  if char then char:SetAttribute("EquippedTool",tool) end
  updateHotbar()
  if invRefreshTools then invRefreshTools() end
 end

 -- 3. Minimalist Star Citizen Inventory Drawer (620x480)
 local MODULES={
  {"Hull","Stock1"},{"Cockpit","Stock2"},{"Reactor","Stock3"},
  {"Gyro","Stock4"},{"Retro","Stock5"},{"O2 Tank","Stock6"},
  {"Fuel Tank","Stock7"},{"Cargo Pod","Stock8"},{"Mining Drill","Stock9"},
 }
 closeInv=function()
  if not invOpen then return end
  invOpen=false
  invRefreshTools=nil
  if invFrame then invFrame:Destroy() invFrame=nil end
  context:UnbindAction("InventoryPanel")
  prompts.Enabled=not waking
  local char=pl.Character
  local inCraft=char and (char:GetAttribute("Piloting") or char:GetAttribute("Flying"))
  if not menu and not tablet.active() and not wrist.active() and not scope and not inCraft then
   pl.CameraMode=Enum.CameraMode.LockFirstPerson
   input.MouseBehavior=Enum.MouseBehavior.LockCenter
   input.MouseIconEnabled=false
  end
 end

 local function openInv()
  if invOpen then closeInv() return end
  if menu then closeMenu() end
  if lbOpen and closeLb then closeLb() end
  stopDigging()
  invOpen=true
  local hooks={}
  local frame=Instance.new("Frame",gui)
  frame.Name="InventoryDrawer"
  frame.Size=UDim2.fromOffset(620,480)
  frame.AnchorPoint=Vector2.new(.5,.5)
  frame.Position=UDim2.fromScale(.5,.5)
  frame.BackgroundColor3=C("060d14")
  frame.BackgroundTransparency=.20
  frame.BorderSizePixel=0
  corner(frame,4)
  hairline(frame,"84f5ed",.68)
  accentBar(frame,"84f5ed",.1,"top")
  local sc=Instance.new("UIScale",frame)
  local vp=workspace.CurrentCamera.ViewportSize
  sc.Scale=math.min(1.16,vp.X/660,vp.Y/520)
  invFrame=frame
  frame.Destroying:Connect(function()
   for _,h in hooks do h:Disconnect() end
   table.clear(hooks)
  end)

  local title=ui(frame,"ASTER   /   INVENTORY & LOADOUT",24,14,480,36)
  title.BackgroundTransparency=1 title.TextXAlignment=Enum.TextXAlignment.Left
  title.TextColor3=C("84f5ed") title.Font=Enum.Font.GothamBold title.TextSize=15
  local div=Instance.new("Frame",frame)
  div.Size=UDim2.new(1,-48,0,1) div.Position=UDim2.fromOffset(24,54)
  div.BackgroundColor3=C("84f5ed") div.BackgroundTransparency=.78 div.BorderSizePixel=0
  local xBtn=ui(frame,"X",560,16,36,32,closeInv)
  xBtn.Modal=true xBtn.Font=Enum.Font.GothamBold xBtn.TextSize=13
  xBtn.TextColor3=C("dce6ef") xBtn.BackgroundColor3=C("0f1d29") xBtn.BackgroundTransparency=.28
  corner(xBtn,2) hairline(xBtn,"84f5ed",.7)

  local function secHead(txt,x,y,w,align)
   local l=ui(frame,txt,x,y,w,16)
   l.BackgroundTransparency=1 l.Font=Enum.Font.GothamBold l.TextSize=10
   l.TextColor3=C("7f9aad") l.TextXAlignment=align or Enum.TextXAlignment.Left
   return l
  end

  -- Section 1: TOOLS
  secHead("TOOLS",24,66,240)
  local toolCard=Instance.new("Frame",frame)
  toolCard.Position=UDim2.fromOffset(24,84) toolCard.Size=UDim2.fromOffset(572,64)
  toolCard.BackgroundColor3=C("0a1520") toolCard.BackgroundTransparency=.28 toolCard.BorderSizePixel=0
  corner(toolCard,2)
  local tcStroke=hairline(toolCard,"84f5ed",.72)
  local tcBar=accentBar(toolCard,"84f5ed",.15,"left")
  local tName=ui(toolCard,"Hand Mining Drill",18,12,380,22)
  tName.BackgroundTransparency=1 tName.Font=Enum.Font.GothamBold tName.TextSize=14
  tName.TextColor3=C("f2f6fa") tName.TextXAlignment=Enum.TextXAlignment.Left
  local tDesc=ui(toolCard,"18 SU range  •  5.2 SU bore  •  Works on NOVA-9 & outer Aster",18,35,410,18)
  tDesc.BackgroundTransparency=1 tDesc.Font=Enum.Font.GothamMedium tDesc.TextSize=11
  tDesc.TextColor3=C("8fa8b8") tDesc.TextXAlignment=Enum.TextXAlignment.Left
  local eqBtn=ui(toolCard,"EQUIP",446,14,110,36,function()
   setEquippedTool(equippedTool=="HandDrill" and "Hands" or "HandDrill")
  end)
  eqBtn.Modal=true eqBtn.Font=Enum.Font.GothamBold eqBtn.TextSize=12
  corner(eqBtn,2)
  invRefreshTools=function()
   local eq=equippedTool=="HandDrill"
   eqBtn.Text=eq and "UNEQUIP" or "EQUIP"
   glassBtn(eqBtn,eq,"84f5ed","f2f6fa")
   tcStroke.Transparency=eq and .36 or .74
   tcBar.BackgroundColor3=C(eq and "84f5ed" or "4a6170")
   tcBar.BackgroundTransparency=eq and .06 or .45
  end
  invRefreshTools()

  -- Section 2: RESOURCES
  secHead("RESOURCES",24,162,240)
  local resources={
   {"ORE","kg","Ore","84f5ed"},
   {"COFFEE","kg","Coffee","ffb971"},
   {"CREDITS","SC","Credits","66e896"},
   {"BANK","SC","Bank","9cb8ff"},
  }
  for i,r in resources do
   local tile=Instance.new("Frame",frame)
   tile.Position=UDim2.fromOffset(24+(i-1)*145,180)
   tile.Size=UDim2.fromOffset(137,66)
   tile.BackgroundColor3=C("0a1520") tile.BackgroundTransparency=.30 tile.BorderSizePixel=0
   corner(tile,2) hairline(tile,r[4],.76) accentBar(tile,r[4],.18,"top")
   local lbl=ui(tile,r[1].."  ("..r[2]..")",12,11,113,16)
   lbl.BackgroundTransparency=1 lbl.Font=Enum.Font.GothamBold lbl.TextSize=10
   lbl.TextColor3=C("8fa8b8") lbl.TextXAlignment=Enum.TextXAlignment.Left
   local val=ui(tile,"0",12,29,113,28)
   val.BackgroundTransparency=1 val.Font=Enum.Font.GothamBold val.TextSize=20
   val.TextColor3=C("f2f6fa") val.TextXAlignment=Enum.TextXAlignment.Left
   local function sync() val.Text=fmtVal(pl:GetAttribute(r[3]) or 0) end
   sync()
   table.insert(hooks,pl:GetAttributeChangedSignal(r[3]):Connect(sync))
  end

  -- Section 3: SHIPYARD MODULES (3x3 Stock1..Stock9 + Companion Bots)
  secHead("SHIPYARD MODULES",24,260,260)
  local botReadout=secHead("COMPANION BOTS   0 / 3",356,260,240,Enum.TextXAlignment.Right)
  botReadout.TextColor3=C("9ab8c9")
  local function syncBots()
   local n=tonumber(pl:GetAttribute("CompanionBots")) or 0
   botReadout.Text=string.format("COMPANION BOTS   %d / 3",n)
   botReadout.TextColor3=C(n>0 and "84f5ed" or "7f9aad")
  end
  syncBots()
  table.insert(hooks,pl:GetAttributeChangedSignal("CompanionBots"):Connect(syncBots))

  for i,mod in ipairs(MODULES) do
   local col=(i-1)%3
   local row=math.floor((i-1)/3)
   local tile=Instance.new("Frame",frame)
   tile.Position=UDim2.fromOffset(24+col*193,280+row*56)
   tile.Size=UDim2.fromOffset(186,48)
   tile.BackgroundColor3=C("0a1520") tile.BackgroundTransparency=.32 tile.BorderSizePixel=0
   corner(tile,2)
   local st=hairline(tile,"84f5ed",.80)
   local mName=ui(tile,mod[1],14,0,126,48)
   mName.BackgroundTransparency=1 mName.Font=Enum.Font.GothamMedium mName.TextSize=12
   mName.TextColor3=C("dce6ef") mName.TextXAlignment=Enum.TextXAlignment.Left
   local mCount=ui(tile,"0",134,0,38,48)
   mCount.BackgroundTransparency=1 mCount.Font=Enum.Font.GothamBold mCount.TextSize=15
   mCount.TextXAlignment=Enum.TextXAlignment.Right
   local function syncMod()
    local n=tonumber(pl:GetAttribute(mod[2])) or 0
    mCount.Text=tostring(n)
    mCount.TextColor3=C(n>0 and "84f5ed" or "5c7282")
    st.Transparency=n>0 and .62 or .84
   end
   syncMod()
   table.insert(hooks,pl:GetAttributeChangedSignal(mod[2]):Connect(syncMod))
  end

  local footer=ui(frame,"I / X CLOSE   •   [1] HANDS   •   [2] HAND DRILL   •   LMB MINE TERRAIN",24,450,572,18)
  footer.BackgroundTransparency=1 footer.Font=Enum.Font.GothamMedium footer.TextSize=10
  footer.TextColor3=C("6a8394")

  prompts.Enabled=false
  freeze("InventoryPanel")
  pl.CameraMode=Enum.CameraMode.Classic
  input.MouseBehavior=Enum.MouseBehavior.Default
  input.MouseIconEnabled=true
 end

 gui:GetAttributeChangedSignal("_InvToggleReq"):Connect(function()
  if invOpen then closeInv() elseif isOnFootHud() and prompts.Enabled then openInv() end
 end)

 context:BindActionAtPriority("AsterInvKey",function(_,state)
  if state~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
  if input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
  local char=pl.Character
  if char and char:GetAttribute("Piloting") then return Enum.ContextActionResult.Pass end
  if invOpen then
   closeInv()
   return Enum.ContextActionResult.Sink
  end
  if isOnFootHud() and prompts.Enabled and not pl:GetAttribute("CommsOpen") then
   openInv()
   return Enum.ContextActionResult.Sink
  end
  return Enum.ContextActionResult.Pass
 end,false,4000,Enum.KeyCode.I)

 -- 3b. Custom Star Citizen Citizen Roster / Leaderboard (non-blocking Tab overlay)
 lbFrame=Instance.new("Frame",gui)
 lbFrame.Name="Leaderboard"
 lbFrame.AnchorPoint=Vector2.new(.5,0)
 lbFrame.Position=UDim2.new(.5,0,0,56)
 lbFrame.Size=UDim2.fromOffset(680,0)
 lbFrame.AutomaticSize=Enum.AutomaticSize.Y
 lbFrame.BackgroundColor3=C("060d14")
 lbFrame.BackgroundTransparency=.16
 lbFrame.BorderSizePixel=0
 lbFrame.Visible=false
 lbFrame.ZIndex=12
 corner(lbFrame,4)
 hairline(lbFrame,"84f5ed",.56)
 local lbTopBar=accentBar(lbFrame,"84f5ed",.08,"top")
 lbTopBar.ZIndex=14
 local lbScale=Instance.new("UIScale",lbFrame)
 local function updateLbScale()
  local cam=workspace.CurrentCamera
  local vx=cam and cam.ViewportSize.X or 1280
  lbScale.Scale=math.clamp(math.min(1,vx/720),.45,1)
 end
 updateLbScale()

 local lbBody=Instance.new("Frame",lbFrame)
 lbBody.BackgroundTransparency=1
 lbBody.Size=UDim2.new(1,0,0,0)
 lbBody.AutomaticSize=Enum.AutomaticSize.Y
 lbBody.ZIndex=13
 local lbBodyLayout=Instance.new("UIListLayout",lbBody)
 lbBodyLayout.FillDirection=Enum.FillDirection.Vertical
 lbBodyLayout.HorizontalAlignment=Enum.HorizontalAlignment.Center
 lbBodyLayout.SortOrder=Enum.SortOrder.LayoutOrder
 lbBodyLayout.Padding=UDim.new(0,0)

 -- Header bar (44px)
 local lbHead=Instance.new("Frame",lbBody)
 lbHead.LayoutOrder=1
 lbHead.BackgroundTransparency=1
 lbHead.Size=UDim2.new(1,-24,0,44)
 lbHead.ZIndex=13
 local lbTitle=Instance.new("TextLabel",lbHead)
 lbTitle.BackgroundTransparency=1
 lbTitle.Size=UDim2.new(.6,0,1,0)
 lbTitle.Position=UDim2.fromOffset(4,0)
 lbTitle.Font=Enum.Font.GothamBold
 lbTitle.TextSize=13
 lbTitle.TextColor3=C("84f5ed")
 lbTitle.TextXAlignment=Enum.TextXAlignment.Left
 lbTitle.Text="ASTER HEIGHTS   /   CITIZEN ROSTER"
 lbTitle.ZIndex=13
 lbOnline=Instance.new("TextLabel",lbHead)
 lbOnline.BackgroundTransparency=1
 lbOnline.Size=UDim2.new(.4,-4,1,0)
 lbOnline.Position=UDim2.new(.6,0,0,0)
 lbOnline.Font=Enum.Font.GothamBold
 lbOnline.TextSize=10
 lbOnline.TextColor3=C("7fa0b5")
 lbOnline.TextXAlignment=Enum.TextXAlignment.Right
 lbOnline.Text="1 ONLINE   •   TAB CLOSE"
 lbOnline.ZIndex=13

 -- Divider 1
 local lbDiv1=Instance.new("Frame",lbBody)
 lbDiv1.LayoutOrder=2
 lbDiv1.Size=UDim2.new(1,-24,0,1)
 lbDiv1.BackgroundColor3=C("84f5ed")
 lbDiv1.BackgroundTransparency=.78
 lbDiv1.BorderSizePixel=0
 lbDiv1.ZIndex=13

 -- Column header row (26px)
 local lbCols=Instance.new("Frame",lbBody)
 lbCols.LayoutOrder=3
 lbCols.BackgroundTransparency=1
 lbCols.Size=UDim2.new(1,-24,0,26)
 lbCols.ZIndex=13
 local function mkColLabel(parent,txt,x,w,align)
  local l=Instance.new("TextLabel",parent)
  l.BackgroundTransparency=1
  l.Position=UDim2.fromOffset(x,0)
  l.Size=UDim2.fromOffset(w,26)
  l.Font=Enum.Font.GothamBold
  l.TextSize=10
  l.TextColor3=C("6f8ea1")
  l.TextXAlignment=align or Enum.TextXAlignment.Left
  l.Text=txt
  l.ZIndex=13
  return l
 end
 mkColLabel(lbCols,"#",4,32)
 mkColLabel(lbCols,"CITIZEN",36,240)
 mkColLabel(lbCols,"SECTOR",276,175)
 mkColLabel(lbCols,"ORE",451,85,Enum.TextXAlignment.Right)
 mkColLabel(lbCols,"NET WORTH",536,116,Enum.TextXAlignment.Right)

 -- Scrollable rows container
 lbRows=Instance.new("ScrollingFrame",lbBody)
 lbRows.LayoutOrder=4
 lbRows.Size=UDim2.new(1,-24,0,0)
 lbRows.AutomaticSize=Enum.AutomaticSize.Y
 lbRows.CanvasSize=UDim2.new(0,0,0,0)
 lbRows.AutomaticCanvasSize=Enum.AutomaticSize.Y
 lbRows.ScrollBarThickness=3
 lbRows.ScrollBarImageColor3=C("84f5ed")
 lbRows.BackgroundTransparency=1
 lbRows.BorderSizePixel=0
 lbRows.ZIndex=13
 local lbConstraint=Instance.new("UISizeConstraint",lbRows)
 lbConstraint.MaxSize=Vector2.new(999,340)
 local lbRowsLayout=Instance.new("UIListLayout",lbRows)
 lbRowsLayout.FillDirection=Enum.FillDirection.Vertical
 lbRowsLayout.SortOrder=Enum.SortOrder.LayoutOrder
 lbRowsLayout.Padding=UDim.new(0,4)
 local lbRowsPad=Instance.new("UIPadding",lbRows)
 lbRowsPad.PaddingBottom=UDim.new(0,6)

 -- Divider 2
 local lbDiv2=Instance.new("Frame",lbBody)
 lbDiv2.LayoutOrder=5
 lbDiv2.Size=UDim2.new(1,-24,0,1)
 lbDiv2.BackgroundColor3=C("84f5ed")
 lbDiv2.BackgroundTransparency=.78
 lbDiv2.BorderSizePixel=0
 lbDiv2.ZIndex=13

 -- Footer bar (34px)
 local lbFoot=Instance.new("Frame",lbBody)
 lbFoot.LayoutOrder=6
 lbFoot.BackgroundTransparency=1
 lbFoot.Size=UDim2.new(1,-24,0,34)
 lbFoot.ZIndex=13
 lbFooter=Instance.new("TextLabel",lbFoot)
 lbFooter.BackgroundTransparency=1
 lbFooter.Position=UDim2.fromOffset(4,0)
 lbFooter.Size=UDim2.new(.62,0,1,0)
 lbFooter.Font=Enum.Font.GothamMedium
 lbFooter.TextSize=10
 lbFooter.TextColor3=C("8fa8b8")
 lbFooter.TextXAlignment=Enum.TextXAlignment.Left
 lbFooter.Text=""
 lbFooter.ZIndex=13
 local lbFootHint=Instance.new("TextLabel",lbFoot)
 lbFootHint.BackgroundTransparency=1
 lbFootHint.Position=UDim2.new(.62,0,0,0)
 lbFootHint.Size=UDim2.new(.38,-4,1,0)
 lbFootHint.Font=Enum.Font.GothamBold
 lbFootHint.TextSize=10
 lbFootHint.TextColor3=C("6a8394")
 lbFootHint.TextXAlignment=Enum.TextXAlignment.Right
 lbFootHint.Text="[I] INVENTORY   •   [K] WRIST LINK"
 lbFootHint.ZIndex=13

 refreshLb=function()
  if not lbRows then return end
  for _,ch in lbRows:GetChildren() do
   if ch:IsA("Frame") then ch:Destroy() end
  end
  local list={}
  for _,p in game.Players:GetPlayers() do
   local credits=tonumber(p:GetAttribute("Credits")) or 0
   local bank=tonumber(p:GetAttribute("Bank")) or 0
   local ore=tonumber(p:GetAttribute("Ore")) or 0
   table.insert(list,{
    p=p,
    credits=credits,
    bank=bank,
    wealth=credits+bank,
    ore=ore,
    name=p.Name,
   })
  end
  table.sort(list,function(a,b)
   if a.wealth~=b.wealth then return a.wealth>b.wealth end
   if a.ore~=b.ore then return a.ore>b.ore end
   return a.name<b.name
  end)
  lbOnline.Text=string.format("%d ONLINE   •   TAB CLOSE",#list)
  lbFooter.Text=string.format("CASH %s SC   •   BANK %s SC   •   COFFEE %s kg",
   fmtVal(pl:GetAttribute("Credits") or 0),
   fmtVal(pl:GetAttribute("Bank") or 0),
   fmtVal(pl:GetAttribute("Coffee") or 0))
  for i,entry in ipairs(list) do
   local p=entry.p
   local isMe=(p==pl)
   local char=p.Character
   local root=char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
   local isFlying=char~=nil and (char:GetAttribute("Piloting")==true or char:GetAttribute("Flying")==true)
   local onPlanet=root~=nil and (root.Position-P_CENTER).Magnitude<P_SOI
   local row=Instance.new("Frame",lbRows)
   row.LayoutOrder=i
   row.Size=UDim2.new(1,0,0,36)
   row.BackgroundColor3=isMe and C("12273a") or C("0c1a27")
   row.BackgroundTransparency=isMe and .22 or .34
   row.BorderSizePixel=0
   row.ZIndex=13
   corner(row,2)
   hairline(row,isMe and "84f5ed" or "4a6b82",isMe and .42 or .76)
   if isMe then
    local meBar=accentBar(row,"84f5ed",.06,"left")
    meBar.ZIndex=14
   end

   local rankCol=i==1 and "ffb971" or i==2 and "84f5ed" or i==3 and "d4a276" or "8fa8b8"
   local rankLbl=Instance.new("TextLabel",row)
   rankLbl.BackgroundTransparency=1
   rankLbl.Position=UDim2.fromOffset(4,0)
   rankLbl.Size=UDim2.fromOffset(32,36)
   rankLbl.Font=Enum.Font.GothamBold
   rankLbl.TextSize=11
   rankLbl.TextColor3=C(rankCol)
   rankLbl.TextXAlignment=Enum.TextXAlignment.Left
   rankLbl.Text=string.format("#%02d",i)
   rankLbl.ZIndex=14

   local nameCell=Instance.new("Frame",row)
   nameCell.BackgroundTransparency=1
   nameCell.Position=UDim2.fromOffset(36,0)
   nameCell.Size=UDim2.fromOffset(240,36)
   nameCell.ClipsDescendants=true
   nameCell.ZIndex=14
   local nameLayout=Instance.new("UIListLayout",nameCell)
   nameLayout.FillDirection=Enum.FillDirection.Horizontal
   nameLayout.VerticalAlignment=Enum.VerticalAlignment.Center
   nameLayout.SortOrder=Enum.SortOrder.LayoutOrder
   nameLayout.Padding=UDim.new(0,6)

   local dot=Instance.new("Frame",nameCell)
   dot.LayoutOrder=1
   dot.Size=UDim2.fromOffset(6,6)
   dot.BorderSizePixel=0
   dot.BackgroundColor3=C(isFlying and "84f5ed" or onPlanet and "ffb971" or "66e896")
   dot.ZIndex=14
   corner(dot,3)

   local dName=Instance.new("TextLabel",nameCell)
   dName.LayoutOrder=2
   dName.BackgroundTransparency=1
   dName.Size=UDim2.fromOffset(0,36)
   dName.AutomaticSize=Enum.AutomaticSize.X
   dName.Font=Enum.Font.GothamBold
   dName.TextSize=12
   dName.TextColor3=C("f2f6fa")
   dName.TextXAlignment=Enum.TextXAlignment.Left
   dName.Text=p.DisplayName
   dName.ZIndex=14

   if p.DisplayName~=p.Name then
    local handle=Instance.new("TextLabel",nameCell)
    handle.LayoutOrder=3
    handle.BackgroundTransparency=1
    handle.Size=UDim2.fromOffset(0,36)
    handle.AutomaticSize=Enum.AutomaticSize.X
    handle.Font=Enum.Font.GothamMedium
    handle.TextSize=10
    handle.TextColor3=C("7690a3")
    handle.Text="@"..p.Name
    handle.ZIndex=14
   end

   if p:GetAttribute("Developer") then
    local pill=Instance.new("TextLabel",nameCell)
    pill.LayoutOrder=4
    pill.BackgroundColor3=C("2c2012")
    pill.BackgroundTransparency=.15
    pill.BorderSizePixel=0
    pill.Size=UDim2.fromOffset(36,16)
    pill.Font=Enum.Font.GothamBold
    pill.TextSize=9
    pill.TextColor3=C("ffb971")
    pill.Text="DEV"
    pill.ZIndex=14
    corner(pill,2)
    hairline(pill,"ffb971",.52)
   end

   local sectorTxt="CHECK-IN"
   if root then
    if onPlanet then
     sectorTxt="NOVA-9"
    elseif (root.Position-V(0,1600,0)).Magnitude>950 then
     sectorTxt="DEEP SPACE"
    else
     sectorTxt=string.upper(tostring(wrist.location(root.Position)))
    end
   end
   local secLbl=Instance.new("TextLabel",row)
   secLbl.BackgroundTransparency=1
   secLbl.Position=UDim2.fromOffset(276,0)
   secLbl.Size=UDim2.fromOffset(175,36)
   secLbl.Font=Enum.Font.GothamMedium
   secLbl.TextSize=11
   secLbl.TextColor3=C(isFlying and "84f5ed" or onPlanet and "ffb971" or "9fb6c7")
   secLbl.TextXAlignment=Enum.TextXAlignment.Left
   secLbl.TextTruncate=Enum.TextTruncate.AtEnd
   secLbl.Text=sectorTxt
   secLbl.ZIndex=14

   local oreLbl=Instance.new("TextLabel",row)
   oreLbl.BackgroundTransparency=1
   oreLbl.Position=UDim2.fromOffset(451,0)
   oreLbl.Size=UDim2.fromOffset(85,36)
   oreLbl.Font=Enum.Font.GothamMedium
   oreLbl.TextSize=11
   oreLbl.TextColor3=C("8ef0b8")
   oreLbl.TextXAlignment=Enum.TextXAlignment.Right
   oreLbl.Text=fmtVal(entry.ore).." kg"
   oreLbl.ZIndex=14

   local wealthLbl=Instance.new("TextLabel",row)
   wealthLbl.BackgroundTransparency=1
   wealthLbl.Position=UDim2.fromOffset(536,0)
   wealthLbl.Size=UDim2.fromOffset(116,36)
   wealthLbl.Font=Enum.Font.GothamBold
   wealthLbl.TextSize=12
   wealthLbl.TextColor3=C("f2f6fa")
   wealthLbl.TextXAlignment=Enum.TextXAlignment.Right
   wealthLbl.Text=fmtVal(entry.wealth).." SC"
   wealthLbl.ZIndex=14
  end
 end

 closeLb=function()
  lbOpen=false
  if lbFrame then lbFrame.Visible=false end
 end
 openLb=function()
  if invOpen and closeInv then closeInv() end
  updateLbScale()
  lbOpen=true
  refreshLb()
  lbFrame.Visible=true
 end

 context:BindActionAtPriority("AsterLeaderboardTab",function(_,state)
  if state~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
  if input:GetFocusedTextBox() or waking then return Enum.ContextActionResult.Pass end
  if lbOpen then
   closeLb()
  else
   openLb()
  end
  return Enum.ContextActionResult.Sink
 end,false,4000,Enum.KeyCode.Tab)

 game.Players.PlayerAdded:Connect(function()
  if lbOpen then task.defer(refreshLb) end
 end)
 game.Players.PlayerRemoving:Connect(function()
  if lbOpen then task.defer(refreshLb) end
 end)
 task.spawn(function()
  while true do
   task.wait(.5)
   if lbOpen then refreshLb() end
  end
 end)

 -- 4. Zero-G EVA Jetpack Controller
 local evaHud=Instance.new("Frame",gui)
 evaHud.Name="EVAHud"
 evaHud.AnchorPoint=Vector2.new(.5,0)
 evaHud.Position=UDim2.new(.5,0,0,18)
 evaHud.Size=UDim2.fromOffset(0,30)
 evaHud.AutomaticSize=Enum.AutomaticSize.X
 evaHud.BackgroundColor3=C("060d14")
 evaHud.BackgroundTransparency=.28
 evaHud.BorderSizePixel=0
 evaHud.Visible=false
 corner(evaHud,2)
 hairline(evaHud,"84f5ed",.66)
 accentBar(evaHud,"84f5ed",.12,"left")
 local evaLbl=Instance.new("TextLabel",evaHud)
 evaLbl.BackgroundTransparency=1
 evaLbl.Size=UDim2.fromOffset(0,30)
 evaLbl.AutomaticSize=Enum.AutomaticSize.X
 evaLbl.Font=Enum.Font.GothamBold
 evaLbl.TextSize=11
 evaLbl.TextColor3=C("d8f2f5")
 evaLbl.Text="ZERO-G EVA   •   WASD + SPACE/CTRL   •   SHIFT BOOST   •   F BOARD SHIP"
 local evaPad=Instance.new("UIPadding",evaLbl)
 evaPad.PaddingLeft=UDim.new(0,14) evaPad.PaddingRight=UDim.new(0,14)

 local evaAtt,evaForce,evaAlign,evaChar,evaHum
 exitEVA=function()
  if not evaActive then return end
  evaActive=false
  evaHud.Visible=false
  if evaForce then evaForce:Destroy() evaForce=nil end
  if evaAlign then evaAlign:Destroy() evaAlign=nil end
  if evaAtt then evaAtt:Destroy() evaAtt=nil end
  if evaHum and evaHum.Parent then
   evaHum.PlatformStand=false
   evaHum.AutoRotate=true
   evaHum:SetStateEnabled(Enum.HumanoidStateType.FallingDown,true)
   evaHum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,true)
  end
  evaChar=nil evaHum=nil
  signal:FireServer("EVAState",false)
 end

 run:BindToRenderStep("AsterEVA",Enum.RenderPriority.Camera.Value-1,function(dt)
  dt=math.clamp(dt,0,.1)
  local char=pl.Character
  local root=char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  if evaActive and char~=evaChar then exitEVA() end
  local outAster=root~=nil and (root.Position-V(0,1600,0)).Magnitude>950
  local outPlanet=root~=nil and (root.Position-P_CENTER).Magnitude>=P_SOI
  local want=char~=nil and root~=nil and hum~=nil and hum.Health>0
   and not char:GetAttribute("Flying") and not char:GetAttribute("Piloting")
   and not noclip and not waking and not scope
   and outAster and outPlanet
  if not want then
   if evaActive then exitEVA() end
   return
  end
  if not evaActive then
   if planetActive then exitPlanet(false) end
   evaActive=true
   evaChar=char
   evaHum=hum
   hum.PlatformStand=true
   hum.AutoRotate=false
   hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown,false)
   hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,false)
   evaAtt=Instance.new("Attachment")
   evaAtt.Name="EVAGravAtt"
   evaAtt.Parent=root
   evaForce=Instance.new("VectorForce")
   evaForce.Name="EVAGravForce"
   evaForce.Attachment0=evaAtt
   evaForce.ApplyAtCenterOfMass=true
   evaForce.RelativeTo=Enum.ActuatorRelativeTo.World
   evaForce.Force=V(0,math.max(1,root.AssemblyMass)*workspace.Gravity,0)
   evaForce.Parent=root
   evaAlign=Instance.new("AlignOrientation")
   evaAlign.Name="EVAAlign"
   evaAlign.Mode=Enum.OrientationAlignmentMode.OneAttachment
   evaAlign.Attachment0=evaAtt
   evaAlign.MaxTorque=1e6
   evaAlign.Responsiveness=18
   evaAlign.RigidityEnabled=false
   evaAlign.Parent=root
   signal:FireServer("EVAState",true)
   evaHud.Visible=true
  end
  evaForce.Force=V(0,math.max(1,root.AssemblyMass)*workspace.Gravity,0)
  local cam=workspace.CurrentCamera
  local lookFlat=V(cam.CFrame.LookVector.X,0,cam.CFrame.LookVector.Z)
  if lookFlat.Magnitude>1e-3 then
   evaAlign.CFrame=CFrame.lookAt(V(),lookFlat.Unit,V(0,1,0))
  end
  local modalOpen=menu~=nil or invOpen or tablet.active() or wrist.active() or pl:GetAttribute("CommsOpen")==true
  local typing=input:GetFocusedTextBox()~=nil
  local curVel=root.AssemblyLinearVelocity
  if not modalOpen and not typing then
   local move=V()
   if input:IsKeyDown(Enum.KeyCode.W) then move+=cam.CFrame.LookVector end
   if input:IsKeyDown(Enum.KeyCode.S) then move-=cam.CFrame.LookVector end
   if input:IsKeyDown(Enum.KeyCode.D) then move+=cam.CFrame.RightVector end
   if input:IsKeyDown(Enum.KeyCode.A) then move-=cam.CFrame.RightVector end
   if input:IsKeyDown(Enum.KeyCode.Space) then move+=V(0,1,0) end
   if input:IsKeyDown(Enum.KeyCode.LeftControl) then move-=V(0,1,0) end
   if move.Magnitude>1e-4 then
    local maxSpd=input:IsKeyDown(Enum.KeyCode.LeftShift) and 42 or 22
    local targetVel=move.Unit*maxSpd
    root.AssemblyLinearVelocity=curVel:Lerp(targetVel,1-math.exp(-5.5*dt))
   else
    local nextVel=curVel*math.exp(-3.5*dt)
    root.AssemblyLinearVelocity=nextVel.Magnitude<.05 and V() or nextVel
   end
  else
   local nextVel=curVel*math.exp(-3.5*dt)
   root.AssemblyLinearVelocity=nextVel.Magnitude<.05 and V() or nextVel
  end
  evaHud.Visible=not modalOpen and not waking and not scope
 end)

 -- 5. Hotbar + Hand Drill Render Loop
 local augerAngle,drillKick=0,0
 local swayT=0
 run:BindToRenderStep("AsterHandDrill",Enum.RenderPriority.Camera.Value+18,function(dt)
  dt=math.clamp(dt,0,.1)
  local showHud=isOnFootHud()
  hotbar.Visible=showHud
  if showHud and os.clock()<oreFlashUntil+.08 then updateHotbar() end

  local showDrill=isDrillVisible()
  if not showDrill then
   if drillModel.Parent then drillModel.Parent=nil end
   if digging or beamPart.Parent or sparkPart.Parent then stopDigging() end
   return
  end
  if digging and not input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
   digging=false
  end

  local cam=workspace.CurrentCamera
  if drillModel.Parent~=workspace then drillModel.Parent=workspace end
  swayT+=dt
  local char=pl.Character
  local root=char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
  local spd=root and math.min(root.AssemblyLinearVelocity.Magnitude/16,1.4) or 0
  local idleX=math.sin(swayT*1.6)*.014+math.sin(swayT*7.2)*.018*spd
  local idleY=math.cos(swayT*2.2)*.016+math.abs(math.cos(swayT*7.2))*.016*spd

  local jitter=digging and V((math.random()-.5)*.024,(math.random()-.5)*.024,(math.random()-.5)*.016) or V()
  drillKick+=((digging and .055 or 0)-drillKick)*(1-math.exp(-16*dt))
  augerAngle+=dt*(digging and 26 or 1.4)

  local baseCF=cam.CFrame*F(.62+idleX+jitter.X,-.44+idleY+jitter.Y,-1.10+drillKick+jitter.Z)*A(.02+(digging and .025 or 0),-.06,.02)
  local spinCF=A(0,0,augerAngle)
  for _,item in staticParts do
   item.part.CFrame=baseCF*item.cf
  end
  for _,item in augerGroup do
   item.part.CFrame=baseCF*spinCF*item.cf
  end

  local pulse=.5+.5*math.sin(swayT*(digging and 22 or 3.5))
  local glowCol=digging and C("4cf5e8"):Lerp(C("ffb95c"),.42+.35*pulse) or C("4cf5e8"):Lerp(C("84f5ed"),pulse*.35)
  for _,gp in glowCells do gp.Color=glowCol end

  if digging then
   local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*18,digRayParams)
   if hit then
    local tipPos=emitterCore.Position
    local hitPos=hit.Position
    local delta=hitPos-tipPos
    local dist=delta.Magnitude
    if dist>.05 then
     local mid=tipPos+delta*.5
     local thick=.085+.04*pulse
     beamPart.Size=V(dist,thick,thick)
     beamPart.Color=glowCol
     beamPart.CFrame=CFrame.lookAt(mid,hitPos)*A(0,math.pi/2,0)
     beamPart.Parent=workspace
    else
     beamPart.Parent=nil
    end
    local sSize=.58+.42*pulse
    sparkPart.Size=V(sSize,sSize,sSize)
    sparkPart.Color=C("ffb95c"):Lerp(C("84f5ed"),pulse*.5)
    sparkPart.Position=hitPos
    sparkLight.Color=sparkPart.Color
    sparkPart.Parent=workspace

    local now=os.clock()
    if now-lastDigAt>=.28 then
     lastDigAt=now
     signal:FireServer("Dig",hitPos)
     if acoustics and acoustics.voice then
      acoustics.voice(nil,"tone",.09,1.82+math.random()*.28,.08)
      acoustics.voice(nil,"thud",.065,1.42,.07)
     end
    end
   else
    beamPart.Parent=nil
    sparkPart.Parent=nil
   end
  else
   beamPart.Parent=nil
   sparkPart.Parent=nil
  end
 end)
end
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
 if stopDigging then stopDigging() end
 if closeInv then closeInv() end
 if closeLb then closeLb() end
 if exitEVA then exitEVA() end
 equippedTool="Hands"
 char:SetAttribute("EquippedTool","Hands")
 if updateHotbar then updateHotbar() end
 char:GetAttributeChangedSignal("Piloting"):Connect(function()
  if char:GetAttribute("Piloting") then
   if stopDigging then stopDigging() end
   if closeInv then closeInv() end
   if exitEVA then exitEVA() end
  end
 end)
 char:GetAttributeChangedSignal("Flying"):Connect(function()
  if char:GetAttribute("Flying") then
   if stopDigging then stopDigging() end
   if closeInv then closeInv() end
   if exitEVA then exitEVA() end
  end
 end)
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
