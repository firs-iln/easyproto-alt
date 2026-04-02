# MTProto Proxy Docker Stand

Docker-стенд для быстрого запуска [seriyps/mtproto_proxy](https://github.com/seriyps/mtproto_proxy) — альтернативной Erlang-реализации MTProto Proxy для Telegram.

## Возможности

- Запуск через `docker compose` без установки Erlang
- Поддержка обычного MTProto (classic), Fake-TLS и Fake-TLS only режимов
- Policy `max_connections` — ограничение соединений по IP
- Multi-port / multi-secret конфигурации
- Настройка через `.env` и шаблонизацию конфига
- Генерация готовых `tg://proxy` ссылок

## Быстрый старт

### 1. Клонировать репозиторий

```bash
git clone <repo-url>
cd easyproto-alt
```

### 2. Создать `.env`

```bash
cp .env.example .env
```

### 3. Сгенерировать secret

**Для Fake-TLS (рекомендуется):**

```bash
./scripts/generate-faketls-secret.sh www.google.com
```

**Для обычного режима:**

```bash
./scripts/generate-secret.sh
```

Скопируйте полученный secret в `.env` (поле `MTP_SECRET`).

### 4. Заполнить `.env`

Обязательные поля:

```env
PUBLIC_HOST=1.2.3.4          # ваш внешний IP
MTP_PORT=443
MTP_MODE=faketls             # classic | faketls | faketls_only
MTP_SECRET=<secret из шага 3>
TLS_DOMAIN=www.google.com    # домен-маска для Fake-TLS
```

### 5. Запустить стенд

```bash
docker compose up -d --build
```

### 6. Получить ссылку для Telegram

```bash
docker compose logs mtproto-proxy | grep "tg://proxy"
```

Или:

```bash
source .env && ./scripts/show-link.sh
```

### 7. Подключить клиент

Откройте полученную ссылку `tg://proxy?...` в Telegram или добавьте прокси вручную в настройках.

## Режимы запуска

### Classic — обычный MTProto

Поддерживает все протоколы (legacy, secure, fake-tls). Подходит для совместимости со старыми клиентами.

```env
MTP_MODE=classic
```

### Fake-TLS (рекомендуется)

Маскирует трафик под TLS 1.3 к указанному домену. Допускает также secure-подключения.

```env
MTP_MODE=faketls
TLS_DOMAIN=www.google.com
```

### Fake-TLS only

Только Fake-TLS, другие протоколы отклоняются. Максимальная маскировка.

```env
MTP_MODE=faketls_only
TLS_DOMAIN=www.google.com
```

### Multi-port / multi-secret

Для разграничения клиентов или тарифов — несколько портов с разными секретами.

**1. В `.env` раскомментируйте дополнительные порты:**

```env
MTP_PORT=443
MTP_SECRET=aabbccdd11223344aabbccdd11223344
MTP_TAG=

MTP_PORT_2=8443
MTP_SECRET_2=11223344556677881122334455667788
MTP_TAG_2=
```

**2. В `compose.yaml` раскомментируйте маппинг портов:**

```yaml
ports:
  - "${MTP_PORT:-443}:${MTP_PORT:-443}"
  - "${MTP_PORT_2:-8443}:${MTP_PORT_2:-8443}"
```

**3. Перезапустите:**

```bash
docker compose up -d --build
```

### Host network

Для случаев, когда нужен прямой доступ к сетевому стеку хоста:

```bash
docker compose --profile host up mtproto-proxy-host -d --build
```

В этом режиме порты не маппятся — контейнер слушает напрямую на указанных портах хоста.

## Ограничение соединений (policy)

Включите policy `max_connections` для ограничения числа подключений с одного IP:

```env
POLICY_ENABLED=true
MAX_CONNECTIONS=100
```

Лимит применяется на пару `(port, client_ip)`. Учитывайте, что один пользователь Telegram открывает 3-8 соединений, поэтому `MAX_CONNECTIONS=100` ≈ 12-33 пользователя с одного IP.

## Переменные окружения

| Переменная | По умолчанию | Описание |
|---|---|---|
| `PUBLIC_HOST` | — | Внешний IP/домен для ссылок |
| `MTP_PORT` | `443` | Порт прокси |
| `MTP_MODE` | `faketls` | Режим: `classic`, `faketls`, `faketls_only` |
| `MTP_SECRET` | авто | Secret (32 hex символа) |
| `MTP_TAG` | — | Тег от @MTProxybot (опционально) |
| `TLS_DOMAIN` | `www.google.com` | Домен-маска для Fake-TLS |
| `POLICY_ENABLED` | `false` | Включить policy max_connections |
| `MAX_CONNECTIONS` | `100` | Лимит соединений на (port, ip) |
| `LOG_TO_STDOUT` | `true` | Логи в stdout |
| `LOG_LEVEL` | `info` | Уровень логов |
| `EXTERNAL_IP` | — | Задать IP явно (без автоопределения) |
| `ERLANG_COOKIE` | `mtproto-proxy-cookie` | Cookie для Erlang VM |
| `MTP_PORT_2` | — | Второй порт |
| `MTP_SECRET_2` | — | Secret для второго порта |
| `MTP_PORT_3` | — | Третий порт |
| `MTP_SECRET_3` | — | Secret для третьего порта |

## Утилитарные скрипты

| Скрипт | Назначение |
|---|---|
| `scripts/generate-secret.sh` | Генерация обычного secret |
| `scripts/generate-faketls-secret.sh [domain]` | Генерация Fake-TLS secret |
| `scripts/show-link.sh` | Вывод `tg://proxy` ссылок |
| `scripts/render-config.sh` | Рендер `sys.config` из env (используется entrypoint) |

## Структура репозитория

```
.
├── compose.yaml                        # Docker Compose
├── .env.example                        # Шаблон переменных
├── docker/
│   ├── Dockerfile                      # Сборка из исходников
│   ├── entrypoint.sh                   # Точка входа контейнера
│   └── templates/
│       ├── prod-sys.config.template    # Справочный шаблон конфига
│       └── vm.args.template            # Справочный шаблон vm.args
├── scripts/
│   ├── generate-secret.sh
│   ├── generate-faketls-secret.sh
│   ├── show-link.sh
│   └── render-config.sh
└── logs/                               # Volume для логов
```

## Диагностика

### Статус контейнера

```bash
docker compose ps
```

### Логи

```bash
docker compose logs -f mtproto-proxy
```

### Просмотр сгенерированного конфига

```bash
docker compose exec mtproto-proxy cat /tmp/sys.config
```

### Перезапуск

```bash
docker compose restart mtproto-proxy
```

### Полная пересборка

```bash
docker compose down
docker compose up -d --build
```

### Проверка порта

```bash
nc -zv <host> <port>
```

### Проверка ссылки

```bash
source .env && ./scripts/show-link.sh
```

## Ограничения первого этапа

- Это Docker-стенд для тестирования и небольших установок, не финальный production deployment. Для высоких нагрузок автор рекомендует установку в ОС.
- Hot reload конфигурации в Docker не поддерживается — нужен рестарт контейнера.
- Per-IP bandwidth limit отсутствует.
- Полноценный per-user control plane отсутствует — разграничение клиентов только через разные secrets/порты.
- Автоматическая выдача secrets клиентам не реализована.
- HA-кластер и автоматический failover не входят в scope.

## Ссылки

- [seriyps/mtproto_proxy](https://github.com/seriyps/mtproto_proxy) — исходный проект
- [Документация конфигурации](https://github.com/seriyps/mtproto_proxy/blob/master/src/mtproto_proxy.app.src) — все параметры
