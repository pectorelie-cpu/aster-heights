local pl=game.Players.LocalPlayer
local remote=game.ReplicatedStorage:WaitForChild("CrewSignals")
local S=require(script.Parent:WaitForChild("Signals"))
local A=require(script.Parent:WaitForChild("Acoustics"))
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local prompts=game:GetService("ProximityPromptService")
local C=Color3.fromHex

-- Color palette matching Star Citizen dark-glass theme
local INK,PANEL,ICE,GOLD,EMERALD,SAKURA,VIOLET,AMBER,CRIMSON,IVORY="060d14","0b1822","84f5ed","ffd166","66e896","ff9ed2","c6a4ff","ffb971","ff6758","eef1e8"

-- 3 radial wheel pages preserving legacy hand IDs (1..11), soundboard (12..17), and new hands (18..24)
local PAGES={
 {
  title="HANDS I",
  sub="FEATURED GESTURES",
  items={
   {id=18,label="6-7",sub="SIX-SEVEN HANDS",icon="sixseven",color=GOLD,kind="emote"},
   {id=6,label="Wave",sub="FRIENDLY WAVE",icon="wave",color=ICE,kind="emote"},
   {id=1,label="Thumbs Up",sub="AFFIRMATIVE",icon="thumbup",color=EMERALD,kind="emote"},
   {id=19,label="Peace",sub="V-SIGN",icon="peace",color="68ede7",kind="emote"},
   {id=20,label="Salute",sub="CREW SALUTE",icon="salute",color=AMBER,kind="emote"},
   {id=21,label="Heart",sub="TWO-HAND HEART",icon="heart",color=SAKURA,kind="emote"},
   {id=22,label="Shrug",sub="WHO KNOWS?",icon="shrug",color=VIOLET,kind="emote"},
   {id=11,label="Celebrate",sub="ARMS UP!",icon="celebrate",color=GOLD,kind="emote"},
  },
 },
 {
  title="HANDS II",
  sub="CLASSIC & BONUS",
  items={
   {id=10,label="Clap",sub="APPLAUSE",icon="clap",color=GOLD,kind="emote"},
   {id=23,label="Fist Bump",sub="RESPECT",icon="fist",color=AMBER,kind="emote"},
   {id=24,label="Mind Blown",sub="WHOA!",icon="mindblown",color=SAKURA,kind="emote"},
   {id=7,label="Point",sub="OVER THERE",icon="point",color=ICE,kind="emote"},
   {id=8,label="Me",sub="SELF POINT",icon="me",color=EMERALD,kind="emote"},
   {id=2,label="Thumbs Down",sub="NEGATIVE",icon="thumbdown",color=CRIMSON,kind="emote"},
   {id=9,label="So-so",sub="MAYBE",icon="soso",color=VIOLET,kind="emote"},
   {id=3,label="Rock",sub="RPS  •  ROCK",icon="rock",color="a8b8c4",kind="emote"},
   {id=4,label="Paper",sub="RPS  •  PAPER",icon="paper",color=IVORY,kind="emote"},
   {id=5,label="Scissors",sub="RPS  •  SCISSORS",icon="scissors",color=CRIMSON,kind="emote"},
  },
 },
 {
  title="AUDIO",
  sub="CREW SOUNDBOARD & RADIO",
  items={
   {id=12,label="Air horn",sub="ALERT BLAST",icon="horn",color=AMBER,kind="sound"},
   {id=13,label="Steam",sub="VENT HISS",icon="steam",color=ICE,kind="sound"},
   {id=14,label="Laser",sub="PEW PEW",icon="laser",color=CRIMSON,kind="sound"},
   {id=15,label="Level up",sub="FANFARE",icon="levelup",color=EMERALD,kind="sound"},
   {id=16,label="Blast",sub="IMPACT BOOM",icon="blast",color=GOLD,kind="sound"},
   {id=17,label="Wrong",sub="BUZZER",icon="wrong",color=CRIMSON,kind="sound"},
   {radio=1,label="Drift FM",sub="HEADSET RADIO",icon="radio",color=ICE,kind="radio"},
   {radio=2,label="Pulse FM",sub="SYNTH BEAT",icon="pulse",color=VIOLET,kind="radio"},
   {radio=3,label="Stop FM",sub="SILENCE RADIO",icon="stop",color="a8b8c4",kind="radio"},
   {mute=true,label="Mute SFX",sub="TOGGLE EFFECTS",icon="mute",color=SAKURA,kind="mute"},
  },
 },
}

