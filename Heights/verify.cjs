// Luau headless tests. Substitute minimal scene objects and virtual time for the Roblox engine.
const fs=require("fs"),cp=require("child_process")
const read=p=>fs.readFileSync(p,'utf8').replace(/^\uFEFF/,'').replaceAll('\r','')
const src=n=>read('Heights/'+n+'.lua').replace(/seg\.Magnitude/g,'vector.magnitude(seg)').replace(/\(a-b\)\.Magnitude/g,'vector.magnitude(a-b)').replace(/\(root.Position-p.Position\)\.Magnitude/g,'vector.magnitude(root.Position-p.Position)').replace(/\(root.Position-a.Position\)\.Magnitude/g,'vector.magnitude(root.Position-a.Position)')
let pre=read('tools/check-flow.cjs').split("const pre=`")[1].split("`.replace")[0].replace('local V=vector.create','local function V(x,y,z)return vector.create(x or 0,y or 0,z or 0)end')
pre+=`
CFrame.lookAt=CFrame.new
function workspace:GetServerTimeNow()return 100 end
cf.__add=function(a,b)return CFrame.new(a.Position+b)end
local population={}
game.Players.GetPlayers=function()return population end
game.RunService={Heartbeat={Wait=function()return .05 end}}
task.spawn=function(f) coroutine.resume(coroutine.create(f)) end
local scheduler
task.spawn=function(f) scheduler=f end
local ticks=0
task.wait=function(seconds)
 if seconds==.18 and ticks>0 then ticks-=1 return true end
 return false
end
`
pre=pre.replace('fromHex=function(a)return a end','fromHex=function(a) assert(type(a)==\x22string\x22 and #a==6 and string.match(a,\x22^%x+$\x22),\x22bad hex: \x22..tostring(a)) return a end'); const wake=src('Awakening').replaceAll('(a-b).Magnitude','vector.magnitude(a-b)').replace('(wrist-elbow).Magnitude','vector.magnitude(wrist-elbow)').replace('eye:Lerp(', 'vector.lerp(eye,').replaceAll('palm:Lerp(','vector.lerp(palm,').replaceAll('os.clock()', 'clock')
const script=pre+`
local function loadHotel()
${src('Hotel')}
end
local H=loadHotel()
local district=(function()
${src('District')}
end)()
local seen={}
for i=1,25 do
 local p={attrs={},SetAttribute=methods.SetAttribute}
 local r=H.assign(p)
 assert(not seen[r.number] and r.level>=0 and r.level<5)
 assert(r==H.assign(p))
 seen[r.number]=p
 assert(math.abs(r.cf.Position.X-p.attrs.Berth.X-5.8)<.001)
 assert(r.pad==p.RespawnLocation)
 table.insert(population,p)
end
assert(population[1].attrs.Suite=="303")
local first=population[1]
H.release(first)
assert(H.assign(first).number=="303")
print("25 unique guest suites allocated and reused")
function methods:GetDescendants()
 local out={}
 for _,v in self.children do
  table.insert(out,v)
  for _,sub in v:GetDescendants() do table.insert(out,sub) end
 end
 return out
end
local shallow=methods.FindFirstChild
function methods:FindFirstChild(name,recursive)
 if not recursive then return shallow(self,name) end
 for _,v in self:GetDescendants() do if v.Name==name then return v end end
end
local area=Instance.new("Folder",workspace) area.Name="Map"
local campus=workspace:FindFirstChild("Aster Hotel")
table.insert(area.children,campus)
local mattress=campus:FindFirstChild("Suite 303",true):FindFirstChild("Mattress")
mattress.Position=V(4,1622,21)
local count=#campus:GetDescendants()
local placed=loadHotel()
local guest={attrs={},SetAttribute=methods.SetAttribute}
assert(placed.assign(guest).bed==mattress and guest.attrs.Berth.X==4)
assert(#campus:GetDescendants()==count)
area.Name="Inactive"
print("Edited bed reused and hotel bound without regenerating parts")
local lift=(function()
${src('Lift')}
end)()
local signal=Instance.new("RemoteEvent")
lift(signal)
local shaft=workspace:FindFirstChild("East elevator")
local car=shaft:FindFirstChild("Glass car")
local function passenger(i,x)
 local p=population[i]
 p.Character=Instance.new("Model",workspace)
 local root=Instance.new("HumanoidRootPart",p.Character)
 root.Position=V(x,1615,63) root.CFrame=CFrame.new(root.Position)
 p.Character.PrimaryPart=root return root
end
local a=passenger(1,72)
local b=passenger(2,74)
local c=passenger(3,56)
local function advance()
 ticks=1 scheduler()
 a.Position=a.CFrame.Position b.Position=b.CFrame.Position
end
signal.OnServerEvent.callback(population[3],"Lift",4)
advance()
assert(a.Position.Y==1615)
for _,i in {3,6,2,4,5,1} do
 signal.OnServerEvent.callback(first,"Lift",i) advance()
 assert(a.Position.Y==1615+(i-1)*14 and b.Position.Y==a.Position.Y)
 assert(c.CFrame.Position.Y==1615 and not a.Anchored and not b.Anchored)
 assert(math.abs(a.Position.Y-car.PrimaryPart.Position.Y-3.33)<.01)
end
print("6 stops, 2 simultaneous passengers, out-of-car request rejected")
local clock=0
local bound={}
function game.RunService:BindToRenderStep(id,n,f)bound[id]=f end
function game.RunService:UnbindFromRenderStep(id)bound[id]=nil end
Enum.RenderPriority={Camera={Value=1}}
workspace.CurrentCamera={}
game.Players.LocalPlayer=first
first.GetAttribute=methods.GetAttribute
methods.GetDescendants=function(self)return {} end
local awake=(function()
${wake}
end)().wake
local done=0
local lids={{},{}}
local function play(interrupt)
 local valid=true
 awake(lids,function()end,function()done+=1 end,first.Character,function()return valid end)
 assert(next(bound))
 for k=1,246 do
  clock+=1/30
  if interrupt and k>50 then valid=false end
  for _,f in pairs(bound) do f() end
 end
 assert(not next(bound))
end
play(false)
play(true)
play(false)
assert(done==2)
print("Wake animation: first spawn, cancellation, respawn, cleanup passed")
local terrain=0
local cells=0
local Region3={new=function(a,b)return {a,b}end}
workspace.Terrain={WriteVoxels=function(_,region,res,mats,w)
 terrain+=1 assert(res==4 and #mats==16 and #w==16 and #w[1][1]==16)
 cells+=16*16*#mats[1]
 assert(#mats[1]*4==region[2].Y-region[1].Y)
 for _,x in {1,8,16} do for _,row in w[x] do for _,v in row do assert(v>=0 and v<=1) end end end
end}
local bake=(function()
${src('Asteroid')}
end)()
bake()
assert(terrain>200)
print("Asteroid",terrain,"terrain regions",cells,"voxel entries")
`
fs.writeFileSync("Heights/check.tmp.luau",script)
let result=cp.spawnSync("tools/luau.exe",["Heights/check.tmp.luau"],{stdio:'inherit'})
if(!result.status)fs.unlinkSync('Heights/check.tmp.luau')
process.exitCode=result.status



