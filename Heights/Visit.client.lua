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
caption.BorderSizePixel=0 caption.Visible=false caption.ZIndex=30
corner(caption,3)
hairline(caption,"ffb971",.72)
accentBar(caption,"ffb971",.1)
local captionText=Instance.new("TextLabel",caption)
captionText.BackgroundTransparency=1 captionText.Size=UDim2.fromScale(1,1)
captionText.Font=Enum.Font.GothamMedium captionText.TextSize=14
captionText.TextColor3=C("edf3f7") captionText.TextWrapped=true captionText.Text="" captionText.ZIndex=31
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
local vState={third=false,invGen=0,didFirstWake=false}
local menu
local closeInv,setEquippedTool,stopDigging,exitEVA,updateHotbar,useQuickSnack
local lbOpen,lbFrame,lbOnline,lbFooter,closeLb,openLb,refreshLb=false
local controlsOpen,closeControls,openControls,toggleControls=false
local mapOpen,closeMap,toggleMap,openInformant,closeInformant=false
local evaActive=false
local function syncModalAttr()
 local any=(menu~=nil) or invOpen or lbOpen or controlsOpen or mapOpen or (pl:GetAttribute("InformantOpen")==true)
 pl:SetAttribute("ModalOpen",any or nil)
end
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
local function applyCameraView(forceCycle)
 if vState.third then
  if pl.CameraMode~=Enum.CameraMode.Classic then pl.CameraMode=Enum.CameraMode.Classic end
  if pl.CameraMinZoomDistance~=8 then pl.CameraMinZoomDistance=8 end
  if pl.CameraMaxZoomDistance~=14 then pl.CameraMaxZoomDistance=14 end
  if input.MouseBehavior~=Enum.MouseBehavior.Default then input.MouseBehavior=Enum.MouseBehavior.Default end
  if not input.MouseIconEnabled then input.MouseIconEnabled=true end
  return
 end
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
local function lockTrueFP(forceCycle)
 applyCameraView(forceCycle)
end
local function leaveScope()
 if scope then
  scope=nil
  local cam=workspace.CurrentCamera
  if cam then cam.CameraType=Enum.CameraType.Custom cam.FieldOfView=73 end
  context:UnbindAction("AsterScope") prompts.Enabled=true caption.Visible=false
  applyCameraView(true)
 end
end
local function freeze(key)
 context:BindActionAtPriority(key,function()return Enum.ContextActionResult.Sink end,false,4000,unpack(Enum.PlayerActions:GetEnumItems()))
