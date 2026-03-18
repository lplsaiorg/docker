#!/bin/bash
# 检查 split_hid 运行状态

echo "=========================================="
echo "split_hid 运行状态检查"
echo "=========================================="
echo ""

# 检查进程
LPLS_PID=$(ps aux | grep -E '[^a-z]lpls[^a-z]' | grep -v grep | awk '{print $2}' | head -1)
if [ -n "$LPLS_PID" ]; then
    echo "✓ 应用正在运行 (PID: $LPLS_PID)"
    ps aux | grep -E '[^a-z]lpls[^a-z]' | grep -v grep | head -1
else
    echo "✗ 应用未运行"
fi

echo ""
echo "端口监听:"
if netstat -tlnp 2>/dev/null | grep -q ':8080'; then
    echo "  ✓ 端口 8080 正在监听"
    netstat -tlnp 2>/dev/null | grep ':8080' | head -1
else
    echo "  ✗ 端口 8080 未监听"
fi

echo ""
echo "API 测试:"
API_RESPONSE=$(curl -s -w "\nHTTP_CODE:%{http_code}" http://localhost:8080/get_run_status 2>/dev/null || echo "ERROR")
if echo "$API_RESPONSE" | grep -q "HTTP_CODE:200"; then
    echo "  ✓ API 响应正常"
    echo "$API_RESPONSE" | grep -v "HTTP_CODE" | head -3
else
    echo "  ✗ API 无响应或错误"
fi

echo ""
echo "日志文件:"
LOG_FILE="/mnt/c/Users/sunxike/Documents/docker/opt/split_hid/trace.log"
if [ -f "$LOG_FILE" ]; then
    echo "  ✓ 日志文件存在"
    echo "  大小: $(ls -lh "$LOG_FILE" | awk '{print $5}')"
    echo ""
    echo "  最新日志 (最后 10 行):"
    echo "  ----------------------------------------"
    tail -10 "$LOG_FILE" | sed 's/^/  /'
else
    echo "  ✗ 日志文件不存在"
fi

echo ""
echo "=========================================="
