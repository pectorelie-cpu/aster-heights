local pl=game.Players.LocalPlayer
local input=game:GetService("UserInputService")
local run=game:GetService("RunService")
local signal=game.ReplicatedStorage:WaitForChild("AsterSignal")
local prompts=game:GetService("ProximityPromptService")
local CB
local function getCB()
 if CB then return CB end
 local m=game.ReplicatedStorage:FindFirstChild("CapitalBlocks")
 if m then
  local ok,mod=pcall(require,m)
  if ok and type(mod)=="table" then CB=mod end
 end
 return CB
end
local function unitVec(v,fallback)
 if typeof(v)=="Vector3" and v.Magnitude>1e-4 then return v.Unit end
 return fallback or Vector3.new(0,0,-1)
end
local DEFAULT_CH_LABELS={"DRILL","COFFEE LAB","LIGHTS","SHIELD"}
local CH_COLORS={"68ede7","ffb971","66e896","c6a4ff"}
local function computeSeatActionLabels(shipModel,seatModIdx)
 local labels={}
 for i=1,4 do
  labels[i]=string.format("[%d] %s",i,DEFAULT_CH_LABELS[i])
 end
 if not shipModel then return labels end
 local modKinds={}
 for _,p in shipModel:GetChildren() do
  local idx=p:GetAttribute("Module")
  local kind=p:GetAttribute("ModuleKind")
  if idx and kind and not modKinds[idx] then
   modKinds[idx]=kind
  end
 end
 local raw=shipModel:GetAttribute("Wiring")
 if type(raw)~="string" or raw=="" then return labels end
 local cb=getCB()
 local picked={}
 local function assign(dst,ch)
  if ch<1 or ch>4 or picked[ch] then return end
  local kind=modKinds[dst]
  if not kind then return end
  local lbl=(cb and cb.actionLabel and cb.actionLabel(kind)) or nil
  if type(lbl)=="string" and lbl~="" then
   labels[ch]=string.format("[%d] %s",ch,lbl)
   picked[ch]=true
  end
 end
 local foundForSeat=false
 for seg in string.gmatch(raw,"[^;]+") do
  local s,d,c=string.match(seg,"^(%d+):(%d+):(%d+)$")
  if s and d and c then
   local src,dst,ch=tonumber(s),tonumber(d),tonumber(c)
   if seatModIdx~=nil and src==seatModIdx then
    foundForSeat=true
    assign(dst,ch)
   end
  end
 end
 if not foundForSeat and seatModIdx==nil then
  for seg in string.gmatch(raw,"[^;]+") do
   local s,d,c=string.match(seg,"^(%d+):(%d+):(%d+)$")
   if s and d and c then
    assign(tonumber(d),tonumber(c))
   end
  end
 end
 return labels
end
local function findAvailableTurrets(shipModel,seatModIdx,role)
 local out={}
 if not shipModel then return out end
 local byMod={}
 for _,p in shipModel:GetChildren() do
  if p:IsA("BasePart") then
   local mIdx=p:GetAttribute("Module")
   local kind=p:GetAttribute("ModuleKind")
   if mIdx and kind and kind>=74 and kind<=77 then
    local e=byMod[mIdx]
    if not e then
     e={modIdx=mIdx,kind=kind,heads={},barrels={},anchor=nil}
     byMod[mIdx]=e
    end
    if p.Name=="TurretHead" then
     table.insert(e.heads,p)
     if not e.anchor then e.anchor=p end
    elseif p.Name=="TurretBarrel" then
     table.insert(e.barrels,p)
    elseif not e.anchor then
     e.anchor=p
    end
   end
  end
 end
 local wired={}
 local raw=shipModel:GetAttribute("Wiring")
 if seatModIdx~=nil and type(raw)=="string" and raw~="" then
  for seg in string.gmatch(raw,"[^;]+") do
   local s,d=string.match(seg,"^(%d+):(%d+):(%d+)$")
   if s and d and tonumber(s)==seatModIdx then
    local dst=tonumber(d)
    if byMod[dst] then wired[dst]=true end
   end
  end
 end
 local allowAll=(role=="Pilot" or role=="CoPilot" or role=="Gunner")
 local wiredIdx,otherIdx={},{}
 for mIdx in byMod do
  if wired[mIdx] then table.insert(wiredIdx,mIdx)
  elseif allowAll then table.insert(otherIdx,mIdx) end
 end
 table.sort(wiredIdx)
 table.sort(otherIdx)
 for _,mIdx in wiredIdx do
  local e=byMod[mIdx]
  if not e.anchor then e.anchor=e.barrels[1] end
  if e.anchor then table.insert(out,e) end
 end
 if allowAll then
  for _,mIdx in otherIdx do
   local e=byMod[mIdx]
   if not e.anchor then e.anchor=e.barrels[1] end
   if e.anchor then table.insert(out,e) end
  end
 end
 return out
end
local function hasBit(mask,ch)
 return math.floor((mask or 0)/(2^(ch-1)))%2==1
end
local function toggleBit(mask,ch)
 local b=2^(ch-1)
 if math.floor(mask/b)%2==1 then return mask-b end
 return mask+b
end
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
local turretCamOn=false
local function holoBadge(x,y,w,h,strokeHex)
 local a=Instance.new("TextLabel",gui)
 a.BackgroundColor3=Color3.fromHex("060d14") a.BackgroundTransparency=.34 a.BorderSizePixel=0
 a.TextColor3=Color3.fromHex("84f5ed") a.Font=Enum.Font.Code a.TextScaled=true
 a.Position=UDim2.fromScale(x,y) a.Size=UDim2.fromScale(w,h)
 local corner=Instance.new("UICorner",a) corner.CornerRadius=UDim.new(0,3)
 local stroke=Instance.new("UIStroke",a) stroke.Thickness=1 stroke.Color=Color3.fromHex(strokeHex or "84f5ed") stroke.Transparency=.58 stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 Instance.new("UITextSizeConstraint",a).MaxTextSize=12
 return a,stroke
end
local perfBadge,perfStroke=holoBadge(.018,.03,.158,.044,"ffb971")
perfBadge.Text="MAX 65\nWEIGHT 0.0t • BOOST 0"
perfBadge.TextColor3=Color3.fromHex("eef1e8")
local o2Badge,o2Stroke=holoBadge(.824,.03,.158,.044,"84f5ed")
o2Badge.Text="AIR: SHIP SAFE"
local pipeWarnPill,pipeWarnStroke=holoBadge(.018,.080,.158,.034,"ffb971")
pipeWarnPill.TextColor3=Color3.fromHex("ffb971")
pipeWarnPill.Visible=false
local function friendlyPilotPipeWarn(raw)
 local s=string.upper(tostring(raw or ""))
 if string.find(s,"DRILL") then return "PIPE: DRILL → CARGO"
 elseif string.find(s,"FUEL") then return "PIPE: FUEL → ENGINE"
 elseif string.find(s,"O2") or string.find(s,"OXYGEN") then return "PIPE: O2 → COCKPIT"
 end
 return "PIPE: CHECK PIPES!"
