Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "自动编译并运行 split_hid" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

# 步骤 1: 编译
Write-Host "[1/4] 开始编译..." -ForegroundColor Yellow
$buildResult = wsl bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash build.sh 2>&1"
if ($LASTEXITCODE -eq 0) {
    Write-Host "✓ 编译完成" -ForegroundColor Green
} else {
    Write-Host "✗ 编译失败" -ForegroundColor Red
    Write-Host $buildResult
    exit 1
}

Write-Host ""

# 步骤 2: 检查可执行文件
Write-Host "[2/4] 检查编译结果..." -ForegroundColor Yellow
$exeCheck = wsl bash -c "cd /mnt/c/Users/sunxike/Documents/docker && if [ -f app/build/lpls ]; then ls -lh app/build/lpls; else echo 'NOT_FOUND'; fi"
if ($exeCheck -match "NOT_FOUND") {
    Write-Host "✗ 可执行文件不存在" -ForegroundColor Red
    exit 1
} else {
    Write-Host "✓ 可执行文件存在" -ForegroundColor Green
    Write-Host $exeCheck
}

Write-Host ""

# 步骤 3: 切换算法库
Write-Host "[3/4] 切换到 split_hid 算法库..." -ForegroundColor Yellow
$switchResult = wsl bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash switch-algo-lib.sh split_hid 2>&1"
if ($LASTEXITCODE -eq 0) {
    Write-Host "✓ 算法库切换完成" -ForegroundColor Green
} else {
    Write-Host "✗ 算法库切换失败" -ForegroundColor Red
    Write-Host $switchResult
}

Write-Host ""

# 步骤 4: 运行
Write-Host "[4/4] 启动 split_hid..." -ForegroundColor Yellow
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "应用正在启动，日志将显示在下方..." -ForegroundColor Green
Write-Host "按 Ctrl+C 停止应用" -ForegroundColor Yellow
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

# 在新窗口中运行，这样可以看到实时输出
Start-Process wsl -ArgumentList "bash", "-c", "cd /mnt/c/Users/sunxike/Documents/docker && bash run-local-debug.sh split_hid" -NoNewWindow

Write-Host ""
Write-Host "应用已在后台启动" -ForegroundColor Green
Write-Host "查看日志: wsl bash -c 'tail -f /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/trace.log'" -ForegroundColor Yellow
Write-Host "测试 API: curl http://localhost:8080/get_run_status" -ForegroundColor Yellow
