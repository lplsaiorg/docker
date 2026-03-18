#!/bin/bash
# =============================================================================
# lpls 项目统一构建脚本
# 用途: 在 WSL2 本地构建 或 构建 Docker 镜像
# 使用:
#   ./build.sh                  # 本地 WSL2 构建
#   ./build.sh --docker         # 构建 Docker 镜像
#   ./build.sh --docker --push  # 构建并推送镜像
#   ./build.sh --clean          # 清理所有构建产物
#   ./build.sh --algo-only      # 只构建算法库
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$SCRIPT_DIR"

# 配置项
IMAGE_NAME="lpls-app"
IMAGE_TAG="$(date +%Y%m%d)"
REGISTRY=""   # 例如: "registry.example.com/"
JOBS=$(nproc)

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

# 解析参数
BUILD_DOCKER=false
PUSH_IMAGE=false
CLEAN_BUILD=false
ALGO_ONLY=false
EXPORT_IMAGE=false
ALGO_TYPE=""

for arg in "$@"; do
    case $arg in
        --docker)    BUILD_DOCKER=true ;;
        --push)      PUSH_IMAGE=true ;;
        --clean)     CLEAN_BUILD=true ;;
        --algo-only) ALGO_ONLY=true ;;
        --export)    EXPORT_IMAGE=true ;;
        --algo=*)    ALGO_TYPE="${arg#*=}" ;;
        --help|-h)
            echo "用法: $0 [选项]"
            echo "  (无参数)    本地 WSL2 构建"
            echo "  --docker    构建 Docker 镜像"
            echo "  --push      构建完成后推送镜像"
            echo "  --export    构建完成后导出镜像（需要 --docker）"
            echo "  --algo=TYPE 指定算法类型（split_hid|whole_hid|loc_and_aoi），用于导出"
            echo "  --clean     清理所有构建产物"
            echo "  --algo-only 只构建算法库 (loc_and_aoi)"
            exit 0
            ;;
    esac
done

# ─────────────────────────────────────────────────────────────────────────────
# 清理函数
# ─────────────────────────────────────────────────────────────────────────────
clean_build() {
    log_info "清理构建产物..."
    rm -rf "$BUILD_DIR/loc_and_aoi/build"
    rm -rf "$BUILD_DIR/whole_hid/build"
    rm -rf "$BUILD_DIR/app/build"
    log_ok "清理完成"
}

