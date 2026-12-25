-- CapitalBlocks.lua
-- Shared 149-block catalog, pure-Luau spatial, 3D flood-fill pressurization & conveyor network helpers,
-- and parametric Star-Citizen-grade multi-part 3D sculptor for Aster Heights.
-- Compatible with both Roblox Studio and standalone Luau (tools/luau.exe).
-- Zero HttpService dependency. Zero raw .Magnitude / .Unit / :Dot() / :Lerp() calls.

local CB = {}

local hasRoblox = (Instance ~= nil) and (Enum ~= nil)
local M = hasRoblox and Enum.Material or setmetatable({}, {__index = function(_, k) return k end})
local V = (Vector3 ~= nil) and Vector3.new or function(x, y, z) return {x = x, y = y, z = z} end
local CF = (CFrame ~= nil) and CFrame.new or nil
local CFA = (CFrame ~= nil) and CFrame.Angles or nil
local C3 = (Color3 ~= nil) and Color3.fromHex or nil

CB.CELL = 3
CB.ENGINE_PIPE_MIN_BLOCKS = 6

-- Industrial Star-Citizen-inspired palette matching Bays.lua
CB.palette = {
 ink = "101c29",
 steel = "354757",
 slate = "243442",
 ivory = "bcc5bf",
 brass = "a5673e",
 copper = "c0743f",
 cyan = "84f5ed",
 amber = "ffb967",
 violet = "c6a4ff",
 green = "66e896",
 red = "ff6758",
 glass = "8fd6f2",
 solar = "1d4268",
 ore = "8ef0b8",
 cargo = "b47455",
 white = "fff1d6",
 o2 = "7ec8e3",
 sakura = "ffb7d5",
 rose = "e86b99",
 bark = "5b3e31",
 leather = "6e473b",
 water = "56c7e8",
}

local P = CB.palette

-- 8 ordered categories covering all 149 blocks (Pipes 101..105 live in Industry with isPipe=true; Decor 106..140 span Command/Life/Structure with isDecor=true; Storage 116..121 live in Industry with isStorage=true; Drop-Down Boarding Ramps 141..142 live in Structure with role="rampDoor"; Drills 143..147 live in Industry; Engines 148..149 live in Propulsion)
CB.categories = {
 {id = "Structure", label = "HULL & DOORS", short = "HULL", color = "84f5ed"},
 {id = "Power", label = "POWER & REACTORS", short = "PWR", color = "66e896"},
 {id = "Propulsion", label = "PROPULSION & WARP", short = "PROP", color = "ffb967"},
 {id = "Command", label = "BRIDGE & CREW", short = "CMD", color = "84f5ed"},
 {id = "Weapons", label = "WEAPONS & SHIELDS", short = "WPN", color = "ff6758"},
 {id = "Life", label = "LIFE & PRESSURIZATION", short = "LIFE", color = "7ec8e3"},
 {id = "Industry", label = "MINING & INDUSTRY", short = "IND", color = "d2a97e"},
 {id = "Logic", label = "LOGIC & ALARMS", short = "LOG", color = "c6a4ff"},
}

-- Complete 169-block catalog (IDs 1..169, unique, no gaps).
-- IDs 1..17 preserve 100% backward compatibility with original Bays/Origins/Dock IDs.
-- IDs 150..155, 158, 161, 169 are exclusive Black Market contraband blocks (blackMarketOnly=true).
CB.blocks = {
 -- === 1..17 ORIGINAL CORE BLOCKS ===
 {id=1,  name="Hull plate",             cat="Structure",  sx=1,sy=1,sz=1, hp=110, price=380,   mass=2.5, airtight=true, scale="standard", starter=2, accent=P.cyan},
 {id=2,  name="Cockpit",                cat="Command",    sx=1,sy=2,sz=1, hp=100, price=4200,  mass=3.0, role="helm", airtight=true, enclosed=true, conveyor=true, starter=1, accent=P.cyan},
 {id=3,  name="Thruster Tier I",        cat="Propulsion", sx=1,sy=1,sz=1, hp=100, price=2400,  mass=1.5, tier=1, role="engine", thrust=47, maxSpeed=300, conveyor=true, starter=1, accent=P.cyan},
 {id=4,  name="Gyroscope",              cat="Propulsion", sx=1,sy=1,sz=1, hp=100, price=2400,  mass=1.0, role="gyro", torque=1, starter=1, accent=P.cyan},
 {id=5,  name="Retro thruster",         cat="Propulsion", sx=1,sy=1,sz=1, hp=100, price=1400,  mass=1.0, role="retro", brake=1, starter=2, accent=P.amber},
 {id=6,  name="O2 Tank Tier I",         cat="Life",       sx=1,sy=1,sz=1, hp=100, price=2100,  mass=2.0, tier=1, role="o2", o2=120, conveyor=true, accent=P.o2},
 {id=7,  name="Fuel Tank Tier I",       cat="Life",       sx=1,sy=1,sz=1, hp=100, price=2600,  mass=2.0, tier=1, role="fuel", fuel=80, conveyor=true, accent=P.amber},
 {id=8,  name="Cargo Hold Tier I",      cat="Industry",   sx=1,sy=1,sz=1, hp=100, price=3200,  mass=2.5, tier=1, role="cargo", cargo=100, airtight=true, conveyor=true, accent=P.cargo},
 {id=9,  name="Mining drill",           cat="Industry",   sx=1,sy=1,sz=1, hp=100, price=5500,  mass=3.0, deprecated=true, role="drill", drillYield=1, miningTier=4, requiresTool=4, conveyor=true, accent=P.cyan},
 {id=10, name="Battery Tier I",         cat="Power",      sx=1,sy=1,sz=1, hp=100, price=1650,  mass=2.0, tier=1, role="battery", energy=150, starter=1, accent=P.green},
 {id=11, name="Power Generator Tier I", cat="Power",      sx=1,sy=1,sz=1, hp=100, price=3800,  mass=1.2, tier=1, role="generator", genRate=18, accent=P.green},
 {id=12, name="Crew seat",              cat="Command",    sx=1,sy=1,sz=1, hp=100, price=2000,  mass=1.2, role="crewSeat", accent=P.cyan},
 {id=13, name="Coffee Roaster Tier I",  cat="Industry",   sx=1,sy=1,sz=1, hp=100, price=4800,  mass=3.0, tier=1, role="roaster", batch=1, conveyor=true, accent=P.amber},
 {id=14, name="Coffee Infuser Tier I",  cat="Industry",   sx=1,sy=1,sz=1, hp=100, price=6500,  mass=3.0, tier=1, role="infuser", batch=1, conveyor=true, accent=P.violet},
 {id=15, name="Spotlight array",        cat="Logic",      sx=1,sy=1,sz=1, hp=100, price=1200,  mass=0.6, role="spotlight", accent=P.white},
 {id=16, name="Armor wing",             cat="Structure",  sx=1,sy=1,sz=1, hp=220, price=1150,  mass=1.4, airtight=true, accent=P.cyan},
 {id=17, name="Shield Tier I",          cat="Weapons",    sx=1,sy=1,sz=1, hp=120, price=7500,  mass=3.2, tier=1, role="shield", shield=0.20, accent=P.violet},

 -- === 18..36 STRUCTURE (19 new -> 21 total) ===
 {id=18, name="Micro Hull Tile",            cat="Structure", sx=1,sy=1,sz=1, hp=85,  price=210,   mass=1.2, scale="micro", airtight=true, starter=2, accent=P.cyan},
 {id=19, name="Micro Slope",                cat="Structure", sx=1,sy=1,sz=1, hp=85,  price=230,   mass=1.0, scale="micro", airtight=true, accent=P.cyan},
 {id=20, name="Micro Corner",               cat="Structure", sx=1,sy=1,sz=1, hp=85,  price=240,  mass=1.0, scale="micro", airtight=true, accent=P.cyan},
 {id=21, name="Reinforced Heavy Hull",      cat="Structure", sx=1,sy=1,sz=1, hp=280, price=1450,  mass=8.5, airtight=true, accent=P.brass},
 {id=22, name="Reinforced Slope",           cat="Structure", sx=1,sy=1,sz=1, hp=240, price=1350,  mass=7.5, airtight=true, accent=P.brass},
 {id=23, name="Reinforced Corner",          cat="Structure", sx=1,sy=1,sz=1, hp=240, price=1350,  mass=7.5, airtight=true, accent=P.brass},
 {id=24, name="Panoramic Glass Window",     cat="Structure", sx=1,sy=1,sz=1, hp=120, price=830,  mass=1.1, scale="micro", airtight=true, accent=P.glass},
 {id=25, name="Armored Glass Canopy",       cat="Structure", sx=1,sy=1,sz=1, hp=180, price=1550,  mass=1.6, airtight=true, accent=P.glass},
 {id=26, name="Walkable Floor Deck",        cat="Structure", sx=1,sy=1,sz=1, hp=110, price=450,  mass=1.5, scale="micro", airtight=true, accent=P.cyan},
 {id=27, name="Walkable Corridor Tube",     cat="Structure", sx=1,sy=2,sz=1, hp=160, price=1650,  mass=3.2, hollow=true, airtight=true, accent=P.cyan},
 {id=28, name="Interior Staircase",         cat="Structure", sx=1,sy=1,sz=2, hp=120, price=980,  mass=2.0, accent=P.amber},
 {id=29, name="Utility Ladder",             cat="Structure", sx=1,sy=2,sz=1, hp=90,  price=680,  mass=1.2, accent=P.amber},
 {id=30, name="Observation Catwalk",        cat="Structure", sx=1,sy=1,sz=1, hp=95,  price=530,  mass=1.2, scale="micro", accent=P.cyan},
 {id=31, name="Bulkhead Wall",              cat="Structure", sx=1,sy=1,sz=1, hp=140, price=420,  mass=1.8, scale="micro", airtight=true, accent=P.brass},
 {id=32, name="Pressurized Airlock Door",   cat="Structure", sx=1,sy=2,sz=1, hp=180, price=2050,  mass=2.8, role="door", airtight=true, starter=1, accent=P.cyan},
 {id=33, name="Capital Hangar Gate",        cat="Structure", sx=3,sy=2,sz=1, hp=420, price=9000, mass=4.5, role="hangarDoor", airtight=true, accent=P.amber},
 {id=34, name="Small Landing Gear",         cat="Structure", sx=1,sy=1,sz=1, hp=160, price=1200,  mass=1.4, scale="micro", role="landingGear", starter=2, accent=P.amber},
 {id=35, name="Heavy Capital Landing Gear", cat="Structure", sx=1,sy=2,sz=1, hp=340, price=4300, mass=3.8, role="landingGear", accent=P.amber},
 {id=36, name="Structural Truss Beam",      cat="Structure", sx=1,sy=1,sz=1, hp=110, price=500,  mass=1.4, accent=P.brass},

 -- === 37..46 POWER (10 new -> 12 total) ===
 {id=37, name="Micro Battery Cell",         cat="Power", sx=1,sy=1,sz=1, hp=80,  price=900,   mass=1.0,  deprecated=true, scale="micro", role="battery", energy=60, accent=P.green},
 {id=38, name="Battery Tier II",            cat="Power", sx=2,sy=1,sz=1, hp=180, price=5400,  mass=4.2,  tier=2, role="battery", energy=450, accent=P.green},
 {id=39, name="Battery Tier III",           cat="Power", sx=2,sy=2,sz=1, hp=260, price=13500, mass=7.5,  tier=3, role="battery", energy=1000, accent=P.green},
 {id=40, name="Folding Solar Wing",         cat="Power", sx=2,sy=1,sz=1, hp=100, price=7300,  mass=2.0,  deprecated=true, role="generator", genRate=32, accent=P.cyan},
 {id=41, name="Hydrogen Generator",         cat="Power", sx=1,sy=1,sz=1, hp=130, price=5450,  mass=3.2,  deprecated=true, role="generator", genRate=28, usesFuel=true, conveyor=true, accent=P.amber},
 {id=42, name="Power Generator Tier II",    cat="Power", sx=1,sy=1,sz=1, hp=160, price=11000, mass=3.5,  tier=2, role="generator", genRate=50, energy=100, accent=P.green},
 {id=43, name="Power Generator Tier III",   cat="Power", sx=2,sy=2,sz=2, hp=300, price=28000, mass=8.5,  tier=3, role="generator", genRate=150, energy=260, airtight=true, accent=P.green},
 {id=44, name="Power Generator Tier IV",    cat="Power", sx=2,sy=2,sz=2, hp=360, price=65000, mass=12.0, tier=4, role="generator", genRate=320, energy=600, airtight=true, accent=P.cyan},
 {id=45, name="Antimatter Core XL",         cat="Power", sx=3,sy=3,sz=3, hp=500, price=90000, mass=16.0, deprecated=true, role="generator", genRate=750, energy=1800, airtight=true, accent=P.violet},
 {id=46, name="Power Bus Breaker",          cat="Power", sx=1,sy=1,sz=1, hp=100, price=980,   mass=1.0,  scale="micro", role="breaker", accent=P.amber},

 -- === 47..58 PROPULSION (12 new -> 15 total) ===
 {id=47, name="Micro Ion Thruster",         cat="Propulsion", sx=1,sy=1,sz=1, hp=75,  price=1450,   mass=1.0,  deprecated=true, scale="micro", role="engine", thrust=26, maxSpeed=300, conveyor=true, accent=P.cyan},
 {id=48, name="Thruster Tier II",           cat="Propulsion", sx=1,sy=1,sz=1, hp=110, price=8500,   mass=2.2,  tier=2, role="engine", thrust=110, maxSpeed=380, conveyor=true, accent=P.cyan},
 {id=49, name="Large Ion Engine",           cat="Propulsion", sx=2,sy=2,sz=2, hp=240, price=13000,  mass=8.5,  deprecated=true, role="engine", thrust=160, maxSpeed=400, conveyor=true, accent=P.cyan},
 {id=50, name="Thruster Tier III",          cat="Propulsion", sx=1,sy=1,sz=2, hp=180, price=24000,  mass=4.5,  tier=3, role="engine", thrust=220, maxSpeed=480, conveyor=true, accent=P.amber},
 {id=51, name="Large Plasma Thruster",      cat="Propulsion", sx=2,sy=2,sz=2, hp=300, price=24000,  mass=11.0, deprecated=true, role="engine", thrust=250, maxSpeed=450, conveyor=true, accent=P.amber},
 {id=52, name="Thruster Tier IV",           cat="Propulsion", sx=3,sy=3,sz=3, hp=460, price=62000,  mass=22.0, tier=4, role="engine", thrust=420, maxSpeed=600, conveyor=true, accent=P.amber},
 {id=53, name="Micro Retro Nozzle",         cat="Propulsion", sx=1,sy=1,sz=1, hp=75,  price=980,    mass=0.8,  deprecated=true, scale="micro", role="retro", brake=0.7, accent=P.amber},
 {id=54, name="Heavy Retro Thruster",       cat="Propulsion", sx=2,sy=1,sz=1, hp=200, price=4450,   mass=2.8,  role="retro", brake=2.5, accent=P.amber},
 {id=55, name="Lateral RCS Thruster",       cat="Propulsion", sx=1,sy=1,sz=1, hp=90,  price=1950,   mass=0.9,  deprecated=true, scale="micro", role="gyro", torque=0.8, accent=P.cyan},
 {id=56, name="Heavy Gyroscope",            cat="Propulsion", sx=2,sy=1,sz=1, hp=210, price=7150,  mass=3.0,  role="gyro", torque=3, accent=P.cyan},
 {id=57, name="Capital Gyro Array",         cat="Propulsion", sx=2,sy=2,sz=2, hp=320, price=17500,  mass=6.8,  role="gyro", torque=7, accent=P.cyan},
 {id=58, name="Warp Jump Capacitor",        cat="Propulsion", sx=2,sy=2,sz=1, hp=260, price=27000,  mass=10.0, role="warp", energy=150, accent=P.violet},

 -- === 59..68 COMMAND (10 new -> 12 total) ===
 {id=59, name="Captain's Bridge Chair",     cat="Command", sx=1,sy=2,sz=1, hp=160, price=6950, mass=2.4, role="helm", enclosed=false, conveyor=true, accent=P.amber},
 {id=60, name="Armored Bridge Cockpit",     cat="Command", sx=2,sy=2,sz=2, hp=320, price=16000, mass=7.5, role="helm", enclosed=true, airtight=true, conveyor=true, accent=P.cyan},
 {id=61, name="Gunner Control Seat",        cat="Command", sx=1,sy=1,sz=1, hp=120, price=3550,  mass=1.4, role="gunnerSeat", accent=P.red},
 {id=62, name="Engineer Station Seat",      cat="Command", sx=1,sy=1,sz=1, hp=120, price=3700,  mass=1.4, role="engineerSeat", accent=P.green},
 {id=63, name="Passenger Bench",            cat="Command", sx=2,sy=1,sz=1, hp=140, price=2700,  mass=1.8, role="crewSeat", accent=P.ivory},
 {id=64, name="Crew Bunk & Med Pod",        cat="Command", sx=1,sy=1,sz=2, hp=180, price=5450, mass=2.6, role="medPod", accent=P.green},
 {id=65, name="Holographic Nav Console",    cat="Command", sx=1,sy=1,sz=1, hp=100, price=2550,  mass=1.3, role="decor", accent=P.cyan},
 {id=66, name="Tactical Bridge Table",      cat="Command", sx=2,sy=1,sz=2, hp=160, price=5050, mass=3.4, role="decor", accent=P.cyan},
 {id=67, name="Onboard Espresso Bar",       cat="Command", sx=1,sy=1,sz=1, hp=110, price=3100,  mass=1.8, role="espresso", accent=P.amber},
 {id=68, name="EVA Locker & Cabin Light",   cat="Command", sx=1,sy=1,sz=1, hp=110, price=1750,  mass=1.2, role="cabinLight", accent=P.white},

 -- === 69..80 WEAPONS (12 new -> 13 total) ===
 {id=69, name="Cannon Tier I",              cat="Weapons", sx=1,sy=1,sz=1, hp=120, price=4150,  mass=2.2,  tier=1, role="weapon", wpnType="gatling", damage=14, cooldown=0.14, range=450, energyCost=1.2, conveyor=true, accent=P.amber},
 {id=70, name="Cannon Tier II",             cat="Weapons", sx=1,sy=1,sz=1, hp=160, price=6950,  mass=3.0,  tier=2, role="weapon", wpnType="autocannon", damage=38, cooldown=0.45, range=650, energyCost=4, conveyor=true, accent=P.red},
 {id=71, name="Cannon Tier IV",             cat="Weapons", sx=1,sy=1,sz=3, hp=240, price=21000, mass=6.8,  tier=4, role="weapon", wpnType="railgun", damage=145, cooldown=1.6, range=1200, energyCost=22, conveyor=true, accent=P.cyan},
 {id=72, name="Cannon Tier III",            cat="Weapons", sx=1,sy=1,sz=2, hp=200, price=15500, mass=5.2,  tier=3, role="weapon", wpnType="plasma", damage=85, cooldown=0.9, range=750, energyCost=14, conveyor=true, accent=P.violet},
 {id=73, name="Guided Missile Pod",         cat="Weapons", sx=1,sy=1,sz=2, hp=180, price=18000, mass=5.5,  role="weapon", wpnType="missile", damage=110, cooldown=1.8, range=950, energyCost=10, conveyor=true, accent=P.red},
 {id=74, name="Gatling Ball Turret",        cat="Weapons", sx=1,sy=1,sz=1, hp=150, price=7900,  mass=3.2,  tier=1, role="turret", wpnType="gatling", damage=16, cooldown=0.15, range=500, energyCost=1.8, conveyor=true, accent=P.amber},
 {id=75, name="Twin Autocannon Turret",     cat="Weapons", sx=2,sy=1,sz=2, hp=260, price=18500, mass=6.4,  tier=3, role="turret", wpnType="autocannon", damage=46, cooldown=0.42, range=720, energyCost=5.5, conveyor=true, accent=P.red},
 {id=76, name="Capital Railgun Turret",     cat="Weapons", sx=2,sy=2,sz=2, hp=380, price=42000, mass=14.5, tier=4, role="turret", wpnType="railgun", damage=190, cooldown=1.85, range=1400, energyCost=30, conveyor=true, accent=P.cyan},
 {id=77, name="Point-Defense Laser",        cat="Weapons", sx=1,sy=1,sz=1, hp=130, price=9750,  mass=2.4,  tier=2, role="turret", wpnType="laser", damage=24, cooldown=0.28, range=620, energyCost=4.5, conveyor=true, accent=P.red},
 {id=78, name="Munitions Bay",              cat="Weapons", sx=1,sy=1,sz=1, hp=150, price=5250,  mass=2.8,  role="ammo", ammo=250, airtight=true, conveyor=true, accent=P.amber},
 {id=79, name="Targeting Radar & Flares",   cat="Weapons", sx=1,sy=1,sz=1, hp=130, price=6550,  mass=1.8,  role="radar", accent=P.green},
 {id=80, name="Shield Tier II",             cat="Weapons", sx=2,sy=2,sz=2, hp=380, price=22000, mass=18.0, tier=2, role="shield", shield=0.35, airtight=true, accent=P.violet},

 -- === 81..88 LIFE (8 new -> 10 total) ===
 {id=81, name="Artificial Gravity Gen",     cat="Life", sx=1,sy=1,sz=1, hp=180, price=12000, mass=4.2, role="gravity", airtight=false, accent=P.cyan},
 {id=82, name="Pressurization Air Vent",    cat="Life", sx=1,sy=1,sz=1, hp=120, price=4150, mass=0.8, scale="micro", role="airVent", conveyor=true, accent=P.o2},
 {id=83, name="O2/H2 Ice Generator",        cat="Life", sx=1,sy=1,sz=1, hp=170, price=9000, mass=3.6, role="o2Gen", airtight=true, conveyor=true, accent=P.o2},
 {id=84, name="Compact O2 Canister",        cat="Life", sx=1,sy=1,sz=1, hp=80,  price=1350, mass=0.9, deprecated=true, scale="micro", role="o2", o2=60, conveyor=true, accent=P.o2},
 {id=85, name="O2 Tank Tier II",            cat="Life", sx=2,sy=2,sz=1, hp=240, price=7200, mass=7.5, tier=2, role="o2", o2=350, airtight=true, conveyor=true, accent=P.o2},
 {id=86, name="Compact Fuel Cell",          cat="Life", sx=1,sy=1,sz=1, hp=80,  price=1600, mass=0.9, deprecated=true, scale="micro", role="fuel", fuel=45, conveyor=true, accent=P.amber},
 {id=87, name="Fuel Tank Tier II",          cat="Life", sx=2,sy=2,sz=1, hp=240, price=8800, mass=7.5, tier=2, role="fuel", fuel=250, airtight=true, conveyor=true, accent=P.amber},
 {id=88, name="Breach Alarm Sensor",        cat="Life", sx=1,sy=1,sz=1, hp=90,  price=2450, mass=0.7, scale="micro", role="breachSensor", accent=P.red},

 -- === 89..96 INDUSTRY (8 new -> 12 total) ===
 {id=89, name="Heavy Mining Drill",         cat="Industry", sx=2,sy=1,sz=2, hp=260, price=13000, mass=6.8,  deprecated=true, role="drill", drillYield=3, miningTier=3, requiresTool=4, conveyor=true, accent=P.cyan},
 {id=90, name="Orbital Extraction Laser",   cat="Industry", sx=2,sy=2,sz=2, hp=300, price=29500, mass=12.5, deprecated=true, role="drill", drillYield=5, miningTier=4, range=160, requiresTool=4, conveyor=true, accent=P.violet},
 {id=91, name="Ore Refinery",               cat="Industry", sx=2,sy=2,sz=1, hp=280, price=17500, mass=8.5,  role="refinery", airtight=true, conveyor=true, accent=P.ore},
 {id=92, name="Compact Cargo Box",          cat="Industry", sx=1,sy=1,sz=1, hp=90,  price=1800,  mass=1.5,  deprecated=true, scale="micro", role="cargo", cargo=12, airtight=true, conveyor=true, accent=P.cargo},
 {id=93, name="Capital Cargo Container XL", cat="Industry", sx=2,sy=2,sz=2, hp=320, price=18500, mass=14.0, deprecated=true, role="cargo", cargo=180, airtight=true, conveyor=true, accent=P.cargo},
 {id=94, name="Coffee Roaster Tier II",     cat="Industry", sx=2,sy=2,sz=1, hp=220, price=14500, mass=7.2,  tier=2, role="roaster", batch=3, conveyor=true, accent=P.amber},
 {id=95, name="Coffee Infuser Tier II",     cat="Industry", sx=2,sy=2,sz=1, hp=220, price=18500, mass=8.0,  tier=2, role="infuser", batch=3, conveyor=true, accent=P.violet},
 {id=96, name="Ship Docking Connector",     cat="Industry", sx=1,sy=1,sz=1, hp=200, price=7900, mass=2.8,  role="dockConnector", airtight=true, conveyor=true, accent=P.amber},

 -- === 97..100 LOGIC (4 new -> 5 total) ===
 {id=97,  name="Wall Push Button",          cat="Logic", sx=1,sy=1,sz=1, hp=80, price=830, mass=0.4, scale="micro", role="button", accent=P.green},
 {id=98,  name="Proximity Motion Sensor",   cat="Logic", sx=1,sy=1,sz=1, hp=80, price=1450, mass=0.5, scale="micro", role="sensor", accent=P.cyan},
 {id=99,  name="Logic Timer / Gate",        cat="Logic", sx=1,sy=1,sz=1, hp=80, price=1650, mass=0.5, scale="micro", role="timer", accent=P.violet},
 {id=100, name="Red Alert Siren & Beacon",  cat="Logic", sx=1,sy=1,sz=1, hp=90, price=1200, mass=0.6, scale="micro", role="siren", accent=P.red},

 -- === 101..105 CONVEYOR PIPES & JUNCTIONS (Industry + isPipe=true) ===
 {id=101, name="Conveyor Pipe Straight",    cat="Industry", sx=1,sy=1,sz=1, hp=90,  price=180,  mass=0.3, scale="micro", role="pipe", conveyor=true, isPipe=true, starter=8, accent=P.amber},
 {id=102, name="Conveyor Pipe Elbow 90°",   cat="Industry", sx=1,sy=1,sz=1, hp=90,  price=210,  mass=0.3, scale="micro", role="pipe", conveyor=true, isPipe=true, starter=4, accent=P.amber},
 {id=103, name="Conveyor Pipe T-Junction",  cat="Industry", sx=1,sy=1,sz=1, hp=95,  price=270, mass=0.3, scale="micro", role="pipe", conveyor=true, isPipe=true, starter=2, accent=P.amber},
 {id=104, name="Conveyor 6-Way Hub",        cat="Industry", sx=1,sy=1,sz=1, hp=110, price=360, mass=0.3, scale="micro", role="pipe", conveyor=true, isPipe=true, starter=2, accent=P.amber},
 {id=105, name="Conveyor Sorter / Valve",   cat="Industry", sx=1,sy=1,sz=1, hp=110, price=480, mass=0.3, scale="micro", role="pipe", conveyor=true, isPipe=true, starter=2, accent=P.cyan},

 -- === 106..110 DECORATION 1×1 (Command + isDecor=true) ===
 {id=106, name="Neon Accent Strip",         cat="Command",  sx=1,sy=1,sz=1, hp=70,  price=530,  mass=0.4, max=9999, scale="micro",    role="decor", isDecor=true, decorSize="1×1", accent=P.cyan,   desc="1×1 compact cyberpunk LED trim rail for interiors & corridors."},
 {id=107, name="Sakura Bonsai Pod",         cat="Command",  sx=1,sy=1,sz=1, hp=80,  price=830,  mass=0.8, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.sakura, desc="1×1 glowing hydroponic mini sakura tree planter."},
 {id=108, name="Holo Art Frame",            cat="Command",  sx=1,sy=1,sz=1, hp=75,  price=680,  mass=0.5, max=9999, scale="micro",    role="decor", isDecor=true, decorSize="1×1", accent=P.violet, desc="1×1 animated space-coffee neon display poster."},
 {id=109, name="Crew Lounge Chair",         cat="Command",  sx=1,sy=1,sz=1, hp=95,  price=980,  mass=1.0, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.amber,  desc="1×1 ergonomic titanium & leather shipboard armchair."},
 {id=110, name="Wall Gear Locker",          cat="Command",  sx=1,sy=1,sz=1, hp=120, price=750,  mass=1.2, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.cyan,   desc="1×1 illuminated suit & coffee mug storage locker."},

 -- === 111..115 DECORATION 2×2 (Command + isDecor=true) ===
 {id=111, name="Captain's Lounge Sofa",     cat="Command",  sx=2,sy=1,sz=2, hp=180, price=2450,  mass=2.8, max=9999, scale="large",    role="decor", isDecor=true, decorSize="2×2", accent=P.amber,  desc="2×2 wrap-around luxury L-sofa with glowing coffee table."},
 {id=112, name="Holo Galaxy Table",         cat="Command",  sx=2,sy=1,sz=2, hp=210, price=3450,  mass=3.2, max=9999, scale="large",    role="decor", isDecor=true, decorSize="2×2", accent=P.cyan,   desc="2×2 holographic star-chart briefing table with orbiting core."},
 {id=113, name="Zen Sakura Bio-Dome",       cat="Command",  sx=2,sy=2,sz=2, hp=260, price=5450, mass=4.5, max=9999, scale="large",    role="decor", isDecor=true, decorSize="2×2", accent=P.sakura, desc="2×2 full-height indoor sakura sanctuary & water planter."},
 {id=114, name="Espresso Lounge Bar",       cat="Command",  sx=2,sy=1,sz=2, hp=220, price=4150, mass=3.6, max=9999, scale="large",    role="decor", isDecor=true, decorSize="2×2", accent=P.amber,  desc="2×2 shipboard coffee bar counter with neon espresso rig."},
 {id=115, name="Starlight Deck Rug",        cat="Command",  sx=2,sy=1,sz=2, hp=140, price=2050,  mass=1.8, max=9999, scale="micro",    role="decor", isDecor=true, decorSize="2×2", accent=P.violet, desc="2×2 illuminated lounge carpet & recessed deck lighting."},

 -- === 116..121 STORAGE & CARGO (Industry + isStorage=true) ===
 {id=116, name="Modular Storage Crate",     cat="Industry", sx=1,sy=1,sz=1, hp=120, price=600,   mass=1.8,  max=9999, deprecated=true, scale="standard", role="cargo", cargo=20,  airtight=true,  conveyor=true, isStorage=true, decorSize="1×1", accent=P.cargo, desc="1×1 industrial stackable storage crate (+20 kg cargo, pipe-ready)."},
 {id=117, name="Overhead Cargo Rack",       cat="Industry", sx=1,sy=1,sz=1, hp=110, price=830,   mass=2.0,  max=9999, deprecated=true, scale="standard", role="cargo", cargo=25,  airtight=false, conveyor=true, isStorage=true, decorSize="1×1", accent=P.amber, desc="1×1 illuminated cargo shelving rack (+25 kg cargo, pipe-ready)."},
 {id=118, name="Cargo Hold Tier II",        cat="Industry", sx=2,sy=1,sz=2, hp=240, price=9800,  mass=5.5,  max=9999, tier=2, scale="large", role="cargo", cargo=250, airtight=true,  conveyor=true, isStorage=true, decorSize="2×2", accent=P.amber, desc="2×2 armored cargo vault (+250 kg cargo, pipe-ready)."},
 {id=119, name="Cargo Hold Tier III",       cat="Industry", sx=2,sy=2,sz=2, hp=340, price=24000, mass=11.5, max=9999, tier=3, scale="large", role="cargo", cargo=500, airtight=true,  conveyor=true, isStorage=true, decorSize="2×2", accent=P.cargo, desc="2×2×2 pressurized bulk freight silo (+500 kg cargo)."},
 {id=120, name="Cargo Hold Tier IV",        cat="Industry", sx=3,sy=2,sz=3, hp=480, price=58000, mass=22.0, max=9999, tier=4, scale="large", role="cargo", cargo=1000, airtight=true,  conveyor=true, isStorage=true, decorSize="3×3", accent=P.cyan,  desc="3×2×3 colossal Titan freight bay (+1000 kg cargo)."},
 {id=121, name="Cryo Coffee Vault",         cat="Industry", sx=1,sy=1,sz=1, hp=140, price=1300,  mass=2.4,  max=9999, deprecated=true, scale="standard", role="cargo", cargo=35,  airtight=true,  conveyor=true, isStorage=true, decorSize="1×1", accent=P.o2,    desc="1×1 climate-sealed Alba/Java bean vault (+35 kg cargo)."},

 -- === 122..127 BATHROOMS & CREW QUARTERS (Command + isDecor=true) ===
 {id=122, name="Space Shower Cabin",        cat="Command",  sx=1,sy=1,sz=1, hp=100, price=900,  mass=1.1, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.glass,  desc="1×1 glass shipboard shower stall with rainfall emitter & drain."},
 {id=123, name="Zero-G Vacuum Toilet",      cat="Command",  sx=1,sy=1,sz=1, hp=95,  price=720,  mass=0.8, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.o2,     desc="1×1 zero-gravity vacuum toilet with privacy screen & flush panel."},
 {id=124, name="Vanity Sink & Mirror",      cat="Command",  sx=1,sy=1,sz=1, hp=95,  price=800,  mass=0.9, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.white,  desc="1×1 backlit LED bathroom vanity sink & mirror unit."},
 {id=125, name="Luxury Spa Jacuzzi",        cat="Command",  sx=2,sy=1,sz=2, hp=220, price=4700, mass=4.2, max=9999, scale="large",    role="decor", isDecor=true, decorSize="2×2", accent=P.water,  desc="2×2 heated zero-G spa jacuzzi with glowing cyan hydro-jets."},
 {id=126, name="Crew Bunk Bed",             cat="Command",  sx=1,sy=1,sz=1, hp=125, price=1150,  mass=1.4, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.amber,  desc="1×1 double-tier crew bunk pod with reading strips & ladder."},
 {id=127, name="Captain's Queen Bed",       cat="Command",  sx=2,sy=1,sz=2, hp=190, price=3350,  mass=3.4, max=9999, scale="large",    role="decor", isDecor=true, decorSize="2×2", accent=P.sakura, desc="2×2 luxury captain's bed suite with glowing headboard & lamps."},

 -- === 128..133 PLANTS & BOTANICAL GARDENS (Life + isDecor=true) ===
 {id=128, name="Potted Tropical Fern",      cat="Life",     sx=1,sy=1,sz=1, hp=75,  price=570,  mass=0.6, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.green,  desc="1×1 ceramic planter with layered lush tropical fern fronds."},
 {id=129, name="Vertical Hydro-Herb Wall",  cat="Life",     sx=1,sy=1,sz=1, hp=90,  price=980,  mass=0.9, max=9999, scale="micro",    role="decor", isDecor=true, decorSize="1×1", accent=P.green,  desc="1×1 illuminated vertical hydroponic herb & moss garden wall."},
 {id=130, name="Bamboo Zen Planter",        cat="Life",     sx=1,sy=1,sz=1, hp=85,  price=800,  mass=0.9, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.green,  desc="1×1 stone zen trough with tall bamboo stalks & warm lantern."},
 {id=131, name="Botanical Garden Bed",      cat="Life",     sx=2,sy=1,sz=2, hp=175, price=2850,  mass=2.8, max=9999, scale="large",    role="decor", isDecor=true, decorSize="2×2", accent=P.green,  desc="2×2 indoor garden bed with ferns, sakura shrubs & water edge."},
 {id=132, name="Shipboard Cypress Tree",    cat="Life",     sx=2,sy=2,sz=2, hp=250, price=5800, mass=4.4, max=9999, scale="large",    role="decor", isDecor=true, decorSize="2×2", accent=P.green,  desc="2×2×2 tall indoor living tree with circular lounge bench."},
 {id=133, name="Bonsai Glass Terrarium",    cat="Life",     sx=1,sy=1,sz=1, hp=90,  price=1050,  mass=1.0, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.sakura, desc="1×1 glowing glass botanical terrarium with mini sakura bonsai."},

 -- === 134..140 LIVING INTERIOR, KITCHEN, ENTERTAINMENT & MULTI-DECK ===
 {id=134, name="Galley Kitchenette",        cat="Command",   sx=2,sy=1,sz=2, hp=190, price=3150,  mass=3.5, max=9999, scale="large",    role="decor", isDecor=true, decorSize="2×2", accent=P.amber,  desc="2×2 ship kitchen counter with induction stove, sink & espresso pot."},
 {id=135, name="Crew Dining Table",         cat="Command",   sx=1,sy=1,sz=1, hp=115, price=1200,  mass=1.3, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.ivory,  desc="1×1 illuminated shipboard café table with twin bolted stools."},
 {id=136, name="Holo Cinema Screen",        cat="Command",   sx=2,sy=1,sz=2, hp=170, price=4300, mass=2.6, max=9999, scale="large",    role="decor", isDecor=true, decorSize="2×2", accent=P.violet, desc="2×2 panoramic curved holographic theater screen & soundbar."},
 {id=137, name="Holo-Chess Arcade",         cat="Command",   sx=1,sy=1,sz=1, hp=130, price=1600,  mass=1.4, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.violet, desc="1×1 retro-cyberpunk arcade & holo-chess cabinet."},
 {id=138, name="Medical Cryo-Pod",          cat="Life",      sx=1,sy=1,sz=1, hp=160, price=2100,  mass=1.4, max=9999, scale="standard", role="decor", isDecor=true, decorSize="1×1", accent=P.green,  desc="1×1 glowing emerald shipboard medbay healing pod & monitor."},
 {id=139, name="Panoramic Glass Wall",      cat="Structure", sx=1,sy=1,sz=1, hp=150, price=1100,  mass=1.1, max=9999, scale="micro",    role="decor", isDecor=true, decorSize="1×1", airtight=true, accent=P.glass, desc="1×1 airtight floor-to-ceiling viewport glass wall (rotatable)."},
 {id=140, name="Interior Deck Staircase",   cat="Structure", sx=2,sy=1,sz=2, hp=210, price=2400,  mass=3.0, max=9999, scale="large",    role="decor", isDecor=true, decorSize="2×2", accent=P.amber,  desc="2×2 walkable multi-step staircase for multi-deck capital ships."},

 -- === 141..142 DROP-DOWN BOARDING RAMP DOORS ===
 {id=141, name="Drop-Down Boarding Ramp",   cat="Structure", sx=2,sy=2,sz=1, hp=260, price=1800,  mass=4.5, max=9999, scale="large",    role="rampDoor", airtight=true, decorSize="2×2", accent="ffb967", desc="2×2 airtight bulkhead door that hinges DOWNWARD 90° into a walkable boarding ramp."},
 {id=142, name="Heavy Hangar Ramp Gate",    cat="Structure", sx=3,sy=2,sz=1, hp=440, price=4300, mass=8.5, max=9999, scale="large",    role="rampDoor", airtight=true, decorSize="3×2", accent="ffb967", desc="3×2×1 capital boarding ramp gate that folds downward for crew & freight."},

 -- === 143..149 TIERED DRILLS & HIGH-SPEED ENGINES ===
 {id=143, name="Mining Drill Tier I",           cat="Industry",   sx=1,sy=1,sz=2, hp=140, price=2400,  mass=2.2,  tier=1, role="drill",  drillYield=1, miningTier=1, range=85,  boreRadius=7,  conveyor=true, accent=P.amber,  desc="Starter-friendly 1×1×2 rotary auger drill with no tool gate."},
 {id=144, name="Mining Drill Tier II",          cat="Industry",   sx=2,sy=1,sz=2, hp=240, price=9500,  mass=6.5,  tier=2, role="drill",  drillYield=3, miningTier=2, beanBonus=1.25, range=110, boreRadius=10, requiresTool=2, conveyor=true, accent=P.cyan, desc="2×1×2 twin-bore mining drill (+25% coffee bean yield)."},
 {id=145, name="Mining Drill Tier III",         cat="Industry",   sx=1,sy=1,sz=3, hp=220, price=26000, mass=5.0,  tier=3, role="drill",  drillYield=6, miningTier=3, beanBonus=1.5, range=160, boreRadius=12, requiresTool=3, conveyor=true, accent=P.red,    desc="1×1×3 long-range thermal plasma mining lance (+50% beans)."},
 {id=146, name="Seismic Core Excavator",        cat="Industry",   sx=2,sy=2,sz=2, hp=340, price=33000, mass=15.0, deprecated=true, role="drill",  drillYield=7, miningTier=4, range=125, boreRadius=14, requiresTool=4, conveyor=true, accent=P.amber,  desc="2×2×2 wide-bore seismic excavator for capital mining rigs."},
 {id=147, name="Mining Drill Tier IV",          cat="Industry",   sx=2,sy=2,sz=3, hp=420, price=68000, mass=22.0, tier=4, role="drill",  drillYield=10, miningTier=4, beanBonus=1.75, range=220, boreRadius=15, requiresTool=4, conveyor=true, accent=P.violet, desc="2×2×3 apex extractor with +75% coffee bean yield and 220 stud reach."},
 {id=148, name="Hyper-Ion Drive",               cat="Propulsion", sx=2,sy=2,sz=2, hp=320, price=36000, mass=10.0, deprecated=true, role="engine", thrust=320, maxSpeed=450, conveyor=true, accent=P.cyan,   desc="2×2×2 high-efficiency hyper-ion capital drive (450 SU/s max)."},
 {id=149, name="Nova Antimatter Thruster",      cat="Propulsion", sx=3,sy=3,sz=3, hp=520, price=98000, mass=24.0, deprecated=true, role="engine", thrust=680, maxSpeed=520, conveyor=true, accent=P.violet, desc="3×3×3 apex antimatter thruster (520 SU/s max)."},

 -- === 150..155 BLACK MARKET CONTRABAND (Obsidian Rift exclusive!) ===
 {id=150, name="Phantom Smuggler Drive",        cat="Propulsion", sx=2,sy=2,sz=2, hp=420, price=95000,  mass=14.0, deprecated=true, role="engine",    thrust=480, maxSpeed=680, usesFuel=true, conveyor=true, blackMarketOnly=true, accent="ff3b6b", desc="Smuggled high-speed void drive (680 SU/s max)."},
 {id=151, name="Thruster Tier V (Void)",        cat="Propulsion", sx=3,sy=2,sz=3, hp=680, price=260000, mass=28.0, tier=5, role="engine",    thrust=920, maxSpeed=960, usesFuel=true, conveyor=true, blackMarketOnly=true, accent="c84bff", desc="Contraband capital warp core (960 SU/s max!)."},
 {id=152, name="Mining Drill Tier V (Void)",    cat="Industry",   sx=2,sy=2,sz=3, hp=520, price=220000, mass=16.0, tier=5, role="drill",     drillYield=18, miningTier=5, beanBonus=2.25, range=280, boreRadius=18, conveyor=true, blackMarketOnly=true, accent="ff3b6b", desc="Illegal void bore (+125% coffee beans, 280 reach)."},
 {id=153, name="Cargo Hold Tier V (Void)",      cat="Industry",   sx=3,sy=2,sz=3, hp=620, price=165000, mass=24.0, tier=5, role="cargo",     cargo=2000, airtight=true, conveyor=true, isStorage=true, blackMarketOnly=true, accent="c84bff", desc="Cloaked Titan contraband hold (+2000 kg cargo)."},
 {id=154, name="Power Reactor Tier V (Void)",   cat="Power",      sx=2,sy=2,sz=2, hp=460, price=240000, mass=14.0, tier=5, role="generator", energy=1200, genRate=800, powerGen=800, conveyor=true, blackMarketOnly=true, accent="ff3b6b", desc="Overclocked rift reactor (+1200 kWh, +800/s)."},
 {id=155, name="Railcannon Tier V (Void)",      cat="Weapons",    sx=2,sy=2,sz=3, hp=560, price=250000, mass=18.0, tier=5, role="weapon",    wpnType="railgun", damage=320, cooldown=1.15, range=1600, energyCost=24, magSize=18, conveyor=true, blackMarketOnly=true, accent="ff3b6b", desc="Contraband railcannon (320 DMG, 18-round mag)."},

 -- === 156..169 TIER III–V EXPANSION (Roasters, Infusers, Battery, O2, Fuel, Shields) ===
 {id=156, name="Coffee Roaster Tier III",       cat="Industry",   sx=2,sy=2,sz=1, hp=280, price=34000,  mass=9.5,  tier=3, role="roaster", batch=6,  conveyor=true, accent=P.amber,  desc="2×2×1 high-output roaster drum (x6 batch)."},
 {id=157, name="Coffee Roaster Tier IV",        cat="Industry",   sx=2,sy=2,sz=2, hp=360, price=74000,  mass=13.0, tier=4, role="roaster", batch=12, conveyor=true, accent=P.violet, desc="2×2×2 capital industrial roaster (x12 batch)."},
 {id=158, name="Coffee Roaster Tier V (Void)",  cat="Industry",   sx=2,sy=2,sz=2, hp=480, price=180000, mass=15.0, tier=5, role="roaster", batch=25, conveyor=true, blackMarketOnly=true, accent="ff3b6b", desc="Contraband void-heated roaster (x25 batch!)."},
 {id=159, name="Coffee Infuser Tier III",       cat="Industry",   sx=2,sy=2,sz=1, hp=280, price=42000,  mass=9.8,  tier=3, role="infuser", batch=6,  conveyor=true, accent=P.cyan,   desc="2×2×1 precision espresso infuser (x6 batch)."},
 {id=160, name="Coffee Infuser Tier IV",        cat="Industry",   sx=2,sy=2,sz=2, hp=360, price=86000,  mass=13.5, tier=4, role="infuser", batch=12, conveyor=true, accent=P.violet, desc="2×2×2 capital reserve infuser (x12 batch)."},
 {id=161, name="Coffee Infuser Tier V (Void)",  cat="Industry",   sx=2,sy=2,sz=2, hp=480, price=210000, mass=15.5, tier=5, role="infuser", batch=25, conveyor=true, blackMarketOnly=true, accent="c84bff", desc="Contraband rift infuser chamber (x25 batch!)."},
 {id=162, name="Battery Tier IV",               cat="Power",      sx=2,sy=2,sz=2, hp=340, price=34000,  mass=11.0, tier=4, role="battery", energy=2400, accent=P.green, desc="2×2×2 capital solid-state battery vault (2400 kWh)."},
 {id=163, name="O2 Tank Tier III",              cat="Life",       sx=2,sy=2,sz=1, hp=280, price=18000,  mass=9.0,  tier=3, role="o2", o2=750,  airtight=true, conveyor=true, accent=P.o2, desc="2×2×1 pressurized deep-space O2 bank (+750 O2)."},
 {id=164, name="O2 Tank Tier IV",               cat="Life",       sx=2,sy=2,sz=2, hp=360, price=42000,  mass=13.0, tier=4, role="o2", o2=1500, airtight=true, conveyor=true, accent=P.o2, desc="2×2×2 capital atmospheric O2 vault (+1500 O2)."},
 {id=165, name="Fuel Tank Tier III",            cat="Life",       sx=2,sy=2,sz=1, hp=280, price=21000,  mass=9.0,  tier=3, role="fuel", fuel=550,  airtight=true, conveyor=true, accent=P.amber, desc="2×2×1 reinforced propellant tank (+550 Fuel)."},
 {id=166, name="Fuel Tank Tier IV",             cat="Life",       sx=2,sy=2,sz=2, hp=360, price=48000,  mass=13.0, tier=4, role="fuel", fuel=1200, airtight=true, conveyor=true, accent=P.amber, desc="2×2×2 capital fusion fuel vault (+1200 Fuel)."},
 {id=167, name="Shield Tier III",               cat="Weapons",    sx=2,sy=2,sz=2, hp=420, price=52000,  mass=19.0, tier=3, role="shield", shield=0.50, airtight=true, accent=P.violet, desc="2×2×2 harmonic barrier generator (50% shield)."},
 {id=168, name="Shield Tier IV",                cat="Weapons",    sx=2,sy=2,sz=2, hp=520, price=110000, mass=22.0, tier=4, role="shield", shield=0.65, airtight=true, accent=P.cyan,   desc="2×2×2 aegis capital shield core (65% shield)."},
 {id=169, name="Shield Tier V (Void)",          cat="Weapons",    sx=2,sy=2,sz=2, hp=680, price=280000, mass=24.0, tier=5, role="shield", shield=0.85, airtight=true, blackMarketOnly=true, accent="ff3b6b", desc="Contraband rift phase shield (85% shield!)."},
}

