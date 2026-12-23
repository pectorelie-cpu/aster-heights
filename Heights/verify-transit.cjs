const fs=require("fs"),cp=require("child_process")
const read=p=>fs.readFileSync(p,"utf8").replace(/^\uFEFF/,"").replaceAll("\r","")
let pre=read("tools/check-flow.cjs").split("const pre=`")[1].split("`.replace")[0].replace('local V=vector.create','local function V(x,y,z)return vector.create(x or 0,y or 0,z or 0)end')
const translate=n=>read('Heights/'+n+'.lua').replace('require(game.ReplicatedStorage:WaitForChild("LineT1"))','route').replaceAll('(a-b).Magnitude','vector.magnitude(a-b)').replace('(localPos-seat.Position).Magnitude','vector.magnitude(localPos-seat.Position)').replace('(v-T.seat(n).Position).Magnitude','vector.magnitude(v-T.seat(n).Position)').replace('axis.Unit','vector.normalize(axis)').replaceAll('(p-last[2]).Magnitude','vector.magnitude(p-last[2])').replace('platform.Rotation:ToObjectSpace(root.CFrame.Rotation)','CFrame.new()')
const server=translate('Transit'),view=translate('TransitView')
const file='Heights/check-transit.tmp.luau'
const program=pre+`
local time=0
function workspace:GetServerTimeNow()return time end
cf.__add=function(a,b)return CFrame.new(a.Position+b)end
Color3.fromHex=function(c) assert(c:match("^%x+$") and #c==6) return c end
local render
game.RunService={Heartbeat=event(),BindToRenderStep=function(_,_,_,f)render=f end}
Enum.RenderPriority={Camera={Value=200}}
local NumberSequence,ColorSequence={new=function(v)return v end},{new=function(v)return v end}
function methods:PivotTo(c)
 self.cf=c
 if self.PrimaryPart then self.PrimaryPart.Position=c.Position self.PrimaryPart.CFrame=c end
end
function methods:Clone()
 local a=Instance.new(self.ClassName)
 a.Position=self.Position
 if self.PrimaryPart then a.PrimaryPart=Instance.new("Part",a) end
 return a
end
function cf:PointToObjectSpace(v)return v-self.Position end
function cf:Lerp(other,t)return CFrame.new(vector.lerp(self.Position,other.Position,t))end
cf.__index=cf
local route=(function()
${translate('LineT1')}
end)()
local UDim={new=function()return {}end}
game.UserInputService={InputBegan=event()}
workspace:SetAttribute("AsterMap",true)
local stationMap=Instance.new("Folder",workspace)
stationMap.Name="Map"
local network=Instance.new("Folder",stationMap)
network.Name="Aster T1"
local originCar=Instance.new("Model",network)
originCar.Name="Meridian" originCar.PrimaryPart=Instance.new("Part",originCar)
for i=1,5 do
 if i~=2 then Instance.new("Part",network).Name="Platform gate "..i end
 Instance.new("Part",network).Name="Route"..i
end
local line=(function()
${server}
end)()
for i=1,4 do
 local name=i==1 and "Meridian" or "Meridian "..i
 local body=line:FindFirstChild(name)
 assert(body and body.PrimaryPart,"missing "..name)
 local rest=body:GetAttribute("RestPivot")
 assert(rest~=nil,"missing RestPivot on "..name)
 local _,_,u=route.travel(0,i)
 local expected=route.trainFrame(u).Position+V(0,-.47,0)
 assert(vector.magnitude(rest.Position-body.PrimaryPart.CFrame.Position)<.001,"RestPivot mismatch with PrimaryPart.CFrame on "..name)
 assert(vector.magnitude(rest.Position-expected)<.001,"RestPivot mismatch with pose(0) on "..name)
end
local car=line:FindFirstChild("Meridian")
local seats=line:FindFirstChild("CabinSeat")
local people={}
game.Players.GetPlayers=function()return people end
for i=1,10 do
 local c=Instance.new("Model",workspace)
 local h=Instance.new("Humanoid",c) h.Health=100 h.AutoRotate=true h.Sit=false
 local root=Instance.new("HumanoidRootPart",c)
 root.Position=V(2,1603,-155)
 people[i]={Character=c,root=root,h=h,WaitForChild=function()return Instance.new("Folder")end}
end
game.Players.LocalPlayer=people[1]
workspace.CurrentCamera={}
assert(line.attrs.Trains==4 and line:FindFirstChild("Meridian 4"))
assert(line:FindFirstChild("Platform gate 2"))
local moving=line:FindFirstChild("T1 moving parts")
assert(moving:FindFirstChild("Commuter 9 1"))
local count=#moving.children
local ok=(function()
${view}
end)()
assert(#moving.children==count)
local function step(t)
 time=t
 game.RunService.Heartbeat.callback()
 local rider=people[1]
 local pos=rider.root.CFrame.Position
 render()
 assert(vector.magnitude(pos-rider.root.CFrame.Position)<.001)
 for _,p in people do if p.root.Anchored then p.root.Position=p.root.CFrame.Position end end
end
step(0)
step(2)
for i=1,8 do
 local pl=people[i]
 pl.root.Position=route.point(0)+route.seat(i).Position
 seats.OnServerEvent.callback(pl,i,1)
 assert(pl.h.Sit and pl.root.Anchored)
end
local free=people[9]
free.root.Position=route.point(0)+route.seat(1).Position
seats.OnServerEvent.callback(free,1,1)
assert(not free.h.Sit)
free.root.Position=V(-9,1603,-155)
local remote=people[10]
remote.root.Position=route.point(1)+route.seat(1).Position
seats.OnServerEvent.callback(remote,1,4)
assert(not remote.h.Sit)
seats.OnServerEvent.callback(remote,1,2)
assert(remote.h.Sit and remote.root.Anchored)
assert(remote.Character.attrs.TransitTrain==2)
for n=21,135 do step(n/10) end
assert(free.root.Anchored and not free.h.Sit)
assert(math.abs(free.root.Position.X+49)<.05)
assert(math.abs(remote.root.Position.Z+271)<.1)
seats.OnServerEvent.callback(people[1],1,1)
assert(not people[1].h.Sit and people[1].root.Anchored)
for n=136,190 do step(n/10) end
assert(not free.root.Anchored and math.abs(free.root.Position.Z+393)<.1)
assert(people[2].h.Sit)
free.root.Position=V(2,1603,-393)
for n=191,910 do
 step(n/10)
 if n%180==0 then
  local index=(n/180)%5
  assert(vector.magnitude(people[2].root.Position-route.point(index)-route.seat(2).Position)<.1)
 end
end
assert(people[2].h.Sit and math.abs(people[2].root.Position.Z+164)<.1)
assert(free.root.Position.Z==-393)
seats.OnServerEvent.callback(people[2],2,1)
assert(not people[2].h.Sit and not people[2].root.Anchored)
for i=0,900 do
 local positions={}
 for train=1,4 do
  local _,_,u=route.travel(i/10,train)
  local p=route.point(u)
  for _,q in positions do assert(vector.magnitude(p-q)>45,"trains too close") end
  table.insert(positions,p)
 end
end
for i=0,1800 do
 local t=i/10
 local seen={}
 for train=1,4 do
  local j,s,u=route.travel(t,train)
  if s<route.dwell then
   assert(not seen[j])
   seen[j]=true
   assert(math.abs(route.arrival(t,j)-s)<.001)
  end
 end
end
local movingSnap={}
for _,p in moving:GetChildren() do movingSnap[p]=p.CFrame.Position end
local function checkServerTick(tickTime)
 time=tickTime
 game.RunService.Heartbeat.callback()
 for i=1,4 do
  local _,_,u=route.travel(time,i)
  local body=line:FindFirstChild(i==1 and "Meridian" or "Meridian "..i)
  assert(vector.magnitude(body.PrimaryPart.CFrame.Position-route.trainFrame(u).Position-V(0,-.47,0))<.001,"server train "..i.." PrimaryPart.CFrame mismatch at t="..tickTime)
 end
 for p,pos in movingSnap do
  assert(p.CFrame.Position==pos,"serverTick moved T1 moving part at t="..tickTime..": "..tostring(p.Name))
 end
end
checkServerTick(95)
local beforeTrain1=line:FindFirstChild("Meridian").PrimaryPart.CFrame.Position
checkServerTick(103)
assert(vector.magnitude(line:FindFirstChild("Meridian").PrimaryPart.CFrame.Position-beforeTrain1)>.1,"server train 1 did not advance between t=95 and t=103")
print("T1: 4 server trains, RestPivot stamped at t=0, 5 stops, 90s circuit, 32 independent seats, manual exit, replicated NPCs, serverTick proxy-only, gate repair and spacing OK")
`
fs.writeFileSync(file,program)
try{cp.execFileSync('tools/luau.exe',[file],{stdio:"inherit"})}finally{fs.unlinkSync(file)}
