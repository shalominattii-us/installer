# AEGENTIX MACHINE — PRODUCTION READINESS CHECKLIST
## Complete C: Drive Optimization & Hardening Protocol

---

## TIER 0: PRE-FLIGHT (MANDATORY)

| # | Task | Status | Notes |
|---|------|--------|-------|
| 0.1 | Full disk image backup created | ☐ | Use Macrium Reflect or Veeam |
| 0.2 | Backup verified (test restore of 3+ files) | ☐ | Don't skip this |
| 0.3 | Power connected (laptop) | ☐ | Prevent sleep during long ops |
| 0.4 | Administrator PowerShell open | ☐ | Run as Admin |
| 0.5 | `AEGENTIX_PRODUCTION_PREP.ps1` reviewed | ☐ | Read before executing |
| 0.6 | External drive or cloud sync ready for archives | ☐ | For AMD_RYZEN stage zips |

---

## TIER 1: SYSTEM HEALTH & CLEANUP

### 1.1 Disk Space Reclamation
| # | Task | Command / Action | Target |
|---|------|------------------|--------|
| 1.1.1 | Empty Recycle Bin | `Clear-RecycleBin -Force` | 100% emptied |
| 1.1.2 | Purge TEMP directories | Delete `%TEMP%`, `%LOCALAPPDATA%\Temp`, `C:\Windows\Temp` | All files removed |
| 1.1.3 | Run Disk Cleanup | `cleanmgr /sageset:1` then `cleanmgr /sagerun:1` | System + user files |
| 1.1.4 | Windows Update cleanup | `dism /Online /Cleanup-Image /StartComponentCleanup /ResetBase` | Reclaim GBs |
| 1.1.5 | Remove old Windows installs | `dism /Online /Cleanup-Image /AnalyzeComponentStore` | If >7 days old |
| 1.1.6 | Delete hibernation file | `powercfg /hibernate off` | Reclaim RAM-size GB |
| 1.1.7 | Clear browser caches | Chrome, Edge, Firefox | Hundreds of MB |
| 1.1.8 | Clear thumbnail cache | `del /f /s /q /a %LocalAppData%\Microsoft\Windows\Explorer\thumbcache_*.db` | Rebuild on next boot |
| 1.1.9 | Clear crash dumps | `Remove-Item "$env:LOCALAPPDATA\CrashDumps\*" -Recurse` | Debug files |
| 1.1.10 | Clear .NET assembly cache | `ngen update /force` then check `%WINDIR%\Microsoft.NET\Framework*\Temporary ASP.NET Files` | Orphaned assemblies |

**Target Result**: `C:` drive ≥ 20% free space (ideally ≥ 25%)

### 1.2 File System Integrity
| # | Task | Command | Pass Criteria |
|---|------|---------|---------------|
| 1.2.1 | Check disk for errors | `chkdsk C: /scan` (online) or `/f` (offline) | No bad sectors |
| 1.2.2 | SFC system scan | `sfc /scannow` | "Windows Resource Protection did not find any integrity violations" |
| 1.2.3 | DISM health check | `dism /Online /Cleanup-Image /CheckHealth` | "No component store corruption detected" |
| 1.2.4 | DISM repair (if needed) | `dism /Online /Cleanup-Image /RestoreHealth` | Repair successful |
| 1.2.5 | Defrag/Optimize (HDD only) | `defrag C: /O` | 0% fragmented |
| 1.2.6 | TRIM check (SSD) | `fsutil behavior query DisableDeleteNotify` | Should return 0 |

---

## TIER 2: PERFORMANCE OPTIMIZATION

### 2.1 Startup & Services
| # | Task | Action |
|---|------|--------|
| 2.1.1 | Audit startup programs | `msconfig` → Startup tab, or Task Manager → Startup | Disable non-essential |
| 2.1.2 | Disable telemetry services | Stop & disable: DiagTrack, dmwappushservice | Reduce background CPU |
| 2.1.3 | Disable Xbox services | XblAuthManager, XblGameSave, XboxNetApiSvc | Unless gaming |
| 2.1.4 | Disable print spooler (if no printer) | `Stop-Service Spooler; Set-Service Spooler -StartupType Disabled` | Security + perf |
| 2.1.5 | Disable Fax service | `Set-Service Fax -StartupType Disabled` | Legacy bloat |
| 2.1.6 | Set Windows Search to manual (optional) | `Set-Service WSearch -StartupType Manual` | If you don't use search |
| 2.1.7 | Disable Superfetch/SysMain on SSD | `Set-Service SysMain -StartupType Disabled` | Not needed on SSD |

