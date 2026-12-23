const fs=require("fs"),cp=require("child_process")
const read=p=>fs.readFileSync(p,"utf8").replace(/^\uFEFF/,'').replaceAll('\r','')
const pre=read('tools/check-flow.cjs').split("const pre=`")[1].split("`.replace")[0].replace('local V=vector.create','local function V(x,y,z)return vector.create(x or 0,y or 0,z or 0)end')
const src=n=>read('Heights/'+n+'.lua').replace('(a-b).Magnitude','vector.magnitude(a-b)').replace('a.delta.Unit','vector.normalize(a.delta)').replace('(a.origin-eye).Magnitude','vector.magnitude(a.origin-eye)').replace('(eye-dj.Position).Magnitude','vector.magnitude(eye-dj.Position)')
const traffic=src("Traffic")
 .replace('(pose.Position-eye).Magnitude','vector.magnitude(pose.Position-eye)')
 .replace('(cf.Position-(base+V(45,16,13))).Magnitude','vector.magnitude(cf.Position-(base+V(45,16,13)))')
 .replace('(eye-center).Magnitude','vector.magnitude(eye-center)')
const staff=src("HotelLife")
 .replace('(root.Position-v).Magnitude','vector.magnitude(root.Position-v)')
 .replace('(root.Position-body.Position).Magnitude','vector.magnitude(root.Position-body.Position)')
 .replace('(p.Position-v).Magnitude','vector.magnitude(p.Position-v)')
 .replace('dir.Magnitude','vector.magnitude(dir)')
