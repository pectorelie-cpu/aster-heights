local origins={
 suits={{"Survey","e6e3d8","26323d"},{"Salvage","e07b39","202a34"},{"Abyss","1c7c94","121e2b"},{"Eclipse","2b2738","b08cff"}},
 devParts={{"Cockpit",0,"Cockpits",4,2},{"Reactor",0,"Reactors",3,3},{"Gyroscope",0,"Gyros",3,4}},
 products={
 {"Hull plate",380,"Plates",90,1},
 {"Retro thruster",1400,"Retro",12,5},
 {"O2 tank",2100,"OxygenTanks",12,6},
 {"Fuel tank",2600,"FuelTanks",12,7},
 {"Cargo pod",3800,"CargoPods",12,8},
 {"Coffee / 1 kg",95,"Coffee",250},
 {"Companion bot",4500,"CompanionBots",3},
 {"Mining drill",5500,"MiningDrills",8,9,4},
 {"Battery pack",1650,"Batteries",12,10},
 {"Solar generator",4400,"Generators",8,11},
 {"Crew seat",2000,"CrewSeats",6,12},
 {"Coffee roaster",5800,"Roasters",4,13},
 {"Grinder & infuser",8500,"Infusers",4,14},
 {"Spotlight array",1200,"Spotlights",10,15},
 {"Armor wing",1150,"Wings",24,16},
 {"Shield capacitor",7800,"ShieldCaps",4,17}
},
handTools={
 {name="Pickaxe Tier I",price=0,radius=3.4,cooldown=0.65,minYield=1,maxYield=1,range=16,style="pickaxe",accent="ffb971",tier=1,planetHint="Tier I planets (NOVA-9, JAVA-7) + Aster"},
 {name="Pickaxe Tier II",price=2500,radius=4.6,cooldown=0.48,minYield=2,maxYield=3,range=18,style="drill1",accent="68ede7",tier=2,planetHint="Unlocks Tier II planet (CRYO-4)"},
 {name="Pickaxe Tier III",price=9500,radius=6.0,cooldown=0.35,minYield=3,maxYield=5,range=20,style="drill2",accent="ff7c4d",tier=3,planetHint="Unlocks Tier III planet (PYRO-X)"},
 {name="Pickaxe Tier IV",price=28000,radius=7.6,cooldown=0.25,minYield=5,maxYield=8,range=22,style="drill3",accent="c6a4ff",tier=4,unlocksShipDrill=true,planetHint="Unlocks Tier IV planet (AETHER-9)"},
 {name="Pickaxe Tier V (Void)",price=165000,radius=9.2,cooldown=0.17,minYield=10,maxYield=14,range=26,beanBonus=1.6,style="drill3",accent="ff3b6b",tier=5,blackMarketOnly=true,unlocksShipDrill=true,planetHint="Black Market Tier V • +60% Beans"}
},
commodities={
 {key="Ore",name="Mined Asteroid Ore",sell=5,unit="kg",color="8ef0b8"},
 {key="Coffee",name="Raw Coffee Beans",sell=4,unit="kg",color="d2a97e"},
 {key="RoastedCoffee",name="Roasted Aster Beans",sell=12,unit="kg",color="ffb971"},
 {key="GroundCoffee",name="Ground Espresso",sell=24,unit="kg",color="68ede7"},
 {key="InfusedCoffee",name="NOVA-Infused Reserve",sell=52,unit="kg",color="c6a4ff"},
 {key="RefinedAlloy",name="Refined Aster Alloy",sell=20,unit="kg",color="78d2ff"}
},
channels={
 {name="CH 1 • MINING",color="68ede7",key="1"},
 {name="CH 2 • COFFEE LAB",color="ffb971",key="2"},
 {name="CH 3 • LIGHTS / AUX",color="66e896",key="3"},
 {name="CH 4 • SHIELD / BOOST",color="c6a4ff",key="4"}
},
 houses={
  {"SOL MERIDIAN","Aster Heights","f3b86e","The first survey crews carved a refuge into this rock. Their children still light the hotel windows for ships returning from the dark."},
  {"TIDELINE","Pelagos","67ded5","When the ice fleets lost contact with Earth, their navigators mapped the currents between stars. Every child inherits a chart."},
  {"VESPER UNION","Vesper Reach","c6a4ff","The night shift built a city inside a silent relay. Its founders kept the last message from Earth playing until dawn."}
 },
 colors={{"Graphite","303d48"},{"Porcelain","dfd8c8"},{"Saffron","ce8538"},{"Oxide","ae4940"},{"Lagoon","257c82"},{"Iris","78699a"}},
 planets={
  {name="NOVA-9",center={0,2200,-10000},radius=560,soi=1500,atmo=720,gravity=128,coffee="Alba",coffeeLabel="Alba Volcanic Beans",accent="ffb971",hasOxygen=false,atmoLabel="TOXIC SULFUR — NO O2",o2RefillRate=0,o2Drain=4.5,minToolTier=1},
  {name="JAVA-7",center={-6500,2400,-6800},radius=500,soi=1400,atmo=680,gravity=118,coffee="Java",coffeeLabel="Java Bio-Crystal Beans",accent="66e896",hasOxygen=true,atmoLabel="BREATHABLE BIO-O2",o2RefillRate=18,o2Drain=0,minToolTier=1},
  {name="CRYO-4",center={16500,17800,-24500},radius=1050,soi=2600,atmo=1320,gravity=162,coffee="Cryo",coffeeLabel="Cryo Frost Beans",accent="6ce4ff",hasOxygen=false,atmoLabel="SUB-ZERO NITROGEN — NO O2",o2RefillRate=0,o2Drain=6.0,minToolTier=2},
  {name="PYRO-X",center={-21500,-14500,-26500},radius=1280,soi=3100,atmo=1600,gravity=188,coffee="Pyro",coffeeLabel="Pyro Ember Beans",accent="ff5c38",hasOxygen=false,atmoLabel="SCORCHING ASH — NO O2",o2RefillRate=0,o2Drain=8.0,minToolTier=3},
  {name="AETHER-9",center={21500,11800,28000},radius=1450,soi=3500,atmo=1820,gravity=205,coffee="Aether",coffeeLabel="Aether Star Beans",accent="48f5a8",hasOxygen=true,atmoLabel="HYPER-O2 CANOPY — BREATHABLE",o2RefillRate=24,o2Drain=0,minToolTier=4}
 },
 suitUpgrades={
  {tier=1,name="Spacesuit Tier I",price=0,maxO2=100,maxHP=100,drainMult=1.0,refillMult=1.0,walkSpeed=14,sprintSpeed=21,accent="84f5ed",desc="Basic pressurized station suit."},
  {tier=2,name="Spacesuit Tier II",price=3500,maxO2=160,maxHP=130,drainMult=0.80,refillMult=1.15,walkSpeed=15.5,sprintSpeed=23,accent="66e896",desc="+60% O2 • -20% drain • +30 HP"},
  {tier=3,name="Spacesuit Tier III",price=12000,maxO2=240,maxHP=170,drainMult=0.60,refillMult=1.25,walkSpeed=17,sprintSpeed=25.5,accent="ffb971",desc="240 O2 • -40% drain • +70 HP • Faster"},
  {tier=4,name="Spacesuit Tier IV",price=34000,maxO2=350,maxHP=220,drainMult=0.40,refillMult=1.40,walkSpeed=18.5,sprintSpeed=28,accent="c6a4ff",desc="350 O2 • -60% drain • +120 HP • Fast"},
  {tier=5,name="Spacesuit Tier V (Void)",price=190000,maxO2=550,maxHP=320,drainMult=0.15,refillMult=1.50,walkSpeed=21,sprintSpeed=32,accent="ff3b6b",blackMarketOnly=true,desc="Black Market Tier V • 550 O2 • 320 HP • -85% Drain"}
 },
 clanConfig={
  createCost=10000,
  colors={"84f5ed","ffb971","66e896","c6a4ff","ff6758","ffd46a"}
 },
 blackMarket={name="OBSIDIAN RIFT",label="Black Market Meteor",center={-18500,28500,-135000},padRadius=260,safeRadius=240,bonus=1.65,bonusLabel="+65% BLACK MARKET SMUGGLER BONUS",accent="ff3b6b"},
 coffeeExchange={name="Aster Coffee Exchange",center={400,1700,-60},bonus=1.25,bonusLabel="+25% COFFEE EXCHANGE BONUS"},
 PLAYER_CARGO_CAP_KG=25,
 BLACK_MARKET_MAP_COST=40000,
 CARGO_KG_KEYS={"Ore","RefinedAlloy","Coffee","RoastedCoffee","GroundCoffee","InfusedCoffee"},
 CARGO_GRAM_KEYS={"AlbaRaw","AlbaRoasted","AlbaGround","AlbaInfused","JavaRaw","JavaRoasted","JavaGround","JavaInfused","CryoRaw","CryoRoasted","CryoGround","CryoInfused","PyroRaw","PyroRoasted","PyroGround","PyroInfused","AetherRaw","AetherRoasted","AetherGround","AetherInfused"},
 coffeeGrades={
  {key="AlbaRaw",name="Alba Raw Beans",origin="NOVA-9",sellPerKg=5,unit="g",color="d2a97e"},
  {key="AlbaRoasted",name="Alba Roasted",origin="NOVA-9",sellPerKg=85,unit="g",color="ffb971"},
  {key="AlbaGround",name="Alba Ground Espresso",origin="NOVA-9",sellPerKg=170,unit="g",color="68ede7"},
  {key="AlbaInfused",name="Alba Volcanic Reserve",origin="NOVA-9",sellPerKg=340,unit="g",color="ff8a5b"},
  {key="JavaRaw",name="Java Raw Beans",origin="JAVA-7",sellPerKg=9,unit="g",color="a4d4a2"},
  {key="JavaRoasted",name="Java Roasted",origin="JAVA-7",sellPerKg=155,unit="g",color="66e896"},
  {key="JavaGround",name="Java Ground Espresso",origin="JAVA-7",sellPerKg=310,unit="g",color="66f5d5"},
  {key="JavaInfused",name="Java Bio-Crystal Reserve",origin="JAVA-7",sellPerKg=620,unit="g",color="c6a4ff"},
  {key="CryoRaw",name="Cryo Raw Beans",origin="CRYO-4",sellPerKg=18,unit="g",color="8cc8e6"},
  {key="CryoRoasted",name="Cryo Roasted",origin="CRYO-4",sellPerKg=320,unit="g",color="6ce4ff"},
  {key="CryoGround",name="Cryo Ground Espresso",origin="CRYO-4",sellPerKg=640,unit="g",color="a8f3ff"},
  {key="CryoInfused",name="Cryo Frost Reserve",origin="CRYO-4",sellPerKg=1280,unit="g",color="c6f9ff"},
  {key="PyroRaw",name="Pyro Raw Beans",origin="PYRO-X",sellPerKg=32,unit="g",color="c97a63"},
  {key="PyroRoasted",name="Pyro Roasted",origin="PYRO-X",sellPerKg=560,unit="g",color="ff7c4d"},
  {key="PyroGround",name="Pyro Ground Espresso",origin="PYRO-X",sellPerKg=1120,unit="g",color="ff5c38"},
  {key="PyroInfused",name="Pyro Ember Reserve",origin="PYRO-X",sellPerKg=2240,unit="g",color="ffaa55"},
  {key="AetherRaw",name="Aether Raw Beans",origin="AETHER-9",sellPerKg=55,unit="g",color="7be3b8"},
  {key="AetherRoasted",name="Aether Roasted",origin="AETHER-9",sellPerKg=950,unit="g",color="48f5a8"},
  {key="AetherGround",name="Aether Ground Espresso",origin="AETHER-9",sellPerKg=1900,unit="g",color="98ffcf"},
  {key="AetherInfused",name="Aether Star Reserve",origin="AETHER-9",sellPerKg=3800,unit="g",color="ffe47a"}
 },
 station={name="AETHERIA",center={2200,2650,-3200},padRadius=240,bonus=1.15},
 titanYard={
  bay=17,
  leaseFee=25000,
  gridLimits={12,14,17},
  sortieBase=120,
  sortiePerBlock=4,
  sortieCap=650,
  coopBonus=0.50,
  marketBonus=1.25,
  miningMult=1.5,
 },
 consumables={
  {key="CyberEspresso",name="Cyber-Espresso Can",price=20,max=20,heal=15,speed=22,jump=nil,dur=25,tag="Vending",accent="84f5ed",desc="+15 HP • +Speed Boost (25s)"},
  {key="MedGelCoffee",name="Aster Med-Latte Shot",price=32,max=20,heal=45,speed=nil,jump=nil,dur=0,tag="Vending",accent="66e896",desc="+45 HP Instant Heal"},
  {key="CaramelEnergyBar",name="Caffeinated Ration Bar",price=20,max=20,heal=30,speed=nil,jump=nil,dur=0,tag="Vending",accent="ffb971",desc="+30 HP Instant Heal"},
  {key="NitroColdBrew",name="Zero-G Nitro Cold Brew",price=55,max=20,heal=35,speed=24,jump=6.2,dur=22,tag="Vending",accent="c6a4ff",desc="+35 HP • Max Speed & Jump (22s)"},
  {key="CoffeePizza",name="Roast & Slice Coffee Pizza",price=45,max=20,heal=65,speed=20,jump=nil,dur=30,tag="Pizza",accent="ffb971",desc="+65 HP • Espresso Speed (30s)"},
  {key="CoffeeBurger",name="Brew & Burger Mocha Smash",price=40,max=20,heal=55,speed=18,jump=6.8,dur=30,tag="Burger",accent="ff9ed2",desc="+55 HP • Mocha Jump Boost (30s)"},
  {key="VoidEspresso",name="Void Espresso Shot",price=150,max=20,heal=100,speed=28,jump=8.5,dur=45,tag="BlackMarket",accent="ff3b6b",blackMarketOnly=true,desc="+100 HP • Super Speed & Jump (45s)"},
  {key="SmugglerStim",name="Contraband Rift Stim",price=240,max=20,heal=100,speed=30,jump=9.5,dur=60,tag="BlackMarket",accent="c84bff",blackMarketOnly=true,desc="+100 HP • Max Overdrive Boost (60s)"}
 }
}
local consumableByKey={}
for _,item in origins.consumables do
 consumableByKey[item.key]=item
end
origins.consumableByKey=consumableByKey
function origins.calcPlayerCargoKg(p)
 if not p or not p.GetAttribute then return 0 end
 local kg=0
 for _,k in ipairs(origins.CARGO_KG_KEYS) do
  local n=tonumber(p:GetAttribute(k))
  if n and n>0 then kg+=n end
 end
 local grams=0
 for _,k in ipairs(origins.CARGO_GRAM_KEYS) do
  local n=tonumber(p:GetAttribute(k))
  if n and n>0 then grams+=n end
 end
 return kg+(grams/1000)
end
origins.planet=origins.planets[1]
origins.java7=origins.planets[2]
return origins
