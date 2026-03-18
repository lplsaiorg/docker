#!/bin/bash
# =============================================================================
# lpls 容器启动脚本（支持 USB 摄像头）
# 基于 docker-run.sh，添加 USB 设备访问支持
# =============================================================================
set -euo pipefail

# 继承 docker-run.sh 的所有配置
IMAGE="${LPLS_IMAGE:-lpls-app:latest}"
CONTAINER_NAME="${LPLS_CONTAINER:-lpls}"

# 算法类型（loc_and_aoi, split_hid, whole_hid 等）
# 可通过环境变量 LPLS_ALGO_TYPE 或第一个参数指定
ALGO_TYPE="${LPLS_ALGO_TYPE:-${1:-loc_and_aoi}}"
# 基础目录路径
BASE_DIR="/mnt/c/Users/sunxike/Documents/docker/opt/${ALGO_TYPE}"

# 使用 Windows 路径挂载，方便在宿主机修改配置
# Windows 路径通过 /mnt/c 在 WSL 中访问
# 根据算法类型自动选择对应的配置目录
CONFIG_DIR="${LPLS_CONFIG:-${BASE_DIR}/config}"
VIDEO_DIR="${LPLS_VIDEO:-${BASE_DIR}/video}"
HISTORY_DIR="${LPLS_HISTORY:-${BASE_DIR}/history}"
SPLIT4_DIR="${LPLS_SPLIT4:-${BASE_DIR}/split4}"
STATS_DIR="${LPLS_STATS:-${BASE_DIR}/stats}"
DB_FILE="${LPLS_DB:-${BASE_DIR}/alarm_event.db}"
LOG_LEVEL="${LPLS_LOG_LEVEL:-2}"
CAMERA_MODE="${LPLS_CAMERA:-haikang}"  # 默认使用真实相机
PORT="${LPLS_PORT:-8080}"
LOG_OUTPUT="${LPLS_LOG_OUTPUT:-1}"
HOST_TRACE_LOG="${LPLS_TRACE_LOG:-${BASE_DIR}/trace.log}"
TBB_THREADS="${LPLS_TBB_THREADS:-8}"

# USB 设备访问配置
ENABLE_USB="${LPLS_ENABLE_USB:-true}"  # 是否启用 USB 设备访问

# 帮助信息
if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    cat <<EOF
用法: $0 [算法类型] 或 $0 [选项]

参数:
  算法类型          loc_and_aoi | split_hid | whole_hid  默认: loc_and_aoi

环境变量:
  LPLS_ALGO_TYPE   算法类型（loc_and_aoi|split_hid|whole_hid）  默认: loc_and_aoi
  LPLS_ENABLE_USB  是否启用 USB 设备访问    默认: true
  其他变量同 docker-run.sh

示例:
  # 使用 loc_and_aoi 算法，启用 USB 摄像头（默认）
  bash docker-run-usb.sh
  bash docker-run-usb.sh loc_and_aoi

  # 使用 split_hid 算法，启用 USB 摄像头
  bash docker-run-usb.sh split_hid
  LPLS_ALGO_TYPE=split_hid bash docker-run-usb.sh

  # 禁用 USB 设备访问
  LPLS_ENABLE_USB=false bash docker-run-usb.sh split_hid
EOF
    exit 0
fi

# 停止并删除已有容器
if docker ps -q --filter "name=^${CONTAINER_NAME}$" | grep -q .; then
    echo "[lpls] 停止旧容器: $CONTAINER_NAME"
    docker stop "$CONTAINER_NAME" >/dev/null
fi
if docker ps -aq --filter "name=^${CONTAINER_NAME}$" | grep -q .; then
    docker rm "$CONTAINER_NAME" >/dev/null
fi

# 检查 USB 设备
if [ "$ENABLE_USB" = "true" ]; then
    if [ -d "/dev/bus/usb" ]; then
        echo "[lpls] 检测到 USB 设备，将挂载 /dev/bus/usb"
    else
        echo "[lpls][WARN] 未找到 /dev/bus/usb，USB 设备访问可能不可用"
    fi
fi

# 准备 docker run 命令
DOCKER_RUN_CMD="docker run -d \
    --name $CONTAINER_NAME \
    --restart=on-failure:3 \
    --network=host \
    --ulimit nofile=65536:65536 \
    --ulimit memlock=-1:-1 \
    --memory-swap=0 \
    -e TBB_NUM_THREADS=\"${TBB_THREADS}\" \
    -v \"${CONFIG_DIR}:/opt/config:ro\" \
    -v \"${VIDEO_DIR}:/opt/video:ro\" \
    -v \"${HISTORY_DIR}:/opt/history\" \
    -v \"${SPLIT4_DIR}:/opt/split4:ro\" \
    -v \"${STATS_DIR}:/opt/stats\" \
    -v \"${DB_FILE}:/opt/alarm_event.db\""

# 添加 USB 设备挂载（如果启用）
if [ "$ENABLE_USB" = "true" ] && [ -d "/dev/bus/usb" ]; then
    DOCKER_RUN_CMD="$DOCKER_RUN_CMD --device=/dev/bus/usb"
    echo "[lpls] USB 设备访问已启用"
fi

# 添加日志文件挂载
if [ "$LOG_OUTPUT" != "0" ]; then
    mkdir -p "$(dirname "$HOST_TRACE_LOG")"
    DOCKER_RUN_CMD="$DOCKER_RUN_CMD -v \"${HOST_TRACE_LOG}:/opt/trace.log\""
fi

# 完成命令
DOCKER_RUN_CMD="$DOCKER_RUN_CMD $IMAGE ./lpls -p $PORT -c $CAMERA_MODE -l $LOG_LEVEL -o $LOG_OUTPUT"

echo "[lpls] 启动容器（USB 摄像头支持）"
echo "  算法类型:   $ALGO_TYPE"
echo "  镜像:       $IMAGE"
echo "  相机模式:   $CAMERA_MODE"
echo "  USB 访问:   $ENABLE_USB"
echo "  配置目录:   $CONFIG_DIR"
echo ""

# 执行命令
eval $DOCKER_RUN_CMD

echo "[lpls] 容器已启动: $CONTAINER_NAME"
echo "[lpls] API 地址: http://localhost:8080/get_run_status"
echo ""
echo "[lpls] 查看日志:"
if [ "$LOG_OUTPUT" = "0" ]; then
    echo "  docker logs -f $CONTAINER_NAME"
else
    echo "  tail -f ${HOST_TRACE_LOG}"
    echo "  docker logs -f $CONTAINER_NAME"
fi