end
local function updateHoloBadges(s18)
 if not s18 then return end
 local s15=s18[15]
 local s14=s18[14]
 if type(s15)=="table" then
  local mass=tonumber(s15[1]) or 0
  local maxS=math.round(tonumber(s15[2]) or 65)
  local acc=math.round(tonumber(s15[3]) or 0)
  perfBadge.Text=string.format("MAX %d\nWEIGHT %.1ft • BOOST %d",maxS,mass,acc)
  perfStroke.Color=Color3.fromHex(maxS>=450 and "66e896" or "ffb971")
  local code=tostring(s15[4] or "SHIP_O2")
  if code=="BAY" then
   o2Badge.Text="ASTER BAY: FRESH AIR"
   o2Badge.TextColor3=Color3.fromHex("66e896")
   o2Stroke.Color=Color3.fromHex("66e896")
  elseif code=="DOME" then
   o2Badge.Text="DOME: FRESH AIR"
   o2Badge.TextColor3=Color3.fromHex("66e896")
   o2Stroke.Color=Color3.fromHex("66e896")
  elseif code=="AETHERIA" then
   o2Badge.Text="AETHERIA: FRESH AIR"
   o2Badge.TextColor3=Color3.fromHex("66e896")
   o2Stroke.Color=Color3.fromHex("66e896")
  elseif code=="JAVA-7" or code=="AETHER-9" or code=="BREATHABLE" then
   o2Badge.Text=code=="BREATHABLE" and "FRESH AIR!" or (code..": FRESH AIR!")
   o2Badge.TextColor3=Color3.fromHex("66e896")
   o2Stroke.Color=Color3.fromHex("66e896")
  elseif code=="OBSIDIAN RIFT" or code=="BLACK MARKET" then
   o2Badge.Text="BLACK MARKET (TIER V): AIR OK"
   o2Badge.TextColor3=Color3.fromHex("ff3b6b")
   o2Stroke.Color=Color3.fromHex("ff3b6b")
  elseif code=="NO_O2" or code=="NOVA-9" or code=="CRYO-4" or code=="PYRO-X" or code=="TOXIC_NO_O2" then
   local pTag=(code=="NO_O2" or code=="TOXIC_NO_O2") and "NO AIR!" or (code..": NO AIR!")
   o2Badge.Text=pTag
   o2Badge.TextColor3=Color3.fromHex("ffb971")
   o2Stroke.Color=Color3.fromHex("ffb971")
  elseif code=="VACUUM" then
   o2Badge.Text="SPACE: NO AIR"
   o2Badge.TextColor3=Color3.fromHex("ff6758")
   o2Stroke.Color=Color3.fromHex("ff6758")
  else
   o2Badge.Text="AIR: SHIP SAFE"
   o2Badge.TextColor3=Color3.fromHex("84f5ed")
   o2Stroke.Color=Color3.fromHex("84f5ed")
  end
  local pMsg
  if s15[5]==false then pMsg="PIPE: DRILL → CARGO"
  elseif s15[6]==false then pMsg="PIPE: FUEL → ENGINE"
  elseif s15[7]==false then pMsg="PIPE: O2 → COCKPIT"
  elseif type(s14)=="table" and s14[7]==false then pMsg=friendlyPilotPipeWarn(s14[8])
  end
  if pMsg then
   pipeWarnPill.Text=pMsg
   pipeWarnPill.TextColor3=Color3.fromHex("ffb971")
   pipeWarnStroke.Color=Color3.fromHex("ffb971")
   pipeWarnPill.Visible=not turretCamOn
  else
   pipeWarnPill.Visible=false
  end
 else
  pipeWarnPill.Visible=type(s14)=="table" and s14[7]==false and not turretCamOn
  if pipeWarnPill.Visible then pipeWarnPill.Text=friendlyPilotPipeWarn(s14[8]) end
 end
end
local cockpit=false
local canopy=Instance.new("Model")
local deck=require(script.Parent:WaitForChild("FlightDeck"))
local draw,hide=deck.new(canopy)
local manifest,refresh=deck.manifest(gui)
local bins
local rescue=readout(.82)
rescue.Visible=false
local hold=0
local pendingReload=false
local pendingTriggerCh=nil
local pilotSeatMod=nil
local pilotTurrets={}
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
local crewShipModel=nil
local crewSeatMod=nil
local crewTurrets={}
local crewRole="Crew"
local crewNextSend=0
local crewReloadReq=false
local crewTriggerCh=nil
local coPilotRequest=false
local coPilotAutoLand=false
local A_CENTER=Vector3.new(2200,2650,-3200)
local BM_CENTER=Vector3.new(-18500,28500,-135000)
local BM_NAME="OBSIDIAN RIFT"
local BM_PAD_RAD=260
local P_LIST={
 {name="NOVA-9",center=Vector3.new(0,2200,-10000),rad=560,soi=1500},
 {name="JAVA-7",center=Vector3.new(-6500,2400,-6800),rad=500,soi=1400},
 {name="CRYO-4",center=Vector3.new(16500,17800,-24500),rad=1050,soi=2600},
 {name="PYRO-X",center=Vector3.new(-21500,-14500,-26500),rad=1280,soi=3100},
 {name="AETHER-9",center=Vector3.new(21500,11800,28000),rad=1450,soi=3500},
}
local navTargets={"AUTO"}
local navTargetIdx=1
do
 local okO,orig=pcall(function()return require(game.ReplicatedStorage.Origins)end)
 if okO and type(orig)=="table" then
  if type(orig.station)=="table" and type(orig.station.center)=="table" then
   local c=orig.station.center
   A_CENTER=Vector3.new(c[1],c[2],c[3])
  end
  if type(orig.blackMarket)=="table" and type(orig.blackMarket.center)=="table" then
   local bc=orig.blackMarket.center
   BM_CENTER=Vector3.new(bc[1],bc[2],bc[3])
   BM_NAME=orig.blackMarket.name or BM_NAME
   BM_PAD_RAD=orig.blackMarket.padRadius or BM_PAD_RAD
  end
  if type(orig.planets)=="table" and #orig.planets>0 then
   local list={}
   for _,p in orig.planets do
    if type(p)=="table" and type(p.center)=="table" then
     table.insert(list,{name=p.name or "PLANET",center=Vector3.new(p.center[1],p.center[2],p.center[3]),rad=p.radius or 500,soi=p.soi or 1500})
    end
   end
   if #list>0 then P_LIST=list end
  elseif type(orig.planet)=="table" and type(orig.planet.center)=="table" then
   local p=orig.planet
   P_LIST[1]={name=p.name or "NOVA-9",center=Vector3.new(p.center[1],p.center[2],p.center[3]),rad=p.radius or 560,soi=p.soi or 1500}
  end
 end
 for _,p in P_LIST do table.insert(navTargets,p.name) end
 table.insert(navTargets,BM_NAME)
 table.insert(navTargets,"AETHERIA")
 table.insert(navTargets,"ASTER BAY")
