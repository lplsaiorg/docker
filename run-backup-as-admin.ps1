# =============================================================================
# 自动请求管理员权限并执行备份
# 用法: .\run-backup-as-admin.ps1 [wsl|project]
# =============================================================================

param(
    [string]$BackupType = "project"  # wsl 或 project
)

# 检查是否已经是管理员
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")

if (-NOT $isAdmin) {
    Write-Host "正在请求管理员权限..." -ForegroundColor Yellow
    Write-Host "请在弹出的 UAC 对话框中点击 '是'" -ForegroundColor Yellow
    Write-Host ""
    
    # 获取当前脚本目录
    $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
    
    # 根据备份类型选择脚本
    if ($BackupType -eq "wsl") {
        $backupScript = Join-Path $scriptDir "backup-wsl.ps1"
    } else {
        $backupScript = Join-Path $scriptDir "backup-lpls-project.ps1"
    }
    
    # 使用 Start-Process 以管理员身份运行
    try {
        # 使用 -NoExit 保持窗口打开，方便查看输出
        Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -NoExit -File `"$backupScript`"" -Wait
    } catch {
        Write-Host "用户取消了管理员权限请求，备份已取消" -ForegroundColor Red
        exit 1
    }
} else {
    # 已经是管理员，直接执行
    $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
    
    if ($BackupType -eq "wsl") {
        $backupScript = Join-Path $scriptDir "backup-wsl.ps1"
        Write-Host "执行 WSL 备份..." -ForegroundColor Cyan
    } else {
        $backupScript = Join-Path $scriptDir "backup-lpls-project.ps1"
        Write-Host "执行完整项目备份..." -ForegroundColor Cyan
    }
    
    & $backupScript
}
