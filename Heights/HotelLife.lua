local pl=game.Players.LocalPlayer
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local run=game:GetService("RunService")
local tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local base=V(0,1600,0)
local life={}
local hotel=false
local ready=false
local function sample(file,level,speed,loop)
 local s=Instance.new("Sound")
 s.SoundId="rbxasset://sounds/"..file s.Volume=level s.PlaybackSpeed=speed s.Looped=loop or false
 s.Parent=game:GetService("SoundService")
 if not loop then s:Play() Debris:AddItem(s,6) end
 return s
end
local server=run:IsServer()
local hum=not server and sample("action_falling.ogg",.065,.36,true)
local vent=not server and sample("action_falling.ogg",.032,.78,true)
local function tone(speed,vol)
 local s=sample("volume_slider.ogg",vol,speed)
 tween:Create(s,TweenInfo.new(.68),{Volume=0}):Play()
end
local sayVoice
function life.sound(key,data)
 if key=="Greeting" then sayVoice(data) return end
 if key=="Door" or key=="Cloth" then
  local s=sample("action_falling.ogg",.013,key=="Brew" and 1.65 or .95,true)
  local duration=key=="Brew" and 1.84 or .39
  tween:Create(s,TweenInfo.new(.12),{Volume=key=="Cloth" and .11 or .24}):Play()
  task.delay(duration,function()tween:Create(s,TweenInfo.new(.27),{Volume=0,PlaybackSpeed=.4}):Play() Debris:AddItem(s,.4)end)
  if key=="Door" then tone(.86,.13) end
 elseif key=="Step" then sample("action_jump_land.mp3",.16,.85)
 elseif key=="Cup" then tone(1.7,.12)
 elseif key=="Chime" then tone(.88,.16) task.delay(.19,function()tone(1.32,.13)end)
 elseif key=="Transit" then tone(.59,.22) sample("action_falling.ogg",.14,.6)
 end
end
local speech,output
local nextVoice=0
function sayVoice(line)
 if os.clock()<nextVoice then return end
 nextVoice=os.clock()+11
 task.spawn(function()
  pcall(function()
   if not speech then
    output=Instance.new("AudioDeviceOutput",workspace)
    speech=Instance.new("AudioTextToSpeech",workspace)
    local wire=Instance.new("Wire",speech) wire.SourceInstance=speech wire.TargetInstance=output
    speech.VoiceId="1" speech.AutoLocalize=false speech.Volume=.56
   end
   speech.Text=line speech:Play()
  end)
 end)
end
local function piece(m,sz,col,ball,neon)
 local p=Instance.new("Part")
 p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
 p.Size=sz p.Color=C(col) p.Material=neon and Enum.Material.Neon or Enum.Material.Metal
 if ball then p.Shape=Enum.PartType.Ball end
 p.Parent=m return p
end
local sipping=false
local function sip()
 if sipping or not hotel then return end
 sipping=true
 local m=Instance.new("Model",workspace) m.Name="Aster Coffee"
 local ceramic=piece(m,V(.75,.63,.63),"eee3cd")
 local coffee=piece(m,V(.025,.55,.55),"462b20")
 local trim=piece(m,V(.065,.64,.64),"c8884e")
 local glove=piece(m,V(.4,.42,.49),pl:GetAttribute("GloveColor") or "273442")
 local sleeve=piece(m,V(.48,.49,1.36),"bdc6c1")
 local grip={}
 for i=1,4 do grip[i]=piece(m,V(.23,.095,.15),"192433") end
 for _,p in {ceramic,coffee,trim} do p.Shape=Enum.PartType.Cylinder end
 local start=os.clock()
 run:BindToRenderStep("Aster Coffee",Enum.RenderPriority.Camera.Value+18,function()
  local t=os.clock()-start
  if t>2.65 or not hotel or not ready then
   run:UnbindFromRenderStep("Aster Coffee") m:Destroy() sipping=false return
  end
  local h=math.sin(math.pi*math.clamp(t/2.65,0,1))
  local frame=workspace.CurrentCamera.CFrame*F(.9-.84*h,-1.84+1.49*h,-1.9+1.16*h)*A(.79*h,0,-.08)
  ceramic.CFrame=frame*A(0,0,math.pi/2)
  coffee.CFrame=frame*F(0,.378,0)*A(0,0,math.pi/2)
  trim.CFrame=frame*F(0,.26,0)*A(0,0,math.pi/2)
  glove.CFrame=frame*F(.41,-.09,.1)
  sleeve.CFrame=frame*F(.67,-.29,.72)*A(.29,.32,0)
  for i,p in grip do p.CFrame=frame*F(.22,.15-i*.106,.27)*A(0,.41,0) end
 end)
