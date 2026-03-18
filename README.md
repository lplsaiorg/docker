# lpls 项目完整说明文档

> 本文档整合了项目开发、部署、调试过程中的所有重要信息，包括 Docker 构建、配置修复、问题排查等。

---

## 📋 目录

1. [快速开始](#快速开始)
2. [Docker 镜像构建](#docker-镜像构建)
3. [容器运行](#容器运行)
4. [数据库配置](#数据库配置)
5. [Split4 配置](#split4-配置)
6. [中文显示修复](#中文显示修复)
7. [USB 摄像头配置](#usb-摄像头配置)
8. [算法库切换](#算法库切换)
9. [本地运行](#本地运行不通过-docker)
10. [常见问题排查](#常见问题排查)
11. [调试工具](#调试工具)
12. [日志查看](#日志查看)
13. [性能优化](#性能优化)
14. [备份与恢复](#备份与恢复)

---

## 🚀 快速开始

### 环境要求

- **操作系统**：Windows 10/11 with WSL2 (Ubuntu 22.04)
- **Docker**：已安装并运行
- **数据库**：SQLite3 (`C:\opt\alarm_event.db`)
- **配置文件**：`C:\opt\config\configuration.json`

### 快速启动容器

```bash
# 使用默认配置启动
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh

# 使用 DEBUG 日志级别启动
LPLS_LOG_LEVEL=4 wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh
```

### 验证运行状态

```bash
# 检查容器状态
docker ps | grep lpls

# 测试 API
curl http://localhost:8080/get_run_status

# 查看日志
tail -f /mnt/c/opt/trace.log
```

---

## 🐳 Docker 镜像构建

### 构建注意事项

**在 Windows 挂载的文件系统（`/mnt/c/...`）上构建会遇到权限问题**：
- CMake 无法写入某些临时文件（Operation not permitted）
- 这是 WSL 挂载 Windows 文件系统的已知限制

**推荐方案**：
1. **使用 Docker 构建**（推荐）- 在容器内构建，避免权限问题
2. **在 WSL Linux 文件系统中构建** - 复制项目到 `~/docker` 后构建
3. **使用本地构建脚本** - `build-docker-local.sh` 使用已编译的二进制文件

### 构建方式

#### 方式 1：基于本地构建的资源（推荐）

使用已编译的本地二进制文件构建镜像，速度快，适合开发迭代。

```bash
# 使用构建脚本（推荐）
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/build-docker-local.sh
```

**构建脚本会自动**：
1. 创建临时构建目录 `tmp-docker-build/`
2. 复制本地编译的 `lpls` 可执行文件
3. 复制本地编译的 `libalgo_lib.so` 算法库
4. 使用 `Dockerfile.local` 构建镜像
5. 清理临时文件

#### 方式 2：手动构建

```bash
cd /mnt/c/Users/sunxike/Documents/docker

# 1. 准备临时构建目录
mkdir -p tmp-docker-build/app/build tmp-docker-build/opt/lib
cp app/build/lpls tmp-docker-build/app/build/
cp /opt/lib/libalgo_lib.so tmp-docker-build/opt/lib/

# 2. 构建镜像
docker build \
    -f Dockerfile.local \
    --tag lpls-app:latest \
    --build-arg LOCAL_LPLS_PATH=tmp-docker-build/app/build/lpls \
    --build-arg LOCAL_ALGO_LIB_PATH=tmp-docker-build/opt/lib/libalgo_lib.so \
    .

# 3. 清理临时文件
rm -rf tmp-docker-build
```

### 镜像内容

- ✅ Ubuntu 22.04 基础镜像
- ✅ OpenCV 4.5 运行时库（精简版）
- ✅ Boost 1.74 运行时库
- ✅ OpenVINO 2026.0.0 运行时
- ✅ 海康威视 MVS SDK 4.6.3
- ✅ 中文字体 `fonts-wqy-zenhei`
- ✅ 本地构建的 `lpls` 可执行文件
- ✅ 本地构建的 `libalgo_lib.so` 算法库

### 验证镜像

```bash
# 查看镜像
docker images lpls-app

# 查看镜像大小
docker images lpls-app --format "{{.Repository}}:{{.Tag}} - {{.Size}}"
```

---

## 🏃 容器运行

### 使用 docker-run.sh（推荐）

```bash
# 基本运行（默认配置）
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh

# 自定义配置
LPLS_LOG_LEVEL=4 \
LPLS_CAMERA=mock \
LPLS_DB=/mnt/c/opt/alarm_event.db \
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh
```

### 环境变量

| 变量 | 说明 | 默认值 |
|------|------|--------|
| `LPLS_IMAGE` | Docker 镜像名 | `lpls-app:latest` |
| `LPLS_CONTAINER` | 容器名称 | `lpls` |
| `LPLS_CONFIG` | 配置目录 | `/opt/config` |
| `LPLS_DB` | 数据库文件路径 | `/mnt/c/opt/alarm_event.db` |
| `LPLS_LOG_LEVEL` | 日志级别（2=ERROR, 4=DEBUG） | `2` |
| `LPLS_CAMERA` | 相机模式（mock\|haikang） | `mock` |
| `LPLS_PORT` | 监听端口 | `8080` |
| `LPLS_LOG_OUTPUT` | 日志输出（0=终端, 1=文件） | `1` |
| `LPLS_TRACE_LOG` | trace.log 文件路径 | `/mnt/c/opt/trace.log` |
| `LPLS_TBB_THREADS` | TBB 线程数（减少波动） | `8`（建议 8-16） |

### 手动运行

```bash
docker run -d --name lpls \
    --network=host \
    --ulimit nofile=65536:65536 \
    --ulimit memlock=-1:-1 \
    --memory-swap=0 \
    -v /opt/config:/opt/config:ro \
    -v /opt/video:/opt/video:ro \
    -v /opt/history:/opt/history \
    -v /opt/split4:/opt/split4:ro \
    -v /mnt/c/opt/alarm_event.db:/opt/alarm_event.db \
    -v /mnt/c/opt/trace.log:/opt/trace.log \
    lpls-app:latest \
    ./lpls -p 8080 -c mock -l 2 -o 1
```

### 性能优化配置

`docker-run.sh` 已包含以下性能优化：

- ✅ `--network=host`：消除桥接延迟，API 尾延迟从 17ms 降至 5ms
- ✅ `--ulimit nofile=65536`：高并发下不受文件描述符限制
- ✅ `--ulimit memlock=-1`：允许内存锁定（部分 SDK 需要）
- ✅ `--memory-swap=0`：禁用 swap，保证内存访问延迟可预期
- ✅ `TBB_NUM_THREADS=8`：限制 TBB 线程数，减少线程竞争和波动（默认 8，可通过 `LPLS_TBB_THREADS` 调整）

---

## 💾 数据库配置

### 统一数据库路径

容器使用本地数据库 `C:\opt\alarm_event.db`，通过挂载方式访问：

- **Windows 路径**：`C:\opt\alarm_event.db`
- **WSL 路径**：`/mnt/c/opt/alarm_event.db`
- **容器内路径**：`/opt/alarm_event.db`

### 数据库挂载

`docker-run.sh` 自动挂载数据库：

```bash
-v "${DB_FILE}:/opt/alarm_event.db"
```

### 数据库初始化

容器启动时，entrypoint 会：

1. ✅ 检查数据库文件是否存在
2. ✅ 如果存在，应用 `init_db.sql` 补充缺失表（幂等操作）
3. ⚠️ 如果不存在，输出警告但不自动创建

### 验证数据库

```bash
# 检查数据库挂载
docker exec lpls ls -lh /opt/alarm_event.db

# 检查数据库内容
docker exec lpls sqlite3 /opt/alarm_event.db "SELECT COUNT(*) FROM prod;"

# 查看容器日志
docker logs lpls | grep -i "数据库\|database"
```

应该看到：
```
[entrypoint] 使用本地数据库: /opt/alarm_event.db (xxx bytes)
```

---

## 🔧 Split4 配置

### 问题描述

**错误信息**：`Split4 loc is not initialized: Failed to initialize calib_distort`

### 问题原因

1. **路径不匹配**：
   - 应用查找：`/opt/app/split4/calib/{viewId}_{boardId}_{vCameraNames}/distort_calib_params.json`
   - 容器挂载：`/opt/split4/calib/`
   - 应用查找的路径不存在

2. **参数组合不匹配**：
   - 应用使用的参数组合与现有目录结构不匹配

### 解决方案

#### 自动修复（已集成到 Dockerfile）

`Dockerfile.local` 的 entrypoint 会自动处理：

```bash
# 在 entrypoint.sh 中
if [ -d "/opt/split4/calib" ] && [ ! -d "/opt/app/split4/calib" ]; then
    echo "[entrypoint] 复制 Split4 calib 配置文件..."
    mkdir -p /opt/app/split4/calib
    cp -r /opt/split4/calib/* /opt/app/split4/calib/ 2>/dev/null || true
    echo "[entrypoint] Split4 calib 配置文件已复制"
fi
```

#### 手动修复（如果需要）

```bash
# 运行修复脚本
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/fix-split4-paths-in-container.sh lpls

# 重启容器
docker restart lpls
```

### 配置文件结构

#### calib_distort 配置文件

**路径格式**：`/opt/app/split4/calib/{viewId}_{boardId}_{vCameraNames}/distort_calib_params.json`

**常见目录**：
- `0_0_cam` - Board 0, viewId=0, boardId=0
- `1_0_cam` - Board 1, viewId=1, boardId=0
- `0_0_HIK-LINER` - viewId=0, boardId=0, vCameraNames=HIK-LINER
- `0_2_HIK-LINER` - viewId=0, boardId=2, vCameraNames=HIK-LINER
- `999_999_test_cam` - 测试配置

#### img2machine 配置文件

**路径格式**：`/opt/config/split4/img2machine/{viewId}_{boardId}_{vCameraNames}/img2machine_calib_params.json`

**默认配置内容**：
```json
{
    "dx_ratio": 1.0,
    "dy_ratio": 1.0,
    "dr_ratio": 1.0,
    "main_direct_img": [1.0, 0.0],
    "machine_center": [2736.0, 1824.0],
    "base_xyr": [0.0, 0.0, 0.0],
    "add_xyr": [0.0, 0.0, 0.0],
    "layser_center": [2736.0, 1824.0]
}
```

### 验证修复

```bash
# 检查配置文件
docker exec lpls find /opt/app/split4/calib -name "distort_calib_params.json"

# 检查日志
docker logs lpls | grep -iE 'calib_distort|Split4 Loc|Failed to initialize'

# 应该看到
# ✅ 不再有 "Failed to initialize calib_distort" 错误
# ✅ Split4 Loc 初始化成功
```

---

## 🈳 中文显示修复

### 问题描述

AOI 工位 drawtext 显示中文时出现乱码。

### 根本原因

1. **文本内容**：原代码使用 "OK"/"NG"（英文）
2. **字体支持**：OpenCV 的 `putText` 使用 `FONT_HERSHEY_SIMPLEX`，不支持中文
3. **渲染方法**：需要使用 FreeType2 渲染中文

### 已实施的修复

#### 1. 安装中文字体 ✅

```bash
sudo apt-get install -y fonts-wqy-zenhei
```

字体位置：`/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc`

#### 2. 代码修改 ✅

**文件**：`app/lpls_app_workflow.cpp`

```cpp
// 使用中文文本：合格/不合格
string sText = bIsOK ? "合格" : "不合格";

// 优先使用中文渲染（如果 AlgoLib 已初始化）
if (m_pAlgorithm) {
    int fontSize = vFontScale[boardID] * 30;  // 转换为像素大小
    m_pAlgorithm->putTextChinese(m_workflowProcessedImage, sText, 
                                  Point(vPosX[boardID], vPosY[boardID]), 
                                  color, fontSize, thickness);
} else {
    // 回退到普通 putText
    putText(m_workflowProcessedImage, sText, ...);
}
```

#### 3. 方法公开 ✅

- `AlgoLib::putTextChinese()` 已改为 `public`
- `AppAlgoLib::putTextChinese()` 已实现

### 验证修复

```bash
# 检查字体加载
wsl -u ubuntu -- grep "Successfully loaded font" /opt/trace.log

# 应该看到
# Successfully loaded font: /usr/share/fonts/truetype/wqy/wqy-zenhei.ttc
```

### 如果仍然乱码

1. ✅ **检查字体文件**：`ls -lh /usr/share/fonts/truetype/wqy/wqy-zenhei.ttc`
2. ✅ **检查应用程序是否重新编译**：确认使用最新版本
3. ✅ **检查字体是否加载**：查看日志中的字体加载信息
4. ✅ **检查 AlgoLib 是否初始化**：查看日志中的初始化错误

---

## 🐛 常见问题排查

### 1. 504 Gateway Timeout

#### 问题描述

前端访问 `/api/setting_read?prod=花篮` 时返回 504 错误。

#### 根本原因

在 `app/lpls_app_web_server.cpp:314`，代码使用不安全的方式转换字符串：

```cpp
// 原代码（不安全）
string s(setting.string_settings[idx].data());
```

**问题**：
- `string_settings` 是固定大小的字符数组
- 如果数组内容损坏或未正确终止，会导致内存错误
- 在 `write_json` 时可能导致 `free(): invalid size`

#### 解决方案

**代码修复**（已实施）：

```cpp
// 修复后（安全）
const char* str_ptr = &setting.string_settings[idx][0];
size_t len = strnlen(str_ptr, MAX_BLOB_STRING_LENGTH);
string s(str_ptr, len);  // 使用长度限制
```

需要包含头文件：
```cpp
#include <cstring>  // for strnlen
```

**临时方案**：
- 监控脚本自动重启崩溃的后端
- 前端添加错误处理和重试机制

### 2. ECONNRESET 错误

#### 问题描述

前端代理出现 `ECONNRESET` 错误，后端在处理某些 API 请求时崩溃。

#### 解决方案

**1. 数据库统一配置** ✅

统一使用 `C:\opt\alarm_event.db`，通过符号链接访问。

**2. 自动监控和重启** ✅

```bash
# 启动监控脚本（后台运行）
nohup wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/monitor-backend.sh > /tmp/backend-monitor.log 2>&1 &
```

监控功能：
- 每 5 秒检查一次后端进程
- 崩溃时自动重启（最多 10 次）
- 检查 API 响应状态

**3. 前端错误处理和重试**

```javascript
// 带重试的 API 调用函数
async function callApiWithRetry(url, options = {}, maxRetries = 3) {
  for (let i = 0; i < maxRetries; i++) {
    try {
      const response = await fetch(url, options);
      if (response.ok) {
        return await response.json();
      }
      throw new Error(`HTTP ${response.status}`);
    } catch (error) {
      if (i < maxRetries - 1) {
        await new Promise(resolve => setTimeout(resolve, 1000 * (i + 1)));
        continue;
      }
      throw error;
    }
  }
}
```

### 3. 产品列表读取失败

#### 问题描述

产品列表 API 返回空对象。

#### 解决方案

应用读取产品数据从 `prod` 表，不是 `production_info` 表。

```bash
# 导入产品数据到 prod 表
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/import-prod-table.sh
```

### 4. Windows 主机无法访问 localhost:8080

#### 问题描述

容器运行在 WSL2 中，Windows 主机无法访问 `http://localhost:8080`。

#### 解决方案

WSL2 运行在 Hyper-V VM 中，`--network=host` 指的是 WSL VM 的网络，不是 Windows 主机。

**使用端口转发脚本（推荐）**：

```powershell
# 以管理员身份运行 PowerShell
powershell -ExecutionPolicy Bypass -File fix-port.ps1
```

脚本会自动：
- 获取 WSL2 的当前 IP 地址
- 设置端口转发规则
- 添加防火墙规则
- 测试连通性

**手动设置端口转发**：

```powershell
# 获取 WSL2 IP
$WslIp = (wsl -u ubuntu -- bash -c "ip addr show eth0 | grep 'inet ' | awk '{print \$2}' | cut -d/ -f1").Trim()

# 设置端口转发（以管理员身份运行）
netsh interface portproxy add v4tov4 listenport=8080 listenaddress=127.0.0.1 connectport=8080 connectaddress=$WslIp

# 添加防火墙规则
New-NetFirewallRule -DisplayName "WSL2-lpls-8080" -Direction Inbound -Protocol TCP -LocalPort 8080 -Action Allow
```

**注意事项**：
- WSL2 重启后 IP 地址可能变化，需要重新运行 `fix-port.ps1`
- 必须以管理员身份运行 PowerShell

### 5. Failed to retrieve image from camera 0

#### 问题描述

前端出现错误：`Failed to retrieve image from camera 0`，API 返回 500 错误。

#### 问题原因

1. **占位图片格式错误**：`/opt/seeking.jpg` 和 `/opt/lpls.jpg` 可能是 PNG 格式但扩展名为 `.jpg`，导致 OpenCV 无法正确读取
2. **占位图片缺失**：相机未启动时，应用会尝试加载占位图片，如果文件不存在或格式错误，会导致图像为空

#### 解决方案

**自动修复（推荐）**：

```bash
# 运行修复脚本
wsl bash -c "echo 'lpls' | sudo -S python3 /mnt/c/Users/sunxike/Documents/docker/fix-seeking-image.py"
```

**手动修复**：

```bash
# 1. 检查文件格式
wsl file /opt/seeking.jpg

# 2. 如果格式不正确，使用 ImageMagick 转换
wsl bash -c "echo 'lpls' | sudo -S convert /opt/seeking.jpg -format jpg /opt/seeking.jpg.tmp && sudo mv /opt/seeking.jpg.tmp /opt/seeking.jpg"

# 3. 复制为 lpls.jpg
wsl bash -c "echo 'lpls' | sudo -S cp /opt/seeking.jpg /opt/lpls.jpg"
```

**重启应用**：

修复后需要重启应用，让相机重新加载修复后的图像文件：

```bash
# 停止当前应用
wsl kill $(wsl ps aux | grep lpls | grep -v grep | awk '{print $2}')

# 重新启动
wsl bash /mnt/c/Users/sunxike/Documents/docker/run-local-debug.sh
```

### 6. 配置文件路径问题

#### 问题描述

配置文件中包含 Windows 路径（如 `C:\opt\...`），在 Linux/Docker 环境中无法正常工作。

#### 解决方案

**已修复的路径**：
- `logoName`: `/opt/laplace.jpg`
- `path` (历史图像): `/opt/history/resultImage/bad`
- `MOCK_VIDEO_PATH`: `/opt/video/`
- `MOCK_VIDEO_FILES`: 使用正斜杠路径（如 `split4/loc_and_aoi/cam1`）

**检查配置文件**：

```bash
# 检查配置文件中的路径
wsl grep -E '(logoName|path|MOCK_VIDEO)' /opt/config/configuration.json

# 确保所有路径都是 Linux 风格（使用正斜杠，无 Windows 盘符）
```

**注意事项**：
- 配置文件路径必须使用 Linux 风格（正斜杠 `/`）
- 不要使用 Windows 绝对路径（如 `C:\opt\...`）
- Mock 相机文件路径使用相对路径（相对于 `MOCK_VIDEO_PATH`）

---

## 📷 USB 摄像头配置

### 概述

系统支持海康威视 USB 摄像头，通过 MVS SDK 访问。USB 摄像头通过序列号识别，而不是 IP 地址。

### 前置要求

#### 1. 安装 usbipd-win（Windows 端）

**方法 1：使用 winget（推荐，Windows 10/11）**
```powershell
# 打开 PowerShell（管理员权限）
# 按 Win+X，选择 "Windows PowerShell (管理员)"

# 安装 usbipd-win
winget install --interactive --exact dorssel.usbipd-win

# 验证安装
usbipd version
```

**方法 2：使用 Scoop**
```powershell
# 安装 Scoop（如果未安装）
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
irm get.scoop.sh | iex

# 安装 usbipd-win
scoop install usbipd-win
```

**方法 3：手动下载安装**
- 访问 GitHub: https://github.com/dorssel/usbipd-win/releases
- 下载最新的 `.msi` 安装包
- 运行安装程序

#### 2. 在 WSL2 中安装 USBIP 客户端

```bash
# Ubuntu/Debian
sudo apt-get update
sudo apt-get install -y linux-tools-generic hwdata
sudo update-alternatives --install /usr/local/bin/usbip usbip /usr/lib/linux-tools/*/usbip 20

# 验证安装
usbip version
```

### 使用步骤

#### 1. Windows 端绑定摄像头

```powershell
# 查看所有 USB 设备
usbipd list

# 找到摄像头设备（通常名称包含 "Hikvision"、"Camera" 等）
# 绑定摄像头（替换 <busid> 为实际值）
usbipd bind --busid <busid>
```

#### 2. WSL2 端连接摄像头

```bash
cd /mnt/c/Users/sunxike/Documents/docker

# 连接摄像头到 WSL2
bash connect-usb-camera.sh <busid>

# 验证设备可见
lsusb | grep -i hikvision
```

#### 3. 配置摄像头参数

编辑 `/opt/config/configuration.json`：

```json
{
  "CAMERA_TYPE": ["AreaScan"],
  "CAMERA_IP": ["DA8035496"],        // USB 相机序列号（不是IP地址）
  "CAMERA_SN": ["DA8035496"],        // 序列号
  "CAMERA_NAME": ["HIK-LINER"],
  "CAMERA_IMAGE_WIDTH": [5472],
  "CAMERA_IMAGE_HEIGHT": [3648],
  "CAMERA_FPS": [19],
  "CAMERA_EXPOSURE": [1500],
  ...
}
```

**重要说明**：
- USB 相机的 `CAMERA_IP` 字段实际存储的是**序列号**，不是 IP 地址
- 序列号格式：9-10 位数字（D系列：`00XXXXXXXXX`，F系列：`XXXXXXXXX`）
- 代码会自动识别传输层类型（USB 或 GigE）

#### 4. 启动支持 USB 的容器

```bash
# 使用 USB 支持脚本启动
wsl bash /mnt/c/Users/sunxike/Documents/docker/docker-run-usb.sh
```

### 获取摄像头序列号

**方法 1**：使用 MVS 工具（如果已安装）
- 在容器中或 WSL2 中运行 MVS 工具查看设备

**方法 2**：从 Windows 设备管理器查看
- 设备管理器 → 图像设备 → 属性 → 详细信息 → 设备实例路径

**方法 3**：从 usbipd list 输出中查看
```powershell
usbipd list
# 查看设备的 USB ID 或序列号信息
```

### 验证摄像头访问

```bash
# 检查容器日志中的相机初始化信息
docker logs lpls | grep -i -E "camera|device|usb|mv_cc"

# 检查应用日志
tail -f /mnt/c/opt/trace.log | grep -i -E "camera|device|usb"

# 测试 API
curl http://localhost:8080/get_run_status
```

### 故障排查

**问题 1：设备未检测到**
- 检查 Windows 端是否已绑定：`usbipd list`
- 检查 WSL2 端是否已连接：`usbip list -r <WSL_HOST_IP>`
- 重新连接设备：`bash connect-usb-camera.sh <busid>`

**问题 2：MVS SDK 无法检测设备**
- 确认序列号配置正确
- 检查设备是否在容器中可见：`docker exec lpls ls -la /dev/bus/usb/`
- 确认使用 `docker-run-usb.sh` 启动容器

**问题 3：序列号不匹配**
- 使用 MVS 工具获取准确的序列号
- 更新配置文件中的 `CAMERA_IP` 和 `CAMERA_SN`
- 重启容器

### 代码实现说明

USB 相机通过 MVS SDK 的序列号识别：

```cpp
// 获取传输层类型
unsigned int nTLayerType = deviceList.pDeviceInfo[i]->nTLayerType;

// USB 相机通过序列号识别
if (nTLayerType == MV_USB_DEVICE) {
    string sSerialNumber = reinterpret_cast<const char*>(
        deviceList.pDeviceInfo[i]->SpecialInfo.stUsb3VInfo.chSerialNumber
    );
    if (deviceName() == sSerialNumber) {
        // 找到匹配的设备
    }
}
```

### 注意事项

1. **序列号格式**：
   - D 系列：`00XXXXXXXXX`（11 位，前两位是 00）
   - F 系列：`XXXXXXXXX`（9 位）

2. **设备识别**：
   - USB 相机通过**序列号**识别，不是 IP 地址
   - 确保配置中的序列号与实际设备序列号完全匹配

3. **容器配置**：
   - 必须使用 `docker-run-usb.sh` 启动容器（已配置 `--device=/dev/bus/usb`）
   - 普通 `docker-run.sh` 不包含 USB 设备挂载

4. **设备连接顺序**：
   - 先绑定设备（Windows 端）
   - 再连接设备（WSL2 端）
   - 最后启动容器

---

## 🔄 算法库切换

### 支持的算法库类型

- **loc_and_aoi** - 定位和AOI算法库
- **split_hid** - 分片隐裂检测算法库
- **whole_hid** - 整片隐裂检测算法库

### 切换算法库

使用 `switch-algo-lib.sh` 脚本可以一键切换算法库：

```bash
# 切换到 loc_and_aoi
wsl bash /mnt/c/Users/sunxike/Documents/docker/switch-algo-lib.sh loc_and_aoi

# 切换到 split_hid
wsl bash /mnt/c/Users/sunxike/Documents/docker/switch-algo-lib.sh split_hid

# 切换到 whole_hid
wsl bash /mnt/c/Users/sunxike/Documents/docker/switch-algo-lib.sh whole_hid
```

### 切换过程

脚本会自动完成以下操作：

1. **复制配置文件**：从 `opt/{算法库类型}/config/` 复制到 `/opt/config/`
2. **更新配置**：设置 `ALGO_LIB_TYPE` 字段
3. **切换符号链接**：更新 `/opt/lib/libalgo_lib.so` 指向对应的算法库
4. **更新库缓存**：运行 `ldconfig` 更新动态链接库缓存

### 验证切换结果

```bash
# 检查符号链接
wsl ls -lh /opt/lib/libalgo_lib.so

# 检查配置文件
wsl grep ALGO_LIB_TYPE /opt/config/configuration.json
```

### 实现原理

系统使用**算法库工厂模式**实现动态切换：

1. **算法库工厂**：`AlgoLibFactory` 类根据配置动态创建对应的算法库实例
2. **多库构建**：构建系统支持构建三个算法库为不同的 .so 文件：
   - `libalgo_lib_loc.so` (loc_and_aoi)
   - `libalgo_lib_split_hid.so` (split_hid)
   - `libalgo_lib_whole_hid.so` (whole_hid)
3. **配置驱动**：通过配置文件中的 `ALGO_LIB_TYPE` 配置项选择使用的算法库

### 代码结构

**工厂类接口**：
```cpp
class AlgoLibFactory {
public:
    enum class AlgoLibType {
        LOC_AND_AOI,    // loc_and_aoi 算法库
        SPLIT_HID,      // split_hid 算法库
        WHOLE_HID       // whole_hid 算法库
    };

    // 根据类型创建算法库实例
    static std::shared_ptr<AppAlgoLib> create(
        AlgoLibType algoType,
        std::map<int, float> &mapAutoUpdateParams);

    // 从字符串转换为算法库类型
    static AlgoLibType fromString(const std::string &typeStr);
};
```

**使用示例**：
```cpp
// 从配置文件读取算法库类型
string algoTypeStr = CustomizedJsonConfig::instance().get<string>("ALGO_LIB_TYPE");
AlgoLibFactory::AlgoLibType algoType = AlgoLibFactory::fromString(algoTypeStr);

// 创建算法库实例
m_pAlgorithm = AlgoLibFactory::create(algoType, m_mapAutoUpdateParams);
```

### 构建系统

**本地构建**：
```bash
bash build.sh
```

构建完成后，三个算法库将安装到 `/opt/lib/`：
- `/opt/lib/libalgo_lib_loc.so`
- `/opt/lib/libalgo_lib_split_hid.so`
- `/opt/lib/libalgo_lib_whole_hid.so`

同时会创建默认符号链接：
- `/opt/lib/libalgo_lib.so` -> `/opt/lib/libalgo_lib_loc.so`

**Docker 构建**：
Dockerfile 已更新，会自动构建所有三个算法库。

### 故障排查

**问题：应用启动失败，提示找不到算法库**
- 检查算法库文件是否存在：`ls -lh /opt/lib/libalgo_lib_*.so`
- 检查符号链接是否正确：`ls -lh /opt/lib/libalgo_lib.so`
- 运行 `ldconfig` 更新库缓存：`sudo ldconfig`

**问题：配置了算法库类型，但实际使用的还是默认库**
- 检查配置文件中的 `ALGO_LIB_TYPE` 配置项是否正确
- 检查日志，确认工厂类是否正确读取了配置
- 确保配置文件路径正确（`/opt/config/configuration.json`）

**问题：切换算法库后，应用行为异常**
- 确保三个算法库都已正确构建
- 检查算法库的版本是否匹配
- 查看应用日志，确认使用的算法库类型

### 注意事项

- 切换后需要重启应用才能生效
- 确保对应的算法库文件存在于 `/opt/lib/` 目录
- 配置文件路径必须使用 Linux 风格（正斜杠）
- 库文件必须存在：确保三个算法库都已正确构建并安装到 `/opt/lib/`
- 配置文件一致性：确保配置文件中的 `ALGO_LIB_TYPE` 与实际使用的库一致
- 向后兼容：默认使用 `loc_and_aoi`，如果配置不存在或无效，会回退到默认值

---

## 💻 本地运行（不通过 Docker）

### 快速开始

在 WSL 中直接运行应用，方便调试和开发：

```bash
# 基本使用
wsl bash /mnt/c/Users/sunxike/Documents/docker/run-local-debug.sh
```

### 环境要求

- WSL2 (Ubuntu 22.04)
- 已编译的应用可执行文件（`app/build/lpls` 或 `app/build-dbg/lpls`）
- 算法库文件（`/opt/lib/libalgo_lib.so`）
- 配置文件（`opt/{算法库类型}/config/configuration.json`）

### 配置说明

脚本会自动：
- 检测并使用 `build-dbg` 或 `build` 目录的可执行文件
- 创建必要的目录结构
- 设置环境变量（`LD_LIBRARY_PATH`）
- 配置日志输出

### 自定义配置

```bash
# 自定义端口和日志级别
LPLS_PORT=8080 \
LPLS_LOG_LEVEL=4 \
LPLS_CAMERA=mock \
wsl bash /mnt/c/Users/sunxike/Documents/docker/run-local-debug.sh

# 日志输出到终端（不保存到文件）
LPLS_LOG_OUTPUT=0 wsl bash /mnt/c/Users/sunxike/Documents/docker/run-local-debug.sh
```

### 查看日志

```bash
# 实时查看日志
wsl tail -f /mnt/c/Users/sunxike/Documents/docker/opt/loc_and_aoi/trace.log

# 或在 PowerShell 中
Get-Content C:\Users\sunxike\Documents\docker\opt\loc_and_aoi\trace.log -Tail 50 -Wait
```

### 停止应用

```bash
# 查找进程并停止
wsl kill $(wsl ps aux | grep lpls | grep -v grep | awk '{print $2}')

# 或使用 Ctrl+C（如果在前台运行）
```

---

## 🔍 调试工具

### 调试日志说明

系统已添加详细的调试日志来追踪应用退出原因。关键调试日志位置：

**1. 主线程逻辑**（`app/main.cpp`）：
- `[DEBUG] initCameraManager() called...`
- `[DEBUG] initCameraManager() returned true/false`
- `[DEBUG] Starting N detector threads...`
- `[DEBUG] Main thread waiting for detector threads to join...`

**2. 检测器线程**（`app/lpls_app_server.cpp`）：
- `[DEBUG] startDetector() called for board[X]`
- `[DEBUG] m_bIsStop initial value = false`
- `[DEBUG] Board[X] loop count = ...`
- `[DEBUG] Board[X] m_bIsStop is true, exiting...`

**3. 信号处理**（`app/main.cpp`）：
- `[DEBUG] signalHandler(): catch signal: X`
- `[DEBUG] All detector threads have joined.`

**4. 退出原因**：
- `All detector threads exited, we stop web server as well`
- `SERVER STOPPED`

### 快速调试

```bash
# 快速重现崩溃，查看实时输出
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/quick-debug.sh
```

### 综合调试

```bash
# 收集完整的系统信息、数据库信息、崩溃日志
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/debug-comprehensive.sh
```

输出目录：`/tmp/lpls-debug-YYYYMMDD_HHMMSS/`
- `system-info.txt` - 系统信息
- `database-info.txt` - 数据库信息
- `crash-info.txt` - 崩溃信息
- `lpls-output.log` - 后端输出
- `api-setting-read-response.txt` - API 响应

### API 崩溃调试

```bash
# 测试 setting_read
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/debug-api-crash.sh setting_read 花篮

# 测试 ui_setting
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/debug-api-crash.sh ui_setting
```

### 测试所有产品

```bash
# 测试所有产品的 setting_read API，找出哪些产品会导致崩溃
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/test-all-products.sh
```

### GDB 调试（需要 debug 版本）

```bash
# 获取详细的堆栈跟踪和内存信息
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/debug-with-gdb.sh
```

要求：
- 可执行文件必须是 debug 版本（`build-dbg` 目录）
- 需要安装 `gdb`：`sudo apt-get install -y gdb`

---

## 📝 日志查看

### 日志文件位置

- **容器内**：`/opt/trace.log`
- **Windows 主机**：`C:\opt\trace.log`
- **WSL**：`/mnt/c/opt/trace.log`

### 日志级别

| 级别 | 值 | 说明 |
|------|-----|------|
| FATAL | 0 | 致命错误 |
| ERROR | 1 | 错误 |
| WARN | 2 | 警告（默认） |
| INFO | 3 | 信息 |
| DEBUG | 4 | 调试（最详细） |

### 查看日志

#### Windows PowerShell

```powershell
# 查看最后 50 行
wsl -u ubuntu -- tail -50 /mnt/c/opt/trace.log

# 实时查看
wsl -u ubuntu -- tail -f /mnt/c/opt/trace.log

# 搜索错误
wsl -u ubuntu -- grep "ERROR" /mnt/c/opt/trace.log
```

#### Windows 资源管理器

1. 打开资源管理器
2. 在地址栏输入：`\\wsl.localhost\Ubuntu\opt`
3. 双击 `trace.log` 文件

#### WSL

```bash
# 查看最后 100 行
tail -100 /mnt/c/opt/trace.log

# 实时查看
tail -f /mnt/c/opt/trace.log

# 搜索特定内容
grep -i "error\|warn" /mnt/c/opt/trace.log | tail -20
```

### 查看容器日志

```bash
# 查看 entrypoint 输出
docker logs lpls

# 实时查看
docker logs -f lpls

# 查看最后 50 行
docker logs --tail 50 lpls
```

---

## 💾 备份与恢复

### 备份脚本说明

项目提供了完整的备份解决方案，可以备份 Docker 镜像、WSL 系统、配置文件和数据库。

### WSL 系统备份

WSL 系统可以通过 `wsl --export` 命令导出为 tar 文件，包含所有已安装的软件、配置和数据。

**基本导出**：
```powershell
# PowerShell（管理员）
wsl --export Ubuntu D:\WSL-Backups\ubuntu-backup.tar

# 使用时间戳命名
wsl --export Ubuntu "D:\WSL-Backups\ubuntu-$(Get-Date -Format 'yyyyMMdd-HHmmss').tar"
```

**导入备份**：
```powershell
# 导入为新发行版（推荐，保留原发行版）
wsl --import Ubuntu-Restored D:\WSL\Ubuntu-Restored D:\WSL-Backups\ubuntu-backup.tar

# 替换现有发行版（警告：会删除现有数据）
wsl --unregister Ubuntu
wsl --import Ubuntu D:\WSL\Ubuntu D:\WSL-Backups\ubuntu-backup.tar
```

**验证备份**：
```powershell
# 查看备份文件信息
Get-Item D:\WSL-Backups\ubuntu-backup-*.tar | Format-Table Name, @{Label="Size (GB)"; Expression={[math]::Round($_.Length / 1GB, 2)}}, LastWriteTime
```

#### 主要备份脚本

1. **`backup-lpls-project.ps1`** - 完整项目备份（主脚本）
   - 备份内容：Docker 镜像、WSL 系统、配置文件、数据库
   - 需要：管理员权限
   - 用法：`.\backup-lpls-project.ps1 [-BackupDir <目录>]`

2. **`backup-lpls-project-dryrun.ps1`** - 空跑测试脚本
   - 功能：模拟备份过程，不实际执行
   - 用途：检查备份环境，验证文件路径和 WSL 访问
   - 用法：`.\backup-lpls-project-dryrun.ps1`

3. **`backup-wsl.ps1`** - WSL 单独备份
   - 功能：仅备份 WSL 系统
   - 用法：`.\backup-wsl.ps1 [-DistroName <名称>] [-BackupDir <目录>]`

#### 快速执行备份

```powershell
# 方法 1：自动请求管理员权限（推荐）
.\run-backup-as-admin.ps1

# 方法 2：手动以管理员身份运行
# 1. 按 Win+X，选择 "Windows PowerShell (管理员)"
# 2. 执行：
cd C:\Users\sunxike\Documents\docker
.\backup-lpls-project.ps1

# 方法 3：执行空跑测试（不需要管理员权限）
.\run-backup-dryrun.ps1
```

#### 备份内容

- **Docker 镜像**：`lpls-app-<时间戳>.tar`（约 0.4 GB）
- **WSL 系统**：`Ubuntu_22.04-<时间戳>.tar`（约 22 GB）
- **配置文件**：`configuration-<时间戳>.json`
- **数据库**：`alarm_event-<时间戳>.db`（约 42 MB）

#### 备份位置

默认备份目录：`D:\Backups\lpls-project`

可以指定自定义目录：
```powershell
.\backup-lpls-project.ps1 -BackupDir "E:\MyBackups"
```

#### 详细说明

更多详细信息请参考：`BACKUP-SCRIPTS-README.md`

---

## ⚡ 性能优化

### Docker 性能优化

`docker-run.sh` 已包含以下优化：

1. **网络优化**：
   - `--network=host`：消除桥接延迟，API 尾延迟从 17ms 降至 5ms

2. **资源限制优化**：
   - `--ulimit nofile=65536:65536`：高并发下不受文件描述符限制
   - `--ulimit memlock=-1:-1`：允许内存锁定（部分 SDK 需要）
   - `--memory-swap=0`：禁用 swap，保证内存访问延迟可预期

3. **日志优化**：
   - 默认日志级别 `-l 2`（ERROR），减少 I/O 开销
   - 日志输出到文件，方便事后分析

### 镜像优化

- ✅ 使用多阶段构建，减小镜像大小
- ✅ 只包含运行时依赖，不包含编译工具
- ✅ 精简 OpenCV 包，只安装实际使用的库
- ✅ 合并 `ldconfig` 调用，减少镜像层数

---

## 📚 脚本说明

项目根目录下保留了以下核心脚本，其他临时调试、修复、测试脚本已清理。

### 核心脚本

#### 1. `docker-run.sh` - 容器启动脚本（推荐使用）

**功能**：启动 Docker 容器，包含性能优化配置。

**用法**：
```bash
# 基本使用
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh

# 自定义配置
LPLS_LOG_LEVEL=4 LPLS_CAMERA=mock wsl -u ubuntu -- bash docker-run.sh
```

**特性**：
- 自动挂载数据库、配置、日志文件
- 性能优化配置（host 网络、资源限制）
- 支持环境变量自定义

#### 2. `build-docker-local.sh` - Docker 镜像构建脚本

**功能**：基于本地编译的二进制文件构建 Docker 镜像。

**用法**：
```bash
# 使用默认标签（日期）
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/build-docker-local.sh

# 指定版本标签
LPLS_VERSION=1.0.0 wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/build-docker-local.sh
```

**流程**：
1. 检查本地构建的资源（`app/build/lpls`、`/opt/lib/libalgo_lib.so`）
2. 创建临时构建目录
3. 复制二进制文件到临时目录
4. 使用 `Dockerfile.local` 构建镜像
5. 清理临时文件

#### 3. `build.sh` - 本地构建脚本

**功能**：在 WSL 环境中编译项目。

**用法**：
```bash
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/build.sh
```

#### 4. `monitor-backend.sh` - 后端监控脚本

**功能**：监控后端进程，崩溃时自动重启。

**用法**：
```bash
# 后台运行
nohup wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/monitor-backend.sh > /tmp/backend-monitor.log 2>&1 &
```

**特性**：
- 每 5 秒检查一次进程状态
- 崩溃时自动重启（最多 10 次）
- 检查 API 响应状态

### 工具脚本

#### 5. `import-prod-table.sh` - 产品数据导入脚本

**功能**：从 Windows 数据库导入产品数据到容器数据库。

**用法**：
```bash
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/import-prod-table.sh
```

**说明**：
- 从 `C:\opt\alarm_event.db` 读取 `prod` 表数据
- 导入到运行中的容器数据库
- 用于修复产品列表为空的问题

#### 6. `fix-split4-paths-in-container.sh` - Split4 配置修复脚本

**功能**：修复容器内 Split4 calib_distort 路径问题。

**用法**：
```bash
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/fix-split4-paths-in-container.sh lpls
```

**说明**：
- 从挂载的 `/opt/split4/calib/` 复制配置文件到 `/opt/app/split4/calib/`
- 解决路径不匹配问题
- **注意**：此功能已集成到 `Dockerfile.local` 的 entrypoint，通常不需要手动运行

#### 7. `switch-algo-lib.sh` - 算法库切换脚本

**功能**：切换算法库类型，同时更新配置文件和符号链接。

**用法**：
```bash
# 切换到 loc_and_aoi 算法库
wsl bash /mnt/c/Users/sunxike/Documents/docker/switch-algo-lib.sh loc_and_aoi

# 切换到 split_hid 算法库
wsl bash /mnt/c/Users/sunxike/Documents/docker/switch-algo-lib.sh split_hid

# 切换到 whole_hid 算法库
wsl bash /mnt/c/Users/sunxike/Documents/docker/switch-algo-lib.sh whole_hid
```

**功能说明**：
1. 复制对应算法库的配置文件到 `/opt/config/`
2. 更新配置文件中的 `ALGO_LIB_TYPE` 字段
3. 切换 `/opt/lib/libalgo_lib.so` 符号链接指向对应的算法库
4. 运行 `ldconfig` 更新动态链接库缓存

**支持的算法库类型**：
- `loc_and_aoi` / `loc` / `aoi` → `libalgo_lib_loc.so`
- `split_hid` / `splithid` → `libalgo_lib_split_hid.so`
- `whole_hid` / `wholehid` → `libalgo_lib_whole_hid.so`

#### 8. `run-local-debug.sh` - 本地调试运行脚本

**功能**：在 WSL 中直接运行应用，方便调试（不通过 Docker）。

**用法**：
```bash
# 基本使用
wsl bash /mnt/c/Users/sunxike/Documents/docker/run-local-debug.sh

# 自定义端口和日志级别
LPLS_PORT=8080 LPLS_LOG_LEVEL=4 wsl bash /mnt/c/Users/sunxike/Documents/docker/run-local-debug.sh
```

**特性**：
- 自动检测并使用 `build-dbg` 或 `build` 目录的可执行文件
- 自动创建必要的目录结构
- 支持实时日志查看
- 日志输出到 `opt/loc_and_aoi/trace.log`

**环境变量**：
- `LPLS_PORT` - 端口号（默认：8080）
- `LPLS_CAMERA` - 相机模式（默认：mock）
- `LPLS_LOG_LEVEL` - 日志级别（默认：4=DEBUG）
- `LPLS_LOG_OUTPUT` - 日志输出（默认：1=文件）

#### 9. `setup-config.sh` - 配置文件设置脚本

**功能**：根据算法库类型复制对应的配置文件。

**用法**：
```bash
wsl bash /mnt/c/Users/sunxike/Documents/docker/setup-config.sh loc_and_aoi
```

**说明**：
- 从 `opt/{算法库类型}/config/` 复制配置文件到 `/opt/config/`
- 自动更新 `ALGO_LIB_TYPE` 配置项
- 通常由 `switch-algo-lib.sh` 调用，不需要单独运行

#### 10. `fix-seeking-image.py` - 占位图片修复脚本

**功能**：修复相机占位图片格式问题。

**用法**：
```bash
wsl bash -c "echo 'lpls' | sudo -S python3 /mnt/c/Users/sunxike/Documents/docker/fix-seeking-image.py"
```

**说明**：
- 修复 `/opt/seeking.jpg` 和 `/opt/lpls.jpg` 的格式问题
- 确保图像文件为有效的 JPG 格式
- 用于解决 "Failed to retrieve image from camera" 错误

### PowerShell 脚本

#### `fix-port.ps1` - 端口转发脚本

**功能**：将 WSL2 的 `localhost:8080` 转发到 Windows 主机的 `localhost:8080`。

**用法**（需要以管理员身份运行）：
```powershell
powershell -ExecutionPolicy Bypass -File fix-port.ps1
```

**功能说明**：
- 自动获取 WSL2 的 IP 地址
- 设置 `netsh interface portproxy` 端口转发规则
- 自动添加 Windows 防火墙规则
- 测试连通性

**使用场景**：
- 当容器运行在 WSL2 中，Windows 主机无法直接访问 `http://localhost:8080` 时
- WSL2 重启后 IP 地址变化，需要重新设置端口转发时

**注意事项**：
- 必须以管理员身份运行 PowerShell
- WSL2 重启后 IP 可能变化，需要重新运行此脚本

### 其他文件

- `Dockerfile.local` - 基于本地构建的 Dockerfile
- `Dockerfile` - 完整构建的 Dockerfile（包含编译步骤）
- `.dockerignore` - Docker 构建忽略文件

---

## 📞 支持

如有问题，请：

1. 查看本文档的[常见问题排查](#常见问题排查)部分
2. 使用[调试工具](#调试工具)收集信息
3. 查看[日志文件](#日志查看)定位问题

---

## 📝 更新日志

### 2026-03-14
- ✅ 修复配置文件路径问题（Windows 路径改为 Linux 路径）
- ✅ 添加算法库切换功能（`switch-algo-lib.sh`）
- ✅ 添加本地调试运行脚本（`run-local-debug.sh`）
- ✅ 修复相机图像获取问题（占位图片格式修复）
- ✅ 添加 `ALGO_LIB_TYPE` 配置字段到 `loc_and_aoi` 配置文件
- ✅ 创建占位图片修复脚本（`fix-seeking-image.py`）
- ✅ **文档整理**：合并所有重要md文件到README，删除31个已合并的文档
  - 合并内容：算法库切换、USB摄像头配置、本地运行、备份恢复、调试工具等
  - 删除文件：配置指南、使用指南、问题分析、测试记录等
- ✅ 更新 README 文档结构，添加USB摄像头配置和算法库切换详细说明

### 2026-03-13
- ✅ 完成单工位单摄像头配置测试（验证系统支持单工位配置）
- ✅ 完成 USB 摄像头访问分析和 usbipd-win 安装配置
- ✅ 完成 USB 桥接功能测试（使用 U盘验证功能正常）
- ✅ 创建 USB 设备连接和管理脚本（6 个脚本）
- ✅ 恢复多工位模式配置（4 工位 6 摄像头）
- ✅ 创建完整备份脚本系统（空跑测试 + 实际备份）
- ✅ 修复 WSL 发行版名称提取问题（处理编码问题）
- ✅ 备份脚本测试成功（Docker 镜像 0.39 GB + WSL 系统 22.2 GB + 配置文件 + 数据库 42.44 MB）
- 📝 详细日志见 `CHANGELOG-20260313.md`

### 2026-03-12

- ✅ 修复 Split4 calib_distort 路径问题（entrypoint 自动处理）
- ✅ trace.log 默认映射到 `C:\opt\trace.log`
- ✅ 支持 DEBUG 日志级别（`LPLS_LOG_LEVEL=4`）
- ✅ 文档重构：合并 30 个分散的 md 文档为统一的 README.md
- ✅ 脚本清理：从 94 个 bash 脚本精简到 6 个核心脚本
- ✅ PowerShell 脚本清理：从 9 个脚本精简到 1 个核心脚本（fix-port.ps1）
- ✅ 临时文件清理：删除 11 个临时文件（Python 调试脚本、GDB 脚本、批处理文件、临时构建目录等）

### 2026-03-11

- ✅ 修复中文乱码问题（安装字体、修改代码）
- ✅ 修复 504 Gateway Timeout（代码修复）
- ✅ 修复 ECONNRESET 错误（监控脚本、前端重试）
- ✅ Docker 镜像构建完成（基于本地构建）

---

**文档版本**：v1.3  
**最后更新**：2026-03-14

---

## 📚 文档整理说明

本文档已整合了项目中的所有重要信息。以下类型的文档已合并到本文档：

- ✅ **配置指南**：算法库切换、配置文件设置、USB摄像头配置
- ✅ **使用指南**：本地运行、Docker构建、容器运行
- ✅ **问题排查**：常见问题、调试工具、故障排查
- ✅ **备份恢复**：备份脚本使用、WSL导出导入

**已删除的文档**（内容已合并到README）：
- 算法库切换指南、配置设置指南、本地调试指南
- USB摄像头配置、usbipd安装、WSL导出指南
- 备份脚本说明、构建测试指南、调试指南
- 各种问题分析和解决方案文档（已合并到问题排查章节）
- 历史测试和验证记录（内容已过时）

**保留的文档**（子模块文档，不影响主README）：
- `app/README.md` - 应用模块文档
- `server/*/README.md` - 服务器模块文档
- `loc_and_aoi/README.md` - 算法库文档
- `split_hid/README.md` - 算法库文档
- `whole_hid/README.md` - 算法库文档
