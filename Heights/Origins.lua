local origins={
 suits={{"Survey","e6e3d8","26323d"},{"Salvage","e07b39","202a34"},{"Abyss","1c7c94","121e2b"},{"Eclipse","2b2738","b08cff"}},
 devParts={{"Cockpit",0,"Cockpits",4,2},{"Reactor",0,"Reactors",3,3},{"Gyroscope",0,"Gyros",3,4}},
 products={
 {"Hull plate",150,"Plates",90,1},
 {"Retro thruster",450,"Retro",12,5},
 {"O2 tank",680,"OxygenTanks",12,6},
 {"Fuel tank",850,"FuelTanks",12,7},
 {"Cargo pod",1100,"CargoPods",12,8},
 {"Coffee / 1 kg",12,"Coffee",250},
 {"Companion bot",950,"CompanionBots",3},
 {"Mining drill",750,"MiningDrills",8,9,4},
 {"Battery pack",520,"Batteries",12,10},
 {"Solar generator",1350,"Generators",8,11},
 {"Crew seat",600,"CrewSeats",6,12},
 {"Coffee roaster",1250,"Roasters",4,13},
 {"Grinder & infuser",1650,"Infusers",4,14},
 {"Spotlight array",380,"Spotlights",10,15},
 {"Armor wing",320,"Wings",24,16},
 {"Shield capacitor",1800,"ShieldCaps",4,17}
},
handTools={
 {name="Survey Pickaxe",price=0,radius=3.4,cooldown=0.48,minYield=1,maxYield=2,range=16,style="pickaxe",accent="ffb971"},
 {name="Mk-I Core Drill",price=280,radius=4.8,cooldown=0.34,minYield=2,maxYield=4,range=18,style="drill1",accent="68ede7"},
 {name="Mk-II Plasma Bore",price=850,radius=6.2,cooldown=0.24,minYield=4,maxYield=7,range=20,style="drill2",accent="ffb95c"},
 {name="Mk-III Quantum Extractor",price=2200,radius=8.0,cooldown=0.18,minYield=7,maxYield=11,range=22,style="drill3",accent="c6a4ff",unlocksShipDrill=true}
},
commodities={
 {key="Ore",name="Mined Asteroid Ore",sell=14,unit="kg",color="8ef0b8"},
 {key="Coffee",name="Raw Coffee Beans",sell=10,unit="kg",color="d2a97e"},
 {key="RoastedCoffee",name="Roasted Aster Beans",sell=32,unit="kg",color="ffb971"},
 {key="GroundCoffee",name="Ground Espresso",sell=58,unit="kg",color="68ede7"},
 {key="InfusedCoffee",name="NOVA-Infused Reserve",sell=125,unit="kg",color="c6a4ff"},
 {key="RefinedAlloy",name="Refined Aster Alloy",sell=45,unit="kg",color="78d2ff"}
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
 planet={name="NOVA-9",center={0,2200,-10000},radius=560,soi=1500,atmo=720,gravity=128,hasOxygen=false,atmoLabel="TOXIC SULFUR — NO O2",o2RefillRate=0},
 planets={
  {name="NOVA-9",center={0,2200,-10000},radius=560,soi=1500,atmo=720,gravity=128,coffee="Alba",coffeeLabel="Alba Volcanic Beans",accent="ffb971",hasOxygen=false,atmoLabel="TOXIC SULFUR — NO O2",o2RefillRate=0},
  {name="JAVA-7",center={-6500,2400,-6800},radius=500,soi=1400,atmo=680,gravity=118,coffee="Java",coffeeLabel="Java Bio-Crystal Beans",accent="66e896",hasOxygen=true,atmoLabel="BREATHABLE BIO-O2",o2RefillRate=18}
 },
 coffeeExchange={name="Aster Coffee Exchange",center={400,1700,-60},bonus=1.25,bonusLabel="+25% DIRECT ROASTERY BONUS"},
 coffeeGrades={
  {key="AlbaRaw",name="Alba Raw Beans",origin="NOVA-9",sellPerKg=12,unit="g",color="d2a97e"},
  {key="AlbaRoasted",name="Alba Roasted",origin="NOVA-9",sellPerKg=240,unit="g",color="ffb971"},
  {key="AlbaGround",name="Alba Ground Espresso",origin="NOVA-9",sellPerKg=480,unit="g",color="68ede7"},
  {key="AlbaInfused",name="Alba Volcanic Reserve",origin="NOVA-9",sellPerKg=960,unit="g",color="ff8a5b"},
  {key="JavaRaw",name="Java Raw Beans",origin="JAVA-7",sellPerKg=22,unit="g",color="a4d4a2"},
  {key="JavaRoasted",name="Java Roasted",origin="JAVA-7",sellPerKg=440,unit="g",color="66e896"},
  {key="JavaGround",name="Java Ground Espresso",origin="JAVA-7",sellPerKg=880,unit="g",color="66f5d5"},
  {key="JavaInfused",name="Java Bio-Crystal Reserve",origin="JAVA-7",sellPerKg=1760,unit="g",color="c6a4ff"}
 },
 station={name="AETHERIA",center={2200,2650,-3200},padRadius=240,bonus=1.15},
 titanYard={
  bay=17,
  leaseFee=2500,
  gridLimits={12,14,17},
  sortieBase=450,
  sortiePerBlock=15,
  sortieCap=2500,
  coopBonus=0.50,
  marketBonus=1.50,
  miningMult=2.5,
 },
 consumables={
  {key="CyberEspresso",name="Cyber-Espresso Can",price=12,max=20,heal=15,speed=22,jump=nil,dur=25,tag="Vending",accent="84f5ed",desc="+15 HP • +Speed Boost (25s)"},
  {key="MedGelCoffee",name="Aster Med-Latte Shot",price=18,max=20,heal=45,speed=nil,jump=nil,dur=0,tag="Vending",accent="66e896",desc="+45 HP Instant Heal"},
  {key="CaramelEnergyBar",name="Caffeinated Ration Bar",price=10,max=20,heal=30,speed=nil,jump=nil,dur=0,tag="Vending",accent="ffb971",desc="+30 HP Instant Heal"},
  {key="NitroColdBrew",name="Zero-G Nitro Cold Brew",price=30,max=20,heal=35,speed=24,jump=6.2,dur=22,tag="Vending",accent="c6a4ff",desc="+35 HP • Max Speed & Jump (22s)"},
  {key="CoffeePizza",name="Roast & Slice Coffee Pizza",price=25,max=20,heal=65,speed=20,jump=nil,dur=30,tag="Pizza",accent="ffb971",desc="+65 HP • Espresso Speed (30s)"},
  {key="CoffeeBurger",name="Brew & Burger Mocha Smash",price=22,max=20,heal=55,speed=18,jump=6.8,dur=30,tag="Burger",accent="ff9ed2",desc="+55 HP • Mocha Jump Boost (30s)"},
 }
}
local consumableByKey={}
for _,item in origins.consumables do
 consumableByKey[item.key]=item
end
origins.consumableByKey=consumableByKey
origins.java7=origins.planets[2]
return origins
