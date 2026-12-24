-- Aetheria Orbital Yard, 6 Landing Pads, 4 Mega Capital Drydocks (Bays 13..16),
-- Titan Mega-Yard (Bay 17), 3 Orbital Commercial Terminals, and Line S1 Panoramic Shuttle.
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
local TITAN_Z_OFFSET = -305
local TITAN_LEASE_FEE = 2500
local REGISTRY_Z_OFFSET = -115
local SHUTTLE_CYCLE = 90
local DOCK_TIME = 15
local FLIGHT_TIME = 30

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
	local tbx = center.X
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
M.asterShuttlePos = V(-22, 1600, -396)
M.aetheriaShuttlePos = V(DEFAULT_CENTER.X, DEFAULT_CENTER.Y, DEFAULT_CENTER.Z + 105)

-- Internal state for active server build
local activeSignal = nil
local activeHeartbeat = nil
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
	lastTransfer[pl] = now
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
		local pos = M.aetheriaShuttlePos + V(0, 3.8, -22)
		targetCF = cfLook(pos, V(M.center.X, pos.Y, M.center.Z))
	else
		local pos = M.asterShuttlePos + V(0, 3.8, 17)
		targetCF = cfLook(pos, pos + V(0, 0, -1))
	end
	char:PivotTo(targetCF)
	if dest == "Aetheria" then
		notifyPlayer(pl, "Line S1 Quick Transfer  /  Arrived at Aetheria Orbital Yard.")
	else
		notifyPlayer(pl, "Line S1 Quick Transfer  /  Returned to Aster Heights Dry Docks.")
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
	if signal then
		q.Triggered:Connect(function(pl)
			local char = pl.Character
			local root = char and (char.PrimaryPart or char:FindFirstChild("HumanoidRootPart"))
			if root and vdist(root.Position, screen.Position) <= 14 then
				pcall(function()
					signal:FireClient(pl, "", "Bays", screen)
				end)
			end
		end)
	end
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

-- ============================================================
-- 1. Grand Orbital Ring & Central Concourse Dome
-- ============================================================
local function buildConcourse(root, center)
	local f = Instance.new("Folder")
	f.Name = "CentralConcourse"
	f.Parent = root
	local cx, cy, cz = center.X, center.Y, center.Z
	local base = CF(cx, cy, cz)

	-- Primary solid octagonal/circular concourse deck (140 x 4 x 140, top flush at cy)
	mkPart(f, base * CF(0, -2, 0), V(140, 4, 140), PAL.navy, true, Mat.Metal, 0, "ConcourseDeck")
	mkPart(f, base * CF(0, -2.02, 0) * CFA(0, math.pi / 4, 0), V(136, 3.96, 136), PAL.slate, true, Mat.Metal, 0, "ConcourseOctagon")
	mkPart(f, base * CF(0, -0.02, 0), V(128, 0.08, 128), PAL.slate, false, Mat.Concrete, 0, "ConcourseFloorInlay")
	mkRing(f, base * CF(0, 0.08, 0), 56, 16, 0.7, 0.14, PAL.brass, Mat.Metal, false, "FloorBrassRing")
	mkRing(f, base * CF(0, 0.1, 0), 34, 16, 0.35, 0.12, PAL.cyan, Mat.Neon, false, "FloorCyanRing")
	mkRing(f, base * CF(0, 0.1, 0), 16, 12, 0.28, 0.14, PAL.amber, Mat.Neon, false, "FloorInnerRing")

	-- Underbelly structural keel & reactor ring
	mkPart(f, base * CF(0, -8, 0), V(96, 8, 96), PAL.navy, false, Mat.Metal, 0, "LowerHullCore")
	mkPart(f, base * CF(0, -16, 0) * CFA(0, math.pi / 4, 0), V(68, 8, 68), PAL.slate, false, Mat.Metal, 0, "LowerHullStep")
	mkCyl(f, base * CF(0, -25, 0) * CFA(0, 0, math.pi / 2), 14, 34, PAL.navy, false, Mat.Metal, 0, "ReactorKeel")
	mkRing(f, base * CF(0, -24, 0), 22, 16, 1.4, 1.4, PAL.cyan, Mat.Neon, false, "KeelGlowRing")
	mkRing(f, base * CF(0, -6.5, 0), 66, 16, 2.2, 2.0, PAL.brass, Mat.Metal, false, "KeelBrassTrim")
	for i = 0, 7 do
		local a = (i / 8) * math.pi * 2
		local r0 = V(math.cos(a) * 60, -4, math.sin(a) * 60)
		local r1 = V(math.cos(a) * 18, -28, math.sin(a) * 18)
		local mid = vlerp(r0, r1, 0.5)
		local len = vdist(r0, r1)
		mkPart(f, cfLook(center + mid, center + r1), V(2.4, 2.4, len), PAL.slate, false, Mat.Metal, 0, "KeelStrut")
	end

	-- Ribbed perimeter balustrade (leaving generous walkways for North bridge, South shuttle & 6 radial pads)
	local openAngles = { -90, 90 }
	for _, deg in ipairs(PAD_ANGLES_DEG) do
		table.insert(openAngles, deg)
	end
	local function isOpenAngle(deg)
		for _, oa in ipairs(openAngles) do
			local d = ((deg - oa + 180) % 360) - 180
			if math.abs(d) < 12 then
				return true
			end
		end
		return false
	end
	local railSegs = 32
	local railR = 67.5
	local railChord = 2 * railR * math.sin(math.pi / railSegs) + 0.35
	for i = 0, railSegs - 1 do
		local deg = (i / railSegs) * 360
		local rad = math.rad(deg)
		local pLocal = V(math.cos(rad) * railR, 0, math.sin(rad) * railR)
		local segCF = base * CF(pLocal) * CFA(0, -rad, 0)
		if not isOpenAngle(deg) then
			mkPart(f, segCF * CF(0, 1.8, 0), V(1.1, 3.6, railChord), PAL.slate, true, Mat.Metal, 0, "BalustradeWall")
			mkPart(f, segCF * CF(0, 3.75, 0), V(1.5, 0.32, railChord + 0.1), PAL.brass, true, Mat.Metal, 0, "BalustradeCap")
			mkPart(f, segCF * CF(0, 2.4, 0), V(0.28, 1.2, railChord - 0.8), PAL.glass, false, Mat.Glass, 0.52, "BalustradeGlass")
			mkNeon(f, segCF * CF(-0.62, 0.8, 0), V(0.14, 0.22, railChord - 0.4), i % 2 == 0 and PAL.cyan or PAL.amber, "BalustradeStrip")
		end
	end

	-- Towering Glass Observation Dome (8 arched ribs + glass canopy panes)
	local domeRibs = 8
	local domeSteps = 7
	for r = 0, domeRibs - 1 do
		local deg = 22.5 + r * (360 / domeRibs)
		local rad = math.rad(deg)
		local nx = math.cos(rad)
		local nz = math.sin(rad)
		-- Base anchor buttress on the outer concourse ring
		local buttCF = base * CF(nx * 67, 4.5, nz * 67) * CFA(0, -rad, 0)
		mkPart(f, buttCF, V(5.2, 9, 4.4), PAL.slate, true, Mat.Metal, 0, "DomeButtress")
		mkPart(f, buttCF * CF(0, 0, 0), V(5.5, 1.1, 4.7), PAL.brass, false, Mat.Metal, 0, "ButtressCollar")
		mkNeon(f, buttCF * CF(-2.65, 0.6, 0), V(0.22, 6.2, 0.55), PAL.cyan, "ButtressStrip")

		local pts = {}
		for s = 0, domeSteps do
			local phi = (s / domeSteps) * (math.pi * 0.44)
			local rr = 67 * math.cos(phi)
			local yy = 7 + 54 * math.sin(phi)
			pts[s] = center + V(nx * rr, yy, nz * rr)
		end
		for s = 0, domeSteps - 1 do
			local a, b = pts[s], pts[s + 1]
			local mid = vlerp(a, b, 0.5)
			local len = vdist(a, b) + 1.0
			local ribCF = cfLook(mid, b)
			mkPart(f, ribCF, V(2.4, 2.8, len), PAL.bone, false, Mat.Metal, 0, "DomeRib")
			mkPart(f, ribCF * CF(0, 1.5, 0), V(0.9, 0.45, len), PAL.brass, false, Mat.Metal, 0, "DomeRibTrim")
			mkNeon(f, ribCF * CF(0, -1.45, 0), V(0.32, 0.24, len - 0.6), PAL.cyan, "DomeRibGlow")
		end
		-- Upper translucent dome glass chord band bridging to next rib
		local nextRad = math.rad(deg + 360 / domeRibs)
		local n2x, n2z = math.cos(nextRad), math.sin(nextRad)
		for s = 1, domeSteps - 1 do
			local phi0 = (s / domeSteps) * (math.pi * 0.44)
			local phi1 = ((s + 1) / domeSteps) * (math.pi * 0.44)
			local phiM = (phi0 + phi1) * 0.5
			local rM = 66.2 * math.cos(phiM)
			local yM = 7 + 53.5 * math.sin(phiM)
			local pA = center + V(nx * rM, yM, nz * rM)
			local pB = center + V(n2x * rM, yM, n2z * rM)
			local pMid = vlerp(pA, pB, 0.5)
			local wGlass = vdist(pA, pB) + 1.0
			local hGlass = 15 * (1 - phiM * 0.35)
			local tilt = math.atan2(math.sin(phi1) - math.sin(phi0), math.cos(phi0) - math.cos(phi1))
			local gCF = cfLook(pMid, center + V(0, yM, 0)) * CFA(-(math.pi * 0.5 - tilt), 0, 0)
			mkPart(f, gCF, V(wGlass, hGlass, 0.32), PAL.glass, false, Mat.Glass, 0.78, "DomeGlass")
		end
	end

	-- Central Sky-Pillar & Apex Ring
	mkCyl(f, base * CF(0, 44, 0) * CFA(0, 0, math.pi / 2), 88, 6.2, PAL.slate, true, Mat.Metal, 0, "SkyPillarCore")
	mkPart(f, base * CF(0, 2.5, 0) * CFA(0, math.pi / 4, 0), V(13.5, 5, 13.5), PAL.navy, true, Mat.Metal, 0, "SkyPillarBase")
	mkPart(f, base * CF(0, 5.2, 0), V(14.5, 0.5, 14.5), PAL.brass, true, Mat.Metal, 0, "SkyPillarTrim")
	for _, h in ipairs({ 8, 22, 36, 50, 64, 78 }) do
		mkRing(f, base * CF(0, h, 0), 4.6, 12, 0.55, 0.9, h % 28 == 8 and PAL.amber or PAL.cyan, Mat.Neon, false, "PillarGlowBand")
	end
	mkRing(f, base * CF(0, 59, 0), 14, 16, 2.2, 2.6, PAL.bone, Mat.Metal, false, "DomeApexRing")
	mkRing(f, base * CF(0, 57.5, 0), 12.6, 16, 0.6, 0.6, PAL.cyan, Mat.Neon, false, "DomeApexGlow")

	-- Concourse warm lighting ring
	for i = 0, 7 do
		local a = (i / 8) * math.pi * 2
		local lp = mkNeon(f, base * CF(math.cos(a) * 44, 18, math.sin(a) * 44), V(1.6, 0.4, 1.6), PAL.amber, "DomeLightAnchor")
		lp.Transparency = 1
		mkLight(lp, "ffe6c4", 1.5, 55)
	end

	-- Rotating Glowing Orbital Halo Rings
	local haloGroup = Instance.new("Model")
	haloGroup.Name = "OrbitalHalos"
	haloGroup.Parent = f
	local halo1Pivot = mkPart(haloGroup, base * CF(0, 46, 0), V(1, 1, 1), PAL.navy, false, Mat.SmoothPlastic, 1, "Halo1Pivot")
	halo1Pivot.CanQuery = false
	local halo1Parts = mkRing(haloGroup, base * CF(0, 46, 0), 82, 28, 2.6, 2.2, PAL.slate, Mat.Metal, false, "HaloOuter")
	local halo1Glow = mkRing(haloGroup, base * CF(0, 46, 0), 83.6, 28, 0.7, 0.9, PAL.cyan, Mat.Neon, false, "HaloOuterGlow")
	local halo1Offsets = {}
	for _, list in ipairs({ halo1Parts, halo1Glow }) do
		for _, pt in ipairs(list) do
			table.insert(halo1Offsets, { part = pt, rel = halo1Pivot.CFrame:ToObjectSpace(pt.CFrame) })
		end
	end

	local halo2Tilt = base * CF(0, 58, 0) * CFA(math.rad(22), 0, math.rad(-14))
	local halo2Parts = mkRing(haloGroup, halo2Tilt, 108, 32, 1.8, 1.4, PAL.brass, Mat.Metal, false, "HaloUpper")
	local halo2Glow = mkRing(haloGroup, halo2Tilt, 106.5, 32, 0.55, 0.7, PAL.amber, Mat.Neon, false, "HaloUpperGlow")
	local halo2Offsets = {}
	for _, list in ipairs({ halo2Parts, halo2Glow }) do
		for _, pt in ipairs(list) do
			table.insert(halo2Offsets, { part = pt, rel = halo2Tilt:ToObjectSpace(pt.CFrame) })
		end
	end

	-- Comms Mast + Rotating Navigation Beacons atop Dome
	mkCyl(f, base * CF(0, 96, 0) * CFA(0, 0, math.pi / 2), 34, 2.2, PAL.bone, false, Mat.Metal, 0, "CommsMast")
	mkCyl(f, base * CF(0, 114, 0) * CFA(0, 0, math.pi / 2), 16, 1.1, PAL.brass, false, Mat.Metal, 0, "CommsSpire")
	mkPart(f, base * CF(0, 122, 0), V(2.2, 2.2, 2.2), PAL.amber, false, Mat.Neon, 0, "ApexBeacon").Shape = Enum.PartType.Ball
	local beaconArm = mkPart(f, base * CF(0, 108, 0), V(26, 0.9, 1.2), PAL.slate, false, Mat.Metal, 0, "BeaconArm")
	local bL = mkNeon(f, base * CF(-13, 108, 0), V(1.4, 1.4, 1.4), PAL.cyan, "BeaconL")
	local bR = mkNeon(f, base * CF(13, 108, 0), V(1.4, 1.4, 1.4), PAL.amber, "BeaconR")
	bL.Shape = Enum.PartType.Ball
	bR.Shape = Enum.PartType.Ball
	mkLight(bL, PAL.cyan, 2.0, 58)
	mkLight(bR, PAL.amber, 2.0, 58)

	-- Panoramic Overhead Signage (North & South Concourse Portals)
	for _, zSide in ipairs({ -66, 66 }) do
		local bCF = base * CF(0, 15.5, zSide)
		mkBanner(
			f,
			bCF,
			38,
			6.4,
			"AETHERIA ORBITAL YARD",
			"CAPITAL DRYDOCKS  •  LINE S1  •  WHOLESALE +15%",
			PAL.cyan,
			true
		)
		for _, sx in ipairs({ -16, 16 }) do
			mkPart(f, base * CF(sx, 7.2, zSide), V(1.8, 14.4, 1.8), PAL.slate, true, Mat.Metal, 0, "SignPillar")
			mkNeon(f, base * CF(sx, 7.2, zSide + (zSide > 0 and 0.96 or -0.96)), V(0.28, 12, 0.14), PAL.amber, "SignPillarGlow")
		end
	end

	return {
		halo1Origin = base * CF(0, 46, 0),
		halo1Offsets = halo1Offsets,
		halo2Origin = halo2Tilt,
		halo2Offsets = halo2Offsets,
		beaconOrigin = base * CF(0, 108, 0),
		beaconArm = beaconArm,
		beaconL = bL,
		beaconR = bR,
	}
