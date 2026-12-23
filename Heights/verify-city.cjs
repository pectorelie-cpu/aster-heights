const fs=require("fs"),cp=require("child_process")
const read=p=>fs.readFileSync(p,"utf8").replace(/^\uFEFF/,'').replaceAll('\r','')
const pre=read('tools/check-flow.cjs').split("const pre=`")[1].split("`.replace")[0].replace('local V=vector.create','local function V(x,y,z)return vector.create(x or 0,y or 0,z or 0)end')
const src=n=>read('Heights/'+n+'.lua').replace('(a-b).Magnitude','vector.magnitude(a-b)').replace('a.delta.Unit','vector.normalize(a.delta)').replace('(a.origin-eye).Magnitude','vector.magnitude(a.origin-eye)').replace('(eye-dj.Position).Magnitude','vector.magnitude(eye-dj.Position)')
const traffic=src("Traffic")
 .replace('(pose.Position-eye).Magnitude','vector.magnitude(pose.Position-eye)')
 .replace('(cf.Position-(base+V(45,16,13))).Magnitude','vector.magnitude(cf.Position-(base+V(45,16,13)))')
 .replace('(eye-center).Magnitude','vector.magnitude(eye-center)')
const staff=src("HotelLife")
 .replaceAll('(root.Position-v).Magnitude','vector.magnitude(root.Position-v)')
 .replaceAll('(root.Position-body.Position).Magnitude','vector.magnitude(root.Position-body.Position)')
 .replaceAll('(p.Position-v).Magnitude','vector.magnitude(p.Position-v)')
 .replaceAll('dir.Magnitude','vector.magnitude(dir)')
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
local origCFNew=CFrame.new
function CFrame.new(x,y,z)
 local o=origCFNew(x,y,z)
 o.ToObjectSpace=function(self,other)return CFrame.new(other.Position-self.Position)end
 return o
end
local function snapshotWelds(folder)
 local snap={}
 for _,d in folder:GetDescendants() do
  if d.ClassName=="Weld" then snap[d]=d.C0 end
 end
 return snap
end
local function assertWeldsUnchanged(snap,label)
 local count=0
 for w,c0 in snap do
  count+=1
  assert(w.C0==c0,label.." mutated server Weld.C0: "..tostring(w.Name))
 end
 assert(count>0,label.." had no Weld instances")
 return count
end
local notes=0
function methods:Play()notes+=1 end
local server=true
game.RunService={Heartbeat=event(),RenderStepped=event(),IsServer=function()return server end}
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
-- Verify server-side Weld.C0 immutability on Night shift BEFORE client binds.
local streetWelds=snapshotWelds(street)
for i=1,16 do
 t=i*.25
 stepStreet(.25)
end
local streetWeldCount=assertWeldsUnchanged(streetWelds,"Night shift server")
-- Check dj9 position and sculpted multi-part rig / Chassis / ChassisWeld assertions.
local dj9=street:FindFirstChild("dj9")
assert(dj9 and math.abs(dj9.PrimaryPart.CFrame.Position.Z-85)<.01,"dj9 expected at Z=85, got "..tostring(dj9 and dj9.PrimaryPart.CFrame.Position.Z))
local roles={walk=0,courier=0,sweep=0,garden=0,inspect=0,cat=0,helper=0}
local minCat,minDroid,minHelper=1e9,1e9,1e9
for _,o in street:GetChildren() do
 local ch=o:FindFirstChild("Chassis")
 assert(ch and ch:FindFirstChild("ChassisWeld"),o.Name.." missing Chassis or ChassisWeld")
 local parts=#o:GetChildren()
 local attrCount=o:GetAttribute("PartCount") or 0
 assert(attrCount>0,o.Name.." missing PartCount attribute")
 if o:FindFirstChild("Servo_cat") then
  assert(parts>=40 and attrCount>=40,o.Name.." cat part count too low: children="..parts.." attr="..attrCount)
  for k=1,4 do assert(o:FindFirstChild("Tail"..k),o.Name.." missing Tail"..k) end
  if parts<minCat then minCat=parts end
 elseif o:FindFirstChild("Servo_helper") then
  assert(parts>=65 and attrCount>=65,o.Name.." helper part count too low: children="..parts.." attr="..attrCount)
  if parts<minHelper then minHelper=parts end
 else
  assert(parts>=45 and attrCount>=45,o.Name.." droid part count too low: children="..parts.." attr="..attrCount)
  if parts<minDroid then minDroid=parts end
 end
 for r in roles do if o:FindFirstChild("Servo_"..r) then roles[r]+=1 end end
