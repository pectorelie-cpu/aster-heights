local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local M=Enum.Material
local frame=require(script.Parent.Airframe)
local profiles=require(script.Parent.Registry)
local Cockpit=require(script.Parent.Cockpit)
local ink,steel,ivory,brass,cyan,amber="101c29","354757","bcc5bf","a5673e","84f5ed","ffb967"
local fleet=Instance.new("Folder",workspace) fleet.Name="Ships"
local map=workspace:FindFirstChild("Map")
local yard=map and map:FindFirstChild("Dry docks") or Instance.new("Folder") yard.Name="Dry docks"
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
return function(signal)
 local function bindGate(i,glass,leaves)
  local ratio=0
  bays[i].moveGate=function(u)
   if math.abs(u-ratio)<.00001 then return end
   local delta=19.3*(u-ratio)
   ratio=u
   for _,row in leaves do
    local offset=V(0,row[3]*delta,0)
    row[1].Position+=offset
    if row[1]:GetAttribute("Edge") then row[1].Color=C(u>.99 and cyan or amber) end
    if row[2] then row[2].Position+=offset row[2].Color=C(u>.99 and cyan or amber) end
   end
   glass.Transparency=.9+.1*u
  end
 end
 local function bindTerminal(i,q)
  q.Triggered:Connect(function(pl)
   signal:FireClient(pl,"","Bays",panels[i])
  end)
 end
 if map then
  for i=1,12 do bays[i]={blocks={},leaves={},links={},crewSeats={}} end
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
  for i,b in bays do bindGate(i,b.shield,b.leaves) end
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
  bays[i]={blocks={},links={},crewSeats={}}
  p(x,-72,-520,56,8,106,steel,true)
  if i==7 then
   p(x,-27,-527,56,6,92,ink,true)
   p(5,-27,-474,10,6,14,ink,true)
   p(39,-27,-474,34,6,14,ink,true)
  else p(x,-27,-520,56,6,106,ink,true) end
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
 task.spawn(function()require(script.Parent.LocalLift)(yard,p,lit,sign)end)
 task.spawn(function()require(script.Parent.Concourse)(yard,p,lit,sign,signal)end)
 local function remaining(pl,blocks)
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
  for _,v in blocks do
   local k=v[4]
   if left[k]~=nil then left[k]-=1 end
  end
  return left
 end
 local function isController(kind)return kind==2 or kind==12 end
 local function isControllable(kind)
  return kind==3 or kind==5 or kind==9 or kind==13 or kind==14 or kind==15 or kind==17
 end
 local function defaultChannel(kind)
  if kind==9 then return 1
  elseif kind==13 or kind==14 then return 2
  elseif kind==15 then return 3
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
 local function findCockpit(blocks)
  for idx,v in blocks do if v[4]==2 then return idx end end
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
  if v[4]==2 then
   for idx,a in b.blocks do
    if isControllable(a[4]) and not dstLinked(b.links,idx) then
     table.insert(b.links,{newIdx,idx,defaultChannel(a[4])})
    end
   end
  elseif isControllable(v[4]) then
   local cp=findCockpit(b.blocks)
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
   local cp=findCockpit(blocks)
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
       root.CFrame=cf and (cf*F(4,2,0)) or F(center(bi),1536,-498)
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
    root.CFrame=F(center(own),1536,-498)
   end
   return true
  end
  return false
 end
 local function draw(i)
  local b=bays[i] b.seat=nil b.prompt=nil b.crewSeats={} b.links=b.links or {}
  if b.owner then b.owner:SetAttribute("Assembled",b.assembled==true) b.owner:SetAttribute("Used",#b.blocks) for k,n in remaining(b.owner,b.blocks) do b.owner:SetAttribute("Stock"..k,n) end end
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
  b.build:SetAttribute("Wiring",encodeLinks(b.links))
  for index,v in b.blocks do
   local x,y,z=center(i)+v[1]*3,-66.1+3*v[2],-521+3*v[3]
   local function part(dx,dy,dz,w,h,d,c,m)
    local a=p(x+dx,y+dy,z+dz,w,h,d,c,false,m,b.build)
    a.CanQuery=true a:SetAttribute("Cell",V(v[1],v[2],v[3])) a:SetAttribute("Module",index) a:SetAttribute("ModuleKind",v[4]) return a
   end
   local kind=v[4]
   if kind==1 then
    part(0,0,0,2.97,2.72,2.97,steel)
    part(0,1.4,0,2.78,.16,2.78,ivory)
    part(0,-.8,0,2.99,.23,2.99,brass)
   elseif kind==2 then
    Cockpit.fit(b,index,v,part,signal)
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
     local seat=Instance.new("Seat")
     seat.Name="CrewSeat"
     seat.Size=V(1.85,.24,1.55)
     seat.Position=base.Position+V(0,.28,0)
     seat.Anchored=true seat.CanCollide=false seat.CanTouch=false seat.Transparency=1
     seat:SetAttribute("Module",index) seat:SetAttribute("ModuleKind",12)
     seat.Parent=b.build
     b.crewSeats[index]=seat
     local q=Instance.new("ProximityPrompt",seat)
     q.KeyboardKeyCode=Enum.KeyCode.F q.HoldDuration=.22 q.RequiresLineOfSight=false
     q.ObjectText="Crew station" q.ActionText="Board crew seat" q.MaxActivationDistance=10
     local occupant
     q.Triggered:Connect(function(pl)
      if not b.assembled or seat.Occupant or (not q.Enabled and not b.planetParked) then return end
      local char=pl.Character local root=char and char.PrimaryPart local h=char and char:FindFirstChild("Humanoid")
      if not h or h.Health<=0 or h.Sit or not root or root.Anchored then return end
      local dp=root.Position-seat.Position
      if dp.X*dp.X+dp.Y*dp.Y+dp.Z*dp.Z>121 then return end
      q.Enabled=false
      h.PlatformStand=false
      seat:Sit(h)
      task.delay(.25,function()
       if not seat.Parent or not b.crewSeats or b.crewSeats[index]~=seat then return end
       if seat.Occupant~=h then
        q.Enabled=true signal:FireClient(pl,"Seat unavailable. Step closer and press F again.","Chime") return
       end
       h:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
       h.AutoRotate=false
       occupant=char
       if b.owner then char:SetAttribute("CrewShip",b.owner.UserId) end
       char:SetAttribute("CrewSeatModule",index)
       char:SetAttribute("PlanetLanded",nil)
       char:SetAttribute("ZeroGEVA",nil)
      end)
     end)
     seat:GetPropertyChangedSignal("Occupant"):Connect(function()
      if not seat.Occupant and seat.Parent then
       q.Enabled=true
       if occupant then
        local c=occupant occupant=nil
        if not c:GetAttribute("Flying") then Cockpit.exitCrew(seat,c) end
       end
      end
     end)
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
  end
 end
 local function free(pl)
  local i=owned[pl] if not i then return end
  bays[i].moveGate(0)
  owned[pl]=nil bays[i].assembled=false bays[i].pilot=nil bays[i].blocks={} bays[i].links={} bays[i].crewSeats={} draw(i) bays[i].owner=nil
  bays[i].label.Text="VACANT" panels[0]:SetAttribute("Bay"..i,nil) pl:SetAttribute("Bay",nil)
 end
 local function say(pl,msg) signal:FireClient(pl,msg,"Chime") end
 profiles.release=function(pl)free(pl) busy[pl]=nil end
 game.Players.PlayerRemoving:Connect(profiles.release)
 signal.OnServerEvent:Connect(function(pl,key,action,n,v)
  if busy[pl] or pl:GetAttribute("Resetting") or not pl:GetAttribute("RegistryReady") then return end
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
  if not root or root.Anchored then return end
  local function near(j)return (root.Position-panels[j].Position).Magnitude<11 end
  if action=="CrewExit" then exitCrewChar(pl,char,root) return end
  if char:GetAttribute("Piloting") and action~="Exit" and action~="Launch" then return end
  if action=="Exit" and not char:GetAttribute("Piloting") and char:GetAttribute("CrewShip") then
   exitCrewChar(pl,char,root) return
  end
  if near(0) then
   if action=="Claim" and not i and type(n)=="number" and bays[n] and not bays[n].owner then
    bays[n].owner=pl owned[pl]=n pl:SetAttribute("Used",0) pl:SetAttribute("Bay",n)
    bays[n].label.Text=pl.Name panels[0]:SetAttribute("Bay"..n,pl.Name)
    say(pl,"Bay "..n.." assigned. Select Transfer to depart.")
   elseif action=="Release" and i then free(pl) say(pl,"Bay released.") end
  end
  if action=="Return" and type(n)=="number" and bays[n] and near(n) then i=n end
  if action=="Visit" and type(n)=="number" and bays[n] and bays[n].owner and near(0) then i=n action="Go" end
  if not i then return end
  local x=center(i)
  if (action=="Go" and near(0)) or (action=="Return" and near(i)) then
   busy[pl]=true root.Anchored=true
   local back=action=="Return"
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
  end
  local b=bays[i]
  if i~=owned[pl] then return end
  if action=="Exit" and b.pilot==char then
   Cockpit.exit(b,char)
   root.CFrame=F(x,1536,-498)
   return
  end
  if action=="Assemble" and near(i) and not b.assembled then
   local pilot,reason=frame.validate(b.blocks)
   if not pilot then say(pl,reason) return end
   b.assembled=true draw(i)
   say(pl,"Assembly complete. Press F at the cockpit to board.")
   return
  end
  if b.assembled and action~="Launch" and action~="Clear" and action~="Save" then
   say(pl,"Assembly locked. Clear deck to recover your modules.") return
  end
  if action=="Launch" then
   if not b.assembled or not b.seat or b.pilot~=char or b.seat.Occupant~=char:FindFirstChild("Humanoid") then
    say(pl,"Assemble at the terminal, then press F at your cockpit.") return
   end
   busy[pl]=true
   local ok,err=pcall(function()require(script.Parent.Sortie)(pl,b,x,signal,say)end)
   if b.owner==pl then b.moveGate(0) end
   if not ok then warn(err) say(pl,"Launch aborted. Modules returned to the deck.") end
   Cockpit.exit(b,char)
   char:SetAttribute("Flying",nil)
   if root.Parent then root.Anchored=false root.CFrame=F(x,1536,-498) root.AssemblyLinearVelocity=V(0,0,0) end
   if owned[pl]==i then b.assembled=ok and frame.validate(b.blocks)~=nil end
   busy[pl]=nil
   if pl.Parent and owned[pl]==i then draw(i) end
   return
  end
  if action=="Edit" then
   local d=root.Position-V(x,1532,-521)
   if math.abs(d.X)>24 or math.abs(d.Z)>38 or math.abs(d.Y)>28 or type(v)~="table" then return end
   for j,k in {4,8,5,17} do local a=v[j] if type(a)~="number" or a%1~=0 or math.abs(a)>k or (j%2==0 and a<0) then return end end
   for j,a in b.blocks do
    if frame.distance(a,v)==0 then
     if v[4]==0 then
      table.remove(b.blocks,j)
      if b.links then
       local kept={}
       for _,l in b.links do
        if l[1]~=j and l[2]~=j then
         table.insert(kept,{l[1]>j and l[1]-1 or l[1],l[2]>j and l[2]-1 or l[2],l[3]})
        end
       end
       b.links=kept
      end
      draw(i)
     end
     return
    end
   end
   if v[4]==0 then return end
   if remaining(pl,b.blocks)[v[4]]<=0 then say(pl,"Out of stock.") return end
   local supported=v[2]==0
   for _,a in b.blocks do if frame.distance(a,v)==1 then supported=true end end
   if not supported then return end
   table.insert(b.blocks,{v[1],v[2],v[3],v[4]})
   autoLink(b,#b.blocks)
   draw(i) return
  end
  if action=="Wire" then
   local d=root.Position-V(x,1532,-521)
   if math.abs(d.X)>24 or math.abs(d.Z)>38 or math.abs(d.Y)>28 or type(v)~="table" then return end
   local srcIdx,dstIdx,ch=v[1],v[2],v[3]
   if type(srcIdx)~="number" or type(dstIdx)~="number" or type(ch)~="number" then return end
   if srcIdx%1~=0 or dstIdx%1~=0 or ch%1~=0 then return end
   if srcIdx<1 or srcIdx>#b.blocks or dstIdx<1 or dstIdx>#b.blocks or ch<1 or ch>4 then return end
   if not isController(b.blocks[srcIdx][4]) or not isControllable(b.blocks[dstIdx][4]) then
    say(pl,"Select a controller (Cockpit/Crew seat) and a controllable module.") return
   end
   b.links=b.links or {}
   local existing=hasLink(b.links,srcIdx,dstIdx)
   if existing then
    if b.links[existing][3]==ch then
     table.remove(b.links,existing)
     say(pl,"Wire removed.")
    else
     b.links[existing][3]=ch
     say(pl,"Wire updated to CH "..ch..".")
    end
   else
    table.insert(b.links,{srcIdx,dstIdx,ch})
    say(pl,"Wired module #"..srcIdx.." → #"..dstIdx.." (CH "..ch..").")
   end
   draw(i) return
  end
  if not near(i) then return end
  if action=="Purchase" then
   say(pl,"Take T1 to the ship parts exchange.") return
  elseif action=="Example" then
   b.blocks={{0,0,-1,2},{0,0,0,4},{0,0,1,3},{1,0,0,1},{-1,0,0,1},{0,0,-2,5}}
   b.links=sanitizeLinks(b.blocks,nil)
  elseif action=="Clear" then b.blocks={} b.links={} b.assembled=false
  elseif action=="Save" or action=="Load" then
   busy[pl]=true
   local save=action=="Save"
   local result,links=profiles.blueprint(pl,save and b.blocks or nil,save and b.links or nil)
   busy[pl]=nil
   if not pl.Parent or not owned[pl] then return end
   if save then say(pl,result and "Blueprint saved." or "Blueprint saved for this session.") return end
   local plan=result
   if not plan then say(pl,"No blueprint available.") return end
   for _,block in plan do
    if type(block)~="table" or #block~=4 then return end
    for j,max in {4,8,5,17} do
     local a=block[j]
     if type(a)~="number" or a%1~=0 or math.abs(a)>max or (j==2 and a<0) or (j==4 and a<=0) then return end
    end
   end
   for _,left in remaining(pl,plan) do if left<0 then say(pl,"Blueprint exceeds current stock.") return end end
   for j,a in plan do for k=1,j-1 do if frame.distance(a,plan[k])==0 then say(pl,"Legacy blueprint overlaps the taller cockpit.") return end end end
   b.blocks=table.clone(plan)
   b.links=sanitizeLinks(b.blocks,links)
  else return end
  draw(i) say(pl,"Build deck ready. Press B beside the grid to edit.")
 end)
end
