local players=game:GetService("Players")
players.CharacterAutoLoads=false
pcall(function() workspace.FallenPartsDestroyHeight=-35000 end)
local map=workspace:FindFirstChild("Map")
local levels=map and map:GetAttribute("SuiteLevels") or math.max(5,math.ceil(players.MaxPlayers/5))
workspace:SetAttribute("SuiteLevels",levels)
local signal=Instance.new("RemoteEvent",game.ReplicatedStorage)
signal.Name="AsterSignal"
local Hotel=require(script.Parent.Suites)
local FALLBACK_HAND_TOOLS={
 {name="Survey Pickaxe",price=0,radius=3.4,cooldown=0.65,minYield=1,maxYield=1,range=16},
 {name="Mk-I Core Drill",price=2500,radius=4.6,cooldown=0.48,minYield=2,maxYield=3,range=18},
 {name="Mk-II Plasma Bore",price=9500,radius=6.0,cooldown=0.35,minYield=3,maxYield=5,range=20},
 {name="Mk-III Quantum Extractor",price=28000,radius=7.6,cooldown=0.25,minYield=5,maxYield=8,range=22,unlocksShipDrill=true},
 {name="Void Rift Pickaxe",price=165000,radius=9.2,cooldown=0.17,minYield=10,maxYield=14,range=26,unlocksShipDrill=true,beanBonus=1.6,blackMarketOnly=true},
}
local FALLBACK_PLANETS={
 {name="NOVA-9",center={0,2200,-10000},radius=560,atmo=720,coffee="Alba",hasOxygen=false,o2Drain=4.5,o2RefillRate=0,minToolTier=1},
 {name="JAVA-7",center={-6500,2400,-6800},radius=500,atmo=680,coffee="Java",hasOxygen=true,o2Drain=0,o2RefillRate=18,minToolTier=1},
 {name="CRYO-4",center={16500,17800,-24500},radius=1050,atmo=1320,coffee="Cryo",hasOxygen=false,o2Drain=6.0,o2RefillRate=0,minToolTier=2},
 {name="PYRO-X",center={-21500,-14500,-26500},radius=1280,atmo=1600,coffee="Pyro",hasOxygen=false,o2Drain=8.0,o2RefillRate=0,minToolTier=3},
 {name="AETHER-9",center={21500,11800,28000},radius=1450,atmo=1820,coffee="Aether",hasOxygen=true,o2Drain=0,o2RefillRate=24,minToolTier=4},
}
local FALLBACK_BM={name="OBSIDIAN RIFT",center={-9000,-6000,11000},padRadius=260,safeRadius=240}
local FALLBACK_SUITS={
 {tier=1,name="Standard EVA Suit",price=0,maxO2=100,maxHP=100,drainMult=1.0,refillMult=1.0,walkSpeed=14,sprintSpeed=21},
 {tier=2,name="Reinforced Survey Suit",price=3500,maxO2=160,maxHP=130,drainMult=0.80,refillMult=1.15,walkSpeed=15.5,sprintSpeed=23},
 {tier=3,name="Cryo-Thermal Deep Suit",price=11500,maxO2=240,maxHP=170,drainMult=0.60,refillMult=1.25,walkSpeed=17,sprintSpeed=25.5},
 {tier=4,name="Aether Apex Exo-Suit",price=32000,maxO2=350,maxHP=220,drainMult=0.40,refillMult=1.40,walkSpeed=18.5,sprintSpeed=28},
 {tier=5,name="Obsidian Void Exo-Suit",price=195000,maxO2=550,maxHP=320,drainMult=0.15,refillMult=1.50,walkSpeed=21,sprintSpeed=32,blackMarketOnly=true},
}
local catalog={handTools=FALLBACK_HAND_TOOLS,planets=FALLBACK_PLANETS,blackMarket=FALLBACK_BM,suitUpgrades=FALLBACK_SUITS}
local function getSuitSpec(pl)
 local list=(type(catalog.suitUpgrades)=="table" and #catalog.suitUpgrades>0) and catalog.suitUpgrades or FALLBACK_SUITS
 local tier=math.clamp(math.floor(tonumber(pl:GetAttribute("SuitTier")) or 1),1,#list)
 return list[tier]
end
local function applySuitToChar(pl,char)
 if not char then return end
 local sp=getSuitSpec(pl)
 char:SetAttribute("SuitMaxO2",sp.maxO2 or 100)
 local curO2=char:GetAttribute("SuitO2")
 if type(curO2)~="number" or curO2>(sp.maxO2 or 100) then
  char:SetAttribute("SuitO2",sp.maxO2 or 100)
 end
 local h=char:FindFirstChildOfClass("Humanoid")
 if h then
  h.MaxHealth=sp.maxHP or 100
  if h.Health>0 then h.Health=h.MaxHealth end
  h.WalkSpeed=sp.walkSpeed or 14
 end
end
task.spawn(function()
 local ok,mod=pcall(function()
  return require(game.ReplicatedStorage:WaitForChild("Origins",15))
 end)
 if ok and type(mod)=="table" and type(mod.handTools)=="table" and #mod.handTools>0 then
  catalog=mod
 end
end)
function Hotel.message(pl,...)
 if pl.Parent then
  if select(2,...)=="Cup" and pl.Character then pl.Character:SetAttribute("CoffeeAt",workspace:GetServerTimeNow()) end
  signal:FireClient(pl,...)
 end
end
signal.OnServerEvent:Connect(Hotel.controlSuite)
local lastDig={}
local lastPropInteract={}
local lastConsume={}
local CONSUMABLE_KEYS={"CyberEspresso","MedGelCoffee","CaramelEnergyBar","NitroColdBrew","CoffeePizza","CoffeeBurger","VoidEspresso","SmugglerStim"}
local ALL_COFFEE_KEYS={
 "AlbaRaw","AlbaRoasted","AlbaGround","AlbaInfused",
 "JavaRaw","JavaRoasted","JavaGround","JavaInfused",
 "CryoRaw","CryoRoasted","CryoGround","CryoInfused",
 "PyroRaw","PyroRoasted","PyroGround","PyroInfused",
 "AetherRaw","AetherRoasted","AetherGround","AetherInfused",
}
local function getConsumable(itemKey)
 local byKey=catalog and catalog.consumableByKey
 if not byKey then
  local rs=game:GetService("ReplicatedStorage")
  local mod=rs:FindFirstChild("Origins")
  if mod then
   local ok,m=pcall(require,mod)
   if ok and type(m)=="table" and type(m.consumableByKey)=="table" then
    catalog=m
    byKey=m.consumableByKey
   end
  end
 end
 return byKey and byKey[itemKey] or nil
end
local buffTokens={}
local interactables={}
local oreNodes={}
local ORE_REGEN_SECONDS=32
local djTrackIndex=0
local chessMoveIndex=0
local DEFAULT_STATS={WalkSpeed=14,JumpHeight=3.4}
local DJ_TRACKS={
 "Nebula Pulse 128 BPM",
 "Orbital Drift",
 "Sakura Synthwave",
 "NOVA-9 Bassline",
}
local CHESS_MOVES={
 "1. e4 — King's Pawn",
 "1... c5 — Sicilian Defense",
 "2. Nf3 — Open Line",
 "2... d6 — Classical",
 "3. d4 — Center Break",
 "3... cxd4 — Exchange",
 "4. Nxd4 — Knight Outpost",
 "4... Nf6 — Counter-pressure",
}
local FOUNTAIN_FORTUNES={
 "Your next jump window aligns cleanly with NOVA-9.",
 "Clear starlight ahead — keep an eye on your retro-thruster margin.",
 "Good fortune orbits those who travel light and fuel early.",
 "Rumors say rich ore veins shimmer beneath the southern ridge.",
 "The station hums in harmony; today favors bold pilots.",
}
local function applyBuff(pl,hum,stat,value,duration)
 local tokens=buffTokens[pl]
 if not tokens then
  tokens={}
  buffTokens[pl]=tokens
 end
 local token=(tokens[stat] or 0)+1
 tokens[stat]=token
 if stat=="JumpHeight" then hum.UseJumpPower=false end
 hum[stat]=value
 task.delay(duration,function()
  if buffTokens[pl]~=tokens or tokens[stat]~=token then return end
  tokens[stat]=nil
  if hum.Parent and hum.Health>0 then
   if stat=="JumpHeight" then hum.UseJumpPower=false end
   if stat=="WalkSpeed" then
    local sp=getSuitSpec(pl)
    local bw=sp.walkSpeed or 14
    local st=hum.Parent:GetAttribute("Stance")
    hum[stat]=(st=="Sprint" and (sp.sprintSpeed or math.floor(bw*1.5))) or (st=="Crouch" and math.floor(bw*0.55)) or bw
   else
    hum[stat]=DEFAULT_STATS[stat]
   end
  end
 end)
end
local function getObjPos(obj)
 if not obj then return nil end
 if obj:IsA("Model") then return obj:GetPivot().Position end
 if obj:IsA("BasePart") then return obj.Position end
 if obj:IsA("Folder") then
  local p=obj:FindFirstChildWhichIsA("BasePart",true)
  return p and p.Position or nil
 end
 return nil
end
local function resolvePos(findFn,fallbackPos)
 local ok,res=pcall(findFn)
 if ok and typeof(res)=="Vector3" then return res end
 return fallbackPos
end
local function buildInteractables()
 local deadline=os.clock()+10
 local m=workspace:FindFirstChild("Map")
 while not m and os.clock()<deadline do
  task.wait(0.25)
  m=workspace:FindFirstChild("Map")
 end
 local folder=workspace:FindFirstChild("Interactables")
 if folder and folder:IsA("Folder") then
  folder:ClearAllChildren()
 else
  if folder then folder:Destroy() end
  folder=Instance.new("Folder")
  folder.Name="Interactables"
  folder.Parent=workspace
 end
 table.clear(interactables)
 local byName={}
 if m then
  for _,obj in ipairs(m:GetDescendants()) do
   local list=byName[obj.Name]
   if not list then
    list={}
    byName[obj.Name]=list
   end
   table.insert(list,obj)
  end
 end
 local function findByName(name,fallbackPos,maxDist)
  local list=byName[name]
  if not list then return nil end
  local bestPos,bestDist
  for _,obj in ipairs(list) do
   local p=getObjPos(obj)
   if p then
    if not fallbackPos then
     if obj:IsA("Model") then return p end
     if not bestPos then bestPos=p end
    else
     local d=(p-fallbackPos).Magnitude
     if (not maxDist or d<=maxDist) and (not bestDist or d<bestDist) then
      bestDist=d
      bestPos=p
     end
    end
   end
  end
  return bestPos
 end
 local function findByNameOrClosest(exactName,genericName,fallbackPos,maxDist)
  return findByName(exactName,fallbackPos,maxDist) or (genericName and findByName(genericName,fallbackPos,maxDist) or nil)
 end
 local registered=0
 local function registerProp(id,pos,size,action,sub,accent,cost,kind,meta)
  if typeof(pos)~="Vector3" then return end
  local part=Instance.new("Part")
  part.Name="Prop_"..id
  part.Anchored=true
  part.CanCollide=false
  part.CanTouch=false
  part.CanQuery=true
  part.Transparency=1
  part.CastShadow=false
  part.Size=size
  part.CFrame=CFrame.new(pos)
  part:SetAttribute("InteractId",id)
  part:SetAttribute("InteractAction",action)
  part:SetAttribute("InteractSub",sub)
  part:SetAttribute("InteractAccent",accent)
  part:SetAttribute("InteractCost",cost or 0)
  part.Parent=folder
  interactables[id]={pos=pos,cost=cost or 0,kind=kind,meta=meta}
  registered+=1
 end
 -- Outdoor Cafe Pergola (1)
 local cafeFb=Vector3.new(-68.0,1604.9,-75.0)
 registerProp("OutdoorCafePergola",resolvePos(function() return findByName("OutdoorCafePergola",cafeFb) end,cafeFb),Vector3.new(6.5,5.5,6.5),"ORDER SAKURA LATTE","OUTDOOR CAFE  •  +1 KG COFFEE","ff9ed2",10,"Cafe")
 -- Rooftop Sky Bar (1)
 local barFb=Vector3.new(-23.9,1783.7,66.2)
 registerProp("RooftopSkyBar",resolvePos(function() return findByName("RooftopSkyBar",barFb) end,barFb),Vector3.new(6.2,5.0,5.0),"ORDER ZERO-G TONIC","ROOFTOP SKYBAR  •  LOW-G BOOST","84f5ed",20,"SkyBar")
 -- Rooftop DJ Booth (1)
 local djFb=Vector3.new(0.0,1783.2,82.8)
 registerProp("DJBoothUpgrade",resolvePos(function() return findByName("DJBoothUpgrade",djFb) end,djFb),Vector3.new(5.6,4.8,4.0),"DROP SYNTH BEAT","SKYDECK DJ BOOTH  •  LIVE MIX","c48cff",0,"DJ")
 -- Chess Plaza (1)
 local chessFb=Vector3.new(66.0,1602.5,-104.0)
 registerProp("ChessPlaza",resolvePos(function() return findByName("ChessPlaza",chessFb) end,chessFb),Vector3.new(6.2,4.5,6.2),"PLAY HOLO-CHESS","SAKURA PLAZA  •  NEXT MOVE","84f5ed",0,"Chess")
 -- Zen Water Fountain (1)
 local fountainFb=Vector3.new(-26.0,1603.7,-52.9)
 registerProp("ZenWaterFountain",resolvePos(function() return findByName("ZenWaterFountain",fountainFb) end,fountainFb),Vector3.new(6.8,4.6,6.8),"TOSS WISHING COIN","ZEN FOUNTAIN  •  TEST LUCK","66e896",1,"Fountain")
 -- Directory Totems (3)
 for _,spec in ipairs({
  {"DirectoryTotem_West",Vector3.new(-42.5,1604.4,-64.0),"West Plaza  •  Cafe Pergola (W), Street Food (NW), Stargazing Deck (SW), Zen Fountain (E)."},
  {"DirectoryTotem_Entrance",Vector3.new(18.0,1604.4,-26.5),"Main Entrance  •  Aster Hotel (S), Line T1 (N), Line T2 Coffee Exchange (E), Skybus S1 to Aetheria (NE)."},
  {"DirectoryTotem_East",Vector3.new(42.5,1604.4,-89.5),"East Plaza  •  Skybus S1 to Aetheria (E), Line T2 Coffee Exchange (SE), Chess Plaza (S), Dry Docks (N)."},
 }) do
  local id,fb,meta=spec[1],spec[2],spec[3]
  registerProp(id,resolvePos(function() return findByNameOrClosest(id,"DirectoryTotem",fb,12) end,fb),Vector3.new(3.4,6.4,3.4),"READ STATION MAP","DIRECTORY TOTEM  •  WAYFINDING","84f5ed",0,"Directory",meta)
 end
 -- Observatory Telescopes (2)
 for _,spec in ipairs({
  {"ProTelescope_East",Vector3.new(-49.8,1603.6,-108.9)},
  {"ProTelescope_West",Vector3.new(-76.3,1603.6,-108.9)},
 }) do
  local id,fb=spec[1],spec[2]
  registerProp(id,resolvePos(function() return findByNameOrClosest(id,"ProTelescope",fb,20) end,fb),Vector3.new(4.8,5.6,4.8),"USE TELESCOPE","OBSERVATORY  •  DEEP SPACE OPTICS","84f5ed",0,"Telescope")
 end
 -- Star Chart Lecterns (2)
 for _,spec in ipairs({
  {"StarChartLectern_West",Vector3.new(-70.8,1602.5,-105.7)},
  {"StarChartLectern_East",Vector3.new(-55.2,1602.5,-105.7)},
 }) do
  local id,fb=spec[1],spec[2]
  registerProp(id,resolvePos(function() return findByNameOrClosest(id,"StarChartLectern",fb,12) end,fb),Vector3.new(3.4,4.8,3.4),"INSPECT STAR CHART","OBSERVATORY  •  NOVA-9 TELEMETRY","84f5ed",0,"StarChart")
 end
 -- T1 Ticket Kiosks (5)
 for idx,spec in ipairs({
  {"TicketKiosk_T1-01",Vector3.new(15.1,1602.8,-128.5)},
  {"TicketKiosk_T1-02",Vector3.new(15.1,1602.8,-364.2)},
  {"TicketKiosk_T1-03",Vector3.new(-367.4,1702.8,-229.2)},
  {"TicketKiosk_T1-04",Vector3.new(-367.4,1702.8,-33.2)},
  {"TicketKiosk_T1-05",Vector3.new(-367.4,1702.8,162.8)},
 }) do
  local id,fb=spec[1],spec[2]
  registerProp(id,resolvePos(function() return findByNameOrClosest(id,"TicketKiosk",fb,12) end,fb),Vector3.new(3.6,5.8,3.6),"CHECK T1 SCHEDULE","ASTER T1 LOOP  •  LIVE TIMETABLE","ffb971",0,"Ticket",idx)
 end
 -- Dry Docks O2 Recharge Pods (6) — dynamic lookup in Map
 local o2Count=0
 for _,id in ipairs({"O2RechargePod_Bay02","O2RechargePod_Bay04","O2RechargePod_Bay06","O2RechargePod_Bay08","O2RechargePod_Bay10","O2RechargePod_Bay12"}) do
  local p=findByName(id)
  if p then
   registerProp(id,p,Vector3.new(3.8,6.2,3.8),"RECHARGE SUIT O2","DRY DOCKS  •  PRESSURIZE & HEAL","66e896",0,"O2Pod")
   o2Count+=1
  end
 end
 -- Dry Docks Fire Cabinets (5) — dynamic lookup in Map
 local fireCount=0
 for _,id in ipairs({"FireCabinet_Bay01","FireCabinet_Bay03","FireCabinet_Bay05","FireCabinet_Bay09","FireCabinet_Bay11"}) do
  local p=findByName(id)
  if p then
   registerProp(id,p,Vector3.new(3.4,5.4,3.4),"INSPECT SAFETY KIT","DRY DOCKS  •  FIRE SUPPRESSION","ff7a6b",0,"FireCab")
   fireCount+=1
  end
 end
 -- Meridian Realty Holo Table (1)
 local holoFb=Vector3.new(-413.5,1703.2,-60.0)
 registerProp("HoloScaleModelTable",resolvePos(function() return findByName("HoloScaleModelTable",holoFb) end,holoFb),Vector3.new(6.2,4.4,6.2),"SCAN STATION HOLO","MERIDIAN REALTY  •  ORBITAL OVERVIEW","84f5ed",0,"HoloTable")
 -- Vector Parts Showcase Pedestals (3) — dynamic lookup in Map
 local pedCount=0
 for _,spec in ipairs({
  {"Pedestal_CryoO2Tank","CRYO O2 TANK  •  +180s life support reserves for deep-space sorties."},
  {"Pedestal_PlasmaReactorCore","PLASMA REACTOR  •  +47 SU/s thrust per core (stacks up to 4 cores)."},
  {"Pedestal_RetroThrusterNozzle","RETRO THRUSTER  •  High-impulse braking nozzle mounted forward of CG."},
 }) do
  local id,meta=spec[1],spec[2]
  local p=findByName(id)
  if p then
   registerProp(id,p,Vector3.new(4.2,5.6,4.2),"INSPECT MODULE SPEC","VECTOR PARTS  •  SHIPYARD DISPLAY","ffb971",0,"Pedestal",meta)
   pedCount+=1
  end
 end
 print(string.format("[Interactables] Registered %d props (Map=%s, O2=%d/6, Fire=%d/5, Pedestals=%d/3)",registered,tostring(m~=nil),o2Count,fireCount,pedCount))
end
task.spawn(buildInteractables)
local function buildMiningShop()
 local deadline=os.clock()+6
 local m=workspace:FindFirstChild("Map")
 while not m and os.clock()<deadline do
  task.wait(0.25)
  m=workspace:FindFirstChild("Map")
 end
 local existing=workspace:FindFirstChild("MiningShop")
 if existing then existing:Destroy() end
 local shop=Instance.new("Folder")
 shop.Name="MiningShop"
 shop.Parent=workspace
 local nodesFolder=Instance.new("Folder")
 nodesFolder.Name="OreNodes"
 nodesFolder.Parent=shop
 table.clear(oreNodes)

 local C=Color3.fromHex
 local titanium=C("26323d")
 local slate=C("17222c")
 local backing=C("101922")
 local brass=C("9e7744")
 local amber=C("ffb971")
 local cyan=C("84f5ed")
 local emerald=C("66e896")
 local violet=C("c6a4ff")
 local basalt=C("2c3239")

 local function partAt(parent,baseCF,localCF,size,color,material,collide,name,trans)
  local p=Instance.new("Part")
  p.Name=name or "Part"
  p.Anchored=true
  p.CanCollide=collide~=false
  p.CanTouch=false
  p.CanQuery=true
  p.Size=size
  p.CFrame=baseCF*localCF
  p.Color=color
  p.Material=material or Enum.Material.Metal
  p.Transparency=trans or 0
  if material==Enum.Material.Neon or material==Enum.Material.Glass then p.CastShadow=false end
  p.Parent=parent
  return p
 end

 local function buildKiosk(name,baseCF)
  local kiosk=Instance.new("Model")
  kiosk.Name=name
  kiosk.Parent=shop
  -- Solid base plinth & trim
  partAt(kiosk,baseCF,CFrame.new(0,0.3,0),Vector3.new(6.4,0.6,4.2),titanium,Enum.Material.Metal,true,"Plinth")
  partAt(kiosk,baseCF,CFrame.new(0,0.63,0),Vector3.new(6.52,0.08,4.32),brass,Enum.Material.Metal,false,"PlinthTrim")
  partAt(kiosk,baseCF,CFrame.new(0,0.62,2.08),Vector3.new(5.8,0.08,0.08),cyan,Enum.Material.Neon,false,"BaseGlow")
  -- Main housing & side pillars
  partAt(kiosk,baseCF,CFrame.new(0,4.45,-0.75),Vector3.new(5.5,7.7,2.0),slate,Enum.Material.Metal,true,"Body")
  partAt(kiosk,baseCF,CFrame.new(0,4.45,0.28),Vector3.new(4.4,5.6,0.2),backing,Enum.Material.SmoothPlastic,true,"ScreenBack")
  for _,side in {-1,1} do
   partAt(kiosk,baseCF,CFrame.new(side*2.82,4.55,-0.15),Vector3.new(0.72,8.0,2.75),titanium,Enum.Material.Metal,true,"Pillar")
   partAt(kiosk,baseCF,CFrame.new(side*2.82,4.55,1.24),Vector3.new(0.1,7.3,0.08),amber,Enum.Material.Neon,false,"AmberStrip")
   partAt(kiosk,baseCF,CFrame.new(side*2.44,4.55,0.88),Vector3.new(0.08,6.2,0.08),cyan,Enum.Material.Neon,false,"CyanStrip")
   partAt(kiosk,baseCF,CFrame.new(side*2.82,0.85,1.26),Vector3.new(0.78,0.42,0.26),brass,Enum.Material.Metal,false,"CornerCap")
  end
  -- Console ledge below screen
  partAt(kiosk,baseCF,CFrame.new(0,1.72,0.92),Vector3.new(5.0,0.34,1.25),titanium,Enum.Material.Metal,true,"Shelf")
  partAt(kiosk,baseCF,CFrame.new(0,1.91,1.48),Vector3.new(4.8,0.06,0.06),amber,Enum.Material.Neon,false,"ShelfGlow")
  -- Top canopy hood & marquee
  partAt(kiosk,baseCF,CFrame.new(0,8.58,0.08),Vector3.new(6.6,0.68,3.6),titanium,Enum.Material.Metal,true,"Canopy")
  partAt(kiosk,baseCF,CFrame.new(0,8.24,1.28),Vector3.new(5.6,0.08,0.08),cyan,Enum.Material.Neon,false,"HoodLight")
  local marquee=partAt(kiosk,baseCF,CFrame.new(0,8.58,1.92),Vector3.new(6.2,0.98,0.14),slate,Enum.Material.SmoothPlastic,false,"Marquee")
  local mg=Instance.new("SurfaceGui")
  mg.Name="MarqueeGui"
  mg.Face=Enum.NormalId.Back
  mg.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
  mg.CanvasSize=Vector2.new(620,98)
  mg.LightInfluence=0
  mg.Adornee=marquee
  mg.Parent=marquee
  local mbg=Instance.new("Frame",mg)
  mbg.Size=UDim2.fromScale(1,1) mbg.BackgroundColor3=C("0a141d") mbg.BorderSizePixel=0
  local mstroke=Instance.new("UIStroke",mbg) mstroke.Color=amber mstroke.Thickness=2 mstroke.Transparency=.35
  local mt=Instance.new("TextLabel",mbg)
  mt.Size=UDim2.new(1,-16,0,50) mt.Position=UDim2.fromOffset(8,6)
  mt.BackgroundTransparency=1 mt.Font=Enum.Font.GothamBold mt.TextSize=28
  mt.TextColor3=amber mt.Text="MINING SHOP"
  local ms=Instance.new("TextLabel",mbg)
  ms.Size=UDim2.new(1,-16,0,30) ms.Position=UDim2.fromOffset(8,58)
  ms.BackgroundTransparency=1 ms.Font=Enum.Font.GothamMedium ms.TextSize=17
  ms.TextColor3=cyan ms.Text="TOOLS  •  SHIP PARTS  •  SELL ORE & COFFEE"
  -- Decorative ore crystal cluster on top of canopy
  partAt(kiosk,baseCF,CFrame.new(0,9.12,-0.1)*CFrame.Angles(0,0.4,0),Vector3.new(2.4,0.52,1.6),basalt,Enum.Material.Basalt,false,"ClusterBase")
  for _,shard in ipairs({
   {cf=CFrame.new(-0.55,9.75,-0.1)*CFrame.Angles(0.18,0.2,0.34),sz=Vector3.new(0.36,1.35,0.36),col=emerald},
   {cf=CFrame.new(0.0,10.02,-0.05)*CFrame.Angles(-0.08,0.5,-0.08),sz=Vector3.new(0.42,1.82,0.42),col=cyan},
   {cf=CFrame.new(0.58,9.68,0.12)*CFrame.Angles(0.22,-0.4,-0.36),sz=Vector3.new(0.32,1.22,0.32),col=violet},
   {cf=CFrame.new(-0.22,9.54,0.32)*CFrame.Angles(0.38,0.1,0.18),sz=Vector3.new(0.26,0.92,0.26),col=amber},
   {cf=CFrame.new(0.28,9.52,-0.38)*CFrame.Angles(-0.34,0.3,-0.22),sz=Vector3.new(0.26,0.96,0.26),col=emerald},
  }) do
   partAt(kiosk,baseCF,shard.cf,shard.sz,shard.col,Enum.Material.Neon,false,"DecorCrystal")
  end
  -- Glass terminal screen (3:4 ratio facing +Z local / -LookVector)
  local screen=partAt(kiosk,baseCF,CFrame.new(0,4.55,0.54),Vector3.new(3.3,4.4,0.18),C("0b1822"),Enum.Material.Glass,false,"MiningTerminal",0.08)
  screen:SetAttribute("Commerce","MINING & ROASTERY")
  kiosk.PrimaryPart=screen
  local prompt=Instance.new("ProximityPrompt")
  prompt.Name="MiningTerminalPrompt"
  prompt.KeyboardKeyCode=Enum.KeyCode.F
  prompt.ObjectText="Mining Shop"
  prompt.ActionText="Open Shop"
  prompt.HoldDuration=0.16
  prompt.MaxActivationDistance=10
  prompt.RequiresLineOfSight=false
  prompt.Parent=screen
  local glow=Instance.new("PointLight",screen)
  glow.Color=cyan glow.Range=14 glow.Brightness=1.15
 end

 buildKiosk("MiningKiosk_Exchange",CFrame.new(-384,1700,-48)*CFrame.Angles(0,math.rad(90),0))
 buildKiosk("MiningKiosk_DryDocks",CFrame.new(60,1600,-396))

 -- 8 Regenerating Surface Ore Veins around Dry Docks outer rim & Exchange outer terrace
 local rp=RaycastParams.new()
 rp.FilterType=Enum.RaycastFilterType.Include
 local targets={workspace.Terrain}
 local curMap=workspace:FindFirstChild("Map")
 if curMap then table.insert(targets,curMap) end
 rp.FilterDescendantsInstances=targets

 local function groundPos(x,fallbackY,z)
  local hit=workspace:Raycast(Vector3.new(x,fallbackY+22,z),Vector3.new(0,-56,0),rp)
  if hit and hit.Position.Y>fallbackY-12 then
   return hit.Position
  end
  return Vector3.new(x,fallbackY,z)
 end

 local veinSpecs={
  {112,1600,-396,emerald},
  {140,1600,-430,amber},
  {-112,1600,-396,cyan},
  {-140,1600,-430,emerald},
  {-428,1700,-48,amber},
  {-432,1700,12,cyan},
  {-432,1700,-108,emerald},
  {-384,1700,198,amber},
 }
 for i,spec in ipairs(veinSpecs) do
  local pos=groundPos(spec[1],spec[2],spec[3])
  local col=spec[4]
  local altCol=(col==emerald and cyan) or (col==amber and emerald) or violet
  local vein=Instance.new("Model")
  vein.Name="OreVein_"..i
  vein:SetAttribute("OreNode",true)
  vein:SetAttribute("Depleted",false)
  vein.Parent=nodesFolder

  local baseCF=CFrame.new(pos)*CFrame.Angles(0,i*0.9,0)
  local core=partAt(vein,baseCF,CFrame.new(0,1.0,0),Vector3.new(4.4,2.0,3.8),basalt,Enum.Material.Basalt,true,"Core")
  core:SetAttribute("OreNode",true)
  core:SetAttribute("Depleted",false)
  vein.PrimaryPart=core
  partAt(vein,baseCF,CFrame.new(0.8,0.65,0.9)*CFrame.Angles(0.15,0.5,-0.12),Vector3.new(2.8,1.3,2.4),C("343b44"),Enum.Material.Rock,true,"RockLobe")
  partAt(vein,baseCF,CFrame.new(-1.0,0.55,-0.7)*CFrame.Angles(-0.18,-0.6,0.14),Vector3.new(2.6,1.1,2.2),C("262c33"),Enum.Material.Rock,true,"RockLobe")

  local light=Instance.new("PointLight",core)
  light.Color=col light.Range=14 light.Brightness=1.25

  local crystals={}
  for _,shard in ipairs({
   {cf=CFrame.new(0,2.55,0)*CFrame.Angles(0.08,0.2,-0.1),sz=Vector3.new(0.85,3.2,0.85),c=col},
   {cf=CFrame.new(1.05,2.05,0.55)*CFrame.Angles(0.32,0.7,-0.45),sz=Vector3.new(0.62,2.45,0.62),c=col},
   {cf=CFrame.new(-1.0,1.95,-0.35)*CFrame.Angles(-0.28,-0.5,0.42),sz=Vector3.new(0.58,2.25,0.58),c=altCol},
   {cf=CFrame.new(0.35,1.72,-1.05)*CFrame.Angles(-0.46,0.2,-0.18),sz=Vector3.new(0.48,1.85,0.48),c=col},
   {cf=CFrame.new(-0.42,1.68,1.02)*CFrame.Angles(0.42,-0.35,0.22),sz=Vector3.new(0.46,1.75,0.46),c=altCol},
  }) do
   local cp=partAt(vein,baseCF,shard.cf,shard.sz,shard.c,Enum.Material.Neon,false,"OreCrystal")
   cp:SetAttribute("OreNode",true)
   table.insert(crystals,{part=cp,size=shard.sz,color=shard.c,material=Enum.Material.Neon,transparency=0})
  end

  local node={
   model=vein,
   core=core,
   pos=core.Position,
   crystals=crystals,
   light=light,
   baseBrightness=light.Brightness,
   depleted=false,
   regenToken=0,
  }
  table.insert(oreNodes,node)
 end
 print(string.format("[MiningShop] Built 2 MiningTerminal kiosks and %d OreNodes",#oreNodes))
end
task.spawn(buildMiningShop)
local function setupCoffeeExchange()
 local function ensurePrompt(part,actionText,objectText)
  if not part or not part:IsA("BasePart") then return end
  local existing=part:FindFirstChildOfClass("ProximityPrompt")
  if existing then
   existing.ActionText=actionText
   existing.ObjectText=objectText
   existing.MaxActivationDistance=12
   existing.KeyboardKeyCode=Enum.KeyCode.F
   existing.RequiresLineOfSight=false
   return existing
  end
  local prompt=Instance.new("ProximityPrompt")
  prompt.Name=part.Name.."Prompt"
  prompt.ActionText=actionText
  prompt.ObjectText=objectText
  prompt.MaxActivationDistance=12
  prompt.KeyboardKeyCode=Enum.KeyCode.F
  prompt.RequiresLineOfSight=false
  prompt.HoldDuration=0.14
  prompt.Parent=part
  return prompt
 end
 local function scanExchange(folder)
  if not folder then return end
  for _,obj in ipairs(folder:GetDescendants()) do
   if obj.Name=="CoffeeExchangeTerminal" and obj:IsA("BasePart") then
    ensurePrompt(obj,"Open Coffee Exchange","Aster Coffee Exchange")
   elseif obj.Name=="ExchangeRoastTerminal" and obj:IsA("BasePart") then
    ensurePrompt(obj,"Open Roastery","Industrial Roastery")
   end
  end
 end
 local boundFolder=nil
 local function bindFolder(folder)
  if not folder or folder==boundFolder then return end
  boundFolder=folder
  scanExchange(folder)
  folder.DescendantAdded:Connect(function(obj)
   if obj.Name=="CoffeeExchangeTerminal" and obj:IsA("BasePart") then
    ensurePrompt(obj,"Open Coffee Exchange","Aster Coffee Exchange")
   elseif obj.Name=="ExchangeRoastTerminal" and obj:IsA("BasePart") then
    ensurePrompt(obj,"Open Roastery","Industrial Roastery")
   end
  end)
 end
 local curMap=workspace:FindFirstChild("Map")
 if curMap then
  local ex=curMap:FindFirstChild("Aster Coffee Exchange")
  if ex then bindFolder(ex) end
  curMap.ChildAdded:Connect(function(ch)
   if ch.Name=="Aster Coffee Exchange" then
    task.wait()
    bindFolder(ch)
   end
  end)
 else
  task.spawn(function()
   local m=workspace:WaitForChild("Map",15)
   if not m then return end
   local ex=m:FindFirstChild("Aster Coffee Exchange")
   if ex then bindFolder(ex) end
   m.ChildAdded:Connect(function(ch)
    if ch.Name=="Aster Coffee Exchange" then
     task.wait()
     bindFolder(ch)
    end
   end)
  end)
 end
 -- SpinSlow AnimTag is animated client-side in Traffic.lua for smooth zero-overhead motion.
end
task.spawn(setupCoffeeExchange)
local orbitalStation
signal.OnServerEvent:Connect(function(pl,key,on)
 if key=="DoorToggle" then return end
 if key=="Stance" then
  if on~="Walk" and on~="Sprint" and on~="Crouch" then return end
  local c=pl.Character
  local h=c and c:FindFirstChildOfClass("Humanoid")
  if not c or not h or h.Health<=0 or c:GetAttribute("Piloting") then return end
  c:SetAttribute("Stance",on)
  local sp=getSuitSpec(pl)
  local baseWalk=sp.walkSpeed or 14
  local targetSpeed=baseWalk
  if on=="Sprint" then
   targetSpeed=sp.sprintSpeed or math.floor(baseWalk*1.5)
  elseif on=="Crouch" then
   targetSpeed=math.floor(baseWalk*0.55)
  end
  local hasSpeedBuff=buffTokens[pl] and buffTokens[pl].WalkSpeed
  if not hasSpeedBuff or targetSpeed>h.WalkSpeed then
   h.WalkSpeed=targetSpeed
  end
  return
 end
 if key=="ShuttleQuick" then
  local c=pl.Character
  if c and (c:GetAttribute("Piloting") or c:GetAttribute("Flying")) then return end
  if orbitalStation and type(orbitalStation.quickTransfer)=="function" and (on=="Aetheria" or on=="Aster") then
   orbitalStation.quickTransfer(pl,on)
  end
  return
 end
 if key=="UseConsumable" then
  local now=os.clock()
  if (lastConsume[pl] or 0)+0.8>now then return end
  if type(on)~="string" then return end
  local spec=getConsumable(on)
  if not spec then return end
  local cur=pl:GetAttribute(on) or 0
  if cur<1 then return end
  local c=pl.Character
  local h=c and c:FindFirstChildOfClass("Humanoid")
  if not h or h.Health<=0 then return end
  lastConsume[pl]=now
  pl:SetAttribute(on,cur-1)
  local parts={}
  if spec.heal and spec.heal>0 then
   h.Health=math.min(h.MaxHealth,h.Health+spec.heal)
   table.insert(parts,string.format("+%d HP",spec.heal))
  end
  if spec.speed and spec.dur and spec.dur>0 then
   applyBuff(pl,h,"WalkSpeed",spec.speed,spec.dur)
   table.insert(parts,string.format("+Speed (%ds)",spec.dur))
  end
  if spec.jump and spec.dur and spec.dur>0 then
   applyBuff(pl,h,"JumpHeight",spec.jump,spec.dur)
   table.insert(parts,string.format("+Jump (%ds)",spec.dur))
  end
  local summary=#parts>0 and table.concat(parts," • ") or "Applied"
  local toneKey=(c:GetAttribute("Piloting")) and "Chime" or "Cup"
  Hotel.message(pl,string.format("Used %s! %s.",spec.name or on,summary),toneKey)
  return
 end
 if key=="PropInteract" then
  local now=os.clock()
  if (lastPropInteract[pl] or 0)+0.65>now then return end
  if type(on)~="string" then return end
  local prop=interactables[on]
  if not prop then return end
  local c=pl.Character local root=c and c.PrimaryPart local h=c and c:FindFirstChild("Humanoid")
  if not root or not h or h.Health<=0 or c:GetAttribute("Piloting") then return end
  if (root.Position-prop.pos).Magnitude>16 then return end
  lastPropInteract[pl]=now
  if prop.cost>0 then
   local credits=pl:GetAttribute("Credits") or 0
   if credits<prop.cost then
    Hotel.message(pl,string.format("Need %d Space Credits!",prop.cost),"Chime")
    return
   end
   pl:SetAttribute("Credits",credits-prop.cost)
  end
  local kind=prop.kind
  if kind=="Cafe" then
   pl:SetAttribute("Coffee",(pl:GetAttribute("Coffee") or 0)+1)
   applyBuff(pl,h,"WalkSpeed",17,18)
   Hotel.message(pl,"Sakura Latte poured. +1 kg Coffee stowed.","Cup")
  elseif kind=="SkyBar" then
   applyBuff(pl,h,"WalkSpeed",21,25)
   applyBuff(pl,h,"JumpHeight",7.8,25)
   Hotel.message(pl,"Zero-G Tonic active! Low-G agility boost (25s).","Cup")
  elseif kind=="DJ" then
   djTrackIndex=(djTrackIndex%#DJ_TRACKS)+1
   local trackName=DJ_TRACKS[djTrackIndex]
   local msg="DJ Deck live: "..trackName.." — Lights syncing!"
   Hotel.message(pl,msg,"Chime")
   for _,other in ipairs(players:GetPlayers()) do
    if other~=pl then
     local oc=other.Character
     local oroot=oc and oc.PrimaryPart
     if oroot and (oroot.Position-prop.pos).Magnitude<=75 then
      Hotel.message(other,msg,"Chime")
     end
    end
   end
  elseif kind=="Chess" then
   chessMoveIndex=(chessMoveIndex%#CHESS_MOVES)+1
   Hotel.message(pl,"Holo-Chess board updated: "..CHESS_MOVES[chessMoveIndex],"Chime")
  elseif kind=="Fountain" then
   local roll=math.random(1,100)
   if roll<=12 then
    pl:SetAttribute("Credits",(pl:GetAttribute("Credits") or 0)+10)
    Hotel.message(pl,"Your coin shimmers gold! Lucky Aster refund: +10 Space Credits.","Chime")
   elseif roll<=22 then
    pl:SetAttribute("Ore",(pl:GetAttribute("Ore") or 0)+2)
    Hotel.message(pl,"Micro-mineral resonance! +2 kg Ore discovered.","Chime")
   else
    Hotel.message(pl,FOUNTAIN_FORTUNES[math.random(1,#FOUNTAIN_FORTUNES)],"Chime")
   end
  elseif kind=="Directory" then
   Hotel.message(pl,tostring(prop.meta or "Station directory online."),"Chime")
  elseif kind=="Telescope" then
   signal:FireClient(pl,"","Scope")
  elseif kind=="StarChart" then
   Hotel.message(pl,"Star Chart  •  Tier I: NOVA-9 (Alba) & JAVA-7 (Java, fresh air)  •  Tier II: CRYO-4 (Cryo)  •  Tier III: PYRO-X (Pyro)  •  Tier IV: AETHER-9 (Aether, fresh air)  •  Tier V Black Market: OBSIDIAN RIFT (ask Riven in Hotel Courtyard).","Chime")
  elseif kind=="Ticket" then
   local stIdx=tonumber(prop.meta) or 1
   local okT1,T1=pcall(function() return require(game.ReplicatedStorage:WaitForChild("LineT1",5)) end)
   local curMap=workspace:FindFirstChild("Map")
   local line1=(curMap and curMap:FindFirstChild("Aster T1")) or workspace:FindFirstChild("Aster T1")
   local epoch1=line1 and line1:GetAttribute("Epoch")
   if okT1 and T1 and epoch1 then
    local legacy=(line1:GetAttribute("Trains") or 1)==1
    local s,_,interval=T1.arrival(workspace:GetServerTimeNow()-epoch1,stIdx,legacy)
    local stName=(T1.stations and T1.stations[stIdx]) or ("T1-0"..stIdx)
    if s>=1.1 and s<T1.dwell-1.1 then
     Hotel.message(pl,string.format("T1-0%d %s  •  Train boarding right now!",stIdx,stName),"Chime")
    else
     local waitSec=math.max(1,math.ceil(s<1.1 and (1.1-s) or (interval-s)))
     Hotel.message(pl,string.format("T1-0%d %s  •  Next train in %ds.",stIdx,stName,waitSec),"Chime")
    end
   else
    local waitSec=90-(math.floor(workspace:GetServerTimeNow())%90)
    Hotel.message(pl,string.format("T1-0%d  •  Next train in %ds.",stIdx,waitSec),"Chime")
   end
  elseif kind=="O2Pod" then
   local sp=getSuitSpec(pl)
   h.MaxHealth=sp.maxHP or 100
   h.Health=h.MaxHealth
   c:SetAttribute("SuitMaxO2",sp.maxO2 or 100)
   c:SetAttribute("SuitO2",sp.maxO2 or 100)
   Hotel.message(pl,"Suit air topped off to "..tostring(sp.maxO2 or 100).."/"..tostring(sp.maxO2 or 100).."! Ready for space.","Chime")
  elseif kind=="FireCab" then
   Hotel.message(pl,"Fire safety kit ready! Pressure looks good.","Chime")
  elseif kind=="HoloTable" then
   Hotel.message(pl,"Station Map  •  Hotel, Line T1, Line T2 Coffee Exchange, Skybus S1 to Aetheria  •  Tier I–IV Planets (JAVA-7 & AETHER-9 fresh air)  •  Tier V Black Market: OBSIDIAN RIFT (ask Riven in Hotel Courtyard)!","Chime")
  elseif kind=="Pedestal" then
   Hotel.message(pl,tostring(prop.meta or "Shipyard module showcase."),"Chime")
  end
  return
 end
 if key=="EVAState" then
  local c=pl.Character
  if c then c:SetAttribute("ZeroGEVA",on==true or nil) end
  return
 end
 if key=="Dig" then
  local now=os.clock()
  local tier=math.clamp(math.floor(tonumber(pl:GetAttribute("ToolTier")) or 1),1,#catalog.handTools)
  local tool=catalog.handTools[tier]
  if (lastDig[pl] or 0)+tool.cooldown>now then return end
  if typeof(on)~="Vector3" then return end
  local c=pl.Character local root=c and c.PrimaryPart local h=c and c:FindFirstChild("Humanoid")
  if not root or not h or h.Health<=0 or c:GetAttribute("Piloting") then return end
  if not ((on-root.Position).Magnitude<=tool.range+6) then return end
  local hitNode,hitDepleted
  local nodesFolder=workspace:FindFirstChild("MiningShop") and workspace.MiningShop:FindFirstChild("OreNodes")
  if nodesFolder then
   for _,node in ipairs(oreNodes) do
    if node.model and node.model.Parent==nodesFolder and (on-node.pos).Magnitude<=10 then
     if not node.depleted then
      hitNode=node
      break
     else
      hitDepleted=true
     end
    end
   end
  end
  if not hitNode and hitDepleted then
   lastDig[pl]=now
   Hotel.message(pl,"Ore crystal regenerating... check back in a moment!","Chime")
   return
  end
  if hitNode then
   local bagCap=tonumber(catalog.PLAYER_CARGO_CAP_KG) or 25
   local usedKg=catalog.calcPlayerCargoKg and catalog.calcPlayerCargoKg(pl) or 0
   local freeKg=math.max(0,bagCap-usedKg)
   if freeKg<0.001 then
    lastDig[pl]=now
    Hotel.message(pl,"Backpack full (25.0 / 25 kg)! Store cargo in your Ship Hold or Coffee Vault.","Chime")
    return
   end
   lastDig[pl]=now
   hitNode.depleted=true
   hitNode.regenToken+=1
   local token=hitNode.regenToken
   hitNode.model:SetAttribute("Depleted",true)
   hitNode.core:SetAttribute("Depleted",true)
   hitNode.light.Brightness=0.08
   local rockColor=Color3.fromHex("353b42")
   for _,cr in ipairs(hitNode.crystals) do
    if cr.part and cr.part.Parent then
     cr.part.Size=cr.size*0.38
     cr.part.Material=Enum.Material.Basalt
     cr.part.Color=rockColor
    end
   end
   task.delay(ORE_REGEN_SECONDS,function()
    if hitNode.regenToken~=token or not hitNode.model or not hitNode.model.Parent then return end
    hitNode.depleted=false
    hitNode.model:SetAttribute("Depleted",false)
    hitNode.core:SetAttribute("Depleted",false)
    hitNode.light.Brightness=hitNode.baseBrightness
    for _,cr in ipairs(hitNode.crystals) do
     if cr.part and cr.part.Parent then
      cr.part.Size=cr.size
      cr.part.Material=cr.material
      cr.part.Color=cr.color
     end
    end
   end)
   local rawYield=math.random(tool.minYield,tool.maxYield)+1
   local yield=math.min(rawYield,math.floor(freeKg+1e-6))
   local total=(pl:GetAttribute("Ore") or 0)+yield
   if yield>0 then pl:SetAttribute("Ore",total) end
   local freeG=math.max(0,math.floor((bagCap-(usedKg+yield))*1000+1e-6))
   local albaGain=math.min(math.random(70,130)*tier,freeG)
   if albaGain>0 then pl:SetAttribute("AlbaRaw",(pl:GetAttribute("AlbaRaw") or 0)+albaGain) end
   if usedKg+yield+albaGain/1000>=bagCap-0.001 then
    Hotel.message(pl,"Backpack full (25 / 25 kg)! Store cargo in Ship Hold or Coffee Vault.","Chime")
   end
   signal:FireClient(pl,"","DigHit",{on,yield,total,"Alba",albaGain})
   return
  end
  local planets=(type(catalog.planets)=="table" and #catalog.planets>0) and catalog.planets or FALLBACK_PLANETS
  local hitPlanet
  for _,p in ipairs(planets) do
   local pc=p.center
   local cpos=typeof(pc)=="Vector3" and pc or (type(pc)=="table" and Vector3.new(pc[1] or 0,pc[2] or 0,pc[3] or 0))
   if cpos and (on-cpos).Magnitude<=(p.atmo or 700) then
    hitPlanet=p
    break
   end
  end
  local onOuterAster=on.X*on.X+on.Z*on.Z>460*460 or on.Y<1515
  if not hitPlanet and not onOuterAster then return end
  if hitPlanet then
   local reqTier=tonumber(hitPlanet.minToolTier) or 1
   if tier<reqTier then
    lastDig[pl]=now
    Hotel.message(pl,"Need Pickaxe Tier "..reqTier.." to mine "..(hitPlanet.name or "this planet").."! Visit the Mining Shop.","Chime")
    return
   end
  end
  -- Server-side terrain check prevents awarding ore/beans for empty-air clicks.
  local dir=on-root.Position
  local dist=dir.Magnitude
  if dist<0.05 then return end
  local terrainHit=false
  local rp=RaycastParams.new()
  rp.FilterType=Enum.RaycastFilterType.Include
  rp.FilterDescendantsInstances={workspace.Terrain}
  local rayHit=workspace:Raycast(root.Position,dir.Unit*(dist+3.5),rp)
  if rayHit and (rayHit.Position-on).Magnitude<=5.5 then
   terrainHit=true
  else
   local okVox,mats=pcall(function()
    local half=Vector3.new(2,2,2)
    local r3=Region3.new(on-half,on+half):ExpandToGrid(4)
    return workspace.Terrain:ReadVoxels(r3,4)
   end)
   if okVox and mats then
    for x=1,#mats do
     for y=1,#mats[x] do
      for z=1,#mats[x][y] do
       if mats[x][y][z]~=Enum.Material.Air then terrainHit=true break end
      end
      if terrainHit then break end
     end
     if terrainHit then break end
    end
   end
  end
  if not terrainHit then return end
  local bagCap=tonumber(catalog.PLAYER_CARGO_CAP_KG) or 25
  local usedKg=catalog.calcPlayerCargoKg and catalog.calcPlayerCargoKg(pl) or 0
  local freeKg=math.max(0,bagCap-usedKg)
  if freeKg<0.001 then
   lastDig[pl]=now
   Hotel.message(pl,"Backpack full (25.0 / 25 kg)! Store cargo in your Ship Hold or Coffee Vault.","Chime")
   return
  end
  lastDig[pl]=now
  workspace.Terrain:FillBall(on,tool.radius,Enum.Material.Air)
  local rawYield=math.random(tool.minYield,tool.maxYield)
  local yield=math.min(rawYield,math.floor(freeKg+1e-6))
  local total=(pl:GetAttribute("Ore") or 0)+yield
  if yield>0 then pl:SetAttribute("Ore",total) end
  local beanName,beanGrams
  local freeG=math.max(0,math.floor((bagCap-(usedKg+yield))*1000+1e-6))
  if hitPlanet and hitPlanet.coffee and freeG>0 then
   local cName=tostring(hitPlanet.coffee)
   local lo,hi=200,360
   if cName=="Cryo" then lo,hi=240,420
   elseif cName=="Pyro" then lo,hi=280,480
   elseif cName=="Aether" then lo,hi=320,540 end
   local rawBeans=math.random(lo,hi)*tier
   if type(tool.beanBonus)=="number" and tool.beanBonus>1 then
    rawBeans=math.floor(rawBeans*tool.beanBonus+0.5)
   end
   beanGrams=math.min(rawBeans,freeG)
   if beanGrams>0 then
    beanName=cName
    local attrKey=cName.."Raw"
    pl:SetAttribute(attrKey,(pl:GetAttribute(attrKey) or 0)+beanGrams)
   end
  end
  if usedKg+yield+(beanGrams or 0)/1000>=bagCap-0.001 then
   Hotel.message(pl,"Backpack full (25 / 25 kg)! Store cargo in Ship Hold or Coffee Vault.","Chime")
  end
  signal:FireClient(pl,"","DigHit",{on,yield,total,beanName,beanGrams})
  return
 end
 if key~="Cuff" or type(on)~="boolean" then return end
 local c=pl.Character
 if not c or not c:GetAttribute("CheckedIn") then return end
 if on and (c:GetAttribute("Piloting") or not c.PrimaryPart or c.PrimaryPart.Anchored) then return end
 c:SetAttribute("ReadingCuff",on)
end)
if not map then
 require(script.Parent.District)
 task.spawn(function()require(script.Parent.City)end)
 task.spawn(require(script.Parent.Asteroid))
end
task.spawn(function()require(script.Parent.Transit)end)
-- The same mapped modules run on the server for ownership and on clients for presentation.
local packages=game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
for _,name in {"HotelLife","Traffic","CityView"} do
 task.spawn(function() require(packages:WaitForChild(name)) end)
end
require(script.Parent.Lift)(signal)
local register=require(script.Parent.Registry)
local active={}
local function join(pl)
 if active[pl] then return end
 active[pl]=true
 pl:SetAttribute("Credits",0)
 for i,v in {2,1,1,1,2} do pl:SetAttribute("Stock"..i,v) end
 pl:SetAttribute("ToolTier",1)
 pl:SetAttribute("Stock9",0)
 pl:SetAttribute("Stock10",1)
 pl:SetAttribute("Ore",0)
 pl:SetAttribute("RefinedAlloy",0)
 pl:SetAttribute("Stock18",2)
 pl:SetAttribute("Stock32",1)
 pl:SetAttribute("Stock34",2)
 pl:SetAttribute("RoastedCoffee",0)
 pl:SetAttribute("GroundCoffee",0)
 pl:SetAttribute("InfusedCoffee",0)
 for _,ck in ipairs(ALL_COFFEE_KEYS) do
  pl:SetAttribute(ck,0)
 end
 pl:SetAttribute("Stock101",8)
 pl:SetAttribute("Stock102",4)
 pl:SetAttribute("Stock103",2)
 pl:SetAttribute("Stock104",2)
 for _,k in ipairs(CONSUMABLE_KEYS) do
  if pl:GetAttribute(k)==nil then pl:SetAttribute(k,0) end
 end
 Hotel.assign(pl)
 task.spawn(function()register(pl)end)
 pl.CharacterAdded:Connect(function(char)
  local h=char:WaitForChild("Humanoid",10)
  local root=char:WaitForChild("HumanoidRootPart",10)
  if not h or not root or not active[pl] or pl.Character~=char then return end
  h.UseJumpPower=false h.WalkSpeed=14 h.JumpHeight=3.4 h.JumpPower=31
  applySuitToChar(pl,char)
  root.AssemblyLinearVelocity=Vector3.zero
  char:PivotTo(Hotel.start(pl))
  char:SetAttribute("CheckedIn",true)
  local diedHandled=false
  h.Died:Connect(function()
   if not diedHandled then
    diedHandled=true
    if register and register.onPlayerDeath then
     pcall(register.onPlayerDeath,pl)
    end
   end
   task.delay(2.4,function()
    if active[pl] and (not pl.Character or pl.Character==char) then pl:LoadCharacterAsync() end
   end)
  end)
 end)
 task.spawn(function()if active[pl] then pl:LoadCharacterAsync() end end)
end
players.PlayerAdded:Connect(join)
players.PlayerRemoving:Connect(function(pl)active[pl]=nil lastDig[pl]=nil lastPropInteract[pl]=nil lastConsume[pl]=nil buffTokens[pl]=nil Hotel.release(pl)end)
for _,pl in players:GetPlayers() do join(pl) end
task.spawn(function()require(script.Parent.Bays)(signal)end)
task.spawn(function()
 local ok,osMod=pcall(function()return require(script.Parent.OrbitalStation)end)
 if ok and osMod then orbitalStation=osMod osMod(signal) else warn("OrbitalStation init failed",osMod) end
end)
local function toVec3(c)
 if typeof(c)=="Vector3" then return c end
 if type(c)=="table" then return Vector3.new(c[1] or 0,c[2] or 0,c[3] or 0) end
 return nil
end
local function getPlanetSpec(name,fallbackCenter,fallbackAtmo,fallbackOxygen)
 local direct=(name=="JAVA-7" and catalog.java7) or (name=="NOVA-9" and catalog.planet) or nil
 if type(direct)=="table" then
  local pos=toVec3(direct.center) or fallbackCenter
  local atmo=type(direct.atmo)=="number" and direct.atmo or fallbackAtmo
  local hasO2=fallbackOxygen
  if direct.hasOxygen~=nil then hasO2=(direct.hasOxygen==true) end
  return pos,atmo,hasO2
 end
 local list=(type(catalog.planets)=="table" and catalog.planets) or FALLBACK_PLANETS
 for _,plSpec in ipairs(list) do
  if plSpec.name==name then
   local pos=toVec3(plSpec.center) or fallbackCenter
   local atmo=type(plSpec.atmo)=="number" and plSpec.atmo or fallbackAtmo
   local hasO2=fallbackOxygen
   if plSpec.hasOxygen~=nil then hasO2=(plSpec.hasOxygen==true) end
   return pos,atmo,hasO2
  end
 end
 return fallbackCenter,fallbackAtmo,fallbackOxygen
end
task.spawn(function()
 -- Attach ProximityPrompts to Black Market Meteor terminals when present in Workspace.Map
 local function wireBMPrompt(obj,title,action)
  if not obj then return end
  local target=obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart",true)
  if not target or target:FindFirstChildOfClass("ProximityPrompt") then return end
  local q=Instance.new("ProximityPrompt")
  q.ObjectText=title
  q.ActionText=action
  q.KeyboardKeyCode=Enum.KeyCode.F
  q.MaxActivationDistance=12
  q.HoldDuration=0.1
  q.RequiresLineOfSight=false
  q.Parent=target
 end
 for _=1,12 do
  local curMap=workspace:FindFirstChild("Map")
  local bm=curMap and curMap:FindFirstChild("Black Market Meteor")
  if bm then
   wireBMPrompt(bm:FindFirstChild("BlackMarketTerminal",true),"BLACK MARKET CONTRABAND","Browse Gear (F)")
   wireBMPrompt(bm:FindFirstChild("BlackMarketFence",true),"SMUGGLER FENCE (+65%)","Sell Coffee (F)")
   break
  end
  task.wait(1)
 end
end)
task.spawn(function()
 -- Wire Riven (Informant_BlackMarket) prompt in Aster Hotel Courtyard
 local mapCost=tonumber(catalog.BLACK_MARKET_MAP_COST) or 40000
 local costTxt=tostring(mapCost)
 if mapCost>=1000 then
  costTxt=string.format("%d,%03d",math.floor(mapCost/1000),mapCost%1000)
 end
 local function hookInformant(npc)
  if not npc then return false end
  local target=npc:IsA("BasePart") and npc or (npc.PrimaryPart or npc:FindFirstChildWhichIsA("BasePart",true))
  if not target then return false end
  local q=target:FindFirstChild("InformantPrompt") or target:FindFirstChildOfClass("ProximityPrompt")
  if not q then
   q=Instance.new("ProximityPrompt")
   q.Name="InformantPrompt"
   q.ObjectText="RIVEN • RIFT BROKER"
   q.ActionText="Buy Rift Coordinates ("..costTxt.." SC)"
   q.KeyboardKeyCode=Enum.KeyCode.F
   q.MaxActivationDistance=12
   q.HoldDuration=0
   q.RequiresLineOfSight=false
   q.Parent=target
  end
  if not q:GetAttribute("Wired") then
   q:SetAttribute("Wired",true)
   q.Triggered:Connect(function(who)
    if who then signal:FireClient(who,"","InformantOpen",true) end
   end)
  end
  return true
 end
 local found=false
 for _=1,10 do
  local npc=workspace:FindFirstChild("Informant_BlackMarket",true)
  if hookInformant(npc) then found=true break end
  task.wait(1)
 end
 if not found then
  local curMap=workspace:FindFirstChild("Map")
  local park=(curMap and curMap:FindFirstChild("Park and promenade")) or workspace
  local anchor=Instance.new("Part")
  anchor.Name="Informant_BlackMarket"
  anchor.Size=Vector3.new(2,5,2)
  anchor.CFrame=CFrame.new(-36,1602.5,-36)
  anchor.Anchored=true anchor.CanCollide=false anchor.Transparency=1
  anchor.Parent=park
  hookInformant(anchor)
 end
end)
local lastO2Tick=os.clock()
local lastHypoxiaWarn=setmetatable({},{__mode="k"})
while task.wait(.5) do
 local nowTick=os.clock()
 local dt=math.clamp(nowTick-lastO2Tick,0.1,1.5)
 lastO2Tick=nowTick
 local bmCfg=(type(catalog.blackMarket)=="table" and catalog.blackMarket) or FALLBACK_BM
 local bmPos=toVec3(bmCfg.center) or Vector3.new(-9000,-6000,11000)
 local bmSafeRad=tonumber(bmCfg.safeRadius) or 240
 local planetsList=(type(catalog.planets)=="table" and #catalog.planets>0) and catalog.planets or FALLBACK_PLANETS
 local aethCenter=(orbitalStation and orbitalStation.center) or (catalog.station and toVec3(catalog.station.center)) or Vector3.new(2200,2650,-3200)
 for pl in pairs(active) do
  local char=pl.Character local root=char and char.PrimaryPart
  if root and char:GetAttribute("CheckedIn") and not char:GetAttribute("Flying") and not char:GetAttribute("Piloting") and not char:GetAttribute("PlanetLanded") and not char:GetAttribute("ZeroGEVA") and not char:GetAttribute("OnShipGravity") and not char:GetAttribute("S1Riding") then
   local p=root.Position
   if p.X*p.X+p.Z*p.Z<950*950 and p.Y<1460 then
    root.AssemblyLinearVelocity=Vector3.zero char:PivotTo(Hotel.start(pl))
    Hotel.message(pl,"Rescue beacon active. You are back in your suite.","Chime")
   else
    local dxA,dzA=p.X-aethCenter.X,p.Z-aethCenter.Z
    local dxB,dzB=p.X-bmPos.X,p.Z-bmPos.Z
    if (dxA*dxA+dzA*dzA)<450*450 and p.Y<2560 then
     root.AssemblyLinearVelocity=Vector3.zero
     char:PivotTo(CFrame.new(aethCenter.X-2,aethCenter.Y+3.6,aethCenter.Z+136))
     char:SetAttribute("SuitO2",getSuitSpec(pl).maxO2 or 100)
     Hotel.message(pl,"Rescue beacon active! You are back on Aetheria.","Chime")
    elseif (dxB*dxB+dzB*dzB)<(bmSafeRad+180)*(bmSafeRad+180) and p.Y<bmPos.Y-90 and p.Y>bmPos.Y-520 then
     root.AssemblyLinearVelocity=Vector3.zero
     char:PivotTo(CFrame.new(bmPos.X,bmPos.Y+22,bmPos.Z+60))
     char:SetAttribute("SuitO2",getSuitSpec(pl).maxO2 or 100)
     Hotel.message(pl,"Smuggler drone fished you out! Back on Obsidian Rift pad.","Chime")
    end
   end
  end
  if root and not char:GetAttribute("Piloting") and not char:GetAttribute("CrewShip") then
   local pos=root.Position
   local dAeth=(pos-aethCenter).Magnitude
   local dBM=(pos-bmPos).Magnitude
   local inAsterDome=(pos.X*pos.X+pos.Z*pos.Z<560*560 and pos.Y>1520 and pos.Y<1980)
   local inAetheria=(dAeth<580)
   local inBM=(dBM<=bmSafeRad)
   local cabinState=char:GetAttribute("CabinO2State")
   local sp=getSuitSpec(pl)
   local maxO2=sp.maxO2 or 100
   local drainMult=sp.drainMult or 1.0
   local refillMult=sp.refillMult or 1.0
   char:SetAttribute("SuitMaxO2",maxO2)
   local suitO2=char:GetAttribute("SuitO2")
   if type(suitO2)~="number" then suitO2=maxO2 end
   if inAsterDome or inAetheria or inBM then
    char:SetAttribute("SuitO2",maxO2)
    char:SetAttribute("AtmoO2State","SAFE")
    if cabinState and not char:GetAttribute("S1Riding") then
     char:SetAttribute("CabinO2State",nil)
    end
   else
    local hitP,hitDist=nil,math.huge
    for _,plSpec in ipairs(planetsList) do
     local pPos=toVec3(plSpec.center)
     local pAtmo=tonumber(plSpec.atmo) or 700
     if pPos then
      local d=(pos-pPos).Magnitude
      if d<=pAtmo and d<hitDist then
       hitP=plSpec hitDist=d
      end
     end
    end
    if hitP then
     local hasO2=(hitP.hasOxygen==true)
     local refill=(tonumber(hitP.o2RefillRate) or 18)*refillMult
     local drain=(tonumber(hitP.o2Drain) or 4.5)*drainMult
     if hasO2 or cabinState=="PRESSURIZED" or cabinState=="SHIP O2" then
      suitO2=math.min(maxO2,suitO2+refill*dt)
      char:SetAttribute("SuitO2",suitO2)
      char:SetAttribute("AtmoO2State","BREATHABLE")
      if hasO2 and cabinState and not char:GetAttribute("S1Riding") then
       char:SetAttribute("CabinO2State",nil)
      end
     else
      suitO2=math.max(0,suitO2-drain*dt)
      char:SetAttribute("SuitO2",suitO2)
      char:SetAttribute("AtmoO2State","TOXIC_NO_O2")
      if suitO2<=0 then
       local h=char:FindFirstChildOfClass("Humanoid")
       if h and h.Health>0 then
        h.Health=math.max(0,h.Health-5*dt)
       end
       if nowTick>=(lastHypoxiaWarn[pl] or 0) then
        lastHypoxiaWarn[pl]=nowTick+4
        Hotel.message(pl,"Out of suit air on "..(hitP.name or "planet").."! Get back to your ship or Aster Station.","Chime")
       end
      end
     end
    else
     char:SetAttribute("AtmoO2State",nil)
    end
   end
  end
 end
end
