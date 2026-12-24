local D={}
local pl=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local prompts=game:GetService("ProximityPromptService")
local cas=game:GetService("ContextActionService")
local rep=game:GetService("ReplicatedStorage")
local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local ice,white,gold,red="84f5ed","eef1e8","ffb967","ff6758"
local amber,green,ghostRed,brass,sakura="ffb971","66e896","ff5a52","d99242","ff9ed2"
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
 {id="Propulsion",label="PROPULSION & WARP",short="PROP",color="ffb967"},
 {id="Command",label="BRIDGE & CREW",short="CMD",color="84f5ed"},
 {id="Weapons",label="WEAPONS & SHIELDS",short="WPN",color="ff6758"},
 {id="Life",label="LIFE & PRESSURIZATION",short="LIFE",color="7ec8e3"},
 {id="Industry",label="MINING & INDUSTRY",short="IND",color="d2a97e"},
 {id="Logic",label="LOGIC & ALARMS",short="LOG",color="c6a4ff"},
}

local FALLBACK_BLOCKS={
 {id=1,name="Hull plate",cat="Structure",sx=1,sy=1,sz=1,airtight=true,accent="a8d5e5"},
 {id=2,name="Cockpit",cat="Command",sx=1,sy=2,sz=1,role="helm",conveyor=true,accent="84f5ed"},
 {id=3,name="Reactor",cat="Propulsion",sx=1,sy=1,sz=1,role="engine",accent="84f5ed"},
 {id=4,name="Gyroscope",cat="Propulsion",sx=1,sy=1,sz=1,role="gyro",accent="84f5ed"},
 {id=5,name="Retro thruster",cat="Propulsion",sx=1,sy=1,sz=1,role="retro",accent="ffb967"},
 {id=6,name="O2 tank",cat="Life",sx=1,sy=1,sz=1,role="o2",accent="7ec8e3"},
 {id=7,name="Fuel tank",cat="Life",sx=1,sy=1,sz=1,role="fuel",accent="ffb967"},
 {id=8,name="Cargo pod",cat="Industry",sx=1,sy=1,sz=1,role="cargo",conveyor=true,accent="c0743f"},
 {id=9,name="Mining drill",cat="Industry",sx=1,sy=1,sz=1,role="drill",requiresTool=4,conveyor=true,accent="68ede7"},
 {id=10,name="Battery pack",cat="Power",sx=1,sy=1,sz=1,role="battery",accent="66e896"},
 {id=11,name="Solar generator",cat="Power",sx=1,sy=1,sz=1,role="generator",accent="66e896"},
 {id=12,name="Crew seat",cat="Command",sx=1,sy=1,sz=1,role="crewSeat",accent="84f5ed"},
 {id=13,name="Coffee roaster",cat="Industry",sx=1,sy=1,sz=1,role="roaster",conveyor=true,accent="ffb971"},
 {id=14,name="Grinder & infuser",cat="Industry",sx=1,sy=1,sz=1,role="infuser",conveyor=true,accent="c6a4ff"},
 {id=15,name="Spotlight array",cat="Logic",sx=1,sy=1,sz=1,role="spotlight",accent="66e896"},
 {id=16,name="Armor wing",cat="Structure",sx=1,sy=1,sz=1,accent="a8d5e5"},
 {id=17,name="Shield capacitor",cat="Weapons",sx=1,sy=1,sz=1,role="shield",accent="c6a4ff"},
 {id=18,name="Micro Hull Tile",cat="Structure",sx=1,sy=1,sz=1,scale="micro",airtight=true,accent="84f5ed"},
 {id=32,name="Pressurized Airlock Door",cat="Structure",sx=1,sy=2,sz=1,role="door",airtight=true,accent="84f5ed"},
 {id=34,name="Small Landing Gear",cat="Structure",sx=1,sy=1,sz=1,scale="micro",role="landingGear",accent="ffb967"},
 {id=101,name="Conveyor Pipe Straight",cat="Industry",sx=1,sy=1,sz=1,scale="micro",role="pipe",conveyor=true,isPipe=true,accent="ffb967"},
 {id=102,name="Conveyor Pipe Elbow 90°",cat="Industry",sx=1,sy=1,sz=1,scale="micro",role="pipe",conveyor=true,isPipe=true,accent="ffb967"},
 {id=103,name="Conveyor Pipe T-Junction",cat="Industry",sx=1,sy=1,sz=1,scale="micro",role="pipe",conveyor=true,isPipe=true,accent="ffb967"},
 {id=104,name="Conveyor 6-Way Hub",cat="Industry",sx=1,sy=1,sz=1,scale="micro",role="pipe",conveyor=true,isPipe=true,accent="ffb967"},
 {id=105,name="Conveyor Sorter / Valve",cat="Industry",sx=1,sy=1,sz=1,scale="micro",role="pipe",conveyor=true,isPipe=true,accent="84f5ed"},
 {id=106,name="Neon Accent Strip",cat="Command",sx=1,sy=1,sz=1,scale="micro",role="decor",isDecor=true,decorSize="1×1",accent="84f5ed"},
 {id=107,name="Sakura Bonsai Pod",cat="Command",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="ff9ed2"},
 {id=108,name="Holo Art Frame",cat="Command",sx=1,sy=1,sz=1,scale="micro",role="decor",isDecor=true,decorSize="1×1",accent="c6a4ff"},
 {id=109,name="Crew Lounge Chair",cat="Command",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="ffb971"},
 {id=110,name="Wall Gear Locker",cat="Command",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="84f5ed"},
 {id=111,name="Captain's Lounge Sofa",cat="Command",sx=2,sy=1,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="ffb971"},
 {id=112,name="Holo Galaxy Table",cat="Command",sx=2,sy=1,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="84f5ed"},
 {id=113,name="Zen Sakura Bio-Dome",cat="Command",sx=2,sy=2,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="ff9ed2"},
 {id=114,name="Espresso Lounge Bar",cat="Command",sx=2,sy=1,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="ffb971"},
 {id=115,name="Starlight Deck Rug",cat="Command",sx=2,sy=1,sz=2,scale="micro",role="decor",isDecor=true,decorSize="2×2",accent="c6a4ff"},
}

-- 10-tab filter list for the E inventory modal (all 115 blocks)
local INV_TABS={
 {id="Structure",label="HULL",color="84f5ed"},
 {id="PIPES",label="PIPES",color="ffb967"},
 {id="DECOR",label="DECOR",color="ff9ed2"},
 {id="Power",label="PWR",color="66e896"},
 {id="Propulsion",label="PROP",color="ffb967"},
 {id="Command",label="CMD",color="84f5ed"},
 {id="Weapons",label="WPN",color="ff6758"},
 {id="Life",label="LIFE",color="7ec8e3"},
 {id="Industry",label="IND",color="d2a97e"},
 {id="Logic",label="LOG",color="c6a4ff"},
}

local DEFAULT_HOTBAR={18,2,3,4,32,101,10,13,34}

local SHORT_NAMES={
 [1]="Hull Plate",
 [2]="Cockpit",
 [3]="Reactor",
 [4]="Gyro",
 [5]="Retro",
 [6]="O2 Tank",
 [7]="Fuel Tank",
 [8]="Cargo Pod",
 [9]="Drill",
 [10]="Battery",
 [11]="Solar Gen",
 [12]="Crew Seat",
 [13]="Roaster",
 [14]="Infuser",
 [15]="Spotlight",
 [16]="Armor Wing",
 [17]="Shield Cap",
 [18]="Micro Hull",
 [19]="Micro Slope",
 [20]="Micro Crnr",
 [21]="Heavy Hull",
 [24]="Glass Win.",
 [25]="Canopy",
 [26]="Floor Deck",
 [27]="Corridor",
 [28]="Staircase",
 [29]="Ladder",
 [30]="Catwalk",
 [31]="Bulkhead",
 [32]="Airlock",
 [33]="Hangar Gate",
 [34]="Lnd. Gear",
 [35]="Heavy Gear",
 [36]="Truss Beam",
 [59]="Bridge Chr",
 [60]="Bridge Ckpt",
 [67]="Espresso",
 [68]="EVA Locker",
 [81]="Grav Gen",
 [82]="Air Vent",
 [83]="O2/H2 Gen",
 [91]="Refinery",
 [96]="Connector",
 [97]="Button",
 [98]="Sensor",
 [99]="Timer",
 [100]="Siren",
 [101]="Pipe Str.",
 [102]="Pipe Elbow",
 [103]="Pipe T",
 [104]="Pipe Hub",
 [105]="Pipe Valve",
 [106]="Neon Strip",
 [107]="Bonsai Pod",
 [108]="Holo Frame",
 [109]="Lounge Chr",
 [110]="Gear Lckr",
 [111]="Capt. Sofa",
 [112]="Holo Table",
 [113]="Bio-Dome",
 [114]="Esp. Bar",
 [115]="Deck Rug",
}

