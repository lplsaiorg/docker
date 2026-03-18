# =============================================================================
# 直接执行备份（需要手动以管理员身份运行 PowerShell）
# 用法: 以管理员身份运行 PowerShell，然后执行: .\run-backup-direct.ps1
# =============================================================================

# 检查管理员权限
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")

if (-NOT $isAdmin) {
    Write-Host "错误: 需要管理员权限！" -ForegroundColor Red
    Write-Host ""
    Write-Host "请按以下步骤操作:" -ForegroundColor Yellow
    Write-Host "  1. 按 Win+X，选择 'Windows PowerShell (管理员)'" -ForegroundColor White
    Write-Host "  2. 执行: cd C:\Users\sunxike\Documents\docker" -ForegroundColor White
    Write-Host "  3. 执行: .\backup-lpls-project.ps1" -ForegroundColor White
    Write-Host ""
    Write-Host "或者使用自动请求权限的脚本:" -ForegroundColor Yellow
    Write-Host "  .\run-backup-as-admin.ps1" -ForegroundColor White
    Write-Host ""
    pause
    exit 1
}

# 获取脚本目录
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$backupScript = Join-Path $scriptDir "backup-lpls-project.ps1"

Write-Host ""
Write-Host "=== 开始执行完整项目备份 ===" -ForegroundColor Cyan
Write-Host ""

# 执行备份脚本
& $backupScript

Write-Host ""
Write-Host "备份完成！按任意键退出..." -ForegroundColor Green
pause