end

-- ============================================================
-- 2. 6 Open Ship Landing Pads (LandingPad_01..06)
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
		local yawCF = cfLook(padTop, center) -- local -Z points toward center concourse

		local padModel = Instance.new("Model")
		padModel.Name = string.format("LandingPad_%02d", i)
		padModel:SetAttribute("LandingPad", i)
		padModel:SetAttribute("PadName", string.format("PAD %02d", i))
		padModel.Parent = f

		-- Wide solid walkway ramp connecting pad back to Central Concourse (18 x 2 x 68)
		local rampCenter = V(center.X + dir.X * 101, center.Y - 1, center.Z + dir.Z * 101)
		local rampCF = cfLook(rampCenter, center)
		mkPart(padModel, rampCF, V(18, 2, 68), PAL.slate, true, Mat.Metal, 0, "PadWalkway")
		mkPart(padModel, rampCF * CF(0, 1.03, 0), V(12, 0.08, 66), PAL.navy, false, Mat.Concrete, 0, "WalkwayCenter")
		for _, sx in ipairs({ -8.6, 8.6 }) do
			mkPart(padModel, rampCF * CF(sx, 2.2, 0), V(0.7, 2.6, 62), PAL.slate, true, Mat.Metal, 0, "WalkwayRail")
			mkPart(padModel, rampCF * CF(sx, 3.6, 0), V(0.9, 0.22, 62), PAL.brass, true, Mat.Metal, 0, "WalkwayRailCap")
			mkNeon(padModel, rampCF * CF(sx * 0.72, 1.08, 0), V(0.24, 0.08, 62), i % 2 == 0 and PAL.amber or PAL.cyan, "WalkwayStrip")
		end

		-- Solid 48 x 2.5 x 48 landing deck (top flush at center.Y)
		local deck = mkPart(padModel, yawCF * CF(0, -1.25, 0), V(48, 2.5, 48), PAL.navy, true, Mat.Metal, 0, "PadDeck")
		deck:SetAttribute("LandingPad", i)
		deck:SetAttribute("PadName", string.format("PAD %02d", i))
		padModel.PrimaryPart = deck

		-- Underslung support keel
		mkPart(padModel, yawCF * CF(0, -4.5, 0), V(32, 4, 32), PAL.slate, false, Mat.Metal, 0, "PadKeel")
		mkPart(padModel, yawCF * CF(0, -7.2, 0), V(18, 1.8, 18), PAL.brass, false, Mat.Metal, 0, "PadThrusterRing")

		-- Glowing cyan/amber landing target rings & directional chevrons
		local ringCol = i % 2 == 0 and PAL.amber or PAL.cyan
		mkRing(padModel, yawCF * CF(0, 0.08, 0), 17, 16, 0.55, 0.1, ringCol, Mat.Neon, false, "TargetRingOuter")
		mkRing(padModel, yawCF * CF(0, 0.09, 0), 10.5, 16, 0.35, 0.1, PAL.bone, Mat.Neon, false, "TargetRingInner")
		mkPart(padModel, yawCF * CF(0, 0.08, 0), V(10, 0.08, 1.6), PAL.amber, false, Mat.Neon, 0, "PadMarkCross1")
		mkPart(padModel, yawCF * CF(0, 0.08, 0), V(1.6, 0.08, 10), PAL.amber, false, Mat.Neon, 0, "PadMarkCross2")

		-- Directional chevrons pointing outward to open space (+Z in yawCF)
		for _, czOff in ipairs({ 13, 19 }) do
			mkPart(padModel, yawCF * CF(-2.4, 0.09, czOff) * CFA(0, math.rad(32), 0), V(5.2, 0.08, 0.55), PAL.cyan, false, Mat.Neon, 0, "ChevronL")
			mkPart(padModel, yawCF * CF(2.4, 0.09, czOff) * CFA(0, math.rad(-32), 0), V(5.2, 0.08, 0.55), PAL.cyan, false, Mat.Neon, 0, "ChevronR")
		end

		-- Corner safety bollards & beacon lights
		for _, sx in ipairs({ -22, 22 }) do
			for _, sz in ipairs({ -22, 22 }) do
				mkPart(padModel, yawCF * CF(sx, 1.5, sz), V(1.8, 3.0, 1.8), PAL.bone, true, Mat.Metal, 0, "Bollard")
				mkPart(padModel, yawCF * CF(sx, 0.7, sz), V(2.0, 0.45, 2.0), PAL.brass, false, Mat.Metal, 0, "BollardBase")
				local lamp = mkNeon(padModel, yawCF * CF(sx, 3.2, sz), V(1.1, 0.55, 1.1), ringCol, "BollardLight")
				if sx > 0 and sz > 0 then
					mkLight(lamp, ringCol, 1.3, 36)
				end
			end
		end

		-- Pad number placard facing incoming pilots from concourse (-Z side of pad)
		local pSignCF = yawCF * CF(0, 6.2, -23.2)
		mkPart(padModel, yawCF * CF(-6.5, 3.2, -23.2), V(0.8, 6.4, 0.8), PAL.slate, true, Mat.Metal, 0, "SignPostL")
		mkPart(padModel, yawCF * CF(6.5, 3.2, -23.2), V(0.8, 6.4, 0.8), PAL.slate, true, Mat.Metal, 0, "SignPostR")
		mkBanner(padModel, pSignCF, 14, 3.4, string.format("PAD %02d", i), "OPEN LANDING BAY", ringCol, true)
	end
	return coords
