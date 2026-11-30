#!/usr/bin/env bash
# Собирает фронтенд ЛОКАЛЬНО с прод-значениями и заливает public/build на сервер.
#   ./deploy-assets.sh ubuntu@1.2.3.4 [путь_на_сервере]   (по умолчанию ~/dzencode)
# Затем на сервере: ./deploy.sh --no-build
#
# VITE_* вшиваются в бандл при сборке. Vite в режиме build читает .env.production
# поверх .env, поэтому прод-значения лежат там (файл в .gitignore):
#   VITE_REVERB_APP_KEY=<REVERB_APP_KEY с сервера>
#   VITE_REVERB_HOST=dzencode.duckdns.org
#   VITE_REVERB_PORT=443
#   VITE_REVERB_SCHEME=https
#   VITE_APP_NAME=Comments
set -euo pipefail
cd "$(dirname "$0")"

SERVER="${1:?Использование: ./deploy-assets.sh user@host [путь_на_сервере]}"
REMOTE_DIR="${2:-dzencode}"

[[ -f .env.production ]] || { echo "Нет .env.production с VITE_REVERB_* (см. комментарий в начале скрипта)"; exit 1; }
for key in VITE_REVERB_APP_KEY VITE_REVERB_HOST VITE_REVERB_PORT VITE_REVERB_SCHEME; do
    grep -q "^${key}=" .env.production || { echo "В .env.production нет ${key}"; exit 1; }
done

echo "==> npm run build (режим production)"
npm run build

echo "==> Заливаем public/build -> ${SERVER}:${REMOTE_DIR}/public/build"
rsync -az --delete public/build/ "${SERVER}:${REMOTE_DIR}/public/build/"

echo "Готово. На сервере: cd ${REMOTE_DIR} && ./deploy.sh --no-build"
