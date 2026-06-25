#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/common.sh" "$@"
need_root
load_env

if [[ "${ENABLE_SSH_KEY_ONLY}" != "yes" ]]; then
  die "установите ENABLE_SSH_KEY_ONLY=yes только после проверки отдельной root SSH-сессии по ключу"
fi

backup_path /etc/ssh/sshd_config
backup_path /etc/ssh/sshd_config.d

install -d -m 0755 /etc/ssh/sshd_config.d
install -m 0644 "${VDSKA_DIR}/files/60-ssh-key-only.conf" /etc/ssh/sshd_config.d/60-ssh-key-only.conf

sshd -t
systemctl reload ssh

echo "Парольный вход по SSH отключён. Root остаётся доступен по публичному ключу."