end

-- ============================================================
-- 3. 4 Mega Capital Drydocks (Bays 13..16) + Aetheria Registry
-- ============================================================
local function buildCapitalDrydocks(root, center, signal)
	local f = Instance.new("Folder")
	f.Name = "CapitalDrydocks"
	f.Parent = root
	local cx, cy, cz = center.X, center.Y, center.Z

	-- Central bridge spine from Concourse North edge (cz - 70) to Registry Promenade (cz - 115)
	mkPart(f, CF(cx, cy - 1, cz - 92.5), V(26, 2, 52), PAL.slate, true, Mat.Metal, 0, "RegistrySpine")
	for _, sx in ipairs({ -12.4, 12.4 }) do
		mkPart(f, CF(cx + sx, cy + 1.8, cz - 92.5), V(0.9, 3.6, 50), PAL.navy, true, Mat.Metal, 0, "SpineRail")
		mkNeon(f, CF(cx + sx * 0.85, cy + 0.08, cz - 92.5), V(0.3, 0.08, 50), PAL.cyan, "SpineGlow")
	end

	-- Cross-promenade walkway connecting all 4 capital bays at Z = cz - 115
	mkPart(f, CF(cx, cy - 1, cz + REGISTRY_Z_OFFSET), V(330, 2, 22), PAL.slate, true, Mat.Metal, 0, "CapitalPromenade")
	mkPart(f, CF(cx, cy + 0.04, cz + REGISTRY_Z_OFFSET), V(324, 0.08, 12), PAL.navy, false, Mat.Concrete, 0, "PromenadeInlay")
	for _, sz in ipairs({ -10.4, 10.4 }) do
		mkNeon(f, CF(cx, cy + 0.08, cz + REGISTRY_Z_OFFSET + sz * 0.82), V(320, 0.08, 0.25), PAL.amber, "PromenadeStrip")
	end

	-- Aetheria Bay Registry Gantry Platform (overlooking Bays 13..16)
	local regBase = CF(cx, cy, cz + REGISTRY_Z_OFFSET)
	mkPart(f, regBase * CF(0, 0.12, 0), V(32, 0.24, 24), PAL.bone, true, Mat.Metal, 0, "RegistryPlatform")
	for _, sx in ipairs({ -13, 13 }) do
		mkPart(f, regBase * CF(sx, 7.5, -8), V(1.6, 15, 1.6), PAL.slate, true, Mat.Metal, 0, "RegPillar")
		mkNeon(f, regBase * CF(sx, 7.5, -7.1), V(0.24, 12, 0.16), PAL.cyan, "RegPillarGlow")
	end
	mkPart(f, regBase * CF(0, 14.5, -4), V(30, 1.2, 11), PAL.navy, false, Mat.Metal, 0, "RegCanopy")
	mkBanner(
		f,
		regBase * CF(0, 11.4, -7.2),
		26,
		4.4,
		"AETHERIA CAPITAL REGISTRY",
		"CAPITAL BAYS 13–16  •  TITAN MEGA-YARD 17 (25×15×35)",
		PAL.cyan,
		true
	)
	local regPanel = buildDockPanel(f, regBase * CF(0, 0, 2.5), 100, "AETHERIA CAPITAL REGISTRY", "Open Capital Registry", signal)

	-- Build 4 Mega Capital Drydocks (13..16)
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

		-- Bridge stub connecting cross-promenade (cz - 115) to bay deck south edge (bz + 37 = cz - 138)
		mkPart(bm, CF(bx, cy - 1, cz - 127), V(22, 2, 28), PAL.slate, true, Mat.Metal, 0, "BayBridge")
		mkNeon(bm, CF(bx - 9, cy + 0.08, cz - 127), V(0.24, 0.08, 26), accent, "BridgeStripL")
		mkNeon(bm, CF(bx + 9, cy + 0.08, cz - 127), V(0.24, 0.08, 26), accent, "BridgeStripR")

		-- Solid 56 x 2 x 74 bay deck slab (top flush at cy)
		mkPart(bm, CF(bx, cy - 1, bz), V(56, 2, 74), PAL.navy, true, Mat.Metal, 0, "BayDeckSlab")
		mkPart(bm, CF(bx, cy - 4.5, bz), V(50, 5, 68), PAL.slate, false, Mat.Metal, 0, "BayKeel")

		-- BuildGrid 45 x 0.4 x 63 (15 x 21 cells x 3 studs, X in [-7,7], Y in [0,10], Z in [-10,10])
		local grid = mkPart(bm, CF(bx, cy + 0.2, bz), V(45, 0.4, 63), PAL.navy, true, Mat.Metal, 0, "BuildGrid")
		grid:SetAttribute("CapitalBay", bayIndex)
		grid:SetAttribute("GridX", 7)
		grid:SetAttribute("GridY", 10)
		grid:SetAttribute("GridZ", 10)

		-- Crisp glowing cyan grid lines
		for gx = -7.5, 7.5, 1 do
			local isEdge = (gx == -7.5 or gx == 7.5)
			mkNeon(bm, CF(bx + gx * 3, cy + 0.42, bz), V(isEdge and 0.16 or 0.06, 0.04, 63), isEdge and PAL.cyan or "2f7f8c", "GridLineZ")
		end
		for gz = -10.5, 10.5, 1 do
			local isEdge = (gz == -10.5 or gz == 10.5)
			mkNeon(bm, CF(bx, cy + 0.42, bz + gz * 3), V(45, 0.04, isEdge and 0.16 or 0.06), isEdge and PAL.cyan or "2f7f8c", "GridLineX")
		end

		-- Colossal side gantry frames, overhead crane beams & floodlight bars
		for _, s in ipairs({ -1, 1 }) do
			local gx = bx + s * 26.5
			for k = 0, 4 do
				local gz = bz - 32 + k * 16
				mkPart(bm, CF(gx, cy + 20, gz), V(3.2, 40, 2.8), PAL.slate, true, Mat.Metal, 0, "GantryPillar")
				mkPart(bm, CF(gx - s * 1.4, cy + 33, gz) * CFA(0, 0, s * math.rad(36)), V(2.0, 12, 1.8), PAL.bone, false, Mat.Metal, 0, "GantryBrace")
				mkNeon(bm, CF(gx - s * 1.68, cy + 16, gz), V(0.18, 26, 0.45), accent, "GantryGlow")
				mkPart(bm, CF(gx, cy + 4, gz), V(3.6, 8, 3.2), PAL.brass, true, Mat.Metal, 0, "GantryFoot")
			end
			-- Upper longitudinal crane rail
			mkPart(bm, CF(gx, cy + 39.5, bz), V(3.8, 2.4, 74), PAL.navy, true, Mat.Metal, 0, "CraneRail")
			-- Floodlight bars
			for _, fz in ipairs({ bz - 22, bz, bz + 22 }) do
				local fl = mkNeon(bm, CF(bx + s * 22.5, cy + 36.2, fz), V(1.6, 0.5, 10), "fff0d4", "Floodlight")
				mkLight(fl, "ffe8c8", 1.8, 65)
			end
			-- Hazard chevrons along deck sides
			for j = 0, 9 do
				local hz = bz - 28 + j * 6.2
				mkPart(bm, CF(bx + s * 24.4, cy + 0.08, hz) * CFA(0, s * math.rad(28), 0), V(2.2, 0.08, 1.2), PAL.amber, false, Mat.Metal, 0, "HazardChevron")
			end
		end

		-- Overhead cross crane beams & suspended trolley
		for _, czBeam in ipairs({ bz - 24, bz, bz + 24 }) do
			mkPart(bm, CF(bx, cy + 40, czBeam), V(56, 2.4, 2.6), PAL.brass, false, Mat.Metal, 0, "OverheadBeam")
		end
		mkPart(bm, CF(bx - 8, cy + 38, bz), V(7, 2.2, 4.5), PAL.slate, false, Mat.Metal, 0, "CraneTrolley")
		mkPart(bm, CF(bx - 8, cy + 33.5, bz), V(0.35, 8, 0.35), PAL.bone, false, Mat.Metal, 0, "CraneCable")
		mkPart(bm, CF(bx - 8, cy + 29, bz), V(3.2, 1.4, 1.8), PAL.amber, false, Mat.Metal, 0, "CraneHook")

		-- North Portal Arch & Sliding Dual-Leaf Pressure Shield Gate (facing -Z)
		local gateZ = bz - 36.2
		mkPart(bm, CF(bx, cy + 38, gateZ), V(52, 4.6, 3.2), PAL.bone, true, Mat.Metal, 0, "GateHeader")
		mkPart(bm, CF(bx, cy + 19, gateZ) * CF(-25, 0, 0), V(4.2, 38, 3.8), PAL.bone, true, Mat.Metal, 0, "GateJambL")
		mkPart(bm, CF(bx, cy + 19, gateZ) * CF(25, 0, 0), V(4.2, 38, 3.8), PAL.bone, true, Mat.Metal, 0, "GateJambR")

		local shield = mkPart(bm, CF(bx, cy + 18, gateZ + 0.6), V(46, 36, 0.28), PAL.cyan, true, Mat.Glass, 0.88, "ShieldGlass")
		shield:SetAttribute("ShieldBay", bayIndex)

		local leaves = {}
		for _, dir in ipairs({ -1, 1 }) do
			local leafY = cy + 18 + dir * 9.0
			local door = mkPart(bm, CF(bx, leafY, gateZ - 0.1), V(46, 18, 0.82), PAL.steel, true, Mat.Metal, 0, "GateLeaf")
			door:SetAttribute("GateBay", bayIndex)
			door:SetAttribute("Direction", dir)
			local edge = mkNeon(bm, CF(bx, leafY - dir * 8.65, gateZ - 0.1), V(45.2, 0.34, 1.08), PAL.amber, "GateEdge")
			edge:SetAttribute("GateBay", bayIndex)
			edge:SetAttribute("Direction", dir)
			edge:SetAttribute("Edge", true)
			table.insert(leaves, { door, edge, dir })
			for j = 1, 3 do
				local stripe = mkPart(bm, CF(bx, leafY + (j - 2) * 4.5, gateZ - 0.1), V(45.2, 0.22, 0.96), PAL.navy, false, Mat.Metal, 0, "GateStripe")
				stripe:SetAttribute("GateBay", bayIndex)
				stripe:SetAttribute("Direction", dir)
				table.insert(leaves, { stripe, nil, dir })
			end
		end

		-- Bay Signs + Status Label (LabelBay = i, initialized "VACANT")
		mkSign(bm, CF(bx, cy + 38.2, gateZ - 1.7), 24, 3.2, "AETHERIA  /  CAPITAL BAY " .. tag, Enum.NormalId.Front, PAL.navy, PAL.bone)
		mkSign(bm, CF(bx, cy + 28, bz + 36.2), 20, 4.4, "BAY " .. tag, Enum.NormalId.Back, PAL.bone, PAL.navy)
		local statusLbl = mkSign(bm, CF(bx, cy + 22.8, bz + 36.2), 20, 2.8, "VACANT", Enum.NormalId.Back, accent, PAL.navy)
		statusLbl:SetAttribute("LabelBay", bayIndex)
		-- Support frame for south bay archway
		for _, s in ipairs({ -1, 1 }) do
			mkPart(bm, CF(bx + s * 11, cy + 12, bz + 36.2), V(1.2, 24, 1.2), PAL.slate, true, Mat.Metal, 0, "SouthArchPost")
		end
		mkPart(bm, CF(bx, cy + 25.5, bz + 36.2), V(24, 8, 0.6), PAL.slate, false, Mat.Metal, 0, "SouthArchHeader")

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

	-- ============================================================
	-- 3b. Titan Mega-Yard (Bay 17) & Ceremonial Causeway Bridge
	-- ============================================================
	-- Grand ceremonial causeway bridge (width = 24) from Capital Promenade (cz - 115)
	-- straight down the 34-stud central avenue between Bay 14 (east edge cx - 17) and
	-- Bay 15 (west edge cx + 17) to Titan Bay 17 south deck edge (cz - 243).
	local tbz = cz + TITAN_Z_OFFSET
	local tby = cy + 0.4
	local causewayStartZ = cz + REGISTRY_Z_OFFSET -- cz - 115
	local causewayEndZ = tbz + 62 -- cz - 243 (31 studs clear north of Bays 13..16 at cz - 212)
	local causewayMidZ = (causewayStartZ + causewayEndZ) * 0.5
	local causewayLen = causewayStartZ - causewayEndZ -- 128 studs
	mkPart(f, CF(cx, cy - 1.02, causewayMidZ), V(24, 2, causewayLen), PAL.navy, true, Mat.Metal, 0, "TitanCauseway")
	local openStartZ = cz - 127.5
	local openLen = openStartZ - causewayEndZ -- 115.5 studs north of Registry platform
	local openMidZ = (openStartZ + causewayEndZ) * 0.5
	mkPart(f, CF(cx, cy + 0.02, openMidZ), V(16, 0.06, openLen), PAL.slate, false, Mat.Concrete, 0, "CausewayInlay")
	mkPart(f, CF(cx, cy + 0.04, openMidZ), V(0.9, 0.06, openLen - 2), PAL.gold, false, Mat.Metal, 0, "CausewayCenterGold")
	for _, s in ipairs({ -1, 1 }) do
		mkPart(f, CF(cx + s * 11.55, cy + 1.8, openMidZ), V(0.9, 3.6, openLen), PAL.navy, true, Mat.Metal, 0, "CausewayRail")
		mkPart(f, CF(cx + s * 11.55, cy + 3.7, openMidZ), V(1.1, 0.24, openLen), PAL.gold, true, Mat.Metal, 0, "CausewayRailCap")
		mkNeon(f, CF(cx + s * 10.6, cy + 0.08, openMidZ), V(0.3, 0.08, openLen - 1), PAL.gold, "CausewayGoldStrip")
		mkNeon(f, CF(cx + s * 9.8, cy + 0.08, openMidZ), V(0.24, 0.08, openLen - 1), PAL.cyan, "CausewayCyanStrip")
	end
	-- Ceremonial guide arches along the open avenue leading to Titan Mega-Yard 17
	for _, az in ipairs({ cz - 150, cz - 175, cz - 200, cz - 225 }) do
		for _, s in ipairs({ -1, 1 }) do
			mkPart(f, CF(cx + s * 11.4, cy + 9, az), V(1.1, 18, 1.4), PAL.bone, true, Mat.Metal, 0, "CausewayArchPost")
			mkNeon(f, CF(cx + s * 10.8, cy + 9.5, az), V(0.18, 14, 0.28), PAL.gold, "CausewayArchGlow")
		end
		mkPart(f, CF(cx, cy + 18.2, az), V(24.0, 1.2, 1.6), PAL.slate, false, Mat.Metal, 0, "CausewayArchBeam")
		mkNeon(f, CF(cx, cy + 17.55, az), V(21.4, 0.2, 0.36), PAL.cyan, "CausewayArchTrim")
	end

	-- Titan Mega-Yard 17 Model (25 x 15 x 35 cells x 3 studs = 75 x 45 x 105 interior)
	local tm = Instance.new("Model")
	tm.Name = "CapitalBay_17"
	tm.Parent = f

	-- Colossal 92 x 2.5 x 124 deck slab (top flush at cy) + heavy underslung keel
	mkPart(tm, CF(cx, cy - 1.25, tbz), V(92, 2.5, 124), PAL.navy, true, Mat.Metal, 0, "BayDeckSlab")
	mkPart(tm, CF(cx, cy - 6.5, tbz), V(82, 8, 114), PAL.slate, false, Mat.Metal, 0, "BayKeel")
	mkPart(tm, CF(cx, cy - 13.5, tbz), V(58, 6, 96), PAL.navy, false, Mat.Metal, 0, "TitanLowerKeel")
	for _, s in ipairs({ -1, 1 }) do
		mkPart(tm, CF(cx + s * 42.5, cy - 2.6, tbz), V(2.0, 1.2, 120), PAL.gold, false, Mat.Metal, 0, "DeckGoldTrim")
		mkNeon(tm, CF(cx + s * 45.6, cy - 0.9, tbz), V(0.32, 0.28, 118), PAL.gold, "DeckSideBeacon")
	end

	-- BuildGrid 75 x 0.4 x 105 (25 x 35 cells x 3 studs, X in [-12,12], Y in [0,14], Z in [-17,17])
	local tGrid = mkPart(tm, CF(cx, cy + 0.2, tbz), V(75, 0.4, 105), PAL.navy, true, Mat.Metal, 0, "BuildGrid")
	tGrid:SetAttribute("CapitalBay", TITAN_BAY_INDEX)
	tGrid:SetAttribute("BayIndex", TITAN_BAY_INDEX)
	tGrid:SetAttribute("Bay", TITAN_BAY_INDEX)
	tGrid:SetAttribute("GridBay", TITAN_BAY_INDEX)
	tGrid:SetAttribute("GridX", 12)
	tGrid:SetAttribute("GridY", 14)
	tGrid:SetAttribute("GridZ", 17)
	tGrid:SetAttribute("CenterOffsetY", 1.7)

	-- Crisp glowing gold/cyan grid lines (step 1 on outer border, step 2 interior)
	local gxLines = { -12.5, -11.5, -9.5, -7.5, -5.5, -3.5, -1.5, 1.5, 3.5, 5.5, 7.5, 9.5, 11.5, 12.5 }
	for _, gx in ipairs(gxLines) do
		local isEdge = (gx == -12.5 or gx == 12.5)
		local isBorder = (gx == -11.5 or gx == 11.5)
		local col = isEdge and PAL.gold or (isBorder and PAL.cyan or "2f7f8c")
		local w = isEdge and 0.22 or (isBorder and 0.1 or 0.07)
		mkNeon(tm, CF(cx + gx * 3, cy + 0.42, tbz), V(w, 0.04, 105), col, "GridLineZ")
	end
	local gzLines = { -17.5, -16.5, -15.5, -13.5, -11.5, -9.5, -7.5, -5.5, -3.5, -1.5, 1.5, 3.5, 5.5, 7.5, 9.5, 11.5, 13.5, 15.5, 16.5, 17.5 }
	for _, gz in ipairs(gzLines) do
		local isEdge = (gz == -17.5 or gz == 17.5)
		local isBorder = (gz == -16.5 or gz == 16.5)
		local col = isEdge and PAL.gold or (isBorder and PAL.cyan or "2f7f8c")
		local w = isEdge and 0.22 or (isBorder and 0.1 or 0.07)
		mkNeon(tm, CF(cx, cy + 0.42, tbz + gz * 3), V(75, 0.04, w), col, "GridLineX")
	end

	-- Colossal gold/titanium cathedral gantry arches (height = 58 studs)
	for _, s in ipairs({ -1, 1 }) do
		local gx = cx + s * 43.5
		for k = 0, 5 do
			local gz = tbz - 55 + k * 22
			mkPart(tm, CF(gx, cy + 29, gz), V(4.0, 58, 3.8), PAL.bone, true, Mat.Metal, 0, "GantryPillar")
			mkPart(tm, CF(gx, cy + 16, gz), V(4.5, 18, 4.3), PAL.slate, false, Mat.Metal, 0, "GantryButtress")
			mkPart(tm, CF(gx, cy + 5, gz), V(4.8, 10, 4.6), PAL.gold, true, Mat.Metal, 0, "GantryFoot")
			mkPart(tm, CF(gx - s * 2.2, cy + 49, gz) * CFA(0, 0, s * math.rad(34)), V(2.6, 16, 2.4), PAL.gold, false, Mat.Metal, 0, "GantryBrace")
			mkNeon(tm, CF(gx - s * 2.15, cy + 26, gz), V(0.24, 38, 0.6), k % 2 == 0 and PAL.gold or PAL.cyan, "GantryGlow")
		end
		-- Upper longitudinal crane rail
		mkPart(tm, CF(gx, cy + 57.5, tbz), V(4.6, 3.0, 122), PAL.navy, true, Mat.Metal, 0, "CraneRail")
		mkNeon(tm, CF(gx - s * 2.38, cy + 57.5, tbz), V(0.22, 0.45, 118), PAL.gold, "CraneRailGlow")
		-- Floodlights with PointLight
		for _, fz in ipairs({ tbz - 36, tbz, tbz + 36 }) do
			local fl = mkNeon(tm, CF(cx + s * 39.2, cy + 53.5, fz), V(2.0, 0.65, 14), "fff4dc", "Floodlight")
			mkLight(fl, "ffe8c8", 2.4, 95)
		end
		-- Hazard chevrons along deck sides (between BuildGrid ±37.5 and gantry feet ±41.1)
		for j = 0, 14 do
			local hz = tbz - 49 + j * 7.0
			mkPart(tm, CF(cx + s * 39.3, cy + 0.08, hz) * CFA(0, s * math.rad(28), 0), V(2.1, 0.08, 1.3), PAL.gold, false, Mat.Metal, 0, "HazardChevron")
		end
	end

	-- 4 overhead crane beams & suspended mega-trolley crane
	for _, bzBeam in ipairs({ tbz - 40, tbz - 14, tbz + 14, tbz + 40 }) do
		mkPart(tm, CF(cx, cy + 58, bzBeam), V(90, 3.2, 3.4), PAL.gold, false, Mat.Metal, 0, "OverheadBeam")
		mkNeon(tm, CF(cx, cy + 56.3, bzBeam), V(82, 0.24, 0.42), PAL.cyan, "BeamGlow")
	end
	mkPart(tm, CF(cx - 12, cy + 55.0, tbz - 6), V(11, 3.2, 7.0), PAL.slate, false, Mat.Metal, 0, "CraneTrolley")
	mkPart(tm, CF(cx - 12, cy + 53.2, tbz - 6), V(11.6, 0.8, 7.6), PAL.gold, false, Mat.Metal, 0, "CraneCollar")
	for _, ox in ipairs({ -2.4, 2.4 }) do
		mkPart(tm, CF(cx - 12 + ox, cy + 47.4, tbz - 6), V(0.45, 11, 0.45), PAL.bone, false, Mat.Metal, 0, "CraneCable")
	end
	mkPart(tm, CF(cx - 12, cy + 41.2, tbz - 6), V(6.8, 1.8, 2.8), PAL.gold, false, Mat.Metal, 0, "CraneHook")
	mkNeon(tm, CF(cx - 12, cy + 40.2, tbz - 6), V(5.2, 0.25, 0.8), PAL.amber, "CraneHookLight")

	-- Massive north portal arch (78 x 54 opening frame) at gateZ = tbz - 61.2
	local tGateZ = tbz - 61.2
	mkPart(tm, CF(cx, cy + 55.0, tGateZ), V(86, 6.0, 4.8), PAL.bone, true, Mat.Metal, 0, "GateHeader")
	mkPart(tm, CF(cx, cy + 58.3, tGateZ), V(87, 0.9, 5.2), PAL.gold, false, Mat.Metal, 0, "GateHeaderTrim")
	mkPart(tm, CF(cx - 40.0, cy + 29, tGateZ), V(6.0, 58, 5.2), PAL.bone, true, Mat.Metal, 0, "GateJambL")
	mkPart(tm, CF(cx + 40.0, cy + 29, tGateZ), V(6.0, 58, 5.2), PAL.bone, true, Mat.Metal, 0, "GateJambR")
	for _, s in ipairs({ -1, 1 }) do
		mkNeon(tm, CF(cx + s * 36.8, cy + 26, tGateZ - 2.65), V(0.32, 48, 0.24), PAL.gold, "GateJambGlow")
	end

	local tShield = mkPart(tm, CF(cx, cy + 26, tGateZ + 0.8), V(74, 52, 0.34), PAL.cyan, true, Mat.Glass, 0.88, "ShieldGlass")
	tShield:SetAttribute("ShieldBay", TITAN_BAY_INDEX)

	local tLeaves = {}
	for _, dir in ipairs({ -1, 1 }) do
		local leafY = cy + 26 + dir * 13.0
		local door = mkPart(tm, CF(cx, leafY, tGateZ - 0.1), V(74, 26, 1.1), PAL.steel, true, Mat.Metal, 0, "GateLeaf")
		door:SetAttribute("GateBay", TITAN_BAY_INDEX)
		door:SetAttribute("Direction", dir)
		door:SetAttribute("GateTravel", 52)
		local edge = mkNeon(tm, CF(cx, leafY - dir * 12.6, tGateZ - 0.1), V(73.2, 0.48, 1.38), PAL.gold, "GateEdge")
		edge:SetAttribute("GateBay", TITAN_BAY_INDEX)
		edge:SetAttribute("Direction", dir)
		edge:SetAttribute("GateTravel", 52)
		edge:SetAttribute("Edge", true)
		table.insert(tLeaves, { door, edge, dir })
		for j = 1, 3 do
			local stripe = mkPart(tm, CF(cx, leafY + (j - 2) * 6.5, tGateZ - 0.1), V(73.2, 0.3, 1.24), PAL.navy, false, Mat.Metal, 0, "GateStripe")
			stripe:SetAttribute("GateBay", TITAN_BAY_INDEX)
			stripe:SetAttribute("Direction", dir)
			stripe:SetAttribute("GateTravel", 52)
			table.insert(tLeaves, { stripe, nil, dir })
		end
	end

	-- Colossal glowing gold signage (North outer arch, South inner arch & dynamic status label)
	mkSign(tm, CF(cx, cy + 55.2, tGateZ - 2.6), 44, 4.6, "AETHERIA  /  TITAN MEGA-YARD 17", Enum.NormalId.Front, PAL.gold, PAL.navy)
	for _, s in ipairs({ -1, 1 }) do
		mkPart(tm, CF(cx + s * 28, cy + 20, tbz + 61.2), V(2.4, 40, 2.4), PAL.slate, true, Mat.Metal, 0, "SouthArchPost")
		mkNeon(tm, CF(cx + s * 26.6, cy + 20, tbz + 61.2), V(0.28, 36, 0.38), PAL.gold, "SouthArchGlow")
	end
	mkPart(tm, CF(cx, cy + 40.5, tbz + 61.2), V(58, 12.5, 1.2), PAL.slate, false, Mat.Metal, 0, "SouthArchHeader")
	mkPart(tm, CF(cx, cy + 47.0, tbz + 61.2), V(59, 0.8, 1.6), PAL.gold, false, Mat.Metal, 0, "SouthArchCrown")
	mkSign(tm, CF(cx, cy + 43.2, tbz + 61.9), 42, 5.2, "TITAN 17", Enum.NormalId.Back, PAL.gold, PAL.navy)
	mkSign(tm, CF(cx, cy + 38.4, tbz + 61.9), 48, 2.8, "25×15×35 SUPER-CAPITAL  •  3× PAYOUTS", Enum.NormalId.Back, PAL.cyan, PAL.navy)
	local tStatusLbl = mkSign(tm, CF(cx, cy + 34.4, tbz + 61.9), 34, 3.4, "LEASE: 2,500 SC", Enum.NormalId.Back, PAL.gold, PAL.navy)
	tStatusLbl:SetAttribute("LabelBay", TITAN_BAY_INDEX)

	-- Titan DockPanel terminal on south deck edge facing incoming pilot (+Z)
	local tTermPart = buildDockPanel(
		tm,
		CF(cx + 22, cy, tbz + 56),
		TITAN_BAY_INDEX,
		"TITAN MEGA-YARD 17",
		"Access Titan Terminal",
		signal,
		PAL.gold
	)

	bayMeta[TITAN_BAY_INDEX] = {
		center = V(cx, tby, tbz),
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

-- ============================================================
-- 4. 3 Orbital Commercial Terminals inside Central Concourse
-- ============================================================
local function buildCommercialTerminals(root, center)
	local f = Instance.new("Folder")
	f.Name = "CommercialTerminals"
	f.Parent = root
	local animatedProps = {}

	-- Helper for sculpted booth base + canopy
	local function boothShell(name, pos, lookTarget, accentHex, title, subtitle)
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = f
		local baseCF = cfLook(V(pos.X, center.Y, pos.Z), V(lookTarget.X, center.Y, lookTarget.Z))
		-- Plinth
		mkPart(m, baseCF * CF(0, 0.35, 0), V(12, 0.7, 7), PAL.navy, true, Mat.Metal, 0, "Plinth")
		mkPart(m, baseCF * CF(0, 0.74, 0), V(12.2, 0.1, 7.2), PAL.brass, false, Mat.Metal, 0, "PlinthTrim")
		mkNeon(m, baseCF * CF(0, 0.72, -3.55), V(11.4, 0.1, 0.12), accentHex, "BaseGlow")
		-- Rear housing & side pillars
		mkPart(m, baseCF * CF(0, 4.8, 1.8), V(10.6, 8.2, 2.2), PAL.slate, true, Mat.Metal, 0, "BoothBody")
		for _, sx in ipairs({ -5.3, 5.3 }) do
			mkPart(m, baseCF * CF(sx, 5.0, 0.4), V(1.1, 8.6, 4.6), PAL.bone, true, Mat.Metal, 0, "BoothPillar")
			mkNeon(m, baseCF * CF(sx, 5.0, -1.96), V(0.18, 7.6, 0.14), accentHex, "PillarGlow")
		end
		-- Canopy & marquee facing front (-Z in baseCF)
		mkPart(m, baseCF * CF(0, 9.4, -0.2), V(12.4, 1.0, 6.4), PAL.navy, true, Mat.Metal, 0, "Canopy")
		mkBanner(m, baseCF * CF(0, 10.6, -2.9), 12.2, 2.6, title, subtitle, accentHex, true)
		-- Counter ledge
		mkPart(m, baseCF * CF(0, 2.0, -0.8), V(9.2, 0.45, 2.2), PAL.slate, true, Mat.Metal, 0, "Counter")
		mkNeon(m, baseCF * CF(0, 2.24, -1.86), V(8.8, 0.08, 0.08), accentHex, "CounterGlow")
		return m, baseCF
	end

	-- 4a. CapitalFoundry (center + (-32, 4.5, -18))
	do
		local pos = center + V(-32, 4.5, -18)
		local m, bCF = boothShell("CapitalFoundryBooth", pos, center, PAL.cyan, "CAPITAL PARTS FOUNDRY", "140-BLOCK SHIPYARD CATALOG")
		local screen = mkPart(m, CF(pos), V(4.2, 4.8, 0.28), "0c1824", false, Mat.Glass, 0.1, "CapitalFoundry")
		screen.CFrame = bCF * CF(0, 4.5, 0)
		screen:SetAttribute("Commerce", "CAPITAL PARTS FOUNDRY")
		mkPrompt(screen, "Capital Parts Foundry", "Open Capital Foundry (100 Blocks)", 10, 0.16)
		mkLight(screen, PAL.cyan, 1.5, 22)
		-- 100-block mini holo display floating above booth roof
		local holoPivot = bCF * CF(0, 13.0, 0)
		local holo = {}
		local specs = {
			{ CF(0, 0, 0), V(2.4, 1.0, 3.6), PAL.cyan },
			{ CF(-1.8, -0.2, 0.4), V(1.1, 0.5, 2.0), PAL.amber },
			{ CF(1.8, -0.2, 0.4), V(1.1, 0.5, 2.0), PAL.amber },
			{ CF(0, 0.85, -0.6), V(1.2, 0.7, 1.4), PAL.bone },
			{ CF(0, 0, 2.2), V(1.6, 0.8, 0.8), PAL.cyan },
		}
		for _, sp in ipairs(specs) do
			local pt = mkPart(m, holoPivot * sp[1], sp[2], sp[3], false, Mat.Neon, 0.25, "HoloBlock")
			table.insert(holo, { part = pt, rel = sp[1] })
		end
		table.insert(animatedProps, { origin = holoPivot, items = holo, speed = 0.7 })
	end

	-- 4b. ArmoryTerminal (center + (32, 4.5, -18))
	do
		local pos = center + V(32, 4.5, -18)
		local m, bCF = boothShell("ArmoryTerminalBooth", pos, center, PAL.crimson, "ARMORY & TURRET LAB", "CAPITAL WEAPONS & SHIELDS")
		local screen = mkPart(m, CF(pos), V(4.2, 4.8, 0.28), "1e1010", false, Mat.Glass, 0.1, "ArmoryTerminal")
		screen.CFrame = bCF * CF(0, 4.5, 0)
		screen:SetAttribute("Commerce", "ARMORY & TURRET LAB")
		mkPrompt(screen, "Armory & Turret Lab", "Open Armory & Turret Lab", 10, 0.16)
		mkLight(screen, PAL.crimson, 1.4, 22)
		-- Sculpted turret display mockup rotating atop canopy
		local tPivot = bCF * CF(0, 12.6, 0)
		local tItems = {
			{ part = mkCyl(m, tPivot * CF(0, -0.8, 0) * CFA(0, 0, math.pi / 2), 1.4, 2.8, PAL.navy, false, Mat.Metal, 0, "TurretRing"), rel = CF(0, -0.8, 0) * CFA(0, 0, math.pi / 2) },
			{ part = mkPart(m, tPivot * CF(0, 0.2, 0.2), V(2.4, 1.3, 2.8), PAL.slate, false, Mat.Metal, 0, "TurretBody"), rel = CF(0, 0.2, 0.2) },
			{ part = mkPart(m, tPivot * CF(-0.6, 0.25, -2.2), V(0.36, 0.36, 3.2), PAL.bone, false, Mat.Metal, 0, "BarrelL"), rel = CF(-0.6, 0.25, -2.2) },
			{ part = mkPart(m, tPivot * CF(0.6, 0.25, -2.2), V(0.36, 0.36, 3.2), PAL.bone, false, Mat.Metal, 0, "BarrelR"), rel = CF(0.6, 0.25, -2.2) },
			{ part = mkNeon(m, tPivot * CF(-0.6, 0.25, -3.8), V(0.28, 0.28, 0.25), PAL.crimson, "MuzzleL"), rel = CF(-0.6, 0.25, -3.8) },
			{ part = mkNeon(m, tPivot * CF(0.6, 0.25, -3.8), V(0.28, 0.28, 0.25), PAL.crimson, "MuzzleR"), rel = CF(0.6, 0.25, -3.8) },
		}
		table.insert(animatedProps, { origin = tPivot, items = tItems, speed = -0.55 })
	end

	-- 4c. OrbitalExchange (center + (0, 4.5, 28))
	do
		local pos = center + V(0, 4.5, 28)
		local m, bCF = boothShell("OrbitalExchangeBooth", pos, center, PAL.emerald, "GRAND COFFEE EXCHANGE", "+15% WHOLESALE BONUS")
		local screen = mkPart(m, CF(pos), V(4.2, 4.8, 0.28), "0c1e16", false, Mat.Glass, 0.1, "OrbitalExchange")
		screen.CFrame = bCF * CF(0, 4.5, 0)
		screen:SetAttribute("Commerce", "GRAND COFFEE EXCHANGE +15%")
		mkPrompt(screen, "Grand Coffee Exchange (+15%)", "Open Wholesale Exchange (+15%)", 10, 0.16)
		mkLight(screen, PAL.emerald, 1.5, 24)
		-- Floating emerald/brass market holo crystal
		local ePivot = bCF * CF(0, 13.4, 0)
		local eItems = {
			{ part = mkPart(m, ePivot * CFA(0.6, 0.4, 0.6), V(2.0, 2.0, 2.0), PAL.emerald, false, Mat.Neon, 0.2, "ExchangeCrystal"), rel = CFA(0.6, 0.4, 0.6) },
			{ part = mkPart(m, ePivot * CFA(-0.4, 0.9, 0.3), V(2.7, 0.16, 2.7), PAL.brass, false, Mat.Metal, 0, "ExchangeHalo"), rel = CFA(-0.4, 0.9, 0.3) },
		}
		table.insert(animatedProps, { origin = ePivot, items = eItems, speed = 0.85 })
	end

	return animatedProps
end

-- ============================================================
-- 5. Line S1 Shuttle Pads & Sculpted Panoramic Shuttle Bus
-- ============================================================
local function buildShuttlePad(parent, name, pos, faceDir, destLabel, quickName, quickAction, quickDest, kioskZSign)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	local baseCF = cfLook(pos, pos + faceDir)

	-- Solid 22 x 1 x 28 pad platform (top flush at pos.Y)
	mkPart(m, baseCF * CF(0, -0.5, 0), V(22, 1, 28), PAL.navy, true, Mat.Metal, 0, "ShuttleDeck")
	mkPart(m, baseCF * CF(0, -2.0, 0), V(18, 2, 24), PAL.slate, false, Mat.Metal, 0, "ShuttleKeel")

	-- Glowing boarding chevrons along deck centerline
	for _, zOff in ipairs({ -8, -4, 0, 4, 8 }) do
		mkNeon(m, baseCF * CF(-2.2, 0.05, zOff) * CFA(0, math.rad(30), 0), V(3.8, 0.06, 0.3), PAL.cyan, "BoardChevL")
		mkNeon(m, baseCF * CF(2.2, 0.05, zOff) * CFA(0, math.rad(-30), 0), V(3.8, 0.06, 0.3), PAL.cyan, "BoardChevR")
	end
	for _, sx in ipairs({ -10.5, 10.5 }) do
		mkNeon(m, baseCF * CF(sx, 0.06, 0), V(0.32, 0.08, 26), PAL.amber, "PadEdgeGlow")
	end

	-- Sleek canopy arch spanning the shuttle pad
	for _, sx in ipairs({ -10.2, 10.2 }) do
		for _, sz in ipairs({ -9, 9 }) do
			mkPart(m, baseCF * CF(sx, 6.2, sz), V(1.1, 12.4, 1.1), PAL.bone, true, Mat.Metal, 0, "CanopyPost")
			mkNeon(m, baseCF * CF(sx * 0.9, 6.2, sz), V(0.18, 10.4, 0.18), PAL.cyan, "CanopyGlow")
		end
	end
	mkPart(m, baseCF * CF(0, 12.6, 0), V(22.4, 0.9, 22), PAL.slate, false, Mat.Metal, 0, "CanopyRoof")
	mkPart(m, baseCF * CF(0, 12.1, 0), V(18, 0.25, 18), PAL.glass, false, Mat.Glass, 0.55, "CanopySkylight")

	-- Live departure board SurfaceGui
	local _, labels = mkBanner(m, baseCF * CF(0, 14.5, -10.6), 18, 3.4, "LINE S1  •  TO " .. destLabel, "NEXT DEPARTURE  --", PAL.cyan, true)

	-- Quick-transfer kiosk (placed cleanly on arrival corner clear of docked shuttle)
	local kSign = kioskZSign or 1
	local kCF = baseCF * CF(-10.8 * kSign, 0, 12.2 * kSign)
	mkPart(m, kCF * CF(0, 2.2, 0), V(2.6, 4.4, 1.2), PAL.slate, true, Mat.Metal, 0, "QuickKioskBody")
	mkPart(m, kCF * CF(0, 4.5, 0), V(2.8, 0.4, 1.4), PAL.brass, false, Mat.Metal, 0, "QuickKioskCap")
	local qScreen = mkPart(m, kCF * CF(0, 3.0, 0.68 * kSign), V(2.1, 2.2, 0.18), PAL.navy, false, Mat.Glass, 0.12, quickName)
	qScreen:SetAttribute("QuickTransfer", quickDest)
	local qPrompt = mkPrompt(qScreen, "Line S1 Express", quickAction, 12, 0.16)
	qPrompt.Triggered:Connect(function(pl)
		M.quickTransfer(pl, quickDest)
	end)
	mkLight(qScreen, PAL.amber, 1.0, 14)

	return labels
end

local function buildShuttleVehicle(parent, startCF)
	local shuttle = Instance.new("Model")
	shuttle.Name = "LineS1_Shuttle"
	shuttle.Parent = parent

	-- Anchored PrimaryPart chassis moved smoothly via PivotTo
	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = V(16, 0.9, 24)
	chassis.CFrame = startCF
	chassis.Color = C(PAL.navy)
	chassis.Material = Mat.Metal
	chassis.Anchored = true
	chassis.CanCollide = true
	chassis.CanTouch = false
	chassis.CanQuery = true
	chassis.Parent = shuttle
	shuttle.PrimaryPart = chassis

	-- Hull deck & aerodynamic outer shell (~18 x 9 x 28)
	mkShuttlePart(shuttle, chassis, CF(0, -0.65, 0), V(17.4, 0.45, 26), PAL.slate, Mat.Metal, 0, false, "BellyPan")
	mkShuttlePart(shuttle, chassis, CF(0, -0.5, 0), V(18, 0.35, 27.6), PAL.brass, Mat.Metal, 0, false, "SkirtTrim")
	-- Rounded aerodynamic nose (-Z) & tail (+Z)
	mkShuttlePart(shuttle, chassis, CF(0, 2.2, -13.1) * CFA(math.rad(-22), 0, 0), V(16.6, 5.2, 2.4), PAL.bone, Mat.Metal, 0, true, "NoseCone")
	mkShuttlePart(shuttle, chassis, CF(0, 4.4, -12.6) * CFA(math.rad(-35), 0, 0), V(15.2, 2.6, 1.4), PAL.glass, Mat.Glass, 0.45, false, "Windshield")
	mkShuttlePart(shuttle, chassis, CF(0, 1.2, -14.2), V(14, 0.55, 0.35), PAL.amber, Mat.Neon, 0, false, "HeadlightBar")
	mkShuttlePart(shuttle, chassis, CF(0, 2.8, 12.8), V(16.8, 6.2, 2.0), PAL.bone, Mat.Metal, 0, true, "TailBulkhead")

	-- Roof fairing
	mkShuttlePart(shuttle, chassis, CF(0, 7.6, 0), V(17.2, 1.1, 25.8), PAL.bone, Mat.Metal, 0, true, "Roof")
	mkShuttlePart(shuttle, chassis, CF(0, 8.2, 0), V(13.8, 0.45, 21), PAL.brass, Mat.Metal, 0, false, "RoofCrown")
	mkShuttlePart(shuttle, chassis, CF(0, 8.25, 0), V(9.0, 0.35, 16), PAL.glass, Mat.Glass, 0.42, false, "RoofSkylight")
	-- Warm interior cabin lights
	for _, z in ipairs({ -7, 0, 7 }) do
		local il = mkShuttlePart(shuttle, chassis, CF(0, 6.9, z), V(10.5, 0.2, 1.4), "ffe4be", Mat.Neon, 0, false, "CabinLight")
		mkLight(il, "ffe4be", 1.2, 24)
	end

	-- Panoramic glass side walls with structural ribs (open doorway gaps left-rear & right-rear)
	for _, sx in ipairs({ -8.6, 8.6 }) do
		mkShuttlePart(shuttle, chassis, CF(sx, 1.2, 0), V(0.55, 2.4, 24.4), PAL.slate, Mat.Metal, 0, true, "LowerSideWall")
		mkShuttlePart(shuttle, chassis, CF(sx, 4.7, 0), V(0.32, 4.6, 23.6), PAL.glass, Mat.Glass, 0.62, false, "PanoramicWindow")
		mkShuttlePart(shuttle, chassis, CF(sx * 0.99, 2.5, 0), V(0.68, 0.24, 24.6), PAL.brass, Mat.Metal, 0, false, "BeltTrim")
		for _, rz in ipairs({ -11.5, -5.8, 0, 5.8, 11.5 }) do
			mkShuttlePart(shuttle, chassis, CF(sx, 4.7, rz), V(0.65, 5.4, 0.7), PAL.bone, Mat.Metal, 0, false, "WindowRib")
		end
	end

	-- Twin cyan thrusters at stern (+Z)
	for _, sx in ipairs({ -5.6, 5.6 }) do
		local cowl = mkShuttlePart(shuttle, chassis, CF(sx, 2.2, 14.0) * CFA(0, math.pi / 2, 0), V(2.4, 3.8, 3.8), PAL.slate, Mat.Metal, 0, false, "ThrusterCowl")
		cowl.Shape = Enum.PartType.Cylinder
		local glow = mkShuttlePart(shuttle, chassis, CF(sx, 2.2, 15.1) * CFA(0, math.pi / 2, 0), V(0.5, 2.9, 2.9), PAL.cyan, Mat.Neon, 0, false, "ThrusterGlow")
		glow.Shape = Enum.PartType.Cylinder
		mkLight(glow, PAL.cyan, 1.5, 28)
	end
	mkShuttlePart(shuttle, chassis, CF(0, 7.6, 13.0), V(12, 0.36, 0.28), PAL.cyan, Mat.Neon, 0, false, "TailLightBar")

	-- 8 real passenger Seats (ShuttleSeat1..8) welded to Chassis
	local seats = {}
	for i = 1, 8 do
		local side = i <= 4 and -1 or 1
		local row = (i - 1) % 4
		local sz = -7.5 + row * 5.0
		local sPart = Instance.new("Seat")
		sPart.Name = "ShuttleSeat" .. i
		sPart.Size = V(2.4, 0.6, 2.2)
		sPart.CFrame = chassis.CFrame * CF(side * 4.6, 1.35, sz) * CFA(0, side * math.pi * 0.5, 0)
		sPart.Color = C(PAL.slate)
		sPart.Material = Mat.Fabric
		sPart.Anchored = false
		sPart.Massless = true
		sPart.CanCollide = false
		sPart.CanTouch = false
		sPart.Parent = shuttle
		pcall(function()
			local w = Instance.new("WeldConstraint")
			w.Part0 = chassis
			w.Part1 = sPart
			w.Parent = sPart
		end)
		-- Visual seat backrest
		mkShuttlePart(shuttle, chassis, CF(side * 5.6, 2.3, sz), V(0.4, 2.1, 2.1), PAL.navy, Mat.Fabric, 0, false, "SeatBack" .. i)
		seats[i] = sPart
	end

	-- One boarding ProximityPrompt (seats player into first open seat)
	local boardPrompt = mkPrompt(chassis, "Line S1 Orbital Shuttle", "Board Orbital Shuttle S1", 20, 0.16)
	boardPrompt.Triggered:Connect(function(pl)
		local char = pl.Character
		local hum = char and char:FindFirstChild("Humanoid")
		if not hum or hum.Health <= 0 or hum.Sit then
			return
		end
		for _, seat in ipairs(seats) do
			if seat and seat.Parent and not seat.Occupant then
				pcall(function()
					seat:Sit(hum)
				end)
				return
			end
		end
		notifyPlayer(pl, "Line S1 Shuttle is full (8/8 seats). Use Quick Transfer kiosk!")
	end)

	return shuttle, seats
end

local function bezierQuad(p0, peak, p1, u)
	local s = 1 - u
	local a = s * s
	local b = 2 * s * u
	local c = u * u
	return V(
		a * p0.X + b * peak.X + c * p1.X,
		a * p0.Y + b * peak.Y + c * p1.Y,
		a * p0.Z + b * peak.Z + c * p1.Z
	)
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

		local center, padRad, bonus = readOriginsStation()
		M.center = center
		M.padRadius = padRad
		M.bonus = bonus
		M.aetheriaShuttlePos = V(center.X, center.Y, center.Z + 105)

		-- Clear ONLY previous Workspace.OrbitalStation (never touch Map or Terrain!)
		local prev = workspace:FindFirstChild("OrbitalStation")
		if prev then
			prev:Destroy()
		end

		local root = Instance.new("Folder")
		root.Name = "OrbitalStation"
		root:SetAttribute("StationName", "AETHERIA")
		root:SetAttribute("Bonus", bonus)
		root.Parent = workspace

		-- 1. Central Concourse Dome & Orbital Rings
		local animConcourse = buildConcourse(root, center)

		-- 2. 6 Radial Open Ship Landing Pads
		M.landingPads = buildLandingPads(root, center)

		-- 3. 4 Mega Capital Drydocks (13..16) + Titan Mega-Yard (17) + Aetheria Registry (100)
		local bayMeta = buildCapitalDrydocks(root, center, signal)
		M.capitalBays = bayMeta
		root:SetAttribute("BayCenter17", V(center.X, center.Y + 0.4, center.Z + TITAN_Z_OFFSET))
		root:SetAttribute("BaySpawn17", V(center.X + 22, center.Y + 3.8, center.Z + TITAN_Z_OFFSET + 60))

		-- 4. 3 Orbital Commercial Terminals
		local animCommercial = buildCommercialTerminals(root, center)

		-- 5. Line S1 Shuttle Pads, Connector Walkway & Panoramic Shuttle
		local shuttleFolder = Instance.new("Folder")
		shuttleFolder.Name = "LineS1_ShuttleSystem"
		shuttleFolder.Parent = root

		-- Walkway linking Aetheria Concourse South edge (cz + 70) to Aetheria Shuttle Pad (cz + 105)
		mkPart(shuttleFolder, CF(center.X, center.Y - 1, center.Z + 80.5), V(22, 2, 26), PAL.slate, true, Mat.Metal, 0, "AetheriaShuttleBridge")
		mkNeon(shuttleFolder, CF(center.X - 9, center.Y + 0.08, center.Z + 80.5), V(0.24, 0.08, 24), PAL.cyan, "ShuttleBridgeGlowL")
		mkNeon(shuttleFolder, CF(center.X + 9, center.Y + 0.08, center.Z + 80.5), V(0.24, 0.08, 24), PAL.cyan, "ShuttleBridgeGlowR")

		local asterLabels = buildShuttlePad(
			shuttleFolder,
			"AsterShuttlePad",
			M.asterShuttlePos,
			V(0, 0, -1),
			"AETHERIA",
			"ShuttleQuick_ToAetheria",
			"Quick Transfer → Aetheria",
			"Aetheria",
			1
		)
		local aetheriaLabels = buildShuttlePad(
			shuttleFolder,
			"AetheriaShuttlePad",
			M.aetheriaShuttlePos,
			V(0, 0, 1),
			"ASTER HEIGHTS",
			"ShuttleQuick_ToAster",
			"Quick Transfer → Aster Heights",
			"Aster",
			-1
		)

		local pAster = M.asterShuttlePos + V(0, 1.35, 0)
		local pAetheria = M.aetheriaShuttlePos + V(0, 1.35, 0)
		local midArc = vlerp(pAster, pAetheria, 0.5)
		local peakOut = V(midArc.X + 180, midArc.Y + 420, midArc.Z)
		local peakRet = V(midArc.X - 180, midArc.Y + 420, midArc.Z)
		local dockAsterCF = cfLook(pAster, pAster + V(0, 0, -1))
		local dockAetheriaCF = cfLook(pAetheria, pAetheria + V(0, 0, -1))

		local shuttle = buildShuttleVehicle(shuttleFolder, dockAsterCF)

		local runService = safeGetService("RunService")
		if runService and runService.Heartbeat then
			local lastBoardSec = -1
			local lastDecorAt = -1
			local elapsed = 0
			activeHeartbeat = runService.Heartbeat:Connect(function(dt)
				if not root.Parent or not shuttle.Parent then
					if activeHeartbeat then
						activeHeartbeat:Disconnect()
						activeHeartbeat = nil
					end
					return
				end
				elapsed += dt
				local t = getServerTime() % SHUTTLE_CYCLE

				-- Smooth shuttle flight / docking state
				local shuttleCF
				local asterStatus, aethStatus
				if t < DOCK_TIME then
					shuttleCF = dockAsterCF
					local left = math.max(1, math.ceil(DOCK_TIME - t))
					asterStatus = string.format("BOARDING NOW  •  DEP %ds", left)
					aethStatus = string.format("INBOUND  •  ETA %ds", math.ceil(DOCK_TIME + FLIGHT_TIME - t))
				elseif t < DOCK_TIME + FLIGHT_TIME then
					local s = (t - DOCK_TIME) / FLIGHT_TIME
					local u = s * s * (3 - 2 * s) -- cubic smoothstep ease
					local pos = bezierQuad(pAster, peakOut, pAetheria, u)
					local ahead = bezierQuad(pAster, peakOut, pAetheria, math.min(1, u + 0.008))
					local behind = bezierQuad(pAster, peakOut, pAetheria, math.max(0, u - 0.008))
					shuttleCF = cfLook(pos, pos + (ahead - behind))
					local eta = math.max(1, math.ceil(DOCK_TIME + FLIGHT_TIME - t))
					asterStatus = string.format("EN ROUTE TO AETHERIA  •  %ds", eta)
					aethStatus = string.format("ARRIVING IN %ds", eta)
				elseif t < DOCK_TIME * 2 + FLIGHT_TIME then
					shuttleCF = dockAetheriaCF
					local left = math.max(1, math.ceil(DOCK_TIME * 2 + FLIGHT_TIME - t))
					asterStatus = string.format("INBOUND  •  ETA %ds", math.ceil(SHUTTLE_CYCLE - t))
					aethStatus = string.format("BOARDING NOW  •  DEP %ds", left)
				else
					local s = (t - (DOCK_TIME * 2 + FLIGHT_TIME)) / FLIGHT_TIME
					local u = s * s * (3 - 2 * s)
					local pos = bezierQuad(pAetheria, peakRet, pAster, u)
					local ahead = bezierQuad(pAetheria, peakRet, pAster, math.min(1, u + 0.008))
					local behind = bezierQuad(pAetheria, peakRet, pAster, math.max(0, u - 0.008))
					shuttleCF = cfLook(pos, pos + (ahead - behind))
					local eta = math.max(1, math.ceil(SHUTTLE_CYCLE - t))
					asterStatus = string.format("ARRIVING IN %ds", eta)
					aethStatus = string.format("EN ROUTE TO ASTER  •  %ds", eta)
				end
				shuttle:PivotTo(shuttleCF)

				-- Update departure boards at 1 Hz (zero per-frame replication churn)
				local sec = math.floor(t)
				if sec ~= lastBoardSec then
					lastBoardSec = sec
					for _, row in ipairs(asterLabels) do
						if row.sub then
							row.sub.Text = asterStatus
						end
					end
					for _, row in ipairs(aetheriaLabels) do
						if row.sub then
							row.sub.Text = aethStatus
						end
					end
				end

				-- Subtle ambient rotation on dome halos, comms beacon & commercial holos (10 Hz to avoid replication churn)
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

		print("[OrbitalStation] Built Aetheria Orbital Yard (6 pads, Bays 13..16 + Titan Bay 17, 3 terminals, Line S1 shuttle)")
		return root
	end,
})

return M
