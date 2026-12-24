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
local oreFlashUntil,oreFlashText,pickSwingQueued=0,nil,false
local vState={third=false,invGen=0}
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
local function spawnWeaponFire(wpnType,muzzlePos,hitPos,hitNormal,damage)
 if typeof(muzzlePos)~="Vector3" or typeof(hitPos)~="Vector3" then return end
 local delta=hitPos-muzzlePos
 local dist=delta.Magnitude
 if dist<.05 then return end
 local dir=delta/dist
 local normal=(typeof(hitNormal)=="Vector3" and hitNormal.Magnitude>1e-3) and hitNormal.Unit or (-dir)
 local wt=tostring(wpnType or "laser")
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
 local function mkSoundAt(pos,life)
  local p=Instance.new("Part")
  p.Size=V(.2,.2,.2)
  p.Transparency=1
  p.Anchored=true
  p.CanCollide=false
  p.CanQuery=false
  p.CanTouch=false
  p.Position=pos
  p.Parent=workspace
  debris:AddItem(p,life or 1.2)
  return p
 end
 local cam=workspace.CurrentCamera
 local camPos=cam and cam.CFrame.Position
 local canHear=acoustics and acoustics.voice and camPos and (camPos-hitPos).Magnitude<460
 local mid=muzzlePos+delta*.5
 local beamCF=CFrame.lookAt(mid,hitPos)*CFrame.Angles(0,math.pi/2,0)
 if wt=="gatling" then
  local len=math.min(dist,24)
  local bolt=mkFx(Enum.PartType.Block,V(.18,.18,len),"ffbb44",.05)
  local travel=math.clamp(dist/520,.04,.18)
  bolt.CFrame=CFrame.lookAt(muzzlePos+dir*(len*.5),hitPos)
  tweenService:Create(bolt,TweenInfo.new(travel,Enum.EasingStyle.Linear),{
   CFrame=CFrame.lookAt(hitPos-dir*(len*.5),hitPos+dir),
   Transparency=.85,
  }):Play()
  debris:AddItem(bolt,travel+.05)
  local mFlash=mkFx(Enum.PartType.Ball,V(.85,.85,.85),"ffd888",.1)
  mFlash.Position=muzzlePos
  tweenService:Create(mFlash,TweenInfo.new(.06,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(.1,.1,.1),Transparency=1}):Play()
  debris:AddItem(mFlash,.1)
  local spark=mkFx(Enum.PartType.Ball,V(.6,.6,.6),"ffbb44",.05)
  spark.Position=hitPos
  tweenService:Create(spark,TweenInfo.new(.12,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(2.4,2.4,2.4),Transparency=1}):Play()
  debris:AddItem(spark,.16)
  for i=1,2 do
   local sDir=(normal+V(math.random()-.5,math.random()-.5,math.random()-.5)*.9)
   sDir=sDir.Magnitude>1e-3 and sDir.Unit or normal
   local sp=mkFx(Enum.PartType.Block,V(.09,.09,1.2),"ffe6a8",0)
   sp.CFrame=CFrame.lookAt(hitPos+sDir*.4,hitPos+sDir*2)
   tweenService:Create(sp,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
    CFrame=CFrame.lookAt(hitPos+sDir*4.2,hitPos+sDir*6),
    Size=V(0,0,0),
    Transparency=1,
   }):Play()
   debris:AddItem(sp,.22)
  end
  if canHear then
   local sp=mkSoundAt(muzzlePos,.35)
   acoustics.voice(sp,"click",.26,1.62+math.random()*.22,.09,260)
   acoustics.voice(sp,"thud",.20,1.32+math.random()*.18,.1,260)
  end
 elseif wt=="autocannon" then
  local len=math.min(dist,32)
  local travel=math.clamp(dist/400,.05,.24)
  local outer=mkFx(Enum.PartType.Block,V(.42,.42,len),"ff9c38",.08)
  outer.CFrame=CFrame.lookAt(muzzlePos+dir*(len*.5),hitPos)
  tweenService:Create(outer,TweenInfo.new(travel,Enum.EasingStyle.Linear),{
   CFrame=CFrame.lookAt(hitPos-dir*(len*.5),hitPos+dir),
   Transparency=.85,
  }):Play()
  debris:AddItem(outer,travel+.06)
  local inner=mkFx(Enum.PartType.Block,V(.18,.18,len*.92),"ffe8b0",0)
  inner.CFrame=outer.CFrame
  tweenService:Create(inner,TweenInfo.new(travel,Enum.EasingStyle.Linear),{
   CFrame=CFrame.lookAt(hitPos-dir*(len*.5),hitPos+dir),
   Transparency=1,
  }):Play()
  debris:AddItem(inner,travel+.05)
  local flash=mkFx(Enum.PartType.Ball,V(.9,.9,.9),"fff2cc",0)
  flash.Position=hitPos
  local fl=Instance.new("PointLight",flash)
  fl.Color=C("ff9c38") fl.Range=22 fl.Brightness=6
  tweenService:Create(flash,TweenInfo.new(.14,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(3.8,3.8,3.8),Transparency=1}):Play()
  tweenService:Create(fl,TweenInfo.new(.14,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Brightness=0}):Play()
  debris:AddItem(flash,.18)
  local puff=mkFx(Enum.PartType.Ball,V(1.2,1.2,1.2),"ff9c38",.16)
  puff.Position=hitPos
  tweenService:Create(puff,TweenInfo.new(.28,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(6.8,6.8,6.8),Color=C("9e3818"),Transparency=1}):Play()
  debris:AddItem(puff,.34)
  if canHear then
   local sp=mkSoundAt(hitPos,.65)
   acoustics.voice(sp,"thud",.44,.82+math.random()*.08,.22,340)
   acoustics.voice(sp,"bang",.26,1.42+math.random()*.12,.2,340)
  end
 elseif wt=="railgun" then
  local core=mkFx(Enum.PartType.Cylinder,V(dist,.38,.38),"d8ffff",0)
  core.CFrame=beamCF
  tweenService:Create(core,TweenInfo.new(.36,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(dist,.02,.02),Transparency=1}):Play()
  debris:AddItem(core,.42)
  local halo=mkFx(Enum.PartType.Cylinder,V(dist,1.15,1.15),"4df5ff",.42)
  halo.CFrame=beamCF
  tweenService:Create(halo,TweenInfo.new(.42,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(dist,2.2,2.2),Transparency=1}):Play()
  debris:AddItem(halo,.48)
  local mOrb=mkFx(Enum.PartType.Ball,V(2.2,2.2,2.2),"d8ffff",.05)
  mOrb.Position=muzzlePos
  tweenService:Create(mOrb,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(7,7,7),Transparency=1}):Play()
  debris:AddItem(mOrb,.22)
  local iOrb=mkFx(Enum.PartType.Ball,V(1.8,1.8,1.8),"d8ffff",0)
  iOrb.Position=hitPos
  local il=Instance.new("PointLight",iOrb)
  il.Color=C("4df5ff") il.Range=36 il.Brightness=10
  tweenService:Create(iOrb,TweenInfo.new(.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(9,9,9),Transparency=1}):Play()
  tweenService:Create(il,TweenInfo.new(.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Brightness=0}):Play()
  debris:AddItem(iOrb,.28)
  local ring=mkFx(Enum.PartType.Cylinder,V(.35,2,2),"4df5ff",.15)
  ring.CFrame=CFrame.lookAt(hitPos,hitPos+normal)*CFrame.Angles(0,math.pi/2,0)
  tweenService:Create(ring,TweenInfo.new(.34,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Size=V(.1,22,22),Transparency=1}):Play()
  debris:AddItem(ring,.4)
  if canHear then
   local sp=mkSoundAt(hitPos,1.1)
   acoustics.voice(sp,"bang",.72,.62,.65,500)
   acoustics.voice(sp,"thud",.55,.48,.5,500)
   acoustics.voice(sp,"tone",.22,2.2,.22,400)
  end
 elseif wt=="plasma" then
  local core=mkFx(Enum.PartType.Cylinder,V(dist,.46,.46),"e2d4ff",0)
  core.CFrame=beamCF
  tweenService:Create(core,TweenInfo.new(.28,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(dist,.04,.04),Transparency=1}):Play()
  debris:AddItem(core,.34)
  local halo=mkFx(Enum.PartType.Cylinder,V(dist,1.45,1.45),"b478ff",.35)
  halo.CFrame=beamCF
  tweenService:Create(halo,TweenInfo.new(.34,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(dist,2.6,2.6),Transparency=1}):Play()
  debris:AddItem(halo,.4)
  local orb=mkFx(Enum.PartType.Ball,V(1.6,1.6,1.6),"b478ff",.08)
  orb.Position=hitPos
  local ol=Instance.new("PointLight",orb)
  ol.Color=C("b478ff") ol.Range=28 ol.Brightness=7
  tweenService:Create(orb,TweenInfo.new(.36,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(10.5,10.5,10.5),Color=C("55e8ff"),Transparency=1}):Play()
  tweenService:Create(ol,TweenInfo.new(.36,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Brightness=0}):Play()
  debris:AddItem(orb,.42)
  local ring=mkFx(Enum.PartType.Cylinder,V(.28,1.2,1.2),"66f0ff",.2)
  ring.CFrame=CFrame.lookAt(hitPos,hitPos+normal)*CFrame.Angles(0,math.pi/2,0)
  tweenService:Create(ring,TweenInfo.new(.28,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Size=V(.08,8,8),Transparency=1}):Play()
  debris:AddItem(ring,.34)
  if canHear then
   local sp=mkSoundAt(hitPos,.75)
   acoustics.voice(sp,"tone",.36,.92+math.random()*.1,.3,380)
   acoustics.voice(sp,"bang",.34,1.15,.28,380)
  end
 elseif wt=="missile" then
  local travel=math.clamp(dist/240,.1,.42)
  local trail=mkFx(Enum.PartType.Cylinder,V(dist,.36,.36),"ff7338",.25)
  trail.CFrame=beamCF
  tweenService:Create(trail,TweenInfo.new(.55,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(dist,1.1,1.1),Color=C("ffaa55"),Transparency=1}):Play()
  debris:AddItem(trail,.62)
  local head=mkFx(Enum.PartType.Block,V(.55,.55,4.2),"fff0c2",0)
  head.CFrame=CFrame.lookAt(muzzlePos,hitPos)
  tweenService:Create(head,TweenInfo.new(travel,Enum.EasingStyle.Linear),{CFrame=CFrame.lookAt(hitPos,hitPos+dir)}):Play()
  debris:AddItem(head,travel+.03)
  if canHear then
   local mp=mkSoundAt(muzzlePos,.6)
   acoustics.voice(mp,"air",.4,1.35,.38,360)
  end
  task.delay(travel,function()
   local core=mkFx(Enum.PartType.Ball,V(1.2,1.2,1.2),"fff2c8",0)
   core.Position=hitPos
   local ml=Instance.new("PointLight",core)
   ml.Color=C("ff9c38") ml.Range=38 ml.Brightness=10
   tweenService:Create(core,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(7,7,7),Transparency=1}):Play()
   tweenService:Create(ml,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Brightness=0}):Play()
   debris:AddItem(core,.24)
   local fire=mkFx(Enum.PartType.Ball,V(2,2,2),"ff7338",.08)
   fire.Position=hitPos
   tweenService:Create(fire,TweenInfo.new(.48,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(14,14,14),Color=C("8f2010"),Transparency=1}):Play()
   debris:AddItem(fire,.54)
   for i=1,2 do
    local sDir=V(math.random()-.5,math.random()*.6+.2,math.random()-.5)
    sDir=sDir.Magnitude>1e-3 and sDir.Unit or V(0,1,0)
    local sm=mkFx(Enum.PartType.Ball,V(2.2,2.2,2.2),"221f1f",.3,Enum.Material.SmoothPlastic)
    sm.Position=hitPos+sDir*1.4
    tweenService:Create(sm,TweenInfo.new(.85,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
     Position=hitPos+sDir*8+V(0,3,0),
     Size=V(9.5,9.5,9.5),
     Transparency=1,
    }):Play()
    debris:AddItem(sm,.92)
   end
   if canHear then
    local sp=mkSoundAt(hitPos,1.0)
    acoustics.voice(sp,"bang",.65,.85,.55,450)
    acoustics.voice(sp,"thud",.48,.65,.42,450)
   end
  end)
 else
  local core=mkFx(Enum.PartType.Cylinder,V(dist,.12,.12),"e2fff4",0)
  core.CFrame=beamCF
  tweenService:Create(core,TweenInfo.new(.14,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(dist,.02,.02),Transparency=1}):Play()
  debris:AddItem(core,.18)
  local halo=mkFx(Enum.PartType.Cylinder,V(dist,.34,.34),"66ffbe",.28)
  halo.CFrame=beamCF
  tweenService:Create(halo,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(dist,.06,.06),Transparency=1}):Play()
  debris:AddItem(halo,.22)
  local spark=mkFx(Enum.PartType.Ball,V(.5,.5,.5),"66ffbe",0)
  spark.Position=hitPos
  local sl=Instance.new("PointLight",spark)
  sl.Color=C("66ffbe") sl.Range=14 sl.Brightness=3.5
  tweenService:Create(spark,TweenInfo.new(.14,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(2.8,2.8,2.8),Transparency=1}):Play()
  tweenService:Create(sl,TweenInfo.new(.14,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Brightness=0}):Play()
  debris:AddItem(spark,.18)
  if canHear then
   local sp=mkSoundAt(hitPos,.35)
   acoustics.voice(sp,"tone",.22,2.1+math.random()*.15,.12,280)
  end
 end
 if cam then
  local cd=(cam.CFrame.Position-hitPos).Magnitude
  if cd<80 then
   local falloff=1-cd/80
   local baseAmp=wt=="railgun" and .95 or wt=="missile" and .85 or wt=="plasma" and .55 or wt=="autocannon" and .36 or wt=="laser" and .18 or .16
   local baseDur=wt=="railgun" and .30 or wt=="missile" and .28 or wt=="plasma" and .20 or .14
   shakeAmp=math.max(shakeAmp,baseAmp*falloff)
   shakeEnd=math.max(shakeEnd,os.clock()+baseDur)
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
light.ClockTime=0 light.Brightness=1.15 light.ExposureCompensation=-0.35
light.Ambient=C("303545") light.OutdoorAmbient=C("4c566c")
light.EnvironmentSpecularScale=.35 light.EnvironmentDiffuseScale=.25 light.GlobalShadows=true
local cg=light:FindFirstChildOfClass("ColorGradingEffect") or Instance.new("ColorGradingEffect",light)
cg.Enabled=true cg.TonemapperPreset=Enum.TonemapperPreset.Default
for _,ef in light:GetChildren() do if ef:IsA("BloomEffect") or ef:IsA("ColorCorrectionEffect") then ef:Destroy() end end
local glow=Instance.new("BloomEffect",light) glow.Intensity=.08 glow.Size=14 glow.Threshold=2.6
local grade=Instance.new("ColorCorrectionEffect",light) grade.Contrast=.02 grade.Brightness=-.02 grade.Saturation=-.05
local awake=require(script.Parent:WaitForChild("Awakening")).wake
local body=require(script.Parent:WaitForChild("Body"))
local life=require(script.Parent:WaitForChild("HotelLife"))
local findShip
task.spawn(function()findShip=require(script.Parent:WaitForChild("Traffic"))end)
local function setGuiModal(root,on)
 if not root then return end
 local flag=on==true
 for _,d in root:GetDescendants() do
  if d:IsA("GuiButton") then d.Modal=flag end
 end
