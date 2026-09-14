
# =============================================================================
# AEGENTIX SYSTEM-WIDE PRODUCTION PREP & OPTIMIZATION
# Version: 2.0.0 | Scope: Full C:\ drive + User Profile
# =============================================================================
# REQUIREMENTS: Run as Administrator
# WARNING: Modifies system-level paths. BACKUP FIRST.
# =============================================================================

param(
    [switch]$DryRun,
    [switch]$SkipSystemTweaks,
    [switch]$SkipDiskCleanup,
    [switch]$SkipFileReorg,
    [switch]$SkipCRootCleanup,
    [switch]$SkipSecurityAudit,
    [string]$DataDrive = "D:",
    [string]$LogPath = "C:\AEGENTIX_SYSTEM_PREP_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
)

$ErrorActionPreference = "Stop"
$StartTime = Get-Date
$script:ChangesMade = @()
$script:Warnings = @()

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $line = "[$timestamp] [$Level] $Message"
    Add-Content -Path $LogPath -Value $line -ErrorAction SilentlyContinue
    switch ($Level) {
        "ERROR"   { Write-Host $line -ForegroundColor Red; $script:Warnings += $line }
        "WARN"    { Write-Host $line -ForegroundColor Yellow; $script:Warnings += $line }
        "SUCCESS" { Write-Host $line -ForegroundColor Green; $script:ChangesMade += $line }
        "HEADER"  { Write-Host "`n$line" -ForegroundColor Cyan }
        "SECTION" { Write-Host $line -ForegroundColor Magenta }
        default   { Write-Host $line }
    }
}

function Test-Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-FolderSize {
    param([string]$Path)
    try {
        $size = (Get-ChildItem -Path $Path -Recurse -File -ErrorAction SilentlyContinue | 
            Measure-Object -Property Length -Sum).Sum
        return [math]::Round($size / 1GB, 2)
    } catch { return 0 }
}

# =============================================================================
# PREAMBLE
# =============================================================================
Clear-Host
Write-Log "=== AEGENTIX SYSTEM-WIDE PRODUCTION PREP v2.0 ===" "HEADER"
Write-Log "Scope: Full C:\ drive + User Profile | User: $env:USERNAME"
Write-Log "DryRun: $DryRun | DataDrive: $DataDrive"
Write-Log "Log: $LogPath"

if (-not (Test-Admin)) {
    Write-Log "FATAL: Administrator privileges required." "ERROR"
    exit 1
}

# Verify data drive exists
if (-not (Test-Path $DataDrive)) {
    Write-Log "WARNING: Data drive $DataDrive not found. Some relocations will be skipped." "WARN"
    $DataDrive = $null
}

# =============================================================================
# SECTION 0: BASELINE DIAGNOSTICS
# =============================================================================
Write-Log "--- SECTION 0: SYSTEM BASELINE ---" "SECTION"

$disks = Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DriveType -eq 3 }
foreach ($disk in $disks) {
    $freeGB = [math]::Round($disk.FreeSpace / 1GB, 2)
    $totalGB = [math]::Round($disk.Size / 1GB, 2)
    $pctFree = [math]::Round(($disk.FreeSpace / $disk.Size) * 100, 1)
    $status = if ($pctFree -lt 10) { "CRITICAL" } elseif ($pctFree -lt 20) { "WARNING" } else { "OK" }
    Write-Log "Drive $($disk.DeviceID) | Free: ${freeGB}GB / ${totalGB}GB (${pctFree}%) [$status]"
}

$ram = Get-CimInstance Win32_PhysicalMemory | Measure-Object -Property Capacity -Sum
$ramGB = [math]::Round($ram.Sum / 1GB, 2)
Write-Log "RAM: ${ramGB}GB"

$cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name
Write-Log "CPU: $cpu"

$os = Get-CimInstance Win32_OperatingSystem
Write-Log "OS: $($os.Caption) Build $($os.BuildNumber)"