-- Procedural vector icon renderer using crisp Frame/UIStroke/TextLabel geometry
local function mkPart(parent,px,py,sx,sy,col,rot,rad,trans)
 local f=Instance.new("Frame")
 f.AnchorPoint=Vector2.new(.5,.5)
 f.Position=UDim2.fromScale(px,py)
 f.Size=UDim2.fromScale(sx,sy)
 f.BackgroundColor3=C(col)
 f.BackgroundTransparency=trans or 0
 f.BorderSizePixel=0
 f.Rotation=rot or 0
 f.ZIndex=parent.ZIndex+1
 f.Parent=parent
 if rad and rad>0 then
  Instance.new("UICorner",f).CornerRadius=UDim.new(rad,0)
 end
 return f
end

local function mkRing(parent,px,py,sx,sy,col,thick,trans)
 local f=Instance.new("Frame")
 f.AnchorPoint=Vector2.new(.5,.5)
 f.Position=UDim2.fromScale(px,py)
 f.Size=UDim2.fromScale(sx,sy)
 f.BackgroundTransparency=1
 f.BorderSizePixel=0
 f.ZIndex=parent.ZIndex+1
 f.Parent=parent
 Instance.new("UICorner",f).CornerRadius=UDim.new(1,0)
 local s=Instance.new("UIStroke",f)
 s.Color=C(col) s.Thickness=thick or 2 s.Transparency=trans or 0
 return f
end

local function mkGlyph(parent,txt,px,py,sx,sy,col,font)
 local l=Instance.new("TextLabel")
 l.AnchorPoint=Vector2.new(.5,.5)
 l.Position=UDim2.fromScale(px,py)
 l.Size=UDim2.fromScale(sx,sy)
 l.BackgroundTransparency=1
 l.Text=txt
 l.TextColor3=C(col)
 l.Font=font or Enum.Font.GothamBlack
 l.TextScaled=true
 l.ZIndex=parent.ZIndex+1
 l.Parent=parent
 return l
end

