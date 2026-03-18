# =============================================================================
# fix-port.ps1 — 将 WSL localhost:8080 转发到 Windows localhost:8080
# 需要以【管理员】身份运行
# 用法: powershell -ExecutionPolicy Bypass -File fix-port.ps1
# =============================================================================

$Port = 8080

# 获取 WSL 的当前 IP（每次重启可能变化）
$WslIp = (wsl -u ubuntu -- bash -c "ip addr show eth0 | grep 'inet ' | awk '{print \$2}' | cut -d/ -f1").Trim()

if (-not $WslIp) {
    Write-Host "❌ 无法获取 WSL IP，请确认 WSL 已启动" -ForegroundColor Red
    exit 1
}

Write-Host "WSL IP: $WslIp" -ForegroundColor Cyan

# 删除旧规则
netsh interface portproxy delete v4tov4 listenaddress=0.0.0.0 listenport=$Port 2>$null | Out-Null
netsh interface portproxy delete v4tov4 listenaddress=127.0.0.1 listenport=$Port 2>$null | Out-Null

# 添加新转发规则（监听所有地址，方便局域网也能访问）
netsh interface portproxy add v4tov4 `
    listenaddress=0.0.0.0 `
    listenport=$Port `
    connectaddress=$WslIp `
    connectport=$Port

# 开放防火墙（首次需要）
$ruleName = "WSL2-lpls-$Port"
if (-not (Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -DisplayName $ruleName `
        -Direction Inbound `
        -Protocol TCP `
        -LocalPort $Port `
        -Action Allow | Out-Null
    Write-Host "✅ 防火墙规则已添加: $ruleName" -ForegroundColor Green
}

# 验证
Write-Host ""
Write-Host "=== 转发规则 ===" -ForegroundColor Yellow
netsh interface portproxy show all

Write-Host ""
Write-Host "=== 连通性测试 ===" -ForegroundColor Yellow
try {
    $resp = Invoke-WebRequest -Uri "http://localhost:$Port/get_run_status" -TimeoutSec 3 -UseBasicParsing
    Write-Host "✅ http://localhost:$Port 访问成功！HTTP $($resp.StatusCode)" -ForegroundColor Green
} catch {
    Write-Host "⚠️  测试失败（容器可能尚未就绪）: $_" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "现在可以访问:" -ForegroundColor Green
Write-Host "  http://localhost:$Port/get_run_status" -ForegroundColor White
Write-Host "  http://localhost:$Port" -ForegroundColor White
