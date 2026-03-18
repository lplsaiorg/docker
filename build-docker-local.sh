#!/bin/bash
# 基于本地构建的资源构建 Docker 镜像

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$SCRIPT_DIR"

IMAGE_NAME="lpls-app"
# 支持通过环境变量指定版本，默认使用日期
IMAGE_TAG="${LPLS_VERSION:-$(date +%Y%m%d)}"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log_info()  { echo -e "${CYAN}[INFO]${NC} $1"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}   $1"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERR]${NC}  $1"; exit 1; }

echo ""
echo "=================================================="
echo "  基于本地构建的资源构建 Docker 镜像"
echo "=================================================="
echo ""

# 检查本地构建的资源
log_info "检查本地构建的资源..."

# 查找 lpls 可执行文件（仅使用 Release 版本）
LPLS_BINARY=""
if [ -f "$BUILD_DIR/app/build/lpls" ]; then
    LPLS_BINARY="$BUILD_DIR/app/build/lpls"
    log_info "找到 Release 版本: $LPLS_BINARY"
else
    log_error "未找到 Release 版本的 lpls: $BUILD_DIR/app/build/lpls"
    echo "请先运行: bash build.sh"
    echo "注意: 仅支持 Release 版本，不支持 Debug 版本"
    exit 1
fi

# 创建临时构建目录（.dockerignore 会排除 build/ 目录）
mkdir -p "$BUILD_DIR/tmp-docker-build/app/build"
mkdir -p "$BUILD_DIR/tmp-docker-build/opt/lib"

# 复制 lpls 可执行文件
cp "$LPLS_BINARY" "$BUILD_DIR/tmp-docker-build/app/build/lpls"
log_ok "已复制 lpls 到临时目录"

# 复制算法库
if [ -f "/opt/lib/libalgo_lib.so" ]; then
    log_info "找到 /opt/lib/libalgo_lib.so"
    cp /opt/lib/libalgo_lib.so "$BUILD_DIR/tmp-docker-build/opt/lib/libalgo_lib.so"
elif [ -f "$BUILD_DIR/loc_and_aoi/build/libalgo_lib.so" ]; then
    log_info "找到 loc_and_aoi/build/libalgo_lib.so"
    cp "$BUILD_DIR/loc_and_aoi/build/libalgo_lib.so" "$BUILD_DIR/tmp-docker-build/opt/lib/libalgo_lib.so"
else
    log_error "未找到 libalgo_lib.so，请先运行: bash build.sh"
    exit 1
fi
log_ok "已复制 libalgo_lib.so 到临时目录"

LOCAL_LPLS="tmp-docker-build/app/build/lpls"
LOCAL_ALGO_LIB="tmp-docker-build/opt/lib/libalgo_lib.so"

if [ ! -f "$BUILD_DIR/MVS_Linux_STD_V4.6.3_260205.zip" ]; then
    log_warn "未找到 MVS_Linux_STD_V4.6.3_260205.zip"
    log_warn "MVS SDK 安装可能会失败"
fi

log_ok "本地构建资源检查完成"

# 检查 Docker
command -v docker >/dev/null 2>&1 || log_error "Docker 未安装"

# 构建镜像
log_info "开始构建 Docker 镜像: ${IMAGE_NAME}:${IMAGE_TAG}"

docker build \
    -f Dockerfile.local \
    --tag "${IMAGE_NAME}:${IMAGE_TAG}" \
    --tag "${IMAGE_NAME}:latest" \
    --build-arg LOCAL_LPLS_PATH="${LOCAL_LPLS}" \
    --build-arg LOCAL_ALGO_LIB_PATH="${LOCAL_ALGO_LIB}" \
    --progress=plain \
    "$BUILD_DIR"

log_ok "镜像构建成功: ${IMAGE_NAME}:${IMAGE_TAG}"

# 显示镜像大小
docker images "$IMAGE_NAME" --format "  大小: {{.Size}}"

# 清理临时文件
if [ -d "$BUILD_DIR/tmp-docker-build" ]; then
    rm -rf "$BUILD_DIR/tmp-docker-build"
    log_info "已清理临时文件"
fi

echo ""
echo "=================================================="
log_ok "Docker 镜像构建完成！"
echo ""
echo "运行容器命令："
echo "  docker run -d --name lpls \\"
echo "    --network=host \\"
echo "    -v /opt/config:/opt/config:ro \\"
echo "    -v /opt/video:/opt/video:ro \\"
echo "    -v /opt/history:/opt/history \\"
echo "    -v /opt/split4:/opt/split4:ro \\"
echo "    ${IMAGE_NAME}:latest"
echo "=================================================="
