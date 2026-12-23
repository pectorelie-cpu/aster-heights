local D={}
local pl=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local prompts=game:GetService("ProximityPromptService")
local cas=game:GetService("ContextActionService")
local rep=game:GetService("ReplicatedStorage")
local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local ice,white,gold,red="84f5ed","eef1e8","ffb967","ff6758"
local edit,travel=false,false
local editMeta=nil

local CB
local function loadCapitalBlocks()
 if CB then return CB end
 local ok,mod=pcall(function()
  return require(rep:WaitForChild("CapitalBlocks",10))
 end)
 if ok and type(mod)=="table" and type(mod.blocks)=="table" and type(mod.categories)=="table" then
  CB=mod
 end
 return CB
end

local FALLBACK_CATS={
 {id="Structure",label="HULL & DOORS",short="HULL",color="84f5ed"},
 {id="Power",label="POWER & REACTORS",short="PWR",color="66e896"},
 {id="Propulsion",label="PROPULSION & WARP",short="ENG",color="ffb967"},
 {id="Command",label="BRIDGE & CREW",short="CMD",color="84f5ed"},
 {id="Weapons",label="WEAPONS & SHIELDS",short="WPN",color="ff6758"},
 {id="Life",label="LIFE & PRESSURIZATION",short="LIFE",color="7ec8e3"},
 {id="Industry",label="MINING & INDUSTRY",short="IND",color="d2a97e"},
 {id="Logic",label="LOGIC & ALARMS",short="LOG",color="c6a4ff"},
}

local FALLBACK_BLOCKS={
 {id=1,name="Hull plate",cat="Structure",sx=1,sy=1,sz=1,accent="a8d5e5"},
 {id=2,name="Cockpit",cat="Command",sx=1,sy=2,sz=1,role="helm",accent="84f5ed"},
 {id=3,name="Reactor",cat="Propulsion",sx=1,sy=1,sz=1,role="engine",accent="84f5ed"},
 {id=4,name="Gyroscope",cat="Propulsion",sx=1,sy=1,sz=1,role="gyro",accent="84f5ed"},
 {id=5,name="Retro thruster",cat="Propulsion",sx=1,sy=1,sz=1,role="retro",accent="ffb967"},
 {id=6,name="O2 tank",cat="Life",sx=1,sy=1,sz=1,role="o2",accent="7ec8e3"},
 {id=7,name="Fuel tank",cat="Life",sx=1,sy=1,sz=1,role="fuel",accent="ffb967"},
 {id=8,name="Cargo pod",cat="Industry",sx=1,sy=1,sz=1,role="cargo",accent="c0743f"},
 {id=9,name="Mining drill",cat="Industry",sx=1,sy=1,sz=1,role="drill",requiresTool=4,accent="68ede7"},
 {id=10,name="Battery pack",cat="Power",sx=1,sy=1,sz=1,role="battery",accent="66e896"},
 {id=11,name="Solar generator",cat="Power",sx=1,sy=1,sz=1,role="generator",accent="66e896"},
 {id=12,name="Crew seat",cat="Command",sx=1,sy=1,sz=1,role="crewSeat",accent="84f5ed"},
 {id=13,name="Coffee roaster",cat="Industry",sx=1,sy=1,sz=1,role="roaster",accent="ffb971"},
 {id=14,name="Grinder & infuser",cat="Industry",sx=1,sy=1,sz=1,role="infuser",accent="c6a4ff"},
 {id=15,name="Spotlight array",cat="Logic",sx=1,sy=1,sz=1,role="spotlight",accent="66e896"},
 {id=16,name="Armor wing",cat="Structure",sx=1,sy=1,sz=1,accent="a8d5e5"},
 {id=17,name="Shield capacitor",cat="Weapons",sx=1,sy=1,sz=1,role="shield",accent="c6a4ff"},
}

local function catShort(cat)
 if cat.id=="Propulsion" then return "ENG" end
 return cat.short or string.upper(string.sub(cat.id,1,4))
end

local function getSpec(kind)
 if CB and CB.get then return CB.get(kind) end
 for _,b in FALLBACK_BLOCKS do if b.id==kind then return b end end
 return nil
end

local function blockSize(kind,rot)
 if CB and CB.size then return CB.size(kind,rot) end
 local s=getSpec(kind)
 if not s then return 1,1,1 end
 if ((rot or 0)%2)==1 then return s.sz or 1,s.sy or 1,s.sx or 1 end
 return s.sx or 1,s.sy or 1,s.sz or 1
end

local function blockForward(rot)
 if CB and CB.forwardDir then return CB.forwardDir(rot) end
 local r=(rot or 0)%4
 if r==1 then return -1,0
 elseif r==2 then return 0,1
 elseif r==3 then return 1,0
 end
 return 0,-1
end

local function isController(mKind)
 if CB and CB.isController then return CB.isController(mKind) end
 return mKind==2 or mKind==12 or mKind==59 or mKind==60 or mKind==61 or mKind==62 or mKind==63
  or mKind==97 or mKind==98 or mKind==99
end

local function isControllable(mKind)
 if CB and CB.isControllable then return CB.isControllable(mKind) end
 return mKind==3 or mKind==5 or mKind==9 or mKind==13 or mKind==14 or mKind==15 or mKind==17
end

local function footprintLabel(spec)
 if not spec then return "1×1" end
 if spec.scale=="micro" then return "MICRO" end
 local sx,sy,sz=spec.sx or 1,spec.sy or 1,spec.sz or 1
 if sz>1 then return tostring(sx).."×"..tostring(sy).."×"..tostring(sz) end
 return tostring(sx).."×"..tostring(sy)
end

local function bayMeta(i)
 if not i then return nil end
 if i<=12 then
  return {
   index=i,
   capital=false,
   center=V((i-6.5)*56,1533.9,-521),
   floorY=1532.4,
   checkY=1532,
   lim={4,8,5},
   minDist=13,
   maxDist=34,
   maxH=34,
   nearDist={24,28,39},
  }
 end
 local c=V(2200+(i-14.5)*90,2652,-3375)
 local orb=workspace:FindFirstChild("OrbitalStation")
 if orb then
  local g=orb:FindFirstChild("CapitalBayGrid_"..i,true)
  if not g then
   for _,d in orb:GetDescendants() do
    if d:IsA("BasePart") and d.Name=="BuildGrid" and d:GetAttribute("BayIndex")==i then
     g=d break
    end
   end
  end
  if g and g:IsA("BasePart") then
   c=V(g.Position.X,g.Position.Y+1.7,g.Position.Z)
  end
 end
 return {
  index=i,
  capital=true,
  center=c,
  floorY=c.Y-1.5,
  checkY=c.Y-1.9,
  lim={7,10,10},
  minDist=16,
  maxDist=78,
  maxH=44,
  nearDist={42,42,56},
 }
