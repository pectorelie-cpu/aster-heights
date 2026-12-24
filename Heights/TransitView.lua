local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local run=game:GetService("RunService")
local players=game:GetService("Players")
local line=(workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Aster T1")
local car=line:WaitForChild("Meridian")
while not car.PrimaryPart or not line:GetAttribute("Epoch") do task.wait() end
local epoch=line:GetAttribute("Epoch")
local T=require(game.ReplicatedStorage:WaitForChild("LineT1"))
local input=game:GetService("UserInputService")
local me=players.LocalPlayer
local seats=line:WaitForChild("CabinSeat")
local function rect(parent,x,y,w,h,hex,r)
 local a=Instance.new("Frame",parent)
 a.Position=UDim2.fromOffset(x,y) a.Size=UDim2.fromOffset(w,h)
 a.BackgroundColor3=C(hex) a.BorderSizePixel=0
 if r then Instance.new("UICorner",a).CornerRadius=UDim.new(0,r) end
 return a
end
local function stroke(parent,hex,thickness,alpha)
 local s=Instance.new("UIStroke",parent)
 s.Color=C(hex) s.Thickness=thickness or 1 s.Transparency=alpha or .6
 s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 return s
end
local function text(parent,x,y,w,h,size,hex)
 local a=Instance.new("TextLabel",parent)
 a.Position=UDim2.fromOffset(x,y) a.Size=UDim2.fromOffset(w,h)
 a.BackgroundTransparency=1 a.Font=Enum.Font.GothamBold a.TextColor3=C(hex) a.TextSize=size
 return a
end
local white,amber,ice,ink,glass="eee9dd","ffbb72","90efed","10202d","060d14"
local count=line:GetAttribute("Trains") or 1
local legacy=count==1
local stationCount=legacy and 2 or #T.stations
local boards={}
for i=1,stationCount do
 local board=line:WaitForChild("Route"..i,3)
 if not board then continue end
 local g=Instance.new("SurfaceGui",board) g.Face=Enum.NormalId.Right g.LightInfluence=.1
 g.CanvasSize=Vector2.new(1140,174) g.MaxDistance=170
 local bg=rect(g,0,0,1140,174,glass,14) bg.BackgroundTransparency=.18
 stroke(bg,ice,1.5,.72)
 rect(g,14,19,122,136,ice,20)
 text(g,14,19,122,136,62,ink).Text="T1"
 text(g,150,13,425,65,41,white).Text=T.stations[i%stationCount+1]
 local eta=text(g,845,21,278,132,54,amber)
 local state=text(g,534,16,283,60,27,ice)
 rect(g,177,120,628,7,"41627a",3)
 for _,x in {174,796} do rect(g,x,114,19,19,white,10) end
 local train=rect(g,190,83,106,35,ice,12)
 local trainParts={train}
 for k=0,3 do table.insert(trainParts,rect(train,9+23*k,6,17,14,ink,4)) end
 table.insert(trainParts,rect(train,8,25,90,3,ink))
 boards[i]={eta=eta,state=state,train=train,parts=trainParts}
end
local function piece(size,color,m)
 local p=Instance.new("Part") p.Size=size p.Color=C(color) p.Anchored=true
 p.CanCollide=false p.CanTouch=false p.CanQuery=false p.Material=m or Enum.Material.Metal
 p.Parent=line return p
end
local localTrains,visuals
for id=1,count do
 local body=line:WaitForChild(id==1 and "Meridian" or "Meridian "..id)
 while not body.PrimaryPart do task.wait() end
 if #body:GetChildren()>1 then
  if not localTrains then
   localTrains=Instance.new("Folder")
   localTrains.Name="T1 local trains"
   localTrains.Parent=workspace
   visuals={}
  end
  local copy=body:Clone()
  copy.Name=body.Name
  local root=copy.PrimaryPart
  local rest=body:GetAttribute("RestPivot")
  if rest==nil then
   local deadline=os.clock()+2
   while rest==nil and os.clock()<deadline do
    task.wait()
    rest=body:GetAttribute("RestPivot")
   end
  end
  if root then
   root.CFrame=rest or body.PrimaryPart.CFrame
   for _,p in copy:GetDescendants() do
    if p:IsA("BasePart") then
     p.CanCollide=false p.CanTouch=false p.CanQuery=false
     if p~=root then
      p.Anchored=false p.Massless=true
      local wc=Instance.new("WeldConstraint")
      wc.Part0=root wc.Part1=p wc.Parent=p
     else
      p.Anchored=true
     end
    end
   end
  end
  copy.Parent=localTrains
  for _,p in body:GetDescendants() do
   if p:IsA("BasePart") then
    p.LocalTransparencyModifier=1
   elseif p:IsA("Light") or p:IsA("SurfaceGui") or p:IsA("BillboardGui") then
    p.Enabled=false
   end
  end
  visuals[id]=copy
 end
end
local pose=T.bind(line,count,false,visuals)
local trains=pose(workspace:GetServerTimeNow()-epoch)
for id,train in trains do
 local placards={}
 train.placards=placards
 for _,side in {-1,1} do
  local panel=piece(V(9.4,1.42,.15),glass)
  local gui=Instance.new("SurfaceGui",panel)
  gui.Face=side<0 and Enum.NormalId.Back or Enum.NormalId.Front
  gui.CanvasSize=Vector2.new(900,136) gui.LightInfluence=.1 gui.MaxDistance=85
  local pbg=rect(gui,0,0,900,136,glass,10) pbg.BackgroundTransparency=.16
  stroke(pbg,ice,1.5,.74)
  local status=text(gui,18,4,864,71,42,ice)
  rect(gui,52,93,796,3,"466877")
  local dots={}
  for k=1,stationCount do
   local x=52+(k-1)*796/(stationCount-1)
   dots[k]=rect(gui,x-8,86,16,16,white,8)
   text(gui,x-40,103,80,27,19,white).Text="0"..k
  end
  placards[side]={panel=panel,status=status,dots=dots}
 end
end
local clockScreens={}
if not legacy then
 pcall(function()
  local stationsFolder=line:FindFirstChild("ProArtisan_T1Stations")
  if not stationsFolder then return end
  local totemFolders={
   "HotelStation",
   "HangarStation",
   "Platform03_OrbitBank",
   "Platform04_MeridianRealty",
   "Platform05_VectorParts",
  }
  for j,folderName in totemFolders do
   local stFolder=stationsFolder:FindFirstChild(folderName)
   if not stFolder then continue end
   local totem=stFolder:FindFirstChild(string.format("ClockTotem_T1-%02d",j),true)
   if not totem then continue end
   for _,obj in totem:GetDescendants() do
    if not obj:IsA("SurfaceGui") then continue end
    local rootFrame=obj:FindFirstChildOfClass("Frame")
    if not rootFrame then continue end
    local nextLbl,statusLbl
    for _,lbl in rootFrame:GetDescendants() do
     if lbl:IsA("TextLabel") then
      local txt=lbl.Text or ""
      if not nextLbl and txt:match("^NEXT:") then nextLbl=lbl
      elseif not statusLbl and txt:match("^STATUS") then statusLbl=lbl end
     end
    end
    if nextLbl or statusLbl then
     if nextLbl then
      nextLbl.Position=UDim2.new(nextLbl.Position.X.Scale,nextLbl.Position.X.Offset,.55,0)
      nextLbl.Size=UDim2.new(nextLbl.Size.X.Scale,nextLbl.Size.X.Offset,.24,0)
     end
     if statusLbl then
      statusLbl.Position=UDim2.new(statusLbl.Position.X.Scale,statusLbl.Position.X.Offset,.80,0)
      statusLbl.Size=UDim2.new(statusLbl.Size.X.Scale,statusLbl.Size.X.Offset,.105,0)
     end
     local track=Instance.new("Frame")
     track.Name="ArrivalProgressTrack"
     track.AnchorPoint=Vector2.new(.5,0)
     track.Position=UDim2.new(.5,0,.928,0)
     track.Size=UDim2.new(.84,0,.032,0)
     track.BackgroundColor3=C("142636")
     track.BorderSizePixel=0
     track.ZIndex=10
     Instance.new("UICorner",track).CornerRadius=UDim.new(0,2)
     track.Parent=rootFrame
     local fill=Instance.new("Frame")
     fill.Name="Fill"
     fill.Position=UDim2.fromScale(0,0)
     fill.Size=UDim2.fromScale(0,1)
     fill.BackgroundColor3=C("84f5ed")
     fill.BorderSizePixel=0
     fill.ZIndex=11
     fill.Visible=false
     Instance.new("UICorner",fill).CornerRadius=UDim.new(0,2)
     fill.Parent=track
     table.insert(clockScreens,{station=j,nextLbl=nextLbl,statusLbl=statusLbl,fill=fill})
    end
   end
  end
 end)
end
local screen=Instance.new("ScreenGui",me:WaitForChild("PlayerGui"))
screen.ResetOnSpawn=false
local key=text(screen,0,0,330,38,16,white)
key.AnchorPoint=Vector2.new(.5,.5) key.Position=UDim2.fromScale(.5,.78)
key.BackgroundColor3=C(glass) key.BackgroundTransparency=.18 key.Visible=false
Instance.new("UICorner",key).CornerRadius=UDim.new(0,10)
stroke(key,ice,1,.68)
local nearest,nearestId
local lastNearest,lastNearestId,lastKeyText
local seatTurn
input.InputBegan:Connect(function(k,used)
 if not used and k.KeyCode==Enum.KeyCode.F and nearest then seats:FireServer(nearest,nearestId) end
 if k.UserInputType==Enum.UserInputType.MouseButton2 or k.UserInputType==Enum.UserInputType.Touch then seatTurn=nil end
end)
local wasSeat
run:BindToRenderStep("MeridianSeatCam",Enum.RenderPriority.Camera.Value+2,function(dt)
 if not seatTurn then return end
 local camera=workspace.CurrentCamera
 local train=trains[seatTurn.id]
 if not camera or not camera.CFrame or not train or camera.CameraType==Enum.CameraType.Scriptable then
  seatTurn=nil return
 end
 seatTurn.t+=math.clamp(dt or 1/60,0,.1)
 local u=math.clamp(seatTurn.t/seatTurn.duration,0,1)
 local w=1-(1-u)*(1-u)*(1-u)
 local target=train.cf*T.seat(seatTurn.seat)*F(0,1.5,0)
 camera.CFrame=F(camera.CFrame.Position)*seatTurn.from.Rotation:Lerp(target.Rotation,w)
 if u>=1 then seatTurn=nil end
end)
run:BindToRenderStep("Meridian",Enum.RenderPriority.Camera.Value-3,function()
 local t=workspace:GetServerTimeNow()-epoch
 local stop=T.dwell-1.1
 local camera=workspace.CurrentCamera
 pose(t)
 for id,train in trains do
  local j,s=T.travel(t,id,legacy)
  local cf=train.cf
  local at=s<stop and j or j%stationCount+1
  for side,sign in train.placards do
   sign.panel.CFrame=cf*F(0,7.18,side*18.7)
   if train.stop~=at or train.arrived~=(s<stop) then
    sign.status.Text=string.format("T1.%02d   /   %s   %s",id,s<stop and "NOW" or "NEXT",T.stations[at])
    for n,dot in sign.dots do dot.BackgroundColor3=C(n==at and amber or ice) end
   end
  end
  train.stop=at train.arrived=s<stop
 end
 for j,b in boards do
  local s,_,interval=T.arrival(t,j,legacy)
  local transit=s<T.dwell
  local boarding=s>=1.1 and s<stop
  local fraction=math.clamp(1-(interval-s)/(T.period-T.dwell),0,1)
  local progress=.5-.5*math.cos(fraction*math.pi)
  b.train.Position=UDim2.fromOffset(190+492*(transit and 1 or progress),83)
  local fade=transit and math.clamp((T.dwell-s)/.55,0,1) or math.clamp(fraction/.08,0,1)
  local alpha=fade*fade*(3-2*fade)
  if not b.lastAlpha or math.abs(b.lastAlpha-alpha)>.005 then
   b.lastAlpha=alpha
   local tr=1-alpha
   for _,part in b.parts do part.BackgroundTransparency=tr end
  end
  local stateText=boarding and "BOARD NOW" or transit and (s<1.1 and "OPENING" or "CLOSING") or "NEXT TRAIN"
  if b.lastState~=stateText then b.lastState=stateText b.state.Text=stateText end
  local eta=transit and (boarding and stop-s or s<1.1 and 1.1-s or T.dwell-s) or interval-s
  local etaSec=math.ceil(eta)
  if b.lastEta~=etaSec then b.lastEta=etaSec b.eta.Text=string.format("00:%02d",etaSec) end
 end
 for _,sc in clockScreens do
  local s,_,interval=T.arrival(t,sc.station,legacy)
  local nextText,statusText,accentHex,statusHex,barFrac
  if s<1.1 then
   nextText="ARRIVING"
   statusText="STATUS • DOORS OPENING"
   accentHex=amber
   statusHex=amber
   barFrac=1
  elseif s<stop then
   nextText=string.format("BOARD • %ds",math.ceil(stop-s))
   statusText="STATUS • BOARD NOW"
   accentHex="66e896"
   statusHex="66e896"
   barFrac=math.clamp((stop-s)/(stop-1.1),0,1)
  elseif s<T.dwell then
   nextText="DEPARTING"
   statusText="STATUS • DOORS CLOSING"
   accentHex=amber
   statusHex=amber
   barFrac=0
  else
   local etaSec=math.ceil(interval-s)
   nextText=string.format("NEXT: %ds",etaSec)
   local approaching=etaSec<=5
   statusText=approaching and "STATUS • APPROACHING" or "STATUS • ON TIME"
   accentHex=approaching and amber or "84f5ed"
   statusHex=approaching and amber or "f2ede0"
   barFrac=math.clamp(1-(interval-s)/(T.period-T.dwell),0,1)
  end
  if sc.lastNext~=nextText then
   sc.lastNext=nextText
   if sc.nextLbl then sc.nextLbl.Text=nextText end
  end
  if sc.lastStatus~=statusText then
   sc.lastStatus=statusText
   if sc.statusLbl then sc.statusLbl.Text=statusText end
  end
  if sc.lastAccent~=accentHex then
   sc.lastAccent=accentHex
   local ac=C(accentHex)
   if sc.nextLbl then sc.nextLbl.TextColor3=ac end
   sc.fill.BackgroundColor3=ac
  end
  if sc.lastStatusHex~=statusHex then
   sc.lastStatusHex=statusHex
   if sc.statusLbl then sc.statusLbl.TextColor3=C(statusHex) end
  end
  if not sc.lastBar or math.abs(sc.lastBar-barFrac)>.003 then
   sc.lastBar=barFrac
   sc.fill.Visible=barFrac>.001
   sc.fill.Size=UDim2.fromScale(barFrac,1)
  end
 end
 for _,pl in players:GetPlayers() do
  local char=pl.Character
  local offset=char and char:GetAttribute("TransitOffset")
  local root=offset and char:FindFirstChild("HumanoidRootPart")
  local train=char and trains[char:GetAttribute("TransitTrain") or 0]
  if root and root.Anchored and train then root.CFrame=train.cf*offset end
 end
 nearest=nil nearestId=nil key.Visible=false
 local char=me.Character
 local root=char and char:FindFirstChild("HumanoidRootPart")
 if not root or camera.CameraType==Enum.CameraType.Scriptable then
  wasSeat=nil seatTurn=nil lastNearest=nil lastNearestId=nil return
 end
 local seated=char:GetAttribute("TransitSeat")
 local riding=char:GetAttribute("TransitTrain")
 for id,train in trains do
  if riding and riding~=id then continue end
  local cf=train.cf
  local v=cf:PointToObjectSpace(root.Position)
  if math.abs(v.X)>5.9 or v.Y<0 or v.Y>8 or math.abs(v.Z)>19 then continue end
  if seated and seated~=wasSeat then
   if camera.CFrame and camera.CFrame.Rotation then
    seatTurn={id=id,seat=seated,from=camera.CFrame,t=0,duration=.34}
   end
  elseif not seated then
   seatTurn=nil
  end
  wasSeat=seated
  local distance,prevDist=5.8,nil
  for n=1,8 do
   local d=(v-T.seat(n).Position).Magnitude
   if n==lastNearest and lastNearestId==id then prevDist=d end
   if d<distance then nearest=n distance=d end
  end
  if not seated and prevDist and prevDist<=5.8 and nearest and nearest~=lastNearest and prevDist-distance<.35 then
   nearest=lastNearest
  end
  lastNearest=not seated and nearest or nil
  lastNearestId=lastNearest and id or nil
  local at,s=T.travel(t,id,legacy)
  local boarding=s>=1.1 and s<stop
  nearest=seated or nearest nearestId=id
  key.Visible=true
  local prompt=seated and "F     /     Stand up" or nearest and "F     /     Sit by the window" or boarding and "T1     /     Exit at "..T.stations[at] or "T1     /     Next   "..T.stations[at%stationCount+1]
  if lastKeyText~=prompt then lastKeyText=prompt key.Text=prompt end
  return
 end
 wasSeat=nil seatTurn=nil lastNearest=nil lastNearestId=nil
end)

if workspace:GetAttribute("AsterMap") then
 task.spawn(function()
  local A=CFrame.Angles
  local Mat=Enum.Material
  local s1Glass,s1Frame,s1Amber,s1Bronze,s1Deck="6ab3c7","394954","ffb971","a26943","586573"
  local s1Colors={"6499aa","cb8d50","a05770","608075"}
  local s1TiDark,s1TiMid,s1TiTrim="1b2733","354754","6f8496"
  local s1Conn,s1KeyConn,s1GateAddConn,s1TicketConn
  local s1Folder,s1Gui,s1Bound
  local s1Seat,s1Nearest
  local s1LastNearest

  local function cfLook(pos,target)
   local fwd=target-pos
   local fl=fwd.Magnitude
   if fl<1e-6 then fwd=V(0,0,-1) else fwd=fwd/fl end
   local worldUp=math.abs(fwd.Y)>.96 and V(0,0,1) or V(0,1,0)
   local right=fwd:Cross(worldUp)
   local rl=right.Magnitude
   if rl<1e-6 then right=V(1,0,0) else right=right/rl end
   local up=right:Cross(fwd)
   local ul=up.Magnitude
   if ul<1e-6 then up=V(0,1,0) else up=up/ul end
   return CFrame.fromMatrix(pos,right,up,-fwd)
  end

  local function bezierQuad(p0,peak,p1,u)
   local inv=1-u
   local a=inv*inv
   local b=2*inv*u
   local c=u*u
   return V(a*p0.X+b*peak.X+c*p1.X,a*p0.Y+b*peak.Y+c*p1.Y,a*p0.Z+b*peak.Z+c*p1.Z)
  end

  local function distToPart(pt,part)
   local lp=part.CFrame:PointToObjectSpace(pt)
   local half=part.Size*.5
   local dx=math.max(0,math.abs(lp.X)-half.X)
   local dy=math.max(0,math.abs(lp.Y)-half.Y)
   local dz=math.max(0,math.abs(lp.Z)-half.Z)
   return math.sqrt(dx*dx+dy*dy+dz*dz)
  end

  local function cleanupS1()
   if s1Bound then
    pcall(function() run:UnbindFromRenderStep("SkybusS1") end)
    s1Bound=false
   end
   if s1KeyConn then s1KeyConn:Disconnect() s1KeyConn=nil end
   if s1GateAddConn then s1GateAddConn:Disconnect() s1GateAddConn=nil end
   if s1TicketConn then s1TicketConn:Disconnect() s1TicketConn=nil end
   if s1Folder then s1Folder:Destroy() s1Folder=nil end
   if s1Gui then s1Gui:Destroy() s1Gui=nil end
   s1Seat=nil s1Nearest=nil s1LastNearest=nil
  end

  local function mkVisualPart(parent,size,hex,mat,trans,name)
   local p=Instance.new("Part")
   p.Name=name or "S1Part"
   p.Size=size
   p.Color=C(hex)
   p.Material=mat or Mat.Metal
   p.Transparency=trans or 0
   p.Anchored=true
   p.CanCollide=false
   p.CanTouch=false
   p.CanQuery=false
   p.CastShadow=(mat~=Mat.Neon and mat~=Mat.Glass)
   p.Parent=parent
   return p
  end

  local function buildDroid(parent,name,coatHex,visorHex,altVisorHex,phaseOff)
   local m=Instance.new("Model")
   m.Name=name
   m.Parent=parent
   local parts,allParts={},{}
   local function add(x,y,z,w,h,d,hex,lit,rx,ry,rz,shape)
    local p=mkVisualPart(m,V(w,h,d),hex,lit and Mat.Neon or Mat.Metal,0,lit and "Visor" or "Armor")
    if shape then p.Shape=shape end
    table.insert(parts,{p,F(x,y,z)*A(rx or 0,ry or 0,rz or 0)})
    table.insert(allParts,p)
    return p
   end
   -- Pelvis & utility belt
   add(0,1.76,0,1.16,.36,.70,s1TiDark)
   add(0,2.0,0,1.30,.18,.78,s1TiMid)
   add(0,2.0,-.40,.40,.13,.06,visorHex,true)
   -- Layered armored chestplate, glowing core strip & collar
   add(0,2.64,0,1.46,1.16,.84,coatHex)
   add(0,2.72,-.34,1.22,.74,.28,coatHex,false,.08,0,0)
   add(0,2.92,-.48,.84,.15,.08,s1TiTrim)
   add(0,2.66,-.48,.18,.44,.06,visorHex,true)
   add(0,2.50,-.47,.66,.07,.05,visorHex,true)
   add(0,3.26,0,1.04,.22,.70,s1TiDark)
   add(0,3.32,-.32,.70,.10,.16,s1TiTrim,false,.22,0,0)
   -- Sloped shoulder pauldrons
   for _,s in {-1,1} do
    add(s*.85,3.10,0,.52,.36,.74,coatHex,false,0,0,-s*.32)
    add(s*.89,3.26,0,.46,.10,.64,s1TiTrim,false,0,0,-s*.32)
    add(s*.98,3.10,-.31,.08,.19,.06,visorHex,true,0,0,-s*.32)
   end
   -- Compact commuter thruster backpack
   add(0,2.72,.56,1.04,1.08,.40,s1TiDark)
   add(0,2.76,.72,.78,.74,.16,s1TiMid)
   add(0,2.74,.81,.13,.58,.05,ice,true)
   for _,s in {-1,1} do
    add(s*.33,2.20,.60,.25,.28,.26,s1TiDark)
    add(s*.33,2.04,.60,.17,.06,.17,ice,true)
   end
   -- Armored droid helmet, dual-tone visor, ear pods & antenna
   add(0,3.98,0,1.26,1.14,1.22,s1TiMid,false,0,0,0,Enum.PartType.Ball)
   add(0,4.22,-.22,1.06,.24,.84,coatHex,false,.14,0,0)
   add(0,4.16,-.57,1.08,.14,.22,s1TiTrim,false,.16,0,0)
   add(0,3.90,-.51,1.02,.42,.26,ink)
   add(0,3.96,-.65,.86,.11,.05,visorHex,true)
   add(0,3.82,-.64,.42,.05,.04,altVisorHex,true)
   add(0,3.66,-.43,.60,.22,.32,s1TiDark,false,-.18,0,0)
   for _,s in {-1,1} do
    add(s*.67,3.96,.02,.21,.40,.40,s1TiDark)
    add(s*.77,3.96,.02,.06,.19,.19,visorHex,true)
   end
   add(.67,4.50,.12,.07,.70,.07,s1TiTrim,false,-.08,0,-.06)
   add(.69,4.88,.15,.11,.11,.11,visorHex,true)
   local limbs={}
   for _,k in {-1,1} do
    local leg=mkVisualPart(m,V(.42,1.60,.48),s1TiDark,Mat.Metal,0,"Leg")
    local arm=mkVisualPart(m,V(.34,1.42,.40),s1TiMid,Mat.Metal,0,"Arm")
    limbs[k]={leg,arm}
    table.insert(allParts,leg)
    table.insert(allParts,arm)
   end
   return {model=m,parts=parts,allParts=allParts,limbs=limbs,phaseOff=phaseOff,visible=true}
  end

  local function setBotVisible(bot,vis)
   if bot.visible==vis then return end
   bot.visible=vis
   local tr=vis and 0 or 1
   for _,p in bot.allParts do p.Transparency=tr end
  end

  local function poseDroid(bot,cf,moving,phase)
   local stride=math.sin(phase*8.5+bot.phaseOff)*moving
   cf=cf*F(0,.09*stride*stride,0)
   for _,r in bot.parts do r[1].CFrame=cf*r[2] end
   for k,p in bot.limbs do
    p[1].CFrame=cf*F(k*.36,1.64,0)*A(k*stride*.48,0,0)*F(0,-.78,0)
    p[2].CFrame=cf*F(k*.90,3.12,0)*A(-k*stride*.38,0,k*.08)*F(0,-.68,0)
   end
  end

  local function rampSurfaceY(x)
   if x>=-6.00 then return .46 end
   if x<=-7.80 then return -.60 end
   local f=(-6.00-x)/(-6.00-(-7.80))
   return .46+(-.60-.46)*f
  end

  local function s1SeatFallback(n)
   local side=n<=4 and -1 or 1
   local row=(n-1)%4
   local sz=({-9.5,-3.5,3.5,9.5})[row+1]
   return F(side*3.8,1.35,sz)*A(0,side*math.pi*.5,0)
  end

  local function initS1(orb)
   cleanupS1()
   local sf=orb:WaitForChild("LineS1_ShuttleSystem",15)
   if not sf or not orb.Parent then return end
   local shuttle=sf:WaitForChild("LineS1_Shuttle",15)
   if not shuttle or not orb.Parent then return end
   local deadline=os.clock()+5
   while not shuttle.PrimaryPart and os.clock()<deadline and shuttle.Parent do task.wait() end
   if not shuttle.PrimaryPart or not shuttle.Parent then return end

   s1Seat=sf:FindFirstChild("S1Seat")
   if not s1Seat then
    task.spawn(function()
     local rem=sf:WaitForChild("S1Seat",15)
     if rem and orb.Parent and s1Folder then s1Seat=rem end
    end)
   end

   local rest=shuttle:GetAttribute("RestPivot") or sf:GetAttribute("RestPivot")
   if rest==nil then
    local restEnd=os.clock()+2
    while rest==nil and os.clock()<restEnd and shuttle.Parent do
     task.wait()
     rest=shuttle:GetAttribute("RestPivot") or sf:GetAttribute("RestPivot")
    end
   end
   local epoch=sf:GetAttribute("Epoch")
   if epoch==nil then epoch=shuttle:GetAttribute("Epoch") end
   if epoch==nil then
    local epEnd=os.clock()+2
    while epoch==nil and os.clock()<epEnd and shuttle.Parent do
     task.wait()
     epoch=sf:GetAttribute("Epoch")
     if epoch==nil then epoch=shuttle:GetAttribute("Epoch") end
    end
   end
   local function attr(k,fallback)
    local v=sf:GetAttribute(k)
    if v==nil then v=shuttle:GetAttribute(k) end
    if v==nil then return fallback end
    return v
   end

   local baseEpoch=epoch or 0
   local cycle=attr("Cycle",90)
   local dockTime=attr("DockTime",15)
   local flightTime=attr("FlightTime",30)
   local pAster=attr("AsterPos",V(115,1600.6,-46))
   local pAetheria=attr("AetheriaPos",V(2208,2650.6,-3095))
   local midArc=(pAster+pAetheria)*.5
   local peakOut=attr("PeakOut",V(midArc.X+180,midArc.Y+420,midArc.Z))
   local peakRet=attr("PeakRet",V(midArc.X-180,midArc.Y+420,midArc.Z))
   local dockAsterCF=cfLook(pAster,pAster+V(0,0,-1))
   local dockAetheriaCF=cfLook(pAetheria,pAetheria+V(0,0,-1))

   -- Record seat local offsets from server shuttle before cloning
   local seatRels={}
   local baseCF=rest or shuttle.PrimaryPart.CFrame
   for i=1,8 do
    local sPart=shuttle:FindFirstChild("ShuttleSeat"..i)
    if sPart and sPart:IsA("BasePart") then
     seatRels[i]=baseCF:ToObjectSpace(sPart.CFrame)
    else
     seatRels[i]=s1SeatFallback(i)
    end
   end

   -- Local folder & welded 60/120 FPS shuttle clone
   local prevLocal=workspace:FindFirstChild("S1 local shuttle")
   if prevLocal then prevLocal:Destroy() end
   local localFolder=Instance.new("Folder")
   localFolder.Name="S1 local shuttle"
   localFolder.Parent=workspace
   s1Folder=localFolder

   local copy=shuttle:Clone()
   copy.Name=shuttle.Name
   local copyRoot=copy.PrimaryPart
   if copyRoot then
    copyRoot.CFrame=baseCF
    for _,d in copy:GetDescendants() do
     if d:IsA("WeldConstraint") or d:IsA("Weld") or d:IsA("ProximityPrompt") then
      d:Destroy()
     end
    end
    for _,p in copy:GetDescendants() do
     if p:IsA("BasePart") then
      p.CanCollide=false p.CanTouch=false p.CanQuery=false
      if p:IsA("Seat") then p.Disabled=true end
      if p~=copyRoot then
       p.Anchored=false p.Massless=true
       local wc=Instance.new("WeldConstraint")
       wc.Part0=copyRoot wc.Part1=p wc.Parent=p
      else
       p.Anchored=true
      end
     end
    end
   end
   copy.Parent=localFolder

   -- Hide server copy cleanly
   for _,p in shuttle:GetDescendants() do
    if p:IsA("BasePart") then
     p.LocalTransparencyModifier=1
    elseif p:IsA("Light") or p:IsA("SurfaceGui") or p:IsA("BillboardGui") then
     p.Enabled=false
    end
   end

   -- Animated side sliding glass doors (-X doorway Z = -5..+5) + frame
   local doorModel=Instance.new("Model")
   doorModel.Name="S1DoorsAndRamp"
   doorModel.Parent=localFolder
   local doorFrameOffsets={
    {mkVisualPart(doorModel,V(.30,.30,10.6),s1Frame,Mat.Metal,0,"DoorHeader"),F(-5.96,7.08,0)},
    {mkVisualPart(doorModel,V(.30,.12,10.4),s1Amber,Mat.Neon,0,"DoorHeaderLed"),F(-6.08,6.92,0)},
    {mkVisualPart(doorModel,V(.30,6.8,.32),s1Frame,Mat.Metal,0,"DoorJambN"),F(-5.96,3.72,-5.16)},
    {mkVisualPart(doorModel,V(.30,6.8,.32),s1Frame,Mat.Metal,0,"DoorJambS"),F(-5.96,3.72,5.16)},
    {mkVisualPart(doorModel,V(.82,.16,9.8),s1Deck,Mat.DiamondPlate,0,"DoorThreshold"),F(-6.08,.38,0)},
   }
   local doors={}
   for _,side in {-1,1} do
    local glass=mkVisualPart(doorModel,V(.16,6.42,4.96),s1Glass,Mat.Glass,.42,"SlideDoorGlass")
    local topBar=mkVisualPart(doorModel,V(.24,.24,5.0),s1Frame,Mat.Metal,0,"DoorTopRail")
    local botBar=mkVisualPart(doorModel,V(.24,.26,5.0),s1Frame,Mat.Metal,0,"DoorBotRail")
    local outerStile=mkVisualPart(doorModel,V(.24,6.46,.24),s1Frame,Mat.Metal,0,"DoorOuterStile")
    local innerLed=mkVisualPart(doorModel,V(.25,6.36,.14),s1Amber,Mat.Neon,0,"DoorEdgeLed")
    doors[side]={glass=glass,topBar=topBar,botBar=botBar,outerStile=outerStile,innerLed=innerLed}
   end

   -- Fold-down boarding ramp (-X side, hinged along doorway threshold X = -6.08 -> pier curb X = -7.40)
   local rampParts={
    {mkVisualPart(doorModel,V(2.15,.20,9.4),s1Deck,Mat.DiamondPlate,0,"BoardingRamp"),F(-1.075,0,0)},
    {mkVisualPart(doorModel,V(2.20,.28,.22),s1Bronze,Mat.Metal,0,"RampTrimN"),F(-1.075,.05,-4.72)},
    {mkVisualPart(doorModel,V(2.20,.28,.22),s1Bronze,Mat.Metal,0,"RampTrimS"),F(-1.075,.05,4.72)},
    {mkVisualPart(doorModel,V(.24,.24,9.64),s1Bronze,Mat.Metal,0,"RampLip"),F(-2.08,.03,0)},
    {mkVisualPart(doorModel,V(1.92,.07,.12),s1Amber,Mat.Neon,0,"RampLedN"),F(-1.0,.12,-4.48)},
    {mkVisualPart(doorModel,V(1.92,.07,.12),s1Amber,Mat.Neon,0,"RampLedS"),F(-1.0,.12,4.48)},
    {mkVisualPart(doorModel,V(.14,.07,9.0),s1Amber,Mat.Neon,0,"RampLedTip"),F(-1.98,.12,0)},
   }

   -- 4 sleek armored commuter droids (2 at Aster Sakura Dock, 2 at Aetheria Dock)
   local bots={
    asterExit=buildDroid(localFolder,"S1Bot_AsterExit",s1Colors[1],ice,s1Amber,0),
    asterBoard=buildDroid(localFolder,"S1Bot_AsterBoard",s1Colors[2],s1Amber,ice,1.4),
    aethExit=buildDroid(localFolder,"S1Bot_AetheriaExit",s1Colors[3],s1Amber,ice,.7),
    aethBoard=buildDroid(localFolder,"S1Bot_AetheriaBoard",s1Colors[4],ice,s1Amber,2.1),
   }
   setBotVisible(bots.asterExit,false)
   setBotVisible(bots.aethExit,false)

   -- Track all S1TicketGate parts under orb/sf
   local gates={}
   local function syncGates()
    local locked=(me:GetAttribute("ShuttleTicket")~=true)
    for g in gates do
     if g.Parent then g.CanCollide=locked else gates[g]=nil end
    end
    return locked
   end
   local function registerGate(obj)
    if obj:IsA("BasePart") and obj:GetAttribute("S1TicketGate")==true then
     gates[obj]=true
     obj.CanCollide=(me:GetAttribute("ShuttleTicket")~=true)
    end
   end
   for _,obj in orb:GetDescendants() do registerGate(obj) end
   s1GateAddConn=orb.DescendantAdded:Connect(registerGate)
   s1TicketConn=me:GetAttributeChangedSignal("ShuttleTicket"):Connect(syncGates)

   -- Clean bottom status/prompt pill (S1Hud)
   local pg=me:FindFirstChild("PlayerGui") or me:WaitForChild("PlayerGui")
   local oldHud=pg:FindFirstChild("S1Hud")
   if oldHud then oldHud:Destroy() end
   local hud=Instance.new("ScreenGui")
   hud.Name="S1Hud"
   hud.ResetOnSpawn=false
   hud.Parent=pg
   s1Gui=hud
   local pill=text(hud,0,0,490,40,16,white)
   pill.Name="S1Prompt"
   pill.AnchorPoint=Vector2.new(.5,.5)
   pill.Position=UDim2.fromScale(.5,.85)
   pill.BackgroundColor3=C(glass)
   pill.BackgroundTransparency=.16
   pill.Visible=false
   Instance.new("UICorner",pill).CornerRadius=UDim.new(0,10)
   local pillStroke=stroke(pill,ice,1.2,.62)
   local lastPillText,lastPillColor

   s1KeyConn=input.InputBegan:Connect(function(k,used)
    if not used and k.KeyCode==Enum.KeyCode.F and s1Nearest and s1Seat then
     s1Seat:FireServer(s1Nearest)
    end
   end)

   local function evalShuttle(nowT)
    local t=nowT%cycle
    if t<dockTime then
     local s=t
     local rawOpen=math.clamp(math.min((s-.4)/.9,(dockTime-.8-s)/.9),0,1)
     return dockAsterCF,1,s,rawOpen*rawOpen*(3-2*rawOpen)
    elseif t<dockTime+flightTime then
     local s=(t-dockTime)/flightTime
     local u=s*s*(3-2*s)
     local pos=bezierQuad(pAster,peakOut,pAetheria,u)
     local ahead=bezierQuad(pAster,peakOut,pAetheria,math.min(1,u+.008))
     local behind=bezierQuad(pAster,peakOut,pAetheria,math.max(0,u-.008))
     return cfLook(pos,pos+(ahead-behind)),0,0,0
    elseif t<dockTime*2+flightTime then
     local s=t-(dockTime+flightTime)
     local rawOpen=math.clamp(math.min((s-.4)/.9,(dockTime-.8-s)/.9),0,1)
     return dockAetheriaCF,2,s,rawOpen*rawOpen*(3-2*rawOpen)
    else
     local s=(t-(dockTime*2+flightTime))/flightTime
     local u=s*s*(3-2*s)
     local pos=bezierQuad(pAetheria,peakRet,pAster,u)
     local ahead=bezierQuad(pAetheria,peakRet,pAster,math.min(1,u+.008))
     local behind=bezierQuad(pAetheria,peakRet,pAster,math.max(0,u-.008))
     return cfLook(pos,pos+(ahead-behind)),0,0,0
    end
   end

   local function updateStopBots(stopDockCF,isHere,s,exitBot,boardBot,nowT)
    if not isHere or s>=dockTime-.8 then
     setBotVisible(exitBot,false)
     setBotVisible(boardBot,true)
     poseDroid(boardBot,stopDockCF*F(-11.8,-.60,3.2)*A(0,-math.pi*.5,0),0,nowT)
     return
    end
    -- Exiting bot walks off across the lowered ramp onto the platform
    if s<.9 then
     setBotVisible(exitBot,false)
    elseif s<5.2 then
     setBotVisible(exitBot,true)
     local raw=math.clamp((s-.9)/4.3,0,1)
     local w=raw*raw*(3-2*raw)
     local x=-1.4-11.2*w
     local zStep=math.clamp((w-.55)/.45,0,1)
     local z=-1.2-2.4*(zStep*zStep*(3-2*zStep))
     local y=rampSurfaceY(x)
     poseDroid(exitBot,stopDockCF*F(x,y,z)*A(0,math.pi*.5,0),math.sin(math.pi*raw),nowT)
    else
     setBotVisible(exitBot,true)
     poseDroid(exitBot,stopDockCF*F(-12.6,-.60,-3.6)*A(0,-math.pi*.5,0),0,nowT)
    end
    -- Waiting bot walks onto the bus toward a window seat
    if s<5.6 then
     setBotVisible(boardBot,true)
     poseDroid(boardBot,stopDockCF*F(-11.8,-.60,3.2)*A(0,-math.pi*.5,0),0,nowT)
    elseif s<10.6 then
     setBotVisible(boardBot,true)
     local raw=math.clamp((s-5.6)/5.0,0,1)
     local w=raw*raw*(3-2*raw)
     local x=-11.8+13.8*w
     local zStep=math.clamp((w-.12)/.35,0,1)
     local z=3.2-1.8*(zStep*zStep*(3-2*zStep))
     local y=rampSurfaceY(x)
     poseDroid(boardBot,stopDockCF*F(x,y,z)*A(0,-math.pi*.5,0),math.sin(math.pi*raw),nowT)
    else
     setBotVisible(boardBot,true)
     poseDroid(boardBot,stopDockCF*F(2.0,.46,1.4)*A(0,-math.pi*.5,0),0,nowT)
    end
   end

   s1Bound=true
   run:BindToRenderStep("SkybusS1",Enum.RenderPriority.Camera.Value-2,function()
    if not orb.Parent or not localFolder.Parent or not copyRoot.Parent then
     cleanupS1()
     return
    end
    local nowT=workspace:GetServerTimeNow()-baseEpoch
    local shuttleCF,stopId,s,open=evalShuttle(nowT)
    copyRoot.CFrame=shuttleCF

    -- Update animated doorway frame, dual sliding glass doors & fold-down ramp
    for _,item in doorFrameOffsets do item[1].CFrame=shuttleCF*item[2] end
    for side,row in doors do
     local z=side*(2.5+4.8*open)
     row.glass.CFrame=shuttleCF*F(-6.22,3.72,z)
     row.topBar.CFrame=shuttleCF*F(-6.22,6.84,z)
     row.botBar.CFrame=shuttleCF*F(-6.22,.58,z)
     row.outerStile.CFrame=shuttleCF*F(-6.22,3.72,z+side*2.38)
     row.innerLed.CFrame=shuttleCF*F(-6.22,3.72,z-side*2.44)
    end
    local rampHinge=shuttleCF*F(-6.08,.38,0)*A(0,0,-(1-open)*math.pi*.5+open*.48)
    for _,rp in rampParts do rp[1].CFrame=rampHinge*rp[2] end

    -- Update 4 animated commuter droids
    updateStopBots(dockAsterCF,stopId==1,s,bots.asterExit,bots.asterBoard,nowT)
    updateStopBots(dockAetheriaCF,stopId==2,s,bots.aethExit,bots.aethBoard,nowT)

    -- Sync ticket gate barriers locally
    local gateLocked=syncGates()

    -- Zero-stutter 60/120 FPS rider sync
    for _,pl in players:GetPlayers() do
     local ch=pl.Character
     local off=ch and ch:GetAttribute("S1Offset")
     local rt=off and ch:FindFirstChild("HumanoidRootPart")
     if rt and rt.Anchored then rt.CFrame=shuttleCF*off end
    end

    -- Local prompts (driver gate warning or Skybus seat prompt)
    s1Nearest=nil
    local showText,showColor
    local ch=me.Character
    local rt=ch and ch:FindFirstChild("HumanoidRootPart")
    local cam=workspace.CurrentCamera
    if rt and cam and cam.CameraType~=Enum.CameraType.Scriptable then
     local s1Seated=ch:GetAttribute("S1Seat")
     local v=shuttleCF:PointToObjectSpace(rt.Position)
     local inBus=s1Seated~=nil or ch:GetAttribute("S1Offset")~=nil or (math.abs(v.X)<=6.1 and v.Y>=-.5 and v.Y<=7.8 and math.abs(v.Z)<=15.6)
     if inBus then
      if s1Seated then
       s1Nearest=s1Seated
       showText="F  /  Stand up"
       showColor=ice
      else
       local bestDist,prevDist=10,nil
       for n=1,8 do
        local d=(v-seatRels[n].Position).Magnitude
        if n==s1LastNearest then prevDist=d end
        if d<bestDist then s1Nearest=n bestDist=d end
       end
       if prevDist and prevDist<=10 and s1Nearest and s1Nearest~=s1LastNearest and prevDist-bestDist<.35 then
        s1Nearest=s1LastNearest
       end
       s1LastNearest=s1Nearest
       showText="F  /  Sit by the window"
       showColor=ice
      end
     else
      s1LastNearest=nil
      if gateLocked then
       for g in gates do
        if g.Parent and distToPart(rt.Position,g)<=6 then
         showText="Driver: Buy a Line S1 ticket (15 SC) at the kiosk to enter!"
         showColor=s1Amber
         break
        end
       end
      end
     end
    else
     s1LastNearest=nil
    end
    if showText then
     pill.Visible=true
     if lastPillText~=showText then lastPillText=showText pill.Text=showText end
     if lastPillColor~=showColor then lastPillColor=showColor pillStroke.Color=C(showColor) end
    else
     pill.Visible=false
    end
   end)
  end

  local orb=workspace:FindFirstChild("OrbitalStation")
  if orb then
   initS1(orb)
  elseif workspace.ChildAdded then
   s1Conn=workspace.ChildAdded:Connect(function(ch)
    if ch.Name=="OrbitalStation" then
     task.spawn(initS1,ch)
    end
   end)
  end
 end)
 return true
end
-- Cubic quarter-ellipses let the field read against the stars from inside.
-- No enclosing opaque sphere, collision surface or full-screen tint.
local field=Instance.new("Part")
field.Name="Aster  •  Atmospheric shield"
field.Size=V(1,1,1) field.Transparency=1 field.Anchored=true field.CanCollide=false
field.CanTouch=false field.CanQuery=false field.CastShadow=false
field.Position=V(0,1588,0) field.Parent=workspace
local function pin(pos,axis)
 local a=Instance.new("Attachment")
 a.Position=pos a.Axis=axis.Unit a.Parent=field return a
end
local function arc(a,b,r0,r1,width,opacity,color)
 local beam=Instance.new("Beam")
 beam.Attachment0=a beam.Attachment1=b beam.FaceCamera=true beam.Segments=24
 beam.LightEmission=.67 beam.LightInfluence=0 beam.Color=ColorSequence.new(C(color))
 beam.Transparency=NumberSequence.new(1-opacity) beam.Width0=width beam.Width1=width
 beam.CurveSize0=r0 beam.CurveSize1=r1 beam.Parent=field
end
local radius,height=540,379
local blue,white="438dcc","a3e9fa"
local function circle(angle)return V(math.cos(angle),0,math.sin(angle)) end
for i=0,15 do
 local dir=circle(i*math.pi/8)
 local bottom=pin(dir*radius,V(0,1,0))
 local top=pin(V(0,height,0),-dir)
 arc(bottom,top,height*.552285,radius*.552285,1.05,.44,white)
 arc(bottom,top,height*.552285,radius*.552285,4.7,.045,blue)
 local mast=Instance.new("Part")
 mast.Size=V(4,86,4) mast.Position=field.Position+dir*radius
 mast.Color=C("30475d") mast.Material=Enum.Material.Metal mast.Anchored=true mast.Parent=field
 local lamp=mast:Clone() lamp.Position+=V(0,44,0) lamp.Size=V(4,2,4)
 lamp.Color=C(white) lamp.Material=Enum.Material.Neon lamp.Parent=field
end
for j=0,16 do
 local phi=j*math.pi/34
 local y,r=height*math.sin(phi),radius*math.cos(phi)
 local function point(k)
  return pin(circle(k*math.pi*.5)*r+V(0,y,0),circle((k+1)*math.pi*.5))
 end
 local a=point(0)
 for k=1,4 do
  local b=point(k)
  if j==0 then
   arc(a,b,r*.552285,r*.552285,2.4,.74,white)
   arc(a,b,r*.552285,r*.552285,9,.21,blue)
  elseif j%3==1 then arc(a,b,r*.552285,r*.552285,1.05,.4,white) end
  arc(a,b,r*.552285,r*.552285,48,.078-j*.0038,blue)
  a=b
 end
end
return true
