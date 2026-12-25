-- Aetheria Orbital Yard, 6 Landing Pads, 4 Mega Capital Drydocks (Bays 13..16),
-- East Wing Titan Mega-Yard (Bay 17), 3 Orbital Commercial Terminals, and Line S1 Skybus.
-- Zero HttpService dependency; uses explicit vector math helpers throughout.

local V = Vector3.new
local CF = CFrame.new
local CFA = CFrame.Angles
local C = Color3.fromHex
local Mat = Enum.Material

-- Explicit vector helpers
local function vdist(a, b)
	local dx = a.X - b.X
	local dy = a.Y - b.Y
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function vnorm(v, fallback)
	local l = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	if l < 1e-6 then
		return fallback or V(0, 0, -1)
	end
	return V(v.X / l, v.Y / l, v.Z / l)
end

local function vlerp(a, b, t)
	return V(
		a.X + (b.X - a.X) * t,
		a.Y + (b.Y - a.Y) * t,
		a.Z + (b.Z - a.Z) * t
	)
end

local function vcross(a, b)
	return V(
		a.Y * b.Z - a.Z * b.Y,
		a.Z * b.X - a.X * b.Z,
		a.X * b.Y - a.Y * b.X
	)
end

local function cfLook(pos, target)
	local fwd = vnorm(V(target.X - pos.X, target.Y - pos.Y, target.Z - pos.Z), V(0, 0, -1))
	local worldUp = math.abs(fwd.Y) > 0.96 and V(0, 0, 1) or V(0, 1, 0)
	local right = vnorm(vcross(fwd, worldUp), V(1, 0, 0))
	local up = vnorm(vcross(right, fwd), V(0, 1, 0))
	local back = V(-fwd.X, -fwd.Y, -fwd.Z)
	if CFrame.fromMatrix then
		return CFrame.fromMatrix(pos, right, up, back)
	end
	return CF(pos, target)
end

-- Safe Origins lookup with fallback
local function readOriginsStation()
	local ok, origins = pcall(function()
		if script and script.Parent then
			local o = script.Parent:FindFirstChild("Origins")
			if o then
				return require(o)
			end
		end
		return nil
	end)
	if ok and type(origins) == "table" and type(origins.station) == "table" then
		local st = origins.station
		local c = type(st.center) == "table" and st.center or nil
		if c and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number" then
			return V(c[1], c[2], c[3]), tonumber(st.padRadius) or 240, tonumber(st.bonus) or 1.15
		end
	end
	return V(2200, 2650, -3200), 240, 1.15
end

local DEFAULT_CENTER, DEFAULT_PAD_RADIUS, DEFAULT_BONUS = readOriginsStation()

-- Station palette (Star Citizen industrial titanium / slate / bone / brass / cyan / amber)
local PAL = {
	navy    = "101c29",
	slate   = "2c3d4b",
	steel   = "354757",
	bone    = "d8d6c6",
	brass   = "b57444",
	cyan    = "68ede7",
	amber   = "ffb971",
	gold    = "ffd166",
	emerald = "5ae6a0",
	crimson = "ff6b57",
	glass   = "7ec9d8",
}

-- Geometry constants
local PAD_RADIUS = 135
local PAD_ANGLES_DEG = { -20, 20, 60, 120, 160, 200 }
local BAY_Z_OFFSET = -175
local BAY_X_OFFSETS = { -135, -45, 45, 135 }
local TITAN_BAY_INDEX = 17
local TITAN_X_OFFSET = 260
local TITAN_Z_OFFSET = -195
local TITAN_LEASE_FEE = 25000
local REGISTRY_Z_OFFSET = -115

-- Build initial metadata before __call so callers can inspect coordinates immediately
local function makeLandingPadCoords(center)
	local out = {}
	for i, deg in ipairs(PAD_ANGLES_DEG) do
		local rad = math.rad(deg)
		out[i] = V(center.X + math.cos(rad) * PAD_RADIUS, center.Y, center.Z + math.sin(rad) * PAD_RADIUS)
	end
	return out
end

local function makeCapitalBayMeta(center)
	local out = {}
	for idx, ox in ipairs(BAY_X_OFFSETS) do
		local bayIndex = 12 + idx -- 13..16
		local bx = center.X + ox
		local by = center.Y + 0.4
		local bz = center.Z + BAY_Z_OFFSET
		local panelPos = V(bx + 16, center.Y + 4.4, bz + 33)
		out[bayIndex] = {
			center = V(bx, by, bz),
			gridY = by,
			panel = nil,
			panelPos = panelPos,
			gridLimits = { 7, 10, 10 },
		}
	end
	local tbx = center.X + TITAN_X_OFFSET
	local tby = center.Y + 0.4
	local tbz = center.Z + TITAN_Z_OFFSET
	out[TITAN_BAY_INDEX] = {
		center = V(tbx, tby, tbz),
		gridY = tby,
		panel = nil,
		panelPos = V(tbx + 22, center.Y + 4.4, tbz + 56),
		gridLimits = { 12, 14, 17 },
		isTitan = true,
	}
	return out
end

local M = {}
M.center = DEFAULT_CENTER
M.padRadius = DEFAULT_PAD_RADIUS
M.bonus = DEFAULT_BONUS
M.titanBay = TITAN_BAY_INDEX
M.titanLeaseFee = TITAN_LEASE_FEE
M.landingPads = makeLandingPadCoords(DEFAULT_CENTER)
M.capitalBays = makeCapitalBayMeta(DEFAULT_CENTER)
M.asterShuttlePos = V(118.0, 1599.65, -46.0)
M.aetheriaShuttlePos = V(DEFAULT_CENTER.X + 14.5, DEFAULT_CENTER.Y - 0.35, DEFAULT_CENTER.Z + 136.0)

-- Internal state for active server build
local activeSignal = nil
local activeHeartbeat = nil
local activeSkybus = nil
local lastTransfer = setmetatable({}, { __mode = "k" })

local function safeGetService(name)
	local ok, svc = pcall(function()
		return game:GetService(name)
	end)
	return ok and svc or nil
end

local function getServerTime()
	local ok, t = pcall(function()
		return workspace:GetServerTimeNow()
	end)
	if ok and type(t) == "number" then
		return t
	end
	return os.clock()
end

local function notifyPlayer(pl, msg)
	if activeSignal then
		pcall(function()
			activeSignal:FireClient(pl, msg, "Chime")
		end)
	end
end

function M.quickTransfer(pl, dest)
	if not pl or (dest ~= "Aetheria" and dest ~= "Aster") then
		return false
	end
	local now = os.clock()
	if (lastTransfer[pl] or 0) + 1.0 > now then
		return false
	end
	local char = pl.Character
	if not char then
		return false
	end
	local root = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChild("Humanoid")
	if not root or not root.Parent then
		return false
	end
	local isDev = pl:GetAttribute("Developer") == true
	if not isDev then
		if char:GetAttribute("Piloting") or char:GetAttribute("Flying") then
			notifyPlayer(pl, "Exit your ship before using Line S1 transfer.")
			return false
		end
		local asterPierPos = (activeSkybus and activeSkybus.asterBoardPos) or V(100.0, 1603.6, -46.0)
		local aethPierPos = (activeSkybus and activeSkybus.aetheriaBoardPos) or V(M.center.X - 2.0, M.center.Y + 3.6, M.center.Z + 136.0)
		local originPier = (dest == "Aetheria") and asterPierPos or aethPierPos
		if vdist(root.Position, originPier) > 36 then
			notifyPlayer(pl, "Go to the Line S1 pier to travel.")
			return false
		end
		if pl:GetAttribute("ShuttleTicket") ~= true then
			notifyPlayer(pl, ("Buy a Line S1 ticket (%d Space Credits) at the pier first!"):format(15))
			return false
		end
		pl:SetAttribute("ShuttleTicket", false)
	end
	lastTransfer[pl] = now
	if activeSkybus and type(activeSkybus.releaseRider) == "function" then
		activeSkybus.releaseRider(pl)
	end
	if hum then
		pcall(function()
			hum.Sit = false
			hum.PlatformStand = false
		end)
	end
	pcall(function()
		root.Anchored = false
		root.AssemblyLinearVelocity = V(0, 0, 0)
		root.AssemblyAngularVelocity = V(0, 0, 0)
	end)
	local targetCF
	if dest == "Aetheria" then
		local pos = (activeSkybus and activeSkybus.aetheriaBoardPos) or V(M.center.X - 2.0, M.center.Y + 3.6, M.center.Z + 136.0)
		targetCF = cfLook(pos, pos + V(1, 0, 0))
	else
		local pos = (activeSkybus and activeSkybus.asterBoardPos) or V(100.0, 1603.6, -46.0)
		targetCF = cfLook(pos, pos + V(1, 0, 0))
	end
	char:PivotTo(targetCF)
	char:SetAttribute("SuitO2", 100)
	if dest == "Aetheria" then
		notifyPlayer(pl, "Line S1  /  Arrived at Aetheria Pier.")
	else
		notifyPlayer(pl, "Line S1  /  Returned to Aster Sakura Pier.")
	end
	return true
end

-- Low-level part builders
local function mkPart(parent, cf, size, hex, solid, mat, trans, name)
	local a = Instance.new("Part")
	a.Name = name or "Part"
	a.Anchored = true
	a.Size = size
	a.CFrame = typeof(cf) == "CFrame" and cf or CF(cf)
	a.Material = mat or Mat.Metal
	a.Color = C(hex or PAL.slate)
	a.CanCollide = solid == true
	a.CanTouch = false
	a.CanQuery = solid == true or trans == nil or trans < 0.95
	a.Transparency = trans or 0
	a.CastShadow = mat ~= Mat.Neon and mat ~= Mat.Glass
	a.Parent = parent
	return a
end

local function mkNeon(parent, cf, size, hex, name)
	return mkPart(parent, cf, size, hex, false, Mat.Neon, 0, name or "Glow")
end

local function mkCyl(parent, cf, len, dia, hex, solid, mat, trans, name)
	local a = mkPart(parent, cf, V(len, dia, dia), hex, solid, mat, trans, name)
	a.Shape = Enum.PartType.Cylinder
	return a
end

local function mkSign(parent, cf, w, h, text, face, textColorHex, bgHex, fontSize)
	local a = mkPart(parent, cf, V(w, h, 0.2), bgHex or PAL.navy, false, Mat.SmoothPlastic, 0, "SignBoard")
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Back
	gui.LightInfluence = 0.08
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(math.max(64, math.floor(w * 40)), math.max(32, math.floor(h * 40)))
	gui.Adornee = a
	gui.Parent = a
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(0.94, 0.84)
	lbl.Position = UDim2.fromScale(0.03, 0.08)
	lbl.Text = text
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = fontSize == nil
	if fontSize then
		lbl.TextSize = fontSize
	end
	lbl.TextColor3 = C(textColorHex or PAL.bone)
	lbl.Parent = gui
	return lbl, a
end

local function mkBanner(parent, cf, w, h, title, subtitle, accentHex, bothSides)
	local board = mkPart(parent, cf, V(w, h, 0.36), PAL.navy, false, Mat.SmoothPlastic, 0, "BannerBoard")
	mkPart(parent, cf * CF(0, h / 2 + 0.14, 0), V(w + 0.6, 0.28, 0.5), PAL.brass, false, Mat.Metal, 0, "BannerTrimTop")
	mkPart(parent, cf * CF(0, -h / 2 - 0.14, 0), V(w + 0.6, 0.28, 0.5), PAL.brass, false, Mat.Metal, 0, "BannerTrimBot")
	mkNeon(parent, cf * CF(0, -h / 2 + 0.1, 0), V(w - 0.4, 0.12, 0.44), accentHex or PAL.cyan, "BannerGlow")
	local faces = bothSides and { Enum.NormalId.Front, Enum.NormalId.Back } or { Enum.NormalId.Back }
	local labels = {}
	for _, face in ipairs(faces) do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.LightInfluence = 0.05
		g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize = Vector2.new(math.max(256, math.floor(w * 36)), math.max(96, math.floor(h * 36)))
		g.Adornee = board
		g.Parent = board
		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = C("0c1622")
		bg.BorderSizePixel = 0
		bg.Parent = g
		local stroke = Instance.new("UIStroke")
		stroke.Color = C(accentHex or PAL.cyan)
		stroke.Thickness = 3
		stroke.Transparency = 0.3
		stroke.Parent = bg
		local tLbl = Instance.new("TextLabel")
		tLbl.Size = UDim2.new(0.94, 0, subtitle and 0.54 or 0.8, 0)
		tLbl.Position = UDim2.new(0.03, 0, subtitle and 0.08 or 0.1, 0)
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.GothamBold
		tLbl.TextScaled = true
		tLbl.TextColor3 = C(PAL.bone)
		tLbl.Text = title
		tLbl.Parent = bg
		local sLbl
		if subtitle then
			sLbl = Instance.new("TextLabel")
			sLbl.Size = UDim2.new(0.92, 0, 0.28, 0)
			sLbl.Position = UDim2.new(0.04, 0, 0.65, 0)
			sLbl.BackgroundTransparency = 1
			sLbl.Font = Enum.Font.GothamMedium
			sLbl.TextScaled = true
			sLbl.TextColor3 = C(accentHex or PAL.cyan)
			sLbl.Text = subtitle
			sLbl.Parent = bg
		end
		table.insert(labels, { title = tLbl, sub = sLbl })
	end
	return board, labels
end

local function mkPrompt(parent, objText, actText, distMax, holdDur)
	local q = Instance.new("ProximityPrompt")
	q.KeyboardKeyCode = Enum.KeyCode.F
	q.ObjectText = objText
	q.ActionText = actText
	q.HoldDuration = holdDur or 0.16
	q.MaxActivationDistance = distMax or 10
	q.RequiresLineOfSight = false
	q.Parent = parent
	return q
end

local function mkLight(parent, colorHex, brightness, range)
	local ok, l = pcall(function()
		local pl = Instance.new("PointLight")
		pl.Color = C(colorHex)
		pl.Brightness = brightness or 1.4
		pl.Range = range or 32
		pl.Parent = parent
		return pl
	end)
	return ok and l or nil
end

local function mkRing(parent, centerCF, radius, segments, thickness, height, hex, mat, solid, name)
	local chord = 2 * radius * math.sin(math.pi / segments) + thickness * 0.45
	local parts = {}
	for i = 0, segments - 1 do
		local a = (i / segments) * math.pi * 2
		local x = math.cos(a) * radius
		local z = math.sin(a) * radius
		local segCF = centerCF * CF(x, 0, z) * CFA(0, -a, 0)
		local seg = mkPart(parent, segCF, V(thickness, height, chord), hex, solid, mat, 0, name or "RingSeg")
		table.insert(parts, seg)
	end
	return parts
end

-- Build a DockPanel terminal consistent with Heights/Bays.lua
local function buildDockPanel(parent, baseCF, index, title, actionText, signal, accentHex)
	local accent = accentHex or PAL.cyan
	local m = Instance.new("Model")
	m.Name = "DockTerminal_" .. tostring(index)
	m.Parent = parent
	mkPart(m, baseCF * CF(0, 1.15, -0.22), V(2.4, 2.3, 1.05), PAL.steel, true, Mat.Metal, 0, "Pedestal")
	mkPart(m, baseCF * CF(0, 0.2, 0), V(3.6, 0.4, 2.2), PAL.navy, true, Mat.Metal, 0, "Plinth")
	mkNeon(m, baseCF * CF(0, 0.44, 0.96), V(3.2, 0.08, 0.1), accent, "BaseGlow")
	mkPart(m, baseCF * CF(0, 4.4, 0), V(3.7, 4.7, 0.72), PAL.brass, true, Mat.Metal, 0, "Frame")
	local screen = mkPart(m, baseCF * CF(0, 4.4, 0.46), V(3.22, 4.26, 0.34), PAL.navy, true, Mat.SmoothPlastic, 0, "DockPanel")
	screen:SetAttribute("Dock", title)
	screen:SetAttribute("Index", index)
	local q = mkPrompt(screen, title, actionText or "Access Capital Terminal", 10, 0.16)
	-- Prompt handling is bound once by Heights/Bays.lua
	mkLight(screen, accent, 1.1, 14)
	return screen, q
end

-- Helper to construct a welded part relative to a moving shuttle PrimaryPart
local function mkShuttlePart(model, chassis, relCF, size, hex, mat, trans, collide, name)
	local p = Instance.new("Part")
	p.Name = name or "ShuttlePart"
	p.Size = size
	p.CFrame = chassis.CFrame * relCF
	p.Color = C(hex)
	p.Material = mat or Mat.Metal
	p.Transparency = trans or 0
	p.CanCollide = collide == true
	p.CanTouch = false
	p.CanQuery = collide == true
	p.CastShadow = mat ~= Mat.Neon and mat ~= Mat.Glass
	p.Massless = true
	p.Anchored = false
	p.Parent = model
	local ok = pcall(function()
		local w = Instance.new("WeldConstraint")
		w.Part0 = chassis
		w.Part1 = p
		w.Parent = p
	end)
	if not ok then
		p.Anchored = true
	end
	return p
end

-- os_aetheria_core.lua
-- Spliced directly into Heights/OrbitalStation.lua (replaces sections 1, 2, and 4).
--
-- Expected scope dependencies defined above this snippet:
--   V = Vector3.new, CF = CFrame.new, CFA = CFrame.Angles, C = Color3.fromHex, Mat = Enum.Material
--   PAL = { navy, slate, steel, bone, brass, cyan, amber, gold, emerald, crimson, glass }
--   PAD_RADIUS = 135, PAD_ANGLES_DEG = { -20, 20, 60, 120, 160, 200 }
--   mkPart(parent, cf, size, hex, solid, mat, trans, name)
--   mkNeon(parent, cf, size, hex, name)
--   mkCyl(parent, cf, len, dia, hex, solid, mat, trans, name)
--   mkSign(parent, cf, w, h, text, face, textColorHex, bgHex, fontSize)
--   mkBanner(parent, cf, w, h, title, subtitle, accentHex, bothSides)
--   mkPrompt(parent, objText, actText, distMax, holdDur)
--   mkLight(parent, colorHex, brightness, range)
--   mkRing(parent, centerCF, radius, segments, thickness, height, hex, mat, solid, name)
--   cfLook(pos, target)
--
-- Exported local functions (spliced in scope for __call):
--   buildConcourse(root, center) -> {
--     halo1Origin, halo1Offsets, halo2Origin, halo2Offsets,
--     beaconOrigin, beaconArm, beaconL, beaconR,
--     orreryOrigin, orreryItems, -- optional per-item spin: { part, rel, speed }
--   }
--   buildLandingPads(root, center) -> { Vector3, ... } (6 pad-top centers)
--   buildCommercialTerminals(root, center) -> { { origin, items, speed }, ... }

-- Local math/geometry helpers so this snippet stays self-contained
local function _vdist(a, b)
	local dx = a.X - b.X
	local dy = a.Y - b.Y
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function _vnorm(v, fallback)
	local l = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	if l < 1e-6 then
		return fallback or V(0, 0, -1)
	end
	return V(v.X / l, v.Y / l, v.Z / l)
end

local function _vlerp(a, b, t)
	return V(
		a.X + (b.X - a.X) * t,
		a.Y + (b.Y - a.Y) * t,
		a.Z + (b.Z - a.Z) * t
	)
end

local function _vcross(a, b)
	return V(
		a.Y * b.Z - a.Z * b.Y,
		a.Z * b.X - a.X * b.Z,
		a.X * b.Y - a.Y * b.X
	)
end

local function _fromBasis(pos, right, up)
	local r = _vnorm(right, V(1, 0, 0))
	local u = _vnorm(up, V(0, 1, 0))
	local back = _vnorm(_vcross(r, u), V(0, 0, 1))
	u = _vnorm(_vcross(back, r), V(0, 1, 0))
	return CFrame.fromMatrix(pos, r, u, back)
end

local function _normDegDiff(a, b)
	return ((a - b + 180) % 360) - 180
end

local function _mkWedge(parent, cf, size, hex, solid, mat, trans, name)
	local w = Instance.new("WedgePart")
	w.Name = name or "Wedge"
	w.Anchored = true
	w.Size = size
	w.CFrame = cf
	w.Material = mat or Mat.Glass
	w.Color = C(hex or PAL.glass)
	w.CanCollide = solid == true
	w.CanTouch = false
	w.CanQuery = solid == true or trans == nil or trans < 0.95
	w.Transparency = trans or 0
	w.CastShadow = mat ~= Mat.Neon and mat ~= Mat.Glass
	w.Parent = parent
	return w
end

-- Exact watertight glass trapezoid built from 1 center rectangle + 2 WedgePart flares.
-- p00, p10 = bottom edge (left -> right); p01, p11 = top edge (left -> right).
local function _mkGlassTrap(parent, p00, p10, p01, p11, thickness, hex, trans, name)
	local botMid = _vlerp(p00, p10, 0.5)
	local topMid = _vlerp(p01, p11, 0.5)
	local quadCenter = _vlerp(botMid, topMid, 0.5)

	local botW = _vdist(p00, p10)
	local topW = _vdist(p01, p11)
	local slantH = _vdist(botMid, topMid) + 0.36
	local shoulderW = math.max(0.05, (botW - topW) * 0.5)

	local rightVec = _vnorm(V(p10.X - p00.X, p10.Y - p00.Y, p10.Z - p00.Z), V(1, 0, 0))
	local upVec = _vnorm(V(topMid.X - botMid.X, topMid.Y - botMid.Y, topMid.Z - botMid.Z), V(0, 1, 0))
	local baseCF = _fromBasis(quadCenter, rightVec, upVec)

	-- Center pane
	mkPart(parent, baseCF, V(topW + 0.24, slantH, thickness), hex, false, Mat.Glass, trans, name or "DomeGlass")

	-- Left flare wedge: +Z inward (+rightVec), -Z outward (-rightVec), thickness along X
	if shoulderW > 0.08 then
		local leftPos = baseCF:PointToWorldSpace(V(-(topW + shoulderW) * 0.5, 0, 0))
		local leftX = _vnorm(_vcross(upVec, rightVec), V(0, 0, 1))
		local leftCF = CFrame.fromMatrix(leftPos, leftX, upVec, rightVec)
		_mkWedge(parent, leftCF, V(thickness, slantH, shoulderW + 0.2), hex, false, Mat.Glass, trans, (name or "DomeGlass") .. "L")

		-- Right flare wedge: +Z inward (-rightVec), -Z outward (+rightVec)
		local rightPos = baseCF:PointToWorldSpace(V((topW + shoulderW) * 0.5, 0, 0))
		local negRight = V(-rightVec.X, -rightVec.Y, -rightVec.Z)
		local rightX = _vnorm(_vcross(upVec, negRight), V(0, 0, -1))
		local rightCF = CFrame.fromMatrix(rightPos, rightX, upVec, negRight)
		_mkWedge(parent, rightCF, V(thickness, slantH, shoulderW + 0.2), hex, false, Mat.Glass, trans, (name or "DomeGlass") .. "R")
	end
end

local function _mkCylRing(parent, centerCF, radius, thickness, height, hex, mat, name)
	-- Uses segmented perimeter ring matching crisp architectural curve (smooth at 36-48 segs)
	local segs = radius > 50 and 48 or (radius > 20 and 36 or 24)
	return mkRing(parent, centerCF, radius, segs, thickness, height, hex, mat, false, name)
end

-- Helper to place a sleek glowing sakura/amber orbital planter
local function _mkOrbitalPlanter(parent, baseCF, scale, accentHex, name)
	local s = scale or 1
	local m = Instance.new("Model")
	m.Name = name or "OrbitalPlanter"
	m.Parent = parent

	-- Sculpted slate + brass tapered bowl
	mkCyl(m, baseCF * CF(0, 0.25 * s, 0) * CFA(0, 0, math.pi / 2), 0.5 * s, 3.2 * s, PAL.navy, true, Mat.Metal, 0, "PlanterBase")
	mkCyl(m, baseCF * CF(0, 0.85 * s, 0) * CFA(0, 0, math.pi / 2), 0.9 * s, 4.4 * s, "243544", true, Mat.Metal, 0, "PlanterBowl")
	mkCyl(m, baseCF * CF(0, 1.32 * s, 0) * CFA(0, 0, math.pi / 2), 0.14 * s, 4.7 * s, PAL.brass, true, Mat.Metal, 0, "PlanterRim")
	mkCyl(m, baseCF * CF(0, 1.28 * s, 0) * CFA(0, 0, math.pi / 2), 0.12 * s, 3.9 * s, "1d2f3a", false, Mat.Slate, 0, "PlanterSoil")
	mkNeon(m, baseCF * CF(0, 0.52 * s, 0), V(3.4 * s, 0.08 * s, 0.08 * s), accentHex or PAL.amber, "PlanterGlow")

	-- Stylized sculptural bonsai/sakura trunk
	mkPart(m, baseCF * CF(0, 2.35 * s, 0) * CFA(0.08, 0.2, 0.12), V(0.38 * s, 2.2 * s, 0.38 * s), "4b3b34", false, Mat.Wood, 0, "TrunkMain")
	mkPart(m, baseCF * CF(-0.5 * s, 3.1 * s, 0.2 * s) * CFA(0.15, 0, 0.55), V(0.24 * s, 1.5 * s, 0.24 * s), "4b3b34", false, Mat.Wood, 0, "BranchL")
	mkPart(m, baseCF * CF(0.55 * s, 3.25 * s, -0.18 * s) * CFA(-0.18, 0, -0.52), V(0.22 * s, 1.45 * s, 0.22 * s), "4b3b34", false, Mat.Wood, 0, "BranchR")

	-- Luminous sakura / amber canopy puffs
	local blossoms = {
		{ CF(0, 3.85 * s, 0), 2.1 * s, "ffb6c9", 0.18 },
		{ CF(-1.05 * s, 3.55 * s, 0.35 * s), 1.55 * s, "ffd1dc", 0.22 },
		{ CF(1.1 * s, 3.65 * s, -0.3 * s), 1.6 * s, "ffb9cc", 0.2 },
		{ CF(0.15 * s, 4.45 * s, 0.25 * s), 1.35 * s, "ffe0e8", 0.28 },
		{ CF(-0.25 * s, 3.5 * s, -0.65 * s), 1.25 * s, "ffd4a3", 0.32 },
	}
	for i, b in ipairs(blossoms) do
		local p = mkPart(m, baseCF * b[1], V(b[2], b[2] * 0.72, b[2]), b[3], false, Mat.Neon, b[4], "Blossom" .. i)
		p.Shape = Enum.PartType.Ball
		if i == 1 then
			mkLight(p, "ffd0c4", 0.65, 16 * s)
		end
	end
	return m
end

-- Helper to attach a crisp SurfaceGui screen face onto a terminal screen part
local function _attachTerminalGui(screenPart, title, subtitle, accentHex, tagText, footerText)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0.04
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(520, 420)
	gui.Adornee = screenPart
	gui.Parent = screenPart

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = C("0a1420")
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local stroke = Instance.new("UIStroke")
	stroke.Color = C(accentHex)
	stroke.Thickness = 5
	stroke.Transparency = 0.2
	stroke.Parent = bg

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0.16, 0)
	header.BackgroundColor3 = C(accentHex)
	header.BackgroundTransparency = 0.84
	header.BorderSizePixel = 0
	header.Parent = bg

	local tag = Instance.new("TextLabel")
	tag.Size = UDim2.new(0.9, 0, 0.8, 0)
	tag.Position = UDim2.new(0.05, 0, 0.1, 0)
	tag.BackgroundTransparency = 1
	tag.Font = Enum.Font.GothamBold
	tag.TextScaled = true
	tag.TextColor3 = C(accentHex)
	tag.Text = tagText
	tag.Parent = header

	local tLbl = Instance.new("TextLabel")
	tLbl.Size = UDim2.new(0.88, 0, 0.26, 0)
	tLbl.Position = UDim2.new(0.06, 0, 0.23, 0)
	tLbl.BackgroundTransparency = 1
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextScaled = true
	tLbl.TextColor3 = C("f2f0e6")
	tLbl.Text = title
	tLbl.Parent = bg

	local sLbl = Instance.new("TextLabel")
	sLbl.Size = UDim2.new(0.86, 0, 0.16, 0)
	sLbl.Position = UDim2.new(0.07, 0, 0.52, 0)
	sLbl.BackgroundTransparency = 1
	sLbl.Font = Enum.Font.GothamMedium
	sLbl.TextScaled = true
	sLbl.TextColor3 = C(accentHex)
	sLbl.Text = subtitle
	sLbl.Parent = bg

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(0.76, 0, 0.015, 0)
	bar.Position = UDim2.new(0.12, 0, 0.72, 0)
	bar.BackgroundColor3 = C(accentHex)
	bar.BackgroundTransparency = 0.45
	bar.BorderSizePixel = 0
	bar.Parent = bg

	local foot = Instance.new("TextLabel")
	foot.Size = UDim2.new(0.86, 0, 0.13, 0)
	foot.Position = UDim2.new(0.07, 0, 0.78, 0)
	foot.BackgroundTransparency = 1
	foot.Font = Enum.Font.GothamBold
	foot.TextScaled = true
	foot.TextColor3 = C(PAL.bone)
	foot.Text = footerText or "PRESS [F] TO INTERACT"
	foot.Parent = bg
end