### 2.2 Visual & System Settings
| # | Task | Setting |
|---|------|---------|
| 2.2.1 | Visual effects → Best Performance | System Properties → Advanced → Performance Settings → Adjust for best performance |
| 2.2.2 | Power plan → High Performance | `powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c` |
| 2.2.3 | Disable transparency | Settings → Personalization → Colors → Transparency effects OFF |
| 2.2.4 | Disable animations | Settings → Accessibility → Visual effects → Animation effects OFF |
| 2.2.5 | Disable startup delay | Registry: `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize` → `StartupDelayInMSec = 0` |
| 2.2.6 | Increase IRP stack size | Registry: `HKLM\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters` → `IRPStackSize = 32` (DWORD) |

### 2.3 Memory Optimization
| # | Task | Action |
|---|------|--------|
| 2.3.1 | Set virtual memory manually | System Properties → Advanced → Virtual Memory → Custom size: Initial = RAM x 1.5, Max = RAM x 3 |
| 2.3.2 | Disable memory compression (if >16GB RAM) | `Disable-MMAgent -MemoryCompression` |
| 2.3.3 | Clear standby memory | Use RAMMap or `EmptyStandbyList.exe workingsets` |
| 2.3.4 | Disable page file on secondary drives | Keep only on C: (fastest drive) |

---

## TIER 3: DIRECTORY RESTRUCTURE (AEGENTIX WORKSPACE)

