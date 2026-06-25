#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/common.sh" "$@"
need_root
load_env

backup_path /etc/fail2ban/jail.local
render_template "${VDSKA_DIR}/files/fail2ban-jail.local.tpl" /etc/fail2ban/jail.local

systemctl enable --now fail2ban
systemctl restart fail2ban
sleep 2
if ! fail2ban-client ping; then
  systemctl --no-pager -l status fail2ban || true
  journalctl -u fail2ban -n 80 --no-pager || true
  exit 1
fi

echo "fail2ban для sshd настроен."