-- ============================================================
-- 1. Grand Orbital Ring & Central Concourse Atrium Dome
-- ============================================================
local function buildConcourse(root, center)
	local f = Instance.new("Folder")
	f.Name = "CentralConcourse"
	f.Parent = root

	local cx, cy, cz = center.X, center.Y, center.Z
	local base = CF(cx, cy, cz)
	local DECK_R = 68
	local DECK_SLATE = "172636"
	local DECK_TERRAZZO = "e5e2d7"

	-- ----------------------------------------------------------
	-- 1a. Multi-Tier Circular Deck & Chamfered Under-Hull Skirt
	-- ----------------------------------------------------------
	-- Primary solid circular cylinder deck (r = 68, top flush at cy)
	mkCyl(f, base * CF(0, -1.6, 0) * CFA(0, 0, math.pi / 2), 3.2, DECK_R * 2, PAL.navy, true, Mat.Metal, 0, "ConcourseDeck")
	-- Crisp terrazzo/ivory upper walking surface (micro-raised 0.02 studs to eliminate z-fighting)
	mkCyl(f, base * CF(0, -0.04, 0) * CFA(0, 0, math.pi / 2), 0.12, (DECK_R - 1.2) * 2, DECK_TERRAZZO, false, Mat.Marble, 0, "ConcourseTerrazzo")
	-- Brushed titanium & brass outer chamfered fascia collar
	_mkCylRing(f, base * CF(0, -0.55, 0), DECK_R + 0.15, 2.2, 1.4, PAL.slate, Mat.Metal, "DeckEdgeFascia")
	_mkCylRing(f, base * CF(0, 0.05, 0), DECK_R - 0.85, 1.1, 0.16, PAL.brass, Mat.Metal, "DeckEdgeBrassTrim")
	_mkCylRing(f, base * CF(0, -1.35, 0), DECK_R + 0.7, 0.55, 0.28, PAL.cyan, Mat.Neon, "DeckEdgeGlow")

	-- Seamless threshold landing aprons where circular edge meets straight N/S bridges
	-- North bridge (X in [-13, 13], south edge at cz - 66.5)
	mkPart(f, base * CF(0, -1.52, -66.8), V(26, 3.04, 5.2), PAL.navy, true, Mat.Metal, 0, "NorthThresholdDeck")
	mkPart(f, base * CF(0, 0.0, -66.8), V(22, 0.08, 5.0), DECK_SLATE, false, Mat.SmoothPlastic, 0, "NorthThresholdInlay")
	-- South Skybus bridge (X in [-14, 0.6], north edge at cz + 69.0)
	mkPart(f, base * CF(-6.7, -1.52, 67.6), V(14.8, 3.04, 6.2), PAL.navy, true, Mat.Metal, 0, "SouthThresholdDeck")
	mkPart(f, base * CF(-6.7, 0.0, 67.6), V(12.2, 0.08, 6.0), DECK_SLATE, false, Mat.SmoothPlastic, 0, "SouthThresholdInlay")

	-- Chamfered layered under-hull skirt (r = 66 -> 56 -> 44 -> 32 -> 22)
	local hullTiers = {
		{ r = 66, h = 2.8, y = -4.6, col = "1b2b3b", mat = Mat.Metal, name = "UnderSkirt66" },
		{ r = 56, h = 3.8, y = -7.9, col = PAL.slate, mat = Mat.Metal, name = "UnderSkirt56" },
		{ r = 44, h = 4.6, y = -12.1, col = PAL.navy, mat = Mat.Metal, name = "UnderSkirt44" },
		{ r = 32, h = 5.0, y = -16.9, col = "1b2c3d", mat = Mat.Metal, name = "UnderSkirt32" },
		{ r = 22, h = 5.6, y = -22.2, col = PAL.navy, mat = Mat.Metal, name = "UnderSkirt22" },
	}
	for _, tier in ipairs(hullTiers) do
		mkCyl(f, base * CF(0, tier.y, 0) * CFA(0, 0, math.pi / 2), tier.h, tier.r * 2, tier.col, false, tier.mat, 0, tier.name)
	end
	-- Subtle underside brass collars & cyan thruster/stabilizer rings
	_mkCylRing(f, base * CF(0, -6.1, 0), 61.2, 1.4, 0.6, PAL.brass, Mat.Metal, "UnderBrass61")
	_mkCylRing(f, base * CF(0, -14.2, 0), 44.6, 1.1, 0.55, PAL.cyan, Mat.Neon, "UnderStabilizerRing")
	_mkCylRing(f, base * CF(0, -24.8, 0), 21.6, 1.6, 0.9, PAL.cyan, Mat.Neon, "UnderReactorRing")
	local coreCap = mkCyl(f, base * CF(0, -25.4, 0) * CFA(0, 0, math.pi / 2), 1.4, 24, "163547", false, Mat.Neon, 0.25, "UnderReactorCore")
	mkLight(coreCap, PAL.cyan, 0.85, 65)

	-- 12 Deep radial titanium keel trusses tying outer deck rim cleanly to lower reactor core
	for i = 0, 11 do
		local a = (i / 12) * math.pi * 2
		local r0 = V(math.cos(a) * 63.5, -3.2, math.sin(a) * 63.5)
		local r1 = V(math.cos(a) * 20.5, -24.6, math.sin(a) * 20.5)
		local mid = _vlerp(r0, r1, 0.5)
		local len = _vdist(r0, r1)
		local strutCF = cfLook(center + mid, center + r1)
		mkPart(f, strutCF, V(1.9, 3.0, len), PAL.steel, false, Mat.Metal, 0, "KeelTruss")
		mkPart(f, strutCF * CF(0, -1.65, 0), V(0.75, 0.45, len * 0.92), PAL.brass, false, Mat.Metal, 0, "KeelTrussTrim")
	end

	-- ----------------------------------------------------------
	-- 1b. Inlaid Terrazzo & Deep-Slate Radial Walkway Avenues
	-- ----------------------------------------------------------
	_mkCylRing(f, base * CF(0, 0.03, 0), 59.5, 1.6, 0.08, DECK_SLATE, Mat.SmoothPlastic, "FloorOuterBand")
	_mkCylRing(f, base * CF(0, 0.04, 0), 58.6, 0.28, 0.08, PAL.brass, Mat.Metal, "FloorBrassOuter")
	_mkCylRing(f, base * CF(0, 0.03, 0), 28.0, 2.2, 0.08, DECK_SLATE, Mat.SmoothPlastic, "FloorMidRing")
	_mkCylRing(f, base * CF(0, 0.04, 0), 26.8, 0.22, 0.08, PAL.cyan, Mat.Neon, "FloorCyanMid")
	_mkCylRing(f, base * CF(0, 0.04, 0), 14.2, 0.24, 0.08, PAL.brass, Mat.Metal, "FloorBrassInner")

	-- Radial avenues to North (-90), South (+90), and all 6 Landing Pads
	local function addWalkwayInlay(deg, width, accentHex, rStart, rEnd)
		local rad = math.rad(deg)
		local midR = (rStart + rEnd) * 0.5
		local len = rEnd - rStart
		local wCF = base * CF(math.cos(rad) * midR, 0.01, math.sin(rad) * midR) * CFA(0, -rad, 0)
		mkPart(f, wCF, V(len, 0.07, width), DECK_SLATE, false, Mat.SmoothPlastic, 0, "RadialAvenue")
		for _, s in ipairs({ -1, 1 }) do
			mkPart(f, wCF * CF(0, 0.022, s * (width * 0.5 - 0.16)), V(len - 0.4, 0.05, 0.22), PAL.brass, false, Mat.Metal, 0, "AvenueBrassEdge")
			mkNeon(f, wCF * CF(0, 0.028, s * (width * 0.5 - 0.65)), V(len - 1.2, 0.04, 0.12), accentHex, "AvenueGuideLED")
		end
	end

	-- Primary North & South grand boulevards
	addWalkwayInlay(-90, 14.0, PAL.cyan, 11.5, 66.8)
	addWalkwayInlay(90, 12.2, PAL.amber, 11.5, 66.8)
	-- 6 radial Landing Pad avenues
	for i, deg in ipairs(PAD_ANGLES_DEG) do
		addWalkwayInlay(deg, 8.6, i % 2 == 0 and PAL.amber or PAL.cyan, 12.5, 66.6)
	end

	-- ----------------------------------------------------------
	-- 1c. Centerpiece: Rotating Holographic Planetary Orrery
	-- ----------------------------------------------------------
	-- Low walk-around circular marble/slate/brass plinth (r = 8.5, height = 1.6)
	mkCyl(f, base * CF(0, 0.42, 0) * CFA(0, 0, math.pi / 2), 0.84, 17.0, PAL.slate, true, Mat.Metal, 0, "OrreryPlinthStep")
	mkCyl(f, base * CF(0, 1.18, 0) * CFA(0, 0, math.pi / 2), 0.72, 14.6, DECK_TERRAZZO, true, Mat.Marble, 0, "OrreryPlinthTop")
	mkCyl(f, base * CF(0, 1.56, 0) * CFA(0, 0, math.pi / 2), 0.12, 12.2, DECK_SLATE, false, Mat.SmoothPlastic, 0, "OrreryEmitterPad")
	_mkCylRing(f, base * CF(0, 0.86, 0), 8.35, 0.35, 0.16, PAL.brass, Mat.Metal, "OrreryBrassLip")
	_mkCylRing(f, base * CF(0, 1.58, 0), 6.2, 0.24, 0.1, PAL.cyan, Mat.Neon, "OrreryEmitterGlow")
	_mkCylRing(f, base * CF(0, 1.62, 0), 2.8, 0.18, 0.1, PAL.amber, Mat.Neon, "OrreryCoreRing")

	-- Subtle vertical holographic emitter projection beam (non-colliding, translucent)
	local projBeam = mkCyl(f, base * CF(0, 6.4, 0) * CFA(0, 0, math.pi / 2), 9.6, 2.6, PAL.cyan, false, Mat.Neon, 0.90, "OrreryBeam")
	projBeam.CastShadow = false

	-- 4 sleek curved bench segments + 4 glowing orbital planters in diagonals (NE, NW, SE, SW)
	for _, diagDeg in ipairs({ -45, 45, 135, 225 }) do
		local rad = math.rad(diagDeg)
		-- Curved bench segment (~12.4 radius, split into 2 angled segments for smooth curve)
		for _, offDeg in ipairs({ -9, 9 }) do
			local a = math.rad(diagDeg + offDeg)
			local bCF = base * CF(math.cos(a) * 12.2, 0, math.sin(a) * 12.2) * CFA(0, -a, 0)
			mkPart(f, bCF * CF(0, 0.55, 0), V(1.75, 1.1, 3.6), PAL.navy, true, Mat.Metal, 0, "BenchBase")
			mkPart(f, bCF * CF(0, 1.24, 0), V(2.05, 0.34, 3.75), "d9d4c6", true, Mat.Fabric, 0, "BenchCushion")
			mkPart(f, bCF * CF(-0.78, 1.12, 0), V(0.28, 0.12, 3.7), PAL.brass, false, Mat.Metal, 0, "BenchBrassEdge")
			mkNeon(f, bCF * CF(0.9, 0.16, 0), V(0.08, 0.08, 3.4), PAL.amber, "BenchUnderGlow")
		end
		-- Delicate glowing sakura/amber orbital planter seated outside bench corners
		local pCF = base * CF(math.cos(rad) * 17.8, 0, math.sin(rad) * 17.8) * CFA(0, -rad, 0)
		_mkOrbitalPlanter(f, pCF, 0.92, (diagDeg == -45 or diagDeg == 135) and PAL.amber or PAL.cyan, "AtriumPlanter")
	end

	-- Rotating Holographic Planetary Orrery at Y = center.Y + 12
	local orreryOrigin = base * CF(0, 12, 0)
	local orreryItems = {}

	-- Glowing sun/star core (Aster)
	local starCore = mkPart(f, orreryOrigin, V(4.2, 4.2, 4.2), PAL.amber, false, Mat.Neon, 0, "OrreryStarAster")
	starCore.Shape = Enum.PartType.Ball
	local starCorona = mkPart(f, orreryOrigin, V(5.4, 5.4, 5.4), PAL.gold, false, Mat.Neon, 0.72, "OrreryStarCorona")
	starCorona.Shape = Enum.PartType.Ball
	mkLight(starCore, "ffd8a6", 0.90, 48)

	-- 2 tilted rotating brass/cyan gimbal rings
	local gimbal1Tilt = CFA(math.rad(24), 0, math.rad(14))
	local gimbal2Tilt = CFA(math.rad(-28), math.rad(35), math.rad(-18))
	local g1Parts = mkRing(f, orreryOrigin * gimbal1Tilt, 7.6, 28, 0.28, 0.36, PAL.brass, Mat.Metal, false, "OrreryGimbalBrass")
	local g1Glow = mkRing(f, orreryOrigin * gimbal1Tilt, 7.35, 28, 0.12, 0.16, PAL.amber, Mat.Neon, false, "OrreryGimbalAmber")
	local g2Parts = mkRing(f, orreryOrigin * gimbal2Tilt, 10.6, 32, 0.24, 0.3, PAL.cyan, Mat.Neon, false, "OrreryGimbalCyan")

	for _, list in ipairs({ g1Parts, g1Glow }) do
		for _, pt in ipairs(list) do
			table.insert(orreryItems, { part = pt, rel = orreryOrigin:ToObjectSpace(pt.CFrame), speed = 0.26 })
		end
	end
	for _, pt in ipairs(g2Parts) do
		table.insert(orreryItems, { part = pt, rel = orreryOrigin:ToObjectSpace(pt.CFrame), speed = -0.19 })
	end

	-- Miniature orbiting planets: Nova-9 (amber) & Java-7 (emerald) + moon
	local novaRel = gimbal1Tilt * CF(7.6, 0, 0)
	local nova = mkPart(f, orreryOrigin * novaRel, V(1.65, 1.65, 1.65), PAL.amber, false, Mat.Neon, 0.05, "OrreryNova9")
	nova.Shape = Enum.PartType.Ball
	local novaRing = mkRing(f, orreryOrigin * novaRel * CFA(0.45, 0, 0.25), 1.45, 14, 0.14, 0.08, PAL.gold, Mat.Metal, false, "Nova9Ring")
	table.insert(orreryItems, { part = nova, rel = novaRel, speed = 0.55 })
	for _, pt in ipairs(novaRing) do
		table.insert(orreryItems, { part = pt, rel = orreryOrigin:ToObjectSpace(pt.CFrame), speed = 0.55 })
	end

	local javaRel = gimbal2Tilt * CF(-10.6, 0, 0)
	local java = mkPart(f, orreryOrigin * javaRel, V(1.9, 1.9, 1.9), PAL.emerald, false, Mat.Neon, 0.05, "OrreryJava7")
	java.Shape = Enum.PartType.Ball
	local javaMoonRel = gimbal2Tilt * CF(-10.6 + 1.85, 0.45, 0.65)
	local javaMoon = mkPart(f, orreryOrigin * javaMoonRel, V(0.55, 0.55, 0.55), PAL.bone, false, Mat.SmoothPlastic, 0, "OrreryJavaMoon")
	javaMoon.Shape = Enum.PartType.Ball
	table.insert(orreryItems, { part = java, rel = javaRel, speed = -0.38 })
	table.insert(orreryItems, { part = javaMoon, rel = javaMoonRel, speed = -0.38 })

	-- Small orbiting station beacon ring representing Aetheria itself
	local beaconRel = CFA(math.rad(10), 0, math.rad(-8)) * CF(0, 1.1, 13.0)
	local miniStation = mkRing(f, orreryOrigin * beaconRel, 0.68, 12, 0.14, 0.14, PAL.cyan, Mat.Neon, false, "OrreryAetheriaBeacon")
	for _, pt in ipairs(miniStation) do
		table.insert(orreryItems, { part = pt, rel = orreryOrigin:ToObjectSpace(pt.CFrame), speed = 0.42 })
	end

	-- Expanded universe miniature planets: Cryo-4 (cyan), Pyro-X (ember), Aether-9 (emerald-gold) + Obsidian Rift (crimson rogue dot)
	local cryoTilt = CFA(math.rad(16), math.rad(20), math.rad(-10))
	local cryoRel = cryoTilt * CF(12.6, 5.2, -3.5)
	local cryo = mkPart(f, orreryOrigin * cryoRel, V(1.35, 1.35, 1.35), PAL.cyan, false, Mat.Neon, 0.06, "OrreryCryo4")
	cryo.Shape = Enum.PartType.Ball
	local cryoOrbit = mkRing(f, orreryOrigin * cryoTilt, 13.8, 36, 0.08, 0.08, PAL.cyan, Mat.Neon, false, "OrreryOrbitCryo4")
	table.insert(orreryItems, { part = cryo, rel = cryoRel, speed = 0.28 })
	for _, pt in ipairs(cryoOrbit) do
		pt.Transparency = 0.55
		table.insert(orreryItems, { part = pt, rel = orreryOrigin:ToObjectSpace(pt.CFrame), speed = 0.09 })
	end

	local pyroTilt = CFA(math.rad(-20), math.rad(-18), math.rad(12))
	local pyroRel = pyroTilt * CF(-14.2, -4.8, -3.8)
	local pyro = mkPart(f, orreryOrigin * pyroRel, V(1.5, 1.5, 1.5), "ff6a33", false, Mat.Neon, 0.04, "OrreryPyroX")
	pyro.Shape = Enum.PartType.Ball
	local pyroRing = mkRing(f, orreryOrigin * pyroRel * CFA(0.35, 0, -0.2), 1.3, 12, 0.1, 0.06, "ff8c42", Mat.Neon, false, "PyroXRing")
	table.insert(orreryItems, { part = pyro, rel = pyroRel, speed = -0.24 })
	for _, pt in ipairs(pyroRing) do
		table.insert(orreryItems, { part = pt, rel = orreryOrigin:ToObjectSpace(pt.CFrame), speed = -0.24 })
	end

	local aetherTilt = CFA(math.rad(12), math.rad(-32), math.rad(8))
	local aetherRel = aetherTilt * CF(16.4, 3.6, 8.2)
	local aether = mkPart(f, orreryOrigin * aetherRel, V(1.75, 1.75, 1.75), "6de89e", false, Mat.Neon, 0.05, "OrreryAether9")
	aether.Shape = Enum.PartType.Ball
	local aetherRing = mkRing(f, orreryOrigin * aetherRel * CFA(0.28, 0, 0.35), 1.55, 14, 0.12, 0.08, PAL.gold, Mat.Neon, false, "Aether9GoldRing")
	table.insert(orreryItems, { part = aether, rel = aetherRel, speed = 0.18 })
	for _, pt in ipairs(aetherRing) do
		table.insert(orreryItems, { part = pt, rel = orreryOrigin:ToObjectSpace(pt.CFrame), speed = 0.18 })
	end

	local riftTilt = CFA(math.rad(-34), math.rad(14), math.rad(-22))
	local riftRel = riftTilt * CF(-4.2, 6.8, -22.5)
	local obsidianRift = mkPart(f, orreryOrigin * riftRel, V(0.75, 0.75, 0.75), "d92644", false, Mat.Neon, 0.08, "OrreryObsidianRift")
	obsidianRift.Shape = Enum.PartType.Ball
	table.insert(orreryItems, { part = obsidianRift, rel = riftRel, speed = -0.11 })

	-- ----------------------------------------------------------
	-- 1d. Clean Perimeter Balustrade (36 segments, symmetrical openings)
	-- ----------------------------------------------------------
	local function isOpenForRail(deg)
		if math.abs(_normDegDiff(deg, -90)) < 14 then return true end -- North bridge
		if math.abs(_normDegDiff(deg, 90)) < 13 then return true end  -- South Skybus pier (clears X=-14..+0.6)
		for _, pa in ipairs(PAD_ANGLES_DEG) do
			if math.abs(_normDegDiff(deg, pa)) < 9 then
				return true
			end
		end
		return false
	end

	local railSegs = 36
	local railR = 66.8
	local railChord = 2 * railR * math.sin(math.pi / railSegs) + 0.18
	for i = 0, railSegs - 1 do
		local deg = (i / railSegs) * 360
		if not isOpenForRail(deg) then
			local rad = math.rad(deg)
			local segCF = base * CF(math.cos(rad) * railR, 0, math.sin(rad) * railR) * CFA(0, -rad, 0)
			-- Low sculpted titanium curb + frameless glass screen + brushed brass top rail
			mkPart(f, segCF * CF(0, 0.55, 0), V(0.85, 1.1, railChord), PAL.slate, true, Mat.Metal, 0, "BalustradeCurb")
			mkPart(f, segCF * CF(0, 2.35, 0), V(0.24, 2.5, railChord - 0.12), PAL.glass, true, Mat.Glass, 0.56, "BalustradeGlass")
			mkPart(f, segCF * CF(0, 3.68, 0), V(0.58, 0.24, railChord + 0.08), PAL.brass, true, Mat.Metal, 0, "BalustradeCap")
			mkNeon(f, segCF * CF(-0.46, 0.96, 0), V(0.08, 0.12, railChord - 0.2), i % 2 == 0 and PAL.cyan or PAL.amber, "BalustradeStrip")
		end
	end

	-- ----------------------------------------------------------
	-- 1e. Sculpted 12-Rib Glass Atrium Dome (ZERO column blocking & ZERO gaps!)
	-- ----------------------------------------------------------
	local DOME_R = 67.5
	local SPRING_Y = 13.5
	local DOME_H = 36.0 -- Oculus at Y = 49.5
	local OCULUS_PHI = math.rad(75) -- inner radius = 67.5 * cos(75°) = 17.47
	local DOME_RIBS = 12
	local DOME_BANDS = 5

	-- Structural perimeter ring beam (supports all 12 dome ribs above head height!)
	_mkCylRing(f, base * CF(0, SPRING_Y, 0), DOME_R, 2.6, 2.1, PAL.slate, Mat.Metal, "DomeSpringRing")
	_mkCylRing(f, base * CF(0, SPRING_Y - 1.15, 0), DOME_R - 0.4, 2.9, 0.45, PAL.brass, Mat.Metal, "DomeSpringBrass")
	_mkCylRing(f, base * CF(0, SPRING_Y - 0.45, 0), DOME_R - 1.38, 0.24, 0.26, PAL.amber, Mat.Neon, "DomeCoveGlow")

	-- 10 slender structural columns placed ONLY in solid sectors (≥15° clear of every portal!)
	local colAngles = { 0, 40, 75, 105, 140, 180, 220, 250, 290, 320 }
	for idx, deg in ipairs(colAngles) do
		local rad = math.rad(deg)
		local colCF = base * CF(math.cos(rad) * 66.8, 0, math.sin(rad) * 66.8) * CFA(0, -rad, 0)
		mkPart(f, colCF * CF(0, 6.75, 0), V(2.2, 13.5, 2.4), PAL.bone, true, Mat.Metal, 0, "AtriumColumn")
		mkPart(f, colCF * CF(0, 1.4, 0), V(2.8, 2.8, 3.0), PAL.slate, true, Mat.Metal, 0, "ColumnBase")
		mkPart(f, colCF * CF(0, 12.6, 0), V(2.8, 1.2, 3.0), PAL.brass, false, Mat.Metal, 0, "ColumnCapital")
		mkNeon(f, colCF * CF(-1.14, 6.8, 0), V(0.14, 9.6, 0.28), idx % 2 == 0 and PAL.cyan or PAL.amber, "ColumnLightStrip")
		-- Warm atrium uplight hidden cleanly inside upper column capital
		local lamp = mkNeon(f, colCF * CF(-1.55, 12.2, 0), V(0.45, 0.25, 0.45), "ffe6c2", "AtriumLamp")
		if idx % 2 == 1 then
			mkLight(lamp, "ffe8c8", 0.72, 58)
		end
	end

	-- Curved 12-rib steel/bone arch frame + exact watertight trapezoidal glass panes
	for r = 0, DOME_RIBS - 1 do
		local deg0 = 15 + r * (360 / DOME_RIBS)
		local deg1 = 15 + (r + 1) * (360 / DOME_RIBS)
		local rad0 = math.rad(deg0)
		local rad1 = math.rad(deg1)
		local nx0, nz0 = math.cos(rad0), math.sin(rad0)
		local nx1, nz1 = math.cos(rad1), math.sin(rad1)

		for s = 0, DOME_BANDS - 1 do
			local phi0 = (s / DOME_BANDS) * OCULUS_PHI
			local phi1 = ((s + 1) / DOME_BANDS) * OCULUS_PHI

			local rr0 = DOME_R * math.cos(phi0)
			local yy0 = SPRING_Y + DOME_H * math.sin(phi0)
			local rr1 = DOME_R * math.cos(phi1)
			local yy1 = SPRING_Y + DOME_H * math.sin(phi1)

			local p00 = center + V(nx0 * rr0, yy0, nz0 * rr0)
			local p01 = center + V(nx0 * rr1, yy1, nz0 * rr1)
			local p10 = center + V(nx1 * rr0, yy0, nz1 * rr0)
			local p11 = center + V(nx1 * rr1, yy1, nz1 * rr1)

			-- Arch rib segment along theta0
			local ribMid = _vlerp(p00, p01, 0.5)
			local ribLen = _vdist(p00, p01) + 1.0
			local ribCF = cfLook(ribMid, p01)
			mkPart(f, ribCF, V(1.65, 2.1, ribLen), PAL.bone, false, Mat.Metal, 0, "DomeRib")
			mkPart(f, ribCF * CF(0, 1.12, 0), V(0.75, 0.36, ribLen), PAL.brass, false, Mat.Metal, 0, "DomeRibTrim")
			mkNeon(f, ribCF * CF(0, -1.08, 0), V(0.2, 0.16, ribLen - 0.5), r % 2 == 0 and PAL.cyan or PAL.amber, "DomeRibGlow")

			-- Horizontal purlin ring beam along phi1 (except final oculus ring built smoothly below)
			if s < DOME_BANDS - 1 then
				local purMid = _vlerp(p01, p11, 0.5)
				local purLen = _vdist(p01, p11) + 0.6
				mkPart(f, cfLook(purMid, p11), V(0.9, 1.1, purLen), PAL.slate, false, Mat.Metal, 0, "DomePurlin")
			end

			-- Exact watertight glass panel spanning (p00, p10) -> (p01, p11)
			_mkGlassTrap(f, p00, p10, p01, p11, 0.28, PAL.glass, 0.78, "DomeGlass")
		end
	end

	-- Upper Skylight Oculus Crown Ring (open sky above, warm amber cove lighting!)
	local oculusR = DOME_R * math.cos(OCULUS_PHI)
	local oculusY = SPRING_Y + DOME_H * math.sin(OCULUS_PHI)
	_mkCylRing(f, base * CF(0, oculusY, 0), oculusR, 2.6, 2.4, PAL.bone, Mat.Metal, "DomeOculusRing")
	_mkCylRing(f, base * CF(0, oculusY + 1.25, 0), oculusR + 0.2, 1.1, 0.45, PAL.brass, Mat.Metal, "DomeOculusCrown")
	_mkCylRing(f, base * CF(0, oculusY - 1.1, 0), oculusR - 1.1, 0.45, 0.35, PAL.amber, Mat.Neon, "DomeOculusCove")
	local oculusCap = mkCyl(f, base * CF(0, oculusY + 0.35, 0) * CFA(0, 0, math.pi / 2), 0.32, (oculusR - 1.0) * 2, PAL.glass, false, Mat.Glass, 0.74, "DomeOculusGlass")
	oculusCap.CastShadow = false

	-- External Communications Crown Mast & Rotating Navigation Beacons (anchored cleanly on oculus ring, ZERO interior pillar!)
	for i = 0, 3 do
		local a = (i / 4) * math.pi * 2 + math.pi / 4
		local pBase = center + V(math.cos(a) * (oculusR - 0.5), oculusY + 1.0, math.sin(a) * (oculusR - 0.5))
		local pTop = center + V(math.cos(a) * 1.4, oculusY + 14.0, math.sin(a) * 1.4)
		local mid = _vlerp(pBase, pTop, 0.5)
		mkPart(f, cfLook(mid, pTop), V(0.7, 0.85, _vdist(pBase, pTop)), PAL.slate, false, Mat.Metal, 0, "CrownStrut")
	end
	mkCyl(f, base * CF(0, oculusY + 26, 0) * CFA(0, 0, math.pi / 2), 26, 1.9, PAL.bone, false, Mat.Metal, 0, "CommsMast")
	mkCyl(f, base * CF(0, oculusY + 42, 0) * CFA(0, 0, math.pi / 2), 14, 0.9, PAL.brass, false, Mat.Metal, 0, "CommsSpire")
	local apexBeacon = mkPart(f, base * CF(0, oculusY + 49, 0), V(2.0, 2.0, 2.0), PAL.amber, false, Mat.Neon, 0, "ApexBeacon")
	apexBeacon.Shape = Enum.PartType.Ball
	mkLight(apexBeacon, PAL.amber, 0.85, 48)

	local beaconOrigin = base * CF(0, oculusY + 34, 0)
	local beaconArm = mkPart(f, beaconOrigin, V(26, 0.85, 1.1), PAL.slate, false, Mat.Metal, 0, "BeaconArm")
	local bL = mkNeon(f, beaconOrigin * CF(-13, 0, 0), V(1.3, 1.3, 1.3), PAL.cyan, "BeaconL")
	local bR = mkNeon(f, beaconOrigin * CF(13, 0, 0), V(1.3, 1.3, 1.3), PAL.amber, "BeaconR")
	bL.Shape = Enum.PartType.Ball
	bR.Shape = Enum.PartType.Ball
	mkLight(bL, PAL.cyan, 0.9, 50)
	mkLight(bR, PAL.amber, 0.9, 50)

	-- ----------------------------------------------------------
	-- 1f. Sculpted Portal Arches & Overhead Wayfinding Signage
	-- ----------------------------------------------------------
	local function buildPortalArch(deg, spanHalfDeg, title, subtitle, accentHex)
		local rad = math.rad(deg)
		local pCF = base * CF(math.cos(rad) * 66.2, 0, math.sin(rad) * 66.2) * CFA(0, -rad - math.pi / 2, 0)
		local halfSpan = math.sin(math.rad(spanHalfDeg)) * 66.2
		-- Flank sculpted jamb pillars seated on deck outside walkway opening
		for _, sx in ipairs({ -1, 1 }) do
			local x = sx * (halfSpan + 0.8)
			mkPart(f, pCF * CF(x, 6.8, 0), V(1.8, 13.6, 2.2), PAL.slate, true, Mat.Metal, 0, "PortalPillar")
			mkPart(f, pCF * CF(x, 0.9, 0), V(2.4, 1.8, 2.8), PAL.navy, true, Mat.Metal, 0, "PortalBase")
			mkPart(f, pCF * CF(x, 12.6, 0), V(2.2, 0.9, 2.6), PAL.brass, false, Mat.Metal, 0, "PortalCap")
			mkNeon(f, pCF * CF(x - sx * 0.94, 6.6, 0), V(0.14, 10.6, 0.24), accentHex, "PortalGlow")
		end
		-- Overhead lintel + double-sided banner
		local lintelW = (halfSpan + 1.8) * 2
		mkPart(f, pCF * CF(0, 13.6, 0), V(lintelW, 1.2, 2.4), PAL.navy, false, Mat.Metal, 0, "PortalLintel")
		mkBanner(f, pCF * CF(0, 11.2, 0), math.min(28, lintelW - 2.4), 3.9, title, subtitle, accentHex, true)
	end

	-- North portal (-90°): wide ±14°
	buildPortalArch(-90, 14, "CAPITAL BAYS 13–16  •  TITAN 17 → EAST", "AETHERIA CAPITAL DRYDOCKS", PAL.cyan)
	-- South portal (+90°): wide ±11° (frame centered around Skybus axis)
	buildPortalArch(90, 11, "SKYBUS LINE S1  •  TO ASTER SAKURA", "EXPRESS TRANSIT PIER", PAL.amber)

	-- Compact directional arch markers at each of the 6 Landing Pad openings
	for i, deg in ipairs(PAD_ANGLES_DEG) do
		local rad = math.rad(deg)
		local accent = i % 2 == 0 and PAL.amber or PAL.cyan
		local pCF = base * CF(math.cos(rad) * 66.2, 0, math.sin(rad) * 66.2) * CFA(0, -rad - math.pi / 2, 0)
		local halfW = math.sin(math.rad(9)) * 66.2
		for _, sx in ipairs({ -1, 1 }) do
			mkPart(f, pCF * CF(sx * (halfW + 0.5), 4.6, 0), V(1.1, 9.2, 1.5), PAL.slate, true, Mat.Metal, 0, "PadPortalPillar")
			mkNeon(f, pCF * CF(sx * (halfW - 0.1), 4.5, 0), V(0.12, 7.2, 0.2), accent, "PadPortalGlow")
		end
		mkBanner(f, pCF * CF(0, 8.8, 0), 11.5, 2.2, string.format("PAD %02d", i), "OPEN LANDING BAY", accent, true)
	end

	-- ----------------------------------------------------------
	-- 1g. Sweeping Exterior Orbital Halo Rings (animated by OrbitalStation heartbeat)
	-- ----------------------------------------------------------
	local haloGroup = Instance.new("Model")
	haloGroup.Name = "OrbitalHalos"
	haloGroup.Parent = f

	local halo1Origin = base * CF(0, 44, 0)
	local halo1Parts = mkRing(haloGroup, halo1Origin, 84, 36, 2.2, 1.8, PAL.slate, Mat.Metal, false, "HaloOuter")
	local halo1Glow = mkRing(haloGroup, halo1Origin, 85.4, 36, 0.55, 0.7, PAL.cyan, Mat.Neon, false, "HaloOuterGlow")
	local halo1Offsets = {}
	for _, list in ipairs({ halo1Parts, halo1Glow }) do
		for _, pt in ipairs(list) do
			table.insert(halo1Offsets, { part = pt, rel = halo1Origin:ToObjectSpace(pt.CFrame) })
		end
	end

	local halo2Origin = base * CF(0, 56, 0) * CFA(math.rad(18), 0, math.rad(-14))
	local halo2Parts = mkRing(haloGroup, halo2Origin, 106, 40, 1.7, 1.3, PAL.brass, Mat.Metal, false, "HaloUpper")
	local halo2Glow = mkRing(haloGroup, halo2Origin, 104.6, 40, 0.48, 0.6, PAL.amber, Mat.Neon, false, "HaloUpperGlow")
	local halo2Offsets = {}
	for _, list in ipairs({ halo2Parts, halo2Glow }) do
		for _, pt in ipairs(list) do
			table.insert(halo2Offsets, { part = pt, rel = halo2Origin:ToObjectSpace(pt.CFrame) })
		end
	end

	return {
		halo1Origin = halo1Origin,
		halo1Offsets = halo1Offsets,
		halo2Origin = halo2Origin,
		halo2Offsets = halo2Offsets,
		beaconOrigin = beaconOrigin,
		beaconArm = beaconArm,
		beaconL = bL,
		beaconR = bR,
		orreryOrigin = orreryOrigin,
		orreryItems = orreryItems,
	}
end

-- ============================================================
-- 2. 6 Chamfered Octagonal Landing Pads (LandingPad_01..06)
-- ============================================================
local function buildLandingPads(root, center)
	local f = Instance.new("Folder")
	f.Name = "LandingPads"
	f.Parent = root

	local coords = {}
	for i, deg in ipairs(PAD_ANGLES_DEG) do
		local rad = math.rad(deg)
		local dir = V(math.cos(rad), 0, math.sin(rad))
		local padTop = V(center.X + dir.X * PAD_RADIUS, center.Y, center.Z + dir.Z * PAD_RADIUS)
		coords[i] = padTop

		local yawCF = cfLook(padTop, center) -- local -Z points toward concourse, +Z outward to space
		local accent = i % 2 == 0 and PAL.amber or PAL.cyan

		local padModel = Instance.new("Model")
		padModel.Name = string.format("LandingPad_%02d", i)
		padModel:SetAttribute("LandingPad", i)
		padModel:SetAttribute("PadName", string.format("PAD %02d", i))
		padModel.Parent = f

		-- Sleek semi-canopied glass walkway bridge from concourse edge (r=66) to pad inner rim (r=111)
		local brStart = 66
		local brEnd = PAD_RADIUS - 24 -- 111
		local brLen = (brEnd - brStart) + 2.4 -- slight overlap into both decks for zero seam
		local brMid = (brStart + brEnd) * 0.5
		local brCF = cfLook(V(center.X + dir.X * brMid, center.Y, center.Z + dir.Z * brMid), center)

		mkPart(padModel, brCF * CF(0, -1.0, 0), V(15.6, 2.0, brLen), PAL.navy, true, Mat.Metal, 0, "PadWalkway")
		mkPart(padModel, brCF * CF(0, -0.02, 0), V(10.8, 0.08, brLen - 0.8), "172636", false, Mat.SmoothPlastic, 0, "WalkwayCenter")
		mkPart(padModel, brCF * CF(0, -2.55, 0), V(10.0, 1.3, brLen - 2.0), PAL.slate, false, Mat.Metal, 0, "WalkwayKeel")

		for _, sx in ipairs({ -7.45, 7.45 }) do
			mkPart(padModel, brCF * CF(sx, 0.45, 0), V(0.7, 0.9, brLen - 1.2), PAL.slate, true, Mat.Metal, 0, "WalkwayCurb")
			mkPart(padModel, brCF * CF(sx, 2.15, 0), V(0.24, 2.5, brLen - 1.8), PAL.glass, true, Mat.Glass, 0.52, "WalkwayGlass")
			mkPart(padModel, brCF * CF(sx, 3.48, 0), V(0.55, 0.22, brLen - 1.6), PAL.brass, true, Mat.Metal, 0, "WalkwayHandrail")
			mkNeon(padModel, brCF * CF(sx * 0.72, 0.05, 0), V(0.18, 0.06, brLen - 2.0), accent, "WalkwayGuideLED")
		end
		-- Repeating arched canopy ribs with recessed skylight glass
		for k = -1, 1 do
			local rz = k * 14
			for _, sx in ipairs({ -7.3, 7.3 }) do
				mkPart(padModel, brCF * CF(sx, 5.2, rz), V(0.65, 10.4, 0.95), PAL.bone, true, Mat.Metal, 0, "CanopyRibPost")
				mkNeon(padModel, brCF * CF(sx * 0.93, 5.2, rz), V(0.12, 7.4, 0.16), accent, "CanopyRibGlow")
			end
			mkPart(padModel, brCF * CF(0, 10.35, rz), V(15.4, 0.85, 1.15), PAL.slate, false, Mat.Metal, 0, "CanopyRibBeam")
		end
		mkPart(padModel, brCF * CF(0, 10.3, 0), V(11.6, 0.22, 34), PAL.glass, false, Mat.Glass, 0.68, "WalkwaySkylight")
		for _, sx in ipairs({ -5.9, 5.9 }) do
			mkPart(padModel, brCF * CF(sx, 10.35, 0), V(0.42, 0.5, 34.4), PAL.brass, false, Mat.Metal, 0, "SkylightTrim")
		end

		-- EXACT CONTRACT PrimaryPart: PadDeck (48 x 2.5 x 48, top flush at center.Y)
		local deck = mkPart(padModel, yawCF * CF(0, -1.25, 0), V(48, 2.5, 48), PAL.navy, true, Mat.Metal, 0, "PadDeck")
		deck:SetAttribute("LandingPad", i)
		deck:SetAttribute("PadName", string.format("PAD %02d", i))
		padModel.PrimaryPart = deck

		-- Chamfered octagonal silhouette aprons & layered titanium deck plates
		mkPart(padModel, yawCF * CF(0, -1.29, 0) * CFA(0, math.pi / 4, 0), V(48.4, 2.42, 48.4), "1d2c3b", true, Mat.Metal, 0, "PadOctagonBase")
		mkCyl(padModel, yawCF * CF(0, -0.02, 0) * CFA(0, 0, math.pi / 2), 0.08, 43.2, "172636", false, Mat.SmoothPlastic, 0, "PadDeckSurface")

		-- Sculpted chamfered brass/slate corner aprons
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				local cCF = yawCF * CF(sx * 19.6, -0.65, sz * 19.6) * CFA(0, math.pi / 4 * (sx * sz), 0)
				mkPart(padModel, cCF, V(15.2, 1.35, 4.2), PAL.slate, true, Mat.Metal, 0, "CornerApron")
				mkPart(padModel, cCF * CF(0, 0.68, sz > 0 and 1.2 or -1.2), V(14.8, 0.22, 0.9), PAL.brass, false, Mat.Metal, 0, "CornerBrassEdge")
				local beacon = mkNeon(padModel, yawCF * CF(sx * 21.8, 2.35, sz * 21.8), V(0.95, 0.55, 0.95), accent, "CornerBeacon")
				mkPart(padModel, yawCF * CF(sx * 21.8, 1.1, sz * 21.8), V(1.6, 2.2, 1.6), PAL.bone, true, Mat.Metal, 0, "CornerBollard")
				mkPart(padModel, yawCF * CF(sx * 21.8, 0.35, sz * 21.8), V(2.0, 0.7, 2.0), PAL.brass, false, Mat.Metal, 0, "CornerBollardBase")
				if sx > 0 and sz > 0 then
					mkLight(beacon, accent, 1.4, 38)
				end
			end
		end

		-- Beveled blast-deflector shields on outer far flanks (keeps inner -Z & flight +Z completely clear!)
		for _, sx in ipairs({ -1, 1 }) do
			local bdCF = yawCF * CF(sx * 24.4, 1.5, 2.0) * CFA(0, 0, sx * math.rad(22))
			mkPart(padModel, bdCF, V(1.2, 3.6, 18.5), PAL.slate, true, Mat.Metal, 0, "BlastDeflector")
			mkPart(padModel, bdCF * CF(-sx * 0.55, 0.2, 0), V(0.32, 2.6, 16.5), PAL.bone, false, Mat.Metal, 0, "DeflectorPlate")
			mkNeon(padModel, bdCF * CF(-sx * 0.72, -1.2, 0), V(0.14, 0.22, 16.2), accent, "DeflectorGlow")
		end

		-- Twin articulated fuel/service pylons on the far ±X flanks
		for _, sx in ipairs({ -1, 1 }) do
			local pyCF = yawCF * CF(sx * 22.8, 0, -9.5)
			mkPart(padModel, pyCF * CF(0, 1.1, 0), V(2.6, 2.2, 3.0), PAL.navy, true, Mat.Metal, 0, "ServicePylonBase")
			mkPart(padModel, pyCF * CF(0, 4.6, 0), V(1.6, 5.2, 1.8), PAL.bone, true, Mat.Metal, 0, "ServicePylonMast")
			mkPart(padModel, pyCF * CF(-sx * 1.9, 6.2, 0) * CFA(0, 0, sx * math.rad(-26)), V(3.8, 0.8, 0.9), PAL.slate, false, Mat.Metal, 0, "FuelArm")
			mkCyl(padModel, pyCF * CF(-sx * 3.2, 4.6, 0) * CFA(0, 0, math.pi / 2), 2.8, 0.34, PAL.brass, false, Mat.Metal, 0, "FuelHose")
			mkNeon(padModel, pyCF * CF(-sx * 0.85, 4.4, 0), V(0.14, 3.8, 0.35), sx < 0 and PAL.cyan or PAL.amber, "ServiceStrip")
		end

		-- Sculpted underside keel & stabilizer ring
		mkCyl(padModel, yawCF * CF(0, -4.2, 0) * CFA(0, 0, math.pi / 2), 3.6, 34, PAL.slate, false, Mat.Metal, 0, "PadKeel")
		mkCyl(padModel, yawCF * CF(0, -6.8, 0) * CFA(0, 0, math.pi / 2), 1.9, 20, PAL.navy, false, Mat.Metal, 0, "PadThrusterCore")
		_mkCylRing(padModel, yawCF * CF(0, -6.6, 0), 11.4, 1.1, 0.55, accent, Mat.Neon, "PadThrusterRing")

		-- Recessed glowing cyan/amber landing crosshair, concentric target rings & outward flight chevrons
		_mkCylRing(padModel, yawCF * CF(0, 0.055, 0), 17.5, 0.5, 0.07, accent, Mat.Neon, "TargetRingOuter")
		_mkCylRing(padModel, yawCF * CF(0, 0.06, 0), 11.0, 0.28, 0.07, PAL.bone, Mat.Neon, "TargetRingInner")
		mkNeon(padModel, yawCF * CF(0, 0.06, 0), V(10.6, 0.06, 1.15), accent, "PadCrossX")
		mkNeon(padModel, yawCF * CF(0, 0.06, 0), V(1.15, 0.06, 10.6), accent, "PadCrossZ")
		for _, czOff in ipairs({ 13.5, 19.2 }) do
			mkNeon(padModel, yawCF * CF(-2.5, 0.06, czOff) * CFA(0, math.rad(34), 0), V(5.2, 0.06, 0.45), PAL.cyan, "ChevronL")
			mkNeon(padModel, yawCF * CF(2.5, 0.06, czOff) * CFA(0, math.rad(-34), 0), V(5.2, 0.06, 0.45), PAL.cyan, "ChevronR")
		end

		-- Clean overhead pad number sign facing both concourse and incoming ships
		for _, sx in ipairs({ -7.4, 7.4 }) do
			mkPart(padModel, yawCF * CF(sx, 3.6, -23.0), V(0.85, 7.2, 0.85), PAL.slate, true, Mat.Metal, 0, "PadSignPost")
			mkNeon(padModel, yawCF * CF(sx * 0.94, 3.6, -22.55), V(0.14, 5.4, 0.14), accent, "PadSignGlow")
		end
		mkBanner(padModel, yawCF * CF(0, 7.0, -23.0), 16.0, 3.4, string.format("PAD %02d", i), "OPEN LANDING BAY", accent, true)
	end

	return coords
