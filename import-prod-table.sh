#!/bin/bash
# =============================================================================
# import-prod-table.sh — 导入 prod 表数据到容器
# =============================================================================

SOURCE_DB="/mnt/c/opt/alarm_event.db"
CONTAINER="lpls"
CONTAINER_DB="/opt/alarm_event.db"

if [ ! -f "$SOURCE_DB" ]; then
    echo "❌ 源数据库不存在: $SOURCE_DB"
    exit 1
fi

if ! docker ps -q --filter name="$CONTAINER" | grep -q .; then
    echo "❌ 容器 $CONTAINER 未运行"
    exit 1
fi

echo "========================================================"
echo "  导入 prod 表数据到容器"
echo "========================================================"

# 检查源数据
echo "=== 1. 检查源数据 ==="
COUNT=$(sqlite3 "$SOURCE_DB" "SELECT COUNT(*) FROM prod;" 2>/dev/null || echo "0")
echo "  源数据库 prod 表记录数: $COUNT"

if [ "$COUNT" -eq 0 ]; then
    echo "  ⚠️  源数据库中没有 prod 表数据"
    exit 1
fi

# 导出数据
EXPORT_FILE="/tmp/prod_table_export_$(date +%Y%m%d_%H%M%S).sql"
sqlite3 "$SOURCE_DB" <<'EOF' > "$EXPORT_FILE"
.mode insert prod
SELECT * FROM prod;
EOF

echo "  ✅ 已导出到: $EXPORT_FILE"
echo "  前3条记录:"
head -3 "$EXPORT_FILE" | sed 's/^/    /'

# 检查容器表结构
echo ""
echo "=== 2. 检查容器表结构 ==="
CONTAINER_SCHEMA=$(docker exec "$CONTAINER" sqlite3 "$CONTAINER_DB" ".schema prod" 2>/dev/null)
if [ -z "$CONTAINER_SCHEMA" ]; then
    echo "  容器内无 prod 表，创建表..."
    docker exec "$CONTAINER" sqlite3 "$CONTAINER_DB" <<'SQL'
CREATE TABLE IF NOT EXISTS prod (
    prod TEXT NOT NULL,
    setting BLOB,
    PRIMARY KEY(prod)
);
SQL
else
    echo "  容器内表结构:"
    echo "$CONTAINER_SCHEMA" | sed 's/^/    /'
    # 清空现有数据
    docker exec "$CONTAINER" sqlite3 "$CONTAINER_DB" "DELETE FROM prod;"
fi

# 导入数据
echo ""
echo "=== 3. 导入数据 ==="
docker cp "$EXPORT_FILE" "$CONTAINER:/tmp/prod_import.sql"

docker exec "$CONTAINER" bash -c "
    sqlite3 $CONTAINER_DB < /tmp/prod_import.sql
    NEW_COUNT=\$(sqlite3 $CONTAINER_DB 'SELECT COUNT(*) FROM prod;')
    echo \"✅ 已导入 \$NEW_COUNT 条记录\"
    
    echo \"产品列表:\"
    sqlite3 $CONTAINER_DB 'SELECT prod FROM prod ORDER BY prod;'
"

if [ $? -eq 0 ]; then
    echo ""
    echo "========================================================"
    echo "  ✅ 导入完成！"
    echo "========================================================"
    echo ""
    echo "  现在可以测试 API:"
    echo "    curl http://localhost:8080/get_prod_list"
else
    echo ""
    echo "  ❌ 导入失败"
    exit 1
fi

rm -f "$EXPORT_FILE"
