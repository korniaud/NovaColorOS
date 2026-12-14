# Règles du projet NovaColorOS

À lire par OpenCode et Claude Code, y compris leurs agents auxiliaires. Le mandat de référence est `agent.md`, les profils natifs sont `.opencode/agents/agent.md` et `.claude/agents/agent.md`. Lis le mandat de référence intégralement avant toute intervention. Si le mandat change, synchronise les corps des deux profils natifs en préservant leur frontmatter propre.

- Avant chaque intervention lire `note-ia.md` (contexte et historique), `optimisation.md` (tâches et états), `applications.md` (APK et décisions).
- Un seul lot actif ; tags exacts : `[à faire]`, `[en cours]`, `[fait]`, `[bloqué]`. Une recherche réussie ne valide pas une modification matérielle. Une décision utilisateur est nécessaire avant implémentation d'une fonctionnalité et avant action sur la tablette.
- Toute proposition technique doit être documentée par des sources Internet vérifiables et des preuves locales quand disponibles. Distinguer analyse statique, hypothèse, mesure et validation utilisateur.
- Cible initiale unique : BOOX Nova3 Color (`Nova3Color`), Android 10/API 29, BOOX 3.5 build 12699. Préserver firmware d'origine et toutes les fonctions matérielles. Windows PowerShell, WSL2 seulement si nécessaire et accepté.
- Par défaut aucune écriture sur la tablette. Ne pas flasher, rooter, déverrouiller, changer le noyau, la partition persist, les bootloaders, les waveforms, VCOM, les protections thermiques, SELinux ou la sécurité du démarrage. Toute phase à risque nécessite des prérequis de restauration, une revue et un accord spécifique. Ne pas exécuter des scripts téléchargés sans inspection.
- Sauvegardes et mesures avant changement, un facteur à la fois, procédure de restauration testée. Ne jamais écraser les originaux. Ne pas copier des secrets ou fichiers propriétaires dans un dépôt public.
- Éditer seulement les fichiers nécessaires. Préserver le travail local et demander avant toute action Git destructive, commit non autorisé, push ou publication. À chaque fin de session, mettre à jour note et backlog, et le catalogue d'applications si concerné.
- Le propriétaire décide du périmètre, des fonctionnalités, des APK et des compromis autonomie/rapidité/qualité. L'agent propose, explique, teste et rend compte.