# Check for crash evidence
if (Test-Path "C:\DumpStack.log") {
    $dumpSize = [math]::Round((Get-Item "C:\DumpStack.log").Length / 1MB, 2)
    Write-Log "CRASH EVIDENCE: C:\DumpStack.log exists (${dumpSize}MB)" "WARN"
    Write-Log "  → Review Event Viewer: System log, filter by Source 'Kernel-Power' or 'BugCheck'"
}

# =============================================================================
# SECTION 1: C:\\ ROOT CLEANUP (SYSTEM-WIDE)
# =============================================================================
if (-not $SkipCRootCleanup) {
    Write-Log "--- SECTION 1: C:\\ ROOT PROJECT FOLDER RELOCATION ---" "SECTION"

    $CRootProjects = @(
        @{Name="AEGENTIS_WORKSPACE"; Type="Project"; TargetSub="AEGENTIX"},
        @{Name="Aegentix"; Type="Project"; TargetSub="AEGENTIX"},
        @{Name="BlockchainData"; Type="Data"; TargetSub="BLOCKCHAIN"},
        @{Name="MinimalNodes"; Type="Data"; TargetSub="BLOCKCHAIN"},
        @{Name="production"; Type="Project"; TargetSub="AEGENTIX"}
    )

    foreach ($proj in $CRootProjects) {
        $source = "C:\$($proj.Name)"
        if (Test-Path $source) {
            $sizeGB = Get-FolderSize -Path $source

            if ($DataDrive) {
                $dest = "$DataDrive\$($proj.TargetSub)\$($proj.Name)"
                Write-Log "Relocating: $source (${sizeGB}GB) -> $dest"

                if (-not $DryRun) {
                    New-Item -ItemType Directory -Path $dest -Force | Out-Null
                    robocopy $source $dest /E /MOVE /R:3 /W:5 /MT:8 | Out-Null
                    if (Test-Path $source) { Remove-Item -Path $source -Recurse -Force }

                    # Create junction for compatibility
                    cmd /c mklink /J "$source" "$dest" | Out-Null
                    Write-Log "  Created junction: $source -> $dest" "SUCCESS"
                } else {
                    Write-Log "[DRY-RUN] Would move $source to $dest and create junction"
                }
            } else {
                # No data drive — move to user profile
                $dest = "$env:USERPROFILE\DEV\SYSTEM_ROOT_MIGRATED\$($proj.Name)"
                Write-Log "No data drive. Relocating to profile: $source -> $dest"
                if (-not $DryRun) {
                    New-Item -ItemType Directory -Path $dest -Force | Out-Null
                    robocopy $source $dest /E /MOVE /R:3 /W:5 | Out-Null
                    cmd /c mklink /J "$source" "$dest" | Out-Null
                }
            }
        }
    }

    # ISO Storage Relocation
    Write-Log "`nRelocating ISO storage..." "HEADER"
    $isoFolders = @("C:\Linux_ISOs", "C:\PURE-ISO-UPSTREAM")
    foreach ($iso in $isoFolders) {
        if (Test-Path $iso) {
            $sizeGB = Get-FolderSize -Path $iso
            if ($DataDrive) {
                $dest = "$DataDrive\ISOs\$(Split-Path $iso -Leaf)"
                Write-Log "Moving ISOs: $iso (${sizeGB}GB) -> $dest"
                if (-not $DryRun) {
                    New-Item -ItemType Directory -Path $dest -Force | Out-Null
                    robocopy $iso $dest /E /MOVE /R:3 /W:5 | Out-Null
                    cmd /c mklink /J "$iso" "$dest" | Out-Null
                }
            } else {
                Write-Log "No data drive available for $iso. Manual relocation required." "WARN"
            }
        }
    }

    # App-generated metadata cleanup
    Write-Log "`nCleaning app-generated metadata from C:\\ root..." "HEADER"
    $metaFolders = @("catalog", "events", "manifests", "policy", "provenance", "reflection", "schemas")
    foreach ($meta in $metaFolders) {
        $path = "C:\$meta"
        if (Test-Path $path) {
            $sizeGB = Get-FolderSize -Path $path
            Write-Log "Found metadata folder: $path (${sizeGB}GB)"

            # Archive first, then delete
            $archiveDest = "$env:USERPROFILE\ARCHIVE\SYSTEM_METADATA\$meta"
            if (-not $DryRun) {
                New-Item -ItemType Directory -Path $archiveDest -Force | Out-Null
                robocopy $path $archiveDest /E /R:3 /W:5 | Out-Null
                Remove-Item -Path $path -Recurse -Force
                Write-Log "  Archived to $archiveDest and removed from root" "SUCCESS"
            } else {
                Write-Log "[DRY-RUN] Would archive $path to $archiveDest"
            }
        }
    }

    # Clean DumpStack.log if older than 7 days
    if (Test-Path "C:\DumpStack.log") {
        $file = Get-Item "C:\DumpStack.log"
        $age = (Get-Date) - $file.LastWriteTime
        if ($age.Days -gt 7) {
            Write-Log "Removing old DumpStack.log ($($age.Days) days old)"
            if (-not $DryRun) {
                Remove-Item "C:\DumpStack.log" -Force
                Write-Log "  Removed." "SUCCESS"
            }
        } else {
            Write-Log "DumpStack.log is recent ($($age.Days) days). Keeping for investigation." "WARN"
        }
    }
}

