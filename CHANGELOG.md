# Journal

## Correctif courbes T1, totems horaires en direct & planète voxel `NOVA-9` avec gravité 360° (2026-12-23)
- **T1 rigide en courbe (`Heights/LineT1.lua`, `Heights/Transit.lua`, `Heights/TransitView.lua`)** : écriture de `RestPivot` au démarrage serveur et assemblage des 4 clones locaux `Meridian` par `WeldConstraint` (`Massless = true`) + mise à jour directe `visual.PrimaryPart.CFrame` pour corriger la déformation des rames en virage.
- **Écrans `ClockTotem_T1-01..05` animés (`Heights/TransitView.lua`)** : synchronisation en direct des 10 `SurfaceGui`s de quai (`NEXT:`, `STATUS`, barre de progression `ArrivalProgressTrack`) sur `T.arrival`.
- **Planète creusable `NOVA-9` & gravité sphérique 360° (`Heights/Origins.lua`, `Heights/Sortie.lua`, `Heights/Cockpit.lua`, `Heights/Pilot.client.lua`, `Heights/FlightDeck.lua`, `Heights/Visit.client.lua`, `Heights/Body.lua`)** : spec partagée `Origins.planet` (`(0, 2200, -10000)`, diamètre **1 120 studs**, SOI `1500`, atmosphère `720`, gravité `128`), décor `Workspace.Terrain` (`CrackedLava`, `Basalt`, croûte 44 studs multi-biome, 3 mesas) et anneaux glacé/cuivre + `ApproachBeacon_NOVA9` dans `Workspace.Map["Nova Planet"]`. Limite de vol portée à **16 000 SU**, gravité radiale 360° vaisseau et joueur (`PlanetUp`, `VectorForce`/`AlignOrientation`), recharge O2 en atmosphère `NOVA-9`, `O` atterrissage/décollage, `X` débarquer, `F` ré-embarquer et téléportations dev `NOVA-9 PLANET (NORTH)` / `(SOUTH)`. Tests `Heights/verify-transit.cjs` et `Heights/verify-flight.cjs` mis à jour.
- **Note de passation pour Codex / autres IA** : branche `ai/gemini-t1-planet-gravity` intégrée **localement uniquement** sur `main` via `git merge --ff-only` et synchronisée en direct dans Roblox Studio par Rojo (`127.0.0.1:34872`, 35 scripts vérifiés). **Aucun push vers `origin` n'a été effectué** car le dépôt GitHub `pectorelie-cpu/aster-heights` est actuellement **`PUBLIC`** (blocage volontaire `privateOrigin()`). Ne pas pousser ni contourner `privateOrigin()` avant remise en `PRIVATE` du dépôt avec l'utilisateur.

## Passe de précision 9 sous-agents — Curseur FP, bots/véhicules découplés 60 FPS, 65/65 routes & anti-stutter (2026-12-23)
- **Curseur première personne (`Heights/Visit.client.lua`, `Heights/Passport.lua`, `Heights/Pilot.client.lua`)** : masquage fiable (`MouseIconEnabled = false`) en vue première personne et pilotage, sans icône parasite.
- **Découplage visuel complet (`Heights/CityView.lua`, `Heights/HotelLife.lua`, `Heights/Traffic.lua`)** : `Chassis.Anchored = true` et `ChassisWeld.Enabled = false` avec proxy serveur invisible (`Origin`/`Body`/`Root`) à 4 Hz et écriture directe `Chassis.CFrame` à chaque `RenderStepped` (zéro saut/retournement 8 Hz sur 60 `Night shift`, 5 `Hotel staff` et 55 `Air traffic`).
- **Routes, pauses & biomécanique** : **65/65 routes** vérifiées à 1 stud (`0` obstacle, `0` trou de sol, `dj9` à `Z = 86`, `Mina` sur `X = [24, 38], Z = 22`), horloge de pause `stepBanter` (zéro *moonwalking*), foulées biomécaniques, vraie pose assise des cyber-chats, inclinaison de croisière R2-D2 et démarche digitigrade BD-1 (`Heights/verify-city.cjs`, `Heights/verify-transit.cjs`).
- **Anti-stutter global & T1 (`Heights/CityView.lua`, `Heights/Traffic.lua`, `Heights/LineT1.lua`, `Heights/Transit.lua`, `Heights/TransitView.lua`)** : `0` churn `EngineGlow.Size`, `Strobe`/balises sur changement d'état uniquement, `Pulse` (150 st, 4 buckets + deadband `0.03`), `Ripple` (110 st, 3 buckets), `primary.CFrame` sur 63 modèles `AnimTag`, et T1 `serverTick` (−99,6 % d'écritures serveur) avec clones locaux `Meridian`.
- **Note de passation pour Codex / autres IA** : branche `ai/gemini-bots-smooth-cursor` intégrée **localement uniquement** sur `main` via `git merge --ff-only`, synchronisée en direct dans Roblox Studio par Rojo (`127.0.0.1:34872`, 35 scripts vérifiés) et sauvegardée dans Team Create. **Aucun push vers `origin` n'a été effectué** car le dépôt GitHub `pectorelie-cpu/aster-heights` est actuellement **`PUBLIC`** (blocage volontaire `privateOrigin()`). Ne pas pousser ni contourner `privateOrigin()` avant remise en `PRIVATE` du dépôt avec l'utilisateur.

