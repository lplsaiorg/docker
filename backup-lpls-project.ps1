# =============================================================================
# lpls Project Full Backup Script
# Backup: Docker image, WSL system, config files, database
# Order: 1. Docker image 2. WSL system 3. Config files 4. Database
# Usage: .\backup-lpls-project.ps1 [-BackupDir <directory>]
# =============================================================================

param(
    [string]$BackupDir = "D:\Backups\lpls-project"
)

# Check administrator privileges
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "Administrator privileges required! Please run PowerShell as Administrator" -ForegroundColor Red
    exit 1
}

$Date = Get-Date -Format 'yyyyMMdd-HHmmss'

# Create backup directory
New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

Write-Host ""
Write-Host "=== lpls Project Full Backup ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Backup directory: $BackupDir" -ForegroundColor Yellow
Write-Host "Timestamp: $Date" -ForegroundColor Yellow
Write-Host ""

$backupErrors = @()
$stepSuccess = $true

# 1. Export Docker image (via WSL)
Write-Host "1. Exporting Docker image..." -ForegroundColor Cyan
try {
    # Get WSL distribution name - handle encoding issues
    $wslList = wsl --list --verbose 2>&1
    $wslDistro = $null
    
    # Try multiple methods to extract distribution name
    foreach ($line in $wslList) {
        $lineStr = $line.ToString()
        # Remove all null/zero-width characters and normalize spaces
        $lineStr = $lineStr -replace "`0", "" -replace "`r", "" -replace "`n", ""
        $lineStr = $lineStr -replace '\s+', ' '  # Normalize multiple spaces to single space
        $lineStr = $lineStr.Trim()
        
        if ($lineStr -match "Ubuntu") {
            # Extract first word that contains Ubuntu
            $parts = $lineStr -split '\s+'
            foreach ($part in $parts) {
                $part = $part.Trim()
                if ($part -match "Ubuntu") {
                    $wslDistro = $part -replace '^\*', ''
                    break
                }
            }
            if ($wslDistro) { break }
        }
    }
    
    # If still not found, try to get from verbose output first column
    if (-not $wslDistro) {
        foreach ($line in $wslList) {
            $lineStr = $line.ToString()
            $lineStr = $lineStr -replace "`0", "" -replace "`r", "" -replace "`n", ""
            $lineStr = $lineStr -replace '\s+', ' '
            $lineStr = $lineStr.Trim()
            
            if ($lineStr -and $lineStr -notmatch 'NAME' -and $lineStr -notmatch '---' -and $lineStr -notmatch '^\s*$') {
                $parts = $lineStr -split '\s+', 2
                if ($parts.Count -gt 0) {
                    $wslDistro = $parts[0] -replace '^\*', '' -replace '^\s+', ''
                    if ($wslDistro) { break }
                }
            }
        }
    }
    
    # Last resort: try direct command
    if (-not $wslDistro) {
        $directList = wsl --list 2>&1
        foreach ($line in $directList) {
            $lineStr = $line.ToString() -replace "`0", "" -replace '\s+', ' ' -replace '^\*', ''
            if ($lineStr -match "Ubuntu") {
                if ($lineStr -match '([^\s]*Ubuntu[^\s]*)') {
                    $wslDistro = $matches[1]
                    break
                }
            }
        }
    }
    
    if (-not $wslDistro) {
        Write-Host "   [WARN] WSL distribution not found, cannot export Docker image via WSL" -ForegroundColor Yellow
        $backupErrors += "WSL distribution not found (required for Docker backup)"
        $stepSuccess = $false
    } else {
        Write-Host "   Using WSL distribution: $wslDistro" -ForegroundColor Gray
        
        # Verify WSL distribution is accessible
        Write-Host "   Verifying WSL distribution access..." -ForegroundColor Gray
        $testAccess = wsl -d "$wslDistro" -- echo "test" 2>&1
        if ($LASTEXITCODE -ne 0 -or $testAccess -match "not found" -or $testAccess -match "WSL_E_DISTRO_NOT_FOUND") {
            Write-Host "   [WARN] Cannot access WSL distribution '$wslDistro'" -ForegroundColor Yellow
            Write-Host "   Available distributions:" -ForegroundColor Yellow
            wsl --list --quiet 2>&1 | ForEach-Object { 
                if ($_ -and $_ -notmatch 'NAME' -and $_ -notmatch '---') { 
                    Write-Host "     - $_" -ForegroundColor Gray 
                } 
            }
            Write-Host "   [WARN] Skipping Docker image export" -ForegroundColor Yellow
            $backupErrors += "WSL distribution '$wslDistro' not accessible"
            $stepSuccess = $false
        } else {
            Write-Host "   [OK] WSL distribution is accessible" -ForegroundColor Green
            
            # Check if image exists
            Write-Host "   Checking if Docker image exists..." -ForegroundColor Gray
            $checkCmd = "docker images lpls-app:latest -q 2>&1"
            $imageCheck = wsl -d "$wslDistro" -- bash -c $checkCmd 2>&1
            if ($imageCheck -and $imageCheck.Trim() -ne '' -and $imageCheck -notmatch 'error' -and $imageCheck -notmatch 'Error' -and $imageCheck -notmatch 'Cannot connect' -and $imageCheck -notmatch 'WSL_E_DISTRO_NOT_FOUND' -and $imageCheck -notmatch 'WSL_E_DISTRO') {
                $imageBackup = Join-Path $BackupDir "lpls-app-$Date.tar"
                $wslBackupPath = $imageBackup -replace "\\", "/" -replace "^C:", "/mnt/c" -replace "^D:", "/mnt/d"
                
                Write-Host "   Exporting Docker image to: $imageBackup" -ForegroundColor Gray
                Write-Host "   This may take a few minutes, please wait..." -ForegroundColor Yellow
                
                $dockerCmd = "docker save lpls-app:latest -o $wslBackupPath"
                wsl -d "$wslDistro" -- bash -c $dockerCmd
                
                if ($LASTEXITCODE -eq 0 -and (Test-Path $imageBackup)) {
                    $size = (Get-Item $imageBackup).Length / 1GB
                    $sizeStr = [math]::Round($size, 2)
                    $msg = "   [OK] Docker image export completed ($sizeStr GB)"
                    Write-Host $msg -ForegroundColor Green
                    $stepSuccess = $true
                } else {
                    $backupErrors += "Docker image export failed"
                    Write-Host "   [FAIL] Docker image export failed" -ForegroundColor Red
                    if ($LASTEXITCODE -ne 0) {
                        Write-Host "   Exit code: $LASTEXITCODE" -ForegroundColor Gray
                    }
                    $stepSuccess = $false
                }
            } else {
                Write-Host "   [WARN] Docker image not found: lpls-app:latest" -ForegroundColor Yellow
                Write-Host "      Tip: Ensure Docker Desktop is running and image is built" -ForegroundColor Gray
                $stepSuccess = $false
            }
        }
    }
} catch {
    $backupErrors += "Docker image export exception: $_"
    Write-Host "   [FAIL] Docker image export exception: $_" -ForegroundColor Red
    $stepSuccess = $false
}