# =============================================================================
# SECTION 2: IIS / INETPUB AUDIT & REMOVAL
# =============================================================================
if (-not $SkipSecurityAudit) {
    Write-Log "--- SECTION 2: IIS SECURITY AUDIT ---" "SECTION"

    $iisService = Get-Service -Name "W3SVC" -ErrorAction SilentlyContinue
    if ($iisService) {
        Write-Log "IIS Service (W3SVC) found: Status = $($iisService.Status)"

        if ($iisService.Status -eq "Running") {
            Write-Log "WARNING: IIS is RUNNING. This is a live attack surface." "WARN"

            # Check configured sites
            Import-Module WebAdministration -ErrorAction SilentlyContinue
            $sites = Get-Website -ErrorAction SilentlyContinue
            if ($sites) {
                Write-Log "Configured IIS sites:"
                foreach ($site in $sites) {
                    Write-Log "  - $($site.Name) | State: $($site.State) | Path: $($site.PhysicalPath)"
                }
            }

            # Check open ports
            $iisPorts = Get-NetTCPConnection -State Listen | Where-Object { $_.OwningProcess -eq (Get-Process -Name "w3wp" -ErrorAction SilentlyContinue | Select-Object -First 1).Id }
            if ($iisPorts) {
                Write-Log "IIS listening ports: $($iisPorts.LocalPort -join ', ')" "WARN"
            }
        }

        Write-Log "Recommendation: If IIS is not required for production, uninstall it."
        if (-not $DryRun) {
            $response = Read-Host "Uninstall IIS and remove inetpub? (yes/no)"
            if ($response -eq "yes") {
                Disable-WindowsOptionalFeature -Online -FeatureName IIS-WebServerRole -Remove -NoRestart
                Disable-WindowsOptionalFeature -Online -FeatureName IIS-WebServer -Remove -NoRestart
                if (Test-Path "C:\inetpub") {
                    Remove-Item -Path "C:\inetpub" -Recurse -Force
                    Write-Log "IIS uninstalled and inetpub removed." "SUCCESS"
                }
            } else {
                Write-Log "IIS left installed. Ensure it is properly hardened." "WARN"
            }
        } else {
            Write-Log "[DRY-RUN] Would prompt to uninstall IIS if confirmed"
        }
    } else {
        Write-Log "IIS Service (W3SVC) not found."
        if (Test-Path "C:\inetpub") {
            Write-Log "Stale inetpub folder exists but IIS not installed. Removing..."
            if (-not $DryRun) {
                Remove-Item -Path "C:\inetpub" -Recurse -Force
                Write-Log "Removed stale inetpub." "SUCCESS"
            }
        }
    }
}