# ─────────────────────────────────────────────────────────────────────────────
# 检查依赖
# ─────────────────────────────────────────────────────────────────────────────
check_deps() {
    log_info "检查构建依赖..."

    local missing=()

    # 检查编译器
    command -v cmake  >/dev/null 2>&1 || missing+=("cmake")
    command -v g++    >/dev/null 2>&1 || missing+=("g++ (build-essential)")
    command -v ninja  >/dev/null 2>&1 || missing+=("ninja-build")

    # 检查 OpenCV
    pkg-config --exists opencv4 2>/dev/null || \
    pkg-config --exists opencv  2>/dev/null || missing+=("libopencv-dev")

    # 检查 Boost
    pkg-config --exists boost 2>/dev/null || \
    [ -d /usr/include/boost ] || missing+=("libboost-all-dev")

    # 检查 OpenVINO
    OPENVINO_PATH="/opt/app/openvino/openvino_toolkit_ubuntu20_2025.0.0"
    if [ ! -d "$OPENVINO_PATH" ]; then
        missing+=("OpenVINO (路径: $OPENVINO_PATH 不存在)")
    fi

    if [ ${#missing[@]} -gt 0 ]; then
        log_warn "缺少以下依赖："
        for dep in "${missing[@]}"; do
            echo "    - $dep"
        done
        echo ""
        echo "请先运行: bash setup-wsl-dev.sh"
        exit 1
    fi

    # 检查私有依赖（警告级别，不中断）
    [ -d /opt/MVS/include ] || \
        log_warn "/opt/MVS/include 不存在 - 海康威视 SDK 未安装，app 模块编译会失败"
    [ -d /opt/lib ] && ls /opt/lib/*.so >/dev/null 2>&1 || \
        log_warn "/opt/lib/ 中没有 .so 文件 - 自定义库未安装，app 模块编译会失败"

    log_ok "依赖检查通过"
}

# ─────────────────────────────────────────────────────────────────────────────
# 本地构建：算法库 → libalgo_lib_*.so
# 支持构建 loc_and_aoi, split_hid, whole_hid 三个算法库
# ─────────────────────────────────────────────────────────────────────────────
build_algo_lib() {
    local algo_dirs=("loc_and_aoi" "split_hid" "whole_hid")
    local algo_names=("loc" "split_hid" "whole_hid")
    
    for i in "${!algo_dirs[@]}"; do
        local algo_dir="${algo_dirs[$i]}"
        local algo_name="${algo_names[$i]}"
        local lib_name="libalgo_lib_${algo_name}.so"
        
        log_info "构建算法库 ${algo_dir}..."
        mkdir -p "$BUILD_DIR/${algo_dir}/build"

    cmake \
            -S "$BUILD_DIR/${algo_dir}" \
            -B "$BUILD_DIR/${algo_dir}/build" \
        -DCMAKE_BUILD_TYPE=Release \
        -G Ninja \
        -DCMAKE_VERBOSE_MAKEFILE=OFF

        cmake --build "$BUILD_DIR/${algo_dir}/build" --parallel "$JOBS"

        # 安装到 /opt/lib，使用不同的名称
        if [ -f "$BUILD_DIR/${algo_dir}/build/libalgo_lib.so" ]; then
            sudo cp "$BUILD_DIR/${algo_dir}/build/libalgo_lib.so" "/opt/lib/${lib_name}"
            log_ok "${lib_name} 已安装到 /opt/lib/"
        else
            log_error "${algo_dir} 构建失败，未找到 libalgo_lib.so"
        fi
    done
    
    # 创建默认符号链接指向 loc_and_aoi（向后兼容）
    if [ -f "/opt/lib/libalgo_lib_loc.so" ]; then
        sudo ln -sf "/opt/lib/libalgo_lib_loc.so" "/opt/lib/libalgo_lib.so"
        log_ok "已创建默认符号链接 libalgo_lib.so -> libalgo_lib_loc.so"
    fi
    
    sudo ldconfig
    log_ok "所有算法库构建完成"
}

# ─────────────────────────────────────────────────────────────────────────────
# 本地构建：app → lpls 可执行文件
# ─────────────────────────────────────────────────────────────────────────────
build_app() {
    log_info "构建主程序 app..."
    mkdir -p "$BUILD_DIR/app/build"

    cmake \
        -S "$BUILD_DIR/app" \
        -B "$BUILD_DIR/app/build" \
        -DCMAKE_BUILD_TYPE=Release \
        -G Ninja \
        -DCMAKE_VERBOSE_MAKEFILE=OFF

    cmake --build "$BUILD_DIR/app/build" --parallel "$JOBS"

    if [ -f "$BUILD_DIR/app/build/lpls" ]; then
        log_ok "lpls 可执行文件构建成功: $BUILD_DIR/app/build/lpls"
    else
        log_error "lpls 构建失败"
    fi
}

# ─────────────────────────────────────────────────────────────────────────────
# Docker 镜像构建
# ─────────────────────────────────────────────────────────────────────────────
build_docker() {
    log_info "检查 Docker 和 deps/ 目录..."

    # 检查 docker
    command -v docker >/dev/null 2>&1 || log_error "Docker 未安装"

    # 检查 deps/ 目录结构
    local deps_ok=true
    [ -d "$BUILD_DIR/deps/opt/lib" ]     || { log_warn "缺少 deps/opt/lib/ 目录"; deps_ok=false; }
    [ -d "$BUILD_DIR/deps/opt/include" ] || { log_warn "缺少 deps/opt/include/ 目录"; deps_ok=false; }
    # 海康威视 MVS SDK 现在直接使用 zip 包安装，不再需要 deps/MVS/
    [ -f "$BUILD_DIR/MVS_Linux_STD_V4.6.3_260205.zip" ] || { log_warn "缺少 MVS_Linux_STD_V4.6.3_260205.zip（海康 SDK 安装包）"; deps_ok=false; }

    if [ "$deps_ok" = false ]; then
        echo ""
        echo "请在项目根目录准备以下文件/目录："
        echo ""
        echo "  deps/"
        echo "  ├── opt/"
        echo "  │   ├── lib/                          <- 自定义 .so 库"
        echo "  │   └── include/                      <- 自定义头文件"
        echo "  MVS_Linux_STD_V4.6.3_260205.zip       <- 海康威视 SDK 安装包"
        echo ""
        # 检查是否在交互式终端中
        if [ -t 0 ]; then
        read -p "依赖不完整，是否仍然继续构建? (y/N) " -n 1 -r
        echo
        [[ $REPLY =~ ^[Yy]$ ]] || exit 1
        else
            log_warn "非交互模式，自动继续构建（依赖可能不完整）"
        fi
    fi

    local full_image="${REGISTRY}${IMAGE_NAME}:${IMAGE_TAG}"
    log_info "开始构建 Docker 镜像: $full_image"

    docker build \
        --tag "$full_image" \
        --tag "${REGISTRY}${IMAGE_NAME}:latest" \
        --build-arg BUILDKIT_INLINE_CACHE=1 \
        --progress=plain \
        "$BUILD_DIR"

    log_ok "镜像构建成功: $full_image"

    # 显示镜像大小
    docker images "$IMAGE_NAME" --format "  大小: {{.Size}}"

    if [ "$PUSH_IMAGE" = true ]; then
        log_info "推送镜像到仓库..."
        docker push "$full_image"
        docker push "${REGISTRY}${IMAGE_NAME}:latest"
        log_ok "镜像推送成功"
    fi

    # 导出镜像（如果启用）
    if [ "$EXPORT_IMAGE" = true ] || [ -n "$ALGO_TYPE" ]; then
        # 如果没有指定算法类型，尝试自动检测
        if [ -z "$ALGO_TYPE" ]; then
            CURRENT_LIB=$(readlink -f /opt/lib/libalgo_lib.so 2>/dev/null || echo "")
            if [[ "$CURRENT_LIB" == *"whole_hid"* ]]; then
                ALGO_TYPE="whole_hid"
            elif [[ "$CURRENT_LIB" == *"split_hid"* ]]; then
                ALGO_TYPE="split_hid"
            elif [[ "$CURRENT_LIB" == *"loc"* ]]; then
                ALGO_TYPE="loc_and_aoi"
            else
                ALGO_TYPE="loc_and_aoi"  # 默认
            fi
            log_info "自动检测到算法类型: $ALGO_TYPE"
        fi

        BACKUP_DIR="${BUILD_DIR}/opt/${ALGO_TYPE}"
        TIMESTAMP=$(date +%Y%m%d_%H%M%S)
        BACKUP_FILE="${BACKUP_DIR}/lpls-app-latest-${ALGO_TYPE}-${TIMESTAMP}.tar"
        BACKUP_FILE_LATEST="${BACKUP_DIR}/lpls-app-latest-${ALGO_TYPE}.tar"

        log_info "导出镜像到: $BACKUP_FILE"
        log_info "镜像大小约 1GB，导出可能需要几分钟..."

        # 创建备份目录
        mkdir -p "$BACKUP_DIR"

        # 导出镜像（使用管道方式，避免 Windows 挂载文件系统的权限问题）
        log_info "正在导出镜像（这可能需要几分钟）..."
        docker save "${REGISTRY}${IMAGE_NAME}:latest" > "$BACKUP_FILE" 2>&1
        EXPORT_STATUS=$?

        if [ $EXPORT_STATUS -eq 0 ] && [ -f "$BACKUP_FILE" ] && [ -s "$BACKUP_FILE" ]; then
            log_ok "镜像导出成功"
            
            # 获取文件大小
            FILE_SIZE=$(du -h "$BACKUP_FILE" 2>/dev/null | cut -f1 || echo "未知")
            log_ok "备份文件: $BACKUP_FILE"
            log_ok "文件大小: $FILE_SIZE"
            
            # 创建最新备份的链接
            if [ -f "$BACKUP_FILE" ]; then
                [ -f "$BACKUP_FILE_LATEST" ] && rm -f "$BACKUP_FILE_LATEST"
                cp "$BACKUP_FILE" "$BACKUP_FILE_LATEST"
                log_ok "已创建最新备份链接: $BACKUP_FILE_LATEST"
            fi
        else
            log_warn "镜像导出失败（退出码: $EXPORT_STATUS）"
            [ -f "$BACKUP_FILE" ] && rm -f "$BACKUP_FILE"
        fi
    fi

    echo ""
    echo "运行容器命令："
    echo "  docker run -d --name lpls \\"
    echo "    -v /opt/config:/opt/config \\"
    echo "    $full_image"
}

# ─────────────────────────────────────────────────────────────────────────────
# 主流程
# ─────────────────────────────────────────────────────────────────────────────
echo ""
echo "=================================================="
echo "  lpls 项目构建脚本"
echo "=================================================="
echo ""

if [ "$CLEAN_BUILD" = true ]; then
    clean_build
    exit 0
fi

if [ "$BUILD_DOCKER" = true ]; then
    build_docker
else
    # 本地 WSL2 构建
    check_deps

    if [ "$ALGO_ONLY" = true ]; then
        build_algo_lib
    else
        build_algo_lib
        build_app
    fi

    echo ""
    echo "=================================================="
    log_ok "本地构建完成！"
    echo "  可执行文件: $BUILD_DIR/app/build/lpls"
    echo "  算法库:     /opt/lib/libalgo_lib.so"
    echo ""
    echo "  运行: $BUILD_DIR/app/build/lpls"
    echo "=================================================="
fi
