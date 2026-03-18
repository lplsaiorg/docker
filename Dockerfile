# =============================================================================
# lpls 工业视觉应用 - 多阶段 Docker 构建
# 基础系统: Ubuntu 22.04（与 WSL2 开发环境一致）
# 依赖: OpenCV 4.5, Boost 1.74, OpenVINO 2026.0, 海康威视 MVS SDK 4.6.3
# =============================================================================
#
# 构建前提：在项目根目录需要准备：
#   MVS_Linux_STD_V4.6.3_260205.zip  -> 海康威视 MVS SDK 安装包
#
# 构建命令: docker build -t lpls-app:latest .
# =============================================================================

# ─────────────────────────────────────────────────────────────────────────────
# Stage 1: 基础依赖镜像（可缓存）
# ─────────────────────────────────────────────────────────────────────────────
FROM ubuntu:22.04 AS base

ENV DEBIAN_FRONTEND=noninteractive \
    TZ=Asia/Shanghai \
    LANG=C.UTF-8

# 切换国内镜像源（加速 apt 下载）
RUN sed -i 's|http://archive.ubuntu.com|http://mirrors.aliyun.com|g' /etc/apt/sources.list && \
    sed -i 's|http://security.ubuntu.com|http://mirrors.aliyun.com|g' /etc/apt/sources.list

