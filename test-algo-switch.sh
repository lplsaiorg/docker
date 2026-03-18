#!/bin/bash
# 测试算法库切换功能

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

LPLS_BIN="$HOME/docker-build/app/build/lpls"
CONFIG_DIR="/mnt/c/Users/sunxike/Documents/docker/opt/loc_and_aoi/config"

echo "=========================================="
echo "测试算法库切换功能"
echo "=========================================="
echo ""

# 检查可执行文件
if [ ! -f "$LPLS_BIN" ]; then
    echo "❌ 错误: 可执行文件不存在: $LPLS_BIN"
    exit 1
fi

echo "✅ 可执行文件: $LPLS_BIN"
echo ""

# 设置环境变量
export LD_LIBRARY_PATH="/opt/lib:${LD_LIBRARY_PATH}"

# 测试函数
test_algo_lib() {
    local algo_type=$1
    local lib_name=$2
    
    echo "----------------------------------------"
    echo "测试算法库: $algo_type"
    echo "----------------------------------------"
    
    # 切换到对应的算法库
    sudo ln -sf "/opt/lib/libalgo_lib_${lib_name}.so" /opt/lib/libalgo_lib.so
    sudo ldconfig
    
    echo "已切换到: libalgo_lib_${lib_name}.so"
    echo ""
    
    # 修改配置文件（临时）
    local temp_config=$(mktemp)
    if [ -f "$CONFIG_DIR/configuration.json" ]; then
        cp "$CONFIG_DIR/configuration.json" "$temp_config"
        # 使用 sed 添加或修改 ALGO_LIB_TYPE
        python3 << EOF
import json
import sys

with open('$temp_config', 'r', encoding='utf-8') as f:
    config = json.load(f)

config['ALGO_LIB_TYPE'] = '$algo_type'

with open('$temp_config', 'w', encoding='utf-8') as f:
    json.dump(config, f, indent=4, ensure_ascii=False)
EOF
        
        # 运行应用（使用临时配置文件）
        echo "启动应用（5秒测试）..."
        timeout 5 "$LPLS_BIN" -p 8080 -c mock -l 4 -o 0 2>&1 | \
            grep -E "(ALGO_LIB_TYPE|AlgoLibFactory|Creating|Successfully|algorithm library type)" -i | \
            head -5 || true
        
        # 恢复配置文件
        mv "$temp_config" "$CONFIG_DIR/configuration.json"
    else
        echo "⚠️  配置文件不存在，使用默认配置"
        timeout 5 "$LPLS_BIN" -p 8080 -c mock -l 4 -o 0 2>&1 | \
            grep -E "(AlgoLibFactory|Creating|Successfully)" -i | \
            head -5 || true
    fi
    
    echo ""
    sleep 1
}

# 清理旧进程
pkill -9 -f "lpls" 2>/dev/null || true
sleep 1

# 测试三个算法库
test_algo_lib "loc_and_aoi" "loc"
test_algo_lib "split_hid" "split_hid"
test_algo_lib "whole_hid" "whole_hid"

# 恢复默认
sudo ln -sf /opt/lib/libalgo_lib_loc.so /opt/lib/libalgo_lib.so
sudo ldconfig

echo "=========================================="
echo "✅ 测试完成"
echo "=========================================="
echo ""
echo "默认算法库已恢复为: loc_and_aoi"
