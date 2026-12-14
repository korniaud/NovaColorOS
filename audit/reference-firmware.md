# OPT-001 — Référence du firmware Nova3Color build 12699

Date : 14/12/2026. Exécution : PC Windows uniquement (`C:\NovaColorOS`). **Aucune commande n'a été envoyée à la tablette.** Les images n'ont pas été modifiées. Aucun mécanisme de sécurité Android n'a été désactivé.

Données machine complètes : `audit/reference-firmware.json`. Empreintes : `audit/manifest-sha256.txt`, au format `sha256sum` (68 fichiers). Script : `scripts/reference-firmware.ps1`. Analyse verity/FEC : `scripts/verity_fec_check.py`.

| Élément de référence | SHA-256 |
|---|---|
| `audit/manifest-sha256.txt` | `ff624196c8b315f0b5d279c7f99e545e0abff45b16e04cb217d5e5183cfa99ea` |
| `audit/reference-firmware.json` | `4cf7d1ddd4a205bce07a1c30d7f057cb3ef075fba8993a7cfebaf910fb35a02a` |

## 1. Cible

| Champ | Valeur |
|---|---|
| Modèle / build | Nova3Color / 12699 (`2023-12-12_22-11_3.5_4687b1901`) |
| Fingerprint | `ONYX/Nova3Color/Nova3Color:10/2023-12-12_22-11_3.5_4687b1901/12699:user/dev-keys` |
| Patch de sécurité (metadata OTA) | 2023-02-01 ; SDK 29 ; `ota-type=BLOCK` |
| Source | `http://firmware-us.boox.com/7b767b147c4939fc5b32cb7571ea0a92/update.upx` (HTTP, réponse API BOOX) |

## 2. Fichiers de référence principaux

| Fichier | Taille (octets) | SHA-256 |
|---|---|---|
| `firmware/update.upx` | 1 705 824 454 | `dcbe6305160a205c474ce3373a1343a51813ce8aad2ca7ace5663cad39fd3081` |
| `firmware/update.zip` | 1 705 824 454 | `7d2c18015e4f8729296a8aed45a3a7ae626c6d6adc8e103660a864f6e240d97b` |
| `firmware/firmware-info.json` | 9 908 | `f82c886a8d3fbdd7e9abecd877e19ef138fdc4e035106f96a50a357aeb76afe8` |
| `images/system.img` | 3 221 225 472 | `8f8ebee2658ef3a7ac6269ee34163b0475e332cc7b41075d453b13871a343248` |
| `images/vendor.img` | 838 860 800 | `87482f11017d32b84833489aa887f96941b96008abfd9c1829004ddd126eb7d2` |
| `extracted/boot.img` | 13 276 456 | `6d7da1d0daa61a37662bb3df472ca9cf717af461dba6e81f0a308b339832728d` |
| `extracted/persist.img` | 33 554 432 | `6f2c41f20b6cfc3dc3515e7eccf8406706850f1c22f8af54200ddae9d3e016f4` |

Le manifeste couvre trois catégories :
- **origine** : `firmware/`, `images/`, `extracted/`, au total 26 fichiers protégés en lecture seule.
- **dérivé** : `analysis/`, les deux archives de configuration et les deux inventaires.
- **outil** : scripts de sdat2img et de decryptBooxUpdateUpx, plus `decompress.py`.

`system-inventory.txt` a été généré (`7z l`) : 4226 fichiers et 431 dossiers, ce qui concorde avec l'historique. 7-Zip émet 1 avertissement, expliqué par les données verity/FEC situées après le système de fichiers (§3).

## 3. Contrôles réalisés et résultats