end
assert(roles.walk==21 and roles.courier==4 and roles.sweep==4 and roles.garden==5 and roles.inspect==5 and roles.cat==6 and roles.helper==6)
t=0
server=false
cityView()
local renderStreet=game.RunService.RenderStepped.callback
assert(renderStreet,"CityView client did not bind RenderStepped")
assert(#street:GetChildren()==60)
local seats=0
for _,a in city:GetChildren() do if a.ClassName=="Seat" then seats+=1 end end
local moved=0
local startPos={}
for _,o in street:GetChildren() do startPos[o]=o.PrimaryPart.CFrame.Position end
local streetClientCW=dj9:FindFirstChild("Chassis"):FindFirstChild("ChassisWeld").C0
local streetCWChanged=false
for i=1,300 do
 t=i/30
 if i%4==0 then stepStreet(4/30) end
 local expectedDJ=dj9.PrimaryPart.CFrame.Position
 renderStreet(1/30)
 assert(dj9.PrimaryPart.CFrame.Position==expectedDJ,"Client drifted dj9 PrimaryPart")
 if dj9:FindFirstChild("Chassis"):FindFirstChild("ChassisWeld").C0~=streetClientCW then streetCWChanged=true end
end
assert(streetCWChanged,"Client RenderStepped did not animate dj9 ChassisWeld.C0")
for _,o in street:GetChildren() do
 local p=o.PrimaryPart.CFrame.Position
 assert(p.X==p.X and p.Y==p.Y and p.Z==p.Z)
 if startPos[o] and vector.magnitude(p-startPos[o])>2 then moved+=1 end
end
assert(moved>=26)
assert(seats==48 and notes>64)
assert(math.abs(dj9.PrimaryPart.CFrame.Position.Z-85)<.01)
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
 t+=1 stepStreet(1) renderStreet(1/30)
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
-- Verify server-side Weld.C0 immutability on Air traffic BEFORE client binds.
local airWelds=snapshotWelds(fleet)
for i=1,16 do
 t=i*.25
 stepAir(.25)
end
local airWeldCount=assertWeldsUnchanged(airWelds,"Air traffic server")
t=0
stepAir(.25)
server=false
local traffic=air()
local renderAir=game.RunService.RenderStepped.callback
assert(renderAir and renderAir~=renderStreet,"Traffic client did not bind RenderStepped")
assert(#fleet:GetChildren()==55)
local counts,visited,previous={},{},{}
local roverList={}
for _,v in fleet:GetChildren() do
 local kind=v:GetAttribute("Type")
 counts[kind]=(counts[kind] or 0)+1
 local ch=v:FindFirstChild("Chassis")
 assert(ch and ch:FindFirstChild("ChassisWeld"),v.Name.." missing Chassis or ChassisWeld")
 if kind=="Rover" then table.insert(roverList,v) end
end
assert(counts.Drone==30 and counts.Courier==3 and counts.Rover==8)
local minRoverParts=1e9
for _,rv in roverList do
 local parts=#rv:GetChildren()
 assert(parts>=40,rv.Name.." rover part count too low: "..parts)
 if parts<minRoverParts then minRoverParts=parts end
 for wi=1,6 do
  local w=rv:FindFirstChild("Wheel"..wi)
  assert(w and w:FindFirstChild("Weld"),rv.Name.." missing Wheel"..wi.." or Weld")
 end
 local ant=rv:FindFirstChild("Antenna")
 assert(ant and ant:FindFirstChild("Weld"),rv.Name.." missing Antenna or Weld")
 assert(rv:FindFirstChild("Beacon"),rv.Name.." missing Beacon")
end
local r2,r3=roverList[2],roverList[3]
local r2MinZ,r2MaxZ,r3MinZ,r3MaxZ=1e9,-1e9,1e9,-1e9
for i=0,640 do
 t=i*.25
 stepAir(.25)
 local expected={}
 for _,v in fleet:GetChildren() do expected[v]=v.PrimaryPart.CFrame.Position end
 renderAir(.25)
 for _,v in fleet:GetChildren() do
  assert(expected[v]==v.PrimaryPart.CFrame.Position,"Client drifted PrimaryPart on "..v.Name)
  local p=v.PrimaryPart.CFrame.Position
  assert(p.X==p.X and p.Y>1600)
  if previous[v] then assert(vector.magnitude(p-previous[v])<65) end
  previous[v]=p
  if v:GetAttribute("Type")=="Courier" and p.Y<1800 and p==v.last then visited[p]=true end
  v.last=p
 end
 local p2,p3=r2.PrimaryPart.CFrame.Position,r3.PrimaryPart.CFrame.Position
 assert(math.abs(p2.X-122)<.01 and p2.Z>=17.99 and p2.Z<=95.01,"Rover 2 off updated route: "..tostring(p2))
 assert(math.abs(p3.X+125)<.01 and p3.Z>=-92.01 and p3.Z<=-14.99,"Rover 3 off updated route: "..tostring(p3))
 if p2.Z<r2MinZ then r2MinZ=p2.Z end if p2.Z>r2MaxZ then r2MaxZ=p2.Z end
 if p3.Z<r3MinZ then r3MinZ=p3.Z end if p3.Z>r3MaxZ then r3MaxZ=p3.Z end
end
assert(r2MinZ<20 and r2MaxZ>93,"Rover 2 did not sweep full updated route")
assert(r3MinZ<-90 and r3MaxZ>-17,"Rover 3 did not sweep full updated route")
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
local minStaffParts=1e9
for _,m in team:GetChildren() do
 assert(m:FindFirstChild("Chassis"),m.Name.." missing Chassis")
 assert(m.PrimaryPart:FindFirstChild("ChassisWeld"),m.Name.." missing ChassisWeld on Body")
 local parts=#m:GetChildren()
 assert(parts>=45,m.Name.." staff part count too low: "..parts)
 if parts<minStaffParts then minStaffParts=parts end
end
local mina=team:FindFirstChild("Mina")
assert(mina and math.abs(mina.PrimaryPart.CFrame.Position.Z-22)<.01,"Mina expected at Z=22, got "..tostring(mina and mina.PrimaryPart.CFrame.Position.Z))
-- Verify server-side Weld.C0 immutability on Hotel staff BEFORE client binds.
local staffWelds=snapshotWelds(team)
for i=1,16 do
 t+=.25
 stepStaff(.25)
end
local staffWeldCount=assertWeldsUnchanged(staffWelds,"Hotel staff server")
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
t+=.25 stepStaff(.25)
local paused=sol.PrimaryPart.CFrame.Position
assert(paused.X==location.X and paused.Z==location.Z,"Sol moved horizontally while paused")
t+=1.75 stepStaff(1.75) assert(paused==sol.PrimaryPart.CFrame.Position,"Sol moved during talk pause")
t+=3 stepStaff(3) assert(paused~=sol.PrimaryPart.CFrame.Position,"Sol failed to resume patrol")
assertWeldsUnchanged(staffWelds,"Hotel staff server after talk")
server=false
game.Players.LocalPlayer=player
local life=hotelLife()
life.init(function()end)
local renderStaff=game.RunService.RenderStepped.callback
assert(renderStaff and renderStaff~=renderAir,"HotelLife client did not bind RenderStepped")
local solExpected=sol.PrimaryPart.CFrame.Position
renderStaff(.03)
game.RunService.Heartbeat.callback(.03)
assert(sol.PrimaryPart.CFrame.Position==solExpected,"Client drifted Sol PrimaryPart")
assert(#team:GetChildren()==5)
assert(math.abs(mina.PrimaryPart.CFrame.Position.Z-22)<.01)
print(string.format("Shared city: 48 street robots (min %d parts) + 6 cyber-cats (min %d parts) + 6 helpers (min %d parts), 5 hotel staff (min %d parts), dj9 Z=85, Mina Z=22, %d server welds immutable OK",minDroid,minCat,minHelper,minStaffParts,streetWeldCount+airWeldCount+staffWeldCount))
print(string.format("City: 48 seats, 6 district visitors, 30 drones, 8 asteroid rovers (min %d parts, R2 X=122 R3 X=-125), 15 courier stops, zero client PrimaryPart drift on 55 vehicles, steady sky routes and party audio OK",minRoverParts))
`
let tmp="Heights/check-city.tmp.luau"
fs.writeFileSync(tmp,code)
try{cp.execFileSync("tools/luau.exe",[tmp],{stdio:"inherit"})}finally{fs.unlinkSync(tmp)}
