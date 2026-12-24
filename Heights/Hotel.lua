-- Local coordinates share the datum of Station. The hotel gallery meets the existing steps at z=7.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local mat=Enum.Material
local glow,wood,cloth,stone=mat.Neon,mat.Wood,mat.Fabric,mat.Marble
local black,iron,bone,brass,amber,frost,teal,oak="141d26","394853","d6d1bc","ae7548","ffcb89","b9e8ee","23595a","7c513b"
local origin=V(0,1600,0)
local H={}
local claimed,rooms,floors={},{},{}
local levels=workspace:GetAttribute("SuiteLevels") or 5
local map=workspace:FindFirstChild("Map")
local campus=map and map:FindFirstChild("Aster Hotel") or Instance.new("Folder",workspace)
campus.Name="Aster Hotel"
local group=campus
local function section(parent,name)
 local folder=Instance.new("Folder",parent) folder.Name=name return folder
end
local function part(x,y,z,w,h,d,c,m,solid,class)
 local p=Instance.new(class or "Part")
 p.Anchored=true p.Color=C(c) p.Size=V(w,h,d) p.Material=m or mat.Metal
 p.Position=origin+V(x,y,z) p.CanCollide=solid==true
 p.CanQuery=p.CanCollide p.CanTouch=false
 if m==glow then p.CastShadow=false end
 p.Parent=group return p
end
local function disc(x,y,z,r,h,col,m,solid)
 local p=part(x,y,z,h,2*r,2*r,col,m,solid) p.Shape=Enum.PartType.Cylinder p.Orientation=V(0,0,90) return p
end
local function orb(x,y,z,w,h,d,col,m)
 local p=part(x,y,z,w,h,d,col,m) p.Shape=Enum.PartType.Ball return p
end
local function glass(x,y,z,w,h,d)
 local p=part(x,y,z,w,h,d,"94bbcd",mat.Glass,true) p.Transparency=.84 p.CastShadow=false return p
end
local function light(x,y,z,color,range,power)
 local p=part(x,y,z,.1,.1,.1,color,glow) p.Transparency=1
 local l=Instance.new("PointLight",p) l.Color=C(color) l.Range=range l.Brightness=power return l
end
local function lettering(x,y,z,w,h,txt,col,angle,bg)
 local p=part(x,y,z,w,h,.08,bg or black)
 if not bg then p.Transparency=1 end
 p.Orientation=V(0,angle or 0,0)
 local g=Instance.new("SurfaceGui",p) g.Face=Enum.NormalId.Back g.LightInfluence=.06
 g.CanvasSize=Vector2.new(w*52,h*52)
 local l=Instance.new("TextLabel",g) l.Size=UDim2.fromScale(.94,.8) l.Position=UDim2.fromScale(.03,.1)
 l.BackgroundTransparency=1 l.TextColor3=C(col) l.Font=Enum.Font.GothamMedium l.TextScaled=true l.Text=txt
 return l
end
local function prompt(p,name,action,cb)
 local q=p:FindFirstChild("ProximityPrompt") or Instance.new("ProximityPrompt",p) q.ActionText=action q.ObjectText=name q.HoldDuration=.24 q.MaxActivationDistance=8
 q.RequiresLineOfSight=false
 q.Triggered:Connect(function(pl)
  local root=pl.Character and pl.Character.PrimaryPart
  if root and (root.Position-p.Position).Magnitude<=10 then cb(pl) end
 end)
 return q
end
local function pot(x,y,z,s)
 disc(x,y+.66*s,z,.96*s,1.32*s,"c2b9a2",stone,true)
 disc(x,y+.18*s,z,.98*s,.13*s,brass)
 disc(x,y+1.32*s,z,.99*s,.07*s,brass)
 disc(x,y+1.36*s,z,.89*s,.06*s,"302c23",mat.Ground)
 for i=1,10 do
  local a=i*2.399
  local reach=(.46+i*.115)*s
  local h=(4.5-.25*i)*s
  local base=F(origin+V(x,y+1.38*s,z))*A(0,a,0)
  local color=({"356e59","699353","275744","86a856"})[i%4+1]
  local last=V(0,0,0)
  for n=1,3 do
   local r=n/3
   local tip=V(0,h*(1.55*r-.64*r*r),reach*r*r)
   local seg=tip-last
   local leaf=part(0,0,0,({.16,.41,.26})[n]*s,.095*s,seg.Magnitude*1.25,color,mat.SmoothPlastic)
   leaf.CFrame=base*CFrame.lookAt((last+tip)/2,tip)*A(0,0,.24*math.sin(a))
   last=tip
  end
 end
