#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${1:-${HERE}/vdska.env}"
shift || true

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "Файл окружения не найден: ${ENV_FILE}" >&2
  exit 1
fi

# Подавление предупреждения ShellCheck, так как путь к файлу определяется во время выполнения.
# shellcheck source=/dev/null
source "${ENV_FILE}"
: "${SERVER_IP:?}"

if [[ "$#" -eq 0 ]]; then
  echo "Использование: $0 <env-file> <remote-command>" >&2
  exit 1
fi

if [[ -z "${INITIAL_SSH_PASSWORD:-}" ]]; then
  read -r -s -p "Начальный SSH-пароль для root@${SERVER_IP}: " INITIAL_SSH_PASSWORD
  echo
fi
export INITIAL_SSH_PASSWORD

expect -f - 1800 ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "root@${SERVER_IP}" "$*" <<'EXPECT_EOF'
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
