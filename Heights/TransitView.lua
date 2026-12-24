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
