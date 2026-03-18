#!/bin/bash
# 从 Git 仓库中移除已跟踪的构建文件（但保留本地文件）
# 使用方法：bash remove-tracked-build-files.sh

set -e

echo "=========================================="
echo "  从 Git 仓库移除构建文件"
echo "=========================================="
echo ""

# 检查是否在 Git 仓库中
if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo "错误: 当前目录不是 Git 仓库"
    exit 1
fi

echo "正在查找已跟踪的构建文件..."
echo ""

# 查找所有已跟踪的构建目录和文件
# 匹配规则：
#   - 以 build/ 或 build- 结尾的路径（构建目录）
#   - 以 .o, .a, .so 结尾的文件（编译产物）
#   - CMake 生成的文件
# 排除：包含 build 的脚本文件（如 build.sh, build-docker-local.sh）
BUILD_FILES=$(git ls-files | grep -E "(/build/|/build-|build/.*|build-.*|\.o$|\.a$|\.so$|CMakeCache\.txt|cmake_install\.cmake|/Makefile$|\.cmake$)" | grep -vE "(\.sh$|\.bat$|\.ps1$|\.md$)" || true)

if [ -z "$BUILD_FILES" ]; then
    echo "✓ 没有找到已跟踪的构建文件"
    exit 0
fi

echo "找到以下已跟踪的构建文件："
echo "$BUILD_FILES" | head -20
if [ $(echo "$BUILD_FILES" | wc -l) -gt 20 ]; then
    echo "... 还有更多文件（共 $(echo "$BUILD_FILES" | wc -l) 个）"
fi
echo ""

# 确认操作
read -p "是否要从 Git 仓库中移除这些文件？(y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "操作已取消"
    exit 0
fi

echo ""
echo "正在从 Git 仓库中移除这些文件（保留本地文件）..."
echo ""

# 使用 git rm --cached 移除跟踪，但保留本地文件
echo "$BUILD_FILES" | xargs -I {} git rm --cached -r --ignore-unmatch {} 2>/dev/null || true

echo ""
echo "✓ 已从 Git 仓库中移除构建文件"
echo ""
echo "提示："
echo "  1. 本地文件已保留，不会被删除"
echo "  2. 运行 'git status' 查看更改"
echo "  3. 提交更改: git commit -m 'Remove build files from Git tracking'"
echo ""
