#!/bin/bash
# 将仓库重置为单次提交（消除所有历史，只保留当前快照）
# 使用方法：bash reset-to-snapshot.sh [提交信息]

set -e

COMMIT_MSG="${1:-Initial commit - snapshot}"

echo "=========================================="
echo "  重置为单次提交（消除历史）"
echo "=========================================="
echo ""
echo "警告：此操作将："
echo "  1. 创建新的 orphan 分支（无历史）"
echo "  2. 添加所有当前文件"
echo "  3. 创建单次提交"
echo "  4. 强制推送到远程（覆盖历史）"
echo ""
echo "提交信息: $COMMIT_MSG"
echo ""

# 确认操作
read -p "是否继续？(y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "操作已取消"
    exit 0
fi

echo ""
echo "步骤 1: 创建新的 orphan 分支..."
git checkout --orphan new-main

echo ""
echo "步骤 2: 添加所有文件..."
git add -A

echo ""
echo "步骤 3: 创建单次提交..."
git commit -m "$COMMIT_MSG"

echo ""
echo "步骤 4: 删除旧的 main 分支..."
git branch -D main 2>/dev/null || true

echo ""
echo "步骤 5: 重命名当前分支为 main..."
git branch -m main

echo ""
echo "步骤 6: 强制推送到远程（覆盖历史）..."
echo "提示：如果推送失败，可以手动执行: git push -f origin main"
read -p "是否现在强制推送？(y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    git push -f origin main
    echo ""
    echo "✓ 推送完成！"
else
    echo ""
    echo "请稍后手动执行: git push -f origin main"
fi

echo ""
echo "=========================================="
echo "✓ 重置完成！"
echo ""
echo "当前状态："
echo "  - 只有一个提交（当前快照）"
echo "  - 所有历史已清除"
echo "  - 本地文件保持不变"
echo "=========================================="
