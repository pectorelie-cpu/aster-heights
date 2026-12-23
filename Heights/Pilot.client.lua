local pl=game.Players.LocalPlayer
local input=game:GetService("UserInputService")
local run=game:GetService("RunService")
local signal=game.ReplicatedStorage:WaitForChild("AsterSignal")
local prompts=game:GetService("ProximityPromptService")
local gui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
gui.ResetOnSpawn=false gui.Enabled=false
local function readout(y)
 local a=Instance.new("TextLabel",gui)
 a.BackgroundColor3=Color3.fromHex("060d14") a.BackgroundTransparency=.38 a.BorderSizePixel=0
 a.TextColor3=Color3.fromHex("b8eee8") a.Font=Enum.Font.Code a.TextScaled=true
 a.Position=UDim2.fromScale(.18,y) a.Size=UDim2.fromScale(.64,.044)
 local corner=Instance.new("UICorner",a) corner.CornerRadius=UDim.new(0,2)
 local stroke=Instance.new("UIStroke",a) stroke.Thickness=1 stroke.Color=Color3.fromHex("68ede7") stroke.Transparency=.72 stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 Instance.new("UITextSizeConstraint",a).MaxTextSize=16
 return a
end
local info,keys=readout(.03),readout(.91)
local cockpit=false
local canopy=Instance.new("Model")
local deck=require(script.Parent:WaitForChild("FlightDeck"))
local draw,hide=deck.new(canopy)
local manifest,refresh=deck.manifest(gui)
local bins
local rescue=readout(.82)
rescue.Visible=false
local hold=0
canopy.WorldPivot=CFrame.new()
local actions=game:GetService("ContextActionService")
local requesting=false
local starting=0
local land=false
local disembark=false
local autoLand=false
local lastPower=0
local fromPose,interval
local retryAt=0
local aimX,aimY=0,0
local visuals=Instance.new("Model")
visuals.Name="Flight hull"
local beamModel=Instance.new("Model")
beamModel.Name="DrillBeamFX"
local beamPart,sparkOrb,drillTipOffset
local mirrors={}
local craft,stamp,shipRot,nextSend,recall,view
local char,frame,parts,oldFov
local function visibleHull(visible)
 for _,p in parts or {} do
  if p.Parent then p.LocalTransparencyModifier=visible and 0 or 1 end
 end
end
local function finish()
 if not gui.Enabled then return end
 visuals.Parent=nil visuals:ClearAllChildren() mirrors={}
 beamModel.Parent=nil beamModel:ClearAllChildren() beamPart=nil sparkOrb=nil drillTipOffset=nil
 visibleHull(true) hide() canopy.Parent=nil
 gui.Enabled=false prompts.Enabled=true
 manifest.Visible=false bins=nil
 pl:SetAttribute("ExternalPilot",nil)
 local cam=workspace.CurrentCamera cam.CameraType=Enum.CameraType.Custom cam.FieldOfView=oldFov or 70
 run:UnbindFromRenderStep("Pilot")
 actions:UnbindAction("CockpitControls")
end
local pendingPower=-1
local function power()
 local now=os.clock()
 if now-lastPower<.22 or not gui.Enabled or not char or input:GetFocusedTextBox() then return end
 lastPower=now
 if char:GetAttribute("Flying") then
  land=true
  nextSend=0
  return
 end
 if starting~=0 then return end
 starting=now retryAt=starting+.38 signal:FireServer("Dock","Launch")
end
input.InputBegan:Connect(function(key)
 if key.KeyCode~=Enum.KeyCode.O or input:GetFocusedTextBox() then return end
 if gui.Enabled then power() return end
 local h=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
 if h and h.SeatPart and h.SeatPart.Name=="PilotSeat" then pendingPower=os.clock()+.65 end
end)
local function control(_,state,k)
 if state==Enum.UserInputState.Begin then
  local code=k.KeyCode
  if input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
  if code==Enum.KeyCode.I then
   manifest.Visible=not manifest.Visible
   refresh(craft[18],bins)
  elseif code==Enum.KeyCode.Left or code==Enum.KeyCode.Right then
   if not manifest.Visible then return Enum.ContextActionResult.Pass end
   refresh(craft[18],bins,code==Enum.KeyCode.Right and 1 or -1)
  elseif code==Enum.KeyCode.V then cockpit=not cockpit
  elseif code==Enum.KeyCode.O then power()
  elseif code==Enum.KeyCode.G and char:GetAttribute("Flying") then
   autoLand=true nextSend=0
  elseif not char:GetAttribute("Flying") then
   if code==Enum.KeyCode.X then signal:FireServer("Dock","Exit") end
  elseif code==Enum.KeyCode.X then
   disembark=true nextSend=0
  elseif code==Enum.KeyCode.L then
   requesting=true nextSend=0
  end
 end
 return Enum.ContextActionResult.Sink
