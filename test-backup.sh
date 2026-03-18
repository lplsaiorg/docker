#!/bin/bash
cd /mnt/c/Users/sunxike/Documents/docker
ALGO_TYPE=split_hid
BACKUP_DIR="opt/${ALGO_TYPE}"
mkdir -p "$BACKUP_DIR"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE_WITH_TIME="$BACKUP_DIR/lpls-app-latest-${ALGO_TYPE}-${TIMESTAMP}.tar"
BACKUP_FILE="$BACKUP_DIR/lpls-app-latest-${ALGO_TYPE}.tar"

echo "=================================================="
echo "  Docker 镜像备份 (split_hid)"
echo "=================================================="
echo ""

echo "[INFO] 检查镜像..."
if ! docker images lpls-app:latest --format "{{.Repository}}:{{.Tag}}" | grep -q "lpls-app:latest"; then
    echo "[WARN] 镜像 lpls-app:latest 不存在"
    exit 1
fi

IMAGE_SIZE=$(docker images lpls-app:latest --format "{{.Size}}")
echo "[OK]   镜像存在: lpls-app:latest ($IMAGE_SIZE)"
echo ""

echo "[INFO] 备份目录: $BACKUP_DIR"
echo "[INFO] 开始导出镜像到: $BACKUP_FILE_WITH_TIME"
echo "[INFO] 镜像大小约 1GB，导出可能需要几分钟..."
echo ""

docker save lpls-app:latest > "$BACKUP_FILE_WITH_TIME" 2>&1
EXPORT_STATUS=$?

if [ $EXPORT_STATUS -eq 0 ] && [ -f "$BACKUP_FILE_WITH_TIME" ] && [ -s "$BACKUP_FILE_WITH_TIME" ]; then
    echo ""
    echo "[OK]   镜像导出成功"
    
    FILE_SIZE=$(du -h "$BACKUP_FILE_WITH_TIME" | cut -f1)
    echo "[OK]   备份文件: $BACKUP_FILE_WITH_TIME"
    echo "[OK]   文件大小: $FILE_SIZE"
    
    if [ -f "$BACKUP_FILE_WITH_TIME" ]; then
        [ -f "$BACKUP_FILE" ] && rm -f "$BACKUP_FILE"
        cp "$BACKUP_FILE_WITH_TIME" "$BACKUP_FILE"
        echo "[OK]   已创建最新备份链接: $BACKUP_FILE"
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
    echo "[ERR] 镜像导出失败（退出码: $EXPORT_STATUS）"
    [ -f "$BACKUP_FILE_WITH_TIME" ] && rm -f "$BACKUP_FILE_WITH_TIME"
    exit 1
fi