local function shortName(spec)
 if not spec then return "—" end
 local mapped=SHORT_NAMES[spec.id]
 if mapped then return mapped end
 local n=spec.name or ("#"..spec.id)
 n=string.gsub(n,"^Conveyor ","")
 n=string.gsub(n,"^Pressurized ","")
 n=string.gsub(n,"^Reinforced ","Reinf. ")
 n=string.gsub(n,"^Industrial ","Ind. ")
 n=string.gsub(n,"^Capital ","Cap. ")
 n=string.gsub(n,"^Standard ","Std. ")
 n=string.gsub(n,"^Compact ","Sm. ")
 n=string.gsub(n,"^Medium ","Med. ")
 n=string.gsub(n,"^Large ","Lg. ")
 n=string.gsub(n,"^Heavy ","Hvy. ")
 if #n>11 then n=string.sub(n,1,10).."…" end
 return n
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

local function isDecorSpec(spec)
 if not spec then return false end
 return spec.isDecor==true or (spec.id>=106 and spec.id<=115)
end

local function footprintLabel(spec)
 if not spec then return "1×1" end
 if CB and CB.sizeLabel then return CB.sizeLabel(spec) end
 if spec.decorSize then return spec.decorSize end
 if spec.scale=="micro" then return "MICRO" end
 local sx,sy,sz=spec.sx or 1,spec.sy or 1,spec.sz or 1
 if sx==sy and sy==sz then return tostring(sx).."×"..tostring(sz) end
 return tostring(sx).."×"..tostring(sy).."×"..tostring(sz)
end