end
local function ring(cx,cy,cz,r,thick,c,tilt,twist,m)
 local cf=F(origin+V(cx,cy,cz))*A(tilt or 0,0,twist or 0)
 for i=1,48 do
  local a=i*math.pi/24
  local p=part(0,0,0,r*.132,thick,thick,c,m)
  p.CFrame=cf*A(0,a,0)*F(0,0,r)
  if cy==21 then p:SetAttribute("Tilt",tilt) p.Name="OrbitBand" end
 end
end
local function chair(x,z,dir)
 local cf=F(origin+V(x,12,z))*A(0,dir,0)
 for _,v in {{0,.88,0,1.75,1.76,1.68,black},{0,1.82,0,2.52,.46,2.3,teal},{0,2.96,1.01,2.5,2.05,.38,teal},{0,3.95,1.03,2.52,.08,.42,brass}} do
  local p=part(0,0,0,v[4],v[5],v[6],v[7],v[2]>1 and cloth or nil,true)
  p.CFrame=cf*F(v[1],v[2],v[3])
 end
end
local function cup(x,y,z)
 disc(x,y+.26,z,.29,.52,bone,mat.SmoothPlastic)
 disc(x,y+.53,z,.24,.02,"40261e")
 part(x+.31,y+.27,z,.2,.26,.1,bone)
end
local coffeeBoost=setmetatable({},{__mode="k"})
local function bindCoffee(panel,pour,name)
 local q
 q=prompt(panel,"Bar Aster  /  "..name,"Brew coffee",function(pl)
  if not q.Enabled then return end
  q.Enabled=false pour.Transparency=0
  panel:SetAttribute("Extraction",workspace:GetServerTimeNow())
  H.message(pl,"Coffee "..name.."  •  Brewing","Brew")
  task.delay(2.2,function()
   pour.Transparency=1 q.Enabled=true
   local char=pl.Parent and pl.Character
   local h=char and char:FindFirstChildOfClass("Humanoid")
   if h and h.Health>0 then
    h.Health=math.min(h.MaxHealth,h.Health+15)
    local tok=(coffeeBoost[pl] or 0)+1
    coffeeBoost[pl]=tok
    if h.WalkSpeed<17 then h.WalkSpeed=17 end
    task.delay(20,function()
     if coffeeBoost[pl]==tok and h.Parent and h.Health>0 and h.WalkSpeed<=17 then h.WalkSpeed=14 end
    end)
   end
   H.message(pl,"Your "..name.." is ready! +15 HP & speed boost.","Cup")
  end)
 end)
end
local function cafe(x,z,i)
 part(x,16.76,z,3.52,3.1,2.24,black,nil,true)
 for _,s in {-1,1} do
  part(x+1.66*s,16.76,z+.2,.22,3.1,2.7,i%2==0 and brass or bone)
  disc(x+s*.69,18.86,z,.55,1.13,"573c30",mat.Slate)
  disc(x+s*.69,19.46,z,.6,.11,iron)
 end
 local panel=part(x,17.63,z+1.4,3.33,1.22,.55,iron)
 local name=({"JAVA","ALBA","ORBE"})[(i-1)%3+1]
 lettering(x,17.71,z+1.71,2.72,.59,name,amber)
 part(x,17.14,z+1.72,2.9,.05,.06,frost,glow)
 part(x,15.38,z+1.12,3,.18,1.53,iron)
 disc(x,16.88,z+1.28,.24,.36,brass)
 cup(x,15.5,z+1.33)
 local pour=part(x,16.43,z+1.33,.061,.55,.061,"995635") pour.Transparency=1
 panel.Name="EspressoHead" panel:SetAttribute("Blend",name)
 pour.Name="Pour"
 bindCoffee(panel,pour,name)
end
local function bindScope(scope)
 prompt(scope,"Observatory","Watch traffic",function(pl)H.message(pl,"Press E or Space to leave the telescope.","Scope")end)
