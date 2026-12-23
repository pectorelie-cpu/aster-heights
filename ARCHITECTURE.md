# Architecture

Le manifeste live.project.json associe explicitement les sources de Heights à leurs noms Roblox. Chaque nœud conserve les enfants inconnus. Aucun contrôle de Workspace, Lighting, StarterGui ou des propriétés des services. La place Roblox conserve le décor dans Workspace.Map et les voxels dans Workspace.Terrain. Les scripts retrouvent les objets interactifs par nom et attribut. Les générateurs restent disponibles pour une place vide sans Map.

- Serveur — Reception (Hotel.server.lua) orchestre Suites (Hotel.lua), Registry, Lift, District, City, Asteroid, Transit et Bays. La génération de terrain au démarrage est désactivée en présence de Map.
- Hangars — Bays, LocalLift, Concourse, Cockpit et Airframe contrôlent réservations, inventaire et siège. Sortie simule le vol et les dommages au serveur.
- Client — Visit orchestre Awakening, Body, Passport, Wrist, HotelLife, CityView, Cabin, Traffic, TransitView et Tablet. Pilot et FlightDeck pilotent la vue. Comm, Signals, Ambience et Acoustics gèrent les gestes, la radio et les sons locaux.
- Partagé — Origins, LineT1 et AsterShipyard (Dock.lua, exécuté côté client). Les événements AsterSignal, RegisterCitizen, CrewSignals, VectorControl et CabinSeat séparent entrées et décisions serveur.
- Persistance — Registry centralise crédits, banque, faction, apparence, pièces, café et plan dans AsterProfiles_v2. Une première connexion sans profil importe AsterIdentity_v1 et AsterHull1 en production. La remise à zéro écrit un profil vide versionné pour empêcher une nouvelle importation. Studio utilise exclusivement AsterStudio_v2 et reste en session locale si les API sont indisponibles. Ne jamais tester avec les données de production.
- Autorisations — Registry contrôle le propriétaire et les rôles du groupe 7300278 côté serveur (propriétaire ou Développeur de rang 254). Les opérations ciblent le demandeur uniquement.
- T1 — LineT1 partage le trajet et les horaires entre Transit et TransitView. Le serveur crée quatre rames et les voyageurs puis pilote les déplacements et les sièges. Les clients lissent les mouvements avec la même horloge. Les quais de Workspace.Map["Aster T1"] et les bornes de Workspace.Map.Exchange doivent être conservés dans Studio.
- Tests — Node assemble les simulations Heights/*.cjs avec les doublures de tools/check-flow.cjs. Les exécutables Luau restent locaux. Compléter par un test Studio des collisions, du rendu et de la réplication.

Reception charge également HotelLife, CityView et Traffic depuis StarterPlayerScripts pour créer les acteurs une seule fois côté serveur. Comms utilise Signals et Awakening pour articuler le modèle EVA sur le squelette invisible du personnage. Les clients gardent la vue subjective, le son et les interfaces.
