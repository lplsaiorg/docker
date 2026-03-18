Write-Host "检查容器状态..." -ForegroundColor Cyan
$container = docker ps -a --filter name=lpls --format "{{.Names}}|{{.Status}}|{{.CreatedAt}}" 2>&1

if ($container -and $container -ne "") {
    Write-Host "容器信息:" -ForegroundColor Green
    $container
    Write-Host ""
    
    $running = docker ps --filter name=lpls --format "{{.Names}}" 2>&1
    if ($running -and $running -ne "") {
        Write-Host "✓ 容器正在运行" -ForegroundColor Green
        Write-Host ""
        Write-Host "查看日志: docker logs -f lpls" -ForegroundColor Yellow
        Write-Host "API 地址: http://localhost:8080/get_run_status" -ForegroundColor Yellow
    } else {
        Write-Host "✗ 容器已停止" -ForegroundColor Red
        Write-Host ""
        Write-Host "启动容器: wsl bash docker-run.sh split_hid" -ForegroundColor Yellow
    }
} else {
    Write-Host "✗ 容器不存在" -ForegroundColor Red
    Write-Host ""
    Write-Host "启动容器: wsl bash docker-run.sh split_hid" -ForegroundColor Yellow
}
