#!/bin/bash
# =============================================================================
# USB 摄像头访问验证脚本
# 完整测试流程：从 Windows 绑定到容器访问
# =============================================================================
set -euo pipefail

SUDO_PASSWORD="lpls"
BUSID="${1:-}"

echo "=== USB 摄像头访问验证 ==="
echo ""

# 检查 busid
if [ -z "$BUSID" ]; then
    echo "用法: $0 <busid>"
    echo ""
    echo "示例:"
    echo "  $0 1-8"
    echo ""
    echo "获取 busid 的方法（在 Windows PowerShell 管理员模式下运行）:"
    echo "  usbipd list"
    exit 1
fi

echo "步骤 1: 检查 vhci-hcd 模块..."
if lsmod | grep -q vhci; then
    echo "  ✓ vhci-hcd 模块已加载"
else
    echo "  ✗ vhci-hcd 模块未加载，尝试加载..."
    if echo "$SUDO_PASSWORD" | sudo -S modprobe vhci-hcd 2>&1; then
        echo "  ✓ vhci-hcd 模块加载成功"
    else
        echo "  ✗ vhci-hcd 模块加载失败"
        echo "  请先运行: bash fix-usbip-vhci.sh"
        exit 1
    fi
fi

echo ""
echo "步骤 2: 获取 WSL2 主机 IP..."
WSL_HOST_IP=$(ip route | grep default | awk '{print $3}')
echo "  WSL2 主机 IP: $WSL_HOST_IP"

echo ""
echo "步骤 3: 检查 Windows 端设备绑定状态..."
echo "  请确保在 Windows PowerShell（管理员）中已运行:"
echo "    usbipd bind --busid $BUSID"
echo ""
read -p "  是否已在 Windows 端绑定设备？(y/n) " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "  请先在 Windows 端绑定设备，然后重新运行此脚本"
    exit 1
fi

echo ""
echo "步骤 4: 连接 USB 设备到 WSL2..."
if echo "$SUDO_PASSWORD" | sudo -S usbip attach -r "$WSL_HOST_IP" -b "$BUSID" 2>&1; then
    echo "  ✓ USB 设备连接成功"
else
    echo "  ✗ USB 设备连接失败"
    echo "  可能的原因:"
    echo "    1. Windows 端未绑定设备"
    echo "    2. 设备已被其他程序占用"
    echo "    3. 网络连接问题"
    exit 1
fi

echo ""
echo "步骤 5: 验证设备在 WSL2 中可见..."
sleep 2
if lsusb | grep -i -E "hikvision|camera|video|usb" > /dev/null; then
    echo "  ✓ 检测到 USB 设备:"
    lsusb | grep -i -E "hikvision|camera|video|usb" | head -5
else
    echo "  ⚠ 未找到海康威视或摄像头设备（可能设备名称不同）"
    echo "  所有 USB 设备:"
    lsusb | head -10
fi

echo ""
echo "步骤 6: 检查容器配置..."
if [ -f "/mnt/c/Users/sunxike/Documents/docker/docker-run-usb.sh" ]; then
    echo "  ✓ docker-run-usb.sh 脚本存在"
    echo ""
    echo "  现在可以使用以下命令启动容器（支持 USB 访问）:"
    echo "    cd /mnt/c/Users/sunxike/Documents/docker"
    echo "    bash docker-run-usb.sh"
    echo ""
    echo "  容器启动后，检查日志中的相机检测信息:"
    echo "    docker logs lpls | grep -i camera"
    echo "    tail -f /mnt/c/opt/trace.log | grep -i camera"
else
    echo "  ⚠ docker-run-usb.sh 脚本不存在"
fi

echo ""
echo "=== 验证完成 ==="
echo ""
echo "如果设备已连接，可以:"
echo "  1. 使用 docker-run-usb.sh 启动容器"
echo "  2. 检查容器日志中的相机初始化信息"
echo "  3. 测试 API: curl http://localhost:8080/get_run_status"
