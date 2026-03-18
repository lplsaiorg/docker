#!/bin/bash
# 实时查看 trace.log 日志（解决 WSL2 Windows 文件系统同步延迟问题）
# 
# 使用方法：
#   在 WSL 中：bash tail-trace-log.sh [算法类型]
#   在 PowerShell 中：wsl -d lpls_prod -- bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash tail-trace-log.sh [算法类型]"

set -euo pipefail

ALGO_TYPE="${1:-split_hid}"
CONTAINER_NAME="${LPLS_CONTAINER:-lpls}"

echo "=========================================="
echo "  实时查看 lpls 容器日志"
echo "=========================================="
echo ""
echo "容器名称: $CONTAINER_NAME"
echo "算法类型: $ALGO_TYPE"
echo ""
echo "提示："
echo "  - 按 Ctrl+C 退出"
echo "  - 日志文件在容器内: /opt/trace.log"
echo "  - 宿主机路径: /mnt/c/Users/sunxike/Documents/docker/opt/${ALGO_TYPE}/trace.log"
echo ""

# 检查容器是否运行
if ! docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "错误: 容器 $CONTAINER_NAME 未运行"
    echo "请先启动容器："
    echo "  在 WSL 中：bash docker-run.sh $ALGO_TYPE"
    echo "  在 PowerShell 中：wsl -d lpls_prod -- bash -c \"cd /mnt/c/Users/sunxike/Documents/docker && bash docker-run.sh $ALGO_TYPE\""
    exit 1
fi

# 方法1：直接在容器内查看（推荐，无延迟）
echo "[方法1] 在容器内实时查看日志（推荐，无延迟）..."
echo "----------------------------------------"

# 检查是否为交互式终端
if [ -t 0 ] && [ -t 1 ]; then
    # 交互式终端，使用 -it
    docker exec -it "$CONTAINER_NAME" tail -f /opt/trace.log
else
    # 非交互式终端，使用 -i（去掉 -t）
    echo "注意：非交互式环境，使用非 TTY 模式"
    docker exec -i "$CONTAINER_NAME" tail -f /opt/trace.log
fi
