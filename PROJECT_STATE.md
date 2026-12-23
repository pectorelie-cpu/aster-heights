# État de Space Coffee

- Place 136325499654443, univers 10793310892, groupe 7300278. Open Cloud indique PRIVATE au contrôle. Vérifier la visibilité dans Creator Dashboard avant toute diffusion.
- GitHub privé https://github.com/pectorelie-cpu/aster-heights, origin/main synchronisé. Tags cockpit-baseline, aster-live-base et aster-landing-local. Le dépôt ne contient pas les décors créés dans Studio.
- Rojo Aster Live sur 127.0.0.1:34872, protocole 5. Contrôle MCP en édition réussi sur les 35 scripts. La mise à jour de Concourse a été reçue en direct sans modifier le dossier témoin Studio. Le témoin a été retiré.
- Connexion Team Create acceptée. Une seule personne pendant la vérification. Accès d'un deuxième compte et permissions de groupe à vérifier. Aucun rôle modifié.
- MCP Codex testé, commande Antigravity testée hors application. Test solo sur la place avant publication. Avertissement Studio antérieur sur 203785492, absent des sources.
## Vie de la station
T1 dessert Aster Hotel, Dry Docks, Orbit Bank, Meridian Realty et Vector Parts. Quatre rames partagées, passage toutes les 22,5 s, arrêt de 9 s. Le tour dure 90 s. Les trois bâtiments et les voies sont conservés dans la place Studio. Immobilier en exposition uniquement.

F aux bornes pour les dépôts, retraits et achats. J pour la tenue, K pour le bracelet, P pour les outils personnels du propriétaire ou des développeurs, avec les huit types de blocs et le café. RESET exige deux pressions en six secondes à pied. Vérifier la connexion du profil avant un essai de persistance.

## Vol et retour
Le modèle de démonstration comprend un rétropropulseur. Sur une ancienne sauvegarde, ajouter la pièce 6 devant le cockpit vers -Z. Jusqu'à deux rétropropulseurs, avec échappement dégagé. F pour embarquer. O libère le vaisseau avec une montée stabilisée de 3,4 SU. E et Q règlent l'altitude près de la baie. Z accélère et S freine avec les rétropropulseurs. Le clic droit oriente la tête indépendamment des commandes. Le repère et L apparaissent à 750 SU. L ouvre ou ferme la porte jusqu'à 300 SU. La fermeture est automatique au-delà de 500 SU. Entrer entièrement dans sa baie puis appuyer sur O pour le retour animé au point de construction. Maintenir R pendant 1,5 s pour le retour de secours. La limite de vol existante déclenche un avertissement 800 SU avant le retour automatique. Les contacts sous 60 SU/s sont sans dégâts. Les vaisseaux peuvent franchir le dôme.

Les vaisseaux sont des modèles indépendants dans Workspace.Ships, nommés par UserId. La porte ne bloque que son ouverture. La carte et le point de navigation ont été retirés. Le ciel natif affiche 4 500 étoiles.

K affiche le profil, le solde et le lieu. Le stock apparaît dans les baies uniquement.

Tests locaux et simulation MCP à commandes injectées, avec sol simulé pour la rotation. Vérifier les touches, le rendu et les contacts en Play. Rojo sur le port 34872, protocole 5. Aucune écriture directe des sources Studio.

## Décor permanent dans Studio
La version 7 précède la migration. Les sources Git ne contiennent pas le décor. Sauvegarder la place dans Studio pour conserver les modifications. Ne pas déplacer Map dans un chemin contrôlé par Rojo.

- Modifier les pièces hors Play dans Workspace > Map. Le sol de l'astéroïde est dans Workspace > Terrain. Le centre de la station est près de (0, 1600, 0).
- Aster Hotel contient Lobby et Floor 01 à Floor 12, avec cinq dossiers Suite par étage. Pour le réveil, déplacer Mattress avec le reste du lit et SpawnLocation avec la zone de sortie. Garder les attributs SuiteId et RoomKey et les noms fonctionnels. Une suite privée de ses équipements essentiels sera ignorée.
- Aster Valley contient les tours, passerelles, parc et façade. La cour devant Aster Hotel (`Park and promenade`) a été réaménagée dans Studio sur le thème clair du hangar (`Pavement #e2dcbc`, lampes ambre chaud `#ffb971`, bordures crème/cuivre) avec des parcs asymétriques, un jardin zen, trois grands cerisiers sakura sculptés avec pétales/lucioles, un coin street food (remplaçant la guilde du café), une terrasse d'échecs, une pergola café + terrasse observatoire holographique à droite, une vraie découpe alignée du sol et de la vitre pour le viaduc, des bancs modernisés, un périmètre architecturé et deux mini-parcs vitrés inaccessibles de part et d'autre des escaliers de l'hôtel. Les 12 étages d'Aster Hotel disposent de portes texturées avec poignées cuivre soudées, claviers d'accès lumineux, pots de fleurs organiques (aléatoires/roses, hors vitres) et alcôves de bout de couloir modernisées ; le toit-terrasse comprend quatre cerisiers sakura dégagés des bancs, des pergolas, des massifs organiques, des lucioles et des pétales flottants. Oxygen Dome contient les faisceaux et leurs supports.
- La place compte désormais 48 robots répliqués dans `CityView.lua` (trajectoires dégagées des nouveaux aménagements), des **mini-bots compagnons achetables contre 950 Space Credits** à Vector Parts (jusqu'à 3 par joueur, persistés dans `AsterProfiles_v2` / `AsterStudio_v2` et pilotés côté serveur), ainsi que 8 rovers d'astéroïde synchronisés côté serveur dans `Traffic.lua`.
- Dry docks contient les pièces des douze baies, Aster T1 le métro et East elevator les treize arrêts. Conserver les panneaux, repères, attributs et noms. Déplacer un quai, une grille de construction, le dôme ou un ascenseur nécessite aussi d'adapter les coordonnées de navigation ou de collision dans le code.
- Les objets mobiles et leurs animations restent pilotés par script. Les vaisseaux des joueurs, le trafic et les personnages d'ambiance restent dynamiques. Conserver le nom Map, ses sous-dossiers et l'attribut AsterMap de Workspace.

Le cockpit fournit 180 s d'air, 100 unités de carburant et 5 kg de place pour le café à chaque sortie. Les modules 7 à 9 ajoutent respectivement 120 s, 80 unités et 25 kg. Le café embarqué est calculé à partir du stock personnel. I ouvre le détail des réserves dans le cockpit, les flèches changent de page. Le dôme et la baie fermée rechargent 12 s d’oxygène par seconde. Les échanges de fret restent à développer. Un seul cockpit de pilotage est autorisé par assemblage. Les réacteurs supplémentaires augmentent la poussée et la consommation, les gyroscopes supplémentaires assurent la relève.

Dans Studio, conserver StarterPlayer.LoadCharacterAppearance désactivé. Le personnage EVA est assemblé sous Character côté serveur. Les six sources de chaque baie utilisent des supports transparents.
