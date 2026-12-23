const fs=require("fs"),cp=require("child_process")
const read=p=>fs.readFileSync(p,"utf8").replace(/^\uFEFF/,"").replaceAll("\r","")
let pre=read("tools/check-flow.cjs").split("const pre=`")[1].split("`.replace")[0].replace('local V=vector.create','local function V(x,y,z)return vector.create(x or 0,y or 0,z or 0)end')
const translate=n=>read('Heights/'+n+'.lua').replace('require(game.ReplicatedStorage:WaitForChild("LineT1"))','route').replaceAll('(a-b).Magnitude','vector.magnitude(a-b)').replace('(localPos-seat.Position).Magnitude','vector.magnitude(localPos-seat.Position)').replace('(v-T.seat(n).Position).Magnitude','vector.magnitude(v-T.seat(n).Position)').replace('axis.Unit','vector.normalize(axis)').replace('root.CFrame.Rotation','CFrame.new()')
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
function methods:Clone()local a=Instance.new("Part") a.Position=self.Position return a end
function cf:PointToObjectSpace(v)return v-self.Position end
cf.__index=cf
local route=(function()
${translate('LineT1')}
end)()
local UDim={new=function()return {}end}
game.UserInputService={InputBegan=event()}
local line=(function()
${server}
end)()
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
local ok=(function()
${view}
end)()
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
 seats.OnServerEvent.callback(pl,i)
 assert(pl.h.Sit and pl.root.Anchored)
end
local free=people[9]
free.root.Position=route.point(0)+route.seat(1).Position
seats.OnServerEvent.callback(free,1)
assert(not free.h.Sit)
free.root.Position=V(-9,1603,-155)
for n=21,240 do step(n/10) end
assert(free.root.Anchored and not free.h.Sit)
assert(math.abs(free.root.Position.X+49)<.05)
assert(not people[10].root.Anchored)
seats.OnServerEvent.callback(people[1],1)
assert(not people[1].h.Sit and people[1].root.Anchored)
for n=241,330 do step(n/10) end
assert(not free.root.Anchored and math.abs(free.root.Position.Z+393)<.1)
assert(people[2].h.Sit)
free.root.Position=V(2,1603,-393)
for n=331,650 do step(n/10) end
assert(people[2].h.Sit and math.abs(people[2].root.Position.Z+164)<.1)
assert(free.root.Position.Z==-393)
seats.OnServerEvent.callback(people[2],2)
assert(not people[2].h.Sit and not people[2].root.Anchored)
print("Transit T1 OK: 8 seats, standing, manual exit, ride-through, route sync and dome")

`
fs.writeFileSync(file,program)
try{cp.execFileSync('tools/luau.exe',[file],{stdio:"inherit"})}finally{fs.unlinkSync(file)}
