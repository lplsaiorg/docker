#!/bin/bash
# Docker 镜像备份脚本
# 将 lpls-app:latest 镜像备份到指定目录

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# 支持通过参数或环境变量指定算法类型，默认从当前算法库符号链接推断
ALGO_TYPE="${1:-}"
if [ -z "$ALGO_TYPE" ]; then
    # 从当前算法库符号链接推断
    CURRENT_LIB=$(readlink -f /opt/lib/libalgo_lib.so 2>/dev/null || echo "")
    if [[ "$CURRENT_LIB" == *"whole_hid"* ]]; then
        ALGO_TYPE="whole_hid"
    elif [[ "$CURRENT_LIB" == *"split_hid"* ]]; then
        ALGO_TYPE="split_hid"
    elif [[ "$CURRENT_LIB" == *"loc"* ]]; then
        ALGO_TYPE="loc_and_aoi"
    else
        ALGO_TYPE="loc_and_aoi"  # 默认
    fi
fi
BACKUP_DIR="${SCRIPT_DIR}/opt/${ALGO_TYPE}"
# 从备份目录路径中提取最后一部分（算法类型）
ALGO_TYPE=$(basename "$BACKUP_DIR")
IMAGE_NAME="lpls-app:latest"
BACKUP_FILE="${BACKUP_DIR}/lpls-app-latest-${ALGO_TYPE}.tar"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE_WITH_TIME="${BACKUP_DIR}/lpls-app-latest-${ALGO_TYPE}-${TIMESTAMP}.tar"

# 颜色输出
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo ""
echo "=================================================="
echo "  Docker 镜像备份"
echo "=================================================="
echo ""

# 检查镜像是否存在
echo -e "${CYAN}[INFO]${NC} 检查镜像..."
if ! docker images "$IMAGE_NAME" --format "{{.Repository}}:{{.Tag}}" | grep -q "$IMAGE_NAME"; then
    echo -e "${YELLOW}[WARN]${NC} 镜像 $IMAGE_NAME 不存在"
    exit 1
fi

IMAGE_SIZE=$(docker images "$IMAGE_NAME" --format "{{.Size}}")
echo -e "${GREEN}[OK]${NC}   镜像存在: $IMAGE_NAME ($IMAGE_SIZE)"
echo ""

# 创建备份目录
echo -e "${CYAN}[INFO]${NC} 创建备份目录..."
mkdir -p "$BACKUP_DIR"
echo -e "${GREEN}[OK]${NC}   备份目录: $BACKUP_DIR"
echo ""

# 导出镜像
echo -e "${CYAN}[INFO]${NC} 开始导出镜像..."
echo -e "${CYAN}[INFO]${NC} 镜像大小约 1GB，导出可能需要几分钟..."
echo ""

# 使用管道方式导出，避免 Windows 挂载文件系统的权限问题
docker save "$IMAGE_NAME" > "$BACKUP_FILE_WITH_TIME" 2>&1
EXPORT_STATUS=$?

if [ $EXPORT_STATUS -eq 0 ] && [ -f "$BACKUP_FILE_WITH_TIME" ] && [ -s "$BACKUP_FILE_WITH_TIME" ]; then
    echo ""
    echo -e "${GREEN}[OK]${NC}   镜像导出成功"
    
    # 获取文件大小
    FILE_SIZE=$(du -h "$BACKUP_FILE_WITH_TIME" | cut -f1)
    echo -e "${GREEN}[OK]${NC}   备份文件: $BACKUP_FILE_WITH_TIME"
    echo -e "${GREEN}[OK]${NC}   文件大小: $FILE_SIZE"
    
    # 创建最新备份的符号链接（如果支持）
    if [ -f "$BACKUP_FILE_WITH_TIME" ]; then
        # 删除旧的备份文件（如果存在）
        [ -f "$BACKUP_FILE" ] && rm -f "$BACKUP_FILE"
        # 创建硬链接或复制
        cp "$BACKUP_FILE_WITH_TIME" "$BACKUP_FILE"
        echo -e "${GREEN}[OK]${NC}   已创建最新备份链接: $BACKUP_FILE"
    fi
    
    echo ""
    echo "=================================================="
    echo "  备份完成"
    echo "=================================================="
    echo ""
    echo "备份文件:"
    echo "  - 带时间戳: $BACKUP_FILE_WITH_TIME"
    echo "  - 最新备份: $BACKUP_FILE"
    echo ""
    echo "恢复镜像命令:"
    echo "  docker load -i $BACKUP_FILE"
    echo ""
else
    echo -e "${YELLOW}[ERR]${NC} 镜像导出失败（退出码: $EXPORT_STATUS）"
    [ -f "$BACKUP_FILE_WITH_TIME" ] && rm -f "$BACKUP_FILE_WITH_TIME"
    exit 1
fi