end

-- ============================================================
-- 3. 3 Boutique Commercial Pavilions + SE Observation Lounge
-- ============================================================
local function buildCommercialTerminals(root, center)
	local f = Instance.new("Folder")
	f.Name = "CommercialTerminals"
	f.Parent = root

	local animatedProps = {}

	-- Curved/angled glass-and-titanium boutique pavilion shell with SOLID desk pedestal (zero floating screens!)
	local function buildPavilion(name, pos, lookTarget, accentHex, title, subtitle)
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = f

		local bCF = cfLook(V(pos.X, center.Y, pos.Z), V(lookTarget.X, center.Y, lookTarget.Z))

		-- Layered oval/chamfered luxury plinth
		mkPart(m, bCF * CF(0, 0.28, 0), V(13.6, 0.56, 8.6), PAL.navy, true, Mat.Metal, 0, "Plinth")
		mkPart(m, bCF * CF(0, 0.58, 0), V(12.8, 0.14, 7.8), "e5e2d7", true, Mat.Marble, 0, "PlinthInlay")
		mkPart(m, bCF * CF(0, 0.34, -4.35), V(13.0, 0.12, 0.12), PAL.brass, false, Mat.Metal, 0, "PlinthBrass")
		mkNeon(m, bCF * CF(0, 0.12, -4.38), V(12.2, 0.08, 0.08), accentHex, "PlinthGlow")

		-- Curved rear glass-and-titanium wrap walls (angled side wings create luxury boutique feel!)
		mkPart(m, bCF * CF(0, 4.9, 2.7), V(9.2, 8.6, 0.9), PAL.slate, true, Mat.Metal, 0, "BackWallCore")
		mkPart(m, bCF * CF(0, 4.9, 2.2), V(7.6, 6.8, 0.24), "101d2b", false, Mat.SmoothPlastic, 0, "BackPanel")
		for _, sx in ipairs({ -1, 1 }) do
			local wingCF = bCF * CF(sx * 5.2, 4.9, 1.0) * CFA(0, sx * math.rad(-28), 0)
			mkPart(m, wingCF, V(3.6, 8.4, 0.45), PAL.glass, true, Mat.Glass, 0.54, "PavilionGlassWing")
			mkPart(m, wingCF * CF(0, 4.3, 0), V(3.8, 0.32, 0.62), PAL.brass, false, Mat.Metal, 0, "WingCapTop")
			mkPart(m, wingCF * CF(0, -4.05, 0), V(3.8, 0.65, 0.68), PAL.slate, true, Mat.Metal, 0, "WingCurb")
			mkPart(m, bCF * CF(sx * 6.4, 4.9, -0.2), V(0.85, 8.8, 0.85), PAL.bone, true, Mat.Metal, 0, "FrontColumn")
			mkNeon(m, bCF * CF(sx * 6.1, 4.9, -0.65), V(0.12, 7.6, 0.12), accentHex, "ColumnGlow")
		end

		-- Sweeping floating-edge canopy + overhead boutique marquee
		mkPart(m, bCF * CF(0, 9.35, 0.0), V(14.2, 0.85, 7.8), PAL.navy, true, Mat.Metal, 0, "Canopy")
		mkPart(m, bCF * CF(0, 9.8, 0.0), V(14.4, 0.18, 8.0), PAL.brass, false, Mat.Metal, 0, "CanopyTrim")
		mkPart(m, bCF * CF(0, 8.9, -0.8), V(10.8, 0.12, 4.2), PAL.glass, false, Mat.Glass, 0.62, "CanopySkylight")
		mkNeon(m, bCF * CF(0, 8.88, -3.55), V(13.2, 0.1, 0.12), accentHex, "CanopyGlow")
		mkBanner(m, bCF * CF(0, 10.95, -3.3), 12.6, 2.5, title, subtitle, accentHex, true)

		-- Solid sculpted console desk / pedestal anchoring the terminal screen cleanly to the floor!
		mkPart(m, bCF * CF(0, 1.55, -0.8), V(5.8, 1.85, 2.2), PAL.slate, true, Mat.Metal, 0, "DeskPedestal")
		mkPart(m, bCF * CF(0, 2.55, -0.8), V(6.6, 0.28, 2.8), PAL.bone, true, Mat.Marble, 0, "DeskCounterTop")
		mkNeon(m, bCF * CF(0, 2.42, -2.18), V(6.2, 0.08, 0.08), accentHex, "DeskAccentLED")
		for _, sx in ipairs({ -1, 1 }) do
			local dWing = bCF * CF(sx * 3.8, 1.5, -0.25) * CFA(0, sx * math.rad(-22), 0)
			mkPart(m, dWing, V(2.2, 1.75, 1.8), PAL.navy, true, Mat.Metal, 0, "DeskWing")
			mkPart(m, dWing * CF(0, 0.96, 0), V(2.4, 0.22, 2.0), PAL.brass, true, Mat.Metal, 0, "DeskWingTop")
		end

		-- Vertical steel riser spine + brass bezel resting flush on DeskCounterTop (Y = 2.69)
		mkPart(m, bCF * CF(0, 3.65, 0.1), V(2.2, 2.2, 0.8), PAL.navy, true, Mat.Metal, 0, "ScreenRiser")
		mkPart(m, bCF * CF(0, 4.75, -0.45), V(4.95, 4.2, 0.42), PAL.brass, true, Mat.Metal, 0, "ScreenBezel")
		mkPart(m, bCF * CF(0, 4.75, 0.9), V(1.6, 0.55, 2.4), PAL.slate, false, Mat.Metal, 0, "ScreenRearBrace")

		return m, bCF
	end

	-- ----------------------------------------------------------
	-- 3a. CapitalFoundryBooth at center + (-34, 0, -18)
	-- ----------------------------------------------------------
	do
		local pos = center + V(-34, 0, -18)
		local m, bCF = buildPavilion("CapitalFoundryBooth", pos, center, PAL.cyan, "CAPITAL PARTS FOUNDRY", "149 STANDARD + 6 BLACK MARKET")
		local screen = mkPart(m, bCF * CF(0, 4.75, -0.68), V(4.55, 3.8, 0.18), "0c1a26", false, Mat.SmoothPlastic, 0, "CapitalFoundry")
		screen:SetAttribute("Commerce", "CAPITAL PARTS FOUNDRY")
		mkPrompt(screen, "Capital Parts Foundry", "Open Capital Foundry (149 Std + 6 BM)", 10, 0.16)
		mkLight(screen, PAL.cyan, 1.4, 24)

		-- Miniature rotating reactor/block hologram above canopy
		local holoPivot = bCF * CF(0, 13.6, 0)
		local items = {}
		local specs = {
			{ CF(0, 0, 0), V(2.1, 1.1, 3.2), PAL.cyan, Mat.Neon, 0.2 },
			{ CF(-1.7, -0.15, 0.3), V(1.0, 0.55, 1.9), PAL.amber, Mat.Neon, 0.2 },
			{ CF(1.7, -0.15, 0.3), V(1.0, 0.55, 1.9), PAL.amber, Mat.Neon, 0.2 },
			{ CF(0, 0.85, -0.5), V(1.15, 0.65, 1.3), PAL.bone, Mat.Metal, 0 },
			{ CF(0, 0, 2.0), V(1.5, 0.75, 0.75), PAL.cyan, Mat.Neon, 0.15 },
		}
		for _, sp in ipairs(specs) do
			table.insert(items, { part = mkPart(m, holoPivot * sp[1], sp[2], sp[3], false, sp[4], sp[5], "HoloBlock"), rel = sp[1] })
		end
		table.insert(animatedProps, { origin = holoPivot, items = items, speed = 0.72 })
	end

	-- ----------------------------------------------------------
	-- 3b. ArmoryTerminalBooth at center + (34, 0, -18)
	-- ----------------------------------------------------------
	do
		local pos = center + V(34, 0, -18)
		local m, bCF = buildPavilion("ArmoryTerminalBooth", pos, center, PAL.crimson, "ARMORY & TURRET LAB", "CAPITAL WEAPONS & SHIELDS")
		local screen = mkPart(m, bCF * CF(0, 4.75, -0.68), V(4.55, 3.8, 0.18), "1e1012", false, Mat.SmoothPlastic, 0, "ArmoryTerminal")
		screen:SetAttribute("Commerce", "ARMORY & TURRET LAB")
		mkPrompt(screen, "Armory & Turret Lab", "Open Armory & Turret Lab", 10, 0.16)
		mkLight(screen, PAL.crimson, 1.4, 24)

		-- Miniature rotating dual-barrel turret hologram above canopy
		local tPivot = bCF * CF(0, 13.4, 0)
		local tItems = {
			{ part = mkCyl(m, tPivot * CF(0, -0.8, 0) * CFA(0, 0, math.pi / 2), 1.2, 2.8, PAL.navy, false, Mat.Metal, 0, "TurretRing"), rel = CF(0, -0.8, 0) * CFA(0, 0, math.pi / 2) },
			{ part = mkPart(m, tPivot * CF(0, 0.15, 0.2), V(2.4, 1.25, 2.7), PAL.slate, false, Mat.Metal, 0, "TurretBody"), rel = CF(0, 0.15, 0.2) },
			{ part = mkPart(m, tPivot * CF(-0.6, 0.22, -2.1), V(0.34, 0.34, 3.1), PAL.bone, false, Mat.Metal, 0, "BarrelL"), rel = CF(-0.6, 0.22, -2.1) },
			{ part = mkPart(m, tPivot * CF(0.6, 0.22, -2.1), V(0.34, 0.34, 3.1), PAL.bone, false, Mat.Metal, 0, "BarrelR"), rel = CF(0.6, 0.22, -2.1) },
			{ part = mkNeon(m, tPivot * CF(-0.6, 0.22, -3.7), V(0.28, 0.28, 0.24), PAL.crimson, "MuzzleL"), rel = CF(-0.6, 0.22, -3.7) },
			{ part = mkNeon(m, tPivot * CF(0.6, 0.22, -3.7), V(0.28, 0.28, 0.24), PAL.crimson, "MuzzleR"), rel = CF(0.6, 0.22, -3.7) },
		}
		table.insert(animatedProps, { origin = tPivot, items = tItems, speed = -0.58 })
	end

	-- ----------------------------------------------------------
	-- 3c. OrbitalExchangeBooth at center + (-28, 0, 26)
	--     (keeps center South Skybus walkway X=0, Z=+66 100% open!)
	-- ----------------------------------------------------------
	do
		local pos = center + V(-28, 0, 26)
		local m, bCF = buildPavilion("OrbitalExchangeBooth", pos, center, PAL.emerald, "GRAND COFFEE EXCHANGE", "+15% WHOLESALE BONUS")
		local screen = mkPart(m, bCF * CF(0, 4.75, -0.68), V(4.55, 3.8, 0.18), "0c1e16", false, Mat.SmoothPlastic, 0, "OrbitalExchange")
		screen:SetAttribute("Commerce", "GRAND COFFEE EXCHANGE +15%")
		mkPrompt(screen, "Grand Coffee Exchange (+15%)", "Open Wholesale Exchange (+15%)", 10, 0.16)
		mkLight(screen, PAL.emerald, 1.5, 24)

		-- Rotating golden coffee bean / emblem hologram above brass-trimmed podium
		local ePivot = bCF * CF(0, 13.7, 0)
		local bean = mkPart(m, ePivot * CFA(0, 0, math.rad(16)), V(1.75, 2.35, 1.2), PAL.gold, false, Mat.Neon, 0.12, "CoffeeEmblemCore")
		bean.Shape = Enum.PartType.Ball
		local crease = mkPart(m, ePivot * CFA(0, 0, math.rad(16)) * CF(0, 0, -0.58), V(0.18, 1.7, 0.2), "4e2f16", false, Mat.Metal, 0, "CoffeeEmblemCrease")
		local eItems = {
			{ part = bean, rel = CFA(0, 0, math.rad(16)) },
			{ part = crease, rel = CFA(0, 0, math.rad(16)) * CF(0, 0, -0.58) },
			{ part = mkPart(m, ePivot * CFA(-0.35, 0.6, 0.25), V(2.9, 0.14, 2.9), PAL.brass, false, Mat.Metal, 0, "ExchangeHaloOuter"), rel = CFA(-0.35, 0.6, 0.25) },
			{ part = mkPart(m, ePivot * CFA(0.45, -0.4, -0.2), V(2.4, 0.1, 2.4), PAL.emerald, false, Mat.Neon, 0.25, "ExchangeHaloInner"), rel = CFA(0.45, -0.4, -0.2) },
		}
		table.insert(animatedProps, { origin = ePivot, items = eItems, speed = 0.85 })
	end

	-- ----------------------------------------------------------
	-- 3d. Aetheria Observation Lounge at center + (28, 0, 26) (SE Quadrant Balance)
	-- ----------------------------------------------------------
	do
		local lounge = Instance.new("Model")
		lounge.Name = "AetheriaObservationLounge"
		lounge.Parent = f
		local lCF = cfLook(center + V(28, 0, 26), center + V(42, 0, 62)) -- overlooks space & Line S1 arrival

		-- Curved luxury lounge rug plinth
		mkCyl(lounge, lCF * CF(0, 0.14, 0) * CFA(0, 0, math.pi / 2), 0.28, 15.6, "1d2d3c", true, Mat.Metal, 0, "LoungePlinth")
		mkCyl(lounge, lCF * CF(0, 0.28, 0) * CFA(0, 0, math.pi / 2), 0.08, 14.2, "dfdace", false, Mat.Marble, 0, "LoungeFloorInlay")
		_mkCylRing(lounge, lCF * CF(0, 0.28, 0), 7.75, 0.26, 0.12, PAL.brass, Mat.Metal, "LoungeBrassRim")

		-- Curved sofa bench (3 seamless angled segments facing outward toward the view!)
		for _, offDeg in ipairs({ -28, 0, 28 }) do
			local a = math.rad(offDeg)
			local sCF = lCF * CF(math.sin(a) * 4.5, 0, math.cos(a) * 4.5) * CFA(0, -a, 0)
			mkPart(lounge, sCF * CF(0, 0.68, 0), V(3.3, 0.8, 1.9), PAL.navy, true, Mat.Metal, 0, "SofaBase")
			mkPart(lounge, sCF * CF(0, 1.24, -0.08), V(3.35, 0.34, 1.85), "dad4c5", true, Mat.Fabric, 0, "SofaSeat")
			mkPart(lounge, sCF * CF(0, 2.05, 0.78), V(3.35, 1.45, 0.36), "c9c2b2", true, Mat.Fabric, 0, "SofaBack")
			mkNeon(lounge, sCF * CF(0, 0.34, -0.96), V(3.0, 0.08, 0.08), PAL.amber, "SofaUnderGlow")
		end

		-- Round brass & glass coffee table with warm ambient lantern
		mkCyl(lounge, lCF * CF(0, 0.8, -0.3) * CFA(0, 0, math.pi / 2), 1.0, 1.1, PAL.brass, true, Mat.Metal, 0, "TablePedestal")
		mkCyl(lounge, lCF * CF(0, 1.35, -0.3) * CFA(0, 0, math.pi / 2), 0.14, 3.6, PAL.glass, true, Mat.Glass, 0.35, "TableGlass")
		_mkCylRing(lounge, lCF * CF(0, 1.36, -0.3), 1.8, 0.12, 0.16, PAL.brass, Mat.Metal, "TableBrassRim")
		local lantern = mkNeon(lounge, lCF * CF(0, 1.72, -0.3), V(0.5, 0.6, 0.5), PAL.amber, "LoungeLantern")
		mkLight(lantern, "ffd9a8", 1.1, 20)

		-- Glowing sakura hologram planter accenting the lounge corner
		_mkOrbitalPlanter(lounge, lCF * CF(-5.6, 0, -2.2), 1.15, PAL.amber, "LoungeSakuraPlanter")
		-- Brass rail framing the panoramic outer edge of the lounge plinth
		for _, offDeg in ipairs({ -36, -12, 12, 36 }) do
			local a = math.rad(offDeg)
			local rCF = lCF * CF(math.sin(a) * 7.2, 0, -math.cos(a) * 7.2) * CFA(0, -a, 0)
			mkPart(lounge, rCF * CF(0, 1.5, 0), V(2.9, 2.2, 0.22), PAL.glass, true, Mat.Glass, 0.58, "LoungeGlassRail")
			mkPart(lounge, rCF * CF(0, 2.66, 0), V(3.05, 0.18, 0.38), PAL.brass, true, Mat.Metal, 0, "LoungeBrassRail")
		end
	end

	return animatedProps
end

-- ============================================================
-- 3. Capital Drydocks (Bays 13..16) + East Wing Titan Mega-Yard (Bay 17)
--    + Glass North Spine, Extended Promenade & Aetheria Registry
-- ============================================================
-- Relocation note:
--   Capital Bays 13..16 occupy X = cx + {-135, -45, 45, 135}, Z = cz + BAY_Z_OFFSET (-175).
--   Titan Mega-Yard 17 moves to the East Wing at X = cx + TITAN_X_OFFSET (+260),
--   Z = cz + TITAN_Z_OFFSET (-195). Its west edge (cx + 214) sits 51 studs clear east
--   of Bay 16's east edge (cx + 163). All 5 bays launch unobstructed straight North (-Z).

