# =============================================================================
# 执行备份空跑测试（不需要管理员权限）
# 用法: .\run-backup-dryrun.ps1
# =============================================================================

# 获取脚本目录
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$dryrunScript = Join-Path $scriptDir "backup-lpls-project-dryrun.ps1"

Write-Host ""
Write-Host "=== 开始执行备份空跑测试 ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "注意: 这是空跑测试，不会实际执行备份操作" -ForegroundColor Magenta
Write-Host ""

# 执行空跑测试脚本
& $dryrunScript

Write-Host ""
Write-Host "空跑测试完成！按任意键退出..." -ForegroundColor Green
pause