local function sizeBadgeColor(spec,label)
 if isDecorSpec(spec) then return sakura end
 if label=="MICRO" then return "68ede7" end
 if string.find(label,"3×") then return "c6a4ff" end
 if string.find(label,"2×") then return amber end
 return ice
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
local SLOT_KEY_INDEX={
 One=1,Two=2,Three=3,Four=4,Five=5,Six=6,Seven=7,Eight=8,Nine=9,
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

  -- === CLEAN STAR-CITIZEN OWNER SHIPYARD TERMINAL (fits inside 600×800 above y=695) ===
  local conns={}
  local function setStroke(obj,col,alpha,thick)
   local st=obj:FindFirstChildOfClass("UIStroke")
   if not st then st=Instance.new("UIStroke",obj) st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border end
   st.Color=C(col) st.Transparency=alpha or .5 st.Thickness=thick or 1
   return st
  end
  local function addGlassCard(x,y,w,h,bg,strokeCol,alpha)
   local f=Instance.new("Frame",s)
   f.Position=UDim2.fromOffset(x,y) f.Size=UDim2.fromOffset(w,h)
   f.BackgroundColor3=C(bg or "0a1622") f.BackgroundTransparency=alpha or .26 f.BorderSizePixel=0
   Instance.new("UICorner",f).CornerRadius=UDim.new(0,4)
   setStroke(f,strokeCol or ice,.72,1)
   return f
  end

  -- 1. Header + live status pill (y = 102..156)
  local bayTitle=tile(s,32,102,286,54,string.format(isCap and "CAPITAL BAY %02d" or "SHIPYARD BAY %02d",index),24,ice,nil,nil,nil,Enum.Font.GothamBold)
  bayTitle.TextXAlignment=Enum.TextXAlignment.Left

  local statusPill=tile(s,324,110,244,38,"DRAFT • B TO BUILD",14,gold,"261d0f",nil,.18,Enum.Font.GothamBold,19)
  local statusStroke=setStroke(statusPill,gold,.32,1.2)

  -- 2. Primary Action Row (y = 168..234)
  local assembleBtn=tile(s,32,168,536,66,"ASSEMBLE",26,gold,"152c38",function()
   send("Assemble")
  end,.16,Enum.Font.GothamBold,4)
  setStroke(assembleBtn,gold,.22,1.5)

  local unlockBtn=tile(s,32,168,262,66,"UNLOCK TO EDIT",18,amber,"241a0d",function()
   send("Unassemble")
  end,.18,Enum.Font.GothamBold,4)
  setStroke(unlockBtn,amber,.28,1.2)

  local boardBtn=tile(s,306,168,262,66,"CLOSE TO BOARD",18,ice,"112b36",function()
   tablet.close(false)
  end,.18,Enum.Font.GothamBold,4)
  setStroke(boardBtn,ice,.28,1.2)

  local function refreshLock()
   local locked=pl:GetAttribute("Assembled")==true
   if locked then
    statusPill.Text="LOCKED • F TO BOARD"
    statusPill.TextColor3=C(green)
    statusPill.BackgroundColor3=C("0d261c")
    statusStroke.Color=C(green)
    assembleBtn.Visible=false
    unlockBtn.Visible=true
    boardBtn.Visible=true
   else
    statusPill.Text="DRAFT • B TO BUILD"
    statusPill.TextColor3=C(gold)
    statusPill.BackgroundColor3=C("261d0f")
    statusStroke.Color=C(gold)
    assembleBtn.Visible=true
    unlockBtn.Visible=false
    boardBtn.Visible=false
   end
  end
  refreshLock()
  table.insert(conns,pl:GetAttributeChangedSignal("Assembled"):Connect(refreshLock))

  -- 3. 4-Slot Blueprint Panel (y = 250..522)
  local bpHeader=tile(s,32,248,536,22,"BLUEPRINT SLOTS",12,"7da3b0",nil,nil,nil,Enum.Font.GothamBold)
  bpHeader.TextXAlignment=Enum.TextXAlignment.Left

  local slotConfirmArmed={}
  for n=1,4 do
   local rowY=274+(n-1)*63
   local card=addGlassCard(32,rowY,536,55,"0a1622",ice,.24)

   local bar=Instance.new("Frame",card)
   bar.BorderSizePixel=0 bar.Position=UDim2.fromOffset(0,8) bar.Size=UDim2.fromOffset(3,39)
   bar.BackgroundColor3=C(ice)

   local nameLbl=tile(card,16,0,104,55,"SLOT "..n,18,white,nil,nil,nil,Enum.Font.GothamBold)
   nameLbl.TextXAlignment=Enum.TextXAlignment.Left

   local countLbl=tile(card,120,0,204,55,"0 blks",16,"738694",nil,nil,nil,Enum.Font.GothamMedium)
   countLbl.TextXAlignment=Enum.TextXAlignment.Left

   local saveBtn
   local saveToken=0
   saveBtn=tile(card,334,9,94,37,"SAVE",14,gold,"1f2419",function()
    local curCount=pl:GetAttribute("Slot"..n.."Count") or 0
    if curCount>0 and not slotConfirmArmed[n] then
     slotConfirmArmed[n]=true
     saveToken+=1
     local tok=saveToken
     saveBtn.Text="OVERWRITE?"
     saveBtn.TextSize=11
     saveBtn.TextColor3=C(ghostRed)
     setStroke(saveBtn,ghostRed,.2,1.2)
     task.delay(3.5,function()
      if saveToken==tok and slotConfirmArmed[n] then
       slotConfirmArmed[n]=false
       if saveBtn.Parent then
        saveBtn.Text="SAVE"
        saveBtn.TextSize=14
        saveBtn.TextColor3=C(gold)
        setStroke(saveBtn,gold,.48,1)
       end
      end
     end)
     return
    end
    slotConfirmArmed[n]=false
    saveToken+=1
    saveBtn.Text="SAVE"
    saveBtn.TextSize=14
    saveBtn.TextColor3=C(gold)
    setStroke(saveBtn,gold,.48,1)
    send("Save",n)
   end,.24,Enum.Font.GothamBold,3)
   setStroke(saveBtn,gold,.48,1)

   local loadBtn=tile(card,436,9,88,37,"LOAD",14,ice,"112633",function()
    send("Load",n)
   end,.24,Enum.Font.GothamBold,3)
   setStroke(loadBtn,ice,.48,1)

   local function refreshSlot()
    local c=pl:GetAttribute("Slot"..n.."Count") or 0
    countLbl.Text=tostring(c).." blks"
    countLbl.TextColor3=C(c>0 and ice or "6e818d")
    bar.BackgroundColor3=C(c>0 and ice or "263b47")
    loadBtn.TextColor3=C(c>0 and ice or "6e818d")
   end
   refreshSlot()
   table.insert(conns,pl:GetAttributeChangedSignal("Slot"..n.."Count"):Connect(refreshSlot))
  end

  -- 4. Ship Cargo Row (y = 536..610)
  local cargoHeader=tile(s,32,535,536,22,"SHIP CARGO TRANSFER",12,"7da3b0",nil,nil,nil,Enum.Font.GothamBold)
  cargoHeader.TextXAlignment=Enum.TextXAlignment.Left

  local depBtn=tile(s,32,560,262,50,"DEPOSIT ALL TO SHIP",14,green,"0d241b",function()
   signal:FireServer("Dock","TransferCargo",0,"DepositAll")
  end,.22,Enum.Font.GothamBold,4)
  setStroke(depBtn,green,.38,1)

  local wdrBtn=tile(s,306,560,262,50,"WITHDRAW ALL",14,ice,"0f2532",function()
   signal:FireServer("Dock","TransferCargo",0,"WithdrawAll")
  end,.22,Enum.Font.GothamBold,4)
  setStroke(wdrBtn,ice,.38,1)

  -- 5. Bottom Utility Row (y = 626..678, 17px above Close / X at y = 695)
  local skiffBtn=tile(s,32,626,172,52,"SAMPLE SKIFF",14,ice,"122633",function()
   send("Example")
  end,.26,Enum.Font.GothamBold,4)
  setStroke(skiffBtn,ice,.52,1)

  local clearArmed=false
  local clearTok=0
  local clearBtn
  clearBtn=tile(s,214,626,172,52,"CLEAR DECK",14,ghostRed,"2a1214",function()
   if clearArmed then
    clearArmed=false
    clearTok+=1
    clearBtn.Text="CLEAR DECK"
    send("Clear")
   else
    clearArmed=true
    clearTok+=1
    local tok=clearTok
    clearBtn.Text="CONFIRM?"
    setStroke(clearBtn,ghostRed,.1,1.4)
    task.delay(3.5,function()
     if clearTok==tok and clearArmed then
      clearArmed=false
      if clearBtn.Parent then
       clearBtn.Text="CLEAR DECK"
       setStroke(clearBtn,ghostRed,.45,1)
      end
     end
    end)
   end
  end,.24,Enum.Font.GothamBold,4)
  setStroke(clearBtn,ghostRed,.45,1)

  local regBtn=tile(s,396,626,172,52,"REGISTRY",14,white,"172834",function()
   depart("Return")
  end,.26,Enum.Font.GothamBold,4)
  setStroke(regBtn,ice,.55,1)

  s.Destroying:Connect(function()
   for _,cn in conns do cn:Disconnect() end
  end)
 end
end

function D.init(signal,freeze,canResume)
 loadCapitalBlocks()
 local allBlocks=(CB and CB.blocks) or FALLBACK_BLOCKS
 local byTab={}
 for _,tab in INV_TABS do byTab[tab.id]={} end
 for _,spec in allBlocks do
  if spec.isPipe==true then
   table.insert(byTab.PIPES,spec)
  end
  if isDecorSpec(spec) then
   table.insert(byTab.DECOR,spec)
  end
  if byTab[spec.cat] then
   table.insert(byTab[spec.cat],spec)
  end
 end

 local gui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
 gui.ResetOnSpawn=false gui.IgnoreGuiInset=true gui.DisplayOrder=14

 local function styleGlass(a,strokeColor,alpha,radius)
  a.BackgroundColor3=C("060d14") a.BackgroundTransparency=alpha or .18 a.BorderSizePixel=0
  local corner=Instance.new("UICorner",a) corner.CornerRadius=UDim.new(0,radius or 4)
  local stroke=Instance.new("UIStroke",a) stroke.Thickness=1 stroke.Color=C(strokeColor or ice) stroke.Transparency=.62
  stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
  return stroke
 end

 local function label(y,w,h,plain)
  local a=Instance.new("TextLabel",gui)
  a.AnchorPoint=Vector2.new(.5,.5) a.Position=UDim2.fromScale(.5,y)
  a.Size=UDim2.fromScale(w,h) a.TextColor3=C(ice) a.BackgroundColor3=C("060d14")
  a.Font=Enum.Font.GothamMedium a.TextScaled=true a.BorderSizePixel=0 a.Visible=false
  if not plain then styleGlass(a,ice,.2,4) end
  local limit=Instance.new("UITextSizeConstraint",a) limit.MaxTextSize=16
  return a
 end

 local hud=label(.052,.78,.042)
 local conveyorBanner=label(.098,.64,.034)
 local conveyorStroke=conveyorBanner:FindFirstChildOfClass("UIStroke")
 local conveyorLim=conveyorBanner:FindFirstChildOfClass("UITextSizeConstraint")
 if conveyorLim then conveyorLim.MaxTextSize=13 end
 conveyorBanner.Font=Enum.Font.GothamBold

 local hint=label(.972,.82,.028)
 local hintLim=hint:FindFirstChildOfClass("UITextSizeConstraint")
 if hintLim then hintLim.MaxTextSize=12 end
 hint.BackgroundTransparency=.45

 local fade=label(.5,1,1,true) fade.Text="" fade.ZIndex=12

 -- Center crosshair dot for Walk-and-Build Mode
 local crosshair=Instance.new("Frame",gui)
 crosshair.AnchorPoint=Vector2.new(.5,.5)
 crosshair.Position=UDim2.fromScale(.5,.5)
 crosshair.Size=UDim2.fromOffset(8,8)
 crosshair.BackgroundColor3=C(ice)
 crosshair.BackgroundTransparency=.1
 crosshair.BorderSizePixel=0
 crosshair.Visible=false
 Instance.new("UICorner",crosshair).CornerRadius=UDim.new(1,0)
 local chStroke=Instance.new("UIStroke",crosshair)
 chStroke.Color=C("060d14") chStroke.Thickness=1.5 chStroke.Transparency=.25

 -- Build Ghost + crisp SelectionBox outline
 local ghost=Instance.new("Part")
 ghost.Name="BuildGhost"
 ghost.Anchored=true ghost.CanCollide=false ghost.CanTouch=false ghost.CanQuery=false
 ghost.CastShadow=false
 ghost.Size=V(2.94,2.94,2.94) ghost.Transparency=.58 ghost.Material=Enum.Material.ForceField

 local ghostOutline=Instance.new("SelectionBox",ghost)
 ghostOutline.Name="GhostOutline"
 ghostOutline.Adornee=ghost
 ghostOutline.Color3=C(ice)
 ghostOutline.LineThickness=0.055
 ghostOutline.SurfaceTransparency=1
 ghostOutline.Transparency=.08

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

 -- State
 local hotbar=table.clone(DEFAULT_HOTBAR)
 local activeSlot=1
 local activeKind=hotbar[activeSlot]
 local deleteMode=false
 local walkMode=false
 local invOpen=false
 local activeTab="Structure"
 local buildRot,cell,angle,camHeight,camDist=0,nil,0,16,20
 local canPlace=false
 local outOfStockPreview=false
 local moveUp,moveDown=false,false
 local wireMode,wireChannel,wireSrc=false,1,nil
 local wireFolder=nil
 local wireSig=""
 local wireHit=nil
 local lastConvWarn,lastConvOk=nil,nil
 local oldFov,oldIcon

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

 local function updateConveyorBanner(frame)
  if not edit then conveyorBanner.Visible=false lastConvWarn=nil lastConvOk=nil return end
  local w=frame and frame:GetAttribute("ConveyorWarn")
  local ok=frame and frame:GetAttribute("ConveyorOk")
  if w==lastConvWarn and ok==lastConvOk then return end
  lastConvWarn=w lastConvOk=ok
  if type(w)=="string" and w~="" then
   conveyorBanner.Visible=true
   conveyorBanner.Text="PIPES: "..w
   conveyorBanner.TextColor3=C(amber)
   conveyorBanner.BackgroundColor3=C("26180a")
   conveyorBanner.BackgroundTransparency=.14
   if conveyorStroke then conveyorStroke.Color=C(amber) conveyorStroke.Transparency=.28 end
  elseif ok==true then
   conveyorBanner.Visible=true
   conveyorBanner.Text="PIPES: CONNECTED"
   conveyorBanner.TextColor3=C(green)
   conveyorBanner.BackgroundColor3=C("0b2217")
   conveyorBanner.BackgroundTransparency=.22
   if conveyorStroke then conveyorStroke.Color=C(green) conveyorStroke.Transparency=.45 end
  else
   conveyorBanner.Visible=false
  end
 end

 local function updateBanners()
  if not edit then return end
  local m=editMeta or bayMeta(pl:GetAttribute("Bay"))
  local bayTag=(m and m.capital) and string.format("CAPITAL BAY %02d  •  15×11×21",m.index) or (m and string.format("BAY %02d",m.index) or "BUILD DECK")
  local camTag=walkMode and "WALK" or "ORBIT"
  if wireMode then
   local info=chInfo[wireChannel]
   local srcText=wireSrc and ("Source #"..wireSrc) or "Click Controller → Target"
   hud.Text=bayTag.."  •  WIRE "..info.label.." "..info.name.."  •  "..srcText
   hud.TextColor3=C(info.color)
   hint.Text="LMB Wire  •  1-4 Channel  •  RMB Clear Src  •  V "..camTag.."  •  C Exit Wire  •  B Exit Build"
  elseif deleteMode then
   hud.Text=bayTag.."  •  DELETE MODE  •  "..camTag.."  •  Click any block to remove"
   hud.TextColor3=C(ghostRed)
   hint.Text="LMB Remove Block  •  1-9 Hotbar  •  X Exit Delete  •  E Inventory  •  V "..camTag.."  •  B Exit"
  elseif outOfStockPreview then
   local spec=getSpec(activeKind)
   local selName=spec and spec.name or ("Block #"..activeKind)
   hud.Text=bayTag.."  •  "..selName.."  •  OUT OF STOCK — BUY AT FOUNDRY OR USE P CHEAT"
   hud.TextColor3=C(amber)
   hint.Text="1-9 Hotbar  •  E All 115 Blocks  •  R Rotate "..((buildRot%4)*90).."°  •  X Delete  •  V "..camTag.."  •  C Wire  •  B Exit"
  else
   local spec=getSpec(activeKind)
   local selName=spec and spec.name or ("Block #"..activeKind)
   local deg=(buildRot%4)*90
   hud.Text=bayTag.."  •  "..selName.."  •  ROT "..deg.."°  •  "..camTag
   hud.TextColor3=C(ice)
   if walkMode then
    hint.Text="LMB Place  •  1-9 Hotbar  •  E All 115 Blocks  •  R Rotate  •  X Delete  •  V Orbit Drone  •  C Wire  •  B Exit"
   else
    hint.Text="LMB Place  •  A/D Orbit  •  W/S Up/Down  •  Scroll Zoom  •  1-9 Hotbar  •  E Blocks  •  R Rot  •  X Del  •  V Walk  •  B Exit"
   end
  end
 end

 -- === WIRE CHANNEL BAR (centered below conveyor banner when Wire Mode is active) ===
 local chBar=Instance.new("Frame",gui)
 chBar.AnchorPoint=Vector2.new(.5,0)
 chBar.Position=UDim2.fromScale(.5,.124)
 chBar.Size=UDim2.fromOffset(380,32)
 chBar.BackgroundTransparency=1 chBar.BorderSizePixel=0
 chBar.Visible=false
 local chButtons,chStrokes={},{}
 for ch=1,4 do
  local b=Instance.new("TextButton",chBar)
  b.Text=chInfo[ch].label.." "..chInfo[ch].name
  b.TextScaled=true b.Font=Enum.Font.GothamBold b.Modal=true b.AutoButtonColor=false
  b.Size=UDim2.fromOffset(90,30) b.Position=UDim2.fromOffset((ch-1)*96,1)
  chStrokes[ch]=styleGlass(b,chInfo[ch].color,.18,4)
  Instance.new("UITextSizeConstraint",b).MaxTextSize=11
  chButtons[ch]=b
 end

 -- === BOTTOM MINECRAFT-STYLE 9-SLOT HOTBAR + [X] DELETE PILL ===
 local hotbarDock=Instance.new("Frame",gui)
 hotbarDock.AnchorPoint=Vector2.new(.5,1)
 hotbarDock.Position=UDim2.fromScale(.5,.952)
 hotbarDock.Size=UDim2.fromOffset(788,92)
 hotbarDock.BackgroundTransparency=1 hotbarDock.BorderSizePixel=0
 hotbarDock.Visible=false

 -- Thin utility strip directly above hotbar
 local utilStrip=Instance.new("Frame",hotbarDock)
 utilStrip.Position=UDim2.fromOffset(0,0) utilStrip.Size=UDim2.fromOffset(664,22)
 utilStrip.BackgroundTransparency=1 utilStrip.BorderSizePixel=0

 local function makeUtilPill(x,w,txt,col)
  local b=Instance.new("TextButton",utilStrip)
  b.Position=UDim2.fromOffset(x,0) b.Size=UDim2.fromOffset(w,21)
  b.Text=txt b.Font=Enum.Font.GothamBold b.TextSize=10
  b.TextColor3=C(col) b.Modal=true b.AutoButtonColor=false
  local st=styleGlass(b,col,.22,4)
  return b,st
 end

 local invPill,invPillStroke=makeUtilPill(0,136,"[E] BLOCKS (115)",ice)
 local rotPill,rotPillStroke=makeUtilPill(142,102,"[R] ROT: 0°",gold)
 local viewPill,viewPillStroke=makeUtilPill(250,148,"[V] ORBIT DRONE",ice)
 local wirePill,wirePillStroke=makeUtilPill(404,126,"[C] WIRE MODE",ice)

 -- 9-slot bar frame
 local hotbarBg=Instance.new("Frame",hotbarDock)
 hotbarBg.Position=UDim2.fromOffset(0,25) hotbarBg.Size=UDim2.fromOffset(664,67)
 styleGlass(hotbarBg,"9fd0de",.2,6)

 local slotWidgets={}
 for s=1,9 do
  local btn=Instance.new("TextButton",hotbarBg)
  btn.Position=UDim2.fromOffset(5+(s-1)*73,5) btn.Size=UDim2.fromOffset(69,57)
  btn.Text="" btn.Modal=true btn.AutoButtonColor=false
  local st=styleGlass(btn,"4e6c7a",.28,4)

  local accentBar=Instance.new("Frame",btn)
  accentBar.BorderSizePixel=0 accentBar.Size=UDim2.new(1,-6,0,2)
  accentBar.Position=UDim2.fromOffset(3,0)

  local numLbl=Instance.new("TextLabel",btn)
  numLbl.BackgroundTransparency=1 numLbl.Position=UDim2.fromOffset(4,3)
  numLbl.Size=UDim2.fromOffset(14,12) numLbl.Font=Enum.Font.GothamBold
  numLbl.TextSize=10 numLbl.Text=tostring(s) numLbl.TextColor3=C("8aa3b0")
  numLbl.TextXAlignment=Enum.TextXAlignment.Left

  local badgeLbl=Instance.new("TextLabel",btn)
  badgeLbl.BackgroundTransparency=1 badgeLbl.AnchorPoint=Vector2.new(1,0)
  badgeLbl.Position=UDim2.new(1,-3,0,3) badgeLbl.Size=UDim2.fromOffset(34,11)
  badgeLbl.Font=Enum.Font.GothamBold badgeLbl.TextSize=8
  badgeLbl.TextXAlignment=Enum.TextXAlignment.Right badgeLbl.Text=""

  local nameLbl=Instance.new("TextLabel",btn)
  nameLbl.BackgroundTransparency=1 nameLbl.Position=UDim2.fromOffset(3,16)
  nameLbl.Size=UDim2.new(1,-6,0,22) nameLbl.Font=Enum.Font.GothamBold
  nameLbl.TextSize=10 nameLbl.TextWrapped=true nameLbl.TextColor3=C(white)
  nameLbl.TextTruncate=Enum.TextTruncate.AtEnd

  local fpLbl=Instance.new("TextLabel",btn)
  fpLbl.BorderSizePixel=0 fpLbl.Position=UDim2.fromOffset(3,41)
  fpLbl.Size=UDim2.fromOffset(26,12) fpLbl.Font=Enum.Font.GothamBold
  fpLbl.TextSize=7 fpLbl.TextColor3=C(ice) fpLbl.BackgroundColor3=C("0d1c29")
  fpLbl.TextXAlignment=Enum.TextXAlignment.Center
  Instance.new("UICorner",fpLbl).CornerRadius=UDim.new(0,2)
  local fpStroke=Instance.new("UIStroke",fpLbl)
  fpStroke.Thickness=1 fpStroke.Color=C(ice) fpStroke.Transparency=.4
  fpStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

  local stockLbl=Instance.new("TextLabel",btn)
  stockLbl.BackgroundTransparency=1 stockLbl.AnchorPoint=Vector2.new(1,0)
  stockLbl.Position=UDim2.new(1,-3,0,41) stockLbl.Size=UDim2.fromOffset(31,12)
  stockLbl.Font=Enum.Font.GothamBold stockLbl.TextSize=8
  stockLbl.TextXAlignment=Enum.TextXAlignment.Right

  slotWidgets[s]={
   btn=btn,stroke=st,bar=accentBar,num=numLbl,badge=badgeLbl,name=nameLbl,fp=fpLbl,fpStroke=fpStroke,stock=stockLbl,
  }
 end

 -- Highlighted Red [X] DELETE Pill directly beside the 9-slot hotbar
 local deletePill=Instance.new("TextButton",hotbarDock)
 deletePill.Position=UDim2.fromOffset(674,25) deletePill.Size=UDim2.fromOffset(114,67)
 deletePill.Text="[X]\nDELETE" deletePill.Font=Enum.Font.GothamBold deletePill.TextSize=14
 deletePill.TextColor3=C("ff8d85") deletePill.Modal=true deletePill.AutoButtonColor=false
 local deletePillStroke=styleGlass(deletePill,ghostRed,.22,6)

 -- === FULL 115-BLOCK INVENTORY MODAL ([E]) ===
 local invModal=Instance.new("Frame",gui)
 invModal.AnchorPoint=Vector2.new(.5,.5)
 invModal.Position=UDim2.fromScale(.5,.465)
 invModal.Size=UDim2.fromScale(.74,.70)
 invModal.ZIndex=8
 invModal.Visible=false
 styleGlass(invModal,ice,.08,8)
 local invModalStroke=invModal:FindFirstChildOfClass("UIStroke")
 if invModalStroke then invModalStroke.Transparency=.32 invModalStroke.Thickness=1.5 end

 -- Modal Header
 local invTitle=Instance.new("TextLabel",invModal)
 invTitle.BackgroundTransparency=1 invTitle.Position=UDim2.fromOffset(18,10)
 invTitle.Size=UDim2.new(1,-160,0,28) invTitle.Font=Enum.Font.GothamBold
 invTitle.TextSize=16 invTitle.TextColor3=C(ice) invTitle.TextXAlignment=Enum.TextXAlignment.Left
 invTitle.Text="BLOCK CATALOG  •  115 BLOCKS" invTitle.ZIndex=9

 local invSlotLbl=Instance.new("TextLabel",invModal)
 invSlotLbl.BackgroundTransparency=1 invSlotLbl.AnchorPoint=Vector2.new(1,0)
 invSlotLbl.Position=UDim2.new(1,-118,0,10) invSlotLbl.Size=UDim2.fromOffset(180,28)
 invSlotLbl.Font=Enum.Font.GothamMedium invSlotLbl.TextSize=12
 invSlotLbl.TextColor3=C(gold) invSlotLbl.TextXAlignment=Enum.TextXAlignment.Right
 invSlotLbl.Text="ASSIGNING → SLOT 1" invSlotLbl.ZIndex=9

 local invCloseBtn=Instance.new("TextButton",invModal)
 invCloseBtn.AnchorPoint=Vector2.new(1,0)
 invCloseBtn.Position=UDim2.new(1,-14,0,10) invCloseBtn.Size=UDim2.fromOffset(92,28)
 invCloseBtn.Text="CLOSE [E]" invCloseBtn.Font=Enum.Font.GothamBold invCloseBtn.TextSize=11
 invCloseBtn.TextColor3=C(white) invCloseBtn.Modal=true invCloseBtn.AutoButtonColor=false
 invCloseBtn.ZIndex=9
 styleGlass(invCloseBtn,ice,.24,4)

 -- 10 Filter Tabs Row
 local tabBar=Instance.new("Frame",invModal)
 tabBar.BackgroundTransparency=1 tabBar.BorderSizePixel=0
 tabBar.Position=UDim2.fromOffset(16,44) tabBar.Size=UDim2.new(1,-32,0,32)
 tabBar.ZIndex=9
 local tabLayout=Instance.new("UIListLayout",tabBar)
 tabLayout.FillDirection=Enum.FillDirection.Horizontal
 tabLayout.Padding=UDim.new(0,5)
 tabLayout.SortOrder=Enum.SortOrder.LayoutOrder

 local tabButtons,tabStrokes={},{}
 for idx,tab in INV_TABS do
  local b=Instance.new("TextButton",tabBar)
  b.LayoutOrder=idx
  b.Size=UDim2.new(1/#INV_TABS,-5,1,0)
  b.Text=tab.label b.Font=Enum.Font.GothamBold b.TextSize=11
  b.Modal=true b.AutoButtonColor=false b.ZIndex=9
  tabStrokes[tab.id]=styleGlass(b,tab.color,.22,4)
  tabButtons[tab.id]=b
 end

 -- Scrolling Grid of Block Cards
 local invGrid=Instance.new("ScrollingFrame",invModal)
 invGrid.Position=UDim2.fromOffset(16,84) invGrid.Size=UDim2.new(1,-32,1,-100)
 invGrid.ScrollBarThickness=5 invGrid.ScrollBarImageColor3=C(ice) invGrid.ScrollBarImageTransparency=.35
 invGrid.BorderSizePixel=0 invGrid.CanvasSize=UDim2.fromOffset(0,0)
 invGrid.AutomaticCanvasSize=Enum.AutomaticSize.Y
 invGrid.ScrollingDirection=Enum.ScrollingDirection.Y
 invGrid.BackgroundColor3=C("04090f") invGrid.BackgroundTransparency=.35
 invGrid.ZIndex=9
 Instance.new("UICorner",invGrid).CornerRadius=UDim.new(0,5)

 local gridPad=Instance.new("UIPadding",invGrid)
 gridPad.PaddingTop=UDim.new(0,10) gridPad.PaddingBottom=UDim.new(0,10)
 gridPad.PaddingLeft=UDim.new(0,10) gridPad.PaddingRight=UDim.new(0,10)

 local gridLayout=Instance.new("UIGridLayout",invGrid)
 gridLayout.CellSize=UDim2.fromOffset(166,74)
 gridLayout.CellPadding=UDim2.fromOffset(8,8)
 gridLayout.SortOrder=Enum.SortOrder.LayoutOrder

 local cardWidgets={}

 -- Orbit Drone Elevation Buttons (hidden in Walk-and-Build Mode)
 local elev=Instance.new("Frame",gui)
 elev.BackgroundTransparency=1 elev.Size=UDim2.fromScale(.075,.145) elev.Position=UDim2.fromScale(.905,.425) elev.Visible=false
 local function elevBtn(y,txt,setFn)
  local b=Instance.new("TextButton",elev)
  b.Text=txt b.TextScaled=true b.Font=Enum.Font.GothamBold b.TextColor3=C(ice) b.Modal=true b.AutoButtonColor=false
  b.Size=UDim2.fromScale(1,.44) b.Position=UDim2.fromScale(0,y)
  local st=styleGlass(b,ice,.2,4)
  Instance.new("UITextSizeConstraint",b).MaxTextSize=14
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

 -- === UI REFRESH FUNCTIONS ===
 local function refreshHotbar()
  for s=1,9 do
   local w=slotWidgets[s]
   local id=hotbar[s]
   local spec=getSpec(id)
   local count=pl:GetAttribute("Stock"..id) or 0
   local locked=isDrillLocked(id)
   local sel=(not deleteMode) and (not wireMode) and (activeSlot==s)
   local isDecor=isDecorSpec(spec)
   local accent=isDecor and sakura or ((spec and spec.accent) or ice)

   w.btn.BackgroundColor3=C(sel and "13313d" or "0a1520")
   w.btn.BackgroundTransparency=sel and .06 or .28
   w.stroke.Color=C(sel and ice or locked and amber or count==0 and "475a66" or accent)
   w.stroke.Thickness=sel and 2 or 1
   w.stroke.Transparency=sel and .05 or .62
   w.bar.BackgroundColor3=C(locked and amber or accent)
   w.num.TextColor3=C(sel and ice or "8aa3b0")
   w.name.Text=shortName(spec)
   w.name.TextColor3=C(sel and white or locked and "ffbe85" or count==0 and "738694" or "dce8ec")
   local fpText=footprintLabel(spec)
   local fpCol=sizeBadgeColor(spec,fpText)
   w.fp.Text=fpText
   w.fp.Size=UDim2.fromOffset(#fpText>=5 and 32 or 24,12)
   w.fp.TextColor3=C(fpCol)
   w.fp.BackgroundColor3=C(fpCol):Lerp(C("060d14"),.78)
   w.fpStroke.Color=C(fpCol)

   if locked then
    w.badge.Text="T4"
    w.badge.TextColor3=C(amber)
   elseif isDecor then
    w.badge.Text="DECOR"
    w.badge.TextColor3=C(sakura)
   elseif spec and spec.conveyor==true then
    w.badge.Text="● PIPE"
    w.badge.TextColor3=C(brass)
   else
    w.badge.Text=""
   end

   w.stock.Text="x"..tostring(count)
   w.stock.TextColor3=C(count==0 and amber or sel and ice or "a6c4cf")
  end

  deletePill.BackgroundColor3=C(deleteMode and "5c1518" or "170d10")
  deletePill.BackgroundTransparency=deleteMode and .05 or .24
  deletePill.TextColor3=C(deleteMode and "ffffff" or "ff8d85")
  deletePillStroke.Color=C(ghostRed)
  deletePillStroke.Thickness=deleteMode and 2 or 1
  deletePillStroke.Transparency=deleteMode and .02 or .52

  rotPill.Text="[R] ROT: "..tostring((buildRot%4)*90).."°"
  viewPill.Text=walkMode and "[V] WALK BUILD" or "[V] ORBIT DRONE"
  viewPill.TextColor3=C(walkMode and green or ice)
  viewPillStroke.Color=C(walkMode and green or ice)
  viewPillStroke.Transparency=walkMode and .25 or .62

  wirePill.Text=wireMode and "[C] WIRE ON" or "[C] WIRE MODE"
  wirePill.BackgroundColor3=C(wireMode and "163540" or "060d14")
  wirePill.TextColor3=C(wireMode and chInfo[wireChannel].color or ice)
  wirePillStroke.Color=C(wireMode and chInfo[wireChannel].color or ice)
  wirePillStroke.Transparency=wireMode and .1 or .62

  invPill.BackgroundColor3=C(invOpen and "173642" or "060d14")
  invPill.TextColor3=C(invOpen and gold or ice)
  invPillStroke.Color=C(invOpen and gold or ice)
  invPillStroke.Transparency=invOpen and .15 or .62

  for ch,b in chButtons do
   local active=wireChannel==ch
   local col=chInfo[ch].color
   b.BackgroundColor3=C(active and col or "060d14")
   b.BackgroundTransparency=active and .08 or .22
   b.TextColor3=C(active and "08131a" or col)
   chStrokes[ch].Color=C(col)
   chStrokes[ch].Transparency=active and .08 or .55
  end
  chBar.Visible=edit and wireMode and (not invOpen)
  elev.Visible=edit and (not walkMode) and (not invOpen)
  crosshair.Visible=edit and walkMode and (not invOpen)
 end

 local function refreshModalTabs()
  invSlotLbl.Text="ASSIGNING → SLOT "..tostring(activeSlot)
  for _,tab in INV_TABS do
   local b=tabButtons[tab.id]
   local st=tabStrokes[tab.id]
   if b and st then
    local act=activeTab==tab.id
    b.BackgroundColor3=C(act and tab.color or "0a1520")
    b.BackgroundTransparency=act and .08 or .26
    b.TextColor3=C(act and "08131a" or tab.color)
    st.Color=C(tab.color)
    st.Transparency=act and .05 or .55
   end
  end
 end

 local function refreshModalCards()
  for _,cw in cardWidgets do
   local spec=cw.spec
   local id=spec.id
   local count=pl:GetAttribute("Stock"..id) or 0
   local locked=isDrillLocked(id)
   local cur=hotbar[activeSlot]==id
   local isDecor=isDecorSpec(spec)
   cw.btn.BackgroundColor3=C(cur and "143440" or "0b1621")
   cw.stroke.Color=C(cur and ice or locked and amber or (isDecor and sakura) or (spec.accent or ice))
   cw.stroke.Thickness=cur and 1.8 or 1
   cw.stroke.Transparency=cur and .08 or (locked and .25 or .62)
   cw.stock.Text="x"..tostring(count)
   cw.stock.TextColor3=C(locked and amber or count==0 and "768a96" or ice)
   if locked then
    cw.lock.Visible=true
   else
    cw.lock.Visible=false
   end
  end
 end

 local function applyCameraMode()
  if not edit then return end
  local cam=workspace.CurrentCamera
  if walkMode then
   cas:UnbindAction("BayEdit")
   cam.CameraType=Enum.CameraType.Custom
   if invOpen then
    pl.CameraMode=Enum.CameraMode.Classic
    input.MouseBehavior=Enum.MouseBehavior.Default
    input.MouseIconEnabled=true
    crosshair.Visible=false
   else
    pl.CameraMode=Enum.CameraMode.LockFirstPerson
    input.MouseIconEnabled=false
    crosshair.Visible=true
   end
  else
   freeze("BayEdit")
   pl.CameraMode=Enum.CameraMode.Classic
   cam.CameraType=Enum.CameraType.Scriptable
   cam.FieldOfView=72
   input.MouseBehavior=Enum.MouseBehavior.Default
   input.MouseIconEnabled=true
   crosshair.Visible=false
  end
 end

 local rebuildInvTab
 local function setInvOpen(on)
  if not edit then on=false end
  invOpen=on
  invModal.Visible=on
  if on then
   cell=nil wireHit=nil canPlace=false
   ghost.Parent=nil ghostArrow.Parent=nil
   refreshModalTabs()
   refreshModalCards()
  end
  applyCameraMode()
  refreshHotbar()
  updateBanners()
 end

 rebuildInvTab=function()
  for _,cw in cardWidgets do
   if cw.btn then cw.btn:Destroy() end
  end
  table.clear(cardWidgets)
  invGrid.CanvasPosition=Vector2.new(0,0)

  local list=byTab[activeTab] or {}
  for idx,spec in list do
   local isDecor=isDecorSpec(spec)
   local accent=isDecor and sakura or (spec.accent or ice)
   local card=Instance.new("TextButton",invGrid)
   card.LayoutOrder=idx
   card.Text="" card.Modal=true card.AutoButtonColor=false
   card.ZIndex=10
   local st=styleGlass(card,accent,.24,5)

   local bar=Instance.new("Frame",card)
   bar.BorderSizePixel=0 bar.BackgroundColor3=C(accent)
   bar.Size=UDim2.new(0,4,1,0) bar.ZIndex=10

   local nameLbl=Instance.new("TextLabel",card)
   nameLbl.BackgroundTransparency=1 nameLbl.Position=UDim2.fromOffset(10,6)
   nameLbl.Size=UDim2.new(1,-16,0,34) nameLbl.Font=Enum.Font.GothamBold
   nameLbl.TextSize=12 nameLbl.TextWrapped=true nameLbl.TextXAlignment=Enum.TextXAlignment.Left
   nameLbl.TextYAlignment=Enum.TextYAlignment.Top
   nameLbl.TextColor3=C(isDecor and "ffe6f3" or white) nameLbl.Text=spec.name nameLbl.ZIndex=10

   -- Colored Size Badge (1×1, 2×2, 2×1×2, 3×3, MICRO)
   local fpText=footprintLabel(spec)
   local fpCol=sizeBadgeColor(spec,fpText)
   local fpW=#fpText>=5 and 46 or 38
   local fpLbl=Instance.new("TextLabel",card)
   fpLbl.BorderSizePixel=0 fpLbl.Position=UDim2.fromOffset(10,48)
   fpLbl.Size=UDim2.fromOffset(fpW,18) fpLbl.Font=Enum.Font.GothamBold
   fpLbl.TextSize=9 fpLbl.Text=fpText
   fpLbl.TextColor3=C(fpCol) fpLbl.BackgroundColor3=C(fpCol):Lerp(C("060d14"),.78)
   fpLbl.ZIndex=10
   Instance.new("UICorner",fpLbl).CornerRadius=UDim.new(0,3)
   local fpStroke=Instance.new("UIStroke",fpLbl)
   fpStroke.Thickness=1 fpStroke.Color=C(fpCol) fpStroke.Transparency=.35
   fpStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

   -- Sakura DECOR pill on decoration blocks (106..115)
   if isDecor then
    local decorLbl=Instance.new("TextLabel",card)
    decorLbl.BorderSizePixel=0 decorLbl.Position=UDim2.fromOffset(10+fpW+5,48)
    decorLbl.Size=UDim2.fromOffset(42,18) decorLbl.Font=Enum.Font.GothamBold
    decorLbl.TextSize=8 decorLbl.Text="DECOR"
    decorLbl.TextColor3=C(sakura) decorLbl.BackgroundColor3=C(sakura):Lerp(C("060d14"),.80)
    decorLbl.ZIndex=10
    Instance.new("UICorner",decorLbl).CornerRadius=UDim.new(0,3)
    local dStroke=Instance.new("UIStroke",decorLbl)
    dStroke.Thickness=1 dStroke.Color=C(sakura) dStroke.Transparency=.4
    dStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
   end

   -- Brass PIPE dot if spec.conveyor == true
   if spec.conveyor==true then
    local px=10+fpW+6
    local pipeDot=Instance.new("Frame",card)
    pipeDot.Position=UDim2.fromOffset(px,53) pipeDot.Size=UDim2.fromOffset(8,8)
    pipeDot.BackgroundColor3=C(brass) pipeDot.BorderSizePixel=0 pipeDot.ZIndex=10
    Instance.new("UICorner",pipeDot).CornerRadius=UDim.new(1,0)

    local pipeTxt=Instance.new("TextLabel",card)
    pipeTxt.BackgroundTransparency=1 pipeTxt.Position=UDim2.fromOffset(px+10,48)
    pipeTxt.Size=UDim2.fromOffset(30,18) pipeTxt.Font=Enum.Font.GothamBold
    pipeTxt.TextSize=8 pipeTxt.Text="PIPE" pipeTxt.TextColor3=C(brass)
    pipeTxt.TextXAlignment=Enum.TextXAlignment.Left pipeTxt.ZIndex=10
   end

   -- Amber T4 lock badge for gated drills (9, 89, 90)
   local lockLbl=Instance.new("TextLabel",card)
   lockLbl.BorderSizePixel=0 lockLbl.AnchorPoint=Vector2.new(1,0)
   lockLbl.Position=UDim2.new(1,-46,0,48) lockLbl.Size=UDim2.fromOffset(22,18)
   lockLbl.Font=Enum.Font.GothamBold lockLbl.TextSize=9 lockLbl.Text="T4"
   lockLbl.TextColor3=C("08131a") lockLbl.BackgroundColor3=C(amber)
   lockLbl.Visible=false lockLbl.ZIndex=10
   Instance.new("UICorner",lockLbl).CornerRadius=UDim.new(0,3)

   -- Live Stock<id> count
   local stockLbl=Instance.new("TextLabel",card)
   stockLbl.BackgroundTransparency=1 stockLbl.AnchorPoint=Vector2.new(1,0)
   stockLbl.Position=UDim2.new(1,-8,0,48) stockLbl.Size=UDim2.fromOffset(36,18)
   stockLbl.Font=Enum.Font.GothamBold stockLbl.TextSize=11
   stockLbl.TextXAlignment=Enum.TextXAlignment.Right stockLbl.TextColor3=C(ice)
   stockLbl.ZIndex=10

   card.Activated:Connect(function()
    hotbar[activeSlot]=spec.id
    activeKind=spec.id
    deleteMode=false
    if wireMode then wireMode=false wireSrc=nil wireHit=nil clearWireVisuals() end
    setInvOpen(false)
    refreshHotbar()
    updateBanners()
   end)

   table.insert(cardWidgets,{
    spec=spec,btn=card,stroke=st,stock=stockLbl,lock=lockLbl,
   })
  end
  refreshModalCards()
 end

 local function selectSlot(slot)
  activeSlot=math.clamp(slot,1,9)
  activeKind=hotbar[activeSlot]
  deleteMode=false
  if wireMode then wireMode=false wireSrc=nil wireHit=nil clearWireVisuals() end
  outOfStockPreview=false
  refreshHotbar()
  updateBanners()
 end

 local function setWireMode(on)
  if wireMode==on then return end
  wireMode=on
  wireSrc=nil
  wireHit=nil
  outOfStockPreview=false
  if on then
   deleteMode=false
   if invOpen then setInvOpen(false) end
  else
   clearWireVisuals()
  end
  ghostArrow.Parent=nil
  refreshHotbar()
  updateBanners()
 end

 local function setDeleteMode(on)
  deleteMode=on
  outOfStockPreview=false
  if on then
   if wireMode then wireMode=false wireSrc=nil wireHit=nil clearWireVisuals() end
   ghostArrow.Parent=nil
  end
  refreshHotbar()
  updateBanners()
 end

 local function rotateBuild()
  buildRot=(buildRot+1)%4
  refreshHotbar()
  updateBanners()
 end

 local function toggleWalkMode()
  walkMode=not walkMode
  setUp(false) setDown(false)
  applyCameraMode()
  refreshHotbar()
  updateBanners()
 end

 -- Wire up hotbar & modal button events
 for s=1,9 do
  slotWidgets[s].btn.Activated:Connect(function()
   if edit then selectSlot(s) end
  end)
 end
 deletePill.Activated:Connect(function()
  if edit then setDeleteMode(not deleteMode) end
 end)
 invPill.Activated:Connect(function()
  if edit then setInvOpen(not invOpen) end
 end)
 invCloseBtn.Activated:Connect(function()
  setInvOpen(false)
 end)
 rotPill.Activated:Connect(function()
  if edit then rotateBuild() end
 end)
 viewPill.Activated:Connect(function()
  if edit then toggleWalkMode() end
 end)
 wirePill.Activated:Connect(function()
  if edit then setWireMode(not wireMode) end
 end)
 for ch=1,4 do
  chButtons[ch].Activated:Connect(function()
   wireChannel=ch refreshHotbar() updateBanners()
  end)
 end
 for _,tab in INV_TABS do
  tabButtons[tab.id].Activated:Connect(function()
   activeTab=tab.id
   refreshModalTabs()
   rebuildInvTab()
  end)
 end

 -- Live stock & ToolTier listeners
 for _,spec in allBlocks do
  local id=spec.id
  pl:GetAttributeChangedSignal("Stock"..id):Connect(function()
   if not edit then return end
   refreshHotbar()
   if invOpen then refreshModalCards() end
  end)
 end
 pl:GetAttributeChangedSignal("ToolTier"):Connect(function()
  if not edit then return end
  refreshHotbar()
  if invOpen then refreshModalCards() end
 end)

 rebuildInvTab()

 local function stop()
  if edit then
   local cam=workspace.CurrentCamera
   cam.CameraType=Enum.CameraType.Custom
   if oldFov then cam.FieldOfView=oldFov end
   pl.CameraMode=Enum.CameraMode.LockFirstPerson
   if oldIcon~=nil then input.MouseIconEnabled=oldIcon end
   cas:UnbindAction("BayEdit")
  end
  setUp(false) setDown(false)
  clearWireVisuals()
  wireMode=false wireSrc=nil wireHit=nil deleteMode=false invOpen=false
  editMeta=nil cell=nil canPlace=false outOfStockPreview=false
  lastConvWarn=nil lastConvOk=nil
  edit=false
  hotbarDock.Visible=false chBar.Visible=false invModal.Visible=false
  elev.Visible=false crosshair.Visible=false
  hud.Visible=false conveyorBanner.Visible=false hint.Visible=false
  pl:SetAttribute("Editing",nil)
  ghost.Parent=nil ghostArrow.Parent=nil srcGhost.Parent=nil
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
  return centers,sizes,kinds,mins,maxs
 end

 local function hasOverlap(center,c,sx,sy,sz,mins,maxs)
  local pad=.25
  local gMinX=center.X+(c.X-.5)*3+pad
  local gMaxX=center.X+(c.X+sx-.5)*3-pad
  local gMinY=center.Y+(c.Y-.5)*3+pad
  local gMaxY=center.Y+(c.Y+sy-.5)*3-pad
  local gMinZ=center.Z+(c.Z-.5)*3+pad
  local gMaxZ=center.Z+(c.Z+sz-.5)*3-pad
  for idx,mn in mins do
   local mx=maxs[idx]
   if gMinX<mx.X and gMaxX>mn.X and gMinY<mx.Y and gMaxY>mn.Y and gMinZ<mx.Z and gMaxZ>mn.Z then
    return true
   end
  end
  return false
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
  if travel or not canResume() then return end
  if input:GetFocusedTextBox() then return end

  -- Always let E or Escape close the open E inventory modal cleanly
  if edit and invOpen then
   if k.KeyCode==Enum.KeyCode.Escape or k.KeyCode==Enum.KeyCode.E then
    setInvOpen(false)
    return
   elseif k.KeyCode==Enum.KeyCode.B then
    stop()
    return
   end
   return
  end

  if used then return end

  if k.KeyCode==Enum.KeyCode.B then
   if edit then stop() elseif prompts.Enabled then
    local m=nearby()
    if m then
     local cam=workspace.CurrentCamera
     oldFov=cam.FieldOfView oldIcon=input.MouseIconEnabled
     editMeta=m
     camDist=m.capital and 42 or 20
     camHeight=m.capital and 24 or 16
     edit=true
     wireMode=false wireSrc=nil wireHit=nil deleteMode=false invOpen=false
     outOfStockPreview=false lastConvWarn=nil lastConvOk=nil
     activeKind=hotbar[activeSlot]
     pl:SetAttribute("Editing",true)
     prompts.Enabled=false
     hud.Visible=true hint.Visible=true hotbarDock.Visible=true
     applyCameraMode()
     refreshHotbar()
     updateBanners()
    end
   end
  elseif edit then
   if k.KeyCode==Enum.KeyCode.E then
    setInvOpen(true)
    return
   end
   if k.KeyCode==Enum.KeyCode.V then
    toggleWalkMode()
    return
   end
   if k.KeyCode==Enum.KeyCode.C then
    setWireMode(not wireMode)
    return
   end
   if k.KeyCode==Enum.KeyCode.X then
    setDeleteMode(not deleteMode)
    return
   end
   if k.KeyCode==Enum.KeyCode.R and not wireMode then
    rotateBuild()
    return
   end
   if wireMode then
    if k.KeyCode==Enum.KeyCode.One then wireChannel=1 refreshHotbar() updateBanners() return
    elseif k.KeyCode==Enum.KeyCode.Two then wireChannel=2 refreshHotbar() updateBanners() return
    elseif k.KeyCode==Enum.KeyCode.Three then wireChannel=3 refreshHotbar() updateBanners() return
    elseif k.KeyCode==Enum.KeyCode.Four then wireChannel=4 refreshHotbar() updateBanners() return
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
    local slotIdx=SLOT_KEY_INDEX[k.KeyCode.Name]
    if slotIdx then
     selectSlot(slotIdx)
     return
    end
    if k.UserInputType==Enum.UserInputType.MouseButton1 and cell then
     if deleteMode then
      signal:FireServer("Dock","Edit",0,{cell.X,cell.Y,cell.Z,0,buildRot})
     elseif canPlace then
      signal:FireServer("Dock","Edit",0,{cell.X,cell.Y,cell.Z,activeKind,buildRot})
     end
    end
   end
  end
 end)

 input.InputChanged:Connect(function(k,used)
  if not edit or used or invOpen or walkMode then return end
  if k.UserInputType==Enum.UserInputType.MouseWheel then
   local m=editMeta or bayMeta(pl:GetAttribute("Bay"))
   local step=(m and m.capital) and 4.0 or 2.2
   local mn=(m and m.minDist) or 13
   local mx=(m and m.maxDist) or 78
   camDist=math.clamp(camDist-k.Position.Z*step,mn,mx)
  end
 end)

 run.RenderStepped:Connect(function(dt)
  if not edit then return end
  local m=nearby()
  if not m or not canResume() then stop() return end
  editMeta=m

  local fleet=workspace:FindFirstChild("Ships")
  local frame=fleet and fleet:FindFirstChild("Ship "..pl.UserId)
  updateConveyorBanner(frame)

  local cam=workspace.CurrentCamera
  local center=m.center

  if not walkMode then
   local hDir=0
   local vDir=0
   if not invOpen then
    hDir=((input:IsKeyDown(Enum.KeyCode.Q) or input:IsKeyDown(Enum.KeyCode.A) or input:IsKeyDown(Enum.KeyCode.Left)) and 1 or 0)
     -((input:IsKeyDown(Enum.KeyCode.D) or input:IsKeyDown(Enum.KeyCode.Right)) and 1 or 0)
    vDir=((moveUp or input:IsKeyDown(Enum.KeyCode.Space) or input:IsKeyDown(Enum.KeyCode.W)) and 1 or 0)
     -((moveDown or input:IsKeyDown(Enum.KeyCode.LeftControl) or input:IsKeyDown(Enum.KeyCode.S)) and 1 or 0)
   end
   angle+=dt*1.7*hDir
   camHeight=math.clamp(camHeight+dt*(m.capital and 28 or 18)*vDir,3,m.maxH)
   cam.CFrame=F(center+V(camDist*math.sin(angle),camHeight,camDist*math.cos(angle)),center+V(0,math.clamp(camHeight*.48,2,m.capital and 22 or 16),0))
   cam.Focus=F(center)
   input.MouseBehavior=Enum.MouseBehavior.Default
  end

  if invOpen then
   cell=nil wireHit=nil canPlace=false
   ghost.Parent=nil ghostArrow.Parent=nil
   return
  end

  local pointer
  if walkMode then
   local vp=cam.ViewportSize
   pointer=cam:ViewportPointToRay(vp.X*.5,vp.Y*.5)
  else
   local mouse=input:GetMouseLocation()
   pointer=cam:ViewportPointToRay(mouse.X,mouse.Y)
  end

  cell=nil wireHit=nil canPlace=false ghost.Parent=nil ghostArrow.Parent=nil
  local hit
  if frame then
   local params=RaycastParams.new() params.FilterType=Enum.RaycastFilterType.Include params.FilterDescendantsInstances={frame}
   hit=workspace:Raycast(pointer.Origin,pointer.Direction*(m.capital and 220 or 110),params)
  end

  if wireMode then
   local centers,sizes=getModuleBounds(frame)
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
      local wCol=C(isController(mKind) and gold or chInfo[wireChannel].color)
      ghost.Color=wCol
      ghostOutline.Color3=wCol
      ghost.Parent=workspace
     end
    end
   end
   return
  end

  local removing=deleteMode
  local sx,sy,sz=blockSize(removing and 1 or activeKind,buildRot)
  if hit then
   local at=hit.Instance:GetAttribute("Cell")
   if not at then return end
   local n=hit.Normal
   local side=math.abs(n.X)>math.max(math.abs(n.Y),math.abs(n.Z)) and V(math.sign(n.X),0,0)
    or math.abs(n.Y)>math.abs(n.Z) and V(0,math.sign(n.Y),0)
    or V(0,0,math.sign(n.Z))
   cell=removing and at or (at+side)
   if not removing then
    if side.X<0 and sx>1 then cell-=V(sx-1,0,0) end
    if side.Y<0 and sy>1 then cell-=V(0,sy-1,0) end
    if side.Z<0 and sz>1 then cell-=V(0,0,sz-1) end
    cell=V(cell.X,math.max(0,cell.Y),cell.Z)
   end
  elseif not removing and pointer.Direction.Y<-.01 then
   local t=(m.floorY-pointer.Origin.Y)/pointer.Direction.Y
   if t>0 and t<(m.capital and 220 or 110) then
    local pos=(pointer.Origin+pointer.Direction*t-center)/3
    cell=V(math.round(pos.X),0,math.round(pos.Z))
   end
  end

  if not cell then
   if outOfStockPreview then outOfStockPreview=false updateBanners() end
   return
  end

  local lx,ly,lz=m.lim[1],m.lim[2],m.lim[3]
  if removing then
   if math.abs(cell.X)>lx or math.abs(cell.Z)>lz or cell.Y<0 or cell.Y>ly then cell=nil return end
   ghost.Position=center+cell*3
   ghost.Size=V(3.08,3.08,3.08)
   ghost.Color=C(ghostRed)
   ghostOutline.Color3=C(ghostRed)
   ghost.Parent=workspace
   return
  end

  -- Clamp visual out-of-bounds check (show RED when out of bounds or overlapping)
  local inBounds=not (cell.X<-lx or cell.X+sx-1>lx or cell.Y<0 or cell.Y+sy-1>ly or cell.Z<-lz or cell.Z+sz-1>lz)
  local overlap=false
  if inBounds and frame then
   local _,_,_,mins,maxs=getModuleBounds(frame)
   overlap=hasOverlap(center,cell,sx,sy,sz,mins,maxs)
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
  local gColor
  if not inBounds or overlap then
   gColor=C(ghostRed)
   canPlace=false
   if outOfStockPreview then outOfStockPreview=false updateBanners() end
  elseif unavailable then
   gColor=C(amber)
   canPlace=false
   if not outOfStockPreview then outOfStockPreview=true updateBanners() end
  else
   gColor=C(ice)
   canPlace=true
   if outOfStockPreview then outOfStockPreview=false updateBanners() end
  end

  ghost.Color=gColor
  ghostOutline.Color3=gColor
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