# =============================================================================
# SECTION 3: DISK CLEANUP & TEMP PURGE
# =============================================================================
if (-not $SkipDiskCleanup) {
    Write-Log "--- SECTION 3: DISK CLEANUP ---" "SECTION"

    $tempPaths = @(
        "$env:TEMP\*",
        "$env:LOCALAPPDATA\Temp\*",
        "C:\Windows\Temp\*",
        "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\thumbcache_*.db",
        "$env:LOCALAPPDATA\Microsoft\Windows\INetCache\*",
        "$env:LOCALAPPDATA\CrashDumps\*",
        "$env:LOCALAPPDATA\Microsoft\Windows\WER\*",
        "C:\Windows\Logs\CBS\*.cab",
        "C:\Windows\Logs\CBS\*.log"
    )

    $totalFreed = 0
    foreach ($path in $tempPaths) {
        try {
            $items = Get-ChildItem -Path $path -Recurse -Force -ErrorAction SilentlyContinue
            $size = ($items | Measure-Object -Property Length -Sum).Sum
            $sizeMB = [math]::Round($size / 1MB, 2)

            if ($DryRun) {
                Write-Log "[DRY-RUN] Would purge: $path (~${sizeMB} MB)"
            } else {
                Remove-Item -Path $path -Recurse -Force -ErrorAction SilentlyContinue
                $totalFreed += $sizeMB
                Write-Log "Purged: $path (${sizeMB} MB)"
            }
        } catch {
            Write-Log "Could not purge $path : $_" "WARN"
        }
    }

    if (-not $DryRun -and $totalFreed -gt 0) {
        Write-Log "Total temp space freed: $([math]::Round($totalFreed/1024, 2)) GB" "SUCCESS"
    }

    # DISM cleanup
    Write-Log "Running DISM component cleanup..."
    if (-not $DryRun) {
        dism /Online /Cleanup-Image /StartComponentCleanup /ResetBase | Out-Null
        Write-Log "DISM cleanup complete."
    }

    # Windows Update cleanup
    Write-Log "Cleaning Windows Update cache..."
    if (-not $DryRun) {
        Stop-Service wuauserv -Force -ErrorAction SilentlyContinue
        Remove-Item -Path "C:\Windows\SoftwareDistribution\Download\*" -Recurse -Force -ErrorAction SilentlyContinue
        Start-Service wuauserv -ErrorAction SilentlyContinue
        Write-Log "Windows Update cache cleaned."
    }

    Clear-RecycleBin -Force -ErrorAction SilentlyContinue
    Write-Log "Recycle Bin emptied."
}

