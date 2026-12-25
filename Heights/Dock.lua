local D={}
local pl=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local prompts=game:GetService("ProximityPromptService")
local cas=game:GetService("ContextActionService")
local rep=game:GetService("ReplicatedStorage")
local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local ice,white,gold,red="84f5ed","eef1e8","ffb967","ff6758"
local amber,green,ghostRed,brass,sakura="ffb971","66e896","ff5a52","d99242","ff9ed2"
local edit,travel=false,false
local editMeta=nil

local CB
local TITAN_FEE,TITAN_BONUS_PCT=25000,25
do
 local ok,org=pcall(function() return require(rep:WaitForChild("Origins",3)) end)
 if ok and type(org)=="table" and type(org.titanYard)=="table" then
  if type(org.titanYard.leaseFee)=="number" then TITAN_FEE=org.titanYard.leaseFee end
  if type(org.titanYard.marketBonus)=="number" then TITAN_BONUS_PCT=math.round((org.titanYard.marketBonus-1)*100) end
 end
end
local function fmtCoins(num)
 local s=tostring(math.floor(tonumber(num) or 0))
 return (s:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function loadCapitalBlocks()
 if CB then return CB end
 local ok,mod=pcall(function()
  return require(rep:WaitForChild("CapitalBlocks",10))
 end)
 if ok and type(mod)=="table" and type(mod.blocks)=="table" and type(mod.categories)=="table" then
  CB=mod
 end
 return CB
end

local FALLBACK_CATS={
 {id="Structure",label="HULL & DOORS",short="HULL",color="84f5ed"},
 {id="Power",label="POWER & REACTORS",short="PWR",color="66e896"},
 {id="Propulsion",label="PROPULSION & WARP",short="PROP",color="ffb967"},
 {id="Command",label="BRIDGE & CREW",short="CMD",color="84f5ed"},
 {id="Weapons",label="WEAPONS & SHIELDS",short="WPN",color="ff6758"},
 {id="Life",label="LIFE & PRESSURIZATION",short="LIFE",color="7ec8e3"},
 {id="Industry",label="MINING & INDUSTRY",short="IND",color="d2a97e"},
 {id="Logic",label="LOGIC & ALARMS",short="LOG",color="c6a4ff"},
}

local FALLBACK_BLOCKS={
 {id=1,name="Hull plate",cat="Structure",sx=1,sy=1,sz=1,airtight=true,accent="a8d5e5"},
 {id=2,name="Cockpit",cat="Command",sx=1,sy=2,sz=1,role="helm",conveyor=true,accent="84f5ed"},
 {id=3,name="Reactor",cat="Propulsion",sx=1,sy=1,sz=1,role="engine",accent="84f5ed"},
 {id=4,name="Gyroscope",cat="Propulsion",sx=1,sy=1,sz=1,role="gyro",accent="84f5ed"},
 {id=5,name="Retro thruster",cat="Propulsion",sx=1,sy=1,sz=1,role="retro",accent="ffb967"},
 {id=6,name="O2 tank",cat="Life",sx=1,sy=1,sz=1,role="o2",accent="7ec8e3"},
 {id=7,name="Fuel tank",cat="Life",sx=1,sy=1,sz=1,role="fuel",accent="ffb967"},
 {id=8,name="Cargo pod",cat="Industry",sx=1,sy=1,sz=1,role="cargo",conveyor=true,accent="c0743f"},
 {id=9,name="Mining drill",cat="Industry",sx=1,sy=1,sz=1,role="drill",requiresTool=4,conveyor=true,accent="68ede7"},
 {id=10,name="Battery pack",cat="Power",sx=1,sy=1,sz=1,role="battery",accent="66e896"},
 {id=11,name="Solar generator",cat="Power",sx=1,sy=1,sz=1,role="generator",accent="66e896"},
 {id=12,name="Crew seat",cat="Command",sx=1,sy=1,sz=1,role="crewSeat",accent="84f5ed"},
 {id=13,name="Coffee roaster",cat="Industry",sx=1,sy=1,sz=1,role="roaster",conveyor=true,accent="ffb971"},
 {id=14,name="Grinder & infuser",cat="Industry",sx=1,sy=1,sz=1,role="infuser",conveyor=true,accent="c6a4ff"},
 {id=15,name="Spotlight array",cat="Logic",sx=1,sy=1,sz=1,role="spotlight",accent="66e896"},
 {id=16,name="Armor wing",cat="Structure",sx=1,sy=1,sz=1,accent="a8d5e5"},
 {id=17,name="Shield capacitor",cat="Weapons",sx=1,sy=1,sz=1,role="shield",accent="c6a4ff"},
 {id=18,name="Micro Hull Tile",cat="Structure",sx=1,sy=1,sz=1,scale="micro",airtight=true,accent="84f5ed"},
 {id=32,name="Pressurized Airlock Door",cat="Structure",sx=1,sy=2,sz=1,role="door",airtight=true,accent="84f5ed"},
 {id=34,name="Small Landing Gear",cat="Structure",sx=1,sy=1,sz=1,scale="micro",role="landingGear",accent="ffb967"},
 {id=101,name="Conveyor Pipe Straight",cat="Industry",sx=1,sy=1,sz=1,scale="micro",role="pipe",conveyor=true,isPipe=true,accent="ffb967"},
 {id=102,name="Conveyor Pipe Elbow 90°",cat="Industry",sx=1,sy=1,sz=1,scale="micro",role="pipe",conveyor=true,isPipe=true,accent="ffb967"},
 {id=103,name="Conveyor Pipe T-Junction",cat="Industry",sx=1,sy=1,sz=1,scale="micro",role="pipe",conveyor=true,isPipe=true,accent="ffb967"},
 {id=104,name="Conveyor 6-Way Hub",cat="Industry",sx=1,sy=1,sz=1,scale="micro",role="pipe",conveyor=true,isPipe=true,accent="ffb967"},
 {id=105,name="Conveyor Sorter / Valve",cat="Industry",sx=1,sy=1,sz=1,scale="micro",role="pipe",conveyor=true,isPipe=true,accent="84f5ed"},
 {id=106,name="Neon Accent Strip",cat="Command",sx=1,sy=1,sz=1,scale="micro",role="decor",isDecor=true,decorSize="1×1",accent="84f5ed"},
 {id=107,name="Sakura Bonsai Pod",cat="Command",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="ff9ed2"},
 {id=108,name="Holo Art Frame",cat="Command",sx=1,sy=1,sz=1,scale="micro",role="decor",isDecor=true,decorSize="1×1",accent="c6a4ff"},
 {id=109,name="Crew Lounge Chair",cat="Command",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="ffb971"},
 {id=110,name="Wall Gear Locker",cat="Command",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="84f5ed"},
 {id=111,name="Captain's Lounge Sofa",cat="Command",sx=2,sy=1,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="ffb971"},
 {id=112,name="Holo Galaxy Table",cat="Command",sx=2,sy=1,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="84f5ed"},
 {id=113,name="Zen Sakura Bio-Dome",cat="Command",sx=2,sy=2,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="ff9ed2"},
 {id=114,name="Espresso Lounge Bar",cat="Command",sx=2,sy=1,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="ffb971"},
 {id=115,name="Starlight Deck Rug",cat="Command",sx=2,sy=1,sz=2,scale="micro",role="decor",isDecor=true,decorSize="2×2",accent="c6a4ff"},
 {id=116,name="Modular Storage Crate",cat="Industry",sx=1,sy=1,sz=1,scale="standard",role="cargo",conveyor=true,isStorage=true,decorSize="1×1",accent="b47455"},
 {id=117,name="Overhead Cargo Rack",cat="Industry",sx=1,sy=1,sz=1,scale="standard",role="cargo",conveyor=true,isStorage=true,decorSize="1×1",accent="ffb967"},
 {id=118,name="Heavy Vault Container",cat="Industry",sx=2,sy=1,sz=2,scale="large",role="cargo",conveyor=true,isStorage=true,decorSize="2×2",accent="ffb967"},
 {id=119,name="Mega Bulk Cargo Silo",cat="Industry",sx=2,sy=2,sz=2,scale="large",role="cargo",conveyor=true,isStorage=true,decorSize="2×2",accent="b47455"},
 {id=120,name="Titan Freight Hold",cat="Industry",sx=3,sy=2,sz=3,scale="large",role="cargo",conveyor=true,isStorage=true,decorSize="3×3",accent="84f5ed"},
 {id=121,name="Cryo Coffee Vault",cat="Industry",sx=1,sy=1,sz=1,scale="standard",role="cargo",conveyor=true,isStorage=true,decorSize="1×1",accent="7ec8e3"},
 {id=122,name="Space Shower Cabin",cat="Command",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="8fd6f2"},
 {id=123,name="Zero-G Vacuum Toilet",cat="Command",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="7ec8e3"},
 {id=124,name="Vanity Sink & Mirror",cat="Command",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="fff1d6"},
 {id=125,name="Luxury Spa Jacuzzi",cat="Command",sx=2,sy=1,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="56c7e8"},
 {id=126,name="Crew Bunk Bed",cat="Command",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="ffb967"},
 {id=127,name="Captain's Queen Bed",cat="Command",sx=2,sy=1,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="ffb7d5"},
 {id=128,name="Potted Tropical Fern",cat="Life",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="66e896"},
 {id=129,name="Vertical Hydro-Herb Wall",cat="Life",sx=1,sy=1,sz=1,scale="micro",role="decor",isDecor=true,decorSize="1×1",accent="66e896"},
 {id=130,name="Bamboo Zen Planter",cat="Life",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="66e896"},
 {id=131,name="Botanical Garden Bed",cat="Life",sx=2,sy=1,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="66e896"},
 {id=132,name="Shipboard Cypress Tree",cat="Life",sx=2,sy=2,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="66e896"},
 {id=133,name="Bonsai Glass Terrarium",cat="Life",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="ffb7d5"},
 {id=134,name="Galley Kitchenette",cat="Command",sx=2,sy=1,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="ffb967"},
 {id=135,name="Crew Dining Table",cat="Command",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="bcc5bf"},
 {id=136,name="Holo Cinema Screen",cat="Command",sx=2,sy=1,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="c6a4ff"},
 {id=137,name="Holo-Chess Arcade",cat="Command",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="c6a4ff"},
 {id=138,name="Medical Cryo-Pod",cat="Life",sx=1,sy=1,sz=1,scale="standard",role="decor",isDecor=true,decorSize="1×1",accent="66e896"},
 {id=139,name="Panoramic Glass Wall",cat="Structure",sx=1,sy=1,sz=1,scale="micro",role="decor",isDecor=true,decorSize="1×1",airtight=true,accent="8fd6f2"},
 {id=140,name="Interior Deck Staircase",cat="Structure",sx=2,sy=1,sz=2,scale="large",role="decor",isDecor=true,decorSize="2×2",accent="ffb967"},
 {id=141,name="Drop-Down Boarding Ramp",cat="Structure",sx=2,sy=2,sz=1,scale="large",role="rampDoor",airtight=true,decorSize="2×2",accent="ffb967"},
 {id=142,name="Heavy Hangar Ramp Gate",cat="Structure",sx=3,sy=2,sz=1,scale="large",role="rampDoor",airtight=true,decorSize="3×2",accent="ffb967"},
 {id=143,name="Rotary Auger Drill",cat="Industry",sx=1,sy=1,sz=2,role="drill",conveyor=true,mass=2.2,accent="ffb971"},
 {id=144,name="Twin-Bore Industrial Drill",cat="Industry",sx=2,sy=1,sz=2,role="drill",conveyor=true,mass=6.5,accent="84f5ed"},
 {id=145,name="Thermal Plasma Lance",cat="Industry",sx=1,sy=1,sz=3,role="drill",conveyor=true,mass=5.0,accent="ff6758"},
 {id=146,name="Seismic Core Excavator",cat="Industry",sx=2,sy=2,sz=2,role="drill",conveyor=true,mass=15.0,accent="ffb971"},
 {id=147,name="Quantum Singularity Extractor",cat="Industry",sx=2,sy=2,sz=3,role="drill",conveyor=true,mass=22.0,accent="c6a4ff"},
 {id=148,name="Hyper-Ion Drive",cat="Propulsion",sx=2,sy=2,sz=2,role="engine",maxSpeed=450,mass=10.0,accent="84f5ed"},
 {id=149,name="Nova Antimatter Thruster",cat="Propulsion",sx=3,sy=3,sz=3,role="engine",maxSpeed=520,mass=24.0,accent="c6a4ff"},
 {id=150,name="Phantom Smuggler Drive",cat="Propulsion",sx=2,sy=2,sz=2,role="engine",conveyor=true,maxSpeed=680,mass=14.0,tier=4,price=95000,blackMarketOnly=true,accent="c6a4ff"},
 {id=151,name="Rift Warp Core",cat="Propulsion",sx=3,sy=2,sz=3,role="engine",conveyor=true,maxSpeed=960,mass=28.0,tier=5,price=220000,blackMarketOnly=true,accent="ff4d6d"},
 {id=152,name="Contraband Void Drill",cat="Industry",sx=2,sy=2,sz=3,role="drill",conveyor=true,drillYield=18,miningTier=5,beanBonus=2.25,mass=16.0,tier=5,price=125000,blackMarketOnly=true,accent="ff4d6d"},
 {id=153,name="Smuggler Stealth Hold",cat="Industry",sx=3,sy=2,sz=3,role="cargo",conveyor=true,isStorage=true,cargo=1200,mass=24.0,tier=5,price=85000,blackMarketOnly=true,accent="c6a4ff"},
 {id=154,name="Overclocked Void Reactor",cat="Power",sx=2,sy=2,sz=2,role="generator",conveyor=true,energy=1200,genRate=800,powerGen=800,mass=14.0,tier=5,price=90000,blackMarketOnly=true,accent="ff4d6d"},
 {id=155,name="Black-Market Railcannon",cat="Weapons",sx=2,sy=2,sz=3,role="weapon",conveyor=true,damage=280,mass=18.0,tier=5,price=140000,blackMarketOnly=true,accent="ff4d6d"},
 {id=156,name="Roaster III",cat="Industry",sx=2,sy=2,sz=1,role="roaster",conveyor=true,batch=6,mass=8.0,tier=3,price=28000,accent="ffb971"},
 {id=157,name="Roaster IV",cat="Industry",sx=2,sy=2,sz=2,role="roaster",conveyor=true,batch=12,mass=10.5,tier=4,price=58000,accent="ffb971"},
 {id=158,name="Roaster V",cat="Industry",sx=3,sy=2,sz=2,role="roaster",conveyor=true,batch=25,mass=14.0,tier=5,price=120000,accent="ff6758"},
 {id=159,name="Infuser III",cat="Industry",sx=2,sy=2,sz=1,role="infuser",conveyor=true,batch=6,mass=8.5,tier=3,price=36000,accent="c6a4ff"},
 {id=160,name="Infuser IV",cat="Industry",sx=2,sy=2,sz=2,role="infuser",conveyor=true,batch=12,mass=11.0,tier=4,price=74000,accent="c6a4ff"},
 {id=161,name="Infuser V",cat="Industry",sx=3,sy=2,sz=2,role="infuser",conveyor=true,batch=25,mass=15.0,tier=5,price=155000,accent="ff6758"},
 {id=162,name="Battery IV",cat="Power",sx=2,sy=2,sz=2,role="battery",energy=2400,mass=12.0,tier=4,price=32000,accent="66e896"},
 {id=163,name="O2 Tank III",cat="Life",sx=2,sy=2,sz=1,role="o2",conveyor=true,o2=750,mass=9.0,tier=3,price=18500,accent="7ec8e3"},
 {id=164,name="O2 Tank IV",cat="Life",sx=2,sy=2,sz=2,role="o2",conveyor=true,o2=1500,mass=12.5,tier=4,price=42000,accent="7ec8e3"},
 {id=165,name="Fuel Tank III",cat="Life",sx=2,sy=2,sz=1,role="fuel",conveyor=true,fuel=550,mass=9.0,tier=3,price=22000,accent="ffb967"},
 {id=166,name="Fuel Tank IV",cat="Life",sx=2,sy=2,sz=2,role="fuel",conveyor=true,fuel=1200,mass=12.5,tier=4,price=48000,accent="ffb967"},
 {id=167,name="Shield III",cat="Weapons",sx=2,sy=2,sz=2,role="shield",shield=0.50,mass=16.0,tier=3,price=58000,accent="c6a4ff"},
 {id=168,name="Shield IV",cat="Weapons",sx=2,sy=2,sz=2,role="shield",shield=0.65,mass=20.0,tier=4,price=95000,accent="c6a4ff"},
 {id=169,name="Shield V",cat="Weapons",sx=3,sy=2,sz=3,role="shield",shield=0.85,mass=26.0,tier=5,price=165000,accent="ff6758"},
}

local MAX_BLOCK_ID=169

-- 9 friendly, kid-readable category tabs for the E ship build menu (all 155 blocks)
local ESSENTIALS_IDS={2,3,4,5,1,7,6,8,9,101,102,104,143,148,149,11,10,16,15,12,13,14,17}

local INV_TABS={
 {id="ESSENTIALS",label="ESSENTIALS",color="5de2e7"},
 {id="HULL",label="HULL & SHAPES",color="7db8ff"},
 {id="ENGINES",label="ENGINES & FLIGHT",color="ffb347"},
 {id="MINING",label="MINING & FARM",color="66e896"},
 {id="WEAPONS",label="WEAPONS & TOOLS",color="ff6b6b"},
 {id="POWER",label="POWER & PIPES",color="84f5ed"},
 {id="ROOMS",label="ROOMS & DOORS",color="c09cff"},
 {id="DECOR",label="DECOR & FUN",color="ff8ec7"},
 {id="ALL",label="ALL BLOCKS",color="e8eef2"},
}

local FRIENDLY_DESCS={
 -- Core 1..17 (matched to actual CapitalBlocks.lua block IDs)
 [1]="Strong ship wall",
 [2]="Pilot seat & glass!",
 [3]="Pushes your ship!",
 [4]="Turns your ship!",
 [5]="Stops your ship fast!",
 [6]="Air for long trips",
 [7]="More rocket fuel!",
 [8]="Holds ore & coffee",
 [9]="Mines planets & ore!",
 [10]="Stores extra power",
 [11]="Free sun power!",
 [12]="Seat for a friend!",
 [13]="Roasts raw beans",
 [14]="Brews super coffee!",
 [15]="Bright ship lamp",
 [16]="Extra-tough shield!",
 [17]="Protects your ship!",
 -- Structure 18..36
 [18]="Small hull block",
 [19]="Sloped mini hull",
 [20]="Mini corner piece",
 [21]="Super strong wall",
 [22]="Strong sloped wall",
 [23]="Strong corner wall",
 [24]="Clear ship window",
 [25]="Strong glass roof",
 [26]="Safe room floor",
 [27]="Walk-through tunnel",
 [28]="Stairs up a deck",
 [29]="Climb up fast!",
 [30]="Metal walkway deck",
 [31]="Inner room wall",
 [32]="Air-tight ship door",
 [33]="Huge hangar gate!",
 [34]="Small landing foot",
 [35]="Heavy landing leg",
 [36]="Light metal frame",
 -- Power 37..46
 [37]="Tiny power pack",
 [38]="Big power bank",
 [39]="Huge power vault",
 [40]="Wide solar panel",
 [41]="Fuel power maker",
 [42]="Mini power core",
 [43]="Strong power core",
 [44]="Super fusion core",
 [45]="Mega ship core!",
 [46]="Power switch box",
 -- Propulsion 47..58
 [47]="Tiny jet engine",
 [48]="Clean ion engine",
 [49]="Big ion engine",
 [50]="Fast plasma drive",
 [51]="Big plasma engine",
 [52]="Giant ship engine!",
 [53]="Tiny brake jet",
 [54]="Strong brake jet",
 [55]="Side turn thruster",
 [56]="Strong turn wheel",
 [57]="Mega turn system",
 [58]="Space jump drive!",
 -- Command 59..68
 [59]="Captain pilot chair",
 [60]="Armored bridge helm",
 [61]="Turret gunner seat",
 [62]="Chief engineer seat",
 [63]="Crew bench seat",
 [64]="Sleep & heal pod",
 [65]="3D star map desk",
 [66]="Big bridge table",
 [67]="Coffee drink bar",
 [68]="Suit & cabin light",
 -- Weapons 69..80
 [69]="Fast mini gun!",
 [70]="Heavy ship cannon",
 [71]="Super rail cannon!",
 [72]="Glowing plasma gun",
 [73]="Homing missile pod!",
 [74]="Spinning gun turret",
 [75]="Twin cannon turret",
 [76]="Giant rail turret!",
 [77]="Laser turret!",
 [78]="Stores extra ammo",
 [79]="Finds nearby ships",
 [80]="Huge shield dome!",
 -- Life 81..88
 [81]="Walk on ship floor!",
 [82]="Fills room with air",
 [83]="Makes fresh air!",
 [84]="Small air bottle",
 [85]="Giant air tank",
 [86]="Small fuel cell",
 [87]="Giant fuel tank",
 [88]="Spots air leaks!",
 -- Industry 89..96
 [89]="Big ore drill!",
 [90]="Mining laser beam!",
 [91]="Turns ore to bars",
 [92]="Small cargo box",
 [93]="Giant cargo box",
 [94]="Big bean roaster",
 [95]="Big coffee brewer",
 [96]="Connects two ships",
 -- Logic 97..100
 [97]="Click to trigger!",
 [98]="Senses walking crew",
 [99]="Auto timer switch",
 [100]="Flashing alert lamp",
 -- Pipes 101..105
 [101]="Moves items straight",
 [102]="Turns pipes 90°",
 [103]="Splits pipe 3 ways",
 [104]="Connects 6 pipes!",
 [105]="Sorts moving items",
 -- Decor 106..115
 [106]="Glowing trim light",
 [107]="Tiny pink tree!",
 [108]="Glowing space art",
 [109]="Cozy arm chair",
 [110]="Crew gear locker",
 [111]="Comfy lounge sofa",
 [112]="Spinning star map!",
 [113]="Glass tree dome!",
 [114]="Coffee lounge bar",
 [115]="Glowing floor rug",
 -- Storage 116..121
 [116]="Handy storage crate",
 [117]="Cargo shelf rack",
 [118]="Locked loot vault",
 [119]="Huge cargo silo",
 [120]="Titan cargo bay!",
 [121]="Keeps beans fresh",
 -- Bath & Beds 122..127
 [122]="Space shower stall",
 [123]="Space toilet!",
 [124]="Sink & LED mirror",
 [125]="Warm bubble tub!",
 [126]="Double bunk bed",
 [127]="Big comfy bed!",
 -- Plants 128..133
 [128]="Green leafy plant",
 [129]="Living herb wall",
 [130]="Tall bamboo box",
 [131]="Indoor garden bed",
 [132]="Tall indoor tree!",
 [133]="Mini glass tree",
 -- Living & Multi-deck 134..140
 [134]="Ship mini kitchen",
 [135]="Crew snack table",
 [136]="Big movie screen!",
 [137]="Space game arcade!",
 [138]="Heals hurt crew!",
 [139]="Big clear wall",
 [140]="Walk-up deck stairs",
 -- Drop-down Ramps 141..142
 [141]="Drop-down door!",
 [142]="Giant ship ramp!",
 -- Drills & High-Speed Drives 143..149
 [143]="Starter ore drill!",
 [144]="Double bean drill!",
 [145]="Long plasma drill!",
 [146]="Giant crater drill!",
 [147]="Super quantum drill!",
 [148]="Fast 450 SU/s drive!",
 [149]="Max 520 SU/s drive!",
 -- Black Market 150..155
 [150]="Smuggled 680 SU/s drive!",
 [151]="Rogue 960 SU/s engine!",
 [152]="Tier V void drill (18x)!",
 [153]="Stealth hold (1200 kg)!",
 [154]="Void core (+800/s, 1200)!",
 [155]="Heavy obsidian cannon!",
 -- Tier III–V Industry, Power, Life & Shields 156..169
 [156]="Roasts 6 batches/tick!",
 [157]="Roasts 12 batches/tick!",
 [158]="Apex 25-batch roaster!",
 [159]="Brews 6 batches/tick!",
 [160]="Brews 12 batches/tick!",
 [161]="Apex 25-batch infuser!",
 [162]="Huge 2400 kWh bank!",
 [163]="Big 750s O2 tank!",
 [164]="Mega 1500s O2 vault!",
 [165]="Big 550u fuel tank!",
 [166]="Mega 1200u fuel vault!",
 [167]="Blocks 50% hit DMG!",
 [168]="Blocks 65% hit DMG!",
 [169]="Blocks 85% hit DMG!",
}

local function friendlyDesc(spec)
 if not spec then return "Ship building block" end
 local d=FRIENDLY_DESCS[spec.id]
 if d then return d end
 local role=spec.role
 if role=="engine" then return "Big ship engine"
 elseif role=="retro" then return "Stops your ship!"
 elseif role=="gyro" then return "Turns your ship!"
 elseif role=="helm" then return "Pilot cockpit seat"
 elseif role=="turret" then return "Auto-aim turret!"
 elseif role=="weapon" then return "Ship blaster!"
 elseif role=="drill" then return "Mines rocks & ore!"
 elseif role=="shield" then return "Blocks laser hits!"
 elseif role=="generator" then return "Makes ship power!"
 elseif role=="battery" then return "Stores extra power"
 elseif role=="cargo" then return "Stores extra loot"
 elseif role=="pipe" then return "Moves items fast"
 elseif role=="door" or role=="hangarDoor" then return "Opens & shuts tight"
 elseif role=="rampDoor" then return "Drop-down door!"
 elseif role=="landingGear" then return "Safe landing leg"
 elseif role=="o2" then return "Air for long trips"
 elseif role=="fuel" then return "More rocket fuel!"
 elseif role=="roaster" then return "Roasts raw beans"
 elseif role=="infuser" then return "Brews super coffee!"
 elseif role=="decor" then return "Cozy ship decor"
 end
 return "Useful ship part"
end

-- === REAL 3D VIEWPORTFRAME PREVIEW BUILDERS ===
local function pvPart(wm,w,h,d,x,y,z,hex,mat,shape,trans,rx,ry,rz)
 local a=Instance.new("Part")
 a.Anchored=true a.CanCollide=false a.CanTouch=false a.CanQuery=false a.CastShadow=false
 a.Size=V(math.max(w,.04),math.max(h,.04),math.max(d,.04))
 a.Color=C(hex or "84f5ed")
 a.Material=mat or Enum.Material.Metal
 if shape then a.Shape=shape end
 if trans then a.Transparency=trans end
 a.CFrame=F(x,y,z)*CFrame.Angles(math.rad(rx or 0),math.rad(ry or 0),math.rad(rz or 0))
 a.Parent=wm
 return a
end

local function pvWedge(wm,w,h,d,x,y,z,hex,mat,trans,rx,ry,rz)
 local a=Instance.new("WedgePart")
 a.Anchored=true a.CanCollide=false a.CanTouch=false a.CanQuery=false a.CastShadow=false
 a.Size=V(math.max(w,.04),math.max(h,.04),math.max(d,.04))
 a.Color=C(hex or "84f5ed")
 a.Material=mat or Enum.Material.Metal
 if trans then a.Transparency=trans end
 a.CFrame=F(x,y,z)*CFrame.Angles(math.rad(rx or 0),math.rad(ry or 0),math.rad(rz or 0))
 a.Parent=wm
 return a
end

local function pvCyl(wm,len,diam,x,y,z,hex,mat,axis,trans)
 local rx,ry,rz=0,0,0
 if axis=="Y" then rz=90
 elseif axis=="Z" then ry=90 end
 return pvPart(wm,len,diam,diam,x,y,z,hex,mat,Enum.PartType.Cylinder,trans,rx,ry,rz)
end

local function pvBall(wm,diam,x,y,z,hex,mat,trans)
 return pvPart(wm,diam,diam,diam,x,y,z,hex,mat,Enum.PartType.Ball,trans)
end

local function buildCorePreview(wm,kind)
 local M=Enum.Material
 local steel,dark,slate,ivory,brass,copper="3b5263","182530","283a48","c9d4d6","c98a4a","d07e46"
 local cyan,amber,emerald,violet,glassCol="5de2e7","ffb347","66e896","c09cff","7fd8ff"

 if kind==1 then
  -- Hull plate: armored metallic block with lighter bevel trim bands
  pvPart(wm,2.6,2.6,2.6,0,0,0,steel,M.Metal)
  for _,sy in {-1.22,1.22} do
   pvPart(wm,2.76,.22,2.76,0,sy,0,ivory,M.Metal)
  end
  for _,sx in {-1.22,1.22} do
   for _,sz in {-1.22,1.22} do
    pvPart(wm,.26,2.5,.26,sx,0,sz,slate,M.Metal)
   end
  end
  pvPart(wm,1.6,.18,.12,0,0,-1.34,cyan,M.Neon)
  pvPart(wm,.12,.18,1.6,1.34,0,0,cyan,M.Neon)
 elseif kind==2 then
  -- Cockpit: sloped dark-steel cabin + glowing cyan glass canopy + tiny seat silhouette
  pvPart(wm,2.8,1.2,2.8,0,-1.2,0,steel,M.Metal)
  pvPart(wm,2.8,3.6,.8,0,0,1.0,slate,M.Metal)
  pvPart(wm,2.9,.18,2.9,0,-1.85,0,brass,M.Metal)
  -- Pilot seat inside
  pvPart(wm,1.1,.3,1.1,0,-.5,.1,dark,M.Fabric)
  pvPart(wm,1.1,1.3,.3,0,.15,.5,dark,M.Fabric)
  -- Console glow
  pvPart(wm,1.8,.4,.6,0,-.2,-.75,dark,M.Metal)
  pvPart(wm,1.4,.16,.12,0,.04,-1.0,cyan,M.Neon)
  -- Glowing cyan glass canopy wedge facing -Z
  pvWedge(wm,2.4,2.2,2.0,0,.6,-.2,glassCol,M.Glass,.32,0,0,0)
  pvPart(wm,.22,2.1,.22,-1.18,.6,-1.1,ivory,M.Metal)
  pvPart(wm,.22,2.1,.22,1.18,.6,-1.1,ivory,M.Metal)
  pvPart(wm,2.5,.22,.22,0,1.68,.6,ivory,M.Metal)
 elseif kind==3 then
  -- Engine (Reactor): cylindrical dark housing + brass collar + glowing thruster bell
  pvCyl(wm,1.6,2.3,0,0,.35,dark,M.Metal,"Z")
  pvCyl(wm,.36,2.65,0,0,-.25,brass,M.Metal,"Z")
  pvCyl(wm,.65,2.4,0,0,-.72,slate,M.Metal,"Z")
  pvCyl(wm,.18,1.85,0,0,-1.08,amber,M.Neon,"Z")
  pvCyl(wm,.14,1.25,0,0,-1.16,cyan,M.Neon,"Z")
  for _,s1 in {-.92,.92} do
   for _,s2 in {-.92,.92} do
    pvPart(wm,.44,.44,1.9,s1,s2,.15,steel,M.Metal)
   end
  end
 elseif kind==4 then
  -- Gyro: frame cube + crossed golden brass gyro rings + cyan glowing core
  for _,sx in {-1.15,1.15} do
   for _,sz in {-1.15,1.15} do
    pvPart(wm,.26,2.5,.26,sx,0,sz,slate,M.Metal)
   end
  end
  for _,sy in {-1.15,1.15} do
   pvPart(wm,2.55,.24,.24,0,sy,-1.15,steel,M.Metal)
   pvPart(wm,2.55,.24,.24,0,sy,1.15,steel,M.Metal)
   pvPart(wm,.24,.24,2.55,-1.15,sy,0,steel,M.Metal)
   pvPart(wm,.24,.24,2.55,1.15,sy,0,steel,M.Metal)
  end
  pvCyl(wm,.24,2.1,0,0,0,brass,M.Metal,"Y")
  pvCyl(wm,.24,1.85,0,0,0,amber,M.Metal,"X")
  pvCyl(wm,.22,1.65,0,0,0,brass,M.Metal,"Z")
  pvBall(wm,.98,0,0,0,cyan,M.Neon)
 elseif kind==5 then
  -- Retro thruster: compact steel housing + dual forward-facing brass/amber nozzle cones
  pvPart(wm,2.6,1.6,1.5,0,0,.45,steel,M.Metal)
  pvPart(wm,2.75,.22,1.65,0,.78,.45,ivory,M.Metal)
  for _,sx in {-.68,.68} do
   pvCyl(wm,.85,1.02,sx,0,-.45,brass,M.Metal,"Z")
   pvCyl(wm,.45,1.16,sx,0,-.88,dark,M.Metal,"Z")
   pvCyl(wm,.12,.82,sx,0,-1.12,amber,M.Neon,"Z")
  end
 elseif kind==6 then
  -- O2 Tank: twin tall cyan cryo cylinders + brass end caps + white stripe
  pvPart(wm,2.6,.26,2.2,0,-1.25,0,dark,M.Metal)
  for _,sx in {-.66,.66} do
   pvCyl(wm,2.35,1.16,sx,0,0,cyan,M.Metal,"Y")
   pvCyl(wm,.28,1.24,sx,1.08,0,brass,M.Metal,"Y")
   pvCyl(wm,.28,1.24,sx,-1.08,0,brass,M.Metal,"Y")
   pvCyl(wm,.22,1.22,sx,.12,0,"f0fbff",M.Neon,"Y")
  end
  pvPart(wm,1.6,.22,.28,0,1.25,0,ivory,M.Metal)
 elseif kind==7 then
  -- Fuel Tank: twin amber pressurized canisters + dark mounting straps
  pvPart(wm,2.6,.26,2.2,0,-1.25,0,dark,M.Metal)
  for _,sx in {-.66,.66} do
   pvCyl(wm,2.35,1.16,sx,0,0,amber,M.Metal,"Y")
   pvCyl(wm,.22,1.26,sx,.55,0,dark,M.Metal,"Y")
   pvCyl(wm,.22,1.26,sx,-.55,0,dark,M.Metal,"Y")
   pvCyl(wm,.24,1.22,sx,1.1,0,brass,M.Metal,"Y")
   pvCyl(wm,.14,.85,sx,1.25,0,"fff0c2",M.Neon,"Y")
  end
  pvPart(wm,1.6,.24,.32,0,.05,0,slate,M.Metal)
 elseif kind==8 then
  -- Cargo Pod: slatted industrial freight crate with amber corner brackets
  pvPart(wm,2.45,2.45,2.45,0,0,0,copper,M.Metal)
  for _,sy in {-.62,0,.62} do
   pvPart(wm,2.56,.16,2.56,0,sy,0,dark,M.Metal)
  end
  for _,sx in {-1.16,1.16} do
   for _,sy in {-1.16,1.16} do
    for _,sz in {-1.16,1.16} do
     pvPart(wm,.44,.44,.44,sx,sy,sz,amber,M.Metal)
    end
   end
  end
  pvPart(wm,.8,.18,.12,0,.4,-1.28,cyan,M.Neon)
 elseif kind==9 then
  -- Mining Drill: dark housing + tapered steel head + spiral brass rings + glowing cyan emitter
  pvPart(wm,2.4,2.1,1.1,0,0,.8,slate,M.Metal)
  pvCyl(wm,.75,2.05,0,0,.05,steel,M.Metal,"Z")
  pvCyl(wm,.45,1.72,0,0,-.42,brass,M.Metal,"Z")
  pvCyl(wm,.45,1.34,0,0,-.82,steel,M.Metal,"Z")
  pvCyl(wm,.36,.96,0,0,-1.18,brass,M.Metal,"Z")
  pvCyl(wm,.32,.56,0,0,-1.48,cyan,M.Neon,"Z")
  pvBall(wm,.36,0,0,-1.68,"d8ffff",M.Neon)
 elseif kind==10 then
  -- Battery Pack: dark rack + 3 glowing emerald energy cells
  pvPart(wm,2.7,2.4,2.2,0,0,0,dark,M.Metal)
  pvPart(wm,2.82,.26,2.34,0,-1.15,0,slate,M.Metal)
  pvPart(wm,2.82,.26,2.34,0,1.15,0,slate,M.Metal)
  for _,sx in {-.78,0,.78} do
   pvCyl(wm,1.88,.58,sx,0,-.15,emerald,M.Neon,"Y")
   pvCyl(wm,.22,.68,sx,.85,-.15,brass,M.Metal,"Y")
   pvCyl(wm,.22,.68,sx,-.85,-.15,brass,M.Metal,"Y")
  end
 elseif kind==11 then
  -- Solar Generator: central brass hub + twin wide blue-gold solar wing panels
  pvCyl(wm,1.6,.85,0,-.15,0,brass,M.Metal,"Y")
  pvCyl(wm,.22,1.1,0,.7,0,amber,M.Metal,"Y")
  for _,sx in {-1.25,1.25} do
   pvPart(wm,1.85,.14,1.65,sx,.1,0,"1c4d82",M.Glass,.1)
   pvPart(wm,1.92,.18,.12,sx,.1,-.82,amber,M.Metal)
   pvPart(wm,1.92,.18,.12,sx,.1,.82,amber,M.Metal)
   pvPart(wm,.1,.18,1.66,sx,.1,0,amber,M.Metal)
  end
  pvPart(wm,1.1,.16,.16,0,.1,0,cyan,M.Neon)
 elseif kind==12 then
  -- Crew Seat: sleek ergonomic flight chair
  pvCyl(wm,.28,1.55,0,-1.15,0,slate,M.Metal,"Y")
  pvCyl(wm,.65,.42,0,-.72,0,brass,M.Metal,"Y")
  pvPart(wm,1.75,.34,1.55,0,-.32,-.05,dark,M.Fabric)
  pvPart(wm,1.68,1.7,.32,0,.62,.62,steel,M.Fabric)
  pvPart(wm,1.28,1.22,.16,0,.65,.45,cyan,M.Fabric)
  pvPart(wm,1.05,.42,.28,0,1.65,.55,dark,M.Fabric)
  for _,sx in {-.98,.98} do
   pvPart(wm,.22,.62,1.45,sx,.12,-.12,slate,M.Metal)
   pvPart(wm,.28,.12,1.3,sx,.46,-.22,amber,M.Neon)
  end
 elseif kind==13 then
  -- Coffee Roaster: brass cylindrical roaster drum + glowing amber window
  pvPart(wm,2.5,.38,2.2,0,-1.15,0,dark,M.Metal)
  pvCyl(wm,1.75,1.85,0,0,0,copper,M.Metal,"Z")
  pvCyl(wm,.22,2.0,0,0,-.55,brass,M.Metal,"Z")
  pvCyl(wm,.22,2.0,0,0,.55,brass,M.Metal,"Z")
  pvPart(wm,.95,.72,.18,0,.05,-.95,amber,M.Neon)
  pvCyl(wm,.65,1.1,0,1.2,.25,brass,M.Metal,"Y")
  pvPart(wm,.75,.18,.18,0,-.75,-1.05,slate,M.Metal)
 elseif kind==14 then
  -- Grinder & Infuser: twin copper brew tanks + cyan glass coil
  pvPart(wm,2.6,.36,2.2,0,-1.15,0,dark,M.Metal)
  for _,sx in {-.7,.7} do
   pvCyl(wm,1.95,.98,sx,-.05,.15,copper,M.Metal,"Y")
   pvCyl(wm,.22,1.12,sx,.95,.15,brass,M.Metal,"Y")
  end
  pvCyl(wm,1.4,.52,0,.15,-.75,glassCol,M.Glass,"Y",.35)
  pvCyl(wm,.2,.66,0,.45,-.75,violet,M.Neon,"Y")
  pvCyl(wm,.2,.66,0,-.15,-.75,cyan,M.Neon,"Y")
  pvPart(wm,1.9,.2,.28,0,1.08,-.25,ivory,M.Metal)
 elseif kind==15 then
  -- Spotlight Array: angled metal lamp housing + bright warm-white neon lenses
  pvPart(wm,2.2,.3,1.8,0,-1.12,0,dark,M.Metal)
  pvPart(wm,.24,1.2,.28,-.92,-.45,0,slate,M.Metal)
  pvPart(wm,.24,1.2,.28,.92,-.45,0,slate,M.Metal)
  pvPart(wm,1.72,1.18,1.1,0,.22,0,steel,M.Metal,nil,nil,-14,0,0)
  pvPart(wm,1.48,.88,.14,0,.28,-.54,"fff8d6",M.Neon,nil,nil,-14,0,0)
  pvPart(wm,.18,.88,.18,0,.28,-.58,slate,M.Metal,nil,nil,-14,0,0)
 elseif kind==16 then
  -- Armor Wing: thick chamfered reinforced steel plate with gold rivets
  pvPart(wm,2.85,1.2,2.6,0,-.45,.15,slate,M.Metal)
  pvWedge(wm,2.85,1.2,1.65,0,.62,-.32,steel,M.Metal,nil,0,0,0)
  for _,sx in {-1.05,0,1.05} do
   pvPart(wm,.24,.24,.24,sx,.05,-1.2,amber,M.Metal)
   pvPart(wm,.24,.24,.24,sx,-.65,-1.2,amber,M.Metal)
  end
  pvPart(wm,2.9,.14,.14,0,.18,1.42,cyan,M.Neon)
 elseif kind==17 then
  -- Shield Capacitor: armored steel base & cap + violet energy rings + glowing core
  pvCyl(wm,.4,2.45,0,-1.05,0,slate,M.Metal,"Y")
  pvCyl(wm,.4,2.45,0,1.05,0,slate,M.Metal,"Y")
  pvCyl(wm,1.7,1.45,0,0,0,glassCol,M.Glass,"Y",.48)
  pvBall(wm,1.1,0,0,0,violet,M.Neon)
  pvCyl(wm,.18,2.1,0,-.35,0,violet,M.Neon,"Y")
  pvCyl(wm,.18,2.1,0,.35,0,violet,M.Neon,"Y")
  for _,sx in {-1.05,1.05} do
   pvPart(wm,.26,2.1,.26,sx,0,0,brass,M.Metal)
  end
 end
end

local function buildNewBlockPreview(wm,kind)
 local M=Enum.Material
 local steel,dark,slate,ivory,brass,copper="3b5263","182530","283a48","c9d4d6","c98a4a","d07e46"
 local cyan,amber,emerald,violet,crimson="84f5ed","ffb971","66e896","c6a4ff","ff6758"
 if kind==143 then
  -- Starter ore drill: compact chassis + brass collar + short cyan auger cone
  pvPart(wm,2.2,1.9,1.3,0,0,.7,slate,M.Metal)
  pvPart(wm,2.36,.2,1.42,0,.85,.7,ivory,M.Metal)
  pvCyl(wm,.65,1.8,0,0,-.1,brass,M.Metal,"Z")
  pvCyl(wm,.5,1.4,0,0,-.58,steel,M.Metal,"Z")
  pvCyl(wm,.45,.95,0,0,-.98,brass,M.Metal,"Z")
  pvCyl(wm,.4,.52,0,0,-1.35,cyan,M.Neon,"Z")
  pvBall(wm,.34,0,0,-1.56,"e2ffff",M.Neon)
 elseif kind==144 then
  -- Twin bean drill: wide hopper housing + dual emerald/brass side-by-side augers
  pvPart(wm,2.7,1.8,1.6,0,0,.85,dark,M.Metal)
  pvPart(wm,2.8,.22,1.7,0,.86,.85,emerald,M.Neon)
  pvPart(wm,2.5,.45,1.1,0,1.05,.75,copper,M.Metal)
  for _,sx in {-.68,.68} do
   pvCyl(wm,1.1,.96,sx,-.05,-.25,steel,M.Metal,"Z")
   pvCyl(wm,.26,1.1,sx,-.05,-.12,brass,M.Metal,"Z")
   pvCyl(wm,.26,1.06,sx,-.05,-.62,brass,M.Metal,"Z")
   pvCyl(wm,.55,.68,sx,-.05,-1.05,emerald,M.Neon,"Z")
   pvBall(wm,.32,sx,-.05,-1.38,"d8ffe8",M.Neon)
  end
 elseif kind==145 then
  -- Long plasma drill: elongated lance + glowing amber plasma coils
  pvPart(wm,2.1,1.9,1.8,0,0,1.25,slate,M.Metal)
  pvCyl(wm,.45,1.85,0,0,.22,brass,M.Metal,"Z")
  pvCyl(wm,2.6,.92,0,0,-1.05,dark,M.Metal,"Z")
  for _,z in {-.25,-.85,-1.45} do
   pvCyl(wm,.2,1.26,0,0,z,amber,M.Neon,"Z")
  end
  pvCyl(wm,.55,.72,0,0,-2.35,steel,M.Metal,"Z")
  pvCyl(wm,.42,.44,0,0,-2.72,amber,M.Neon,"Z")
  pvBall(wm,.42,0,0,-2.95,"fff0c4",M.Neon)
 elseif kind==146 then
  -- Giant crater drill: heavy 2x2 armored body + massive ribbed crimson boring head
  pvPart(wm,4.4,3.8,2.2,0,0,1.2,dark,M.Metal)
  for _,sx in {-1.95,1.95} do
   for _,sy in {-1.65,1.65} do
    pvPart(wm,.55,.55,2.5,sx,sy,.95,steel,M.Metal)
   end
  end
  pvPart(wm,4.55,.22,.6,0,1.82,.65,crimson,M.Neon)
  pvPart(wm,4.55,.22,.6,0,-1.82,.65,crimson,M.Neon)
  pvCyl(wm,.95,3.7,0,0,-.25,steel,M.Metal,"Z")
  pvCyl(wm,.45,3.9,0,0,-.52,brass,M.Metal,"Z")
  pvCyl(wm,.75,2.95,0,0,-1.05,slate,M.Metal,"Z")
  pvCyl(wm,.55,2.15,0,0,-1.55,crimson,M.Neon,"Z")
  pvCyl(wm,.45,1.35,0,0,-1.95,amber,M.Neon,"Z")
  pvBall(wm,.78,0,0,-2.28,"ffe3b8",M.Neon)
 elseif kind==147 then
  -- Quantum core drill: grand sleek chassis + violet/cyan floating energy rings + lance
  pvPart(wm,4.2,3.4,2.8,0,0,1.5,dark,M.Metal)
  pvWedge(wm,4.2,1.1,2.2,0,2.05,1.3,steel,M.Metal,nil,0,0,0)
  pvCyl(wm,3.1,1.6,0,0,-.8,slate,M.Metal,"Z")
  pvCyl(wm,.24,3.2,0,0,-.35,violet,M.Neon,"Z")
  pvCyl(wm,.24,2.6,0,0,-1.15,cyan,M.Neon,"Z")
  pvCyl(wm,.22,2.0,0,0,-1.9,violet,M.Neon,"Z")
  for _,sx in {-1.5,1.5} do
   pvPart(wm,.36,.36,3.4,sx,0,-.5,ivory,M.Metal)
  end
  pvCyl(wm,1.1,.82,0,0,-2.55,cyan,M.Neon,"Z")
  pvBall(wm,1.05,0,0,-3.05,violet,M.Neon)
  pvBall(wm,.58,0,0,-3.12,"f0fbff",M.Neon)
 elseif kind==148 then
  -- Fast 450 SU/s drive: streamlined nacelle + swept fins + dual cyan ion bells
  pvPart(wm,2.5,1.7,3.2,0,0,.35,slate,M.Metal)
  pvWedge(wm,.32,1.2,2.6,-1.4,.55,.25,ivory,M.Metal,nil,0,0,18)
  pvWedge(wm,.32,1.2,2.6,1.4,.55,.25,ivory,M.Metal,nil,0,0,-18)
  pvPart(wm,1.8,.2,2.6,0,.92,.25,cyan,M.Neon)
  for _,sx in {-.62,.62} do
   pvCyl(wm,1.1,1.08,sx,0,-1.45,dark,M.Metal,"Z")
   pvCyl(wm,.26,1.22,sx,0,-1.15,brass,M.Metal,"Z")
   pvCyl(wm,.18,.88,sx,0,-2.0,cyan,M.Neon,"Z")
   pvCyl(wm,.14,.52,sx,0,-2.1,white,M.Neon,"Z")
  end
 elseif kind==149 then
  -- Max 520 SU/s hyper-quantum drive: colossal twin-ring gold/cyan drive core
  pvPart(wm,4.4,3.4,3.4,0,0,.7,dark,M.Metal)
  pvWedge(wm,.5,2.2,3.4,-2.55,.95,.45,brass,M.Metal,nil,0,0,22)
  pvWedge(wm,.5,2.2,3.4,2.55,.95,.45,brass,M.Metal,nil,0,0,-22)
  pvCyl(wm,1.6,3.5,0,0,-1.2,steel,M.Metal,"Z")
  pvCyl(wm,.32,3.9,0,0,-.75,gold,M.Metal,"Z")
  pvCyl(wm,.26,3.85,0,0,-1.65,cyan,M.Neon,"Z")
  pvCyl(wm,.26,3.1,0,0,-2.15,amber,M.Neon,"Z")
  pvCyl(wm,.2,2.25,0,0,-2.28,cyan,M.Neon,"Z")
  pvBall(wm,1.4,0,0,-2.4,"eefbff",M.Neon)
  for _,sx in {-1.85,1.85} do
   pvCyl(wm,3.6,.68,sx,-.85,.1,copper,M.Metal,"Z")
   pvCyl(wm,.18,.82,sx,-.85,-1.75,amber,M.Neon,"Z")
  end
 elseif kind==150 then
  pvPart(wm,3.4,2.8,3.6,0,0,.4,dark,M.Metal)
  pvCyl(wm,1.6,2.8,0,0,-1.25,slate,M.Metal,"Z")
  pvCyl(wm,.28,3.1,0,0,-1.55,violet,M.Neon,"Z")
  pvCyl(wm,.22,2.2,0,0,-1.95,cyan,M.Neon,"Z")
 elseif kind==151 then
  pvPart(wm,4.6,3.2,4.4,0,0,.5,dark,M.Metal)
  pvCyl(wm,1.8,3.2,0,0,-1.4,slate,M.Metal,"Z")
  pvCyl(wm,.32,3.5,0,0,-1.7,crimson,M.Neon,"Z")
  pvCyl(wm,.26,2.5,0,0,-2.15,violet,M.Neon,"Z")
 elseif kind==152 then
  pvPart(wm,3.8,3.2,2.8,0,0,1.2,dark,M.Metal)
  pvCyl(wm,2.8,1.8,0,0,-.9,steel,M.Metal,"Z")
  pvCyl(wm,.26,2.4,0,0,-1.5,crimson,M.Neon,"Z")
  pvBall(wm,1.1,0,0,-2.6,crimson,M.Neon)
 elseif kind==153 then
  pvPart(wm,4.6,3.2,4.6,0,0,0,dark,M.Metal)
  pvPart(wm,4.8,.28,4.8,0,1.2,0,violet,M.Neon)
  pvPart(wm,4.8,.28,4.8,0,-1.2,0,brass,M.Metal)
 elseif kind==154 then
  pvCyl(wm,2.8,3.4,0,0,0,dark,M.Metal,"Y")
  pvCyl(wm,.28,3.8,0,.4,0,crimson,M.Neon,"Y")
  pvCyl(wm,.28,3.8,0,-.4,0,violet,M.Neon,"Y")
  pvBall(wm,1.5,0,0,0,crimson,M.Neon)
 elseif kind==155 then
  pvPart(wm,3.4,2.8,2.6,0,0,1.1,dark,M.Metal)
  pvCyl(wm,3.6,1.1,0,0,-1.2,steel,M.Metal,"Z")
  pvCyl(wm,.22,1.6,0,0,-1.4,crimson,M.Neon,"Z")
  pvCyl(wm,.22,1.6,0,0,-2.2,violet,M.Neon,"Z")
 elseif kind>=156 and kind<=158 then
  pvPart(wm,3.4,2.4,2.4,0,-.1,0,dark,M.Metal)
  pvCyl(wm,2.6,2.1,0,.1,0,copper,M.Metal,"Z")
  pvCyl(wm,.24,2.3,0,.1,-.55,amber,M.Neon,"Z")
  pvCyl(wm,.24,2.3,0,.1,.55,kind==158 and crimson or brass,M.Neon,"Z")
 elseif kind>=159 and kind<=161 then
  pvPart(wm,3.4,2.4,2.4,0,-.1,0,dark,M.Metal)
  pvCyl(wm,2.4,1.2,-.75,.1,0,copper,M.Metal,"Y")
  pvCyl(wm,2.4,1.2,.75,.1,0,copper,M.Metal,"Y")
  pvCyl(wm,2.2,.65,0,.2,-.75,kind==161 and crimson or violet,M.Neon,"Y")
 elseif kind==162 then
  pvPart(wm,3.4,2.6,2.8,0,0,0,dark,M.Metal)
  for _,sx in {-.95,0,.95} do
   pvCyl(wm,2.1,.72,sx,0,0,emerald,M.Neon,"Y")
  end
 elseif kind==163 or kind==164 then
  pvPart(wm,3.2,.3,2.4,0,-1.2,0,dark,M.Metal)
  for _,sx in {-.8,.8} do
   pvCyl(wm,2.5,1.25,sx,0,0,cyan,M.Metal,"Y")
   pvCyl(wm,.24,1.34,sx,.2,0,"f0fbff",M.Neon,"Y")
  end
 elseif kind==165 or kind==166 then
  pvPart(wm,3.2,.3,2.4,0,-1.2,0,dark,M.Metal)
  for _,sx in {-.8,.8} do
   pvCyl(wm,2.5,1.25,sx,0,0,amber,M.Metal,"Y")
   pvCyl(wm,.24,1.34,sx,.2,0,dark,M.Metal,"Y")
  end
 elseif kind>=167 and kind<=169 then
  pvCyl(wm,.45,2.8,0,-1.05,0,slate,M.Metal,"Y")
  pvCyl(wm,.45,2.8,0,1.05,0,slate,M.Metal,"Y")
  pvBall(wm,1.45,0,0,0,kind==169 and crimson or violet,M.Neon)
  pvCyl(wm,.2,2.4,0,0,0,cyan,M.Neon,"Y")
 end
end

local function buildBlockPreview(vp,kind,spec)
 if not vp or not vp.Parent then return end
 for _,ch in vp:GetChildren() do
  if ch:IsA("WorldModel") or ch:IsA("Camera") then ch:Destroy() end
 end
 vp.Ambient=C("c4d4e0")
 vp.LightColor=C("fff6e8")
 vp.LightDirection=V(-1,-1.2,-0.8)
 vp.BackgroundColor3=C("0d1924")
 vp.BackgroundTransparency=.15

 local wm=Instance.new("WorldModel",vp)
 wm.Name="PreviewModel"
 local accent=(spec and spec.accent) or ice

 if kind>=143 and kind<=169 then
  if CB and CB.renderPreview then
   local okP=pcall(CB.renderPreview,vp,kind)
   if okP and #vp:GetChildren()>0 then return end
  end
  buildNewBlockPreview(wm,kind)
 elseif kind>=18 and CB and CB.sculpt then
  local function partFn(dx,dy,dz,w,h,d,hex,mat,_solid)
   local a=Instance.new("Part")
   a.Anchored=true a.CanCollide=false a.CanTouch=false a.CanQuery=false a.CastShadow=false
   a.Size=V(math.max(w,.04),math.max(h,.04),math.max(d,.04))
   a.CFrame=F(dx,dy,dz)
   a.Color=(typeof(hex)=="Color3") and hex or C(hex or accent)
   a.Material=mat or Enum.Material.Metal
   a.Parent=wm
   return a
  end
  pcall(function()
   CB.sculpt(kind,0,0,0,0,partFn,{accent=accent})
  end)
 else
  buildCorePreview(wm,kind)
 end

 if #wm:GetChildren()==0 then
  -- Clean fallback stylized armored box
  pvPart(wm,2.2,2.2,2.2,0,0,0,accent,Enum.Material.Metal)
  pvPart(wm,2.34,.22,2.34,0,.95,0,"182530",Enum.Material.Metal)
  pvPart(wm,2.34,.22,2.34,0,-.95,0,"182530",Enum.Material.Metal)
 end

 local bbCF,bbSize=wm:GetBoundingBox()
 local maxDim=math.max(bbSize.X,bbSize.Y,bbSize.Z,1)
 local d=maxDim*1.95
 local pCam=Instance.new("Camera",vp)
 pCam.FieldOfView=36
 pCam.CFrame=CFrame.lookAt(bbCF.Position+V(d*0.85,d*0.62,-d*0.92),bbCF.Position)
 vp.CurrentCamera=pCam
end

local DEFAULT_HOTBAR={1,18,2,3,4,5,10,32,101}

local SHORT_NAMES={
 [1]="Hull Plate",
 [2]="Cockpit",
 [3]="Reactor",
 [4]="Gyro",
 [5]="Retro",
 [6]="O2 Tank",
 [7]="Fuel Tank",
 [8]="Cargo Pod",
 [9]="Drill",
 [10]="Battery",
 [11]="Solar Gen",
 [12]="Crew Seat",
 [13]="Roaster",
 [14]="Infuser",
 [15]="Spotlight",
 [16]="Armor Wing",
 [17]="Shield Cap",
 [18]="Micro Hull",
 [19]="Micro Slope",
 [20]="Micro Crnr",
 [21]="Heavy Hull",
 [24]="Glass Win.",
 [25]="Canopy",
 [26]="Floor Deck",
 [27]="Corridor",
 [28]="Staircase",
 [29]="Ladder",
 [30]="Catwalk",
 [31]="Bulkhead",
 [32]="Airlock",
 [33]="Hangar Gate",
 [34]="Lnd. Gear",
 [35]="Heavy Gear",
 [36]="Truss Beam",
 [59]="Bridge Chr",
 [60]="Bridge Ckpt",
 [67]="Espresso",
 [68]="EVA Locker",
 [81]="Grav Gen",
 [82]="Air Vent",
 [83]="O2/H2 Gen",
 [91]="Refinery",
 [96]="Connector",
 [97]="Button",
 [98]="Sensor",
 [99]="Timer",
 [100]="Siren",
 [101]="Pipe Str.",
 [102]="Pipe Elbow",
 [103]="Pipe T",
 [104]="Pipe Hub",
 [105]="Pipe Valve",
 [106]="Neon Strip",
 [107]="Bonsai Pod",
 [108]="Holo Frame",
 [109]="Lounge Chr",
 [110]="Gear Lckr",
 [111]="Capt. Sofa",
 [112]="Holo Table",
 [113]="Bio-Dome",
 [114]="Esp. Bar",
 [115]="Deck Rug",
 [116]="Stor. Crate",
 [117]="Cargo Rack",
 [118]="Vault Box",
 [119]="Bulk Silo",
 [120]="Titan Hold",
 [121]="Cryo Vault",
 [122]="Shower",
 [123]="Vac. Toilet",
 [124]="Sink Mirror",
 [125]="Spa Jacuzzi",
 [126]="Bunk Bed",
 [127]="Queen Bed",
 [128]="Trop. Fern",
 [129]="Herb Wall",
 [130]="Bamboo Plt",
 [131]="Garden Bed",
 [132]="Cypress Tr",
 [133]="Terrarium",
 [134]="Galley Kit",
 [135]="Dining Tbl",
 [136]="Holo Cinema",
 [137]="Arcade Cab",
 [138]="Med Cryo",
 [139]="Glass Wall",
 [140]="Deck Stair",
 [141]="Drop Ramp",
 [142]="Mega Ramp",
 [143]="Ore Drill",
 [144]="Bean Drill",
 [145]="Plsm Drill",
 [146]="Crtr Drill",
 [147]="Qntm Drill",
 [148]="450 Drive",
 [149]="520 Drive",
 [150]="680 Drive",
 [151]="960 Drive",
 [152]="Abyss Drl",
 [153]="BM Vault",
 [154]="Sing. Gen",
 [155]="Obs. Rail",
 [156]="Roaster III",
 [157]="Roaster IV",
 [158]="Roaster V",
 [159]="Infuser III",
 [160]="Infuser IV",
 [161]="Infuser V",
 [162]="Battery IV",
 [163]="O2 Tank III",
 [164]="O2 Tank IV",
 [165]="Fuel III",
 [166]="Fuel IV",
 [167]="Shield III",
 [168]="Shield IV",
 [169]="Shield V",
}

local function shortName(spec)
 if not spec then return "—" end
 local mapped=SHORT_NAMES[spec.id]
 if mapped then return mapped end
 local n=spec.name or ("#"..spec.id)
 n=string.gsub(n,"^Conveyor ","")
 n=string.gsub(n,"^Pressurized ","")
 n=string.gsub(n,"^Reinforced ","Reinf. ")
 n=string.gsub(n,"^Industrial ","Ind. ")
 n=string.gsub(n,"^Capital ","Cap. ")
 n=string.gsub(n,"^Standard ","Std. ")
 n=string.gsub(n,"^Compact ","Sm. ")
 n=string.gsub(n,"^Medium ","Med. ")
 n=string.gsub(n,"^Large ","Lg. ")
 n=string.gsub(n,"^Heavy ","Hvy. ")
 if #n>11 then n=string.sub(n,1,10).."…" end
 return n
end

local function getSpec(kind)
 if CB and CB.get then return CB.get(kind) end
 for _,b in FALLBACK_BLOCKS do if b.id==kind then return b end end
 return nil
end

local function blockSize(kind,rot)
 if CB and CB.size then return CB.size(kind,rot) end
 local s=getSpec(kind)
 if not s then return 1,1,1 end
 if ((rot or 0)%2)==1 then return s.sz or 1,s.sy or 1,s.sx or 1 end
 return s.sx or 1,s.sy or 1,s.sz or 1
end

local function blockForward(rot)
 if CB and CB.forwardDir then return CB.forwardDir(rot) end
 local r=(rot or 0)%4
 if r==1 then return -1,0
 elseif r==2 then return 0,1
 elseif r==3 then return 1,0
 end
 return 0,-1
end

local function isController(mKind)
 if CB and CB.isController then return CB.isController(mKind) end
 return mKind==2 or mKind==12 or mKind==59 or mKind==60 or mKind==61 or mKind==62 or mKind==63
  or mKind==97 or mKind==98 or mKind==99
end

local function isControllable(mKind)
 if CB and CB.isControllable then return CB.isControllable(mKind) end
 return mKind==3 or mKind==5 or mKind==9 or mKind==13 or mKind==14 or mKind==15 or mKind==17
  or mKind==32 or mKind==33 or mKind==81 or mKind==82 or mKind==100
  or mKind==114 or mKind==122 or mKind==123 or mKind==124 or mKind==125
  or mKind==136 or mKind==138 or mKind==141 or mKind==142
  or (mKind>=143 and mKind<=147) or mKind==150 or mKind==151 or mKind==152 or mKind==154 or mKind==155
  or (mKind>=156 and mKind<=161) or (mKind>=167 and mKind<=169)
end

local FALLBACK_ACTION_LABELS={
 [123]="FLUSH TOILET",[122]="SHOWER",[124]="SINK",[125]="SPA JETS",
 [114]="BREW ESPRESSO",[136]="CINEMA",[138]="MED-POD",
 [141]="DROP RAMP",[142]="MEGA RAMP",
 [143]="DRILL",[144]="DRILL",[145]="DRILL",[146]="DRILL",[147]="DRILL",
 [150]="DRIVE",[151]="DRIVE",[152]="DRILL",[154]="POWER",[155]="WEAPON",
 [156]="ROASTER",[157]="ROASTER",[158]="ROASTER",
 [159]="INFUSER",[160]="INFUSER",[161]="INFUSER",
 [162]="BATTERY",[163]="O2 TANK",[164]="O2 TANK",
 [165]="FUEL TANK",[166]="FUEL TANK",
 [167]="SHIELD",[168]="SHIELD",[169]="SHIELD",
 [32]="AIRLOCK",[33]="HANGAR GATE",[82]="AIR VENT",[81]="GRAVITY",
 [9]="DRILL",[89]="DRILL",[90]="DRILL",[13]="ROASTER",[94]="ROASTER",
 [14]="INFUSER",[95]="INFUSER",[15]="LIGHTS",[17]="SHIELD",[100]="SIREN",
}
local function actionLabel(mKind)
 if CB and CB.actionLabel then return CB.actionLabel(mKind) end
 local direct=FALLBACK_ACTION_LABELS[mKind]
 if direct then return direct end
 if mKind and mKind>=74 and mKind<=77 then return "TURRET" end
 if mKind and mKind>=69 and mKind<=73 then return "WEAPON" end
 return "ACTION"
end

local function isDecorSpec(spec)
 if not spec then return false end
 return spec.isDecor==true or (spec.id>=106 and spec.id<=115) or (spec.id>=122 and spec.id<=140)
end

local function isStorageSpec(spec)
 if not spec then return false end
 return spec.isStorage==true or spec.role=="cargo"
end

local function footprintLabel(spec)
 if not spec then return "1×1" end
 if CB and CB.sizeLabel then return CB.sizeLabel(spec) end
 if spec.decorSize then return spec.decorSize end
 if spec.scale=="micro" then return "MICRO" end
 local sx,sy,sz=spec.sx or 1,spec.sy or 1,spec.sz or 1
 if sx==sy and sy==sz then return tostring(sx).."×"..tostring(sz) end
 return tostring(sx).."×"..tostring(sy).."×"..tostring(sz)
end

local function sizeBadgeColor(spec,label)
 if isDecorSpec(spec) then return sakura end
 if label=="MICRO" then return "68ede7" end
 if string.find(label,"3×") then return "c6a4ff" end
 if string.find(label,"2×") then return amber end
 return ice
end

local function bayMeta(i)
 if not i then return nil end
 if i<=12 then
  return {
   index=i,
   capital=false,
   titan=false,
   center=V((i-6.5)*56,1533.9,-521),
   floorY=1532.4,
   checkY=1532,
   lim={4,8,5},
   minDist=13,
   maxDist=34,
   maxH=34,
   nearDist={28,32,54},
  }
 end
 if i==17 then
  local c=V(2460,2652,-3395)
  local orb=workspace:FindFirstChild("OrbitalStation")
  if orb then
   local g=orb:FindFirstChild("CapitalBayGrid_17",true)
   if not g then
    for _,d in orb:GetDescendants() do
     if d:IsA("BasePart") and d.Name=="BuildGrid" and (d:GetAttribute("BayIndex")==17 or d:GetAttribute("CapitalBay")==17 or d:GetAttribute("GridBay")==17 or d:GetAttribute("Bay")==17) then
      g=d break
     end
    end
   end
   if g and g:IsA("BasePart") then
    c=V(g.Position.X,g.Position.Y+1.7,g.Position.Z)
   end
  end
  return {
   index=17,
   titan=true,
   capital=true,
   center=c,
   floorY=c.Y-1.5,
   checkY=c.Y-1.9,
   lim={12,14,17},
   minDist=20,
   maxDist=135,
   maxH=72,
   nearDist={72,64,92},
  }
 end
 local c=V(2200+(i-14.5)*90,2652,-3375)
 local orb=workspace:FindFirstChild("OrbitalStation")
 if orb then
  local g=orb:FindFirstChild("CapitalBayGrid_"..i,true)
  if not g then
   for _,d in orb:GetDescendants() do
    if d:IsA("BasePart") and d.Name=="BuildGrid" and (d:GetAttribute("BayIndex")==i or d:GetAttribute("CapitalBay")==i or d:GetAttribute("GridBay")==i or d:GetAttribute("Bay")==i) then
     g=d break
    end
   end
  end
  if g and g:IsA("BasePart") then
   c=V(g.Position.X,g.Position.Y+1.7,g.Position.Z)
  end
 end
 return {
  index=i,
  titan=false,
  capital=true,
  center=c,
  floorY=c.Y-1.5,
  checkY=c.Y-1.9,
  lim={7,10,10},
  minDist=16,
  maxDist=78,
  maxH=44,
  nearDist={48,48,66},
 }
end

local TIER_ROMAN={"I","II","III","IV","V"}
local FALLBACK_TIER={
 [143]=1,[144]=2,[145]=3,[146]=4,[147]=4,[152]=5,
 [3]=1,[48]=2,[50]=3,[52]=4,[148]=4,[149]=4,[150]=4,[151]=5,
 [13]=1,[94]=2,[156]=3,[157]=4,[158]=5,
 [14]=1,[95]=2,[159]=3,[160]=4,[161]=5,
 [10]=1,[38]=2,[39]=3,[162]=4,[154]=5,
 [6]=1,[84]=1,[85]=2,[163]=3,[164]=4,
 [7]=1,[86]=1,[87]=2,[165]=3,[166]=4,
 [8]=1,[92]=1,[93]=2,[120]=4,[153]=5,
 [17]=1,[80]=2,[167]=3,[168]=4,[169]=5,
 [155]=5,
}
local function getBlockTier(spec)
 if not spec then return 1 end
 local t=tonumber(spec.tier or spec.miningTier)
 if t and t>=1 then return math.clamp(math.floor(t),1,5) end
 return FALLBACK_TIER[spec.id] or 1
end
local function fmtWeight(mass)
 local m=tonumber(mass) or 0
 if m<=0 then return "0 kg" end
 if m<1 then return string.format("%d kg",math.round(m*1000)) end
 return string.format("%.1f t",m)
end
local function blockKeyStat(spec)
 if not spec then return "" end
 local id,role=spec.id,spec.role
 if role=="engine" then
  local spd=spec.maxSpeed or (id==151 and 960 or id==150 and 680 or id==149 and 520 or id==52 and 500 or id==148 and 450 or (id==50 or id==51) and 400 or (id==48 or id==49) and 340 or 300)
  return string.format("SPD %d SU/s",spd)
 elseif role=="drill" then
  local y=spec.drillYield or (id==152 and 18 or id==147 and 10 or id==146 and 7 or id==90 and 5 or id==145 and 4 or (id==144 or id==89) and 3 or 1)
  return string.format("YIELD %dx",y)
 elseif role=="roaster" or role=="infuser" then
  local b=spec.batch or (id==158 or id==161) and 25 or (id==157 or id==160) and 12 or (id==156 or id==159) and 6 or (id==94 or id==95) and 5 or 1
  return string.format("BATCH %d",b)
 elseif role=="cargo" then
  local c=spec.cargo or (id==153 and 2000 or id==120 and 1000 or id==119 and 500 or id==93 and 180 or id==118 and 250 or id==121 and 35 or id==117 and 25 or id==116 and 20 or id==92 and 12 or 100)
  return string.format("CARGO %d kg",c)
 elseif role=="o2" then
  local o=spec.o2 or (id==164 and 1500 or id==163 and 750 or id==85 and 450 or id==84 and 60 or 120)
  return string.format("O2 %ds",o)
 elseif role=="fuel" then
  local f=spec.fuel or (id==166 and 1200 or id==165 and 550 or id==87 and 340 or id==86 and 45 or 80)
  return string.format("FUEL %du",f)
 elseif role=="battery" then
  local e=spec.energy or (id==162 and 2400 or id==39 and 950 or id==38 and 420 or id==37 and 60 or 150)
  return string.format("ENERGY %d kWh",e)
 elseif role=="generator" then
  local g=spec.genRate or spec.powerGen or (id==154 and 800 or id==45 and 750 or id==44 and 280 or id==43 and 140 or id==42 and 45 or id==40 and 32 or id==41 and 28 or 18)
  local e=spec.energy or (id==154 and 1200 or 0)
  return e>0 and string.format("GEN +%d/s • %d kWh",g,e) or string.format("GEN +%d/s",g)
 elseif role=="shield" then
  local s=spec.shield or (id==169 and 0.85 or id==168 and 0.65 or id==167 and 0.50 or id==80 and 0.45 or 0.25)
  return string.format("SHIELD %d%%",math.round(s*100))
 elseif role=="weapon" or role=="turret" then
  local dmg=spec.damage or (id==155 and 280 or 20)
  return string.format("DMG %d",dmg)
 elseif role=="retro" then
  return string.format("BRAKE %.1fx",spec.brake or 1)
 elseif role=="gyro" then
  return string.format("TORQUE %.1fx",spec.torque or 1)
 end
 return ""
end

D.enterBuild=D.enterBuild or function() return false end

local FLOOR_THIN={[18]=true,[26]=true,[30]=true}
local WALL_THIN={[24]=true,[31]=true}
local GATED_DRILLS={[9]=true,[89]=true,[90]=true}
local SLOT_KEY_INDEX={
 One=1,Two=2,Three=3,Four=4,Five=5,Six=6,Seven=7,Eight=8,Nine=9,
}

function D.panel(s,part,tile,tablet,signal)
 local index=part:GetAttribute("Index")
 local function send(action,n) signal:FireServer("Dock",action,n) end
 local function btn(y,str,fn) return tile(s,32,y,536,72,str,30,white,"233b47",fn) end
 local function depart(a)
  tablet.close(true) send(a,index)
 end
 if index==0 then
  local header=tile(s,16,104,568,75,"SELECT A FREE BAY",33,ice)
  local cells={}
  for n=1,12 do
   cells[n]=tile(s,28+((n-1)%3)*184,185+math.floor((n-1)/3)*80,174,70,"",26,white,"233b47",function()
    if part:GetAttribute("Bay"..n) then tablet.close(true) send("Visit",n)
    elseif not pl:GetAttribute("Bay") then send("Claim",n) end
   end)
  end
  local go=btn(518,"",function()
   local mine=pl:GetAttribute("Bay")
   if mine and mine>=1 and mine<=12 then
    depart("Go")
   elseif not mine then
    for n=1,12 do
     if not part:GetAttribute("Bay"..n) then
      send("Claim",n)
      task.delay(.2,function() if pl:GetAttribute("Bay")==n then depart("Go") end end)
      break
     end
    end
   end
  end)
  go:SetAttribute("DynamicStyle",true)
  local release
  local armed=false
  release=btn(602,"Release bay",function()
   if armed then send("Release") armed=false else
    armed=true release.Text="Confirm release & discard draft"
    task.delay(4,function() armed=false if release.Parent then release.Text="Release bay" end end)
   end
  end)
  release:SetAttribute("DynamicStyle",true)
  local function refresh()
   local mine=pl:GetAttribute("Bay")
   header.Text=mine and string.format("ASSIGNED    /    BAY %02d",mine) or "SELECT A FREE BAY"
   for n,b in cells do
    local used=part:GetAttribute("Bay"..n)
    b.Text=string.format("%02d   %s",n,n==mine and "YOURS" or used and "VISIT" or "FREE")
    b.TextColor3=C(n==mine and gold or used and "8698a1" or ice)
   end
   if mine and mine>=13 then
    go.Text="USE AETHERIA REGISTRY FOR BAY "..mine
    go.TextColor3=C(amber)
   elseif mine then
    go.Text="T2    /    GO TO BAY "..mine
    go.TextColor3=C(green)
   else
    go.Text="[CLAIM & GO] FIRST FREE BAY"
    go.TextColor3=C(ice)
   end
   release.Visible=mine~=nil
  end
  refresh()
  local a=part.AttributeChanged:Connect(refresh)
  local b=pl:GetAttributeChangedSignal("Bay"):Connect(refresh)
  s.Destroying:Connect(function()a:Disconnect() b:Disconnect()end)
 elseif index==100 then
  local header=tile(s,16,102,568,64,"AETHERIA CAPITAL REGISTRY",27,ice)
  local cells={}
  for n=13,16 do
   local slot=n-13
   local col=slot%2
   local row=math.floor(slot/2)
   local b=tile(s,32+col*276,176+row*114,260,100,"",20,white,"1b3240",function()
    if part:GetAttribute("Bay"..n) then tablet.close(true) send("Visit",n)
    elseif not pl:GetAttribute("Bay") then send("Claim",n) end
   end)
   b.TextWrapped=true
   cells[n]=b
  end

  -- Hero Gold Banner Card for TITAN MEGA-YARD 17 (y = 402..504)
  local feeStr=fmtCoins(TITAN_FEE)
  local titanBtn=Instance.new("TextButton",s)
  titanBtn.Position=UDim2.fromOffset(32,402)
  titanBtn.Size=UDim2.fromOffset(536,102)
  titanBtn.BackgroundColor3=C("241b0c")
  titanBtn.BackgroundTransparency=.12
  titanBtn.BorderSizePixel=0
  titanBtn.Text=""
  titanBtn.AutoButtonColor=true
  titanBtn:SetAttribute("DynamicStyle",true)
  Instance.new("UICorner",titanBtn).CornerRadius=UDim.new(0,6)
  local titanStroke=Instance.new("UIStroke",titanBtn)
  titanStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
  titanStroke.Color=C(gold)
  titanStroke.Transparency=.15
  titanStroke.Thickness=1.8

  local titanBar=Instance.new("Frame",titanBtn)
  titanBar.BorderSizePixel=0
  titanBar.Position=UDim2.fromOffset(0,12)
  titanBar.Size=UDim2.fromOffset(5,78)
  titanBar.BackgroundColor3=C(gold)

  local titanTitle=tile(titanBtn,18,16,356,36,"TITAN BAY 17   •   25 × 15 × 35",19,gold,nil,nil,nil,Enum.Font.GothamBold)
  titanTitle.TextXAlignment=Enum.TextXAlignment.Left

  local titanSub=tile(titanBtn,18,54,356,32,"PRICE: "..feeStr.." Space Credits  •  +"..TITAN_BONUS_PCT.."% SALE BONUS",14,amber,nil,nil,nil,Enum.Font.GothamMedium)
  titanSub.TextXAlignment=Enum.TextXAlignment.Left

  local titanBadge=tile(titanBtn,382,30,138,42,feeStr.." Space Credits",13,gold,"36260f",nil,.12,Enum.Font.GothamBold,6)
  titanBadge:SetAttribute("DynamicStyle",true)
  local titanBadgeStroke=Instance.new("UIStroke",titanBadge)
  titanBadgeStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
  titanBadgeStroke.Color=C(gold)
  titanBadgeStroke.Transparency=.2
  titanBadgeStroke.Thickness=1.2

  titanBtn.Activated:Connect(function()
   if part:GetAttribute("Bay17") then tablet.close(true) send("Visit",17)
   elseif not pl:GetAttribute("Bay") then send("Claim",17) end
  end)

  local go=btn(518,"",function()
   local mine=pl:GetAttribute("Bay")
   if mine and mine>=13 and mine<=17 then
    depart("Go")
   elseif not mine then
    for n=13,16 do
     if not part:GetAttribute("Bay"..n) then
      send("Claim",n)
      task.delay(.2,function() if pl:GetAttribute("Bay")==n then depart("Go") end end)
      break
     end
    end
   end
  end)
  go:SetAttribute("DynamicStyle",true)
  local release
  local armed=false
  release=btn(602,"Release capital bay",function()
   if armed then send("Release") armed=false else
    armed=true release.Text="Confirm release & discard draft"
    task.delay(4,function() armed=false if release.Parent then release.Text="Release capital bay" end end)
   end
  end)
  release:SetAttribute("DynamicStyle",true)
  local function refresh()
   local mine=pl:GetAttribute("Bay")
   local leased=pl:GetAttribute("TitanLeased")==true
   if mine==17 then
    header.Text="AETHERIA   /   TITAN BAY 17"
   elseif mine and mine>=13 then
    header.Text=string.format("AETHERIA   /   CAPITAL BAY %02d",mine)
   elseif mine then
    header.Text=string.format("ASSIGNED   /   BAY %02d (ASTER)",mine)
   else
    header.Text="AETHERIA CAPITAL REGISTRY   •   15×11×21"
   end
   for n,b in cells do
    local used=part:GetAttribute("Bay"..n)
    local st=n==mine and "YOURS" or used and "VISIT" or "FREE"
    b.Text=string.format("CAPITAL BAY %02d\n15 × 11 × 21  •  %s",n,st)
    b.TextColor3=C(n==mine and gold or used and "8698a1" or ice)
   end
   local tUsed=part:GetAttribute("Bay17")
   if mine==17 then
    titanBadge.Text="YOURS"
    titanBadge.TextColor3=C(gold)
    titanBadge.BackgroundColor3=C("3d2d0f")
    titanBadgeStroke.Color=C(gold)
    titanStroke.Color=C(gold)
   elseif tUsed then
    titanBadge.Text="VISIT"
    titanBadge.TextColor3=C(ice)
    titanBadge.BackgroundColor3=C("122a38")
    titanBadgeStroke.Color=C(ice)
    titanStroke.Color=C("8698a1")
   elseif leased then
    titanBadge.Text="FREE (OWNED)"
    titanBadge.TextColor3=C(green)
    titanBadge.BackgroundColor3=C("0e2b1f")
    titanBadgeStroke.Color=C(green)
    titanStroke.Color=C(green)
   else
    titanBadge.Text=feeStr.." Space Credits"
    titanBadge.TextColor3=C(gold)
    titanBadge.BackgroundColor3=C("36260f")
    titanBadgeStroke.Color=C(gold)
    titanStroke.Color=C(gold)
   end
   if mine==17 then
    go.Text="GO TO TITAN BAY 17"
    go.TextColor3=C(green)
   elseif mine and mine>=13 then
    go.Text="GO TO CAPITAL BAY "..mine
    go.TextColor3=C(green)
   elseif mine then
    go.Text="USE ASTER REGISTRY FOR BAY "..mine
    go.TextColor3=C(amber)
   else
    go.Text="[CLAIM & GO] FREE CAPITAL BAY"
    go.TextColor3=C(ice)
   end
   release.Visible=mine~=nil
  end
  refresh()
  local a=part.AttributeChanged:Connect(refresh)
  local b=pl:GetAttributeChangedSignal("Bay"):Connect(refresh)
  local c=pl:GetAttributeChangedSignal("TitanLeased"):Connect(refresh)
  s.Destroying:Connect(function()a:Disconnect() b:Disconnect() c:Disconnect()end)
 else
  local isTitan=index==17
  local isCap=index>=13 and index<=17
  local retText=isCap and "T2    /    Return to Aetheria Registry" or "T2    /    Return to registry"
  if index~=pl:GetAttribute("Bay") then
   if index==pl:GetAttribute("CoopBay") then
    local ownerName=part:GetAttribute("CoopOwnerName") or "SHIPYARD OWNER"
    tile(s,16,110,568,66,"CO-OP BUILDER ACCESS",28,green)
    tile(s,32,190,536,54,string.format("BAY %02d  •  OWNER: %s",index,string.upper(tostring(ownerName))),18,ice,"0d202b")
    local info=tile(s,32,256,536,58,"Press B beside the grid to build using your own blocks!",16,gold,"1f1a0d")
    info.TextWrapped=true
    btn(340,retText,function()depart("Return")end)
   else
    tile(s,16,110,568,66,isTitan and "TITAN BAY 17   /   READ ONLY" or (isCap and string.format("CAPITAL BAY %02d   /   READ ONLY",index) or "VISITOR   /   READ ONLY"),26,ice)
    btn(310,retText,function()depart("Return")end)
   end
   return
  end

  -- === CLEAN STAR-CITIZEN OWNER SHIPYARD TERMINAL (fits inside 600×800 above y=695) ===
  local playersSvc=game:GetService("Players")
  local conns={}
  local function setStroke(obj,col,alpha,thick)
   local st=obj:FindFirstChildOfClass("UIStroke")
   if not st then st=Instance.new("UIStroke",obj) st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border end
   st.Color=C(col) st.Transparency=alpha or .5 st.Thickness=thick or 1
   return st
  end
  local function addGlassCard(parent,x,y,w,h,bg,strokeCol,alpha)
   local f=Instance.new("Frame",parent)
   f.Position=UDim2.fromOffset(x,y) f.Size=UDim2.fromOffset(w,h)
   f.BackgroundColor3=C(bg or "0a1622") f.BackgroundTransparency=alpha or .26 f.BorderSizePixel=0
   Instance.new("UICorner",f).CornerRadius=UDim.new(0,4)
   setStroke(f,strokeCol or ice,.72,1)
   return f
  end
  local function parseUserIdSet(raw)
   local set={}
   if type(raw)=="string" and raw~="" then
    for tok in string.gmatch(raw,"%d+") do
     local id=tonumber(tok)
     if id then set[id]=true end
    end
   end
   return set
  end

  -- 1. Header + live status pill (y = 100..146)
  local titleStr=isTitan and "TITAN BAY 17" or string.format(isCap and "CAPITAL BAY %02d" or "SHIPYARD BAY %02d",index)
  local bayTitle=tile(s,32,100,286,46,titleStr,23,isTitan and gold or ice,nil,nil,nil,Enum.Font.GothamBold)
  bayTitle.TextXAlignment=Enum.TextXAlignment.Left

  local statusPill=tile(s,324,106,244,34,"DRAFT • B TO BUILD",13,gold,"261d0f",nil,.18,Enum.Font.GothamBold,17)
  local statusStroke=setStroke(statusPill,gold,.32,1.2)

  -- 2. Terminal Tab Bar (y = 152..182): SHIPYARD | CO-OP / ACCESS
  local activePanelTab="ship"
  local shipPage=Instance.new("Frame",s)
  shipPage.Size=UDim2.fromOffset(600,690) shipPage.BackgroundTransparency=1 shipPage.BorderSizePixel=0
  local coopPage=Instance.new("Frame",s)
  coopPage.Size=UDim2.fromOffset(600,690) coopPage.BackgroundTransparency=1 coopPage.BorderSizePixel=0
  coopPage.Visible=false

  local tabShipBtn,tabCoopBtn
  local tabShipStroke,tabCoopStroke
  local function setPanelTab(which)
   activePanelTab=which
   shipPage.Visible=(which=="ship")
   coopPage.Visible=(which=="coop")
   local isShip=(which=="ship")
   tabShipBtn.BackgroundColor3=C(isShip and "173642" or "0a1622")
   tabShipBtn.TextColor3=C(isShip and ice or "7a909d")
   tabShipStroke.Color=C(isShip and ice or "38515e")
   tabShipStroke.Transparency=isShip and .18 or .6
   tabCoopBtn.BackgroundColor3=C((not isShip) and "0e2b1f" or "0a1622")
   tabCoopBtn.TextColor3=C((not isShip) and green or "7a909d")
   tabCoopStroke.Color=C((not isShip) and green or "38515e")
   tabCoopStroke.Transparency=(not isShip) and .18 or .6
  end

  tabShipBtn=tile(s,32,152,264,30,"MY SHIP",13,ice,"173642",function() setPanelTab("ship") end,.16,Enum.Font.GothamBold,6)
  tabShipBtn:SetAttribute("DynamicStyle",true)
  tabShipStroke=setStroke(tabShipBtn,ice,.18,1.2)
  tabCoopBtn=tile(s,304,152,264,30,"FRIENDS",13,"7a909d","0a1622",function() setPanelTab("coop") end,.22,Enum.Font.GothamBold,6)
  tabCoopBtn:SetAttribute("DynamicStyle",true)
  tabCoopStroke=setStroke(tabCoopBtn,"38515e",.6,1.2)

  -- === SHIPYARD TAB (all y <= 678, >=17px above Close / X at y=695) ===
  -- Primary Action Row (y = 190..238)
  local assembleBtn=tile(shipPage,32,190,262,48,"LOCK & BOARD HELM",16,green,"0b2e1e",function()
   tablet.close(false)
   send("AssembleAndBoard")
  end,.12,Enum.Font.GothamBold,8)
  assembleBtn:SetAttribute("DynamicStyle",true)
  setStroke(assembleBtn,green,.18,1.6)

  local editDraftBtn=tile(shipPage,306,190,136,48,"BUILD NOW (B)",13,gold,"261d0f",function()
   tablet.close(true)
   task.defer(function()
    if D.enterBuild then D.enterBuild() end
   end)
  end,.14,Enum.Font.GothamBold,8)
  editDraftBtn:SetAttribute("DynamicStyle",true)
  setStroke(editDraftBtn,gold,.22,1.4)

  local autoWireBtn=tile(shipPage,448,190,120,48,"AUTO-WIRE ALL",12,ice,"102a38",function()
   send("AutoWireAll")
  end,.14,Enum.Font.GothamBold,8)
  autoWireBtn:SetAttribute("DynamicStyle",true)
  setStroke(autoWireBtn,ice,.22,1.4)

  local boardBtn=tile(shipPage,32,190,262,48,"BOARD HELM",17,green,"0b2e1e",function()
   tablet.close(false)
   send("AssembleAndBoard")
  end,.12,Enum.Font.GothamBold,8)
  boardBtn:SetAttribute("DynamicStyle",true)
  setStroke(boardBtn,green,.18,1.6)

  local unlockBtn=tile(shipPage,306,190,262,48,"UNLOCK & EDIT",16,amber,"261a0c",function()
   send("Unassemble")
  end,.14,Enum.Font.GothamBold,8)
  unlockBtn:SetAttribute("DynamicStyle",true)
  setStroke(unlockBtn,amber,.22,1.4)

  local function refreshLock()
   local locked=pl:GetAttribute("Assembled")==true
   if locked then
    statusPill.Text="LOCKED • READY!"
    statusPill.TextColor3=C(green)
    statusPill.BackgroundColor3=C("0d261c")
    statusStroke.Color=C(green)
    assembleBtn.Visible=false
    editDraftBtn.Visible=false
    autoWireBtn.Visible=false
    boardBtn.Visible=true
    unlockBtn.Visible=true
   else
    statusPill.Text="DRAFT • PRESS B"
    statusPill.TextColor3=C(gold)
    statusPill.BackgroundColor3=C("261d0f")
    statusStroke.Color=C(gold)
    assembleBtn.Visible=true
    editDraftBtn.Visible=true
    autoWireBtn.Visible=true
    boardBtn.Visible=false
    unlockBtn.Visible=false
   end
  end
  refreshLock()
  table.insert(conns,pl:GetAttributeChangedSignal("Assembled"):Connect(refreshLock))

  -- 4-Slot Blueprint Panel (y = 246..434)
  local bpHeader=tile(shipPage,32,246,536,18,"SAVE / LOAD (1–4)",11,"7da3b0",nil,nil,nil,Enum.Font.GothamBold)
  bpHeader.TextXAlignment=Enum.TextXAlignment.Left

  local slotConfirmArmed={}
  for n=1,4 do
   local rowY=266+(n-1)*43
   local card=addGlassCard(shipPage,32,rowY,536,39,"0a1622",ice,.22)

   local bar=Instance.new("Frame",card)
   bar.BorderSizePixel=0 bar.Position=UDim2.fromOffset(0,6) bar.Size=UDim2.fromOffset(3,27)
   bar.BackgroundColor3=C(ice)

   local nameLbl=tile(card,16,0,104,39,"SLOT "..n,15,white,nil,nil,nil,Enum.Font.GothamBold)
   nameLbl.TextXAlignment=Enum.TextXAlignment.Left

   local countLbl=tile(card,120,0,204,39,"0 blocks",13,"738694",nil,nil,nil,Enum.Font.GothamMedium)
   countLbl.TextXAlignment=Enum.TextXAlignment.Left

   local saveBtn
   local saveToken=0
   saveBtn=tile(card,334,5,94,29,"SAVE",12,gold,"261d0f",function()
    local curCount=pl:GetAttribute("Slot"..n.."Count") or 0
    if curCount>0 and not slotConfirmArmed[n] then
     slotConfirmArmed[n]=true
     saveToken+=1
     local tok=saveToken
     saveBtn.Text="OVERWRITE?"
     saveBtn.TextSize=11
     saveBtn.TextColor3=C(ghostRed)
     setStroke(saveBtn,ghostRed,.2,1.2)
     task.delay(3.5,function()
      if saveToken==tok and slotConfirmArmed[n] then
       slotConfirmArmed[n]=false
       if saveBtn.Parent then
        saveBtn.Text="SAVE"
        saveBtn.TextSize=12
        saveBtn.TextColor3=C(gold)
        setStroke(saveBtn,gold,.42,1)
       end
      end
     end)
     return
    end
    slotConfirmArmed[n]=false
    saveToken+=1
    saveBtn.Text="SAVE"
    saveBtn.TextSize=12
    saveBtn.TextColor3=C(gold)
    setStroke(saveBtn,gold,.42,1)
    send("Save",n)
   end,.20,Enum.Font.GothamBold,5)
   saveBtn:SetAttribute("DynamicStyle",true)
   setStroke(saveBtn,gold,.42,1)

   local loadBtn=tile(card,436,5,88,29,"LOAD",12,ice,"112633",function()
    send("Load",n)
   end,.20,Enum.Font.GothamBold,5)
   loadBtn:SetAttribute("DynamicStyle",true)
   setStroke(loadBtn,ice,.42,1)

   local function refreshSlot()
    local c=pl:GetAttribute("Slot"..n.."Count") or 0
    countLbl.Text=tostring(c).." blocks"
    countLbl.TextColor3=C(c>0 and ice or "6e818d")
    bar.BackgroundColor3=C(c>0 and ice or "263b47")
    loadBtn.TextColor3=C(c>0 and ice or "6e818d")
   end
   refreshSlot()
   table.insert(conns,pl:GetAttributeChangedSignal("Slot"..n.."Count"):Connect(refreshSlot))
  end

  -- Cheerful MY COFFEE CARGO card (y = 444..622)
  local logCard=addGlassCard(shipPage,32,444,536,178,"0b1a24",gold,.14)
  setStroke(logCard,gold,.32,1.4)
  local logAccent=Instance.new("Frame",logCard)
  logAccent.BorderSizePixel=0 logAccent.Position=UDim2.fromOffset(0,0) logAccent.Size=UDim2.fromOffset(536,3)
  logAccent.BackgroundColor3=C(gold) logAccent.BackgroundTransparency=.1

  local logTitle=tile(logCard,16,8,280,22,"MY COFFEE CARGO",14,gold,nil,nil,nil,Enum.Font.GothamBold)
  logTitle.TextXAlignment=Enum.TextXAlignment.Left
  local logSub=tile(logCard,296,8,224,22,"EASY SELL • +25% AT SHOP",11,green,nil,nil,nil,Enum.Font.GothamBold)
  logSub.TextXAlignment=Enum.TextXAlignment.Right

  local shipKgLbl=tile(logCard,14,34,250,36,"ON SHIP: 0.0 kg",15,ice,"060d14",nil,.18,Enum.Font.GothamBold,6)
  setStroke(shipKgLbl,ice,.45,1.1)
  local vaultKgLbl=tile(logCard,272,34,250,36,"AT COFFEE SHOP: 0.0 kg",14,green,"060d14",nil,.18,Enum.Font.GothamBold,6)
  setStroke(vaultKgLbl,green,.45,1.1)

  local function refreshLogistics()
   local sc=tonumber(pl:GetAttribute("ShipCargoKg")) or 0
   local vc=tonumber(pl:GetAttribute("VaultCoffeeKg")) or 0
   shipKgLbl.Text=string.format("ON SHIP: %.1f kg",sc)
   vaultKgLbl.Text=string.format("AT COFFEE SHOP: %.1f kg",vc)
  end
  refreshLogistics()
  table.insert(conns,pl:GetAttributeChangedSignal("ShipCargoKg"):Connect(refreshLogistics))
  table.insert(conns,pl:GetAttributeChangedSignal("VaultCoffeeKg"):Connect(refreshLogistics))

  local depBtn=tile(logCard,14,76,250,32,"LOAD TO SHIP",12,green,"0d241b",function()
   signal:FireServer("Dock","TransferCargo",0,"DepositAll")
  end,.18,Enum.Font.GothamBold,6)
  depBtn:SetAttribute("DynamicStyle",true)
  setStroke(depBtn,green,.36,1)

  local wdrBtn=tile(logCard,272,76,250,32,"TAKE TO BAG",12,ice,"0f2532",function()
   signal:FireServer("Dock","TransferCargo",0,"WithdrawAll")
  end,.18,Enum.Font.GothamBold,6)
  wdrBtn:SetAttribute("DynamicStyle",true)
  setStroke(wdrBtn,ice,.36,1)

  local xferBtn=tile(logCard,14,116,346,50,"SEND TO COFFEE SHOP (+25% Space Credits!)",13,green,"0a2e1e",function()
   signal:FireServer("Dock","TransferToExchange",0,"All")
  end,.08,Enum.Font.GothamBold,8)
  xferBtn:SetAttribute("DynamicStyle",true)
  setStroke(xferBtn,green,.14,1.6)

  local sellDockBtn=tile(logCard,368,116,154,50,"SELL HERE (1×)",13,gold,"261d0f",function()
   signal:FireServer("Dock","SellAtDock",0,"All")
  end,.14,Enum.Font.GothamBold,8)
  sellDockBtn:SetAttribute("DynamicStyle",true)
  setStroke(sellDockBtn,gold,.26,1.3)

  -- Bottom Utility Row (y = 632..678, 17px above Close / X at y = 695)
  local skiffArmed=false
  local skiffTok=0
  local skiffBtn
  skiffBtn=tile(shipPage,32,632,172,46,"STARTER SHIP",14,ice,"122633",function()
   if (pl:GetAttribute("Used") or 0)>0 and not skiffArmed then
    skiffArmed=true
    skiffTok+=1
    local tok=skiffTok
    skiffBtn.Text="REPLACE?"
    skiffBtn.TextColor3=C(amber)
    setStroke(skiffBtn,amber,.15,1.4)
    task.delay(3.5,function()
     if skiffTok==tok and skiffArmed then
      skiffArmed=false
      if skiffBtn.Parent then
       skiffBtn.Text="STARTER SHIP"
       skiffBtn.TextColor3=C(ice)
       setStroke(skiffBtn,ice,.42,1.2)
      end
     end
    end)
    return
   end
   skiffArmed=false
   skiffTok+=1
   skiffBtn.Text="STARTER SHIP"
   skiffBtn.TextColor3=C(ice)
   setStroke(skiffBtn,ice,.42,1.2)
   send("Example")
  end,.20,Enum.Font.GothamBold,8)
  skiffBtn:SetAttribute("DynamicStyle",true)
  setStroke(skiffBtn,ice,.42,1.2)

  local clearArmed=false
  local clearTok=0
  local clearBtn
  clearBtn=tile(shipPage,214,632,172,46,"CLEAR",14,ghostRed,"2a1214",function()
   if clearArmed then
    clearArmed=false
    clearTok+=1
    clearBtn.Text="CLEAR"
    send("Clear")
   else
    clearArmed=true
    clearTok+=1
    local tok=clearTok
    clearBtn.Text="CONFIRM?"
    setStroke(clearBtn,ghostRed,.1,1.4)
    task.delay(3.5,function()
     if clearTok==tok and clearArmed then
      clearArmed=false
      if clearBtn.Parent then
       clearBtn.Text="CLEAR"
       setStroke(clearBtn,ghostRed,.45,1)
      end
     end
    end)
   end
  end,.20,Enum.Font.GothamBold,8)
  clearBtn:SetAttribute("DynamicStyle",true)
  setStroke(clearBtn,ghostRed,.42,1.2)

  local regBtn=tile(shipPage,396,632,172,46,"REGISTRY",14,white,"172834",function()
   depart("Return")
  end,.22,Enum.Font.GothamBold,8)
  regBtn:SetAttribute("DynamicStyle",true)
  setStroke(regBtn,ice,.48,1.2)

  -- === CO-OP / ACCESS TAB (all y <= 676, >=19px above Close / X at y=695) ===
  local removeAnyBtn=tile(coopPage,32,194,536,46,"GUESTS DELETE ANY BLOCK: OFF",15,amber,"241a0d",function()
   signal:FireServer("Dock","ToggleRemoveAny")
  end,.18,Enum.Font.GothamBold,4)
  removeAnyBtn:SetAttribute("DynamicStyle",true)
  local removeAnyStroke=setStroke(removeAnyBtn,amber,.3,1.3)

  local infoCard=addGlassCard(coopPage,32,248,536,46,"0a1c26",ice,.2)
  local infoTxt=tile(infoCard,14,0,378,46,"Invited friends build using their OWN blocks & inventory!",12,ice,nil,nil,nil,Enum.Font.GothamMedium)
  infoTxt.TextXAlignment=Enum.TextXAlignment.Left
  infoTxt.TextWrapped=true

  local contribPill=tile(infoCard,396,8,128,30,"GUEST BLKS: 0",11,green,"0d261c",nil,.16,Enum.Font.GothamBold,4)
  setStroke(contribPill,green,.35,1)

  local onlineHdr=tile(coopPage,32,304,536,20,"ONLINE PLAYERS",12,"7da3b0",nil,nil,nil,Enum.Font.GothamBold)
  onlineHdr.TextXAlignment=Enum.TextXAlignment.Left

  local coopList=Instance.new("ScrollingFrame",coopPage)
  coopList.Position=UDim2.fromOffset(32,328)
  coopList.Size=UDim2.fromOffset(536,300)
  coopList.BackgroundColor3=C("060e16")
  coopList.BackgroundTransparency=.35
  coopList.BorderSizePixel=0
  coopList.ScrollBarThickness=5
  coopList.ScrollBarImageColor3=C(ice)
  coopList.ScrollBarImageTransparency=.35
  coopList.CanvasSize=UDim2.fromOffset(0,0)
  coopList.AutomaticCanvasSize=Enum.AutomaticSize.Y
  coopList.ScrollingDirection=Enum.ScrollingDirection.Y
  Instance.new("UICorner",coopList).CornerRadius=UDim.new(0,5)
  setStroke(coopList,ice,.7,1)

  local coopPad=Instance.new("UIPadding",coopList)
  coopPad.PaddingTop=UDim.new(0,8) coopPad.PaddingBottom=UDim.new(0,8)
  coopPad.PaddingLeft=UDim.new(0,8) coopPad.PaddingRight=UDim.new(0,8)

  local coopLayout=Instance.new("UIListLayout",coopList)
  coopLayout.Padding=UDim.new(0,8)
  coopLayout.SortOrder=Enum.SortOrder.LayoutOrder

  local coopFootLbl=tile(coopPage,32,636,352,40,"Changes sync live to invited builders.",12,"7a909d",nil,nil,nil,Enum.Font.GothamMedium)
  coopFootLbl.TextXAlignment=Enum.TextXAlignment.Left

  local coopRegBtn=tile(coopPage,396,636,172,40,"REGISTRY",13,white,"172834",function()
   depart("Return")
  end,.26,Enum.Font.GothamBold,4)
  setStroke(coopRegBtn,ice,.55,1)

  local function refreshCoop()
   local removeAny=part:GetAttribute("CoopRemoveAny")==true
   removeAnyBtn.Text=removeAny and "GUESTS DELETE ANY BLOCK: ON" or "GUESTS DELETE ANY BLOCK: OFF"
   removeAnyBtn.TextColor3=C(removeAny and ghostRed or amber)
   removeAnyBtn.BackgroundColor3=C(removeAny and "2e1214" or "241a0d")
   removeAnyStroke.Color=C(removeAny and ghostRed or amber)

   local contrib=part:GetAttribute("CoopContribCount") or 0
   contribPill.Text="GUEST BLKS: "..tostring(contrib)

   for _,ch in coopList:GetChildren() do
    if ch:IsA("GuiObject") then ch:Destroy() end
   end

   local builders=parseUserIdSet(part:GetAttribute("CoopBuilders"))
   local invited=parseUserIdSet(part:GetAttribute("CoopInvited"))
   local others={}
   for _,p in playersSvc:GetPlayers() do
    if p~=pl then table.insert(others,p) end
   end

   if #others==0 then
    local emptyLbl=tile(coopList,0,0,510,72,"No other players online yet — invite friends to build together!",14,"8698a1",nil,nil,nil,Enum.Font.GothamMedium)
    emptyLbl.TextWrapped=true
    return
   end

   table.sort(others,function(a,b) return a.Name<b.Name end)
   for idx,p in others do
    local uid=p.UserId
    local isB=builders[uid]==true
    local isI=invited[uid]==true
    local row=addGlassCard(coopList,0,0,510,64,"0b1824",isB and green or isI and gold or "354b57",.18)
    row.LayoutOrder=idx

    local pName=tile(row,12,8,200,24,p.DisplayName or p.Name,14,white,nil,nil,nil,Enum.Font.GothamBold)
    pName.TextXAlignment=Enum.TextXAlignment.Left
    pName.TextTruncate=Enum.TextTruncate.AtEnd

    local stText=isB and "BUILDER" or isI and "INVITED" or "GUEST"
    local stCol=isB and green or isI and gold or "8698a1"
    local stBg=isB and "0d261c" or isI and "261d0f" or "16242e"
    local stBadge=tile(row,12,34,76,20,stText,10,stCol,stBg,nil,.14,Enum.Font.GothamBold,4)
    setStroke(stBadge,stCol,.35,1)

    local idLbl=tile(row,94,34,116,20,"@"..p.Name,10,"768a96",nil,nil,nil,Enum.Font.GothamMedium)
    idLbl.TextXAlignment=Enum.TextXAlignment.Left
    idLbl.TextTruncate=Enum.TextTruncate.AtEnd

    local invBtn=tile(row,186,16,128,32,"INVITE AS BUILDER",10,gold,"261d0f",function()
     signal:FireServer("Dock","InviteBuilder",uid)
    end,.2,Enum.Font.GothamBold,4)
    invBtn:SetAttribute("DynamicStyle",true)
    setStroke(invBtn,gold,.4,1)

    local bldBtn=tile(row,320,16,104,32,isB and "BUILD: ON" or "BUILD: OFF",11,isB and green or ice,isB and "0d261c" or "112633",function()
     signal:FireServer("Dock","ToggleBuilder",uid)
    end,.2,Enum.Font.GothamBold,4)
    bldBtn:SetAttribute("DynamicStyle",true)
    setStroke(bldBtn,isB and green or ice,.35,1)

    local kickBtn=tile(row,430,16,70,32,"KICK",11,ghostRed,"2a1214",function()
     signal:FireServer("Dock","KickGuest",uid)
    end,.2,Enum.Font.GothamBold,4)
    kickBtn:SetAttribute("DynamicStyle",true)
    setStroke(kickBtn,ghostRed,.4,1)
   end
  end

  refreshCoop()
  table.insert(conns,playersSvc.PlayerAdded:Connect(refreshCoop))
  table.insert(conns,playersSvc.PlayerRemoving:Connect(refreshCoop))
  table.insert(conns,part.AttributeChanged:Connect(refreshCoop))

  s.Destroying:Connect(function()
   for _,cn in conns do cn:Disconnect() end
  end)
 end
end

function D.init(signal,freeze,canResume)
 loadCapitalBlocks()
 local allBlocks=(CB and CB.blocks) or FALLBACK_BLOCKS
 local byTab={}
 for _,tab in INV_TABS do byTab[tab.id]={} end
 local specById={}
 for _,spec in allBlocks do specById[spec.id]=spec end
 for _,id in ESSENTIALS_IDS do
  if specById[id] then table.insert(byTab.ESSENTIALS,specById[id]) end
 end
 for _,spec in allBlocks do
  local id,cat,role=spec.id,spec.cat,spec.role
  table.insert(byTab.ALL,spec)
  -- HULL & SHAPES
  if cat=="Structure" and role~="door" and role~="hangarDoor" and role~="rampDoor" and role~="landingGear" and id~=140 then
   table.insert(byTab.HULL,spec)
  elseif id==139 then
   table.insert(byTab.HULL,spec)
  end
  -- ENGINES & FLIGHT
  if cat=="Propulsion" or role=="helm" or role=="landingGear" or role=="engine" or (id>=148 and id<=151) then
   table.insert(byTab.ENGINES,spec)
  end
  -- MINING & FARM
  if role=="drill" or role=="roaster" or role=="infuser" or role=="cargo" or role=="refinery" or (id>=143 and id<=147) or id==152 or id==153 or (id>=156 and id<=161) then
   table.insert(byTab.MINING,spec)
  end
  -- WEAPONS & TOOLS
  if cat=="Weapons" or role=="drill" or role=="gunnerSeat" or role=="shield" or (id>=143 and id<=147) or id==152 or id==155 or (id>=167 and id<=169) then
   table.insert(byTab.WEAPONS,spec)
  end
  -- POWER & PIPES
  if cat=="Power" or spec.isPipe==true or isStorageSpec(spec) or role=="o2" or role=="fuel" or role=="o2Gen"
   or role=="roaster" or role=="infuser" or role=="refinery" or role=="dockConnector" or role=="engineerSeat"
   or (id>=156 and id<=166) then
   table.insert(byTab.POWER,spec)
  end
  -- ROOMS & DOORS
  if role=="door" or role=="hangarDoor" or role=="rampDoor" or role=="gravity" or role=="airVent"
   or role=="o2Gen" or role=="breachSensor" or role=="medPod" or role=="crewSeat" or isStorageSpec(spec)
   or cat=="Logic" or id==26 or id==27 or id==28 or id==29 or id==30 or id==31 or id==64 or id==68
   or (id>=122 and id<=127) or id==138 or id==139 or id==140 then
   table.insert(byTab.ROOMS,spec)
  end
  -- DECOR & FUN
  if isDecorSpec(spec) or id==12 or id==15 or id==63 or id==64 or id==65 or id==66 or id==67 or id==68 or id==100 then
   table.insert(byTab.DECOR,spec)
  end
 end

 local gui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
 gui.ResetOnSpawn=false gui.IgnoreGuiInset=true gui.DisplayOrder=14

 local function styleGlass(a,strokeColor,alpha,radius)
  a.BackgroundColor3=C("060d14") a.BackgroundTransparency=alpha or .18 a.BorderSizePixel=0
  local corner=Instance.new("UICorner",a) corner.CornerRadius=UDim.new(0,radius or 4)
  local stroke=Instance.new("UIStroke",a) stroke.Thickness=1 stroke.Color=C(strokeColor or ice) stroke.Transparency=.62
  stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
  return stroke
 end

 local function label(y,w,h,plain)
  local a=Instance.new("TextLabel",gui)
  a.AnchorPoint=Vector2.new(.5,.5) a.Position=UDim2.fromScale(.5,y)
  a.Size=UDim2.fromScale(w,h) a.TextColor3=C(ice) a.BackgroundColor3=C("060d14")
  a.Font=Enum.Font.GothamMedium a.TextScaled=true a.BorderSizePixel=0 a.Visible=false
  if not plain then styleGlass(a,ice,.2,4) end
  local limit=Instance.new("UITextSizeConstraint",a) limit.MaxTextSize=16
  return a
 end

 local hud=label(.052,.78,.042)
 local conveyorBanner=label(.098,.64,.034)
 local conveyorStroke=conveyorBanner:FindFirstChildOfClass("UIStroke")
 local conveyorLim=conveyorBanner:FindFirstChildOfClass("UITextSizeConstraint")
 if conveyorLim then conveyorLim.MaxTextSize=13 end
 conveyorBanner.Font=Enum.Font.GothamBold

 local hint=label(.972,.82,.028)
 local hintLim=hint:FindFirstChildOfClass("UITextSizeConstraint")
 if hintLim then hintLim.MaxTextSize=12 end
 hint.BackgroundTransparency=.45

 local fade=label(.5,1,1,true) fade.Text="" fade.ZIndex=12

 -- Center crosshair dot for Walk-and-Build Mode
 local crosshair=Instance.new("Frame",gui)
 crosshair.AnchorPoint=Vector2.new(.5,.5)
 crosshair.Position=UDim2.fromScale(.5,.5)
 crosshair.Size=UDim2.fromOffset(8,8)
 crosshair.BackgroundColor3=C(ice)
 crosshair.BackgroundTransparency=.1
 crosshair.BorderSizePixel=0
 crosshair.Visible=false
 Instance.new("UICorner",crosshair).CornerRadius=UDim.new(1,0)
 local chStroke=Instance.new("UIStroke",crosshair)
 chStroke.Color=C("060d14") chStroke.Thickness=1.5 chStroke.Transparency=.25

 -- Build Ghost + crisp SelectionBox outline
 local ghost=Instance.new("Part")
 ghost.Name="BuildGhost"
 ghost.Anchored=true ghost.CanCollide=false ghost.CanTouch=false ghost.CanQuery=false
 ghost.CastShadow=false
 ghost.Size=V(2.94,2.94,2.94) ghost.Transparency=.58 ghost.Material=Enum.Material.ForceField

 local ghostOutline=Instance.new("SelectionBox",ghost)
 ghostOutline.Name="GhostOutline"
 ghostOutline.Adornee=ghost
 ghostOutline.Color3=C(ice)
 ghostOutline.LineThickness=0.055
 ghostOutline.SurfaceTransparency=1
 ghostOutline.Transparency=.08

 -- Bright cyan 3D Forward Direction Arrow (shaft + dual angled chevron fins + tiny FWD tag)
 local ghostArrow=Instance.new("Model")
 ghostArrow.Name="BuildGhostArrow"
 local function arrowPart(name,size,cf,color)
  local a=Instance.new("Part")
  a.Name=name a.Anchored=true a.CanCollide=false a.CanTouch=false a.CanQuery=false
  a.CastShadow=false a.Material=Enum.Material.Neon a.Color=C(color or "00fff2")
  a.Transparency=.1 a.Size=size a.CFrame=cf a.Parent=ghostArrow
  return a
 end
 local arrowShaft=arrowPart("Shaft",V(.24,.24,1.35),F(0,0,0),"00fff2")
 arrowPart("FinL",V(.22,.22,.72),F(-.22,0,-.45)*CFrame.Angles(0,math.rad(-38),0),"00fff2")
 arrowPart("FinR",V(.22,.22,.72),F(.22,0,-.45)*CFrame.Angles(0,math.rad(38),0),"00fff2")
 ghostArrow.PrimaryPart=arrowShaft
 local arrowBb=Instance.new("BillboardGui",arrowShaft)
 arrowBb.Size=UDim2.fromOffset(44,18) arrowBb.StudsOffset=V(0,.85,0) arrowBb.AlwaysOnTop=true
 local arrowTxt=Instance.new("TextLabel",arrowBb)
 arrowTxt.BackgroundTransparency=1 arrowTxt.Size=UDim2.fromScale(1,1)
 arrowTxt.Text="FWD" arrowTxt.Font=Enum.Font.GothamBold arrowTxt.TextSize=11 arrowTxt.TextColor3=C("84fff8")

 local srcGhost=Instance.new("Part")
 srcGhost.Name="WireSourceGhost"
 srcGhost.Anchored=true srcGhost.CanCollide=false srcGhost.CanTouch=false srcGhost.CanQuery=false
 srcGhost.CastShadow=false
 srcGhost.Size=V(3.16,3.16,3.16) srcGhost.Transparency=.45 srcGhost.Material=Enum.Material.ForceField srcGhost.Color=C(gold)

 -- State
 local hotbar=table.clone(DEFAULT_HOTBAR)
 local activeSlot=1
 local activeKind=hotbar[activeSlot]
 local deleteMode=false
 local walkMode=false
 local invOpen=false
 local activeTab="ESSENTIALS"
 local searchQuery=""
 local previewGen=0
 local previewsDirty=true
 local ux={ownedOnly=false,hoveredId=nil,delCell=nil,pickKind=nil,guiSvc=game:GetService("GuiService")}
 local buildRot,cell,angle,camHeight,camDist=0,nil,0,16,20
 local canPlace=false
 local outOfStockPreview=false
 local moveUp,moveDown=false,false
 local wireMode,wireChannel,wireSrc=false,1,nil
 local wireFolder=nil
 local wireSig=""
 local wireHit=nil
 local lastWireHoverKey=nil
 local lastConvWarn,lastConvOk=nil,nil
 local lastStatsSig=""
 local oldFov,oldIcon

 local chInfo={
  {label="CH 1",name="MINING",color="68ede7"},
  {label="CH 2",name="COFFEE LAB",color="ffb971"},
  {label="CH 3",name="DOORS / AUX",color="66e896"},
  {label="CH 4",name="WPN / SHIELD",color="c6a4ff"},
 }

 local function isDrillLocked(mKind)
  return GATED_DRILLS[mKind]==true and (pl:GetAttribute("ToolTier") or 1)<4 and (pl:GetAttribute("Stock"..mKind) or 0)<=0
 end

 local function parseLinks(str)
  local out={}
  if type(str)~="string" or str=="" then return out end
  for token in string.gmatch(str,"[^;]+") do
   local s,d,ch=string.match(token,"^(%d+):(%d+):(%d+)$")
   if s and d and ch then
    table.insert(out,{tonumber(s),tonumber(d),tonumber(ch)})
   end
  end
  return out
 end

 local function clearWireVisuals()
  if wireFolder then wireFolder:Destroy() wireFolder=nil end
  wireSig=""
  lastWireHoverKey=nil
  srcGhost.Parent=nil
 end

 local function friendlyPipeText(raw)
  local s=tostring(raw or "")
  s=string.gsub(s,"^%s*(.-)%s*$","%1")
  if s=="" then return "ALL GOOD!" end
  return string.upper(s)
 end

 local function updateConveyorBanner(frame)
  if not edit then conveyorBanner.Visible=false lastConvWarn=nil lastConvOk=nil return end
  local w=frame and frame:GetAttribute("ConveyorWarn")
  local ok=frame and frame:GetAttribute("ConveyorOk")
  if w==lastConvWarn and ok==lastConvOk then return end
  lastConvWarn=w lastConvOk=ok
  if type(w)=="string" and w~="" then
   conveyorBanner.Visible=true
   conveyorBanner.Text=friendlyPipeText(w)
   conveyorBanner.TextColor3=C(amber)
   conveyorBanner.BackgroundColor3=C("26180a")
   conveyorBanner.BackgroundTransparency=.12
   if conveyorStroke then conveyorStroke.Color=C(amber) conveyorStroke.Transparency=.24 end
  elseif ok==true then
   conveyorBanner.Visible=true
   conveyorBanner.Text="PIPES: ALL GOOD!"
   conveyorBanner.TextColor3=C(green)
   conveyorBanner.BackgroundColor3=C("0b2217")
   conveyorBanner.BackgroundTransparency=.18
   if conveyorStroke then conveyorStroke.Color=C(green) conveyorStroke.Transparency=.36 end
  else
   conveyorBanner.Visible=false
  end
 end

 local function updateBanners()
  if not edit then return end
  local m=editMeta or bayMeta(pl:GetAttribute("Bay"))
  local bayTag
  if m and m.isCoop then
   bayTag=string.format("CO-OP BUILD  •  BAY %d  •  YOUR OWN BLOCKS",m.index)
  elseif m and m.titan then
   bayTag="TITAN BAY 17  •  25×15×35"
  elseif m and m.capital then
   bayTag=string.format("CAPITAL BAY %02d  •  15×11×21",m.index)
  elseif m then
   bayTag=string.format("BAY %02d",m.index)
  else
   bayTag="BUILD DECK"
  end
  local camTag=walkMode and "WALK" or "ORBIT"
  local deg=(buildRot%4)*90
  if wireMode then
   local info=chInfo[wireChannel]
   local srcText=wireSrc and ("Source #"..wireSrc) or "Click Controller → Target"
   hud.Text=bayTag.."  •  WIRE "..info.label.." "..info.name.."  •  "..srcText
   hud.TextColor3=C(info.color)
   hint.Text="LMB Wire  •  1-4 Channel  •  RMB Clear Src  •  V "..camTag.."  •  C Exit Wire  •  B Exit Build"
  elseif deleteMode then
   hud.Text=bayTag.."  •  DELETE MODE  •  "..camTag.."  •  Click any block to remove"
   hud.TextColor3=C(ghostRed)
   hint.Text="LMB Remove Block  •  1-9 Hotbar  •  X Exit Delete  •  E Inventory  •  V "..camTag.."  •  B Exit"
  elseif outOfStockPreview then
   local spec=getSpec(activeKind)
   local selName=spec and spec.name or ("Block #"..activeKind)
   hud.Text=bayTag.."  •  "..selName.."  •  ROT "..deg.."°  •  OUT OF STOCK — VISIT THE PARTS SHOP!"
   hud.TextColor3=C(amber)
   hint.Text="1-9 Hotbar  •  E Blocks  •  R/Shift+R Rotate  •  RMB Delete  •  MMB Pick  •  V "..camTag.."  •  C Wire  •  B Exit"
  else
   local spec=getSpec(activeKind)
   local selName=spec and spec.name or ("Block #"..activeKind)
   hud.Text=bayTag.."  •  "..selName.."  •  ROT "..deg.."°  •  "..camTag
   hud.TextColor3=C(m and m.isCoop and green or ice)
   if walkMode then
    hint.Text="LMB Place  •  RMB Del  •  MMB Pick  •  E Blocks  •  R/Shift+R Rot  •  V Orbit  •  C Wire  •  B Exit"
   else
    hint.Text="LMB Place  •  RMB Del  •  MMB Pick  •  WASD/Q/Scroll  •  E Blocks  •  R/Shift+R Rot  •  V Walk  •  B Exit"
   end
  end
 end

 -- === LIVE SHIP STATS BAR (compact Star Citizen glass strip directly above hotbar) ===
 local statsBar=Instance.new("Frame",gui)
 statsBar.Name="LiveShipStatsBar"
 statsBar.AnchorPoint=Vector2.new(.5,1)
 statsBar.Position=UDim2.new(.5,0,.952,-102)
 statsBar.Size=UDim2.fromOffset(788,28)
 statsBar.Visible=false
 styleGlass(statsBar,ice,.16,6)
 local statsBarStroke=statsBar:FindFirstChildOfClass("UIStroke")
 if statsBarStroke then statsBarStroke.Transparency=.48 end
 local function makeStatCell(x,w,txt,col)
  local l=Instance.new("TextLabel",statsBar)
  l.BackgroundTransparency=1 l.Position=UDim2.fromOffset(x,0) l.Size=UDim2.fromOffset(w,28)
  l.Font=Enum.Font.GothamBold l.TextSize=11 l.TextColor3=C(col or ice) l.Text=txt
  l.TextTruncate=Enum.TextTruncate.AtEnd
  return l
 end
 local function statSep(x)
  local f=Instance.new("Frame",statsBar)
  f.BorderSizePixel=0 f.Position=UDim2.fromOffset(x,6) f.Size=UDim2.fromOffset(1,16)
  f.BackgroundColor3=C(ice) f.BackgroundTransparency=.72
 end
 local statMassLbl=makeStatCell(10,136,"WEIGHT: 0.0 t",white)
 statSep(150)
 local statSpdLbl=makeStatCell(156,144,"TOP SPEED: 65",gold)
 statSep(304)
 local statAccLbl=makeStatCell(310,118,"BOOST: 0",ice)
 statSep(432)
 local statPipeLbl=makeStatCell(442,336,"PIPES: ALL GOOD!",green)
 statPipeLbl.TextXAlignment=Enum.TextXAlignment.Left

 local AirframeMod
 local function getAirframe()
  if AirframeMod then return AirframeMod end
  local inst=rep:FindFirstChild("Airframe")
  if inst then
   local ok,mod=pcall(require,inst)
   if ok and type(mod)=="table" and type(mod.analyze)=="function" then AirframeMod=mod end
  end
  return AirframeMod
 end

 local function updateLiveShipStats(frame,center)
  if not edit or invOpen then statsBar.Visible=false return end
  statsBar.Visible=true
  if not frame then
   if lastStatsSig~="EMPTY" then
    lastStatsSig="EMPTY"
    statMassLbl.Text="WEIGHT: 0.0 t"
    statSpdLbl.Text="TOP SPEED: 65"
    statAccLbl.Text="BOOST: 0"
    statPipeLbl.Text="PIPES: ALL GOOD!"
    statPipeLbl.TextColor3=C(green)
   end
   return
  end
  local parts=frame:GetChildren()
  local cWarn=tostring(frame:GetAttribute("ConveyorWarn") or "")
  local afWarn=tostring(frame:GetAttribute("AirframeWarn") or "")
  local bRev=tostring(frame:GetAttribute("BuildRev") or 0)
  local sig=tostring(#parts).."|"..bRev.."|"..cWarn.."|"..afWarn.."|"..tostring(frame:GetAttribute("ConveyorOk"))
  if sig==lastStatsSig then return end
  lastStatsSig=sig
  local byMod={}
  for _,p in parts do
   if p:IsA("BasePart") then
    local idx=p:GetAttribute("Module")
    local kind=p:GetAttribute("ModuleKind")
    if idx and kind and not byMod[idx] then
     local cellAttr=p:GetAttribute("Cell")
     local cx,cy,cz=0,0,0
     if typeof(cellAttr)=="Vector3" then
      cx,cy,cz=cellAttr.X,cellAttr.Y,cellAttr.Z
     elseif center then
      cx=math.round((p.Position.X-center.X)/3)
      cy=math.round((p.Position.Y-center.Y)/3)
      cz=math.round((p.Position.Z-center.Z)/3)
     end
     local rot=p:GetAttribute("ModuleRot") or p:GetAttribute("Rot") or 0
     byMod[idx]={cx,cy,cz,kind,rot}
    end
   end
  end
  local blocks={}
  local hasHelm,hasEng,hasGyro=false,false,false
  for _,b in byMod do
   table.insert(blocks,b)
   local bk=b[4]
   if bk==2 or bk==59 or bk==60 then hasHelm=true end
   if bk==3 or (bk>=47 and bk<=52) or (bk>=148 and bk<=151) then hasEng=true end
   if bk==4 or (bk>=55 and bk<=57) then hasGyro=true end
  end
  local totalMass,maxSpd,accel=0,0,0
  local pipeWarns={}
  local af=getAirframe()
  if af then
   local okA,res=pcall(af.analyze,blocks)
   if okA and type(res)=="table" then
    totalMass=tonumber(res.totalMass) or 0
    maxSpd=tonumber(res.maxSpeed) or 65
    accel=tonumber(res.accelPreview) or 0
    if res.pipeGraph and type(res.pipeGraph.warnings)=="table" then
     pipeWarns=res.pipeGraph.warnings
    end
   end
  end
  if totalMass<=0 and #blocks>0 then
   local totalThrust,propCount=0,0
   for _,b in blocks do
    local kind=b[4]
    local spec=getSpec(kind)
    local m
    if CB and type(CB.mass)=="function" then
     m=CB.mass(kind)
    elseif spec and type(spec.mass)=="number" and spec.mass>0 then
     m=spec.mass
    else
     m=1.8
    end
    totalMass+=m
    if (spec and spec.role=="engine") or kind==3 or (kind>=47 and kind<=52) or (kind>=148 and kind<=151) then
     propCount+=1
     totalThrust+=(spec and type(spec.thrust)=="number") and spec.thrust or 47
     local spd=(CB and type(CB.maxSpeed)=="function") and CB.maxSpeed(kind) or (spec and spec.maxSpeed)
     if not spd then
      spd=(kind==151 and 960) or (kind==150 and 680) or (kind==149 and 520) or (kind==52 and 500) or (kind==148 and 450)
       or ((kind==50 or kind==51) and 400) or ((kind==48 or kind==49) and 340) or 300
     end
     if spd>maxSpd then maxSpd=spd end
    end
   end
   if propCount==0 then maxSpd=65 end
   local massMult=math.clamp(26.5/(totalMass+14),0.15,1.15)
   local engineThrustRatio=math.min(24,totalThrust/47)
   accel=47*engineThrustRatio*massMult
  end
  if #pipeWarns==0 and CB and type(CB.computeConveyorGraph)=="function" and #blocks>0 then
   local okG,g=pcall(CB.computeConveyorGraph,blocks)
   if okG and type(g)=="table" and type(g.warnings)=="table" then
    pipeWarns=g.warnings
   end
  end
  local checkStr=(hasHelm and "✓ HELM  " or "✕ HELM  ")..(hasEng and "✓ ENGINE  " or "✕ ENGINE  ")..(hasGyro and "✓ GYRO" or "✕ GYRO")
  statMassLbl.Text=string.format("WEIGHT: %.1f t",totalMass)
  statSpdLbl.Text=string.format("TOP SPEED: %d",math.round(maxSpd))
  statAccLbl.Text=string.format("BOOST: %d",math.round(accel))
  local warnMsg=(#pipeWarns>0 and pipeWarns[1]) or (cWarn~="" and cWarn) or (afWarn~="" and afWarn) or ""
  if warnMsg~="" then
   statPipeLbl.Text=checkStr.."  •  "..friendlyPipeText(warnMsg)
   statPipeLbl.TextColor3=C(amber)
  elseif not (hasHelm and hasEng and hasGyro) then
   statPipeLbl.Text=checkStr
   statPipeLbl.TextColor3=C(amber)
  else
   statPipeLbl.Text=checkStr.."  •  READY!"
   statPipeLbl.TextColor3=C(green)
  end
 end

 -- === WIRE CHANNEL BAR (centered below conveyor banner when Wire Mode is active) ===
 local chBar=Instance.new("Frame",gui)
 chBar.AnchorPoint=Vector2.new(.5,0)
 chBar.Position=UDim2.fromScale(.5,.124)
 chBar.Size=UDim2.fromOffset(380,32)
 chBar.BackgroundTransparency=1 chBar.BorderSizePixel=0
 chBar.Visible=false
 local chButtons,chStrokes={},{}
 for ch=1,4 do
  local b=Instance.new("TextButton",chBar)
  b.Text=chInfo[ch].label.." "..chInfo[ch].name
  b.TextScaled=true b.Font=Enum.Font.GothamBold b.Modal=false b.AutoButtonColor=false
  b.Size=UDim2.fromOffset(90,30) b.Position=UDim2.fromOffset((ch-1)*96,1)
  chStrokes[ch]=styleGlass(b,chInfo[ch].color,.18,6)
  Instance.new("UITextSizeConstraint",b).MaxTextSize=11
  chButtons[ch]=b
 end

 -- === BOTTOM MINECRAFT-STYLE 9-SLOT HOTBAR + [X] ERASE PILL ===
 local hotbarDock=Instance.new("Frame",gui)
 hotbarDock.AnchorPoint=Vector2.new(.5,1)
 hotbarDock.Position=UDim2.fromScale(.5,.952)
 hotbarDock.Size=UDim2.fromOffset(788,96)
 hotbarDock.BackgroundTransparency=1 hotbarDock.BorderSizePixel=0
 hotbarDock.Visible=false

 -- Friendly utility strip directly above hotbar
 local utilStrip=Instance.new("Frame",hotbarDock)
 utilStrip.Position=UDim2.fromOffset(0,0) utilStrip.Size=UDim2.fromOffset(664,24)
 utilStrip.BackgroundTransparency=1 utilStrip.BorderSizePixel=0

 local function makeUtilPill(x,w,txt,col)
  local b=Instance.new("TextButton",utilStrip)
  b.Position=UDim2.fromOffset(x,0) b.Size=UDim2.fromOffset(w,23)
  b.Text=txt b.Font=Enum.Font.GothamBold b.TextSize=10
  b.TextColor3=C(col) b.Modal=false b.AutoButtonColor=false
  local st=styleGlass(b,col,.2,8)
  return b,st
 end

 local invPill,invPillStroke=makeUtilPill(0,118,"[E] BLOCKS",ice)
 local rotPill,rotPillStroke=makeUtilPill(124,116,"[R] TURN 0°",gold)
 local viewPill,viewPillStroke=makeUtilPill(246,144,"[V] CAM: ORBIT",ice)
 local wirePill,wirePillStroke=makeUtilPill(396,104,"[C] WIRE",ice)
 local exitPill,exitPillStroke=makeUtilPill(506,96,"[B] EXIT",ghostRed)
 exitPill.BackgroundColor3=C("241013")
 exitPillStroke.Transparency=.36

 -- 9-slot bar frame
 local hotbarBg=Instance.new("Frame",hotbarDock)
 hotbarBg.Position=UDim2.fromOffset(0,28) hotbarBg.Size=UDim2.fromOffset(664,68)
 styleGlass(hotbarBg,"9fd0de",.18,8)

 local slotWidgets={}
 for s=1,9 do
  local btn=Instance.new("TextButton",hotbarBg)
  btn.Position=UDim2.fromOffset(5+(s-1)*73,5) btn.Size=UDim2.fromOffset(69,58)
  btn.Text="" btn.Modal=false btn.AutoButtonColor=false
  local st=styleGlass(btn,"4e6c7a",.26,8)

  local accentBar=Instance.new("Frame",btn)
  accentBar.BorderSizePixel=0 accentBar.Size=UDim2.new(1,-10,0,3)
  accentBar.Position=UDim2.fromOffset(5,0)
  Instance.new("UICorner",accentBar).CornerRadius=UDim.new(1,0)

  local numLbl=Instance.new("TextLabel",btn)
  numLbl.BackgroundTransparency=1 numLbl.Position=UDim2.fromOffset(5,4)
  numLbl.Size=UDim2.fromOffset(14,12) numLbl.Font=Enum.Font.GothamBold
  numLbl.TextSize=10 numLbl.Text=tostring(s) numLbl.TextColor3=C("8aa3b0")
  numLbl.TextXAlignment=Enum.TextXAlignment.Left

  local badgeLbl=Instance.new("TextLabel",btn)
  badgeLbl.BackgroundTransparency=1 badgeLbl.AnchorPoint=Vector2.new(1,0)
  badgeLbl.Position=UDim2.new(1,-4,0,4) badgeLbl.Size=UDim2.fromOffset(36,11)
  badgeLbl.Font=Enum.Font.GothamBold badgeLbl.TextSize=8
  badgeLbl.TextXAlignment=Enum.TextXAlignment.Right badgeLbl.Text=""

  local nameLbl=Instance.new("TextLabel",btn)
  nameLbl.BackgroundTransparency=1 nameLbl.Position=UDim2.fromOffset(4,17)
  nameLbl.Size=UDim2.new(1,-8,0,22) nameLbl.Font=Enum.Font.GothamBold
  nameLbl.TextSize=10 nameLbl.TextWrapped=true nameLbl.TextColor3=C(white)
  nameLbl.TextTruncate=Enum.TextTruncate.AtEnd

  local fpLbl=Instance.new("TextLabel",btn)
  fpLbl.BorderSizePixel=0 fpLbl.Position=UDim2.fromOffset(4,42)
  fpLbl.Size=UDim2.fromOffset(26,12) fpLbl.Font=Enum.Font.GothamBold
  fpLbl.TextSize=7 fpLbl.TextColor3=C(ice) fpLbl.BackgroundColor3=C("0d1c29")
  fpLbl.TextXAlignment=Enum.TextXAlignment.Center
  Instance.new("UICorner",fpLbl).CornerRadius=UDim.new(0,3)
  local fpStroke=Instance.new("UIStroke",fpLbl)
  fpStroke.Thickness=1 fpStroke.Color=C(ice) fpStroke.Transparency=.4
  fpStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

  local stockLbl=Instance.new("TextLabel",btn)
  stockLbl.BackgroundTransparency=1 stockLbl.AnchorPoint=Vector2.new(1,0)
  stockLbl.Position=UDim2.new(1,-4,0,42) stockLbl.Size=UDim2.fromOffset(31,12)
  stockLbl.Font=Enum.Font.GothamBold stockLbl.TextSize=8
  stockLbl.TextXAlignment=Enum.TextXAlignment.Right

  slotWidgets[s]={
   btn=btn,stroke=st,bar=accentBar,num=numLbl,badge=badgeLbl,name=nameLbl,fp=fpLbl,fpStroke=fpStroke,stock=stockLbl,
  }
 end

 -- Highlighted Red [X] ERASE Pill directly beside the 9-slot hotbar
 local deletePill=Instance.new("TextButton",hotbarDock)
 deletePill.Position=UDim2.fromOffset(674,28) deletePill.Size=UDim2.fromOffset(114,68)
 deletePill.Text="[X]\nERASE" deletePill.Font=Enum.Font.GothamBold deletePill.TextSize=15
 deletePill.TextColor3=C("ff8d85") deletePill.Modal=false deletePill.AutoButtonColor=false
 local deletePillStroke=styleGlass(deletePill,ghostRed,.2,8)

 -- === KID-FRIENDLY SHIP BUILD MENU ([E]) WITH LIVE SEARCH & 3D PREVIEWS ===
 local invModal=Instance.new("Frame",gui)
 invModal.AnchorPoint=Vector2.new(.5,.5)
 invModal.Position=UDim2.fromScale(.5,.46)
 invModal.Size=UDim2.fromScale(.82,.78)
 invModal.ZIndex=8
 invModal.Visible=false
 styleGlass(invModal,"5de2e7",.06,12)
 invModal.BackgroundColor3=C("0b1622")
 local invModalStroke=invModal:FindFirstChildOfClass("UIStroke")
 if invModalStroke then invModalStroke.Transparency=.22 invModalStroke.Thickness=2 end

 -- Modal Header Bar
 local invTitle=Instance.new("TextLabel",invModal)
 invTitle.BackgroundTransparency=1 invTitle.Position=UDim2.fromOffset(20,12)
 invTitle.Size=UDim2.fromOffset(190,34) invTitle.Font=Enum.Font.GothamBlack
 invTitle.TextSize=21 invTitle.TextColor3=C("5de2e7") invTitle.TextXAlignment=Enum.TextXAlignment.Left
 invTitle.Text="PICK A BLOCK" invTitle.ZIndex=9

 -- Live Search Pill in Header
 local searchWrap=Instance.new("Frame",invModal)
 searchWrap.Position=UDim2.fromOffset(212,12)
 searchWrap.Size=UDim2.new(1,-608,0,34)
 searchWrap.BackgroundColor3=C("102233") searchWrap.BackgroundTransparency=.06
 searchWrap.BorderSizePixel=0 searchWrap.ZIndex=9
 Instance.new("UICorner",searchWrap).CornerRadius=UDim.new(1,0)
 local searchStroke=Instance.new("UIStroke",searchWrap)
 searchStroke.Thickness=1.5 searchStroke.Color=C("5de2e7") searchStroke.Transparency=.52
 searchStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

 local ownedToggleBtn=Instance.new("TextButton",invModal)
 ownedToggleBtn.AnchorPoint=Vector2.new(1,0)
 ownedToggleBtn.Position=UDim2.new(1,-282,0,13) ownedToggleBtn.Size=UDim2.fromOffset(104,32)
 ownedToggleBtn.Text="OWNED ONLY" ownedToggleBtn.Font=Enum.Font.GothamBold ownedToggleBtn.TextSize=11
 ownedToggleBtn.TextColor3=C("9ab6c4") ownedToggleBtn.BackgroundColor3=C("102233")
 ownedToggleBtn.BorderSizePixel=0 ownedToggleBtn.Modal=false ownedToggleBtn.AutoButtonColor=false
 ownedToggleBtn.ZIndex=9
 Instance.new("UICorner",ownedToggleBtn).CornerRadius=UDim.new(0,8)
 ux.ownedBtn=ownedToggleBtn
 ux.ownedStroke=Instance.new("UIStroke",ownedToggleBtn)
 ux.ownedStroke.Thickness=1.2 ux.ownedStroke.Color=C("38515e") ux.ownedStroke.Transparency=.4
 ux.ownedStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

 local searchIcon=Instance.new("TextLabel",searchWrap)
 searchIcon.BackgroundTransparency=1 searchIcon.Position=UDim2.fromOffset(12,0)
 searchIcon.Size=UDim2.fromOffset(18,34) searchIcon.Font=Enum.Font.GothamBold
 searchIcon.TextSize=14 searchIcon.Text="⌕" searchIcon.TextColor3=C("5de2e7")
 searchIcon.ZIndex=10

 local searchBox=Instance.new("TextBox",searchWrap)
 searchBox.BackgroundTransparency=1 searchBox.Position=UDim2.fromOffset(32,0)
 searchBox.Size=UDim2.new(1,-68,1,0) searchBox.Font=Enum.Font.GothamMedium
 searchBox.TextSize=13 searchBox.TextColor3=C(white)
 searchBox.PlaceholderText="Search blocks (e.g. engine, door, chair)..."
 searchBox.PlaceholderColor3=C("7b9ab0")
 searchBox.TextXAlignment=Enum.TextXAlignment.Left
 searchBox.ClearTextOnFocus=false searchBox.Text=""
 searchBox.ZIndex=10

 local searchClearBtn=Instance.new("TextButton",searchWrap)
 searchClearBtn.AnchorPoint=Vector2.new(1,.5) searchClearBtn.Position=UDim2.new(1,-6,.5,0)
 searchClearBtn.Size=UDim2.fromOffset(24,24) searchClearBtn.Text="×"
 searchClearBtn.Font=Enum.Font.GothamBold searchClearBtn.TextSize=16
 searchClearBtn.TextColor3=C("cfe4f0") searchClearBtn.BackgroundColor3=C("223a4f")
 searchClearBtn.BorderSizePixel=0 searchClearBtn.Modal=false searchClearBtn.AutoButtonColor=false
 searchClearBtn.Visible=false searchClearBtn.ZIndex=10
 Instance.new("UICorner",searchClearBtn).CornerRadius=UDim.new(1,0)

 -- Active Slot Badge
 local invSlotLbl=Instance.new("TextLabel",invModal)
 invSlotLbl.AnchorPoint=Vector2.new(1,0)
 invSlotLbl.Position=UDim2.new(1,-192,0,13) invSlotLbl.Size=UDim2.fromOffset(82,32)
 invSlotLbl.Font=Enum.Font.GothamBold invSlotLbl.TextSize=12
 invSlotLbl.TextColor3=C("0b1622") invSlotLbl.BackgroundColor3=C("ffb347")
 invSlotLbl.BorderSizePixel=0 invSlotLbl.Text="SLOT 1" invSlotLbl.ZIndex=9
 Instance.new("UICorner",invSlotLbl).CornerRadius=UDim.new(0,8)

 -- Big Friendly Green Close & Build Button
 local invCloseBtn=Instance.new("TextButton",invModal)
 invCloseBtn.AnchorPoint=Vector2.new(1,0)
 invCloseBtn.Position=UDim2.new(1,-16,0,12) invCloseBtn.Size=UDim2.fromOffset(168,34)
 invCloseBtn.Text="CLOSE & BUILD (E)" invCloseBtn.Font=Enum.Font.GothamBlack invCloseBtn.TextSize=12
 invCloseBtn.TextColor3=C("081a12") invCloseBtn.BackgroundColor3=C("66e896")
 invCloseBtn.BorderSizePixel=0 invCloseBtn.Modal=false invCloseBtn.AutoButtonColor=false
 invCloseBtn.ZIndex=9
 Instance.new("UICorner",invCloseBtn).CornerRadius=UDim.new(0,8)
 local closeStroke=Instance.new("UIStroke",invCloseBtn)
 closeStroke.Thickness=1.5 closeStroke.Color=C("b8ffd0") closeStroke.Transparency=.25
 closeStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

 -- 8 Friendly Category Tabs Row
 local tabBar=Instance.new("Frame",invModal)
 tabBar.BackgroundTransparency=1 tabBar.BorderSizePixel=0
 tabBar.Position=UDim2.fromOffset(16,56) tabBar.Size=UDim2.new(1,-32,0,34)
 tabBar.ZIndex=9
 local tabLayout=Instance.new("UIListLayout",tabBar)
 tabLayout.FillDirection=Enum.FillDirection.Horizontal
 tabLayout.Padding=UDim.new(0,6)
 tabLayout.SortOrder=Enum.SortOrder.LayoutOrder

 local tabButtons,tabStrokes={},{}
 for idx,tab in INV_TABS do
  local b=Instance.new("TextButton",tabBar)
  b.LayoutOrder=idx
  b.Size=UDim2.new(1/#INV_TABS,-6,1,0)
  b.Text=tab.label b.Font=Enum.Font.GothamBold b.TextSize=10
  b.TextWrapped=true
  b.Modal=false b.AutoButtonColor=false b.ZIndex=9
  tabStrokes[tab.id]=styleGlass(b,tab.color,.18,8)
  tabButtons[tab.id]=b
 end

 -- Scrolling Grid of Block Cards (with Real 3D ViewportFrame Previews)
 local invGrid=Instance.new("ScrollingFrame",invModal)
 invGrid.Position=UDim2.fromOffset(16,98) invGrid.Size=UDim2.new(1,-32,1,-148)
 invGrid.ScrollBarThickness=7 invGrid.ScrollBarImageColor3=C("5de2e7") invGrid.ScrollBarImageTransparency=.25
 invGrid.BorderSizePixel=0 invGrid.CanvasSize=UDim2.fromOffset(0,0)
 invGrid.AutomaticCanvasSize=Enum.AutomaticSize.Y
 invGrid.ScrollingDirection=Enum.ScrollingDirection.Y
 invGrid.BackgroundColor3=C("071019") invGrid.BackgroundTransparency=.22
 invGrid.ZIndex=9
 Instance.new("UICorner",invGrid).CornerRadius=UDim.new(0,10)

 local gridPad=Instance.new("UIPadding",invGrid)
 gridPad.PaddingTop=UDim.new(0,12) gridPad.PaddingBottom=UDim.new(0,12)
 gridPad.PaddingLeft=UDim.new(0,12) gridPad.PaddingRight=UDim.new(0,12)

 local gridLayout=Instance.new("UIGridLayout",invGrid)
 gridLayout.CellSize=UDim2.fromOffset(158,172)
 gridLayout.CellPadding=UDim2.fromOffset(10,10)
 gridLayout.SortOrder=Enum.SortOrder.LayoutOrder

 -- Bottom Hovered / Selected Block Stats Bar (Tier I..V, Weight, Price SC, Key Stat)
 local invStatsBar=Instance.new("Frame",invModal)
 invStatsBar.Name="BlockStatsBar"
 invStatsBar.Position=UDim2.new(0,16,1,-42)
 invStatsBar.Size=UDim2.new(1,-32,0,32)
 invStatsBar.BackgroundColor3=C("0a1824")
 invStatsBar.BackgroundTransparency=.08
 invStatsBar.BorderSizePixel=0
 invStatsBar.ZIndex=10
 Instance.new("UICorner",invStatsBar).CornerRadius=UDim.new(0,8)
 local invStatsStroke=Instance.new("UIStroke",invStatsBar)
 invStatsStroke.Thickness=1.2 invStatsStroke.Color=C("5de2e7") invStatsStroke.Transparency=.42
 invStatsStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

 local invStatsTier=Instance.new("TextLabel",invStatsBar)
 invStatsTier.Position=UDim2.fromOffset(8,5) invStatsTier.Size=UDim2.fromOffset(62,22)
 invStatsTier.Font=Enum.Font.GothamBlack invStatsTier.TextSize=11
 invStatsTier.TextColor3=C("0b1622") invStatsTier.BackgroundColor3=C(ice)
 invStatsTier.BorderSizePixel=0 invStatsTier.Text="TIER I" invStatsTier.ZIndex=11
 Instance.new("UICorner",invStatsTier).CornerRadius=UDim.new(0,5)

 local invStatsName=Instance.new("TextLabel",invStatsBar)
 invStatsName.BackgroundTransparency=1 invStatsName.Position=UDim2.fromOffset(80,0)
 invStatsName.Size=UDim2.fromOffset(220,32) invStatsName.Font=Enum.Font.GothamBold
 invStatsName.TextSize=12 invStatsName.TextXAlignment=Enum.TextXAlignment.Left
 invStatsName.TextTruncate=Enum.TextTruncate.AtEnd invStatsName.TextColor3=C(white)
 invStatsName.Text="Select or hover a block" invStatsName.ZIndex=11

 local invStatsDetail=Instance.new("TextLabel",invStatsBar)
 invStatsDetail.BackgroundTransparency=1 invStatsDetail.Position=UDim2.fromOffset(308,0)
 invStatsDetail.Size=UDim2.new(1,-320,1,0) invStatsDetail.Font=Enum.Font.GothamBold
 invStatsDetail.TextSize=12 invStatsDetail.TextXAlignment=Enum.TextXAlignment.Right
 invStatsDetail.TextTruncate=Enum.TextTruncate.AtEnd invStatsDetail.TextColor3=C(gold)
 invStatsDetail.Text="" invStatsDetail.ZIndex=11

 local TIER_COLORS={ice,green,amber,"c6a4ff","ff6758"}
 local function updateInvStatsBar(spec)
  spec=spec or getSpec(hotbar[activeSlot])
  if not spec then
   invStatsTier.Text="—"
   invStatsName.Text="Select or hover a block"
   invStatsDetail.Text=""
   return
  end
  local t=getBlockTier(spec)
  local tCol=TIER_COLORS[t] or ice
  invStatsTier.Text="TIER "..(TIER_ROMAN[t] or tostring(t))
  invStatsTier.BackgroundColor3=C(tCol)
  invStatsStroke.Color=C(tCol)
  invStatsName.Text=spec.name or ("Block #"..tostring(spec.id))
  local parts={}
  local keyStat=blockKeyStat(spec)
  if keyStat~="" then table.insert(parts,keyStat) end
  local mass=spec.mass or (CB and CB.mass and CB.mass(spec.id)) or 1.8
  table.insert(parts,"WT "..fmtWeight(mass))
  local price=tonumber(spec.price) or 0
  if price>0 then
   table.insert(parts,fmtCoins(price).." SC")
  end
  if spec.blackMarketOnly then table.insert(parts,"BLACK MARKET") end
  invStatsDetail.Text=table.concat(parts,"   •   ")
 end

 local emptySearchLbl=Instance.new("TextLabel",invModal)
 emptySearchLbl.BackgroundTransparency=1 emptySearchLbl.AnchorPoint=Vector2.new(.5,.5)
 emptySearchLbl.Position=UDim2.fromScale(.5,.56) emptySearchLbl.Size=UDim2.fromOffset(420,60)
 emptySearchLbl.Font=Enum.Font.GothamBold emptySearchLbl.TextSize=16
 emptySearchLbl.TextColor3=C("9ab6c4") emptySearchLbl.TextWrapped=true
 emptySearchLbl.Text="No blocks match your search!\nTry words like engine, door, chair, or laser."
 emptySearchLbl.Visible=false emptySearchLbl.ZIndex=11

 local cardWidgets={}

 -- Orbit Drone Elevation Buttons (hidden in Walk-and-Build Mode)
 local elev=Instance.new("Frame",gui)
 elev.BackgroundTransparency=1 elev.Size=UDim2.fromScale(.075,.145) elev.Position=UDim2.fromScale(.905,.425) elev.Visible=false
 local function elevBtn(y,txt,setFn)
  local b=Instance.new("TextButton",elev)
  b.Text=txt b.TextScaled=true b.Font=Enum.Font.GothamBold b.TextColor3=C(ice) b.Modal=false b.AutoButtonColor=false
  b.Size=UDim2.fromScale(1,.44) b.Position=UDim2.fromScale(0,y)
  local st=styleGlass(b,ice,.2,8)
  Instance.new("UITextSizeConstraint",b).MaxTextSize=14
  local function set(on)
   setFn(on)
   b.BackgroundColor3=C(on and "173642" or "060d14")
   st.Transparency=on and .18 or .72
  end
  b.MouseButton1Down:Connect(function()set(true)end)
  b.MouseButton1Up:Connect(function()set(false)end)
  b.MouseLeave:Connect(function()set(false)end)
  return set
 end
 local setUp=elevBtn(0,"▲ UP",function(on)moveUp=on end)
 local setDown=elevBtn(.56,"▼ DOWN",function(on)moveDown=on end)

 -- === UI REFRESH FUNCTIONS ===
 local function refreshHotbar()
  for s=1,9 do
   local w=slotWidgets[s]
   local id=hotbar[s]
   local spec=getSpec(id)
   local count=pl:GetAttribute("Stock"..id) or 0
   local locked=isDrillLocked(id)
   local sel=(not deleteMode) and (not wireMode) and (activeSlot==s)
   local isDecor=isDecorSpec(spec)
   local accent=isDecor and sakura or ((spec and spec.accent) or ice)

   w.btn.BackgroundColor3=C(sel and "13313d" or "0a1520")
   w.btn.BackgroundTransparency=sel and .06 or .28
   w.stroke.Color=C(sel and ice or locked and amber or count<=0 and "475a66" or accent)
   w.stroke.Thickness=sel and 2 or 1
   w.stroke.Transparency=sel and .05 or .62
   w.bar.BackgroundColor3=C(locked and amber or accent)
   w.num.TextColor3=C(sel and ice or "8aa3b0")
   w.name.Text=shortName(spec)
   w.name.TextColor3=C(sel and white or locked and "ffbe85" or count<=0 and "738694" or "dce8ec")
   local fpText=footprintLabel(spec)
   local fpCol=sizeBadgeColor(spec,fpText)
   w.fp.Text=fpText
   w.fp.Size=UDim2.fromOffset(#fpText>=5 and 32 or 24,12)
   w.fp.TextColor3=C(fpCol)
   w.fp.BackgroundColor3=C(fpCol):Lerp(C("060d14"),.78)
   w.fpStroke.Color=C(fpCol)

   if locked then
    w.badge.Text="T4"
    w.badge.TextColor3=C(amber)
   elseif isDecor then
    w.badge.Text="DECOR"
    w.badge.TextColor3=C(sakura)
   elseif spec and spec.isStorage==true then
    w.badge.Text="STOR"
    w.badge.TextColor3=C("d2a97e")
   elseif spec and spec.conveyor==true then
    w.badge.Text="● PIPE"
    w.badge.TextColor3=C(brass)
   else
    w.badge.Text=""
   end

   w.stock.Text="x"..tostring(count)
   w.stock.TextColor3=C(count<=0 and amber or sel and ice or "a6c4cf")
  end

  deletePill.BackgroundColor3=C(deleteMode and "5c1518" or "170d10")
  deletePill.BackgroundTransparency=deleteMode and .05 or .24
  deletePill.TextColor3=C(deleteMode and "ffffff" or "ff8d85")
  deletePillStroke.Color=C(ghostRed)
  deletePillStroke.Thickness=deleteMode and 2 or 1
  deletePillStroke.Transparency=deleteMode and .02 or .52

  rotPill.Text="[R] TURN "..tostring((buildRot%4)*90).."°"
  rotPill.BackgroundColor3=C(((buildRot%4)~=0) and "261d0f" or "060d14")
  rotPillStroke.Color=C(gold)
  rotPillStroke.Transparency=((buildRot%4)~=0) and .18 or .52
  viewPill.Text=walkMode and "[V] CAM: WALK" or "[V] CAM: ORBIT"
  viewPill.TextColor3=C(walkMode and green or ice)
  viewPillStroke.Color=C(walkMode and green or ice)
  viewPillStroke.Transparency=walkMode and .25 or .62

  wirePill.Text=wireMode and "[C] WIRE ON" or "[C] WIRE"
  wirePill.BackgroundColor3=C(wireMode and "163540" or "060d14")
  wirePill.TextColor3=C(wireMode and chInfo[wireChannel].color or ice)
  wirePillStroke.Color=C(wireMode and chInfo[wireChannel].color or ice)
  wirePillStroke.Transparency=wireMode and .1 or .62

  invPill.BackgroundColor3=C(invOpen and "173642" or "060d14")
  invPill.TextColor3=C(invOpen and gold or ice)
  invPillStroke.Color=C(invOpen and gold or ice)
  invPillStroke.Transparency=invOpen and .15 or .62

  for ch,b in chButtons do
   local active=wireChannel==ch
   local col=chInfo[ch].color
   b.BackgroundColor3=C(active and col or "060d14")
   b.BackgroundTransparency=active and .08 or .22
   b.TextColor3=C(active and "08131a" or col)
   chStrokes[ch].Color=C(col)
   chStrokes[ch].Transparency=active and .08 or .55
  end
  chBar.Visible=edit and wireMode and (not invOpen)
  elev.Visible=edit and (not walkMode) and (not invOpen)
  crosshair.Visible=edit and walkMode and (not invOpen)
  statsBar.Visible=edit and (not invOpen)
 end

 local function refreshModalTabs()
  invSlotLbl.Text="SLOT "..tostring(activeSlot)
  local searching=#searchQuery>0
  for _,tab in INV_TABS do
   local b=tabButtons[tab.id]
   local st=tabStrokes[tab.id]
   if b and st then
    local act=(not searching) and (activeTab==tab.id)
    b.BackgroundColor3=C(act and tab.color or "0f2030")
    b.BackgroundTransparency=act and .04 or .22
    b.TextColor3=C(act and "08131a" or tab.color)
    st.Color=C(tab.color)
    st.Thickness=act and 2 or 1
    st.Transparency=act and .04 or .52
   end
  end
 end

 local function refreshModalCards()
  for _,cw in cardWidgets do
   local spec=cw.spec
   local id=spec.id
   local count=pl:GetAttribute("Stock"..id) or 0
   local locked=isDrillLocked(id)
   local cur=hotbar[activeSlot]==id
   local isDecor=isDecorSpec(spec)
   local accent=isDecor and sakura or (spec.accent or ice)
   cw.btn.BackgroundColor3=C(cur and "163a49" or "0e1d2b")
   cw.stroke.Color=C(cur and "5de2e7" or locked and amber or accent)
   cw.stroke.Thickness=cur and 2.2 or 1.2
   cw.stroke.Transparency=cur and .02 or (locked and .22 or .48)
   if locked then
    cw.pill.Text="NEED T4 DRILL"
    cw.pill.TextColor3=C("0b1622")
    cw.pill.BackgroundColor3=C(amber)
   elseif count>0 then
    cw.pill.Text="OWNED: x"..tostring(count)
    cw.pill.TextColor3=C("081a12")
    cw.pill.BackgroundColor3=C(green)
   else
    cw.pill.Text="OUT OF STOCK"
    cw.pill.TextColor3=C("0b1622")
    cw.pill.BackgroundColor3=C(amber)
   end
  end
 end

 local function setHotbarModal(enabled)
  for _,root in {hotbarDock,utilStrip,chBar,elev,invModal} do
   if root then
    for _,d in root:GetDescendants() do
     if d:IsA("GuiButton") then d.Modal=enabled end
    end
   end
  end
 end

 local function applyCameraMode()
  if not edit then return end
  local cam=workspace.CurrentCamera
  if walkMode and not invOpen then
   cas:UnbindAction("BayEdit")
   setHotbarModal(false)
   pl.CameraMinZoomDistance=.5
   pl.CameraMaxZoomDistance=.5
   pl.CameraMode=Enum.CameraMode.LockFirstPerson
   cam.CameraType=Enum.CameraType.Custom
   input.MouseBehavior=Enum.MouseBehavior.LockCenter
   input.MouseIconEnabled=false
   crosshair.Visible=true
  else
   freeze("BayEdit")
   setHotbarModal(true)
   pl.CameraMode=Enum.CameraMode.Classic
   cam.CameraType=Enum.CameraType.Scriptable
   cam.FieldOfView=72
   input.MouseBehavior=Enum.MouseBehavior.Default
   input.MouseIconEnabled=true
   crosshair.Visible=false
  end
 end

 local rebuildInvTab
 local function setInvOpen(on)
  if not edit then on=false end
  invOpen=on
  invModal.Visible=on
  if on then
   cell=nil wireHit=nil canPlace=false
   ghost.Parent=nil ghostArrow.Parent=nil
   refreshModalTabs()
   if previewsDirty then
    rebuildInvTab()
   else
    refreshModalCards()
   end
   updateInvStatsBar(getSpec(hotbar[activeSlot]))
  else
   ux.hoveredId=nil
   previewGen+=1
  end
  applyCameraMode()
  refreshHotbar()
  updateBanners()
 end

 local function getFilteredBlocks()
  local q=string.lower(string.gsub(searchQuery,"^%s*(.-)%s*$","%1"))
  local src
  if q=="" then
   src=byTab[activeTab] or {}
  else
   src={}
   for _,spec in allBlocks do
    local name=string.lower(spec.name or "")
    local desc=string.lower(friendlyDesc(spec))
    local cat=string.lower(spec.cat or "")
    local role=string.lower(spec.role or "")
    local idStr=tostring(spec.id)
    local extra=""
    if isDecorSpec(spec) then extra=" decor fun" end
    if spec.isPipe==true then extra=extra.." pipe conveyor" end
    if isStorageSpec(spec) then extra=extra.." storage cargo" end
    if string.find(name,q,1,true) or string.find(desc,q,1,true)
     or string.find(cat,q,1,true) or string.find(role,q,1,true)
     or string.find(idStr,q,1,true) or string.find(extra,q,1,true) then
     table.insert(src,spec)
    end
   end
  end
  local ownedList,unownedList={},{}
  for _,spec in src do
   local count=pl:GetAttribute("Stock"..spec.id) or 0
   if count>0 then
    table.insert(ownedList,spec)
   elseif spec.deprecated~=true and not ux.ownedOnly then
    table.insert(unownedList,spec)
   end
  end
  for _,spec in unownedList do table.insert(ownedList,spec) end
  return ownedList
 end

 rebuildInvTab=function()
  previewGen+=1
  local myGen=previewGen
  for _,cw in cardWidgets do
   if cw.btn then cw.btn:Destroy() end
  end
  table.clear(cardWidgets)
  invGrid.CanvasPosition=Vector2.new(0,0)

  local list=getFilteredBlocks()
  emptySearchLbl.Visible=(#list==0)
  local pendingPreviews={}
  local modalNow=(not walkMode) or invOpen

  for idx,spec in list do
   local isDecor=isDecorSpec(spec)
   local accent=isDecor and sakura or (spec.accent or ice)
   local card=Instance.new("TextButton",invGrid)
   card.LayoutOrder=idx
   card.Text="" card.Modal=modalNow card.AutoButtonColor=false
   card.ZIndex=10
   local st=styleGlass(card,accent,.12,10)
   card.BackgroundColor3=C("0e1d2b")
   st.Thickness=1.2

   -- Top 86px glowing 3D ViewportFrame preview box
   local vpFrame=Instance.new("Frame",card)
   vpFrame.Position=UDim2.fromOffset(6,6)
   vpFrame.Size=UDim2.new(1,-12,0,86)
   vpFrame.BackgroundColor3=C("0d1924") vpFrame.BackgroundTransparency=.1
   vpFrame.BorderSizePixel=0 vpFrame.ClipsDescendants=true vpFrame.ZIndex=11
   Instance.new("UICorner",vpFrame).CornerRadius=UDim.new(0,8)
   local vpStroke=Instance.new("UIStroke",vpFrame)
   vpStroke.Thickness=1 vpStroke.Color=C(accent) vpStroke.Transparency=.58
   vpStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

   local vp=Instance.new("ViewportFrame",vpFrame)
   vp.Size=UDim2.fromScale(1,1)
   vp.BackgroundColor3=C("0d1924") vp.BackgroundTransparency=.15
   vp.BorderSizePixel=0 vp.ZIndex=11
   Instance.new("UICorner",vp).CornerRadius=UDim.new(0,8)

   -- Colored Size Badge (1×1, 2×2, MICRO) in top-right of preview
   local fpText=footprintLabel(spec)
   local fpCol=sizeBadgeColor(spec,fpText)
   local fpW=#fpText>=5 and 42 or 34
   local fpLbl=Instance.new("TextLabel",vpFrame)
   fpLbl.BorderSizePixel=0 fpLbl.AnchorPoint=Vector2.new(1,0)
   fpLbl.Position=UDim2.new(1,-4,0,4)
   fpLbl.Size=UDim2.fromOffset(fpW,16) fpLbl.Font=Enum.Font.GothamBold
   fpLbl.TextSize=8 fpLbl.Text=fpText
   fpLbl.TextColor3=C(fpCol) fpLbl.BackgroundColor3=C("08131d")
   fpLbl.BackgroundTransparency=.15 fpLbl.ZIndex=12
   Instance.new("UICorner",fpLbl).CornerRadius=UDim.new(0,4)
   local fpStroke=Instance.new("UIStroke",fpLbl)
   fpStroke.Thickness=1 fpStroke.Color=C(fpCol) fpStroke.Transparency=.35
   fpStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

   -- Optional tiny category tag in top-left of preview (DECOR / PIPE / STOR)
   local tagTxt,tagCol=nil,nil
   if isDecor then tagTxt,tagCol="DECOR",sakura
   elseif spec.conveyor==true and spec.isPipe==true then tagTxt,tagCol="PIPE",brass
   elseif isStorageSpec(spec) then tagTxt,tagCol="STOR","d2a97e"
   end
   if tagTxt then
    local tagLbl=Instance.new("TextLabel",vpFrame)
    tagLbl.BorderSizePixel=0 tagLbl.Position=UDim2.fromOffset(4,4)
    tagLbl.Size=UDim2.fromOffset(38,16) tagLbl.Font=Enum.Font.GothamBold
    tagLbl.TextSize=8 tagLbl.Text=tagTxt
    tagLbl.TextColor3=C(tagCol) tagLbl.BackgroundColor3=C("08131d")
    tagLbl.BackgroundTransparency=.15 tagLbl.ZIndex=12
    Instance.new("UICorner",tagLbl).CornerRadius=UDim.new(0,4)
    local tStroke=Instance.new("UIStroke",tagLbl)
    tStroke.Thickness=1 tStroke.Color=C(tagCol) tStroke.Transparency=.35
    tStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
   end

   -- Bold white block title
   local nameLbl=Instance.new("TextLabel",card)
   nameLbl.BackgroundTransparency=1 nameLbl.Position=UDim2.fromOffset(8,95)
   nameLbl.Size=UDim2.new(1,-16,0,18) nameLbl.Font=Enum.Font.GothamBold
   nameLbl.TextSize=12 nameLbl.TextXAlignment=Enum.TextXAlignment.Left
   nameLbl.TextTruncate=Enum.TextTruncate.AtEnd
   nameLbl.TextColor3=C(white) nameLbl.Text=spec.name nameLbl.ZIndex=11

   -- Kid-friendly 1-line subtitle
   local descLbl=Instance.new("TextLabel",card)
   descLbl.BackgroundTransparency=1 descLbl.Position=UDim2.fromOffset(8,113)
   descLbl.Size=UDim2.new(1,-16,0,26) descLbl.Font=Enum.Font.GothamMedium
   descLbl.TextSize=10 descLbl.TextWrapped=true
   descLbl.TextXAlignment=Enum.TextXAlignment.Left
   descLbl.TextYAlignment=Enum.TextYAlignment.Top
   descLbl.TextColor3=C("9ab6c4") descLbl.Text=friendlyDesc(spec) descLbl.ZIndex=11

   -- Clear bottom status pill (OWNED: x5 green / OUT OF STOCK amber / NEED T4 DRILL amber)
   local pill=Instance.new("TextLabel",card)
   pill.BorderSizePixel=0 pill.Position=UDim2.fromOffset(8,143)
   pill.Size=UDim2.new(1,-16,0,21) pill.Font=Enum.Font.GothamBold
   pill.TextSize=10 pill.TextColor3=C("081a12") pill.BackgroundColor3=C(green)
   pill.ZIndex=11
   Instance.new("UICorner",pill).CornerRadius=UDim.new(0,6)

   card.MouseEnter:Connect(function()
    ux.hoveredId=spec.id
    updateInvStatsBar(spec)
   end)
   card.MouseLeave:Connect(function()
    if ux.hoveredId==spec.id then
     ux.hoveredId=nil
     updateInvStatsBar(getSpec(hotbar[activeSlot]))
    end
   end)
   card.Activated:Connect(function()
    hotbar[activeSlot]=spec.id
    activeKind=spec.id
    deleteMode=false
    if wireMode then wireMode=false wireSrc=nil wireHit=nil clearWireVisuals() end
    card.BackgroundColor3=C("1d5466")
    st.Color=C("66e896")
    st.Thickness=2.5
    setInvOpen(false)
    refreshHotbar()
    updateBanners()
   end)

   table.insert(cardWidgets,{
    spec=spec,btn=card,stroke=st,pill=pill,
   })
   table.insert(pendingPreviews,{vp=vp,id=spec.id,spec=spec})
  end

  refreshModalCards()

  if #pendingPreviews>0 and invOpen then
   previewsDirty=true
   task.spawn(function()
    for i=1,#pendingPreviews do
     if previewGen~=myGen then return end
     local item=pendingPreviews[i]
     if item.vp and item.vp.Parent then
      pcall(buildBlockPreview,item.vp,item.id,item.spec)
     end
     if i%12==0 then
      task.wait()
     end
    end
    if previewGen==myGen then previewsDirty=false end
   end)
  else
   previewsDirty=true
  end
 end

 local function selectSlot(slot)
  activeSlot=math.clamp(slot,1,9)
  activeKind=hotbar[activeSlot]
  deleteMode=false
  if wireMode then wireMode=false wireSrc=nil wireHit=nil clearWireVisuals() end
  outOfStockPreview=false
  refreshHotbar()
  updateBanners()
 end

 local function setWireMode(on)
  if wireMode==on then return end
  wireMode=on
  wireSrc=nil
  wireHit=nil
  lastWireHoverKey=nil
  outOfStockPreview=false
  if on then
   deleteMode=false
   if invOpen then setInvOpen(false) end
  else
   clearWireVisuals()
  end
  ghostArrow.Parent=nil
  refreshHotbar()
  updateBanners()
 end

 local function setDeleteMode(on)
  deleteMode=on
  outOfStockPreview=false
  if on then
   if wireMode then wireMode=false wireSrc=nil wireHit=nil clearWireVisuals() end
   ghostArrow.Parent=nil
  end
  refreshHotbar()
  updateBanners()
 end

 local function rotateBuild(reverse)
  buildRot=(buildRot+(reverse and 3 or 1))%4
  refreshHotbar()
  updateBanners()
 end

 local function toggleWalkMode()
  walkMode=not walkMode
  setUp(false) setDown(false)
  applyCameraMode()
  refreshHotbar()
  updateBanners()
 end

 -- Wire up hotbar & modal button events
 for s=1,9 do
  slotWidgets[s].btn.Activated:Connect(function()
   if edit then selectSlot(s) end
  end)
 end
 deletePill.Activated:Connect(function()
  if edit then setDeleteMode(not deleteMode) end
 end)
 invPill.Activated:Connect(function()
  if edit then setInvOpen(not invOpen) end
 end)
 invCloseBtn.Activated:Connect(function()
  setInvOpen(false)
 end)
 rotPill.Activated:Connect(function()
  if edit then rotateBuild(false) end
 end)
 if ux.ownedBtn then
  ux.ownedBtn.Activated:Connect(function()
   ux.ownedOnly=not ux.ownedOnly
   ux.ownedBtn.BackgroundColor3=C(ux.ownedOnly and "0e2b1f" or "102233")
   ux.ownedBtn.TextColor3=C(ux.ownedOnly and green or "9ab6c4")
   if ux.ownedStroke then
    ux.ownedStroke.Color=C(ux.ownedOnly and green or "38515e")
    ux.ownedStroke.Transparency=ux.ownedOnly and .12 or .4
   end
   rebuildInvTab()
  end)
 end
 viewPill.Activated:Connect(function()
  if edit then toggleWalkMode() end
 end)
 wirePill.Activated:Connect(function()
  if edit then setWireMode(not wireMode) end
 end)
 searchBox:GetPropertyChangedSignal("Text"):Connect(function()
  searchQuery=searchBox.Text or ""
  searchClearBtn.Visible=#searchQuery>0
  refreshModalTabs()
  rebuildInvTab()
 end)
 searchClearBtn.Activated:Connect(function()
  searchBox.Text=""
  searchBox:CaptureFocus()
 end)
 for ch=1,4 do
  chButtons[ch].Activated:Connect(function()
   wireChannel=ch refreshHotbar() updateBanners()
  end)
 end
 for _,tab in INV_TABS do
  tabButtons[tab.id].Activated:Connect(function()
   activeTab=tab.id
   if searchQuery~="" then
    searchQuery=""
    searchClearBtn.Visible=false
    if searchBox.Text~="" then
     searchBox.Text=""
     return
    end
   end
   refreshModalTabs()
   rebuildInvTab()
  end)
 end

 -- Live stock & ToolTier listeners
 for _,spec in allBlocks do
  local id=spec.id
  pl:GetAttributeChangedSignal("Stock"..id):Connect(function()
   if not edit then return end
   refreshHotbar()
   if invOpen then refreshModalCards() end
  end)
 end
 pl:GetAttributeChangedSignal("ToolTier"):Connect(function()
  if not edit then return end
  refreshHotbar()
  if invOpen then refreshModalCards() end
 end)

 rebuildInvTab()

 local function stop()
  previewGen+=1
  setHotbarModal(false)
  pl:SetAttribute("Editing",nil)
  if edit then
   local cam=workspace.CurrentCamera
   cam.CameraType=Enum.CameraType.Custom
   if oldFov then cam.FieldOfView=oldFov end
   local tp=pl:GetAttribute("ThirdPerson")==true
   local keepCursor=tp or (not canResume()) or (pl:GetAttribute("TabletOpen")==true) or (pl:GetAttribute("ShopOpen")==true)
   if tp then
    pl.CameraMode=Enum.CameraMode.Classic
    pl.CameraMinZoomDistance=6
    pl.CameraMaxZoomDistance=28
    input.MouseBehavior=Enum.MouseBehavior.Default
    input.MouseIconEnabled=true
   elseif keepCursor then
    pl.CameraMode=Enum.CameraMode.Classic
    input.MouseBehavior=Enum.MouseBehavior.Default
    input.MouseIconEnabled=true
   else
    pl.CameraMinZoomDistance=.5
    pl.CameraMaxZoomDistance=.5
    pl.CameraMode=Enum.CameraMode.LockFirstPerson
    input.MouseBehavior=Enum.MouseBehavior.LockCenter
    input.MouseIconEnabled=false
   end
   cas:UnbindAction("BayEdit")
  end
  setUp(false) setDown(false)
  clearWireVisuals()
  wireMode=false wireSrc=nil wireHit=nil lastWireHoverKey=nil deleteMode=false invOpen=false
  editMeta=nil cell=nil canPlace=false outOfStockPreview=false
  lastConvWarn=nil lastConvOk=nil lastStatsSig=""
  edit=false
  hotbarDock.Visible=false statsBar.Visible=false chBar.Visible=false invModal.Visible=false
  elev.Visible=false crosshair.Visible=false
  hud.Visible=false conveyorBanner.Visible=false hint.Visible=false
  ghost.Parent=nil ghostArrow.Parent=nil srcGhost.Parent=nil
  prompts.Enabled=canResume()
 end

 exitPill.Activated:Connect(function()
  if edit then stop() end
 end)

 local function nearby()
  local r=pl.Character and pl.Character.PrimaryPart
  if not r or r.Anchored then return nil end
  local i=pl:GetAttribute("Bay")
  if i and not pl:GetAttribute("Assembled") then
   local m=bayMeta(i)
   if m then
    local c,nd=m.center,m.nearDist
    if math.abs(r.Position.X-c.X)<nd[1] and math.abs(r.Position.Y-m.checkY)<nd[2] and math.abs(r.Position.Z-c.Z)<nd[3] then
     m.shipOwnerId=pl.UserId
     m.isCoop=false
     return m
    end
   end
  end
  local coopBay=pl:GetAttribute("CoopBay")
  if coopBay then
   local m=bayMeta(coopBay)
   if m then
    local c,nd=m.center,m.nearDist
    if math.abs(r.Position.X-c.X)<nd[1] and math.abs(r.Position.Y-m.checkY)<nd[2] and math.abs(r.Position.Z-c.Z)<nd[3] then
     m.shipOwnerId=pl:GetAttribute("CoopOwnerId") or pl.UserId
     m.isCoop=true
     return m
    end
   end
  end
  return nil
 end

 local function getModuleBounds(frame,center)
  local mins,maxs,kinds,minCells,gridCells={},{},{},{},{}
  if not frame then return {},{},{},{},{},{} end
  for _,p in frame:GetChildren() do
   if p:IsA("BasePart") then
    local idx=p:GetAttribute("Module")
    if idx then
     local half=p.Size*.5
     local pmin=p.Position-half
     local pmax=p.Position+half
     local curMin=mins[idx]
     local curMax=maxs[idx]
     if curMin then
      mins[idx]=V(math.min(curMin.X,pmin.X),math.min(curMin.Y,pmin.Y),math.min(curMin.Z,pmin.Z))
      maxs[idx]=V(math.max(curMax.X,pmax.X),math.max(curMax.Y,pmax.Y),math.max(curMax.Z,pmax.Z))
     else
      mins[idx]=pmin maxs[idx]=pmax
     end
     local mKind=p:GetAttribute("ModuleKind") or kinds[idx]
     kinds[idx]=mKind
     local cAttr=p:GetAttribute("Cell")
     local cx,cy,cz
     if typeof(cAttr)=="Vector3" then
      cx,cy,cz=math.round(cAttr.X),math.round(cAttr.Y),math.round(cAttr.Z)
     elseif center then
      cx=math.floor((p.Position.X-center.X)/3+.5)
      cy=math.floor((p.Position.Y-center.Y)/3+.5)
      cz=math.floor((p.Position.Z-center.Z)/3+.5)
     end
     if cx~=nil and mKind~=nil then
      local mRot=p:GetAttribute("ModuleRot") or p:GetAttribute("Rot") or 0
      local prev=minCells[idx]
      if prev then
       prev.ax=math.min(prev.ax,cx)
       prev.ay=math.min(prev.ay,cy)
       prev.az=math.min(prev.az,cz)
      else
       minCells[idx]={ax=cx,ay=cy,az=cz,kind=mKind,rot=mRot}
      end
     end
    end
   end
  end
  for idx,mc in minCells do
   local bsx,bsy,bsz=blockSize(mc.kind,mc.rot)
   gridCells[idx]={
    ax=mc.ax,ay=mc.ay,az=mc.az,
    kind=mc.kind,rot=mc.rot,
    bx0=mc.ax,bx1=mc.ax+bsx-1,
    by0=mc.ay,by1=mc.ay+bsy-1,
    bz0=mc.az,bz1=mc.az+bsz-1,
   }
  end
  local centers,sizes={},{}
  for idx,mn in mins do
   local mx=maxs[idx]
   centers[idx]=(mn+mx)*.5
   sizes[idx]=mx-mn
  end
  return centers,sizes,kinds,mins,maxs,gridCells
 end

 local function hasOverlap(c,sx,sy,sz,gridCells)
  local cx0,cx1=c.X,c.X+sx-1
  local cy0,cy1=c.Y,c.Y+sy-1
  local cz0,cz1=c.Z,c.Z+sz-1
  for _,g in gridCells do
   if cx0<=g.bx1 and cx1>=g.bx0 and cy0<=g.by1 and cy1>=g.by0 and cz0<=g.bz1 and cz1>=g.bz0 then
    return true
   end
  end
  return false
 end

 local function renderWireVisuals(frame,centers)
  local raw=frame and frame:GetAttribute("Wiring") or ""
  local count=0
  for _ in centers do count+=1 end
  local sig=raw.."|"..count.."|"..tostring(wireSrc or 0)
  if sig==wireSig then return end
  wireSig=sig
  if wireFolder then wireFolder:Destroy() wireFolder=nil end
  if not frame then return end
  wireFolder=Instance.new("Folder")
  wireFolder.Name="WireVisuals"
  wireFolder.Parent=workspace
  local links=parseLinks(raw)
  for _,l in links do
   local a,b=centers[l[1]],centers[l[2]]
   local info=chInfo[l[3]]
   if a and b and info then
    local diff=b-a
    local dist=diff.Magnitude
    if dist>.05 then
     local beam=Instance.new("Part")
     beam.Anchored=true beam.CanCollide=false beam.CanTouch=false beam.CanQuery=false
     beam.CastShadow=false beam.Material=Enum.Material.Neon
     beam.Color=C(info.color) beam.Transparency=.15
     beam.Size=V(.16,.16,dist)
     beam.CFrame=CFrame.lookAt((a+b)*.5,b)
     beam.Parent=wireFolder
     for _,pt in {a,b} do
      local node=Instance.new("Part")
      node.Shape=Enum.PartType.Ball node.Anchored=true node.CanCollide=false node.CanTouch=false node.CanQuery=false
      node.CastShadow=false node.Material=Enum.Material.Neon
      node.Color=C(info.color) node.Size=V(.42,.42,.42) node.Position=pt
      node.Parent=wireFolder
     end
    end
   end
  end
 end

 local toastTok=0
 local function showBuildToast(msg,hexCol)
  toastTok+=1
  local tok=toastTok
  pl:SetAttribute("BuildNotice",msg)
  if edit then return end
  hint.Text=msg
  hint.TextColor3=C(hexCol or amber)
  hint.Visible=true
  task.delay(2.8,function()
   if toastTok==tok and not edit then
    hint.Visible=false
   end
  end)
 end

 local function enterBuild()
  if edit then return true end
  if travel then return false end
  local ch=pl.Character
  local r=ch and ch.PrimaryPart
  if not r or r.Anchored then
   showBuildToast("Can't enter Build Mode right now — leave your seat first!",amber)
   return false
  end
  if ch:GetAttribute("Flying") or ch:GetAttribute("Piloting") then
   showBuildToast("Can't enter Build Mode while flying!",amber)
   return false
  end
  local myBay=pl:GetAttribute("Bay")
  if myBay and pl:GetAttribute("Assembled")==true then
   local bm=bayMeta(myBay)
   if bm then
    local c,nd=bm.center,bm.nearDist
    if math.abs(r.Position.X-c.X)<nd[1] and math.abs(r.Position.Y-bm.checkY)<nd[2] and math.abs(r.Position.Z-c.Z)<nd[3] then
     showBuildToast("Unlock ship first (tap UNLOCK & EDIT)!",amber)
     return false
    end
   end
  end
  local m=nearby()
  if not m then
   showBuildToast(myBay and "Walk onto your bay deck to build!" or "Claim a shipyard bay first to build!",amber)
   return false
  end
  local cam=workspace.CurrentCamera
  oldFov=cam.FieldOfView oldIcon=input.MouseIconEnabled
  editMeta=m
  camDist=m.titan and 72 or (m.capital and 42 or 20)
  camHeight=m.titan and 38 or (m.capital and 24 or 16)
  edit=true
  wireMode=false wireSrc=nil wireHit=nil lastWireHoverKey=nil deleteMode=false invOpen=false
  outOfStockPreview=false lastConvWarn=nil lastConvOk=nil lastStatsSig=""
  activeKind=hotbar[activeSlot]
  pl:SetAttribute("Editing",true)
  prompts.Enabled=false
  hud.Visible=true hint.Visible=true hotbarDock.Visible=true statsBar.Visible=true
  hint.TextColor3=C(ice)
  applyCameraMode()
  refreshHotbar()
  updateBanners()
  return true
 end
 D.enterBuild=enterBuild

 cas:BindActionAtPriority("AsterBuildToggle",function(_,state)
  if state~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
  if input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
  if edit then
   stop()
   return Enum.ContextActionResult.Sink
  end
  if travel or pl:GetAttribute("TabletOpen")==true or pl:GetAttribute("ShopOpen")==true then
   return Enum.ContextActionResult.Pass
  end
  if pl.Character and (pl.Character:GetAttribute("Flying") or pl.Character:GetAttribute("Piloting")) then
   return Enum.ContextActionResult.Pass
  end
  if not canResume() then
   return Enum.ContextActionResult.Pass
  end
  local entered=enterBuild()
  if entered then return Enum.ContextActionResult.Sink end
  local myBay=pl:GetAttribute("Bay")
  if myBay and pl:GetAttribute("Assembled")==true then
   local bm=bayMeta(myBay)
   local r=pl.Character and pl.Character.PrimaryPart
   if bm and r then
    local c,nd=bm.center,bm.nearDist
    if math.abs(r.Position.X-c.X)<nd[1] and math.abs(r.Position.Y-bm.checkY)<nd[2] and math.abs(r.Position.Z-c.Z)<nd[3] then
     return Enum.ContextActionResult.Sink
    end
   end
  end
  return Enum.ContextActionResult.Pass
 end,false,6500,Enum.KeyCode.B)

 input.InputBegan:Connect(function(k,used)
  if travel or not canResume() then return end
  if input:GetFocusedTextBox() then return end

  -- Always let E or Escape close the open E inventory modal cleanly, and 1-9 bind hovered card
  if edit and invOpen then
   if k.KeyCode==Enum.KeyCode.Escape or k.KeyCode==Enum.KeyCode.E then
    setInvOpen(false)
    return
   elseif k.KeyCode==Enum.KeyCode.B then
    stop()
    return
   elseif ux.hoveredId and SLOT_KEY_INDEX[k.KeyCode.Name] then
    local sl=SLOT_KEY_INDEX[k.KeyCode.Name]
    hotbar[sl]=ux.hoveredId
    activeSlot=sl
    activeKind=ux.hoveredId
    deleteMode=false
    refreshModalTabs()
    refreshModalCards()
    refreshHotbar()
    updateInvStatsBar(getSpec(ux.hoveredId))
    return
   end
   return
  end

  if used then return end

  if edit then
   if k.KeyCode==Enum.KeyCode.E then
    setInvOpen(true)
    return
   end
   if k.KeyCode==Enum.KeyCode.V then
    toggleWalkMode()
    return
   end
   if k.KeyCode==Enum.KeyCode.C then
    setWireMode(not wireMode)
    return
   end
   if k.KeyCode==Enum.KeyCode.X then
    setDeleteMode(not deleteMode)
    return
   end
   if k.KeyCode==Enum.KeyCode.R and not wireMode then
    local rev=input:IsKeyDown(Enum.KeyCode.LeftShift) or input:IsKeyDown(Enum.KeyCode.RightShift)
    rotateBuild(rev)
    return
   end
   if wireMode then
    if k.KeyCode==Enum.KeyCode.One then wireChannel=1 refreshHotbar() updateBanners() return
    elseif k.KeyCode==Enum.KeyCode.Two then wireChannel=2 refreshHotbar() updateBanners() return
    elseif k.KeyCode==Enum.KeyCode.Three then wireChannel=3 refreshHotbar() updateBanners() return
    elseif k.KeyCode==Enum.KeyCode.Four then wireChannel=4 refreshHotbar() updateBanners() return
    end
    if k.UserInputType==Enum.UserInputType.MouseButton2 then
     wireSrc=nil wireSig="" updateBanners() return
    end
    if k.UserInputType==Enum.UserInputType.MouseButton1 and wireHit then
     local mIdx,mKind=wireHit[1],wireHit[2]
     local targetBay=(editMeta and editMeta.index) or pl:GetAttribute("Bay") or 0
     if isController(mKind) then
      wireSrc=mIdx wireSig="" updateBanners()
     elseif isControllable(mKind) and wireSrc then
      signal:FireServer("Dock","Wire",targetBay,{wireSrc,mIdx,wireChannel})
     elseif isControllable(mKind) and not wireSrc then
      hint.Text="Select a Controller (helm, seat, button, sensor, or timer) first before wiring a target."
     end
    end
   else
    local slotIdx=SLOT_KEY_INDEX[k.KeyCode.Name]
    if slotIdx then
     selectSlot(slotIdx)
     return
    end
    if k.UserInputType==Enum.UserInputType.MouseButton2 and ux.delCell then
     local targetBay=(editMeta and editMeta.index) or pl:GetAttribute("Bay") or 0
     signal:FireServer("Dock","Edit",targetBay,{ux.delCell.X,ux.delCell.Y,ux.delCell.Z,0,buildRot})
     return
    end
    if k.UserInputType==Enum.UserInputType.MouseButton3 and ux.pickKind then
     local foundSlot
     for s=1,9 do if hotbar[s]==ux.pickKind then foundSlot=s break end end
     if foundSlot then
      selectSlot(foundSlot)
     else
      hotbar[activeSlot]=ux.pickKind
      activeKind=ux.pickKind
      deleteMode=false
      outOfStockPreview=false
      refreshHotbar()
      updateBanners()
     end
     return
    end
    if k.UserInputType==Enum.UserInputType.MouseButton1 and cell then
     local targetBay=(editMeta and editMeta.index) or pl:GetAttribute("Bay") or 0
     if deleteMode then
      signal:FireServer("Dock","Edit",targetBay,{cell.X,cell.Y,cell.Z,0,buildRot})
     elseif canPlace then
      signal:FireServer("Dock","Edit",targetBay,{cell.X,cell.Y,cell.Z,activeKind,buildRot})
     end
    end
   end
  end
 end)

 input.InputChanged:Connect(function(k,used)
  if not edit or used or invOpen or walkMode then return end
  if k.UserInputType==Enum.UserInputType.MouseWheel then
   local m=editMeta or bayMeta(pl:GetAttribute("Bay"))
   local step=(m and m.titan) and 6.0 or ((m and m.capital) and 4.0 or 2.2)
   local mn=(m and m.minDist) or 13
   local mx=(m and m.maxDist) or 135
   camDist=math.clamp(camDist-k.Position.Z*step,mn,mx)
  end
 end)

 run.RenderStepped:Connect(function(dt)
  if not edit then return end
  local m=nearby()
  if not m or not canResume() or pl:GetAttribute("TabletOpen")==true then stop() return end
  editMeta=m

  local fleet=workspace:FindFirstChild("Ships")
  local frame=fleet and fleet:FindFirstChild("Ship "..tostring(m.shipOwnerId or pl.UserId))
  updateConveyorBanner(frame)
  updateLiveShipStats(frame,m.center)

  local cam=workspace.CurrentCamera
  local center=m.center

  if not walkMode then
   local hDir=0
   local vDir=0
   if not invOpen then
    hDir=((input:IsKeyDown(Enum.KeyCode.Q) or input:IsKeyDown(Enum.KeyCode.A) or input:IsKeyDown(Enum.KeyCode.Left)) and 1 or 0)
     -((input:IsKeyDown(Enum.KeyCode.D) or input:IsKeyDown(Enum.KeyCode.Right)) and 1 or 0)
    vDir=((moveUp or input:IsKeyDown(Enum.KeyCode.Space) or input:IsKeyDown(Enum.KeyCode.W)) and 1 or 0)
     -((moveDown or input:IsKeyDown(Enum.KeyCode.LeftControl) or input:IsKeyDown(Enum.KeyCode.S)) and 1 or 0)
   end
   angle+=dt*1.7*hDir
   camHeight=math.clamp(camHeight+dt*(m.titan and 42 or (m.capital and 28 or 18))*vDir,3,m.maxH)
   cam.CFrame=F(center+V(camDist*math.sin(angle),camHeight,camDist*math.cos(angle)),center+V(0,math.clamp(camHeight*.48,2,m.titan and 36 or (m.capital and 22 or 16)),0))
   cam.Focus=F(center)
   input.MouseBehavior=Enum.MouseBehavior.Default
  elseif not invOpen then
   local okM,menuOpen=pcall(function() return ux.guiSvc and ux.guiSvc.MenuIsOpen end)
   if not (okM and menuOpen) then
    if input.MouseBehavior~=Enum.MouseBehavior.LockCenter then
     input.MouseBehavior=Enum.MouseBehavior.LockCenter
    end
    if input.MouseIconEnabled then
     input.MouseIconEnabled=false
    end
   end
  end

  if invOpen then
   cell=nil wireHit=nil canPlace=false ux.delCell=nil ux.pickKind=nil
   ghost.Parent=nil ghostArrow.Parent=nil
   return
  end

  local pointer
  if walkMode then
   local vp=cam.ViewportSize
   pointer=cam:ViewportPointToRay(vp.X*.5,vp.Y*.5)
  else
   local mouse=input:GetMouseLocation()
   pointer=cam:ViewportPointToRay(mouse.X,mouse.Y)
  end

  cell=nil wireHit=nil canPlace=false ux.delCell=nil ux.pickKind=nil ghost.Parent=nil ghostArrow.Parent=nil
  local hit
  local rayRange=m.titan and 340 or (m.capital and 220 or 110)
  if frame then
   local params=RaycastParams.new() params.FilterType=Enum.RaycastFilterType.Include params.FilterDescendantsInstances={frame}
   hit=workspace:Raycast(pointer.Origin,pointer.Direction*rayRange,params)
  end

  if wireMode then
   local centers,sizes=getModuleBounds(frame)
   if wireSrc and not centers[wireSrc] then wireSrc=nil updateBanners() end
   renderWireVisuals(frame,centers)
   if wireSrc and centers[wireSrc] then
    local ss=sizes[wireSrc] or V(3,3,3)
    srcGhost.Position=centers[wireSrc]
    srcGhost.Size=ss+V(.24,.24,.24)
    srcGhost.Parent=workspace
   else
    srcGhost.Parent=nil
   end
   if hit then
    local mIdx=hit.Instance:GetAttribute("Module")
    local mKind=hit.Instance:GetAttribute("ModuleKind")
    if mIdx and mKind and (isController(mKind) or isControllable(mKind)) then
     wireHit={mIdx,mKind}
     if centers[mIdx] then
      local hs=sizes[mIdx] or V(3,3,3)
      ghost.Position=centers[mIdx]
      ghost.Size=hs+V(.12,.12,.12)
      local wCol=C(isController(mKind) and gold or chInfo[wireChannel].color)
      ghost.Color=wCol
      ghostOutline.Color3=wCol
      ghost.Parent=workspace
     end
    end
   end
   local hoverKey
   if wireHit then
    hoverKey=tostring(wireHit[1])..":"..tostring(wireHit[2])..":"..tostring(wireChannel)..":"..tostring(wireSrc or 0)
   else
    hoverKey=""
   end
   if hoverKey~=lastWireHoverKey then
    lastWireHoverKey=hoverKey
    if wireHit then
     local mKind=wireHit[2]
     if isController(mKind) then
      local cSpec=getSpec(mKind)
      local cName=cSpec and cSpec.name or ("Controller #"..tostring(mKind))
      hint.Text="WIRE SOURCE: "..string.upper(cName).."  •  CLICK TO SELECT  •  1-4 Channel"
     else
      local actTxt=actionLabel(mKind)
      local info=chInfo[wireChannel]
      if wireSrc then
       hint.Text="WIRE → "..actTxt.." ("..info.label..")  •  CLICK TARGET"
      else
       hint.Text="WIRE → "..actTxt.." ("..info.label..")  •  SELECT CONTROLLER FIRST"
      end
     end
    else
     local camTag=walkMode and "WALK" or "ORBIT"
     hint.Text="LMB Wire  •  1-4 Channel  •  RMB Clear Src  •  V "..camTag.."  •  C Exit Wire  •  B Exit Build"
    end
   end
   return
  end

  local removing=deleteMode
  local sx,sy,sz=blockSize(removing and 1 or activeKind,buildRot)
  local _,_,_,_,_,gridCells=getModuleBounds(frame,center)
  local hoveredMod=nil
  if hit then
   local n=hit.Normal
   local side=math.abs(n.X)>math.max(math.abs(n.Y),math.abs(n.Z)) and V(math.sign(n.X),0,0)
    or math.abs(n.Y)>math.abs(n.Z) and V(0,math.sign(n.Y),0)
    or V(0,0,math.sign(n.Z))
   local insidePt=hit.Position-hit.Normal*.15
   local hitCell=V(
    math.floor((insidePt.X-center.X)/3+.5),
    math.floor((insidePt.Y-center.Y)/3+.5),
    math.floor((insidePt.Z-center.Z)/3+.5)
   )
   local mIdx=hit.Instance:GetAttribute("Module")
   local g=mIdx and gridCells[mIdx] or nil
   hoveredMod=g
   if g then
    ux.delCell=V(g.bx0,g.by0,g.bz0)
    ux.pickKind=g.kind
    hitCell=V(
     math.clamp(hitCell.X,g.bx0,g.bx1),
     math.clamp(hitCell.Y,g.by0,g.by1),
     math.clamp(hitCell.Z,g.bz0,g.bz1)
    )
    cell=removing and V(g.bx0,g.by0,g.bz0) or (hitCell+side)
   else
    local at=hit.Instance:GetAttribute("Cell")
    if not at then return end
    ux.delCell=at
    ux.pickKind=hit.Instance:GetAttribute("ModuleKind")
    cell=removing and at or (hitCell+side)
   end
   if not removing then
    if side.X<0 and sx>1 then cell-=V(sx-1,0,0) end
    if side.Y<0 and sy>1 then cell-=V(0,sy-1,0) end
    if side.Z<0 and sz>1 then cell-=V(0,0,sz-1) end
    cell=V(cell.X,math.max(0,cell.Y),cell.Z)
   end
  elseif not removing and pointer.Direction.Y<-.01 then
   local t=(m.floorY-pointer.Origin.Y)/pointer.Direction.Y
   if t>0 and t<rayRange then
    local pos=(pointer.Origin+pointer.Direction*t-center)/3
    cell=V(math.round(pos.X),0,math.round(pos.Z))
   end
  end

  if not cell then
   if outOfStockPreview then outOfStockPreview=false updateBanners() end
   return
  end

  local lx,ly,lz=m.lim[1],m.lim[2],m.lim[3]
  if removing then
   if math.abs(cell.X)>lx or math.abs(cell.Z)>lz or cell.Y<0 or cell.Y>ly then cell=nil return end
   if hoveredMod then
    local dsx=(hoveredMod.bx1-hoveredMod.bx0+1)*3+.08
    local dsy=(hoveredMod.by1-hoveredMod.by0+1)*3+.08
    local dsz=(hoveredMod.bz1-hoveredMod.bz0+1)*3+.08
    ghost.Position=center+V((hoveredMod.bx0+hoveredMod.bx1)*.5*3,(hoveredMod.by0+hoveredMod.by1)*.5*3,(hoveredMod.bz0+hoveredMod.bz1)*.5*3)
    ghost.Size=V(dsx,dsy,dsz)
   else
    ghost.Position=center+cell*3
    ghost.Size=V(3.08,3.08,3.08)
   end
   ghost.Color=C(ghostRed)
   ghostOutline.Color3=C(ghostRed)
   ghost.Parent=workspace
   return
  end

  -- Exact discrete integer grid overlap check so pipes & blocks always fit right next to / between blocks
  local inBounds=not (cell.X<-lx or cell.X+sx-1>lx or cell.Y<0 or cell.Y+sy-1>ly or cell.Z<-lz or cell.Z+sz-1>lz)
  local overlap=false
  if inBounds and frame then
   overlap=hasOverlap(cell,sx,sy,sz,gridCells)
  end

  local gw=sx*3-.06
  local gh=sy*3-.06
  local gd=sz*3-.06
  local yOff=0
  if FLOOR_THIN[activeKind] then
   gh=.56 yOff=-1.22
  elseif WALL_THIN[activeKind] then
   if (buildRot%2)==1 then gw=.56 else gd=.56 end
  end
  local gPos=center+V((cell.X+(sx-1)*.5)*3,(cell.Y+(sy-1)*.5)*3+yOff,(cell.Z+(sz-1)*.5)*3)
  ghost.Position=gPos
  ghost.Size=V(gw,gh,gd)

  local unavailable=(pl:GetAttribute("Stock"..activeKind) or 0)<=0 or isDrillLocked(activeKind)
  local gColor
  if not inBounds or overlap then
   gColor=C(ghostRed)
   canPlace=false
   if outOfStockPreview then outOfStockPreview=false updateBanners() end
  elseif unavailable then
   gColor=C(amber)
   canPlace=false
   if not outOfStockPreview then outOfStockPreview=true updateBanners() end
  else
   gColor=C(ice)
   canPlace=true
   if outOfStockPreview then outOfStockPreview=false updateBanners() end
  end

  ghost.Color=gColor
  ghostOutline.Color3=gColor
  ghost.Parent=workspace

  -- Role-colored ghost direction arrow (FRONT cyan / EXHAUST amber / DROPS green)
  local fdx,fdz=blockForward(buildRot)
  local isEng=(activeKind==3 or (activeKind>=47 and activeKind<=52) or (activeKind>=148 and activeKind<=151))
  local isRamp=(activeKind==141 or activeKind==142)
  local fwd=isEng and V(-fdx,0,-fdz) or V(fdx,0,fdz)
  local aColHex=isEng and amber or (isRamp and green or "00fff2")
  arrowTxt.Text=isEng and "EXHAUST" or (isRamp and "DROPS" or "FRONT")
  arrowTxt.TextColor3=C(aColHex)
  local aCol=C(aColHex)
  for _,ap in ghostArrow:GetChildren() do
   if ap:IsA("BasePart") then ap.Color=aCol end
  end
  local frontDist=(math.abs(fdx)>0 and gw or gd)*.5+.85
  local arrowPos=V(gPos.X,center.Y+(cell.Y+(sy-1)*.5)*3,gPos.Z)+fwd*frontDist
  ghostArrow:PivotTo(CFrame.lookAt(arrowPos,arrowPos+fwd))
  ghostArrow.Parent=workspace
 end)

 -- === FLOATING CO-OP INVITE POPUP CARD (top-right) ===
 local inviteCard=Instance.new("Frame",gui)
 inviteCard.AnchorPoint=Vector2.new(1,0)
 inviteCard.Position=UDim2.new(1,-18,0,18)
 inviteCard.Size=UDim2.fromOffset(336,118)
 inviteCard.ZIndex=20
 inviteCard.Visible=false
 styleGlass(inviteCard,gold,.08,6)
 local invCardStroke=inviteCard:FindFirstChildOfClass("UIStroke")
 if invCardStroke then invCardStroke.Transparency=.16 invCardStroke.Thickness=1.6 end

 local invAccent=Instance.new("Frame",inviteCard)
 invAccent.BorderSizePixel=0 invAccent.Position=UDim2.fromOffset(0,10) invAccent.Size=UDim2.fromOffset(4,98)
 invAccent.BackgroundColor3=C(gold) invAccent.ZIndex=21

 local invHdr=Instance.new("TextLabel",inviteCard)
 invHdr.BackgroundTransparency=1 invHdr.Position=UDim2.fromOffset(14,8) invHdr.Size=UDim2.new(1,-24,0,18)
 invHdr.Font=Enum.Font.GothamBold invHdr.TextSize=11 invHdr.TextColor3=C(gold)
 invHdr.TextXAlignment=Enum.TextXAlignment.Left invHdr.Text="CO-OP SHIPYARD INVITE" invHdr.ZIndex=21

 local invMsg=Instance.new("TextLabel",inviteCard)
 invMsg.BackgroundTransparency=1 invMsg.Position=UDim2.fromOffset(14,28) invMsg.Size=UDim2.new(1,-24,0,38)
 invMsg.Font=Enum.Font.GothamMedium invMsg.TextSize=13 invMsg.TextColor3=C(white)
 invMsg.TextXAlignment=Enum.TextXAlignment.Left invMsg.TextWrapped=true invMsg.Text="" invMsg.ZIndex=21

 local acceptInviteBtn=Instance.new("TextButton",inviteCard)
 acceptInviteBtn.Position=UDim2.fromOffset(14,72) acceptInviteBtn.Size=UDim2.fromOffset(186,34)
 acceptInviteBtn.Text="ACCEPT & TELEPORT" acceptInviteBtn.Font=Enum.Font.GothamBold acceptInviteBtn.TextSize=12
 acceptInviteBtn.TextColor3=C(green) acceptInviteBtn.Modal=false acceptInviteBtn.AutoButtonColor=false acceptInviteBtn.ZIndex=21
 local accStroke=styleGlass(acceptInviteBtn,green,.18,4)
 accStroke.Transparency=.22 accStroke.Thickness=1.2
 acceptInviteBtn.BackgroundColor3=C("0d261c")

 local dismissInviteBtn=Instance.new("TextButton",inviteCard)
 dismissInviteBtn.Position=UDim2.fromOffset(208,72) dismissInviteBtn.Size=UDim2.fromOffset(114,34)
 dismissInviteBtn.Text="DISMISS" dismissInviteBtn.Font=Enum.Font.GothamBold dismissInviteBtn.TextSize=12
 dismissInviteBtn.TextColor3=C("9cb2be") dismissInviteBtn.Modal=false dismissInviteBtn.AutoButtonColor=false dismissInviteBtn.ZIndex=21
 styleGlass(dismissInviteBtn,"566d7a",.22,4)
 dismissInviteBtn.BackgroundColor3=C("13202a")

 local activeInviteBay=nil
 local inviteToken=0
 local function hideInvite()
  activeInviteBay=nil
  acceptInviteBtn.Modal=false
  dismissInviteBtn.Modal=false
  inviteCard.Visible=false
 end
 acceptInviteBtn.Activated:Connect(function()
  if activeInviteBay then
   signal:FireServer("Dock","AcceptInvite",activeInviteBay)
  end
  inviteToken+=1
  hideInvite()
 end)
 dismissInviteBtn.Activated:Connect(function()
  inviteToken+=1
  hideInvite()
 end)

 signal.OnClientEvent:Connect(function(_,key,data)
  if key=="CoopInvite" and type(data)=="table" and data.bay then
   activeInviteBay=data.bay
   local ownerName=tostring(data.ownerName or "A player")
   local bayLabel=(data.isTitan or data.bay==17) and "Titan Bay 17" or ("Bay "..tostring(data.bay))
   invMsg.Text=ownerName.." invited you to "..bayLabel.."!"
   inviteCard.Visible=true
   inviteToken+=1
   local tok=inviteToken
   task.delay(20,function()
    if inviteToken==tok then
     hideInvite()
    end
   end)
   return
  end
  if key=="CoopRevoked" then
   if edit and editMeta and editMeta.isCoop and (data==nil or editMeta.index==data) then
    stop()
   end
   return
  end
  if key~="Transfer" or travel then return end
  stop() travel=true prompts.Enabled=false freeze("T2")
  local isTitan=(data[2] or 0)==17
  local isCap=(data[2] or 0)>=13
  local function ease(t) t=math.clamp(t,0,1) return t*t*(3-2*t) end
  fade.Visible=true hud.Visible=true hint.Visible=true
  hud.Text=data[3] and (isCap and "T2    /    AETHERIA" or "T2    /    ARRIVALS") or (isTitan and "T2    /    TITAN BAY 17" or string.format(isCap and "T2    /    CAPITAL BAY %02d" or "T2    /    BAY %02d",data[2]))
  if isCap then
   hint.Text="TRANSFERRING..."
   local t0=workspace:GetServerTimeNow()
   repeat
    local t=workspace:GetServerTimeNow()-t0
    local a=math.min(ease(t/.25),ease((.65-t)/.25))
    fade.BackgroundTransparency=1-a
    run.RenderStepped:Wait()
   until t>=.65
   cas:UnbindAction("T2")
   hud.Visible=false hint.Visible=false fade.Visible=false travel=false prompts.Enabled=canResume()
   return
  end
  local cam=workspace.CurrentCamera
  local char=pl.Character
  local cab=Instance.new("Model",workspace)
  local function panel(x,y,z,w,h,d,c,lit)
   local a=Instance.new("Part")
   a.Size=V(w,h,d) a.Anchored=true a.CanCollide=false a.CanTouch=false a.CanQuery=false
   a.CastShadow=false a.Color=C(c) a.Material=lit and Enum.Material.Neon or Enum.Material.Metal
   a.CFrame=F(x,y,z) a.Parent=cab
  end
  for _,s in {-1,1} do
   panel(0,s*4,-4,20,2.35,.8,"182632")
   panel(0,s*2.88,-3.48,18,.1,.23,"aa774a")
   panel(0,s*2.71,-3.7,18,.05,.16,ice,true)
   panel(s*5,0,-4,1.45,7,.8,"263e4d")
   panel(s*4.32,0,-3.5,.1,6,.22,gold,true)
   for i=-3,3 do panel(s*4.68,i*.72,-3.51,.18,.18,.18,"7a9095") end
  end
  panel(0,-2.14,-3.42,12,.14,.16,"a8b8ba")
  cab.WorldPivot=F()
  cam.CameraType=Enum.CameraType.Scriptable
  repeat
   local t=workspace:GetServerTimeNow()-data[4]
   local u=data[3] and 5-t or t
   local x=46+(data[1]-46)*ease((u-1.25)/3.2)
   local y=1537+53*(1-ease((u-.35)/1.1))
   cam.CFrame=F(x,y,-451)
   cam.Focus=F(x,y,-467)
   cab:PivotTo(cam.CFrame)
   hint.Text=u<1.3 and "VERTICAL SHAFT    /    D 06" or "CROSS LINE    /    "..math.floor(math.abs(x-46)).." SU"
   fade.BackgroundTransparency=math.min(ease((t-.05)/.45),ease((4.98-t)/.52))
   run.RenderStepped:Wait()
  until t>=5.12 or char~=pl.Character
  cab:Destroy()
  cam.CameraType=Enum.CameraType.Custom
  cas:UnbindAction("T2")
  hud.Visible=false hint.Visible=false fade.Visible=false travel=false prompts.Enabled=canResume()
 end)
end
return D
