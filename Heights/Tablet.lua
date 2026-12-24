-- Interactive 3:4 glass terminals. SurfaceGui belongs to PlayerGui for pointer input.
local player=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local context=game:GetService("ContextActionService")
local prompts=game:GetService("ProximityPromptService")
local C,F=Color3.fromHex,CFrame.new
local ivory,ice,gold,ink,glass,hover="f5eddf","84f5ed","ffb971","060d14","0b1822","10202e"
local emerald,violet,amber,crimson,sakura="66e896","c6a4ff","ffb971","ff6758","ff9ed2"
local bronze="d2a97e"
local function isTitanBonusActive()
 return player:GetAttribute("TitanLeased")==true or player:GetAttribute("Bay")==17
end
local ORBITAL_TERMS={CapitalFoundry=true,ArmoryTerminal=true,OrbitalExchange=true}
local EXCHANGE_TERMS={CoffeeExchangeTerminal=true,ExchangeRoastTerminal=true}
local KIOSK_TERMS={SelfOrderKiosk=true,VendingTerminal=true,PizzaTablet=true,BurgerTablet=true}
local copper="d2894e"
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
 return #bits>0 and table.concat(bits," • ") or "REFRESH"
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
  local sx,sy,sz=spec.sx or 1,spec.sy or 1,spec.sz or 1
  local mx=math.max(sx,sy,sz)
  if spec.scale=="micro" then return lbl,"7ec8e3" end
  local col=mx>=3 and violet or (mx>=2 and amber or bronze)
  return lbl,col
 end
 if spec.decorSize then return lbl,amber end
 if spec.scale=="micro" then return lbl,"7ec8e3" end
 local sx,sy,sz=spec.sx or 1,spec.sy or 1,spec.sz or 1
 local mx=math.max(sx,sy,sz)
 local col=mx>=3 and violet or (mx>=2 and amber or ice)
 return lbl,col
end
local function fmtGrams(g)
 g=math.max(0,math.floor(tonumber(g) or 0))
 if g>=1000 then
  return string.format("%.2f kg",g/1000)
 end
 return g.." g"
end
local function blockStatLine(spec)
 local bits={"#"..spec.id,"HP "..(spec.hp or 100)}
 if spec.damage then
  table.insert(bits,"DMG "..spec.damage)
  if spec.range then table.insert(bits,"RNG "..spec.range) end
  if spec.cooldown then table.insert(bits,string.format("CD %.2fs",spec.cooldown)) end
 elseif spec.thrust then table.insert(bits,"THRUST "..spec.thrust)
 elseif spec.genRate then table.insert(bits,"GEN "..spec.genRate.."/s")
 elseif spec.energy then table.insert(bits,"CAP "..spec.energy)
 elseif spec.brake then table.insert(bits,"BRAKE "..spec.brake)
 elseif spec.torque then table.insert(bits,"GYRO "..spec.torque)
 elseif spec.shield then table.insert(bits,"SHLD +"..math.floor(spec.shield*100).."%")
 elseif spec.ammo then table.insert(bits,"AMMO +"..spec.ammo)
 elseif spec.cargo then table.insert(bits,"CARGO +"..spec.cargo.." kg")
 elseif spec.o2 then table.insert(bits,"O2 +"..spec.o2)
 elseif spec.fuel then table.insert(bits,"FUEL +"..spec.fuel)
 elseif spec.drillYield then table.insert(bits,"YIELD x"..spec.drillYield)
 elseif spec.batch then table.insert(bits,"BATCH x"..spec.batch)
 elseif spec.role=="gravity" then table.insert(bits,"GRAV GEN")
 elseif spec.role=="airVent" then table.insert(bits,"AIR VENT")
 elseif spec.role=="door" or spec.role=="hangarDoor" then table.insert(bits,"AIRLOCK")
 elseif spec.role=="rampDoor" then table.insert(bits,"DROP RAMP")
 elseif spec.role=="landingGear" then table.insert(bits,"GEAR")
 elseif spec.role=="refinery" then table.insert(bits,"ALLOY LAB")
 elseif spec.role=="radar" then table.insert(bits,"RADAR")
 elseif spec.role=="warp" then table.insert(bits,"JUMP DRIVE")
 elseif spec.role=="pipe" then table.insert(bits,"CONVEYOR")
 elseif spec.isDecor then table.insert(bits,spec.decorSize and (spec.decorSize.." DECOR") or "DECOR")
 elseif spec.role=="decor" then table.insert(bits,"DECOR")
 elseif spec.airtight then table.insert(bits,"AIRTIGHT")
 end
 return table.concat(bits,"  •  ")
end
local function accent(parent,x,y,w,h,col,alpha)
 local bar=Instance.new("Frame")
 bar.Position=UDim2.fromOffset(x,y) bar.Size=UDim2.fromOffset(w,h)
 bar.BorderSizePixel=0 bar.BackgroundColor3=C(col) bar.BackgroundTransparency=alpha or .18
 bar.Parent=parent
 return bar