end
local function step(dt)
 if not char or char~=pl.Character or not char:GetAttribute("Piloting") then finish() return end
 local cam=workspace.CurrentCamera
 cam.CameraType=Enum.CameraType.Scriptable input.MouseBehavior=Enum.MouseBehavior.LockCenter input.MouseIconEnabled=false
 local ready=not char:GetAttribute("Flying")
 local delta=input:GetMouseDelta()
 local gas=not ready and (input:IsKeyDown(Enum.KeyCode.Z) or input:IsKeyDown(Enum.KeyCode.W))
 local now=os.clock()
 if ready and starting>0 and now>retryAt then
  if now-starting>2 then starting=0 else signal:FireServer("Dock","Launch") retryAt=now+.4 end
 end
 local rmb=input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
 local looking=cockpit and rmb
 if looking then
  aimX=math.clamp(aimX-delta.X*.004,-2.8,2.8)
  aimY=math.clamp(aimY-delta.Y*.004,-1.45,1.25)
 else aimX*=math.exp(-14*dt) aimY*=math.exp(-14*dt) end
 if not ready and craft[6]~="TOUCHDOWN" and input:IsKeyDown(Enum.KeyCode.R) and not input:GetFocusedTextBox() then
  hold+=dt
  rescue.Text=string.format("EMERGENCY RETURN TO BAY  /  HOLD R  %d%%",math.min(100,math.floor(hold*100/1.5)))
  if hold>=1.5 then recall=true end
 else hold=0 end
 rescue.Visible=hold>0
 if not ready then
  starting=0
  local rollInput=(input:IsKeyDown(Enum.KeyCode.E) and 1 or 0)-((input:IsKeyDown(Enum.KeyCode.Q) or input:IsKeyDown(Enum.KeyCode.A)) and 1 or 0)
  if craft[6]=="AUTO-LANDING" or craft[6]=="PLANET LANDED" then
   shipRot=shipRot:Lerp(craft[1].Rotation,1-math.exp(-6*dt))
  else
   if rollInput~=0 then shipRot=shipRot*CFrame.Angles(0,0,-rollInput*1.65*dt) end
   if not looking then shipRot=shipRot*CFrame.Angles(-delta.Y*.003,-delta.X*.003,0) end
  end
  local drill=not rmb and not manifest.Visible and input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
  if now>nextSend then
   nextSend=now+.04
   local net=game.ReplicatedStorage:FindFirstChild("VectorControl")
   if net then
    local vertical=(input:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)-(input:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0)
    net:FireServer(shipRot.LookVector,gas,recall,input:IsKeyDown(Enum.KeyCode.S),requesting,vertical,land,disembark,rollInput,autoLand,drill)
    requesting=false land=false disembark=false autoLand=false
   end
  end
 end
 local pose=fromPose:Lerp(craft[1],math.clamp((now-stamp)/interval,0,1))
 view=view:Lerp(pose,1-math.exp(-45*dt))
 cam.FieldOfView=72
 info.Visible=not cockpit keys.Visible=not cockpit
 visibleHull(not cockpit)
 pl:SetAttribute("ExternalPilot",not cockpit)
 if cockpit then
  visuals.Parent=workspace
  for source,copy in mirrors do
   if source.Parent then copy.part.CFrame=view*copy.offset copy.part.Color=source.Color
   else copy.part:Destroy() mirrors[source]=nil end
  end
  local head=view*CFrame.new(0,2.5,.33)
  cam.CFrame=head*CFrame.fromOrientation(aimY,aimX,0)*CFrame.new(0,0,-.16)
  canopy.Parent=workspace canopy:PivotTo(head)
  cam.Focus=cam.CFrame*CFrame.new(0,0,-30)
 else
  visuals.Parent=nil canopy.Parent=nil
  local eye=ready and Vector3.new(6,4,-8) or Vector3.new(0,6,17)
  cam.CFrame=CFrame.lookAt(view:PointToWorldSpace(eye),view:PointToWorldSpace(Vector3.new(0,1.45,0)),view.UpVector)
  cam.Focus=view
 end
 local hitPos=craft[19]
 if typeof(hitPos)=="Vector3" then
  if not beamPart then
   beamPart=Instance.new("Part")
   beamPart.Name="DrillBeam" beamPart.Anchored=true beamPart.CanCollide=false beamPart.CanQuery=false beamPart.CanTouch=false
   beamPart.Material=Enum.Material.Neon beamPart.Color=Color3.fromHex("4ff5ff") beamPart.Parent=beamModel
   sparkOrb=Instance.new("Part")
   sparkOrb.Name="DrillSpark" sparkOrb.Shape=Enum.PartType.Ball sparkOrb.Anchored=true sparkOrb.CanCollide=false sparkOrb.CanQuery=false sparkOrb.CanTouch=false
   sparkOrb.Material=Enum.Material.Neon sparkOrb.Color=Color3.fromHex("ffbb44") sparkOrb.Parent=beamModel
  end
  local startPos=view:PointToWorldSpace(drillTipOffset or Vector3.new(0,0,-3))
  local len=(hitPos-startPos).Magnitude
  if len>.2 then
   local thick=.42+math.sin(now*38)*.1
   beamPart.Size=Vector3.new(thick,thick,len)
   beamPart.CFrame=CFrame.lookAt((startPos+hitPos)*.5,hitPos)
   local pulse=2.1+math.sin(now*44)*.75
   sparkOrb.Size=Vector3.new(pulse,pulse,pulse)
   sparkOrb.CFrame=CFrame.new(hitPos)
   beamModel.Parent=workspace
  else
   beamModel.Parent=nil
  end
 else
  beamModel.Parent=nil
 end
 draw(view*CFrame.new(0,2.5,.33),craft,looking and Vector2.zero or delta,gas,dt,cockpit,ready,starting>0)
