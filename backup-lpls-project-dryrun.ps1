# =============================================================================
# lpls Project Full Backup Script - DRY RUN (空跑测试)
# 此脚本会模拟备份过程，但不实际执行备份操作
# 用法: .\backup-lpls-project-dryrun.ps1 [-BackupDir <directory>]
# =============================================================================

param(
    [string]$BackupDir = "D:\Backups\lpls-project"
)

# 检查管理员权限
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "管理员权限检查: [失败] 需要管理员权限！" -ForegroundColor Red
    Write-Host "  (空跑测试中，继续模拟...)" -ForegroundColor Yellow
} else {
    Write-Host "管理员权限检查: [通过]" -ForegroundColor Green
}

$Date = Get-Date -Format 'yyyyMMdd-HHmmss'

Write-Host ""
Write-Host "=== lpls Project Full Backup - DRY RUN (空跑测试) ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "备份目录: $BackupDir" -ForegroundColor Yellow
Write-Host "时间戳: $Date" -ForegroundColor Yellow
Write-Host ""
Write-Host "注意: 这是空跑测试，不会实际执行备份操作" -ForegroundColor Magenta
Write-Host ""

$backupErrors = @()
$stepSuccess = $true

# 1. Export Docker image (via WSL) - 模拟
Write-Host "1. 检查 Docker 镜像导出..." -ForegroundColor Cyan
try {
    # Get WSL distribution name
    $wslList = wsl --list --quiet 2>&1
    $wslDistro = $null
    
    # Find Ubuntu distribution
    foreach ($line in $wslList) {
        $line = $line.Trim()
        if ($line -and $line -match "Ubuntu") {
            $parts = $line -split '\s+'
            foreach ($part in $parts) {
                $part = $part.Trim()
                if ($part -and $part -match "Ubuntu") {
                    $wslDistro = $part -replace '^\*', '' -replace '^\s+', ''
                    break
                }
            }
            if ($wslDistro) { break }
        }
    }
    
    # If not found, use first non-empty line
    if (-not $wslDistro) {
        foreach ($line in $wslList) {
            $line = $line.Trim()
            if ($line -and $line -notmatch 'NAME' -and $line -notmatch '---' -and $line -notmatch '^\*') {
                $parts = $line -split '\s+'
                foreach ($part in $parts) {
                    $part = $part.Trim()
                    if ($part -and $part -notmatch 'NAME' -and $part -notmatch '---') {
                        $wslDistro = $part -replace '^\*', '' -replace '^\s+', ''
                        break
                    }
                }
                if ($wslDistro) { break }
            }
        }
    }
    
    if (-not $wslDistro) {
        Write-Host "   [WARN] 未找到 WSL 发行版，无法通过 WSL 导出 Docker 镜像" -ForegroundColor Yellow
        $backupErrors += "WSL 发行版未找到 (Docker 备份需要)"
        $stepSuccess = $false
    } else {
        Write-Host "   使用 WSL 发行版: $wslDistro" -ForegroundColor Gray
        
        # Verify WSL distribution is accessible
        Write-Host "   验证 WSL 发行版访问..." -ForegroundColor Gray
        $testAccess = wsl -d "$wslDistro" -- echo "test" 2>&1
        if ($LASTEXITCODE -ne 0 -or $testAccess -match "not found" -or $testAccess -match "WSL_E_DISTRO_NOT_FOUND") {
            Write-Host "   [WARN] 无法访问 WSL 发行版 '$wslDistro'" -ForegroundColor Yellow
            Write-Host "   可用发行版:" -ForegroundColor Yellow
            wsl --list --quiet 2>&1 | ForEach-Object { 
                if ($_ -and $_ -notmatch 'NAME' -and $_ -notmatch '---') { 
                    Write-Host "     - $_" -ForegroundColor Gray 
                } 
            }
            Write-Host "   [WARN] 将跳过 Docker 镜像导出" -ForegroundColor Yellow
            $backupErrors += "WSL 发行版 '$wslDistro' 无法访问"
            $stepSuccess = $false
        } else {
            Write-Host "   [OK] WSL 发行版可访问" -ForegroundColor Green
            
            # Check if image exists
            Write-Host "   检查 Docker 镜像是否存在..." -ForegroundColor Gray
            $checkCmd = "docker images lpls-app:latest -q 2>&1"
            $imageCheck = wsl -d "$wslDistro" -- bash -c $checkCmd 2>&1
            if ($imageCheck -and $imageCheck.Trim() -ne '' -and $imageCheck -notmatch 'error' -and $imageCheck -notmatch 'Error' -and $imageCheck -notmatch 'Cannot connect' -and $imageCheck -notmatch 'WSL_E_DISTRO_NOT_FOUND' -and $imageCheck -notmatch 'WSL_E_DISTRO') {
                $imageBackup = Join-Path $BackupDir "lpls-app-$Date.tar"
                Write-Host "   [模拟] 将导出 Docker 镜像到: $imageBackup" -ForegroundColor Cyan
                Write-Host "   [模拟] 命令: docker save lpls-app:latest -o [wsl_path]" -ForegroundColor Gray
                Write-Host "   [模拟] 这将需要几分钟时间..." -ForegroundColor Yellow
                Write-Host "   [DRY RUN] 实际备份操作已跳过" -ForegroundColor Magenta
                $stepSuccess = $true
            } else {
                Write-Host "   [WARN] Docker 镜像未找到: lpls-app:latest" -ForegroundColor Yellow
                Write-Host "      提示: 确保 Docker Desktop 正在运行且镜像已构建" -ForegroundColor Gray
                $stepSuccess = $false
            }
        }
    }
} catch {
    $backupErrors += "Docker 镜像导出异常: $_"
    Write-Host "   [FAIL] Docker 镜像导出异常: $_" -ForegroundColor Red
    $stepSuccess = $false
}

