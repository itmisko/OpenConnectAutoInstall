#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/common.sh" "$@"
need_root
load_env

install -d -m 0700 /root/.ssh
printf '%s\n' "${ROOT_AUTHORIZED_KEY_PUB}" >> /root/.ssh/authorized_keys
sort -u /root/.ssh/authorized_keys -o /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys

echo "Публичный ключ root добавлен. Проверьте новый вход по SSH-ключу перед отключением паролей."
