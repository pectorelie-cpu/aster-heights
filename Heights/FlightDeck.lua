local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pl=game.Players.LocalPlayer
local D={}
function D.new(canopy)
 local model=Instance.new("Model")
 local kit=require(script.Parent:WaitForChild("Awakening")).suit(model)
 local screen=Instance.new("Part")
 screen.Name="Projected instruments" screen.Size=V(2.56,1.39,.012)
 screen.Anchored=true screen.CanCollide=false screen.CanTouch=false screen.CanQuery=false
 screen.Transparency=1 screen.CFrame=F(0,0,-1.62) screen.Parent=canopy
 local g=Instance.new("SurfaceGui",screen)
 g.Face=Enum.NormalId.Back g.CanvasSize=Vector2.new(1200,650) g.LightInfluence=0 g.AlwaysOnTop=true
 local mint,gold,white="8ffff0","ffbc62","eafaff"
 local function tile(x,y,w,h,color,txt,size)
  local p=Instance.new(txt and "TextLabel" or "Frame",g)
  p.Size=UDim2.fromOffset(w,h) p.Position=UDim2.fromOffset(x,y)
  p.BackgroundColor3=C(txt and "081925" or color) p.BackgroundTransparency=txt and .27 or .08 p.BorderSizePixel=0
  if txt then p.Text=txt p.Font=Enum.Font.Code p.TextColor3=C(color) p.TextSize=size or 22 end
  return p
 end
 local mode=tile(429,22,342,36,mint,"PREFLIGHT")
 local speed=tile(258,267,157,49,white,"000",30)
 local label=tile(258,320,157,28,mint,"SU / SEC",18)
 local throttle=tile(790,267,152,42,gold,"IDLE")
 local values={}
 for i,name in {"CAB","ENG","GYR"} do
  local x=394+(i-1)*142
  values[i]={tile(x,473,128,30,white,name,19),tile(x,507,128,5,mint),name}
 end
 for j=-5,5 do
  tile(599+j*31,72,2,j%5==0 and 17 or 7,mint)
  tile(424,323+j*14,j%5==0 and 16 or 7,2,mint)
 end
 for _,s in {-1,1} do
  tile(566+s*73,324,68,2,mint)
  tile(599+s*38,317,2,16,mint)
 end
 local commands={}
 for j=1,5 do
  local x=180+(j-1)*170
  commands[j]={tile(x,555,46,41,gold,"",21),tile(x+46,555,118,41,white,"",17)}
  tile(x,596,45,2,mint)
 end
 local gateBar=tile(430,60,1,4,mint)
 local helper=tile(370,160,460,28,mint,"",18)
 local vector=tile(340,115,520,33,mint,"",20)
 local marker=tile(586,311,28,28,gold,"+",26)
 local retro=tile(790,316,152,30,mint,"",17)
 local pitch,roll,lever=0,0,0
 local function draw(cam,data,delta,gas,dt,visible,ready,starting)
  if not visible then model.Parent=nil return end
  if not model.Parent then kit.style() model.Parent=workspace end
  local near=ready or (data[16] or math.huge)<=750
  local bay=pl:GetAttribute("Bay") or 0
  mode.Text=string.format("BAY %02d  /  %s",bay,ready and (starting and "STARTING" or "POWER OFF") or data[11] or data[6])
  gateBar.Visible=near
  if not near then mode.Text=data[6] end
  local target=near and not ready and data[10]
  marker.Visible=target~=nil and target~=false
  vector.Visible=marker.Visible
  retro.Visible=not ready
  retro.Text=string.format("RETRO  x%d",data[8] or 0)
  if target then
   local d=target-data[1].Position
   local p=data[1]:VectorToObjectSpace(d)
   local z=math.max(.5,-p.Z)
   marker.Position=UDim2.fromOffset(586+math.clamp(590*p.X/z,-325,325),311-math.clamp(590*p.Y/z,-144,119))
   marker.Text=p.Z>0 and (p.X>=0 and ">" or "<") or "+"
   marker.TextColor3=C(data[12] and mint or gold)
   local stop=data[8]>0 and math.ceil(data[2].Magnitude^2/(104*data[8])).." SU" or "--"
   vector.Text=string.format("%s   %d SU   /   BRAKE DIST  %s",p.Z>0 and "TURN BACK" or "ENTRY",math.round(d.Magnitude),stop)
  end
  speed.Text=string.format("%03d",math.round(data[2].Magnitude))
  throttle.Text=data[9] and "BRAKE" or gas and "THRUST" or "IDLE"
  gateBar.Size=UDim2.fromOffset(math.max(1,342*(data[15] or 0)),4)
  local cmds=ready and {{"O","POWER"},{"V","VIEW"},{"RMB","LOOK"},{"X","EXIT"}}
   or {{"E","RISE"},{"Q","LOWER"},{"L",data[12] and "CLOSE" or "OPEN"},{"Z","THRUST"},{"S","BRAKE"}}
  if not near then cmds={{"Z","THRUST"},{"S","BRAKE"},{"V","VIEW"},{"RMB","LOOK"},{"R","RETURN"}}
  elseif data[17] then cmds[5]={"O","LAND"} end
  if data[6]=="TOUCHDOWN" then cmds={} end
  for j,row in commands do
   local spec=cmds[j]
   row[1].Visible=spec~=nil row[2].Visible=spec~=nil
   if spec then row[1].Text=spec[1] row[2].Text=spec[2] end
  end
  helper.Text=ready and "START ENGINE    /    O" or (data[14]==false and "RISE   >   OPEN GATE   >   THRUST" or "V  VIEW    RMB  LOOK    HOLD R  RETURN")
  if near and data[16] and data[16]>300 then helper.Text="GATE RANGE   /   300 SU" end
  if data[17] then helper.Text="O  LAND    /    S  BRAKE    /    RMB  LOOK" end
  if data[6]=="TOUCHDOWN" then helper.Text="AUTOMATIC LANDING" end
  for i,t in values do
   local hp=data[i+2]
   t[1].Text=t[3].."  "..hp t[2].Size=UDim2.fromOffset(1.28*hp,5)
   t[2].BackgroundColor3=C(hp<45 and "ff7453" or mint)
  end
  local k=1-math.exp(-15*dt)
  pitch+=(math.clamp(delta.Y*.018,-.34,.34)-pitch)*k
  roll+=(math.clamp(delta.X*.017,-.29,.29)-roll)*k
  lever+=((data[9] and -.6 or gas and 1 or 0)-lever)*k
  for _,s in {-1,1} do
   local id=s==1 and "R" or "L"
   local base=cam*F(s*.81,-1.03,-1.38)
   local stick=base*A(s==1 and pitch or .49*lever-.17,0,s==1 and -roll or 0)
   local grip=stick*F(0,.39,0)
   kit.draw(id.."shoulder",cam*F(s*.68,-.58,.29),V(.5,.46,.54),"b6c1bd",true)
   kit.draw(id.."joint",base*F(0,.13,0),V(.29,.26,.29),"b27a4d",true)
   kit.draw(id.."stick",grip,V(.144,.56,.154),"172633")
   kit.draw(id.."button",grip*F(0,.31,0),V(.135,.076,.135),s==1 and gold or mint)
   local palm=grip*F(s*.127,0,.088)*A(0,s*.49,-s*1.57)
   kit.hand(id,palm,{open=0,curl=.94,thumb=.32})
   local cuff=palm*F(0,0,.37)
   kit.draw(id.."cuff",cuff,V(.44,.45,.17),"b27a4d")
   kit.link(id.."sleeve",(cam*F(s*.75,-.72,.24)).Position,cuff.Position,.42,.46,"b6c1bd",cam.UpVector)
  end
 end
 return draw,function()model.Parent=nil end
