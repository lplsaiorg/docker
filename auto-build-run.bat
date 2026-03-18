@echo off
chcp 65001 >nul
echo ==========================================
echo 自动编译并运行 split_hid
echo ==========================================
echo.

echo [1/4] 开始编译...
wsl bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash build.sh"
if %errorlevel% neq 0 (
    echo 编译失败！
    pause
    exit /b 1
)
echo ✓ 编译完成
echo.

echo [2/4] 检查编译结果...
wsl bash -c "cd /mnt/c/Users/sunxike/Documents/docker && if [ -f app/build/lpls ]; then ls -lh app/build/lpls; else echo 'NOT_FOUND'; fi" | findstr /v "NOT_FOUND" >nul
if %errorlevel% neq 0 (
    echo ✗ 可执行文件不存在
    pause
    exit /b 1
)
echo ✓ 可执行文件存在
echo.

echo [3/4] 切换到 split_hid 算法库...
wsl bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash switch-algo-lib.sh split_hid"
if %errorlevel% neq 0 (
    echo ✗ 算法库切换失败
    pause
    exit /b 1
)
echo ✓ 算法库切换完成
echo.

echo [4/4] 启动 split_hid...
echo ==========================================
echo 应用正在启动...
echo 按 Ctrl+C 停止应用
echo ==========================================
echo.

wsl bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash run-local-debug.sh split_hid"

pause