end
local function start(c)
 if gui.Enabled or c~=pl.Character or not c:GetAttribute("Piloting") then return end
 char=c
 local fleet=workspace:FindFirstChild("Ships")
 frame=fleet and fleet:FindFirstChild("Ship "..pl.UserId)
 parts=frame and frame:GetChildren() or {}
 local seat=frame and frame:FindFirstChild("PilotSeat")
 if not seat then signal:FireServer("Dock","Exit") return end
 oldFov=workspace.CurrentCamera.FieldOfView
 input.MouseBehavior=Enum.MouseBehavior.LockCenter input.MouseIconEnabled=false
 starting=0 aimX=0 aimY=0 requesting=false cockpit=true gui.Enabled=true prompts.Enabled=false nextSend=0 recall=false
 view=seat.CFrame*CFrame.new(0,.46,-.28)
 shipRot=view.Rotation
 drillTipOffset=nil
 for _,p in parts do
  if p:IsA("BasePart") and (p.Name=="DrillTip" or p:GetAttribute("DrillTip")) then
   drillTipOffset=view:ToObjectSpace(p.CFrame).Position
  end
  if p:IsA("BasePart") and p~=seat and not p:GetAttribute("Stick") then
   local copy=p:Clone()
   copy.CanCollide=false copy.CanQuery=false copy.CanTouch=false copy.LocalTransparencyModifier=0
   -- The external canopy keeps its glass. Clear the optical path to atmospheric beams.
   if copy.Material==Enum.Material.Glass then copy.Transparency=1 end
   copy.Parent=visuals mirrors[p]={part=copy,offset=view:ToObjectSpace(p.CFrame)}
  end
 end
 hold=0 rescue.Visible=false
 lastPower=0 land=false disembark=false autoLand=false fromPose=view interval=.05
 stamp=os.clock() craft={view,Vector3.zero,100,100,100,"READY",100}
 craft[18]=deck.parked(parts,pl:GetAttribute("Coffee") or 0)
 bins=craft[18][8]
 info.Text="PILOT ONLINE  /  FLIGHT READY"
 keys.Text="O Power On  /  V Cockpit  /  I Stores  /  X Exit"
 actions:BindActionAtPriority("CockpitControls",control,false,8000,Enum.KeyCode.O,Enum.KeyCode.G,Enum.KeyCode.X,Enum.KeyCode.L,Enum.KeyCode.I,Enum.KeyCode.V,Enum.KeyCode.R,Enum.KeyCode.Space,Enum.KeyCode.LeftControl,Enum.KeyCode.Q,Enum.KeyCode.A,Enum.KeyCode.E,Enum.KeyCode.Left,Enum.KeyCode.Right)
 if pendingPower>os.clock() then power() end
 pendingPower=-1
 run:BindToRenderStep("Pilot",Enum.RenderPriority.Camera.Value+25,step)
end
local function watch(c)
 c:GetAttributeChangedSignal("Piloting"):Connect(function()
  if c:GetAttribute("Piloting") then start(c) elseif char==c then finish() end
 end)
 start(c)
end
pl.CharacterAdded:Connect(watch)
pl.CharacterRemoving:Connect(finish)
if pl.Character then watch(pl.Character) end
signal.OnClientEvent:Connect(function(_,key,data)
 if key~="Flight" or not gui.Enabled then return end
 local now=os.clock()
 fromPose=craft[1] interval=math.clamp(now-stamp,.015,.1)
 craft=data stamp=now
 if data[18] and data[18][8] then
  bins=data[18][8]
  refresh(data[18],bins)
 end
 local drills=(data[20] or 0)>0 and string.format("  DRL %d",data[20]) or ""
 info.Text=string.format("%s  %03d SU/s  CAB %d  ENG %d  GYRO %d%s",data[6],math.round(data[2].Magnitude),data[3],data[4],data[5],drills)
 local near=data[16] and data[16]<=750
 if data[6]=="PLANET LANDED" then
  keys.Text="O Liftoff  /  X Exit Ship  /  V Cockpit  /  LMB Drill  /  Hold R Return"
 else
  keys.Text=(data[17] and "O Land  /  " or "")..(near and string.format("BAY %02d %s L Gate  /  ",pl:GetAttribute("Bay") or 0,data[11] or "") or "").."Z/W Thrust  S Brake  A/Q/E Roll  G Auto-Land  X Exit  LMB Drill  Hold R Return"
 end
end)