# 安装构建工具和开发库
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    cmake \
    make \
    ninja-build \
    git \
    wget \
    curl \
    ca-certificates \
    pkg-config \
    unzip \
    python3-pip \
    python3-dev \
    libopencv-dev \
    libboost-all-dev \
    libgomp1 \
    libssl-dev \
    libudev-dev \
    && rm -rf /var/lib/apt/lists/*

# 安装 OpenVINO（通过 pip，与本地 WSL2 环境一致）
# 路径名称固定为 openvino_toolkit_ubuntu20_2025.0.0 以匹配 CMakeLists.txt 中的 OPENVINO_ROOT
RUN pip3 install --index-url https://mirrors.aliyun.com/pypi/simple/ openvino==2026.0.0 2>/dev/null || \
    pip3 install openvino==2026.0.0 && \
    OPENVINO_PY=$(python3 -c "import openvino; print(openvino.__path__[0])") && \
    OV_DEST="/opt/app/openvino/openvino_toolkit_ubuntu20_2025.0.0/runtime" && \
    mkdir -p "${OV_DEST}/lib/intel64" "${OV_DEST}/include" && \
    # 复制 .so 库文件
    find "${OPENVINO_PY}/libs" -name "*.so*" -exec cp {} "${OV_DEST}/lib/intel64/" \; 2>/dev/null || true && \
    # 如果 libs 子目录不存在，则在 Python 包目录直接找
    find "${OPENVINO_PY}" -maxdepth 2 -name "libopenvino*.so*" -exec cp {} "${OV_DEST}/lib/intel64/" \; 2>/dev/null || true && \
    # 复制 C++ 头文件
    ( [ -d "${OPENVINO_PY}/include" ] && cp -r "${OPENVINO_PY}/include/"* "${OV_DEST}/include/" ) || true && \
    # 创建无版本号的符号链接（供 CMake 链接）
    cd "${OV_DEST}/lib/intel64" && \
    for lib in libopenvino libopenvino_c libopenvino_ir_frontend; do \
        VERSIONED=$(ls ${lib}.so.* 2>/dev/null | head -1) && \
        [ -n "$VERSIONED" ] && ln -sf "$VERSIONED" "${lib}.so" || true; \
    done && \
    ldconfig && \
    echo "[OK] OpenVINO 安装完成，版本: $(python3 -c 'import openvino; print(openvino.__version__)')"

RUN mkdir -p /opt/lib /opt/include /opt/config /opt/MVS

# ─────────────────────────────────────────────────────────────────────────────
# Stage 2: 构建阶段（编译所有源码）
# ─────────────────────────────────────────────────────────────────────────────
FROM base AS builder

WORKDIR /workspace

# ── 安装海康威视 MVS SDK ──
COPY MVS_Linux_STD_V4.6.3_260205.zip /tmp/MVS_install.zip
RUN cd /tmp && \
    unzip -p MVS_install.zip "MVS-4.6.3_x86_64_20260205.deb" > /tmp/MVS-4.6.3_x86_64_20260205.deb && \
    dpkg -i /tmp/MVS-4.6.3_x86_64_20260205.deb && \
    ldconfig && \
    rm -f /tmp/MVS_install.zip /tmp/MVS-4.6.3_x86_64_20260205.deb && \
    echo "[OK] MVS SDK 安装完成"

# ── 复制项目源码 ──
COPY server/      ./server/
COPY loc_and_aoi/ ./loc_and_aoi/
COPY split_hid/   ./split_hid/
COPY whole_hid/   ./whole_hid/
COPY app/         ./app/

# ── 修复 measurement 头文件相对路径（split4_lib.h 使用 ../measurement/ 相对路径）──
RUN ln -sf /workspace/loc_and_aoi/measurement \
           /workspace/loc_and_aoi/split4_lib/measurement

# ── 构建 server 框架库（含海康 SDK）──
RUN echo ">>> 构建 server 库..." && \
    cmake \
        -S server \
        -B server/build \
        -DCMAKE_BUILD_TYPE=Release \
        -DNO_CLASSIFY=ON \
        -DHAIKANG=ON \
        -G Ninja && \
    cmake --build server/build --parallel $(nproc) && \
    echo ">>> server 库构建完成"

# ── 安装 server 静态库和头文件到 /opt/ ──
RUN echo ">>> 安装 server 库和头文件..." && \
    find server/build -name "*.a" -exec cp {} /opt/lib/ \; && \
    cp server/camera/camera.h                          /opt/include/ 2>/dev/null || true && \
    cp server/camera/mock_camera.h                     /opt/include/ 2>/dev/null || true && \
    cp server/camera/haikang_camera.h                  /opt/include/ 2>/dev/null || true && \
    cp server/camera_manager/camera_manager.h          /opt/include/ 2>/dev/null || true && \
    cp server/classifier_result/classifier_result.h    /opt/include/ 2>/dev/null || true && \
    cp server/config/config.h                          /opt/include/ 2>/dev/null || true && \
    cp server/config/mock_camera_config.h              /opt/include/ 2>/dev/null || true && \
    cp server/config/haikang_camera_config.h           /opt/include/ 2>/dev/null || true && \
    cp server/customized_json_config/customized_json_config.h /opt/include/ 2>/dev/null || true && \
    cp server/database/database.h                      /opt/include/ 2>/dev/null || true && \
    cp server/database/db_utils.h                      /opt/include/ 2>/dev/null || true && \
    cp server/database/running_status.h                /opt/include/ 2>/dev/null || true && \
    cp server/database/sqlite3.h                       /opt/include/ 2>/dev/null || true && \
    cp server/detector/detector.h                      /opt/include/ 2>/dev/null || true && \
    cp server/factory/factory.hpp                      /opt/include/ 2>/dev/null || true && \
    cp server/factory/bound_box/bound_box.h            /opt/include/ 2>/dev/null || true && \
    cp server/factory/target_object/target_object.h    /opt/include/ 2>/dev/null || true && \
    cp server/factory/view/view.h                      /opt/include/ 2>/dev/null || true && \
    cp server/factory/board/board.h                    /opt/include/ 2>/dev/null || true && \
    cp server/factory/product_line/product_line.h      /opt/include/ 2>/dev/null || true && \
    cp server/io_manager/io_manager.h                  /opt/include/ 2>/dev/null || true && \
    cp server/io_manager/*.h                           /opt/include/ 2>/dev/null || true && \
    cp server/logger/logger.h                          /opt/include/ 2>/dev/null || true && \
    cp server/plc/libplctag.h                          /opt/include/ 2>/dev/null || true && \
    cp server/plc/debug.h                              /opt/include/ 2>/dev/null || true && \
    cp server/tracker/tracker.h                        /opt/include/ 2>/dev/null || true && \
    cp server/thread_pool/thread_pool.h                /opt/include/ 2>/dev/null || true && \
    cp server/thread_pool/safe_queue.h                 /opt/include/ 2>/dev/null || true && \
    cp server/shared_utils/shared_utils.h              /opt/include/ 2>/dev/null || true && \
    cp server/shared_utils/timer_utils.hpp             /opt/include/ 2>/dev/null || true && \
    cp server/file_utils/file_utils.h                  /opt/include/ 2>/dev/null || true && \
    cp server/web-server/*.hpp                         /opt/include/ 2>/dev/null || true && \
    cp server/workflow/workflow.h                      /opt/include/ 2>/dev/null || true && \
    cp server/opencv_utils/opencv_utils.h              /opt/include/ 2>/dev/null || true && \
    ( [ -f server/build/version.h ] && cp server/build/version.h /opt/include/ || true ) && \
    # 修复 safe_queue.h：在 #pragma once 后插入 SAFE_QUEUE_DEFINED（防止与 loc_and_aoi/utils.h 冲突）
    grep -q SAFE_QUEUE_DEFINED /opt/include/safe_queue.h || \
        sed -i 's|#pragma once|#pragma once\n\n#ifndef SAFE_QUEUE_DEFINED\n#define SAFE_QUEUE_DEFINED\n#endif|' \
            /opt/include/safe_queue.h && \
    echo ">>> server 安装完成：$(ls /opt/lib/*.a | wc -l) 个库"

# ── 构建三个算法库：loc_and_aoi, split_hid, whole_hid ──
RUN echo ">>> 构建算法库 loc_and_aoi..." && \
    cmake -S loc_and_aoi -B loc_and_aoi/build -DCMAKE_BUILD_TYPE=Release -G Ninja && \
    cmake --build loc_and_aoi/build --parallel $(nproc) && \
    cp loc_and_aoi/build/libalgo_lib.so /opt/lib/libalgo_lib_loc.so && \
    cp loc_and_aoi/app_algo_lib.h /opt/include/ 2>/dev/null || true && \
    cp loc_and_aoi/utils.h /opt/include/ 2>/dev/null || true && \
    echo ">>> loc_and_aoi 构建完成" && \
    \
    echo ">>> 构建算法库 split_hid..." && \
    cmake -S split_hid -B split_hid/build -DCMAKE_BUILD_TYPE=Release -G Ninja && \
    cmake --build split_hid/build --parallel $(nproc) && \
    cp split_hid/build/libalgo_lib.so /opt/lib/libalgo_lib_split_hid.so && \
    echo ">>> split_hid 构建完成" && \
    \
    echo ">>> 构建算法库 whole_hid..." && \
    cmake -S whole_hid -B whole_hid/build -DCMAKE_BUILD_TYPE=Release -G Ninja && \
    cmake --build whole_hid/build --parallel $(nproc) && \
    cp whole_hid/build/libalgo_lib.so /opt/lib/libalgo_lib_whole_hid.so && \
    echo ">>> whole_hid 构建完成" && \
    \
    ln -sf /opt/lib/libalgo_lib_loc.so /opt/lib/libalgo_lib.so && \
    ldconfig && \
    echo ">>> 所有算法库构建完成，默认使用 loc_and_aoi"

# ── 构建主程序 app → lpls ──
RUN echo ">>> 构建主程序 lpls..." && \
    cmake \
        -S app \
        -B app/build \
        -DCMAKE_BUILD_TYPE=Release \
        -DNO_CLASSIFY=ON \
        -DHAIKANG=ON \
        -G Ninja && \
    cmake --build app/build --parallel $(nproc) && \
    echo ">>> lpls 构建完成：$(ls -lh app/build/lpls)"

# ─────────────────────────────────────────────────────────────────────────────
# Stage 3: 运行时镜像（精简）
# ─────────────────────────────────────────────────────────────────────────────
FROM ubuntu:22.04 AS runtime

ENV DEBIAN_FRONTEND=noninteractive \
    TZ=Asia/Shanghai \
    LANG=C.UTF-8

RUN sed -i 's|http://archive.ubuntu.com|http://mirrors.aliyun.com|g' /etc/apt/sources.list && \
    sed -i 's|http://security.ubuntu.com|http://mirrors.aliyun.com|g' /etc/apt/sources.list

# 安装运行时所需的库（按 ldd 精选，移除 highgui/dnn/ml/video/photo/objdetect）
# lpls 实际使用：core/imgproc/imgcodecs/videoio/calib3d/features2d/flann + contrib(aruco,freetype)
RUN apt-get update && apt-get install -y --no-install-recommends \
    libopencv-core4.5d \
    libopencv-imgproc4.5d \
    libopencv-imgcodecs4.5d \
    libopencv-videoio4.5d \
    libopencv-calib3d4.5d \
    libopencv-features2d4.5d \
    libopencv-flann4.5d \
    libopencv-contrib4.5d \
    libboost-system1.74.0 \
    libboost-filesystem1.74.0 \
    libboost-thread1.74.0 \
    libgomp1 \
    libssl3 \
    libudev1 \
    ca-certificates \
    sqlite3 \
    curl \
    fonts-wqy-zenhei \
    && rm -rf /var/lib/apt/lists/*

# 复制所有运行时共享库（3 次 COPY 后合并一次 ldconfig，减少镜像层数）
COPY --from=builder /opt/app/openvino/openvino_toolkit_ubuntu20_2025.0.0/runtime/lib/intel64/ \
                    /opt/app/openvino/openvino_toolkit_ubuntu20_2025.0.0/runtime/lib/intel64/
COPY --from=builder /opt/MVS/lib/64/ /opt/MVS/lib/64/
COPY --from=builder /opt/lib/ /opt/lib/
RUN echo "/opt/app/openvino/openvino_toolkit_ubuntu20_2025.0.0/runtime/lib/intel64" > /etc/ld.so.conf.d/openvino.conf && \
    echo "/opt/MVS/lib/64" > /etc/ld.so.conf.d/mvs.conf && \
    echo "/opt/lib" > /etc/ld.so.conf.d/custom.conf && \
    ldconfig

# 复制可执行文件
COPY --from=builder /workspace/app/build/lpls /opt/app/lpls

# 创建运行所需目录
RUN mkdir -p /opt/config /var/log/lpls /opt/history /opt/split4 /opt/video

# ── 写入数据库初始化 SQL ──
# 包含两套用户表：
#   user      (name, pwd, role, pwd_time)  — WebServer::Login() 使用
#   apb_user  (userid, ...)               — ApbWebServer::Login() 使用
RUN printf '%s\n' \
    'CREATE TABLE IF NOT EXISTS alarm (uuid TEXT PRIMARY KEY, code TEXT, type TEXT, msg TEXT, start_time TEXT, end_time TEXT, ack_time TEXT, action TEXT, user TEXT, notes TEXT);' \
    'CREATE TABLE IF NOT EXISTS report (time TEXT, prod TEXT, board TEXT, lot TEXT, total INTEGER DEFAULT 0, total_defect INTEGER DEFAULT 0);' \
    'CREATE TABLE IF NOT EXISTS history (time TEXT, cameraid INTEGER, defectid INTEGER, file TEXT);' \
    'CREATE TABLE IF NOT EXISTS prod (setting TEXT, prod TEXT);' \
    'CREATE TABLE IF NOT EXISTS production_info (time TEXT, prod TEXT, lot TEXT, auto INTEGER DEFAULT 0, run INTEGER DEFAULT 0, display_mode TEXT);' \
    'CREATE TABLE IF NOT EXISTS user (name TEXT PRIMARY KEY, pwd TEXT, role TEXT, pwd_time TEXT);' \
    'CREATE TABLE IF NOT EXISTS apb_user (userid TEXT PRIMARY KEY, pwd TEXT, role TEXT, pwd_time TEXT, create_time TEXT, end_time TEXT, reminder TEXT, remark TEXT DEFAULT '"'"'1'"'"');' \
    "INSERT OR IGNORE INTO user VALUES ('admin','lpls','admin','2026-01-01');" \
    "INSERT OR IGNORE INTO user VALUES ('operator','lpls','operator','2026-01-01');" \
    "INSERT OR IGNORE INTO apb_user VALUES ('admin','lpls','admin','2026-01-01','2026-01-01','2099-12-31','0','1');" \
    "INSERT OR IGNORE INTO apb_user VALUES ('operator','lpls','operator','2026-01-01','2026-01-01','2099-12-31','0','1');" \
    > /opt/app/init_db.sql

# ── 写入容器入口脚本 ──
# 负责：① DB 初始化 ② 检查配置文件 ③ 启动应用
RUN printf '%s\n' \
    '#!/bin/bash' \
    'set -e' \
    '' \
    '# 1. 初始化 SQLite 数据库（首次启动）' \
    'DB=/opt/alarm_event.db' \
    'if [ ! -f "$DB" ] || [ ! -s "$DB" ]; then' \
    '  echo "[entrypoint] 初始化数据库..."' \
    '  sqlite3 "$DB" < /opt/app/init_db.sql' \
    'fi' \
    '# 补充缺失表（幂等）' \
    'sqlite3 "$DB" < /opt/app/init_db.sql 2>/dev/null || true' \
    '' \
    '# 2. 检查配置文件' \
    'CFG=/opt/config/configuration.json' \
    'if [ ! -f "$CFG" ]; then' \
    '  echo "[entrypoint][WARN] 未找到 $CFG，请挂载 -v /宿主机/config:/opt/config"' \
    '  echo "[entrypoint][WARN] 将以无配置文件模式启动（可能出错）"' \
    'else' \
    '  echo "[entrypoint] 配置文件: $CFG ($(wc -c < "$CFG") bytes)"' \
    'fi' \
    '' \
    '# 3. 创建必要目录' \
    'mkdir -p /opt/history/resultImage/bad /opt/history/resultImage/ok' \
    'mkdir -p /opt/video /var/log/lpls' \
    '' \
    '# 4. 启动应用' \
    'echo "[entrypoint] 启动: $*"' \
    'exec "$@"' \
    > /opt/app/entrypoint.sh && \
    chmod +x /opt/app/entrypoint.sh && \
    echo "[OK] entrypoint.sh 创建完成"

WORKDIR /opt/app

# 声明可挂载的卷
VOLUME ["/opt/config", "/opt/video", "/opt/history", "/opt/split4"]

EXPOSE 8080

# 健康检查已禁用：避免健康检查误判导致容器被终止
# 应用初始化包括PLC连接、相机初始化等，健康检查可能误判
# 如需启用，可在 docker run 时使用 --health-cmd 参数
# HEALTHCHECK --interval=15s --timeout=5s --start-period=10s --retries=5 \
#     CMD curl -sf http://localhost:8080/get_run_status > /dev/null || exit 1

ENTRYPOINT ["/opt/app/entrypoint.sh"]
# 默认启动参数：
#   -a 0.0.0.0  绑定全部地址
#   -c mock     mock 相机模式（生产用 haikang）
#   -l 4        日志级别 INFO（0=CRITICAL 1=ERROR 2=WARNING 3=DEBUG 4=INFO）
#   -o 1        写文件（/opt/trace.log），挂载宿主机目录可持久化；0=仅终端
CMD ["./lpls", "-a", "0.0.0.0", "-c", "mock", "-l", "4", "-o", "1"]
