local pl=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local prompts=game:GetService("ProximityPromptService")
local C,F=Color3.fromHex,CFrame.new
local session
local W={}
local signal
local function read(k,d) return pl:GetAttribute(k) or d end
function W.active() return session~=nil end
function W.close()
 if not session then return end
 local s=session session=nil
 if signal then signal:FireServer("Cuff",false) end
 run:UnbindFromRenderStep("AsterCuff")
 game:GetService("ContextActionService"):UnbindAction("CuffControls")
 local cam=workspace.CurrentCamera
 if cam then
  cam.CameraType=s.onPlanet and Enum.CameraType.Scriptable or s.kind
  cam.FieldOfView=s.fov cam.CFrame=s.start
 end
 pl.CameraMode=s.mode
 input.MouseBehavior=s.behavior input.MouseIconEnabled=s.icon
 prompts.Enabled=s.enabled
end
function W.toggle(remote,freeze)
 if session then W.close() return end
 local cam=workspace.CurrentCamera
 if not cam then return end
 local char=pl.Character
 local root=char and char.PrimaryPart
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local rawUp=char and char:GetAttribute("PlanetUp")
 local onPlanet=typeof(rawUp)=="Vector3" and rawUp.Magnitude>1e-3
 local up=onPlanet and rawUp.Unit or Vector3.new(0,1,0)
 if not root or not hum or hum.Health<=0 or root.Anchored or not prompts.Enabled or (cam.CameraType==Enum.CameraType.Scriptable and not onPlanet) then return end
 signal=remote
 local s={start=cam.CFrame,kind=cam.CameraType,fov=cam.FieldOfView,mode=pl.CameraMode,enabled=prompts.Enabled,
  icon=input.MouseIconEnabled,behavior=input.MouseBehavior,t=0,up=up,onPlanet=onPlanet}
 session=s
 signal:FireServer("Cuff",true)
 freeze("CuffControls")
 prompts.Enabled=false cam.CameraType=Enum.CameraType.Scriptable pl.CameraMode=Enum.CameraMode.Classic
 local heading=cam.CFrame.LookVector-up*cam.CFrame.LookVector:Dot(up)
 if heading.Magnitude<.001 then
  heading=root.CFrame.LookVector-up*root.CFrame.LookVector:Dot(up)
 end
 if heading.Magnitude<.001 then
  local ref=math.abs(up.X)<.9 and Vector3.new(1,0,0) or Vector3.new(0,0,1)
  heading=ref-up*ref:Dot(up)
 end
 local target=CFrame.lookAt(s.start.Position,s.start.Position+heading.Unit-up*.18,up)
 input.MouseIconEnabled=true
 run:BindToRenderStep("AsterCuff",Enum.RenderPriority.Camera.Value+3,function(dt)
  local c=workspace.CurrentCamera
  if not c or not root.Parent or root.Anchored or not hum.Parent or hum.Health<=0 or hum.MoveDirection.Magnitude>0.1 or hum.Jump then W.close() return end
  s.t=math.min(1,s.t+dt*3.2)
  local t=s.t*s.t*(3-2*s.t)
  c.CFrame=s.start:Lerp(target,t) c.FieldOfView=s.fov+(47-s.fov)*t
  input.MouseBehavior=Enum.MouseBehavior.Default input.MouseIconEnabled=true
 end)
