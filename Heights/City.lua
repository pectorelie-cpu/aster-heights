local V,F,C,A=Vector3.new,CFrame.new,Color3.fromHex,CFrame.Angles
local m=Enum.Material
local root=Instance.new("Model") root.Name="Aster night market"
local ink,slate,bone,copper,ice,gold,rose="10212c","365163","d2d3bb","a26b41","78eee6","ffcb76","ff598d"
local levels=workspace:GetAttribute("SuiteLevels") or 5
local deck=12+14*levels
local function part(x,y,z,w,h,d,c,mat,solid)
 local a=Instance.new("Part")
 a.Anchored=true a.CanCollide=solid or false a.CanTouch=false a.CanQuery=a.CanCollide
 a.Position=V(x,1600+y,z) a.Size=V(w,h,d) a.Color=C(c) a.Material=mat or m.Metal
 a.CastShadow=mat~=m.Neon a.Parent=root return a
end
local function ball(...)
 local a=part(...) a.Shape=Enum.PartType.Ball return a
end
local function neon(x,y,z,w,h,d,c)return part(x,y,z,w,h,d,c,m.Neon) end
local function seat(x,y,z,angle)
 local s=Instance.new("Seat")
 s.Size=V(2.3,.22,1.9) s.Anchored=true s.CFrame=F(x,1600+y,z)*A(0,angle,0)
 s.Color=C("405b65") s.Material=m.Fabric s.Name="Rest" s.Parent=root
end
local function panel(x,y,z,w,h,angle)
 local plate=part(x,y,z,w,h,.14,ink) plate.Transparency=.13 plate.Orientation=V(0,angle,0)
 local ui=Instance.new("SurfaceGui",plate)
 ui.LightInfluence=0 ui.Face=Enum.NormalId.Front ui.CanvasSize=Vector2.new(w*38,h*38)
 return function(px,py,pw,ph,c,str)
  local node=Instance.new(str and "TextLabel" or "Frame",ui)
  node.Size=UDim2.fromScale(pw,ph) node.Position=UDim2.fromScale(px,py) node.BorderSizePixel=0
  if str then
   node.BackgroundTransparency=1 node.Text=str node.TextColor3=C(c) node.TextScaled=true node.Font=Enum.Font.GothamBold
  else node.BackgroundColor3=C(c) end
  return node
 end
end
for _,x in {-55,-40,42,55} do
 for _,z in {29,44} do
  for _,s in {-1,1} do seat(x,14.12,z+s*4.32,s==1 and 0 or math.pi) end
 end
end
local function billboard(x,y,z,angle,mirror)
 local draw=panel(x,y,z,39,19,angle)
 draw(.04,.08,.92,.012,ice)
 draw(.46,.19,.49,.11,ice,"O R B I T A L     L I V I N G")
 draw(.46,.34,.49,.21,bone,"ASTER / 07")
 draw(.46,.64,.49,.16,gold,"999 999   SC")
 draw(.46,.83,.49,.06,bone,"SKYLINE   SUITES     +     VIP   TRANSFER")
 local sun=draw(.075,.17,.26,.54,mirror and rose or gold)
 Instance.new("UICorner",sun).CornerRadius=UDim.new(1,0)
 for i=1,8 do
  local h=.17+math.sin(i*1.23)^2*.39
  local x0=.035+i*.043
  draw(x0,.9-h,.041,h,"244355")
  for j=1,math.floor(h*15) do draw(x0+.005,.9-h+j*.058,.028,.012,(j+i)%2==1 and ice or gold) end
 end
end
billboard(-134,68,-47,-90,false)
billboard(126,65,81,90,true)
-- Brass-clad east lightwell. Transparent infill keeps the view from the cabin.
for _,s in {-1,1} do
 for i=1,5 do
  local x=s*(13+i*8.6)
  part(x,deck/2+17,54.8,.62,deck-35,1.12,copper)
 end
 for i=1,4 do
  local z=54-i*10
  part(66.9*s,23,z,1.4,22,1.2,copper)
  neon(67.67*s,23,z,.09,18,.24,gold)
 end
 for k=0,levels do
  local y=11+k*14
  part(73,y,63+7.13*s,15,1.45,.8,slate)
  neon(73,y,63+7.58*s,13,.11,.08,gold)
 end
 local wall=part(73,deck*.5+7,63+s*7.2,12,deck+12,.13,"467480",m.Glass)
 wall.Transparency=.72
 for x=66,81,15 do
  part(x,deck*.5+7,63+s*7.1,1.21,deck+14,1.17,bone)
  neon(x,deck*.5+7,63+s*7.75,.23,deck+9,.12,ice)
 end
 for j=0,4 do
  for _,n in {-1,1} do seat(s*(35+j*12)+n*2,1.83,-96,math.pi) end
 end
 for _,b in {37,51} do for n=-1,1 do seat(s*b+3*n,deck+2.09,78,0) end end