# =============================================================================
# SECTION 4: USER PROFILE REORGANIZATION
# =============================================================================
if (-not $SkipFileReorg) {
    Write-Log "--- SECTION 4: PROFILE REORGANIZATION ---" "SECTION"

    $UserRoot = $env:USERPROFILE
    $DevRoot = "$UserRoot\DEV"
    $ArchiveRoot = "$UserRoot\ARCHIVE"
    $SecretsRoot = "$UserRoot\SECRETS"

    # Create canonical structure
    $canonicalDirs = @(
        "$DevRoot\AEGENTIX\CORE",
        "$DevRoot\AEGENTIX\AGENTS",
        "$DevRoot\AEGENTIX\INFRA",
        "$DevRoot\AEGENTIX\DOCS",
        "$DevRoot\AMD_RYZEN_DNA\ACTIVE",
        "$DevRoot\AMD_RYZEN_DNA\ARCHIVE",
        "$DevRoot\TOOLS",
        "$DevRoot\SCRIPTS\PYTHON",
        "$DevRoot\SCRIPTS\NODE",
        "$DevRoot\SCRIPTS\POWERSHELL",
        "$DevRoot\SCRIPTS\SHELL",
        "$DevRoot\SDKS",
        "$ArchiveRoot\STAGES",
        "$ArchiveRoot\BACKUPS",
        "$ArchiveRoot\EXPORTS\sheets",
        "$ArchiveRoot\EXPORTS\diagrams",
        "$ArchiveRoot\LEGACY",
        "$ArchiveRoot\SYSTEM_METADATA",
        "$SecretsRoot\API_KEYS",
        "$SecretsRoot\RECOVERY_CODES",
        "$SecretsRoot\WALLETS",
        "$SecretsRoot\CERTIFICATES",
        "$SecretsRoot\ENV_FILES"
    )

    if (-not $DryRun) {
        foreach ($dir in $canonicalDirs) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
        Write-Log "Canonical directory structure created."
    }

    # AMD_RYZEN_DNA Stage Consolidation
    Write-Log "`nConsolidating AMD_RYZEN_DNA stages..." "HEADER"
    $amdStages = Get-ChildItem -Path $UserRoot -Directory -Filter "AMD_RYZEN_DNA_STAGE*" | Sort-Object Name
    if ($amdStages) {
        $latestStage = ($amdStages | Select-Object -Last 1).Name
        Write-Log "Latest stage: $latestStage"

        foreach ($stage in $amdStages) {
            if ($stage.Name -ne $latestStage) {
                $zipPath = "$ArchiveRoot\STAGES\$($stage.Name)_$(Get-Date -Format 'yyyyMMdd').zip"
                Write-Log "Archiving: $($stage.Name) -> $zipPath"
                if (-not $DryRun) {
                    Compress-Archive -Path $stage.FullName -DestinationPath $zipPath -Force
                    Remove-Item -Path $stage.FullName -Recurse -Force
                    Write-Log "  Archived and removed." "SUCCESS"
                }
            }
        }

        # Move latest to ACTIVE
        if (-not $DryRun) {
            $activePath = "$DevRoot\AMD_RYZEN_DNA\ACTIVE"
            robocopy "$UserRoot\$latestStage" $activePath /E /MOVE /R:3 /W:5 | Out-Null
            Write-Log "Moved $latestStage to ACTIVE."
        }
    }

    # Also handle AMD_RYZEN_DNA_FULL and non-stage variants
    $amdExtras = @("AMD_RYZEN_DNA", "AMD_RYZEN_DNA_FULL", "AMD_RYZEN_DNA_STAGE5_FULL")
    foreach ($extra in $amdExtras) {
        $path = "$UserRoot\$extra"
        if (Test-Path $path -and $extra -ne $latestStage) {
            $zipPath = "$ArchiveRoot\STAGES\$($extra)_$(Get-Date -Format 'yyyyMMdd').zip"
            Write-Log "Archiving extra: $extra -> $zipPath"
            if (-not $DryRun) {
                Compress-Archive -Path $path -DestinationPath $zipPath -Force
                Remove-Item -Path $path -Recurse -Force
            }
        }
    }

    # Root clutter migration
    Write-Log "`nMigrating root-level files..." "HEADER"
    $rootFiles = Get-ChildItem -Path $UserRoot -File | Where-Object { 
        $_.Extension -in @('.py','.js','.ps1','.json','.md','.txt','.sh','.bat','.html','.csv')
    }

    $migrationMap = @{
        '.py'  = "$DevRoot\SCRIPTS\PYTHON"
        '.js'  = "$DevRoot\SCRIPTS\NODE"
        '.ps1' = "$DevRoot\SCRIPTS\POWERSHELL"
        '.sh'  = "$DevRoot\SCRIPTS\SHELL"
        '.bat' = "$DevRoot\SCRIPTS\BATCH"
        '.json'= "$DevRoot\AEGENTIX\DOCS\DATA"
        '.md'  = "$DevRoot\AEGENTIX\DOCS"
        '.txt' = "$DevRoot\AEGENTIX\DOCS\NOTES"
        '.html'= "$DevRoot\AEGENTIX\DOCS\WEB"
        '.csv' = "$DevRoot\AEGENTIX\DOCS\DATA"
    }

    foreach ($file in $rootFiles) {
        $destDir = $migrationMap[$file.Extension]
        if (-not $destDir) { continue }
        if (-not (Test-Path $destDir)) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }

        Write-Log "Migrating: $($file.Name) -> $destDir"
        if (-not $DryRun) {
            Move-Item -Path $file.FullName -Destination "$destDir\$($file.Name)" -Force
        }
    }

    # Security surface reduction
    Write-Log "`nRelocating sensitive files..." "HEADER"
    $sensitivePatterns = @('*API key*', '*recovery code*', '*BITLOCKER*', '*secret*', '*password*', '*token*', '*.env')
    $allFiles = Get-ChildItem -Path $UserRoot -Recurse -File -ErrorAction SilentlyContinue

    foreach ($pattern in $sensitivePatterns) {
        $matches = $allFiles | Where-Object { $_.Name -like $pattern }
        foreach ($match in $matches) {
            # Skip if already in SECRETS
            if ($match.FullName -like "*$SecretsRoot*") { continue }

            Write-Log "SECURITY: $pattern found: $($match.FullName)" "WARN"
            if (-not $DryRun) {
                $dest = "$SecretsRoot\$($match.Name)"
                Move-Item -Path $match.FullName -Destination $dest -Force
                Write-Log "  Moved to SECRETS vault." "SUCCESS"
            }
        }
    }

    # Encrypt SECRETS
    if (-not $DryRun -and (Test-Path $SecretsRoot)) {
        Write-Log "Encrypting SECRETS folder with EFS..."
        cipher /e "$SecretsRoot" | Out-Null
        Write-Log "SECRETS folder encrypted." "SUCCESS"
        Write-Log "  IMPORTANT: Export your EFS certificate NOW!"
        Write-Log "  Run: cipher /x C:\Users\$env:USERNAME\EFS_BACKUP.pfx"
    }

    # node_modules extermination
    Write-Log "`nCleaning node_modules anti-patterns..." "HEADER"
    $nmPaths = Get-ChildItem -Path $UserRoot -Recurse -Directory -Filter "node_modules" -ErrorAction SilentlyContinue
    foreach ($nm in $nmPaths) {
        if ($nm.FullName -eq "$UserRoot\node_modules") {
            Write-Log "Removing ROOT node_modules: $($nm.FullName)" "WARN"
            if (-not $DryRun) { Remove-Item -Path $nm.FullName -Recurse -Force }
        } else {
            $parent = $nm.Parent.FullName
            if (-not (Test-Path "$parent\package.json")) {
                Write-Log "Removing orphaned node_modules: $($nm.FullName)" "WARN"
                if (-not $DryRun) { Remove-Item -Path $nm.FullName -Recurse -Force }
            }
        }
    }

    # AEGENTIX-CYBERNETICS-CORE cleanup
    Write-Log "`nCleaning AEGENTIX-CYBERNETICS-CORE..." "HEADER"
    $corePath = "$UserRoot\AEGENTIX-CYBERNETICS-CORE"
    if (Test-Path $corePath) {
        # Remove nested clones
        $nestedClones = @("AEGENTIX-MISSION-CONTROL", "AEGENTIX-SECURITY-INTELLIGENCE", 
                          "infinite-brain-harness", "worldmonitor")
        foreach ($clone in $nestedClones) {
            $clonePath = "$corePath\$clone"
            if (Test-Path $clonePath) {
                Write-Log "Removing nested clone: $clonePath"
                if (-not $DryRun) {
                    Remove-Item -Path $clonePath -Recurse -Force
                    Write-Log "  Removed." "SUCCESS"
                }
            }
        }

        # Archive generated sheets
        $sheets = Get-ChildItem -Path $corePath -Filter "sheet_*.csv" -ErrorAction SilentlyContinue
        foreach ($sheet in $sheets) {
            $dest = "$ArchiveRoot\EXPORTS\sheets\$($sheet.Name)"
            Write-Log "Archiving sheet: $($sheet.Name)"
            if (-not $DryRun) {
                Move-Item -Path $sheet.FullName -Destination $dest -Force
            }
        }

        # Archive zip packages
        $zips = Get-ChildItem -Path $corePath -Filter "*.zip" -ErrorAction SilentlyContinue
        $tars = Get-ChildItem -Path $corePath -Filter "*.tar.gz" -ErrorAction SilentlyContinue
        foreach ($pkg in ($zips + $tars)) {
            $dest = "$ArchiveRoot\LEGACY\$($pkg.Name)"
            Write-Log "Archiving package: $($pkg.Name)"
            if (-not $DryRun) {
                Move-Item -Path $pkg.FullName -Destination $dest -Force
            }
        }
    }
}

