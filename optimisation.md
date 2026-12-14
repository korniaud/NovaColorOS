# NovaColorOS — fiche d'optimisation et backlog

Initialisé le 14/12/2026. Cible : Nova3Color, firmware BOOX 3.5 build 12699, Android 10/API 29. Priorités proposées, à valider avec le propriétaire. Le but est une amélioration mesurable, pas une accumulation de tweaks.

## Méthode de suivi

Tags exacts : `[à faire]` (non démarré, proposition éventuellement différée/refusée), `[en cours]` (périmètre accepté, travail actif), `[fait]` (critères démontrés, validation si nécessaire), `[bloqué]` (dépendance/risque/échec identifié). Un seul `[en cours]` à la fois. Ne change pas le tag sur simple promesse. Les tâches terminées historiques sont dans `note-ia.md`. Pour chaque tâche : recherche web, proposition avec alternatives, accord utilisateur, réalisation, recette, compte rendu, décision et mise à jour des documents. Si tâche refusée, ajouter décision `refusée` et ne pas la planifier. Les tâches expérimentales ne sont pas des prescriptions.

P0 = sécurité/prérequis ; P1 = premières améliorations ; P2 = option utile ; P3 = recherche expérimentale. Le risque indiqué est celui de l'implémentation, pas de l'étude. Aucune action sur la tablette sans autorisation spécifique. Pour une tâche de recherche, `[fait]` peut conclure à un NO GO motivé, sans appliquer la modification.

## Phase A — référence, sécurité et mesures