local function drawIcon(parent,iconName,col)
 if iconName=="sixseven" then
  -- Bold iconic "6 7" with rhythmic balance arrows
  mkGlyph(parent,"6",0.30,0.44,0.42,0.62,col,Enum.Font.GothamBlack)
  mkGlyph(parent,"7",0.70,0.56,0.42,0.62,IVORY,Enum.Font.GothamBlack)
  mkPart(parent,0.30,0.82,0.22,0.06,col,0,0.5)
  mkPart(parent,0.22,0.80,0.12,0.05,col,40,0.5)
  mkPart(parent,0.38,0.80,0.12,0.05,col,-40,0.5)
  mkPart(parent,0.70,0.18,0.22,0.06,IVORY,0,0.5)
  mkPart(parent,0.62,0.20,0.12,0.05,IVORY,-40,0.5)
  mkPart(parent,0.78,0.20,0.12,0.05,IVORY,40,0.5)
 elseif iconName=="wave" then
  mkPart(parent,0.48,0.62,0.38,0.36,col,-14,0.25)
  mkPart(parent,0.34,0.38,0.10,0.28,col,-24,0.5)
  mkPart(parent,0.46,0.32,0.10,0.34,col,-12,0.5)
  mkPart(parent,0.58,0.34,0.10,0.32,col,-2,0.5)
  mkPart(parent,0.69,0.42,0.09,0.24,col,12,0.5)
  mkPart(parent,0.18,0.26,0.16,0.06,IVORY,-35,0.5,0.15)
  mkPart(parent,0.84,0.26,0.16,0.06,IVORY,35,0.5,0.15)
 elseif iconName=="thumbup" then
  mkPart(parent,0.54,0.62,0.40,0.34,col,0,0.22)
  mkPart(parent,0.26,0.64,0.16,0.32,IVORY,0,0.18)
  mkPart(parent,0.46,0.34,0.16,0.32,col,12,0.45)
  mkPart(parent,0.72,0.50,0.12,0.08,INK,0,0.5,0.4)
  mkPart(parent,0.72,0.66,0.12,0.08,INK,0,0.5,0.4)
 elseif iconName=="thumbdown" then
  mkPart(parent,0.54,0.38,0.40,0.34,col,0,0.22)
  mkPart(parent,0.26,0.36,0.16,0.32,IVORY,0,0.18)
  mkPart(parent,0.46,0.66,0.16,0.32,col,-12,0.45)
 elseif iconName=="peace" then
  mkPart(parent,0.50,0.68,0.34,0.30,col,0,0.28)
  mkPart(parent,0.38,0.36,0.12,0.46,col,-16,0.5)
  mkPart(parent,0.62,0.36,0.12,0.46,col,16,0.5)
  mkPart(parent,0.50,0.62,0.16,0.10,IVORY,0,0.4)
 elseif iconName=="salute" then
  mkPart(parent,0.50,0.28,0.56,0.11,col,-6,0.4)
  mkPart(parent,0.50,0.43,0.44,0.09,IVORY,0,0.4)
  mkPart(parent,0.30,0.62,0.44,0.13,col,-24,0.4)
  mkPart(parent,0.66,0.70,0.22,0.22,col,45,0.15)
 elseif iconName=="heart" then
  mkPart(parent,0.36,0.40,0.34,0.34,col,0,0.5)
  mkPart(parent,0.64,0.40,0.34,0.34,col,0,0.5)
  mkPart(parent,0.50,0.56,0.46,0.46,col,45,0.08)
  mkPart(parent,0.32,0.32,0.10,0.10,IVORY,0,0.5,0.35)
 elseif iconName=="shrug" then
  mkGlyph(parent,"?",0.50,0.36,0.48,0.56,col,Enum.Font.GothamBlack)
  mkPart(parent,0.20,0.66,0.26,0.10,IVORY,-24,0.5)
  mkPart(parent,0.80,0.66,0.26,0.10,IVORY,24,0.5)
  mkPart(parent,0.50,0.76,0.36,0.09,col,0,0.5)
 elseif iconName=="celebrate" then
  mkPart(parent,0.50,0.50,0.22,0.22,col,45,0.15)
  for k=0,7 do
   local ang=math.rad(k*45)
   local r=0.30
   mkPart(parent,0.5+math.cos(ang)*r,0.5+math.sin(ang)*r,0.18,0.07,k%2==0 and col or IVORY,k*45,0.5)
  end
 elseif iconName=="clap" then
  mkPart(parent,0.36,0.56,0.22,0.46,col,-22,0.35)
  mkPart(parent,0.64,0.56,0.22,0.46,IVORY,22,0.35)
  mkPart(parent,0.50,0.20,0.08,0.18,col,0,0.5)
  mkPart(parent,0.32,0.25,0.07,0.14,col,-32,0.5)
  mkPart(parent,0.68,0.25,0.07,0.14,col,32,0.5)
 elseif iconName=="fist" then
  mkPart(parent,0.50,0.52,0.54,0.42,col,0,0.25)
  for i=0,3 do
   mkPart(parent,0.30+i*0.13,0.42,0.11,0.22,IVORY,0,0.35,0.12)
  end
  mkPart(parent,0.46,0.68,0.38,0.11,INK,0,0.4,0.35)
 elseif iconName=="mindblown" then
  mkPart(parent,0.50,0.68,0.40,0.28,IVORY,0,0.5)
  mkPart(parent,0.50,0.44,0.24,0.24,col,45,0.15)
  mkPart(parent,0.22,0.32,0.18,0.08,col,-35,0.5)
  mkPart(parent,0.78,0.32,0.18,0.08,col,35,0.5)
  mkPart(parent,0.50,0.18,0.08,0.20,GOLD,0,0.5)
  mkPart(parent,0.30,0.18,0.08,0.16,col,-22,0.5)
  mkPart(parent,0.70,0.18,0.08,0.16,col,22,0.5)
 elseif iconName=="point" then
  mkPart(parent,0.38,0.56,0.34,0.28,col,0,0.25)
  mkPart(parent,0.68,0.48,0.42,0.13,IVORY,0,0.5)
  mkPart(parent,0.86,0.48,0.14,0.14,col,45,0.2)
 elseif iconName=="me" then
  mkRing(parent,0.50,0.32,0.28,0.28,col,2.5)
  mkPart(parent,0.50,0.68,0.50,0.28,col,0,0.38)
  mkPart(parent,0.50,0.66,0.16,0.16,IVORY,45,0.2)
 elseif iconName=="soso" then
  mkPart(parent,0.50,0.50,0.62,0.14,col,0,0.5)
  mkPart(parent,0.24,0.32,0.18,0.07,IVORY,-24,0.5)
  mkPart(parent,0.76,0.68,0.18,0.07,IVORY,-24,0.5)
 elseif iconName=="rock" then
  mkPart(parent,0.50,0.50,0.56,0.48,col,12,0.28)
  mkPart(parent,0.44,0.40,0.22,0.14,IVORY,-10,0.3,0.35)
 elseif iconName=="paper" then
  mkPart(parent,0.50,0.50,0.46,0.60,col,0,0.12)
  mkPart(parent,0.50,0.36,0.28,0.07,INK,0,0.5,0.45)
  mkPart(parent,0.50,0.50,0.28,0.07,INK,0,0.5,0.45)
  mkPart(parent,0.50,0.64,0.22,0.07,INK,0,0.5,0.45)
 elseif iconName=="scissors" then
  mkPart(parent,0.54,0.42,0.52,0.10,IVORY,-28,0.5)
  mkPart(parent,0.54,0.58,0.52,0.10,col,28,0.5)
  mkRing(parent,0.28,0.32,0.24,0.24,col,2.5)
  mkRing(parent,0.28,0.68,0.24,0.24,IVORY,2.5)
 elseif iconName=="horn" then
  mkPart(parent,0.38,0.52,0.36,0.22,col,0,0.2)
  mkPart(parent,0.62,0.52,0.26,0.52,col,0,0.25)
  mkPart(parent,0.82,0.36,0.16,0.06,IVORY,-28,0.5)
  mkPart(parent,0.84,0.52,0.18,0.06,IVORY,0,0.5)
  mkPart(parent,0.82,0.68,0.16,0.06,IVORY,28,0.5)
 elseif iconName=="steam" then
  for i=0,2 do
   mkPart(parent,0.32+i*0.18,0.50,0.10,0.52-i*0.08,col,12,0.5,0.1)
  end
  mkPart(parent,0.50,0.78,0.54,0.12,IVORY,0,0.5)
 elseif iconName=="laser" then
  mkPart(parent,0.50,0.50,0.72,0.11,col,-25,0.5)
  mkPart(parent,0.50,0.50,0.72,0.05,IVORY,-25,0.5)
  mkPart(parent,0.78,0.36,0.22,0.22,col,45,0.2)
 elseif iconName=="levelup" then
  mkPart(parent,0.50,0.38,0.36,0.12,col,-40,0.5)
  mkPart(parent,0.50,0.38,0.36,0.12,col,40,0.5)
  mkPart(parent,0.50,0.62,0.36,0.12,IVORY,-40,0.5)
  mkPart(parent,0.50,0.62,0.36,0.12,IVORY,40,0.5)
 elseif iconName=="blast" then
  for k=0,5 do
   mkPart(parent,0.50,0.50,0.70,0.12,k%2==0 and col or IVORY,k*30,0.5)
  end
  mkPart(parent,0.50,0.50,0.32,0.32,INK,0,0.5)
 elseif iconName=="wrong" then
  mkPart(parent,0.50,0.50,0.64,0.14,col,45,0.5)
  mkPart(parent,0.50,0.50,0.64,0.14,col,-45,0.5)
 elseif iconName=="radio" then
  mkPart(parent,0.50,0.58,0.58,0.40,col,0,0.18)
  mkPart(parent,0.54,0.28,0.44,0.06,IVORY,-22,0.5)
  mkRing(parent,0.36,0.58,0.20,0.20,INK,2)
  mkPart(parent,0.62,0.54,0.18,0.06,INK,0,0.5)
  mkPart(parent,0.62,0.64,0.18,0.06,INK,0,0.5)
 elseif iconName=="pulse" then
  for i,h in {0.24,0.52,0.74,0.42,0.64,0.28} do
   mkPart(parent,0.18+i*0.105,0.50,0.075,h,i%2==0 and col or IVORY,0,0.5)
  end
 elseif iconName=="stop" then
  mkRing(parent,0.50,0.50,0.64,0.64,col,2.5)
  mkPart(parent,0.50,0.50,0.34,0.34,IVORY,0,0.14)
 elseif iconName=="mute" then
  mkPart(parent,0.36,0.50,0.22,0.28,col,0,0.2)
  mkPart(parent,0.50,0.50,0.20,0.46,col,0,0.25)
  mkPart(parent,0.54,0.50,0.58,0.10,CRIMSON,45,0.5)
 end
