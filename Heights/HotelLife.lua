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
 local glass=Enum.Material.Glass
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

 -- Role-distinct articulated accessory arm mounted to right upper power-pack (1 root + 4–5 deco parts).
 local auxC0=F(.74,.62,.42)*A(.48,.32,.46)
 local auxArm=seg("AuxArm",chassis,auxC0,V(.16,.92,.16),brass,metal)
 deco(auxArm,F(0,-.48,0),V(.24,.24,.24),obs,metal,ball) -- aux wrist joint
 if pal.aux=="espresso" then
  -- Sol: luxury service tray with tiny porcelain espresso cup & dark crema.
  deco(auxArm,F(0,-.68,-.28)*A(-.42,0,0),V(.92,.06,.72),brass,metal)
  deco(auxArm,F(0,-.64,-.28)*A(-.42,0,0),V(.76,.04,.56),glow,glass,nil,.42)
  deco(auxArm,F(-.12,-.52,-.32)*A(-.42,0,0)*rotZ,V(.24,.22,.22),trim,porcelain,cyl)
  deco(auxArm,F(-.12,-.4,-.32)*A(-.42,0,0)*rotZ,V(.03,.18,.18),"462b20",porcelain,cyl)
 elseif pal.aux=="scanner" then
  -- Ivo: articulated diagnostic scanner head with cyan beam lens & telemetry dial.
  deco(auxArm,F(0,-.74,-.24)*A(.35,0,0),V(.38,.28,.58),trim,metal)
  deco(auxArm,F(0,-.74,-.54)*A(.35,0,0)*A(0,math.pi/2,0),V(.08,.24,.24),glow,neon,cyl)
  deco(auxArm,F(.22,-.66,-.16),V(.06,.22,.22),brass,metal,cyl)
  deco(auxArm,F(-.14,-.78,-.46),V(.1,.1,.32),obs,metal)
 elseif pal.aux=="astrolabe" then
  -- Mina: mini brass astrolabe / optic scope arm with glowing star-core.
  deco(auxArm,F(0,-.78,-.28)*A(.28,0,0),V(.08,.68,.68),brass,metal,cyl)
  deco(auxArm,F(0,-.78,-.28)*A(.28,math.pi/2,0),V(.06,.56,.56),trim,metal,cyl)
  deco(auxArm,F(0,-.78,-.28),V(.22,.22,.22),glow,neon,ball)
  deco(auxArm,F(0,-.62,-.12)*A(.45,0,0)*rotZ,V(.26,.16,.16),obs,metal,cyl)
 else
  -- Nell / Elio: glowing concierge holo-tablet / service tray.
  deco(auxArm,F(0,-.72,-.24)*A(-.48,0,0),V(.84,.06,.6),obs,metal)
  deco(auxArm,F(0,-.69,-.24)*A(-.48,0,0),V(.74,.04,.5),glow,neon,nil,.22)
  deco(auxArm,F(0,-.58,-.36)*A(-.48,0,0),V(.42,.04,.06),brass,metal)
  deco(auxArm,F(0,-.68,-.53)*A(-.48,0,0),V(.78,.07,.06),brass,metal)
 end

 return body
end

local function agent(name,role,x,z,dx,dz,coat,lines)
 local m=server and Instance.new("Model") or staff:WaitForChild(name)
 local startV=base+V(x,12,z)
 local startDir=(dx~=0 or dz~=0) and V(dx,0,dz) or V(1,0,0)
 local startFrame=CFrame.lookAt(startV,startV+startDir)*F(0,3.04,0)
 local pal=PALETTES[name] or PALETTES.Nell
 local body,chassis
 local chassisWeld,wHead,wAntL,wAntR,wThighL,wThighR,wShinL,wShinR,wArmL,wArmR,wForeL,wForeR,wAux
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
 wAux=getWeld("AuxArm")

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

  -- Role-distinct articulated accessory arm presentation.
  local auxPitch,auxYaw,auxRoll
  local auxType=pal.aux
  if auxType=="espresso" then
   -- Level, steady espresso service presentation.
   auxPitch=.44+.03*math.sin(now*1.8+seed)+(.48+.04*math.sin(now*2.3+seed))*talkMix
   auxYaw=.30+.24*talkMix+.03*math.cos(now*1.6+seed)
   auxRoll=.46-.14*talkMix+.02*math.sin(now*2.1+seed)
  elseif auxType=="scanner" then
   -- Smooth diagnostic sweep arc.
   auxPitch=.52+.16*math.sin(now*2.2+seed)+.42*talkMix
   auxYaw=.28+.24*math.sin(now*1.5+seed)+.22*talkMix
   auxRoll=.44-.16*talkMix+.06*math.sin(now*2.8+seed)
  elseif auxType=="astrolabe" then
   -- Serene celestial pan & elevation.
   auxPitch=.58+.14*math.sin(now*1.1+seed)+.48*talkMix
   auxYaw=.36+.22*math.cos(now*.85+seed)+.18*talkMix
   auxRoll=.48-.16*talkMix+.05*math.sin(now*1.4+seed)
  else
   -- Poised concierge holo-tray / tablet presentation.
   auxPitch=.48+.06*math.sin(now*2.1+seed)+(.52+.08*math.sin(now*3.0+seed))*talkMix
   auxYaw=.30+.28*talkMix+.05*math.cos(now*1.7+seed)
   auxRoll=.46-.18*talkMix+.03*math.sin(now*2.6+seed)
  end
  if wAux then wAux.C0=F(.74,.62,.42)*A(auxPitch,auxYaw,auxRoll) end
 end)