end
local function cycleNavTarget()
 local hasBM=pl:GetAttribute("BlackMarketMap")==true
 local chosen="AUTO"
 for _=1,#navTargets do
  navTargetIdx=(navTargetIdx%#navTargets)+1
  local cand=navTargets[navTargetIdx]
  if cand~=BM_NAME or hasBM then
   chosen=cand
   break
  end
 end
 pl:SetAttribute("NavTarget",chosen=="AUTO" and nil or chosen)
 gearHintText="NAV: "..chosen
 gearHintUntil=os.clock()+2.2
end
local gearHintText=""
local gearHintUntil=0
local pipeWarnText=""
local pipeWarnUntil=0
local lastPipeWarn=""

-- === SHARED TURRET OPTICS OVERLAY (PILOT, CO-PILOT, GUNNER, WIRED CREW) ===
local turretGui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
turretGui.Name="TurretOpticsGui" turretGui.ResetOnSpawn=false turretGui.Enabled=false
local function opticBox(parent,x,y,w,h,hex,trans)
 local f=Instance.new("Frame",parent)
 f.BorderSizePixel=0 f.BackgroundColor3=Color3.fromHex(hex) f.BackgroundTransparency=trans or 0
 f.Position=UDim2.fromScale(x,y) f.Size=UDim2.fromScale(w,h)
 return f
end
-- Subtle corner framing brackets
for _,sx in {0,1} do
 for _,sy in {0,1} do
  local bx=sx==0 and .04 or .92
  local by=sy==0 and .06 or .935
  opticBox(turretGui,bx,by,.04,.003,"68ede7",.55)
  local vx=sx==0 and .04 or .958
  local vy=sy==0 and .06 or .865
  opticBox(turretGui,vx,vy,.002,.073,"68ede7",.55)
 end
end
local opticTop=opticBox(turretGui,.24,.032,.52,.056,"060d14",.24)
Instance.new("UICorner",opticTop).CornerRadius=UDim.new(0,3)
local opticTopStroke=Instance.new("UIStroke",opticTop)
opticTopStroke.Thickness=1 opticTopStroke.Color=Color3.fromHex("68ede7") opticTopStroke.Transparency=.48
local opticTitle=Instance.new("TextLabel",opticTop)
opticTitle.BackgroundTransparency=1 opticTitle.Position=UDim2.fromScale(.02,.08) opticTitle.Size=UDim2.fromScale(.34,.84)
opticTitle.Font=Enum.Font.Code opticTitle.TextScaled=true opticTitle.TextXAlignment=Enum.TextXAlignment.Left
opticTitle.TextColor3=Color3.fromHex("e6f0f5") opticTitle.Text="TURRET 1/1"
Instance.new("UITextSizeConstraint",opticTitle).MaxTextSize=15
local opticAmmo=Instance.new("TextLabel",opticTop)
opticAmmo.BackgroundTransparency=1 opticAmmo.Position=UDim2.fromScale(.37,.08) opticAmmo.Size=UDim2.fromScale(.36,.84)
opticAmmo.Font=Enum.Font.Code opticAmmo.TextScaled=true
opticAmmo.TextColor3=Color3.fromHex("68ede7") opticAmmo.Text="AMMO: 0 / 0"
Instance.new("UITextSizeConstraint",opticAmmo).MaxTextSize=15
local opticReloadBadge=Instance.new("TextLabel",opticTop)
opticReloadBadge.BackgroundColor3=Color3.fromHex("331a0d") opticReloadBadge.BackgroundTransparency=.15 opticReloadBadge.BorderSizePixel=0
opticReloadBadge.Position=UDim2.fromScale(.75,.16) opticReloadBadge.Size=UDim2.fromScale(.23,.68)
opticReloadBadge.Font=Enum.Font.Code opticReloadBadge.TextScaled=true
opticReloadBadge.TextColor3=Color3.fromHex("f5b864") opticReloadBadge.Text="RELOADING..."
opticReloadBadge.Visible=false
Instance.new("UICorner",opticReloadBadge).CornerRadius=UDim.new(0,2)
local orbStroke=Instance.new("UIStroke",opticReloadBadge)
orbStroke.Thickness=1 orbStroke.Color=Color3.fromHex("f5b864") orbStroke.Transparency=.25
Instance.new("UITextSizeConstraint",opticReloadBadge).MaxTextSize=13
local opticBot=opticBox(turretGui,.20,.908,.60,.046,"060d14",.26)
Instance.new("UICorner",opticBot).CornerRadius=UDim.new(0,3)
local opticBotStroke=Instance.new("UIStroke",opticBot)
opticBotStroke.Thickness=1 opticBotStroke.Color=Color3.fromHex("68ede7") opticBotStroke.Transparency=.58
local opticBotText=Instance.new("TextLabel",opticBot)
opticBotText.BackgroundTransparency=1 opticBotText.Size=UDim2.fromScale(1,1)
opticBotText.Font=Enum.Font.Code opticBotText.TextScaled=true opticBotText.TextColor3=Color3.fromHex("b8eee8")
opticBotText.Text="[LMB] FIRE   •   [R] RELOAD   •   [Q/E] NEXT TURRET   •   [T] EXIT CAM"
Instance.new("UITextSizeConstraint",opticBotText).MaxTextSize=14
local opticCross=Instance.new("Frame",turretGui)
opticCross.BackgroundTransparency=1 opticCross.AnchorPoint=Vector2.new(.5,.5)
opticCross.Position=UDim2.fromScale(.5,.5) opticCross.Size=UDim2.fromOffset(76,76)
local opticCrossParts={}
local function cBar(x,y,w,h,hex)
 local f=Instance.new("Frame",opticCross)
 f.BorderSizePixel=0 f.BackgroundColor3=Color3.fromHex(hex) f.BackgroundTransparency=.1
 f.Position=UDim2.fromOffset(x,y) f.Size=UDim2.fromOffset(w,h)
 table.insert(opticCrossParts,f)
 return f
end
cBar(0,37,24,2,"68ede7")
cBar(52,37,24,2,"68ede7")
cBar(37,0,2,24,"68ede7")
cBar(37,52,2,24,"68ede7")
local opticPip=Instance.new("Frame",opticCross)
opticPip.BorderSizePixel=0 opticPip.BackgroundColor3=Color3.fromHex("fff1d6")
opticPip.Position=UDim2.fromOffset(36,36) opticPip.Size=UDim2.fromOffset(4,4)
local opticStateLbl=Instance.new("TextLabel",opticCross)
opticStateLbl.BackgroundTransparency=1 opticStateLbl.Position=UDim2.fromOffset(-42,82) opticStateLbl.Size=UDim2.fromOffset(160,16)
opticStateLbl.Font=Enum.Font.Code opticStateLbl.TextSize=11 opticStateLbl.TextColor3=Color3.fromHex("68ede7")
opticStateLbl.TextStrokeTransparency=.7 opticStateLbl.Text="OPTICS LOCKED"

local turretIdx=1
local turretList={}
local turretShip=nil
local turretYaw=0
local turretPitch=0
local turretAimDir=Vector3.new(0,0,-1)
local turretOldFov=70
local turretOldCamType=Enum.CameraType.Custom
local turretOldMouseBehavior=Enum.MouseBehavior.Default
local turretOldMouseIcon=true
local turretFiring=false

local function turretKindLabel(kind)
 if kind==74 then return "GATLING"
 elseif kind==75 then return "AUTOCANNON"
 elseif kind==76 then return "RAILGUN"
 elseif kind==77 then return "PD LASER"
 end
 return "TURRET"
end
local function alignTurretAngles(anchor)
 local look=anchor and anchor.CFrame.LookVector or Vector3.new(0,0,-1)
 local flat=math.sqrt(look.X*look.X+look.Z*look.Z)
 turretPitch=math.clamp(math.atan2(look.Y,math.max(flat,1e-4)),-0.35,1.35)
 turretYaw=math.atan2(-look.X,-look.Z)
 turretAimDir=unitVec(look)
end

-- Forward-declared UI helpers populated below
local pilotActionBar,pilotPills,pilotTurretBtn
local refreshPilotPills,refreshCrewPills
local visibleHull,visuals,oldFov,frame,craft,nextSend
local crewGui,crewBar,crewStroke,crewHead,turretReticle,crewPills,crewTurretBtn

local function stopTurretCam()
 if not turretCamOn then return end
 turretCamOn=false
 turretFiring=false
 turretGui.Enabled=false
 pcall(function() run:UnbindFromRenderStep("TurretCam") end)
 local net=game.ReplicatedStorage:FindFirstChild("VectorControl")
 if net then
  pcall(function()
   if gui.Enabled then
    net:FireServer(unitVec(shipRot and shipRot.LookVector or Vector3.new(0,0,-1)),false,false,false,false,0,false,false,0,false,false,chMask,false,turretAimDir,false,nil)
   else
    net:FireServer(Vector3.new(0,0,-1),false,false,false,false,0,false,false,0,false,false,crewMask,false,turretAimDir,false,nil)
   end
  end)
 end
 local cam=workspace.CurrentCamera
 if cam then
  cam.FieldOfView=turretOldFov or oldFov or 70
  if not gui.Enabled then
   cam.CameraType=Enum.CameraType.Custom
  end
 end
 if gui.Enabled then
  local ready=not char or not char:GetAttribute("Flying")
  info.Visible=not cockpit
  keys.Visible=not cockpit
  perfBadge.Visible=ready
  o2Badge.Visible=true
  if craft and craft[18] then updateHoloBadges(craft[18]) end
  if pilotActionBar then pilotActionBar.Visible=not manifest.Visible end
  if manifest.Visible then
   pl.CameraMode=Enum.CameraMode.Classic
   input.MouseBehavior=Enum.MouseBehavior.Default
   input.MouseIconEnabled=true
  else
   pl.CameraMode=Enum.CameraMode.LockFirstPerson
   input.MouseBehavior=Enum.MouseBehavior.LockCenter
   input.MouseIconEnabled=false
  end
 elseif crewGui and crewGui.Enabled then
  input.MouseBehavior=turretOldMouseBehavior or Enum.MouseBehavior.Default
  input.MouseIconEnabled=turretOldMouseIcon~=false
  if turretReticle then turretReticle.Visible=(crewRole=="Gunner") end
 else
  input.MouseBehavior=Enum.MouseBehavior.Default
  input.MouseIconEnabled=true
 end
end

local function cycleTurret(dir)
 if not turretCamOn or #turretList==0 then return end
 turretIdx=((turretIdx-1+dir)%#turretList)+1
 local t=turretList[turretIdx]
 if t and t.anchor and t.anchor.Parent then
  alignTurretAngles(t.anchor)
 end
end

local function updateTurretOpticsReadout(t)
 local ship=turretShip
 local total=#turretList
 opticTitle.Text=string.format("TURRET %d/%d  %s",turretIdx,math.max(1,total),turretKindLabel(t and t.kind))
 local loaded,reserve,reloading
 if ship and ship.Parent then
  if t and t.modIdx~=nil then
   loaded=ship:GetAttribute("TurretMag_"..tostring(t.modIdx))
  end
  if loaded==nil then loaded=ship:GetAttribute("AmmoLoaded") end
  reserve=ship:GetAttribute("AmmoReserve")
  reloading=ship:GetAttribute("AmmoReloading")==true
 end
 if (loaded==nil or reserve==nil) and gui.Enabled and craft and craft[18] and type(craft[18][14])=="table" then
  local s14=craft[18][14]
  if loaded==nil then loaded=s14[9] or s14[4] or 0 end
  if reserve==nil then reserve=s14[11] or 0 end
 end
 loaded=math.floor(loaded or 0)
 reserve=math.floor(reserve or 0)
 opticAmmo.Text=string.format("AMMO: %d / %d",loaded,reserve)
 opticAmmo.TextColor3=Color3.fromHex(loaded<=0 and "ff6758" or (reloading and "f5b864" or "68ede7"))
 opticReloadBadge.Visible=reloading==true
 local noFireReason=nil
 local isLaser=(t and t.kind==77)
 local s18=gui.Enabled and craft and craft[18]
 local s14=s18 and s18[14]
 if reloading then noFireReason="RELOADING"
 elseif not isLaser and loaded<=0 and reserve<=0 then noFireReason="OUT OF AMMO"
 elseif not isLaser and type(s14)=="table" and s14[7]==false and type(s14[8])=="string" and (string.find(string.upper(s14[8]),"WEAPON") or string.find(string.upper(s14[8]),"MUNITION") or string.find(string.upper(s14[8]),"AMMO")) then noFireReason="NEEDS AMMO PIPE"
 elseif s18 and (s18[9] or 1)<=0 then noFireReason="LOW ENERGY"
 end
 local col=Color3.fromHex(noFireReason and "f5b864" or (turretFiring and "ff6758" or "68ede7"))
 for _,p in opticCrossParts do p.BackgroundColor3=col end
 opticStateLbl.TextColor3=col
 opticStateLbl.Text=noFireReason or (turretFiring and "FIRING" or "OPTICS LOCKED")
end

local function startTurretCam(shipModel,list)
 if not shipModel or not list or #list==0 then return false end
 if turretCamOn then stopTurretCam() return false end
 turretShip=shipModel
 turretList=list
 turretIdx=math.clamp(turretIdx,1,#list)
 local t=list[turretIdx]
 if not (t and t.anchor and t.anchor.Parent) then return false end
 local cam=workspace.CurrentCamera
 turretOldFov=cam and cam.FieldOfView or 70
 turretOldCamType=cam and cam.CameraType or Enum.CameraType.Custom
 turretOldMouseBehavior=input.MouseBehavior
 turretOldMouseIcon=input.MouseIconEnabled
 if gui.Enabled then
  if manifest.Visible then
   manifest.Visible=false
  end
  visibleHull(true)
  visuals.Parent=nil
  canopy.Parent=nil
  hide()
  info.Visible=false
  keys.Visible=false
  perfBadge.Visible=false
  o2Badge.Visible=false
  pipeWarnPill.Visible=false
  if pilotActionBar then pilotActionBar.Visible=false end
 elseif crewGui and crewGui.Enabled and turretReticle then
  turretReticle.Visible=false
 end
 alignTurretAngles(t.anchor)
 turretCamOn=true
 turretGui.Enabled=true
 input.MouseBehavior=Enum.MouseBehavior.LockCenter
 input.MouseIconEnabled=false
 if cam then cam.FieldOfView=58 cam.CameraType=Enum.CameraType.Scriptable end
 updateTurretOpticsReadout(t)
 run:BindToRenderStep("TurretCam",Enum.RenderPriority.Camera.Value+35,function()
  if not turretCamOn or (not gui.Enabled and not crewGui.Enabled) then stopTurretCam() return end
  if gui.Enabled and ((not char or not char:GetAttribute("Flying")) or (craft and craft[6]=="TOUCHDOWN")) then stopTurretCam() return end
  if not turretShip or not turretShip.Parent then stopTurretCam() return end
  local cur=turretList[turretIdx]
  if not cur or not cur.anchor or not cur.anchor.Parent then
   local refreshed=findAvailableTurrets(turretShip,gui.Enabled and pilotSeatMod or crewSeatMod,gui.Enabled and "Pilot" or crewRole)
   turretList=refreshed
   if #refreshed==0 then stopTurretCam() return end
   turretIdx=math.clamp(turretIdx,1,#refreshed)
   cur=refreshed[turretIdx]
   alignTurretAngles(cur.anchor)
  end
  local delta=input:GetMouseDelta()
  turretYaw-=delta.X*.0034
  turretPitch=math.clamp(turretPitch-delta.Y*.0034,-0.35,1.35)
  local rotCF=CFrame.fromOrientation(turretPitch,turretYaw,0)
  local look=unitVec(rotCF.LookVector)
  local camOrigin=cur.anchor.Position+rotCF.UpVector*2.0
  local desiredBack=-look*3.7
  local camPos=camOrigin+desiredBack
  pcall(function()
   local rp=RaycastParams.new()
   rp.FilterType=Enum.RaycastFilterType.Exclude
   local exc={}
   if pl.Character then table.insert(exc,pl.Character) end
   for _,hp in cur.heads do table.insert(exc,hp) end
   for _,bp in cur.barrels do table.insert(exc,bp) end
   rp.FilterDescendantsInstances=exc
   local h=workspace:Raycast(camOrigin,desiredBack,rp)
   if h then
    camPos=h.Position+look*0.35
   end
  end)
  -- Raycast aim convergence from optics center to world target
  local convergeTarget=camPos+look*250
  pcall(function()
   local rp=RaycastParams.new()
   rp.FilterType=Enum.RaycastFilterType.Exclude
   local exc={turretShip}
   if pl.Character then table.insert(exc,pl.Character) end
   rp.FilterDescendantsInstances=exc
   local h=workspace:Raycast(camPos,look*900,rp)
   if h then convergeTarget=h.Position end
  end)
  turretAimDir=unitVec(convergeTarget-cur.anchor.Position,look)
  local c=workspace.CurrentCamera
  if c then
   c.CameraType=Enum.CameraType.Scriptable
   c.FieldOfView=58
   c.CFrame=CFrame.lookAt(camPos,convergeTarget,Vector3.new(0,1,0))
   c.Focus=CFrame.new(camPos+look*40)
  end
  input.MouseBehavior=Enum.MouseBehavior.LockCenter
  input.MouseIconEnabled=false
  turretFiring=not input:GetFocusedTextBox() and input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
  updateTurretOpticsReadout(cur)
  if not gui.Enabled and crewGui.Enabled and crewRole~="Gunner" and crewRole~="CoPilot" then
   local now=os.clock()
   if now>=crewNextSend then
    crewNextSend=now+.04
    local net=game.ReplicatedStorage:FindFirstChild("VectorControl")
    if net then
     local rel=crewReloadReq==true
     local trig=crewTriggerCh
     crewReloadReq=false
     crewTriggerCh=nil
     net:FireServer(Vector3.new(0,0,-1),false,false,false,false,0,false,false,0,false,false,crewMask,turretFiring,turretAimDir,rel,trig)
    end
   end
  end
 end)
 return true
end

local function toggleTurretCam()
 if turretCamOn then
  stopTurretCam()
  return
 end
 if gui.Enabled and frame then
  pilotTurrets=findAvailableTurrets(frame,pilotSeatMod,"Pilot")
  if #pilotTurrets>0 then startTurretCam(frame,pilotTurrets) end
 elseif crewGui.Enabled and crewShipModel then
  crewTurrets=findAvailableTurrets(crewShipModel,crewSeatMod,crewRole)
  if #crewTurrets>0 then startTurretCam(crewShipModel,crewTurrets) end
 end
end

-- === PILOT ACTION BAR (DYNAMIC WIRED LABELS + CLICKABLE PILLS + TURRET CAM) ===
pilotActionBar=Instance.new("Frame",gui)
pilotActionBar.Name="PilotActionBar"
pilotActionBar.BackgroundColor3=Color3.fromHex("060d14") pilotActionBar.BackgroundTransparency=.32 pilotActionBar.BorderSizePixel=0
pilotActionBar.Position=UDim2.fromScale(.18,.866) pilotActionBar.Size=UDim2.fromScale(.64,.038)
pilotActionBar.Visible=false
Instance.new("UICorner",pilotActionBar).CornerRadius=UDim.new(0,3)
local pabStroke=Instance.new("UIStroke",pilotActionBar)
pabStroke.Thickness=1 pabStroke.Color=Color3.fromHex("68ede7") pabStroke.Transparency=.68
pilotPills={}
local function triggerPilotChannel(ch)
 chMask=toggleBit(chMask,ch)
 pendingTriggerCh=ch
 nextSend=0
 if not char or not char:GetAttribute("Flying") then
  signal:FireServer("Dock","SeatAction",ch)
 end
 if refreshPilotPills then refreshPilotPills() end
end
for i=1,4 do
 local p=Instance.new("TextButton",pilotActionBar)
 p.Name="PilotCh"..i
 p.Position=UDim2.fromScale(.01+(i-1)*.20,.14) p.Size=UDim2.fromScale(.19,.72)
 p.BorderSizePixel=0 p.BackgroundColor3=Color3.fromHex("101c26") p.BackgroundTransparency=.3
 p.Font=Enum.Font.Code p.TextScaled=true p.AutoButtonColor=true
 p.Text=string.format("[%d] %s",i,DEFAULT_CH_LABELS[i])
 p.TextColor3=Color3.fromHex("8aa8b5")
 Instance.new("UICorner",p).CornerRadius=UDim.new(0,2)
 local ps=Instance.new("UIStroke",p) ps.Thickness=1 ps.Color=Color3.fromHex(CH_COLORS[i]) ps.Transparency=.68
 Instance.new("UITextSizeConstraint",p).MaxTextSize=12
 p.Activated:Connect(function()
  if not gui.Enabled then return end
  triggerPilotChannel(i)
 end)
 pilotPills[i]={p,ps,CH_COLORS[i]}
end
pilotTurretBtn=Instance.new("TextButton",pilotActionBar)
pilotTurretBtn.Name="PilotTurretCamBtn"
pilotTurretBtn.Position=UDim2.fromScale(.815,.14) pilotTurretBtn.Size=UDim2.fromScale(.175,.72)
pilotTurretBtn.BorderSizePixel=0 pilotTurretBtn.BackgroundColor3=Color3.fromHex("261214") pilotTurretBtn.BackgroundTransparency=.22
pilotTurretBtn.Font=Enum.Font.Code pilotTurretBtn.TextScaled=true pilotTurretBtn.AutoButtonColor=true
pilotTurretBtn.Text="[T] TURRET CAM" pilotTurretBtn.TextColor3=Color3.fromHex("ff6758")
pilotTurretBtn.Visible=false
Instance.new("UICorner",pilotTurretBtn).CornerRadius=UDim.new(0,2)
local ptbStroke=Instance.new("UIStroke",pilotTurretBtn)
ptbStroke.Thickness=1 ptbStroke.Color=Color3.fromHex("ff6758") ptbStroke.Transparency=.35
Instance.new("UITextSizeConstraint",pilotTurretBtn).MaxTextSize=12
pilotTurretBtn.Activated:Connect(function()
 if not gui.Enabled then return end
 toggleTurretCam()
end)

refreshPilotPills=function()
 local labels=computeSeatActionLabels(frame,pilotSeatMod)
 for i,pp in pilotPills do
  local on=hasBit(chMask,i)
  pp[1].Text=labels[i]
  pp[1].BackgroundColor3=Color3.fromHex(on and pp[3] or "101c26")
  pp[1].BackgroundTransparency=on and .62 or .3
  pp[1].TextColor3=Color3.fromHex(on and pp[3] or "8aa8b5")
  pp[2].Transparency=on and .12 or .68
 end
 pilotTurrets=findAvailableTurrets(frame,pilotSeatMod,"Pilot")
 pilotTurretBtn.Visible=#pilotTurrets>0
end

-- === CREW / GUNNER / ENGINEER / DUAL CO-PILOT HUD ===
crewGui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
crewGui.Name="CrewStationGui" crewGui.ResetOnSpawn=false crewGui.Enabled=false
turretReticle=Instance.new("Frame",crewGui)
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
crewBar=Instance.new("Frame",crewGui)
crewBar.BackgroundColor3=Color3.fromHex("060d14") crewBar.BackgroundTransparency=.22 crewBar.BorderSizePixel=0
crewBar.Position=UDim2.fromScale(.16,.86) crewBar.Size=UDim2.fromScale(.68,.092)
Instance.new("UICorner",crewBar).CornerRadius=UDim.new(0,4)
crewStroke=Instance.new("UIStroke",crewBar)
crewStroke.Thickness=1 crewStroke.Color=Color3.fromHex("68ede7") crewStroke.Transparency=.48
crewHead=Instance.new("TextLabel",crewBar)
crewHead.BackgroundTransparency=1 crewHead.Position=UDim2.fromScale(.02,.06) crewHead.Size=UDim2.fromScale(.96,.34)
crewHead.Font=Enum.Font.Code crewHead.TextScaled=true crewHead.TextColor3=Color3.fromHex("e6f0f5")
crewHead.Text="CREW STATION   •   [1-4] TOGGLE SYSTEMS   •   [X] LEAVE SEAT"
Instance.new("UITextSizeConstraint",crewHead).MaxTextSize=14
local copilotStats=Instance.new("TextLabel",crewBar)
copilotStats.Name="CoPilotStats"
copilotStats.BackgroundColor3=Color3.fromHex("060d14") copilotStats.BackgroundTransparency=.22 copilotStats.BorderSizePixel=0
copilotStats.Position=UDim2.fromScale(.22,-.40) copilotStats.Size=UDim2.fromScale(.56,.34)
copilotStats.Font=Enum.Font.Code copilotStats.TextScaled=true copilotStats.TextColor3=Color3.fromHex("84f5ed")
copilotStats.Text="SPEED 0 SU/s   •   CABIN --%   •   AMMO --/--"
copilotStats.Visible=false
Instance.new("UICorner",copilotStats).CornerRadius=UDim.new(0,3)
local cpStatStroke=Instance.new("UIStroke",copilotStats)
cpStatStroke.Thickness=1 cpStatStroke.Color=Color3.fromHex("f5b864") cpStatStroke.Transparency=.45
Instance.new("UITextSizeConstraint",copilotStats).MaxTextSize=13
crewPills={}
local function sendCrewState(fireNow,overrideDir,overrideThrust,overrideBrake,overrideRoll,overrideVert,overrideReq,overrideAutoLand)
 local net=game.ReplicatedStorage:FindFirstChild("VectorControl")
 if not net then return end
 local cam=workspace.CurrentCamera
 local camLook=cam and unitVec(cam.CFrame.LookVector) or Vector3.new(0,0,-1)
 local dir=unitVec(overrideDir or camLook)
 local aim=turretCamOn and turretAimDir or camLook
 local reload=crewReloadReq==true
 local trig=crewTriggerCh
 crewReloadReq=false
 crewTriggerCh=nil
 net:FireServer(
  dir,
  overrideThrust==true,
  false,
  overrideBrake==true,
  overrideReq==true,
  overrideVert or 0,
  false,
  false,
  overrideRoll or 0,
  overrideAutoLand==true,
  fireNow==true and crewRole=="CoPilot" and not turretCamOn,
  crewMask,
  fireNow==true,
  aim,
  reload,
  trig
 )
end
local function triggerCrewChannel(ch)
 crewMask=toggleBit(crewMask,ch)
 crewTriggerCh=ch
 signal:FireServer("Dock","SeatAction",ch)
 if refreshCrewPills then refreshCrewPills() end
 sendCrewState(false)
end
for i=1,4 do
 local p=Instance.new("TextButton",crewBar)
 p.Name="CrewCh"..i
 p.Position=UDim2.fromScale(.015+(i-1)*.195,.46) p.Size=UDim2.fromScale(.185,.42)
 p.BorderSizePixel=0 p.BackgroundColor3=Color3.fromHex("101c26") p.BackgroundTransparency=.32
 p.Font=Enum.Font.Code p.TextScaled=true p.AutoButtonColor=true
 p.Text=string.format("[%d] %s",i,DEFAULT_CH_LABELS[i])
 p.TextColor3=Color3.fromHex("6f8d9c")
 Instance.new("UICorner",p).CornerRadius=UDim.new(0,3)
 local ps=Instance.new("UIStroke",p) ps.Thickness=1 ps.Color=Color3.fromHex(CH_COLORS[i]) ps.Transparency=.72
 Instance.new("UITextSizeConstraint",p).MaxTextSize=13
 p.Activated:Connect(function()
  if not crewGui.Enabled then return end
  triggerCrewChannel(i)
 end)
 crewPills[i]={p,p,ps,CH_COLORS[i]}
end
crewTurretBtn=Instance.new("TextButton",crewBar)
crewTurretBtn.Name="CrewTurretCamBtn"
crewTurretBtn.Position=UDim2.fromScale(.80,.46) crewTurretBtn.Size=UDim2.fromScale(.185,.42)
crewTurretBtn.BorderSizePixel=0 crewTurretBtn.BackgroundColor3=Color3.fromHex("261214") crewTurretBtn.BackgroundTransparency=.22
crewTurretBtn.Font=Enum.Font.Code crewTurretBtn.TextScaled=true crewTurretBtn.AutoButtonColor=true
crewTurretBtn.Text="[T] TURRET CAM" crewTurretBtn.TextColor3=Color3.fromHex("ff6758")
crewTurretBtn.Visible=false
Instance.new("UICorner",crewTurretBtn).CornerRadius=UDim.new(0,3)
local ctbStroke=Instance.new("UIStroke",crewTurretBtn)
ctbStroke.Thickness=1 ctbStroke.Color=Color3.fromHex("ff6758") ctbStroke.Transparency=.32
Instance.new("UITextSizeConstraint",crewTurretBtn).MaxTextSize=13
crewTurretBtn.Activated:Connect(function()
 if not crewGui.Enabled then return end
 toggleTurretCam()
end)

refreshCrewPills=function()
 local labels=computeSeatActionLabels(crewShipModel,crewSeatMod)
 for i,cp in crewPills do
  local on=hasBit(crewMask,i)
  cp[1].Text=labels[i]
  cp[1].BackgroundColor3=Color3.fromHex(on and cp[4] or "101c26")
  cp[1].BackgroundTransparency=on and .62 or .32
  cp[2].TextColor3=Color3.fromHex(on and cp[4] or "8aa8b5")
  cp[3].Transparency=on and .1 or .72
 end
 crewTurrets=findAvailableTurrets(crewShipModel,crewSeatMod,crewRole)
 crewTurretBtn.Visible=#crewTurrets>0
end

local function endCrew()
 if not crewGui.Enabled and not turretCamOn then return end
 crewGui.Enabled=false
 copilotStats.Visible=false
 stopTurretCam()
 turretReticle.Visible=false
 crewChar=nil
 crewShipModel=nil
 crewSeatMod=nil
 crewTurrets={}
 crewRole="Crew"
 crewMask=0
 crewReloadReq=false
 crewTriggerCh=nil
 coPilotRequest=false
 coPilotAutoLand=false
 pcall(function() run:UnbindFromRenderStep("GunnerAim") end)
 pcall(function() run:UnbindFromRenderStep("CoPilotFly") end)
 pcall(function() run:UnbindFromRenderStep("TurretCam") end)
 actions:UnbindAction("CrewControls")
end

local function crewControl(_,state,k)
 if state~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Sink end
 if input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
 local code=k.KeyCode
 local chMap={[Enum.KeyCode.One]=1,[Enum.KeyCode.Two]=2,[Enum.KeyCode.Three]=3,[Enum.KeyCode.Four]=4}
 if chMap[code] then
  triggerCrewChannel(chMap[code])
 elseif code==Enum.KeyCode.T then
  toggleTurretCam()
 elseif code==Enum.KeyCode.Q then
  if turretCamOn then cycleTurret(-1) else return Enum.ContextActionResult.Pass end
 elseif code==Enum.KeyCode.E then
  if turretCamOn then cycleTurret(1) else return Enum.ContextActionResult.Pass end
 elseif code==Enum.KeyCode.R then
  crewReloadReq=true
  crewNextSend=0
  sendCrewState(false)
 elseif code==Enum.KeyCode.L and crewRole=="CoPilot" then
  coPilotRequest=true
  crewNextSend=0
 elseif code==Enum.KeyCode.G and crewRole=="CoPilot" then
  coPilotAutoLand=true
  crewNextSend=0
 elseif code==Enum.KeyCode.X then
  -- Wait for server CrewShip attr to clear instead of optimistic unbind
  signal:FireServer("Dock","CrewExit")
  local exitChar=crewChar
  task.delay(1.0,function()
   if crewGui.Enabled and crewChar==exitChar and exitChar and exitChar:GetAttribute("CrewShip")==nil then
    endCrew()
   end
  end)
 end
 return Enum.ContextActionResult.Sink
end

local function startCrew(c)
 if gui.Enabled or c~=pl.Character or c:GetAttribute("Piloting") or c:GetAttribute("CrewShip")==nil then return end
 if crewGui.Enabled and crewChar==c and (c:GetAttribute("CrewRole") or "Crew")==crewRole then return end
 if crewGui.Enabled then endCrew() end
 crewChar=c
 crewMask=0
 crewNextSend=0
 crewReloadReq=false
 crewTriggerCh=nil
 coPilotRequest=false
 coPilotAutoLand=false
 local shipOwnerId=c:GetAttribute("CrewShip")
 local fleet=workspace:FindFirstChild("Ships")
 crewShipModel=fleet and fleet:FindFirstChild("Ship "..tostring(shipOwnerId)) or nil
 crewSeatMod=c:GetAttribute("CrewSeatModule")
 crewRole=c:GetAttribute("CrewRole") or "Crew"
 if crewRole=="CoPilot" then
  crewHead.Text="CO-PILOT   •   W/S Thrust/Brake • Q/E Roll   •   [T] Turret Cam   •   [1-4] Actions   •   [X] Leave"
  crewStroke.Color=Color3.fromHex("f5b864")
  crewStroke.Transparency=.18
  copilotStats.Visible=true
  turretReticle.Visible=false
  run:BindToRenderStep("CoPilotFly",Enum.RenderPriority.Camera.Value+20,function()
   if not crewGui.Enabled or not crewChar or crewChar:GetAttribute("CrewShip")==nil then endCrew() return end
   local now=os.clock()
   if now>=crewNextSend then
    crewNextSend=now+.04
    if crewShipModel and crewShipModel.Parent then
     local spd=0
     local pp=crewShipModel.PrimaryPart
     if pp and pp.AssemblyLinearVelocity then spd=math.round(pp.AssemblyLinearVelocity.Magnitude) end
     local cab=crewShipModel:GetAttribute("CabinPressure")
     local cabTxt=(type(cab)=="number") and (math.floor(cab).."%") or "--"
     local ammL=crewShipModel:GetAttribute("AmmoLoaded")
     local ammR=crewShipModel:GetAttribute("AmmoReserve")
     local ammTxt=(ammL~=nil and ammR~=nil) and (math.floor(ammL).."/"..math.floor(ammR)) or "--"
     local o2Pct=math.floor(crewChar:GetAttribute("SuitO2") or 100)
     copilotStats.Text=string.format("SPEED %d SU/s  •  CABIN %s  •  O2 %d%%  •  AMMO %s",spd,cabTxt,o2Pct,ammTxt)
    end
    local focused=input:GetFocusedTextBox()~=nil
    local cam=workspace.CurrentCamera
    local dir=cam and unitVec(cam.CFrame.LookVector) or Vector3.new(0,0,-1)
    local thrust=not focused and (input:IsKeyDown(Enum.KeyCode.W) or input:IsKeyDown(Enum.KeyCode.Z))
    local braking=not focused and input:IsKeyDown(Enum.KeyCode.S)
    local roll=0
    if not focused and not turretCamOn then
     roll=(input:IsKeyDown(Enum.KeyCode.E) and 1 or 0)-((input:IsKeyDown(Enum.KeyCode.Q) or input:IsKeyDown(Enum.KeyCode.A)) and 1 or 0)
    end
    local vert=0
    if not focused then
     vert=(input:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)-(input:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0)
    end
    local firing=not focused and input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    local req=coPilotRequest
    local autoL=coPilotAutoLand
    coPilotRequest=false
    coPilotAutoLand=false
    sendCrewState(firing,dir,thrust,braking,roll,vert,req,autoL)
   end
  end)
 elseif crewRole=="Gunner" then
  crewHead.Text="GUNNER TURRET   •   HOLD LMB FIRE   •   [T] TURRET CAM   •   [R] RELOAD   •   [1-4] SYSTEMS   •   [X] LEAVE"
  crewStroke.Color=Color3.fromHex("ff6758")
  crewStroke.Transparency=.38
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
  crewStroke.Transparency=.45
  turretReticle.Visible=false
 else
  crewHead.Text="CREW STATION   •   [1-4] TOGGLE SYSTEMS   •   [X] LEAVE SEAT"
  crewStroke.Color=Color3.fromHex("68ede7")
  crewStroke.Transparency=.52
  turretReticle.Visible=false
 end
 refreshCrewPills()
 crewGui.Enabled=true
 actions:BindActionAtPriority("CrewControls",crewControl,false,7900,Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,Enum.KeyCode.T,Enum.KeyCode.R,Enum.KeyCode.Q,Enum.KeyCode.E,Enum.KeyCode.L,Enum.KeyCode.G,Enum.KeyCode.X)
end

local fromPose,interval
local retryAt=0
local aimX,aimY=0,0
visuals=Instance.new("Model")
visuals.Name="Flight hull"
local beamModel=Instance.new("Model")
beamModel.Name="DrillBeamFX"
local beamPart,sparkOrb,drillTipOffset
local mirrors={}
local stamp,shipRot,recall,view
local char,parts
visibleHull=function(visible)
 for _,p in parts or {} do
  if p.Parent then p.LocalTransparencyModifier=visible and 0 or 1 end
 end
end
local function finish()
 stopTurretCam()
 if not gui.Enabled then return end
 visuals.Parent=nil visuals:ClearAllChildren() mirrors={}
 beamModel.Parent=nil beamModel:ClearAllChildren() beamPart=nil sparkOrb=nil drillTipOffset=nil
 visibleHull(true) hide() canopy.Parent=nil
 pilotActionBar.Visible=false
 pilotTurretBtn.Visible=false
 pilotSeatMod=nil
 pilotTurrets={}
 pendingReload=false
 pendingTriggerCh=nil
 gui.Enabled=false prompts.Enabled=true
 manifest.Visible=false bins=nil
 pipeBanner.Visible=false pipeWarnPill.Visible=false pipeWarnText="" pipeWarnUntil=0 lastPipeWarn=""
 pl:SetAttribute("ExternalPilot",nil)
 local cam=workspace.CurrentCamera
 if cam then cam.CameraType=Enum.CameraType.Custom cam.FieldOfView=oldFov or 70 end
 run:UnbindFromRenderStep("Pilot")
 pcall(function() run:UnbindFromRenderStep("PilotMouseLock") end)
 pcall(function() run:UnbindFromRenderStep("PilotMouseLockPost") end)
 pcall(function() run:UnbindFromRenderStep("TurretCam") end)
 actions:UnbindAction("CockpitControls")
 pl.CameraMinZoomDistance=.5
 pl.CameraMaxZoomDistance=.5
 pl.CameraMode=Enum.CameraMode.LockFirstPerson
 input.MouseBehavior=Enum.MouseBehavior.LockCenter
 input.MouseIconEnabled=false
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
 if key.KeyCode==Enum.KeyCode.O and not input:GetFocusedTextBox() then
  if gui.Enabled then power() return end
  local h=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
  if h and h.SeatPart and h.SeatPart.Name=="PilotSeat" then pendingPower=os.clock()+.65 end
 end
end)
local function control(_,state,k)
 if state==Enum.UserInputState.Begin then
  local code=k.KeyCode
  if input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
  if code==Enum.KeyCode.I then
   if turretCamOn then stopTurretCam() end
   manifest.Visible=not manifest.Visible
   if manifest.Visible then
    pl.CameraMode=Enum.CameraMode.Classic
    input.MouseBehavior=Enum.MouseBehavior.Default
    input.MouseIconEnabled=true
    pilotActionBar.Visible=false
   else
    pl.CameraMode=Enum.CameraMode.LockFirstPerson
    input.MouseBehavior=Enum.MouseBehavior.LockCenter
    input.MouseIconEnabled=false
    pilotActionBar.Visible=gui.Enabled
   end
   if craft and craft[18] then refresh(craft[18],bins) end
  elseif code==Enum.KeyCode.Left or code==Enum.KeyCode.Right then
   if not manifest.Visible or not craft or not craft[18] then return Enum.ContextActionResult.Pass end
   refresh(craft[18],bins,code==Enum.KeyCode.Right and 1 or -1)
  elseif code==Enum.KeyCode.T then
   toggleTurretCam()
  elseif code==Enum.KeyCode.N then
   cycleNavTarget()
  elseif code==Enum.KeyCode.V then
   if turretCamOn then stopTurretCam() end
   cockpit=not cockpit
  elseif code==Enum.KeyCode.O then power()
  elseif code==Enum.KeyCode.One then triggerPilotChannel(1)
  elseif code==Enum.KeyCode.Two then triggerPilotChannel(2)
  elseif code==Enum.KeyCode.Three then triggerPilotChannel(3)
  elseif code==Enum.KeyCode.Four then triggerPilotChannel(4)
  elseif code==Enum.KeyCode.Q then
   if turretCamOn then cycleTurret(-1) else return Enum.ContextActionResult.Pass end
  elseif code==Enum.KeyCode.E then
   if turretCamOn then cycleTurret(1) else return Enum.ContextActionResult.Pass end
  elseif code==Enum.KeyCode.R then
   pendingReload=true
   nextSend=0
  elseif code==Enum.KeyCode.G and char and char:GetAttribute("Flying") then
   autoLand=true nextSend=0
  elseif not char or not char:GetAttribute("Flying") then
   if code==Enum.KeyCode.X then stopTurretCam() signal:FireServer("Dock","Exit") end
  elseif code==Enum.KeyCode.X then
   stopTurretCam()
   disembark=true nextSend=0
  elseif code==Enum.KeyCode.L then
   requesting=true nextSend=0
  elseif code==Enum.KeyCode.Backspace then
   -- Handled as hold-to-return inside step()
  end
 end
 return Enum.ContextActionResult.Sink
end
local function step(dt)
 if not char or char~=pl.Character or not char:GetAttribute("Piloting") then finish() return end
 if not craft then return end
 local cam=workspace.CurrentCamera
 if not cam then return end
 if not turretCamOn then
  cam.CameraType=Enum.CameraType.Scriptable
  if manifest.Visible then
   if pl.CameraMode~=Enum.CameraMode.Classic then pl.CameraMode=Enum.CameraMode.Classic end
   input.MouseBehavior=Enum.MouseBehavior.Default
   input.MouseIconEnabled=true
  else
   if pl.CameraMode~=Enum.CameraMode.LockFirstPerson then pl.CameraMode=Enum.CameraMode.LockFirstPerson end
   input.MouseBehavior=Enum.MouseBehavior.LockCenter
   input.MouseIconEnabled=false
  end
 end
 local ready=not char:GetAttribute("Flying")
 local delta=(manifest.Visible or turretCamOn) and Vector2.zero or input:GetMouseDelta()
 local gas=not ready and (input:IsKeyDown(Enum.KeyCode.Z) or input:IsKeyDown(Enum.KeyCode.W))
 local now=os.clock()
 pipeBanner.Visible=false
 perfBadge.Visible=ready and not turretCamOn
 if ready and starting>0 and now>retryAt then
  if now-starting>2 then starting=0 else signal:FireServer("Dock","Launch") retryAt=now+.4 end
 end
 local rmb=not turretCamOn and not manifest.Visible and input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
 local looking=cockpit and rmb and not turretCamOn
 if looking then
  aimX=math.clamp(aimX-delta.X*.004,-2.8,2.8)
  aimY=math.clamp(aimY-delta.Y*.004,-1.45,1.25)
 else aimX*=math.exp(-14*dt) aimY*=math.exp(-14*dt) end
 if not ready and not turretCamOn and craft[6]~="TOUCHDOWN" and input:IsKeyDown(Enum.KeyCode.Backspace) and not input:GetFocusedTextBox() then
  hold+=dt
  rescue.Text=string.format("EMERGENCY RETURN TO BAY  /  HOLD BACKSPACE  %d%%",math.min(100,math.floor(hold*100/1.5)))
  if hold>=1.5 then recall=true end
 else hold=0 end
 rescue.Visible=not turretCamOn and hold>=.25
 if not ready then
  starting=0
  local rollInput=0
  if not turretCamOn then
   rollInput=(input:IsKeyDown(Enum.KeyCode.E) and 1 or 0)-((input:IsKeyDown(Enum.KeyCode.Q) or input:IsKeyDown(Enum.KeyCode.A)) and 1 or 0)
  end
  local s14=craft[18] and craft[18][14]
  local hasCoPilot=type(s14)=="table" and s14[13]==true
  local keyTurning=false
  if craft[6]=="AUTO-LANDING" or craft[6]=="PLANET LANDED" then
   shipRot=shipRot:Lerp(craft[1].Rotation,1-math.exp(-6*dt))
  else
   if rollInput~=0 then shipRot=shipRot*CFrame.Angles(0,0,-rollInput*1.65*dt) end
   if not looking and not turretCamOn then shipRot=shipRot*CFrame.Angles(-delta.Y*.0032,-delta.X*.0032,0) end
   if not manifest.Visible and not turretCamOn and not input:GetFocusedTextBox() then
    local pitchKey=(input:IsKeyDown(Enum.KeyCode.Up) and 1 or 0)-(input:IsKeyDown(Enum.KeyCode.Down) and 1 or 0)
    local yawKey=(input:IsKeyDown(Enum.KeyCode.Left) and 1 or 0)-(input:IsKeyDown(Enum.KeyCode.Right) and 1 or 0)
    if pitchKey~=0 or yawKey~=0 then
     keyTurning=true
     shipRot=shipRot*CFrame.Angles(pitchKey*1.15*dt,yawKey*1.15*dt,0)
    end
   end
   if hasCoPilot and rollInput==0 and not keyTurning and delta.Magnitude<0.5 and craft[1] then
    shipRot=shipRot:Lerp(craft[1].Rotation,1-math.exp(-5*dt))
   end
  end
  local lmb=not rmb and not manifest.Visible and not input:GetFocusedTextBox() and input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
  local hasWpns=type(s14)=="table" and ((s14[5] or 0)>0 or (s14[6] or 0)>0)
  local hasDrill=(craft[20] or 0)>0
  local drillOn=hasBit(chMask,1)
  local drill=false
  local fireWeapon=false
  if lmb then
   if turretCamOn then
    fireWeapon=true
   elseif drillOn and hasDrill then
    drill=true
   elseif hasWpns then
    fireWeapon=true
   elseif hasDrill then
    drill=true
   end
  end
  if now>nextSend then
   nextSend=now+.04
   local net=game.ReplicatedStorage:FindFirstChild("VectorControl")
   if net then
    local vertical=(input:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)-(input:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0)
    local aim=turretCamOn and turretAimDir or unitVec(cam.CFrame.LookVector)
    local relReq=pendingReload
    local trigCh=pendingTriggerCh
    pendingReload=false
    pendingTriggerCh=nil
    net:FireServer(unitVec(shipRot.LookVector),gas,recall,input:IsKeyDown(Enum.KeyCode.S),requesting,vertical,land,disembark,rollInput,autoLand,drill,chMask,fireWeapon,aim,relReq,trigCh)
    requesting=false land=false disembark=false autoLand=false
   end
  end
 end
 local pose=fromPose:Lerp(craft[1],math.clamp((now-stamp)/interval,0,1))
 view=view:Lerp(pose,1-math.exp(-45*dt))
 if turretCamOn then
  pilotActionBar.Visible=false
  info.Visible=false
  keys.Visible=false
  visuals.Parent=nil
  canopy.Parent=nil
  hide()
 else
  cam.FieldOfView=72
  info.Visible=not cockpit keys.Visible=not cockpit
  pilotActionBar.Visible=not manifest.Visible
  visibleHull(not cockpit)
  pl:SetAttribute("ExternalPilot",not cockpit)
  if cockpit then
   visuals.Parent=workspace
   local livePivot=frame and frame.Parent and frame:GetPivot() or nil
   for source,copy in mirrors do
    if source.Parent then
     if livePivot then
      copy.part.CFrame=view*livePivot:ToObjectSpace(source.CFrame)
     else
      copy.part.CFrame=view*copy.offset
     end
     copy.part.Color=source.Color
     if source.Material~=Enum.Material.Glass then
      copy.part.Transparency=source.Transparency
     end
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
  draw(view*CFrame.new(0,2.5,.33),craft,looking and Vector2.zero or delta,gas,dt,cockpit,ready,starting>0)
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
end
local function start(c)
 if gui.Enabled or c~=pl.Character or not c:GetAttribute("Piloting") then return end
 endCrew()
 char=c
 local fleet=workspace:FindFirstChild("Ships")
 frame=fleet and (fleet:FindFirstChild("Ship "..pl.UserId) or fleet:WaitForChild("Ship "..pl.UserId,1.5))
 parts=frame and frame:GetChildren() or {}
 local seat=frame and (frame:FindFirstChild("PilotSeat") or frame:WaitForChild("PilotSeat",1.5))
 if not seat or not c:GetAttribute("Piloting") or c~=pl.Character then signal:FireServer("Dock","Exit") return end
 pilotSeatMod=seat:GetAttribute("Module")
 local cam=workspace.CurrentCamera
 oldFov=cam and cam.FieldOfView or 70
 pl.CameraMode=Enum.CameraMode.LockFirstPerson
 input.MouseBehavior=Enum.MouseBehavior.LockCenter input.MouseIconEnabled=false
 starting=0 aimX=0 aimY=0 requesting=false cockpit=true gui.Enabled=true prompts.Enabled=false nextSend=0 recall=false
 pendingReload=false pendingTriggerCh=nil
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
 perfBadge.Visible=true o2Badge.Visible=true
 updateHoloBadges(craft[18])
 refreshPilotPills()
 pilotActionBar.Visible=true
 info.Text="PILOT ONLINE  /  FLIGHT READY"
 local tHint=#pilotTurrets>0 and "  /  [T] Turret Cam" or ""
 keys.Text="O Power On  /  V Cockpit  /  I Stores  /  [N] Nav"..tHint.."  /  [1-4] Actions  /  X Exit"
 actions:BindActionAtPriority("CockpitControls",control,false,8000,Enum.KeyCode.O,Enum.KeyCode.G,Enum.KeyCode.X,Enum.KeyCode.L,Enum.KeyCode.I,Enum.KeyCode.V,Enum.KeyCode.T,Enum.KeyCode.N,Enum.KeyCode.R,Enum.KeyCode.Backspace,Enum.KeyCode.Space,Enum.KeyCode.LeftControl,Enum.KeyCode.Q,Enum.KeyCode.A,Enum.KeyCode.E,Enum.KeyCode.Left,Enum.KeyCode.Right,Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four)
 if pendingPower>os.clock() then power() end
 pendingPower=-1
 pcall(function() run:UnbindFromRenderStep("PilotMouseLock") end)
 pcall(function() run:UnbindFromRenderStep("PilotMouseLockPost") end)
 local function enforcePilotLock()
  if gui.Enabled and not manifest.Visible and not turretCamOn then
   if pl.CameraMinZoomDistance~=.5 then pl.CameraMinZoomDistance=.5 end
   if pl.CameraMaxZoomDistance~=.5 then pl.CameraMaxZoomDistance=.5 end
   if pl.CameraMode~=Enum.CameraMode.LockFirstPerson then pl.CameraMode=Enum.CameraMode.LockFirstPerson end
   if input.MouseBehavior~=Enum.MouseBehavior.LockCenter then input.MouseBehavior=Enum.MouseBehavior.LockCenter end
   if input.MouseIconEnabled then input.MouseIconEnabled=false end
  end
 end
 run:BindToRenderStep("PilotMouseLock",Enum.RenderPriority.Input.Value+1,enforcePilotLock)
 run:BindToRenderStep("PilotMouseLockPost",Enum.RenderPriority.Camera.Value+1,enforcePilotLock)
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
 c:GetAttributeChangedSignal("CrewRole"):Connect(function()
  if c:GetAttribute("CrewShip")~=nil and not c:GetAttribute("Piloting") then startCrew(c) end
 end)
 start(c)
 if not c:GetAttribute("Piloting") and c:GetAttribute("CrewShip")~=nil then startCrew(c) end
end
pl.CharacterAdded:Connect(watch)
pl.CharacterRemoving:Connect(function() finish() endCrew() end)
if pl.Character then watch(pl.Character) end
signal.OnClientEvent:Connect(function(_,key,data)
 if key~="Flight" or not gui.Enabled or not data then return end
 if turretCamOn and data[6]=="TOUCHDOWN" then stopTurretCam() end
 local now=os.clock()
 fromPose=(craft and craft[1]) or data[1] interval=math.clamp(now-stamp,.015,.1)
 craft=data stamp=now
 if data[18] and data[18][8] then
  bins=data[18][8]
  refresh(data[18],bins)
 end
 if data[18] then updateHoloBadges(data[18]) end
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
  local amm=""
  if s14[9]~=nil or s14[11]~=nil then
   amm=string.format("AMMO %d/%d",math.floor(s14[9] or s14[4] or 0),math.floor(s14[11] or 0))
  elseif (s14[5] or 0)+(s14[6] or 0)>0 then
   amm=string.format("AMMO %d",math.floor(s14[4] or 0))
  end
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
 local bmDist=(data[1].Position-BM_CENTER).Magnitude
 local aTxt=aDist<=1500 and string.format("  AETHERIA %d SU",math.round(aDist)) or (bmDist<=2200 and string.format("  %s [TIER V] %d SU",BM_NAME,math.round(bmDist)) or "")
 local nearP,nearDist,nearAlt=nil,math.huge,0
 for _,p in P_LIST do
  local d=(data[1].Position-p.center).Magnitude
  local alt=math.max(0,math.round(d-p.rad))
  if not nearP or alt<nearAlt then nearDist=d nearP=p nearAlt=alt end
 end
 local pShowRange=(nearP and nearP.soi and (nearP.soi+400)) or 1800
 local pTxt=(nearP and nearDist<=pShowRange) and string.format("  %s %d SU (ALT %d)",nearP.name,math.round(nearDist),nearAlt) or ""
 local gHint=now<gearHintUntil and ("  ["..gearHintText.."]") or ""
 info.Text=string.format("%s  %03d SU/s  CAB %d  ENG %d  GYRO %d%s%s%s%s%s%s",data[6],math.round(data[2].Magnitude),data[3],data[4],data[5],drills,pwrTxt,sysTxt,pTxt,aTxt,gHint)
 local near=data[16] and data[16]<=750
 local tHint=#pilotTurrets>0 and "  •  [T] TURRET CAM" or ""
 if data[6]=="PLANET LANDED" then
  keys.Text="O LIFTOFF  •  X EXIT SHIP  •  V VIEW"..tHint.."  •  HOLD BACKSPACE BAY"
 else
  local segs={}
  if data[17] then table.insert(segs,"[O] DOCK") end
  if near then
   table.insert(segs,data[12] and "[L] CLOSE GATE" or "[L] OPEN BAY GATE")
  elseif (nearP and nearDist<=pShowRange) or aDist<=350 or bmDist<=800 then
   local gTarget=bmDist<=800 and BM_NAME or (aDist<=350 and "AETHERIA" or nearP.name)
   table.insert(segs,"[G] AUTO-LAND "..gTarget)
  end
  table.insert(segs,"[N] NAV")
  table.insert(segs,"W/S Thrust/Brake • Q/E Roll")
  if #pilotTurrets>0 then table.insert(segs,"[T] TURRET CAM") end
  table.insert(segs,"[X] EXIT • HOLD BACKSPACE BAY")
  keys.Text=table.concat(segs,"  •  ")
 end
end)