local function buildCapitalDrydocks(root, center, signal)
	local f = Instance.new("Folder")
	f.Name = "CapitalDrydocks"
	f.Parent = root

	local cx, cy, cz = center.X, center.Y, center.Z
	local promZ = cz + REGISTRY_Z_OFFSET -- cz - 115
	local tbx = cx + TITAN_X_OFFSET -- cx + 260
	local tby = cy + 0.4
	local tbz = cz + TITAN_Z_OFFSET -- cz - 195

	-- Helper: segmented glass balustrade along X with optional openings {{xMin, xMax}, ...}
	local function addPromenadeBalustrade(zEdge, xStart, xEnd, openings)
		local cuts = {}
		if openings then
			for _, op in ipairs(openings) do
				table.insert(cuts, { op[1], op[2] })
			end
			table.sort(cuts, function(a, b)
				return a[1] < b[1]
			end)
		end
		local cursor = xStart
		local function emitSpan(a, b)
			local len = b - a
			if len < 2 then
				return
			end
			local mid = (a + b) * 0.5
			mkPart(f, CF(mid, cy + 0.45, zEdge), V(len, 0.9, 0.7), PAL.navy, true, Mat.Metal, 0, "PromCurb")
			mkPart(f, CF(mid, cy + 2.0, zEdge), V(len, 2.2, 0.24), PAL.glass, false, Mat.Glass, 0.56, "PromGlassRail")
			mkPart(f, CF(mid, cy + 3.2, zEdge), V(len + 0.2, 0.28, 0.72), PAL.bone, true, Mat.Metal, 0, "PromRailCap")
			mkNeon(f, CF(mid, cy + 0.94, zEdge), V(len - 0.6, 0.1, 0.26), PAL.cyan, "PromRailGlow")
			local posts = math.max(2, math.floor(len / 18) + 1)
			for i = 0, posts - 1 do
				local px = a + (len * i) / math.max(1, posts - 1)
				mkPart(f, CF(px, cy + 1.65, zEdge), V(0.6, 3.3, 0.8), PAL.slate, true, Mat.Metal, 0, "PromPost")
			end
		end
		for _, op in ipairs(cuts) do
			if op[1] > cursor then
				emitSpan(cursor, op[1])
			end
			cursor = math.max(cursor, op[2])
		end
		if cursor < xEnd then
			emitSpan(cursor, xEnd)
		end
	end

	-- ------------------------------------------------------------
	-- 3a. Glass-Walled North Skybridge Spine (cz - 66 -> cz - 104)
	-- ------------------------------------------------------------
	local spineStartZ = cz - 66
	local spineEndZ = promZ + 11 -- cz - 104 (flush with promenade south edge)
	local spineLen = spineStartZ - spineEndZ + 2 -- slight overlap for watertight seam
	local spineMidZ = (spineStartZ + spineEndZ) * 0.5

	mkPart(f, CF(cx, cy - 1.0, spineMidZ), V(26, 2.0, spineLen), PAL.slate, true, Mat.Metal, 0, "RegistrySpine")
	mkPart(f, CF(cx, cy + 0.03, spineMidZ), V(18, 0.06, spineLen - 1), PAL.navy, false, Mat.Concrete, 0, "SpineInlay")
	mkPart(f, CF(cx, cy - 3.2, spineMidZ), V(20, 2.4, spineLen - 2), PAL.navy, false, Mat.Metal, 0, "SpineKeel")
	for _, s in ipairs({ -1, 1 }) do
		mkPart(f, CF(cx + s * 12.6, cy + 0.55, spineMidZ), V(0.9, 1.1, spineLen), PAL.navy, true, Mat.Metal, 0, "SpineCurb")
		mkPart(f, CF(cx + s * 12.6, cy + 5.6, spineMidZ), V(0.32, 9.0, spineLen - 1), PAL.glass, true, Mat.Glass, 0.62, "SpineGlassWall")
		mkPart(f, CF(cx + s * 12.6, cy + 10.4, spineMidZ), V(1.1, 0.85, spineLen), PAL.bone, false, Mat.Metal, 0, "SpineHeader")
		mkNeon(f, CF(cx + s * 10.2, cy + 0.08, spineMidZ), V(0.28, 0.08, spineLen - 1), PAL.cyan, "SpineGuideStrip")
		mkNeon(f, CF(cx + s * 11.9, cy + 9.8, spineMidZ), V(0.22, 0.22, spineLen - 1), PAL.amber, "SpineTopGlow")
	end
	-- Sleek skylight roof & ribs along spine
	mkPart(f, CF(cx, cy + 10.8, spineMidZ), V(24.4, 0.35, spineLen - 1), PAL.glass, false, Mat.Glass, 0.68, "SpineSkylight")
	for _, rz in ipairs({ cz - 72, cz - 82, cz - 92, cz - 102 }) do
		for _, s in ipairs({ -1, 1 }) do
			mkPart(f, CF(cx + s * 12.5, cy + 5.4, rz), V(1.4, 10.8, 1.3), PAL.slate, true, Mat.Metal, 0, "SpineRibPost")
			mkNeon(f, CF(cx + s * 11.75, cy + 5.4, rz), V(0.18, 8.2, 0.24), PAL.cyan, "SpineRibGlow")
		end
		mkPart(f, CF(cx, cy + 11.1, rz), V(26.2, 1.1, 1.4), PAL.bone, false, Mat.Metal, 0, "SpineRibBeam")
		local sLamp = mkNeon(f, CF(cx, cy + 10.42, rz), V(12, 0.16, 0.4), "e6f9ff", "SpineLightBar")
		if rz == cz - 82 then
			mkLight(sLamp, "d8f4ff", 1.3, 42)
		end
	end

	-- ------------------------------------------------------------
	-- 3b. Extended Capital Promenade (cx - 170 .. cx + 305)
	-- ------------------------------------------------------------
	local promMinX = cx - 170
	local promMaxX = cx + 305
	local promW = promMaxX - promMinX -- 475 studs
	local promMidX = (promMinX + promMaxX) * 0.5 -- cx + 67.5

	mkPart(f, CF(promMidX, cy - 1.0, promZ), V(promW, 2.0, 22), PAL.slate, true, Mat.Metal, 0, "CapitalPromenade")
	mkPart(f, CF(promMidX, cy - 3.6, promZ), V(promW - 8, 3.2, 16), PAL.navy, false, Mat.Metal, 0, "PromenadeKeel")
	mkPart(f, CF(promMidX, cy + 0.03, promZ), V(promW - 6, 0.06, 13), PAL.navy, false, Mat.Concrete, 0, "PromenadeInlay")
	mkPart(f, CF(promMidX, cy + 0.05, promZ), V(promW - 10, 0.04, 1.4), PAL.steel, false, Mat.Metal, 0, "PromenadeCenterLine")
	-- Recessed cyan guide strips along full promenade; gold east-wing lead-in strip
	for _, sz in ipairs({ -7.4, 7.4 }) do
		mkNeon(f, CF(promMidX, cy + 0.08, promZ + sz), V(promW - 12, 0.08, 0.24), PAL.cyan, "PromenadeStrip")
	end
	mkNeon(f, CF(cx + 150, cy + 0.08, promZ), V(240, 0.08, 0.3), PAL.gold, "EastWingGuideStrip")

	-- South balustrade (opening for north skybridge spine at cx ± 13)
	addPromenadeBalustrade(promZ + 10.65, promMinX, promMaxX, { { cx - 13, cx + 13 } })
	-- North balustrade (openings for Bays 13..16 bridges & East Wing Titan connector)
	local northOpenings = {}
	for _, ox in ipairs(BAY_X_OFFSETS) do
		table.insert(northOpenings, { cx + ox - 11, cx + ox + 11 })
	end
	table.insert(northOpenings, { tbx - 18, tbx + 18 })
	addPromenadeBalustrade(promZ - 10.65, promMinX, promMaxX, northOpenings)

	-- End caps at West & East promenade termini
	for _, ex in ipairs({ promMinX + 0.35, promMaxX - 0.35 }) do
		mkPart(f, CF(ex, cy + 0.5, promZ), V(0.7, 1.0, 22), PAL.navy, true, Mat.Metal, 0, "PromEndCurb")
		mkPart(f, CF(ex, cy + 2.0, promZ), V(0.26, 2.2, 21), PAL.glass, false, Mat.Glass, 0.56, "PromEndGlass")
		mkPart(f, CF(ex, cy + 3.2, promZ), V(0.8, 0.3, 22), PAL.bone, true, Mat.Metal, 0, "PromEndCap")
	end

	-- Architectural light arches spanning the promenade (skip center registry canopy)
	for _, ax in ipairs({ cx - 155, cx - 110, cx - 65, cx + 65, cx + 110, cx + 155, cx + 200, cx + 295 }) do
		local isEast = ax >= cx + 155
		local archCol = isEast and PAL.gold or PAL.cyan
		for _, sz in ipairs({ -10.2, 10.2 }) do
			mkPart(f, CF(ax, cy + 6.5, promZ + sz), V(1.3, 13, 1.3), PAL.slate, true, Mat.Metal, 0, "PromArchPost")
			mkPart(f, CF(ax, cy + 12.2, promZ + sz * 0.88) * CFA(sz > 0 and math.rad(28) or -math.rad(28), 0, 0), V(1.1, 3.6, 1.1), PAL.bone, false, Mat.Metal, 0, "PromArchHaunch")
			mkNeon(f, CF(ax, cy + 6.5, promZ + sz * 0.92), V(0.2, 9.5, 0.2), archCol, "PromArchGlow")
		end
		mkPart(f, CF(ax, cy + 13.6, promZ), V(1.5, 1.1, 18.8), PAL.bone, false, Mat.Metal, 0, "PromArchBeam")
		local pLamp = mkNeon(f, CF(ax, cy + 12.95, promZ), V(0.45, 0.16, 13), isEast and "fff2cc" or "e4f8ff", "PromArchLight")
		if ax == cx - 110 or ax == cx + 110 or ax == cx + 200 then
			mkLight(pLamp, isEast and "ffdfa0" or "d4f3ff", 1.25, 48)
		end
	end

	-- Overhead direction sign at spine / promenade junction
	mkBanner(
		f,
		CF(cx, cy + 16.4, promZ + 5.8),
		38,
		3.6,
		"← BAYS 13–16 CAPITAL   |   TITAN MEGA-YARD 17 → EAST WING",
		"UNOBSTRUCTED NORTH LAUNCH CORRIDORS",
		PAL.cyan,
		true
	)
	for _, s in ipairs({ -1, 1 }) do
		mkPart(f, CF(cx + s * 14.0, cy + 14.6, promZ + 5.8), V(0.55, 5.2, 0.55), PAL.slate, false, Mat.Metal, 0, "DirSignHanger")
		mkPart(f, CF(cx + s * 14.0, cy + 12.55, promZ + 3.35) * CFA(math.rad(15), 0, 0), V(0.48, 0.48, 5.4), PAL.slate, false, Mat.Metal, 0, "DirSignBrace")
	end

	-- East Wing waypoint banner pointing pilots east toward Titan Bay 17
	mkBanner(
		f,
		CF(cx + 200, cy + 10.6, promZ),
		24,
		3.2,
		"TITAN MEGA-YARD 17  →",
		"25×15×35 SUPER-CAPITAL  •  EAST WING",
		PAL.gold,
		true
	)

	-- ------------------------------------------------------------
	-- 3c. East Wing Connector Deck (Promenade -> Titan South Gate)
	-- ------------------------------------------------------------
	local connStartZ = promZ - 11 -- cz - 126
	local connEndZ = tbz + 63 -- cz - 132
	local connLen = math.max(8, connStartZ - connEndZ + 4) -- generous seam overlap
	local connMidZ = (connStartZ + connEndZ) * 0.5
	mkPart(f, CF(tbx, cy - 1.02, connMidZ), V(36, 2.04, connLen), PAL.navy, true, Mat.Metal, 0, "TitanEastConnector")
	mkPart(f, CF(tbx, cy + 0.03, connMidZ), V(26, 0.06, connLen - 0.5), PAL.slate, false, Mat.Concrete, 0, "TitanConnInlay")
	mkNeon(f, CF(tbx, cy + 0.07, connMidZ), V(0.45, 0.06, connLen - 0.5), PAL.gold, "TitanConnCenterGlow")
	for _, s in ipairs({ -1, 1 }) do
		mkPart(f, CF(tbx + s * 17.6, cy + 1.8, connMidZ), V(0.85, 3.6, connLen), PAL.navy, true, Mat.Metal, 0, "TitanConnRail")
		mkPart(f, CF(tbx + s * 17.6, cy + 3.7, connMidZ), V(1.1, 0.28, connLen), PAL.gold, true, Mat.Metal, 0, "TitanConnRailCap")
		mkNeon(f, CF(tbx + s * 16.0, cy + 0.08, connMidZ), V(0.28, 0.08, connLen - 0.5), PAL.gold, "TitanConnStrip")
	end
	-- Monumental gold/titanium entry arches framing the East Wing approach
	for _, az in ipairs({ promZ - 10, tbz + 63.6 }) do
		for _, s in ipairs({ -1, 1 }) do
			mkPart(f, CF(tbx + s * 18.2, cy + 12.5, az), V(2.4, 25, 2.4), PAL.bone, true, Mat.Metal, 0, "EastArchPillar")
			mkPart(f, CF(tbx + s * 18.2, cy + 3.0, az), V(3.0, 6.0, 3.0), PAL.gold, true, Mat.Metal, 0, "EastArchPlinth")
			mkNeon(f, CF(tbx + s * 16.8, cy + 13.0, az), V(0.28, 20, 0.34), PAL.gold, "EastArchGlow")
		end
		mkPart(f, CF(tbx, cy + 25.4, az), V(39.4, 2.4, 2.6), PAL.slate, false, Mat.Metal, 0, "EastArchHeader")
		mkPart(f, CF(tbx, cy + 26.8, az), V(40.2, 0.55, 3.0), PAL.gold, false, Mat.Metal, 0, "EastArchCrown")
		mkNeon(f, CF(tbx, cy + 24.1, az), V(34, 0.22, 0.36), PAL.cyan, "EastArchTrim")
	end

	-- ------------------------------------------------------------
	-- 3d. Aetheria Capital Registry Platform (Curved Canopy)
	-- ------------------------------------------------------------
	local regBase = CF(cx, cy, promZ)
	mkPart(f, regBase * CF(0, 0.12, 0), V(34, 0.24, 24), PAL.bone, true, Mat.Metal, 0, "RegistryPlatform")
	mkPart(f, regBase * CF(0, 0.25, 0), V(31, 0.04, 21), PAL.navy, false, Mat.Concrete, 0, "RegistryInlay")
	mkNeon(f, regBase * CF(0, 0.27, -10.2), V(30, 0.06, 0.24), PAL.cyan, "RegistryEdgeN")
	mkNeon(f, regBase * CF(0, 0.27, 10.2), V(30, 0.06, 0.24), PAL.gold, "RegistryEdgeS")

	for _, sx in ipairs({ -14, 14 }) do
		mkPart(f, regBase * CF(sx, 7.2, -7.8), V(1.6, 14.4, 1.6), PAL.slate, true, Mat.Metal, 0, "RegPillar")
		mkPart(f, regBase * CF(sx, 1.5, -7.8), V(2.1, 3.0, 2.1), PAL.brass, true, Mat.Metal, 0, "RegPillarBase")
		mkNeon(f, regBase * CF(sx, 7.4, -6.9), V(0.24, 11.4, 0.16), PAL.cyan, "RegPillarGlow")
	end
	-- Sleek multi-segment curved canopy shell
	local canopySteps = 5
	for i = 0, canopySteps - 1 do
		local t = (i / (canopySteps - 1)) - 0.5 -- -0.5..0.5
		local pitch = t * math.rad(34)
		local zOff = -4.2 + t * 10.6
		local yOff = 14.4 - (t * t) * 5.2
		mkPart(f, regBase * CF(0, yOff, zOff) * CFA(pitch, 0, 0), V(32, 0.75, 2.9), i % 2 == 0 and PAL.navy or PAL.slate, false, Mat.Metal, 0, "RegCanopySeg")
	end
	mkNeon(f, regBase * CF(0, 13.1, -9.2), V(30, 0.18, 0.28), PAL.cyan, "RegCanopyTrimN")
	mkNeon(f, regBase * CF(0, 13.1, 0.8), V(30, 0.18, 0.28), PAL.gold, "RegCanopyTrimS")
	mkBanner(
		f,
		regBase * CF(0, 11.2, -7.2),
		28,
		4.2,
		"AETHERIA CAPITAL REGISTRY",
		"CAPITAL BAYS 13–16  •  TITAN MEGA-YARD 17 (25×15×35)",
		PAL.cyan,
		true
	)
	local regPanel = buildDockPanel(f, regBase * CF(0, 0, 2.5), 100, "AETHERIA CAPITAL REGISTRY", "Open Capital Registry", signal)

	-- ------------------------------------------------------------
	-- Helper: Emerald clear-launch corridor extending straight North (-Z)
	-- ------------------------------------------------------------
	local function addLaunchCorridor(parent, x, zGate, halfW, height, isTitan)
		local len = isTitan and 42 or 28
		local steps = isTitan and 4 or 3
		local pylonX = halfW + 1.4
		-- Slim cantilevered guide rails outside the launch bore (zero obstruction inside!)
		for _, s in ipairs({ -1, 1 }) do
			mkPart(parent, CF(x + s * pylonX, cy - 0.6, zGate - len * 0.5), V(1.6, 1.2, len), PAL.navy, false, Mat.Metal, 0, "LaunchRail")
			mkNeon(parent, CF(x + s * pylonX, cy + 0.12, zGate - len * 0.5), V(0.32, 0.16, len - 1.5), PAL.emerald, "LaunchRailGlow")
		end
		-- Pulsing-style emerald chevrons along bottom rail flanks pointing North (-Z)
		local stepDz = (len - 4) / steps
		for i = 0, steps - 1 do
			local czChev = zGate - 4.5 - i * stepDz
			local col = (i % 2 == 0) and PAL.emerald or "22b878"
			for _, s in ipairs({ -1, 1 }) do
				mkNeon(
					parent,
					CF(x + s * (pylonX - 0.4), cy + 0.3, czChev) * CFA(0, s * math.rad(34), 0),
					V(3.8, 0.22, 0.55),
					col,
					"LaunchChevron"
				)
				mkNeon(parent, CF(x + s * (pylonX + 0.35), cy + (isTitan and 12 or 8), czChev), V(0.3, 1.6, 0.5), PAL.emerald, "LaunchStrobe")
			end
		end
		-- Clear launch signage mounted above north aperture edge
		mkSign(
			parent,
			CF(x, cy + height + (isTitan and 3.8 or 2.8), zGate - (isTitan and 2.8 or 2.0)),
			isTitan and 34 or 22,
			isTitan and 2.8 or 2.1,
			"CLEAR LAUNCH • NORTH",
			Enum.NormalId.Front,
			PAL.emerald,
			PAL.navy
		)
	end

	-- ------------------------------------------------------------
	-- 3e. 4 Refined Capital Drydocks (Bays 13..16)
	-- ------------------------------------------------------------
	local bayMeta = {}
	for idx, ox in ipairs(BAY_X_OFFSETS) do
		local bayIndex = 12 + idx
		local bx = cx + ox
		local by = cy + 0.4
		local bz = cz + BAY_Z_OFFSET
		local tag = string.format("%02d", bayIndex)
		local accent = idx % 2 == 0 and PAL.cyan or PAL.amber

		local bm = Instance.new("Model")
		bm.Name = "CapitalBay_" .. tag
		bm.Parent = f

		-- Connector stub from promenade north edge (cz - 126) to bay deck south edge (bz + 37 = cz - 138)
		mkPart(bm, CF(bx, cy - 1.0, cz - 132), V(22, 2.0, 16), PAL.slate, true, Mat.Metal, 0, "BayBridge")
		mkPart(bm, CF(bx, cy + 0.03, cz - 132), V(16, 0.06, 15), PAL.navy, false, Mat.Concrete, 0, "BayBridgeInlay")
		mkNeon(bm, CF(bx - 9.2, cy + 0.08, cz - 132), V(0.24, 0.08, 15), accent, "BridgeStripL")
		mkNeon(bm, CF(bx + 9.2, cy + 0.08, cz - 132), V(0.24, 0.08, 15), accent, "BridgeStripR")

		-- Heavy chamfered titanium floor cradle (56 x 74, top flush at cy)
		mkPart(bm, CF(bx, cy - 1.0, bz), V(56, 2.0, 74), PAL.navy, true, Mat.Metal, 0, "BayDeckSlab")
		mkPart(bm, CF(bx, cy - 3.6, bz), V(51, 3.2, 69), PAL.slate, false, Mat.Metal, 0, "BayCradleMid")
		mkPart(bm, CF(bx, cy - 6.8, bz), V(40, 3.2, 60), PAL.navy, false, Mat.Metal, 0, "BayKeelLower")
		for _, s in ipairs({ -1, 1 }) do
			mkPart(bm, CF(bx + s * 27.6, cy - 0.55, bz) * CFA(0, 0, s * math.rad(24)), V(1.6, 1.4, 72), PAL.steel, false, Mat.Metal, 0, "DeckChamfer")
			mkNeon(bm, CF(bx + s * 23.4, cy + 0.09, bz), V(0.24, 0.08, 65), accent, "BuildBoundaryZ")
		end
		for _, sz in ipairs({ -32.4, 32.4 }) do
			mkNeon(bm, CF(bx, cy + 0.09, bz + sz), V(47, 0.08, 0.24), accent, "BuildBoundaryX")
		end

		-- BuildGrid 45 x 0.4 x 63 (15 x 21 cells x 3 studs; X in [-7,7], Y in [0,10], Z in [-10,10])
		local grid = mkPart(bm, CF(bx, cy + 0.2, bz), V(45, 0.4, 63), PAL.navy, true, Mat.Metal, 0, "BuildGrid")
		grid:SetAttribute("CapitalBay", bayIndex)
		grid:SetAttribute("BayIndex", bayIndex)
		grid:SetAttribute("Bay", bayIndex)
		grid:SetAttribute("GridBay", bayIndex)
		grid:SetAttribute("GridX", 7)
		grid:SetAttribute("GridY", 10)
		grid:SetAttribute("GridZ", 10)
		grid:SetAttribute("CenterOffsetY", 1.7)

		-- Crisp glowing grid lines (bright border + subtle interior ticks, no Z-fighting duplicates)
		for gx = -4.5, 4.5, 3 do
			mkNeon(bm, CF(bx + gx * 3, cy + 0.42, bz), V(0.06, 0.04, 63), "286d7a", "GridLineZ")
		end
		for _, gx in ipairs({ -7.5, 7.5 }) do
			mkNeon(bm, CF(bx + gx * 3, cy + 0.42, bz), V(0.2, 0.05, 63), PAL.cyan, "GridEdgeZ")
		end
		for gz = -7.5, 7.5, 3 do
			mkNeon(bm, CF(bx, cy + 0.42, bz + gz * 3), V(45, 0.04, 0.06), "286d7a", "GridLineX")
		end
		for _, gz in ipairs({ -10.5, 10.5 }) do
			mkNeon(bm, CF(bx, cy + 0.42, bz + gz * 3), V(45, 0.05, 0.2), PAL.cyan, "GridEdgeX")
		end

		-- Sculpted articulated gantry ribs, overhead crane rails & glass observation walkways
		for _, s in ipairs({ -1, 1 }) do
			local gx = bx + s * 26.5
			for k = 0, 4 do
				local gz = bz - 32 + k * 16
				-- Armored stepped foot plinth
				mkPart(bm, CF(gx, cy + 2.8, gz), V(3.8, 5.6, 3.6), PAL.brass, true, Mat.Metal, 0, "GantryPlinth")
				-- Lower vertical core & recessed channel
				mkPart(bm, CF(gx, cy + 19.5, gz), V(2.8, 33, 2.8), PAL.slate, true, Mat.Metal, 0, "GantryCore")
				mkPart(bm, CF(gx + s * 0.9, cy + 17.0, gz), V(1.4, 24, 3.2), PAL.steel, false, Mat.Metal, 0, "GantryButtress")
				-- Angled upper haunch & knee brace sweeping into roof rail
				mkPart(bm, CF(gx - s * 1.4, cy + 32.8, gz) * CFA(0, 0, s * math.rad(38)), V(1.9, 10.5, 1.9), PAL.bone, false, Mat.Metal, 0, "GantryHaunch")
				mkPart(bm, CF(gx, cy + 36.8, gz), V(3.6, 2.2, 3.4), PAL.navy, false, Mat.Metal, 0, "GantryCollar")
				mkNeon(bm, CF(gx - s * 1.48, cy + 17.5, gz), V(0.18, 22, 0.36), accent, "GantryGlow")
			end
			-- Upper longitudinal crane rail
			mkPart(bm, CF(gx, cy + 39.2, bz), V(3.6, 2.2, 74), PAL.navy, true, Mat.Metal, 0, "CraneRail")
			mkNeon(bm, CF(gx - s * 1.86, cy + 39.2, bz), V(0.18, 0.34, 70), accent, "CraneRailGlow")

			-- Elevated glass observation walkway (clear of BuildGrid ±22.5)
			local wx = bx + s * 24.8
			mkPart(bm, CF(wx, cy + 11.4, bz), V(3.0, 0.45, 62), PAL.slate, true, Mat.Metal, 0, "ObsWalkDeck")
			mkPart(bm, CF(wx - s * 1.38, cy + 12.8, bz), V(0.18, 2.3, 62), PAL.glass, false, Mat.Glass, 0.56, "ObsWalkGlass")
			mkPart(bm, CF(wx - s * 1.38, cy + 14.0, bz), V(0.32, 0.24, 62), PAL.bone, false, Mat.Metal, 0, "ObsWalkRail")
			mkNeon(bm, CF(wx - s * 1.45, cy + 11.65, bz), V(0.12, 0.14, 61), PAL.cyan, "ObsWalkGlow")

			-- Warm industrial floodlight fixtures
			for _, fz in ipairs({ bz - 22, bz, bz + 22 }) do
				mkPart(bm, CF(bx + s * 22.8, cy + 36.8, fz), V(2.0, 0.55, 10.6), PAL.steel, false, Mat.Metal, 0, "FloodHousing")
				local fl = mkNeon(bm, CF(bx + s * 22.6, cy + 36.35, fz), V(1.5, 0.34, 9.6), "ffefd2", "Floodlight")
				mkLight(fl, "ffe8c8", 1.8, 65)
			end
		end

		-- Articulated overhead bridge crane trusses & parked trolley (kept high, clear of 33-stud build envelope)
		for _, czBeam in ipairs({ bz - 22, bz, bz + 22 }) do
			mkPart(bm, CF(bx, cy + 40.6, czBeam), V(54, 1.0, 2.2), PAL.brass, false, Mat.Metal, 0, "TrussTop")
			mkPart(bm, CF(bx, cy + 38.4, czBeam), V(54, 1.0, 2.2), PAL.slate, false, Mat.Metal, 0, "TrussBot")
			for tx = -18, 18, 12 do
				mkPart(bm, CF(bx + tx, cy + 39.5, czBeam) * CFA(0, 0, math.rad(tx >= 0 and 38 or -38)), V(0.7, 3.0, 1.4), PAL.bone, false, Mat.Metal, 0, "TrussWeb")
			end
		end
		-- Service trolley parked off-center to preserve clear center headroom
		mkPart(bm, CF(bx - 16, cy + 37.3, bz + 2), V(6.6, 1.6, 4.2), PAL.slate, false, Mat.Metal, 0, "CraneTrolley")
		mkPart(bm, CF(bx - 16, cy + 35.6, bz + 2), V(0.32, 2.2, 0.32), PAL.bone, false, Mat.Metal, 0, "CraneCable")
		mkPart(bm, CF(bx - 16, cy + 34.2, bz + 2), V(3.0, 1.1, 1.6), PAL.amber, false, Mat.Metal, 0, "CraneHook")

		-- North Launch Aperture (-Z), translucent shield & dual animated gate leaves
		local gateZ = bz - 36.2
		mkPart(bm, CF(bx, cy + 38.0, gateZ), V(54, 4.6, 3.4), PAL.bone, true, Mat.Metal, 0, "GateHeader")
		mkPart(bm, CF(bx, cy + 40.5, gateZ), V(54.8, 0.6, 3.8), PAL.brass, false, Mat.Metal, 0, "GateHeaderTrim")
		mkPart(bm, CF(bx - 25.0, cy + 19, gateZ), V(4.4, 38, 3.8), PAL.bone, true, Mat.Metal, 0, "GateJambL")
		mkPart(bm, CF(bx + 25.0, cy + 19, gateZ), V(4.4, 38, 3.8), PAL.bone, true, Mat.Metal, 0, "GateJambR")
		for _, s in ipairs({ -1, 1 }) do
			mkNeon(bm, CF(bx + s * 22.8, cy + 18, gateZ - 2.0), V(0.24, 32, 0.2), PAL.emerald, "GateJambBeacon")
		end

		local shield = mkPart(bm, CF(bx, cy + 18, gateZ + 0.6), V(46, 36, 0.28), PAL.cyan, true, Mat.Glass, 0.88, "ShieldGlass")
		shield:SetAttribute("ShieldBay", bayIndex)

		local leaves = {}
		for _, dir in ipairs({ -1, 1 }) do
			local leafY = cy + 18 + dir * 9.0
			local door = mkPart(bm, CF(bx, leafY, gateZ - 0.1), V(46, 18, 0.82), PAL.steel, true, Mat.Metal, 0, "GateLeaf")
			door:SetAttribute("GateBay", bayIndex)
			door:SetAttribute("Direction", dir)
			door:SetAttribute("GateTravel", 36)
			local edge = mkNeon(bm, CF(bx, leafY - dir * 8.65, gateZ - 0.1), V(45.2, 0.34, 1.08), PAL.amber, "GateEdge")
			edge:SetAttribute("GateBay", bayIndex)
			edge:SetAttribute("Direction", dir)
			edge:SetAttribute("GateTravel", 36)
			edge:SetAttribute("Edge", true)
			table.insert(leaves, { door, edge, dir })
			for j = 1, 3 do
				local stripe = mkPart(bm, CF(bx, leafY + (j - 2) * 4.5, gateZ - 0.1), V(45.2, 0.22, 0.96), PAL.navy, false, Mat.Metal, 0, "GateStripe")
				stripe:SetAttribute("GateBay", bayIndex)
				stripe:SetAttribute("Direction", dir)
				stripe:SetAttribute("GateTravel", 36)
				table.insert(leaves, { stripe, nil, dir })
			end
		end

		mkSign(bm, CF(bx, cy + 37.8, gateZ - 1.8), 24, 2.8, "AETHERIA  /  CAPITAL BAY " .. tag, Enum.NormalId.Front, PAL.navy, PAL.bone)
		addLaunchCorridor(bm, bx, gateZ, 23, 38, false)

		-- South Entry Fascia (bold number sign + live status label)
		for _, s in ipairs({ -1, 1 }) do
			mkPart(bm, CF(bx + s * 12, cy + 12.5, bz + 36.2), V(1.6, 25, 1.6), PAL.slate, true, Mat.Metal, 0, "SouthArchPost")
			mkNeon(bm, CF(bx + s * 11.1, cy + 12.5, bz + 36.2), V(0.22, 21, 0.32), accent, "SouthArchGlow")
		end
		mkPart(bm, CF(bx, cy + 25.8, bz + 36.2), V(26, 8.8, 1.0), PAL.slate, false, Mat.Metal, 0, "SouthArchHeader")
		mkPart(bm, CF(bx, cy + 30.4, bz + 36.2), V(26.8, 0.6, 1.4), accent, false, Mat.Metal, 0, "SouthArchCrown")
		mkSign(bm, CF(bx, cy + 27.6, bz + 36.8), 22, 4.4, "BAY " .. tag, Enum.NormalId.Back, PAL.bone, PAL.navy)
		local statusLbl = mkSign(bm, CF(bx, cy + 23.0, bz + 36.8), 22, 2.6, "VACANT", Enum.NormalId.Back, accent, PAL.navy)
		statusLbl:SetAttribute("LabelBay", bayIndex)

		-- Bay DockPanel terminal on south deck edge facing incoming pilot (+Z)
		local termPart = buildDockPanel(
			bm,
			CF(bx + 16, cy, bz + 33),
			bayIndex,
			"CAPITAL BAY " .. bayIndex,
			"Access Capital Terminal",
			signal
		)

		bayMeta[bayIndex] = {
			center = V(bx, by, bz),
			gridY = by,
			panel = termPart,
			panelPos = termPart.Position,
			gridLimits = { 7, 10, 10 },
			shield = shield,
			leaves = leaves,
			label = statusLbl,
		}
	end

	-- ------------------------------------------------------------
	-- 3f. East Wing Titan Mega-Yard 17 (25×15×35, Imperial Titanium & Gold)
	-- ------------------------------------------------------------
	local tm = Instance.new("Model")
	tm.Name = "CapitalBay_17"
	tm.Parent = f

	-- Colossal 92 x 2.5 x 126 deck slab (top flush at cy) + deep tiered keel
	mkPart(tm, CF(tbx, cy - 1.25, tbz), V(92, 2.5, 126), PAL.navy, true, Mat.Metal, 0, "BayDeckSlab")
	mkPart(tm, CF(tbx, cy - 6.0, tbz), V(82, 7.0, 116), PAL.slate, false, Mat.Metal, 0, "BayKeel")
	mkPart(tm, CF(tbx, cy - 12.2, tbz), V(60, 5.4, 98), PAL.navy, false, Mat.Metal, 0, "TitanLowerKeel")
	for _, s in ipairs({ -1, 1 }) do
		mkPart(tm, CF(tbx + s * 45.6, cy - 0.7, tbz) * CFA(0, 0, s * math.rad(22)), V(2.0, 1.8, 124), PAL.steel, false, Mat.Metal, 0, "DeckChamfer")
		mkPart(tm, CF(tbx + s * 42.5, cy - 2.6, tbz), V(2.0, 1.2, 120), PAL.gold, false, Mat.Metal, 0, "DeckGoldTrim")
		mkNeon(tm, CF(tbx + s * 45.8, cy - 0.85, tbz), V(0.32, 0.26, 118), PAL.gold, "DeckSideBeacon")
	end

	-- BuildGrid 75 x 0.4 x 105 (25 x 35 cells x 3 studs; X in [-12,12], Y in [0,14], Z in [-17,17])
	local tGrid = mkPart(tm, CF(tbx, cy + 0.2, tbz), V(75, 0.4, 105), PAL.navy, true, Mat.Metal, 0, "BuildGrid")
	tGrid:SetAttribute("CapitalBay", TITAN_BAY_INDEX)
	tGrid:SetAttribute("BayIndex", TITAN_BAY_INDEX)
	tGrid:SetAttribute("Bay", TITAN_BAY_INDEX)
	tGrid:SetAttribute("GridBay", TITAN_BAY_INDEX)
	tGrid:SetAttribute("GridX", 12)
	tGrid:SetAttribute("GridY", 14)
	tGrid:SetAttribute("GridZ", 17)
	tGrid:SetAttribute("CenterOffsetY", 1.7)

	-- Crisp glowing gold/cyan build-volume grid lines
	for _, gx in ipairs({ -12.5, -11.5, -8.5, -5.5, -2.5, 2.5, 5.5, 8.5, 11.5, 12.5 }) do
		local isEdge = math.abs(gx) >= 12.4
		local isBorder = math.abs(gx) >= 11.4 and not isEdge
		local col = isEdge and PAL.gold or (isBorder and PAL.cyan or "2a7380")
		mkNeon(tm, CF(tbx + gx * 3, cy + 0.42, tbz), V(isEdge and 0.24 or (isBorder and 0.1 or 0.07), 0.04, 105), col, "GridLineZ")
	end
	for _, gz in ipairs({ -17.5, -16.5, -13.5, -10.5, -7.5, -4.5, -1.5, 1.5, 4.5, 7.5, 10.5, 13.5, 16.5, 17.5 }) do
		local isEdge = math.abs(gz) >= 17.4
		local isBorder = math.abs(gz) >= 16.4 and not isEdge
		local col = isEdge and PAL.gold or (isBorder and PAL.cyan or "2a7380")
		mkNeon(tm, CF(tbx, cy + 0.42, tbz + gz * 3), V(75, 0.04, isEdge and 0.24 or (isBorder and 0.1 or 0.07)), col, "GridLineX")
	end

	-- Imperial Titanium & Gold cathedral gantry ribs (58 studs high)
	for _, s in ipairs({ -1, 1 }) do
		local gx = tbx + s * 43.5
		for k = 0, 5 do
			local gz = tbz - 55 + k * 22
			mkPart(tm, CF(gx, cy + 4.5, gz), V(5.0, 9.0, 4.8), PAL.gold, true, Mat.Metal, 0, "GantryPlinth")
			mkPart(tm, CF(gx, cy + 29, gz), V(3.8, 58, 3.8), PAL.bone, true, Mat.Metal, 0, "GantryPillar")
			mkPart(tm, CF(gx + s * 0.8, cy + 20, gz), V(3.2, 24, 4.2), PAL.slate, false, Mat.Metal, 0, "GantryButtress")
			mkPart(tm, CF(gx - s * 2.2, cy + 49, gz) * CFA(0, 0, s * math.rad(34)), V(2.4, 15.5, 2.2), PAL.gold, false, Mat.Metal, 0, "GantryHaunch")
			mkNeon(tm, CF(gx - s * 2.05, cy + 26, gz), V(0.24, 38, 0.56), k % 2 == 0 and PAL.gold or PAL.cyan, "GantryGlow")
		end
		-- Upper longitudinal crane rail
		mkPart(tm, CF(gx, cy + 57.4, tbz), V(4.6, 3.0, 124), PAL.navy, true, Mat.Metal, 0, "CraneRail")
		mkNeon(tm, CF(gx - s * 2.38, cy + 57.4, tbz), V(0.24, 0.45, 118), PAL.gold, "CraneRailGlow")

		-- Interior maintenance catwalk tucked outside BuildGrid (±37.5)
		local cxWalk = tbx + s * 39.8
		mkPart(tm, CF(cxWalk, cy + 16.0, tbz), V(3.0, 0.5, 108), PAL.slate, true, Mat.Metal, 0, "InnerCatwalk")
		mkPart(tm, CF(cxWalk - s * 1.4, cy + 17.3, tbz), V(0.18, 2.2, 108), PAL.glass, false, Mat.Glass, 0.58, "InnerCatwalkGlass")
		mkNeon(tm, CF(cxWalk - s * 1.45, cy + 16.25, tbz), V(0.14, 0.14, 106), PAL.gold, "InnerCatwalkGlow")

		-- Floodlights with PointLight
		for _, fz in ipairs({ tbz - 38, tbz, tbz + 38 }) do
			mkPart(tm, CF(tbx + s * 39.4, cy + 54.0, fz), V(2.4, 0.6, 14.4), PAL.steel, false, Mat.Metal, 0, "FloodHousing")
			local fl = mkNeon(tm, CF(tbx + s * 39.2, cy + 53.5, fz), V(2.0, 0.45, 13.4), "fff4dc", "Floodlight")
			mkLight(fl, "ffe8c8", 2.4, 95)
		end
	end

	-- Glass spectator gallery along the WEST exterior flank looking toward Bays 13..16
	local galX = tbx - 47.6 -- anchored cleanly to west gantry buttresses; outer face ~47 studs clear east of Bay 16
	mkPart(tm, CF(galX, cy + 15.6, tbz), V(5.2, 0.8, 92), PAL.navy, true, Mat.Metal, 0, "WestGalleryFloor")
	mkPart(tm, CF(galX, cy + 25.0, tbz), V(5.4, 0.8, 92), PAL.slate, false, Mat.Metal, 0, "WestGalleryRoof")
	mkPart(tm, CF(galX - 2.45, cy + 20.3, tbz), V(0.28, 8.6, 90), PAL.glass, false, Mat.Glass, 0.54, "WestGalleryWindow")
	mkNeon(tm, CF(galX - 2.55, cy + 16.0, tbz), V(0.2, 0.24, 90), PAL.gold, "WestGalleryGlowB")
	mkNeon(tm, CF(galX - 2.55, cy + 24.6, tbz), V(0.2, 0.24, 90), PAL.cyan, "WestGalleryGlowT")
	for gz = tbz - 40, tbz + 40, 20 do
		mkPart(tm, CF(galX - 2.3, cy + 20.3, gz), V(0.8, 9.2, 0.9), PAL.bone, false, Mat.Metal, 0, "WestGalleryMullion")
	end

	-- Twin monumental gold-accented overhead gantry trusses & 2 sliding service cranes
	for _, bzBeam in ipairs({ tbz - 36, tbz - 12, tbz + 12, tbz + 36 }) do
		mkPart(tm, CF(tbx, cy + 59.0, bzBeam), V(90, 1.4, 3.2), PAL.gold, false, Mat.Metal, 0, "TrussTop")
		mkPart(tm, CF(tbx, cy + 56.2, bzBeam), V(90, 1.4, 3.2), PAL.navy, false, Mat.Metal, 0, "TrussBot")
		mkNeon(tm, CF(tbx, cy + 55.4, bzBeam), V(82, 0.22, 0.42), PAL.cyan, "BeamGlow")
		for tx = -30, 30, 15 do
			mkPart(tm, CF(tbx + tx, cy + 57.6, bzBeam) * CFA(0, 0, math.rad(tx >= 0 and 38 or -38)), V(0.95, 4.0, 1.9), PAL.gold, false, Mat.Metal, 0, "TrussWeb")
		end
	end
	for _, cr in ipairs({ { -20, -18 }, { 18, 22 } }) do
		local crX = tbx + cr[1]
		local crZ = tbz + cr[2]
		mkPart(tm, CF(crX, cy + 54.4, crZ), V(10.5, 2.8, 6.8), PAL.slate, false, Mat.Metal, 0, "CraneTrolley")
		mkPart(tm, CF(crX, cy + 52.8, crZ), V(11.2, 0.7, 7.4), PAL.gold, false, Mat.Metal, 0, "CraneCollar")
		for _, ox in ipairs({ -2.4, 2.4 }) do
			mkPart(tm, CF(crX + ox, cy + 50.0, crZ), V(0.42, 5.2, 0.42), PAL.bone, false, Mat.Metal, 0, "CraneCable")
		end
		mkPart(tm, CF(crX, cy + 47.2, crZ), V(6.4, 1.6, 2.6), PAL.gold, false, Mat.Metal, 0, "CraneHook")
		mkNeon(tm, CF(crX, cy + 46.3, crZ), V(4.8, 0.22, 0.7), PAL.amber, "CraneHookLight")
	end

	-- Massive north launch portal (74 x 52 opening) at gateZ = tbz - 62.0
	local tGateZ = tbz - 62.0
	mkPart(tm, CF(tbx, cy + 55.2, tGateZ), V(88, 6.0, 4.8), PAL.bone, true, Mat.Metal, 0, "GateHeader")
	mkPart(tm, CF(tbx, cy + 58.6, tGateZ), V(89, 1.0, 5.2), PAL.gold, false, Mat.Metal, 0, "GateHeaderTrim")
	mkPart(tm, CF(tbx - 40.2, cy + 29, tGateZ), V(6.2, 58, 5.2), PAL.bone, true, Mat.Metal, 0, "GateJambL")
	mkPart(tm, CF(tbx + 40.2, cy + 29, tGateZ), V(6.2, 58, 5.2), PAL.bone, true, Mat.Metal, 0, "GateJambR")
	for _, s in ipairs({ -1, 1 }) do
		mkNeon(tm, CF(tbx + s * 36.8, cy + 26, tGateZ - 2.65), V(0.32, 48, 0.24), PAL.emerald, "GateJambGlow")
	end

	local tShield = mkPart(tm, CF(tbx, cy + 26, tGateZ + 0.8), V(74, 52, 0.34), PAL.cyan, true, Mat.Glass, 0.88, "ShieldGlass")
	tShield:SetAttribute("ShieldBay", TITAN_BAY_INDEX)

	local tLeaves = {}
	for _, dir in ipairs({ -1, 1 }) do
		local leafY = cy + 26 + dir * 13.0
		local door = mkPart(tm, CF(tbx, leafY, tGateZ - 0.1), V(74, 26, 1.1), PAL.steel, true, Mat.Metal, 0, "GateLeaf")
		door:SetAttribute("GateBay", TITAN_BAY_INDEX)
		door:SetAttribute("Direction", dir)
		door:SetAttribute("GateTravel", 52)
		local edge = mkNeon(tm, CF(tbx, leafY - dir * 12.6, tGateZ - 0.1), V(73.2, 0.48, 1.38), PAL.gold, "GateEdge")
		edge:SetAttribute("GateBay", TITAN_BAY_INDEX)
		edge:SetAttribute("Direction", dir)
		edge:SetAttribute("GateTravel", 52)
		edge:SetAttribute("Edge", true)
		table.insert(tLeaves, { door, edge, dir })
		for j = 1, 3 do
			local stripe = mkPart(tm, CF(tbx, leafY + (j - 2) * 6.5, tGateZ - 0.1), V(73.2, 0.3, 1.24), PAL.navy, false, Mat.Metal, 0, "GateStripe")
			stripe:SetAttribute("GateBay", TITAN_BAY_INDEX)
			stripe:SetAttribute("Direction", dir)
			stripe:SetAttribute("GateTravel", 52)
			table.insert(tLeaves, { stripe, nil, dir })
		end
	end

	mkSign(tm, CF(tbx, cy + 55.2, tGateZ - 2.6), 46, 4.4, "AETHERIA  /  TITAN MEGA-YARD 17", Enum.NormalId.Front, PAL.gold, PAL.navy)
	addLaunchCorridor(tm, tbx, tGateZ, 37, 54, true)

	-- South monumental entry fascia & live status label
	for _, s in ipairs({ -1, 1 }) do
		mkPart(tm, CF(tbx + s * 30, cy + 20, tbz + 62.0), V(2.6, 40, 2.6), PAL.slate, true, Mat.Metal, 0, "SouthArchPost")
		mkNeon(tm, CF(tbx + s * 28.5, cy + 20, tbz + 62.0), V(0.3, 36, 0.38), PAL.gold, "SouthArchGlow")
	end
	mkPart(tm, CF(tbx, cy + 41.2, tbz + 62.0), V(62, 13.0, 1.4), PAL.slate, false, Mat.Metal, 0, "SouthArchHeader")
	mkPart(tm, CF(tbx, cy + 48.0, tbz + 62.0), V(63, 0.9, 1.8), PAL.gold, false, Mat.Metal, 0, "SouthArchCrown")
	mkSign(tm, CF(tbx, cy + 44.0, tbz + 62.8), 54, 4.8, "TITAN MEGA-YARD 17  •  25×15×35  •  3× PAYOUT", Enum.NormalId.Back, PAL.gold, PAL.navy)
	local leaseStr = tostring(math.floor(TITAN_LEASE_FEE)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	local tStatusLbl = mkSign(tm, CF(tbx, cy + 37.8, tbz + 62.8), 36, 3.6, leaseStr .. " SC • +25% SALES", Enum.NormalId.Back, PAL.gold, PAL.navy)
	tStatusLbl:SetAttribute("LabelBay", TITAN_BAY_INDEX)

	-- Titan DockPanel terminal on south deck edge facing incoming pilot (+Z)
	local tTermPart = buildDockPanel(
		tm,
		CF(tbx + 22, cy, tbz + 56),
		TITAN_BAY_INDEX,
		"TITAN MEGA-YARD 17",
		"Access Titan Terminal",
		signal,
		PAL.gold
	)

	bayMeta[TITAN_BAY_INDEX] = {
		center = V(tbx, tby, tbz),
		gridY = tby,
		panel = tTermPart,
		panelPos = tTermPart.Position,
		gridLimits = { 12, 14, 17 },
		isTitan = true,
		shield = tShield,
		leaves = tLeaves,
		label = tStatusLbl,
	}

	return bayMeta, regPanel
end

--============================================================================
--  os_skybus_model.lua — Meridian-Inspired Classic Spacecraft-Bus (Line S1)
--  Splice directly into Heights/OrbitalStation.lua after helpers & PAL.
--
--  Assumes in scope:
--    V, CF, CFA, C, Mat, PAL
--    mkPart, mkNeon, mkCyl, mkSign, mkLight, mkShuttlePart
--
--  Exports (locals in scope after splice):
--    S1_SEAT_OFFSETS : { Vector3 }  (8 forward-facing seats)
--    buildSkybusModel(parent, baseCF) -> model, chassis, seats, seatOffsets
--
--  Key animated / queryable descendants & attributes:
--    LineS1_Shuttle [Attribute "RestPivot" = baseCF]
--      ├── Chassis (PrimaryPart, 12 x 0.8 x 32, Anchored=true, CanCollide=false)
--      ├── Seat_1 .. Seat_8 (exact 8 Seat instances, Attribute "SeatIndex" = i)
--      ├── DoorL [Attribute "ClosedRelCF", "OpenRelCF"] (Weld "DoorWeld")
--      ├── DoorR [Attribute "ClosedRelCF", "OpenRelCF"] (Weld "DoorWeld")
--      ├── BoardRamp [Attribute "ClosedRelCF", "OpenRelCF"] (Weld "RampWeld")
--      └── BusDriver (Model — Captain Milo)
--            ├── DriverHead [Attribute "RestRelCF"] (Weld "HeadWeld")
--            ├── DriverWaveArm [Attribute "RestRelCF"] (Weld "WaveArmWeld")
--            └── DriverWaveHand (welded to DriverWaveArm)
--============================================================================

local S1_SEAT_OFFSETS = {
	-- Port (left / -X) column: Seat_1 .. Seat_4
	V(-3.8, 1.65, -8.5),
	V(-3.8, 1.65, -2.5),
	V(-3.8, 1.65,  3.5),
	V(-3.8, 1.65,  9.0),
	-- Starboard (right / +X) column: Seat_5 .. Seat_8
	V( 3.8, 1.65, -8.5),
	V( 3.8, 1.65, -2.5),
	V( 3.8, 1.65,  3.5),
	V( 3.8, 1.65,  9.0),
}

-- Local sculpting & rigging helpers (self-contained; no extra globals required)
local function sbWeld(part0, part1, name)
	local w = Instance.new("WeldConstraint")
	if name then w.Name = name end
	w.Part0 = part0
	w.Part1 = part1
	w.Parent = part1
	return w
end

local function sbWeldMovable(part0, part1, relCF, name)
	local w = Instance.new("Weld")
	w.Name = name or "PartWeld"
	w.Part0 = part0
	w.Part1 = part1
	w.C0 = relCF
	w.C1 = CF()
	w.Parent = part1
	return w
end

local function sbStylePart(p, size, hex, mat, trans, collide, castShadow, name)
	p.Size = size
	p.Color = C(hex)
	p.Material = mat or Mat.SmoothPlastic
	p.Transparency = trans or 0
	p.Anchored = false
	p.Massless = true
	p.CanCollide = collide == true
	p.CanTouch = false
	p.CanQuery = collide == true
	p.CastShadow = (castShadow ~= false)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if name then p.Name = name end
	return p
end

local function sbSubPart(parent, anchorPart, relCF, size, hex, mat, trans, collide, name)
	local p = Instance.new("Part")
	sbStylePart(p, size, hex, mat, trans, collide, (trans or 0) < 0.25, name)
	p.CFrame = anchorPart.CFrame * relCF
	p.Parent = parent
	sbWeld(anchorPart, p)
	return p
end

local function sbMovablePart(parent, anchorPart, relCF, size, hex, mat, trans, collide, name, weldName)
	local p = Instance.new("Part")
	sbStylePart(p, size, hex, mat, trans, collide, false, name)
	p.CFrame = anchorPart.CFrame * relCF
	p.Parent = parent
	sbWeldMovable(anchorPart, p, relCF, weldName)
	return p
end

local function sbWedge(parent, anchorPart, relCF, size, hex, mat, trans, collide, name)
	local p = Instance.new("WedgePart")
	sbStylePart(p, size, hex, mat, trans, collide, (trans or 0) < 0.25, name)
	p.CFrame = anchorPart.CFrame * relCF
	p.Parent = parent
	sbWeld(anchorPart, p)
	return p
end

-- Cylinder axis is local X; size = V(len, dia, dia)
local function sbCyl(parent, anchorPart, relCF, len, dia, hex, mat, trans, collide, name)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	sbStylePart(p, V(len, dia, dia), hex, mat, trans, collide, (trans or 0) < 0.25, name)
	p.CFrame = anchorPart.CFrame * relCF
	p.Parent = parent
	sbWeld(anchorPart, p)
	return p
end

-- Exact joint-to-joint cylinder (local +X aligned straight from pA to pB)
local function sbCylBetween(parent, anchorPart, pA, pB, dia, hex, mat, trans, collide, name)
	local delta = pB - pA
	local len = vdist(pA, pB)
	local mid = (pA + pB) * 0.5
	local cf = CF(mid, pB) * CFA(0, math.pi * 0.5, 0)
	return sbCyl(parent, anchorPart, cf, len, dia, hex, mat, trans, collide, name)
end

local function sbBall(parent, anchorPart, relCF, size, hex, mat, trans, collide, name)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	sbStylePart(p, size, hex, mat, trans, collide, (trans or 0) < 0.25, name)
	p.CFrame = anchorPart.CFrame * relCF
	p.Parent = parent
	sbWeld(anchorPart, p)
	return p
end

local function sbNeon(parent, anchorPart, relCF, size, hex, trans, name)
	local p = Instance.new("Part")
	sbStylePart(p, size, hex, Mat.Neon, trans or 0, false, false, name)
	p.CFrame = anchorPart.CFrame * relCF
	p.Parent = parent
	sbWeld(anchorPart, p)
	return p
end

local function sbNeonCyl(parent, anchorPart, relCF, len, dia, hex, trans, name)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	sbStylePart(p, V(len, dia, dia), hex, Mat.Neon, trans or 0, false, false, name)
	p.CFrame = anchorPart.CFrame * relCF
	p.Parent = parent
	sbWeld(anchorPart, p)
	return p
end

-- Welded SurfaceGui sign so it travels seamlessly with the shuttle & clones cleanly
local function sbSign(parent, anchorPart, relCF, w, h, text, face, textHex, bgHex, fontSize, name, fontEnum)
	local p = Instance.new("Part")
	sbStylePart(p, V(w, h, 0.08), bgHex or PAL.navy, Mat.SmoothPlastic, bgHex and 0 or 1, false, false, name or "ShuttleSign")
	p.CFrame = anchorPart.CFrame * relCF
	p.Parent = parent
	sbWeld(anchorPart, p)

	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 42
	gui.LightInfluence = 0.2
	gui.Brightness = 1.25
	gui.AlwaysOnTop = false
	gui.Parent = p

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = bgHex and 0 or 1
	if bgHex then
		lbl.BackgroundColor3 = C(bgHex)
		lbl.BorderSizePixel = 0
	end
	lbl.Text = text
	lbl.TextColor3 = C(textHex or PAL.bone)
	lbl.Font = fontEnum or Enum.Font.GothamBold
	lbl.TextScaled = (fontSize == nil)
	if fontSize then
		lbl.TextSize = fontSize
	end
	lbl.TextWrapped = true
	lbl.Parent = gui

	return p, gui, lbl
end

local function buildSkybusModel(parent, baseCF)
	local model = Instance.new("Model")
	model.Name = "LineS1_Shuttle"
	model:SetAttribute("RestPivot", baseCF)
	model.Parent = parent

	-- Local Meridian Skybus Palette (warm classic aero-ivory + deep navy + brushed brass)
	local IVORY      = "ece8dd"
	local IVORY_WARM = "f0ece2"
	local HEADREST   = "e6e1d3"
	local SKIRT_DARK = "12202c"
	local FLOOR_LT   = "c8cdd0"
	local SEAT_NAVY  = "1d3247"
	local COVE_WARM  = "fff4e0"
	local TITANIUM   = "bfc4cc"
	local CAP_VISOR  = "0c131c"
	local HEAD_LIGHT = "fff5dc"
	local NAV_RED    = "ff4d4d"
	local NAV_GREEN  = "3cf098"
	local SKIN_TONE  = "e2b38c"
	local COLLAR_WHT = "f4f2ec"
	local GOLD_CREST = "ffd166"

	local ROT_Y = CFA(0, 0, math.pi * 0.5)  -- cylinder axis -> Y
	local ROT_Z = CFA(0, math.pi * 0.5, 0)  -- cylinder axis -> Z

	-- PrimaryPart Chassis (12 wide x 0.8 tall x 32 long; underside Y=-0.4, floor Y=+0.4)
	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = V(12, 0.8, 32)
	chassis.CFrame = baseCF
	chassis.Color = C(PAL.slate)
	chassis.Material = Mat.Metal
	chassis.Anchored = true
	chassis.CanCollide = false
	chassis.CanQuery = false
	chassis.CanTouch = false
	chassis.CastShadow = true
	chassis.TopSurface = Enum.SurfaceType.Smooth
	chassis.BottomSurface = Enum.SurfaceType.Smooth
	chassis.Parent = model
	model.PrimaryPart = chassis

	local function sp(relCF, size, hex, mat, trans, collide, name)
		return mkShuttlePart(model, chassis, relCF, size, hex, mat, trans, collide, name)
	end

	--========================================================================
	-- 1. UNDERBODY BELLY FAIRING & ANTI-GRAV HOVER PADS
	--========================================================================
	sp(CF(0, -0.50, 0), V(10.6, 0.28, 30.8), SKIRT_DARK, Mat.Metal, 0, false, "BellyPan")
	sbWedge(model, chassis, CF(0, -0.50, -17.3) * CFA(0, 0, math.pi), V(10.6, 0.28, 3.8), SKIRT_DARK, Mat.Metal, 0, false, "BellyBevelNose")
	sbWedge(model, chassis, CF(0, -0.50,  17.4) * CFA(math.pi, 0, 0), V(10.6, 0.28, 4.0), SKIRT_DARK, Mat.Metal, 0, false, "BellyBevelStern")

	for _, side in ipairs({ -1, 1 }) do
		-- Lower bevel trim rails
		sp(CF(side * 5.66, -0.44, 0), V(0.72, 0.20, 31.4), PAL.slate, Mat.Metal, 0, false, "UnderRail")
		-- Subtle anti-grav repulsor pads
		for _, pz in ipairs({ -10.8, 10.8 }) do
			sbCyl(model, chassis, CF(side * 3.85, -0.62, pz) * ROT_Y, 0.14, 2.0, PAL.slate, Mat.Metal, 0, false, "RepulsorRing")
			sbNeonCyl(model, chassis, CF(side * 3.85, -0.67, pz) * ROT_Y, 0.08, 1.32, PAL.cyan, 0.18, "RepulsorGlow")
		end
	end

	--========================================================================
	-- 2. MAIN FUSELAGE SKIRTS, WAIST BANDS & CONTINUOUS PINSTRIPES
	--    (Left / -X leaves a clean 9-stud boarding door opening Z in [-4.5, +4.5])
	--========================================================================
	-- Starboard (+X): unbroken sleek profile
	sp(CF(5.92, 0.62, 0), V(0.30, 1.32, 32.0), SKIRT_DARK, Mat.Metal, 0, true, "SkirtR")
	sp(CF(5.94, 1.56, 0), V(0.28, 0.62, 32.0), IVORY, Mat.SmoothPlastic, 0, true, "WaistR")
	sp(CF(6.02, 1.91, 0), V(0.18, 0.18, 32.0), PAL.brass, Mat.Metal, 0, false, "BrassTrimR")
	sbNeon(model, chassis, CF(6.09, 1.72, 0), V(0.06, 0.07, 31.8), PAL.cyan, 0.12, "CyanStripeR")

	-- Port (-X): split cleanly around door opening Z in [-4.5, +4.5]
	for _, seg in ipairs({
		{ z = -10.25, len = 11.5, tag = "Fwd" },
		{ z =  10.25, len = 11.5, tag = "Aft" },
	}) do
		sp(CF(-5.92, 0.62, seg.z), V(0.30, 1.32, seg.len), SKIRT_DARK, Mat.Metal, 0, true, "SkirtL_" .. seg.tag)
		sp(CF(-5.94, 1.56, seg.z), V(0.28, 0.62, seg.len), IVORY, Mat.SmoothPlastic, 0, true, "WaistL_" .. seg.tag)
		sp(CF(-6.02, 1.91, seg.z), V(0.18, 0.18, seg.len), PAL.brass, Mat.Metal, 0, false, "BrassTrimL_" .. seg.tag)
		sbNeon(model, chassis, CF(-6.09, 1.72, seg.z), V(0.06, 0.07, seg.len - 0.15), PAL.cyan, 0.12, "CyanStripeL_" .. seg.tag)
	end

	-- Door threshold sill & brass step plate
	sp(CF(-5.92, 0.22, 0), V(0.38, 0.36, 9.0), SKIRT_DARK, Mat.Metal, 0, true, "DoorSill")
	sp(CF(-5.98, 0.42, 0), V(0.26, 0.06, 8.9), PAL.brass, Mat.Metal, 0, false, "DoorSillBrass")
	sbNeon(model, chassis, CF(-6.12, 0.26, 0), V(0.05, 0.06, 8.6), PAL.cyan, 0.18, "DoorSillGlow")

	--========================================================================
	-- 3. SLEEK TAPERED BULLET NOSE (Z = -16.0 .. -19.8)
	--========================================================================
	-- Solid core inner nose floor / chin structure
	sp(CF(0, 0.35, -17.35), V(8.6, 1.25, 2.7), SKIRT_DARK, Mat.Metal, 0, false, "NoseChinCore")
	sp(CF(0, 1.48, -17.35), V(8.6, 0.92, 2.7), IVORY, Mat.SmoothPlastic, 0, false, "NoseUpperCore")

	-- Angled front nose cheek bevels (flush with side flanks X = ±6.0 tapering to ±4.3 at Z = -18.7)
	sbWedge(model, chassis, CF(-5.15, 0.35, -17.35) * CFA(0, 0,  math.pi * 0.5), V(1.25, 1.70, 2.7), SKIRT_DARK, Mat.Metal, 0, false, "NoseCheekLowerL")
	sbWedge(model, chassis, CF( 5.15, 0.35, -17.35) * CFA(0, 0, -math.pi * 0.5), V(1.25, 1.70, 2.7), SKIRT_DARK, Mat.Metal, 0, false, "NoseCheekLowerR")
	sbWedge(model, chassis, CF(-5.15, 1.48, -17.35) * CFA(0, 0,  math.pi * 0.5), V(0.92, 1.70, 2.7), IVORY, Mat.SmoothPlastic, 0, false, "NoseCheekUpperL")
	sbWedge(model, chassis, CF( 5.15, 1.48, -17.35) * CFA(0, 0, -math.pi * 0.5), V(0.92, 1.70, 2.7), IVORY, Mat.SmoothPlastic, 0, false, "NoseCheekUpperR")

	-- Sculpted rounded bullet prow cap (Z = -18.7 .. -19.85)
	sbCyl(model, chassis, CF(0, 1.42, -18.75) * CFA(0, 0, 0), 8.2, 1.18, IVORY, Mat.SmoothPlastic, 0, false, "NoseCapCyl")
	sbWedge(model, chassis, CF(0, 0.55, -19.15) * CFA(0, 0, math.pi), V(7.8, 0.78, 1.1), SKIRT_DARK, Mat.Metal, 0, false, "NoseChinSlope")
	sbCyl(model, chassis, CF(0, 1.12, -19.22) * CFA(0, 0, 0), 7.6, 0.88, IVORY, Mat.SmoothPlastic, 0, false, "NoseBullnose")
	sp(CF(0, 1.92, -18.68), V(7.8, 0.14, 0.24), PAL.brass, Mat.Metal, 0, false, "NoseBrassArc")
	sbNeon(model, chassis, CF(0, 1.76, -19.34), V(4.8, 0.07, 0.08), PAL.cyan, 0.08, "NoseCyanEmblem")
	sp(CF(0, 1.10, -19.62), V(7.2, 0.20, 0.18), PAL.brass, Mat.Metal, 0, false, "NoseBumperBrass")

	-- Recessed dual warm-white headlights + subtle SpotLight beams
	for _, side in ipairs({ -1, 1 }) do
		sp(CF(side * 3.15, 0.95, -19.05) * CFA(0, side * -0.18, 0), V(1.48, 0.52, 0.28), PAL.slate, Mat.Metal, 0, false, "HeadlightBezel")
		local hl = sbNeon(model, chassis, CF(side * 3.15, 0.95, -19.18) * CFA(0, side * -0.18, 0), V(1.18, 0.30, 0.12), HEAD_LIGHT, 0, "Headlight")
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Color = C(HEAD_LIGHT)
		spot.Brightness = 1.35
		spot.Range = 28
		spot.Angle = 52
		spot.Shadows = false
		spot.Parent = hl

		-- Wing-cheek navigation LED pods (port red / starboard emerald)
		local navHex = (side < 0) and NAV_RED or NAV_GREEN
		sp(CF(side * 5.82, 1.91, -16.18), V(0.36, 0.22, 0.55), PAL.slate, Mat.Metal, 0, false, "NavPod")
		sbNeon(model, chassis, CF(side * 5.95, 1.91, -16.32), V(0.18, 0.14, 0.32), navHex, 0, (side < 0) and "NavLED_Port" or "NavLED_Stbd")
	end

	-- Nose "S1" medallion badge
	sbSign(model, chassis, CF(0, 1.46, -19.44), 1.55, 0.52, "S1", Enum.NormalId.Front, GOLD_CREST, PAL.navy, nil, "NoseBadgeS1")

	--========================================================================
	-- 4. PANORAMIC WRAP-AROUND WINDSHIELD & SIDE GLAZING (Transparency = 0.52)
	--========================================================================
	-- Tilted front panoramic windshield (graceful 20° rake back)
	local wsTilt = CFA(math.rad(-20), 0, 0)
	sp(CF(0, 3.88, -15.42) * wsTilt, V(8.6, 3.92, 0.14), PAL.glass, Mat.Glass, 0.52, false, "WindshieldCenter")
	-- Wrap-around corner cheek glass
	for _, side in ipairs({ -1, 1 }) do
		local cCF = CF(side * 5.10, 3.88, -14.88) * CFA(0, side * math.rad(-32), 0) * wsTilt
		sp(cCF, V(2.15, 3.92, 0.14), PAL.glass, Mat.Glass, 0.52, false, "WindshieldWrap")
		-- Slender A-pillar framing the panoramic wrap
		sp(CF(side * 4.28, 3.88, -15.32) * wsTilt, V(0.24, 4.02, 0.24), PAL.slate, Mat.Metal, 0, false, "APillar")
		sp(CF(side * 5.88, 3.88, -14.20), V(0.28, 3.96, 0.32), IVORY, Mat.SmoothPlastic, 0, false, "BPillar")
		sp(CF(side * 5.96, 3.88, -14.20), V(0.14, 3.96, 0.14), PAL.brass, Mat.Metal, 0, false, "BPillarBrass")
	end

	-- Starboard (+X) continuous panoramic window ribbon
	sp(CF(5.90, 3.92, -0.10), V(0.12, 3.84, 28.2), PAL.glass, Mat.Glass, 0.52, false, "SideWindowR")
	for _, mz in ipairs({ -8.6, -2.6, 3.4, 9.0 }) do
		sp(CF(5.95, 3.92, mz), V(0.18, 3.86, 0.20), IVORY, Mat.SmoothPlastic, 0, false, "MullionR")
		sp(CF(6.02, 3.92, mz), V(0.08, 3.84, 0.10), PAL.brass, Mat.Metal, 0, false, "MullionBrassR")
	end

	-- Port (-X) panoramic window bays flanking the 9-stud doorway
	sp(CF(-5.90, 3.92, -9.35), V(0.12, 3.84, 9.7), PAL.glass, Mat.Glass, 0.52, false, "SideWindowL_Fwd")
	sp(CF(-5.90, 3.92,  9.25), V(0.12, 3.84, 9.5), PAL.glass, Mat.Glass, 0.52, false, "SideWindowL_Aft")
	for _, mz in ipairs({ -9.35, 9.25 }) do
		sp(CF(-5.95, 3.92, mz), V(0.18, 3.86, 0.20), IVORY, Mat.SmoothPlastic, 0, false, "MullionL")
		sp(CF(-6.02, 3.92, mz), V(0.08, 3.84, 0.10), PAL.brass, Mat.Metal, 0, false, "MullionBrassL")
	end

	-- Doorway jamb frames (Z = ±4.62) & header lintel with subtle boarding indicator bar
	for _, dz in ipairs({ -4.64, 4.64 }) do
		sp(CF(-5.95, 3.35, dz), V(0.32, 6.02, 0.30), SKIRT_DARK, Mat.Metal, 0, true, "DoorJamb")
		sp(CF(-6.08, 3.35, dz), V(0.12, 5.96, 0.14), PAL.brass, Mat.Metal, 0, false, "DoorJambBrass")
	end
	sp(CF(-5.98, 6.32, 0), V(0.42, 0.34, 9.6), SKIRT_DARK, Mat.Metal, 0, false, "DoorHeader")
	sbNeon(model, chassis, CF(-6.18, 6.32, 0), V(0.06, 0.09, 6.6), PAL.emerald, 0.12, "DoorReadyStrip")

	-- Solid rear quarter panels (Z = +14.0 .. +16.0) framing nacelles & tail
	for _, side in ipairs({ -1, 1 }) do
		sp(CF(side * 5.86, 3.92, 15.0), V(0.34, 3.88, 2.1), IVORY, Mat.SmoothPlastic, 0, true, "RearQuarter")
		for gi = 0, 2 do
			sp(CF(side * 6.05, 3.25 + gi * 0.42, 15.05), V(0.08, 0.16, 1.35), PAL.slate, Mat.Metal, 0, false, "VentGill")
		end
		sp(CF(side * 6.05, 4.88, 15.05), V(0.08, 0.14, 1.6), PAL.brass, Mat.Metal, 0, false, "QuarterBrass")
	end

	--========================================================================
	-- 5. SMOOTH SLOPED ROOF CROWN, DORSAL SPINE & EXTERIOR HEADER SIGN
	--========================================================================
	-- Upper header belt rails above windows
	sp(CF( 5.88, 6.00, 0.7), V(0.36, 0.44, 30.6), IVORY, Mat.SmoothPlastic, 0, false, "RoofRailR")
	sp(CF(-5.88, 6.00, 0.7), V(0.36, 0.44, 30.6), IVORY, Mat.SmoothPlastic, 0, false, "RoofRailL")
	sp(CF( 6.04, 5.84, 0.7), V(0.14, 0.14, 30.6), PAL.brass, Mat.Metal, 0, false, "RoofBrassR")
	sp(CF(-6.04, 5.84, 0.7), V(0.14, 0.14, 30.6), PAL.brass, Mat.Metal, 0, false, "RoofBrassL")

	-- Sloped roof bevel wedges curving smoothly up from X = ±5.95 to ±4.05
	sbWedge(model, chassis, CF( 4.98, 6.72, 0.6) * CFA(0, -math.pi * 0.5, 0), V(30.4, 1.06, 1.92), IVORY, Mat.SmoothPlastic, 0, false, "RoofBevelR")
	sbWedge(model, chassis, CF(-4.98, 6.72, 0.6) * CFA(0,  math.pi * 0.5, 0), V(30.4, 1.06, 1.92), IVORY, Mat.SmoothPlastic, 0, false, "RoofBevelL")

	-- Central arched roof shell (peak ~Y=7.55..7.8)
	sp(CF(0, 7.22, 0.6), V(8.35, 0.56, 30.4), IVORY, Mat.SmoothPlastic, 0, false, "RoofCrown")
	sbCyl(model, chassis, CF( 3.95, 7.12, 0.6) * ROT_Z, 30.2, 0.68, IVORY, Mat.SmoothPlastic, 0, false, "RoofShoulderR")
	sbCyl(model, chassis, CF(-3.95, 7.12, 0.6) * ROT_Z, 30.2, 0.68, IVORY, Mat.SmoothPlastic, 0, false, "RoofShoulderL")

	-- Sleek low-profile dorsal spine rib & beacon lights
	sp(CF(0, 7.60, 1.2), V(2.1, 0.34, 24.4), PAL.slate, Mat.Metal, 0, false, "DorsalSpine")
	sp(CF( 1.12, 7.56, 1.2), V(0.14, 0.24, 24.2), PAL.brass, Mat.Metal, 0, false, "DorsalBrassR")
	sp(CF(-1.12, 7.56, 1.2), V(0.14, 0.24, 24.2), PAL.brass, Mat.Metal, 0, false, "DorsalBrassL")
	sbWedge(model, chassis, CF(0, 7.60, -11.9), V(2.1, 0.34, 1.8), PAL.slate, Mat.Metal, 0, false, "DorsalSpineNose")
	sbNeon(model, chassis, CF(0, 7.78, 1.2), V(0.14, 0.06, 19.6), PAL.cyan, 0.32, "DorsalSpineGlow")

	-- Subtle amber roof clearance beacons + forward strobe
	for _, bx in ipairs({ -3.2, 0, 3.2 }) do
		sbBall(model, chassis, CF(bx, 7.42, -13.6), V(0.28, 0.18, 0.34), PAL.amber, Mat.Neon, 0, false, "RoofMarker")
	end

	-- Aerodynamic front brow fairing & illuminated destination sign
	sbWedge(model, chassis, CF(0, 6.72, -15.35), V(9.2, 1.10, 1.9), IVORY, Mat.SmoothPlastic, 0, false, "BrowFairing")
	sp(CF(0, 6.08, -15.55), V(9.6, 0.36, 1.4), IVORY, Mat.SmoothPlastic, 0, false, "BrowLip")
	sp(CF(0, 6.08, -16.22), V(6.0, 0.62, 0.22), PAL.navy, Mat.Metal, 0, false, "DestHousing")
	sbSign(model, chassis, CF(0, 6.08, -16.34), 5.6, 0.50, "S1  •  AETHERIA", Enum.NormalId.Front, PAL.cyan, PAL.navy, nil, "DestSignFront")

	-- Rear roof slope
	sbWedge(model, chassis, CF(0, 6.72, 16.55) * CFA(0, math.pi, 0), V(8.35, 1.10, 1.55), IVORY, Mat.SmoothPlastic, 0, false, "RearRoofSlope")

	--========================================================================
	-- 6. TWIN SIDE ENGINE NACELLES (X = ±6.95, dia = 1.65 -> outer ±7.775)
	--    Clears pier curb (X_local = -8.0) by 0.225 studs with zero clipping!
	--    Pylon sweeps cleanly aft (Z=8.95..10.6) so -X DoorR slides unobstructed!
	--========================================================================
	for _, side in ipairs({ -1, 1 }) do
		local nx, ny, nz = side * 6.95, 2.1, 6.5
		local tag = (side < 0) and "L" or "R"

		-- Swept horizontal mounting pylon connecting nacelle rear to aft hull
		sp(CF(side * 6.32, ny, 9.78) * CFA(0, side * math.rad(-26), 0), V(1.45, 0.30, 1.55), PAL.slate, Mat.Metal, 0, false, "NacellePylon_" .. tag)
		sp(CF(side * 6.32, ny + 0.04, 9.06) * CFA(0, side * math.rad(-26), 0), V(1.45, 0.12, 0.20), PAL.brass, Mat.Metal, 0, false, "PylonLeadEdge_" .. tag)

		-- Brushed titanium cylindrical main cowling (dia 1.65 -> outer edge ±7.775!)
		sbCyl(model, chassis, CF(nx, ny, nz) * ROT_Z, 6.6, 1.65, TITANIUM, Mat.Metal, 0, false, "NacelleBody_" .. tag)
		-- Sculpted upper ivory dorsal cap
		sp(CF(nx, ny + 0.74, nz), V(0.84, 0.26, 5.2), IVORY, Mat.SmoothPlastic, 0, false, "NacelleCap_" .. tag)
		-- Mid brass rings
		sbCyl(model, chassis, CF(nx, ny, nz - 0.8) * ROT_Z, 0.18, 1.72, PAL.brass, Mat.Metal, 0, false, "NacelleBandA_" .. tag)
		sbCyl(model, chassis, CF(nx, ny, nz + 1.8) * ROT_Z, 0.18, 1.72, PAL.brass, Mat.Metal, 0, false, "NacelleBandB_" .. tag)

		-- Recessed dark intake face + crisp thin brass lip + visible turbine blades
		sbCyl(model, chassis, CF(nx, ny, nz - 3.30) * ROT_Z, 0.22, 1.72, PAL.brass, Mat.Metal, 0, false, "IntakeRing_" .. tag)
		sbCyl(model, chassis, CF(nx, ny, nz - 3.38) * ROT_Z, 0.18, 1.44, SKIRT_DARK, Mat.Metal, 0, false, "IntakeCore_" .. tag)
		for bi = 0, 5 do
			local ang = bi * (math.pi / 3)
			sp(CF(nx, ny, nz - 3.44) * CFA(0, 0, ang), V(1.32, 0.12, 0.06), PAL.steel, Mat.Metal, 0, false, "FanBlade")
		end
		sbBall(model, chassis, CF(nx, ny, nz - 3.50), V(0.34, 0.34, 0.40), PAL.cyan, Mat.Neon, 0.1, false, "IntakeSpinner_" .. tag)

		-- Rear exhaust taper nozzle + glowing cyan ion thruster ring + soft PointLight
		sbCyl(model, chassis, CF(nx, ny, nz + 3.56) * ROT_Z, 0.78, 1.50, PAL.slate, Mat.Metal, 0, false, "NozzleCowl_" .. tag)
		sbCyl(model, chassis, CF(nx, ny, nz + 3.80) * ROT_Z, 0.34, 1.24, SKIRT_DARK, Mat.Metal, 0, false, "NozzleInner_" .. tag)
		sbNeonCyl(model, chassis, CF(nx, ny, nz + 3.90) * ROT_Z, 0.18, 1.06, PAL.cyan, 0.02, "IonRing_" .. tag)
		local thrCore = sbNeonCyl(model, chassis, CF(nx, ny, nz + 3.93) * ROT_Z, 0.12, 0.62, "c8ffff", 0.08, "IonCore_" .. tag)
		mkLight(thrCore, PAL.cyan, 0.85, 11)
	end

	--========================================================================
	-- 7. BOAT-TAIL STERN, SWEPT VERTICAL DORSAL FIN & CANTED WINGLETS
	--========================================================================
	-- Boat-tail core tapering from Z=+16.0 to +20.0
	sp(CF(0, 1.48, 17.95), V(7.6, 2.85, 3.95), SKIRT_DARK, Mat.Metal, 0, false, "SternLowerCore")
	sp(CF(0, 4.45, 17.95), V(7.6, 3.25, 3.95), IVORY, Mat.SmoothPlastic, 0, false, "SternUpperCore")
	-- Boat-tail side cheek wedges (narrowing X from ±6.0 to ±3.8)
	sbWedge(model, chassis, CF(-4.90, 1.48, 17.95) * CFA(0, math.pi, 0) * CFA(0, 0, -math.pi * 0.5), V(2.85, 2.20, 3.95), SKIRT_DARK, Mat.Metal, 0, false, "SternCheekLowL")
	sbWedge(model, chassis, CF( 4.90, 1.48, 17.95) * CFA(0, math.pi, 0) * CFA(0, 0,  math.pi * 0.5), V(2.85, 2.20, 3.95), SKIRT_DARK, Mat.Metal, 0, false, "SternCheekLowR")
	sbWedge(model, chassis, CF(-4.90, 4.45, 17.95) * CFA(0, math.pi, 0) * CFA(0, 0, -math.pi * 0.5), V(3.25, 2.20, 3.95), IVORY, Mat.SmoothPlastic, 0, false, "SternCheekUpL")
	sbWedge(model, chassis, CF( 4.90, 4.45, 17.95) * CFA(0, math.pi, 0) * CFA(0, 0,  math.pi * 0.5), V(3.25, 2.20, 3.95), IVORY, Mat.SmoothPlastic, 0, false, "SternCheekUpR")

	-- Stern brass belt & rear transom lights / badge
	sp(CF(0, 2.86, 19.98), V(7.5, 0.16, 0.22), PAL.brass, Mat.Metal, 0, false, "SternBrassBar")
	for _, side in ipairs({ -1, 1 }) do
		sbNeon(model, chassis, CF(side * 3.15, 3.95, 20.02), V(0.32, 2.25, 0.14), PAL.crimson, 0, "TailLight")
	end
	sbNeon(model, chassis, CF(0, 5.58, 20.02), V(3.4, 0.14, 0.12), PAL.amber, 0.08, "SternBrakeStrip")
	sbSign(model, chassis, CF(0, 4.25, 20.02), 4.6, 0.92, "LINE S1  •  ORBITAL", Enum.NormalId.Back, PAL.bone, PAL.navy, nil, "SternBadge")

	-- Swept Vertical Dorsal Tail Fin (Z = +13.0 .. +19.8, Y = 7.3 .. 11.2)
	sbWedge(model, chassis, CF(0, 9.25, 15.65), V(0.36, 3.85, 3.65), IVORY, Mat.SmoothPlastic, 0, false, "TailFinSweep")
	sp(CF(0, 9.25, 18.42), V(0.36, 3.85, 1.92), IVORY, Mat.SmoothPlastic, 0, false, "TailFinCore")
	sp(CF(0, 9.25, 19.44), V(0.28, 3.90, 0.26), PAL.brass, Mat.Metal, 0, false, "TailFinTrim")
	sp(CF(0, 11.18, 18.42), V(0.42, 0.20, 2.10), PAL.slate, Mat.Metal, 0, false, "TailFinCap")
	-- Both sides "S1" signage on tail fin (rotated so broad Front face points outward ±X)
	sbSign(model, chassis, CF(-0.22, 9.15, 18.25) * CFA(0,  math.pi * 0.5, 0), 1.75, 1.25, "S1", Enum.NormalId.Front, GOLD_CREST, PAL.navy, nil, "TailSignL")
	sbSign(model, chassis, CF( 0.22, 9.15, 18.25) * CFA(0, -math.pi * 0.5, 0), 1.75, 1.25, "S1", Enum.NormalId.Front, GOLD_CREST, PAL.navy, nil, "TailSignR")
	-- Red strobe beacon on dorsal fin peak
	local finStrobe = sbBall(model, chassis, CF(0, 11.38, 19.12), V(0.34, 0.34, 0.34), NAV_RED, Mat.Neon, 0, false, "TailStrobe")
	mkLight(finStrobe, NAV_RED, 1.1, 8)

	-- Twin Canted Horizontal Stabilizer Winglets (12° upward dihedral!)
	for _, side in ipairs({ -1, 1 }) do
		local dih = side * math.rad(12)
		local wingCF = CF(side * 6.15, 4.92, 18.10) * CFA(0, 0, dih) * CFA(0, side * math.rad(-14), 0)
		sp(wingCF, V(4.4, 0.24, 2.65), IVORY, Mat.SmoothPlastic, 0, false, "StabWing")
		sp(wingCF * CF(0, 0.02, -1.36), V(4.4, 0.16, 0.22), PAL.brass, Mat.Metal, 0, false, "StabLeadBrass")
		-- Subtle upturned winglet tip fin & nav LED
		sp(wingCF * CF(side * 2.22, 0.38, 0.05) * CFA(0, 0, side * math.rad(-18)), V(0.16, 0.88, 2.2), PAL.slate, Mat.Metal, 0, false, "WingletTip")
		sbNeon(model, chassis, wingCF * CF(side * 2.30, 0.02, -0.35), V(0.14, 0.12, 0.42), (side < 0) and NAV_RED or NAV_GREEN, 0, "WingletNav")
	end

	--========================================================================
	-- 8. BRIGHT, BREATHABLE O2-PRESSURIZED INTERIOR
	--========================================================================
	-- Warm light-grey anti-slip floor + refined slate/brass aisle runner
	sp(CF(0, 0.45, 0.0), V(11.4, 0.12, 29.4), FLOOR_LT, Mat.SmoothPlastic, 0, true, "CabinFloor")
	sp(CF(0, 0.52, -0.5), V(3.0, 0.03, 24.0), PAL.slate, Mat.SmoothPlastic, 0, false, "AisleRunner")
	for _, side in ipairs({ -1, 1 }) do
		sp(CF(side * 1.56, 0.53, -0.5), V(0.12, 0.03, 24.0), PAL.brass, Mat.Metal, 0, false, "AisleBrass")
		sbNeon(model, chassis, CF(side * 1.72, 0.54, -0.5), V(0.05, 0.03, 23.6), PAL.cyan, 0.38, "AisleGuideLED")
	end

	-- Bright warm interior ceiling liner + recessed warm cove LED strips + soft PointLights
	sp(CF(0, 6.96, 0.6), V(7.8, 0.14, 28.4), IVORY_WARM, Mat.SmoothPlastic, 0, false, "CeilingLiner")
	for _, side in ipairs({ -1, 1 }) do
		sbNeon(model, chassis, CF(side * 3.15, 6.88, 0.5), V(0.28, 0.06, 25.4), COVE_WARM, 0.05, "CeilingCoveLED")
	end
	for _, lz in ipairs({ -6.0, 5.5 }) do
		local lamp = sp(CF(0, 6.70, lz), V(0.9, 0.12, 0.9), COVE_WARM, Mat.Neon, 0.15, false, "CabinLightFix")
		mkLight(lamp, "fff0d4", 0.95, 22)
	end

	-- Interior warm wainscoting strips below windows
	sp(CF(5.72, 1.18, 0), V(0.14, 1.32, 29.0), IVORY_WARM, Mat.SmoothPlastic, 0, false, "InnerWallR")
	sp(CF(-5.72, 1.18, -9.9), V(0.14, 1.32, 10.6), IVORY_WARM, Mat.SmoothPlastic, 0, false, "InnerWallL_Fwd")
	sp(CF(-5.72, 1.18,  9.9), V(0.14, 1.32, 10.6), IVORY_WARM, Mat.SmoothPlastic, 0, false, "InnerWallL_Aft")

	-- Sleek brushed-brass overhead grab rails & stanchions
	for _, side in ipairs({ -1, 1 }) do
		sbCyl(model, chassis, CF(side * 2.05, 6.18, -0.5) * ROT_Z, 23.6, 0.10, PAL.brass, Mat.Metal, 0, false, "GrabRail")
		for _, gz in ipairs({ -10.0, -3.5, 3.0, 9.5 }) do
			sbCyl(model, chassis, CF(side * 2.05, 6.56, gz) * ROT_Y, 0.72, 0.08, PAL.slate, Mat.Metal, 0, false, "GrabStanchion")
		end
		-- Minimal cantilevered overhead luggage rack ribs (leaving door bay clear on -X!)
		sp(CF(side * 4.82, 5.78,  9.2), V(1.65, 0.10, 8.8), PAL.glass, Mat.Glass, 0.62, false, "LuggageShelfAft")
		sp(CF(side * 4.02, 5.84,  9.2), V(0.08, 0.22, 8.8), PAL.brass, Mat.Metal, 0, false, "LuggageLipAft")
		if side > 0 then
			sp(CF(side * 4.82, 5.78, -5.2), V(1.65, 0.10, 14.0), PAL.glass, Mat.Glass, 0.62, false, "LuggageShelfFwdR")
			sp(CF(side * 4.02, 5.84, -5.2), V(0.08, 0.22, 14.0), PAL.brass, Mat.Metal, 0, false, "LuggageLipFwdR")
		else
			sp(CF(side * 4.82, 5.78, -9.2), V(1.65, 0.10, 8.6), PAL.glass, Mat.Glass, 0.62, false, "LuggageShelfFwdL")
			sp(CF(side * 4.02, 5.84, -9.2), V(0.08, 0.22, 8.6), PAL.brass, Mat.Metal, 0, false, "LuggageLipFwdL")
		end
	end

	-- Interior O2 Pressurized Cabin status strips (above windshield & rear bulkhead)
	sbSign(model, chassis, CF(0, 6.26, -13.92), 6.2, 0.42, "PRESSURIZED CABIN  •  O2 100%", Enum.NormalId.Back, PAL.emerald, PAL.navy, nil, "O2StripFront")
	sbSign(model, chassis, CF(0, 6.18,  15.52), 6.2, 0.42, "PRESSURIZED CABIN  •  O2 100%", Enum.NormalId.Front, PAL.emerald, PAL.navy, nil, "O2StripRear")

	-- Rear bulkhead interior panel + compact glowing Route Map
	sp(CF(0, 3.65, 15.65), V(11.2, 6.4, 0.22), IVORY_WARM, Mat.SmoothPlastic, 0, true, "RearBulkhead")
	sp(CF(0, 3.65, 15.48), V(7.4, 2.75, 0.16), PAL.navy, Mat.Metal, 0, false, "RouteMapFrame")
	sp(CF(0, 4.98, 15.46), V(7.5, 0.10, 0.18), PAL.brass, Mat.Metal, 0, false, "RouteMapTrimTop")
	sp(CF(0, 2.32, 15.46), V(7.5, 0.10, 0.18), PAL.brass, Mat.Metal, 0, false, "RouteMapTrimBot")
	sbSign(model, chassis, CF(0, 4.35, 15.38), 6.8, 0.72, "ASTER SAKURA  ⇄  AETHERIA", Enum.NormalId.Front, PAL.cyan, PAL.navy, nil, "RouteMapTitle")
	sbSign(model, chassis, CF(0, 2.78, 15.38), 6.2, 0.48, "LINE S1  •  ORBITAL EXPRESS", Enum.NormalId.Front, PAL.bone, PAL.navy, nil, "RouteMapSub")
	-- Glowing route line & station nodes
	sbNeon(model, chassis, CF(0, 3.55, 15.36), V(5.2, 0.10, 0.06), PAL.cyan, 0.05, "RouteLine")
	for _, nd in ipairs({
		{ x = -2.55, hex = PAL.gold },
		{ x = -0.85, hex = PAL.emerald },
		{ x =  0.85, hex = PAL.emerald },
		{ x =  2.55, hex = PAL.gold },
	}) do
		sbBall(model, chassis, CF(nd.x, 3.55, 15.33), V(0.32, 0.32, 0.14), nd.hex, Mat.Neon, 0, false, "RouteNode")
	end

	-- EXACTLY 8 Seat instances (Seat_1..Seat_8) over sculpted navy/brass chairs
	local seats = {}
	for i, off in ipairs(S1_SEAT_OFFSETS) do
		local sx, sy, sz = off.X, off.Y, off.Z

		-- Sculpted chair pedestal, cushion, reclined backrest, ivory headrest & brass armrests
		sbCyl(model, chassis, CF(sx, 0.94, sz + 0.12) * ROT_Y, 0.84, 0.52, PAL.slate, Mat.Metal, 0, false, "ChairPed_" .. i)
		sp(CF(sx, 0.56, sz + 0.12), V(1.35, 0.10, 1.35), PAL.brass, Mat.Metal, 0, false, "ChairFoot_" .. i)
		sp(CF(sx, 1.46, sz), V(2.14, 0.34, 1.92), SEAT_NAVY, Mat.SmoothPlastic, 0, false, "ChairCushion_" .. i)
		sbCyl(model, chassis, CF(sx, 1.46, sz - 0.96), 2.14, 0.34, SEAT_NAVY, Mat.SmoothPlastic, 0, false, "ChairBolster_" .. i)
		sp(CF(sx, 2.52, sz + 0.84) * CFA(math.rad(-10), 0, 0), V(2.10, 2.02, 0.34), SEAT_NAVY, Mat.SmoothPlastic, 0, false, "ChairBack_" .. i)
		sp(CF(sx, 3.68, sz + 1.02) * CFA(math.rad(-10), 0, 0), V(1.48, 0.56, 0.30), HEADREST, Mat.SmoothPlastic, 0, false, "ChairHeadrest_" .. i)
		sp(CF(sx, 3.38, sz + 0.98) * CFA(math.rad(-10), 0, 0), V(1.62, 0.08, 0.32), PAL.brass, Mat.Metal, 0, false, "ChairBrass_" .. i)
		for _, armSide in ipairs({ -1, 1 }) do
			sp(CF(sx + armSide * 1.10, 1.96, sz + 0.15), V(0.18, 0.14, 1.48), PAL.brass, Mat.Metal, 0, false, "ChairArm_" .. i)
			sp(CF(sx + armSide * 1.10, 1.72, sz + 0.58), V(0.16, 0.42, 0.22), PAL.slate, Mat.Metal, 0, false, "ChairArmPost_" .. i)
		end

		-- Invisible functional Seat instance at exact S1_SEAT_OFFSETS[i] facing forward (-Z)
		local seat = Instance.new("Seat")
		seat.Name = "Seat_" .. i
		seat.Size = V(2.0, 0.4, 2.0)
		seat.CFrame = chassis.CFrame * CF(sx, sy, sz)
		seat.Transparency = 1
		seat.CanCollide = false
		seat.CanTouch = true
		seat.CanQuery = true
		seat.Disabled = true
		seat.Anchored = false
		seat.Massless = true
		seat:SetAttribute("SeatIndex", i)
		seat.Parent = model
		sbWeld(chassis, seat)
		seats[i] = seat
	end

	--========================================================================
	-- 9. ANIMATED -X BOARDING DOORS (DoorL, DoorR) & RETRACTABLE BoardRamp
	--========================================================================
	local function buildDoor(doorName, closedZ, openZ)
		local closedRel = CF(-6.22, 3.35, closedZ)
		local openRel   = CF(-6.34, 3.35, openZ)
		local door = sbMovablePart(
			model, chassis, closedRel,
			V(0.14, 5.8, 4.5), PAL.glass, Mat.Glass, 0.48, false,
			doorName, "DoorWeld"
		)
		door:SetAttribute("ClosedRelCF", closedRel)
		door:SetAttribute("OpenRelCF", openRel)

		-- Welded door frame trim, lower navy kick panel & matching waist pinstripe
		sbSubPart(model, door, CF(0, -2.02, 0), V(0.18, 1.72, 4.46), SKIRT_DARK, Mat.Metal, 0, false, doorName .. "_Kick")
		sbSubPart(model, door, CF(0, -1.46, 0), V(0.20, 0.16, 4.46), PAL.brass, Mat.Metal, 0, false, doorName .. "_BrassWaist")
		sbNeon(model, door, CF(-0.08, -1.62, 0), V(0.05, 0.07, 4.26), PAL.cyan, 0.12, doorName .. "_CyanLine")
		sbSubPart(model, door, CF(0,  2.82, 0), V(0.20, 0.18, 4.50), PAL.brass, Mat.Metal, 0, false, doorName .. "_TopFrame")
		sbSubPart(model, door, CF(0, -2.82, 0), V(0.20, 0.18, 4.50), PAL.brass, Mat.Metal, 0, false, doorName .. "_BotFrame")
		sbSubPart(model, door, CF(0, 0, -2.18), V(0.20, 5.80, 0.18), PAL.brass, Mat.Metal, 0, false, doorName .. "_EdgeL")
		sbSubPart(model, door, CF(0, 0,  2.18), V(0.20, 5.80, 0.18), PAL.brass, Mat.Metal, 0, false, doorName .. "_EdgeR")
		-- Subtle center door seam glow handle strip
		local handleZ = (closedZ < 0) and 1.94 or -1.94
		sbNeon(model, door, CF(-0.11, -0.25, handleZ), V(0.05, 0.95, 0.08), PAL.emerald, 0.18, doorName .. "_Handle")
		return door
	end

	buildDoor("DoorL", -2.25, -6.55)
	buildDoor("DoorR",  2.25,  6.55)

	-- Retractable motorized boarding ramp (bridges 2.0-stud gap from X = -5.8 to -8.4 onto pier curb)
	local rampClosedRel = CF(-4.95, 0.38, 0)
	local rampOpenRel   = CF(-7.10, 0.36, 0) * CFA(0, 0, math.rad(2))
	local ramp = sbMovablePart(
		model, chassis, rampClosedRel,
		V(2.6, 0.22, 8.6), PAL.slate, Mat.Metal, 0, false,
		"BoardRamp", "RampWeld"
	)
	ramp:SetAttribute("ClosedRelCF", rampClosedRel)
	ramp:SetAttribute("OpenRelCF", rampOpenRel)
	-- Brass side safety strips & subtle cyan edge LEDs welded to ramp
	for _, rz in ipairs({ -4.18, 4.18 }) do
		sbSubPart(model, ramp, CF(0, 0.10, rz), V(2.16, 0.10, 0.24), PAL.brass, Mat.Metal, 0, false, "RampBrassEdge")
		sbNeon(model, ramp, CF(-0.15, 0.14, rz), V(1.75, 0.04, 0.06), PAL.cyan, 0.15, "RampEdgeLED")
	end
	sbSubPart(model, ramp, CF(-1.02, 0.02, 0), V(0.18, 0.12, 8.56), PAL.brass, Mat.Metal, 0, false, "RampLipBrass")

	--========================================================================
	-- 10. CURVED HELM CONSOLE & CHARMING SCULPTED CAPTAIN MILO ("BusDriver")
	--========================================================================
	-- Sculpted low-slung helm console (clear visibility to Milo!)
	local helm = Instance.new("Model")
	helm.Name = "HelmConsole"
	helm.Parent = model
	sp(CF(0, 1.48, -14.55), V(5.2, 1.85, 1.65), SKIRT_DARK, Mat.Metal, 0, false, "HelmBase")
	sp(CF(0, 2.42, -14.48), V(5.6, 0.18, 1.95), PAL.slate, Mat.Metal, 0, false, "HelmDeck")
	sp(CF(0, 2.52, -15.38), V(5.6, 0.12, 0.18), PAL.brass, Mat.Metal, 0, false, "HelmBrassBrow")
	for _, side in ipairs({ -1, 1 }) do
		sp(CF(side * 3.18, 1.56, -14.12) * CFA(0, side * math.rad(-26), 0), V(1.9, 1.98, 1.35), SKIRT_DARK, Mat.Metal, 0, false, "HelmWing")
		-- Dual angled glowing holographic nav displays
		local scr = sbNeon(model, chassis, CF(side * 1.42, 2.94, -14.42) * CFA(math.rad(-28), side * math.rad(-14), 0), V(1.48, 0.82, 0.06), (side < 0) and PAL.cyan or PAL.emerald, 0.34, "HoloNavScreen")
		scr.Parent = helm
		sbSubPart(helm, chassis, CF(side * 1.42, 2.52, -14.36) * CFA(0, side * math.rad(-14), 0), V(1.52, 0.10, 0.16), PAL.brass, Mat.Metal, 0, false, "HoloBase")
	end
	-- Brass throttle quadrant on right console
	sbSubPart(helm, chassis, CF(1.05, 2.66, -13.95), V(0.32, 0.28, 0.62), PAL.slate, Mat.Metal, 0, false, "ThrottleHousing")
	sbSubPart(helm, chassis, CF(1.05, 2.96, -13.98) * CFA(math.rad(-18), 0, 0), V(0.08, 0.56, 0.08), PAL.brass, Mat.Metal, 0, false, "ThrottleStem")
	sbCyl(helm, chassis, CF(1.05, 3.22, -14.08), 0.38, 0.16, PAL.brass, Mat.Metal, 0, false, "ThrottleGrip")
	-- Classic flight yoke directly in front of Captain Milo
	sbCyl(helm, chassis, CF(0, 2.38, -14.10) * ROT_Z, 0.72, 0.16, PAL.brass, Mat.Metal, 0, false, "YokeColumn")
	sbSubPart(helm, chassis, CF(0, 2.36, -13.72), V(1.24, 0.14, 0.14), PAL.slate, Mat.Metal, 0, false, "YokeCrossbar")
	for _, side in ipairs({ -1, 1 }) do
		sbCyl(helm, chassis, CF(side * 0.58, 2.54, -13.72) * ROT_Y, 0.44, 0.14, CAP_VISOR, Mat.SmoothPlastic, 0, false, "YokeGrip")
	end

	-- Glowing Captain Milo nameplate above the helm windshield
	sbSign(model, chassis, CF(0, 5.44, -14.42), 4.6, 0.42, "CAPTAIN MILO  •  LINE S1", Enum.NormalId.Back, GOLD_CREST, PAL.navy, nil, "CaptainNameplate")

	-- Captain Milo ("BusDriver" Model) seated at (0, 1.55, -12.6) facing -Z
	local driver = Instance.new("Model")
	driver.Name = "BusDriver"
	driver.Parent = model

	-- Sculpted captain pedestal chair (NOT a Seat instance!)
	sbCyl(driver, chassis, CF(0, 0.94, -12.6) * ROT_Y, 0.88, 0.56, PAL.slate, Mat.Metal, 0, false, "CaptainPedestal")
	sbSubPart(driver, chassis, CF(0, 1.48, -12.56), V(1.88, 0.32, 1.68), SEAT_NAVY, Mat.SmoothPlastic, 0, false, "CaptainCushion")
	sbSubPart(driver, chassis, CF(0, 2.32, -11.78) * CFA(math.rad(-8), 0, 0), V(1.66, 1.62, 0.28), SEAT_NAVY, Mat.SmoothPlastic, 0, false, "CaptainBackrest")
	sbSubPart(driver, chassis, CF(0, 3.16, -11.68) * CFA(math.rad(-8), 0, 0), V(1.72, 0.10, 0.30), PAL.brass, Mat.Metal, 0, false, "CaptainBackBrass")
	for _, side in ipairs({ -1, 1 }) do
		sbSubPart(driver, chassis, CF(side * 0.94, 2.02, -12.50), V(0.16, 0.12, 1.24), PAL.brass, Mat.Metal, 0, false, "CaptainArmrest")
	end

	-- Legs (seated thighs + lower shins + neat navy boots)
	for _, side in ipairs({ -1, 1 }) do
		sbCyl(driver, chassis, CF(side * 0.38, 1.82, -13.12) * ROT_Z, 1.05, 0.42, PAL.navy, Mat.SmoothPlastic, 0, false, "MiloThigh")
		sbCyl(driver, chassis, CF(side * 0.38, 1.24, -13.62) * ROT_Y, 1.05, 0.36, PAL.navy, Mat.SmoothPlastic, 0, false, "MiloShin")
		sbSubPart(driver, chassis, CF(side * 0.38, 0.68, -13.80), V(0.40, 0.26, 0.62), CAP_VISOR, Mat.SmoothPlastic, 0, false, "MiloBoot")
	end

	-- Sculpted deep-navy uniform torso with rounded shoulders, collar, tie, brass buttons & epaulettes
	sbSubPart(driver, chassis, CF(0, 2.66, -12.56), V(1.22, 1.48, 0.72), PAL.navy, Mat.SmoothPlastic, 0, false, "MiloTorso")
	sbCyl(driver, chassis, CF(-0.56, 2.66, -12.56) * ROT_Y, 1.46, 0.70, PAL.navy, Mat.SmoothPlastic, 0, false, "MiloTorsoRoundL")
	sbCyl(driver, chassis, CF( 0.56, 2.66, -12.56) * ROT_Y, 1.46, 0.70, PAL.navy, Mat.SmoothPlastic, 0, false, "MiloTorsoRoundR")
	-- Crisp white collar & navy tie
	sbSubPart(driver, chassis, CF(0, 3.32, -12.92), V(0.56, 0.26, 0.14), COLLAR_WHT, Mat.SmoothPlastic, 0, false, "MiloCollar")
	sbSubPart(driver, chassis, CF(0, 2.94, -12.94), V(0.16, 0.66, 0.08), PAL.slate, Mat.SmoothPlastic, 0, false, "MiloTie")
	-- Double row of gleaming brass buttons + gold wing badge
	for bi = 0, 2 do
		for _, bx in ipairs({ -0.24, 0.24 }) do
			sbBall(driver, chassis, CF(bx, 2.96 - bi * 0.26, -12.95), V(0.11, 0.11, 0.08), GOLD_CREST, Mat.Metal, 0, false, "MiloButton")
		end
	end
	sbSubPart(driver, chassis, CF(-0.42, 3.06, -12.95), V(0.28, 0.10, 0.06), GOLD_CREST, Mat.Metal, 0, false, "MiloWingBadge")
	-- Brass shoulder epaulettes
	for _, side in ipairs({ -1, 1 }) do
		sbSubPart(driver, chassis, CF(side * 0.74, 3.40, -12.56), V(0.38, 0.10, 0.34), GOLD_CREST, Mat.Metal, 0, false, "MiloEpaulette")
	end

	-- Neck
	sbCyl(driver, chassis, CF(0, 3.46, -12.58) * ROT_Y, 0.30, 0.36, SKIN_TONE, Mat.SmoothPlastic, 0, false, "MiloNeck")

	-- Animated DriverHead (pivots naturally at neck base!)
	local headRestRel = CF(0, 3.92, -12.58)
	local head = sbMovablePart(driver, chassis, headRestRel, V(1.06, 1.06, 1.06), PAL.slate, Mat.SmoothPlastic, 0, false, "DriverHead", "HeadWeld")
	head.Shape = Enum.PartType.Ball
	head:SetAttribute("RestRelCF", headRestRel)

	-- Friendly glowing cyan visor faceplate facing forward (-Z)
	sbSubPart(driver, head, CF(0, -0.02, -0.43), V(0.76, 0.50, 0.22), "132c38", Mat.Metal, 0, false, "VisorBacking")
	sbNeon(driver, head, CF(0, -0.02, -0.52), V(0.68, 0.40, 0.08), PAL.cyan, 0.20, "VisorGlowFace")
	-- Two bright friendly eyes
	for _, ex in ipairs({ -0.18, 0.18 }) do
		sbBall(driver, head, CF(ex, 0.06, -0.57), V(0.14, 0.16, 0.08), "ffffff", Mat.Neon, 0, false, "MiloEye")
	end
	-- Warm subtle smile arc
	sbNeon(driver, head, CF( 0.00, -0.13, -0.57), V(0.16, 0.04, 0.05), "ffffff", 0.05, "MiloSmileC")
	sbNeon(driver, head, CF(-0.12, -0.10, -0.57) * CFA(0, 0, math.rad(-26)), V(0.12, 0.04, 0.05), "ffffff", 0.05, "MiloSmileL")
	sbNeon(driver, head, CF( 0.12, -0.10, -0.57) * CFA(0, 0, math.rad( 26)), V(0.12, 0.04, 0.05), "ffffff", 0.05, "MiloSmileR")

	-- Subtle comms headset earcups
	for _, side in ipairs({ -1, 1 }) do
		sbCyl(driver, head, CF(side * 0.54, 0.02, -0.04), 0.14, 0.34, PAL.brass, Mat.Metal, 0, false, "MiloEarCup")
	end

	-- Sculpted peaked captain's cap (navy crown, gold band, glossy visor brim, gold crest)
	sbCyl(driver, head, CF(0, 0.42, 0.02) * ROT_Y, 0.34, 1.18, PAL.navy, Mat.SmoothPlastic, 0, false, "CapCrown")
	sbCyl(driver, head, CF(0, 0.58, 0.04) * ROT_Y, 0.18, 1.28, PAL.navy, Mat.SmoothPlastic, 0, false, "CapTop")
	sbCyl(driver, head, CF(0, 0.30, 0.02) * ROT_Y, 0.09, 1.20, GOLD_CREST, Mat.Metal, 0, false, "CapBandGold")
	sbSubPart(driver, head, CF(0, 0.25, -0.56) * CFA(math.rad(12), 0, 0), V(0.92, 0.07, 0.52), CAP_VISOR, Mat.SmoothPlastic, 0, false, "CapBrim")
	sbBall(driver, head, CF(0, 0.42, -0.58), V(0.24, 0.24, 0.10), GOLD_CREST, Mat.Metal, 0, false, "CapCrest")

	-- Left arm resting naturally on the flight yoke (exact joint-to-joint alignment)
	local shL = V(-0.84, 3.20, -12.56)
	local elL = V(-0.72, 2.58, -13.18)
	local wrL = V(-0.58, 2.58, -13.66)
	sbBall(driver, chassis, CF(shL), V(0.40, 0.40, 0.40), PAL.navy, Mat.SmoothPlastic, 0, false, "MiloShoulderL")
	sbCylBetween(driver, chassis, shL, elL, 0.32, PAL.navy, Mat.SmoothPlastic, 0, false, "MiloUpperArmL")
	sbBall(driver, chassis, CF(elL), V(0.32, 0.32, 0.32), PAL.navy, Mat.SmoothPlastic, 0, false, "MiloElbowL")
	sbCylBetween(driver, chassis, elL, wrL, 0.28, PAL.navy, Mat.SmoothPlastic, 0, false, "MiloForearmL")
	sbCylBetween(driver, chassis, V(-0.61, 2.58, -13.56), V(-0.59, 2.58, -13.62), 0.31, GOLD_CREST, Mat.Metal, 0, false, "MiloRankRingL")
	sbCylBetween(driver, chassis, V(-0.59, 2.58, -13.61), V(-0.58, 2.58, -13.69), 0.30, COLLAR_WHT, Mat.SmoothPlastic, 0, false, "MiloCuffL")
	sbBall(driver, chassis, CF(-0.58, 2.58, -13.72), V(0.26, 0.24, 0.28), SKIN_TONE, Mat.SmoothPlastic, 0, false, "MiloHandL")

	-- Right arm: animated welcoming wave (pivots smoothly at shoulder socket!)
	local waveRestRel = CF(0.84, 3.20, -12.56)
	local waveArm = sbMovablePart(driver, chassis, waveRestRel, V(0.40, 0.40, 0.40), PAL.navy, Mat.SmoothPlastic, 0, false, "DriverWaveArm", "WaveArmWeld")
	waveArm.Shape = Enum.PartType.Ball
	waveArm:SetAttribute("RestRelCF", waveRestRel)

	-- Exact joint-to-joint upper arm, elbow & forearm rising gracefully into welcoming wave
	local elR = V(0.54, 0.28, -0.16)
	local wrR = V(0.64, 0.80, -0.26)
	sbCylBetween(driver, waveArm, V(0, 0, 0), elR, 0.32, PAL.navy, Mat.SmoothPlastic, 0, false, "MiloUpperArmR")
	sbBall(driver, waveArm, CF(elR), V(0.32, 0.32, 0.32), PAL.navy, Mat.SmoothPlastic, 0, false, "MiloElbowR")
	sbCylBetween(driver, waveArm, elR, wrR, 0.28, PAL.navy, Mat.SmoothPlastic, 0, false, "MiloForearmR")
	sbCylBetween(driver, waveArm, vlerp(elR, wrR, 0.72), vlerp(elR, wrR, 0.82), 0.31, GOLD_CREST, Mat.Metal, 0, false, "MiloRankRingR")
	sbCylBetween(driver, waveArm, vlerp(elR, wrR, 0.82), wrR, 0.30, COLLAR_WHT, Mat.SmoothPlastic, 0, false, "MiloCuffR")

	-- Sculpted welcoming hand ("DriverWaveHand") welded to waveArm
	local waveHand = sbBall(driver, waveArm, CF(0.65, 0.92, -0.28), V(0.30, 0.28, 0.16), SKIN_TONE, Mat.SmoothPlastic, 0, false, "DriverWaveHand")
	-- Cute thumb + subtle raised fingers welded to DriverWaveHand
	sbCyl(driver, waveHand, CF(-0.14, 0.04, 0) * CFA(0, 0, math.rad(52)), 0.16, 0.08, SKIN_TONE, Mat.SmoothPlastic, 0, false, "MiloThumbR")
	for fi = -1, 1 do
		sbCyl(driver, waveHand, CF(fi * 0.08, 0.16, 0) * ROT_Y, 0.18, 0.07, SKIN_TONE, Mat.SmoothPlastic, 0, false, "MiloFingerR")
	end

	return model, chassis, seats, S1_SEAT_OFFSETS
end

--[[
  os_skybus_piers.lua
  Self-contained Luau module snippet for splicing directly into Heights/OrbitalStation.lua.

  Expected helpers/constants in scope above this snippet:
    V = Vector3.new, CF = CFrame.new, CFA = CFrame.Angles, C = Color3.fromHex, Mat = Enum.Material
    PAL (navy, slate, steel, bone, brass, cyan, amber, gold, emerald, crimson, glass)
    mkPart(parent, cf, size, hex, solid, mat, trans, name)
    mkNeon(parent, cf, size, hex, name)
    mkCyl(parent, cf, len, dia, hex, solid, mat, trans, name)
    mkSign(parent, cf, w, h, text, face, textColorHex, bgHex, fontSize)
    mkBanner(parent, cf, w, h, title, subtitle, accentHex, bothSides)
    mkPrompt(parent, objText, actText, distMax, holdDur)
    mkLight(parent, colorHex, brightness, range)
    cfLook(pos, target), vdist(a, b), vnorm(v, fallback), vlerp(a, b, t), vcross(a, b)
    notifyPlayer(pl, msg)

  Defines:
    Constants:
      S1_DEFAULT_CENTER, S1_ASTER_POS, S1_AETHERIA_POS
      S1_P0, S1_P1, S1_P2, S1_P3
      S1_CYCLE, S1_DOCK, S1_FLIGHT, S1_OPEN_START, S1_OPEN_END, S1_TICKET_PRICE
    Functions:
      getS1Route(center)
      evalSkybusCF(p0, p1, p2, p3, u, reverse)
      evalS1State(epoch, tNow, p0, p1, p2, p3)
      buildAetheriaSkybridge(parent, center)
      buildSkybusPier(parent, modelName, pierCenterCF, stopKey, stationTitle, destTitle, boardName, signal)
      setupSkybusSystem(stationRoot, center, signal, buildSkybusModel, SEAT_OFFSETS)
--]]

local Players = safeGetService("Players")

--------------------------------------------------------------------------------
-- 1. Shared Line S1 Constants & Kinematics (must match TransitView.lua!)
--------------------------------------------------------------------------------
local S1_DEFAULT_CENTER = V(2200.0, 2650.0, -3200.0)

local S1_ASTER_POS = V(118.0, 1599.65, -46.0)
local S1_AETHERIA_POS = V(S1_DEFAULT_CENTER.X + 14.5, S1_DEFAULT_CENTER.Y - 0.35, S1_DEFAULT_CENTER.Z + 136.0)

local S1_P0 = S1_ASTER_POS
local S1_P1 = V(152.0, 2060.0, -78.0)
local S1_P2 = V(S1_DEFAULT_CENTER.X + 55.0, S1_DEFAULT_CENTER.Y + 95.0, S1_DEFAULT_CENTER.Z + 350.0)
local S1_P3 = S1_AETHERIA_POS

local S1_CYCLE = 90
local S1_DOCK = 18
local S1_FLIGHT = 27
local S1_OPEN_START = 1.0
local S1_OPEN_END = 16.5
local S1_TICKET_PRICE = 15

local S1_ASTER_PIER_CF = CF(110.0, 1600.0, -46.0)

local function getS1Route(center)
	local c = center or S1_DEFAULT_CENTER
	local p0 = S1_ASTER_POS
	local p1 = V(152.0, 2060.0, -78.0)
	local p2 = V(c.X + 55.0, c.Y + 95.0, c.Z + 350.0)
	local p3 = V(c.X + 14.5, c.Y - 0.35, c.Z + 136.0)
	return p0, p1, p2, p3
end

local function s1GetServerNow()
	local ok, t = pcall(function()
		return workspace:GetServerTimeNow()
	end)
	if ok and type(t) == "number" then
		return t
	end
	return os.clock()
end

-- Cubic Bezier evaluation with smooth pitch-clamped flight orientation blended
-- back to level CF(pos) (yaw=0, pitch=0, roll=0) during the first/last 12%.
local function evalSkybusCF(p0, p1, p2, p3, u, reverse)
	local uc = math.clamp(u or 0, 0, 1)
	local s = reverse and (1 - uc) or uc
	local om = 1 - s

	local pos = p0 * (om * om * om)
		+ p1 * (3 * om * om * s)
		+ p2 * (3 * om * s * s)
		+ p3 * (s * s * s)

	local d = (p1 - p0) * (3 * om * om)
		+ (p2 - p1) * (6 * om * s)
		+ (p3 - p2) * (3 * s * s)

	local travelDir = reverse and -d or d
	local fwd = vnorm(travelDir, V(0, 0, reverse and 1 or -1))

	-- Clamp pitch gently to keep the luxury skybus level and avoid gimbal lock
	-- near the steep vertical climb from Aster to P1.
	local horiz = V(fwd.X, 0, fwd.Z)
	local fallbackHoriz = V(0, 0, reverse and 1 or -1)
	local hLen = math.sqrt(horiz.X * horiz.X + horiz.Z * horiz.Z)
	local hDir = (hLen > 1e-3) and V(horiz.X / hLen, 0, horiz.Z / hLen) or fallbackHoriz
	local pitch = math.clamp(math.asin(math.clamp(fwd.Y, -1, 1)), math.rad(-22), math.rad(22))
	local safeFwd = (hDir * math.cos(pitch)) + V(0, math.sin(pitch), 0)

	local dockCF = CF(pos)
	local flightCF = cfLook(pos, pos + safeFwd)

	local edge = math.clamp(math.min(uc, 1 - uc) / 0.12, 0, 1)
	local blend = edge * edge * (3 - 2 * edge)
	return dockCF:Lerp(flightCF, blend)
end

-- Returns phase metadata for any synchronized timestamp tNow.
-- [0,18) docked Aster, [18,45) outbound P0->P3, [45,63) docked Aetheria, [63,90) return P3->P0.
local function evalS1State(epoch, tNow, p0, p1, p2, p3)
	local raw = tNow - epoch
	local phase = ((raw % S1_CYCLE) + S1_CYCLE) % S1_CYCLE
	local outEnd = S1_DOCK + S1_FLIGHT
	local aethEnd = outEnd + S1_DOCK

	if phase < S1_DOCK then
		local sTime = phase
		return {
			phase = phase,
			mode = "dock",
			stopKey = "Aster",
			destKey = "Aetheria",
			sTime = sTime,
			doorsOpen = (sTime >= S1_OPEN_START and sTime <= S1_OPEN_END),
			timeLeft = math.max(0, S1_DOCK - sTime),
			cf = CF(p0),
		}
	elseif phase < outEnd then
		local fTime = phase - S1_DOCK
		local u = fTime / S1_FLIGHT
		return {
			phase = phase,
			mode = "flight",
			stopKey = nil,
			destKey = "Aetheria",
			sTime = fTime,
			doorsOpen = false,
			timeLeft = math.max(0, S1_FLIGHT - fTime),
			cf = evalSkybusCF(p0, p1, p2, p3, u, false),
		}
	elseif phase < aethEnd then
		local sTime = phase - outEnd
		return {
			phase = phase,
			mode = "dock",
			stopKey = "Aetheria",
			destKey = "Aster",
			sTime = sTime,
			doorsOpen = (sTime >= S1_OPEN_START and sTime <= S1_OPEN_END),
			timeLeft = math.max(0, S1_DOCK - sTime),
			cf = CF(p3),
		}
	else
		local fTime = phase - aethEnd
		local u = fTime / S1_FLIGHT
		return {
			phase = phase,
			mode = "flight",
			stopKey = nil,
			destKey = "Aster",
			sTime = fTime,
			doorsOpen = false,
			timeLeft = math.max(0, S1_FLIGHT - fTime),
			cf = evalSkybusCF(p0, p1, p2, p3, u, true),
		}
	end
end

--------------------------------------------------------------------------------
-- 2. Internal Architectural Helpers
--------------------------------------------------------------------------------
local function makeSurfaceText(parent, name, face, title, subtitle, accentHex, bgHex)
	local gui = Instance.new("SurfaceGui")
	gui.Name = name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(640, 160)
	gui.LightInfluence = 0.08
	gui.AlwaysOnTop = false
	gui.Parent = parent

	local bg = Instance.new("Frame")
	bg.Size = UDim2.new(1, 0, 1, 0)
	bg.BackgroundColor3 = C(bgHex or PAL.navy)
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, 0, 0, 10)
	bar.Position = UDim2.new(0, 0, 0, 0)
	bar.BackgroundColor3 = C(accentHex or PAL.cyan)
	bar.BorderSizePixel = 0
	bar.Parent = bg

	local bottomBar = Instance.new("Frame")
	bottomBar.Size = UDim2.new(1, 0, 0, 4)
	bottomBar.Position = UDim2.new(0, 0, 1, -4)
	bottomBar.BackgroundColor3 = C(PAL.brass)
	bottomBar.BorderSizePixel = 0
	bottomBar.Parent = bg

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "Title"
	titleLbl.Size = UDim2.new(1, -36, 0, 74)
	titleLbl.Position = UDim2.new(0, 18, 0, 22)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.Text = title or ""
	titleLbl.TextColor3 = C(PAL.bone)
	titleLbl.TextScaled = true
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.Parent = bg

	local subLbl = Instance.new("TextLabel")
	subLbl.Name = "Subtitle"
	subLbl.Size = UDim2.new(1, -36, 0, 48)
	subLbl.Position = UDim2.new(0, 18, 0, 96)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.GothamMedium
	subLbl.Text = subtitle or ""
	subLbl.TextColor3 = C(accentHex or PAL.cyan)
	subLbl.TextScaled = true
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.Parent = bg

	return gui, titleLbl, subLbl, bar
