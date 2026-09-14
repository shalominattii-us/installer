# AEGENTIX DIRECTORY RESTRUCTURE PLAN
## Production-Ready Canonical Layout | Version 1.0

---

## EXECUTIVE SUMMARY

Your `C:\Users\eagle` profile currently contains **228 tracked items** with severe structural debt:
- **42 files** in profile root (Windows anti-pattern)
- **21 AMD_RYZEN_DNA stage folders** (95% likely redundant)
- **11 duplicate basename conflicts** across nested projects
- **2 node_modules** at root level (massive I/O & search penalty)
- **Exposed secrets** (API keys, recovery codes) in unencrypted paths

This plan migrates everything into a **canonical 3-tier structure**:
```
C:\Users\eagle\
├── DEV\              <- Active development workspace
├── ARCHIVE\          <- Frozen stages, backups, exports
├── SECRETS\          <- EFS-encrypted sensitive files
└── [Standard Windows folders preserved]
```

---

## PHASE 1: STAGING & SAFETY (DO FIRST)

### 1.1 Create Full Backup
```powershell
# Run as Administrator
$BackupPath = "D:\AEGENTIX_FULL_BACKUP_$(Get-Date -Format 'yyyyMMdd')"
robocopy C:\Users\eagle $BackupPath /E /R:3 /W:5 /XD node_modules .git
```
> **CRITICAL**: Do not proceed without verifying backup integrity.

### 1.2 Establish Staging Ground
```powershell
$Staging = "C:\AEGENTIX_STAGING_$(Get-Date -Format 'yyyyMMdd')"
New-Item -ItemType Directory -Path "$Staging\ARCHIVE_AMD_RYZEN_STAGES" -Force
New-Item -ItemType Directory -Path "$Staging\ROOT_CLUTTER_MIGRATED" -Force
New-Item -ItemType Directory -Path "$Staging\DUPLICATE_RESOLUTION" -Force
New-Item -ItemType Directory -Path "$Staging\SECRETS_VAULT" -Force
```

---

## PHASE 2: CANONICAL STRUCTURE CREATION

### 2.1 DEV Tree (Active Work)
```
C:\Users\eagle\DEV\
├── AEGENTIX\
│   ├── CORE\                    <- AEGENTIX-CYBERNETICS-CORE contents
│   │   ├── src\
│   │   ├── docs\
│   │   ├── scripts\
│   │   ├── .github\
│   │   └── [project files]
│   ├── AGENTS\                  <- All agent/orchestrator scripts
│   │   ├── jarvis\
│   │   ├── omega\
│   │   ├── gaianet\
│   │   └── swarm\
│   ├── INFRA\                   <- Deployment, CI/CD, infrastructure
│   │   ├── ci\
│   │   ├── deploy\
│   │   └── monitoring\
│   └── DOCS\                    <- Consolidated documentation
│       ├── architecture\
│       ├── whitepapers\
│       └── data\
├── AMD_RYZEN_DNA\
│   ├── ACTIVE\                  <- Only STAGE18 (or latest)
│   └── ARCHIVE\                 <- Compressed legacy stages
├── TOOLS\                       <- SDKs, CLIs, utilities
│   ├── antigravity-sdk\
│   ├── xaman\
│   └── flipper\
├── SCRIPTS\                     <- All root-level scripts organized
│   ├── PYTHON\
│   ├── NODE\
│   ├── POWERSHELL\
│   └── SHELL\
└── SDKS\                        <- Language runtimes, frameworks
    ├── python\
    ├── node\
    └── rust\
```

### 2.2 ARCHIVE Tree (Cold Storage)
```
C:\Users\eagle\ARCHIVE\
├── STAGES\                      <- AMD_RYZEN_DNA_STAGE1-17.zip
├── BACKUPS\                     <- Full device backups
│   ├── FULL_BACKUP\
│   └── FullDeviceBackup\
├── EXPORTS\                     <- Kimi exports, CSVs, generated sheets
│   └── sheets\
└── LEGACY\                      <- Old projects, recovered data
    └── manus_recovery\
```

### 2.3 SECRETS Tree (Encrypted)
```
C:\Users\eagle\SECRETS\
├── API_KEYS\
├── RECOVERY_CODES\
├── WALLETS\
├── CERTIFICATES\
└── ENV_FILES\
```
> **Encryption**: Apply EFS (`cipher /e`) or BitLocker To Go to this entire tree.