const code=pre+`
function methods:GetDescendants()
 local out={}
 for _,v in self.children do
  table.insert(out,v)
  for _,sub in v:GetDescendants() do table.insert(out,sub) end
 end
 return out
end
function methods:IsA(name)return self.ClassName==name or name=="BasePart" and self.ClassName=="Part" end
local UDim={new=V}
Color3.fromHex=function(c)assert(#c==6 and c:match("^%x+$"),c)return c end
local notes=0
function methods:Play()notes+=1 end
local server=true
game.RunService={Heartbeat=event(),IsServer=function()return server end}
CFrame.lookAt=CFrame.new
workspace.CurrentCamera={CFrame=CFrame.new(0,1685,78)}
local t=0
function workspace:GetServerTimeNow()return t end
local district=(function()
${src("District")}
end)()
local city=(function()
${src("City")}
end)()
local function cityView()
${src("CityView")}
end
cityView()
local stepStreet=game.RunService.Heartbeat.callback
local street=workspace:FindFirstChild("Night shift")
assert(#street:GetChildren()==60)
server=false
cityView()
assert(#street:GetChildren()==60)
local roles={walk=0,courier=0,sweep=0,garden=0,inspect=0,cat=0,helper=0}
for _,o in street:GetChildren() do
 for r in roles do if o:FindFirstChild("Servo_"..r) then roles[r]+=1 end end
end
assert(roles.walk==21 and roles.courier==4 and roles.sweep==4 and roles.garden==5 and roles.inspect==5 and roles.cat==6 and roles.helper==6)
local seats=0
for _,a in city:GetChildren() do if a.ClassName=="Seat" then seats+=1 end end
local moved=0
local startPos={}
for _,o in street:GetChildren() do startPos[o]=o.PrimaryPart.CFrame.Position end
for i=1,300 do
 t=i/30
 if i%4==0 then stepStreet(4/30) end
 game.RunService.Heartbeat.callback(1/30)
end
for _,o in street:GetChildren() do
 local p=o.PrimaryPart.CFrame.Position
 assert(p.X==p.X and p.Y==p.Y and p.Z==p.Z)
 if startPos[o] and vector.magnitude(p-startPos[o])>2 then moved+=1 end
end
assert(moved>=26)
assert(seats==48 and notes>64)
for i,z in {-256,-60,136} do
 workspace.CurrentCamera.CFrame=CFrame.new(-392,1704,z)
 local function visitors()
  local n=0
  for _,o in workspace:FindFirstChild("Night shift"):GetChildren() do
   local p=o.PrimaryPart.CFrame.Position
   if o:FindFirstChild("Servo_walk") and p.X>=-412 and p.X<=-381 and math.abs(p.Z-z-6)<3 then n+=1 end
  end
  return n
 end
 t+=1 stepStreet(1) game.RunService.Heartbeat.callback(1/30)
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
cf.__index=function(self,k)if k=="Z" or k=="X" then return self.Position[k] end end
local script={Parent=Instance.new("Folder")}
local function require(_)return {voice=function()end} end
local function air()
${traffic}
end
server=true
t=0
air()
local stepAir=game.RunService.Heartbeat.callback
local fleet=workspace:FindFirstChild("Air traffic")
assert(#fleet:GetChildren()==55)
server=false
local traffic=air()
assert(#fleet:GetChildren()==55)
local counts,visited,previous={},{},{}
for _,v in fleet:GetChildren() do local kind=v:GetAttribute("Type") counts[kind]=(counts[kind] or 0)+1 end
assert(counts.Drone==30 and counts.Courier==3 and counts.Rover==8)
local rover=nil
for _,v in fleet:GetChildren() do if v:GetAttribute("Type")=="Rover" then rover=v break end end
assert(rover and rover:FindFirstChild("Wheel1") and rover:FindFirstChild("Wheel6") and rover:FindFirstChild("Antenna") and rover:FindFirstChild("Beacon"))
assert(rover:FindFirstChild("Wheel1"):FindFirstChild("Weld") and rover:FindFirstChild("Antenna"):FindFirstChild("Weld"))
for i=0,640 do
 t=i*.25
 stepAir(.25)
 local expected=fleet:GetChildren()[1].PrimaryPart.CFrame.Position
 game.RunService.RenderStepped.callback(.25)
 assert(expected==fleet:GetChildren()[1].PrimaryPart.CFrame.Position)
 for _,v in fleet:GetChildren() do
  local p=v.PrimaryPart.CFrame.Position
  assert(p.X==p.X and p.Y>1600)
  if previous[v] then assert(vector.magnitude(p-previous[v])<65) end
  previous[v]=p
  if v:GetAttribute("Type")=="Courier" and p.Y<1800 and p==v.last then visited[p]=true end
  v.last=p
 end
end
local stops=0
for _ in visited do stops+=1 end
assert(stops==15)
assert(traffic())
local function hotelLife()
${staff}
end
server=true
game.ReplicatedStorage.AsterSignal=Instance.new("RemoteEvent")
hotelLife()
local stepStaff=game.RunService.Heartbeat.callback
local team=workspace:FindFirstChild("Hotel staff")
assert(#team:GetChildren()==5)
local sol=team:FindFirstChild("Sol")
local root=Instance.new("Part")
local player={Character={PrimaryPart=root}}
local talk=sol.PrimaryPart:FindFirstChild("ProximityPrompt").Triggered.callback
sol.PrimaryPart.Position=sol.PrimaryPart.CFrame.Position
talk(player)
assert(not player.last)
root.Position=sol.PrimaryPart.Position
talk(player)
assert(player.last:find("Fresh coffee"))
local location=sol.PrimaryPart.CFrame.Position
t+=2 stepStaff(2) assert(location==sol.PrimaryPart.CFrame.Position)
t+=3 stepStaff(3) assert(location~=sol.PrimaryPart.CFrame.Position)
server=false
game.Players.LocalPlayer=player
local life=hotelLife()
life.init(function()end)
game.RunService.Heartbeat.callback(.03)
assert(#team:GetChildren()==5)
print("Shared city: 48 street robots + 6 cyber-cats + 6 multi-arm helpers, 5 hotel staff, range-checked conversations and synchronized airframes OK")
print("City: 48 seats, 6 district visitors, 30 drones, 8 asteroid rovers, 15 courier stops, steady sky routes and party audio OK")
`
let tmp="Heights/check-city.tmp.luau"
fs.writeFileSync(tmp,code)
try{cp.execFileSync("tools/luau.exe",[tmp],{stdio:"inherit"})}finally{fs.unlinkSync(tmp)}
