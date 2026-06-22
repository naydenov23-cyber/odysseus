# Odysseus on Railway

Минимальная конфигурация для деплоя Odysseus как одного сервиса на Railway.

## Что отличается от обычного запуска

- **Один контейнер вместо четырёх** — отключены `chromadb` (RAG деградирует в keyword-режим), `searxng` (используем публичный инстанс через `SEARXNG_INSTANCE`), `ntfy`.
- **Без docker socket** — Cookbook не работает (не запустит модели).
- **Без PUID/PGID drop** — контейнер крутится от root, потому что Railway single-tenant.
- **Слушает `$PORT`** — Railway сам подставляет порт.
- **Setup.py при старте** — создаёт админа из `ODYSSEUS_ADMIN_USER` / `ODYSSEUS_ADMIN_PASSWORD` и инициализирует SQLite.

## Деплой через CLI

```bash
# 1. логин
railway login

# 2. создать проект и сервис из этого репозитория
railway init
railway link            # привязать к существующему или создать новый

# 3. (Опционально, но рекомендуется) — подключить Volume
railway volume create --mount-path /app/data
# без него auth.json и sqlite пропадут при пересборке

# 4. переменные окружения
railway variables --set "ODYSSEUS_ADMIN_USER=admin" \
                  --set "ODYSSEUS_ADMIN_PASSWORD=<your-strong-password>" \
                  --set "AUTH_ENABLED=true" \
                  --set "SECURE_COOKIES=true" \
                  --set "SEARXNG_INSTANCE=https://searx.be" \
                  --set "ALLOWED_ORIGINS=https://<your-railway-domain>"

# 5. деплой
railway up

# 6. получить публичный URL
railway domain
```

## Что НЕ работает в этой конфигурации

- **Cookbook** (запуск моделей внутри Railway) — невозможно без docker-in-docker.
- **Personal Docs / RAG** — требует ChromaDB. Можно поднять как отдельный Railway-сервис из `chromadb/chroma` и прокинуть `CHROMADB_HOST=<service-name>.railway.internal`, `CHROMADB_PORT=8000`.
- **ntfy push** — публичный инстанс `ntfy.sh` работает, или поднять отдельный сервис.

## Локальный смок-тест Dockerfile.railway

```bash
docker build -f Dockerfile.railway -t odysseus-railway .
docker run --rm -p 8080:8080 \
  -e ODYSSEUS_ADMIN_USER=admin \
  -e ODYSSEUS_ADMIN_PASSWORD=ChangeMe123! \
  -e AUTH_ENABLED=true \
  -e SECURE_COOKIES=false \
  -e ALLOWED_ORIGINS=http://localhost:8080 \
  odysseus-railway
# открыть http://localhost:8080, логин admin / ChangeMe123!
```