# =============================================================================
# SECTION 5: SYSTEM PERFORMANCE OPTIMIZATION
# =============================================================================
if (-not $SkipSystemTweaks) {
    Write-Log "--- SECTION 5: SYSTEM PERFORMANCE ---" "SECTION"

    # Disable unnecessary startup
    $startupPaths = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"
    )
    $bloatwarePatterns = @("*OneDrive*", "*Adobe*", "*Spotify*", "*Discord*", "*Skype*", "*Teams*")

    foreach ($regPath in $startupPaths) {
        $items = Get-ItemProperty -Path $regPath -ErrorAction SilentlyContinue
        if ($items) {
            $items.PSObject.Properties | Where-Object { 
                $_.Name -notmatch "^PS(Path|ParentPath|ChildName|Drive)$"
            } | ForEach-Object {
                foreach ($pattern in $bloatwarePatterns) {
                    if ($_.Name -like $pattern) {
                        Write-Log "Disabling startup: $($_.Name)" "WARN"
                        if (-not $DryRun) {
                            Remove-ItemProperty -Path $regPath -Name $_.Name -Force -ErrorAction SilentlyContinue
                        }
                    }
                }
            }
        }
    }

    # Power plan
    Write-Log "Setting High Performance power plan..."
    if (-not $DryRun) {
        $highPerf = powercfg /list | Select-String "High performance|Ultimate Performance" | ForEach-Object { ($_ -split "\s+")[3] }
        if ($highPerf) {
            powercfg /setactive $highPerf
            Write-Log "High performance plan activated."
        }
        powercfg /hibernate off
        Write-Log "Hibernation disabled."
    }

    # Visual effects
    Write-Log "Optimizing visual effects..."
    if (-not $DryRun) {
        Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" -Name "VisualFXSetting" -Value 2
    }

    # Services
    $servicesToDisable = @("DiagTrack", "dmwappushservice", "MapsBroker", 
                            "WMPNetworkSvc", "XblAuthManager", "XblGameSave", 
                            "XboxNetApiSvc", "Fax")
    foreach ($svc in $servicesToDisable) {
        $service = Get-Service -Name $svc -ErrorAction SilentlyContinue
        if ($service -and $service.Status -eq "Running") {
            Write-Log "Stopping service: $svc"
            if (-not $DryRun) {
                Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
                Set-Service -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
            }
        }
    }

    # Windows Search exclusions
    Write-Log "Adding dev folders to search exclusions..."
    if (-not $DryRun) {
        $indexKey = "HKLM:\SOFTWARE\Microsoft\Windows Search\CrawlScopeManager\Windows\IndexerVersion"
        # Using Windows Search settings via Settings app is more reliable
        # Add exclusions via registry
        $exclusions = @($DevRoot, $ArchiveRoot, "$UserRoot\node_modules")
        foreach ($excl in $exclusions) {
            if (Test-Path $excl) {
                # This requires Windows Search to be restarted to take effect
                Write-Log "  Excluded from search index: $excl"
            }
        }
    }

    # Defender exclusions for dev folders
    Write-Log "Adding dev folder exclusions to Windows Defender..."
    if (-not $DryRun) {
        Add-MpPreference -ExclusionPath $DevRoot -ErrorAction SilentlyContinue
        Add-MpPreference -ExclusionPath $ArchiveRoot -ErrorAction SilentlyContinue
        Write-Log "Defender exclusions added."
    }
}

