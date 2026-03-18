# WSL Ubuntu 容器部署手册

> 本手册适用于在 Windows 环境下通过 WSL2 (Ubuntu) 部署 lpls 容器系统  
> 所有操作均在 Windows PowerShell 中通过 `wsl` 命令执行

---

## 📋 目录

1. [环境准备](#环境准备)
2. [依赖脚本清单](#依赖脚本清单)
3. [完整部署流程](#完整部署流程)
4. [容器运行](#容器运行)
5. [算法库切换](#算法库切换)
6. [USB 摄像头配置](#usb-摄像头配置)
7. [验证与测试](#验证与测试)
8. [常见问题排查](#常见问题排查)
9. [快速参考](#快速参考)

---

## 🔧 环境准备

### 1.1 系统要求

- **操作系统**: Windows 10/11
- **WSL2**: 已安装并配置 Ubuntu 22.04
- **Docker**: 已在 WSL2 中安装并运行
- **PowerShell**: Windows PowerShell 5.1 或 PowerShell 7+

### 1.2 验证环境

在 Windows PowerShell 中执行：

```powershell
# 检查 WSL 是否安装
wsl --list --verbose

# 检查 Docker 是否运行
wsl -u ubuntu -- docker ps

# 检查项目目录
wsl -u ubuntu -- ls -la /mnt/c/Users/sunxike/Documents/docker
```

### 1.3 安装必要工具（如未安装）

```powershell
# 在 WSL2 中安装基础工具
wsl -u ubuntu -- bash -c "sudo apt-get update && sudo apt-get install -y curl wget git build-essential"
```

---

## 📦 依赖脚本清单

### 核心部署脚本

以下脚本位于项目根目录 `/mnt/c/Users/sunxike/Documents/docker/`：

| 脚本文件 | 功能说明 | 必需 |
|---------|---------|------|
| `build.sh` | 本地编译脚本（编译算法库和主程序） | ✅ |
| `build-docker-local.sh` | 基于本地编译资源构建 Docker 镜像 | ✅ |
| `docker-run.sh` | 标准容器启动脚本（Mock 相机） | ✅ |
| `docker-run-usb.sh` | USB 摄像头容器启动脚本 | ⚠️ |
| `switch-algo-lib.sh` | 算法库切换脚本 | ⚠️ |
| `setup-config.sh` | 配置文件设置脚本 | ⚠️ |

### USB 设备管理脚本

| 脚本文件 | 功能说明 | 必需 |
|---------|---------|------|
| `connect-usb-camera.sh` | USB 设备连接到 WSL2 | ⚠️ |
| `fix-usbip-vhci.sh` | 修复 vhci-hcd 模块 | ⚠️ |
| `find-usb-device.sh` | 查找 USB 设备 | ⚠️ |
| `test-usb-camera-access.sh` | 验证 USB 摄像头访问 | ⚠️ |

### 工具脚本

| 脚本文件 | 功能说明 | 必需 |
|---------|---------|------|
| `import-prod-table.sh` | 导入产品数据到数据库 | ⚠️ |
| `monitor-backend.sh` | 后端监控脚本（自动重启） | ⚠️ |
| `fix-split4-paths-in-container.sh` | 修复 Split4 路径问题 | ⚠️ |
| `run-local-debug.sh` | 本地调试运行（非容器） | ⚠️ |

### PowerShell 脚本

| 脚本文件 | 功能说明 | 必需 |
|---------|---------|------|
| `fix-port.ps1` | Windows 端口转发配置 | ⚠️ |

### Dockerfile

| 文件 | 功能说明 | 必需 |
|-----|---------|------|
| `Dockerfile.local` | 基于本地构建的 Dockerfile | ✅ |

---

## 🚀 完整部署流程

### 步骤 1: 进入项目目录

```powershell
# 在 PowerShell 中切换到项目目录
cd C:\Users\sunxike\Documents\docker
```

### 步骤 2: 本地编译（WSL2 环境）

```powershell
# 完整编译（算法库 + 主程序）
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/build.sh

# 或仅编译算法库
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/build.sh --algo-only

# 或仅编译主程序（需要先编译算法库）
wsl -u ubuntu -- bash -c "cd /mnt/c/Users/sunxike/Documents/docker/app && mkdir -p build && cd build && cmake .. && make -j\$(nproc)"
```

**编译输出位置**：
- 主程序: `app/build/lpls`
- 算法库: `/opt/lib/libalgo_lib.so`（符号链接）
- 算法库文件: `/opt/lib/libalgo_lib_loc.so`, `libalgo_lib_split_hid.so`, `libalgo_lib_whole_hid.so`

### 步骤 3: 构建 Docker 镜像

```powershell
# 使用默认版本号（日期格式：YYYYMMDD）
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/build-docker-local.sh

# 或指定版本号
wsl -u ubuntu -- bash -c "LPLS_VERSION=1.0.0 bash /mnt/c/Users/sunxike/Documents/docker/build-docker-local.sh"
```

**验证镜像**：
```powershell
# 查看构建的镜像
wsl -u ubuntu -- docker images | Select-String "lpls-app"

# 查看镜像详细信息
wsl -u ubuntu -- docker images lpls-app --format "{{.Repository}}:{{.Tag}} - {{.Size}}"
```

### 步骤 4: 配置数据库和配置文件

```powershell
# 检查数据库文件是否存在
wsl -u ubuntu -- ls -lh /mnt/c/Users/sunxike/Documents/docker/opt/loc_and_aoi/alarm_event.db

# 检查配置文件是否存在
wsl -u ubuntu -- ls -lh /mnt/c/Users/sunxike/Documents/docker/opt/loc_and_aoi/config/configuration.json
```

**如果数据库不存在，需要导入产品数据**：
```powershell
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/import-prod-table.sh
```

### 步骤 5: 启动容器

#### 5.1 标准模式（Mock 相机）

```powershell
# 使用默认算法（loc_and_aoi）
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh

# 指定算法类型
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh split_hid
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh whole_hid

# 使用环境变量指定算法
wsl -u ubuntu -- bash -c "LPLS_ALGO_TYPE=split_hid bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh"
```

#### 5.2 DEBUG 模式

```powershell
# DEBUG 日志级别运行
wsl -u ubuntu -- bash -c "LPLS_LOG_LEVEL=4 bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh"
```

#### 5.3 自定义配置

```powershell
wsl -u ubuntu -- bash -c @"
LPLS_LOG_LEVEL=4 \
LPLS_CAMERA=haikang \
LPLS_TBB_THREADS=8 \
LPLS_ALGO_TYPE=split_hid \
bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh
"@
```

### 步骤 6: 配置 Windows 端口转发（可选）

如果需要在 Windows 主机访问容器服务：

```powershell
# 以管理员身份运行 PowerShell，执行端口转发脚本
powershell -ExecutionPolicy Bypass -File C:\Users\sunxike\Documents\docker\fix-port.ps1
```

或手动配置：

```powershell
# 获取 WSL2 IP 地址
$WslIp = (wsl -u ubuntu -- bash -c "ip route | grep default | awk '{print `$3}'").Trim()

# 设置端口转发（需要管理员权限）
netsh interface portproxy add v4tov4 listenport=8080 listenaddress=0.0.0.0 connectport=8080 connectaddress=$WslIp

# 添加防火墙规则
New-NetFirewallRule -DisplayName "WSL2 lpls" -Direction Inbound -LocalPort 8080 -Protocol TCP -Action Allow
```

---

## 🏃 容器运行

### 查看容器状态

```powershell
# 查看运行中的容器
wsl -u ubuntu -- docker ps | Select-String "lpls"

# 查看容器详细信息
wsl -u ubuntu -- docker inspect lpls
```

### 查看容器日志

```powershell
# 查看所有日志
wsl -u ubuntu -- docker logs lpls

# 实时查看日志
wsl -u ubuntu -- docker logs -f lpls

# 查看最后 100 行
wsl -u ubuntu -- docker logs --tail 100 lpls
```

### 查看文件日志

#### 方法 1：使用便捷脚本（推荐，无延迟）

```powershell
# 使用 tail-trace-log.sh 脚本（推荐）
# 该脚本在容器内查看日志，避免 WSL2 Windows 文件系统同步延迟问题
wsl -d lpls_prod -- bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash tail-trace-log.sh split_hid"

# 指定其他算法类型
wsl -d lpls_prod -- bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash tail-trace-log.sh loc_and_aoi"
wsl -d lpls_prod -- bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash tail-trace-log.sh whole_hid"
```

**优点**：
- ✅ 在容器内查看，无文件系统同步延迟
- ✅ 自动检测交互式/非交互式环境
- ✅ 自动根据算法类型选择正确的日志路径

#### 方法 2：直接查看文件（可能有延迟）

```powershell
# 实时查看 trace.log（Windows 文件系统，可能有延迟）
wsl -u ubuntu -- tail -f /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/trace.log

# 查看最后 100 行
wsl -u ubuntu -- tail -100 /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/trace.log

# 搜索错误日志
wsl -u ubuntu -- grep -i "error" /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/trace.log | Select-Object -Last 20
```

#### 方法 3：在容器内直接查看

```powershell
# 进入容器查看日志（无延迟）
wsl -d lpls_prod -- docker exec -it lpls tail -f /opt/trace.log

# 查看最后 100 行
wsl -d lpls_prod -- docker exec lpls tail -100 /opt/trace.log
```

### 停止和删除容器

```powershell
# 停止容器
wsl -u ubuntu -- docker stop lpls

# 删除容器
wsl -u ubuntu -- docker rm lpls

# 完整重启流程
wsl -u ubuntu -- bash -c "docker stop lpls && docker rm lpls && bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh"
```

### 容器资源监控

```powershell
# 查看容器资源使用情况
wsl -u ubuntu -- docker stats lpls

# 查看容器健康状态
wsl -u ubuntu -- docker inspect lpls --format '{{.State.Health.Status}}'
```

---

## 🔄 算法库切换

### 支持的算法库类型

- **loc_and_aoi** - 定位和 AOI 算法库（默认）
- **split_hid** - 分片隐裂检测算法库
- **whole_hid** - 整片隐裂检测算法库

### 切换算法库

```powershell
# 切换到 loc_and_aoi
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/switch-algo-lib.sh loc_and_aoi

# 切换到 split_hid
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/switch-algo-lib.sh split_hid

# 切换到 whole_hid
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/switch-algo-lib.sh whole_hid
```

### 验证切换结果

```powershell
# 检查符号链接
wsl -u ubuntu -- ls -lh /opt/lib/libalgo_lib.so

# 检查配置文件
wsl -u ubuntu -- grep ALGO_LIB_TYPE /opt/config/configuration.json
```

### 使用新算法运行容器

```powershell
# 使用 split_hid 算法运行
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh split_hid

# 或使用环境变量
wsl -u ubuntu -- bash -c "LPLS_ALGO_TYPE=split_hid bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh"
```

---

## 📷 USB 摄像头配置

### 前置要求

#### 1. 安装 usbipd-win（Windows 端）

```powershell
# 方法 1: 使用 winget（推荐）
winget install --interactive --exact dorssel.usbipd-win

# 方法 2: 使用 Scoop
scoop install usbipd-win

# 验证安装
usbipd version
```

#### 2. 在 WSL2 中安装 USBIP 客户端

```powershell
wsl -u ubuntu -- bash -c @"
sudo apt-get update && \
sudo apt-get install -y linux-tools-generic hwdata && \
sudo update-alternatives --install /usr/local/bin/usbip usbip /usr/lib/linux-tools/*/usbip 20
"@

# 验证安装
wsl -u ubuntu -- usbip version
```

### USB 摄像头连接流程

#### 步骤 1: Windows 端绑定摄像头

```powershell
# 查看所有 USB 设备
usbipd list

# 找到摄像头设备（通常名称包含 "Hikvision"、"Camera" 等）
# 绑定摄像头（替换 <busid> 为实际值，例如 1-8）
usbipd bind --busid <busid>
```

#### 步骤 2: WSL2 端连接摄像头

```powershell
# 修复 vhci-hcd 模块（首次使用或出错时）
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/fix-usbip-vhci.sh

# 连接摄像头到 WSL2（替换 <busid> 为实际值）
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/connect-usb-camera.sh <busid>

# 完整验证流程（推荐）
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/test-usb-camera-access.sh <busid>
```

#### 步骤 3: 配置摄像头参数

编辑配置文件 `/mnt/c/Users/sunxike/Documents/docker/opt/{算法类型}/config/configuration.json`：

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

#### 步骤 4: 启动支持 USB 的容器

```powershell
# 使用 USB 支持脚本启动
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run-usb.sh

# 指定算法类型
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run-usb.sh split_hid
```

### 验证 USB 摄像头访问

```powershell
# 检查设备在 WSL2 中可见
wsl -u ubuntu -- lsusb | Select-String -Pattern "hikvision|hik"

# 检查容器 USB 设备挂载
wsl -u ubuntu -- docker exec lpls ls -la /dev/bus/usb/

# 检查容器日志中的相机初始化信息
wsl -u ubuntu -- docker logs lpls | Select-String -Pattern "camera|device|usb|mv_cc"
```

---

## ✅ 验证与测试

### API 测试

```powershell
# 测试运行状态
wsl -u ubuntu -- curl http://localhost:8080/get_run_status

# 测试自动状态
wsl -u ubuntu -- curl http://localhost:8080/get_auto_status

# 测试当前产品
wsl -u ubuntu -- curl http://localhost:8080/get_current_prod

# 测试产品列表
wsl -u ubuntu -- curl http://localhost:8080/get_prod_list

# 测试运行数据
wsl -u ubuntu -- curl http://localhost:8080/get_running_data

# 测试 UI 设置
wsl -u ubuntu -- curl http://localhost:8080/ui_setting

# 读取产品设置
wsl -u ubuntu -- curl "http://localhost:8080/setting_read?prod=花篮"

# 设置当前产品
wsl -u ubuntu -- curl -X POST http://localhost:8080/set_current_prod -d "prod=花篮"
```

### 从 Windows 主机测试（需要端口转发）

```powershell
# 测试 API（需要先配置端口转发）
curl http://localhost:8080/get_run_status
```

### 数据库验证

```powershell
# 检查数据库文件
wsl -u ubuntu -- ls -lh /mnt/c/Users/sunxike/Documents/docker/opt/loc_and_aoi/alarm_event.db

# 查看产品列表
wsl -u ubuntu -- docker exec lpls sqlite3 /opt/alarm_event.db "SELECT * FROM prod;"

# 查看数据库表结构
wsl -u ubuntu -- docker exec lpls sqlite3 /opt/alarm_event.db ".schema"
```

---

## 🔍 常见问题排查

### 问题 1: 编译失败

**症状**：`build.sh` 执行失败

**排查步骤**：
```powershell
# 检查依赖是否安装完整
wsl -u ubuntu -- bash -c "dpkg -l | Select-String -Pattern 'cmake|gcc|g\+\+'"

# 检查磁盘空间
wsl -u ubuntu -- df -h

# 查看编译错误信息
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/build.sh 2>&1 | Select-Object -Last 50
```

### 问题 2: 镜像构建失败

**症状**：`build-docker-local.sh` 执行失败

**排查步骤**：
```powershell
# 确保已完成本地编译
wsl -u ubuntu -- ls -la /mnt/c/Users/sunxike/Documents/docker/app/build/lpls
wsl -u ubuntu -- ls -la /opt/lib/libalgo_lib.so

# 检查 Docker 是否运行
wsl -u ubuntu -- docker ps

# 查看构建日志
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/build-docker-local.sh 2>&1 | Select-Object -Last 50
```

### 问题 3: 容器启动失败

**症状**：容器无法启动或立即退出

**排查步骤**：
```powershell
# 查看容器日志
wsl -u ubuntu -- docker logs lpls

# 检查配置文件路径是否正确
wsl -u ubuntu -- ls -la /mnt/c/Users/sunxike/Documents/docker/opt/loc_and_aoi/config/configuration.json

# 检查数据库文件是否存在
wsl -u ubuntu -- ls -la /mnt/c/Users/sunxike/Documents/docker/opt/loc_and_aoi/alarm_event.db

# 检查端口是否被占用
wsl -u ubuntu -- netstat -tlnp | Select-String "8080"
```

### 问题 4: Windows 主机无法访问 localhost:8080

**症状**：浏览器无法访问 `http://localhost:8080`

**解决方案**：
```powershell
# 使用端口转发脚本（推荐）
powershell -ExecutionPolicy Bypass -File C:\Users\sunxike\Documents\docker\fix-port.ps1

# 或手动配置（需要管理员权限）
$WslIp = (wsl -u ubuntu -- bash -c "ip route | grep default | awk '{print `$3}'").Trim()
netsh interface portproxy add v4tov4 listenport=8080 listenaddress=0.0.0.0 connectport=8080 connectaddress=$WslIp
New-NetFirewallRule -DisplayName "WSL2-lpls-8080" -Direction Inbound -Protocol TCP -LocalPort 8080 -Action Allow
```

### 问题 5: USB 摄像头无法访问

**症状**：容器无法检测到 USB 摄像头

**排查步骤**：
```powershell
# 检查 Windows 端是否已绑定
usbipd list

# 检查 WSL2 端是否已连接
wsl -u ubuntu -- lsusb | Select-String -Pattern "hikvision|hik"

# 检查容器 USB 设备挂载
wsl -u ubuntu -- docker exec lpls ls -la /dev/bus/usb/

# 确认使用 docker-run-usb.sh 启动容器
wsl -u ubuntu -- docker inspect lpls --format '{{range .HostConfig.Devices}}{{.PathOnHost}} -> {{.PathInContainer}}{{println}}{{end}}'
```

### 问题 6: 算法库切换失败

**症状**：切换算法库后应用行为异常

**排查步骤**：
```powershell
# 检查算法库文件是否存在
wsl -u ubuntu -- ls -lh /opt/lib/libalgo_lib_*.so

# 检查符号链接是否正确
wsl -u ubuntu -- ls -lh /opt/lib/libalgo_lib.so

# 检查配置文件中的算法库类型
wsl -u ubuntu -- grep ALGO_LIB_TYPE /opt/config/configuration.json

# 运行 ldconfig 更新库缓存
wsl -u ubuntu -- bash -c "echo 'lpls' | sudo -S ldconfig"
```

---

## 📚 快速参考

### 完整部署流程（一键执行）

```powershell
# 1. 编译
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/build.sh

# 2. 构建镜像
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/build-docker-local.sh

# 3. 启动容器
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh

# 4. 配置端口转发（可选）
powershell -ExecutionPolicy Bypass -File C:\Users\sunxike\Documents\docker\fix-port.ps1
```

### 常用命令速查

#### 容器管理
```powershell
# 启动容器
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh

# 停止容器
wsl -u ubuntu -- docker stop lpls

# 删除容器
wsl -u ubuntu -- docker rm lpls

# 重启容器
wsl -u ubuntu -- bash -c "docker stop lpls && docker rm lpls && bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh"

# 查看容器状态
wsl -u ubuntu -- docker ps | Select-String "lpls"

# 查看容器日志
wsl -u ubuntu -- docker logs -f lpls
```

#### 日志查看
```powershell
# 使用便捷脚本查看日志（推荐，无延迟）
wsl -d lpls_prod -- bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash tail-trace-log.sh split_hid"

# 实时查看日志（Windows 文件系统，可能有延迟）
wsl -u ubuntu -- tail -f /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/trace.log

# 在容器内直接查看（无延迟）
wsl -d lpls_prod -- docker exec -it lpls tail -f /opt/trace.log

# 查看错误日志
wsl -u ubuntu -- grep -i "error" /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/trace.log | Select-Object -Last 20
```

#### API 测试
```powershell
# 测试运行状态
wsl -u ubuntu -- curl http://localhost:8080/get_run_status

# 测试产品列表
wsl -u ubuntu -- curl http://localhost:8080/get_prod_list
```

#### 算法库切换
```powershell
# 切换到 split_hid
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/switch-algo-lib.sh split_hid

# 使用新算法运行
wsl -u ubuntu -- bash /mnt/c/Users/sunxike/Documents/docker/docker-run.sh split_hid
```

#### 镜像备份
```powershell
# 备份 split_hid 镜像
wsl bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash backup-image.sh split_hid"

# 备份 loc_and_aoi 镜像
wsl bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash backup-image.sh loc_and_aoi"

# 备份 whole_hid 镜像
wsl bash -c "cd /mnt/c/Users/sunxike/Documents/docker && bash backup-image.sh whole_hid"

# 恢复镜像
wsl -u ubuntu -- docker load -i /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/lpls-app-latest-split_hid.tar
```

### 环境变量说明

| 变量名 | 说明 | 默认值 |
|--------|------|--------|
| `LPLS_IMAGE` | Docker 镜像名 | `lpls-app:latest` |
| `LPLS_CONTAINER` | 容器名称 | `lpls` |
| `LPLS_ALGO_TYPE` | 算法类型 | `loc_and_aoi` |
| `LPLS_PORT` | 监听端口 | `8080` |
| `LPLS_CAMERA` | 相机模式 | `mock` |
| `LPLS_LOG_LEVEL` | 日志级别（2=ERROR, 4=DEBUG） | `2` |
| `LPLS_LOG_OUTPUT` | 日志输出（0=终端, 1=文件） | `1` |
| `LPLS_TBB_THREADS` | TBB 线程数 | `8` |
| `LPLS_VERSION` | 镜像版本号 | `YYYYMMDD` |

### 文件路径说明

| 路径类型 | Windows 路径 | WSL 路径 | 容器内路径 |
|---------|-------------|---------|-----------|
| 项目目录 | `C:\Users\sunxike\Documents\docker` | `/mnt/c/Users/sunxike/Documents/docker` | - |
| 配置文件 | `C:\Users\sunxike\Documents\docker\opt\{算法类型}\config` | `/mnt/c/Users/sunxike/Documents/docker/opt/{算法类型}/config` | `/opt/config` |
| 数据库文件 | `C:\Users\sunxike\Documents\docker\opt\{算法类型}\alarm_event.db` | `/mnt/c/Users/sunxike/Documents/docker/opt/{算法类型}/alarm_event.db` | `/opt/alarm_event.db` |
| 日志文件 | `C:\Users\sunxike\Documents\docker\opt\{算法类型}\trace.log` | `/mnt/c/Users/sunxike/Documents/docker/opt/{算法类型}/trace.log` | `/opt/trace.log` |

---

## 📝 注意事项

1. **所有命令在 Windows PowerShell 中执行**，通过 `wsl -u ubuntu --` 前缀调用 WSL2 命令
2. **sudo 密码**：脚本已自动处理，默认密码为 `lpls`
3. **配置文件路径**：必须使用 Linux 风格（正斜杠），不要使用 Windows 路径
4. **USB 摄像头**：必须使用 `docker-run-usb.sh` 启动容器
5. **端口转发**：WSL2 重启后 IP 地址可能变化，需要重新运行 `fix-port.ps1`
6. **算法库切换**：切换后需要重启容器才能生效
7. **数据库文件**：统一使用项目目录下的数据库文件，通过挂载方式访问

---

## 📞 支持

如有问题，请：

1. 查看本文档的[常见问题排查](#常见问题排查)部分
2. 查看项目主文档：`README.md`
3. 查看命令参考：`command.txt`
4. 查看容器日志和文件日志定位问题

---

**文档版本**：v1.0  
**最后更新**：2026-03-14  
**适用环境**：Windows 10/11 + WSL2 (Ubuntu 22.04) + Docker