end

local FLOOR_THIN={[18]=true,[26]=true,[30]=true}
local WALL_THIN={[24]=true,[31]=true}
local GATED_DRILLS={[9]=true,[89]=true,[90]=true}
local HOTKEYS={
 One=1,
 Two=2,
 Three=3,
 Four=4,
 Five=0,
 Six=5,
 Seven=6,
 Eight=7,
 Nine=8,
 Zero=9,
}
local HOTKEY_TAG={
 [1]="1",[2]="2",[3]="3",[4]="4",[5]="6",[6]="7",[7]="8",[8]="9",[9]="0",
}

function D.panel(s,part,tile,tablet,signal)
 local index=part:GetAttribute("Index")
 local function send(action,n) signal:FireServer("Dock",action,n) end
 local function btn(y,str,fn) return tile(s,32,y,536,72,str,30,white,"233b47",fn) end
 local function depart(a)
  tablet.close(true) send(a,index)
 end
 if index==0 then
  local header=tile(s,16,104,568,75,"SELECT A FREE BAY",33,ice)
  local cells={}
  for n=1,12 do
   cells[n]=tile(s,28+((n-1)%3)*184,185+math.floor((n-1)/3)*80,174,70,"",26,white,"233b47",function()
    if part:GetAttribute("Bay"..n) then tablet.close(true) send("Visit",n)
    elseif not pl:GetAttribute("Bay") then send("Claim",n) end
   end)
  end
  local go=btn(518,"",function() if pl:GetAttribute("Bay") then depart("Go") end end)
  local release
  local armed=false
  release=btn(602,"Release bay",function()
   if armed then send("Release") armed=false else
    armed=true release.Text="Confirm release & discard draft"
    task.delay(4,function() armed=false if release.Parent then release.Text="Release bay" end end)
   end
  end)
  local function refresh()
   local mine=pl:GetAttribute("Bay")
   header.Text=mine and string.format("ASSIGNED    /    BAY %02d",mine) or "SELECT A FREE BAY"
   for n,b in cells do
    local used=part:GetAttribute("Bay"..n)
    b.Text=string.format("%02d   %s",n,n==mine and "YOURS" or used and "VISIT" or "FREE")
    b.TextColor3=C(n==mine and gold or used and "8698a1" or ice)
   end
   go.Text=mine and "T2    /    Transfer to bay "..mine or "Select a bay above"
   release.Visible=mine~=nil
  end
  refresh()
  local a=part.AttributeChanged:Connect(refresh)
  local b=pl:GetAttributeChangedSignal("Bay"):Connect(refresh)
  s.Destroying:Connect(function()a:Disconnect() b:Disconnect()end)
 elseif index==100 then
  local header=tile(s,16,104,568,75,"AETHERIA CAPITAL REGISTRY",29,ice)
  local cells={}
  for n=13,16 do
   local slot=n-13
   local col=slot%2
   local row=math.floor(slot/2)
   local b=tile(s,32+col*276,196+row*150,260,134,"",22,white,"1b3240",function()
    if part:GetAttribute("Bay"..n) then tablet.close(true) send("Visit",n)
    elseif not pl:GetAttribute("Bay") then send("Claim",n) end
   end)
   b.TextWrapped=true
   cells[n]=b
  end
  local go=btn(518,"",function() if pl:GetAttribute("Bay") then depart("Go") end end)
  local release
  local armed=false
  release=btn(602,"Release capital bay",function()
   if armed then send("Release") armed=false else
    armed=true release.Text="Confirm release & discard draft"
    task.delay(4,function() armed=false if release.Parent then release.Text="Release capital bay" end end)
   end
  end)
  local function refresh()
   local mine=pl:GetAttribute("Bay")
   if mine and mine>=13 then
    header.Text=string.format("AETHERIA   /   CAPITAL BAY %02d",mine)
   elseif mine then
    header.Text=string.format("ASSIGNED   /   BAY %02d (STANDARD)",mine)
   else
    header.Text="AETHERIA CAPITAL REGISTRY   •   15×11×21"
   end
   for n,b in cells do
    local used=part:GetAttribute("Bay"..n)
    local st=n==mine and "YOURS" or used and "VISIT" or "FREE"
    b.Text=string.format("CAPITAL BAY %02d\n15 × 11 × 21  •  %s",n,st)
    b.TextColor3=C(n==mine and gold or used and "8698a1" or ice)
   end
   if mine and mine>=13 then
    go.Text="T2    /    Transfer to Capital Bay "..mine
   elseif mine then
    go.Text="T2    /    Transfer to bay "..mine
   else
    go.Text="Select a capital bay above"
   end
   release.Visible=mine~=nil
  end
  refresh()
  local a=part.AttributeChanged:Connect(refresh)
  local b=pl:GetAttributeChangedSignal("Bay"):Connect(refresh)
  s.Destroying:Connect(function()a:Disconnect() b:Disconnect()end)
 else
  local isCap=index>=13 and index<=16
  local retText=isCap and "T2    /    Return to Aetheria Registry" or "T2    /    Return to registry"
  if index~=pl:GetAttribute("Bay") then
   tile(s,16,110,568,66,isCap and string.format("CAPITAL BAY %02d   /   READ ONLY",index) or "VISITOR   /   READ ONLY",26,ice)
   btn(310,retText,function()depart("Return")end)
   return
  end
  local status=tile(s,16,102,568,56,"",isCap and 22 or 26,ice)
  local armed
  local assemble
  local function refreshLock()
   local locked=pl:GetAttribute("Assembled")
   local prefix=isCap and string.format("CAPITAL BAY %02d  •  ",index) or ""
   status.Text=prefix..(locked and "LOCKED    /    F  BOARD    +    O  LAUNCH" or "DRAFT    /    B  BUILD")
   assemble.Text=locked and "Assembled    /    Close to board" or "Assemble"
   assemble.TextColor3=C(locked and ice or gold)
  end
  assemble=btn(162,"Assemble",function()
   if pl:GetAttribute("Assembled") then tablet.close(false) else send("Assemble") end
  end)
  refreshLock()
  local link=pl:GetAttributeChangedSignal("Assembled"):Connect(refreshLock)
  s.Destroying:Connect(function()link:Disconnect()end)
  for i,row in {{"Save","Save blueprint"},{"Load","Load blueprint"},{"Example","Install sample skiff"},{"Clear","Clear deck + recover all"},{"Purchase","Find parts   /   T1 Exchange"},{"Return",retText}} do
   local b
   b=btn(241+(i-1)*74,row[2],function()
    if row[1]=="Return" then depart("Return") return end
    if armed==i then armed=nil send(row[1]) b.Text=row[2] return end
    armed=i b.Text="Confirm   /   "..row[2]
    task.delay(3,function()if armed==i then armed=nil end if b.Parent then b.Text=row[2] end end)
   end)
   b.Size=UDim2.fromOffset(536,65)
  end
 end
