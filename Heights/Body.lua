-- Camera view of the same EVA rig built on the server by CrewSignals.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local run=game:GetService("RunService")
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
 local humanoid=char:WaitForChild("Humanoid")
 local root=char:WaitForChild("HumanoidRootPart")
 humanoid.CameraOffset=V(0,.1,-.28)
 local height
 local phase,speed,amount,tuck=0,0,0,0
 run:UnbindFromRenderStep("SuitMotion")
 run:BindToRenderStep("SuitMotion",Enum.RenderPriority.Camera.Value+16,function(dt)
  -- Run after Roblox's transparency controller, including on jump and during cutscenes.
  local external=player:GetAttribute("ExternalPilot")
  for p in skin do
   if not p.Parent then skin[p]=nil
   else
    local alpha=external and p.Parent.Name=="EVA" and 0 or 1
    if p.LocalTransparencyModifier~=alpha then p.LocalTransparencyModifier=alpha end
   end
  end
  local cam=workspace.CurrentCamera
  if not show() or humanoid.Health<=0 or not root.Parent or not cam or (cam.CameraType==Enum.CameraType.Scriptable and not checkWatch()) then
   rig.Parent=nil height=nil display.Enabled=false return
  end
  rig.Parent=workspace
  local seated=humanoid.Sit or char:GetAttribute("TransitSeat")~=nil
  local flight=humanoid:GetState()==Enum.HumanoidStateType.Jumping or humanoid:GetState()==Enum.HumanoidStateType.Freefall
  local raw=cam.CFrame.Position.Y
  -- Dampen the vertical stair impulse, preserving mouse look and airborne motion.
  if height and not checkWatch() and not root.Anchored and not seated and not flight and math.abs(raw-height)<2.2 then
   height+=(raw-height)*(1-math.exp(-14*dt))
   cam.CFrame+=V(0,height-raw,0)
  else
   height=raw
  end
  amount+=((checkWatch() and 1 or 0)-amount)*(1-math.exp(-11*dt))
  watch.Transparency=1-amount bezel.Transparency=1-amount
  display.Enabled=amount>.86 and checkWatch()
  watch.CanQuery=display.Enabled
  local flat=cam.CFrame.LookVector*horizontal
  local forward=flat.Magnitude>.001 and flat.Unit or root.CFrame.LookVector
  local eye=cam.CFrame.Position
  local yaw=CFrame.lookAt(eye,eye+forward)
  local down=math.clamp(-cam.CFrame.LookVector.Y,0,1)
  local velocity=root.AssemblyLinearVelocity*horizontal
  local moving=(flight or seated or root.Anchored) and 0 or math.clamp(velocity.Magnitude/14,0,1)
  speed+=(moving-speed)*(1-math.exp(-12*dt))
  tuck+=((flight and not seated and 1 or 0)-tuck)*(1-math.exp(-13*dt))
  phase+=dt*(2+speed*8)
  local breath=.018*math.sin(os.clock()*2.2)
  local waist=yaw*F(0,-2.14+breath,.28+.06*down)
  local chest=suit.torso(waist*A(-.045*speed,0,.026*speed*math.sin(phase)))
  local stride=velocity.Magnitude>.1 and velocity.Unit or forward
  local reach=math.clamp(eye.Y-root.Position.Y+root.Size.Y*.5+(humanoid.RigType==Enum.HumanoidRigType.R6 and 2 or humanoid.HipHeight)-2.54,1.58,2.52)
  for s,arm in hands do
   local id=s<0 and "L" or "R"
   local swing=math.sin(phase)*s*speed
   local lift=math.max(0,math.cos(phase)*s)*speed
   local hip=(waist*F(s*.38,0,0)).Position
   local knee=hip+forward*(.15+.34*tuck+.17*lift)+stride*(swing*.32)+V(0,-reach*.47+.2*tuck+.15*lift,0)
   local foot=hip+stride*(swing*.63)+V(0,-reach+.31*lift+.37*tuck,0)
   if seated then
    knee=hip+forward*1.12-V(0,.09,0)
    foot=knee+forward*.12-V(0,1.16,0)
   end
   suit.leg(id,hip,knee,foot,forward,1)
   if s>0 and drinking() then arm.model.Parent=nil continue end
   arm.model.Parent=rig
   local palm=cam.CFrame*F(s*(.75+.19*down),-.93+.045*swing+breath,-1.23+.14*swing)*A(.07+.11*swing,s*.28,s*-.61)
   -- As the gaze drops, hands rest beside the legs instead of crossing the torso.
   palm=palm:Lerp(yaw*F(s*1.04,-2.1+breath,seated and -.78 or -.19+.24*swing)*A(-1.04,0,-s*.81),down*down)
   if s<0 then
    palm=palm:Lerp(cam.CFrame*F(.755,-.04,-1.48)*A(0,-math.pi/2,0),amount)
    watch.CFrame=palm*F(.34,.04,.755)*A(0,math.pi/2,0)
    bezel.CFrame=watch.CFrame*F(0,0,-.07)
   end
   local pose
   if gestures and not checkWatch() and not drinking() then
    palm,pose=gestures.pose(player,s,palm,cam.CFrame)
   end
   local kit=arm.kit
   local shoulder=(chest*F(s*.79,0,0)).Position
   local wrist=(palm*F(0,0,.26)).Position
   local elbow=(shoulder+wrist)*.5+yaw.RightVector*s*.31-V(0,.36,0)+forward*.04
   if s<0 then elbow=elbow:Lerp(cam.CFrame:PointToWorldSpace(V(-.84,-.04,-1.48)),amount) end
   kit.link(id.."arm",shoulder,elbow,.46,.49,"434f57",forward)
   kit.link(id.."sleeve",elbow,wrist,.41,.42,"c6c7bb",forward)
   kit.draw(id.."seal",palm*F(0,0,.29),V(.44,.45,.16),"141e29")
   kit.draw(id.."cuff",palm*F(0,0,.37),V(.45,.46,.05),"c57c3d")
   kit.hand(id,palm,pose)
  end
 end)
end
