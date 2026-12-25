-- Camera view of the same EVA rig built on the server by CrewSignals.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local run=game:GetService("RunService")
local uis=game:GetService("UserInputService")
local player=game.Players.LocalPlayer
local tailor=require(script.Parent:WaitForChild("Awakening")).suit
local rig=Instance.new("Model") rig.Name="Flight suit"
local suit=tailor(rig)
local hands={}
local gestures
task.spawn(function() gestures=require(script.Parent:WaitForChild("Signals")) end)
for _,s in {-1,1} do
 local model=Instance.new("Model",rig)
 model.Name=s<0 and "Port sleeve" or "Starboard sleeve"
 hands[s]={model=model,kit=tailor(model)}
end
local function recolor()
 suit.style()
 for _,arm in hands do arm.kit.style() end
end
for _,name in {"Faction","GloveColor","Suit"} do player:GetAttributeChangedSignal(name):Connect(recolor) end
local function make(size,c)
 local p=Instance.new("Part")
 p.Size=size p.Anchored=true p.Color=C(c) p.CanCollide=false p.CanTouch=false p.CanQuery=false
 p.Material=Enum.Material.SmoothPlastic p.CastShadow=false p.Parent=rig
 return p
end
local watch=make(V(1.02,.58,.085),"152a37")
local bezel=make(V(1.073,.632,.075),"a98051")
local display=require(script.Parent:WaitForChild("Wrist")).mount(watch)
local link
local horizontal=V(1,0,1)
return function(char,show,drinking,checkWatch)
 if link then link:Disconnect() end
 local skin={}
 local function remember(p)
  if p:IsA("BasePart") or p:IsA("Decal") then
   p.LocalTransparencyModifier=1
   skin[p]=true
  end
 end
 for _,p in char:GetDescendants() do remember(p) end
 link=char.DescendantAdded:Connect(remember)
 local humanoid=char:WaitForChild("Humanoid",8)
 local root=char:WaitForChild("HumanoidRootPart",8)
 if not humanoid or not root or player.Character~=char then
  if link then link:Disconnect() link=nil end
  return
 end
 local targetOffset,zeroOffset=V(0,.1,-.28),V(0,0,0)
 humanoid.CameraOffset=targetOffset
 local height,lastForward,stride
 local phase,speed,amount,tuck,sitBlend=0,0,0,0,0
 local crouchBlend,rollAngle,bobPhase,bobBlend=0,0,0,0
 local wasAirborne,landDip,landVel=false,0,0
 local swayX,swayY=0,0
 run:UnbindFromRenderStep("SuitMotion")
 run:BindToRenderStep("SuitMotion",Enum.RenderPriority.Camera.Value+16,function(dt)
  dt=math.clamp(dt,0,.1)
  -- Run after Roblox's transparency controller, including on jump and during cutscenes.
  local external=player:GetAttribute("ExternalPilot")
  local thirdPerson=player:GetAttribute("ThirdPerson")==true
  local tabletOpen=player:GetAttribute("TabletOpen")==true
  local isWaking=char:GetAttribute("Waking")==true
  local watching=checkWatch()==true
  local cam=workspace.CurrentCamera
  local visible=show()
  local rawUp=char:GetAttribute("PlanetUp")
  local planetMode=typeof(rawUp)=="Vector3" and rawUp.Magnitude>1e-3
  local up=planetMode and rawUp.Unit or V(0,1,0)
  local scriptable=cam and cam.CameraType==Enum.CameraType.Scriptable
  local head=char:FindFirstChild("Head")
  local focusPt=(head or root).Position
  local camDist=cam and (cam.CFrame.Position-focusPt).Magnitude or 0
  local showWorldEVA=(not tabletOpen) and (not isWaking) and (not watching) and ((external==true) or (thirdPerson and camDist>1.8) or (scriptable and not planetMode))
  for p in skin do
   if not p.Parent then skin[p]=nil
   else
    local alpha=(showWorldEVA and p.Parent.Name=="EVA") and 0 or 1
    if isWaking or tabletOpen then alpha=1 end
    if p.LocalTransparencyModifier~=alpha then p.LocalTransparencyModifier=alpha end
   end
  end
  if tabletOpen or isWaking or showWorldEVA or not visible or humanoid.Health<=0 or not root.Parent or not cam or (scriptable and not planetMode and not watching) then
   rig.Parent=nil height=nil display.Enabled=false
   rollAngle=0 bobBlend=0 landDip=0 landVel=0 wasAirborne=false swayX=0 swayY=0
   if not scriptable and not tabletOpen then
    local nextOff=humanoid.CameraOffset:Lerp(zeroOffset,1-math.exp(-10*dt))
    humanoid.CameraOffset=nextOff.Magnitude<.002 and zeroOffset or nextOff
   end
   return
  end
  local stance=char:GetAttribute("LocalStance") or "Walk"
  local isCrouch=stance=="Crouch"
  local isSprint=stance=="Sprint"
  local crouchGoal=(isCrouch and not watching and not humanoid.Sit and char:GetAttribute("TransitSeat")==nil) and 1 or 0
  crouchBlend+=(crouchGoal-crouchBlend)*(1-math.exp(-12*dt))
  if math.abs(crouchGoal-crouchBlend)<.002 then crouchBlend=crouchGoal end
  local goalOff=targetOffset+V(0,-1.2*crouchBlend,0)
  local nextOff=humanoid.CameraOffset:Lerp(goalOff,1-math.exp(-12*dt))
  humanoid.CameraOffset=(nextOff-goalOff).Magnitude<.002 and goalOff or nextOff
  rig.Parent=workspace
  local seated=humanoid.Sit or char:GetAttribute("TransitSeat")~=nil
  local humState=humanoid:GetState()
  local flight=humState==Enum.HumanoidStateType.Jumping or humState==Enum.HumanoidStateType.Freefall
  local fpDynamic=(not isWaking) and (not scriptable) and (not watching) and (not tabletOpen) and (not seated)
  if wasAirborne and not flight and fpDynamic then
   landVel=-7.6
  end
  wasAirborne=flight and not seated
  -- Lightly damped spring for crisp landing dip & rebound (~-0.28 studs peak)
  if math.abs(landDip)>.0005 or math.abs(landVel)>.005 then
   local springAcc=-180*landDip-22*landVel
   landVel+=springAcc*dt
   landDip=math.clamp(landDip+landVel*dt,-.36,.08)
  else
   landDip=0 landVel=0
  end
  local raw=planetMode and (cam.CFrame.Position-root.Position):Dot(up) or cam.CFrame.Position.Y
  -- Dampen the vertical stair impulse, snapping only on real teleports (>6 studs).
  if planetMode or not height or math.abs(raw-height)>6 then
   height=raw
  elseif not watching and not root.Anchored and not seated and not flight then
   height+=(raw-height)*(1-math.exp(-14*dt))
   cam.CFrame+=up*(height-raw)
  else
   height+=(raw-height)*(1-math.exp(-24*dt))
   if math.abs(height-raw)>.005 then
    cam.CFrame+=up*(height-raw)
   else
    height=raw
   end
  end
  -- Dynamic First-Person feel: Figure-8 bob, strafe roll, landing dip, and FOV
  local hVelRaw=root.AssemblyLinearVelocity-up*root.AssemblyLinearVelocity:Dot(up)
  local hVelMag=hVelRaw.Magnitude
  local hEffVel=hVelMag<.25 and 0 or hVelMag
  local bobGoal=(fpDynamic and not flight and not root.Anchored) and math.clamp(hEffVel/14,0,1.25) or 0
  bobBlend+=(bobGoal-bobBlend)*(1-math.exp(-10*dt))
  if bobBlend<.002 then bobBlend=0 end
  local bobRate=isSprint and 11.4 or (isCrouch and 5.6 or 7.8)
  if bobBlend>0 then bobPhase+=dt*bobRate end
  local bobAmpH=(isSprint and .095 or .055)*math.min(bobBlend,1)
  local bobAmpV=(isSprint and .14 or .075)*math.min(bobBlend,1)
  local bobX=fpDynamic and (math.sin(bobPhase)*bobAmpH) or 0
  local bobY=fpDynamic and (math.sin(bobPhase*2)*bobAmpV) or 0
  local rollGoal=0
  if fpDynamic and not root.Anchored then
   local latVel=hVelRaw:Dot(cam.CFrame.RightVector)
   rollGoal=-math.rad(1.6)*math.clamp(latVel/16,-1,1)
  end
  rollAngle+=(rollGoal-rollAngle)*(1-math.exp(-10*dt))
  if math.abs(rollAngle)<1e-4 and rollGoal==0 then rollAngle=0 end
  if fpDynamic then
   local dipY=landDip
   cam.CFrame=cam.CFrame*F(bobX,bobY+dipY,0)*A(0,0,rollAngle)
   local targetFov=isSprint and 79 or (isCrouch and 66 or 70)
   local nextFov=cam.FieldOfView+(targetFov-cam.FieldOfView)*(1-math.exp(-9*dt))
   cam.FieldOfView=math.abs(nextFov-targetFov)<.04 and targetFov or nextFov
  end
  -- Hand/sleeve inertia sway from mouse delta
  local mDelta=watching and Vector2.zero or uis:GetMouseDelta()
  local swayTargetX=math.clamp(-mDelta.X*.0045,-.09,.09)
  local swayTargetY=math.clamp(mDelta.Y*.0038,-.07,.07)
  local swayRate=1-math.exp(-11*dt)
  swayX+=(swayTargetX-swayX)*swayRate
  swayY+=(swayTargetY-swayY)*swayRate
  if watching then swayX*=.85 swayY*=.85 end
  amount+=((watching and 1 or 0)-amount)*(1-math.exp(-11*dt))
  watch.Transparency=1-amount bezel.Transparency=1-amount
  display.Enabled=amount>.86 and watching
  watch.CanQuery=display.Enabled
  local flat=cam.CFrame.LookVector-up*cam.CFrame.LookVector:Dot(up)
  local forward
  if flat.Magnitude>.05 then
   forward=flat.Unit
   lastForward=forward
  else
   local fallback=lastForward and (lastForward-up*lastForward:Dot(up)) or (root.CFrame.LookVector-up*root.CFrame.LookVector:Dot(up))
   if fallback.Magnitude>.001 then
    forward=fallback.Unit
   else
    local rootFlat=root.CFrame.LookVector-up*root.CFrame.LookVector:Dot(up)
    if rootFlat.Magnitude>.001 then
     forward=rootFlat.Unit
    else
     local ref=math.abs(up.X)<.9 and V(1,0,0) or V(0,0,1)
     forward=(ref-up*ref:Dot(up)).Unit
    end
   end
   lastForward=forward
  end
  local eye=cam.CFrame.Position
  local yaw=CFrame.lookAt(eye,eye+forward,up)
  local down=math.clamp(-cam.CFrame.LookVector:Dot(up),0,1)
  local velocity=hVelRaw
  local velMag=hVelMag
  local effVel=hEffVel
  local moving=(flight or seated or root.Anchored) and 0 or math.clamp(effVel/14,0,1)
  speed+=(moving-speed)*(1-math.exp(-12*dt))
  tuck+=((flight and not seated and 1 or 0)-tuck)*(1-math.exp(-13*dt))
  local sitTarget=seated and 1 or 0
  sitBlend+=(sitTarget-sitBlend)*(1-math.exp(-12*dt))
  if math.abs(sitTarget-sitBlend)<.002 then sitBlend=sitTarget end
  phase+=dt*(2+speed*(isSprint and 11 or 8))
  local breath=.018*math.sin(os.clock()*2.2)
  local waist=yaw*F(0,-2.14+.62*crouchBlend+breath,.28+.06*down+.12*crouchBlend)
  local chest=suit.torso(waist*A(-.045*speed-.14*crouchBlend,0,.026*speed*math.sin(phase)))
  if not stride then
   stride=effVel>0 and velocity.Unit or forward
  else
   if planetMode then
    local sFlat=stride-up*stride:Dot(up)
    stride=sFlat.Magnitude>.001 and sFlat.Unit or forward
   end
   if effVel>0 then
    local dir=stride:Lerp(velocity.Unit,1-math.exp(-12*dt))
    stride=dir.Magnitude>.001 and dir.Unit or velocity.Unit
   end
  end
  local reach=math.clamp((eye-root.Position):Dot(up)+root.Size.Y*.5+(humanoid.RigType==Enum.HumanoidRigType.R6 and 2 or humanoid.HipHeight)-2.54-.52*crouchBlend,1.22,2.52)
  local holdingDrill=char:GetAttribute("EquippedTool")=="HandDrill"
  for s,arm in hands do
   local id=s<0 and "L" or "R"
   local swing=math.sin(phase)*s*speed
   local lift=math.max(0,math.cos(phase)*s)*speed
   local hip=(waist*F(s*.38,0,0)).Position
   local knee=hip+forward*(.15+.34*tuck+.17*lift+.46*crouchBlend)+stride*(swing*.32)+up*(-reach*.47+.2*tuck+.15*lift+.22*crouchBlend)
   local foot=hip+stride*(swing*.63)+up*(-reach+.31*lift+.37*tuck)-forward*(.18*crouchBlend)
   if sitBlend>0 then
    local sKnee=hip+forward*1.12-up*.09
    local sFoot=sKnee+forward*.12-up*1.16
    knee=knee:Lerp(sKnee,sitBlend)
    foot=foot:Lerp(sFoot,sitBlend)
   end
   suit.leg(id,hip,knee,foot,forward,1,up)
   if s>0 and (drinking() or holdingDrill) then arm.model.Parent=nil continue end
   arm.model.Parent=rig
   local palm=cam.CFrame*F(s*(.68+.16*down)+swayX,-.68+.04*swing+breath+swayY,-1.12+.12*swing)*A(.12+.10*swing+swayY*1.1,s*.26+swayX*1.4,s*-.56-swayX*.8)
   -- As the gaze drops, hands rest beside the legs instead of crossing the torso.
   local restZ=-.19+.24*swing
   palm=palm:Lerp(yaw*F(s*1.04,-2.1+breath,restZ+(-.78-restZ)*sitBlend)*A(-1.04,0,-s*.81),down*down)
   if s<0 then
    palm=palm:Lerp(cam.CFrame*F(.755,-.04,-1.48)*A(0,-math.pi/2,0),amount)
    watch.CFrame=palm*F(.34,.04,.755)*A(0,math.pi/2,0)
    bezel.CFrame=watch.CFrame*F(0,0,-.07)
   end
   local pose
   if gestures and not watching and not drinking() then
    palm,pose=gestures.pose(player,s,palm,cam.CFrame)
   end
   local kit=arm.kit
   local shoulder=(chest*F(s*.79,0,0)).Position
   local wrist=(palm*F(0,0,.26)).Position
   local elbow=(shoulder+wrist)*.5+yaw.RightVector*s*.31-up*.36+forward*.04
   if s<0 then elbow=elbow:Lerp(cam.CFrame:PointToWorldSpace(V(-.84,-.04,-1.48)),amount) end
   kit.link(id.."arm",shoulder,elbow,.46,.49,"434f57",forward)
   kit.link(id.."sleeve",elbow,wrist,.41,.42,"c6c7bb",forward)
   kit.draw(id.."seal",palm*F(0,0,.29),V(.44,.45,.16),"141e29")
   kit.draw(id.."cuff",palm*F(0,0,.37),V(.45,.46,.05),"c57c3d")
   kit.hand(id,palm,pose)
  end
 end)
end
