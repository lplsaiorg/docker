#!/bin/bash
# 启动后端服务脚本

set -e

# sudo 密码（自动输入）
SUDO_PASSWORD="lpls"

# sudo 包装函数（自动输入密码）
sudo_cmd() {
    echo "$SUDO_PASSWORD" | sudo -S "$@" 2>/dev/null || true
}

echo "=========================================="
echo "启动后端服务"
echo "=========================================="
echo ""

# 1. 清理旧进程
echo ">>> 清理旧进程..."
sudo_cmd pkill -9 -f lpls
sleep 2

# 2. 切换到 loc_and_aoi
echo ">>> 切换到 loc_and_aoi..."
cd /mnt/c/Users/sunxike/Documents/docker
bash switch-algo-lib.sh loc_and_aoi > /dev/null 2>&1
echo "✅ 配置已切换"
echo ""

# 3. 启动应用
echo ">>> 启动后端服务..."
cd ~/docker-build/app/build || {
    echo "❌ 错误: 无法切换到 ~/docker-build/app/build 目录"
    exit 1
}

export LD_LIBRARY_PATH=/opt/lib:$LD_LIBRARY_PATH

# 检查可执行文件是否存在
if [ ! -f ./lpls ]; then
    echo "❌ 错误: 可执行文件 ./lpls 不存在"
    exit 1
fi

# 启动应用
nohup ./lpls -p 8080 -c mock -l 4 -o 0 > /tmp/lpls_backend.log 2>&1 &
LPLS_PID=$!
echo "后端 PID: $LPLS_PID"
echo ""

# 4. 等待应用启动
echo ">>> 等待应用启动..."
sleep 5

# 5. 检查应用是否启动成功
if ! ps -p $LPLS_PID > /dev/null 2>&1; then
    echo "❌ 后端启动失败"
    echo "错误日志:"
    tail -20 /tmp/lpls_backend.log
    exit 1
fi

echo "✅ 后端已启动"
echo ""

# 6. 检查 HTTP 接口
echo ">>> 检查 HTTP 接口..."
for i in {1..10}; do
    if curl -sf http://127.0.0.1:8080/get_run_status > /dev/null 2>&1; then
        echo "✅ HTTP 接口可访问"
        break
    else
        if [ $i -eq 10 ]; then
            echo "⚠️  HTTP 接口暂不可访问（可能还在初始化）"
        else
            sleep 1
        fi
    fi
done
echo ""

# 7. 显示算法库加载日志
echo ">>> 算法库加载日志:"
grep -E "(AlgoLibFactory|Successfully created|loc_and_aoi)" /tmp/lpls_backend.log | head -5 || echo "（日志可能还在写入）"
echo ""

echo "=========================================="
echo "后端服务启动完成"
echo "=========================================="
echo "PID: $LPLS_PID"
echo "日志: /tmp/lpls_backend.log"
echo "API: http://localhost:8080/get_run_status"
echo ""