# Check step 1 success
if (-not $stepSuccess) {
    Write-Host ""
    Write-Host "[WARN] 步骤 1 失败，但将继续检查后续步骤..." -ForegroundColor Yellow
} else {
    Write-Host ""
    Write-Host "[OK] 步骤 1 检查完成" -ForegroundColor Green
}
$stepSuccess = $true

Write-Host ""

# 2. Backup WSL system - 模拟
Write-Host "2. 检查 WSL 系统备份..." -ForegroundColor Cyan
try {
    # Get WSL distribution name
    $wslList = wsl --list --quiet 2>&1
    $wslDistro = $null
    
    # Find Ubuntu distribution
    foreach ($line in $wslList) {
        $line = $line.Trim()
        if ($line -and $line -match "Ubuntu") {
            $parts = $line -split '\s+'
            foreach ($part in $parts) {
                $part = $part.Trim()
                if ($part -and $part -match "Ubuntu") {
                    $wslDistro = $part -replace '^\*', '' -replace '^\s+', ''
                    break
                }
            }
            if ($wslDistro) { break }
        }
    }
    
    # If not found, use first non-empty line
    if (-not $wslDistro) {
        foreach ($line in $wslList) {
            $line = $line.Trim()
            if ($line -and $line -notmatch 'NAME' -and $line -notmatch '---' -and $line -notmatch '^\*') {
                $parts = $line -split '\s+'
                foreach ($part in $parts) {
                    $part = $part.Trim()
                    if ($part -and $part -notmatch 'NAME' -and $part -notmatch '---') {
                        $wslDistro = $part -replace '^\*', '' -replace '^\s+', ''
                        break
                    }
                }
                if ($wslDistro) { break }
            }
        }
    }
    
    if (-not $wslDistro) {
        Write-Host "   [WARN] 未找到 WSL 发行版，将跳过 WSL 备份" -ForegroundColor Yellow
        $backupErrors += "WSL 发行版未找到"
        $stepSuccess = $false
    } else {
        Write-Host "   使用发行版: $wslDistro" -ForegroundColor Gray
        
        # Verify WSL distribution is accessible
        Write-Host "   验证 WSL 发行版访问..." -ForegroundColor Gray
        $testAccess = wsl -d "$wslDistro" -- echo "test" 2>&1
        if ($LASTEXITCODE -ne 0 -or $testAccess -match "not found" -or $testAccess -match "WSL_E_DISTRO_NOT_FOUND") {
            Write-Host "   [WARN] 无法访问 WSL 发行版 '$wslDistro'" -ForegroundColor Yellow
            Write-Host "   可用发行版:" -ForegroundColor Yellow
            wsl --list --quiet 2>&1 | ForEach-Object { 
                if ($_ -and $_ -notmatch 'NAME' -and $_ -notmatch '---') { 
                    Write-Host "     - $_" -ForegroundColor Gray 
                } 
            }
            Write-Host "   [WARN] 将跳过 WSL 备份" -ForegroundColor Yellow
            $backupErrors += "WSL 发行版 '$wslDistro' 无法访问"
            $stepSuccess = $false
        } else {
            Write-Host "   [OK] WSL 发行版可访问" -ForegroundColor Green
            $wslBackupName = $wslDistro -replace " ", "_" -replace "\*", "" -replace "-", "_"
            $wslBackup = Join-Path $BackupDir "$wslBackupName-$Date.tar"
            Write-Host "   [模拟] 将导出 WSL 到: $wslBackup" -ForegroundColor Cyan
            Write-Host "   [模拟] 命令: wsl --shutdown (然后等待 2 秒)" -ForegroundColor Gray
            Write-Host "   [模拟] 命令: wsl --export `"$wslDistro`" `"$wslBackup`"" -ForegroundColor Gray
            Write-Host "   [模拟] 这将需要较长时间..." -ForegroundColor Yellow
            Write-Host "   [DRY RUN] 实际备份操作已跳过" -ForegroundColor Magenta
            $stepSuccess = $true
        }
    }
} catch {
    $backupErrors += "WSL 备份异常: $_"
    Write-Host "   [FAIL] WSL 备份异常: $_" -ForegroundColor Red
    $stepSuccess = $false
}