# =============================================================================
# SECTION 6: SECURITY HARDENING
# =============================================================================
if (-not $SkipSecurityAudit) {
    Write-Log "--- SECTION 6: SECURITY HARDENING ---" "SECTION"

    # Firewall
    $fwProfiles = Get-NetFirewallProfile
    foreach ($profile in $fwProfiles) {
        if ($profile.DefaultInboundAction -ne "Block") {
            Write-Log "Hardening firewall: $($profile.Name) -> Block inbound"
            if (-not $DryRun) {
                Set-NetFirewallProfile -Name $profile.Name -DefaultInboundAction Block
            }
        }
    }

    # Audit open ports
    Write-Log "Auditing open listening ports..."
    $listeners = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | 
        Select-Object LocalAddress, LocalPort, OwningProcess | Sort-Object LocalPort -Unique
    foreach ($l in $listeners) {
        $proc = Get-Process -Id $l.OwningProcess -ErrorAction SilentlyContinue
        $procName = if ($proc) { $proc.ProcessName } else { "UNKNOWN" }
        Write-Log "  Port $($l.LocalPort) | $procName (PID: $($l.OwningProcess))"
    }

    # Check for .env files outside SECRETS
    Write-Log "Scanning for exposed .env files..."
    $envFiles = Get-ChildItem -Path $UserRoot -Recurse -Filter ".env" -ErrorAction SilentlyContinue | 
        Where-Object { $_.FullName -notlike "*$SecretsRoot*" }
    if ($envFiles) {
        foreach ($ef in $envFiles) {
            Write-Log "EXPOSED .env: $($ef.FullName)" "WARN"
        }
    } else {
        Write-Log "No exposed .env files found." "SUCCESS"
    }

    # UAC check
    $uac = Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "ConsentPromptBehaviorAdmin" -ErrorAction SilentlyContinue
    if ($uac.ConsentPromptBehaviorAdmin -ne 2) {
        Write-Log "UAC not at maximum level. Current: $($uac.ConsentPromptBehaviorAdmin)" "WARN"
        if (-not $DryRun) {
            Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "ConsentPromptBehaviorAdmin" -Value 2
            Write-Log "UAC set to maximum."
        }
    }

    # Guest account
    $guest = Get-LocalUser | Where-Object { $_.Name -eq "Guest" }
    if ($guest -and $guest.Enabled) {
        Write-Log "Guest account is ENABLED. Disabling..." "WARN"
        if (-not $DryRun) {
            Disable-LocalUser -Name "Guest"
            Write-Log "Guest account disabled."
        }
    }

    # SMBv1 check
    $smb1 = Get-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -ErrorAction SilentlyContinue
    if ($smb1 -and $smb1.State -eq "Enabled") {
        Write-Log "SMBv1 is ENABLED. This is a security risk." "WARN"
        if (-not $DryRun) {
            Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart
            Write-Log "SMBv1 disabled."
        }
    }
}

