#!/bin/bash
# =============================================================================
# 修复 usbip vhci_driver 错误
# 自动处理 sudo 密码（lpls）
# =============================================================================
set -euo pipefail

SUDO_PASSWORD="lpls"

echo "=== 修复 usbip vhci_driver 错误 ==="
echo ""

# 1. 尝试加载 vhci-hcd 模块
echo "1. 尝试加载 vhci-hcd 模块..."
if echo "$SUDO_PASSWORD" | sudo -S modprobe vhci-hcd 2>&1; then
    echo "  ✓ vhci-hcd 模块加载成功"
    lsmod | grep vhci || echo "  (模块已加载但未在 lsmod 中显示)"
else
    echo "  ✗ vhci-hcd 模块加载失败"
    echo ""
    echo "  可能的原因:"
    echo "    - WSL2 内核不包含 vhci-hcd 模块"
    echo "    - 需要更新 WSL2 内核"
    echo ""
    echo "  解决方法:"
    echo "    在 Windows PowerShell（管理员）中运行:"
    echo "      wsl --update"
    echo "      wsl --shutdown"
    echo "    然后重新打开 WSL2 终端"
    exit 1
fi

echo ""
echo "2. 检查 udev 规则..."
if [ ! -f /etc/udev/rules.d/99-usbip.rules ]; then
    echo "  创建 udev 规则..."
    echo "$SUDO_PASSWORD" | sudo -S tee /etc/udev/rules.d/99-usbip.rules > /dev/null <<EOF
KERNEL=="vhci_hcd", MODE="0666"
SUBSYSTEM=="usbip", MODE="0666"
EOF
    echo "$SUDO_PASSWORD" | sudo -S udevadm control --reload-rules
    echo "$SUDO_PASSWORD" | sudo -S udevadm trigger
    echo "  ✓ udev 规则已创建"
else
    echo "  ✓ udev 规则已存在"
fi

echo ""
echo "3. 验证模块状态..."
if lsmod | grep -q vhci || echo "$SUDO_PASSWORD" | sudo -S modprobe vhci-hcd 2>/dev/null; then
    echo "  ✓ vhci 模块已加载"
    echo ""
    echo "现在可以尝试连接 USB 设备:"
    WSL_HOST_IP=$(ip route | grep default | awk '{print $3}')
    echo "  export WSL_HOST_IP=$WSL_HOST_IP"
    echo "  echo \"$SUDO_PASSWORD\" | sudo -S usbip attach -r \$WSL_HOST_IP -b <busid>"
    echo ""
    echo "或使用已创建的脚本:"
    echo "  bash connect-usb-camera.sh <busid>"
else
    echo "  ✗ vhci 模块未加载"
    echo ""
    echo "请尝试更新 WSL2 内核（见上面的解决方法）"
    exit 1
fi
