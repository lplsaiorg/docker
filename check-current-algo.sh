#!/bin/bash
# 检查当前使用的算法库

echo "=========================================="
echo "当前算法库状态"
echo "=========================================="
echo ""

# 检查符号链接
CURRENT_LIB=$(readlink -f /opt/lib/libalgo_lib.so 2>/dev/null || echo "")

if [ -z "$CURRENT_LIB" ]; then
    echo "✗ 未找到算法库符号链接"
else
    if [[ "$CURRENT_LIB" == *"split_hid"* ]]; then
        echo "✓ 当前使用: split_hid"
        echo "  路径: $CURRENT_LIB"
    elif [[ "$CURRENT_LIB" == *"whole_hid"* ]]; then
        echo "当前使用: whole_hid"
        echo "  路径: $CURRENT_LIB"
        echo ""
        echo "需要切换到 split_hid？"
        echo "  执行: bash switch-algo-lib.sh split_hid"
    elif [[ "$CURRENT_LIB" == *"loc"* ]]; then
        echo "当前使用: loc_and_aoi"
        echo "  路径: $CURRENT_LIB"
        echo ""
        echo "需要切换到 split_hid？"
        echo "  执行: bash switch-algo-lib.sh split_hid"
    else
        echo "未知算法库: $CURRENT_LIB"
    fi
fi

echo ""
echo "已安装的算法库:"
echo "----------------------------------------"
ls -lh /opt/lib/libalgo_lib*.so 2>/dev/null | awk '{printf "  %-30s %s\n", $9, $5}'

echo ""
echo "配置文件中的算法类型:"
echo "----------------------------------------"
if [ -f "/opt/config/configuration.json" ]; then
    ALGO_TYPE=$(grep -i "ALGO_LIB_TYPE" /opt/config/configuration.json 2>/dev/null | head -1 | sed 's/.*"ALGO_LIB_TYPE"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/' || echo "未找到")
    if [ -n "$ALGO_TYPE" ] && [ "$ALGO_TYPE" != "未找到" ]; then
        echo "  ALGO_LIB_TYPE: $ALGO_TYPE"
    else
        echo "  未找到 ALGO_LIB_TYPE 配置"
    fi
else
    echo "  配置文件不存在: /opt/config/configuration.json"
fi

echo ""
echo "split_hid 配置文件:"
echo "----------------------------------------"
if [ -f "/mnt/c/Users/sunxike/Documents/docker/opt/split_hid/config/configuration.json" ]; then
    echo "  ✓ 存在: opt/split_hid/config/configuration.json"
    SPLIT_ALGO_TYPE=$(grep -i "ALGO_LIB_TYPE" /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/config/configuration.json 2>/dev/null | head -1 | sed 's/.*"ALGO_LIB_TYPE"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/' || echo "")
    if [ -n "$SPLIT_ALGO_TYPE" ]; then
        echo "  ALGO_LIB_TYPE: $SPLIT_ALGO_TYPE"
    fi
else
    echo "  ✗ 不存在"
fi

echo ""
echo "=========================================="