end

local function makeKioskChime(parent)
	local s = Instance.new("Sound")
	s.Name = "TicketChime"
	s.SoundId = "rbxasset://sounds/volume_slider.ogg"
	s.Volume = 0.45
	s.RollOffMaxDistance = 30
	s.Parent = parent
	return s
end

local function mkBench(parent, baseCF, name)
	local m = Instance.new("Model")
	m.Name = name or "WaitingBench"
	m.Parent = parent

	-- Slate structural legs & crossbeam
	mkPart(m, baseCF * CF(0, 0.72, -1.9), V(1.5, 1.44, 0.28), PAL.slate, true, Mat.Metal, 0, "LegN")
	mkPart(m, baseCF * CF(0, 0.72, 1.9), V(1.5, 1.44, 0.28), PAL.slate, true, Mat.Metal, 0, "LegS")
	mkPart(m, baseCF * CF(0, 1.24, 0), V(1.7, 0.24, 4.9), PAL.navy, true, Mat.Metal, 0, "SeatBase")

	-- Ivory upholstered seat & backrest
	mkPart(m, baseCF * CF(0.08, 1.50, 0), V(1.55, 0.30, 4.5), PAL.bone, true, Mat.Fabric, 0, "SeatCushion")
	mkPart(m, baseCF * CF(-0.62, 2.38, 0) * CFA(0, 0, math.rad(12)), V(0.32, 1.48, 4.45), PAL.bone, true, Mat.Fabric, 0, "BackCushion")
	mkPart(m, baseCF * CF(-0.78, 2.35, 0) * CFA(0, 0, math.rad(12)), V(0.14, 1.54, 4.65), PAL.slate, false, Mat.Metal, 0, "BackShell")

	-- Brushed brass armrests
	mkPart(m, baseCF * CF(0.05, 1.96, -2.32), V(1.45, 0.14, 0.18), PAL.brass, true, Mat.Metal, 0, "ArmN")
	mkPart(m, baseCF * CF(0.05, 1.96, 2.32), V(1.45, 0.14, 0.18), PAL.brass, true, Mat.Metal, 0, "ArmS")
	mkPart(m, baseCF * CF(0.05, 1.96, 0), V(1.38, 0.12, 0.16), PAL.brass, false, Mat.Metal, 0, "ArmMid")
	return m