# Check step 2 success
if (-not $stepSuccess) {
    Write-Host ""
    Write-Host "[WARN] 步骤 2 失败，但将继续检查后续步骤..." -ForegroundColor Yellow
} else {
    Write-Host ""
    Write-Host "[OK] 步骤 2 检查完成" -ForegroundColor Green
}
$stepSuccess = $true

Write-Host ""

# 3. Backup config files - 模拟
Write-Host "3. 检查配置文件备份..." -ForegroundColor Cyan
try {
    $configSource = "C:\opt\config\configuration.json"
    Write-Host "   检查配置文件: $configSource" -ForegroundColor Gray
    if (Test-Path $configSource) {
        $configBackup = Join-Path $BackupDir "configuration-$Date.json"
        Write-Host "   [OK] 配置文件存在" -ForegroundColor Green
        Write-Host "   [模拟] 将复制到: $configBackup" -ForegroundColor Cyan
        Write-Host "   [模拟] 命令: Copy-Item -Path `"$configSource`" -Destination `"$configBackup`" -Force" -ForegroundColor Gray
        Write-Host "   [DRY RUN] 实际备份操作已跳过" -ForegroundColor Magenta
        $stepSuccess = $true
    } else {
        Write-Host "   [WARN] 配置文件未找到: $configSource" -ForegroundColor Yellow
        $stepSuccess = $false
    }
} catch {
    $backupErrors += "配置文件备份异常: $_"
    Write-Host "   [FAIL] 配置文件备份异常: $_" -ForegroundColor Red
    $stepSuccess = $false
}

# Check step 3 success
if (-not $stepSuccess) {
    Write-Host ""
    Write-Host "[WARN] 步骤 3 失败，但将继续检查后续步骤..." -ForegroundColor Yellow
} else {
    Write-Host ""
    Write-Host "[OK] 步骤 3 检查完成" -ForegroundColor Green
}
$stepSuccess = $true

Write-Host ""

# 4. Backup database - 模拟
Write-Host "4. 检查数据库备份..." -ForegroundColor Cyan
try {
    $dbSource = "C:\opt\alarm_event.db"
    Write-Host "   检查数据库文件: $dbSource" -ForegroundColor Gray
    if (Test-Path $dbSource) {
        $dbBackup = Join-Path $BackupDir "alarm_event-$Date.db"
        $actualSize = (Get-Item $dbSource).Length / 1MB
        $sizeStr = [math]::Round($actualSize, 2)
        Write-Host "   [OK] 数据库文件存在 (当前大小: $sizeStr MB)" -ForegroundColor Green
        Write-Host "   [模拟] 将复制到: $dbBackup" -ForegroundColor Cyan
        Write-Host "   [模拟] 命令: Copy-Item -Path `"$dbSource`" -Destination `"$dbBackup`" -Force" -ForegroundColor Gray
        Write-Host "   [DRY RUN] 实际备份操作已跳过" -ForegroundColor Magenta
        $stepSuccess = $true
    } else {
        Write-Host "   [WARN] 数据库文件未找到: $dbSource" -ForegroundColor Yellow
        $stepSuccess = $false
    }
} catch {
    $backupErrors += "数据库备份异常: $_"
    Write-Host "   [FAIL] 数据库备份异常: $_" -ForegroundColor Red
    $stepSuccess = $false
}

# Check step 4 success
if (-not $stepSuccess) {
    Write-Host ""
    Write-Host "[WARN] 步骤 4 失败" -ForegroundColor Yellow
} else {
    Write-Host ""
    Write-Host "[OK] 步骤 4 检查完成" -ForegroundColor Green
}

Write-Host ""

# Summary
Write-Host "=== 空跑测试完成 ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "备份位置: $BackupDir" -ForegroundColor Yellow
Write-Host ""

if ($backupErrors.Count -eq 0) {
    Write-Host "[OK] 所有检查项通过！" -ForegroundColor Green
    Write-Host "   如果执行实际备份，所有步骤都应该成功完成。" -ForegroundColor Gray
} else {
    Write-Host "[WARN] 发现以下问题:" -ForegroundColor Yellow
    foreach ($err in $backupErrors) {
        Write-Host "  - $err" -ForegroundColor Red
    }
    Write-Host ""
    Write-Host "   建议在解决这些问题后再执行实际备份。" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "模拟备份文件列表 (如果执行实际备份):" -ForegroundColor Cyan
Write-Host "  - lpls-app-$Date.tar (Docker 镜像)" -ForegroundColor Gray
Write-Host "  - [wsl-distro]-$Date.tar (WSL 系统)" -ForegroundColor Gray
Write-Host "  - configuration-$Date.json (配置文件)" -ForegroundColor Gray
Write-Host "  - alarm_event-$Date.db (数据库)" -ForegroundColor Gray

Write-Host ""
Write-Host "Press any key to exit..." -ForegroundColor Yellow
pause