end
local mix
if not server then task.spawn(function()mix=require(script.Parent:WaitForChild("Acoustics"))end) end
local residents={}
local staff=server and Instance.new("Folder")
if server then staff.Name="Hotel staff" staff:SetAttribute("Epoch",workspace:GetServerTimeNow()) end
local function clock()return workspace:GetServerTimeNow()-staff:GetAttribute("Epoch") end
local greetings=setmetatable({},{__mode="k"})
local function agent(name,role,x,z,dx,dz,coat,lines)
 local m=server and Instance.new("Model") or staff:WaitForChild(name)
 local index=0
 local function rig(_,sz,col,ball,neon)
  index+=1
  local id="Link"..index
  if not server then return m:WaitForChild(id) end
  local p=piece(m,sz,col,ball,neon) p.Name=id
  return p
 end
 if server then m.Name=name m.ModelStreamingMode=Enum.ModelStreamingMode.Persistent end
 local dark="182332"
 local body=rig(m,V(1.58,1.77,.91),coat)
 local belt=rig(m,V(1.56,.31,.94),dark)
 local chest=rig(m,V(1.24,.54,.17),"b8c5c6")
 local badge=rig(m,V(.42,.12,.08),"ffb36c",false,true)
 local collar=rig(m,V(1.28,.25,1.14),dark,true)
 local head=rig(m,V(1.32,1.4,1.38),coat,true)
 local visor=rig(m,V(1.27,.83,.94),"112330",true)
 local eyes=rig(m,V(.72,.074,.06),"8ce3ed",false,true)
 local pack=rig(m,V(1.29,1.44,.48),"465060")
 local antL=rig(m,V(.09,1.15,.09),"c97941")
 local antR=rig(m,V(.09,.92,.09),"b8c5c6")
 local antTipL=rig(m,V(.22,.22,.22),"8ce3ed",true,true)
 local antTipR=rig(m,V(.2,.2,.2),"ffb36c",true,true)
 local auxArm=rig(m,V(.26,1.15,.26),"c97941")
 local auxTip=rig(m,V(.3,.3,.3),"8ce3ed",true,true)
 local limbs={}
 for j=1,2 do
  limbs[j]={rig(m,V(.57,1.02,.64),dark),rig(m,V(.52,.96,.53),coat),rig(m,V(.59,.36,.91),dark),rig(m,V(.53,1.04,.59),coat),rig(m,V(.46,.93,.48),dark),rig(m,V(.48,.49,.5),dark,true)}
 end
 local foot=-1
 local n=0
 local last=setmetatable({},{__mode="k"})
 local function talk(player,line,root,now,phase)
  last[player]=now greetings[player]=now+14
  m:SetAttribute("Phase",phase) m:SetAttribute("Resume",now+4)
  m:SetAttribute("Focus",root.Position)
  game.ReplicatedStorage.AsterSignal:FireClient(player,name.."   •   "..line,"Greeting",line)
 end
 local function phaseAt(now)
  local resume=m:GetAttribute("Resume") or 0
  return (m:GetAttribute("Phase") or 0)+math.max(0,now-resume),resume
 end
 if server then
  m.PrimaryPart=body m.Parent=staff
  local q=Instance.new("ProximityPrompt",body) q.MaxActivationDistance=7 q.HoldDuration=.16 q.RequiresLineOfSight=false
  q.ObjectText=name.."  /  "..role q.ActionText="Talk"
  q.Triggered:Connect(function(player)
   local root=player.Character and player.Character.PrimaryPart
   local now=clock()
   if not root or (root.Position-body.Position).Magnitude>8 or now-(last[player] or -90)<1 then return end
   n=n%#lines+1 talk(player,lines[n],root,now,phaseAt(now))
  end)
 end
 local joints={}
 table.insert(residents,function(root)
  local now=clock()
  local phase,untilTime=phaseAt(now)
  local amount=math.sin(phase*.32)
  local v=base+V(x+dx*amount,12,z+dz*amount)
  local dist=0
  if server and now>=untilTime then
   for _,player in game.Players:GetPlayers() do
    local c=player.Character
    local p=c and c.PrimaryPart
    if p and c:GetAttribute("CheckedIn") and (p.Position-v).Magnitude<6.4 and now-(last[player] or -90)>36 and now>(greetings[player] or 0) then
     talk(player,"Hello! "..lines[1],p,now,phase)
     untilTime=now+4 break
    end
   end
  elseif not server then
   dist=(root.Position-v).Magnitude
   if dist>180 then return end
  end
  local dir=V(dx,0,dz)*math.cos(phase*.32)
  local focus=m:GetAttribute("Focus")
  if focus and now<untilTime then dir=(focus-v)*V(1,0,1) end
  if dir.Magnitude<.01 then dir=V(1,0,0) end
  local stride=(dx==0 and dz==0 or now<untilTime) and 0 or math.sin(phase*5.7)*math.abs(math.cos(phase*.32))*.54
  local beat=math.floor(phase*5.7/math.pi)
  if beat~=foot and mix and ready and dist<22 and now>untilTime and (dx~=0 or dz~=0) then
   mix.voice(body,"step",.082,1.22+.16*(beat%2),.16,22)
  end
  foot=beat
  local cf=CFrame.lookAt(v,v+dir)
  local frame=cf*F(0,3.01+.12*math.abs(stride)+.018*math.sin(phase*2),0)
  body.CFrame=frame
  local function pose(p,offset)
   local joint=joints[p]
   if not joint then
    if server then
     p.Anchored=false p.Massless=true
     joint=Instance.new("Weld") joint.Name="Pose" joint.Part0=body joint.Part1=p joint.Parent=p
    else joint=p:WaitForChild("Pose") end
    joints[p]=joint
   end
   joint.C0=offset
  end
  pose(belt,F(0,-.8,0)) pose(chest,F(0,.35,-.48))
  pose(badge,F(.26,.41,-.59)) pose(pack,F(0,0,.62))
  pose(collar,F(0,.92,0))
  local headPose=F(0,1.56,0)*A(now<untilTime and .08*math.sin(now*6) or 0,0,0)
  pose(head,headPose) pose(visor,headPose*F(0,.03,-.33)) pose(eyes,headPose*F(0,.04,-.81))
  local talkBoost=now<untilTime and 2.2 or 1
  local wL=math.sin(now*5.2+x)*.28*talkBoost
  local wR=math.cos(now*6.4+z)*.32*talkBoost
  pose(antL,headPose*F(-.42,.62,.1)*A(wL*.6,0,.22+wL)*F(0,.55,0))
  pose(antTipL,headPose*F(-.42,.62,.1)*A(wL*.6,0,.22+wL)*F(0,1.16,0))
  pose(antR,headPose*F(.42,.58,.1)*A(wR*.6,0,-.22+wR)*F(0,.46,0))
  pose(antTipR,headPose*F(.42,.58,.1)*A(wR*.6,0,-.22+wR)*F(0,.96,0))
  local auxSwing=(now<untilTime and (1.1+math.sin(now*9.5)*.65) or (.45+math.sin(now*3.4+x)*.28))
  pose(auxArm,F(.78,.65,.45)*A(auxSwing,.35,.48+math.sin(now*6)*.22)*F(0,-.52,0))
  pose(auxTip,F(.78,.65,.45)*A(auxSwing,.35,.48+math.sin(now*6)*.22)*F(0,-1.14,0))
  if mix and ready and dist<20 and now<untilTime and beat~=foot then
   mix.voice(body,"click",.14,1.65,.14,20)
   mix.voice(body,"tone",.11,2.2,.12,20)
  end
  for j,parts in limbs do
   local side=2*j-3 local angle=stride*side
   local hip=F(side*.396,-.82,0)*A(angle,0,0)
   pose(parts[1],hip*F(0,-.48,0))
   local knee=hip*F(0,-.96,0)*A(-math.max(0,angle)*.77,0,0)
   pose(parts[2],knee*F(0,-.45,0)) pose(parts[3],knee*F(0,-.9,-.15))
   local wave=now<untilTime and j==2
   local shoulder=F(side*1,.62,0)*A(-angle,0,side*(wave and 1 or .12))
   pose(parts[4],shoulder*F(0,-.46,0))
   local elbow=shoulder*F(0,-.93,0)*A(.21,0,wave and 1.93+.26*math.sin(now*8) or 0)
   pose(parts[5],elbow*F(0,-.4,0)) pose(parts[6],elbow*F(0,-.94,0))
  end
 end)
