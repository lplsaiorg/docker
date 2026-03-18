#!/bin/bash
# 安装 Boost 开发库并编译项目

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=========================================="
echo "安装 Boost 开发库并编译项目"
echo "=========================================="
echo ""

# 步骤 1: 安装 Boost 开发库
echo "[1/3] 更新软件包列表..."
sudo apt-get update -qq

echo ""
echo "[2/3] 安装 Boost system 和 filesystem 开发库..."
sudo apt-get install -y libboost-system-dev libboost-filesystem-dev

echo ""
echo "✓ Boost 开发库安装完成"

# 验证安装（使用 CMake 测试，因为 pkg-config 可能不可用）
echo ""
echo "验证 Boost 安装..."
if [ -f /usr/lib/x86_64-linux-gnu/libboost_system.so ] && [ -f /usr/lib/x86_64-linux-gnu/libboost_filesystem.so ]; then
    echo "✓ Boost 库文件存在"
    ls -lh /usr/lib/x86_64-linux-gnu/libboost_system.so /usr/lib/x86_64-linux-gnu/libboost_filesystem.so 2>/dev/null | head -2
else
    echo "⚠ Boost 库文件检查失败，但继续尝试编译（CMake 可能会找到）"
fi

# 步骤 2: 编译项目
echo ""
echo "[3/3] 开始编译项目..."
echo "=========================================="
echo ""

bash build.sh

echo ""
echo "=========================================="
echo "编译完成！"
echo "=========================================="