end

function D.init(signal,freeze,canResume)
 loadCapitalBlocks()
 local cats=(CB and CB.categories) or FALLBACK_CATS
 local allBlocks=(CB and CB.blocks) or FALLBACK_BLOCKS
 local byCat={}
 for _,cat in cats do byCat[cat.id]={} end
 for _,spec in allBlocks do
  if not byCat[spec.cat] then byCat[spec.cat]={} end
  table.insert(byCat[spec.cat],spec)
 end

 local gui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
 gui.ResetOnSpawn=false gui.IgnoreGuiInset=true gui.DisplayOrder=14

 local function styleGlass(a,strokeColor,alpha)
  a.BackgroundColor3=C("060d14") a.BackgroundTransparency=alpha or .18 a.BorderSizePixel=0
  local corner=Instance.new("UICorner",a) corner.CornerRadius=UDim.new(0,3)
  local stroke=Instance.new("UIStroke",a) stroke.Thickness=1 stroke.Color=C(strokeColor or ice) stroke.Transparency=.68
  return stroke
 end
 local function label(y,w,h,plain)
  local a=Instance.new("TextLabel",gui)
  a.AnchorPoint=Vector2.new(.5,.5) a.Position=UDim2.fromScale(.5,y)
  a.Size=UDim2.fromScale(w,h) a.TextColor3=C(ice) a.BackgroundColor3=C("060d14")
  a.Font=Enum.Font.GothamMedium a.TextScaled=true a.BorderSizePixel=0 a.Visible=false
  if not plain then styleGlass(a,ice,.2) end
  local limit=Instance.new("UITextSizeConstraint",a) limit.MaxTextSize=17
  return a
 end

 local hud=label(.062,.82,.048)
 local hint=label(.925,.88,.048)
 local fade=label(.5,1,1,true) fade.Text="" fade.ZIndex=4

 local ghost=Instance.new("Part")
 ghost.Name="BuildGhost"
 ghost.Anchored=true ghost.CanCollide=false ghost.CanTouch=false ghost.CanQuery=false
 ghost.CastShadow=false
 ghost.Size=V(2.94,2.94,2.94) ghost.Transparency=.52 ghost.Material=Enum.Material.ForceField

 -- Bright cyan 3D Forward Direction Arrow (shaft + dual angled chevron fins + tiny FWD tag)
 local ghostArrow=Instance.new("Model")
 ghostArrow.Name="BuildGhostArrow"
 local function arrowPart(name,size,cf,color)
  local a=Instance.new("Part")
  a.Name=name a.Anchored=true a.CanCollide=false a.CanTouch=false a.CanQuery=false
  a.CastShadow=false a.Material=Enum.Material.Neon a.Color=C(color or "00fff2")
  a.Transparency=.1 a.Size=size a.CFrame=cf a.Parent=ghostArrow
  return a
 end
 local arrowShaft=arrowPart("Shaft",V(.24,.24,1.35),F(0,0,0),"00fff2")
 arrowPart("FinL",V(.22,.22,.72),F(-.22,0,-.45)*CFrame.Angles(0,math.rad(-38),0),"00fff2")
 arrowPart("FinR",V(.22,.22,.72),F(.22,0,-.45)*CFrame.Angles(0,math.rad(38),0),"00fff2")
 ghostArrow.PrimaryPart=arrowShaft
 local arrowBb=Instance.new("BillboardGui",arrowShaft)
 arrowBb.Size=UDim2.fromOffset(44,18) arrowBb.StudsOffset=V(0,.85,0) arrowBb.AlwaysOnTop=true
 local arrowTxt=Instance.new("TextLabel",arrowBb)
 arrowTxt.BackgroundTransparency=1 arrowTxt.Size=UDim2.fromScale(1,1)
 arrowTxt.Text="FWD" arrowTxt.Font=Enum.Font.GothamBold arrowTxt.TextSize=11 arrowTxt.TextColor3=C("84fff8")

 local srcGhost=Instance.new("Part")
 srcGhost.Name="WireSourceGhost"
 srcGhost.Anchored=true srcGhost.CanCollide=false srcGhost.CanTouch=false srcGhost.CanQuery=false
 srcGhost.CastShadow=false
 srcGhost.Size=V(3.16,3.16,3.16) srcGhost.Transparency=.45 srcGhost.Material=Enum.Material.ForceField srcGhost.Color=C(gold)

 local activeKind,buildRot,cell,angle,camHeight,camDist=2,0,nil,0,16,20
 local activeCat=cats[1] and cats[1].id or "Structure"
 local moveUp,moveDown=false,false
 local wireMode,wireChannel,wireSrc=false,1,nil
 local wireFolder=nil
 local wireSig=""
 local wireHit=nil
 local chInfo={
  {label="CH 1",name="MINING",color="68ede7"},
  {label="CH 2",name="COFFEE LAB",color="ffb971"},
  {label="CH 3",name="DOORS / AUX",color="66e896"},
  {label="CH 4",name="WPN / SHIELD",color="c6a4ff"},
 }

 local function isDrillLocked(mKind)
  return GATED_DRILLS[mKind]==true and (pl:GetAttribute("ToolTier") or 1)<4 and (pl:GetAttribute("Stock"..mKind) or 0)==0
 end

 local function parseLinks(str)
  local out={}
  if type(str)~="string" or str=="" then return out end
  for token in string.gmatch(str,"[^;]+") do
   local s,d,ch=string.match(token,"^(%d+):(%d+):(%d+)$")
   if s and d and ch then
    table.insert(out,{tonumber(s),tonumber(d),tonumber(ch)})
   end
  end
  return out
 end

 local function clearWireVisuals()
  if wireFolder then wireFolder:Destroy() wireFolder=nil end
  wireSig=""
  srcGhost.Parent=nil
 end

 local function updateBanners()
  if not edit then return end
  local m=editMeta or bayMeta(pl:GetAttribute("Bay"))
  local bayTag=(m and m.capital) and string.format("CAPITAL BAY %02d  •  15×11×21",m.index) or (m and string.format("BAY %02d",m.index) or "BUILD DECK")
  if wireMode then
   local info=chInfo[wireChannel]
   local srcText=wireSrc and ("Source #"..wireSrc) or "Source: None (click helm/seat/button/sensor/timer)"
   hud.Text=bayTag.."  •  WIRE "..info.label.." "..info.name.."  •  "..srcText
   hud.TextColor3=C(info.color)
   hint.Text="Click Controller → Target to wire/toggle  •  1-4 Channel  •  RMB Clear  •  C Build Mode  •  B Exit"
  else
   local spec=activeKind>0 and getSpec(activeKind) or nil
   local selName=activeKind==0 and "REMOVE" or (spec and spec.name or ("Block #"..activeKind))
   local deg=(buildRot%4)*90
   hud.Text=bayTag.."  •  "..selName.."  •  ROT "..deg.."°  •  C Wire channels"
   hud.TextColor3=C(activeKind==0 and red or ice)
   hint.Text="Click deck/face  •  R Rotate 90°  •  A/D Orbit  •  W/S or Space/Ctrl Up/Down  •  Scroll Zoom  •  1-9,0 Quick  •  C Wire  •  B Exit"
  end
 end

 local oldFov,oldIcon

 -- === LEFT-HAND SPACE ENGINEERS-GRADE MEGA-EDITOR PANEL (Width ~21%) ===
 local PANEL_X,PANEL_W=.015,.21

 -- Action row: WIRE [C]  |  REMOVE [5]  |  ROT [R]: 0°
 local actionBar=Instance.new("Frame",gui)
 actionBar.BackgroundTransparency=1 actionBar.BorderSizePixel=0
 actionBar.Position=UDim2.fromScale(PANEL_X,.104) actionBar.Size=UDim2.fromScale(PANEL_W,.042)
 actionBar.Visible=false

 local function makeActionBtn(x,w,txt,col)
  local b=Instance.new("TextButton",actionBar)
  b.Text=txt b.TextScaled=true b.Font=Enum.Font.GothamBold b.Modal=true b.AutoButtonColor=false
  b.Position=UDim2.fromScale(x,0) b.Size=UDim2.fromScale(w,1)
  local st=styleGlass(b,col,.18)
  local lim=Instance.new("UITextSizeConstraint",b) lim.MaxTextSize=13
  return b,st
 end

 local wireToggle,wireToggleStroke=makeActionBtn(0,.35,"WIRE [C]",ice)
 local removeBtn,removeBtnStroke=makeActionBtn(.365,.335,"REMOVE [5]",red)
 local rotBtn,rotBtnStroke=makeActionBtn(.715,.285,"ROT [R]: 0°",gold)

 -- Channel pills row (visible only in Wire Mode)
 local chBar=Instance.new("Frame",gui)
 chBar.BackgroundTransparency=1 chBar.BorderSizePixel=0
 chBar.Position=UDim2.fromScale(PANEL_X,.152) chBar.Size=UDim2.fromScale(PANEL_W,.036)
 chBar.Visible=false
 local chButtons,chStrokes={},{}
 for ch=1,4 do
  local b=Instance.new("TextButton",chBar)
  b.Text=chInfo[ch].label b.TextScaled=true b.Font=Enum.Font.GothamBold b.Modal=true b.AutoButtonColor=false
  b.Size=UDim2.fromScale(.238,1) b.Position=UDim2.fromScale((ch-1)*.254,0)
  chStrokes[ch]=styleGlass(b,chInfo[ch].color,.2)
  local lim=Instance.new("UITextSizeConstraint",b) lim.MaxTextSize=12
  chButtons[ch]=b
 end

 -- 4×2 Category Tab Grid
 local catBar=Instance.new("Frame",gui)
 catBar.BackgroundTransparency=1 catBar.BorderSizePixel=0
 catBar.Position=UDim2.fromScale(PANEL_X,.152) catBar.Size=UDim2.fromScale(PANEL_W,.070)
 catBar.Visible=false
 local catButtons,catStrokes={},{}

 -- Scrollable dark-glass block list
 local tools=Instance.new("ScrollingFrame",gui)
 tools.Position=UDim2.fromScale(PANEL_X,.228) tools.Size=UDim2.fromScale(PANEL_W,.645)
 tools.Visible=false
 tools.ScrollBarThickness=4 tools.ScrollBarImageColor3=C(ice) tools.ScrollBarImageTransparency=.4
 tools.BorderSizePixel=0 tools.CanvasSize=UDim2.fromOffset(0,0)
 tools.ScrollingDirection=Enum.ScrollingDirection.Y
 styleGlass(tools,"9fd0de",.24)

 local rowWidgets={}
 local displayedIds={}

 local function layoutPanel()
  if wireMode then
   chBar.Visible=edit
   catBar.Position=UDim2.fromScale(PANEL_X,.194)
   tools.Position=UDim2.fromScale(PANEL_X,.270)
   tools.Size=UDim2.fromScale(PANEL_W,.603)
  else
   chBar.Visible=false
   catBar.Position=UDim2.fromScale(PANEL_X,.152)
   tools.Position=UDim2.fromScale(PANEL_X,.228)
   tools.Size=UDim2.fromScale(PANEL_W,.645)
  end
 end

 local function refreshHeader()
  local removing=(not wireMode) and activeKind==0
  wireToggle.Text=wireMode and "WIRE ON" or "WIRE [C]"
  wireToggle.BackgroundColor3=C(wireMode and "173642" or "060d14")
  wireToggle.BackgroundTransparency=wireMode and .06 or .18
  wireToggle.TextColor3=C(wireMode and chInfo[wireChannel].color or ice)
  wireToggleStroke.Color=C(wireMode and chInfo[wireChannel].color or ice)
  wireToggleStroke.Transparency=wireMode and .08 or .68

  removeBtn.Text="REMOVE [5]"
  removeBtn.BackgroundColor3=C(removing and "4d1919" or "060d14")
  removeBtn.BackgroundTransparency=removing and .06 or .18
  removeBtn.TextColor3=C(removing and "fff0ee" or "ff8a7e")
  removeBtnStroke.Color=C(red)
  removeBtnStroke.Transparency=removing and .08 or .58

  local deg=(buildRot%4)*90
  rotBtn.Text="ROT [R]: "..deg.."°"
  rotBtn.BackgroundColor3=C("060d14")
  rotBtn.TextColor3=C(gold)
  rotBtnStroke.Color=C(gold)
  rotBtnStroke.Transparency=.45

  for ch,b in chButtons do
   local active=wireChannel==ch
   local col=chInfo[ch].color
   b.BackgroundColor3=C(active and col or "060d14")
   b.BackgroundTransparency=active and .08 or .22
   b.TextColor3=C(active and "08131a" or col)
   chStrokes[ch].Color=C(col)
   chStrokes[ch].Transparency=active and .08 or .58
  end

  for _,cat in cats do
   local b=catButtons[cat.id]
   local st=catStrokes[cat.id]
   if b and st then
    local active=(not wireMode) and activeCat==cat.id
    local col=cat.color or ice
    b.BackgroundColor3=C(active and col or "09131d")
    b.BackgroundTransparency=active and .10 or .24
    b.TextColor3=C(active and "08131a" or col)
    st.Color=C(col)
    st.Transparency=active and .08 or .58
   end
  end
 end

 local function refreshRows()
  for _,w in rowWidgets do
   local spec=w.spec
   local id=spec.id
   local count=pl:GetAttribute("Stock"..id) or 0
   local locked=isDrillLocked(id)
   local active=(not wireMode) and activeKind==id
   local accent=spec.accent or ice

   w.btn.BackgroundColor3=C(active and "7ee5d5" or "0a1520")
   w.btn.BackgroundTransparency=active and .08 or .28
   w.stroke.Color=C(active and ice or locked and red or accent)
   w.stroke.Transparency=active and .08 or (locked and .25 or .72)
   w.bar.BackgroundColor3=C(locked and red or accent)

   local hTag=HOTKEY_TAG[id]
   w.name.Text=(hTag and ("["..hTag.."] ") or "")..spec.name
   w.name.TextColor3=C(active and "08131a" or locked and "ffaa88" or count==0 and "738694" or white)

   w.fp.Text=footprintLabel(spec)
   w.fp.TextColor3=C(active and "0d2a2f" or "8fa8b5")
   w.fp.BackgroundColor3=C(active and "9ff2e4" or "122230")

   if locked then
    w.stock.Text="T4"
    w.stock.TextColor3=C(active and "08131a" or "ff9b54")
    w.stock.BackgroundColor3=C(active and "ff9b54" or "3d1e14")
    w.stock.BackgroundTransparency=active and .05 or .18
   else
    w.stock.Text="x"..count
    w.stock.TextColor3=C(active and "08131a" or count==0 and "6e818d" or ice)
    w.stock.BackgroundColor3=C("060d14")
    w.stock.BackgroundTransparency=1
   end
  end
 end

 local function refreshAll()
  layoutPanel()
  refreshHeader()
  refreshRows()
 end

 local function rebuildCategory()
  for _,w in rowWidgets do
   if w.btn then w.btn:Destroy() end
  end
  table.clear(rowWidgets)
  table.clear(displayedIds)

  local list=byCat[activeCat] or {}
  local rowH,stride=36,40
  tools.CanvasSize=UDim2.fromOffset(0,#list*stride+8)
  tools.CanvasPosition=Vector2.new(0,0)

  for i,spec in list do
   displayedIds[spec.id]=true
   local accent=spec.accent or ice
   local row=Instance.new("TextButton",tools)
   row.Text="" row.Modal=true row.AutoButtonColor=false
   row.Size=UDim2.new(1,-10,0,rowH) row.Position=UDim2.fromOffset(4,(i-1)*stride+4)
   local st=styleGlass(row,accent,.28)

   local bar=Instance.new("Frame",row)
   bar.BorderSizePixel=0 bar.BackgroundColor3=C(accent) bar.Size=UDim2.new(0,4,1,0)

   local nameLbl=Instance.new("TextLabel",row)
   nameLbl.BackgroundTransparency=1
   nameLbl.Position=UDim2.fromOffset(10,0)
   nameLbl.Size=UDim2.new(1,-104,1,0)
   nameLbl.Font=Enum.Font.GothamMedium nameLbl.TextSize=12
   nameLbl.TextXAlignment=Enum.TextXAlignment.Left
   nameLbl.TextTruncate=Enum.TextTruncate.AtEnd
   nameLbl.TextColor3=C(white)

   local fpLbl=Instance.new("TextLabel",row)
   fpLbl.BorderSizePixel=0
   fpLbl.AnchorPoint=Vector2.new(1,.5)
   fpLbl.Position=UDim2.new(1,-42,.5,0)
   fpLbl.Size=UDim2.fromOffset(48,18)
   fpLbl.Font=Enum.Font.GothamBold fpLbl.TextSize=9
   fpLbl.TextColor3=C("8fa8b5") fpLbl.BackgroundColor3=C("122230")
   Instance.new("UICorner",fpLbl).CornerRadius=UDim.new(0,3)

   local stockLbl=Instance.new("TextLabel",row)
   stockLbl.BorderSizePixel=0
   stockLbl.AnchorPoint=Vector2.new(1,.5)
   stockLbl.Position=UDim2.new(1,-5,.5,0)
   stockLbl.Size=UDim2.fromOffset(33,18)
   stockLbl.Font=Enum.Font.GothamBold stockLbl.TextSize=10
   stockLbl.TextXAlignment=Enum.TextXAlignment.Center
   stockLbl.TextColor3=C(ice) stockLbl.BackgroundTransparency=1
   Instance.new("UICorner",stockLbl).CornerRadius=UDim.new(0,3)

   row.Activated:Connect(function()
    activeKind=spec.id
    if wireMode then
     wireMode=false wireSrc=nil wireHit=nil clearWireVisuals()
    end
    refreshAll()
    updateBanners()
   end)

   table.insert(rowWidgets,{
    spec=spec,btn=row,stroke=st,bar=bar,name=nameLbl,fp=fpLbl,stock=stockLbl,
   })
  end
  refreshRows()
 end

 local function setWireMode(on)
  if wireMode==on then return end
  wireMode=on
  wireSrc=nil
  wireHit=nil
  if not on then clearWireVisuals() end
  ghostArrow.Parent=nil
  refreshAll()
  updateBanners()
 end

 local function rotateBuild()
  buildRot=(buildRot+1)%4
  refreshHeader()
  updateBanners()
 end

 wireToggle.Activated:Connect(function()
  if edit then setWireMode(not wireMode) end
 end)
 removeBtn.Activated:Connect(function()
  if not edit then return end
  activeKind=0
  if wireMode then setWireMode(false) else refreshAll() updateBanners() end
 end)
 rotBtn.Activated:Connect(function()
  if edit then rotateBuild() end
 end)
 for ch=1,4 do
  chButtons[ch].Activated:Connect(function()
   wireChannel=ch refreshHeader() updateBanners()
  end)
 end

 -- Build 4×2 category tabs
 for idx,cat in cats do
  local col=(idx-1)%4
  local row=math.floor((idx-1)/4)
  local b=Instance.new("TextButton",catBar)
  b.Text=catShort(cat) b.TextScaled=true b.Font=Enum.Font.GothamBold b.Modal=true b.AutoButtonColor=false
  b.Size=UDim2.fromScale(.241,.465)
  b.Position=UDim2.fromScale(col*.253,row*.535)
  catStrokes[cat.id]=styleGlass(b,cat.color or ice,.24)
  local lim=Instance.new("UITextSizeConstraint",b) lim.MaxTextSize=12
  b.Activated:Connect(function()
   activeCat=cat.id
   if wireMode then
    wireMode=false wireSrc=nil wireHit=nil clearWireVisuals()
   end
   rebuildCategory()
   refreshAll()
   updateBanners()
  end)
  catButtons[cat.id]=b
 end

 -- Live stock & ToolTier listeners (refresh visible category rows without leaking)
 for _,spec in allBlocks do
  local id=spec.id
  pl:GetAttributeChangedSignal("Stock"..id):Connect(function()
   if edit and displayedIds[id] then refreshRows() end
  end)
 end
 pl:GetAttributeChangedSignal("ToolTier"):Connect(function()
  if edit then refreshRows() end
 end)

 rebuildCategory()

 local elev=Instance.new("Frame",gui)
 elev.BackgroundTransparency=1 elev.Size=UDim2.fromScale(.075,.145) elev.Position=UDim2.fromScale(.905,.425) elev.Visible=false
 local function elevBtn(y,txt,setFn)
  local b=Instance.new("TextButton",elev)
  b.Text=txt b.TextScaled=true b.Font=Enum.Font.GothamBold b.TextColor3=C(ice) b.Modal=true b.AutoButtonColor=false
  b.Size=UDim2.fromScale(1,.44) b.Position=UDim2.fromScale(0,y)
  local st=styleGlass(b,ice,.2)
  Instance.new("UITextSizeConstraint",b).MaxTextSize=15
  local function set(on)
   setFn(on)
   b.BackgroundColor3=C(on and "173642" or "060d14")
   st.Transparency=on and .18 or .72
  end
  b.MouseButton1Down:Connect(function()set(true)end)
  b.MouseButton1Up:Connect(function()set(false)end)
  b.MouseLeave:Connect(function()set(false)end)
  return set
 end
 local setUp=elevBtn(0,"▲ UP",function(on)moveUp=on end)
 local setDown=elevBtn(.56,"▼ DOWN",function(on)moveDown=on end)

 local function stop()
  if edit then
   local cam=workspace.CurrentCamera
   cam.CameraType=Enum.CameraType.Custom cam.FieldOfView=oldFov
   pl.CameraMode=Enum.CameraMode.LockFirstPerson input.MouseIconEnabled=oldIcon
   cas:UnbindAction("BayEdit")
  end
  setUp(false) setDown(false)
  clearWireVisuals()
  wireMode=false wireSrc=nil wireHit=nil editMeta=nil
  edit=false actionBar.Visible=false chBar.Visible=false catBar.Visible=false tools.Visible=false elev.Visible=false
  pl:SetAttribute("Editing",nil)
  ghost.Parent=nil ghostArrow.Parent=nil hud.Visible=false hint.Visible=false
  prompts.Enabled=canResume()
 end

 local function nearby()
  local i=pl:GetAttribute("Bay")
  local r=pl.Character and pl.Character.PrimaryPart
  if pl:GetAttribute("Assembled") or not i or not r or r.Anchored then return nil end
  local m=bayMeta(i)
  if not m then return nil end
  local c,nd=m.center,m.nearDist
  if math.abs(r.Position.X-c.X)<nd[1] and math.abs(r.Position.Y-m.checkY)<nd[2] and math.abs(r.Position.Z-c.Z)<nd[3] then
   return m
  end
  return nil
 end

 local function getModuleBounds(frame)
  local mins,maxs,kinds={},{},{}
  if not frame then return {},{},{} end
  for _,p in frame:GetChildren() do
   if p:IsA("BasePart") then
    local idx=p:GetAttribute("Module")
    if idx then
     local half=p.Size*.5
     local pmin=p.Position-half
     local pmax=p.Position+half
     local curMin=mins[idx]
     local curMax=maxs[idx]
     if curMin then
      mins[idx]=V(math.min(curMin.X,pmin.X),math.min(curMin.Y,pmin.Y),math.min(curMin.Z,pmin.Z))
      maxs[idx]=V(math.max(curMax.X,pmax.X),math.max(curMax.Y,pmax.Y),math.max(curMax.Z,pmax.Z))
     else
      mins[idx]=pmin maxs[idx]=pmax
     end
     kinds[idx]=p:GetAttribute("ModuleKind") or kinds[idx]
    end
   end
  end
  local centers,sizes={},{}
  for idx,mn in mins do
   local mx=maxs[idx]
   centers[idx]=(mn+mx)*.5
   sizes[idx]=mx-mn
  end
  return centers,sizes,kinds
 end

 local function renderWireVisuals(frame,centers)
  local raw=frame and frame:GetAttribute("Wiring") or ""
  local count=0
  for _ in centers do count+=1 end
  local sig=raw.."|"..count.."|"..tostring(wireSrc or 0)
  if sig==wireSig then return end
  wireSig=sig
  if wireFolder then wireFolder:Destroy() wireFolder=nil end
  if not frame then return end
  wireFolder=Instance.new("Folder")
  wireFolder.Name="WireVisuals"
  wireFolder.Parent=workspace
  local links=parseLinks(raw)
  for _,l in links do
   local a,b=centers[l[1]],centers[l[2]]
   local info=chInfo[l[3]]
   if a and b and info then
    local diff=b-a
    local dist=diff.Magnitude
    if dist>.05 then
     local beam=Instance.new("Part")
     beam.Anchored=true beam.CanCollide=false beam.CanTouch=false beam.CanQuery=false
     beam.CastShadow=false beam.Material=Enum.Material.Neon
     beam.Color=C(info.color) beam.Transparency=.15
     beam.Size=V(.16,.16,dist)
     beam.CFrame=CFrame.lookAt((a+b)*.5,b)
     beam.Parent=wireFolder
     for _,pt in {a,b} do
      local node=Instance.new("Part")
      node.Shape=Enum.PartType.Ball node.Anchored=true node.CanCollide=false node.CanTouch=false node.CanQuery=false
      node.CastShadow=false node.Material=Enum.Material.Neon
      node.Color=C(info.color) node.Size=V(.42,.42,.42) node.Position=pt
      node.Parent=wireFolder
     end
    end
   end
  end
 end

 input.InputBegan:Connect(function(k,used)
  if used or travel or not canResume() then return end
  if k.KeyCode==Enum.KeyCode.B then
   if edit then stop() elseif prompts.Enabled then
    local m=nearby()
    if m then
     local cam=workspace.CurrentCamera
     oldFov=cam.FieldOfView oldIcon=input.MouseIconEnabled
     freeze("BayEdit") pl.CameraMode=Enum.CameraMode.Classic
     cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=72
     input.MouseIconEnabled=true
     editMeta=m
     camDist=m.capital and 42 or 20
     camHeight=m.capital and 24 or 16
     edit=true pl:SetAttribute("Editing",true) prompts.Enabled=false hud.Visible=true hint.Visible=true
     wireMode=false wireSrc=nil wireHit=nil
     actionBar.Visible=true catBar.Visible=true tools.Visible=true elev.Visible=true
     rebuildCategory()
     refreshAll()
     updateBanners()
    end
   end
  elseif edit then
   if k.KeyCode==Enum.KeyCode.C then
    setWireMode(not wireMode)
    return
   end
   if k.KeyCode==Enum.KeyCode.R and not wireMode then
    rotateBuild()
    return
   end
   if wireMode then
    if k.KeyCode==Enum.KeyCode.One then wireChannel=1 refreshHeader() updateBanners() return
    elseif k.KeyCode==Enum.KeyCode.Two then wireChannel=2 refreshHeader() updateBanners() return
    elseif k.KeyCode==Enum.KeyCode.Three then wireChannel=3 refreshHeader() updateBanners() return
    elseif k.KeyCode==Enum.KeyCode.Four then wireChannel=4 refreshHeader() updateBanners() return
    end
    if k.UserInputType==Enum.UserInputType.MouseButton2 then
     wireSrc=nil wireSig="" updateBanners() return
    end
    if k.UserInputType==Enum.UserInputType.MouseButton1 and wireHit then
     local mIdx,mKind=wireHit[1],wireHit[2]
     if isController(mKind) then
      wireSrc=mIdx wireSig="" updateBanners()
     elseif isControllable(mKind) and wireSrc then
      signal:FireServer("Dock","Wire",0,{wireSrc,mIdx,wireChannel})
     elseif isControllable(mKind) and not wireSrc then
      hint.Text="Select a Controller (helm, seat, button, sensor, or timer) first before wiring a target."
     end
    end
   else
    local hk=HOTKEYS[k.KeyCode.Name]
    if hk~=nil then
     activeKind=hk
     if hk>0 then
      local spec=getSpec(hk)
      if spec and spec.cat and spec.cat~=activeCat and byCat[spec.cat] then
       activeCat=spec.cat
       rebuildCategory()
      end
     end
     refreshAll()
     updateBanners()
    end
    if cell and k.UserInputType==Enum.UserInputType.MouseButton1 then
     signal:FireServer("Dock","Edit",0,{cell.X,cell.Y,cell.Z,activeKind,buildRot})
    end
   end
  end
 end)

 input.InputChanged:Connect(function(k,used)
  if not edit or used then return end
  if k.UserInputType==Enum.UserInputType.MouseWheel then
   local m=editMeta or bayMeta(pl:GetAttribute("Bay"))
   local step=(m and m.capital) and 4.0 or 2.2
   local mn=(m and m.minDist) or 13
   local mx=(m and m.maxDist) or 34
   camDist=math.clamp(camDist-k.Position.Z*step,mn,mx)
  end
 end)

 run.RenderStepped:Connect(function(dt)
  if not edit then return end
  local m=nearby()
  if not m or not canResume() then stop() return end
  editMeta=m
  local hDir=((input:IsKeyDown(Enum.KeyCode.Q) or input:IsKeyDown(Enum.KeyCode.A)) and 1 or 0)-((input:IsKeyDown(Enum.KeyCode.E) or input:IsKeyDown(Enum.KeyCode.D)) and 1 or 0)
  local vDir=((moveUp or input:IsKeyDown(Enum.KeyCode.Space) or input:IsKeyDown(Enum.KeyCode.W)) and 1 or 0)-((moveDown or input:IsKeyDown(Enum.KeyCode.LeftControl) or input:IsKeyDown(Enum.KeyCode.F) or input:IsKeyDown(Enum.KeyCode.S)) and 1 or 0)
  angle+=dt*1.7*hDir
  camHeight=math.clamp(camHeight+dt*(m.capital and 28 or 18)*vDir,3,m.maxH)
  local cam=workspace.CurrentCamera
  local center=m.center
  cam.CFrame=F(center+V(camDist*math.sin(angle),camHeight,camDist*math.cos(angle)),center+V(0,math.clamp(camHeight*.48,2,m.capital and 22 or 16),0))
  cam.Focus=F(center)
  input.MouseBehavior=Enum.MouseBehavior.Default
  local mouse=input:GetMouseLocation()
  local pointer=cam:ViewportPointToRay(mouse.X,mouse.Y)
  cell=nil wireHit=nil ghost.Parent=nil ghostArrow.Parent=nil
  local fleet=workspace:FindFirstChild("Ships")
  local frame=fleet and fleet:FindFirstChild("Ship "..pl.UserId)
  local hit
  if frame then
   local params=RaycastParams.new() params.FilterType=Enum.RaycastFilterType.Include params.FilterDescendantsInstances={frame}
   hit=workspace:Raycast(pointer.Origin,pointer.Direction*(m.capital and 220 or 90),params)
  end
  if wireMode then
   local centers,sizes,kinds=getModuleBounds(frame)
   if wireSrc and not centers[wireSrc] then wireSrc=nil updateBanners() end
   renderWireVisuals(frame,centers)
   if wireSrc and centers[wireSrc] then
    local ss=sizes[wireSrc] or V(3,3,3)
    srcGhost.Position=centers[wireSrc]
    srcGhost.Size=ss+V(.24,.24,.24)
    srcGhost.Parent=workspace
   else
    srcGhost.Parent=nil
   end
   if hit then
    local mIdx=hit.Instance:GetAttribute("Module")
    local mKind=hit.Instance:GetAttribute("ModuleKind")
    if mIdx and mKind and (isController(mKind) or isControllable(mKind)) then
     wireHit={mIdx,mKind}
     if centers[mIdx] then
      local hs=sizes[mIdx] or V(3,3,3)
      ghost.Position=centers[mIdx]
      ghost.Size=hs+V(.12,.12,.12)
      ghost.Color=C(isController(mKind) and gold or chInfo[wireChannel].color)
      ghost.Parent=workspace
     end
    end
   end
   return
  end

  local removing=activeKind==0
  local sx,sy,sz=blockSize(activeKind,buildRot)
  if hit then
   local at=hit.Instance:GetAttribute("Cell")
   if not at then return end
   local n=hit.Normal
   local side=math.abs(n.X)>math.max(math.abs(n.Y),math.abs(n.Z)) and V(math.sign(n.X),0,0) or math.abs(n.Y)>math.abs(n.Z) and V(0,math.sign(n.Y),0) or V(0,0,math.sign(n.Z))
   cell=removing and at or at+side
   if not removing then
    if side.X<0 and sx>1 then cell-=V(sx-1,0,0) end
    if side.Y<0 and sy>1 then cell-=V(0,sy-1,0) end
    if side.Z<0 and sz>1 then cell-=V(0,0,sz-1) end
   end
  elseif not removing and pointer.Direction.Y<-.01 then
   local t=(m.floorY-pointer.Origin.Y)/pointer.Direction.Y
   local pos=(pointer.Origin+pointer.Direction*t-center)/3
   cell=V(math.round(pos.X),0,math.round(pos.Z))
  end
  if not cell then return end
  local lx,ly,lz=m.lim[1],m.lim[2],m.lim[3]
  if removing then
   if math.abs(cell.X)>lx or math.abs(cell.Z)>lz or cell.Y<0 or cell.Y>ly then cell=nil return end
   ghost.Position=center+cell*3
   ghost.Size=V(3.08,3.08,3.08)
   ghost.Color=C(red)
   ghost.Parent=workspace
   return
  end
  if cell.X<-lx or cell.X+sx-1>lx or cell.Y<0 or cell.Y+sy-1>ly or cell.Z<-lz or cell.Z+sz-1>lz then
   cell=nil return
  end

  local gw=sx*3-.06
  local gh=sy*3-.06
  local gd=sz*3-.06
  local yOff=0
  if FLOOR_THIN[activeKind] then
   gh=.56 yOff=-1.22
  elseif WALL_THIN[activeKind] then
   if (buildRot%2)==1 then gw=.56 else gd=.56 end
  end
  local gPos=center+V((cell.X+(sx-1)*.5)*3,(cell.Y+(sy-1)*.5)*3+yOff,(cell.Z+(sz-1)*.5)*3)
  ghost.Position=gPos
  ghost.Size=V(gw,gh,gd)
  local unavailable=(pl:GetAttribute("Stock"..activeKind) or 0)==0 or isDrillLocked(activeKind)
  ghost.Color=C(unavailable and red or ice)
  ghost.Parent=workspace

  -- Position bright cyan Forward Direction Arrow pointing in CB.forwardDir(buildRot)
  local fdx,fdz=blockForward(buildRot)
  local fwd=V(fdx,0,fdz)
  local frontDist=(math.abs(fdx)>0 and gw or gd)*.5+.85
  local arrowPos=V(gPos.X,center.Y+(cell.Y+(sy-1)*.5)*3,gPos.Z)+fwd*frontDist
  ghostArrow:PivotTo(CFrame.lookAt(arrowPos,arrowPos+fwd))
  ghostArrow.Parent=workspace
 end)

 signal.OnClientEvent:Connect(function(_,key,data)
  if key~="Transfer" or travel then return end
  stop() travel=true prompts.Enabled=false freeze("T2")
  local cam=workspace.CurrentCamera
  local char=pl.Character
  local cab=Instance.new("Model",workspace)
  local function panel(x,y,z,w,h,d,c,lit)
   local a=Instance.new("Part")
   a.Size=V(w,h,d) a.Anchored=true a.CanCollide=false a.CanTouch=false a.CanQuery=false
   a.CastShadow=false a.Color=C(c) a.Material=lit and Enum.Material.Neon or Enum.Material.Metal
   a.CFrame=F(x,y,z) a.Parent=cab
  end
  for _,s in {-1,1} do
   panel(0,s*4,-4,20,2.35,.8,"182632")
   panel(0,s*2.88,-3.48,18,.1,.23,"aa774a")
   panel(0,s*2.71,-3.7,18,.05,.16,ice,true)
   panel(s*5,0,-4,1.45,7,.8,"263e4d")
   panel(s*4.32,0,-3.5,.1,6,.22,gold,true)
   for i=-3,3 do panel(s*4.68,i*.72,-3.51,.18,.18,.18,"7a9095") end
  end
  panel(0,-2.14,-3.42,12,.14,.16,"a8b8ba")
  cab.WorldPivot=F()
  cam.CameraType=Enum.CameraType.Scriptable
  fade.Visible=true hud.Visible=true hint.Visible=true
  local isCap=(data[2] or 0)>=13
  hud.Text=data[3] and (isCap and "T2    /    AETHERIA" or "T2    /    ARRIVALS") or string.format(isCap and "T2    /    CAPITAL BAY %02d" or "T2    /    BAY %02d",data[2])
  local function ease(t) t=math.clamp(t,0,1) return t*t*(3-2*t) end
  repeat
   local t=workspace:GetServerTimeNow()-data[4]
   local u=data[3] and 5-t or t
   local x=46+(data[1]-46)*ease((u-1.25)/3.2)
   local y=1537+53*(1-ease((u-.35)/1.1))
   cam.CFrame=F(x,y,-451)
   cam.Focus=F(x,y,-467)
   cab:PivotTo(cam.CFrame)
   hint.Text=u<1.3 and "VERTICAL SHAFT    /    D 06" or "CROSS LINE    /    "..math.floor(math.abs(x-46)).." SU"
   fade.BackgroundTransparency=math.min(ease((t-.05)/.45),ease((4.98-t)/.52))
   run.RenderStepped:Wait()
  until t>=5.12 or char~=pl.Character
  cab:Destroy()
  cam.CameraType=Enum.CameraType.Custom
  cas:UnbindAction("T2")
  hud.Visible=false hint.Visible=false fade.Visible=false travel=false prompts.Enabled=canResume()
 end)
end
return D
