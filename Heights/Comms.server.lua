local remote=Instance.new("RemoteEvent")
remote.Name="CrewSignals" remote.Parent=game.ReplicatedStorage
local S=require(game:GetService("StarterPlayer").StarterPlayerScripts:WaitForChild("Signals"))
local elapsed=0
game:GetService("RunService").Heartbeat:Connect(function(dt)
 elapsed+=dt
 if elapsed<1/20 then return end
 elapsed%=1/20
 S.update(true)
end)
local last={}
game.Players.PlayerRemoving:Connect(function(p)last[p]=nil end)
remote.OnServerEvent:Connect(function(pl,id)
 if type(id)~="number" or id%1~=0 or id<1 or id>24 then return end
 local c=pl.Character local r=c and c.PrimaryPart
 if not r or not c:GetAttribute("CheckedIn") or c:GetAttribute("Flying") or c:GetAttribute("Piloting") then return end
 local now=workspace:GetServerTimeNow()
 if now<(last[pl] or 0) then return end
 local isSound=(id>=12 and id<=17)
 last[pl]=now+(isSound and 2.5 or 1.65)
 if not isSound then S.play(pl,id,now) end
 for _,other in game.Players:GetPlayers() do
  local root=other.Character and other.Character.PrimaryPart
  if root and (r.Position-root.Position).Magnitude<=85 then remote:FireClient(other,pl,id,now) end
 end
end)
