#!/bin/bash
# split_hid 完整设置和运行流程

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=========================================="
echo "split_hid 完整设置流程"
echo "=========================================="
echo ""

# 步骤 1: 检查编译状态
echo "[1/5] 检查编译状态..."
if [ ! -f "split_hid/build/libalgo_lib.so" ]; then
    echo "  split_hid 未编译，开始编译..."
    bash build.sh
else
    echo "  ✓ split_hid 已编译"
    ls -lh split_hid/build/libalgo_lib.so
fi

if [ ! -f "app/build/lpls" ]; then
    echo "  app 未编译，开始编译..."
    bash build.sh
else
    echo "  ✓ app 已编译"
    ls -lh app/build/lpls
fi

echo ""

# 步骤 2: 切换到 split_hid
echo "[2/5] 切换到 split_hid 算法库..."
bash switch-algo-lib.sh split_hid

echo ""

# 步骤 3: 安装字体
echo "[3/5] 检查并安装中文字体..."
if [ -f "/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc" ]; then
    echo "  ✓ 字体已安装"
else
    echo "  安装字体..."
    sudo apt-get update -qq
    sudo apt-get install -y fonts-wqy-zenhei
    echo "  ✓ 字体安装完成"
fi
ls -lh /usr/share/fonts/truetype/wqy/wqy-zenhei.ttc 2>/dev/null || true

echo ""

# 步骤 4: 检查运行状态
echo "[4/5] 检查运行状态..."
if ps aux | grep -q '[^a-z]lpls[^a-z]' | grep -v grep; then
    echo "  ✓ 应用正在运行"
    ps aux | grep '[^a-z]lpls[^a-z]' | grep -v grep | head -1
else
    echo "  应用未运行"
fi

echo ""

# 步骤 5: 启动应用（如果未运行）
echo "[5/5] 启动 split_hid..."
if ! ps aux | grep -q '[^a-z]lpls[^a-z]' | grep -v grep; then
    echo "  启动应用..."
    bash run-local-debug.sh split_hid &
    sleep 3
    echo "  ✓ 应用已启动"
else
    echo "  ✓ 应用已在运行"
fi

echo ""
echo "=========================================="
echo "设置完成"
echo "=========================================="
echo ""
echo "查看日志:"
echo "  tail -f opt/split_hid/trace.log"
echo ""
echo "测试 API:"
echo "  curl http://localhost:8080/get_run_status"
echo ""
echo "检查状态:"
echo "  bash check-running-status.sh"
echo ""
