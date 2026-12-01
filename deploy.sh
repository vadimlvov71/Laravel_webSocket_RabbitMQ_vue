#!/usr/bin/env bash
# Деплой на продакшен-сервер (docker-compose.prod.yml). Запускать из корня проекта:
#   ./deploy.sh            — обновить код из git и перезапустить
#   ./deploy.sh --no-pull  — без git pull (например, при первом запуске)
#   ./deploy.sh --no-build — не собирать фронтенд на сервере: public/build
#                            залит с локальной машины (./deploy-assets.sh)
# Флаги можно сочетать.
set -euo pipefail
cd "$(dirname "$0")"

PULL=1 BUILD=1
for arg in "$@"; do
    case "$arg" in
        --no-pull)  PULL=0 ;;
        --no-build) BUILD=0 ;;
        *) echo "Неизвестный флаг: $arg"; exit 1 ;;
    esac
done

COMPOSE=(docker compose -f docker-compose.prod.yml)

# Пользователь в PHP-контейнере = владелец файлов проекта на сервере, иначе
# composer не создаст vendor/, а Laravel не запишет storage/ (на Oracle у ubuntu UID 1001).
# Переменные окружения для docker compose важнее значений UID/GID из .env.
export UID
GID=$(id -g)
export GID

[[ -f .env ]] || { echo "Нет .env: cp .env.prod.example .env и заполните CHANGE_ME"; exit 1; }
# строки-комментарии (# ...) не проверяем: в шапке шаблона тоже написано CHANGE_ME
if grep -qE '^[^#]*CHANGE_ME' .env; then
    echo "В .env остались CHANGE_ME:"; grep -nE '^[^#]*CHANGE_ME' .env; exit 1
fi

(( PULL )) && git pull --ff-only

echo "==> Образ PHP и зависимости Composer"
"${COMPOSE[@]}" build app
"${COMPOSE[@]}" run --rm --no-deps app composer install --no-interaction --prefer-dist --optimize-autoloader

if ! grep -q '^APP_KEY=base64:' .env; then
    echo "==> APP_KEY"
    "${COMPOSE[@]}" run --rm --no-deps app php artisan key:generate --force
fi

if (( BUILD )); then
    echo "==> Сборка фронтенда (VITE_* из .env вшиваются в бандл)"
    docker run --rm -u "$(id -u):$(id -g)" -e npm_config_cache=/tmp/.npm \
        -v "$PWD":/app -w /app node:22-alpine sh -c "npm ci && npm run build"
else
    [[ -f public/build/manifest.json ]] || { echo "Нет public/build/manifest.json: сначала ./deploy-assets.sh локально"; exit 1; }
    echo "==> Фронтенд не собираем: используется залитый public/build"
fi
# файл dev-сервера Vite: если он есть, Laravel грузит ассеты с localhost:5173
rm -f public/hot

echo "==> Запуск контейнеров"
"${COMPOSE[@]}" up -d --remove-orphans

echo "==> Миграции и кэши"
"${COMPOSE[@]}" exec -T app php artisan migrate --force
[[ -L public/storage ]] || "${COMPOSE[@]}" exec -T app php artisan storage:link
"${COMPOSE[@]}" exec -T app php artisan optimize

echo "==> Ждём Elasticsearch и переиндексируем комментарии"
until "${COMPOSE[@]}" exec -T elasticsearch curl -fs localhost:9200/_cluster/health >/dev/null 2>&1; do sleep 3; done
"${COMPOSE[@]}" exec -T app php artisan comments:reindex

echo "==> Перезапуск воркеров и Reverb (подхватят новый код)"
"${COMPOSE[@]}" restart queue queue-default reverb pulse

"${COMPOSE[@]}" ps
echo "Готово: $(grep '^APP_DOMAIN=' .env | cut -d= -f2)"
