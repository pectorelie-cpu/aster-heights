local pl=game.Players.LocalPlayer
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local run=game:GetService("RunService")
local tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local base=V(0,1600,0)
local life={}
local hotel=false
local ready=false
local function relCF(baseCF,targetCF)
 return baseCF.ToObjectSpace and baseCF:ToObjectSpace(targetCF) or targetCF
end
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

 -- Server/prompt invisible anchor + welded visual root (eliminates 8 Hz server-client fighting).
 local body=buildPart(m,"Body",V(1.5,1.8,1.0),obs,porcelain,nil,1)
 body.Anchored=true
 body.Massless=false
 body.CFrame=initFrame

 local chassis=buildPart(m,"Chassis",V(1.36,1.56,.88),obs,porcelain,nil,1)
 chassis.CFrame=initFrame
 makeWeld("ChassisWeld",body,chassis,F(),body)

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
 local body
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
   local stride=(dx==0 and dz==0 or now<untilTime) and 0 or math.sin(phase*5.7)*math.abs(math.cos(phase*.32))*.54
   -- Server ONLY updates body.CFrame (for ProximityPrompt & range checks); limb welds stay untouched!
   body.CFrame=cf*F(0,3.04+.11*math.abs(stride)+.02*math.sin(phase*2),0)
  end)
  return
 end

 -- Client: resolve ChassisWeld and animated limb welds once, then drive smoothly at 60/120 FPS.
 body=m:WaitForChild("Body")
 chassisWeld=body:WaitForChild("ChassisWeld")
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
 local talkMix=0
 local walkAmp=0

 table.insert(residents,function(root,dt)
  dt=math.min(dt or (1/60),.1)
  local now=clock()
  local resume=m:GetAttribute("Resume") or 0
  local phase=(m:GetAttribute("Phase") or 0)+math.max(0,now-resume)
  local untilTime=resume
  local amount=math.sin(phase*.32)
  local v=base+V(x+dx*amount,12,z+dz*amount)
  local dist=(root.Position-v).Magnitude
  if dist>220 then return end

  local talking=now<untilTime
  local targetTalk=talking and 1 or 0
  talkMix+=(targetTalk-talkMix)*(1-math.exp(-dt*7.5))

  local dir=V(dx,0,dz)*math.cos(phase*.32)
  local focus=m:GetAttribute("Focus")
  if focus and talking then dir=(focus-v)*V(1,0,1) end
  if dir.Magnitude<.01 then dir=V(1,0,0) end
  local targetYaw=math.atan2(-dir.X,-dir.Z)
  local yawDiff=math.atan2(math.sin(targetYaw-smoothYaw),math.cos(targetYaw-smoothYaw))
  smoothYaw+=yawDiff*(1-math.exp(-dt*(talking and 7 or 5.5)))

  local isPatrol=(dx~=0 or dz~=0)
  local moving=(isPatrol and not talking) and math.abs(math.cos(phase*.32)) or 0
  walkAmp+=(moving-walkAmp)*(1-math.exp(-dt*8))
  local stride=math.sin(phase*5.7)*walkAmp*.54

  local beat=math.floor(phase*5.7/math.pi)
  if beat~=foot and mix and ready and dist<22 and not talking and isPatrol then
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

  local frame=F(v.X,v.Y,v.Z)*A(0,smoothYaw,0)*F(0,3.04+.11*math.abs(stride)+.024*math.sin(now*2.1+seed),0)*A(-.045*walkAmp,0,.02*math.sin(now*1.9+seed)*talkMix)
  -- Cancel out 8 Hz server body.CFrame snaps so the droid glides at full 60/120 FPS!
  if chassisWeld then chassisWeld.C0=relCF(body.CFrame,frame) end

  -- Smooth head scan/nod & opposing antenna oscillation.
  local headPitch=(.07*math.sin(now*5.2+seed))*talkMix+(.025*math.sin(now*1.4+seed))*(1-talkMix)
  local headYaw=(.08*math.sin(now*1.1+seed))*(1-talkMix)+(.11*math.sin(now*2.6+seed))*talkMix
  local headRoll=.05*math.sin(now*2.2+seed)*talkMix
  if wHead then wHead.C0=F(0,1.62,0)*A(headPitch,headYaw,headRoll) end

  local talkBoost=1+1.3*talkMix
  local wL=math.sin(now*5.2+seed)*.24*talkBoost
  local wR=math.cos(now*6.4+seed)*.28*talkBoost
  if wAntL then wAntL.C0=F(-.42,.54,.08)*A(wL*.55,0,.2+wL) end
  if wAntR then wAntR.C0=F(.42,.51,.08)*A(wR*.55,0,-.2+wR) end

  -- 2-segment articulated legs.
  local aL=stride*-1
  local aR=stride*1
  if wThighL then wThighL.C0=F(-.36,-.82,0)*A(aL,0,0) end
  if wShinL then wShinL.C0=F(0,-1.02,0)*A(-math.max(0,aL)*.82-.04*walkAmp,0,0) end
  if wThighR then wThighR.C0=F(.36,-.82,0)*A(aR,0,0) end
  if wShinR then wShinR.C0=F(0,-1.02,0)*A(-math.max(0,aR)*.82-.04*walkAmp,0,0) end

  -- 2-segment articulated arms with graceful eased welcoming wave on right arm.
  if wArmL then wArmL.C0=F(-.96,.62,0)*A(-aL*.9+.06*talkMix,0,-.13-.04*math.sin(now*1.8+seed)) end
  if wForeL then wForeL.C0=F(0,-.92,0)*A(.24+.14*talkMix+.08*math.max(0,-aL),0,0) end
  if wArmR then wArmR.C0=F(.96,.62,0)*A(-aR*.9*(1-talkMix)+.2*talkMix,0,.13+.92*talkMix) end
  if wForeR then wForeR.C0=F(0,-.92,0)*A(.24+.1*talkMix,0,(1.68+.28*math.sin(now*7.4))*talkMix) end

  -- Role-distinct articulated accessory arm (presents holo-tray / cup / scanner / astrolabe when talking).
  local auxPitch=.48+.12*math.sin(now*2.8+seed)+(.56+.18*math.sin(now*4.5+seed))*talkMix
  local auxYaw=.32+.28*talkMix+.08*math.cos(now*2.1+seed)
  local auxRoll=.46-.18*talkMix+.06*math.sin(now*3.1+seed)
  if wAux then wAux.C0=F(.74,.62,.42)*A(auxPitch,auxYaw,auxRoll) end
 end)
end

local function bindStaff()
 if not server then staff=workspace:WaitForChild("Hotel staff") end
 agent("Nell","Concierge",-11,32,0,0,"bc875e",{"Welcome to Aster Hotel.","Your room stays reserved until you leave.","The glass elevator is at the east end of the corridor."})
 agent("Sol","Barista",-33,31,0,7,"e8d9bd",{"Fresh coffee, right this way.","The machines are by the windows. Help yourself!","My favorite? Alba, no sugar."})
 agent("Ivo","Maintenance",6,45,0,8,"c97941",{"Good to see you.","Take the elevator to the roof garden for a view of the skyline."})
 agent("Mina","Astronomer",41,22,9,0,"648592",{"Looking for the freighters?","Try the telescope beside the traffic board."})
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
