local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pl=game.Players.LocalPlayer
local D={}
local CB
do
 local ok,mod=pcall(function()return require(game.ReplicatedStorage.CapitalBlocks)end)
 if ok and type(mod)=="table" then CB=mod end
end
-- Readout is available before ignition, without depending on flight telemetry.
function D.parked(parts,coffee)
 local bins={{{0,180,180}},{{0,100,100}},{{0,0,5}},{{0,40,40}}}
 local kinds={}
 for _,part in parts do
  local index,kind=part:GetAttribute("Module"),part:GetAttribute("ModuleKind")
  if index and kind then kinds[index]=kind end
 end
 local modules={}
 for i in kinds do table.insert(modules,i) end
 table.sort(modules)
 local limits={180,100,5}
 local energyMax=40
 local genRate=1.5
 local totalMass,totalThrust,shipMaxSpeed,propCount=0,0,0,0
 local hasDrill,hasFuel,hasO2,hasPipe=false,false,false,false
 local hasExtFuel=false
 local hasRoaster,hasInfuser,hasShield=false,false,false
 local cockpitPos=nil
 local modPos={}
 for _,part in parts do
  local index,kind=part:GetAttribute("Module"),part:GetAttribute("ModuleKind")
  if index and kind and not modPos[index] and part.Position then
   modPos[index]=part.Position
   if kind==2 or kind==59 or kind==60 then cockpitPos=part.Position end
  end
 end
 for _,i in modules do
  local kind=kinds[i]
  local spec=CB and CB.get and CB.get(kind) or nil
  local m=(CB and type(CB.mass)=="function" and CB.mass(kind)) or (spec and type(spec.mass)=="number" and spec.mass) or 1.8
  totalMass+=m
  if kind==3 or (kind>=47 and kind<=52) or kind==148 or kind==149 or kind==150 or kind==151 or (spec and spec.role=="engine") then
   propCount+=1
   totalThrust+=(spec and type(spec.thrust)=="number") and spec.thrust or 47
   local spd=(CB and type(CB.maxSpeed)=="function" and CB.maxSpeed(kind)) or (spec and spec.maxSpeed)
   if not spd then
    spd=(kind==151 and 960) or (kind==150 and 680) or (kind==149 and 520) or (kind==52 and 600) or (kind==148 and 450)
     or ((kind==50 or kind==51) and 480) or ((kind==48 or kind==49) and 380) or 300
   end
   if spd>shipMaxSpeed then shipMaxSpeed=spd end
  end
  if kind==9 or kind==89 or kind==90 or (kind>=143 and kind<=147) or kind==152 or (spec and spec.role=="drill") then
   hasDrill=true
  end
  if kind==13 or (kind>=156 and kind<=158) or (spec and spec.role=="roaster") then
   hasRoaster=true
  end
  if kind==14 or (kind>=159 and kind<=161) or (spec and spec.role=="infuser") then
   hasInfuser=true
  end
  if kind==17 or (kind>=167 and kind<=169) or (spec and spec.role=="shield") then
   hasShield=true
  end
  if spec and spec.isPipe==true or (kind>=101 and kind<=105) then
   hasPipe=true
  end
  if kind==2 or kind==59 or kind==60 then
   for _,bank in bins do bank[1][1]=i end
  elseif kind==6 or kind==84 or kind==85 or kind==163 or kind==164 or (spec and spec.o2) then
   hasO2=true
   local limit=(spec and spec.o2) or (kind==164 and 1500 or kind==163 and 750 or kind==85 and 450 or kind==84 and 60 or 120)
   limits[1]+=limit
   table.insert(bins[1],{i,limit,limit})
  elseif kind==7 or kind==86 or kind==87 or kind==165 or kind==166 or (spec and spec.fuel) then
   hasFuel=true
   hasExtFuel=true
   local limit=(spec and spec.fuel) or (kind==166 and 1200 or kind==165 and 550 or kind==87 and 340 or kind==86 and 45 or 80)
   limits[2]+=limit
   table.insert(bins[2],{i,limit,limit})
  elseif kind==8 or kind==92 or kind==93 or (kind>=116 and kind<=121) or kind==153 or (spec and spec.role=="cargo") then
   local fallback=(kind==153 and 2000 or kind==92 and 12 or kind==93 and 180 or kind==116 and 20 or kind==117 and 25 or kind==118 and 250 or kind==119 and 500 or kind==120 and 1000 or kind==121 and 35 or 100)
   local limit=(spec and spec.cargo) or fallback
   limits[3]+=limit
   table.insert(bins[3],{i,0,limit})
  end
  local eCap=(spec and spec.energy) or (kind==162 and 2400 or kind==154 and 1200 or kind==10 and 150 or kind==37 and 60 or kind==38 and 420 or kind==39 and 950 or kind==42 and 80 or kind==43 and 220 or kind==44 and 500 or kind==45 and 1800 or kind==58 and 150 or 0)
  if eCap>0 then
   energyMax+=eCap
   table.insert(bins[4],{i,eCap,eCap})
  end
  local gRate=(spec and spec.genRate) or (kind==154 and 800 or kind==11 and 18 or kind==40 and 32 or kind==41 and 28 or kind==42 and 45 or kind==43 and 140 or kind==44 and 280 or kind==45 and 750 or 0)
  if gRate>0 then
   genRate+=gRate
  end
 end
 if propCount==0 then shipMaxSpeed=65 end
 local dOk,fOk,oOk=true,true,true
 if CB and CB.computeConveyorGraph and cockpitPos then
  local blkList={}
  local idxToNew={}
  local newToIdx={}
  for _,i in modules do
   local p=modPos[i]
   if p then
    local ni=#blkList+1
    idxToNew[i]=ni
    newToIdx[ni]=i
    blkList[ni]={math.floor((p.X-cockpitPos.X)/3+0.5),math.floor((p.Y-cockpitPos.Y)/3+0.5),math.floor((p.Z-cockpitPos.Z)/3+0.5),kinds[i]}
   end
  end
  if #blkList>0 then
   local okG,g=pcall(CB.computeConveyorGraph,blkList)
   if okG and type(g)=="table" then
    local enginePipeMin=(CB and CB.ENGINE_PIPE_MIN_BLOCKS) or 8
    for _,i in modules do
     local ni=idxToNew[i]
     local k=kinds[i]
     if ni then
      if (k==9 or k==89 or k==90 or (k>=143 and k<=147) or k==152) and g.drillFed and g.drillFed[ni]==false then dOk=false end
      if (k==7 or k==86 or k==87 or k==165 or k==166) and g.fuelTankFed and g.fuelTankFed[ni]==false then fOk=false end
      if (k==3 or (k>=47 and k<=52) or k==148 or k==149 or k==150 or k==151) and g.engineFuelFed and g.engineFuelFed[ni]==false and (hasExtFuel or #blkList>enginePipeMin) then fOk=false end
      if (k==6 or k==84 or k==85 or k==163 or k==164) and g.o2TankFed and g.o2TankFed[ni]==false then oOk=false end
     end
    end
   end
  end
 end
 local massMult=math.clamp(26.5/(totalMass+14),0.15,1.15)
 local accelRate=47*math.min(24,totalThrust/47)*massMult
 local s15={totalMass,shipMaxSpeed,accelRate,"BAY",dOk,fOk,oOk}
 local remaining=coffee
 for _,row in bins[3] do
  row[2]=math.min(row[3],remaining)
  remaining-=row[2]
 end
 return {limits[1],limits[2],limits[2],coffee-remaining,limits[3],limits[1],"BAY",bins,energyMax,genRate,nil,nil,nil,nil,s15}
end

function D.manifest(gui)
 local function stroke(node,hex,trans)
  local s=Instance.new("UIStroke")
  s.Color=C(hex) s.Thickness=1 s.Transparency=trans
  s.Parent=node
  return s
 end
 local function box(parent,x,y,w,h,color,text)
  local node=Instance.new(text and "TextLabel" or "Frame")
  node.Position=UDim2.fromScale(x,y) node.Size=UDim2.fromScale(w,h)
  node.BorderSizePixel=0 node.BackgroundColor3=C(color)
  if text then
   node.BackgroundTransparency=1 node.Font=Enum.Font.Code node.TextScaled=true
   node.Text=text node.TextColor3=C(color)
   node.TextStrokeColor3=C("060d14") node.TextStrokeTransparency=.78
   Instance.new("UITextSizeConstraint",node).MaxTextSize=19
  end
  node.Parent=parent
  return node
 end
 local panel=box(gui,.195,.21,.61,.58,"060d14")
 panel.Name="Ship manifest" panel.Visible=false
 panel.BackgroundTransparency=.14
 stroke(panel,"7ef2eb",.58)
 box(panel,0,0,1,.004,"7ef2eb")
 box(panel,.02,.031,.32,.053,"e6f0f5","VEHICLE  /  STORES")
 local source=box(panel,.35,.031,.4,.053,"7ef2eb","")
 box(panel,.8,.031,.17,.053,"f5b864","I   CLOSE")
 local footer=box(panel,.04,.951,.92,.038,"6f8d9c","")
 local sysStrip=box(panel,.02,.826,.96,.038,"08131d")
 sysStrip.BackgroundTransparency=.42
 stroke(sysStrip,"7ef2eb",.7)
 local sysLabel=box(sysStrip,.012,.08,.48,.84,"7ef2eb","CABIN: NO AIR   •   AMMO: 0/0   •   GEAR: DOWN")
 local pipeLabel=box(sysStrip,.50,.08,.215,.84,"66e896","PIPES: ALL GOOD!")
 local function cargoBtn(x,bg,accent,label,cargoAction)
  local okB,btn=pcall(Instance.new,"TextButton")
  if not okB or not btn then return nil end
  btn.Position=UDim2.fromScale(x,.13) btn.Size=UDim2.fromScale(.13,.74)
  btn.BorderSizePixel=0 btn.BackgroundColor3=C(bg) btn.BackgroundTransparency=.2
  btn.Font=Enum.Font.Code btn.TextScaled=true btn.Text=label
  btn.TextColor3=C(accent) btn.AutoButtonColor=true
  pcall(function() Instance.new("UITextSizeConstraint",btn).MaxTextSize=12 end)
  pcall(stroke,btn,accent,.55)
  btn.Parent=sysStrip
  if btn.Activated and btn.Activated.Connect then
   btn.Activated:Connect(function()
    local rs=game and game.ReplicatedStorage
    local sig=rs and rs.FindFirstChild and rs:FindFirstChild("AsterSignal")
    if sig and sig.FireServer then
     sig:FireServer("Dock","TransferCargo",0,cargoAction)
    end
   end)
  end
  return btn
 end
 cargoBtn(.722,"0e2220","66e896","DEPOSIT ALL","DepositAll")
 cargoBtn(.858,"241a0d","f5b864","WITHDRAW ALL","WithdrawAll")
 local statsStrip=box(panel,.02,.869,.96,.034,"07111a")
 statsStrip.BackgroundTransparency=.38
 stroke(statsStrip,"ffb971",.74)
 local statsLabel=box(statsStrip,.015,.08,.595,.84,"e6f0f5","WEIGHT 0.0t  •  MAX 65  •  BOOST 0")
 local atmoLabel=box(statsStrip,.625,.08,.36,.84,"84f5ed","AIR: SHIP SAFE")
 local pwrStrip=box(panel,.02,.908,.96,.038,"0a1622")
 pwrStrip.BackgroundTransparency=.42
 stroke(pwrStrip,"68ede7",.68)
 local pwrLabel=box(pwrStrip,.015,.1,.38,.8,"68ede7","PWR 40/40 kWh  (+1.5/s)")
 local chPills={}
 local chMeta={{"[1] MINE","68ede7"},{"[2] COFFEE","ffb971"},{"[3] LIGHTS","66e896"},{"[4] SHIELD","c6a4ff"}}
 for k,info in chMeta do
  local pill=box(pwrStrip,.41+(k-1)*.145,.16,.138,.68,"101c26")
  pill.BackgroundTransparency=.35
  local pStroke=stroke(pill,info[2],.72)
  local txt=box(pill,.03,.05,.94,.9,"6f8d9c",info[1])
  chPills[k]={pill,txt,pStroke,info[2]}
 end
 local cols={}
 local colors={"7ef2eb","f5b864","f0b394"}
 local units={"s","u","kg"}
 local page,pages=1,1
 for i,title in {"OXYGEN","FUEL","COFFEE"} do
  local x=.02+(i-1)*.323
  local col={rows={}}
  cols[i]=col
  local header=box(panel,x,.112,.313,.13,"0a1622")
  header.BackgroundTransparency=.42
  stroke(header,colors[i],.66)
  box(panel,x+.01,.12,.293,.051,colors[i],title)
  col.total=box(panel,x+.01,.18,.293,.05,"e6f0f5","")
  for j=1,7 do
   local y=.253+(j-1)*.082
   local card=box(panel,x,y,.313,.074,"08131d")
   card.BackgroundTransparency=.48
   stroke(card,"6f8d9c",.72)
   local name=box(card,.04,.14,.29,.58,"6f8d9c","")
   local qty=box(card,.36,.14,.60,.58,"e6f0f5","")
   local track=box(card,.04,.83,.92,.055,"192c3b")
   track.BackgroundTransparency=.35
   col.rows[j]={card,name,qty,box(track,0,0,1,1,colors[i])}
  end
 end
 local function isBreathableSrc(src)
  return src=="BAY" or src=="DOME" or src=="AETHERIA" or src=="JAVA-7 O2" or src=="AETHER-9 O2" or src=="NOVA-9 O2" or src=="OBSIDIAN RIFT" or src=="BREATHABLE"
 end
 local function update(summary,bins,step)
  if not panel.Visible or not summary or not bins then return end
  pages=math.max(1,math.ceil(math.max(#bins[1],#bins[2],#bins[3])/7))
  page=(page-1+(step or 0))%pages+1
  local src=tostring(summary[7] or "VACUUM")
  local fill=isBreathableSrc(src)
  if fill then
   source.Text=src.."  /  "..(summary[1]<summary[6] and "REFILLING O2" or "O2 FULL")
   source.TextColor3=C("7ef2eb")
  elseif src=="CABIN" then
   source.Text="CABIN AIR  /  HOLDING O2"
   source.TextColor3=C("84f5ed")
  else
   source.Text=src.."  /  ON RESERVE"
   source.TextColor3=C("f5b864")
  end
  footer.Text=pages>1 and string.format("<   %d / %d   >    ARROW KEYS TO PAGE",page,pages) or "CAB   Cockpit     /     #   Module number"
  local energy,energyMax,genRate,chMask
  if summary[11]~=nil then
   energy=summary[9] or 0
   energyMax=summary[10] or 40
   genRate=summary[11] or 1.5
   chMask=summary[12] or 0
  else
   energyMax=summary[9] or 40
   energy=energyMax
   genRate=summary[10] or 1.5
   chMask=0
  end
  pwrLabel.Text=string.format("PWR %d/%d kWh  (+%.1f/s)",math.floor(energy),math.floor(energyMax),genRate)
  local s14=summary[14]
  if type(s14)=="table" then
   local sealed=s14[1]==true
   local grav=s14[2]==true
   local gear=s14[3]==true
   local ammoTotal=math.floor(s14[4] or 0)
   local hasExt=s14[9]~=nil or s14[10]~=nil or s14[11]~=nil or s14[12]~=nil or s14[13]~=nil
   if hasExt then
    local ammoLoaded=math.floor(s14[9] or ammoTotal)
    local ammoReserve=math.floor(s14[11] or 0)
    local cabPct=(type(s14[12])=="number") and math.clamp(math.floor(s14[12]+.5),0,100) or (sealed and 100 or 0)
    local hasCoPilot=s14[13]==true
    local showCabin=sealed or cabPct>0
    local parts={}
    if showCabin then
     table.insert(parts,"CABIN: "..(sealed and string.format("SAFE %d%%",cabPct) or string.format("LEAK %d%%",cabPct)))
    end
    if ammoLoaded>0 or ammoReserve>0 then
     table.insert(parts,string.format("AMMO: %d/%d",ammoLoaded,ammoReserve))
    end
    table.insert(parts,"GEAR: "..(gear and "DOWN" or "UP"))
    if hasCoPilot then table.insert(parts,"2 PILOTS") end
    sysLabel.Text=table.concat(parts,"   •   ")
   else
    local parts={}
    if sealed then table.insert(parts,"CABIN: SAFE") end
    table.insert(parts,"GRAV: "..(grav and "ON" or "OFF"))
    table.insert(parts,"GEAR: "..(gear and "DOWN" or "UP"))
    if ammoTotal>0 then table.insert(parts,string.format("AMMO: %d",ammoTotal)) end
    sysLabel.Text=table.concat(parts,"   •   ")
   end
   sysLabel.TextColor3=C(sealed and "66e896" or "f5b864")
   local pipeOk=s14[7]~=false
   local pipeWarn=(type(s14[8])=="string" and s14[8]~="") and string.upper(s14[8]) or ""
   if pipeOk then
    pipeLabel.Text="PIPES: ALL GOOD!"
    pipeLabel.TextColor3=C("66e896")
   else
    local brief="CHECK PIPES!"
    if string.find(pipeWarn,"DRILL") then brief="DRILL → CARGO"
    elseif string.find(pipeWarn,"FUEL") then brief="FUEL → ENGINE"
    elseif string.find(pipeWarn,"O2") or string.find(pipeWarn,"OXYGEN") then brief="O2 → COCKPIT"
    end
    pipeLabel.Text="PIPE: "..brief
    pipeLabel.TextColor3=C("f5b864")
   end
  else
   sysLabel.Text="CABIN: NO AIR   •   GRAV: OFF   •   GEAR: DOWN   •   AMMO: 0"
   sysLabel.TextColor3=C("6f8d9c")
   pipeLabel.Text="PIPES: ALL GOOD!"
   pipeLabel.TextColor3=C("6f8d9c")
  end
  local s15=summary[15]
  if type(s15)=="table" then
   local mass=tonumber(s15[1]) or 0
   local maxS=math.round(tonumber(s15[2]) or 65)
   local acc=math.round(tonumber(s15[3]) or 0)
   local o2Code=tostring(s15[4] or "SHIP_O2")
   local dOk=s15[5]~=false
   local fOk=s15[6]~=false
   local oOk=s15[7]~=false
   local allOk=dOk and fOk and oOk
   statsLabel.Text=string.format("WEIGHT %.1ft  •  MAX %d  •  BOOST %d",mass,maxS,acc)
   statsLabel.TextColor3=C(allOk and "e6f0f5" or "ffb971")
   if o2Code=="BAY" then
    atmoLabel.Text="AIR: ASTER BAY"
    atmoLabel.TextColor3=C("66e896")
   elseif o2Code=="DOME" then
    atmoLabel.Text="AIR: DOME FRESH"
    atmoLabel.TextColor3=C("66e896")
   elseif o2Code=="AETHERIA" then
    atmoLabel.Text="AIR: AETHERIA"
    atmoLabel.TextColor3=C("66e896")
   elseif o2Code=="JAVA-7" or o2Code=="AETHER-9" or o2Code=="BREATHABLE" then
    atmoLabel.Text=o2Code=="BREATHABLE" and "AIR: FRESH!" or ("AIR: "..o2Code.." FRESH!")
    atmoLabel.TextColor3=C("66e896")
   elseif o2Code=="OBSIDIAN RIFT" or o2Code=="BLACK MARKET" then
    atmoLabel.Text="AIR: BLACK MARKET OK"
    atmoLabel.TextColor3=C("ff3b6b")
   elseif o2Code=="NO_O2" or o2Code=="NOVA-9" or o2Code=="CRYO-4" or o2Code=="PYRO-X" or o2Code=="TOXIC_NO_O2" then
    atmoLabel.Text=(o2Code=="NO_O2" or o2Code=="TOXIC_NO_O2") and "AIR: NO AIR!" or ("AIR: "..o2Code.." NO AIR!")
    atmoLabel.TextColor3=C("ffb971")
   elseif o2Code=="VACUUM" then
    atmoLabel.Text="AIR: SPACE NO AIR"
    atmoLabel.TextColor3=C("ff6758")
   else
    atmoLabel.Text="AIR: SHIP SAFE"
    atmoLabel.TextColor3=C("84f5ed")
   end
  else
   statsLabel.Text="WEIGHT --  •  MAX --  •  BOOST --"
   statsLabel.TextColor3=C("6f8d9c")
   atmoLabel.Text="AIR: SHIP SAFE"
   atmoLabel.TextColor3=C("84f5ed")
  end
  for k,cp in chPills do
   local on=math.floor(chMask/(2^(k-1)))%2==1
   cp[1].BackgroundColor3=C(on and cp[4] or "101c26")
   cp[1].BackgroundTransparency=on and .68 or .35
   cp[2].TextColor3=C(on and cp[4] or "6f8d9c")
   cp[3].Transparency=on and .15 or .72
  end
  for i,col in cols do
   local total,limit=0,0
   for _,entry in bins[i] do
    if entry[2]>=0 then total+=entry[2] limit+=entry[3] end
   end
   col.total.Text=string.format("%d / %d %s",math.ceil(total),limit,units[i])
   for j,row in col.rows do
    local n=(page-1)*7+j
    local entry=bins[i][n]
    row[1].Visible=entry~=nil
    if entry then
     local q,max=entry[2],entry[3]
     row[2].Text=n==1 and "CAB" or string.format("#%02d",entry[1])
     row[3].Text=q<0 and "LOST" or string.format("%d / %d %s",math.ceil(q),max,units[i])
     row[3].TextColor3=C(q<0 and "ff6b52" or "e6f0f5")
     row[4].Size=UDim2.fromScale(math.max(q,0)/math.max(1,max),1)
    end
   end
  end
 end
 return panel,update
end

function D.new(canopy)
 local DEST_PLANETS={
  {center=V(0,2200,-10000),rad=560,soi=1500,atmo=720,name="NOVA-9",hasO2=false},
  {center=V(-6500,2400,-6800),rad=500,soi=1400,atmo=680,name="JAVA-7",hasO2=true},
  {center=V(16500,17800,-24500),rad=1050,soi=2600,atmo=1320,name="CRYO-4",hasO2=false},
  {center=V(-21500,-14500,-26500),rad=1280,soi=3100,atmo=1600,name="PYRO-X",hasO2=false},
  {center=V(21500,11800,28000),rad=1450,soi=3500,atmo=1820,name="AETHER-9",hasO2=true},
 }
 local A_CENTER,A_NAME=V(2200,2650,-3200),"AETHERIA"
 local BM_CENTER,BM_NAME,BM_RAD=V(-18500,28500,-135000),"OBSIDIAN RIFT",260
 local BAY_CENTER=V(0,1600,0)
 do
  local ok,cat=pcall(function()return require(game.ReplicatedStorage.Origins)end)
  if ok and type(cat)=="table" then
   if type(cat.planets)=="table" and #cat.planets>0 then
    local list={}
    for _,p in cat.planets do
     if type(p)=="table" and type(p.center)=="table" then
      table.insert(list,{
       center=V(p.center[1],p.center[2],p.center[3]),
       rad=p.radius or 500,
       soi=p.soi or 1400,
       atmo=p.atmo or 680,
       name=p.name or "PLANET",
       hasO2=p.hasOxygen==true,
      })
     end
    end
    if #list>0 then DEST_PLANETS=list end
   elseif type(cat.planet)=="table" and type(cat.planet.center)=="table" then
    local p=cat.planet
    DEST_PLANETS[1]={center=V(p.center[1],p.center[2],p.center[3]),rad=p.radius,soi=p.soi,atmo=p.atmo,name=p.name,hasO2=p.hasOxygen==true}
   end
   if type(cat.station)=="table" and type(cat.station.center)=="table" then
    local s=cat.station
    A_CENTER=V(s.center[1],s.center[2],s.center[3])
    A_NAME=s.name or A_NAME
   end
   if type(cat.blackMarket)=="table" and type(cat.blackMarket.center)=="table" then
    local bm=cat.blackMarket
    BM_CENTER=V(bm.center[1],bm.center[2],bm.center[3])
    BM_NAME=bm.name or BM_NAME
    BM_RAD=bm.padRadius or BM_RAD
   end
  end
 end
 local function isBreathableHudSrc(src)
  return src=="BAY" or src=="DOME" or src==A_NAME or src=="JAVA-7 O2" or src=="AETHER-9 O2" or src=="NOVA-9 O2" or src==BM_NAME or src=="BREATHABLE"
 end
 local function fmtEta(dist,speed)
  if dist<400 then return nil end
  local spd=math.max(tonumber(speed) or 0,1)
  if spd<15 then return nil end
  local sec=math.ceil(dist/spd)
  if sec>=3600 then return string.format("%dh%02dm",math.floor(sec/3600),math.floor((sec%3600)/60)) end
  if sec>=60 then return string.format("%dm %02ds",math.floor(sec/60),sec%60) end
  return string.format("%ds",sec)
 end
 local CYAN,AMBER,WHITE,SLATE,CORAL,GLASS="7ef2eb","f5b864","e6f0f5","6f8d9c","ff6b52","060d14"
 local cCyan,cAmber,cWhite,cSlate,cCoral=C(CYAN),C(AMBER),C(WHITE),C(SLATE),C(CORAL)
 local cGlass=C(GLASS)

 local model=Instance.new("Model")
 local kit=require(script.Parent:WaitForChild("Awakening")).suit(model)
 local screen=Instance.new("Part")
 screen.Name="Projected instruments" screen.Size=V(2.56,1.39,.012)
 screen.Anchored=true screen.CanCollide=false screen.CanTouch=false screen.CanQuery=false
 screen.Transparency=1 screen.CFrame=F(0,0,-1.62) screen.Parent=canopy
 local g=Instance.new("SurfaceGui",screen)
 g.Face=Enum.NormalId.Back g.CanvasSize=Vector2.new(1200,650) g.LightInfluence=0 g.AlwaysOnTop=true

 local function line(x,y,w,h,col,trans)
  local f=Instance.new("Frame",g)
  f.Position=UDim2.fromOffset(x,y) f.Size=UDim2.fromOffset(w,h)
  f.BorderSizePixel=0 f.BackgroundColor3=col f.BackgroundTransparency=trans or 0
  return f
 end
 local function label(x,y,w,h,col,txt,size,font,align,trans)
  local t=Instance.new("TextLabel",g)
  t.Position=UDim2.fromOffset(x,y) t.Size=UDim2.fromOffset(w,h)
  t.BackgroundTransparency=1 t.BorderSizePixel=0
  t.Font=font or Enum.Font.GothamMedium t.TextSize=size or 12
  t.TextColor3=col t.TextTransparency=trans or 0
  t.TextStrokeColor3=cGlass t.TextStrokeTransparency=.78
  t.TextXAlignment=align or Enum.TextXAlignment.Center
  t.TextYAlignment=Enum.TextYAlignment.Center
  t.Text=txt or ""
  return t
 end
 local function fmtDist(d)
  if d>=1000 then return string.format("%.1fk SU",d/1000) end
  return string.format("%d SU",math.round(d))
 end
 local function fmtBar(y,name,fillCol)
  local l=label(910,y,52,14,cSlate,name,10,Enum.Font.GothamMedium,Enum.TextXAlignment.Left,.08)
  local v=label(962,y,88,14,cWhite,"--",11,Enum.Font.Code,Enum.TextXAlignment.Right,.04)
  local track=line(910,y+17,140,3,cGlass,.62)
  local fill=Instance.new("Frame",track)
  fill.BorderSizePixel=0 fill.BackgroundColor3=fillCol fill.BackgroundTransparency=.08
  fill.Size=UDim2.fromOffset(140,3)
  return {label=l,val=v,track=track,fill=fill}
 end

 -- 1) Top Hairline Status Strip
 local statusText=label(340,26,520,22,cCyan,"BAY 01  •  STANDBY",13,Enum.Font.GothamMedium,Enum.TextXAlignment.Center,.06)
 local statusRule=line(440,52,320,1,cCyan,.54)
 pcall(function()
  local grad=Instance.new("UIGradient",statusRule)
  grad.Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,1),
   NumberSequenceKeypoint.new(.22,.15),
   NumberSequenceKeypoint.new(.78,.15),
   NumberSequenceKeypoint.new(1,1)
  })
 end)

 -- 2) Ultra-Minimal Center Canopy Reticle & Flanking Pitch Ladder Ticks
 local retL=line(586,324,12,1,cCyan,.32)
 local retR=line(602,324,12,1,cCyan,.32)
 local retPip=line(599,324,2,1,cWhite,.45)
 local drillTag=label(520,336,160,14,cAmber,"",10,Enum.Font.GothamMedium,Enum.TextXAlignment.Center,.1)
 drillTag.Visible=false

 -- 2 delicate flanking pitch-ladder hairline ticks on either side (36px wide, 1px thick, Transparency 0.62)
 for _,s in {-1,1} do
  local lx=s==-1 and 442 or 722
  local endX=s==-1 and 478 or 722
  line(lx,278,36,1,cCyan,.62)
  line(endX,278,1,5,cCyan,.62)
  line(lx,372,36,1,cCyan,.62)
  line(endX,368,1,5,cCyan,.62)
 end

 -- Single floating holographic Nav Diamond + single compact tag underneath
 local navIcon=label(586,311,28,28,cCyan,"◇",20,Enum.Font.GothamBold,Enum.TextXAlignment.Center,.06)
 local navTag=label(510,337,180,16,cWhite,"",11,Enum.Font.GothamMedium,Enum.TextXAlignment.Center,.12)
 navIcon.Visible=false navTag.Visible=false

 -- 3) Clean Left Wing: Velocity Bar, Tabular Speed, State, Gate
 local velTrack=line(148,262,3,118,cGlass,.62)
 for _,frac in {0,.25,.5,.75,1} do
  line(141,262+math.round(118*(1-frac)),5,1,cSlate,frac%0.5==0 and .42 or .68)
 end
 local velFill=Instance.new("Frame",g)
 velFill.BorderSizePixel=0 velFill.BackgroundColor3=cCyan velFill.BackgroundTransparency=.06
 velFill.AnchorPoint=Vector2.new(0,1)
 velFill.Position=UDim2.fromOffset(148,380) velFill.Size=UDim2.fromOffset(3,0)
 local velPip=line(146,379,7,2,cWhite,.1)
 velPip.Visible=false

 local speedNum=label(162,268,128,44,cWhite,"000",38,Enum.Font.GothamBold,Enum.TextXAlignment.Left,.02)
 label(164,312,80,14,cSlate,"SU/S",11,Enum.Font.GothamMedium,Enum.TextXAlignment.Left,.18)
 local stateTag=label(164,335,140,16,cCyan,"READY",12,Enum.Font.GothamMedium,Enum.TextXAlignment.Left,.06)

 local gateLbl=label(164,358,48,12,cSlate,"GATE",10,Enum.Font.GothamMedium,Enum.TextXAlignment.Left,.18)
 local gatePct=label(216,358,52,12,cCyan,"0%",10,Enum.Font.Code,Enum.TextXAlignment.Right,.1)
 local gateTrack=line(164,373,104,2,cGlass,.62)
 local gateFill=Instance.new("Frame",gateTrack)
 gateFill.BorderSizePixel=0 gateFill.BackgroundColor3=cCyan gateFill.BackgroundTransparency=.08
 gateFill.Size=UDim2.fromOffset(0,2)

 -- 4) Clean Right Wing: ALT Badge, O2 / FUEL / CARGO / PWR, CAB / ENG / GYR, AMMO / Loadout
 local altLbl=label(910,210,48,14,cSlate,"ALT",10,Enum.Font.GothamMedium,Enum.TextXAlignment.Left,.15)
 local altVal=label(962,210,88,14,cCyan,"",11,Enum.Font.Code,Enum.TextXAlignment.Right,.05)
 altLbl.Visible=false altVal.Visible=false

 local o2Bar=fmtBar(236,"O2",cCyan)
 local fuelBar=fmtBar(268,"FUEL",cAmber)
 local cargoBar=fmtBar(300,"CARGO",cCyan)
 local pwrBar=fmtBar(332,"PWR",C("68ede7"))

 local hpRows={}
 for i,name in {"CAB","ENG","GYR"} do
  local x=910+(i-1)*51
  label(x,367,38,12,cSlate,name,10,Enum.Font.GothamMedium,Enum.TextXAlignment.Center,.18)
  local track=line(x,382,38,3,cGlass,.62)
  local fill=Instance.new("Frame",track)
  fill.BorderSizePixel=0 fill.BackgroundColor3=cCyan fill.BackgroundTransparency=.08
  fill.Size=UDim2.fromOffset(38,3)
  hpRows[i]=fill
 end

 local ammoLbl=label(870,396,180,14,cAmber,"",10,Enum.Font.Code,Enum.TextXAlignment.Right,.08)
 ammoLbl.Visible=false
 local loadout=label(870,412,180,16,cSlate,"",10,Enum.Font.GothamMedium,Enum.TextXAlignment.Right,.1)
 loadout.RichText=true

 -- 5) Bottom Ghost Keybind Line
 local keybinds=label(100,588,1000,22,cWhite,"",13,Enum.Font.GothamMedium,Enum.TextXAlignment.Center,.28)

 local pitch,roll,lever,smoothSpeed=0,0,0,0
 local uis
 do
  local ok,svc=pcall(function()return game:GetService("UserInputService")end)
  if ok then uis=svc end
 end

 local function draw(cam,data,delta,gas,dt,visible,ready,starting)
  if not visible then model.Parent=nil return end
  if not model.Parent then kit.style() model.Parent=workspace end

  local bay=pl:GetAttribute("Bay") or 0
  local state=data[6] or "READY"
  local vel=data[2] or V()
  local rawSpeed=vel.Magnitude
  local near=ready or (data[16] or math.huge)<=750
  local pos=data[1].Position
  local nP,pDist=DEST_PLANETS[1],math.huge
  for _,p in DEST_PLANETS do
   local d=(pos-p.center).Magnitude
   if d-p.rad<pDist-nP.rad or pDist==math.huge then nP=p pDist=d end
  end
  local aDist=(pos-A_CENTER).Magnitude
  local bmDist=(pos-BM_CENTER).Magnitude
  local navPick=pl and pl.GetAttribute and pl:GetAttribute("NavTarget") or nil
  local lockedCenter,lockedName,lockedDist,lockedBM=nil,nil,nil,false
  if type(navPick)=="string" and navPick~="" then
   if navPick==BM_NAME and pl and pl.GetAttribute and pl:GetAttribute("BlackMarketMap")==true then
    lockedCenter,lockedName,lockedDist,lockedBM=BM_CENTER,BM_NAME,bmDist,true
   elseif navPick==A_NAME then
    lockedCenter,lockedName,lockedDist=A_CENTER,A_NAME,aDist
   elseif navPick=="ASTER BAY" or navPick=="ASTER STATION" then
    lockedCenter,lockedName,lockedDist=BAY_CENTER,"ASTER BAY",(pos-BAY_CENTER).Magnitude
   else
    for _,p in DEST_PLANETS do
     if p.name==navPick then
      lockedCenter,lockedName,lockedDist=p.center,p.name,(pos-p.center).Magnitude
      break
     end
    end
   end
  end
  local useBM=(not near) and (lockedBM or ((not lockedCenter) and bmDist<=2500))
  local useStation=(not near) and (not useBM) and ((lockedCenter and lockedName==A_NAME) or ((not lockedCenter) and aDist<=1500 and aDist<(pDist-nP.rad)))
  local destCenter=lockedCenter or (useBM and BM_CENTER) or (useStation and A_CENTER) or nP.center
  local destName=lockedName or (useBM and BM_NAME) or (useStation and A_NAME) or nP.name
  local destDist=lockedDist or (useBM and bmDist) or (useStation and aDist) or pDist
  local inSOI=(not near) and (not useStation) and (not useBM) and pDist<=nP.soi
  local inAtmo=(not near) and (not useStation) and (not useBM) and pDist<=nP.atmo
  local P_NAME=nP.name
  local P_RAD=nP.rad
  local brakes=data[8] or 0
  local braking=data[9]==true
  local navNotice=data[11]
  local gateOpen=data[12]==true
  local gateU=math.clamp(data[15] or 0,0,1)
  local canLand=data[17]==true
  local tanks=data[18]
  local drillHit=data[19]
  local drills=tonumber(data[20]) or 0

  -- Smooth velocity bar animation
  local k=1-math.exp(-15*dt)
  smoothSpeed+=(rawSpeed-smoothSpeed)*k
  local speedFrac=math.clamp(smoothSpeed/210,0,1)
  local barH=math.round(118*speedFrac)
  velFill.Size=UDim2.fromOffset(3,barH)
  local vCol=state=="STRANDED" and cCoral or (braking or rawSpeed>175) and cAmber or cCyan
  velFill.BackgroundColor3=vCol
  velPip.Visible=barH>2
  velPip.Position=UDim2.fromOffset(146,380-barH)
  speedNum.Text=string.format("%03d",math.round(rawSpeed))

  -- Flight mode tag
  local modeLabel,modeCol
  if ready then
   modeLabel=starting and "IGNITION" or "READY"
   modeCol=starting and cAmber or cSlate
  elseif state=="STRANDED" then
   modeLabel="STRANDED" modeCol=cCoral
  elseif state=="TOUCHDOWN" or state=="AUTO-LANDING" then
   modeLabel="AUTO-LAND" modeCol=cAmber
  elseif state=="PLANET LANDED" then
   modeLabel="LANDED" modeCol=cCyan
  elseif braking then
   modeLabel="BRAKE" modeCol=cAmber
  elseif gas then
   modeLabel="THRUST" modeCol=cAmber
  elseif rawSpeed>.5 then
   modeLabel="DRIFT" modeCol=cCyan
  else
   modeLabel="HOLD" modeCol=cSlate
  end
  stateTag.Text=modeLabel
  stateTag.TextColor3=modeCol

  -- Gate hairline bar (only when near bay)
  gateLbl.Visible=near gatePct.Visible=near gateTrack.Visible=near
  if near then
   gateFill.Size=UDim2.fromOffset(math.round(104*gateU),2)
   gateFill.BackgroundColor3=(gateU>0 and gateU<1) and cAmber or cCyan
   gatePct.Text=string.format("%d%%",math.round(gateU*100))
   gatePct.TextColor3=gateU>=.999 and cCyan or (gateU>0 and cAmber or cSlate)
  end

  -- Top status strip
  local topText,topCol=nil,cCyan
  if ready then
   topText=string.format("BAY %02d  •  %s",bay,starting and "STARTING" or "STANDBY")
   topCol=starting and cAmber or cWhite
  elseif state=="TOUCHDOWN" or state=="AUTO-LANDING" then
   topText="AUTO-LAND ENGAGED" topCol=cAmber
  elseif state=="PLANET LANDED" then
   topText=(useStation and A_NAME or P_NAME).."  •  LANDED" topCol=cCyan
  elseif state=="STRANDED" then
   topText="HULL CRITICAL  •  STRANDED" topCol=cCoral
  elseif tanks and (tanks[1] or 0)<20 then
   topText="LOW OXYGEN" topCol=cCoral
  elseif tanks and (tanks[2] or 0)<=0 then
   topText="NO FUEL  •  HOLD BACKSPACE" topCol=cAmber
  elseif navNotice and navNotice~="" then
   local urgent=navNotice=="NO RETRO" or navNotice=="RANGE 300 SU" or navNotice=="GATE BLOCKED" or navNotice=="OPEN GATE" or navNotice=="ACCESS DENIED" or navNotice=="LINK LOST" or navNotice=="LOW OXYGEN" or navNotice=="GYRO REQUIRED"
   topCol=navNotice=="LOW OXYGEN" and cCoral or (urgent and cAmber or cCyan)
   if near then
    topText=string.format("BAY %02d  •  %s",bay,navNotice)
   elseif inAtmo then
    topText=urgent and navNotice or (P_NAME.."  •  ATMOSPHERE")
   else
    topText=navNotice
   end
  elseif near then
   topText=string.format("BAY %02d  •  %s",bay,canLand and "LANDING CLEAR" or (gateOpen and "GATE OPEN" or "APPROACH"))
  elseif useStation then
   topText=A_NAME.."  •  APPROACH"
  elseif inAtmo then
   topText=P_NAME.."  •  ATMOSPHERE"
  elseif inSOI then
   topText=P_NAME.."  •  APPROACH"
  else
   topText="DEEP SPACE  •  INERTIAL" topCol=cSlate
  end
  statusText.Text=topText
  statusText.TextColor3=topCol
  statusRule.BackgroundColor3=topCol

  -- Floating Nav Diamond (Bay Entry <= 750 SU, nearest planet / AETHERIA > 750 SU)
  local target=near and not ready and data[10]
  local showNav=state~="TOUCHDOWN" and ((target~=nil and target~=false) or not near)
  navIcon.Visible=showNav navTag.Visible=showNav
  if showNav then
   local goal=target or destCenter
   local d=goal-pos
   local p=data[1]:VectorToObjectSpace(d)
   local z=math.max(.5,-p.Z)
   local nx=600+math.clamp(590*p.X/z,-300,300)
   local ny=325-math.clamp(590*p.Y/z,-185,155)
   local behind=p.Z>0
   navIcon.Position=UDim2.fromOffset(nx-14,ny-14)
   navIcon.Text=behind and (p.X>=0 and "▸" or "◂") or "◇"
   local bmCol=C("ff3b6b")
   local nCol=behind and cAmber or (target and (gateOpen and cCyan or cAmber) or (useBM and bmCol) or ((inAtmo or useStation) and cCyan or cAmber))
   navIcon.TextColor3=nCol
   navTag.Position=UDim2.fromOffset(nx-115,ny+14)
   navTag.Size=UDim2.fromOffset(230,16)
   local etaStr=fmtEta(d.Magnitude,rawSpeed)
   local etaSuffix=etaStr and (" • ETA "..etaStr) or ""
   if target then
    navTag.Text=string.format("%s  •  %s",behind and "TURN BACK" or string.format("BAY %02d",bay),fmtDist(d.Magnitude))
   elseif lockedCenter then
    navTag.Text=string.format("%s • %s%s",destName,fmtDist(destDist),etaSuffix)
   elseif useBM then
    navTag.Text=string.format("%s • %s%s",BM_NAME,fmtDist(bmDist),etaSuffix)
   elseif useStation then
    navTag.Text=string.format("%s  •  %s",A_NAME,fmtDist(aDist))
   elseif inSOI then
    navTag.Text=string.format("%s  •  ALT %d SU",P_NAME,math.max(0,math.round(pDist-P_RAD)))
   else
    navTag.Text=string.format("%s • %s%s",destName,fmtDist(destDist),etaSuffix)
   end
   navTag.TextColor3=behind and cAmber or (useBM and bmCol or cWhite)
  end

  -- Drill hit micro-feedback (optional data[19])
  local hasDrillHit=drillHit~=nil and drillHit~=false and drillHit~=0 and drillHit~=""
  local retCol=hasDrillHit and cAmber or cCyan
  retL.BackgroundColor3=retCol retR.BackgroundColor3=retCol retPip.BackgroundColor3=hasDrillHit and cAmber or cWhite
  drillTag.Visible=hasDrillHit
  if hasDrillHit then
   drillTag.Text=type(drillHit)=="string" and string.upper(drillHit) or "DRILL CONTACT"
  end

  -- ALT badge inside planet SOI
  altLbl.Visible=inSOI altVal.Visible=inSOI
  if inSOI then
   altVal.Text=string.format("%d SU",math.max(0,math.round(pDist-P_RAD)))
   altVal.TextColor3=inAtmo and cCyan or cAmber
  end

  -- Right wing resource bars (O2, FUEL, CARGO, PWR)
  if tanks then
   local air,fuel,fuelMax,cargo,cargoMax,airMax,src=tanks[1] or 0,tanks[2] or 0,math.max(1,tanks[3] or 100),tanks[4] or 0,math.max(1,tanks[5] or 5),math.max(1,tanks[6] or 180),tostring(tanks[7] or "VACUUM")
   local o2Frac=math.clamp(air/airMax,0,1)
   local o2Col=air<20 and cCoral or (air<45 and cAmber or cCyan)
   o2Bar.fill.Size=UDim2.fromOffset(math.round(140*o2Frac),3)
   o2Bar.fill.BackgroundColor3=o2Col
   o2Bar.val.Text=string.format("%ds%s",math.ceil(air),isBreathableHudSrc(src) and "+" or "")
   o2Bar.val.TextColor3=o2Col

   local fFrac=math.clamp(fuel/fuelMax,0,1)
   local fCol=fFrac<.18 and cCoral or cAmber
   fuelBar.fill.Size=UDim2.fromOffset(math.round(140*fFrac),3)
   fuelBar.fill.BackgroundColor3=fCol
   fuelBar.val.Text=string.format("%d/%d",math.ceil(fuel),fuelMax)
   fuelBar.val.TextColor3=fFrac<.18 and cCoral or cWhite

   local cFrac=math.clamp(cargo/cargoMax,0,1)
   cargoBar.fill.Size=UDim2.fromOffset(math.round(140*cFrac),3)
   cargoBar.fill.BackgroundColor3=cFrac>=1 and cAmber or cCyan
   cargoBar.val.Text=string.format("%d/%d kg",math.ceil(cargo),cargoMax)

   local pwrCur,pwrMax
   if tanks[11]~=nil then
    pwrCur=tanks[9] or 0
    pwrMax=math.max(1,tanks[10] or 40)
   else
    pwrMax=math.max(1,tanks[9] or 40)
    pwrCur=pwrMax
   end
   local pFrac=math.clamp(pwrCur/pwrMax,0,1)
   local pCol=pFrac<.2 and cCoral or (pFrac<.4 and cAmber or C("68ede7"))
   pwrBar.fill.Size=UDim2.fromOffset(math.round(140*pFrac),3)
   pwrBar.fill.BackgroundColor3=pCol
   pwrBar.val.Text=string.format("%d/%d",math.floor(pwrCur),math.floor(pwrMax))
   pwrBar.val.TextColor3=pFrac<.2 and cCoral or cWhite

   local s14=tanks[14]
   local hasWpn=type(s14)=="table" and (((s14[5] or 0)+(s14[6] or 0))>0)
   ammoLbl.Visible=hasWpn
   if hasWpn then
    local aLoaded=math.floor(s14[9] or s14[4] or 0)
    local aRes=math.floor(s14[11] or 0)
    ammoLbl.Text=string.format("AMMO %d / %d",aLoaded,aRes)
    ammoLbl.TextColor3=aLoaded<=0 and cCoral or cAmber
   end
  else
   o2Bar.val.Text="--" fuelBar.val.Text="--" cargoBar.val.Text="--" pwrBar.val.Text="--"
   ammoLbl.Visible=false
  end

  -- Compact inline health bars: CAB / ENG / GYR
  for i,fill in hpRows do
   local hp=math.clamp(data[i+2] or 100,0,100)
   fill.Size=UDim2.fromOffset(math.round(.38*hp),3)
   fill.BackgroundColor3=hp<40 and cCoral or (hp<70 and cAmber or cCyan)
  end

  -- Compact single-line loadout badge: RETRO xN  •  DRILL xM
  local rHex=brakes>0 and CYAN or SLATE
  local dHex=drills>0 and CYAN or SLATE
  loadout.Text=string.format('<font color="#%s">RETRO x%d</font>  <font color="#%s">•</font>  <font color="#%s">DRILL x%d</font>',rHex,brakes,SLATE,dHex,drills)

  -- Bottom whisper-clean ghost keybind line
  if ready then
   keybinds.Text="O LAUNCH   •   V VIEW   •   I STORES   •   X EXIT"
  elseif state=="TOUCHDOWN" or state=="AUTO-LANDING" then
   keybinds.Text="AUTO-LANDING SEQUENCE   •   W CANCEL"
  elseif state=="PLANET LANDED" then
   keybinds.Text="O LIFTOFF   •   X EXIT SHIP   •   V VIEW   •   HOLD BACKSPACE BAY"
  elseif near then
   local gatePrompt=gateOpen and "L CLOSE GATE" or "L OPEN BAY GATE"
   local dockPrompt=canLand and "O DOCK   •   " or ""
   keybinds.Text=dockPrompt..gatePrompt.."   •   W/S THRUST/BRAKE • Q/E ROLL   •   X EXIT   •   V VIEW"
  elseif inSOI or useStation or useBM then
   keybinds.Text="G AUTO-LAND   •   N NAV   •   W/S THRUST/BRAKE • Q/E ROLL   •   SPACE/CTRL TRIM   •   X EVA"
  else
   keybinds.Text="N NAV   •   W/S THRUST/BRAKE • Q/E ROLL   •   SPACE/CTRL TRIM   •   LMB DRILL   •   X EVA"
  end

  -- Animated cockpit hands & twin joysticks (with smooth roll response)
  local rollKey=0
  if uis and not ready and not uis:GetFocusedTextBox() then
   local okR,val=pcall(function()
    return (uis:IsKeyDown(Enum.KeyCode.A) and -1 or 0)+(uis:IsKeyDown(Enum.KeyCode.E) and 1 or 0)
   end)
   if okR then rollKey=val end
  end
  pitch+=(math.clamp(delta.Y*.018,-.34,.34)-pitch)*k
  roll+=(math.clamp(delta.X*.017+rollKey*.22,-.34,.34)-roll)*k
  lever+=((braking and -.6 or gas and 1 or 0)-lever)*k
  for _,s in {-1,1} do
   local id=s==1 and "R" or "L"
   local base=cam*F(s*.81,-1.03,-1.38)
   local stick=base*A(s==1 and pitch or .49*lever-.17,0,s==1 and -roll or 0)
   local grip=stick*F(0,.39,0)
   kit.draw(id.."shoulder",cam*F(s*.68,-.58,.29),V(.5,.46,.54),"b6c1bd",true)
   kit.draw(id.."joint",base*F(0,.13,0),V(.29,.26,.29),"b27a4d",true)
   kit.draw(id.."stick",grip,V(.144,.56,.154),"172633")
   kit.draw(id.."button",grip*F(0,.31,0),V(.135,.076,.135),s==1 and AMBER or CYAN)
   local palm=grip*F(s*.127,0,.088)*A(0,s*.49,-s*1.57)
   kit.hand(id,palm,{open=0,curl=.94,thumb=.32})
   local cuff=palm*F(0,0,.37)
   kit.draw(id.."cuff",cuff,V(.44,.45,.17),"b27a4d")
   kit.link(id.."sleeve",(cam*F(s*.75,-.72,.24)).Position,cuff.Position,.42,.46,"b6c1bd",cam.UpVector)
  end
 end
 return draw,function()model.Parent=nil end
end
return D
