const fs=require("fs"),cp=require("child_process")
const read=p=>fs.readFileSync(p,"utf8").replace(/^\uFEFF/,'').replaceAll('\r','')
const pre=read('tools/check-flow.cjs').split("const pre=`")[1].split("`.replace")[0].replace('local V=vector.create','local function V(x,y,z)return vector.create(x or 0,y or 0,z or 0)end')
const src=n=>read('Heights/'+n+'.lua').replace('(a-b).Magnitude','vector.magnitude(a-b)').replace('a.delta.Unit','vector.normalize(a.delta)').replace('(a.origin-eye).Magnitude','vector.magnitude(a.origin-eye)').replace('(eye-dj.Position).Magnitude','vector.magnitude(eye-dj.Position)')
const traffic=src("Traffic")
 .replace('(pose.Position-eye).Magnitude','vector.magnitude(pose.Position-eye)')
 .replace('(cf.Position-(base+V(45,16,13))).Magnitude','vector.magnitude(cf.Position-(base+V(45,16,13)))')
 .replace('(eye-center).Magnitude','vector.magnitude(eye-center)')
const code=pre+`
function methods:GetDescendants()
 local out={}
 for _,v in self.children do
  table.insert(out,v)
  for _,sub in v:GetDescendants() do table.insert(out,sub) end
 end
 return out
end
local UDim={new=V}
Color3.fromHex=function(c)assert(#c==6 and c:match("^%x+$"),c)return c end
local notes=0
function methods:Play()notes+=1 end
game.RunService={Heartbeat=event()}
workspace.CurrentCamera={CFrame=CFrame.new(0,1685,78)}
local t=0
function workspace:GetServerTimeNow()return t end
local district=(function()
${src("District")}
end)()
local city=(function()
${src("City")}
end)()
local view=(function()
${src("CityView")}
end)()
local seats=0
for _,a in city:GetChildren() do if a.ClassName=="Seat" then seats+=1 end end
for i=1,300 do t=i/30 game.RunService.Heartbeat.callback(1/30) end
assert(seats==48 and notes>64)
for i,z in {-256,-60,136} do
 workspace.CurrentCamera.CFrame=CFrame.new(-392,1704,z)
 local function visitors()
  local n=0
  for _,o in workspace:FindFirstChild("Night shift"):GetChildren() do
   local p=o.CFrame.Position
   if o.Name=="Servo_walk" and p.X>=-412 and p.X<=-381 and math.abs(p.Z-z-6)<3 then n+=1 end
  end
  return n
 end
 t+=1 game.RunService.Heartbeat.callback(1/30)
 assert(visitors()==2)
end
-- Minimal Studio tower folders, preserving each roof's real center and extent.
local n=0
for _,a in district:GetChildren() do
 if a.ClassName=="Part" and a.Size.X>20 and a.Size.Y>60 and math.abs(a.Size.Z-a.Size.X*.82)<.01 then
  n+=1
  local tower=Instance.new("Folder",district) tower.Name=string.format("Tower %02d",n)
  local slab=Instance.new("Part",tower)
  slab.Position=a.Position slab.Size=a.Size
 end
end
assert(n==15)
local campus=Instance.new("Folder",workspace) campus.Name="Aster Hotel" campus.DescendantAdded=event()
game.RunService.RenderStepped=event()
function methods:IsA(name)return self.ClassName==name or name=="BasePart" and self.ClassName=="Part" end
cf.__index=function(self,k)if k=="Z" or k=="X" then return self.Position[k] end end
local script={Parent=Instance.new("Folder")}
local function require(_)return {voice=function()end} end
local traffic=(function()
${traffic}
end)()
local fleet=workspace:FindFirstChild("Local sky")
local counts,visited,previous={},{},{}
for _,v in fleet:GetChildren() do counts[v.Name]=(counts[v.Name] or 0)+1 end
assert(counts.Drone==30 and counts.Courier==3)
for i=0,640 do
 t=i*.25
 game.RunService.RenderStepped.callback(.25)
 for _,v in fleet:GetChildren() do
  local p=v:GetPivot().Position
  assert(p.X==p.X and p.Y>1600)
  if previous[v] then assert(vector.magnitude(p-previous[v])<65) end
  previous[v]=p
  if v.Name=="Courier" and p.Y<1800 and p==v.last then visited[p]=true end
  v.last=p
 end
end
local stops=0
for _ in visited do stops+=1 end
assert(stops==15)
assert(traffic())
print("City: 48 seats, 6 district visitors, 30 drones, 15 courier stops, steady sky routes and party audio OK")
`
let tmp="Heights/check-city.tmp.luau"
fs.writeFileSync(tmp,code)
try{cp.execFileSync("tools/luau.exe",[tmp],{stdio:"inherit"})}finally{fs.unlinkSync(tmp)}
