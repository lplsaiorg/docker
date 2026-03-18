#!/bin/bash
# 10分钟稳定性测试监控脚本

# 注意：不使用 set -e，因为某些命令（如 pkill）可能失败但不应该退出脚本

# sudo 密码（自动输入）
SUDO_PASSWORD="lpls"

# sudo 包装函数（自动输入密码）
sudo_cmd() {
    echo "$SUDO_PASSWORD" | sudo -S "$@" 2>/dev/null || true
}

LOG_FILE="/tmp/lpls_10min_test.log"
PID_FILE="/tmp/lpls_10min.pid"
CHECK_INTERVAL=30  # 每30秒检查一次
DURATION=600        # 10分钟 = 600秒

echo "=========================================="
echo "10分钟稳定性测试监控"
echo "=========================================="
echo ""

# 1. 清理旧进程
echo ">>> 清理旧进程..."
sudo_cmd pkill -9 -f lpls
sudo_cmd pkill -9 -f monitor-10min
sleep 2

# 2. 启动应用
echo ">>> 启动应用..."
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

nohup ./lpls -p 8080 -c mock -l 4 -o 0 > "$LOG_FILE" 2>&1 &
LPLS_PID=$!
echo "$LPLS_PID" > "$PID_FILE"
echo "应用 PID: $LPLS_PID"

# 3. 等待应用启动
echo ">>> 等待应用启动..."
sleep 5

# 4. 检查应用是否启动成功
if ! ps -p $LPLS_PID > /dev/null 2>&1; then
    echo "❌ 应用启动失败"
    echo "错误日志:"
    tail -20 "$LOG_FILE"
    exit 1
fi

echo "✅ 应用已启动"
echo ""

# 5. 检查 HTTP 接口
if curl -sf http://localhost:8080/get_run_status > /dev/null 2>&1; then
    echo "✅ HTTP 接口可访问"
else
    echo "⚠️  HTTP 接口暂不可访问（可能还在初始化）"
fi
echo ""

# 6. 显示算法库加载日志
echo ">>> 算法库加载日志:"
grep -E "(AlgoLibFactory|Successfully created|loc_and_aoi)" "$LOG_FILE" | head -5 || echo "（日志可能还在写入）"
echo ""

# 7. 开始监控
echo "=========================================="
echo "开始监控（每${CHECK_INTERVAL}秒检查一次，持续${DURATION}秒）"
echo "=========================================="
echo ""

START_TIME=$(date +%s)
END_TIME=$((START_TIME + DURATION))
CHECK_COUNT=0
SUCCESS_COUNT=0
FAIL_COUNT=0

while [ $(date +%s) -lt $END_TIME ]; do
    CHECK_COUNT=$((CHECK_COUNT + 1))
    CURRENT_TIME=$(date '+%Y-%m-%d %H:%M:%S')
    ELAPSED=$((CHECK_COUNT * CHECK_INTERVAL))
    
    # 检查进程
    if ps -p $LPLS_PID > /dev/null 2>&1; then
        STATUS="运行中"
        # 检查 HTTP 接口
        if curl -sf http://localhost:8080/get_run_status > /dev/null 2>&1; then
            HTTP_STATUS="HTTP正常"
            SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
        else
            HTTP_STATUS="HTTP异常"
            FAIL_COUNT=$((FAIL_COUNT + 1))
        fi
        echo "[$CURRENT_TIME] 检查 #$CHECK_COUNT (已运行 ${ELAPSED}秒): ✅ $STATUS | $HTTP_STATUS"
    else
        STATUS="已退出"
        FAIL_COUNT=$((FAIL_COUNT + 1))
        echo "[$CURRENT_TIME] 检查 #$CHECK_COUNT: ❌ $STATUS"
        echo ""
        echo "应用已退出，停止监控"
        break
    fi
    
    sleep $CHECK_INTERVAL
done

echo ""
echo "=========================================="
echo "监控完成"
echo "=========================================="
echo "总检查次数: $CHECK_COUNT"
echo "成功次数: $SUCCESS_COUNT"
echo "失败次数: $FAIL_COUNT"
echo ""

# 8. 最终状态检查
echo ">>> 最终状态检查..."
if ps -p $LPLS_PID > /dev/null 2>&1; then
    echo "✅ 应用仍在运行 (PID: $LPLS_PID)"
    
    # HTTP 接口测试
    if curl -sf http://localhost:8080/get_run_status > /dev/null 2>&1; then
        echo "✅ HTTP 接口可访问"
    else
        echo "⚠️  HTTP 接口不可访问"
    fi
else
    echo "❌ 应用已退出"
fi
echo ""

# 9. 错误日志统计
echo ">>> 错误日志统计:"
ERROR_COUNT=$(grep -c ERROR "$LOG_FILE" 2>/dev/null || echo "0")
WARNING_COUNT=$(grep -c WARNING "$LOG_FILE" 2>/dev/null || echo "0")
CRITICAL_COUNT=$(grep -c CRITICAL "$LOG_FILE" 2>/dev/null || echo "0")

echo "ERROR: $ERROR_COUNT"
echo "WARNING: $WARNING_COUNT"
echo "CRITICAL: $CRITICAL_COUNT"
echo ""

# 10. 显示最新日志
echo ">>> 最新日志（最后20行）:"
tail -20 "$LOG_FILE"
echo ""

# 11. 算法库使用情况
echo ">>> 算法库使用情况:"
grep -E "(AlgoLibFactory|Creating|Successfully|algorithm library type)" "$LOG_FILE" | tail -5 || echo "（无相关日志）"
echo ""

echo "=========================================="
echo "测试完成"
echo "=========================================="
echo "日志文件: $LOG_FILE"
echo "PID 文件: $PID_FILE"
echo ""
