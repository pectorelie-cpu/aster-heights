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
 if key=="Door" or key=="Cloth" or key=="Brew" then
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

-- Luxury porcelain/brass/obsidian material palettes per droid role.
local PALETTES={
 Nell={trim="f0e6d2",metal="d4af6a",obs="181c24",glow="ffd082",aux="tray"},
 Sol={trim="c8884e",metal="d9b36c",obs="1c1917",glow="ffb36c",aux="espresso"},
 Ivo={trim="dce1e3",metal="e3b261",obs="171d26",glow="7ce8ff",aux="scanner"},
 Mina={trim="e8eaed",metal="c8b078",obs="121a24",glow="8ce3ed",aux="astrolabe"},
 Elio={trim="ebe7dd",metal="d0ad68",obs="162022",glow="9cf0dc",aux="tablet"},
}

local function buildPart(m,name,sz,col,mat,shape,trans)
 local p=Instance.new("Part")
 p.Name=name
 p.Anchored=false
 p.Massless=true
 p.CanCollide=false
 p.CanTouch=false
 p.CanQuery=false
 p.CastShadow=false
 p.Size=sz
 p.Color=C(col)
 p.Material=mat or Enum.Material.SmoothPlastic
 if shape then p.Shape=shape end
 if trans then p.Transparency=trans end
 p.Parent=m
 return p
end

local function makeWeld(name,p0,p1,c0,parent)
 local w=Instance.new("Weld")
 w.Name=name
 w.Part0=p0
 w.Part1=p1
 w.C0=c0
 w.Parent=parent or p1
 return w
end

local function buildDroidRig(m,name,coat,initFrame)
 local pal=PALETTES[name] or PALETTES.Nell
 local porcelain=Enum.Material.SmoothPlastic
 local metal=Enum.Material.Metal
 local neon=Enum.Material.Neon
 local trim,brass,obs,glow=pal.trim,pal.metal,pal.obs,pal.glow

 -- Server/prompt invisible anchor + decoupled anchored visual root (eliminates ALL 8 Hz snaps).
 local body=buildPart(m,"Body",V(1.5,1.8,1.0),obs,porcelain,nil,1)
 body.Anchored=true
 body.Massless=false
 body.CFrame=initFrame

 local chassis=buildPart(m,"Chassis",V(1.36,1.56,.88),obs,porcelain,nil,1)
 chassis.Anchored=true
 chassis.CFrame=initFrame
 local chassisWeld=makeWeld("ChassisWeld",body,chassis,F(),body)
 chassisWeld.Enabled=false

 local segCF={[chassis]=initFrame}
 local function seg(segName,parentSeg,c0,sz,col,mat,shape)
  local p=buildPart(m,segName,sz,col,mat,shape)
  local cf=segCF[parentSeg]*c0
  p.CFrame=cf
  segCF[p]=cf
  makeWeld("Pose",parentSeg,p,c0,p)
  return p
 end
 local function deco(parentSeg,offset,sz,col,mat,shape,trans)
  local p=buildPart(m,"Trim",sz,col,mat,shape,trans)
  p.CFrame=segCF[parentSeg]*offset
  local wc=Instance.new("WeldConstraint")
  wc.Part0=parentSeg
  wc.Part1=p
  wc.Parent=p
  return p
 end

 local ball=Enum.PartType.Ball
 local cyl=Enum.PartType.Cylinder
 local rotZ=A(0,0,math.pi/2)

 -- Sculpted luxury torso carapace, collar, medallion, waist pistons, hip chassis & rear power-pack (15 deco parts).
 deco(chassis,F(0,.44,-.02)*A(-.04,0,0),V(1.58,.96,.88),coat,porcelain,ball) -- upper chest carapace
 deco(chassis,F(0,.42,-.38)*A(-.05,0,0),V(.52,.78,.22),obs,metal) -- sternum recessed band
 deco(chassis,F(0,-.08,.02),V(1.16,.76,.74),trim,porcelain,ball) -- lower tapered ribcage
 deco(chassis,F(0,.88,-.01)*rotZ,V(.18,1.06,1.06),brass,metal,cyl) -- collar ring
 deco(chassis,F(0,1.04,0)*rotZ,V(.38,.48,.48),obs,metal,cyl) -- neck column
 deco(chassis,F(.32,.52,-.44)*A(0,-.18,0)*A(0,math.pi/2,0),V(.09,.28,.28),brass,metal,cyl) -- lapel medallion ring
 deco(chassis,F(.32,.52,-.48)*A(0,-.18,0)*A(0,math.pi/2,0),V(.06,.16,.16),glow,neon,cyl) -- medallion glow core
 deco(chassis,F(-.28,-.46,.02)*A(0,0,.18)*rotZ,V(.54,.12,.12),brass,metal,cyl) -- waist piston L
 deco(chassis,F(.28,-.46,.02)*A(0,0,-.18)*rotZ,V(.54,.12,.12),brass,metal,cyl) -- waist piston R
 deco(chassis,F(0,-.72,0),V(1.26,.46,.82),obs,metal,ball) -- hip / pelvis chassis
 deco(chassis,F(0,-.72,-.32)*A(.08,0,0),V(.68,.38,.26),coat,porcelain) -- front pelvis apron
 deco(chassis,F(0,.34,.52)*A(.06,0,0),V(1.06,1.16,.44),coat,porcelain) -- rear luxury power-pack
 deco(chassis,F(-.31,.38,.74),V(.14,.86,.1),obs,metal) -- vent fin L
 deco(chassis,F(.31,.38,.74),V(.14,.86,.1),obs,metal) -- vent fin R
 deco(chassis,F(0,.36,.75),V(.1,.74,.06),glow,neon) -- power-pack glowing status strip

 -- Curved domed protocol-droid head + face visor + brow + dual optics + vocoder + cheek comms (1 + 7 deco parts).
 local headC0=F(0,1.62,0)
 local head=seg("Head",chassis,headC0,V(1.16,1.3,1.22),coat,porcelain,ball)
 deco(head,F(0,.02,-.32),V(1.04,.8,.82),obs,metal,ball) -- recessed face visor mask
 deco(head,F(0,.28,-.48)*A(.18,0,0),V(.98,.12,.34),brass,metal) -- brow ridge
 deco(head,F(-.22,.1,-.69),V(.2,.11,.12),glow,neon,ball) -- optic lens L
 deco(head,F(.22,.1,-.69),V(.2,.11,.12),glow,neon,ball) -- optic lens R
 deco(head,F(0,-.26,-.56)*A(-.2,0,0),V(.38,.12,.14),brass,metal) -- chin vocoder grille
 deco(head,F(-.59,-.02,-.02),V(.14,.32,.32),brass,metal,cyl) -- cheek comm L
 deco(head,F(.59,-.02,-.02),V(.14,.32,.32),brass,metal,cyl) -- cheek comm R

 -- Twin oscillating antennas (2 roots + 2 glowing tips).
 local antLC0=F(-.42,.54,.08)*A(0,0,.2)
 local antL=seg("AntL",head,antLC0,V(.06,.98,.06),brass,metal)
 deco(antL,F(0,.52,0),V(.17,.17,.17),glow,neon,ball)

 local antRC0=F(.42,.51,.08)*A(0,0,-.2)
 local antR=seg("AntR",head,antRC0,V(.06,.82,.06),trim,metal)
 deco(antR,F(0,.44,0),V(.15,.15,.15),glow,neon,ball)

 -- 2-segment articulated arms (shoulder ball + cowl pauldron + bicep + elbow ball + forearm + hand) x2 (12 parts).
 for j=1,2 do
  local side=2*j-3
  local suf=j==1 and "L" or "R"
  local uC0=F(side*.96,.62,0)*A(0,0,side*.12)
  local uArm=seg("UpperArm"..suf,chassis,uC0,V(.42,.42,.42),obs,metal,ball) -- shoulder ball
  deco(uArm,F(side*.11,.16,0)*A(0,0,-side*.38),V(.62,.28,.66),coat,porcelain,ball) -- sculpted shoulder cowl pauldron
  deco(uArm,F(0,-.46,0)*rotZ,V(.74,.32,.32),trim,porcelain,cyl) -- bicep tube

  local fC0=F(0,-.92,0)*A(.22,0,0)
  local fArm=seg("Forearm"..suf,uArm,fC0,V(.3,.3,.3),brass,metal,ball) -- elbow ball
  deco(fArm,F(0,-.42,0)*rotZ,V(.7,.3,.34),coat,porcelain,cyl) -- armored forearm gauntlet
  deco(fArm,F(0,-.84,-.04),V(.28,.34,.36),obs,metal,ball) -- sculpted hand
 end

 -- 2-segment articulated legs (hip ball + thigh + knee ball + tapered shin + boot + brass toe accent) x2 (12 parts).
 for j=1,2 do
  local side=2*j-3
  local suf=j==1 and "L" or "R"
  local tC0=F(side*.36,-.82,0)
  local thigh=seg("Thigh"..suf,chassis,tC0,V(.42,.42,.42),obs,metal,ball) -- hip ball
  deco(thigh,F(0,-.5,0)*rotZ,V(.86,.42,.46),coat,porcelain,cyl) -- sculpted thigh shell

  local sC0=F(0,-1.02,0)
  local shin=seg("Shin"..suf,thigh,sC0,V(.32,.32,.32),brass,metal,ball) -- knee ball
  deco(shin,F(0,-.46,0)*rotZ,V(.82,.34,.38),coat,porcelain,cyl) -- tapered shin greave
  deco(shin,F(0,-1.02,-.08),V(.38,.3,.68),obs,metal,ball) -- rounded boot
  deco(shin,F(0,-1.05,-.32),V(.34,.18,.26),brass,metal,ball) -- brass toe accent
 end

 return body