end
local function lobby()
 -- Travertine floor, inlaid brass strips and stepped canopy.
 part(0,11,32,132,2,50,"99978d",stone,true)
 part(0,35,32,134,1.6,51,black,nil,true)
 for x=-60,60,10 do part(x,12.014,32,.043,.02,50,"646463") end
 for z=7,57,10 do part(0,12.02,z,132,.024,.05,"646463") end
 for _,s in {-1,1} do
  glass(s*36,23,7,60,22,.32) glass(66*s,23,32,.32,22,50)
  part(s*6,22.94,7,1,22,1,iron,nil,true)
  part(s*5.45,22.5,7,.1,20,.14,amber,glow)
  part(s*7,12.049,32,.09,.04,49,brass)
  part(s*7.28,12.049,32,.03,.04,49,brass)
  for n=1,5 do
   local x=s*(6+n*11.8)
   part(x,23,7,1,22,1,iron,nil,true)
   part(x,29,9,.95,12,1.13,bone,nil,false).Orientation=V(32,0,0)
   part(x,33.6,32,1.1,1.1,48,iron)
   part(x,33,32,.18,.09,44,frost,glow)
  end
  for _,z in {17,46} do
   disc(s*24,23,z,1.56,22,iron,nil,true)
   for i=1,12 do
    local a=i*math.pi/6
    part(s*24+1.59*math.sin(a),22.7,z+1.59*math.cos(a),.27,20,.27,oak,wood)
   end
   for _,y in {12.65,31.9} do disc(s*24,y,z,1.86,.19,amber,glow) end
   disc(s*24,33,z,3.2,1.72,iron)
   pot(s*21,12,z,1.35)
   light(s*23,22,z,"ffdfb6",26,2)
  end
  for k=1,14 do
   part(s*(29+k*2.45),30.7,30,1.7,.45,38,oak,wood)
  end
  light(s*48,22,25,"ffdeae",31,2.7)
  light(s*53,20,48,"cde8ff",24,1.85)
 end
 part(0,30,7,12,8,.55,black)
 lettering(0,29,7.35,11,2.1,"PLAZA     ↓",amber)
 lettering(0,31.5,7.35,9,.93,"A S T E R",frost)
 for _,z in {20,46} do
  for _,x in {-1,1} do part(x,12.06,z,2.52,.025,.18,amber,glow).Orientation=V(0,-x*32,0) end
 end
 -- Orrery above the water garden. Off the main walking axis.
 local cx,cz=14,32
 disc(cx,12.47,cz,6,1,black,stone,true) disc(cx,13,cz,5.85,.12,brass)
 disc(cx,13.07,cz,5.72,.1,"204656",mat.Glass)
 disc(cx,13.8,cz,2.1,1.6,iron)
 disc(cx,14.65,cz,1.95,.11,frost,glow)
 orb(cx,21,cz,6.6,6.6,6.6,"ae7648",mat.Metal).Name="Sun"
 ring(cx,21,cz,5,.12,amber,.31,.38,glow)
 ring(cx,21,cz,6.4,.15,brass,-.7,.46)
 ring(cx,21,cz,7.4,.072,frost,.6,-.65,glow)
 ring(cx,31,cz,8.5,.4,black) ring(cx,30.75,cz,8.48,.13,amber,0,0,glow)
 orb(cx+4.4,22.74,cz,1.13,1.13,1.13,bone,stone).Name="Satellite"
 orb(cx,21,cz,.72,.72,.72,frost,glow).Name="SatelliteB"
 light(cx,18,cz,"ffc78a",19,2.4)
 light(0,20,42,"ffdaa8",28,2.4)
 -- Concierge and backlit room directory
 part(-16,14,32,6,4,15,oak,wood,true)
 part(-16,16,32,6.6,.37,15.6,bone,stone,true)
 part(-12.91,13.1,32,.09,.08,15,amber,glow)
 lettering(-12.87,14.7,32,11,1.45,"A S T E R",bone,90)
 part(-22,19,32,.72,14,16,teal,nil,true)
 lettering(-21.57,22,32,14,2.2,"A S T E R    H O T E L",amber,90)
 for i=1,3 do part(-14.35,16.94,25+i*3,1,.98,1.68,iron) end
 -- Café, shared tables and five independent machines
 part(-46,13.54,16,30,3.08,4.6,oak,wood,true)
 part(-46,15.12,16,31,.22,5,bone,stone,true)
 part(-46,12.43,18.33,29,.11,.08,amber,glow)
 part(-46,21.5,14,31,3.55,.65,black)
 lettering(-46,21.52,14.4,27,2,"T H E    R O A S T E R Y",amber)
 local bar=group
 for i=1,5 do
  group=section(bar,"Coffee machine "..i)
  cafe(-64+i*6,16,i)
 end
 group=bar
 for _,x in {-55,-40,42,55} do for _,z in {29,44} do
  disc(x,13.5,z,.55,3,iron,nil,true)
  disc(x,15,z,3.12,.28,bone,stone,true)
  disc(x,15.16,z,2.95,.06,oak,wood)
  for _,s in {-1,1} do chair(x,z+s*4.32,s==1 and 0 or math.pi) cup(x+s*1.12,15.2,z+s*.65) end
  disc(x,25.9,z,.043,9.3,brass)
  disc(x,21.1,z,1.76,.58,black) disc(x,20.78,z,1.63,.11,amber,glow)
  light(x,20.44,z,"ffe2b7",13,1.3)
 end end
 for _,s in {-1,1} do pot(s*60,12,51,1.7) pot(s*31,12,28,1.12) end
 -- Listening lounge and a mechanical departure board for passing traffic.
 part(46,17.9,13,27,11,.62,black,nil,true)
 lettering(46,21.6,13.4,23,1.6,"T H E    L O O K O U T",amber)
 lettering(46,19.5,13.42,22,.86,"ORBITAL TRAFFIC     /     LIVE",frost)
 lettering(46,17.55,13.42,23,1.15,"",bone).Name="TrafficBoard"
 part(46,16.3,13.39,23,.06,.12,amber,glow)
 for _,x in {36,56} do pot(x,12,16,1.23) end
 local scope=part(46,14,17,3.8,4,1.42,iron,nil,true)
 lettering(46,15,17.8,3.6,.64,"OPTICS",frost)
 scope.Name="Observatory" bindScope(scope)
