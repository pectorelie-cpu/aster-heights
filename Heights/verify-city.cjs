const fs=require("fs"),cp=require("child_process")
const read=p=>fs.readFileSync(p,"utf8").replace(/^\uFEFF/,'').replaceAll('\r','')
const pre=read('tools/check-flow.cjs').split("const pre=`")[1].split("`.replace")[0].replace('local V=vector.create','local function V(x,y,z)return vector.create(x or 0,y or 0,z or 0)end')
const src=n=>read('Heights/'+n+'.lua').replace('(a-b).Magnitude','vector.magnitude(a-b)').replace('a.delta.Unit','vector.normalize(a.delta)').replace('(a.origin-eye).Magnitude','vector.magnitude(a.origin-eye)').replace('(eye-dj.Position).Magnitude','vector.magnitude(eye-dj.Position)')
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
print("City: 48 seats, actor and drone updates, 10-second party music timeline OK")
`
let tmp="Heights/check-city.tmp.luau"
fs.writeFileSync(tmp,code)
try{cp.execFileSync("tools/luau.exe",[tmp],{stdio:"inherit"})}finally{fs.unlinkSync(tmp)}