### OPT-001 [fait] — Figer le firmware de référence (P0)
- **Décision 14/12/2026 : variante C acceptée** (script, SHA-256 + MD5, test ZIP, analyse dm-verity/FEC, lecture seule des originaux, copie UPX sur D: dans un dossier NovaColorOS dédié, `git init` local sans remote, premier commit après vérification). Exigences : égalité SHA-256 original/copie, mode vérification ultérieure, manifeste jamais écrasé silencieusement, `system-inventory.txt`, références/commits des outils, exclusions Git vérifiées, retour arrière ciblé, rapport distinguant intégrité/authenticité/restauration, UPX ≠ sauvegarde de la tablette, aucune modification des images ni des sécurités Android.
- Dépendances : images déjà reconstruites ; PC Windows.
- Contrôler présence, taille, MD5 du UPX (voir note), SHA-256 du UPX/ZIP/images/boot, versions des outils et structure. Consigner dans `audit/reference-firmware.md` ; protéger originaux par copies de travail séparées. Vérifier la nature des queues EXT sans tronquer les images.
- Proposer Git et exclusions adaptées : originaux, binaires propriétaires, APK, dumps privés, sauvegardes, venv. Pas de publication automatique. Documenter provenance HTTP et limites de confiance.
- Acceptation : manifeste reproductible, références immuables, fichiers absents signalés. Risque faible, lecture seule sur les originaux. Retour : aucun changement matériel.
- **Proposition 2026-12-14 (historique, acceptée en variante C)** :
  - Faits locaux (lecture seule) : `firmware\update.upx` et `update.zip` présents, 1 705 824 454 octets chacun (= taille API) ; en-tête ZIP `PK\x03\x04` confirmé sur `update.zip` ; `extracted\` complet (boot, persist, abl, xbl, rpm, pmic, *.new.dat(.br), transfer lists) ; `system-inventory.txt` et `audit\` absents ; pas de dépôt Git racine. Outils : Git 2.56.0, 7-Zip 26.06, Python 3.15.2 (venv), sdat2img commit `0eec6c2`, decryptBooxUpdateUpx commit `8f092ad` (sous-module ExAndroidNativeEmu non initialisé), ADB/fastboot/JADX/Java/apksigner absents, WSL présent avec seulement `docker-desktop`.
  - Analyse statique préliminaire des queues EXT : en-tête FEC Android (`FEC_MAGIC 0xFECFECFE`, roots=2) dans les 4 derniers Kio des deux images. system : inp_size 3 195 949 056 + fec_size 25 272 320 + 4096 = taille image ; vendor : 832 270 336 + 6 586 368 + 4096 = taille image. Hypothèse forte : queue = arbre de hachage dm-verity + métadonnées verity + données FEC, cohérent avec le flag `verify` de fstab.qcom. Conséquence : une image system/vendor modifiée sans régénérer verity serait rejetée ; ne jamais tronquer les queues.
  - Livrables proposés : `scripts\reference-firmware.ps1` (lecture seule, idempotent, journal) ; `audit\reference-firmware.md` ; `audit\manifest-sha256.txt` (format sha256sum) ; test `7z t` du ZIP ; décodage de l'en-tête FEC et recherche `VERITY_MAGIC 0xB001B001`. Option : attribut lecture seule sur les originaux (réversible). Option séparée : `git init` local + `.gitignore` excluant firmware, images, extracted, analysis, archives, venv et dépôts d'outils, sans remote.
  - Sources (consultées le 14/12/2026) : https://learn.microsoft.com/powershell/module/microsoft.powershell.utility/get-filehash ; https://source.android.com/docs/security/features/verifiedboot/dm-verity ; https://android.googlesource.com/platform/system/extras/+/refs/heads/android15-platform-release/libfec/fec_open.cpp ; https://android.googlesource.com/platform/system/extras/+/e42c1f1/libfec/include/fec/io.h ; https://git-scm.com/docs/gitignore .
- **Réalisation et clôture 14/12/2026 (PC uniquement, aucune action tablette)** — rapport `audit/reference-firmware.md`, données `audit/reference-firmware.json`, manifeste `audit/manifest-sha256.txt` (68 fichiers ; SHA-256 du manifeste `ff624196…99ea`), scripts `scripts/reference-firmware.ps1` (modes Inventory/Create/Backup/Protect/Verify/Unprotect/All, `-DryRun`, `-Quick`) et `scripts/verity_fec_check.py`.
  - Mesuré : MD5 et taille de l'UPX = API ; `7z t` OK ; CRC 17/17 ZIP = `extracted/` ; FEC (en-têtes, données, disposition) concordants ; arbre dm-verity recalculé = hash racine signé et = arbre stocké, pour system et vendor ; signatures des tables verity valides avec `/verity_key` de system.img ; copie `D:\NovaColorOS\sauvegardes\firmware\Nova3Color-12699` identique (SHA-256) ; Verify 68/68, 26 originaux en lecture seule ; `system-inventory.txt` généré (4226 fichiers / 431 dossiers).
  - Tests : simulation sans écriture ; refus de recréer le manifeste (code 1, empreinte inchangée) ; détection d'une modification, d'un ajout et d'une copie altérée sur jeu factice (code 2) ; Unprotect ciblé et complet ; écriture directe sur image refusée.
  - Git local initialisé (branche main, aucun remote), exclusions contrôlées par `git check-ignore` et `git status --ignored`, premier commit de référence.
  - Limites : authenticité non établie (HTTP, clé verity contenue dans l'image, otacert et bootloader non vérifiés, clé de test AOSP non exclue) ; capacité de restauration non démontrée ; l'UPX n'est pas une sauvegarde de la tablette. Constat : system-as-root, dm-verity Android `verify` pré-AVB, boot.img v0 sans AVB → toute modification de system/vendor invalide verity (impact OPT-019/028).

### OPT-002 [à faire] — Audit ADB runtime sans root (P0)
- Dépendance : OPT-001. Vérifier `adb version`, `adb devices` (une seule cible autorisée), modèle et build ; relever bootloader/Verified Boot déclarés, SELinux, noyau, ABI, stockage, CPU policies, zram/algorithm/swap, mémoire, processus, services, packages, propriétés BOOX, énergie et paramètres de rafraîchissement accessibles. Les refus d'accès sont des résultats, pas un motif pour escalader en root.
- Produire `scripts/audit.ps1` et un rapport daté local ; éviter les identifiants inutiles, nettoyer avant partage. ADB peut révéler des données personnelles ; ne pas exposer les rapports bruts.
- Acceptation : état de départ réel, données lisibles et erreurs tracées, distinction avec config statique. Risque faible ; aucune commande de modification.
- **Proposition 14/12/2026 (en attente de décision, aucun développement)** :
  - Prérequis PC : Android SDK Platform-Tools officiel pour Windows (notes de version https://developer.android.com/tools/releases/platform-tools ; 37.0.0 stable de février 2026 d'après la recherche du 14/12/2026, version exacte relevée au téléchargement), depuis l'URL Google stable `https://dl.google.com/android/repository/platform-tools-latest-windows.zip`, décompressé dans `D:\NovaColorOS\outils\platform-tools-<version>\` (hors dépôt). Consigner SHA-256 du ZIP, `adb version` et signature Authenticode de `adb.exe`. Alternatives : `winget install Google.PlatformTools` (version moins maîtrisée) ou SDK Manager d'Android Studio (lourd).
  - Côté tablette, action du propriétaire uniquement : activer Options développeur + Débogage USB, accepter l'empreinte RSA du PC. Retour arrière : désactiver le débogage et révoquer les autorisations.
  - `scripts/audit.ps1` : préflight (une seule cible `device`, `ro.product.device=Nova3Color`, build 12699, niveau de batterie), puis liste blanche de commandes en lecture : getprop ; `ro.boot.veritymode`, `ro.boot.verifiedbootstate`, `ro.boot.flash.locked`, `getenforce` ; SHA-256 de `/verity_key` comparé à `5b5790b5…759d3d` (OPT-001) ; uname, cpuinfo, policies cpufreq ; meminfo, swaps, zram, swappiness ; df/mount ; noms des partitions by-name ; dumpsys meminfo/cpuinfo/battery/power/deviceidle ; ps/top ; `pm list packages -f -U --show-versioncode` et paquets désactivés ; `settings list global/system/secure` (base OPT-007) ; propriétés BOOX ; zones thermiques. Le script refuse toute commande d'écriture (`settings put`, `pm disable`, `am`, `svc`, `reboot`…). Sorties brutes dans `audit/raw/<date>/` (ignoré par Git) ; rapport `audit/runtime-<date>.md` expurgé (numéro de série, MAC, comptes, SSID, android_id).
  - Bénéfice : état réel de départ (verity effectivement active, ZRAM, CPU, mémoire, paquets actifs) pour OPT-003/004/007/008/020, et premier élément d'authenticité (clé verity de la tablette = clé du firmware de référence). Risque faible : lecture seule ; ADB ouvert pendant l'audit seulement ; données personnelles dans les bruts, conservées localement.