end

-- === BUILD RADIAL EMOTE WHEEL UI ===
local gui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
gui.Name="AsterEmoteWheel"
gui.ResetOnSpawn=false gui.DisplayOrder=22 gui.IgnoreGuiInset=true gui.Enabled=false

local backdrop=Instance.new("TextButton",gui)
backdrop.Size=UDim2.fromScale(1,1) backdrop.Text="" backdrop.AutoButtonColor=false
backdrop.BackgroundColor3=C(INK) backdrop.BackgroundTransparency=.58 backdrop.BorderSizePixel=0
backdrop.Modal=false backdrop.ZIndex=1

local wheel=Instance.new("Frame",gui)
wheel.AnchorPoint=Vector2.new(.5,.5) wheel.Position=UDim2.fromScale(.5,.48)
wheel.Size=UDim2.fromOffset(520,520) wheel.BackgroundTransparency=1 wheel.ZIndex=2
local scale=Instance.new("UIScale",wheel)

-- Outer dark-glass ring & subtle inner accent ring
local outerRing=Instance.new("Frame",wheel)
outerRing.AnchorPoint=Vector2.new(.5,.5) outerRing.Position=UDim2.fromScale(.5,.5)
outerRing.Size=UDim2.fromOffset(476,476) outerRing.BackgroundColor3=C(PANEL)
outerRing.BackgroundTransparency=.42 outerRing.BorderSizePixel=0 outerRing.ZIndex=2
Instance.new("UICorner",outerRing).CornerRadius=UDim.new(1,0)
local outerStroke=Instance.new("UIStroke",outerRing)
outerStroke.Color=C(ICE) outerStroke.Thickness=1.6 outerStroke.Transparency=.48

