const fs=require('fs'),cp=require('child_process')
const read=n=>fs.readFileSync('Heights/'+n+'.lua','utf8').replace(/^\uFEFF/,'')
const pre=fs.readFileSync('tools/check-flow.cjs','utf8').split("const pre=`")[1].split("`.replace")[0]
const source=read('Signals')
const server=read('Comms.server').replace('(r.Position-root.Position).Magnitude','vector.magnitude(r.Position-root.Position)')
const file='Heights/check-signals.tmp.luau'
const lua=pre+`
local time=100
function workspace:GetServerTimeNow()return time end
cf.__index={Lerp=function(a,b,t)return CFrame.new(vector.lerp(a.Position,b.Position,t))end}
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
send(group[1],1) assert(group[2].last==group[1] and not group[3].last)
group[2].last=nil
send(group[1],12) assert(not group[2].last)
time+=3
send(group[1],12) assert(group[2].last)
print("11 gesture poses, expiry, range, cooldown and invalid requests passed")
`
fs.writeFileSync(file,lua)
try{cp.execFileSync('tools/luau.exe',[file],{stdio:'inherit'})}finally{fs.unlinkSync(file)}