end
-- === INTERACTIVE SHIP ACTION VFX & SFX (Toilet, Shower, Jacuzzi, Ramp, Med-Pod, Interior) ===
local activeShowers,activeJacuzzis={},{}
local activeShowerTimes,activeJacuzziTimes={},{}
task.spawn(function()
 while task.wait(5) do
  local now=os.clock()
  for k,p in pairs(activeShowers) do
   if not p or not p.Parent or (activeShowerTimes[k] and now-activeShowerTimes[k]>90) then
    if p and p.Parent then pcall(function() p:Destroy() end) end
    activeShowers[k]=nil activeShowerTimes[k]=nil
   end
  end
  for k,p in pairs(activeJacuzzis) do
   if not p or not p.Parent or (activeJacuzziTimes[k] and now-activeJacuzziTimes[k]>90) then
    if p and p.Parent then pcall(function() p:Destroy() end) end
    activeJacuzzis[k]=nil activeJacuzziTimes[k]=nil
   end
  end
 end
end)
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
  fxVoice(pos,"air",.38,1.25,.55,100)
  safeSound("Cloth")
  for i=1,3 do
   task.delay((i-1)*.09,function()
    local ring=fxMkPart(Enum.PartType.Cylinder,V(.14,1.1+i*.35,1.1+i*.35),"7ec8e3",.18,Enum.Material.Neon)
    ring.CFrame=F(pos+V(0,-.15+i*.12,0))*CFrame.Angles(0,i*.6,math.pi/2)
    tweenService:Create(ring,TweenInfo.new(.55,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
     Size=V(.06,3.1-i*.45,3.1-i*.45),
     CFrame=F(pos+V(0,-.45,0))*CFrame.Angles(0,i*.6+math.pi*1.5,math.pi/2),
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
  activeShowerTimes[key]=os.clock()
  safeSound("Cloth")
  fxVoice(pos,"air",.22,1.45,.45,90)
 elseif fxType=="JacuzziToggle" then
  local key=fxPosKey(pos)
  local existing=activeJacuzzis[key]
  if arg3==false then
   if existing then pcall(function() existing:Destroy() end) activeJacuzzis[key]=nil activeJacuzziTimes[key]=nil end
   safeSound("Cloth")
   return
  end
  if existing then pcall(function() existing:Destroy() end) activeJacuzzis[key]=nil activeJacuzziTimes[key]=nil end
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
  activeJacuzziTimes[key]=os.clock()
  safeSound("Cup")
  fxVoice(pos,"air",.26,1.15,.55,110)
 elseif fxType=="RampWhoosh" then
  safeSound("Door")
  fxVoice(pos,"air",.48,.88,.72,180)
  local ring=fxMkPart(Enum.PartType.Cylinder,V(.32,1.8,1.8),"d8f2f5",.22,Enum.Material.Neon)
  ring.CFrame=F(pos)*CFrame.Angles(0,0,math.pi/2)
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
  fxVoice(pos,"tone",.32,1.65,.55,130)
  local ring=fxMkPart(Enum.PartType.Cylinder,V(.2,1.2,1.2),"66e896",.12,Enum.Material.Neon)
  ring.CFrame=F(pos)*CFrame.Angles(0,0,math.pi/2)
  tweenService:Create(ring,TweenInfo.new(.72,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{
   Size=V(.08,8.5,8.5),
   Transparency=1,
  }):Play()
  safeDebris(ring,.8)
  local halo=fxMkPart(Enum.PartType.Cylinder,V(3.8,2.2,2.2),"66e896",.68,Enum.Material.Neon)
  halo.CFrame=F(pos+V(0,1.2,0))*CFrame.Angles(0,0,math.pi/2)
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
  ring.CFrame=F(pos)*CFrame.Angles(0,0,math.pi/2)
  tweenService:Create(ring,TweenInfo.new(.48,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
   Size=V(.06,4.8,4.8),
   Transparency=1,
  }):Play()
  safeDebris(ring,.54)
 end
end
local tablet=require(script.Parent:WaitForChild("Tablet"))(signal,life,freeze,function()
 return not waking and not scope and not wrist.active() and not invOpen and not menu and not lbOpen and not controlsOpen and not mapOpen and not pl:GetAttribute("InformantOpen") and not pl:GetAttribute("CommsOpen")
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
 if key=="InformantOpen" then
  if openInformant then openInformant() end
  return
 end
 if key=="Bays" then
  if invOpen and closeInv then closeInv() end
  if lbOpen and closeLb then closeLb() end
  if mapOpen and closeMap then closeMap() end
  tablet.open(key,data)
 elseif key=="Floors" or key=="Room" then
  if not scope then
   if invOpen and closeInv then closeInv() end
   if lbOpen and closeLb then closeLb() end
   if mapOpen and closeMap then closeMap() end
   caption.Visible=false
   tablet.open(key,data)
  end
 elseif key=="Scope" and findShip then
  local vessel,kind=findShip()
  if not vessel then say("No ships in range.") return end
  scope=vessel freeze("AsterScope") prompts.Enabled=false
  say(tostring(kind or "SHIP").."   /   Press E or Space to exit")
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
-- 360-degree spherical gravity on-foot controller for multi-planet SOIs (5 planets)
local PLANETS={}
local rawPlanets=catalog.planets or (catalog.planet and {catalog.planet}) or {
 {name="NOVA-9",center={0,2200,-10000},radius=560,soi=1500,gravity=128,accent="ffb971"},
 {name="JAVA-7",center={-6500,2400,-6800},radius=500,soi=1400,gravity=118,accent="66e896"},
 {name="CRYO-4",center={16500,17800,-24500},radius=1050,soi=2600,gravity=162,accent="68ede7"},
 {name="PYRO-X",center={-21500,-14500,-26500},radius=1280,soi=3100,gravity=188,accent="ff6758"},
 {name="AETHER-9",center={21500,11800,28000},radius=1450,soi=3500,gravity=205,accent="72ffaf"},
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
local BM_CENTER=V(-18500,28500,-135000)
local BM_SAFE_RAD=280
if type(catalog.blackMarket)=="table" and type(catalog.blackMarket.center)=="table" then
 local bc=catalog.blackMarket.center
 BM_CENTER=V(bc[1],bc[2],bc[3])
 BM_SAFE_RAD=math.max(260,tonumber(catalog.blackMarket.padRadius) or 260)+20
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
 return planetActive and not wrist.active() and not tablet.active() and not menu and not invOpen and not lbOpen and not controlsOpen and not mapOpen and not scope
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
local function closeMenu()
 if not menu then return end
 setGuiModal(menu,false)
 menu:Destroy() menu=nil
 syncModalAttr()
 context:UnbindAction("ProfilePanel")
 prompts.Enabled=not waking
 applyCameraView(true)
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
  status.Text=string.format("%s   •   %d Space Credits   •   Bank %d Space Credits   •   Noclip: %s",pl:GetAttribute("RegistryOnline") and "ONLINE" or "SESSION",pl:GetAttribute("Credits") or 0,pl:GetAttribute("Bank") or 0,noclip and "ON" or "OFF")
 end
 refresh()
 local hook=account.OnClientEvent:Connect(function(msg)status.Text=msg end)
 menu.Destroying:Connect(function()hook:Disconnect()end)
 if dev then
  local body=Instance.new("Frame",menu) body.Size=UDim2.fromOffset(592,366) body.Position=UDim2.fromOffset(24,120)
  body.BackgroundTransparency=1
  local tabHooks={}
  local scrollHooks={}
  local function clearScrollHooks() for _,h in scrollHooks do h:Disconnect() end table.clear(scrollHooks) end
  local function clearHooks() clearScrollHooks() for _,h in tabHooks do h:Disconnect() end table.clear(tabHooks) end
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
     local b=ui(body,"+ "..n.." Space Credits",0+(i-1)*200,0,192,28,function()account:FireServer("Credit",n)end)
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
    local all9999Btn=ui(body,"ALL 169 BLOCKS → 9999 + T5 GEAR",0,64,348,28,function()account:FireServer("DevTool","AllBlocks9999")end)
    all9999Btn.Font=Enum.Font.GothamBold all9999Btn.TextSize=10 corner(all9999Btn,2)
    glassBtn(all9999Btn,true,"ffd46a","fff4d4")
    all9999Btn.BackgroundColor3=C("2c220a") all9999Btn.BackgroundTransparency=.12
    local coffeePackBtn=ui(body,"+2kg ALL 5 COFFEE BEANS",356,64,236,28,function()account:FireServer("DevTool","CoffeePack")end)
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
    sectionLabel("JUMP HEIGHT",172)
    for i,jp in {{"NORMAL 7.2",7.2},{"HIGH 18",18},{"MOON 36",36}} do
     local b=ui(body,jp[1],148+(i-1)*150,172,142,42,function()
      local h=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid") if h then h.UseJumpPower=false h.JumpHeight=jp[2] say("JumpHeight = "..jp[2]) end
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
     {"CRYO-4 GIANT",V(16500,18868,-24500),false,"68ede7"},{"PYRO-X GIANT",V(-21500,-13200,-26500),false,"ff6758"},
     {"AETHER-9 GIANT",V(21500,13270,28000),false,"72ffaf"},{"OBSIDIAN RIFT (BLACK MARKET)",V(-18500,28522,-134940),false,"ff3b6b"},
     {"LINE S1 SAKURA PIER",V(100,1604,-46),false,accentHex},
     {"AETHERIA SKYBUS PIER",V(2198,2654,-3064),false,accentHex},
     {"TITAN MEGA-YARD (BAY 17)",V(2460,2655,-3325),false,"ffd46a"},
     {"ASTER COFFEE EXCHANGE",V(375,1705,-60),false,"ffb971"},
    }
    for i,sp in ipairs(spots) do
     local col=(i-1)%2 local row=math.floor((i-1)/2)
     local b=ui(body,sp[1],col*302,row*33,290,29,function() closeMenu() devTeleport(sp[2],sp[3]) say("Teleported  •  "..sp[1]) end)
     b.Font=Enum.Font.GothamMedium b.TextSize=10 corner(b,2) glassBtn(b,false,sp[4] or (sp[3] and accentHex) or "84f5ed")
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
 syncModalAttr()
 prompts.Enabled=false freeze("ProfilePanel")
 pl.CameraMode=Enum.CameraMode.Classic input.MouseBehavior=Enum.MouseBehavior.Default input.MouseIconEnabled=true
end
pl.CharacterRemoving:Connect(function()
 if stopDigging then stopDigging() end
 if closeInv then closeInv() end
 if closeLb then closeLb() end
 if closeControls then closeControls() end
 if closeMap then closeMap() end
 if exitEVA then exitEVA() end
 wrist.close() leaveScope() tablet.close(true)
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
 return char and not menu and not invOpen and not lbOpen and not controlsOpen and not mapOpen and not char:GetAttribute("Flying") and not pl:GetAttribute("Editing") and not waking and not scope and not tablet.active()
end
local AETHERIA_ZONE_CENTER=V(2260,2650,-3260)
run:BindToRenderStep("AsterPlanetGravity",Enum.RenderPriority.Camera.Value-1,function(dt)
 dt=math.clamp(dt,0,.1)
 local char=pl.Character
 local root=char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 if planetActive and char~=planetChar then exitPlanet(true) end
 local inAetheria=root~=nil and (root.Position-AETHERIA_ZONE_CENTER).Magnitude<=620
 local pDef,dist=findPlanet(root and root.Position)
 local want=char~=nil and root~=nil and hum~=nil and hum.Health>0 and pDef~=nil
  and not inAetheria and not hum.Sit
  and not char:GetAttribute("OnShipGravity") and not char:GetAttribute("CrewShip") and not char:GetAttribute("TransitSeat")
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
 local modalOpen=menu~=nil or invOpen or lbOpen or controlsOpen or mapOpen or tablet.active() or wrist.active() or pl:GetAttribute("CommsOpen")==true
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
 if cam and not wrist.active() and not tablet.active() and not menu and not invOpen and not scope then
  cam.CameraType=Enum.CameraType.Scriptable
  local lookDir=CFrame.fromAxisAngle(right,planetPitch):VectorToWorldSpace(planetFwd)
  local eye=root.Position+localUp*1.55
  if vState.third then
   local desired=eye-lookDir*9.5+right*1.7+localUp*1.9
   local suitModel=workspace:FindFirstChild("Flight suit")
   planetRayParams.FilterDescendantsInstances=suitModel and {char,suitModel} or {char}
   local deltaCam=desired-eye
   local cast=deltaCam.Magnitude>0.1 and workspace:Spherecast(eye,0.6,deltaCam,planetRayParams) or nil
   local finalPos=cast and (eye+deltaCam.Unit*math.max(1.8,cast.Distance-0.3)) or desired
   cam.CFrame=CFrame.lookAt(finalPos,eye+lookDir*6,localUp)
  else
   cam.CFrame=CFrame.lookAt(eye,eye+lookDir,localUp)
  end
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
  and not waking and not menu and not invOpen and not lbOpen and not controlsOpen and not mapOpen and not pl:GetAttribute("InformantOpen") and not scope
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
local function hasEnabledPrompt(inst)
 if not inst then return false end
 local p=inst:FindFirstChildOfClass("ProximityPrompt")
 if p and p.Enabled then return true end
 local par=inst.Parent
 if par and par:IsA("Model") then
  local pp=par:FindFirstChildOfClass("ProximityPrompt")
  if pp and pp.Enabled then return true end
 end
 return false
end
local function isOreNode(inst)
 if not inst then return false,false end
 local isNode=inst:GetAttribute("OreNode")==true or (inst.Parent and inst.Parent:GetAttribute("OreNode")==true)
 if not isNode then return false,false end
 local dep=inst:GetAttribute("Depleted")==true or (inst.Parent and inst.Parent:GetAttribute("Depleted")==true)
 return true,dep
end
run:BindToRenderStep("AsterGaze",Enum.RenderPriority.Camera.Value+22,function(dt)
 local cam=workspace.CurrentCamera
 local canGaze=cam~=nil and available() and prompts.Enabled and not wrist.active() and (cam.CameraType~=Enum.CameraType.Scriptable or planetLookActive())
 if isOnFootFree() and not vState.third then
  lockTrueFP(false)
 elseif canGaze and not pl:GetAttribute("CommsOpen") and not vState.third then
  if input.MouseIconEnabled then input.MouseIconEnabled=false end
 end
 target=nil
 local action,sub,accentHex
 if canGaze then
  local char=pl.Character
  local head=char and char:FindFirstChild("Head")
  local camDist=head and (cam.CFrame.Position-head.Position).Magnitude or 0
  local suitModel=workspace:FindFirstChild("Flight suit")
  params.FilterDescendantsInstances=suitModel and {char,suitModel} or {char}
  local range=vState.third and (camDist+11) or 11
  local hit=workspace:Spherecast(cam.CFrame.Position,0.45,cam.CFrame.LookVector*range,params)
  if hit then
   local a=hit.Instance
   local oreHit,oreDepleted=isOreNode(a)
   accentHex="84f5ed"
   if oreHit then
    if oreDepleted then
     action="ORE NODE"
     sub="EMPTY — GROWING BACK"
     accentHex="7f9aad"
     target=nil
    elseif equippedTool=="HandDrill" then
     action="MINE ORE"
     sub="CLICK TO MINE!"
     accentHex="66e896"
     target=nil
    else
     action="MINE ORE"
     sub="EQUIP PICKAXE • CLICK TO MINE"
     accentHex="ffb971"
     target=a
    end
   elseif hasEnabledPrompt(a) then
    target=nil
   elseif a:GetAttribute("Commerce") then
    action="OPEN SHOP"
    sub=string.upper(tostring(a:GetAttribute("Commerce") or a:GetAttribute("Dock") or "TERMINAL"))
    accentHex="ffb971"
    target=a
   elseif a:GetAttribute("InteractId") then
    action=tostring(a:GetAttribute("InteractAction") or "USE")
    local subTxt=tostring(a:GetAttribute("InteractSub") or "INTERACT")
    local cost=tonumber(a:GetAttribute("InteractCost")) or 0
    sub=cost>0 and (subTxt.."  •  "..cost.." Space Credits") or subTxt
    accentHex=tostring(a:GetAttribute("InteractAccent") or "84f5ed")
    target=a
   elseif a.Name=="Suite access" and a:GetAttribute("RoomKey")==pl:GetAttribute("Suite") then
    local isOpen=a:GetAttribute("Open")
    action=isOpen and "CLOSE DOOR" or "OPEN DOOR"
    sub=isOpen and "YOUR ROOM  •  OPEN" or "YOUR ROOM  •  CLOSED"
    accentHex=isOpen and "66e896" or "ffb971"
    target=a
   elseif a.Name=="Suite terminal "..(pl:GetAttribute("Suite") or "") then
    action="ROOM CONTROLS"
    sub="ROOM "..tostring(pl:GetAttribute("Suite") or "")
    target=a
   elseif a.Name=="AsterLiftPad" then
    action="PICK FLOOR"
    sub="ELEVATOR"
    target=a
   elseif a.Name=="Call terminal" then
    action="CALL ELEVATOR"
    sub="1-TAP CALL"
    accentHex="ffb971"
    target=a
   end
  end
 end
 local showHintBox=(target~=nil) or (action=="MINE ORE") or (action=="ORE NODE")
 if showHintBox and action then
  hintAction.Text=action
  hintSub.Text=sub or ""
  lastAccent=C(accentHex or "84f5ed")
 end
 local goal=showHintBox and 1 or 0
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
 if input:GetFocusedTextBox() then return end
 if waking and k.KeyCode==Enum.KeyCode.Space then
  pl:SetAttribute("SkipWake",true)
  return
 end
 if k.KeyCode==Enum.KeyCode.F1 then
  if toggleControls then toggleControls() end
  return
 end
 if controlsOpen then
  if k.KeyCode==Enum.KeyCode.X or k.KeyCode==Enum.KeyCode.Escape then
   if closeControls then closeControls() end
  end
  return
 end
 if pl:GetAttribute("InformantOpen") then
  if k.KeyCode==Enum.KeyCode.Escape or k.KeyCode==Enum.KeyCode.X then
   if closeInformant then closeInformant() end
  end
  return
 end
 if mapOpen then
  if k.KeyCode==Enum.KeyCode.Escape or k.KeyCode==Enum.KeyCode.M or k.KeyCode==Enum.KeyCode.X then
   if closeMap then closeMap() end
  end
  return
 end
 if k.KeyCode==Enum.KeyCode.M and not waking and not tablet.active() and not pl:GetAttribute("Editing") then
  if toggleMap then toggleMap() end
  return
 end
 if menu then
  if k.KeyCode==Enum.KeyCode.X or k.KeyCode==Enum.KeyCode.Escape or k.KeyCode==Enum.KeyCode.J or (k.KeyCode==Enum.KeyCode.P and pl:GetAttribute("Developer")) then closeMenu() end
  return
 end
 if invOpen then
  if k.KeyCode==Enum.KeyCode.X or k.KeyCode==Enum.KeyCode.Escape then
   if closeInv then closeInv() end
   return
  elseif k.KeyCode==Enum.KeyCode.J or (k.KeyCode==Enum.KeyCode.P and pl:GetAttribute("Developer")) then
   if closeInv then closeInv() end
   profileMenu(k.KeyCode==Enum.KeyCode.P)
   return
  elseif k.KeyCode==Enum.KeyCode.K then
   if closeInv then closeInv() end
   if vState.third then vState.third=false pl:SetAttribute("ThirdPerson",nil) applyCameraView(true) end
   wrist.toggle(signal,freeze) life.sound("Chime")
   return
  end
  return
 end
 if not used then
  local char=pl.Character
  local onFoot=char~=nil and available() and prompts.Enabled and not wrist.active() and not char:GetAttribute("Piloting") and not pl:GetAttribute("CommsOpen")
  if k.KeyCode==Enum.KeyCode.One and onFoot then
   if setEquippedTool then setEquippedTool("Hands") end
   return
  elseif k.KeyCode==Enum.KeyCode.Two and onFoot then
   if setEquippedTool then setEquippedTool(equippedTool=="HandDrill" and "Hands" or "HandDrill") end
   return
  elseif k.KeyCode==Enum.KeyCode.Three and onFoot then
   if useQuickSnack then useQuickSnack() end
   return
  elseif k.UserInputType==Enum.UserInputType.MouseButton1 and equippedTool=="HandDrill" and onFoot then
   digging=true
   pickSwingQueued=true
   return
  elseif k.KeyCode==Enum.KeyCode.V and isOnFootFree() then
   vState.third=not vState.third
   pl:SetAttribute("ThirdPerson",vState.third or nil)
   applyCameraView(true)
   if vState.third then
    say("3rd Person View  (Press V for First Person)")
   else
    say("First Person View  (Press V for 3rd Person)")
   end
   return
  end
 end
 if not used and k.KeyCode==Enum.KeyCode.N and pl:GetAttribute("Developer") and available() and prompts.Enabled and not wrist.active() and (workspace.CurrentCamera.CameraType==Enum.CameraType.Custom or planetLookActive()) then
  setNoclip(not noclip) return
 end
 if not used and (k.KeyCode==Enum.KeyCode.J or (k.KeyCode==Enum.KeyCode.P and pl:GetAttribute("Developer"))) and available() and prompts.Enabled and not wrist.active() and (workspace.CurrentCamera.CameraType==Enum.CameraType.Custom or planetLookActive()) then
  profileMenu(k.KeyCode==Enum.KeyCode.P) return
 end
 if not used and k.KeyCode==Enum.KeyCode.K and (wrist.active() or (available() and not life.drinking())) then
  if stopDigging then stopDigging() end
  if not wrist.active() and vState.third then
   vState.third=false pl:SetAttribute("ThirdPerson",nil) applyCameraView(true)
  end
  wrist.toggle(signal,freeze) life.sound("Chime") return
 end
 if wrist.active() then return end
 if not used and target and available() and prompts.Enabled and (k.KeyCode==Enum.KeyCode.F or (k.KeyCode==Enum.KeyCode.E and not scope and not hasEnabledPrompt(target))) then
  if isOreNode(target) then
   if setEquippedTool then setEquippedTool("HandDrill") end
   say("Pickaxe ready! Click to mine ore.")
  elseif target:GetAttribute("Commerce") then tablet.open("Commerce",target)
  elseif target:GetAttribute("InteractId") then signal:FireServer("PropInteract",target:GetAttribute("InteractId"))
  elseif target.Name=="Suite access" then signal:FireServer("Door",target:GetAttribute("RoomKey"))
  elseif target.Name=="AsterLiftPad" then signal:FireServer("Pad")
  elseif target.Name=="Call terminal" then
   local landingNum=target:GetAttribute("Landing")
   if type(landingNum)=="number" then
    signal:FireServer("Call",landingNum)
   else
    tablet.open("Call",target)
   end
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

-- Minimalist Star Citizen Hotbar + Inventory Drawer + 4-Tier Hand Mining Tools + Zero-G EVA + Roster + Unified O2 + Controls
local invRefreshTools
local refreshDigRayParams
local isDrillVisible
local toolApi={}
do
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
   and not waking and not menu and not invOpen and not lbOpen and not controlsOpen and not mapOpen and not scope
   and not char:GetAttribute("Piloting") and not char:GetAttribute("Flying")
   and not pl:GetAttribute("Editing") and not tablet.active() and not wrist.active()
 end
 local function canOpenInv()
  local char=pl.Character
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  return char~=nil and hum~=nil and hum.Health>0
   and not waking and not scope and not tablet.active() and not controlsOpen and not mapOpen
   and not pl:GetAttribute("Editing")
   and not char:GetAttribute("Piloting") and not char:GetAttribute("Flying")
 end
 isDrillVisible=function()
  return isOnFootHud() and equippedTool=="HandDrill" and not pl:GetAttribute("CommsOpen") and not vState.third
 end
 toolApi.getToolTier=getToolTier
 toolApi.getToolSpec=getToolSpec
 toolApi.getToolShort=getToolShort
 toolApi.isOnFootHud=isOnFootHud
 toolApi.canOpenInv=canOpenInv

 -- 1. Bottom-Center Hotbar (+ [3] Quick Snack/Heal + subtle [F1] hint)
 local hotbar=Instance.new("Frame",gui)
 hotbar.Name="Hotbar"
 hotbar.AnchorPoint=Vector2.new(.5,1)
 hotbar.Position=UDim2.new(.5,0,1,-24)
 hotbar.Size=UDim2.fromOffset(0,34)
 hotbar.AutomaticSize=Enum.AutomaticSize.X
 hotbar.BackgroundTransparency=1
 hotbar.Visible=false
 local hbLayout=Instance.new("UIListLayout",hotbar)
 hbLayout.FillDirection=Enum.FillDirection.Horizontal
 hbLayout.VerticalAlignment=Enum.VerticalAlignment.Center
 hbLayout.SortOrder=Enum.SortOrder.LayoutOrder
 hbLayout.Padding=UDim.new(0,6)

 local keyHintBar=Instance.new("TextLabel",gui)
 keyHintBar.Name="KeyHintBar"
 keyHintBar.AnchorPoint=Vector2.new(.5,1)
 keyHintBar.Position=UDim2.new(.5,0,1,-5)
 keyHintBar.Size=UDim2.fromOffset(480,15)
 keyHintBar.BackgroundTransparency=1
 keyHintBar.Font=Enum.Font.GothamMedium
 keyHintBar.TextSize=10
 keyHintBar.TextColor3=C("8aa4b6")
 keyHintBar.TextTransparency=.28
 keyHintBar.Text="[F1] Controls  •  [M] Star Map  •  [Shift] Sprint  •  [C] Crouch  •  [I] Bag  •  [K] Wrist"
 keyHintBar.Visible=false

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

 local function getFirstSnack()
  for _,item in ipairs(catalog.consumables or {}) do
   local n=math.floor(tonumber(pl:GetAttribute(item.key)) or 0)
   if n>0 then return item,n end
  end
  return nil,0
 end
 useQuickSnack=function()
  local item,n=getFirstSnack()
  if not item or n<=0 then
   say("No snacks in your bag yet! Visit Vending or Coffee Shops.")
   return
  end
  signal:FireServer("UseConsumable",item.key)
  if life and life.sound then life.sound("Cup") end
  say("Used "..item.name.."!")
 end

 local slotHands,stHands,barHands=makeSlot(1,"[1]  HANDS",100,function() setEquippedTool("Hands") end)
 local slotDrill,stDrill,barDrill=makeSlot(2,"[2]  PICKAXE",126,function() setEquippedTool(equippedTool=="HandDrill" and "Hands" or "HandDrill") end)
 slotDrill.AutomaticSize=Enum.AutomaticSize.X
 local drillSlotPad=Instance.new("UIPadding",slotDrill)
 drillSlotPad.PaddingLeft=UDim.new(0,12)
 drillSlotPad.PaddingRight=UDim.new(0,12)
 local slotSnack,stSnack,barSnack=makeSlot(3,"[3]  SNACK",112,useQuickSnack)
 slotSnack.AutomaticSize=Enum.AutomaticSize.X
 local snackPad=Instance.new("UIPadding",slotSnack)
 snackPad.PaddingLeft=UDim.new(0,10)
 snackPad.PaddingRight=UDim.new(0,10)
 local chipInv,stInv=makeSlot(4,"[I] BAG  •  0 kg ORE",164,function()
  if not invOpen and canOpenInv() then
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
  local snack,snackQty=getFirstSnack()
  if snack and snackQty>0 then
   local acc=snack.accent or "66e896"
   local shortName=(snack.heal and snack.heal>=45) and "HEAL" or "SNACK"
   slotSnack.Text=string.format("[3]  %s ×%d",shortName,snackQty)
   styleSlot(slotSnack,stSnack,barSnack,true,acc)
   slotSnack.BackgroundTransparency=.30
  else
   slotSnack.Text="[3]  NO SNACK"
   styleSlot(slotSnack,stSnack,barSnack,false,"586c7a")
   slotSnack.TextColor3=C("6a8090")
  end
  local ore=fmtVal(pl:GetAttribute("Ore") or 0)
  local now=os.clock()
  if now<oreFlashUntil then
   local alpha=math.clamp((oreFlashUntil-now)/.9,0,1)
   local flashCol=C("66e896"):Lerp(C("84f5ed"),1-alpha)
   chipInv.Text=oreFlashText and ("[I] BAG  •  "..oreFlashText.." ("..ore.." kg)") or ("[I] BAG  •  "..ore.." kg ORE")
   chipInv.TextColor3=C("e8fff2"):Lerp(C("d8e6f0"),1-alpha)
   chipInv.BackgroundColor3=C("0a231c"):Lerp(C("060d14"),1-alpha)
   chipInv.BackgroundTransparency=.22+.12*(1-alpha)
   stInv.Color=flashCol
   stInv.Transparency=.22+.50*(1-alpha)
  else
   oreFlashText=nil
   chipInv.Text="[I] BAG  •  "..ore.." kg ORE"
   chipInv.TextColor3=C("c9dbe8")
   chipInv.BackgroundColor3=C("060d14")
   chipInv.BackgroundTransparency=.34
   stInv.Color=C("84f5ed")
   stInv.Transparency=.72
  end
 end
 pl:GetAttributeChangedSignal("Ore"):Connect(updateHotbar)
 for _,item in ipairs(catalog.consumables or {}) do
  pl:GetAttributeChangedSignal(item.key):Connect(updateHotbar)
 end
 updateHotbar()
 toolApi.hotbar=hotbar
 toolApi.keyHintBar=keyHintBar
end

-- 2. Dynamic 4-Tier Hand Mining Tool Model + Beam & Spark Fx
do
 local getToolTier=toolApi.getToolTier
 local getToolSpec=toolApi.getToolSpec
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
  tier=math.clamp(math.floor(tonumber(tier) or 1),1,5)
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
 refreshDigRayParams=function()
  local inc={}
  local shop=workspace:FindFirstChild("MiningShop")
  local nodes=shop and shop:FindFirstChild("OreNodes")
  if nodes then
   for _,nodeModel in nodes:GetChildren() do
    if nodeModel:GetAttribute("Depleted")~=true then
     table.insert(inc,nodeModel)
    end
   end
  end
  local char=pl.Character
  local root=char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
  if root then
   local onPlanet=findPlanet(root.Position)~=nil
   local outerAster=(root.Position-V(0,1600,0)).Magnitude>540
   if onPlanet or outerAster then
    table.insert(inc,workspace.Terrain)
   end
  end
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
 toolApi.drillModel=drillModel
 toolApi.beamPart=beamPart
 toolApi.sparkPart=sparkPart
 toolApi.sparkLight=sparkLight
 toolApi.digRayParams=digRayParams
 toolApi.spawnPickaxeSparks=spawnPickaxeSparks
 toolApi.getState=function() return staticParts,spinParts,counterSpinParts,ringSpinParts,glowCells,emitterCore,currentToolSpec,swingPhase,swingActive,swingDidHit end
 toolApi.setSwing=function(p,a,h) swingPhase=p swingActive=a swingDidHit=h end
end

 -- 3. Minecraft-Style Slot Grid Inventory ([I]) + Right-Hand Inspector Panel
do
 local getToolTier=toolApi.getToolTier
 local getToolSpec=toolApi.getToolSpec
 local getToolShort=toolApi.getToolShort
 local canOpenInv=toolApi.canOpenInv
 local invTab=1
 local selectedKey=nil

 local TIER_ROMAN={"I","II","III","IV","V"}
 local TIER_NAMES={"TIER I","TIER II","TIER III","TIER IV","TIER V VOID"}
 local TIER_COLORS={"8fa8b8","66e896","ffb971","c6a4ff","ff3b6b"}
 local PLANET_UNLOCKS={
  "NOVA-9 & JAVA-7",
  "NOVA-9, JAVA-7, CRYO-4",
  "+ PYRO-X Volcanic",
  "+ AETHER-9 Hyper-O2",
  "ALL PLANETS + VOID RIFT",
 }
 local ORIGIN_MAP={
  Ore="Asteroid Belt",
  RefinedAlloy="Refinery / Foundry",
  Coffee="Station / Belt",
  RoastedCoffee="Ship Roaster",
  GroundCoffee="Ship Grinder",
  InfusedCoffee="Ship Infuser",
 }
 local SHORT_NAMES={
  Ore="ORE",
  RefinedAlloy="ALLOY",
  Coffee="COFFEE",
  RoastedCoffee="ROASTED",
  GroundCoffee="GROUND",
  InfusedCoffee="RESERVE",
  AlbaRaw="ALBA RAW",AlbaRoasted="ALBA RST",AlbaGround="ALBA GRD",AlbaInfused="ALBA SUP",
  JavaRaw="JAVA RAW",JavaRoasted="JAVA RST",JavaGround="JAVA GRD",JavaInfused="JAVA SUP",
  CryoRaw="CRYO RAW",CryoRoasted="CRYO RST",CryoGround="CRYO GRD",CryoInfused="CRYO SUP",
  PyroRaw="PYRO RAW",PyroRoasted="PYRO RST",PyroGround="PYRO GRD",PyroInfused="PYRO SUP",
  AetherRaw="AETH RAW",AetherRoasted="AETH RST",AetherGround="AETH GRD",AetherInfused="AETH SUP",
 }
 local MODULES={
  {"Hull","Stock1"},{"Cockpit","Stock2"},{"Reactor","Stock3"},
  {"Gyro","Stock4"},{"Retro","Stock5"},{"O2 Tank","Stock6"},
  {"Fuel Tank","Stock7"},{"Cargo Pod","Stock8"},{"Mining Drill","Stock9"},
  {"Battery Pack","Stock10"},{"Solar Gen","Stock11"},{"Crew Seat","Stock12"},
  {"Roaster","Stock13"},{"Infuser","Stock14"},{"Spotlight","Stock15"},
  {"Armor Wing","Stock16"},{"Shield Cap","Stock17"},
 }

 local function fmtTrim(n,dec)
  local s=string.format("%."..dec.."f",n)
  s=string.gsub(s,"%.?0+$","")
  return s
 end
 local function fmtKg(kg)
  kg=tonumber(kg) or 0
  if kg>0 and kg<1 then
   return string.format("%d g",math.floor(kg*1000+.5))
  end
  return fmtTrim(kg,2).." kg"
 end
 local function fmtGramsBadge(g)
  g=tonumber(g) or 0
  if g>=1000 then return fmtTrim(g/1000,1).." kg" end
  return string.format("%d g",math.floor(g+.5))
 end
 local function fmtGramsExact(g)
  g=tonumber(g) or 0
  if g>=1000 then return fmtTrim(g/1000,2).." kg" end
  return string.format("%d g",math.floor(g+.5))
 end
 local function fmtSC(n)
  n=math.floor((tonumber(n) or 0)+.5)
  local s=tostring(n)
  local rev=string.reverse(s)
  rev=string.gsub(rev,"(%d%d%d)","%1,")
  rev=string.gsub(rev,",$","")
  return string.reverse(rev).." SC"
 end
 local function getSuitTier()
  local list=catalog.suitUpgrades
  local n=math.floor(tonumber(pl:GetAttribute("SuitTier")) or 1)
  local maxT=(list and #list>0) and math.max(#list,5) or 5
  return math.clamp(n,1,maxT)
 end
 local function getSuitSpec(tier)
  local list=catalog.suitUpgrades
  local t=tier or getSuitTier()
  if list and list[t] then return list[t] end
  if t>=5 then
   return {tier=5,name="Void Sovereign Exo-Suit",price=95000,maxO2=550,maxHP=300,drainMult=0.25,walkSpeed=22,sprintSpeed=32,accent="ff3b6b",desc="Max O2 (550) • -75% drain • Apex speed"}
  end
  return {tier=1,name="Standard EVA Suit",price=0,maxO2=100,maxHP=100,drainMult=1.0,walkSpeed=14,accent="84f5ed",desc="Basic pressurized station suit."}
 end
 local function getPartTier(id,spec)
  local t=nil
  if capitalBlocks and type(capitalBlocks.getTier)=="function" then
   local ok,val=pcall(capitalBlocks.getTier,id)
   if ok and type(val)=="number" then t=val end
  end
  if not t and spec then
   if type(spec.tier)=="number" then t=spec.tier
   elseif spec.blackMarketOnly==true then t=5
   elseif type(spec.requiresTool)=="number" then t=spec.requiresTool
   elseif type(spec.miningTier)=="number" then t=spec.miningTier end
  end
  if not t and id>=150 and id<=155 then t=5 end
  if type(t)=="number" then return math.clamp(math.floor(t),1,5) end
  return nil
 end
 local function gradeListData()
  return catalog.coffeeGrades or {
   {key="AlbaRaw",name="Alba Raw Beans",origin="NOVA-9",sellPerKg=5,color="d2a97e"},
   {key="AlbaRoasted",name="Alba Roasted",origin="NOVA-9",sellPerKg=85,color="ffb971"},
   {key="AlbaGround",name="Alba Ground Espresso",origin="NOVA-9",sellPerKg=170,color="68ede7"},
   {key="AlbaInfused",name="Alba Volcanic Reserve",origin="NOVA-9",sellPerKg=340,color="ff8a5b"},
   {key="JavaRaw",name="Java Raw Beans",origin="JAVA-7",sellPerKg=9,color="a4d4a2"},
   {key="JavaRoasted",name="Java Roasted",origin="JAVA-7",sellPerKg=155,color="66e896"},
   {key="JavaGround",name="Java Ground Espresso",origin="JAVA-7",sellPerKg=310,color="66f5d5"},
   {key="JavaInfused",name="Java Bio-Crystal Reserve",origin="JAVA-7",sellPerKg=620,color="c6a4ff"},
   {key="CryoRaw",name="Cryo Raw Beans",origin="CRYO-4",sellPerKg=18,color="8cc8e6"},
   {key="CryoRoasted",name="Cryo Roasted",origin="CRYO-4",sellPerKg=320,color="6ce4ff"},
   {key="CryoGround",name="Cryo Ground Espresso",origin="CRYO-4",sellPerKg=640,color="a8f3ff"},
   {key="CryoInfused",name="Cryo Frost Reserve",origin="CRYO-4",sellPerKg=1280,color="c6f9ff"},
   {key="PyroRaw",name="Pyro Raw Beans",origin="PYRO-X",sellPerKg=32,color="c97a63"},
   {key="PyroRoasted",name="Pyro Roasted",origin="PYRO-X",sellPerKg=560,color="ff7c4d"},
   {key="PyroGround",name="Pyro Ground Espresso",origin="PYRO-X",sellPerKg=1120,color="ff5c38"},
   {key="PyroInfused",name="Pyro Ember Reserve",origin="PYRO-X",sellPerKg=2240,color="ffaa55"},
   {key="AetherRaw",name="Aether Raw Beans",origin="AETHER-9",sellPerKg=55,color="7be3b8"},
   {key="AetherRoasted",name="Aether Roasted",origin="AETHER-9",sellPerKg=950,color="48f5a8"},
   {key="AetherGround",name="Aether Ground Espresso",origin="AETHER-9",sellPerKg=1900,color="98ffcf"},
   {key="AetherInfused",name="Aether Star Reserve",origin="AETHER-9",sellPerKg=3800,color="ffe47a"},
  }
 end
 local function buildItemList(filterTag)
  local items={}
  local wantGear=(filterTag=="ALL" or filterTag=="GEAR")
  local wantCargo=(filterTag=="ALL" or filterTag=="CARGO")
  local wantParts=(filterTag=="ALL" or filterTag=="PARTS")
  if wantGear then
   local tTier=getToolTier()
   local tSpec=getToolSpec(tTier)
   table.insert(items,{
    key="gear:pickaxe",kind="pickaxe",cat="GEAR",catLabel="PICKAXE",
    name=tSpec.name or ("Pickaxe T"..tTier),
    tier=math.clamp(tTier,1,5),
    topBadge=TIER_ROMAN[math.clamp(tTier,1,5)] or ("I"),
    botBadge="T"..tTier,
    accent=tSpec.accent or TIER_COLORS[math.clamp(tTier,1,5)] or "ffb971",
    itemType="tool",itemKey=tSpec.style or "pickaxe",
    spec=tSpec,
   })
   local sTier=getSuitTier()
   local sSpec=getSuitSpec(sTier)
   table.insert(items,{
    key="gear:suit",kind="suit",cat="GEAR",catLabel="SPACESUIT",
    name=sSpec.name or ("Spacesuit MK"..sTier),
    tier=math.clamp(sTier,1,5),
    topBadge=TIER_ROMAN[math.clamp(sTier,1,5)] or "I",
    botBadge="MK"..sTier,
    accent=sSpec.accent or TIER_COLORS[math.clamp(sTier,1,5)] or "84f5ed",
    itemType="suit",itemKey=sTier,
    spec=sSpec,
   })
  end
  if wantCargo then
   for _,comm in ipairs(catalog.commodities or {}) do
    local qty=tonumber(pl:GetAttribute(comm.key)) or 0
    if qty>0 then
     table.insert(items,{
      key="cargo:"..comm.key,kind="cargo",cat="CARGO",catLabel="CARGO",
      name=comm.name or comm.key,
      shortName=SHORT_NAMES[comm.key] or string.upper(comm.key),
      qty=qty,isGrams=false,
      botBadge=fmtKg(qty),
      sellPerKg=tonumber(comm.sell) or 0,
      origin=ORIGIN_MAP[comm.key] or "Asteroid Belt",
      accent=comm.color or "84f5ed",
      itemType="commodity",itemKey=comm.key,
     })
    end
   end
   for _,gr in ipairs(gradeListData()) do
    local g=tonumber(pl:GetAttribute(gr.key)) or 0
    if g>0 then
     table.insert(items,{
      key="coffee:"..gr.key,kind="coffee",cat="CARGO",catLabel="COFFEE",
      name=gr.name or gr.key,
      shortName=SHORT_NAMES[gr.key] or string.upper(gr.key),
      qty=g,isGrams=true,
      botBadge=fmtGramsBadge(g),
      sellPerKg=tonumber(gr.sellPerKg) or 0,
      origin=gr.origin or "Planet",
      accent=gr.color or "d2a97e",
      itemType="commodity",itemKey=gr.key,
     })
    end
   end
   for _,cons in ipairs(catalog.consumables or {}) do
    local n=math.floor(tonumber(pl:GetAttribute(cons.key)) or 0)
    if n>0 then
     table.insert(items,{
      key="cons:"..cons.key,kind="consumable",cat="CARGO",catLabel="CONSUMABLE",
      name=cons.name or cons.key,
      qty=n,
      botBadge="×"..n,
      accent=cons.accent or "ff9ed2",
      itemType="consumable",itemKey=cons.key,
      spec=cons,
     })
    end
   end
  end
  if wantParts then
   for k=1,169 do
    local n=math.floor(tonumber(pl:GetAttribute("Stock"..k)) or 0)
    if n>0 then
     local spec=getBlockSpec(k)
     local name=(spec and spec.name) or (MODULES[k] and MODULES[k][1]) or ("Part #"..k)
     local tier=getPartTier(k,spec)
     local isBM=(spec and spec.blackMarketOnly==true) or (k>=150 and k<=155)
     local acc=isBM and "ff3b6b" or ((spec and spec.accent) or (tier and TIER_COLORS[tier]) or "84f5ed")
     table.insert(items,{
      key="part:"..k,kind="part",cat="PARTS",catLabel=isBM and "VOID PART" or "SHIP PART",
      name=name,blockId=k,qty=n,
      tier=tier,
      topBadge=tier and TIER_ROMAN[tier] or nil,
      botBadge="×"..n,
      accent=acc,
      spec=spec,
     })
    end
   end
  end
  return items
 end
 local function addStatRow(parent,order,label,val,valHex)
  local row=Instance.new("Frame",parent)
  row.LayoutOrder=order
  row.Size=UDim2.new(1,-6,0,20)
  row.BackgroundColor3=C("0d1c29")
  row.BackgroundTransparency=.45
  row.BorderSizePixel=0
  corner(row,3)
  local kLbl=Instance.new("TextLabel",row)
  kLbl.BackgroundTransparency=1
  kLbl.Position=UDim2.fromOffset(8,0)
  kLbl.Size=UDim2.new(.48,-8,1,0)
  kLbl.Font=Enum.Font.GothamBold kLbl.TextSize=9
  kLbl.TextColor3=C("7f9aad") kLbl.TextXAlignment=Enum.TextXAlignment.Left
  kLbl.Text=label
  local vLbl=Instance.new("TextLabel",row)
  vLbl.BackgroundTransparency=1
  vLbl.Position=UDim2.new(.44,0,0,0)
  vLbl.Size=UDim2.new(.56,-8,1,0)
  vLbl.Font=Enum.Font.GothamBold vLbl.TextSize=10
  vLbl.TextColor3=C(valHex or "f2f6fa") vLbl.TextXAlignment=Enum.TextXAlignment.Right
  vLbl.TextTruncate=Enum.TextTruncate.AtEnd
  vLbl.Text=val
  return row
 end
 local function addDescLine(parent,order,text,hex)
  local lbl=Instance.new("TextLabel",parent)
  lbl.LayoutOrder=order
  lbl.Size=UDim2.new(1,-6,0,0)
  lbl.AutomaticSize=Enum.AutomaticSize.Y
  lbl.BackgroundColor3=C("0c1925")
  lbl.BackgroundTransparency=.55
  lbl.BorderSizePixel=0
  lbl.Font=Enum.Font.GothamMedium lbl.TextSize=10
  lbl.TextColor3=C(hex or "b8cddb")
  lbl.TextXAlignment=Enum.TextXAlignment.Left
  lbl.TextWrapped=true
  lbl.Text=text
  corner(lbl,3)
  local pd=Instance.new("UIPadding",lbl)
  pd.PaddingLeft=UDim.new(0,8) pd.PaddingRight=UDim.new(0,8)
  pd.PaddingTop=UDim.new(0,5) pd.PaddingBottom=UDim.new(0,5)
  return lbl
 end
 local function renderInspector(uiState,item)
  for _,c in ipairs(uiState.statsScroll:GetChildren()) do
   if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
  end
  for _,c in ipairs(uiState.inspPreview:GetChildren()) do c:Destroy() end
  uiState.actionBtn.Visible=false
  uiState.actionBtn.Active=false
  uiState.actionHint.Visible=false
  uiState.actionFn=nil
  if not item then
   uiState.inspName.Text="NOTHING SELECTED"
   uiState.inspTierPill.Visible=false
   uiState.inspCatPill.Visible=false
   uiState.inspTopBar.BackgroundColor3=C("84f5ed")
   uiState.inspStroke.Color=C("84f5ed")
   uiState.inspPreviewStroke.Color=C("84f5ed")
   addDescLine(uiState.statsScroll,1,"Click any slot on the left to inspect its value, mass, and stats.","7f9aad")
   return
  end
  local acc=item.accent or "84f5ed"
  uiState.inspTopBar.BackgroundColor3=C(acc)
  uiState.inspStroke.Color=C(acc)
  uiState.inspPreviewStroke.Color=C(acc)
  uiState.inspName.Text=item.name
  uiState.inspName.TextColor3=C(acc):Lerp(C("f4f8fc"),.48)
  if item.tier then
   local tCol=TIER_COLORS[item.tier] or acc
   uiState.inspTierPill.Visible=true
   uiState.inspTierPill.Text=TIER_NAMES[item.tier] or ("TIER "..item.tier)
   uiState.inspTierPill.TextColor3=C(tCol)
   uiState.inspTierPill.BackgroundColor3=C(tCol):Lerp(C("060d14"),.76)
   local ts=uiState.inspTierPill:FindFirstChildOfClass("UIStroke")
   if ts then ts.Color=C(tCol) end
  else
   uiState.inspTierPill.Visible=false
  end
  uiState.inspCatPill.Visible=true
  uiState.inspCatPill.Text=item.catLabel or item.cat
  if capitalBlocks then
   if item.blockId and capitalBlocks.renderPreview then
    pcall(capitalBlocks.renderPreview,uiState.inspPreview,item.blockId)
   elseif item.itemType and capitalBlocks.renderItemPreview then
    pcall(capitalBlocks.renderItemPreview,uiState.inspPreview,item.itemType,item.itemKey)
   end
  end
  local ord=0
  local function nextO() ord+=1 return ord end
  if item.kind=="cargo" or item.kind=="coffee" then
   local qtyKg=item.isGrams and (item.qty/1000) or item.qty
   local qtyStr=item.isGrams and fmtGramsExact(item.qty) or fmtKg(item.qty)
   local basePerKg=item.sellPerKg or 0
   local baseTot=math.floor(basePerKg*qtyKg+.5)
   local exchTot=math.floor(baseTot*1.25+.5)
   local bmTot=math.floor(baseTot*1.65+.5)
   addStatRow(uiState.statsScroll,nextO(),"QUANTITY",qtyStr,"f2f6fa")
   addStatRow(uiState.statsScroll,nextO(),"BASE VALUE",fmtSC(baseTot).." ("..fmtTrim(basePerKg,0).."/kg)","dce6ef")
   addStatRow(uiState.statsScroll,nextO(),"EXCHANGE +25%",fmtSC(exchTot),"66e896")
   addStatRow(uiState.statsScroll,nextO(),"BLACK MARKET +65%",fmtSC(bmTot),"ff3b6b")
   addStatRow(uiState.statsScroll,nextO(),"ORIGIN PLANET",string.upper(item.origin or "UNKNOWN"),acc)
   addDescLine(uiState.statsScroll,nextO(),"Sell at Aster Coffee Exchange (+25%) or Obsidian Rift (+65%).","9ab0c0")
   uiState.actionHint.Visible=true
   uiState.actionHint.Text="Trade at Exchange (+25%) or Rift (+65%)"
  elseif item.kind=="part" then
   local sp=item.spec
   local mass=(sp and sp.mass) or 1
   local price=(sp and sp.price) or 0
   local hp=(sp and sp.hp) or nil
   local szTxt
   if capitalBlocks and capitalBlocks.sizeLabel then
    local ok,lbl=pcall(capitalBlocks.sizeLabel,sp or item.blockId)
    if ok and lbl then szTxt=lbl end
   end
   if not szTxt and sp then
    local sx,sy,sz=sp.sx or 1,sp.sy or 1,sp.sz or 1
    szTxt=(sx==sy and sy==sz) and (sx.."×"..sz) or (sx.."×"..sy.."×"..sz)
   end
   addStatRow(uiState.statsScroll,nextO(),"OWNED","×"..tostring(item.qty),acc)
   addStatRow(uiState.statsScroll,nextO(),"MASS",fmtTrim(mass,1).." kg","dce6ef")
   addStatRow(uiState.statsScroll,nextO(),"BUY PRICE",price>0 and fmtSC(price) or "STARTER","8ef0b8")
   if szTxt or hp then
    addStatRow(uiState.statsScroll,nextO(),"SIZE / HP",(szTxt or "1×1")..(hp and ("  •  "..hp.." HP") or ""),"9cc4d8")
   end
   local lines=nil
   if capitalBlocks and type(capitalBlocks.statsLines)=="function" then
    local ok,res=pcall(capitalBlocks.statsLines,item.blockId)
    if ok and type(res)=="table" and #res>0 then lines=res end
   end
   if lines then
    for _,ln in ipairs(lines) do
     addDescLine(uiState.statsScroll,nextO(),tostring(ln),"c8e6f2")
    end
   else
    local desc=nil
    if capitalBlocks and type(capitalBlocks.friendlyDesc)=="function" then
     local ok,res=pcall(capitalBlocks.friendlyDesc,item.blockId)
     if ok and type(res)=="string" and res~="" then desc=res end
    end
    if not desc and sp and type(sp.desc)=="string" then desc=sp.desc end
    addDescLine(uiState.statsScroll,nextO(),desc or "Modular ship construction block.","b8cddb")
   end
   uiState.actionHint.Visible=true
   uiState.actionHint.Text="Install on ships inside the Dry Dock"
  elseif item.kind=="consumable" then
   local sp=item.spec or {}
   local heal=tonumber(sp.heal) or 0
   local spd=tonumber(sp.speed) or 0
   local jmp=tonumber(sp.jump) or 0
   local dur=tonumber(sp.dur) or 0
   local price=tonumber(sp.price) or 0
   addStatRow(uiState.statsScroll,nextO(),"OWNED","×"..tostring(item.qty),acc)
   addStatRow(uiState.statsScroll,nextO(),"HEAL HP",heal>0 and ("+"..heal.." HP") or "None","66e896")
   if spd>0 or jmp>0 then
    local buff={}
    if spd>0 then table.insert(buff,spd.." SPD") end
    if jmp>0 then table.insert(buff,fmtTrim(jmp,1).." JMP") end
    addStatRow(uiState.statsScroll,nextO(),"BUFF",table.concat(buff," • "),"84f5ed")
    addStatRow(uiState.statsScroll,nextO(),"DURATION",dur>0 and (dur.."s") or "Instant","ffb971")
   else
    addStatRow(uiState.statsScroll,nextO(),"DURATION","Instant","ffb971")
   end
   addStatRow(uiState.statsScroll,nextO(),"BUY PRICE",fmtSC(price),"8ef0b8")
   if sp.desc and sp.desc~="" then
    addDescLine(uiState.statsScroll,nextO(),sp.desc,"c8e6f2")
   end
   uiState.actionBtn.Visible=true
   uiState.actionBtn.Active=true
   uiState.actionBtn.Modal=invOpen
   uiState.actionBtn.Text="USE NOW"
   glassBtn(uiState.actionBtn,true,acc,"f2f6fa")
   uiState.actionBtn.BackgroundColor3=C(acc):Lerp(C("08131c"),.52)
   uiState.actionFn=function()
    if (tonumber(pl:GetAttribute(sp.key)) or 0)<=0 then return end
    signal:FireServer("UseConsumable",sp.key)
    if life and life.sound then life.sound("Cup") end
    say("Used "..(sp.name or sp.key).."!")
   end
  elseif item.kind=="pickaxe" then
   local sp=item.spec or {}
   local t=item.tier or 1
   addStatRow(uiState.statsScroll,nextO(),"TIER",(TIER_NAMES[t] or ("TIER "..t)),TIER_COLORS[t] or acc)
   addStatRow(uiState.statsScroll,nextO(),"YIELD",(sp.minYield or 1).."–"..(sp.maxYield or 1).." kg / hit","8ef0b8")
   addStatRow(uiState.statsScroll,nextO(),"SPEED",string.format("%.2fs / swing",tonumber(sp.cooldown) or .48),"84f5ed")
   addStatRow(uiState.statsScroll,nextO(),"REACH",(sp.range or 16).." studs","dce6ef")
   addStatRow(uiState.statsScroll,nextO(),"PLANET TIER",PLANET_UNLOCKS[t] or "ALL",TIER_COLORS[t] or "ffb971")
   if t>=4 or sp.unlocksShipDrill then
    addDescLine(uiState.statsScroll,nextO(),"Unlocks high-tier ship mining drills!","c6a4ff")
   else
    addDescLine(uiState.statsScroll,nextO(),"Upgrade at Mining Shops to harvest rarer planet coffee beans.","9ab0c0")
   end
   local eq=equippedTool=="HandDrill"
   uiState.actionBtn.Visible=true
   uiState.actionBtn.Active=true
   uiState.actionBtn.Modal=invOpen
   uiState.actionBtn.Text=eq and "PUT AWAY" or "EQUIP PICKAXE"
   glassBtn(uiState.actionBtn,eq,acc,"f2f6fa")
   uiState.actionFn=function()
    setEquippedTool(equippedTool=="HandDrill" and "Hands" or "HandDrill")
   end
  elseif item.kind=="suit" then
   local sp=item.spec or {}
   local t=item.tier or 1
   local drainPct=math.floor(((tonumber(sp.drainMult) or 1)*100)+.5)
   local walkSpd=tonumber(sp.walkSpeed) or 14
   local sprintSpd=tonumber(sp.sprintSpeed) or math.floor(walkSpd*1.45+.5)
   addStatRow(uiState.statsScroll,nextO(),"MAX O2",tostring(sp.maxO2 or 100).." O2","84f5ed")
   addStatRow(uiState.statsScroll,nextO(),"MAX HP",tostring(sp.maxHP or 100).." HP","66e896")
   addStatRow(uiState.statsScroll,nextO(),"O2 DRAIN",drainPct.."%"..(drainPct<100 and (" (-"..(100-drainPct).."%)") or ""),drainPct<100 and "ffb971" or "dce6ef")
   addStatRow(uiState.statsScroll,nextO(),"WALK / SPRINT",walkSpd.." / "..sprintSpd,"c6a4ff")
   addDescLine(uiState.statsScroll,nextO(),sp.desc or "Pressurized EVA spacesuit.","b8cddb")
   uiState.actionHint.Visible=true
   uiState.actionHint.Text="Always equipped • Upgrade at Shops"
  end
 end

 closeInv=function()
  if not invOpen then return end
  invOpen=false
  invRefreshTools=nil
  if invFrame then
   setGuiModal(invFrame,false)
   invFrame:Destroy() invFrame=nil
  end
  syncModalAttr()
  context:UnbindAction("InventoryPanel")
  prompts.Enabled=not waking
  local char=pl.Character
  local inCraft=char and (char:GetAttribute("Piloting") or char:GetAttribute("Flying"))
  if not menu and not tablet.active() and not wrist.active() and not scope and not inCraft then
   applyCameraView(true)
  end
 end

 local function openInv()
  if invOpen then closeInv() return end
  if menu then closeMenu() end
  if wrist.active() then wrist.close() end
  if lbOpen and closeLb then closeLb() end
  if controlsOpen and closeControls then closeControls() end
  stopDigging()
  invOpen=true
  syncModalAttr()
  local hooks={}
  local ok,err=pcall(function()
   local frame=Instance.new("Frame",gui)
   frame.Name="InventoryDrawer"
   frame.Size=UDim2.fromOffset(740,600)
   frame.AnchorPoint=Vector2.new(.5,.5)
   frame.Position=UDim2.fromScale(.5,.5)
   frame.BackgroundColor3=C("060d14")
   frame.BackgroundTransparency=.16
   frame.BorderSizePixel=0
   corner(frame,4)
   hairline(frame,"84f5ed",.62)
   accentBar(frame,"84f5ed",.08,"top")
   local sc=Instance.new("UIScale",frame)
   local curCam=workspace.CurrentCamera
   local vp=curCam and curCam.ViewportSize or Vector2.new(1280,720)
   sc.Scale=math.min(1.12,vp.X/780,vp.Y/640)
   invFrame=frame
   frame.Destroying:Connect(function()
    for _,h in hooks do h:Disconnect() end
    table.clear(hooks)
   end)

   local title=ui(frame,"INVENTORY",20,12,240,34)
   title.BackgroundTransparency=1 title.TextXAlignment=Enum.TextXAlignment.Left
   title.TextColor3=C("84f5ed") title.Font=Enum.Font.GothamBold title.TextSize=16
   local fundsTop=ui(frame,"",260,12,412,34)
   fundsTop.BackgroundTransparency=1 fundsTop.TextXAlignment=Enum.TextXAlignment.Right
   fundsTop.TextColor3=C("8ef0b8") fundsTop.Font=Enum.Font.GothamBold fundsTop.TextSize=11
   local function syncFunds()
    fundsTop.Text=string.format("%s  •  Bank %s",fmtSC(pl:GetAttribute("Credits") or 0),fmtSC(pl:GetAttribute("Bank") or 0))
   end
   syncFunds()
   table.insert(hooks,pl:GetAttributeChangedSignal("Credits"):Connect(syncFunds))
   table.insert(hooks,pl:GetAttributeChangedSignal("Bank"):Connect(syncFunds))

   local xBtn=ui(frame,"X",684,13,36,32,closeInv)
   xBtn.Modal=invOpen xBtn.Font=Enum.Font.GothamBold xBtn.TextSize=13
   xBtn.TextColor3=C("dce6ef") xBtn.BackgroundColor3=C("0f1d29") xBtn.BackgroundTransparency=.24
   corner(xBtn,2) hairline(xBtn,"84f5ed",.7)

   local TAB_DEFS={
    {name="ALL",tag="ALL",accent="84f5ed",w=132},
    {name="CARGO",tag="CARGO",accent="66e896",w=132},
    {name="PARTS",tag="PARTS",accent="ffb971",w=132},
    {name="GEAR",tag="GEAR",accent="c6a4ff",w=132},
    {name="SUIT & STYLE",tag="STYLE",accent="ff9ed2",w=140},
   }
   local tabBtns={}
   local tabX=20
   for i,td in ipairs(TAB_DEFS) do
    local b=ui(frame,td.name,tabX,52,td.w,32)
    b.Modal=invOpen b.Font=Enum.Font.GothamBold b.TextSize=11 corner(b,2)
    tabBtns[i]=b
    tabX+=td.w+8
   end

   local splitPane=Instance.new("Frame",frame)
   splitPane.Position=UDim2.fromOffset(20,94)
   splitPane.Size=UDim2.fromOffset(700,468)
   splitPane.BackgroundTransparency=1

   local stylePane=Instance.new("Frame",frame)
   stylePane.Position=UDim2.fromOffset(20,94)
   stylePane.Size=UDim2.fromOffset(700,468)
   stylePane.BackgroundTransparency=1
   stylePane.Visible=false

   -- Left Panel: Square Slot Grid (~58%)
   local bagCapKg=tonumber(catalog.PLAYER_CARGO_CAP_KG) or 25
   local countLbl=ui(splitPane,"0 ITEMS",2,0,92,20)
   countLbl.BackgroundTransparency=1 countLbl.Font=Enum.Font.GothamBold countLbl.TextSize=10
   countLbl.TextColor3=C("7f9aad") countLbl.TextXAlignment=Enum.TextXAlignment.Left
   local bagKgLbl=ui(splitPane,"Bag: 0.0 / "..bagCapKg.." kg",94,0,152,20)
   bagKgLbl.BackgroundTransparency=1 bagKgLbl.Font=Enum.Font.GothamBold bagKgLbl.TextSize=10
   bagKgLbl.TextColor3=C("8ef0b8") bagKgLbl.TextXAlignment=Enum.TextXAlignment.Center
   local shipCargoLbl=ui(splitPane,"Ship: 0.0 kg",248,0,154,20)
   shipCargoLbl.BackgroundTransparency=1 shipCargoLbl.Font=Enum.Font.GothamBold shipCargoLbl.TextSize=10
   shipCargoLbl.TextColor3=C("68ede7") shipCargoLbl.TextXAlignment=Enum.TextXAlignment.Right
   local function syncBagKg()
    local kg=catalog.calcPlayerCargoKg and catalog.calcPlayerCargoKg(pl) or 0
    bagKgLbl.Text=string.format("Bag: %.1f / %d kg",kg,bagCapKg)
    bagKgLbl.TextColor3=C(kg>=bagCapKg-0.01 and "ff6758" or (kg>=bagCapKg*0.8 and "ffb971" or "8ef0b8"))
   end
   local function syncShipCargo()
    local kg=tonumber(pl:GetAttribute("ShipCargoKg")) or 0
    shipCargoLbl.Text=string.format("Ship: %.1f kg",kg)
    shipCargoLbl.TextColor3=C(kg>0 and "68ede7" or "7f9aad")
   end
   syncBagKg()
   syncShipCargo()
   table.insert(hooks,pl:GetAttributeChangedSignal("ShipCargoKg"):Connect(syncShipCargo))
   for _,ck in ipairs(catalog.CARGO_KG_KEYS or {"Ore","RefinedAlloy","Coffee","RoastedCoffee","GroundCoffee","InfusedCoffee"}) do
    table.insert(hooks,pl:GetAttributeChangedSignal(ck):Connect(syncBagKg))
   end
   for _,gk in ipairs(catalog.CARGO_GRAM_KEYS or {}) do
    table.insert(hooks,pl:GetAttributeChangedSignal(gk):Connect(syncBagKg))
   end

   local gridScroll=Instance.new("ScrollingFrame",splitPane)
   gridScroll.Position=UDim2.fromOffset(0,24)
   gridScroll.Size=UDim2.fromOffset(404,408)
   gridScroll.CanvasSize=UDim2.new(0,0,0,0)
   gridScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
   gridScroll.ScrollBarThickness=4
   gridScroll.ScrollBarImageColor3=C("84f5ed")
   gridScroll.BackgroundColor3=C("0a1520")
   gridScroll.BackgroundTransparency=.42
   gridScroll.BorderSizePixel=0
   corner(gridScroll,3) hairline(gridScroll,"84f5ed",.82)
   local gridLayout=Instance.new("UIGridLayout",gridScroll)
   gridLayout.CellSize=UDim2.fromOffset(70,70)
   gridLayout.CellPadding=UDim2.fromOffset(8,8)
   gridLayout.SortOrder=Enum.SortOrder.LayoutOrder
   local gridPad=Instance.new("UIPadding",gridScroll)
   gridPad.PaddingLeft=UDim.new(0,8) gridPad.PaddingTop=UDim.new(0,8)
   gridPad.PaddingRight=UDim.new(0,12) gridPad.PaddingBottom=UDim.new(0,8)

   local emptyLbl=ui(splitPane,"No owned items in this tab yet.",0,24,404,408)
   emptyLbl.BackgroundTransparency=1 emptyLbl.Font=Enum.Font.GothamMedium
   emptyLbl.TextSize=12 emptyLbl.TextColor3=C("6a8394") emptyLbl.Visible=false emptyLbl.ZIndex=3

   local depBtn=ui(splitPane,"PUT ALL ON SHIP",0,438,198,30,function()
    signal:FireServer("Dock","TransferCargo",0,"DepositAll")
   end)
   depBtn.Modal=invOpen depBtn.Font=Enum.Font.GothamBold depBtn.TextSize=10 corner(depBtn,2)
   glassBtn(depBtn,false,"66e896","a8f5c4")
   local wdBtn=ui(splitPane,"TAKE ALL OFF SHIP",206,438,198,30,function()
    signal:FireServer("Dock","TransferCargo",0,"WithdrawAll")
   end)
   wdBtn.Modal=invOpen wdBtn.Font=Enum.Font.GothamBold wdBtn.TextSize=10 corner(wdBtn,2)
   glassBtn(wdBtn,false,"ffb971","ffe0b2")

   -- Right Panel: Inspector (~41%)
   local insp=Instance.new("Frame",splitPane)
   insp.Position=UDim2.fromOffset(416,0)
   insp.Size=UDim2.fromOffset(284,468)
   insp.BackgroundColor3=C("091420")
   insp.BackgroundTransparency=.22
   insp.BorderSizePixel=0
   corner(insp,4)
   local inspStroke=hairline(insp,"84f5ed",.66)
   local inspTopBar=accentBar(insp,"84f5ed",.08,"top")

   local prevBox=Instance.new("Frame",insp)
   prevBox.Position=UDim2.fromOffset(84,14)
   prevBox.Size=UDim2.fromOffset(116,116)
   prevBox.BackgroundColor3=C("0d1b28")
   prevBox.BackgroundTransparency=.12
   prevBox.BorderSizePixel=0
   corner(prevBox,6)
   local inspPreviewStroke=hairline(prevBox,"84f5ed",.45)
   local inspPreview=Instance.new("ViewportFrame",prevBox)
   inspPreview.Size=UDim2.fromScale(1,1)
   inspPreview.BackgroundTransparency=1
   inspPreview.BorderSizePixel=0

   local inspName=ui(insp,"",14,136,256,24)
   inspName.BackgroundTransparency=1 inspName.Font=Enum.Font.GothamBold inspName.TextSize=13
   inspName.TextColor3=C("f2f6fa") inspName.TextTruncate=Enum.TextTruncate.AtEnd

   local badgeRow=Instance.new("Frame",insp)
   badgeRow.Position=UDim2.fromOffset(14,162)
   badgeRow.Size=UDim2.fromOffset(256,20)
   badgeRow.BackgroundTransparency=1
   local brLayout=Instance.new("UIListLayout",badgeRow)
   brLayout.FillDirection=Enum.FillDirection.Horizontal
   brLayout.HorizontalAlignment=Enum.HorizontalAlignment.Center
   brLayout.VerticalAlignment=Enum.VerticalAlignment.Center
   brLayout.Padding=UDim.new(0,6)

   local inspTierPill=Instance.new("TextLabel",badgeRow)
   inspTierPill.Size=UDim2.fromOffset(0,18) inspTierPill.AutomaticSize=Enum.AutomaticSize.X
   inspTierPill.BackgroundColor3=C("1a2834") inspTierPill.BackgroundTransparency=.12
   inspTierPill.BorderSizePixel=0 inspTierPill.Font=Enum.Font.GothamBold inspTierPill.TextSize=9
   inspTierPill.TextColor3=C("ffb971") inspTierPill.Text="TIER I" inspTierPill.Visible=false
   corner(inspTierPill,3) hairline(inspTierPill,"ffb971",.35)
   local tpPad=Instance.new("UIPadding",inspTierPill)
   tpPad.PaddingLeft=UDim.new(0,7) tpPad.PaddingRight=UDim.new(0,7)

   local inspCatPill=Instance.new("TextLabel",badgeRow)
   inspCatPill.Size=UDim2.fromOffset(0,18) inspCatPill.AutomaticSize=Enum.AutomaticSize.X
   inspCatPill.BackgroundColor3=C("0f2232") inspCatPill.BackgroundTransparency=.18
   inspCatPill.BorderSizePixel=0 inspCatPill.Font=Enum.Font.GothamBold inspCatPill.TextSize=9
   inspCatPill.TextColor3=C("9cc4d8") inspCatPill.Text="ITEM" inspCatPill.Visible=false
   corner(inspCatPill,3) hairline(inspCatPill,"84f5ed",.55)
   local cpPad=Instance.new("UIPadding",inspCatPill)
   cpPad.PaddingLeft=UDim.new(0,7) cpPad.PaddingRight=UDim.new(0,7)

   local statsScroll=Instance.new("ScrollingFrame",insp)
   statsScroll.Position=UDim2.fromOffset(14,190)
   statsScroll.Size=UDim2.fromOffset(256,210)
   statsScroll.CanvasSize=UDim2.new(0,0,0,0)
   statsScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
   statsScroll.ScrollBarThickness=3
   statsScroll.ScrollBarImageColor3=C("84f5ed")
   statsScroll.BackgroundColor3=C("071019")
   statsScroll.BackgroundTransparency=.45
   statsScroll.BorderSizePixel=0
   corner(statsScroll,3) hairline(statsScroll,"84f5ed",.84)
   local stLayout=Instance.new("UIListLayout",statsScroll)
   stLayout.FillDirection=Enum.FillDirection.Vertical
   stLayout.SortOrder=Enum.SortOrder.LayoutOrder
   stLayout.Padding=UDim.new(0,4)
   local stPad=Instance.new("UIPadding",statsScroll)
   stPad.PaddingLeft=UDim.new(0,5) stPad.PaddingTop=UDim.new(0,5)
   stPad.PaddingRight=UDim.new(0,5) stPad.PaddingBottom=UDim.new(0,5)

   local uiState={
    inspTopBar=inspTopBar,inspStroke=inspStroke,inspPreviewStroke=inspPreviewStroke,
    inspPreview=inspPreview,inspName=inspName,inspTierPill=inspTierPill,inspCatPill=inspCatPill,
    statsScroll=statsScroll,actionFn=nil,slots={},itemsByKey={},
   }
   local actionBtn=ui(insp,"USE NOW",14,410,256,42,function()
    if uiState.actionFn then uiState.actionFn() end
   end)
   actionBtn.Modal=invOpen actionBtn.Font=Enum.Font.GothamBold actionBtn.TextSize=12
   actionBtn.Visible=false corner(actionBtn,3)
   uiState.actionBtn=actionBtn
   local actionHint=ui(insp,"",14,410,256,42)
   actionHint.BackgroundTransparency=1 actionHint.Font=Enum.Font.GothamMedium actionHint.TextSize=10
   actionHint.TextColor3=C("6f8ea1") actionHint.TextWrapped=true actionHint.Visible=false
   uiState.actionHint=actionHint

   local footer=ui(frame,"",20,572,700,18)
   footer.BackgroundTransparency=1 footer.Font=Enum.Font.GothamMedium footer.TextSize=10
   footer.TextColor3=C("7a94a6")
   local function updateFooter()
    local spec=getToolSpec()
    footer.Text=string.format("[I / X] Close   •   [1] Hands   •   [2] %s   •   [3] Quick Snack   •   Click any slot to inspect",getToolShort(spec))
   end
   updateFooter()

   local function selectKey(key)
    selectedKey=key
    for k,rec in pairs(uiState.slots) do
     local active=(k==key)
     rec.st.Color=C(active and "f2f6fa" or rec.acc)
     rec.st.Thickness=active and 2 or 1
     rec.st.Transparency=active and .05 or .56
     rec.btn.BackgroundColor3=C(active and "152b3d" or "0c1a27")
    end
    renderInspector(uiState,key and uiState.itemsByKey[key] or nil)
   end

   local function rebuildGrid()
    vState.invGen+=1
    local myGen=vState.invGen
    local tag=TAB_DEFS[invTab].tag
    if tag=="STYLE" then return end
    for _,c in ipairs(gridScroll:GetChildren()) do
     if c:IsA("TextButton") then c:Destroy() end
    end
    table.clear(uiState.slots)
    table.clear(uiState.itemsByKey)
    local items=buildItemList(tag)
    countLbl.Text=string.format("%d %s",#items,#items==1 and "ITEM" or "ITEMS")
    emptyLbl.Visible=(#items==0)
    local jobs={}
    local hasSelected=false
    for idx,item in ipairs(items) do
     uiState.itemsByKey[item.key]=item
     if item.key==selectedKey then hasSelected=true end
     local acc=item.accent or "84f5ed"
     local slot=Instance.new("TextButton",gridScroll)
     slot.LayoutOrder=idx
     slot.Size=UDim2.fromOffset(70,70)
     slot.Text=""
     slot.AutoButtonColor=false
     slot.Modal=invOpen
     slot.Active=true
     slot.BackgroundColor3=C("0c1a27")
     slot.BackgroundTransparency=.18
     slot.BorderSizePixel=0
     corner(slot,5)
     local st=hairline(slot,acc,.56)
     local vpFrame=Instance.new("ViewportFrame",slot)
     vpFrame.Position=UDim2.fromOffset(5,5)
     vpFrame.Size=UDim2.fromOffset(60,60)
     vpFrame.BackgroundTransparency=1
     vpFrame.BorderSizePixel=0
     if item.blockId then
      table.insert(jobs,{vp=vpFrame,blockId=item.blockId})
     elseif item.itemType then
      table.insert(jobs,{vp=vpFrame,itemType=item.itemType,itemKey=item.itemKey})
     end
     if item.topBadge then
      local tCol=item.tier and TIER_COLORS[item.tier] or acc
      local tb=Instance.new("TextLabel",slot)
      tb.Position=UDim2.fromOffset(3,3) tb.Size=UDim2.fromOffset(18,13)
      tb.BackgroundColor3=C(tCol):Lerp(C("060d14"),.70) tb.BackgroundTransparency=.06
      tb.BorderSizePixel=0 tb.Font=Enum.Font.GothamBold tb.TextSize=8
      tb.TextColor3=C(tCol) tb.Text=item.topBadge tb.ZIndex=3
      corner(tb,3) hairline(tb,tCol,.38)
     end
     if item.botBadge then
      local bb=Instance.new("TextLabel",slot)
      bb.AnchorPoint=Vector2.new(1,1)
      bb.Position=UDim2.new(1,-3,1,-3)
      bb.Size=UDim2.fromOffset(0,14)
      bb.AutomaticSize=Enum.AutomaticSize.X
      bb.BackgroundColor3=C("050b12") bb.BackgroundTransparency=.14
      bb.BorderSizePixel=0 bb.Font=Enum.Font.GothamBold bb.TextSize=8
      bb.TextColor3=C("f2f6fa") bb.Text=item.botBadge bb.ZIndex=3
      corner(bb,3)
      local bPad=Instance.new("UIPadding",bb)
      bPad.PaddingLeft=UDim.new(0,4) bPad.PaddingRight=UDim.new(0,4)
     end
     local myKey=item.key
     slot.Activated:Connect(function() selectKey(myKey) end)
     uiState.slots[myKey]={btn=slot,st=st,acc=acc}
    end
    if not hasSelected then
     selectedKey=(#items>0) and items[1].key or nil
    end
    selectKey(selectedKey)
    if #jobs>0 then
     task.spawn(function()
      for i,job in ipairs(jobs) do
       if not invOpen or vState.invGen~=myGen then return end
       if job.vp and job.vp.Parent and capitalBlocks then
        if job.blockId and capitalBlocks.renderPreview then
         pcall(capitalBlocks.renderPreview,job.vp,job.blockId)
        elseif job.itemType and capitalBlocks.renderItemPreview then
         pcall(capitalBlocks.renderItemPreview,job.vp,job.itemType,job.itemKey)
        end
       end
       if i%6==0 then task.wait() end
      end
     end)
    end
   end

   -- === SUIT & STYLE TAB ===
   do
    local suitIdx=pl:GetAttribute("Suit") or 1
    local gloveIdx=1
    for i,g in catalog.colors do if g[2]==pl:GetAttribute("GloveColor") then gloveIdx=i end end
    local h1=ui(stylePane,"PICK YOUR SPACESUIT",0,4,300,16)
    h1.BackgroundTransparency=1 h1.Font=Enum.Font.GothamBold h1.TextSize=10 h1.TextColor3=C("7f9aad") h1.TextXAlignment=Enum.TextXAlignment.Left
    local h2=ui(stylePane,"PICK YOUR GLOVE COLOR",0,204,300,16)
    h2.BackgroundTransparency=1 h2.Font=Enum.Font.GothamBold h2.TextSize=10 h2.TextColor3=C("7f9aad") h2.TextXAlignment=Enum.TextXAlignment.Left
    local suitBtns,gloveBtns={},{}
    local styleStatus=ui(stylePane,"",0,340,700,34)
    styleStatus.BackgroundColor3=C("0a1520") styleStatus.BackgroundTransparency=.32
    styleStatus.Font=Enum.Font.GothamBold styleStatus.TextSize=13 styleStatus.TextColor3=C("c6a4ff")
    corner(styleStatus,3) hairline(styleStatus,"c6a4ff",.68)
    local function syncStyleUI()
     local sName=catalog.suits[suitIdx] and catalog.suits[suitIdx][1] or "Survey"
     local gName=catalog.colors[gloveIdx] and catalog.colors[gloveIdx][1] or "Graphite"
     styleStatus.Text=sName.." Suit   •   "..gName.." Gloves"
     for i,b in suitBtns do
      local st=b:FindFirstChildOfClass("UIStroke")
      if st then st.Color=C(i==suitIdx and "c6a4ff" or "84f5ed") st.Transparency=i==suitIdx and .08 or .78 end
     end
     for i,b in gloveBtns do
      local st=b:FindFirstChildOfClass("UIStroke")
      if st then st.Color=C(i==gloveIdx and "c6a4ff" or "84f5ed") st.Transparency=i==gloveIdx and .08 or .78 end
     end
    end
    for i,v in catalog.suits do
     local b=ui(stylePane,v[1],(i-1)%2*356,26+math.floor((i-1)/2)*84,344,72,function() suitIdx=i syncStyleUI() end)
     b.Modal=invOpen b.BackgroundColor3=C(v[2]) b.BackgroundTransparency=.06
     b.Font=Enum.Font.GothamBold b.TextSize=14 b.TextColor3=C(i<=2 and "0d1924" or "f2f6fa")
     corner(b,4) hairline(b,"c6a4ff",.76)
     suitBtns[i]=b
    end
    for i,v in catalog.colors do
     local b=ui(stylePane,v[1],(i-1)*118,228,108,66,function() gloveIdx=i syncStyleUI() end)
     b.Modal=invOpen b.BackgroundColor3=C(v[2]) b.BackgroundTransparency=.06
     b.Font=Enum.Font.GothamBold b.TextSize=12 b.TextColor3=C((i==2 or i==3) and "0d1924" or "f2f6fa")
     corner(b,4) hairline(b,"c6a4ff",.76)
     gloveBtns[i]=b
    end
    local applyBtn=ui(stylePane,"SAVE MY SUIT & GLOVES",0,390,460,50,function()
     account:FireServer("Style",gloveIdx,suitIdx)
     say("Suit & gloves updated!")
    end)
    applyBtn.Modal=invOpen applyBtn.Font=Enum.Font.GothamBold applyBtn.TextSize=13 corner(applyBtn,3)
    glassBtn(applyBtn,true,"c6a4ff","f5efff")
    local ctrlOpenBtn=ui(stylePane,"CONTROLS  [F1]",476,390,224,50,function()
     closeInv()
     if openControls then openControls() end
    end)
    ctrlOpenBtn.Modal=invOpen ctrlOpenBtn.Font=Enum.Font.GothamBold ctrlOpenBtn.TextSize=12 corner(ctrlOpenBtn,3)
    glassBtn(ctrlOpenBtn,false,"84f5ed","e6f7ff")
    syncStyleUI()
   end

   local function setTab(idx)
    invTab=idx
    local isStyle=(TAB_DEFS[idx].tag=="STYLE")
    splitPane.Visible=not isStyle
    stylePane.Visible=isStyle
    for i,b in ipairs(tabBtns) do
     glassBtn(b,i==idx,TAB_DEFS[i].accent,"f2f6fa")
    end
    if not isStyle then rebuildGrid() end
   end
   for i,b in ipairs(tabBtns) do
    b.Activated:Connect(function() setTab(i) end)
   end

   invRefreshTools=function()
    updateFooter()
    if TAB_DEFS[invTab].tag~="STYLE" then rebuildGrid() end
   end

   local rebuildQueued=false
   local function scheduleRebuild()
    if rebuildQueued or not invOpen or TAB_DEFS[invTab].tag=="STYLE" then return end
    rebuildQueued=true
    task.defer(function()
     rebuildQueued=false
     if invOpen and TAB_DEFS[invTab].tag~="STYLE" then rebuildGrid() end
    end)
   end
   for _,comm in ipairs(catalog.commodities or {}) do
    table.insert(hooks,pl:GetAttributeChangedSignal(comm.key):Connect(scheduleRebuild))
   end
   for _,gr in ipairs(gradeListData()) do
    table.insert(hooks,pl:GetAttributeChangedSignal(gr.key):Connect(scheduleRebuild))
   end
   for _,cons in ipairs(catalog.consumables or {}) do
    table.insert(hooks,pl:GetAttributeChangedSignal(cons.key):Connect(scheduleRebuild))
   end
   for _,attr in ipairs({"ToolTier","SuitTier"}) do
    table.insert(hooks,pl:GetAttributeChangedSignal(attr):Connect(scheduleRebuild))
   end
   for k=1,169 do
    table.insert(hooks,pl:GetAttributeChangedSignal("Stock"..k):Connect(scheduleRebuild))
   end

   setTab(invTab)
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
   syncModalAttr()
   context:UnbindAction("InventoryPanel")
   prompts.Enabled=not waking
   local char=pl.Character
   local inCraft=char and (char:GetAttribute("Piloting") or char:GetAttribute("Flying"))
   if not menu and not tablet.active() and not wrist.active() and not scope and not inCraft then
    applyCameraView(true)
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
end

 -- 3b. Pooled Player Roster / Leaderboard (non-blocking Tab overlay)
do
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

 local lbHead=Instance.new("Frame",lbBody)
 lbHead.LayoutOrder=1 lbHead.BackgroundTransparency=1 lbHead.Size=UDim2.new(1,-24,0,44) lbHead.ZIndex=13
 local lbTitle=Instance.new("TextLabel",lbHead)
 lbTitle.BackgroundTransparency=1 lbTitle.Size=UDim2.new(.6,0,1,0) lbTitle.Position=UDim2.fromOffset(4,0)
 lbTitle.Font=Enum.Font.GothamBold lbTitle.TextSize=13 lbTitle.TextColor3=C("84f5ed")
 lbTitle.TextXAlignment=Enum.TextXAlignment.Left lbTitle.Text="ASTER HEIGHTS   •   PLAYERS" lbTitle.ZIndex=13
 lbOnline=Instance.new("TextLabel",lbHead)
 lbOnline.BackgroundTransparency=1 lbOnline.Size=UDim2.new(.4,-4,1,0) lbOnline.Position=UDim2.new(.6,0,0,0)
 lbOnline.Font=Enum.Font.GothamBold lbOnline.TextSize=10 lbOnline.TextColor3=C("7fa0b5")
 lbOnline.TextXAlignment=Enum.TextXAlignment.Right lbOnline.Text="1 ONLINE   •   TAB CLOSE" lbOnline.ZIndex=13

 local lbDiv1=Instance.new("Frame",lbBody)
 lbDiv1.LayoutOrder=2 lbDiv1.Size=UDim2.new(1,-24,0,1)
 lbDiv1.BackgroundColor3=C("84f5ed") lbDiv1.BackgroundTransparency=.78 lbDiv1.BorderSizePixel=0 lbDiv1.ZIndex=13

 local lbCols=Instance.new("Frame",lbBody)
 lbCols.LayoutOrder=3 lbCols.BackgroundTransparency=1 lbCols.Size=UDim2.new(1,-24,0,26) lbCols.ZIndex=13
 local function mkColLabel(parent,txt,x,w,align)
  local l=Instance.new("TextLabel",parent)
  l.BackgroundTransparency=1 l.Position=UDim2.fromOffset(x,0) l.Size=UDim2.fromOffset(w,26)
  l.Font=Enum.Font.GothamBold l.TextSize=10 l.TextColor3=C("6f8ea1")
  l.TextXAlignment=align or Enum.TextXAlignment.Left l.Text=txt l.ZIndex=13
  return l
 end
 mkColLabel(lbCols,"#",4,32)
 mkColLabel(lbCols,"PLAYER",36,240)
 mkColLabel(lbCols,"PLACE",276,175)
 mkColLabel(lbCols,"ORE",451,85,Enum.TextXAlignment.Right)
 mkColLabel(lbCols,"SC",536,116,Enum.TextXAlignment.Right)

 local lbRows=Instance.new("ScrollingFrame",lbBody)
 lbRows.LayoutOrder=4 lbRows.Size=UDim2.new(1,-24,0,0) lbRows.AutomaticSize=Enum.AutomaticSize.Y
 lbRows.CanvasSize=UDim2.new(0,0,0,0) lbRows.AutomaticCanvasSize=Enum.AutomaticSize.Y
 lbRows.ScrollBarThickness=3 lbRows.ScrollBarImageColor3=C("84f5ed")
 lbRows.BackgroundTransparency=1 lbRows.BorderSizePixel=0 lbRows.ZIndex=13
 local lbConstraint=Instance.new("UISizeConstraint",lbRows) lbConstraint.MaxSize=Vector2.new(999,340)
 local lbRowsLayout=Instance.new("UIListLayout",lbRows)
 lbRowsLayout.FillDirection=Enum.FillDirection.Vertical lbRowsLayout.SortOrder=Enum.SortOrder.LayoutOrder lbRowsLayout.Padding=UDim.new(0,4)
 local lbRowsPad=Instance.new("UIPadding",lbRows) lbRowsPad.PaddingBottom=UDim.new(0,6)

 local lbDiv2=Instance.new("Frame",lbBody)
 lbDiv2.LayoutOrder=5 lbDiv2.Size=UDim2.new(1,-24,0,1)
 lbDiv2.BackgroundColor3=C("84f5ed") lbDiv2.BackgroundTransparency=.78 lbDiv2.BorderSizePixel=0 lbDiv2.ZIndex=13

 local lbFoot=Instance.new("Frame",lbBody)
 lbFoot.LayoutOrder=6 lbFoot.BackgroundTransparency=1 lbFoot.Size=UDim2.new(1,-24,0,34) lbFoot.ZIndex=13
 lbFooter=Instance.new("TextLabel",lbFoot)
 lbFooter.BackgroundTransparency=1 lbFooter.Position=UDim2.fromOffset(4,0) lbFooter.Size=UDim2.new(.62,0,1,0)
 lbFooter.Font=Enum.Font.GothamMedium lbFooter.TextSize=10 lbFooter.TextColor3=C("8fa8b8")
 lbFooter.TextXAlignment=Enum.TextXAlignment.Left lbFooter.Text="" lbFooter.ZIndex=13
 local lbFootHint=Instance.new("TextLabel",lbFoot)
 lbFootHint.BackgroundTransparency=1 lbFootHint.Position=UDim2.new(.62,0,0,0) lbFootHint.Size=UDim2.new(.38,-4,1,0)
 lbFootHint.Font=Enum.Font.GothamBold lbFootHint.TextSize=10 lbFootHint.TextColor3=C("6a8394")
 lbFootHint.TextXAlignment=Enum.TextXAlignment.Right lbFootHint.Text="[I] BAG   •   [K] WRIST   •   [F1] HELP" lbFootHint.ZIndex=13

 local lbRowPool={}
 local function getPooledRow(i)
  local rec=lbRowPool[i]
  if rec then return rec end
  local row=Instance.new("Frame",lbRows)
  row.LayoutOrder=i row.Size=UDim2.new(1,0,0,36) row.BorderSizePixel=0 row.ZIndex=13
  corner(row,2)
  local st=hairline(row,"4a6b82",.76)
  local meBar=accentBar(row,"84f5ed",.06,"left") meBar.ZIndex=14 meBar.Visible=false
  local rankLbl=Instance.new("TextLabel",row)
  rankLbl.BackgroundTransparency=1 rankLbl.Position=UDim2.fromOffset(4,0) rankLbl.Size=UDim2.fromOffset(32,36)
  rankLbl.Font=Enum.Font.GothamBold rankLbl.TextSize=11 rankLbl.TextXAlignment=Enum.TextXAlignment.Left rankLbl.ZIndex=14
  local nameCell=Instance.new("Frame",row)
  nameCell.BackgroundTransparency=1 nameCell.Position=UDim2.fromOffset(36,0) nameCell.Size=UDim2.fromOffset(240,36)
  nameCell.ClipsDescendants=true nameCell.ZIndex=14
  local nameLayout=Instance.new("UIListLayout",nameCell)
  nameLayout.FillDirection=Enum.FillDirection.Horizontal nameLayout.VerticalAlignment=Enum.VerticalAlignment.Center
  nameLayout.SortOrder=Enum.SortOrder.LayoutOrder nameLayout.Padding=UDim.new(0,6)
  local dot=Instance.new("Frame",nameCell)
  dot.LayoutOrder=1 dot.Size=UDim2.fromOffset(6,6) dot.BorderSizePixel=0 dot.ZIndex=14 corner(dot,3)
  local dName=Instance.new("TextLabel",nameCell)
  dName.LayoutOrder=2 dName.BackgroundTransparency=1 dName.Size=UDim2.fromOffset(0,36) dName.AutomaticSize=Enum.AutomaticSize.X
  dName.Font=Enum.Font.GothamBold dName.TextSize=12 dName.TextColor3=C("f2f6fa") dName.TextXAlignment=Enum.TextXAlignment.Left dName.ZIndex=14
  local handle=Instance.new("TextLabel",nameCell)
  handle.LayoutOrder=3 handle.BackgroundTransparency=1 handle.Size=UDim2.fromOffset(0,36) handle.AutomaticSize=Enum.AutomaticSize.X
  handle.Font=Enum.Font.GothamMedium handle.TextSize=10 handle.TextColor3=C("7690a3") handle.ZIndex=14
  local pill=Instance.new("TextLabel",nameCell)
  pill.LayoutOrder=4 pill.BackgroundColor3=C("2c2012") pill.BackgroundTransparency=.15 pill.BorderSizePixel=0
  pill.Size=UDim2.fromOffset(36,16) pill.Font=Enum.Font.GothamBold pill.TextSize=9 pill.TextColor3=C("ffb971")
  pill.Text="DEV" pill.ZIndex=14 corner(pill,2) hairline(pill,"ffb971",.52)
  local secLbl=Instance.new("TextLabel",row)
  secLbl.BackgroundTransparency=1 secLbl.Position=UDim2.fromOffset(276,0) secLbl.Size=UDim2.fromOffset(175,36)
  secLbl.Font=Enum.Font.GothamMedium secLbl.TextSize=11 secLbl.TextXAlignment=Enum.TextXAlignment.Left
  secLbl.TextTruncate=Enum.TextTruncate.AtEnd secLbl.ZIndex=14
  local oreLbl=Instance.new("TextLabel",row)
  oreLbl.BackgroundTransparency=1 oreLbl.Position=UDim2.fromOffset(451,0) oreLbl.Size=UDim2.fromOffset(85,36)
  oreLbl.Font=Enum.Font.GothamMedium oreLbl.TextSize=11 oreLbl.TextColor3=C("8ef0b8") oreLbl.TextXAlignment=Enum.TextXAlignment.Right oreLbl.ZIndex=14
  local wealthLbl=Instance.new("TextLabel",row)
  wealthLbl.BackgroundTransparency=1 wealthLbl.Position=UDim2.fromOffset(536,0) wealthLbl.Size=UDim2.fromOffset(116,36)
  wealthLbl.Font=Enum.Font.GothamBold wealthLbl.TextSize=12 wealthLbl.TextColor3=C("f2f6fa") wealthLbl.TextXAlignment=Enum.TextXAlignment.Right wealthLbl.ZIndex=14
  rec={row=row,st=st,meBar=meBar,rankLbl=rankLbl,dot=dot,dName=dName,handle=handle,pill=pill,secLbl=secLbl,oreLbl=oreLbl,wealthLbl=wealthLbl}
  lbRowPool[i]=rec
  return rec
 end

 refreshLb=function()
  local list={}
  for _,p in game.Players:GetPlayers() do
   local credits=tonumber(p:GetAttribute("Credits")) or 0
   local bank=tonumber(p:GetAttribute("Bank")) or 0
   local ore=tonumber(p:GetAttribute("Ore")) or 0
   table.insert(list,{p=p,credits=credits,bank=bank,wealth=credits+bank,ore=ore,name=p.Name})
  end
  table.sort(list,function(a,b)
   if a.wealth~=b.wealth then return a.wealth>b.wealth end
   if a.ore~=b.ore then return a.ore>b.ore end
   return a.name<b.name
  end)
  lbOnline.Text=string.format("%d ONLINE   •   TAB CLOSE",#list)
  lbFooter.Text=string.format("SPACE CREDITS %s   •   BANK %s   •   COFFEE %s kg",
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
   local rec=getPooledRow(i)
   rec.row.Visible=true
   rec.row.BackgroundColor3=isMe and C("12273a") or C("0c1a27")
   rec.row.BackgroundTransparency=isMe and .22 or .34
   rec.st.Color=C(isMe and "84f5ed" or "4a6b82")
   rec.st.Transparency=isMe and .42 or .76
   rec.meBar.Visible=isMe
   rec.rankLbl.TextColor3=C(i==1 and "ffb971" or i==2 and "84f5ed" or i==3 and "d4a276" or "8fa8b8")
   rec.rankLbl.Text=string.format("#%02d",i)
   rec.dot.BackgroundColor3=C(isFlying and "84f5ed" or onPlanet and "ffb971" or "66e896")
   local cTag=p:GetAttribute("ClanTag")
   rec.dName.Text=(cTag and cTag~="" and ("["..cTag.."] ") or "")..p.DisplayName
   rec.dName.TextColor3=C((cTag and cTag~="" and p:GetAttribute("ClanColor")) or "f2f6fa")
   rec.handle.Visible=(p.DisplayName~=p.Name)
   if rec.handle.Visible then rec.handle.Text="@"..p.Name end
   rec.pill.Visible=(p:GetAttribute("Developer")==true)
   local sectorTxt="CHECK-IN"
   local onBM=root~=nil and (root.Position-BM_CENTER).Magnitude<=BM_SAFE_RAD
   if root then
    if hitPlanet then sectorTxt=hitPlanet.name
    elseif onBM then sectorTxt="OBSIDIAN RIFT"
    elseif (root.Position-AETHERIA_ZONE_CENTER).Magnitude<=620 then sectorTxt="AETHERIA"
    elseif (root.Position-V(0,1600,0)).Magnitude>950 then sectorTxt="DEEP SPACE"
    else sectorTxt=string.upper(tostring(wrist.location(root.Position))) end
   end
   rec.secLbl.Text=sectorTxt
   rec.secLbl.TextColor3=C(isFlying and "84f5ed" or (onBM and "ff3b6b") or (hitPlanet and hitPlanet.accent) or "9fb6c7")
   rec.oreLbl.Text=fmtVal(entry.ore).." kg"
   rec.wealthLbl.Text=fmtVal(entry.wealth).." Space Credits"
  end
  for i=#list+1,#lbRowPool do
   lbRowPool[i].row.Visible=false
  end
 end

 closeLb=function()
  lbOpen=false
  if lbFrame then lbFrame.Visible=false end
  syncModalAttr()
 end
 openLb=function()
  if invOpen and closeInv then closeInv() end
  if controlsOpen and closeControls then closeControls() end
  updateLbScale()
  lbOpen=true
  refreshLb()
  lbFrame.Visible=true
  syncModalAttr()
 end

 context:BindActionAtPriority("AsterLeaderboardTab",function(_,state)
  if state~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
  if input:GetFocusedTextBox() or waking then return Enum.ContextActionResult.Pass end
  if lbOpen then closeLb() else openLb() end
  return Enum.ContextActionResult.Sink
 end,false,4000,Enum.KeyCode.Tab)

 game.Players.PlayerAdded:Connect(function() if lbOpen then task.defer(refreshLb) end end)
 game.Players.PlayerRemoving:Connect(function() if lbOpen then task.defer(refreshLb) end end)
 task.spawn(function()
  while true do
   task.wait(.5)
   if lbOpen then refreshLb() end
  end
 end)
end

 -- 4b. Unified Status O2 Pill (bottom-left; never shows PRESSURIZED on toxic NOVA-9!)
do
 local o2Pill=Instance.new("Frame",gui)
 o2Pill.Name="StatusO2Pill"
 o2Pill.AnchorPoint=Vector2.new(0,1)
 o2Pill.Position=UDim2.new(0,18,1,-18)
 o2Pill.Size=UDim2.fromOffset(0,32)
 o2Pill.AutomaticSize=Enum.AutomaticSize.X
 o2Pill.BackgroundColor3=C("060d14")
 o2Pill.BackgroundTransparency=.22
 o2Pill.BorderSizePixel=0
 o2Pill.Visible=false
 corner(o2Pill,3)
 local o2Stroke=hairline(o2Pill,"66e896",.35)
 local o2Bar=accentBar(o2Pill,"66e896",.08,"left")
 local o2Lbl=Instance.new("TextLabel",o2Pill)
 o2Lbl.Name="Label" o2Lbl.BackgroundTransparency=1
 o2Lbl.Size=UDim2.fromOffset(0,32) o2Lbl.AutomaticSize=Enum.AutomaticSize.X
 o2Lbl.Font=Enum.Font.GothamBold o2Lbl.TextSize=11 o2Lbl.TextColor3=C("b8f7cf") o2Lbl.Text=""
 local o2Pad=Instance.new("UIPadding",o2Lbl) o2Pad.PaddingLeft=UDim.new(0,14) o2Pad.PaddingRight=UDim.new(0,14)

 local o2Hooks={}
 local o2PulseConn=nil
 local o2AlarmMode=false
 local function stopPulse()
  o2AlarmMode=false
  if o2PulseConn then o2PulseConn:Disconnect() o2PulseConn=nil end
 end
 local function startPulse()
  o2AlarmMode=true
  if o2PulseConn then return end
  o2PulseConn=run.Heartbeat:Connect(function()
   if not o2Pill.Visible or not o2AlarmMode then stopPulse() return end
   local t=.5+.5*math.sin(os.clock()*6.5)
   local col=C("ff5c5c"):Lerp(C("ffb967"),t)
   o2Stroke.Color=col o2Stroke.Transparency=.12+.22*t
   o2Bar.BackgroundColor3=col o2Lbl.TextColor3=col:Lerp(C("fff2e6"),.35)
   o2Pill.BackgroundColor3=C("260c0c"):Lerp(C("1a1008"),t)
  end)
 end
 local function updateO2Pill()
  local ch=pl.Character
  local onFoot=ch~=nil and not waking and not scope and not invOpen and not tablet.active()
   and not ch:GetAttribute("Piloting") and not ch:GetAttribute("Flying")
  if not onFoot then o2Pill.Visible=false stopPulse() return end
  local atmo=ch:GetAttribute("AtmoO2State")
  local cabin=ch:GetAttribute("CabinO2State")
  local suitO2=ch:GetAttribute("SuitO2")
  local suitMaxO2=ch:GetAttribute("SuitMaxO2")
  if type(suitMaxO2)~="number" or suitMaxO2<=0 then
   local stIdx=math.floor(tonumber(pl:GetAttribute("SuitTier")) or 1)
   local su=catalog.suitUpgrades and catalog.suitUpgrades[stIdx]
   suitMaxO2=(su and tonumber(su.maxO2)) or (stIdx>=5 and 550) or 100
  end
  local onGrav=ch:GetAttribute("OnShipGravity")==true
  local crewShip=ch:GetAttribute("CrewShip")~=nil
  local maxO2=math.max(100,math.floor(suitMaxO2+.5))
  local o2Num=type(suitO2)=="number" and math.clamp(math.floor(suitO2+.5),0,maxO2) or maxO2
  local o2Ratio=o2Num/math.max(1,maxO2)
  local o2Txt=maxO2>100 and string.format("%d/%d",o2Num,maxO2) or string.format("%d%%",o2Num)
  local chRoot=ch and (ch:FindFirstChild("HumanoidRootPart") or ch.PrimaryPart)
  local hitP=chRoot and findPlanet(chRoot.Position) or nil
  local pLblName=(hitP and hitP.name) or "PLANET"
  local onBM=chRoot~=nil and (chRoot.Position-BM_CENTER).Magnitude<=BM_SAFE_RAD
  if atmo=="TOXIC_NO_O2" then
   o2Pill.Visible=true
   o2Lbl.Text=string.format("%s  •  NO AIR (SUIT O2: %s)",pLblName,o2Txt)
   if o2Ratio<0.35 then startPulse()
   else
    stopPulse()
    o2Pill.BackgroundColor3=C("24150d") o2Stroke.Color=C("ff6758") o2Stroke.Transparency=.28
    o2Bar.BackgroundColor3=C("ffb971") o2Lbl.TextColor3=C("ffb971")
   end
  elseif cabin=="VACUUM" then
   o2Pill.Visible=true
   o2Lbl.Text=string.format("NO AIR  •  RAMP OPEN (SUIT O2: %s)",o2Txt)
   startPulse()
  elseif atmo=="BREATHABLE" then
   o2Pill.Visible=true stopPulse()
   o2Lbl.Text=string.format("%s  •  FRESH AIR (O2: %s)",pLblName,o2Txt)
   o2Pill.BackgroundColor3=C("081e15") o2Stroke.Color=C("66e896") o2Stroke.Transparency=.32
   o2Bar.BackgroundColor3=C("66e896") o2Lbl.TextColor3=C("66e896")
  elseif onBM then
   o2Pill.Visible=true stopPulse()
   o2Lbl.Text=string.format("OBSIDIAN RIFT  •  BLACK MARKET (O2: %s)",o2Txt)
   o2Pill.BackgroundColor3=C("220b14") o2Stroke.Color=C("ff3b6b") o2Stroke.Transparency=.28
   o2Bar.BackgroundColor3=C("ff3b6b") o2Lbl.TextColor3=C("ff8fa8")
  elseif cabin=="PRESSURIZED" or onGrav or crewShip then
   o2Pill.Visible=true stopPulse()
   o2Lbl.Text=string.format("SHIP AIR OK  •  SUIT O2: %s",o2Txt)
   o2Pill.BackgroundColor3=C("060d14") o2Stroke.Color=C("66e896") o2Stroke.Transparency=.34
   o2Bar.BackgroundColor3=C("66e896") o2Lbl.TextColor3=C("b8f7cf")
  elseif type(suitO2)=="number" and o2Num<maxO2-0.5 then
   o2Pill.Visible=true stopPulse()
   o2Lbl.Text=string.format("SUIT O2: %s",o2Txt)
   o2Pill.BackgroundColor3=C("060d14") o2Stroke.Color=C(o2Ratio<0.35 and "ff6758" or "84f5ed") o2Stroke.Transparency=.32
   o2Bar.BackgroundColor3=C(o2Ratio<0.35 and "ff6758" or "84f5ed") o2Lbl.TextColor3=C("d8f2f5")
  else
   o2Pill.Visible=false stopPulse()
  end
 end
 local function bindO2Char(ch)
  for _,h in o2Hooks do h:Disconnect() end
  table.clear(o2Hooks)
  stopPulse()
  if not ch then o2Pill.Visible=false return end
  for _,attr in {"AtmoO2State","CabinO2State","SuitO2","SuitMaxO2","OnShipGravity","CrewShip","Piloting","Flying"} do
   table.insert(o2Hooks,ch:GetAttributeChangedSignal(attr):Connect(updateO2Pill))
  end
  updateO2Pill()
 end
 if pl.Character then bindO2Char(pl.Character) end
 pl.CharacterAdded:Connect(bindO2Char)
 gui:GetAttributeChangedSignal("Started"):Connect(updateO2Pill)
 task.spawn(function()
  while true do
   task.wait(.25)
   updateO2Pill()
  end
 end)
end

-- 4c. Overhead Player Usernames + [CLAN] Tags (BillboardGui, MaxDistance 120)
do
 local plates={}
 local function refreshPlate(other)
  local rec=plates[other]
  if not rec or not rec.lbl or not rec.lbl.Parent then return end
  local tag=other:GetAttribute("ClanTag")
  local col=other:GetAttribute("ClanColor") or "84f5ed"
  if type(tag)=="string" and tag~="" then
   rec.tagLbl.Visible=true
   rec.tagLbl.Text="["..tag.."] "
   rec.tagLbl.TextColor3=C(col)
  else
   rec.tagLbl.Visible=false
  end
  rec.lbl.Text=other.DisplayName
  if other.DisplayName~=other.Name then
   rec.subLbl.Visible=true
   rec.subLbl.Text="@"..other.Name
  else
   rec.subLbl.Visible=false
  end
 end
 local function attachPlate(other,char)
  if other==pl or not char then return end
  local head=char:WaitForChild("Head",8) or char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
  if not head or other.Character~=char then return end
  local old=head:FindFirstChild("PlayerNameplate")
  if old then old:Destroy() end
  local bb=Instance.new("BillboardGui")
  bb.Name="PlayerNameplate"
  bb.Adornee=head
  bb.StudsOffset=V(0,2.75,0)
  bb.Size=UDim2.fromOffset(196,42)
  bb.MaxDistance=120
  bb.AlwaysOnTop=false
  bb.LightInfluence=0
  bb.ResetOnSpawn=false
  bb.Parent=head
  local row=Instance.new("Frame",bb)
  row.BackgroundColor3=C("060d14") row.BackgroundTransparency=.42 row.BorderSizePixel=0
  row.Size=UDim2.fromScale(1,0) row.AutomaticSize=Enum.AutomaticSize.Y
  row.Position=UDim2.fromScale(.5,.5) row.AnchorPoint=Vector2.new(.5,.5)
  corner(row,4) hairline(row,"84f5ed",.65)
  local pad=Instance.new("UIPadding",row)
  pad.PaddingLeft=UDim.new(0,6) pad.PaddingRight=UDim.new(0,6) pad.PaddingTop=UDim.new(0,3) pad.PaddingBottom=UDim.new(0,3)
  local vl=Instance.new("UIListLayout",row)
  vl.FillDirection=Enum.FillDirection.Vertical vl.HorizontalAlignment=Enum.HorizontalAlignment.Center
  vl.SortOrder=Enum.SortOrder.LayoutOrder vl.Padding=UDim.new(0,0)
  local topLine=Instance.new("Frame",row)
  topLine.LayoutOrder=1 topLine.BackgroundTransparency=1 topLine.Size=UDim2.fromOffset(0,18) topLine.AutomaticSize=Enum.AutomaticSize.X
  local hl=Instance.new("UIListLayout",topLine)
  hl.FillDirection=Enum.FillDirection.Horizontal hl.VerticalAlignment=Enum.VerticalAlignment.Center hl.SortOrder=Enum.SortOrder.LayoutOrder
  local tagLbl=Instance.new("TextLabel",topLine)
  tagLbl.LayoutOrder=1 tagLbl.BackgroundTransparency=1 tagLbl.Size=UDim2.fromOffset(0,18) tagLbl.AutomaticSize=Enum.AutomaticSize.X
  tagLbl.Font=Enum.Font.GothamBold tagLbl.TextSize=12 tagLbl.Text=""
  local lbl=Instance.new("TextLabel",topLine)
  lbl.LayoutOrder=2 lbl.BackgroundTransparency=1 lbl.Size=UDim2.fromOffset(0,18) lbl.AutomaticSize=Enum.AutomaticSize.X
  lbl.Font=Enum.Font.GothamBold lbl.TextSize=12 lbl.TextColor3=C("f2f6fa") lbl.Text=other.DisplayName
  local subLbl=Instance.new("TextLabel",row)
  subLbl.LayoutOrder=2 subLbl.BackgroundTransparency=1 subLbl.Size=UDim2.fromOffset(0,12) subLbl.AutomaticSize=Enum.AutomaticSize.X
  subLbl.Font=Enum.Font.GothamMedium subLbl.TextSize=9 subLbl.TextColor3=C("8fa8b8") subLbl.Text=""
  plates[other]={bb=bb,tagLbl=tagLbl,lbl=lbl,subLbl=subLbl}
  refreshPlate(other)
 end
 local function watchPlayer(other)
  if other==pl then return end
  if other.Character then task.spawn(attachPlate,other,other.Character) end
  other.CharacterAdded:Connect(function(ch) task.spawn(attachPlate,other,ch) end)
  for _,attr in {"ClanTag","ClanColor","Faction"} do
   other:GetAttributeChangedSignal(attr):Connect(function() refreshPlate(other) end)
  end
 end
 for _,other in game.Players:GetPlayers() do watchPlayer(other) end
 game.Players.PlayerAdded:Connect(watchPlayer)
 game.Players.PlayerRemoving:Connect(function(other) plates[other]=nil end)
end

 -- 4. Zero-G EVA Jetpack Controller
do
 local evaHud=Instance.new("Frame",gui)
 evaHud.Name="EVAHud"
 evaHud.AnchorPoint=Vector2.new(.5,0)
 evaHud.Position=UDim2.new(.5,0,0,14)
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
 evaLbl.Text="SPACE JETPACK   •   WASD + SPACE/CTRL   •   SHIFT BOOST   •   F BOARD SHIP"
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
  local inAetheria=root~=nil and (root.Position-AETHERIA_ZONE_CENTER).Magnitude<=620
  local inBlackMarket=root~=nil and (root.Position-BM_CENTER).Magnitude<=BM_SAFE_RAD
  local want=char~=nil and root~=nil and hum~=nil and hum.Health>0
   and not hum.Sit and not inAetheria and not inBlackMarket
   and not char:GetAttribute("OnShipGravity") and not char:GetAttribute("CrewShip") and not char:GetAttribute("TransitSeat")
   and not char:GetAttribute("Flying") and not char:GetAttribute("Piloting")
   and not noclip and not waking and not scope
   and outAster and outPlanet
  if not want then
   if evaActive then exitEVA() end
   return
  end
  if not evaActive then
   if planetActive then exitPlanet(false) end
   evaActive=true evaChar=char evaHum=hum
   hum.PlatformStand=true hum.AutoRotate=false
   hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown,false)
   hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,false)
   evaAtt=Instance.new("Attachment") evaAtt.Name="EVAGravAtt" evaAtt.Parent=root
   evaForce=Instance.new("VectorForce") evaForce.Name="EVAGravForce"
   evaForce.Attachment0=evaAtt evaForce.ApplyAtCenterOfMass=true evaForce.RelativeTo=Enum.ActuatorRelativeTo.World
   evaForce.Force=V(0,math.max(1,root.AssemblyMass)*workspace.Gravity,0) evaForce.Parent=root
   evaAlign=Instance.new("AlignOrientation") evaAlign.Name="EVAAlign"
   evaAlign.Mode=Enum.OrientationAlignmentMode.OneAttachment evaAlign.Attachment0=evaAtt
   evaAlign.MaxTorque=1e6 evaAlign.Responsiveness=18 evaAlign.RigidityEnabled=false evaAlign.Parent=root
   signal:FireServer("EVAState",true)
   evaHud.Visible=true
  end
  evaForce.Force=V(0,math.max(1,root.AssemblyMass)*workspace.Gravity,0)
  local cam=workspace.CurrentCamera
  if not cam then return end
  local lookFlat=V(cam.CFrame.LookVector.X,0,cam.CFrame.LookVector.Z)
  if lookFlat.Magnitude>1e-3 then
   evaAlign.CFrame=CFrame.lookAt(V(),lookFlat.Unit,V(0,1,0))
  end
  local modalOpen=menu~=nil or invOpen or lbOpen or controlsOpen or mapOpen or tablet.active() or wrist.active() or pl:GetAttribute("CommsOpen")==true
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
    root.AssemblyLinearVelocity=curVel:Lerp(move.Unit*maxSpd,1-math.exp(-5.5*dt))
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
end

 -- 5. Hotbar + 4-Tier Hand Tool Render Loop
do
 local A=CFrame.Angles
 local drillAnim={a=0,k=0,s=0}
 local hotbar=toolApi.hotbar
 local keyHintBar=toolApi.keyHintBar
 local isOnFootHud=toolApi.isOnFootHud
 local drillModel=toolApi.drillModel
 local beamPart=toolApi.beamPart
 local sparkPart=toolApi.sparkPart
 local sparkLight=toolApi.sparkLight
 local digRayParams=toolApi.digRayParams
 local spawnPickaxeSparks=toolApi.spawnPickaxeSparks

 run:BindToRenderStep("AsterHandDrill",Enum.RenderPriority.Camera.Value+18,function(dt)
  dt=math.clamp(dt,0,.1)
  local showHud=isOnFootHud()
  hotbar.Visible=showHud
  keyHintBar.Visible=showHud
  if showHud and os.clock()<oreFlashUntil+.08 then updateHotbar() end

  local showDrill=isDrillVisible()
  if not showDrill then
   if drillModel.Parent then drillModel.Parent=nil end
   local _,_,_,_,_,_,_,_,swingActive=toolApi.getState()
   if digging or swingActive or beamPart.Parent or sparkPart.Parent then stopDigging() end
   return
  end
  if digging and not input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
   digging=false
  end

  local staticParts,spinParts,counterSpinParts,ringSpinParts,glowCells,emitterCore,spec,swingPhase,swingActive,swingDidHit=toolApi.getState()
  local style=spec.style or "pickaxe"
  local isPick=style=="pickaxe"
  local cam=workspace.CurrentCamera
  if not cam then return end
  if drillModel.Parent~=workspace then drillModel.Parent=workspace end
  drillAnim.s+=dt
  local char=pl.Character
  local root=char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
  local spd=root and math.min(root.AssemblyLinearVelocity.Magnitude/16,1.4) or 0
  local idleX=math.sin(drillAnim.s*1.6)*.014+math.sin(drillAnim.s*7.2)*.018*spd
  local idleY=math.cos(drillAnim.s*2.2)*.016+math.abs(math.cos(drillAnim.s*7.2))*.016*spd

  if isPick then
   beamPart.Parent=nil sparkPart.Parent=nil
   if (digging or pickSwingQueued) and not swingActive then
    swingActive=true swingPhase=0 swingDidHit=false pickSwingQueued=false
   end
   local dur=math.max(.26,tonumber(spec.cooldown) or .48)
   local pPitch,pRoll,pYaw,pFwd,pUp,pSide=0,0,0,0,0,0
   if swingActive then
    swingPhase+=dt/dur
    local t=math.min(swingPhase,1)
    if t<.26 then
     local u=math.sin((t/.26)*math.pi*.5)
     pPitch=.68*u pRoll=-.22*u pYaw=-.10*u pFwd=.14*u pUp=.22*u pSide=.06*u
    elseif t<.60 then
     local u=(t-.26)/.34
     local ease=u*u
     pPitch=.68-1.88*ease pRoll=-.22+.36*ease pYaw=-.10+.22*ease
     pFwd=.14-.52*ease pUp=.22-.40*ease pSide=.06-.16*ease
    else
     local u=(t-.60)/.40
     local ease=1-(1-u)*(1-u)
     pPitch=-1.20*(1-ease) pRoll=.14*(1-ease) pYaw=.12*(1-ease)
     pFwd=-.38*(1-ease) pUp=-.18*(1-ease) pSide=-.10*(1-ease)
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
    if swingPhase>=1 then swingActive=false swingPhase=0 end
   end
   toolApi.setSwing(swingPhase,swingActive,swingDidHit)
   local baseCF=cam.CFrame*F(.62+idleX+pSide,-.38+idleY+pUp,-1.08+pFwd)*A(.12+pPitch,-.18+pYaw,.08+pRoll)
   for _,item in staticParts do item.part.CFrame=baseCF*item.cf end
   local pulse=.5+.5*math.sin(drillAnim.s*(swingActive and 18 or 3))
   local tipCol=C(spec.accent or "ffb971"):Lerp(C("fff0c8"),swingActive and (.35+.3*pulse) or pulse*.2)
   for _,gp in glowCells do gp.Color=tipCol end
   return
  end

  local jitterAmp=style=="drill3" and .018 or style=="drill2" and .030 or .024
  local jitter=digging and V((math.random()-.5)*jitterAmp,(math.random()-.5)*jitterAmp,(math.random()-.5)*(jitterAmp*.7)) or V()
  drillAnim.k+=((digging and (style=="drill2" and .07 or .05) or 0)-drillAnim.k)*(1-math.exp(-16*dt))
  local spinRate=style=="drill3" and (digging and 32 or 2.8) or style=="drill2" and (digging and 28 or 2.0) or (digging and 26 or 1.4)
  drillAnim.a+=dt*spinRate

  local baseCF=cam.CFrame*F(.62+idleX+jitter.X,-.44+idleY+jitter.Y,-1.10+drillAnim.k+jitter.Z)*A(.02+(digging and .025 or 0),-.06,.02)
  local spinCF=A(0,0,drillAnim.a)
  local counterCF=A(0,0,-drillAnim.a*1.25)
  for _,item in staticParts do item.part.CFrame=baseCF*item.cf end
  for _,item in spinParts do item.part.CFrame=baseCF*spinCF*item.cf end
  for _,item in counterSpinParts do item.part.CFrame=baseCF*counterCF*item.cf end
  for _,ring in ringSpinParts do
   ring.angle+=dt*ring.speed*(digging and 3.4 or 1.0)
   local rCF=A(ring.tilt*math.sin(drillAnim.s*1.6),ring.tilt*math.cos(drillAnim.s*1.4),ring.angle)
   for _,item in ring.parts do item.part.CFrame=baseCF*rCF*item.cf end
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
    beamPart.Parent=nil sparkPart.Parent=nil
   end
  else
   beamPart.Parent=nil sparkPart.Parent=nil
  end
 end)
end

 -- 6. Quick Controls Overlay ([F1])
do
 local ctrlFrame
 local CONTROLS={
  {"WASD","Move around"},
  {"SHIFT","Sprint (uses stamina)"},
  {"CTRL / C","Crouch (hold Ctrl / toggle C)"},
  {"SPACE","Jump  /  Skip wake cutscene"},
  {"F  (or E)","Use doors, shops, lifts & ore nodes"},
  {"V","Switch First / 3rd Person camera"},
  {"1 / 2 / 3","Hands  •  Pickaxe/Drill  •  Quick Snack"},
  {"LEFT CLICK","Mine ore (when Pickaxe/Drill equipped)"},
  {"I","Open Inventory (Grid & Inspector)"},
  {"M","Open Interactive Sector Star Map"},
  {"K","Open Wrist Link (Location, Clans, Space Credits, Travel)"},
  {"N","Cycle Nav Target (in ship)"},
  {"G / H","Emote Wheel (hold G & release!)  •  Sounds"},
  {"J","Quick Suit & Glove Locker"},
  {"TAB","Show Players Online"},
  {"F1","Show or hide this Controls sheet"},
 }
 closeControls=function()
  if not controlsOpen then return end
  controlsOpen=false
  if ctrlFrame then setGuiModal(ctrlFrame,false) ctrlFrame:Destroy() ctrlFrame=nil end
  syncModalAttr()
  context:UnbindAction("ControlsOverlay")
  prompts.Enabled=not waking
  applyCameraView(true)
 end
 openControls=function()
  if controlsOpen then closeControls() return end
  if invOpen and closeInv then closeInv() end
  if menu then closeMenu() end
  if lbOpen and closeLb then closeLb() end
  if wrist.active() then wrist.close() end
  stopDigging()
  controlsOpen=true
  syncModalAttr()
  local f=Instance.new("Frame",gui)
  f.Name="ControlsOverlay"
  f.Size=UDim2.fromOffset(520,534)
  f.AnchorPoint=Vector2.new(.5,.5)
  f.Position=UDim2.fromScale(.5,.5)
  f.BackgroundColor3=C("060d14") f.BackgroundTransparency=.14 f.BorderSizePixel=0 f.ZIndex=24
  corner(f,5) hairline(f,"84f5ed",.58) accentBar(f,"84f5ed",.08,"top")
  local sc=Instance.new("UIScale",f)
  local cam=workspace.CurrentCamera
  local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
  sc.Scale=math.min(1.08,vp.X/560,vp.Y/576)
  ctrlFrame=f
  local hdr=ui(f,"CONTROLS GUIDE",24,14,420,30)
  hdr.BackgroundTransparency=1 hdr.TextXAlignment=Enum.TextXAlignment.Left
  hdr.TextColor3=C("84f5ed") hdr.Font=Enum.Font.GothamBold hdr.TextSize=16 hdr.ZIndex=25
  local xb=ui(f,"X",462,14,34,30,closeControls)
  xb.Modal=true xb.Font=Enum.Font.GothamBold xb.TextSize=13 xb.ZIndex=25 corner(xb,2) hairline(xb,"84f5ed",.65)
  for i,row in ipairs(CONTROLS) do
   local ry=56+(i-1)*29
   local kBadge=ui(f,row[1],24,ry,138,24)
   kBadge.BackgroundColor3=C("0e202e") kBadge.BackgroundTransparency=.16
   kBadge.Font=Enum.Font.GothamBold kBadge.TextSize=11 kBadge.TextColor3=C("ffb971") kBadge.ZIndex=25
   corner(kBadge,3) hairline(kBadge,"ffb971",.62)
   local desc=ui(f,row[2],174,ry,322,24)
   desc.BackgroundTransparency=1 desc.TextXAlignment=Enum.TextXAlignment.Left
   desc.Font=Enum.Font.GothamMedium desc.TextSize=12 desc.TextColor3=C("eaf2f7") desc.ZIndex=25
  end
  local done=ui(f,"GOT IT!  [F1]",24,492,472,30,closeControls)
  done.Modal=true done.Font=Enum.Font.GothamBold done.TextSize=12 done.ZIndex=25 corner(done,3)
  glassBtn(done,true,"84f5ed","f2f6fa")
  setGuiModal(f,true)
  prompts.Enabled=false freeze("ControlsOverlay")
  pl.CameraMode=Enum.CameraMode.Classic input.MouseBehavior=Enum.MouseBehavior.Default input.MouseIconEnabled=true
 end
 toggleControls=function()
  if controlsOpen then closeControls() else openControls() end
 end
 pl:GetAttributeChangedSignal("_ToggleControls"):Connect(function()
  if openControls then openControls() end
 end)
end

 -- 7. Sprint (LeftShift) & Crouch (LeftControl hold / C toggle) + Minimal Stamina Bar
do
 local stamina=100
 local crouchToggle=false
 local sprintExhausted=false
 local lastStance="Walk"
 local lastSentStance="Walk"
 local lastSentAt=0

 local stamBg=Instance.new("Frame",gui)
 stamBg.Name="StaminaBar"
 stamBg.AnchorPoint=Vector2.new(.5,1)
 stamBg.Position=UDim2.new(.5,0,1,-66)
 stamBg.Size=UDim2.fromOffset(180,6)
 stamBg.BackgroundColor3=C("060d14")
 stamBg.BackgroundTransparency=.24
 stamBg.BorderSizePixel=0
 stamBg.Visible=false
 corner(stamBg,3)
 local stamStroke=hairline(stamBg,"84f5ed",.60)
 local stamFill=Instance.new("Frame",stamBg)
 stamFill.Size=UDim2.fromScale(1,1)
 stamFill.BackgroundColor3=C("84f5ed")
 stamFill.BackgroundTransparency=.08
 stamFill.BorderSizePixel=0
 corner(stamFill,3)

 local function stanceAllowed(char)
  if not char or not char.Parent then return false end
  if waking or scope or invOpen or tablet.active() or noclip then return false end
  if menu or lbOpen or controlsOpen or wrist.active() or evaActive then return false end
  if pl:GetAttribute("CommsOpen") or pl:GetAttribute("Editing") then return false end
  if char:GetAttribute("Piloting") or char:GetAttribute("Flying") then return false end
  if input:GetFocusedTextBox() then return false end
  local hum=char:FindFirstChildOfClass("Humanoid")
  if not hum or hum.Health<=0 or hum.Sit or char:GetAttribute("TransitSeat")~=nil then return false end
  return true,hum
 end

 input.InputBegan:Connect(function(k,used)
  if used or input:GetFocusedTextBox() then return end
  if k.KeyCode==Enum.KeyCode.C then
   local ok=stanceAllowed(pl.Character)
   if ok then crouchToggle=not crouchToggle end
  end
 end)

 pl.CharacterAdded:Connect(function(ch)
  stamina=100
  crouchToggle=false
  sprintExhausted=false
  lastStance="Walk"
  lastSentStance="Walk"
  lastSentAt=0
  ch:SetAttribute("LocalStance","Walk")
  stamBg.Visible=false
 end)

 local function sendStance(stance)
  local now=os.clock()
  if stance~=lastSentStance and (now-lastSentAt)>=.12 then
   lastSentStance=stance
   lastSentAt=now
   signal:FireServer("Stance",stance)
  end
 end

 run:BindToRenderStep("AsterStance",Enum.RenderPriority.Camera.Value+14,function(dt)
  dt=math.clamp(dt,0,.1)
  local char=pl.Character
  local ok,hum=stanceAllowed(char)
  local stance="Walk"
  if not ok then
   stamina=math.min(100,stamina+30*dt)
   if stamina>=15 then sprintExhausted=false end
   if char and char:GetAttribute("LocalStance")~="Walk" then
    char:SetAttribute("LocalStance","Walk")
   end
   lastStance="Walk"
   sendStance("Walk")
   stamBg.Visible=false
   return
  end
  local moving=(hum.MoveDirection.Magnitude>.1)
  if not moving and planetActive then
   moving=input:IsKeyDown(Enum.KeyCode.W) or input:IsKeyDown(Enum.KeyCode.S) or input:IsKeyDown(Enum.KeyCode.A) or input:IsKeyDown(Enum.KeyCode.D)
  end
  local shiftDown=input:IsKeyDown(Enum.KeyCode.LeftShift)
  local ctrlDown=input:IsKeyDown(Enum.KeyCode.LeftControl)
  if not shiftDown and stamina>=15 then sprintExhausted=false end
  if shiftDown and moving and not sprintExhausted and stamina>0 then
   stance="Sprint"
   crouchToggle=false
   stamina=math.max(0,stamina-22*dt)
   if stamina<=0 then
    sprintExhausted=true
    stance="Walk"
   end
  else
   stamina=math.min(100,stamina+30*dt)
   if stamina>=15 and not shiftDown then sprintExhausted=false end
   if ctrlDown or crouchToggle then
    stance="Crouch"
   else
    stance="Walk"
   end
  end
  if stance~=lastStance then
   lastStance=stance
   char:SetAttribute("LocalStance",stance)
  end
  sendStance(stance)
  if stamina<99.5 then
   stamBg.Visible=true
   stamFill.Size=UDim2.fromScale(math.clamp(stamina/100,0,1),1)
   local col=sprintExhausted and "ff6758" or (stamina<30 and "ffb971" or "84f5ed")
   stamFill.BackgroundColor3=C(col)
   stamStroke.Color=C(col)
  else
   stamBg.Visible=false
  end
 end)
end
run:BindToRenderStep("Observatory",Enum.RenderPriority.Camera.Value+10,function()
 if scope then
  if not scope.Parent then leaveScope() return end
  local cam=workspace.CurrentCamera
  if not cam then return end
  cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=26
  local tracked=scope:FindFirstChild("Chassis") or scope
  local pos=tracked:GetPivot().Position
  local view=pos+V(47,22,61)
  cam.CFrame=F(view,pos) cam.Focus=F(pos)
 end
end)
local skipPill=Instance.new("TextLabel",gui)
skipPill.Name="SkipWakePill"
skipPill.AnchorPoint=Vector2.new(.5,1)
skipPill.Position=UDim2.new(.5,0,1,-28)
skipPill.Size=UDim2.fromOffset(180,32)
skipPill.BackgroundColor3=C("060d14") skipPill.BackgroundTransparency=.22
skipPill.BorderSizePixel=0 skipPill.ZIndex=25
skipPill.Font=Enum.Font.GothamBold skipPill.TextSize=12
skipPill.TextColor3=C("84f5ed") skipPill.Text="[SPACE]  SKIP INTRO"
skipPill.Visible=false
corner(skipPill,16) hairline(skipPill,"84f5ed",.55)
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
 if closeControls then closeControls() end
 if closeMap then closeMap() end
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
  complete=true waking=false skipPill.Visible=false pl:SetAttribute("SkipWake",nil)
  for _,p in halves do p.Size=UDim2.fromScale(1,0) end
  context:UnbindAction("AsterWakeInput")
  local cam=workspace.CurrentCamera
  if cam then cam.CameraType=Enum.CameraType.Custom end
  prompts.Enabled=true life.ready(true)
  applyCameraView(true)
  clearLeakedModals()
  say("Room "..tostring(pl:GetAttribute("Suite") or "").."  •  Look at the door & press F. Press F1 for controls!")
 end
 local hum=char:WaitForChild("Humanoid",8)
 if not hum or not valid() then return end
 local cam=workspace.CurrentCamera
 if cam then cam.CameraSubject=hum end
 body(char,function()return valid() and not waking and not scope and not tablet.active() and not vState.third and (not char:GetAttribute("Flying") or not pl:GetAttribute("ExternalPilot")) end,life.drinking,wrist.active)
 local start=os.clock()
 while valid() and not char:GetAttribute("CheckedIn") and os.clock()-start<5 do task.wait() end
 if not valid() or complete then return end
 if vState.didFirstWake then
  -- Fast 0.4s black-curtain fade on respawn (no long repeat cutscene!)
  for _,p in halves do
   tweenService:Create(p,TweenInfo.new(.4,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.fromScale(1,0)}):Play()
  end
  task.delay(.42,finish)
  return
 end
 vState.didFirstWake=true
 skipPill.Visible=true
 task.delay(14,finish)
 local ok,err=pcall(awake,halves,life.sound,finish,char,valid)
 if not ok then warn(err) finish() end
end
pl.CharacterAdded:Connect(spawnGuest)
if pl.Character then task.spawn(spawnGuest,pl.Character) end
life.init(say) life.active(true)
task.spawn(function()require(script.Parent:WaitForChild("CityView"))end)
task.spawn(function()require(script.Parent:WaitForChild("TransitView"))end)

-- 5. Interactive Sector Star Map ([M]) & Riven Rift Broker Modal
do
 local mapGui=nil
 local mapRenderConn=nil
 local mapAttrConns={}
 local infFrame=nil
 local infAttrConns={}
 local viewMode="TOP"
 local zoom=1
 local panX,panY=0,0
 local selectedId="ASTER BAY"
 local BM_COST=tonumber(catalog.BLACK_MARKET_MAP_COST) or 40000

 local function fmtComma(n)
  n=math.floor((tonumber(n) or 0)+0.5)
  local s=tostring(n)
  return string.reverse((string.gsub(string.reverse(s),"(%d%d%d)","%1,")):gsub(",$",""))
 end

 local function getTargets()
  local list={
   {id="ASTER BAY",name="ASTER STATION",pos=V(0,1600,0),rad=500,col="84f5ed",tier="HUB",coffee="Station / Exchange / Shipyard",o2="BREATHABLE DOME",desc="Main city, Aster Hotel, Line T1/T2 & Dry Docks."},
   {id="AETHERIA",name="AETHERIA",pos=V(2200,2650,-3200),rad=400,col="ffe47a",tier="ORBIT",coffee="Foundry / Armory / Bay 17",o2="PRESSURIZED",desc="Orbital Yard reachable by ship or Skybus Line S1."},
  }
  for _,p in ipairs(catalog.planets or {}) do
   local pc=p.center
   local vp=typeof(pc)=="Vector3" and pc or V(pc[1] or 0,pc[2] or 0,pc[3] or 0)
   table.insert(list,{
    id=p.name,
    name=p.name,
    pos=vp,
    rad=p.radius or 500,
    col=p.accent or "84f5ed",
    tier="TIER "..tostring(p.minToolTier or 1),
    coffee=p.coffeeLabel or (tostring(p.coffee or "Coffee").." Beans"),
    o2=p.hasOxygen and "BREATHABLE O2" or "NO O2 — SUIT REQUIRED",
    desc=p.atmoLabel or "",
   })
  end
  if pl:GetAttribute("BlackMarketMap")==true then
   local bm=catalog.blackMarket or {}
   local bc=bm.center
   local bp=typeof(bc)=="Vector3" and bc or (type(bc)=="table" and V(bc[1],bc[2],bc[3]) or V(-18500,28500,-135000))
   table.insert(list,{
    id=bm.name or "OBSIDIAN RIFT",
    name=bm.name or "OBSIDIAN RIFT",
    pos=bp,
    rad=bm.padRadius or 260,
    col=bm.accent or "ff3b6b",
    tier="TIER V",
    coffee="Black Market (+65% SC)",
    o2="PRESSURIZED FORTRESS",
    desc="Smuggler meteor fortress with exclusive Tier V gear.",
    bm=true,
   })
  end
  return list
 end

 local function getPlayerPosAndHeading()
  local ch=pl.Character
  local root=ch and ch.PrimaryPart
  local pos=root and root.Position or V(0,1600,0)
  local look=root and root.CFrame.LookVector or V(0,0,-1)
  if ch and ch:GetAttribute("Piloting") then
   local fleet=workspace:FindFirstChild("Ships")
   local ship=fleet and fleet:FindFirstChild("Ship "..tostring(pl.UserId))
   if ship then
    local ok,pv=pcall(function() return ship:GetPivot() end)
    if ok and pv then pos=pv.Position look=pv.LookVector end
   end
  end
  return pos,look
 end

 local function disconnectMap()
  if mapRenderConn then mapRenderConn:Disconnect() mapRenderConn=nil end
  for _,c in ipairs(mapAttrConns) do pcall(function() c:Disconnect() end) end
  mapAttrConns={}
 end

 local function disconnectInf()
  for _,c in ipairs(infAttrConns) do pcall(function() c:Disconnect() end) end
  infAttrConns={}
 end

 closeInformant=function()
  disconnectInf()
  pl:SetAttribute("InformantOpen",nil)
  if infFrame then
   setGuiModal(infFrame,false)
   infFrame:Destroy()
   infFrame=nil
  end
  syncModalAttr()
  if not waking and not scope and not tablet.active() and not wrist.active() and not mapOpen and not invOpen and not controlsOpen and not lbOpen and not menu then
   prompts.Enabled=true
   applyCameraView(true)
  end
 end

 closeMap=function()
  if not mapOpen then return end
  mapOpen=false
  disconnectMap()
  if mapGui then
   setGuiModal(mapGui,false)
   mapGui:Destroy()
   mapGui=nil
  end
  syncModalAttr()
  if not waking and not scope and not tablet.active() and not wrist.active() then
   prompts.Enabled=true
   local ch=pl.Character
   if ch and ch:GetAttribute("Piloting") then
    -- Keep Pilot camera untouched
   else
    applyCameraView(true)
   end
  end
 end

 local function openMap()
  if mapOpen or waking or tablet.active() or pl:GetAttribute("Editing") then return end
  if invOpen and closeInv then closeInv() end
  if lbOpen and closeLb then closeLb() end
  if controlsOpen and closeControls then closeControls() end
  if menu then closeMenu() end
  if infFrame then closeInformant() end
  if wrist.active() then wrist.close() end
  if stopDigging then stopDigging() end

  mapOpen=true
  syncModalAttr()
  prompts.Enabled=false
  pl.CameraMode=Enum.CameraMode.Classic
  input.MouseBehavior=Enum.MouseBehavior.Default
  input.MouseIconEnabled=true

  local CW,CH=530,470
  local frame=Instance.new("Frame",gui)
  frame.Name="AsterStarMap"
  frame.AnchorPoint=Vector2.new(.5,.5)
  frame.Position=UDim2.fromScale(.5,.5)
  frame.Size=UDim2.fromOffset(820,548)
  frame.BackgroundColor3=C("060e16")
  frame.BackgroundTransparency=.06
  frame.BorderSizePixel=0
  frame.ZIndex=18
  corner(frame,8)
  hairline(frame,"84f5ed",.34)
  accentBar(frame,"84f5ed",.10,"top")
  mapGui=frame

  -- Header
  local hdr=ui(frame,"ASTER SECTOR STAR MAP",18,12,260,26)
  hdr.BackgroundTransparency=1 hdr.Font=Enum.Font.GothamBold hdr.TextSize=15
  hdr.TextColor3=C("f4f8fc") hdr.TextXAlignment=Enum.TextXAlignment.Left hdr.ZIndex=19
  local posLbl=ui(frame,"POS: 0, 1600, 0",270,12,210,26)
  posLbl.BackgroundTransparency=1 posLbl.Font=Enum.Font.GothamBold posLbl.TextSize=10
  posLbl.TextColor3=C("84f5ed") posLbl.TextXAlignment=Enum.TextXAlignment.Left posLbl.ZIndex=19

  local rebuildMap
  local viewBtn=ui(frame,"VIEW: TOP (X/Z)",486,12,118,26,function()
   viewMode=viewMode=="TOP" and "SIDE" or "TOP"
   if rebuildMap then rebuildMap() end
  end)
  viewBtn.Font=Enum.Font.GothamBold viewBtn.TextSize=10 viewBtn.ZIndex=19 corner(viewBtn,4)
  glassBtn(viewBtn,false,"84f5ed","dceff4")

  local zmOut=ui(frame,"−",610,12,30,26,function()
   zoom=math.max(0.22,zoom*0.68) if rebuildMap then rebuildMap() end
  end)
  zmOut.Font=Enum.Font.GothamBold zmOut.TextSize=14 zmOut.ZIndex=19 corner(zmOut,4)
  glassBtn(zmOut,false,"84f5ed","dceff4")
  local zmIn=ui(frame,"+",644,12,30,26,function()
   zoom=math.min(6,zoom*1.45) if rebuildMap then rebuildMap() end
  end)
  zmIn.Font=Enum.Font.GothamBold zmIn.TextSize=14 zmIn.ZIndex=19 corner(zmIn,4)
  glassBtn(zmIn,false,"84f5ed","dceff4")
  local zmRst=ui(frame,"RST",678,12,44,26,function()
   zoom=1 panX=0 panY=0 if rebuildMap then rebuildMap() end
  end)
  zmRst.Font=Enum.Font.GothamBold zmRst.TextSize=10 zmRst.ZIndex=19 corner(zmRst,4)
  glassBtn(zmRst,false,"ffb971","ffe0b2")
  local clsBtn=ui(frame,"✕ M",730,12,72,26,closeMap)
  clsBtn.Font=Enum.Font.GothamBold clsBtn.TextSize=11 clsBtn.ZIndex=19 corner(clsBtn,4)
  glassBtn(clsBtn,false,"ff6758","ffd4ce")

  -- Radar Canvas
  local canvas=Instance.new("Frame",frame)
  canvas.Position=UDim2.fromOffset(16,48)
  canvas.Size=UDim2.fromOffset(CW,CH)
  canvas.BackgroundColor3=C("03080f")
  canvas.BackgroundTransparency=.04
  canvas.BorderSizePixel=0
  canvas.ClipsDescendants=true
  canvas.ZIndex=19
  corner(canvas,6)
  hairline(canvas,"84f5ed",.56)

  -- Compass axes & range rings
  for _,pct in ipairs({0.25,0.5,0.75}) do
   local d=math.floor(CW*pct)
   local ring=Instance.new("Frame",canvas)
   ring.AnchorPoint=Vector2.new(.5,.5)
   ring.Position=UDim2.fromScale(.5,.5)
   ring.Size=UDim2.fromOffset(d,d)
   ring.BackgroundTransparency=1 ring.BorderSizePixel=0 ring.ZIndex=19
   corner(ring,d) hairline(ring,"2c4e5e",.55)
  end
  local axH=Instance.new("Frame",canvas)
  axH.Position=UDim2.fromScale(0,.5) axH.Size=UDim2.new(1,0,0,1)
  axH.BackgroundColor3=C("2c4e5e") axH.BackgroundTransparency=.62 axH.BorderSizePixel=0 axH.ZIndex=19
  local axV=Instance.new("Frame",canvas)
  axV.Position=UDim2.fromScale(.5,0) axV.Size=UDim2.new(0,1,1,0)
  axV.BackgroundColor3=C("2c4e5e") axV.BackgroundTransparency=.62 axV.BorderSizePixel=0 axV.ZIndex=19

  local bmBanner=ui(canvas,"",10,CH-34,CW-20,24)
  bmBanner.BackgroundColor3=C("1a0a12") bmBanner.BackgroundTransparency=.18
  bmBanner.Font=Enum.Font.GothamBold bmBanner.TextSize=10 bmBanner.ZIndex=22
  corner(bmBanner,4) hairline(bmBanner,"ff3b6b",.48)

  local plotLayer=Instance.new("Frame",canvas)
  plotLayer.Size=UDim2.fromScale(1,1) plotLayer.BackgroundTransparency=1 plotLayer.ZIndex=20

  local wayLine=Instance.new("Frame",canvas)
  wayLine.AnchorPoint=Vector2.new(.5,.5)
  wayLine.BackgroundColor3=C("ffe47a") wayLine.BackgroundTransparency=.42
  wayLine.BorderSizePixel=0 wayLine.Visible=false wayLine.ZIndex=20

  local youDot=Instance.new("Frame",canvas)
  youDot.AnchorPoint=Vector2.new(.5,.5)
  youDot.Size=UDim2.fromOffset(14,14)
  youDot.BackgroundColor3=C("ffffff")
  youDot.BorderSizePixel=0 youDot.ZIndex=23
  corner(youDot,7) hairline(youDot,"84f5ed",.08)
  local youDir=Instance.new("Frame",youDot)
  youDir.AnchorPoint=Vector2.new(.5,1)
  youDir.Position=UDim2.fromScale(.5,.5)
  youDir.Size=UDim2.fromOffset(3,14)
  youDir.BackgroundColor3=C("84f5ed") youDir.BorderSizePixel=0 youDir.ZIndex=23
  local youTag=Instance.new("TextLabel",youDot)
  youTag.BackgroundTransparency=1 youTag.Position=UDim2.fromOffset(-18,14)
  youTag.Size=UDim2.fromOffset(50,14) youTag.Font=Enum.Font.GothamBold
  youTag.TextSize=9 youTag.TextColor3=C("ffffff") youTag.Text="YOU" youTag.ZIndex=24

  -- Right Sidebar
  local side=Instance.new("Frame",frame)
  side.Position=UDim2.fromOffset(558,48)
  side.Size=UDim2.fromOffset(246,CH)
  side.BackgroundColor3=C("08131e") side.BackgroundTransparency=.22
  side.BorderSizePixel=0 side.ZIndex=19
  corner(side,6) hairline(side,"84f5ed",.60)

  local listScroll=Instance.new("ScrollingFrame",side)
  listScroll.Position=UDim2.fromOffset(8,8)
  listScroll.Size=UDim2.fromOffset(230,242)
  listScroll.BackgroundTransparency=1 listScroll.BorderSizePixel=0
  listScroll.ScrollBarThickness=4 listScroll.ScrollBarImageColor3=C("84f5ed")
  listScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
  listScroll.CanvasSize=UDim2.new(0,0,0,0) listScroll.ZIndex=20
  local listL=Instance.new("UIListLayout",listScroll)
  listL.Padding=UDim.new(0,5) listL.SortOrder=Enum.SortOrder.LayoutOrder

  local inspBox=Instance.new("Frame",side)
  inspBox.Position=UDim2.fromOffset(8,258)
  inspBox.Size=UDim2.fromOffset(230,204)
  inspBox.BackgroundColor3=C("050c14") inspBox.BackgroundTransparency=.15
  inspBox.BorderSizePixel=0 inspBox.ZIndex=20
  corner(inspBox,6)
  local inspSt=hairline(inspBox,"84f5ed",.42)

  local inspTitle=ui(inspBox,"SELECT TARGET",10,8,210,22)
  inspTitle.BackgroundTransparency=1 inspTitle.Font=Enum.Font.GothamBold inspTitle.TextSize=14
  inspTitle.TextColor3=C("f4f8fc") inspTitle.TextXAlignment=Enum.TextXAlignment.Left inspTitle.ZIndex=21
  local inspTier=ui(inspBox,"",10,30,210,16)
  inspTier.BackgroundTransparency=1 inspTier.Font=Enum.Font.GothamBold inspTier.TextSize=10
  inspTier.TextColor3=C("84f5ed") inspTier.TextXAlignment=Enum.TextXAlignment.Left inspTier.ZIndex=21
  local inspBody=ui(inspBox,"",10,50,210,96)
  inspBody.BackgroundTransparency=1 inspBody.Font=Enum.Font.GothamMedium inspBody.TextSize=10
  inspBody.TextColor3=C("bfd2df") inspBody.TextXAlignment=Enum.TextXAlignment.Left
  inspBody.TextYAlignment=Enum.TextYAlignment.Top inspBody.TextWrapped=true inspBody.ZIndex=21

  local wpBtn=ui(inspBox,"SET NAV WAYPOINT",10,156,210,36,function()
   pl:SetAttribute("NavTarget",selectedId)
   say("Nav Waypoint set → "..tostring(selectedId))
   if rebuildMap then rebuildMap() end
  end)
  wpBtn.Font=Enum.Font.GothamBold wpBtn.TextSize=11 wpBtn.ZIndex=21 corner(wpBtn,5)
  glassBtn(wpBtn,false,"ffe47a","fff6cf")

  local function project(pos)
   local hasBM=pl:GetAttribute("BlackMarketMap")==true
   local baseSpan=hasBM and 150000 or 38000
   local span=baseSpan/zoom
   local u=(pos.X-panX)/span
   local v=(viewMode=="TOP" and (pos.Z-panY) or (-(pos.Y-panY)))/span
   local px=CW*0.5+u*(CW*0.44)
   local py=CH*0.5+v*(CH*0.44)
   return px,py
  end

  local dragging=false
  local dragStart,panStart=nil,nil
  canvas.InputBegan:Connect(function(inp)
   if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.MouseButton2 then
    dragging=true dragStart=inp.Position panStart=Vector2.new(panX,panY)
   end
  end)
  canvas.InputEnded:Connect(function(inp)
   if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.MouseButton2 then
    dragging=false
   end
  end)
  canvas.InputChanged:Connect(function(inp)
   if inp.UserInputType==Enum.UserInputType.MouseWheel then
    zoom=math.clamp(zoom*(inp.Position.Z>0 and 1.25 or 0.8),0.22,6)
    if rebuildMap then rebuildMap() end
   elseif dragging and dragStart and inp.UserInputType==Enum.UserInputType.MouseMovement then
    local hasBM=pl:GetAttribute("BlackMarketMap")==true
    local span=(hasBM and 150000 or 38000)/zoom
    local dx=inp.Position.X-dragStart.X
    local dy=inp.Position.Y-dragStart.Y
    panX=panStart.X-dx/(CW*0.44)*span
    panY=panStart.Y-(viewMode=="TOP" and dy or -dy)/(CH*0.44)*span
    if rebuildMap then rebuildMap() end
   end
  end)

  rebuildMap=function()
   if not mapGui then return end
   local hasBM=pl:GetAttribute("BlackMarketMap")==true
   viewBtn.Text=viewMode=="TOP" and "VIEW: TOP (X/Z)" or "VIEW: SIDE (X/Y)"
   if hasBM then
    bmBanner.Text="● OBSIDIAN RIFT DECRYPTED  •  Scroll to Zoom • Drag to Pan"
    bmBanner.TextColor3=C("ff6b93")
   else
    bmBanner.Text="🔒 UNCHARTED SIGNAL — Pay Riven in Aster Hotel Courtyard (40,000 SC)"
    bmBanner.TextColor3=C("ffb971")
   end

   for _,c in ipairs(plotLayer:GetChildren()) do c:Destroy() end
   for _,c in ipairs(listScroll:GetChildren()) do
    if not c:IsA("UIListLayout") then c:Destroy() end
   end

   local targets=getTargets()
   local curPos=getPlayerPosAndHeading()
   local navPick=pl:GetAttribute("NavTarget")
   local selObj=targets[1]
   for i,t in ipairs(targets) do
    if t.id==selectedId then selObj=t end
    local px,py=project(t.pos)
    local isSel=(t.id==selectedId)
    local isWp=(navPick==t.id or (navPick=="ASTER BAY" and t.id=="ASTER BAY"))
    local sz=t.bm and 18 or (t.rad>1000 and 20 or (t.rad>600 and 16 or 12))
    if isSel then sz+=6 end
    local dot=Instance.new("TextButton",plotLayer)
    dot.AnchorPoint=Vector2.new(.5,.5)
    dot.Position=UDim2.fromOffset(px,py)
    dot.Size=UDim2.fromOffset(sz,sz)
    dot.BackgroundColor3=C(t.col) dot.BackgroundTransparency=isSel and .05 or .22
    dot.Text="" dot.BorderSizePixel=0 dot.ZIndex=isSel and 22 or 21 dot.Modal=true
    corner(dot,sz)
    if isSel or isWp then
     hairline(dot,isWp and "ffe47a" or "ffffff",.05)
    end
    dot.Activated:Connect(function()
     selectedId=t.id rebuildMap()
    end)
    local lbl=Instance.new("TextLabel",plotLayer)
    lbl.BackgroundTransparency=1
    lbl.Position=UDim2.fromOffset(px+sz*0.5+4,py-9)
    lbl.Size=UDim2.fromOffset(130,18)
    lbl.Font=Enum.Font.GothamBold lbl.TextSize=9
    lbl.TextColor3=C(t.col) lbl.TextXAlignment=Enum.TextXAlignment.Left
    lbl.Text=string.format("%s  (Y:%d)",t.name,math.floor(t.pos.Y))
    lbl.ZIndex=21

    local row=Instance.new("TextButton",listScroll)
    row.LayoutOrder=i row.Size=UDim2.new(1,-6,0,32)
    row.BackgroundColor3=C(isSel and "142c3b" or "0c1a26")
    row.BackgroundTransparency=isSel and .08 or .32
    row.BorderSizePixel=0 row.Text="" row.ZIndex=20 row.Modal=true
    corner(row,4)
    hairline(row,isSel and t.col or "2c4e5e",isSel and .15 or .65)
    local distSU=(curPos-t.pos).Magnitude
    local rNm=ui(row,(isWp and "★ " or "")..t.name,8,2,140,16)
    rNm.BackgroundTransparency=1 rNm.Font=Enum.Font.GothamBold rNm.TextSize=10
    rNm.TextColor3=C(t.col) rNm.TextXAlignment=Enum.TextXAlignment.Left rNm.ZIndex=21
    local rSub=ui(row,t.tier,8,16,120,13)
    rSub.BackgroundTransparency=1 rSub.Font=Enum.Font.GothamMedium rSub.TextSize=8
    rSub.TextColor3=C("8fa8b8") rSub.TextXAlignment=Enum.TextXAlignment.Left rSub.ZIndex=21
    local rD=ui(row,distSU>=1000 and string.format("%.1fk",distSU/1000) or string.format("%d",distSU),146,8,72,16)
    rD.BackgroundTransparency=1 rD.Font=Enum.Font.GothamBold rD.TextSize=10
    rD.TextColor3=C("dce8f0") rD.TextXAlignment=Enum.TextXAlignment.Right rD.ZIndex=21
    row.Activated:Connect(function()
     selectedId=t.id rebuildMap()
    end)
   end

   if selObj then
    local dSU=(curPos-selObj.pos).Magnitude
    inspSt.Color=C(selObj.col)
    inspTitle.Text=selObj.name
    inspTitle.TextColor3=C(selObj.col)
    inspTier.Text=selObj.tier.."  •  "..selObj.o2
    inspBody.Text=string.format("Distance: %s SU\nCoords: (%d, %d, %d)\n%s\n%s",
     fmtComma(dSU),math.floor(selObj.pos.X),math.floor(selObj.pos.Y),math.floor(selObj.pos.Z),
     selObj.coffee,selObj.desc)
    wpBtn.Text=(pl:GetAttribute("NavTarget")==selObj.id) and "★ WAYPOINT ACTIVE" or "SET NAV WAYPOINT"
   end
  end

  local function updateYou()
   if not mapGui then return end
   local pos,look=getPlayerPosAndHeading()
   posLbl.Text=string.format("POS: %d, %d, %d",math.floor(pos.X),math.floor(pos.Y),math.floor(pos.Z))
   local px,py=project(pos)
   youDot.Position=UDim2.fromOffset(px,py)
   local lx=look.X
   local ly=viewMode=="TOP" and look.Z or -look.Y
   if lx*lx+ly*ly>0.001 then
    youDot.Rotation=math.deg(math.atan2(lx,-ly))
   end
   local navPick=pl:GetAttribute("NavTarget")
   if navPick then
    local wpPos=nil
    for _,t in ipairs(getTargets()) do
     if t.id==navPick then wpPos=t.pos break end
    end
    if wpPos then
     local tx,ty=project(wpPos)
     local dx,dy=tx-px,ty-py
     local len=math.sqrt(dx*dx+dy*dy)
     wayLine.Visible=len>6
     wayLine.Position=UDim2.fromOffset((px+tx)*0.5,(py+ty)*0.5)
     wayLine.Size=UDim2.fromOffset(len,2)
     wayLine.Rotation=math.deg(math.atan2(dy,dx))
    else
     wayLine.Visible=false
    end
   else
    wayLine.Visible=false
   end
  end

  rebuildMap()
  updateYou()
  setGuiModal(frame,true)
  mapRenderConn=run.RenderStepped:Connect(updateYou)
  table.insert(mapAttrConns,pl:GetAttributeChangedSignal("BlackMarketMap"):Connect(rebuildMap))
  table.insert(mapAttrConns,pl:GetAttributeChangedSignal("NavTarget"):Connect(rebuildMap))
 end

 toggleMap=function()
  if mapOpen then closeMap() else openMap() end
 end

 openInformant=function()
  if infFrame then closeInformant() return end
  if invOpen and closeInv then closeInv() end
  if mapOpen and closeMap then closeMap() end
  if controlsOpen and closeControls then closeControls() end
  if lbOpen and closeLb then closeLb() end
  if menu then closeMenu() end
  if wrist.active() then wrist.close() end
  if stopDigging then stopDigging() end

  pl:SetAttribute("InformantOpen",true)
  syncModalAttr()
  prompts.Enabled=false
  pl.CameraMode=Enum.CameraMode.Classic
  input.MouseBehavior=Enum.MouseBehavior.Default
  input.MouseIconEnabled=true

  local f=Instance.new("Frame",gui)
  f.Name="AsterInformantModal"
  f.AnchorPoint=Vector2.new(.5,.5)
  f.Position=UDim2.fromScale(.5,.5)
  f.Size=UDim2.fromOffset(460,308)
  f.BackgroundColor3=C("0a060f")
  f.BackgroundTransparency=.06
  f.BorderSizePixel=0 f.ZIndex=22
  corner(f,8) hairline(f,"ff3b6b",.28) accentBar(f,"ff3b6b",.08,"top")
  infFrame=f

  local t1=ui(f,"RIVEN  •  RIFT BROKER",20,16,380,26)
  t1.BackgroundTransparency=1 t1.Font=Enum.Font.GothamBold t1.TextSize=16
  t1.TextColor3=C("ff6b93") t1.TextXAlignment=Enum.TextXAlignment.Left t1.ZIndex=23
  local cls=ui(f,"✕",412,14,32,28,closeInformant)
  cls.Font=Enum.Font.GothamBold cls.TextSize=14 cls.ZIndex=23 corner(cls,4)
  glassBtn(cls,false,"ff6758","ffd4ce")

  local quote=ui(f,"\"Want the real buyers? Obsidian Rift sits beyond the outer sectors — encrypted off every public chart. Pay once and I'll upload the coordinates straight to your [M] Star Map.\"",20,52,420,66)
  quote.BackgroundColor3=C("170b1d") quote.BackgroundTransparency=.22
  quote.Font=Enum.Font.GothamMedium quote.TextSize=11 quote.TextColor3=C("e8dce6")
  quote.TextWrapped=true quote.ZIndex=23 corner(quote,6) hairline(quote,"c84bff",.52)

  local balLbl=ui(f,"",20,130,420,24)
  balLbl.BackgroundTransparency=1 balLbl.Font=Enum.Font.GothamBold balLbl.TextSize=12
  balLbl.TextColor3=C("ffe47a") balLbl.ZIndex=23

  local statusLbl=ui(f,"",20,158,420,42)
  statusLbl.BackgroundTransparency=1 statusLbl.Font=Enum.Font.GothamBold statusLbl.TextSize=11
  statusLbl.TextColor3=C("84f5ed") statusLbl.TextWrapped=true statusLbl.ZIndex=23

  local actBtn=ui(f,"",20,214,420,44,function()
   if pl:GetAttribute("BlackMarketMap")==true then
    closeInformant()
    openMap()
   else
    account:FireServer("BuyBlackMarketMap")
   end
  end)
  actBtn.Font=Enum.Font.GothamBold actBtn.TextSize=13 actBtn.ZIndex=23 corner(actBtn,6)

  local foot=ui(f,"Bank balance is used automatically if wallet is short.",20,268,420,22)
  foot.BackgroundTransparency=1 foot.Font=Enum.Font.GothamMedium foot.TextSize=10
  foot.TextColor3=C("8fa8b8") foot.ZIndex=23

  local function refreshInf()
   if not infFrame then return end
   local cash=math.floor(tonumber(pl:GetAttribute("Credits")) or 0)
   local bank=math.floor(tonumber(pl:GetAttribute("Bank")) or 0)
   local unlocked=pl:GetAttribute("BlackMarketMap")==true
   balLbl.Text=string.format("Wallet: %s SC   •   Bank: %s SC   •   Price: %s SC",fmtComma(cash),fmtComma(bank),fmtComma(BM_COST))
   if unlocked then
    statusLbl.Text="● OBSIDIAN RIFT DECRYPTED!\nThe Black Market is permanently unlocked on your [M] Star Map and [N] Ship Nav."
    statusLbl.TextColor3=C("66e896")
    actBtn.Text="OPEN STAR MAP  [M]"
    glassBtn(actBtn,false,"66e896","c4ffd9")
   elseif cash+bank>=BM_COST then
    statusLbl.Text="Ready to decrypt Tier V Smuggler Fortress coordinates (+65% coffee sell bonus)."
    statusLbl.TextColor3=C("84f5ed")
    actBtn.Text="BUY BLACK MARKET COORDINATES  ("..fmtComma(BM_COST).." SC)"
    glassBtn(actBtn,false,"ff3b6b","ffd0dc")
   else
    statusLbl.Text=string.format("Need %s more Space Credits to unlock Black Market coordinates.",fmtComma(BM_COST-(cash+bank)))
    statusLbl.TextColor3=C("ffb971")
    actBtn.Text="NOT ENOUGH SPACE CREDITS ("..fmtComma(BM_COST).." SC)"
    glassBtn(actBtn,false,"7a8a98","cfd8e0")
   end
  end
  refreshInf()
  setGuiModal(f,true)
  table.insert(infAttrConns,pl:GetAttributeChangedSignal("Credits"):Connect(refreshInf))
  table.insert(infAttrConns,pl:GetAttributeChangedSignal("Bank"):Connect(refreshInf))
  table.insert(infAttrConns,pl:GetAttributeChangedSignal("BlackMarketMap"):Connect(refreshInf))
 end
end
