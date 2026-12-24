const fs=require('fs'),cp=require('child_process')
const read=n=>fs.readFileSync('Heights/'+n+'.lua','utf8').replace(/^\uFEFF/,'')
const pre=fs.readFileSync('tools/check-flow.cjs','utf8').split("const pre=`")[1].split("`.replace")[0]
const source=read('Signals')
 .replace('(root.Position-camera.CFrame.Position).Magnitude','vector.magnitude(root.Position-camera.CFrame.Position)')
 .replace('velocity.Magnitude','vector.magnitude(velocity)')
const suit=read('Awakening').replaceAll('(a-b).Magnitude','vector.magnitude(a-b)')
const server=read('Comms.server').replace('(r.Position-root.Position).Magnitude','vector.magnitude(r.Position-root.Position)')
const file='Heights/check-signals.tmp.luau'
const lua=pre+`
local time=100
function workspace:GetServerTimeNow()return time end
cf.__index={Lerp=function(a,b,t)return CFrame.new(vector.lerp(a.Position,b.Position,t))end}
cf.__index.FuzzyEq=function(a,b,t)return vector.magnitude(a.Position-b.Position)<t end
cf.__index.ToObjectSpace=function(a,b)return CFrame.new(b.Position-a.Position) end
cf.__index.LookVector=V(0,0,-1)
cf.__index.RightVector=V(1,0,0)
cf.__index.UpVector=V(0,1,0)
CFrame.lookAt=CFrame.new
local shared=Instance.new("ModuleScript",game.ReplicatedStorage)
shared.Name="Origins"
local function require(v)return v.module end
shared.module=(function()
${read("Origins")}
end)()
local script={Parent={Awakening={module=(function()
${suit}
end)()}}}
local S=(function()
${source}
end)()
local pl={}
for id=1,11 do
 S.play(pl,id,100)
 local t=100+(id==10 and 1.26 or 1.1)
 time=t
 local right,pose=S.pose(pl,1,CFrame.new(),CFrame.new())
 local left,other=S.pose(pl,-1,CFrame.new(),CFrame.new())
 assert(pose and (other~=nil)==(id>=10))
 assert(right.Position.Z<0)
 if id==10 then assert(math.abs(right.Position.X-left.Position.X)<.26)end
 if id==5 then assert(pose.open==2 and pose.split)end
 if id==4 then assert(pose.open==4)end
 if id==7 or id==8 then assert(pose.open==1)end
 if id<=2 then assert(pose.thumb==1)end
 time=103
 local _,done=S.pose(pl,1,CFrame.new(),CFrame.new())
 assert(not done)
end
-- New hand emotes 18..24 (incl. iconic two-handed 6-7!)
for id=18,24 do
 S.play(pl,id,200)
 time=200.9
 local right,pose=S.pose(pl,1,CFrame.new(),CFrame.new())
 local left,other=S.pose(pl,-1,CFrame.new(),CFrame.new())
 assert(pose,"missing right pose for emote "..id)
 local twoHand=(id==18 or id==21 or id==22 or id==24)
 assert((other~=nil)==twoHand,"two-handed mismatch on emote "..id)
 assert(right.Position.Z<0,"emote "..id.." should be in front of camera")
 if id==18 then
  assert(pose.open==4,"6-7 must keep both palms open")
  assert(math.abs(right.Position.Y-left.Position.Y)>0.1,"6-7 hands must alternate vertically out of phase")
 elseif id==19 then
  assert(pose.open==2 and pose.split,"Peace must split 2 fingers")
 end
 time=id==18 and 203.2 or 202.6
 local _,done=S.pose(pl,1,CFrame.new(),CFrame.new())
 assert(not done,"emote "..id.." did not expire")
end
local observer=Instance.new("Player")
game.Players.LocalPlayer=observer
workspace.CurrentCamera={CFrame=CFrame.new()}
local peer=Instance.new("Player",workspace)
peer.Name="Crew"
local char=Instance.new("Model",workspace)
char:SetAttribute("CheckedIn",true)
peer.Character=char
local root=Instance.new("Part",char)
root.Size=V(2,2,1) root.Position=V(0,0,0) root.AssemblyLinearVelocity=V(0,0,0)
root.LocalTransparencyModifier=0 char.PrimaryPart=root
local hum=Instance.new("Humanoid",char)
hum.HipHeight=2 hum.Health=100 hum.Sit=false
function methods:IsA(n)return self.ClassName==n or (n=="BasePart" and self.ClassName=="Part")end
function methods:GetDescendants()return self.children end
char.DescendantAdded={Connect=function(_,callback) return {Disconnect=function()end} end}
game.Players.GetPlayers=function()return {observer,peer}end
peer:SetAttribute("GloveColor","257c82") peer:SetAttribute("Faction",2)
for i,name in {"Lamp1","Brow1","Cylinder1","Fin1"} do
 peer:SetAttribute("Suit",i)
 time+=1 S.update(true)
 local avatar=char.children[#char.children]
 assert(avatar.Name=="EVA" and avatar:FindFirstChild(name))
 assert(avatar:FindFirstChild("Jacket") and avatar:FindFirstChild("Helmet").Color==shared.module.suits[i][2])
 assert(avatar:FindFirstChild("R").Color=="257c82" and avatar:FindFirstChild("Rbadge").Color==shared.module.houses[2][3])
 assert(root.Transparency==1 and avatar.Parent==char)
 local thumb=avatar:FindFirstChild("Rthumb")
 local right=thumb:FindFirstChild("EVAJoint")
 local left=avatar:FindFirstChild("Lthumb"):FindFirstChild("EVAJoint")
 assert(right.Part0==avatar:FindFirstChild("R") and right.Part1==thumb and thumb.Massless and not thumb.Anchored)
 local rest=right.C0.Position.Z
 S.play(peer,1,time)
 time+=1 S.update(true)
 assert(right.C0.Position.Z>rest+.09 and math.abs(left.C0.Position.Z-rest)<.05)
 time+=2 S.update(true)
 assert(not S.active[peer] and avatar.Parent==char and math.abs(right.C0.Position.Z-rest)<.001)
end
peer.Character=nil S.update(true)
assert(not char.children[#char.children].Parent)
print("Server-welded EVA, four helmets, palette, independent thumb animation and respawn cleanup passed")
local run={Heartbeat=event()}
local starter={StarterPlayerScripts={WaitForChild=function()return {module=S}end}}
function game:GetService(k)return k=="RunService" and run or starter end
local group={}
for i,x in {0,20,120} do
 local c=Instance.new("Model")
 c.PrimaryPart={Position=V(x,0,0)}
 c:SetAttribute("CheckedIn",true)
 group[i]={Character=c}
end
game.Players.GetPlayers=function()return group end
${server}
local send=remote.OnServerEvent.callback
send(group[1],0) assert(not group[1].last)
send(group[1],1) assert(S.active[group[1]].id==1) assert(group[2].last==group[1] and not group[3].last)
group[2].last=nil
send(group[1],12) assert(not group[2].last)
time+=3
send(group[1],12) assert(group[2].last)
time+=3
group[2].last=nil
send(group[1],18) assert(S.active[group[1]].id==18 and group[2].last==group[1],"6-7 emote should broadcast")
time+=3
group[2].last=nil
send(group[1],24) assert(S.active[group[1]].id==24 and group[2].last==group[1],"Mind Blown emote should broadcast")
time+=3
group[2].last=nil
send(group[1],25) assert(not group[2].last,"invalid emote 25 must be rejected")
print("18 hand gestures (incl. 6-7), expiry, range, cooldown and invalid requests passed")
`
fs.writeFileSync(file,lua)
try{cp.execFileSync('tools/luau.exe',[file],{stdio:'inherit'})}finally{fs.unlinkSync(file)}
