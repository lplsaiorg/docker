#!/bin/bash
# 检查编译状态

cd /mnt/c/Users/sunxike/Documents/docker

echo "=========================================="
echo "编译状态检查"
echo "=========================================="
echo ""

# 检查编译进程
BUILD_PROCESSES=$(ps aux | grep -E 'build.sh|cmake|make|ninja' | grep -v grep | wc -l)
if [ "$BUILD_PROCESSES" -gt 0 ]; then
    echo "✓ 编译正在进行中 ($BUILD_PROCESSES 个进程)"
    ps aux | grep -E 'build.sh|cmake|make|ninja' | grep -v grep | head -3
else
    echo "✗ 无编译进程运行"
fi

echo ""
echo "编译结果:"
echo "----------------------------------------"

# 检查 split_hid
if [ -f "split_hid/build/libalgo_lib.so" ]; then
    echo "✓ split_hid: $(ls -lh split_hid/build/libalgo_lib.so | awk '{print $5, $9}')"
else
    echo "✗ split_hid: 未编译"
fi

# 检查 loc_and_aoi
if [ -f "loc_and_aoi/build/libalgo_lib.so" ]; then
    echo "✓ loc_and_aoi: $(ls -lh loc_and_aoi/build/libalgo_lib.so | awk '{print $5, $9}')"
else
    echo "✗ loc_and_aoi: 未编译"
fi

# 检查 whole_hid
if [ -f "whole_hid/build/libalgo_lib.so" ]; then
    echo "✓ whole_hid: $(ls -lh whole_hid/build/libalgo_lib.so | awk '{print $5, $9}')"
else
    echo "✗ whole_hid: 未编译"
fi

# 检查主程序
if [ -f "app/build/lpls" ]; then
    echo "✓ app/lpls: $(ls -lh app/build/lpls | awk '{print $5, $9}')"
else
    echo "✗ app/lpls: 未编译"
fi

echo ""
echo "已安装的算法库:"
echo "----------------------------------------"
ls -lh /opt/lib/libalgo_lib*.so 2>/dev/null | awk '{print "  " $9 " -> " $10}'

echo ""
echo "=========================================="