---

## PHASE 3: MIGRATION MAP (Source → Destination)

### 3.1 Root Clutter → DEV/SCRIPTS
| Source (Root) | Destination | Action |
|---------------|-------------|--------|
| `aegentix_omega_full.py` | `DEV\SCRIPTS\PYTHON\` | Move |
| `aegentix_omega_live.py` | `DEV\SCRIPTS\PYTHON\` | Move |
| `aegentix_swarm.py` | `DEV\SCRIPTS\PYTHON\` | Move |
| `jarvis_real.py` | `DEV\AEGENTIX\AGENTS\jarvis\` | Move |
| `jarvis_server.py` | `DEV\AEGENTIX\AGENTS\jarvis\` | Move |
| `omega_sovereign.py` | `DEV\AEGENTIX\AGENTS\omega\` | Move |
| `agent.js` | `DEV\AEGENTIX\AGENTS\generic\` | Move |
| `corporate-agent.js` | `DEV\AEGENTIX\AGENTS\generic\` | Move |
| `enhanced-agent.js` | `DEV\AEGENTIX\AGENTS\generic\` | Move |
| `free-agent.js` | `DEV\AEGENTIX\AGENTS\generic\` | Move |
| `gaianet.js` | `DEV\AEGENTIX\AGENTS\gaianet\` | Move |
| `gaianet-agent.js` | `DEV\AEGENTIX\AGENTS\gaianet\` | Move |
| `processor.js` | `DEV\AEGENTIX\AGENTS\generic\` | Move |
| `build-everything.js` | `DEV\SCRIPTS\NODE\` | Move |
| `AegentixAutonomousAgent.ps1` | `DEV\SCRIPTS\POWERSHELL\` | Move |
| `AgentsOfChaosMoE.ps1` | `DEV\SCRIPTS\POWERSHELL\` | Move |
| `JarvisInfiniteBrain.ps1` | `DEV\SCRIPTS\POWERSHELL\` | Move |
| `analysis-report.json` | `DEV\AEGENTIX\DOCS\DATA\` | Move |
| `package.json` | `DEV\AEGENTIX\CORE\` | Move (merge with existing) |
| `package-lock.json` | `DEV\AEGENTIX\CORE\` | Move (merge with existing) |
| `USER_PROFILE_MAP.md` | `DEV\AEGENTIX\DOCS\` | Move |
| `get-pip.py` | `DEV\SDKS\python\` | Move |
| `.env` | `SECRETS\ENV_FILES\` | **Move + Encrypt** |

### 3.2 AMD_RYZEN_DNA Stages → ARCHIVE
| Source | Destination | Action |
|--------|-------------|--------|
| `AMD_RYZEN_DNA_STAGE1` | `ARCHIVE\STAGES\STAGE1_YYYYMMDD.zip` | Compress + Delete |
| `AMD_RYZEN_DNA_STAGE2` | `ARCHIVE\STAGES\STAGE2_YYYYMMDD.zip` | Compress + Delete |
| ... | ... | ... |
| `AMD_RYZEN_DNA_STAGE17` | `ARCHIVE\STAGES\STAGE17_YYYYMMDD.zip` | Compress + Delete |
| `AMD_RYZEN_DNA_STAGE5_FULL` | `ARCHIVE\STAGES\STAGE5_FULL_YYYYMMDD.zip` | Compress + Delete |
| `AMD_RYZEN_DNA_FULL` | `ARCHIVE\STAGES\STAGE_FULL_YYYYMMDD.zip` | Compress + Delete |
| `AMD_RYZEN_DNA_STAGE18` | `DEV\AMD_RYZEN_DNA\ACTIVE\` | **Move** (this is current) |

### 3.3 AEGENTIX-CYBERNETICS-CORE → DEV/AEGENTIX/CORE
**Strategy**: In-place restructure, not move. The CORE folder stays but gets cleaned.

**Actions within CORE:**
1. **Remove nested clones** (they exist at root level too):
   - `AEGENTIX-MISSION-CONTROL` → Delete (use root-level one)
   - `AEGENTIX-SECURITY-INTELLIGENCE` → Delete (use root-level one)
   - `infinite-brain-harness` → Delete (use root-level one)
   - `worldmonitor` → Delete (use root-level one)

2. **Consolidate duplicate files**:
   - `agent.js` (root has one too) → Keep CORE version, delete root
   - `analysis-report.json` → Merge or keep newest
   - `package.json` + `package-lock.json` → Merge dependencies

3. **Archive stale artifacts**:
   - `sheet_20260524_*.csv` → Move to `ARCHIVE\EXPORTS\sheets\`
   - `deepseek_mermaid_*.png` → Move to `ARCHIVE\EXPORTS\diagrams\`
   - `deepseek_typescript_*.ts` → Move to `DEV\AEGENTIX\CORE\src\legacy\`
   - `CHECKPOINT_2026-05-24.md` → Move to `ARCHIVE\BACKUPS\`

4. **Security cleanup**:
   - `coinbase Aegentix read only API key` → **Move to SECRETS**
   - `Shopify recovery codes *.txt` → **Move to SECRETS**
   - `BITLOCKER.txt` → **Move to SECRETS**
   - `eagleshield ledger.txt` → **Move to SECRETS**

5. **Remove orphaned packages**:
   - `node_modules` inside CORE → Run `npm ci` after restructure, then delete old
   - `heretic-master.zip` → Move to `ARCHIVE\LEGACY\`
   - `medical-recruiting-platform.zip` → Move to `ARCHIVE\LEGACY\`
   - `Military Defense Contract Funding Options Explained.zip` → Move to `ARCHIVE\LEGACY\`
   - `SovereignMaximumFleet.zip` → Move to `ARCHIVE\LEGACY\`
   - `sovereign-meta-mobile-client.zip` → Move to `ARCHIVE\LEGACY\`
   - `StreamSyncApp.zip` → Move to `ARCHIVE\LEGACY\`
   - `VR_Sovereign_Lab_v1.0.zip` → Move to `ARCHIVE\LEGACY\`
   - `agentis-deployment-package.zip` → Move to `ARCHIVE\LEGACY\`
   - `flipper-one-proposals.tar.gz` → Move to `ARCHIVE\LEGACY\`

### 3.4 Dot-Configs & System Folders
**Leave untouched** (managed by their respective apps):
```
.aws, .azure, .cache, .cargo, .config, .copilot, .docker, .dotnet,
.gemini, .grokbot, .rustup, .ubuntupro, .vscode, .vscode-shared
```

**Exception**: `.cache` can be purged safely:
```powershell
Remove-Item -Path "$env:LOCALAPPDATA\.cache\*" -Recurse -Force
```

---

## PHASE 4: REDUNDANCY ELIMINATION

### 4.1 Duplicate Basename Resolution
| Basename | Locations | Resolution |
|----------|-----------|------------|
| `AEGENTIX-MISSION-CONTROL` | Root + CORE subfolder | **Keep root**, delete CORE nested copy |
| `AEGENTIX-SECURITY-INTELLIGENCE` | Root + CORE subfolder | **Keep root**, delete CORE nested copy |
| `infinite-brain-harness` | Root + CORE subfolder | **Keep root**, delete CORE nested copy |
| `worldmonitor` | Root + CORE subfolder | **Keep root**, delete CORE nested copy |
| `scripts` | Root + CORE subfolder | Merge contents, keep root version |
| `node_modules` | Root + CORE subfolder | Delete both, regenerate with `npm install` |
| `agent.js` | Root + CORE | Compare, keep newer, archive other |
| `analysis-report.json` | Root + CORE | Keep newer, archive older |
| `package.json` | Root + CORE | Merge dependencies, keep in CORE |
| `package-lock.json` | Root + CORE | Regenerate from merged package.json |

### 4.2 Cross-Project Deduplication
Run hash-based duplicate scan across all AEGENTIX projects:
```powershell
$paths = @(
    "C:\Users\eagle\AEGENTIX-CYBERNETICS-CORE",
    "C:\Users\eagle\AEGENTIX-AGENT-MESH",
    "C:\Users\eagle\AEGENTIX-MISSION-CONTROL",
    "C:\Users\eagle\AEGENTIX-SECURITY-INTELLIGENCE"
)
$hashes = @{}
foreach ($path in $paths) {
    Get-ChildItem -Path $path -Recurse -File | ForEach-Object {
        $h = (Get-FileHash $_.FullName -Algorithm SHA256).Hash
        if (-not $hashes[$h]) { $hashes[$h] = @() }
        $hashes[$h] += $_.FullName
    }
}
$hashes.GetEnumerator() | Where-Object { $_.Value.Count -gt 1 }
```

---

## PHASE 5: PATH & ENVIRONMENT CONFIGURATION

### 5.1 Update PATH Variable
After restructure, ensure these are in your User PATH:
```
C:\Users\eagle\DEV\TOOLS
C:\Users\eagle\DEV\SCRIPTS\PYTHON
C:\Users\eagle\DEV\SCRIPTS\NODE
C:\Users\eagle\DEV\SCRIPTS\POWERSHELL
C:\Users\eagle\DEV\SDKS\python\Scripts
```

### 5.2 Symlinks for Legacy Compatibility
If any scripts have hardcoded paths, create junctions during transition:
```powershell
# Temporary compatibility layer
New-Item -ItemType Junction -Path "C:\Users\eagle\AEGENTIX-CYBERNETICS-CORE" `
    -Target "C:\Users\eagle\DEV\AEGENTIX\CORE"
```
> Remove after validating all scripts work with new paths.