### OPT-003 [à faire] — Benchmark de référence reproductible (P0)
- Dépendance : OPT-002. Définir jeux de tests locaux (un gros CBZ, un CBR, un PDF, une page simple et une page complexe Panels+), versions, niveau batterie, luminosité, orientation, E-Ink, température, cache froid/chaud et réseau identiques. Ne pas redistribuer les BD.
- Mesurer démarrage KOReader (froid/chaud séparés), ouverture des fichiers, délai détection cases, délai toucher→affichage stabilisé, mémoire PSS/available, CPU, thermique, erreurs, autonomie lecture/veille. Pour E-Ink, filmer extérieurement ou chronométrer de façon répétable : les métriques Android ne mesurent pas la stabilisation physique.
- Protocole proposé : au moins 5 répétitions par scénario de latence, médiane et dispersion ; autonomie comparée sur des durées suffisantes à réglages identiques, répéter si bruit. Convenir des seuils avant modification (exemple : gain médian >=10 % au-delà du bruit, aucune régression fonctionnelle ; seuil à valider).
- Acceptation : `tests/protocole.md`, données brutes et synthèse ; baseline réutilisable. Ne jamais présenter le gain avant test matériel.

### OPT-004 [à faire] — Inventaire APK et dépendances (P0)
- Dépendances : OPT-002 et images. Cartographier chemins APK, package ID via manifeste/aapt ou `pm list packages -f`, services/receivers/providers, UID partagé, permissions privilégiées, dépendances BOOX, versions et processus actifs. Comparer avec `applications.md`.
- Acceptation : liste de conservation + candidats désactivables, risque, fonction perdue, alternative et restauration par package ; aucune désactivation. Ne pas déduire RAM depuis taille APK.