### 3.1 Root Clutter Elimination
| # | Task | Verification |
|---|------|--------------|
| 3.1.1 | 0 `.py` files in `C:\Users\eagle\` | `Get-ChildItem "$env:USERPROFILE\*.py"` returns nothing |
| 3.1.2 | 0 `.js` files in root | `Get-ChildItem "$env:USERPROFILE\*.js"` returns nothing |
| 3.1.3 | 0 `.ps1` files in root | `Get-ChildItem "$env:USERPROFILE\*.ps1"` returns nothing |
| 3.1.4 | 0 `.json` files in root (except system) | Manual check |
| 3.1.5 | 0 `.md` files in root | `Get-ChildItem "$env:USERPROFILE\*.md"` returns nothing |
| 3.1.6 | `node_modules` removed from root | `Test-Path "$env:USERPROFILE\node_modules"` = False |

### 3.2 AMD_RYZEN_DNA Consolidation
| # | Task | Verification |
|---|------|--------------|
| 3.2.1 | STAGE1 through STAGE17 compressed | `ARCHIVE\STAGES\` contains 17+ zip files |
| 3.2.2 | STAGE1 through STAGE17 deleted from root | `Get-ChildItem "$env:USERPROFILE\AMD_RYZEN_DNA_STAGE*"` returns only ACTIVE |
| 3.2.3 | STAGE18 moved to `DEV\AMD_RYZEN_DNA\ACTIVE\` | Path exists and contains current work |
| 3.2.4 | `AMD_RYZEN_DNA_FULL` archived | In `ARCHIVE\STAGES\` |

### 3.3 AEGENTIX-CYBERNETICS-CORE Cleanup
| # | Task | Verification |
|---|------|--------------|
| 3.3.1 | Nested `AEGENTIX-MISSION-CONTROL` deleted | Not inside CORE |
| 3.3.2 | Nested `AEGENTIX-SECURITY-INTELLIGENCE` deleted | Not inside CORE |
| 3.3.3 | Nested `infinite-brain-harness` deleted | Not inside CORE |
| 3.3.4 | Nested `worldmonitor` deleted | Not inside CORE |
| 3.3.5 | `node_modules` inside CORE regenerated | Run `npm ci` in CORE, old folder deleted |
| 3.3.6 | `sheet_*.csv` files archived | Not in CORE root |
| 3.3.7 | `.zip` and `.tar.gz` files archived | Not in CORE root |
| 3.3.8 | `package.json` is single source of truth | Only one in `DEV\AEGENTIX\CORE\` |

### 3.4 Security Surface Reduction
| # | Task | Verification |
|---|------|--------------|
| 3.4.1 | All `.env` files moved to `SECRETS\ENV_FILES\` | `Get-ChildItem "$env:USERPROFILE\.env" -Recurse` returns only SECRETS path |
| 3.4.2 | API key files moved to `SECRETS\API_KEYS\` | No "API key" in filenames outside SECRETS |
| 3.4.3 | Recovery codes moved to `SECRETS\RECOVERY_CODES\` | No "recovery" in filenames outside SECRETS |
| 3.4.4 | `SECRETS` folder encrypted | `cipher /s:C:\Users\eagle\SECRETS` shows `[E]` on all files |
| 3.4.5 | `BITLOCKER.txt` moved to SECRETS | Not in CORE or root |
| 3.4.6 | `eagleshield ledger.txt` moved to SECRETS | Not in CORE or root |
| 3.4.7 | `coinbase Aegentix read only API key` moved | In SECRETS |
| 3.4.8 | `Shopify recovery codes` moved | In SECRETS |

### 3.5 Canonical Structure Verification
```
C:\Users\eagle\
├── DEV\                          [MUST EXIST]
│   ├── AEGENTIX\                 [MUST EXIST]
│   │   ├── CORE\                 [MUST EXIST]
│   │   ├── AGENTS\               [MUST EXIST]
│   │   ├── INFRA\                [MUST EXIST]
│   │   └── DOCS\                 [MUST EXIST]
│   ├── AMD_RYZEN_DNA\            [MUST EXIST]
│   │   ├── ACTIVE\               [MUST EXIST]
│   │   └── ARCHIVE\              [MUST EXIST]
│   ├── TOOLS\                    [MUST EXIST]
│   ├── SCRIPTS\                  [MUST EXIST]
│   │   ├── PYTHON\               [MUST EXIST]
│   │   ├── NODE\                 [MUST EXIST]
│   │   ├── POWERSHELL\           [MUST EXIST]
│   │   └── SHELL\                [MUST EXIST]
│   └── SDKS\                     [MUST EXIST]
├── ARCHIVE\                      [MUST EXIST]
│   ├── STAGES\                   [MUST EXIST]
│   ├── BACKUPS\                  [MUST EXIST]
│   ├── EXPORTS\                  [MUST EXIST]
│   └── LEGACY\                   [MUST EXIST]
└── SECRETS\                      [MUST EXIST + ENCRYPTED]
    ├── API_KEYS\                 [MUST EXIST]
    ├── RECOVERY_CODES\           [MUST EXIST]
    ├── WALLETS\                  [MUST EXIST]
    ├── CERTIFICATES\             [MUST EXIST]
    └── ENV_FILES\                [MUST EXIST]