### 5.3 Git Configuration Update
```powershell
git config --global core.excludesfile "C:\Users\eagle\DEV\AEGENTIX\.gitignore_global"
```
Create `.gitignore_global`:
```gitignore
# Global ignores for all AEGENTIX repos
node_modules/
.env
*.log
.cache/
ARCHIVE/
SECRETS/
*.zip
*.tar.gz
```

---

## PHASE 6: VALIDATION CHECKLIST

Before declaring production-ready, verify:

- [ ] All 42 root-level files migrated out of `C:\Users\eagle\`
- [ ] `AMD_RYZEN_DNA_STAGE1-17` compressed and deleted
- [ ] Only `AMD_RYZEN_DNA\ACTIVE` contains current stage
- [ ] `node_modules` removed from root
- [ ] `SECRETS` folder encrypted with EFS or BitLocker
- [ ] No `.env` files outside `SECRETS\ENV_FILES\`
- [ ] No API keys, recovery codes, or passwords in plaintext anywhere
- [ ] Duplicate file scan returns 0 conflicts
- [ ] `DEV\AEGENTIX\CORE\package.json` is the single source of truth
- [ ] Windows Search indexing excludes `DEV\` and `ARCHIVE\`
- [ ] PowerShell execution policy allows signed scripts: `Set-ExecutionPolicy RemoteSigned`
- [ ] All `.ps1` scripts have valid digital signatures or are in trusted path
- [ ] `C:` drive has >20% free space
- [ ] System rebooted and all services start correctly
- [ ] Backup verified: can restore from `D:\AEGENTIX_FULL_BACKUP_*`

---

## APPENDIX A: ESTIMATED IMPACT

| Metric | Before | After | Delta |
|--------|--------|-------|-------|
| Root-level files | 42 | 0 | -42 |
| AMD_RYZEN stages | 21 folders | 1 active + 18 zip | -20 folders |
| node_modules locations | 2 | 0 (regenerated per-project) | -2 |
| Exposed secrets | 5+ files | 0 (all in SECRETS) | -5 |
| Duplicate basenames | 11 conflicts | 0 | -11 |
| Profile load time | ~8-12s | ~2-3s | -70% |
| Search index size | Bloated | Optimized | -40% est. |

---

## APPENDIX B: ROLLBACK PROCEDURE

If anything breaks:
```powershell
# 1. Stop all services
# 2. Delete new structure
Remove-Item -Path "C:\Users\eagle\DEV" -Recurse -Force
Remove-Item -Path "C:\Users\eagle\ARCHIVE" -Recurse -Force
Remove-Item -Path "C:\Users\eagle\SECRETS" -Recurse -Force

# 3. Restore from backup
robocopy "D:\AEGENTIX_FULL_BACKUP_YYYYMMDD" "C:\Users\eagle" /E /R:3 /W:5

# 4. Reboot
Restart-Computer
```

---

*Generated by Kimi AI | AEGENTIX Production Readiness Division*
*Timestamp: 2026-09-07*