### OPT-005 [à faire] — Sauvegarde et protocole de récupération (P0)
- Dépendances : OPT-001/002. Sauvegarder livres, réglages KOReader/plugins/progression, notes BOOX selon les usages, puis étudier modes recovery/fastboot/EDL spécifiques au modèle, clés/signature, données de calibration, sauvegarde de partitions et limites de lecture. Ne pas redémarrer en mode spécial sans accord.
- Acceptation : sauvegardes utilisateurs vérifiées (lecture et échantillon de restauration hors données existantes), stratégie de récupération écrite avec sources modèle/build. Une étude NO GO est possible. Le GO flash/root nécessite une méthode réellement validée, pas seulement la présence de l'OTA.
- Risque élevé si essais matériels avancés ; pas de flash, unlock ni EDL write dans ce lot.

## Phase B — NovaColorOS Lite (sans root en priorité)

### OPT-006 [à faire] — Socle APK et profil de lecture (P1)
- Dépendances : OPT-004/005. Proposer le choix minimal dans `applications.md` (conserver KOReader/Panels+, ajouter navigateur E-Ink et TachiyomiSY demandés, outils facultatifs). Traiter la validation de chaque nouvel APK dans OPT-030 et OPT-031 ; ne pas installer les deux en bloc. Vérifier source, version, minSdk, ABI, signatures, droits et compatibilité E-Ink ; préserver versions installées fonctionnelles.
- Acceptation : manifeste approuvé par le propriétaire, sources et versions figées, sauvegarde configurations ; installation et validation uniquement pour les applications approuvées. Risque faible à modéré. Retour : conserver version/configuration précédente, pas de downgrade forcé.

### OPT-007 [à faire] — Réduire les animations Android (P1)
- Dépendance : OPT-003. Vérifier réglages originaux et proposer animations désactivées ou 0,5x si utile. N'utiliser que réglages réversibles supportés ; stocker valeurs exactes, y compris valeur absente.
- Acceptation : mesures d'ouverture/navigation, aucune gêne tactile/E-Ink, restauration exacte. Bénéfice attendu surtout perceptif ; ne pas prétendre accélérer le CPU.

### OPT-008 [à faire] — Debloat BOOX par application (P1)
- Dépendances : OPT-003/004/005. Sous-lots distincts OPT-008A boutique, 008B cloud/sync, 008C email/lecteurs/outils inutilisés, 008D impression/Google si propriétaire n'en a pas besoin. Créer une fiche par package réellement identifié et valider un package à la fois. Pas de désinstallation système ; préférer désactivation utilisateur 0 après capture de l'état original.
- Acceptation : une modification à la fois, mesure RAM/CPU/veille, vérifier bibliothèque/KOReader/OPDS/Panels+, Settings, Wi-Fi, notifications et redémarrage si autorisé ; rollback testé et commandes exactes. Réactiver si aucun gain ou régression. Ne pas désactiver lanceur BOOX, SystemUI, services E-Ink, installateur, clavier actif, fournisseurs de stockage ni sécurité.

### OPT-009 [à faire] — Lanceur léger et démarrage lecture (P1)
- Dépendances : OPT-003/005/006. Comparer bureau BOOX conservé, Gretel et éventuel lanceur E-Ink alternatif. Tester accès paramètres, applications, fichiers et retour au bureau original. Ne pas créer de mode kiosque verrouillant l'utilisateur.
- Acceptation : choix utilisateur, démarrage stable et retour réversible, délai navigation mesuré ; pas de promesse de gain RAM sans preuve.

### OPT-010 [à faire] — Réglages E-Ink existants pour KOReader (P1)
- Dépendance : OPT-003. Tester modes BOOX disponibles par application, contraste/couleur, rafraîchissement complet périodique, paysage, chevauchement et profils Panels+ Smart/Safe, crop. Mesurer délai et rémanence avec les mêmes planches ; comparer rendu couleur, lisibilité et bulles intactes.
- Acceptation : profil Comics US et profil manga/BD si utile, réglages documentés, compromis approuvé ; pas de modification des drivers ou paramètres électriques.

