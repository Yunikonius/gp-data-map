#!/bin/bash
set -uo pipefail

echo "🟢 Запуск SSH..."
/etc/init.d/ssh start
sleep 2

echo "🟢 Очистка данных..."
pkill -9 postgres 2>/dev/null || true
pkill -9 postmaster 2>/dev/null || true
sleep 1

rm -rf /data/data{1..10}
rm -rf /data/master
rm -rf /data/master/gpsne*
rm -f /tmp/.s.PGSQL.*.lock
rm -f /tmp/.s.PGSQL.*

mkdir -p /data/data{1..10}
mkdir -p /data/master
chown -R gpadmin:gpadmin /data

echo "🟢 Настройка доверия SSH для gpadmin..."
su - gpadmin -c "ssh-keygen -t rsa -f /home/gpadmin/.ssh/id_rsa -N '' -q 2>/dev/null || true"
su - gpadmin -c "cat /home/gpadmin/.ssh/id_rsa.pub >> /home/gpadmin/.ssh/authorized_keys"
su - gpadmin -c "chmod 600 /home/gpadmin/.ssh/authorized_keys"
su - gpadmin -c "ssh-keyscan localhost >> /home/gpadmin/.ssh/known_hosts 2>/dev/null || true"

echo "🟢 Создание hostlist..."
echo "localhost" > /data/hostlist_singlenode
cat /data/hostlist_singlenode

echo ""
echo "🟢 Инициализация кластера (gpinitsystem)..."
echo "   10 сегментов, базовый порт: 50000, БД: testdb"
echo ""

su - gpadmin -c "
    cd /data && \
    gpinitsystem -c /data/gpinitsystem_config -h /data/hostlist_singlenode -a 2>&1
" || true

# Разрешаем подключения с Docker Desktop (192.168.65.0/24)
sed -i "/^host.*172.18.0.2/a host     all         gpadmin         192.168.65.0/24       trust" /data/master/gpsne-1/pg_hba.conf
su - gpadmin -c "psql -h localhost -p 5432 -U gpadmin -d testdb -c 'SELECT pg_reload_conf();' 2>/dev/null || true"

echo ""
echo "============================================"
echo "  ✅ Greenplum запущен! Порт: 5433"
echo "============================================"
echo "   psql -h localhost -p 5433 -U gpadmin testdb"
echo ""

# Ожидаем SIGTERM для graceful shutdown
trap 'echo "⏹ Остановка Greenplum..."; su - gpadmin -c "gpstop -a -M fast 2>&1 || true"' INT TERM

echo "🟢 Ожидание..."
tail -f /dev/null