end

local function mkSakuraPlanter(parent, baseCF, name)
	local m = Instance.new("Model")
	m.Name = name or "SakuraPlanter"
	m.Parent = parent

	-- Sculpted ivory & brass planter box
	mkPart(m, baseCF * CF(0, 0.85, 0), V(3.0, 1.7, 3.0), PAL.bone, true, Mat.SmoothPlastic, 0, "Box")
	mkPart(m, baseCF * CF(0, 0.18, 0), V(3.25, 0.36, 3.25), PAL.brass, true, Mat.Metal, 0, "Plinth")
	mkPart(m, baseCF * CF(0, 1.72, 0), V(3.2, 0.18, 3.2), PAL.brass, true, Mat.Metal, 0, "Rim")
	mkPart(m, baseCF * CF(0, 1.66, 0), V(2.6, 0.16, 2.6), "#3D2F27", false, Mat.Ground, 0, "Soil")

	-- Delicate branching sakura sapling
	mkCyl(m, baseCF * CF(0, 3.1, 0) * CFA(0, 0, math.pi / 2), 2.9, 0.44, "#5D453B", false, Mat.Wood, 0, "Trunk")
	mkCyl(m, baseCF * CF(0.45, 4.3, 0.3) * CFA(math.rad(-26), 0, math.rad(68)), 2.2, 0.24, "#6A4F43", false, Mat.Wood, 0, "BranchA")
	mkCyl(m, baseCF * CF(-0.4, 4.5, -0.35) * CFA(math.rad(22), 0, math.rad(-64)), 2.0, 0.22, "#6A4F43", false, Mat.Wood, 0, "BranchB")

	-- Soft layered pink blossom clouds (pastel SmoothPlastic so bloom never blows out white)
	local blooms = {
		{ CF(0.0, 5.4, 0.0), V(2.7, 1.8, 2.6), "eb9eba" },
		{ CF(1.0, 5.0, 0.7), V(2.1, 1.45, 2.1), "f2b6cc" },
		{ CF(-0.95, 5.2, -0.65), V(2.0, 1.4, 2.0), "dc7e9e" },
		{ CF(-0.2, 6.2, 0.35), V(1.85, 1.25, 1.85), "f5bfd3" },
		{ CF(0.55, 5.7, -0.75), V(1.5, 1.1, 1.6), "e594b1" },
	}
	for i, b in ipairs(blooms) do
		local p = mkPart(m, baseCF * b[1], b[2], b[3], false, Mat.SmoothPlastic, 0, "Blossom_" .. i)
		p.Shape = Enum.PartType.Ball
	end
	mkPart(m, baseCF * CF(0, 1.83, 0), V(2.7, 0.05, 2.7), "e9adc4", false, Mat.SmoothPlastic, 0, "AccentTrim")
	return m