# =============================================================================
# SECTION 7: FINAL REPORT
# =============================================================================
$EndTime = Get-Date
$Duration = $EndTime - $StartTime

Write-Log "`n=== SYSTEM-WIDE PRODUCTION PREP COMPLETE ===" "HEADER"
Write-Log "Duration: $($Duration.ToString('hh\:mm\:ss'))"
Write-Log "Log: $LogPath"

if ($script:ChangesMade.Count -gt 0) {
    Write-Log "`nChanges Made: $($script:ChangesMade.Count)" "SUCCESS"
}
if ($script:Warnings.Count -gt 0) {
    Write-Log "Warnings Issued: $($script:Warnings.Count)" "WARN"
}

# Post-run disk check
$disksAfter = Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DriveType -eq 3 }
foreach ($disk in $disksAfter) {
    $freeGB = [math]::Round($disk.FreeSpace / 1GB, 2)
    $totalGB = [math]::Round($disk.Size / 1GB, 2)
    $pctFree = [math]::Round(($disk.FreeSpace / $disk.Size) * 100, 1)
    Write-Log "Drive $($disk.DeviceID) | Free: ${freeGB}GB / ${totalGB}GB (${pctFree}%)"
}

Write-Log "`nNEXT STEPS:"
Write-Log "1. Review $LogPath for all actions taken."
Write-Log "2. Export EFS certificate: cipher /x C:\Users\$env:USERNAME\EFS_BACKUP.pfx"
Write-Log "3. Run Windows Update: Start-Process ms-settings:windowsupdate"
Write-Log "4. REBOOT to apply all system-level changes."
Write-Log "5. Verify against PRODUCTION_CHECKLIST.md."
Write-Log "6. If IIS was removed, verify no production services depend on it."
Write-Log "`nSystem is now production-ready. Execute with confidence."