local guideRing=Instance.new("Frame",wheel)
guideRing.AnchorPoint=Vector2.new(.5,.5) guideRing.Position=UDim2.fromScale(.5,.5)
guideRing.Size=UDim2.fromOffset(338,338) guideRing.BackgroundTransparency=1 guideRing.ZIndex=3
Instance.new("UICorner",guideRing).CornerRadius=UDim.new(1,0)
local guideStroke=Instance.new("UIStroke",guideRing)
guideStroke.Color=C(ICE) guideStroke.Thickness=1 guideStroke.Transparency=.78

-- Glowing directional selection needle pointing from hub to hovered pod
local needle=Instance.new("Frame",wheel)
needle.AnchorPoint=Vector2.new(.5,.5) needle.Position=UDim2.fromScale(.5,.5)
needle.Size=UDim2.fromOffset(6,138) needle.BackgroundTransparency=1 needle.ZIndex=4
local needleBar=Instance.new("Frame",needle)
needleBar.AnchorPoint=Vector2.new(.5,0) needleBar.Position=UDim2.fromScale(.5,0)
needleBar.Size=UDim2.fromOffset(4,48) needleBar.BackgroundColor3=C(GOLD)
needleBar.BorderSizePixel=0 needleBar.BackgroundTransparency=.12 needleBar.ZIndex=4
Instance.new("UICorner",needleBar).CornerRadius=UDim.new(1,0)

-- Center Hub Medallion displaying hovered emote icon, title, subtitle & cooldown
local hub=Instance.new("Frame",wheel)
hub.AnchorPoint=Vector2.new(.5,.5) hub.Position=UDim2.fromScale(.5,.5)
hub.Size=UDim2.fromOffset(162,162) hub.BackgroundColor3=C(INK)
hub.BackgroundTransparency=.08 hub.BorderSizePixel=0 hub.ZIndex=6
Instance.new("UICorner",hub).CornerRadius=UDim.new(1,0)
local hubStroke=Instance.new("UIStroke",hub)
hubStroke.Color=C(GOLD) hubStroke.Thickness=2.2 hubStroke.Transparency=.22

local hubIconHost=Instance.new("Frame",hub)
hubIconHost.AnchorPoint=Vector2.new(.5,.5) hubIconHost.Position=UDim2.fromScale(.5,.34)
hubIconHost.Size=UDim2.fromOffset(56,56) hubIconHost.BackgroundTransparency=1 hubIconHost.ZIndex=7

local hubTitle=Instance.new("TextLabel",hub)
hubTitle.AnchorPoint=Vector2.new(.5,.5) hubTitle.Position=UDim2.fromScale(.5,.63)
hubTitle.Size=UDim2.fromOffset(142,26) hubTitle.BackgroundTransparency=1
hubTitle.Font=Enum.Font.GothamBold hubTitle.TextSize=16 hubTitle.TextColor3=C(IVORY)
hubTitle.Text="6-7" hubTitle.ZIndex=7

local hubSub=Instance.new("TextLabel",hub)
hubSub.AnchorPoint=Vector2.new(.5,.5) hubSub.Position=UDim2.fromScale(.5,.78)
hubSub.Size=UDim2.fromOffset(140,16) hubSub.BackgroundTransparency=1
hubSub.Font=Enum.Font.Code hubSub.TextSize=10 hubSub.TextColor3=C(GOLD)
hubSub.Text="SIX-SEVEN HANDS" hubSub.ZIndex=7

