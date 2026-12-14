# NovaColorOS — note de reprise IA

Dernière initialisation : 14 décembre 2026. Document vivant. Le relire et le compléter à chaque session. Aucune mémoire de chat supposée.

## 1. Objectif et cadre

Le propriétaire utilise une BOOX Nova3 Color pour lire comics, BD, romans graphiques et EPUB avec KOReader, Panels+ (plugin installé et fonctionnel), Kavita sur serveur Debian/DockSTARTer et MetaKavita côté serveur. Les formats du catalogue incluent CBR, CBZ et PDF. Il lit notamment en paysage et souhaite une meilleure réactivité lors du découpage de cases. Kavita fonctionne ; pas de refonte du serveur prévue.

NovaColorOS vise l'amélioration de la vitesse réelle, de l'autonomie et de l'ergonomie, en préservant le firmware d'origine et les fonctions E-Ink. La priorité proposée est une version Lite réversible sans flash ni root, puis des optimisations plus profondes seulement si justifiées. Le nom de travail est NovaColorOS. Un fork Linux KontikiOS a été évoqué, mais n'est pas la cible actuelle. Aucun firmware personnalisé installable n'a été validé.

## 2. Cible et environnement

- BOOX Nova3 Color, nom de device `Nova3Color` ; 3 Go RAM/32 Go stockage annoncés, à vérifier sur appareil. Écran couleur Kaleido Plus. SoC de famille Qualcomm SDM660 (propriétés vendor) ; modèle commercial Snapdragon 636 évoqué, à confirmer matériellement.
- Firmware installé déclaré : `2023-12-12_22-11-3.5_4687b1901` ; build 12699, Android 10/API 29, patch de sécurité déclaré `2023-02-01` (ancien). Fingerprint OTA `ONYX/Nova3Color/Nova3Color:10/2023-12-12_22-11_3.5_4687b1901/12699:user/dev-keys`. `dev-keys` ne prouve pas une capacité à signer/flasher.
- Poste : Windows, PowerShell, `C:\NovaColorOS`, 7-Zip `D:\7-Zip\7z.exe`, Python dans `decryptBooxUpdateUpx\.venv\Scripts\python.exe`, Git, outils sdat2img/Brotli utilisés. Vérifié le 14/12/2026 : PowerShell 7.7.1, Git 2.56.0, 7-Zip 26.06, Python 3.15.2 ; ADB, fastboot, Java, JADX, apksigner et aapt absents ; WSL installé mais seule la distribution `docker-desktop` est présente.
- La tablette n'a pas été modifiée dans les opérations de firmware décrites. Root, état bootloader, accès recovery et sauvegarde des données personnelles non confirmés. Ne pas confondre les fichiers OTA avec un dump complet de la tablette.

## 3. Travaux accomplis et preuves

| Travail | État | Preuve / résultat |
|---|---|---|
| Identification du build | [fait] | Réponse API + metadata OTA concordantes avec version utilisateur |
| Récupération du UPX | [fait] | Fichier déchiffré avec succès ; taille/MD5 attendus ci-dessous, contrôle local exact à confirmer |
| Déchiffrement | [fait] | `DeBooxUpx.py Nova3Color ..\firmware\update.upx ..\firmware\update.zip` : Saved decrypted file |
| Analyse de l'OTA | [fait] | `ota-type=BLOCK`, system/vendor transfer list version 4, seulement new/zero/erase, fichiers patch vides |
| Reconstruction system/vendor | [fait] | 7-Zip lit deux images EXT, pas de validation de flash |
| Inventaire | [fait] | System 4226 fichiers/431 dossiers ; Vendor 3327/119 |
| Extraction des configurations | [fait] | 18 fichiers System extraits (44 693 345 octets), 16 Vendor (369 782 octets) |
| Analyse statique initiale | [fait] | Archives contrôlées CRC, observations section 5 ; analyses ciblées restantes dans backlog |
| OPT-001 référence firmware | [fait] | 14/12/2026 : `audit/reference-firmware.md` ; manifeste 68 SHA-256 ; MD5/CRC/ZIP OK ; dm-verity recalculé + signatures verity valides ; copie D: identique ; Git local |
| Audit ADB runtime | [à faire] | Aucun rapport `nova-audit.zip` fourni ; OPT-002 proposé le 14/12/2026 |
| Benchmarks / modifications / restauration | [à faire] | Aucun résultat runtime ni gain prouvé |