end
local function clearLeakedModals()
 local pg=pl:FindFirstChild("PlayerGui")
 if not pg then return end
 for _,d in pg:GetDescendants() do
  if d:IsA("GuiButton") and d.Modal then
   local kill=false
   local cur=d.Parent
   while cur and cur~=pg do
    if cur:IsA("SurfaceGui") then
     kill=true
     break
    elseif cur:IsA("ScreenGui") then
     if not cur.Enabled then kill=true break end
    elseif cur:IsA("GuiObject") then
     if not cur.Visible then kill=true break end
    end
    cur=cur.Parent
   end
   if kill then d.Modal=false end
  end
 end
end
local function lockTrueFP(forceCycle)
 if pl.CameraMinZoomDistance~=.5 then pl.CameraMinZoomDistance=.5 end
 if pl.CameraMaxZoomDistance~=.5 then pl.CameraMaxZoomDistance=.5 end
 if forceCycle then
  clearLeakedModals()
  pl.CameraMode=Enum.CameraMode.Classic
 end
 if pl.CameraMode~=Enum.CameraMode.LockFirstPerson then pl.CameraMode=Enum.CameraMode.LockFirstPerson end
 if input.MouseBehavior~=Enum.MouseBehavior.LockCenter then input.MouseBehavior=Enum.MouseBehavior.LockCenter end
 if input.MouseIconEnabled then input.MouseIconEnabled=false end
end
local function leaveScope()
 if scope then
  scope=nil workspace.CurrentCamera.CameraType=Enum.CameraType.Custom workspace.CurrentCamera.FieldOfView=73
  context:UnbindAction("AsterScope") prompts.Enabled=true caption.Visible=false
  lockTrueFP(true)
 end
end
local function freeze(key)
 context:BindActionAtPriority(key,function()return Enum.ContextActionResult.Sink end,false,4000,unpack(Enum.PlayerActions:GetEnumItems()))
end
-- === INTERACTIVE SHIP ACTION VFX & SFX (Toilet, Shower, Jacuzzi, Ramp, Med-Pod, Interior) ===
local activeShowers,activeJacuzzis={},{}
local function fxToVec3(v)
 if typeof(v)=="Vector3" then return v end
 if type(v)=="table" then
  return V(tonumber(v[1] or v.X or v.x) or 0,tonumber(v[2] or v.Y or v.y) or 0,tonumber(v[3] or v.Z or v.z) or 0)
 end
 return nil
end
local function fxPosKey(pos)
 return string.format("%d,%d,%d",math.floor(pos.X+.5),math.floor(pos.Y+.5),math.floor(pos.Z+.5))
end
local function safeSound(key,data)
 if life and type(life.sound)=="function" then
  pcall(life.sound,key,data)
 end
end
local function safeDebris(inst,ttl)
 if debris and inst then
  pcall(function() debris:AddItem(inst,ttl) end)
 end
end
local function fxMkPart(shape,size,colHex,trans,mat)
 local p=Instance.new("Part")
 p.Shape=shape
 p.Size=size
 p.Color=C(colHex)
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
local function fxVoice(pos,voiceKind,vol,pitch,dur,dist)
 if not (acoustics and type(acoustics.voice)=="function") then return end
 local sp=Instance.new("Part")
 sp.Size=V(.2,.2,.2) sp.Transparency=1
 sp.Anchored=true sp.CanCollide=false sp.CanQuery=false sp.CanTouch=false
 sp.Position=pos sp.Parent=workspace
 safeDebris(sp,math.max(1.2,(dur or .5)+.6))
 pcall(acoustics.voice,sp,voiceKind,vol,pitch,dur,dist or 140)
