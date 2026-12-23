-- Interactive 3:4 glass terminals. SurfaceGui belongs to PlayerGui for pointer input.
local player=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local context=game:GetService("ContextActionService")
local prompts=game:GetService("ProximityPromptService")
local C,F=Color3.fromHex,CFrame.new
local ivory,ice,gold,ink,glass,hover="f5eddf","84f5ed","ffb971","060d14","0b1822","10202e"
local function accent(parent,x,y,w,h,col,alpha)
 local bar=Instance.new("Frame")
 bar.Position=UDim2.fromOffset(x,y) bar.Size=UDim2.fromOffset(w,h)
 bar.BorderSizePixel=0 bar.BackgroundColor3=C(col) bar.BackgroundTransparency=alpha or .18
 bar.Parent=parent
 return bar
end
local function stroke(item,col,alpha)
 local st=Instance.new("UIStroke",item)
 st.Color=C(col) st.Thickness=1 st.Transparency=alpha or .72
 st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 return st
end
local function tile(parent,x,y,w,h,txt,size,col,bg,click,alpha,font,radius)
 local item=Instance.new(click and "TextButton" or "TextLabel")
 item.Size=UDim2.fromOffset(w,h) item.Position=UDim2.fromOffset(x,y)
 item.Font=font or (click and Enum.Font.GothamBold or Enum.Font.GothamMedium)
 item.TextSize=size item.TextColor3=C(col)
 item.Text=txt item.BorderSizePixel=0
 local baseAlpha=bg and (alpha or .34) or 1
 item.BackgroundTransparency=baseAlpha
 if bg then
  item.BackgroundColor3=C(bg)
  local r=radius~=nil and radius or (w<580 and h>20 and 2 or 0)
  if r>0 then Instance.new("UICorner",item).CornerRadius=UDim.new(0,r) end
 end
 if click then
  item.AutoButtonColor=false
  item.Activated:Connect(click)
  local baseBg=bg and C(bg)
  local st=stroke(item,ice,.72)
  item.MouseEnter:Connect(function()
   if bg then item.BackgroundColor3=C(hover) item.BackgroundTransparency=.18 end
   st.Transparency=.42
  end)
  item.MouseLeave:Connect(function()
   if bg then item.BackgroundColor3=baseBg item.BackgroundTransparency=baseAlpha end
   st.Transparency=.72
  end)
 end
 item.Parent=parent
 return item
end
local function surface(part,lift,active)
 local g=Instance.new("SurfaceGui") g.ResetOnSpawn=false
 g.Name="Aster terminal" g.Adornee=part
 g.Face=lift and Enum.NormalId.Left or Enum.NormalId.Back
 g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 g.CanvasSize=Vector2.new(600,800) g.LightInfluence=0
 g.Active=active g.MaxDistance=active and 65 or 180 g.ZOffset=.025
 g.Parent=player.PlayerGui
 local screen=tile(g,1,1,598,798,"",12,ice,ink,nil,.28,nil,4)
 stroke(screen,ice,.72)
 accent(screen,2,0,594,2,ice,.24)
 tile(screen,32,28,536,42,"A S T E R     /     "..(part:GetAttribute("Dock") or (lift and "EAST LIFT" or "HOSPITALITY")),21,gold,nil,nil,nil,Enum.Font.GothamMedium)
 accent(screen,32,87,536,1,ice,.70)
 return g,screen