# Check step 1 success
if (-not $stepSuccess) {
    Write-Host ""
    Write-Host "[WARN] Step 1 failed, but continuing with remaining steps..." -ForegroundColor Yellow
} else {
    Write-Host ""
    Write-Host "[OK] Step 1 completed successfully" -ForegroundColor Green
}
$stepSuccess = $true

Write-Host ""

# 2. Backup WSL system
Write-Host "2. Backing up WSL system..." -ForegroundColor Cyan
try {
    # Get WSL distribution name - handle encoding issues
    $wslList = wsl --list --verbose 2>&1
    $wslDistro = $null
    
    # Try multiple methods to extract distribution name
    foreach ($line in $wslList) {
        $lineStr = $line.ToString()
        # Remove all null/zero-width characters and normalize spaces
        $lineStr = $lineStr -replace "`0", "" -replace "`r", "" -replace "`n", ""
        $lineStr = $lineStr -replace '\s+', ' '  # Normalize multiple spaces to single space
        $lineStr = $lineStr.Trim()
        
        if ($lineStr -match "Ubuntu") {
            # Extract first word that contains Ubuntu
            $parts = $lineStr -split '\s+'
            foreach ($part in $parts) {
                $part = $part.Trim()
                if ($part -match "Ubuntu") {
                    $wslDistro = $part -replace '^\*', ''
                    break
                }
            }
            if ($wslDistro) { break }
        }
    }
    
    # If still not found, try to get from verbose output first column
    if (-not $wslDistro) {
        foreach ($line in $wslList) {
            $lineStr = $line.ToString()
            $lineStr = $lineStr -replace "`0", "" -replace "`r", "" -replace "`n", ""
            $lineStr = $lineStr -replace '\s+', ' '
            $lineStr = $lineStr.Trim()
            
            if ($lineStr -and $lineStr -notmatch 'NAME' -and $lineStr -notmatch '---' -and $lineStr -notmatch '^\s*$') {
                $parts = $lineStr -split '\s+', 2
                if ($parts.Count -gt 0) {
                    $wslDistro = $parts[0] -replace '^\*', '' -replace '^\s+', ''
                    if ($wslDistro) { break }
                }
            }
        }
    }
    
    # Last resort: try direct command
    if (-not $wslDistro) {
        $directList = wsl --list 2>&1
        foreach ($line in $directList) {
            $lineStr = $line.ToString() -replace "`0", "" -replace '\s+', ' ' -replace '^\*', ''
            if ($lineStr -match "Ubuntu") {
                if ($lineStr -match '([^\s]*Ubuntu[^\s]*)') {
                    $wslDistro = $matches[1]
                    break
                }
            }
        }
    }
    
    if (-not $wslDistro) {
        Write-Host "   [WARN] WSL distribution not found, skipping WSL backup" -ForegroundColor Yellow
        $backupErrors += "WSL distribution not found"
        $stepSuccess = $false
    } else {
        Write-Host "   Using distribution: $wslDistro" -ForegroundColor Gray
        
        # Verify WSL distribution is accessible
        Write-Host "   Verifying WSL distribution access..." -ForegroundColor Gray
        $testAccess = wsl -d "$wslDistro" -- echo "test" 2>&1
        if ($LASTEXITCODE -ne 0 -or $testAccess -match "not found" -or $testAccess -match "WSL_E_DISTRO_NOT_FOUND") {
            Write-Host "   [WARN] Cannot access WSL distribution '$wslDistro'" -ForegroundColor Yellow
            Write-Host "   Available distributions:" -ForegroundColor Yellow
            wsl --list --quiet 2>&1 | ForEach-Object { 
                if ($_ -and $_ -notmatch 'NAME' -and $_ -notmatch '---') { 
                    Write-Host "     - $_" -ForegroundColor Gray 
                } 
            }
            Write-Host "   [WARN] Skipping WSL backup" -ForegroundColor Yellow
            $backupErrors += "WSL distribution '$wslDistro' not accessible"
            $stepSuccess = $false
        } else {
            Write-Host "   [OK] WSL distribution is accessible" -ForegroundColor Green
            Write-Host "   Shutting down WSL before export..." -ForegroundColor Gray
            wsl --shutdown
            Start-Sleep -Seconds 2
            $wslBackupName = $wslDistro -replace " ", "_" -replace "\*", "" -replace "-", "_"
            $wslBackup = Join-Path $BackupDir "$wslBackupName-$Date.tar"
            Write-Host "   Exporting WSL to: $wslBackup" -ForegroundColor Gray
            wsl --export "$wslDistro" "$wslBackup"
            if ($LASTEXITCODE -eq 0 -and (Test-Path $wslBackup)) {
                $size = (Get-Item $wslBackup).Length / 1GB
                $sizeStr = [math]::Round($size, 2)
                $msg = "   [OK] WSL backup completed ($sizeStr GB)"
                Write-Host $msg -ForegroundColor Green
                $stepSuccess = $true
            } else {
                $backupErrors += "WSL backup failed"
                Write-Host "   [FAIL] WSL backup failed" -ForegroundColor Red
                if ($LASTEXITCODE -ne 0) {
                    Write-Host "   Exit code: $LASTEXITCODE" -ForegroundColor Gray
                }
                $stepSuccess = $false
            }
        }
    }
} catch {
    $backupErrors += "WSL backup exception: $_"
    Write-Host "   [FAIL] WSL backup exception: $_" -ForegroundColor Red
    $stepSuccess = $false
}

