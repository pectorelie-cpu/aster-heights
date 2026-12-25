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
 if (pos-Vector3.new(0,6200,-112000)).Magnitude<=420 then
  return "OBSIDIAN RIFT","BLACK MARKET  •  +65% BONUS COINS"
 end
 if (pos-Vector3.new(0,2200,-10000)).Magnitude<=1500 then
  return "NOVA-9 PLANET","NO AIR  •  USE SUIT O2"
 end
 if (pos-Vector3.new(-6500,2400,-6800)).Magnitude<=1400 then
  return "JAVA-7 PLANET","FRESH AIR  •  SAFE TO BREATHE"
 end
 if (pos-Vector3.new(19500,3400,-19500)).Magnitude<=2600 then
  return "CRYO-4 GIANT","SUB-ZERO  •  NO O2"
 end
 if (pos-Vector3.new(-25500,4200,-24500)).Magnitude<=3100 then
  return "PYRO-X GIANT","SCORCHING ASH  •  NO O2"
 end
 if (pos-Vector3.new(26500,5200,26500)).Magnitude<=3500 then
  return "AETHER-9 GIANT","FRESH AIR  •  HYPER-O2"
 end
 if (pos-Vector3.new(2460,2655,-3325)).Magnitude<=180 then
  return "TITAN BAY 17","MEGA-YARD  •  +25% MARKET BONUS"
 end
 if (pos-Vector3.new(2200,2650,-3200)).Magnitude<=620 then
  return "AETHERIA STATION","ORBITAL SHIPYARD & FOUNDRY"
 end
 if (pos-Vector3.new(400,1700,-60)).Magnitude<=110 then
  return "COFFEE EXCHANGE","+25% BONUS COINS FOR BEANS"
 end
 if (pos-Vector3.new(-384,1700,-48)).Magnitude<=28 or (pos-Vector3.new(60,1600,-396)).Magnitude<=28 then
  return "MINING SHOP","TOOLS  •  SELL ORE & COFFEE"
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
 label(1,1,918,518,"",10,white,"060d14",nil,mint,.28,nil,4)
 bar(2,1,916,2,mint,.22)
 bar(1,2,2,516,mint,.32)
 label(24,18,310,49,"ASTER   /   WRIST OS",21,mint,nil,nil,nil,nil,Enum.Font.GothamMedium)
 local wallet=label(400,18,315,49,"",27,gold,nil,nil,nil,nil,Enum.Font.GothamBold)
 label(746,18,151,49,"K   CLOSE",19,white,"0b1822",W.close,mint,.34,Enum.Font.GothamBold,2)
 bar(24,74,872,1,mint,.70)
 local title=label(30,90,860,68,"",40,white,nil,nil,nil,nil,Enum.Font.GothamBold)
 local details=label(40,159,840,58,"",23,mint,nil,nil,nil,nil,Enum.Font.GothamMedium)
 local houses=require(game.ReplicatedStorage:WaitForChild("Origins")).houses
 local place=label(28,232,861,77,"",32,white,"0a1620",nil,mint,.34,Enum.Font.GothamBold,2)
 bar(0,2,2,73,mint,.16,place)
 local sub=label(28,313,861,56,"",21,mint,"08121b",nil,mint,.42,Enum.Font.GothamMedium,2)
 local stock,headers={},{}
 title.TextScaled=true
 Instance.new("UITextSizeConstraint",title).MaxTextSize=40
 for i,name in {"HULL","PILOT","ENGINE","GYRO","RETRO","O2","FUEL","CARGO"} do
  local x=28+108*(i-1)
  headers[i]=label(x,235,103,50,name,15,gold,"09141e",nil,gold,.38,Enum.Font.GothamMedium,2)
  bar(2,0,99,2,gold,.28,headers[i])
  stock[i]=label(x,290,103,76,"",40,mint,"0a1620",nil,mint,.32,Enum.Font.GothamBold,2)
  bar(2,0,99,2,mint,.30,stock[i])
 end
 local shortcuts=label(28,374,861,36,"",17,mint,nil,nil,nil,nil,Enum.Font.GothamMedium)
 shortcuts.TextTransparency=.16
 local travel=label(28,419,372,75,"HANGARS  (BAY REGISTRY)  >",21,gold,"0c1720",function()
  if not session then return end
  W.close() signal:FireServer("RegistryTP")
 end,gold,.30,Enum.Font.GothamBold,2)
 bar(0,2,2,71,gold,.08,travel)
 local lobbyBtn=label(412,419,232,75,"HOTEL LOBBY  >",21,mint,"0c1720",function()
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
 local ctrlBtn=label(656,419,233,75,"CONTROLS  [F1]",21,white,"0c1720",function()
  if not session then return end
  W.close()
  pl:SetAttribute("_ToggleControls",(pl:GetAttribute("_ToggleControls") or 0)+1)
 end,mint,.30,Enum.Font.GothamBold,2)
 bar(0,2,2,71,white,.22,ctrlBtn)
 local function refresh()
  if not g.Enabled then return end
  local char=pl.Character
  local rawO2=char and char:GetAttribute("SuitO2")
  local o2Num=type(rawO2)=="number" and math.clamp(math.floor(rawO2+.5),0,100) or 100
  shortcuts.Text=string.format("BANK  %d Coins   •   SUIT O2  %d%%   •   BOTS  %d/3   •   [J] SUIT%s",read("Bank",0),o2Num,read("CompanionBots",0),read("Developer",false) and "   •   [P] DEV" or "")
  wallet.Text=string.format("%d  Coins",read("Credits",0))
  local root=char and char.PrimaryPart
  if not root then return end
  local where,extra,bay=location(root.Position)
  local team=houses[read("Faction",1)] or houses[1]
  title.Text=pl.DisplayName.."   /   @"..pl.Name
  details.Text=team[1]..(bay and "    +    "..where or "")
  details.TextColor3=C(team[3])
  place.Visible=not bay sub.Visible=not bay
  place.Text=where sub.Text=extra
  for i,t in stock do
   t.Visible=bay==true headers[i].Visible=t.Visible
   if bay then t.Text=tostring(read("Stock"..i,0)) end
  end
 end
 local o2Conn
 local function bindCharO2(ch)
  if o2Conn then o2Conn:Disconnect() o2Conn=nil end
  if ch then o2Conn=ch:GetAttributeChangedSignal("SuitO2"):Connect(refresh) end
 end
 if pl.Character then bindCharO2(pl.Character) end
 pl.CharacterAdded:Connect(bindCharO2)
 for _,attr in {"Bay","Credits","CompanionBots","Stock1","Stock2","Stock3","Stock4","Stock5","Stock6","Stock7","Stock8","Bank","Developer","Suite","Faction"} do
  pl:GetAttributeChangedSignal(attr):Connect(refresh)
 end
 g:GetPropertyChangedSignal("Enabled"):Connect(refresh)
 return g
end
return W
