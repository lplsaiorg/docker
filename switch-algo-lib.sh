#!/bin/bash
# 完整的算法库切换脚本
# 同时设置配置文件和算法库符号链接

set -e

# sudo 密码（自动输入）
SUDO_PASSWORD="lpls"

# sudo 包装函数（自动输入密码）
sudo_cmd() {
    echo "$SUDO_PASSWORD" | sudo -S bash -c "$*"
}

ALGO_TYPE="${1:-loc_and_aoi}"

echo "=========================================="
echo "切换算法库: $ALGO_TYPE"
echo "=========================================="
echo ""

# 1. 设置配置文件
echo "步骤 1: 设置配置文件..."
cd /mnt/c/Users/sunxike/Documents/docker
bash setup-config.sh "$ALGO_TYPE"
echo ""

# 2. 切换算法库符号链接
echo "步骤 2: 切换算法库符号链接..."

# 标准化算法库类型名称
case "$ALGO_TYPE" in
    "loc_and_aoi"|"loc"|"aoi")
        STANDARD_ALGO_TYPE="loc_and_aoi"
        LIB_NAME="libalgo_lib_loc.so"
        ;;
    "split_hid"|"splithid")
        STANDARD_ALGO_TYPE="split_hid"
        LIB_NAME="libalgo_lib_split_hid.so"
        ;;
    "whole_hid"|"wholehid")
        STANDARD_ALGO_TYPE="whole_hid"
        LIB_NAME="libalgo_lib_whole_hid.so"
        ;;
    *)
        echo "❌ 错误: 未知的算法库类型: $ALGO_TYPE"
        echo "支持的类型: loc_and_aoi, split_hid, whole_hid"
        exit 1
        ;;
esac

# 先删除旧链接，再创建新链接（使用绝对路径）
sudo_cmd rm -f /opt/lib/libalgo_lib.so
sudo_cmd ln -sf "/opt/lib/$LIB_NAME" /opt/lib/libalgo_lib.so
sudo_cmd ldconfig
echo "✅ 已切换到: $LIB_NAME"

# 验证符号链接
if [ -L /opt/lib/libalgo_lib.so ]; then
    LINK_TARGET=$(readlink -f /opt/lib/libalgo_lib.so)
    if [ "$LINK_TARGET" = "/opt/lib/$LIB_NAME" ]; then
        echo "✅ 符号链接验证成功: $LINK_TARGET"
    else
        echo "⚠️  警告: 符号链接指向: $LINK_TARGET (期望: /opt/lib/$LIB_NAME)"
    fi
else
    echo "❌ 错误: 符号链接不存在或不是链接"
fi
echo ""

# 3. 验证
echo "步骤 3: 验证配置..."
echo "算法库符号链接:"
ls -lh /opt/lib/libalgo_lib.so
echo ""

if [ -f /opt/config/configuration.json ]; then
    if grep -q "ALGO_LIB_TYPE" /opt/config/configuration.json; then
        ALGO_TYPE_IN_CONFIG=$(grep -o '"ALGO_LIB_TYPE"[[:space:]]*:[[:space:]]*"[^"]*"' /opt/config/configuration.json | cut -d'"' -f4)
        echo "配置文件中的 ALGO_LIB_TYPE: $ALGO_TYPE_IN_CONFIG"
    else
        echo "⚠️  配置文件中没有 ALGO_LIB_TYPE"
    fi
fi

echo ""
echo "=========================================="
echo "✅ 切换完成"
echo "=========================================="
echo ""
echo "现在可以运行应用:"
echo "  cd ~/docker-build/app/build"
echo "  export LD_LIBRARY_PATH=/opt/lib:\$LD_LIBRARY_PATH"
echo "  ./lpls -p 8080 -c mock -l 4 -o 0"