end
local function bindRoom(level,index,number,pad,door,target,switch,lamp,blind,bed)
  if not (pad and door and target and switch and lamp and blind) then
   warn("Missing interactive fixture in suite "..number..". Skipping room.") return
  end
  local closed=door.CFrame
  local open,busy=false,false
  local doorTween,blindTween
  local function toggle(pl,root)
   if busy or (root.Position-target.Position).Magnitude>10 then return end
   if open then
    for _,guest in game.Players:GetPlayers() do
     local r=guest.Character and guest.Character.PrimaryPart
     if r then
      local rel=r.Position-target.Position
      if math.abs(rel.X)<4 and math.abs(rel.Y)<6 and math.abs(rel.Z)<1.1 then
       H.message(pl,"Please step clear of the doorway.","Chime") return
      end
     end
    end
   end
   open=not open busy=true target:SetAttribute("Open",open)
   local led=door:FindFirstChild("DoorHandleLed")
   if led then led.Color=C(open and "66e896" or "ffb971") end
   if doorTween then doorTween:Cancel() doorTween=nil end
   doorTween=game:GetService("TweenService"):Create(door,TweenInfo.new(.48),{CFrame=open and closed*F(-6.3,0,0) or closed})
   doorTween:Play()
   H.message(pl,"Suite "..number..(open and "   /   Unlocked" or "   /   Secured"),"Door")
   task.delay(.54,function() busy=false end)
  end
  local restPos=blind.Position
  local function reset()
   if doorTween then doorTween:Cancel() doorTween=nil end
   if blindTween then blindTween:Cancel() blindTween=nil end
   open=false busy=false door.CFrame=closed target:SetAttribute("Open",false)
   local led=door:FindFirstChild("DoorHandleLed")
   if led then led.Color=C("ffb971") end
   switch:SetAttribute("Reading",true) lamp.Enabled=true
   switch:SetAttribute("Shaded",false) blind.Size=V(15.5,.2,.13) blind.Position=restPos
  end
  floors[level][index]={number=number,level=level,pad=pad,cf=F(pad.Position+V(0,3.29,0)),
   panel=switch,lamp=lamp,blind=blind,rest=restPos,bed=bed,toggle=toggle,reset=reset,
   setBlindTween=function(tw) if blindTween then blindTween:Cancel() end blindTween=tw end}
