-- ShipWeapons.lua
-- Server-side weapons, turrets, artificial gravity, 3D pressurization, doors,
-- landing gear, proximity sensors, docking connectors, alarms, and heavy industry
-- for Aster Heights capital ships and stations.
-- Compatible with both Roblox Studio and standalone Luau (tools/luau.exe).
-- Zero HttpService dependency. Pure Luau math helpers (no raw .Magnitude/.Unit/:Dot/:Lerp).

local SW = {}

local hasRoblox = (Instance ~= nil) and (Enum ~= nil)
local V = (Vector3 ~= nil) and Vector3.new or function(x, y, z) return {X = x, Y = y, Z = z, x = x, y = y, z = z} end
local CF = (CFrame ~= nil) and CFrame.new or nil
local CFA = (CFrame ~= nil) and CFrame.Angles or nil
local C3 = (Color3 ~= nil) and Color3.fromHex or nil

local CB
if script and script.Parent then
 local ok, mod = pcall(function() return require(script.Parent.CapitalBlocks) end)
 if ok and type(mod) == "table" then CB = mod end
end
if not CB then
 local ok, mod = pcall(function() return require("./CapitalBlocks") end)
 if ok and type(mod) == "table" then CB = mod end
end
if not CB then
 local ok, mod = pcall(function() return require("./Heights/CapitalBlocks") end)
 if ok and type(mod) == "table" then CB = mod end
end
if not CB then
 local ok, mod = pcall(function() return require("Heights/CapitalBlocks") end)
 if ok and type(mod) == "table" then CB = mod end
end
if not CB then
 local ok, mod = pcall(function() return require("CapitalBlocks") end)
 if ok and type(mod) == "table" then CB = mod end
end

local CELL = (CB and CB.CELL) or 3

local P_CENTER = V(0, 2200, -10000)
local P_RAD = 560
local PLANET_VOLUMES = {
 {center = V(0, 2200, -10000), radius = 560, atmo = 720},
 {center = V(-6500, 2400, -6800), radius = 500, atmo = 680},
 {center = V(19500, 3400, -19500), radius = 1050, atmo = 1320},
 {center = V(-25500, 4200, -24500), radius = 1280, atmo = 1600},
 {center = V(26500, 5200, 26500), radius = 1450, atmo = 1820},
}
local SELL_PRICES = {
 Ore = 5, Coffee = 4, RoastedCoffee = 12, GroundCoffee = 24, InfusedCoffee = 52, RefinedAlloy = 20,
 AlbaRaw = 5, AlbaRoasted = 85, AlbaGround = 170, AlbaInfused = 340,
 JavaRaw = 9, JavaRoasted = 155, JavaGround = 310, JavaInfused = 620,
 CryoRaw = 18, CryoRoasted = 320, CryoGround = 640, CryoInfused = 1280,
 PyroRaw = 32, PyroRoasted = 560, PyroGround = 1120, PyroInfused = 2240,
 AetherRaw = 55, AetherRoasted = 950, AetherGround = 1900, AetherInfused = 3800,
}
if hasRoblox then
 local okO, orig = pcall(function()
  return require(game.ReplicatedStorage.Origins)
 end)
 if okO and type(orig) == "table" then
  if type(orig.planet) == "table" then
   local p = orig.planet
   P_CENTER = V(p.center[1], p.center[2], p.center[3])
   P_RAD = p.radius or P_RAD
  end
  if type(orig.planets) == "table" then
   local loaded = {}
   for _, p in ipairs(orig.planets) do
    if type(p) == "table" and type(p.center) == "table" then
     table.insert(loaded, {center = V(p.center[1], p.center[2], p.center[3]), radius = p.radius or 500, atmo = p.atmo or 680})
    end
   end
   if #loaded > 0 then PLANET_VOLUMES = loaded end
  end
  if type(orig.commodities) == "table" then
   for _, it in ipairs(orig.commodities) do
    if type(it) == "table" and it.key and type(it.sell) == "number" then
     SELL_PRICES[it.key] = it.sell
    end
   end
  end
  if type(orig.coffeeGrades) == "table" then
   for _, it in ipairs(orig.coffeeGrades) do
    if type(it) == "table" and it.key and type(it.sellPerKg) == "number" then
     SELL_PRICES[it.key] = it.sellPerKg
    end
   end
  end
 end
end
local function loadPricesIfMissing()
 if not hasRoblox then return end
 local okO, orig = pcall(function()
  return require(game.ReplicatedStorage.Origins)
 end)
 if okO and type(orig) == "table" then
  if type(orig.commodities) == "table" then
   for _, it in ipairs(orig.commodities) do
    if type(it) == "table" and it.key and type(it.sell) == "number" then
     SELL_PRICES[it.key] = it.sell
    end
   end
  end
  if type(orig.coffeeGrades) == "table" then
   for _, it in ipairs(orig.coffeeGrades) do
    if type(it) == "table" and it.key and type(it.sellPerKg) == "number" then
     SELL_PRICES[it.key] = it.sellPerKg
    end
   end
  end
 end
end
loadPricesIfMissing()

-- === PURE LUAU VECTOR HELPERS ===
local function vx(v) return v.X ~= nil and v.X or v.x or 0 end
local function vy(v) return v.Y ~= nil and v.Y or v.y or 0 end
local function vz(v) return v.Z ~= nil and v.Z or v.z or 0 end

local function vadd(a, b)
 return V(vx(a) + vx(b), vy(a) + vy(b), vz(a) + vz(b))
end

local function vsub(a, b)
 return V(vx(a) - vx(b), vy(a) - vy(b), vz(a) - vz(b))
end

local function vscale(a, s)
 return V(vx(a) * s, vy(a) * s, vz(a) * s)
end

local function vdot(a, b)
 return vx(a) * vx(b) + vy(a) * vy(b) + vz(a) * vz(b)
end

local function mag(v)
 local x, y, z = vx(v), vy(v), vz(v)
 return math.sqrt(x * x + y * y + z * z)
end

local function unit(v)
 local m = mag(v)
 if m > 1e-5 then
  return V(vx(v) / m, vy(v) / m, vz(v) / m)
 end
 return V(0, 0, -1)
end

local function vdist(a, b)
 return mag(vsub(a, b))
end

local function rotXZ(dx, dz, rot)
 rot = (rot or 0) % 4
 if rot == 1 then return dz, -dx
 elseif rot == 2 then return -dx, -dz
 elseif rot == 3 then return -dz, dx
 end
 return dx, dz
end

local function unpackBlock(blk)
 if blk.kind ~= nil then
  return blk.x or 0, blk.y or 0, blk.z or 0, blk.kind, (blk.rot or 0) % 4
 end
 return blk[1] or 0, blk[2] or 0, blk[3] or 0, blk[4], (blk[5] or 0) % 4
end

local function blockBounds(blk)
 if CB and CB.bounds then
  return CB.bounds(blk)
 end
 local x, y, z = unpackBlock(blk)
 return x, x, y, y, z, z
end

local function isAlive(hp, idx)
 if not hp then return true end
 local v = hp[idx]
 return v == nil or v > 0
end

local function setColorHex(part, hex)
 if not part then return end
 if C3 then
  local ok, c = pcall(C3, hex)
  if ok then
   pcall(function() part.Color = c end)
   return
  end
 end
 part.Color = hex
end

local function getAttr(inst, name)
 if inst and inst.GetAttribute then
  local ok, v = pcall(function() return inst:GetAttribute(name) end)
  if ok then return v end
 end
 return nil
end

local function setAttr(inst, name, val)
 if inst and inst.SetAttribute then
  pcall(function() inst:SetAttribute(name, val) end)
 end
end

local function getChildrenSafe(inst)
 if not inst then return {} end
 if inst.GetChildren then
  local ok, list = pcall(function() return inst:GetChildren() end)
  if ok and type(list) == "table" then return list end
 end
 return {}
end

local function getBuildPivot(b)
 if not (b and b.build) then return nil end
 if b.build.GetPivot then
  local ok, cf = pcall(function() return b.build:GetPivot() end)
  if ok and cf then return cf end
 end
 if b.build.WorldPivot then return b.build.WorldPivot end
 return nil
end

local function cfToWorldPoint(cf, localPos)
 if not cf then return localPos end
 if type(cf) == "userdata" or (type(cf) == "table" and cf.PointToWorldSpace) then
  local ok, p = pcall(function() return cf:PointToWorldSpace(localPos) end)
  if ok and p then return p end
  local ok2, p2 = pcall(function() return cf * localPos end)
  if ok2 and p2 then return p2 end
 end
 if type(cf) == "table" and cf.Position then
  return vadd(cf.Position, localPos)
 end
 return localPos
end

local function cfToObjectPoint(cf, worldPos)
 if not cf then return worldPos end
 if type(cf) == "userdata" or (type(cf) == "table" and cf.PointToObjectSpace) then
  local ok, p = pcall(function() return cf:PointToObjectSpace(worldPos) end)
  if ok and p then return p end
 end
 if type(cf) == "table" and cf.Position then
  return vsub(worldPos, cf.Position)
 end
 return worldPos
end

local function cfToWorldVec(cf, localVec)
 if not cf then return localVec end
 if type(cf) == "userdata" or (type(cf) == "table" and cf.VectorToWorldSpace) then
  local ok, v = pcall(function() return cf:VectorToWorldSpace(localVec) end)
  if ok and v then return v end
 end
 return localVec
end

local function cfToObjectVec(cf, worldVec)
 if not cf then return worldVec end
 if type(cf) == "userdata" or (type(cf) == "table" and cf.VectorToObjectSpace) then
  local ok, v = pcall(function() return cf:VectorToObjectSpace(worldVec) end)
  if ok and v then return v end
 end
 return worldVec
end

