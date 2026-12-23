# Architecture

Le manifeste live.project.json associe explicitement les sources de Heights à leurs noms Roblox. Chaque nœud conserve les enfants inconnus. Aucun contrôle de Workspace, Lighting, StarterGui ou des propriétés des services. La place Roblox conserve le décor dans Workspace.Map et les voxels dans Workspace.Terrain. Les scripts retrouvent les objets interactifs par nom et attribut. Les générateurs restent disponibles pour une place vide sans Map.

- Serveur — Reception (Hotel.server.lua) orchestre Suites (Hotel.lua), Registry, Lift, District, City, Asteroid, Transit et Bays. La génération de terrain au démarrage est désactivée en présence de Map.
- Hangars — Bays, LocalLift, Concourse, Cockpit et Airframe contrôlent réservations, inventaire et siège. Sortie simule le vol et les dommages au serveur.
- Client — Visit orchestre Awakening, Body, Passport, Wrist, HotelLife, CityView, Cabin, Traffic, TransitView et Tablet. Pilot et FlightDeck pilotent la vue. Comm, Signals, Ambience et Acoustics gèrent les gestes, la radio et les sons locaux.
- Partagé — Origins, LineT1 et AsterShipyard (Dock.lua, exécuté côté client). Les événements AsterSignal, RegisterCitizen, CrewSignals, VectorControl et CabinSeat séparent entrées et décisions serveur.
- Persistance — AsterIdentity_v1 et AsterHull1 en ligne. Crédits et stock additionnel par session. Ne jamais tester avec les données de production. Audio Roblox intégré et synthèse vocale facultative.
- Tests — Node assemble les simulations Heights/*.cjs avec les doublures de tools/check-flow.cjs. Les exécutables Luau restent locaux. Compléter par un test Studio des collisions, du rendu et de la réplication.
