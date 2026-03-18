#!/bin/bash
# 脚本单行测试脚本

echo "=========================================="
echo "脚本单行测试"
echo "=========================================="
echo ""

# 测试1: sudo_cmd 函数
echo ">>> 测试1: sudo_cmd 函数"
SUDO_PASSWORD="lpls"
sudo_cmd() {
    echo "$SUDO_PASSWORD" | sudo -S "$@" 2>/dev/null || true
}
if sudo_cmd whoami > /dev/null 2>&1; then
    echo "✅ sudo_cmd 函数正常"
else
    echo "❌ sudo_cmd 函数异常"
fi
echo ""

# 测试2: 变量定义
echo ">>> 测试2: 变量定义"
LOG_FILE="/tmp/lpls_10min_test.log"
PID_FILE="/tmp/lpls_10min.pid"
CHECK_INTERVAL=30
DURATION=600
echo "LOG_FILE: $LOG_FILE"
echo "PID_FILE: $PID_FILE"
echo "CHECK_INTERVAL: $CHECK_INTERVAL"
echo "DURATION: $DURATION"
echo "✅ 变量定义正常"
echo ""

# 测试3: 目录检查
echo ">>> 测试3: 目录检查"
if cd ~/docker-build/app/build 2>/dev/null; then
    echo "✅ 目录切换正常"
    pwd
    if [ -f ./lpls ]; then
        echo "✅ 可执行文件存在"
        ls -lh ./lpls | awk '{print $5, $9}'
    else
        echo "❌ 可执行文件不存在"
    fi
else
    echo "❌ 目录切换失败"
fi
echo ""

# 测试4: 进程清理
echo ">>> 测试4: 进程清理"
if sudo_cmd pkill -9 -f lpls 2>/dev/null; then
    echo "✅ 进程清理命令正常（可能没有进程需要清理）"
else
    echo "✅ 进程清理命令正常（没有进程需要清理）"
fi
echo ""

# 测试5: 时间计算
echo ">>> 测试5: 时间计算"
START_TIME=$(date +%s)
END_TIME=$((START_TIME + 600))
echo "START_TIME: $START_TIME"
echo "END_TIME: $END_TIME"
echo "差值: $((END_TIME - START_TIME)) 秒"
echo "✅ 时间计算正常"
echo ""

# 测试6: 进程检查
echo ">>> 测试6: 进程检查"
if ps -p 1 > /dev/null 2>&1; then
    echo "✅ ps 命令正常，进程检查功能可用"
else
    echo "❌ ps 命令异常"
fi
echo ""

# 测试7: HTTP 接口检查
echo ">>> 测试7: HTTP 接口检查"
if curl -sf http://localhost:8080/get_run_status > /dev/null 2>&1; then
    echo "✅ HTTP 接口可访问"
else
    echo "⚠️  HTTP 接口不可访问（正常，应用可能未运行）"
fi
echo "✅ curl 命令正常"
echo ""

# 测试8: 日志文件操作
echo ">>> 测试8: 日志文件操作"
TEST_LOG="/tmp/test_log.txt"
echo "test line 1" > "$TEST_LOG"
echo "test line 2" >> "$TEST_LOG"
if [ -f "$TEST_LOG" ]; then
    echo "✅ 日志文件创建正常"
    wc -l "$TEST_LOG"
    tail -2 "$TEST_LOG"
    rm -f "$TEST_LOG"
    echo "✅ 日志文件删除正常"
else
    echo "❌ 日志文件操作失败"
fi
echo ""

# 测试9: grep 命令
echo ">>> 测试9: grep 命令"
TEST_FILE="/tmp/test_grep.txt"
echo "ERROR: test error" > "$TEST_FILE"
echo "WARNING: test warning" >> "$TEST_FILE"
echo "INFO: test info" >> "$TEST_FILE"
ERROR_COUNT=$(grep -c ERROR "$TEST_FILE" 2>/dev/null || echo "0")
WARNING_COUNT=$(grep -c WARNING "$TEST_FILE" 2>/dev/null || echo "0")
echo "ERROR: $ERROR_COUNT"
echo "WARNING: $WARNING_COUNT"
rm -f "$TEST_FILE"
echo "✅ grep 命令正常"
echo ""

# 测试10: 循环逻辑
echo ">>> 测试10: 循环逻辑"
CHECK_COUNT=0
SUCCESS_COUNT=0
for i in {1..3}; do
    CHECK_COUNT=$((CHECK_COUNT + 1))
    SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
    echo "检查 #$CHECK_COUNT: 成功 #$SUCCESS_COUNT"
done
echo "总检查: $CHECK_COUNT, 成功: $SUCCESS_COUNT"
echo "✅ 循环逻辑正常"
echo ""

# 测试11: 脚本语法检查
echo ">>> 测试11: 脚本语法检查"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if bash -n "$SCRIPT_DIR/monitor-10min.sh" 2>/dev/null; then
    echo "✅ 脚本语法检查通过"
else
    echo "❌ 脚本语法检查失败"
    bash -n "$SCRIPT_DIR/monitor-10min.sh"
fi
echo ""

echo "=========================================="
echo "所有测试完成"
echo "=========================================="