end
local function stroke(item,col,alpha)
 local st=Instance.new("UIStroke",item)
 st.Color=C(col) st.Thickness=1 st.Transparency=alpha or .72
 st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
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
local function surface(part,lift,active)
 local isOrb=ORBITAL_TERMS[part.Name]==true
 local g=Instance.new("SurfaceGui") g.ResetOnSpawn=false
 g.Name="Aster terminal" g.Adornee=part
 g.Face=lift and Enum.NormalId.Left or (isOrb and Enum.NormalId.Front or Enum.NormalId.Back)
 g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 g.CanvasSize=Vector2.new(600,800) g.LightInfluence=0
 g.Active=active g.MaxDistance=active and 65 or 180 g.ZOffset=.025
 g.Parent=player.PlayerGui
 local screen=tile(g,1,1,598,798,"",12,ice,ink,nil,.28,nil,4)
 stroke(screen,ice,.72)
 accent(screen,2,0,594,2,ice,.24)
 local kioskHeader
 if KIOSK_TERMS[part.Name] then
  local m=getKioskMode(part)
  kioskHeader=m=="Vending" and "CYBER VENDING"
   or m=="Pizza" and "ROAST & SLICE"
   or m=="Burger" and "BREW & BURGER"
   or m=="Decor" and "DECOR KIOSK"
   or "ORDER & CART"
 end
 local rawComm=part:GetAttribute("Commerce")
 local commTitle=(type(rawComm)=="string" and rawComm~="") and rawComm or nil
 local rawDock=part:GetAttribute("Dock")
 local dockTitle=(type(rawDock)=="string" and rawDock~="") and rawDock or nil
 local headerTitle=commTitle or kioskHeader or (part.Name=="CoffeeExchangeTerminal" and "COFFEE SHOP") or (part.Name=="ExchangeRoastTerminal" and "COFFEE SHOP") or (part.Name=="MiningTerminal" and "MINING & COFFEE SHOP" or (dockTitle or (lift and "EAST LIFT" or "HOSPITALITY")))
 tile(screen,32,28,536,42,"A S T E R     /     "..headerTitle,#headerTitle>20 and 16 or 21,gold,nil,nil,nil,Enum.Font.GothamMedium)
 accent(screen,32,87,536,1,ice,.70)
 return g,screen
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
  local inst=game.ReplicatedStorage:FindFirstChild("CapitalBlocks")
  if inst then
   local ok,mod=pcall(require,inst)
   if ok and type(mod)=="table" and type(mod.blocks)=="table" then CB=mod end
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
 local function mount(part,lift)
  if idle[part] then return end
  local g,s=surface(part,lift,false)
  idle[part]=g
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
   update() shaft:GetAttributeChangedSignal("Floor"):Connect(update)
   local callCard=tile(s,44,508,512,138,"F    /    CALL",48,gold,glass,nil,.32,Enum.Font.GothamBold,2)
   stroke(callCard,gold,.72)
   accent(callCard,0,2,2,134,gold,.14)
   local landLabel=tile(s,44,681,512,77,string.format("LANDING     %02d",landing),28,ivory,nil,nil,nil,Enum.Font.GothamMedium)
   landLabel.TextTransparency=.12
   return
  end
  if ORBITAL_TERMS[part.Name] then
   local outerCol,midCol,titleTxt,subTxt,btnTxt=ice,gold,"CAPITAL FOUNDRY","149-BLOCK CATALOG   •   DRILLS, DRIVES & INTERIOR","F   /   OPEN FOUNDRY"
   if part.Name=="ArmoryTerminal" then
    outerCol,midCol,titleTxt,subTxt,btnTxt=crimson,violet,"ARMORY LAB","WEAPONS   •   TURRETS   •   SHIELDS","F   /   OPEN ARMORY"
   elseif part.Name=="OrbitalExchange" then
    outerCol,midCol,titleTxt,subTxt,btnTxt=emerald,gold,"ORBITAL EXCHANGE","+15% WHOLESALE BONUS","F   /   SELL CARGO (+15%)"
   end
   for i=0,2 do
    local sz=216-i*48
    local diamond=tile(s,300-sz/2,286-sz/2,sz,sz,"",1,ice,i==0 and glass or i==1 and ink or glass,nil,i==0 and .52 or i==1 and .74 or .40,nil,0)
    stroke(diamond,i==0 and outerCol or i==1 and midCol or ice,i==0 and .28 or i==1 and .48 or .45)
    diamond.Rotation=45
   end
   tile(s,25,472,550,58,titleTxt,38,ivory,nil,nil,nil,Enum.Font.GothamBold)
   tile(s,25,530,550,38,subTxt,19,outerCol,nil,nil,nil,Enum.Font.GothamMedium)
   local access=tile(s,42,616,516,82,btnTxt,30,gold,glass,nil,.32,Enum.Font.GothamBold,2)
   stroke(access,outerCol,.56)
   accent(access,0,2,2,78,outerCol,.14)
   return
  end
  if EXCHANGE_TERMS[part.Name] then
   local outerCol,midCol=gold,emerald
   local titleTxt="COFFEE SHOP"
   local subTxt="+25% EXTRA COINS!  •  2 EASY STEPS"
   local btnTxt="F   /   OPEN COFFEE SHOP"
   for i=0,2 do
    local sz=216-i*48
    local diamond=tile(s,300-sz/2,286-sz/2,sz,sz,"",1,ice,i==0 and glass or i==1 and ink or glass,nil,i==0 and .52 or i==1 and .74 or .40,nil,0)
    stroke(diamond,i==0 and outerCol or i==1 and midCol or copper,i==0 and .26 or i==1 and .44 or .45)
    diamond.Rotation=45
   end
   tile(s,22,472,556,58,titleTxt,40,ivory,nil,nil,nil,Enum.Font.GothamBold)
   tile(s,22,530,556,38,subTxt,18,emerald,nil,nil,nil,Enum.Font.GothamMedium)
   local access=tile(s,42,616,516,82,btnTxt,29,gold,glass,nil,.28,Enum.Font.GothamBold,2)
   stroke(access,outerCol,.48)
   accent(access,0,2,3,78,emerald,.12)
   return
  end
  if KIOSK_TERMS[part.Name] then
   local mode=getKioskMode(part)
   local outerCol,midCol,titleTxt,subTxt=sakura,ice,"SELF-ORDER KIOSK","1×1 & 2×2 DECOR   •   PIPES   •   CART"
   if mode=="Decor" then
    outerCol,midCol,titleTxt,subTxt=sakura,ice,"DECOR & BUILD KIOSK","1×1 & 2×2 DECOR   •   PIPES   •   CART"
   elseif mode=="Vending" then
    outerCol,midCol,titleTxt,subTxt=ice,emerald,"CYBER VENDING","COFFEE   •   MED-LATTE   •   BOOSTS"
   elseif mode=="Pizza" then
    outerCol,midCol,titleTxt,subTxt=amber,crimson,"ROAST & SLICE • PIZZA","COFFEE PIZZA   •   ESPRESSO   •   CART"
   elseif mode=="Burger" then
    outerCol,midCol,titleTxt,subTxt=sakura,amber,"BREW & BURGER","MOCHA SMASH   •   COLD BREW   •   CART"
   end
   local badge=tile(s,190,118,220,30,"ORDER & CART",13,outerCol,ink,nil,.22,Enum.Font.GothamBold,4)
   stroke(badge,outerCol,.45)
   for i=0,2 do
    local sz=204-i*46
    local diamond=tile(s,300-sz/2,298-sz/2,sz,sz,"",1,ice,i==0 and glass or i==1 and ink or glass,nil,i==0 and .52 or i==1 and .74 or .40,nil,0)
    stroke(diamond,i==0 and outerCol or i==1 and midCol or ice,i==0 and .26 or i==1 and .48 or .45)
    diamond.Rotation=45
   end
   tile(s,22,468,556,56,titleTxt,#titleTxt>18 and 31 or 38,ivory,nil,nil,nil,Enum.Font.GothamBold)
   tile(s,22,526,556,36,subTxt,18,outerCol,nil,nil,nil,Enum.Font.GothamMedium)
   local access=tile(s,42,610,516,84,"F   /   TAP TO ORDER",30,gold,glass,nil,.28,Enum.Font.GothamBold,4)
   stroke(access,outerCol,.48)
   accent(access,0,2,3,80,outerCol,.12)
   return
  end
  if part.Name=="MiningTerminal" then
   for i=0,2 do
    local sz=210-i*48
    local diamond=tile(s,300-sz/2,286-sz/2,sz,sz,"",1,ice,i==0 and glass or i==1 and ink or glass,nil,i==0 and .52 or i==1 and .74 or .40,nil,0)
    stroke(diamond,i==0 and gold or i==1 and emerald or ice,i==0 and .32 or i==1 and .52 or .45)
    diamond.Rotation=45
   end
   tile(s,25,472,550,58,"MINING & COFFEE",40,ivory,nil,nil,nil,Enum.Font.GothamBold)
   tile(s,25,530,550,38,"TOOLS   •   PARTS   •   MARKET",20,ice,nil,nil,nil,Enum.Font.GothamMedium)
   local access=tile(s,42,616,516,82,"F   /   OPEN SHOP",32,gold,glass,nil,.32,Enum.Font.GothamBold,2)
   stroke(access,gold,.68)
   accent(access,0,2,2,78,gold,.14)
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
  tile(s,30,302,540,160,lift and "↑   ↓" or part.Name:match("%d+$"),110,ice,nil,nil,nil,Enum.Font.GothamBold)
  local promptCard=tile(s,50,611,500,91,lift and "F   /   SELECT FLOOR" or "F   /   ROOM CONTROLS",28,gold,glass,nil,.32,Enum.Font.GothamBold,2)
  stroke(promptCard,gold,.72)
  accent(promptCard,0,2,2,87,gold,.14)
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
  bays.DescendantAdded:Connect(check) for _,p in bays:GetDescendants() do check(p) end
 end)
 local function isTerminalPart(p)
  if not p:IsA("BasePart") then return false end
  return p:GetAttribute("Commerce")~=nil or KIOSK_TERMS[p.Name]==true or ORBITAL_TERMS[p.Name]==true or EXCHANGE_TERMS[p.Name]==true or p.Name=="MiningTerminal" or p.Name=="PartsTerminal" or p.Name=="BankTerminal"
 end
 local function watchContainer(container)
  if not container then return end
  local function check(p)
   if isTerminalPart(p) then mount(p,false) end
  end
  container.DescendantAdded:Connect(function(p) task.defer(check,p) end)
  for _,p in container:GetDescendants() do check(p) end
 end
 task.spawn(function()
  local map=workspace:WaitForChild("Map",30)
  if not map then return end
  for _,name in ipairs({"Exchange","Aster Valley","Aster Hotel"}) do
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
 function tablet.active() return session~=nil end
 function tablet.close(immediate)
  local s=session
  if not s then return end
  if not immediate then s.closing=true return end
  session=nil run:UnbindFromRenderStep("AsterTerminal")
  s.gui:Destroy()
  if idle[s.part] then idle[s.part].Enabled=true end
  context:UnbindAction("AsterTerminal")
  local cam=workspace.CurrentCamera
  cam.CFrame=s.start cam.Focus=s.focus cam.FieldOfView=s.fov
  cam.CameraType=s.kind player.CameraMode=s.mode
  input.MouseIconEnabled=s.icon input.MouseBehavior=s.behavior
  prompts.Enabled=canResume()
 end
 local function pick(n)
  if not session or session.closing or not session.lift or n>roof then return end
  signal:FireServer("Lift",n) tablet.close(false)
 end
 function tablet.key(k)
  if k==Enum.KeyCode.X or k==Enum.KeyCode.ButtonB then tablet.close(false) return end
  local n=table.find({"One","Two","Three","Four","Five","Six","Seven","Eight","Nine"},k.Name)
  if n then pick(n) end
 end
 function tablet.open(key,data)
  if session then return end
  local landing=key=="Call"
  local lift=key=="Floors"
  local dock=key=="Bays"
  if dock and not shipyard then return end
  local part=lift and workspace:FindFirstChild("AsterLiftPad",true) or data
  if typeof(part)~="Instance" or not part:IsA("BasePart") then return end
  mount(part,lift or landing)
  local cam=workspace.CurrentCamera
  local g,s=surface(part,lift or landing,true)
  local state={part=part,gui=g,lift=lift,start=cam.CFrame,focus=cam.Focus,fov=cam.FieldOfView,
   kind=cam.CameraType,mode=player.CameraMode,icon=input.MouseIconEnabled,behavior=input.MouseBehavior,t=0}
  session=state
  idle[part].Enabled=false
  local number=player:GetAttribute("Suite") or "—"
  if landing then
   local n=part:GetAttribute("Landing")
   tile(s,26,125,548,85,string.format("LANDING   %02d",n),34,ivory,nil,nil,nil,Enum.Font.GothamMedium)
   local count=tile(s,40,229,520,173,"",90,ice,nil,nil,nil,Enum.Font.GothamBold)
   local function refresh() count.Text=string.format("CAR   %02d",part.Parent:GetAttribute("Floor") or 1) end
   refresh()
   local link=part.Parent:GetAttributeChangedSignal("Floor"):Connect(refresh)
   g.Destroying:Connect(function()link:Disconnect()end)
   local callBtn=tile(s,35,464,530,151,"CALL ELEVATOR",38,gold,glass,function()
    signal:FireServer("Call",n)
    tablet.close(false)
   end,.28,Enum.Font.GothamBold,2)
   local st=callBtn:FindFirstChildOfClass("UIStroke") if st then st.Color=C(gold) end
   accent(callBtn,0,2,2,147,gold,.10)
  elseif key=="Commerce" then
   local remote=game.ReplicatedStorage:WaitForChild("RegisterCitizen")
   local catalog=require(game.ReplicatedStorage.Origins)
   local isMining=part.Name=="MiningTerminal"
   local isFoundry=part.Name=="CapitalFoundry"
   local isArmory=part.Name=="ArmoryTerminal"
   local isOrbEx=part.Name=="OrbitalExchange"
   local isExchange=EXCHANGE_TERMS[part.Name]==true
   local isKiosk=KIOSK_TERMS[part.Name]==true
   local compactTop=isMining or isFoundry or isArmory or isOrbEx or isExchange
   local funds,status
   local extraRefresh
   local onServerMsg
   local previewGen=0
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
   local function queuePreviews(jobs,myGen)
    if #jobs==0 then return end
    task.spawn(function()
     for i,job in ipairs(jobs) do
      if previewGen~=myGen then return end
      local vp=job.vp
      if vp and vp.Parent then
       local cbNow=getCB()
       if cbNow then
        if job.blockId and cbNow.renderPreview then
         pcall(cbNow.renderPreview,vp,job.blockId)
        elseif job.itemType and cbNow.renderItemPreview then
         pcall(cbNow.renderItemPreview,vp,job.itemType,job.itemKey)
        end
       end
      end
      if i%6==0 then task.wait() end
     end
    end)
   end
   local function descForBlock(cbRef,spec)
    if cbRef and cbRef.friendlyDesc and spec then return cbRef.friendlyDesc(spec.id) end
    return (spec and spec.desc) or blockStatLine(spec)
   end
   if isKiosk then
    funds=tile(s,24,92,276,22,"",14,ice,nil,nil,nil,Enum.Font.GothamBold)
    funds.TextXAlignment=Enum.TextXAlignment.Left
   else
    funds=tile(s,18,compactTop and 94 or 103,564,compactTop and 44 or 60,"",compactTop and 20 or 22,ice,nil,nil,nil,Enum.Font.GothamBold)
    status=tile(s,18,622,564,56,"",17,gold,nil,nil,nil,Enum.Font.GothamMedium)
    status.TextTransparency=.12
    status.TextWrapped=true
    if isExchange then
     funds.Visible=false
     status.Visible=false
    end
   end
   local function refresh()
    if isKiosk then
     funds.Text=string.format("Credits: %d SC",player:GetAttribute("Credits") or 0)
    else
     funds.Text=string.format("WALLET  %d SC     /     BANK  %d SC",player:GetAttribute("Credits") or 0,player:GetAttribute("Bank") or 0)
    end
    if extraRefresh then extraRefresh() end
   end
   refresh()
   local message=remote.OnClientEvent:Connect(function(msg)
    if status then status.Text=msg end
    if onServerMsg then onServerMsg(msg) end
   end)
   local attr=player.AttributeChanged:Connect(refresh)
   g.Destroying:Connect(function()previewGen+=1 message:Disconnect() attr:Disconnect()end)
   local function buildMarketRows(parent,px,py,pw,ph,mult,bonusPct)
    local isBonus=bonusPct>0
    local titanMult=(catalog.titanYard and catalog.titanYard.marketBonus) or 1.25
    local titanPct=math.floor((titanMult-1)*100+0.5)
    local scroll=Instance.new("ScrollingFrame",parent)
    scroll.Position=UDim2.fromOffset(px,py) scroll.Size=UDim2.fromOffset(pw,ph)
    scroll.ScrollBarThickness=4 scroll.ScrollBarImageColor3=C(isBonus and emerald or ice) scroll.ScrollBarImageTransparency=.35
    scroll.BackgroundTransparency=1 scroll.BorderSizePixel=0
    local curY=0
    local function sectionHeader(label,col)
     local hdr=tile(scroll,4,curY,530,22,label,11,col,nil,nil,nil,Enum.Font.GothamBold)
     hdr.TextXAlignment=Enum.TextXAlignment.Left
     accent(scroll,4,curY+21,530,1,col,.52)
     curY+=26
    end
    local FRIENDLY_COMM={
     Ore="Space Ore",
     Coffee="Raw Coffee",
     RoastedCoffee="Roasted Coffee",
     GroundCoffee="Ground Espresso",
     InfusedCoffee="Super Coffee",
     RefinedAlloy="Metal Bars",
    }
    local rows={}
    local mJobs={}
    sectionHeader("SPACE ORE & COFFEE  •  EASY SELL",isBonus and emerald or ice)
    for _,comm in ipairs(catalog.commodities or {}) do
     local row=tile(scroll,4,curY,530,62,"",12,ivory,glass,nil,isBonus and .22 or .26,Enum.Font.GothamMedium,8)
     stroke(row,comm.color or ice,.55)
     accent(row,0,6,3,50,comm.color,.12)
     local vp=mkThumb(row,10,6,50,comm.color)
     table.insert(mJobs,{vp=vp,itemType="commodity",itemKey=comm.key})
     local friendlyName=FRIENDLY_COMM[comm.key] or comm.name
     local nameLbl=tile(row,68,8,242,24,friendlyName,16,ivory,nil,nil,nil,Enum.Font.GothamBold)
     nameLbl.TextXAlignment=Enum.TextXAlignment.Left nameLbl.TextTruncate=Enum.TextTruncate.AtEnd
     local subLbl=tile(row,68,34,242,21,"",12,isBonus and emerald or comm.color,nil,nil,nil,Enum.Font.GothamMedium)
     subLbl.TextXAlignment=Enum.TextXAlignment.Left subLbl.TextTruncate=Enum.TextTruncate.AtEnd
     local s1=tile(row,316,12,94,38,"SELL 1",12,ice,ink,function()remote:FireServer("Sell",comm.key,1)end,isBonus and .18 or .22,Enum.Font.GothamBold,6)
     local sAll=tile(row,418,12,100,38,"SELL ALL",12,emerald,"0f3020",function()remote:FireServer("Sell",comm.key,"All")end,.14,Enum.Font.GothamBold,6)
     table.insert(rows,{item=comm,isGrade=false,sub=subLbl,s1=s1,sAll=sAll})
     curY+=68
    end
    local grades=catalog.coffeeGrades
    if type(grades)=="table" and #grades>0 then
     curY+=4
     sectionHeader("PLANET COFFEE BEANS  •  NOVA-9 & JAVA-7",amber)
     for _,grade in ipairs(grades) do
      local row=tile(scroll,4,curY,530,62,"",12,ivory,glass,nil,isBonus and .22 or .26,Enum.Font.GothamMedium,8)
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
      local sAll=tile(row,418,12,100,38,"SELL ALL",12,emerald,"0f3020",function()remote:FireServer("Sell",grade.key,"All")end,.14,Enum.Font.GothamBold,6)
      table.insert(rows,{item=grade,isGrade=true,sub=subLbl,s1=s1,sAll=sAll})
      curY+=68
     end
    end
    scroll.CanvasSize=UDim2.fromOffset(0,curY+4)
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
       local origin=it.origin and ("  •  "..it.origin) or ""
       entry.sub.Text=string.format("%d SC/kg%s%s  •  %s",unitPrice,tag,origin,fmtGrams(have))
       entry.sub.TextColor3=C(titanOn and gold or (isBonus and emerald or it.color))
       entry.s1.TextTransparency=have>=100 and 0 or .55
       entry.sAll.TextTransparency=have>0 and 0 or .55
      else
       local unitPrice=isBonus and math.ceil(it.sell*mult) or it.sell
       if titanOn then unitPrice=math.ceil(unitPrice*titanMult) end
       local rowVal=isBonus and math.ceil(have*it.sell*mult) or (have*it.sell)
       if titanOn then rowVal=math.ceil(rowVal*titanMult) end
       totalVal+=rowVal
       entry.sub.Text=string.format("%d SC/%s%s  •  OWNED: %d %s",unitPrice,it.unit,tag,have,it.unit)
       entry.sub.TextColor3=C(titanOn and gold or (isBonus and emerald or it.color))
       entry.s1.TextTransparency=have>0 and 0 or .55
       entry.sAll.TextTransparency=have>0 and 0 or .55
      end
     end
     return totalVal,titanOn
    end,scroll,mJobs
   end
   if part.Name=="BankTerminal" then
    for j,action in {"Deposit","Withdraw"} do
     local bx=32+(j-1)*277
     tile(s,bx,167,259,46,j==1 and "PUT COINS IN" or "TAKE COINS OUT",22,j==1 and emerald or gold,nil,nil,nil,Enum.Font.GothamBold)
     accent(s,bx,215,259,2,j==1 and emerald or gold,.55)
     for i,amount in {10,100,1000,"All"} do
      local lbl=(amount=="All") and "ALL COINS" or (tostring(amount).." COINS")
      local btn=tile(s,bx,224+(i-1)*96,259,80,lbl,24,ivory,j==1 and "0d241b" or "261d0f",function()remote:FireServer(action,amount)end,.18,Enum.Font.GothamBold,10)
      local st=btn:FindFirstChildOfClass("UIStroke")
      if st then st.Color=C(j==1 and emerald or gold) st.Transparency=.34 end
      accent(btn,0,8,4,64,j==1 and emerald or gold,.12)
     end
    end
   elseif isFoundry then
    local cb=getCB()
    if not cb then
     tile(s,32,260,536,120,"CapitalBlocks catalog unavailable.",22,amber,glass,nil,.34,Enum.Font.GothamBold,2)
    else
     local tabs={}
     local byTab={}
     for _,cat in ipairs(cb.categories) do
      table.insert(tabs,cat)
      byTab[cat.id]={}
     end
     table.insert(tabs,{id="__PIPES",label="CONVEYOR PIPES",short="PIPES",color=amber,isPipeTab=true})
     table.insert(tabs,{id="__DECOR",label="DECOR 1×1 & 2×2",short="DECOR",color=sakura,isDecorTab=true})
     table.insert(tabs,{id="__STORAGE",label="STORAGE & CARGO",short="STORAGE",color=bronze,isStorageTab=true})
     byTab["__PIPES"]={}
     byTab["__DECOR"]={}
     byTab["__STORAGE"]={}
     for _,spec in ipairs(cb.blocks) do
      if byTab[spec.cat] then table.insert(byTab[spec.cat],spec) end
      if spec.isPipe==true then table.insert(byTab["__PIPES"],spec) end
      if spec.isDecor==true then table.insert(byTab["__DECOR"],spec) end
      if spec.isStorage==true or spec.role=="cargo" then table.insert(byTab["__STORAGE"],spec) end
     end
     local catBtns,catBars,catPages,catJobs,blockRows={},{},{},{},{}
     local subBar=tile(s,32,232,536,24,"",12,ice,nil,nil,nil,Enum.Font.GothamBold)
     subBar.TextXAlignment=Enum.TextXAlignment.Left
     local function setCat(idx)
      previewGen+=1
      local myGen=previewGen
      local cat=tabs[idx]
      subBar.Text=string.format("%s   •   %d BLOCKS   •   TAP TO BUY!",cat.label,#(byTab[cat.id] or {}))
      subBar.TextColor3=C(cat.color or ice)
      for i=1,#tabs do
       local on=i==idx
       catPages[i].Visible=on
       local cCol=tabs[i].color or ice
       catBtns[i].TextColor3=C(on and gold or ivory)
       catBtns[i].BackgroundColor3=C(on and hover or glass)
       catBtns[i].BackgroundTransparency=on and .14 or .42
       local st=catBtns[i]:FindFirstChildOfClass("UIStroke")
       if st then st.Color=C(on and cCol or ice) st.Transparency=on and .18 or .74 end
       catBars[i].BackgroundColor3=C(on and cCol or ice)
       catBars[i].BackgroundTransparency=on and .06 or .78
      end
      queuePreviews(catJobs[idx] or {},myGen)
     end
     for i,cat in ipairs(tabs) do
      local cols=6
      local col=(i-1)%cols
      local row=math.floor((i-1)/cols)
      local bx=32+col*90
      local by=144+row*43
      local list=byTab[cat.id] or {}
      local btn=tile(s,bx,by,86,38,string.format("%s·%d",cat.short,#list),10,ivory,glass,function()setCat(i)end,.42,Enum.Font.GothamBold,6)
      catBtns[i]=btn
      catBars[i]=accent(btn,6,34,74,2,cat.color or ice,.78)
      local sc=Instance.new("ScrollingFrame",s)
      sc.Position=UDim2.fromOffset(28,260) sc.Size=UDim2.fromOffset(548,354)
      sc.CanvasSize=UDim2.fromOffset(0,#list*68)
      sc.ScrollBarThickness=4 sc.ScrollBarImageColor3=C(cat.color or ice) sc.ScrollBarImageTransparency=.35
      sc.BackgroundTransparency=1 sc.BorderSizePixel=0
      sc.Visible=false
      catPages[i]=sc
      catJobs[i]={}
      for j,spec in ipairs(list) do
       local acc=spec.accent or cat.color or ice
       local btnRow=tile(sc,4,(j-1)*68,530,62,"",12,ivory,glass,function()remote:FireServer("BuyBlock",spec.id)end,.24,Enum.Font.GothamMedium,8)
       stroke(btnRow,acc,.52)
       local bar=accent(btnRow,0,6,3,50,acc,.16)
       local vp=mkThumb(btnRow,10,6,50,acc)
       table.insert(catJobs[i],{vp=vp,blockId=spec.id})
       local nm=tile(btnRow,68,8,236,23,spec.name,15,ivory,nil,nil,nil,Enum.Font.GothamBold)
       nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
       local stLine=tile(btnRow,68,33,236,20,descForBlock(cb,spec),11,"a8c2d0",nil,nil,nil,Enum.Font.GothamMedium)
       stLine.TextXAlignment=Enum.TextXAlignment.Left stLine.TextTruncate=Enum.TextTruncate.AtEnd
       local fpTxt,fpCol=footprintBadge(spec,cb)
       local fp=tile(btnRow,308,9,58,20,fpTxt,10,fpCol,ink,nil,.14,Enum.Font.GothamBold,4)
       stroke(fp,fpCol,.42)
       local lockBadge
       if spec.requiresTool then
        local lw=spec.conveyor==true and 26 or 58
        lockBadge=tile(btnRow,308,33,lw,20,"T"..spec.requiresTool,10,amber,ink,nil,.14,Enum.Font.GothamBold,4)
        stroke(lockBadge,amber,.35)
       end
       if spec.conveyor==true then
        local px=spec.requiresTool and 336 or 308
        local pw=spec.requiresTool and 30 or 58
        local pipeBadge=tile(btnRow,px,33,pw,20,"PIPE",9,amber,ink,nil,.24,Enum.Font.GothamBold,4)
        stroke(pipeBadge,amber,.45)
       end
       local qtyLbl=tile(btnRow,370,0,50,62,"x0",14,ice,nil,nil,nil,Enum.Font.GothamBold)
       qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
       local priceLbl=tile(btnRow,426,13,94,36,spec.price.." SC",13,gold,"261d0f",nil,.16,Enum.Font.GothamBold,6)
       stroke(priceLbl,gold,.36)
       table.insert(blockRows,{spec=spec,bar=bar,name=nm,qty=qtyLbl,price=priceLbl,lock=lockBadge,acc=acc})
      end
     end
     extraRefresh=function()
      local tier=math.clamp(math.floor(tonumber(player:GetAttribute("ToolTier")) or 1),1,#catalog.handTools)
      local credits=player:GetAttribute("Credits") or 0
      for _,entry in ipairs(blockRows) do
       local spec=entry.spec
       local qty=player:GetAttribute("Stock"..spec.id) or 0
       local locked=spec.requiresTool~=nil and tier<spec.requiresTool
       entry.qty.Text="x"..qty
       entry.qty.TextColor3=C(qty>0 and emerald or ice)
       if entry.lock then entry.lock.Visible=locked end
       if locked then
        entry.bar.BackgroundColor3=C(amber)
        entry.name.TextColor3=C("a8b4c0")
        entry.price.Text="NEED T"..spec.requiresTool
        entry.price.TextColor3=C(amber)
       else
        entry.bar.BackgroundColor3=C(entry.acc)
        entry.name.TextColor3=C(ivory)
        entry.price.Text=spec.price.." SC"
        entry.price.TextColor3=C(credits>=spec.price and gold or "b8a48c")
       end
      end
     end
     extraRefresh()
     setCat(1)
    end
   elseif isArmory then
    local cb=getCB()
    local banner=tile(s,32,144,536,34,"COMBAT ARSENAL   •   WEAPONS, TURRETS & SHIELDS",14,crimson,glass,nil,.28,Enum.Font.GothamBold,2)
    stroke(banner,crimson,.42)
    accent(banner,0,2,3,30,crimson,.10)
    if not cb then
     tile(s,32,260,536,120,"CapitalBlocks catalog unavailable.",22,amber,glass,nil,.34,Enum.Font.GothamBold,2)
    else
     local list={}
     for _,spec in ipairs(cb.blocks) do
      if spec.cat=="Weapons" or spec.role=="shield" then
       table.insert(list,spec)
      end
     end
     table.sort(list,function(a,b) return a.id<b.id end)
     local sc=Instance.new("ScrollingFrame",s)
     sc.Position=UDim2.fromOffset(28,186) sc.Size=UDim2.fromOffset(548,426)
     sc.CanvasSize=UDim2.fromOffset(0,#list*74)
     sc.ScrollBarThickness=4 sc.ScrollBarImageColor3=C(crimson) sc.ScrollBarImageTransparency=.35
     sc.BackgroundTransparency=1 sc.BorderSizePixel=0
     local armRows,armJobs={},{}
     for i,spec in ipairs(list) do
      local acc=spec.accent or crimson
      local roleTxt=spec.role=="turret" and "TURRET" or (spec.role=="weapon" and "FIXED" or (spec.role=="shield" and "SHIELD" or (spec.role=="ammo" and "AMMO" or "RADAR")))
      local row=tile(sc,4,(i-1)*74,530,66,"",12,ivory,glass,function()remote:FireServer("BuyBlock",spec.id)end,.24,Enum.Font.GothamMedium,8)
      stroke(row,acc,.52)
      local bar=accent(row,0,6,3,54,acc,.16)
      local vp=mkThumb(row,10,7,52,acc)
      table.insert(armJobs,{vp=vp,blockId=spec.id})
      local nm=tile(row,70,9,232,25,spec.name,16,ivory,nil,nil,nil,Enum.Font.GothamBold)
      nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
      local stLine=tile(row,70,36,232,21,descForBlock(cb,spec),11,"b8ccd8",nil,nil,nil,Enum.Font.GothamMedium)
      stLine.TextXAlignment=Enum.TextXAlignment.Left stLine.TextTruncate=Enum.TextTruncate.AtEnd
      local fpTxt,fpCol=footprintBadge(spec)
      local fp=tile(row,306,10,56,21,fpTxt,10,fpCol,ink,nil,.14,Enum.Font.GothamBold,4)
      stroke(fp,fpCol,.42)
      local rb=tile(row,306,35,56,21,roleTxt,10,acc,ink,nil,.16,Enum.Font.GothamBold,4)
      stroke(rb,acc,.42)
      local qtyLbl=tile(row,366,0,50,66,"x0",15,ice,nil,nil,nil,Enum.Font.GothamBold)
      qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
      local priceLbl=tile(row,422,15,98,36,spec.price.." SC",13,gold,"261d0f",nil,.16,Enum.Font.GothamBold,6)
      stroke(priceLbl,gold,.36)
      table.insert(armRows,{spec=spec,bar=bar,name=nm,qty=qtyLbl,price=priceLbl,acc=acc})
     end
     previewGen+=1
     queuePreviews(armJobs,previewGen)
     extraRefresh=function()
      local credits=player:GetAttribute("Credits") or 0
      for _,entry in ipairs(armRows) do
       local spec=entry.spec
       local qty=player:GetAttribute("Stock"..spec.id) or 0
       entry.qty.Text="x"..qty
       entry.qty.TextColor3=C(qty>0 and emerald or ice)
       entry.price.Text=spec.price.." SC"
       entry.price.TextColor3=C(credits>=spec.price and gold or "b8a48c")
      end
     end
     extraRefresh()
    end
   elseif isOrbEx then
    local bonus=(catalog.station and catalog.station.bonus) or 1.15
    local bonusPct=math.floor((bonus-1)*100+0.5)
    local banner=tile(s,32,144,536,42,"",14,emerald,"0b221a",nil,.22,Enum.Font.GothamBold,2)
    local bannerStroke=stroke(banner,emerald,.28)
    accent(banner,0,2,3,38,gold,.08)
    local bLeft=tile(banner,16,0,340,42,string.format("★  +%d%% ORBITAL WHOLESALE BONUS",bonusPct),15,emerald,nil,nil,nil,Enum.Font.GothamBold)
    bLeft.TextXAlignment=Enum.TextXAlignment.Left
    local titanBadge=tile(banner,16,22,340,17,"★  +50% TITAN BONUS ACTIVE",11,gold,nil,nil,nil,Enum.Font.GothamBold)
    titanBadge.TextXAlignment=Enum.TextXAlignment.Left
    titanBadge.Visible=false
    local bVal=tile(banner,356,0,164,42,"",14,gold,nil,nil,nil,Enum.Font.GothamBold)
    bVal.TextXAlignment=Enum.TextXAlignment.Right
    local refreshMarket,_,orbJobs=buildMarketRows(s,28,194,548,418,bonus,bonusPct)
    previewGen+=1
    queuePreviews(orbJobs,previewGen)
    extraRefresh=function()
     local totalVal,titanOn=refreshMarket()
     bVal.Text="CARGO: "..totalVal.." SC"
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
    extraRefresh()
   elseif isExchange then
    local exMult=(catalog.coffeeExchange and catalog.coffeeExchange.bonus) or 1.25
    local exPct=math.floor((exMult-1)*100+0.5)
    local titanMult=(catalog.titanYard and catalog.titanYard.marketBonus) or 1.25

    -- Top Header: Cheerful Title + Big Gold Coins Pill
    local exHdr=tile(s,32,96,322,42,"COFFEE SHOP  •  +"..exPct.."% EXTRA COINS!",13,emerald,"0b221a",nil,.14,Enum.Font.GothamBold,8)
    stroke(exHdr,emerald,.28)
    accent(exHdr,0,4,3,34,emerald,.08)

    local coinPill=tile(s,362,96,206,42,"MY COINS: 0",15,gold,"261d0f",nil,.12,Enum.Font.GothamBold,8)
    stroke(coinPill,gold,.26)

    -- Compact 2-Button Quick Bar: Roast/Upgrade + Sell All
    local step1Btn=tile(s,32,146,262,50,"ROAST & UPGRADE BEANS",13,gold,"2b1e0a",function()
     remote:FireServer("RoastExchangeVault","ProcessAll")
    end,.10,Enum.Font.GothamBold,8)
    step1Btn:SetAttribute("DynamicStyle",true)
    local s1St=step1Btn:FindFirstChildOfClass("UIStroke")
    if s1St then s1St.Color=C(gold) s1St.Thickness=1.6 s1St.Transparency=.16 end
    accent(step1Btn,0,6,4,38,gold,.06)

    local step2Btn=tile(s,306,146,262,50,"SELL ALL (+0)",14,emerald,"0a2e1e",function()
     remote:FireServer("SellExchangeVault","All")
    end,.08,Enum.Font.GothamBold,8)
    step2Btn:SetAttribute("DynamicStyle",true)
    local s2St=step2Btn:FindFirstChildOfClass("UIStroke")
    if s2St then s2St.Color=C(emerald) s2St.Thickness=1.8 s2St.Transparency=.12 end
    accent(step2Btn,0,6,4,38,emerald,.04)

    -- Friendly Hint Strip
    local tipLbl=tile(s,32,202,536,20,"Pick ONE coffee below to sell just that one, OR tap SELL ALL!",12,ice,nil,nil,nil,Enum.Font.GothamBold)
    tipLbl.TextTransparency=.08

    -- Scrollable List of ALL 14 Individual Coffee & Ore Cards with 3D Previews & Specific Sell!
    local exScroll=Instance.new("ScrollingFrame",s)
    exScroll.Position=UDim2.fromOffset(28,226) exScroll.Size=UDim2.fromOffset(548,386)
    exScroll.ScrollBarThickness=5 exScroll.ScrollBarImageColor3=C(emerald) exScroll.ScrollBarImageTransparency=.28
    exScroll.BackgroundTransparency=1 exScroll.BorderSizePixel=0
    local exListLayout=Instance.new("UIListLayout",exScroll)
    exListLayout.SortOrder=Enum.SortOrder.LayoutOrder
    exListLayout.Padding=UDim.new(0,6)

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
    }
    local exItems={}
    for _,comm in ipairs(catalog.commodities or {}) do
     table.insert(exItems,{key=comm.key,unit=comm.unit,base=comm.sell,isGrade=false})
    end
    for _,grade in ipairs(catalog.coffeeGrades or {}) do
     table.insert(exItems,{key=grade.key,unit="g",base=grade.sellPerKg,isGrade=true})
    end

    local exCards={}
    local exJobs={}
    for idx,entry in ipairs(exItems) do
     local meta=FRIENDLY_EX[entry.key] or {name=entry.key,origin="SHOP",col=amber}
     local card=Instance.new("Frame",exScroll)
     card.LayoutOrder=100+idx
     card.Size=UDim2.fromOffset(532,64)
     card.BackgroundColor3=C("0d1d29") card.BackgroundTransparency=.14 card.BorderSizePixel=0
     Instance.new("UICorner",card).CornerRadius=UDim.new(0,10)
     local cst=stroke(card,meta.col,.45)
     accent(card,0,8,4,48,meta.col,.10)

     local vp=mkThumb(card,10,7,50,meta.col)
     table.insert(exJobs,{vp=vp,itemType="commodity",itemKey=entry.key})

     local nm=tile(card,68,8,218,23,meta.name,15,ivory,nil,nil,nil,Enum.Font.GothamBold)
     nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd

     local pill=tile(card,290,10,64,18,meta.origin,9,meta.col,ink,nil,.14,Enum.Font.GothamBold,4)
     stroke(pill,meta.col,.38)

     local infoLbl=tile(card,68,35,286,20,"",11,ice,nil,nil,nil,Enum.Font.GothamMedium)
     infoLbl.TextXAlignment=Enum.TextXAlignment.Left infoLbl.TextTruncate=Enum.TextTruncate.AtEnd

     local sellOneBtn=tile(card,362,12,158,40,"SELL (0)",13,emerald,"0f3020",function()
      remote:FireServer("SellExchangeItem",entry.key,"All")
     end,.12,Enum.Font.GothamBold,8)
     sellOneBtn:SetAttribute("DynamicStyle",true)
     local sellSt=sellOneBtn:FindFirstChildOfClass("UIStroke")
     if sellSt then sellSt.Color=C(emerald) sellSt.Transparency=.28 end

     table.insert(exCards,{idx=idx,entry=entry,meta=meta,card=card,stroke=cst,info=infoLbl,btn=sellOneBtn,btnStroke=sellSt})
    end
    exScroll.CanvasSize=UDim2.fromOffset(0,#exItems*70+6)
    previewGen+=1
    queuePreviews(exJobs,previewGen)

    -- Friendly Status Banner (y = 620..680, safely above Close at y = 695)
    local exStatusCard=tile(s,32,620,536,56,"",13,ivory,"081620",nil,.14,Enum.Font.GothamBold,8)
    stroke(exStatusCard,ice,.44)
    accent(exStatusCard,0,8,4,40,ice,.18)
    local exStatusLbl=tile(exStatusCard,16,4,504,48,"Tap ROAST to upgrade beans, or tap SELL on any coffee!",14,gold,nil,nil,nil,Enum.Font.GothamBold)
    exStatusLbl.TextWrapped=true
    exStatusLbl.TextXAlignment=Enum.TextXAlignment.Center
    local customMsgUntil=0

    onServerMsg=function(msg)
     if type(msg)=="string" and msg~="" then
      customMsgUntil=os.clock()+4.5
      exStatusLbl.Text=msg
      exStatusLbl.TextColor3=C(emerald)
     end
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

    extraRefresh=function()
     local coins=math.floor(tonumber(player:GetAttribute("Credits")) or 0)
     coinPill.Text="MY COINS: "..tostring(coins)
     local titanOn=isTitanBonusActive()
     local tMult=titanOn and titanMult or 1
     local totalPayout=0
     local ownedRows=0
     for _,c in ipairs(exCards) do
      local e=c.entry
      local tot=combinedQty(e.key)
      local val=0
      if e.isGrade then
       local unitPrice=linePayout(e.base,tMult)
       if tot>0 then val=linePayout((tot/1000)*e.base,tMult) end
       c.info.Text=tot>0 and string.format("HAVE: %s  •  %d SC/kg",fmtGrams(tot),unitPrice) or string.format("0 g  •  %d SC/kg (+%d%%)",unitPrice,exPct)
      else
       local unitPrice=linePayout(e.base,tMult)
       if tot>0 then val=linePayout(tot*e.base,tMult) end
       c.info.Text=tot>0 and string.format("HAVE: %d %s  •  %d SC/%s",tot,e.unit,unitPrice,e.unit) or string.format("0 %s  •  %d SC/%s (+%d%%)",e.unit,unitPrice,e.unit,exPct)
      end
      totalPayout+=val
      if tot>0 then
       ownedRows+=1
       c.card.LayoutOrder=c.idx
       c.card.BackgroundColor3=C("0e2530")
       c.stroke.Color=C(c.meta.col)
       c.stroke.Transparency=.20
       c.btn.Text=string.format("SELL (+%d)",val)
       c.btn.TextColor3=C(emerald)
       c.btn.BackgroundColor3=C("0f3b26")
       if c.btnStroke then c.btnStroke.Color=C(emerald) c.btnStroke.Transparency=.14 end
      else
       c.card.LayoutOrder=100+c.idx
       c.card.BackgroundColor3=C("0a151e")
       c.stroke.Color=C("384e5e")
       c.stroke.Transparency=.68
       c.info.TextColor3=C("76909e")
       c.btn.Text="NONE"
       c.btn.TextColor3=C("6a8290")
       c.btn.BackgroundColor3=C("0a141c")
       if c.btnStroke then c.btnStroke.Color=C("3a4e5c") c.btnStroke.Transparency=.70 end
      end
      if tot>0 then c.info.TextColor3=C(emerald) end
     end
     step2Btn.Text=totalPayout>0 and string.format("SELL ALL (+%d COINS)",totalPayout) or "NOTHING TO SELL YET"
     if os.clock()>=customMsgUntil then
      if ownedRows>0 then
       exStatusLbl.Text=string.format("You have %d item%s ready! Sell ONE below or tap SELL ALL (+%d%% bonus)!",ownedRows,ownedRows==1 and "" or "s",exPct)
       exStatusLbl.TextColor3=C(emerald)
      else
       exStatusLbl.Text="Mine coffee beans on NOVA-9 or JAVA-7, then bring them here for +"..exPct.."% bonus!"
       exStatusLbl.TextColor3=C(ivory)
      end
     end
    end
    extraRefresh()
   elseif isKiosk then
    local mode=getKioskMode(part)
    local isFoodMode=(mode=="Vending" or mode=="Pizza" or mode=="Burger")
    local modeCol=mode=="Vending" and ice or (mode=="Pizza" and amber or (mode=="Burger" and sakura or sakura))
    local subText=mode=="Vending" and "VENDING  •  ADD TO CART"
     or mode=="Pizza" and "ROAST & SLICE  •  ADD TO CART"
     or mode=="Burger" and "BREW & BURGER  •  ADD TO CART"
     or mode=="Decor" and "DECOR KIOSK  •  ADD TO CART"
     or "SELF-ORDER  •  ADD TO CART"
    local modeLbl=tile(s,300,92,276,22,subText,12,modeCol,nil,nil,nil,Enum.Font.GothamMedium)
    modeLbl.TextXAlignment=Enum.TextXAlignment.Right

    local cb=getCB()
    local legacyMaxById,legacyAttrById={},{}
    if catalog.products then
     for _,prod in ipairs(catalog.products) do
      if prod[5] then
       legacyMaxById[prod[5]]=prod[4]
       legacyAttrById[prod[5]]=prod[3]
      end
     end
    end

    local consumables=catalog.consumables or {}
    local consByKey=catalog.consumableByKey or {}
    local function addIfPresent(out,seen,key)
     local it=consByKey[key]
     if it and not seen[key] then seen[key]=true table.insert(out,it) end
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

    local cart={}
    local cartOrder={}
    local pendingOrder=false
    local pendingTotal=0
    local pendingCredits=0
    local tabIdx=1
    local catalogRefs={}

    local catalogScroll=Instance.new("ScrollingFrame",s)
    catalogScroll.Position=UDim2.fromOffset(24,156)
    catalogScroll.Size=UDim2.fromOffset(552,304)
    catalogScroll.ScrollBarThickness=4
    catalogScroll.ScrollBarImageColor3=C(modeCol)
    catalogScroll.ScrollBarImageTransparency=.32
    catalogScroll.BackgroundTransparency=1
    catalogScroll.BorderSizePixel=0
    accent(s,24,152,552,1,ice,.68)
    accent(s,24,464,552,1,emerald,.58)

    local cartTray=tile(s,24,468,552,216,"",12,ivory,ink,nil,.14,Enum.Font.GothamMedium,4)
    stroke(cartTray,emerald,.42)
    accent(cartTray,2,0,548,2,emerald,.24)

    local cartHeader=tile(cartTray,14,6,390,24,"YOUR ORDER CART  (0 items)",13,ivory,nil,nil,nil,Enum.Font.GothamBold)
    cartHeader.TextXAlignment=Enum.TextXAlignment.Left

    local cartMsg=tile(cartTray,12,139,528,19,"",11,gold,nil,nil,nil,Enum.Font.GothamMedium)
    cartMsg.TextTruncate=Enum.TextTruncate.AtEnd
    cartMsg.Text=player:GetAttribute("RegistryOnline") and "Tap  + ADD  above to build your order" or "Offline    /    session only"

    local cartScroll=Instance.new("ScrollingFrame",cartTray)
    cartScroll.Position=UDim2.fromOffset(10,34)
    cartScroll.Size=UDim2.fromOffset(532,102)
    cartScroll.ScrollBarThickness=3
    cartScroll.ScrollBarImageColor3=C(emerald)
    cartScroll.ScrollBarImageTransparency=.35
    cartScroll.BackgroundTransparency=1
    cartScroll.BorderSizePixel=0

    local submitOrder
    local payBtn=tile(cartTray,10,162,532,45,"ADD ITEMS TO ORDER",17,ivory,glass,function()
     if submitOrder then submitOrder() end
    end,.32,Enum.Font.GothamBold,4)
    payBtn:SetAttribute("DynamicStyle",true)
    local payStroke=payBtn:FindFirstChildOfClass("UIStroke")
    if payStroke then payStroke.Color=C(ice) payStroke.Thickness=1.5 end
    local payBar=accent(payBtn,0,3,3,39,emerald,.75)

    local function setCartMsg(txt,col)
     cartMsg.Text=txt
     cartMsg.TextColor3=C(col or gold)
    end

    local function cartTotals()
     local count,total=0,0
     for _,k in ipairs(cartOrder) do
      local e=cart[k]
      if e and e.qty>0 then
       count+=e.qty
       total+=e.price*e.qty
      end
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

    local rebuildCart
    local function updatePayButton()
     local count,total=cartTotals()
     local credits=player:GetAttribute("Credits") or 0
     cartHeader.Text=string.format("YOUR ORDER CART  (%d %s)",count,count==1 and "item" or "items")
     if pendingOrder then
      payBtn.Text="PROCESSING ORDER..."
      payBtn.TextColor3=C(ivory)
      payBtn.BackgroundColor3=C("17322a")
      payBtn.BackgroundTransparency=.18
      if payStroke then payStroke.Color=C(gold) payStroke.Transparency=.22 end
      payBar.BackgroundColor3=C(gold)
      payBar.BackgroundTransparency=.20
     elseif count==0 then
      payBtn.Text="ADD ITEMS TO ORDER"
      payBtn.TextColor3=C("8ca0b0")
      payBtn.BackgroundColor3=C(glass)
      payBtn.BackgroundTransparency=.42
      if payStroke then payStroke.Color=C(ice) payStroke.Transparency=.78 end
      payBar.BackgroundColor3=C(emerald)
      payBar.BackgroundTransparency=.82
     elseif credits<total then
      payBtn.Text=string.format("ACCEPT & PAY  •  %d SC  (NEED %d)",total,total-credits)
      payBtn.TextColor3=C(amber)
      payBtn.BackgroundColor3=C("261b12")
      payBtn.BackgroundTransparency=.26
      if payStroke then payStroke.Color=C(amber) payStroke.Transparency=.34 end
      payBar.BackgroundColor3=C(amber)
      payBar.BackgroundTransparency=.25
     else
      payBtn.Text=string.format("ACCEPT & PAY  •  %d SC",total)
      payBtn.TextColor3=C(emerald)
      payBtn.BackgroundColor3=C("0f3a25")
      payBtn.BackgroundTransparency=.12
      if payStroke then payStroke.Color=C(emerald) payStroke.Transparency=.08 end
      payBar.BackgroundColor3=C(emerald)
      payBar.BackgroundTransparency=.04
     end
    end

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
      if nextQty>rem then
       setCartMsg("Capacity reached for "..itemOrSpec.name,amber)
       return
      end
      if nextQty>99 then
       setCartMsg("Max 99 per order line",amber)
       return
      end
      if not e then
       if #cartOrder>=30 then
        setCartMsg("Cart full (30 distinct items max)",amber)
        return
       end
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
      setCartMsg(string.format("Added %s (×%d)  •  %d SC",e.name,e.qty,e.price*e.qty),emerald)
     elseif e then
      e.qty+=delta
      if e.qty<=0 then
       removeCartKey(k)
       setCartMsg("Removed "..itemOrSpec.name,ice)
      end
     end
     rebuildCart()
    end

    local clearBtn=tile(cartTray,470,5,68,24,"CLEAR",11,crimson,ink,function()
     if pendingOrder or #cartOrder==0 then return end
     cart={}
     cartOrder={}
     setCartMsg("Cart cleared",ice)
     rebuildCart()
    end,.28,Enum.Font.GothamBold,3)
    local clearStroke=clearBtn:FindFirstChildOfClass("UIStroke")
    if clearStroke then clearStroke.Color=C(crimson) clearStroke.Transparency=.52 end

    submitOrder=function()
     if pendingOrder then return end
     local count,total=cartTotals()
     if count==0 then
      setCartMsg("Add items to your cart first",amber)
      return
     end
     local credits=player:GetAttribute("Credits") or 0
     if credits<total then
      setCartMsg(string.format("Insufficient credits (need %d SC)",total),crimson)
      return
     end
     local payload={}
     for _,k in ipairs(cartOrder) do
      local e=cart[k]
      if e and e.qty>0 then
       table.insert(payload,{type=e.type,id=e.id,qty=e.qty})
      end
     end
     if #payload==0 then return end
     pendingOrder=true
     pendingTotal=total
     pendingCredits=credits
     setCartMsg("Submitting order...",gold)
     updatePayButton()
     remote:FireServer("BuyCart",payload)
     task.delay(2.5,function()
      if session==state and pendingOrder then
       pendingOrder=false
       updatePayButton()
      end
     end)
    end

    local function completeOrder(msg)
     cart={}
     cartOrder={}
     pendingOrder=false
     setCartMsg(msg or "Order complete!",emerald)
     if life and type(life.sound)=="function" then pcall(life.sound,"Cup") end
     rebuildCart()
    end

    onServerMsg=function(msg)
     local text=tostring(msg or "")
     local low=string.lower(text)
     if string.find(low,"order complete",1,true) then
      completeOrder(text)
     elseif pendingOrder then
      pendingOrder=false
      setCartMsg(text,crimson)
      updatePayButton()
     else
      setCartMsg(text,gold)
     end
    end

    rebuildCart=function()
     for _,ch in cartScroll:GetChildren() do ch:Destroy() end
     if #cartOrder==0 then
      local emptyLbl=tile(cartScroll,0,28,524,40,"Your cart is empty  —  tap  + ADD  on any item above",13,"7a92a4",nil,nil,nil,Enum.Font.GothamMedium)
      emptyLbl.TextTransparency=.2
      cartScroll.CanvasSize=UDim2.fromOffset(0,0)
     else
      local rowH=32
      local gap=3
      for i,k in ipairs(cartOrder) do
       local e=cart[k]
       if e then
        local ry=(i-1)*(rowH+gap)
        local line=tile(cartScroll,2,ry,520,rowH,"",12,ivory,glass,nil,.30,Enum.Font.GothamMedium,3)
        accent(line,0,2,2,rowH-4,e.type=="item" and emerald or sakura,.22)
        local nm=tile(line,10,0,256,rowH,e.name,13,ivory,nil,nil,nil,Enum.Font.GothamBold)
        nm.TextXAlignment=Enum.TextXAlignment.Left
        nm.TextTruncate=Enum.TextTruncate.AtEnd
        local minusBtn=tile(line,272,4,28,24,"−",15,ivory,ink,function()
         adjustCart(e.type,e.raw,-1)
        end,.22,Enum.Font.GothamBold,3)
        local ms=minusBtn:FindFirstChildOfClass("UIStroke")
        if ms then ms.Color=C(crimson) ms.Transparency=.55 end
        local qLbl=tile(line,303,0,42,rowH,"×"..e.qty,13,ice,nil,nil,nil,Enum.Font.GothamBold)
        local plusBtn=tile(line,348,4,28,24,"+",15,emerald,ink,function()
         adjustCart(e.type,e.raw,1)
        end,.22,Enum.Font.GothamBold,3)
        local ps=plusBtn:FindFirstChildOfClass("UIStroke")
        if ps then ps.Color=C(emerald) ps.Transparency=.45 end
        local subLbl=tile(line,382,0,128,rowH,(e.price*e.qty).." SC",13,gold,nil,nil,nil,Enum.Font.GothamBold)
        subLbl.TextXAlignment=Enum.TextXAlignment.Right
       end
      end
      cartScroll.CanvasSize=UDim2.fromOffset(0,#cartOrder*(rowH+gap)+2)
     end
     updatePayButton()
    end

    local function refreshCatalogState()
     local credits=player:GetAttribute("Credits") or 0
     local tier=math.clamp(math.floor(tonumber(player:GetAttribute("ToolTier")) or 1),1,#catalog.handTools)
     for _,ref in ipairs(catalogRefs) do
      local owned,rem=ownedAndRemaining(ref.kind,ref.raw)
      local locked=ref.kind=="block" and ref.raw.requiresTool~=nil and tier<ref.raw.requiresTool
      ref.qtyLbl.Text="x"..owned
      ref.qtyLbl.TextColor3=C(owned>0 and emerald or ice)
      if locked then
       ref.addBtn.Text="NEED T"..ref.raw.requiresTool
       ref.addBtn.TextColor3=C(amber)
       ref.addBtn.BackgroundColor3=C(ink)
       if ref.addStroke then ref.addStroke.Color=C(amber) ref.addStroke.Transparency=.50 end
      elseif rem<=0 then
       ref.addBtn.Text="MAX"
       ref.addBtn.TextColor3=C("8ca0b0")
       ref.addBtn.BackgroundColor3=C(ink)
       if ref.addStroke then ref.addStroke.Color=C("5a6e7c") ref.addStroke.Transparency=.65 end
      else
       ref.addBtn.Text="+ ADD"
       ref.addBtn.TextColor3=C(credits>=ref.raw.price and emerald or ivory)
       ref.addBtn.BackgroundColor3=C(credits>=ref.raw.price and "0f3020" or ink)
       if ref.addStroke then ref.addStroke.Color=C(credits>=ref.raw.price and emerald or ice) ref.addStroke.Transparency=.36 end
      end
      ref.priceLbl.Text=ref.raw.price.." SC"
      ref.priceLbl.TextColor3=C(credits>=ref.raw.price and gold or "b8a48c")
     end
    end

    local tabBtns,tabBars={},{}
    local function setKioskTab(idx)
     tabIdx=idx
     local tab=kioskTabs[idx]
     for i,t in ipairs(kioskTabs) do
      local on=i==idx
      tabBtns[i].TextColor3=C(on and gold or ivory)
      tabBtns[i].BackgroundColor3=C(on and hover or glass)
      tabBtns[i].BackgroundTransparency=on and .12 or .44
      local st=tabBtns[i]:FindFirstChildOfClass("UIStroke")
      if st then st.Color=C(on and t.color or ice) st.Transparency=on and .16 or .74 end
      tabBars[i].BackgroundColor3=C(on and t.color or ice)
      tabBars[i].BackgroundTransparency=on and .04 or .78
     end
     for _,ch in catalogScroll:GetChildren() do ch:Destroy() end
     catalogRefs={}
     local list=tab.items or {}
     if #list==0 then
      tile(catalogScroll,12,80,520,56,"No items available in this category.",15,"8ca0b0",nil,nil,nil,Enum.Font.GothamMedium)
      catalogScroll.CanvasSize=UDim2.fromOffset(0,0)
      return
     end
     local rowH=62
     local step=68
     local kJobs={}
     for i,raw in ipairs(list) do
      local acc=raw.accent or tab.color or ice
      local row=tile(catalogScroll,2,(i-1)*step,538,rowH,"",12,ivory,glass,nil,.22,Enum.Font.GothamMedium,8)
      stroke(row,acc,.48)
      accent(row,0,6,3,rowH-12,acc,.14)
      local vp=mkThumb(row,10,6,50,acc)
      if tab.kind=="block" then
       table.insert(kJobs,{vp=vp,blockId=raw.id})
      else
       table.insert(kJobs,{vp=vp,itemType="consumable",itemKey=raw.key})
      end
      local nm=tile(row,68,6,232,23,raw.name,15,ivory,nil,nil,nil,Enum.Font.GothamBold)
      nm.TextXAlignment=Enum.TextXAlignment.Left
      nm.TextTruncate=Enum.TextTruncate.AtEnd

      if tab.kind=="block" then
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
       local statTxt=descForBlock(cb,raw)
       local descLbl=tile(row,descX,33,math.max(60,300-descX),19,statTxt,10,"c6d2dc",nil,nil,nil,Enum.Font.GothamMedium)
       descLbl.TextXAlignment=Enum.TextXAlignment.Left
       descLbl.TextTruncate=Enum.TextTruncate.AtEnd
       descLbl.TextTransparency=.16
      else
       local effTxt=itemEffectBadge(raw)
       local badge=tile(row,68,33,120,19,effTxt,10,acc,ink,nil,.14,Enum.Font.GothamBold,4)
       stroke(badge,acc,.42)
       local descLbl=tile(row,192,33,108,19,raw.desc or "",9,"c6d2dc",nil,nil,nil,Enum.Font.GothamMedium)
       descLbl.TextXAlignment=Enum.TextXAlignment.Left
       descLbl.TextTruncate=Enum.TextTruncate.AtEnd
       descLbl.TextTransparency=.18
      end

      local qtyLbl=tile(row,304,8,92,22,"x0",13,ice,nil,nil,nil,Enum.Font.GothamBold)
      qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
      local priceLbl=tile(row,304,31,92,22,raw.price.." SC",13,gold,nil,nil,nil,Enum.Font.GothamBold)
      priceLbl.TextXAlignment=Enum.TextXAlignment.Right

      local addBtn=tile(row,404,13,122,36,"+ ADD",13,emerald,"0f3020",function()
       adjustCart(tab.kind,raw,1)
      end,.14,Enum.Font.GothamBold,6)
      addBtn:SetAttribute("DynamicStyle",true)
      local addStroke=addBtn:FindFirstChildOfClass("UIStroke")
      if addStroke then addStroke.Color=C(emerald) addStroke.Transparency=.32 end

      table.insert(catalogRefs,{kind=tab.kind,raw=raw,qtyLbl=qtyLbl,priceLbl=priceLbl,addBtn=addBtn,addStroke=addStroke})
     end
     catalogScroll.CanvasSize=UDim2.fromOffset(0,#list*step+2)
     catalogScroll.CanvasPosition=Vector2.new(0,0)
     previewGen+=1
     queuePreviews(kJobs,previewGen)
     refreshCatalogState()
    end

    local tabCount=#kioskTabs
    local tabGap=tabCount>=7 and 4 or 5
    local tabW=math.floor((552-(tabCount-1)*tabGap)/tabCount)
    for i,t in ipairs(kioskTabs) do
     local bx=24+(i-1)*(tabW+tabGap)
     local btn=tile(s,bx,118,tabW,30,t.label,tabCount>=7 and 9 or (tabCount>=6 and 10 or 12),ivory,glass,function()
      setKioskTab(i)
     end,.44,Enum.Font.GothamBold,3)
     btn:SetAttribute("DynamicStyle",true)
     tabBtns[i]=btn
     tabBars[i]=accent(btn,4,26,tabW-8,2,t.color or ice,.78)
    end

    extraRefresh=function()
     local credits=player:GetAttribute("Credits") or 0
     if pendingOrder and pendingTotal>0 and credits<=pendingCredits-pendingTotal then
      completeOrder(string.format("Order complete   •   -%d SC",pendingTotal))
      return
     end
     refreshCatalogState()
     updatePayButton()
    end

    setKioskTab(1)
    rebuildCart()
    extraRefresh()
   elseif isMining then
    local tabNames={"TOOLS","SHIP PARTS","SELL MARKET"}
    local tabBtns={}
    local tabBars={}
    local pages={}
    local activeTab=1
    local mTabJobs={{},{},{}}
    local function setTab(idx)
     activeTab=idx
     previewGen+=1
     local myGen=previewGen
     for i=1,3 do
      local on=i==idx
      pages[i].Visible=on
      tabBtns[i].TextColor3=C(on and gold or ivory)
      tabBtns[i].BackgroundColor3=C(on and hover or glass)
      tabBtns[i].BackgroundTransparency=on and .16 or .42
      local st=tabBtns[i]:FindFirstChildOfClass("UIStroke")
      if st then st.Color=C(on and gold or ice) st.Transparency=on and .26 or .74 end
      tabBars[i].BackgroundColor3=C(on and gold or ice)
      tabBars[i].BackgroundTransparency=on and .08 or .78
     end
     queuePreviews(mTabJobs[idx] or {},myGen)
    end
    for i,label in ipairs(tabNames) do
     local bx=32+(i-1)*182
     local btn=tile(s,bx,156,172,46,label,18,ivory,glass,function()setTab(i)end,.42,Enum.Font.GothamBold,6)
     tabBtns[i]=btn
     tabBars[i]=accent(btn,8,42,156,2,ice,.78)
     local page=Instance.new("Frame",s)
     page.Position=UDim2.fromOffset(0,212) page.Size=UDim2.fromOffset(600,396)
     page.BackgroundTransparency=1 page.BorderSizePixel=0
     pages[i]=page
    end

    -- Tab 1: Hand Tools with 3D previews
    local toolCards={}
    for i,tool in ipairs(catalog.handTools) do
     local acc=tool.accent or ice
     local card=tile(pages[1],32,4+(i-1)*78,536,70,"",12,ivory,glass,nil,.24,Enum.Font.GothamMedium,8)
     local cst=stroke(card,acc,.58)
     local cbar=accent(card,0,6,3,58,acc,.18)
     local vp=mkThumb(card,10,8,54,acc)
     table.insert(mTabJobs[1],{vp=vp,itemType="tool",itemKey=tool.style})
     local title=tile(card,72,9,334,25,"T"..i.."  •  "..tool.name,18,ivory,nil,nil,nil,Enum.Font.GothamBold)
     title.TextXAlignment=Enum.TextXAlignment.Left
     local stats=tile(card,72,38,tool.unlocksShipDrill and 202 or 334,22,string.format("Power %d–%d  •  Speed %.2fs",tool.minYield,tool.maxYield,tool.cooldown),12,ivory,nil,nil,nil,Enum.Font.GothamMedium)
     stats.TextXAlignment=Enum.TextXAlignment.Left stats.TextTransparency=.16
     if tool.unlocksShipDrill then
      local badge=tile(card,278,38,128,22,"UNLOCKS SHIP DRILL",10,violet,ink,nil,.14,Enum.Font.GothamBold,4)
      stroke(badge,violet,.42)
     end
     local tag=tile(card,416,18,108,34,"",15,gold,ink,nil,.18,Enum.Font.GothamBold,6)
     local tst=stroke(tag,gold,.48)
     toolCards[i]={card=card,stroke=cst,bar=cbar,title=title,tag=tag,tagStroke=tst,acc=acc,tool=tool}
    end
    local upgradeBtn=tile(pages[1],32,320,536,68,"",17,gold,"2b1e0a",function()
     local cur=math.clamp(math.floor(tonumber(player:GetAttribute("ToolTier")) or 1),1,#catalog.handTools)
     if cur<#catalog.handTools then remote:FireServer("UpgradeTool") end
    end,.16,Enum.Font.GothamBold,8)
    local upgStroke=upgradeBtn:FindFirstChildOfClass("UIStroke")
    local upgBar=accent(upgradeBtn,0,8,4,52,gold,.10)

    -- Tab 2: Ship Parts with 3D previews (all 16 products + new drills 143..147 & drives 148..149)
    local cbParts=getCB()
    local extraSpecs={}
    if cbParts and cbParts.blocks then
     for _,spec in ipairs(cbParts.blocks) do
      if spec.id>=143 and spec.id<=149 then table.insert(extraSpecs,spec) end
     end
     table.sort(extraSpecs,function(a,b) return a.id<b.id end)
    end
    local partsScroll=Instance.new("ScrollingFrame",pages[2])
    partsScroll.Position=UDim2.fromOffset(28,4) partsScroll.Size=UDim2.fromOffset(548,386)
    partsScroll.CanvasSize=UDim2.fromOffset(0,(#catalog.products+#extraSpecs)*68)
    partsScroll.ScrollBarThickness=4 partsScroll.ScrollBarImageColor3=C(ice) partsScroll.ScrollBarImageTransparency=.4
    partsScroll.BackgroundTransparency=1 partsScroll.BorderSizePixel=0
    local partRows={}
    for i,item in ipairs(catalog.products) do
     local spec=cbParts and item[5] and cbParts.get(item[5]) or nil
     local acc=(spec and spec.accent) or ice
     local btn=tile(partsScroll,4,(i-1)*68,530,62,"",14,ivory,glass,function()remote:FireServer("Buy",i)end,.24,Enum.Font.GothamMedium,8)
     stroke(btn,acc,.52)
     local bar=accent(btn,0,6,3,50,acc,.22)
     local vp=mkThumb(btn,10,6,50,acc)
     if item[5] then
      table.insert(mTabJobs[2],{vp=vp,blockId=item[5]})
     elseif item[3]=="Coffee" then
      table.insert(mTabJobs[2],{vp=vp,itemType="commodity",itemKey="Coffee"})
     else
      table.insert(mTabJobs[2],{vp=vp,itemType="bot",itemKey="CompanionBots"})
     end
     local nameLbl=tile(btn,68,8,236,24,item[1],16,ivory,nil,nil,nil,Enum.Font.GothamBold)
     nameLbl.TextXAlignment=Enum.TextXAlignment.Left
     nameLbl.TextTruncate=Enum.TextTruncate.AtEnd
     local descTxt=spec and descForBlock(cbParts,spec) or (item[3]=="Coffee" and "Classic coffee beans!" or "Cute helper droid!")
     local descLbl=tile(btn,68,34,236,20,descTxt,11,"a8c2d0",nil,nil,nil,Enum.Font.GothamMedium)
     descLbl.TextXAlignment=Enum.TextXAlignment.Left descLbl.TextTruncate=Enum.TextTruncate.AtEnd
     if spec then
      local fpTxt,fpCol=footprintBadge(spec,cbParts)
      local fp=tile(btn,308,21,54,20,fpTxt,10,fpCol,ink,nil,.14,Enum.Font.GothamBold,4)
      stroke(fp,fpCol,.42)
     end
     local qtyLbl=tile(btn,366,0,50,62,"x0",14,ice,nil,nil,nil,Enum.Font.GothamBold)
     qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
     local priceLbl=tile(btn,422,13,98,36,item[2].." SC",14,gold,"261d0f",nil,.16,Enum.Font.GothamBold,6)
     stroke(priceLbl,gold,.36)
     partRows[i]={btn=btn,bar=bar,name=nameLbl,qty=qtyLbl,price=priceLbl,item=item}
    end
    for j,spec in ipairs(extraSpecs) do
     local rowIdx=#catalog.products+j
     local acc=spec.accent or ice
     local btn=tile(partsScroll,4,(rowIdx-1)*68,530,62,"",14,ivory,glass,function()remote:FireServer("BuyBlock",spec.id)end,.24,Enum.Font.GothamMedium,8)
     stroke(btn,acc,.52)
     local bar=accent(btn,0,6,3,50,acc,.22)
     local vp=mkThumb(btn,10,6,50,acc)
     table.insert(mTabJobs[2],{vp=vp,blockId=spec.id})
     local nameLbl=tile(btn,68,8,236,24,spec.name,15,ivory,nil,nil,nil,Enum.Font.GothamBold)
     nameLbl.TextXAlignment=Enum.TextXAlignment.Left
     nameLbl.TextTruncate=Enum.TextTruncate.AtEnd
     local descLbl=tile(btn,68,34,236,20,descForBlock(cbParts,spec),11,"a8c2d0",nil,nil,nil,Enum.Font.GothamMedium)
     descLbl.TextXAlignment=Enum.TextXAlignment.Left descLbl.TextTruncate=Enum.TextTruncate.AtEnd
     local fpTxt,fpCol=footprintBadge(spec,cbParts)
     local fp=tile(btn,308,21,54,20,fpTxt,10,fpCol,ink,nil,.14,Enum.Font.GothamBold,4)
     stroke(fp,fpCol,.42)
     local qtyLbl=tile(btn,366,0,50,62,"x0",14,ice,nil,nil,nil,Enum.Font.GothamBold)
     qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
     local priceLbl=tile(btn,422,13,98,36,spec.price.." SC",14,gold,"261d0f",nil,.16,Enum.Font.GothamBold,6)
     stroke(priceLbl,gold,.36)
     partRows[rowIdx]={btn=btn,bar=bar,name=nameLbl,qty=qtyLbl,price=priceLbl,item={spec.name,spec.price,"Stock"..spec.id,spec.max or 9999,spec.id,spec.requiresTool},acc=acc}
    end

    -- Tab 3: Sell Market (friendly one-tap SELL ALL + all items in ScrollingFrame)
    local sellAllMarketBtn=tile(pages[3],32,2,536,44,"SELL ALL COFFEE & ORE",16,emerald,"0b291c",function()
     for _,comm in ipairs(catalog.commodities or {}) do
      if (tonumber(player:GetAttribute(comm.key)) or 0)>0 then
       remote:FireServer("Sell",comm.key,"All")
      end
     end
     for _,grade in ipairs(catalog.coffeeGrades or {}) do
      if (tonumber(player:GetAttribute(grade.key)) or 0)>0 then
       remote:FireServer("Sell",grade.key,"All")
      end
     end
    end,.12,Enum.Font.GothamBold,6)
    sellAllMarketBtn:SetAttribute("DynamicStyle",true)
    local samSt=sellAllMarketBtn:FindFirstChildOfClass("UIStroke")
    if samSt then samSt.Color=C(emerald) samSt.Thickness=1.6 samSt.Transparency=.18 end
    accent(sellAllMarketBtn,0,4,4,36,emerald,.08)

    local titanBanner=tile(pages[3],32,52,536,28,"★  +50% TITAN BONUS ACTIVE",12,gold,"261d0a",nil,.18,Enum.Font.GothamBold,2)
    stroke(titanBanner,gold,.32)
    accent(titanBanner,0,2,3,24,gold,.08)
    titanBanner.Visible=false
    local refreshMarket,marketScroll,mktJobs=buildMarketRows(pages[3],28,52,548,338,1,0)
    mTabJobs[3]=mktJobs

    extraRefresh=function()
     local tier=math.clamp(math.floor(tonumber(player:GetAttribute("ToolTier")) or 1),1,#catalog.handTools)
     local credits=player:GetAttribute("Credits") or 0
     for i,entry in ipairs(toolCards) do
      local eq=i==tier
      local owned=i<tier
      entry.card.BackgroundColor3=C(eq and hover or glass)
      entry.card.BackgroundTransparency=eq and .16 or .38
      entry.stroke.Color=C(eq and gold or owned and emerald or entry.acc)
      entry.stroke.Transparency=eq and .18 or owned and .48 or .72
      entry.bar.BackgroundColor3=C(eq and gold or owned and emerald or entry.acc)
      entry.title.TextColor3=C(eq and gold or owned and ivory or "cfd8e3")
      if eq then
       entry.tag.Text="EQUIPPED"
       entry.tag.TextColor3=C(gold)
       entry.tagStroke.Color=C(gold)
      elseif owned then
       entry.tag.Text="OWNED"
       entry.tag.TextColor3=C(emerald)
       entry.tagStroke.Color=C(emerald)
      else
       entry.tag.Text=entry.tool.price.." SC"
       entry.tag.TextColor3=C(credits>=entry.tool.price and ice or amber)
       entry.tagStroke.Color=C(credits>=entry.tool.price and ice or amber)
      end
     end
     if tier<#catalog.handTools then
      local nxt=catalog.handTools[tier+1]
      local canAfford=credits>=nxt.price
      upgradeBtn.Text="UPGRADE TO "..string.upper(nxt.name).."   /   "..nxt.price.." SC"
      upgradeBtn.TextColor3=C(canAfford and gold or ivory)
      upgradeBtn.TextTransparency=canAfford and 0 or .28
      if upgStroke then upgStroke.Color=C(canAfford and gold or ice) upgStroke.Transparency=canAfford and .22 or .68 end
      upgBar.BackgroundColor3=C(canAfford and gold or ice)
     else
      upgradeBtn.Text="MAX TIER UNLOCKED  •  SHIP DRILL READY"
      upgradeBtn.TextColor3=C(emerald)
      upgradeBtn.TextTransparency=0
      if upgStroke then upgStroke.Color=C(emerald) upgStroke.Transparency=.32 end
      upgBar.BackgroundColor3=C(emerald)
     end
     for _,entry in ipairs(partRows) do
      local item=entry.item
      local qty=player:GetAttribute(item[3]) or 0
      local locked=item[6]~=nil and tier<item[6]
      entry.qty.Text="x"..qty
      entry.qty.TextColor3=C(qty>0 and emerald or ice)
      if locked then
       entry.bar.BackgroundColor3=C(amber)
       entry.name.TextColor3=C("a8b4c0")
       entry.price.Text="NEED T"..item[6]
       entry.price.TextColor3=C(amber)
      else
       entry.bar.BackgroundColor3=C(ice)
       entry.name.TextColor3=C(ivory)
       entry.price.Text=item[2].." SC"
       entry.price.TextColor3=C(credits>=item[2] and gold or "b8a48c")
      end
     end
     local totalVal,titanOn=refreshMarket()
     titanBanner.Visible=titanOn
     sellAllMarketBtn.Text=totalVal>0 and string.format("SELL ALL COFFEE & ORE   (+%d COINS)",totalVal) or "SELL ALL COFFEE & ORE"
     if titanOn then
      marketScroll.Position=UDim2.fromOffset(28,84)
      marketScroll.Size=UDim2.fromOffset(548,306)
     else
      marketScroll.Position=UDim2.fromOffset(28,52)
      marketScroll.Size=UDim2.fromOffset(548,338)
     end
    end
    extraRefresh()
    setTab(1)
   else
    local cbParts=getCB()
    local partsScroll=Instance.new("ScrollingFrame",s)
    partsScroll.Position=UDim2.fromOffset(28,166) partsScroll.Size=UDim2.fromOffset(548,418)
    partsScroll.CanvasSize=UDim2.fromOffset(0,#catalog.products*68)
    partsScroll.ScrollBarThickness=4 partsScroll.ScrollBarImageColor3=C(ice) partsScroll.ScrollBarImageTransparency=.4
    partsScroll.BackgroundTransparency=1 partsScroll.BorderSizePixel=0
    local partRows={}
    local ptJobs={}
    for i,item in ipairs(catalog.products) do
     local spec=cbParts and item[5] and cbParts.get(item[5]) or nil
     local acc=(spec and spec.accent) or ice
     local btn=tile(partsScroll,4,(i-1)*68,530,62,"",14,ivory,glass,function()remote:FireServer("Buy",i)end,.24,Enum.Font.GothamMedium,8)
     stroke(btn,acc,.52)
     local bar=accent(btn,0,6,3,50,acc,.22)
     local vp=mkThumb(btn,10,6,50,acc)
     if item[5] then
      table.insert(ptJobs,{vp=vp,blockId=item[5]})
     elseif item[3]=="Coffee" then
      table.insert(ptJobs,{vp=vp,itemType="commodity",itemKey="Coffee"})
     else
      table.insert(ptJobs,{vp=vp,itemType="bot",itemKey="CompanionBots"})
     end
     local nameLbl=tile(btn,68,8,236,24,item[1],17,ivory,nil,nil,nil,Enum.Font.GothamBold)
     nameLbl.TextXAlignment=Enum.TextXAlignment.Left
     nameLbl.TextTruncate=Enum.TextTruncate.AtEnd
     local descTxt=spec and descForBlock(cbParts,spec) or (item[3]=="Coffee" and "Classic coffee beans!" or "Cute helper droid!")
     local descLbl=tile(btn,68,34,236,20,descTxt,11,"a8c2d0",nil,nil,nil,Enum.Font.GothamMedium)
     descLbl.TextXAlignment=Enum.TextXAlignment.Left descLbl.TextTruncate=Enum.TextTruncate.AtEnd
     if spec then
      local fpTxt,fpCol=footprintBadge(spec,cbParts)
      local fp=tile(btn,308,21,54,20,fpTxt,10,fpCol,ink,nil,.14,Enum.Font.GothamBold,4)
      stroke(fp,fpCol,.42)
     end
     local qtyLbl=tile(btn,366,0,50,62,"x0",14,ice,nil,nil,nil,Enum.Font.GothamBold)
     qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
     local priceLbl=tile(btn,422,13,98,36,item[2].." SC",14,gold,"261d0f",nil,.16,Enum.Font.GothamBold,6)
     stroke(priceLbl,gold,.36)
     partRows[i]={bar=bar,name=nameLbl,qty=qtyLbl,price=priceLbl,item=item}
    end
    previewGen+=1
    queuePreviews(ptJobs,previewGen)
    local kioskNote=tile(s,28,592,544,22,"More 1×1 & 2×2 Decor at Self-Order Kiosks",12,sakura,nil,nil,nil,Enum.Font.GothamMedium)
    kioskNote.TextTransparency=.20
    extraRefresh=function()
     local tier=math.clamp(math.floor(tonumber(player:GetAttribute("ToolTier")) or 1),1,#catalog.handTools)
     local credits=player:GetAttribute("Credits") or 0
     for _,entry in ipairs(partRows) do
      local item=entry.item
      local qty=player:GetAttribute(item[3]) or 0
      local locked=item[6]~=nil and tier<item[6]
      entry.qty.Text="x"..qty
      entry.qty.TextColor3=C(qty>0 and emerald or ice)
      if locked then
       entry.bar.BackgroundColor3=C(amber)
       entry.name.TextColor3=C("a8b4c0")
       entry.price.Text="NEED T"..item[6]
       entry.price.TextColor3=C(amber)
      else
       entry.bar.BackgroundColor3=C(ice)
       entry.name.TextColor3=C(ivory)
       entry.price.Text=item[2].." SC"
       entry.price.TextColor3=C(credits>=item[2] and gold or "b8a48c")
      end
     end
    end
    extraRefresh()
   end
   if status then
    status.Text=player:GetAttribute("RegistryOnline") and "Account linked" or "Offline    /    session only"
   end
  elseif dock then
   shipyard.panel(s,part,tile,tablet,signal)
  else
  tile(s,20,104,560,72,lift and string.format("Level %02d    /    Suite %s",data,number) or "Suite "..number,33,ivory,nil,nil,nil,Enum.Font.GothamBold)
  if lift then
   local scroll=Instance.new("ScrollingFrame",s)
   scroll.Size=UDim2.fromOffset(550,479) scroll.Position=UDim2.fromOffset(30,188)
   scroll.CanvasSize=UDim2.fromOffset(0,roof*80) scroll.ScrollBarThickness=3
   scroll.ScrollBarImageColor3=C(ice) scroll.ScrollBarImageTransparency=.45
   scroll.BackgroundTransparency=1 scroll.BorderSizePixel=0
   for i=1,roof do
    local n=roof+1-i
    local current=n==data
    local title=n==roof and "Rooftop party" or n==1 and "Lobby & coffee" or "Suites "..n.."01 – "..n.."05"
    local row=tile(scroll,0,(i-1)*80,533,71,string.format("%02d     %s",n,title),27,current and gold or ivory,current and hover or glass,function()pick(n)end,current and .22 or .36,current and Enum.Font.GothamBold or Enum.Font.GothamMedium,2)
    if current then
     local st=row:FindFirstChildOfClass("UIStroke") if st then st.Color=C(gold) end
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
     end,.34,Enum.Font.GothamBold,2)
     ticks[j]=accent(opts[j],0,2,2,90,ice,.72)
    end
    local function refresh()
     for j,item in opts do
      local chosen=part:GetAttribute(name)==(j==2)
      item.TextColor3=C(chosen and gold or ivory)
      item.Text=(chosen and "●  " or "")..control[2+j]
      local st=item:FindFirstChildOfClass("UIStroke")
      if st then st.Color=C(chosen and gold or ice) end
      ticks[j].BackgroundColor3=C(chosen and gold or ice)
      ticks[j].BackgroundTransparency=chosen and .08 or .72
     end
    end
    refresh()
    local link=part:GetAttributeChangedSignal(name):Connect(refresh)
    g.Destroying:Connect(function()link:Disconnect()end)
   end
  end
  end
  local closeBtn=tile(s,32,695,536,76,"Close      /      X",24,gold,glass,function()tablet.close(false)end,.32,Enum.Font.GothamBold,2)
  local closeStroke=closeBtn:FindFirstChildOfClass("UIStroke") if closeStroke then closeStroke.Color=C(gold) end
  accent(closeBtn,0,2,2,72,gold,.18)
  prompts.Enabled=false freeze("AsterTerminal")
  cam.CameraType=Enum.CameraType.Scriptable player.CameraMode=Enum.CameraMode.Classic
  input.MouseIconEnabled=true
  run:BindToRenderStep("AsterTerminal",Enum.RenderPriority.Camera.Value+45,function(dt)
   local root=player.Character and player.Character.PrimaryPart
   if not part.Parent or not root or (root.Position-part.Position).Magnitude>11 then tablet.close(true) return end
   state.t=math.clamp(state.t+dt*(state.closing and -4.4 or 2.8),0,1)
   if state.closing and state.t==0 then tablet.close(true) return end
   local t=state.t^2*(3-2*state.t)
   local isOrbCam=ORBITAL_TERMS[part.Name]==true
   local normal=(landing or lift) and -part.CFrame.RightVector or (isOrbCam and part.CFrame.LookVector or -part.CFrame.LookVector)
   local center=part.Position+normal*((landing or lift) and part.Size.X or part.Size.Z)*.5
   local aspect=cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y)
   local d=math.max(2.0,part.Size.Y*.62/math.tan(math.rad(24))*math.max(1,.75/math.max(.3,aspect)))
   cam.CFrame=state.start:Lerp(F(center+normal*d,center),t)
   cam.Focus=F(center) cam.FieldOfView=state.fov+(48-state.fov)*t
   input.MouseBehavior=Enum.MouseBehavior.Default
   g.AlwaysOnTop=t>.97
  end)
 end
 prompts.PromptTriggered:Connect(function(prompt,who)
  if who and who~=player then return end
  local targetPart=prompt and prompt.Parent
  if targetPart and targetPart:IsA("BasePart") and (targetPart.Name=="MiningTerminal" or ORBITAL_TERMS[targetPart.Name] or EXCHANGE_TERMS[targetPart.Name] or KIOSK_TERMS[targetPart.Name]) and not session and canResume() then
   tablet.open("Commerce",targetPart)
  end
 end)
 return tablet
end