end
return function(signal,life,freeze,canResume)
 local tablet={}
 local shipyard
 task.spawn(function()
  local ok,err=pcall(function()
   local module=game.ReplicatedStorage:WaitForChild("AsterShipyard",15)
   assert(module,"AsterShipyard did not replicate")
   local api=require(module)
   api.init(signal,freeze,canResume)
   shipyard=api
  end)
  if not ok then warn("Shipyard unavailable",err) end
 end)
 local session
 local roof=(workspace:GetAttribute("SuiteLevels") or 5)+1
 local idle={}
 local function mount(part,lift)
  if idle[part] then return end
  local g,s=surface(part,lift,false)
  idle[part]=g
  local landing=part:GetAttribute("Landing")
  if landing then
   local shaft=part.Parent
   local digits=tile(s,15,158,570,222,"",172,ice,nil,nil,nil,Enum.Font.GothamBold)
   local locLabel=tile(s,20,111,560,64,"CAR LOCATION",24,ivory,nil,nil,nil,Enum.Font.GothamMedium)
   locLabel.TextTransparency=.16
   local bars={}
   for i=1,roof do
    bars[i]=tile(s,38+(i-1)*524/roof,412,524/roof-6,5,"",10,ice,"274152",nil,.60,nil,0)
   end
   local function update()
    local level=shaft:GetAttribute("Floor") or 1
    digits.Text=string.format("%02d",level)
    for i,b in bars do
     local active=i==level
     b.BackgroundColor3=C(active and ice or "274152")
     b.BackgroundTransparency=active and .08 or .60
    end
   end
   update() shaft:GetAttributeChangedSignal("Floor"):Connect(update)
   local callCard=tile(s,44,508,512,138,"F    /    CALL",48,gold,glass,nil,.32,Enum.Font.GothamBold,2)
   stroke(callCard,gold,.72)
   accent(callCard,0,2,2,134,gold,.14)
   local landLabel=tile(s,44,681,512,77,string.format("LANDING     %02d",landing),28,ivory,nil,nil,nil,Enum.Font.GothamMedium)
   landLabel.TextTransparency=.12
   return
  end
  if part:GetAttribute("Dock") then
   for i=0,2 do
    local sz=240-i*54
    local diamond=tile(s,300-sz/2,322-sz/2,sz,sz,"",1,ice,i==0 and glass or i==1 and ink or glass,nil,i==0 and .55 or i==1 and .72 or .42,nil,0)
    stroke(diamond,i==0 and gold or ice,i==0 and .35 or i==1 and .62 or .48)
    diamond.Rotation=45
   end
   tile(s,25,554,550,90,part:GetAttribute("Dock"),50,ivory,nil,nil,nil,Enum.Font.GothamBold)
   local access=tile(s,42,678,516,76,"ACCESS    /    F",30,ice,glass,nil,.34,Enum.Font.GothamBold,2)
   stroke(access,ice,.72)
   accent(access,0,2,2,72,ice,.20)
   return
  end
  local kind=tile(s,30,204,540,100,lift and "ELEVATOR" or "SUITE",42,ivory,nil,nil,nil,Enum.Font.GothamMedium)
  kind.TextTransparency=.14
  tile(s,30,302,540,160,lift and "↑   ↓" or part.Name:match("%d+$"),110,ice,nil,nil,nil,Enum.Font.GothamBold)
  local promptCard=tile(s,50,611,500,91,lift and "F   /   SELECT FLOOR" or "F   /   ROOM CONTROLS",28,gold,glass,nil,.32,Enum.Font.GothamBold,2)
  stroke(promptCard,gold,.72)
  accent(promptCard,0,2,2,87,gold,.14)
 end
 task.spawn(function()
  local car=(workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("East elevator"):WaitForChild("Glass car")
  mount(car:WaitForChild("AsterLiftPad"),true)
  local function check(p) if p.Name=="Call terminal" then mount(p,true) end end
  car.Parent.ChildAdded:Connect(check)
  for _,p in car.Parent:GetChildren() do check(p) end
 end)
 task.spawn(function()
  local hotel=(workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Aster Hotel")
  local function check(p)
   if p.Name:match("^Suite terminal ") then mount(p,false) end
  end
  hotel.DescendantAdded:Connect(function(p) task.defer(check,p) end)
  for _,p in hotel:GetDescendants() do check(p) end
 end)
 task.spawn(function()
  local bays=(workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Dry docks")
  local function check(p) if p.Name=="DockPanel" then mount(p,false) end end
  bays.DescendantAdded:Connect(check) for _,p in bays:GetDescendants() do check(p) end
 end)
 task.spawn(function()
  local map=workspace:FindFirstChild("Map")
  local district=map and map:WaitForChild("Exchange",15)
  if district then for _,a in district:GetDescendants() do
   if a:GetAttribute("Commerce") then mount(a,false) end
  end end
 end)
 function tablet.active() return session~=nil end
 function tablet.close(immediate)
  local s=session
  if not s then return end
  if not immediate then s.closing=true return end
  session=nil run:UnbindFromRenderStep("AsterTerminal")
  s.gui:Destroy() idle[s.part].Enabled=true
  context:UnbindAction("AsterTerminal")
  local cam=workspace.CurrentCamera
  cam.CFrame=s.start cam.Focus=s.focus cam.FieldOfView=s.fov
  cam.CameraType=s.kind player.CameraMode=s.mode
  input.MouseIconEnabled=s.icon input.MouseBehavior=s.behavior
  prompts.Enabled=canResume()
 end
 local function pick(n)
  if not session or session.closing or not session.lift or n>roof then return end
  signal:FireServer("Lift",n) tablet.close(false)
 end
 function tablet.key(k)
  if k==Enum.KeyCode.X or k==Enum.KeyCode.ButtonB then tablet.close(false) return end
  local n=table.find({"One","Two","Three","Four","Five","Six","Seven","Eight","Nine"},k.Name)
  if n then pick(n) end
 end
 function tablet.open(key,data)
  if session then return end
  local landing=key=="Call"
  local lift=key=="Floors"
  local dock=key=="Bays"
  if dock and not shipyard then return end
  local part=lift and workspace:FindFirstChild("AsterLiftPad",true) or data
  if typeof(part)~="Instance" or not part:IsA("BasePart") then return end
  mount(part,lift or landing)
  local cam=workspace.CurrentCamera
  local g,s=surface(part,lift or landing,true)
  local state={part=part,gui=g,lift=lift,start=cam.CFrame,focus=cam.Focus,fov=cam.FieldOfView,
   kind=cam.CameraType,mode=player.CameraMode,icon=input.MouseIconEnabled,behavior=input.MouseBehavior,t=0}
  session=state
  idle[part].Enabled=false
  local number=player:GetAttribute("Suite") or "—"
  if landing then
   local n=part:GetAttribute("Landing")
   tile(s,26,125,548,85,string.format("LANDING   %02d",n),34,ivory,nil,nil,nil,Enum.Font.GothamMedium)
   local count=tile(s,40,229,520,173,"",90,ice,nil,nil,nil,Enum.Font.GothamBold)
   local function refresh() count.Text=string.format("CAR   %02d",part.Parent:GetAttribute("Floor") or 1) end
   refresh()
   local link=part.Parent:GetAttributeChangedSignal("Floor"):Connect(refresh)
   g.Destroying:Connect(function()link:Disconnect()end)
   local callBtn=tile(s,35,464,530,151,"CALL ELEVATOR",38,gold,glass,function()
    signal:FireServer("Call",n)
    tablet.close(false)
   end,.28,Enum.Font.GothamBold,2)
   local st=callBtn:FindFirstChildOfClass("UIStroke") if st then st.Color=C(gold) end
   accent(callBtn,0,2,2,147,gold,.10)
  elseif key=="Commerce" then
   local remote=game.ReplicatedStorage:WaitForChild("RegisterCitizen")
   local funds=tile(s,18,103,564,60,"",22,ice,nil,nil,nil,Enum.Font.GothamBold)
   local status=tile(s,18,618,564,58,"",18,gold,nil,nil,nil,Enum.Font.GothamMedium)
   status.TextTransparency=.12
   local function refresh()
    funds.Text=string.format("WALLET  %d SC     /     BANK  %d SC",player:GetAttribute("Credits") or 0,player:GetAttribute("Bank") or 0)
   end
   refresh()
   local message=remote.OnClientEvent:Connect(function(msg)status.Text=msg end)
   local attr=player.AttributeChanged:Connect(refresh)
   g.Destroying:Connect(function()message:Disconnect() attr:Disconnect()end)
   if part.Name=="BankTerminal" then
    for j,action in {"Deposit","Withdraw"} do
     local bx=32+(j-1)*277
     tile(s,bx,167,259,46,action,24,gold,nil,nil,nil,Enum.Font.GothamMedium)
     accent(s,bx,215,259,1,gold,.70)
     for i,amount in {10,100,1000,"All"} do
      local btn=tile(s,bx,224+(i-1)*96,259,80,tostring(amount).." SC",26,ivory,glass,function()remote:FireServer(action,amount)end,.34,Enum.Font.GothamBold,2)
      accent(btn,0,2,2,76,j==1 and ice or gold,.36)
     end
    end
   else
    for i,item in require(game.ReplicatedStorage.Origins).products do
     local btn=tile(s,32,165+(i-1)*75,536,65,item[1].."     /     "..item[2].." SC",23,ivory,glass,function()remote:FireServer("Buy",i)end,.34,Enum.Font.GothamMedium,2)
     accent(btn,0,2,2,61,ice,.40)
    end
   end
   status.Text=player:GetAttribute("RegistryOnline") and "Account linked" or "Offline    /    session only"
  elseif dock then
   shipyard.panel(s,part,tile,tablet,signal)
  else
  tile(s,20,104,560,72,lift and string.format("Level %02d    /    Suite %s",data,number) or "Suite "..number,33,ivory,nil,nil,nil,Enum.Font.GothamBold)
  if lift then
   local scroll=Instance.new("ScrollingFrame",s)
   scroll.Size=UDim2.fromOffset(550,479) scroll.Position=UDim2.fromOffset(30,188)
   scroll.CanvasSize=UDim2.fromOffset(0,roof*80) scroll.ScrollBarThickness=3
   scroll.ScrollBarImageColor3=C(ice) scroll.ScrollBarImageTransparency=.45
   scroll.BackgroundTransparency=1 scroll.BorderSizePixel=0
   for i=1,roof do
    local n=roof+1-i
    local current=n==data
    local title=n==roof and "Rooftop party" or n==1 and "Lobby & coffee" or "Suites "..n.."01 – "..n.."05"
    local row=tile(scroll,0,(i-1)*80,533,71,string.format("%02d     %s",n,title),27,current and gold or ivory,current and hover or glass,function()pick(n)end,current and .22 or .36,current and Enum.Font.GothamBold or Enum.Font.GothamMedium,2)
    if current then
     local st=row:FindFirstChildOfClass("UIStroke") if st then st.Color=C(gold) end
     accent(row,0,2,2,67,gold,.10)
    end
   end
   scroll.CanvasPosition=Vector2.new(0,math.max(0,roof-data-2)*80)
  else
   for i,control in {{"Shaded","PRIVACY SHADES","Open","Closed"},{"Reading","READING LIGHT","Off","On"}} do
    local name=control[1]
    local y=201+(i-1)*226
    tile(s,32,y,536,52,control[2],22,ice,nil,nil,nil,Enum.Font.GothamMedium)
    accent(s,32,y+54,536,1,ice,.72)
    local opts,ticks={},{}
    for j=1,2 do
     local value=j==2
     opts[j]=tile(s,32+(j-1)*274,y+68,262,94,control[2+j],30,ivory,glass,function()
      if session==state and not state.closing then
       signal:FireServer("Room",name,value)
       life.sound(i==1 and "Cloth" or "Cup")
      end
     end,.34,Enum.Font.GothamBold,2)
     ticks[j]=accent(opts[j],0,2,2,90,ice,.72)
    end
    local function refresh()
     for j,item in opts do
      local chosen=part:GetAttribute(name)==(j==2)
      item.TextColor3=C(chosen and gold or ivory)
      item.Text=(chosen and "●  " or "")..control[2+j]
      local st=item:FindFirstChildOfClass("UIStroke")
      if st then st.Color=C(chosen and gold or ice) end
      ticks[j].BackgroundColor3=C(chosen and gold or ice)
      ticks[j].BackgroundTransparency=chosen and .08 or .72
     end
    end
    refresh()
    local link=part:GetAttributeChangedSignal(name):Connect(refresh)
    g.Destroying:Connect(function()link:Disconnect()end)
   end
  end
  end
  local closeBtn=tile(s,32,695,536,76,"Close      /      X",24,gold,glass,function()tablet.close(false)end,.32,Enum.Font.GothamBold,2)
  local closeStroke=closeBtn:FindFirstChildOfClass("UIStroke") if closeStroke then closeStroke.Color=C(gold) end
  accent(closeBtn,0,2,2,72,gold,.18)
  prompts.Enabled=false freeze("AsterTerminal")
  cam.CameraType=Enum.CameraType.Scriptable player.CameraMode=Enum.CameraMode.Classic
  input.MouseIconEnabled=true
  run:BindToRenderStep("AsterTerminal",Enum.RenderPriority.Camera.Value+45,function(dt)
   local root=player.Character and player.Character.PrimaryPart
   if not part.Parent or not root or (root.Position-part.Position).Magnitude>11 then tablet.close(true) return end
   state.t=math.clamp(state.t+dt*(state.closing and -4.4 or 2.8),0,1)
   if state.closing and state.t==0 then tablet.close(true) return end
   local t=state.t^2*(3-2*state.t)
   local normal=(landing or lift) and -part.CFrame.RightVector or -part.CFrame.LookVector
   local center=part.Position+normal*((landing or lift) and part.Size.X or part.Size.Z)*.5
   local aspect=cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y)
   local d=part.Size.Y*.62/math.tan(math.rad(24))*math.max(1,.75/math.max(.3,aspect))
   cam.CFrame=state.start:Lerp(F(center+normal*d,center),t)
   cam.Focus=F(center) cam.FieldOfView=state.fov+(48-state.fov)*t
   input.MouseBehavior=Enum.MouseBehavior.Default
   g.AlwaysOnTop=t>.97
  end)
 end
 return tablet
end