## Refonte 20 sous-agents — Bots Star Wars, `ChassisWeld` 60/120 FPS, Studio grounding & UI Star Citizen (2026-12-23)
- **Acteurs sculptés Star Wars & animations client (`Heights/CityView.lua`, `Heights/HotelLife.lua`, `Heights/Traffic.lua`)** : refonte complète des robots urbains, cyber-chats articulés, helper mechs multi-bras, droïdes concierges d'hôtel, **rovers 57 pièces** et **drones compagnons ID10**. Déploiement de l'architecture anti-jitter **60/120 FPS `ChassisWeld`** + `relCF(origin.CFrame, targetCF)` sur `RenderStepped` (le serveur ne met plus à jour que `Origin`/`PrimaryPart`, zéro mutation de `Weld.C0` après le spawn).
- **Navigation, terrain & vagues 1–4** : suivi de terrain **Hermite 17 échantillons** pour les rovers, **27+1+8 corrections de pathing/terrain**, et extension du parc animé à **1 539 rigs `AnimTag`** dans `Workspace.Map`.
- **Ancrage & finitions Studio** : **120 éléments de suites** posés au sol (`grounded`), anneaux circulaires **`HoloRing1/2` 52 segments**, `EastOrbitalATCTower.DishAssembly` corrigé, piédestal `ShieldPylon_02_045`, treillis `EastLiftCrown`, fixations `Orbit Bank` et entretoises `ProHangarProps`.
- **Interface Star Citizen minimaliste (`Heights/Visit.client.lua`, `Heights/Wrist.lua`, `Heights/Tablet.lua`, `Heights/TransitView.lua`, `Heights/Awakening.lua`, `Heights/Body.lua`)** : HUD de regard *"Inner Thought"* (`GazeReticle`), thème dark-glass unifié et bulles `BotChat` harmonisées ; couverture de simulation mise à jour (`Heights/verify-city.cjs`).
- **Note de passation pour Codex / autres IA** : branche `ai/gemini-starwars-bots-anim-ui` intégrée **localement uniquement** sur `main` via `git merge --ff-only`, synchronisée en direct dans Roblox Studio par Rojo (`127.0.0.1:34872`, 35 scripts vérifiés) et sauvegardée dans Team Create. **Aucun push vers `origin` n'a été effectué** car le dépôt GitHub `pectorelie-cpu/aster-heights` est actuellement détecté **`PUBLIC`** (blocage volontaire `privateOrigin()`). Ne pas pousser ni contourner `privateOrigin()` avant remise en `PRIVATE` du dépôt avec l'utilisateur.

## Intégration sur `main` & relais Rojo (note pour ChatGPT Codex)
- À la demande de l'utilisateur, la branche `ai/gemini-sakura-robots` a été mergée dans `main` et poussée sur `origin/main`, avec relais temporaire du serveur Rojo (`node tools/aster.cjs serve` sur `127.0.0.1:34872`) depuis le poste Gemini pour synchroniser immédiatement les 35 scripts dans Roblox Studio. Codex : faire `git pull --ff-only origin main` avant de reprendre la main sur `main`/Rojo.