### Référence de téléchargement

Requête historique réussie via HTTP à `data.onyx-international.cn/api/firmware/update` avec modèle `Nova3Color`. HTTPS initial : échec de confiance TLS. URL fournie par API : `http://firmware-us.boox.com/7b767b147c4939fc5b32cb7571ea0a92/update.upx` ; taille attendue 1705824454 octets ; MD5 attendu `7b767b147c4939fc5b32cb7571ea0a92`. Le MD5 et la taille doivent être contrôlés et consignés sur le PC si pas encore fait ; ils ne prouvent pas l'authenticité d'un téléchargement HTTP. Calculer aussi SHA-256 local pour figer la référence. Vérification signature/provenance indépendante requise avant tout usage de restauration.

### Structure OTA constatée

`boot.img` (13 276 456 octets), `persist.img` (33 554 432), `abl.elf`, `xbl.elf`, `rpm.mbn`, `pmic.elf`, `system.new.dat.br` (1 527 715 095), `vendor.new.dat.br` (162 377 781), transfer lists, patch dat vides, metadata, updater-script, otacert, compatibility.zip. Le script OTA vérifie modèle/date puis écrit system/vendor, boot, rpm, abl, xbl, pmic et persist. Ne pas réinstaller cette OTA aveuglément. L'API annonce incremental=true mais les instructions examinées reconstruisent les données sans blocs sources précédents. Pas de preuve de restauration intégrale.

### Chemins locaux à vérifier en début de session

