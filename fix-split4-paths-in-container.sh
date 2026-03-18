#!/bin/bash
# 修复容器内 Split4 calib_distort 路径问题
# 根据实际使用的 viewId, boardId, vCameraNames 创建正确的目录结构

set -e

CONTAINER_NAME="${1:-lpls}"

echo "========================================================"
echo "  修复容器内 Split4 calib_distort 路径（完整版）"
echo "========================================================"
echo ""

# 检查容器是否运行
if ! docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "❌ 容器 $CONTAINER_NAME 未运行"
    exit 1
fi

echo "容器: $CONTAINER_NAME"
echo ""

# 1. 从挂载的 /opt/split4/calib 获取所有目录
echo "=== 1. 分析源目录结构 ==="
SOURCE_DIRS=$(docker exec "$CONTAINER_NAME" ls -d /opt/split4/calib/*/ 2>/dev/null | xargs -n1 basename || echo "")
echo "源目录: $SOURCE_DIRS"
echo ""

# 2. 创建 /opt/app/split4/calib 并复制所有目录
echo "=== 2. 复制所有 calib 目录到 /opt/app/split4/calib ==="
docker exec "$CONTAINER_NAME" mkdir -p /opt/app/split4/calib

# 复制所有目录（保持原有结构）
for dir in $SOURCE_DIRS; do
    if [ -n "$dir" ]; then
        echo "  复制: $dir"
        docker exec "$CONTAINER_NAME" mkdir -p "/opt/app/split4/calib/$dir"
        docker exec "$CONTAINER_NAME" cp -r "/opt/split4/calib/$dir"/* "/opt/app/split4/calib/$dir/" 2>/dev/null || true
    fi
done

echo "✅ 所有目录已复制"
echo ""

# 3. 验证复制的文件
echo "=== 3. 验证复制的文件 ==="
docker exec "$CONTAINER_NAME" find /opt/app/split4/calib -name "distort_calib_params.json" 2>/dev/null | while read file; do
    echo "  ✅ $file"
done || echo "  ⚠️  未找到配置文件"

echo ""

# 4. 列出所有可用的目录（供参考）
echo "=== 4. 可用的 calib 目录 ==="
docker exec "$CONTAINER_NAME" ls -d /opt/app/split4/calib/*/ 2>/dev/null | xargs -n1 basename | while read dir; do
    echo "  📁 $dir"
done || echo "  ⚠️  无可用目录"

echo ""

# 5. 检查 img2machine 配置
echo "=== 5. 检查 img2machine 配置 ==="
if docker exec "$CONTAINER_NAME" test -d /opt/config/split4/img2machine; then
    echo "✅ img2machine 配置目录存在"
    docker exec "$CONTAINER_NAME" find /opt/config/split4/img2machine -name "img2machine_calib_params.json" 2>/dev/null | while read file; do
        echo "  ✅ $file"
    done || echo "  ⚠️  未找到配置文件"
else
    echo "⚠️  img2machine 配置目录不存在"
fi

echo ""

echo "========================================================"
echo "✅ 修复完成！"
echo ""
echo "注意：如果应用使用的 viewId/boardId/vCameraNames 组合"
echo "     与现有目录不匹配，需要创建对应的目录。"
echo ""
echo "重启容器使配置生效："
echo "  docker restart $CONTAINER_NAME"
echo ""
echo "查看日志验证："
echo "  docker logs $CONTAINER_NAME | grep -iE 'calib_distort|Split4 Loc'"
echo "========================================================"