## Animations procédurales & homogénéité (10 sous-agents)
- **Rovers & vaisseaux (`Heights/Traffic.lua`)** : les 8 rovers d'astéroïde ont désormais 6 roues cylindriques articulées qui tournent selon la vitesse réelle, une suspension dynamique tangage/roulis, une antenne qui oscille et un gyrophare ambre clignotant. Les vaisseaux gagnent la respiration des tuyères (`EngineGlow`), des feux de navigation alternés (`NavStrobe`) et un micro-roulis dynamique.
- **483 rigs `AnimTag` dans Studio & boucles client (`Heights/Traffic.lua`, `Heights/CityView.lua`)** : `2` remorqueurs (`TugDrone`), `4` éoliennes VAWT d'hôtel (`Turbine`, axe X local exact), `24` paraboles radar (`Dish`), `4` vitrines rotatives (`DisplaySpin`), `198` lumières pulsantes (`Pulse`), `178` balises aviation (`Strobe`), et à **120 BPM** sur le Rooftop `2` platines (`Turntable`), `5` projecteurs (`SpotSweep`), `6` enceintes (`BassPulse`) + `60` ondes zen (`Ripple`).
- **Corrections & homogénéité Studio** : clavier/souris/écran retournés face à la chaise dans les **60 suites**, **2 pylônes treillis** ancrant les panneaux flottants de `NorthSkyline`, **362** bandes lumineuses homogènes + **7** paraboles sur `Tower 01..15` (`Workspace.Map` = **57 981 pièces**). Audit QA `47/47` modèles soudés et `9/9` suites protégées **PASS**. Tests mis à jour (`Heights/verify-city.cjs`).

