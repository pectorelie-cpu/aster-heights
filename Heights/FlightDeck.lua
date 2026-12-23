local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pl=game.Players.LocalPlayer
local D={}
function D.new(canopy)
 local model=Instance.new("Model")
 local kit=require(script.Parent:WaitForChild("Awakening")).suit(model)
 local screen=Instance.new("Part")
 screen.Name="Projected instruments" screen.Size=V(5.2,2.83,.012)
 screen.Anchored=true screen.CanCollide=false screen.CanTouch=false screen.CanQuery=false
 screen.Transparency=1 screen.CFrame=F(0,0,-2.62) screen.Parent=canopy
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
 local command=tile(342,555,516,38,gold,"O  LAUNCH     V  VIEW     X  EXIT",21)
 local pitch,roll,lever=0,0,0
 local function draw(cam,data,delta,gas,dt,visible,ready)
  if not visible then model.Parent=nil return end
  if not model.Parent then kit.style() model.Parent=workspace end
  mode.Text=ready and "01    /    FLIGHT READY" or "01    /    "..data[6]
  speed.Text=string.format("%03d",math.round(data[2].Magnitude))
  throttle.Text=gas and "THRUST" or "IDLE"
  command.Text=ready and "O  LAUNCH     V  VIEW     X  EXIT" or "Z  THRUST     V  VIEW     R  RECOVER"
  for i,t in values do
   local hp=data[i+2]
   t[1].Text=t[3].."  "..hp t[2].Size=UDim2.fromOffset(1.28*hp,5)
   t[2].BackgroundColor3=C(hp<45 and "ff7453" or mint)
  end
  local k=1-math.exp(-15*dt)
  pitch+=(math.clamp(delta.Y*.018,-.34,.34)-pitch)*k
  roll+=(math.clamp(delta.X*.017,-.29,.29)-roll)*k
  lever+=((gas and 1 or 0)-lever)*k
  for _,s in {-1,1} do
   local id=s==1 and "R" or "L"
   local base=cam*F(s*.81,-1.03,-1.38)
   local stick=base*A(s==1 and pitch or .49*lever-.17,0,s==1 and -roll or 0)
   local grip=stick*F(0,.39,0)
   kit.draw(id.."plinth",base,V(.43,.29,.53),"192637")
   kit.draw(id.."joint",base*F(0,.13,0),V(.29,.26,.29),"b27a4d",true)
   kit.draw(id.."stick",grip,V(.144,.56,.154),"172633")
   kit.draw(id.."button",grip*F(0,.31,0),V(.135,.076,.135),s==1 and gold or mint)
   local palm=grip*F(s*.127,0,.088)*A(0,s*.49,-s*1.57)
   kit.hand(id,palm,{open=0,curl=.94,thumb=.32})
   local cuff=palm*F(0,0,.37)
   kit.draw(id.."cuff",cuff,V(.44,.45,.17),"b27a4d")
   kit.link(id.."sleeve",(cam*F(s*.85,-.91,-.36)).Position,cuff.Position,.42,.46,"b6c1bd",cam.UpVector)
  end
 end
 return draw,function()model.Parent=nil end
end
return D
