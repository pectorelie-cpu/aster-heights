local pl=game.Players.LocalPlayer
local input=game:GetService("UserInputService")
local run=game:GetService("RunService")
local signal=game.ReplicatedStorage:WaitForChild("AsterSignal")
local prompts=game:GetService("ProximityPromptService")
local gui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
gui.ResetOnSpawn=false gui.Enabled=false
local function readout(y)
 local a=Instance.new("TextLabel",gui)
 a.BackgroundColor3=Color3.fromHex("091621") a.BackgroundTransparency=.12 a.BorderSizePixel=0
 a.TextColor3=Color3.fromHex("93ede0") a.Font=Enum.Font.Code a.TextScaled=true
 a.Position=UDim2.fromScale(.16,y) a.Size=UDim2.fromScale(.68,.048)
 Instance.new("UITextSizeConstraint",a).MaxTextSize=19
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
local powerDown=false
local fromPose,interval
local retryAt=0
local aimX,aimY=0,0
local visuals=Instance.new("Model")
visuals.Name="Flight hull"
local mirrors={}
local craft,stamp,yaw,pitch,nextSend,recall,view
local char,frame,parts,oldFov
local function visibleHull(visible)
 for _,p in parts or {} do
  if p.Parent then p.LocalTransparencyModifier=visible and 0 or 1 end
 end
end
local function finish()
 if not gui.Enabled then return end
 visuals.Parent=nil visuals:ClearAllChildren() mirrors={}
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
 if powerDown or not gui.Enabled or not char or input:GetFocusedTextBox() then return end
 powerDown=true
 if char:GetAttribute("Flying") then
  land=true
  return
 end
 if starting~=0 then return end
 starting=os.clock() retryAt=starting+.38 signal:FireServer("Dock","Launch")
end
input.InputEnded:Connect(function(key)
 if key.KeyCode==Enum.KeyCode.O then powerDown=false end
end)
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
  elseif not char:GetAttribute("Flying") then
   if code==Enum.KeyCode.X then signal:FireServer("Dock","Exit") end
  elseif code==Enum.KeyCode.X and craft[6]=="PLANET LANDED" then
   disembark=true
  elseif code==Enum.KeyCode.L then requesting=true
  end
 end
 return Enum.ContextActionResult.Sink
end
local function step(dt)
 if not char or char~=pl.Character or not char:GetAttribute("Piloting") then finish() return end
 local cam=workspace.CurrentCamera
 cam.CameraType=Enum.CameraType.Scriptable input.MouseBehavior=Enum.MouseBehavior.LockCenter input.MouseIconEnabled=false
 local ready=not char:GetAttribute("Flying")
 if input:IsKeyDown(Enum.KeyCode.O) then power() else powerDown=false end
 local delta=input:GetMouseDelta()
 local gas=not ready and (input:IsKeyDown(Enum.KeyCode.Z) or input:IsKeyDown(Enum.KeyCode.W))
 local now=os.clock()
 if ready and starting>0 and now>retryAt then
  if now-starting>2 then starting=0 else signal:FireServer("Dock","Launch") retryAt=now+.4 end
 end
 local looking=cockpit and input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
 if looking then
  aimX=math.clamp(aimX-delta.X*.004,-2.8,2.8)
  aimY=math.clamp(aimY-delta.Y*.004,-1.45,1.25)
 else aimX*=math.exp(-14*dt) aimY*=math.exp(-14*dt) end
 if not ready and craft[6]~="TOUCHDOWN" and input:IsKeyDown(Enum.KeyCode.R) and not input:GetFocusedTextBox() then
  hold+=dt
  rescue.Text=string.format("EMERGENCY RETURN TO BAY    /    HOLD R   %d%%",math.min(100,math.floor(hold*100/1.5)))
  if hold>=1.5 then recall=true end
 else hold=0 end
 local limit=math.min(16000-craft[1].Position.Magnitude,craft[1].Position.Y-100)
 local warning=not ready and limit<800
 if warning and hold==0 then rescue.Text=string.format("FLIGHT LIMIT    /    %d SU TO AUTOMATIC RETURN",math.max(0,math.round(limit))) end
 rescue.Visible=hold>0 or warning
 if not ready then
  starting=0
  if not looking then yaw-=delta.X*.003 pitch=math.clamp(pitch-delta.Y*.003,-1.49,1.49) end
  if now>nextSend then
   nextSend=now+.04
   local net=game.ReplicatedStorage:FindFirstChild("VectorControl")
   if net then
    local vertical=(input:IsKeyDown(Enum.KeyCode.E) and 1 or 0)-(input:IsKeyDown(Enum.KeyCode.Q) and 1 or 0)
    net:FireServer(CFrame.fromOrientation(pitch,yaw,0).LookVector,gas,recall,input:IsKeyDown(Enum.KeyCode.S),requesting,vertical,land,disembark)
    requesting=false land=false disembark=false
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
  cam.CFrame=CFrame.lookAt(view:PointToWorldSpace(eye),view:PointToWorldSpace(Vector3.new(0,1.45,0)))
  cam.Focus=view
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
 starting=0 aimX=0 aimY=0 requesting=false cockpit=true gui.Enabled=true prompts.Enabled=false yaw=0 pitch=0 nextSend=0 recall=false
 view=seat.CFrame*CFrame.new(0,.46,-.28)
 for _,p in parts do
  if p:IsA("BasePart") and p~=seat and not p:GetAttribute("Stick") then
   local copy=p:Clone()
   copy.CanCollide=false copy.CanQuery=false copy.CanTouch=false copy.LocalTransparencyModifier=0
   -- The external canopy keeps its glass. Clear the optical path to atmospheric beams.
   if copy.Material==Enum.Material.Glass then copy.Transparency=1 end
   copy.Parent=visuals mirrors[p]={part=copy,offset=view:ToObjectSpace(p.CFrame)}
  end
 end
 hold=0 rescue.Visible=false
 powerDown=false land=false disembark=false fromPose=view interval=.05
 stamp=os.clock() craft={view,Vector3.zero,100,100,100,"READY",100}
 craft[18]=deck.parked(parts,pl:GetAttribute("Coffee") or 0)
 bins=craft[18][8]
 info.Text="PILOT ONLINE    /    FLIGHT READY"
 keys.Text="O  Power on    /    V  Cockpit    /    I  Stores    /    X  Exit"
 actions:BindActionAtPriority("CockpitControls",control,false,5100,Enum.KeyCode.I,Enum.KeyCode.Left,Enum.KeyCode.Right,Enum.KeyCode.O,Enum.KeyCode.L,Enum.KeyCode.V,Enum.KeyCode.X,Enum.KeyCode.R,Enum.KeyCode.Space)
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
 info.Text=string.format("%s   %03d SU/s    CAB %d    ENG %d    GYRO %d",data[6],math.round(data[2].Magnitude),data[3],data[4],data[5])
 local near=data[16] and data[16]<=750
 if data[6]=="PLANET LANDED" then
  keys.Text="O Liftoff    /    X Exit Ship    /    V Cockpit    /    Hold R Return"
 else
  keys.Text=(data[17] and "O Land    /    " or "")..(near and string.format("BAY %02d   %s   L Gate    /    ",pl:GetAttribute("Bay") or 0,data[11] or "") or "").."Z Thrust   S Brake   Q Down   E Up   I Stores   Hold R Return"
 end
end)
