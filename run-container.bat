@echo off
echo 停止并删除旧容器...
docker stop lpls 2>nul
docker rm lpls 2>nul

echo 启动 split_hid 容器...
docker run -d ^
  --name lpls ^
  --restart=on-failure:3 ^
  --network=host ^
  --ulimit nofile=65536:65536 ^
  --ulimit memlock=-1:-1 ^
  --memory-swap=0 ^
  -e TBB_NUM_THREADS=8 ^
  -v C:\Users\sunxike\Documents\docker\opt\split_hid\config:/opt/config:ro ^
  -v C:\Users\sunxike\Documents\docker\opt\split_hid\video:/opt/video:ro ^
  -v C:\Users\sunxike\Documents\docker\opt\split_hid\history:/opt/history ^
  -v C:\Users\sunxike\Documents\docker\opt\split_hid\split4:/opt/split4:ro ^
  -v C:\Users\sunxike\Documents\docker\opt\split_hid\stats:/opt/stats ^
  -v C:\Users\sunxike\Documents\docker\opt\split_hid\alarm_event.db:/opt/alarm_event.db ^
  -v C:\Users\sunxike\Documents\docker\opt\split_hid\trace.log:/opt/trace.log ^
  lpls-app:latest ^
  ./lpls -p 8080 -c mock -l 2 -o 1

echo.
echo 检查容器状态...
docker ps --filter name=lpls --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
echo.
echo 查看日志: docker logs -f lpls
echo API 地址: http://localhost:8080/get_run_status
pause
