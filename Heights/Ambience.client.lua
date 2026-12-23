local A=require(script.Parent:WaitForChild("Acoustics"))
local play=A.voice
local run=game:GetService("RunService")
local pl=game.Players.LocalPlayer
local signal=game.ReplicatedStorage:WaitForChild("AsterSignal")
local function later(t,part,key,level,speed,duration)
 task.delay(t,function()play(part,key,level,speed,duration)end)
end
task.spawn(function()
 local hotel=(workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Aster Hotel")
 local function connect(a)
  if a.Name~="EspressoHead" then return end
  a:GetAttributeChangedSignal("Extraction"):Connect(function()
   play(a,"click",.17,1.51,.19)
   play(a,"step",.13,.53,.74)
   later(.37,a,"air",.21,1.45,1.37)
   later(.72,a,"swim",.12,1.53,.92)
   later(1.34,a,"splash",.074,1.63,.43)
   later(1.7,a,"air",.15,2.1,.42)
   later(2.12,a,"tone",.11,1.45,.29)
  end)
 end
 hotel.DescendantAdded:Connect(connect)
 for _,p in hotel:GetDescendants() do connect(p) end
end)
task.spawn(function()
 local street=workspace:WaitForChild("Night shift")
 local walkers={}
 local function track(a)
  if a.Name:sub(1,6)=="Servo_" then walkers[a]={y=0,rising=false,last=0} end
 end
 street.DescendantAdded:Connect(function(a)task.defer(track,a)end)
 for _,p in street:GetDescendants() do track(p)end
 while task.wait(.052) do
  local ear=workspace.CurrentCamera.CFrame.Position
  local now=os.clock()
  for a,state in walkers do
   if not a.Parent then walkers[a]=nil continue end
   if (ear-a.Position).Magnitude>24 then continue end
   local y=a.Position.Y
   if a.Name=="Servo_garden" then
    if now-state.last>2.7 then play(a,"swim",.055,1.75,1,18) state.last=now end
   elseif y~=state.y then
    if state.rising and y<state.y and now-state.last>.26 then
     play(a,"thud",.103,1.47,.19,21)
     play(a,"click",.046,2.08,.12,18)
     if a.Name=="Servo_sweep" then play(a,"air",.048,1.8,.29,18) end
     state.last=now
    end
    state.rising=y>state.y state.y=y
   end
  end
 end
end)
task.spawn(function()
 local line=(workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Aster T1")
 local car=line:WaitForChild("Meridian")
 while not car.PrimaryPart or not line:GetAttribute("Epoch") do task.wait() end
 local T=require(game.ReplicatedStorage:WaitForChild("LineT1"))
 local function sounds(body,id)
 while not body.PrimaryPart do task.wait() end
 local p=body.PrimaryPart
 local motor=play(p,"air",0,.44,nil,112)
 local last
 local vents={}
 for _,s in {-1,1} do
  local nozzle=Instance.new("Attachment",p) nozzle.Position=Vector3.new(5.9,.7,6*s)
  local jet=Instance.new("ParticleEmitter",nozzle)
  jet.Texture="rbxasset://textures/particles/smoke_main.dds" jet.Rate=0 jet.Lifetime=NumberRange.new(.44,.9)
  jet.Speed=NumberRange.new(2,5) jet.SpreadAngle=Vector2.new(25,25)
  jet.Transparency=NumberSequence.new(.69,1) jet.Size=NumberSequence.new(.27,2.2)
  jet.Acceleration=Vector3.new(2,3,0) table.insert(vents,jet)
 end
 while task.wait(.06) do
  local _,t=T.travel(workspace:GetServerTimeNow()-line:GetAttribute("Epoch"),id,line:GetAttribute("Trains")==1)
  local speed=math.max(0,math.sin(math.pi*(t-T.dwell)/(T.period-T.dwell)))
  motor.Volume=.024+.18*speed motor.PlaybackSpeed=.38+speed*.79
  if last then
   if t<last then
    A.steam(p) for _,v in vents do v:Emit(13) end
    later(.1,p,"tone",.23,.85,.39) later(.37,p,"tone",.2,1.2,.57)
    later(1,p,"thud",.28,.75,.33)
   elseif last<T.dwell-1.1 and t>=T.dwell-1.1 then
    play(p,"air",.17,1.23,.96,60) later(.78,p,"thud",.24,.61,.41)
   elseif last<T.dwell-2.3 and t>=T.dwell-2.3 then
    play(p,"tone",.19,1.21,.27) later(.35,p,"tone",.2,1.21,.3)
   elseif last<T.period-1.3 and t>=T.period-1.3 then play(p,"air",.15,2.3,1.3,70) end
  end
  last=t
 end
 end
 for id=1,line:GetAttribute("Trains") or 1 do
  task.spawn(sounds,id==1 and car or line:WaitForChild("Meridian "..id),id)
 end
end)
local drive=play(nil,"air",0,.37,nil)
local since=0
local active=false
local damage=100
signal.OnClientEvent:Connect(function(_,key,data)
 if key=="Flight" then
  since=os.clock()
  if not active then
   active=true damage=100
   play(nil,"bang",.17,.54,1.33) play(nil,"air",.23,1.68,.74)
   later(.73,nil,"thud",.26,.62,.44)
  end
  local n=math.min(1,data[2].Magnitude/210)
  local input=game:GetService("UserInputService")
  local gas=input:IsKeyDown(Enum.KeyCode.Z) or input:IsKeyDown(Enum.KeyCode.W) or data[6]=="LAUNCH"
  drive.Volume=data[4]>0 and (.04+.07*n+(gas and .16 or 0)) or 0
  drive.PlaybackSpeed=.28+n*.57+(gas and .24 or 0)
  if data[7]<damage then
   play(nil,"bang",.26,data[7]==0 and .69 or 1.53,.9)
   play(nil,"thud",.32,.82,.39)
  end
  damage=data[7]
 elseif key=="Transfer" then
  A.steam() later(1.1,nil,"air",.135,.51,3.8) later(4.86,nil,"thud",.18,.71,.3)
 elseif key=="Door" then play(nil,"click",.09,1.31,.26) end
end)
run.Heartbeat:Connect(function()
 if active and os.clock()-since>.4 then
  active=false drive.Volume=0 A.steam() later(.38,nil,"click",.19,.84,.38)
 end
end)