## Masterclass visuelle Pro Artisan (20 sous-agents Studio, zéro changement de gameplay)
- Exécution en 3 vagues + audit QA final (`Final World QA Inspector`) de **77 dossiers `ProArtisan_*`** dans `Workspace.Map` totalisant **29 575 pièces ancrées** (`0` non ancrée, total carte **55 112 pièces**), au standard *Pro Télescope* (cylindres étagés, laiton/cuivre, ardoise/os, accents ambre/cyan/sakura, zéro flottement ni z-fighting).
- **Zones transformées** : Observatoire (socle astrolabe cylindrique laiton/verre, pupitres télémétriques, bancs incurvés, bonsaïs sakura), 5 stations T1 + viaduc/piliers guideway, Exchange (`Vector Parts` vitrines réacteur/rétropropulseur/O2 + `Meridian Realty` maquette 1:250), Lobby (socle astrolabe sous `OrbitBand`, lanternes/tasses lounge, appliques et jardinières), Rooftop (platines holo, mixer, arche lumières, cônes d'enceintes, *Sky-Bar* 21 bouteilles), 8 pylônes bouclier `Oxygen Dome`, `East elevator` (13 paliers + gaine), façade/couronne/turbines de l'hôtel, concourse `Dry docks` + `Registry`, 5 `Skybridges`, 15 tours Ouest/Est (`Tower 01..15`), 4 avant-postes miniers astéroïde, grande entrée/balustrades/obélisques/boussole de l'hôtel, micro-props du parvis sakura (distributeurs, totems plan, fontaine zen, tables café), hyper-détail `NorthSkyline` (holo-panneaux, 2 remorqueurs tracteurs, paraboles, conduits canyon), et les **60 suites** (étages 01–06 et exécutives 07–12).
- Audit QA lecture seule validé **9/9** sur tous les objets fonctionnels protégés (60 suites, 12 baies Dry Docks, terminaux Exchange, Lobby, ascenseur Est, T1, Rooftop, Observatoire, dôme d'oxygène) + 5 captures beauté.

## Parvis sakura, hôtel, toit, banque, cyber-chats, panneaux dynamiques, EVA et UI
- Réaménagement complet dans Studio de la cour devant Aster Hotel (`Workspace.Map["Aster Valley"]["Park and promenade"]`) sur le thème clair du hangar, ajout de 4 grands **panneaux d'affichage cyberpunk dynamiques** (`Aster Valley/DynamicBillboards`), habillage des 12 étages d'Aster Hotel (portes texturées avec poignées cuivre et claviers lumineux, pots organiques), toit-terrasse sakura/lucioles, plantes d'`Orbit Bank` et suppression de `L2` dans `Dry docks`.
- Refonte du design blindé des 48 robots et ajout de **6 cyber-chats** articulés côté serveur + pilotage temps réel des panneaux dynamiques (joueur le plus riche du serveur, télémétrie, promos clignotantes) + **Companion bots** animés (`950 SC`) dans `Heights/CityView.lua`, `Heights/Origins.lua`, `Heights/Registry.lua`.
- Refonte industrielle Star Citizen des **12 baies de hangars (`Dry docks/Bay 01..12`)** dans Studio (arches voûtées, projecteurs ambre/cyan, conduits, racks de réservoirs, chevrons de lancement et antennes/bras sur les bots `PIP`).
- Ajout de **6 Helper Bots multi-bras** (4 bras articulés, 3 antennes animées, parabole rotative), **interactions/dialogues organiques aléatoires entre robots** (bulles flottantes répliquées serveur + bruitages spatiaux de servos et chirps via `Acoustics`) dans `Heights/CityView.lua`, et ajout d'antennes + 3e bras mécanique + SFX sur les 5 bots de l'hôtel dans `Heights/HotelLife.lua`.
- Ajout de la console développeur complète (`P` / raccourci `N` pour propriétaire et rang 254 dans `Heights/Visit.client.lua`) : vol libre **Noclip** à vitesse réglable (35/80/160/320 + Shift x2), préréglages vitesse de marche et saut, heure locale / brouillard, HUD coordonnées en direct, 10 téléportations rapides et attribution de tous les objets (dont Companion Bots).
- Ajout de 8 rovers d'astéroïde synchronisés serveur et animation organique de la statue holographique (`Heights/Traffic.lua`), garde `AsterMap` dans `Heights/LocalLift.lua`, refonte visuelle des combinaisons EVA (`Heights/Origins.lua`, `Heights/Awakening.lua`), modernisation des interfaces et interactions de porte style Star Citizen (`Heights/Wrist.lua`, `Heights/Tablet.lua`, `Heights/Visit.client.lua`, LED dynamique dans `Heights/Hotel.lua`), refonte du Lobby, des 60 suites et de la skyline Nord (`NorthSkyline`) dans Studio, et mise à jour des tests (`Heights/verify-city.cjs`, `Heights/registry-test.cjs`).

## Station multijoueur
Quatre rames T1, réparation de la barrière absente des hangars, voyageurs, robots, personnel et trafic partagés. Scaphandres et mains articulés sur le serveur. Supports de lumière invisibles, inventaire par module et recharge d’oxygène en zone pressurisée. Tous les blocs accessibles au menu développeur.

## Quartier ouest et profils
Cinq rames T1 avec voyageurs, viaduc, banque, agence immobilière, magasin de pièces, publicités et trafic aérien. Profils persistants, outils de développement, quatre tenues et gestes visibles à distance. Réserves du cockpit, modules de stockage et traversée du dôme. Retrait de la carte et du point de navigation.

## Cockpit
Base conservée avec hôtel, ville, transports, baies, assemblage, pilotage, communication et audio.

## Migration
Serveur Rojo dédié aux scripts, suivi Git du code, tâches isolées, validations et documentation partagée. Les archives originales restent locales.

## Atterrissage
Demande serveur, portes mobiles, repère de baie, alignement, rétropropulseurs et freinage selon les pièces intactes. Les anciens plans restent lisibles. Versions Git cockpit-baseline et aster-live-base conservées.

## Space Coffee
GitHub privé et synchronisation Rojo vérifiés. Cible limitée à la place du groupe. Consignes d’approche ajoutées au guide de baie.

## Pilotage manuel et bracelet
- Séparation du démarrage, de la sustentation et de la porte de baie. Aide au pilotage sur la verrière et regard libre.
- Affichage des modules en cabine et contrôle des collisions par module en translation et en rotation. Protection du dôme.
- Le bracelet indique le profil et la position, avec la chambre à l'hôtel et les stocks en baie.

## Décrochage et retour en baie
- O commande le décrochage puis la pose automatique une fois à l'intérieur. Les tests couvrent le démarrage sans direction, le refus de pose à l'extérieur et le retour.
- La porte répond à 300 SU, se referme au-delà de 500 SU et disparaît des instruments au-delà de 750 SU.
- Cockpit et instruments fixes dans le repère du vaisseau, manettes animées et regard indépendant. Interpolation entre positions du serveur, contacts sans rebond et dégâts à partir de 60 SU/s de vitesse normale.

## Navigation autour d'Aster
- Séparation des modèles de vaisseau et des docks, y compris pour la construction, le pilotage et la suppression du dernier bloc.
- Limitation du contrôle de porte à son ouverture. Ajout du test de survol aller-retour porte fermée.
- Verrière dégagée en vue pilote, contours du dôme renforcés et étoiles du ciel visibles loin de la station.
- Mini-carte et point d'approche avec M et N. Retour d'urgence sur appui prolongé et avertissement de limite.

## Station éditable
- Décor et terrain enregistrés en mode édition. Chargement des équipements existants sans reconstruire la station.
- Contrôles sur copies Studio des 60 suites, des 12 portes de baie, du métro et des ascenseurs. Test de régression pour un matelas déplacé.
