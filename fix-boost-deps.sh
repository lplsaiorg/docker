#!/bin/bash
# 安装 Boost 开发库并继续编译

set -e

echo "=========================================="
echo "安装 Boost 开发库"
echo "=========================================="
echo ""

echo "更新软件包列表..."
sudo apt-get update

echo ""
echo "安装 Boost system 和 filesystem 开发库..."
sudo apt-get install -y libboost-system-dev libboost-filesystem-dev

echo ""
echo "✓ Boost 开发库安装完成"
echo ""

echo "验证安装..."
pkg-config --exists boost && echo "✓ Boost 已安装" || echo "✗ Boost 未找到"

echo ""
echo "继续编译..."
cd /mnt/c/Users/sunxike/Documents/docker
bash build.sh
