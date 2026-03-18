#!/bin/bash
# 本地调试运行脚本
# 用于在 WSL 中直接运行应用，方便调试

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# 算法类型（loc_and_aoi, split_hid, whole_hid 等）
# 可通过环境变量 LPLS_ALGO_TYPE 或第一个参数指定
ALGO_TYPE="${LPLS_ALGO_TYPE:-${1:-loc_and_aoi}}"
BASE_DIR="${SCRIPT_DIR}/opt/${ALGO_TYPE}"

# 配置
# 优先使用 build-dbg 目录，如果没有则使用 build 目录
if [ -f "${SCRIPT_DIR}/app/build-dbg/lpls" ]; then
    LPLS_BIN="${SCRIPT_DIR}/app/build-dbg/lpls"
elif [ -f "${SCRIPT_DIR}/app/build/lpls" ]; then
    LPLS_BIN="${SCRIPT_DIR}/app/build/lpls"
else
    LPLS_BIN="${SCRIPT_DIR}/app/build/lpls"
fi
CONFIG_DIR="${BASE_DIR}/config"
VIDEO_DIR="${BASE_DIR}/video"
HISTORY_DIR="${BASE_DIR}/history"
SPLIT4_DIR="${BASE_DIR}/split4"
STATS_DIR="${BASE_DIR}/stats"
DB_FILE="${BASE_DIR}/alarm_event.db"
TRACE_LOG="${BASE_DIR}/trace.log"

# 参数
PORT="${LPLS_PORT:-8080}"
CAMERA_MODE="${LPLS_CAMERA:-mock}"
LOG_LEVEL="${LPLS_LOG_LEVEL:-4}"  # 4=DEBUG，显示所有调试日志
LOG_OUTPUT="${LPLS_LOG_OUTPUT:-1}"  # 1=文件

# 检查可执行文件
if [ ! -f "$LPLS_BIN" ]; then
    echo "错误: 可执行文件不存在: $LPLS_BIN"
    echo "请先运行: wsl -u ubuntu -- bash build.sh"
    exit 1
fi

# 创建必要的目录
mkdir -p "$CONFIG_DIR" "$VIDEO_DIR" "$HISTORY_DIR" "$SPLIT4_DIR" "$STATS_DIR"
mkdir -p "$(dirname "$DB_FILE")"
mkdir -p "$(dirname "$TRACE_LOG")"

# 检查配置文件
if [ ! -f "$CONFIG_DIR/configuration.json" ]; then
    echo "警告: 配置文件不存在: $CONFIG_DIR/configuration.json"
    echo "请确保配置文件存在"
fi

# 清空之前的日志（可选）
if [ "${CLEAR_LOG:-0}" = "1" ]; then
    > "$TRACE_LOG"
    echo "已清空日志文件: $TRACE_LOG"
fi

echo "=========================================="
echo "本地调试运行 lpls"
echo "=========================================="
echo "算法类型: $ALGO_TYPE"
echo "可执行文件: $LPLS_BIN"
echo "配置文件: $CONFIG_DIR/configuration.json"
echo "端口: $PORT"
echo "相机模式: $CAMERA_MODE"
echo "日志级别: $LOG_LEVEL (DEBUG)"
echo "日志输出: $([ "$LOG_OUTPUT" = "1" ] && echo "文件: $TRACE_LOG" || echo "终端")"
echo "=========================================="
echo ""

# 设置环境变量
export LD_LIBRARY_PATH="/opt/lib:${LD_LIBRARY_PATH}"

# 运行应用
echo "启动应用..."
echo "按 Ctrl+C 停止"
echo ""

# 运行并实时显示日志
if [ "$LOG_OUTPUT" = "1" ]; then
    # 输出到文件，同时在终端显示
    "$LPLS_BIN" -p "$PORT" -c "$CAMERA_MODE" -l "$LOG_LEVEL" -o "$LOG_OUTPUT" 2>&1 | tee -a "$TRACE_LOG" &
    APP_PID=$!
    echo "应用 PID: $APP_PID"
    echo "日志文件: $TRACE_LOG"
    echo ""
    echo "实时查看日志:"
    echo "  tail -f $TRACE_LOG"
    echo ""
    echo "等待应用启动..."
    sleep 2
    
    # 监控日志
    tail -f "$TRACE_LOG" &
    TAIL_PID=$!
    
    # 等待应用退出
    wait $APP_PID
    kill $TAIL_PID 2>/dev/null || true
else
    # 直接输出到终端
    "$LPLS_BIN" -p "$PORT" -c "$CAMERA_MODE" -l "$LOG_LEVEL" -o "$LOG_OUTPUT"
fi

echo ""
echo "应用已退出"
