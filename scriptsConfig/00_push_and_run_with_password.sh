#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${1:-${HERE}/vdska.env}"
REMOTE_DIR="${REMOTE_DIR:-/root/vdska}"
SSH_USER="${SSH_USER:-root}"

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "Файл окружения не найден: ${ENV_FILE}" >&2
  exit 1
fi

# Подавление предупреждения ShellCheck, так как путь к файлу определяется во время выполнения.
# shellcheck source=/dev/null
source "${ENV_FILE}"
: "${SERVER_IP:?}"

if ! command -v expect >/dev/null 2>&1; then
  echo "Для первого развёртывания по паролю требуется expect." >&2
  exit 1
fi

if [[ -z "${INITIAL_SSH_PASSWORD:-}" ]]; then
  read -r -s -p "Начальный SSH-пароль для ${SSH_USER}@${SERVER_IP}: " INITIAL_SSH_PASSWORD
  echo
fi
export INITIAL_SSH_PASSWORD

run_expect() {
  local timeout_seconds="$1"
  shift
  expect -f - "$timeout_seconds" "$@" <<'EXPECT_EOF'
set timeout [lindex $argv 0]
set password $env(INITIAL_SSH_PASSWORD)
set cmd [lrange $argv 1 end]
spawn {*}$cmd
expect {
  -re "(?i)are you sure you want to continue connecting" {
    send "yes\r"
    exp_continue
  }
  -re "(?i)password:" {
    send "$password\r"
    exp_continue
  }
  eof {
    catch wait result
    exit [lindex $result 3]
  }
  timeout {
    exit 124
  }
}
EXPECT_EOF
}

ssh_base=(ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "${SSH_USER}@${SERVER_IP}")
scp_base=(scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null)

run_expect 30 "${ssh_base[@]}" "rm -rf '${REMOTE_DIR}' && mkdir -p '${REMOTE_DIR}'"
run_expect 120 "${scp_base[@]}" -r "${HERE}/." "${SSH_USER}@${SERVER_IP}:${REMOTE_DIR}/"
run_expect 1800 "${ssh_base[@]}" "cd '${REMOTE_DIR}' && chmod +x ./*.sh scripts/common.sh files/reload-nginx-ocserv.sh files/ocpasswd-ocservice && ./0_deploy_all.sh ./$(basename "${ENV_FILE}")"

cat <<EOF
Удалённое развёртывание завершено.

Следующие шаги с локальной машины:

1. Проверьте вход root по ключу:
   ssh -i <SSH_PRIVATE_KEY_PATH> root@${SERVER_IP} 'echo KEY_LOGIN_OK && hostname'

2. Если вход по ключу работает, завершите усиление доступа по SSH:
   ssh -i <SSH_PRIVATE_KEY_PATH> root@${SERVER_IP} 'cd ${REMOTE_DIR} && ./11_finalize_ssh_hardening.sh ./$(basename "${ENV_FILE}")'
EOF