end
local function bindStaff()
 if not server then staff=workspace:WaitForChild("Hotel staff") end
 agent("Nell","Concierge",-11,32,0,0,"bc875e",{"Welcome to Aster Hotel.","Your room stays reserved until you leave.","The glass elevator is at the east end of the corridor."})
 agent("Sol","Barista",-33,31,0,7,"e8d9bd",{"Fresh coffee, right this way.","The machines are by the windows. Help yourself!","My favorite? Alba, no sugar."})
 agent("Ivo","Maintenance",6,45,0,8,"c97941",{"Good to see you.","Take the elevator to the roof garden for a view of the skyline."})
 agent("Mina","Astronomer",41,23,9,0,"648592",{"Looking for the freighters?","Try the telescope beside the traffic board."})
 agent("Elio","Housekeeping",0,63,18,0,"5c9593",{"The lobby is on level one.","Follow the signs for the elevator."})
end
if server then
 bindStaff()
 local function update()for _,step in residents do step() end end
 update()
 staff.Parent=workspace
 local budget=0
 run.Heartbeat:Connect(function(dt)
  budget+=dt
  if budget<.125 then return end
  budget=0 update()
 end)
 return life
end
-- A slow character stream must never block the wake sequence.
task.spawn(bindStaff)
function life.active(on)
 if on==hotel then return end
 hotel=on
 if on then hum:Play() vent:Play() else hum:Stop() vent:Stop() end
end
function life.init(caption)
 life.caption=caption
 local last=0
 run.Heartbeat:Connect(function(dt)
  local root=pl.Character and pl.Character.PrimaryPart
  if not root then return end
  for _,step in residents do step(root) end
  if not hotel or not ready then return end
  local p=root.Position-base
  vent.Volume=.023+.067*math.clamp(1-math.abs(p.Z-10)/35,0,1)
  if os.clock()>last and math.abs(p.X)<70 and p.Z<31 and p.Z> -125 then
   last=os.clock()+14
   local pass=sample("action_falling.ogg",.01,.68,true)
   tween:Create(pass,TweenInfo.new(1.45),{Volume=.14,PlaybackSpeed=1.02}):Play()
   task.delay(1.5,function()tween:Create(pass,TweenInfo.new(2.4),{Volume=0,PlaybackSpeed=.46}):Play() Debris:AddItem(pass,2.6) end)
  end
 end)
end
function life.ready(value)ready=value end
function life.drinking()return sipping end
function life.cup() sip() end
return life