- `firmware\firmware-info.json`, `firmware\update.upx`, `firmware\update.zip`, `extracted\`, `decompress.py`, `sdat2img\`, `decryptBooxUpdateUpx\`.
- `images\system.img` : 3 221 225 472 octets, EXT physique 3 170 938 880, tail 50 286 592 ; `images\vendor.img` : 838 860 800, EXT physique 825 729 024, tail 13 131 776. Conserver les tails ; leur nature n'est pas prouvée. Lecture 7-Zip et extraction réussies malgré warning tail ; fichiers extraits sous Windows non adaptés à reconstruire les permissions/SELinux d'un système flashable.
- `analysis\system\` : framework.jar, services.jar (sous framework), build.prop, init scripts, bibliothèques libonyx, configurations ; `analysis\waveform\eink_waveform.wbf` ; `analysis\vendor\` : build.prop, default.prop, etc/perf, fstab, init, scripts Qualcomm. `system-config.zip`, `vendor-config.zip`, `vendor-inventory.txt` présents selon historique. Le listing system fourni était un texte collé ; le recréer si absent : `& 'D:\7-Zip\7z.exe' l .\images\system.img | Out-File -Encoding utf8 .\system-inventory.txt`.

### Référence figée (OPT-001, 14/12/2026)

- Vérifier en début de session si nécessaire : `pwsh -NoProfile -File .\scripts\reference-firmware.ps1 -Mode Verify` (code 0 = conforme ; `-Quick` = tailles seulement).
- SHA-256 : UPX `dcbe6305160a205c474ce3373a1343a51813ce8aad2ca7ace5663cad39fd3081` ; manifeste `ff624196c8b315f0b5d279c7f99e545e0abff45b16e04cb217d5e5183cfa99ea`.
- Copie froide : `D:\NovaColorOS\sauvegardes\firmware\Nova3Color-12699\` (UPX, firmware-info.json, manifeste ; lecture seule).
- Originaux `firmware\`, `images\`, `extracted\` en lecture seule ; état initial dans `audit\protection-state.json` ; retour arrière ciblé : `-Mode Unprotect [-Path <relatif>]`.
- Git local (main, aucun remote). Ne jamais committer ce que `.gitignore` exclut ; contrôler avec `git status --ignored` avant chaque commit.

## 4. Invariants et décisions

- Ne pas modifier matériellement la liseuse sans accord spécifique. Ne pas casser KOReader, Panels+, accès Kavita, Wi-Fi, USB, stockage, mise en veille, réveil, tactile, stylet, rétroéclairage et modes E-Ink. Ne pas toucher waveforms, calibration, bootloaders, protections thermiques.
- Le propriétaire demande deux ajouts au socle : un navigateur rapide et léger pour E-Ink (EinkBro proposé) et TachiyomiSY. Pas de décision sur la liste finale d'APK, les versions, le root, les réglages CPU/ZRAM ni un firmware installable. Ce sont des propositions à arbitrer. Les priorités dans `optimisation.md` sont une base de travail et peuvent être révisées avec accord.
- Une seule tâche à la fois. Les tags décrivent l'état réel et non le souhait de faire. Le résultat d'un test matériel doit être consigné séparément de la recherche.

## 5. Observations statiques vérifiées dans les archives

Les chemins suivants sont relatifs à `analysis\vendor` ou `analysis\system`. Les numéros de lignes sont indicatifs pour les copies initiales ; rechercher le symbole si le fichier évolue.

| Source | Observation | Limite |
|---|---|---|
| vendor/build.prop | ro.board.platform=sdm660, ABI ARM64 | plateforme, pas modèle SoC exact |
| system/build.prop | Android 10, API29, patch 2023-02-01, ro.treble.enabled=true | compatibilité GSI non prouvée |
| vendor/default.prop | ro.oem_unlock_supported=1 | état réel de verrouillage inconnu |
| vendor/etc/fstab.qcom | montage system avec flag verify | mécanisme exact et état runtime à inspecter |
| vendor/bin/init.qcom.post_boot.sh, 339–374 | ZRAM prévue 1 Gio pour >1 et <=3 Gio ; LZ4 demandé si low_ram=true ; mkswap/swapon | paramètres conditionnels, pas forcément appliqués |
| même script, 552–560 et 2527–2567 | swappiness 100 dans certaines branches ; cluster CPU0/CPU4 interactive, min 633600/1113600 kHz dans une branche ; cpuset background 0–3 | confirmer la branche SoC réellement active et valeurs runtime ; init.target.rc a aussi cpuset 0–7 |
| vendor/etc/perf/perfconfigstore.xml, 21–32 | iop/uxe/iop_v3/prefetch à 0 ; bg_apps_limit=32 ; userspace LMK=false ; gestureflingboost=true | existence des services et effets effectifs non démontrés ; ne pas activer aveuglément |
| vendor/etc/perf/perfboostsconfig.xml | profils de boost à étudier | pas d'API callable ni bénéfice prouvés |
| system/bin/init.onyx-misc.sh, 60–76 | écrit potentiellement boot_kernel.log et boot_logcat.log | vérifier déclencheur et activité runtime avant proposition |
| vendor/etc/init/hw/init.target.rc, 117–124 | FIFO /dev/onyx/epdc-listener et permissions onyx_misc | ne pas écrire directement aux interfaces |
| system/lib64/libonyx_cfa.so, libonyx_neo_dither.so, libonyx_epd_listener.so | bibliothèques présentes d'après inventaire | rôle et interfaces exacts à confirmer |
| waveform/eink_waveform.wbf ; vendor/lib64/hw/hwcomposer.sdm660.so | composants présents | préserver |
| images/system.img, images/vendor.img (queue) | ext4 + arbre dm-verity + métadonnées verity 32 Kio (`0xB001B001`) + FEC (`0xFECFECFE`, roots=2). Arbre recalculé = hash racine de la table (system `b8548c94…3c4f`, vendor `2eb13b0e…ac8a`) = arbre stocké ; données FEC = empreinte de l'en-tête ; tables signées RSA-2048, valides avec `/verity_key` de system.img (SHA-256 `5b5790b5632958cc53ad4358eec77a40f9d4ee09e338280726113d3e13759d3d`) | mesuré 14/12/2026 (OPT-001). Clé contenue dans l'image : authenticité non ancrée ; état verity runtime non mesuré |
| extracted/boot.img ; fstab.qcom | boot v0 `ANDROID!`, ramdisk 0 octet, pas d'AVB ; system monté sur `/` avec `wait,verify` | system-as-root, dm-verity pré-AVB : modifier system/vendor invalide verity |

## 6. Sources de départ (réutiliser, puis vérifier les versions)

- OpenCode : https://opencode.ai/docs/agents/ ; https://opencode.ai/docs/instructions/ ; https://opencode.ai/docs/websearch/ ; https://opencode.ai/docs/permissions/ .
- Claude Code : https://code.claude.com/docs/en/memory ; https://code.claude.com/docs/en/sub-agents .
- APK demandés : https://github.com/plateaukao/einkbro ; https://f-droid.org/packages/info.plateaukao.einkbro/ ; https://github.com/jobobby04/TachiyomiSY/releases .
- Firmware/outils : https://github.com/Hagb/decryptBooxUpdateUpx ; https://github.com/xpirt/sdat2img ; https://github.com/skylot/jadx ; https://developer.android.com/tools/adb .
- BOOX : https://github.com/onyx-intl/OnyxAndroidDemo ; https://github.com/timschneeb/OnyxTweaks (Android 12, pas compatible confirmé avec 10) ; https://github.com/shunf4/xposed-boox-tweaks-and-fixes ; https://www.mobileread.com/forums/showthread.php?t=340643 (root Nova3 Color en 2021, pas garantie build actuel) ; https://www.mobileread.com/forums/showthread.php?t=352072 (archives OTA).
- https://github.com/KontikiOS/kontikios (piste Linux hors cible initiale) ; https://github.com/Universal-Debloater-Alliance/universal-android-debloater-next-generation (référence, pas liste de suppression fiable pour ce modèle).
- https://github.com/koreader/koreader ; https://github.com/KristanLaimon/PanelsPlus ; https://wiki.kavitareader.com/ .

## 7. Point de reprise exact

Mise à jour 14/12/2026 (fin de session) : OPT-001 `[fait]`. OPT-002 proposé dans `optimisation.md` ; attendre la décision du propriétaire (téléchargement Platform-Tools, activation du débogage USB par le propriétaire, périmètre de lecture). Aucun développement OPT-002 avant validation. Historique précédent : OPT-001 proposé, puis OPT-002 (installer Platform-Tools officiels sur le PC requiert aussi un accord). Historique : première session OpenCode ou Claude Code : lire les documents, vérifier l'arborescence et les outils, puis présenter OPT-001 (sécurisation des références) et OPT-002 (audit ADB runtime). Commencer par OPT-001 si validation utilisateur. Ne lancer aucune installation, aucun changement de réglage, aucun root/flash. Si le propriétaire a déjà réalisé un audit, retrouver le rapport au lieu de recommencer. Demander seulement ce qui manque réellement.

## 8. Journal de session (à compléter sans effacer l'historique)

### 2026-12-14 — Initialisation du kit
- Décisions exprimées : créer un agent OpenCode et Claude Code, mémoire intersessions, fiche de tâches à tags, recherche web + proposition utilisateur, catalogue d'APK de base ; ajouter TachiyomiSY et un navigateur E-Ink léger (EinkBro proposé).
- État : analyse firmware statique initiale terminée ; aucun audit live, benchmark, root, patch ou flash validé.
- Fichiers créés : `agent.md`, `.opencode/agents/agent.md`, `.claude/agents/agent.md`, `AGENTS.md`, `CLAUDE.md`, `note-ia.md`, `optimisation.md`, `applications.md`, `README.md`.
- Prochaine action : ouverture du projet dans OpenCode ou Claude Code, validation OPT-001. Aucune commande exécutée sur l'appareil par ce kit.

### 2026-12-14 — Reprise Claude Code (application desktop, modèle Opus 5.5) — OPT-001 proposé
- Tâche / statut : OPT-001 `[à faire]` → `[à faire]` (proposition présentée, décision attendue). Aucune tâche `[en cours]`.
- Décision utilisateur : reprise, recherche et proposition demandées ; développement non autorisé à ce stade.
- Faits constatés (PC, lecture seule) : originaux présents (`update.upx`/`update.zip` 1 705 824 454 octets, en-tête ZIP valide ; images system/vendor aux tailles notées ; `extracted\` complet) ; `system-inventory.txt`, `audit\`, `scripts\`, `.git` racine absents. Outils : Git 2.56.0, 7-Zip 26.06, Python 3.15.2, sdat2img `0eec6c2` (2025-12-26), decryptBooxUpdateUpx `8f092ad` (2026-12-09, sous-module ExAndroidNativeEmu non initialisé), opencode présent ; ADB, fastboot, Java, JADX, apksigner, aapt absents ; WSL installé mais seule distribution `docker-desktop` (arrêtée). CLI `claude` absente du PATH (session via application desktop). Espace libre : C: 74 Go, D: 620 Go.
- Analyse statique : queues EXT = en-tête FEC Android (voir §5). Hypothèse forte dm-verity + FEC.
- Changelog 3.5 (firmware-info.json) : permissions réseau par application, mode enfants, recharge en veille sans réveil.
- Sources consultées : Get-FileHash (Microsoft Learn), AOSP dm-verity, libfec `fec_open.cpp`/`io.h`, gitignore (git-scm), Platform-Tools release notes (37.0.0 stable février 2026 selon recherche, à revérifier pour OPT-002), wiki Kavita KOReader (sync depuis v0.8.7).
- Nouvelles propositions ajoutées : OPT-032 (sync Kavita↔KOReader), OPT-033 (gel d'applications / réseau par app via réglages BOOX).
- État tablette : non connectée, aucune commande exécutée, aucune modification.
- Point de reprise : attendre décision OPT-001 (variante A minimale / B recommandée / C avec copie froide sur D:) et décision séparée sur `git init` local.

### 2026-12-14 — OPT-001 réalisé (Claude Code desktop, Opus 5.5)
- Tâche / statut : OPT-001 `[à faire]` → `[en cours]` → `[fait]`.
- Décision utilisateur (14/12/2026) : variante C acceptée, avec ces autorisations : script, SHA-256 + MD5, test ZIP, analyse dm-verity/FEC, lecture seule des originaux, copie de l'UPX sur D: dans un dossier NovaColorOS, `git init` local, premier commit après vérification. 12 exigences complémentaires (voir fiche OPT-001). Ajout d'OPT-032/033 au backlog validé, réalisation non autorisée.
- Fichiers créés : `scripts/reference-firmware.ps1`, `scripts/verity_fec_check.py`, `audit/reference-firmware.md`, `audit/reference-firmware.json`, `audit/manifest-sha256.txt`, `audit/protection-state.json`, `.gitignore`, `system-inventory.txt`, `.git/` ; hors dépôt : `D:\NovaColorOS\sauvegardes\firmware\Nova3Color-12699\` ; journaux `audit/logs/`, vérifications `audit/verifications/` (ignorés par Git).
- Modifications d'attributs : 26 originaux + manifeste et JSON en lecture seule (aucun contenu modifié).
- Résultats : voir `audit/reference-firmware.md` §3 (tous les contrôles concordants) et §6 (tests du script).
- Sources ajoutées : AOSP libfec `fec_open.cpp`, `io.h`, `fec_private.h` ; doc dm-verity AOSP ; RFC 8017 (PKCS#1 v1.5, DigestInfo SHA-256).
- État tablette : non connectée, aucune commande, aucune modification.
- Limites : authenticité partielle (clé verity contenue dans l'image ; otacert, bootloader et clé de test AOSP non vérifiés) ; restauration non démontrée ; version exacte de decryptBooxUpdateUpx ayant produit le ZIP inconnue (commit actuel consigné).
- Prochaine action : décision du propriétaire sur OPT-002.

### Gabarit de reprise (copier à chaque session)
- Date / tâche / statut avant → après :
- Décision utilisateur, date et périmètre :
- Sources externes (URL, version/commit, date de consultation) :
- Faits constatés / hypothèses :
- Fichiers modifiés, version/branche/commit si vérifiés :
- Commandes et résultats de tests, environnement :
- État de la tablette (version, modifications, rollback disponible) :
- Limites, erreurs, décisions différées/refusées :
- Action exacte suivante, dépendance ou question restante :
