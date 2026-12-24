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
local pipeBanner=readout(.082)
pipeBanner.TextColor3=Color3.fromHex("f5b864")
pipeBanner.Visible=false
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
local chMask=0
local lastPower=0
local crewMask=0
local crewChar=nil
local crewRole="Crew"
local crewNextSend=0
local A_CENTER=Vector3.new(2200,2650,-3200)
local P_LIST={
 {name="NOVA-9",center=Vector3.new(0,2200,-10000),rad=560},
 {name="JAVA-7",center=Vector3.new(-6500,2400,-6800),rad=500},
}
do
 local okO,orig=pcall(function()return require(game.ReplicatedStorage.Origins)end)
 if okO and type(orig)=="table" then
  if type(orig.station)=="table" and type(orig.station.center)=="table" then
   local c=orig.station.center
   A_CENTER=Vector3.new(c[1],c[2],c[3])
  end
  if type(orig.planets)=="table" and #orig.planets>0 then
   local list={}
   for _,p in orig.planets do
    if type(p)=="table" and type(p.center)=="table" then
     table.insert(list,{name=p.name or "PLANET",center=Vector3.new(p.center[1],p.center[2],p.center[3]),rad=p.radius or 500})
    end
   end
   if #list>0 then P_LIST=list end
  elseif type(orig.planet)=="table" and type(orig.planet.center)=="table" then
   local p=orig.planet
   P_LIST[1]={name=p.name or "NOVA-9",center=Vector3.new(p.center[1],p.center[2],p.center[3]),rad=p.radius or 560}
  end
 end
end
local gearHintText=""
local gearHintUntil=0
local pipeWarnText=""
local pipeWarnUntil=0
local lastPipeWarn=""
local crewGui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
crewGui.Name="CrewStationGui" crewGui.ResetOnSpawn=false crewGui.Enabled=false
local turretReticle=Instance.new("Frame",crewGui)
turretReticle.Name="GunnerReticle" turretReticle.BackgroundTransparency=1
turretReticle.AnchorPoint=Vector2.new(.5,.5) turretReticle.Position=UDim2.fromScale(.5,.5)
turretReticle.Size=UDim2.fromOffset(64,64) turretReticle.Visible=false
local function retBar(x,y,w,h,hex)
 local f=Instance.new("Frame",turretReticle)
 f.BorderSizePixel=0 f.BackgroundColor3=Color3.fromHex(hex) f.BackgroundTransparency=.15
 f.Position=UDim2.fromOffset(x,y) f.Size=UDim2.fromOffset(w,h)
 return f
end
retBar(0,31,20,2,"ff6758")
retBar(44,31,20,2,"ff6758")
retBar(31,0,2,20,"ff6758")
retBar(31,44,2,20,"ff6758")
retBar(30,30,4,4,"fff1d6")
local retLabel=Instance.new("TextLabel",turretReticle)
retLabel.BackgroundTransparency=1 retLabel.Position=UDim2.fromOffset(-28,68) retLabel.Size=UDim2.fromOffset(120,16)
retLabel.Font=Enum.Font.Code retLabel.TextSize=11 retLabel.TextColor3=Color3.fromHex("ff6758")
retLabel.TextStrokeTransparency=.7 retLabel.Text="TURRET ACTIVE"
local crewBar=Instance.new("Frame",crewGui)
crewBar.BackgroundColor3=Color3.fromHex("060d14") crewBar.BackgroundTransparency=.22 crewBar.BorderSizePixel=0
crewBar.Position=UDim2.fromScale(.18,.86) crewBar.Size=UDim2.fromScale(.64,.09)
Instance.new("UICorner",crewBar).CornerRadius=UDim.new(0,4)
local crewStroke=Instance.new("UIStroke",crewBar)
crewStroke.Thickness=1 crewStroke.Color=Color3.fromHex("68ede7") crewStroke.Transparency=.58
local crewHead=Instance.new("TextLabel",crewBar)
crewHead.BackgroundTransparency=1 crewHead.Position=UDim2.fromScale(.02,.06) crewHead.Size=UDim2.fromScale(.96,.34)
crewHead.Font=Enum.Font.Code crewHead.TextScaled=true crewHead.TextColor3=Color3.fromHex("e6f0f5")
crewHead.Text="CREW STATION   •   [1-4] TOGGLE SYSTEMS   •   [X] LEAVE SEAT"
Instance.new("UITextSizeConstraint",crewHead).MaxTextSize=14
local crewPills={}
local crewMeta={{"[1] DRILL","68ede7"},{"[2] COFFEE LAB","ffb971"},{"[3] LIGHTS","66e896"},{"[4] SHIELD","c6a4ff"}}
for i,m in crewMeta do
 local p=Instance.new("Frame",crewBar)
 p.Position=UDim2.fromScale(.02+(i-1)*.245,.46) p.Size=UDim2.fromScale(.225,.42)
 p.BorderSizePixel=0 p.BackgroundColor3=Color3.fromHex("101c26") p.BackgroundTransparency=.32
 Instance.new("UICorner",p).CornerRadius=UDim.new(0,3)
 local ps=Instance.new("UIStroke",p) ps.Thickness=1 ps.Color=Color3.fromHex(m[2]) ps.Transparency=.72
 local tl=Instance.new("TextLabel",p)
 tl.BackgroundTransparency=1 tl.Size=UDim2.fromScale(1,1) tl.Font=Enum.Font.Code tl.TextScaled=true
 tl.Text=m[1] tl.TextColor3=Color3.fromHex("6f8d9c")
 Instance.new("UITextSizeConstraint",tl).MaxTextSize=13
 crewPills[i]={p,tl,ps,m[2]}