end
part(73,deck+13,63,18,2,17,slate)
part(73,5,63,16,10,16,ink)
for k=0,levels do
 part(80.48,11+k*14,63,.95,1.45,14,slate)
 neon(81,11+k*14,63,.09,.16,13,ice)
end
-- Caffeine growers' embassy on the west promenade.
panel(-49,10.6,-31.85,29,3.8,0)(.04,.15,.92,.7,gold,"K O R A     /     COFFEE GUILD")
part(-49,9,-26,30,.62,12,copper,nil,true)
part(-49,1.55,-31,28,3.1,2.4,"74472f",m.Wood,true)
neon(-49,2.78,-32.25,28,.2,.13,gold)
for _,s in {-1,1} do
 part(-49+13*s,4.5,-26,.65,9,.65,copper,nil,true)
 local x=-49+5*s
 ball(x,2.71,-27,3,5.51,2.3,"875335",m.Fabric)
 ball(x,4.3,-27,3.25,.78,2.4,gold)
 ball(x,5.83,-27,3.13,3.21,2.91,"769b82",m.SmoothPlastic)
 for _,k in {-1,1} do
  ball(x+k*1.52,6.45,-27,2.33,.81,.7,"89b49a").Orientation=V(0,0,k*41)
  ball(x+k*.76,6.02,-28.19,.84,1.31,.55,ink).Orientation=V(0,0,k*27)
  ball(x+k*.76,6.12,-28.46,.3,.56,.11,gold,m.Neon)
  ball(x+k*1.67,3.85,-28.31,.66,.72,3.2,"769b82").Orientation=V(-14,0,0)
  for n=1,3 do ball(x+k*1.67+.17*(n-2),3.49,-30,.17,.18,1,"769b82") end
 end
 for i=1,4 do
  local jar=part(-49+s*(8+i),3.87,-31.2,1.54,.8,.8,i%2==1 and "74472f" or "446e56")
  jar.Shape=Enum.PartType.Cylinder jar.Orientation=V(0,0,90)
  neon(-49+s*(8+i),3.92,-31.65,.53,.2,.06,gold)
 end
end
-- Low stage, equalizer towers and inset dance floor.
part(0,deck+.33,83,29,.66,6,ink,nil,true)
part(0,deck+2,83,12,3,2,slate,nil,true)
panel(0,deck+2,81.89,11,2.4,0)(.03,.15,.94,.7,ice,"L U M E N    /    120 BPM")
for _,s in {-1,1} do
 for j=0,5 do
  local x=s*(8+j)
  local strip=neon(x,deck+2.8,82,.61,4,.65,j%2==0 and rose or ice)
  strip.Name="Meter"
 end
 part(15*s,deck+5,84,3.8,10,4,ink,nil,true)
 for j=1,3 do
  local cone=part(15*s,deck+j*3-1,81.87,.45,2.65,2.65,slate)
  cone.Shape=Enum.PartType.Cylinder cone.Orientation=V(0,90,0)
  ball(15*s,deck+j*3-1,81.6,1.25,1.25,.41,rose,m.Neon)
 end
 local light=Instance.new("PointLight",neon(14*s,deck+9,81,1,.46,1,s<0 and rose or ice))
 light.Range=32 light.Brightness=3 light.Color=C(s<0 and rose or ice)
end
for n=-5,5 do neon(n*4,deck+.031,70,.055,.04,19,n%2==0 and rose or ice) end
for n=0,5 do neon(0,deck+.032,60+4*n,40,.055,.055,n%2==0 and ice or rose) end
root.Parent=workspace
return root
