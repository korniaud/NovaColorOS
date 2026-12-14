<#
.SYNOPSIS
    NovaColorOS / OPT-001 - Reference du firmware Nova3Color build 12699 (PC uniquement, aucune action tablette).

.DESCRIPTION
    Modes :
      Inventory  Genere system-inventory.txt (7z l images\system.img) s'il est absent. Jamais d'ecrasement.
      Create     Calcule SHA-256 (originaux, derives, outils), controle MD5/taille de l'UPX contre firmware-info.json,
                 teste le ZIP (7z t), compare les CRC du ZIP aux fichiers extraits, analyse dm-verity/FEC/signature,
                 releve versions et commits des outils. Ecrit audit\manifest-sha256.txt et audit\reference-firmware.json
                 en mode CreateNew : refus si le manifeste existe deja (aucun ecrasement, silencieux ou non).
      Backup     Copie update.upx, firmware-info.json et le manifeste vers $BackupDir (jamais d'ecrasement),
                 puis verifie l'egalite SHA-256 copie/original et passe les copies en lecture seule.
      Protect    Enregistre l'etat initial de l'attribut lecture seule (audit\protection-state.json, premier etat conserve)
                 puis passe en lecture seule les originaux (firmware, images, extracted) et le manifeste.
      Verify     Recalcule les SHA-256 des fichiers du manifeste, signale modifies/absents/non references,
                 controle la copie de sauvegarde et l'attribut lecture seule. Ecrit un rapport horodate (nouveau fichier).
                 Code retour 0 = conforme, 2 = ecart. -Quick : tailles uniquement (pas une preuve d'integrite).
      Unprotect  Retour arriere cible de l'attribut lecture seule depuis protection-state.json (option -Path pour un fichier).
      All        Inventory, Create (ignore si manifeste present), Backup, Protect, Verify.

    -DryRun : n'ecrit rien, n'execute aucun calcul lourd, affiche les actions prevues.
    Les images ne sont jamais modifiees. Aucune commande ADB. Aucun mecanisme de securite Android touche.

.EXAMPLE
    pwsh -NoProfile -File .\scripts\reference-firmware.ps1 -Mode All -DryRun
    pwsh -NoProfile -File .\scripts\reference-firmware.ps1 -Mode Verify
    pwsh -NoProfile -File .\scripts\reference-firmware.ps1 -Mode Unprotect -Path 'firmware\update.upx'
#>
[CmdletBinding()]
param(
    [ValidateSet('Inventory', 'Create', 'Backup', 'Protect', 'Verify', 'Unprotect', 'All')]
    [string]$Mode = 'Verify',
    [switch]$DryRun,
    [switch]$Quick,
    [string]$Path,
    [string]$Root = (Split-Path -Parent $PSScriptRoot),
    [string]$BackupDir = 'D:\NovaColorOS\sauvegardes\firmware\Nova3Color-12699',
    [string]$SevenZip = 'D:\7-Zip\7z.exe',
    [string]$Python = 'python'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ExpectedModel = 'Nova3Color'
$ExpectedBuild = 12699
$Audit = Join-Path $Root 'audit'
$ManifestPath = Join-Path $Audit 'manifest-sha256.txt'
$RefJsonPath = Join-Path $Audit 'reference-firmware.json'
$StatePath = Join-Path $Audit 'protection-state.json'
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$LogPath = Join-Path $Audit "logs\reference-firmware-$Mode-$Stamp.log"
$Utf8 = New-Object System.Text.UTF8Encoding($false)

# Dossiers d'originaux proteges en lecture seule ; derives et outils seulement hashes.
$OriginDirs = @('firmware', 'images', 'extracted')
$DerivedItems = @('analysis', 'system-config.zip', 'vendor-config.zip', 'vendor-inventory.txt', 'system-inventory.txt')
$ToolFiles = @(
    'sdat2img\sdat2img.py',
    'decryptBooxUpdateUpx\DeBooxUpx.py', 'decryptBooxUpdateUpx\BooxKeys.csv',
    'decryptBooxUpdateUpx\BooxKeyConvert.py', 'decryptBooxUpdateUpx\ota_jni.py',
    'decompress.py'
)
$BackupFiles = @('firmware\update.upx', 'firmware\firmware-info.json')

# ---------------------------------------------------------------- utilitaires
function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $line = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Message
    Write-Host $line
    if (-not $DryRun) {
        $dir = Split-Path -Parent $LogPath
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
        [IO.File]::AppendAllText($LogPath, $line + "`n", $Utf8)
    }
}

function Get-RelPath([string]$Full) {
    $rel = [IO.Path]::GetRelativePath($Root, $Full)
    return $rel.Replace('\', '/')
}

function Get-AbsPath([string]$Rel) { return Join-Path $Root ($Rel.Replace('/', '\')) }

function Write-NewFile {
    # Ecriture garantie sans ecrasement (FileMode.CreateNew).
    param([string]$Target, [string]$Content)
    if ($DryRun) { Write-Log "[SIMULATION] creerait $(Get-RelPath $Target)"; return }
    $dir = Split-Path -Parent $Target
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    $fs = [IO.File]::Open($Target, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
    try { $bytes = $Utf8.GetBytes($Content); $fs.Write($bytes, 0, $bytes.Length) } finally { $fs.Close() }
    Write-Log "Cree : $(Get-RelPath $Target)"
}

function Get-Sha256([string]$File) { return (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash.ToLowerInvariant() }

function Get-ReferenceFiles {
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($d in $OriginDirs) {
        Get-ChildItem -LiteralPath (Join-Path $Root $d) -Recurse -File -Force |
            ForEach-Object { $list.Add([pscustomobject]@{ File = $_; Category = 'origine' }) }
    }
    foreach ($item in $DerivedItems) {
        $p = Join-Path $Root $item
        if (Test-Path -LiteralPath $p -PathType Container) {
            Get-ChildItem -LiteralPath $p -Recurse -File -Force |
                ForEach-Object { $list.Add([pscustomobject]@{ File = $_; Category = 'derive' }) }
        } elseif (Test-Path -LiteralPath $p) {
            $list.Add([pscustomobject]@{ File = (Get-Item -LiteralPath $p -Force); Category = 'derive' })
        } else { Write-Log "Absent (non reference) : $item" 'WARN' }
    }
    foreach ($t in $ToolFiles) {
        $p = Join-Path $Root $t
        if (Test-Path -LiteralPath $p) { $list.Add([pscustomobject]@{ File = (Get-Item -LiteralPath $p -Force); Category = 'outil' }) }
        else { Write-Log "Outil absent : $t" 'WARN' }
    }
    return $list | Sort-Object { Get-RelPath $_.File.FullName }
}

function Read-Manifest {
    if (-not (Test-Path -LiteralPath $ManifestPath)) { throw "Manifeste absent : $ManifestPath. Lancer -Mode Create." }
    $entries = @()
    foreach ($line in [IO.File]::ReadAllLines($ManifestPath)) {
        if ($line -match '^([0-9a-f]{64})  (.+)$') { $entries += [pscustomobject]@{ Hash = $Matches[1]; Rel = $Matches[2] } }
        elseif ($line.Trim()) { Write-Log "Ligne de manifeste ignoree : $line" 'WARN' }
    }
    return $entries
}

function Get-ManifestHash($Manifest, [string]$Rel) {
    $m = @($Manifest | Where-Object { $_.Rel -eq $Rel })
    if ($m.Count -eq 0) { return $null }
    return $m[0].Hash
}

# ---------------------------------------------------------------- preflight
function Test-Preflight {
    Write-Log "Racine : $Root ; mode : $Mode ; simulation : $([bool]$DryRun)"
    if ($PSVersionTable.PSVersion.Major -lt 7) { throw 'PowerShell 7 requis (GetRelativePath).' }
    $info = Join-Path $Root 'firmware\firmware-info.json'
    if (-not (Test-Path -LiteralPath $info)) { throw "firmware-info.json absent : $info" }
    $j = Get-Content -LiteralPath $info -Raw | ConvertFrom-Json
    if ($j.model -ne $ExpectedModel -or [int]$j.buildNumber -ne $ExpectedBuild) {
        throw "Cible inattendue : model=$($j.model) build=$($j.buildNumber) (attendu $ExpectedModel / $ExpectedBuild)."
    }
    Write-Log "Cible confirmee : $($j.model) build $($j.buildNumber) ($($j.buildDisplayId))"
    foreach ($req in @('firmware\update.upx', 'firmware\update.zip', 'images\system.img', 'images\vendor.img', 'extracted\boot.img')) {
        if (-not (Test-Path -LiteralPath (Join-Path $Root $req))) { throw "Fichier requis absent : $req" }
    }
    if (-not (Test-Path -LiteralPath $SevenZip)) { throw "7-Zip introuvable : $SevenZip" }
    return $j
}

# ---------------------------------------------------------------- outils
function Get-GitRef([string]$Dir) {
    $p = Join-Path $Root $Dir
    if (-not (Test-Path -LiteralPath (Join-Path $p '.git'))) { return $null }
    $sub = @(git -C $p submodule status 2>$null)
    return [ordered]@{
        path       = $Dir
        remote     = (git -C $p remote get-url origin 2>$null)
        commit     = (git -C $p rev-parse HEAD)
        commitDate = (git -C $p log -1 --format=%cI)
        subject    = (git -C $p log -1 --format=%s)
        dirty      = [bool](git -C $p status --porcelain)
        submodules = $sub
    }
}

function Get-ToolRefs {
    $py = (& $Python --version 2>&1) -join ' '
    $sz = (& $SevenZip i 2>&1 | Select-String -Pattern '^7-Zip' | Select-Object -First 1).Line
    return [ordered]@{
        powershell   = $PSVersionTable.PSVersion.ToString()
        os           = [Environment]::OSVersion.VersionString
        git          = (git --version)
        sevenZip     = $sz
        python       = $py
        repositories = @((Get-GitRef 'sdat2img'), (Get-GitRef 'decryptBooxUpdateUpx'))
        scripts      = [ordered]@{
            'scripts/reference-firmware.ps1' = (Get-Sha256 $PSCommandPath)
            'scripts/verity_fec_check.py'    = (Get-Sha256 (Join-Path $PSScriptRoot 'verity_fec_check.py'))
        }
    }
}

# ---------------------------------------------------------------- modes
function Invoke-Inventory {
    $target = Join-Path $Root 'system-inventory.txt'
    if (Test-Path -LiteralPath $target) { Write-Log 'system-inventory.txt deja present : conserve (pas de regeneration).'; return }
    if ($DryRun) { Write-Log "[SIMULATION] 7z l images\system.img -> system-inventory.txt"; return }
    Push-Location $Root
    try { $out = & $SevenZip l '.\images\system.img' 2>&1 | ForEach-Object { "$_" }; $code = $LASTEXITCODE } finally { Pop-Location }
    if ($code -gt 1) { throw "7z l a echoue (code $code)." }
    if ($code -eq 1) { Write-Log '7z l : avertissement (attendu : donnees verity/FEC apres le systeme de fichiers).' 'WARN' }
    Write-NewFile $target (($out -join "`n") + "`n")
}

function Invoke-Create {
    param([object]$Info)
    if (Test-Path -LiteralPath $ManifestPath) {
        throw "Manifeste de reference deja present ($ManifestPath) : aucun ecrasement. Utiliser -Mode Verify."
    }
    if (Test-Path -LiteralPath $RefJsonPath) { throw "reference-firmware.json deja present : aucun ecrasement." }
    $files = Get-ReferenceFiles
    Write-Log "$($files.Count) fichiers a referencer."
    if ($DryRun) {
        $files | ForEach-Object { Write-Log "[SIMULATION] SHA-256 $($_.Category) $(Get-RelPath $_.File.FullName)" }
        Write-Log '[SIMULATION] MD5 UPX, 7z t update.zip, CRC ZIP/extracted, verity_fec_check.py, references outils'
        Write-NewFile $ManifestPath ''; Write-NewFile $RefJsonPath ''
        return $true
    }

    # 1. SHA-256
    $entries = @(); $i = 0
    foreach ($f in $files) {
        $i++; $rel = Get-RelPath $f.File.FullName
        Write-Progress -Activity 'SHA-256' -Status $rel -PercentComplete ($i * 100 / $files.Count)
        $entries += [ordered]@{ path = $rel; category = $f.Category; size = $f.File.Length
            lastWriteUtc = $f.File.LastWriteTimeUtc.ToString('o'); sha256 = (Get-Sha256 $f.File.FullName) }
    }
    Write-Progress -Activity 'SHA-256' -Completed
    Write-Log "SHA-256 calcules : $($entries.Count)"

    # 2. MD5 et taille de l'UPX contre la reponse API
    $upx = Join-Path $Root 'firmware\update.upx'
    $md5 = (Get-FileHash -LiteralPath $upx -Algorithm MD5).Hash.ToLowerInvariant()
    $upxSize = (Get-Item -LiteralPath $upx).Length
    $md5Check = [ordered]@{ expected = $Info.md5; actual = $md5; match = ($md5 -eq $Info.md5)
        expectedSize = [long]$Info.size; actualSize = $upxSize; sizeMatch = ($upxSize -eq [long]$Info.size) }
    Write-Log "MD5 UPX : $md5 (attendu $($Info.md5)) -> $($md5Check.match) ; taille -> $($md5Check.sizeMatch)"

    # 3. Test d'integrite du ZIP
    Push-Location $Root
    try { $tOut = & $SevenZip t '.\firmware\update.zip' 2>&1 | ForEach-Object { "$_" }; $tCode = $LASTEXITCODE } finally { Pop-Location }
    $zipOk = ($tCode -eq 0) -and ($tOut -match 'Everything is Ok')
    Write-Log "7z t update.zip : code $tCode, OK=$zipOk"

    # 4. CRC des entrees ZIP comparees aux fichiers de extracted\
    $slt = & $SevenZip l -slt (Join-Path $Root 'firmware\update.zip') 2>&1 | ForEach-Object { "$_" }
    $zipEntries = @(); $cur = $null; $started = $false
    foreach ($l in $slt) {
        if ($l -eq '----------') { $started = $true; continue }
        if (-not $started) { continue }
        if ($l -match '^Path = (.+)$') { $cur = [ordered]@{ path = $Matches[1]; crc = ''; size = 0; folder = $false }; $zipEntries += $cur }
        elseif ($cur -and $l -match '^CRC = ([0-9A-F]*)$') { $cur.crc = $Matches[1] }
        elseif ($cur -and $l -match '^Size = (\d+)$') { $cur.size = [long]$Matches[1] }
        elseif ($cur -and $l -match '^Folder = \+$') { $cur.folder = $true }
    }
    $crcResults = @()
    foreach ($e in ($zipEntries | Where-Object { -not $_.folder })) {
        $local = Join-Path $Root ('extracted\' + $e.path.Replace('/', '\'))
        if (-not (Test-Path -LiteralPath $local)) { $crcResults += [ordered]@{ path = $e.path; zipCrc = $e.crc; localCrc = $null; match = $false; note = 'absent de extracted' }; continue }
        $h = & $SevenZip h -scrcCRC32 $local 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match '^([0-9A-F]{8})\s+\d+\s+' } | Select-Object -First 1
        $lc = if ($h -match '^([0-9A-F]{8})') { $Matches[1] } else { $null }
        $crcResults += [ordered]@{ path = $e.path; zipCrc = $e.crc; localCrc = $lc; match = ($lc -eq $e.crc); note = '' }
    }
    $crcOk = -not ($crcResults | Where-Object { -not $_.match })
    Write-Log "CRC ZIP/extracted : $($crcResults.Count) entrees, toutes concordantes=$crcOk"

    # 5. dm-verity / FEC / signature (lecture seule). Cle publique extraite dans un dossier temporaire dedie.
    $tmp = Join-Path ([IO.Path]::GetTempPath()) "novacoloros-opt001-$Stamp"
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        $null = & $SevenZip e (Join-Path $Root 'images\system.img') 'verity_key' "-o$tmp" -y 2>&1
        $keyPath = Join-Path $tmp 'verity_key'
        $pyArgs = @('-I', (Join-Path $PSScriptRoot 'verity_fec_check.py'), '--boot', (Join-Path $Root 'extracted\boot.img'))
        if (Test-Path -LiteralPath $keyPath) { $pyArgs += @('--verity-key', $keyPath) } else { Write-Log 'verity_key introuvable dans system.img' 'WARN' }
        Push-Location $Root
        try {
            $pyArgs += @('images\vendor.img', 'images\system.img')
            $pyOut = & $Python @pyArgs 2>$null; $pyCode = $LASTEXITCODE
        } finally { Pop-Location }
    } finally {
        Remove-Item -LiteralPath (Join-Path $tmp 'verity_key') -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    }
    $verity = ($pyOut -join "`n") | ConvertFrom-Json
    Write-Log "verity_fec_check.py : code $pyCode (0 = tout concordant)"

    # 6. Ecriture (CreateNew)
    $manifest = ($entries | ForEach-Object { "$($_.sha256)  $($_.path)" }) -join "`n"
    $ref = [ordered]@{
        schema      = 'novacoloros-opt001/1'
        createdUtc  = (Get-Date).ToUniversalTime().ToString('o')
        target      = [ordered]@{ model = $Info.model; build = $Info.buildNumber; displayId = $Info.buildDisplayId; fingerprint = $Info.fingerprint
                                  sourceUrl = @($Info.downloadUrlList); note = 'Telechargement HTTP : integrite controlee, authenticite non etablie par le MD5.' }
        upxMd5      = $md5Check
        zipTest     = [ordered]@{ exitCode = $tCode; ok = $zipOk }
        zipCrc      = [ordered]@{ allMatch = $crcOk; entries = $crcResults }
        verity      = $verity
        verityExit  = $pyCode
        tools       = (Get-ToolRefs)
        files       = $entries
    }
    Write-NewFile $ManifestPath ($manifest + "`n")
    Write-NewFile $RefJsonPath (($ref | ConvertTo-Json -Depth 12) + "`n")
    foreach ($p in @($ManifestPath, $RefJsonPath)) { (Get-Item -LiteralPath $p).IsReadOnly = $true }
    Write-Log 'Manifeste et reference JSON passes en lecture seule.'
    if (-not ($md5Check.match -and $md5Check.sizeMatch -and $zipOk -and $crcOk -and $pyCode -eq 0)) {
        Write-Log 'Au moins un controle de reference est NON conforme : voir reference-firmware.json.' 'ERROR'
        return $false
    }
    return $true
}

function Invoke-Backup {
    $manifest = if (Test-Path -LiteralPath $ManifestPath) { Read-Manifest } else { $null }
    if (-not $manifest) { if ($DryRun) { Write-Log '[SIMULATION] manifeste requis pour la sauvegarde' 'WARN'; return $true }; throw 'Manifeste requis avant la sauvegarde.' }
    $drive = Split-Path -Qualifier $BackupDir
    $free = (Get-PSDrive -Name $drive.TrimEnd(':')).Free
    $need = (Get-Item -LiteralPath (Join-Path $Root 'firmware\update.upx')).Length + 50MB
    Write-Log "Sauvegarde vers $BackupDir ; libre $([math]::Round($free/1GB,1)) Gio ; requis $([math]::Round($need/1GB,2)) Gio"
    if ($free -lt $need) { throw 'Espace insuffisant sur le volume de sauvegarde.' }
    if (-not (Test-Path -LiteralPath $BackupDir)) {
        if ($DryRun) { Write-Log "[SIMULATION] creerait $BackupDir" } else { New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null }
    }
    $ok = $true
    foreach ($rel in ($BackupFiles + @('audit\manifest-sha256.txt'))) {
        $src = Join-Path $Root $rel
        $dst = Join-Path $BackupDir (Split-Path -Leaf $rel)
        $relKey = $rel.Replace('\', '/')
        $expected = Get-ManifestHash $manifest $relKey
        if (-not $expected) { $expected = Get-Sha256 $src }  # le manifeste ne se reference pas lui-meme
        if (Test-Path -LiteralPath $dst) {
            if ($DryRun) { Write-Log "[SIMULATION] existe deja, verifierait : $dst"; continue }
            $h = Get-Sha256 $dst
            if ($h -eq $expected) { Write-Log "Copie existante conforme : $dst" }
            else { Write-Log "Copie existante DIFFERENTE (non ecrasee) : $dst" 'ERROR'; $ok = $false }
            continue
        }
        if ($DryRun) { Write-Log "[SIMULATION] copierait $rel -> $dst"; continue }
        Copy-Item -LiteralPath $src -Destination $dst
        $h = Get-Sha256 $dst
        $hs = Get-Sha256 $src
        if ($h -eq $expected -and $hs -eq $expected) {
            (Get-Item -LiteralPath $dst).IsReadOnly = $true
            Write-Log "Copie verifiee (SHA-256 identique original/copie/manifeste) : $dst = $h"
        } else { Write-Log "ECART SHA-256 apres copie : $dst ($h / source $hs / attendu $expected)" 'ERROR'; $ok = $false }
    }
    return $ok
}

function Get-ProtectTargets {
    $t = @()
    foreach ($d in $OriginDirs) { $t += Get-ChildItem -LiteralPath (Join-Path $Root $d) -Recurse -File -Force }
    foreach ($p in @($ManifestPath, $RefJsonPath)) { if (Test-Path -LiteralPath $p) { $t += Get-Item -LiteralPath $p -Force } }
    return $t
}

function Invoke-Protect {
    $state = [ordered]@{}
    if (Test-Path -LiteralPath $StatePath) {
        $old = Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json
        foreach ($p in $old.files.PSObject.Properties) { $state[$p.Name] = [bool]$p.Value }
        Write-Log "Etat initial existant conserve ($($state.Count) entrees)."
    }
    $added = 0
    foreach ($f in Get-ProtectTargets) {
        $rel = Get-RelPath $f.FullName
        if (-not $state.Contains($rel)) { $state[$rel] = [bool]$f.IsReadOnly; $added++ }
        if (-not $f.IsReadOnly) {
            if ($DryRun) { Write-Log "[SIMULATION] lecture seule : $rel" } else { $f.IsReadOnly = $true; Write-Log "Lecture seule : $rel" }
        }
    }
    if ($added -gt 0) {
        $doc = [ordered]@{ schema = 'novacoloros-opt001-protect/1'; note = 'Valeur = attribut lecture seule AVANT la premiere protection.'
                           firstRecordedUtc = (Get-Date).ToUniversalTime().ToString('o'); files = $state }
        if ($DryRun) { Write-Log "[SIMULATION] ecrirait protection-state.json (+$added entrees)" }
        else {
            $tmpState = "$StatePath.tmp"
            [IO.File]::WriteAllText($tmpState, ($doc | ConvertTo-Json -Depth 5) + "`n", $Utf8)
            Move-Item -LiteralPath $tmpState -Destination $StatePath -Force
            Write-Log "protection-state.json : +$added entrees"
        }
    }
    return $true
}

function Invoke-Unprotect {
    if (-not (Test-Path -LiteralPath $StatePath)) { throw 'protection-state.json absent : rien a restaurer.' }
    $old = Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json
    $filter = if ($Path) { $Path.Replace('\', '/') } else { $null }
    $n = 0
    foreach ($p in $old.files.PSObject.Properties) {
        if ($filter -and $p.Name -ne $filter) { continue }
        $full = Get-AbsPath $p.Name
        if (-not (Test-Path -LiteralPath $full)) { Write-Log "Absent : $($p.Name)" 'WARN'; continue }
        $f = Get-Item -LiteralPath $full -Force
        if ($f.IsReadOnly -ne [bool]$p.Value) {
            if ($DryRun) { Write-Log "[SIMULATION] restaurerait lecture seule=$($p.Value) : $($p.Name)" }
            else { $f.IsReadOnly = [bool]$p.Value; Write-Log "Restaure lecture seule=$($p.Value) : $($p.Name)" }
            $n++
        }
    }
    if ($filter -and $n -eq 0) { Write-Log "Aucune modification pour $filter (absent de l'etat ou deja a l'etat initial)." 'WARN' }
    Write-Log "Attributs restaures : $n (protection-state.json conserve)."
    return $true
}

function Invoke-Verify {
    if ($DryRun -and -not (Test-Path -LiteralPath $ManifestPath)) { Write-Log '[SIMULATION] verifierait le manifeste (absent a ce stade)'; return $true }
    $manifest = Read-Manifest
    $ref = if (Test-Path -LiteralPath $RefJsonPath) { Get-Content -LiteralPath $RefJsonPath -Raw | ConvertFrom-Json } else { $null }
    $sizes = @{}
    if ($ref) { foreach ($f in $ref.files) { $sizes[$f.path] = [long]$f.size } }
    if ($DryRun) { Write-Log "[SIMULATION] verifierait $($manifest.Count) entrees (Quick=$([bool]$Quick))"; return $true }
    $changed = @(); $missing = @(); $okCount = 0; $i = 0
    foreach ($e in $manifest) {
        $i++
        $full = Get-AbsPath $e.Rel
        Write-Progress -Activity 'Verification' -Status $e.Rel -PercentComplete ($i * 100 / $manifest.Count)
        if (-not (Test-Path -LiteralPath $full)) { $missing += $e.Rel; continue }
        if ($Quick) {
            if ($sizes.ContainsKey($e.Rel) -and (Get-Item -LiteralPath $full -Force).Length -ne $sizes[$e.Rel]) { $changed += $e.Rel } else { $okCount++ }
        } elseif ((Get-Sha256 $full) -ne $e.Hash) { $changed += $e.Rel } else { $okCount++ }
    }
    Write-Progress -Activity 'Verification' -Completed
    # Fichiers d'origine non references (ajouts posterieurs)
    $known = @{}; $manifest | ForEach-Object { $known[$_.Rel] = $true }
    $extra = @()
    foreach ($d in $OriginDirs) {
        Get-ChildItem -LiteralPath (Join-Path $Root $d) -Recurse -File -Force | ForEach-Object {
            $r = Get-RelPath $_.FullName; if (-not $known.ContainsKey($r)) { $extra += $r } }
    }
    # Attribut lecture seule
    $notRo = @(Get-ProtectTargets | Where-Object { -not $_.IsReadOnly } | ForEach-Object { Get-RelPath $_.FullName })
    # Sauvegarde D:
    $backup = @()
    foreach ($rel in $BackupFiles) {
        $dst = Join-Path $BackupDir (Split-Path -Leaf $rel)
        $exp = Get-ManifestHash $manifest $rel.Replace('\', '/')
        if (-not (Test-Path -LiteralPath $dst)) { $backup += [ordered]@{ file = $dst; status = 'absente' }; continue }
        if ($Quick) { $backup += [ordered]@{ file = $dst; status = 'presente (non hachee, -Quick)' }; continue }
        $backup += [ordered]@{ file = $dst; status = $(if ((Get-Sha256 $dst) -eq $exp) { 'conforme' } else { 'DIFFERENTE' }) }
    }
    $conform = ($changed.Count -eq 0) -and ($missing.Count -eq 0) -and -not ($backup | Where-Object { $_.status -ne 'conforme' -and -not $Quick })
    $result = [ordered]@{ schema = 'novacoloros-opt001-verify/1'; dateUtc = (Get-Date).ToUniversalTime().ToString('o')
        quick = [bool]$Quick; manifestSha256 = (Get-Sha256 $ManifestPath); entries = $manifest.Count; ok = $okCount
        changed = $changed; missing = $missing; unreferencedOrigin = $extra; notReadOnly = $notRo; backup = $backup; conform = $conform }
    Write-NewFile (Join-Path $Audit "verifications\verify-$Stamp.json") (($result | ConvertTo-Json -Depth 5) + "`n")
    Write-Log ("Verification : {0}/{1} conformes, modifies={2}, absents={3}, non references={4}, non lecture seule={5}, sauvegarde={6}" -f `
        $okCount, $manifest.Count, $changed.Count, $missing.Count, $extra.Count, $notRo.Count, (($backup | ForEach-Object { $_.status }) -join '/'))
    foreach ($c in $changed) { Write-Log "MODIFIE : $c" 'ERROR' }
    foreach ($m in $missing) { Write-Log "ABSENT : $m" 'ERROR' }
    foreach ($x in $extra) { Write-Log "Non reference : $x" 'WARN' }
    foreach ($r in $notRo) { Write-Log "Pas en lecture seule : $r" 'WARN' }
    return $conform
}

# ---------------------------------------------------------------- execution
$global:LASTEXITCODE = 0
$success = $true
try {
    $info = Test-Preflight
    switch ($Mode) {
        'Inventory' { Invoke-Inventory }
        'Create'    { $success = Invoke-Create -Info $info }
        'Backup'    { $success = Invoke-Backup }
        'Protect'   { $success = Invoke-Protect }
        'Unprotect' { $success = Invoke-Unprotect }
        'Verify'    { $success = Invoke-Verify }
        'All' {
            Invoke-Inventory
            if (Test-Path -LiteralPath $ManifestPath) { Write-Log 'Manifeste present : etape Create ignoree (aucun ecrasement).' }
            else { $success = (Invoke-Create -Info $info) -and $success }
            $success = (Invoke-Backup) -and $success
            $success = (Invoke-Protect) -and $success
            $success = (Invoke-Verify) -and $success
        }
    }
} catch {
    Write-Log $_.Exception.Message 'ERROR'
    exit 1
}
if ($success) { Write-Log 'Termine : conforme.'; exit 0 } else { Write-Log 'Termine : ECART detecte.' 'ERROR'; exit 2 }
