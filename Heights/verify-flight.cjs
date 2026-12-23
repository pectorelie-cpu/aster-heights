const fs=require('fs'),cp=require('child_process')
const pre=fs.readFileSync('tools/check-flow.cjs','utf8').split("const pre=`")[1].split("`.replace")[0].replace('local V=vector.create','local function V(x,y,z)return vector.create(x or 0,y or 0,z or 0)end')
const src=fs.readFileSync('Heights/Sortie.lua','utf8').replace(/^\uFEFF/,'')
.replaceAll('dir.Magnitude','vector.magnitude(dir)').replace('dir.Unit','vector.normalize(dir)')
.replace('(cell(a)-cell(b.blocks[j])).Magnitude','vector.magnitude(cell(a)-cell(b.blocks[j]))')
.replace('(root.Position-origin).Magnitude','vector.magnitude(root.Position-origin)')
.replace('origin:Lerp(','vector.lerp(origin,').replaceAll('travel.Magnitude','vector.magnitude(travel)').replaceAll('vel.Magnitude','vector.magnitude(vel)').replace('vel.Unit','vector.normalize(vel)').replace('cf.Position.Magnitude','vector.magnitude(cf.Position)').replace('travel.Magnitude','vector.magnitude(travel)').replaceAll('vel:Dot(','vector.dot(vel,').replace('typeof(dir)~="Vector3"','typeof(dir)~="vector"')
let file='Heights/flight.tmp.luau'
fs.writeFileSync(file,pre+`
local script={Parent={Airframe=(function()
${fs.readFileSync('Heights/Airframe.lua','utf8').replace(/^\uFEFF/,'')}
end)()}}
local function require(m)return m end
local RaycastParams={new=function()return {}end}
cf.__add=function(a,b)return CFrame.new(a.Position+b)end
cf.__index={LookVector=V(0,0,-1),Lerp=function(a,b,t)return a end}
CFrame.lookAt=CFrame.new
function methods:IsA(n)return self.ClassName==n end
function methods:GetDescendants()return self.children end
local warn=error
local clock=0
local os={clock=function()return clock end}
local pl=Instance.new("Player",workspace)
local char=Instance.new("Model",workspace)
pl.Character=char char.Humanoid={Health=100}
local root=Instance.new("Part",char)
char.PrimaryPart=root root.Position=V(0,1534,-521)
local b={owner=pl,seat={Parent=true,Occupant=char.Humanoid},build=Instance.new("Model",workspace),shield={}}
local signal=Instance.new("RemoteEvent")
local crash=false local previous=0 local coast=false local damaged=false
function signal:FireClient(_,_,_,state)
 if state[6]=="STRANDED" then damaged=true end
 if clock>4 and clock<5 then
  assert(state[2].Z< -120)
  if previous~=0 then assert(math.abs(previous-state[2].Z)<.01) coast=true end
  previous=state[2].Z
 end
end
game.RunService={Heartbeat={Wait=function()
 clock+=.025
 local remote=game.ReplicatedStorage.children[1]
 remote.OnServerEvent.callback(pl,V(0,0,-1),clock<3.7,clock>7)
 assert(clock<9)
 return .025
end}}
function workspace:Blockcast(cf,size,travel,filter)
 if crash and clock>5 and travel.Z<0 then return {Distance=.2,Normal=V(0,0,1)} end
end
local fly=(function()
${src}
end)()
local function test() fly(pl,b,0,signal,function(_,msg)pl.last=msg end)end
b.blocks={{0,0,0,2}} test() assert(pl.last:find('gyro'))
b.blocks={{0,0,0,2},{0,0,3,3},{0,0,1,4}} test() assert(pl.last:find('Connect'))
b.blocks[2][3]=2 test()
assert(pl.attrs.Credits==15 and coast and not root.Anchored and not char.attrs.Flying)
clock=0 previous=0 crash=true test()
assert(damaged and #b.blocks==2 and pl.attrs.Credits==15 and not root.Anchored)
print("Flight: incomplete, disconnected, launch, thrust, inertia, reward, simulated collision, cockpit loss and recovery passed")
`)
try{cp.execFileSync('tools/luau.exe',[file],{stdio:'inherit'})}finally{fs.unlinkSync(file)}