end

local function mkOrbitalPlanter(parent, baseCF, name)
	local m = Instance.new("Model")
	m.Name = name or "OrbitalPlanter"
	m.Parent = parent

	mkPart(m, baseCF * CF(0, 0.85, 0), V(2.9, 1.7, 2.9), PAL.navy, true, Mat.Metal, 0, "Pedestal")
	mkPart(m, baseCF * CF(0, 0.18, 0), V(3.15, 0.36, 3.15), PAL.brass, true, Mat.Metal, 0, "Plinth")
	mkPart(m, baseCF * CF(0, 1.72, 0), V(3.1, 0.18, 3.1), PAL.brass, true, Mat.Metal, 0, "Rim")
	mkNeon(m, baseCF * CF(0, 1.83, 0), V(2.55, 0.06, 2.55), PAL.cyan, "HydroGlow")

	-- Tinted glass terrarium dome & verdant flora cluster
	local dome = mkPart(m, baseCF * CF(0, 3.05, 0), V(2.5, 2.5, 2.5), PAL.glass, false, Mat.Glass, 0.56, "GlassDome")
	dome.Shape = Enum.PartType.Ball
	local bush1 = mkPart(m, baseCF * CF(0, 2.6, 0), V(1.7, 1.25, 1.7), PAL.emerald, false, Mat.Grass, 0, "FloraA")
	bush1.Shape = Enum.PartType.Ball
	local bush2 = mkPart(m, baseCF * CF(0.45, 2.95, -0.35), V(1.1, 0.9, 1.1), "#6CE8BE", false, Mat.Grass, 0, "FloraB")
	bush2.Shape = Enum.PartType.Ball
	local spire = mkPart(m, baseCF * CF(-0.25, 3.25, 0.25), V(0.55, 1.5, 0.55), "#2F9E78", false, Mat.Grass, 0, "FloraC")
	spire.Shape = Enum.PartType.Ball
	return m
end

local function mkGlassPanel(parent, cf, size, name, solid)
	local p = mkPart(parent, cf, size, PAL.glass, solid ~= false, Mat.Glass, 0.58, name or "GlassPanel")
	return p
end

local function mkRailingSegment(parent, cfStart, cfEnd, height, name)
	local a = cfStart.Position
	local b = cfEnd.Position
	local mid = vlerp(a, b, 0.5)
	local len = vdist(a, b)
	if len < 0.2 then return end
	local h = height or 4.0
	local dir = vnorm(b - a, V(1, 0, 0))
	local segCF = cfLook(mid, mid + dir)

	-- Slim glass panel + brass handrail + bottom shoe channel
	mkGlassPanel(parent, segCF * CF(0, h * 0.5, 0), V(0.18, h - 0.35, len - 0.1), (name or "Rail") .. "_Glass", true)
	mkPart(parent, segCF * CF(0, h, 0), V(0.32, 0.16, len + 0.12), PAL.brass, true, Mat.Metal, 0, (name or "Rail") .. "_Top")
	mkPart(parent, segCF * CF(0, 0.16, 0), V(0.34, 0.32, len + 0.12), PAL.slate, true, Mat.Metal, 0, (name or "Rail") .. "_Base")
	-- End posts
	mkPart(parent, CF(a + V(0, h * 0.5, 0)), V(0.28, h, 0.28), PAL.steel, true, Mat.Metal, 0, (name or "Rail") .. "_PostA")
	mkPart(parent, CF(b + V(0, h * 0.5, 0)), V(0.28, h, 0.28), PAL.steel, true, Mat.Metal, 0, (name or "Rail") .. "_PostB")
end

--------------------------------------------------------------------------------
-- 3. Panoramic Enclosed Glass Skybridge (Aetheria Concourse -> Aetheria Pier)
--------------------------------------------------------------------------------
local function buildAetheriaSkybridge(parent, center)
	local c = center or S1_DEFAULT_CENTER
	local m = Instance.new("Model")
	m.Name = "AetheriaSkybridge"
	m.Parent = parent

	local yDeck = c.Y
	local zPortal = c.Z + 66.0   -- Concourse South Portal (X in [c.X-8, c.X+8])
	local zVestEnd = c.Z + 80.0  -- Transition vestibule ends -> straight bridge begins
	local zPierN = c.Z + 116.0   -- North edge of Aetheria Pier (deck X in [c.X-10, c.X+6.5])

	-- Bridge main span aligns cleanly with the WEST waiting lobby of Aetheria Pier
	-- (pier local X in [-16.0, -6.6] -> world X in [c.X - 9.5, c.X - 0.1]) so arriving
	-- passengers never bypass the ticket gate at pier local X = -6.0 (world c.X + 0.5)!
	local bxMin = c.X - 9.5
	local bxMax = c.X - 0.1
	local bxMid = (bxMin + bxMax) * 0.5
	local bWidth = bxMax - bxMin -- 9.4 studs wide
	local bLen = zPierN - zVestEnd -- 36 studs long
	local zBMid = (zVestEnd + zPierN) * 0.5

	-- A. North Glass Vestibule (Z = c.Z+66 .. c.Z+80, matching full 16-stud South Portal)
	local vLen = zVestEnd - zPortal
	local vMidZ = (zPortal + zVestEnd) * 0.5
	mkPart(m, CF(c.X - 0.75, yDeck - 0.7, vMidZ), V(17.5, 1.4, vLen + 0.6), PAL.bone, true, Mat.SmoothPlastic, 0, "VestFloor")
	mkPart(m, CF(c.X - 0.75, yDeck - 1.55, vMidZ), V(16.6, 0.5, vLen), PAL.slate, false, Mat.Metal, 0, "VestUnder")
	-- Vestibule ceiling & brass rim
	mkPart(m, CF(c.X - 0.75, yDeck + 11.4, vMidZ), V(17.8, 0.55, vLen + 0.6), PAL.bone, true, Mat.SmoothPlastic, 0, "VestRoof")
	mkPart(m, CF(c.X - 0.75, yDeck + 11.0, vMidZ), V(16.8, 0.3, vLen), PAL.glass, false, Mat.Glass, 0.54, "VestSkylight")
	mkNeon(m, CF(c.X - 4.8, yDeck + 0.03, vMidZ), V(0.22, 0.05, vLen), PAL.cyan, "VestGuide")
	mkNeon(m, CF(c.X - 0.75, yDeck + 10.95, vMidZ), V(10.0, 0.14, 0.25), "#FFF2D6", "VestLight")

	-- Vestibule West wall (steps out smoothly from portal edge c.X-8 to bridge edge c.X-9.5)
	mkGlassPanel(m, CF(c.X - 9.5, yDeck + 5.6, vMidZ), V(0.32, 10.8, vLen + 0.4), "VestWestGlass", true)
	mkPart(m, CF(c.X - 8.75, yDeck + 5.6, zPortal), V(1.8, 11.2, 0.45), PAL.slate, true, Mat.Metal, 0, "VestWestReturn")

	-- Vestibule East angled glass wall funneling X = c.X+8.0 (at portal) -> c.X-0.1 (at bridge start)
	local eA = V(c.X + 8.0, yDeck, zPortal)
	local eB = V(bxMax, yDeck, zVestEnd)
	local eMid = vlerp(eA, eB, 0.5)
	local eLen = vdist(eA, eB)
	local eCF = cfLook(eMid, eMid + vnorm(eB - eA, V(0, 0, 1)))
	mkGlassPanel(m, eCF * CF(0, 5.6, 0), V(0.32, 10.8, eLen + 0.4), "VestEastFunnelGlass", true)
	mkPart(m, eCF * CF(0, 0.65, 0), V(0.55, 1.3, eLen + 0.4), PAL.navy, true, Mat.Metal, 0, "VestEastCurb")
	mkPart(m, eCF * CF(0, 10.9, 0), V(0.55, 0.5, eLen + 0.4), PAL.brass, false, Mat.Metal, 0, "VestEastBeam")

	-- Overhead portal sign inside the vestibule guiding travelers
	mkBanner(m, CF(c.X - 0.5, yDeck + 9.2, zPortal + 1.5), 11.0, 2.1, "LINE S1 SKYBUS PIER", "BOARDING SOUTH  •  TICKET 15 SC", PAL.cyan, true)

	-- B. Straight Panoramic Enclosed Glass Skybridge (Z = c.Z+80 .. c.Z+116)
	mkPart(m, CF(bxMid, yDeck - 0.7, zBMid), V(bWidth + 0.6, 1.4, bLen + 0.8), PAL.bone, true, Mat.SmoothPlastic, 0, "BridgeDeck")
	mkPart(m, CF(bxMid, yDeck - 1.7, zBMid), V(bWidth - 0.8, 0.9, bLen), PAL.slate, false, Mat.Metal, 0, "BridgeKeel")
	mkPart(m, CF(bxMin - 0.15, yDeck - 0.15, zBMid), V(0.45, 0.55, bLen + 0.4), PAL.brass, false, Mat.Metal, 0, "DeckEdgeW")
	mkPart(m, CF(bxMax + 0.15, yDeck - 0.15, zBMid), V(0.45, 0.55, bLen + 0.4), PAL.brass, false, Mat.Metal, 0, "DeckEdgeE")

	-- Recessed floor guide strips
	mkNeon(m, CF(bxMid - 3.6, yDeck + 0.03, zBMid), V(0.18, 0.05, bLen), PAL.cyan, "FloorGuideW")
	mkNeon(m, CF(bxMid + 3.6, yDeck + 0.03, zBMid), V(0.18, 0.05, bLen), PAL.cyan, "FloorGuideE")

	-- Full panoramic side glass walls (walk-through safe, zero fall risk)
	mkGlassPanel(m, CF(bxMin, yDeck + 5.3, zBMid), V(0.28, 10.2, bLen + 0.4), "BridgeGlassW", true)
	mkGlassPanel(m, CF(bxMax, yDeck + 5.3, zBMid), V(0.28, 10.2, bLen + 0.4), "BridgeGlassE", true)
	mkPart(m, CF(bxMin, yDeck + 0.55, zBMid), V(0.55, 1.1, bLen + 0.4), PAL.navy, true, Mat.Metal, 0, "CurbW")
	mkPart(m, CF(bxMax, yDeck + 0.55, zBMid), V(0.55, 1.1, bLen + 0.4), PAL.navy, true, Mat.Metal, 0, "CurbE")
	mkPart(m, CF(bxMin, yDeck + 3.5, zBMid), V(0.36, 0.14, bLen), PAL.brass, false, Mat.Metal, 0, "HandrailW")
	mkPart(m, CF(bxMax, yDeck + 3.5, zBMid), V(0.36, 0.14, bLen), PAL.brass, false, Mat.Metal, 0, "HandrailE")

	-- Tinted glass barrel/flat skylight roof & brushed brass spine
	mkPart(m, CF(bxMid, yDeck + 10.8, zBMid), V(bWidth + 0.4, 0.25, bLen + 0.4), PAL.glass, false, Mat.Glass, 0.50, "RoofGlass")
	mkPart(m, CF(bxMid, yDeck + 11.05, zBMid), V(0.75, 0.55, bLen + 0.8), PAL.brass, false, Mat.Metal, 0, "RoofSpine")

	-- 5 Architectural structural ribs along the skybridge
	for i = 0, 4 do
		local rz = zVestEnd + i * (bLen / 4)
		mkPart(m, CF(bxMin - 0.1, yDeck + 5.4, rz), V(0.65, 11.0, 0.72), PAL.slate, false, Mat.Metal, 0, "RibW_" .. i)
		mkPart(m, CF(bxMax + 0.1, yDeck + 5.4, rz), V(0.65, 11.0, 0.72), PAL.slate, false, Mat.Metal, 0, "RibE_" .. i)
		mkPart(m, CF(bxMid, yDeck + 10.9, rz), V(bWidth + 1.0, 0.65, 0.72), PAL.slate, false, Mat.Metal, 0, "RibTop_" .. i)
		mkNeon(m, CF(bxMid, yDeck + 10.52, rz), V(bWidth - 1.2, 0.1, 0.18), "#FFF2D6", "RibLED_" .. i)
		if i == 1 or i == 3 then
			local lamp = mkPart(m, CF(bxMid, yDeck + 10.4, rz), V(0.6, 0.12, 0.6), "#FFF2D6", false, Mat.Neon, 0, "BridgeLamp_" .. i)
			mkLight(lamp, "#FFF0D0", 0.65, 28)
		end
	end

	return m
end

--------------------------------------------------------------------------------
-- 4. Luxury Skybus Pier Builder (Aster Sakura Pier & Aetheria Pier)
--------------------------------------------------------------------------------
local function buildSkybusPier(parent, modelName, pierCenterCF, stopKey, stationTitle, destTitle, boardName, signal)
	local isAster = (stopKey == "Aster")
	local destKey = isAster and "Aetheria" or "Aster"
	local gateNum = isAster and "1" or "2"

	local m = Instance.new("Model")
	m.Name = modelName
	m.Parent = parent
	m:SetAttribute("StopKey", stopKey)

	-- Deck spans X in [-16.5, 0.0] (width 16.5), Z in [-20.0, +20.0] (length 40.0), top flush at Y = 0.0
	mkPart(m, pierCenterCF * CF(-8.25, -0.8, 0), V(16.5, 1.6, 40.0), PAL.bone, true, Mat.SmoothPlastic, 0, "PierDeck")
	mkPart(m, pierCenterCF * CF(-8.25, -1.7, 0), V(15.6, 0.35, 39.2), PAL.slate, false, Mat.Metal, 0, "DeckSubplate")

	-- Subtle dark slate concourse inlay strips for crisp Meridian transit zoning
	mkPart(m, pierCenterCF * CF(-3.0, -0.01, 0), V(5.4, 0.06, 39.2), PAL.navy, false, Mat.Concrete, 0, "BoardingZoneInlay")
	mkPart(m, pierCenterCF * CF(-11.2, -0.01, 0), V(9.8, 0.06, 39.2), "#E8E4DA", false, Mat.Marble, 0, "LobbyInlay")

	-- Chamfered brushed brass edge lips & recessed cyan safety curb line along X = -0.35
	mkPart(m, pierCenterCF * CF(0.02, -0.35, 0), V(0.45, 0.9, 40.2), PAL.brass, true, Mat.Metal, 0, "CurbBrassE")
	mkPart(m, pierCenterCF * CF(-16.52, -0.35, 0), V(0.45, 0.9, 40.2), PAL.brass, true, Mat.Metal, 0, "CurbBrassW")
	mkPart(m, pierCenterCF * CF(-8.25, -0.35, -20.05), V(16.9, 0.9, 0.45), PAL.brass, true, Mat.Metal, 0, "CurbBrassN")
	mkPart(m, pierCenterCF * CF(-8.25, -0.35, 20.05), V(16.9, 0.9, 0.45), PAL.brass, true, Mat.Metal, 0, "CurbBrassS")
	mkNeon(m, pierCenterCF * CF(-0.35, 0.03, 0), V(0.24, 0.06, 39.6), PAL.cyan, "SafetyCurbLine")

	-- On Aster, add a flush brass threshold bridge meeting SkybusSakuraGateway (X = 93, Z = -55..-37)
	if isAster then
		mkPart(m, pierCenterCF * CF(-16.8, -0.14, 0), V(0.75, 0.28, 18.2), PAL.brass, true, Mat.Metal, 0, "GatewayThreshold")
		mkNeon(m, pierCenterCF * CF(-16.5, 0.03, 0), V(0.18, 0.05, 17.6), PAL.cyan, "GatewayGlow")
	end

	-- Under-deck structural keel truss & glowing hover/support pylons
	mkPart(m, pierCenterCF * CF(-8.25, -2.55, 0), V(2.4, 1.5, 37.6), PAL.slate, false, Mat.Metal, 0, "KeelSpine")
	mkPart(m, pierCenterCF * CF(-8.25, -3.35, 0), V(1.6, 0.25, 36.8), PAL.brass, false, Mat.Metal, 0, "KeelTrim")
	for _, kz in ipairs({ -14.0, -4.6, 4.6, 14.0 }) do
		mkPart(m, pierCenterCF * CF(-8.25, -2.2, kz) * CFA(0, 0, math.rad(3)), V(14.8, 0.75, 0.85), PAL.steel, false, Mat.Metal, 0, "CrossKeel_" .. tostring(kz))
	end
	for i, pz in ipairs({ -11.5, 11.5 }) do
		mkCyl(m, pierCenterCF * CF(-8.25, -5.0, pz) * CFA(0, 0, math.pi / 2), 4.2, 2.2, PAL.navy, false, Mat.Metal, 0, "HoverPylon_" .. i)
		mkCyl(m, pierCenterCF * CF(-8.25, -6.9, pz) * CFA(0, 0, math.pi / 2), 0.55, 2.9, PAL.brass, false, Mat.Metal, 0, "HoverRing_" .. i)
		local glow = mkCyl(m, pierCenterCF * CF(-8.25, -7.25, pz) * CFA(0, 0, math.pi / 2), 0.24, 2.1, PAL.cyan, false, Mat.Neon, 0, "HoverEmitter_" .. i)
		mkLight(glow, PAL.cyan, 1.2, 26)
	end

	-- 6 Curved / Angled Arch Canopy Ribs (Z = -17.5 .. +17.5) + Tinted Glass Roof
	local ribZs = { -17.5, -10.5, -3.5, 3.5, 10.5, 17.5 }
	for i, rz in ipairs(ribZs) do
		local baseX = -15.9
		-- On Aster, keep the west gateway mouth clear of vertical columns at Z in [-9, +9]
		-- by anchoring the middle ribs cleanly slightly inside/high on the portal fascia.
		local lowerLeg = (not isAster) or (math.abs(rz) > 9.0)
		if lowerLeg then
			mkPart(m, pierCenterCF * CF(baseX, 5.6, rz), V(0.75, 11.2, 0.78), PAL.slate, true, Mat.Metal, 0, "RibCol_" .. i)
			mkPart(m, pierCenterCF * CF(baseX, 0.45, rz), V(1.05, 0.9, 1.08), PAL.brass, true, Mat.Metal, 0, "RibBase_" .. i)
		else
			-- Cantilevered knee bracket mounted above gateway clearance (Y >= 9.6)
			mkPart(m, pierCenterCF * CF(baseX + 0.15, 10.6, rz), V(0.9, 2.2, 0.78), PAL.slate, false, Mat.Metal, 0, "RibStub_" .. i)
		end
		-- Angled arch knee + cantilevered roof arm hovering cleanly above Skybus doors
		mkPart(m, pierCenterCF * CF(-13.4, 12.15, rz) * CFA(0, 0, math.rad(-18)), V(5.9, 0.65, 0.76), PAL.slate, false, Mat.Metal, 0, "RibArch_" .. i)
		mkPart(m, pierCenterCF * CF(-5.6, 13.05, rz) * CFA(0, 0, math.rad(1.5)), V(11.4, 0.65, 0.76), PAL.slate, false, Mat.Metal, 0, "RibArm_" .. i)
		mkNeon(m, pierCenterCF * CF(-5.6, 12.68, rz), V(9.4, 0.10, 0.16), "#FFF2D6", "RibLED_" .. i)
	end

	-- Brushed brass longitudinal canopy spine & fascia beam + warm LEDs
	mkPart(m, pierCenterCF * CF(-8.5, 13.32, 0), V(1.1, 0.68, 37.8), PAL.brass, false, Mat.Metal, 0, "CanopySpine")
	mkPart(m, pierCenterCF * CF(-0.15, 13.18, 0), V(0.45, 0.52, 37.8), PAL.brass, false, Mat.Metal, 0, "CanopyFasciaE")
	mkPart(m, pierCenterCF * CF(-16.1, 11.2, 0), V(0.55, 0.55, 37.8), PAL.brass, false, Mat.Metal, 0, "CanopyFasciaW")
	mkNeon(m, pierCenterCF * CF(-8.5, 12.92, 0), V(0.32, 0.08, 35.6), "#FFF2D6", "SpineLED")

	-- Tinted panoramic glass roof panels spanning between ribs
	for i = 1, #ribZs - 1 do
		local zMid = (ribZs[i] + ribZs[i + 1]) * 0.5
		local zSpan = (ribZs[i + 1] - ribZs[i]) - 0.55
		mkPart(m, pierCenterCF * CF(-5.7, 13.15, zMid) * CFA(0, 0, math.rad(1.5)), V(11.1, 0.18, zSpan), PAL.glass, false, Mat.Glass, 0.54, "RoofGlassE_" .. i)
		mkPart(m, pierCenterCF * CF(-13.5, 12.32, zMid) * CFA(0, 0, math.rad(-18)), V(5.6, 0.18, zSpan), PAL.glass, false, Mat.Glass, 0.54, "RoofGlassW_" .. i)
	end

	-- Soft canopy PointLights (warm luxury ambiance)
	for i, lz in ipairs({ -9.5, 9.5 }) do
		local lightNode = mkPart(m, pierCenterCF * CF(-7.5, 12.6, lz), V(0.5, 0.12, 0.5), "#FFF2D6", false, Mat.Neon, 0, "CanopyLight_" .. i)
		mkLight(lightNode, "#FFF0D0", 0.85, 34)
	end
	local curbLight = mkPart(m, pierCenterCF * CF(-1.2, 12.6, 0), V(0.45, 0.12, 0.45), PAL.cyan, false, Mat.Neon, 0, "CurbLight")
	mkLight(curbLight, PAL.cyan, 0.65, 24)

	-- Glass Perimeter Safety Railings
	-- East boarding edge (X = -0.25): leave clean 12.4-stud boarding gap Z in [-6.2, +6.2]
	mkRailingSegment(m, pierCenterCF * CF(-0.25, 0, -19.8), pierCenterCF * CF(-0.25, 0, -6.2), 4.2, "RailEastN")
	mkRailingSegment(m, pierCenterCF * CF(-0.25, 0, 6.2), pierCenterCF * CF(-0.25, 0, 19.8), 4.2, "RailEastS")
	-- South edge (Z = +19.8): full length on both piers
	mkRailingSegment(m, pierCenterCF * CF(-16.3, 0, 19.8), pierCenterCF * CF(-0.25, 0, 19.8), 4.2, "RailSouth")

	if isAster then
		-- Aster North edge (Z = -19.8): full length
		mkRailingSegment(m, pierCenterCF * CF(-16.3, 0, -19.8), pierCenterCF * CF(-0.25, 0, -19.8), 4.2, "RailNorth")
		-- Aster West edge (X = -16.3): leave wide 18-stud open gateway Z in [-9, +9]
		mkRailingSegment(m, pierCenterCF * CF(-16.3, 0, -19.8), pierCenterCF * CF(-16.3, 0, -9.0), 4.2, "RailWestN")
		mkRailingSegment(m, pierCenterCF * CF(-16.3, 0, 9.0), pierCenterCF * CF(-16.3, 0, 19.8), 4.2, "RailWestS")
		-- Overhead welcome banner facing arriving plaza players (-X)
		mkBanner(m, pierCenterCF * CF(-16.0, 9.8, 0) * CFA(0, math.pi / 2, 0), 12.0, 2.2, stationTitle, "LINE S1  •  TO " .. destTitle, PAL.cyan, true)
	else
		-- Aetheria West edge (X = -16.3): full length
		mkRailingSegment(m, pierCenterCF * CF(-16.3, 0, -19.8), pierCenterCF * CF(-16.3, 0, 19.8), 4.2, "RailWest")
		-- Aetheria North edge (Z = -19.8): open X in [-16.0, -6.6] to receive AetheriaSkybridge!
		-- Keep boarding-zone side X in [-6.6, -0.25] fenced so nobody bypasses the ticket gate.
		mkRailingSegment(m, pierCenterCF * CF(-6.6, 0, -19.8), pierCenterCF * CF(-0.25, 0, -19.8), 4.2, "RailNorthEast")
		-- Overhead welcome banner facing arriving skybridge players (-Z)
		mkBanner(m, pierCenterCF * CF(-11.3, 9.6, -19.2), 9.0, 2.0, stationTitle, "LINE S1  •  TO " .. destTitle, PAL.cyan, true)
	end

	-- Movable glowing safety curb barriers across boarding gap (Z in [-6.0, +6.0])
	local platformGate = Instance.new("Model")
	platformGate.Name = "S1PlatformGate_" .. gateNum
	platformGate:SetAttribute("Stop", stopKey)
	platformGate.Parent = m

	local gateNorthClosedCF = pierCenterCF * CF(-0.45, 2.15, -3.0)
	local gateSouthClosedCF = pierCenterCF * CF(-0.45, 2.15, 3.0)
	local gateNorthOpenCF = pierCenterCF * CF(-0.45, 2.15, -9.2)
	local gateSouthOpenCF = pierCenterCF * CF(-0.45, 2.15, 9.2)

	local gateLeafN = mkPart(platformGate, gateNorthClosedCF, V(0.24, 3.8, 5.9), PAL.glass, true, Mat.Glass, 0.35, "LeafNorth")
	gateLeafN:SetAttribute("Stop", stopKey)
	local gateLeafS = mkPart(platformGate, gateSouthClosedCF, V(0.24, 3.8, 5.9), PAL.glass, true, Mat.Glass, 0.35, "LeafSouth")
	gateLeafS:SetAttribute("Stop", stopKey)
	local gateBarN = mkNeon(gateLeafN, gateNorthClosedCF * CF(0, 1.85, 0), V(0.32, 0.14, 5.7), PAL.amber, "StatusBarN")
	local gateBarS = mkNeon(gateLeafS, gateSouthClosedCF * CF(0, 1.85, 0), V(0.32, 0.14, 5.7), PAL.amber, "StatusBarS")

	-- Full-length static boarding floor, ramp & invisible cabin guard walls (flush with Skybus cabin at pierY!)
	local stopFloor = mkPart(m, pierCenterCF * CF(8.0, -0.18, 0), V(11.4, 0.5, 29.0), PAL.slate, false, Mat.Metal, 1.0, stopKey .. "StopFloor")
	stopFloor:SetAttribute("Stop", stopKey)
	local stopRamp = mkPart(m, pierCenterCF * CF(1.0, -0.14, 0), V(2.8, 0.35, 10.6), PAL.brass, false, Mat.DiamondPlate, 1.0, stopKey .. "StopRamp")
	stopRamp:SetAttribute("Stop", stopKey)
	local wallN = mkPart(m, pierCenterCF * CF(8.0, 3.6, -14.5), V(11.4, 7.6, 0.5), PAL.slate, false, Mat.Metal, 1.0, stopKey .. "StopWallN")
	local wallS = mkPart(m, pierCenterCF * CF(8.0, 3.6, 14.5), V(11.4, 7.6, 0.5), PAL.slate, false, Mat.Metal, 1.0, stopKey .. "StopWallS")
	local wallE = mkPart(m, pierCenterCF * CF(13.7, 3.6, 0), V(0.5, 7.6, 29.0), PAL.slate, false, Mat.Metal, 1.0, stopKey .. "StopWallE")
	local stopWalls = { wallN, wallS, wallE }

	-- Ticket Gate Scanner Pylons, Glass Side Wings, and Invisible TicketGateWall (X = -6.0)
	local wingNHeight = 7.4
	mkGlassPanel(m, pierCenterCF * CF(-6.0, wingNHeight * 0.5, -12.7), V(0.22, wingNHeight, 13.8), "GateWingN", true)
	mkPart(m, pierCenterCF * CF(-6.0, wingNHeight, -12.7), V(0.42, 0.24, 13.9), PAL.brass, true, Mat.Metal, 0, "GateWingNTop")
	mkPart(m, pierCenterCF * CF(-6.0, 0.35, -12.7), V(0.42, 0.7, 13.9), PAL.navy, true, Mat.Metal, 0, "GateWingNBase")

	mkGlassPanel(m, pierCenterCF * CF(-6.0, wingNHeight * 0.5, 12.7), V(0.22, wingNHeight, 13.8), "GateWingS", true)
	mkPart(m, pierCenterCF * CF(-6.0, wingNHeight, 12.7), V(0.42, 0.24, 13.9), PAL.brass, true, Mat.Metal, 0, "GateWingSTop")
	mkPart(m, pierCenterCF * CF(-6.0, 0.35, 12.7), V(0.42, 0.7, 13.9), PAL.navy, true, Mat.Metal, 0, "GateWingSBase")

	for _, gz in ipairs({ -5.5, 5.5 }) do
		local tag = (gz < 0) and "N" or "S"
		mkPart(m, pierCenterCF * CF(-6.0, 2.35, gz), V(1.35, 4.7, 0.78), PAL.navy, true, Mat.Metal, 0, "ScannerPylon" .. tag)
		mkPart(m, pierCenterCF * CF(-6.0, 4.78, gz), V(1.48, 0.18, 0.9), PAL.brass, true, Mat.Metal, 0, "ScannerCap" .. tag)
		mkPart(m, pierCenterCF * CF(-6.0, 0.25, gz), V(1.5, 0.5, 0.92), PAL.brass, true, Mat.Metal, 0, "ScannerBase" .. tag)
		mkNeon(m, pierCenterCF * CF(-6.70, 2.9, gz), V(0.08, 2.4, 0.32), PAL.cyan, "ScannerStrip" .. tag)
		mkNeon(m, pierCenterCF * CF(-5.30, 2.9, gz), V(0.08, 2.4, 0.32), PAL.emerald, "ScannerExitStrip" .. tag)
		-- Slim brass support rod connecting scanner pylon up to departure board
		mkCyl(m, pierCenterCF * CF(-6.0, 6.4, gz) * CFA(0, 0, math.pi / 2), 3.2, 0.24, PAL.brass, false, Mat.Metal, 0, "BoardStrut" .. tag)
	end

	-- Invisible solid ticket barrier blocking non-ticket holders (client toggles locally for ticket holders & exits)
	local ticketWall = mkPart(m, pierCenterCF * CF(-6.0, 4.0, 0), V(0.6, 8.0, 11.0), PAL.cyan, true, Mat.ForceField, 1.0, "TicketGateWall")
	ticketWall.CanTouch = true
	ticketWall:SetAttribute("S1TicketGate", true)
	ticketWall:SetAttribute("GateStop", stopKey)

	local bumpDebounce = setmetatable({}, { __mode = "k" })
	if ticketWall.Touched then
		ticketWall.Touched:Connect(function(hit)
			local char = hit and hit.Parent
			if not char or not Players then return end
			local pl = Players:GetPlayerFromCharacter(char)
			if not pl then return end
			if pl:GetAttribute("ShuttleTicket") == true then return end
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if hrp and pierCenterCF:PointToObjectSpace(hrp.Position).X > -5.5 then return end
			local now = os.clock()
			if bumpDebounce[pl] and (now - bumpDebounce[pl]) < 4.0 then return end
			bumpDebounce[pl] = now
			notifyPlayer(pl, ("Line S1 ticket costs %d Space Credits. Press [F] at the gate or kiosk!"):format(S1_TICKET_PRICE))
		end)
	end

	-- Departure Board (S1Board_1 / S1Board_2) suspended cleanly above the ticket gate
	local boardPart = mkPart(m, pierCenterCF * CF(-6.0, 9.4, 0), V(0.4, 3.2, 12.8), PAL.navy, false, Mat.Metal, 0, boardName)
	boardPart:SetAttribute("Stop", stopKey)
	mkPart(m, pierCenterCF * CF(-6.0, 11.12, 0), V(0.62, 0.24, 13.1), PAL.brass, false, Mat.Metal, 0, boardName .. "_TopFrame")
	mkPart(m, pierCenterCF * CF(-6.0, 7.68, 0), V(0.62, 0.24, 13.1), PAL.brass, false, Mat.Metal, 0, boardName .. "_BotFrame")
	mkCyl(m, pierCenterCF * CF(-6.0, 12.1, -4.6) * CFA(0, 0, math.pi / 2), 2.1, 0.22, PAL.brass, false, Mat.Metal, 0, boardName .. "_HangerN")
	mkCyl(m, pierCenterCF * CF(-6.0, 12.1, 4.6) * CFA(0, 0, math.pi / 2), 2.1, 0.22, PAL.brass, false, Mat.Metal, 0, boardName .. "_HangerS")

	-- Crisp fallback SurfaceGui directly on Left (-X) face (TransitView may attach its own SurfaceGui)
	local _, boardTitleLbl, boardSubLbl, boardBar = makeSurfaceText(
		boardPart,
		"S1BoardFallback",
		Enum.NormalId.Left,
		"LINE S1  •  " .. destTitle,
		"SYNCING SCHEDULE...",
		PAL.cyan,
		PAL.navy
	)
	-- Exit sign facing +X for disembarking passengers
	mkSign(m, pierCenterCF * CF(-5.76, 9.4, 0), 10.6, 2.2, "EXIT TO " .. stationTitle, Enum.NormalId.Right, PAL.bone, PAL.navy, 36)
	-- Subtle platform header strip above the board (zero overlap with S1Board)
	mkSign(m, pierCenterCF * CF(-6.25, 11.65, 0), 9.6, 0.72, "DEPARTURES  •  PLATFORM " .. gateNum, Enum.NormalId.Left, PAL.gold, PAL.slate, 24)

	-- Sleek Ticket Booth & Kiosk on the South approach side (X = -12.5, Z = +12.5)
	local kioskModel = Instance.new("Model")
	kioskModel.Name = "S1TicketKiosk_" .. stopKey
	kioskModel.Parent = m

	local kioskOrigin = (pierCenterCF * CF(-12.5, 0, 12.5)).Position
	local kioskTarget = isAster and (pierCenterCF * CF(-11.0, 0, 1.0)).Position or (pierCenterCF * CF(-11.2, 0, -10.0)).Position
	local kioskCF = cfLook(kioskOrigin, kioskTarget)

	mkPart(kioskModel, kioskCF * CF(0, 0.25, 0), V(4.8, 0.5, 3.6), PAL.brass, true, Mat.Metal, 0, "BasePlinth")
	mkPart(kioskModel, kioskCF * CF(0, 2.2, 0), V(4.4, 3.4, 3.0), PAL.bone, true, Mat.SmoothPlastic, 0, "Body")
	mkPart(kioskModel, kioskCF * CF(0, 4.1, 0), V(4.65, 0.45, 3.3), PAL.navy, true, Mat.Metal, 0, "HeaderBand")
	mkPart(kioskModel, kioskCF * CF(0, 7.65, -0.35), V(5.4, 0.36, 4.5), PAL.brass, false, Mat.Metal, 0, "Canopy")
	mkPart(kioskModel, kioskCF * CF(-2.0, 5.9, 1.1), V(0.32, 3.5, 0.32), PAL.slate, false, Mat.Metal, 0, "PostL")
	mkPart(kioskModel, kioskCF * CF(2.0, 5.9, 1.1), V(0.32, 3.5, 0.32), PAL.slate, false, Mat.Metal, 0, "PostR")

	local screenPart = mkPart(kioskModel, kioskCF * CF(0, 4.95, -1.52) * CFA(math.rad(-10), 0, 0), V(4.0, 1.55, 0.2), PAL.navy, false, Mat.Metal, 0, "TicketScreen")
	makeSurfaceText(screenPart, "TicketScreenGui", Enum.NormalId.Front, ("LINE S1 TICKET  •  %d SC"):format(S1_TICKET_PRICE), "ASTER  ⇄  AETHERIA", PAL.gold, PAL.navy)
	mkNeon(kioskModel, kioskCF * CF(0, 7.42, -2.45), V(4.8, 0.12, 0.18), PAL.cyan, "CanopyGlow")
	local kioskLight = mkPart(kioskModel, kioskCF * CF(0, 7.38, -0.6), V(0.5, 0.12, 0.5), "#FFF2D6", false, Mat.Neon, 0, "KioskLight")
	mkLight(kioskLight, PAL.cyan, 1.3, 20)

	local kioskPrompt = mkPrompt(screenPart, "Line S1 Ticket", ("Buy Ticket (%d Space Credits)"):format(S1_TICKET_PRICE), 11, 0.2)
	local chime = makeKioskChime(screenPart)

	local function buyS1Ticket(pl)
		if pl:GetAttribute("ShuttleTicket") == true then
			notifyPlayer(pl, "You already have a Line S1 ticket — walk right through!")
			return
		end
		local credits = tonumber(pl:GetAttribute("Credits")) or 0
		if credits < S1_TICKET_PRICE then
			notifyPlayer(pl, ("Need %d Space Credits for Line S1 (you have %d). Mine ore or sell coffee to earn Space Credits!"):format(S1_TICKET_PRICE, math.floor(credits)))
			return
		end
		pl:SetAttribute("Credits", credits - S1_TICKET_PRICE)
		pl:SetAttribute("ShuttleTicket", true)
		pcall(function() chime:Play() end)
		notifyPlayer(pl, ("Line S1 ticket bought (-%d Space Credits)! Walk through the gate to board."):format(S1_TICKET_PRICE))
	end

	kioskPrompt.Triggered:Connect(buyS1Ticket)
	local gatePrompt = mkPrompt(ticketWall, "Line S1 Gate", ("Pay %d Space Credits & Pass"):format(S1_TICKET_PRICE), 9, 0.14)
	gatePrompt.Triggered:Connect(buyS1Ticket)

	-- (Express Transfer kiosk removed so players genuinely ride Line S1 Skybus!)
	local qtPrompt = nil
	local qtPart = nil

	-- Waiting Benches (zero collision with entrance, planters, or boarding gap!)
	mkBench(m, pierCenterCF * CF(-2.8, 0, -13.6), "BoardingBenchN")
	mkBench(m, pierCenterCF * CF(-2.8, 0, 13.6), "BoardingBenchS")
	if isAster then
		mkBench(m, pierCenterCF * CF(-11.5, 0, -14.5) * CFA(0, -math.pi / 2, 0), "LobbyBenchN")
	end

	-- Signature corner planters (Sakura on Aster, Orbital Glass Terrariums on Aetheria)
	if isAster then
		mkSakuraPlanter(m, pierCenterCF * CF(-14.6, 0, -17.6), "SakuraPlanterNW")
		mkSakuraPlanter(m, pierCenterCF * CF(-14.6, 0, 17.6), "SakuraPlanterSW")
		mkSakuraPlanter(m, pierCenterCF * CF(-2.2, 0, -17.9), "SakuraPlanterNE")
		mkSakuraPlanter(m, pierCenterCF * CF(-2.2, 0, 17.9), "SakuraPlanterSE")
	else
		mkOrbitalPlanter(m, pierCenterCF * CF(-14.6, 0, 17.6), "OrbitalPlanterSW")
		mkOrbitalPlanter(m, pierCenterCF * CF(-2.2, 0, -17.9), "OrbitalPlanterNE")
		mkOrbitalPlanter(m, pierCenterCF * CF(-2.2, 0, 17.9), "OrbitalPlanterSE")
	end

	if type(signal) == "function" then
		pcall(signal, stopKey, m)
	end

	return {
		model = m,
		stopKey = stopKey,
		destKey = destKey,
		pierCenterCF = pierCenterCF,
		boardPart = boardPart,
		boardTitleLbl = boardTitleLbl,
		boardSubLbl = boardSubLbl,
		boardBar = boardBar,
		stopFloor = stopFloor,
		stopRamp = stopRamp,
		stopWalls = stopWalls,
		platformGate = platformGate,
		gateLeafN = gateLeafN,
		gateLeafS = gateLeafS,
		gateBarN = gateBarN,
		gateBarS = gateBarS,
		gateNorthClosedCF = gateNorthClosedCF,
		gateSouthClosedCF = gateSouthClosedCF,
		gateNorthOpenCF = gateNorthOpenCF,
		gateSouthOpenCF = gateSouthOpenCF,
		ticketWall = ticketWall,
		qtPrompt = qtPrompt,
		qtPart = qtPart,
	}