local hubCool=Instance.new("TextLabel",hub)
hubCool.AnchorPoint=Vector2.new(.5,.5) hubCool.Position=UDim2.fromScale(.5,.89)
hubCool.Size=UDim2.fromOffset(110,14) hubCool.BackgroundTransparency=1
hubCool.Font=Enum.Font.Code hubCool.TextSize=9 hubCool.TextColor3=C(EMERALD)
hubCool.Text="READY" hubCool.ZIndex=7

-- Bottom page tab strip
local tabBar=Instance.new("Frame",gui)
tabBar.AnchorPoint=Vector2.new(.5,.5) tabBar.Position=UDim2.fromScale(.5,.88)
tabBar.Size=UDim2.fromOffset(480,38) tabBar.BackgroundTransparency=1 tabBar.ZIndex=8
local tabLayout=Instance.new("UIListLayout",tabBar)
tabLayout.FillDirection=Enum.FillDirection.Horizontal
tabLayout.HorizontalAlignment=Enum.HorizontalAlignment.Center
tabLayout.Padding=UDim.new(0,8)

local page,hovered,cooldown,icon,mouse=1,1,0,true,nil
local gHoldStart,gHoldMoved=nil,false
local podFrames={}
local pageBtns={}
local lastHubIconKey=""
local muted=false

local function setModal(on)
 local flag=on==true
 for _,d in gui:GetDescendants() do
  if d:IsA("GuiButton") then d.Modal=flag end
 end
end

local function close()
 if not gui.Enabled then return end
 gui.Enabled=false
 gHoldStart=nil
 gHoldMoved=false
 setModal(false)
 local char=pl.Character
 local third=pl:GetAttribute("ThirdPerson")==true
 local inUI=pl:GetAttribute("Editing") or pl:GetAttribute("ModalOpen") or (char and char:GetAttribute("Piloting"))
 if not inUI and not third then
  pl.CameraMode=Enum.CameraMode.LockFirstPerson
  input.MouseBehavior=Enum.MouseBehavior.LockCenter
  input.MouseIconEnabled=false
 elseif third and not inUI then
  pl.CameraMode=Enum.CameraMode.Classic
  input.MouseBehavior=Enum.MouseBehavior.Default
  input.MouseIconEnabled=true
 else
  input.MouseIconEnabled=icon
  input.MouseBehavior=mouse
 end
 prompts.Enabled=true pl:SetAttribute("CommsOpen",nil)
end

local function updateHub(idx)
 local items=PAGES[page].items
 local entry=items[idx] or items[1]
 if not entry then return end
 hovered=idx
 local col=entry.color or ICE
 hubStroke.Color=C(col)
 needleBar.BackgroundColor3=C(col)
 outerStroke.Color=C(col)
 outerStroke.Transparency=.55
 hubTitle.Text=(entry.mute and muted) and "Unmute SFX" or entry.label
 hubSub.Text=entry.sub or PAGES[page].sub

 local n=#items
 local angDeg=((idx-1)/n)*360
 needle.Rotation=angDeg
 needle.Visible=true

 local key=page..":"..idx..":"..tostring(muted)
 if key~=lastHubIconKey then
  lastHubIconKey=key
  hubIconHost:ClearAllChildren()
  drawIcon(hubIconHost,entry.icon,col)
 end

 for j,p in podFrames do
  local act=(j==idx)
  p.btn.BackgroundColor3=C(act and "153140" or PANEL)
  p.btn.BackgroundTransparency=act and .05 or .26
  p.stroke.Color=C(act and p.entry.color or "3d5969")
  p.stroke.Thickness=act and 2.2 or 1
  p.stroke.Transparency=act and .02 or .52
  p.lbl.TextColor3=C(act and IVORY or "c3d4dc")
 end
end

local function trigger(idx)
 local entry=PAGES[page].items[idx]
 if not entry then return end
 if entry.mute then
  muted=A.mute()
  lastHubIconKey=""
  updateHub(idx)
  return
 end
 if entry.radio then
  A.tune(entry.radio)
  close()
  return
 end
 if os.clock()<cooldown then return end
 local isSound=(entry.kind=="sound")
 cooldown=os.clock()+(isSound and 2.55 or 1.7)
 remote:FireServer(entry.id)
 close()
end

