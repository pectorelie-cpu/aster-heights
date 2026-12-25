-- Interactive glass terminals. SurfaceGui belongs to PlayerGui for pointer input.
local player=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local context=game:GetService("ContextActionService")
local prompts=game:GetService("ProximityPromptService")
local C,F=Color3.fromHex,CFrame.new
local ivory,ice,gold,ink,glass,hover="f5eddf","84f5ed","ffb971","060d14","0b1822","10202e"
local emerald,violet,amber,crimson,sakura="66e896","c6a4ff","ffb971","ff6758","ff9ed2"
local bronze,copper="d2a97e","d2894e"
local ORBITAL_TERMS={CapitalFoundry=true,ArmoryTerminal=true,OrbitalExchange=true}
local EXCHANGE_TERMS={CoffeeExchangeTerminal=true,ExchangeRoastTerminal=true}
local BM_TERMS={BlackMarketTerminal=true,BlackMarketFence=true}
local KIOSK_TERMS={SelfOrderKiosk=true,VendingTerminal=true,PizzaTablet=true,BurgerTablet=true}
local WATCHED_MAP_CONTAINERS={
 Exchange=true,
 ["Aster Valley"]=true,
 ["Aster Hotel"]=true,
 ["Aster Coffee Exchange"]=true,
 ["Black Market Meteor"]=true,
}
local FRIENDLY_COMM={
 Ore="Space Ore",
 Coffee="Raw Coffee",
 RoastedCoffee="Roasted Coffee",
 GroundCoffee="Ground Espresso",
 InfusedCoffee="Super Coffee",
 RefinedAlloy="Metal Bars",
}
local FRIENDLY_EX={
 Ore={name="Space Ore",origin="ASTEROID",col="8ef0b8"},
 RefinedAlloy={name="Metal Bars",origin="REFINERY",col="78d2ff"},
 Coffee={name="Raw Coffee",origin="CLASSIC",col="d2a97e"},
 RoastedCoffee={name="Roasted Coffee",origin="CLASSIC",col="ffb971"},
 GroundCoffee={name="Ground Espresso",origin="CLASSIC",col="68ede7"},
 InfusedCoffee={name="Super Coffee",origin="CLASSIC",col="c6a4ff"},
 AlbaRaw={name="Alba Raw Beans",origin="NOVA-9",col="d2a97e"},
 AlbaRoasted={name="Alba Roasted",origin="NOVA-9",col="ffb971"},
 AlbaGround={name="Alba Ground",origin="NOVA-9",col="68ede7"},
 AlbaInfused={name="Alba Super Coffee",origin="NOVA-9",col="ff8a5b"},
 JavaRaw={name="Java Raw Beans",origin="JAVA-7",col="a4d4a2"},
 JavaRoasted={name="Java Roasted",origin="JAVA-7",col="66e896"},
 JavaGround={name="Java Ground",origin="JAVA-7",col="66f5d5"},
 JavaInfused={name="Java Super Coffee",origin="JAVA-7",col="c6a4ff"},
 CryoRaw={name="Cryo Raw Beans",origin="CRYO-4",col="8cc8e6"},
 CryoRoasted={name="Cryo Roasted",origin="CRYO-4",col="6ce4ff"},
 CryoGround={name="Cryo Ground",origin="CRYO-4",col="a8f3ff"},
 CryoInfused={name="Cryo Super Coffee",origin="CRYO-4",col="c6f9ff"},
 PyroRaw={name="Pyro Raw Beans",origin="PYRO-X",col="c97a63"},
 PyroRoasted={name="Pyro Roasted",origin="PYRO-X",col="ff7c4d"},
 PyroGround={name="Pyro Ground",origin="PYRO-X",col="ff5c38"},
 PyroInfused={name="Pyro Super Coffee",origin="PYRO-X",col="ffaa55"},
 AetherRaw={name="Aether Raw Beans",origin="AETHER-9",col="7be3b8"},
 AetherRoasted={name="Aether Roasted",origin="AETHER-9",col="48f5a8"},
 AetherGround={name="Aether Ground",origin="AETHER-9",col="98ffcf"},
 AetherInfused={name="Aether Super Coffee",origin="AETHER-9",col="ffe47a"},
}
local GRAM_KEYS={
 AlbaRaw=true,AlbaRoasted=true,AlbaGround=true,AlbaInfused=true,
 JavaRaw=true,JavaRoasted=true,JavaGround=true,JavaInfused=true,
 CryoRaw=true,CryoRoasted=true,CryoGround=true,CryoInfused=true,
 PyroRaw=true,PyroRoasted=true,PyroGround=true,PyroInfused=true,
 AetherRaw=true,AetherRoasted=true,AetherGround=true,AetherInfused=true,
}
local ROAST_CHAINS={
 {keys={"Coffee","RoastedCoffee","GroundCoffee","InfusedCoffee"},gram=false},
 {keys={"AlbaRaw","AlbaRoasted","AlbaGround","AlbaInfused"},gram=true},
 {keys={"JavaRaw","JavaRoasted","JavaGround","JavaInfused"},gram=true},
 {keys={"CryoRaw","CryoRoasted","CryoGround","CryoInfused"},gram=true},
 {keys={"PyroRaw","PyroRoasted","PyroGround","PyroInfused"},gram=true},
 {keys={"AetherRaw","AetherRoasted","AetherGround","AetherInfused"},gram=true},
}
local EXPANDED_PARTS_IDS={101,102,103,104,105,143,144,145,148,149}

local function isTitanBonusActive()
 return player:GetAttribute("TitanLeased")==true or player:GetAttribute("Bay")==17
end
local function getTitanPct(catalog)
 local titanMult=(catalog and catalog.titanYard and catalog.titanYard.marketBonus) or 1.25
 return titanMult,math.floor((titanMult-1)*100+0.5)
end
local function getKioskMode(part)
 local attr=part:GetAttribute("KioskMode")
 if type(attr)=="string" and attr~="" then return attr end
 if part.Name=="VendingTerminal" then return "Vending" end
 if part.Name=="PizzaTablet" then return "Pizza" end
 if part.Name=="BurgerTablet" then return "Burger" end
 return "Blocks"
end
local function itemEffectBadge(item)
 local bits={}
 if item.heal and item.heal>0 then table.insert(bits,"+"..item.heal.." HP") end
 if item.speed and item.speed>0 then
  if item.jump and item.jump>0 then
   table.insert(bits,"+SPD & JMP")
  else
   table.insert(bits,"+SPEED")
  end
 elseif item.jump and item.jump>0 then
  table.insert(bits,"+JUMP")
 end
 return #bits>0 and table.concat(bits," • ") or "BOOST"
end
local function footprintBadge(spec,cb)
 if spec.isDecor then
  return spec.decorSize or ((spec.sx or 1).."×"..(spec.sz or 1)),sakura
 end
 local lbl=(cb and cb.sizeLabel) and cb.sizeLabel(spec) or nil
 if not lbl then
  if spec.decorSize then lbl=spec.decorSize
  elseif spec.scale=="micro" then lbl="MICRO"
  else
   local sx,sy,sz=spec.sx or 1,spec.sy or 1,spec.sz or 1
   lbl=(sx==sy and sy==sz) and (sx.."×"..sz) or (sx.."×"..sy.."×"..sz)
  end
 end
 if spec.isStorage or spec.role=="cargo" then
  local mx=math.max(spec.sx or 1,spec.sy or 1,spec.sz or 1)
  if spec.scale=="micro" then return lbl,"7ec8e3" end
  return lbl,mx>=3 and violet or (mx>=2 and amber or bronze)
 end
 if spec.decorSize then return lbl,amber end
 if spec.scale=="micro" then return lbl,"7ec8e3" end
 local mx=math.max(spec.sx or 1,spec.sy or 1,spec.sz or 1)
 return lbl,mx>=3 and violet or (mx>=2 and amber or ice)
end
local function fmtGrams(g)
 g=math.max(0,math.floor(tonumber(g) or 0))
 if g>=1000 then return string.format("%.2f kg",g/1000) end
 return g.." g"
end
local function fmtSC(n)
 local v=math.max(0,math.floor((tonumber(n) or 0)+0.5))
 local s=tostring(v)
 local out=s
 while true do
  local nxt,k=string.gsub(out,"^(-?%d+)(%d%d%d)","%1,%2")
  out=nxt
  if k==0 then break end
 end
 return out
end
local function fmtCoinsBtn(n)
 local txt=fmtSC(n).." SC"
 local sz=#txt>13 and 10 or (#txt>10 and 11 or 12)
 return txt,sz
end
local TIER_ROMAN={"I","II","III","IV","V"}
local TIER_COLORS={ice,emerald,amber,violet,"ff3b6b"}
local function getSpecTier(spec)
 if not spec then return 1 end
 if type(spec.tier)=="number" then
  return math.clamp(math.floor(spec.tier+0.5),1,5)
 end
 if spec.blackMarketOnly==true then return 5 end
 local req=tonumber(spec.requiresTool) or 0
 local price=tonumber(spec.price) or 0
 if req>=4 or price>=24000 then return 4 end
 if req==3 or price>=10000 then return 3 end
 if req==2 or price>=3000 then return 2 end
 return 1
end
local function isStandardBlock(spec)
 return spec~=nil and spec.deprecated~=true and spec.blackMarketOnly~=true
end
local function isBMBlock(spec)
 return spec~=nil and spec.deprecated~=true and spec.blackMarketOnly==true
end
local function fmtMass(cbRef,spec)
 if not spec then return "—" end
 local m=nil
 if cbRef and type(cbRef.mass)=="function" then
  local ok,res=pcall(cbRef.mass,spec.id)
  if ok and type(res)=="number" then m=res end
 end
 if not m then
  if type(spec.mass)=="number" then m=spec.mass
  else m=((spec.sx or 1)*(spec.sy or 1)*(spec.sz or 1))*1.8 end
 end
 return string.format("%.1f kg",m)
end
local function statsTextForBlock(cbRef,spec)
 if not spec then return "" end
 if cbRef and type(cbRef.statsLines)=="function" then
  local ok,lines=pcall(cbRef.statsLines,spec.id)
  if ok and type(lines)=="table" and #lines>0 then
   local clean={}
   for _,ln in ipairs(lines) do
    if type(ln)=="string" and ln~="" then table.insert(clean,ln) end
   end
   if #clean>0 then return table.concat(clean,"  •  ") end
  end
 end
 local bits={}
 if spec.hp then table.insert(bits,"HP "..tostring(spec.hp)) end
 if spec.damage then table.insert(bits,"DMG "..tostring(spec.damage)) end
 if spec.cooldown and spec.damage then table.insert(bits,string.format("CD %.2fs",spec.cooldown)) end
 if spec.range then table.insert(bits,"RNG "..tostring(spec.range)) end
 if spec.thrust then table.insert(bits,"THRUST "..tostring(spec.thrust)) end
 if spec.maxSpeed then table.insert(bits,"MAX "..tostring(spec.maxSpeed).." SU/s") end
 if spec.genRate then table.insert(bits,"GEN "..tostring(spec.genRate).."/s") end
 if spec.energy then table.insert(bits,"CAP "..tostring(spec.energy)) end
 if spec.brake then table.insert(bits,"BRAKE "..tostring(spec.brake)) end
 if spec.torque then table.insert(bits,"GYRO "..tostring(spec.torque)) end
 if spec.shield then table.insert(bits,"SHIELD +"..math.floor(spec.shield*100).."%") end
 if spec.ammo then table.insert(bits,"AMMO +"..tostring(spec.ammo)) end
 if spec.cargo then table.insert(bits,"CARGO +"..tostring(spec.cargo).." kg") end
 if spec.o2 then table.insert(bits,"O2 +"..tostring(spec.o2)) end
 if spec.fuel then table.insert(bits,"FUEL +"..tostring(spec.fuel)) end
 if spec.drillYield then table.insert(bits,"YIELD ×"..tostring(spec.drillYield)) end
 if spec.beanBonus then table.insert(bits,"BEANS +"..math.floor((spec.beanBonus-1)*100+0.5).."%") end
 if spec.boreRadius then table.insert(bits,"BORE "..tostring(spec.boreRadius)) end
 if spec.batch then table.insert(bits,"BATCH ×"..tostring(spec.batch)) end
 if spec.airtight then table.insert(bits,"AIRTIGHT") end
 if spec.conveyor then table.insert(bits,"PIPE-READY") end
 if spec.requiresTool then table.insert(bits,"NEEDS T"..tostring(spec.requiresTool).." TOOL") end
 if #bits==0 then
  local d=(cbRef and cbRef.friendlyDesc and cbRef.friendlyDesc(spec.id)) or spec.desc
  return d or "Ship building block"
 end
 return table.concat(bits,"  •  ")
end
local function blockStatLine(spec)
 local bits={"#"..spec.id,"HP "..(spec.hp or 100)}
 if spec.damage then
  table.insert(bits,"DMG "..spec.damage)
  if spec.range then table.insert(bits,"RNG "..spec.range) end
 elseif spec.thrust then table.insert(bits,"THRUST "..spec.thrust)
 elseif spec.genRate then table.insert(bits,"GEN "..spec.genRate.."/s")
 elseif spec.energy then table.insert(bits,"CAP "..spec.energy)
 elseif spec.brake then table.insert(bits,"BRAKE "..spec.brake)
 elseif spec.torque then table.insert(bits,"GYRO "..spec.torque)
 elseif spec.shield then table.insert(bits,"SHIELD +"..math.floor(spec.shield*100).."%")
 elseif spec.ammo then table.insert(bits,"AMMO +"..spec.ammo)
 elseif spec.cargo then table.insert(bits,"CARGO +"..spec.cargo.." kg")
 elseif spec.o2 then table.insert(bits,"O2 +"..spec.o2)
 elseif spec.fuel then table.insert(bits,"FUEL +"..spec.fuel)
 elseif spec.drillYield then table.insert(bits,"YIELD x"..spec.drillYield)
 elseif spec.batch then table.insert(bits,"BATCH x"..spec.batch)
 elseif spec.role=="gravity" then table.insert(bits,"GRAVITY")
 elseif spec.role=="airVent" then table.insert(bits,"AIR VENT")
 elseif spec.role=="door" or spec.role=="hangarDoor" then table.insert(bits,"AIRLOCK")
 elseif spec.role=="rampDoor" then table.insert(bits,"RAMP")
 elseif spec.role=="landingGear" then table.insert(bits,"GEAR")
 elseif spec.role=="refinery" then table.insert(bits,"ALLOY LAB")
 elseif spec.role=="radar" then table.insert(bits,"RADAR")
 elseif spec.role=="warp" then table.insert(bits,"JUMP DRIVE")
 elseif spec.role=="pipe" then table.insert(bits,"PIPE")
 elseif spec.isDecor or spec.role=="decor" then table.insert(bits,"DECOR")
 elseif spec.airtight then table.insert(bits,"AIRTIGHT")
 end
 return table.concat(bits,"  •  ")
end
local function hideForeignGuis(part)
 if not part then return end
 for _,ch in part:GetChildren() do
  if ch:IsA("SurfaceGui") and ch.Name~="Aster terminal" and not ch:GetAttribute("AsterTabletGui") then
   ch.Enabled=false
  end
 end
end
local function addScrollPadding(sc,pad)
 local p=Instance.new("UIPadding",sc)
 local v=UDim.new(0,pad or 4)
 p.PaddingTop=v p.PaddingBottom=v p.PaddingLeft=v p.PaddingRight=v
 return p
end
local function accent(parent,x,y,w,h,col,alpha)
 local bar=Instance.new("Frame")
 bar.Position=UDim2.fromOffset(x,y) bar.Size=UDim2.fromOffset(w,h)
 bar.BorderSizePixel=0 bar.BackgroundColor3=C(col) bar.BackgroundTransparency=alpha or .18
 bar.Parent=parent
 return bar
end
local function stroke(item,col,alpha)
 local st=item:FindFirstChildOfClass("UIStroke")
 if not st then
  st=Instance.new("UIStroke",item)
  st.Thickness=1
  st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 end
 st.Color=C(col) st.Transparency=alpha or .72
 return st
end
local function tile(parent,x,y,w,h,txt,size,col,bg,click,alpha,font,radius)
 local item=Instance.new(click and "TextButton" or "TextLabel")
 item.Size=UDim2.fromOffset(w,h) item.Position=UDim2.fromOffset(x,y)
 item.Font=font or (click and Enum.Font.GothamBold or Enum.Font.GothamMedium)
 item.TextSize=size item.TextColor3=C(col)
 item.Text=txt item.BorderSizePixel=0
 local baseAlpha=bg and (alpha or .34) or 1
 item.BackgroundTransparency=baseAlpha
 if bg then
  item.BackgroundColor3=C(bg)
  local r=radius~=nil and radius or (w<580 and h>20 and 2 or 0)
  if r>0 then Instance.new("UICorner",item).CornerRadius=UDim.new(0,r) end
 end
 if click then
  item.AutoButtonColor=false
  item.Activated:Connect(click)
  local baseBg=bg and C(bg)
  local st=stroke(item,ice,.72)
  item.MouseEnter:Connect(function()
   if item:GetAttribute("DynamicStyle") then return end
   if bg then item.BackgroundColor3=C(hover) item.BackgroundTransparency=.18 end
   st.Transparency=.42
  end)
  item.MouseLeave:Connect(function()
   if item:GetAttribute("DynamicStyle") then return end
   if bg then item.BackgroundColor3=baseBg item.BackgroundTransparency=baseAlpha end
   st.Transparency=.72
  end)
 end
 item.Parent=parent
 return item
end
local function headerTitleFor(part,lift)
 if part.Name=="MiningTerminal" then return "MINING SHOP" end
 if part.Name=="PartsTerminal" then return "PARTS SHOP" end
 if part.Name=="BankTerminal" then return "BANK" end
 if part.Name=="BlackMarketTerminal" then return "BLACK MARKET" end
 if part.Name=="BlackMarketFence" then return "SMUGGLER FENCE +65%" end
 if EXCHANGE_TERMS[part.Name] then return "COFFEE SHOP" end
 if KIOSK_TERMS[part.Name] then
  local m=getKioskMode(part)
  return m=="Vending" and "CYBER VENDING"
   or m=="Pizza" and "ROAST & SLICE"
   or m=="Burger" and "BREW & BURGER"
   or m=="Decor" and "DECOR KIOSK"
   or "ORDER & CART"
 end
 local rawComm=part:GetAttribute("Commerce")
 if type(rawComm)=="string" and rawComm~="" then return rawComm end
 local rawDock=part:GetAttribute("Dock")
 if type(rawDock)=="string" and rawDock~="" then return rawDock end
 if part.Name=="CapitalFoundry" then return "CAPITAL FOUNDRY" end
 if part.Name=="ArmoryTerminal" then return "ARMORY LAB" end
 if part.Name=="OrbitalExchange" then return "ORBITAL EXCHANGE" end
 return lift and "EAST LIFT" or "HOTEL SUITE"
