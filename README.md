# Kit agent NovaColorOS — OpenCode et Claude Code

## Installation Windows

Extraire le contenu de `NovaColorOS-agents.zip` **à la racine** `C:\NovaColorOS` (et non dans un sous-dossier supplémentaire). Si des fichiers du même nom existent, les comparer et les sauvegarder avant de les remplacer ; ne pas écraser une note de reprise déjà enrichie. Conserver les dossiers cachés `.opencode` et `.claude`. Aucun firmware, APK ni binaire exécutable fourni. Ne pas extraire dans la liseuse.

Depuis PowerShell :

```powershell
cd C:\NovaColorOS
opencode
```

Sélectionner le profil `agent` dans OpenCode (selon version installée). Les règles `AGENTS.md` sont également chargées dans le projet.

Pour Claude Code :

```powershell
cd C:\NovaColorOS
claude --agent agent
```

Si la version installée ne reconnaît pas cette option, lancer `claude` simplement : `CLAUDE.md` importe `AGENTS.md` et le mandat `agent.md`. Vérifier les profils via `/agents` si disponible. Les outils IA doivent être installés/authentifiés séparément. Ne pas utiliser de mode de contournement des permissions.

## Premier message / reprise

> Reprends NovaColorOS. Lis agent.md, note-ia.md, optimisation.md et applications.md. Vérifie les fichiers existants. Présente la prochaine tâche accessible, les preuves, les recherches Internet et les options. Attends ma validation avant le développement ou toute action sur la tablette. Ne traite qu’une tâche à la fois et mets à jour les documents après chaque étape.

## Contenu

- `agent.md` : mandat commun, source de vérité pour le comportement.
- `.opencode/agents/agent.md` : profil primaire natif OpenCode.
- `.claude/agents/agent.md` : profil natif Claude Code (frontmatter propre à Claude).
- `AGENTS.md`, `CLAUDE.md` : consignes projet automatiquement chargées par les clients correspondants.
- `note-ia.md` : contexte, preuves, décisions et journal de reprise partagé.
- `optimisation.md` : 31 tâches initiales, à traiter individuellement.
- `applications.md` : APK d'origine, socle, options, contrôles et décisions.

Les corps des profils natifs sont des copies du mandat ; garder les trois synchronisés lorsqu'il évolue. Les deux clients partagent les mêmes fichiers de suivi ; éviter de lancer deux sessions qui modifient simultanément le dépôt.

## État initial et limites

L'audit réel ADB, la vérification de restauration, les mesures et la validation des APK restent à faire. Les configurations statiques n'établissent ni état runtime ni gain. Le kit n'a pas été exécuté dans tes installations OpenCode/Claude Code ; vérifier la découverte des profils à l'ouverture. Les permissions natives restent à configurer dans chaque client si nécessaire : les règles Markdown ne constituent pas une barrière technique. Aucun accès web n'est garanti par ces fichiers ; si l'outil ne dispose pas de recherche, l'agent doit le dire et ne pas inventer de sources.

Docs : https://opencode.ai/docs/agents/ ; https://opencode.ai/docs/instructions/ ; https://code.claude.com/docs/en/memory ; https://code.claude.com/docs/en/sub-agents .
