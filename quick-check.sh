#!/bin/bash
# 快速检查优化效果

LOG_FILE="${1:-/mnt/c/opt/trace.log}"

echo "========================================================="
echo "  优化效果快速检查"
echo "========================================================="
echo ""

# 检查容器状态
echo "=== 容器状态 ==="
docker ps --filter name=lpls --format "  容器: {{.Names}}\n  状态: {{.Status}}\n  运行时间: {{.RunningFor}}"
echo ""

# 检查 TBB 配置
echo "=== TBB 配置 ==="
if docker exec lpls env | grep -q "TBB_NUM_THREADS=8"; then
    echo "  ✅ TBB_NUM_THREADS=8 已设置"
else
    echo "  ❌ TBB_NUM_THREADS 未设置"
fi
echo ""

# 检查日志文件
echo "=== 日志文件 ==="
if [ -f "$LOG_FILE" ]; then
    SIZE=$(ls -lh "$LOG_FILE" 2>/dev/null | awk '{print $5}')
    LINES=$(wc -l < "$LOG_FILE" 2>/dev/null)
    echo "  文件: $LOG_FILE"
    echo "  大小: $SIZE"
    echo "  行数: $LINES"
else
    echo "  ⚠️  日志文件不存在: $LOG_FILE"
fi
echo ""

# 分析 draw board 时间
echo "=== draw board 时间分析（最近 50 次）==="
DRAW_COUNT=$(grep -c "draw board time cost" "$LOG_FILE" 2>/dev/null || echo "0")
if [ "$DRAW_COUNT" -gt 0 ]; then
    grep "draw board time cost" "$LOG_FILE" 2>/dev/null | tail -50 | \
        sed 's/.*: //' | \
        awk '{
            # 处理两种格式: "0.0781135 seconds" 或 "1.53337ms"
            if ($0 ~ /seconds/) {
                val = $1 * 1000;  # 秒转毫秒
            } else if ($0 ~ /ms/) {
                val = $1;  # 已经是毫秒
            } else {
                val = $1;  # 默认当作毫秒
            }
            sum+=val; n++;
            if(val>max || n==1) max=val;
            if(val<min || n==1) min=val;
        } END {
            if(n>0) {
                avg=sum/n;
                printf "  样本数: %d\n", n;
                printf "  范围: %.1f-%.1fms\n", min, max;
                printf "  平均值: %.1fms\n", avg;
                printf "  波动幅度: %.1fms\n", max-min;
                if(avg > 0) {
                    cv=((max-min)/avg)*100;
                    printf "  变异系数: %.1f%%\n", cv;
                }
            }
        }'
else
    echo "  ⏳ 等待数据生成..."
    echo "  建议: 等待 5-10 分钟让应用处理数据"
fi
echo ""

# 显示最新几条 draw board 日志
echo "=== 最新 draw board 日志（最后 5 条）==="
grep "draw board time cost" "$LOG_FILE" 2>/dev/null | tail -5 | \
    sed 's/.*Detector \[\([0-9]\)\].*: /Board[\1]: /' | \
    sed 's/ seconds/ms/' | \
    awk '{printf "  %s\n", $0}'
if [ "$DRAW_COUNT" -eq 0 ]; then
    echo "  （暂无数据）"
fi
echo ""

echo "========================================================="
echo "  实时监控命令:"
echo "  tail -f $LOG_FILE | grep 'draw board'"
echo "========================================================="
