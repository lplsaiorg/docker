# =============================================================================
# WSL 自动备份脚本
# 用法: .\backup-wsl.ps1 [-DistroName <名称>] [-BackupDir <目录>]
# =============================================================================

param(
    [string]$DistroName = "Ubuntu",
    [string]$BackupDir = "D:\WSL-Backups"
)

# 检查管理员权限
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "需要管理员权限！请以管理员身份运行 PowerShell" -ForegroundColor Red
    exit 1
}

# 创建备份目录
New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

# 生成备份文件名
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backupFile = Join-Path $BackupDir "$DistroName-backup-$timestamp.tar"

Write-Host ""
Write-Host "=== WSL 备份脚本 ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "发行版名称: $DistroName" -ForegroundColor Yellow
Write-Host "备份目录: $BackupDir" -ForegroundColor Yellow
Write-Host "备份文件: $backupFile" -ForegroundColor Yellow
Write-Host ""

# 检查发行版是否存在
$distros = wsl --list --quiet 2>&1
if ($distros -notmatch $DistroName) {
    Write-Host "错误: 未找到发行版 '$DistroName'" -ForegroundColor Red
    Write-Host "可用发行版:" -ForegroundColor Yellow
    wsl --list --verbose
    exit 1
}

# 停止 WSL（可选，但推荐）
Write-Host "停止 WSL..." -ForegroundColor Cyan
wsl --shutdown
Start-Sleep -Seconds 2

# 导出
Write-Host "正在导出 $DistroName..." -ForegroundColor Cyan
Write-Host "这可能需要几分钟，请耐心等待..." -ForegroundColor Yellow
Write-Host ""

$startTime = Get-Date
wsl --export $DistroName $backupFile
$endTime = Get-Date
$duration = ($endTime - $startTime).TotalSeconds

if ($LASTEXITCODE -eq 0 -and (Test-Path $backupFile)) {
    $fileSize = (Get-Item $backupFile).Length / 1GB
    Write-Host ""
    Write-Host "✓ 备份完成！" -ForegroundColor Green
    Write-Host "  文件大小: $([math]::Round($fileSize, 2)) GB" -ForegroundColor Green
    Write-Host "  耗时: $([math]::Round($duration, 1)) 秒" -ForegroundColor Green
    Write-Host "  文件路径: $backupFile" -ForegroundColor Green
    Write-Host ""
    Write-Host "提示: 可以使用压缩工具压缩备份文件以节省空间" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "按任意键退出..." -ForegroundColor Yellow
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
} else {
    Write-Host ""
    Write-Host "✗ 备份失败！" -ForegroundColor Red
    if (Test-Path $backupFile) {
        Remove-Item $backupFile -Force
    }
    Write-Host ""
    Write-Host "按任意键退出..." -ForegroundColor Yellow
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}
