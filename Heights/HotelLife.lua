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
local hum=sample("action_falling.ogg",.065,.36,true)
local vent=sample("action_falling.ogg",.032,.78,true)
local function tone(speed,vol)
 local s=sample("volume_slider.ogg",vol,speed)
 tween:Create(s,TweenInfo.new(.68),{Volume=0}):Play()
end
function life.sound(key)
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
local function sayVoice(line)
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
task.spawn(function()mix=require(script.Parent:WaitForChild("Acoustics"))end)
local residents={}
local function agent(name,role,x,z,dx,dz,coat,lines)
 local m=Instance.new("Model") m.Name=name
 local dark="182332"
 local body=piece(m,V(1.58,1.77,.91),coat)
 local belt=piece(m,V(1.56,.31,.94),dark)
 local chest=piece(m,V(1.24,.54,.17),"b8c5c6")
 local badge=piece(m,V(.42,.12,.08),"ffb36c",false,true)
 local collar=piece(m,V(1.28,.25,1.14),dark,true)
 local head=piece(m,V(1.32,1.4,1.38),coat,true)
 local visor=piece(m,V(1.27,.83,.94),"112330",true)
 local eyes=piece(m,V(.72,.074,.06),"8ce3ed",false,true)
 local pack=piece(m,V(1.29,1.44,.48),"465060")
 local limbs={}
 for j=1,2 do
  limbs[j]={piece(m,V(.57,1.02,.64),dark),piece(m,V(.52,.96,.53),coat),piece(m,V(.59,.36,.91),dark),piece(m,V(.53,1.04,.59),coat),piece(m,V(.46,.93,.48),dark),piece(m,V(.48,.49,.5),dark,true)}
 end
 local q=Instance.new("ProximityPrompt",body) q.MaxActivationDistance=7 q.HoldDuration=.16 q.RequiresLineOfSight=false
 q.ObjectText=name.."  /  "..role q.ActionText="Talk"
 local foot=-1
 local n=0 local untilTime=0 local last=-90 local phase=0
 local function talk(line)
  untilTime=os.clock()+4 last=os.clock()
  life.caption(name.."   •   "..line)
  sayVoice(line)
 end
 q.Triggered:Connect(function()
  if not ready or not hotel then return end
  n=n%#lines+1 talk(lines[n])
 end)
 table.insert(residents,function(dt,root)
  if not hotel then m.Parent=nil return end
  m.Parent=workspace
  local now=os.clock()
  if now>untilTime then phase+=dt end
  local amount=math.sin(phase*.32)
  local v=base+V(x+dx*amount,12,z+dz*amount)
  local dist=(root.Position-v).Magnitude
  if ready and dist<6.4 and now-last>36 and now>life.nextHello then
   life.nextHello=now+14 talk("Hello! "..lines[1])
  end
  local dir=V(dx,0,dz)*math.cos(phase*.32)
  if dist<9 then dir=(root.Position-v)*V(1,0,1) end
  if dir.Magnitude<.01 then dir=V(1,0,0) end
  local stride=(dx==0 and dz==0 or now<untilTime) and 0 or math.sin(phase*5.7)*math.abs(math.cos(phase*.32))*.54
  local beat=math.floor(phase*5.7/math.pi)
  if beat~=foot and mix and ready and dist<22 and now>untilTime and (dx~=0 or dz~=0) then
   mix.voice(body,"step",.082,1.22+.16*(beat%2),.16,22)
  end
  foot=beat
  local cf=CFrame.lookAt(v,v+dir)
  local frame=cf*F(0,3.01+.12*math.abs(stride)+.018*math.sin(phase*2),0)
  body.CFrame=frame belt.CFrame=frame*F(0,-.8,0) chest.CFrame=frame*F(0,.35,-.48)
  badge.CFrame=frame*F(.26,.41,-.59) pack.CFrame=frame*F(0,0,.62)
  collar.CFrame=frame*F(0,.92,0)
  head.CFrame=frame*F(0,1.56,0)*A(now<untilTime and .08*math.sin(now*6) or 0,0,0)
  visor.CFrame=head.CFrame*F(0,.03,-.33) eyes.CFrame=head.CFrame*F(0,.04,-.81)
  for j,parts in limbs do
   local side=2*j-3 local angle=stride*side
   local hip=frame*F(side*.396,-.82,0)*A(angle,0,0)
   parts[1].CFrame=hip*F(0,-.48,0)
   local knee=hip*F(0,-.96,0)*A(-math.max(0,angle)*.77,0,0)
   parts[2].CFrame=knee*F(0,-.45,0) parts[3].CFrame=knee*F(0,-.9,-.15)
   local wave=now<untilTime and j==2
   local shoulder=frame*F(side*1,.62,0)*A(-angle,0,side*(wave and 1 or .12))
   parts[4].CFrame=shoulder*F(0,-.46,0)
   local elbow=shoulder*F(0,-.93,0)*A(.21,0,wave and 1.93+.26*math.sin(now*8) or 0)
   parts[5].CFrame=elbow*F(0,-.4,0) parts[6].CFrame=elbow*F(0,-.94,0)
  end
 end)
end
life.nextHello=0
agent("Nell","Concierge",-11,32,0,0,"bc875e",{"Welcome to Aster Hotel.","Your room stays reserved until you leave.","The glass elevator is at the east end of the corridor."})
agent("Sol","Barista",-33,31,0,7,"e8d9bd",{"Fresh coffee, right this way.","The machines are by the windows. Help yourself!","My favorite? Alba, no sugar."})
agent("Ivo","Maintenance",6,45,0,8,"c97941",{"Good to see you.","Take the elevator to the roof garden for a view of the skyline."})
agent("Mina","Astronomer",41,23,9,0,"648592",{"Looking for the freighters?","Try the telescope beside the traffic board."})
agent("Elio","Housekeeping",0,63,18,0,"5c9593",{"The lobby is on level one.","Follow the signs for the elevator."})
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
  for _,step in residents do step(math.min(dt,.07),root) end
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
