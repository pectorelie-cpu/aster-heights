-- Interactive 3:4 glass terminals. SurfaceGui belongs to PlayerGui for pointer input.
local player=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local context=game:GetService("ContextActionService")
local prompts=game:GetService("ProximityPromptService")
local C,F=Color3.fromHex,CFrame.new
local ivory,ice,gold,ink="f5eddf","84f5ed","ffb971","0b151f"
local function tile(parent,x,y,w,h,txt,size,col,bg,click)
 local item=Instance.new(click and "TextButton" or "TextLabel")
 item.Size=UDim2.fromOffset(w,h) item.Position=UDim2.fromOffset(x,y)
 item.Font=Enum.Font.GothamBold item.TextSize=size item.TextColor3=C(col)
 item.Text=txt item.BorderSizePixel=0 item.BackgroundTransparency=bg and 0 or 1
 if bg then
  item.BackgroundColor3=C(bg)
  if w<580 and h>20 then Instance.new("UICorner",item).CornerRadius=UDim.new(0,10) end
 end
 if click then
  item.Activated:Connect(click)
  local st=Instance.new("UIStroke",item) st.Color=C(ice) st.Thickness=2 st.Transparency=.4
  item.MouseEnter:Connect(function() item.BackgroundColor3=C("284c59") st.Transparency=0 end)
  item.MouseLeave:Connect(function() item.BackgroundColor3=C(bg) st.Transparency=.4 end)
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
 local screen=tile(g,0,0,600,800,"",12,ice,ink)
 tile(screen,32,28,536,42,"A S T E R     /     "..(part:GetAttribute("Dock") or (lift and "EAST LIFT" or "HOSPITALITY")),25,gold)
 tile(screen,32,87,536,3,"",12,ice,"3b6069")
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
   local digits=tile(s,15,158,570,222,"",172,ice)
   tile(s,20,111,560,64,"CAR LOCATION",32,ivory)
   local bars={}
   for i=1,roof do
    bars[i]=tile(s,38+(i-1)*524/roof,406,524/roof-5,17,"",10,ice,"314455")
   end
   local function update()
    local level=shaft:GetAttribute("Floor") or 1
    digits.Text=string.format("%02d",level)
    for i,b in bars do b.BackgroundColor3=C(i==level and ice or "314455") end
   end
   update() shaft:GetAttributeChangedSignal("Floor"):Connect(update)
   tile(s,44,508,512,138,"F    /    CALL",58,gold,"1d3742")
   tile(s,44,681,512,77,string.format("LANDING     %02d",landing),35,ivory)
   return
  end
  if part:GetAttribute("Dock") then
   for i=0,2 do
    local x=180+i*43
    local y=163+i*46
    local diamond=tile(s,x,y,240,240,"",1,ice,i==0 and gold or i==1 and ink or ice)
    diamond.Rotation=45
   end
   tile(s,25,554,550,90,part:GetAttribute("Dock"),53,ivory)
   tile(s,42,678,516,76,"ACCESS    /    F",35,ice,"203943") return
  end
  tile(s,30,204,540,100,lift and "ELEVATOR" or "SUITE",52,ivory)
  tile(s,30,302,540,160,lift and "↑   ↓" or part.Name:match("%d+$"),110,ice)
  tile(s,50,611,500,91,lift and "F   /   SELECT FLOOR" or "F   /   ROOM CONTROLS",32,gold,"1d3742")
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
   tile(s,26,125,548,85,string.format("LANDING   %02d",n),40,ivory)
   local count=tile(s,40,229,520,173,"",94,ice)
   local function refresh() count.Text=string.format("CAR   %02d",part.Parent:GetAttribute("Floor") or 1) end
   refresh()
   local link=part.Parent:GetAttributeChangedSignal("Floor"):Connect(refresh)
   g.Destroying:Connect(function()link:Disconnect()end)
   tile(s,35,464,530,151,"CALL ELEVATOR",44,gold,"243e47",function()
    signal:FireServer("Call",n)
    tablet.close(false)
   end)
  elseif key=="Commerce" then
   local remote=game.ReplicatedStorage:WaitForChild("RegisterCitizen")
   local funds=tile(s,18,103,564,60,"",24,ice)
   local status=tile(s,18,618,564,58,"",20,gold)
   local function refresh()
    funds.Text=string.format("WALLET  %d SC     /     BANK  %d SC",player:GetAttribute("Credits") or 0,player:GetAttribute("Bank") or 0)
   end
   refresh()
   local message=remote.OnClientEvent:Connect(function(msg)status.Text=msg end)
   local attr=player.AttributeChanged:Connect(refresh)
   g.Destroying:Connect(function()message:Disconnect() attr:Disconnect()end)
   if part.Name=="BankTerminal" then
    for j,action in {"Deposit","Withdraw"} do
     tile(s,32+(j-1)*277,167,259,50,action,29,gold)
     for i,amount in {10,100,1000,"All"} do
      tile(s,32+(j-1)*277,224+(i-1)*96,259,80,tostring(amount).." SC",29,ivory,"233b47",function()remote:FireServer(action,amount)end)
     end
    end
   else
    for i,item in require(game.ReplicatedStorage.Origins).products do
     tile(s,32,165+(i-1)*75,536,65,item[1].."     /     "..item[2].." SC",26,ivory,"233b47",function()remote:FireServer("Buy",i)end)
    end
   end
   status.Text=player:GetAttribute("RegistryOnline") and "Account linked" or "Offline    /    session only"
  elseif dock then
   shipyard.panel(s,part,tile,tablet,signal)
  else
  tile(s,20,104,560,72,lift and string.format("Level %02d    /    Suite %s",data,number) or "Suite "..number,39,ivory)
  if lift then
   local scroll=Instance.new("ScrollingFrame",s)
   scroll.Size=UDim2.fromOffset(550,479) scroll.Position=UDim2.fromOffset(30,188)
   scroll.CanvasSize=UDim2.fromOffset(0,roof*80) scroll.ScrollBarThickness=6
   scroll.BackgroundTransparency=1 scroll.BorderSizePixel=0
   for i=1,roof do
    local n=roof+1-i
    local title=n==roof and "Rooftop party" or n==1 and "Lobby & coffee" or "Suites "..n.."01 – "..n.."05"
    tile(scroll,0,(i-1)*80,533,71,string.format("%02d     %s",n,title),31,n==data and gold or ivory,n==data and "354854" or "203943",function()pick(n)end)
   end
   scroll.CanvasPosition=Vector2.new(0,math.max(0,roof-data-2)*80)
  else
   for i,control in {{"Shaded","PRIVACY SHADES","Open","Closed"},{"Reading","READING LIGHT","Off","On"}} do
    local name=control[1]
    local y=201+(i-1)*226
    tile(s,32,y,536,58,control[2],28,ice)
    local opts={}
    for j=1,2 do
     local value=j==2
     opts[j]=tile(s,32+(j-1)*274,y+68,262,94,control[2+j],35,ivory,"203943",function()
      if session==state and not state.closing then
       signal:FireServer("Room",name,value)
       life.sound(i==1 and "Cloth" or "Cup")
      end
     end)
    end
    local function refresh()
     for j,item in opts do
      local chosen=part:GetAttribute(name)==(j==2)
      item.TextColor3=C(chosen and gold or ivory)
      item.Text=(chosen and "●  " or "")..control[2+j]
     end
    end
    refresh()
    local link=part:GetAttributeChangedSignal(name):Connect(refresh)
    g.Destroying:Connect(function()link:Disconnect()end)
   end
  end
  end
  tile(s,32,695,536,76,"Close      /      X",28,gold,"26333b",function()tablet.close(false)end)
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
