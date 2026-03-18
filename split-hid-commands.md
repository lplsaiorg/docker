# split_hid 算法相关命令参考

## 一、算法库切换

### 切换到 split_hid 算法
```bash
cd /mnt/c/Users/sunxike/Documents/docker
bash switch-algo-lib.sh split_hid
```

或使用 wsl 命令：
```bash
wsl -u ubuntu -- bash switch-algo-lib.sh split_hid
```

## 二、本地编译

### 编译所有算法库（包括 split_hid）
```bash
cd /mnt/c/Users/sunxike/Documents/docker
bash build.sh
```

### 仅编译算法库
```bash
bash build.sh --algo-only
```

### 编译特定 split_hid 算法库
```bash
cd split_hid
mkdir -p build && cd build
cmake ..
make -j$(nproc)
sudo cp libalgo_lib.so /opt/lib/libalgo_lib_split_hid.so
```

## 三、本地运行

### 使用脚本运行 split_hid
```bash
cd /mnt/c/Users/sunxike/Documents/docker
bash run-local-debug.sh split_hid
```

### 使用环境变量指定
```bash
LPLS_ALGO_TYPE=split_hid bash run-local-debug.sh
```

### 直接运行可执行文件
```bash
cd /mnt/c/Users/sunxike/Documents/docker
./app/build/lpls -p 8080 -c mock -l 4 -o 1
```

### 查看 split_hid 日志
```bash
tail -f /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/trace.log
```

## 四、Docker 容器运行

### 标准模式运行 split_hid
```bash
cd /mnt/c/Users/sunxike/Documents/docker
bash docker-run.sh split_hid
```

### 使用环境变量指定
```bash
LPLS_ALGO_TYPE=split_hid bash docker-run.sh
```

### USB 摄像头模式运行 split_hid
```bash
bash docker-run-usb.sh split_hid
```

### 自定义配置运行
```bash
LPLS_LOG_LEVEL=4 \
LPLS_CAMERA=haikang \
LPLS_TBB_THREADS=8 \
LPLS_ALGO_TYPE=split_hid \
bash docker-run.sh
```

### 查看容器日志
```bash
docker logs -f lpls
```

### 查看文件日志
```bash
tail -f /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/trace.log
```

## 五、Docker 镜像构建和导出

### 构建镜像并自动导出 split_hid
```bash
cd /mnt/c/Users/sunxike/Documents/docker
bash build.sh --docker --export --algo=split_hid
```

### 手动导出 split_hid 镜像
```bash
bash backup-image.sh split_hid
```

### 导出到带时间戳的文件
```bash
cd /mnt/c/Users/sunxike/Documents/docker/opt/split_hid
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
docker save lpls-app:latest > lpls-app-latest-split_hid-${TIMESTAMP}.tar
```

## 六、配置管理

### 查看 split_hid 配置
```bash
cat /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/config/configuration.json | python3 -m json.tool | less
```

### 在容器中查看配置
```bash
docker exec lpls cat /opt/config/configuration.json | python3 -m json.tool | less
```

## 七、API 测试

### 基本 API 测试
```bash
curl http://localhost:8080/get_run_status
curl http://localhost:8080/get_auto_status
curl http://localhost:8080/get_current_prod
```

### 产品列表
```bash
curl http://localhost:8080/get_prod_list
```

### 运行数据
```bash
curl http://localhost:8080/get_running_data
```

## 八、数据库操作

### 查看 split_hid 数据库
```bash
ls -lh /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/alarm_event.db
```

### 查看产品列表
```bash
sqlite3 /mnt/c/Users/sunxike/Documents/docker/opt/split_hid/alarm_event.db "SELECT * FROM prod;"
```

## 九、完整流程示例

### 从编译到运行 split_hid
```bash
cd /mnt/c/Users/sunxike/Documents/docker

# 1. 编译
bash build.sh

# 2. 切换算法库
bash switch-algo-lib.sh split_hid

# 3. 本地测试运行
bash run-local-debug.sh split_hid

# 4. 构建 Docker 镜像
bash build-docker-local.sh

# 5. 运行容器
bash docker-run.sh split_hid
```

### 修改代码后重新部署 split_hid
```bash
# 1. 重新编译
bash build.sh

# 2. 重新构建镜像
bash build-docker-local.sh

# 3. 重启容器
docker stop lpls && docker rm lpls
bash docker-run.sh split_hid
```

## 十、环境变量

### split_hid 相关环境变量
```bash
LPLS_ALGO_TYPE=split_hid    # 算法类型
LPLS_PORT=8080              # 监听端口
LPLS_CAMERA=mock             # 相机模式（mock|haikang）
LPLS_LOG_LEVEL=4            # 日志级别（2=ERROR, 4=DEBUG）
LPLS_LOG_OUTPUT=1           # 日志输出（0=终端, 1=文件）
LPLS_TBB_THREADS=8          # TBB 线程数
```

## 十一、文件位置

### split_hid 相关文件路径
- 配置文件: `opt/split_hid/config/configuration.json`
- 日志文件: `opt/split_hid/trace.log`
- 数据库文件: `opt/split_hid/alarm_event.db`
- 视频/图片目录: `opt/split_hid/video/`
- 历史记录: `opt/split_hid/history/`
- 算法库: `/opt/lib/libalgo_lib_split_hid.so`
- 符号链接: `/opt/lib/libalgo_lib.so` (指向当前使用的算法库)

## 十二、快速参考

```bash
# 切换算法库
bash switch-algo-lib.sh split_hid

# 本地运行
bash run-local-debug.sh split_hid

# 容器运行
bash docker-run.sh split_hid

# 查看日志
tail -f opt/split_hid/trace.log

# 测试 API
curl http://localhost:8080/get_run_status
```