| # | Contrôle | Résultat |
|---|---|---|
| C1 | MD5 de l'UPX comparé à l'API (`7b767b147c4939fc5b32cb7571ea0a92`) | **concordant** |
| C2 | Taille de l'UPX comparée à l'API (1 705 824 454) | **concordante** |
| C3 | `7z t firmware/update.zip` | code 0, « Everything is Ok » |
| C4 | CRC32 des 17 entrées du ZIP comparés aux fichiers de `extracted/` | **17/17 concordants** (boot, persist, abl, xbl, rpm, pmic, .br, transfer lists, META-INF) |
| C5 | En-têtes FEC principal et de secours (`0xFECFECFE`, v0, roots=2) | valides et identiques sur les deux images |
| C6 | SHA-256 des données FEC comparé à l'empreinte de l'en-tête | **concordant** (system et vendor) |
| C7 | Disposition ext4 + arbre + 32 Kio de métadonnées = `inp_size` ; `inp_size` + FEC + 4096 = taille image | **exact** (system et vendor) |
| C8 | Métadonnées verity (`0xB001B001`) ; nombre de blocs de la table = taille ext4 | présentes et concordantes |
| C9 | Recalcul complet de l'arbre dm-verity (SHA-256 salé) comparé au hash racine de la table | **identique** (system et vendor) |
| C10 | Arbre stocké dans l'image comparé à l'arbre recalculé | **identique octet pour octet** |
| C11 | Signature RSA-2048 PKCS#1 v1.5 / SHA-256 des tables verity, vérifiée avec `/verity_key` extraite de `system.img` (524 octets, e=65537, SHA-256 `5b5790b5…d3d`) | **valide** (system et vendor) |
| C12 | Copie de l'UPX sur `D:\NovaColorOS\sauvegardes\firmware\Nova3Color-12699\` | SHA-256 **identique** pour l'original, la copie et le manifeste (aussi pour firmware-info.json et une copie du manifeste) ; copies en lecture seule |
| C13 | Vérification complète (`-Mode Verify`) après protection | 68/68 conformes ; aucun fichier modifié, absent ou non référencé ; 26/26 en lecture seule ; sauvegarde conforme |

| Image | ext4 (octets) | Arbre (octets, niveaux en blocs) | FEC (octets) | Hash racine dm-verity |
|---|---|---|---|---|
| system | 3 170 938 880 | 24 977 408 (6049/48/1) | 25 272 320 | `b8548c94125ec6d4a082597f1e9dd73ff41f65ac0e995d4ff47b6a3370e83c4f` |
| vendor | 825 729 024 | 6 508 544 (1575/13/1) | 6 586 368 | `2eb13b0e2a4be6a8dd6d8ea2b3a320f4535e801a6d0f93c057da3990ebcdac8a` |

**Constats complémentaires (analyse statique) :**
- `boot.img` : en-tête `ANDROID!` v0, ramdisk de taille 0, sans pied de page AVB.
- `fstab.qcom` monte `system` sur `/` avec `wait,verify`.

Ces deux points indiquent un appareil **system-as-root avec dm-verity Android « verify » (pré-AVB)**, sans AVB 2.0.

La queue des images, d'abord qualifiée d'« hypothèse forte », est maintenant identifiée par calcul : arbre dm-verity, métadonnées signées et code correcteur FEC. **Toute modification de `system` ou `vendor` change le hash racine et invalide la signature** : la tablette refuserait ou corromprait les lectures si verity est appliquée. Ce point est capital pour OPT-019 et OPT-028.

## 4. Intégrité, authenticité, capacité de restauration

Ces trois notions sont distinctes. Seule la première est établie ici.

**Intégrité : établie localement.**
- Le fichier téléchargé correspond au MD5 et à la taille annoncés par l'API.
- Le ZIP est sain (C3).
- Les fichiers extraits sont identiques au ZIP (C4).
- Les images reconstruites sont bit à bit celles que dm-verity attend (C9, C10).
- Le manifeste SHA-256 permet désormais de détecter toute modification ultérieure (C13).
- La copie sur D: est identique (C12).

**Authenticité : partielle, non établie.**
- MD5 et téléchargement HTTP : un MD5 provenant du même canal non chiffré ne prouve pas l'origine BOOX.
- C11 prouve que les tables system et vendor ont été signées par le détenteur de la clé privée correspondant à `/verity_key`. Cette clé est contenue dans l'image elle-même : la chaîne est cohérente, mais non ancrée dans une clé de confiance externe.
- Non vérifié à ce stade :
  - la signature globale du paquet OTA (`META-INF/com/android/otacert`) ;
  - la vérification de `boot.img` par le bootloader ;
  - la clé effectivement présente sur la tablette ;
  - le fait que `/verity_key` soit ou non une clé de test AOSP publique (le fingerprint indique `dev-keys`).

Pistes proposées :
- OPT-002 : comparer en lecture seule le SHA-256 de `/verity_key` de la tablette et l'empreinte de build.
- Option à décider : comparer avec la clé de test AOSP publique. Cela demande de télécharger un fichier public de `android.googlesource.com`.

**Capacité de restauration : NON démontrée.**
- L'UPX est un paquet de mise à jour, **pas une sauvegarde de la tablette**. Il ne contient ni les données utilisateur, ni les réglages, ni KOReader et ses progressions, ni les notes.
- Il ne contient pas non plus les partitions propres à l'appareil, comme la calibration, modem/EFS ou l'état du bootloader.
- Il écrit `persist`, `xbl`, `abl`, `rpm` et `pmic` : sa réinstallation reste interdite sans étude (OPT-005).
- Aucune procédure de restauration n'a été testée.

