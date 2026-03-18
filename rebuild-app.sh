#!/bin/bash
# 重新编译应用的辅助脚本
# 由于 Windows 挂载文件系统权限限制，建议使用 Docker 构建

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=========================================="
echo "重新编译应用（包含算法库工厂代码）"
echo "=========================================="
echo ""

# 检查 Docker
if ! command -v docker &> /dev/null; then
    echo "❌ 错误: 未找到 Docker"
    echo "请先安装 Docker"
    exit 1
fi

echo "✅ Docker 已安装"
echo ""

# 检查 Dockerfile
if [ ! -f "Dockerfile" ]; then
    echo "❌ 错误: 未找到 Dockerfile"
    exit 1
fi

echo "✅ Dockerfile 存在"
echo ""

# 显示构建信息
echo "构建配置:"
echo "  - 镜像名称: lpls-app:latest"
echo "  - 包含三个算法库: loc_and_aoi, split_hid, whole_hid"
echo "  - 包含算法库工厂代码"
echo ""

# 询问是否继续
read -p "是否开始构建? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "构建已取消"
    exit 0
fi

echo ""
echo "开始构建 Docker 镜像..."
echo "这可能需要一些时间，请耐心等待..."
echo ""

# 构建镜像
docker build -t lpls-app:latest . 2>&1 | tee /tmp/docker-build-$(date +%Y%m%d-%H%M%S).log

BUILD_STATUS=$?

if [ $BUILD_STATUS -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "✅ 构建成功！"
    echo "=========================================="
    echo ""
    
    # 检查构建的算法库文件
    echo "验证构建结果:"
    echo ""
    docker run --rm lpls-app:latest ls -lh /opt/lib/libalgo_lib_*.so 2>/dev/null || echo "⚠️  未找到算法库文件"
    echo ""
    
    # 检查应用可执行文件
    docker run --rm lpls-app:latest ls -lh /opt/app/lpls 2>/dev/null || \
    docker run --rm lpls-app:latest ls -lh app/build/lpls 2>/dev/null || \
    echo "⚠️  未找到应用可执行文件"
    echo ""
    
    echo "下一步:"
    echo "  1. 测试应用启动:"
    echo "     docker run --rm -v C:\Users\sunxike\Documents\docker\opt\loc_and_aoi\config:/opt/config:ro lpls-app:latest ./app/build/lpls -p 8080 -c mock -l 4 -o 0"
    echo ""
    echo "  2. 检查算法库工厂日志:"
    echo "     docker run --rm -v C:\Users\sunxike\Documents\docker\opt\loc_and_aoi\config:/opt/config:ro lpls-app:latest ./app/build/lpls -p 8080 -c mock -l 4 -o 0 2>&1 | grep -i AlgoLibFactory"
    echo ""
else
    echo ""
    echo "=========================================="
    echo "❌ 构建失败"
    echo "=========================================="
    echo ""
    echo "请查看构建日志: /tmp/docker-build-*.log"
    echo ""
    exit 1
fi