# Check step 2 success
if (-not $stepSuccess) {
    Write-Host ""
    Write-Host "[WARN] Step 2 failed, but continuing with remaining steps..." -ForegroundColor Yellow
} else {
    Write-Host ""
    Write-Host "[OK] Step 2 completed successfully" -ForegroundColor Green
}
$stepSuccess = $true

Write-Host ""

# 3. Backup config files
Write-Host "3. Backing up config files..." -ForegroundColor Cyan
try {
    $configSource = "C:\opt\config\configuration.json"
    Write-Host "   Checking config file: $configSource" -ForegroundColor Gray
    if (Test-Path $configSource) {
        $configBackup = Join-Path $BackupDir "configuration-$Date.json"
        Write-Host "   [OK] Config file found, copying to: $configBackup" -ForegroundColor Green
        Copy-Item -Path $configSource -Destination $configBackup -Force
        if (Test-Path $configBackup) {
            Write-Host "   [OK] Config file backup completed" -ForegroundColor Green
            $stepSuccess = $true
        } else {
            Write-Host "   [FAIL] Config file backup failed" -ForegroundColor Red
            $backupErrors += "Config file backup failed"
            $stepSuccess = $false
        }
    } else {
        Write-Host "   [WARN] Config file not found: $configSource" -ForegroundColor Yellow
        $stepSuccess = $false
    }
} catch {
    $backupErrors += "Config file backup exception: $_"
    Write-Host "   [FAIL] Config file backup exception: $_" -ForegroundColor Red
    $stepSuccess = $false
}

