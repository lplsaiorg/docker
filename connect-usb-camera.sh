#!/bin/bash
# =============================================================================
# USB 摄像头连接脚本
# 自动连接 Windows 主机上的 USB 摄像头到 WSL2
# 自动处理 sudo 密码（lpls）
# =============================================================================
set -euo pipefail

# sudo 密码
SUDO_PASSWORD="lpls"

# 默认 busid（可通过参数传入）
BUSID="${1:-}"

# 获取 WSL2 主机 IP
WSL_HOST_IP=$(ip route | grep default | awk '{print $3}')

echo "=== USB 摄像头连接脚本 ==="
echo ""
echo "WSL2 主机 IP: $WSL_HOST_IP"
echo ""

# 如果没有提供 busid，提示用户
if [ -z "$BUSID" ]; then
    echo "用法: $0 <busid>"
    echo ""
    echo "示例:"
    echo "  $0 1-2"
    echo ""
    echo "获取 busid 的方法（在 Windows PowerShell 管理员模式下运行）:"
    echo "  usbipd list"
    echo ""
    echo "绑定设备（在 Windows PowerShell 管理员模式下运行）:"
    echo "  usbipd bind --busid <busid>"
    echo ""
    exit 1
fi

echo "连接 USB 设备 (busid: $BUSID) 到 WSL2..."
echo ""

# 检查 usbip 命令是否存在
if ! command -v usbip >/dev/null 2>&1; then
    echo "✗ 错误: usbip 命令未找到"
    echo ""
    echo "请先安装 USBIP 客户端工具:"
    echo "  sudo apt-get update"
    echo "  sudo apt-get install linux-tools-generic hwdata"
    echo "  sudo update-alternatives --install /usr/local/bin/usbip usbip /usr/lib/linux-tools/*/usbip 20"
    exit 1
fi

# 连接设备
if echo "$SUDO_PASSWORD" | sudo -S usbip attach -r "$WSL_HOST_IP" -b "$BUSID" 2>&1; then
    echo ""
    echo "✓ USB 设备连接成功"
    echo ""
    echo "检查设备:"
    lsusb | grep -i -E "hikvision|camera|video" || echo "  未找到海康威视或摄像头设备（可能设备名称不同）"
    echo ""
    echo "所有 USB 设备:"
    lsusb | head -10
else
    echo ""
    echo "✗ USB 设备连接失败"
    echo ""
    echo "请确保："
    echo "  1. 在 Windows PowerShell（管理员）中已运行: usbipd bind --busid $BUSID"
    echo "  2. usbipd-win 服务正在运行"
    echo "  3. 设备未被其他程序占用"
    exit 1
fi
