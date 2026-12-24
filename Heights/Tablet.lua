-- Interactive 3:4 glass terminals. SurfaceGui belongs to PlayerGui for pointer input.
local player=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local context=game:GetService("ContextActionService")
local prompts=game:GetService("ProximityPromptService")
local C,F=Color3.fromHex,CFrame.new
local ivory,ice,gold,ink,glass,hover="f5eddf","84f5ed","ffb971","060d14","0b1822","10202e"
local emerald,violet,amber,crimson="66e896","c6a4ff","ffb971","ff6758"
local ORBITAL_TERMS={CapitalFoundry=true,ArmoryTerminal=true,OrbitalExchange=true}
local function footprintBadge(spec)
 if spec.scale=="micro" then return "MICRO","7ec8e3" end
 local sx,sy,sz=spec.sx or 1,spec.sy or 1,spec.sz or 1
 local mx=math.max(sx,sy,sz)
 local col=mx>=3 and violet or (mx>=2 and amber or ice)
 if sx==sy and sy==sz then
  return sx.."×"..sz,col
 end
 return sx.."×"..sy.."×"..sz,col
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
 elseif spec.cargo then table.insert(bits,"CARGO "..spec.cargo)
 elseif spec.o2 then table.insert(bits,"O2 +"..spec.o2)
 elseif spec.fuel then table.insert(bits,"FUEL +"..spec.fuel)
 elseif spec.drillYield then table.insert(bits,"YIELD x"..spec.drillYield)
 elseif spec.batch then table.insert(bits,"BATCH x"..spec.batch)
 elseif spec.role=="gravity" then table.insert(bits,"GRAV GEN")
 elseif spec.role=="airVent" then table.insert(bits,"AIR VENT")
 elseif spec.role=="door" or spec.role=="hangarDoor" then table.insert(bits,"AIRLOCK")
 elseif spec.role=="landingGear" then table.insert(bits,"GEAR")
 elseif spec.role=="refinery" then table.insert(bits,"ALLOY LAB")
 elseif spec.role=="radar" then table.insert(bits,"RADAR")
 elseif spec.role=="warp" then table.insert(bits,"JUMP DRIVE")
 elseif spec.role=="pipe" then table.insert(bits,"CONVEYOR")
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
   if bg then item.BackgroundColor3=C(hover) item.BackgroundTransparency=.18 end
   st.Transparency=.42
  end)
  item.MouseLeave:Connect(function()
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
 local headerTitle=part:GetAttribute("Commerce") or (part.Name=="MiningTerminal" and "MINING & ROASTERY" or (part:GetAttribute("Dock") or (lift and "EAST LIFT" or "HOSPITALITY")))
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
   local outerCol,midCol,titleTxt,subTxt,btnTxt=ice,gold,"CAPITAL FOUNDRY","105-BLOCK CATALOG   •   PIPES & HULLS","F   /   OPEN FOUNDRY"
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
   local dockTxt=part:GetAttribute("Dock")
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
 task.spawn(function()
  local map=workspace:FindFirstChild("Map")
  local district=map and map:WaitForChild("Exchange",15)
  if district then for _,a in district:GetDescendants() do
   if a:GetAttribute("Commerce") then mount(a,false) end
  end end
 end)
 task.spawn(function()
  local shop=workspace:WaitForChild("MiningShop",30)
  if not shop then return end
  local function check(p)
   if p:IsA("BasePart") and p:GetAttribute("Commerce") then mount(p,false) end
  end
  shop.DescendantAdded:Connect(function(p) task.defer(check,p) end)
  for _,p in shop:GetDescendants() do check(p) end
 end)
 task.spawn(function()
  local orb=workspace:WaitForChild("OrbitalStation",30)
  if not orb then return end
  local function check(p)
   if p:IsA("BasePart") and (p:GetAttribute("Commerce") or p.Name=="DockPanel") then mount(p,false) end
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
   local compactTop=isMining or isFoundry or isArmory or isOrbEx
   local funds=tile(s,18,compactTop and 94 or 103,564,compactTop and 44 or 60,"",compactTop and 20 or 22,ice,nil,nil,nil,Enum.Font.GothamBold)
   local status=tile(s,18,622,564,56,"",17,gold,nil,nil,nil,Enum.Font.GothamMedium)
   status.TextTransparency=.12
   status.TextWrapped=true
   local extraRefresh
   local function refresh()
    funds.Text=string.format("WALLET  %d SC     /     BANK  %d SC",player:GetAttribute("Credits") or 0,player:GetAttribute("Bank") or 0)
    if extraRefresh then extraRefresh() end
   end
   refresh()
   local message=remote.OnClientEvent:Connect(function(msg)status.Text=msg end)
   local attr=player.AttributeChanged:Connect(refresh)
   g.Destroying:Connect(function()message:Disconnect() attr:Disconnect()end)
   local function buildMarketRows(parent,px,py,pw,ph,mult,bonusPct)
    local isBonus=bonusPct>0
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
    local rows={}
    sectionHeader("COMMODITIES  •  ORE, ALLOY & LEGACY STOCK",isBonus and emerald or ice)
    for _,comm in ipairs(catalog.commodities or {}) do
     local unitPrice=isBonus and math.ceil(comm.sell*mult) or comm.sell
     local row=tile(scroll,4,curY,530,57,"",12,ivory,glass,nil,isBonus and .32 or .34,Enum.Font.GothamMedium,2)
     accent(row,0,2,3,53,comm.color,.12)
     local nameLbl=tile(row,14,5,294,24,comm.name,16,ivory,nil,nil,nil,Enum.Font.GothamBold)
     nameLbl.TextXAlignment=Enum.TextXAlignment.Left nameLbl.TextTruncate=Enum.TextTruncate.AtEnd
     local subLbl=tile(row,14,30,294,21,"",12,isBonus and emerald or comm.color,nil,nil,nil,Enum.Font.GothamMedium)
     subLbl.TextXAlignment=Enum.TextXAlignment.Left subLbl.TextTruncate=Enum.TextTruncate.AtEnd
     local s1=tile(row,314,9,96,39,"SELL 1",13,ice,ink,function()remote:FireServer("Sell",comm.key,1)end,isBonus and .24 or .28,Enum.Font.GothamBold,2)
     local sAll=tile(row,418,9,100,39,"SELL ALL",13,gold,ink,function()remote:FireServer("Sell",comm.key,"All")end,isBonus and .22 or .28,Enum.Font.GothamBold,2)
     table.insert(rows,{item=comm,isGrade=false,unitPrice=unitPrice,sub=subLbl,s1=s1,sAll=sAll})
     curY+=63
    end
    local grades=catalog.coffeeGrades
    if type(grades)=="table" and #grades>0 then
     curY+=4
     sectionHeader("ORIGIN COFFEE GRADES  •  NOVA-9 (ALBA) & JAVA-7 (JAVA)",amber)
     for _,grade in ipairs(grades) do
      local unitPrice=isBonus and math.ceil(grade.sellPerKg*mult) or grade.sellPerKg
      local row=tile(scroll,4,curY,530,57,"",12,ivory,glass,nil,isBonus and .32 or .34,Enum.Font.GothamMedium,2)
      accent(row,0,2,3,53,grade.color,.12)
      local nameLbl=tile(row,14,5,294,24,grade.name,16,ivory,nil,nil,nil,Enum.Font.GothamBold)
      nameLbl.TextXAlignment=Enum.TextXAlignment.Left nameLbl.TextTruncate=Enum.TextTruncate.AtEnd
      local subLbl=tile(row,14,30,294,21,"",12,isBonus and emerald or grade.color,nil,nil,nil,Enum.Font.GothamMedium)
      subLbl.TextXAlignment=Enum.TextXAlignment.Left subLbl.TextTruncate=Enum.TextTruncate.AtEnd
      local s1=tile(row,314,9,96,39,"SELL 100g",13,ice,ink,function()remote:FireServer("Sell",grade.key,100)end,isBonus and .24 or .28,Enum.Font.GothamBold,2)
      local sAll=tile(row,418,9,100,39,"SELL ALL",13,gold,ink,function()remote:FireServer("Sell",grade.key,"All")end,isBonus and .22 or .28,Enum.Font.GothamBold,2)
      table.insert(rows,{item=grade,isGrade=true,unitPrice=unitPrice,sub=subLbl,s1=s1,sAll=sAll})
      curY+=63
     end
    end
    scroll.CanvasSize=UDim2.fromOffset(0,curY+4)
    return function()
     local totalVal=0
     for _,entry in ipairs(rows) do
      local it=entry.item
      local have=player:GetAttribute(it.key) or 0
      if entry.isGrade then
       totalVal+=math.ceil((have/1000)*it.sellPerKg*(isBonus and mult or 1))
       local origin=it.origin and ("  •  "..it.origin) or ""
       local tag=isBonus and string.format(" (+%d%%)",bonusPct) or ""
       entry.sub.Text=string.format("%d SC/kg%s%s  •  %s",entry.unitPrice,tag,origin,fmtGrams(have))
       entry.s1.TextTransparency=have>=100 and 0 or .55
       entry.sAll.TextTransparency=have>0 and 0 or .55
      else
       totalVal+=isBonus and math.ceil(have*it.sell*mult) or (have*it.sell)
       local tag=isBonus and string.format(" (+%d%%)",bonusPct) or ""
       entry.sub.Text=string.format("%d SC/%s%s  •  OWNED: %d %s",entry.unitPrice,it.unit,tag,have,it.unit)
       entry.s1.TextTransparency=have>0 and 0 or .55
       entry.sAll.TextTransparency=have>0 and 0 or .55
      end
     end
     return totalVal
    end
   end
   if part.Name=="BankTerminal" then
    for j,action in {"Deposit","Withdraw"} do
     local bx=32+(j-1)*277
     tile(s,bx,167,259,46,action,24,gold,nil,nil,nil,Enum.Font.GothamMedium)
     accent(s,bx,215,259,1,gold,.70)
     for i,amount in {10,100,1000,"All"} do
      local btn=tile(s,bx,224+(i-1)*96,259,80,tostring(amount).." SC",26,ivory,glass,function()remote:FireServer(action,amount)end,.34,Enum.Font.GothamBold,2)
      accent(btn,0,2,2,76,j==1 and ice or gold,.36)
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
     byTab["__PIPES"]={}
     for _,spec in ipairs(cb.blocks) do
      if byTab[spec.cat] then table.insert(byTab[spec.cat],spec) end
      if spec.isPipe==true then table.insert(byTab["__PIPES"],spec) end
     end
     local catBtns,catBars,catPages,blockRows={},{},{},{}
     local subBar=tile(s,32,232,536,24,"",12,ice,nil,nil,nil,Enum.Font.GothamBold)
     subBar.TextXAlignment=Enum.TextXAlignment.Left
     local function setCat(idx)
      local cat=tabs[idx]
      subBar.Text=string.format("%s   •   %d BLOCKS   •   CLICK MODULE TO PURCHASE",cat.label,#(byTab[cat.id] or {}))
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
     end
     for i,cat in ipairs(tabs) do
      local col=(i-1)%5
      local row=math.floor((i-1)/5)
      local bx=30+col*109
      local by=144+row*43
      local list=byTab[cat.id] or {}
      local btn=tile(s,bx,by,104,38,string.format("%s · %d",cat.short,#list),12,ivory,glass,function()setCat(i)end,.42,Enum.Font.GothamBold,2)
      catBtns[i]=btn
      catBars[i]=accent(btn,5,34,94,2,cat.color or ice,.78)
      local sc=Instance.new("ScrollingFrame",s)
      sc.Position=UDim2.fromOffset(28,260) sc.Size=UDim2.fromOffset(548,354)
      sc.CanvasSize=UDim2.fromOffset(0,#list*66)
      sc.ScrollBarThickness=4 sc.ScrollBarImageColor3=C(cat.color or ice) sc.ScrollBarImageTransparency=.35
      sc.BackgroundTransparency=1 sc.BorderSizePixel=0
      sc.Visible=false
      catPages[i]=sc
      for j,spec in ipairs(list) do
       local acc=spec.accent or cat.color or ice
       local btnRow=tile(sc,4,(j-1)*66,530,60,"",12,ivory,glass,function()remote:FireServer("BuyBlock",spec.id)end,.34,Enum.Font.GothamMedium,2)
       local bar=accent(btnRow,0,2,3,56,acc,.22)
       local nm=tile(btnRow,14,7,282,24,spec.name,16,ivory,nil,nil,nil,Enum.Font.GothamBold)
       nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
       local stLine=tile(btnRow,14,32,282,20,blockStatLine(spec),11,ivory,nil,nil,nil,Enum.Font.GothamMedium)
       stLine.TextXAlignment=Enum.TextXAlignment.Left stLine.TextTransparency=.26 stLine.TextTruncate=Enum.TextTruncate.AtEnd
       local fpTxt,fpCol=footprintBadge(spec)
       local fp=tile(btnRow,300,8,66,20,fpTxt,10,fpCol,ink,nil,.18,Enum.Font.GothamBold,2)
       stroke(fp,fpCol,.48)
       local lockBadge
       if spec.requiresTool then
        local lw=spec.conveyor==true and 26 or 66
        lockBadge=tile(btnRow,300,32,lw,20,"T"..spec.requiresTool,10,amber,ink,nil,.18,Enum.Font.GothamBold,2)
        stroke(lockBadge,amber,.38)
       end
       if spec.conveyor==true then
        local px=spec.requiresTool and 329 or 300
        local pw=spec.requiresTool and 37 or 66
        local pipeBadge=tile(btnRow,px,32,pw,20,"PIPE",9,amber,ink,nil,.32,Enum.Font.GothamBold,2)
        stroke(pipeBadge,amber,.52)
       end
       local qtyLbl=tile(btnRow,370,0,52,60,"x0",15,ice,nil,nil,nil,Enum.Font.GothamBold)
       qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
       local priceLbl=tile(btnRow,426,0,92,60,spec.price.." SC",15,gold,nil,nil,nil,Enum.Font.GothamBold)
       priceLbl.TextXAlignment=Enum.TextXAlignment.Right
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
     local armRows={}
     for i,spec in ipairs(list) do
      local acc=spec.accent or crimson
      local roleTxt=spec.role=="turret" and "TURRET" or (spec.role=="weapon" and "FIXED" or (spec.role=="shield" and "SHIELD" or (spec.role=="ammo" and "AMMO" or "RADAR")))
      local row=tile(sc,4,(i-1)*74,530,66,"",12,ivory,glass,function()remote:FireServer("BuyBlock",spec.id)end,.32,Enum.Font.GothamMedium,2)
      local bar=accent(row,0,2,3,62,acc,.16)
      local nm=tile(row,14,8,288,26,spec.name,17,ivory,nil,nil,nil,Enum.Font.GothamBold)
      nm.TextXAlignment=Enum.TextXAlignment.Left nm.TextTruncate=Enum.TextTruncate.AtEnd
      local stLine=tile(row,14,36,288,22,blockStatLine(spec),11,ivory,nil,nil,nil,Enum.Font.GothamMedium)
      stLine.TextXAlignment=Enum.TextXAlignment.Left stLine.TextTransparency=.22 stLine.TextTruncate=Enum.TextTruncate.AtEnd
      local fpTxt,fpCol=footprintBadge(spec)
      local fp=tile(row,306,10,56,21,fpTxt,10,fpCol,ink,nil,.18,Enum.Font.GothamBold,2)
      stroke(fp,fpCol,.48)
      local rb=tile(row,306,35,56,21,roleTxt,10,acc,ink,nil,.20,Enum.Font.GothamBold,2)
      stroke(rb,acc,.42)
      local qtyLbl=tile(row,366,0,54,66,"x0",16,ice,nil,nil,nil,Enum.Font.GothamBold)
      qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
      local priceLbl=tile(row,424,0,94,66,spec.price.." SC",16,gold,nil,nil,nil,Enum.Font.GothamBold)
      priceLbl.TextXAlignment=Enum.TextXAlignment.Right
      table.insert(armRows,{spec=spec,bar=bar,name=nm,qty=qtyLbl,price=priceLbl,acc=acc})
     end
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
    stroke(banner,emerald,.28)
    accent(banner,0,2,3,38,gold,.08)
    local bLeft=tile(banner,16,0,340,42,string.format("★  +%d%% ORBITAL WHOLESALE BONUS",bonusPct),15,emerald,nil,nil,nil,Enum.Font.GothamBold)
    bLeft.TextXAlignment=Enum.TextXAlignment.Left
    local bVal=tile(banner,356,0,164,42,"",14,gold,nil,nil,nil,Enum.Font.GothamBold)
    bVal.TextXAlignment=Enum.TextXAlignment.Right
    local refreshMarket=buildMarketRows(s,28,194,548,418,bonus,bonusPct)
    extraRefresh=function()
     local totalVal=refreshMarket()
     bVal.Text="CARGO: "..totalVal.." SC"
    end
    extraRefresh()
   elseif isMining then
    local tabNames={"TOOLS","SHIP PARTS","SELL MARKET"}
    local tabBtns={}
    local tabBars={}
    local pages={}
    local activeTab=1
    local function setTab(idx)
     activeTab=idx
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
    end
    for i,label in ipairs(tabNames) do
     local bx=32+(i-1)*182
     local btn=tile(s,bx,156,172,46,label,18,ivory,glass,function()setTab(i)end,.42,Enum.Font.GothamBold,2)
     tabBtns[i]=btn
     tabBars[i]=accent(btn,8,42,156,2,ice,.78)
     local page=Instance.new("Frame",s)
     page.Position=UDim2.fromOffset(0,212) page.Size=UDim2.fromOffset(600,396)
     page.BackgroundTransparency=1 page.BorderSizePixel=0
     pages[i]=page
    end

    -- Tab 1: Hand Tools
    local toolCards={}
    for i,tool in ipairs(catalog.handTools) do
     local acc=tool.accent or ice
     local card=tile(pages[1],32,4+(i-1)*78,536,70,"",12,ivory,glass,nil,.34,Enum.Font.GothamMedium,2)
     local cst=stroke(card,acc,.68)
     local cbar=accent(card,0,2,3,66,acc,.18)
     local title=tile(card,16,8,390,26,"T"..i.."  •  "..tool.name,19,ivory,nil,nil,nil,Enum.Font.GothamBold)
     title.TextXAlignment=Enum.TextXAlignment.Left
     local stats=tile(card,16,37,tool.unlocksShipDrill and 258 or 390,24,string.format("R %.1f  •  %d–%d kg  •  CD %.2fs  •  RNG %d",tool.radius,tool.minYield,tool.maxYield,tool.cooldown,tool.range),13,ivory,nil,nil,nil,Enum.Font.GothamMedium)
     stats.TextXAlignment=Enum.TextXAlignment.Left stats.TextTransparency=.2
     if tool.unlocksShipDrill then
      local badge=tile(card,278,38,130,22,"UNLOCKS SHIP DRILL",10,violet,ink,nil,.22,Enum.Font.GothamBold,2)
      stroke(badge,violet,.48)
     end
     local tag=tile(card,416,18,108,34,"",16,gold,ink,nil,.24,Enum.Font.GothamBold,2)
     local tst=stroke(tag,gold,.55)
     toolCards[i]={card=card,stroke=cst,bar=cbar,title=title,tag=tag,tagStroke=tst,acc=acc,tool=tool}
    end
    local upgradeBtn=tile(pages[1],32,320,536,68,"",17,gold,glass,function()
     local cur=math.clamp(math.floor(tonumber(player:GetAttribute("ToolTier")) or 1),1,#catalog.handTools)
     if cur<#catalog.handTools then remote:FireServer("UpgradeTool") end
    end,.28,Enum.Font.GothamBold,2)
    local upgStroke=upgradeBtn:FindFirstChildOfClass("UIStroke")
    local upgBar=accent(upgradeBtn,0,2,3,64,gold,.12)

    -- Tab 2: Ship Parts (ScrollingFrame, all 16 products)
    local partsScroll=Instance.new("ScrollingFrame",pages[2])
    partsScroll.Position=UDim2.fromOffset(28,4) partsScroll.Size=UDim2.fromOffset(548,386)
    partsScroll.CanvasSize=UDim2.fromOffset(0,#catalog.products*66)
    partsScroll.ScrollBarThickness=4 partsScroll.ScrollBarImageColor3=C(ice) partsScroll.ScrollBarImageTransparency=.4
    partsScroll.BackgroundTransparency=1 partsScroll.BorderSizePixel=0
    local partRows={}
    for i,item in ipairs(catalog.products) do
     local btn=tile(partsScroll,4,(i-1)*66,530,58,"",14,ivory,glass,function()remote:FireServer("Buy",i)end,.34,Enum.Font.GothamMedium,2)
     local bar=accent(btn,0,2,3,54,ice,.32)
     local nameLbl=tile(btn,16,0,260,58,item[1],20,ivory,nil,nil,nil,Enum.Font.GothamBold)
     nameLbl.TextXAlignment=Enum.TextXAlignment.Left
     local qtyLbl=tile(btn,282,0,76,58,"x0",17,ice,nil,nil,nil,Enum.Font.GothamMedium)
     qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
     local priceLbl=tile(btn,366,0,148,58,item[2].." SC",19,gold,nil,nil,nil,Enum.Font.GothamBold)
     priceLbl.TextXAlignment=Enum.TextXAlignment.Right
     partRows[i]={btn=btn,bar=bar,name=nameLbl,qty=qtyLbl,price=priceLbl,item=item}
    end

    -- Tab 3: Sell Market (all 6 commodities + all 8 origin coffee grades in ScrollingFrame)
    local refreshMarket=buildMarketRows(pages[3],28,2,548,388,1,0)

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
     refreshMarket()
    end
    extraRefresh()
    setTab(1)
   else
    local partsScroll=Instance.new("ScrollingFrame",s)
    partsScroll.Position=UDim2.fromOffset(28,166) partsScroll.Size=UDim2.fromOffset(548,442)
    partsScroll.CanvasSize=UDim2.fromOffset(0,#catalog.products*68)
    partsScroll.ScrollBarThickness=4 partsScroll.ScrollBarImageColor3=C(ice) partsScroll.ScrollBarImageTransparency=.4
    partsScroll.BackgroundTransparency=1 partsScroll.BorderSizePixel=0
    local partRows={}
    for i,item in ipairs(catalog.products) do
     local btn=tile(partsScroll,4,(i-1)*68,530,60,"",14,ivory,glass,function()remote:FireServer("Buy",i)end,.34,Enum.Font.GothamMedium,2)
     local bar=accent(btn,0,2,3,56,ice,.36)
     local nameLbl=tile(btn,16,0,260,60,item[1],21,ivory,nil,nil,nil,Enum.Font.GothamBold)
     nameLbl.TextXAlignment=Enum.TextXAlignment.Left
     local qtyLbl=tile(btn,282,0,76,60,"x0",18,ice,nil,nil,nil,Enum.Font.GothamMedium)
     qtyLbl.TextXAlignment=Enum.TextXAlignment.Right
     local priceLbl=tile(btn,366,0,148,60,item[2].." SC",20,gold,nil,nil,nil,Enum.Font.GothamBold)
     priceLbl.TextXAlignment=Enum.TextXAlignment.Right
     partRows[i]={bar=bar,name=nameLbl,qty=qtyLbl,price=priceLbl,item=item}
    end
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
   status.Text=player:GetAttribute("RegistryOnline") and "Account linked" or "Offline    /    session only"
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
   local d=part.Size.Y*.62/math.tan(math.rad(24))*math.max(1,.75/math.max(.3,aspect))
   cam.CFrame=state.start:Lerp(F(center+normal*d,center),t)
   cam.Focus=F(center) cam.FieldOfView=state.fov+(48-state.fov)*t
   input.MouseBehavior=Enum.MouseBehavior.Default
   g.AlwaysOnTop=t>.97
  end)
 end
 prompts.PromptTriggered:Connect(function(prompt,who)
  if who and who~=player then return end
  local targetPart=prompt and prompt.Parent
  if targetPart and targetPart:IsA("BasePart") and (targetPart.Name=="MiningTerminal" or ORBITAL_TERMS[targetPart.Name]) and not session and canResume() then
   tablet.open("Commerce",targetPart)
  end
 end)
 return tablet
end