end
local function location(pos)
 if (pos-Vector3.new(-18500,28500,-135000)).Magnitude<=420 then
  return "OBSIDIAN RIFT","BLACK MARKET TIER V  •  +65% SC"
 end
 if (pos-Vector3.new(0,2200,-10000)).Magnitude<=1500 then
  return "NOVA-9 PLANET","NO AIR  •  USE SUIT O2"
 end
 if (pos-Vector3.new(-6500,2400,-6800)).Magnitude<=1400 then
  return "JAVA-7 PLANET","FRESH AIR  •  SAFE TO BREATHE"
 end
 if (pos-Vector3.new(16500,17800,-24500)).Magnitude<=2600 then
  return "CRYO-4 GIANT","SUB-ZERO  •  NO O2"
 end
 if (pos-Vector3.new(-21500,-14500,-26500)).Magnitude<=3100 then
  return "PYRO-X GIANT","SCORCHING ASH  •  NO O2"
 end
 if (pos-Vector3.new(21500,11800,28000)).Magnitude<=3500 then
  return "AETHER-9 GIANT","FRESH AIR  •  HYPER-O2"
 end
 if (pos-Vector3.new(2460,2655,-3325)).Magnitude<=180 then
  return "TITAN BAY 17","MEGA-YARD  •  +25% MARKET BONUS"
 end
 if (pos-Vector3.new(2200,2650,-3200)).Magnitude<=620 then
  return "AETHERIA STATION","ORBITAL SHIPYARD & FOUNDRY"
 end
 if (pos-Vector3.new(400,1700,-60)).Magnitude<=110 then
  return "COFFEE EXCHANGE","+25% BONUS SC FOR BEANS"
 end
 if (pos-Vector3.new(-384,1700,-48)).Magnitude<=28 or (pos-Vector3.new(60,1600,-396)).Magnitude<=28 then
  return "MINING SHOP","PERSONAL GEAR (PICKAXES & SUITS)"
 end
 local x,y,z=pos.X,pos.Y-1600,pos.Z
 local deck=12+(workspace:GetAttribute("SuiteLevels") or 5)*14
 if x< -330 and x> -440 and y>96 and y<120 then
  for j,stop in {-256,-60,136} do
   if math.abs(z-stop)<34 then return ({"ORBIT BANK","MERIDIAN REALTY","VECTOR PARTS"})[j],"T1    /    PLATFORM 0"..(j+2) end
  end
 end
 if math.abs(x)<336 and z>=-573 and z<=-467 and y>=-70 and y< -29 then
  return string.format("DRY DOCKS    /    BAY %02d",math.floor((x+336)/56)+1),"",true
 end
 if x>9 and x<24 and z< -468 and z> -482 then return "L2    /    CONCOURSE","ASTER HEIGHTS" end
 if z< -402 and z> -469 and x<40 and x>8 then return "L2    /    SKYWALK","BAY 07 ACCESS" end
 if z< -365 and z> -425 and x>=18 then return "BAY REGISTRY","ASTER HEIGHTS    /    T2" end
 if z< -120 and z>=-428 and x<21 and x> -69 then
  return "T1    /    METRO",z< -360 and "DRY DOCKS" or z> -190 and "HOTEL STATION" or "IN TRANSIT"
 end
 if x>=-66 and x<=80 and y>=10 and z>=5 and z<109 then
  local floor=math.floor((y-12)/14)+1
  local area=y>=deck and "ROOFTOP" or x>66 and "EAST LIFT" or z<57 and "LOBBY" or "LEVEL "..floor
  if z>69 and math.abs(x)<60 and y<deck then area="ROOM "..(floor*100+math.floor((x+60)/24)+1) end
  return "ASTER HOTEL    /    "..area,"YOUR ROOM    "..read("Suite","--")
 end
 if x*x+z*z<540^2 and y>=-12 and y<367 then return "ASTER HEIGHTS","OXYGEN DOME    /    "..(z< -25 and "PLAZA" or "HOTEL PLAZA") end
 return "ASTER ORBIT","NEAR ASTER HEIGHTS"