end
if map then
 for _,p in campus:GetDescendants() do
  if p.Name=="EspressoHead" and p.Parent:FindFirstChild("Pour") then bindCoffee(p,p.Parent:FindFirstChild("Pour"),p:GetAttribute("Blend"))
  elseif p.Name=="Observatory" then bindScope(p)
  elseif p:GetAttribute("SuiteId") then
   local id=p:GetAttribute("SuiteId")
   local level=math.floor(id/100)-1
   floors[level]=floors[level] or {}
   local function find(name)return p:FindFirstChild(name,true) end
   bindRoom(level,id%100,tostring(id),find("SpawnLocation"),find("Sliding door"),find("Suite access"),
    find("Suite terminal "..id),find("Reading light"),find("Window shade"),find("Mattress"))
  end
 end
else
 group=section(campus,"Lobby")
 lobby()
end
local function wing(level)
 if floors[level] then return end
 floors[level]={}
 local floorFolder=section(campus,string.format("Floor %02d",level+1))
 group=section(floorFolder,"Hall")
 local y=12+level*14
 for _,s in {-1,1} do
  part(63*s,y+6.5,88,5.97,13,38,iron,nil,true)
  for n=1,5 do part(s*63,y+2+n*1.35,68.89,4.46,.2,.28,brass) end
 end
 part(0,y-.5,82,132,1,50,iron,nil,true)
 part(0,y+13.5,82,132,1,50,black,nil,true)
 part(0,y+.045,63,123,.08,7,teal,cloth)
 for _,s in {-1,1} do
  if s<0 then part(-65.8,y+6.5,82,.4,13,50,iron,nil,true) else part(65.8,y+6.5,87.5,.4,13,39,iron,nil,true) end
  part(s*36,y+6.5,57,60,13,.4,iron,nil,true)
  if level>0 then glass(0,y+6.5,57,12,13,.35) end
  part(0,y+.09,63+s*3.47,121,.07,.07,brass)
  part(s*6,y+6.4,57,.2,12.8,.7,amber,glow)
  part(s*36,y+10,57.4,58,.12,.18,frost,glow)
  lettering(32*s,y+5.9,57.3,26,1.6,(level==0 and "LOBBY    /    " or "LEVEL  "..(level+1).."    /    ").."ELEVATOR    →",amber)
 end
 lettering(0,y+10.66,57.3,11,1.74,level==0 and "LOBBY" or "ELEVATOR   →",bone,0,black)
 lettering(0,y+10.66,56.6,11,1.74,"SUITES    /    "..(level+1).."00",bone,180,black)
 part(-63,y+3.1,62,5.9,6.2,9,oak,wood,true)
 lettering(-59.98,y+4.2,62,7,.94,"LINEN   /   "..(level+1),amber,90)
 part(-59.9,y+2,62,.1,.11,8,frost,glow)
 for i=-2,2 do
  local x=i*24
  local id=(level+1)*100+i+3
  group=section(floorFolder,"Suite "..id)
  group:SetAttribute("SuiteId",id)
  light(x,y+9.4,63,"ffdda8",18,1.7)
  part(x,y+12.85,63,15,.1,1,amber,glow)
  part(x-7.5,y+6.5,69,9,13,.5,oak,wood,true)
  part(x+7.5,y+6.5,69,9,13,.5,oak,wood,true)
  part(x,y+11,69,6,4,.5,black,nil,true)
  part(x-12,y+6.5,88,.38,13,38,iron,nil,true)
  part(x+11.87,y+6.5,88,.24,13,38,iron,nil,true)
  local number=tostring((level+1)*100+i+3)
  lettering(x+5,y+5,68.65,3,1.8,number,amber,180,black)
  local door=part(x,y+4.5,69,6,9,.35,iron,nil,true)
  door.Name="Sliding door"
  for _,side in {-1,1} do part(x+3.12*side,y+4.5,69,.15,9,.8,frost,glow) end
  -- A fixed target stays in the opening when the leaf is recessed.
  local target=part(x,y+4.5,69,6,9,.48,iron)
  target.Transparency=1 target.CanQuery=true target.Name="Suite access"
  target:SetAttribute("RoomKey",number)
  -- A berth, work alcove, illuminated wardrobe, and a recessed panoramic window.
  part(x,y+.07,88,23.5,.12,37,oak,mat.WoodPlanks)
  part(x+.4,y+.15,84,6,.06,27,"34464b",cloth)
  for _,side in {-1,1} do
   part(x+side*10,y+12.55,88,3.8,.9,37,black)
   part(x+side*8.15,y+12,88,.16,.12,36,amber,glow)
   part(x+side*11.57,y+.55,88,.16,.08,36,amber,glow)
   part(x+side*9.85,y+6.5,105,4,13,1.7,bone,nil,true)
   part(x+side*7.71,y+6.5,104.5,.13,12,.24,frost,glow)
   part(x+side*4,y+11,105,10,.75,1,iron).Orientation=V(0,0,-side*6)
  end
  glass(x,y+6.5,106,16,13,.28)
  part(x,y+1,104.7,16,2,2,iron,nil,true)
  part(x,y+2.1,104.6,16,.21,2.4,bone)
  part(x,y+11.9,105,16,2.2,2,iron,nil,true)
  light(x,y+8.8,100,"a7dcff",20,1.8)
  -- Recessed bed against the entry wall, clear of the six-stud sliding door.
  part(x-7.47,y+5.6,69.52,8.52,11.2,.43,black,nil,true)
  for k=0,13 do part(x-11.45+k*.602,y+5.7,69.8,.43,10.8,.21,oak,wood) end
  part(x-7.48,y+4,70,8.22,4,.32,teal,cloth)
  part(x-7.48,y+6.17,70.2,8.2,.09,.16,amber,glow)
  part(x-7.54,y+.93,74.62,7.99,1.64,9.34,black,nil,true)
  part(x-7.54,y+.63,74.62,8,.085,9.4,amber,glow)
  local bed=part(x-7.54,y+1.98,74.62,7.88,.65,9.34,bone,cloth,true) bed.Name="Mattress"
  for j=0,1 do orb(x-9.46+j*3.76,y+2.46,71.25,3.36,.66,1.84,"eee5cf",cloth) end
  part(x-7.54,y+2.4,78.05,7.96,.35,2.52,teal,cloth)
  part(x-7.54,y+2.59,77.23,7.98,.12,.21,brass)
  disc(x-10.83,y+8.23,71.6,.48,1.44,amber,glow)
  disc(x-10.83,y+10.98,71.6,.041,4.14,brass)
  light(x-8,y+6.4,73,"ffcc91",15,2.15)
  -- A reading corner, inset shelves and a switchable lamp.
  part(x-10.4,y+1,88,2.53,1.83,10,black,nil,true)
  part(x-10.35,y+2,88,2.63,.43,10.1,teal,cloth,true)
  part(x-11.49,y+3.5,88,.43,2.89,10,teal,cloth,true)
  for j=0,2 do part(x-11.13,y+3.45,84.8+j*3.2,.64,2.58,2.92,j==1 and "a8794e" or "447579",cloth) end
  part(x-11.44,y+7,88,.28,2.7,8.8,black)
  for j=1,13 do part(x-11.23,y+7,82.9+j*.73,.24,.3+math.sin(j*.72)^2*1.9,.45,j%3==0 and amber or brass) end
  local lamp=light(x+4,y+8,89,"ffe6be",18,1.3)
  part(x+5.23,y+4.45,69.36,2.77,3.55,.22,brass,nil,true)
  local switch=part(x+5.23,y+4.45,69.57,2.49,3.32,.24,black,nil,true)
  switch.Name="Suite terminal "..number
  switch:SetAttribute("Shaded",false)
  switch:SetAttribute("Reading",true)
  part(x+5.23,y+2.55,69.46,.63,.055,.04,amber,glow)
  local blind=part(x,y+10.7,105.55,15.5,.2,.13,"303e48",cloth)
  part(x+9.7,y+5,77,4.1,10,11,black,nil,true)
  for k=0,2 do
   part(x+7.55,y+5,73.47+k*3.55,.18,9.35,3.34,iron)
   part(x+7.44,y+6.3,73.47+k*3.55,.1,.09,1.33,frost,glow)
  end
  part(x+9.5,y+3.3,91,4.5,.37,11,oak,wood,true)
  part(x+9.5,y+3,91,4.59,.18,11,brass)
  part(x+6.21,y+1.23,91,2.1,2.4,2.63,teal,cloth,true)
  part(x+5.27,y+3.31,91,.25,2.1,2.63,teal,cloth,true)
  part(x+10.9,y+5.6,91,.41,3.8,7.25,black)
  lettering(x+10.65,y+5.77,91,6.6,1.29,"ASTER    /    "..number,frost,-90)
  lettering(x+10.65,y+4.68,91,6,.56,"ASTER   /   GUEST SERVICES",amber,-90)
  cup(x+8.15,y+3.51,94)
  pot(x-8.8,y+.2,99,1.06)
  disc(x-4,y+1.22,96,1.2,2.35,iron,nil,true)
  disc(x-4,y+2.48,96,2.12,.21,bone,stone,true)
  cup(x-4,y+2.6,96)
  light(x+5,y+8,87,"ffeace",22,1.5)
  for k=1,7 do
   part(x-4,y+12.74,75+k*1.7,8,.28,.87,iron)
  end
  local pad=part(x-1.74,y+.21,73.8,3,.08,3,black,nil,true,"SpawnLocation")
  pad.Transparency=1 pad.Neutral=true pad.Duration=0
  lamp.Name="Reading light" blind.Name="Window shade"
  bindRoom(level,i+3,number,pad,door,target,switch,lamp,blind,bed)
 end