## 5. Reproductibilité (outils)

| Outil | Référence |
|---|---|
| PowerShell | 7.7.1 ; Windows NT 10.0.26300.0 |
| Git | 2.56.0.windows.4 |
| 7-Zip | 26.06 (x64), 2026-11-06 |
| Python | 3.15.2 (exécuté avec `-I`, bibliothèque standard uniquement) |
| sdat2img | https://github.com/xpirt/sdat2img.git @ `0eec6c264645ad610169b3c807175c437e1f3aa4` (2025-12-26), propre |
| decryptBooxUpdateUpx | https://github.com/Hagb/decryptBooxUpdateUpx.git @ `8f092ad8908146360dec0a4385c29b98174acf5d` (2026-12-09), propre ; sous-module ExAndroidNativeEmu `0915507b…` **non initialisé** |
| scripts/reference-firmware.ps1 | SHA-256 au moment de la création : `9c5da6cdf624575676f230d7981a5ac08d4fa3b1478a47b1b49ef0b03fb2a0a0` |
| scripts/verity_fec_check.py | `32425ca80dd57916af105ba9ca0651184ac5a94b4c113f17d9ed6ed568e72a85` |

Limite : on ne sait pas quelle version exacte de decryptBooxUpdateUpx a produit `update.zip` à l'origine. Le commit relevé est celui présent ce jour, sans modification locale.

## 6. Tests du script

| Test | Résultat |
|---|---|
| `-Mode All -DryRun` | aucune écriture (ni `audit\`, ni D:, ni attribut), code 0 |
| Re-création du manifeste existant (`-Mode Create`) | refus explicite, code 1, empreinte du manifeste inchangée |
| `-Mode Verify -Quick` (tailles uniquement) | 68/68, code 0 |
| Écriture directe sur `images/vendor.img` | refusée (UnauthorizedAccessException) |
| Jeu factice (dossier temporaire) : modification d'une image et ajout d'un fichier | `MODIFIE` et « Non référencé » signalés, code 2 |
| Jeu factice : copie de sauvegarde altérée | « DIFFÉRENTE (non écrasée) », code 2 |
| Jeu factice : `Unprotect -Path images/system.img` | seul ce fichier est restauré ; les autres restent en lecture seule |
| Jeu factice : `Unprotect` complet | originaux restaurés ; le manifeste et le JSON restent volontairement en lecture seule (voir §7) |

## 7. Vérification ultérieure et retour arrière ciblé

Vérifier que rien n'a changé (originaux, outils, dérivés et copie D:) :

```powershell
pwsh -NoProfile -File .\scripts\reference-firmware.ps1 -Mode Verify
```

- Code 0 : conforme ; 2 : écart. Un nouveau rapport est écrit dans `audit/verifications/`.
- `-Quick` compare seulement les tailles : ce n'est pas une preuve d'intégrité.
- Compatibilité Linux : `sha256sum -c audit/manifest-sha256.txt` depuis la racine.

Retour arrière ciblé (n'efface jamais `audit\` ni `scripts\` en entier) :

| Pour annuler… | Commande |
|---|---|
| Lecture seule d'un original | `pwsh -NoProfile -File .\scripts\reference-firmware.ps1 -Mode Unprotect -Path 'firmware/update.upx'` |
| Lecture seule de tous les originaux | `pwsh -NoProfile -File .\scripts\reference-firmware.ps1 -Mode Unprotect` (`protection-state.json` conservé) |
| Lecture seule du manifeste (seulement pour une nouvelle référence décidée) | `(Get-Item .\audit\manifest-sha256.txt).IsReadOnly = $false` |
| Copie sur D: | `Get-ChildItem 'D:\NovaColorOS\sauvegardes\firmware\Nova3Color-12699' -File \| ForEach-Object { $_.IsReadOnly = $false }`, puis `Remove-Item` de chaque fichier nommé |
| Inventaire généré | `Remove-Item .\system-inventory.txt` |
| Rapports de vérification ou journaux | `Remove-Item` du fichier daté concerné dans `audit\verifications\` ou `audit\logs\` |
| Git local | `.git` supprimable seul (`Remove-Item .\.git -Recurse -Force`) ; aucun remote, aucun fichier de travail affecté |

Une nouvelle référence (par exemple pour un autre build) ne remplace jamais l'existante. Il faut une décision explicite, puis un nouveau dossier ou un nouveau nom de manifeste.
