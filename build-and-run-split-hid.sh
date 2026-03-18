#!/bin/bash
# 本地编译并运行 split_hid 的完整流程

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=========================================="
echo "本地编译并运行 split_hid"
echo "=========================================="
echo ""

# 步骤 1: 编译
echo "[1/4] 编译项目..."
bash build.sh

echo ""
echo "[2/4] 检查编译结果..."
if [ ! -f "app/build/lpls" ]; then
    echo "错误: 编译失败，未找到可执行文件"
    exit 1
fi
echo "✓ 可执行文件: app/build/lpls"
ls -lh app/build/lpls

# 步骤 2: 切换到 split_hid 算法库
echo ""
echo "[3/4] 切换到 split_hid 算法库..."
bash switch-algo-lib.sh split_hid

# 步骤 3: 运行
echo ""
echo "[4/4] 启动 split_hid..."
echo "=========================================="
echo ""

bash run-local-debug.sh split_hid