end
function H.controlSuite(pl,verb,key,value)
 if verb=="Door" then
  local r=rooms[pl]
  local root=pl.Character and pl.Character.PrimaryPart
  if root and r and r.number==key then r.toggle(pl,root) end
  return
 end
 if verb=="SuitePanel" then
  local r=rooms[pl]
  local root=pl.Character and pl.Character.PrimaryPart
  if root and r and r.number==key and root.Position.Z>68.5 and (root.Position-r.panel.Position).Magnitude<=10 then
   H.message(pl,"","Room",r.panel)
  end
  return
 end
 if verb~="Room" or type(value)~="boolean" or (key~="Shaded" and key~="Reading") then return end
 local r=rooms[pl]
 local root=pl.Character and pl.Character.PrimaryPart
 if not r or not root or root.Position.Z<68.5 or (root.Position-r.panel.Position).Magnitude>10 then return end
 if os.clock()<(r.nextChange or 0) or r.panel:GetAttribute(key)==value then return end
 r.nextChange=os.clock()+.18
 r.panel:SetAttribute(key,value)
 if key=="Reading" then
  r.lamp.Enabled=value
 else
  local tw=game:GetService("TweenService"):Create(r.blind,TweenInfo.new(1.2),{
   Size=V(15.5,value and 8.6 or .2,.13),Position=r.rest-V(0,value and 4.2 or 0,0)})
  if r.setBlindTween then r.setBlindTween(tw) end
  tw:Play()
 end
