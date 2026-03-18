#!/bin/bash
# 监控后端进程，崩溃时自动重启

LPLS_BIN="/mnt/c/Users/sunxike/Documents/docker/app/build-dbg/lpls"
CHECK_INTERVAL=5  # 每5秒检查一次
MAX_RESTARTS=10    # 最大重启次数
RESTART_COUNT=0

echo "========================================================"
echo "  后端监控脚本（崩溃时自动重启）"
echo "========================================================"
echo "检查间隔: ${CHECK_INTERVAL}秒"
echo "最大重启次数: ${MAX_RESTARTS}"
echo ""

while true; do
    # 检查进程是否存在
    if ! ps aux | grep -q "[l]pls.*8080"; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ❌ 后端进程不存在"
        
        if [ $RESTART_COUNT -ge $MAX_RESTARTS ]; then
            echo "[$(date '+%Y-%m-%d %H:%M:%S')] ❌ 达到最大重启次数，停止监控"
            exit 1
        fi
        
        RESTART_COUNT=$((RESTART_COUNT + 1))
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] 🔄 重启后端 (第 ${RESTART_COUNT} 次)..."
        
        # 查看崩溃日志
        if [ -f /tmp/lpls-startup.log ]; then
            echo "崩溃日志:"
            tail -5 /tmp/lpls-startup.log
        fi
        
        # 重启（使用快速重启脚本）
        bash /mnt/c/Users/sunxike/Documents/docker/auto-restart-backend.sh >/dev/null 2>&1
        
        sleep 3
        
        # 验证是否启动成功
        if ps aux | grep -q "[l]pls.*8080"; then
            echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✅ 后端已重启"
        else
            echo "[$(date '+%Y-%m-%d %H:%M:%S')] ❌ 重启失败"
        fi
    else
        # 检查 API 是否响应
        if ! curl -sf http://localhost:8080/get_run_status --max-time 2 >/dev/null 2>&1; then
            echo "[$(date '+%Y-%m-%d %H:%M:%S')] ⚠️  进程存在但 API 无响应"
        fi
    fi
    
    sleep $CHECK_INTERVAL
done