end
local function hasBit(mask,ch)
 return math.floor((mask or 0)/(2^(ch-1)))%2==1
end
local function toggleBit(mask,ch)
 local b=2^(ch-1)
 if math.floor(mask/b)%2==1 then return mask-b end
 return mask+b
end
local function refreshCrewPills()
 for i,cp in crewPills do
  local on=hasBit(crewMask,i)
  cp[1].BackgroundColor3=Color3.fromHex(on and cp[4] or "101c26")
  cp[1].BackgroundTransparency=on and .62 or .32
  cp[2].TextColor3=Color3.fromHex(on and cp[4] or "6f8d9c")
  cp[3].Transparency=on and .1 or .72
 end
end
local function endCrew()
 if not crewGui.Enabled then return end
 crewGui.Enabled=false
 turretReticle.Visible=false
 crewChar=nil
 crewRole="Crew"
 crewMask=0
 pcall(function() run:UnbindFromRenderStep("GunnerAim") end)
 actions:UnbindAction("CrewControls")
end
local function sendCrewState(fireNow)
 local net=game.ReplicatedStorage:FindFirstChild("VectorControl")
 if not net then return end
 local cam=workspace.CurrentCamera
 local aim=cam and cam.CFrame.LookVector or Vector3.new(0,0,-1)
 net:FireServer(Vector3.new(0,0,-1),false,false,false,false,0,false,false,0,false,false,crewMask,fireNow==true,aim)
end
local function crewControl(_,state,k)
 if state~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Sink end
 if input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
 local code=k.KeyCode
 local chMap={[Enum.KeyCode.One]=1,[Enum.KeyCode.Two]=2,[Enum.KeyCode.Three]=3,[Enum.KeyCode.Four]=4}
 if chMap[code] then
  crewMask=toggleBit(crewMask,chMap[code])
  refreshCrewPills()
  sendCrewState(false)
 elseif code==Enum.KeyCode.X then
  signal:FireServer("Dock","CrewExit")
  endCrew()
 end
 return Enum.ContextActionResult.Sink
end
local function startCrew(c)
 if gui.Enabled or crewGui.Enabled or c~=pl.Character or c:GetAttribute("Piloting") or c:GetAttribute("CrewShip")==nil then return end
 crewChar=c
 crewMask=0
 crewNextSend=0
 crewRole=c:GetAttribute("CrewRole") or "Crew"
 if crewRole=="Gunner" then
  crewHead.Text="GUNNER TURRET   •   HOLD LMB FIRE   •   [1-4] SYSTEMS   •   [X] LEAVE SEAT"
  crewStroke.Color=Color3.fromHex("ff6758")
  turretReticle.Visible=true
  run:BindToRenderStep("GunnerAim",Enum.RenderPriority.Camera.Value+20,function()
   if not crewGui.Enabled or not crewChar or crewChar:GetAttribute("CrewShip")==nil then endCrew() return end
   local now=os.clock()
   if now>=crewNextSend then
    crewNextSend=now+.04
    local firing=not input:GetFocusedTextBox() and input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    retLabel.Text=firing and "FIRING" or "TURRET ACTIVE"
    sendCrewState(firing)
   end
  end)
 elseif crewRole=="Engineer" then
  crewHead.Text="ENGINEER STATION   •   [1-4] SYSTEM TOGGLES   •   [X] LEAVE SEAT"
  crewStroke.Color=Color3.fromHex("66e896")
  turretReticle.Visible=false
 else
  crewHead.Text="CREW STATION   •   [1-4] TOGGLE SYSTEMS   •   [X] LEAVE SEAT"
  crewStroke.Color=Color3.fromHex("68ede7")
  turretReticle.Visible=false
 end
 refreshCrewPills()
 crewGui.Enabled=true
 actions:BindActionAtPriority("CrewControls",crewControl,false,7900,Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,Enum.KeyCode.X)
