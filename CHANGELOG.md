# Journal

## Parvis sakura, hôtel, toit et rovers d'astéroïde
- Réaménagement dans Studio de la cour devant Aster Hotel (`Workspace.Map["Aster Valley"]["Park and promenade"]`) sur le thème clair du hangar (`Pavement #e2dcbc`, lampadaires/bornes ambre `#ffb971`), avec parcs asymétriques, jardin zen, trois grands cerisiers sakura sculptés avec pétales et lucioles, suppression de la guilde du café remplacée par un coin street food, terrasse de tables d'échecs, portail découpé pour le viaduc, bancs modernisés, garde-corps périmétrique habillé et deux mini-parcs vitrés inaccessibles flanquant les escaliers de l'hôtel.
- Habillage dans Studio des 12 étages d'Aster Hotel (encadrements de portes, appliques lumineuses, plantes à chaque étage et modernisation des blocs de bout de couloir `LINEN / N`) ainsi que du toit-terrasse (4 cerisiers sakura, pergolas, lucioles et pétales volants).
- Extension de `Heights/CityView.lua` à 48 robots répliqués avec routines multi-étapes dégagées des nouveaux aménagements, ajout de 8 rovers d'astéroïde synchronisés côté serveur dans `Heights/Traffic.lua`, et mise à jour des tests dans `Heights/verify-city.cjs`.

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