end
W.location=location
function W.mount(watch)
 local g=Instance.new("SurfaceGui") g.ResetOnSpawn=false
 g.Name="Suit OS" g.Adornee=watch g.Face=Enum.NormalId.Back g.LightInfluence=0
 g.AlwaysOnTop=true g.Active=true g.CanvasSize=Vector2.new(920,520) g.Enabled=false
 g.Parent=pl:WaitForChild("PlayerGui")
 local function bar(x,y,w,h,color,alpha,parent)
  local f=Instance.new("Frame")
  f.Position=UDim2.fromOffset(x,y) f.Size=UDim2.fromOffset(w,h)
  f.BorderSizePixel=0 f.BackgroundColor3=C(color) f.BackgroundTransparency=alpha or .18
  f.Parent=parent or g return f
 end
 local function label(x,y,w,h,txt,size,color,bg,fn,stroke,alpha,font,radius)
  local p=Instance.new(fn and "TextButton" or "TextLabel")
  p.Size=UDim2.fromOffset(w,h) p.Position=UDim2.fromOffset(x,y)
  p.BorderSizePixel=0
  local baseAlpha=bg and (alpha or .34) or 1
  p.BackgroundTransparency=baseAlpha
  if bg then
   p.BackgroundColor3=C(bg)
   local r=radius~=nil and radius or (w>=900 and 4 or 2)
   if r>0 then Instance.new("UICorner",p).CornerRadius=UDim.new(0,r) end
  end
  local st
  if stroke then
   st=Instance.new("UIStroke",p) st.Color=C(stroke) st.Thickness=1 st.Transparency=.72
   st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
  end
  p.Font=font or Enum.Font.GothamMedium p.Text=txt p.TextSize=size p.TextColor3=C(color)
  if fn then
   p.Modal=false p.AutoButtonColor=false p.Activated:Connect(fn)
   local baseBg=bg and C(bg)
   p.MouseEnter:Connect(function()
    if bg then p.BackgroundColor3=C("10202e") p.BackgroundTransparency=.18 end
    if st then st.Transparency=.42 end
   end)
   p.MouseLeave:Connect(function()
    if bg then p.BackgroundColor3=baseBg p.BackgroundTransparency=baseAlpha end
    if st then st.Transparency=.72 end
   end)
  end
  p.Parent=g return p
 end
 local white,mint,gold="f3f0e6","84f5ed","ffb971"
 local activeTab="STATUS"
 local clanGui=nil
 local function closeClanModal()
  if clanGui then clanGui:Destroy() clanGui=nil end
 end
 local origMod=require(game.ReplicatedStorage:WaitForChild("Origins"))
 local clanCost=(origMod.clanConfig and origMod.clanConfig.createCost) or 10000
 local clanColors=(origMod.clanConfig and origMod.clanConfig.colors) or {"84f5ed","ffb971","66e896","c6a4ff","ff6758","ffd46a"}
 local function openClanModal()
  closeClanModal()
  W.close()
  local mg=Instance.new("ScreenGui")
  mg.Name="ClanCreatorGui" mg.ResetOnSpawn=false mg.DisplayOrder=25 mg.IgnoreGuiInset=false
  mg.Parent=pl:WaitForChild("PlayerGui")
  clanGui=mg
  pl.CameraMode=Enum.CameraMode.Classic
  input.MouseBehavior=Enum.MouseBehavior.Default
  input.MouseIconEnabled=true
  prompts.Enabled=false
  local backdrop=Instance.new("TextButton",mg)
  backdrop.Size=UDim2.fromScale(1,1) backdrop.BackgroundColor3=C("03070c")
  backdrop.BackgroundTransparency=.45 backdrop.Text="" backdrop.Modal=true backdrop.AutoButtonColor=false
  local card=Instance.new("Frame",mg)
  card.AnchorPoint=Vector2.new(.5,.5) card.Position=UDim2.fromScale(.5,.5)
  card.Size=UDim2.fromOffset(440,360) card.BackgroundColor3=C("060d14") card.BackgroundTransparency=.08
  card.BorderSizePixel=0
  Instance.new("UICorner",card).CornerRadius=UDim.new(0,6)
  local st=Instance.new("UIStroke",card) st.Color=C(mint) st.Thickness=1.2 st.Transparency=.35
  local hdr=Instance.new("TextLabel",card)
  hdr.Position=UDim2.fromOffset(22,16) hdr.Size=UDim2.fromOffset(396,30) hdr.BackgroundTransparency=1
  hdr.Font=Enum.Font.GothamBold hdr.TextSize=20 hdr.TextColor3=C(mint) hdr.TextXAlignment=Enum.TextXAlignment.Left
  hdr.Text="CREATE A CLAN  •  "..clanCost.." SC"
  local nameLbl=Instance.new("TextLabel",card)
  nameLbl.Position=UDim2.fromOffset(22,60) nameLbl.Size=UDim2.fromOffset(396,18) nameLbl.BackgroundTransparency=1
  nameLbl.Font=Enum.Font.GothamBold nameLbl.TextSize=11 nameLbl.TextColor3=C("a8c2d0") nameLbl.TextXAlignment=Enum.TextXAlignment.Left
  nameLbl.Text="CLAN NAME (3–18 CHARACTERS)"
  local nameBox=Instance.new("TextBox",card)
  nameBox.Position=UDim2.fromOffset(22,82) nameBox.Size=UDim2.fromOffset(396,36)
  nameBox.BackgroundColor3=C("0c1926") nameBox.BorderSizePixel=0 nameBox.Font=Enum.Font.GothamMedium
  nameBox.TextSize=15 nameBox.TextColor3=C(white) nameBox.PlaceholderText="Star Brewers" nameBox.Text="" nameBox.ClearTextOnFocus=false
  Instance.new("UICorner",nameBox).CornerRadius=UDim.new(0,4)
  Instance.new("UIStroke",nameBox).Color=C(mint)
  local tagLbl=Instance.new("TextLabel",card)
  tagLbl.Position=UDim2.fromOffset(22,128) tagLbl.Size=UDim2.fromOffset(396,18) tagLbl.BackgroundTransparency=1
  tagLbl.Font=Enum.Font.GothamBold tagLbl.TextSize=11 tagLbl.TextColor3=C("a8c2d0") tagLbl.TextXAlignment=Enum.TextXAlignment.Left
  tagLbl.Text="CLAN TAG (2–4 LETTERS/NUMBERS)"
  local tagBox=Instance.new("TextBox",card)
  tagBox.Position=UDim2.fromOffset(22,150) tagBox.Size=UDim2.fromOffset(180,36)
  tagBox.BackgroundColor3=C("0c1926") tagBox.BorderSizePixel=0 tagBox.Font=Enum.Font.GothamBold
  tagBox.TextSize=16 tagBox.TextColor3=C(gold) tagBox.PlaceholderText="STAR" tagBox.Text="" tagBox.ClearTextOnFocus=false
  Instance.new("UICorner",tagBox).CornerRadius=UDim.new(0,4)
  Instance.new("UIStroke",tagBox).Color=C(gold)
  local previewLbl=Instance.new("TextLabel",card)
  previewLbl.Position=UDim2.fromOffset(214,150) previewLbl.Size=UDim2.fromOffset(204,36)
  previewLbl.BackgroundColor3=C("0a141f") previewLbl.BorderSizePixel=0 previewLbl.Font=Enum.Font.GothamBold
  previewLbl.TextSize=14 previewLbl.TextColor3=C(mint) previewLbl.Text="[STAR] Star Brewers"
  Instance.new("UICorner",previewLbl).CornerRadius=UDim.new(0,4)
  local pickedCol=clanColors[1]
  local colBtns={}
  local function updatePrev()
   local t=string.upper(string.gsub(tagBox.Text or "","[^%w]",""))
   if #t>4 then t=string.sub(t,1,4) end
   local n=nameBox.Text or ""
   previewLbl.Text="["..(t~="" and t or "TAG").."] "..(n~="" and n or "Clan Name")
   previewLbl.TextColor3=C(pickedCol)
   for i,b in ipairs(colBtns) do
    local bs=b:FindFirstChildOfClass("UIStroke")
    if bs then bs.Thickness=(clanColors[i]==pickedCol) and 2.5 or 1 bs.Transparency=(clanColors[i]==pickedCol) and 0 or .65 end
   end
  end
  nameBox:GetPropertyChangedSignal("Text"):Connect(updatePrev)
  tagBox:GetPropertyChangedSignal("Text"):Connect(updatePrev)
  local cLbl=Instance.new("TextLabel",card)
  cLbl.Position=UDim2.fromOffset(22,198) cLbl.Size=UDim2.fromOffset(396,18) cLbl.BackgroundTransparency=1
  cLbl.Font=Enum.Font.GothamBold cLbl.TextSize=11 cLbl.TextColor3=C("a8c2d0") cLbl.TextXAlignment=Enum.TextXAlignment.Left
  cLbl.Text="TAG COLOR"
  for i,hex in ipairs(clanColors) do
   local cb=Instance.new("TextButton",card)
   cb.Position=UDim2.fromOffset(22+(i-1)*67,222) cb.Size=UDim2.fromOffset(58,34)
   cb.BackgroundColor3=C(hex) cb.BorderSizePixel=0 cb.Text="" cb.AutoButtonColor=true
   Instance.new("UICorner",cb).CornerRadius=UDim.new(0,4)
   local bs=Instance.new("UIStroke",cb) bs.Color=C(white) bs.Thickness=1 bs.Transparency=.65
   cb.Activated:Connect(function() pickedCol=hex updatePrev() end)
   colBtns[i]=cb
  end
  updatePrev()
  local function finishModal()
   closeClanModal()
   pl.CameraMode=Enum.CameraMode.LockFirstPerson
   input.MouseBehavior=Enum.MouseBehavior.LockCenter
   input.MouseIconEnabled=false
   prompts.Enabled=true
  end
  local createBtn=Instance.new("TextButton",card)
  createBtn.Position=UDim2.fromOffset(22,284) createBtn.Size=UDim2.fromOffset(262,50)
  createBtn.BackgroundColor3=C("1a2d24") createBtn.BorderSizePixel=0 createBtn.Font=Enum.Font.GothamBold
  createBtn.TextSize=14 createBtn.TextColor3=C("66e896") createBtn.Text="FOUND CLAN ("..clanCost.." SC)"
  Instance.new("UICorner",createBtn).CornerRadius=UDim.new(0,4)
  Instance.new("UIStroke",createBtn).Color=C("66e896")
  createBtn.Activated:Connect(function()
   local reg=game.ReplicatedStorage:FindFirstChild("RegisterCitizen")
   if reg then reg:FireServer("CreateClan",nameBox.Text,tagBox.Text,pickedCol) end
   finishModal()
  end)
  local cancelBtn=Instance.new("TextButton",card)
  cancelBtn.Position=UDim2.fromOffset(296,284) cancelBtn.Size=UDim2.fromOffset(122,50)
  cancelBtn.BackgroundColor3=C("1a1418") cancelBtn.BorderSizePixel=0 cancelBtn.Font=Enum.Font.GothamBold
  cancelBtn.TextSize=14 cancelBtn.TextColor3=C(white) cancelBtn.Text="CANCEL"
  Instance.new("UICorner",cancelBtn).CornerRadius=UDim.new(0,4)
  Instance.new("UIStroke",cancelBtn).Color=C(mint)
  cancelBtn.Activated:Connect(finishModal)
  backdrop.Activated:Connect(finishModal)
 end
 label(1,1,918,518,"",10,white,"060d14",nil,mint,.28,nil,4)
 bar(2,1,916,2,mint,.22)
 bar(1,2,2,516,mint,.32)
 label(24,18,220,49,"ASTER / WRIST",20,mint,nil,nil,nil,nil,Enum.Font.GothamMedium)
 local statusTabBtn,clanTabBtn
 local refresh
 statusTabBtn=label(250,18,126,49,"STATUS",18,mint,"0b1822",function() activeTab="STATUS" refresh() end,mint,.22,Enum.Font.GothamBold,2)
 clanTabBtn=label(384,18,126,49,"CLANS",18,white,"0b1822",function() activeTab="CLANS" refresh() end,gold,.42,Enum.Font.GothamBold,2)
 local wallet=label(518,18,218,49,"",22,gold,nil,nil,nil,nil,Enum.Font.GothamBold)
 label(746,18,151,49,"K   CLOSE",19,white,"0b1822",W.close,mint,.34,Enum.Font.GothamBold,2)
 bar(24,74,872,1,mint,.70)
 local statusGroup=Instance.new("Frame",g)
 statusGroup.Size=UDim2.fromOffset(920,440) statusGroup.Position=UDim2.fromOffset(0,78) statusGroup.BackgroundTransparency=1
 local clanGroup=Instance.new("Frame",g)
 clanGroup.Size=UDim2.fromOffset(920,440) clanGroup.Position=UDim2.fromOffset(0,78) clanGroup.BackgroundTransparency=1 clanGroup.Visible=false
 local function sLabel(x,y,w,h,txt,size,color,bg,fn,stroke,alpha,font,radius)
  local o=label(x,y,w,h,txt,size,color,bg,fn,stroke,alpha,font,radius)
  o.Parent=statusGroup return o
 end
 local title=sLabel(30,12,860,68,"",40,white,nil,nil,nil,nil,Enum.Font.GothamBold)
 local details=sLabel(40,81,840,58,"",23,mint,nil,nil,nil,nil,Enum.Font.GothamMedium)
 local houses=origMod.houses
 local place=sLabel(28,154,861,77,"",32,white,"0a1620",nil,mint,.34,Enum.Font.GothamBold,2)
 bar(0,2,2,73,mint,.16,place)
 local sub=sLabel(28,235,861,56,"",21,mint,"08121b",nil,mint,.42,Enum.Font.GothamMedium,2)
 local stock,headers={},{}
 title.TextScaled=true
 Instance.new("UITextSizeConstraint",title).MaxTextSize=40
 for i,name in {"HULL","PILOT","ENGINE","GYRO","RETRO","O2","FUEL","CARGO"} do
  local x=28+108*(i-1)
  headers[i]=sLabel(x,157,103,50,name,15,gold,"09141e",nil,gold,.38,Enum.Font.GothamMedium,2)
  bar(2,0,99,2,gold,.28,headers[i])
  stock[i]=sLabel(x,212,103,76,"",40,mint,"0a1620",nil,mint,.32,Enum.Font.GothamBold,2)
  bar(2,0,99,2,mint,.30,stock[i])
 end
 local shortcuts=sLabel(28,296,861,36,"",17,mint,nil,nil,nil,nil,Enum.Font.GothamMedium)
 shortcuts.TextTransparency=.16
 local travel=sLabel(28,341,372,75,"HANGARS  (BAY REGISTRY)  >",21,gold,"0c1720",function()
  if not session then return end
  W.close() signal:FireServer("RegistryTP")
 end,gold,.30,Enum.Font.GothamBold,2)
 bar(0,2,2,71,gold,.08,travel)
 local lobbyBtn=sLabel(412,341,232,75,"HOTEL LOBBY  >",21,mint,"0c1720",function()
  if not session then return end
  local char=pl.Character
  local root=char and char.PrimaryPart
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  W.close()
  if root and hum and not hum.Sit and not root.Anchored and not char:GetAttribute("TransitOffset") and not char:GetAttribute("Flying") then
   root.AssemblyLinearVelocity=Vector3.new(0,0,0)
   char:PivotTo(CFrame.new(0,1616,30))
  end
 end,mint,.30,Enum.Font.GothamBold,2)
 bar(0,2,2,71,mint,.12,lobbyBtn)
 local ctrlBtn=sLabel(656,341,233,75,"CONTROLS  [F1]",21,white,"0c1720",function()
  if not session then return end
  W.close()
  pl:SetAttribute("_ToggleControls",(pl:GetAttribute("_ToggleControls") or 0)+1)
 end,mint,.30,Enum.Font.GothamBold,2)
 bar(0,2,2,71,white,.22,ctrlBtn)
 local function buildClanPanel()
  for _,ch in clanGroup:GetChildren() do ch:Destroy() end
  local reg=game.ReplicatedStorage:FindFirstChild("RegisterCitizen")
  local myClanId=pl:GetAttribute("ClanId")
  local myRole=pl:GetAttribute("ClanRole") or "Member"
  local inv=pl:GetAttribute("ClanInvite")
  local y=12
  if type(inv)=="string" and inv~="" then
   local _,itag,iname,icol,ifrom=string.match(inv,"^([^|]+)|([^|]+)|([^|]+)|([^|]+)|(.*)$")
   if itag then
    local banner=label(28,y,864,74,"",14,white,"1a1426",nil,icol or gold,.22,Enum.Font.GothamBold,4)
    banner.Parent=clanGroup
    local itxt=label(42,y+10,560,54,"INVITE: ["..itag.."] "..(iname or "").."  (from "..(ifrom or "?")..")",20,icol or gold,nil,nil,nil,nil,Enum.Font.GothamBold)
    itxt.Parent=clanGroup itxt.TextXAlignment=Enum.TextXAlignment.Left
    local accBtn=label(614,y+13,130,48,"ACCEPT",18,"66e896","0d261c",function() if reg then reg:FireServer("AcceptClanInvite") end end,"66e896",.22,Enum.Font.GothamBold,4)
    accBtn.Parent=clanGroup
    local decBtn=label(752,y+13,130,48,"DECLINE",18,"ff6758","260e12",function() if reg then reg:FireServer("DeclineClanInvite") end end,"ff6758",.22,Enum.Font.GothamBold,4)
    decBtn.Parent=clanGroup
    y+=84
   end
  end
  if not myClanId then
   local cHdr=label(28,y,864,46,"NO CLAN YET — TEAM UP WITH FRIENDS!",24,white,nil,nil,nil,nil,Enum.Font.GothamBold)
   cHdr.Parent=clanGroup cHdr.TextXAlignment=Enum.TextXAlignment.Left
   local cBtn=label(28,y+56,864,78,"CREATE CLAN   •   "..clanCost.." SPACE CREDITS",26,gold,"261d0a",openClanModal,gold,.18,Enum.Font.GothamBold,4)
   cBtn.Parent=clanGroup
   local lHdr=label(28,y+152,864,30,"ACTIVE CLANS IN SERVER",17,mint,nil,nil,nil,nil,Enum.Font.GothamBold)
   lHdr.Parent=clanGroup lHdr.TextXAlignment=Enum.TextXAlignment.Left
   local seen,cy={},y+186
   for _,op in game.Players:GetPlayers() do
    local cid=op:GetAttribute("ClanId")
    if cid and not seen[cid] and cy<400 then
     seen[cid]=true
     local row=label(40,cy,840,36,"["..tostring(op:GetAttribute("ClanTag")).."] "..tostring(op:GetAttribute("ClanName")),19,tostring(op:GetAttribute("ClanColor") or mint),"0a1620",nil,mint,.42,Enum.Font.GothamBold,3)
     row.Parent=clanGroup row.TextXAlignment=Enum.TextXAlignment.Left
     cy+=42
    end
   end
   if not next(seen) then
    local none=label(40,cy,840,40,"Be the first to found a clan in this server!",19,"8fa8b8",nil,nil,nil,nil,Enum.Font.GothamMedium)
    none.Parent=clanGroup none.TextXAlignment=Enum.TextXAlignment.Left
   end
  else
   local cCol=tostring(pl:GetAttribute("ClanColor") or mint)
   local cTag=tostring(pl:GetAttribute("ClanTag") or "")
   local cName=tostring(pl:GetAttribute("ClanName") or "")
   local hdr=label(28,y,610,58,"["..cTag.."]  "..cName.."   •   "..string.upper(myRole),26,cCol,"0a1620",nil,cCol,.25,Enum.Font.GothamBold,4)
   hdr.Parent=clanGroup
   local lvBtn=label(650,y,242,58,myRole=="Leader" and "LEAVE / PASS" or "LEAVE CLAN",19,"ff6758","260e12",function() if reg then reg:FireServer("LeaveClan") end end,"ff6758",.22,Enum.Font.GothamBold,4)
   lvBtn.Parent=clanGroup
   y+=72
   local mHdr=label(28,y,420,28,"MEMBERS ONLINE",16,mint,nil,nil,nil,nil,Enum.Font.GothamBold)
   mHdr.Parent=clanGroup mHdr.TextXAlignment=Enum.TextXAlignment.Left
   local iHdr=label(466,y,426,28,"INVITE PLAYERS",16,gold,nil,nil,nil,nil,Enum.Font.GothamBold)
   iHdr.Parent=clanGroup iHdr.TextXAlignment=Enum.TextXAlignment.Left
   local myY,iy=y+34,y+34
   for _,op in game.Players:GetPlayers() do
    local ocid=op:GetAttribute("ClanId")
    if ocid==myClanId and myY<396 then
     local mRow=label(28,myY,myRole=="Leader" and op~=pl and 322 or 420,42,(op.DisplayName or op.Name).." ("..tostring(op:GetAttribute("ClanRole") or "Member")..")",17,white,"0a1620",nil,cCol,.4,Enum.Font.GothamMedium,3)
     mRow.Parent=clanGroup mRow.TextXAlignment=Enum.TextXAlignment.Left
     if myRole=="Leader" and op~=pl then
      local kb=label(358,myY,90,42,"KICK",16,"ff6758","260e12",function() if reg then reg:FireServer("KickClan",op.UserId) end end,"ff6758",.25,Enum.Font.GothamBold,3)
      kb.Parent=clanGroup
     end
     myY+=48
    elseif not ocid and op~=pl and iy<396 then
     local pRow=label(466,iy,314,42,op.DisplayName or op.Name,17,white,"0a1620",nil,gold,.45,Enum.Font.GothamMedium,3)
     pRow.Parent=clanGroup pRow.TextXAlignment=Enum.TextXAlignment.Left
     if myRole=="Leader" then
      local ib=label(788,iy,104,42,"INVITE",16,gold,"261d0a",function() if reg then reg:FireServer("InviteClan",op.UserId) end end,gold,.22,Enum.Font.GothamBold,3)
      ib.Parent=clanGroup
     end
     iy+=48
    end
   end
  end
 end
 refresh=function()
  if not g.Enabled then return end
  local isStatus=(activeTab=="STATUS")
  statusGroup.Visible=isStatus
  clanGroup.Visible=not isStatus
  statusTabBtn.TextColor3=C(isStatus and mint or white)
  clanTabBtn.TextColor3=C(not isStatus and gold or white)
  local char=pl.Character
  local rawO2=char and char:GetAttribute("SuitO2")
  local rawMaxO2=char and char:GetAttribute("SuitMaxO2")
  local maxO2=(type(rawMaxO2)=="number" and rawMaxO2>0) and math.floor(rawMaxO2+.5) or 100
  local o2Num=type(rawO2)=="number" and math.clamp(math.floor(rawO2+.5),0,maxO2) or maxO2
  local o2Str=maxO2>100 and (o2Num.."/"..maxO2) or (o2Num.."%")
  shortcuts.Text=string.format("BANK  %d SC   •   O2  %s   •   BOTS  %d/3   •   [J] SUIT%s",read("Bank",0),o2Str,read("CompanionBots",0),read("Developer",false) and "   •   [P] DEV" or "")
  wallet.Text=string.format("%d  SC",read("Credits",0))
  if not isStatus then buildClanPanel() return end
  local root=char and char.PrimaryPart
  if not root then return end
  local where,extra,bay=location(root.Position)
  local team=houses[read("Faction",1)] or houses[1]
  local cTag=pl:GetAttribute("ClanTag")
  title.Text=(cTag and cTag~="" and ("["..cTag.."] ") or "")..pl.DisplayName.."   /   @"..pl.Name
  details.Text=team[1]..(bay and "    +    "..where or "")
  details.TextColor3=C(team[3])
  place.Visible=not bay sub.Visible=not bay
  place.Text=where sub.Text=extra
  for i,t in stock do
   t.Visible=bay==true headers[i].Visible=t.Visible
   if bay then t.Text=tostring(read("Stock"..i,0)) end
  end
 end
 local o2Conn,maxO2Conn
 local function bindCharO2(ch)
  if o2Conn then o2Conn:Disconnect() o2Conn=nil end
  if maxO2Conn then maxO2Conn:Disconnect() maxO2Conn=nil end
  if ch then
   o2Conn=ch:GetAttributeChangedSignal("SuitO2"):Connect(refresh)
   maxO2Conn=ch:GetAttributeChangedSignal("SuitMaxO2"):Connect(refresh)
  end
 end
 if pl.Character then bindCharO2(pl.Character) end
 pl.CharacterAdded:Connect(bindCharO2)
 for _,attr in {"Bay","Credits","CompanionBots","Stock1","Stock2","Stock3","Stock4","Stock5","Stock6","Stock7","Stock8","Bank","Developer","Suite","Faction","SuitTier","ClanId","ClanTag","ClanName","ClanColor","ClanRole","ClanInvite"} do
  pl:GetAttributeChangedSignal(attr):Connect(refresh)
 end
 g:GetPropertyChangedSignal("Enabled"):Connect(refresh)
 return g
end
return W