end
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
 pipeBanner.Visible=false pipeWarnText="" pipeWarnUntil=0 lastPipeWarn=""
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
   if manifest.Visible then
    input.MouseBehavior=Enum.MouseBehavior.Default
    input.MouseIconEnabled=true
   else
    input.MouseBehavior=Enum.MouseBehavior.LockCenter
    input.MouseIconEnabled=false
   end
   refresh(craft[18],bins)
  elseif code==Enum.KeyCode.Left or code==Enum.KeyCode.Right then
   if not manifest.Visible then return Enum.ContextActionResult.Pass end
   refresh(craft[18],bins,code==Enum.KeyCode.Right and 1 or -1)
  elseif code==Enum.KeyCode.V then cockpit=not cockpit
  elseif code==Enum.KeyCode.O then power()
  elseif code==Enum.KeyCode.One then chMask=toggleBit(chMask,1) nextSend=0
  elseif code==Enum.KeyCode.Two then chMask=toggleBit(chMask,2) nextSend=0
  elseif code==Enum.KeyCode.Three then chMask=toggleBit(chMask,3) nextSend=0
  elseif code==Enum.KeyCode.Four then chMask=toggleBit(chMask,4) nextSend=0
  elseif code==Enum.KeyCode.G and char:GetAttribute("Flying") then
   autoLand=true nextSend=0
  elseif code==Enum.KeyCode.H and char:GetAttribute("Flying") then
   local s14=craft[18] and craft[18][14]
   local gDown=s14 and s14[3]==true
   gearHintText=gDown and "GEAR: DOWN (AUTO)" or "GEAR: UP (AUTO)"
   gearHintUntil=os.clock()+2.5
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
 cam.CameraType=Enum.CameraType.Scriptable
 if manifest.Visible then
  input.MouseBehavior=Enum.MouseBehavior.Default
  input.MouseIconEnabled=true
 else
  input.MouseBehavior=Enum.MouseBehavior.LockCenter
  input.MouseIconEnabled=false
 end
 local ready=not char:GetAttribute("Flying")
 local delta=manifest.Visible and Vector2.zero or input:GetMouseDelta()
 local gas=not ready and (input:IsKeyDown(Enum.KeyCode.Z) or input:IsKeyDown(Enum.KeyCode.W))
 local now=os.clock()
 pipeBanner.Visible=pipeWarnUntil>now and pipeWarnText~=""
 if pipeBanner.Visible then
  pipeBanner.Text="PIPES: "..pipeWarnText
 end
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
  local lmb=not rmb and not manifest.Visible and input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
  local drill=lmb
  local s14=craft[18] and craft[18][14]
  local hasWpns=type(s14)=="table" and ((s14[5] or 0)>0 or (s14[6] or 0)>0)
  local fireWeapon=lmb and (hasWpns or (craft[20] or 0)==0)
  if now>nextSend then
   nextSend=now+.04
   local net=game.ReplicatedStorage:FindFirstChild("VectorControl")
   if net then
    local vertical=(input:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)-(input:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0)
    net:FireServer(shipRot.LookVector,gas,recall,input:IsKeyDown(Enum.KeyCode.S),requesting,vertical,land,disembark,rollInput,autoLand,drill,chMask,fireWeapon,cam.CFrame.LookVector)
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
 endCrew()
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
 hold=0 rescue.Visible=false pipeBanner.Visible=false pipeWarnText="" pipeWarnUntil=0 lastPipeWarn=""
 lastPower=0 land=false disembark=false autoLand=false chMask=0 fromPose=view interval=.05
 stamp=os.clock() craft={view,Vector3.zero,100,100,100,"READY",100}
 craft[18]=deck.parked(parts,pl:GetAttribute("Coffee") or 0)
 bins=craft[18][8]
 info.Text="PILOT ONLINE  /  FLIGHT READY"
 keys.Text="O Power On  /  V Cockpit  /  I Stores  /  [1-4] Systems  /  X Exit"
 actions:BindActionAtPriority("CockpitControls",control,false,8000,Enum.KeyCode.O,Enum.KeyCode.G,Enum.KeyCode.H,Enum.KeyCode.X,Enum.KeyCode.L,Enum.KeyCode.I,Enum.KeyCode.V,Enum.KeyCode.R,Enum.KeyCode.Space,Enum.KeyCode.LeftControl,Enum.KeyCode.Q,Enum.KeyCode.A,Enum.KeyCode.E,Enum.KeyCode.Left,Enum.KeyCode.Right,Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four)
 if pendingPower>os.clock() then power() end
 pendingPower=-1
 run:BindToRenderStep("Pilot",Enum.RenderPriority.Camera.Value+25,step)
