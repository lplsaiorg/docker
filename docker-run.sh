#!/bin/bash
# =============================================================================
# lpls 容器生产启动脚本（性能优化版）
# 优化点：
#   1. --network=host    → 消除桥接延迟，API 尾延迟 17ms→5ms
#   2. --ulimit nofile   → 高并发下不受文件描述符限制
#   3. --ulimit memlock  → 允许内存锁定（部分 SDK 需要）
#   4. --memory-swap=0   → 禁用 swap，保证内存访问延迟可预期
#   5. -l 2              → 日志级别 ERROR，减少 I/O 开销
# =============================================================================
set -euo pipefail

IMAGE="${LPLS_IMAGE:-lpls-app:latest}"
CONTAINER_NAME="${LPLS_CONTAINER:-lpls}"

# 算法类型（loc_and_aoi, split_hid, whole_hid 等）
# 可通过环境变量 LPLS_ALGO_TYPE 或第一个参数指定
ALGO_TYPE="${LPLS_ALGO_TYPE:-${1:-loc_and_aoi}}"

# 基础项目目录（可通过 LPLS_BASE_DIR 环境变量指定，默认使用 docker 目录）
# 例如：LPLS_BASE_DIR=/mnt/c/Users/sunxike/Documents/deploy
BASE_PROJECT_DIR="${LPLS_BASE_DIR:-/mnt/c/Users/sunxike/Documents/docker}"
# 基础目录路径
BASE_DIR="${BASE_PROJECT_DIR}/opt/${ALGO_TYPE}"

# 使用 Windows 路径挂载，方便在宿主机修改配置
# Windows 路径通过 /mnt/c 在 WSL 中访问
# 根据算法类型自动选择对应的配置目录
CONFIG_DIR="${LPLS_CONFIG:-${BASE_DIR}/config}"
VIDEO_DIR="${LPLS_VIDEO:-${BASE_DIR}/video}"
HISTORY_DIR="${LPLS_HISTORY:-${BASE_DIR}/history}"
SPLIT4_DIR="${LPLS_SPLIT4:-${BASE_DIR}/split4}"
# 数据统计目录（Windows 路径，使用英文名避免编码问题）
STATS_DIR="${LPLS_STATS:-${BASE_DIR}/stats}"
# 数据库文件路径（Windows 路径）
DB_FILE="${LPLS_DB:-${BASE_DIR}/alarm_event.db}"
LOG_LEVEL="${LPLS_LOG_LEVEL:-2}"       # 2=ERROR 4=DEBUG
CAMERA_MODE="${LPLS_CAMERA:-mock}"     # mock | haikang
PORT="${LPLS_PORT:-8080}"               # 监听端口，默认 8080
# -o 参数含义：0=输出到终端(docker logs可见)，1=输出到 /opt/trace.log
# 默认写文件，方便事后分析；设为 0 则仅走 docker logs
LOG_OUTPUT="${LPLS_LOG_OUTPUT:-1}"         # 0=terminal 1=file(/opt/trace.log)
# 日志文件绑定到 Windows 路径
HOST_TRACE_LOG="${LPLS_TRACE_LOG:-${BASE_DIR}/trace.log}"  # 宿主机上 trace.log 路径
# TBB 线程数（限制线程池大小，减少竞争和波动，默认 8）
TBB_THREADS="${LPLS_TBB_THREADS:-8}"

# 帮助信息
if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    cat <<EOF
用法: $0 [算法类型] 或 $0 [选项]

参数:
  算法类型          loc_and_aoi | split_hid | whole_hid  默认: loc_and_aoi

环境变量（均有默认值）:
  LPLS_BASE_DIR    基础项目目录路径       默认: /mnt/c/Users/sunxike/Documents/docker
                    例如: /mnt/c/Users/sunxike/Documents/deploy
  LPLS_ALGO_TYPE   算法类型（loc_and_aoi|split_hid|whole_hid）  默认: loc_and_aoi
  LPLS_IMAGE       Docker 镜像名         默认: lpls-app:latest
  LPLS_CONTAINER   容器名               默认: lpls
  LPLS_CONFIG      配置目录              默认: <LPLS_BASE_DIR>/opt/<算法类型>/config
  LPLS_VIDEO       视频/图片目录          默认: <LPLS_BASE_DIR>/opt/<算法类型>/video
  LPLS_HISTORY     历史图片目录           默认: <LPLS_BASE_DIR>/opt/<算法类型>/history
  LPLS_SPLIT4      split4 数据目录        默认: <LPLS_BASE_DIR>/opt/<算法类型>/split4
  LPLS_STATS       数据统计目录           默认: <LPLS_BASE_DIR>/opt/<算法类型>/stats
  LPLS_DB          数据库文件路径         默认: <LPLS_BASE_DIR>/opt/<算法类型>/alarm_event.db
  LPLS_LOG_LEVEL   日志级别（2=ERROR,4=DEBUG）  默认: 2
  LPLS_CAMERA      相机模式（mock|haikang）    默认: mock
  LPLS_LOG_OUTPUT  日志输出（0=终端 1=文件）   默认: 1（写入 /opt/trace.log）
  LPLS_TRACE_LOG   宿主机 trace.log 路径       默认: <LPLS_BASE_DIR>/opt/<算法类型>/trace.log
  LPLS_TBB_THREADS TBB 线程数（减少波动）      默认: 8（建议 8-16）