end

--------------------------------------------------------------------------------
-- 5. Full Line S1 Skybus System Setup & Server Simulation Step
--------------------------------------------------------------------------------
local function setupSkybusSystem(stationRoot, center, signal, buildSkybusModel, SEAT_OFFSETS)
	local c = center or S1_DEFAULT_CENTER
	local P0, P1, P2, P3 = getS1Route(c)
	local epoch = s1GetServerNow()

	local sys = Instance.new("Folder")
	sys.Name = "LineS1_ShuttleSystem"
	sys.Parent = stationRoot

	sys:SetAttribute("Epoch", epoch)
	sys:SetAttribute("Cycle", S1_CYCLE)
	sys:SetAttribute("DockTime", S1_DOCK)
	sys:SetAttribute("FlightTime", S1_FLIGHT)
	sys:SetAttribute("OpenStart", S1_OPEN_START)
	sys:SetAttribute("OpenEnd", S1_OPEN_END)
	sys:SetAttribute("TicketPrice", S1_TICKET_PRICE)
	sys:SetAttribute("P0", P0)
	sys:SetAttribute("P1", P1)
	sys:SetAttribute("P2", P2)
	sys:SetAttribute("P3", P3)
	sys:SetAttribute("AsterPos", P0)
	sys:SetAttribute("AetheriaPos", P3)

	-- Piers & Aetheria panoramic enclosed glass skybridge
	local aetheriaPierCF = CF(c.X + 6.5, c.Y, c.Z + 136.0)
	local asterPad = buildSkybusPier(
		sys, "AsterShuttlePad", S1_ASTER_PIER_CF,
		"Aster", "ASTER SAKURA PIER", "AETHERIA STATION", "S1Board_1", signal
	)
	local aetheriaPad = buildSkybusPier(
		sys, "AetheriaShuttlePad", aetheriaPierCF,
		"Aetheria", "AETHERIA STATION", "ASTER SAKURA PIER", "S1Board_2", signal
	)
	local aetheriaSkybridge = buildAetheriaSkybridge(sys, c)

	-- Quick-transfer arrival coordinates (outside ticket gate on waiting lobby side)
	local asterBoardPos = V(100.0, 1603.6, -46.0)
	local aetheriaBoardPos = V(c.X - 2.0, c.Y + 3.6, c.Z + 136.0)

	-- Build Skybus vehicle docked at Aster P0
	local shuttle = buildSkybusModel and buildSkybusModel(sys, CF(P0)) or nil

	-- Active passenger tracking (exact Meridian T1 Transit.lua state machine)
	local seatOffsets = SEAT_OFFSETS or {}
	local maxSeats = math.max(8, #seatOffsets)
	local seatOccupants = {}     -- [seatIdx] = Player
	local riders = {}            -- [Player] = { root, char, h, rotate, seat, offset }

	local function getSeatCF(idx)
		local raw = seatOffsets[idx]
		if typeof(raw) == "CFrame" then
			return raw
		elseif typeof(raw) == "Vector3" then
			return CF(raw)
		end
		local col = (idx % 2 == 1) and -3.0 or 3.0
		local row = math.ceil(idx / 2)
		local zOff = -7.5 + (row - 1) * 5.0
		return CF(col, 1.8, zOff)
	end

	local function getCurrentState(tNow)
		return evalS1State(epoch, tNow or s1GetServerNow(), P0, P1, P2, P3)
	end

	local function setRiderAttrs(pl, char, offsetCF, seatIdx)
		pl:SetAttribute("S1Offset", offsetCF)
		pl:SetAttribute("S1Seat", seatIdx)
		pl:SetAttribute("S1Riding", offsetCF ~= nil)
		if char then
			char:SetAttribute("S1Offset", offsetCF)
			char:SetAttribute("S1Seat", seatIdx)
			char:SetAttribute("S1Riding", offsetCF ~= nil)
		end
	end

	local function boardRider(pl, hrp, hum)
		local char = pl.Character
		local r = {
			root = hrp,
			char = char,
			h = hum,
			rotate = hum and hum.AutoRotate or true,
			seat = nil,
			offset = CF(0, 2.75, 0),
		}
		hrp.Anchored = true
		if hum then hum.AutoRotate = false end
		riders[pl] = r
		if char then
			char:SetAttribute("CabinO2State", "PRESSURIZED")
			char:SetAttribute("SuitO2", 100)
		end
		return r
	end

	local function releaseRider(pl)
		local r = riders[pl]
		if not r then return end
		if r.seat and seatOccupants[r.seat] == pl then
			seatOccupants[r.seat] = nil
		end
		riders[pl] = nil
		setRiderAttrs(pl, r.char, nil, nil)
		if r.char then
			r.char:SetAttribute("CabinO2State", nil)
		end
		if r.root and r.root.Parent then
			if r.h then
				r.h.Sit = false
				r.h.AutoRotate = r.rotate
			end
			r.root.Anchored = false
			r.root.AssemblyLinearVelocity = V(0, 0, 0)
		end
	end

	local function quickTransfer(pl, destStop)
		local dest = (destStop == "Aetheria") and "Aetheria" or "Aster"
		local targetPos = (dest == "Aetheria") and aetheriaBoardPos or asterBoardPos
		local destLabel = (dest == "Aetheria") and "Aetheria Station" or "Aster Sakura Pier"

		if pl:GetAttribute("ShuttleTicket") ~= true then
			local credits = tonumber(pl:GetAttribute("Credits")) or 0
			if credits < S1_TICKET_PRICE then
				notifyPlayer(pl, ("Need %d Space Credits for Line S1 (you have %d)."):format(S1_TICKET_PRICE, math.floor(credits)))
				return false
			end
			pl:SetAttribute("Credits", credits - S1_TICKET_PRICE)
		end

		pl:SetAttribute("ShuttleTicket", false)
		releaseRider(pl)

		local char = pl.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = V(0, 0, 0)
			hrp.CFrame = cfLook(targetPos, targetPos + V(1, 0, 0))
		end
		if char then
			char:SetAttribute("SuitO2", 100)
		end
		notifyPlayer(pl, "Express transfer complete — welcome to " .. destLabel .. "!")
		return true
	end

	-- Bind Express Transfer prompts only if present
	if asterPad.qtPrompt then
		asterPad.qtPrompt.Triggered:Connect(function(pl)
			quickTransfer(pl, "Aetheria")
		end)
	end
	if aetheriaPad.qtPrompt then
		aetheriaPad.qtPrompt.Triggered:Connect(function(pl)
			quickTransfer(pl, "Aster")
		end)
	end

	-- RemoteEvent for Line S1 seated boarding (works docked AND mid-flight like Meridian T1!)
	local s1SeatRE = Instance.new("RemoteEvent")
	s1SeatRE.Name = "S1Seat"
	s1SeatRE.Parent = sys

	s1SeatRE.OnServerEvent:Connect(function(pl, seatIdx)
		local st = getCurrentState()
		local curCF = st.cf
		local char = pl.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or (hum and hum.Health <= 0) then return end

		local r = riders[pl]
		if r and r.char ~= char then
			releaseRider(pl)
			r = nil
		end

		-- If currently seated, stand up in the aisle (no forced TP!); release if doors open
		if r and r.seat then
			local oldSeat = r.seat
			if seatOccupants[oldSeat] == pl then
				seatOccupants[oldSeat] = nil
			end
			local p = getSeatCF(oldSeat).Position
			local standOff = CF(math.sign(p.X) * 1.1, 2.75, p.Z)
			r.seat = nil
			r.offset = standOff
			if hum then hum.Sit = false end
			setRiderAttrs(pl, char, standOff, nil)
			hrp.CFrame = curCF * standOff
			if st.doorsOpen then
				releaseRider(pl)
			end
			return
		end

		if typeof(seatIdx) ~= "number" then return end
		local idx = math.floor(seatIdx)
		if idx < 1 or idx > maxSeats then return end
		if seatOccupants[idx] and seatOccupants[idx] ~= pl then
			notifyPlayer(pl, "That seat is already occupied.")
			return
		end
		if not r then
			if pl:GetAttribute("ShuttleTicket") ~= true then
				notifyPlayer(pl, ("Line S1 ticket required (%d Space Credits at the pier kiosk or gate)."):format(S1_TICKET_PRICE))
				return
			end
			if not st.doorsOpen then
				notifyPlayer(pl, "Boarding doors are currently closed.")
				return
			end
			if hrp.Anchored or (hum and hum.Sit) then return end
		end

		local seatLocalCF = getSeatCF(idx)
		local seatWorldCF = curCF * seatLocalCF
		if vdist(hrp.Position, seatWorldCF.Position) > 8.5 then
			notifyPlayer(pl, "Move closer to that seat to sit down.")
			return
		end

		seatOccupants[idx] = pl
		r = r or boardRider(pl, hrp, hum)
		r.seat = idx
		r.offset = seatLocalCF
		if hum then hum.Sit = true end
		setRiderAttrs(pl, char, seatLocalCF, idx)
		hrp.AssemblyLinearVelocity = V(0, 0, 0)
		hrp.CFrame = seatWorldCF
	end)

	Players.PlayerRemoving:Connect(releaseRider)

	-- Pier open/closed visual state helper
	local function applyPadState(pad, isOpen, accentHex)
		pad.stopFloor.CanCollide = isOpen
		pad.stopRamp.CanCollide = isOpen
		pad.stopRamp.Transparency = 1.0
		if pad.stopWalls then
			for _, w in ipairs(pad.stopWalls) do
				w.CanCollide = isOpen
			end
		end

		pad.gateLeafN.CanCollide = not isOpen
		pad.gateLeafS.CanCollide = not isOpen
		pad.gateLeafN.Transparency = isOpen and 0.65 or 0.30
		pad.gateLeafS.Transparency = isOpen and 0.65 or 0.30

		local targetN = isOpen and pad.gateNorthOpenCF or pad.gateNorthClosedCF
		local targetS = isOpen and pad.gateSouthOpenCF or pad.gateSouthClosedCF
		pad.gateLeafN.CFrame = targetN
		pad.gateLeafS.CFrame = targetS
		pad.gateBarN.CFrame = targetN * CF(0, 1.85, 0)
		pad.gateBarS.CFrame = targetS * CF(0, 1.85, 0)

		local col = C(accentHex or (isOpen and PAL.emerald or PAL.amber))
		pad.gateBarN.Color = col
		pad.gateBarS.Color = col
	end

	local function updateBoardText(pad, st)
		local secs = math.ceil(st.timeLeft)
		local accent = PAL.cyan
		local subText

		if st.stopKey == pad.stopKey then
			if st.doorsOpen then
				local openLeft = math.ceil(math.max(0, S1_OPEN_END - st.sTime))
				if openLeft <= 4 then
					accent = PAL.amber
					subText = ("DOORS CLOSING  •  %ds"):format(openLeft)
				else
					accent = PAL.emerald
					subText = ("BOARDING NOW  •  %ds"):format(openLeft)
				end
			else
				accent = PAL.amber
				subText = (st.sTime < S1_OPEN_START) and "ARRIVED  •  OPENING DOORS" or ("DEPARTING IN  •  %ds"):format(secs)
			end
		elseif st.mode == "flight" and st.destKey == pad.stopKey then
			accent = PAL.cyan
			subText = ("ARRIVING IN  •  %ds"):format(secs)
		elseif st.mode == "flight" then
			accent = PAL.gold
			subText = ("IN TRANSIT TO %s  •  %ds"):format(string.upper(st.destKey), secs)
		else
			local waitSecs = math.ceil(st.timeLeft + S1_FLIGHT)
			accent = PAL.gold
			subText = ("AT %s  •  ARRIVES ~%ds"):format(string.upper(st.stopKey or pad.destKey), waitSecs)
		end

		pad.boardSubLbl.Text = subText
		pad.boardSubLbl.TextColor3 = C(accent)
		pad.boardBar.BackgroundColor3 = C(accent)
	end

	-- Initialize pad states immediately at t = epoch
	applyPadState(asterPad, false, PAL.amber)
	applyPadState(aetheriaPad, false, PAL.crimson)

	-- Simulation loop state
	local lastPivotTime = -999
	local lastBoardTime = -999
	local lastOpenAster = nil
	local lastOpenAetheria = nil
	local lastMode = nil
	local lastDoorsOpen = false
	local lastTripOrigin = nil

	local function step(tNow, _dt)
		local now = tNow or s1GetServerNow()
		local st = evalS1State(epoch, now, P0, P1, P2, P3)
		local curCF = st.cf

		local openAster = (st.stopKey == "Aster" and st.doorsOpen)
		local openAetheria = (st.stopKey == "Aetheria" and st.doorsOpen)

		-- Handle door OPEN transition -> consume tickets; release standing riders in place (seated stay until [F]!)
		if st.doorsOpen and not lastDoorsOpen and st.stopKey ~= nil then
			if lastTripOrigin ~= nil and st.stopKey ~= lastTripOrigin then
				local destLabel = (st.stopKey == "Aetheria") and "Aetheria Station" or "Aster Sakura Pier"
				local toReleaseStanding = {}
				for pl, r in pairs(riders) do
					pl:SetAttribute("ShuttleTicket", false)
					if not r.seat then
						table.insert(toReleaseStanding, pl)
					else
						notifyPlayer(pl, "Arrived at " .. destLabel .. "! Press [F] to stand up and exit.")
					end
				end
				for _, pl in ipairs(toReleaseStanding) do
					releaseRider(pl)
					notifyPlayer(pl, "Arrived at " .. destLabel .. "! You may step off onto the pier.")
				end
			end
		end

		-- Handle door CLOSE transition -> eject unpaid seated/standing riders & collect ticketed standing riders
		if (not st.doorsOpen) and lastDoorsOpen and st.stopKey ~= nil then
			lastTripOrigin = st.stopKey
			local activePad = (st.stopKey == "Aster") and asterPad or aetheriaPad
			local ejectPos = (activePad.pierCenterCF * CF(-2.5, 3.2, 0)).Position

			local unpaidRiders = {}
			for pl, r in pairs(riders) do
				if pl:GetAttribute("ShuttleTicket") ~= true then
					table.insert(unpaidRiders, { pl = pl, root = r.root })
				end
			end
			for _, entry in ipairs(unpaidRiders) do
				releaseRider(entry.pl)
				if entry.root and entry.root.Parent then
					entry.root.Anchored = false
					entry.root.CFrame = CF(ejectPos)
				end
				notifyPlayer(entry.pl, ("Buy a Line S1 ticket (%d Space Credits) for the next trip!"):format(S1_TICKET_PRICE))
			end

			for _, pl in ipairs(Players:GetPlayers()) do
				if not riders[pl] then
					local char = pl.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					if hrp and not hrp.Anchored and (not hum or (hum.Health > 0 and not hum.Sit)) then
						local loc = curCF:PointToObjectSpace(hrp.Position)
						if math.abs(loc.X) <= 5.8 and loc.Y >= -1.0 and loc.Y <= 8.5 and math.abs(loc.Z) <= 14.5 then
							if pl:GetAttribute("ShuttleTicket") == true then
								local x = math.clamp(loc.X, -4.6, 4.6)
								local y = math.clamp(loc.Y, 2.6, 5.2)
								local z = math.clamp(loc.Z, -11.5, 13.5)
								local rot = curCF.Rotation:ToObjectSpace(hrp.CFrame.Rotation)
								local off = CF(x, y, z) * rot
								local r = boardRider(pl, hrp, hum)
								r.offset = off
								setRiderAttrs(pl, char, off, nil)
							else
								hrp.Anchored = false
								hrp.CFrame = CF(ejectPos)
								notifyPlayer(pl, ("Line S1 ticket required (%d Space Credits) to board."):format(S1_TICKET_PRICE))
							end
						end
					end
				end
			end
		end

		-- Toggle physical floor / ramp / walls / gate states only when changed
		if openAster ~= lastOpenAster then
			local accent = openAster and PAL.emerald or ((st.mode == "flight") and PAL.crimson or PAL.amber)
			applyPadState(asterPad, openAster, accent)
			lastOpenAster = openAster
		end
		if openAetheria ~= lastOpenAetheria then
			local accent = openAetheria and PAL.emerald or ((st.mode == "flight") and PAL.crimson or PAL.amber)
			applyPadState(aetheriaPad, openAetheria, accent)
			lastOpenAetheria = openAetheria
		end

		-- Server Skybus PivotTo at ~4 Hz (plus immediately on dock/flight mode transitions)
		if (now - lastPivotTime >= 0.25) or (st.mode ~= lastMode) then
			lastPivotTime = now
			if shuttle then
				shuttle:PivotTo(curCF)
			end
		end

		-- Sync ALL riders (seated & standing) EVERY Heartbeat just like Meridian T1!
		for pl, r in pairs(riders) do
			if r.char ~= pl.Character or (r.h and r.h.Health <= 0) or not (r.root and r.root.Parent) then
				releaseRider(pl)
			else
				r.root.CFrame = curCF * r.offset
				if r.char then
					r.char:SetAttribute("CabinO2State", "PRESSURIZED")
					r.char:SetAttribute("SuitO2", 100)
				end
				if r.seat and r.h and not r.h.Sit then
					r.h.Sit = true
				end
			end
		end

		-- Refresh fallback departure boards at 1 Hz
		if now - lastBoardTime >= 1.0 then
			lastBoardTime = now
			updateBoardText(asterPad, st)
			updateBoardText(aetheriaPad, st)
		end

		lastMode = st.mode
		lastDoorsOpen = st.doorsOpen
	end

	-- Run initial tick immediately so boards and shuttle pose start cleanly
	step(epoch, 0)

	return {
		sys = sys,
		shuttle = shuttle,
		asterPad = asterPad,
		aetheriaPad = aetheriaPad,
		aetheriaSkybridge = aetheriaSkybridge,
		step = step,
		boardParts = {
			Aster = asterPad.boardPart,
			Aetheria = aetheriaPad.boardPart,
			S1Board_1 = asterPad.boardPart,
			S1Board_2 = aetheriaPad.boardPart,
		},
		quickTransfer = quickTransfer,
		releaseRider = releaseRider,
		asterBoardPos = asterBoardPos,
		aetheriaBoardPos = aetheriaBoardPos,
		P0 = P0,
		P1 = P1,
		P2 = P2,
		P3 = P3,
	}
end

-- ============================================================
-- Module Entry Point: Builds Workspace.OrbitalStation
-- ============================================================
setmetatable(M, {
	__call = function(_, signal)
		activeSignal = signal
		if activeHeartbeat then
			pcall(function()
				activeHeartbeat:Disconnect()
			end)
			activeHeartbeat = nil
		end
		activeSkybus = nil

		local center, padRad, bonus = readOriginsStation()
		M.center = center
		M.padRadius = padRad
		M.bonus = bonus
		M.asterShuttlePos = S1_ASTER_POS
		M.aetheriaShuttlePos = V(center.X + 14.5, center.Y - 0.35, center.Z + 136.0)

		-- Clear ONLY previous Workspace.OrbitalStation (never touch Map or Terrain!)
		local prev = workspace:FindFirstChild("OrbitalStation")
		if prev then
			prev:Destroy()
		end

		local root = Instance.new("Folder")
		root.Name = "OrbitalStation"
		root:SetAttribute("StationName", "AETHERIA")
		root:SetAttribute("Bonus", bonus)

		-- 1. Central Concourse Dome, Planetary Orrery & Orbital Rings
		local animConcourse = buildConcourse(root, center)

		-- 2. 6 Radial Open Ship Landing Pads
		M.landingPads = buildLandingPads(root, center)

		-- 3. 4 Mega Capital Drydocks (13..16) + East Wing Titan Mega-Yard (17) + Aetheria Registry (100)
		local bayMeta = buildCapitalDrydocks(root, center, signal)
		M.capitalBays = bayMeta
		for bayIdx = 13, 16 do
			local bm = bayMeta[bayIdx]
			if bm and bm.center then
				root:SetAttribute("BayCenter" .. bayIdx, bm.center)
				root:SetAttribute("BaySpawn" .. bayIdx, V(bm.center.X + 10, center.Y + 3.8, bm.center.Z + 34.5))
			end
		end
		root:SetAttribute("BayCenter17", V(center.X + TITAN_X_OFFSET, center.Y + 0.4, center.Z + TITAN_Z_OFFSET))
		root:SetAttribute("BaySpawn17", V(center.X + TITAN_X_OFFSET + 22, center.Y + 3.8, center.Z + TITAN_Z_OFFSET + 60))

		-- 4. 3 Orbital Commercial Terminals + Observation Lounge
		local animCommercial = buildCommercialTerminals(root, center)

		-- 5. Line S1 Skybus System (Sakura Pier, Aetheria Pier, Enclosed Glass Skybridge & Meridian Skybus)
		local skybus = setupSkybusSystem(root, center, signal, buildSkybusModel, S1_SEAT_OFFSETS)
		activeSkybus = skybus

		-- Parent once after all children and attributes are ready
		root.Parent = workspace

		local runService = safeGetService("RunService")
		if runService and runService.Heartbeat then
			local lastDecorAt = -1
			local elapsed = 0
			activeHeartbeat = runService.Heartbeat:Connect(function(dt)
				if not root.Parent or (skybus.shuttle and not skybus.shuttle.Parent) then
					if activeHeartbeat then
						activeHeartbeat:Disconnect()
						activeHeartbeat = nil
					end
					return
				end
				elapsed += dt
				local tNow = getServerTime()

				-- Step Line S1 Skybus (internally throttles server PivotTo to 4 Hz & board text to 1 Hz)
				skybus.step(tNow, dt)

				-- Subtle ambient rotation on dome halos, comms beacon, planetary orrery & commercial holos (10 Hz)
				if elapsed - lastDecorAt >= 0.1 then
					lastDecorAt = elapsed
					local r1 = CFA(0, elapsed * 0.08, 0)
					for _, entry in ipairs(animConcourse.halo1Offsets) do
						if entry.part.Parent then
							entry.part.CFrame = animConcourse.halo1Origin * r1 * entry.rel
						end
					end
					local r2 = CFA(0, -elapsed * 0.055, 0)
					for _, entry in ipairs(animConcourse.halo2Offsets) do
						if entry.part.Parent then
							entry.part.CFrame = animConcourse.halo2Origin * r2 * entry.rel
						end
					end
					local bRot = animConcourse.beaconOrigin * CFA(0, elapsed * 0.75, 0)
					if animConcourse.beaconArm.Parent then
						animConcourse.beaconArm.CFrame = bRot
						animConcourse.beaconL.CFrame = bRot * CF(-13, 0, 0)
						animConcourse.beaconR.CFrame = bRot * CF(13, 0, 0)
					end
					if animConcourse.orreryOrigin and animConcourse.orreryItems then
						for _, entry in ipairs(animConcourse.orreryItems) do
							if entry.part.Parent then
								entry.part.CFrame = animConcourse.orreryOrigin * CFA(0, elapsed * entry.speed, 0) * entry.rel
							end
						end
					end
					for _, prop in ipairs(animCommercial) do
						local spin = prop.origin * CFA(0, elapsed * prop.speed, 0)
						for _, item in ipairs(prop.items) do
							if item.part.Parent then
								item.part.CFrame = spin * item.rel
							end
						end
					end
				end
			end)
		end

		print("[OrbitalStation] Built Aetheria Orbital Yard (6 pads, Bays 13..16 + East Wing Titan Bay 17, 3 terminals, Line S1 Skybus)")
		return root
	end,
})

return M