end

local function agent(name,role,x,z,dx,dz,coat,lines)
 local m=server and Instance.new("Model") or staff:WaitForChild(name)
 local startV=base+V(x,12,z)
 local startDir=(dx~=0 or dz~=0) and V(dx,0,dz) or V(1,0,0)
 local startFrame=CFrame.lookAt(startV,startV+startDir)*F(0,3.04,0)
 local body,chassis
 local chassisWeld,wHead,wAntL,wAntR,wThighL,wThighR,wShinL,wShinR,wArmL,wArmR,wForeL,wForeR
 if server then
  m.Name=name
  m.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
  body=buildDroidRig(m,name,coat,startFrame)
  m.PrimaryPart=body
  m.Parent=staff
  local q=Instance.new("ProximityPrompt",body)
  q.MaxActivationDistance=7
  q.HoldDuration=.16
  q.RequiresLineOfSight=false
  q.ObjectText=name.."  /  "..role
  q.ActionText="Talk"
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
  q.Triggered:Connect(function(player)
   local root=player.Character and player.Character.PrimaryPart
   local now=clock()
   if not root or (root.Position-body.Position).Magnitude>8 or now-(last[player] or -90)<1 then return end
   n=n%#lines+1 talk(player,lines[n],root,now,phaseAt(now))
  end)
  table.insert(residents,function()
   local now=clock()
   local phase,untilTime=phaseAt(now)
   local amount=math.sin(phase*.32)
   local v=base+V(x+dx*amount,12,z+dz*amount)
   if now>=untilTime then
    for _,player in game.Players:GetPlayers() do
     local c=player.Character
     local p=c and c.PrimaryPart
     if p and c:GetAttribute("CheckedIn") and (p.Position-v).Magnitude<6.4 and now-(last[player] or -90)>36 and now>(greetings[player] or 0) then
      talk(player,"Hello! "..lines[1],p,now,phase)
      untilTime=now+4 break
     end
    end
   end
   local dir=V(dx,0,dz)*math.cos(phase*.32)
   local focus=m:GetAttribute("Focus")
   if focus and now<untilTime then dir=(focus-v)*V(1,0,1) end
   if dir.Magnitude<.01 then dir=V(1,0,0) end
   local cf=CFrame.lookAt(v,v+dir)
   -- Server ONLY updates invisible body.CFrame (ProximityPrompt carrier) at 4 Hz; zero welded sub-parts move!
   body.CFrame=cf*F(0,3.04,0)
  end)
  return
 end

 -- Client: decouple chassis from server body and drive all joints smoothly at 60/120 FPS.
 body=m:WaitForChild("Body")
 chassis=m:WaitForChild("Chassis")
 chassisWeld=body:WaitForChild("ChassisWeld")
 chassis.Anchored=true
 chassisWeld.Enabled=false
 local function getWeld(segName)
  local s=m:WaitForChild(segName)
  return s and s:WaitForChild("Pose")
 end
 wHead=getWeld("Head")
 wAntL=getWeld("AntL")
 wAntR=getWeld("AntR")
 wThighL=getWeld("ThighL")
 wThighR=getWeld("ThighR")
 wShinL=getWeld("ShinL")
 wShinR=getWeld("ShinR")
 wArmL=getWeld("UpperArmL")
 wArmR=getWeld("UpperArmR")
 wForeL=getWeld("ForearmL")
 wForeR=getWeld("ForearmR")

 local foot=-1
 local talkBeat=-1
 local seed=x*.17+z*.23
 local smoothYaw=math.atan2(-startDir.X,-startDir.Z)
 local smoothYawVel=0
 local talkMix=0
 local walkAmp=0
 local gaitPhase=seed
 local patrolAmp=math.sqrt(dx*dx+dz*dz)
 local isPatrol=patrolAmp>.001

 table.insert(residents,function(root,dt)
  dt=math.min(dt or (1/60),.1)
  local now=clock()
  local resume=m:GetAttribute("Resume") or 0
  local phase=(m:GetAttribute("Phase") or 0)+math.max(0,now-resume)
  local untilTime=resume
  local amount=math.sin(phase*.32)
  local v=base+V(x+dx*amount,12,z+dz*amount)
  local dist=(root.Position-v).Magnitude
  if dist>=190 then return end

  local talking=now<untilTime
  local targetTalk=talking and 1 or 0
  talkMix+=(targetTalk-talkMix)*(1-math.exp(-dt*7.5))

  local dir=V(dx,0,dz)*math.cos(phase*.32)
  local focus=m:GetAttribute("Focus")
  if focus and talking then dir=(focus-v)*V(1,0,1) end
  if dir.Magnitude<.01 then dir=V(1,0,0) end
  local targetYaw=math.atan2(-dir.X,-dir.Z)
  local yawDiff=math.atan2(math.sin(targetYaw-smoothYaw),math.cos(targetYaw-smoothYaw))
  local yawStep=yawDiff*(1-math.exp(-dt*(talking and 7 or 5.5)))
  smoothYaw+=yawStep
  local rawYawVel=dt>0 and math.clamp(yawStep/dt,-4,4) or 0
  smoothYawVel+=(rawYawVel-smoothYawVel)*(1-math.exp(-dt*9))

  -- Distance-synchronized gait phase (eliminates foot-skating across all patrol speeds).
  local horizSpeed=(isPatrol and not talking) and (patrolAmp*.32*math.abs(math.cos(phase*.32))) or 0
  local targetWalk=math.clamp(horizSpeed/.95,0,1)*(1-talkMix)
  walkAmp+=(targetWalk-walkAmp)*(1-math.exp(-dt*8.5))
  local swingAmp=math.clamp(.24+.048*horizSpeed,.24,.52)*walkAmp
  if horizSpeed>.05 and not talking then
   local effSwing=math.max(swingAmp,.28)
   gaitPhase+=(horizSpeed/(1.85*effSwing))*dt
  end
  local sL=math.sin(gaitPhase)
  local sR=-sL
  local swingVelL=math.cos(gaitPhase)

  local beat=math.floor(gaitPhase/math.pi)
  if beat~=foot and mix and ready and dist<22 and not talking and isPatrol and horizSpeed>.35 then
   mix.voice(body,"step",.082,1.22+.16*(beat%2),.16,22)
  end
  foot=beat
  if talking and mix and ready and dist<20 then
   local tb=math.floor(now*2.8)
   if tb~=talkBeat then
    talkBeat=tb
    mix.voice(body,"click",.11,1.65,.12,20)
    mix.voice(body,"tone",.09,2.2,.11,20)
   end
  else
   talkBeat=-1
  end

  -- Natural inverted-pendulum hip bob, torso breathing, counter-twist & gentle sway.
  local walkBob=(.062*math.cos(2*gaitPhase)-.022)*walkAmp
  local breathBob=.022*math.sin(now*2.0+seed)
  local torsoPitch=-.055*walkAmp+.012*math.sin(now*2.0+seed)*(1-walkAmp)
  local torsoTwist=-sL*.065*walkAmp
  local torsoRoll=-swingVelL*.026*walkAmp+.02*math.sin(now*1.85+seed)*talkMix
  local frame=F(v.X,v.Y,v.Z)*A(0,smoothYaw,0)*F(0,3.04+walkBob+breathBob,0)*A(torsoPitch,torsoTwist,torsoRoll)
  -- Direct write to anchored visual chassis every RenderStepped (zero ToObjectSpace, zero snap-back).
  chassis.CFrame=frame

  -- Calm concierge head scan/nod (stabilized against torso lean & twist) + opposing antenna spring sway.
  local headPitch=(.065*math.sin(now*4.4+seed)+.02)*talkMix+(.022*math.sin(now*1.3+seed)+.045*walkAmp)*(1-talkMix)
  local headYaw=(.095*math.sin(now*1.05+seed)+.04*math.sin(now*.43+seed))*(1-talkMix)+(.09*math.sin(now*2.2+seed))*talkMix-torsoTwist*.7
  local headRoll=.045*math.sin(now*1.9+seed)*talkMix+.018*math.sin(now*.85+seed)*(1-talkMix)
  if wHead then wHead.C0=F(0,1.62,0)*A(headPitch,headYaw,headRoll) end

  local swayAmp=.14+.12*walkAmp+.24*talkMix
  local antSwayL=math.sin(now*4.6+seed)*swayAmp
  local antSwayR=-math.sin(now*5.3+seed+.7)*swayAmp
  local turnLag=math.clamp(smoothYawVel*.08,-.22,.22)
  local walkDrag=.18*walkAmp
  if wAntL then wAntL.C0=F(-.42,.54,.08)*A(antSwayL*.45+walkDrag,0,.2+antSwayL+turnLag) end
  if wAntR then wAntR.C0=F(.42,.51,.08)*A(antSwayR*.45+walkDrag,0,-.2+antSwayR+turnLag) end

  -- Biomechanical legs (Roblox -Z forward): forward thigh = +X, natural backward knee bend = -X.
  local aL=sL*swingAmp
  local aR=sR*swingAmp
  local kneeL=-(math.max(0,swingVelL)*.72*walkAmp+(.06+.08*math.max(0,-sL))*walkAmp+.02*(1-walkAmp))
  local kneeR=-(math.max(0,-swingVelL)*.72*walkAmp+(.06+.08*math.max(0,-sR))*walkAmp+.02*(1-walkAmp))
  if wThighL then wThighL.C0=F(-.36,-.82,0)*A(aL,0,0) end
  if wShinL then wShinL.C0=F(0,-1.02,0)*A(kneeL,0,0) end
  if wThighR then wThighR.C0=F(.36,-.82,0)*A(aR,0,0) end
  if wShinR then wShinR.C0=F(0,-1.02,0)*A(kneeR,0,0) end

  -- Articulated arms with counter-swing, elbow flex & welcoming right-arm wave.
  local armLPitch=(-aL*.85)*(1-talkMix)+(.12+.04*math.sin(now*1.8+seed))*talkMix
  local armLRoll=-.13-.03*math.sin(now*1.7+seed)
  local foreLPitch=(.22+.22*math.max(0,-aL)*walkAmp)*(1-talkMix)+(.34+.05*math.sin(now*2.2+seed))*talkMix
  local armRPitch=(-aR*.85)*(1-talkMix)+(.28+.06*math.sin(now*2.4+seed))*talkMix
  local armRRoll=.13+.025*math.sin(now*1.9+seed)*(1-talkMix)+(.86+.08*math.sin(now*2.1+seed))*talkMix
  local foreRPitch=(.22+.22*math.max(0,-aR)*walkAmp)*(1-talkMix)+(.32+.06*math.sin(now*3.1+seed))*talkMix
  local foreRRoll=(1.42+.24*math.sin(now*6.8+seed))*talkMix
  if wArmL then wArmL.C0=F(-.96,.62,0)*A(armLPitch,0,armLRoll) end
  if wForeL then wForeL.C0=F(0,-.92,0)*A(foreLPitch,0,0) end
  if wArmR then wArmR.C0=F(.96,.62,0)*A(armRPitch,0,armRRoll) end
  if wForeR then wForeR.C0=F(0,-.92,0)*A(foreRPitch,0,foreRRoll) end
 end)
