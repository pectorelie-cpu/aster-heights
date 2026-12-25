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
 if not used and k.KeyCode==Enum.KeyCode.Space then
  local ch=me.Character
  local riding=ch and ch:GetAttribute("TransitTrain")
  local seated=ch and ch:GetAttribute("TransitSeat")
  if riding and seated then seats:FireServer(seated,riding) end
 end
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
  local prompt=seated and "F / Space   •   Stand up" or nearest and "F   •   Sit by the window" or boarding and "T1   •   Exit at "..T.stations[at] or "T1   •   Next: "..T.stations[at%stationCount+1]
  if lastKeyText~=prompt then lastKeyText=prompt key.Text=prompt end
  return
 end
 wasSeat=nil seatTurn=nil lastNearest=nil lastNearestId=nil
end)

-- === Line T2: Espresso Express 60fps Local Clones & Live ETA Boards ===
task.spawn(function()
 pcall(function()
  local T2=T and T.t2
  if not T2 or type(T2.schedule)~="function" then return end
  local isRealStudio=(type(typeof)=="function" and typeof(CFrame.new())=="CFrame")
  local mapObj=workspace:FindFirstChild("Map")
  local line2=mapObj and mapObj:FindFirstChild("Aster T2")
  if not line2 and not isRealStudio then return end
  local deadline=os.clock()+30
  while not line2 and os.clock()<deadline do
   task.wait(0.5)
   mapObj=workspace:FindFirstChild("Map")
   line2=mapObj and mapObj:FindFirstChild("Aster T2")
  end
  if not line2 then return end
  local epoch2=line2:GetAttribute("Epoch")
  local epDeadline=os.clock()+15
  while not epoch2 and os.clock()<epDeadline do
   task.wait(0.25)
   epoch2=line2:GetAttribute("Epoch")
  end
  if not epoch2 then return end
  local t2Count=line2:GetAttribute("Trains") or T2.trains or 2
  local t2Offset=T2.trainOffset or F(0,-0.47,0)
  local t2Rot=T2.trainRot or CFrame.Angles(0,0,0)
  local localFolder=workspace:FindFirstChild("T2 local trains")
  if not localFolder then
   localFolder=Instance.new("Folder")
   localFolder.Name="T2 local trains"
   localFolder.Parent=workspace
  end
  local t2Visuals={}
  for id=1,t2Count do
   local name="T2_Meridian "..id
   local body=line2:FindFirstChild(name)
   if not body then body=line2:FindFirstChild("Espresso "..id) end
   if not body and id==1 then body=line2:FindFirstChild("Espresso") end
   if body then
    local primary=body.PrimaryPart or body:FindFirstChild("Floor") or body:FindFirstChildWhichIsA("BasePart")
    if not primary then
     local pDeadline=os.clock()+2
     while not primary and os.clock()<pDeadline do
      task.wait(0.1)
      primary=body.PrimaryPart or body:FindFirstChild("Floor") or body:FindFirstChildWhichIsA("BasePart")
     end
    end
    if primary then
     body.PrimaryPart=primary
     local rest=body:GetAttribute("RestPivot")
     if rest==nil then
      local rDeadline=os.clock()+2
      while rest==nil and os.clock()<rDeadline do
       task.wait()
       rest=body:GetAttribute("RestPivot")
      end
     end
     local copy=body:Clone()
     copy.Name=body.Name
     local root=copy.PrimaryPart or copy:FindFirstChildWhichIsA("BasePart")
     if root then
      copy.PrimaryPart=root
      root.CFrame=rest or primary.CFrame
      for _,part in copy:GetDescendants() do
       if part:IsA("BasePart") then
        part.CanCollide=false part.CanTouch=false part.CanQuery=false
        if part~=root then
         part.Anchored=false part.Massless=true
         local wc=Instance.new("WeldConstraint")
         wc.Part0=root wc.Part1=part wc.Parent=part
        else
         part.Anchored=true
        end
       elseif part:IsA("ProximityPrompt") then
        part:Destroy()
       end
      end
      copy.Parent=localFolder
      for _,part in body:GetDescendants() do
       if part:IsA("BasePart") then
        part.LocalTransparencyModifier=1
       elseif part:IsA("Light") or part:IsA("SurfaceGui") or part:IsA("BillboardGui") then
        part.Enabled=false
       end
      end
      t2Visuals[id]={model=copy,root=root}
     end
    end
   end
  end
  local t2Boards={}
  for idx=1,2 do
   local board=line2:FindFirstChild("RouteT2_"..idx,true)
   if board and board:IsA("BasePart") then
    local gui=board:FindFirstChild("T2EtaGui")
    if not gui then
     gui=Instance.new("SurfaceGui")
     gui.Name="T2EtaGui"
     -- RouteT2_1 faces South (+Z), which is NormalId.Back on an unrotated Roblox part.
     gui.Face=idx==1 and Enum.NormalId.Back or Enum.NormalId.Front
     gui.LightInfluence=0.1
     gui.CanvasSize=Vector2.new(1140,190)
     gui.MaxDistance=200
     gui.Parent=board
    else
     gui.CanvasSize=Vector2.new(1140,190)
     gui.MaxDistance=200
     gui:ClearAllChildren()
    end
    local bg=rect(gui,0,0,1140,190,glass,16) bg.BackgroundTransparency=0.14
    stroke(bg,amber,2.5,0.45)
    rect(gui,14,18,134,154,amber,20)
    text(gui,14,18,134,154,72,ink).Text="T2"
    local destName=T2.stations[(idx%2)+1]
    local kicker=text(gui,168,16,350,26,20,amber)
    kicker.TextXAlignment=Enum.TextXAlignment.Left
    kicker.Text="NEXT STOP"
    local titleLbl=text(gui,168,40,480,54,42,white)
    titleLbl.TextXAlignment=Enum.TextXAlignment.Left
    titleLbl.Text=destName
    local stateLbl=text(gui,518,16,288,42,26,ice)
    stateLbl.TextXAlignment=Enum.TextXAlignment.Right
    stateLbl.Text="IN TRANSIT"
    local etaLbl=text(gui,828,18,296,154,54,amber)
    etaLbl.TextWrapped=true
    etaLbl.Text="NEXT: --s"
    -- T1-style animated mini-train progress bar
    rect(gui,174,134,628,8,"41627a",4)
    local fill=rect(gui,174,134,0,8,amber,4)
    rect(gui,168,126,22,22,white,11)
    rect(gui,792,126,22,22,amber,11)
    local train=rect(gui,178,94,108,36,amber,12)
    local trainParts={train}
    for k=0,3 do table.insert(trainParts,rect(train,9+23*k,6,17,14,ink,4)) end
    table.insert(trainParts,rect(train,8,26,92,3,ink))
    t2Boards[idx]={eta=etaLbl,state=stateLbl,train=train,fill=fill,parts=trainParts,lastText="",lastState="",lastColor="",lastBar=-1,lastAlpha=-1}
   end
  end
  local stepEvent=run.RenderStepped or run.Heartbeat
  if not stepEvent then return end
  local t2Seats=line2:FindFirstChild("CabinSeat")
  local t2Pill,t2PillLbl,t2PillStroke
  local pgui2=me:WaitForChild("PlayerGui",10)
  if pgui2 then
   local old2=pgui2:FindFirstChild("T2Hud")
   if old2 then old2:Destroy() end
   local hg2=Instance.new("ScreenGui")
   hg2.Name="T2Hud" hg2.ResetOnSpawn=false hg2.Parent=pgui2
   t2Pill=Instance.new("Frame")
   t2Pill.AnchorPoint=Vector2.new(0.5,0.5)
   t2Pill.Position=UDim2.fromScale(0.5,0.85)
   t2Pill.Size=UDim2.fromOffset(480,44)
   t2Pill.BackgroundColor3=C(glass)
   t2Pill.BackgroundTransparency=0.14
   t2Pill.BorderSizePixel=0
   t2Pill.Visible=false
   t2Pill.Parent=hg2
   Instance.new("UICorner",t2Pill).CornerRadius=UDim.new(0,12)
   t2PillStroke=stroke(t2Pill,amber,1.5,0.52)
   t2PillLbl=Instance.new("TextLabel")
   t2PillLbl.Size=UDim2.new(1,-24,1,0)
   t2PillLbl.Position=UDim2.fromOffset(12,0)
   t2PillLbl.BackgroundTransparency=1
   t2PillLbl.Font=Enum.Font.GothamBold
   t2PillLbl.TextSize=15
   t2PillLbl.TextColor3=C(white)
   t2PillLbl.Text=""
   t2PillLbl.Parent=t2Pill
  end
  local lastT2Hud,lastT2Hex="",amber
  input.InputBegan:Connect(function(k,used)
   if used or (k.KeyCode~=Enum.KeyCode.F and k.KeyCode~=Enum.KeyCode.Space) then return end
   local ch=me.Character
   local tid=ch and ch:GetAttribute("T2Train")
   if not tid then return end
   if not t2Seats or not t2Seats.Parent then t2Seats=line2:FindFirstChild("CabinSeat") end
   if t2Seats and t2Seats.FireServer then
    t2Seats:FireServer(ch:GetAttribute("T2Seat") or 1,tid)
   end
  end)
  local t2Frames={}
  local travelDur=math.max(1,T2.cycle*0.5-T2.dwell)
  stepEvent:Connect(function()
   local t=workspace:GetServerTimeNow()-epoch2
   table.clear(t2Frames)
   for id,vis in t2Visuals do
    local sc=T2.schedule(t,id,t2Count)
    local cf=T2.frame(sc.u)
    t2Frames[id]=cf
    if vis.root and vis.root.Parent then
     vis.root.CFrame=cf*t2Offset*t2Rot
    end
   end
   if t2Pill then
    local ch=me.Character
    local tid=ch and ch:GetAttribute("T2Train")
    local show2=false
    if tid then
     show2=true
     local sc=T2.schedule(t,tid,t2Count)
     local txt,hx
     if sc.state=="IN_TRANSIT" then
      txt=string.format("LINE T2  •  TO %s  •  %ds",sc.nextStation,math.max(1,math.ceil(sc.eta)))
      hx=amber
     else
      txt=string.format("LINE T2  •  AT %s  •  [F / Space] Exit",sc.station)
      hx="66e896"
     end
     if lastT2Hud~=txt then lastT2Hud=txt t2PillLbl.Text=txt end
     if lastT2Hex~=hx then
      lastT2Hex=hx
      local col=C(hx)
      t2PillLbl.TextColor3=col t2PillStroke.Color=col
     end
    end
    if t2Pill.Visible~=show2 then t2Pill.Visible=show2 end
   end
   for idx,b in t2Boards do
    local eta,isBoarding,state=T2.arrival(t,idx,t2Count)
    local etaSec=math.ceil(eta)
    local nextStr
    local colHex
    local stStr
    local barFrac
    if isBoarding then
     if state=="OPENING" then
      nextStr="ARRIVING"
      colHex=amber
      stStr="DOORS OPENING"
      barFrac=1
     elseif state=="CLOSING" then
      nextStr="DEPARTING"
      colHex=amber
      stStr="DOORS CLOSING"
      barFrac=1
     else
      nextStr="BOARD NOW!"
      colHex="66e896"
      stStr=string.format("DEPARTS IN %ds",etaSec)
      barFrac=1
     end
    else
     nextStr=string.format("NEXT: %02ds",etaSec)
     local approaching=etaSec<=5
     colHex=approaching and amber or ice
     stStr=approaching and "APPROACHING" or "IN TRANSIT"
     barFrac=math.clamp(1-(eta/travelDur),0,1)
    end
    if b.lastText~=nextStr then
     b.lastText=nextStr
     b.eta.Text=nextStr
    end
    if b.lastColor~=colHex then
     b.lastColor=colHex
     b.eta.TextColor3=C(colHex)
    end
    if b.lastState~=stStr then
     b.lastState=stStr
     b.state.Text=stStr
    end
    local eased=0.5-0.5*math.cos(barFrac*math.pi)
    if math.abs(b.lastBar-eased)>0.002 then
     b.lastBar=eased
     b.train.Position=UDim2.fromOffset(178+math.floor(506*eased+0.5),94)
     b.fill.Size=UDim2.fromOffset(math.floor(628*eased+0.5),8)
    end
    local fade=isBoarding and math.clamp(eta/0.55,0,1) or math.clamp(barFrac/0.08,0,1)
    local alpha=fade*fade*(3-2*fade)
    if math.abs(b.lastAlpha-alpha)>0.005 then
     b.lastAlpha=alpha
     local tr=1-alpha
     for _,part in b.parts do part.BackgroundTransparency=tr end
    end
   end
   for _,pl in players:GetPlayers() do
    local ch=pl.Character
    local off=ch and ch:GetAttribute("T2Offset")
    local tid=ch and ch:GetAttribute("T2Train")
    local root=off and tid and ch:FindFirstChild("HumanoidRootPart")
    local cf=tid and t2Frames[tid]
    if root and root.Anchored and cf then
     root.CFrame=cf*off
    end
   end
  end)
 end)
end)

