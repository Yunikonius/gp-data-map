# Подключение Greenplum к DBeaver

## Быстрый старт

```bash
cd /Users/yurisafonov/Downloads/test
docker compose up -d
```

Первый запуск — 5–7 минут (инициализация 10 сегментов).

## Архитектура

| Компонент | Порт | Описание |
|-----------|------|----------|
| Мастер | 5433 | Точка входа для клиентов |
| Сегменты 0–9 | 50000–50009 | Internal, не экспортируются |

**Кластер:** 1 мастер + 10 primary-сегментов (зеркал нет)
**Версия:** Greenplum 6.25.3 / PostgreSQL 9.4.26
**База по умолчанию:** `testdb`

---

## Настройка DBeaver

### 1. Создание подключения

1. **Database → New Database Connection** (или ⌘N)
2. В поиске введите **Greenplum** и выберите драйвер
   - Если Greenplum нет в списке — выберите **PostgreSQL** (Greenplum совместим)

### 2. Параметры подключения

| Параметр | Значение |
|----------|----------|
| **Host** | `localhost` |
| **Port** | `5433` |
| **Database** | `testdb` |
| **Username** | `gpadmin` |
| **Password** | *(пустое)* |

### 3. Настройка драйвера (если выбран PostgreSQL)

1. **Driver Settings** → **Library** → **Download**
2. Выберите **Greenplum** или **PostgreSQL 9.4+**
3. Если драйвер уже есть — пропустите

### 4. Тестирование

1. **Test Connection** — должно показать **Connected**
2. **Finish**

---

## Проверка подключения

```sql
-- Версия
SELECT version();

-- Сегменты
SELECT * FROM gp_segment_configuration ORDER BY 1;

-- Создание тестовой таблицы с DISTRIBUTION
CREATE TABLE test_table (
    id      serial,
    name    text,
    value   numeric,
    created timestamp DEFAULT now()
) DISTRIBUTED BY (id);

-- Вставка данных
INSERT INTO test_table (name, value)
SELECT
    'row_' || g,
    random() * 1000
FROM generate_series(1, 10000) g;

-- Распределение по сегментам
SELECT gp_segment_id, count(*)
FROM test_table
GROUP BY gp_segment_id
ORDER BY gp_segment_id;
```

---

## Управление кластером

### Логи
```bash
docker compose logs greenplum
```

### Перезапуск
```bash
docker compose restart greenplum
```

### Полная остановка и очистка
```bash
docker compose down -v
```

### Подключение к контейнеру
```bash
docker compose exec greenplum bash
su - gpadmin
psql -h localhost -p 5433 -U gpadmin testdb
```

### Статус кластера
```bash
docker compose exec greenplum su - gpadmin -c "gpstate"
```

---

## Ресурсы

- Docker: 32 ГБ RAM (лимит контейнера)
- Данные: volume `test_gp-data`
- Сегменты: 10 × `/data/data{1..10}/gpsne{0..9}`
