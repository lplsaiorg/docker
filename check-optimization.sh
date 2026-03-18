#!/bin/bash
# 检查优化效果

TRACE_LOG="${1:-/mnt/c/opt/trace.log}"

echo "========================================================"
echo "  优化效果检查"
echo "========================================================"
echo ""

# 检查 TBB 环境变量
echo "=== 1. TBB 配置检查 ==="
if docker exec lpls env | grep -q "TBB_NUM_THREADS=8"; then
    echo "  ✅ TBB_NUM_THREADS=8 已设置"
else
    echo "  ❌ TBB_NUM_THREADS 未设置"
fi
echo ""

# 分析 draw board 时间
echo "=== 2. draw board 时间分析（最近 30 次）==="
grep "draw board time cost" "$TRACE_LOG" | tail -30 | \
    sed 's/.*: //' | sed 's/ seconds//' | \
    awk '{
        val=$1*1000;
        sum+=val; sumsq+=val*val; n++;
        if(val>max || n==1) max=val;
        if(val<min || n==1) min=val;
    } END {
        if(n>0) {
            avg=sum/n;
            stddev=sqrt((sumsq/n)-(avg*avg));
            cv=(stddev/avg)*100;
            printf "  样本数: %d\n", n;
            printf "  范围: %.1f-%.1fms\n", min, max;
            printf "  平均值: %.1fms\n", avg;
            printf "  标准差: %.1fms\n", stddev;
            printf "  变异系数: %.1f%%\n", cv;
            printf "  波动幅度: %.1fms\n", max-min;
        }
    }'
echo ""

# 按 Board 分析
echo "=== 3. 各 Board 处理时间（最近 20 次）==="
for board in 0 1 2 3; do
    echo ""
    echo "Board[$board]:"
    grep "Detector \[$board\] Time: total detect time cost except for getting image" "$TRACE_LOG" | tail -20 | \
        sed 's/.*: //' | sed 's/ seconds//' | \
        awk -v b=$board '{
            val=$1*1000;
            sum+=val; n++;
            if(val>max || n==1) max=val;
            if(val<min || n==1) min=val;
        } END {
            if(n>0) {
                avg=sum/n;
                printf "  样本数: %d\n", n;
                printf "  范围: %.1f-%.1fms\n", min, max;
                printf "  平均值: %.1fms\n", avg;
                printf "  波动: %.1fms\n", max-min;
            }
        }'
done

echo ""
echo "========================================================"
echo "  优化建议"
echo "========================================================"
echo ""
echo "如果波动仍然较大，可以尝试："
echo "  1. 增加 TBB 线程数: LPLS_TBB_THREADS=12 bash docker-run.sh"
echo "  2. 减少 TBB 线程数: LPLS_TBB_THREADS=6 bash docker-run.sh"
echo "  3. 限制 CPU 核心数: 在 docker-run.sh 中添加 --cpus=\"16\""
echo ""