end
local function surface(part,lift,active,onClose)
 hideForeignGuis(part)
 local isOrb=ORBITAL_TERMS[part.Name]==true
 local faceW=lift and part.Size.Z or part.Size.X
 local faceH=part.Size.Y
 local faceAspect=faceW/math.max(0.01,faceH)
 local canvasW,canvasH=600,800
 if faceAspect>0.75 then
  canvasW=math.max(600,math.floor(800*faceAspect+0.5))
  canvasH=800
 elseif faceAspect<0.75 then
  canvasW=600
  canvasH=math.max(800,math.floor(600/math.max(0.1,faceAspect)+0.5))
 end
 local g=Instance.new("SurfaceGui")
 g.ResetOnSpawn=false
 g.Name="Aster terminal"
 g:SetAttribute("AsterTabletGui",true)
 g.Adornee=part
 g.Face=lift and Enum.NormalId.Left or (isOrb and Enum.NormalId.Front or Enum.NormalId.Back)
 g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 g.CanvasSize=Vector2.new(canvasW,canvasH)
 g.LightInfluence=0
 g.Active=active
 g.MaxDistance=active and 65 or 180
 g.ZOffset=.025
 g.Parent=player.PlayerGui
 if canvasW>600 or canvasH>800 then
  local back=tile(g,0,0,canvasW,canvasH,"",12,ice,ink,nil,.14,nil,0)
  stroke(back,ice,.62)
  accent(back,0,0,canvasW,2,ice,.24)
 end
 local ox=math.floor((canvasW-598)*0.5)
 local oy=math.floor((canvasH-798)*0.5)
 local screen=tile(g,ox,oy,598,798,"",12,ice,ink,nil,.24,nil,4)
 stroke(screen,ice,.72)
 accent(screen,2,0,594,2,ice,.24)
 local headerTitle=headerTitleFor(part,lift)
 if active and onClose then
  local hLbl=tile(screen,24,26,430,44,"ASTER   •   "..headerTitle,#headerTitle>18 and 16 or 21,gold,nil,nil,nil,Enum.Font.GothamBold)
  hLbl.TextXAlignment=Enum.TextXAlignment.Left
  hLbl.TextTruncate=Enum.TextTruncate.AtEnd
  local xBtn=tile(screen,462,27,112,40,"✕ CLOSE",14,gold,"261614",onClose,.18,Enum.Font.GothamBold,6)
  xBtn:SetAttribute("DynamicStyle",true)
  local xSt=stroke(xBtn,crimson,.32)
  xSt.Thickness=1.4
 else
  tile(screen,32,28,536,42,"A S T E R     /     "..headerTitle,#headerTitle>20 and 16 or 21,gold,nil,nil,nil,Enum.Font.GothamMedium)
 end
 accent(screen,24,84,550,1,ice,.70)
 return g,screen
end
local function mkThumb(parent,px,py,sz,accHex)
 local box=Instance.new("Frame",parent)
 box.Position=UDim2.fromOffset(px,py) box.Size=UDim2.fromOffset(sz,sz)
 box.BackgroundColor3=C("0d1924") box.BackgroundTransparency=.08 box.BorderSizePixel=0
 Instance.new("UICorner",box).CornerRadius=UDim.new(0,8)
 stroke(box,accHex or ice,.42)
 local vp=Instance.new("ViewportFrame",box)
 vp.Size=UDim2.fromScale(1,1) vp.BackgroundTransparency=1 vp.BorderSizePixel=0
 return vp
end
local function mkQtyToggle(parent,px,py,onChange)
 local qty=1
 local btns={}
 local vals={1,5,10}
 local function style()
  for i,v in ipairs(vals) do
   local on=(v==qty)
   local b=btns[i]
   b.TextColor3=C(on and gold or ivory)
   b.BackgroundColor3=C(on and "2b1e0a" or glass)
   b.BackgroundTransparency=on and .10 or .42
   stroke(b,on and gold or ice,on and .16 or .72)
  end
 end
 for i,v in ipairs(vals) do
  local b=tile(parent,px+(i-1)*52,py,48,26,"×"..v,12,ivory,glass,function()
   if qty==v then return end
   qty=v
   style()
   if onChange then onChange(qty) end
  end,.42,Enum.Font.GothamBold,6)
  b:SetAttribute("DynamicStyle",true)
  btns[i]=b
 end
 style()
 return function() return qty end
end
local function makeInspector(parent,px,py,pw,ph,accHex,bgHex,getCBFn)
 local card=Instance.new("Frame",parent)
 card.Position=UDim2.fromOffset(px,py) card.Size=UDim2.fromOffset(pw,ph)
 card.BackgroundColor3=C(bgHex or "091620") card.BackgroundTransparency=.08 card.BorderSizePixel=0
 Instance.new("UICorner",card).CornerRadius=UDim.new(0,10)
 local cSt=stroke(card,accHex or ice,.32)
 cSt.Thickness=1.3
 local cBar=accent(card,0,10,4,ph-20,accHex or ice,.10)
 local thumbSz=math.min(92,ph-30)
 local vp=mkThumb(card,12,12,thumbSz,accHex or ice)
 local vpBox=vp.Parent
 local vpStroke=stroke(vpBox,accHex or ice,.36)
 local tx=12+thumbSz+12
 local tw=pw-tx-12
 local badge=tile(card,tx,10,118,20,"TIER I",10,accHex or ice,ink,nil,.12,Enum.Font.GothamBold,4)
 local badgeSt=stroke(badge,accHex or ice,.32)
 local metaLbl=tile(card,tx+124,10,tw-124,20,"",10,"9bb6c6",nil,nil,nil,Enum.Font.GothamBold)
 metaLbl.TextXAlignment=Enum.TextXAlignment.Right
 metaLbl.TextTruncate=Enum.TextTruncate.AtEnd
 local titleLbl=tile(card,tx,32,tw,24,"Select an item to inspect",16,ivory,nil,nil,nil,Enum.Font.GothamBold)
 titleLbl.TextXAlignment=Enum.TextXAlignment.Left
 titleLbl.TextTruncate=Enum.TextTruncate.AtEnd
 local statsH=math.max(34,ph-114)
 local statsLbl=tile(card,tx,56,tw,statsH,"",11,"b8d0dc",nil,nil,nil,Enum.Font.GothamMedium)
 statsLbl.TextXAlignment=Enum.TextXAlignment.Left
 statsLbl.TextYAlignment=Enum.TextYAlignment.Top
 statsLbl.TextWrapped=true
 statsLbl.TextTruncate=Enum.TextTruncate.AtEnd
 local ownedLbl=tile(card,12,ph-52,thumbSz+4,18,"",10,ice,nil,nil,nil,Enum.Font.GothamBold)
 ownedLbl.TextXAlignment=Enum.TextXAlignment.Center
 ownedLbl.TextTruncate=Enum.TextTruncate.AtEnd
 local priceLbl=tile(card,12,ph-32,thumbSz+4,20,"",12,gold,nil,nil,nil,Enum.Font.GothamBold)
 priceLbl.TextXAlignment=Enum.TextXAlignment.Center
 priceLbl.TextTruncate=Enum.TextTruncate.AtEnd
 local btnY=ph-48
 local btnH=38
 local buyAction=nil
 local secAction=nil
 local buyBtn=tile(card,tx,btnY,tw,btnH,"",13,gold,"261d0f",function()
  if buyAction then buyAction() end
 end,.12,Enum.Font.GothamBold,7)
 buyBtn:SetAttribute("DynamicStyle",true)
 local buySt=stroke(buyBtn,gold,.20)
 buySt.Thickness=1.4
 local secBtn=tile(card,tx,btnY,116,btnH,"",11,emerald,"0f3020",function()
  if secAction then secAction() end
 end,.12,Enum.Font.GothamBold,7)
 secBtn:SetAttribute("DynamicStyle",true)
 secBtn.Visible=false
 local secSt=stroke(secBtn,emerald,.22)
 local lastPreviewKey=nil
 local function setData(d)
  if not d then return end
  local bCol=d.badgeCol or accHex or ice
  cSt.Color=C(bCol)
  cBar.BackgroundColor3=C(bCol)
  vpStroke.Color=C(bCol)
  badge.Text=d.badge or "ITEM"
  badge.TextColor3=C(bCol)
  badge.Size=UDim2.fromOffset(d.badgeW or 118,20)
  badgeSt.Color=C(bCol)
  metaLbl.Position=UDim2.fromOffset(tx+(d.badgeW or 118)+6,10)
  metaLbl.Size=UDim2.fromOffset(tw-(d.badgeW or 118)-6,20)
  metaLbl.Text=d.meta or ""
  titleLbl.Text=d.title or ""
  statsLbl.Text=d.stats or ""
  ownedLbl.Text=d.owned or ""
  ownedLbl.TextColor3=C(d.ownedCol or ice)
  priceLbl.Text=d.price or ""
  priceLbl.TextColor3=C(d.priceCol or gold)
  buyAction=d.onBuy
  buyBtn.Text=d.btnText or "—"
  buyBtn.TextSize=d.btnSize or (#(d.btnText or "")>26 and 11 or 13)
  buyBtn.TextColor3=C(d.btnCol or gold)
  buyBtn.BackgroundColor3=C(d.btnBg or "261d0f")
  buyBtn.BackgroundTransparency=d.onBuy and .10 or .34
  buySt.Color=C(d.btnStroke or d.btnCol or gold)
  buySt.Transparency=d.onBuy and .16 or .56
  if d.secText and d.onSec then
   secAction=d.onSec
   local sw=d.secW or 126
   secBtn.Visible=true
   secBtn.Position=UDim2.fromOffset(tx,btnY)
   secBtn.Size=UDim2.fromOffset(sw,btnH)
   secBtn.Text=d.secText
   secBtn.TextColor3=C(d.secCol or emerald)
   secBtn.BackgroundColor3=C(d.secBg or "0f3020")
   secSt.Color=C(d.secStroke or d.secCol or emerald)
   buyBtn.Position=UDim2.fromOffset(tx+sw+8,btnY)
   buyBtn.Size=UDim2.fromOffset(tw-sw-8,btnH)
  else
   secAction=nil
   secBtn.Visible=false
   buyBtn.Position=UDim2.fromOffset(tx,btnY)
   buyBtn.Size=UDim2.fromOffset(tw,btnH)
  end
  local pKey=d.previewKey or ""
  if pKey~=lastPreviewKey then
   lastPreviewKey=pKey
   vp:SetAttribute("Rendered",false)
   task.spawn(function()
    local cbNow=getCBFn and getCBFn()
    if not cbNow or not vp or not vp.Parent or lastPreviewKey~=pKey then return end
    if d.blockId and cbNow.renderPreview then
     pcall(cbNow.renderPreview,vp,d.blockId)
    elseif d.itemType and cbNow.renderItemPreview then
     pcall(cbNow.renderItemPreview,vp,d.itemType,d.itemKey)
    end
   end)
  end
 end
 return {frame=card,setData=setData,vp=vp,titleY=32,tx=tx,tw=tw}
end
local function parseSuiteFloor(suiteVal,roof)
 local num=tonumber(suiteVal)
 if not num and type(suiteVal)=="string" then
  num=tonumber(suiteVal:match("%d+"))
 end
 if not num or num<100 then return nil end
 return math.clamp(math.floor(num/100),1,roof)
end

return function(signal,life,freeze,canResume)
 local tablet={}
 local shipyard
 local CB
 task.spawn(function()
  local ok,mod=pcall(function()return require(game.ReplicatedStorage:WaitForChild("CapitalBlocks",10))end)
  if ok and type(mod)=="table" and type(mod.blocks)=="table" then CB=mod end
 end)
 local function getCB()
  if CB then return CB end
  local ok,inst=pcall(function() return game.ReplicatedStorage:WaitForChild("CapitalBlocks",4) end)
  if ok and inst then
   local reqOk,mod=pcall(require,inst)
   if reqOk and type(mod)=="table" and type(mod.blocks)=="table" then CB=mod end
  end
  return CB
 end
 task.spawn(function()
  local ok,err=pcall(function()
   local module=game.ReplicatedStorage:WaitForChild("AsterShipyard",15)
   assert(module,"AsterShipyard did not replicate")
   local api=require(module)
   api.init(signal,freeze,canResume)
   shipyard=api
  end)
  if not ok then warn("Shipyard unavailable",err) end
 end)
 local session
 local roof=(workspace:GetAttribute("SuiteLevels") or 5)+1
 local idle={}
 local watchedContainers=setmetatable({},{__mode="k"})

 local function mount(part,lift)
  if idle[part] then
   hideForeignGuis(part)
   return
  end
  local g,s=surface(part,lift,false)
  idle[part]=g
  part.Destroying:Connect(function()
   if idle[part] then idle[part]:Destroy() idle[part]=nil end
  end)
  local landing=part:GetAttribute("Landing")
  if landing then
   local shaft=part.Parent
   local digits=tile(s,15,158,570,222,"",172,ice,nil,nil,nil,Enum.Font.GothamBold)
   local locLabel=tile(s,20,111,560,64,"CAR LOCATION",24,ivory,nil,nil,nil,Enum.Font.GothamMedium)
   locLabel.TextTransparency=.16
   local bars={}
   for i=1,roof do
    bars[i]=tile(s,38+(i-1)*524/roof,412,524/roof-6,5,"",10,ice,"274152",nil,.60,nil,0)
   end
   local function update()
    local level=shaft:GetAttribute("Floor") or 1
    digits.Text=string.format("%02d",level)
    for i,b in bars do
     local active=i==level
     b.BackgroundColor3=C(active and ice or "274152")
     b.BackgroundTransparency=active and .08 or .60
    end
   end
   update()
   local link=shaft:GetAttributeChangedSignal("Floor"):Connect(update)
   g.Destroying:Connect(function() link:Disconnect() end)
   local callCard=tile(s,44,508,512,138,"F / CALL LIFT",48,gold,glass,nil,.32,Enum.Font.GothamBold,2)
   stroke(callCard,gold,.72)
   accent(callCard,0,2,2,134,gold,.14)
   local landLabel=tile(s,44,681,512,77,string.format("LANDING     %02d",landing),28,ivory,nil,nil,nil,Enum.Font.GothamMedium)
   landLabel.TextTransparency=.12
   return
  end
  local function drawDiamondScreen(outerCol,midCol,titleTxt,subTxt,btnTxt,badgeTxt)
   if badgeTxt then
    local badge=tile(s,190,116,220,30,badgeTxt,13,outerCol,ink,nil,.22,Enum.Font.GothamBold,4)
    stroke(badge,outerCol,.45)
   end
   local baseY=badgeTxt and 298 or 286
   for i=0,2 do
    local sz=(badgeTxt and 204 or 216)-i*46
    local diamond=tile(s,300-sz/2,baseY-sz/2,sz,sz,"",1,ice,i==0 and glass or i==1 and ink or glass,nil,i==0 and .52 or i==1 and .74 or .40,nil,0)
    stroke(diamond,i==0 and outerCol or i==1 and midCol or ice,i==0 and .28 or i==1 and .48 or .45)
    diamond.Rotation=45
   end
   tile(s,22,470,556,58,titleTxt,#titleTxt>18 and 31 or 38,ivory,nil,nil,nil,Enum.Font.GothamBold)
   tile(s,22,528,556,38,subTxt,18,outerCol,nil,nil,nil,Enum.Font.GothamMedium)
   local access=tile(s,42,614,516,82,btnTxt,29,gold,glass,nil,.30,Enum.Font.GothamBold,4)
   stroke(access,outerCol,.52)
   accent(access,0,2,3,78,outerCol,.14)
  end
  if ORBITAL_TERMS[part.Name] then
   if part.Name=="ArmoryTerminal" then
    drawDiamondScreen(crimson,violet,"ARMORY LAB","WEAPONS  •  TURRETS  •  SHIELDS","F  /  OPEN ARMORY")
   elseif part.Name=="OrbitalExchange" then
    drawDiamondScreen(emerald,gold,"ORBITAL EXCHANGE","+15% EXTRA SC FOR CARGO","F  /  SELL CARGO")
   else
    drawDiamondScreen(ice,gold,"CAPITAL FOUNDRY","149 BLOCKS  •  DRILLS, DRIVES & DECOR","F  /  OPEN FOUNDRY")
   end
   return
  end
  if part.Name=="BlackMarketTerminal" then
   drawDiamondScreen("ff3b6b","c84bff","OBSIDIAN RIFT","TIER V VOID GEAR  •  PARTS  •  STIMS","F  /  OPEN BLACK MARKET","TIER V VOID")
   return
  end
  if part.Name=="BlackMarketFence" then
   drawDiamondScreen("ff3b6b",gold,"SMUGGLER FENCE","+65% BLACK MARKET SC  •  SELL ONLY","F  /  SELL CONTRABAND","NO QUESTIONS")
   return
  end
  if EXCHANGE_TERMS[part.Name] then
   drawDiamondScreen(gold,emerald,"COFFEE EXCHANGE","SELL (+25% SC)  •  SAFE VAULT","F  /  SELL & VAULT")
   return
  end
  if KIOSK_TERMS[part.Name] then
   local mode=getKioskMode(part)
   if mode=="Vending" then
    drawDiamondScreen(ice,emerald,"CYBER VENDING","1-TAP DRINKS  •  SPEED & HEAL","F  /  TAP TO ORDER","QUICK STAND")
   elseif mode=="Pizza" then
    drawDiamondScreen(amber,crimson,"ROAST & SLICE","1-TAP PIZZA  •  HEAL & SPEED","F  /  TAP TO ORDER","QUICK STAND")
   elseif mode=="Burger" then
    drawDiamondScreen(sakura,amber,"BREW & BURGER","1-TAP BURGERS  •  JUMP & HEAL","F  /  TAP TO ORDER","QUICK STAND")
   elseif mode=="Decor" then
    drawDiamondScreen(sakura,ice,"DECOR & BUILD KIOSK","DECOR  •  PIPES  •  BULK CART","F  /  TAP TO ORDER","ORDER & CART")
   else
    drawDiamondScreen(sakura,ice,"SELF-ORDER KIOSK","DECOR  •  PIPES  •  BULK CART","F  /  TAP TO ORDER","ORDER & CART")
   end
   return
  end
  if part.Name=="MiningTerminal" then
   drawDiamondScreen(gold,emerald,"MINING SHOP","PICKAXES  •  SUITS  •  SELL CARGO","F  /  OPEN SHOP")
   return
  end
  if part.Name=="PartsTerminal" then
   drawDiamondScreen(ice,amber,"PARTS SHOP","TIERS I–IV  •  SHIP PARTS & DRILLS","F  /  OPEN SHOP")
   return
  end
  if part.Name=="BankTerminal" then
   drawDiamondScreen(emerald,gold,"BANK","SAVE & GET YOUR SC","F  /  OPEN BANK")
   return
  end
  local rawComm=part:GetAttribute("Commerce")
  if type(rawComm)=="string" and rawComm~="" then
   drawDiamondScreen(ice,gold,string.upper(rawComm),"SHOP  •  SPACE CREDITS  •  GEAR","F  /  OPEN SHOP")
   return
  end
  if part:GetAttribute("Dock") then
   local rawDock=part:GetAttribute("Dock")
   local dockTxt=(type(rawDock)=="string" and rawDock~="") and rawDock or "DOCK"
   for i=0,2 do
    local sz=240-i*54
    local diamond=tile(s,300-sz/2,322-sz/2,sz,sz,"",1,ice,i==0 and glass or i==1 and ink or glass,nil,i==0 and .55 or i==1 and .72 or .42,nil,0)
    stroke(diamond,i==0 and gold or ice,i==0 and .35 or i==1 and .62 or .48)
    diamond.Rotation=45
   end
   tile(s,25,554,550,90,dockTxt,#dockTxt>16 and 30 or 50,ivory,nil,nil,nil,Enum.Font.GothamBold)
   local access=tile(s,42,678,516,76,"ACCESS    /    F",30,ice,glass,nil,.34,Enum.Font.GothamBold,2)
   stroke(access,ice,.72)
   accent(access,0,2,2,72,ice,.20)
   return
  end
  local kind=tile(s,30,204,540,100,lift and "ELEVATOR" or "SUITE",42,ivory,nil,nil,nil,Enum.Font.GothamMedium)
  kind.TextTransparency=.14
  tile(s,30,302,540,160,lift and "↑   ↓" or (part.Name:match("%d+$") or "—"),110,ice,nil,nil,nil,Enum.Font.GothamBold)
  local promptCard=tile(s,50,611,500,91,lift and "F  /  SELECT FLOOR" or "F  /  ROOM CONTROLS",28,gold,glass,nil,.32,Enum.Font.GothamBold,2)
  stroke(promptCard,gold,.72)
  accent(promptCard,0,2,2,87,gold,.14)
 end

 local function isTerminalPart(p)
  if not p:IsA("BasePart") then return false end
  return p:GetAttribute("Commerce")~=nil or KIOSK_TERMS[p.Name]==true or ORBITAL_TERMS[p.Name]==true or EXCHANGE_TERMS[p.Name]==true or BM_TERMS[p.Name]==true or p.Name=="MiningTerminal" or p.Name=="PartsTerminal" or p.Name=="BankTerminal"
 end
 local function watchContainer(container)
  if not container or watchedContainers[container] then return end
  watchedContainers[container]=true
  local function check(p)
   if isTerminalPart(p) then mount(p,false) end
  end
  container.DescendantAdded:Connect(function(p) task.defer(check,p) end)
  for _,p in container:GetDescendants() do check(p) end
 end
 task.spawn(function()
  local car=(workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("East elevator"):WaitForChild("Glass car")
  mount(car:WaitForChild("AsterLiftPad"),true)
  local function check(p) if p.Name=="Call terminal" then mount(p,true) end end
  car.Parent.ChildAdded:Connect(check)
  for _,p in car.Parent:GetChildren() do check(p) end
 end)
 task.spawn(function()
  local hotel=(workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Aster Hotel")
  local function check(p)
   if p.Name:match("^Suite terminal ") then mount(p,false) end
  end
  hotel.DescendantAdded:Connect(function(p) task.defer(check,p) end)
  for _,p in hotel:GetDescendants() do check(p) end
 end)
 task.spawn(function()
  local bays=(workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Dry docks")
  local function check(p) if p.Name=="DockPanel" then mount(p,false) end end
  bays.DescendantAdded:Connect(check)
  for _,p in bays:GetDescendants() do check(p) end
 end)
 task.spawn(function()
  local map=workspace:WaitForChild("Map",30)
  if not map then return end
  map.ChildAdded:Connect(function(c)
   if WATCHED_MAP_CONTAINERS[c.Name] then watchContainer(c) end
  end)
  for name in WATCHED_MAP_CONTAINERS do
   task.spawn(function()
    local c=map:WaitForChild(name,30)
    if c then watchContainer(c) end
   end)
  end
 end)
 task.spawn(function()
  local shop=workspace:WaitForChild("MiningShop",30)
  if shop then watchContainer(shop) end
 end)
 task.spawn(function()
  local orb=workspace:WaitForChild("OrbitalStation",30)
  if not orb then return end
  local function check(p)
   if p:IsA("BasePart") and (isTerminalPart(p) or p.Name=="DockPanel") then mount(p,false) end
  end
  orb.DescendantAdded:Connect(function(p) task.defer(check,p) end)
  for _,p in orb:GetDescendants() do check(p) end
 end)

 local savedLTM=setmetatable({},{__mode="k"})
 local savedBB=setmetatable({},{__mode="k"})
 local hideConns={}
 local playersHidden=false
 local function hideInst(inst)
  if not inst then return end
  pcall(function()
   if inst:IsA("BasePart") or inst:IsA("Decal") then
    if savedLTM[inst]==nil then
     savedLTM[inst]=inst.LocalTransparencyModifier
    end
    inst.LocalTransparencyModifier=1
   elseif inst:IsA("BillboardGui") and inst.Name=="PlayerNameplate" then
    if savedBB[inst]==nil then
     savedBB[inst]=inst.Enabled
    end
    inst.Enabled=false
   end
  end)
 end
 local function hideCharacter(ch)
  if not ch then return end
  pcall(function()
   for _,d in ipairs(ch:GetDescendants()) do hideInst(d) end
   local c=ch.DescendantAdded:Connect(function(d)
    if playersHidden then hideInst(d) end
   end)
   table.insert(hideConns,c)
  end)
 end
 local function watchHidePlayer(pl)
  if not pl then return end
  pcall(function()
   if pl.Character then hideCharacter(pl.Character) end
   local c=pl.CharacterAdded:Connect(function(ch)
    if playersHidden then hideCharacter(ch) end
   end)
   table.insert(hideConns,c)
  end)
 end
 local function enforceHiddenPlayers()
  if not playersHidden then return end
  pcall(function()
   for inst in pairs(savedLTM) do
    if inst and inst.Parent then inst.LocalTransparencyModifier=1 end
   end
   for bb in pairs(savedBB) do
    if bb and bb.Parent then bb.Enabled=false end
   end
  end)
 end
 local function hideAllPlayersLocal()
  pcall(function() player:SetAttribute("TabletOpen",true) end)
  if playersHidden then
   enforceHiddenPlayers()
   return
  end
  playersHidden=true
  for _,c in ipairs(hideConns) do pcall(function() c:Disconnect() end) end
  hideConns={}
  pcall(function()
   local plSvc=game.Players or game:GetService("Players")
   for _,pl in ipairs(plSvc:GetPlayers()) do
    watchHidePlayer(pl)
   end
   local pa=plSvc.PlayerAdded:Connect(function(pl)
    if playersHidden then watchHidePlayer(pl) end
   end)
   table.insert(hideConns,pa)
  end)
 end
 local function restoreAllPlayersLocal()
  for _,c in ipairs(hideConns) do pcall(function() c:Disconnect() end) end
  hideConns={}
  playersHidden=false
  pcall(function() player:SetAttribute("TabletOpen",nil) end)
  pcall(function()
   for inst,prev in pairs(savedLTM) do
    if inst and inst.Parent then inst.LocalTransparencyModifier=prev end
   end
  end)
  savedLTM=setmetatable({},{__mode="k"})
  pcall(function()
   for bb,prev in pairs(savedBB) do
    if bb and bb.Parent then bb.Enabled=prev end
   end
  end)
  savedBB=setmetatable({},{__mode="k"})
 end

 function tablet.active() return session~=nil end
 function tablet.close(immediate)
  local s=session
  if not s then return end
  if not immediate then
   s.closing=true
   if s.gui then s.gui.Active=false end
   return
  end
  session=nil
  restoreAllPlayersLocal()
  run:UnbindFromRenderStep("AsterTerminal")
  s.gui:Destroy()
  if idle[s.part] then idle[s.part].Enabled=true end
  context:UnbindAction("AsterTerminal")
  local cam=workspace.CurrentCamera
  cam.CFrame=s.start cam.Focus=s.focus cam.FieldOfView=s.fov
  cam.CameraType=s.kind player.CameraMode=s.mode
  input.MouseIconEnabled=s.icon input.MouseBehavior=s.behavior
  prompts.Enabled=canResume() and not player:GetAttribute("Editing")
 end
 local function pick(n)
  if not session or session.closing or not session.lift or not n or n<1 or n>roof then return end
  signal:FireServer("Lift",n)
  tablet.close(false)
 end
 function tablet.key(k)
  if k==Enum.KeyCode.X or k==Enum.KeyCode.F or k==Enum.KeyCode.Backspace or k==Enum.KeyCode.ButtonB then
   tablet.close(false)
   return
  end
  local n=table.find({"One","Two","Three","Four","Five","Six","Seven","Eight","Nine"},k.Name)
  if n then pick(n) end
 end

 -- Shared builders keep tablet.open well below Luau's 200-local register limit.
 local function descForBlock(cbRef,spec)
  if cbRef and cbRef.friendlyDesc and spec then return cbRef.friendlyDesc(spec.id) end
  return (spec and spec.desc) or blockStatLine(spec)
 end
 local function buyBlockQty(remote,id,qty,legacyIdx)
  if id==nil then
   if legacyIdx then remote:FireServer("Buy",legacyIdx) end
   return
  end
  if qty<=1 then
   remote:FireServer("BuyBlock",id,1)
  elseif id>=18 then
   remote:FireServer("BuyBlock",id,qty)
  else
   remote:FireServer("BuyCart",{{type="block",id=id,qty=qty}})
  end
 end
 local function makePreviewQueue(getGen)
  return function(jobs,myGen)
   if #jobs==0 then return end
   task.spawn(function()
    for i,job in ipairs(jobs) do
     if getGen()~=myGen then return end
     local vp=job.vp
     if vp and vp.Parent and vp:GetAttribute("Rendered")~=true then
      local cbNow=getCB()
      if cbNow then
       local ok=false
       if job.blockId and cbNow.renderPreview then
        ok=pcall(cbNow.renderPreview,vp,job.blockId)
       elseif job.itemType and cbNow.renderItemPreview then
        ok=pcall(cbNow.renderItemPreview,vp,job.itemType,job.itemKey)
       end
       if ok then vp:SetAttribute("Rendered",true) end
      end
     end
     if i%6==0 then task.wait() end
    end
   end)
  end
 end
 local function buildMarketRows(ctx,parent,px,py,pw,ph,mult,bonusPct)
  local catalog,remote=ctx.catalog,ctx.remote
  local isBonus=bonusPct>0
  local titanMult,titanPct=getTitanPct(catalog)
  local scroll=Instance.new("ScrollingFrame",parent)
  scroll.Position=UDim2.fromOffset(px,py) scroll.Size=UDim2.fromOffset(pw,ph)
  scroll.ScrollBarThickness=4 scroll.ScrollBarImageColor3=C(isBonus and emerald or ice) scroll.ScrollBarImageTransparency=.35
  scroll.BackgroundTransparency=1 scroll.BorderSizePixel=0
  addScrollPadding(scroll,4)
  local curY=0
  local function sectionHeader(label,col)
   local hdr=tile(scroll,0,curY,530,22,label,11,col,nil,nil,nil,Enum.Font.GothamBold)
   hdr.TextXAlignment=Enum.TextXAlignment.Left
   accent(scroll,0,curY+21,530,1,col,.52)
   curY+=26
  end
  local rows,mJobs={},{}
  sectionHeader("SPACE ORE & COFFEE  •  EASY SELL",isBonus and emerald or ice)
  for _,comm in ipairs(catalog.commodities or {}) do
   local row=tile(scroll,0,curY,530,62,"",12,ivory,glass,nil,isBonus and .22 or .26,Enum.Font.GothamMedium,8)
   stroke(row,comm.color or ice,.55)
   accent(row,0,6,3,50,comm.color,.12)
   local vp=mkThumb(row,10,6,50,comm.color)
   table.insert(mJobs,{vp=vp,itemType="commodity",itemKey=comm.key})
   local nameLbl=tile(row,68,8,242,24,FRIENDLY_COMM[comm.key] or comm.name,16,ivory,nil,nil,nil,Enum.Font.GothamBold)
   nameLbl.TextXAlignment=Enum.TextXAlignment.Left nameLbl.TextTruncate=Enum.TextTruncate.AtEnd
   local subLbl=tile(row,68,34,242,21,"",12,isBonus and emerald or comm.color,nil,nil,nil,Enum.Font.GothamMedium)
   subLbl.TextXAlignment=Enum.TextXAlignment.Left subLbl.TextTruncate=Enum.TextTruncate.AtEnd
   local s1=tile(row,316,12,94,38,"SELL 1",12,ice,ink,function()remote:FireServer("Sell",comm.key,1)end,isBonus and .18 or .22,Enum.Font.GothamBold,6)
   s1:SetAttribute("DynamicStyle",true)
   local sAll=tile(row,418,12,100,38,"SELL ALL",12,emerald,"0f3020",function()remote:FireServer("Sell",comm.key,"All")end,.14,Enum.Font.GothamBold,6)
   sAll:SetAttribute("DynamicStyle",true)
   table.insert(rows,{item=comm,isGrade=false,sub=subLbl,s1=s1,sAll=sAll})
   curY+=68
  end
  local grades=catalog.coffeeGrades
  if type(grades)=="table" and #grades>0 then
   curY+=4
   sectionHeader("PLANET COFFEE BEANS  •  NOVA-9 & JAVA-7",amber)
   for _,grade in ipairs(grades) do
    local row=tile(scroll,0,curY,530,62,"",12,ivory,glass,nil,isBonus and .22 or .26,Enum.Font.GothamMedium,8)
    stroke(row,grade.color or amber,.55)
    accent(row,0,6,3,50,grade.color,.12)
    local vp=mkThumb(row,10,6,50,grade.color)
    table.insert(mJobs,{vp=vp,itemType="commodity",itemKey=grade.key})
    local gShort=string.gsub(grade.name,"Bio%-Crystal Reserve","Super Coffee"):gsub("Volcanic Reserve","Super Coffee"):gsub("Infused","Super")
    local nameLbl=tile(row,68,8,242,24,gShort,16,ivory,nil,nil,nil,Enum.Font.GothamBold)
    nameLbl.TextXAlignment=Enum.TextXAlignment.Left nameLbl.TextTruncate=Enum.TextTruncate.AtEnd
    local subLbl=tile(row,68,34,242,21,"",12,isBonus and emerald or grade.color,nil,nil,nil,Enum.Font.GothamMedium)
    subLbl.TextXAlignment=Enum.TextXAlignment.Left subLbl.TextTruncate=Enum.TextTruncate.AtEnd
    local s1=tile(row,316,12,94,38,"SELL 100g",12,ice,ink,function()remote:FireServer("Sell",grade.key,100)end,isBonus and .18 or .22,Enum.Font.GothamBold,6)
    s1:SetAttribute("DynamicStyle",true)
    local sAll=tile(row,418,12,100,38,"SELL ALL",12,emerald,"0f3020",function()remote:FireServer("Sell",grade.key,"All")end,.14,Enum.Font.GothamBold,6)
    sAll:SetAttribute("DynamicStyle",true)
    table.insert(rows,{item=grade,isGrade=true,sub=subLbl,s1=s1,sAll=sAll})
    curY+=68
   end
  end
  scroll.CanvasSize=UDim2.fromOffset(0,curY+12)
  return function()
   local titanOn=isTitanBonusActive()
   local totalVal=0
   local tag=(isBonus and titanOn) and string.format(" (+%d%% • +%d%%)",bonusPct,titanPct)
    or (titanOn and string.format(" (+%d%% TITAN)",titanPct))
    or (isBonus and string.format(" (+%d%%)",bonusPct))
    or ""
   for _,entry in ipairs(rows) do
    local it=entry.item
    local have=player:GetAttribute(it.key) or 0
    if entry.isGrade then
     local unitPrice=isBonus and math.ceil(it.sellPerKg*mult) or it.sellPerKg
     if titanOn then unitPrice=math.ceil(unitPrice*titanMult) end
     local rowVal=math.ceil((have/1000)*it.sellPerKg*(isBonus and mult or 1))
     if titanOn then rowVal=math.ceil(rowVal*titanMult) end
     totalVal+=rowVal
     local origin=it.origin and (" • "..it.origin) or ""
     entry.sub.Text=string.format("%d SC/kg%s%s • %s",unitPrice,tag,origin,fmtGrams(have))
     entry.sub.TextColor3=C(titanOn and gold or (isBonus and emerald or it.color))
     entry.s1.TextTransparency=have>=100 and 0 or .55
     entry.sAll.TextTransparency=have>0 and 0 or .55
    else
     local unitPrice=isBonus and math.ceil(it.sell*mult) or it.sell
     if titanOn then unitPrice=math.ceil(unitPrice*titanMult) end
     local rowVal=isBonus and math.ceil(have*it.sell*mult) or (have*it.sell)
     if titanOn then rowVal=math.ceil(rowVal*titanMult) end
     totalVal+=rowVal
     entry.sub.Text=string.format("%d SC/%s%s • HAVE: %d %s",unitPrice,it.unit,tag,have,it.unit)
     entry.sub.TextColor3=C(titanOn and gold or (isBonus and emerald or it.color))
     entry.s1.TextTransparency=have>0 and 0 or .55
     entry.sAll.TextTransparency=have>0 and 0 or .55
    end
   end
   return totalVal,titanOn
  end,scroll,mJobs
 end

 local function buildBank(ctx)
  local s,remote=ctx.s,ctx.remote
  for j,action in {"Deposit","Withdraw"} do
   local bx=32+(j-1)*277
   local col=j==1 and emerald or gold
   tile(s,bx,167,259,46,j==1 and "DEPOSIT SC" or "WITHDRAW SC",22,col,nil,nil,nil,Enum.Font.GothamBold)
   accent(s,bx,215,259,2,col,.55)
   for i,amount in {10,100,1000,"All"} do
    local lbl=(amount=="All") and "ALL SC" or (tostring(amount).." Space Credits")
    local btn=tile(s,bx,224+(i-1)*96,259,80,lbl,24,ivory,j==1 and "0d241b" or "261d0f",function()
     remote:FireServer(action,amount)
    end,.18,Enum.Font.GothamBold,10)
    btn:SetAttribute("DynamicStyle",true)
    local st=stroke(btn,col,.34)
    st.Thickness=1.2
    accent(btn,0,8,4,64,col,.12)
   end
  end
 end

 local function buildFoundry(ctx)
  local s,remote,catalog=ctx.s,ctx.remote,ctx.catalog
  local cb=getCB()
  if not cb then
   tile(s,32,260,536,120,"Block catalog unavailable right now.",22,amber,glass,nil,.34,Enum.Font.GothamBold,2)
   return
  end
  -- 8 clear plain-English tabs
  local tabs={
   {id="ALL",label="ALL",color=ice,match=function() return true end},
   {id="HULL",label="HULL",color=ice,match=function(sp) return sp.cat=="Structure" end},
   {id="ENGINES",label="ENGINES",color=amber,match=function(sp) return sp.cat=="Propulsion" end},
   {id="POWER",label="POWER",color=emerald,match=function(sp) return sp.cat=="Power" end},
   {id="MINING",label="MINING & CARGO",color=bronze,match=function(sp) return (sp.cat=="Industry" and sp.isPipe~=true) or sp.isStorage==true or sp.role=="cargo" end},
   {id="WEAPONS",label="WEAPONS",color=crimson,match=function(sp) return sp.cat=="Weapons" end},
   {id="ROOMS",label="ROOMS & DECOR",color=sakura,match=function(sp) return sp.cat=="Command" or sp.cat=="Life" or sp.cat=="Logic" or sp.isDecor==true end},
   {id="PIPES",label="PIPES",color=amber,match=function(sp) return sp.isPipe==true end},
  }
  local byTab={}
  for _,tab in ipairs(tabs) do
   local list={}
   for _,spec in ipairs(cb.blocks) do
    if isStandardBlock(spec) and tab.match(spec) then table.insert(list,spec) end
   end
   byTab[tab.id]=list
  end
  local catBtns,catBars,catPages,catJobs,catRows,catLayouts={},{},{},{},{},{}
  local activeIdx=1
  local buyQty=1
  local onlyAfford=false
  local selectedSpec=byTab.ALL[1]
  local countLbl=tile(s,160,213,248,26,"",12,ice,nil,nil,nil,Enum.Font.GothamBold)
  countLbl.TextTruncate=Enum.TextTruncate.AtEnd
  local refreshFoundry
  local affordBtn=tile(s,32,213,122,26,"I CAN BUY",11,ivory,glass,function()
   onlyAfford=not onlyAfford
   if refreshFoundry then refreshFoundry() end
  end,.40,Enum.Font.GothamBold,6)
  affordBtn:SetAttribute("DynamicStyle",true)
  mkQtyToggle(s,414,213,function(q)
   buyQty=q
   if refreshFoundry then refreshFoundry() end
  end)
  local inspector=makeInspector(s,32,468,536,146,ice,"091620",getCB)

  local function setCat(idx)
   activeIdx=idx
   local myGen=ctx.bumpGen()
   for i=1,#tabs do
    local on=i==idx
    catPages[i].Visible=on
    local cCol=tabs[i].color or ice
    catBtns[i].TextColor3=C(on and gold or ivory)
    catBtns[i].BackgroundColor3=C(on and hover or glass)
    catBtns[i].BackgroundTransparency=on and .14 or .42
    stroke(catBtns[i],on and cCol or ice,on and .18 or .74)
    catBars[i].BackgroundColor3=C(on and cCol or ice)
    catBars[i].BackgroundTransparency=on and .06 or .78
   end
   local curList=byTab[tabs[idx].id] or {}
   if #curList>0 then
    local found=false
    for _,sp in ipairs(curList) do
     if selectedSpec and sp.id==selectedSpec.id then found=true break end
    end
    if not found then selectedSpec=curList[1] end
   end
   ctx.queuePreviews(catJobs[idx] or {},myGen)
   if refreshFoundry then refreshFoundry() end
  end

  for i,tab in ipairs(tabs) do
   local col=(i-1)%4
   local row=math.floor((i-1)/4)
   local bx=32+col*135
   local by=142+row*34
   local list=byTab[tab.id]
   local btn=tile(s,bx,by,131,30,string.format("%s (%d)",tab.label,#list),#tab.label>11 and 9 or 10,ivory,glass,function()setCat(i)end,.42,Enum.Font.GothamBold,6)
   btn:SetAttribute("DynamicStyle",true)
   catBtns[i]=btn
   catBars[i]=accent(btn,8,26,115,2,tab.color or ice,.78)
   local sc=Instance.new("ScrollingFrame",s)
   sc.Position=UDim2.fromOffset(28,246) sc.Size=UDim2.fromOffset(548,216)
   sc.ScrollBarThickness=4 sc.ScrollBarImageColor3=C(tab.color or ice) sc.ScrollBarImageTransparency=.35
   sc.BackgroundTransparency=1 sc.BorderSizePixel=0
   sc.Visible=false
   addScrollPadding(sc,4)
   local layout=Instance.new("UIListLayout",sc)
   layout.SortOrder=Enum.SortOrder.LayoutOrder
   layout.Padding=UDim.new(0,5)
   catPages[i]=sc
   catLayouts[i]=layout
   catJobs[i]={}
   catRows[i]={}
   for j,spec in ipairs(list) do
    local tNum=getSpecTier(spec)
    local tCol=TIER_COLORS[tNum] or ice
    local acc=spec.accent or tab.color or ice
    local btnRow=tile(sc,0,0,530,54,"",12,ivory,glass,function()
     selectedSpec=spec
     if refreshFoundry then refreshFoundry() end
    end,.24,Enum.Font.GothamMedium,8)
    btnRow:SetAttribute("DynamicStyle",true)
    btnRow.LayoutOrder=j
    local rSt=stroke(btnRow,acc,.52)
    local bar=accent(btnRow,0,6,3,42,acc,.16)
    local vp=mkThumb(btnRow,8,5,44,acc)
    table.insert(catJobs[i],{vp=vp,blockId=spec.id})
    local nm=tile(btnRow,60,6,226,22,spec.name,14,ivory,nil,nil,nil,Enum.Font.GothamBold)
    nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
    local stLine=tile(btnRow,60,28,226,18,fmtMass(cb,spec).."  •  "..descForBlock(cb,spec),10,"a8c2d0",nil,nil,nil,Enum.Font.GothamMedium)
    stLine.TextXAlignment=Enum.TextXAlignment.Left stLine.TextTruncate=Enum.TextTruncate.AtEnd
    local tBadge=tile(btnRow,290,7,44,18,"T"..(TIER_ROMAN[tNum] or tNum),10,tCol,ink,nil,.14,Enum.Font.GothamBold,4)
    stroke(tBadge,tCol,.42)
    local fpTxt,fpCol=footprintBadge(spec,cb)
    local fp=tile(btnRow,290,29,44,18,fpTxt,9,fpCol,ink,nil,.14,Enum.Font.GothamBold,4)
    stroke(fp,fpCol,.42)
    local lockBadge
    if spec.requiresTool then
     lockBadge=tile(btnRow,338,7,32,18,"L"..spec.requiresTool,9,amber,ink,nil,.14,Enum.Font.GothamBold,4)
     stroke(lockBadge,amber,.35)
    end
    local qtyLbl=tile(btnRow,338,28,68,20,"x0",12,ice,nil,nil,nil,Enum.Font.GothamBold)
    qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
    local pTxt,pSz=fmtCoinsBtn(spec.price)
    local priceLbl=tile(btnRow,412,11,108,32,pTxt,pSz,gold,"261d0f",nil,.16,Enum.Font.GothamBold,6)
    priceLbl.TextTruncate=Enum.TextTruncate.AtEnd
    stroke(priceLbl,gold,.36)
    table.insert(catRows[i],{row=btnRow,stroke=rSt,spec=spec,bar=bar,name=nm,qty=qtyLbl,price=priceLbl,lock=lockBadge,acc=acc})
   end
  end

  refreshFoundry=function()
   local tier=math.clamp(math.floor(tonumber(player:GetAttribute("ToolTier")) or 1),1,#catalog.handTools)
   local credits=player:GetAttribute("Credits") or 0
   affordBtn.Text=onlyAfford and "✓ I CAN BUY" or "I CAN BUY"
   affordBtn.TextColor3=C(onlyAfford and emerald or ivory)
   affordBtn.BackgroundColor3=C(onlyAfford and "0d2f1e" or glass)
   affordBtn.BackgroundTransparency=onlyAfford and .14 or .40
   stroke(affordBtn,onlyAfford and emerald or ice,onlyAfford and .16 or .72)
   local rows=catRows[activeIdx] or {}
   local shown=0
   for _,entry in ipairs(rows) do
    local spec=entry.spec
    local isSel=selectedSpec and selectedSpec.id==spec.id
    local qty=player:GetAttribute("Stock"..spec.id) or 0
    local locked=spec.requiresTool~=nil and tier<spec.requiresTool
    local cost=spec.price*buyQty
    local canBuy=(not locked) and credits>=cost
    local vis=(not onlyAfford) or canBuy
    entry.row.Visible=vis
    if vis then shown+=1 end
    entry.row.BackgroundColor3=C(isSel and hover or glass)
    entry.row.BackgroundTransparency=isSel and .08 or .24
    entry.stroke.Color=C(isSel and gold or entry.acc)
    entry.stroke.Transparency=isSel and .10 or .54
    entry.qty.Text="x"..qty
    entry.qty.TextColor3=C(qty>0 and emerald or ice)
    if entry.lock then entry.lock.Visible=locked end
    if locked then
     entry.bar.BackgroundColor3=C(amber)
     entry.name.TextColor3=C("a8b4c0")
     entry.price.Text="NEED T"..spec.requiresTool
     entry.price.TextSize=10
     entry.price.TextColor3=C(amber)
    else
     entry.bar.BackgroundColor3=C(isSel and gold or entry.acc)
     entry.name.TextColor3=C(isSel and gold or ivory)
     local pTxt,pSz=fmtCoinsBtn(cost)
     entry.price.Text=pTxt
     entry.price.TextSize=pSz
     entry.price.TextColor3=C(canBuy and gold or "b8a48c")
    end
   end
   catPages[activeIdx].CanvasSize=UDim2.fromOffset(0,shown*59+10)
   countLbl.Text=string.format("%s • %d (×%d)",tabs[activeIdx].label,shown,buyQty)
   countLbl.TextColor3=C(tabs[activeIdx].color or ice)
   if selectedSpec then
    local sp=selectedSpec
    local tNum=getSpecTier(sp)
    local tCol=TIER_COLORS[tNum] or ice
    local fpTxt=footprintBadge(sp,cb)
    local owned=player:GetAttribute("Stock"..sp.id) or 0
    local locked=sp.requiresTool~=nil and tier<sp.requiresTool
    local cost=sp.price*buyQty
    local canBuy=(not locked) and credits>=cost
    inspector.setData({
     previewKey="block:"..sp.id,
     blockId=sp.id,
     badge="TIER "..(TIER_ROMAN[tNum] or tNum),
     badgeW=84,
     badgeCol=tCol,
     meta="#"..sp.id.."  •  "..fpTxt.."  •  "..fmtMass(cb,sp),
     title=sp.name,
     stats=statsTextForBlock(cb,sp),
     owned="Owned: x"..owned,
     ownedCol=owned>0 and emerald or ice,
     price=fmtSC(cost).." SC",
     priceCol=canBuy and gold or amber,
     btnText=locked and ("LOCKED — NEED TIER "..sp.requiresTool.." TOOL") or string.format("BUY NOW (×%d) — %s SC",buyQty,fmtSC(cost)),
     btnCol=locked and amber or (canBuy and emerald or ivory),
     btnBg=locked and "221810" or (canBuy and "0d2f1e" or "1b1718"),
     btnStroke=locked and amber or (canBuy and emerald or amber),
     onBuy=(not locked) and function() buyBlockQty(remote,sp.id,buyQty) end or nil,
    })
   end
  end
  ctx.setExtraRefresh(refreshFoundry)
  setCat(1)
 end

 local function buildArmory(ctx)
  local s,remote,catalog=ctx.s,ctx.remote,ctx.catalog
  local cb=getCB()
  local banner=tile(s,32,144,368,32,"WEAPONS, TURRETS & SHIELDS",13,crimson,glass,nil,.28,Enum.Font.GothamBold,4)
  stroke(banner,crimson,.42)
  accent(banner,0,2,3,28,crimson,.10)
  local buyQty=1
  local refreshArmory
  mkQtyToggle(s,410,147,function(q)
   buyQty=q
   if refreshArmory then refreshArmory() end
  end)
  if not cb then
   tile(s,32,260,536,120,"Block catalog unavailable right now.",22,amber,glass,nil,.34,Enum.Font.GothamBold,2)
   return
  end
  local list={}
  for _,spec in ipairs(cb.blocks) do
   if isStandardBlock(spec) and (spec.cat=="Weapons" or spec.role=="shield") then
    table.insert(list,spec)
   end
  end
  table.sort(list,function(a,b) return a.id<b.id end)
  local selectedSpec=list[1]
  local sc=Instance.new("ScrollingFrame",s)
  sc.Position=UDim2.fromOffset(28,186) sc.Size=UDim2.fromOffset(548,270)
  sc.CanvasSize=UDim2.fromOffset(0,#list*62+10)
  sc.ScrollBarThickness=4 sc.ScrollBarImageColor3=C(crimson) sc.ScrollBarImageTransparency=.35
  sc.BackgroundTransparency=1 sc.BorderSizePixel=0
  addScrollPadding(sc,4)
  local inspector=makeInspector(s,32,462,536,152,crimson,"140910",getCB)
  local armRows,armJobs={},{}
  for i,spec in ipairs(list) do
   local tNum=getSpecTier(spec)
   local tCol=TIER_COLORS[tNum] or crimson
   local acc=spec.accent or crimson
   local roleTxt=spec.role=="turret" and "TURRET" or (spec.role=="weapon" and "FIXED" or (spec.role=="shield" and "SHIELD" or (spec.role=="ammo" and "AMMO" or "RADAR")))
   local row=tile(sc,0,(i-1)*62,530,56,"",12,ivory,glass,function()
    selectedSpec=spec
    if refreshArmory then refreshArmory() end
   end,.24,Enum.Font.GothamMedium,8)
   row:SetAttribute("DynamicStyle",true)
   local rSt=stroke(row,acc,.52)
   local bar=accent(row,0,6,3,44,acc,.16)
   local vp=mkThumb(row,8,6,44,acc)
   table.insert(armJobs,{vp=vp,blockId=spec.id})
   local nm=tile(row,60,6,226,22,spec.name,14,ivory,nil,nil,nil,Enum.Font.GothamBold)
   nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
   local stLine=tile(row,60,30,226,18,fmtMass(cb,spec).."  •  "..descForBlock(cb,spec),10,"b8ccd8",nil,nil,nil,Enum.Font.GothamMedium)
   stLine.TextXAlignment=Enum.TextXAlignment.Left stLine.TextTruncate=Enum.TextTruncate.AtEnd
   local tBadge=tile(row,290,7,48,18,"T"..(TIER_ROMAN[tNum] or tNum),10,tCol,ink,nil,.14,Enum.Font.GothamBold,4)
   stroke(tBadge,tCol,.42)
   local rb=tile(row,290,29,48,18,roleTxt,9,acc,ink,nil,.16,Enum.Font.GothamBold,4)
   stroke(rb,acc,.42)
   local qtyLbl=tile(row,344,0,62,56,"x0",12,ice,nil,nil,nil,Enum.Font.GothamBold)
   qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
   local pTxt,pSz=fmtCoinsBtn(spec.price)
   local priceLbl=tile(row,412,12,108,32,pTxt,pSz,gold,"261d0f",nil,.16,Enum.Font.GothamBold,6)
   priceLbl.TextTruncate=Enum.TextTruncate.AtEnd
   stroke(priceLbl,gold,.36)
   table.insert(armRows,{row=row,stroke=rSt,spec=spec,bar=bar,name=nm,qty=qtyLbl,price=priceLbl,acc=acc})
  end
  ctx.queuePreviews(armJobs,ctx.bumpGen())
  refreshArmory=function()
   local credits=player:GetAttribute("Credits") or 0
   local tier=math.clamp(math.floor(tonumber(player:GetAttribute("ToolTier")) or 1),1,#catalog.handTools)
   for _,entry in ipairs(armRows) do
    local spec=entry.spec
    local isSel=selectedSpec and selectedSpec.id==spec.id
    local qty=player:GetAttribute("Stock"..spec.id) or 0
    local cost=spec.price*buyQty
    entry.row.BackgroundColor3=C(isSel and hover or glass)
    entry.row.BackgroundTransparency=isSel and .08 or .24
    entry.stroke.Color=C(isSel and gold or entry.acc)
    entry.stroke.Transparency=isSel and .10 or .54
    entry.bar.BackgroundColor3=C(isSel and gold or entry.acc)
    entry.name.TextColor3=C(isSel and gold or ivory)
    entry.qty.Text="x"..qty
    entry.qty.TextColor3=C(qty>0 and emerald or ice)
    local pTxt,pSz=fmtCoinsBtn(cost)
    entry.price.Text=pTxt
    entry.price.TextSize=pSz
    entry.price.TextColor3=C(credits>=cost and gold or "b8a48c")
   end
   if selectedSpec then
    local sp=selectedSpec
    local tNum=getSpecTier(sp)
    local tCol=TIER_COLORS[tNum] or crimson
    local fpTxt=footprintBadge(sp,cb)
    local owned=player:GetAttribute("Stock"..sp.id) or 0
    local locked=sp.requiresTool~=nil and tier<sp.requiresTool
    local cost=sp.price*buyQty
    local canBuy=(not locked) and credits>=cost
    inspector.setData({
     previewKey="block:"..sp.id,
     blockId=sp.id,
     badge="TIER "..(TIER_ROMAN[tNum] or tNum),
     badgeW=84,
     badgeCol=tCol,
     meta="#"..sp.id.."  •  "..fpTxt.."  •  "..fmtMass(cb,sp),
     title=sp.name,
     stats=statsTextForBlock(cb,sp),
     owned="Owned: x"..owned,
     ownedCol=owned>0 and emerald or ice,
     price=fmtSC(cost).." SC",
     priceCol=canBuy and gold or amber,
     btnText=locked and ("LOCKED — NEED TIER "..sp.requiresTool.." TOOL") or string.format("BUY NOW (×%d) — %s SC",buyQty,fmtSC(cost)),
     btnCol=locked and amber or (canBuy and emerald or ivory),
     btnBg=locked and "221810" or (canBuy and "0d2f1e" or "1b1718"),
     btnStroke=locked and amber or (canBuy and emerald or amber),
     onBuy=(not locked) and function() buyBlockQty(remote,sp.id,buyQty) end or nil,
    })
   end
  end
  ctx.setExtraRefresh(refreshArmory)
  refreshArmory()
 end

 local function buildOrbital(ctx)
  local s,remote,catalog=ctx.s,ctx.remote,ctx.catalog
  local bonus=(catalog.station and catalog.station.bonus) or 1.15
  local bonusPct=math.floor((bonus-1)*100+0.5)
  local _,titanPct=getTitanPct(catalog)
  local banner=tile(s,32,144,536,42,"",14,emerald,"0b221a",nil,.22,Enum.Font.GothamBold,4)
  local bannerStroke=stroke(banner,emerald,.28)
  accent(banner,0,2,3,38,gold,.08)
  local bLeft=tile(banner,16,0,340,42,string.format("★ +%d%% ORBITAL BONUS",bonusPct),15,emerald,nil,nil,nil,Enum.Font.GothamBold)
  bLeft.TextXAlignment=Enum.TextXAlignment.Left
  local titanBadge=tile(banner,16,22,340,17,string.format("★ +%d%% TITAN BONUS ACTIVE",titanPct),11,gold,nil,nil,nil,Enum.Font.GothamBold)
  titanBadge.TextXAlignment=Enum.TextXAlignment.Left
  titanBadge.Visible=false
  local bVal=tile(banner,356,0,164,42,"",14,gold,nil,nil,nil,Enum.Font.GothamBold)
  bVal.TextXAlignment=Enum.TextXAlignment.Right bVal.TextTruncate=Enum.TextTruncate.AtEnd

  local sellAllBtn=tile(s,32,192,536,44,"SELL ALL CARGO (+0 Space Credits)",16,emerald,"0b2d1d",function()
   remote:FireServer("SellAll")
  end,.12,Enum.Font.GothamBold,6)
  sellAllBtn:SetAttribute("DynamicStyle",true)
  local saSt=stroke(sellAllBtn,emerald,.18)
  saSt.Thickness=1.5
  accent(sellAllBtn,0,4,4,36,emerald,.08)

  local refreshMarket,_,orbJobs=buildMarketRows(ctx,s,28,242,548,370,bonus,bonusPct)
  ctx.queuePreviews(orbJobs,ctx.bumpGen())
  local function refreshOrb()
   local totalVal,titanOn=refreshMarket()
   bVal.Text="CARGO: "..totalVal.." Space Credits"
   sellAllBtn.Text=totalVal>0 and string.format("SELL ALL CARGO (+%d Space Credits)",totalVal) or "SELL ALL CARGO (0 Space Credits)"
   sellAllBtn.TextColor3=C(totalVal>0 and emerald or "8ca0b0")
   titanBadge.Visible=titanOn
   if titanOn then
    bLeft.Position=UDim2.fromOffset(16,3)
    bLeft.Size=UDim2.fromOffset(340,19)
    bLeft.TextSize=12
    bannerStroke.Color=C(gold)
   else
    bLeft.Position=UDim2.fromOffset(16,0)
    bLeft.Size=UDim2.fromOffset(340,42)
    bLeft.TextSize=15
    bannerStroke.Color=C(emerald)
   end
  end
  ctx.setExtraRefresh(refreshOrb)
  refreshOrb()
 end

 local function buildExchange(ctx)
  local s,remote,catalog=ctx.s,ctx.remote,ctx.catalog
  local exMult=(catalog.coffeeExchange and catalog.coffeeExchange.bonus) or 1.25
  local exPct=math.floor((exMult-1)*100+0.5)
  local bagCap=tonumber(catalog.PLAYER_CARGO_CAP_KG) or 25
  local titanMult=getTitanPct(catalog)

  local exHdr=tile(s,32,94,322,34,"COFFEE EXCHANGE  •  +"..exPct.."% SC",12,emerald,"0b221a",nil,.14,Enum.Font.GothamBold,8)
  stroke(exHdr,emerald,.28)
  accent(exHdr,0,4,3,26,emerald,.08)
  local coinPill=tile(s,362,94,206,34,"Space Credits: 0",14,gold,"261d0f",nil,.12,Enum.Font.GothamBold,8)
  stroke(coinPill,gold,.26)

  -- Two tabs: SELL COFFEE (+25%) and COFFEE VAULT (SAFE)
  local activeTab="sell"
  local showAllPrices=false
  local showAllVault=false
  local sellPage=Instance.new("Frame",s)
  sellPage.Position=UDim2.fromOffset(0,174) sellPage.Size=UDim2.fromOffset(598,444)
  sellPage.BackgroundTransparency=1 sellPage.BorderSizePixel=0
  local vaultPage=Instance.new("Frame",s)
  vaultPage.Position=UDim2.fromOffset(0,174) vaultPage.Size=UDim2.fromOffset(598,444)
  vaultPage.BackgroundTransparency=1 vaultPage.BorderSizePixel=0 vaultPage.Visible=false

  local refreshExchange
  local sellTabBtn=tile(s,32,134,262,34,"SELL COFFEE (+"..exPct.."% SC)",12,emerald,"0a2e1e",function()
   activeTab="sell" sellPage.Visible=true vaultPage.Visible=false
   if refreshExchange then refreshExchange() end
  end,.10,Enum.Font.GothamBold,8)
  sellTabBtn:SetAttribute("DynamicStyle",true)
  local sellTabSt=stroke(sellTabBtn,emerald,.18)

  local vaultTabBtn=tile(s,306,134,262,34,"COFFEE VAULT (SAFE)",12,gold,"261d0f",function()
   activeTab="vault" sellPage.Visible=false vaultPage.Visible=true
   if refreshExchange then refreshExchange() end
  end,.16,Enum.Font.GothamBold,8)
  vaultTabBtn:SetAttribute("DynamicStyle",true)
  local vaultTabSt=stroke(vaultTabBtn,gold,.40)

  -- === SELL TAB ===
  local sellAllBtn=tile(sellPage,32,0,536,48,"NOTHING TO SELL YET",14,emerald,"0a2e1e",function()
   remote:FireServer("SellExchangeVault","All")
  end,.08,Enum.Font.GothamBold,8)
  sellAllBtn:SetAttribute("DynamicStyle",true)
  stroke(sellAllBtn,emerald,.12).Thickness=1.7
  accent(sellAllBtn,0,6,4,36,emerald,.04)

  local tipLbl=tile(sellPage,32,54,378,24,"Process beans on your SHIP, then sell any form here!",10,ice,nil,nil,nil,Enum.Font.GothamBold)
  tipLbl.TextXAlignment=Enum.TextXAlignment.Left
  tipLbl.TextTruncate=Enum.TextTruncate.AtEnd
  local showAllBtn=tile(sellPage,416,54,152,24,"Show All Prices",11,ivory,glass,function()
   showAllPrices=not showAllPrices
   if refreshExchange then refreshExchange() end
  end,.32,Enum.Font.GothamBold,6)
  showAllBtn:SetAttribute("DynamicStyle",true)

  local exScroll=Instance.new("ScrollingFrame",sellPage)
  exScroll.Position=UDim2.fromOffset(28,84) exScroll.Size=UDim2.fromOffset(548,354)
  exScroll.ScrollBarThickness=5 exScroll.ScrollBarImageColor3=C(emerald) exScroll.ScrollBarImageTransparency=.28
  exScroll.BackgroundTransparency=1 exScroll.BorderSizePixel=0
  addScrollPadding(exScroll,4)
  local exListLayout=Instance.new("UIListLayout",exScroll)
  exListLayout.SortOrder=Enum.SortOrder.LayoutOrder
  exListLayout.Padding=UDim.new(0,6)

  local emptyHint=tile(exScroll,0,0,530,96,"No beans or ore to sell yet!\nRoast, grind & infuse coffee aboard your SHIP,\nthen bring it here for +"..exPct.."% Space Credits!",13,ivory,"0b1b26",nil,.20,Enum.Font.GothamBold,8)
  emptyHint.LayoutOrder=0
  emptyHint.TextWrapped=true
  stroke(emptyHint,ice,.52)

  -- === VAULT TAB ===
  local bagStat=tile(vaultPage,32,0,262,28,"BAG: 0.0 / "..bagCap.." kg",11,ice,"0d1e2b",nil,.14,Enum.Font.GothamBold,6)
  stroke(bagStat,ice,.38)
  local vaultStat=tile(vaultPage,306,0,262,28,"VAULT: 0.00 kg (SAFE ON DEATH)",10,gold,"261d0f",nil,.14,Enum.Font.GothamBold,6)
  stroke(vaultStat,gold,.32)

  local depAllBtn=tile(vaultPage,32,34,262,42,"STORE ALL BAG → VAULT",11,gold,"2b1e0a",function()
   remote:FireServer("VaultDepositAll")
  end,.10,Enum.Font.GothamBold,8)
  depAllBtn:SetAttribute("DynamicStyle",true)
  stroke(depAllBtn,gold,.20)

  local wdAllBtn=tile(vaultPage,306,34,262,42,"TAKE VAULT → BAG (MAX "..bagCap.." kg)",10,ice,"0f2b38",function()
   remote:FireServer("VaultWithdrawAll")
  end,.10,Enum.Font.GothamBold,8)
  wdAllBtn:SetAttribute("DynamicStyle",true)
  stroke(wdAllBtn,ice,.20)

  local vTipLbl=tile(vaultPage,32,80,378,22,"Coffee Vault works like Orbit Bank — 100% safe on death!",10,emerald,nil,nil,nil,Enum.Font.GothamBold)
  vTipLbl.TextXAlignment=Enum.TextXAlignment.Left
  local vShowBtn=tile(vaultPage,416,80,152,22,"Show Empty (0)",10,ivory,glass,function()
   showAllVault=not showAllVault
   if refreshExchange then refreshExchange() end
  end,.32,Enum.Font.GothamBold,6)
  vShowBtn:SetAttribute("DynamicStyle",true)

  local vScroll=Instance.new("ScrollingFrame",vaultPage)
  vScroll.Position=UDim2.fromOffset(28,106) vScroll.Size=UDim2.fromOffset(548,332)
  vScroll.ScrollBarThickness=5 vScroll.ScrollBarImageColor3=C(gold) vScroll.ScrollBarImageTransparency=.28
  vScroll.BackgroundTransparency=1 vScroll.BorderSizePixel=0
  addScrollPadding(vScroll,4)
  local vListLayout=Instance.new("UIListLayout",vScroll)
  vListLayout.SortOrder=Enum.SortOrder.LayoutOrder
  vListLayout.Padding=UDim.new(0,6)

  local vEmptyHint=tile(vScroll,0,0,530,86,"Nothing in your bag or Coffee Vault yet.\nMine ore & coffee beans, then store them safely here!",13,ivory,"0b1b26",nil,.20,Enum.Font.GothamBold,8)
  vEmptyHint.LayoutOrder=0
  vEmptyHint.TextWrapped=true
  stroke(vEmptyHint,gold,.44)

  local exItems={}
  for _,comm in ipairs(catalog.commodities or {}) do
   table.insert(exItems,{key=comm.key,unit=comm.unit,base=comm.sell,isGrade=false})
  end
  for _,grade in ipairs(catalog.coffeeGrades or {}) do
   table.insert(exItems,{key=grade.key,unit="g",base=grade.sellPerKg,isGrade=true})
  end

  local function combinedQty(key)
   return (tonumber(player:GetAttribute("Vault_"..key)) or 0)+(tonumber(player:GetAttribute(key)) or 0)
  end
  local function linePayout(base,tMult)
   if base<=0 then return 0 end
   local earned=math.ceil(base*exMult)
   if tMult~=1 then earned=math.ceil(earned*tMult) end
   return earned
  end

  local exCards,vCards,exJobs={},{},{}
  for idx,entry in ipairs(exItems) do
   local meta=FRIENDLY_EX[entry.key] or {name=entry.key,origin="SHOP",col=amber}
   local card=Instance.new("Frame",exScroll)
   card.LayoutOrder=idx
   card.Size=UDim2.fromOffset(530,64)
   card.BackgroundColor3=C("0d1d29") card.BackgroundTransparency=.14 card.BorderSizePixel=0
   Instance.new("UICorner",card).CornerRadius=UDim.new(0,10)
   local cst=stroke(card,meta.col,.45)
   accent(card,0,8,4,48,meta.col,.10)
   local vp=mkThumb(card,10,7,50,meta.col)
   table.insert(exJobs,{vp=vp,itemType="commodity",itemKey=entry.key})
   local nm=tile(card,68,8,214,23,meta.name,15,ivory,nil,nil,nil,Enum.Font.GothamBold)
   nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
   local pill=tile(card,286,10,64,18,meta.origin,9,meta.col,ink,nil,.14,Enum.Font.GothamBold,4)
   stroke(pill,meta.col,.38)
   local infoLbl=tile(card,68,35,282,20,"",11,ice,nil,nil,nil,Enum.Font.GothamMedium)
   infoLbl.TextXAlignment=Enum.TextXAlignment.Left infoLbl.TextTruncate=Enum.TextTruncate.AtEnd
   local sellOneBtn=tile(card,358,12,162,40,"NONE",12,emerald,"0f3020",function()
    if combinedQty(entry.key)<=0 then return end
    remote:FireServer("SellExchangeItem",entry.key,"All")
   end,.12,Enum.Font.GothamBold,8)
   sellOneBtn:SetAttribute("DynamicStyle",true)
   local sellSt=stroke(sellOneBtn,emerald,.28)
   table.insert(exCards,{entry=entry,meta=meta,card=card,stroke=cst,info=infoLbl,btn=sellOneBtn,btnStroke=sellSt})

   local vc=Instance.new("Frame",vScroll)
   vc.LayoutOrder=idx
   vc.Size=UDim2.fromOffset(530,58)
   vc.BackgroundColor3=C("0d1d29") vc.BackgroundTransparency=.14 vc.BorderSizePixel=0
   Instance.new("UICorner",vc).CornerRadius=UDim.new(0,10)
   local vst=stroke(vc,meta.col,.42)
   accent(vc,0,8,4,42,meta.col,.10)
   local vnm=tile(vc,14,7,270,21,meta.name,13,ivory,nil,nil,nil,Enum.Font.GothamBold)
   vnm.TextXAlignment=Enum.TextXAlignment.Left vnm.TextTruncate=Enum.TextTruncate.AtEnd
   local vInfo=tile(vc,14,31,326,18,"",10,ice,nil,nil,nil,Enum.Font.GothamMedium)
   vInfo.TextXAlignment=Enum.TextXAlignment.Left vInfo.TextTruncate=Enum.TextTruncate.AtEnd
   local stBtn=tile(vc,348,11,82,36,"STORE",11,gold,"2b1e0a",function()
    if (tonumber(player:GetAttribute(entry.key)) or 0)<=0 then return end
    remote:FireServer("VaultDepositItem",entry.key,"All")
   end,.10,Enum.Font.GothamBold,6)
   stBtn:SetAttribute("DynamicStyle",true)
   local stBSt=stroke(stBtn,gold,.26)
   local tkBtn=tile(vc,438,11,82,36,"TAKE",11,ice,"0f2b38",function()
    if (tonumber(player:GetAttribute("Vault_"..entry.key)) or 0)<=0 then return end
    remote:FireServer("VaultWithdrawItem",entry.key,"All")
   end,.10,Enum.Font.GothamBold,6)
   tkBtn:SetAttribute("DynamicStyle",true)
   local tkBSt=stroke(tkBtn,ice,.26)
   table.insert(vCards,{entry=entry,meta=meta,card=vc,stroke=vst,info=vInfo,storeBtn=stBtn,storeSt=stBSt,takeBtn=tkBtn,takeSt=tkBSt})
  end
  ctx.queuePreviews(exJobs,ctx.bumpGen())

  local exStatusCard=tile(s,32,624,536,52,"",13,ivory,"081620",nil,.14,Enum.Font.GothamBold,8)
  stroke(exStatusCard,ice,.44)
  accent(exStatusCard,0,8,4,36,ice,.18)
  local exStatusLbl=tile(exStatusCard,16,4,504,44,"Sell processed coffee from your ship, or store safely in Vault!",12,gold,nil,nil,nil,Enum.Font.GothamBold)
  exStatusLbl.TextWrapped=true
  local customMsgUntil=0

  ctx.setOnServerMsg(function(msg)
   if type(msg)~="string" or msg=="" then return end
   local low=string.lower(msg)
   local isHardErr=string.find(low,"invalid",1,true) or string.find(low,"unavailable",1,true) or string.find(low,"error",1,true) or string.find(low,"fail",1,true)
   local isWarn=string.find(low,"don't",1,true) or string.find(low,"full",1,true) or string.find(low,"nothing",1,true) or string.find(low,"visit",1,true) or string.find(low,"only be roasted",1,true) or string.find(low,"no ",1,true)
   local col=isHardErr and crimson or (isWarn and amber or emerald)
   customMsgUntil=os.clock()+4.5
   exStatusLbl.Text=msg
   exStatusLbl.TextColor3=C(col)
   task.delay(4.6,function()
    if ctx.isAlive() and refreshExchange then refreshExchange() end
   end)
  end)

  refreshExchange=function()
   local coins=math.floor(tonumber(player:GetAttribute("Credits")) or 0)
   coinPill.Text="Space Credits: "..tostring(coins)
   sellTabBtn.BackgroundTransparency=activeTab=="sell" and .06 or .45
   sellTabSt.Transparency=activeTab=="sell" and .08 or .62
   vaultTabBtn.BackgroundTransparency=activeTab=="vault" and .06 or .45
   vaultTabSt.Transparency=activeTab=="vault" and .08 or .62

   local titanOn=isTitanBonusActive()
   local tMult=titanOn and titanMult or 1
   local totalPayout,ownedRows,visibleCount=0,0,0
   local bagTotalKg,vaultTotalKg,vVisibleCount=0,0,0

   for i,c in ipairs(exCards) do
    local e=c.entry
    local bagQ=tonumber(player:GetAttribute(e.key)) or 0
    local vaultQ=tonumber(player:GetAttribute("Vault_"..e.key)) or 0
    local tot=bagQ+vaultQ
    bagTotalKg+=e.isGrade and (bagQ/1000) or bagQ
    vaultTotalKg+=e.isGrade and (vaultQ/1000) or vaultQ

    local val=0
    local unitPrice=linePayout(e.base,tMult)
    if e.isGrade then
     if tot>0 then val=linePayout((tot/1000)*e.base,tMult) end
     c.info.Text=tot>0 and string.format("BAG %s + VAULT %s • %d SC/kg",fmtGrams(bagQ),fmtGrams(vaultQ),unitPrice) or string.format("%d SC/kg (+%d%%)",unitPrice,exPct)
    else
     if tot>0 then val=linePayout(tot*e.base,tMult) end
     c.info.Text=tot>0 and string.format("BAG %d + VAULT %d %s • %d SC/%s",bagQ,vaultQ,e.unit,unitPrice,e.unit) or string.format("%d SC/%s (+%d%%)",unitPrice,e.unit,exPct)
    end
    totalPayout+=val
    local show=(tot>0) or showAllPrices
    c.card.Visible=show
    if show then visibleCount+=1 end
    if tot>0 then
     ownedRows+=1
     c.card.BackgroundColor3=C("0e2530")
     c.stroke.Color=C(c.meta.col) c.stroke.Transparency=.20
     c.info.TextColor3=C(emerald)
     c.btn.Text=string.format("SELL (+%d SC)",val)
     c.btn.TextSize=val>=10000 and 10 or 12
     c.btn.TextColor3=C(emerald)
     c.btn.BackgroundColor3=C("0f3b26")
     c.btnStroke.Color=C(emerald) c.btnStroke.Transparency=.14
    else
     c.card.BackgroundColor3=C("0a151e")
     c.stroke.Color=C("384e5e") c.stroke.Transparency=.68
     c.info.TextColor3=C("76909e")
     c.btn.Text="NONE" c.btn.TextSize=12
     c.btn.TextColor3=C("6a8290")
     c.btn.BackgroundColor3=C("0a141c")
     c.btnStroke.Color=C("3a4e5c") c.btnStroke.Transparency=.70
    end

    local vc=vCards[i]
    local vShow=(tot>0) or showAllVault
    vc.card.Visible=vShow
    if vShow then vVisibleCount+=1 end
    local bagTxt=e.isGrade and fmtGrams(bagQ) or (tostring(bagQ).." "..e.unit)
    local vaultTxt=e.isGrade and fmtGrams(vaultQ) or (tostring(vaultQ).." "..e.unit)
    vc.info.Text=string.format("BAG: %s   •   VAULT: %s",bagTxt,vaultTxt)
    vc.storeBtn.TextColor3=C(bagQ>0 and gold or "6a8290")
    vc.storeSt.Color=C(bagQ>0 and gold or "3a4e5c")
    vc.storeSt.Transparency=bagQ>0 and .18 or .72
    vc.takeBtn.TextColor3=C(vaultQ>0 and ice or "6a8290")
    vc.takeSt.Color=C(vaultQ>0 and ice or "3a4e5c")
    vc.takeSt.Transparency=vaultQ>0 and .18 or .72
   end

   local showEmpty=(not showAllPrices and ownedRows==0)
   emptyHint.Visible=showEmpty
   exScroll.CanvasSize=UDim2.fromOffset(0,(showEmpty and 106 or 0)+visibleCount*70+10)
   showAllBtn.Text=showAllPrices and "Hide Empty (0)" or "Show All Prices"
   showAllBtn.TextColor3=C(showAllPrices and gold or ivory)
   stroke(showAllBtn,showAllPrices and gold or ice,showAllPrices and .24 or .62)

   local vShowEmpty=(not showAllVault and vVisibleCount==0)
   vEmptyHint.Visible=vShowEmpty
   vScroll.CanvasSize=UDim2.fromOffset(0,(vShowEmpty and 96 or 0)+vVisibleCount*64+10)
   vShowBtn.Text=showAllVault and "Hide Empty (0)" or "Show All Items"
   bagStat.Text=string.format("BAG: %.1f / %d kg",bagTotalKg,bagCap)
   bagStat.TextColor3=C(bagTotalKg>=bagCap-0.01 and crimson or (bagTotalKg>=bagCap*0.8 and amber or ice))
   vaultStat.Text=string.format("VAULT: %.2f kg (SAFE ON DEATH)",vaultTotalKg)

   sellAllBtn.Text=totalPayout>0 and string.format("SELL ALL (+%d Space Credits)",totalPayout) or "NOTHING TO SELL YET"
   sellAllBtn.TextColor3=C(totalPayout>0 and emerald or "8ca0b0")
   if os.clock()>=customMsgUntil then
    if activeTab=="vault" then
     exStatusLbl.Text="Items in Coffee Vault are 100% protected if you die (like Orbit Bank)."
     exStatusLbl.TextColor3=C(gold)
    elseif ownedRows>0 then
     exStatusLbl.Text=string.format("Ready to sell %d item%s (+%d%% bonus)! Process beans on your SHIP for max value.",ownedRows,ownedRows==1 and "" or "s",exPct)
     exStatusLbl.TextColor3=C(emerald)
    else
     exStatusLbl.Text="Roast, grind & infuse coffee aboard your SHIP, then sell it here (+25% SC)!"
     exStatusLbl.TextColor3=C(ivory)
    end
   end
  end
  ctx.setExtraRefresh(refreshExchange)
  refreshExchange()
 end

 local function buildKiosk(ctx)
  local s,part,remote,catalog,state=ctx.s,ctx.part,ctx.remote,ctx.catalog,ctx.state
  local mode=getKioskMode(part)
  local isFoodMode=(mode=="Vending" or mode=="Pizza" or mode=="Burger")
  local modeCol=mode=="Vending" and ice or (mode=="Pizza" and amber or sakura)
  local subText=isFoodMode and "1-TAP FOOD  •  EAT OR BAG" or (mode=="Decor" and "DECOR KIOSK  •  CART" or "SELF-ORDER  •  CART")
  local modeLbl=tile(s,300,92,276,22,subText,12,modeCol,nil,nil,nil,Enum.Font.GothamMedium)
  modeLbl.TextXAlignment=Enum.TextXAlignment.Right

  local cb=getCB()
  local consumables={}
  for _,it in ipairs(catalog.consumables or {}) do
   if not it.blackMarketOnly then table.insert(consumables,it) end
  end
  local consByKey=catalog.consumableByKey or {}
  local function addIfPresent(out,seen,key)
   local it=consByKey[key]
   if it and not it.blackMarketOnly and not seen[key] then seen[key]=true table.insert(out,it) end
  end

  local kioskTabs={}
  if isFoodMode then
   if mode=="Vending" then
    local speedList,healList={},{}
    for _,it in ipairs(consumables) do
     if (it.speed and it.speed>0) or (it.jump and it.jump>0) then table.insert(speedList,it) end
     if it.heal and it.heal>0 then table.insert(healList,it) end
    end
    table.sort(healList,function(a,b) return (a.heal or 0)>(b.heal or 0) end)
    kioskTabs={
     {label="ALL MENU",color=ice,kind="item",items=consumables},
     {label="SPEED",color=violet,kind="item",items=speedList},
     {label="HEAL",color=emerald,kind="item",items=healList},
    }
   elseif mode=="Pizza" then
    local feat,all,seenF,seenA={},{},{},{}
    for _,k in ipairs({"CoffeePizza","CyberEspresso","MedGelCoffee","NitroColdBrew"}) do addIfPresent(feat,seenF,k) end
    addIfPresent(all,seenA,"CoffeePizza")
    for _,it in ipairs(consumables) do if not seenA[it.key] then seenA[it.key]=true table.insert(all,it) end end
    kioskTabs={
     {label="FEATURED",color=amber,kind="item",items=feat},
     {label="ALL MENU",color=ice,kind="item",items=all},
    }
   else
    local feat,all,seenF,seenA={},{},{},{}
    for _,k in ipairs({"CoffeeBurger","NitroColdBrew","CyberEspresso","MedGelCoffee"}) do addIfPresent(feat,seenF,k) end
    addIfPresent(all,seenA,"CoffeeBurger")
    for _,it in ipairs(consumables) do if not seenA[it.key] then seenA[it.key]=true table.insert(all,it) end end
    kioskTabs={
     {label="FEATURED",color=sakura,kind="item",items=feat},
     {label="ALL MENU",color=ice,kind="item",items=all},
    }
   end
  else
   local d1,d2,pipes,storage,hull,pwr,wpn={},{},{},{},{},{},{}
   if cb and cb.blocks then
    for _,spec in ipairs(cb.blocks) do
     if not isStandardBlock(spec) then continue end
     if spec.isDecor and spec.decorSize=="1×1" then table.insert(d1,spec) end
     if spec.isDecor and spec.decorSize=="2×2" then table.insert(d2,spec) end
     if spec.isPipe==true then table.insert(pipes,spec) end
     if spec.isStorage==true or spec.role=="cargo" then table.insert(storage,spec) end
     if spec.cat=="Structure" then table.insert(hull,spec) end
     if spec.cat=="Power" then table.insert(pwr,spec) end
     if spec.cat=="Weapons" then table.insert(wpn,spec) end
    end
    local byIdAsc=function(a,b) return a.id<b.id end
    table.sort(d1,byIdAsc) table.sort(d2,byIdAsc) table.sort(pipes,byIdAsc) table.sort(storage,byIdAsc)
    table.sort(hull,byIdAsc) table.sort(pwr,byIdAsc) table.sort(wpn,byIdAsc)
   end
   kioskTabs={
    {label="DECOR 1×1",color=sakura,kind="block",items=d1},
    {label="DECOR 2×2",color=sakura,kind="block",items=d2},
    {label="PIPES",color=amber,kind="block",items=pipes},
    {label="STORAGE",color=bronze,kind="block",items=storage},
    {label="HULL",color=ice,kind="block",items=hull},
    {label="PWR",color=emerald,kind="block",items=pwr},
    {label="WPN",color=crimson,kind="block",items=wpn},
   }
  end

  local catalogScroll=Instance.new("ScrollingFrame",s)
  catalogScroll.Position=UDim2.fromOffset(24,156)
  catalogScroll.Size=UDim2.fromOffset(552,isFoodMode and 446 or 304)
  catalogScroll.ScrollBarThickness=4
  catalogScroll.ScrollBarImageColor3=C(modeCol)
  catalogScroll.ScrollBarImageTransparency=.32
  catalogScroll.BackgroundTransparency=1
  catalogScroll.BorderSizePixel=0
  addScrollPadding(catalogScroll,4)
  accent(s,24,152,552,1,ice,.68)

  if isFoodMode then
   -- 1-Tap Food Kiosk: EAT NOW + BAG directly on every item, NO multi-step cart
   local foodBox=tile(s,24,612,552,66,"",12,ivory,"081620",nil,.14,Enum.Font.GothamBold,8)
   stroke(foodBox,modeCol,.44)
   accent(foodBox,0,8,4,50,modeCol,.16)
   local foodMsg=tile(foodBox,16,6,520,54,"Tap EAT NOW to use right away, or + BAG to save for later!",14,gold,nil,nil,nil,Enum.Font.GothamBold)
   foodMsg.TextWrapped=true
   local function setFoodMsg(txt,col)
    foodMsg.Text=txt
    foodMsg.TextColor3=C(col or gold)
   end
   ctx.setOnServerMsg(function(msg)
    local t=tostring(msg or "")
    local low=string.lower(t)
    local isErr=string.find(low,"need",1,true) or string.find(low,"insufficient",1,true) or string.find(low,"full",1,true) or string.find(low,"capacity",1,true) or string.find(low,"invalid",1,true)
    setFoodMsg(t,isErr and amber or emerald)
   end)

   local foodRefs={}
   local tabBtns,tabBars={},{}
   local function refreshFood()
    local credits=player:GetAttribute("Credits") or 0
    for _,ref in ipairs(foodRefs) do
     local raw=ref.raw
     local owned=player:GetAttribute(raw.key) or 0
     local maxCap=raw.max or 20
     ref.bagLbl.Text="BAG: "..owned.."/"..maxCap
     ref.bagLbl.TextColor3=C(owned>0 and emerald or "8ca0b0")
     local canAfford=credits>=raw.price
     if owned>=maxCap then
      ref.eatBtn.Text="EAT (FROM BAG)"
      ref.eatBtn.TextSize=10
      ref.eatBtn.TextColor3=C(emerald)
      ref.eatBtn.BackgroundColor3=C("0f3a25")
      stroke(ref.eatBtn,emerald,.16)
      ref.bagBtn.Text="FULL"
      ref.bagBtn.TextColor3=C("8ca0b0")
      ref.bagBtn.BackgroundColor3=C(ink)
      stroke(ref.bagBtn,"5a6e7c",.65)
     else
      ref.eatBtn.Text="EAT NOW ("..raw.price..")"
      ref.eatBtn.TextSize=12
      ref.eatBtn.TextColor3=C(canAfford and gold or ivory)
      ref.eatBtn.BackgroundColor3=C(canAfford and "2b1e0a" or "1b1718")
      stroke(ref.eatBtn,canAfford and gold or amber,canAfford and .14 or .52)
      ref.bagBtn.Text="+ BAG"
      ref.bagBtn.TextColor3=C(canAfford and emerald or "8ca0b0")
      ref.bagBtn.BackgroundColor3=C(canAfford and "0f3020" or ink)
      stroke(ref.bagBtn,canAfford and emerald or ice,canAfford and .28 or .64)
     end
    end
   end
   local function setFoodTab(idx)
    local tab=kioskTabs[idx]
    for i,t in ipairs(kioskTabs) do
     local on=i==idx
     tabBtns[i].TextColor3=C(on and gold or ivory)
     tabBtns[i].BackgroundColor3=C(on and hover or glass)
     tabBtns[i].BackgroundTransparency=on and .12 or .44
     stroke(tabBtns[i],on and t.color or ice,on and .16 or .74)
     tabBars[i].BackgroundColor3=C(on and t.color or ice)
     tabBars[i].BackgroundTransparency=on and .04 or .78
    end
    for _,ch in catalogScroll:GetChildren() do
     if not ch:IsA("UIPadding") then ch:Destroy() end
    end
    foodRefs={}
    local list=tab.items or {}
    local kJobs={}
    for i,raw in ipairs(list) do
     local acc=raw.accent or tab.color or ice
     local row=tile(catalogScroll,0,(i-1)*78,536,72,"",12,ivory,glass,nil,.20,Enum.Font.GothamMedium,8)
     stroke(row,acc,.48)
     accent(row,0,6,3,60,acc,.14)
     local vp=mkThumb(row,10,8,56,acc)
     table.insert(kJobs,{vp=vp,itemType="consumable",itemKey=raw.key})
     local nm=tile(row,74,7,232,24,raw.name,15,ivory,nil,nil,nil,Enum.Font.GothamBold)
     nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
     local badge=tile(row,74,33,124,18,itemEffectBadge(raw),10,acc,ink,nil,.14,Enum.Font.GothamBold,4)
     stroke(badge,acc,.42)
     local bagLbl=tile(row,204,33,102,18,"BAG: 0/20",10,ice,nil,nil,nil,Enum.Font.GothamBold)
     bagLbl.TextXAlignment=Enum.TextXAlignment.Left
     local descLbl=tile(row,74,53,232,15,raw.desc or "",10,"c6d2dc",nil,nil,nil,Enum.Font.GothamMedium)
     descLbl.TextXAlignment=Enum.TextXAlignment.Left descLbl.TextTruncate=Enum.TextTruncate.AtEnd
     descLbl.TextTransparency=.16

     local eatBtn=tile(row,312,16,132,40,"EAT NOW ("..raw.price..")",12,gold,"2b1e0a",function()
      local owned=player:GetAttribute(raw.key) or 0
      local maxCap=raw.max or 20
      if owned>=maxCap then
       signal:FireServer("UseConsumable",raw.key)
       setFoodMsg("Enjoying "..raw.name.." from your bag!",emerald)
       if life and type(life.sound)=="function" then pcall(life.sound,"Cup") end
       return
      end
      local credits=player:GetAttribute("Credits") or 0
      if credits<raw.price then
       setFoodMsg(string.format("Need %d more Space Credits for %s!",raw.price-credits,raw.name),amber)
       return
      end
      remote:FireServer("BuyItem",raw.key,1)
      setFoodMsg("Buying & eating "..raw.name.."!",emerald)
      if life and type(life.sound)=="function" then pcall(life.sound,"Cup") end
      task.delay(0.25,function()
       signal:FireServer("UseConsumable",raw.key)
      end)
     end,.12,Enum.Font.GothamBold,6)
     eatBtn:SetAttribute("DynamicStyle",true)

     local bagBtn=tile(row,450,16,76,40,"+ BAG",12,emerald,"0f3020",function()
      local owned=player:GetAttribute(raw.key) or 0
      local maxCap=raw.max or 20
      if owned>=maxCap then
       setFoodMsg("Your bag is full of "..raw.name.."!",amber)
       return
      end
      local credits=player:GetAttribute("Credits") or 0
      if credits<raw.price then
       setFoodMsg(string.format("Need %d more Space Credits for %s!",raw.price-credits,raw.name),amber)
       return
      end
      remote:FireServer("BuyItem",raw.key,1)
      if life and type(life.sound)=="function" then pcall(life.sound,"Cup") end
     end,.14,Enum.Font.GothamBold,6)
     bagBtn:SetAttribute("DynamicStyle",true)
     table.insert(foodRefs,{raw=raw,bagLbl=bagLbl,eatBtn=eatBtn,bagBtn=bagBtn})
    end
    catalogScroll.CanvasSize=UDim2.fromOffset(0,#list*78+10)
    catalogScroll.CanvasPosition=Vector2.new(0,0)
    ctx.queuePreviews(kJobs,ctx.bumpGen())
    refreshFood()
   end
   local tabCount=#kioskTabs
   local tabGap=5
   local tabW=math.floor((552-(tabCount-1)*tabGap)/tabCount)
   for i,t in ipairs(kioskTabs) do
    local bx=24+(i-1)*(tabW+tabGap)
    local btn=tile(s,bx,118,tabW,30,t.label,12,ivory,glass,function() setFoodTab(i) end,.44,Enum.Font.GothamBold,3)
    btn:SetAttribute("DynamicStyle",true)
    tabBtns[i]=btn
    tabBars[i]=accent(btn,4,26,tabW-8,2,t.color or ice,.78)
   end
   ctx.setExtraRefresh(refreshFood)
   setFoodTab(1)
   return
  end

  -- Bulk Cart mode strictly on SelfOrderKiosk (blocks/decor/pipes)
  local legacyMaxById,legacyAttrById={},{}
  if type(catalog.products)=="table" then
   for _,prod in ipairs(catalog.products) do
    if prod[5] then legacyMaxById[prod[5]]=prod[4] legacyAttrById[prod[5]]=prod[3] end
   end
  end
  if type(catalog.devParts)=="table" then
   for _,prod in ipairs(catalog.devParts) do
    if prod[5] then legacyMaxById[prod[5]]=prod[4] legacyAttrById[prod[5]]=prod[3] end
   end
  end

  accent(s,24,464,552,1,emerald,.58)
  local cartTray=tile(s,24,468,552,216,"",12,ivory,ink,nil,.14,Enum.Font.GothamMedium,4)
  stroke(cartTray,emerald,.42)
  accent(cartTray,2,0,548,2,emerald,.24)
  local cartHeader=tile(cartTray,14,6,390,24,"YOUR ORDER CART (0 items)",13,ivory,nil,nil,nil,Enum.Font.GothamBold)
  cartHeader.TextXAlignment=Enum.TextXAlignment.Left
  local cartMsg=tile(cartTray,12,139,528,19,"",11,gold,nil,nil,nil,Enum.Font.GothamMedium)
  cartMsg.TextTruncate=Enum.TextTruncate.AtEnd
  cartMsg.Text=player:GetAttribute("RegistryOnline") and "Tap + ADD above to build your order" or "Offline • session only"
  local cartScroll=Instance.new("ScrollingFrame",cartTray)
  cartScroll.Position=UDim2.fromOffset(10,34)
  cartScroll.Size=UDim2.fromOffset(532,102)
  cartScroll.ScrollBarThickness=3
  cartScroll.ScrollBarImageColor3=C(emerald)
  cartScroll.ScrollBarImageTransparency=.35
  cartScroll.BackgroundTransparency=1
  cartScroll.BorderSizePixel=0
  addScrollPadding(cartScroll,4)

  local cart,cartOrder={},{}
  local pendingOrder,pendingTotal,pendingCredits=false,0,0
  local catalogRefs={}
  local submitOrder
  local payBtn=tile(cartTray,10,162,532,45,"ADD ITEMS TO ORDER",17,ivory,glass,function()
   if submitOrder then submitOrder() end
  end,.32,Enum.Font.GothamBold,4)
  payBtn:SetAttribute("DynamicStyle",true)
  local payStroke=stroke(payBtn,ice,.78)
  payStroke.Thickness=1.5
  local payBar=accent(payBtn,0,3,3,39,emerald,.75)

  local function setCartMsg(txt,col)
   cartMsg.Text=txt
   cartMsg.TextColor3=C(col or gold)
  end
  local function cartTotals()
   local count,total=0,0
   for _,k in ipairs(cartOrder) do
    local e=cart[k]
    if e and e.qty>0 then count+=e.qty total+=e.price*e.qty end
   end
   return count,total
  end
  local function ownedAndRemaining(entryType,itemOrSpec)
   if entryType=="item" then
    local owned=player:GetAttribute(itemOrSpec.key) or 0
    local maxCap=itemOrSpec.max or 20
    return owned,math.max(0,maxCap-owned),maxCap
   end
   local id=itemOrSpec.id
   local dispOwned=player:GetAttribute("Stock"..id) or 0
   local maxCap=itemOrSpec.max or legacyMaxById[id] or 9999
   local capBase=(id<=17 and legacyAttrById[id]) and (player:GetAttribute(legacyAttrById[id]) or 0) or dispOwned
   return dispOwned,math.max(0,maxCap-capBase),maxCap
  end
  local function updatePayButton()
   local count,total=cartTotals()
   local credits=player:GetAttribute("Credits") or 0
   cartHeader.Text=string.format("YOUR ORDER CART (%d %s)",count,count==1 and "item" or "items")
   if pendingOrder then
    payBtn.Text="PROCESSING ORDER..."
    payBtn.TextColor3=C(ivory)
    payBtn.BackgroundColor3=C("17322a")
    payBtn.BackgroundTransparency=.18
    payStroke.Color=C(gold) payStroke.Transparency=.22
    payBar.BackgroundColor3=C(gold) payBar.BackgroundTransparency=.20
   elseif count==0 then
    payBtn.Text="ADD ITEMS TO ORDER"
    payBtn.TextColor3=C("8ca0b0")
    payBtn.BackgroundColor3=C(glass)
    payBtn.BackgroundTransparency=.42
    payStroke.Color=C(ice) payStroke.Transparency=.78
    payBar.BackgroundColor3=C(emerald) payBar.BackgroundTransparency=.82
   elseif credits<total then
    payBtn.Text=string.format("PAY %d Space Credits (NEED %d MORE)",total,total-credits)
    payBtn.TextColor3=C(amber)
    payBtn.BackgroundColor3=C("261b12")
    payBtn.BackgroundTransparency=.26
    payStroke.Color=C(amber) payStroke.Transparency=.34
    payBar.BackgroundColor3=C(amber) payBar.BackgroundTransparency=.25
   else
    payBtn.Text=string.format("PAY NOW  •  %d Space Credits",total)
    payBtn.TextColor3=C(emerald)
    payBtn.BackgroundColor3=C("0f3a25")
    payBtn.BackgroundTransparency=.12
    payStroke.Color=C(emerald) payStroke.Transparency=.08
    payBar.BackgroundColor3=C(emerald) payBar.BackgroundTransparency=.04
   end
  end
  local function refreshCatalogState()
   local credits=player:GetAttribute("Credits") or 0
   local tier=math.clamp(math.floor(tonumber(player:GetAttribute("ToolTier")) or 1),1,#catalog.handTools)
   for _,ref in ipairs(catalogRefs) do
    local owned,rem=ownedAndRemaining(ref.kind,ref.raw)
    local k=ref.kind..":"..tostring(ref.kind=="item" and ref.raw.key or ref.raw.id)
    local inCart=cart[k] and cart[k].qty or 0
    local remLeft=math.max(0,rem-inCart)
    local locked=ref.kind=="block" and ref.raw.requiresTool~=nil and tier<ref.raw.requiresTool
    ref.qtyLbl.Text="x"..owned
    ref.qtyLbl.TextColor3=C(owned>0 and emerald or ice)
    if locked then
     ref.addBtn.Text="NEED T"..ref.raw.requiresTool
     ref.addBtn.TextColor3=C(amber)
     ref.addBtn.BackgroundColor3=C(ink)
     stroke(ref.addBtn,amber,.50)
    elseif remLeft<=0 then
     ref.addBtn.Text="MAX"
     ref.addBtn.TextColor3=C("8ca0b0")
     ref.addBtn.BackgroundColor3=C(ink)
     stroke(ref.addBtn,"5a6e7c",.65)
    else
     ref.addBtn.Text=inCart>0 and ("+ ADD ("..inCart..")") or "+ ADD"
     ref.addBtn.TextColor3=C(credits>=ref.raw.price and emerald or ivory)
     ref.addBtn.BackgroundColor3=C(credits>=ref.raw.price and "0f3020" or ink)
     stroke(ref.addBtn,credits>=ref.raw.price and emerald or ice,.36)
    end
    local pTxt,pSz=fmtCoinsBtn(ref.raw.price)
    ref.priceLbl.Text=pTxt
    ref.priceLbl.TextSize=pSz
    ref.priceLbl.TextColor3=C(credits>=ref.raw.price and gold or "b8a48c")
   end
  end
  local rebuildCart
  local function removeCartKey(k)
   cart[k]=nil
   local idx=table.find(cartOrder,k)
   if idx then table.remove(cartOrder,idx) end
  end
  local function adjustCart(entryType,itemOrSpec,delta)
   if pendingOrder then return end
   local id=entryType=="item" and itemOrSpec.key or itemOrSpec.id
   local k=entryType..":"..tostring(id)
   local e=cart[k]
   if delta>0 then
    local _,rem=ownedAndRemaining(entryType,itemOrSpec)
    local nextQty=(e and e.qty or 0)+delta
    if nextQty>rem then setCartMsg("Bag full for "..itemOrSpec.name,amber) return end
    if nextQty>99 then setCartMsg("Max 99 per item",amber) return end
    if not e then
     if #cartOrder>=30 then setCartMsg("Cart full (30 items max)",amber) return end
     local tier=math.clamp(math.floor(tonumber(player:GetAttribute("ToolTier")) or 1),1,#catalog.handTools)
     if entryType=="block" and itemOrSpec.requiresTool and tier<itemOrSpec.requiresTool then
      setCartMsg("Unlock Tier "..itemOrSpec.requiresTool.." tool first",amber)
      return
     end
     e={key=k,type=entryType,id=id,name=itemOrSpec.name,price=itemOrSpec.price,qty=0,raw=itemOrSpec}
     cart[k]=e
     table.insert(cartOrder,k)
    end
    e.qty=nextQty
    setCartMsg(string.format("Added %s (×%d) • %d Space Credits",e.name,e.qty,e.price*e.qty),emerald)
   elseif e then
    e.qty+=delta
    if e.qty<=0 then removeCartKey(k) setCartMsg("Removed "..itemOrSpec.name,ice) end
   end
   rebuildCart()
  end
  local clearBtn=tile(cartTray,470,5,68,24,"CLEAR",11,crimson,ink,function()
   if pendingOrder or #cartOrder==0 then return end
   cart={} cartOrder={}
   setCartMsg("Cart cleared",ice)
   rebuildCart()
  end,.28,Enum.Font.GothamBold,3)
  clearBtn:SetAttribute("DynamicStyle",true)
  stroke(clearBtn,crimson,.52)

  submitOrder=function()
   if pendingOrder then return end
   local count,total=cartTotals()
   if count==0 then setCartMsg("Add items to your cart first",amber) return end
   local credits=player:GetAttribute("Credits") or 0
   if credits<total then setCartMsg(string.format("Need %d Space Credits",total),crimson) return end
   local payload={}
   for _,k in ipairs(cartOrder) do
    local e=cart[k]
    if e and e.qty>0 then table.insert(payload,{type=e.type,id=e.id,qty=e.qty}) end
   end
   if #payload==0 then return end
   pendingOrder=true pendingTotal=total pendingCredits=credits
   setCartMsg("Sending order...",gold)
   updatePayButton()
   remote:FireServer("BuyCart",payload)
   task.delay(2.5,function()
    if ctx.isAlive() and pendingOrder then
     pendingOrder=false
     setCartMsg("Timed out — tap PAY again",amber)
     updatePayButton()
    end
   end)
  end
  local function completeOrder(msg)
   if not pendingOrder then return end
   cart={} cartOrder={}
   pendingOrder=false pendingTotal=0
   setCartMsg(msg or "Order complete!",emerald)
   if life and type(life.sound)=="function" then pcall(life.sound,"Cup") end
   rebuildCart()
  end
  ctx.setOnServerMsg(function(msg)
   local text=tostring(msg or "")
   local low=string.lower(text)
   if string.find(low,"order complete",1,true) then
    if pendingOrder then completeOrder(text) end
   elseif pendingOrder then
    pendingOrder=false
    setCartMsg(text,crimson)
    updatePayButton()
   else
    setCartMsg(text,gold)
   end
  end)

  rebuildCart=function()
   for _,ch in cartScroll:GetChildren() do
    if not ch:IsA("UIPadding") then ch:Destroy() end
   end
   if #cartOrder==0 then
    local emptyLbl=tile(cartScroll,0,22,516,40,"Your cart is empty — tap + ADD above!",13,"7a92a4",nil,nil,nil,Enum.Font.GothamMedium)
    emptyLbl.TextTransparency=.2
    cartScroll.CanvasSize=UDim2.fromOffset(0,0)
   else
    local rowH,gap=32,3
    for i,k in ipairs(cartOrder) do
     local e=cart[k]
     if e then
      local ry=(i-1)*(rowH+gap)
      local line=tile(cartScroll,0,ry,516,rowH,"",12,ivory,glass,nil,.30,Enum.Font.GothamMedium,3)
      accent(line,0,2,2,rowH-4,emerald,.22)
      local nm=tile(line,10,0,248,rowH,e.name,13,ivory,nil,nil,nil,Enum.Font.GothamBold)
      nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
      local minusBtn=tile(line,264,4,28,24,"−",15,ivory,ink,function() adjustCart(e.type,e.raw,-1) end,.22,Enum.Font.GothamBold,3)
      minusBtn:SetAttribute("DynamicStyle",true)
      stroke(minusBtn,crimson,.55)
      tile(line,295,0,42,rowH,"×"..e.qty,13,ice,nil,nil,nil,Enum.Font.GothamBold)
      local plusBtn=tile(line,340,4,28,24,"+",15,emerald,ink,function() adjustCart(e.type,e.raw,1) end,.22,Enum.Font.GothamBold,3)
      plusBtn:SetAttribute("DynamicStyle",true)
      stroke(plusBtn,emerald,.45)
      local subLbl=tile(line,374,0,132,rowH,(e.price*e.qty).." Space Credits",12,gold,nil,nil,nil,Enum.Font.GothamBold)
      subLbl.TextXAlignment=Enum.TextXAlignment.Right subLbl.TextTruncate=Enum.TextTruncate.AtEnd
     end
    end
    cartScroll.CanvasSize=UDim2.fromOffset(0,#cartOrder*(rowH+gap)+10)
   end
   refreshCatalogState()
   updatePayButton()
  end

  local tabBtns,tabBars={},{}
  local function setKioskTab(idx)
   local tab=kioskTabs[idx]
   for i,t in ipairs(kioskTabs) do
    local on=i==idx
    tabBtns[i].TextColor3=C(on and gold or ivory)
    tabBtns[i].BackgroundColor3=C(on and hover or glass)
    tabBtns[i].BackgroundTransparency=on and .12 or .44
    stroke(tabBtns[i],on and t.color or ice,on and .16 or .74)
    tabBars[i].BackgroundColor3=C(on and t.color or ice)
    tabBars[i].BackgroundTransparency=on and .04 or .78
   end
   for _,ch in catalogScroll:GetChildren() do
    if not ch:IsA("UIPadding") then ch:Destroy() end
   end
   catalogRefs={}
   local list=tab.items or {}
   if #list==0 then
    tile(catalogScroll,12,80,516,56,"No items available in this tab.",15,"8ca0b0",nil,nil,nil,Enum.Font.GothamMedium)
    catalogScroll.CanvasSize=UDim2.fromOffset(0,0)
    return
   end
   local rowH,step=62,68
   local kJobs={}
   for i,raw in ipairs(list) do
    local acc=raw.accent or tab.color or ice
    local row=tile(catalogScroll,0,(i-1)*step,536,rowH,"",12,ivory,glass,nil,.22,Enum.Font.GothamMedium,8)
    stroke(row,acc,.48)
    accent(row,0,6,3,rowH-12,acc,.14)
    local vp=mkThumb(row,10,6,50,acc)
    table.insert(kJobs,{vp=vp,blockId=raw.id})
    local nm=tile(row,68,6,226,23,raw.name,15,ivory,nil,nil,nil,Enum.Font.GothamBold)
    nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
    local fpTxt,fpCol=footprintBadge(raw,cb)
    local isCargo=(raw.isStorage==true or raw.role=="cargo") and raw.cargo~=nil
    local fpW=isCargo and 42 or 52
    local badge=tile(row,68,33,fpW,19,fpTxt,10,fpCol,ink,nil,.14,Enum.Font.GothamBold,4)
    stroke(badge,fpCol,.42)
    local descX=68+fpW+4
    if isCargo then
     local cBadge=tile(row,descX,33,48,19,"+"..raw.cargo.."kg",9,bronze,ink,nil,.14,Enum.Font.GothamBold,4)
     stroke(cBadge,bronze,.42)
     descX+=52
    end
    local descLbl=tile(row,descX,33,math.max(58,294-descX),19,descForBlock(cb,raw),10,"c6d2dc",nil,nil,nil,Enum.Font.GothamMedium)
    descLbl.TextXAlignment=Enum.TextXAlignment.Left
    descLbl.TextTruncate=Enum.TextTruncate.AtEnd
    descLbl.TextTransparency=.16
    local qtyLbl=tile(row,298,8,98,22,"x0",12,ice,nil,nil,nil,Enum.Font.GothamBold)
    qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
    local pTxt,pSz=fmtCoinsBtn(raw.price)
    local priceLbl=tile(row,298,31,98,22,pTxt,pSz,gold,nil,nil,nil,Enum.Font.GothamBold)
    priceLbl.TextXAlignment=Enum.TextXAlignment.Right priceLbl.TextTruncate=Enum.TextTruncate.AtEnd
    local addBtn=tile(row,404,13,122,36,"+ ADD",12,emerald,"0f3020",function()
     adjustCart("block",raw,1)
    end,.14,Enum.Font.GothamBold,6)
    addBtn:SetAttribute("DynamicStyle",true)
    table.insert(catalogRefs,{kind="block",raw=raw,qtyLbl=qtyLbl,priceLbl=priceLbl,addBtn=addBtn})
   end
   catalogScroll.CanvasSize=UDim2.fromOffset(0,#list*step+10)
   catalogScroll.CanvasPosition=Vector2.new(0,0)
   ctx.queuePreviews(kJobs,ctx.bumpGen())
   refreshCatalogState()
  end

  local tabCount=#kioskTabs
  local tabGap=4
  local tabW=math.floor((552-(tabCount-1)*tabGap)/tabCount)
  for i,t in ipairs(kioskTabs) do
   local bx=24+(i-1)*(tabW+tabGap)
   local btn=tile(s,bx,118,tabW,30,t.label,9,ivory,glass,function() setKioskTab(i) end,.44,Enum.Font.GothamBold,3)
   btn:SetAttribute("DynamicStyle",true)
   tabBtns[i]=btn
   tabBars[i]=accent(btn,4,26,tabW-8,2,t.color or ice,.78)
  end
  ctx.setExtraRefresh(function()
   local credits=player:GetAttribute("Credits") or 0
   if pendingOrder and pendingTotal>0 and credits<=pendingCredits-pendingTotal then
    completeOrder(string.format("Order complete • -%d Space Credits",pendingTotal))
    return
   end
   refreshCatalogState()
   updatePayButton()
  end)
  setKioskTab(1)
  rebuildCart()
 end

 local function buildBlackMarketShop(ctx)
  local s,remote,catalog=ctx.s,ctx.remote,ctx.catalog
  local bmCol,bmAlt="ff3b6b","c84bff"
  local cb=getCB()
  local tabs={
   {label="TIER V GEAR",col=bmCol},
   {label="TIER V PARTS",col=bmAlt},
  }
  local tabBtns,tabBars,pages={},{},{}
  local activeTab=1
  local buyQty=1
  local gearJobs,partJobs={},{}
  local refreshBM

  for i,t in ipairs(tabs) do
   local bx=32+(i-1)*272
   local btn=tile(s,bx,138,264,34,t.label,13,ivory,"1a0812",function()
    activeTab=i
    local myGen=ctx.bumpGen()
    for j=1,#tabs do
     local on=j==i
     pages[j].Visible=on
     tabBtns[j].TextColor3=C(on and gold or ivory)
     tabBtns[j].BackgroundColor3=C(on and "2e0d1d" or "160811")
     tabBtns[j].BackgroundTransparency=on and .08 or .36
     stroke(tabBtns[j],on and tabs[j].col or "4f2538",on and .12 or .62)
     tabBars[j].BackgroundColor3=C(on and tabs[j].col or "4f2538")
     tabBars[j].BackgroundTransparency=on and .04 or .72
    end
    ctx.queuePreviews(pages[i]:GetAttribute("GenKey")=="gear" and gearJobs or partJobs,myGen)
    if refreshBM then refreshBM() end
   end,.30,Enum.Font.GothamBold,7)
   btn:SetAttribute("DynamicStyle",true)
   tabBtns[i]=btn
   tabBars[i]=accent(btn,10,30,244,2,t.col,.72)
   local pg=Instance.new("Frame",s)
   pg.Position=UDim2.fromOffset(0,178) pg.Size=UDim2.fromOffset(600,260)
   pg.BackgroundTransparency=1 pg.BorderSizePixel=0
   pg:SetAttribute("GenKey",i==1 and "gear" or "parts")
   pages[i]=pg
  end

  -- Build Tier V Gear entries (Pickaxe Tier V + Spacesuit Tier V + Void Stims)
  local tool5=(catalog.handTools and catalog.handTools[5]) or {
   name="Void Rift Pickaxe",price=165000,minYield=8,maxYield=12,cooldown=0.18,range=28,style="drill3",accent=bmCol,planets="ALL PLANETS + VOID BONUS",unlocksShipDrill=true
  }
  local suit5=(catalog.suitUpgrades and catalog.suitUpgrades[5]) or {
   tier=5,name="Void Obsidian Exo-Suit",price=190000,maxO2=500,maxHP=320,drainMult=0.25,refillMult=1.75,walkSpeed=24,sprintSpeed=36,accent=bmAlt,desc="Apex contraband void suit."
  }
  local baseCd=(catalog.handTools and catalog.handTools[1] and catalog.handTools[1].cooldown) or 0.68
  local gearItems={
   {
    kind="tool5",
    name=tool5.name or "Pickaxe Tier V (Void)",
    sub=string.format("Power %d–%d • %.1f× Speed • Reach %d",tool5.minYield or 8,tool5.maxYield or 12,baseCd/math.max(0.05,tool5.cooldown or 0.18),tool5.range or 28),
    price=tool5.price or 165000,
    acc=tool5.accent or bmCol,
    itemType="tool",
    itemKey=tool5.style or "drill3",
    badge="TIER V (VOID)",
    stats=string.format("Power: %d–%d  •  Speed: %.1f×  •  Reach: %d studs\nPlanets: %s%s",tool5.minYield or 8,tool5.maxYield or 12,baseCd/math.max(0.05,tool5.cooldown or 0.18),tool5.range or 28,tool5.planets or "ALL PLANETS + VOID BONUS",tool5.unlocksShipDrill and "  •  Ship Drills" or ""),
   },
   {
    kind="suit5",
    name=suit5.name or "Spacesuit Tier V (Void)",
    sub=string.format("O2 %d • HP %d • -%d%% Drain • SPD %d",suit5.maxO2 or 500,suit5.maxHP or 320,math.floor((1-(suit5.drainMult or 0.25))*100+0.5),suit5.walkSpeed or 24),
    price=suit5.price or 190000,
    acc=suit5.accent or bmAlt,
    itemType="suit",
    itemKey="5",
    badge="TIER V (VOID)",
    stats=string.format("Max O2: %d  •  Max HP: %d  •  Drain: -%d%%  •  Refill: %.2f×\nWalk Speed: %d  •  Sprint Speed: %d",suit5.maxO2 or 500,suit5.maxHP or 320,math.floor((1-(suit5.drainMult or 0.25))*100+0.5),suit5.refillMult or 1.75,suit5.walkSpeed or 24,suit5.sprintSpeed or math.floor((suit5.walkSpeed or 24)*1.5)),
   },
  }
  local bmStims={}
  for _,it in ipairs(catalog.consumables or {}) do
   if it.blackMarketOnly then table.insert(bmStims,it) end
  end
  if #bmStims==0 then
   bmStims={
    {key="VoidEspresso",name="Void Espresso Shot",price=150,max=20,accent=bmCol,desc="+100 HP • Super Speed & Jump (45s)"},
    {key="SmugglerStim",name="Contraband Rift Stim",price=240,max=20,accent=bmAlt,desc="+100 HP • Max Overdrive Boost (60s)"},
   }
  end
  for _,it in ipairs(bmStims) do
   table.insert(gearItems,{
    kind="stim",
    raw=it,
    name=it.name,
    sub=it.desc or itemEffectBadge(it),
    price=it.price or 150,
    acc=it.accent or bmCol,
    itemType="consumable",
    itemKey=it.key,
    badge="CONTRABAND STIM",
    stats=string.format("%s\nMax bag capacity: %d  •  Instant contraband overdrive!",it.desc or "Void boost!",it.max or 20),
   })
  end

  local gearScroll=Instance.new("ScrollingFrame",pages[1])
  gearScroll.Position=UDim2.fromOffset(28,0) gearScroll.Size=UDim2.fromOffset(548,256)
  gearScroll.ScrollBarThickness=4 gearScroll.ScrollBarImageColor3=C(bmCol) gearScroll.ScrollBarImageTransparency=.26
  gearScroll.BackgroundTransparency=1 gearScroll.BorderSizePixel=0
  addScrollPadding(gearScroll,4)
  gearScroll.CanvasSize=UDim2.fromOffset(0,#gearItems*62+8)

  local gearRows={}
  local selGearIdx=1
  for i,g in ipairs(gearItems) do
   local row=tile(gearScroll,0,(i-1)*62,530,56,"",12,ivory,"180812",function()
    selGearIdx=i
    if refreshBM then refreshBM() end
   end,.16,Enum.Font.GothamMedium,8)
   row:SetAttribute("DynamicStyle",true)
   local rSt=stroke(row,g.acc,.46)
   local bar=accent(row,0,6,3,44,g.acc,.08)
   local vp=mkThumb(row,8,6,44,g.acc)
   table.insert(gearJobs,{vp=vp,itemType=g.itemType,itemKey=g.itemKey})
   local nm=tile(row,60,6,282,22,g.name,14,ivory,nil,nil,nil,Enum.Font.GothamBold)
   nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
   local sub=tile(row,60,29,282,19,g.sub,10,"cca8ba",nil,nil,nil,Enum.Font.GothamMedium)
   sub.TextXAlignment=Enum.TextXAlignment.Left sub.TextTruncate=Enum.TextTruncate.AtEnd
   local stLbl=tile(row,346,6,60,44,"",10,bmAlt,nil,nil,nil,Enum.Font.GothamBold)
   stLbl.TextXAlignment=Enum.TextXAlignment.Right
   local pTxt,pSz=fmtCoinsBtn(g.price)
   local pLbl=tile(row,412,12,108,32,pTxt,pSz,gold,"2c0d18",nil,.12,Enum.Font.GothamBold,6)
   stroke(pLbl,bmCol,.28)
   table.insert(gearRows,{item=g,row=row,stroke=rSt,bar=bar,name=nm,stLbl=stLbl,pLbl=pLbl})
  end

  -- Tab 2: Tier V Ship Parts
  local pSub=tile(pages[2],32,2,368,26,"TIER V VOID SHIP PARTS  •  CONTRABAND ONLY",11,bmAlt,nil,nil,nil,Enum.Font.GothamBold)
  pSub.TextXAlignment=Enum.TextXAlignment.Left
  mkQtyToggle(pages[2],412,2,function(q)
   buyQty=q
   if refreshBM then refreshBM() end
  end)
  local bmBlocks={}
  if cb and cb.blocks then
   for _,sp in ipairs(cb.blocks) do
    if isBMBlock(sp) then table.insert(bmBlocks,sp) end
   end
   table.sort(bmBlocks,function(a,b) return a.id<b.id end)
  end
  local partScroll=Instance.new("ScrollingFrame",pages[2])
  partScroll.Position=UDim2.fromOffset(28,32) partScroll.Size=UDim2.fromOffset(548,224)
  partScroll.ScrollBarThickness=4 partScroll.ScrollBarImageColor3=C(bmAlt) partScroll.ScrollBarImageTransparency=.26
  partScroll.BackgroundTransparency=1 partScroll.BorderSizePixel=0
  addScrollPadding(partScroll,4)
  partScroll.CanvasSize=UDim2.fromOffset(0,#bmBlocks*60+8)

  local partRows={}
  local selBlock=bmBlocks[1]
  for i,sp in ipairs(bmBlocks) do
   local acc=sp.accent or bmCol
   local row=tile(partScroll,0,(i-1)*60,530,54,"",12,ivory,"180814",function()
    selBlock=sp
    if refreshBM then refreshBM() end
   end,.16,Enum.Font.GothamMedium,8)
   row:SetAttribute("DynamicStyle",true)
   local rSt=stroke(row,acc,.42)
   local bar=accent(row,0,6,3,42,acc,.08)
   local vp=mkThumb(row,8,5,44,acc)
   table.insert(partJobs,{vp=vp,blockId=sp.id})
   local nm=tile(row,60,6,226,22,sp.name,14,ivory,nil,nil,nil,Enum.Font.GothamBold)
   nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
   local desc=tile(row,60,28,226,18,fmtMass(cb,sp).."  •  "..descForBlock(cb,sp),10,"cca8ba",nil,nil,nil,Enum.Font.GothamMedium)
   desc.TextXAlignment=Enum.TextXAlignment.Left desc.TextTruncate=Enum.TextTruncate.AtEnd
   local tBadge=tile(row,290,7,48,18,"T-V",10,bmCol,ink,nil,.10,Enum.Font.GothamBold,4)
   stroke(tBadge,bmCol,.26)
   local fpTxt,fpCol=footprintBadge(sp,cb)
   local fp=tile(row,290,29,48,18,fpTxt,9,fpCol,ink,nil,.14,Enum.Font.GothamBold,4)
   stroke(fp,fpCol,.42)
   local ownLbl=tile(row,344,0,62,54,"x0",12,bmAlt,nil,nil,nil,Enum.Font.GothamBold)
   ownLbl.TextXAlignment=Enum.TextXAlignment.Right
   local pTxt,pSz=fmtCoinsBtn(sp.price)
   local pLbl=tile(row,412,11,108,32,pTxt,pSz,gold,"2c0d18",nil,.12,Enum.Font.GothamBold,6)
   stroke(pLbl,bmCol,.28)
   table.insert(partRows,{spec=sp,row=row,stroke=rSt,bar=bar,name=nm,ownLbl=ownLbl,pLbl=pLbl,acc=acc})
  end

  local inspector=makeInspector(s,32,442,536,172,bmCol,"14060e",getCB)

  refreshBM=function()
   local cash=tonumber(player:GetAttribute("Credits")) or 0
   local bank=tonumber(player:GetAttribute("Bank")) or 0
   local totalCoins=cash+bank
   local toolTier=tonumber(player:GetAttribute("ToolTier")) or 1
   local suitTier=tonumber(player:GetAttribute("SuitTier")) or 1

   for i,r in ipairs(gearRows) do
    local g=r.item
    local isSel=(i==selGearIdx)
    r.row.BackgroundColor3=C(isSel and "300d1f" or "180812")
    r.stroke.Color=C(isSel and gold or g.acc)
    r.stroke.Transparency=isSel and .08 or .48
    r.bar.BackgroundColor3=C(isSel and gold or g.acc)
    r.name.TextColor3=C(isSel and gold or ivory)
    if g.kind=="tool5" then
     r.stLbl.Text=toolTier>=5 and "OWNED" or "TIER V"
     r.stLbl.TextColor3=C(toolTier>=5 and emerald or bmCol)
    elseif g.kind=="suit5" then
     r.stLbl.Text=suitTier>=5 and "OWNED" or "TIER V"
     r.stLbl.TextColor3=C(suitTier>=5 and emerald or bmAlt)
    else
     local have=tonumber(player:GetAttribute(g.raw.key)) or 0
     r.stLbl.Text="BAG "..have
     r.stLbl.TextColor3=C(have>0 and emerald or ice)
    end
   end

   for _,r in ipairs(partRows) do
    local sp=r.spec
    local isSel=selBlock and selBlock.id==sp.id
    local have=tonumber(player:GetAttribute("Stock"..sp.id)) or 0
    local cost=sp.price*buyQty
    r.row.BackgroundColor3=C(isSel and "300d1f" or "180814")
    r.stroke.Color=C(isSel and gold or r.acc)
    r.stroke.Transparency=isSel and .08 or .44
    r.bar.BackgroundColor3=C(isSel and gold or r.acc)
    r.name.TextColor3=C(isSel and gold or ivory)
    r.ownLbl.Text="x"..have
    r.ownLbl.TextColor3=C(have>0 and emerald or bmAlt)
    local pTxt,pSz=fmtCoinsBtn(cost)
    r.pLbl.Text=pTxt r.pLbl.TextSize=pSz
    r.pLbl.TextColor3=C(totalCoins>=cost and gold or "b88090")
   end

   if activeTab==1 then
    local g=gearItems[selGearIdx]
    if g then
     local canAfford=totalCoins>=g.price
     if g.kind=="tool5" then
      local owned=toolTier>=5
      inspector.setData({
       previewKey="item:tool:"..g.itemKey,
       itemType=g.itemType,
       itemKey=g.itemKey,
       badge="TIER V (VOID)",
       badgeW=116,
       badgeCol=bmCol,
       meta="VOID EQUIPMENT",
       title=g.name,
       stats=g.stats,
       owned=owned and "EQUIPPED" or ("Current: T"..toolTier),
       ownedCol=owned and emerald or bmCol,
       price=fmtSC(g.price).." SC",
       priceCol=canAfford and gold or "b88090",
       btnText=owned and "OWNED — VOID PICKAXE UNLOCKED" or string.format("BUY CONTRABAND — %s SC",fmtSC(g.price)),
       btnCol=owned and emerald or (canAfford and gold or "d090a4"),
       btnBg=owned and "0d2f1e" or (canAfford and "350c1e" or "210c14"),
       btnStroke=owned and emerald or (canAfford and bmCol or "70354a"),
       onBuy=(not owned) and function() remote:FireServer("UpgradeTool","Tier5") end or nil,
      })
     elseif g.kind=="suit5" then
      local owned=suitTier>=5
      inspector.setData({
       previewKey="item:suit:"..g.itemKey,
       itemType=g.itemType,
       itemKey=g.itemKey,
       badge="TIER V (VOID)",
       badgeW=116,
       badgeCol=bmAlt,
       meta="VOID EXO-SUIT",
       title=g.name,
       stats=g.stats,
       owned=owned and "EQUIPPED" or ("Current: MK-"..suitTier),
       ownedCol=owned and emerald or bmAlt,
       price=fmtSC(g.price).." SC",
       priceCol=canAfford and gold or "b88090",
       btnText=owned and "OWNED — VOID SUIT UNLOCKED" or string.format("BUY CONTRABAND — %s SC",fmtSC(g.price)),
       btnCol=owned and emerald or (canAfford and gold or "d090a4"),
       btnBg=owned and "0d2f1e" or (canAfford and "2c0d36" or "210c14"),
       btnStroke=owned and emerald or (canAfford and bmAlt or "70354a"),
       onBuy=(not owned) and function() remote:FireServer("UpgradeSuit","Tier5") end or nil,
      })
     else
      local it=g.raw
      local have=tonumber(player:GetAttribute(it.key)) or 0
      local maxCap=it.max or 20
      inspector.setData({
       previewKey="item:consumable:"..it.key,
       itemType=g.itemType,
       itemKey=g.itemKey,
       badge="CONTRABAND",
       badgeW=106,
       badgeCol=g.acc,
       meta="STIMULANT",
       title=it.name,
       stats=g.stats,
       owned=string.format("Bag: %d / %d",have,maxCap),
       ownedCol=have>0 and emerald or ice,
       price=fmtSC(it.price).." SC",
       priceCol=canAfford and gold or "b88090",
       secText="EAT NOW",
       secW=110,
       secCol=emerald,
       secBg="0d2a1d",
       secStroke=emerald,
       onSec=function()
        remote:FireServer("BuyItem",it.key,1)
        task.delay(0.25,function() signal:FireServer("UseConsumable",it.key) end)
       end,
       btnText=string.format("BUY CONTRABAND — %s SC",fmtSC(it.price)),
       btnCol=canAfford and gold or "d090a4",
       btnBg=canAfford and "2f0c20" or "210c14",
       btnStroke=canAfford and g.acc or "70354a",
       onBuy=function() remote:FireServer("BuyItem",it.key,1) end,
      })
     end
    end
   else
    if selBlock then
     local sp=selBlock
     local have=tonumber(player:GetAttribute("Stock"..sp.id)) or 0
     local cost=sp.price*buyQty
     local locked=sp.requiresTool~=nil and toolTier<sp.requiresTool
     local canAfford=(not locked) and totalCoins>=cost
     local fpTxt=footprintBadge(sp,cb)
     inspector.setData({
      previewKey="block:"..sp.id,
      blockId=sp.id,
      badge="TIER V (VOID)",
      badgeW=116,
      badgeCol=bmCol,
      meta="#"..sp.id.."  •  "..fpTxt.."  •  "..fmtMass(cb,sp),
      title=sp.name,
      stats=statsTextForBlock(cb,sp),
      owned="Owned: x"..have,
      ownedCol=have>0 and emerald or bmAlt,
      price=fmtSC(cost).." SC",
      priceCol=canAfford and gold or "b88090",
      btnText=locked and ("LOCKED — NEED TIER "..sp.requiresTool.." TOOL") or string.format("BUY CONTRABAND (×%d) — %s SC",buyQty,fmtSC(cost)),
      btnCol=locked and amber or (canAfford and gold or "d090a4"),
      btnBg=locked and "221810" or (canAfford and "350c1e" or "210c14"),
      btnStroke=locked and amber or (canAfford and bmCol or "70354a"),
      onBuy=(not locked) and function() remote:FireServer("BuyBlock",sp.id,buyQty) end or nil,
     })
    else
     inspector.setData({
      badge="TIER V (VOID)",
      badgeCol=bmCol,
      title="No Tier V ship parts loaded",
      stats="CapitalBlocks catalog unavailable.",
      btnText="UNAVAILABLE",
      onBuy=nil,
     })
    end
   end
  end

  ctx.setExtraRefresh(refreshBM)
  -- Activate Tab 1
  pages[1].Visible=true pages[2].Visible=false
  tabBtns[1].TextColor3=C(gold) tabBtns[1].BackgroundColor3=C("2e0d1d") tabBtns[1].BackgroundTransparency=.08
  stroke(tabBtns[1],bmCol,.12) tabBars[1].BackgroundTransparency=.04
  tabBtns[2].TextColor3=C(ivory) tabBtns[2].BackgroundColor3=C("160811") tabBtns[2].BackgroundTransparency=.36
  stroke(tabBtns[2],"4f2538",.62) tabBars[2].BackgroundTransparency=.72
  ctx.queuePreviews(gearJobs,ctx.bumpGen())
  refreshBM()
 end

 local function buildBlackMarketFence(ctx)
  local s,remote,catalog=ctx.s,ctx.remote,ctx.catalog
  local bmCol,bmAlt="ff3b6b","c84bff"
  local bmMult=(catalog.blackMarket and catalog.blackMarket.bonus) or 1.65
  local bmPct=math.floor((bmMult-1)*100+0.5)
  local titanMult=getTitanPct(catalog)

  local hdr=tile(s,32,94,322,34,"SMUGGLER FENCE  •  +"..bmPct.."% BONUS SC",12,bmCol,"260a14",nil,.12,Enum.Font.GothamBold,8)
  stroke(hdr,bmCol,.24) accent(hdr,0,4,3,26,bmCol,.06)
  local coinPill=tile(s,362,94,206,34,"Space Credits: 0",14,gold,"261d0f",nil,.12,Enum.Font.GothamBold,8)
  stroke(coinPill,gold,.26)

  local sellAllBtn=tile(s,32,138,536,50,"NOTHING TO SELL YET",14,emerald,"0a2e1e",function()
   remote:FireServer("SellBlackMarketAll")
  end,.08,Enum.Font.GothamBold,8)
  sellAllBtn:SetAttribute("DynamicStyle",true) sellAllBtn.TextWrapped=true
  stroke(sellAllBtn,emerald,.14)

  local showAll=false
  local tipLbl=tile(s,32,196,378,24,"Process beans on your ship • +"..bmPct.."% Black Market Bonus!",11,ice,nil,nil,nil,Enum.Font.GothamBold)
  tipLbl.TextXAlignment=Enum.TextXAlignment.Left
  local refreshFence
  local toggleBtn=tile(s,416,196,152,24,"Show All Prices",11,ivory,glass,function()
   showAll=not showAll if refreshFence then refreshFence() end
  end,.30,Enum.Font.GothamBold,6)
  toggleBtn:SetAttribute("DynamicStyle",true)

  local sc=Instance.new("ScrollingFrame",s)
  sc.Position=UDim2.fromOffset(28,226) sc.Size=UDim2.fromOffset(548,386)
  sc.ScrollBarThickness=5 sc.ScrollBarImageColor3=C(bmCol) sc.ScrollBarImageTransparency=.26
  sc.BackgroundTransparency=1 sc.BorderSizePixel=0
  addScrollPadding(sc,4)
  local listL=Instance.new("UIListLayout",sc) listL.SortOrder=Enum.SortOrder.LayoutOrder listL.Padding=UDim.new(0,6)

  local items={}
  for _,comm in ipairs(catalog.commodities or {}) do
   table.insert(items,{key=comm.key,unit=comm.unit,base=comm.sell,isGrade=false})
  end
  for _,grade in ipairs(catalog.coffeeGrades or {}) do
   table.insert(items,{key=grade.key,unit="g",base=grade.sellPerKg,isGrade=true})
  end
  local function combinedQty(key)
   return (tonumber(player:GetAttribute("Vault_"..key)) or 0)+(tonumber(player:GetAttribute(key)) or 0)
  end
  local function calcVal(base,tMult)
   if base<=0 then return 0 end
   local total=base*bmMult*tMult
   return math.ceil(total-1e-9)
  end
  local cards,jobs={},{}
  for idx,e in ipairs(items) do
   local meta=FRIENDLY_EX[e.key] or {name=e.key,origin="SHOP",col=bmCol}
   local card=Instance.new("Frame",sc) card.LayoutOrder=idx card.Size=UDim2.fromOffset(530,62)
   card.BackgroundColor3=C("170a14") card.BackgroundTransparency=.14 card.BorderSizePixel=0
   Instance.new("UICorner",card).CornerRadius=UDim.new(0,10)
   local cst=stroke(card,meta.col,.42)
   accent(card,0,8,4,46,meta.col,.10)
   local vp=mkThumb(card,10,6,50,meta.col)
   table.insert(jobs,{vp=vp,itemType="commodity",itemKey=e.key})
   local nm=tile(card,68,7,214,22,meta.name,14,ivory,nil,nil,nil,Enum.Font.GothamBold)
   nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
   local pill=tile(card,286,9,66,18,meta.origin,9,meta.col,ink,nil,.14,Enum.Font.GothamBold,4)
   stroke(pill,meta.col,.36)
   local info=tile(card,68,33,282,20,"",11,ice,nil,nil,nil,Enum.Font.GothamMedium)
   info.TextXAlignment=Enum.TextXAlignment.Left info.TextTruncate=Enum.TextTruncate.AtEnd
   local btn=tile(card,358,11,162,40,"NONE",12,emerald,"0f3020",function()
    if combinedQty(e.key)<=0 then return end
    remote:FireServer("SellBlackMarketItem",e.key,"All")
   end,.10,Enum.Font.GothamBold,8)
   btn:SetAttribute("DynamicStyle",true)
   local bst=stroke(btn,emerald,.28)
   table.insert(cards,{entry=e,meta=meta,card=card,stroke=cst,info=info,btn=btn,btnStroke=bst})
  end
  ctx.queuePreviews(jobs,ctx.bumpGen())

  local statusCard=tile(s,32,620,536,56,"",13,ivory,"180a14",nil,.14,Enum.Font.GothamBold,8)
  stroke(statusCard,bmCol,.40)
  local statusLbl=tile(statusCard,16,4,504,48,"Welcome to Obsidian Rift. Bring outer-planet beans for max payout!",13,gold,nil,nil,nil,Enum.Font.GothamBold)
  statusLbl.TextWrapped=true
  local msgUntil=0
  ctx.setOnServerMsg(function(msg)
   if type(msg)~="string" or msg=="" then return end
   local low=string.lower(msg)
   local isErr=string.find(low,"exclusive",1,true) or string.find(low,"don't",1,true) or string.find(low,"no coffee",1,true) or string.find(low,"nothing",1,true)
   statusLbl.Text=msg statusLbl.TextColor3=C(isErr and amber or emerald)
   msgUntil=os.clock()+4.5
   task.delay(4.6,function() if ctx.isAlive() and refreshFence then refreshFence() end end)
  end)

  refreshFence=function()
   coinPill.Text="Space Credits: "..tostring(math.floor(tonumber(player:GetAttribute("Credits")) or 0))
   local tMult=isTitanBonusActive() and titanMult or 1
   local total,vis=0,0
   for _,c in ipairs(cards) do
    local e=c.entry
    local tot=combinedQty(e.key)
    local unitP=calcVal(e.base,tMult)
    local val=0
    if tot>0 then
     val=calcVal(e.isGrade and ((tot/1000)*e.base) or (tot*e.base),tMult)
     c.info.Text=e.isGrade and string.format("HAVE: %s • %d SC/kg",fmtGrams(tot),unitP) or string.format("HAVE: %d %s • %d SC/%s",tot,e.unit,unitP,e.unit)
     c.btn.Text=string.format("SELL (+%d Space Credits)",val)
     c.btn.TextColor3=C(emerald) c.btnStroke.Color=C(emerald) c.stroke.Color=C(c.meta.col)
    else
     c.info.Text=e.isGrade and string.format("%d SC/kg (+%d%%)",unitP,bmPct) or string.format("%d SC/%s (+%d%%)",unitP,e.unit,bmPct)
     c.btn.Text="NONE" c.btn.TextColor3=C("6a8290") c.btnStroke.Color=C("3a4e5c") c.stroke.Color=C("384e5e")
    end
    total+=val
    local sh=(tot>0) or showAll
    c.card.Visible=sh
    if sh then vis+=1 end
   end
   sc.CanvasSize=UDim2.fromOffset(0,vis*68+10)
   toggleBtn.Text=showAll and "Hide Empty (0)" or "Show All Prices"
   sellAllBtn.Text=total>0 and string.format("SELL ALL (+%d Space Credits)",total) or "NOTHING TO SELL YET"
   if os.clock()>=msgUntil then
    statusLbl.Text=total>0 and string.format("Total payout ready: +%d Space Credits (+%d%% Black Market!)",total,bmPct) or "Mine CRYO-4, PYRO-X & AETHER-9 for huge Black Market payouts!"
    statusLbl.TextColor3=C(total>0 and emerald or ivory)
   end
  end
  ctx.setExtraRefresh(refreshFence)
  refreshFence()
 end

 local function buildMining(ctx)
  local s,remote,catalog=ctx.s,ctx.remote,ctx.catalog
  local tabNames={"PICKAXES (I–IV)","SPACESUITS (I–IV)","SELL CARGO"}
  local tabBtns,tabBars,pages,mTabJobs={},{},{},{{},{},{}}
  local activeTab=1
  local refreshMining
  local function setTab(idx)
   activeTab=idx
   local myGen=ctx.bumpGen()
   for i=1,3 do
    local on=i==idx
    pages[i].Visible=on
    tabBtns[i].TextColor3=C(on and gold or ivory)
    tabBtns[i].BackgroundColor3=C(on and hover or glass)
    tabBtns[i].BackgroundTransparency=on and .16 or .42
    stroke(tabBtns[i],on and gold or ice,on and .26 or .74)
    tabBars[i].BackgroundColor3=C(on and gold or ice)
    tabBars[i].BackgroundTransparency=on and .08 or .78
   end
   ctx.queuePreviews(mTabJobs[idx] or {},myGen)
   if refreshMining then refreshMining() end
  end
  for i,label in ipairs(tabNames) do
   local bx=32+(i-1)*181
   local btn=tile(s,bx,144,174,40,label,12,ivory,glass,function() setTab(i) end,.42,Enum.Font.GothamBold,6)
   btn:SetAttribute("DynamicStyle",true)
   tabBtns[i]=btn
   tabBars[i]=accent(btn,8,36,158,2,ice,.78)
   local page=Instance.new("Frame",s)
   page.Position=UDim2.fromOffset(0,192) page.Size=UDim2.fromOffset(600,424)
   page.BackgroundTransparency=1 page.BorderSizePixel=0
   pages[i]=page
  end

  -- Filter Tier I-IV personal gear ONLY (skip blackMarketOnly Tier V!)
  local toolList={}
  for i,t in ipairs(catalog.handTools or {}) do
   if i<=4 and t.blackMarketOnly~=true then table.insert(toolList,t) end
  end
  local suitSrc=catalog.suitUpgrades or {
   {tier=1,name="Standard EVA Suit",price=0,maxO2=100,maxHP=100,drainMult=1.0,refillMult=1.0,walkSpeed=14,accent="84f5ed",desc="Basic pressurized station suit."},
   {tier=2,name="Reinforced Survey Suit",price=3500,maxO2=160,maxHP=130,drainMult=0.80,refillMult=1.15,walkSpeed=16,accent="66e896",desc="+60% O2 tank • -20% drain • +30 HP"},
   {tier=3,name="Cryo-Thermal Deep Suit",price=11500,maxO2=240,maxHP=170,drainMult=0.60,refillMult=1.25,walkSpeed=18,accent="ffb971",desc="240 O2 • -40% drain • +70 HP • Faster"},
   {tier=4,name="Aether Apex Exo-Suit",price=32000,maxO2=350,maxHP=220,drainMult=0.40,refillMult=1.40,walkSpeed=20,accent="c6a4ff",desc="350 O2 • -60% drain • +120 HP • Max Speed"},
  }
  local suitList={}
  for i,sp in ipairs(suitSrc) do
   if i<=4 and sp.blackMarketOnly~=true then table.insert(suitList,sp) end
  end

  local TOOL_PLANETS={
   "Aster, NOVA-9, JAVA-7",
   "+ CRYO-4 Giant",
   "+ PYRO-X Giant",
   "+ AETHER-9 & Ship Drills",
  }
  local baseCd=(toolList[1] and toolList[1].cooldown) or 0.68
  local initToolTier=math.clamp(math.floor(tonumber(player:GetAttribute("ToolTier")) or 1),1,math.max(1,#toolList))
  local initSuitTier=math.clamp(math.floor(tonumber(player:GetAttribute("SuitTier")) or 1),1,math.max(1,#suitList))
  local selTool=math.min(initToolTier+1,#toolList)
  local selSuit=math.min(initSuitTier+1,#suitList)

  -- Tab 1: Pickaxes (I-IV) + Tier V hint + Inspector Card
  local tHint=tile(pages[1],32,2,536,24,"Tier V Void Gear → Black Market (Obsidian Rift)",11,"ff6b8e","1c0a14",nil,.20,Enum.Font.GothamBold,6)
  stroke(tHint,"ff3b6b",.48)
  local toolCards={}
  for i,tool in ipairs(toolList) do
   local acc=tool.accent or TIER_COLORS[i] or ice
   local card=tile(pages[1],32,32+(i-1)*53,536,48,"",12,ivory,glass,function()
    selTool=i
    if refreshMining then refreshMining() end
   end,.24,Enum.Font.GothamMedium,8)
   card:SetAttribute("DynamicStyle",true)
   local cst=stroke(card,acc,.56)
   local cbar=accent(card,0,6,3,36,acc,.16)
   local vp=mkThumb(card,8,5,38,acc)
   table.insert(mTabJobs[1],{vp=vp,itemType="tool",itemKey=tool.style})
   local title=tile(card,54,5,332,20,"T"..(TIER_ROMAN[i] or i).."  •  "..tool.name,14,ivory,nil,nil,nil,Enum.Font.GothamBold)
   title.TextXAlignment=Enum.TextXAlignment.Left title.TextTruncate=Enum.TextTruncate.AtEnd
   local mult=baseCd/math.max(0.05,tool.cooldown or baseCd)
   local stats=tile(card,54,25,332,17,string.format("Power %d–%d • %.1f× Speed • Reach %d • %s",tool.minYield,tool.maxYield,mult,tool.range or 16,tool.planets or TOOL_PLANETS[i] or ""),10,"b8d0dc",nil,nil,nil,Enum.Font.GothamMedium)
   stats.TextXAlignment=Enum.TextXAlignment.Left stats.TextTruncate=Enum.TextTruncate.AtEnd
   local tag=tile(card,396,10,128,28,"",11,gold,ink,nil,.16,Enum.Font.GothamBold,6)
   local tst=stroke(tag,gold,.46)
   toolCards[i]={card=card,stroke=cst,bar=cbar,title=title,tag=tag,tagStroke=tst,acc=acc,tool=tool}
  end
  local toolInspector=makeInspector(pages[1],32,250,536,170,gold,"091620",getCB)

  -- Tab 2: Spacesuits (I-IV) + Tier V hint + Inspector Card
  local sHint=tile(pages[2],32,2,536,24,"Tier V Void Gear → Black Market (Obsidian Rift)",11,"ff6b8e","1c0a14",nil,.20,Enum.Font.GothamBold,6)
  stroke(sHint,"ff3b6b",.48)
  local suitCards={}
  for i,sp in ipairs(suitList) do
   local acc=sp.accent or TIER_COLORS[i] or ice
   local card=tile(pages[2],32,32+(i-1)*53,536,48,"",12,ivory,glass,function()
    selSuit=i
    if refreshMining then refreshMining() end
   end,.24,Enum.Font.GothamMedium,8)
   card:SetAttribute("DynamicStyle",true)
   local cst=stroke(card,acc,.56)
   local cbar=accent(card,0,6,3,36,acc,.16)
   local vp=mkThumb(card,8,5,38,acc)
   table.insert(mTabJobs[2],{vp=vp,itemType="suit",itemKey=tostring(i)})
   local title=tile(card,54,5,332,20,"MK-"..(TIER_ROMAN[i] or i).."  •  "..sp.name,14,ivory,nil,nil,nil,Enum.Font.GothamBold)
   title.TextXAlignment=Enum.TextXAlignment.Left title.TextTruncate=Enum.TextTruncate.AtEnd
   local drainPct=math.floor((1-(sp.drainMult or 1))*100+0.5)
   local stats=tile(card,54,25,332,17,string.format("O2 %d • HP %d • -%d%% Drain • SPD %d",sp.maxO2 or 100,sp.maxHP or 100,drainPct,sp.walkSpeed or 14),10,"b8d0dc",nil,nil,nil,Enum.Font.GothamMedium)
   stats.TextXAlignment=Enum.TextXAlignment.Left stats.TextTruncate=Enum.TextTruncate.AtEnd
   local tag=tile(card,396,10,128,28,"",11,gold,ink,nil,.16,Enum.Font.GothamBold,6)
   local tst=stroke(tag,gold,.46)
   suitCards[i]={card=card,stroke=cst,bar=cbar,title=title,tag=tag,tagStroke=tst,acc=acc,spec=sp}
  end
  local suitInspector=makeInspector(pages[2],32,250,536,170,emerald,"091620",getCB)

  -- Tab 3: Sell Cargo
  local _,titanPct=getTitanPct(catalog)
  local sellAllMarketBtn=tile(pages[3],32,2,536,44,"SELL ALL COFFEE & ORE",16,emerald,"0b291c",function()
   remote:FireServer("SellAll")
  end,.12,Enum.Font.GothamBold,6)
  sellAllMarketBtn:SetAttribute("DynamicStyle",true)
  local samSt=stroke(sellAllMarketBtn,emerald,.18)
  samSt.Thickness=1.6
  accent(sellAllMarketBtn,0,4,4,36,emerald,.08)
  local titanBanner=tile(pages[3],32,52,536,28,string.format("★ +%d%% TITAN BONUS ACTIVE",titanPct),12,gold,"261d0a",nil,.18,Enum.Font.GothamBold,2)
  stroke(titanBanner,gold,.32)
  accent(titanBanner,0,2,3,24,gold,.08)
  titanBanner.Visible=false
  local refreshMarket,marketScroll,mktJobs=buildMarketRows(ctx,pages[3],28,52,548,364,1,0)
  mTabJobs[3]=mktJobs

  refreshMining=function()
   local rawTool=math.floor(tonumber(player:GetAttribute("ToolTier")) or 1)
   local rawSuit=math.floor(tonumber(player:GetAttribute("SuitTier")) or 1)
   local tier=math.clamp(rawTool,1,math.max(1,#toolList))
   local suitTier=math.clamp(rawSuit,1,math.max(1,#suitList))
   local credits=player:GetAttribute("Credits") or 0

   for i,entry in ipairs(toolCards) do
    local eq=(rawTool==i)
    local owned=(rawTool>i)
    local isNext=(rawTool==i-1)
    local isSel=(selTool==i)
    entry.card.BackgroundColor3=C(isSel and hover or (eq and "122634" or glass))
    entry.card.BackgroundTransparency=isSel and .08 or .28
    entry.stroke.Color=C(isSel and gold or (eq and emerald or (isNext and gold or entry.acc)))
    entry.stroke.Transparency=isSel and .10 or (eq and .26 or .64)
    entry.bar.BackgroundColor3=C(isSel and gold or (eq and emerald or entry.acc))
    entry.title.TextColor3=C(isSel and gold or (eq and emerald or ivory))
    if eq then
     entry.tag.Text="EQUIPPED" entry.tag.TextColor3=C(gold) entry.tagStroke.Color=C(gold)
    elseif owned then
     entry.tag.Text="OWNED" entry.tag.TextColor3=C(emerald) entry.tagStroke.Color=C(emerald)
    elseif isNext then
     entry.tag.Text=fmtSC(entry.tool.price).." SC" entry.tag.TextColor3=C(credits>=entry.tool.price and gold or amber) entry.tagStroke.Color=C(credits>=entry.tool.price and gold or amber)
    else
     entry.tag.Text=fmtSC(entry.tool.price).." SC" entry.tag.TextColor3=C("a8b8c6") entry.tagStroke.Color=C("4a5e6c")
    end
   end
   local tSpec=toolList[selTool]
   if tSpec then
    local mult=baseCd/math.max(0.05,tSpec.cooldown or baseCd)
    local pHint=tSpec.planets or TOOL_PLANETS[selTool] or "Aster, NOVA-9, JAVA-7"
    local isEq=(rawTool==selTool)
    local isOwned=(rawTool>selTool)
    local isNext=(rawTool==selTool-1)
    local canAfford=credits>=(tSpec.price or 0)
    local statTxt=string.format("Power: %d–%d  •  Speed: %.1f×  •  Reach: %d studs\nPlanets: %s%s",tSpec.minYield or 1,tSpec.maxYield or 1,mult,tSpec.range or 16,pHint,tSpec.unlocksShipDrill and "  •  Unlocks Ship Drills" or "")
    toolInspector.setData({
     previewKey="item:tool:"..tostring(tSpec.style),
     itemType="tool",
     itemKey=tSpec.style,
     badge="TIER "..(TIER_ROMAN[selTool] or selTool),
     badgeW=84,
     badgeCol=tSpec.accent or TIER_COLORS[selTool] or ice,
     meta="PICKAXE",
     title=tSpec.name,
     stats=statTxt,
     owned=isEq and "EQUIPPED" or (isOwned and "OWNED" or (rawTool>=5 and "VOID OWNED" or ("Current: T"..rawTool))),
     ownedCol=(isEq or isOwned or rawTool>=5) and emerald or ice,
     price=(tSpec.price or 0)==0 and "FREE" or (fmtSC(tSpec.price).." SC"),
     priceCol=canAfford and gold or amber,
     btnText=isEq and "EQUIPPED" or (isOwned and "OWNED" or (isNext and string.format("UPGRADE NOW — %s SC",fmtSC(tSpec.price)) or ("LOCKED — NEED TIER "..(selTool-1)))),
     btnCol=isEq and gold or (isOwned and emerald or (isNext and (canAfford and gold or ivory) or amber)),
     btnBg=isEq and "1d2618" or (isOwned and "0d2f1e" or (isNext and (canAfford and "2b1e0a" or "211818") or "1b1714")),
     btnStroke=isEq and gold or (isOwned and emerald or (isNext and (canAfford and gold or amber) or "685842")),
     onBuy=isNext and function() remote:FireServer("UpgradeTool") end or nil,
    })
   end

   for i,entry in ipairs(suitCards) do
    local eq=(rawSuit==i)
    local owned=(rawSuit>i)
    local isNext=(rawSuit==i-1)
    local isSel=(selSuit==i)
    entry.card.BackgroundColor3=C(isSel and hover or (eq and "122634" or glass))
    entry.card.BackgroundTransparency=isSel and .08 or .28
    entry.stroke.Color=C(isSel and gold or (eq and emerald or (isNext and gold or entry.acc)))
    entry.stroke.Transparency=isSel and .10 or (eq and .26 or .64)
    entry.bar.BackgroundColor3=C(isSel and gold or (eq and emerald or entry.acc))
    entry.title.TextColor3=C(isSel and gold or (eq and emerald or ivory))
    if eq then
     entry.tag.Text="EQUIPPED" entry.tag.TextColor3=C(gold) entry.tagStroke.Color=C(gold)
    elseif owned then
     entry.tag.Text="OWNED" entry.tag.TextColor3=C(emerald) entry.tagStroke.Color=C(emerald)
    elseif isNext then
     entry.tag.Text=fmtSC(entry.spec.price).." SC" entry.tag.TextColor3=C(credits>=entry.spec.price and gold or amber) entry.tagStroke.Color=C(credits>=entry.spec.price and gold or amber)
    else
     entry.tag.Text=fmtSC(entry.spec.price).." SC" entry.tag.TextColor3=C("a8b8c6") entry.tagStroke.Color=C("4a5e6c")
    end
   end
   local sSpec=suitList[selSuit]
   if sSpec then
    local drainPct=math.floor((1-(sSpec.drainMult or 1))*100+0.5)
    local isEq=(rawSuit==selSuit)
    local isOwned=(rawSuit>selSuit)
    local isNext=(rawSuit==selSuit-1)
    local canAfford=credits>=(sSpec.price or 0)
    local walkSpd=sSpec.walkSpeed or 14
    local sprintSpd=sSpec.sprintSpeed or math.floor(walkSpd*1.5)
    local statTxt=string.format("Max O2: %d  •  Max HP: %d  •  Drain: -%d%%  •  Refill: %.2f×\nWalk Speed: %d  •  Sprint Speed: %d",sSpec.maxO2 or 100,sSpec.maxHP or 100,drainPct,sSpec.refillMult or 1.0,walkSpd,sprintSpd)
    suitInspector.setData({
     previewKey="item:suit:"..tostring(selSuit),
     itemType="suit",
     itemKey=tostring(selSuit),
     badge="TIER "..(TIER_ROMAN[selSuit] or selSuit),
     badgeW=84,
     badgeCol=sSpec.accent or TIER_COLORS[selSuit] or emerald,
     meta="SPACESUIT",
     title=sSpec.name,
     stats=statTxt,
     owned=isEq and "EQUIPPED" or (isOwned and "OWNED" or (rawSuit>=5 and "VOID OWNED" or ("Current: MK-"..rawSuit))),
     ownedCol=(isEq or isOwned or rawSuit>=5) and emerald or ice,
     price=(sSpec.price or 0)==0 and "FREE" or (fmtSC(sSpec.price).." SC"),
     priceCol=canAfford and gold or amber,
     btnText=isEq and "EQUIPPED" or (isOwned and "OWNED" or (isNext and string.format("UPGRADE NOW — %s SC",fmtSC(sSpec.price)) or ("LOCKED — NEED TIER "..(selSuit-1)))),
     btnCol=isEq and gold or (isOwned and emerald or (isNext and (canAfford and gold or ivory) or amber)),
     btnBg=isEq and "1d2618" or (isOwned and "0d2f1e" or (isNext and (canAfford and "2b1e0a" or "211818") or "1b1714")),
     btnStroke=isEq and gold or (isOwned and emerald or (isNext and (canAfford and gold or amber) or "685842")),
     onBuy=isNext and function() remote:FireServer("UpgradeSuit") end or nil,
    })
   end

   local totalVal,titanOn=refreshMarket()
   titanBanner.Visible=titanOn
   sellAllMarketBtn.Text=totalVal>0 and string.format("SELL ALL COFFEE & ORE (+%s Space Credits)",fmtSC(totalVal)) or "SELL ALL COFFEE & ORE"
   if titanOn then
    marketScroll.Position=UDim2.fromOffset(28,84)
    marketScroll.Size=UDim2.fromOffset(548,332)
   else
    marketScroll.Position=UDim2.fromOffset(28,52)
    marketScroll.Size=UDim2.fromOffset(548,364)
   end
  end
  ctx.setExtraRefresh(refreshMining)
  setTab(1)
 end

 local function buildParts(ctx)
  local s,remote,catalog=ctx.s,ctx.remote,ctx.catalog
  local buyQty=1
  local activeTier=0 -- 0 = ALL, 1..4 = Tier I..IV
  local refreshParts
  local tierBtns={}
  local tierLabels={"ALL","I","II","III","IV"}
  for i,lbl in ipairs(tierLabels) do
   local tVal=i-1
   local tCol=tVal==0 and ice or TIER_COLORS[tVal]
   local btn=tile(s,32+(i-1)*58,142,54,28,lbl,11,ivory,glass,function()
    activeTier=tVal
    if refreshParts then refreshParts() end
   end,.38,Enum.Font.GothamBold,6)
   btn:SetAttribute("DynamicStyle",true)
   tierBtns[i]={btn=btn,tVal=tVal,col=tCol}
  end
  local countLbl=tile(s,326,142,82,28,"",10,ice,nil,nil,nil,Enum.Font.GothamBold)
  countLbl.TextTruncate=Enum.TextTruncate.AtEnd
  mkQtyToggle(s,412,143,function(q)
   buyQty=q
   if refreshParts then refreshParts() end
  end)

  local cbParts=getCB()
  local allSpecs={}
  if cbParts and cbParts.blocks then
   for _,spec in ipairs(cbParts.blocks) do
    if isStandardBlock(spec) then table.insert(allSpecs,spec) end
   end
   table.sort(allSpecs,function(a,b)
    local ta,tb=getSpecTier(a),getSpecTier(b)
    if ta~=tb then return ta<tb end
    local pa,pb=a.price or 0,b.price or 0
    if pa~=pb then return pa<pb end
    return a.id<b.id
   end)
  end
  local selectedSpec=allSpecs[1]
  local partsScroll=Instance.new("ScrollingFrame",s)
  partsScroll.Position=UDim2.fromOffset(28,176) partsScroll.Size=UDim2.fromOffset(548,258)
  partsScroll.ScrollBarThickness=4 partsScroll.ScrollBarImageColor3=C(ice) partsScroll.ScrollBarImageTransparency=.35
  partsScroll.BackgroundTransparency=1 partsScroll.BorderSizePixel=0
  addScrollPadding(partsScroll,4)
  local listL=Instance.new("UIListLayout",partsScroll)
  listL.SortOrder=Enum.SortOrder.LayoutOrder
  listL.Padding=UDim.new(0,5)
  local inspector=makeInspector(s,32,440,536,174,ice,"091620",getCB)

  local partRows,ptJobs={},{}
  for idx,spec in ipairs(allSpecs) do
   local tNum=getSpecTier(spec)
   local tCol=TIER_COLORS[tNum] or ice
   local acc=spec.accent or tCol
   local btn=tile(partsScroll,0,0,530,54,"",12,ivory,glass,function()
    selectedSpec=spec
    if refreshParts then refreshParts() end
   end,.24,Enum.Font.GothamMedium,8)
   btn:SetAttribute("DynamicStyle",true)
   btn.LayoutOrder=idx
   local rSt=stroke(btn,acc,.52)
   local bar=accent(btn,0,6,3,42,acc,.18)
   local vp=mkThumb(btn,8,5,44,acc)
   table.insert(ptJobs,{vp=vp,blockId=spec.id})
   local nameLbl=tile(btn,60,6,226,22,spec.name,14,ivory,nil,nil,nil,Enum.Font.GothamBold)
   nameLbl.TextXAlignment=Enum.TextXAlignment.Left nameLbl.TextTruncate=Enum.TextTruncate.AtEnd
   local descLbl=tile(btn,60,28,226,18,fmtMass(cbParts,spec).."  •  "..descForBlock(cbParts,spec),10,"a8c2d0",nil,nil,nil,Enum.Font.GothamMedium)
   descLbl.TextXAlignment=Enum.TextXAlignment.Left descLbl.TextTruncate=Enum.TextTruncate.AtEnd
   local tBadge=tile(btn,290,7,48,18,"T"..(TIER_ROMAN[tNum] or tNum),10,tCol,ink,nil,.14,Enum.Font.GothamBold,4)
   stroke(tBadge,tCol,.42)
   local fpTxt,fpCol=footprintBadge(spec,cbParts)
   local fp=tile(btn,290,29,48,18,fpTxt,9,fpCol,ink,nil,.14,Enum.Font.GothamBold,4)
   stroke(fp,fpCol,.42)
   local qtyLbl=tile(btn,344,0,62,54,"x0",12,ice,nil,nil,nil,Enum.Font.GothamBold)
   qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
   local pTxt,pSz=fmtCoinsBtn(spec.price)
   local priceLbl=tile(btn,412,11,108,32,pTxt,pSz,gold,"261d0f",nil,.16,Enum.Font.GothamBold,6)
   priceLbl.TextTruncate=Enum.TextTruncate.AtEnd
   stroke(priceLbl,gold,.36)
   partRows[idx]={row=btn,stroke=rSt,bar=bar,name=nameLbl,qty=qtyLbl,price=priceLbl,spec=spec,tier=tNum,acc=acc}
  end
  ctx.queuePreviews(ptJobs,ctx.bumpGen())

  refreshParts=function()
   local toolTier=math.clamp(math.floor(tonumber(player:GetAttribute("ToolTier")) or 1),1,#catalog.handTools)
   local credits=player:GetAttribute("Credits") or 0
   for _,tb in ipairs(tierBtns) do
    local on=(activeTier==tb.tVal)
    tb.btn.TextColor3=C(on and gold or ivory)
    tb.btn.BackgroundColor3=C(on and hover or glass)
    tb.btn.BackgroundTransparency=on and .10 or .40
    stroke(tb.btn,on and tb.col or ice,on and .16 or .72)
   end
   local shown=0
   for _,entry in ipairs(partRows) do
    local spec=entry.spec
    local vis=(activeTier==0) or (entry.tier==activeTier)
    entry.row.Visible=vis
    if vis then shown+=1 end
    local isSel=selectedSpec and selectedSpec.id==spec.id
    local qty=player:GetAttribute("Stock"..spec.id) or 0
    local locked=spec.requiresTool~=nil and toolTier<spec.requiresTool
    local cost=(spec.price or 0)*buyQty
    entry.row.BackgroundColor3=C(isSel and hover or glass)
    entry.row.BackgroundTransparency=isSel and .08 or .24
    entry.stroke.Color=C(isSel and gold or entry.acc)
    entry.stroke.Transparency=isSel and .10 or .54
    entry.qty.Text="x"..qty
    entry.qty.TextColor3=C(qty>0 and emerald or ice)
    if locked then
     entry.bar.BackgroundColor3=C(amber)
     entry.name.TextColor3=C("a8b4c0")
     entry.price.Text="NEED T"..spec.requiresTool
     entry.price.TextSize=10
     entry.price.TextColor3=C(amber)
    else
     entry.bar.BackgroundColor3=C(isSel and gold or entry.acc)
     entry.name.TextColor3=C(isSel and gold or ivory)
     local pTxt,pSz=fmtCoinsBtn(cost)
     entry.price.Text=pTxt
     entry.price.TextSize=pSz
     entry.price.TextColor3=C(credits>=cost and gold or "b8a48c")
    end
   end
   partsScroll.CanvasSize=UDim2.fromOffset(0,shown*59+10)
   countLbl.Text=shown.." PARTS"
   if selectedSpec then
    local sp=selectedSpec
    local tNum=getSpecTier(sp)
    local tCol=TIER_COLORS[tNum] or ice
    local fpTxt=footprintBadge(sp,cbParts)
    local owned=player:GetAttribute("Stock"..sp.id) or 0
    local locked=sp.requiresTool~=nil and toolTier<sp.requiresTool
    local cost=(sp.price or 0)*buyQty
    local canBuy=(not locked) and credits>=cost
    inspector.setData({
     previewKey="block:"..sp.id,
     blockId=sp.id,
     badge="TIER "..(TIER_ROMAN[tNum] or tNum),
     badgeW=84,
     badgeCol=tCol,
     meta="#"..sp.id.."  •  "..fpTxt.."  •  "..fmtMass(cbParts,sp),
     title=sp.name,
     stats=statsTextForBlock(cbParts,sp),
     owned="Owned: x"..owned,
     ownedCol=owned>0 and emerald or ice,
     price=fmtSC(cost).." SC",
     priceCol=canBuy and gold or amber,
     btnText=locked and ("LOCKED — NEED TIER "..sp.requiresTool.." TOOL") or string.format("BUY NOW (×%d) — %s SC",buyQty,fmtSC(cost)),
     btnCol=locked and amber or (canBuy and emerald or ivory),
     btnBg=locked and "221810" or (canBuy and "0d2f1e" or "1b1718"),
     btnStroke=locked and amber or (canBuy and emerald or amber),
     onBuy=(not locked) and function() buyBlockQty(remote,sp.id,buyQty) end or nil,
    })
   else
    inspector.setData({
     badge="PARTS SHOP",
     badgeCol=ice,
     title="No parts loaded",
     stats="Tier I–IV ship parts catalog unavailable.",
     btnText="UNAVAILABLE",
     onBuy=nil,
    })
   end
  end
  ctx.setExtraRefresh(refreshParts)
  refreshParts()
 end

 function tablet.open(key,data)
  if session or player:GetAttribute("Editing") then return end
  local landing=key=="Call"
  local lift=key=="Floors"
  local dock=key=="Bays"
  if dock and not shipyard then return end
  local part=lift and workspace:FindFirstChild("AsterLiftPad",true) or data
  if typeof(part)~="Instance" or not part:IsA("BasePart") then return end
  mount(part,lift or landing)
  hideForeignGuis(part)
  local cam=workspace.CurrentCamera
  local g,s=surface(part,lift or landing,true,function() tablet.close(false) end)
  local state={part=part,gui=g,lift=lift,start=cam.CFrame,focus=cam.Focus,fov=cam.FieldOfView,
   kind=cam.CameraType,mode=player.CameraMode,icon=input.MouseIconEnabled,behavior=input.MouseBehavior,t=0}
  session=state
  hideAllPlayersLocal()
  idle[part].Enabled=false
  local number=player:GetAttribute("Suite") or "—"
  if landing then
   local n=part:GetAttribute("Landing")
   tile(s,26,125,548,85,string.format("LANDING   %02d",n),34,ivory,nil,nil,nil,Enum.Font.GothamMedium)
   local count=tile(s,40,229,520,173,"",90,ice,nil,nil,nil,Enum.Font.GothamBold)
   local function refresh() count.Text=string.format("CAR   %02d",part.Parent:GetAttribute("Floor") or 1) end
   refresh()
   local link=part.Parent:GetAttributeChangedSignal("Floor"):Connect(refresh)
   g.Destroying:Connect(function() link:Disconnect() end)
   local callBtn=tile(s,35,464,530,151,"CALL LIFT",40,gold,glass,function()
    signal:FireServer("Call",n)
    tablet.close(false)
   end,.28,Enum.Font.GothamBold,2)
   callBtn:SetAttribute("DynamicStyle",true)
   stroke(callBtn,gold,.32)
   accent(callBtn,0,2,2,147,gold,.10)
  elseif key=="Commerce" then
   local remote=game.ReplicatedStorage:WaitForChild("RegisterCitizen")
   local catalog=require(game.ReplicatedStorage.Origins)
   local isMining=part.Name=="MiningTerminal"
   local isFoundry=part.Name=="CapitalFoundry"
   local isArmory=part.Name=="ArmoryTerminal"
   local isOrbEx=part.Name=="OrbitalExchange"
   local isExchange=EXCHANGE_TERMS[part.Name]==true
   local isBMShop=part.Name=="BlackMarketTerminal"
   local isBMFence=part.Name=="BlackMarketFence"
   local isKiosk=KIOSK_TERMS[part.Name]==true
   local compactTop=isMining or isFoundry or isArmory or isOrbEx or isExchange or isBMShop or isBMFence
   local funds,status
   local extraRefresh,onServerMsg
   local previewGen=0
   local ctx={
    s=s,part=part,remote=remote,catalog=catalog,state=state,
    bumpGen=function() previewGen+=1 return previewGen end,
    queuePreviews=makePreviewQueue(function() return previewGen end),
    setExtraRefresh=function(fn) extraRefresh=fn end,
    setOnServerMsg=function(fn) onServerMsg=fn end,
    isAlive=function() return session==state end,
   }
   if isKiosk then
    funds=tile(s,24,92,276,22,"",14,ice,nil,nil,nil,Enum.Font.GothamBold)
    funds.TextXAlignment=Enum.TextXAlignment.Left
   else
    funds=tile(s,18,compactTop and 92 or 100,564,compactTop and 42 or 56,"",compactTop and 19 or 21,ice,nil,nil,nil,Enum.Font.GothamBold)
    status=tile(s,18,622,564,56,"",16,gold,nil,nil,nil,Enum.Font.GothamMedium)
    status.TextTransparency=.12
    status.TextWrapped=true
    if isExchange or isBMFence then
     funds.Visible=false
     status.Visible=false
    end
   end
   local function refresh()
    local coins=math.floor(tonumber(player:GetAttribute("Credits")) or 0)
    local bank=math.floor(tonumber(player:GetAttribute("Bank")) or 0)
    if isKiosk then
     funds.Text=string.format("Space Credits: %d",coins)
    else
     funds.Text=string.format("Space Credits: %d   •   Bank: %d",coins,bank)
    end
    if extraRefresh then extraRefresh() end
   end
   local refreshPending=false
   local function scheduleRefresh()
    if refreshPending then return end
    refreshPending=true
    task.defer(function()
     refreshPending=false
     if session==state then refresh() end
    end)
   end
   local message=remote.OnClientEvent:Connect(function(msg)
    if status then status.Text=msg end
    if onServerMsg then onServerMsg(msg) end
   end)
   local attr=player.AttributeChanged:Connect(scheduleRefresh)
   g.Destroying:Connect(function() previewGen+=1 message:Disconnect() attr:Disconnect() end)

   if part.Name=="BankTerminal" then
    buildBank(ctx)
   elseif isFoundry then
    buildFoundry(ctx)
   elseif isArmory then
    buildArmory(ctx)
   elseif isOrbEx then
    buildOrbital(ctx)
   elseif isExchange then
    buildExchange(ctx)
   elseif isBMShop then
    buildBlackMarketShop(ctx)
   elseif isBMFence then
    buildBlackMarketFence(ctx)
   elseif isKiosk then
    buildKiosk(ctx)
   elseif isMining then
    buildMining(ctx)
   else
    buildParts(ctx)
   end
   refresh()
   if status then
    status.Text=player:GetAttribute("RegistryOnline") and "Account saved!" or "Offline • session only"
   end
  elseif dock then
   shipyard.panel(s,part,tile,tablet,signal)
  else
   tile(s,20,100,560,64,lift and string.format("Floor %02d  •  Suite %s",data,number) or "Suite "..number,30,ivory,nil,nil,nil,Enum.Font.GothamBold)
   if lift then
    -- 3 pinned quick-floor buttons at top of the car panel
    local suiteFloor=parseSuiteFloor(number,roof)
    local lobbyBtn=tile(s,30,174,174,50,"LOBBY (01)",14,data==1 and gold or emerald,data==1 and hover or "0d241b",function()
     pick(1)
    end,.16,Enum.Font.GothamBold,6)
    lobbyBtn:SetAttribute("DynamicStyle",true)
    stroke(lobbyBtn,data==1 and gold or emerald,.28)

    local suiteLbl=suiteFloor and string.format("MY SUITE (%02d)",suiteFloor) or "MY SUITE"
    local suiteBtn=tile(s,213,174,174,50,suiteLbl,14,suiteFloor and (data==suiteFloor and gold or ice) or "7a909c",suiteFloor and (data==suiteFloor and hover or glass) or ink,function()
     if suiteFloor then pick(suiteFloor) end
    end,suiteFloor and .18 or .45,Enum.Font.GothamBold,6)
    suiteBtn:SetAttribute("DynamicStyle",true)
    stroke(suiteBtn,suiteFloor and (data==suiteFloor and gold or ice) or "3a4e5c",suiteFloor and .28 or .68)

    local roofBtn=tile(s,396,174,174,50,string.format("ROOFTOP (%02d)",roof),14,data==roof and gold or sakura,data==roof and hover or "241320",function()
     pick(roof)
    end,.16,Enum.Font.GothamBold,6)
    roofBtn:SetAttribute("DynamicStyle",true)
    stroke(roofBtn,data==roof and gold or sakura,.28)

    local scroll=Instance.new("ScrollingFrame",s)
    scroll.Size=UDim2.fromOffset(550,444) scroll.Position=UDim2.fromOffset(28,236)
    scroll.CanvasSize=UDim2.fromOffset(0,roof*80+10) scroll.ScrollBarThickness=4
    scroll.ScrollBarImageColor3=C(ice) scroll.ScrollBarImageTransparency=.45
    scroll.BackgroundTransparency=1 scroll.BorderSizePixel=0
    addScrollPadding(scroll,4)
    for i=1,roof do
     local n=roof+1-i
     local current=n==data
     local title=n==roof and "Rooftop party" or n==1 and "Lobby & coffee" or "Suites "..n.."01 – "..n.."05"
     local row=tile(scroll,0,(i-1)*80,530,71,string.format("%02d     %s",n,title),26,current and gold or ivory,current and hover or glass,function() pick(n) end,current and .22 or .36,current and Enum.Font.GothamBold or Enum.Font.GothamMedium,4)
     row:SetAttribute("DynamicStyle",true)
     if current then
      stroke(row,gold,.26)
      accent(row,0,2,2,67,gold,.10)
     end
    end
    scroll.CanvasPosition=Vector2.new(0,math.max(0,roof-data-2)*80)
   else
    for i,control in {{"Shaded","PRIVACY SHADES","Open","Closed"},{"Reading","READING LIGHT","Off","On"}} do
     local name=control[1]
     local y=201+(i-1)*226
     tile(s,32,y,536,52,control[2],22,ice,nil,nil,nil,Enum.Font.GothamMedium)
     accent(s,32,y+54,536,1,ice,.72)
     local opts,ticks={},{}
     for j=1,2 do
      local value=j==2
      opts[j]=tile(s,32+(j-1)*274,y+68,262,94,control[2+j],30,ivory,glass,function()
       if session==state and not state.closing then
        signal:FireServer("Room",name,value)
        life.sound(i==1 and "Cloth" or "Cup")
       end
      end,.34,Enum.Font.GothamBold,4)
      opts[j]:SetAttribute("DynamicStyle",true)
      ticks[j]=accent(opts[j],0,2,2,90,ice,.72)
     end
     local function refresh()
      for j,item in opts do
       local chosen=part:GetAttribute(name)==(j==2)
       item.TextColor3=C(chosen and gold or ivory)
       item.Text=(chosen and "●  " or "")..control[2+j]
       stroke(item,chosen and gold or ice,chosen and .24 or .68)
       ticks[j].BackgroundColor3=C(chosen and gold or ice)
       ticks[j].BackgroundTransparency=chosen and .08 or .72
      end
     end
     refresh()
     local link=part:GetAttributeChangedSignal(name):Connect(refresh)
     g.Destroying:Connect(function() link:Disconnect() end)
    end
   end
  end
  local closeBtn=tile(s,32,695,536,76,"CLOSE   •   X / F",24,gold,glass,function() tablet.close(false) end,.28,Enum.Font.GothamBold,4)
  closeBtn:SetAttribute("DynamicStyle",true)
  stroke(closeBtn,gold,.32)
  accent(closeBtn,0,2,2,72,gold,.18)
  prompts.Enabled=false freeze("AsterTerminal")
  cam.CameraType=Enum.CameraType.Scriptable player.CameraMode=Enum.CameraMode.Classic
  input.MouseIconEnabled=true
  run:BindToRenderStep("AsterTerminal",Enum.RenderPriority.Camera.Value+45,function(dt)
   local root=player.Character and player.Character.PrimaryPart
   if not part.Parent or not root or (root.Position-part.Position).Magnitude>15.5 then tablet.close(true) return end
   state.t=math.clamp(state.t+dt*(state.closing and -4.4 or 2.8),0,1)
   if state.closing and state.t==0 then tablet.close(true) return end
   local t=state.t^2*(3-2*state.t)
   local isOrbCam=ORBITAL_TERMS[part.Name]==true
   local normal=(landing or lift) and -part.CFrame.RightVector or (isOrbCam and part.CFrame.LookVector or -part.CFrame.LookVector)
   local center=part.Position+normal*((landing or lift) and part.Size.X or part.Size.Z)*.5
   local faceW=(landing or lift) and part.Size.Z or part.Size.X
   local faceH=part.Size.Y
   local halfV=math.tan(math.rad(24))
   local vpAspect=cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y)
   local halfH=halfV*math.max(.3,vpAspect)
   local d=math.max(2.0,math.max(faceH*.56/halfV,faceW*.56/halfH))
   cam.CFrame=state.start:Lerp(F(center+normal*d,center),t)
   cam.Focus=F(center) cam.FieldOfView=state.fov+(48-state.fov)*t
   input.MouseBehavior=Enum.MouseBehavior.Default
   enforceHiddenPlayers()
   g.AlwaysOnTop=t>.97
  end)
 end
 prompts.PromptTriggered:Connect(function(prompt,who)
  if who and who~=player then return end
  local targetPart=prompt and prompt.Parent
  if targetPart and targetPart:IsA("BasePart") and (targetPart.Name=="MiningTerminal" or targetPart.Name=="PartsTerminal" or targetPart.Name=="BankTerminal" or ORBITAL_TERMS[targetPart.Name] or EXCHANGE_TERMS[targetPart.Name] or KIOSK_TERMS[targetPart.Name] or BM_TERMS[targetPart.Name] or targetPart:GetAttribute("Commerce")~=nil) and not session and canResume() and not player:GetAttribute("Editing") then
   tablet.open("Commerce",targetPart)
  end
 end)
 return tablet
end
