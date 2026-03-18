#!/bin/bash
# 安装并验证 wqy-zenhei 中文字体

echo "=========================================="
echo "安装 wqy-zenhei 中文字体"
echo "=========================================="
echo ""

FONT_PATH="/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc"

# 检查字体文件是否存在
if [ -f "$FONT_PATH" ]; then
    echo "✓ 字体文件已存在"
    ls -lh "$FONT_PATH"
else
    echo "字体文件不存在，开始安装..."
    echo ""
    
    # 更新软件包列表
    echo "更新软件包列表..."
    sudo apt-get update -qq
    
    # 安装字体
    echo "安装 fonts-wqy-zenhei..."
    sudo apt-get install -y fonts-wqy-zenhei
    
    if [ -f "$FONT_PATH" ]; then
        echo "✓ 字体安装成功"
        ls -lh "$FONT_PATH"
    else
        echo "✗ 字体安装失败"
        exit 1
    fi
fi

echo ""
echo "验证字体:"
echo "----------------------------------------"

# 检查字体包
if dpkg -l | grep -q fonts-wqy-zenhei; then
    echo "✓ 字体包已安装: fonts-wqy-zenhei"
else
    echo "✗ 字体包未安装"
fi

# 检查字体文件
if [ -f "$FONT_PATH" ]; then
    echo "✓ 字体文件存在: $FONT_PATH"
    FONT_SIZE=$(ls -lh "$FONT_PATH" | awk '{print $5}')
    echo "  大小: $FONT_SIZE"
else
    echo "✗ 字体文件不存在: $FONT_PATH"
fi

# 检查字体缓存
echo ""
echo "字体缓存:"
if command -v fc-list >/dev/null 2>&1; then
    FONT_COUNT=$(fc-list | grep -i 'wqy\|zenhei' | wc -l)
    if [ "$FONT_COUNT" -gt 0 ]; then
        echo "✓ 字体已在缓存中 ($FONT_COUNT 个匹配)"
        fc-list | grep -i 'wqy\|zenhei' | head -2
    else
        echo "⚠ 字体未在缓存中（可能需要运行 fc-cache）"
        echo "  执行: fc-cache -fv"
    fi
else
    echo "⚠ fc-list 命令不可用"
fi

echo ""
echo "代码中的字体路径配置:"
echo "----------------------------------------"
echo "  /usr/share/fonts/truetype/wqy/wqy-zenhei.ttc"
echo "  (split_hid/algo_lib.cpp 第 76 行)"

echo ""
echo "=========================================="
echo "字体安装完成"
echo "=========================================="