# Check step 3 success
if (-not $stepSuccess) {
    Write-Host ""
    Write-Host "[WARN] Step 3 failed, but continuing with remaining steps..." -ForegroundColor Yellow
} else {
    Write-Host ""
    Write-Host "[OK] Step 3 completed successfully" -ForegroundColor Green
}
$stepSuccess = $true

Write-Host ""

# 4. Backup database
Write-Host "4. Backing up database..." -ForegroundColor Cyan
try {
    $dbSource = "C:\opt\alarm_event.db"
    Write-Host "   Checking database file: $dbSource" -ForegroundColor Gray
    if (Test-Path $dbSource) {
        $dbBackup = Join-Path $BackupDir "alarm_event-$Date.db"
        $sourceSize = (Get-Item $dbSource).Length / 1MB
        $sourceSizeStr = [math]::Round($sourceSize, 2)
        Write-Host "   [OK] Database file found (size: $sourceSizeStr MB), copying to: $dbBackup" -ForegroundColor Green
        Copy-Item -Path $dbSource -Destination $dbBackup -Force
        if (Test-Path $dbBackup) {
            $size = (Get-Item $dbBackup).Length / 1MB
            $sizeStr = [math]::Round($size, 2)
            $msg = "   [OK] Database backup completed ($sizeStr MB)"
            Write-Host $msg -ForegroundColor Green
            $stepSuccess = $true
        } else {
            Write-Host "   [FAIL] Database backup failed" -ForegroundColor Red
            $backupErrors += "Database backup failed"
            $stepSuccess = $false
        }
    } else {
        Write-Host "   [WARN] Database file not found: $dbSource" -ForegroundColor Yellow
        $stepSuccess = $false
    }
} catch {
    $backupErrors += "Database backup exception: $_"
    Write-Host "   [FAIL] Database backup exception: $_" -ForegroundColor Red
    $stepSuccess = $false
}

# Check step 4 success
if (-not $stepSuccess) {
    Write-Host ""
    Write-Host "[WARN] Step 4 failed" -ForegroundColor Yellow
} else {
    Write-Host ""
    Write-Host "[OK] Step 4 completed successfully" -ForegroundColor Green
}

Write-Host ""

# Summary
Write-Host "=== Backup Completed ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Backup location: $BackupDir" -ForegroundColor Yellow
Write-Host ""

if ($backupErrors.Count -eq 0) {
    Write-Host "[OK] All backup tasks completed!" -ForegroundColor Green
} else {
    Write-Host "[WARN] Some backup tasks failed:" -ForegroundColor Yellow
    foreach ($err in $backupErrors) {
        Write-Host "  - $err" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "Backup file list:" -ForegroundColor Cyan
Get-Item "$BackupDir\*-$Date.*" -ErrorAction SilentlyContinue | Format-Table Name, @{Label="Size (GB)"; Expression={[math]::Round($_.Length / 1GB, 2)}}, LastWriteTime -AutoSize

Write-Host ""
Write-Host "Press any key to exit..." -ForegroundColor Yellow
pause