```

---

## TIER 4: SECURITY HARDENING

### 4.1 Windows Defender & Firewall
| # | Task | Verification |
|---|------|--------------|
| 4.1.1 | Real-time protection ON | `Get-MpPreference | Select DisableRealtimeMonitoring` = False |
| 4.1.2 | Cloud-delivered protection ON | `Get-MpPreference | Select DisableIOAVProtection` = False |
| 4.1.3 | Firewall default inbound = Block | `Get-NetFirewallProfile | Select DefaultInboundAction` all = Block |
| 4.1.4 | Firewall default outbound = Allow | `Get-NetFirewallProfile | Select DefaultOutboundAction` all = Allow |
| 4.1.5 | Dev folders excluded from real-time scan | `Get-MpPreference | Select ExclusionPath` contains DEV and ARCHIVE |
| 4.1.6 | No unnecessary inbound rules | `Get-NetFirewallRule -Direction Inbound -Enabled True | Where-Object { $_.DisplayName -match "Remote|RDP|SSH|FTP" }` reviewed |

### 4.2 Access Control
| # | Task | Verification |
|---|------|--------------|
| 4.2.1 | UAC enabled (max level) | Registry: `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System` → `ConsentPromptBehaviorAdmin = 2` |
| 4.2.2 | BitLocker enabled (if supported) | `manage-bde -status C:` shows "Protection On" |
| 4.2.3 | SECESTS folder uses EFS or BitLocker | `cipher /s:C:\Users\eagle\SECRETS` shows encryption |
| 4.2.4 | No shared folders exposed | `Get-SmbShare | Where-Object { $_.Name -ne "ADMIN$" -and $_.Name -ne "IPC$" }` reviewed |
| 4.2.5 | Guest account disabled | `Get-LocalUser | Where-Object { $_.Name -eq "Guest" } | Select Enabled` = False |

### 4.3 Network Security
| # | Task | Verification |
|---|------|--------------|
| 4.3.1 | Unnecessary protocols disabled | SMBv1 disabled: `Get-WindowsOptionalFeature -Online -FeatureName SMB1Protocol` = Disabled |
| 4.3.2 | LLMNR disabled | Registry: `HKLM\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient` → `EnableMulticast = 0` |
| 4.3.3 | NetBIOS over TCP/IP disabled (if not needed) | Network Adapter Properties |
| 4.3.4 | Open ports audited | `Get-NetTCPConnection -State Listen` reviewed, no unexpected ports |
| 4.3.5 | Remote Desktop disabled (if not needed) | `Get-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name "fDenyTSConnections"` = 1 |

---

## TIER 5: DEVELOPMENT ENVIRONMENT

### 5.1 Python Environment
| # | Task | Verification |
|---|------|--------------|
| 5.1.1 | Python updated to latest 3.x | `python --version` shows latest |
| 5.1.2 | pip updated | `python -m pip --version` |
| 5.1.3 | virtualenv/venv default for projects | No global package bloat |
| 5.1.4 | `get-pip.py` removed from root | Not in `C:\Users\eagle\` |

### 5.2 Node.js Environment
| # | Task | Verification |
|---|------|--------------|
| 5.2.1 | Node.js LTS installed | `node --version` shows LTS |
| 5.2.2 | npm updated | `npm --version` |
| 5.2.3 | npm global packages audited | `npm list -g --depth=0` reviewed |
| 5.2.4 | package-lock.json committed | In CORE repo, not root |

### 5.3 Git Configuration
| # | Task | Verification |
|---|------|--------------|
| 5.3.1 | Git user configured | `git config --global user.name` and `user.email` set |
| 5.3.2 | Git credential manager enabled | `git config --global credential.helper` = manager |
| 5.3.3 | Global .gitignore configured | `git config --global core.excludesfile` points to valid file |
| 5.3.4 | Line endings normalized | `git config --global core.autocrlf true` (Windows) |
| 5.3.5 | GPG signing configured (optional) | `git config --global commit.gpgsign true` |

### 5.4 PowerShell Environment
| # | Task | Verification |
|---|------|--------------|
| 5.4.1 | PowerShell 7+ installed | `$PSVersionTable.PSVersion.Major` ≥ 7 |
| 5.4.2 | ExecutionPolicy = RemoteSigned | `Get-ExecutionPolicy` = RemoteSigned |
| 5.4.3 | PSReadLine installed | `Get-Module PSReadLine` |
| 5.4.4 | Profile optimized | `$PROFILE` loads without errors, no heavy imports |

---

## TIER 6: MONITORING & MAINTENANCE

### 6.1 Scheduled Maintenance
| # | Task | Schedule |
|---|------|----------|
| 6.1.1 | Disk Cleanup | Weekly (Sunday 3 AM) |
| 6.1.2 | chkdsk scan | Monthly (1st Sunday) |
| 6.1.3 | Windows Update | Weekly check |
| 6.1.4 | Defrag/Optimize | Monthly (SSD: TRIM only) |
| 6.1.5 | Backup verification | Monthly (restore 1 random file) |
| 6.1.6 | Secret vault audit | Quarterly (check for plaintext leaks) |

### 6.2 Monitoring Setup
| # | Task | Tool |
|---|------|------|
| 6.2.1 | Disk space alert | < 20% free = warning |
| 6.2.2 | CPU/Memory baseline | Task Manager → Performance (screenshot baseline) |
| 6.2.3 | Boot time baseline | `systeminfo | find "Boot Time"` |
| 6.2.4 | Event log monitoring | `eventvwr.msc` → Custom view for Errors |

---

## SIGN-OFF

| Role | Name | Date | Signature |
|------|------|------|-----------|
| System Owner | | | |
| Security Review | | | |
| QA Validation | | | |

**Machine Status**: ☐ PRODUCTION READY ☐ NEEDS WORK ☐ ROLLED BACK

---

*AEGENTIX Production Readiness Protocol v1.0*
*Generated: 2026-09-07*
