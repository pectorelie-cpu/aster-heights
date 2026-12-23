# Aster Heights

Ouvrir Space Coffee dans Studio (place 136325499654443, groupe 7300278). Le manifeste limite la synchronisation à cette place. Lancer Start-Aster.cmd une fois par session et garder la console ouverte. Un seul opérateur connecte le plugin Rojo à 127.0.0.1:34872. Vérifier « Aster Live » et les différences avant connexion. Annuler toute suppression ou modification inattendue. Arrêter Play pour actualiser les scripts chargés au prochain test.

Le projet actif est live.project.json. Le default.project.json racine et les archives concernent les anciens prototypes. Heights/default.project.json décrit le projet historique autonome. Aucun export de place n'est nécessaire pour développer.

Prérequis de cette machine Windows : Git, Node, Rojo 7.7.0-rc.1 (protocole 5, même version que le plugin installé) et plugin Studio. Les deux exécutables Luau locaux vérifiés par tools/aster.cjs sont conservés dans la sauvegarde, hors Git. Pour un autre poste, restaurer ces outils et le projet Studio séparément.

[État](PROJECT_STATE.md) · [Collaboration](COLLABORATION.md) · [Agents](AGENTS.md) · [Architecture](ARCHITECTURE.md)

Le lanceur utilise le binaire Node vérifié sous %LOCALAPPDATA%\AsterDev et la version de Rojo correspondant au plugin Studio. En cas de port occupé, il vérifie le serveur existant. Ne pas utiliser le raccourci global rojo serve dans ce dossier.

Guides officiels : [Rojo](https://rojo.space/docs/v7/project-format/), [Roblox MCP](https://create.roblox.com/docs/studio/mcp), [Team Create](https://create.roblox.com/docs/projects/collaboration), [GitHub CLI](https://cli.github.com/manual/gh_repo_create), [Codex](https://developers.openai.com/codex/mcp/), [Antigravity](https://antigravity.google/docs/mcp/).