### OPT-011 [à faire] — Logs BOOX et services de fond (P1)
- Dépendances : OPT-002/003. Vérifier la propriété de sauvegarde log, le processus et l'activité d'écriture. Si inactif, conclure NO GO. Si actif, proposer mécanisme réversible supporté, préserver logs d'erreurs indispensables. Ne pas désactiver logcat global ni masquer des traces de diagnostic.
- Acceptation : preuve activité avant/après, aucune perte de fonction, mesure réelle ou conclusion sans changement.

### OPT-012 [à faire] — Entretien stockage et réseau (P2)
- Dépendances : OPT-002/003/005. Examiner espace libre `/data`, erreurs I/O, cache et téléchargements KOReader, comportements Wi-Fi/veille. Proposer réglages/maintenance sans supprimer des livres ou caches utiles automatiquement ; séparer ouverture locale et réseau Kavita.
- Acceptation : délai d'ouverture et espace mesurés, fichiers/progression préservés ; aucune action destructive, retour arrière.

### OPT-030 [à faire] — Navigateur léger E-Ink : EinkBro (P1, demandé)
- Dépendances : OPT-002/003/005 ; proposition de version dans OPT-006. Rechercher la release stable officielle, minSdk, ABI, signature, état de WebView et correctifs de sécurité ; comparer NeoBrowser sur le même jeu de sites légitimes. Sources : https://github.com/plateaukao/einkbro ; https://f-droid.org/packages/info.plateaukao.einkbro/ (Android 7+ annoncé, consultation 14/12/2026).
- Tester démarrage, mémoire, pagination, zoom, lisibilité, téléchargements, navigation et rémanence. Ne pas sacrifier la sécurité pour la vitesse ; pas de mise à jour WebView forcée ou de désactivation de TLS. Demander l'accord avant installation, puis avant changement de navigateur par défaut.
- Acceptation : version choisie et vérifiée, résultats comparatifs, retour au navigateur d'origine, décision utilisateur. Aucun gain déclaré avant mesure.

### OPT-031 [à faire] — TachiyomiSY (P1, demandé)
- Dépendances : OPT-002/003/005 ; proposition de version dans OPT-006. Source https://github.com/jobobby04/TachiyomiSY/releases ; Android 8+ annoncé par le dépôt (consultation 14/12/2026). Vérifier APK stable et ABI/minSdk/signature réels ; ne pas installer de preview ni d'extensions non approuvées.
- Tester lecture locale manga et CBZ compatibles, orientation, sens de lecture, progression, cache/préchargement, mémoire et autonomie. Vérifier séparément intégration Kavita via une source compatible et légitime si demandée ; aucune extension externe par défaut, pas de secrets dans les notes.
- Acceptation : version stable validée et usage E-Ink testé, sauvegarde bibliothèque/progression, méthode de désinstallation/restauration, coexistence KOReader. Ne pas remplacer KOReader automatiquement.

## Phase C — chaîne de lecture KOReader / Panels+

### OPT-013 [à faire] — Profilage Panels+ (P1)
- Dépendance : OPT-003. Identifier version installée et source exacte ; étudier pipeline décodage → détection → zoom → rafraîchissement. Mesurer par étape et comparer manga/comics, PDF/CBZ ; OCR désactivé si non utile, sans modifier le rendu par défaut. Vérifier existence de mécanismes de cache/préchargement avant réimplémentation.
- Acceptation : points chauds chiffrés, cas de reproduction et proposition du meilleur levier. Patch de mesure isolé et réversible si approuvé.

### OPT-014 [à faire] — Cache persistant des coordonnées de cases (P1)
- Dépendance : OPT-013. Si absent/insuffisant, concevoir cache versionné par identité du document, page, rotation, réglages et version du détecteur ; invalidation lors d'un changement, quota et purge manuelle. Stocker coordonnées, pas copies de BD. S'il existe déjà, améliorer seulement le point démontré.
- Acceptation : résultat identique au calcul initial, ouverture/relecture plus rapide, invalidation correcte et fallback sans cache, mémoire et espace maîtrisés. Patch local KOReader réversible.

