#!/bin/bash
# =============================================================================
# 查找 Windows 端已绑定的 USB 设备
# =============================================================================
set -euo pipefail

SUDO_PASSWORD="lpls"

echo "=== 查找 Windows 端已绑定的 USB 设备 ==="
echo ""

# 获取 WSL2 主机 IP
WSL_HOST_IP=$(ip route | grep default | awk '{print $3}')
echo "WSL2 主机 IP: $WSL_HOST_IP"
echo ""

# 尝试列出 Windows 端的 USB 设备
echo "尝试从 Windows 端获取设备列表..."
if usbip list -r "$WSL_HOST_IP" 2>&1; then
    echo ""
    echo "请从上面的列表中找到状态为 'Shared' 的设备 busid"
else
    echo "无法连接到 Windows 端的 usbipd 服务"
    echo ""
    echo "请确保:"
    echo "  1. usbipd-win 服务正在运行"
    echo "  2. 在 Windows PowerShell（管理员）中已运行: usbipd bind --busid <busid>"
    echo ""
    echo "或者直接在 Windows PowerShell（管理员）中运行:"
    echo "  usbipd list"
    echo ""
    echo "查看已绑定设备（状态为 'Shared'）的 busid"
fi