end

local function bindStaff()
 if not server then staff=workspace:WaitForChild("Hotel staff") end
 agent("Nell","Concierge",-11,32,0,0,"bc875e",{"Welcome to Aster Hotel! Your suite stays saved until you leave.","Ride Line T1 outside to reach Dry Docks (stop T1-02) to build ships!","Catch Line T2 on the east side for the Coffee Exchange, or Skybus S1 on Sakura Pier for Aetheria!","The glass elevator to your suite and the rooftop party is at the east end of the lobby."})
 agent("Sol","Barista",-33,31,0,7,"e8d9bd",{"Fresh coffee, right this way.","The machines are by the windows. Help yourself!","My favorite? Alba, no sugar."})
 agent("Ivo","Maintenance",6,45,0,8,"c97941",{"Good to see you.","Take the elevator to the roof garden for a view of the skyline."})
 agent("Mina","Astronomer",31,22,7,0,"648592",{"Looking for the freighters?","Try the telescope beside the traffic board."})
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
  if budget<.25 then return end
  budget=0 update()
 end)
 return life
end

-- A slow character stream must never block the wake sequence.
task.spawn(bindStaff)

-- Stationary client-side emote animator for Dry docks PIP tutorial bots (Guide 1..12 / PipRig_1..12).
local pipBots={}
if not server then
 local function makePipBubble(body)
  local ok,gui=pcall(function()
   local bb=Instance.new("BillboardGui")
   bb.Name="PipBubble"
   bb.Adornee=body
   bb.Size=UDim2.new(0,320,0,76)
   bb.StudsOffset=V(0,4.6,0)
   bb.AlwaysOnTop=false
   bb.LightInfluence=0
   bb.MaxDistance=48
   bb.Enabled=false
   local frame=Instance.new("Frame",bb)
   frame.Size=UDim2.fromScale(1,1)
   frame.BackgroundColor3=C("0d1924")
   frame.BackgroundTransparency=.14
   frame.BorderSizePixel=0
   local corner=Instance.new("UICorner",frame)
   corner.CornerRadius=UDim.new(0,10)
   local stroke=Instance.new("UIStroke",frame)
   stroke.Color=C("85efe5")
   stroke.Thickness=1.4
   stroke.Transparency=.32
   local hdr=Instance.new("TextLabel",frame)
   hdr.Name="Header"
   hdr.BackgroundTransparency=1
   hdr.Position=UDim2.new(0,12,0,6)
   hdr.Size=UDim2.new(1,-24,0,15)
   hdr.Font=Enum.Font.GothamBold
   hdr.TextSize=11
   hdr.TextXAlignment=Enum.TextXAlignment.Left
   hdr.TextColor3=C("85efe5")
   hdr.Text="PIP  •  YOUR HELPER"
   local txt=Instance.new("TextLabel",frame)
   txt.Name="Line"
   txt.BackgroundTransparency=1
   txt.Position=UDim2.new(0,12,0,22)
   txt.Size=UDim2.new(1,-24,1,-28)
   txt.Font=Enum.Font.GothamMedium
   txt.TextSize=13
   txt.TextWrapped=true
   txt.TextXAlignment=Enum.TextXAlignment.Left
   txt.TextYAlignment=Enum.TextYAlignment.Top
   txt.TextColor3=C("f2f6fa")
   txt.Text=""
   bb.Parent=body
   return {bb=bb,label=txt,lastText=""}
  end)
  return ok and gui or nil
 end

 local PIP_GROUP_BY_NAME={
  PipBody="body",BodyChest="body",BodyCore="body",BodyCoreBezel="body",
  BodyNeck="body",BodyCollar="body",BodyPack="body",BodyPackGlow="body",
  BodyPelvis="body",BodyThruster="body",
  PipHead="head",PipVisor="head",PipEyeL="head",PipEyeR="head",
  HeadCrest="head",HeadStripe="head",HeadCupL="head",HeadCupR="head",
  HeadCupRingL="head",HeadCupRingR="head",HeadCupGlowL="head",HeadCupGlowR="head",
  PipAnt1="ant1",PipAnt1TipNew="ant1",
  PipAnt2="ant2",PipAnt2TipNew="ant2",
  PipArmL="armL",ArmLCowl="armL",ArmLTool="armL",
  PipArmR="armR",ArmRCowl="armR",ArmRPalm="armR",
  PipHolo="holo",HoloFrame="holo",HoloFrameB="holo",
  PipRing="ring",RingOuter="ring",RingCoreGlow="ring",
 }

 local function recordPipPart(inst,initBase)
  if not inst then return nil end
  local okCF,cf=pcall(function() return inst.IsA and inst:IsA("BasePart") and inst.CFrame or nil end)
  if not okCF or not cf then return nil end
  local rel=initBase:ToObjectSpace(cf)
  local okS,sz=pcall(function() return inst.Size end)
  local baseSize=(okS and sz) or V(1,1,1)
  local okT,tr=pcall(function() return inst.Transparency end)
  local okN,nm=pcall(function() return inst.Name end)
  return {
   part=inst,
   name=(okN and type(nm)=="string") and nm or "",
   rel=rel,
   offset=rel,
   size=baseSize,
   baseSize=baseSize,
   baseTrans=(okT and type(tr)=="number") and tr or 0,
  }
 end

 local function findPrimaryInGroup(list,preferredName)
  for _,e in ipairs(list) do
   if e.name==preferredName then return e end
  end
  return list[1]
 end

 local function discoverPipBots()
  for _=1,20 do
   local ok,found=pcall(function()
    local map=workspace:FindFirstChild("Map")
    local yard=(map and map:FindFirstChild("Dry docks")) or workspace:FindFirstChild("Dry docks")
    if not yard then return 0 end
    local count=0
    for i=1,12 do
     if not pipBots[i] then
      local rig=yard:FindFirstChild("PipRig_"..i,true)
      local body=yard:FindFirstChild("Guide "..i,true)
      if body and rig then
       local okPos,origin=pcall(function() return body.Position end)
       if not (okPos and origin) then
        local pipBody=rig:FindFirstChild("PipBody",true)
        if pipBody then okPos,origin=pcall(function() return pipBody.Position end) end
       end
       if okPos and origin then
        local initBase=F(origin)
        local groups={
         body={},head={},ant1={},ant2={},armL={},armR={},holo={},ring={},
        }
        local seen={}
        local okDesc,descList=pcall(function() return rig:GetDescendants() end)
        if okDesc and type(descList)=="table" then
         for _,inst in ipairs(descList) do
          if inst and not seen[inst] then
           seen[inst]=true
           local okA,isAnch=pcall(function() return inst.Anchored end)
           if okA and isAnch==false then continue end
           local entry=recordPipPart(inst,initBase)
           if entry then
            local gName=PIP_GROUP_BY_NAME[entry.name] or "body"
            table.insert(groups[gName],entry)
           end
          end
         end
        end

        local headPrimary=findPrimaryInGroup(groups.head,"PipHead")
        local ant1Primary=findPrimaryInGroup(groups.ant1,"PipAnt1")
        local ant2Primary=findPrimaryInGroup(groups.ant2,"PipAnt2")
        local armLPrimary=findPrimaryInGroup(groups.armL,"PipArmL")
        local armRPrimary=findPrimaryInGroup(groups.armR,"PipArmR")
        local holoPrimary=findPrimaryInGroup(groups.holo,"PipHolo")

        local headPivot,ant1PivotFromHead,ant2PivotFromHead,shoulderL,shoulderR,holoPivot
        local eyeParts={}
        local holoGlowParts={}
        local ringGlowParts={}

        if headPrimary then
         local hp=headPrimary.rel.Position+V(0,-headPrimary.baseSize.Y*.35,0)
         headPivot=F(hp)
         for _,e in ipairs(groups.head) do
          e.offset=headPivot:ToObjectSpace(e.rel)
          if e.name=="PipEyeL" or e.name=="PipEyeR" then
           table.insert(eyeParts,e)
          end
         end
         if ant1Primary then
          local ap=ant1Primary.rel.Position+V(0,-ant1Primary.baseSize.Y*.45,0)
          local apF=F(ap)
          ant1PivotFromHead=headPivot:ToObjectSpace(apF)
          for _,e in ipairs(groups.ant1) do
           e.offset=apF:ToObjectSpace(e.rel)
          end
         end
         if ant2Primary then
          local ap=ant2Primary.rel.Position+V(0,-ant2Primary.baseSize.Y*.45,0)
          local apF=F(ap)
          ant2PivotFromHead=headPivot:ToObjectSpace(apF)
          for _,e in ipairs(groups.ant2) do
           e.offset=apF:ToObjectSpace(e.rel)
          end
         end
        else
         -- No PipHead found: keep head & antenna parts locked rigidly to body so nothing detaches.
         for _,e in ipairs(groups.head) do table.insert(groups.body,e) end
         for _,e in ipairs(groups.ant1) do table.insert(groups.body,e) end
         for _,e in ipairs(groups.ant2) do table.insert(groups.body,e) end
         table.clear(groups.head) table.clear(groups.ant1) table.clear(groups.ant2)
        end

        if armLPrimary then
         local sp=armLPrimary.rel.Position+V(0,armLPrimary.baseSize.Y*.42,0)
         shoulderL=F(sp)
         for _,e in ipairs(groups.armL) do
          e.offset=shoulderL:ToObjectSpace(e.rel)
         end
        end
        if armRPrimary then
         local sp=armRPrimary.rel.Position+V(0,armRPrimary.baseSize.Y*.42,0)
         shoulderR=F(sp)
         for _,e in ipairs(groups.armR) do
          e.offset=shoulderR:ToObjectSpace(e.rel)
         end
        end
        if holoPrimary then
         holoPivot=F(holoPrimary.rel.Position)
         for _,e in ipairs(groups.holo) do
          e.offset=holoPivot:ToObjectSpace(e.rel)
          if e.name=="PipHolo" then
           table.insert(holoGlowParts,e)
          end
         end
        end
        for _,e in ipairs(groups.ring) do
         if e.name=="PipRing" or e.name=="RingCoreGlow" then
          table.insert(ringGlowParts,e)
         end
        end

        local bubble=makePipBubble(body)
        pipBots[i]={
         body=body,
         rig=rig,
         origin=origin,
         seed=i*1.37,
         bodyParts=groups.body,
         headParts=groups.head,
         headPivot=headPivot,
         eyeParts=eyeParts,
         ant1Parts=groups.ant1,
         ant1PivotFromHead=ant1PivotFromHead,
         ant2Parts=groups.ant2,
         ant2PivotFromHead=ant2PivotFromHead,
         armLParts=groups.armL,
         shoulderL=shoulderL,
         armRParts=groups.armR,
         shoulderR=shoulderR,
         holoParts=groups.holo,
         holoPivot=holoPivot,
         holoGlowParts=holoGlowParts,
         ringParts=groups.ring,
         ringGlowParts=ringGlowParts,
         bubble=bubble,
         curYaw=0,
         curPitch=0,
         curRoll=0,
         rxL=0,ryL=0,rzL=0,
         rxR=0,ryR=0,rzR=0,
         blinking=false,
        }
       end
      end
     end
     if pipBots[i] then count+=1 end
    end
    return count
   end)
   if ok and (found or 0)>=12 then return end
   task.wait(.75)
  end
 end

 local function applyPipGroup(parts,parentCF,useOffset)
  if not parts or #parts==0 then return end
  for _,e in ipairs(parts) do
   if e.part and e.part.Parent then
    e.part.CFrame=parentCF*(useOffset and e.offset or e.rel)
   end
  end
 end

 local function stepPipBots(localRoot,dt)
  if not next(pipBots) then return end
  dt=math.min(dt or (1/60),.1)
  local now=os.clock()
  local okTime,serverNow=pcall(function() return workspace:GetServerTimeNow() end)
  if not okTime or type(serverNow)~="number" then serverNow=now end
  local myPos=localRoot.Position
  local allPlayers
  local okP,list=pcall(function() return game.Players:GetPlayers() end)
  allPlayers=(okP and type(list)=="table") and list or {pl}
  local headLerp=1-math.exp(-dt*6.0)
  local armLerp=1-math.exp(-dt*8.0)

  for _,bot in pipBots do
   if bot and bot.body and bot.body.Parent then
    local origin=bot.origin
    local dxM,dyM,dzM=myPos.X-origin.X,myPos.Y-origin.Y,myPos.Z-origin.Z
    local distSq=dxM*dxM+dyM*dyM+dzM*dzM
    if distSq>=160*160 then
     if bot.bubble and bot.bubble.bb and bot.bubble.bb.Enabled then
      bot.bubble.bb.Enabled=false
     end
    else
     local dist=math.sqrt(distSq)
     local seed=bot.seed
     -- Nearest player within 24 studs for head tracking & friendly wave proximity.
     local nearDist=24.001
     local nearPos=nil
     for _,p in allPlayers do
      local c=p and p.Character
      local r=c and c.PrimaryPart
      if r then
       local rp=r.Position
       local px,py,pz=rp.X-origin.X,rp.Y-origin.Y,rp.Z-origin.Z
       local pd=math.sqrt(px*px+py*py+pz*pz)
       if pd<nearDist then nearDist=pd nearPos=rp end
      end
     end

     local okCU,chatUntil=pcall(function() return bot.body:GetAttribute("ChatUntil") end)
     local okCL,chatLine=pcall(function() return bot.body:GetAttribute("ChatLine") end)
     local okEM,rawEmote=pcall(function() return bot.body:GetAttribute("Emote") end)
     local chatActive=okCU and type(chatUntil)=="number" and chatUntil>serverNow
     local emote="Idle"
     if chatActive and okEM and type(rawEmote)=="string" and rawEmote~="" then
      emote=rawEmote
     elseif nearDist<18 then
      emote="Wave"
     end

     -- Gentle damped hover bob (±0.16 studs) + subtle friendly tilt (±0.03 rad).
     local bob=math.sin(now*2.1+seed)*.16
     local basePitch=math.cos(now*1.05+seed)*.022
     local baseRoll=math.sin(now*1.35+seed)*.03
     local baseCF=F(origin.X,origin.Y+bob,origin.Z)*A(basePitch,0,baseRoll)
     pcall(applyPipGroup,bot.bodyParts,baseCF,false)

     -- Smooth damped head tracking (yaw + subtle curious pitch/roll) moving all 12 head parts rigidly.
     local targetYaw=0
     local targetPitch=.04*math.sin(now*(chatActive and 3.8 or 1.3)+seed)
     local targetRoll=.045*math.sin(now*1.1+seed)
     if nearPos then
      targetYaw=math.clamp(math.atan2(nearPos.X-origin.X,nearPos.Z-origin.Z),-1.15,1.15)
      if not chatActive then targetRoll+=.05*math.sin(now*.9+seed) end
      local dyEye=nearPos.Y-(origin.Y+2.0)
      local flat=math.max(2,math.sqrt((nearPos.X-origin.X)^2+(nearPos.Z-origin.Z)^2))
      targetPitch=math.clamp(math.atan2(dyEye,flat)*.45,-.24,.24)+targetPitch*.45
     else
      targetYaw=.16*math.sin(now*.65+seed)
     end
     bot.curYaw+=(targetYaw-bot.curYaw)*headLerp
     bot.curPitch+=(targetPitch-bot.curPitch)*headLerp
     bot.curRoll+=(targetRoll-bot.curRoll)*headLerp
     local headRot=A(bot.curPitch,bot.curYaw,bot.curRoll)

     if bot.headPivot and #bot.headParts>0 then
      local headCF=baseCF*bot.headPivot*headRot
      pcall(applyPipGroup,bot.headParts,headCF,true)

      -- Cute periodic eye blink every ~3.8s (subtle vertical squish + transparency restored cleanly).
      if #bot.eyeParts>0 then
       local blinkPhase=(now+seed*1.7)%3.8
       if blinkPhase<.14 then
        local b=math.sin((blinkPhase/.14)*math.pi)
        bot.blinking=true
        for _,e in ipairs(bot.eyeParts) do
         if e.part and e.part.Parent then
          pcall(function()
           local bs=e.baseSize
           e.part.Size=V(bs.X,math.max(.02,bs.Y*(1-.85*b)),bs.Z)
           e.part.Transparency=math.clamp(e.baseTrans+(.65-e.baseTrans)*b,0,1)
          end)
         end
        end
       elseif bot.blinking then
        bot.blinking=false
        for _,e in ipairs(bot.eyeParts) do
         if e.part and e.part.Parent then
          pcall(function()
           e.part.Size=e.baseSize
           e.part.Transparency=e.baseTrans
          end)
         end
        end
       end
      end

      -- Expressive antenna wiggle attached rigidly to headCF (shaft + tip move together).
      local wAmp=chatActive and .22 or .10
      if bot.ant1PivotFromHead and #bot.ant1Parts>0 then
       local a1=A(math.sin(now*4.4+seed)*wAmp,0,math.cos(now*3.7+seed)*wAmp)
       local ant1CF=headCF*bot.ant1PivotFromHead*a1
       pcall(applyPipGroup,bot.ant1Parts,ant1CF,true)
      end
      if bot.ant2PivotFromHead and #bot.ant2Parts>0 then
       local a2=A(-math.sin(now*4.9+seed+.8)*wAmp,0,-math.cos(now*4.1+seed)*wAmp)
       local ant2CF=headCF*bot.ant2PivotFromHead*a2
       pcall(applyPipGroup,bot.ant2Parts,ant2CF,true)
      end
     end

     -- Natural, charming shoulder-pivoted arm animations (smoothed transitions).
     local tRxL,tRyL,tRzL=0,0,0
     local tRxR,tRyR,tRzR=0,0,0
     if emote=="Wave" then
      tRxL=-.14*math.sin(now*2.0+seed)
      tRzL=.07+.04*math.sin(now*1.8+seed)
      tRxR=-2.28+.09*math.sin(now*3.1+seed)
      tRzR=-.30+.36*math.sin(now*6.8+seed)
     elseif emote=="Point" then
      tRxL=-.28+.07*math.sin(now*2.2+seed)
      tRzL=.10
      tRxR=-1.50+.06*math.sin(now*2.6+seed)
      tRyR=bot.curYaw*.55
      tRzR=-.08
     elseif emote=="Explain" then
      tRxL=-.92+.24*math.sin(now*4.0+seed)
      tRzL=.24+.16*math.cos(now*3.4+seed)
      tRxR=-1.02+.24*math.sin(now*4.4+seed+1.3)
      tRzR=-.24-.16*math.cos(now*3.7+seed+1.0)
     else
      tRxL=.10*math.sin(now*1.6+seed)
      tRzL=.05+.03*math.cos(now*1.2+seed)
      tRxR=-.10*math.sin(now*1.6+seed)
      tRzR=-.05-.03*math.cos(now*1.2+seed)
     end
     bot.rxL+=(tRxL-bot.rxL)*armLerp
     bot.ryL+=(tRyL-bot.ryL)*armLerp
     bot.rzL+=(tRzL-bot.rzL)*armLerp
     bot.rxR+=(tRxR-bot.rxR)*armLerp
     bot.ryR+=(tRyR-bot.ryR)*armLerp
     bot.rzR+=(tRzR-bot.rzR)*armLerp

     if bot.shoulderL and #bot.armLParts>0 then
      local armLCF=baseCF*bot.shoulderL*A(bot.rxL,bot.ryL,bot.rzL)
      pcall(applyPipGroup,bot.armLParts,armLCF,true)
     end
     if bot.shoulderR and #bot.armRParts>0 then
      local armRCF=baseCF*bot.shoulderR*A(bot.rxR,bot.ryR,bot.rzR)
      pcall(applyPipGroup,bot.armRParts,armRCF,true)
     end

     -- Hover ring assembly moves rigidly beneath pelvis with subtle glow pulse.
     if #bot.ringParts>0 then
      pcall(applyPipGroup,bot.ringParts,baseCF,false)
      if #bot.ringGlowParts>0 then
       local pulse=chatActive and math.clamp(.06+.12*math.sin(now*7.8+seed),0,1) or math.clamp(.22+.14*math.sin(now*2.8+seed),0,1)
       for _,e in ipairs(bot.ringGlowParts) do
        if e.part and e.part.Parent then
         pcall(function() e.part.Transparency=pulse end)
        end
       end
      end
     end

     -- Hologram assembly (PipHolo + HoloFrame + HoloFrameB) moves as ONE rigid unit gently swaying near right hand.
     if bot.holoPivot and #bot.holoParts>0 then
      local hBob=math.sin(now*2.8+seed)*.09
      local hSwayX=math.cos(now*1.5+seed)*.04
      local holoCF=baseCF*F(hSwayX,hBob,0)*bot.holoPivot*A(math.sin(now*1.9+seed)*.05,math.sin(now*1.4+seed)*.18,math.cos(now*1.7+seed)*.04)
      pcall(applyPipGroup,bot.holoParts,holoCF,true)
      if #bot.holoGlowParts>0 then
       local hTrans=chatActive and math.clamp(.18+.12*math.sin(now*6.4+seed),0,1) or math.clamp(.80+.08*math.sin(now*1.9+seed),0,1)
       for _,e in ipairs(bot.holoGlowParts) do
        if e.part and e.part.Parent then
         pcall(function() e.part.Transparency=hTrans end)
        end
       end
      end
     end

     -- Dark-glass BillboardGui speech bubble while ChatUntil active and player < 45 studs.
     local bubble=bot.bubble
     if bubble and bubble.bb then
      local show=chatActive and okCL and type(chatLine)=="string" and #chatLine>0 and dist<45
      if show then
       if bubble.lastText~=chatLine then
        bubble.lastText=chatLine
        bubble.label.Text=chatLine
       end
       if not bubble.bb.Enabled then bubble.bb.Enabled=true end
      else
       if bubble.bb.Enabled then bubble.bb.Enabled=false end
      end
     end
    end
   end
  end
 end

 task.spawn(discoverPipBots)
 table.insert(residents,stepPipBots)
