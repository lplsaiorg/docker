# 监控应用退出原因的脚本
# 持续监控10分钟

$logFile = "C:\Users\sunxike\Documents\docker\opt\loc_and_aoi\trace.log"
$startTime = Get-Date
$monitorDuration = 600  # 10分钟 = 600秒
$checkInterval = 5     # 每5秒检查一次

Write-Host "=== Starting 10-minute log monitoring ===" -ForegroundColor Green
Write-Host "Start time: $startTime" -ForegroundColor Cyan
Write-Host "Log file: $logFile" -ForegroundColor Cyan
Write-Host ""

# 获取初始日志行数
$initialLines = 0
if (Test-Path $logFile) {
    $initialLines = (Get-Content $logFile -ErrorAction SilentlyContinue | Measure-Object -Line).Lines
}
Write-Host "Initial log lines: $initialLines" -ForegroundColor Cyan
Write-Host ""

$checkCount = 0
$maxChecks = [math]::Floor($monitorDuration / $checkInterval)

while ($checkCount -lt $maxChecks) {
    Start-Sleep -Seconds $checkInterval
    $checkCount++
    $elapsed = ((Get-Date) - $startTime).TotalSeconds
    
    # 检查进程状态
    $processStatus = wsl -u ubuntu -- bash -c "ps aux | grep -q '[l]pls' && echo 'running' || echo 'stopped'" 2>&1
    
    # 获取当前日志行数
    $currentLines = 0
    if (Test-Path $logFile) {
        $currentLines = (Get-Content $logFile -ErrorAction SilentlyContinue | Measure-Object -Line).Lines
    }
    $newLines = $currentLines - $initialLines
    
    # 显示状态
    $statusColor = if ($processStatus -match 'running') { 'Green' } else { 'Red' }
    $statusText = if ($processStatus -match 'running') { 'Running' } else { 'Stopped' }
    Write-Host "[$([math]::Floor($elapsed))s] $statusText - New lines: $newLines" -ForegroundColor $statusColor
    
    # 如果应用退出，立即分析日志
    if ($processStatus -match 'stopped') {
        Write-Host ""
        Write-Host "=== Application stopped, analyzing exit reason ===" -ForegroundColor Yellow
        break
    }
    
    # 检查是否有退出相关的日志
    if (Test-Path $logFile) {
        $exitLogs = Get-Content $logFile -ErrorAction SilentlyContinue | 
            Select-String -Pattern "All detector threads exited|SERVER STOPPED|Board\[.*\] exit|m_bIsStop.*true|signalHandler" |
            Select-Object -Last 5
        
        if ($exitLogs) {
            Write-Host ""
            Write-Host "Found exit-related logs:" -ForegroundColor Yellow
            $exitLogs | ForEach-Object { Write-Host "  $_" -ForegroundColor White }
        }
    }
}

Write-Host ""
Write-Host "=== Monitoring ended ===" -ForegroundColor Green
$totalTime = ((Get-Date) - $startTime).TotalSeconds
Write-Host "Total monitoring time: $([math]::Floor($totalTime)) seconds" -ForegroundColor Cyan
Write-Host ""

# 最终分析
Write-Host "=== Final Analysis ===" -ForegroundColor Cyan
Write-Host ""

# 检查进程状态
$finalStatus = wsl -u ubuntu -- bash -c "ps aux | grep -q '[l]pls' && echo 'running' || echo 'stopped'" 2>&1
Write-Host "Final status: $finalStatus" -ForegroundColor $(if ($finalStatus -match 'running') { 'Green' } else { 'Red' })

# 分析日志
if (Test-Path $logFile) {
    Write-Host ""
    Write-Host "Searching for exit-related logs..." -ForegroundColor Yellow
    
    $allLogs = Get-Content $logFile -ErrorAction SilentlyContinue
    $exitPatterns = @(
        "All detector threads exited",
        "SERVER STOPPED",
        "Board\[.*\] exit",
        "m_bIsStop.*true",
        "signalHandler",
        "\[DEBUG\].*exit",
        "\[DEBUG\].*stop"
    )
    
    foreach ($pattern in $exitPatterns) {
        $matches = $allLogs | Select-String -Pattern $pattern
        if ($matches) {
            Write-Host ""
            Write-Host "Found logs matching '$pattern':" -ForegroundColor Cyan
            $matches | Select-Object -Last 5 | ForEach-Object { Write-Host "  $_" -ForegroundColor White }
        }
    }
    
    # 显示最后50行日志
    Write-Host ""
    Write-Host "Last 50 lines of log:" -ForegroundColor Yellow
    $allLogs | Select-Object -Last 50 | ForEach-Object { Write-Host $_ }
}