### OPT-015 [à faire] — Préchargement borné de la page suivante (P2)
- Dépendance : OPT-013 ; examiner OPT-014 en premier. Proposer préanalyse asynchrone ou opportuniste seulement si architecture Lua/Android le permet, une page d'avance, annulation lors changement de page ou veille, limites mémoire/CPU. Pas de blocage UI ni boucle continue.
- Acceptation : délai toucher→affichage réduit, aucune régression de navigation rapide, mémoire/consommation comparées ; désactivation par réglage.

### OPT-016 [à faire] — Détection des comics à cases irrégulières (P2)
- Dépendance : OPT-013. Rechercher algorithmes existants/licences, tester gutters noirs/blancs, bulles débordantes, cases superposées, pages doubles, ordre gauche-droite et manga. Proposer réglages adaptatifs ou zoom manuel de secours ; préserver lisibilité plutôt que maximiser découpage.
- Acceptation : jeu local annoté, taux de cases manquées/coupées et ordre correct comparés au plugin stock, latence mesurée, fallback. Aucun OCR imposé.

### OPT-017 [à faire] — Précalcul optionnel sur serveur Debian (P2)
- Dépendances : OPT-013/014. Étudier un outil serveur de détection compatible avec le format de cache, calcul sur copie locale des ouvrages ou API autorisée, aucune modification des CBR/CBZ/PDF source. Éviter de transmettre des contenus à des tiers. Conserver fallback hors ligne et synchronisation fiable par version/hash.
- Acceptation : prototype sur quelques pages, concordance coordonnées/ordre, temps tablette réduit au-delà du coût réseau, fonctionnement hors ligne, aucune clé Kavita dans le dépôt. Fonctionnalité à proposer, pas exigence.

### OPT-018 [à faire] — Intégration Kavita et parcours de lecture (P2)
- Dépendance : OPT-006. Vérifier OPDS/progress sync existants, reprise, téléchargement, enchaînement tomes, affichage couvertures ; comparer plugin Kamare ou client Android dédié uniquement si gain fonctionnel. Respecter les formats PDF/CBR/CBZ/EPUB et l'usage déjà fonctionnel. Ne pas remplacer KOReader sans accord.
- Acceptation : connexion locale, téléchargement, progression/reprise bidirectionnelle si supportée et hors ligne ; aucune perte de progression, secrets hors dépôt.

### OPT-032 [à faire] — Synchronisation de progression KOReader ↔ Kavita (P2, proposition agent 14/12/2026 ; ajout au backlog validé par le propriétaire le 14/12/2026, réalisation non autorisée)
- Dépendances : OPT-005 (sauvegarde progression KOReader), OPT-018. Kavita propose depuis v0.8.7 une synchro bidirectionnelle via le « Custom Sync Server » de KOReader, étendue à PDF/EPUB/archives en v0.8.9. Sources : https://wiki.kavitareader.com/guides/3rdparty/koreader/ ; https://newreleases.io/project/github/Kareadita/Kavita/release/v0.8.9 ; problème connu https://github.com/Kareadita/Kavita/issues/4518 (erreurs push/pull v0.8.9.1). Le wiki avertit que la synchro automatique peut écraser la progression.
- Proposition : vérifier version Kavita du serveur, tester sur un seul livre de test, synchro manuelle d'abord, sans clé dans les notes. Bénéfice hypothétique : reprise entre appareils/web. Risque : perte de position ; rollback = désactiver la synchro et restaurer les sidecars `.sdr` sauvegardés.
- Acceptation : décision propriétaire, test sur copie, aucune progression perdue.

