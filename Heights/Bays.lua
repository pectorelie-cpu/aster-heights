local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local M=Enum.Material
local frame=require(script.Parent.Airframe)
local profiles=require(script.Parent.Registry)
local Cockpit=require(script.Parent.Cockpit)
local CB
local function getCB()
 if CB then return CB end
 local rs=game:GetService("ReplicatedStorage")
 local mod=rs and rs.FindFirstChild and rs:FindFirstChild("CapitalBlocks")
 if mod then local ok,m=pcall(require,mod) if ok and type(m)=="table" then CB=m end end
 return CB
end
local ink,steel,ivory,brass,cyan,amber="101c29","354757","bcc5bf","a5673e","84f5ed","ffb967"
local green="66e896"
local fleet=Instance.new("Folder",workspace) fleet.Name="Ships"
local map=workspace:FindFirstChild("Map")
local yard=map and map:FindFirstChild("Dry docks") or Instance.new("Folder") yard.Name="Dry docks"
local function sqDist(a,b)
 local d=a-b
 return d.X*d.X+d.Y*d.Y+d.Z*d.Z
end
local function rotXZ(dx,dz,rot)
 local r=(rot or 0)%4
 if r==1 then return dz,-dx
 elseif r==2 then return -dx,-dz
 elseif r==3 then return -dz,dx
 end
 return dx,dz
end
local function p(x,y,z,w,h,d,c,solid,m,parent)
 local a=Instance.new("Part")
 a.Anchored=true a.Size=V(w,h,d) a.Position=V(x,1600+y,z)
 a.Material=m or M.Metal a.Color=C(c) a.CanCollide=solid or false a.CanTouch=false a.CanQuery=a.CanCollide
 a.CastShadow=m~=M.Neon a.Parent=parent or yard return a
end
local function lit(x,y,z,w,h,d,c)return p(x,y,z,w,h,d,c,false,M.Neon)end
local function wall(x,y,z,w,h,d)
 local a=p(x,y,z,w,h,d,ink,true) a.Transparency=1
end
local function sign(x,y,z,w,h,str,face)
 local a=p(x,y,z,w,h,.14,ink)
 local g=Instance.new("SurfaceGui",a) g.Face=face or Enum.NormalId.Back g.LightInfluence=.1 g.CanvasSize=Vector2.new(w*40,h*40)
 local l=Instance.new("TextLabel",g) l.BackgroundTransparency=1 l.Size=UDim2.fromScale(.94,.8) l.Position=UDim2.fromScale(.03,.1)
 l.Text=str l.Font=Enum.Font.GothamBold l.TextScaled=true l.TextColor3=C(ivory)
 return l
end
if not map then
-- Perimeter follows the paving, with openings only at the two station crossings.
for _,s in {-1,1} do
 wall(s*94,18,-65,1,44,114)
 wall(s*52,15,-9,84,29,1)
 wall(s*9.5,6,-3,1,14,16)
 wall(s*82,60,78,1,140,147)
end
wall(-47,12,-121,92,28,1) wall(56,12,-121,76,28,1)
wall(0,60,109,164,140,1)
for _,z in {-155,-393} do
 for _,s in {-1,1} do
  if z==-393 or s<0 then wall(9,8,z+34*s,22,18,.4) end
  if z==-393 then wall(18,8,z+22*s,.45,18,24) end
 end
end
wall(18,7,-155,.45,18,68)

wall(44,9,-370,52,21,.5) wall(23,9,-416,10,21,.5) wall(55,9,-416,32,21,.5)
end
local bays,owned,panels,busy={},{},{},{}
local boundPrompts={}
local MAX_BLOCK_ID=169
local TITAN_FEE=25000
local TITAN_BONUS_PCT=25
do
 local ok,org=pcall(function()
  local rs=game:GetService("ReplicatedStorage")
  local mod=rs and rs.FindFirstChild and rs:FindFirstChild("Origins")
  return mod and require(mod)
 end)
 if ok and type(org)=="table" and type(org.titanYard)=="table" then
  if type(org.titanYard.leaseFee)=="number" then TITAN_FEE=org.titanYard.leaseFee end
  if type(org.titanYard.marketBonus)=="number" then TITAN_BONUS_PCT=math.round((org.titanYard.marketBonus-1)*100) end
 end