-- Fast lookup map by block ID
local byId = {}
for _, spec in ipairs(CB.blocks) do
 byId[spec.id] = spec
end

function CB.get(kind)
 return byId[kind]
end

function CB.tier(id)
 local spec = byId[id]
 return (spec and spec.tier) or 0
end

function CB.statsLines(id)
 local spec = byId[id]
 if not spec then return {} end
 local out = {}
 if spec.tier then
  out[#out + 1] = "TIER: " .. (spec.blackMarketOnly and "V (VOID)" or tostring(spec.tier))
 end
 if spec.hp then out[#out + 1] = "HP: " .. tostring(spec.hp) end
 if spec.mass then out[#out + 1] = "MASS: " .. tostring(spec.mass) .. " t" end
 if spec.maxSpeed then out[#out + 1] = "SPEED: " .. tostring(spec.maxSpeed) .. " SU/s" end
 if spec.thrust then out[#out + 1] = "THRUST: " .. tostring(spec.thrust) end
 if spec.drillYield then out[#out + 1] = "YIELD: " .. tostring(spec.drillYield) end
 if spec.beanBonus then out[#out + 1] = "BEANS: +" .. tostring(math.floor((spec.beanBonus - 1) * 100 + 0.5)) .. "%" end
 if spec.batch then out[#out + 1] = "BATCH: x" .. tostring(spec.batch) end
 if spec.cargo then out[#out + 1] = "CARGO: +" .. tostring(spec.cargo) .. " kg" end
 if spec.o2 then out[#out + 1] = "O2: +" .. tostring(spec.o2) end
 if spec.fuel then out[#out + 1] = "FUEL: +" .. tostring(spec.fuel) end
 if spec.energy then out[#out + 1] = "ENERGY: " .. tostring(spec.energy) .. " kWh" end
 if spec.genRate then out[#out + 1] = "GEN: +" .. tostring(spec.genRate) .. "/s" end
 if spec.shield then out[#out + 1] = "SHIELD: " .. tostring(math.floor(spec.shield * 100 + 0.5)) .. "%" end
 if spec.damage then out[#out + 1] = "DMG: " .. tostring(spec.damage) end
 if spec.range then out[#out + 1] = "RANGE: " .. tostring(spec.range) end
 if spec.price then out[#out + 1] = "PRICE: " .. tostring(spec.price) .. " SC" end
 return out
end

function CB.mass(kind)
 local spec = byId[kind]
 if spec and type(spec.mass) == "number" and spec.mass > 0 then
  return spec.mass
 end
 if spec then
  local sx, sy, sz = spec.sx or 1, spec.sy or 1, spec.sz or 1
  return (sx * sy * sz) * 1.8
 end
 return 1.8
end

function CB.maxSpeed(kind)
 local spec = byId[kind]
 if spec and type(spec.maxSpeed) == "number" and spec.maxSpeed > 0 then
  return spec.maxSpeed
 end
 if spec and spec.role == "engine" then
  return 300
 end
 return 65
end

function CB.sizeLabel(kindOrSpec)
 local spec = (type(kindOrSpec) == "table") and kindOrSpec or byId[kindOrSpec]
 if not spec then return "1×1" end
 if spec.decorSize then return spec.decorSize end
 if spec.scale == "micro" then return "MICRO" end
 local sx, sy, sz = spec.sx or 1, spec.sy or 1, spec.sz or 1
 if sx == sy and sy == sz then
  return sx .. "×" .. sz
 end
 return sx .. "×" .. sy .. "×" .. sz
end

-- Normalized block unpacker accepting both {x=,y=,z=,kind=,rot=} and {x,y,z,kind,rot}
local function unpackBlock(b)
 if b.kind ~= nil then
  return b.x or 0, b.y or 0, b.z or 0, b.kind, (b.rot or 0) % 4
 end
 return b[1] or 0, b[2] or 0, b[3] or 0, b[4], (b[5] or 0) % 4
end

function CB.size(kind, rot)
 local spec = byId[kind]
 if not spec then return 1, 1, 1 end
 if ((rot or 0) % 2) == 1 then
  return spec.sz, spec.sy, spec.sx
 end
 return spec.sx, spec.sy, spec.sz
end

function CB.bounds(block)
 local x, y, z, kind, rot = unpackBlock(block)
 local sx, sy, sz = CB.size(kind, rot)
 return x, x + sx - 1, y, y + sy - 1, z, z + sz - 1
end

function CB.cells(block)
 local minX, maxX, minY, maxY, minZ, maxZ = CB.bounds(block)
 local out = {}
 for cx = minX, maxX do
  for cy = minY, maxY do
   for cz = minZ, maxZ do
    out[#out + 1] = {cx = cx, cy = cy, cz = cz}
   end
  end
 end
 return out
end

-- Local forward (-Z) mapped by CCW +90° steps around +Y
function CB.forwardDir(rot)
 local r = (rot or 0) % 4
 if r == 1 then return -1, 0
 elseif r == 2 then return 0, 1
 elseif r == 3 then return 1, 0
 end
 return 0, -1
end

function CB.isHelm(kind)
 return kind == 2 or kind == 59 or kind == 60
end

function CB.isEngine(kind)
 local s = byId[kind]
 return s ~= nil and s.role == "engine"
end

function CB.isDrill(kind)
 local s = byId[kind]
 return s ~= nil and s.role == "drill"
end

function CB.isRetro(kind)
 local s = byId[kind]
 return s ~= nil and s.role == "retro"
end

function CB.isGyro(kind)
 local s = byId[kind]
 return s ~= nil and s.role == "gyro"
end

function CB.isController(kind)
 local s = byId[kind]
 if not s then return false end
 local r = s.role
 return r == "helm" or r == "crewSeat" or r == "gunnerSeat" or r == "engineerSeat"
  or r == "button" or r == "sensor" or r == "timer"
end

local ACTION_BY_ID = {
 [122] = true, -- Space Shower Cabin
 [123] = true, -- Zero-G Vacuum Toilet
 [124] = true, -- Vanity Sink & Mirror
 [125] = true, -- Luxury Spa Jacuzzi
 [114] = true, -- Espresso Lounge Bar
 [136] = true, -- Holo Cinema Screen
 [138] = true, -- Medical Cryo-Pod
 [141] = true, -- Drop-Down Boarding Ramp
 [142] = true, -- Heavy Hangar Ramp Gate
 [82]  = true, -- Pressurization Air Vent
}

local ACTION_LABELS = {
 [123] = "FLUSH TOILET",
 [122] = "SHOWER",
 [124] = "SINK",
 [125] = "SPA JETS",
 [114] = "BREW ESPRESSO",
 [136] = "CINEMA",
 [138] = "MED-POD",
 [141] = "DROP RAMP",
 [142] = "MEGA RAMP",
 [32]  = "AIRLOCK",
 [33]  = "HANGAR GATE",
 [82]  = "AIR VENT",
 [81]  = "GRAVITY",
 [9]   = "DRILL",
 [89]  = "DRILL",
 [90]  = "DRILL",
 [143] = "DRILL",
 [144] = "DRILL",
 [145] = "DRILL",
 [146] = "DRILL",
 [147] = "DRILL",
 [152] = "VOID DRILL",
 [155] = "RAILCANNON",
 [13]  = "ROASTER",
 [94]  = "ROASTER",
 [156] = "ROASTER",
 [157] = "ROASTER",
 [158] = "VOID ROASTER",
 [14]  = "INFUSER",
 [95]  = "INFUSER",
 [159] = "INFUSER",
 [160] = "INFUSER",
 [161] = "VOID INFUSER",
 [15]  = "LIGHTS",
 [17]  = "SHIELD",
 [80]  = "SHIELD DOME",
 [167] = "SHIELD",
 [168] = "SHIELD",
 [169] = "VOID SHIELD",
 [34]  = "LANDING GEAR",
 [35]  = "LANDING GEAR",
 [58]  = "WARP DRIVE",
 [96]  = "DOCK CLAMP",
 [100] = "SIREN",
}

local WEAPON_MAG_SIZES = {
 [69] = 24, [74] = 24,
 [70] = 10, [72] = 10, [75] = 10, [76] = 10,
 [71] = 4,  [73] = 4,
 [77] = 16,
 [155] = 18,
}

function CB.isControllable(kind)
 if ACTION_BY_ID[kind] then return true end
 local s = byId[kind]
 if not s then return false end
 local r = s.role
 return r == "engine" or r == "retro" or r == "drill" or r == "roaster" or r == "infuser"
  or r == "spotlight" or r == "shield" or r == "door" or r == "hangarDoor" or r == "rampDoor"
  or r == "landingGear" or r == "weapon" or r == "turret" or r == "gravity"
  or r == "airVent" or r == "warp" or r == "siren" or r == "breaker" or r == "dockConnector"
end

function CB.defaultChannel(kind)
 if kind == 141 or kind == 142 or kind == 32 or kind == 33 or kind == 34 or kind == 35 or kind == 15 or kind == 82 then
  return 3
 elseif kind == 122 or kind == 123 or kind == 124 or kind == 125 or kind == 114 or kind == 136 or kind == 138
  or kind == 13 or kind == 14 or kind == 94 or kind == 95 or (kind >= 156 and kind <= 161) then
  return 2
 elseif (kind >= 69 and kind <= 77) or kind == 17 or kind == 100 or (kind >= 167 and kind <= 169) then
  return 4
 elseif kind == 9 or kind == 89 or kind == 90 or (kind >= 143 and kind <= 147) or kind == 152 then
  return 1
 elseif kind == 155 then
  return 1
 end
 local s = byId[kind]
 if not s then return 4 end
 local r = s.role
 if r == "drill" or r == "refinery" then return 1
 elseif r == "roaster" or r == "infuser" or r == "espresso" then return 2
 elseif r == "spotlight" or r == "door" or r == "hangarDoor" or r == "rampDoor" or r == "landingGear" or r == "cabinLight" or r == "airVent" then return 3
 elseif r == "weapon" or r == "turret" or r == "shield" or r == "warp" or r == "siren" then return 4
 end
 return 4
end

function CB.actionLabel(kind)
 local direct = ACTION_LABELS[kind]
 if direct then return direct end
 if kind and kind >= 74 and kind <= 77 then return "TURRET" end
 if kind and kind >= 69 and kind <= 73 then return "WEAPON" end
 return "ACTION"
end

function CB.weaponMagSize(kind)
 return WEAPON_MAG_SIZES[kind] or 10
end

local function cellKey(cx, cy, cz)
 return tostring(cx) .. "," .. tostring(cy) .. "," .. tostring(cz)
end

-- True 3D flood-fill pressurization solver.
-- Pads the ship/station bounding box by 1 cell on all 6 faces as exterior vacuum.
-- Airtight non-hollow blocks (and closed door/hangarDoor/rampDoor blocks) seal against airflow.
-- Open doors (doorStates[i] == true), empty air, hollow corridors (27), and interior
-- fittings (vents, seats, consoles, gravity gens, stairs, ladders, lamps, etc.) are breathable.
function CB.computePressurization(blocks, doorStates)
 local emptyRes = {
  pressurized = {},
  cellCount = 0,
  sealedPockets = 0,
  ventCount = 0,
  breached = false,
  isCellPressurized = function() return false end,
 }
 if not blocks or #blocks == 0 then
  return emptyRes
 end

 doorStates = doorStates or {}
 local minX, maxX = math.huge, -math.huge
 local minY, maxY = math.huge, -math.huge
 local minZ, maxZ = math.huge, -math.huge

 local sealed = {}
 local vents = {}
 local ventCount = 0

 for i, blk in ipairs(blocks) do
  local _, _, _, kind, _ = unpackBlock(blk)
  local spec = byId[kind]
  local bx0, bx1, by0, by1, bz0, bz1 = CB.bounds(blk)
  if bx0 < minX then minX = bx0 end
  if bx1 > maxX then maxX = bx1 end
  if by0 < minY then minY = by0 end
  if by1 > maxY then maxY = by1 end
  if bz0 < minZ then minZ = bz0 end
  if bz1 > maxZ then maxZ = bz1 end

  if spec then
   local isDoor = (spec.role == "door" or spec.role == "hangarDoor" or spec.role == "rampDoor" or kind == 141 or kind == 142)
   local isOpen = isDoor and (doorStates[i] == true)
   local blocksAir = (spec.airtight == true) and (not spec.hollow) and (not isOpen)
   for cx = bx0, bx1 do
    for cy = by0, by1 do
     for cz = bz0, bz1 do
      local k = cellKey(cx, cy, cz)
      if blocksAir then
       sealed[k] = true
      end
      if spec.role == "airVent" then
       vents[k] = {cx, cy, cz}
       ventCount += 1
      end
     end
    end
   end
  end
 end

 -- Pad bounding box by 1 cell on all 6 faces for guaranteed exterior vacuum shell
 local gx0, gx1 = minX - 1, maxX + 1
 local gy0, gy1 = minY - 1, maxY + 1
 local gz0, gz1 = minZ - 1, maxZ + 1

 -- Step 1: BFS vacuum flood-fill from exterior corner (gx0, gy0, gz0)
 local vacuum = {}
 local dirs = {{1,0,0},{-1,0,0},{0,1,0},{0,-1,0},{0,0,1},{0,0,-1}}
 local qx, qy, qz = {gx0}, {gy0}, {gz0}
 local qh, qt = 1, 1
 vacuum[cellKey(gx0, gy0, gz0)] = true

 while qh <= qt do
  local x, y, z = qx[qh], qy[qh], qz[qh]
  qh += 1
  for d = 1, 6 do
   local dir = dirs[d]
   local nx, ny, nz = x + dir[1], y + dir[2], z + dir[3]
   if nx >= gx0 and nx <= gx1 and ny >= gy0 and ny <= gy1 and nz >= gz0 and nz <= gz1 then
    local nk = cellKey(nx, ny, nz)
    if not vacuum[nk] and not sealed[nk] then
     vacuum[nk] = true
     qt += 1
     qx[qt], qy[qt], qz[qt] = nx, ny, nz
    end
   end
  end
 end

 -- Check if any air vent was exposed to exterior vacuum
 local breached = false
 for vk in pairs(vents) do
  if vacuum[vk] then
   breached = true
   break
  end
 end

 -- Step 2: Discover connected sealed interior pockets and pressurize those with >= 1 airVent
 local visited = {}
 local pressurized = {}
 local cellCount = 0
 local sealedPockets = 0

 for x = minX, maxX do
  for y = minY, maxY do
   for z = minZ, maxZ do
    local k = cellKey(x, y, z)
    if not vacuum[k] and not sealed[k] and not visited[k] then
     sealedPockets += 1
     local pocketKeys = {k}
     local hasVent = (vents[k] ~= nil)
     visited[k] = true
     local px, py, pz = {x}, {y}, {z}
     local ph, pt = 1, 1
     while ph <= pt do
      local cx, cy, cz = px[ph], py[ph], pz[ph]
      ph += 1
      for d = 1, 6 do
       local dir = dirs[d]
       local nx, ny, nz = cx + dir[1], cy + dir[2], cz + dir[3]
       if nx >= minX and nx <= maxX and ny >= minY and ny <= maxY and nz >= minZ and nz <= maxZ then
        local nk = cellKey(nx, ny, nz)
        if not vacuum[nk] and not sealed[nk] and not visited[nk] then
         visited[nk] = true
         pocketKeys[#pocketKeys + 1] = nk
         if vents[nk] then hasVent = true end
         pt += 1
         px[pt], py[pt], pz[pt] = nx, ny, nz
        end
       end
      end
     end
     if hasVent then
      for _, pk in ipairs(pocketKeys) do
       pressurized[pk] = true
       cellCount += 1
      end
     end
    end
   end
  end
 end

 return {
  pressurized = pressurized,
  cellCount = cellCount,
  sealedPockets = sealedPockets,
  ventCount = ventCount,
  breached = breached,
  isCellPressurized = function(cx, cy, cz)
   return pressurized[cellKey(cx, cy, cz)] == true
  end,
 }
end

-- Pure-Luau 3D conveyor pipe & port network solver (zero Roblox dependencies).
-- Accepts both {x, y, z, kind, rot} array format and {x=, y=, z=, kind=, rot=} table format.
-- Two conveyor blocks connect when their bounding boxes are face-to-face touching (boxGap == 1).
local function boxGap(ax0, ax1, ay0, ay1, az0, az1, bx0, bx1, by0, by1, bz0, bz1)
 local gx = math.max(0, bx0 - ax1, ax0 - bx1)
 local gy = math.max(0, by0 - ay1, ay0 - by1)
 local gz = math.max(0, bz0 - az1, az0 - bz1)
 return gx + gy + gz
end

function CB.computeConveyorGraph(blocks)
 local compOf = {}
 local compRoles = {}
 local roasterFed = {}
 local infuserFed = {}
 local weaponFed = {}
 local refineryFed = {}
 local o2GenFed = {}
 local drillFed = {}
 local drillTarget = {}
 local engineFuelFed = {}
 local fuelTankFed = {}
 local o2TankFed = {}
 local airVentFed = {}
 local cargoFed = {}
 local warnings = {}
 local seenWarn = {}

 local function addWarn(msg)
  if not seenWarn[msg] then
   seenWarn[msg] = true
   warnings[#warnings + 1] = msg
  end
 end

 local function isConnected(a, b)
  local ca = compOf[a]
  return ca ~= nil and ca == compOf[b]
 end

 local function hasSource(idx, roleSet)
  local cid = compOf[idx]
  if not cid then return false end
  local roles = compRoles[cid]
  if not roles then return false end
  if type(roleSet) == "string" then
   return roles[roleSet] == true
  end
  if type(roleSet) == "table" then
   for k, v in pairs(roleSet) do
    if type(k) == "number" then
     if roles[v] then return true end
    elseif v and roles[k] then
     return true
    end
   end
  end
  return false
 end

 if not blocks or #blocks == 0 then
  return {
   compOf = compOf,
   networkCount = 0,
   roasterFed = roasterFed,
   infuserFed = infuserFed,
   weaponFed = weaponFed,
   refineryFed = refineryFed,
   o2GenFed = o2GenFed,
   drillFed = drillFed,
   drillTarget = drillTarget,
   engineFuelFed = engineFuelFed,
   fuelTankFed = fuelTankFed,
   o2TankFed = o2TankFed,
   airVentFed = airVentFed,
   cargoFed = cargoFed,
   warnings = warnings,
   isConnected = isConnected,
   hasSource = hasSource,
  }
 end

 local convIndices = {}
 local convBounds = {}
 local convRole = {}
 local cellOwner = {}
 local hasExtFuel = false

 for i, blk in ipairs(blocks) do
  local _, _, _, kind, _ = unpackBlock(blk)
  local spec = byId[kind]
  if spec and spec.conveyor == true then
   local bx0, bx1, by0, by1, bz0, bz1 = CB.bounds(blk)
   convIndices[#convIndices + 1] = i
   convBounds[i] = {bx0, bx1, by0, by1, bz0, bz1}
   convRole[i] = spec.role
   if spec.role == "fuel" then hasExtFuel = true end
   for cx = bx0, bx1 do
    for cy = by0, by1 do
     for cz = bz0, bz1 do
      cellOwner[cellKey(cx, cy, cz)] = i
     end
    end
   end
  end
 end

 local dirs = {{1,0,0},{-1,0,0},{0,1,0},{0,-1,0},{0,0,1},{0,0,-1}}
 local compId = 0

 for _, startIdx in ipairs(convIndices) do
  if not compOf[startIdx] then
   compId += 1
   compOf[startIdx] = compId
   local roles = {}
   compRoles[compId] = roles
   local queue = {startIdx}
   local qh, qt = 1, 1
   while qh <= qt do
    local cur = queue[qh]
    qh += 1
    local r = convRole[cur]
    if r then roles[r] = true end
    local bb = convBounds[cur]
    for cx = bb[1], bb[2] do
     for cy = bb[3], bb[4] do
      for cz = bb[5], bb[6] do
       for d = 1, 6 do
        local dir = dirs[d]
        local nxt = cellOwner[cellKey(cx + dir[1], cy + dir[2], cz + dir[3])]
        if nxt and nxt ~= cur and not compOf[nxt] then
         local nb = convBounds[nxt]
         if boxGap(bb[1], bb[2], bb[3], bb[4], bb[5], bb[6], nb[1], nb[2], nb[3], nb[4], nb[5], nb[6]) == 1 then
          compOf[nxt] = compId
          qt += 1
          queue[qt] = nxt
         end
        end
       end
      end
     end
    end
   end
  end
 end

 for _, idx in ipairs(convIndices) do
  local cid = compOf[idx]
  local roles = compRoles[cid] or {}
  local r = convRole[idx]
  if r == "roaster" then
   local fed = (roles.cargo == true) or (roles.helm == true)
   roasterFed[idx] = fed
   if not fed then
    addWarn("Coffee Roaster #" .. tostring(idx) .. " needs Conveyor Pipe to Cargo/Cockpit")
   end
  elseif r == "infuser" then
   local fed = (roles.roaster == true) or (roles.cargo == true) or (roles.helm == true)
   infuserFed[idx] = fed
   if not fed then
    addWarn("Grinder #" .. tostring(idx) .. " needs Conveyor Pipe to Roaster/Cargo")
   end
  elseif r == "weapon" or r == "turret" then
   local fed = (roles.ammo == true) or (roles.helm == true)
   weaponFed[idx] = fed
   if not fed then
    local label = (r == "turret") and "Turret #" or "Weapon #"
    addWarn(label .. tostring(idx) .. " needs Conveyor Pipe to Munitions Bay/Cockpit")
   end
  elseif r == "refinery" then
   local fed = (roles.cargo == true) or (roles.helm == true) or (roles.drill == true)
   refineryFed[idx] = fed
   if not fed then
    addWarn("Refinery #" .. tostring(idx) .. " needs Conveyor Pipe to Cargo/Cockpit")
   end
  elseif r == "o2Gen" then
   local fed = (roles.cargo == true) or (roles.helm == true) or (roles.drill == true)
   o2GenFed[idx] = fed
   if not fed then
    addWarn("O2/H2 Gen #" .. tostring(idx) .. " needs Conveyor Pipe to Cargo/Cockpit")
   end
  elseif r == "drill" then
   local fed = (roles.cargo == true) or (roles.helm == true)
   drillFed[idx] = fed
   drillTarget[idx] = roles.cargo and "CARGO" or (roles.helm and "COCKPIT" or nil)
   if not fed then
    addWarn("Drill #" .. tostring(idx) .. " needs Pipe to Cargo Pod or Cockpit")
   end
  elseif r == "engine" then
   local fed = (roles.fuel == true) or (roles.helm == true)
   engineFuelFed[idx] = fed
   if not fed and (hasExtFuel or #blocks > CB.ENGINE_PIPE_MIN_BLOCKS) then
    addWarn("Engine #" .. tostring(idx) .. " needs Pipe to Fuel Tank or Cockpit")
   end
  elseif r == "fuel" then
   local fed = (roles.engine == true) or (roles.helm == true)
   fuelTankFed[idx] = fed
   if not fed then
    addWarn("Fuel Tank #" .. tostring(idx) .. " needs Pipe to Engine or Cockpit")
   end
  elseif r == "o2" then
   local fed = (roles.helm == true) or (roles.airVent == true) or (roles.o2Gen == true)
   o2TankFed[idx] = fed
   if not fed then
    addWarn("O2 Tank #" .. tostring(idx) .. " needs Pipe to Cockpit/Air Vent/O2 Gen")
   end
  elseif r == "airVent" then
   local fed = (roles.o2 == true) or (roles.o2Gen == true) or (roles.helm == true)
   airVentFed[idx] = fed
  elseif r == "cargo" then
   local fed = (roles.drill == true) or (roles.helm == true) or (roles.roaster == true) or (roles.infuser == true) or (roles.refinery == true)
   cargoFed[idx] = fed
  end
 end

 return {
  compOf = compOf,
  networkCount = compId,
  roasterFed = roasterFed,
  infuserFed = infuserFed,
  weaponFed = weaponFed,
  refineryFed = refineryFed,
  o2GenFed = o2GenFed,
  drillFed = drillFed,
  drillTarget = drillTarget,
  engineFuelFed = engineFuelFed,
  fuelTankFed = fuelTankFed,
  o2TankFed = o2TankFed,
  airVentFed = airVentFed,
  cargoFed = cargoFed,
  warnings = warnings,
  isConnected = isConnected,
  hasSource = hasSource,
 }
end

-- === ROTATION & GEOMETRY HELPERS FOR SCULPTOR ===
local function rotXZ(dx, dz, rot)
 if rot == 1 then return dz, -dx
 elseif rot == 2 then return -dx, -dz
 elseif rot == 3 then return -dz, dx
 end
 return dx, dz
end

local function setShape(a, shapeName)
 if hasRoblox and a and Enum.PartType[shapeName] then
  a.Shape = Enum.PartType[shapeName]
 end
 return a
end

local function setTrans(a, t)
 if a then a.Transparency = t end
 return a
end

local function setName(a, n)
 if a then a.Name = n end
 return a
end

local function setAttr(a, k, v)
 if a and a.SetAttribute then
  a:SetAttribute(k, v)
 end
 return a
end

local function setSolid(a, s)
 if a then
  a.CanCollide = (s == true)
  a.CanQuery = true
 end
 return a
end

-- Place oriented CFrame relative to block center (cx, cy, cz), local offsets rotated by rot*90° around +Y,
-- plus optional local Euler tilt (rxDeg, ryDeg, rzDeg) BEFORE block rotation.
local function orientPart(a, cx, cy, cz, rdx, dy, rdz, w, h, d, ryawRad, rxDeg, ryDeg, rzDeg)
 if not a then return nil end
 if hasRoblox and CF and CFA then
  a.Size = V(w, h, d)
  a.CFrame = CF(cx + rdx, cy + dy, cz + rdz)
   * CFA(0, ryawRad, 0)
   * CFA(math.rad(rxDeg or 0), math.rad(ryDeg or 0), math.rad(rzDeg or 0))
 end
 return a
end

-- Replace a standard Part with a real WedgePart preserving attributes & properties (for razor-sharp slopes)
local function makeWedge(a, cx, cy, cz, rdx, dy, rdz, w, h, d, ryawRad, rxDeg, ryDeg, rzDeg)
 if not (hasRoblox and a and CF and CFA) then return a end
 local wp = Instance.new("WedgePart")
 wp.Name = a.Name
 wp.Anchored = a.Anchored
 wp.Material = a.Material
 wp.Color = a.Color
 wp.Transparency = a.Transparency
 wp.CanCollide = a.CanCollide
 wp.CanQuery = a.CanQuery
 wp.CanTouch = a.CanTouch
 wp.CastShadow = a.CastShadow
 if a.GetAttributes then
  for k, v in pairs(a:GetAttributes()) do
   wp:SetAttribute(k, v)
  end
 end
 wp.Size = V(w, h, d)
 wp.CFrame = CF(cx + rdx, cy + dy, cz + rdz)
  * CFA(0, ryawRad, 0)
  * CFA(math.rad(rxDeg or 0), math.rad(ryDeg or 0), math.rad(rzDeg or 0))
 wp.Parent = a.Parent
 a:Destroy()
 return wp
end

-- Corner wedge variant for hull corners (20, 23)
local function makeCornerWedge(a, cx, cy, cz, rdx, dy, rdz, w, h, d, ryawRad, ryDeg)
 if not (hasRoblox and a and CF and CFA) then return a end
 local cw = Instance.new("CornerWedgePart")
 cw.Name = a.Name
 cw.Anchored = a.Anchored
 cw.Material = a.Material
 cw.Color = a.Color
 cw.Transparency = a.Transparency
 cw.CanCollide = a.CanCollide
 cw.CanQuery = a.CanQuery
 cw.CanTouch = a.CanTouch
 cw.CastShadow = a.CastShadow
 if a.GetAttributes then
  for k, v in pairs(a:GetAttributes()) do
   cw:SetAttribute(k, v)
  end
 end
 cw.Size = V(w, h, d)
 cw.CFrame = CF(cx + rdx, cy + dy, cz + rdz) * CFA(0, ryawRad + math.rad(ryDeg or 0), 0)
 cw.Parent = a.Parent
 a:Destroy()
 return cw
end

-- Parametric multi-part 3D sculptor for all 149 blocks.
-- (cx, cy, cz) is the world center of the block's full rotated bounding box.
-- partFn(dx, dy, dz, w, h, d, hexColor, material, solid?) places a part at (cx+dx, cy+dy, cz+dz).
-- CB.sculpt handles rotating local offsets (dx, dz) and dimensions (w, d) by rot * 90° around +Y.
function CB.sculpt(kind, rot, cx, cy, cz, partFn, ctx)
 ctx = ctx or {}
 rot = (rot or 0) % 4
 local ryawRad = rot * (math.pi * 0.5)
 local spec = byId[kind]
 local idx = ctx.index
 local hull = ctx.hull or P.steel
 local accent = ctx.accent or (spec and spec.accent) or P.cyan

 -- Axis-aligned local box rotated by rot*90°
 local function p(dx, dy, dz, w, h, d, hex, mat, solid)
  local rdx, rdz = rotXZ(dx, dz, rot)
  local rw, rd = ((rot % 2) == 1) and d or w, ((rot % 2) == 1) and w or d
  local a = partFn(rdx, dy, rdz, rw, h, rd, hex or hull, mat or M.Metal, solid)
  if solid ~= nil then setSolid(a, solid) end
  return a
 end

 -- Tilted/arbitrary-rotation local box (preserves exact unswapped w,h,d + Euler rotation)
 local function tp(dx, dy, dz, w, h, d, hex, mat, solid, rx, ry, rz)
  local rdx, rdz = rotXZ(dx, dz, rot)
  local a = partFn(rdx, dy, rdz, w, h, d, hex or hull, mat or M.Metal, solid)
  if solid ~= nil then setSolid(a, solid) end
  return orientPart(a, cx, cy, cz, rdx, dy, rdz, w, h, d, ryawRad, rx, ry, rz)
 end

 -- Local cylinder (axis: "X" = along left/right, "Y" = vertical, "Z" = along fore/aft)
 local function cyl(dx, dy, dz, len, diam, hex, mat, axis, solid)
  axis = axis or "Z"
  local rx, ry, rz = 0, 0, 0
  if axis == "Y" then rz = 90
  elseif axis == "Z" then ry = 90
  end
  local a = tp(dx, dy, dz, len, diam, diam, hex, mat, solid, rx, ry, rz)
  return setShape(a, "Cylinder")
 end

 local function ball(dx, dy, dz, diam, hex, mat, solid)
  local a = p(dx, dy, dz, diam, diam, diam, hex, mat, solid)
  return setShape(a, "Ball")
 end

 local function wedge(dx, dy, dz, w, h, d, hex, mat, solid, rx, ry, rz)
  local rdx, rdz = rotXZ(dx, dz, rot)
  local a = partFn(rdx, dy, rdz, w, h, d, hex or hull, mat or M.Metal, solid)
  if solid ~= nil then setSolid(a, solid) end
  return makeWedge(a, cx, cy, cz, rdx, dy, rdz, w, h, d, ryawRad, rx, ry, rz)
 end

 local function cwedge(dx, dy, dz, w, h, d, hex, mat, solid, ry)
  local rdx, rdz = rotXZ(dx, dz, rot)
  local a = partFn(rdx, dy, rdz, w, h, d, hex or hull, mat or M.Metal, solid)
  if solid ~= nil then setSolid(a, solid) end
  return makeCornerWedge(a, cx, cy, cz, rdx, dy, rdz, w, h, d, ryawRad, ry)
 end

 local function neon(dx, dy, dz, w, h, d, hex)
  return p(dx, dy, dz, w, h, d, hex or accent, M.Neon, false)
 end

 local function glassBox(dx, dy, dz, w, h, d, hex, trans, solid)
  local a = p(dx, dy, dz, w, h, d, hex or P.glass, M.Glass, solid)
  setTrans(a, trans or 0.52)
  return a
 end

 -- Helper: armored chassis base matching footprint (sx, sz)
 local function basePad(w, d, y, h, hex)
  p(0, y, 0, w, h, d, hex or hull, M.Metal, true)
  p(0, y + h * 0.5 + 0.04, 0, w * 0.9, 0.08, d * 0.9, P.ink, M.Metal, false)
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * (w * 0.42), y + h * 0.5 + 0.06, sz * (d * 0.42), 0.22, 0.1, 0.22, P.brass, M.Metal, false)
   end
  end
 end

 -- Helper: sculpted thruster nozzle stack oriented along -Z (rear = +Z)
 local function thrusterCluster(scaleX, scaleY, scaleZ, glowHex, isRetro, isIon)
  local dir = isRetro and -1 or 1
  local w = 2.9 * scaleX
  local h = 2.9 * scaleY
  local len = 2.9 * scaleZ
  local diam = math.min(w, h)
  -- Shroud housing
  cyl(0, 0, -dir * len * 0.22, len * 0.44, diam * 0.92, hull, M.Metal, "Z", true)
  cyl(0, 0, dir * len * 0.04, len * 0.12, diam * 0.98, P.brass, M.Metal, "Z", true)
  cyl(0, 0, dir * len * 0.24, len * 0.34, diam * 0.80, P.ink, M.Metal, "Z", true)
  cyl(0, 0, dir * len * 0.40, len * 0.14, diam * 0.90, P.slate, M.Metal, "Z", true)
  -- Glowing exhaust core & ring
  local ring = cyl(0, 0, dir * len * 0.46, len * 0.06, diam * 0.72, glowHex, M.Neon, "Z", false)
  setName(ring, "ThrusterGlow")
  local throat = cyl(0, 0, dir * len * 0.49, len * 0.05, diam * 0.44, isIon and P.cyan or P.white, M.Neon, "Z", false)
  setName(throat, "ThrusterGlow")
  -- Structural cowling ribs (4 corners)
  for _, s1 in ipairs({-1, 1}) do
   for _, s2 in ipairs({-1, 1}) do
    p(s1 * diam * 0.34, s2 * diam * 0.34, -dir * len * 0.02, diam * 0.14, diam * 0.14, len * 0.72, P.slate, M.Metal, true)
    neon(s1 * diam * 0.36, s2 * diam * 0.36, dir * len * 0.18, diam * 0.05, diam * 0.05, len * 0.18, glowHex)
   end
  end
 end

 -- Helper: armored reactor cube with glowing plasma core
 local function reactorBlock(scale, coreHex, isAntimatter)
  local s = 2.9 * scale
  local half = s * 0.5
  -- Top & bottom armored plinths
  p(0, -half + s * 0.1, 0, s * 0.94, s * 0.2, s * 0.94, hull, M.Metal, true)
  p(0, half - s * 0.1, 0, s * 0.94, s * 0.2, s * 0.94, hull, M.Metal, true)
  -- Brass containment trim
  p(0, -half + s * 0.22, 0, s * 0.98, s * 0.06, s * 0.98, P.brass, M.Metal, false)
  p(0, half - s * 0.22, 0, s * 0.98, s * 0.06, s * 0.98, P.brass, M.Metal, false)
  -- 4 corner containment pillars
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * s * 0.36, 0, sz * s * 0.36, s * 0.2, s * 0.72, s * 0.2, P.slate, M.Metal, true)
    neon(sx * s * 0.41, 0, sz * s * 0.41, s * 0.04, s * 0.46, s * 0.04, coreHex)
   end
  end
  -- Glass containment cylinder + glowing core
  local glassCyl = cyl(0, 0, 0, s * 0.62, s * 0.66, P.glass, M.Glass, "Y", false)
  setTrans(glassCyl, 0.56)
  local core = ball(0, 0, 0, s * (isAntimatter and 0.48 or 0.40), coreHex, M.Neon, false)
  setName(core, "ReactorCore")
  -- Equatorial magnetic rings
  for _, yOff in ipairs({-s * 0.18, 0, s * 0.18}) do
   cyl(0, yOff, 0, s * 0.05, s * 0.72, isAntimatter and P.brass or P.ink, M.Metal, "Y", false)
  end
  if isAntimatter then
   for j = 0, 5 do
    local t = math.rad(j * 60)
    local fin = tp(math.cos(t) * s * 0.38, 0, math.sin(t) * s * 0.38, s * 0.06, s * 0.56, s * 0.18, P.violet, M.Neon, false, 0, -j * 60, 0)
    setName(fin, "AntimatterRing")
   end
  end
 end

 -- Helper: chair builder for Command seats
 local function buildSeat(cxOff, yBase, seatColor, consoleHex, hasArmrests, isCaptain)
  local w = isCaptain and 1.9 or 1.65
  p(cxOff, yBase + 0.18, 0.1, w, 0.36, 1.5, P.ink, M.Fabric, true)
  p(cxOff, yBase + 1.15, 0.82, w * 0.94, 1.85, 0.3, hull, M.Fabric, true)
  p(cxOff, yBase + 1.25, 0.64, w * 0.72, 1.38, 0.14, seatColor, M.Fabric, false)
  p(cxOff, yBase + 2.28, 0.72, w * 0.58, 0.46, 0.26, P.ink, M.Fabric, false)
  p(cxOff, yBase + 1.78, 1.0, w * 1.02, 0.16, 0.14, P.ivory, M.Metal, false)
  if hasArmrests then
   for _, s in ipairs({-1, 1}) do
    p(cxOff + s * (w * 0.54), yBase + 0.62, -0.05, 0.22, 0.65, 1.55, P.slate, M.Metal, true)
    p(cxOff + s * (w * 0.54), yBase + 0.98, -0.18, 0.28, 0.12, 1.35, P.ink, M.Metal, false)
    neon(cxOff + s * (w * 0.54), yBase + 1.06, -0.58, 0.18, 0.06, 0.44, consoleHex)
   end
  end
 end

 -- Helper: turret mount + head + barrels
 local function buildTurret(scale, wpnType, barrelCount, glowHex)
  local s = 2.9 * scale
  local half = s * 0.5
  -- Armored base ring
  cyl(0, -half + s * 0.14, 0, s * 0.28, s * 0.86, hull, M.Metal, "Y", true)
  cyl(0, -half + s * 0.30, 0, s * 0.08, s * 0.74, P.brass, M.Metal, "Y", false)
  -- Turret head housing
  local head = p(0, -half + s * 0.56, s * 0.08, s * 0.56, s * 0.40, s * 0.60, P.slate, M.Metal, true)
  setName(head, "TurretHead")
  setAttr(head, "TurretIndex", idx)
  setAttr(head, "TurretKind", wpnType)
  local visor = neon(0, -half + s * 0.64, -s * 0.23, s * 0.36, s * 0.08, 0.06, glowHex)
  setName(visor, "TurretHead")
  setAttr(visor, "TurretIndex", idx)
  setAttr(visor, "TurretKind", wpnType)
  local cap = p(0, -half + s * 0.79, s * 0.08, s * 0.42, s * 0.08, s * 0.44, P.ivory, M.Metal, false)
  setName(cap, "TurretHead")
  setAttr(cap, "TurretIndex", idx)
  -- Twin or single barrel(s)
  local offsets = (barrelCount == 2) and {-s * 0.18, s * 0.18} or {0}
  for _, ox in ipairs(offsets) do
   local br = cyl(ox, -half + s * 0.54, -s * 0.44, s * 0.68, s * (wpnType == "railgun" and 0.16 or 0.12), P.ink, M.Metal, "Z", false)
   setName(br, "TurretBarrel")
   setAttr(br, "TurretIndex", idx)
   setAttr(br, "TurretKind", wpnType)
   local tip = cyl(ox, -half + s * 0.54, -s * 0.78, s * 0.08, s * 0.15, glowHex, M.Neon, "Z", false)
   setName(tip, "TurretBarrel")
   setAttr(tip, "TurretIndex", idx)
   setAttr(tip, "TurretKind", wpnType)
   if wpnType == "railgun" then
    for _, sy in ipairs({-1, 1}) do
     local rail = p(ox, -half + s * 0.54 + sy * s * 0.11, -s * 0.44, s * 0.07, s * 0.05, s * 0.74, P.brass, M.Metal, false)
     setName(rail, "TurretBarrel")
     setAttr(rail, "TurretIndex", idx)
    end
   end
  end
 end

 -- Helper: crisp flush brass/amber conveyor port flange centered on a grid-cell face.
 -- Outer face sits strictly inside ±(s*1.5) (at ±1.489 / ±2.989 / ±4.489 for center ±1.44 / ±2.94 / ±4.44).
 local function conveyorPort(dx, dy, dz, face, scale)
  local sc = scale or 1
  if sc < 0.78 then sc = 0.78 elseif sc > 1.05 then sc = 1.05 end
  if ctx and ctx.onPort then
   ctx.onPort(kind, dx, dy, dz, face, spec and spec.sx or 1, spec and spec.sy or 1, spec and spec.sz or 1)
  end
  local outer = 1.92 * sc
  local inner = 1.44 * sc
  local bore = 0.96 * sc
  local bolt = 0.18 * sc
  local bo = outer * 0.39
  if face == "+X" or face == "-X" then
   local s = (face == "+X") and 1 or -1
   p(dx - s * 0.006, dy, dz, 0.088, outer, outer, P.brass, M.Metal, false)
   p(dx + s * 0.006, dy, dz, 0.076, inner, inner, P.ink, M.Metal, false)
   neon(dx + s * 0.016, dy, dz, 0.062, bore + 0.14 * sc, bore + 0.14 * sc, P.amber)
   p(dx + s * 0.022, dy, dz, 0.054, bore * 0.72, bore * 0.72, P.slate, M.Metal, false)
   for _, sy in ipairs({-1, 1}) do
    for _, sz in ipairs({-1, 1}) do
     p(dx + s * 0.012, dy + sy * bo, dz + sz * bo, 0.064, bolt, bolt, P.ivory, M.Metal, false)
    end
   end
  elseif face == "+Y" or face == "-Y" then
   local s = (face == "+Y") and 1 or -1
   p(dx, dy - s * 0.006, dz, outer, 0.088, outer, P.brass, M.Metal, false)
   p(dx, dy + s * 0.006, dz, inner, 0.076, inner, P.ink, M.Metal, false)
   neon(dx, dy + s * 0.016, dz, bore + 0.14 * sc, 0.062, bore + 0.14 * sc, P.amber)
   p(dx, dy + s * 0.022, dz, bore * 0.72, 0.054, bore * 0.72, P.slate, M.Metal, false)
   for _, sx in ipairs({-1, 1}) do
    for _, sz in ipairs({-1, 1}) do
     p(dx + sx * bo, dy + s * 0.012, dz + sz * bo, bolt, 0.064, bolt, P.ivory, M.Metal, false)
    end
   end
  else
   local s = (face == "+Z") and 1 or -1
   p(dx, dy, dz - s * 0.006, outer, outer, 0.088, P.brass, M.Metal, false)
   p(dx, dy, dz + s * 0.006, inner, inner, 0.076, P.ink, M.Metal, false)
   neon(dx, dy, dz + s * 0.016, bore + 0.14 * sc, bore + 0.14 * sc, 0.062, P.amber)
   p(dx, dy, dz + s * 0.022, bore * 0.72, bore * 0.72, 0.054, P.slate, M.Metal, false)
   for _, sx in ipairs({-1, 1}) do
    for _, sy in ipairs({-1, 1}) do
     p(dx + sx * bo, dy + sy * bo, dz + s * 0.012, bolt, bolt, 0.064, P.ivory, M.Metal, false)
    end
   end
  end
 end

 -- Helper: conveyor pipe arm extending from origin to a block face with glass window & glowing amber strip
 local function pipeArm(face, glowHex)
  local gHex = glowHex or P.amber
  local tubeD = 1.24
  local armLen = 1.44
  local mid = 0.72
  if face == "+X" or face == "-X" then
   local s = (face == "+X") and 1 or -1
   cyl(s * mid, 0, 0, armLen, tubeD, P.slate, M.Metal, "X", true)
   glassBox(s * mid, 0.56, 0, armLen * 0.64, 0.18, 0.44, P.glass, 0.42, false)
   neon(s * mid, 0.48, 0, armLen * 0.62, 0.08, 0.24, gHex)
   neon(s * mid, 0, 0.58, armLen * 0.62, 0.12, 0.08, gHex)
   neon(s * mid, 0, -0.58, armLen * 0.62, 0.12, 0.08, gHex)
   conveyorPort(s * 1.44, 0, 0, face, 1.0)
  elseif face == "+Y" or face == "-Y" then
   local s = (face == "+Y") and 1 or -1
   cyl(0, s * mid, 0, armLen, tubeD, P.slate, M.Metal, "Y", true)
   glassBox(0, s * mid, -0.56, 0.44, armLen * 0.64, 0.18, P.glass, 0.42, false)
   neon(0, s * mid, -0.48, 0.24, armLen * 0.62, 0.08, gHex)
   neon(0.58, s * mid, 0, 0.08, armLen * 0.62, 0.12, gHex)
   neon(-0.58, s * mid, 0, 0.08, armLen * 0.62, 0.12, gHex)
   conveyorPort(0, s * 1.44, 0, face, 1.0)
  else
   local s = (face == "+Z") and 1 or -1
   cyl(0, 0, s * mid, armLen, tubeD, P.slate, M.Metal, "Z", true)
   glassBox(0, 0.56, s * mid, 0.44, 0.18, armLen * 0.64, P.glass, 0.42, false)
   neon(0, 0.48, s * mid, 0.24, 0.08, armLen * 0.62, gHex)
   neon(0.58, 0, s * mid, 0.08, 0.12, armLen * 0.62, gHex)
   neon(-0.58, 0, s * mid, 0.08, 0.12, armLen * 0.62, gHex)
   conveyorPort(0, 0, s * 1.44, face, 1.0)
  end
 end

 -- ================= BLOCK DISPATCH (1..115) =================

 -- 1: Hull plate (sleek beveled plate with porcelain top, rib frames & subtle accent pips)
 if kind == 1 then
  p(0, 0, 0, 2.94, 2.66, 2.94, hull, M.Metal, true)
  p(0, 1.38, 0, 2.74, 0.18, 2.74, P.ivory, M.Metal, true)
  p(0, 1.47, 0, 2.38, 0.04, 2.38, P.slate, M.Metal, false)
  p(0, -1.38, 0, 2.82, 0.16, 2.82, P.slate, M.Metal, true)
  p(0, -0.78, 0, 2.99, 0.20, 2.99, P.brass, M.Metal, false)
  p(0, 0.84, 0, 2.99, 0.10, 2.99, P.ink, M.Metal, false)
  for _, sx in ipairs({-1, 1}) do
   p(sx * 1.48, 0, 0, 0.08, 1.56, 0.22, P.slate, M.Metal, false)
   p(0, 0, sx * 1.48, 0.22, 1.56, 0.08, P.slate, M.Metal, false)
   for _, sz in ipairs({-1, 1}) do
    p(sx * 1.34, 0.02, sz * 1.34, 0.30, 2.70, 0.30, P.slate, M.Metal, true)
    neon(sx * 1.47, 0.84, sz * 1.18, 0.05, 0.08, 0.24, P.cyan)
   end
  end

 -- 2: Cockpit (1x2x1 enclosed command pod with canopy & helm console)
 elseif kind == 2 then
  p(0, -2.72, 0, 2.94, 0.52, 2.94, hull, M.Metal, true)
  p(0, 2.72, 0, 2.86, 0.52, 2.86, hull, M.Metal, true)
  p(0, 0, 1.24, 2.92, 5.2, 0.48, hull, M.Metal, true)
  for _, sx in ipairs({-1, 1}) do
   p(sx * 1.32, -0.8, 0.1, 0.32, 3.6, 2.5, hull, M.Metal, true)
   tp(sx * 1.26, 1.45, -0.58, 0.22, 2.6, 0.22, P.brass, M.Metal, false, 24, 0, 0)
  end
  glassBox(0, 1.05, -1.16, 2.38, 2.9, 0.16, P.glass, 0.56, true)
  p(0, -0.85, -1.24, 2.76, 2.6, 0.48, P.slate, M.Metal, true)
  neon(0, -0.1, -0.96, 2.1, 0.14, 0.08, P.cyan)
  buildSeat(0, -2.42, P.ink, P.cyan, true, false)
  conveyorPort(0, -1.5, 1.44, "+Z", 0.86)
  conveyorPort(0, -2.94, 0, "-Y", 0.86)

 -- 3: Reactor (original 1x1x1 main engine)
 elseif kind == 3 then
  thrusterCluster(1, 1, 1, P.cyan, false, true)
  cyl(0, 0, -1.32, 0.24, 1.24, P.slate, M.Metal, "Z", true)
  conveyorPort(0, 0, -1.44, "-Z", 0.90)

 -- 4: Gyroscope
 elseif kind == 4 then
  ball(0, 0, 0, 1.6, P.cyan, M.Neon, false)
  for j = 0, 11 do
   local t = math.rad(j * 30)
   tp(math.cos(t) * 1.24, math.sin(t) * 1.24, 0, 0.33, 0.68, 1.92, (j % 3 == 0) and P.brass or hull, M.Metal, true, 0, 0, j * 30)
  end
  for _, s in ipairs({-1, 1}) do
   p(0, s * 1.38, 0, 2.4, 0.2, 2.4, P.ivory, M.Metal, true)
  end

 -- 5: Retro thruster
 elseif kind == 5 then
  thrusterCluster(1, 1, 1, P.amber, true, false)

 -- 6: O2 tank
 elseif kind == 6 then
  for _, s in ipairs({-1, 1}) do
   cyl(s * 0.68, 0, 0, 2.36, 1.24, P.ivory, M.Metal, "Y", true)
   for _, j in ipairs({-1, 1}) do
    cyl(s * 0.68, j, 0, 0.18, 1.31, P.o2, M.Neon, "Y", false)
    cyl(s * 0.68, j * 1.31, 0, 0.26, 0.84, hull, M.Metal, "Y", true)
   end
   cyl(s * 0.68, 0, 0, 0.52, 1.27, P.o2, M.Metal, "Y", false)
  end
  p(0, 0, 0, 1.96, 1.04, 1.18, P.slate, M.Metal, true)
  cyl(0, 0, 0, 2.88, 1.06, P.slate, M.Metal, "Z", true)
  conveyorPort(0, 0, 1.44, "+Z", 0.88)
  conveyorPort(0, 0, -1.44, "-Z", 0.88)

 -- 7: Fuel tank
 elseif kind == 7 then
  for _, s in ipairs({-1, 1}) do
   cyl(s * 0.68, 0, 0, 2.36, 1.24, P.ivory, M.Metal, "Y", true)
   for _, j in ipairs({-1, 1}) do
    cyl(s * 0.68, j, 0, 0.18, 1.31, P.amber, M.Neon, "Y", false)
    cyl(s * 0.68, j * 1.31, 0, 0.26, 0.84, hull, M.Metal, "Y", true)
   end
   cyl(s * 0.68, 0, 0, 0.52, 1.27, P.amber, M.Metal, "Y", false)
  end
  p(0, 0, 0, 1.96, 1.04, 1.18, P.slate, M.Metal, true)
  cyl(0, 0, 0, 2.88, 1.06, P.slate, M.Metal, "Z", true)
  conveyorPort(0, 0, 1.44, "+Z", 0.88)
  conveyorPort(0, 0, -1.44, "-Z", 0.88)

 -- 8: Cargo pod
 elseif kind == 8 then
  p(0, 0, 0, 2.7, 2.7, 2.7, hull, M.Metal, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 0.96, 0, 0, 0.18, 2.86, 2.86, P.brass, M.Metal, true)
   p(0, 0, s * 1.39, 1.56, 1.31, 0.1, P.cargo, M.Metal, false)
   p(0, 0, s * 1.46, 1.08, 0.12, 0.04, P.ivory, M.Metal, false)
  end
  cyl(1.36, 0, 0, 0.16, 1.06, P.slate, M.Metal, "X", false)
  cyl(-1.36, 0, 0, 0.16, 1.06, P.slate, M.Metal, "X", false)
  conveyorPort(0, 0, 1.44, "+Z", 0.86)
  conveyorPort(1.44, 0, 0, "+X", 0.82)
  conveyorPort(-1.44, 0, 0, "-X", 0.82)

 -- 9: Mining drill
 elseif kind == 9 then
  p(0, 0, 1.22, 2.72, 2.72, 0.38, hull, M.Metal, true)
  p(0, 0, 0.45, 2.24, 1.94, 1.28, P.ink, M.Metal, true)
  for _, s in ipairs({-1, 1}) do
   p(0, s * 0.86, -0.36, 0.52, 0.22, 1.16, hull, M.Metal, true)
   p(s * 1.26, 0, 0.38, 0.36, 1.18, 1.38, hull, M.Metal, true)
   neon(s * 1.26, 0.48, -0.32, 0.18, 0.12, 0.08, P.cyan)
  end
  for _, r in ipairs({{-0.18, 0.42, 1.92, hull}, {-0.46, 0.18, 1.72, P.copper}, {-0.68, 0.32, 1.48, P.ink}, {-0.90, 0.16, 1.32, P.copper}, {-1.10, 0.30, 1.06, hull}, {-1.28, 0.12, 0.92, P.copper}, {-1.48, 0.34, 0.66, P.ink}}) do
   cyl(0, 0, r[1], r[2], r[3], r[4], M.Metal, "Z", true)
  end
  local tip = cyl(0, 0, -1.74, 0.28, 0.44, P.cyan, M.Neon, "Z", false)
  setAttr(tip, "DrillTip", true)
  conveyorPort(0, 0, 1.44, "+Z", 0.88)

 -- 10: Battery pack
 elseif kind == 10 then
  p(0, -1.18, 0, 2.78, 0.36, 2.72, hull, M.Metal, true)
  p(0, 1.14, 0, 2.52, 0.22, 1.96, P.ink, M.Metal, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 0.68, -0.04, 0, 1.12, 2.08, 2.14, P.ink, M.Metal, true)
   for _, z in ipairs({-1.09, 1.09}) do
    setName(neon(s * 0.68, 0.02, z, 0.24, 1.52, 0.08, P.green), "BatteryGlow")
   end
   setName(neon(s * 0.68, 1.28, 0, 0.64, 0.1, 1.36, P.green), "BatteryGlow")
   p(s * 0.68, 1.18, 0.82, 0.42, 0.24, 0.28, P.copper, M.Metal, false)
  end
  p(0, 1.32, 0, 1.88, 0.1, 0.26, P.brass, M.Metal, false)

 -- 11: Solar generator
 elseif kind == 11 then
  p(0, -1.14, 0, 1.72, 0.44, 2.08, hull, M.Metal, true)
  cyl(0, 0, 0, 2.45, 1.28, hull, M.Metal, "Z", true)
  cyl(0, 0, 0, 0.42, 1.52, P.brass, M.Metal, "Z", false)
  cyl(0, 0, 0, 0.18, 1.40, P.cyan, M.Neon, "Z", false)
  for _, s in ipairs({-1, 1}) do
   p(s * 0.56, 0.42, 0, 0.22, 0.62, 1.8, hull, M.Metal, true)
   tp(s * 0.98, 0.66, 0, 1.18, 0.12, 2.76, P.solar, M.Metal, true, 0, 0, s * 18)
   tp(s * 1.48, 0.82, 0, 0.14, 0.16, 2.82, P.brass, M.Metal, false, 0, 0, s * 18)
   tp(s * 0.98, 0.72, 0, 1.12, 0.06, 0.16, P.cyan, M.Neon, false, 0, 0, s * 18)
  end

 -- 12: Crew seat
 elseif kind == 12 then
  basePad(2.82, 2.82, -1.22, 0.32, hull)
  buildSeat(-0.2, -1.04, P.ink, P.cyan, false, false)
  p(0.96, -0.16, -0.32, 0.72, 1.36, 1.92, hull, M.Metal, true)
  neon(0.96, 0.66, -0.78, 0.64, 0.12, 0.58, P.cyan)
  p(0, -0.48, -1.24, 2.52, 0.62, 0.28, P.ink, M.Metal, true)
  neon(0, -0.24, -1.39, 2.1, 0.12, 0.06, P.cyan)

 -- 13: Coffee roaster
 elseif kind == 13 then
  basePad(2.76, 2.76, -1.18, 0.36, hull)
  cyl(0, -0.14, -0.08, 1.52, 1.62, P.copper, M.Metal, "Y", true)
  for _, s in ipairs({-1, 1}) do
   cyl(s * 0.82, -0.14, -0.08, 0.18, 1.76, P.brass, M.Metal, "Y", false)
   neon(s * 0.56, -0.92, -0.08, 0.22, 0.16, 1.44, P.amber)
  end
  p(0, 0.88, -0.08, 1.36, 0.42, 1.36, hull, M.Metal, true)
  p(0, 1.22, -0.08, 1.68, 0.3, 1.68, P.brass, M.Metal, true)
  cyl(0, 0.42, 1.04, 1.98, 0.54, P.ink, M.Metal, "Y", true)
  neon(0, -0.14, -1.04, 1.12, 0.22, 0.36, P.amber)
  cyl(0, 0, 1.14, 0.60, 1.04, P.slate, M.Metal, "Z", false)
  cyl(1.10, 0, 0, 0.68, 1.02, P.slate, M.Metal, "X", false)
  conveyorPort(0, 0, 1.44, "+Z", 0.86)
  conveyorPort(1.44, 0, 0, "+X", 0.82)

 -- 14: Grinder & infuser
 elseif kind == 14 then
  basePad(2.72, 2.72, -1.16, 0.38, hull)
  p(0, -0.1, 0.86, 1.88, 1.88, 0.84, P.ink, M.Metal, true)
  p(0, 0.98, -0.12, 1.28, 0.42, 1.28, P.brass, M.Metal, true)
  p(0, 1.30, -0.12, 1.64, 0.24, 1.64, hull, M.Metal, true)
  glassBox(0, -0.24, -0.12, 1.26, 1.22, 1.22, P.glass, 0.48, true)
  cyl(0, -0.24, -0.12, 0.72, 0.92, P.violet, M.Neon, "Y", false)
  cyl(0, -0.52, -1.04, 0.84, 0.34, P.brass, M.Metal, "Z", false)
  cyl(0, -0.62, -1.44, 0.16, 0.44, P.cyan, M.Neon, "Z", false)
  cyl(0, 0, 1.32, 0.24, 1.04, P.slate, M.Metal, "Z", false)
  cyl(-1.02, 0, 0, 0.84, 1.00, P.slate, M.Metal, "X", false)
  conveyorPort(0, 0, 1.44, "+Z", 0.86)
  conveyorPort(-1.44, 0, 0, "-X", 0.82)

 -- 15: Spotlight array (with ShipSpotLight)
 elseif kind == 15 then
  p(0, -1.08, 0, 2.54, 0.44, 2.04, hull, M.Metal, true)
  p(0, -0.58, 0.36, 2.32, 0.46, 0.52, P.ink, M.Metal, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 1.08, 0.04, 0.22, 0.28, 1.56, 0.62, hull, M.Metal, true)
   p(s * 0.56, 0.2, -0.04, 0.92, 1.06, 1.38, P.ink, M.Metal, true)
   p(s * 0.56, 0.2, -0.78, 0.98, 1.12, 0.18, hull, M.Metal, true)
   local lens = neon(s * 0.56, 0.2, -0.90, 0.76, 0.88, 0.10, P.white)
   if hasRoblox and lens then
    pcall(function()
     local sl = Instance.new("SpotLight")
     sl.Name = "ShipSpotLight"
     sl.Face = Enum.NormalId.Front
     sl.Enabled = false
     sl.Range = 120
     sl.Brightness = 4
     sl.Angle = 55
     sl.Color = C3(P.white)
     sl.Parent = lens
    end)
   end
  end
  p(0, 0.2, 0.2, 1.42, 0.26, 0.44, P.brass, M.Metal, false)

 -- 16: Armor wing
 elseif kind == 16 then
  p(0, -0.24, 0.12, 2.98, 0.56, 2.62, hull, M.Metal, true)
  p(0, 0.12, 0.24, 2.46, 0.22, 1.98, P.ivory, M.Metal, true)
  p(0, -0.18, -1.28, 2.99, 0.66, 0.44, P.brass, M.Metal, true)
  p(0, -0.56, 0.08, 2.84, 0.16, 2.14, P.ink, M.Metal, false)
  for _, s in ipairs({-1, 1}) do
   setName(neon(s * 1.46, -0.16, 0.06, 0.10, 0.22, 1.62, P.cyan), "WingStrobe")
   tp(s * 0.56, 0.08, 0.96, 1.22, 0.34, 0.82, hull, M.Metal, true, -18, 0, 0)
  end

 -- 17: Shield capacitor
 elseif kind == 17 then
  p(0, -1.18, 0, 2.78, 0.36, 2.78, hull, M.Metal, true)
  p(0, 1.20, 0, 2.48, 0.24, 2.48, P.ink, M.Metal, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 0.96, 0, 0, 0.52, 2.24, 1.32, hull, M.Metal, true)
   for _, y in ipairs({-0.68, 0, 0.68}) do
    p(s * 0.96, y, 0, 0.68, 0.24, 1.52, P.brass, M.Metal, false)
   end
   neon(s * 1.26, 0, 0, 0.12, 1.64, 0.36, P.violet)
  end
  for j = 0, 7 do
   local t = math.rad(j * 45)
   tp(0, math.sin(t) * 0.84, math.cos(t) * 0.84, 0.36, 0.30, 0.54, P.violet, M.Neon, false, j * 45, 0, 0)
  end
  ball(0, 0, 0, 0.92, P.violet, M.Neon, false)

 -- === 18..36 STRUCTURE ===
 elseif kind == 18 then -- Micro Hull Tile (thin sleek beveled 0.48 panel with rib accents)
  p(0, -1.24, 0, 2.94, 0.44, 2.94, hull, M.Metal, true)
  p(0, -0.98, 0, 2.66, 0.08, 2.66, P.ivory, M.Metal, true)
  p(0, -1.02, 0, 2.99, 0.08, 2.99, P.brass, M.Metal, false)
  p(0, -0.93, 0, 2.28, 0.03, 0.16, P.slate, M.Metal, false)
  p(0, -0.93, 0, 0.16, 0.03, 2.28, P.slate, M.Metal, false)
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    neon(sx * 1.24, -0.95, sz * 1.24, 0.14, 0.04, 0.14, P.cyan)
   end
  end

 elseif kind == 19 then -- Micro Slope (45° wedge)
  wedge(0, -0.68, 0, 2.96, 1.56, 2.96, hull, M.Metal, true, 0, 0, 0)
  tp(0, -0.62, 0, 2.74, 0.08, 3.22, P.ivory, M.Metal, false, -28, 0, 0)

 elseif kind == 20 then -- Micro Corner
  cwedge(0, -0.68, 0, 2.96, 1.56, 2.96, hull, M.Metal, true, 0)

 elseif kind == 21 then -- Reinforced Heavy Hull
  p(0, 0, 0, 2.98, 2.96, 2.98, P.slate, M.Metal, true)
  p(0, 0, 0, 3.00, 0.44, 3.00, P.brass, M.Metal, false)
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * 1.28, 0, sz * 1.28, 0.44, 3.00, 0.44, hull, M.Metal, true)
   end
  end
  p(0, 1.48, 0, 2.52, 0.08, 2.52, P.ivory, M.DiamondPlate, false)

 elseif kind == 22 then -- Reinforced Slope
  wedge(0, 0, 0, 2.98, 2.96, 2.98, P.slate, M.Metal, true, 0, 0, 0)
  p(0, -1.32, 0, 3.00, 0.30, 3.00, P.brass, M.Metal, false)
  for _, sx in ipairs({-1, 1}) do
   tp(sx * 1.38, 0.06, 0, 0.24, 0.22, 4.1, P.brass, M.Metal, false, -45, 0, 0)
  end

 elseif kind == 23 then -- Reinforced Corner
  cwedge(0, 0, 0, 2.98, 2.96, 2.98, P.slate, M.Metal, true, 0)
  p(0, -1.32, 0, 3.00, 0.30, 3.00, P.brass, M.Metal, false)

 elseif kind == 24 then -- Panoramic Glass Window
  glassBox(0, 0, 0, 2.86, 2.74, 0.24, P.glass, 0.56, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 1.42, 0, 0, 0.16, 2.98, 0.44, hull, M.Metal, true)
   p(0, s * 1.42, 0, 2.98, 0.16, 0.44, hull, M.Metal, true)
  end
  neon(0, -1.34, -0.22, 2.2, 0.05, 0.06, P.cyan)

 elseif kind == 25 then -- Armored Glass Canopy
  glassBox(0, 0.1, 0, 2.72, 2.52, 2.72, P.glass, 0.48, true)
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * 1.36, 0, sz * 1.36, 0.28, 2.96, 0.28, P.slate, M.Metal, true)
   end
  end
  p(0, -1.36, 0, 2.98, 0.28, 2.98, hull, M.Metal, true)
  p(0, 1.42, 0, 2.98, 0.18, 2.98, P.brass, M.Metal, true)

 elseif kind == 26 then -- Walkable Floor Deck
  p(0, -1.26, 0, 2.98, 0.44, 2.98, P.slate, M.DiamondPlate, true)
  for _, s in ipairs({-1, 1}) do
   p(0, -1.04, s * 1.38, 2.98, 0.08, 0.20, P.brass, M.Metal, false)
   neon(s * 1.38, -1.02, 0, 0.08, 0.05, 2.4, P.cyan)
  end

 elseif kind == 27 then -- Walkable Corridor Tube (1x2x1 hollow archway along local Z!)
  -- Solid walkable floor & ceiling
  p(0, -2.74, 0, 2.98, 0.50, 2.98, P.slate, M.DiamondPlate, true)
  p(0, 2.74, 0, 2.98, 0.50, 2.98, hull, M.Metal, true)
  -- Left & right ribbed airtight walls (leaving wide 2.3m interior walkthrough along Z)
  for _, s in ipairs({-1, 1}) do
   p(s * 1.34, 0, 0, 0.30, 5.02, 2.98, hull, M.Metal, true)
   for _, rz in ipairs({-1.15, 0, 1.15}) do
    p(s * 1.14, 0, rz, 0.16, 4.96, 0.22, P.slate, M.Metal, true)
    p(s * 0.94, 2.34, rz, 0.54, 0.24, 0.22, P.brass, M.Metal, false)
   end
   neon(s * 1.12, -2.30, 0, 0.06, 0.08, 2.76, P.cyan)
   neon(s * 1.12, 2.36, 0, 0.06, 0.08, 2.76, P.white)
  end
  p(0, 2.46, 0, 2.0, 0.08, 2.76, P.ink, M.Metal, false)

 elseif kind == 28 then -- Interior Staircase (1x1x2)
  local steps = 6
  for i = 0, steps - 1 do
   local t = i / (steps - 1)
   local sy = -1.25 + t * 2.5
   local sz = 2.45 - t * 4.9
   p(0, sy, sz, 2.48, 0.28, 0.98, P.slate, M.DiamondPlate, true)
   neon(0, sy + 0.14, sz - 0.44, 2.28, 0.04, 0.06, P.amber)
  end
  for _, s in ipairs({-1, 1}) do
   tp(s * 1.34, 0, 0, 0.18, 0.34, 6.4, hull, M.Metal, true, 26, 0, 0)
   tp(s * 1.34, 0.92, 0, 0.10, 0.10, 6.2, P.brass, M.Metal, false, 26, 0, 0)
  end

 elseif kind == 29 then -- Utility Ladder (1x2x1)
  for _, s in ipairs({-1, 1}) do
   p(s * 0.72, 0, 1.18, 0.16, 5.8, 0.22, P.brass, M.Metal, true)
   p(s * 0.72, -1.8, 1.36, 0.22, 0.22, 0.24, hull, M.Metal, true)
   p(s * 0.72, 1.8, 1.36, 0.22, 0.22, 0.24, hull, M.Metal, true)
  end
  for i = 0, 7 do
   local ry = -2.45 + i * 0.70
   cyl(0, ry, 1.18, 1.32, 0.12, P.amber, M.Metal, "X", true)
  end

 elseif kind == 30 then -- Observation Catwalk
  p(0, -1.32, 0, 2.94, 0.26, 2.94, P.slate, M.DiamondPlate, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 1.38, -0.58, 0, 0.10, 0.10, 2.92, P.brass, M.Metal, true)
   for _, sz in ipairs({-1.36, 0, 1.36}) do
    p(s * 1.38, -0.94, sz, 0.10, 0.72, 0.10, hull, M.Metal, true)
   end
   neon(s * 1.38, -1.16, 0, 0.06, 0.06, 2.6, P.cyan)
  end

 elseif kind == 31 then -- Bulkhead Wall (thin vertical airtight partition)
  p(0, 0, 0, 2.98, 2.98, 0.52, hull, M.Metal, true)
  p(0, 0, 0, 2.74, 2.66, 0.56, P.slate, M.Metal, false)
  p(0, -1.32, 0, 2.99, 0.34, 0.62, P.brass, M.Metal, true)
  p(0, 1.32, 0, 2.99, 0.34, 0.62, P.brass, M.Metal, true)
  neon(0, 0.42, -0.29, 1.8, 0.06, 0.04, P.cyan)

 elseif kind == 32 then -- Pressurized Airlock Door (1x2x1 animated sliding leaves!)
  -- Heavy bulkhead frame
  p(0, -2.74, 0, 2.98, 0.50, 1.08, hull, M.Metal, true)
  p(0, 2.74, 0, 2.98, 0.50, 1.08, hull, M.Metal, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 1.30, 0, 0, 0.38, 5.04, 1.12, P.slate, M.Metal, true)
   p(s * 1.30, 0, 0, 0.42, 5.04, 0.28, P.brass, M.Metal, false)
   local status = neon(s * 1.30, 1.15, -0.58, 0.16, 0.52, 0.08, P.cyan)
   setName(status, "DoorStatusLed")
   setAttr(status, "DoorIndex", idx)
  end
  -- Sliding doors: DoorLeafL (dir=-1), DoorLeafR (dir=1)
  for _, specLeaf in ipairs({{"DoorLeafL", -1}, {"DoorLeafR", 1}}) do
   local leafName, dir = specLeaf[1], specLeaf[2]
   local leaf = p(dir * 0.56, 0, 0, 1.10, 4.94, 0.44, hull, M.Metal, true)
   setName(leaf, leafName)
   setAttr(leaf, "DoorIndex", idx)
   setAttr(leaf, "DoorDir", dir)
   setAttr(leaf, "DoorTravel", 1.08)
   local stripe = neon(dir * 0.56, 0.28, -0.24, 0.82, 0.10, 0.04, P.amber)
   setName(stripe, leafName)
   setAttr(stripe, "DoorIndex", idx)
   setAttr(stripe, "DoorDir", dir)
   setAttr(stripe, "DoorTravel", 1.08)
   local win = glassBox(dir * 0.56, 1.10, 0, 0.56, 0.96, 0.48, P.glass, 0.48, false)
   setName(win, leafName)
   setAttr(win, "DoorIndex", idx)
   setAttr(win, "DoorDir", dir)
   setAttr(win, "DoorTravel", 1.08)
  end

 elseif kind == 33 then -- Capital Hangar Gate (3x2x1 massive sliding blast doors!)
  p(0, -2.74, 0, 8.96, 0.52, 1.48, P.slate, M.Metal, true)
  p(0, 2.74, 0, 8.96, 0.52, 1.48, P.slate, M.Metal, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 4.22, 0, 0, 0.54, 5.04, 1.56, hull, M.Metal, true)
   p(s * 4.22, 0, 0, 0.60, 5.04, 0.34, P.brass, M.Metal, false)
   local led = neon(s * 4.22, 1.5, -0.80, 0.24, 0.92, 0.08, P.amber)
   setName(led, "DoorStatusLed")
   setAttr(led, "DoorIndex", idx)
  end
  for _, specLeaf in ipairs({{"DoorLeafL", -1}, {"DoorLeafR", 1}}) do
   local leafName, dir = specLeaf[1], specLeaf[2]
   local leaf = p(dir * 1.98, 0, 0, 3.92, 4.94, 0.62, hull, M.Metal, true)
   setName(leaf, leafName)
   setAttr(leaf, "DoorIndex", idx)
   setAttr(leaf, "DoorDir", dir)
   setAttr(leaf, "DoorTravel", 3.65)
   local hazard = p(dir * 1.98, -1.86, -0.34, 3.80, 0.36, 0.06, P.amber, M.Metal, false)
   setName(hazard, leafName)
   setAttr(hazard, "DoorIndex", idx)
   setAttr(hazard, "DoorDir", dir)
   setAttr(hazard, "DoorTravel", 3.65)
   local rib = p(dir * 1.98, 0.48, -0.35, 3.52, 0.22, 0.08, P.brass, M.Metal, false)
   setName(rib, leafName)
   setAttr(rib, "DoorIndex", idx)
   setAttr(rib, "DoorDir", dir)
   setAttr(rib, "DoorTravel", 3.65)
   local glow = neon(dir * 1.98, 1.55, -0.35, 2.8, 0.12, 0.05, P.cyan)
   setName(glow, leafName)
   setAttr(glow, "DoorIndex", idx)
   setAttr(glow, "DoorDir", dir)
   setAttr(glow, "DoorTravel", 3.65)
  end

 elseif kind == 34 then -- Small Landing Gear (1x1x1)
  p(0, 1.18, 0, 2.24, 0.56, 2.24, hull, M.Metal, true)
  p(0, 0.84, 0, 1.62, 0.22, 1.62, P.brass, M.Metal, false)
  local piston = cyl(0, 0.02, 0, 1.68, 0.56, P.ivory, M.Metal, "Y", true)
  setName(piston, "LandingLeg")
  setAttr(piston, "GearIndex", idx)
  local shock = cyl(0, -0.36, 0, 0.92, 0.72, P.ink, M.Metal, "Y", true)
  setName(shock, "LandingLeg")
  setAttr(shock, "GearIndex", idx)
  local pad = p(0, -1.24, 0, 2.24, 0.38, 2.24, P.slate, M.Metal, true)
  setName(pad, "LandingLeg")
  setAttr(pad, "GearIndex", idx)
  local glow = neon(0, -1.04, -1.12, 1.4, 0.08, 0.06, P.amber)
  setName(glow, "LandingLeg")
  setAttr(glow, "GearIndex", idx)

 elseif kind == 35 then -- Heavy Capital Landing Gear (1x2x1)
  p(0, 2.48, 0, 2.78, 0.92, 2.78, hull, M.Metal, true)
  p(0, 1.88, 0, 2.34, 0.34, 2.34, P.brass, M.Metal, false)
  for _, s in ipairs({-1, 1}) do
   local strut = cyl(s * 0.62, 0.22, 0, 3.4, 0.58, P.ivory, M.Metal, "Y", true)
   setName(strut, "LandingLeg")
   setAttr(strut, "GearIndex", idx)
   local sleeve = cyl(s * 0.62, -0.68, 0, 1.8, 0.80, P.ink, M.Metal, "Y", true)
   setName(sleeve, "LandingLeg")
   setAttr(sleeve, "GearIndex", idx)
  end
  local brace = p(0, -0.45, 0, 2.1, 0.42, 0.92, P.brass, M.Metal, true)
  setName(brace, "LandingLeg")
  setAttr(brace, "GearIndex", idx)
  local foot = p(0, -2.56, 0, 2.86, 0.68, 2.94, P.slate, M.Metal, true)
  setName(foot, "LandingLeg")
  setAttr(foot, "GearIndex", idx)
  local strip = neon(0, -2.20, -1.46, 2.2, 0.14, 0.08, P.amber)
  setName(strip, "LandingLeg")
  setAttr(strip, "GearIndex", idx)

 elseif kind == 36 then -- Structural Truss Beam
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * 1.24, 0, sz * 1.24, 0.34, 2.96, 0.34, hull, M.Metal, true)
    p(sx * 1.24, 0, sz * 1.24, 0.40, 0.24, 0.40, P.brass, M.Metal, false)
   end
   tp(sx * 1.24, 0, 0, 0.22, 0.22, 3.4, P.slate, M.Metal, true, 45, 0, 0)
   tp(sx * 1.24, 0, 0, 0.22, 0.22, 3.4, P.slate, M.Metal, true, -45, 0, 0)
  end
  for _, sy in ipairs({-1, 1}) do
   p(0, sy * 1.24, 0, 2.84, 0.28, 2.84, P.ink, M.Metal, true)
  end

 -- === 37..46 POWER ===
 elseif kind == 37 then -- Micro Battery Cell
  p(0, -1.22, 0, 2.24, 0.42, 2.24, hull, M.Metal, true)
  p(0, -0.58, 0, 1.72, 1.02, 1.72, P.ink, M.Metal, true)
  p(0, 0.02, 0, 1.84, 0.18, 1.84, P.copper, M.Metal, false)
  setName(neon(0, -0.58, -0.88, 0.92, 0.44, 0.06, P.green), "BatteryGlow")

 elseif kind == 38 then -- Heavy Battery Bank (2x1x1)
  basePad(5.72, 2.74, -1.22, 0.36, hull)
  for _, ox in ipairs({-1.85, 0, 1.85}) do
   p(ox, -0.02, 0, 1.56, 2.08, 2.22, P.ink, M.Metal, true)
   p(ox, 1.06, 0, 1.66, 0.20, 2.30, hull, M.Metal, true)
   for _, sz in ipairs({-1.13, 1.13}) do
    setName(neon(ox, 0.02, sz, 0.32, 1.48, 0.08, P.green), "BatteryGlow")
   end
  end
  p(0, 1.24, 0, 5.4, 0.18, 0.36, P.copper, M.Metal, false)

 elseif kind == 39 then -- Capital Capacitor Bank (2x2x1)
  basePad(5.78, 2.82, -2.72, 0.48, hull)
  p(0, 2.72, 0, 5.78, 0.48, 2.82, hull, M.Metal, true)
  for _, ox in ipairs({-1.9, 0, 1.9}) do
   cyl(ox, 0, 0, 4.92, 1.48, P.ink, M.Metal, "Y", true)
   for _, ry in ipairs({-1.4, 0, 1.4}) do
    cyl(ox, ry, 0, 0.22, 1.66, P.copper, M.Metal, "Y", false)
    setName(cyl(ox, ry + 0.56, 0, 0.12, 1.56, P.green, M.Neon, "Y", false), "BatteryGlow")
   end
  end

 elseif kind == 40 then -- Folding Solar Wing (2x1x1)
  basePad(2.4, 2.4, -1.16, 0.42, hull)
  cyl(0, 0, 0, 5.6, 0.56, P.brass, M.Metal, "X", true)
  for _, s in ipairs({-1, 1}) do
   p(s * 1.65, 0.22, 0, 2.52, 0.14, 2.72, P.solar, M.Metal, true)
   p(s * 1.65, 0.30, 0, 2.42, 0.06, 0.18, P.cyan, M.Neon, false)
   p(s * 2.88, 0.24, 0, 0.14, 0.22, 2.82, P.brass, M.Metal, false)
  end

 elseif kind == 41 then -- Hydrogen Generator
  basePad(2.74, 2.74, -1.20, 0.36, hull)
  cyl(0, -0.05, 0, 1.96, 2.12, P.slate, M.Metal, "Y", true)
  cyl(0, 0.48, 0, 0.24, 2.28, P.amber, M.Neon, "Y", false)
  cyl(0, -0.48, 0, 0.24, 2.28, P.brass, M.Metal, "Y", false)
  p(0, 1.16, 0, 1.88, 0.36, 1.88, P.ivory, M.Metal, true)
  conveyorPort(0, 0, 1.44, "+Z", 0.84)
  conveyorPort(0, -1.44, 0, "-Y", 0.84)

 elseif kind == 42 then -- Small Fission Core (1x1x1)
  reactorBlock(1, P.green, false)

 elseif kind == 43 then -- Medium Fission Reactor (2x2x2)
  reactorBlock(2, P.green, false)

 elseif kind == 44 then -- Large Fusion Reactor (2x2x2)
  reactorBlock(2, P.cyan, false)

 elseif kind == 45 then -- Antimatter Core XL (3x3x3)
  reactorBlock(3, P.violet, true)

 elseif kind == 46 then -- Power Bus Breaker
  p(0, 0, 1.18, 1.48, 1.92, 0.56, P.slate, M.Metal, true)
  p(0, 0.58, 0.88, 0.92, 0.28, 0.16, P.brass, M.Metal, false)
  p(0, -0.18, 0.86, 0.36, 0.72, 0.22, P.red, M.Metal, false)
  neon(0, 0.26, 0.88, 0.84, 0.12, 0.06, P.amber)

 -- === 47..58 PROPULSION ===
 elseif kind == 47 then -- Micro Ion Thruster (1x1x1 micro)
  thrusterCluster(0.68, 0.68, 0.78, P.cyan, false, true)
  cyl(0, 0, -1.20, 0.48, 1.02, P.slate, M.Metal, "Z", true)
  conveyorPort(0, 0, -1.44, "-Z", 0.84)

 elseif kind == 48 then -- Standard Ion Thruster (1x1x1)
  thrusterCluster(1, 1, 1, P.cyan, false, true)
  cyl(0, 0, -1.32, 0.24, 1.24, P.slate, M.Metal, "Z", true)
  conveyorPort(0, 0, -1.44, "-Z", 0.90)

 elseif kind == 49 then -- Large Ion Engine (2x2x2)
  thrusterCluster(2, 2, 2, P.cyan, false, true)
  for _, sx in ipairs({-1.5, 1.5}) do
   cyl(sx, -1.5, -2.74, 0.40, 1.18, P.slate, M.Metal, "Z", true)
   conveyorPort(sx, -1.5, -2.94, "-Z", 0.92)
  end

 elseif kind == 50 then -- Medium Plasma Drive (1x1x2)
  thrusterCluster(1, 1, 2, P.amber, false, false)
  cyl(0, 0, -2.74, 0.40, 1.24, P.slate, M.Metal, "Z", true)
  conveyorPort(0, 0, -2.94, "-Z", 0.90)

 elseif kind == 51 then -- Large Plasma Thruster (2x2x2)
  thrusterCluster(2, 2, 2, P.amber, false, false)
  for _, sx in ipairs({-1.5, 1.5}) do
   cyl(sx, -1.5, -2.74, 0.40, 1.18, P.slate, M.Metal, "Z", true)
   conveyorPort(sx, -1.5, -2.94, "-Z", 0.92)
  end

 elseif kind == 52 then -- Capital Plasma Drive XL (3x3x3)
  thrusterCluster(3, 3, 3, P.amber, false, false)
  cyl(0, 0, -4.12, 0.64, 1.48, P.slate, M.Metal, "Z", true)
  conveyorPort(0, 0, -4.44, "-Z", 1.0)

 elseif kind == 53 then -- Micro Retro Nozzle (1x1x1 micro)
  thrusterCluster(0.64, 0.64, 0.72, P.amber, true, false)

 elseif kind == 54 then -- Heavy Retro Thruster (2x1x1)
  for _, sx in ipairs({-1.45, 1.45}) do
   local diam = 2.4
   cyl(sx, 0, 0.22, 1.32, diam, hull, M.Metal, "Z", true)
   cyl(sx, 0, -0.52, 0.48, diam * 0.84, P.brass, M.Metal, "Z", true)
   cyl(sx, 0, -0.94, 0.44, diam * 0.72, P.ink, M.Metal, "Z", true)
   setName(cyl(sx, 0, -1.16, 0.14, diam * 0.62, P.amber, M.Neon, "Z", false), "ThrusterGlow")
  end
  p(0, 0, 0.42, 3.2, 2.2, 1.2, P.slate, M.Metal, true)

 elseif kind == 55 then -- Lateral RCS Thruster (1x1x1 micro)
  p(0, 0, 0, 1.38, 1.38, 1.38, hull, M.Metal, true)
  for _, s in ipairs({-1, 1}) do
   cyl(s * 0.88, 0, 0, 0.44, 0.56, P.ink, M.Metal, "X", false)
   neon(s * 1.12, 0, 0, 0.08, 0.34, 0.34, P.cyan)
   cyl(0, s * 0.88, 0, 0.44, 0.56, P.ink, M.Metal, "Y", false)
   neon(0, s * 1.12, 0, 0.34, 0.08, 0.34, P.cyan)
  end

 elseif kind == 56 then -- Heavy Gyroscope (2x1x1)
  p(0, -1.24, 0, 5.6, 0.42, 2.6, P.ivory, M.Metal, true)
  p(0, 1.24, 0, 5.6, 0.42, 2.6, P.ivory, M.Metal, true)
  for _, ox in ipairs({-1.45, 1.45}) do
   ball(ox, 0, 0, 1.68, P.cyan, M.Neon, false)
   cyl(ox, 0, 0, 0.36, 2.38, P.brass, M.Metal, "Y", true)
   cyl(ox, 0, 0, 0.36, 2.38, hull, M.Metal, "Z", true)
  end

 elseif kind == 57 then -- Capital Gyro Array (2x2x2)
  for _, s in ipairs({-1, 1}) do
   p(0, s * 2.74, 0, 5.4, 0.46, 5.4, P.ivory, M.Metal, true)
  end
  ball(0, 0, 0, 2.6, P.cyan, M.Neon, false)
  for j = 0, 11 do
   local t = math.rad(j * 30)
   tp(math.cos(t) * 2.32, math.sin(t) * 2.32, 0, 0.48, 0.92, 4.2, (j % 3 == 0) and P.brass or hull, M.Metal, true, 0, 0, j * 30)
  end
  for j = 0, 7 do
   local t = math.rad(j * 45)
   tp(0, math.sin(t) * 2.1, math.cos(t) * 2.1, 3.8, 0.42, 0.62, P.slate, M.Metal, false, j * 45, 0, 0)
  end

 elseif kind == 58 then -- Warp Jump Capacitor (2x2x1)
  p(0, -2.68, 0, 5.6, 0.54, 2.76, hull, M.Metal, true)
  p(0, 2.68, 0, 5.6, 0.54, 2.76, hull, M.Metal, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 2.38, 0, 0, 0.78, 4.86, 2.42, P.slate, M.Metal, true)
   neon(s * 1.94, 0, -1.1, 0.14, 3.8, 0.16, P.violet)
  end
  for j = 0, 11 do
   local t = math.rad(j * 30)
   tp(math.cos(t) * 1.56, math.sin(t) * 1.56, 0, 0.42, 0.78, 1.32, P.violet, M.Neon, false, 0, 0, j * 30)
  end
  ball(0, 0, 0, 1.36, P.white, M.Neon, false)

 -- === 59..68 COMMAND ===
 elseif kind == 59 then -- Captain's Bridge Chair (1x2x1 open helm!)
  p(0, -2.68, 0, 2.86, 0.54, 2.86, P.slate, M.DiamondPlate, true)
  cyl(0, -1.96, 0.12, 0.92, 1.24, hull, M.Metal, "Y", true)
  cyl(0, -1.52, 0.12, 0.22, 1.56, P.brass, M.Metal, "Y", false)
  buildSeat(0, -1.42, P.ink, P.amber, true, true)
  -- Dual glowing wrap-around captain consoles
  for _, s in ipairs({-1, 1}) do
   tp(s * 1.06, -0.45, -1.06, 0.88, 0.16, 0.62, P.ink, M.Metal, true, -24, s * 28, 0)
   tp(s * 1.06, -0.36, -1.06, 0.76, 0.05, 0.48, P.cyan, M.Neon, false, -24, s * 28, 0)
  end
  cyl(0, -1.5, 0.76, 1.36, 0.94, P.slate, M.Metal, "Z", false)
  conveyorPort(0, -1.5, 1.44, "+Z", 0.82)
  conveyorPort(0, -2.94, 0, "-Y", 0.84)

 elseif kind == 60 then -- Armored Bridge Cockpit (2x2x2!)
  p(0, -2.72, 0, 5.92, 0.56, 5.92, hull, M.Metal, true)
  p(0, 2.72, 0, 5.84, 0.54, 5.84, hull, M.Metal, true)
  p(0, 0, 2.66, 5.88, 5.1, 0.64, hull, M.Metal, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 2.68, -0.8, 0.2, 0.58, 3.6, 5.2, hull, M.Metal, true)
   tp(s * 2.58, 1.52, -1.46, 0.36, 3.1, 0.36, P.brass, M.Metal, false, 28, 0, 0)
  end
  glassBox(0, 1.18, -2.52, 4.98, 2.9, 0.24, P.glass, 0.52, true)
  p(0, -0.96, -2.62, 5.56, 2.86, 0.66, P.slate, M.Metal, true)
  neon(0, -0.22, -2.08, 4.6, 0.16, 0.12, P.cyan)
  neon(0, 0.28, -2.26, 3.8, 0.10, 0.08, P.amber)
  buildSeat(0, -2.42, P.ink, P.cyan, true, true)
  for _, sx in ipairs({-1.6, 1.6}) do
   buildSeat(sx, -2.42, P.slate, P.amber, false, false)
  end
  conveyorPort(-1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(-1.5, -2.94, 1.5, "-Y", 0.92)
  conveyorPort(1.5, -2.94, 1.5, "-Y", 0.92)

 elseif kind == 61 then -- Gunner Control Seat
  basePad(2.82, 2.82, -1.22, 0.32, hull)
  buildSeat(0, -1.04, P.ink, P.red, true, false)
  p(0, -0.35, -1.16, 2.24, 0.72, 0.34, P.slate, M.Metal, true)
  neon(0, -0.02, -1.34, 1.6, 0.14, 0.06, P.red)

 elseif kind == 62 then -- Engineer Station Seat
  basePad(2.82, 2.82, -1.22, 0.32, hull)
  buildSeat(0, -1.04, P.ink, P.green, true, false)
  p(0, -0.35, -1.16, 2.42, 0.78, 0.36, P.slate, M.Metal, true)
  neon(0, -0.02, -1.36, 1.8, 0.14, 0.06, P.green)

 elseif kind == 63 then -- Passenger Bench (2x1x1)
  basePad(5.72, 2.64, -1.22, 0.32, hull)
  p(0, -0.78, 0.24, 5.2, 0.42, 1.48, P.ivory, M.Fabric, true)
  p(0, 0.12, 0.92, 5.2, 1.38, 0.34, P.slate, M.Fabric, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 2.68, -0.38, 0.12, 0.22, 0.92, 1.68, P.brass, M.Metal, true)
  end

 elseif kind == 64 then -- Crew Bunk & Med Pod (1x1x2)
  p(0, -1.16, 0, 2.76, 0.56, 5.76, hull, M.Metal, true)
  p(0, -0.72, 0, 2.38, 0.32, 5.28, P.ivory, M.Fabric, true)
  p(0, -0.46, -2.02, 1.72, 0.24, 0.92, P.o2, M.Fabric, false)
  glassBox(0, 0.38, 0, 2.46, 1.86, 5.28, P.glass, 0.62, false)
  p(0, 1.32, 0, 2.72, 0.26, 5.66, P.slate, M.Metal, true)
  neon(0, 1.24, -2.66, 1.8, 0.10, 0.06, P.green)

 elseif kind == 65 then -- Holographic Nav Console
  basePad(2.44, 2.44, -1.22, 0.32, hull)
  p(0, -0.36, 0, 1.64, 1.42, 1.64, P.slate, M.Metal, true)
  p(0, 0.42, 0, 1.96, 0.18, 1.96, P.brass, M.Metal, true)
  local holo = ball(0, 1.02, 0, 0.92, P.cyan, M.ForceField, false)
  setTrans(holo, 0.35)
  neon(0, 1.02, 0, 0.30, 0.30, 0.30, P.amber)

 elseif kind == 66 then -- Tactical Bridge Table (2x1x2)
  basePad(5.2, 5.2, -1.24, 0.36, hull)
  p(0, -0.38, 0, 3.8, 1.36, 3.8, P.slate, M.Metal, true)
  p(0, 0.38, 0, 4.96, 0.22, 4.96, P.brass, M.Metal, true)
  neon(0, 0.50, 0, 4.4, 0.04, 4.4, P.cyan)
  local globe = ball(0, 1.08, 0, 1.24, P.cyan, M.ForceField, false)
  setTrans(globe, 0.38)
  cyl(0, 0.72, 0, 0.06, 2.6, P.amber, M.Neon, "Y", false)

 elseif kind == 67 then -- Onboard Espresso Bar
  basePad(2.74, 2.74, -1.22, 0.32, hull)
  p(0, -0.38, 0.24, 2.58, 1.38, 1.96, P.slate, M.Metal, true)
  p(0, 0.36, 0.18, 2.72, 0.16, 2.22, P.ivory, M.Metal, true)
  p(-0.56, 0.86, 0.36, 1.12, 0.86, 0.98, P.copper, M.Metal, true)
  neon(-0.56, 0.92, -0.15, 0.72, 0.12, 0.06, P.amber)
  cyl(0.66, 0.62, 0.24, 0.38, 0.28, P.ivory, M.SmoothPlastic, "Y", false)

 elseif kind == 68 then -- EVA Locker & Cabin Light
  p(0, 0, 0.88, 2.56, 2.86, 1.12, hull, M.Metal, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 0.62, -0.12, 0.28, 1.12, 2.38, 0.12, P.slate, M.Metal, false)
   p(s * 0.20, -0.12, 0.20, 0.08, 0.42, 0.08, P.brass, M.Metal, false)
  end
  neon(0, 1.24, 0.26, 2.1, 0.18, 0.12, P.white)

 -- === 69..80 WEAPONS ===
 elseif kind == 69 then -- Fixed Gatling Cannon
  p(0, -0.92, 0.62, 2.12, 0.96, 1.56, hull, M.Metal, true)
  p(0, -0.12, 0.48, 1.28, 0.96, 1.48, P.slate, M.Metal, true)
  for j = 0, 5 do
   local t = math.rad(j * 60)
   cyl(math.cos(t) * 0.24, -0.12 + math.sin(t) * 0.24, -0.68, 1.68, 0.14, P.ink, M.Metal, "Z", false)
  end
  cyl(0, -0.12, -1.32, 0.14, 0.68, P.brass, M.Metal, "Z", false)
  neon(0, 0.44, 0.24, 0.46, 0.10, 0.42, P.amber)
  conveyorPort(0, -1.44, 0, "-Y", 0.82)

 elseif kind == 70 then -- Fixed Autocannon
  p(0, -0.88, 0.56, 2.34, 1.06, 1.72, hull, M.Metal, true)
  p(0, 0.04, 0.42, 1.48, 1.12, 1.88, P.slate, M.Metal, true)
  cyl(0, 0.08, -0.82, 1.72, 0.34, P.ink, M.Metal, "Z", false)
  cyl(0, 0.08, -1.48, 0.22, 0.44, P.brass, M.Metal, "Z", false)
  neon(0, 0.64, 0.24, 0.56, 0.10, 0.52, P.red)
  conveyorPort(0, -1.44, 0, "-Y", 0.82)

 elseif kind == 71 then -- Heavy Railgun (1x1x3!)
  p(0, -0.92, 1.8, 2.66, 1.06, 5.1, hull, M.Metal, true)
  p(0, 0.12, 2.2, 2.04, 1.46, 3.8, P.slate, M.Metal, true)
  for _, sy in ipairs({-0.36, 0.46}) do
   p(0, sy, -1.1, 0.72, 0.38, 6.2, P.ink, M.Metal, true)
   p(0, sy, -1.1, 0.80, 0.12, 5.8, P.brass, M.Metal, false)
  end
  neon(0, 0.05, -1.1, 0.28, 0.30, 5.8, P.cyan)
  conveyorPort(0, 0, 4.44, "+Z", 0.84)
  conveyorPort(0, -1.44, 3.0, "-Y", 0.84)

 elseif kind == 72 then -- Plasma Cannon (1x1x2)
  p(0, -0.92, 0.8, 2.48, 0.98, 4.1, hull, M.Metal, true)
  p(0, 0.06, 0.9, 1.82, 1.38, 3.1, P.slate, M.Metal, true)
  cyl(0, 0.06, -1.3, 2.4, 0.78, P.ink, M.Metal, "Z", false)
  for _, rz in ipairs({-0.6, -1.2, -1.8}) do
   cyl(0, 0.06, rz, 0.16, 0.92, P.violet, M.Neon, "Z", false)
  end
  conveyorPort(0, -1.44, 1.5, "-Y", 0.84)

 elseif kind == 73 then -- Guided Missile Pod (1x1x2)
  p(0, 0, 0, 2.68, 2.42, 5.4, hull, M.Metal, true)
  p(0, 0, -2.72, 2.74, 2.48, 0.18, P.slate, M.Metal, true)
  for _, sx in ipairs({-0.62, 0.62}) do
   for _, sy in ipairs({-0.54, 0.54}) do
    cyl(sx, sy, -2.76, 0.22, 0.72, P.ink, M.Metal, "Z", false)
    neon(sx, sy, -2.86, 0.42, 0.42, 0.08, P.red)
   end
  end
  p(0, 1.24, 0, 2.4, 0.14, 4.8, P.brass, M.Metal, false)
  cyl(0, 0, 2.80, 0.28, 1.16, P.slate, M.Metal, "Z", false)
  conveyorPort(0, 0, 2.94, "+Z", 0.88)

 elseif kind == 74 then -- Gatling Ball Turret
  buildTurret(1, "gatling", 1, P.amber)
  conveyorPort(0, -1.44, 0, "-Y", 0.88)

 elseif kind == 75 then -- Twin Autocannon Turret (2x1x2)
  buildTurret(2, "autocannon", 2, P.red)
  conveyorPort(-1.5, -1.44, 1.5, "-Y", 0.92)
  conveyorPort(1.5, -1.44, 1.5, "-Y", 0.92)

 elseif kind == 76 then -- Capital Railgun Turret (2x2x2)
  buildTurret(2, "railgun", 2, P.cyan)
  conveyorPort(-1.5, -2.94, 1.5, "-Y", 0.94)
  conveyorPort(1.5, -2.94, 1.5, "-Y", 0.94)

 elseif kind == 77 then -- Point-Defense Laser
  buildTurret(1, "laser", 1, P.red)
  conveyorPort(0, -1.44, 0, "-Y", 0.88)

 elseif kind == 78 then -- Munitions Bay
  p(0, 0, 0, 2.86, 2.86, 2.86, P.slate, M.Metal, true)
  p(0, 0, 0, 2.92, 0.46, 2.92, P.amber, M.Metal, false)
  for _, sx in ipairs({-1, 1}) do
   p(sx * 1.46, 0.56, 0, 0.08, 0.34, 1.84, P.brass, M.Metal, false)
  end
  neon(0, 0.88, -1.45, 1.2, 0.14, 0.06, P.red)
  conveyorPort(0, 0, 1.44, "+Z", 0.90)
  conveyorPort(0, 1.44, 0, "+Y", 0.88)
  conveyorPort(1.44, 0, 0, "+X", 0.82)
  conveyorPort(-1.44, 0, 0, "-X", 0.82)

 elseif kind == 79 then -- Targeting Radar & Flares
  basePad(2.44, 2.44, -1.22, 0.36, hull)
  cyl(0, -0.32, 0, 1.42, 0.72, P.slate, M.Metal, "Y", true)
  tp(0, 0.62, 0, 2.52, 0.92, 0.24, P.ivory, M.Metal, true, -24, 0, 0)
  neon(0, 0.72, -0.14, 2.2, 0.12, 0.08, P.green)
  ball(0, 1.26, 0, 0.32, P.red, M.Neon, false)

 elseif kind == 80 then -- Capital Shield Dome Gen (2x2x2)
  p(0, -2.52, 0, 5.78, 0.88, 5.78, hull, M.Metal, true)
  p(0, -1.98, 0, 5.2, 0.28, 5.2, P.brass, M.Metal, false)
  for _, s in ipairs({-1, 1}) do
   p(s * 2.1, 0.1, 0, 0.92, 4.1, 2.6, P.slate, M.Metal, true)
   neon(s * 2.58, 0.2, 0, 0.14, 3.2, 0.48, P.violet)
  end
  for j = 0, 7 do
   local t = math.rad(j * 45)
   tp(0, math.sin(t) * 1.92, math.cos(t) * 1.92, 0.62, 0.52, 1.02, P.violet, M.Neon, false, j * 45, 0, 0)
  end
  ball(0, 0.2, 0, 2.1, P.violet, M.Neon, false)

 -- === 81..88 LIFE ===
 elseif kind == 81 then -- Artificial Gravity Gen (floating GravityCore)
  basePad(2.68, 2.68, -1.22, 0.36, hull)
  p(0, 1.22, 0, 2.48, 0.32, 2.48, hull, M.Metal, true)
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * 0.98, 0, sz * 0.98, 0.24, 2.18, 0.24, P.slate, M.Metal, true)
   end
  end
  local core = ball(0, 0, 0, 1.18, P.cyan, M.Neon, false)
  setName(core, "GravityCore")
  local ring = cyl(0, 0, 0, 0.12, 1.98, P.amber, M.Neon, "Y", false)
  setName(ring, "GravityCore")

 elseif kind == 82 then -- Pressurization Air Vent (louver grille + VentLed)
  p(0, 0, 1.16, 2.38, 2.38, 0.56, hull, M.Metal, true)
  p(0, 0, 0.92, 1.96, 1.96, 0.16, P.ink, M.Metal, false)
  for i = -2, 2 do
   p(0, i * 0.34, 0.84, 1.72, 0.10, 0.14, P.ivory, M.Metal, false)
  end
  local led = neon(0, 1.02, 0.82, 0.96, 0.14, 0.08, P.o2)
  setName(led, "VentLed")
  setAttr(led, "VentIndex", idx)
  conveyorPort(0, 0, 1.44, "+Z", 0.86)

 elseif kind == 83 then -- O2/H2 Ice Generator
  p(0, 0, 0, 2.86, 2.86, 2.86, hull, M.Metal, true)
  glassBox(0, 0.1, -1.42, 1.88, 1.48, 0.14, P.o2, 0.42, false)
  cyl(-0.56, 0.1, -0.96, 1.32, 0.56, P.o2, M.Neon, "Y", false)
  cyl(0.56, 0.1, -0.96, 1.32, 0.56, P.amber, M.Neon, "Y", false)
  p(0, 1.46, 0, 2.4, 0.18, 2.4, P.brass, M.Metal, false)
  conveyorPort(0, 0, 1.44, "+Z", 0.88)
  conveyorPort(1.44, 0, 0, "+X", 0.84)
  conveyorPort(-1.44, 0, 0, "-X", 0.84)

 elseif kind == 84 then -- Compact O2 Canister
  cyl(0, 0, 0, 2.28, 1.42, P.ivory, M.Metal, "Y", true)
  cyl(0, 0.56, 0, 0.24, 1.50, P.o2, M.Neon, "Y", false)
  cyl(0, -0.56, 0, 0.24, 1.50, P.brass, M.Metal, "Y", false)
  cyl(0, 0, 0.92, 1.04, 0.96, P.slate, M.Metal, "Z", false)
  cyl(0, -1.26, 0, 0.36, 0.96, P.slate, M.Metal, "Y", false)
  conveyorPort(0, 0, 1.44, "+Z", 0.80)
  conveyorPort(0, -1.44, 0, "-Y", 0.80)

 elseif kind == 85 then -- Large O2 Tank (2x2x1)
  p(0, 0, 0, 5.76, 5.76, 2.76, hull, M.Metal, true)
  for _, ox in ipairs({-1.36, 1.36}) do
   cyl(ox, 0, 0, 4.92, 2.18, P.ivory, M.Metal, "Y", true)
   for _, ry in ipairs({-1.4, 0, 1.4}) do
    cyl(ox, ry, 0, 0.26, 2.30, P.o2, M.Neon, "Y", false)
   end
  end
  conveyorPort(-1.5, -1.5, 1.44, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 1.44, "+Z", 0.92)
  conveyorPort(2.94, -1.5, 0, "+X", 0.88)
  conveyorPort(-2.94, -1.5, 0, "-X", 0.88)

 elseif kind == 86 then -- Compact Fuel Cell
  cyl(0, 0, 0, 2.28, 1.42, P.ivory, M.Metal, "Y", true)
  cyl(0, 0.56, 0, 0.24, 1.50, P.amber, M.Neon, "Y", false)
  cyl(0, -0.56, 0, 0.24, 1.50, P.brass, M.Metal, "Y", false)
  cyl(0, 0, 0.92, 1.04, 0.96, P.slate, M.Metal, "Z", false)
  cyl(0, -1.26, 0, 0.36, 0.96, P.slate, M.Metal, "Y", false)
  conveyorPort(0, 0, 1.44, "+Z", 0.80)
  conveyorPort(0, -1.44, 0, "-Y", 0.80)

 elseif kind == 87 then -- Large Fuel Tank (2x2x1)
  p(0, 0, 0, 5.76, 5.76, 2.76, hull, M.Metal, true)
  for _, ox in ipairs({-1.36, 1.36}) do
   cyl(ox, 0, 0, 4.92, 2.18, P.ivory, M.Metal, "Y", true)
   for _, ry in ipairs({-1.4, 0, 1.4}) do
    cyl(ox, ry, 0, 0.26, 2.30, P.amber, M.Neon, "Y", false)
   end
  end
  conveyorPort(-1.5, -1.5, 1.44, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 1.44, "+Z", 0.92)
  conveyorPort(2.94, -1.5, 0, "+X", 0.88)
  conveyorPort(-2.94, -1.5, 0, "-X", 0.88)

 elseif kind == 88 then -- Breach Alarm Sensor (AlarmLed)
  p(0, 0, 1.16, 1.42, 1.84, 0.48, P.slate, M.Metal, true)
  local led = ball(0, 0.36, 0.84, 0.56, P.red, M.Neon, false)
  setName(led, "AlarmLed")
  setAttr(led, "AlarmIndex", idx)
  neon(0, -0.44, 0.90, 0.92, 0.14, 0.06, P.amber)

 -- === 89..96 INDUSTRY ===
 elseif kind == 89 then -- Heavy Mining Drill (2x1x2)
  p(0, 0, 2.1, 5.4, 2.72, 1.42, hull, M.Metal, true)
  for _, sx in ipairs({-1.56, 1.56}) do
   cyl(sx, 0, 0.2, 2.1, 2.18, P.ink, M.Metal, "Z", true)
   cyl(sx, 0, -1.1, 0.62, 1.86, P.copper, M.Metal, "Z", true)
   cyl(sx, 0, -1.72, 0.62, 1.34, hull, M.Metal, "Z", true)
   setAttr(cyl(sx, 0, -2.28, 0.48, 0.68, P.cyan, M.Neon, "Z", false), "DrillTip", true)
  end
  cyl(-1.5, 0, 2.86, 0.16, 1.18, P.slate, M.Metal, "Z", false)
  cyl(1.5, 0, 2.86, 0.16, 1.18, P.slate, M.Metal, "Z", false)
  conveyorPort(-1.5, 0, 2.94, "+Z", 0.90)
  conveyorPort(1.5, 0, 2.94, "+Z", 0.90)

 elseif kind == 90 then -- Orbital Extraction Laser (2x2x2)
  p(0, 0, 1.8, 5.6, 5.6, 2.1, hull, M.Metal, true)
  cyl(0, 0, -0.2, 2.6, 3.6, P.slate, M.Metal, "Z", true)
  cyl(0, 0, -1.68, 0.42, 2.8, P.brass, M.Metal, "Z", true)
  local emitter = cyl(0, 0, -2.02, 0.28, 1.62, P.violet, M.Neon, "Z", false)
  setAttr(emitter, "DrillTip", true)
  for j = 0, 3 do
   local t = math.rad(j * 90 + 45)
   p(math.cos(t) * 2.1, math.sin(t) * 2.1, -1.1, 0.56, 0.56, 2.4, P.ivory, M.Metal, true)
  end
  conveyorPort(-1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(2.94, -1.5, 1.5, "+X", 0.88)
  conveyorPort(-2.94, -1.5, 1.5, "-X", 0.88)

 elseif kind == 91 then -- Ore Refinery (2x2x1)
  p(0, 0, 0, 5.76, 5.76, 2.76, hull, M.Metal, true)
  for _, ox in ipairs({-1.5, 1.5}) do
   cyl(ox, 0.36, -0.78, 3.6, 1.48, P.slate, M.Metal, "Y", true)
   cyl(ox, -0.4, -0.78, 0.26, 1.62, P.ore, M.Neon, "Y", false)
  end
  p(0, -1.8, -1.42, 4.6, 0.68, 0.16, P.brass, M.Metal, false)
  neon(0, 2.1, -1.42, 3.8, 0.16, 0.08, P.ore)
  conveyorPort(-1.5, -1.5, 1.44, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 1.44, "+Z", 0.92)
  conveyorPort(2.94, -1.5, 0, "+X", 0.86)
  conveyorPort(-2.94, -1.5, 0, "-X", 0.86)

 elseif kind == 92 then -- Compact Cargo Box
  p(0, -0.58, 0, 2.04, 1.72, 2.04, P.cargo, M.Metal, true)
  p(0, -0.58, 0, 2.14, 0.24, 2.14, P.brass, M.Metal, false)
  p(0, -1.32, 0, 2.18, 0.26, 2.18, hull, M.Metal, true)
  cyl(0, 0, 0, 2.88, 1.04, P.slate, M.Metal, "Z", false)
  p(0, 0.02, 0, 1.32, 0.88, 2.24, P.slate, M.Metal, false)
  conveyorPort(0, 0, 1.44, "+Z", 0.80)
  conveyorPort(0, 0, -1.44, "-Z", 0.80)

 elseif kind == 93 then -- Capital Cargo Container XL (2x2x2)
  p(0, 0, 0, 5.76, 5.76, 5.76, hull, M.Metal, true)
  for _, sx in ipairs({-1, 1}) do
   p(sx * 2.90, 0, 0, 0.12, 4.2, 4.6, P.cargo, M.Metal, false)
   p(0, 0, sx * 2.90, 4.6, 4.2, 0.12, P.cargo, M.Metal, false)
   p(sx * 2.0, 0, 0, 0.26, 5.88, 5.88, P.brass, M.Metal, false)
  end
  conveyorPort(-1.5, -1.5, 2.94, "+Z", 0.94)
  conveyorPort(1.5, -1.5, 2.94, "+Z", 0.94)
  conveyorPort(-1.5, -1.5, -2.94, "-Z", 0.94)
  conveyorPort(1.5, -1.5, -2.94, "-Z", 0.94)
  conveyorPort(2.94, -1.5, 1.5, "+X", 0.94)
  conveyorPort(-2.94, -1.5, 1.5, "-X", 0.94)

 elseif kind == 94 then -- Industrial Coffee Roaster L (2x2x1)
  p(0, -2.52, 0, 5.72, 0.72, 2.76, hull, M.Metal, true)
  cyl(0, 0.08, -0.06, 3.92, 2.96, P.copper, M.Metal, "X", true)
  for _, sx in ipairs({-1.96, 1.96}) do
   cyl(sx, 0.08, -0.06, 0.26, 3.24, P.brass, M.Metal, "X", false)
  end
  p(0, 2.12, -0.06, 3.2, 1.12, 2.1, hull, M.Metal, true)
  neon(0, -1.52, -1.38, 4.2, 0.24, 0.10, P.amber)
  cyl(2.40, -1.5, 0, 1.08, 1.04, P.slate, M.Metal, "X", false)
  cyl(-1.5, -1.5, 0.72, 1.44, 1.04, P.slate, M.Metal, "Z", false)
  cyl(1.5, -1.5, 0.72, 1.44, 1.04, P.slate, M.Metal, "Z", false)
  conveyorPort(-1.5, -1.5, 1.44, "+Z", 0.90)
  conveyorPort(1.5, -1.5, 1.44, "+Z", 0.90)
  conveyorPort(2.94, -1.5, 0, "+X", 0.84)

 elseif kind == 95 then -- Capital Grinder & Infuser XL (2x2x1)
  p(0, -2.52, 0, 5.72, 0.72, 2.76, hull, M.Metal, true)
  p(0, 0.12, 0.68, 4.86, 4.64, 1.24, P.ink, M.Metal, true)
  for _, ox in ipairs({-1.36, 1.36}) do
   glassBox(ox, 0.22, -0.46, 1.92, 3.4, 1.48, P.glass, 0.46, true)
   cyl(ox, 0.22, -0.46, 2.6, 1.12, P.violet, M.Neon, "Y", false)
  end
  p(0, 2.28, -0.1, 5.2, 0.84, 2.4, P.brass, M.Metal, true)
  neon(0, -1.8, -1.38, 4.2, 0.18, 0.10, P.cyan)
  cyl(-2.60, -1.5, 0, 0.68, 1.04, P.slate, M.Metal, "X", false)
  conveyorPort(-1.5, -1.5, 1.44, "+Z", 0.90)
  conveyorPort(1.5, -1.5, 1.44, "+Z", 0.90)
  conveyorPort(-2.94, -1.5, 0, "-X", 0.84)

 elseif kind == 96 then -- Ship Docking Connector
  p(0, 0, 0.86, 2.86, 2.86, 1.16, hull, M.Metal, true)
  cyl(0, 0, -0.24, 1.16, 2.42, P.slate, M.Metal, "Z", true)
  cyl(0, 0, -0.92, 0.34, 2.68, P.brass, M.Metal, "Z", true)
  cyl(0, 0, -1.16, 0.22, 1.92, P.ink, M.Metal, "Z", false)
  for j = 0, 3 do
   local t = math.rad(j * 90)
   neon(math.cos(t) * 1.12, math.sin(t) * 1.12, -1.10, 0.22, 0.22, 0.12, P.amber)
  end
  conveyorPort(0, 0, 1.44, "+Z", 0.94)

 -- === 97..100 LOGIC ===
 elseif kind == 97 then -- Wall Push Button
  p(0, 0, 1.22, 1.12, 1.12, 0.42, P.slate, M.Metal, true)
  neon(0, 0, 0.96, 0.62, 0.62, 0.18, P.green)

 elseif kind == 98 then -- Proximity Motion Sensor
  p(0, 0, 1.18, 1.28, 1.28, 0.46, P.slate, M.Metal, true)
  cyl(0, 0, 0.84, 0.32, 0.82, P.ink, M.Metal, "Z", false)
  neon(0, 0, 0.64, 0.48, 0.48, 0.12, P.cyan)

 elseif kind == 99 then -- Logic Timer / Gate
  p(0, 0, 1.18, 1.56, 1.56, 0.46, P.slate, M.Metal, true)
  for _, sx in ipairs({-0.42, 0, 0.42}) do
   neon(sx, 0.28, 0.92, 0.18, 0.42, 0.08, P.violet)
  end
  p(0, -0.34, 0.90, 1.12, 0.18, 0.08, P.brass, M.Metal, false)

 elseif kind == 100 then -- Red Alert Siren & Beacon (SirenBeacon)
  p(0, 0, 1.18, 1.28, 1.62, 0.46, hull, M.Metal, true)
  local dome = cyl(0, 0.18, 0.80, 0.48, 0.96, P.red, M.Neon, "Z", false)
  setName(dome, "SirenBeacon")
  setAttr(dome, "SirenIndex", idx)
  p(0, -0.52, 0.88, 0.96, 0.22, 0.14, P.amber, M.Metal, false)

 -- === 101..105 CONVEYOR PIPES & JUNCTIONS ===
 elseif kind == 101 then -- Conveyor Pipe Straight (1x1x1 along Z)
  cyl(0, 0, 0, 0.34, 1.48, P.brass, M.Metal, "Z", true)
  pipeArm("-Z", P.amber)
  pipeArm("+Z", P.amber)

 elseif kind == 102 then -- Conveyor Pipe Elbow 90° (1x1x1 connecting -Z and +X)
  ball(0, 0, 0, 1.44, P.slate, M.Metal, true)
  p(0, 0, 0, 1.38, 1.38, 1.38, P.ink, M.Metal, true)
  p(0, 0.72, 0, 0.92, 0.14, 0.92, P.brass, M.Metal, false)
  neon(0.32, 0.78, -0.32, 0.34, 0.08, 0.34, P.amber)
  pipeArm("-Z", P.amber)
  pipeArm("+X", P.amber)

 elseif kind == 103 then -- Conveyor Pipe T-Junction (1x1x1 connecting -Z, +Z, +X)
  p(0, 0, 0, 1.54, 1.54, 1.54, P.ink, M.Metal, true)
  p(0, 0.80, 0, 1.18, 0.14, 1.18, P.brass, M.Metal, false)
  p(0, -0.80, 0, 1.18, 0.14, 1.18, P.brass, M.Metal, false)
  neon(0, 0.88, 0, 0.68, 0.08, 0.68, P.amber)
  pipeArm("-Z", P.amber)
  pipeArm("+Z", P.amber)
  pipeArm("+X", P.amber)

 elseif kind == 104 then -- Conveyor 6-Way Hub (1x1x1 connecting all 6 faces)
  p(0, 0, 0, 1.68, 1.68, 1.68, P.ink, M.Metal, true)
  for _, sx in ipairs({-1, 1}) do
   for _, sy in ipairs({-1, 1}) do
    for _, sz in ipairs({-1, 1}) do
     p(sx * 0.72, sy * 0.72, sz * 0.72, 0.34, 0.34, 0.34, P.brass, M.Metal, false)
    end
   end
  end
  ball(0, 0, 0, 1.18, P.amber, M.Neon, false)
  pipeArm("+X", P.amber)
  pipeArm("-X", P.amber)
  pipeArm("+Y", P.amber)
  pipeArm("-Y", P.amber)
  pipeArm("+Z", P.amber)
  pipeArm("-Z", P.amber)

 elseif kind == 105 then -- Conveyor Sorter / Valve (1x1x1 along Z with cyan valve housing)
  p(0, 0, 0, 1.98, 1.88, 1.24, P.slate, M.Metal, true)
  p(0, 0, 0, 2.08, 0.28, 1.34, P.brass, M.Metal, false)
  glassBox(0, 0.24, 0, 1.68, 0.62, 1.28, P.glass, 0.44, false)
  neon(0.98, 0.24, 0, 0.10, 0.44, 0.78, P.cyan)
  neon(-0.98, 0.24, 0, 0.10, 0.44, 0.78, P.cyan)
  cyl(0, 1.08, 0, 0.46, 0.34, P.ink, M.Metal, "Y", true)
  cyl(0, 1.34, 0, 0.14, 1.22, P.red, M.Metal, "Y", false)
  p(0, 1.34, 0, 1.12, 0.12, 0.14, P.amber, M.Metal, false)
  p(0, 1.34, 0, 0.14, 0.12, 1.12, P.amber, M.Metal, false)
  pipeArm("-Z", P.cyan)
  pipeArm("+Z", P.cyan)

 -- === 106..110 DECORATION 1×1 ===
 elseif kind == 106 then -- Neon Accent Strip (1x1x1 cyberpunk LED trim rail)
  p(0, -1.24, 1.02, 2.94, 0.42, 0.84, P.slate, M.Metal, true)
  p(0, -1.10, 0.62, 2.92, 0.14, 0.18, P.ink, M.Metal, false)
  for _, sx in ipairs({-1, 1}) do
   p(sx * 1.38, -1.16, 0.96, 0.18, 0.56, 0.96, hull, M.Metal, true)
   p(sx * 1.38, -0.92, 0.86, 0.14, 0.12, 0.64, P.brass, M.Metal, false)
  end
  neon(0, -1.04, 0.54, 2.72, 0.12, 0.08, P.cyan)
  neon(0, -1.20, 0.54, 2.72, 0.07, 0.06, P.violet)
  neon(0, -1.36, 0.54, 2.72, 0.06, 0.06, P.amber)
  neon(0, -1.44, 0.96, 2.66, 0.06, 0.44, P.cyan)

 elseif kind == 107 then -- Sakura Bonsai Pod (1x1x1 glowing hydroponic mini sakura tree)
  -- Tiered titanium & brass hydroponic planter pot
  p(0, -1.30, 0, 2.28, 0.34, 2.28, P.slate, M.Metal, true)
  neon(0, -1.10, 0, 2.34, 0.08, 2.34, P.cyan)
  p(0, -0.78, 0, 1.98, 0.64, 1.98, hull, M.Metal, true)
  p(0, -0.44, 0, 2.12, 0.14, 2.12, P.brass, M.Metal, true)
  p(0, -0.36, 0, 1.72, 0.10, 1.72, P.ink, M.Ground, true)
  -- Bent bonsai trunk & limbs
  tp(-0.08, -0.02, 0.04, 0.36, 0.82, 0.36, P.bark, M.Wood, true, 12, 0, 16)
  tp(0.14, 0.48, -0.06, 0.28, 0.72, 0.28, P.bark, M.Wood, true, -10, 14, -22)
  tp(-0.28, 0.62, 0.14, 0.18, 0.64, 0.18, P.bark, M.Wood, false, 18, 0, 38)
  tp(0.38, 0.68, -0.18, 0.16, 0.56, 0.16, P.bark, M.Wood, false, -20, 0, -40)
  -- Layered sakura blossom canopy
  ball(0.12, 0.96, -0.04, 1.12, P.sakura, M.Fabric, false)
  ball(-0.48, 0.84, 0.24, 0.84, P.rose, M.Fabric, false)
  ball(0.56, 0.88, -0.24, 0.78, P.sakura, M.Fabric, false)
  ball(0.02, 1.14, 0.22, 0.72, P.white, M.Fabric, false)
  ball(0.32, 0.72, 0.34, 0.62, P.rose, M.Fabric, false)
  -- Subtle fallen petals + rim glow pips
  p(-0.44, -0.30, -0.42, 0.20, 0.04, 0.18, P.sakura, M.Neon, false)
  p(0.46, -0.30, 0.34, 0.18, 0.04, 0.16, P.rose, M.Neon, false)
  for _, s in ipairs({-1, 1}) do
   neon(s * 0.76, -0.42, -1.04, 0.36, 0.06, 0.06, P.sakura)
  end

 elseif kind == 108 then -- Holo Art Frame (1x1x1 animated space-coffee neon display poster)
  -- Wall-mounted frame housing along +Z
  p(0, 0, 1.24, 2.58, 2.74, 0.36, P.slate, M.Metal, true)
  p(0, 0, 1.04, 2.26, 2.42, 0.12, P.ink, M.Metal, true)
  -- Frame rails & brass corners
  for _, s in ipairs({-1, 1}) do
   p(s * 1.20, 0, 1.02, 0.18, 2.74, 0.24, hull, M.Metal, true)
   p(0, s * 1.28, 1.02, 2.58, 0.18, 0.24, hull, M.Metal, true)
   neon(s * 1.14, 0, 0.89, 0.05, 2.22, 0.04, P.cyan)
  end
  neon(0, 1.22, 0.89, 2.18, 0.05, 0.04, P.violet)
  neon(0, -1.22, 0.89, 2.18, 0.05, 0.04, P.amber)
  -- Neon space-coffee poster artwork
  neon(0, -0.34, 0.94, 0.92, 0.66, 0.04, P.amber) -- glowing cup silhouette
  p(0, -0.68, 0.92, 1.18, 0.10, 0.04, P.ivory, M.Neon, false) -- saucer
  neon(0.56, -0.34, 0.94, 0.18, 0.36, 0.04, P.amber) -- handle
  neon(-0.22, 0.26, 0.94, 0.08, 0.38, 0.04, P.cyan) -- steam curl 1
  neon(0.04, 0.36, 0.94, 0.08, 0.46, 0.04, P.sakura) -- steam curl 2
  neon(0.28, 0.24, 0.94, 0.08, 0.34, 0.04, P.cyan) -- steam curl 3
  tp(0, 0.14, 0.92, 1.72, 0.05, 0.04, P.violet, M.Neon, false, 0, 0, 18) -- orbital ring
  neon(-0.66, 0.72, 0.94, 0.16, 0.16, 0.04, P.white) -- star
  neon(0.72, 0.62, 0.94, 0.12, 0.12, 0.04, P.cyan) -- star
  glassBox(0, 0, 0.86, 2.16, 2.32, 0.06, P.glass, 0.74, false)

 elseif kind == 109 then -- Crew Lounge Chair (1x1x1 ergonomic titanium & leather armchair)
  -- Low titanium plinth & pedestal
  cyl(0, -1.34, 0.08, 0.26, 1.76, P.slate, M.Metal, "Y", true)
  cyl(0, -1.16, 0.08, 0.12, 1.32, P.brass, M.Metal, "Y", false)
  cyl(0, -0.96, 0.08, 0.34, 0.68, P.ink, M.Metal, "Y", true)
  -- Ergonomic seat & angled leather backrest
  p(0, -0.64, -0.02, 1.74, 0.36, 1.66, P.leather, M.Fabric, true)
  p(0, -0.44, -0.14, 1.48, 0.18, 1.36, P.ivory, M.Fabric, false)
  tp(0, 0.26, 0.74, 1.68, 1.62, 0.38, P.slate, M.Metal, true, -14, 0, 0)
  tp(0, 0.28, 0.56, 1.42, 1.38, 0.22, P.leather, M.Fabric, true, -14, 0, 0)
  tp(0, 1.06, 0.76, 1.18, 0.38, 0.26, P.ink, M.Fabric, false, -10, 0, 0)
  -- Curved-style armrests + amber LED accent strips
  for _, s in ipairs({-1, 1}) do
   p(s * 0.94, -0.26, 0.02, 0.22, 0.56, 1.62, hull, M.Metal, true)
   p(s * 0.94, 0.06, -0.04, 0.28, 0.12, 1.54, P.leather, M.Fabric, false)
   neon(s * 1.06, -0.24, -0.06, 0.04, 0.08, 1.18, P.amber)
  end
  neon(0, -1.24, -0.82, 0.92, 0.06, 0.06, P.cyan)

 elseif kind == 110 then -- Wall Gear Locker (1x1x1 illuminated suit & coffee mug storage locker)
  -- Cabinet body along +Z
  p(0, 0, 0.76, 2.58, 2.86, 1.32, hull, M.Metal, true)
  p(0, -1.32, 0.68, 2.66, 0.24, 1.48, P.slate, M.Metal, true)
  p(0, 1.32, 0.68, 2.66, 0.24, 1.48, P.brass, M.Metal, true)
  -- Left solid louvered door with handle
  p(-0.62, -0.04, 0.06, 1.16, 2.34, 0.14, P.slate, M.Metal, true)
  for _, ly in ipairs({0.64, 0.44, 0.24}) do
   p(-0.62, ly, -0.02, 0.82, 0.08, 0.06, P.ink, M.Metal, false)
  end
  p(-0.18, -0.08, -0.04, 0.08, 0.44, 0.08, P.brass, M.Metal, false)
  -- Right illuminated glass display bay with coffee mugs & suit helm
  p(0.62, -0.04, 0.18, 1.14, 2.30, 0.16, P.ink, M.Metal, false)
  p(0.62, 0.12, 0.16, 1.06, 0.08, 0.92, P.slate, M.Metal, false)
  p(0.62, -0.58, 0.16, 1.06, 0.08, 0.92, P.slate, M.Metal, false)
  -- Stored mugs + EVA helmet silhouette
  ball(0.62, 0.54, 0.22, 0.58, P.ivory, M.SmoothPlastic, false)
  neon(0.62, 0.56, -0.04, 0.36, 0.18, 0.06, P.cyan)
  cyl(0.42, -0.34, 0.20, 0.32, 0.26, P.amber, M.SmoothPlastic, "Y", false)
  cyl(0.80, -0.34, 0.20, 0.32, 0.26, P.sakura, M.SmoothPlastic, "Y", false)
  glassBox(0.62, -0.04, 0.04, 1.08, 2.24, 0.08, P.glass, 0.62, false)
  -- Top illuminated light rail
  neon(0, 1.18, 0.02, 2.28, 0.10, 0.10, P.cyan)

 -- === 111..115 DECORATION 2×2 ===
 elseif kind == 111 then -- Captain's Lounge Sofa (2x1x2 wrap-around L-sofa + glowing coffee table)
  -- Base deck plinth with recessed LED strip
  p(0, -1.32, 0, 5.76, 0.28, 5.76, P.slate, M.Metal, true)
  neon(0, -1.16, -2.84, 5.4, 0.06, 0.08, P.amber)
  neon(-2.84, -1.16, 0, 0.08, 0.06, 5.4, P.cyan)
  neon(2.84, -1.16, 0, 0.08, 0.06, 5.4, P.cyan)
  -- Rear wing (+Z) sofa seat & backrest
  p(0, -0.78, 1.72, 5.42, 0.78, 1.88, P.leather, M.Fabric, true)
  p(0, -0.32, 1.66, 5.18, 0.22, 1.62, P.ivory, M.Fabric, false)
  p(0, 0.24, 2.48, 5.42, 1.56, 0.44, hull, M.Metal, true)
  p(0, 0.26, 2.24, 5.12, 1.32, 0.28, P.leather, M.Fabric, true)
  -- Left wing (-X) sofa return & backrest
  p(-1.82, -0.78, -0.62, 1.78, 0.78, 3.12, P.leather, M.Fabric, true)
  p(-1.74, -0.32, -0.62, 1.54, 0.22, 2.86, P.ivory, M.Fabric, false)
  p(-2.52, 0.24, -0.58, 0.44, 1.56, 3.32, hull, M.Metal, true)
  p(-2.28, 0.26, -0.58, 0.28, 1.32, 3.04, P.leather, M.Fabric, true)
  -- Brass end-cap armrests
  p(2.62, -0.26, 1.68, 0.30, 0.96, 1.96, P.brass, M.Metal, true)
  p(-1.80, -0.26, -2.18, 1.88, 0.96, 0.30, P.brass, M.Metal, true)
  -- Accent throw pillows
  tp(-1.84, 0.06, 1.78, 0.78, 0.62, 0.28, P.sakura, M.Fabric, false, -18, 36, 0)
  tp(1.94, 0.06, 1.82, 0.78, 0.62, 0.28, P.cyan, M.Fabric, false, -18, -22, 0)
  tp(-1.88, 0.06, -1.52, 0.78, 0.62, 0.28, P.amber, M.Fabric, false, 16, 72, 0)
  -- Sleek glowing coffee table in open quadrant
  p(0.92, -0.84, -0.78, 2.48, 0.64, 2.12, P.ink, M.Metal, true)
  neon(0.92, -0.50, -0.78, 2.32, 0.08, 1.96, P.cyan)
  glassBox(0.92, -0.42, -0.78, 2.66, 0.12, 2.30, P.glass, 0.38, true)
  cyl(0.46, -0.24, -0.62, 0.26, 0.22, P.ivory, M.SmoothPlastic, "Y", false)
  cyl(1.24, -0.26, -0.96, 0.24, 0.20, P.amber, M.SmoothPlastic, "Y", false)

 elseif kind == 112 then -- Holo Galaxy Table (2x1x2 star-chart briefing table + orbiting core)
  -- Wide armored plinth & pedestal
  p(0, -1.30, 0, 5.42, 0.34, 5.42, P.slate, M.Metal, true)
  neon(0, -1.10, 0, 4.92, 0.08, 4.92, P.cyan)
  cyl(0, -0.58, 0, 1.16, 2.68, hull, M.Metal, "Y", true)
  cyl(0, -0.58, 0, 0.22, 2.94, P.brass, M.Metal, "Y", false)
  -- Briefing table rim & projection surface
  p(0, 0.08, 0, 5.04, 0.32, 5.04, P.slate, M.Metal, true)
  p(0, 0.26, 0, 5.18, 0.12, 5.18, P.brass, M.Metal, true)
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * 2.42, 0.18, sz * 2.42, 0.42, 0.36, 0.42, hull, M.Metal, true)
    neon(sx * 2.42, 0.38, sz * 2.42, 0.22, 0.06, 0.22, P.amber)
   end
  end
  glassBox(0, 0.34, 0, 4.38, 0.08, 4.38, P.glass, 0.42, false)
  cyl(0, 0.38, 0, 0.06, 3.84, P.cyan, M.Neon, "Y", false)
  -- Floating holographic galaxy core & nested tilted orbital rings
  local sun = ball(0, 0.96, 0, 0.72, P.amber, M.Neon, false)
  setName(sun, "HoloCore")
  for j = 0, 11 do
   local t = math.rad(j * 30)
   tp(math.cos(t) * 1.18, 0.96 + math.sin(t) * 0.22, math.sin(t) * 1.18, 0.08, 0.08, 0.56, P.cyan, M.Neon, false, 0, -j * 30, 10)
  end
  for j = 0, 7 do
   local t = math.rad(j * 45)
   tp(math.cos(t) * 1.72, 0.96 - math.sin(t) * 0.34, math.sin(t) * 1.72, 0.07, 0.07, 0.74, P.violet, M.Neon, false, 12, -j * 45, -14)
  end
  ball(1.18, 0.96, 0, 0.24, P.o2, M.Neon, false)
  ball(-1.54, 1.14, 0.72, 0.28, P.sakura, M.Neon, false)
  ball(0.44, 0.76, -1.66, 0.20, P.green, M.Neon, false)

 elseif kind == 113 then -- Zen Sakura Bio-Dome (2x2x2 full-height indoor sakura sanctuary & water planter)
  -- Tiered stone/slate water basin planter
  p(0, -2.56, 0, 5.76, 0.76, 5.76, P.slate, M.Metal, true)
  p(0, -2.14, 0, 5.84, 0.16, 5.84, P.brass, M.Metal, true)
  neon(0, -2.04, -2.86, 5.2, 0.08, 0.08, P.cyan)
  neon(0, -2.04, 2.86, 5.2, 0.08, 0.08, P.cyan)
  -- Water pool & raised central mossy island
  neon(0, -2.16, 0, 4.92, 0.08, 4.92, P.water)
  glassBox(0, -2.06, 0, 5.18, 0.14, 5.18, P.water, 0.42, false)
  cyl(0, -1.96, 0, 0.42, 3.12, hull, M.Metal, "Y", true)
  cyl(0, -1.72, 0, 0.12, 2.74, P.ink, M.Ground, "Y", true)
  -- Bio-dome structural arch ribs & overhead grow-light halo
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    tp(sx * 2.52, -0.18, sz * 2.52, 0.26, 3.92, 0.26, P.slate, M.Metal, true, -sz * 8, 0, sx * 8)
    tp(sx * 2.10, 2.04, sz * 2.10, 0.22, 1.56, 0.22, P.brass, M.Metal, false, -sz * 34, 0, sx * 34)
   end
  end
  p(0, 2.72, 0, 3.42, 0.22, 3.42, hull, M.Metal, true)
  neon(0, 2.58, 0, 2.92, 0.08, 2.92, P.white)
  glassBox(0, 0.42, 0, 5.04, 4.38, 5.04, P.glass, 0.84, false)
  -- Dramatic sweeping sakura tree trunk & primary limbs
  tp(-0.18, -0.92, 0.12, 0.72, 1.98, 0.72, P.bark, M.Wood, true, 10, 0, 14)
  tp(0.18, 0.18, -0.12, 0.56, 1.72, 0.56, P.bark, M.Wood, true, -12, 18, -22)
  tp(-0.78, 0.62, 0.34, 0.34, 1.48, 0.34, P.bark, M.Wood, false, 20, 0, 46)
  tp(0.84, 0.82, -0.38, 0.32, 1.42, 0.32, P.bark, M.Wood, false, -24, 0, -48)
  tp(0.08, 0.96, 0.72, 0.26, 1.24, 0.26, P.bark, M.Wood, false, 44, 0, -8)
  -- Lush layered sakura blossom canopy
  ball(0.18, 1.62, -0.12, 2.18, P.sakura, M.Fabric, false)
  ball(-1.12, 1.24, 0.56, 1.74, P.rose, M.Fabric, false)
  ball(1.18, 1.38, -0.52, 1.68, P.sakura, M.Fabric, false)
  ball(-0.22, 1.88, 0.78, 1.48, P.white, M.Fabric, false)
  ball(0.68, 1.18, 0.88, 1.36, P.rose, M.Fabric, false)
  ball(-0.68, 1.42, -0.92, 1.44, P.sakura, M.Fabric, false)
  -- Zen stone lantern by the water edge + floating blossoms
  p(-1.86, -1.72, -1.76, 0.56, 0.68, 0.56, P.ivory, M.Metal, true)
  neon(-1.86, -1.24, -1.76, 0.36, 0.32, 0.36, P.amber)
  p(-1.86, -0.98, -1.76, 0.72, 0.16, 0.72, P.slate, M.Metal, true)
  for _, pt in ipairs({{1.82, 1.32}, {1.36, -1.84}, {-1.12, 1.96}, {2.04, -0.44}}) do
   p(pt[1], -1.96, pt[2], 0.28, 0.04, 0.24, P.sakura, M.Neon, false)
  end

 elseif kind == 114 then -- Espresso Lounge Bar (2x1x2 shipboard coffee bar counter + neon espresso rig + stools)
  -- Deck plinth with warm amber toe-kick lighting
  p(0, -1.32, 0, 5.76, 0.28, 5.76, P.slate, M.Metal, true)
  neon(0, -1.16, -0.22, 4.92, 0.08, 0.08, P.amber)
  -- Main espresso bar counter along +Z
  p(0, -0.58, 1.18, 5.42, 1.24, 1.92, P.slate, M.Metal, true)
  for _, ox in ipairs({-2.0, -1.0, 0, 1.0, 2.0}) do
   p(ox, -0.58, 0.18, 0.14, 1.16, 0.12, P.brass, M.Metal, false)
  end
  p(0, 0.14, 1.08, 5.62, 0.22, 2.28, P.ivory, M.Metal, true)
  neon(0, 0.02, -0.02, 5.36, 0.08, 0.08, P.amber)
  -- Copper/brass dual-group neon espresso machine rig
  p(-1.12, 0.74, 1.28, 2.18, 1.02, 1.18, P.copper, M.Metal, true)
  p(-1.12, 1.30, 1.28, 2.26, 0.14, 1.24, P.brass, M.Metal, true)
  neon(-1.12, 0.86, 0.66, 1.72, 0.16, 0.08, P.amber)
  for _, mx in ipairs({-1.62, -0.62}) do
   cyl(mx, 0.56, 0.62, 0.26, 0.22, P.ink, M.Metal, "Y", false)
   cyl(mx, 0.36, 0.56, 0.24, 0.22, P.ivory, M.SmoothPlastic, "Y", false)
  end
  -- Glass pastry & bean display dome + neon sign strip
  glassBox(1.42, 0.68, 1.12, 1.72, 0.92, 1.18, P.glass, 0.44, false)
  p(1.42, 0.32, 1.12, 1.56, 0.10, 1.02, P.brass, M.Metal, false)
  ball(1.06, 0.54, 1.12, 0.34, P.amber, M.SmoothPlastic, false)
  ball(1.52, 0.54, 1.02, 0.34, P.sakura, M.SmoothPlastic, false)
  neon(1.42, 1.18, 0.56, 1.48, 0.08, 0.06, P.cyan)
  -- Two sleek bar stools on patron side (-Z)
  for _, sx in ipairs({-1.42, 1.36}) do
   cyl(sx, -1.12, -1.48, 0.16, 1.12, hull, M.Metal, "Y", true)
   cyl(sx, -0.62, -1.48, 0.88, 0.26, P.brass, M.Metal, "Y", true)
   cyl(sx, -0.14, -1.48, 0.24, 1.16, P.leather, M.Fabric, "Y", true)
   neon(sx, -0.26, -1.48, 0.82, 0.06, 0.82, P.amber)
  end

 elseif kind == 115 then -- Starlight Deck Rug (2x1x2 illuminated lounge carpet & recessed deck lighting)
  -- Low-profile titanium frame with brass corners
  p(0, -1.36, 0, 5.84, 0.22, 5.84, P.slate, M.Metal, true)
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * 2.74, -1.24, sz * 2.74, 0.42, 0.10, 0.42, P.brass, M.Metal, false)
   end
  end
  -- Recessed violet/cyan perimeter LED light frame
  neon(0, -1.24, -2.56, 5.18, 0.06, 0.12, P.violet)
  neon(0, -1.24, 2.56, 5.18, 0.06, 0.12, P.violet)
  neon(-2.56, -1.24, 0, 0.12, 0.06, 5.04, P.cyan)
  neon(2.56, -1.24, 0, 0.12, 0.06, 5.04, P.cyan)
  -- Layered woven carpet & geometric inlay
  p(0, -1.23, 0, 4.92, 0.08, 4.92, P.ink, M.Fabric, true)
  p(0, -1.21, 0, 3.84, 0.06, 3.84, "1e2c44", M.Fabric, false)
  p(0, -1.20, 0, 3.12, 0.05, 3.12, P.brass, M.Fabric, false)
  p(0, -1.19, 0, 2.86, 0.05, 2.86, P.ink, M.Fabric, false)
  -- Central subtle diamond starlight emblem
  tp(0, -1.17, 0, 1.48, 0.04, 1.48, P.violet, M.Neon, false, 0, 45, 0)
  tp(0, -1.16, 0, 1.18, 0.04, 1.18, P.ink, M.Fabric, false, 0, 45, 0)
  ball(0, -1.15, 0, 0.24, P.cyan, M.Neon, false)
  -- Symmetrical recessed constellation pips
  for _, pt in ipairs({{-1.76, -1.76}, {1.76, -1.76}, {-1.76, 1.76}, {1.76, 1.76}, {0, -2.02}, {0, 2.02}, {-2.02, 0}, {2.02, 0}}) do
   neon(pt[1], -1.17, pt[2], 0.16, 0.04, 0.16, P.white)
  end

 -- === 116..121 STORAGE & CARGO ===
 elseif kind == 116 then -- Modular Storage Crate (1x1x1 stackable industrial crate + pipe port)
  basePad(2.82, 2.82, -1.32, 0.30, P.slate)
  p(0, -0.02, 0, 2.48, 2.28, 2.48, P.cargo, M.Metal, true)
  -- Vertical & horizontal ribbed armor bands
  for _, s in ipairs({-1, 1}) do
   p(s * 1.24, -0.02, s * 1.24, 0.28, 2.38, 0.28, P.slate, M.Metal, true)
   p(s * 1.24, -0.02, -s * 1.24, 0.28, 2.38, 0.28, P.slate, M.Metal, true)
   p(0, s * 0.72, 0, 2.60, 0.20, 2.60, P.brass, M.Metal, false)
  end
  -- Top interlocking stack rim + lock bar + status LED
  p(0, 1.24, 0, 2.68, 0.24, 2.68, P.slate, M.Metal, true)
  p(0, 1.38, 0, 2.12, 0.12, 2.12, P.ink, M.Metal, false)
  p(0, 0.02, -1.28, 0.86, 0.24, 0.12, P.ivory, M.Metal, false)
  neon(0, 0.34, -1.28, 0.64, 0.10, 0.06, P.amber)
  neon(-0.78, 0.96, -1.28, 0.22, 0.10, 0.06, P.green)
  cyl(0, 0, 1.32, 0.24, 1.02, P.slate, M.Metal, "Z", false)
  conveyorPort(0, 0, 1.44, "+Z", 0.80)

 elseif kind == 117 then -- Overhead Cargo Rack (1x1x1 illuminated shelving rack + crates)
  p(0, -1.34, 0, 2.78, 0.24, 2.52, P.slate, M.Metal, true)
  -- Four corner uprights
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * 1.24, 0.04, sz * 1.08, 0.20, 2.72, 0.20, hull, M.Metal, true)
   end
  end
  -- Three shelf tiers with warm strip lights
  for _, sy in ipairs({-0.58, 0.38, 1.28}) do
   p(0, sy, 0, 2.68, 0.12, 2.34, P.slate, M.Metal, true)
   p(0, sy + 0.06, -1.16, 2.58, 0.08, 0.08, P.brass, M.Metal, false)
  end
  neon(0, 1.18, -1.08, 2.24, 0.06, 0.06, P.amber)
  neon(0, 0.28, -1.08, 2.24, 0.06, 0.06, P.cyan)
  -- Stored crates & canisters on lower/middle shelves
  p(-0.56, -0.96, 0.04, 1.04, 0.62, 1.48, P.cargo, M.Metal, true)
  p(0.62, -0.96, -0.06, 0.94, 0.58, 1.24, P.brass, M.Metal, true)
  p(0.0, -0.14, 0.08, 1.26, 0.68, 1.38, P.ivory, M.SmoothPlastic, true)
  p(-0.82, -0.18, -0.12, 0.42, 0.58, 0.88, P.o2, M.Metal, false)
  cyl(0.82, -0.16, 0.0, 0.58, 0.42, P.amber, M.Metal, "Y", false)
  p(-0.42, 0.78, 0.0, 1.12, 0.64, 1.28, P.cargo, M.Metal, true)
  p(0.64, 0.74, 0.02, 0.78, 0.54, 1.08, P.slate, M.Metal, true)
  neon(0.64, 0.80, -0.54, 0.44, 0.08, 0.05, P.green)
  cyl(0, 0, 1.26, 0.36, 1.02, P.slate, M.Metal, "Z", false)
  conveyorPort(0, 0, 1.44, "+Z", 0.80)

 elseif kind == 118 then -- Heavy Vault Container (2x1x2 armored titanium vault)
  basePad(5.76, 5.76, -1.30, 0.34, P.ink)
  p(0, 0.02, 0, 5.34, 2.38, 5.34, P.slate, M.Metal, true)
  p(0, 1.28, 0, 5.56, 0.32, 5.56, hull, M.Metal, true)
  -- Heavy corner armor bumpers & brass tie-downs
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * 2.58, 0.04, sz * 2.58, 0.52, 2.56, 0.52, P.brass, M.Metal, true)
    neon(sx * 2.66, 0.88, sz * 2.66, 0.14, 0.52, 0.14, P.amber)
   end
  end
  -- Recessed armored vault door on -Z with locking wheel & bolts
  p(0, 0.04, -2.66, 2.84, 2.02, 0.18, P.ink, M.Metal, true)
  p(0, 0.04, -2.74, 2.42, 1.68, 0.14, hull, M.Metal, true)
  cyl(0, 0.04, -2.86, 0.14, 1.12, P.brass, M.Metal, "Z", false)
  p(0, 0.04, -2.92, 1.06, 0.12, 0.10, P.amber, M.Metal, false)
  p(0, 0.04, -2.92, 0.12, 1.06, 0.10, P.amber, M.Metal, false)
  neon(0, 0.94, -2.78, 1.84, 0.10, 0.06, P.amber)
  neon(0, -0.82, -2.78, 1.84, 0.08, 0.06, P.green)
  -- Side rib armor & roof hatch
  for _, sx in ipairs({-1, 1}) do
   for _, ox in ipairs({-1.1, 0, 1.1}) do
    p(sx * 2.72, 0.04, ox, 0.14, 1.92, 0.28, hull, M.Metal, false)
   end
  end
  p(0, 1.46, 0, 2.24, 0.12, 2.24, P.brass, M.Metal, false)
  cyl(-1.5, 0, 2.76, 0.36, 1.16, P.slate, M.Metal, "Z", false)
  cyl(1.5, 0, 2.76, 0.36, 1.16, P.slate, M.Metal, "Z", false)
  cyl(2.76, 0, 1.5, 0.36, 1.16, P.slate, M.Metal, "X", false)
  conveyorPort(-1.5, 0, 2.94, "+Z", 0.90)
  conveyorPort(1.5, 0, 2.94, "+Z", 0.90)
  conveyorPort(2.94, 0, 1.5, "+X", 0.86)

 elseif kind == 119 then -- Mega Bulk Cargo Silo (2x2x2 tall pressurized freight silo)
  basePad(5.72, 5.72, -2.74, 0.48, P.slate)
  -- Twin vertical pressurized storage drums side-by-side in armored cradle
  for _, sx in ipairs({-1, 1}) do
   cyl(sx * 1.38, -0.02, 0, 4.96, 2.52, P.cargo, M.Metal, "Y", true)
   for _, ry in ipairs({-1.8, -0.6, 0.6, 1.8}) do
    cyl(sx * 1.38, ry, 0, 0.22, 2.68, P.brass, M.Metal, "Y", false)
   end
   cyl(sx * 1.38, 2.54, 0, 0.34, 2.18, P.slate, M.Metal, "Y", true)
   ball(sx * 1.38, 2.72, 0, 1.42, hull, M.Metal, true)
   neon(sx * 1.38, 0.0, -1.32, 0.20, 3.68, 0.08, P.amber)
  end
  -- Cross gantry frame & catwalk collar
  for _, ry in ipairs({-1.18, 1.18, 2.28}) do
   p(0, ry, 0, 5.64, 0.24, 2.94, P.ink, M.Metal, true)
  end
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * 2.66, 0.0, sz * 1.42, 0.32, 5.24, 0.32, hull, M.Metal, true)
   end
  end
  -- Front gauge glass window + readout
  glassBox(0, 0.0, -1.48, 0.72, 3.12, 0.14, P.glass, 0.46, false)
  neon(0, -0.58, -1.48, 0.48, 1.82, 0.06, P.green)
  p(0, 2.48, -1.52, 1.92, 0.28, 0.18, P.amber, M.Metal, false)
  for _, sx in ipairs({-1.5, 1.5}) do
   cyl(sx, -1.5, 2.04, 1.80, 1.12, P.slate, M.Metal, "Z", true)
   cyl(sx, -1.5, -2.04, 1.80, 1.12, P.slate, M.Metal, "Z", true)
  end
  conveyorPort(-1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(-1.5, -1.5, -2.94, "-Z", 0.86)
  conveyorPort(1.5, -1.5, -2.94, "-Z", 0.86)

 elseif kind == 120 then -- Titan Freight Hold (3x2x3 colossal Titan-class freight bay)
  basePad(8.76, 8.76, -2.72, 0.52, P.ink)
  -- Massive structural outer frame & roof ribs
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * 4.14, 0.04, sz * 4.14, 0.56, 5.36, 0.56, hull, M.Metal, true)
    neon(sx * 4.44, 0.48, sz * 4.44, 0.08, 3.64, 0.08, P.cyan)
   end
  end
  p(0, 2.68, 0, 8.82, 0.44, 8.82, P.slate, M.Metal, true)
  p(0, 2.92, 0, 6.96, 0.18, 6.96, P.brass, M.Metal, false)
  -- Rear armored bulkhead & side cargo pods
  p(0, 0.04, 4.14, 8.24, 5.04, 0.52, P.slate, M.Metal, true)
  for _, sx in ipairs({-1, 1}) do
   p(sx * 4.14, 0.04, 0.0, 0.48, 5.04, 7.72, P.slate, M.Metal, true)
   for _, oz in ipairs({-2.2, 0, 2.2}) do
    p(sx * 3.84, 0.04, oz, 0.24, 4.62, 0.36, P.brass, M.Metal, false)
   end
  end
  -- Stacked interior mega-containers visible through front bay arch
  p(-2.12, -1.24, 0.84, 2.86, 2.24, 4.86, P.cargo, M.Metal, true)
  p(1.48, -1.24, 1.12, 3.42, 2.24, 4.42, P.ivory, M.Metal, true)
  p(-1.92, 1.04, 1.32, 2.82, 2.12, 3.86, P.amber, M.Metal, true)
  p(1.62, 1.04, 1.48, 3.12, 2.12, 3.62, hull, M.Metal, true)
  -- Overhead yellow crane gantry rail + hazard bar
  p(0, 2.34, -2.24, 7.82, 0.28, 0.42, P.amber, M.Metal, true)
  p(0, 2.02, -2.24, 1.12, 0.34, 0.64, P.ink, M.Metal, false)
  neon(0, 2.48, -4.42, 7.24, 0.14, 0.08, P.cyan)
  neon(-3.62, -2.38, -4.24, 1.12, 0.10, 0.10, P.amber)
  neon(3.62, -2.38, -4.24, 1.12, 0.10, 0.10, P.amber)
  conveyorPort(0, -1.5, 4.44, "+Z", 1.04)
  conveyorPort(-4.44, -1.5, 0, "-X", 0.94)
  conveyorPort(4.44, -1.5, 0, "+X", 0.94)

 elseif kind == 121 then -- Cryo Coffee Vault (1x1x1 climate-sealed Alba/Java bean vault)
  basePad(2.74, 2.74, -1.32, 0.28, P.slate)
  p(0, 0.04, 0, 2.44, 2.36, 2.44, hull, M.Metal, true)
  p(0, 1.28, 0, 2.62, 0.24, 2.62, P.o2, M.Metal, true)
  -- Frost-trimmed insulated door & glass viewport showing golden beans
  p(0, 0.06, -1.24, 1.92, 1.92, 0.14, P.ivory, M.SmoothPlastic, true)
  glassBox(0, 0.22, -1.32, 1.32, 1.12, 0.08, P.glass, 0.44, false)
  p(0, -0.02, -1.26, 1.08, 0.56, 0.10, P.bark, M.Granite, false) -- dark roasted beans level
  neon(0, 0.92, -1.32, 1.44, 0.10, 0.06, P.cyan)
  neon(0, -0.78, -1.32, 1.12, 0.08, 0.06, P.amber)
  -- Cryo cooling fins on both sides
  for _, sx in ipairs({-1, 1}) do
   for _, fy in ipairs({-0.56, -0.16, 0.24, 0.64}) do
    p(sx * 1.28, fy, 0, 0.14, 0.18, 1.82, P.o2, M.Metal, false)
   end
   neon(sx * 1.30, 0.04, -0.94, 0.06, 1.62, 0.06, P.cyan)
  end
  cyl(0, 0, 1.32, 0.24, 1.02, P.slate, M.Metal, "Z", false)
  conveyorPort(0, 0, 1.44, "+Z", 0.80)

 -- === 122..127 BATHROOMS & CREW QUARTERS ===
 elseif kind == 122 then -- Space Shower Cabin (1x1x1 glass stall + rainfall showerhead + drain)
  -- Tiled shower tray with recessed drain
  p(0, -1.34, 0, 2.86, 0.26, 2.86, "e4ecee", M.Marble, true)
  p(0, -1.19, 0, 2.52, 0.06, 2.52, "cfdce0", M.SmoothPlastic, false)
  cyl(0, -1.15, 0.08, 0.06, 0.44, P.slate, M.Metal, "Y", false)
  -- Rear ceramic accent wall & chrome plumbing column
  p(0, 0.06, 1.28, 2.82, 2.68, 0.24, "d8e4e8", M.SmoothPlastic, true)
  p(0, 0.06, 1.12, 0.26, 2.38, 0.14, P.ivory, M.Metal, false)
  -- Mixer knob & handheld hose dock
  cyl(-0.34, -0.18, 1.04, 0.14, 0.20, P.brass, M.Metal, "Z", false)
  cyl(0.34, -0.18, 1.04, 0.14, 0.20, P.cyan, M.Neon, "Z", false)
  -- Rainfall showerhead + subtle water mist glow
  p(0, 1.22, 0.62, 0.14, 0.10, 1.04, P.ivory, M.Metal, false)
  p(0, 1.14, 0.16, 1.02, 0.08, 1.02, P.ivory, M.Metal, false)
  neon(0, 1.08, 0.16, 0.84, 0.04, 0.84, P.water)
  -- Framed tempered glass side walls & partial entry door
  for _, sx in ipairs({-1, 1}) do
   glassBox(sx * 1.32, 0.04, 0.04, 0.10, 2.56, 2.48, P.glass, 0.68, true)
   p(sx * 1.32, 1.36, 0.04, 0.16, 0.10, 2.62, P.slate, M.Metal, false)
  end
  glassBox(-0.62, 0.04, -1.24, 1.26, 2.52, 0.08, P.glass, 0.72, false)
  p(0.0, 0.04, -1.24, 0.10, 2.56, 0.12, P.ivory, M.Metal, false)
  p(-0.18, -0.06, -1.32, 0.06, 0.42, 0.08, P.brass, M.Metal, false)
  neon(0, 1.34, -1.16, 2.42, 0.06, 0.06, P.o2)

 elseif kind == 123 then -- Zero-G Vacuum Toilet (1x1x1 ceramic bowl + privacy screen + flush panel)
  -- Clean tiled floor plinth & privacy rear wall
  p(0, -1.36, 0, 2.82, 0.22, 2.82, "dde6e8", M.Marble, true)
  p(0, 0.04, 1.24, 2.68, 2.72, 0.26, "eef4f5", M.SmoothPlastic, true)
  -- Privacy side wing screen (frosted glass)
  glassBox(-1.26, 0.02, 0.16, 0.12, 2.42, 2.02, P.glass, 0.56, true)
  p(-1.26, 1.26, 0.16, 0.16, 0.10, 2.10, P.slate, M.Metal, false)
  -- Cistern / vacuum flush unit & glowing flush panel
  p(0, 0.14, 0.84, 1.28, 1.32, 0.58, "f2f6f7", M.SmoothPlastic, true)
  p(0, 0.36, 0.52, 0.62, 0.36, 0.06, P.slate, M.Metal, false)
  neon(-0.14, 0.36, 0.48, 0.20, 0.18, 0.04, P.o2)
  neon(0.14, 0.36, 0.48, 0.16, 0.18, 0.04, P.cyan)
  -- Sculpted porcelain pedestal, bowl & seat ring
  cyl(0, -0.92, 0.02, 0.72, 0.86, "e8eef0", M.SmoothPlastic, "Y", true)
  cyl(0, -0.46, -0.14, 0.38, 1.28, "f4f8f9", M.SmoothPlastic, "Y", true)
  cyl(0, -0.26, -0.14, 0.08, 1.18, P.slate, M.SmoothPlastic, "Y", false)
  cyl(0, -0.30, -0.14, 0.08, 0.82, P.water, M.Neon, "Y", false)
  -- Raised open lid & grab rails
  tp(0, 0.26, 0.44, 1.12, 0.96, 0.12, "f2f6f7", M.SmoothPlastic, false, -8, 0, 0)
  p(0.84, -0.14, 0.88, 0.36, 0.10, 0.36, P.ivory, M.Metal, false)
  cyl(0.84, -0.02, 0.88, 0.28, 0.32, P.white, M.Fabric, "Y", false) -- tissue roll
  neon(0, -1.24, -1.32, 1.92, 0.05, 0.06, P.o2)

 elseif kind == 124 then -- Vanity Sink & Mirror (1x1x1 backlit LED mirror + basin + faucet)
  -- Wall panel & lower vanity cabinet
  p(0, 0.02, 1.28, 2.76, 2.78, 0.24, "e2eaed", M.SmoothPlastic, true)
  p(0, -0.78, 0.62, 2.38, 1.18, 1.18, P.slate, M.Metal, true)
  p(0, -0.78, 0.02, 2.18, 0.92, 0.08, hull, M.Metal, false)
  p(0, -0.78, -0.04, 0.72, 0.08, 0.06, P.brass, M.Metal, false)
  -- Marble countertop & recessed ceramic sink basin
  p(0, -0.14, 0.56, 2.52, 0.18, 1.38, "f0f4f5", M.Marble, true)
  cyl(0, -0.06, 0.48, 0.18, 1.18, "ffffff", M.SmoothPlastic, "Y", false)
  cyl(0, 0.02, 0.48, 0.08, 0.94, P.water, M.Glass, "Y", false)
  -- Chrome faucet arch & soap dispenser
  p(0, 0.20, 0.96, 0.14, 0.46, 0.14, P.ivory, M.Metal, false)
  p(0, 0.42, 0.74, 0.12, 0.10, 0.48, P.ivory, M.Metal, false)
  cyl(0.76, 0.10, 0.66, 0.28, 0.22, P.o2, M.SmoothPlastic, "Y", false)
  cyl(-0.78, 0.08, 0.62, 0.24, 0.24, P.ivory, M.SmoothPlastic, "Y", false)
  -- Backlit LED floating vanity mirror
  neon(0, 0.74, 1.14, 2.08, 1.18, 0.06, P.white)
  p(0, 0.74, 1.08, 1.88, 1.02, 0.08, "b8dce8", M.Glass, false)
  p(0, 0.74, 1.11, 1.72, 0.88, 0.04, "d8f0f8", M.SmoothPlastic, false)
  neon(0, 1.34, 1.04, 1.92, 0.06, 0.08, P.cyan)

 elseif kind == 125 then -- Luxury Spa Jacuzzi (2x1x2 heated spa tub + glowing cyan hydro-jets)
  -- Stepped cedar/teak wood outer deck surround
  p(0, -1.26, 0, 5.76, 0.36, 5.76, P.bark, M.Wood, true)
  p(0, -0.78, 0, 5.18, 0.72, 5.18, "7c5338", M.Wood, true)
  -- Sculpted ivory ceramic rim walls forming hollow basin
  p(0, -0.32, 2.28, 5.04, 0.68, 0.56, "eef4f5", M.Marble, true)
  p(0, -0.32, -2.28, 5.04, 0.68, 0.56, "eef4f5", M.Marble, true)
  p(2.28, -0.32, 0, 0.56, 0.68, 4.12, "eef4f5", M.Marble, true)
  p(-2.28, -0.32, 0, 0.56, 0.68, 4.12, "eef4f5", M.Marble, true)
  -- Glowing heated cyan water surface & submerged hydro-jets
  neon(0, -0.44, 0, 3.92, 0.08, 3.92, P.water)
  glassBox(0, -0.22, 0, 4.12, 0.16, 4.12, P.water, 0.36, false)
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    ball(sx * 1.48, -0.14, sz * 1.48, 0.28, P.cyan, M.Neon, false)
    p(sx * 2.58, -0.78, sz * 2.58, 0.42, 0.72, 0.42, P.brass, M.Metal, false)
   end
  end
  -- Corner headrest pillows & champagne/espresso tray
  tp(-1.42, 0.12, 2.24, 0.96, 0.24, 0.42, P.slate, M.Fabric, false, 18, 0, 0)
  tp(1.42, 0.12, 2.24, 0.96, 0.24, 0.42, P.slate, M.Fabric, false, 18, 0, 0)
  p(2.28, 0.08, -1.62, 0.96, 0.10, 0.96, P.brass, M.Metal, false)
  cyl(2.14, 0.26, -1.62, 0.28, 0.18, P.ivory, M.SmoothPlastic, "Y", false)
  cyl(2.44, 0.26, -1.62, 0.28, 0.18, P.amber, M.SmoothPlastic, "Y", false)
  -- Entry step with warm toe-kick neon
  p(0, -1.04, -2.76, 2.18, 0.22, 0.48, P.bark, M.Wood, true)
  neon(0, -1.16, -2.92, 5.24, 0.06, 0.08, P.cyan)
  neon(0, -0.02, 2.56, 4.42, 0.06, 0.08, P.amber)

 elseif kind == 126 then -- Crew Bunk Bed (1x1x1 double-tier bunk pod + reading strips + ladder)
  -- Outer structural bunk cabin frame
  p(0, -1.36, 0, 2.86, 0.20, 2.56, P.slate, M.Metal, true)
  for _, sx in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    p(sx * 1.32, 0.0, sz * 1.18, 0.20, 2.78, 0.20, hull, M.Metal, true)
   end
   p(sx * 1.32, 0.0, 0.0, 0.16, 2.68, 2.24, P.slate, M.Metal, true)
  end
  p(0, 0.0, 1.18, 2.72, 2.68, 0.16, P.slate, M.Metal, true)
  p(0, 1.34, 0, 2.86, 0.18, 2.56, hull, M.Metal, true)
  -- Lower bunk mattress, blanket & pillow
  p(0, -1.06, 0.04, 2.46, 0.28, 2.02, P.ivory, M.Fabric, true)
  p(-0.28, -0.88, 0.04, 1.78, 0.16, 1.92, "2f5e8c", M.Fabric, false)
  p(0.92, -0.82, 0.04, 0.56, 0.22, 1.32, P.white, M.Fabric, false)
  neon(-0.78, -0.24, 1.06, 0.72, 0.08, 0.06, P.amber)
  -- Upper bunk deck, mattress, blanket & pillow
  p(0, 0.10, 0.04, 2.56, 0.18, 2.18, P.slate, M.Metal, true)
  p(0, 0.30, 0.04, 2.46, 0.26, 2.02, P.ivory, M.Fabric, true)
  p(-0.28, 0.46, 0.04, 1.78, 0.16, 1.92, P.rose, M.Fabric, false)
  p(0.92, 0.52, 0.04, 0.56, 0.22, 1.32, P.white, M.Fabric, false)
  neon(-0.78, 1.12, 1.06, 0.72, 0.08, 0.06, P.amber)
  -- Upper safety rail & front access ladder
  p(-0.34, 0.72, -1.08, 1.74, 0.10, 0.08, P.brass, M.Metal, false)
  for _, lx in ipairs({0.66, 1.14}) do
   p(lx, -0.18, -1.24, 0.08, 2.26, 0.08, P.brass, M.Metal, false)
  end
  for _, ry in ipairs({-0.88, -0.44, 0.0, 0.44, 0.88}) do
   p(0.90, ry, -1.24, 0.52, 0.07, 0.07, P.amber, M.Metal, false)
  end

 elseif kind == 127 then -- Captain's Queen Bed (2x1x2 luxury suite + glowing headboard + lamps)
  -- Base floating plinth with warm under-bed glow
  p(0, -1.30, 0, 5.68, 0.28, 5.68, P.slate, M.Metal, true)
  neon(0, -1.16, -2.14, 3.82, 0.08, 0.08, P.amber)
  neon(-2.06, -1.16, -0.12, 0.08, 0.08, 3.92, P.amber)
  neon(2.06, -1.16, -0.12, 0.08, 0.08, 3.92, P.amber)
  -- Wide queen bed frame & plush mattress
  p(0, -0.82, -0.08, 3.96, 0.62, 4.18, P.bark, M.Wood, true)
  p(0, -0.34, -0.08, 3.74, 0.42, 3.96, P.white, M.Fabric, true)
  -- Folded luxury duvet & sakura accent throw
  p(0, -0.06, -0.62, 3.82, 0.22, 2.86, "284664", M.Fabric, false)
  p(0, 0.06, -1.48, 3.86, 0.14, 0.86, P.sakura, M.Fabric, false)
  -- Four plush layered pillows
  for _, px in ipairs({-0.96, 0.96}) do
   tp(px, 0.08, 1.18, 1.48, 0.34, 0.86, P.white, M.Fabric, false, -14, 0, 0)
   tp(px, 0.04, 0.72, 1.12, 0.28, 0.62, P.sakura, M.Fabric, false, -18, 0, 0)
  end
  -- Statement backlit headboard along +Z
  p(0, 0.38, 2.28, 5.42, 2.08, 0.38, hull, M.Metal, true)
  p(0, 0.42, 2.04, 4.82, 1.62, 0.20, P.leather, M.Fabric, true)
  neon(0, 1.38, 2.08, 4.92, 0.08, 0.08, P.amber)
  neon(0, 0.42, 2.12, 5.46, 0.08, 0.08, P.sakura)
  -- Twin bedside nightstands & glowing cylindrical lamps
  for _, sx in ipairs({-1, 1}) do
   p(sx * 2.42, -0.78, 1.38, 0.88, 0.86, 1.04, P.slate, M.Metal, true)
   p(sx * 2.42, -0.32, 1.38, 0.96, 0.12, 1.12, P.brass, M.Metal, false)
   cyl(sx * 2.42, -0.02, 1.38, 0.46, 0.16, P.brass, M.Metal, "Y", false)
   cyl(sx * 2.42, 0.32, 1.38, 0.38, 0.46, P.white, M.Neon, "Y", false)
  end

 -- === 128..133 PLANTS & BOTANICAL GARDENS ===
 elseif kind == 128 then -- Potted Tropical Fern (1x1x1 ceramic planter + layered fern fronds)
  -- Ribbed ceramic planter pot & soil
  cyl(0, -1.24, 0, 0.44, 1.56, "d9cfc1", M.SmoothPlastic, "Y", true)
  cyl(0, -0.72, 0, 0.72, 1.88, "ede5d8", M.SmoothPlastic, "Y", true)
  cyl(0, -0.32, 0, 0.14, 2.02, P.brass, M.Metal, "Y", false)
  cyl(0, -0.26, 0, 0.10, 1.66, P.bark, M.Ground, "Y", true)
  -- Central fern crown + radiating layered fronds
  ball(0, 0.02, 0, 0.68, "2d6a3e", M.Grass, false)
  for j = 0, 7 do
   local ang = j * 45
   local rad = math.rad(ang)
   local fx, fz = math.cos(rad) * 0.66, math.sin(rad) * 0.66
   tp(fx, 0.24, fz, 1.18, 0.10, 0.44, (j % 2 == 0) and "3f9a52" or "52b864", M.Grass, false, 0, -ang, 28)
   local fx2, fz2 = math.cos(rad + 0.38) * 0.44, math.sin(rad + 0.38) * 0.44
   tp(fx2, 0.68, fz2, 0.92, 0.09, 0.34, "68d474", M.Grass, false, 0, -(ang + 22), 54)
  end
  neon(0, -1.04, 0, 1.62, 0.06, 1.62, P.green)

 elseif kind == 129 then -- Vertical Hydro-Herb Wall (1x1x1 illuminated vertical herb & moss wall)
  -- Wall-mounted brushed frame along +Z
  p(0, 0, 1.18, 2.82, 2.86, 0.56, P.slate, M.Metal, true)
  p(0, 0, 0.88, 2.48, 2.52, 0.12, P.ink, M.Metal, true)
  -- Horizontal drip troughs + recessed moss backing
  p(0, 0, 0.82, 2.38, 2.38, 0.14, "2c5f34", M.Grass, false)
  for _, sy in ipairs({-0.82, -0.02, 0.78}) do
   p(0, sy, 0.66, 2.42, 0.24, 0.34, P.ivory, M.Metal, true)
   p(0, sy + 0.14, 0.66, 2.28, 0.08, 0.26, P.bark, M.Ground, false)
   neon(0, sy + 0.38, 0.48, 2.26, 0.05, 0.06, P.white)
   -- Dense alternating herb & moss tufts
   for _, hx in ipairs({-0.82, -0.28, 0.28, 0.82}) do
    ball(hx, sy + 0.30, 0.62, 0.46, (hx > 0) and "44a858" or "62c46c", M.Grass, false)
   end
  end
  neon(0, 1.32, 0.54, 2.58, 0.08, 0.10, P.green)
  neon(0, -1.32, 0.54, 2.58, 0.06, 0.08, P.cyan)

 elseif kind == 130 then -- Bamboo Zen Planter (1x1x1 stone trough + tall bamboo + warm lantern)
  -- Low stone zen trough filled with pebbles
  p(0, -1.16, 0, 2.68, 0.62, 2.24, "6d7478", M.Slate, true)
  p(0, -0.82, 0, 2.76, 0.12, 2.32, "8f9699", M.Slate, false)
  p(0, -0.78, 0, 2.36, 0.10, 1.92, "b8bec0", M.Pebble, true)
  -- Tall segmented bamboo stalks
  local stalks = {{-0.72, 0.22, 2.18}, {-0.26, -0.18, 2.48}, {0.16, 0.24, 1.96}, {0.68, -0.06, 2.32}, {0.36, -0.34, 1.72}}
  for i, st in ipairs(stalks) do
   cyl(st[1], -0.72 + st[3] * 0.5, st[2], st[3], 0.20, (i % 2 == 0) and "6db34a" or "549638", M.SmoothPlastic, "Y", false)
   cyl(st[1], -0.72 + st[3] * 0.35, st[2], 0.06, 0.24, "8fd060", M.SmoothPlastic, "Y", false)
   cyl(st[1], -0.72 + st[3] * 0.70, st[2], 0.06, 0.24, "8fd060", M.SmoothPlastic, "Y", false)
   tp(st[1] + 0.18, -0.72 + st[3] * 0.90, st[2], 0.62, 0.07, 0.28, "78cc54", M.Grass, false, 0, i * 48, 22)
  end
  -- Compact glowing warm zen stone lantern
  p(-0.88, -0.58, -0.56, 0.42, 0.36, 0.42, "a8afb2", M.Slate, true)
  neon(-0.88, -0.32, -0.56, 0.28, 0.22, 0.28, P.amber)
  p(-0.88, -0.16, -0.56, 0.52, 0.10, 0.52, "6d7478", M.Slate, false)

 elseif kind == 131 then -- Botanical Garden Bed (2x1x2 raised bed with ferns, sakura shrubs & water edge)
  -- Raised stone & brass perimeter planter
  p(0, -1.24, 0, 5.76, 0.42, 5.76, P.slate, M.Metal, true)
  p(0, -0.82, 0, 5.42, 0.48, 5.42, "636d70", M.Slate, true)
  p(0, -0.54, 0, 5.56, 0.12, 5.56, P.brass, M.Metal, false)
  -- Soil bed & illuminated curved water channel edge on -Z
  p(0, -0.56, 0.58, 4.92, 0.16, 3.82, P.bark, M.Ground, true)
  neon(0, -0.56, -1.96, 4.92, 0.08, 0.96, P.water)
  glassBox(0, -0.48, -1.96, 5.02, 0.12, 1.04, P.water, 0.38, false)
  -- Stepping stones across bed edge
  for _, sx in ipairs({-1.6, 0, 1.6}) do
   cyl(sx, -0.44, -1.96, 0.12, 0.68, "bfc5c7", M.Slate, "Y", false)
  end
  -- Layered ferns, shrubs & blooming sakura bushes
  local bushes = {{-1.68, 1.24, 1.48, "348042"}, {0.12, 1.42, 1.68, "44a052"}, {1.76, 1.12, 1.38, "2d6b38"}, {-0.92, 0.12, 1.18, "56ba62"}, {1.06, -0.02, 1.26, P.sakura}, {-1.94, -0.34, 1.02, P.rose}}
  for _, b in ipairs(bushes) do
   ball(b[1], -0.14 + b[3] * 0.25, b[2], b[3], b[4], M.Grass, false)
  end
  -- Accent low garden bollards with warm LED tips
  for _, sx in ipairs({-2.54, 2.54}) do
   p(sx, -0.22, -2.54, 0.24, 0.68, 0.24, P.slate, M.Metal, true)
   neon(sx, 0.16, -2.54, 0.18, 0.14, 0.18, P.amber)
  end

 elseif kind == 132 then -- Shipboard Cypress Tree (2x2x2 tall living tree + circular lounge bench)
  -- Circular base planter & soil mound
  cyl(0, -2.68, 0, 0.56, 5.28, P.slate, M.Metal, "Y", true)
  cyl(0, -2.36, 0, 0.14, 5.42, P.brass, M.Metal, "Y", false)
  cyl(0, -2.30, 0, 0.16, 4.18, P.bark, M.Ground, "Y", true)
  -- Circular wrap-around timber lounge bench segments around base
  for j = 0, 7 do
   local ang = j * 45
   local rad = math.rad(ang)
   tp(math.cos(rad) * 2.18, -2.12, math.sin(rad) * 2.18, 0.96, 0.22, 1.72, "8a5e3c", M.Wood, true, 0, -ang, 0)
   tp(math.cos(rad) * 2.18, -2.42, math.sin(rad) * 2.18, 0.72, 0.42, 0.32, P.ink, M.Metal, true, 0, -ang, 0)
  end
  -- Tall tapered living cypress trunk & upper branches
  cyl(0, -0.92, 0, 2.86, 0.84, P.bark, M.Wood, "Y", true)
  cyl(0, 0.86, 0, 1.92, 0.56, P.bark, M.Wood, "Y", true)
  -- Multi-tiered lush cypress foliage canopy reaching top of 2×2×2 cell
  local tiers = {{0.0, -0.04, 0.0, 2.58, "245e32"}, {-0.62, 0.62, 0.42, 1.96, "2e7840"}, {0.68, 0.74, -0.38, 1.88, "348846"}, {0.0, 1.48, 0.0, 2.02, "3ea052"}, {-0.34, 2.08, -0.24, 1.38, "52b862"}, {0.12, 2.48, 0.12, 0.98, "6ed072"}}
  for _, tr in ipairs(tiers) do
   ball(tr[1], tr[2], tr[3], tr[4], tr[5], M.Grass, false)
  end
  -- Overhead subtle uplight ring around trunk base
  neon(0, -2.22, -2.74, 1.82, 0.06, 0.08, P.green)
  neon(0, -2.22, 2.74, 1.82, 0.06, 0.08, P.green)

 elseif kind == 133 then -- Bonsai Glass Terrarium (1x1x1 glowing glass terrarium + mini sakura bonsai)
  -- Sleek cylindrical dark metal pedestal & brass collar
  cyl(0, -1.24, 0, 0.44, 2.08, P.slate, M.Metal, "Y", true)
  cyl(0, -0.98, 0, 0.14, 2.22, P.brass, M.Metal, "Y", false)
  cyl(0, -0.88, 0, 0.14, 1.92, "34703c", M.Grass, "Y", true)
  -- Mini bent sakura bonsai inside
  tp(-0.08, -0.52, 0.04, 0.24, 0.72, 0.24, P.bark, M.Wood, false, 14, 0, 18)
  tp(0.14, -0.06, -0.08, 0.18, 0.56, 0.18, P.bark, M.Wood, false, -16, 12, -26)
  ball(0.12, 0.26, -0.06, 0.88, P.sakura, M.Fabric, false)
  ball(-0.36, 0.18, 0.18, 0.66, P.rose, M.Fabric, false)
  ball(0.38, 0.04, 0.22, 0.56, P.white, M.Fabric, false)
  -- Glowing glass bell dome & brass halo grow-light lid
  glassBox(0, 0.06, 0, 1.96, 1.84, 1.96, P.glass, 0.70, true)
  p(0, 1.04, 0, 2.12, 0.18, 2.12, P.slate, M.Metal, true)
  neon(0, 0.92, 0, 1.72, 0.06, 1.72, P.sakura)
  neon(0, -0.90, 0, 2.04, 0.06, 2.04, P.cyan)

 -- === 134..140 LIVING INTERIOR, KITCHEN, ENTERTAINMENT & MULTI-DECK ===
 elseif kind == 134 then -- Galley Kitchenette (2x1x2 induction stove, sink, hood & espresso pot)
  basePad(5.76, 5.76, -1.32, 0.28, P.slate)
  -- L-shaped kitchen lower cabinetry along +Z and -X
  p(0, -0.58, 1.48, 5.42, 1.24, 2.04, P.slate, M.Metal, true)
  p(-1.68, -0.58, -0.82, 2.04, 1.24, 2.68, P.slate, M.Metal, true)
  -- Marble countertop slabs
  p(0, 0.12, 1.44, 5.56, 0.20, 2.24, "f0f3f4", M.Marble, true)
  p(-1.68, 0.12, -0.86, 2.24, 0.20, 2.76, "f0f3f4", M.Marble, true)
  -- Induction stove with glowing heating rings
  p(0.86, 0.24, 1.38, 2.12, 0.06, 1.42, P.ink, M.Glass, false)
  for _, rx in ipairs({0.36, 1.36}) do
   for _, rz in ipairs({1.02, 1.72}) do
    cyl(rx, 0.28, rz, 0.04, 0.48, P.red, M.Neon, "Y", false)
   end
  end
  -- Stainless sink & arched faucet on left wing
  p(-1.68, 0.22, -0.78, 1.18, 0.08, 1.48, P.ivory, M.Metal, false)
  p(-1.68, 0.26, -0.78, 0.96, 0.06, 1.24, P.water, M.Glass, false)
  p(-2.36, 0.48, -0.78, 0.12, 0.56, 0.12, P.ivory, M.Metal, false)
  p(-2.12, 0.74, -0.78, 0.52, 0.10, 0.12, P.ivory, M.Metal, false)
  -- Copper espresso pot & mug on rear counter
  cyl(-1.42, 0.54, 1.34, 0.62, 0.44, P.copper, M.Metal, "Y", false)
  cyl(-0.82, 0.40, 1.26, 0.34, 0.26, P.ivory, M.SmoothPlastic, "Y", false)
  -- Overhead range hood & warm under-cabinet LED strip
  p(0.86, 1.28, 1.68, 2.42, 0.36, 1.48, hull, M.Metal, true)
  p(0.86, 1.54, 2.02, 0.96, 0.36, 0.76, P.slate, M.Metal, false)
  neon(0.86, 1.08, 1.48, 2.04, 0.06, 0.10, P.amber)
  neon(0, 0.02, 0.34, 5.24, 0.06, 0.06, P.amber)

 elseif kind == 135 then -- Crew Dining Table (1x1x1 café table + twin bolted stools)
  -- Heavy bolted deck pedestal & glowing tabletop
  cyl(0, -1.32, 0, 0.28, 1.18, P.slate, M.Metal, "Y", true)
  cyl(0, -0.72, 0, 1.02, 0.34, hull, M.Metal, "Y", true)
  p(0, -0.14, 0, 1.98, 0.18, 1.42, P.ivory, M.Metal, true)
  neon(0, -0.24, 0, 1.88, 0.06, 1.32, P.amber)
  -- Two tiny coffee mugs & table napkin pad
  cyl(-0.46, 0.08, -0.18, 0.24, 0.22, P.amber, M.SmoothPlastic, "Y", false)
  cyl(0.48, 0.08, 0.16, 0.24, 0.22, P.cyan, M.SmoothPlastic, "Y", false)
  p(0, -0.02, 0, 0.56, 0.04, 0.42, P.brass, M.Metal, false)
  -- Twin bolted café stools on -Z and +Z
  for _, sz in ipairs({-1.12, 1.12}) do
   cyl(0, -1.30, sz, 0.24, 0.72, P.slate, M.Metal, "Y", true)
   cyl(0, -0.96, sz, 0.62, 0.20, P.brass, M.Metal, "Y", true)
   cyl(0, -0.58, sz, 0.18, 0.78, P.leather, M.Fabric, "Y", true)
  end

 elseif kind == 136 then -- Holo Cinema Screen (2x1x2 panoramic curved theater screen + soundbar)
  -- Base media console & subwoofer soundbar
  p(0, -1.26, 1.38, 5.42, 0.38, 1.62, P.slate, M.Metal, true)
  p(0, -0.96, 1.32, 4.92, 0.24, 0.78, P.ink, M.Metal, true)
  neon(0, -0.82, 0.92, 4.62, 0.08, 0.08, P.cyan)
  -- Triple-panel curved panoramic holographic screen
  p(0, 0.34, 1.72, 2.72, 2.28, 0.18, P.ink, M.Metal, true)
  neon(0, 0.34, 1.58, 2.52, 2.02, 0.06, "1b2448")
  tp(-1.92, 0.34, 1.36, 1.48, 2.24, 0.18, P.ink, M.Metal, true, 0, 26, 0)
  tp(1.92, 0.34, 1.36, 1.48, 2.24, 0.18, P.ink, M.Metal, true, 0, -26, 0)
  -- Vivid cinema nebula projection glow bands
  neon(-0.42, 0.56, 1.54, 1.42, 0.78, 0.05, P.violet)
  neon(0.68, 0.18, 1.54, 1.18, 0.52, 0.05, P.cyan)
  tp(-1.88, 0.34, 1.24, 1.24, 1.96, 0.05, P.sakura, M.Neon, false, 0, 26, 0)
  tp(1.88, 0.34, 1.24, 1.24, 1.96, 0.05, P.amber, M.Neon, false, 0, -26, 0)
  -- Theater perimeter LED strip & twin front floor speakers
  neon(0, 1.48, 1.62, 2.68, 0.08, 0.08, P.violet)
  for _, sx in ipairs({-2.36, 2.36}) do
   p(sx, -0.78, 0.88, 0.58, 1.12, 0.62, P.ink, M.Metal, true)
   cyl(sx, -0.58, 0.56, 0.08, 0.38, P.amber, M.Neon, "Z", false)
  end

 elseif kind == 137 then -- Holo-Chess Arcade (1x1x1 retro-cyberpunk arcade & holo-chess cabinet)
  -- Upright retro arcade cabinet body
  p(0, -0.22, 0.42, 2.18, 2.48, 1.72, P.slate, M.Metal, true)
  p(0, 1.18, 0.38, 2.24, 0.42, 1.88, hull, M.Metal, true)
  neon(0, 1.18, -0.58, 1.92, 0.24, 0.06, P.violet) -- glowing marquee
  -- Recessed CRT / holo screen + angled neon chessboard deck
  neon(0, 0.42, -0.44, 1.68, 1.02, 0.08, P.cyan)
  p(0, 0.42, -0.48, 1.48, 0.82, 0.05, P.ink, M.Glass, false)
  -- Control deck with glowing holo-chess grid, joysticks & buttons
  p(0, -0.26, -0.58, 2.08, 0.24, 0.92, P.ink, M.Metal, true)
  for _, gx in ipairs({-0.54, -0.18, 0.18, 0.54}) do
   neon(gx, -0.12, -0.62, 0.28, 0.04, 0.58, (gx > 0) and P.cyan or P.violet)
  end
  cyl(-0.78, -0.02, -0.68, 0.28, 0.10, P.ivory, M.Metal, "Y", false)
  ball(-0.78, 0.14, -0.68, 0.20, P.red, M.Neon, false)
  ball(0.78, -0.08, -0.58, 0.16, P.amber, M.Neon, false)
  -- Side neon trim rails
  for _, sx in ipairs({-1, 1}) do
   neon(sx * 1.10, -0.14, 0.32, 0.05, 2.32, 0.08, (sx < 0) and P.violet or P.cyan)
  end

 elseif kind == 138 then -- Medical Cryo-Pod (1x1x1 glowing emerald medbay healing pod + monitor)
  -- Sterile white armored base & top cap
  p(0, -1.28, 0, 2.68, 0.34, 2.68, "eef4f5", M.SmoothPlastic, true)
  p(0, 1.24, 0, 2.68, 0.36, 2.68, "eef4f5", M.SmoothPlastic, true)
  -- Vertical rear medical spine & glowing emerald cross beacon
  p(0, 0.0, 1.06, 2.28, 2.28, 0.52, hull, M.Metal, true)
  neon(0, 0.62, -0.02, 0.62, 0.16, 0.06, P.green)
  neon(0, 0.62, -0.02, 0.16, 0.62, 0.06, P.green)
  -- Cylindrical emerald healing chamber glass & warm core glow
  cyl(0, -0.02, 0.02, 2.18, 1.88, P.glass, M.Glass, "Y", true)
  local podGlow = cyl(0, -0.02, 0.02, 2.02, 1.18, P.green, M.Neon, "Y", false)
  setTrans(podGlow, 0.55)
  -- Top & bottom glowing containment rings
  cyl(0, -1.04, 0.02, 0.12, 2.02, P.green, M.Neon, "Y", false)
  cyl(0, 1.02, 0.02, 0.12, 2.02, P.green, M.Neon, "Y", false)
  -- Side diagnostic vitals monitor arm
  p(1.18, 0.24, -0.46, 0.12, 0.82, 0.68, P.slate, M.Metal, false)
  neon(1.12, 0.24, -0.48, 0.06, 0.58, 0.48, P.cyan)

 elseif kind == 139 then -- Panoramic Glass Wall (1x1x1 airtight floor-to-ceiling viewport wall)
  -- Top and bottom heavy armored airtight mullions along +Z plane
  p(0, -1.32, 0, 2.98, 0.34, 0.68, hull, M.Metal, true)
  p(0, 1.32, 0, 2.98, 0.34, 0.68, hull, M.Metal, true)
  -- Left and right slim reinforced side pillars
  for _, sx in ipairs({-1, 1}) do
   p(sx * 1.34, 0, 0, 0.30, 2.34, 0.58, P.slate, M.Metal, true)
   p(sx * 1.34, 0, -0.30, 0.14, 2.16, 0.08, P.brass, M.Metal, false)
  end
  -- Crystal-clear airtight armored viewport pane
  glassBox(0, 0, 0, 2.42, 2.34, 0.18, P.glass, 0.64, true)
  -- Subtle cyan airtight seal indicator strips
  neon(0, -1.12, -0.32, 2.38, 0.06, 0.06, P.cyan)
  neon(0, 1.12, -0.32, 2.38, 0.06, 0.06, P.cyan)

 elseif kind == 140 then -- Interior Deck Staircase (2x1x2 walkable multi-step staircase for multi-deck ships)
  -- Heavy under-stair steel base framing
  p(0, -1.38, 0, 5.76, 0.22, 5.76, P.ink, M.Metal, true)
  -- 6 crisp walkable wide treads ascending from -Z (bottom) to +Z (top)
  local steps = 6
  for s = 0, steps - 1 do
   local h = (s + 1) * (2.86 / steps)
   local d = 5.64 / steps
   local czStep = -2.82 + (s + 0.5) * d
   local cyStep = -1.42 + h * 0.5
   p(0, cyStep, czStep, 5.12, h, d + 0.04, P.slate, M.Metal, true)
   -- Non-slip brass tread edge + subtle amber LED step light
   p(0, -1.42 + h + 0.03, czStep - d * 0.44, 5.04, 0.06, 0.16, P.brass, M.Metal, false)
   neon(0, -1.42 + h + 0.02, czStep - d * 0.48, 4.42, 0.04, 0.05, P.amber)
  end
  -- Twin angled steel & cyan glass handrails on left and right
  for _, sx in ipairs({-1, 1}) do
   tp(sx * 2.66, 0.56, 0, 0.18, 0.18, 6.24, hull, M.Metal, true, 26, 0, 0)
   neon(sx * 2.66, 0.44, 0, 0.06, 0.06, 5.86, P.cyan)
   for _, sz in ipairs({-2.2, 0.0, 2.2}) do
    local postH = 1.65 + (sz + 2.2) * 0.36
    p(sx * 2.66, -1.36 + postH * 0.5, sz, 0.18, postH, 0.18, P.brass, M.Metal, true)
   end
  end

 elseif kind == 141 or kind == 142 then -- Drop-Down Boarding Ramp Door (2x2x1 / 3x2x1)
  local isHeavy = (kind == 142)
  local sx = isHeavy and 3 or 2
  local sy = 2
  local totalW = sx * CB.CELL
  local frameW = totalW - 0.04
  local jambW = isHeavy and 0.54 or 0.46
  local frameD = isHeavy and 1.56 or 1.38
  local sillD = isHeavy and 1.48 or 1.30
  local hingeY = -(sy * 1.5) + 0.2 -- -2.8

  -- Perimeter armored bulkhead frame (RampFrame: bottom sill, top lintel, left/right jambs)
  local sill = p(0, -2.74, 0, frameW, 0.50, sillD, P.slate, M.Metal, true)
  setName(sill, "RampFrame")
  local lintel = p(0, 2.74, 0, frameW, 0.50, sillD, P.slate, M.Metal, true)
  setName(lintel, "RampFrame")
  -- Top lintel status strip
  local topSeal = neon(0, 2.46, -(sillD * 0.5 + 0.02), frameW - jambW * 2 - 0.4, 0.07, 0.04, P.cyan)
  setName(topSeal, "DoorStatusLed")
  setAttr(topSeal, "DoorIndex", idx)

  local jambOffset = (totalW * 0.5) - (jambW * 0.5) - 0.02
  for _, s in ipairs({-1, 1}) do
   local jamb = p(s * jambOffset, 0, 0, jambW, 5.04, frameD, hull, M.Metal, true)
   setName(jamb, "RampFrame")
   local trim = p(s * jambOffset, 0, 0, jambW + 0.06, 5.04, 0.34, P.brass, M.Metal, false)
   setName(trim, "RampFrame")
   -- Stationary hinge knuckle blocks on lower sill corners
   local knuckle = cyl(s * (jambOffset - jambW * 0.72), hingeY, -(frameD * 0.34), 0.38, 0.36, P.ink, M.Metal, "X", false)
   setName(knuckle, "RampFrame")
   -- Amber/cyan status LEDs on both exterior (-Z) and interior (+Z) faces
   for _, sz in ipairs({-1, 1}) do
    local led = neon(s * jambOffset, 1.32, sz * (frameD * 0.5 + 0.03), isHeavy and 0.22 or 0.18, 0.86, 0.08, P.amber)
    setName(led, "DoorStatusLed")
    setAttr(led, "DoorIndex", idx)
   end
  end

  -- Helper to tag every piece of the downward-hinging boarding ramp door
  local function tagRamp(part)
   setName(part, "RampLeaf")
   setAttr(part, "DoorIndex", idx)
   setAttr(part, "RampPart", true)
   setAttr(part, "RampHingeLocalY", hingeY)
   return part
  end

  local leafW = totalW - jambW * 2 - 0.10
  local leafH = 4.92
  local leafD = isHeavy and 0.58 or 0.50

  -- Heavy hinged diamond-plate ramp door leaf
  local leaf = tagRamp(p(0, 0, 0, leafW, leafH, leafD, hull, M.DiamondPlate, true))
  setName(leaf, "RampLeaf")

  -- Armored center hinge axle bar
  tagRamp(cyl(0, hingeY, -(leafD * 0.5 + 0.06), leafW - 0.36, 0.24, P.brass, M.Metal, "X", false))

  -- Recessed amber hazard edge strips along left/right edges and top/bottom lips (both sides)
  for _, s in ipairs({-1, 1}) do
   for _, sz in ipairs({-1, 1}) do
    tagRamp(p(s * (leafW * 0.5 - 0.22), 0, sz * (leafD * 0.5 + 0.03), 0.28, leafH - 0.28, 0.05, P.amber, M.Metal, false))
    tagRamp(p(0, s * (leafH * 0.5 - 0.24), sz * (leafD * 0.5 + 0.03), leafW - 0.28, 0.30, 0.05, P.amber, M.Metal, false))
   end
  end

  -- Inner grip ribs (horizontal anti-slip boarding treads across +Z inner face)
  local ribCount = 6
  for r = 0, ribCount - 1 do
   local ry = -1.75 + r * 0.70
   tagRamp(p(0, ry, leafD * 0.5 + 0.05, leafW - 0.74, 0.14, 0.09, P.ink, M.Metal, false))
   tagRamp(neon(0, ry + 0.11, leafD * 0.5 + 0.04, leafW - 1.18, 0.04, 0.04, (r % 2 == 0) and P.amber or P.cyan))
  end

  -- Exterior heavy structural reinforcement ribs & cyan lock beacon (-Z face)
  for _, rx in ipairs(isHeavy and {-2.2, 0, 2.2} or {-1.15, 1.15}) do
   tagRamp(p(rx, 0, -(leafD * 0.5 + 0.04), 0.26, leafH - 0.88, 0.07, P.slate, M.Metal, false))
  end
  tagRamp(neon(0, 0.62, -(leafD * 0.5 + 0.05), isHeavy and 2.8 or 1.8, 0.12, 0.04, P.cyan))
  tagRamp(neon(0, -0.62, -(leafD * 0.5 + 0.05), isHeavy and 2.8 or 1.8, 0.12, 0.04, P.amber))

 -- === 143..149 TIERED DRILLS & HIGH-SPEED ENGINES ===
 elseif kind == 143 then -- Rotary Auger Drill (1x1x2 starter-friendly)
  -- Armored rear mount housing & conveyor port
  p(0, 0, 2.22, 2.74, 2.74, 1.38, hull, M.Metal, true)
  p(0, 0, 1.48, 2.48, 2.26, 0.28, P.slate, M.Metal, true)
  for _, s in ipairs({-1, 1}) do
   p(s * 1.24, 0, 1.82, 0.28, 1.62, 1.96, P.brass, M.Metal, true)
   neon(s * 1.30, 0.54, 0.88, 0.10, 0.18, 0.56, P.amber)
  end
  conveyorPort(0, 0, 2.94, "+Z", 0.86)
  -- Long tapered helical auger shaft along -Z
  cyl(0, 0, 0.42, 1.68, 2.12, P.ink, M.Metal, "Z", true)
  local rings = {
   {0.82, 0.28, 2.24, P.brass},
   {0.28, 0.28, 2.02, P.copper},
   {-0.24, 0.26, 1.82, hull},
   {-0.74, 0.26, 1.60, P.copper},
   {-1.22, 0.24, 1.38, P.brass},
   {-1.66, 0.24, 1.12, P.ink},
   {-2.06, 0.22, 0.86, P.copper},
   {-2.42, 0.22, 0.62, hull},
  }
  for i, r in ipairs(rings) do
   cyl(0, 0, r[1], r[2], r[3], r[4], M.Metal, "Z", true)
   if i % 2 == 1 then
    neon(0, 0, r[1], r[3] * 0.68, r[3] * 0.68, 0.06, P.amber)
   end
  end
  -- Glowing rotary carbide tip
  local tip = cyl(0, 0, -2.74, 0.46, 0.42, P.amber, M.Neon, "Z", false)
  setAttr(tip, "DrillTip", true)

 elseif kind == 144 then -- Twin-Bore Industrial Drill (2x1x2)
  -- Heavy twin-nacelle crossbar chassis
  p(0, 0, 2.18, 5.76, 2.78, 1.48, hull, M.Metal, true)
  p(0, 0, 1.40, 5.44, 2.42, 0.30, P.slate, M.Metal, true)
  p(0, 0, 2.18, 1.42, 2.86, 1.62, P.brass, M.Metal, true)
  neon(0, 1.24, 1.22, 3.84, 0.14, 0.10, P.cyan)
  conveyorPort(-1.5, 0, 2.94, "+Z", 0.90)
  conveyorPort(1.5, 0, 2.94, "+Z", 0.90)
  -- Twin counter-rotating cyan industrial auger drums
  for _, sx in ipairs({-1.52, 1.52}) do
   cyl(sx, 0, 0.28, 2.08, 2.28, P.ink, M.Metal, "Z", true)
   cyl(sx, 0, -0.58, 0.34, 2.38, P.cyan, M.Neon, "Z", false)
   cyl(sx, 0, -1.08, 0.68, 1.98, P.copper, M.Metal, "Z", true)
   cyl(sx, 0, -1.68, 0.56, 1.54, hull, M.Metal, "Z", true)
   cyl(sx, 0, -2.14, 0.40, 1.08, P.brass, M.Metal, "Z", true)
   local tip = cyl(sx, 0, -2.58, 0.52, 0.58, P.cyan, M.Neon, "Z", false)
   setAttr(tip, "DrillTip", true)
   -- Side armor cooling fins
   for _, sy in ipairs({-1, 1}) do
    p(sx, sy * 1.18, -0.18, 0.48, 0.22, 2.48, P.slate, M.Metal, true)
   end
  end

 elseif kind == 145 then -- Thermal Plasma Lance (1x1x3)
  -- Heavy emitter base & heatsink spine
  p(0, 0, 3.58, 2.82, 2.82, 1.68, hull, M.Metal, true)
  p(0, 0, 2.38, 2.46, 2.46, 0.72, P.slate, M.Metal, true)
  conveyorPort(0, 0, 4.44, "+Z", 0.88)
  -- Long plasma containment rail & copper induction coils
  for _, s in ipairs({-1, 1}) do
   p(s * 0.96, 0, -0.32, 0.36, 1.24, 5.12, P.slate, M.Metal, true)
   p(0, s * 0.96, -0.32, 1.24, 0.36, 5.12, P.ink, M.Metal, true)
   neon(s * 1.16, 0, -0.32, 0.08, 0.24, 4.62, P.red)
  end
  local coreGlass = cyl(0, 0, -0.52, 4.92, 1.18, P.glass, M.Glass, "Z", false)
  setTrans(coreGlass, 0.50)
  cyl(0, 0, -0.52, 4.78, 0.56, P.red, M.Neon, "Z", false)
  for _, rz in ipairs({1.3, 0.2, -0.9, -2.0, -3.1}) do
   cyl(0, 0, rz, 0.26, 1.78, P.copper, M.Metal, "Z", false)
   cyl(0, 0, rz - 0.16, 0.10, 1.56, P.amber, M.Neon, "Z", false)
  end
  -- Focusing emitter ring & lance tip
  cyl(0, 0, -3.72, 0.42, 1.38, P.brass, M.Metal, "Z", true)
  local tip = cyl(0, 0, -4.18, 0.62, 0.48, P.red, M.Neon, "Z", false)
  setAttr(tip, "DrillTip", true)

 elseif kind == 146 then -- Seismic Core Excavator (2x2x2)
  -- Colossal armored excavator chassis
  p(0, 0, 1.82, 5.84, 5.84, 2.28, hull, M.Metal, true)
  p(0, 0, 0.56, 5.56, 5.56, 0.42, P.slate, M.Metal, true)
  for _, sx in ipairs({-1, 1}) do
   for _, sy in ipairs({-1, 1}) do
    -- Four corner shock-absorber pistons
    p(sx * 2.48, sy * 2.48, -0.46, 0.92, 0.92, 2.48, P.ink, M.Metal, true)
    cyl(sx * 2.48, sy * 2.48, -1.68, 0.64, 0.72, P.brass, M.Metal, "Z", true)
    neon(sx * 2.48, sy * 2.48, -2.02, 0.46, 0.46, 0.12, P.amber)
   end
  end
  -- Huge central boring drum with pulsing amber seismic rings
  cyl(0, 0, -0.38, 2.12, 4.48, P.ink, M.Metal, "Z", true)
  cyl(0, 0, -0.92, 0.34, 4.68, P.amber, M.Neon, "Z", false)
  cyl(0, 0, -1.52, 0.88, 3.84, P.copper, M.Metal, "Z", true)
  cyl(0, 0, -2.14, 0.56, 2.92, hull, M.Metal, "Z", true)
  -- Quad heavy excavator claw teeth
  for j = 0, 3 do
   local t = math.rad(j * 90 + 45)
   tp(math.cos(t) * 1.62, math.sin(t) * 1.62, -2.18, 0.56, 0.56, 1.32, P.brass, M.Metal, true, 0, 0, j * 90 + 45)
  end
  local tip = cyl(0, 0, -2.62, 0.52, 1.48, P.amber, M.Neon, "Z", false)
  setAttr(tip, "DrillTip", true)
  conveyorPort(-1.5, -1.5, 2.94, "+Z", 0.94)
  conveyorPort(1.5, -1.5, 2.94, "+Z", 0.94)
  conveyorPort(2.94, -1.5, 1.5, "+X", 0.88)
  conveyorPort(-2.94, -1.5, 1.5, "-X", 0.88)

 elseif kind == 147 then -- Quantum Singularity Extractor (2x2x3)
  -- Deep containment housing
  p(0, 0, 3.18, 5.84, 5.84, 2.52, hull, M.Metal, true)
  p(0, 0, 1.72, 5.42, 5.42, 0.52, P.slate, M.Metal, true)
  -- Glass containment chamber enclosing floating violet singularity core
  local chamber = cyl(0, 0, -0.32, 3.68, 3.84, P.glass, M.Glass, "Z", false)
  setTrans(chamber, 0.56)
  local sing = ball(0, 0, -0.32, 2.18, P.violet, M.Neon, false)
  setName(sing, "ReactorCore")
  ball(0, 0, -0.32, 1.18, P.white, M.Neon, false)
  -- Four converging quantum focus pylons
  for j = 0, 3 do
   local t = math.rad(j * 90 + 45)
   local px, py = math.cos(t) * 2.48, math.sin(t) * 2.48
   p(px, py, -0.78, 0.78, 0.78, 5.12, P.slate, M.Metal, true)
   p(px, py, -0.78, 0.88, 0.88, 0.42, P.brass, M.Metal, false)
   neon(px * 0.88, py * 0.88, -1.42, 0.18, 0.18, 3.84, P.violet)
  end
  -- Triple magnetic aperture rings along -Z
  for _, rz in ipairs({0.68, -1.28, -3.12}) do
   cyl(0, 0, rz, 0.34, 4.38, P.brass, M.Metal, "Z", true)
   cyl(0, 0, rz - 0.20, 0.14, 3.92, P.violet, M.Neon, "Z", false)
  end
  local tip = cyl(0, 0, -4.08, 0.74, 1.72, P.violet, M.Neon, "Z", false)
  setAttr(tip, "DrillTip", true)
  conveyorPort(-1.5, -1.5, 4.44, "+Z", 0.94)
  conveyorPort(1.5, -1.5, 4.44, "+Z", 0.94)
  conveyorPort(2.94, -1.5, 3.0, "+X", 0.90)
  conveyorPort(-2.94, -1.5, 3.0, "-X", 0.90)

 elseif kind == 148 then -- Hyper-Ion Drive (2x2x2)
  thrusterCluster(2, 2, 2, P.cyan, false, true)
  -- Extra quad magnetic induction collars & armored side fairings
  for _, rz in ipairs({-1.1, 0.0, 1.1}) do
   cyl(0, 0, rz, 0.22, 5.64, P.brass, M.Metal, "Z", false)
   cyl(0, 0, rz + 0.14, 0.10, 5.42, P.cyan, M.Neon, "Z", false)
  end
  for _, sx in ipairs({-1, 1}) do
   p(sx * 2.74, 0, -0.18, 0.36, 2.42, 4.86, hull, M.Metal, true)
   neon(sx * 2.94, 0, 0.56, 0.08, 0.32, 3.24, P.cyan)
  end
  for _, sx in ipairs({-1.5, 1.5}) do
   cyl(sx, -1.5, -2.74, 0.40, 1.18, P.slate, M.Metal, "Z", true)
   conveyorPort(sx, -1.5, -2.94, "-Z", 0.92)
   cyl(sx, 2.54, -1.5, 0.80, 1.12, P.slate, M.Metal, "Y", true)
   conveyorPort(sx, 2.94, -1.5, "+Y", 0.88)
  end

 elseif kind == 149 then -- Nova Antimatter Thruster (3x3x3)
  thrusterCluster(3, 3, 3, P.violet, false, true)
  -- Colossal tilted antimatter magnetic stabilizer fins & brass gimbal torus
  cyl(0, 0, -1.1, 0.56, 8.64, P.brass, M.Metal, "Z", false)
  cyl(0, 0, 1.4, 0.42, 8.32, P.slate, M.Metal, "Z", false)
  cyl(0, 0, 2.6, 0.26, 7.82, P.violet, M.Neon, "Z", false)
  for j = 0, 5 do
   local t = math.rad(j * 60)
   local fx, fy = math.cos(t) * 3.88, math.sin(t) * 3.88
   local fin = tp(fx, fy, 0.36, 0.48, 1.48, 6.42, P.slate, M.Metal, true, 0, 0, j * 60)
   setName(fin, "AntimatterRing")
   neon(fx * 1.04, fy * 1.04, 1.38, 0.16, 0.26, 4.12, P.violet)
  end
  cyl(0, 0, -4.12, 0.64, 1.52, P.slate, M.Metal, "Z", true)
  conveyorPort(0, 0, -4.44, "-Z", 1.04)
  cyl(0, 4.14, 0, 0.60, 1.28, P.slate, M.Metal, "Y", true)
  conveyorPort(0, 4.44, 0, "+Y", 0.98)
  cyl(4.14, 0, 0, 0.60, 1.28, P.slate, M.Metal, "X", true)
  conveyorPort(4.44, 0, 0, "+X", 0.98)
  cyl(-4.14, 0, 0, 0.60, 1.28, P.slate, M.Metal, "X", true)
  conveyorPort(-4.44, 0, 0, "-X", 0.98)

 elseif kind == 150 then -- Phantom Smuggler Drive (2x2x2)
  thrusterCluster(2, 2, 2, "ff3b6b", true, false)
  for _, sx in ipairs({-1, 1}) do
   p(sx * 2.55, 0, 0, 0.55, 3.6, 5.2, P.ink, M.Metal, true)
   neon(sx * 2.86, 0, 0.4, 0.1, 0.35, 3.8, "ff3b6b")
  end
  cyl(0, 0, -2.74, 0.48, 1.8, P.slate, M.Metal, "Z", true)
  conveyorPort(-1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(1.5, -1.5, -2.94, "-Z", 0.92)

 elseif kind == 151 then -- Rift Warp Core (3x2x3)
  thrusterCluster(3, 2, 3, "c84bff", false, true)
  cyl(0, 0, 0, 1.2, 6.2, "c84bff", M.Neon, "Z", false)
  for _, sx in ipairs({-1, 1}) do
   p(sx * 3.8, 0, 0, 0.9, 4.2, 6.8, P.ink, M.Metal, true)
   neon(sx * 4.28, 0.8, 0, 0.12, 0.24, 5.4, "ff3b6b")
   neon(sx * 4.28, -0.8, 0, 0.12, 0.24, 5.4, "c84bff")
  end
  conveyorPort(0, -1.5, -4.44, "-Z", 1.0)
  conveyorPort(0, 2.94, 0, "+Y", 1.0)

 elseif kind == 152 then -- Contraband Void Drill (2x2x3)
  p(0, 0, 1.4, 4.8, 4.4, 5.2, P.ink, M.Metal, true)
  cyl(0, 0, -2.2, 2.8, 2.9, P.slate, M.Metal, "Z", true)
  cyl(0, 0, -3.5, 1.6, 1.9, "ff3b6b", M.Neon, "Z", true)
  for _, sx in ipairs({-1.5, 1.5}) do
   neon(sx, 1.6, -0.6, 0.22, 0.22, 4.6, "c84bff")
   conveyorPort(sx, 1.5, 4.44, "+Z", 0.96)
  end
  conveyorPort(-1.5, -1.5, 4.44, "+Z", 0.92)

 elseif kind == 153 then -- Smuggler Stealth Hold (3x2x3)
  p(0, 0, 0, 8.6, 5.6, 8.6, P.ink, M.Metal, true)
  p(0, 2.55, 0, 8.8, 0.4, 8.8, P.slate, M.Metal, false)
  neon(0, 1.8, -4.34, 6.8, 0.18, 0.1, "c84bff")
  neon(0, 1.8, 4.34, 6.8, 0.18, 0.1, "ff3b6b")
  conveyorPort(0, -1.5, -4.44, "-Z", 1.0)
  conveyorPort(0, -1.5, 4.44, "+Z", 1.0)
  conveyorPort(-4.44, -1.5, 0, "-X", 1.0)
  conveyorPort(4.44, -1.5, 0, "+X", 1.0)

 elseif kind == 154 then -- Overclocked Void Reactor (2x2x2)
  cyl(0, 0, 0, 4.8, 4.6, P.ink, M.Metal, "Y", true)
  cyl(0, 0.4, 0, 0.8, 5.1, "ff3b6b", M.Neon, "Y", false)
  cyl(0, -0.8, 0, 0.8, 5.1, "c84bff", M.Neon, "Y", false)
  ball(0, 0, 0, 2.2, "ff3b6b", M.Neon)
  conveyorPort(-1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(1.5, -1.5, 2.94, "+Z", 0.92)

 elseif kind == 155 then -- Black-Market Railcannon (2x2x3)
  p(0, -0.4, 1.6, 4.8, 3.6, 5.2, P.ink, M.Metal, true)
  p(-0.9, 0.2, -1.8, 0.8, 1.1, 4.8, P.slate, M.Metal, true)
  p(0.9, 0.2, -1.8, 0.8, 1.1, 4.8, P.slate, M.Metal, true)
  cyl(0, 0.2, -2.2, 4.4, 0.52, "ff3b6b", M.Neon, "Z", false)
  neon(0, 0.9, -1.8, 0.16, 0.16, 4.8, "c84bff")
  conveyorPort(-1.5, -1.5, 4.44, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 4.44, "+Z", 0.92)

 -- === 156..169 TIER III–V EXPANSION ===
 elseif kind == 156 then -- Coffee Roaster Tier III (2x2x1)
  basePad(5.76, 2.76, -2.72, 0.52, hull)
  for _, sx in ipairs({-1.38, 1.38}) do
   cyl(sx, -0.22, -0.06, 3.88, 2.24, P.copper, M.Metal, "Y", true)
   cyl(sx, -1.18, -0.06, 0.24, 2.42, P.brass, M.Metal, "Y", false)
   cyl(sx, 0.72, -0.06, 0.24, 2.42, P.brass, M.Metal, "Y", false)
   neon(sx, -0.22, -1.24, 1.12, 0.22, 0.12, P.amber)
  end
  p(0, 2.04, -0.06, 5.42, 0.56, 2.48, P.slate, M.Metal, true)
  neon(0, 2.38, -0.06, 4.62, 0.12, 0.36, P.amber)
  conveyorPort(-1.5, -1.5, 1.44, "+Z", 0.90)
  conveyorPort(1.5, -1.5, 1.44, "+Z", 0.90)
  conveyorPort(2.94, -1.5, 0, "+X", 0.88)
  conveyorPort(-2.94, -1.5, 0, "-X", 0.88)

 elseif kind == 157 then -- Coffee Roaster Tier IV (2x2x2)
  basePad(5.76, 5.76, -2.72, 0.52, hull)
  for _, sx in ipairs({-1.45, 1.45}) do
   cyl(sx, -0.18, 0, 4.02, 2.38, P.slate, M.Metal, "Y", true)
   cyl(sx, 0.92, 0, 0.26, 2.58, P.brass, M.Metal, "Y", false)
   cyl(sx, -1.18, 0, 0.26, 2.58, P.brass, M.Metal, "Y", false)
   neon(sx, -0.18, -1.28, 1.24, 0.28, 0.14, P.violet)
  end
  p(0, -0.18, 1.82, 4.82, 3.68, 1.56, P.ink, M.Metal, true)
  p(0, 2.12, 0, 5.62, 0.62, 5.62, hull, M.Metal, true)
  neon(0, 2.48, -2.28, 4.42, 0.14, 0.26, P.violet)
  conveyorPort(-1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(-1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(2.94, -1.5, 1.5, "+X", 0.88)
  conveyorPort(-2.94, -1.5, 1.5, "-X", 0.88)

 elseif kind == 158 then -- Coffee Roaster Tier V (Void) (2x2x2)
  basePad(5.76, 5.76, -2.72, 0.52, P.ink)
  for _, sx in ipairs({-1.45, 1.45}) do
   cyl(sx, -0.12, 0, 4.18, 2.44, P.ink, M.Metal, "Y", true)
   cyl(sx, 0.86, 0, 0.24, 2.68, "ff3b6b", M.Neon, "Y", false)
   cyl(sx, -1.10, 0, 0.24, 2.68, "c84bff", M.Neon, "Y", false)
  end
  ball(0, 0.12, 0, 1.86, "ff3b6b", M.Neon, false)
  p(0, 2.22, 0, 5.68, 0.58, 5.68, P.slate, M.Metal, true)
  neon(0, 2.56, 0, 4.82, 0.12, 0.42, "ff3b6b")
  conveyorPort(-1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(-1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(2.94, -1.5, -1.5, "+X", 0.88)
  conveyorPort(-2.94, -1.5, -1.5, "-X", 0.88)

 elseif kind == 159 then -- Coffee Infuser Tier III (2x2x1)
  basePad(5.76, 2.76, -2.72, 0.52, hull)
  for _, sx in ipairs({-1.36, 1.36}) do
   glassBox(sx, -0.18, -0.06, 2.02, 3.62, 1.92, P.glass, 0.46, true)
   cyl(sx, -0.18, -0.06, 2.62, 1.34, P.cyan, M.Neon, "Y", false)
   cyl(sx, 1.72, -0.06, 0.34, 2.24, P.brass, M.Metal, "Y", true)
  end
  p(0, 2.18, -0.06, 5.42, 0.48, 2.48, hull, M.Metal, true)
  neon(0, 2.46, -0.06, 4.42, 0.10, 0.34, P.cyan)
  conveyorPort(-1.5, -1.5, 1.44, "+Z", 0.90)
  conveyorPort(1.5, -1.5, 1.44, "+Z", 0.90)
  conveyorPort(2.94, -1.5, 0, "+X", 0.88)
  conveyorPort(-2.94, -1.5, 0, "-X", 0.88)

 elseif kind == 160 then -- Coffee Infuser Tier IV (2x2x2)
  basePad(5.76, 5.76, -2.72, 0.52, hull)
  for _, sx in ipairs({-1.45, 1.45}) do
   glassBox(sx, -0.12, 0, 2.18, 3.92, 4.18, P.glass, 0.48, true)
   cyl(sx, -0.12, 0, 3.04, 1.56, P.violet, M.Neon, "Y", false)
   cyl(sx, 1.88, 0, 0.36, 2.38, P.brass, M.Metal, "Y", true)
  end
  p(0, 2.24, 0, 5.62, 0.58, 5.62, hull, M.Metal, true)
  neon(0, 2.58, -2.28, 4.42, 0.12, 0.28, P.violet)
  conveyorPort(-1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(-1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(2.94, -1.5, 1.5, "+X", 0.88)
  conveyorPort(-2.94, -1.5, 1.5, "-X", 0.88)

 elseif kind == 161 then -- Coffee Infuser Tier V (Void) (2x2x2)
  basePad(5.76, 5.76, -2.72, 0.52, P.ink)
  for _, sx in ipairs({-1.45, 1.45}) do
   glassBox(sx, -0.12, 0, 2.18, 4.02, 4.18, "2e1848", 0.38, true)
   cyl(sx, -0.12, 0, 3.12, 1.52, "c84bff", M.Neon, "Y", false)
   cyl(sx, 0.42, 0, 0.22, 2.18, "ff3b6b", M.Neon, "Y", false)
  end
  ball(0, 0.24, 0, 1.92, "c84bff", M.Neon, false)
  p(0, 2.28, 0, 5.68, 0.56, 5.68, P.slate, M.Metal, true)
  neon(0, 2.60, 0, 4.82, 0.12, 0.42, "c84bff")
  conveyorPort(-1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(-1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(2.94, -1.5, -1.5, "+X", 0.88)
  conveyorPort(-2.94, -1.5, -1.5, "-X", 0.88)

 elseif kind == 162 then -- Battery Tier IV (2x2x2)
  basePad(5.76, 5.76, -2.72, 0.56, hull)
  p(0, 2.48, 0, 5.56, 0.52, 5.56, P.ink, M.Metal, true)
  for _, sx in ipairs({-1.45, 1.45}) do
   for _, sz in ipairs({-1.45, 1.45}) do
    p(sx, -0.06, sz, 2.24, 4.62, 2.24, P.ink, M.Metal, true)
    setName(neon(sx, -0.06, sz > 0 and sz + 1.14 or sz - 1.14, 0.44, 3.68, 0.12, P.green), "BatteryGlow")
    setName(neon(sx > 0 and sx + 1.14 or sx - 1.14, -0.06, sz, 0.12, 3.68, 0.44, P.green), "BatteryGlow")
   end
  end
  p(0, 2.82, 0, 4.62, 0.14, 0.42, P.brass, M.Metal, false)
  setName(neon(0, 2.82, 0, 3.62, 0.10, 0.18, P.green), "BatteryGlow")

 elseif kind == 163 then -- O2 Tank Tier III (2x2x1)
  basePad(5.76, 2.76, -2.72, 0.52, hull)
  for _, sx in ipairs({-1.42, 1.42}) do
   cyl(sx, -0.04, 0, 4.48, 2.28, P.ivory, M.Metal, "Y", true)
   for _, gy in ipairs({-1.48, 0, 1.48}) do
    cyl(sx, gy, 0, 0.24, 2.42, P.o2, M.Neon, "Y", false)
   end
   cyl(sx, 2.34, 0, 0.34, 1.72, P.brass, M.Metal, "Y", true)
  end
  p(0, 0, 0, 5.42, 0.92, 1.88, P.slate, M.Metal, true)
  conveyorPort(-1.5, -1.5, 1.44, "+Z", 0.90)
  conveyorPort(1.5, -1.5, 1.44, "+Z", 0.90)
  conveyorPort(-1.5, -1.5, -1.44, "-Z", 0.90)
  conveyorPort(1.5, -1.5, -1.44, "-Z", 0.90)
  conveyorPort(2.94, -1.5, 0, "+X", 0.88)
  conveyorPort(-2.94, -1.5, 0, "-X", 0.88)

 elseif kind == 164 then -- O2 Tank Tier IV (2x2x2)
  basePad(5.76, 5.76, -2.72, 0.52, hull)
  p(0, 2.48, 0, 5.56, 0.52, 5.56, hull, M.Metal, true)
  for _, sx in ipairs({-1.45, 1.45}) do
   for _, sz in ipairs({-1.45, 1.45}) do
    cyl(sx, -0.04, sz, 4.62, 2.18, P.ivory, M.Metal, "Y", true)
    cyl(sx, -1.18, sz, 0.26, 2.32, P.o2, M.Neon, "Y", false)
    cyl(sx, 1.12, sz, 0.26, 2.32, P.o2, M.Neon, "Y", false)
   end
  end
  neon(0, 2.78, 0, 4.42, 0.12, 0.36, P.o2)
  conveyorPort(-1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(-1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(2.94, -1.5, 1.5, "+X", 0.88)
  conveyorPort(-2.94, -1.5, 1.5, "-X", 0.88)

 elseif kind == 165 then -- Fuel Tank Tier III (2x2x1)
  basePad(5.76, 2.76, -2.72, 0.52, hull)
  for _, sx in ipairs({-1.42, 1.42}) do
   cyl(sx, -0.04, 0, 4.48, 2.28, P.slate, M.Metal, "Y", true)
   for _, gy in ipairs({-1.48, 0, 1.48}) do
    cyl(sx, gy, 0, 0.24, 2.42, P.amber, M.Neon, "Y", false)
   end
   cyl(sx, 2.34, 0, 0.34, 1.72, P.brass, M.Metal, "Y", true)
  end
  p(0, 0, 0, 5.42, 0.92, 1.88, P.ink, M.Metal, true)
  conveyorPort(-1.5, -1.5, 1.44, "+Z", 0.90)
  conveyorPort(1.5, -1.5, 1.44, "+Z", 0.90)
  conveyorPort(-1.5, -1.5, -1.44, "-Z", 0.90)
  conveyorPort(1.5, -1.5, -1.44, "-Z", 0.90)
  conveyorPort(2.94, -1.5, 0, "+X", 0.88)
  conveyorPort(-2.94, -1.5, 0, "-X", 0.88)

 elseif kind == 166 then -- Fuel Tank Tier IV (2x2x2)
  basePad(5.76, 5.76, -2.72, 0.52, hull)
  p(0, 2.48, 0, 5.56, 0.52, 5.56, hull, M.Metal, true)
  for _, sx in ipairs({-1.45, 1.45}) do
   for _, sz in ipairs({-1.45, 1.45}) do
    cyl(sx, -0.04, sz, 4.62, 2.18, P.slate, M.Metal, "Y", true)
    cyl(sx, -1.18, sz, 0.26, 2.32, P.amber, M.Neon, "Y", false)
    cyl(sx, 1.12, sz, 0.26, 2.32, P.amber, M.Neon, "Y", false)
   end
  end
  neon(0, 2.78, 0, 4.42, 0.12, 0.36, P.amber)
  conveyorPort(-1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(1.5, -1.5, 2.94, "+Z", 0.92)
  conveyorPort(-1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(1.5, -1.5, -2.94, "-Z", 0.92)
  conveyorPort(2.94, -1.5, 1.5, "+X", 0.88)
  conveyorPort(-2.94, -1.5, 1.5, "-X", 0.88)

 elseif kind == 167 then -- Shield Tier III (2x2x2)
  basePad(5.76, 5.76, -2.72, 0.62, hull)
  p(0, 2.48, 0, 5.36, 0.48, 5.36, P.ink, M.Metal, true)
  for _, sx in ipairs({-1.95, 1.95}) do
   for _, sz in ipairs({-1.95, 1.95}) do
    p(sx, -0.10, sz, 0.86, 4.68, 0.86, P.slate, M.Metal, true)
    neon(sx * 1.12, -0.10, sz * 1.12, 0.18, 3.62, 0.18, P.violet)
   end
  end
  cyl(0, -1.12, 0, 0.34, 4.18, P.brass, M.Metal, "Y", false)
  cyl(0, 0.86, 0, 0.34, 4.18, P.violet, M.Neon, "Y", false)
  ball(0, -0.06, 0, 2.52, P.violet, M.Neon, false)

 elseif kind == 168 then -- Shield Tier IV (2x2x2)
  basePad(5.76, 5.76, -2.72, 0.62, hull)
  p(0, 2.48, 0, 5.46, 0.48, 5.46, P.ink, M.Metal, true)
  for _, sx in ipairs({-2.05, 2.05}) do
   for _, sz in ipairs({-2.05, 2.05}) do
    p(sx, -0.10, sz, 0.92, 4.72, 0.92, P.slate, M.Metal, true)
    neon(sx * 1.10, -0.10, sz * 1.10, 0.22, 3.92, 0.22, P.cyan)
   end
  end
  cyl(0, -1.24, 0, 0.36, 4.48, P.cyan, M.Neon, "Y", false)
  cyl(0, 0, 0, 0.36, 4.82, P.brass, M.Metal, "Y", false)
  cyl(0, 1.24, 0, 0.36, 4.48, P.cyan, M.Neon, "Y", false)
  ball(0, 0, 0, 2.86, P.cyan, M.Neon, false)

 elseif kind == 169 then -- Shield Tier V (Void) (2x2x2)
  basePad(5.76, 5.76, -2.72, 0.62, P.ink)
  p(0, 2.48, 0, 5.56, 0.52, 5.56, P.ink, M.Metal, true)
  for _, sx in ipairs({-2.05, 2.05}) do
   for _, sz in ipairs({-2.05, 2.05}) do
    p(sx, -0.10, sz, 0.96, 4.76, 0.96, P.slate, M.Metal, true)
    neon(sx * 1.10, -0.10, sz * 1.10, 0.24, 4.02, 0.24, "ff3b6b")
   end
  end
  cyl(0, -1.16, 0, 0.42, 4.72, "ff3b6b", M.Neon, "Y", false)
  cyl(0, 0.04, 0, 0.42, 5.04, "c84bff", M.Neon, "Y", false)
  cyl(0, 1.22, 0, 0.42, 4.72, "ff3b6b", M.Neon, "Y", false)
  ball(0, 0, 0, 3.12, "ff3b6b", M.Neon, false)

 else
  -- Safe fallback for any unexpected ID
  p(0, 0, 0, 2.8, 2.8, 2.8, hull, M.Metal, true)
 end
end

-- Kid-friendly plain-English 1-line descriptions for ALL 149 blocks
local FRIENDLY_DESC_MAP = {
 [1] = "Strong ship wall!", [2] = "Pilot cockpit seat!", [3] = "Tier I thruster (300 speed)!",
 [4] = "Helps your ship turn!", [5] = "Helps your ship brake!", [6] = "Tier I air tank (+120 O2)!",
 [7] = "Tier I fuel tank (+80 Fuel)!", [8] = "Tier I cargo hold (+100 kg)!", [9] = "Legacy mining drill!",
 [10] = "Tier I battery (150 kWh)!", [11] = "Tier I power generator (+18/s)!", [12] = "Seat for a friend!",
 [13] = "Tier I roaster (x1 batch)!", [14] = "Tier I infuser (x1 batch)!", [15] = "Bright ship spotlight!",
 [16] = "Extra-tough ship wing!", [17] = "Tier I shield (20% shield)!",
 [18] = "Light hull block!", [19] = "Sloped hull block!", [20] = "Corner hull block!",
 [21] = "Super-strong armor wall!", [22] = "Strong sloped armor!", [23] = "Strong corner armor!",
 [24] = "Clear ship window!", [25] = "Strong glass roof!", [26] = "Walkable metal floor!",
 [27] = "Walk-through hallway!", [28] = "Stairs to go up!", [29] = "Ladder to climb!",
 [30] = "Skywalk floor!", [31] = "Inner room wall!", [32] = "Air-tight ship door!",
 [33] = "Giant hangar gate!", [34] = "Small landing foot!", [35] = "Heavy landing leg!",
 [36] = "Light metal frame!", [37] = "Tiny battery cell!", [38] = "Tier II battery (450 kWh)!",
 [39] = "Tier III battery (1000 kWh)!", [40] = "Big solar wing!", [41] = "Burns fuel for power!",
 [42] = "Tier II generator (+50/s)!", [43] = "Tier III generator (+150/s)!", [44] = "Tier IV generator (+320/s)!",
 [45] = "Mega antimatter core!", [46] = "Power switch box!",
 [47] = "Tiny ion engine (300 speed)", [48] = "Tier II thruster (380 speed)!",
 [49] = "Big ion engine (400 speed)", [50] = "Tier III thruster (480 speed)!",
 [51] = "Big plasma drive (450 speed)", [52] = "Tier IV thruster (600 speed)!",
 [53] = "Tiny brake jet!", [54] = "Strong brake jet!",
 [55] = "Side turn jet!", [56] = "Strong turn gyro!", [57] = "Mega turn gyro!", [58] = "Space jump drive!",
 [59] = "Open captain chair!", [60] = "Armored bridge cockpit!", [61] = "Gunner turret seat!",
 [62] = "Engineer seat!", [63] = "Crew bench seat!", [64] = "Sleep & heal bed!",
 [65] = "3D star map desk!", [66] = "Big bridge table!", [67] = "Onboard espresso bar!", [68] = "Suit & cabin light!",
 [69] = "Tier I cannon!", [70] = "Tier II cannon!", [71] = "Tier IV railgun cannon!", [72] = "Tier III plasma cannon!",
 [73] = "Homing missile pod!", [74] = "Tier I ball turret!", [75] = "Tier III twin turret!", [76] = "Tier IV rail turret!",
 [77] = "Tier II laser turret!", [78] = "Stores extra ammo!", [79] = "Finds nearby ships!", [80] = "Tier II shield (35% shield)!",
 [81] = "Walk on ship floor!", [82] = "Fills room with air!", [83] = "Makes fresh air!",
 [84] = "Small air bottle!", [85] = "Tier II O2 tank (+350 O2)!", [86] = "Small fuel cell!", [87] = "Tier II fuel tank (+250 Fuel)!",
 [88] = "Spots air leaks!", [89] = "Big ore drill!", [90] = "Mining laser beam!", [91] = "Turns ore to metal bars!",
 [92] = "Small cargo box!", [93] = "Giant cargo box!", [94] = "Tier II roaster (x3 batch)!", [95] = "Tier II infuser (x3 batch)!",
 [96] = "Links two ships!", [97] = "Click button trigger!", [98] = "Motion sensor!", [99] = "Auto timer gate!", [100] = "Flashing alert siren!",
 [101] = "Connects pipes straight!", [102] = "Turns pipes 90 degrees!", [103] = "Splits pipe 3 ways!",
 [104] = "Connects 6 pipes!", [105] = "Sorts pipe items!",
 [106] = "Glowing LED trim light!", [107] = "Mini pink blossom tree!", [108] = "Glowing space-coffee poster!",
 [109] = "Comfy ship armchair!", [110] = "Locker for suits & mugs!",
 [111] = "Big cozy corner sofa!", [112] = "Glowing 3D star table!", [113] = "Big indoor blossom dome!",
 [114] = "Fancy coffee shop bar!", [115] = "Soft glowing floor rug!",
 [116] = "Small box (+20 kg cargo)!", [117] = "Storage shelf (+25 kg cargo)!", [118] = "Tier II cargo hold (+250 kg)!",
 [119] = "Tier III cargo hold (+500 kg)!", [120] = "Tier IV cargo hold (+1000 kg)!", [121] = "Chilled bean vault (+35 kg)!",
 [122] = "Warm ship shower stall!", [123] = "Flushable space toilet!", [124] = "Light-up sink & mirror!",
 [125] = "Bubbly space hot tub!", [126] = "Double-decker crew bed!", [127] = "Big cozy captain bed!",
 [128] = "Potted green fern plant!", [129] = "Wall of fresh green herbs!", [130] = "Bamboo stalks & lantern!",
 [131] = "Indoor garden with plants!", [132] = "Tall indoor tree & bench!", [133] = "Mini tree in a glass jar!",
 [134] = "Mini kitchen & coffee pot!", [135] = "Cafe table with 2 stools!", [136] = "Big curved movie screen!",
 [137] = "Fun space arcade game!", [138] = "Glowing healing bed pod!", [139] = "Tall airtight glass wall!",
 [140] = "Wide stairs between decks!",
 [141] = "Drop-down ship door!", [142] = "Giant drop-down ramp!",
 [143] = "Tier I drill (no tool needed!)", [144] = "Tier II twin drill (+25% beans!)",
 [145] = "Tier III plasma lance (+50% beans!)", [146] = "Giant crater excavator!",
 [147] = "Tier IV extractor (+75% beans!)", [148] = "Hyper-Ion drive (450 speed!)",
 [149] = "Fastest drive (520 speed!)",
 [150] = "Smuggled void drive (680 speed!)",
 [151] = "Tier V Void warp core (960 speed!)",
 [152] = "Tier V Void drill (+125% beans!)",
 [153] = "Tier V Void hold (+2000 kg cargo!)",
 [154] = "Tier V Void reactor (+1200 kWh, +800/s!)",
 [155] = "Tier V Void railcannon (320 DMG!)",
 [156] = "Tier III roaster (x6 batch!)",
 [157] = "Tier IV roaster (x12 batch!)",
 [158] = "Tier V Void roaster (x25 batch!)",
 [159] = "Tier III infuser (x6 batch!)",
 [160] = "Tier IV infuser (x12 batch!)",
 [161] = "Tier V Void infuser (x25 batch!)",
 [162] = "Tier IV battery vault (2400 kWh!)",
 [163] = "Tier III O2 tank (+750 O2!)",
 [164] = "Tier IV O2 vault (+1500 O2!)",
 [165] = "Tier III fuel tank (+550 Fuel!)",
 [166] = "Tier IV fuel vault (+1200 Fuel!)",
 [167] = "Tier III shield gen (50% shield!)",
 [168] = "Tier IV shield core (65% shield!)",
 [169] = "Tier V Void shield (85% shield!)",
}

function CB.friendlyDesc(kind)
 local d = FRIENDLY_DESC_MAP[kind]
 if d then return d end
 local spec = byId[kind]
 if not spec then return "Useful ship part!" end
 if type(spec.desc) == "string" and spec.desc ~= "" then return spec.desc end
 local r = spec.role
 if r == "engine" then return "Makes your ship fly fast!"
 elseif r == "drill" then return "Mines rocks & coffee beans!"
 elseif r == "cargo" then return "Stores ore & coffee beans!"
 elseif r == "pipe" then return "Connects machines together!"
 elseif r == "decor" then return "Fun ship decoration!"
 elseif r == "weapon" or r == "turret" then return "Space ship blaster!"
 elseif r == "shield" then return "Protects your ship!"
 end
 return "Useful ship building block!"
end

-- === UNIVERSAL 3D VIEWPORTFRAME PREVIEW RENDERERS ===
local function vpSetupLighting(vp)
 vp.Ambient = Color3.fromRGB(185, 205, 220)
 vp.LightColor = Color3.fromRGB(255, 245, 230)
 vp.LightDirection = Vector3.new(-1, -1.2, -1)
end

local function vpFrameCamera(vp, wm, dirVec)
 local mn, mx
 for _, ch in ipairs(wm:GetDescendants()) do
  if ch:IsA("BasePart") then
   local cfPart = ch.CFrame
   local h = ch.Size * 0.5
   for _, sx in ipairs({-1, 1}) do
    for _, sy in ipairs({-1, 1}) do
     for _, sz in ipairs({-1, 1}) do
      local c = cfPart * V(sx * h.X, sy * h.Y, sz * h.Z)
      if not mn then
       mn, mx = c, c
      else
       mn = V(math.min(mn.X, c.X), math.min(mn.Y, c.Y), math.min(mn.Z, c.Z))
       mx = V(math.max(mx.X, c.X), math.max(mx.Y, c.Y), math.max(mx.Z, c.Z))
      end
     end
    end
   end
  end
 end
 if not mn then mn, mx = V(-1, -1, -1), V(1, 1, 1) end
 local center = (mn + mx) * 0.5
 local sz = mx - mn
 local rad = math.max(0.8, math.sqrt(sz.X * sz.X + sz.Y * sz.Y + sz.Z * sz.Z) * 0.5)
 local cam = Instance.new("Camera")
 cam.FieldOfView = 34
 local dv = dirVec or V(0.82, 0.56, -0.92)
 local dLen = math.sqrt(dv.X * dv.X + dv.Y * dv.Y + dv.Z * dv.Z)
 if dLen > 1e-4 then dv = dv / dLen end
 local dist = (rad / math.sin(math.rad(17))) * 1.06
 cam.CFrame = CFrame.lookAt(center + dv * dist, center)
 cam.Parent = vp
 vp.CurrentCamera = cam
end

local function vpMakePart(wm, sz, pos, hex, mat, shape, rx, ry, rz, trans)
 local p = Instance.new("Part")
 p.Anchored = true
 p.CanCollide = false
 p.CanQuery = false
 p.CanTouch = false
 p.CastShadow = false
 p.Size = sz
 p.Color = C3(hex or P.cyan)
 p.Material = mat or M.Metal
 if shape and Enum.PartType[shape] then p.Shape = Enum.PartType[shape] end
 if trans then p.Transparency = trans end
 p.CFrame = CF(pos) * CFA(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
 p.Parent = wm
 return p
end

function CB.renderPreview(vp, kind)
 if not hasRoblox or not vp then return end
 for _, ch in ipairs(vp:GetChildren()) do ch:Destroy() end
 vpSetupLighting(vp)
 local wm = Instance.new("WorldModel")
 wm.Parent = vp
 local function partFn(dx, dy, dz, w, h, d, hex, mat)
  local a = Instance.new("Part")
  a.Anchored = true
  a.CanCollide = false
  a.CanQuery = false
  a.CanTouch = false
  a.CastShadow = false
  a.Size = V(math.max(0.04, w), math.max(0.04, h), math.max(0.04, d))
  a.Color = C3(hex or P.steel)
  a.Material = mat or M.Metal
  a.CFrame = CF(dx, dy, dz)
  a.Parent = wm
  return a
 end
 pcall(CB.sculpt, kind, 0, 0, 0, 0, partFn, {index = 1})
 vpFrameCamera(vp, wm, V(0.82, 0.56, -0.92))
end

function CB.renderItemPreview(vp, itemType, itemKey)
 if not hasRoblox or not vp then return end
 for _, ch in ipairs(vp:GetChildren()) do ch:Destroy() end
 vpSetupLighting(vp)
 local wm = Instance.new("WorldModel")
 wm.Parent = vp
 local k = tostring(itemKey or "")
 if itemType == "tool" then
  if k == "pickaxe" then
   vpMakePart(wm, V(0.24, 2.2, 0.24), V(0, -0.1, 0), "8b5a2b", M.Wood, nil, 0, 0, -25)
   vpMakePart(wm, V(1.6, 0.34, 0.34), V(-0.36, 0.78, 0), P.steel, M.Metal, nil, 0, 0, -25)
   vpMakePart(wm, V(0.55, 0.22, 0.26), V(-1.05, 0.42, 0), P.amber, M.Neon, nil, 0, 0, 15)
   vpMakePart(wm, V(0.55, 0.22, 0.26), V(0.32, 1.05, 0), P.amber, M.Metal, nil, 0, 0, -55)
  elseif k == "drill1" then
   vpMakePart(wm, V(0.8, 0.8, 1.4), V(0, 0, 0.3), P.steel, M.Metal)
   vpMakePart(wm, V(0.95, 0.14, 0.14), V(0, 0, -0.38), P.cyan, M.Neon)
   vpMakePart(wm, V(0.9, 0.58, 0.58), V(0, 0, -0.82), P.cyan, M.Metal, "Cylinder", 0, 90, 0)
   vpMakePart(wm, V(0.45, 0.32, 0.32), V(0, 0, -1.35), P.cyan, M.Neon, "Cylinder", 0, 90, 0)
  elseif k == "drill2" then
   vpMakePart(wm, V(1.0, 0.9, 1.45), V(0, 0, 0.35), P.slate, M.Metal)
   vpMakePart(wm, V(0.22, 0.22, 1.5), V(-0.38, 0.06, -0.65), P.amber, M.Metal)
   vpMakePart(wm, V(0.22, 0.22, 1.5), V(0.38, 0.06, -0.65), P.amber, M.Metal)
   vpMakePart(wm, V(0.36, 0.36, 1.15), V(0, 0, -0.78), "ff8a34", M.Neon, "Cylinder", 0, 90, 0)
  else -- drill3
   vpMakePart(wm, V(1.1, 1.0, 1.4), V(0, 0, 0.35), "1d1b2c", M.Metal)
   vpMakePart(wm, V(0.18, 1.35, 1.35), V(0, 0, -0.35), P.violet, M.Neon, "Cylinder", 0, 90, 0, 0.25)
   vpMakePart(wm, V(0.14, 1.05, 1.05), V(0, 0, -0.92), P.cyan, M.Neon, "Cylinder", 0, 90, 0, 0.2)
   vpMakePart(wm, V(0.65, 0.65, 0.65), V(0, 0, -0.75), P.violet, M.Neon, "Ball")
  end
 elseif itemType == "consumable" then
  if k == "CyberEspresso" then
   vpMakePart(wm, V(1.4, 0.88, 0.88), V(0, 0, 0), P.steel, M.Metal, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.28, 0.92, 0.92), V(0, 0.1, 0), P.cyan, M.Neon, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.12, 0.78, 0.78), V(0, 0.72, 0), P.ivory, M.Metal, "Cylinder", 0, 0, 90)
  elseif k == "MedGelCoffee" then
   vpMakePart(wm, V(1.3, 0.9, 0.9), V(0, 0, 0), "eef5f0", M.SmoothPlastic, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.22, 1.02, 1.02), V(0, 0.65, 0), P.green, M.Metal, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.42, 0.14, 0.08), V(0, 0.05, -0.46), P.green, M.Neon)
   vpMakePart(wm, V(0.14, 0.42, 0.08), V(0, 0.05, -0.46), P.green, M.Neon)
  elseif k == "CaramelEnergyBar" then
   vpMakePart(wm, V(1.65, 0.42, 0.88), V(0, 0, 0), "b57234", M.SmoothPlastic, nil, 10, -18, 12)
   vpMakePart(wm, V(1.70, 0.16, 0.92), V(0, 0.06, 0), P.amber, M.Neon, nil, 10, -18, 12)
  elseif k == "NitroColdBrew" then
   vpMakePart(wm, V(1.25, 0.85, 0.85), V(0, -0.18, 0), P.violet, M.Glass, "Cylinder", 0, 0, 90, 0.18)
   vpMakePart(wm, V(0.55, 0.46, 0.46), V(0, 0.65, 0), P.violet, M.Neon, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.22, 0.56, 0.56), V(0, 0.95, 0), P.steel, M.Metal, "Cylinder", 0, 0, 90)
  elseif k == "CoffeePizza" then
   vpMakePart(wm, V(1.5, 0.24, 1.3), V(0, -0.05, 0), "e2a452", M.SmoothPlastic, nil, 18, 0, 0)
   vpMakePart(wm, V(1.32, 0.12, 1.12), V(0, 0.08, -0.05), "ffd166", M.SmoothPlastic, nil, 18, 0, 0)
   for _, off in ipairs({{-0.32, -0.18}, {0.28, -0.12}, {-0.02, 0.22}}) do
    vpMakePart(wm, V(0.10, 0.34, 0.34), V(off[1], 0.16, off[2]), "8b3a2e", M.SmoothPlastic, "Cylinder", 18, 0, 90)
   end
  elseif k == "VoidEspresso" then
   vpMakePart(wm, V(1.35, 0.86, 0.86), V(0, 0, 0), P.ink, M.Metal, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.32, 0.92, 0.92), V(0, 0.08, 0), "ff3b6b", M.Neon, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.14, 0.80, 0.80), V(0, 0.72, 0), "c84bff", M.Neon, "Cylinder", 0, 0, 90)
  elseif k == "SmugglerStim" then
   vpMakePart(wm, V(1.55, 0.56, 0.56), V(0, 0, 0), P.ink, M.Metal, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.45, 0.62, 0.62), V(0, 0.15, 0), "c84bff", M.Neon, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.28, 0.62, 0.62), V(0, -0.35, 0), "ff3b6b", M.Neon, "Cylinder", 0, 0, 90)
  else -- CoffeeBurger
   vpMakePart(wm, V(0.45, 1.4, 1.4), V(0, -0.45, 0), "d99748", M.SmoothPlastic, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.26, 1.45, 1.45), V(0, -0.15, 0), "4f2c1f", M.SmoothPlastic, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.10, 1.48, 1.48), V(0, 0.03, 0), "ffcf56", M.SmoothPlastic, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.12, 1.50, 1.50), V(0, 0.13, 0), P.green, M.SmoothPlastic, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.55, 1.38, 1.38), V(0, 0.42, 0), "e3a354", M.SmoothPlastic, "Cylinder", 0, 0, 90)
  end
 elseif itemType == "suit" then
  local tier = tonumber(itemKey) or 1
  local acc = tier==2 and P.green or tier==3 and P.amber or tier==4 and P.violet or P.cyan
  local shell = tier==2 and "dce6e0" or tier==3 and "36302a" or tier==4 and "221e30" or "e6e3d8"
  -- Sculpted EVA helmet + visor + life-support O2 backpack
  vpMakePart(wm, V(1.12, 1.18, 1.14), V(0, 0.42, -0.04), shell, M.SmoothPlastic, "Ball")
  vpMakePart(wm, V(0.92, 0.62, 0.52), V(0, 0.46, -0.42), acc, M.Glass, "Ball", 0, 0, 0, 0.12)
  vpMakePart(wm, V(0.96, 0.12, 0.14), V(0, 0.72, -0.44), acc, M.Neon)
  vpMakePart(wm, V(0.86, 0.24, 0.86), V(0, -0.14, 0), P.brass, M.Metal, "Cylinder", 0, 0, 90)
  vpMakePart(wm, V(1.06, 1.02, 0.56), V(0, -0.68, 0.04), shell, M.SmoothPlastic)
  vpMakePart(wm, V(0.32, 0.92, 0.32), V(-0.24, -0.62, 0.48), acc, M.Metal, "Cylinder", 0, 0, 90)
  vpMakePart(wm, V(0.32, 0.92, 0.32), V(0.24, -0.62, 0.48), acc, M.Metal, "Cylinder", 0, 0, 90)
  vpMakePart(wm, V(0.18, 0.14, 0.10), V(0, -0.58, -0.28), acc, M.Neon)
 elseif itemType == "bot" then
  vpMakePart(wm, V(1.15, 1.15, 1.15), V(0, 0.1, 0), P.ivory, M.SmoothPlastic, "Ball")
  vpMakePart(wm, V(0.92, 0.42, 0.5), V(0, 0.12, -0.42), P.ink, M.SmoothPlastic)
  vpMakePart(wm, V(0.24, 0.16, 0.1), V(-0.22, 0.14, -0.68), P.cyan, M.Neon)
  vpMakePart(wm, V(0.24, 0.16, 0.1), V(0.22, 0.14, -0.68), P.cyan, M.Neon)
  vpMakePart(wm, V(0.26, 0.46, 0.46), V(-0.68, -0.05, 0), P.brass, M.Metal, "Cylinder")
  vpMakePart(wm, V(0.26, 0.46, 0.46), V(0.68, -0.05, 0), P.brass, M.Metal, "Cylinder")
  vpMakePart(wm, V(0.08, 0.52, 0.08), V(0, 0.85, 0), P.steel, M.Metal)
  vpMakePart(wm, V(0.20, 0.20, 0.20), V(0, 1.14, 0), P.amber, M.Neon, "Ball")
 else -- commodity / coffeeGrades
  if k == "Ore" then
   vpMakePart(wm, V(1.25, 1.05, 1.15), V(0, -0.1, 0), P.slate, M.Slate)
   vpMakePart(wm, V(0.42, 0.85, 0.42), V(-0.35, 0.45, -0.18), P.ore, M.Neon, nil, -18, 12, 22)
   vpMakePart(wm, V(0.36, 0.72, 0.36), V(0.32, 0.38, 0.22), P.cyan, M.Neon, nil, 15, -20, -24)
   vpMakePart(wm, V(0.32, 0.62, 0.32), V(0.08, 0.55, -0.32), P.ore, M.Neon, nil, 22, 8, -8)
  elseif k == "RefinedAlloy" then
   vpMakePart(wm, V(1.55, 0.38, 0.78), V(0, -0.25, 0.18), "92b8cc", M.Metal)
   vpMakePart(wm, V(1.45, 0.36, 0.72), V(0, -0.25, -0.58), "b4d6e8", M.Metal)
   vpMakePart(wm, V(1.45, 0.36, 0.72), V(0, 0.14, -0.20), "d6efff", M.Metal)
   vpMakePart(wm, V(1.30, 0.08, 0.12), V(0, 0.34, -0.20), P.cyan, M.Neon)
  elseif string.find(k, "Raw$") or k == "Coffee" then
   local bagCol = k=="JavaRaw" and "7ea87b" or k=="CryoRaw" and "6ea8c9" or k=="PyroRaw" and "b55b45" or k=="AetherRaw" and "58b58a" or k=="AlbaRaw" and "c28c5c" or "b88a5d"
   local dotCol = k=="JavaRaw" and P.green or k=="CryoRaw" and "6ce4ff" or k=="PyroRaw" and "ff5c38" or k=="AetherRaw" and "48f5a8" or k=="AlbaRaw" and P.amber or "6f4528"
   vpMakePart(wm, V(1.25, 1.35, 1.05), V(0, -0.1, 0), bagCol, M.Fabric)
   vpMakePart(wm, V(1.32, 0.18, 1.12), V(0, 0.35, 0), P.brass, M.Metal)
   for _, off in ipairs({{-0.26, 0.62, -0.15}, {0.22, 0.66, 0.12}, {0.0, 0.72, -0.02}}) do
    vpMakePart(wm, V(0.34, 0.24, 0.24), V(off[1], off[2], off[3]), dotCol, M.SmoothPlastic, "Ball")
   end
  elseif string.find(k, "Roasted") then
   local gCol = k=="JavaRoasted" and P.green or k=="CryoRoasted" and "6ce4ff" or k=="PyroRoasted" and "ff5c38" or k=="AetherRoasted" and "48f5a8" or k=="AlbaRoasted" and "ff8a34" or P.amber
   vpMakePart(wm, V(1.45, 1.05, 1.05), V(0, -0.05, 0), P.copper, M.Metal, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.38, 1.10, 1.10), V(0, 0.02, 0), gCol, M.Neon, "Cylinder", 0, 0, 90, 0.22)
   vpMakePart(wm, V(0.22, 1.16, 1.16), V(0, 0.68, 0), P.brass, M.Metal, "Cylinder", 0, 0, 90)
  elseif string.find(k, "Ground") then
   local gCol = k=="JavaGround" and "66f5d5" or k=="CryoGround" and "a8f3ff" or k=="PyroGround" and "ff7c4d" or k=="AetherGround" and "98ffcf" or P.cyan
   vpMakePart(wm, V(1.35, 1.08, 1.08), V(0, -0.05, 0), P.glass, M.Glass, "Cylinder", 0, 0, 90, 0.28)
   vpMakePart(wm, V(0.75, 0.92, 0.92), V(0, -0.25, 0), "4e2c1a", M.SmoothPlastic, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.16, 1.12, 1.12), V(0, 0.18, 0), gCol, M.Neon, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.22, 1.14, 1.14), V(0, 0.68, 0), P.ink, M.Metal, "Cylinder", 0, 0, 90)
  else -- Infused / Super Coffee
   local gCol = k=="AlbaInfused" and "ff8a5b" or k=="JavaInfused" and "38e8c6" or k=="CryoInfused" and "c6f9ff" or k=="PyroInfused" and "ff5c38" or k=="AetherInfused" and "ffe47a" or P.violet
   local ringCol = k=="JavaInfused" and P.violet or k=="AetherInfused" and "48f5a8" or k=="PyroInfused" and "ffaa55" or gCol
   vpMakePart(wm, V(1.05, 1.05, 1.05), V(0, -0.15, 0), gCol, M.Neon, "Ball", 0, 0, 0, 0.1)
   vpMakePart(wm, V(0.45, 0.45, 0.45), V(0, 0.55, 0), P.steel, M.Metal, "Cylinder", 0, 0, 90)
   vpMakePart(wm, V(0.12, 1.55, 1.55), V(0, -0.12, 0), ringCol, M.Neon, "Cylinder", 18, 0, 90, 0.35)
   vpMakePart(wm, V(0.22, 0.58, 0.58), V(0, 0.85, 0), P.amber, M.Metal, "Cylinder", 0, 0, 90)
  end
 end
 vpFrameCamera(vp, wm, V(0.78, 0.48, -1.05))
end

return CB
