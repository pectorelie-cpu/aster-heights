-- Meridian trains share one loop and one station clock. Integer u marks a stop.
local T={period=26,dwell=11,origin=-155,finish=-393}
T.stations={"ASTER HOTEL","DRY DOCKS","BANK","REALTY","SHIP PARTS"}
local V,F=Vector3.new,CFrame.new
-- Hermite knots with tangent vectors. Flat ends keep the train on each platform.
local north=V(0,0,-1)
local south=-north
local curves={
 [1]={
  {V(-9,1600,-393),north*28},
  {V(-9,1600,-421),north*28},
  {V(-9,1603,-430),V(0,9,-16)},
  {V(-41,1646,-468),V(-64,52,-29)},
  {V(-191,1698,-479),V(-165,17,13)},
  {V(-312,1700,-420),V(-71,0,85)},
  {V(-340,1700,-312),south*72},
  {V(-340,1700,-256),south*52}
 },
 [4]={
  {V(-340,1700,136),south*44},
  {V(-340,1700,180),south*44},
  {V(-299,1735,240),V(96,36,29)},
  {V(-176,1758,237),V(116,0,-37)},
  {V(-110,1745,142),V(0,-10,-155)},
  {V(-110,1693,0),V(1,-76,-118)},
  {V(-97,1642,-54),V(38,-42,-38)},
  {V(-40,1625,-77),V(60,-22,-20)},
  {V(-9,1600,-118),north*44},
  {V(-9,1600,-155),north*37}
 }
}
local function spline(a,b,t)
 local s=1-t
 return a[1]*(s*s*(1+2*t))+b[1]*(t*t*(3-2*t))+a[2]*(t*s*s)-b[2]*(s*t*t)
end
-- Use arc length rather than knot number to avoid jolts at the short straights.
local paths={}
for index,nodes in curves do
 local path={{0,nodes[1][1]}}
 for i=2,#nodes do
  for k=1,28 do
   local p=spline(nodes[i-1],nodes[i],k/28)
   local last=path[#path]
   path[#path+1]={last[1]+(p-last[2]).Magnitude,p}
  end
 end
 paths[index]=path
end
function T.point(u)
 u=u%5
 local section=math.floor(u)
 if section==0 then
  local a=math.clamp((u-.155)/.69,0,1)
  local bow=math.sin(math.pi*a)^2
  return V(-9-40*bow,1600+14*bow,-155-238*u)
 end
 if section==2 or section==3 then return V(-340,1700,-256+196*(u-2)) end
 local path=paths[section]
 local lo,hi=1,#path
 local d=(u-section)*path[hi][1]
 while hi-lo>1 do
  local mid=math.floor((lo+hi)/2)
  if path[mid][1]<=d then lo=mid else hi=mid end
 end
 local a,b=path[lo],path[hi]
 return a[2]+(b[2]-a[2])*((d-a[1])/(b[1]-a[1]))
end
function T.frame(u)
 local a=T.point(u)
 local tangent=T.point(u+.003)-T.point(u-.003)
 return F(a,a+tangent)
end
-- On the steep climb after Dry Docks, span both bogies so the rear clears the platform.
function T.trainFrame(u)
 local rail=T.frame(u)
 if u<1.025 or u>=1.2 then return rail end
 local front,back=T.point(u+.03),T.point(u-.03)
 local mid=rail.Position
 local center=mid+V(0,math.max(0,(front.Y+back.Y)*.5-mid.Y),0)
 local w=math.clamp(math.min((u-1.025)/.017,(1.2-u)/.06),0,1)
 return rail:Lerp(F(center,center+(front-back)),w*w*(3-2*w))
end
function T.travel(elapsed,train,legacy)
 local step=math.floor(elapsed/T.period)+(train or 1)-1
 local s=elapsed%T.period
 local i=step%(legacy and 2 or 5)
 local progress=.5-.5*math.cos(math.clamp((s-T.dwell)/(T.period-T.dwell),0,1)*math.pi)
 local u=legacy and i==1 and 1-progress or i+progress
 local open=math.clamp(math.min(s,T.dwell-s)/1.1,0,1)
 return i+1,s,u,open*open*(3-2*open),progress
end
function T.seat(n)
 local side=n<=4 and -1 or 1
 local z=({-15,-9,9,15})[(n-1)%4+1]
 return F(side*3.82,4.1,z)*CFrame.Angles(0,side*math.pi/2,0)
end
return T
