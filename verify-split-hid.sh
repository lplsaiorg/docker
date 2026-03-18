#!/bin/bash
# 验证 split_hid 是否已正确切换

echo "=========================================="
echo "验证 split_hid 算法库状态"
echo "=========================================="
echo ""

# 检查符号链接
LINK_TARGET=$(readlink -f /opt/lib/libalgo_lib.so 2>/dev/null || echo "")
if [[ "$LINK_TARGET" == *"split_hid"* ]]; then
    echo "✓ 算法库符号链接: split_hid"
    echo "  路径: $LINK_TARGET"
else
    echo "✗ 算法库符号链接未指向 split_hid"
    echo "  当前: $LINK_TARGET"
fi

echo ""
echo "算法库文件:"
ls -lh /opt/lib/libalgo_lib*.so 2>/dev/null | awk '{printf "  %-35s %s\n", $9, $5}'

echo ""
echo "配置文件:"
if [ -f "/opt/config/configuration.json" ]; then
    ALGO_TYPE=$(grep -o '"ALGO_LIB_TYPE"[[:space:]]*:[[:space:]]*"[^"]*"' /opt/config/configuration.json 2>/dev/null | cut -d'"' -f4 || echo "")
    if [ -n "$ALGO_TYPE" ]; then
        if [ "$ALGO_TYPE" = "split_hid" ]; then
            echo "  ✓ ALGO_LIB_TYPE: $ALGO_TYPE"
        else
            echo "  ✗ ALGO_LIB_TYPE: $ALGO_TYPE (应该是 split_hid)"
        fi
    else
        echo "  ⚠ 未找到 ALGO_LIB_TYPE"
    fi
else
    echo "  ✗ 配置文件不存在: /opt/config/configuration.json"
fi

echo ""
echo "split_hid 配置文件:"
if [ -f "/mnt/c/Users/sunxike/Documents/docker/opt/split_hid/config/configuration.json" ]; then
    echo "  ✓ 存在"
else
    echo "  ✗ 不存在"
fi

echo ""
echo "=========================================="