-- === Line S1: Skybus 60/120fps Local Renderer, Captain Milo, Commuters, Boards & Ticket HUD ===
task.spawn(function()
 pcall(function()
  local isRealStudio=(type(typeof)=="function" and typeof(CFrame.new())=="CFrame")
  local orb=workspace:FindFirstChild("OrbitalStation")
  if not orb and not isRealStudio then return end
  local orbDeadline=os.clock()+30
  while not orb and os.clock()<orbDeadline do
   task.wait(0.5)
   orb=workspace:FindFirstChild("OrbitalStation")
  end
  if not orb then return end

  local sys=orb:FindFirstChild("LineS1_ShuttleSystem")
  local sysDeadline=os.clock()+15
  while not sys and os.clock()<sysDeadline do
   task.wait(0.25)
   sys=orb:FindFirstChild("LineS1_ShuttleSystem")
  end
  if not sys then return end

  local epochS1=sys:GetAttribute("Epoch")
  local epDeadline=os.clock()+15
  while not epochS1 and os.clock()<epDeadline do
   task.wait(0.25)
   epochS1=sys:GetAttribute("Epoch")
  end
  if not epochS1 then return end

  local shuttle=sys:FindFirstChild("LineS1_Shuttle")
  local shDeadline=os.clock()+10
  while (not shuttle or not shuttle.PrimaryPart) and os.clock()<shDeadline do
   task.wait(0.25)
   shuttle=sys:FindFirstChild("LineS1_Shuttle")
  end
  if not shuttle or not shuttle.PrimaryPart then return end

  -- Timing & Bezier route contracts (matching os_skybus_piers.lua & os_skybus_model.lua)
  local CYCLE=sys:GetAttribute("Cycle") or 90
  local DOCK=sys:GetAttribute("DockTime") or 18
  local FLIGHT=sys:GetAttribute("FlightTime") or 27
  local OPEN_START=sys:GetAttribute("OpenStart") or 1.0
  local OPEN_END=sys:GetAttribute("OpenEnd") or 16.5
  local TICKET_PRICE=sys:GetAttribute("TicketPrice") or 15
  local P0=sys:GetAttribute("P0") or V(118.0,1599.65,-46.0)
  local P1=sys:GetAttribute("P1") or V(152.0,2060.0,-78.0)
  local P2=sys:GetAttribute("P2") or V(2255.0,2745.0,-2850.0)
  local P3=sys:GetAttribute("P3") or V(2214.5,2649.65,-3064.0)

  local function smoothstep(x)
   local c=math.clamp(x,0,1)
   return c*c*(3-2*c)
  end
  local function vdist(a,b)
   local dx,dy,dz=a.X-b.X,a.Y-b.Y,a.Z-b.Z
   return math.sqrt(dx*dx+dy*dy+dz*dz)
  end
  local function vnorm(v,fallback)
   local l=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)
   if l<1e-6 then return fallback or V(0,0,-1) end
   return V(v.X/l,v.Y/l,v.Z/l)
  end
  local function vcross(a,b)
   return V(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X)
  end
  local function vlerp(a,b,u)
   return V(a.X+(b.X-a.X)*u,a.Y+(b.Y-a.Y)*u,a.Z+(b.Z-a.Z)*u)
  end
  local function bezier3(a,b,c,d,u)
   local s=1-u
   local s2,u2=s*s,u*u
   local w0,w1,w2,w3=s2*s,3*s2*u,3*s*u2,u2*u
   return V(
    a.X*w0+b.X*w1+c.X*w2+d.X*w3,
    a.Y*w0+b.Y*w1+c.Y*w2+d.Y*w3,
    a.Z*w0+b.Z*w1+c.Z*w2+d.Z*w3
   )
  end
  local function bezier3Tangent(a,b,c,d,u)
   local s=1-u
   local w0,w1,w2=3*s*s,6*s*u,3*u*u
   return V(
    (b.X-a.X)*w0+(c.X-b.X)*w1+(d.X-c.X)*w2,
    (b.Y-a.Y)*w0+(c.Y-b.Y)*w1+(d.Y-c.Y)*w2,
    (b.Z-a.Z)*w0+(c.Z-b.Z)*w1+(d.Z-c.Z)*w2
   )
  end
  local function cfLook(pos,fwd)
   local f=vnorm(fwd,V(0,0,-1))
   local upRef=math.abs(f.Y)>0.96 and V(0,0,1) or V(0,1,0)
   local right=vnorm(vcross(f,upRef),V(1,0,0))
   local up=vnorm(vcross(right,f),V(0,1,0))
   if CFrame.fromMatrix then
    return CFrame.fromMatrix(pos,right,up,V(-f.X,-f.Y,-f.Z))
   end
   return F(pos,pos+f)
  end

  local function doorOpenCurve(dockElapsed)
   if dockElapsed<=OPEN_START or dockElapsed>=OPEN_END then
    return 0
   elseif dockElapsed<OPEN_START+1.0 then
    return smoothstep((dockElapsed-OPEN_START)/1.0)
   elseif dockElapsed>OPEN_END-1.0 then
    return smoothstep((OPEN_END-dockElapsed)/1.0)
   end
   return 1
  end

  -- Exact parity with OrbitalStation.lua evalSkybusCF (linear u, +/-22 deg pitch clamp, 12% upright blend)
  local function evalSkybusCF(p0,p1,p2,p3,u,reverse)
   local uc=math.clamp(u or 0,0,1)
   local s=reverse and (1-uc) or uc
   local pos=bezier3(p0,p1,p2,p3,s)
   local d=bezier3Tangent(p0,p1,p2,p3,s)
   local travelDir=reverse and V(-d.X,-d.Y,-d.Z) or d
   local fwd=vnorm(travelDir,V(0,0,reverse and 1 or -1))
   local horiz=V(fwd.X,0,fwd.Z)
   local fallbackHoriz=V(0,0,reverse and 1 or -1)
   local hLen=math.sqrt(horiz.X*horiz.X+horiz.Z*horiz.Z)
   local hDir=(hLen>1e-3) and V(horiz.X/hLen,0,horiz.Z/hLen) or fallbackHoriz
   local pitch=math.clamp(math.asin(math.clamp(fwd.Y,-1,1)),math.rad(-22),math.rad(22))
   local cp,sp=math.cos(pitch),math.sin(pitch)
   local safeFwd=V(hDir.X*cp,sp,hDir.Z*cp)
   local dockCF=F(pos)
   local flightCF=cfLook(pos,safeFwd)
   local edge=math.clamp(math.min(uc,1-uc)/0.12,0,1)
   local blend=edge*edge*(3-2*edge)
   return dockCF:Lerp(flightCF,blend)
  end

  -- Evaluates Skybus pose, phase, dock elapsed time, and door open amount [0..1]
  local function sampleSchedule(serverTime)
   local cyc=(serverTime-epochS1)%CYCLE
   if cyc<0 then cyc=cyc+CYCLE end
   local leg1=DOCK+FLIGHT
   local leg2=DOCK*2+FLIGHT
   if cyc<DOCK then
    return F(P0),"DOCK_ASTER",cyc,doorOpenCurve(cyc),0
   elseif cyc<leg1 then
    local u=(cyc-DOCK)/FLIGHT
    local cf=evalSkybusCF(P0,P1,P2,P3,u,false)
    return cf,"FLIGHT_OUT",0,0,math.max(0,leg1-cyc)
   elseif cyc<leg2 then
    local d=cyc-leg1
    return F(P3),"DOCK_AETHERIA",d,doorOpenCurve(d),0
   else
    local u=(cyc-leg2)/FLIGHT
    local cf=evalSkybusCF(P0,P1,P2,P3,u,true)
    return cf,"FLIGHT_RET",0,0,math.max(0,CYCLE-cyc)
   end
  end

  -- Capture seat positions from server proxy BEFORE cloning/hiding
  local origRoot=shuttle.PrimaryPart
  local origRootCF=origRoot.CFrame
  local seatDefs={}
  for _,obj in shuttle:GetDescendants() do
   if obj:IsA("Seat") or (obj:IsA("BasePart") and obj:GetAttribute("SeatIndex")~=nil) then
    local idx=obj:GetAttribute("SeatIndex") or tonumber(string.match(obj.Name,"(%d+)$")) or (#seatDefs+1)
    table.insert(seatDefs,{idx=idx,relPos=origRootCF:PointToObjectSpace(obj.Position)})
   end
  end
  table.sort(seatDefs,function(a,b) return a.idx<b.idx end)
  if #seatDefs==0 then
   for i=1,8 do
    local side=i<=4 and -1 or 1
    local row=(i-1)%4
    table.insert(seatDefs,{idx=i,relPos=V(side*4.6,1.35,-7.5+row*5.0)})
   end
  end

  -- Capture original animated part transforms BEFORE welding
  local function origRelCF(partName,container)
   local scope=container or shuttle
   local o=scope:FindFirstChild(partName,true)
   if o and o:IsA("BasePart") then
    return origRootCF:ToObjectSpace(o.CFrame),o
   end
   return nil,nil
  end
  local origDoorLRel,origDoorL=origRelCF("DoorL")
  local origDoorRRel,origDoorR=origRelCF("DoorR")
  local origRampRel,origRamp=origRelCF("BoardRamp")
  local origDriver=shuttle:FindFirstChild("BusDriver",true)
  local origHeadRel,origHead=origRelCF("DriverHead",origDriver)
  local origArmRel,origArm=origRelCF("DriverWaveArm",origDriver)

  local closedDoorL=(origDoorL and origDoorL:GetAttribute("ClosedRelCF")) or origDoorLRel
  local openDoorL=(origDoorL and origDoorL:GetAttribute("OpenRelCF")) or (closedDoorL and closedDoorL*F(0,0,-4.3))
  local closedDoorR=(origDoorR and origDoorR:GetAttribute("ClosedRelCF")) or origDoorRRel
  local openDoorR=(origDoorR and origDoorR:GetAttribute("OpenRelCF")) or (closedDoorR and closedDoorR*F(0,0,4.3))
  local closedRamp=(origRamp and origRamp:GetAttribute("ClosedRelCF")) or origRampRel
  local openRamp=(origRamp and origRamp:GetAttribute("OpenRelCF")) or (closedRamp and closedRamp*F(-3.8,-0.55,0))
  local restHead=(origHead and origHead:GetAttribute("RestRelCF")) or origHeadRel
  local restArm=(origArm and origArm:GetAttribute("RestRelCF")) or origArmRel

  -- Local 60/120fps clone folder
  local localFolder=workspace:FindFirstChild("S1 local skybus")
  if not localFolder then
   localFolder=Instance.new("Folder")
   localFolder.Name="S1 local skybus"
   localFolder.Parent=workspace
  end
  local stale=localFolder:FindFirstChild("LineS1_Shuttle")
  if stale then stale:Destroy() end

  local copy=shuttle:Clone()
  copy.Name="LineS1_Shuttle"
  local root=copy.PrimaryPart or copy:FindFirstChildWhichIsA("BasePart")
  if not root then return end
  copy.PrimaryPart=root

  local doorL=copy:FindFirstChild("DoorL",true)
  local doorR=copy:FindFirstChild("DoorR",true)
  local boardRamp=copy:FindFirstChild("BoardRamp",true)
  local copyDriver=copy:FindFirstChild("BusDriver",true)
  local driverHead=(copyDriver and copyDriver:FindFirstChild("DriverHead",true)) or copy:FindFirstChild("DriverHead",true)
  local driverArm=(copyDriver and copyDriver:FindFirstChild("DriverWaveArm",true)) or copy:FindFirstChild("DriverWaveArm",true)

  local animRoots={}
  local animRootSet={}
  for _,r in {doorL,doorR,boardRamp,driverHead,driverArm} do
   if r then
    table.insert(animRoots,r)
    animRootSet[r]=true
   end
  end

  -- Build weld/parent adjacency BEFORE destroying welds so every animated
  -- trim subtree (DoorL_*/DoorR_* frames, Ramp rails, Milo visor/cap,
  -- DriverWaveArm -> DriverWaveHand -> thumb/fingers) moves rigidly with its root.
  local adj={}
  local function linkParts(a,b)
   if not a or not b or a==b then return end
   if not a:IsA("BasePart") or not b:IsA("BasePart") then return end
   local la=adj[a]
   if not la then la={} adj[a]=la end
   la[#la+1]=b
   local lb=adj[b]
   if not lb then lb={} adj[b]=lb end
   lb[#lb+1]=a
  end
  for _,obj in copy:GetDescendants() do
   if obj:IsA("WeldConstraint") or obj:IsA("Weld") or obj:IsA("Motor6D") then
    local p0,p1=obj.Part0,obj.Part1
    if p0 and p1 and p0:IsDescendantOf(copy) and p1:IsDescendantOf(copy) then
     linkParts(p0,p1)
    end
   elseif obj:IsA("BasePart") and obj.Parent and obj.Parent:IsA("BasePart") and obj.Parent:IsDescendantOf(copy) then
    linkParts(obj,obj.Parent)
   end
  end

  local animGroups={}
  local animSubParts={}
  for _,animRoot in animRoots do
   local group={}
   local rootBaseCF=animRoot.CFrame
   local visited={[root]=true,[animRoot]=true}
   local queue={animRoot}
   local headIdx=1
   while headIdx<=#queue do
    local cur=queue[headIdx]
    headIdx=headIdx+1
    local neighbors=adj[cur]
    if neighbors then
     for _,nb in neighbors do
      if not visited[nb] and not animRootSet[nb] then
       visited[nb]=true
       queue[#queue+1]=nb
       if not animSubParts[nb] then
        animSubParts[nb]=true
        group[#group+1]={part=nb,rel=rootBaseCF:ToObjectSpace(nb.CFrame)}
       end
      end
     end
    end
   end
   animGroups[animRoot]=group
  end

  local function moveAnimGroup(animRoot,newCF)
   if not animRoot then return end
   animRoot.CFrame=newCF
   local group=animGroups[animRoot]
   if group then
    for i=1,#group do
     local entry=group[i]
     entry.part.CFrame=newCF*entry.rel
    end
   end
  end

  -- Remove existing welds/prompts before rebuilding clean welds on static parts
  for _,obj in copy:GetDescendants() do
   if obj:IsA("ProximityPrompt") then
    obj:Destroy()
   elseif obj:IsA("WeldConstraint") or obj:IsA("Weld") or obj:IsA("Motor6D") then
    obj:Destroy()
   elseif obj:IsA("Seat") then
    obj.Disabled=true
   end
  end

  local initCF,_,_,initOpenAmt=sampleSchedule(workspace:GetServerTimeNow())
  local copyRootCF=root.CFrame
  root.CFrame=initCF
  for _,p in copy:GetDescendants() do
   if p:IsA("BasePart") then
    p.CanCollide=false p.CanTouch=false p.CanQuery=false
    if p==root or animRootSet[p] or animSubParts[p] then
     p.Anchored=true
    else
     local rel=copyRootCF:ToObjectSpace(p.CFrame)
     p.CFrame=initCF*rel
     p.Anchored=false p.Massless=true
     local wc=Instance.new("WeldConstraint")
     wc.Part0=root wc.Part1=p wc.Parent=p
    end
   end
  end
  if doorL and closedDoorL and openDoorL then
   moveAnimGroup(doorL,initCF*closedDoorL:Lerp(openDoorL,initOpenAmt))
  end
  if doorR and closedDoorR and openDoorR then
   moveAnimGroup(doorR,initCF*closedDoorR:Lerp(openDoorR,initOpenAmt))
  end
  if boardRamp and closedRamp and openRamp then
   moveAnimGroup(boardRamp,initCF*closedRamp:Lerp(openRamp,initOpenAmt))
  end
  if driverHead and restHead then
   moveAnimGroup(driverHead,initCF*restHead)
  end
  if driverArm and restArm then
   moveAnimGroup(driverArm,initCF*restArm)
  end
  copy.Parent=localFolder

  -- Visually hide server proxy (keep collision/seats intact on server)
  for _,p in shuttle:GetDescendants() do
   if p:IsA("BasePart") then
    p.LocalTransparencyModifier=1
   elseif p:IsA("Light") or p:IsA("SurfaceGui") or p:IsA("BillboardGui") then
    p.Enabled=false
   end
  end

  -- 4 Meridian Commuter Bots (CommuterBot_1..4)
  local commuterFolder=workspace:FindFirstChild("S1 local commuters")
  if not commuterFolder then
   commuterFolder=Instance.new("Folder")
   commuterFolder.Name="S1 local commuters"
   commuterFolder.Parent=workspace
  end
  commuterFolder:ClearAllChildren()

  local botThemes={
   {coat="eee9dd",trim="10202d",visor="90efed",cabin=V(-3.2,0.55,-4.5),pier=V(-13.8,0.35,-4.0),stagger=0.0},
   {coat="1a2d40",trim="b57444",visor="ffbb72",cabin=V( 3.2,0.55,-3.5),pier=V(-15.5,0.35,-1.4),stagger=0.45},
   {coat="2c3d4b",trim="eee9dd",visor="68ede7",cabin=V(-3.2,0.55, 3.8),pier=V(-13.8,0.35, 2.0),stagger=0.9},
   {coat="d8d6c6",trim="354757",visor="ffd166",cabin=V( 3.2,0.55, 4.8),pier=V(-15.8,0.35, 4.6),stagger=1.35},
  }
  local function mkBotPart(parent,name,size,hex,mat)
   local p=Instance.new("Part")
   p.Name=name p.Size=size p.Color=C(hex) p.Material=mat or Enum.Material.SmoothPlastic
   p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
   p.Parent=parent
   return p
  end
  local bots={}
  for i,th in botThemes do
   local bm=Instance.new("Model")
   bm.Name="CommuterBot_"..i
   bm.Parent=commuterFolder
   local torso=mkBotPart(bm,"Torso",V(1.6,1.9,0.9),th.coat,Enum.Material.SmoothPlastic)
   local collar=mkBotPart(bm,"Collar",V(1.7,0.3,1.0),th.trim,Enum.Material.Metal)
   local belt=mkBotPart(bm,"Belt",V(1.66,0.22,0.96),th.trim,Enum.Material.Metal)
   local head=mkBotPart(bm,"Head",V(1.1,1.1,1.1),th.coat,Enum.Material.SmoothPlastic)
   local visor=mkBotPart(bm,"Visor",V(0.86,0.28,0.18),th.visor,Enum.Material.Neon)
   local armL=mkBotPart(bm,"ArmL",V(0.46,1.65,0.46),th.trim,Enum.Material.SmoothPlastic)
   local armR=mkBotPart(bm,"ArmR",V(0.46,1.65,0.46),th.trim,Enum.Material.SmoothPlastic)
   local legL=mkBotPart(bm,"LegL",V(0.56,1.75,0.56),th.trim,Enum.Material.SmoothPlastic)
   local legR=mkBotPart(bm,"LegR",V(0.56,1.75,0.56),th.trim,Enum.Material.SmoothPlastic)
   bots[i]={
    model=bm,torso=torso,collar=collar,belt=belt,head=head,visor=visor,
    armL=armL,armR=armR,legL=legL,legR=legR,
    cabin=th.cabin,pier=th.pier,stagger=th.stagger,phaseOff=i*1.37
   }
  end

  local function poseBot(bot,baseCF,now,walkAmp,headYaw)
   local swing=math.sin(now*9.2+bot.phaseOff)*0.55*walkAmp
   local bob=math.abs(math.sin(now*9.2+bot.phaseOff))*0.12*walkAmp
   local breath=math.sin(now*1.8+bot.phaseOff)*0.03*(1-walkAmp)
   local hipCF=baseCF*F(0,2.75+bob+breath,0)
   bot.torso.CFrame=hipCF
   bot.collar.CFrame=hipCF*F(0,0.88,0)
   bot.belt.CFrame=hipCF*F(0,-0.82,0)
   local hCF=hipCF*F(0,1.52,0)*CFrame.Angles(math.sin(now*1.3+bot.phaseOff)*0.04,headYaw or 0,0)
   bot.head.CFrame=hCF
   bot.visor.CFrame=hCF*F(0,0.06,-0.52)
   bot.armL.CFrame=hipCF*F(-1.08,0.62,0)*CFrame.Angles(swing*0.9,0,0)*F(0,-0.62,0)
   bot.armR.CFrame=hipCF*F( 1.08,0.62,0)*CFrame.Angles(-swing*0.9,0,0)*F(0,-0.62,0)
   bot.legL.CFrame=hipCF*F(-0.42,-0.92,0)*CFrame.Angles(-swing,0,0)*F(0,-0.84,0)
   bot.legR.CFrame=hipCF*F( 0.42,-0.92,0)*CFrame.Angles(swing,0,0)*F(0,-0.84,0)
  end

  local function evalPolyline(pts,u)
   local count=#pts
   if count<2 then return pts[1],V(0,0,-1) end
   local total=0
   local segs={}
   for k=1,count-1 do
    local d=vdist(pts[k],pts[k+1])
    segs[k]=d total=total+d
   end
   local target=math.clamp(u,0,1)*total
   local acc=0
   for k=1,count-1 do
    local d=segs[k]
    if target<=acc+d or k==count-1 then
     local t=d>1e-5 and (target-acc)/d or 0
     return vlerp(pts[k],pts[k+1],t),vnorm(pts[k+1]-pts[k],V(0,0,-1))
    end
    acc=acc+d
   end
   return pts[count],V(0,0,-1)
  end

  local doorInLocal=V(-5.4,0.55,0)
  local rampMidLocal=V(-7.6,0.40,0)
  local pierOutLocal=V(-10.2,0.35,0)

  -- Live Meridian SurfaceGui departure boards (S1Board_1, S1Board_2)
  local s1Boards={}
  local destNames={"TO AETHERIA YARD","TO ASTER SAKURA"}
  for idx=1,2 do
   local bp=sys:FindFirstChild("S1Board_"..idx,true)
   if bp and bp:IsA("BasePart") then
    local gui=bp:FindFirstChild("S1EtaGui")
    local fb=bp:FindFirstChild("S1BoardFallback")
    if fb then fb.Enabled=false end
    if not gui then
     gui=Instance.new("SurfaceGui")
     gui.Name="S1EtaGui"
     gui.Face=Enum.NormalId.Left
     gui.CanvasSize=Vector2.new(900,224)
     gui.LightInfluence=0.1
     gui.MaxDistance=180
     gui.Parent=bp
    else
     gui:ClearAllChildren()
    end
    local bg=rect(gui,0,0,900,224,glass,14) bg.BackgroundTransparency=0.14
    stroke(bg,ice,2,0.62)
    rect(gui,18,22,134,180,ice,20)
    text(gui,18,22,134,180,68,ink).Text="S1"
    local titleLbl=text(gui,174,24,440,62,38,white)
    titleLbl.TextXAlignment=Enum.TextXAlignment.Left
    titleLbl.Text=destNames[idx]
    local stateLbl=text(gui,174,94,420,48,26,ice)
    stateLbl.TextXAlignment=Enum.TextXAlignment.Left
    stateLbl.Text="IN TRANSIT"
    local etaLbl=text(gui,612,22,268,128,46,amber)
    etaLbl.Text="NEXT: --s"
    local track=rect(gui,174,164,704,26,"162838",13)
    local fill=rect(track,0,0,704,26,ice,13)
    s1Boards[idx]={
     state=stateLbl,eta=etaLbl,fill=fill,
     lastState="",lastEta="",lastColor="",lastFrac=-1
    }
   end
  end

  -- Ticket gate cache
  local gateParts={}
  local function trackGate(obj)
   if obj:IsA("BasePart") and (obj:GetAttribute("S1TicketGate")==true or obj.Name=="TicketGateWall") then
    table.insert(gateParts,obj)
   end
  end
  for _,obj in sys:GetDescendants() do trackGate(obj) end
  local gateConn=sys.DescendantAdded:Connect(trackGate)

  -- Unobtrusive Meridian bottom-center HUD pill (S1Hud)
  local pgui=me:WaitForChild("PlayerGui")
  local oldHud=pgui:FindFirstChild("S1Hud")
  if oldHud then oldHud:Destroy() end
  local hudGui=Instance.new("ScreenGui")
  hudGui.Name="S1Hud"
  hudGui.ResetOnSpawn=false
  hudGui.Parent=pgui
  local pill=Instance.new("Frame")
  pill.AnchorPoint=Vector2.new(0.5,0.5)
  pill.Position=UDim2.fromScale(0.5,0.85)
  pill.Size=UDim2.fromOffset(500,44)
  pill.BackgroundColor3=C(glass)
  pill.BackgroundTransparency=0.14
  pill.BorderSizePixel=0
  pill.Visible=false
  pill.Parent=hudGui
  Instance.new("UICorner",pill).CornerRadius=UDim.new(0,12)
  local pillStroke=stroke(pill,ice,1.5,0.52)
  local pillLbl=Instance.new("TextLabel")
  pillLbl.Size=UDim2.new(1,-24,1,0)
  pillLbl.Position=UDim2.fromOffset(12,0)
  pillLbl.BackgroundTransparency=1
  pillLbl.Font=Enum.Font.GothamBold
  pillLbl.TextSize=15
  pillLbl.TextColor3=C(white)
  pillLbl.Text=""
  pillLbl.Parent=pill
  local lastHudText,lastHudHex="",ice

  -- [F] / [Space] seat toggle remote
  local rs=game:GetService("ReplicatedStorage")
  local s1SeatRemote=sys:FindFirstChild("S1Seat") or orb:FindFirstChild("S1Seat",true) or (rs and rs:FindFirstChild("S1Seat"))
  local activeSeatTarget=nil
  local inputConn=input.InputBegan:Connect(function(k,used)
   if used or (k.KeyCode~=Enum.KeyCode.F and k.KeyCode~=Enum.KeyCode.Space) then return end
   if not activeSeatTarget then return end
   if k.KeyCode==Enum.KeyCode.Space then
    local ch=me.Character
    local sIdx=(ch and ch:GetAttribute("S1Seat")) or me:GetAttribute("S1Seat")
    if not sIdx or sIdx==0 then return end
   end
   if not s1SeatRemote or not s1SeatRemote.Parent then
    s1SeatRemote=sys:FindFirstChild("S1Seat") or orb:FindFirstChild("S1Seat",true) or (rs and rs:FindFirstChild("S1Seat"))
   end
   if s1SeatRemote and s1SeatRemote.FireServer then
    s1SeatRemote:FireServer(activeSeatTarget)
   end
  end)

  local stepEvent=run.RenderStepped or run.Heartbeat
  if not stepEvent then return end
  local shoulderOff=driverArm and F(0,driverArm.Size.Y*0.45,0) or F(0,0.6,0)
  local invShoulder=shoulderOff:Inverse()
  local conn
  conn=stepEvent:Connect(function()
   if not sys.Parent or not shuttle.Parent or not copy.Parent then
    if conn then conn:Disconnect() end
    if gateConn then gateConn:Disconnect() end
    if inputConn then inputConn:Disconnect() end
    return
   end
   local now=workspace:GetServerTimeNow()
   local shuttleCF,phase,dockElapsed,openAmt,etaArrive=sampleSchedule(now)

   -- 1. Move local Skybus root
   root.CFrame=shuttleCF

   -- 2. Animate doors & boarding ramp (plus rigidly attached trim subtrees)
   if doorL and closedDoorL and openDoorL then
    moveAnimGroup(doorL,shuttleCF*closedDoorL:Lerp(openDoorL,openAmt))
   end
   if doorR and closedDoorR and openDoorR then
    moveAnimGroup(doorR,shuttleCF*closedDoorR:Lerp(openDoorR,openAmt))
   end
   if boardRamp and closedRamp and openRamp then
    moveAnimGroup(boardRamp,shuttleCF*closedRamp:Lerp(openRamp,openAmt))
   end

   -- 3. Animate Captain Milo (BusDriver): friendly wave while boarding, steady helm in flight
   local waveBlend=smoothstep((openAmt-0.05)/0.35)
   if driverHead and restHead then
    local nod=(math.sin(now*2.4)*0.08)*waveBlend+(math.sin(now*0.9)*0.025)*(1-waveBlend)
    local turn=(math.rad(18)+math.sin(now*1.1)*0.06)*waveBlend+(math.sin(now*0.55)*0.04)*(1-waveBlend)
    moveAnimGroup(driverHead,shuttleCF*restHead*CFrame.Angles(nod,turn,0))
   end
   if driverArm and restArm then
    local raiseZ=math.rad(-105)*waveBlend
    local waveX=math.sin(now*5.2)*math.rad(22)*waveBlend+math.rad(14)*(1-waveBlend)+math.sin(now*1.5)*0.02*(1-waveBlend)
    local waveY=math.rad(-18)*waveBlend
    local armCF=shuttleCF*restArm*shoulderOff*CFrame.Angles(waveX,waveY,raiseZ)*invShoulder
    moveAnimGroup(driverArm,armCF)
   end

   -- 4. Choreograph 4 Meridian commuter bots
   local isDocked=(phase=="DOCK_ASTER" or phase=="DOCK_AETHERIA")
   for i,bot in bots do
    if isDocked then
     local disembarkStart=OPEN_START+0.8+bot.stagger
     local disembarkEnd=disembarkStart+3.6
     local boardStart=OPEN_START+9.2+bot.stagger
     local boardEnd=boardStart+3.6
     local localPos,fwd,walkAmp,headYaw=bot.cabin,V(-1,0,0),0,0
     if dockElapsed<disembarkStart then
      localPos=bot.cabin fwd=V(-1,0,0) walkAmp=0
     elseif dockElapsed<disembarkEnd then
      local u=smoothstep((dockElapsed-disembarkStart)/3.6)
      local path={bot.cabin,doorInLocal,rampMidLocal,pierOutLocal,bot.pier}
      localPos,fwd=evalPolyline(path,u)
      walkAmp=1
     elseif dockElapsed<boardStart then
      localPos=bot.pier fwd=V(1,0,0) walkAmp=0
      headYaw=math.sin(now*1.2+bot.phaseOff)*0.28
     elseif dockElapsed<boardEnd then
      local u=smoothstep((dockElapsed-boardStart)/3.6)
      local path={bot.pier,pierOutLocal,rampMidLocal,doorInLocal,bot.cabin}
      localPos,fwd=evalPolyline(path,u)
      walkAmp=1
     else
      localPos=bot.cabin fwd=V(0,0,-1) walkAmp=0
     end
     local flatFwd=V(fwd.X,0,fwd.Z)
     local worldPos=shuttleCF*localPos
     local worldFwd=shuttleCF:VectorToWorldSpace(flatFwd)
     poseBot(bot,cfLook(worldPos,worldFwd),now,walkAmp,headYaw)
    else
     local worldPos=shuttleCF*bot.cabin
     local worldFwd=shuttleCF:VectorToWorldSpace(V(0,0,-1))
     poseBot(bot,cfLook(worldPos,worldFwd),now,0,math.sin(now*0.7+bot.phaseOff)*0.12)
    end
   end

   -- 5. Update live SurfaceGui departure boards (S1Board_1 / S1Board_2)
   local cyc=(now-epochS1)%CYCLE
   if cyc<0 then cyc=cyc+CYCLE end
   for idx,b in s1Boards do
    local atThis=(idx==1 and phase=="DOCK_ASTER") or (idx==2 and phase=="DOCK_AETHERIA")
    local stText,etaText,colHex,frac
    if atThis then
     if dockElapsed<OPEN_START+1.0 then
      stText="DOORS OPENING"
      etaText=string.format("BOARD • %ds",math.max(1,math.ceil(DOCK-dockElapsed)))
      colHex=amber
      frac=1
     elseif dockElapsed<OPEN_END-1.0 then
      stText="BOARD NOW"
      etaText=string.format("BOARD • %ds",math.max(1,math.ceil(OPEN_END-dockElapsed)))
      colHex="66e896"
      frac=math.clamp((OPEN_END-1.0-dockElapsed)/math.max(0.1,OPEN_END-OPEN_START-2.0),0,1)
     else
      stText="DOORS CLOSING"
      etaText=string.format("DEP • %ds",math.max(1,math.ceil(DOCK-dockElapsed)))
      colHex=amber
      frac=0
     end
    else
     local waitSec
     if idx==1 then
      waitSec=CYCLE-cyc
     else
      local arr=DOCK+FLIGHT
      waitSec=(cyc<arr) and (arr-cyc) or ((CYCLE-cyc)+arr)
     end
     local etaSec=math.max(1,math.ceil(waitSec))
     stText=etaSec<=8 and "ARRIVING SOON" or "IN TRANSIT"
     etaText=string.format("NEXT: %ds",etaSec)
     colHex=etaSec<=8 and amber or ice
     frac=math.clamp(1-waitSec/math.max(1,CYCLE-DOCK),0,1)
    end
    if b.lastState~=stText then b.lastState=stText b.state.Text=stText end
    if b.lastEta~=etaText then b.lastEta=etaText b.eta.Text=etaText end
    if b.lastColor~=colHex then
     b.lastColor=colHex
     local col=C(colHex)
     b.eta.TextColor3=col b.state.TextColor3=col b.fill.BackgroundColor3=col
    end
    if math.abs(b.lastFrac-frac)>0.004 then
     b.lastFrac=frac
     b.fill.Visible=frac>0.002
     b.fill.Size=UDim2.new(frac,0,1,0)
    end
   end

   -- 6. Ticket gate local barrier toggle (one-way exit so riders are never softlocked!)
   local hasTicket=(me:GetAttribute("ShuttleTicket")==true)
   local myChar=me.Character
   local myRoot=myChar and myChar:FindFirstChild("HumanoidRootPart")
   for _,gate in gateParts do
    if gate.Parent then
     local block=not hasTicket
     if block and myRoot then
      local loc=gate.CFrame:PointToObjectSpace(myRoot.Position)
      if loc.X>-0.5 then block=false end
     end
     gate.CanCollide=block
    end
   end

   -- 7. 60/120fps S1Offset rider sync across all players
   for _,pl in players:GetPlayers() do
    local ch=pl.Character
    local off=ch and ch:GetAttribute("S1Offset")
    if off==nil then off=pl:GetAttribute("S1Offset") end
    local offCF=(typeof(off)=="CFrame") and off or (typeof(off)=="Vector3" and F(off) or nil)
    local hrp=offCF and ch and ch:FindFirstChild("HumanoidRootPart")
    if hrp and hrp.Anchored then
     hrp.CFrame=shuttleCF*offCF
    end
   end

   -- 8. Local player seat prompt & Captain Milo toast HUD
   activeSeatTarget=nil
   local showHud=false
   local hudText,hudHex="",ice
   if myRoot then
    local nearGate=false
    if not hasTicket then
     for _,gate in gateParts do
      if gate.Parent and vdist(myRoot.Position,gate.Position)<=7 then
       local loc=gate.CFrame:PointToObjectSpace(myRoot.Position)
       if loc.X<=-0.5 then nearGate=true break end
      end
     end
    end
    local seatedIdx=myChar:GetAttribute("S1Seat")
    if seatedIdx==nil then seatedIdx=me:GetAttribute("S1Seat") end
    if seatedIdx==0 then seatedIdx=nil end
    local ridingOff=myChar:GetAttribute("S1Offset")
    if ridingOff==nil then ridingOff=me:GetAttribute("S1Offset") end
    local localMe=shuttleCF:PointToObjectSpace(myRoot.Position)
    local inCabin=(math.abs(localMe.X)<=6.5 and localMe.Y>=-1.0 and localMe.Y<=9.0 and math.abs(localMe.Z)<=14.5)
    local isRiding=(ridingOff~=nil)
    local nearestIdx,nearestDist=nil,8.5
    if (hasTicket or isRiding) and (inCabin or isRiding) then
     for _,sd in seatDefs do
      local d=vdist(localMe,sd.relPos)
      if d<=nearestDist then
       nearestDist=d nearestIdx=sd.idx
      end
     end
    end

    if nearGate then
     showHud=true
     hudText=string.format("Captain Milo: Buy a Line S1 ticket (%d Space Credits) — press [F] at the gate!",TICKET_PRICE)
     hudHex=amber
    elseif seatedIdx then
     activeSeatTarget=seatedIdx
     showHud=true
     if not isDocked then
      hudText=string.format("LINE S1  •  O2 100%%  •  ARRIVING IN %ds  •  [F / Space] Stand Up",math.max(1,math.ceil(etaArrive)))
      hudHex=ice
     else
      hudText="[F / Space] Stand Up"
      hudHex=ice
     end
    elseif not isDocked and (isRiding or inCabin) then
     if nearestIdx then
      activeSeatTarget=nearestIdx
      showHud=true
      hudText=string.format("LINE S1  •  ARRIVING IN %ds  •  [F] Sit Down",math.max(1,math.ceil(etaArrive)))
      hudHex="66e896"
     else
      showHud=true
      hudText=string.format("LINE S1  •  O2 100%%  •  ARRIVING IN %ds",math.max(1,math.ceil(etaArrive)))
      hudHex=ice
     end
    elseif hasTicket and isDocked and nearestIdx then
     activeSeatTarget=nearestIdx
     showHud=true
     hudText="[F] Sit Down (Line S1 • O2 100%)"
     hudHex="66e896"
    end
   end

   if pill.Visible~=showHud then pill.Visible=showHud end
   if showHud then
    if lastHudText~=hudText then lastHudText=hudText pillLbl.Text=hudText end
    if lastHudHex~=hudHex then
     lastHudHex=hudHex
     local hc=C(hudHex)
     pillLbl.TextColor3=hc
     pillStroke.Color=hc
    end
   end
  end)
 end)
end)

if workspace:GetAttribute("AsterMap") then return true end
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
