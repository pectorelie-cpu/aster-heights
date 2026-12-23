# Journal

## Parvis sakura, hôtel, toit, banque, rovers et bots compagnons
- Réaménagement complet dans Studio de la cour devant Aster Hotel (`Workspace.Map["Aster Valley"]["Park and promenade"]`) sur le thème clair du hangar (`Pavement #e2dcbc`, lampadaires/bornes ambre `#ffb971`) : parcs asymétriques, jardin zen, trois grands cerisiers sakura sculptés avec pétales/lucioles, coin street food, terrasse d'échecs, pergola café + terrasse observatoire (télescopes industriels détaillés, statue holographique rotative), vraie découpe alignée du sol et vitrage fermé côté hôtel avec LED cyberpunk sans chevauchement pour le viaduc, bancs modernisés, garde-corps habillé et deux mini-parcs vitrés inaccessibles flanquant les escaliers.
- Habillage dans Studio des 12 étages d'Aster Hotel (portes texturées `DiamondPlate` avec poignées cuivre soudées, claviers d'accès lumineux, pots de fleurs organiques aléatoires/roses hors vitres, alcôves `LINEN / N`), du toit-terrasse (4 sakura et pergolas dégagés des bancs, massifs organiques, lucioles et pétales), remplacement des plantes d'`Orbit Bank` et suppression de l'ascenseur `L2` avec fermeture vitrée dans `Dry docks`.
- Ajout de **Companion bot** animé achetable contre **950 Space Credits** (`Heights/Origins.lua`, `Heights/Registry.lua`, `Heights/CityView.lua`), animation organique de la statue holographique et ajout de 8 rovers d'astéroïde synchronisés serveur dans `Heights/Traffic.lua`, garde `AsterMap` dans `Heights/LocalLift.lua`, et mise à jour des tests (`Heights/verify-city.cjs`, `Heights/registry-test.cjs`).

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