end
local function fmtCoins(num)
 local s=tostring(math.floor(tonumber(num) or 0))
 return (s:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function titanLabelText()
 return "LEASE: "..fmtCoins(TITAN_FEE).." Space Credits"
end
local knownPlayers={}
local playerPlacedCache={}
local playerLastWritten={}
local function makeBayState(idx)
 return {
  bayIndex=idx or 0,isTitan=(idx==17),
  blocks={},contribs={},leaves={},links={},crewSeats={},
  doors={},doorStates={},landingGears={},turrets={},
  buttons={},buttonStates={},actions={},actionStates={},actionCooldowns={},
  placedCache={},lastWrittenStock={},shipCargo={},
  invited={},builders={},allowGuestRemoveAny=false,lastContribUsers={},
 }
end
local function panel(x,y,z,n,title)
 p(x,y+1.09,z-.24,2,2.18,.85,steel,true)
 p(x,y+4.4,z,3.54,4.62,.65,brass,true)
 local a=p(x,y+4.4,z+.45,3.18,4.24,.32,ink,true)
 a:SetAttribute("Dock",title) a.Name="DockPanel" a:SetAttribute("Dock",title) a:SetAttribute("Index",n)
 panels[n]=a
 local q=Instance.new("ProximityPrompt",a) q.KeyboardKeyCode=Enum.KeyCode.F q.ObjectText=title q.ActionText="Access terminal" q.HoldDuration=.16 q.MaxActivationDistance=9
 return q
end
local function center(i)return (i-6.5)*56 end
local function gridLimits(i)
 if i==17 then return {12,14,17} end
 if i and i>=13 then return {7,10,10} end
 return {4,8,5}
end
local function bayCenterPos(i)
 if i<=12 then return V(center(i),1533.9,-521) end
 local b=bays[i]
 if b and b.center then return b.center end
 local orb=workspace:FindFirstChild("OrbitalStation")
 if orb then
  if orb.GetDescendants then
   for _,d in orb:GetDescendants() do
    if d and d.GetAttribute then
     local bi=d:GetAttribute("GridBay") or d:GetAttribute("CenterBay") or (d.Name=="BuildGrid" and d:GetAttribute("Bay"))
     if bi==i and d.Position then
      local c=d.Position+V(0,d:GetAttribute("CenterOffsetY") or 1.7,0)
      if b then b.center=c end
      return c
     end
    end
   end
  end
  local attr=orb.GetAttribute and orb:GetAttribute("BayCenter"..i)
  if attr then
   local c=attr+V(0,1.5,0)
   if b then b.center=c end
   return c
  end
  if orb.FindFirstChild then
   local node=orb:FindFirstChild("CapitalBay"..i,true)
   if node and node.Position then
    local c=node.Position
    if b then b.center=c end
    return c
   end
  end
 end
 if script.Parent and script.Parent.FindFirstChild then
  local osMod=script.Parent:FindFirstChild("OrbitalStation")
  if osMod then
   local ok,m=pcall(require,osMod)
   if ok and type(m)=="table" and type(m.capitalBays)=="table" and m.capitalBays[i] then
    local entry=m.capitalBays[i]
    local c=entry.center or (entry.x and V(entry.x,entry.y or 2651.9,entry.z or -3375))
    if c then if b then b.center=c end return c end
   end
  end
 end
 if i==17 then return V(2460,2651.9,-3395) end
 return V(2200+(i-14.5)*90,2651.9,-3375)
end
local function nearDeckBay(root,i)
 if not root or not i or not bays[i] then return false end
 local d=root.Position-bayCenterPos(i)
 local rx,ry,rz
 if i==17 then rx,ry,rz=64,60,82
 elseif i>=13 then rx,ry,rz=44,46,58
 else rx,ry,rz=24,28,40 end
 return math.abs(d.X)<=rx and math.abs(d.Z)<=rz and math.abs(d.Y)<=ry
end
local function registryForBay(i)
 if i and i>=13 and panels[100] then return 100 end
 return 0
end
local function registrySpawnPos(regIdx)
 if regIdx==100 and panels[100] then
  local custom=panels[100].GetAttribute and panels[100]:GetAttribute("ReturnPos")
  if custom then return custom end
  return panels[100].Position+V(0,-0.5,7)
 end
 return V(46,1603.6,-397)
end
local function baySpawnPos(i)
 if i<=12 then return V(center(i),1535.6,-482) end
 local orb=workspace:FindFirstChild("OrbitalStation")
 if orb and orb.GetAttribute then
  local custom=orb:GetAttribute("BaySpawn"..i)
  if custom then return custom end
 end
 if panels[i] and panels[i].Position then
  local custom=panels[i].GetAttribute and panels[i]:GetAttribute("SpawnPos")
  if custom then return custom end
  return panels[i].Position+V(0,-0.5,6)
 end
 return bayCenterPos(i)+V(10,2.0,32)
end
return function(signal)
 local function bindGate(i,glass,leaves)
  if not bays[i] then return end
  local ratio=0
  local travel=(i==17) and 52 or ((i>=13) and 36 or 19.3)
  bays[i].moveGate=function(u)
   if math.abs(u-ratio)<.00001 then return end
   local du=u-ratio
   ratio=u
   for _,row in leaves do
    local t=row[1] and row[1].GetAttribute and row[1]:GetAttribute("GateTravel")
    local step=(t or travel)*du
    local offset=V(0,(row[3] or 1)*step,0)
    if row[1] then
     row[1].Position+=offset
     if row[1].GetAttribute and row[1]:GetAttribute("Edge") then row[1].Color=C(u>.99 and cyan or amber) end
    end
    if row[2] then row[2].Position+=offset row[2].Color=C(u>.99 and cyan or amber) end
   end
   if glass then glass.Transparency=.9+.1*u end
  end
 end
 local function bindTerminal(i,q)
  if not q or boundPrompts[q] or (q.GetAttribute and q:GetAttribute("PromptBound")) then return end
  boundPrompts[q]=true
  if q.SetAttribute then pcall(function() q:SetAttribute("PromptBound",true) end) end
  q.Triggered:Connect(function(pl)
   signal:FireClient(pl,"","Bays",panels[i])
  end)
 end
 local function setBayLabel(i,text)
  local b=bays[i]
  if b and b.label then b.label.Text=text end
 end
 local function setRegistryBayAttr(n,val)
  if n>=13 then
   if panels[100] then panels[100]:SetAttribute("Bay"..n,val) end
  else
   if panels[0] then panels[0]:SetAttribute("Bay"..n,val) end
  end
 end
 local boundOrbital={}
 local function bindOrbitalStation(orb)
  if not orb or not orb.GetDescendants or boundOrbital[orb] then return end
  boundOrbital[orb]=true
  for i=13,17 do
   if not bays[i] then bays[i]=makeBayState(i) end
   bays[i].bayIndex=i
   bays[i].isTitan=(i==17)
   bays[i].leaves={}
   if orb.GetAttribute then
    local bc=orb:GetAttribute("BayCenter"..i)
    if bc then bays[i].center=bc+V(0,1.5,0) end
   end
  end
  for _,a in orb:GetDescendants() do
   if not a.GetAttribute then continue end
   local gi=a:GetAttribute("GateBay")
   local si=a:GetAttribute("ShieldBay")
   local li=a:GetAttribute("LabelBay")
   local bi=a:GetAttribute("GridBay") or a:GetAttribute("CenterBay") or (a.Name=="BuildGrid" and a:GetAttribute("Bay"))
   if gi and gi>=13 and gi<=17 then
    table.insert(bays[gi].leaves,{a,nil,a:GetAttribute("Direction") or 1})
   elseif si and si>=13 and si<=17 then
    bays[si].shield=a
   elseif li and li>=13 and li<=17 then
    bays[li].label=a
    if bays[li].owner then a.Text=bays[li].owner.Name else a.Text=(li==17) and titanLabelText() or "VACANT" end
   elseif bi and bi>=13 and bi<=17 then
    local oy=a:GetAttribute("CenterOffsetY") or 1.7
    bays[bi].center=a.Position+V(0,oy,0)
   elseif a.Name=="DockPanel" then
    local n=a:GetAttribute("Index")
    if n==100 or (n and n>=13 and n<=17) then
     panels[n]=a
     local q=a:FindFirstChildOfClass("ProximityPrompt")
     if q then bindTerminal(n,q) end
    end
   end
  end
  for i=13,17 do
   if bays[i].owner and panels[100] then panels[100]:SetAttribute("Bay"..i,bays[i].owner.Name) end
   bindGate(i,bays[i].shield,bays[i].leaves)
  end
 end
 for i=13,17 do
  bays[i]=makeBayState(i)
  bindGate(i,nil,{})
 end
 if map then
  for i=1,12 do bays[i]=makeBayState(i) end
  for _,a in yard:GetDescendants() do
   local i=a:GetAttribute("GateBay")
   if i then table.insert(bays[i].leaves,{a,nil,a:GetAttribute("Direction")})
   elseif a:GetAttribute("ShieldBay") then bays[a:GetAttribute("ShieldBay")].shield=a
   elseif a:GetAttribute("LabelBay") then bays[a:GetAttribute("LabelBay")].label=a
   elseif a.Name=="DockPanel" then
    local n=a:GetAttribute("Index") panels[n]=a
    bindTerminal(n,a:FindFirstChildOfClass("ProximityPrompt"))
   end
  end
  for i=1,12 do bindGate(i,bays[i].shield,bays[i].leaves) end
 else
 local function terminal(x,y,z,i,label)bindTerminal(i,panel(x,y,z,i,label))end
 terminal(46,0,-404,0,"BAY REGISTRY")
 sign(46,8.35,-404.45,17.8,1.9,"T2    /    FLIGHT SERVICES")
 for _,s in {-1,1} do
  p(46+s*10,5,-405,1,10,1,steel,true)
  lit(46+s*10,5,-404.46,.18,9,.07,amber)
  lit(46+s*4,.08,-399,.15,.06,9,cyan)
 end
 -- Cross-shaft at the rear of the bays
 p(0,-78,-450,656,2,32,ink,true)
 for _,s in {-1,1} do
  local edge=s*328
  local side=46+s*10
  p((edge+side)/2,-49,-450,math.abs(edge-side),2,32,ink,true)
  p(46+10*s,-29,-450,1,55,26,steel,true)
 end
 p(46,-26,-461,20,60,2,steel,true)
 for j=0,7 do
  lit(46,-4-6*j,-459.9,19,.22,.15,cyan)
 end
 for j=0,80 do
  local x=-320+j*8
  p(x,-63,-465,.54,26,.8,steel)
  lit(x,-64,-464.5,.17,14,.18,j%7==5 and amber or cyan)
 end
 for _,y in {-72,-55} do lit(0,y,-464,650,.16,.24,amber) end
 p(0,-63,-434,656,28,1,steel,true)
 for j=-40,40 do
  p(j*8,-63,-435,1,26,1,ink)
  lit(j*8,-63,-435.6,.25,15,.2,j%7==0 and amber or cyan)
 end
 for i=1,12 do
  local x=center(i)
  local tag=string.format("%02d",i)
  sign(x,-62,-463,14,9,tag)
  local accent=i%2==0 and cyan or amber
  bays[i]=makeBayState(i)
  p(x,-72,-520,56,8,106,steel,true)
  p(x,-27,-520,56,6,106,ink,true)
  p(x,-49,-468,56,38,2,ink,true)
  p(x,-49,-471,15,37,4,steel,true)
  for _,s in {-1,1} do
   p(x+s*27,-49,-531,2,38,82,ink,true)
   p(x+s*27,-49,-474,2,38,12,ink,true)
   p(x+s*27,-43,-485,2,26,10,ink,true)
   lit(x+s*6,-62,-473.1,.29,11,.17,accent)
   for j=0,5 do
    local z=-478-j*17
    p(x+24*s,-49,z,4,38,2,steel,true)
    p(x+21*s,-35,z,2,13,2,ivory).Orientation=V(0,0,s*43)
    lit(x+21.96*s,-53,z,.1,19,.49,accent)
    p(x+25*s,-56,z-7,1,18,11,brass)
    lit(x+14*s,-30.8,z,1.1,.46,13,ivory)
    if j%2==0 then
     local l=Instance.new("PointLight",lit(x+15*s,-37,z,1,1,1,amber))
     l.Parent.Transparency=1
     l.Color=C("ffe3bc") l.Brightness=1.5 l.Range=45
    end
   end
   lit(x+17*s,-67.9,-520,.15,.05,89,amber)
   for j=0,17 do
    p(x+18.6*s,-67.92,-482-4.6*j,1.6,.05,1,brass).Orientation=V(0,30*s,0)
   end
   p(x+s*24,-49,-573,6,44,6,ivory,true)
   lit(x+s*20.94,-49,-574,.28,35,3,accent)
   lit(x+s*24,-49,-576.1,.6,36,.2,accent)
  end
  p(x,-30,-573,42,6,6,steel,true)
  sign(x,-30,-576.12,26,4,"ASTER   /   "..tag,Enum.NormalId.Front)
  sign(x,-47,-473.2,13,7,tag,Enum.NormalId.Front)
  bays[i].label=sign(x,-54,-473.2,14,2.4,"VACANT",Enum.NormalId.Front)
  local glass=p(x,-49,-569,42,38,.22,cyan,true,M.Glass) glass.Transparency=.9 bays[i].shield=glass
  -- The inner pressure field stays solid for pedestrians. Only this bay's pilot can cross it.
  local leaves={}
  for _,s in {-1,1} do
   local y=-49+s*9.5
   local door=p(x,y,-569.6,42,19,.78,steel,true)
   local edge=lit(x,y-s*9.14,-569.6,41,.29,1.05,amber)
   table.insert(leaves,{door,edge,s})
   for j=1,4 do
    local stripe=p(x,y+(j-2.5)*4,-569.6,41,.17,.91,ink)
    table.insert(leaves,{stripe,nil,s})
   end
  end
  glass:SetAttribute("ShieldBay",i)
  bays[i].label:SetAttribute("LabelBay",i)
  for _,row in leaves do
   row[1]:SetAttribute("GateBay",i) row[1]:SetAttribute("Direction",row[3])
   if row[2] then
    row[2]:SetAttribute("GateBay",i) row[2]:SetAttribute("Direction",row[3]) row[2]:SetAttribute("Edge",true)
   end
  end
  bindGate(i,glass,leaves)
  p(x,-67.8,-521,27,.4,33,ink,true).Name="BuildGrid"
  for j=-5,4 do lit(x+j*3+1.5,-67.56,-521,.045,.035,33,"416574") end
  for j=-6,5 do lit(x,-67.55,-521+j*3+1.5,27,.035,.035,"416574") end
  -- Suspended service crane, tucked above the usable volume.
  p(x,-33,-548,43,1.4,2.4,brass)
  p(x-10,-34,-548,6,2,4,steel)
  for _,s in {-1,1} do
   p(x-10+s*1.35,-39,-548,.13,9,.13,ivory)
   lit(x+s*15,-67.54,-521,.12,.08,39,cyan)
   lit(x,-67.54,-521+s*19.4,30,.08,.12,cyan)
   for k=0,3 do
    local z=-545-k*5
    p(x+19*s,-66.55,z,3.8,2.9,4.2,steel,true)
    p(x+19*s,-65.02,z,3.86,.19,4.25,brass)
    for _,a in {-1,1} do
     p(x+19*s,-66.48,z+a*1.45,3.95,3.08,.24,ink)
    end
    lit(x+17.05*s,-66,z,.09,.18,1.5,accent)
   end
  end
  p(x-10,-43.6,-548,4,1.3,1.5,brass)
  lit(x-10,-44.3,-548,2,.14,.5,amber)
  terminal(x+12,-68,-493,i,"SHIPYARD "..tag)
  sign(x,-58,-494,13,2.2,"BUILD DECK   /   "..tag)
  for _,s in {-1,1} do p(x+6*s,-63,-494,.36,10,.36,steel,true) end
 end
 yard.Parent=workspace
 end
 -- Bind OrbitalStation Aetheria Mega Capital Drydocks (13..16) now or when added
 local existingOrb=workspace:FindFirstChild("OrbitalStation")
 if existingOrb then bindOrbitalStation(existingOrb) end
 if workspace.ChildAdded then
  workspace.ChildAdded:Connect(function(ch)
   if ch and ch.Name=="OrbitalStation" then
    task.spawn(function()
     task.wait()
     bindOrbitalStation(ch)
    end)
   end
  end)
 end
 task.spawn(function()require(script.Parent.LocalLift)(yard,p,lit,sign)end)
 task.spawn(function()require(script.Parent.Concourse)(yard,p,lit,sign,signal)end)
 local STARTER_CAP={[18]=2,[32]=1,[34]=2,[101]=8,[102]=4,[103]=2,[104]=2,[105]=2}
 local CARGO_KG_ITEMS={"Ore","RefinedAlloy","Coffee","RoastedCoffee","GroundCoffee","InfusedCoffee"}
 local CARGO_GRAM_ITEMS={"AlbaRaw","AlbaRoasted","AlbaGround","AlbaInfused","JavaRaw","JavaRoasted","JavaGround","JavaInfused","CryoRaw","CryoRoasted","CryoGround","CryoInfused","PyroRaw","PyroRoasted","PyroGround","PyroInfused","AetherRaw","AetherRoasted","AetherGround","AetherInfused"}
 local GRAM_ITEM_SET={}
 for _,k in CARGO_GRAM_ITEMS do GRAM_ITEM_SET[k]=true end
 local DEPOSIT_ITEMS={"Ore","RefinedAlloy","Coffee","RoastedCoffee","GroundCoffee","InfusedCoffee","AlbaRaw","AlbaRoasted","AlbaGround","AlbaInfused","JavaRaw","JavaRoasted","JavaGround","JavaInfused","CryoRaw","CryoRoasted","CryoGround","CryoInfused","PyroRaw","PyroRoasted","PyroGround","PyroInfused","AetherRaw","AetherRoasted","AetherGround","AetherInfused"}
 local function getOriginsCatalog()
  local rs=game:GetService("ReplicatedStorage")
  local mod=rs and rs.FindFirstChild and rs:FindFirstChild("Origins")
  if mod then
   local ok,m=pcall(require,mod)
   if ok and type(m)=="table" then return m end
  end
  return nil
 end
 local function setShipCargoKg(pl,b,kg)
  local rounded=math.floor(math.max(0,kg)*100+0.5)/100
  pl:SetAttribute("ShipCargoKg",rounded)
  if b and b.build and b.build.SetAttribute then
   b.build:SetAttribute("ShipCargoKg",rounded)
  end
  return rounded
 end
 local function wholesaleLineValue(cat,key,qty,titanMult)
  if qty<=0 then return 0 end
  local base=0
  if cat and cat.commodities then
   for _,row in cat.commodities do
    if row.key==key then base=qty*row.sell break end
   end
  end
  if base==0 and cat and cat.coffeeGrades then
   for _,row in cat.coffeeGrades do
    if row.key==key then base=(qty/1000)*row.sellPerKg break end
   end
  end
  if base<=0 then return 0 end
  local earned=math.ceil(base)
  if titanMult~=1 then earned=math.ceil(earned*titanMult) end
  return earned
 end
 local function calcCargoMaxKg(blocks)
  local cb=getCB()
  local maxKg=5
  if not blocks then return maxKg end
  for _,blk in blocks do
   local kind=blk[4]
   local spec=cb and cb.get and cb.get(kind)
   if spec and type(spec.cargo)=="number" then
    maxKg+=spec.cargo
   elseif kind==8 then
    maxKg+=100
   elseif kind==92 then
    maxKg+=12
   elseif kind==93 then
    maxKg+=180
   elseif kind==118 then
    maxKg+=250
   elseif kind==119 then
    maxKg+=500
   elseif kind==120 then
    maxKg+=1000
   elseif kind==153 then
    maxKg+=2000
   end
  end
  return maxKg
 end
 local function calcCargoUsedKg(cargo)
  if not cargo then return 0 end
  local kg=0
  for _,k in CARGO_KG_ITEMS do
   local n=cargo[k]
   if type(n)=="number" and n>0 then kg+=n end
  end
  local grams=0
  for _,k in CARGO_GRAM_ITEMS do
   local n=cargo[k]
   if type(n)=="number" and n>0 then grams+=n end
  end
  return kg+(grams/1000)
 end
 local function findOnlinePlayer(userId)
  if type(userId)~="number" then return nil end
  if game.Players and game.Players.GetPlayers then
   local ok,list=pcall(function() return game.Players:GetPlayers() end)
   if ok and type(list)=="table" then
    for _,pObj in list do
     if pObj and pObj.UserId==userId then return pObj end
    end
   end
  end
  for _,bay in bays do
   if bay.owner and bay.owner.UserId==userId then return bay.owner end
  end
  local kp=knownPlayers[userId]
  if kp and kp.Parent then return kp end
  return nil
 end
 local function countPlacedByUser(userId,excludeBayIdx)
  local counts={}
  if not userId then return counts end
  for bi=1,17 do
   if bi~=excludeBayIdx then
    local bay=bays[bi]
    if bay and bay.blocks then
     for j,blk in bay.blocks do
      local k=blk[4]
      if k and k>=1 then
       local uid=(bay.contribs and bay.contribs[j]) or (bay.owner and bay.owner.UserId)
       if uid==userId then counts[k]=(counts[k] or 0)+1 end
      end
     end
    end
   end
  end
  return counts
 end
 local function capTotalOwnedPlayer(pl,k)
  local cur=pl:GetAttribute("Stock"..k)
  if cur==nil then cur=STARTER_CAP[k] or 0 end
  local lastTbl=playerLastWritten[pl]
  local cacheTbl=playerPlacedCache[pl]
  local last=lastTbl and lastTbl[k]
  local old=cacheTbl and cacheTbl[k] or 0
  if last~=nil and cur==last then return cur+old end
  return cur
 end
 local function countBlocks(blocks)
  local counts={}
  for _,v in blocks do
   local k=v[4]
   if k and k>=1 then counts[k]=(counts[k] or 0)+1 end
  end
  return counts
 end
 local function remainingForPlayer(pl,extraBlocks,excludeBayIdx)
  local left={
   2+(pl:GetAttribute("Plates") or 0),
   1+(pl:GetAttribute("Cockpits") or 0),
   1+(pl:GetAttribute("Reactors") or 0),
   1+(pl:GetAttribute("Gyros") or 0),
   2+(pl:GetAttribute("Retro") or 0),
   pl:GetAttribute("OxygenTanks") or 0,
   pl:GetAttribute("FuelTanks") or 0,
   pl:GetAttribute("CargoPods") or 0,
   pl:GetAttribute("MiningDrills") or 0,
   1+(pl:GetAttribute("Batteries") or 0),
   pl:GetAttribute("Generators") or 0,
   pl:GetAttribute("CrewSeats") or 0,
   pl:GetAttribute("Roasters") or 0,
   pl:GetAttribute("Infusers") or 0,
   pl:GetAttribute("Spotlights") or 0,
   pl:GetAttribute("Wings") or 0,
   pl:GetAttribute("ShieldCaps") or 0,
  }
  local used=countPlacedByUser(pl.UserId,excludeBayIdx)
  if extraBlocks then
   for k,n in countBlocks(extraBlocks) do
    used[k]=(used[k] or 0)+n
   end
  end
  for k=1,17 do
   if used[k] then left[k]-=used[k] end
  end
  local seenCap={}
  for k in STARTER_CAP do seenCap[k]=true end
  for k in used do if k>=18 and k<=MAX_BLOCK_ID then seenCap[k]=true end end
  local cacheTbl=playerPlacedCache[pl]
  if cacheTbl then
   for k in cacheTbl do if k>=18 and k<=MAX_BLOCK_ID then seenCap[k]=true end end
  end
  for k in seenCap do
   left[k]=capTotalOwnedPlayer(pl,k)-(used[k] or 0)
  end
  return left,used
 end
 local function remainingKindForPlayer(pl,k)
  if k<=17 then return remainingForPlayer(pl)[k] or 0 end
  local used=countPlacedByUser(pl.UserId)[k] or 0
  return capTotalOwnedPlayer(pl,k)-used
 end
 local function syncPlayerStock(pl)
  if not pl or not pl.Parent then return end
  local left,used=remainingForPlayer(pl)
  for k=1,17 do
   if left[k]~=nil then pl:SetAttribute("Stock"..k,math.max(0,left[k])) end
  end
  local newCache={}
  local newLast={}
  for k=18,MAX_BLOCK_ID do
   if left[k]~=nil then
    local rem=math.max(0,left[k])
    pl:SetAttribute("Stock"..k,rem)
    if (used[k] or 0)>0 then
     newCache[k]=used[k]
     newLast[k]=rem
    end
   end
  end
  playerPlacedCache[pl]=newCache
  playerLastWritten[pl]=newLast
 end
 local function missingNames(left)
  local cb=getCB()
  local fallbackNames={
   "Hull Plate","Cockpit","Reactor","Gyroscope","Retro Thruster","O2 Tank","Fuel Tank",
   "Cargo Pod","Mining Drill","Battery Pack","Solar Generator","Crew Seat","Coffee Roaster",
   "Grinder & Infuser","Spotlight","Armor Wing","Shield Cap"
  }
  local missing={}
  for k,rem in left do
   if rem<0 then
    local spec=cb and cb.get and cb.get(k)
    local nm=(spec and spec.name) or fallbackNames[k] or ("Block #"..k)
    table.insert(missing,nm.." (need "..tostring(-rem).." more)")
   end
  end
  table.sort(missing)
  return missing
 end
 local function sortedIdCsv(tbl)
  local ids={}
  if tbl then
   for uid,flag in tbl do
    if flag and type(uid)=="number" then table.insert(ids,uid) end
   end
  end
  table.sort(ids)
  local out={}
  for idx,uid in ids do out[idx]=tostring(uid) end
  return table.concat(out,",")
 end
 local function syncCoopAttrs(i)
  local panelPart=panels[i]
  local b=bays[i]
  if not panelPart or not panelPart.SetAttribute or not b then return end
  local ownerId=b.owner and b.owner.UserId or nil
  panelPart:SetAttribute("CoopOwner",ownerId)
  panelPart:SetAttribute("CoopOwnerName",b.owner and b.owner.Name or nil)
  panelPart:SetAttribute("CoopBuilders",sortedIdCsv(b.builders))
  panelPart:SetAttribute("CoopInvited",sortedIdCsv(b.invited))
  panelPart:SetAttribute("CoopRemoveAny",b.allowGuestRemoveAny==true)
  local contribCount=0
  if b.blocks and b.contribs and ownerId then
   for j=1,#b.blocks do
    local cid=b.contribs[j]
    if cid~=nil and cid~=ownerId then contribCount+=1 end
   end
  end
  panelPart:SetAttribute("CoopContribCount",contribCount)
 end
 local function isHelm(kind)
  local cb=getCB()
  if cb and cb.isHelm then return cb.isHelm(kind) end
  return kind==2 or kind==59 or kind==60
 end
 local function isController(kind)
  local cb=getCB()
  if cb and cb.isController then return cb.isController(kind) end
  return kind==2 or kind==12 or kind==59 or kind==60 or kind==61 or kind==62 or kind==63
   or kind==97 or kind==98 or kind==99
 end
 local function isControllable(kind)
  if (kind>=143 and kind<=155 and kind~=153) or (kind>=156 and kind<=169) then return true end
  local cb=getCB()
  if cb and cb.isControllable then return cb.isControllable(kind) end
  return kind==3 or kind==5 or kind==9 or kind==13 or kind==14 or kind==15 or kind==17
   or kind==32 or kind==33 or kind==34 or kind==35 or kind==46
   or (kind>=47 and kind<=54) or kind==58
   or (kind>=69 and kind<=77) or kind==80 or kind==81 or kind==82
   or kind==89 or kind==90 or kind==94 or kind==95 or kind==96 or kind==100
   or kind==114 or kind==122 or kind==123 or kind==124 or kind==125
   or kind==136 or kind==138 or kind==141 or kind==142
 end
 local function defaultChannel(kind)
  if (kind>=143 and kind<=147) or kind==152 then return 1
  elseif kind>=156 and kind<=161 then return 2
  elseif kind>=163 and kind<=166 then return 3
  elseif kind==148 or kind==149 or kind==150 or kind==151 or kind==154 or kind==155 or kind==162 or (kind>=167 and kind<=169) then return 4
  end
  local cb=getCB()
  if cb and cb.defaultChannel then return cb.defaultChannel(kind) end
  if kind==9 or kind==89 or kind==90 then return 1
  elseif kind==13 or kind==14 or kind==94 or kind==95 then return 2
  elseif kind==15 or kind==32 or kind==33 or kind==34 or kind==35 then return 3
  elseif kind==17 or kind==3 or kind==5 then return 4
  end
  return 4
 end
 local function encodeLinks(links)
  if not links or #links==0 then return "" end
  local out={}
  for _,l in links do
   if type(l)=="table" and type(l[1])=="number" and type(l[2])=="number" and type(l[3])=="number" then
    table.insert(out,tostring(l[1])..":"..tostring(l[2])..":"..tostring(l[3]))
   end
  end
  return table.concat(out,";")
 end
 local function findHelm(blocks)
  for idx,v in blocks do if isHelm(v[4]) then return idx end end
 end
 local function hasLink(links,src,dst)
  for idx,l in links do if l[1]==src and l[2]==dst then return idx end end
 end
 local function dstLinked(links,dst)
  for _,l in links do if l[2]==dst then return true end end
  return false
 end
 local function autoLink(b,newIdx)
  b.links=b.links or {}
  local v=b.blocks[newIdx]
  if not v then return end
  if isHelm(v[4]) then
   for idx,a in b.blocks do
    if isControllable(a[4]) and not dstLinked(b.links,idx) then
     table.insert(b.links,{newIdx,idx,defaultChannel(a[4])})
    end
   end
  elseif isControllable(v[4]) then
   local cp=findHelm(b.blocks)
   if cp and not hasLink(b.links,cp,newIdx) then
    table.insert(b.links,{cp,newIdx,defaultChannel(v[4])})
   end
  end
 end
 local function sanitizeLinks(blocks,links)
  local out={}
  if type(links)=="table" then
   for _,l in links do
    if type(l)=="table" and #l==3 then
     local s,d,ch=l[1],l[2],l[3]
     if type(s)=="number" and type(d)=="number" and type(ch)=="number"
      and s%1==0 and d%1==0 and ch%1==0
      and s>=1 and s<=#blocks and d>=1 and d<=#blocks and ch>=1 and ch<=4
      and isController(blocks[s][4]) and isControllable(blocks[d][4])
      and not hasLink(out,s,d) then
      table.insert(out,{s,d,ch})
     end
    end
   end
  elseif links==nil then
   local cp=findHelm(blocks)
   if cp then
    for idx,a in blocks do
     if isControllable(a[4]) then table.insert(out,{cp,idx,defaultChannel(a[4])}) end
    end
   end
  end
  return out
 end
 local function exitCrewChar(pl,char,root)
  local h=char:FindFirstChild("Humanoid")
  for bi,bay in bays do
   if bay.crewSeats then
    for _,seat in bay.crewSeats do
     local sameOwner=bay.owner and char:GetAttribute("CrewShip")==bay.owner.UserId
     if seat and seat.Parent and ((h and seat.Occupant==h) or (sameOwner and char:GetAttribute("CrewSeatModule")==seat:GetAttribute("Module"))) then
      local cf=seat.CFrame
      Cockpit.exitCrew(seat,char)
      if root and root.Parent then
       root.AssemblyLinearVelocity=V(0,0,0)
       root.CFrame=cf and (cf*F(4,2,0)) or F(baySpawnPos(bi))
      end
      return true
     end
    end
   end
  end
  if char:GetAttribute("CrewShip") then
   Cockpit.exitCrew(nil,char)
   local own=pl and owned[pl]
   if own and root and root.Parent then
    root.AssemblyLinearVelocity=V(0,0,0)
    root.CFrame=F(baySpawnPos(own))
   end
   return true
  end
  return false
 end
 local function say(pl,msg) signal:FireClient(pl,msg,"Chime") end
 local function isActionableProp(kind)
  return kind==114 or kind==122 or kind==123 or kind==124 or kind==125 or kind==136 or kind==138
 end
 local function ejectAllSeated(b)
  if not b then return end
  local spawnPos=baySpawnPos(b.bayIndex or 1)
  local function moveOut(char)
   if not char then return end
   local r=char.PrimaryPart
   if r and r.Parent then
    r.AssemblyLinearVelocity=V(0,0,0)
    r.CFrame=F(spawnPos)
   end
  end
  if b.pilot then
   local c=b.pilot
   Cockpit.exit(b,c)
   moveOut(c)
  end
  if b.copilot then
   local c=b.copilot
   Cockpit.exitCoPilot(b,c)
   moveOut(c)
  end
  if b.crewSeats then
   for _,seat in b.crewSeats do
    if seat and seat.Parent and seat.Occupant then
     local c=seat.Occupant.Parent
     Cockpit.exitCrew(seat,c)
     moveOut(c)
    end
   end
  end
 end
 local function fireInteriorProp(pl,b,index,kind,pos)
  if not b or not pl then return false end
  b.actionStates=b.actionStates or {}
  b.actionCooldowns=b.actionCooldowns or {}
  local function emitFX(payload)
   if signal and signal.FireAllClients then
    pcall(function() signal:FireAllClients("","ShipActionFX",payload) end)
   end
  end
  if kind==123 then
   emitFX({"ToiletFlush",pos})
   say(pl,"Toilet flushed!")
   return true
  elseif kind==122 then
   local st=not b.actionStates[index]
   b.actionStates[index]=st
   emitFX({"ShowerToggle",pos,st})
   say(pl,"Shower "..(st and "ON" or "OFF"))
   return true
  elseif kind==125 then
   local st=not b.actionStates[index]
   b.actionStates[index]=st
   emitFX({"JacuzziToggle",pos,st})
   say(pl,"Spa Jacuzzi jets "..(st and "ON" or "OFF"))
   return true
  elseif kind==138 then
   local now=(os and os.clock and os.clock()) or 0
   local last=b.actionCooldowns[index]
   if last~=nil and (now-last)<4 then
    say(pl,"Med-Pod recharging...")
    return false
   end
   b.actionCooldowns[index]=now
   local char=pl.Character
   local hum=char and char:FindFirstChild("Humanoid")
   if hum and (hum.Health==nil or hum.Health>0) then
    local maxHp=hum.MaxHealth or 100
    if hum.Health~=nil then hum.Health=math.min(maxHp,hum.Health+25) end
   end
   emitFX({"MedPulse",pos})
   say(pl,"Med-Pod healed +25 HP!")
   return true
  elseif kind==124 or kind==114 or kind==136 then
   local st=not b.actionStates[index]
   b.actionStates[index]=st
   emitFX({"InteriorFX",pos,kind,st})
   local label=(kind==124 and "Sink") or (kind==114 and "Espresso Bar") or "Holo Cinema"
   say(pl,label.." "..(st and "ON" or "OFF"))
   return true
  end
  return false
 end
 local function toggleDoor(b,index,forceState)
  local door=b.doors and b.doors[index]
  if not door then return false end
  local open=(forceState~=nil) and (forceState==true) or (not door.open)
  door.open=open
  door.token=(door.token or 0)+1
  local tok=door.token
  b.doorStates[index]=open
  local closedHex=(door.kind==33 or door.kind==141 or door.kind==142) and amber or cyan
  if door.leds then
   for _,led in door.leds do
    if led and led.Parent then led.Color=C(open and green or closedHex) end
   end
  end
  local refPart=door.refPart
  local refCF=refPart and refPart.Parent and refPart.CFrame or nil
  local canUseRelCF=refCF and type(refCF)=="userdata" and pcall(function() return refCF*F(0,0,0) end)
  local livePos=canUseRelCF and (refCF*F(door.localPos or V(0,0,0))).Position or (refPart and refPart.Parent and refPart.Position) or door.pos
  if door.isRamp then
   -- Keep ramp leaves solid so players can walk right up/down the lowered ramp.
   for _,entry in door.leaves do
    if entry.part and entry.part.Parent and entry.solid then
     entry.part.CanCollide=true
    end
   end
   if signal and signal.FireAllClients then
    pcall(function() signal:FireAllClients("","ShipActionFX",{"RampWhoosh",livePos}) end)
   end
   task.spawn(function()
    local steps=14
    local startRatio=door.ratio or (open and 0 or 1)
    local targetRatio=open and 1 or 0
    local ax,az=rotXZ(1,0,door.rot)
    local fx,fz=rotXZ(0,-1,door.rot)
    local hingePos=(canUseRelCF and door.hingeLocalPos) and (refCF*F(door.hingeLocalPos)).Position or (door.hingePos or livePos)
    local hingeAxis=canUseRelCF and refCF:VectorToWorldSpace(V(ax,0,az)) or V(ax,0,az)
    local outDir=canUseRelCF and refCF:VectorToWorldSpace(V(fx,0,fz)) or V(fx,0,fz)
    for s=1,steps do
     if door.token~=tok then return end
     local alpha=s/steps
     local u=startRatio+(targetRatio-startRatio)*alpha
     door.ratio=u
     local angle=math.rad(92)*u
     local turnCF=nil
     if CFrame and CFrame.fromAxisAngle then
      local okR,rcf=pcall(function()
       return F(hingePos)*CFrame.fromAxisAngle(hingeAxis,-angle)*F(-hingePos.X,-hingePos.Y,-hingePos.Z)
      end)
      if okR and rcf then turnCF=rcf end
     end
     if not turnCF and CFrame and CFrame.Angles then
      local okR2,rcf2=pcall(function()
       local ry=(door.rot or 0)*math.pi*0.5
       return F(hingePos)*CFrame.Angles(0,ry,0)*CFrame.Angles(-angle,0,0)*CFrame.Angles(0,-ry,0)*F(-hingePos.X,-hingePos.Y,-hingePos.Z)
      end)
      if okR2 and rcf2 then turnCF=rcf2 end
     end
     local cosA,sinA=math.cos(angle),math.sin(angle)
     for _,entry in door.leaves do
      local a=entry.part
      if a and a.Parent then
       local applied=false
       local baseCF=(canUseRelCF and entry.localCF) and (refCF*entry.localCF) or entry.origCF
       if turnCF and baseCF then
        local okA=pcall(function() a.CFrame=turnCF*baseCF end)
        applied=okA
       end
       if not applied then
        local rel=entry.relOffset or V(0,0,0)
        local np=V(
         hingePos.X+rel.X+outDir.X*(rel.Y*sinA),
         hingePos.Y+rel.Y*cosA,
         hingePos.Z+rel.Z+outDir.Z*(rel.Y*sinA)
        )
        if a.CFrame then
         pcall(function() a.CFrame=F(np) end)
        else
         a.Position=np
        end
       end
       if entry.solid then a.CanCollide=true end
      end
     end
     if s<steps then task.wait(.03) end
    end
   end)
   return open
  end
  -- Immediately toggle leaf collision so players can walk straight through
  for _,entry in door.leaves do
   if entry.part and entry.part.Parent and entry.solid then
    entry.part.CanCollide=not open
   end
  end
  -- Smooth slide animation along local X rotated by door.rot
  task.spawn(function()
   local steps=10
   local startRatio=door.ratio or (open and 0 or 1)
   local targetRatio=open and 1 or 0
   for s=1,steps do
    if door.token~=tok then return end
    local alpha=s/steps
    local u=startRatio+(targetRatio-startRatio)*alpha
    door.ratio=u
    for _,entry in door.leaves do
     local a=entry.part
     if a and a.Parent then
      local sx,sz=rotXZ(entry.dir*entry.travel*u,0,door.rot)
      local offset=canUseRelCF and refCF:VectorToWorldSpace(V(sx,0,sz)) or V(sx,0,sz)
      local baseCF=(canUseRelCF and entry.localCF) and (refCF*entry.localCF) or entry.closedCF
      if baseCF then
       a.CFrame=baseCF+offset
      else
       a.Position=entry.closedPos+offset
      end
     end
    end
    if s<steps then task.wait(.03) end
   end
  end)
  return open
 end
 local function triggerWiredTarget(pl,b,dst)
  if not b or not b.blocks or not b.blocks[dst] then return end
  if b.doors and b.doors[dst] then
   toggleDoor(b,dst)
   return
  end
  local dstKind=b.blocks[dst][4]
  local dstAct=b.actions and b.actions[dst]
  local dstPos=dstAct and dstAct.host and dstAct.host.Parent and dstAct.host.Position or (dstAct and dstAct.pos)
  if not dstPos then
   local bc=bayCenterPos(b.bayIndex or 1)
   local blk=b.blocks[dst]
   dstPos=V(bc.X+blk[1]*3,bc.Y+blk[2]*3,bc.Z+blk[3]*3)
  end
  if isActionableProp(dstKind) then
   fireInteriorProp(pl,b,dst,dstKind,dstPos)
  elseif dstKind==15 or dstKind==100 or dstKind==82 or dstKind==81 then
   b.actionStates=b.actionStates or {}
   local st=not b.actionStates[dst]
   b.actionStates[dst]=st
   if b.build and b.build.GetChildren then
    for _,pt in b.build:GetChildren() do
     if pt.GetAttribute and pt:GetAttribute("Module")==dst then
      if dstKind==15 then
       local sl=pt.FindFirstChild and pt:FindFirstChild("ShipSpotLight")
       if sl then sl.Enabled=st end
      elseif dstKind==100 and pt.Material==M.Neon then
       pt.Color=C(st and "ff4238" or amber)
      elseif (dstKind==82 or dstKind==81) and pt.Material==M.Neon then
       pt.Color=C(st and green or cyan)
      end
     end
    end
   end
   if dstKind==100 and signal and signal.FireAllClients then
    pcall(function() signal:FireAllClients("","ShipActionFX",{"SirenToggle",dstPos,st}) end)
   end
   local nm=(dstKind==15 and "Spotlights") or (dstKind==100 and "Alarm Siren") or (dstKind==82 and "Air Vent") or "Gravity"
   say(pl,nm.." "..(st and "ON" or "OFF"))
  end
 end
 local function draw(i)
  local b=bays[i]
  b.seat=nil b.prompt=nil b.copilot=nil b.copilotSeat=nil b.copilotPrompt=nil b.crewSeats={}
  b.doors={} b.doorStates={} b.landingGears={} b.turrets={}
  b.buttons={} b.buttonStates={} b.actions={} b.actionStates={} b.actionCooldowns={}
  b.links=b.links or {}
  b.contribs=b.contribs or {}
  if b.owner then
   b.owner:SetAttribute("Assembled",b.assembled==true)
   b.owner:SetAttribute("Used",#b.blocks)
  end
  local involved={}
  if b.owner then involved[b.owner.UserId]=b.owner end
  if b.builders then
   for uid in b.builders do
    local u=findOnlinePlayer(uid)
    if u then involved[uid]=u end
   end
  end
  local nextContrib={}
  for j=1,#b.blocks do
   local uid=b.contribs[j]
   if uid then
    nextContrib[uid]=true
    local u=findOnlinePlayer(uid)
    if u then involved[uid]=u end
   end
  end
  if b.lastContribUsers then
   for uid in b.lastContribUsers do
    local u=findOnlinePlayer(uid)
    if u then involved[uid]=u end
   end
  end
  b.lastContribUsers=nextContrib
  for _,u in involved do
   syncPlayerStock(u)
  end
  syncCoopAttrs(i)
  if #b.blocks==0 then
   b.links={}
   if b.build then b.build:Destroy() b.build=nil end
   return
  end
  if not b.build then
   local ship=Instance.new("Model")
   ship.Name="Ship "..b.owner.UserId
   ship:SetAttribute("OwnerUserId",b.owner.UserId)
   ship:SetAttribute("HomeBay",i)
   ship.Parent=fleet b.build=ship
  end
  b.build:ClearAllChildren()
  b.buildRev=(b.buildRev or 0)+1
  b.build:SetAttribute("BuildRev",b.buildRev)
  b.build:SetAttribute("Wiring",encodeLinks(b.links))
  local cb=getCB()
  if cb and cb.computeConveyorGraph then
   local cg=cb.computeConveyorGraph(b.blocks)
   b.build:SetAttribute("ConveyorNetworks",cg.networkCount or 0)
   b.build:SetAttribute("ConveyorWarn",(cg.warnings and #cg.warnings>0) and table.concat(cg.warnings,"  •  ") or "")
   b.build:SetAttribute("ConveyorOk",(not cg.warnings or #cg.warnings==0))
  end
  if frame and frame.analyze then
   local okA,af=pcall(frame.analyze,b.blocks)
   if okA and type(af)=="table" then
    b.build:SetAttribute("AirframeWarn",(af.warnings and #af.warnings>0) and table.concat(af.warnings,"  •  ") or "")
   else
    b.build:SetAttribute("AirframeWarn","")
   end
  end
  local baseCenter=bayCenterPos(i)
  for index,v in b.blocks do
   local kind=v[4]
   local rot=(v[5] or 0)%4
   local useBounds=(kind==1 or kind>=18)
   local wx,wy,wz
   if useBounds then
    local minX,maxX,minY,maxY,minZ,maxZ
    if cb and cb.bounds then
     minX,maxX,minY,maxY,minZ,maxZ=cb.bounds(v)
    else
     minX,maxX,minY,maxY,minZ,maxZ=frame.bounds(v)
    end
    local bx=(minX+maxX)*0.5
    local by=(minY+maxY)*0.5
    local bz=(minZ+maxZ)*0.5
    wx,wy,wz=baseCenter.X+bx*3,baseCenter.Y+by*3,baseCenter.Z+bz*3
   else
    wx,wy,wz=baseCenter.X+v[1]*3,baseCenter.Y+v[2]*3,baseCenter.Z+v[3]*3
   end
   local legacyParts=(kind>=3 and kind<=17) and {} or nil
   local legacyRotated=false
   local function part(dx,dy,dz,w,h,d,c,m,solid)
    local a=Instance.new("Part")
    a.Anchored=true a.Size=V(w,h,d) a.Position=V(wx+dx,wy+dy,wz+dz)
    a.Material=m or M.Metal a.Color=C(c)
    a.CanCollide=(solid==true) a.CanTouch=false a.CanQuery=true
    a.CastShadow=m~=M.Neon a.Parent=b.build
    a:SetAttribute("Cell",V(v[1],v[2],v[3]))
    a:SetAttribute("Module",index)
    a:SetAttribute("ModuleKind",kind)
    if rot~=0 then a:SetAttribute("ModuleRot",rot) end
    if legacyParts then legacyParts[#legacyParts+1]=a end
    return a
   end
   local function rotateLegacy()
    if legacyRotated or not legacyParts or rot==0 or not CFrame.Angles then return end
    legacyRotated=true
    pcall(function()
     local pivot=F(wx,wy,wz)
     local inv=pivot:Inverse()
     local turn=CFrame.Angles(0,rot*math.pi*0.5,0)
     for _,lp in legacyParts do
      if lp and lp.Parent and lp.CFrame then
       lp.CFrame=pivot*turn*inv*lp.CFrame
      end
     end
    end)
   end
   if kind==1 then
    if cb and cb.sculpt then
     cb.sculpt(1,rot,wx,wy,wz,part,{assembled=b.assembled,bay=b,index=index,signal=signal})
    else
     part(0,0,0,2.97,2.72,2.97,steel)
     part(0,1.4,0,2.78,.16,2.78,ivory)
     part(0,-.8,0,2.99,.23,2.99,brass)
    end
   elseif kind==2 then
    Cockpit.fit(b,index,v,part,signal,2,rot)
   elseif kind==9 then
    -- Sculpted industrial ship mining drill pointing forward (-Z)
    part(0,0,1.22,2.72,2.72,.38,steel)
    part(0,0,1.02,2.1,2.1,.28,ink)
    part(0,0,.45,2.24,1.94,1.28,ink)
    part(0,1.02,.38,1.22,.28,1.18,steel)
    part(0,1.12,.38,.52,.1,1.02,brass)
    for _,s in {-1,1} do
     part(0,s*.86,-.36,.52,.22,1.16,steel)
     part(s*1.26,0,.38,.36,1.18,1.38,steel)
     part(s*1.44,0,.46,.14,1.88,1.05,ink)
     part(s*1.46,.62,.46,.1,.14,.84,brass)
     part(s*1.26,.48,-.32,.18,.12,.08,cyan,M.Neon)
    end
    local copper="c0743f"
    for _,r in {{-.18,.42,1.92,steel},{-.46,.18,1.72,copper},{-.68,.32,1.48,ink},{-.90,.16,1.32,copper},{-1.10,.30,1.06,steel},{-1.28,.12,.92,copper},{-1.48,.34,.66,ink}} do
     local a=part(0,0,r[1],r[2],r[3],r[3],r[4])
     a.Shape=Enum.PartType.Cylinder a.Orientation=V(0,90,0)
    end
    local tip=part(0,0,-1.74,.28,.44,.44,cyan,M.Neon)
    tip.Shape=Enum.PartType.Cylinder tip.Orientation=V(0,90,0)
    tip:SetAttribute("DrillTip",true)
   elseif kind==10 then
    -- Battery pack: twin dark steel cells, copper busbars, glowing cyan charge strips
    local copper="c0743f"
    part(0,-1.18,0,2.78,.36,2.72,steel)
    part(0,1.14,0,2.52,.22,1.96,ink)
    for _,s in {-1,1} do
     part(s*.68,-.04,0,1.12,2.08,2.14,ink)
     part(s*.68,.98,0,1.18,.2,2.2,steel)
     part(s*.68,-.96,0,1.18,.2,2.2,steel)
     for _,z in {-1.09,1.09} do
      local glow=part(s*.68,.02,z,.24,1.52,.08,cyan,M.Neon)
      glow.Name="BatteryGlow"
     end
     local topGlow=part(s*.68,1.28,0,.64,.1,1.36,cyan,M.Neon)
     topGlow.Name="BatteryGlow"
     part(s*.68,1.18,.82,.42,.24,.28,copper)
     part(s*.68,1.18,-.82,.42,.24,.28,copper)
    end
    for _,z in {-.82,.82} do part(0,1.24,z,1.76,.18,.24,copper) end
    part(0,1.32,0,1.88,.1,.26,brass)
   elseif kind==11 then
    -- Solar generator: plasma turbine hub, brass coil collar, twin angled dark-blue collector wings
    local solar="1d4268"
    part(0,-1.14,0,1.72,.44,2.08,steel)
    local hub=part(0,0,0,2.45,1.28,1.28,steel)
    hub.Shape=Enum.PartType.Cylinder hub.Orientation=V(0,90,0)
    local collar=part(0,0,0,.42,1.52,1.52,brass)
    collar.Shape=Enum.PartType.Cylinder collar.Orientation=V(0,90,0)
    local core=part(0,0,0,.18,1.4,1.4,cyan,M.Neon)
    core.Shape=Enum.PartType.Cylinder core.Orientation=V(0,90,0)
    for _,z in {-1.16,1.16} do
     local cap=part(0,0,z,.22,1.08,1.08,ink)
     cap.Shape=Enum.PartType.Cylinder cap.Orientation=V(0,90,0)
    end
    for _,s in {-1,1} do
     part(s*.56,.42,0,.22,.62,1.8,steel)
     local wing=part(s*.98,.66,0,1.18,.12,2.76,solar)
     wing.Orientation=V(0,0,s*18)
     local trim=part(s*1.48,.82,0,.14,.16,2.82,brass)
     trim.Orientation=V(0,0,s*18)
     local spine=part(s*.98,.72,0,1.12,.06,.16,cyan,M.Neon)
     spine.Orientation=V(0,0,s*18)
     for _,z in {-1.38,1.38} do
      local endTrim=part(s*.98,.66,z,1.2,.16,.12,brass)
      endTrim.Orientation=V(0,0,s*18)
     end
    end
   elseif kind==12 then
    -- Crew seat: bolted titanium co-pilot chair + side console + glowing cyan status bar
    part(0,-1.22,0,2.82,.32,2.82,steel)
    for _,sx in {-1,1} do
     for _,sz in {-1,1} do part(sx*1.12,-1.04,sz*1.12,.22,.1,.22,brass) end
    end
    local base=part(-.2,-.78,.2,1.72,.44,1.62,ink,M.Fabric)
    part(-.2,.28,.96,1.64,1.98,.32,steel,M.Fabric)
    part(-.2,.36,.78,1.22,1.48,.16,ink,M.Fabric)
    part(-.2,1.48,.86,1.02,.52,.28,ink,M.Fabric)
    part(-.2,.85,1.16,1.82,.18,.16,ivory)
    part(-.96,-.32,.14,.2,.72,1.42,steel)
    part(.96,-.16,-.32,.72,1.36,1.92,steel)
    part(.96,.56,-.32,.76,.14,1.96,ink)
    part(.96,.66,-.78,.64,.12,.58,cyan,M.Neon)
    part(.96,.72,.12,.14,.32,.16,brass)
    part(0,-.48,-1.24,2.52,.62,.28,ink)
    part(0,-.24,-1.39,2.1,.12,.06,cyan,M.Neon)
    if b.assembled then
     rotateLegacy()
     Cockpit.fitCrewSeat(b,index,v,base,"Crew",signal,rot)
    end
   elseif kind==13 then
    -- Coffee roaster: copper roasting drum, amber heating coils, top intake hopper, rear exhaust chimney
    local copper="c0743f"
    part(0,-1.18,0,2.76,.36,2.76,steel)
    for _,s in {-1,1} do part(s*.88,-.52,0,.28,1.16,1.88,ink) end
    local drum=part(0,-.14,-.08,1.52,1.62,1.62,copper)
    drum.Shape=Enum.PartType.Cylinder drum.Orientation=V(0,0,90)
    for _,s in {-1,1} do
     local flange=part(s*.82,-.14,-.08,.18,1.76,1.76,brass)
     flange.Shape=Enum.PartType.Cylinder flange.Orientation=V(0,0,90)
     part(s*.56,-.92,-.08,.22,.16,1.44,amber,M.Neon)
    end
    part(0,-.92,-.08,.22,.16,1.44,amber,M.Neon)
    part(0,.88,-.08,1.36,.42,1.36,steel)
    part(0,1.22,-.08,1.68,.3,1.68,brass)
    part(0,1.38,-.08,1.28,.12,1.28,ink)
    local chimney=part(0,.42,1.04,1.98,.54,.54,ink)
    chimney.Shape=Enum.PartType.Cylinder chimney.Orientation=V(0,0,90)
    local rim=part(0,1.36,1.04,.16,.66,.66,brass)
    rim.Shape=Enum.PartType.Cylinder rim.Orientation=V(0,0,90)
    part(0,-.14,-1.04,1.12,.22,.36,amber,M.Neon)
   elseif kind==14 then
    -- Grinder & infuser: conical burr hopper, glowing infusion chamber, pressurized brass spout
    part(0,-1.16,0,2.72,.38,2.72,steel)
    part(0,-.1,.86,1.88,1.88,.84,ink)
    part(0,.62,-.12,1.56,.34,1.56,steel)
    part(0,.98,-.12,1.28,.42,1.28,brass)
    part(0,1.3,-.12,1.64,.24,1.64,steel)
    local glass=part(0,-.24,-.12,1.26,1.22,1.22,"8fd6f2",M.Glass)
    glass.Transparency=.48
    local core=part(0,-.24,-.12,.72,.92,.72,"c6a4ff",M.Neon)
    core.Shape=Enum.PartType.Cylinder core.Orientation=V(0,0,90)
    for _,s in {-1,1} do
     part(s*.76,-.24,-.12,.16,1.38,.22,brass)
    end
    local spout=part(0,-.52,-1.04,.84,.34,.34,brass)
    spout.Shape=Enum.PartType.Cylinder spout.Orientation=V(0,90,0)
    local nozzle=part(0,-.62,-1.44,.16,.44,.44,cyan,M.Neon)
    nozzle.Shape=Enum.PartType.Cylinder nozzle.Orientation=V(0,90,0)
    part(0,-1.02,-.98,.98,.12,.52,amber,M.Neon)
   elseif kind==15 then
    -- Spotlight array: armored yoke, twin floodlight bezels, glowing front -Z lenses + ShipSpotLight
    part(0,-1.08,0,2.54,.44,2.04,steel)
    part(0,-.58,.36,2.32,.46,.52,ink)
    for _,s in {-1,1} do
     part(s*1.08,.04,.22,.28,1.56,.62,steel)
     part(s*1.08,.18,.22,.34,.36,.36,brass)
     part(s*.56,.2,-.04,.92,1.06,1.38,ink)
     part(s*.56,.2,-.78,.98,1.12,.18,steel)
     part(s*.56,.78,-.16,.84,.12,1.12,brass)
     local lens=part(s*.56,.2,-.9,.76,.88,.1,"fff1d6",M.Neon)
     pcall(function()
      local sl=Instance.new("SpotLight")
      sl.Name="ShipSpotLight"
      sl.Face=Enum.NormalId.Front
      sl.Enabled=false
      sl.Range=120
      sl.Brightness=4
      sl.Angle=55
      sl.Color=C("fff1d6")
      sl.Parent=lens
     end)
    end
    part(0,.2,.2,1.42,.26,.44,brass)
   elseif kind==16 then
    -- Armor wing: sloped reinforced titanium plate, brass leading edge, ivory dorsal panel, cyan wingtip strobe
    part(0,-.24,.12,2.98,.56,2.62,steel)
    part(0,.12,.24,2.46,.22,1.98,ivory)
    part(0,-.18,-1.28,2.99,.66,.44,brass)
    part(0,-.56,.08,2.84,.16,2.14,ink)
    for _,s in {-1,1} do
     part(s*.92,-.08,-.12,.18,.34,2.64,ink)
     local strobe=part(s*1.46,-.16,.06,.1,.22,1.62,cyan,M.Neon)
     strobe.Name="WingStrobe"
     local slope=part(s*.56,.08,.96,1.22,.34,.82,steel)
     slope.Orientation=V(-18,0,0)
    end
    part(0,.14,1.22,2.68,.2,.42,brass)
   elseif kind==17 then
    -- Shield capacitor: twin hexagonal coil pylons + glowing violet plasma ring core
    local violet="c6a4ff"
    part(0,-1.18,0,2.78,.36,2.78,steel)
    part(0,1.2,0,2.48,.24,2.48,ink)
    for _,s in {-1,1} do
     part(s*.96,0,0,.52,2.24,1.32,steel)
     for _,y in {-.68,0,.68} do
      part(s*.96,y,0,.68,.24,1.52,brass)
     end
     part(s*1.26,0,0,.12,1.64,.36,violet,M.Neon)
    end
    for j=0,7 do
     local t=math.rad(j*45)
     local seg=part(0,math.sin(t)*.84,math.cos(t)*.84,.36,.3,.54,violet,M.Neon)
     seg.Orientation=V(j*45,0,0)
    end
    part(0,0,0,.92,.92,.92,violet,M.Neon).Shape=Enum.PartType.Ball
    part(0,-.94,0,1.32,.16,1.32,brass)
    part(0,.98,0,1.32,.16,1.32,brass)
   elseif kind>=18 then
    local created={}
    if cb and cb.sculpt then
     local function capPart(dx,dy,dz,w,h,d,c,m,solid)
      local a=part(dx,dy,dz,w,h,d,c,m,solid)
      created[#created+1]=a
      return a
     end
     cb.sculpt(kind,rot,wx,wy,wz,capPart,{assembled=b.assembled,bay=b,index=index,signal=signal})
    else
     created[#created+1]=part(0,0,0,2.8,2.8,2.8,steel,M.Metal,true)
    end
    -- Collect animated/interactive sub-parts
    if kind==141 or kind==142 then
     local leafList,ledList,anchor={}, {}, nil
     local hingeLocalY=nil
     for _,a in created do
      if a and a.Parent then
       local isRampLeaf=(a.GetAttribute and a:GetAttribute("RampPart")==true) or a.Name=="RampLeaf"
       if isRampLeaf then
        if hingeLocalY==nil and a.GetAttribute then
         local hy=a:GetAttribute("RampHingeLocalY")
         if type(hy)=="number" then hingeLocalY=hy end
        end
        leafList[#leafList+1]={
         part=a,
         origPos=a.Position,
         origCF=a.CFrame,
         solid=(a.CanCollide==true),
        }
       elseif a.Name=="DoorStatusLed" then
        ledList[#ledList+1]=a
       elseif not anchor then
        anchor=a
       end
      end
     end
     local hingePos=V(wx,wy+(hingeLocalY or -2.8),wz)
     local refPart=anchor or created[1]
     local refCF=refPart and refPart.CFrame or nil
     local hasInv=refCF and pcall(function() return refCF:Inverse()*F(0,0,0) end)
     local refInv=hasInv and refCF:Inverse() or nil
     for _,entry in leafList do
      local op=entry.origPos or hingePos
      entry.relOffset=V(op.X-hingePos.X,op.Y-hingePos.Y,op.Z-hingePos.Z)
      if refInv and entry.origCF then
       pcall(function() entry.localCF=refInv*entry.origCF end)
      end
     end
     b.doors[index]={
      isRamp=true,
      refPart=refPart,
      localPos=refInv and refCF:PointToObjectSpace(V(wx,wy,wz)) or nil,
      hingeLocalPos=refInv and refCF:PointToObjectSpace(hingePos) or nil,
      leaves=leafList,
      leds=ledList,
      open=false,
      ratio=0,
      kind=kind,
      pos=V(wx,wy,wz),
      hingePos=hingePos,
      rot=rot,
      toggle=function(state)return toggleDoor(b,index,state)end,
     }
     b.doorStates[index]=false
     if b.assembled then
      local qHost=anchor or created[1]
      if qHost and qHost.Parent then
       local q=Instance.new("ProximityPrompt",qHost)
       q.KeyboardKeyCode=Enum.KeyCode.F q.HoldDuration=.12 q.RequiresLineOfSight=false
       q.ObjectText=(kind==142) and "Mega Ramp Gate" or "Drop-Down Ramp"
       q.ActionText=(kind==142) and "Cycle Ramp" or "Drop Boarding Ramp"
       q.MaxActivationDistance=14
       q.Triggered:Connect(function(pl)
        local char=pl.Character local root=char and char.PrimaryPart
        if not root or not qHost.Parent then return end
        if sqDist(root.Position,qHost.Position)>256 then return end
        toggleDoor(b,index)
       end)
      end
     end
    elseif kind==32 or kind==33 then
     local leafList,ledList,anchor={}, {}, nil
     for _,a in created do
      if a and a.Parent then
       if a.Name=="DoorLeafL" or a.Name=="DoorLeafR" then
        leafList[#leafList+1]={
         part=a,
         closedPos=a.Position,
         closedCF=a.CFrame,
         dir=a:GetAttribute("DoorDir") or (a.Name=="DoorLeafL" and -1 or 1),
         travel=a:GetAttribute("DoorTravel") or (kind==33 and 3.65 or 1.08),
         solid=a.CanCollide,
        }
       elseif a.Name=="DoorStatusLed" then
        ledList[#ledList+1]=a
       elseif not anchor then
        anchor=a
       end
      end
     end
     local refPart=anchor or created[1]
     local refCF=refPart and refPart.CFrame or nil
     local hasInv=refCF and pcall(function() return refCF:Inverse()*F(0,0,0) end)
     local refInv=hasInv and refCF:Inverse() or nil
     if refInv then
      for _,entry in leafList do
       if entry.closedCF then
        pcall(function() entry.localCF=refInv*entry.closedCF end)
       end
      end
     end
     b.doors[index]={
      refPart=refPart,
      localPos=refInv and refCF:PointToObjectSpace(V(wx,wy,wz)) or nil,
      leaves=leafList,leds=ledList,open=false,ratio=0,kind=kind,pos=V(wx,wy,wz),rot=rot,
      toggle=function(state)return toggleDoor(b,index,state)end
     }
     b.doorStates[index]=false
     if b.assembled then
      local qHost=anchor or created[1]
      if qHost and qHost.Parent then
       local q=Instance.new("ProximityPrompt",qHost)
       q.KeyboardKeyCode=Enum.KeyCode.F q.HoldDuration=.12 q.RequiresLineOfSight=false
       q.ObjectText=(kind==33) and "Hangar Gate" or "Airlock Door"
       q.ActionText=(kind==33) and "Cycle Hangar Gate" or "Cycle Airlock"
       q.MaxActivationDistance=(kind==33) and 14 or 10
       q.Triggered:Connect(function(pl)
        local char=pl.Character local root=char and char.PrimaryPart
        if not root or not qHost.Parent then return end
        local maxD=(kind==33) and 225 or 144
        if sqDist(root.Position,qHost.Position)>maxD then return end
        toggleDoor(b,index)
       end)
      end
     end
    elseif kind==34 or kind==35 then
     local legs={}
     for _,a in created do
      if a and a.Parent and a.Name=="LandingLeg" then
       legs[#legs+1]={part=a,restPos=a.Position,restCF=a.CFrame}
      end
     end
     b.landingGears[index]={legs=legs,kind=kind,extended=true,pos=V(wx,wy,wz),rot=rot}
    elseif kind>=74 and kind<=77 then
     local heads,barrels={},{}
     for _,a in created do
      if a and a.Parent then
       if a.Name=="TurretHead" then heads[#heads+1]=a
       elseif a.Name=="TurretBarrel" then barrels[#barrels+1]=a
       end
      end
     end
     b.turrets[index]={heads=heads,barrels=barrels,kind=kind,pos=V(wx,wy,wz),rot=rot}
    elseif kind==97 then
     local neonPart,framePart
     for _,a in created do
      if a and a.Parent then
       if a.Material==M.Neon and not neonPart then neonPart=a
       elseif not framePart then framePart=a end
      end
     end
     local host=framePart or neonPart or created[1]
     b.buttons[index]={part=host,led=neonPart,state=false,pos=V(wx,wy,wz)}
     b.buttonStates[index]=false
     if b.assembled and host and host.Parent then
      local q=Instance.new("ProximityPrompt",host)
      q.KeyboardKeyCode=Enum.KeyCode.F q.HoldDuration=.1 q.RequiresLineOfSight=false
      q.ObjectText="Control Button" q.ActionText="Press Button"
      q.MaxActivationDistance=10
      q.Triggered:Connect(function(pl)
       local char=pl.Character local root=char and char.PrimaryPart
       if not root or not host.Parent or sqDist(root.Position,host.Position)>144 then return end
       local st=not b.buttonStates[index]
       b.buttonStates[index]=st
       if b.buttons[index] then b.buttons[index].state=st end
       if neonPart and neonPart.Parent then neonPart.Color=C(st and amber or green) end
       if b.links then
        for _,l in b.links do
         if l[1]==index then triggerWiredTarget(pl,b,l[2]) end
        end
       end
      end)
     end
    elseif isActionableProp(kind) then
     local host
     for _,a in created do
      if a and a.Parent and a.CanCollide then host=a break end
     end
     host=host or created[1]
     local propPos=V(wx,wy,wz)
     b.actions[index]={kind=kind,pos=propPos,host=host}
     if b.assembled and host and host.Parent then
      local objText,actText
      if kind==123 then objText,actText="Zero-G Toilet","Flush Toilet"
      elseif kind==122 then objText,actText="Space Shower","Toggle Shower"
      elseif kind==125 then objText,actText="Spa Jacuzzi","Toggle Spa Jets"
      elseif kind==138 then objText,actText="Medical Cryo-Pod","Use Med-Pod"
      end
      if objText and actText then
       local q=Instance.new("ProximityPrompt",host)
       q.KeyboardKeyCode=Enum.KeyCode.F q.HoldDuration=.12 q.RequiresLineOfSight=false
       q.ObjectText=objText q.ActionText=actText
       q.MaxActivationDistance=10
       q.Triggered:Connect(function(pl)
        local char=pl.Character local root=char and char.PrimaryPart
        if not root or not host.Parent or sqDist(root.Position,host.Position)>144 then return end
        fireInteriorProp(pl,b,index,kind,host.Position)
       end)
      end
     end
    end
    -- Assembled helms & crew/gunner/engineer seats
    if b.assembled then
     if kind==59 or kind==60 then
      Cockpit.fitHelm(b,index,v,part,signal,kind,rot)
     elseif kind==61 then
      Cockpit.fitCrewSeat(b,index,v,part,"Gunner",signal,rot)
     elseif kind==62 then
      Cockpit.fitCrewSeat(b,index,v,part,"Engineer",signal,rot)
     elseif kind==63 then
      Cockpit.fitCrewSeat(b,index,v,part,"Crew",signal,rot)
     end
    end
   elseif kind>=6 then
    local stripe=({[6]=cyan,[7]=amber,[8]="b47455"})[kind]
    if kind==8 then
     part(0,0,0,2.7,2.7,2.7,steel)
     for _,s in {-1,1} do
      part(s*.96,0,0,.18,2.86,2.86,brass)
      part(0,0,s*1.39,1.56,1.31,.1,stripe)
      part(0,0,s*1.46,1.08,.12,.04,ivory)
     end
    else
     for _,s in {-1,1} do
      local function barrel(y,h,r,color)
       local a=part(s*.68,y,0,h,r,r,color) a.Shape=Enum.PartType.Cylinder a.Orientation=V(0,0,90)
      end
      barrel(0,2.36,1.24,ivory)
      for _,j in {-1,1} do barrel(j, .18,1.31,stripe) barrel(j*1.31,.26,.84,steel) end
      barrel(0,.52,1.27,stripe)
     end
    end
   elseif kind==4 then
    part(0,0,0,1.6,1.6,1.6,cyan,M.Neon).Shape=Enum.PartType.Ball
    for j=0,11 do
     local t=math.rad(j*30)
     part(math.cos(t)*1.24,math.sin(t)*1.24,0,.33,.68,1.92,j%3==0 and brass or steel).Orientation=V(0,0,j*30)
    end
    for _,s in {-1,1} do part(0,s*1.38,0,2.4,.2,2.4,ivory) end
   else
    for _,r in {{-.7,1.55,2.65,steel},{.13,.22,2.93,brass},{.58,.65,2.35,ink},{1,.28,2.82,steel},{1.17,.1,2.33,cyan},{1.25,.1,1.78,ink},{1.34,.12,1,cyan}} do
     local a=part(0,0,kind==5 and -r[1] or r[1],r[2],r[3],r[3],kind==5 and r[4]==cyan and amber or r[4],r[4]==cyan and M.Neon or M.Metal)
     a.Shape=Enum.PartType.Cylinder a.Orientation=V(0,90,0)
    end
   end
   rotateLegacy()
  end
 end
 local function free(pl)
  local i=owned[pl] if not i then return end
  local b=bays[i]
  ejectAllSeated(b)
  if pl and pl.Parent and b.shipCargo then
   for k,amt in b.shipCargo do
    if type(amt)=="number" and amt>0 then
     pl:SetAttribute(k,(pl:GetAttribute(k) or 0)+amt)
    end
   end
   b.shipCargo={}
   setShipCargoKg(pl,b,0)
  end
  if b.moveGate then b.moveGate(0) end
  local refundUsers=b.lastContribUsers or {}
  if b.contribs then
   for _,uid in b.contribs do if uid then refundUsers[uid]=true end end
  end
  local notifyIds={}
  if b.builders then
   for uid in b.builders do refundUsers[uid]=true notifyIds[uid]=true end
  end
  if b.invited then
   for uid in b.invited do notifyIds[uid]=true end
  end
  for uid in notifyIds do
   local u=findOnlinePlayer(uid)
   if u then
    if u:GetAttribute("CoopBay")==i then
     u:SetAttribute("CoopBay",nil)
     u:SetAttribute("CoopOwnerId",nil)
    end
    if u:GetAttribute("CoopVisitBay")==i then u:SetAttribute("CoopVisitBay",nil) end
    if b.builders and b.builders[uid] then signal:FireClient(u,"","CoopRevoked",i) end
   end
  end
  b.lastContribUsers=refundUsers
  owned[pl]=nil
  b.assembled=false b.pilot=nil b.copilot=nil b.copilotSeat=nil b.copilotPrompt=nil
  b.blocks={} b.contribs={} b.links={} b.crewSeats={}
  b.doors={} b.doorStates={} b.landingGears={} b.turrets={}
  b.buttons={} b.buttonStates={} b.actions={} b.actionStates={} b.actionCooldowns={}
  b.invited={} b.builders={} b.allowGuestRemoveAny=false
  draw(i)
  b.placedCache={} b.lastWrittenStock={} b.shipCargo={}
  b.owner=nil
  syncCoopAttrs(i)
  setBayLabel(i,(i==17) and titanLabelText() or "VACANT") setRegistryBayAttr(i,nil) pl:SetAttribute("Bay",nil)
 end
 profiles.release=function(pl)
  free(pl)
  busy[pl]=nil
  playerPlacedCache[pl]=nil
  playerLastWritten[pl]=nil
  local uid=pl and pl.UserId
  if uid then
   knownPlayers[uid]=nil
   for bi=1,17 do
    local b=bays[bi]
    if b and ((b.invited and b.invited[uid]) or (b.builders and b.builders[uid])) then
     b.invited[uid]=nil
     b.builders[uid]=nil
     syncCoopAttrs(bi)
    end
   end
  end
 end
 profiles.clearShipCargo=function(pl)
  local i=owned[pl]
  if not i then return 0 end
  local b=bays[i]
  if not b then return 0 end
  local lostKg=calcCargoUsedKg(b.shipCargo)
  b.shipCargo={}
  setShipCargoKg(pl,b,0)
  return lostKg
 end
 game.Players.PlayerRemoving:Connect(profiles.release)
 signal.OnServerEvent:Connect(function(pl,key,action,n,v)
  if busy[pl] or pl:GetAttribute("Resetting") or not pl:GetAttribute("RegistryReady") then return end
  if pl.UserId then knownPlayers[pl.UserId]=pl end
  if key=="RegistryTP" then
   local c=pl.Character local r=c and c.PrimaryPart
   if r and not r.Anchored and not c:GetAttribute("TransitOffset") and not c:GetAttribute("Flying") then
    local h=c:FindFirstChild("Humanoid")
    if h and not h.Sit then r.AssemblyLinearVelocity=V(0,0,0) c:PivotTo(F(46,1604,-397)) end
   end
   return
  end
  if key~="Dock" then return end
  local char=pl.Character local root=char and char.PrimaryPart
  local i=owned[pl]
  if not root or (root.Anchored and not ((action=="TransferCargo" or action=="TransferToExchange" or action=="SellAtDock" or action=="SeatAction") and (char:GetAttribute("Piloting") or (action=="SeatAction" and (char:GetAttribute("CrewShip")~=nil or char:GetAttribute("CoPiloting")~=nil))))) then return end
  local function near(j)return panels[j]~=nil and sqDist(root.Position,panels[j].Position)<121 end
  if action=="CrewExit" then exitCrewChar(pl,char,root) return end
  if action=="SeatAction" then
   local ch=(type(n)=="number" and n%1==0 and n>=1 and n<=4) and n or nil
   local h=char:FindFirstChild("Humanoid")
   local foundBay,seatModIdx
   for _,tb in bays do
    if tb and tb.owner and tb.assembled then
     if tb.seat and tb.seat.Parent and ((h and tb.seat.Occupant==h) or tb.pilot==char) then
      foundBay=tb
      seatModIdx=tb.seat.GetAttribute and tb.seat:GetAttribute("Module")
      break
     end
     if tb.copilotSeat and tb.copilotSeat.Parent and ((h and tb.copilotSeat.Occupant==h) or tb.copilot==char) then
      foundBay=tb
      seatModIdx=tb.copilotSeat.GetAttribute and tb.copilotSeat:GetAttribute("Module")
      break
     end
     if tb.crewSeats then
      for sIdx,cs in tb.crewSeats do
       if cs and cs.Parent and ((h and cs.Occupant==h) or (char:GetAttribute("CrewShip")==tb.owner.UserId and char:GetAttribute("CrewSeatModule")==sIdx)) then
        foundBay=tb
        seatModIdx=(cs.GetAttribute and cs:GetAttribute("Module")) or sIdx
        break
       end
      end
      if foundBay then break end
     end
    end
   end
   if foundBay and foundBay.owner and busy[foundBay.owner] then return end
   if foundBay and seatModIdx and foundBay.links then
    for _,lnk in foundBay.links do
     if lnk[1]==seatModIdx and (ch==nil or lnk[3]==ch) then
      triggerWiredTarget(pl,foundBay,lnk[2])
     end
    end
   end
   return
  end
  if char:GetAttribute("Piloting") and action~="Exit" and action~="Launch" and action~="TransferCargo" and action~="TransferToExchange" and action~="SellAtDock" and action~="SeatAction" then return end
  if action=="Exit" and not char:GetAttribute("Piloting") and char:GetAttribute("CrewShip") then
   exitCrewChar(pl,char,root) return
  end
  if action=="AcceptInvite" then
   local h=char:FindFirstChild("Humanoid")
   if (h and h.Sit) or char:GetAttribute("Flying") then
    say(pl,"Leave your seat before teleporting to a friend's bay!")
    return
   end
   if type(n)=="number" and bays[n] and bays[n].owner and bays[n].invited and bays[n].invited[pl.UserId]==true then
    root.AssemblyLinearVelocity=V(0,0,0)
    root.CFrame=F(baySpawnPos(n))
    pl:SetAttribute("CoopVisitBay",n)
    say(pl,"Joined "..bays[n].owner.Name.."'s Bay "..n.."!")
   end
   return
  end
  if action=="Edit" or action=="Wire" then
   local targetIdx=(type(n)=="number" and n>=1 and n<=17) and n or owned[pl]
   if not targetIdx or not bays[targetIdx] or not bays[targetIdx].owner then return end
   local tb=bays[targetIdx]
   local isOwner=(pl==tb.owner)
   local isBuilder=(tb.builders and tb.builders[pl.UserId]==true)
   if not isOwner and not isBuilder then return end
   if tb.assembled then
    say(pl,"Ship is locked. Click UNLOCK TO EDIT!") return
   end
   if not nearDeckBay(root,targetIdx) then return end
   tb.contribs=tb.contribs or {}
   if action=="Edit" then
    if type(v)~="table" then return end
    local lim=gridLimits(targetIdx)
    for j,k in {lim[1],lim[2],lim[3],MAX_BLOCK_ID} do
     local a=v[j]
     if type(a)~="number" or a%1~=0 or math.abs(a)>k or (j%2==0 and a<0) then return end
    end
    local rot=v[5]
    if rot~=nil and (type(rot)~="number" or rot%1~=0 or rot<0 or rot>3) then return end
    rot=rot or 0
    for j,a in tb.blocks do
     if frame.distance(a,v)==0 then
      if v[4]==0 then
       local contribId=tb.contribs[j] or (tb.owner and tb.owner.UserId)
       if not isOwner and not tb.allowGuestRemoveAny and contribId~=pl.UserId then
        say(pl,"You can only delete your own blocks (Owner can enable Delete Any in Co-op Settings).")
        return
       end
       table.remove(tb.blocks,j)
       local prevId=tb.contribs[j]
       table.remove(tb.contribs,j)
       if prevId then
        tb.lastContribUsers=tb.lastContribUsers or {}
        tb.lastContribUsers[prevId]=true
       end
       if tb.links then
        local kept={}
        for _,l in tb.links do
         if l[1]~=j and l[2]~=j then
          table.insert(kept,{l[1]>j and l[1]-1 or l[1],l[2]>j and l[2]-1 or l[2],l[3]})
         end
        end
        tb.links=kept
       end
       draw(targetIdx)
      end
      return
     end
    end
    if v[4]==0 then return end
    local entry=(rot~=0) and {v[1],v[2],v[3],v[4],rot} or {v[1],v[2],v[3],v[4]}
    local bx0,bx1,by0,by1,bz0,bz1=frame.bounds(entry)
    if bx0<-lim[1] or bx1>lim[1] or by0<0 or by1>lim[2] or bz0<-lim[3] or bz1>lim[3] then
     say(pl,"Module exceeds drydock grid bounds.") return
    end
    for _,a in tb.blocks do
     if frame.distance(a,entry)==0 then return end
    end
    if remainingKindForPlayer(pl,v[4])<=0 then say(pl,"Out of stock.") return end
    table.insert(tb.blocks,entry)
    tb.contribs[#tb.blocks]=pl.UserId
    autoLink(tb,#tb.blocks)
    draw(targetIdx) return
   end
   if action=="Wire" then
    if type(v)~="table" then return end
    local srcIdx,dstIdx,ch=v[1],v[2],v[3]
    if type(srcIdx)~="number" or type(dstIdx)~="number" or type(ch)~="number" then return end
    if srcIdx%1~=0 or dstIdx%1~=0 or ch%1~=0 then return end
    if srcIdx<1 or srcIdx>#tb.blocks or dstIdx<1 or dstIdx>#tb.blocks or ch<1 or ch>4 then return end
    if not isController(tb.blocks[srcIdx][4]) or not isControllable(tb.blocks[dstIdx][4]) then
     say(pl,"Select a controller (Helm/Seat/Button/Sensor) and a controllable module.") return
    end
    tb.links=tb.links or {}
    local existing=hasLink(tb.links,srcIdx,dstIdx)
    if existing then
     if tb.links[existing][3]==ch then
      table.remove(tb.links,existing)
      say(pl,"Wire removed.")
     else
      tb.links[existing][3]=ch
      say(pl,"Wire updated to CH "..ch..".")
     end
    else
     table.insert(tb.links,{srcIdx,dstIdx,ch})
     say(pl,"Wired module #"..srcIdx.." → #"..dstIdx.." (CH "..ch..").")
    end
    draw(targetIdx) return
   end
  end
  local atAsterReg=near(0)
  local atOrbReg=near(100)
  if atAsterReg or atOrbReg then
   if action=="Claim" and not i and type(n)=="number" and bays[n] and not bays[n].owner then
    local okReg=(atAsterReg and n>=1 and n<=12) or (atOrbReg and n>=13 and n<=17)
    if okReg then
     if n==17 and pl:GetAttribute("TitanLeased")~=true then
      local cred=pl:GetAttribute("Credits") or 0
      if cred<TITAN_FEE then
       say(pl,"Titan Bay 17 costs "..fmtCoins(TITAN_FEE).." Space Credits.") return
      end
      pl:SetAttribute("Credits",cred-TITAN_FEE)
      pl:SetAttribute("TitanLeased",true)
      bays[n].owner=pl owned[pl]=n bays[n].bayIndex=n bays[n].isTitan=true
      pl:SetAttribute("Used",0) pl:SetAttribute("Bay",n)
      setBayLabel(n,pl.Name) setRegistryBayAttr(n,pl.Name) syncCoopAttrs(n)
      say(pl,"TITAN BAY 17 UNLOCKED (-"..fmtCoins(TITAN_FEE).." Space Credits)! 25×15×35 grid & +"..TITAN_BONUS_PCT.."% sales!")
     else
      bays[n].owner=pl owned[pl]=n bays[n].bayIndex=n bays[n].isTitan=(n==17)
      pl:SetAttribute("Used",0) pl:SetAttribute("Bay",n)
      setBayLabel(n,pl.Name) setRegistryBayAttr(n,pl.Name) syncCoopAttrs(n)
      if n==17 then
       say(pl,"TITAN MEGA-YARD 17 assigned.")
      else
       say(pl,(n>=13 and "Capital Drydock " or "Bay ")..n.." assigned. Select Transfer to depart.")
      end
     end
    end
   elseif action=="Release" and i then free(pl) say(pl,"Bay released.") end
  end
  if action=="Return" and type(n)=="number" and bays[n] and near(n) then i=n end
  if action=="Visit" and type(n)=="number" and bays[n] and bays[n].owner then
   local okReg=(atAsterReg and n>=1 and n<=12) or (atOrbReg and n>=13 and n<=17)
   if okReg then i=n action="Go" end
  end
  if not i then return end
  local bCenter=bayCenterPos(i)
  local x=bCenter.X
  local regIdx=registryForBay(i)
  if (action=="Go" and (near(0) or near(100))) or (action=="Return" and near(i)) then
   local back=action=="Return"
   if i<=12 then
    if (back and not near(i)) or ((not back) and not near(0)) then return end
    busy[pl]=true root.Anchored=true
    signal:FireClient(pl,"","Transfer",{x,i,back,workspace:GetServerTimeNow()})
    local start=workspace:GetServerTimeNow()
    local function smooth(t)t=math.clamp(t,0,1) return t*t*(3-2*t)end
    repeat
     local t=workspace:GetServerTimeNow()-start
     local u=back and 5-t or t
     if not root.Parent then break end
     root.CFrame=F(46+(x-46)*smooth((u-1.25)/3.2),1535+53*(1-smooth((u-.35)/1.1)),-451)
     task.wait()
    until t>=5
    if root.Parent then
     root.CFrame=back and F(46,1603.6,-397) or F(x,1535.6,-482)
     root.AssemblyLinearVelocity=V(0,0,0) root.Anchored=false
    end
    busy[pl]=nil return
   else
    if (back and not near(i)) or ((not back) and not near(100)) then return end
    busy[pl]=true root.Anchored=true
    signal:FireClient(pl,"","Transfer",{x,i,back,workspace:GetServerTimeNow()})
    task.wait(0.6)
    if root.Parent then
     local dst=back and registrySpawnPos(regIdx) or baySpawnPos(i)
     root.CFrame=F(dst)
     root.AssemblyLinearVelocity=V(0,0,0) root.Anchored=false
     if back then pl:SetAttribute("CoopVisitBay",nil) end
    end
    busy[pl]=nil return
   end
  end
  local b=bays[i]
  if i~=owned[pl] then return end
  local exitPos=(i<=12) and V(x,1536,-498) or baySpawnPos(i)
  if action=="Exit" and b.pilot==char then
   Cockpit.exit(b,char)
   root.CFrame=F(exitPos)
   return
  end
  if (action=="InvitePlayer" or action=="InviteBuilder" or action=="ToggleBuilder" or action=="ToggleRemoveAny" or action=="KickGuest") and near(i) and b.owner==pl then
   if action=="InvitePlayer" then
    if type(n)~="number" or n==pl.UserId then return end
    local targetPl=findOnlinePlayer(n)
    if not targetPl then say(pl,"Player is not online.") return end
    b.invited[n]=true
    syncCoopAttrs(i)
    signal:FireClient(targetPl,"","CoopInvite",{bay=i,ownerName=pl.Name,ownerId=pl.UserId,isTitan=(i==17)})
    say(pl,"Invited "..targetPl.Name.." to Bay "..i..".")
   elseif action=="InviteBuilder" then
    if type(n)~="number" or n==pl.UserId then return end
    local targetPl=findOnlinePlayer(n)
    if not targetPl then say(pl,"Player is not online.") return end
    b.invited[n]=true
    b.builders[n]=true
    targetPl:SetAttribute("CoopBay",i)
    targetPl:SetAttribute("CoopOwnerId",pl.UserId)
    syncCoopAttrs(i)
    signal:FireClient(targetPl,"","CoopInvite",{bay=i,ownerName=pl.Name,ownerId=pl.UserId,isTitan=(i==17)})
    say(targetPl,pl.Name.." invited you to build in Bay "..i.."!")
    say(pl,"Invited "..targetPl.Name.." as a builder in Bay "..i.."!")
   elseif action=="ToggleBuilder" then
    if type(n)~="number" or n==pl.UserId then return end
    local targetPl=findOnlinePlayer(n)
    if b.builders[n] then
     b.builders[n]=nil
     if targetPl then
      if targetPl:GetAttribute("CoopBay")==i then
       targetPl:SetAttribute("CoopBay",nil)
       targetPl:SetAttribute("CoopOwnerId",nil)
      end
      signal:FireClient(targetPl,"","CoopRevoked",i)
      say(targetPl,"Builder access revoked for Bay "..i..".")
     end
     say(pl,"Revoked builder access.")
    else
     b.builders[n]=true
     b.invited[n]=true
     if targetPl then
      targetPl:SetAttribute("CoopBay",i)
      targetPl:SetAttribute("CoopOwnerId",pl.UserId)
      say(targetPl,"Granted builder access for "..pl.Name.."'s Bay "..i.."!")
      say(pl,"Granted builder access to "..targetPl.Name..".")
     else
      say(pl,"Granted builder access.")
     end
    end
    syncCoopAttrs(i)
   elseif action=="ToggleRemoveAny" then
    b.allowGuestRemoveAny=not b.allowGuestRemoveAny
    syncCoopAttrs(i)
    say(pl,"Guests can delete any block: "..(b.allowGuestRemoveAny and "ON" or "OFF"))
   elseif action=="KickGuest" then
    if type(n)~="number" or n==pl.UserId then return end
    b.invited[n]=nil
    b.builders[n]=nil
    local removedCount=0
    if b.contribs and b.blocks then
     for j=#b.blocks,1,-1 do
      if b.contribs[j]==n then
       table.remove(b.blocks,j)
       table.remove(b.contribs,j)
       if b.links then
        local kept={}
        for _,l in b.links do
         if l[1]~=j and l[2]~=j then
          table.insert(kept,{l[1]>j and l[1]-1 or l[1],l[2]>j and l[2]-1 or l[2],l[3]})
         end
        end
        b.links=kept
       end
       removedCount+=1
      end
     end
    end
    if removedCount>0 then
     b.lastContribUsers=b.lastContribUsers or {}
     b.lastContribUsers[n]=true
     draw(i)
    end
    local targetPl=findOnlinePlayer(n)
    if targetPl then
     if targetPl:GetAttribute("CoopBay")==i then
      targetPl:SetAttribute("CoopBay",nil)
      targetPl:SetAttribute("CoopOwnerId",nil)
     end
     if targetPl:GetAttribute("CoopVisitBay")==i then
      targetPl:SetAttribute("CoopVisitBay",nil)
     end
     signal:FireClient(targetPl,"","CoopRevoked",i)
     local tChar=targetPl.Character
     local tRoot=tChar and tChar.PrimaryPart
     if tRoot and nearDeckBay(tRoot,i) then
      tRoot.AssemblyLinearVelocity=V(0,0,0)
      tRoot.CFrame=F(registrySpawnPos(registryForBay(i)))
     end
     local extra=removedCount>0 and (" ("..removedCount.." block(s) returned)") or ""
     say(targetPl,"You were removed from "..pl.Name.."'s Bay "..i.."."..extra)
     say(pl,"Removed "..targetPl.Name.." from Bay "..i.."."..extra)
    else
     say(pl,"Removed guest from Bay "..i..".")
    end
    syncCoopAttrs(i)
   end
   return
  end
  if action=="Assemble" and near(i) and not b.assembled then
   local pilot,reason=frame.validate(b.blocks)
   if not pilot then say(pl,reason) return end
   b.assembled=true draw(i)
   say(pl,"Ship locked and ready! Press F at the helm to board.")
   return
  end
  if action=="AssembleAndBoard" and near(i) then
   if not b.assembled then
    local pilot,reason=frame.validate(b.blocks)
    if not pilot then say(pl,reason) return end
    b.assembled=true draw(i)
   end
   local seat=b.seat
   local h=char:FindFirstChild("Humanoid")
   if seat and seat.Parent and not seat.Occupant and h and (h.Health==nil or h.Health>0) and not h.Sit then
    if b.prompt and b.prompt.Parent then b.prompt.Enabled=false end
    h.PlatformStand=false
    seat:Sit(h)
    task.delay(.2,function()
     if not seat.Parent or b.seat~=seat then return end
     if seat.Occupant~=h then
      if b.prompt and b.prompt.Parent then b.prompt.Enabled=true end
      say(pl,"Ship ready! Press F at the helm to board.")
      return
     end
     b.jump=h:GetStateEnabled(Enum.HumanoidStateType.Jumping)
     h:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
     b.pilot=char h.AutoRotate=false
     char:SetAttribute("PlanetLanded",nil)
     char:SetAttribute("ZeroGEVA",nil)
     char:SetAttribute("Piloting",true)
    end)
   else
    say(pl,"Ship locked and ready! Press F at the helm to board.")
   end
   return
  end
  if action=="AutoWireAll" and near(i) and not b.assembled then
   b.links=b.links or {}
   local srcIdx=findHelm(b.blocks)
   if not srcIdx then
    for idx,blk in b.blocks do
     if isController(blk[4]) then srcIdx=idx break end
    end
   end
   if not srcIdx then
    say(pl,"Place a Cockpit, Helm, or Button first!")
    return
   end
   local added=0
   for idx,blk in b.blocks do
    if idx~=srcIdx and isControllable(blk[4]) and not dstLinked(b.links,idx) then
     table.insert(b.links,{srcIdx,idx,defaultChannel(blk[4])})
     added+=1
    end
   end
   if added>0 then
    draw(i)
    say(pl,"Auto-wired "..added.." device(s) to smart channels!")
   else
    say(pl,"All devices are already wired!")
   end
   return
  end
  if action=="Unassemble" then
   if not b.assembled or not near(i) then return end
   ejectAllSeated(b)
   b.assembled=false draw(i)
   say(pl,"Ship unlocked! Press B to edit your ship.")
   return
  end
  if action=="TransferCargo" then
   local isPiloting=(b.pilot==char or char:GetAttribute("Piloting")==true)
   local atBay=near(i) or nearDeckBay(root,i)
   if not isPiloting and not atBay then return end
   b.shipCargo=b.shipCargo or {}
   local maxKg=calcCargoMaxKg(b.blocks)
   if v=="DepositAll" then
    local used=calcCargoUsedKg(b.shipCargo)
    for _,k in DEPOSIT_ITEMS do
     local avail=pl:GetAttribute(k) or 0
     if avail>0 then
      local isGram=GRAM_ITEM_SET[k]==true
      local unitKg=isGram and 0.001 or 1
      local freeUnits=isGram and math.floor((maxKg-used)*1000+1e-6) or math.floor((maxKg-used)+1e-9)
      local move=math.min(avail,math.max(0,freeUnits))
      if move>0 then
       pl:SetAttribute(k,avail-move)
       b.shipCargo[k]=(b.shipCargo[k] or 0)+move
       used+=move*unitKg
      end
     end
    end
    setShipCargoKg(pl,b,used)
    say(pl,"Deposited cargo to ship holds ("..string.format("%.1f",used).." / "..maxKg.." kg).")
   elseif v=="WithdrawAll" then
    local cat=getOriginsCatalog()
    local bagCap=(cat and tonumber(cat.PLAYER_CARGO_CAP_KG)) or 25
    local usedBagKg=0
    if cat and cat.calcPlayerCargoKg then
     local okU,resU=pcall(cat.calcPlayerCargoKg,pl)
     if okU and type(resU)=="number" then usedBagKg=resU end
    else
     for _,k in DEPOSIT_ITEMS do
      local have=tonumber(pl:GetAttribute(k)) or 0
      if have>0 then usedBagKg+=GRAM_ITEM_SET[k] and (have/1000) or have end
     end
    end
    local movedAny=false
    local leftOnShip=false
    for _,k in DEPOSIT_ITEMS do
     local amt=b.shipCargo[k]
     if type(amt)=="number" and amt>0 then
      local isGram=GRAM_ITEM_SET[k]==true
      local freeKg=math.max(0,bagCap-usedBagKg)
      local freeUnits=isGram and math.floor(freeKg*1000+1e-6) or math.floor(freeKg+1e-9)
      local move=math.min(amt,math.max(0,freeUnits))
      if move>0 then
       pl:SetAttribute(k,(pl:GetAttribute(k) or 0)+move)
       local rem=amt-move
       b.shipCargo[k]=rem>0 and rem or nil
       usedBagKg+=isGram and (move/1000) or move
       movedAny=true
      end
      if b.shipCargo[k] and b.shipCargo[k]>0 then leftOnShip=true end
     end
    end
    local remShipKg=calcCargoUsedKg(b.shipCargo)
    setShipCargoKg(pl,b,remShipKg)
    if not movedAny and leftOnShip then
     say(pl,"Backpack full ("..string.format("%.1f",usedBagKg).." / "..bagCap.." kg max)! Store in Coffee Vault or sell first.")
    elseif leftOnShip then
     say(pl,string.format("Withdrew to backpack (%.1f / %d kg). Remaining %.1f kg kept on ship.",usedBagKg,bagCap,remShipKg))
    else
     say(pl,"Withdrew all ship cargo to personal inventory ("..string.format("%.1f",usedBagKg).." / "..bagCap.." kg).")
    end
   end
   return
  end
  if action=="TransferToExchange" then
   local isPiloting=(b.pilot==char or char:GetAttribute("Piloting")==true)
   local atBay=near(i) or nearDeckBay(root,i)
   if not isPiloting and not atBay then return end
   b.shipCargo=b.shipCargo or {}
   local moved={}
   local hasShip=false
   local fromPlayer={}
   for _,k in DEPOSIT_ITEMS do
    local amt=b.shipCargo[k]
    if type(amt)=="number" and amt>0 then
     moved[k]=(moved[k] or 0)+amt
     hasShip=true
    end
   end
   if v=="All" or not hasShip then
    for _,k in DEPOSIT_ITEMS do
     local avail=pl:GetAttribute(k) or 0
     if type(avail)=="number" and avail>0 then
      moved[k]=(moved[k] or 0)+avail
      fromPlayer[k]=true
     end
    end
   end
   if next(moved)==nil then
    say(pl,"No coffee or ore cargo to send to Aster Coffee Exchange.")
    return
   end
   if not profiles.depositToVault then
    say(pl,"Aster Coffee Exchange vault offline. Your cargo is safe!")
    return
   end
   local okV,coffeeKg,oreQty=pcall(profiles.depositToVault,pl,moved)
   if not okV then
    say(pl,"Could not send cargo right now. Your cargo is safe!")
    return
   end
   b.shipCargo={}
   for k in fromPlayer do pl:SetAttribute(k,0) end
   setShipCargoKg(pl,b,0)
   say(pl,string.format("Sent %.2f kg coffee (%d ore) to Aster Coffee Exchange! Ride Line T2 East (+25%% bonus).",coffeeKg or 0,oreQty or 0))
   return
  end
  if action=="SellAtDock" then
   local isPiloting=(b.pilot==char or char:GetAttribute("Piloting")==true)
   local atBay=near(i) or nearDeckBay(root,i)
   if not isPiloting and not atBay then return end
   b.shipCargo=b.shipCargo or {}
   local cat=getOriginsCatalog()
   local titanActive=(pl:GetAttribute("TitanLeased")==true or pl:GetAttribute("Bay")==17)
   local titanMult=titanActive and ((cat and cat.titanYard and cat.titanYard.marketBonus) or (1+TITAN_BONUS_PCT/100)) or 1
   local sold={}
   local fromPlayer={}
   for _,k in DEPOSIT_ITEMS do
    local amt=b.shipCargo[k]
    if type(amt)=="number" and amt>0 then
     sold[k]=(sold[k] or 0)+amt
    end
   end
   if v=="All" then
    for _,k in DEPOSIT_ITEMS do
     local avail=pl:GetAttribute(k) or 0
     if type(avail)=="number" and avail>0 then
      sold[k]=(sold[k] or 0)+avail
      fromPlayer[k]=true
     end
    end
   end
   local earnedSC=0
   local coffeeKg=0
   local oreQty=0
   for _,k in DEPOSIT_ITEMS do
    local qty=sold[k]
    if qty and qty>0 then
     earnedSC+=wholesaleLineValue(cat,k,qty,titanMult)
     if k=="Ore" or k=="RefinedAlloy" then
      oreQty+=qty
     elseif GRAM_ITEM_SET[k] then
      coffeeKg+=qty/1000
     else
      coffeeKg+=qty
     end
    end
   end
   if earnedSC<=0 then
    say(pl,"No cargo to sell at dock.")
    return
   end
   b.shipCargo={}
   for k in fromPlayer do pl:SetAttribute(k,0) end
   setShipCargoKg(pl,b,0)
   local credits=pl:GetAttribute("Credits") or 0
   pl:SetAttribute("Credits",math.min(1000000000,credits+earnedSC))
   local note=titanActive and " (TITAN)" or ""
   say(pl,string.format("Sold %.2f kg coffee & %d ore at dock%s   /   +%d Space Credits",coffeeKg,oreQty,note,earnedSC))
   return
  end
  if b.assembled and action~="Launch" and action~="Clear" and action~="Save" and action~="Unassemble" and action~="TransferCargo" and action~="TransferToExchange" and action~="SellAtDock" and action~="AssembleAndBoard" then
   say(pl,"Ship is locked. Click UNLOCK TO EDIT!") return
  end
  if action=="Launch" then
   if not b.assembled or not b.seat or b.pilot~=char or b.seat.Occupant~=char:FindFirstChild("Humanoid") then
    say(pl,"Assemble at the terminal, then press F at your helm.") return
   end
   b.bayIndex=i
   b.isTitan=(i==17)
   b.center=bayCenterPos(i)
   busy[pl]=true
   local ok,err=pcall(function()require(script.Parent.Sortie)(pl,b,x,signal,say)end)
   if b.owner==pl and b.moveGate then b.moveGate(0) end
   if not ok then warn(err) say(pl,"Launch aborted. Modules returned to the deck.") end
   Cockpit.exit(b,char)
   char:SetAttribute("Flying",nil)
   if root.Parent then root.Anchored=false root.CFrame=F(exitPos) root.AssemblyLinearVelocity=V(0,0,0) end
   if owned[pl]==i then b.assembled=ok and frame.validate(b.blocks)~=nil end
   busy[pl]=nil
   if pl.Parent and owned[pl]==i then draw(i) end
   return
  end
  if not near(i) then return end
  if action=="Purchase" then
   say(pl,"Take T1 to the ship parts exchange.") return
  elseif action=="Example" then
   local starter={{0,0,-1,2},{0,0,0,4},{0,0,1,3},{1,0,0,1},{-1,0,0,1},{0,0,-2,5}}
   local checkLeft=remainingForPlayer(pl,starter,i)
   local miss=missingNames(checkLeft)
   if #miss>0 then
    say(pl,"Need blocks for Starter Ship: "..table.concat(miss,", "))
    return
   end
   ejectAllSeated(b)
   if b.contribs then
    b.lastContribUsers=b.lastContribUsers or {}
    for _,uid in b.contribs do if uid then b.lastContribUsers[uid]=true end end
   end
   b.blocks=starter
   b.contribs={}
   for j=1,#b.blocks do b.contribs[j]=b.owner and b.owner.UserId end
   b.links=sanitizeLinks(b.blocks,nil)
  elseif action=="Clear" then
   ejectAllSeated(b)
   if b.contribs then
    b.lastContribUsers=b.lastContribUsers or {}
    for _,uid in b.contribs do if uid then b.lastContribUsers[uid]=true end end
   end
   b.blocks={} b.contribs={} b.links={} b.assembled=false
  elseif action=="Save" or action=="Load" then
   busy[pl]=true
   local save=action=="Save"
   local rawSlot=(type(v)=="number") and v or n
   local slot=(type(rawSlot)=="number" and rawSlot%1==0 and rawSlot>=1 and rawSlot<=4) and rawSlot or 1
   local result,links=profiles.blueprint(pl,save and b.blocks or nil,save and b.links or nil,slot)
   busy[pl]=nil
   if not pl.Parent or not owned[pl] then return end
   if save then say(pl,result and ("Blueprint saved to Slot "..slot..".") or ("Blueprint saved to Slot "..slot.." (session).")) return end
   local plan=result
   if not plan then say(pl,"Slot "..slot.." is empty.") return end
   local lim=gridLimits(i)
   local cleanPlan={}
   for _,block in plan do
    if type(block)~="table" or (#block~=4 and #block~=5) then return end
    for j,max in {lim[1],lim[2],lim[3],MAX_BLOCK_ID} do
     local a=block[j]
     if type(a)~="number" or a%1~=0 or math.abs(a)>max or (j==2 and a<0) or (j==4 and a<=0) then return end
    end
    local r=block[5]
    if r~=nil and (type(r)~="number" or r%1~=0 or r<0 or r>3) then return end
    local entry=(r and r~=0) and {block[1],block[2],block[3],block[4],r} or {block[1],block[2],block[3],block[4]}
    local bx0,bx1,by0,by1,bz0,bz1=frame.bounds(entry)
    if bx0<-lim[1] or bx1>lim[1] or by0<0 or by1>lim[2] or bz0<-lim[3] or bz1>lim[3] then
     say(pl,"Ship is too big for this bay! Try a Capital Bay or Titan Bay 17.") return
    end
    cleanPlan[#cleanPlan+1]=entry
   end
   local checkLeft=remainingForPlayer(pl,cleanPlan,i)
   local miss=missingNames(checkLeft)
   if #miss>0 then
    say(pl,"Missing blocks: "..table.concat(miss,", ")) return
   end
   for j,a in cleanPlan do for k=1,j-1 do if frame.distance(a,cleanPlan[k])==0 then say(pl,"Blueprint overlaps existing modules.") return end end end
   ejectAllSeated(b)
   if b.contribs then
    b.lastContribUsers=b.lastContribUsers or {}
    for _,uid in b.contribs do if uid then b.lastContribUsers[uid]=true end end
   end
   b.blocks=cleanPlan
   b.contribs={}
   for j=1,#b.blocks do b.contribs[j]=b.owner and b.owner.UserId end
   b.links=sanitizeLinks(b.blocks,links)
   draw(i) say(pl,"Slot "..slot.." loaded. Press B to edit.") return
  else return end
  draw(i) say(pl,"Build deck ready. Press B beside the grid to edit.")
 end)
end