end
local function spawnShipActionFX(data)
 if type(data)~="table" then return end
 local fxType=data[1] or data.fxType
 local pos=fxToVec3(data[2] or data.worldPos)
 if not fxType or not pos then return end
 local arg3=(data[3]~=nil) and data[3] or data.state
 local arg4=(data[4]~=nil) and data[4] or data.extra
 if fxType=="ToiletFlush" then
  safeVoice(pos,"air",.38,1.25,.55,100)
  safeSound("Cloth")
  for i=1,3 do
   task.delay((i-1)*.09,function()
    local ring=fxMkPart(Enum.PartType.Cylinder,V(.14,1.1+i*.35,1.1+i*.35),"7ec8e3",.18,Enum.Material.Neon)
    ring.CFrame=F(pos+V(0,-.15+i*.12,0))*A(0,i*.6,math.pi/2)
    tweenService:Create(ring,TweenInfo.new(.55,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
     Size=V(.06,3.1-i*.45,3.1-i*.45),
     CFrame=F(pos+V(0,-.45,0))*A(0,i*.6+math.pi*1.5,math.pi/2),
     Transparency=1,
    }):Play()
    safeDebris(ring,.62)
   end)
  end
  for i=1,8 do
   local ang=(i/8)*math.pi*2
   local drop=fxMkPart(Enum.PartType.Ball,V(.24,.24,.24),"a8ecff",.1,Enum.Material.Neon)
   drop.Position=pos+V(math.cos(ang)*.45,.1,math.sin(ang)*.45)
   local target=pos+V(math.cos(ang)*(1.1+math.random()*.45),.65+math.random()*.4,math.sin(ang)*(1.1+math.random()*.45))
   tweenService:Create(drop,TweenInfo.new(.45,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
    Position=target,
    Size=V(.05,.05,.05),
    Transparency=1,
   }):Play()
   safeDebris(drop,.52)
  end
 elseif fxType=="ShowerToggle" then
  local key=fxPosKey(pos)
  local existing=activeShowers[key]
  if arg3==false then
   if existing then pcall(function() existing:Destroy() end) activeShowers[key]=nil end
   safeSound("Cloth")
   return
  end
  if existing then pcall(function() existing:Destroy() end) activeShowers[key]=nil end
  local fxPart=Instance.new("Part")
  fxPart.Name="ShowerFX_"..key
  fxPart.Size=V(1.6,.2,1.6)
  fxPart.Transparency=1
  fxPart.Anchored=true fxPart.CanCollide=false fxPart.CanQuery=false fxPart.CanTouch=false
  fxPart.Position=pos+V(0,1.2,0)
  fxPart.Parent=workspace
  local mist=Instance.new("PointLight",fxPart)
  mist.Color=C("8fd6f2") mist.Range=9 mist.Brightness=.75
  local att=Instance.new("Attachment",fxPart)
  local emitter=Instance.new("ParticleEmitter",att)
  emitter.Color=ColorSequence.new(C("a8ecff"),C("56c7e8"))
  emitter.LightEmission=.65
  emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.14),NumberSequenceKeypoint.new(1,.06)})
  emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.25),NumberSequenceKeypoint.new(1,1)})
  emitter.Rate=42
  emitter.Lifetime=NumberRange.new(.42,.62)
  emitter.Speed=NumberRange.new(5.5,7.2)
  emitter.EmissionDirection=Enum.NormalId.Bottom
  emitter.SpreadAngle=Vector2.new(14,14)
  emitter.Drag=.6
  activeShowers[key]=fxPart
  safeSound("Cloth")
  safeVoice(pos,"air",.22,1.45,.45,90)
 elseif fxType=="JacuzziToggle" then
  local key=fxPosKey(pos)
  local existing=activeJacuzzis[key]
  if arg3==false then
   if existing then pcall(function() existing:Destroy() end) activeJacuzzis[key]=nil end
   safeSound("Cloth")
   return
  end
  if existing then pcall(function() existing:Destroy() end) activeJacuzzis[key]=nil end
  local fxPart=Instance.new("Part")
  fxPart.Name="JacuzziFX_"..key
  fxPart.Size=V(3.6,.2,3.6)
  fxPart.Transparency=1
  fxPart.Anchored=true fxPart.CanCollide=false fxPart.CanQuery=false fxPart.CanTouch=false
  fxPart.Position=pos+V(0,.25,0)
  fxPart.Parent=workspace
  local glowDisc=Instance.new("PointLight",fxPart)
  glowDisc.Color=C("56e8df") glowDisc.Range=14 glowDisc.Brightness=1.1
  local att=Instance.new("Attachment",fxPart)
  local bubbles=Instance.new("ParticleEmitter",att)
  bubbles.Color=ColorSequence.new(C("84f5ed"),C("56c7e8"))
  bubbles.LightEmission=.8
  bubbles.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.18),NumberSequenceKeypoint.new(.7,.28),NumberSequenceKeypoint.new(1,.05)})
  bubbles.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.2),NumberSequenceKeypoint.new(1,1)})
  bubbles.Rate=26
  bubbles.Lifetime=NumberRange.new(.9,1.5)
  bubbles.Speed=NumberRange.new(1.4,2.8)
  bubbles.EmissionDirection=Enum.NormalId.Top
  bubbles.SpreadAngle=Vector2.new(38,38)
  bubbles.Acceleration=V(0,1.2,0)
  activeJacuzzis[key]=fxPart
  safeSound("Cup")
  safeVoice(pos,"air",.26,1.15,.55,110)
 elseif fxType=="RampWhoosh" then
  safeSound("Door")
  safeVoice(pos,"air",.48,.88,.72,180)
  local ring=fxMkPart(Enum.PartType.Cylinder,V(.32,1.8,1.8),"d8f2f5",.22,Enum.Material.Neon)
  ring.CFrame=F(pos)*A(0,0,math.pi/2)
  tweenService:Create(ring,TweenInfo.new(.55,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{
   Size=V(.1,9.5,9.5),
   Transparency=1,
  }):Play()
  safeDebris(ring,.62)
  for i=1,6 do
   local ang=(i/6)*math.pi*2
   local puff=fxMkPart(Enum.PartType.Ball,V(.7,.7,.7),"c4dae3",.35,Enum.Material.SmoothPlastic)
   puff.Position=pos+V(math.cos(ang)*1.0,.1,math.sin(ang)*1.0)
   tweenService:Create(puff,TweenInfo.new(.68,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
    Position=pos+V(math.cos(ang)*4.4,1.2+math.random()*.8,math.sin(ang)*4.4),
    Size=V(2.2,2.2,2.2),
    Transparency=1,
   }):Play()
   safeDebris(puff,.75)
  end
 elseif fxType=="MedPulse" then
  safeSound("Chime")
  safeVoice(pos,"tone",.32,1.65,.55,130)
  local ring=fxMkPart(Enum.PartType.Cylinder,V(.2,1.2,1.2),"66e896",.12,Enum.Material.Neon)
  ring.CFrame=F(pos)*A(0,0,math.pi/2)
  tweenService:Create(ring,TweenInfo.new(.72,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{
   Size=V(.08,8.5,8.5),
   Transparency=1,
  }):Play()
  safeDebris(ring,.8)
  local halo=fxMkPart(Enum.PartType.Cylinder,V(3.8,2.2,2.2),"66e896",.68,Enum.Material.Neon)
  halo.CFrame=F(pos+V(0,1.2,0))*A(0,0,math.pi/2)
  tweenService:Create(halo,TweenInfo.new(.68,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
   Size=V(5.2,3.4,3.4),
   Transparency=1,
  }):Play()
  safeDebris(halo,.74)
 elseif fxType=="InteriorFX" then
  safeSound("Chime")
  local tint=(arg3==114 and "ffb971") or (arg3==124 and "7ec8e3") or (arg3==136 and "c6a4ff") or "84f5ed"
  local orb=fxMkPart(Enum.PartType.Ball,V(.8,.8,.8),tint,arg4==false and .55 or .22,Enum.Material.Neon)
  orb.Position=pos+V(0,.35,0)
  tweenService:Create(orb,TweenInfo.new(.5,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
   Size=V(3.6,3.6,3.6),
   Transparency=1,
  }):Play()
  safeDebris(orb,.56)
  local ring=fxMkPart(Enum.PartType.Cylinder,V(.14,1.0,1.0),tint,.25,Enum.Material.Neon)
  ring.CFrame=F(pos)*A(0,0,math.pi/2)
  tweenService:Create(ring,TweenInfo.new(.48,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
   Size=V(.06,4.8,4.8),
   Transparency=1,
  }):Play()
  safeDebris(ring,.54)
 end
end
local tablet=require(script.Parent:WaitForChild("Tablet"))(signal,life,freeze,function()
 return not waking and not scope and not wrist.active() and not invOpen
end)
signal.OnClientEvent:Connect(function(txt,key,data)
 if waking then return end
 if key=="Transfer" or key=="Flight" or key=="DockStatus" then return end
 if key=="ShipActionFX" then
  spawnShipActionFX(data)
  return
 end
 if key=="ShipExplosion" then
  if type(data)=="table" then spawnExplosion(data[1],data[2],data[3],data[4]) end
  return
 end
 if key=="WeaponFire" then
  if type(data)=="table" then
   spawnWeaponFire(data.wpnType or data[1],data.muzzlePos or data[2],data.hitPos or data[3],data.hitNormal or data[4],data.damage or data[5])
  end
  return
 end
 if key=="DigHit" then
  local gain=(type(data)=="number" and data) or (type(data)=="table" and (data[2] or data.gain or data.delta or data.amount))
  local beanName=type(data)=="table" and (data[4] or data.beanName) or nil
  local beanGrams=type(data)=="table" and tonumber(data[5] or data.beanGrams) or nil
  local parts={}
  if gain and gain>0 then table.insert(parts,"+"..fmtVal(gain).." kg ORE") end
  if beanName and beanGrams and beanGrams>0 then
   local bLabel=string.upper(tostring(beanName))
   if not string.find(bLabel,"BEAN") then bLabel=bLabel.." BEANS" end
   table.insert(parts,"+"..fmtVal(beanGrams).."g "..bLabel)
  end
  oreFlashText=#parts>0 and table.concat(parts,"  •  ") or nil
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
local capitalBlocks
do
 local existing=game.ReplicatedStorage:FindFirstChild("CapitalBlocks")
 if existing then
  local ok,mod=pcall(require,existing)
  if ok then capitalBlocks=mod end
 else
  task.spawn(function()
   local inst=game.ReplicatedStorage:WaitForChild("CapitalBlocks",15)
   if inst then
    local ok,mod=pcall(require,inst)
    if ok then capitalBlocks=mod end
   end
  end)
 end
end
local function getBlockSpec(id)
 if capitalBlocks and capitalBlocks.get then return capitalBlocks.get(id) end
 return nil
end
-- 360-degree spherical gravity on-foot controller for multi-planet SOIs (NOVA-9, JAVA-7)
local PLANETS={}
local rawPlanets=catalog.planets or (catalog.planet and {catalog.planet}) or {
 {name="NOVA-9",center={0,2200,-10000},radius=560,soi=1500,gravity=128,accent="ffb971"},
 {name="JAVA-7",center={-6500,2400,-6800},radius=500,soi=1400,gravity=118,accent="66e896"},
}
for _,p in ipairs(rawPlanets) do
 local c=p.center or {0,2200,-10000}
 table.insert(PLANETS,{
  name=p.name or "PLANET",
  center=V(c[1],c[2],c[3]),
  radius=p.radius or 500,
  soi=p.soi or 1500,
  gravity=p.gravity or 128,
  accent=p.accent or "ffb971",
 })
end
local function findPlanet(pos)
 if not pos then return nil,math.huge end
 local best,bestDist=nil,math.huge
 for _,p in ipairs(PLANETS) do
  local d=(pos-p.center).Magnitude
  if d<=p.soi and d<bestDist then
   best=p bestDist=d
  end
 end
 return best,bestDist
end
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
local planetActive,activePlanet,planetUp,planetFwd,planetPitch=false,nil,V(0,1,0),V(0,0,-1),0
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
 activePlanet=nil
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
local noclip,flySpeed,coordsOn,devTab,devCatFilter=false,80,false,2,nil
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
 setGuiModal(menu,false)
 menu:Destroy() menu=nil
 context:UnbindAction("ProfilePanel")
 prompts.Enabled=not waking
 lockTrueFP(true)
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
 local exit=ui(menu,"X",576,18,40,34,closeMenu) exit.Modal=false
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
    local scrollHooks={}
    local function clearScrollHooks() for _,h in scrollHooks do h:Disconnect() end table.clear(scrollHooks) end
    for i,n in {100,1000,10000} do
     local b=ui(body,"+ "..n.." SC",0+(i-1)*200,0,192,28,function()account:FireServer("Credit",n)end)
     b.Font=Enum.Font.GothamBold b.TextSize=11 corner(b,2) glassBtn(b,false,accentHex)
    end
    local devQuick={
     {"MAX TOOL (T4)",0,112,"c6a4ff",false,function()account:FireServer("DevTool","MaxTool")end},
     {"+25 ORE",116,94,"8ef0b8",false,function()account:FireServer("DevTool","Ore",25)end},
     {"+25 ALLOY",214,104,"78d2ff",false,function()account:FireServer("DevTool","RefinedAlloy",25)end},
     {"+25 COFFEE",322,104,"d2a97e",false,function()account:FireServer("DevTool","Coffee",25)end},
     {"CAPITAL STARTER KIT",430,162,"ffb971",true,function()account:FireServer("DevTool","CapitalKit")end},
    }
    for _,q in devQuick do
     local b=ui(body,q[1],q[2],32,q[3],28,q[6])
     b.Font=Enum.Font.GothamBold b.TextSize=10 corner(b,2) glassBtn(b,q[5],q[4],q[5] and "fff1d6" or nil)
    end
    local all9999Btn=ui(body,"ALL 149 BLOCKS → 9999 + CONSUMABLES",0,64,348,28,function()account:FireServer("DevTool","AllBlocks9999")end)
    all9999Btn.Font=Enum.Font.GothamBold all9999Btn.TextSize=10 corner(all9999Btn,2)
    glassBtn(all9999Btn,true,"ffd46a","fff4d4")
    all9999Btn.BackgroundColor3=C("2c220a") all9999Btn.BackgroundTransparency=.12
    local coffeePackBtn=ui(body,"+2kg ALBA & JAVA COFFEE",356,64,236,28,function()account:FireServer("DevTool","CoffeePack")end)
    coffeePackBtn.Font=Enum.Font.GothamBold coffeePackBtn.TextSize=10 corner(coffeePackBtn,2)
    glassBtn(coffeePackBtn,false,"66e896","a8f5c4")
    local CAT_PILLS={
     {"ALL",nil,"84f5ed"},
     {"HULL","Structure","84f5ed"},
     {"PWR","Power","66e896"},
     {"ENG","Propulsion","ffb967"},
     {"CMD","Command","84f5ed"},
     {"WPN","Weapons","ff6758"},
     {"LIFE","Life","7ec8e3"},
     {"IND","Industry","d2a97e"},
     {"STORAGE","Storage","d2a97e"},
     {"PIPES","Pipes","ffb967"},
     {"DECOR","Decor","ff9ed2"},
     {"LOG","Logic","c6a4ff"},
    }
    local pillBtns={}
    local scroll=Instance.new("ScrollingFrame",body)
    scroll.Position=UDim2.fromOffset(0,124)
    scroll.Size=UDim2.fromOffset(592,202)
    scroll.CanvasSize=UDim2.new(0,0,0,0)
    scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
    scroll.ScrollBarThickness=4
    scroll.ScrollBarImageColor3=C("84f5ed")
    scroll.BackgroundTransparency=1
    scroll.BorderSizePixel=0
    local grid=Instance.new("UIGridLayout",scroll)
    grid.CellSize=UDim2.fromOffset(286,34)
    grid.CellPadding=UDim2.fromOffset(10,5)
    grid.SortOrder=Enum.SortOrder.LayoutOrder
    local scPad=Instance.new("UIPadding",scroll)
    scPad.PaddingRight=UDim.new(0,10)
    scPad.PaddingBottom=UDim.new(0,4)
    menu.Destroying:Connect(clearScrollHooks)
    local function populateBlocks(catId)
     devCatFilter=catId
     clearScrollHooks()
     for i,p in CAT_PILLS do
      glassBtn(pillBtns[i],p[2]==catId,p[3],"f2f6fa")
     end
     for _,c in scroll:GetChildren() do
      if c:IsA("TextButton") then c:Destroy() end
     end
     scroll.CanvasPosition=Vector2.new(0,0)
     local list={}
     if capitalBlocks and capitalBlocks.blocks then
      for _,spec in ipairs(capitalBlocks.blocks) do
       local isPipeSpec=(spec.isPipe==true) or (spec.id>=101 and spec.id<=105)
       local isDecorSpec=(spec.isDecor==true) or (spec.id>=106 and spec.id<=115) or (spec.id>=122 and spec.id<=140)
       local isStorageSpec=(spec.isStorage==true) or (spec.role=="cargo") or (spec.id>=116 and spec.id<=121)
       if not catId or (catId=="Pipes" and isPipeSpec) or (catId=="Decor" and isDecorSpec) or (catId=="Storage" and isStorageSpec) or (catId~="Pipes" and catId~="Decor" and catId~="Storage" and spec.cat==catId) then
        local accent=isDecorSpec and "ff9ed2" or (isStorageSpec and "d2a97e" or (spec.accent or "84f5ed"))
        table.insert(list,{id=spec.id,name=spec.name,accent=accent})
       end
      end
     else
      local legacy={}
      for _,v in catalog.products do if v[5] then legacy[v[5]]=v[1] end end
      for _,v in catalog.devParts do if v[5] then legacy[v[5]]=v[1] end end
      for id=1,17 do
       if legacy[id] then table.insert(list,{id=id,name=legacy[id],accent="84f5ed"}) end
      end
     end
     for slot,entry in ipairs(list) do
      local id=entry.id
      local grantQty=id<=17 and 1 or 5
      local acc=entry.accent or "84f5ed"
      local b=ui(scroll,"",0,0,286,34,function()account:FireServer("GrantBlock",id,grantQty)end)
      b.LayoutOrder=slot
      b.Font=Enum.Font.GothamMedium b.TextSize=11 b.TextTruncate=Enum.TextTruncate.AtEnd
      b.TextXAlignment=Enum.TextXAlignment.Left
      local bp=Instance.new("UIPadding",b) bp.PaddingLeft=UDim.new(0,10) bp.PaddingRight=UDim.new(0,8)
      corner(b,2) glassBtn(b,false,acc)
      local attr="Stock"..id
      local function stock()
       b.Text=string.format("+%d  #%02d %s  •  %d",grantQty,id,entry.name,tonumber(pl:GetAttribute(attr)) or 0)
      end
      stock()
      table.insert(scrollHooks,pl:GetAttributeChangedSignal(attr):Connect(stock))
     end
    end
    local pillGap=2
    local pillW=math.floor((592-pillGap*(#CAT_PILLS-1))/#CAT_PILLS)
    for i,p in CAT_PILLS do
     local pb=ui(body,p[1],(i-1)*(pillW+pillGap),97,pillW,22,function()populateBlocks(p[2])end)
     pb.Font=Enum.Font.GothamBold pb.TextSize=8 corner(pb,2)
     pillBtns[i]=pb
    end
    populateBlocks(devCatFilter)
    local reset=ui(body,"RESET MY DATA   /   double confirmation",0,330,592,36,function()account:FireServer("Reset")end)
    reset.BackgroundColor3=C("2a1114") reset.BackgroundTransparency=.24
    reset.Font=Enum.Font.GothamBold reset.TextSize=12 reset.TextColor3=C("f5b8bc")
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
     {"NOVA-9 PLANET (NORTH)",V(0,2772,-10000),false,"ffb971"},{"NOVA-9 PLANET (SOUTH)",V(0,1628,-10000),false,"ffb971"},
     {"JAVA-7 PLANET (NORTH)",V(-6500,2915,-6800),false,"66e896"},{"AETHERIA ORBITAL YARD",V(2200,2655,-3150),false,accentHex},
     {"LINE S1 SAKURA PIER",V(100,1604,-46),false,accentHex},
     {"AETHERIA SKYBUS PIER",V(2198,2654,-3064),false,accentHex},
     {"TITAN MEGA-YARD (BAY 17)",V(2460,2655,-3325),false,"ffd46a"},
     {"ASTER COFFEE EXCHANGE",V(375,1705,-60),false,"ffb971"},
    }
    for i,sp in ipairs(spots) do
     local col=(i-1)%2 local row=math.floor((i-1)/2)
     local b=ui(body,sp[1],col*302,row*40,290,34,function() closeMenu() devTeleport(sp[2],sp[3]) say("Teleported  •  "..sp[1]) end)
     b.Font=Enum.Font.GothamMedium b.TextSize=11 corner(b,2) glassBtn(b,false,sp[4] or (sp[3] and accentHex) or "84f5ed")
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
 setGuiModal(menu,true)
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
 local pDef,dist=findPlanet(root and root.Position)
 local want=char~=nil and root~=nil and hum~=nil and hum.Health>0 and pDef~=nil
  and not char:GetAttribute("Flying") and not char:GetAttribute("Piloting")
  and not noclip and not waking and not scope
 if not want then
  if planetActive then exitPlanet(false) end
  return
 end
 if not planetActive then
  planetActive=true
  activePlanet=pDef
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
  planetUp=dist>1e-3 and (root.Position-pDef.center).Unit or V(0,1,0)
  planetFwd=projectTangent(workspace.CurrentCamera.CFrame.LookVector,planetUp)
  planetPitch=0
  planetJumpCd=0
  lastPlanetUpAttr=nil
 elseif activePlanet~=pDef then
  activePlanet=pDef
  lastPlanetUpAttr=nil
 end
 local rel=root.Position-pDef.center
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
 planetForce.Force=V(0,mass*workspace.Gravity,0)-localUp*(mass*pDef.gravity)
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
local wasOnFootFree=false
local nextModalSweep=0
local function isOnFootFree()
 local char=pl.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 return char~=nil and hum~=nil and hum.Health>0
  and not waking and not menu and not invOpen and not scope
  and not wrist.active() and not tablet.active()
  and not pl:GetAttribute("Editing") and not pl:GetAttribute("CommsOpen")
  and not char:GetAttribute("Piloting") and not char:GetAttribute("Flying")
  and not input:GetFocusedTextBox()
end
run:BindToRenderStep("AsterMouseLock",Enum.RenderPriority.Input.Value+1,function()
 local free=isOnFootFree()
 if free then
  if vState.third then
   if pl.CameraMode~=Enum.CameraMode.Classic then pl.CameraMode=Enum.CameraMode.Classic end
   if pl.CameraMinZoomDistance~=8 then pl.CameraMinZoomDistance=8 end
   if pl.CameraMaxZoomDistance~=14 then pl.CameraMaxZoomDistance=14 end
  else
   local entered=not wasOnFootFree
   lockTrueFP(entered)
   if entered then
    nextModalSweep=os.clock()+.5
   else
    local now=os.clock()
    if now>=nextModalSweep then
     clearLeakedModals()
     nextModalSweep=now+.5
    end
   end
  end
  if not prompts.Enabled then prompts.Enabled=true end
 end
 wasOnFootFree=free
end)
run:BindToRenderStep("AsterGaze",Enum.RenderPriority.Camera.Value+22,function(dt)
 local cam=workspace.CurrentCamera
 local canGaze=available() and prompts.Enabled and not wrist.active() and (cam.CameraType~=Enum.CameraType.Scriptable or planetLookActive())
 if isOnFootFree() and not vState.third then
  lockTrueFP(false)
 elseif canGaze and not pl:GetAttribute("CommsOpen") and not vState.third then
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
  if k.KeyCode==Enum.KeyCode.X or k.KeyCode==Enum.KeyCode.Escape then
   if closeInv then closeInv() end
   return
  elseif k.KeyCode==Enum.KeyCode.P or k.KeyCode==Enum.KeyCode.J then
   if closeInv then closeInv() end
   profileMenu(k.KeyCode==Enum.KeyCode.P)
   return
  elseif k.KeyCode==Enum.KeyCode.K then
   if closeInv then closeInv() end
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
   pickSwingQueued=true
   return
  elseif k.KeyCode==Enum.KeyCode.V and isOnFootFree() then
   vState.third=not vState.third
   pl:SetAttribute("ThirdPerson",vState.third or nil)
   if vState.third then
    pl.CameraMode=Enum.CameraMode.Classic
    pl.CameraMinZoomDistance=8
    pl.CameraMaxZoomDistance=14
    input.MouseBehavior=Enum.MouseBehavior.Default
    input.MouseIconEnabled=true
    say("3RD PERSON VIEW   (Press V for First Person)")
   else
    lockTrueFP(true)
    say("FIRST PERSON VIEW   (Press V for 3rd Person)")
   end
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

-- Minimalist Star Citizen Hotbar + Inventory Drawer + 4-Tier Hand Mining Tools + Zero-G EVA
do
 local invRefreshTools
 local TOOL_SHORT={
  pickaxe="PICKAXE",
  drill1="MK-I DRILL",
  drill2="MK-II BORE",
  drill3="MK-III QUANTUM",
 }
 local function getToolTier()
  local list=catalog.handTools
  local n=math.floor(tonumber(pl:GetAttribute("ToolTier")) or 1)
  if not list or #list==0 then return 1 end
  return math.clamp(n,1,#list)
 end
 local function getToolSpec(tier)
  local list=catalog.handTools
  local t=tier or getToolTier()
  return (list and list[t]) or {name="Survey Pickaxe",price=0,radius=3.4,cooldown=0.48,minYield=1,maxYield=2,range=16,style="pickaxe",accent="ffb971"}
 end
 local function getToolShort(spec)
  return TOOL_SHORT[spec.style] or string.upper(spec.name or "TOOL")
 end
 local function isOnFootHud()
  local char=pl.Character
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  return char~=nil and hum~=nil and hum.Health>0
   and not waking and not menu and not invOpen and not scope
   and not char:GetAttribute("Piloting") and not char:GetAttribute("Flying")
   and not pl:GetAttribute("Editing") and not tablet.active() and not wrist.active()
 end
 local function canOpenInv()
  local char=pl.Character
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  return char~=nil and hum~=nil and hum.Health>0
   and not waking and not scope and not tablet.active()
   and not pl:GetAttribute("Editing")
   and not char:GetAttribute("Piloting") and not char:GetAttribute("Flying")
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
 local slotDrill,stDrill,barDrill=makeSlot(2,"[2]  PICKAXE",132,function() setEquippedTool(equippedTool=="HandDrill" and "Hands" or "HandDrill") end)
 slotDrill.AutomaticSize=Enum.AutomaticSize.X
 local drillSlotPad=Instance.new("UIPadding",slotDrill)
 drillSlotPad.PaddingLeft=UDim.new(0,12)
 drillSlotPad.PaddingRight=UDim.new(0,12)
 local chipInv,stInv=makeSlot(3,"[I] INV  •  0 kg ORE",182,function()
  if not invOpen and canOpenInv() then
   -- toggled via openInv below
   local fn=gui:GetAttribute("_InvToggleReq")
   gui:SetAttribute("_InvToggleReq",(fn or 0)+1)
  end
 end)
 chipInv.AutomaticSize=Enum.AutomaticSize.X
 local chipPad=Instance.new("UIPadding",chipInv)
 chipPad.PaddingLeft=UDim.new(0,12)
 chipPad.PaddingRight=UDim.new(0,12)

 local function styleSlot(btn,st,bar,active,accentHex)
  local acc=accentHex or "84f5ed"
  btn.BackgroundColor3=C(active and "0d1d2a" or "060d14")
  btn.BackgroundTransparency=active and .22 or .34
  btn.TextColor3=C(active and "f2f6fa" or "9ab0c0")
  st.Color=C(acc)
  st.Transparency=active and .28 or .70
  bar.BackgroundColor3=C(acc)
  bar.Visible=active
 end

 updateHotbar=function()
  local spec=getToolSpec()
  local accent=spec.accent or "84f5ed"
  local isHands=equippedTool=="Hands"
  slotDrill.Text="[2]  "..getToolShort(spec)
  styleSlot(slotHands,stHands,barHands,isHands,"84f5ed")
  styleSlot(slotDrill,stDrill,barDrill,not isHands,accent)
  if isHands then slotDrill.TextColor3=C(accent):Lerp(C("dce6ef"),.55) end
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

 -- 2. Dynamic 4-Tier Hand Mining Tool Model + Beam & Spark Fx
 local drillModel=Instance.new("Model")
 drillModel.Name="HandMiningTool"
 local staticParts={}
 local spinParts={}
 local counterSpinParts={}
 local ringSpinParts={}
 local glowCells={}
 local emitterCore=nil
 local currentToolTier=0
 local currentToolSpec=getToolSpec(1)
 local A=CFrame.Angles

 local function makeToolPart(name,size,hex,mat,shape,trans)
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
 local function addStatic(name,localCF,size,hex,mat,shape,trans)
  local p=makeToolPart(name,size,hex,mat,shape,trans)
  table.insert(staticParts,{part=p,cf=localCF})
  return p
 end
 local function addSpin(name,localCF,size,hex,mat,shape,trans)
  local p=makeToolPart(name,size,hex,mat,shape,trans)
  table.insert(spinParts,{part=p,cf=localCF})
  return p
 end
 local function addCounterSpin(name,localCF,size,hex,mat,shape,trans)
  local p=makeToolPart(name,size,hex,mat,shape,trans)
  table.insert(counterSpinParts,{part=p,cf=localCF})
  return p
 end
 local function addRingPart(list,name,localCF,size,hex,mat,shape,trans)
  local p=makeToolPart(name,size,hex,mat,shape,trans)
  table.insert(list,{part=p,cf=localCF})
  return p
 end

 local function buildPickaxe()
  -- Sculpted titanium shaft angled slightly upright in view
  addStatic("ShaftCore",F(0,-.08,.04)*A(.22,0,0),V(.064,.96,.068),"9aa9b5",Enum.Material.Metal)
  addStatic("ShaftSpine",F(0,-.06,.076)*A(.22,0,0),V(.028,.88,.024),"4c5c6b",Enum.Material.Metal)
  -- Insulated dark rubberized grip & ribbed rings
  addStatic("Grip",F(0,-.34,.10)*A(.22,0,0),V(.082,.42,.088),"19212a",Enum.Material.SmoothPlastic)
  for i=0,3 do
   addStatic("GripBand"..i,F(0,-.20-i*.09,.068+i*.02)*A(.22,0,0),V(.090,.022,.096),"2c3945",Enum.Material.SmoothPlastic)
  end
  addStatic("Pommel",F(0,-.56,.148)*A(.22,0,0),V(.098,.052,.106),"b88446",Enum.Material.Metal)
  -- Brass collar & reinforced head mount
  addStatic("CollarLower",F(0,.26,-.036)*A(.22,0,0),V(.092,.065,.098),"c9924a",Enum.Material.Metal)
  addStatic("CollarUpper",F(0,.34,-.054)*A(.22,0,0),V(.105,.095,.118),"d6a15c",Enum.Material.Metal)
  local led=addStatic("SurveyLED",F(0,.31,.015)*A(.22,0,0),V(.042,.024,.02),"ffb971",Enum.Material.Neon)
  table.insert(glowCells,led)
  -- Forged steel double-headed pickaxe
  addStatic("HeadHub",F(0,.41,-.072)*A(.22,0,0),V(.11,.125,.24),"3a4856",Enum.Material.Metal)
  addStatic("HeadCheekL",F(-.06,.41,-.072)*A(.22,0,0),V(.02,.085,.18),"6d7d8c",Enum.Material.Metal)
  addStatic("HeadCheekR",F(.06,.41,-.072)*A(.22,0,0),V(.02,.085,.18),"6d7d8c",Enum.Material.Metal)
  -- Forward curved tungsten pick beak
  addStatic("PickFwd1",F(0,.42,-.24)*A(.12,0,0),V(.072,.088,.22),"526270",Enum.Material.Metal)
  addStatic("PickFwd2",F(0,.39,-.42)*A(-.08,0,0),V(.052,.064,.20),"6a7b8a",Enum.Material.Metal)
  addStatic("PickFwd3",F(0,.33,-.57)*A(-.28,0,0),V(.036,.042,.15),"2b3640",Enum.Material.Metal)
  emitterCore=addStatic("PickTipFwd",F(0,.265,-.665)*A(-.36,0,0),V(.032,.032,.095),"ffb971",Enum.Material.Neon)
  table.insert(glowCells,emitterCore)
  -- Rear forged chisel / adze blade
  addStatic("PickBack1",F(0,.42,.11)*A(.30,0,0),V(.074,.082,.18),"526270",Enum.Material.Metal)
  addStatic("PickBack2",F(0,.40,.25)*A(.48,0,0),V(.086,.048,.16),"687987",Enum.Material.Metal)
  local rearEdge=addStatic("PickTipBack",F(0,.35,.34)*A(.56,0,0),V(.092,.024,.045),"ffb971",Enum.Material.Neon)
  table.insert(glowCells,rearEdge)
 end

 local function buildDrill1()
  -- Compact cyan industrial rotary drill (Mk-I Core Drill)
  addStatic("Grip",F(0,-.24,.18)*A(.28,0,0),V(.105,.34,.135),"1e2832",Enum.Material.SmoothPlastic)
  addStatic("GripPommel",F(0,-.41,.22)*A(.28,0,0),V(.122,.05,.165),"334250",Enum.Material.Metal)
  addStatic("GuardBottom",F(0,-.24,-.02),V(.044,.024,.22),"283440",Enum.Material.Metal)
  addStatic("GuardFront",F(0,-.17,-.12),V(.044,.13,.024),"283440",Enum.Material.Metal)
  addStatic("Trigger",F(0,-.15,.03)*A(.24,0,0),V(.036,.085,.036),"d9873e",Enum.Material.Metal)
  addStatic("Chassis",F(0,0,0),V(.20,.21,.58),"4c5b69",Enum.Material.Metal)
  addStatic("ChassisTop",F(0,.12,.02),V(.12,.048,.50),"6e7e8c",Enum.Material.Metal)
  addStatic("ChassisSideL",F(-.11,-.01,.02),V(.03,.13,.46),"2b3742",Enum.Material.Metal)
  addStatic("ChassisSideR",F(.11,-.01,.02),V(.03,.13,.46),"2b3742",Enum.Material.Metal)
  for i,z in {-0.14,-0.22,-0.30} do
   addStatic("CoolRib"..i,F(0,.005,z),V(.24,.195,.038),"c9743b",Enum.Material.Metal)
  end
  local pCell=addStatic("PowerCell",F(0,.11,.10)*A(0,math.pi/2,0),V(.29,.10,.10),"68ede7",Enum.Material.Neon,Enum.PartType.Cylinder)
  table.insert(glowCells,pCell)
  addStatic("CellCapRear",F(0,.11,.25)*A(0,math.pi/2,0),V(.04,.118,.118),"222d38",Enum.Material.Metal,Enum.PartType.Cylinder)
  addStatic("CellCapFront",F(0,.11,-.05)*A(0,math.pi/2,0),V(.04,.118,.118),"222d38",Enum.Material.Metal,Enum.PartType.Cylinder)
  local statusLed=addStatic("StatusLED",F(0,.05,.295),V(.075,.028,.018),"68ede7",Enum.Material.Neon)
  table.insert(glowCells,statusLed)
  addStatic("Shroud",F(0,0,-.38)*A(0,math.pi/2,0),V(.16,.23,.23),"33414f",Enum.Material.Metal,Enum.PartType.Cylinder)
  addStatic("ShroudRim",F(0,0,-.455)*A(0,math.pi/2,0),V(.036,.245,.245),"1b242e",Enum.Material.Metal,Enum.PartType.Cylinder)
  addStatic("ProngL",F(-.115,-.03,-.50),V(.028,.03,.17),"5c6b78",Enum.Material.Metal)
  addStatic("ProngR",F(.115,-.03,-.50),V(.028,.03,.17),"5c6b78",Enum.Material.Metal)
  addSpin("AugerRing",F(0,0,-.49)*A(0,math.pi/2,0),V(.08,.18,.18),"5a6975",Enum.Material.Metal,Enum.PartType.Cylinder)
  addSpin("AugerTaper1",F(0,0,-.57)*A(0,math.pi/2,0),V(.11,.145,.145),"768694",Enum.Material.Metal,Enum.PartType.Cylinder)
  addSpin("AugerTaper2",F(0,0,-.67)*A(0,math.pi/2,0),V(.11,.108,.108),"8c9ca8",Enum.Material.Metal,Enum.PartType.Cylinder)
  addSpin("AugerTaper3",F(0,0,-.77)*A(0,math.pi/2,0),V(.11,.072,.072),"a0b0bc",Enum.Material.Metal,Enum.PartType.Cylinder)
  addSpin("AugerNose",F(0,0,-.86)*A(0,math.pi/2,0),V(.09,.044,.044),"687784",Enum.Material.Metal,Enum.PartType.Cylinder)
  for fi=0,2 do
   local baseAng=fi*(math.pi*2/3)
   for si=0,2 do
    local zPos=-.52-si*.12
    local rOff=.072-si*.016
    local twist=baseAng+si*.68
    addSpin("Flute"..fi.."_"..si,F(math.cos(twist)*rOff,math.sin(twist)*rOff,zPos)*A(0,0,twist)*A(.48,0,0),V(.036,.018,.125),"d68942",Enum.Material.Metal)
   end
  end
  emitterCore=addSpin("EmitterCore",F(0,0,-.925),V(.072,.072,.072),"68ede7",Enum.Material.Neon,Enum.PartType.Ball)
  table.insert(glowCells,emitterCore)
 end

 local function buildDrill2()
  -- Heavy dual-coil amber/gold plasma drill (Mk-II Plasma Bore)
  addStatic("Grip",F(0,-.27,.20)*A(.28,0,0),V(.12,.38,.15),"1c232b",Enum.Material.SmoothPlastic)
  addStatic("GripPommel",F(0,-.46,.25)*A(.28,0,0),V(.14,.06,.19),"d48d3a",Enum.Material.Metal)
  addStatic("Guard",F(0,-.26,-.02),V(.05,.028,.26),"2b3440",Enum.Material.Metal)
  addStatic("Trigger",F(0,-.17,.04)*A(.24,0,0),V(.04,.095,.04),"ffb95c",Enum.Material.Neon)
  -- Wide gunmetal housing + rear plasma capacitor
  addStatic("BodyCore",F(0,0,.02),V(.28,.26,.68),"313c47",Enum.Material.Metal)
  addStatic("BodyTop",F(0,.145,.04),V(.20,.055,.60),"63707d",Enum.Material.Metal)
  addStatic("RearCap",F(0,.02,.39)*A(0,math.pi/2,0),V(.14,.22,.22),"232c36",Enum.Material.Metal,Enum.PartType.Cylinder)
  local rearGlow=addStatic("RearCore",F(0,.02,.465),V(.11,.08,.02),"ffb95c",Enum.Material.Neon)
  table.insert(glowCells,rearGlow)
  -- Dual glowing amber plasma coils on left & right rails
  for _,side in {-1,1} do
   addStatic("Rail"..side,F(side*.175,0,-.12),V(.048,.12,.76),"4c5966",Enum.Material.Metal)
   local coil=addStatic("Coil"..side,F(side*.16,.05,-.02)*A(0,math.pi/2,0),V(.44,.078,.078),"ffb95c",Enum.Material.Neon,Enum.PartType.Cylinder)
   table.insert(glowCells,coil)
   addStatic("Fin"..side.."A",F(side*.205,-.06,.06),V(.05,.04,.24),"d48d3a",Enum.Material.Metal)
   addStatic("Fin"..side.."B",F(side*.205,-.06,-.24),V(.05,.04,.22),"d48d3a",Enum.Material.Metal)
  end
  addStatic("BarrelBase",F(0,0,-.40)*A(0,math.pi/2,0),V(.20,.26,.26),"262f38",Enum.Material.Metal,Enum.PartType.Cylinder)
  addStatic("BarrelTrim",F(0,0,-.49)*A(0,math.pi/2,0),V(.045,.285,.285),"c98234",Enum.Material.Metal,Enum.PartType.Cylinder)
  -- Counter-rotating dual focus rings + glowing plasma auger
  for i=0,3 do
   local ang=i*(math.pi/2)
   addSpin("RingA_Seg"..i,F(math.cos(ang)*.165,math.sin(ang)*.165,-.62)*A(0,0,ang),V(.045,.11,.07),"e3a14f",Enum.Material.Metal)
   local aGlow=addSpin("RingA_Glow"..i,F(math.cos(ang+.785)*.148,math.sin(ang+.785)*.148,-.62)*A(0,0,ang+.785),V(.028,.06,.038),"ffb95c",Enum.Material.Neon)
   table.insert(glowCells,aGlow)
  end
  for i=0,5 do
   local ang=i*(math.pi/3)
   addCounterSpin("RingB_Seg"..i,F(math.cos(ang)*.135,math.sin(ang)*.135,-.82)*A(0,0,ang),V(.036,.075,.06),"5c6a78",Enum.Material.Metal)
   local bGlow=addCounterSpin("RingB_Glow"..i,F(math.cos(ang+.52)*.122,math.sin(ang+.52)*.122,-.82)*A(0,0,ang+.52),V(.022,.042,.03),"ffe094",Enum.Material.Neon)
   table.insert(glowCells,bGlow)
  end
  addSpin("PlasmaShaft",F(0,0,-.72)*A(0,math.pi/2,0),V(.46,.072,.072),"ffb95c",Enum.Material.Neon,Enum.PartType.Cylinder)
  emitterCore=addSpin("EmitterCore",F(0,0,-.98),V(.11,.11,.11),"ffe39c",Enum.Material.Neon,Enum.PartType.Ball)
  table.insert(glowCells,emitterCore)
 end

 local function buildDrill3()
  -- Sleek violet/cyan quantum extraction lance (Mk-III Quantum Extractor)
  addStatic("Grip",F(0,-.26,.22)*A(.30,0,0),V(.10,.36,.13),"171422",Enum.Material.SmoothPlastic)
  addStatic("GripTrim",F(0,-.43,.265)*A(.30,0,0),V(.118,.042,.155),"9f7aea",Enum.Material.Metal)
  -- Sculpted obsidian & porcelain-white rail lance chassis
  addStatic("LanceCore",F(0,0,.04),V(.18,.19,.74),"1d192c",Enum.Material.Metal)
  addStatic("ShellTop",F(0,.105,-.02),V(.16,.042,.78),"d7d2ea",Enum.Material.SmoothPlastic)
  addStatic("ShellBot",F(0,-.105,.04),V(.13,.036,.58),"d7d2ea",Enum.Material.SmoothPlastic)
  for _,side in {-1,1} do
   addStatic("WingFin"..side,F(side*.155,.01,-.04)*A(0,0,side*.24),V(.08,.024,.66),"d7d2ea",Enum.Material.SmoothPlastic)
   addStatic("RailLance"..side,F(side*.115,0,-.58),V(.032,.042,.66),"362f4d",Enum.Material.Metal)
   local railGlow=addStatic("RailNeon"..side,F(side*.115,0,-.58),V(.018,.018,.62),"c6a4ff",Enum.Material.Neon)
   table.insert(glowCells,railGlow)
  end
  local coreChamber=addStatic("QuantumChamber",F(0,.03,.08)*A(0,math.pi/2,0),V(.38,.115,.115),"c6a4ff",Enum.Material.Neon,Enum.PartType.Cylinder)
  table.insert(glowCells,coreChamber)
  local innerCyan=addStatic("QuantumCyan",F(0,.03,.08)*A(0,math.pi/2,0),V(.20,.13,.13),"68ede7",Enum.Material.Neon,Enum.PartType.Cylinder)
  table.insert(glowCells,innerCyan)
  -- Triple rotating energy rings at Z = -0.52, -0.74, -0.96
  local ringSpecs={
   {z=-.52,r=.19,col="c6a4ff",list={}},
   {z=-.74,r=.155,col="68ede7",list={}},
   {z=-.96,r=.12,col="d9c2ff",list={}},
  }
  for ri,rs in ipairs(ringSpecs) do
   for si=0,5 do
    local ang=si*(math.pi/3)
    local p=addRingPart(rs.list,"QRing"..ri.."_"..si,F(math.cos(ang)*rs.r,math.sin(ang)*rs.r,rs.z)*A(0,0,ang),V(.022,.072*(1-ri*.12),.036),rs.col,Enum.Material.Neon)
    table.insert(glowCells,p)
   end
   table.insert(ringSpinParts,{parts=rs.list,speed=(ri%2==0 and -1 or 1)*(2.8+ri*1.15),tilt=(ri==2 and .28 or ri==3 and -.34 or .12),angle=ri*1.1})
  end
  local rearLed=addStatic("RearQuantumLED",F(0,.04,.415),V(.08,.045,.02),"68ede7",Enum.Material.Neon)
  table.insert(glowCells,rearLed)
  emitterCore=addStatic("EmitterCore",F(0,0,-1.08),V(.115,.115,.115),"e4d4ff",Enum.Material.Neon,Enum.PartType.Ball)
  table.insert(glowCells,emitterCore)
 end

 local function rebuildHandTool(tier)
  tier=math.clamp(math.floor(tonumber(tier) or 1),1,4)
  if currentToolTier==tier and #staticParts>0 then return end
  drillModel:ClearAllChildren()
  table.clear(staticParts)
  table.clear(spinParts)
  table.clear(counterSpinParts)
  table.clear(ringSpinParts)
  table.clear(glowCells)
  emitterCore=nil
  currentToolTier=tier
  currentToolSpec=getToolSpec(tier)
  local style=currentToolSpec.style
  if style=="pickaxe" then
   buildPickaxe()
  elseif style=="drill2" then
   buildDrill2()
  elseif style=="drill3" then
   buildDrill3()
  else
   buildDrill1()
  end
 end
 rebuildHandTool(getToolTier())

 local beamPart=Instance.new("Part")
 beamPart.Name="MiningBeam"
 beamPart.Shape=Enum.PartType.Cylinder
 beamPart.Material=Enum.Material.Neon
 beamPart.Color=C("68ede7")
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

 local function spawnPickaxeSparks(pos,accentHex)
  local colA=C(accentHex or "ffb971")
  local colB=C("fff0c8")
  local flash=Instance.new("Part")
  flash.Shape=Enum.PartType.Ball
  flash.Size=V(.38,.38,.38)
  flash.Color=colB
  flash.Material=Enum.Material.Neon
  flash.Anchored=true flash.CanCollide=false flash.CanQuery=false flash.CanTouch=false flash.CastShadow=false
  flash.Position=pos
  flash.Parent=workspace
  local fl=Instance.new("PointLight",flash)
  fl.Color=colA fl.Range=10 fl.Brightness=4
  tweenService:Create(flash,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V(1.15,1.15,1.15),Transparency=1}):Play()
  tweenService:Create(fl,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Brightness=0}):Play()
  debris:AddItem(flash,.2)
  for i=1,7 do
   local dir=V(math.random()-.5,math.random()*.75+.15,math.random()-.5)
   dir=dir.Magnitude>1e-3 and dir.Unit or V(0,1,0)
   local sp=Instance.new("Part")
   sp.Shape=Enum.PartType.Block
   sp.Size=V(.06,.06,.38+math.random()*.28)
   sp.Color=i%2==0 and colA or colB
   sp.Material=Enum.Material.Neon
   sp.Anchored=true sp.CanCollide=false sp.CanQuery=false sp.CanTouch=false sp.CastShadow=false
   sp.CFrame=CFrame.lookAt(pos+dir*.18,pos+dir)
   sp.Parent=workspace
   local dist=1.8+math.random()*2.4
   tweenService:Create(sp,TweenInfo.new(.28+math.random()*.12,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
    CFrame=CFrame.lookAt(pos+dir*dist,pos+dir*(dist+1)),
    Size=V(0,0,0),
    Transparency=1,
   }):Play()
   debris:AddItem(sp,.45)
  end
 end

 local digRayParams=RaycastParams.new()
 digRayParams.FilterType=Enum.RaycastFilterType.Include
 local function refreshDigRayParams()
  local inc={workspace.Terrain}
  local shop=workspace:FindFirstChild("MiningShop")
  if shop then table.insert(inc,shop) end
  digRayParams.FilterDescendantsInstances=inc
 end
 refreshDigRayParams()

 local swingPhase,swingActive,swingDidHit=0,false,false
 stopDigging=function()
  digging=false
  pickSwingQueued=false
  swingPhase=0
  swingActive=false
  swingDidHit=false
  beamPart.Parent=nil
  sparkPart.Parent=nil
 end

 pl:GetAttributeChangedSignal("ToolTier"):Connect(function()
  rebuildHandTool(getToolTier())
  swingPhase=0 swingActive=false swingDidHit=false
  beamPart.Parent=nil sparkPart.Parent=nil
  updateHotbar()
  if invRefreshTools then invRefreshTools() end
 end)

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

 -- 3. Minimalist Star Citizen Inventory Drawer (660x540)
 local MODULES={
  {"Hull","Stock1"},{"Cockpit","Stock2"},{"Reactor","Stock3"},
  {"Gyro","Stock4"},{"Retro","Stock5"},{"O2 Tank","Stock6"},
  {"Fuel Tank","Stock7"},{"Cargo Pod","Stock8"},{"Mining Drill","Stock9"},
  {"Battery Pack","Stock10"},{"Solar Gen","Stock11"},{"Crew Seat","Stock12"},
  {"Roaster","Stock13"},{"Infuser","Stock14"},{"Spotlight","Stock15"},
  {"Armor Wing","Stock16"},{"Shield Cap","Stock17"},
 }
 local COMM_LABELS={
  Ore="ORE",
  Coffee="RAW COFFEE",
  RoastedCoffee="ROASTED",
  GroundCoffee="GROUND",
  InfusedCoffee="INFUSED",
  RefinedAlloy="REFINED ALLOY",
 }
 closeInv=function()
  if not invOpen then return end
  invOpen=false
  invRefreshTools=nil
  if invFrame then
   setGuiModal(invFrame,false)
   invFrame:Destroy() invFrame=nil
  end
  context:UnbindAction("InventoryPanel")
  prompts.Enabled=not waking
  local char=pl.Character
  local inCraft=char and (char:GetAttribute("Piloting") or char:GetAttribute("Flying"))
  if not menu and not tablet.active() and not wrist.active() and not scope and not inCraft then
   lockTrueFP(true)
  end
 end

 local function openInv()
  if invOpen then closeInv() return end
  if menu then closeMenu() end
  if wrist.active() then wrist.close() end
  if lbOpen and closeLb then closeLb() end
  stopDigging()
  invOpen=true
  local hooks={}
  local ok,err=pcall(function()
  local frame=Instance.new("Frame",gui)
  frame.Name="InventoryDrawer"
  frame.Size=UDim2.fromOffset(660,688)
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
  sc.Scale=math.min(1.12,vp.X/700,vp.Y/724)
  invFrame=frame
  frame.Destroying:Connect(function()
   for _,h in hooks do h:Disconnect() end
   table.clear(hooks)
  end)

  local title=ui(frame,"ASTER   /   INVENTORY & LOADOUT",24,14,480,34)
  title.BackgroundTransparency=1 title.TextXAlignment=Enum.TextXAlignment.Left
  title.TextColor3=C("84f5ed") title.Font=Enum.Font.GothamBold title.TextSize=15
  local div=Instance.new("Frame",frame)
  div.Size=UDim2.new(1,-48,0,1) div.Position=UDim2.fromOffset(24,52)
  div.BackgroundColor3=C("84f5ed") div.BackgroundTransparency=.78 div.BorderSizePixel=0
  local xBtn=ui(frame,"X",600,15,36,32,closeInv)
  xBtn.Modal=false xBtn.Font=Enum.Font.GothamBold xBtn.TextSize=13
  xBtn.TextColor3=C("dce6ef") xBtn.BackgroundColor3=C("0f1d29") xBtn.BackgroundTransparency=.28
  corner(xBtn,2) hairline(xBtn,"84f5ed",.7)

  local function secHead(txt,x,y,w,align)
   local l=ui(frame,txt,x,y,w,16)
   l.BackgroundTransparency=1 l.Font=Enum.Font.GothamBold l.TextSize=10
   l.TextColor3=C("7f9aad") l.TextXAlignment=align or Enum.TextXAlignment.Left
   return l
  end

  -- Section 1: MINING TOOL TIER
  secHead("MINING TOOL TIER",24,58,240)
  local toolCard=Instance.new("Frame",frame)
  toolCard.Position=UDim2.fromOffset(24,76) toolCard.Size=UDim2.fromOffset(612,58)
  toolCard.BackgroundColor3=C("0a1520") toolCard.BackgroundTransparency=.28 toolCard.BorderSizePixel=0
  corner(toolCard,2)
  local tcStroke=hairline(toolCard,"84f5ed",.72)
  local tcBar=accentBar(toolCard,"84f5ed",.15,"left")
  local tName=ui(toolCard,"T1 Survey Pickaxe",18,8,330,22)
  tName.BackgroundTransparency=1 tName.Font=Enum.Font.GothamBold tName.TextSize=14
  tName.TextColor3=C("f2f6fa") tName.TextXAlignment=Enum.TextXAlignment.Left
  local unlockBadge=ui(toolCard,"SHIP DRILL UNLOCKED",316,10,152,18)
  unlockBadge.BackgroundColor3=C("241a38") unlockBadge.BackgroundTransparency=.15
  unlockBadge.Font=Enum.Font.GothamBold unlockBadge.TextSize=9 unlockBadge.TextColor3=C("c6a4ff")
  unlockBadge.Visible=false
  corner(unlockBadge,2) hairline(unlockBadge,"c6a4ff",.45)
  local tDesc=ui(toolCard,"",18,32,450,18)
  tDesc.BackgroundTransparency=1 tDesc.Font=Enum.Font.GothamMedium tDesc.TextSize=11
  tDesc.TextColor3=C("8fa8b8") tDesc.TextXAlignment=Enum.TextXAlignment.Left
  local eqBtn=ui(toolCard,"EQUIP",486,11,110,36,function()
   setEquippedTool(equippedTool=="HandDrill" and "Hands" or "HandDrill")
  end)
  eqBtn.Modal=false eqBtn.Font=Enum.Font.GothamBold eqBtn.TextSize=12
  corner(eqBtn,2)
  local footer=ui(frame,"",24,664,612,16)
  footer.BackgroundTransparency=1 footer.Font=Enum.Font.GothamMedium footer.TextSize=10
  footer.TextColor3=C("6a8394")
  invRefreshTools=function()
   local tier=getToolTier()
   local spec=getToolSpec(tier)
   local acc=spec.accent or "84f5ed"
   local eq=equippedTool=="HandDrill"
   tName.Text=string.format("T%d  %s",tier,spec.name)
   tName.TextColor3=C(acc):Lerp(C("f2f6fa"),.45)
   tDesc.Text=string.format("%d SU range  •  %.1f SU bore  •  %d-%d kg/hit  •  %.2fs cycle",spec.range,spec.radius,spec.minYield,spec.maxYield,spec.cooldown)
   unlockBadge.Visible=(tier>=4 or spec.unlocksShipDrill==true)
   eqBtn.Text=eq and "UNEQUIP" or "EQUIP"
   glassBtn(eqBtn,eq,acc,"f2f6fa")
   tcStroke.Color=C(acc)
   tcStroke.Transparency=eq and .32 or .68
   tcBar.BackgroundColor3=C(eq and acc or "4a6170")
   tcBar.BackgroundTransparency=eq and .06 or .45
   footer.Text=string.format("I / X CLOSE   •   [1] HANDS   •   [2] %s   •   RMB / USE CONSUMABLES",getToolShort(spec))
  end
  invRefreshTools()

  -- Section 2: ORE & COFFEE GRADES (with Credits & Bank summary in header)
  secHead("CARGO & COMMODITIES",24,142,240)
  local bankReadout=secHead("CREDITS 0 SC   •   BANK 0 SC",276,142,360,Enum.TextXAlignment.Right)
  bankReadout.TextColor3=C("8ef0b8")
  local function syncFunds()
   bankReadout.Text=string.format("CREDITS %s SC   •   BANK %s SC",fmtVal(pl:GetAttribute("Credits") or 0),fmtVal(pl:GetAttribute("Bank") or 0))
  end
  syncFunds()
  table.insert(hooks,pl:GetAttributeChangedSignal("Credits"):Connect(syncFunds))
  table.insert(hooks,pl:GetAttributeChangedSignal("Bank"):Connect(syncFunds))

  local commList=catalog.commodities or {}
  local nComm=math.max(1,#commList)
  local commGap=nComm>5 and 6 or 8
  local commW=math.floor((612-commGap*(nComm-1))/nComm)
  local commStep=commW+commGap
  for i,comm in ipairs(commList) do
   local acc=comm.color or "84f5ed"
   local tile=Instance.new("Frame",frame)
   tile.Position=UDim2.fromOffset(24+(i-1)*commStep,160)
   tile.Size=UDim2.fromOffset(commW,62)
   tile.BackgroundColor3=C("0a1520") tile.BackgroundTransparency=.30 tile.BorderSizePixel=0
   corner(tile,2) hairline(tile,acc,.72) accentBar(tile,acc,.14,"top")
   local lbl=ui(tile,COMM_LABELS[comm.key] or string.upper(comm.key),7,8,commW-12,13)
   lbl.BackgroundTransparency=1 lbl.Font=Enum.Font.GothamBold lbl.TextSize=nComm>5 and 8 or 9
   lbl.TextTruncate=Enum.TextTruncate.AtEnd
   lbl.TextColor3=C("8fa8b8") lbl.TextXAlignment=Enum.TextXAlignment.Left
   local val=ui(tile,"0",7,22,commW-12,22)
   val.BackgroundTransparency=1 val.Font=Enum.Font.GothamBold val.TextSize=nComm>5 and 15 or 18
   val.TextColor3=C("f2f6fa") val.TextXAlignment=Enum.TextXAlignment.Left
   local priceLbl=ui(tile,tostring(comm.sell).." SC/"..(comm.unit or "kg"),7,45,commW-12,12)
   priceLbl.BackgroundTransparency=1 priceLbl.Font=Enum.Font.GothamMedium priceLbl.TextSize=9
   priceLbl.TextColor3=C(acc) priceLbl.TextXAlignment=Enum.TextXAlignment.Left
   local function sync() val.Text=fmtVal(pl:GetAttribute(comm.key) or 0).." "..(comm.unit or "kg") end
   sync()
   table.insert(hooks,pl:GetAttributeChangedSignal(comm.key):Connect(sync))
  end

  -- Section 2B: ALBA & JAVA COFFEE GRADES + SHIP CARGO TRANSFER
  local function fmtGrams(g)
   g=tonumber(g) or 0
   if g>=1000 then return string.format("%.2f kg",g/1000) end
   return string.format("%d g",math.floor(g+.5))
  end
  secHead("ALBA & JAVA COFFEE GRADES",24,232,240)
  local cargoReadout=secHead("SHIP CARGO   0.00 kg",276,232,360,Enum.TextXAlignment.Right)
  cargoReadout.TextColor3=C("68ede7")
  local function syncShipCargo()
   local kg=tonumber(pl:GetAttribute("ShipCargoKg")) or 0
   cargoReadout.Text=string.format("SHIP CARGO   %.2f kg",kg)
   cargoReadout.TextColor3=C(kg>0 and "68ede7" or "7f9aad")
  end
  syncShipCargo()
  table.insert(hooks,pl:GetAttributeChangedSignal("ShipCargoKg"):Connect(syncShipCargo))

  local GRADE_SHORT={
   AlbaRaw="ALBA RAW",AlbaRoasted="ALBA RST",AlbaGround="ALBA GRD",AlbaInfused="ALBA INF",
   JavaRaw="JAVA RAW",JavaRoasted="JAVA RST",JavaGround="JAVA GRD",JavaInfused="JAVA INF",
  }
  local gradeList=catalog.coffeeGrades or {
   {key="AlbaRaw",color="d2a97e"},{key="AlbaRoasted",color="ffb971"},
   {key="AlbaGround",color="68ede7"},{key="AlbaInfused",color="ff8a5b"},
   {key="JavaRaw",color="a4d4a2"},{key="JavaRoasted",color="66e896"},
   {key="JavaGround",color="66f5d5"},{key="JavaInfused",color="c6a4ff"},
  }
  local nGrades=math.max(1,#gradeList)
  local gradeGap=5
  local gradeW=math.floor((612-gradeGap*(nGrades-1))/nGrades)
  for i,gr in ipairs(gradeList) do
   local acc=gr.color or "d2a97e"
   local tile=Instance.new("Frame",frame)
   tile.Position=UDim2.fromOffset(24+(i-1)*(gradeW+gradeGap),250)
   tile.Size=UDim2.fromOffset(gradeW,42)
   tile.BackgroundColor3=C("0a1520") tile.BackgroundTransparency=.30 tile.BorderSizePixel=0
   corner(tile,2) hairline(tile,acc,.74) accentBar(tile,acc,.16,"top")
   local lbl=ui(tile,GRADE_SHORT[gr.key] or string.upper(gr.key),4,5,gradeW-8,12)
   lbl.BackgroundTransparency=1 lbl.Font=Enum.Font.GothamBold lbl.TextSize=8
   lbl.TextTruncate=Enum.TextTruncate.AtEnd lbl.TextColor3=C("8fa8b8")
   lbl.TextXAlignment=Enum.TextXAlignment.Left
   local val=ui(tile,"0 g",4,19,gradeW-8,18)
   val.BackgroundTransparency=1 val.Font=Enum.Font.GothamBold val.TextSize=11
   val.TextColor3=C("f2f6fa") val.TextXAlignment=Enum.TextXAlignment.Left
   local function sync()
    local g=tonumber(pl:GetAttribute(gr.key)) or 0
    val.Text=fmtGrams(g)
    val.TextColor3=C(g>0 and acc or "6a8394"):Lerp(C("f2f6fa"),g>0 and .45 or 0)
   end
   sync()
   table.insert(hooks,pl:GetAttributeChangedSignal(gr.key):Connect(sync))
  end

  local depBtn=ui(frame,"DEPOSIT ALL TO SHIP",24,297,301,26,function()
   signal:FireServer("Dock","TransferCargo",0,"DepositAll")
  end)
  depBtn.Modal=false depBtn.Font=Enum.Font.GothamBold depBtn.TextSize=10 corner(depBtn,2)
  glassBtn(depBtn,false,"66e896","a8f5c4")
  local wdBtn=ui(frame,"WITHDRAW ALL",335,297,301,26,function()
   signal:FireServer("Dock","TransferCargo",0,"WithdrawAll")
  end)
  wdBtn.Modal=false wdBtn.Font=Enum.Font.GothamBold wdBtn.TextSize=10 corner(wdBtn,2)
  glassBtn(wdBtn,false,"ffb971","ffe0b2")

  -- Section 2C: CONSUMABLES (Right-Click or click USE to consume)
  secHead("CONSUMABLES  •  RIGHT-CLICK TO USE",24,332,368)
  local consReadout=secHead("0 OWNED",396,332,240,Enum.TextXAlignment.Right)
  consReadout.TextColor3=C("ff9ed2")

  local consScroll=Instance.new("ScrollingFrame",frame)
  consScroll.Position=UDim2.fromOffset(24,350)
  consScroll.Size=UDim2.fromOffset(612,88)
  consScroll.CanvasSize=UDim2.new(0,0,0,0)
  consScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
  consScroll.ScrollBarThickness=4
  consScroll.ScrollBarImageColor3=C("ff9ed2")
  consScroll.BackgroundColor3=C("0a1520")
  consScroll.BackgroundTransparency=.45
  consScroll.BorderSizePixel=0
  corner(consScroll,2)
  hairline(consScroll,"84f5ed",.84)
  local consGrid=Instance.new("UIGridLayout",consScroll)
  consGrid.CellSize=UDim2.fromOffset(296,39)
  consGrid.CellPadding=UDim2.fromOffset(8,4)
  consGrid.SortOrder=Enum.SortOrder.LayoutOrder
  local consPad=Instance.new("UIPadding",consScroll)
  consPad.PaddingLeft=UDim.new(0,4)
  consPad.PaddingRight=UDim.new(0,8)
  consPad.PaddingTop=UDim.new(0,3)
  consPad.PaddingBottom=UDim.new(0,3)

  local consEmpty=ui(frame,"Visit Vending or Coffee Street Food to stock up",24,350,612,88)
  consEmpty.BackgroundTransparency=1
  consEmpty.Font=Enum.Font.GothamMedium
  consEmpty.TextSize=11
  consEmpty.TextColor3=C("6a8394")
  consEmpty.Visible=false
  consEmpty.ZIndex=3

  local consList=catalog.consumables or {}
  local consCards={}
  vState.invGen+=1
  local myInvGen=vState.invGen
  local invPreviewJobs={}
  local function queueInvPreviews(jobs)
   if #jobs==0 then return end
   task.spawn(function()
    for i,job in ipairs(jobs) do
     if not invOpen or vState.invGen~=myInvGen then return end
     if job.vp and job.vp.Parent and capitalBlocks then
      if job.blockId and capitalBlocks.renderPreview then
       pcall(capitalBlocks.renderPreview,job.vp,job.blockId)
      elseif job.itemType and capitalBlocks.renderItemPreview then
       pcall(capitalBlocks.renderItemPreview,job.vp,job.itemType,job.itemKey)
      end
     end
     if i%8==0 then task.wait() end
    end
   end)
  end
  local function makeInvThumb(parent,accHex,sz,px,py)
   local box=Instance.new("Frame",parent)
   box.Position=UDim2.fromOffset(px,py) box.Size=UDim2.fromOffset(sz,sz)
   box.BackgroundColor3=C("0d1924") box.BackgroundTransparency=.12 box.BorderSizePixel=0
   corner(box,6) hairline(box,accHex or "84f5ed",.45)
   local vp=Instance.new("ViewportFrame",box)
   vp.Size=UDim2.fromScale(1,1) vp.BackgroundTransparency=1 vp.BorderSizePixel=0
   return vp
  end
  local function refreshConsumables()
   local ownedCount=0
   local totalUnits=0
   for idx,item in ipairs(consList) do
    local n=math.floor(tonumber(pl:GetAttribute(item.key)) or 0)
    local entry=consCards[item.key]
    if n>0 then
     ownedCount+=1
     totalUnits+=n
     if not entry then
      local acc=item.accent or "84f5ed"
      local card=Instance.new("TextButton",consScroll)
      card.LayoutOrder=idx
      card.Size=UDim2.fromOffset(296,39)
      card.Text=""
      card.AutoButtonColor=false
      card.Modal=invOpen
      card.Active=true
      card.BackgroundColor3=C("0f2232")
      card.BackgroundTransparency=.14
      card.BorderSizePixel=0
      corner(card,7)
      hairline(card,acc,.52)
      accentBar(card,acc,.06,"left")

      local vp=makeInvThumb(card,acc,31,6,4)
      table.insert(invPreviewJobs,{vp=vp,itemType="consumable",itemKey=item.key})

      local iName=ui(card,item.name,42,4,164,15)
      iName.BackgroundTransparency=1
      iName.Font=Enum.Font.GothamBold
      iName.TextSize=11
      iName.TextColor3=C("f2f6fa")
      iName.TextXAlignment=Enum.TextXAlignment.Left
      iName.TextTruncate=Enum.TextTruncate.AtEnd

      local iCnt=ui(card,"×"..tostring(n),208,4,34,15)
      iCnt.BackgroundTransparency=1
      iCnt.Font=Enum.Font.GothamBold
      iCnt.TextSize=11
      iCnt.TextColor3=C(acc)
      iCnt.TextXAlignment=Enum.TextXAlignment.Right

      local iDesc=ui(card,item.desc or "",42,21,200,14)
      iDesc.BackgroundTransparency=1
      iDesc.Font=Enum.Font.GothamMedium
      iDesc.TextSize=9
      iDesc.TextColor3=C(acc):Lerp(C("dce6ef"),.42)
      iDesc.TextXAlignment=Enum.TextXAlignment.Left
      iDesc.TextTruncate=Enum.TextTruncate.AtEnd

      local function useItem()
       if (tonumber(pl:GetAttribute(item.key)) or 0)<=0 then return end
       signal:FireServer("UseConsumable",item.key)
       if life and life.sound then life.sound("Cup") end
      end

      card.MouseButton2Click:Connect(useItem)

      local useBtn=Instance.new("TextButton",card)
      useBtn.Position=UDim2.fromOffset(248,8)
      useBtn.Size=UDim2.fromOffset(42,23)
      useBtn.Text="USE"
      useBtn.Font=Enum.Font.GothamBold
      useBtn.TextSize=10
      useBtn.TextColor3=C("08131a")
      useBtn.BackgroundColor3=C(acc)
      useBtn.BackgroundTransparency=.12
      useBtn.BorderSizePixel=0
      useBtn.Modal=invOpen
      useBtn.AutoButtonColor=true
      useBtn.ZIndex=2
      corner(useBtn,2)
      useBtn.Activated:Connect(useItem)

      entry={card=card,count=iCnt}
      consCards[item.key]=entry
     end
     entry.count.Text="×"..tostring(n)
    elseif entry then
     entry.card:Destroy()
     consCards[item.key]=nil
    end
   end
   consEmpty.Visible=(ownedCount==0)
   if ownedCount>0 then
    consReadout.Text=string.format("%d TYPES  •  ×%d",ownedCount,totalUnits)
    consReadout.TextColor3=C("66e896")
   else
    consReadout.Text="0 OWNED"
    consReadout.TextColor3=C("7f9aad")
   end
  end
  for _,item in ipairs(consList) do
   table.insert(hooks,pl:GetAttributeChangedSignal(item.key):Connect(refreshConsumables))
  end
  refreshConsumables()

  -- Section 3: SHIPYARD MODULES (Core 1..17 + owned Capital, Storage, Pipe, Decor, Ramp, Drill & Drive Blocks 18..149 + Companion Bots)
  local modHead=secHead("SHIPYARD MODULES (17 CORE)",24,448,436)
  modHead.TextTruncate=Enum.TextTruncate.AtEnd
  local botReadout=secHead("COMPANION BOTS   0 / 3",464,448,172,Enum.TextXAlignment.Right)
  botReadout.TextColor3=C("9ab8c9")
  local function syncBots()
   local n=tonumber(pl:GetAttribute("CompanionBots")) or 0
   botReadout.Text=string.format("COMPANION BOTS   %d / 3",n)
   botReadout.TextColor3=C(n>0 and "84f5ed" or "7f9aad")
  end
  syncBots()
  table.insert(hooks,pl:GetAttributeChangedSignal("CompanionBots"):Connect(syncBots))

  local modScroll=Instance.new("ScrollingFrame",frame)
  modScroll.Position=UDim2.fromOffset(24,466)
  modScroll.Size=UDim2.fromOffset(612,190)
  modScroll.CanvasSize=UDim2.new(0,0,0,0)
  modScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
  modScroll.ScrollBarThickness=4
  modScroll.ScrollBarImageColor3=C("84f5ed")
  modScroll.BackgroundTransparency=1
  modScroll.BorderSizePixel=0
  local modGrid=Instance.new("UIGridLayout",modScroll)
  modGrid.CellSize=UDim2.fromOffset(194,40)
  modGrid.CellPadding=UDim2.fromOffset(8,6)
  modGrid.SortOrder=Enum.SortOrder.LayoutOrder
  local modPad=Instance.new("UIPadding",modScroll)
  modPad.PaddingRight=UDim.new(0,10)
  modPad.PaddingBottom=UDim.new(0,4)

  local function getModuleSizeBadge(k,spec)
   local isDecor=(spec and spec.isDecor==true) or (k>=106 and k<=115) or (k>=122 and k<=140)
   local isStorage=(spec and spec.isStorage==true) or (spec and spec.role=="cargo") or (k>=116 and k<=121)
   local label
   if capitalBlocks and capitalBlocks.sizeLabel then
    label=capitalBlocks.sizeLabel(spec or k)
   elseif spec and spec.decorSize then
    label=spec.decorSize
   elseif spec and spec.scale=="micro" then
    label="MICRO"
   elseif spec then
    local sx,sy,sz=spec.sx or 1,spec.sy or 1,spec.sz or 1
    if sx==sy and sy==sz then
     label=tostring(sx).."×"..tostring(sz)
    else
     label=tostring(sx).."×"..tostring(sy).."×"..tostring(sz)
    end
   else
    label="1×1"
   end
   local badgeCol
   if label=="MICRO" then
    badgeCol="68ede7"
   elseif string.find(label,"3×") then
    badgeCol="c6a4ff"
   elseif string.find(label,"2×") then
    badgeCol="ffb971"
   elseif isDecor then
    badgeCol="ff9ed2"
   elseif isStorage then
    badgeCol="d2a97e"
   else
    badgeCol="84f5ed"
   end
   return label,badgeCol,isDecor,isStorage
  end

  local modTiles={}
  local function updateModHeader()
   local capOwned,storageOwned,pipeOwned,decorOwned=0,0,0,0
   for k=18,149 do
    if (tonumber(pl:GetAttribute("Stock"..k)) or 0)>0 then
     local spec=getBlockSpec(k)
     if (spec and spec.isDecor==true) or (k>=106 and k<=115) or (k>=122 and k<=140) then
      decorOwned+=1
     elseif (spec and spec.isStorage==true) or (spec and spec.role=="cargo") or (k>=116 and k<=121) then
      storageOwned+=1
     elseif (spec and spec.isPipe==true) or (k>=101 and k<=105) then
      pipeOwned+=1
     else
      capOwned+=1
     end
    end
   end
   local parts={"17 CORE"}
   if capOwned>0 then table.insert(parts,capOwned.." CAP") end
   if storageOwned>0 then table.insert(parts,storageOwned.." STOR") end
   if pipeOwned>0 then table.insert(parts,pipeOwned.." PIPES") end
   if decorOwned>0 then table.insert(parts,decorOwned.." DECOR") end
   modHead.Text=#parts>1 and ("MODULES  •  "..table.concat(parts," + ")) or "SHIPYARD MODULES (17 CORE)"
  end
  local function ensureModTile(k)
   local entry=modTiles[k]
   local attr="Stock"..k
   local n=tonumber(pl:GetAttribute(attr)) or 0
   if k>17 and n<=0 then
    if entry then
     entry.tile:Destroy()
     modTiles[k]=nil
    end
    return
   end
   if not entry then
    local spec=getBlockSpec(k)
    local name=(spec and spec.name) or (MODULES[k] and MODULES[k][1]) or ("Block #"..k)
    local sizeText,badgeCol,isDecor,isStorage=getModuleSizeBadge(k,spec)
    local acc=isDecor and "ff9ed2" or (isStorage and "d2a97e" or ((spec and spec.accent) or "84f5ed"))
    local tile=Instance.new("Frame",modScroll)
    tile.LayoutOrder=k
    tile.Size=UDim2.fromOffset(194,40)
    tile.BackgroundColor3=C("0e1e2c") tile.BackgroundTransparency=.22 tile.BorderSizePixel=0
    corner(tile,7)
    local st=hairline(tile,acc,.72)
    if isDecor then accentBar(tile,"ff9ed2",.14,"left")
    elseif isStorage then accentBar(tile,"d2a97e",.14,"left") end
    local vp=makeInvThumb(tile,acc,32,5,4)
    table.insert(invPreviewJobs,{vp=vp,blockId=k})
    local mName=ui(tile,name,41,3,115,18)
    mName.BackgroundTransparency=1 mName.Font=Enum.Font.GothamBold mName.TextSize=10
    mName.TextTruncate=Enum.TextTruncate.AtEnd
    mName.TextColor3=C(isDecor and "ffe6f3" or (isStorage and "fff0de" or "eef5fa")) mName.TextXAlignment=Enum.TextXAlignment.Left
    local badgeW=#sizeText>=5 and 38 or 28
    local szBadge=ui(tile,sizeText,41,22,badgeW,14)
    szBadge.BackgroundColor3=C(badgeCol):Lerp(C("060d14"),.76)
    szBadge.BackgroundTransparency=.08
    szBadge.Font=Enum.Font.GothamBold szBadge.TextSize=8
    szBadge.TextColor3=C(badgeCol)
    corner(szBadge,4)
    hairline(szBadge,badgeCol,.35)
    if isDecor then
     local dTag=ui(tile,"DECOR",41+badgeW+3,22,34,14)
     dTag.BackgroundColor3=C("ff9ed2"):Lerp(C("060d14"),.80)
     dTag.BackgroundTransparency=.12
     dTag.Font=Enum.Font.GothamBold dTag.TextSize=7
     dTag.TextColor3=C("ff9ed2")
     corner(dTag,4)
     hairline(dTag,"ff9ed2",.45)
    elseif isStorage then
     local sTag=ui(tile,"STOR",41+badgeW+3,22,30,14)
     sTag.BackgroundColor3=C("d2a97e"):Lerp(C("060d14"),.80)
     sTag.BackgroundTransparency=.12
     sTag.Font=Enum.Font.GothamBold sTag.TextSize=7
     sTag.TextColor3=C("d2a97e")
     corner(sTag,4)
     hairline(sTag,"d2a97e",.45)
    end
    local mCount=ui(tile,"0",156,0,32,40)
    mCount.BackgroundTransparency=1 mCount.Font=Enum.Font.GothamBold mCount.TextSize=12
    mCount.TextXAlignment=Enum.TextXAlignment.Right
    entry={tile=tile,st=st,count=mCount,acc=acc}
    modTiles[k]=entry
   end
   entry.count.Text=tostring(n)
   entry.count.TextColor3=C(n>0 and entry.acc or "5c7282")
   entry.st.Transparency=n>0 and .60 or .84
  end
  for k=1,149 do
   ensureModTile(k)
   table.insert(hooks,pl:GetAttributeChangedSignal("Stock"..k):Connect(function()
    ensureModTile(k)
    updateModHeader()
   end))
  end
  updateModHeader()
  queueInvPreviews(invPreviewJobs)

  setGuiModal(frame,true)
  prompts.Enabled=false
  freeze("InventoryPanel")
  pl.CameraMode=Enum.CameraMode.Classic
  input.MouseBehavior=Enum.MouseBehavior.Default
  input.MouseIconEnabled=true
  end)
  if not ok then
   warn("Inventory open error:",err)
   if invFrame then
    setGuiModal(invFrame,false)
    invFrame:Destroy() invFrame=nil
   end
   invOpen=false
   invRefreshTools=nil
   context:UnbindAction("InventoryPanel")
   prompts.Enabled=not waking
   local char=pl.Character
   local inCraft=char and (char:GetAttribute("Piloting") or char:GetAttribute("Flying"))
   if not menu and not tablet.active() and not wrist.active() and not scope and not inCraft then
    lockTrueFP(true)
   end
  end
 end

 gui:GetAttributeChangedSignal("_InvToggleReq"):Connect(function()
  if invOpen then closeInv() elseif canOpenInv() then openInv() end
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
  if canOpenInv() then
   openInv()
   return Enum.ContextActionResult.Sink
  end
  return Enum.ContextActionResult.Pass
 end,false,8500,Enum.KeyCode.I)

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
   local hitPlanet=root and findPlanet(root.Position) or nil
   local onPlanet=hitPlanet~=nil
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
    if hitPlanet then
     sectorTxt=hitPlanet.name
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
   secLbl.TextColor3=C(isFlying and "84f5ed" or (hitPlanet and hitPlanet.accent) or "9fb6c7")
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

 -- 4b. Cabin Pressurization & Suit O2 Status Pill (bottom-left Star Citizen HUD)
 local cabinPill=Instance.new("Frame",gui)
 cabinPill.Name="CabinO2Pill"
 cabinPill.AnchorPoint=Vector2.new(0,1)
 cabinPill.Position=UDim2.new(0,20,1,-20)
 cabinPill.Size=UDim2.fromOffset(0,32)
 cabinPill.AutomaticSize=Enum.AutomaticSize.X
 cabinPill.BackgroundColor3=C("060d14")
 cabinPill.BackgroundTransparency=.22
 cabinPill.BorderSizePixel=0
 cabinPill.Visible=false
 corner(cabinPill,3)
 local cabinStroke=hairline(cabinPill,"66e896",.35)
 local cabinBar=accentBar(cabinPill,"66e896",.08,"left")
 local cabinLbl=Instance.new("TextLabel",cabinPill)
 cabinLbl.Name="Label"
 cabinLbl.BackgroundTransparency=1
 cabinLbl.Size=UDim2.fromOffset(0,32)
 cabinLbl.AutomaticSize=Enum.AutomaticSize.X
 cabinLbl.Font=Enum.Font.GothamBold
 cabinLbl.TextSize=11
 cabinLbl.TextColor3=C("b8f7cf")
 cabinLbl.Text="CABIN: PRESSURIZED  •  SUIT O2: 100%"
 local cabinPad=Instance.new("UIPadding",cabinLbl)
 cabinPad.PaddingLeft=UDim.new(0,14) cabinPad.PaddingRight=UDim.new(0,14)

 local cabinCharHooks={}
 local cabinPulseConn=nil
 local cabinCurrentState=nil
 local function clearCabinHooks()
  for _,h in cabinCharHooks do h:Disconnect() end
  table.clear(cabinCharHooks)
  if cabinPulseConn then cabinPulseConn:Disconnect() cabinPulseConn=nil end
 end
 local function updateCabinPill()
  local ch=pl.Character
  if not ch or waking then
   cabinPill.Visible=false
   if cabinPulseConn then cabinPulseConn:Disconnect() cabinPulseConn=nil end
   return
  end
  local o2State=ch:GetAttribute("CabinO2State")
  local suitO2=ch:GetAttribute("SuitO2")
  local onGrav=ch:GetAttribute("OnShipGravity")
  local crewShip=ch:GetAttribute("CrewShip")
  local o2Num=type(suitO2)=="number" and math.clamp(math.floor(suitO2+.5),0,100) or 100
  local shouldShow=(o2State~=nil) or (onGrav==true) or (crewShip~=nil) or (type(suitO2)=="number" and suitO2<99.5)
  if not shouldShow then
   cabinPill.Visible=false
   cabinCurrentState=nil
   if cabinPulseConn then cabinPulseConn:Disconnect() cabinPulseConn=nil end
   return
  end
  cabinPill.Visible=true
  if o2State=="VACUUM" then
   cabinCurrentState="VACUUM"
   cabinLbl.Text=string.format("VACUUM / RAMP OPEN  •  SUIT O2: %d%%",o2Num)
   if not cabinPulseConn then
    cabinPulseConn=run.Heartbeat:Connect(function()
     if not cabinPill.Visible or cabinCurrentState~="VACUUM" then
      if cabinPulseConn then cabinPulseConn:Disconnect() cabinPulseConn=nil end
      return
     end
     local t=.5+.5*math.sin(os.clock()*6.5)
     local col=C("ff5c5c"):Lerp(C("ffb967"),t)
     cabinStroke.Color=col
     cabinStroke.Transparency=.12+.22*t
     cabinBar.BackgroundColor3=col
     cabinLbl.TextColor3=col:Lerp(C("fff2e6"),.35)
     cabinPill.BackgroundColor3=C("260c0c"):Lerp(C("1a1008"),t)
    end)
   end
  else
   cabinCurrentState="PRESSURIZED"
   if cabinPulseConn then cabinPulseConn:Disconnect() cabinPulseConn=nil end
   cabinLbl.Text=string.format("CABIN: PRESSURIZED  •  SUIT O2: %d%%",o2Num)
   local em=C("66e896")
   cabinStroke.Color=em
   cabinStroke.Transparency=.34
   cabinBar.BackgroundColor3=em
   cabinLbl.TextColor3=C("b8f7cf")
   cabinPill.BackgroundColor3=C("060d14")
  end
 end
 local function bindCabinChar(ch)
  clearCabinHooks()
  if not ch then cabinPill.Visible=false return end
  for _,attr in {"CabinO2State","SuitO2","OnShipGravity","CrewShip"} do
   table.insert(cabinCharHooks,ch:GetAttributeChangedSignal(attr):Connect(updateCabinPill))
  end
  updateCabinPill()
 end
 if pl.Character then bindCabinChar(pl.Character) end
 pl.CharacterAdded:Connect(bindCabinChar)
 gui:GetAttributeChangedSignal("Started"):Connect(updateCabinPill)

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
  local outPlanet=root~=nil and findPlanet(root.Position)==nil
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

 -- 5. Hotbar + 4-Tier Hand Tool Render Loop
 local drillAnim={a=0,k=0,s=0}
 run:BindToRenderStep("AsterHandDrill",Enum.RenderPriority.Camera.Value+18,function(dt)
  dt=math.clamp(dt,0,.1)
  local showHud=isOnFootHud()
  hotbar.Visible=showHud
  if showHud and os.clock()<oreFlashUntil+.08 then updateHotbar() end

  local showDrill=isDrillVisible()
  if not showDrill then
   if drillModel.Parent then drillModel.Parent=nil end
   if digging or swingActive or beamPart.Parent or sparkPart.Parent then stopDigging() end
   return
  end
  if digging and not input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
   digging=false
  end

  local spec=currentToolSpec
  local style=spec.style or "pickaxe"
  local isPick=style=="pickaxe"
  local cam=workspace.CurrentCamera
  if drillModel.Parent~=workspace then drillModel.Parent=workspace end
  drillAnim.s+=dt
  local char=pl.Character
  local root=char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
  local spd=root and math.min(root.AssemblyLinearVelocity.Magnitude/16,1.4) or 0
  local idleX=math.sin(drillAnim.s*1.6)*.014+math.sin(drillAnim.s*7.2)*.018*spd
  local idleY=math.cos(drillAnim.s*2.2)*.016+math.abs(math.cos(drillAnim.s*7.2))*.016*spd

  if isPick then
   -- Pickaxe swing arc (NO continuous laser beam; spark burst & clank SFX at impact!)
   beamPart.Parent=nil
   sparkPart.Parent=nil
   if (digging or pickSwingQueued) and not swingActive then
    swingActive=true
    swingPhase=0
    swingDidHit=false
    pickSwingQueued=false
   end
   local dur=math.max(.26,tonumber(spec.cooldown) or .48)
   local pPitch,pRoll,pYaw,pFwd,pUp,pSide=0,0,0,0,0,0
   if swingActive then
    swingPhase+=dt/dur
    local t=math.min(swingPhase,1)
    if t<.26 then
     -- Crisp wind-up back & up
     local u=math.sin((t/.26)*math.pi*.5)
     pPitch=.68*u pRoll=-.22*u pYaw=-.10*u pFwd=.14*u pUp=.22*u pSide=.06*u
    elseif t<.60 then
     -- Explosive forward/downward chop curve
     local u=(t-.26)/.34
     local ease=u*u
     pPitch=.68-1.88*ease
     pRoll=-.22+.36*ease
     pYaw=-.10+.22*ease
     pFwd=.14-.52*ease
     pUp=.22-.40*ease
     pSide=.06-.16*ease
    else
     -- Smooth recovery back to idle rest
     local u=(t-.60)/.40
     local ease=1-(1-u)*(1-u)
     pPitch=-1.20*(1-ease)
     pRoll=.14*(1-ease)
     pYaw=.12*(1-ease)
     pFwd=-.38*(1-ease)
     pUp=-.18*(1-ease)
     pSide=-.10*(1-ease)
    end
    if not swingDidHit and t>=.54 then
     swingDidHit=true
     refreshDigRayParams()
     local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*(spec.range or 16),digRayParams)
     if hit then
      lastDigAt=os.clock()
      signal:FireServer("Dig",hit.Position)
      spawnPickaxeSparks(hit.Position,spec.accent)
      if acoustics and acoustics.voice then
       acoustics.voice(nil,"click",.22,1.32+math.random()*.28,.11)
       acoustics.voice(nil,"thud",.15,1.52+math.random()*.2,.09)
      end
     elseif acoustics and acoustics.voice then
      acoustics.voice(nil,"air",.08,1.95,.14)
     end
    end
    if swingPhase>=1 then
     swingActive=false
     swingPhase=0
    end
   end
   local baseCF=cam.CFrame
    *F(.62+idleX+pSide,-.38+idleY+pUp,-1.08+pFwd)
    *A(.12+pPitch,-.18+pYaw,.08+pRoll)
   for _,item in staticParts do
    item.part.CFrame=baseCF*item.cf
   end
   local pulse=.5+.5*math.sin(drillAnim.s*(swingActive and 18 or 3))
   local tipCol=C(spec.accent or "ffb971"):Lerp(C("fff0c8"),swingActive and (.35+.3*pulse) or pulse*.2)
   for _,gp in glowCells do gp.Color=tipCol end
   return
  end

  -- Drills (Tier 2 Mk-I Core Drill, Tier 3 Mk-II Plasma Bore, Tier 4 Mk-III Quantum Extractor)
  local jitterAmp=style=="drill3" and .018 or style=="drill2" and .030 or .024
  local jitter=digging and V((math.random()-.5)*jitterAmp,(math.random()-.5)*jitterAmp,(math.random()-.5)*(jitterAmp*.7)) or V()
  drillAnim.k+=((digging and (style=="drill2" and .07 or .05) or 0)-drillAnim.k)*(1-math.exp(-16*dt))
  local spinRate=style=="drill3" and (digging and 32 or 2.8) or style=="drill2" and (digging and 28 or 2.0) or (digging and 26 or 1.4)
  drillAnim.a+=dt*spinRate

  local baseCF=cam.CFrame*F(.62+idleX+jitter.X,-.44+idleY+jitter.Y,-1.10+drillAnim.k+jitter.Z)*A(.02+(digging and .025 or 0),-.06,.02)
  local spinCF=A(0,0,drillAnim.a)
  local counterCF=A(0,0,-drillAnim.a*1.25)
  for _,item in staticParts do
   item.part.CFrame=baseCF*item.cf
  end
  for _,item in spinParts do
   item.part.CFrame=baseCF*spinCF*item.cf
  end
  for _,item in counterSpinParts do
   item.part.CFrame=baseCF*counterCF*item.cf
  end
  for _,ring in ringSpinParts do
   ring.angle+=dt*ring.speed*(digging and 3.4 or 1.0)
   local rCF=A(ring.tilt*math.sin(drillAnim.s*1.6),ring.tilt*math.cos(drillAnim.s*1.4),ring.angle)
   for _,item in ring.parts do
    item.part.CFrame=baseCF*rCF*item.cf
   end
  end

  local pulse=.5+.5*math.sin(drillAnim.s*(digging and 24 or 3.5))
  local accCol=C(spec.accent or "68ede7")
  local altCol=style=="drill3" and C("68ede7") or style=="drill2" and C("fff0b8") or C("ffb95c")
  local glowCol=digging and accCol:Lerp(altCol,.35+.35*pulse) or accCol:Lerp(altCol,pulse*.28)
  for _,gp in glowCells do gp.Color=glowCol end

  if digging then
   refreshDigRayParams()
   local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*(spec.range or 18),digRayParams)
   if hit then
    local tipPos=emitterCore and emitterCore.Position or (baseCF*F(0,0,-.95)).Position
    local hitPos=hit.Position
    local delta=hitPos-tipPos
    local dist=delta.Magnitude
    if dist>.05 then
     local mid=tipPos+delta*.5
     local baseThick=style=="drill3" and .16 or style=="drill2" and .125 or .085
     local pulseThick=style=="drill3" and .07 or style=="drill2" and .055 or .04
     local thick=baseThick+pulseThick*pulse
     beamPart.Size=V(dist,thick,thick)
     beamPart.Color=glowCol
     beamPart.CFrame=CFrame.lookAt(mid,hitPos)*A(0,math.pi/2,0)
     beamPart.Parent=workspace
    else
     beamPart.Parent=nil
    end
    local sBase=style=="drill3" and .78 or style=="drill2" and .68 or .58
    local sSize=sBase+.42*pulse
    sparkPart.Size=V(sSize,sSize,sSize)
    sparkPart.Color=altCol:Lerp(accCol,pulse*.5)
    sparkPart.Position=hitPos
    sparkLight.Color=sparkPart.Color
    sparkLight.Brightness=style=="drill3" and 3.4 or style=="drill2" and 2.8 or 2.2
    sparkPart.Parent=workspace

    local now=os.clock()
    local cd=math.max(.16,tonumber(spec.cooldown) or .28)
    if now-lastDigAt>=cd then
     lastDigAt=now
     signal:FireServer("Dig",hitPos)
     if acoustics and acoustics.voice then
      local pitch=style=="drill3" and 2.15 or style=="drill2" and 1.38 or 1.82
      acoustics.voice(nil,"tone",.09,pitch+math.random()*.28,.08)
      acoustics.voice(nil,"thud",.065,style=="drill2" and 1.15 or 1.42,.07)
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
local atmoPill=Instance.new("Frame",gui)
atmoPill.Name="AtmoO2Pill"
atmoPill.AnchorPoint=Vector2.new(.5,0)
atmoPill.Position=UDim2.new(.5,0,0,18)
atmoPill.Size=UDim2.fromOffset(330,30)
atmoPill.BackgroundColor3=C("060d14")
atmoPill.BackgroundTransparency=.22
atmoPill.BorderSizePixel=0
atmoPill.Visible=false
corner(atmoPill,15)
local atmoStroke=hairline(atmoPill,"66e896",.32)
local atmoDot=Instance.new("Frame",atmoPill)
atmoDot.AnchorPoint=Vector2.new(0,.5) atmoDot.Position=UDim2.new(0,12,.5,0)
atmoDot.Size=UDim2.fromOffset(8,8) atmoDot.BorderSizePixel=0
atmoDot.BackgroundColor3=C("66e896")
corner(atmoDot,4)
local atmoTxt=Instance.new("TextLabel",atmoPill)
atmoTxt.BackgroundTransparency=1 atmoTxt.Position=UDim2.fromOffset(26,0)
atmoTxt.Size=UDim2.new(1,-36,1,0) atmoTxt.Font=Enum.Font.GothamBold atmoTxt.TextSize=11
atmoTxt.TextColor3=C("66e896") atmoTxt.Text=""
atmoTxt.TextXAlignment=Enum.TextXAlignment.Center

run:BindToRenderStep("AtmoO2Pill",Enum.RenderPriority.Camera.Value+12,function()
 local char=pl.Character
 local onFoot=char~=nil and not waking and not scope and not invOpen and not tablet.active()
  and not char:GetAttribute("Piloting") and not char:GetAttribute("Flying")
 if not onFoot then atmoPill.Visible=false return end
 local st=char:GetAttribute("AtmoO2State")
 if st=="BREATHABLE" then
  atmoPill.Visible=true
  atmoPill.BackgroundColor3=C("081e15")
  atmoStroke.Color=C("66e896")
  atmoDot.BackgroundColor3=C("66e896")
  atmoTxt.TextColor3=C("66e896")
  atmoTxt.Text="JAVA-7  •  FRESH AIR (O2 FULL!)"
 elseif st=="TOXIC_NO_O2" then
  atmoPill.Visible=true
  atmoPill.BackgroundColor3=C("24150d")
  atmoStroke.Color=C("ff6758")
  atmoDot.BackgroundColor3=C("ffb971")
  atmoTxt.TextColor3=C("ffb971")
  atmoTxt.Text="NOVA-9  •  NO AIR (USING SUIT O2)"
 else
  atmoPill.Visible=false
 end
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
 vState.third=false pl:SetAttribute("ThirdPerson",nil)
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
   vState.third=false pl:SetAttribute("ThirdPerson",nil)
   if stopDigging then stopDigging() end
   if closeInv then closeInv() end
   if exitEVA then exitEVA() end
  end
 end)
 char:GetAttributeChangedSignal("Flying"):Connect(function()
  if char:GetAttribute("Flying") then
   vState.third=false pl:SetAttribute("ThirdPerson",nil)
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
  lockTrueFP(true)
  clearLeakedModals()
  say("SUITE "..(pl:GetAttribute("Suite") or "").."    /    Look at the door and press F. Lift to the right. K for wrist link.")
 end
 task.delay(14,finish)
 local hum=char:WaitForChild("Humanoid",8)
 if not hum or not valid() then return end
 workspace.CurrentCamera.CameraSubject=hum
 body(char,function()return valid() and not waking and not scope and not tablet.active() and not vState.third and (not char:GetAttribute("Flying") or not pl:GetAttribute("ExternalPilot")) end,life.drinking,wrist.active)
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
