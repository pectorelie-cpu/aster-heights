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
 signal:FireServer("Cuff",false)
 run:UnbindFromRenderStep("AsterCuff")
 game:GetService("ContextActionService"):UnbindAction("CuffControls")
 local cam=workspace.CurrentCamera
 cam.CameraType=s.kind cam.FieldOfView=s.fov cam.CFrame=s.start
 pl.CameraMode=s.mode
 input.MouseBehavior=s.behavior input.MouseIconEnabled=s.icon
 prompts.Enabled=s.enabled
end
function W.toggle(remote,freeze)
 if session then W.close() return end
 local cam=workspace.CurrentCamera
 local root=pl.Character and pl.Character.PrimaryPart
 if not root or root.Anchored or not prompts.Enabled or cam.CameraType==Enum.CameraType.Scriptable then return end
 signal=remote
 local s={start=cam.CFrame,kind=cam.CameraType,fov=cam.FieldOfView,mode=pl.CameraMode,enabled=prompts.Enabled,
  icon=input.MouseIconEnabled,behavior=input.MouseBehavior,root=root.Position,t=0}
 session=s
 signal:FireServer("Cuff",true)
 freeze("CuffControls")
 prompts.Enabled=false cam.CameraType=Enum.CameraType.Scriptable pl.CameraMode=Enum.CameraMode.Classic
 local heading=cam.CFrame.LookVector*Vector3.new(1,0,1)
 if heading.Magnitude<.001 then heading=root.CFrame.LookVector end
 local target=F(s.start.Position,s.start.Position+heading.Unit+Vector3.new(0,-.18,0))
 input.MouseIconEnabled=true
 run:BindToRenderStep("AsterCuff",Enum.RenderPriority.Camera.Value+3,function(dt)
  if not root.Parent or root.Anchored or (root.Position-s.root).Magnitude>1.5 then W.close() return end
  s.t=math.min(1,s.t+dt*3.2)
  local t=s.t*s.t*(3-2*s.t)
  cam.CFrame=s.start:Lerp(target,t) cam.FieldOfView=s.fov+(47-s.fov)*t
  input.MouseBehavior=Enum.MouseBehavior.Default input.MouseIconEnabled=true
 end)
end
local function location(pos)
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
  return "ASTER HOTEL    /    "..area,"YOUR SUITE    "..read("Suite","--")
 end
 if x*x+z*z<540^2 and y>=-12 and y<367 then return "ASTER HEIGHTS","OXYGEN DOME    /    "..(z< -25 and "PROMENADE" or "HOTEL PLAZA") end
 return "ASTER ORBIT","NEAR ASTER HEIGHTS"
end
W.location=location
function W.mount(watch)
 local g=Instance.new("SurfaceGui") g.ResetOnSpawn=false
 g.Name="Suit OS" g.Adornee=watch g.Face=Enum.NormalId.Back g.LightInfluence=0
 g.AlwaysOnTop=true g.Active=true g.CanvasSize=Vector2.new(920,520) g.Enabled=false
 g.Parent=pl:WaitForChild("PlayerGui")
 local function label(x,y,w,h,txt,size,color,bg,fn,stroke)
  local p=Instance.new(fn and "TextButton" or "TextLabel")
  p.Size=UDim2.fromOffset(w,h) p.Position=UDim2.fromOffset(x,y)
  p.BorderSizePixel=0 p.BackgroundTransparency=bg and 0 or 1
  if bg then
   p.BackgroundColor3=C(bg)
   if w<900 then Instance.new("UICorner",p).CornerRadius=UDim.new(0,10) end
  end
  if stroke then
   local st=Instance.new("UIStroke",p) st.Color=C(stroke) st.Thickness=2 st.Transparency=.35
  end
  p.Font=Enum.Font.GothamBold p.Text=txt p.TextSize=size p.TextColor3=C(color)
  if fn then p.Modal=true p.Activated:Connect(fn) end
  p.Parent=g return p
 end
 local white,mint,gold="f3f0e6","84f5ed","ffb971"
 label(0,0,920,520,"",10,white,"0b151f")
 label(24,18,310,49,"ASTER   /   WRIST OS",24,mint)
 local wallet=label(400,18,315,49,"",27,gold)
 label(746,18,151,49,"K   CLOSE",21,white,"1d3240",W.close,mint)
 local title=label(30,90,860,68,"",40,white)
 local details=label(40,159,840,58,"",26,mint)
 local houses=require(game.ReplicatedStorage:WaitForChild("Origins")).houses
 local place=label(28,232,861,77,"",34,white,"132634",nil,mint)
 local sub=label(28,313,861,56,"",23,mint,"132634")
 local stock,headers={},{}
 title.TextScaled=true
 Instance.new("UITextSizeConstraint",title).MaxTextSize=40
 for i,name in {"HULL","PILOT","ENGINE","GYRO","RETRO","O2","FUEL","CARGO"} do
  local x=28+108*(i-1)
  headers[i]=label(x,235,103,50,name,17,gold,"132634")
  stock[i]=label(x,290,103,76,"",42,mint,"132634",nil,mint)
 end
 local shortcuts=label(28,374,861,36,"",18,mint)
 label(28,419,861,75,"FAST TRAVEL      /      BAY REGISTRY     >",29,"0b151f",gold,function()
  if not session then return end
  W.close() signal:FireServer("RegistryTP")
 end,white)
 local function refresh()
  if not g.Enabled then return end
  shortcuts.Text=string.format("BANK  %d SC   •   BOTS  %d/3   •   J SUIT%s",read("Bank",0),read("CompanionBots",0),read("Developer",false) and "   •   P DEV" or "")
  wallet.Text=string.format("%d   SC",read("Credits",0))
  local root=pl.Character and pl.Character.PrimaryPart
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
 for _,attr in {"Bay","Credits","CompanionBots","Stock1","Stock2","Stock3","Stock4","Stock5","Stock6","Stock7","Stock8","Bank","Developer","Suite","Faction"} do
  pl:GetAttributeChangedSignal(attr):Connect(refresh)
 end
 g:GetPropertyChangedSignal("Enabled"):Connect(refresh)
 return g
end
return W