end

-- Stationary client-side animator & floating bubbles for Aster Valley VendorBots (Vendor_Pizza / Vendor_Burger).
local vendorBots={}
if not server then
 local VENDOR_CONFIG={
  Pizza={
   header="ROAST & SLICE  •  PIZZA BOT",
   border="ffb971",
   lines={
    "Hot Espresso Pizza! Tap the counter tablet!",
    "Roast & Slice — +65 HP & Speed Boost!",
    "Fresh out of the roaster oven!",
   },
  },
  Burger={
   header="BREW & BURGER  •  CHEF BOT",
   border="84f5ed",
   lines={
    "Mocha Smash Burgers! Order on the tablet!",
    "Brew & Burger — +55 HP & Jump Boost!",
    "Sizzling coffee glaze on every patty!",
   },
  },
 }
 local VENDOR_PARTS={"VendorTorso","VendorHead","VendorArmL","VendorArmR","VendorAnt1","VendorAnt2"}

 local function vendorKind(model)
  local attr=model:GetAttribute("VendorBot")
  if type(attr)=="string" then
   if string.find(attr,"Burger",1,true) then return "Burger" end
   if string.find(attr,"Pizza",1,true) then return "Pizza" end
  end
  if string.find(model.Name,"Burger",1,true) then return "Burger" end
  return "Pizza"
 end

 local function makeVendorBubble(adornee,cfg)
  local ok,gui=pcall(function()
   local bb=Instance.new("BillboardGui")
   bb.Name="VendorBubble"
   bb.Adornee=adornee
   bb.Size=UDim2.new(0,310,0,72)
   bb.StudsOffset=V(0,3.4,0)
   bb.AlwaysOnTop=false
   bb.LightInfluence=0
   bb.MaxDistance=48
   bb.Enabled=false
   local frame=Instance.new("Frame",bb)
   frame.Size=UDim2.fromScale(1,1)
   frame.BackgroundColor3=C("0d1924")
   frame.BackgroundTransparency=.14
   frame.BorderSizePixel=0
   local corner=Instance.new("UICorner",frame)
   corner.CornerRadius=UDim.new(0,10)
   local stroke=Instance.new("UIStroke",frame)
   stroke.Color=C(cfg.border)
   stroke.Thickness=1.5
   stroke.Transparency=.22
   local hdr=Instance.new("TextLabel",frame)
   hdr.Name="Header"
   hdr.BackgroundTransparency=1
   hdr.Position=UDim2.new(0,12,0,6)
   hdr.Size=UDim2.new(1,-24,0,15)
   hdr.Font=Enum.Font.GothamBold
   hdr.TextSize=11
   hdr.TextXAlignment=Enum.TextXAlignment.Left
   hdr.TextColor3=C(cfg.border)
   hdr.Text=cfg.header
   local txt=Instance.new("TextLabel",frame)
   txt.Name="Line"
   txt.BackgroundTransparency=1
   txt.Position=UDim2.new(0,12,0,22)
   txt.Size=UDim2.new(1,-24,1,-28)
   txt.Font=Enum.Font.GothamMedium
   txt.TextSize=13
   txt.TextWrapped=true
   txt.TextXAlignment=Enum.TextXAlignment.Left
   txt.TextYAlignment=Enum.TextYAlignment.Top
   txt.TextColor3=C("e9f0ea")
   txt.Text=""
   bb.Parent=adornee
   return {bb=bb,label=txt,lastText=""}
  end)
  return ok and gui or nil
 end

 local function readRestCF(part)
  local cf=part:GetAttribute("RestCF")
  if typeof(cf)=="CFrame" then return cf end
  return part.CFrame
 end

 local function cacheVendorPart(bot,part)
  if not part or not part:IsA("BasePart") then return end
  local name=part.Name
  for _,pname in ipairs(VENDOR_PARTS) do
   if name==pname then
    local restCF=readRestCF(part)
    local entry={part=part,restCF=restCF,size=part.Size,extras={}}
    if pname=="VendorArmL" or pname=="VendorArmR" then
     entry.pivot=restCF*F(0,part.Size.Y*.42,0)
     entry.offset=entry.pivot:ToObjectSpace(restCF)
    elseif pname=="VendorHead" then
     entry.pivot=restCF*F(0,-part.Size.Y*.35,0)
     entry.offset=entry.pivot:ToObjectSpace(restCF)
    elseif pname=="VendorAnt1" or pname=="VendorAnt2" then
     entry.pivot=restCF*F(0,-part.Size.Y*.45,0)
     entry.offset=entry.pivot:ToObjectSpace(restCF)
    end
    bot.parts[pname]=entry
    if pname=="VendorTorso" then
     bot.origin=restCF.Position
     bot.refCF=restCF
    elseif pname=="VendorHead" and not bot.origin then
     bot.origin=restCF.Position-V(0,1.6,0)
     bot.refCF=restCF
    end
    return
   end
  end
  -- Anchored un-welded tool/accessory parts parented under or prefixed by an arm/head name.
  if not part.Anchored then return end
  local ownerName
  local parent=part.Parent
  if parent and parent:IsA("BasePart") then
   for _,pname in ipairs(VENDOR_PARTS) do
    if parent.Name==pname then ownerName=pname break end
   end
  end
  if not ownerName then
   for _,pname in ipairs({"VendorArmR","VendorArmL","VendorHead"}) do
    if string.sub(name,1,#pname)==pname and name~=pname then
     ownerName=pname
     break
    end
   end
  end
  if not ownerName then
   if string.find(name,"Peel",1,true) or string.find(name,"Spatula",1,true) then
    ownerName="VendorArmR"
   end
  end
  if ownerName and bot.parts[ownerName] then
   local owner=bot.parts[ownerName]
   local accRest=readRestCF(part)
   local already=false
   for _,ex in ipairs(owner.extras) do
    if ex.part==part then already=true break end
   end
   if not already then
    table.insert(owner.extras,{part=part,rel=owner.restCF:ToObjectSpace(accRest)})
   end
  elseif ownerName then
   table.insert(bot.pendingExtras,{part=part,ownerName=ownerName})
  end
 end

 local function flushVendorExtras(bot)
  if #bot.pendingExtras==0 then return end
  local remain={}
  for _,item in ipairs(bot.pendingExtras) do
   local owner=bot.parts[item.ownerName]
   if owner and item.part.Parent then
    local accRest=readRestCF(item.part)
    table.insert(owner.extras,{part=item.part,rel=owner.restCF:ToObjectSpace(accRest)})
   elseif item.part.Parent then
    table.insert(remain,item)
   end
  end
  bot.pendingExtras=remain
 end

 local function applyPartWithExtras(entry,newCF)
  entry.part.CFrame=newCF
  local extras=entry.extras
  if #extras>0 then
   for _,ex in ipairs(extras) do
    if ex.part and ex.part.Parent and ex.part.Anchored then
     ex.part.CFrame=newCF*ex.rel
    end
   end
  end
 end

 local function registerVendorBot(model)
  if not model or not model:IsA("Model") or not model:GetAttribute("VendorBot") then return end
  if vendorBots[model] then return end
  local kind=vendorKind(model)
  local cfg=VENDOR_CONFIG[kind] or VENDOR_CONFIG.Pizza
  local okPivot,pivot=pcall(function() return model:GetPivot() end)
  local bot={
   model=model,
   kind=kind,
   cfg=cfg,
   parts={},
   pendingExtras={},
   origin=okPivot and pivot.Position or nil,
   refCF=okPivot and pivot or nil,
   seed=(kind=="Pizza" and 0.4 or 2.9),
   bubbleOffset=(kind=="Pizza" and 0.0 or 3.6),
   curYaw=0,
   bubble=nil,
  }
  for _,desc in ipairs(model:GetDescendants()) do
   cacheVendorPart(bot,desc)
  end
  flushVendorExtras(bot)
  local adornee=(bot.parts.VendorHead and bot.parts.VendorHead.part)
   or (bot.parts.VendorTorso and bot.parts.VendorTorso.part)
   or model.PrimaryPart
   or model:FindFirstChildWhichIsA("BasePart",true)
  if adornee then
   bot.bubble=makeVendorBubble(adornee,cfg)
  end
  model.DescendantAdded:Connect(function(desc)
   if not bot.model.Parent then return end
   cacheVendorPart(bot,desc)
   flushVendorExtras(bot)
   if not bot.bubble then
    local a=(bot.parts.VendorHead and bot.parts.VendorHead.part)
     or (bot.parts.VendorTorso and bot.parts.VendorTorso.part)
     or model.PrimaryPart
    if a then bot.bubble=makeVendorBubble(a,cfg) end
   end
  end)
  vendorBots[model]=bot
 end

 local connectedValleys={}
 local function hookValley(valley)
  if not valley or connectedValleys[valley] then return end
  connectedValleys[valley]=true
  for _,inst in ipairs(valley:GetDescendants()) do
   if inst:IsA("Model") and inst:GetAttribute("VendorBot") then
    registerVendorBot(inst)
   end
  end
  valley.DescendantAdded:Connect(function(inst)
   if inst:IsA("Model") and inst:GetAttribute("VendorBot") then
    registerVendorBot(inst)
   end
  end)
 end

 local function discoverVendorBots()
  local map=workspace:FindFirstChild("Map")
  if not map then
   map=workspace:WaitForChild("Map",30)
  end
  if not map then return end
  local valley=map:FindFirstChild("Aster Valley")
  if valley then
   hookValley(valley)
  end
  map.ChildAdded:Connect(function(ch)
   if ch.Name=="Aster Valley" then
    hookValley(ch)
   end
  end)
  if not valley then
   local waited=map:WaitForChild("Aster Valley",30)
   if waited then hookValley(waited) end
  end
 end

 local function stepVendorBots(localRoot,dt)
  if not next(vendorBots) then return end
  dt=math.min(dt or (1/60),.1)
  local now=os.clock()
  local myPos=localRoot.Position
  local lerpA=1-math.exp(-dt*6.5)

  for model,bot in pairs(vendorBots) do
   if not model.Parent then
    vendorBots[model]=nil
   else
    local origin=bot.origin
    if not origin then
     local okP,pv=pcall(function() return model:GetPivot() end)
     if okP then origin=pv.Position bot.origin=origin bot.refCF=bot.refCF or pv end
    end
    if origin then
     local dxM,dyM,dzM=myPos.X-origin.X,myPos.Y-origin.Y,myPos.Z-origin.Z
     local distSq=dxM*dxM+dyM*dyM+dzM*dzM
     if distSq>120*120 then
      if bot.bubble and bot.bubble.bb and bot.bubble.bb.Enabled then
       bot.bubble.bb.Enabled=false
      end
     else
      local dist=math.sqrt(distSq)
      local seed=bot.seed
      local near18=dist<=18
      local near16=dist<=16

      -- Subtle idle torso bob & sway.
      local swayBob=math.sin(now*2.0+seed)*.05
      local swayRoll=math.sin(now*1.3+seed)*.025
      local swayYaw=math.sin(now*.85+seed)*.03
      local torsoEntry=bot.parts.VendorTorso
      if torsoEntry and torsoEntry.part.Parent then
       local newTorso=torsoEntry.restCF*F(0,swayBob,0)*A(0,swayYaw,swayRoll)
       applyPartWithExtras(torsoEntry,newTorso)
      end

      -- Head tracking toward local player within 18 studs.
      local targetYaw=0
      if near18 and bot.refCF then
       local localTarget=bot.refCF:PointToObjectSpace(myPos)
       targetYaw=math.clamp(math.atan2(localTarget.X,localTarget.Z),-1.05,1.05)
      else
       targetYaw=.14*math.sin(now*.7+seed)
      end
      bot.curYaw+=(targetYaw-bot.curYaw)*lerpA
      local headPitch=.045*math.sin(now*(near16 and 3.1 or 1.4)+seed)
      local headRot=A(headPitch,bot.curYaw,swayRoll*.5)
      local headEntry=bot.parts.VendorHead
      local headBaseCF
      if headEntry and headEntry.part.Parent then
       headBaseCF=F(0,swayBob,0)*headEntry.pivot*headRot
       applyPartWithExtras(headEntry,headBaseCF*headEntry.offset)
      end

      -- Subtle antenna wobble.
      local antAmp=near16 and .18 or .09
      local ant1=bot.parts.VendorAnt1
      if ant1 and ant1.part.Parent then
       local a1=A(math.sin(now*4.2+seed)*antAmp,0,math.cos(now*3.7+seed)*antAmp)
       local antCF
       if headBaseCF and headEntry then
        local relPivot=headEntry.pivot:ToObjectSpace(ant1.pivot)
        antCF=headBaseCF*relPivot*a1*ant1.offset
       else
        antCF=F(0,swayBob,0)*ant1.pivot*a1*ant1.offset
       end
       applyPartWithExtras(ant1,antCF)
      end
      local ant2=bot.parts.VendorAnt2
      if ant2 and ant2.part.Parent then
       local a2=A(-math.sin(now*4.7+seed+.8)*antAmp,0,-math.cos(now*4.1+seed)*antAmp)
       local antCF
       if headBaseCF and headEntry then
        local relPivot=headEntry.pivot:ToObjectSpace(ant2.pivot)
        antCF=headBaseCF*relPivot*a2*ant2.offset
       else
        antCF=F(0,swayBob,0)*ant2.pivot*a2*ant2.offset
       end
       applyPartWithExtras(ant2,antCF)
      end

      -- Left arm: welcoming wave when player is within 16 studs, gentle idle sway otherwise.
      local armL=bot.parts.VendorArmL
      if armL and armL.part.Parent then
       local rxL,rzL
       if near16 then
        rxL=-2.25+.08*math.sin(now*3.2+seed)
        rzL=.32+.36*math.sin(now*6.8+seed)
       else
        rxL=.10*math.sin(now*1.7+seed)
        rzL=.05*math.cos(now*1.3+seed)
       end
       local armLCF=F(0,swayBob,0)*armL.pivot*A(rxL,0,rzL)*armL.offset
       applyPartWithExtras(armL,armLCF)
      end

      -- Right arm: Pizza peel lift/tilt arcs OR Burger rhythmic spatula-flip.
      local armR=bot.parts.VendorArmR
      if armR and armR.part.Parent then
       local rxR,ryR,rzR=0,0,0
       if bot.kind=="Pizza" then
        local energy=near16 and 1.25 or 0.9
        rxR=-.58+.32*math.sin(now*2.1*energy+seed)
        ryR=.16*math.cos(now*1.35+seed)
        rzR=-.12+.16*math.sin(now*1.75+seed)
       else
        local wave=math.sin(now*2.6+seed)
        local flip=math.max(0,math.sin(now*2.6+seed))
        local flipPulse=flip*flip*flip
        rxR=-.46-.48*flipPulse+.08*wave
        ryR=.12*math.sin(now*1.6+seed)
        rzR=-.10+.42*flipPulse
       end
       local armRCF=F(0,swayBob,0)*armR.pivot*A(rxR,ryR,rzR)*armR.offset
       applyPartWithExtras(armR,armRCF)
      end

      -- Periodic floating speech bubble (hidden when player > 45 studs).
      local bubble=bot.bubble
      if bubble and bubble.bb then
       if dist>45 then
        if bubble.bb.Enabled then bubble.bb.Enabled=false end
       else
        local lines=bot.cfg.lines
        local cycle=7.5
        local t=now+bot.bubbleOffset
        local show=(t%cycle)<5.0
        if show then
         local idx=(math.floor(t/cycle)%#lines)+1
         local line=lines[idx]
         if bubble.lastText~=line then
          bubble.lastText=line
          bubble.label.Text=line
         end
         if not bubble.bb.Enabled then bubble.bb.Enabled=true end
        else
         if bubble.bb.Enabled then bubble.bb.Enabled=false end
        end
       end
      end
     end
    end
   end
  end
 end

 task.spawn(discoverVendorBots)
 table.insert(residents,stepVendorBots)
 -- Gentle idle animation for Black Market Meteor smugglers & Hotel Courtyard Informant Riven
 local bmVendors={}
 local bmSearchDone=false
 local infEntry=nil
 local infSearchDone=false
 local function stepBlackMarketVendors(root)
  if not bmSearchDone then
   local map=workspace:FindFirstChild("Map")
   local bm=map and map:FindFirstChild("Black Market Meteor")
   if bm then
    for idx,name in ipairs({"Vendor_Smuggler","Vendor_Fence"}) do
     local m=bm:FindFirstChild(name)
     if m and m:IsA("Model") then
      local pivot=m:GetPivot()
      table.insert(bmVendors,{model=m,base=pivot,phase=idx*1.7})
     end
    end
    if #bmVendors>0 then bmSearchDone=true end
   end
  end
  if not infSearchDone then
   local npc=workspace:FindFirstChild("Informant_BlackMarket",true)
   if npc and npc:IsA("Model") then
    local head=npc:FindFirstChild("RivenHead") or npc:FindFirstChild("Head")
    local pad=npc:FindFirstChild("DatapadGlow")
    infEntry={
     model=npc,
     base=npc:GetPivot(),
     head=head,
     headBase=head and head.CFrame or nil,
     pad=pad,
    }
    infSearchDone=true
   end
  end
  local now=os.clock()
  local rPos=root.Position
  for _,v in ipairs(bmVendors) do
   if v.model and v.model.Parent and (v.base.Position-rPos).Magnitude<=160 then
    local bob=math.sin(now*1.9+v.phase)*.22
    local yaw=math.sin(now*.75+v.phase)*.09
    v.model:PivotTo(v.base*CFrame.new(0,bob,0)*CFrame.Angles(0,yaw,0))
   end
  end
  if infEntry and infEntry.model and infEntry.model.Parent and (infEntry.base.Position-rPos).Magnitude<=120 then
   local bob=math.sin(now*1.8)*.05
   local yaw=math.sin(now*0.65)*.08
   infEntry.model:PivotTo(infEntry.base*CFrame.new(0,bob,0)*CFrame.Angles(0,yaw,0))
   if infEntry.pad and infEntry.pad.Parent then
    infEntry.pad.Transparency=0.12+0.18*(0.5+0.5*math.sin(now*3.4))
   end
  end
 end
 table.insert(residents,stepBlackMarketVendors)
end
function life.active(on)
 if on==hotel then return end
 hotel=on
 if on then hum:Play() vent:Play() else hum:Stop() vent:Stop() end
end
function life.init(caption)
 life.caption=caption
 local last=0
 local animEvent=run.RenderStepped or run.Heartbeat
 animEvent:Connect(function(dt)
  local root=pl.Character and pl.Character.PrimaryPart
  if not root then return end
  for _,step in residents do step(root,dt) end
 end)
 run.Heartbeat:Connect(function()
  local root=pl.Character and pl.Character.PrimaryPart
  if not root or not hotel or not ready then return end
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
