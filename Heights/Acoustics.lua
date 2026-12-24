local A={}
local sound=game:GetService("SoundService")
local debris=game:GetService("Debris")
local tween=game:GetService("TweenService")
local group=Instance.new("SoundGroup",sound)
group.Name="Aster soundscape"
local samples={air="action_falling.ogg",tone="volume_slider.ogg",thud="action_jump_land.mp3",step="action_footsteps_plastic.mp3",splash="impact_water.mp3",bang="impact_explosion_03.mp3",swim="action_swim.mp3",click="action_get_up.mp3"}
function A.mute()group.Volume=group.Volume==0 and 1 or 0 return group.Volume==0 end
local ttsOut
local function getTtsOut()
 if ttsOut and ttsOut.Parent then return ttsOut end
 local out=Instance.new("AudioDeviceOutput")
 out.Name="AsterTTSOutput"
 out.Parent=workspace
 ttsOut=out
 return out
end
function A.voice(source,id,vol,rate,duration,range)
 local sample=samples[id]
 if not sample then return end
 local cam=workspace.CurrentCamera
 if source and (not source.Parent or (cam and (source.Position-cam.CFrame.Position).Magnitude>(range or 40))) and duration then return end
 local a=Instance.new("Sound")
 a.SoundGroup=group a.SoundId="rbxasset://sounds/"..sample
 a.Volume=vol a.PlaybackSpeed=rate a.RollOffMinDistance=4 a.RollOffMaxDistance=range or 40
 a.RollOffMode=Enum.RollOffMode.Linear a.Looped=not duration or id=="air"
 a.Parent=source or sound a:Play()
 if duration then
  tween:Create(a,TweenInfo.new(duration,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Volume=0}):Play()
  debris:AddItem(a,duration+.08)
 end
 return a
end
local v=A.voice
function A.steam(part)
 v(part,"air",.23,1.64,.94,54) v(part,"thud",.16,.83,.44,54)
end
function A.board(part,id,start)
 if not part or not part.Parent then return end
 local function cue(t,kind,vol,pitch,len)
  task.delay(math.max(0,start+t-workspace:GetServerTimeNow()),function()
   if part.Parent then v(part,kind,vol,pitch,len,34) end
  end)
 end
 if id==10 then
  for i=0,4 do cue(.46+i*.4,"thud",.32,1.72+i*.06,.155) cue(.46+i*.4,"step",.22,2.4,.09) end
 elseif id==11 then
  cue(.22,"tone",.18,1,.22) cue(.41,"tone",.18,1.52,.46)
  local cam=workspace.CurrentCamera
  if group.Volume>0 and cam and (part.Position-cam.CFrame.Position).Magnitude<26 then
   task.spawn(function()
    pcall(function()
     local out=getTtsOut()
     local src=Instance.new("AudioTextToSpeech",out)
     src.VoiceId="1" src.Text="Woohoo!" src.Volume=.42
     local wire=Instance.new("Wire",out) wire.SourceInstance=src wire.TargetInstance=out
     debris:AddItem(src,4) debris:AddItem(wire,4)
     src:Play()
    end)
   end)
  end
 elseif id==12 then
  for i=0,2 do cue(i*.2,"tone",.32,i==2 and 1.28 or .64,.37) end
 elseif id==13 then cue(0,"air",.32,1.74,1.25) cue(.14,"thud",.21,.6,.51)
 elseif id==14 then
  for i=0,6 do cue(i*.08,"tone",.19,2.1-i*.22,.14) end
 elseif id==15 then
  for i,k in {1,1.26,1.5,2} do cue(i*.11,"tone",.19,k,.32) end
 elseif id==16 then cue(0,"bang",.13,.53,1.3) cue(.12,"air",.19,.67,1.48)
 elseif id==17 then
  for i,k in {1,.84,.75,.5} do cue(i*.16,"tone",.21,k,.39) end
 elseif id==18 then
  -- Rhythmic 6-7 weighing/bounce chime
  cue(.18,"tone",.16,1.18,.14) cue(.46,"tone",.18,1.34,.18)
  cue(.78,"tone",.16,1.18,.14) cue(1.06,"tone",.18,1.34,.18)
 elseif id==23 then
  -- Soft fist bump thud
  cue(.45,"thud",.20,1.4,.14)
 end
end
local tracks={{0,7,10,14,12,10,7,3,5,12,15,19,17,12,10,7},{0,12,7,3,10,7,15,12,-2,10,5,2,8,7,3,2}}
local radio=0
function A.tune(n)
 radio+=1 local token=radio
 if not tracks[n] then return end
 task.spawn(function()
  local tick=0
  while token==radio do
   local key=tracks[n][tick%16+1]
   if tick%4==0 then v(nil,"tone",.067,.36*2^(key/12),1.2) end
   if n==2 and tick%2==0 then v(nil,"thud",.064,.69,.23) end
   v(nil,"tone",.063,.74*2^(key/12),.52)
   task.wait(n==1 and .39 or .19) tick+=1
  end
 end)
end
return A