### OPT-033 [à faire] — Réglages natifs BOOX : gel d'applications et réseau par application (P1, proposition agent 14/12/2026 ; ajout au backlog validé par le propriétaire le 14/12/2026, réalisation non autorisée)
- Dépendance : OPT-002 (constater l'état) ; aucune ADB d'écriture nécessaire. Le changelog 3.5 du build (firmware-info.json) annonce la gestion des permissions réseau par application ; des retours utilisateurs signalent que « App Freeze » BOOX tue des applications en arrière-plan. Sources : https://redlib.andus.dev/r/Onyx_Boox/comments/1hu9n0o/any_solution_for_the_permissions_manager_on_fw (miroir Reddit, gestionnaire de permissions 3.5.x, retours contradictoires) ; https://shop.boox.com/blogs/news/boox-firmware-v3-5-new-features (non spécifique Nova3 Color) ; le fil exact sur « App Freeze » (retour Tab X 3.5, résultat de recherche du 14/12/2026) reste à retrouver avant citation. Retours utilisateurs = hypothèses, pas faits.
- Proposition : relever (photo/notes) l'état actuel ; régler par l'interface BOOX : réseau coupé pour les apps BOOX inutilisées, gel désactivé pour KOReader et éventuellement TachiyomiSY. Bénéfice hypothétique : moins d'activité réseau/réveils, KOReader non tué. À mesurer avec OPT-003.
- Acceptation : réglages initiaux consignés, un changement à la fois, retour à l'état initial possible depuis l'interface.

## Phase D — système avancé et profil Performance (recherche d'abord)

### OPT-019 [à faire] — Faisabilité root/modifications systemless (P2)
- Dépendances : OPT-001/002/005 et gains Lite mesurés. Rechercher preuves modèle/build exacts, Magisk, états bootloader/AVB/dm-verity, signatures et recovery. Évaluer risque effacement et sécurité. Étudier image boot uniquement sur PC et procédure de rollback. Ne pas utiliser tutoriel d'un autre modèle.
- Acceptation : rapport GO/NO GO argumenté avec prérequis. Cette tâche n'autorise aucun unlock/root/flash. Si restauration non démontrée, garder expérimentation bloquée.

### OPT-020 [à faire] — ZRAM, LMK et limites d'arrière-plan (P2)
- Dépendances : OPT-002/003/019 si root requis. Mesurer saturation, compression, swap-in/out et pression mémoire pendant lecture. Tester une seule variable si justifié : tailles, algo, swappiness ou limite background ; 1,5 Gio et 60/80/100 sont seulement candidats. Ne jamais redimensionner une ZRAM active à l'aveugle.
- Acceptation : moins de fermetures/latence, CPU/autonomie comparables, rollback exact. NO GO si pas de pression mémoire ou gain.

### OPT-021 [à faire] — Profil CPU ponctuel pendant lecture (P2)
- Dépendances : OPT-002/003/013/019 si root requis. Analyser fréquence/policies, cpusets, service perf Qualcomm, throttling, API autorisées. Tester si sous-utilisation prouvée, boost temporaire borné, aucune modification des fréquences maximales ou sécurité thermique. Pas de fréquence imposée en permanence.
- Acceptation : délai réel réduit, température/consommation et retour au repos contrôlés ; arrêt automatique au quit/veille ; restauration des valeurs originales.

### OPT-022 [à faire] — Préchargement Qualcomm et I/O (P3)
- Dépendances : OPT-002/003/019 si requis. Vérifier services/bibliothèques iop/uxe, valeurs effectives, raison de désactivation et support. Comparer mécanisme natif et cache applicatif. Ne pas activer les cinq propriétés ensemble.
- Acceptation : expérimentation isolée seulement si service présent, gain mesuré, absence de crash/logs excessifs ; NO GO si non supporté.

### OPT-023 [à faire] — Analyse SDK BOOX et API E-Ink (P2)
- Dépendances : OPT-001/010. Décompiler framework.jar/services.jar, APK nécessaires et ODEX/VDEX si JAR sans dex. Chercher EpdController/RefreshMode/Dither et correspondances SDK/documentation BOOX, accès et permissions. Comparer avec KOReader Android et OnyxTweaks Android 12 / XBTNF plus ancien.
- Acceptation : cartographie des classes/méthodes avec preuves et compatibilité, proposition d'une intégration publique/sûre ; pas d'écriture sysfs, pas de patch framework dans ce lot.

### OPT-024 [à faire] — Adaptation de l'intégration E-Ink à KOReader (P3)
- Dépendances : OPT-010/023/019 si requis. Choisir le point d'intégration le moins intrusif (API Android/SDK BOOX, plugin/bridge), éviter de forker tout le framework si inutile. Étudier licence et maintenabilité. OnyxTweaks cible Android 12 : aucun port Android 10 supposé acquis.
- Acceptation : profil par application et mode de rafraîchissement testé, aucune perte couleur/tactile/veille, bénéfice physique mesuré, rollback. Pas de waveforms/VCOM ni désactivation des protections.

### OPT-025 [à faire] — Sécurité et maintenance Android 10 (P2)
- Dépendance : OPT-002. Évaluer l'ancienneté du patch, mises à jour officielles et applications encore maintenues, navigateur/WebView, exposition réseau, certificats, compte Google/cloud, limites de rétroportage. Proposer usage réseau local et minimisation de surface ; pas de désactivation des vérifications pour accélérer.
- Acceptation : politique de mise à jour APK et limites de sécurité documentées, accès Kavita sécurisé selon l'installation réelle ; aucune promesse de patch AOSP applicable sans validation.

## Phase E — livraison et pérennité

### OPT-026 [à faire] — Toolkit Lite reproductible (P1)
- Dépendances : changements Lite validés. Regrouper uniquement modifications retenues dans scripts PowerShell avec manifeste cible, audit/plan/apply/restore séparés, simulation par défaut, journal, tests et gestion état partiel. Préserver paramètres d'origine, versions et données.
- Acceptation : installation et retour arrière démontrés sur cible, répétition idempotente et refus sur modèle/build incorrect, documentation complète. Pas de root obligatoire, pas de binaire BOOX redistribué.

### OPT-027 [à faire] — Module avancé (P3)
- Dépendances : OPT-019 avec GO spécifique, OPT-005 et optimisations avancées validées. Préférer module systemless minimal et désactivable, pas d'écriture directe partitions. Prévoir procédure de démarrage/récupération si module défectueux.
- Acceptation : tests et désactivation contrôlée, gains justifiés, revue indépendante. Si restauration/root non validés, état `[bloqué]` au moment de la décision, aucun déploiement.

### OPT-028 [à faire] — Étudier une image firmware personnalisée (P3)
- Dépendances : OPT-005/019/026 et décision utilisateur. Analyser format OTA, reconstruction Linux avec UID/GID, liens, xattrs/SELinux, signature, vérification boot, intégrité des partitions et stratégie de distribution de patches seulement. Ne pas écraser les images stock ; ne jamais publier composants propriétaires. Étudier intérêt réel par rapport au toolkit Lite.
- Acceptation : étude GO/NO GO ; aucune installation autorisée par cette tâche. Flash permanent hors périmètre tant que récupération indépendante, revue et autorisation spécifiques ne sont pas obtenues.

### OPT-029 [à faire] — Recette finale et suivi versions (P1)
- Dépendances : profil Lite retenu ou version avancée candidate. Refaire benchmark de référence, tester KOReader/Panels+/Kavita, lecture hors ligne, USB, Wi-Fi, tactile, stylet, éclairage, modes E-Ink, batterie, veille/réveil et paramètres. Documenter changelog et installation/restauration, versions d'APK/plugins figées.
- Acceptation : résultats avant/après, anomalies restantes et décisions, GO utilisateur pour la version ; pas de publication automatique. Étendre à d'autres modèles seulement via tâche séparée.

## Fiche à compléter avant toute réalisation

```text
ID / titre / tag :
Priorité / dépendances :
Problème observable :
Recherche (URL, date, version/commit, compatibilité, licence) :
Faits locaux (fichier:ligne ou commande/résultat) :
Proposition / alternative / bénéfice hypothétique :
Risques, effets sur fonctions, droits nécessaires :
Périmètre et fichiers :
Décision utilisateur (date / accepté, refusé, différé / conditions) :
Plan d'exécution et simulation :
Protocole avant/après / critères convenus :
Retour arrière exact :
Résultats réellement mesurés / régressions :
Décision de clôture / preuve / état de reprise :
```
