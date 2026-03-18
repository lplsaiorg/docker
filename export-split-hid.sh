#!/bin/bash
cd /mnt/c/Users/sunxike/Documents/docker/opt/split_hid
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
OUTPUT_FILE="lpls-app-latest-split_hid-${TIMESTAMP}.tar"

echo "=================================================="
echo "导出 split_hid 镜像"
echo "=================================================="
echo ""
echo "目标文件: $OUTPUT_FILE"
echo "开始导出（这可能需要几分钟）..."
echo ""

docker save lpls-app:latest > "$OUTPUT_FILE" 2>&1

if [ $? -eq 0 ] && [ -f "$OUTPUT_FILE" ] && [ -s "$OUTPUT_FILE" ]; then
    FILE_SIZE=$(du -h "$OUTPUT_FILE" | cut -f1)
    echo ""
    echo "=================================================="
    echo "导出成功！"
    echo "=================================================="
    echo "文件: $OUTPUT_FILE"
    echo "大小: $FILE_SIZE"
    echo ""
    ls -lh "$OUTPUT_FILE"
else
    echo "导出失败！"
    exit 1
fi