local function decodeWiring(raw)
 if type(raw) ~= "string" or raw == "" then return nil end
 local out = {}
 for entry in string.gmatch(raw, "[^;]+") do
  local s, d, c = string.match(entry, "^(%d+):(%d+):(%d+)$")
  if s and d and c then
   out[#out + 1] = {tonumber(s), tonumber(d), tonumber(c)}
  end
 end
 return #out > 0 and out or nil
end

local function getLinks(b)
 if not b then return nil end
 if type(b.links) == "table" and #b.links > 0 then
  return b.links
 end
 local raw = getAttr(b.build, "Wiring")
 if type(raw) == "string" and raw ~= "" then
  return decodeWiring(raw)
 end
 return nil
end

local function wrapAngle(a)
 return ((a + math.pi) % (2 * math.pi)) - math.pi
end

local function safePlayersList(players)
 if type(players) == "table" then return players end
 if hasRoblox and game and game.Players and game.Players.GetPlayers then
  local ok, list = pcall(function() return game.Players:GetPlayers() end)
  if ok and type(list) == "table" then return list end
 end
 return {}
end

local function getCharRootAndHum(player)
 local char = player and player.Character
 if not char then return nil, nil, nil end
 local root = char.PrimaryPart
 if not root and char.FindFirstChild then
  root = char:FindFirstChild("HumanoidRootPart")
 end
 local hum = nil
 if char.FindFirstChildOfClass then
  hum = char:FindFirstChildOfClass("Humanoid")
 elseif char.FindFirstChild then
  hum = char:FindFirstChild("Humanoid")
 end
 return char, root, hum
end

local function readAttrNum(inst, key)
 if inst and inst.GetAttribute then
  local ok, val = pcall(function() return inst:GetAttribute(key) end)
  if ok and type(val) == "number" then return val end
 end
 return 0
end

local function writeAttr(inst, key, val)
 if inst and inst.SetAttribute then
  pcall(function() inst:SetAttribute(key, val) end)
 end
end

local function collectParts(b)
 local byMod = {}
 local children = getChildrenSafe(b and b.build)
 for _, child in ipairs(children) do
  local mod = getAttr(child, "Module")
  if type(mod) == "number" then
   local list = byMod[mod]
   if not list then
    list = {}
    byMod[mod] = list
   end
   list[#list + 1] = child
  end
  if child.GetDescendants then
   local ok, desc = pcall(function() return child:GetDescendants() end)
   if ok and type(desc) == "table" then
    for _, d in ipairs(desc) do
     local dmod = getAttr(d, "Module")
     if type(dmod) == "number" then
      local list = byMod[dmod]
      if not list then
       list = {}
       byMod[dmod] = list
      end
      list[#list + 1] = d
     end
    end
   end
  end
 end
 return byMod
end

local function updateStatusLeds(sess, hp)
 local pressOk = sess.pressurized and not (sess.pressInfo and sess.pressInfo.breached)
 local alarmOn = sess.breachAlert == true or (sess.pressInfo and sess.pressInfo.breached == true)
 local ventHex = pressOk and "66e896" or "ff4d4d"
 local alarmHex = alarmOn and "ff4d4d" or "4d3828"

 for idx, v in pairs(sess.vents) do
  if isAlive(hp, idx) then
   for _, led in ipairs(v.leds) do
    setColorHex(led, ventHex)
   end
  end
 end

 for idx, bs in pairs(sess.breachSensors) do
  if isAlive(hp, idx) then
   for _, led in ipairs(bs.leds) do
    setColorHex(led, alarmHex)
   end
  end
 end
end

local AMMO_STORAGE_BONUS = {
 [8] = 150,
 [78] = 600,
 [92] = 100,
 [93] = 400,
 [116] = 150,
 [117] = 180,
 [118] = 400,
 [119] = 650,
 [120] = 1200,
 [121] = 200,
 [153] = 1200,
}

local ROASTER_BATCH_FALLBACK = {
 [13] = 1,
 [94] = 5,
 [156] = 6,
 [157] = 12,
 [158] = 25,
}

local INFUSER_BATCH_FALLBACK = {
 [14] = 1,
 [95] = 5,
 [159] = 6,
 [160] = 12,
 [161] = 25,
}

local SHIELD_POWER_FALLBACK = {
 [17] = 0.25,
 [80] = 0.45,
 [167] = 0.50,
 [168] = 0.65,
 [169] = 0.85,
}

local CARGO_CAP_FALLBACK = {
 [8] = 25,
 [92] = 12,
 [93] = 180,
 [116] = 20,
 [117] = 25,
 [118] = 90,
 [119] = 220,
 [120] = 520,
 [121] = 35,
 [153] = 1200,
}

local ACTION_KINDS = {
 [114] = true, -- Espresso Bar
 [122] = true, -- Shower
 [123] = true, -- Toilet
 [124] = true, -- Sink
 [125] = true, -- Jacuzzi
 [136] = true, -- Holo Cinema
 [138] = true, -- Medical Cryo-Pod
}

local RELOAD_DURATION = 1.4

local function weaponMagSize(kind)
 if CB and type(CB.weaponMagSize) == "function" then
  local ok, sz = pcall(CB.weaponMagSize, kind)
  if ok and type(sz) == "number" and sz > 0 then return math.floor(sz) end
 end
 if kind == 69 or kind == 74 then return 24 end
 if kind == 70 or kind == 72 or kind == 75 or kind == 76 then return 10 end
 if kind == 71 or kind == 73 then return 4 end
 if kind == 77 then return 16 end
 return 10
end

local function computeAmmoMax(blocks, hp)
 local total = 120
 for i, blk in ipairs(blocks or {}) do
  if isAlive(hp, i) then
   local _, _, _, kind = unpackBlock(blk)
   local bonus = AMMO_STORAGE_BONUS[kind]
   if bonus then total += bonus end
  end
 end
 return total
end

local function syncTotalAmmo(sess, b, t, force, hp)
 if not sess then return end
 local useHp = hp or sess.lastHp
 local sumMag = 0
 local sumMagMax = 0
 local anyReloading = false

 for idx, tur in pairs(sess.turrets or {}) do
  if isAlive(useHp, idx) then
   sumMag += tur.mag or 0
   sumMagMax += tur.magMax or 0
   if (tur.reloadUntil or 0) > 0 then anyReloading = true end
  end
 end
 for idx, wpn in pairs(sess.weapons or {}) do
  if isAlive(useHp, idx) then
   sumMag += wpn.mag or 0
   sumMagMax += wpn.magMax or 0
   if (wpn.reloadUntil or 0) > 0 then anyReloading = true end
  end
 end

 local reserve = sess.ammoReserve or 0
 sess.ammo = reserve + sumMag
 sess.ammoMax = (sess.ammoReserveMax or 0) + sumMagMax

 local now = (type(t) == "number") and t or ((os and os.clock and os.clock()) or 0)
 if force or now >= (sess.nextAmmoAttr or 0) then
  sess.nextAmmoAttr = now + 0.2
  local build = (b and b.build) or (sess.buildRef and sess.buildRef.build)
  if build then
   writeAttr(build, "AmmoLoaded", sumMag)
   writeAttr(build, "AmmoMagMax", sumMagMax)
   writeAttr(build, "AmmoReserve", reserve)
   writeAttr(build, "AmmoReserveMax", sess.ammoReserveMax or 0)
   writeAttr(build, "AmmoReloading", anyReloading)
   for idx, tur in pairs(sess.turrets or {}) do
    writeAttr(build, "TurretMag_" .. tostring(idx), tur.mag or 0)
    writeAttr(build, "TurretMax_" .. tostring(idx), tur.magMax or 0)
   end
  end
 end
end

local function filterAliveBlocks(blocks, doorStates, hp)
 local aliveBlocks = {}
 local aliveDoors = {}
 for i, blk in ipairs(blocks or {}) do
  if isAlive(hp, i) then
   local newIdx = #aliveBlocks + 1
   aliveBlocks[newIdx] = blk
   if doorStates and doorStates[i] ~= nil then
    aliveDoors[newIdx] = doorStates[i]
   end
  end
 end
 return aliveBlocks, aliveDoors
end

local function isDrillKind(kind)
 if CB and CB.isDrill then return CB.isDrill(kind) end
 return kind == 9 or kind == 89 or kind == 90 or (kind >= 143 and kind <= 147) or kind == 152
end

local function updateConveyorTelemetry(sess)
 local cv = sess and sess.conveyor
 if cv and type(cv.warnings) == "table" and #cv.warnings > 0 then
  sess.pipeOk = false
  sess.pipeWarnings = cv.warnings
  sess.pipeWarn = (#cv.warnings == 1) and cv.warnings[1] or table.concat(cv.warnings, " | ")
 else
  sess.pipeOk = true
  sess.pipeWarnings = {}
  sess.pipeWarn = nil
 end
end

local function pipeWarn(sess, notify, key, msg, now)
 if not sess then return end
 local tNow = (type(now) == "number") and now or ((os and os.clock and os.clock()) or 0)
 sess.pipeWarnAt = sess.pipeWarnAt or {}
 local last = sess.pipeWarnAt[key]
 if last ~= nil and (tNow - last) < 4.0 then return end
 sess.pipeWarnAt[key] = tNow
 sess.pipeWarn = msg
 local fn = notify or sess.notify
 if type(fn) == "function" then
  pcall(fn, msg)
 end
end

local function recomputeConveyorAlive(blocks, hp)
 if not (CB and CB.computeConveyorGraph) then return nil end
 local aliveBlocks = {}
 local origToNew = {}
 local newToOrig = {}
 for i, blk in ipairs(blocks or {}) do
  if isAlive(hp, i) then
   local newIdx = #aliveBlocks + 1
   aliveBlocks[newIdx] = blk
   origToNew[i] = newIdx
   newToOrig[newIdx] = i
  end
 end
 local raw = CB.computeConveyorGraph(aliveBlocks)
 if not raw then return nil end
 local function remapFed(src)
  local out = {}
  if type(src) == "table" then
   for newIdx, fed in pairs(src) do
    local origIdx = newToOrig[newIdx]
    if origIdx ~= nil then out[origIdx] = fed end
   end
  end
  return out
 end
 local remappedComp = {}
 if type(raw.compOf) == "table" then
  for newIdx, cid in pairs(raw.compOf) do
   local origIdx = newToOrig[newIdx]
   if origIdx ~= nil then remappedComp[origIdx] = cid end
  end
 end
 return {
  compOf = remappedComp,
  networkCount = raw.networkCount,
  drillFed = remapFed(raw.drillFed),
  engineFuelFed = remapFed(raw.engineFuelFed),
  fuelTankFed = remapFed(raw.fuelTankFed),
  o2TankFed = remapFed(raw.o2TankFed),
  roasterFed = remapFed(raw.roasterFed),
  infuserFed = remapFed(raw.infuserFed),
  weaponFed = remapFed(raw.weaponFed),
  refineryFed = remapFed(raw.refineryFed),
  o2GenFed = remapFed(raw.o2GenFed),
  warnings = raw.warnings or {},
  isConnected = function(a, b)
   local na, nb = origToNew[a], origToNew[b]
   if not (na and nb) then return false end
   return raw.isConnected(na, nb)
  end,
  hasSource = function(origIdx, roleSet)
   local ni = origToNew[origIdx]
   if not ni then return false end
   return raw.hasSource(ni, roleSet)
  end,
 }
end

local function updateCargoKgAttr(b)
 if not (b and type(b.shipCargo) == "table") then return end
 local totalG = 0
 for k, v in pairs(b.shipCargo) do
  if type(v) == "number" and v > 0 then
   if string.find(k, "Raw$") or string.find(k, "Roasted$") or string.find(k, "Ground$") or string.find(k, "Infused$") then
    totalG += v
   else
    totalG += v * 1000
   end
  end
 end
 local kg = math.floor(totalG / 10 + 0.5) / 100
 writeAttr(b.build, "ShipCargoKg", kg)
end

local function getStock(b, pl, key)
 local shipAmt = (b and type(b.shipCargo) == "table" and type(b.shipCargo[key]) == "number") and b.shipCargo[key] or 0
 local plAmt = readAttrNum(pl, key)
 return shipAmt + plAmt, shipAmt, plAmt
end

local function takeStock(b, pl, key, amt)
 if amt <= 0 then return true, 0 end
 local total, shipAmt, plAmt = getStock(b, pl, key)
 if total < amt then return false, 0 end
 local fromShip = math.min(shipAmt, amt)
 local fromPl = amt - fromShip
 if fromShip > 0 and b and type(b.shipCargo) == "table" then
  b.shipCargo[key] = shipAmt - fromShip
  updateCargoKgAttr(b)
 end
 if fromPl > 0 then
  writeAttr(pl, key, plAmt - fromPl)
 end
 return true, fromShip
end

local function giveStock(b, pl, key, amt, useShip)
 if amt <= 0 then return end
 if useShip and b and type(b.shipCargo) == "table" then
  b.shipCargo[key] = (b.shipCargo[key] or 0) + amt
  updateCargoKgAttr(b)
 else
  writeAttr(pl, key, readAttrNum(pl, key) + amt)
 end
end

local function runPressurization(sess, b, hp)
 local blocks = (b and b.blocks) or {}
 local doorStates = (b and b.doorStates) or {}
 local prevPressurized = sess.pressurized == true
 local prevBreached = (sess.pressInfo and sess.pressInfo.breached) == true
 local aliveBlocks, aliveDoors = filterAliveBlocks(blocks, doorStates, hp)

 local info
 if CB and CB.computePressurization then
  info = CB.computePressurization(aliveBlocks, aliveDoors)
 else
  info = {
   pressurized = {},
   cellCount = 0,
   sealedPockets = 0,
   ventCount = 0,
   breached = false,
   isCellPressurized = function() return false end,
  }
 end

 sess.pressInfo = info
 local hasEnabledVent = false
 for idx, vent in pairs(sess.vents or {}) do
  if isAlive(hp, idx) and vent.enabled ~= false then
   hasEnabledVent = true
   break
  end
 end
 sess.pressurized = ((info.cellCount or 0) > 0) and hasEnabledVent
 if (prevPressurized and not sess.pressurized) or (info.breached and not prevBreached) then
  sess.breachAlert = true
 elseif sess.pressurized and not info.breached then
  sess.breachAlert = false
 end

 updateStatusLeds(sess, hp)
 return info
end

-- === 1. SESSION INITIALIZATION ===
function SW.newSession(pl, b, cockpitIdx, signal, notify)
 b = b or {blocks = {}}
 b.blocks = b.blocks or {}
 b.doorStates = b.doorStates or {}

 local blocks = b.blocks
 local cBlk = blocks[cockpitIdx]
 local cx, cy, cz = 0, 0, 0
 if cBlk then
  cx, cy, cz = unpackBlock(cBlk)
 end

 local byMod = collectParts(b)
 local pivotCF = getBuildPivot(b)

 local sess = {
  owner = pl,
  ownerId = (pl and pl.UserId) or (b.owner and b.owner.UserId) or nil,
  cockpitIdx = cockpitIdx,
  cockpitCell = {cx, cy, cz},
  signal = signal,
  notify = notify,
  doors = {},
  gears = {},
  turrets = {},
  weapons = {},
  vents = {},
  breachSensors = {},
  sirens = {},
  gravGens = {},
  sensors = {},
  refineries = {},
  drills = {},
  o2Gens = {},
  roasters = {},
  infusers = {},
  xlRoasters = {},
  xlInfusers = {},
  shields = {},
  dockConnectors = {},
  actions = {},
  buildRef = b,
  ammoReserveMax = 120,
  ammoReserve = 120,
  ammoMax = 120,
  ammo = 120,
  nextAmmoAttr = 0,
  cabinPressure = 0,
  nextO2Attr = 0,
  o2AttrTimer = 0.25,
  conveyor = nil,
  pipeOk = true,
  pipeWarn = nil,
  pipeWarnings = {},
  pipeWarnAt = {},
  pressInfo = nil,
  pressurized = false,
  breachAlert = false,
  dockedTo = nil,
  lastHp = nil,
  gravPlayers = {},
  bbox = {minX = -CELL, maxX = CELL, minY = -CELL, maxY = CELL, minZ = -CELL, maxZ = CELL},
  nextRefinery = 0,
  nextO2Gen = 0,
  nextXLRoast = 0,
  nextXLInfuse = 0,
 }

 local minX, maxX = math.huge, -math.huge
 local minY, maxY = math.huge, -math.huge
 local minZ, maxZ = math.huge, -math.huge

 for i, blk in ipairs(blocks) do
  local _, _, _, kind, rot = unpackBlock(blk)
  local bx0, bx1, by0, by1, bz0, bz1 = blockBounds(blk)

  local lx0 = (bx0 - cx) * CELL - CELL * 0.5
  local lx1 = (bx1 - cx) * CELL + CELL * 0.5
  local ly0 = (by0 - cy) * CELL - CELL * 0.5
  local ly1 = (by1 - cy) * CELL + CELL * 0.5
  local lz0 = (bz0 - cz) * CELL - CELL * 0.5
  local lz1 = (bz1 - cz) * CELL + CELL * 0.5
  if lx0 < minX then minX = lx0 end
  if lx1 > maxX then maxX = lx1 end
  if ly0 < minY then minY = ly0 end
  if ly1 > maxY then maxY = ly1 end
  if lz0 < minZ then minZ = lz0 end
  if lz1 > maxZ then maxZ = lz1 end

  local localPos = V((lx0 + lx1) * 0.5, (ly0 + ly1) * 0.5, (lz0 + lz1) * 0.5)
  local parts = byMod[i] or {}
  local spec = CB and CB.get and CB.get(kind) or nil

  if kind == 141 or kind == 142 then
   local rampParts = {}
   local leds = {}
   local fdx, fdz = rotXZ(0, -1, rot)
   local hingeLocal = V(vx(localPos), ly0 + 0.25, vz(localPos))
   local outLocal = V(fdx, 0, fdz)
   local hingeYaw = rot * (math.pi * 0.5)
   local hingeBaseLocalCF = nil
   if CF and CFA then
    local okB, bcf = pcall(function() return CF(hingeLocal) * CFA(0, hingeYaw, 0) end)
    if okB and bcf then hingeBaseLocalCF = bcf end
   end
   local hingeWorldBase = hingeBaseLocalCF and pivotCF
   for _, part in ipairs(parts) do
    local nm = part.Name or ""
    if getAttr(part, "RampPart") == true or nm == "RampLeaf" then
     local cf = part.CFrame
     local closedLocalCF = nil
     local relFromHinge = nil
     local relOffsetLocal = V(0, 0, 0)
     if pivotCF and cf and pivotCF.ToObjectSpace then
      local okL, lcf = pcall(function() return pivotCF:ToObjectSpace(cf) end)
      if okL and lcf then closedLocalCF = lcf end
     end
     if hingeBaseLocalCF and closedLocalCF and hingeBaseLocalCF.ToObjectSpace then
      local okR, rcf = pcall(function() return hingeBaseLocalCF:ToObjectSpace(closedLocalCF) end)
      if okR and rcf then
       relFromHinge = rcf
       if rcf.Position then relOffsetLocal = rcf.Position end
      end
     elseif hingeWorldBase and cf then
      local okH, hwcf = pcall(function() return pivotCF * hingeBaseLocalCF end)
      if okH and hwcf then
       local okR, rcf = pcall(function() return hwcf:ToObjectSpace(cf) end)
       if okR and rcf then
        relFromHinge = rcf
        if rcf.Position then relOffsetLocal = rcf.Position end
       end
      end
     elseif cf and cf.Position then
      local hingeWorldPos = cfToWorldPoint(pivotCF, hingeLocal)
      relOffsetLocal = cfToObjectVec(pivotCF, vsub(cf.Position, hingeWorldPos))
     end
     rampParts[#rampParts + 1] = {
      part = part,
      origCF = cf,
      origCollide = true,
      closedLocalCF = closedLocalCF,
      relFromHinge = relFromHinge,
      relOffsetLocal = relOffsetLocal,
     }
    elseif nm == "DoorStatusLed" then
     leds[#leds + 1] = part
    end
   end
   local isOpen = b.doorStates[i] == true
   sess.doors[i] = {
    isRamp = true,
    leaves = rampParts,
    leds = leds,
    kind = kind,
    rot = rot,
    open = isOpen,
    openFrac = isOpen and 1 or 0,
    pos = localPos,
    hingeLocal = hingeLocal,
    outLocal = outLocal,
    hingeYaw = hingeYaw,
    hingeBaseLocalCF = hingeBaseLocalCF,
    closedCFs = {},
   }

  elseif kind == 32 or kind == 33 then
   local leaves = {}
   local closedCFs = {}
   local leds = {}
   for _, part in ipairs(parts) do
    local nm = part.Name or ""
    if nm == "DoorLeafL" or nm == "DoorLeafR" then
     local dir = getAttr(part, "DoorDir") or (nm == "DoorLeafL" and -1 or 1)
     local travel = getAttr(part, "DoorTravel") or (kind == 33 and 3.65 or 1.08)
     local sdx, sdz = rotXZ(dir * travel, 0, rot)
     local cf = part.CFrame
     local closedLocalCF = nil
     if pivotCF and cf and pivotCF.ToObjectSpace then
      local okL, lcf = pcall(function() return pivotCF:ToObjectSpace(cf) end)
      if okL and lcf then closedLocalCF = lcf end
     end
     leaves[#leaves + 1] = {
      part = part,
      dir = dir,
      travel = travel,
      slideLocal = V(sdx, 0, sdz),
      origCollide = part.CanCollide == true,
      closedCF = cf,
      closedLocalCF = closedLocalCF,
     }
     closedCFs[#closedCFs + 1] = cf
    elseif nm == "DoorStatusLed" then
     leds[#leds + 1] = part
    end
   end
   local isOpen = b.doorStates[i] == true
   sess.doors[i] = {
    leaves = leaves,
    leds = leds,
    kind = kind,
    rot = rot,
    open = isOpen,
    openFrac = isOpen and 1 or 0,
    pos = localPos,
    closedCFs = closedCFs,
   }

  elseif kind == 34 or kind == 35 then
   local gearParts = {}
   local baseCFs = {}
   for _, part in ipairs(parts) do
    if part.Name == "LandingLeg" then
     local cf = part.CFrame
     local baseLocalCF = nil
     if pivotCF and cf and pivotCF.ToObjectSpace then
      local okL, lcf = pcall(function() return pivotCF:ToObjectSpace(cf) end)
      if okL and lcf then baseLocalCF = lcf end
     end
     gearParts[#gearParts + 1] = {
      part = part,
      origCollide = part.CanCollide == true,
      origTrans = part.Transparency or 0,
      baseCF = cf,
      baseLocalCF = baseLocalCF,
     }
     baseCFs[#baseCFs + 1] = cf
    end
   end
   sess.gears[i] = {
    parts = gearParts,
    baseCFs = baseCFs,
    deployed = true,
    deployFrac = 1,
    localPos = localPos,
   }

  elseif kind >= 69 and kind <= 73 then
   local magMax = weaponMagSize(kind)
   sess.weapons[i] = {
    kind = kind,
    rot = rot,
    spec = spec,
    nextFire = 0,
    localPos = localPos,
    magMax = magMax,
    mag = magMax,
    reloadUntil = 0,
   }

  elseif kind >= 74 and kind <= 77 then
   local heads = {}
   local barrels = {}
   local baseYaw = rot * (math.pi * 0.5)
   local barrelY = 0
   local barrelCount = 0
   for _, part in ipairs(parts) do
    local nm = part.Name or ""
    if nm == "TurretHead" or nm == "TurretBarrel" then
     local relCF = nil
     if pivotCF and CF and part.CFrame then
      local okR, tcf = pcall(function()
       local turretOriginCF = pivotCF * CF(localPos) * CFA(0, baseYaw, 0)
       return turretOriginCF:ToObjectSpace(part.CFrame)
      end)
      if okR and tcf then
       relCF = tcf
       if nm == "TurretBarrel" then
        barrelY += vy(tcf.Position)
        barrelCount += 1
       end
      end
     end
     local entry = {part = part, relCF = relCF}
     if nm == "TurretHead" then
      heads[#heads + 1] = entry
     else
      barrels[#barrels + 1] = entry
     end
    end
   end
   local barrelPivotY = barrelCount > 0 and (barrelY / barrelCount) or 0
   if barrelCount > 0 and CF then
    for _, br in ipairs(barrels) do
     if br.relCF then
      local okAdj, adj = pcall(function()
       return CF(0, -barrelPivotY, 0) * br.relCF
      end)
      if okAdj and adj then br.relCF = adj end
     end
    end
   end
   local magMax = weaponMagSize(kind)
   sess.turrets[i] = {
    kind = kind,
    rot = rot,
    heads = heads,
    barrels = barrels,
    spec = spec,
    nextFire = 0,
    localPos = localPos,
    yaw = baseYaw,
    pitch = 0,
    barrelPivotY = barrelPivotY,
    magMax = magMax,
    mag = magMax,
    reloadUntil = 0,
   }

  elseif kind == 81 then
   local cores = {}
   for _, part in ipairs(parts) do
    if part.Name == "GravityCore" then cores[#cores + 1] = part end
   end
   sess.gravGens[i] = {cores = cores, localPos = localPos}

  elseif kind == 82 then
   local leds = {}
   for _, part in ipairs(parts) do
    if part.Name == "VentLed" then leds[#leds + 1] = part end
   end
   sess.vents[i] = {leds = leds, localPos = localPos, enabled = true}

  elseif kind == 83 then
   sess.o2Gens[i] = {kind = kind, localPos = localPos}

  elseif kind == 88 then
   local leds = {}
   for _, part in ipairs(parts) do
    if part.Name == "AlarmLed" then leds[#leds + 1] = part end
   end
   sess.breachSensors[i] = {leds = leds, localPos = localPos}

  elseif kind == 91 then
   sess.refineries[i] = {kind = kind, localPos = localPos}

  elseif isDrillKind(kind) then
   sess.drills[i] = {kind = kind, localPos = localPos}

  elseif kind == 13 then
   sess.roasters[i] = {kind = kind, batch = (spec and spec.batch) or ROASTER_BATCH_FALLBACK[kind] or 1, localPos = localPos}

  elseif kind == 14 then
   sess.infusers[i] = {kind = kind, batch = (spec and spec.batch) or INFUSER_BATCH_FALLBACK[kind] or 1, localPos = localPos}

  elseif kind == 94 or (kind >= 156 and kind <= 158) then
   sess.xlRoasters[i] = {kind = kind, batch = (spec and spec.batch) or ROASTER_BATCH_FALLBACK[kind] or 5, localPos = localPos}

  elseif kind == 95 or (kind >= 159 and kind <= 161) then
   sess.xlInfusers[i] = {kind = kind, batch = (spec and spec.batch) or INFUSER_BATCH_FALLBACK[kind] or 5, localPos = localPos}

  elseif kind == 17 or kind == 80 or (kind >= 167 and kind <= 169) then
   sess.shields[i] = {kind = kind, shield = (spec and spec.shield) or SHIELD_POWER_FALLBACK[kind] or 0.25, localPos = localPos}

  elseif kind == 96 then
   sess.dockConnectors[i] = {kind = kind, localPos = localPos}

  elseif kind == 98 then
   sess.sensors[i] = {kind = kind, localPos = localPos, lastTrigger = -10, autoOpened = {}}

  elseif kind == 100 then
   local beacons = {}
   for _, part in ipairs(parts) do
    if part.Name == "SirenBeacon" then beacons[#beacons + 1] = part end
   end
   sess.sirens[i] = {beacons = beacons, localPos = localPos}

  elseif ACTION_KINDS[kind] then
   sess.actions[i] = {kind = kind, localPos = localPos, parts = parts, state = false, lastUse = 0}
  end
 end

 if minX < maxX then
  sess.bbox = {minX = minX, maxX = maxX, minY = minY, maxY = maxY, minZ = minZ, maxZ = maxZ}
 end

 sess.ammoReserveMax = computeAmmoMax(blocks, nil)
 sess.ammoReserve = sess.ammoReserveMax
 syncTotalAmmo(sess, b, 0, true, nil)

 sess.conveyor = (CB and CB.computeConveyorGraph) and CB.computeConveyorGraph(b.blocks) or nil
 updateConveyorTelemetry(sess)

 runPressurization(sess, b, nil)
 if sess.pressurized then
  sess.cabinPressure = 100
 end
 return sess
end

-- === 2. DOORS & AIRLOCKS ===
function SW.toggleDoor(sess, b, modIdx, forceState)
 if not sess or not sess.doors then return false end
 local d = sess.doors[modIdx]
 if not d then return false end

 local newState
 if forceState ~= nil then
  newState = (forceState == true)
 else
  newState = not d.open
 end

 local prevOpen = d.open
 local targetFrac = newState and 1 or 0
 local deltaFrac = targetFrac - (d.openFrac or (prevOpen and 1 or 0))
 d.open = newState
 d.openFrac = targetFrac

 b = b or {blocks = {}, doorStates = {}}
 b.doorStates = b.doorStates or {}
 b.doorStates[modIdx] = newState

 local shipCF = getBuildPivot(b)
 if d.isRamp then
  local angle = newState and math.rad(92) or 0
  local hingeWorldCF = nil
  if shipCF and CF and CFA then
   local okH, hcf = pcall(function()
    local base = d.hingeBaseLocalCF or (CF(d.hingeLocal) * CFA(0, d.hingeYaw or 0, 0))
    return shipCF * base * CFA(-angle, 0, 0)
   end)
   if okH and hcf then hingeWorldCF = hcf end
  end
  local hingeWorldPos = cfToWorldPoint(shipCF, d.hingeLocal or d.pos)
  local cosA, sinA = math.cos(angle), math.sin(angle)
  for _, leaf in ipairs(d.leaves) do
   local part = leaf.part
   if part and (part.Parent == nil or part.Parent) then
    local appliedMatrix = false
    if not newState and shipCF and leaf.closedLocalCF then
     local okSet, newCF = pcall(function() return shipCF * leaf.closedLocalCF end)
     if okSet and newCF and part.CFrame ~= nil then
      local okA = pcall(function() part.CFrame = newCF end)
      appliedMatrix = okA
     end
    elseif hingeWorldCF and leaf.relFromHinge then
     local okSet, newCF = pcall(function() return hingeWorldCF * leaf.relFromHinge end)
     if okSet and newCF and part.CFrame ~= nil then
      local okA = pcall(function() part.CFrame = newCF end)
      appliedMatrix = okA
     end
    end
    if not appliedMatrix and part.CFrame ~= nil and CF then
     local rel = leaf.relOffsetLocal or V(0, 0, 0)
     local ry = vy(rel)
     local rotatedLocal = vadd(
      V(vx(rel), ry * cosA, vz(rel)),
      vscale(d.outLocal or V(0, 0, -1), ry * sinA)
     )
     local worldPos = vadd(hingeWorldPos, cfToWorldVec(shipCF, rotatedLocal))
     pcall(function() part.CFrame = CF(worldPos) end)
    end
    if part.CanCollide ~= nil then
     pcall(function() part.CanCollide = true end)
    end
   end
  end
 else
  for _, leaf in ipairs(d.leaves) do
   local part = leaf.part
   if part and (part.Parent == nil or part.Parent) then
    local appliedLocal = false
    if shipCF and leaf.closedLocalCF and part.CFrame ~= nil then
     local okS, targetCF = pcall(function()
      return shipCF * (leaf.closedLocalCF + vscale(leaf.slideLocal, targetFrac))
     end)
     if okS and targetCF then
      appliedLocal = pcall(function() part.CFrame = targetCF end)
     end
    end
    if not appliedLocal and math.abs(deltaFrac) > 1e-4 then
     local moveLocal = vscale(leaf.slideLocal, deltaFrac)
     local moveWorld = cfToWorldVec(shipCF, moveLocal)
     if part.CFrame ~= nil then
      pcall(function() part.CFrame = part.CFrame + moveWorld end)
     end
    end
    if part.CanCollide ~= nil then
     pcall(function()
      if newState then
       part.CanCollide = false
      else
       part.CanCollide = leaf.origCollide
      end
     end)
    end
   end
  end
 end

 local ledHex = newState and "66e896" or ((d.kind == 33) and "ffb967" or "84f5ed")
 for _, led in ipairs(d.leds or {}) do
  setColorHex(led, ledHex)
 end

 local prevPress = sess.pressurized == true
 local info = runPressurization(sess, b, sess.lastHp)
 if prevPress and not sess.pressurized then
  sess.breachAlert = true
  updateStatusLeds(sess, sess.lastHp)
 end
 if newState ~= prevOpen and sess.notify and prevPress and not sess.pressurized then
  pcall(sess.notify, "PRESSURE BREACH — SEAL AIRLOCK")
 end

 return newState, info
end

-- === 3. PRESSURIZATION SOLVER ===
function SW.recomputePressure(sess, b, hp)
 if not sess then return nil end
 sess.lastHp = hp
 local blocks = (b and b.blocks) or {}
 if hp then
  local maxReserve = computeAmmoMax(blocks, hp)
  sess.ammoReserveMax = maxReserve
  if (sess.ammoReserve or 0) > maxReserve then sess.ammoReserve = maxReserve end
  syncTotalAmmo(sess, b, nil, true, hp)
 end
 sess.conveyor = recomputeConveyorAlive(blocks, hp)
 updateConveyorTelemetry(sess)
 return runPressurization(sess, b, hp)
end

-- === 3b. SCRAP MECHANIC WIRE-TO-ANYTHING ACTION TRIGGERS ===
function SW.triggerChannelActions(sess, b, srcModIdx, ch, actorPl, shipCF, t)
 if not sess then return 0 end
 local links = getLinks(b)
 if not links then return 0 end
 local now = (type(t) == "number") and t or ((os and os.clock and os.clock()) or 0)
 shipCF = shipCF or getBuildPivot(b)
 local sig = sess.signal
 local hp = sess.lastHp
 local count = 0

 local function fireFX(payload)
  if sig and sig.FireAllClients then
   pcall(function() sig:FireAllClients("", "ShipActionFX", payload) end)
  end
 end

 local function notifyActor(msg)
  if type(sess.notify) == "function" then
   pcall(sess.notify, msg)
  end
 end

 for _, lnk in ipairs(links) do
  if type(lnk) == "table" and lnk[1] == srcModIdx and (ch == nil or lnk[3] == ch) then
   local dst = lnk[2]
   if isAlive(hp, dst) then
    if sess.doors and sess.doors[dst] then
     local d = sess.doors[dst]
     SW.toggleDoor(sess, b, dst)
     local worldPos = cfToWorldPoint(shipCF, d.pos)
     fireFX({"RampWhoosh", worldPos})
     count += 1
    elseif sess.vents and sess.vents[dst] then
     local vent = sess.vents[dst]
     vent.enabled = not (vent.enabled ~= false)
     runPressurization(sess, b, hp)
     notifyActor("AIR VENT " .. (vent.enabled and "PRESSURIZING" or "DEPRESSURIZING"))
     count += 1
    elseif sess.actions and sess.actions[dst] then
     local act = sess.actions[dst]
     local worldPos = cfToWorldPoint(shipCF, act.localPos)
     if act.kind == 123 then
      fireFX({"ToiletFlush", worldPos})
      notifyActor("TOILET FLUSHED!")
     elseif act.kind == 122 then
      act.state = not act.state
      fireFX({"ShowerToggle", worldPos, act.state})
      notifyActor("SHOWER " .. (act.state and "ON" or "OFF"))
     elseif act.kind == 125 then
      act.state = not act.state
      fireFX({"JacuzziToggle", worldPos, act.state})
      notifyActor("SPA HYDRO-JETS " .. (act.state and "ON" or "OFF"))
     elseif act.kind == 124 or act.kind == 114 or act.kind == 136 then
      act.state = not act.state
      fireFX({"InteriorFX", worldPos, act.kind, act.state})
      local label = (act.kind == 124 and "SINK") or (act.kind == 114 and "ESPRESSO BAR") or "HOLO CINEMA"
      notifyActor(label .. " " .. (act.state and "ON" or "OFF"))
     elseif act.kind == 138 then
      if (not act.usedOnce) or (now - (act.lastUse or 0)) >= 4 then
       act.usedOnce = true
       act.lastUse = now
       local plist = safePlayersList(nil)
       for _, p in ipairs(plist) do
        local _, root, hum = getCharRootAndHum(p)
        if root and hum and root.Position and (hum.Health == nil or hum.Health > 0) then
         if vdist(root.Position, worldPos) <= 10 then
          local maxHp = hum.MaxHealth or 100
          if hum.Health ~= nil then
           hum.Health = math.min(maxHp, hum.Health + 25)
          end
         end
        end
       end
       fireFX({"MedPulse", worldPos})
       notifyActor("MED-POD HEAL +25 HP")
      end
     end
     count += 1
    end
   end
  end
 end

 return count
end

-- === 3c. CABIN PRESSURIZATION & SUIT OXYGEN ===
function SW.stepOxygen(sess, b, shipCF, hp, bins, adjust, dt, players, inSafeAtmo)
 if not sess then return end
 dt = dt or 0

 local hasEnabledVent = false
 for idx, vent in pairs(sess.vents or {}) do
  if isAlive(hp, idx) and vent.enabled ~= false then
   hasEnabledVent = true
   break
  end
 end

 local o2Avail = true
 if bins and bins[1] then
  local totalO2 = 0
  for _, cell in ipairs(bins[1]) do
   if type(cell) == "table" and type(cell[2]) == "number" and cell[2] > 0 then
    totalO2 += cell[2]
   end
  end
  o2Avail = totalO2 > 0
  if o2Avail and sess.pressurized and hasEnabledVent and type(adjust) == "function" then
   pcall(adjust, bins[1], -0.25 * dt)
  end
 end

 if sess.pressurized and hasEnabledVent and o2Avail then
  sess.cabinPressure = math.min(100, (sess.cabinPressure or 0) + 28 * dt)
 else
  sess.cabinPressure = math.max(0, (sess.cabinPressure or 0) - 38 * dt)
 end

 local now = (os and os.clock and os.clock()) or 0
 sess.o2AttrTimer = (sess.o2AttrTimer or 0) + dt
 if sess.o2AttrTimer >= 0.25 or now >= (sess.nextO2Attr or 0) then
  sess.o2AttrTimer = 0
  sess.nextO2Attr = now + 0.25
  local build = b and b.build
  writeAttr(build, "CabinPressure", math.floor(sess.cabinPressure or 0))
  writeAttr(build, "CabinPressurized", (sess.cabinPressure or 0) >= 50)
  writeAttr(build, "CabinBreached", not (sess.pressurized and hasEnabledVent))
 end

 local ownerId = sess.ownerId or (b and b.owner and b.owner.UserId) or nil
 local bb = sess.bbox or {minX = -CELL, maxX = CELL, minY = -CELL, maxY = CELL, minZ = -CELL, maxZ = CELL}
 local x0, x1 = bb.minX - 2, bb.maxX + 2
 local y0, y1 = bb.minY - 1, bb.maxY + 5
 local z0, z1 = bb.minZ - 2, bb.maxZ + 2
 local playerList = safePlayersList(players)

 for _, p in ipairs(playerList) do
  local char, root, hum = getCharRootAndHum(p)
  if char and root and root.Position and (not hum or hum.Health == nil or hum.Health > 0) then
   local lp = cfToObjectPoint(shipCF, root.Position)
   local px, py, pz = vx(lp), vy(lp), vz(lp)
   local insideBBox = (px >= x0 and px <= x1 and py >= y0 and py <= y1 and pz >= z0 and pz <= z1)
   local isPilotSeated = (getAttr(char, "Piloting") == true and (p == sess.owner or (ownerId ~= nil and p.UserId == ownerId)))
   local isCrewSeated = (ownerId ~= nil and (getAttr(char, "CrewShip") == ownerId or getAttr(char, "CoPiloting") == ownerId))
   local seatedCrew = isPilotSeated or isCrewSeated
   if insideBBox or seatedCrew then
    local rawMaxO2 = getAttr(char, "SuitMaxO2")
    local maxO2 = (type(rawMaxO2) == "number" and rawMaxO2 > 0) and rawMaxO2 or 100
    local suitO2 = getAttr(char, "SuitO2")
    if type(suitO2) ~= "number" then suitO2 = maxO2 end
    if seatedCrew and (o2Avail or inSafeAtmo == true) then
     suitO2 = math.min(maxO2, suitO2 + 25 * dt)
     writeAttr(char, "CabinO2State", "SHIP O2")
    else
     local pressurizedHere = (inSafeAtmo == true)
      or (o2Avail and (sess.cabinPressure or 0) >= 50 and SW.isPointPressurized(sess, root.Position, shipCF))
     if pressurizedHere then
      suitO2 = math.min(maxO2, suitO2 + 18 * dt)
      writeAttr(char, "CabinO2State", "PRESSURIZED")
     else
      suitO2 = math.max(0, suitO2 - 3.5 * dt)
      writeAttr(char, "CabinO2State", "VACUUM")
      if suitO2 <= 0 and hum and hum.Health ~= nil and hum.Health > 10 then
       hum.Health = math.max(10, hum.Health - 4 * dt)
      end
     end
    end
    writeAttr(char, "SuitO2", suitO2)
   end
  end
 end
end

-- === 4. POINT PRESSURIZATION CHECK ===
function SW.isPointPressurized(sess, worldPos, shipCF)
 if not (sess and sess.pressInfo and sess.pressInfo.isCellPressurized and worldPos) then
  return false
 end
 local localPos = cfToObjectPoint(shipCF, worldPos)
 local cc = sess.cockpitCell or {0, 0, 0}
 local gx = math.floor(vx(localPos) / CELL + 0.5) + cc[1]
 local gy = math.floor(vy(localPos) / CELL + 0.5) + cc[2]
 local gz = math.floor(vz(localPos) / CELL + 0.5) + cc[3]
 return sess.pressInfo.isCellPressurized(gx, gy, gz) == true
end

-- === 5. ARTIFICIAL GRAVITY ===
function SW.stepGravity(sess, b, oldCF, newCF, hp, energy, dt, players)
 if not sess then return 0, false end
 dt = dt or 0

 local hasCore = false
 for idx in pairs(sess.gravGens or {}) do
  if isAlive(hp, idx) then
   hasCore = true
   break
  end
 end

 local gravOn = hasCore and (energy or 0) > 0
 local ownerId = sess.ownerId or (b and b.owner and b.owner.UserId) or nil
 local playerList = safePlayersList(players)

 if not gravOn then
  for _, p in ipairs(playerList) do
   local char = p and p.Character
   if char and ownerId ~= nil and getAttr(char, "OnShipGravity") == ownerId then
    writeAttr(char, "OnShipGravity", nil)
   end
  end
  sess.gravPlayers = {}
  return 0, false
 end

 local energyDrain = math.min(energy, 3 * dt)
 local deltaCF = nil
 if oldCF and newCF then
  local okD, dcf = pcall(function() return newCF * oldCF:Inverse() end)
  if okD and dcf then deltaCF = dcf end
 end

 local bb = sess.bbox or {minX = -CELL, maxX = CELL, minY = -CELL, maxY = CELL, minZ = -CELL, maxZ = CELL}
 local x0, x1 = bb.minX - 2, bb.maxX + 2
 local y0, y1 = bb.minY - 1, bb.maxY + 5
 local z0, z1 = bb.minZ - 2, bb.maxZ + 2
 local nextGrav = {}

 for _, p in ipairs(playerList) do
  local char, root, hum = getCharRootAndHum(p)
  if char and root and hum and (hum.Health == nil or hum.Health > 0) then
   local seatedOrPilot = (hum.Sit == true) or (getAttr(char, "Piloting") == true) or (getAttr(char, "Flying") == true)
   if seatedOrPilot then
    if ownerId ~= nil and getAttr(char, "OnShipGravity") == ownerId then
     writeAttr(char, "OnShipGravity", nil)
    end
   else
    local refCF = oldCF or newCF
    local lp = cfToObjectPoint(refCF, root.Position)
    local px, py, pz = vx(lp), vy(lp), vz(lp)
    if px >= x0 and px <= x1 and py >= y0 and py <= y1 and pz >= z0 and pz <= z1 then
     if deltaCF and root.CFrame ~= nil then
      pcall(function() root.CFrame = deltaCF * root.CFrame end)
     end
     if ownerId ~= nil then
      writeAttr(char, "OnShipGravity", ownerId)
     end
     nextGrav[p] = true
    else
     if ownerId ~= nil and getAttr(char, "OnShipGravity") == ownerId then
      writeAttr(char, "OnShipGravity", nil)
     end
    end
   end
  end
 end

 sess.gravPlayers = nextGrav
 return energyDrain, true
end

-- === 6. PROXIMITY MOTION SENSORS ===
function SW.stepSensors(sess, b, shipCF, t, players)
 if not (sess and sess.sensors) then return end
 local links = getLinks(b)
 if not links then return end

 local playerList = safePlayersList(players)
 local hp = sess.lastHp
 local keptOpen = {}

 for sIdx, s in pairs(sess.sensors) do
  if isAlive(hp, sIdx) then
   local sensorWorld = cfToWorldPoint(shipCF, s.localPos)
   local triggered = false
   for _, p in ipairs(playerList) do
    local _, root, hum = getCharRootAndHum(p)
    if root and hum and (hum.Health == nil or hum.Health > 0) and root.Position then
     if vdist(root.Position, sensorWorld) <= 9 then
      triggered = true
      break
     end
    end
   end

   local wiredDoors = {}
   for _, lnk in ipairs(links) do
    if type(lnk) == "table" and lnk[1] == sIdx and sess.doors[lnk[2]] then
     wiredDoors[#wiredDoors + 1] = lnk[2]
    end
   end

   if triggered then
    s.lastTrigger = t
    for _, dIdx in ipairs(wiredDoors) do
     keptOpen[dIdx] = true
     if isAlive(hp, dIdx) and not sess.doors[dIdx].open then
      SW.toggleDoor(sess, b, dIdx, true)
      s.autoOpened[dIdx] = true
     end
    end
   elseif (t - (s.lastTrigger or -10)) < 3.0 then
    for dIdx in pairs(s.autoOpened) do
     keptOpen[dIdx] = true
    end
   end
  end
 end

 -- Close auto-opened doors once no sensor has seen a player for >= 3.0s
 for sIdx, s in pairs(sess.sensors) do
  if isAlive(hp, sIdx) and (t - (s.lastTrigger or -10)) >= 3.0 then
   for dIdx in pairs(s.autoOpened) do
    if not keptOpen[dIdx] and sess.doors[dIdx] and sess.doors[dIdx].open and isAlive(hp, dIdx) then
     SW.toggleDoor(sess, b, dIdx, false)
    end
    s.autoOpened[dIdx] = nil
   end
  end
 end
end

-- === 7. LANDING GEAR ===
function SW.stepLandingGear(sess, b, deployed, dt)
 if not (sess and sess.gears) then return end
 local target = (deployed == true) and 1 or 0
 local stepFrac = dt and math.min(1, dt * 2.2) or 1
 local shipCF = getBuildPivot(b)
 local upVec = cfToWorldVec(shipCF, V(0, 1, 0))

 for _, g in pairs(sess.gears) do
  g.deployed = (deployed == true)
  local cur = g.deployFrac
  if cur == nil then cur = 1 end
  local nextFrac = cur
  if math.abs(target - cur) <= stepFrac then
   nextFrac = target
  elseif target > cur then
   nextFrac = cur + stepFrac
  else
   nextFrac = cur - stepFrac
  end
  local delta = nextFrac - cur
  g.deployFrac = nextFrac

  if math.abs(delta) > 1e-4 or dt == nil then
   -- Extended (1) is -1.6 studs lower than retracted (0)
   local localOffset = V(0, (nextFrac - 1) * 1.6, 0)
   local offsetWorld = vscale(upVec, delta * -1.6)
   for _, gp in ipairs(g.parts) do
    local part = gp.part
    if part then
     local appliedLocal = false
     if shipCF and gp.baseLocalCF and part.CFrame ~= nil then
      local okS, targetCF = pcall(function() return shipCF * (gp.baseLocalCF + localOffset) end)
      if okS and targetCF then
       appliedLocal = pcall(function() part.CFrame = targetCF end)
      end
     end
     if not appliedLocal and math.abs(delta) > 1e-4 and part.CFrame ~= nil then
      pcall(function() part.CFrame = part.CFrame + offsetWorld end)
     end
     if part.CanCollide ~= nil then
      pcall(function() part.CanCollide = (nextFrac > 0.3) and gp.origCollide or false end)
     end
     if part.Transparency ~= nil then
      pcall(function()
       part.Transparency = (nextFrac < 0.08) and math.max(gp.origTrans, 0.85) or gp.origTrans
      end)
     end
    end
   end
  end
 end
end

-- === 8. WEAPONS & TURRETS ===
local function buildRayFilter(b, sess)
 if not hasRoblox then return nil end
 local ok, rp = pcall(function()
  local params = RaycastParams.new()
  params.FilterType = Enum.RaycastFilterType.Exclude
  local ignored = {}
  if b and b.build then ignored[#ignored + 1] = b.build end
  if sess and sess.owner and sess.owner.Character then
   ignored[#ignored + 1] = sess.owner.Character
  end
  if b and type(b.crewSeats) == "table" then
   for _, cs in pairs(b.crewSeats) do
    local occ = cs and cs.Occupant
    if occ and occ.Parent then ignored[#ignored + 1] = occ.Parent end
   end
  end
  params.FilterDescendantsInstances = ignored
  params.IgnoreWater = true
  return params
 end)
 return ok and rp or nil
end

local function isInMiningVolume(pos)
 for _, pv in ipairs(PLANET_VOLUMES) do
  if vdist(pos, pv.center) <= (pv.atmo + 160) then return true end
 end
 local x, y, z = vx(pos), vy(pos), vz(pos)
 return (x * x + z * z > 460 * 460) or (y < 1515)
end

local function findShipModel(inst)
 local fleet = hasRoblox and workspace and workspace:FindFirstChild("Ships") or nil
 if not fleet then return nil end
 local cur = inst
 while cur and cur ~= workspace do
  if cur.Parent == fleet then return cur end
  cur = cur.Parent
 end
 return nil
end

function SW.requestReload(sess, modIdx, t)
 if not sess then return false end
 local now = (type(t) == "number") and t or ((os and os.clock and os.clock()) or 0)
 if (sess.ammoReserve or 0) <= 0 then return false end
 local started = false
 local function tryStart(idx, wpn)
  if not wpn then return end
  if not isAlive(sess.lastHp, idx) then return end
  local magMax = wpn.magMax or weaponMagSize(wpn.kind)
  wpn.magMax = magMax
  if wpn.mag == nil then wpn.mag = magMax end
  if (wpn.reloadUntil or 0) > now then return end
  if wpn.mag < magMax and (sess.ammoReserve or 0) > 0 then
   wpn.reloadUntil = now + RELOAD_DURATION
   started = true
  end
 end
 if modIdx ~= nil then
  tryStart(modIdx, (sess.turrets and sess.turrets[modIdx]) or (sess.weapons and sess.weapons[modIdx]))
 else
  for idx, tur in pairs(sess.turrets or {}) do tryStart(idx, tur) end
  for idx, wpn in pairs(sess.weapons or {}) do tryStart(idx, wpn) end
 end
 if started then
  syncTotalAmmo(sess, nil, now, true, sess.lastHp)
 end
 return started
end

function SW.stepWeapons(sess, b, shipCF, t, dt, hp, energy, fireInput, aimDir, moduleActive, signal, gunnerInputs)
 if not sess then return {energyUsed = 0, shotsFired = 0} end
 dt = dt or 0.05
 local energyLeft = energy or 0
 local energyUsed = 0
 local shotsFired = 0
 local ammoDirty = false
 local links = getLinks(b)
 local sig = signal or sess.signal

 -- Finish any active reloads that completed by time t
 local function finishReloadIfReady(wpn)
  if (wpn.reloadUntil or 0) > 0 and t >= wpn.reloadUntil then
   local magMax = wpn.magMax or weaponMagSize(wpn.kind)
   wpn.magMax = magMax
   local need = magMax - (wpn.mag or 0)
   if need > 0 and (sess.ammoReserve or 0) > 0 then
    local take = math.min(need, sess.ammoReserve)
    sess.ammoReserve -= take
    wpn.mag = (wpn.mag or 0) + take
   end
   wpn.reloadUntil = 0
   ammoDirty = true
  end
 end
 for idx, tur in pairs(sess.turrets or {}) do
  if isAlive(hp, idx) then finishReloadIfReady(tur) end
 end
 for idx, wpn in pairs(sess.weapons or {}) do
  if isAlive(hp, idx) then finishReloadIfReady(wpn) end
 end

 -- Build turret/weapon -> gunner seat mapping from wiring links
 local seatForModule = {}
 local wiredToAnySeat = {}
 local freeGunnerInput = nil
 if type(gunnerInputs) == "table" then
  for _, gi in pairs(gunnerInputs) do
   if gi ~= nil and gi.aim ~= nil then
    if not freeGunnerInput or (gi.fire and not freeGunnerInput.fire) then
     freeGunnerInput = gi
    end
   end
  end
 end
 if links then
  for _, lnk in ipairs(links) do
   if type(lnk) == "table" then
    local src, dst = lnk[1], lnk[2]
    if b and type(b.crewSeats) == "table" and b.crewSeats[src] then
     wiredToAnySeat[dst] = true
    end
    if type(gunnerInputs) == "table" and gunnerInputs[src] ~= nil then
     seatForModule[dst] = gunnerInputs[src]
    end
   end
  end
 end

 local function resolveControl(modIdx, kind, isTurret)
  local gi = seatForModule[modIdx]
  if gi ~= nil then
   return gi.fire == true, gi.aim
  end
  if isTurret and not wiredToAnySeat[modIdx] and freeGunnerInput ~= nil then
   return freeGunnerInput.fire == true, freeGunnerInput.aim
  end
  local active = true
  if type(moduleActive) == "function" then
   active = moduleActive(modIdx, kind) == true
  end
  if not active and wiredToAnySeat[modIdx] then
   -- Pilot fallback when a turret/weapon is wired to an empty seat
   active = true
  end
  local firing = active and (fireInput == true)
  return firing, isTurret and aimDir or nil
 end

 local function fireSingle(modIdx, entry, isTurret, muzzlePos, dirWorld)
  local spec = entry.spec
  if not spec then return end
  if t < (entry.nextFire or 0) then return end
  local isLaser = (entry.kind == 77 or spec.wpnType == "laser")
  local eCost = spec.energyCost or 0
  if energyLeft < eCost then return end
  if not isLaser then
   if (entry.reloadUntil or 0) > t then return end
   local magMax = entry.magMax or weaponMagSize(entry.kind)
   entry.magMax = magMax
   if entry.mag == nil then entry.mag = magMax end
   if entry.mag <= 0 then
    if (sess.ammoReserve or 0) > 0 then
     entry.reloadUntil = t + RELOAD_DURATION
     ammoDirty = true
    end
    return
   end
  end

  energyLeft -= eCost
  energyUsed += eCost
  if not isLaser then
   entry.mag = math.max(0, entry.mag - 1)
   if entry.mag <= 0 and (sess.ammoReserve or 0) > 0 then
    entry.reloadUntil = t + RELOAD_DURATION
   end
   ammoDirty = true
  end
  entry.nextFire = t + (spec.cooldown or 0.5)
  shotsFired += 1

  local range = spec.range or 600
  local damage = spec.damage or 15
  local wpnType = spec.wpnType or "autocannon"
  local fDir = unit(dirWorld)
  local hitPos = vadd(muzzlePos, vscale(fDir, range))
  local hitNormal = vscale(fDir, -1)

  if hasRoblox and workspace and workspace.Raycast then
   local rp = buildRayFilter(b, sess)
   local okR, hit = pcall(function()
    return workspace:Raycast(muzzlePos, vscale(fDir, range), rp)
   end)
   if okR and hit then
    hitPos = hit.Position
    hitNormal = hit.Normal or hitNormal
    local inst = hit.Instance
    if inst == workspace.Terrain then
     if isInMiningVolume(hitPos) then
      local rad = math.clamp(3 + damage / 45, 3, 7)
      pcall(function() workspace.Terrain:FillBall(hitPos, rad, Enum.Material.Air) end)
     end
    elseif inst then
     local otherShip = findShipModel(inst)
     if otherShip and otherShip ~= (b and b.build) then
      local hitMod = getAttr(inst, "Module")
      local prevDmg = readAttrNum(inst, "PendingDamage")
      writeAttr(inst, "PendingDamage", prevDmg + damage)
      writeAttr(otherShip, "LastHitModule", hitMod)
      writeAttr(otherShip, "LastHitDamage", damage)
      writeAttr(otherShip, "LastHitTime", t)
      if type(sess.onShipHit) == "function" then
       pcall(sess.onShipHit, otherShip, hitMod, damage, hitPos, hitNormal)
      elseif b and type(b.onWeaponHit) == "function" then
       pcall(b.onWeaponHit, otherShip, hitMod, damage, hitPos, hitNormal)
      end
      if sig and sig.FireAllClients then
       local intensity = math.clamp(0.45 + damage / 140, 0.45, 1.8)
       pcall(function() sig:FireAllClients("", "ShipExplosion", {hitPos, intensity, false, 0}) end)
      end
     end
    end
   end
  end

  if sig and sig.FireAllClients then
   pcall(function()
    sig:FireAllClients("", "WeaponFire", {wpnType, muzzlePos, hitPos, hitNormal, damage})
   end)
  end
 end

 -- Update & fire turrets (74..77)
 local rotAlpha = 1 - math.exp(-8 * dt)
 for modIdx, tur in pairs(sess.turrets or {}) do
  if isAlive(hp, modIdx) then
   local firing, ctrlAim = resolveControl(modIdx, tur.kind, true)
   local targetYaw = tur.yaw
   local targetPitch = tur.pitch
   if ctrlAim and mag(ctrlAim) > 1e-4 then
    local localAim = unit(cfToObjectVec(shipCF, ctrlAim))
    local lx, ly, lz = vx(localAim), vy(localAim), vz(localAim)
    targetYaw = math.atan2(-lx, -lz)
    local horiz = math.sqrt(lx * lx + lz * lz)
    targetPitch = math.clamp(math.atan2(ly, horiz), -0.35, 1.35)
   end

   local yawDiff = wrapAngle(targetYaw - tur.yaw)
   tur.yaw = wrapAngle(tur.yaw + yawDiff * rotAlpha)
   tur.pitch = tur.pitch + (targetPitch - tur.pitch) * rotAlpha

   if CF and CFA and shipCF then
    local okT, yawCF = pcall(function() return shipCF * CF(tur.localPos) * CFA(0, tur.yaw, 0) end)
    if okT and yawCF then
     for _, hEntry in ipairs(tur.heads) do
      if hEntry.part and hEntry.part.Parent and hEntry.relCF then
       pcall(function() hEntry.part.CFrame = yawCF * hEntry.relCF end)
      end
     end
     local okP, pitchCF = pcall(function()
      return yawCF * CF(0, tur.barrelPivotY or 0, 0) * CFA(tur.pitch, 0, 0)
     end)
     if okP and pitchCF then
      for _, bEntry in ipairs(tur.barrels) do
       if bEntry.part and bEntry.part.Parent and bEntry.relCF then
        pcall(function() bEntry.part.CFrame = pitchCF * bEntry.relCF end)
       end
      end
     end
    end
   end

   if firing then
    if tur.kind ~= 77 and sess.conveyor and sess.conveyor.weaponFed and sess.conveyor.weaponFed[modIdx] == false then
     pipeWarn(sess, sess.notify, "wpn" .. tostring(modIdx), "PIPE WEAPON TO MUNITIONS BAY / COCKPIT!", t)
    else
     local cp = math.cos(tur.pitch)
     local localDir = V(-math.sin(tur.yaw) * cp, math.sin(tur.pitch), -math.cos(tur.yaw) * cp)
     local worldDir = unit(cfToWorldVec(shipCF, localDir))
     local muzzlePos = cfToWorldPoint(shipCF, vadd(tur.localPos, vscale(localDir, 2.6)))
     fireSingle(modIdx, tur, true, muzzlePos, worldDir)
    end
   end
  end
 end

 -- Fire fixed forward weapons (69..73)
 for modIdx, wpn in pairs(sess.weapons or {}) do
  if isAlive(hp, modIdx) then
   local firing = resolveControl(modIdx, wpn.kind, false)
   if firing then
    if wpn.kind ~= 77 and sess.conveyor and sess.conveyor.weaponFed and sess.conveyor.weaponFed[modIdx] == false then
     pipeWarn(sess, sess.notify, "wpn" .. tostring(modIdx), "PIPE WEAPON TO MUNITIONS BAY / COCKPIT!", t)
    else
     local fdx, fdz = rotXZ(0, -1, wpn.rot)
     local localDir = V(fdx, 0, fdz)
     local worldDir = unit(cfToWorldVec(shipCF, localDir))
     local muzzlePos = cfToWorldPoint(shipCF, vadd(wpn.localPos, vscale(localDir, 2.5)))
     fireSingle(modIdx, wpn, false, muzzlePos, worldDir)
    end
   end
  end
 end

 syncTotalAmmo(sess, b, t, ammoDirty, hp)
 return {energyUsed = energyUsed, shotsFired = shotsFired}
end

-- === 9. HEAVY INDUSTRY, DOCKING & ALARMS ===
function SW.stepIndustry(sess, b, pl, t, hp, energy, bins, adjust, totals, moduleActive, notify)
 if not sess then return end
 notify = notify or sess.notify
 local function say(msg)
  if type(notify) == "function" then pcall(notify, msg) end
 end
 local function isActive(idx, kind)
  if type(moduleActive) == "function" then
   return moduleActive(idx, kind) == true
  end
  return true
 end

 local curEnergy = energy or 0
 if type(totals) == "function" and bins and bins[4] then
  local okE, val = pcall(totals, bins[4])
  if okE and type(val) == "number" then curEnergy = val end
 end
 local function spendEnergy(amt)
  curEnergy = math.max(0, curEnergy - amt)
  if type(adjust) == "function" and bins and bins[4] then
   pcall(adjust, bins[4], -amt)
  end
 end

 -- Ore Refinery (91): every 3.0s, 2 kg Ore + 18 kWh -> +1 kg RefinedAlloy
 if t >= (sess.nextRefinery or 0) then
  sess.nextRefinery = t + 3.0
  for idx in pairs(sess.refineries or {}) do
   if isAlive(hp, idx) and isActive(idx, 91) then
    if sess.conveyor and sess.conveyor.refineryFed and sess.conveyor.refineryFed[idx] == false then
     pipeWarn(sess, notify, "ref" .. tostring(idx), "PIPE REFINERY TO CARGO / COCKPIT!", t)
    else
     local ore = getStock(b, pl, "Ore")
     if ore >= 2 and curEnergy >= 18 then
      spendEnergy(18)
      local okT, fs = takeStock(b, pl, "Ore", 2)
      if okT then
       giveStock(b, pl, "RefinedAlloy", 1, fs > 0)
       say("REFINED +1 kg ALLOY (" .. tostring(SELL_PRICES.RefinedAlloy or 28) .. " SC/kg)")
      end
     end
    end
   end
  end
 end

 -- O2/H2 Ice Generator (83): every 2.0s, 1 kg Ore + 10 kWh -> +30s O2 + +20u Fuel
 if t >= (sess.nextO2Gen or 0) then
  sess.nextO2Gen = t + 2.0
  for idx in pairs(sess.o2Gens or {}) do
   if isAlive(hp, idx) and isActive(idx, 83) then
    if sess.conveyor and sess.conveyor.o2GenFed and sess.conveyor.o2GenFed[idx] == false then
     pipeWarn(sess, notify, "o2g" .. tostring(idx), "PIPE O2/H2 GEN TO CARGO / COCKPIT!", t)
    else
     local ore = getStock(b, pl, "Ore")
     if ore >= 1 and curEnergy >= 10 then
      spendEnergy(10)
      local okT = takeStock(b, pl, "Ore", 1)
      if okT then
       if type(adjust) == "function" and bins then
        if bins[1] then pcall(adjust, bins[1], 30) end
        if bins[2] then pcall(adjust, bins[2], 20) end
       end
       say("ICE GEN +30s O2 / +20u FUEL")
      end
     end
    end
   end
  end
 end

 -- Multi-Origin Coffee Roasters (13: up to 1000g/tick, 94: up to 5000g/tick):
 -- Min batch lowered to 250g (multiples of 10g -> 10:1 roasted yield, e.g. 1000g -> 100g, 250g -> 25g).
 if t >= (sess.nextXLRoast or 0) then
  sess.nextXLRoast = t + 2.2
  local function roastBatch(rawAvail, maxBatch)
   if rawAvail < 250 then return 0, 0, 0 end
   local capRaw = maxBatch * 1000
   local availStep = math.floor(rawAvail / 10) * 10
   local affordRaw = math.floor(curEnergy / 12 * 1000 / 10) * 10
   local takeRaw = math.min(capRaw, availStep, affordRaw)
   if takeRaw < 250 then return 0, 0, 0 end
   local outRoasted = math.floor(takeRaw / 10)
   local eCost = math.max(1, math.ceil(takeRaw * 12 / 1000))
   return takeRaw, outRoasted, eCost
  end
  local function processRoaster(idx, kind, maxBatch)
   if not (isAlive(hp, idx) and isActive(idx, kind)) then return end
   if sess.conveyor and sess.conveyor.roasterFed and sess.conveyor.roasterFed[idx] == false then
    pipeWarn(sess, notify, "rst" .. tostring(idx), "PIPE ROASTER TO CARGO / COCKPIT!", t)
    return
   end
   for _, prefix in ipairs({"Aether", "Pyro", "Cryo", "Java", "Alba"}) do
    local rawKey = prefix .. "Raw"
    local rawAmt = getStock(b, pl, rawKey)
    local rTake, rOut, rCost = roastBatch(rawAmt, maxBatch)
    if rTake >= 250 then
     spendEnergy(rCost)
     local okT, fs = takeStock(b, pl, rawKey, rTake)
     if okT then
      local outKey = prefix .. "Roasted"
      giveStock(b, pl, outKey, rOut, fs > 0)
      say("ROASTED +" .. rOut .. "g " .. string.upper(prefix) .. " (" .. tostring(SELL_PRICES[outKey] or 85) .. " SC/kg)")
     end
     return
    end
   end
   local beans = getStock(b, pl, "Coffee")
   local batch = math.min(maxBatch, beans, math.floor(curEnergy / 10))
   if batch >= 1 then
    spendEnergy(batch * 10)
    if type(adjust) == "function" and bins and bins[3] then
     pcall(adjust, bins[3], -batch)
    end
    local okT, fs = takeStock(b, pl, "Coffee", batch)
    if okT then
     giveStock(b, pl, "RoastedCoffee", batch, fs > 0)
     say("ROASTED +" .. batch .. " kg COFFEE (" .. tostring(SELL_PRICES.RoastedCoffee or 18) .. " SC/kg)")
    end
   end
  end
  for idx, entry in pairs(sess.roasters or {}) do
   processRoaster(idx, entry.kind or 13, entry.batch or 1)
  end
  for idx, entry in pairs(sess.xlRoasters or {}) do
   processRoaster(idx, entry.kind or 94, entry.batch or ROASTER_BATCH_FALLBACK[entry.kind] or 5)
  end
 end

 -- Multi-Origin Grinders & Infusers (14: 1, 95: 5, 159: 6, 160: 12, 161: 25 batches):
 -- Priority: JavaRoasted (100g -> 100g JavaInfused w/ 1 Ore & 24 kWh, else JavaGround @ 16 kWh)
 --        -> AlbaRoasted (100g -> 100g AlbaInfused w/ 1 Ore & 24 kWh, else AlbaGround @ 16 kWh)
 --        -> legacy RoastedCoffee (1 kg -> InfusedCoffee w/ 1 Ore & 20 kWh, else GroundCoffee @ 14 kWh)
 if t >= (sess.nextXLInfuse or 0) then
  sess.nextXLInfuse = t + 2.6
  local function processInfuser(idx, kind, maxBatch)
   if not (isAlive(hp, idx) and isActive(idx, kind)) then return end
   if sess.conveyor and sess.conveyor.infuserFed and sess.conveyor.infuserFed[idx] == false then
    pipeWarn(sess, notify, "inf" .. tostring(idx), "PIPE GRINDER TO ROASTER / CARGO!", t)
    return
   end
   for _, prefix in ipairs({"Aether", "Pyro", "Cryo", "Java", "Alba"}) do
    local roastedKey = prefix .. "Roasted"
    local roastedAmt = getStock(b, pl, roastedKey)
    if roastedAmt >= 100 then
     local ore = getStock(b, pl, "Ore")
     local iBatch = math.min(maxBatch, math.floor(roastedAmt / 100), ore, math.floor(curEnergy / 24))
     if iBatch >= 1 then
      spendEnergy(iBatch * 24)
      local okT, fs = takeStock(b, pl, roastedKey, iBatch * 100)
      if okT then
       takeStock(b, pl, "Ore", iBatch)
       local outKey = prefix .. "Infused"
       giveStock(b, pl, outKey, iBatch * 100, fs > 0)
       say("INFUSED +" .. (iBatch * 100) .. "g " .. string.upper(prefix) .. " RESERVE (" .. tostring(SELL_PRICES[outKey] or 340) .. " SC/kg)")
      end
      return
     end
     local gBatch = math.min(maxBatch, math.floor(roastedAmt / 100), math.floor(curEnergy / 16))
     if gBatch >= 1 then
      spendEnergy(gBatch * 16)
      local okT, fs = takeStock(b, pl, roastedKey, gBatch * 100)
      if okT then
       local outKey = prefix .. "Ground"
       giveStock(b, pl, outKey, gBatch * 100, fs > 0)
       say("GROUND +" .. (gBatch * 100) .. "g " .. string.upper(prefix) .. " ESPRESSO (" .. tostring(SELL_PRICES[outKey] or 170) .. " SC/kg)")
      end
      return
     end
    end
   end
   local roasted = getStock(b, pl, "RoastedCoffee")
   if roasted >= 1 then
    local ore = getStock(b, pl, "Ore")
    if ore >= 1 and curEnergy >= 20 then
     local batch = math.min(maxBatch, roasted, ore, math.floor(curEnergy / 20))
     if batch >= 1 then
      spendEnergy(batch * 20)
      local okT, fs = takeStock(b, pl, "RoastedCoffee", batch)
      if okT then
       takeStock(b, pl, "Ore", batch)
       giveStock(b, pl, "InfusedCoffee", batch, fs > 0)
       say("INFUSED +" .. batch .. " kg RESERVE (" .. tostring(SELL_PRICES.InfusedCoffee or 72) .. " SC/kg)")
      end
     end
    elseif curEnergy >= 14 then
     local batch = math.min(maxBatch, roasted, math.floor(curEnergy / 14))
     if batch >= 1 then
      spendEnergy(batch * 14)
      local okT, fs = takeStock(b, pl, "RoastedCoffee", batch)
      if okT then
       giveStock(b, pl, "GroundCoffee", batch, fs > 0)
       say("GROUND +" .. batch .. " kg ESPRESSO (" .. tostring(SELL_PRICES.GroundCoffee or 34) .. " SC/kg)")
      end
     end
    end
   end
  end
  for idx, entry in pairs(sess.infusers or {}) do
   processInfuser(idx, entry.kind or 14, entry.batch or 1)
  end
  for idx, entry in pairs(sess.xlInfusers or {}) do
   processInfuser(idx, entry.kind or 95, entry.batch or INFUSER_BATCH_FALLBACK[entry.kind] or 5)
  end
 end

 -- Ship Docking Connector (96): link to nearby other player ship within 18 studs
 local dockedTo = nil
 local shipCF = getBuildPivot(b)
 local fleet = hasRoblox and workspace and workspace:FindFirstChild("Ships") or nil
 if fleet and shipCF then
  for idx, dc in pairs(sess.dockConnectors or {}) do
   if isAlive(hp, idx) and isActive(idx, 96) then
    local connPos = cfToWorldPoint(shipCF, dc.localPos)
    for _, otherShip in ipairs(getChildrenSafe(fleet)) do
     if otherShip ~= (b and b.build) and otherShip.GetPivot then
      local okP, otherCF = pcall(function() return otherShip:GetPivot() end)
      if okP and otherCF and otherCF.Position and vdist(connPos, otherCF.Position) <= 18 then
       dockedTo = getAttr(otherShip, "OwnerUserId") or otherShip.Name
       break
      end
     end
    end
    if dockedTo ~= nil then break end
   end
  end
 end
 if dockedTo ~= sess.dockedTo then
  sess.dockedTo = dockedTo
  writeAttr(b and b.build, "DockedTo", dockedTo)
 end

 -- BreachSensor (88) & Red Alert Siren (100): flash neon crimson when breachAlert or wired channel active
 local flashOn = (math.sin(t * 10) > 0)
 local alertPulseHex = flashOn and "ff2b2b" or "4a1010"
 for idx, bs in pairs(sess.breachSensors or {}) do
  if isAlive(hp, idx) then
   local active = (sess.breachAlert == true) or (type(moduleActive) == "function" and moduleActive(idx, 88) == true)
   local hex = active and alertPulseHex or "4d3828"
   for _, led in ipairs(bs.leds) do setColorHex(led, hex) end
  end
 end
 for idx, sr in pairs(sess.sirens or {}) do
  if isAlive(hp, idx) then
   local active = (sess.breachAlert == true) or (type(moduleActive) == "function" and moduleActive(idx, 100) == true)
   local hex = active and alertPulseHex or "662020"
   for _, beacon in ipairs(sr.beacons) do setColorHex(beacon, hex) end
  end
 end
end

function SW.getShieldReduction(sess, hp, moduleActive)
 if not (sess and sess.shields) then return 0 end
 local total = 0
 local hasCap = false
 local hasApex = false
 for idx, entry in pairs(sess.shields) do
  if isAlive(hp, idx) and (type(moduleActive) ~= "function" or moduleActive(idx, entry.kind) == true) then
   local k = entry.kind
   total += entry.shield or SHIELD_POWER_FALLBACK[k] or 0.25
   if k == 80 or k == 167 then hasCap = true end
   if k == 168 or k == 169 then hasApex = true end
  end
 end
 local cap = hasApex and 0.90 or (hasCap and 0.75 or 0.55)
 return math.min(cap, total)
end

function SW.getCargoCapacity(blocks, hp)
 local maxKg = 5
 for i, blk in ipairs(blocks or {}) do
  if isAlive(hp, i) then
   local _, _, _, kind = unpackBlock(blk)
   local spec = CB and CB.get and CB.get(kind) or nil
   if spec and type(spec.cargo) == "number" then
    maxKg += spec.cargo
   elseif CARGO_CAP_FALLBACK[kind] then
    maxKg += CARGO_CAP_FALLBACK[kind]
   end
  end
 end
 return maxKg
end

return SW