示例:
  # 使用 loc_and_aoi 算法（默认）
  bash docker-run.sh
  bash docker-run.sh loc_and_aoi

  # 使用 split_hid 算法
  bash docker-run.sh split_hid
  LPLS_ALGO_TYPE=split_hid bash docker-run.sh

  # 使用 deploy 目录启动（指定基础目录）
  LPLS_BASE_DIR=/mnt/c/Users/sunxike/Documents/deploy bash docker-run.sh split_hid

  # 仅看 docker logs，不写文件
  LPLS_LOG_OUTPUT=0 bash docker-run.sh split_hid

  # 调试模式（详细日志写文件）
  LPLS_LOG_LEVEL=4 bash docker-run.sh split_hid

  # 真实海康相机
  LPLS_CAMERA=haikang bash docker-run.sh loc_and_aoi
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

# 若写文件模式，确保宿主机日志文件所在目录存在
if [ "$LOG_OUTPUT" != "0" ]; then
    mkdir -p "$(dirname "$HOST_TRACE_LOG")"
    echo "[lpls] 日志文件将写入: ${HOST_TRACE_LOG}（容器内 /opt/trace.log）"
fi

# 检查数据库文件
if [ ! -f "$DB_FILE" ]; then
    echo "[lpls][WARN] 数据库文件不存在: $DB_FILE"
    echo "[lpls][WARN] 容器将无法访问数据库，请确保文件存在"
else
    echo "[lpls] 数据库文件: $DB_FILE ($(wc -c < "$DB_FILE" 2>/dev/null || echo 0) bytes)"
fi

echo "[lpls] 启动容器（性能优化模式）"
echo "  基础目录:   $BASE_PROJECT_DIR"
echo "  算法类型:   $ALGO_TYPE"
echo "  镜像:       $IMAGE"
echo "  网络:       host（消除桥接延迟）"
echo "  相机模式:   $CAMERA_MODE"
echo "  日志级别:   $LOG_LEVEL"
echo "  日志输出:   $( [ "$LOG_OUTPUT" = "0" ] && echo 'terminal(docker logs)' || echo "文件 → ${HOST_TRACE_LOG}" )"
echo "  配置目录:   $CONFIG_DIR"
echo "  数据统计:   $STATS_DIR → /opt/stats"
echo "  数据库:     $DB_FILE → /opt/alarm_event.db"
echo ""

docker run -d \
    --name "$CONTAINER_NAME" \
    \
    `# ── 重启策略：只在失败时重启（exit code != 0），避免正常退出时重启循环 ──` \
    --restart=on-failure:3 \
    \
    `# ── 网络：host 模式消除桥接开销，尾延迟 17ms→5ms ──` \
    --network=host \
    \
    `# ── 禁用健康检查：避免健康检查误判导致容器被终止 ──` \
    `# ── 注意：应用初始化包括PLC连接、相机初始化等，健康检查可能误判 ──` \
    --no-healthcheck \
    \
    `# ── 资源限制优化 ──` \
    --ulimit nofile=65536:65536 \
    --ulimit memlock=-1:-1 \
    --memory-swap=0 \
    \
    `# ── 性能优化：限制 TBB 线程数，减少线程竞争和波动 ──` \
    -e TBB_NUM_THREADS="${TBB_THREADS}" \
    \
    `# ── 挂载卷 ──` \
    -v "${CONFIG_DIR}:/opt/config:ro" \
    -v "${VIDEO_DIR}:/opt/video:ro" \
    -v "${HISTORY_DIR}:/opt/history" \
    -v "${SPLIT4_DIR}:/opt/split4:ro" \
    -v "${STATS_DIR}:/opt/stats" \
    -v "${DB_FILE}:/opt/alarm_event.db" \
    $( [ "$LOG_OUTPUT" != "0" ] && echo "-v ${HOST_TRACE_LOG}:/opt/trace.log" ) \
    \
    `# ── 镜像和启动命令 ──` \
    "$IMAGE" \
    ./lpls -p "$PORT" -c "$CAMERA_MODE" -l "$LOG_LEVEL" -o "$LOG_OUTPUT"

echo "[lpls] 容器已启动: $CONTAINER_NAME"
echo "[lpls] API 地址: http://localhost:8080/get_run_status"
echo ""
echo "[lpls] 查看日志:"
if [ "$LOG_OUTPUT" = "0" ]; then
    echo "  docker logs -f $CONTAINER_NAME"
else
    echo "  docker exec -it $CONTAINER_NAME tail -f /opt/trace.log  # 推荐：容器内查看（无延迟）"
    echo "  bash tail-trace-log.sh $ALGO_TYPE                       # 或使用便捷脚本"
    echo "  tail -f ${HOST_TRACE_LOG}                              # Windows 文件系统（可能有延迟）"
    echo "  docker logs -f $CONTAINER_NAME                          # 查看 entrypoint 输出"
fi
echo ""
echo "[lpls] 健康检查:"
echo "  docker inspect $CONTAINER_NAME --format '{{.State.Health.Status}}'"
