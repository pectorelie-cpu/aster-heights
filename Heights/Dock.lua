local D={}
local pl=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local prompts=game:GetService("ProximityPromptService")
local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local ice,white,gold="84f5ed","eef1e8","ffb967"
local edit,travel=false,false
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
 else
  if index~=pl:GetAttribute("Bay") then
   tile(s,16,110,568,66,"VISITOR   /   READ ONLY",26,ice)
   btn(310,"T2    /    Return to registry",function()depart("Return")end)
   return
  end
  local status=tile(s,16,102,568,56,"",26,ice)
  local armed
  local assemble
  local function refreshLock()
   local locked=pl:GetAttribute("Assembled")
   status.Text=locked and "LOCKED    /    F  BOARD    +    O  LAUNCH" or "DRAFT    /    B  BUILD"
   assemble.Text=locked and "Assembled    /    Close to board" or "Assemble"
   assemble.TextColor3=C(locked and ice or gold)
  end
  assemble=btn(162,"Assemble",function()
   if pl:GetAttribute("Assembled") then tablet.close(false) else send("Assemble") end
  end)
  refreshLock()
  local link=pl:GetAttributeChangedSignal("Assembled"):Connect(refreshLock)
  s.Destroying:Connect(function()link:Disconnect()end)
  for i,row in {{"Save","Save blueprint"},{"Load","Load blueprint"},{"Example","Install sample skiff"},{"Clear","Clear deck + recover all"},{"Purchase","Find parts   /   T1 Exchange"},{"Return","T2    /    Return to registry"}} do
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
 local gui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
 gui.ResetOnSpawn=false gui.IgnoreGuiInset=true gui.DisplayOrder=14
 local function styleGlass(a,strokeColor,alpha)
  a.BackgroundColor3=C("060d14") a.BackgroundTransparency=alpha or .18 a.BorderSizePixel=0
  local corner=Instance.new("UICorner",a) corner.CornerRadius=UDim.new(0,2)
  local stroke=Instance.new("UIStroke",a) stroke.Thickness=1 stroke.Color=C(strokeColor or ice) stroke.Transparency=.72
  return stroke
 end
 local function label(y,w,h,plain)
  local a=Instance.new("TextLabel",gui)
  a.AnchorPoint=Vector2.new(.5,.5) a.Position=UDim2.fromScale(.5,y)
  a.Size=UDim2.fromScale(w,h) a.TextColor3=C(ice) a.BackgroundColor3=C("060d14")
  a.Font=Enum.Font.GothamMedium a.TextScaled=true a.BorderSizePixel=0 a.Visible=false
  if not plain then styleGlass(a,ice,.2) end
  local limit=Instance.new("UITextSizeConstraint",a) limit.MaxTextSize=18
  return a
 end
 local hud=label(.09,.78,.055)
 local hint=label(.92,.86,.055)
 local fade=label(.5,1,1,true) fade.Text="" fade.ZIndex=4
 local ghost=Instance.new("Part")
 ghost.Anchored=true ghost.CanCollide=false ghost.CanTouch=false ghost.CanQuery=false
 ghost.Size=V(2.94,2.94,2.94) ghost.Transparency=.52 ghost.Material=Enum.Material.ForceField
 local srcGhost=Instance.new("Part")
 srcGhost.Anchored=true srcGhost.CanCollide=false srcGhost.CanTouch=false srcGhost.CanQuery=false
 srcGhost.Size=V(3.16,3.16,3.16) srcGhost.Transparency=.45 srcGhost.Material=Enum.Material.ForceField srcGhost.Color=C(gold)
 local kind,cell,angle,camHeight,camDist=2,nil,0,16,20
 local moveUp,moveDown=false,false
 local wireMode,wireChannel,wireSrc=false,1,nil
 local wireFolder=nil
 local wireSig=""
 local wireHit=nil
 local chInfo={
  {label="CH 1",name="MINING",color="68ede7"},
  {label="CH 2",name="COFFEE LAB",color="ffb971"},
  {label="CH 3",name="LIGHTS / AUX",color="66e896"},
  {label="CH 4",name="SHIELD / BOOST",color="c6a4ff"},
 }
 local entries={
  {1,"Hull plate","1","a8d5e5"},
  {2,"Cockpit","2","84f5ed"},
  {3,"Reactor","3","84f5ed"},
  {4,"Gyroscope","4","84f5ed"},
  {0,"Remove","5","ff6758"},
  {5,"Retro thruster","6","ffb967"},
  {6,"O2 tank","7","7ec8e3"},
  {7,"Fuel tank","8","ffb967"},
  {8,"Cargo pod","9","c0743f"},
  {9,"Mining drill","0","68ede7"},
  {10,"Battery pack","","66e896"},
  {11,"Solar generator","","66e896"},
  {12,"Crew seat","","84f5ed"},
  {13,"Coffee roaster","","ffb971"},
  {14,"Grinder & infuser","","ffb971"},
  {15,"Spotlight array","","66e896"},
  {16,"Armor wing","","a8d5e5"},
  {17,"Shield capacitor","","c6a4ff"},
 }
 local keys={"One","Two","Three","Four","Five","Six","Seven","Eight","Nine","Zero"}
 local function isController(mKind)return mKind==2 or mKind==12 end
 local function isControllable(mKind)
  return mKind==3 or mKind==5 or mKind==9 or mKind==13 or mKind==14 or mKind==15 or mKind==17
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
  if wireMode then
   local info=chInfo[wireChannel]
   local srcText=wireSrc and ("Source #"..wireSrc) or "Source: None (click Cockpit/Crew seat)"
   hud.Text="WIRE MODE  •  "..info.label.." "..info.name.."  •  "..srcText
   hud.TextColor3=C(info.color)
   hint.Text="Click Controller → Target to wire/toggle  •  1-4 Channel  •  RMB Clear  •  C Build Mode  •  B Exit"
  else
   hud.Text="Cockpit + gyro + reactor  •  6 Retro ahead (-Z)  •  0 Mining drill (T4)  •  C Wire channels  •  Assemble at terminal"
   hud.TextColor3=C(ice)
   hint.Text="Click deck/face  •  A/D Orbit  •  W/S or Space/Ctrl Up/Down  •  Scroll Zoom  •  1-9,0 Quick  •  C Wire  •  B Exit"
  end
 end
 local oldFov,oldIcon
 -- Wire Mode toggle + 4 channel pills above the palette
 local wireBar=Instance.new("Frame",gui)
 wireBar.BackgroundTransparency=1 wireBar.Size=UDim2.fromScale(.195,.092) wireBar.Position=UDim2.fromScale(.02,.115) wireBar.Visible=false
 local wireToggle=Instance.new("TextButton",wireBar)
 wireToggle.Text="WIRE  [C]" wireToggle.TextScaled=true wireToggle.Font=Enum.Font.GothamBold wireToggle.Modal=true wireToggle.AutoButtonColor=false
 wireToggle.Size=UDim2.fromScale(1,.46) wireToggle.Position=UDim2.fromScale(0,0)
 local wireToggleStroke=styleGlass(wireToggle,ice,.2)
 Instance.new("UITextSizeConstraint",wireToggle).MaxTextSize=16
 local chButtons,chStrokes={},{}
 local function refreshWireBar()
  wireToggle.Text=wireMode and "WIRE  [C]  •  ON" or "WIRE  [C]"
  wireToggle.BackgroundColor3=C(wireMode and "173642" or "060d14")
  wireToggle.BackgroundTransparency=wireMode and .08 or .2
  wireToggle.TextColor3=C(wireMode and chInfo[wireChannel].color or ice)
  wireToggleStroke.Color=C(wireMode and chInfo[wireChannel].color or ice)
  wireToggleStroke.Transparency=wireMode and .1 or .72
  for ch,b in chButtons do
   local active=wireChannel==ch
   local col=chInfo[ch].color
   b.BackgroundColor3=C(active and col or "060d14")
   b.BackgroundTransparency=active and .12 or .22
   b.TextColor3=C(active and "08131a" or col)
   chStrokes[ch].Color=C(col)
   chStrokes[ch].Transparency=active and .1 or .62
  end
 end
 for ch=1,4 do
  local b=Instance.new("TextButton",wireBar)
  b.Text=chInfo[ch].label b.TextScaled=true b.Font=Enum.Font.GothamBold b.Modal=true b.AutoButtonColor=false
  b.Size=UDim2.fromScale(.238,.44) b.Position=UDim2.fromScale((ch-1)*.254,.54)
  chStrokes[ch]=styleGlass(b,chInfo[ch].color,.22)
  Instance.new("UITextSizeConstraint",b).MaxTextSize=13
  b.Activated:Connect(function()
   wireChannel=ch refreshWireBar() updateBanners()
  end)
  chButtons[ch]=b
 end
 -- Scrollable dark-glass module palette
 local tools=Instance.new("ScrollingFrame",gui)
 tools.Size=UDim2.fromScale(.195,.65) tools.Position=UDim2.fromScale(.02,.218) tools.Visible=false
 tools.ScrollBarThickness=4 tools.ScrollBarImageColor3=C(ice) tools.ScrollBarImageTransparency=.45
 tools.BorderSizePixel=0 tools.CanvasSize=UDim2.fromOffset(0,#entries*38+8)
 tools.ScrollingDirection=Enum.ScrollingDirection.Y
 styleGlass(tools,"b8d8e6",.26)
 local choices,strokes,bars,badges={},{},{},{}
 local function isDrillLocked(mKind)
  return mKind==9 and (pl:GetAttribute("ToolTier") or 1)<4 and (pl:GetAttribute("Stock9") or 0)==0
 end
 local function refresh()
  for i,entry in entries do
   local mKind,name,tag,accent=entry[1],entry[2],entry[3],entry[4]
   local count=mKind>0 and (pl:GetAttribute("Stock"..mKind) or 0) or 0
   local locked=isDrillLocked(mKind)
   local active=(not wireMode) and kind==i
   local b=choices[i]
   local prefix=tag~="" and (tag.."  ") or "    "
   b.Text=prefix..name
   b.BackgroundColor3=C(active and "7ee5d5" or "0a1520")
   b.BackgroundTransparency=active and .08 or .32
   b.TextColor3=C(active and "08131a" or locked and "ff8a6b" or (count==0 and mKind>0) and "6f828e" or white)
   strokes[i].Color=C(active and ice or locked and "ff6758" or accent)
   strokes[i].Transparency=active and .12 or (locked and .35 or .78)
   bars[i].BackgroundColor3=C(locked and "ff6758" or accent)
   local badge=badges[i]
   if mKind==0 then
    badge.Text="DEL" badge.TextColor3=C(active and "08131a" or "ff8a7e")
   elseif locked then
    badge.Text="LOCKED (T4)" badge.TextColor3=C(active and "08131a" or "ff925c")
   else
    badge.Text="x"..count badge.TextColor3=C(active and "08131a" or count==0 and "6f828e" or ice)
   end
  end
  refreshWireBar()
 end
 local function setWireMode(on)
  if wireMode==on then return end
  wireMode=on
  wireSrc=nil
  wireHit=nil
  if not on then clearWireVisuals() end
  refresh()
  updateBanners()
 end
 wireToggle.Activated:Connect(function()
  if edit then setWireMode(not wireMode) end
 end)
 for i,entry in entries do
  local mKind,accent=entry[1],entry[4]
  local row=Instance.new("TextButton",tools)
  row.Text="" row.Font=Enum.Font.GothamMedium row.Modal=true row.AutoButtonColor=false
  row.TextXAlignment=Enum.TextXAlignment.Left row.TextScaled=false row.TextSize=14
  row.TextTruncate=Enum.TextTruncate.AtEnd
  row.Size=UDim2.new(1,-10,0,34) row.Position=UDim2.fromOffset(4,(i-1)*38+4)
  strokes[i]=styleGlass(row,accent,.32)
  local pad=Instance.new("UIPadding",row) pad.PaddingLeft=UDim.new(0,11) pad.PaddingRight=UDim.new(0,88)
  local bar=Instance.new("Frame",row)
  bar.BorderSizePixel=0 bar.BackgroundColor3=C(accent) bar.Size=UDim2.new(0,4,1,0) bar.Position=UDim2.fromOffset(-11,0)
  bars[i]=bar
  local badge=Instance.new("TextLabel",row)
  badge.BackgroundTransparency=1 badge.AnchorPoint=Vector2.new(1,.5) badge.Position=UDim2.new(1,82,.5,0)
  badge.Size=UDim2.fromOffset(80,22) badge.Font=Enum.Font.GothamBold badge.TextSize=12
  badge.TextXAlignment=Enum.TextXAlignment.Right badge.TextColor3=C(ice)
  badges[i]=badge
  row.Activated:Connect(function()
   kind=i
   if wireMode then setWireMode(false) else refresh() end
  end)
  if mKind>0 then pl:GetAttributeChangedSignal("Stock"..mKind):Connect(refresh) end
  choices[i]=row
 end
 pl:GetAttributeChangedSignal("ToolTier"):Connect(refresh)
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
   game:GetService("ContextActionService"):UnbindAction("BayEdit")
  end
  setUp(false) setDown(false)
  clearWireVisuals()
  wireMode=false wireSrc=nil wireHit=nil
  edit=false tools.Visible=false wireBar.Visible=false elev.Visible=false pl:SetAttribute("Editing",nil)
  ghost.Parent=nil hud.Visible=false hint.Visible=false
  prompts.Enabled=canResume()
 end
 local function nearby()
  local i=pl:GetAttribute("Bay")
  local r=pl.Character and pl.Character.PrimaryPart
  if pl:GetAttribute("Assembled") or not i or not r or r.Anchored then return end
  local x=(i-6.5)*56
  if math.abs(r.Position.X-x)<24 and math.abs(r.Position.Y-1532)<28 and math.abs(r.Position.Z+521)<39 then return x end
 end
 local function getModuleCenters(frame)
  local sums,counts,kinds={},{},{}
  if not frame then return sums,kinds end
  for _,p in frame:GetChildren() do
   if p:IsA("BasePart") then
    local idx=p:GetAttribute("Module")
    if idx then
     sums[idx]=(sums[idx] or V(0,0,0))+p.Position
     counts[idx]=(counts[idx] or 0)+1
     kinds[idx]=p:GetAttribute("ModuleKind") or kinds[idx]
    end
   end
  end
  for idx,s in sums do sums[idx]=s/counts[idx] end
  return sums,kinds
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
   if edit then stop() elseif prompts.Enabled and nearby() then
    local cam=workspace.CurrentCamera
    oldFov=cam.FieldOfView oldIcon=input.MouseIconEnabled
    freeze("BayEdit") pl.CameraMode=Enum.CameraMode.Classic
    cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=72
    input.MouseIconEnabled=true
    edit=true pl:SetAttribute("Editing",true) prompts.Enabled=false hud.Visible=true hint.Visible=true
    wireMode=false wireSrc=nil wireHit=nil
    tools.Visible=true wireBar.Visible=true elev.Visible=true refresh() updateBanners()
   end
  elseif edit then
   if k.KeyCode==Enum.KeyCode.C then
    setWireMode(not wireMode)
    return
   end
   if wireMode then
    if k.KeyCode==Enum.KeyCode.One then wireChannel=1 refreshWireBar() updateBanners() return
    elseif k.KeyCode==Enum.KeyCode.Two then wireChannel=2 refreshWireBar() updateBanners() return
    elseif k.KeyCode==Enum.KeyCode.Three then wireChannel=3 refreshWireBar() updateBanners() return
    elseif k.KeyCode==Enum.KeyCode.Four then wireChannel=4 refreshWireBar() updateBanners() return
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
      hint.Text="Select a Cockpit or Crew Seat first before wiring a target module."
     end
    end
   else
    local n=table.find(keys,k.KeyCode.Name)
    if n then kind=n refresh() end
    if cell and k.UserInputType==Enum.UserInputType.MouseButton1 then
     signal:FireServer("Dock","Edit",0,{cell.X,cell.Y,cell.Z,entries[kind][1]})
    end
   end
  end
 end)
 input.InputChanged:Connect(function(k,used)
  if not edit or used then return end
  if k.UserInputType==Enum.UserInputType.MouseWheel then
   camDist=math.clamp(camDist-k.Position.Z*2.2,13,34)
  end
 end)
 run.RenderStepped:Connect(function(dt)
  if not edit then return end
  local x=nearby()
  if not x or not canResume() then stop() return end
  local hDir=((input:IsKeyDown(Enum.KeyCode.Q) or input:IsKeyDown(Enum.KeyCode.A)) and 1 or 0)-((input:IsKeyDown(Enum.KeyCode.E) or input:IsKeyDown(Enum.KeyCode.D)) and 1 or 0)
  local vDir=((moveUp or input:IsKeyDown(Enum.KeyCode.Space) or input:IsKeyDown(Enum.KeyCode.R) or input:IsKeyDown(Enum.KeyCode.W)) and 1 or 0)-((moveDown or input:IsKeyDown(Enum.KeyCode.LeftControl) or input:IsKeyDown(Enum.KeyCode.F) or input:IsKeyDown(Enum.KeyCode.S)) and 1 or 0)
  angle+=dt*1.7*hDir
  camHeight=math.clamp(camHeight+dt*18*vDir,3,34)
  local cam=workspace.CurrentCamera
  local center=V(x,1533.9,-521)
  cam.CFrame=F(center+V(camDist*math.sin(angle),camHeight,camDist*math.cos(angle)),center+V(0,math.clamp(camHeight*.48,2,16),0))
  cam.Focus=F(center)
  input.MouseBehavior=Enum.MouseBehavior.Default
  local mouse=input:GetMouseLocation()
  local pointer=cam:ViewportPointToRay(mouse.X,mouse.Y)
  cell=nil wireHit=nil ghost.Parent=nil
  local fleet=workspace:FindFirstChild("Ships")
  local frame=fleet and fleet:FindFirstChild("Ship "..pl.UserId)
  local hit
  if frame then
   local params=RaycastParams.new() params.FilterType=Enum.RaycastFilterType.Include params.FilterDescendantsInstances={frame}
   hit=workspace:Raycast(pointer.Origin,pointer.Direction*90,params)
  end
  if wireMode then
   local centers,kinds=getModuleCenters(frame)
   if wireSrc and not centers[wireSrc] then wireSrc=nil updateBanners() end
   renderWireVisuals(frame,centers)
   if wireSrc and centers[wireSrc] then
    srcGhost.Position=centers[wireSrc]
    srcGhost.Size=kinds[wireSrc]==2 and V(3.2,6.2,3.2) or V(3.2,3.2,3.2)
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
      ghost.Position=centers[mIdx]
      ghost.Size=mKind==2 and V(3.08,6.08,3.08) or V(3.08,3.08,3.08)
      ghost.Color=C(isController(mKind) and gold or chInfo[wireChannel].color)
      ghost.Parent=workspace
     end
    end
   end
   return
  end
  local activeKind=entries[kind][1]
  local removing=activeKind==0
  if hit then
   local at=hit.Instance:GetAttribute("Cell")
   if not at then return end
   local n=hit.Normal
   local side=math.abs(n.X)>math.max(math.abs(n.Y),math.abs(n.Z)) and V(math.sign(n.X),0,0) or math.abs(n.Y)>math.abs(n.Z) and V(0,math.sign(n.Y),0) or V(0,0,math.sign(n.Z))
   cell=removing and at or at+side
   if activeKind==2 and side.Y<0 then cell-=V(0,1,0) end
  elseif not removing and pointer.Direction.Y<-.01 then
   local t=(1532.4-pointer.Origin.Y)/pointer.Direction.Y
   local pos=(pointer.Origin+pointer.Direction*t-center)/3
   cell=V(math.round(pos.X),0,math.round(pos.Z))
  end
  if not cell or math.abs(cell.X)>4 or math.abs(cell.Z)>5 or cell.Y<0 or cell.Y>8 then cell=nil return end
  ghost.Position=center+cell*3+V(0,activeKind==2 and 1.5 or 0,0)
  ghost.Size=removing and V(3.08,3.08,3.08) or V(2.94,activeKind==2 and 5.94 or 2.94,2.94)
  local unavailable=removing or (pl:GetAttribute("Stock"..activeKind) or 0)==0 or isDrillLocked(activeKind)
  ghost.Color=C(unavailable and "ff6758" or ice)
  ghost.Parent=workspace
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
  hud.Text=data[3] and "T2    /    ARRIVALS" or string.format("T2    /    BAY %02d",data[2])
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
  game:GetService("ContextActionService"):UnbindAction("T2")
  hud.Visible=false hint.Visible=false fade.Visible=false travel=false prompts.Enabled=canResume()
 end)
end
return D
