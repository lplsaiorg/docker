#!/bin/bash
# 根据算法库类型设置配置文件
# 将对应算法库的配置文件复制到 /opt/config/

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# sudo 密码（自动输入）
SUDO_PASSWORD="lpls"

# sudo 包装函数（自动输入密码）
sudo_cmd() {
    echo "$SUDO_PASSWORD" | sudo -S "$@"
}

# 算法库类型
ALGO_TYPE="${1:-loc_and_aoi}"

# 配置文件源目录（WSL 格式路径）
LOC_AOI_CONFIG="/mnt/c/Users/sunxike/Documents/docker/opt/loc_and_aoi/config"
SPLIT_HID_CONFIG="/mnt/c/Users/sunxike/Documents/docker/opt/split_hid/config"
WHOLE_HID_CONFIG="/mnt/c/Users/sunxike/Documents/docker/opt/whole_hid/config"

# 目标目录
TARGET_CONFIG_DIR="/opt/config"

echo "=========================================="
echo "设置配置文件（根据算法库类型）"
echo "=========================================="
echo "算法库类型: $ALGO_TYPE"
echo "目标目录: $TARGET_CONFIG_DIR"
echo ""

# 创建目标目录
sudo_cmd mkdir -p "$TARGET_CONFIG_DIR"
echo "✅ 目标目录已创建"
echo ""

# 根据算法库类型选择配置文件源
case "$ALGO_TYPE" in
    "loc_and_aoi"|"loc"|"aoi")
        SOURCE_CONFIG="$LOC_AOI_CONFIG"
        echo "使用 loc_and_aoi 配置文件"
        ;;
    "split_hid"|"splithid")
        SOURCE_CONFIG="$SPLIT_HID_CONFIG"
        echo "使用 split_hid 配置文件"
        ;;
    "whole_hid"|"wholehid")
        SOURCE_CONFIG="$WHOLE_HID_CONFIG"
        echo "使用 whole_hid 配置文件"
        ;;
    *)
        echo "❌ 错误: 未知的算法库类型: $ALGO_TYPE"
        echo "支持的类型: loc_and_aoi, split_hid, whole_hid"
        exit 1
        ;;
esac

# 检查源目录
if [ ! -d "$SOURCE_CONFIG" ]; then
    echo "❌ 错误: 配置文件源目录不存在: $SOURCE_CONFIG"
    exit 1
fi

echo "源目录: $SOURCE_CONFIG"
echo ""

# 复制配置文件
echo "复制配置文件..."
FILES_COPIED=0

# 复制 configuration.json
if [ -f "$SOURCE_CONFIG/configuration.json" ]; then
    sudo_cmd cp "$SOURCE_CONFIG/configuration.json" "$TARGET_CONFIG_DIR/configuration.json"
    echo "✅ 已复制: configuration.json"
    FILES_COPIED=$((FILES_COPIED + 1))
else
    echo "⚠️  警告: configuration.json 不存在"
fi

# 复制 standardize_app_config.json（如果存在）
if [ -f "$SOURCE_CONFIG/standardize_app_config.json" ]; then
    sudo_cmd cp "$SOURCE_CONFIG/standardize_app_config.json" "$TARGET_CONFIG_DIR/standardize_app_config.json"
    echo "✅ 已复制: standardize_app_config.json"
    FILES_COPIED=$((FILES_COPIED + 1))
fi

# 复制其他配置文件（如果存在）
for file in "$SOURCE_CONFIG"/*.json; do
    if [ -f "$file" ]; then
        filename=$(basename "$file")
        if [ "$filename" != "configuration.json" ] && [ "$filename" != "standardize_app_config.json" ]; then
            sudo_cmd cp "$file" "$TARGET_CONFIG_DIR/$filename"
            echo "✅ 已复制: $filename"
            FILES_COPIED=$((FILES_COPIED + 1))
        fi
    fi
done

echo ""
echo "=========================================="
echo "✅ 配置文件设置完成"
echo "=========================================="
echo "已复制 $FILES_COPIED 个文件到 $TARGET_CONFIG_DIR"
echo ""

# 更新 ALGO_LIB_TYPE 配置
if [ -f "$TARGET_CONFIG_DIR/configuration.json" ]; then
    echo "更新 ALGO_LIB_TYPE 配置..."
    # 标准化算法库类型名称
    case "$ALGO_TYPE" in
        "loc"|"aoi")
            STANDARD_ALGO_TYPE="loc_and_aoi"
            ;;
        "splithid")
            STANDARD_ALGO_TYPE="split_hid"
            ;;
        "wholehid")
            STANDARD_ALGO_TYPE="whole_hid"
            ;;
        *)
            STANDARD_ALGO_TYPE="$ALGO_TYPE"
            ;;
    esac
    
    # 使用 sed 更新 ALGO_LIB_TYPE
    sudo_cmd sed -i "s/\"ALGO_LIB_TYPE\"[[:space:]]*:[[:space:]]*\"[^\"]*\"/\"ALGO_LIB_TYPE\": \"$STANDARD_ALGO_TYPE\"/" "$TARGET_CONFIG_DIR/configuration.json"
    echo "  ✅ ALGO_LIB_TYPE 已更新为: $STANDARD_ALGO_TYPE"
    
    # 验证更新
    ALGO_TYPE_IN_CONFIG=$(grep -o '"ALGO_LIB_TYPE"[[:space:]]*:[[:space:]]*"[^"]*"' "$TARGET_CONFIG_DIR/configuration.json" | cut -d'"' -f4)
    echo "  验证: $ALGO_TYPE_IN_CONFIG"
fi

echo ""
echo "配置文件位置: $TARGET_CONFIG_DIR"
echo "可以使用以下命令查看:"
echo "  ls -lh $TARGET_CONFIG_DIR"
echo "  cat $TARGET_CONFIG_DIR/configuration.json | grep ALGO_LIB_TYPE"