end
function H.assign(pl)
 if rooms[pl] then return rooms[pl] end
 local index
 for _,floor in {2,3,4,1,0} do
  for _,room in {3,2,4,1,5} do
   local k=floor*5+room
   if not claimed[k] and (not map or (floors[floor] and floors[floor][room])) then index=k break end
  end
  if index then break end
 end
 if not index and map then
  for k=26,levels*5 do
   local floor=floors[math.floor((k-1)/5)]
   if not claimed[k] and floor and floor[(k-1)%5+1] then index=k break end
  end
  if not index then
   local fallbackCF=F(origin+V(0,15.29,26))
   pl:SetAttribute("Suite","LOBBY")
   return {number="LOBBY",level=0,cf=fallbackCF,toggle=function()end,reset=function()end}
  end
 end
 if not index then index=26 while claimed[index] do index+=1 end end
 local level=math.floor((index-1)/5)
 if not map then wing(level) end
 local r=floors[level][(index-1)%5+1]
 r.index=index rooms[pl]=r claimed[index]=true
 pl.RespawnLocation=r.pad
 pl:SetAttribute("Suite",r.number)
 pl:SetAttribute("Berth",r.bed and r.bed.Position+V(0,.34,-.82) or r.cf.Position-V(5.8,1.18,0))
 return r
end
function H.release(pl)
 local r=rooms[pl]
 if r then r.reset() claimed[r.index]=nil rooms[pl]=nil end
end
function H.start(pl)return H.assign(pl).cf end
if not map then for level=0,levels-1 do wing(level) end end
return H