end
-- North is world -Z. Scale includes the ship and the clear approach outside the rock.
function D.navigation(gui)
 local mint,gold,white,grid="81f1dc","ffc675","e1eff4","305362"
 local function box(parent,x,y,w,h,hex,r)
  local p=Instance.new("Frame")
  p.AnchorPoint=Vector2.new(.5,.5) p.Position=UDim2.fromOffset(x,y)
  p.Size=UDim2.fromOffset(w,h) p.BackgroundColor3=C(hex) p.BorderSizePixel=0
  if r then Instance.new("UICorner",p).CornerRadius=UDim.new(0,r) end
  p.Parent=parent return p
 end
 local function label(parent,x,y,w,str,color,size)
  local l=Instance.new("TextLabel")
  l.AnchorPoint=Vector2.new(.5,.5) l.Position=UDim2.fromOffset(x,y)
  l.Size=UDim2.fromOffset(w,20) l.BackgroundTransparency=1
  l.Font=Enum.Font.Code l.Text=str l.TextSize=size or 13 l.TextColor3=C(color)
  l.TextStrokeTransparency=.55 l.Parent=parent return l
 end
 local function outline(p,hex,w)
  local s=Instance.new("UIStroke",p) s.Color=C(hex) s.Thickness=w or 1
 end
 local map=box(gui,0,0,202,252,"081824",12)
 map.Name="Aster navigation" map.AnchorPoint=Vector2.new(1,0) map.Position=UDim2.new(1,-16,0,18)
 map.BackgroundTransparency=.12 outline(map,grid)
 local scale=Instance.new("UIScale",map)
 label(map,58,18,98,"ASTER  /  01",mint,14)
 label(map,164,18,60,"M  MAP",white)
 box(map,101,34,172,1,grid)
 local chart=box(map,101,124,164,164,"081824",82)
 for _,size in {164,110,56} do
  local ring=box(chart,82,82,size,size,grid,size)
  ring.BackgroundTransparency=1 outline(ring,grid)
 end
 for i=0,31 do
  local a=i*math.pi/16
  box(chart,82+79*math.sin(a),82-79*math.cos(a),1,i%4==0 and 8 or 3,i%4==0 and mint or grid).Rotation=math.deg(a)
 end
 box(chart,82,82,154,1,grid) box(chart,82,82,1,154,grid)
 label(chart,82,11,16,"N",white,12)
 local rock=box(chart,82,82,100,100,grid) rock.BackgroundTransparency=1
 local zoom=Instance.new("UIScale",rock)
 for _,v in {{50,50,91,67,13,-12,"41576a"},{50,47,78,78,21,24,"536c79"},{57,51,77,64,18,-34,"617c87"},{46,46,74,67,21,16,"536c79"},{36,55,18,16,10,0,"334b60"},{61,61,12,10,5,0,"3b5366"},{49,30,10,11,6,0,"334b60"}} do
  box(rock,v[1],v[2],v[3],v[4],v[7],v[5]).Rotation=v[6]
 end
 local dome=box(rock,50,50,76,76,mint,38) dome.BackgroundTransparency=.93 outline(dome,mint)
 local track={}
 for i=1,8 do track[i]=box(chart,0,0,2,2,gold,1) end
 local pin=box(chart,0,0,8,8,gold,1) pin.Rotation=45 outline(pin,"182535",2)
 local ship=box(chart,0,0,16,16,white) ship.BackgroundTransparency=1
 for _,s in {-1,1} do box(ship,8+s*3,8,3,14,mint,2).Rotation=-s*28 end
 box(ship,8,10,3,3,white)
 local range=label(map,101,219,196,"",white)
 local hint=label(map,101,238,196,"",gold)
 local guide=box(gui,0,0,14,14,gold) guide.Name="Approach waypoint" guide.BackgroundTransparency=1
 local diamond=box(guide,7,7,11,11,gold,1) diamond.Rotation=45 diamond.BackgroundTransparency=.75 outline(diamond,gold,2)
 local arrow=label(guide,7,7,32,">",gold,25)
 local distance=label(guide,7,28,164,"",gold,14)
 local visible,pinned=true,false
 local function toggle(key)
  if key==Enum.KeyCode.M then visible=not visible else pinned=not pinned visible=true end
 end
 local function update(cam,pose)
  local size=cam.ViewportSize
  scale.Scale=math.clamp(math.min(size.X/1280,size.Y/790),.62,1)
  map.Visible=visible
  local bay=pl:GetAttribute("Bay") or 1
  local approach=V((bay-6.5)*56,1551,-930)
  local p=pose.Position
  local d=(approach-p).Magnitude
  local factor=69/math.max(1120,math.sqrt(p.X*p.X+p.Z*p.Z))
  zoom.Scale=math.max(.15,14*factor)
  local a=Vector2.new(p.X,p.Z)*factor
  local b=Vector2.new(approach.X,approach.Z)*factor
  ship.Position=UDim2.fromOffset(82+a.X,82+a.Y)
  ship.Rotation=math.deg(math.atan2(pose.LookVector.X,-pose.LookVector.Z))
  pin.Position=UDim2.fromOffset(82+b.X,82+b.Y) pin.Visible=pinned
  for i,t in track do
   t.Visible=pinned
   local q=a:Lerp(b,i/9)
   t.Position=UDim2.fromOffset(82+q.X,82+q.Y)
  end
  range.Text=pinned and string.format("APP %02d   %d SU",bay,math.round(d)) or string.format("ASTER   %d SU",(p-V(0,1588,0)).Magnitude)
  hint.Text=pinned and "N  CLEAR WAYPOINT" or "N  PIN APPROACH"
  guide.Visible=pinned
  if not pinned then return end
  local rel=cam.CFrame:PointToObjectSpace(approach)
  local delta=Vector2.new(rel.X,-rel.Y)
  local half=size*.5
  local projected=delta*(half.Y/math.tan(math.rad(cam.FieldOfView*.5))/math.max(.01,-rel.Z))
  local sx,sy=math.max(1,half.X-96),math.max(1,half.Y-88)
  local edge=rel.Z>=0 or math.abs(projected.X)>sx or math.abs(projected.Y)>sy
  if edge then
   if delta.Magnitude<.001 then delta=Vector2.xAxis end
   projected=delta/math.max(math.abs(delta.X)/sx,math.abs(delta.Y)/sy)
   arrow.Rotation=math.deg(math.atan2(delta.Y,delta.X))
  end
  arrow.Visible=edge diamond.Visible=not edge
  local pos=half+projected
  guide.Position=UDim2.fromOffset(pos.X,pos.Y)
  distance.Text=d<40 and "APPROACH REACHED" or string.format("APP %02d  %d SU",bay,math.round(d))
 end
 return update,toggle
end
return D
