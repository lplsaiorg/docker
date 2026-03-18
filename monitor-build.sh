#!/bin/bash
# 监控 Docker 构建进度

LOG_FILE="/tmp/docker-build.log"

echo "=========================================="
echo "监控 Docker 构建进度"
echo "=========================================="
echo ""

if [ ! -f "$LOG_FILE" ]; then
    echo "⚠️  构建日志文件不存在: $LOG_FILE"
    echo "构建可能尚未开始或已完成"
    exit 1
fi

echo "构建日志文件: $LOG_FILE"
echo "文件大小: $(du -h "$LOG_FILE" | cut -f1)"
echo ""

# 显示最后 30 行
echo "最新构建输出:"
echo "----------------------------------------"
tail -30 "$LOG_FILE"
echo "----------------------------------------"
echo ""

# 检查是否完成
if grep -q "Successfully tagged lpls-app:latest" "$LOG_FILE"; then
    echo "✅ 构建成功完成！"
    echo ""
    echo "验证构建结果:"
    docker run --rm lpls-app:latest ls -lh /opt/lib/libalgo_lib_*.so 2>/dev/null || echo "检查算法库文件..."
    echo ""
elif grep -q "ERROR\|error\|failed" "$LOG_FILE" | tail -5; then
    echo "⚠️  构建过程中可能有错误，请查看日志"
    echo ""
else
    echo "⏳ 构建仍在进行中..."
    echo ""
    echo "实时监控命令:"
    echo "  tail -f $LOG_FILE"
    echo ""
fi