local function buildPage(n)
 page=n
 for _,p in podFrames do p.btn:Destroy() end
 table.clear(podFrames)
 lastHubIconKey=""

 local items=PAGES[page].items
 local count=#items
 local radius=169
 for j,entry in items do
  local ang=math.rad(((j-1)/count)*360-90)
  local px=260+math.cos(ang)*radius
  local py=260+math.sin(ang)*radius

  local btn=Instance.new("TextButton",wheel)
  btn.AnchorPoint=Vector2.new(.5,.5)
  btn.Position=UDim2.fromOffset(px,py)
  btn.Size=UDim2.fromOffset(count>8 and 86 or 96,count>8 and 86 or 96)
  btn.BackgroundColor3=C(PANEL) btn.BackgroundTransparency=.26
  btn.BorderSizePixel=0 btn.Text="" btn.AutoButtonColor=false
  btn.Modal=(gui.Enabled==true) btn.ZIndex=5
  Instance.new("UICorner",btn).CornerRadius=UDim.new(1,0)
  local st=Instance.new("UIStroke",btn)
  st.Color=C("3d5969") st.Thickness=1 st.Transparency=.52

  local iconBox=Instance.new("Frame",btn)
  iconBox.AnchorPoint=Vector2.new(.5,.5) iconBox.Position=UDim2.fromScale(.5,.37)
  iconBox.Size=UDim2.fromOffset(count>8 and 36 or 42,count>8 and 36 or 42)
  iconBox.BackgroundTransparency=1 iconBox.ZIndex=6
  drawIcon(iconBox,entry.icon,entry.color or ICE)

  local lbl=Instance.new("TextLabel",btn)
  lbl.AnchorPoint=Vector2.new(.5,.5) lbl.Position=UDim2.fromScale(.5,.73)
  lbl.Size=UDim2.new(1,-10,0,18) lbl.BackgroundTransparency=1
  lbl.Font=Enum.Font.GothamBold lbl.TextSize=count>8 and 10 or 11
  lbl.TextColor3=C("c3d4dc") lbl.TextTruncate=Enum.TextTruncate.AtEnd
  lbl.Text=(entry.mute and muted) and "Unmute" or entry.label lbl.ZIndex=6

  local num=Instance.new("TextLabel",btn)
  num.AnchorPoint=Vector2.new(.5,.5) num.Position=UDim2.fromScale(.5,.14)
  num.Size=UDim2.fromOffset(18,12) num.BackgroundTransparency=1
  num.Font=Enum.Font.Code num.TextSize=9 num.TextColor3=C(entry.color or ICE)
  num.Text=j<=10 and tostring(j%10) or "" num.ZIndex=6

  btn.MouseEnter:Connect(function() updateHub(j) end)
  btn.Activated:Connect(function() trigger(j) end)
  podFrames[j]={btn=btn,stroke=st,lbl=lbl,entry=entry}
 end

 for i,pb in pageBtns do
  local act=(i==page)
  pb.btn.BackgroundColor3=C(act and "153140" or INK)
  pb.btn.BackgroundTransparency=act and .08 or .32
  pb.btn.TextColor3=C(act and GOLD or "a8bcc7")
  pb.stroke.Color=C(act and GOLD or "3d5969")
 end
 updateHub(1)
end

for i,pg in PAGES do
 local b=Instance.new("TextButton",tabBar)
 b.Size=UDim2.fromOffset(112,34) b.BorderSizePixel=0
 b.Font=Enum.Font.GothamBold b.TextSize=11 b.Text=pg.title
 b.AutoButtonColor=false b.Modal=false b.ZIndex=9
 Instance.new("UICorner",b).CornerRadius=UDim.new(1,0)
 local st=Instance.new("UIStroke",b) st.Thickness=1.2 st.Transparency=.32
 b.Activated:Connect(function() buildPage(i) end)
 pageBtns[i]={btn=b,stroke=st}
end
local closeBtn=Instance.new("TextButton",tabBar)
closeBtn.Size=UDim2.fromOffset(88,34) closeBtn.BorderSizePixel=0
closeBtn.BackgroundColor3=C("261215") closeBtn.BackgroundTransparency=.22
closeBtn.Font=Enum.Font.GothamBold closeBtn.TextSize=11
closeBtn.TextColor3=C(CRIMSON) closeBtn.Text="CLOSE [X]"
closeBtn.AutoButtonColor=false closeBtn.Modal=false closeBtn.ZIndex=9
Instance.new("UICorner",closeBtn).CornerRadius=UDim.new(1,0)
local cs=Instance.new("UIStroke",closeBtn) cs.Color=C(CRIMSON) cs.Thickness=1.2 cs.Transparency=.35
closeBtn.Activated:Connect(close)
backdrop.Activated:Connect(function()
 if not gui.Enabled then return end
 local m=input:GetMouseLocation()
 local center=wheel.AbsolutePosition+wheel.AbsoluteSize*.5
 local dx,dy=m.X-center.X,m.Y-center.Y
 local dist=math.sqrt(dx*dx+dy*dy)/math.max(.2,scale.Scale)
 if dist>58 and dist<=246 then
  trigger(hovered)
 else
  close()
 end
end)