end
local function watch(c)
 c:GetAttributeChangedSignal("Piloting"):Connect(function()
  if c:GetAttribute("Piloting") then start(c) elseif char==c then finish() if c:GetAttribute("CrewShip")~=nil then startCrew(c) end end
 end)
 c:GetAttributeChangedSignal("CrewShip"):Connect(function()
  if c:GetAttribute("CrewShip")~=nil and not c:GetAttribute("Piloting") then startCrew(c)
  elseif crewChar==c then endCrew() end
 end)
 start(c)
 if not c:GetAttribute("Piloting") and c:GetAttribute("CrewShip")~=nil then startCrew(c) end
end
pl.CharacterAdded:Connect(watch)
pl.CharacterRemoving:Connect(function() finish() endCrew() end)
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
 local pwrTxt=""
 local s18=data[18]
 if s18 and s18[9]~=nil then
  local e=math.floor(s18[9] or 0)
  local em=math.floor(s18[10] or 40)
  local g=s18[11] or 0
  local m=s18[12] or 0
  local ch=""
  for i=1,4 do
   if hasBit(m,i) then ch=ch..tostring(i) end
  end
  pwrTxt=string.format("  PWR %d/%d (+%d/s) [%s]",e,em,math.floor(g+.5),ch~="" and ch or "-")
 end
 local sysTxt=""
 if s18 and type(s18[14])=="table" then
  local s14=s18[14]
  local cab=s14[1] and "SEALED" or "VAC"
  local grv=s14[2] and "GRAV" or ""
  local amm=(s14[5] or 0)+(s14[6] or 0)>0 and string.format("AMMO %d",s14[4] or 0) or ""
  sysTxt="  "..cab..(grv~="" and ("/"..grv) or "")..(amm~="" and ("  "..amm) or "")
  local pw=s14[8]
  if s14[7]==false and type(pw)=="string" and pw~="" then
   if pw~=lastPipeWarn or now>=pipeWarnUntil+6 then
    pipeWarnText=pw
    pipeWarnUntil=now+3.0
    lastPipeWarn=pw
   end
  elseif s14[7]==true then
   lastPipeWarn=""
  end
 end
 local aDist=(data[1].Position-A_CENTER).Magnitude
 local aTxt=aDist<=1500 and string.format("  AETHERIA %d SU",math.round(aDist)) or ""
 local nearP,nearDist,nearAlt=nil,math.huge,0
 for _,p in P_LIST do
  local d=(data[1].Position-p.center).Magnitude
  if d<nearDist then nearDist=d nearP=p nearAlt=math.max(0,math.round(d-p.rad)) end
 end
 local pTxt=(nearP and nearDist<=1600) and string.format("  %s %d SU (ALT %d)",nearP.name,math.round(nearDist),nearAlt) or ""
 local gHint=now<gearHintUntil and ("  ["..gearHintText.."]") or ""
 info.Text=string.format("%s  %03d SU/s  CAB %d  ENG %d  GYRO %d%s%s%s%s%s%s",data[6],math.round(data[2].Magnitude),data[3],data[4],data[5],drills,pwrTxt,sysTxt,pTxt,aTxt,gHint)
 local near=data[16] and data[16]<=750
 if data[6]=="PLANET LANDED" then
  keys.Text="O Liftoff  /  X Exit Ship  /  V Cockpit  /  [1-4] Systems  /  LMB Drill  /  Hold R Return"
 else
  local pKey=(nearP and nearDist<=1600) and string.format("G Auto-Land %s",nearP.name) or "G Auto-Land"
  keys.Text=(data[17] and "O Land  /  " or "")..(near and string.format("BAY %02d %s L Gate  /  ",pl:GetAttribute("Bay") or 0,data[11] or "") or "").."Z/W Thrust  S Brake  A/Q/E Roll  [1-4] Systems  "..pKey.."  X Exit  LMB Drill  Hold R Return"
 end
end)
