#!/bin/bash
# 测试 loc_and_aoi 算法库启动脚本

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=========================================="
echo "测试 loc_and_aoi 算法库启动"
echo "=========================================="

# 检查可执行文件
LPLS_BIN=""
if [ -f "${SCRIPT_DIR}/app/build-dbg/lpls" ]; then
    LPLS_BIN="${SCRIPT_DIR}/app/build-dbg/lpls"
    echo "✅ 找到可执行文件: app/build-dbg/lpls"
elif [ -f "${SCRIPT_DIR}/app/build/lpls" ]; then
    LPLS_BIN="${SCRIPT_DIR}/app/build/lpls"
    echo "✅ 找到可执行文件: app/build/lpls"
else
    echo "❌ 错误: 未找到可执行文件"
    exit 1
fi

# 检查算法库
if [ -f "/opt/lib/libalgo_lib.so" ]; then
    echo "✅ 找到算法库: /opt/lib/libalgo_lib.so"
    ls -lh /opt/lib/libalgo_lib.so
else
    echo "❌ 警告: 未找到算法库 /opt/lib/libalgo_lib.so"
fi

# 检查配置文件
CONFIG_FILE=""
if [ -f "${SCRIPT_DIR}/opt/loc_and_aoi/config/configuration.json" ]; then
    CONFIG_FILE="${SCRIPT_DIR}/opt/loc_and_aoi/config/configuration.json"
    echo "✅ 找到配置文件: opt/loc_and_aoi/config/configuration.json"
elif [ -f "${SCRIPT_DIR}/loc_and_aoi/config/configuration.json" ]; then
    CONFIG_FILE="${SCRIPT_DIR}/loc_and_aoi/config/configuration.json"
    echo "✅ 找到配置文件: loc_and_aoi/config/configuration.json"
else
    echo "❌ 错误: 未找到配置文件"
    exit 1
fi

# 检查 ALGO_LIB_TYPE 配置
if grep -q "ALGO_LIB_TYPE" "$CONFIG_FILE"; then
    ALGO_TYPE=$(grep -o '"ALGO_LIB_TYPE"[[:space:]]*:[[:space:]]*"[^"]*"' "$CONFIG_FILE" | cut -d'"' -f4)
    echo "✅ 配置中的 ALGO_LIB_TYPE: $ALGO_TYPE"
else
    echo "⚠️  警告: 配置文件中未找到 ALGO_LIB_TYPE"
fi

# 创建必要的目录
mkdir -p "${SCRIPT_DIR}/opt/loc_and_aoi/config"
mkdir -p "${SCRIPT_DIR}/opt/loc_and_aoi/video"
mkdir -p "${SCRIPT_DIR}/opt/loc_and_aoi/history"
mkdir -p "${SCRIPT_DIR}/opt/loc_and_aoi/stats"
mkdir -p "${SCRIPT_DIR}/opt/loc_and_aoi/split4"

# 确保配置文件在正确位置
if [ ! -f "${SCRIPT_DIR}/opt/loc_and_aoi/config/configuration.json" ]; then
    if [ -f "${SCRIPT_DIR}/loc_and_aoi/config/configuration.json" ]; then
        cp "${SCRIPT_DIR}/loc_and_aoi/config/configuration.json" "${SCRIPT_DIR}/opt/loc_and_aoi/config/configuration.json"
        echo "✅ 已复制配置文件到 opt/loc_and_aoi/config/"
    fi
fi

# 设置环境变量
export LD_LIBRARY_PATH="/opt/lib:${LD_LIBRARY_PATH}"

# 清理旧进程
pkill -9 -f "lpls" 2>/dev/null || true
sleep 1

# 检查端口
if lsof -i :8080 >/dev/null 2>&1; then
    echo "⚠️  警告: 端口 8080 已被占用"
    echo "   尝试清理..."
    fuser -k 8080/tcp 2>/dev/null || true
    sleep 1
fi

echo ""
echo "=========================================="
echo "启动应用..."
echo "=========================================="
echo "可执行文件: $LPLS_BIN"
echo "配置文件: ${SCRIPT_DIR}/opt/loc_and_aoi/config/configuration.json"
echo "端口: 8080"
echo "相机模式: mock"
echo "日志级别: 4 (DEBUG)"
echo ""

# 运行应用（后台运行，10秒后检查）
timeout 10 "$LPLS_BIN" -p 8080 -c mock -l 4 -o 1 > /tmp/lpls_test.log 2>&1 &
APP_PID=$!

echo "应用 PID: $APP_PID"
echo "等待应用启动..."
sleep 3

# 检查进程是否还在运行
if ps -p $APP_PID > /dev/null 2>&1; then
    echo "✅ 应用正在运行"
    
    # 检查日志中的关键信息
    if [ -f /tmp/lpls_test.log ]; then
        echo ""
        echo "=========================================="
        echo "应用日志（前 30 行）:"
        echo "=========================================="
        head -30 /tmp/lpls_test.log
        echo ""
        
        # 检查算法库工厂相关日志
        if grep -i "AlgoLibFactory" /tmp/lpls_test.log > /dev/null; then
            echo "✅ 找到算法库工厂日志:"
            grep -i "AlgoLibFactory" /tmp/lpls_test.log | head -5
        else
            echo "⚠️  未找到算法库工厂日志（可能还未初始化）"
        fi
        
        # 检查错误
        if grep -i "error\|fatal\|exception" /tmp/lpls_test.log > /dev/null; then
            echo ""
            echo "⚠️  发现错误信息:"
            grep -i "error\|fatal\|exception" /tmp/lpls_test.log | head -5
        fi
    fi
    
    # 检查 HTTP 接口
    sleep 2
    if curl -sf http://localhost:8080/get_run_status > /dev/null 2>&1; then
        echo ""
        echo "✅ HTTP 接口可访问"
    else
        echo ""
        echo "⚠️  HTTP 接口暂不可访问（可能还在初始化）"
    fi
    
    # 停止应用
    echo ""
    echo "停止应用..."
    kill $APP_PID 2>/dev/null || true
    wait $APP_PID 2>/dev/null || true
    sleep 1
    
    echo "✅ 应用已停止"
else
    echo "❌ 应用已退出（可能启动失败）"
    if [ -f /tmp/lpls_test.log ]; then
        echo ""
        echo "错误日志:"
        cat /tmp/lpls_test.log
    fi
    exit 1
fi

echo ""
echo "=========================================="
echo "测试完成"
echo "=========================================="