local function show(n)
 if not gui.Enabled then
  icon=input.MouseIconEnabled mouse=input.MouseBehavior
  gui.Enabled=true prompts.Enabled=false pl:SetAttribute("CommsOpen",true)
 end
 buildPage(n)
 setModal(true)
end

local function allowed()
 local c=pl.Character local cam=workspace.CurrentCamera
 local onPlanet=c and typeof(c:GetAttribute("PlanetUp"))=="Vector3" and c:GetAttribute("PlanetUp").Magnitude>1e-3
 return c and c:GetAttribute("CheckedIn") and not c:GetAttribute("Flying") and not c:GetAttribute("Piloting") and not pl:GetAttribute("Editing") and not pl:GetAttribute("ModalOpen") and cam and (cam.CameraType==Enum.CameraType.Custom or onPlanet) and pl:GetAttribute("Faction")
end

input.InputBegan:Connect(function(key,used)
 if input:GetFocusedTextBox() then return end
 local k=key.KeyCode.Name
 if k=="G" or k=="H" then
  if used then return end
  local target=k=="G" and 1 or 3
  if gui.Enabled and page==target then
   close()
  elseif allowed() and (gui.Enabled or prompts.Enabled) then
   show(target)
   if k=="G" then gHoldStart=os.clock() gHoldMoved=false end
  end
 elseif gui.Enabled then
  if k=="X" or k=="Escape" then close() return end
  if k=="E" then buildPage((page%#PAGES)+1) return end
  if k=="Q" then buildPage(((page-2)%#PAGES)+1) return end
  local j=table.find({"One","Two","Three","Four","Five","Six","Seven","Eight","Nine","Zero"},k)
  if j and PAGES[page].items[j] then trigger(j) end
 end
end)

input.InputEnded:Connect(function(key)
 if key.KeyCode==Enum.KeyCode.G and gHoldStart then
  local held=os.clock()-gHoldStart
  local moved=gHoldMoved
  gHoldStart=nil
  gHoldMoved=false
  if gui.Enabled and page==1 and held>=0.22 and moved then
   trigger(hovered)
  end
 end
end)

input.InputChanged:Connect(function(chg)
 if not gui.Enabled then return end
 if chg.UserInputType==Enum.UserInputType.MouseWheel then
  local dir=chg.Position.Z>0 and -1 or 1
  local nextPg=((page-1+dir)%#PAGES)+1
  buildPage(nextPg)
 end
end)

remote.OnClientEvent:Connect(function(player,n,start)
 if not player or not player.Character or not player.Character.PrimaryPart then return end
 local isSound=(n>=12 and n<=17)
 if not isSound then S.play(player,n,start) end
 if n==10 or n==11 or isSound or n==18 or n==23 then
  A.board(player.Character.PrimaryPart,n,start)
 end
end)

run:BindToRenderStep("CrewComms",Enum.RenderPriority.Camera.Value+18,function()
 S.update()
 if not gui.Enabled then return end
 if not allowed() then close() return end
 local vp=workspace.CurrentCamera.ViewportSize
 scale.Scale=math.min(1.18,vp.X/580,vp.Y/610)
 input.MouseIconEnabled=true input.MouseBehavior=Enum.MouseBehavior.Default

 -- Smooth mouse-angle radial slice tracking
 local m=input:GetMouseLocation()
 local center=wheel.AbsolutePosition+wheel.AbsoluteSize*.5
 local dx,dy=m.X-center.X,m.Y-center.Y
 local dist=math.sqrt(dx*dx+dy*dy)/math.max(.2,scale.Scale)
 if dist>58 and dist<=260 then
  local count=#PAGES[page].items
  local ang=(math.deg(math.atan2(dy,dx))+90)%360
  local idx=math.floor((ang/360)*count+0.5)%count+1
  if idx~=hovered then
   updateHub(idx)
   if gHoldStart then gHoldMoved=true end
  end
 end

 local rem=cooldown-os.clock()
 if rem>0 then
  hubCool.Text=string.format("%.1fs",rem)
  hubCool.TextColor3=C(AMBER)
 else
  hubCool.Text="Q/E OR SCROLL PAGE"
  hubCool.TextColor3=C(EMERALD)
 end
end)

pl.CharacterRemoving:Connect(close)