end

local function bindStaff()
 if not server then staff=workspace:WaitForChild("Hotel staff") end
 agent("Nell","Concierge",-11,32,0,0,"bc875e",{"Welcome to Aster Hotel.","Your room stays reserved until you leave.","The glass elevator is at the east end of the corridor."})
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
   hdr.Text="PIP  •  FLIGHT CREW"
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
   bb.Parent=body
   return {bb=bb,label=txt,lastText=""}
  end)
  return ok and gui or nil
 end

 local function recordPart(rig,name,initBase)
  local inst=rig:FindFirstChild(name,true)
  if not inst then return nil end
  local okCF,cf=pcall(function() return inst.IsA and inst:IsA("BasePart") and inst.CFrame or nil end)
  if not okCF or not cf then return nil end
  local rel=initBase:ToObjectSpace(cf)
  local sz=inst.Size or V(1,1,1)
  local okT,tr=pcall(function() return inst.Transparency end)
  return {
   part=inst,
   rel=rel,
   size=sz,
   baseTrans=(okT and type(tr)=="number") and tr or 0,
  }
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
       if okPos and origin then
        local initBase=F(origin)
        local torso=recordPart(rig,"PipTorso",initBase)
        local head=recordPart(rig,"PipHead",initBase)
        local armL=recordPart(rig,"PipArmL",initBase)
        local armR=recordPart(rig,"PipArmR",initBase)
        local ant1=recordPart(rig,"PipAnt1",initBase)
        local ant2=recordPart(rig,"PipAnt2",initBase)
        local ring=recordPart(rig,"PipRing",initBase)
        local holo=recordPart(rig,"PipHolo",initBase)
        local shoulderL,shoulderR,headPivot,ant1Pivot,ant2Pivot
        if armL then
         local sp=armL.rel.Position+V(0,armL.size.Y*.42,0)
         shoulderL={pivot=F(sp),offset=F(sp):ToObjectSpace(armL.rel)}
        end
        if armR then
         local sp=armR.rel.Position+V(0,armR.size.Y*.42,0)
         shoulderR={pivot=F(sp),offset=F(sp):ToObjectSpace(armR.rel)}
        end
        if head then
         local hp=head.rel.Position+V(0,-head.size.Y*.35,0)
         headPivot={pivot=F(hp),offset=F(hp):ToObjectSpace(head.rel)}
         if ant1 then
          local ap=ant1.rel.Position+V(0,-ant1.size.Y*.45,0)
          ant1Pivot={pivotFromHead=F(hp):ToObjectSpace(F(ap)),offset=F(ap):ToObjectSpace(ant1.rel)}
         end
         if ant2 then
          local ap=ant2.rel.Position+V(0,-ant2.size.Y*.45,0)
          ant2Pivot={pivotFromHead=F(hp):ToObjectSpace(F(ap)),offset=F(ap):ToObjectSpace(ant2.rel)}
         end
        end
        local bubble=makePipBubble(body)
        pipBots[i]={
         body=body,
         rig=rig,
         origin=origin,
         seed=i*1.37,
         torso=torso,
         head=head,
         headPivot=headPivot,
         armL=armL,
         armR=armR,
         shoulderL=shoulderL,
         shoulderR=shoulderR,
         ant1=ant1,
         ant2=ant2,
         ant1Pivot=ant1Pivot,
         ant2Pivot=ant2Pivot,
         ring=ring,
         holo=holo,
         bubble=bubble,
         curYaw=0,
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
  local lerpA=1-math.exp(-dt*6.5)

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
     -- Nearest player within 24 studs for head tracking & wave proximity.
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

     -- Strictly stationary at post: only local hover bob ±0.24 studs.
     local bob=math.sin(now*2.3+seed)*.24
     local baseCF=F(origin.X,origin.Y+bob,origin.Z)
     if bot.torso and bot.torso.part.Parent then
      pcall(function() bot.torso.part.CFrame=baseCF*bot.torso.rel end)
     end

     -- Smooth head tracking toward nearest player within 24 studs.
     local targetYaw=0
     if nearPos then
      targetYaw=math.clamp(math.atan2(nearPos.X-origin.X,nearPos.Z-origin.Z),-1.15,1.15)
     else
      targetYaw=.14*math.sin(now*.7+seed)
     end
     bot.curYaw+=(targetYaw-bot.curYaw)*lerpA
     local headPitch=.05*math.sin(now*(chatActive and 4.2 or 1.4)+seed)
     local headRot=A(headPitch,bot.curYaw,0)
     if bot.head and bot.headPivot and bot.head.part.Parent then
      local headCF=baseCF*bot.headPivot.pivot*headRot
      pcall(function() bot.head.part.CFrame=headCF*bot.headPivot.offset end)
      -- Antennas wiggle atop the tracked head.
      local wAmp=chatActive and .26 or .11
      if bot.ant1 and bot.ant1Pivot and bot.ant1.part.Parent then
       local a1=A(math.sin(now*4.5+seed)*wAmp,0,math.cos(now*3.9+seed)*wAmp)
       pcall(function() bot.ant1.part.CFrame=headCF*bot.ant1Pivot.pivotFromHead*a1*bot.ant1Pivot.offset end)
      end
      if bot.ant2 and bot.ant2Pivot and bot.ant2.part.Parent then
       local a2=A(-math.sin(now*5.1+seed+.8)*wAmp,0,-math.cos(now*4.3+seed)*wAmp)
       pcall(function() bot.ant2.part.CFrame=headCF*bot.ant2Pivot.pivotFromHead*a2*bot.ant2Pivot.offset end)
      end
     end

     -- Articulated arms: Idle sway / Wave / Point / Explain.
     local rxL,ryL,rzL=0,0,0
     local rxR,ryR,rzR=0,0,0
     if emote=="Wave" then
      rxL=-.16*math.sin(now*2.1+seed)
      rzL=.06+.04*math.sin(now*1.8+seed)
      rxR=-2.32+.08*math.sin(now*3.2+seed)
      rzR=-.34+.38*math.sin(now*7.2+seed)
     elseif emote=="Point" then
      rxL=-.32+.08*math.sin(now*2.4+seed)
      rzL=.12
      rxR=-1.52+.07*math.sin(now*2.8+seed)
      ryR=bot.curYaw*.6
      rzR=-.08
     elseif emote=="Explain" then
      rxL=-.95+.28*math.sin(now*4.2+seed)
      rzL=.28+.18*math.cos(now*3.6+seed)
      rxR=-1.05+.28*math.sin(now*4.6+seed+1.4)
      rzR=-.28-.18*math.cos(now*3.9+seed+1.1)
     else
      rxL=.11*math.sin(now*1.7+seed)
      rzL=.05*math.cos(now*1.3+seed)
      rxR=-.11*math.sin(now*1.7+seed)
      rzR=-.05*math.cos(now*1.3+seed)
     end
     if bot.armL and bot.shoulderL and bot.armL.part.Parent then
      pcall(function()
       bot.armL.part.CFrame=baseCF*bot.shoulderL.pivot*A(rxL,ryL,rzL)*bot.shoulderL.offset
      end)
     end
     if bot.armR and bot.shoulderR and bot.armR.part.Parent then
      pcall(function()
       bot.armR.part.CFrame=baseCF*bot.shoulderR.pivot*A(rxR,ryR,rzR)*bot.shoulderR.offset
      end)
     end

     -- Glow ring pulse beneath droid.
     if bot.ring and bot.ring.part.Parent then
      pcall(function()
       bot.ring.part.CFrame=baseCF*bot.ring.rel
       if chatActive then
        bot.ring.part.Transparency=math.clamp(.06+.12*math.sin(now*8.2+seed),0,1)
       else
        bot.ring.part.Transparency=math.clamp(.24+.16*math.sin(now*3.0+seed),0,1)
       end
      end)
     end

     -- Hologram panel pulse bright when chatting, subtle when idle.
     if bot.holo and bot.holo.part.Parent then
      pcall(function()
       local hBob=math.sin(now*3.1+seed)*.09
       bot.holo.part.CFrame=baseCF*F(0,hBob,0)*bot.holo.rel*A(0,math.sin(now*1.6+seed)*.22,0)
       if chatActive then
        bot.holo.part.Transparency=math.clamp(.18+.14*math.sin(now*6.8+seed),0,1)
       else
        bot.holo.part.Transparency=math.clamp(.86+.06*math.sin(now*2.0+seed),0,1)
       end
      end)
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
