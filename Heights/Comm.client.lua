local pl=game.Players.LocalPlayer
local remote=game.ReplicatedStorage:WaitForChild("CrewSignals")
local S=require(script.Parent:WaitForChild("Signals"))
local A=require(script.Parent:WaitForChild("Acoustics"))
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local prompts=game:GetService("ProximityPromptService")
local C=Color3.fromHex
local gui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
gui.ResetOnSpawn=false gui.DisplayOrder=20 gui.Enabled=false
local panel=Instance.new("Frame",gui)
panel.Size=UDim2.fromOffset(586,398) panel.AnchorPoint=Vector2.new(.5,.5) panel.Position=UDim2.fromScale(.5,.53)
panel.BorderSizePixel=0 panel.BackgroundColor3=C("0a161f")
local scale=Instance.new("UIScale",panel)
local function text(x,y,w,h,t,action)
 local a=Instance.new(action and "TextButton" or "TextLabel",panel)
 a.Position=UDim2.fromOffset(x,y) a.Size=UDim2.fromOffset(w,h)
 a.Text=t a.Font=Enum.Font.GothamMedium a.TextSize=16 a.TextColor3=C("ebeee8")
 a.BorderSizePixel=0 a.BackgroundColor3=C("203540")
 if action then
  a.Modal=true a.Activated:Connect(action)
  a.MouseEnter:Connect(function()a.BackgroundColor3=C("316061")end)
  a.MouseLeave:Connect(function()a.BackgroundColor3=C("203540")end)
 else a.BackgroundTransparency=1 end
 return a
end
local heading=text(14,12,470,40,"")
heading.TextColor3=C("83eee1")
local pages={{"Thumbs up","Thumbs down","Rock","Paper","Scissors","Wave","Point","Me","So-so","Clap","Celebrate","Soundboard  >"},
 {"Air horn","Steam","Laser","Level up","Blast","Wrong answer","Drift FM","Pulse FM","Stop music","Mute effects","Hand signals  >","Close"}}
local page,icon,mouse,cooldown=1,true,nil,0
local buttons={}
local function close()
 if not gui.Enabled then return end
 gui.Enabled=false input.MouseIconEnabled=icon input.MouseBehavior=mouse
 prompts.Enabled=true pl:SetAttribute("CommsOpen",nil)
end
local function show(n)
 if not gui.Enabled then
  icon=input.MouseIconEnabled mouse=input.MouseBehavior
  gui.Enabled=true prompts.Enabled=false pl:SetAttribute("CommsOpen",true)
 end
 page=n
 heading.Text=page==1 and "G    /    HAND SIGNALS       +       H    AUDIO" or "H    /    CREW AUDIO       +       G    HANDS"
 for j,b in buttons do b.Text=(j<11 and (j%10).."    " or "")..pages[n][j] end
end
local function selectSlot(j)
 if page==1 and j==12 then show(2) return end
 if page==2 then
  if j==11 then show(1) return end
  if j==12 then close() return end
  if j==10 then pages[2][10]=A.mute() and "Unmute effects" or "Mute effects" show(2) return end
  if j>=7 then A.tune(j-6) close() return end
 end
 if os.clock()<cooldown then return end
 cooldown=os.clock()+(page==1 and 1.7 or 2.55)
 remote:FireServer(page==1 and j or j+11)
 close()
end
text(492,13,72,37,"X",close)
for j=1,12 do
 buttons[j]=text(19+(j-1)%3*185,65+math.floor((j-1)/3)*68,177,59,"",function()selectSlot(j)end)
end
local status=text(12,338,562,44,"")
status.TextColor3=C("efbd83")
local function allowed()
 local c=pl.Character local cam=workspace.CurrentCamera
 return c and c:GetAttribute("CheckedIn") and not c:GetAttribute("Flying") and not pl:GetAttribute("Editing") and cam and cam.CameraType==Enum.CameraType.Custom and pl:GetAttribute("Faction")
end
input.InputBegan:Connect(function(key,used)
 if used or input:GetFocusedTextBox() then return end
 local k=key.KeyCode.Name
 if k=="G" or k=="H" then
  local n=k=="G" and 1 or 2
  if gui.Enabled and n==page then close() elseif allowed() and (gui.Enabled or prompts.Enabled) then show(n) end
 elseif gui.Enabled then
  if k=="X" then close() return end
  local j=table.find({"One","Two","Three","Four","Five","Six","Seven","Eight","Nine","Zero","Minus"},k)
  if j then selectSlot(j) end
 end
end)
remote.OnClientEvent:Connect(function(player,n,start)
 if not player or not player.Character or not player.Character.PrimaryPart then return end
 if n<=11 then S.play(player,n,start) end
 if n>=10 then A.board(player.Character.PrimaryPart,n,start) end
end)
run:BindToRenderStep("CrewComms",Enum.RenderPriority.Camera.Value+18,function()
 S.update()
 if not gui.Enabled then return end
 if not allowed() then close() return end
 local size=workspace.CurrentCamera.ViewportSize
 scale.Scale=math.min(1.2,size.X/620,size.Y/460)
 input.MouseIconEnabled=true input.MouseBehavior=Enum.MouseBehavior.Default
 status.Text=os.clock()<cooldown and "Channel busy    /    "..string.format("%.1f s",cooldown-os.clock()) or (page==1 and "Nearby crew can see your signals     /     X close" or "Effects nearby     /     Radio in your headset only")
end)
pl.CharacterRemoving:Connect(close)
