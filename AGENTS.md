# Procédure commune

Lire PROJECT_STATE.md, puis les seules rubriques utiles de ARCHITECTURE.md. Consulter git status -sb, git worktree list et git log -4 --oneline --all. Chaque tâche commence depuis la racine principale par node tools/aster.cjs begin agent-sujet. Continuer dans le dossier indiqué. Si déjà dans le worktree de la tâche, le reprendre. Le script récupère origin si configuré, choisit la base main à jour et refuse les divergences. Vérifier les branches des autres agents et coordonner les fichiers communs.

Modifier uniquement les sources locales mappées. Ne pas écrire leurs Source via MCP. Ne pas toucher aux objets humains. Un serveur Rojo unique depuis main. Pas de service dans les worktrees. Pour une nouvelle source, revoir les mappings et la limite dans tools/aster.cjs avant intégration. Aucun secret, binaire ni fichier de place dans Git.

Exécuter node tools/aster.cjs test. Mettre à jour l'état et le journal si pertinent. Vérifier git diff, indexer explicitement les fichiers et faire des commits ciblés. node tools/aster.cjs publish pousse la branche testée si GitHub est connecté. Après revue, depuis main, node tools/aster.cjs integrate agent-sujet teste la branche propre et autorise uniquement une avance rapide. Si une autre tâche a avancé main, examiner les deux diff et reporter les commits dans un nouveau worktree. Aucun push forcé, reset destructeur ou fusion automatique conflictuelle.

Après intégration vérifier node tools/aster.cjs audit et le MCP sur la bonne place. Vérifier les modifications Studio non synchronisées avant tout changement. Pour annuler, créer une tâche de restauration et git revert du commit concerné, tester puis intégrer. Les versions Studio et les DataStores sont distincts de Git.
