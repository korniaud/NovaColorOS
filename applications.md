# NovaColorOS — catalogue APK et plugins de base

Initialisation 14/12/2026. KOReader/Panels+ sont déjà utilisés. Le propriétaire demande explicitement TachiyomiSY et un navigateur rapide/léger E-Ink dans le socle ; EinkBro est notre proposition pour ce navigateur. Les versions, les tests et les installations restent à valider. Les autres ajouts sont facultatifs. Aucune installation ni suppression automatique. Les APK ne sont pas fournis dans le kit. Vérifier les versions réellement installées avant toute mise à jour et rechercher les releases actuelles à chaque décision. Cible Android 10/API 29 et ARM64 (ABI à vérifier sur l'appareil).

## 1. Socle minimal recommandé

| État | Application | Rôle | Source de référence | Proposition / contrôle |
|---|---|---|---|---|
| [à faire] | KOReader | Lecteur principal EPUB/PDF/CBR/CBZ | https://github.com/koreader/koreader/releases | Déjà utilisé et fonctionnel ; conserver version/config actuelles ; APK ARM64 à sélectionner seulement si mise à jour nécessaire, minSdk et signature à vérifier. |
| [à faire] | Panels+ Vanilla | Zoom case par case | https://github.com/KristanLaimon/PanelsPlus/releases | Plugin KOReader Lua/ZIP, **pas un APK**. Déjà installé et fonctionnel ; sauvegarder la version en place ; OCR facultatif, sans intérêt démontré pour notre objectif principal. |
| [à faire] | EinkBro (OPT-030) | Navigateur E-Ink demandé | https://github.com/plateaukao/einkbro/releases ; https://f-droid.org/packages/info.plateaukao.einkbro/ | Android 7+ annoncé sur F-Droid, WebView Android ; pagination, mode lecture et navigation par toucher à tester. Vérifier WebView, sécurité et téléchargements Android 10 ; conserver NeoBrowser jusqu’à validation. |
| [à faire] | TachiyomiSY (OPT-031) | Lecteur manga demandé | https://github.com/jobobby04/TachiyomiSY ; https://github.com/jobobby04/TachiyomiSY/releases | Android 8+ annoncé par le projet ; choisir stable et ABI compatible, vérifier signatures ; tester lecture locale, cache, E-Ink et sources légitimes. Aucune extension installée par défaut. |
| [à faire] | Gretel | Lanceur minimaliste pour accès direct à KOReader | https://github.com/abeant/gretel | Projet testé par son auteur sur Nova Air Android 10 ; pas validé sur Nova3 Color. Tester sans désactiver lanceur BOOX, retour HOME/Settings garanti. Alternative : garder bureau BOOX. |
| [à faire] | Material Files | Gestionnaire fichiers, transferts locaux | https://f-droid.org/packages/me.zhanghai.android.files/ ; https://github.com/zhanghai/MaterialFiles | Facultatif ; Android 6+ indiqué sur F-Droid, vérifier release et signature. Garder gestionnaire BOOX s'il suffit. |
| [à faire] | Obtainium | Mise à jour des APK à partir des sources | https://f-droid.org/packages/dev.imranr.obtainium.fdroid/ ; https://github.com/ImranR98/Obtainium | Facultatif, Android 8+ indiqué sur F-Droid ; privilégier vérifications manuelles/version figée pendant benchmarks. Ne pas activer les mises à jour automatiques non validées. |

Recommandation : conserver KOReader et Panels+ déjà en place, puis tester séparément EinkBro et TachiyomiSY, demandés pour le socle. Choisir ensuite si un gestionnaire de fichiers indépendant et/ou Gretel est vraiment utile. Un outil de mise à jour n'est pas obligatoire. Les sources de ces propositions ont été recherchées le 14/12/2026 ; les APK précis n'ont ni été téléchargés ni inspectés sur la cible. Les états sont ceux des tâches de validation du socle, pas ceux de l'installation passée.

## 2. Extensions optionnelles à proposer, pas à préinstaller

| État | Solution | Usage / condition |
|---|---|---|
| [à faire] | F-Droid — https://f-droid.org/ | Alternative à Obtainium ou téléchargement direct ; choix d'un canal stable par APK pour conserver la même signature. Pas besoin des deux par défaut. |
| [à faire] | Kamare — https://github.com/fpammer/kamare.koplugin | Plugin KOReader/Kavita, à étudier seulement si OPDS/sync insuffisants. Compatibilité formats/Android et version KOReader à confirmer. |
| [à faire] | Kover — https://github.com/rodonisi/kover | Client Kavita alternatif ; option de comparaison, pas remplacement automatique. Android 10/minSdk, mode E-Ink et formats à vérifier. |
| [à faire] | inkOS / autre lanceur E-Ink | Rechercher une alternative si Gretel insuffisant, sans empiler plusieurs launchers. |
| [à faire] | Lecteur PDF de secours / NeoReader | Conserver NeoReader au départ ; n'ajouter un autre lecteur que si besoin documenté. |

Aucun APK de root, Xposed, Magisk ou gestion CPU dans le socle. Ils relèvent de l'étude OPT-019 et d'un GO séparé. Aucune application cloud ou Google supplémentaire par défaut. Le besoin de navigateur et de TachiyomiSY est exprimé ; le propriétaire tranche les versions, les extensions éventuelles, et ses besoins de notes, stylet, dictionnaire et boutique.

## 3. APK BOOX d'origine : inventaire initial des candidats

Les noms ci-dessous proviennent du listing de `system.img`. Ce sont des noms de dossiers/APK, **pas des package IDs confirmés**. Une application présente dans le firmware n'est pas nécessairement active. Taille = stockage de l'APK, pas RAM ni gain récupérable sur `/data` après désactivation. L'inventaire complet inclut aussi `system/priv-app`, `system/product` et `vendor/app` ; compléter par ADB et manifestes, sans se limiter à cette liste.

| État | Nom relevé | Proposition initiale |
|---|---|---|
| [à faire] | app-market-release | Boutique BOOX : candidat si inutilisée. Vérifier liens avec mises à jour et lanceur. |
| [à faire] | igetshop-release | Boutique/lecture commerciale présumée ; candidat, vérifier rôle réel. |
| [à faire] | ksync-release | Synchronisation présumée ; candidat seulement si aucun besoin de cloud/notes. |
| [à faire] | EasyTransfer | Transferts ; candidat si autre méthode disponible et pas de dépendance. |
| [à faire] | kmail-release | Email présumé ; candidat si inutilisé. |
| [à faire] | NeoBrowser | Navigateur ; conserver si nécessaire pour téléchargement/authentification, évaluer sécurité. Ne pas confondre navigateur et WebView. |
| [à faire] | kreader2-release | NeoReader ; conserver initialement comme secours PDF/annotations et vérifier intégration bibliothèque avant tout changement. |
| [à faire] | knote2-release | Notes ; conserver si stylet utilisé, sauvegarder données et vérifier dépendances. |
| [à faire] | dict-release | Dictionnaire ; décider selon usages KOReader/BOOX. |
| [à faire] | Music-release / VoiceRecorder-release | Audio ; candidats distincts si inutilisés. |
| [à faire] | Gallery-release / calculator-release / Clock-release | Petits outils, priorité basse si non actifs. |
| [à faire] | floatingbutton-release | Navigation BOOX ; conserver en premier lieu. |
| [à faire] | Kime-release / OnyxLatinIME-release | Claviers ; préserver au moins un clavier fonctionnel, ne pas supprimer sans test. |
| [à faire] | tscalibration-release / ProductionTest-release | Diagnostic/calibration : ne pas désactiver sans preuve d'absence de dépendance, priorité à la préservation. |
| [à faire] | GoogleCalendarSyncAdapter / GoogleContactsSyncAdapter | Candidats si pas de compte/usage ; traiter séparément. |
| [à faire] | BuiltInPrintService / PrintRecommendationService / PrintSpooler | Candidats si pas d'impression ; analyser séparément. |

### Composants à préserver (règle initiale)

Android SystemUI, Settings, lanceur BOOX jusqu'à validation d'un remplacement réversible, services de stockage/MediaProvider/DocumentsUI, package installer, permissions, WebView si nécessaire, réseau/Wi-Fi/Bluetooth, gestion énergie/thermique, composants BOOX E-Ink, affichage/tactile/stylet, clavier actif, security/TrustZone, framework, services Qualcomm essentiels et mises à jour/récupération. Les composants vendor téléphonie/GNSS/NFC/FM ne sont pas automatiquement supprimables sous prétexte qu'ils semblent inutilisés ; vérifier présence et activité, dépendances et risque. Aucun package ID ne doit être deviné.

## 4. Fiche de validation APK (une par application et par version)

```text
ID / statut [à faire] :
Nom, rôle, package ID confirmé :
Origine (stock / tiers / plugin) et source officielle :
Version installée / version candidate / release + date :
MinSdk / ABI / signature certificat SHA-256 / SHA-256 APK :
Licence / permissions / dépendances :
Processus et consommation observée (si stock) :
Décision utilisateur : conserver / installer / remplacer / désactiver / refuser :
Préconditions / sauvegarde données / chemin d'installation :
Test fonctionnel (lecture, fichiers, réseau, E-Ink, autonomie si concernée) :
Restauration et résultat vérifié :
État réel, preuves, prochaine action :
```

## 5. Règles d'installation / maintenance

1. Vérifier appareil, version Android, ABI et package ID. Préférer sources développeur ou F-Droid officiel ; ne pas mélanger canaux de signatures incompatibles. Contrôler signature avec apksigner si disponible, empreinte SHA-256 et provenance ; une empreinte calculée localement n'authentifie pas à elle seule une release. Refuser binaires suspects et APK modifiés inconnus.
2. Sauvegarder données et paramètres avant mise à jour ; ne pas désinstaller une application qui contient une progression non sauvegardée. Toute commande `adb install`, `pm disable-user` ou autre modification nécessite accord explicite. Préférer applications utilisateur, pas intégration système privilégiée.
3. Conserver une matrice de versions compatibles KOReader/plugins ; APK ARM64 et Android 10 à vérifier. Ne jamais imposer une mise à jour de la version qui fonctionne. Ne pas embarquer les APK propriétaires dans le dépôt ou le kit.
4. Figer les versions durant les benchmarks, pas de mises à jour silencieuses. Tenir un manifeste des versions approuvées et des dépendances ; demander la décision sur les mises à jour. Pour Kavita, ne pas enregistrer de clé dans les scripts ou notes.
