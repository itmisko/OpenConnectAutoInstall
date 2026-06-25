#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${VDSKA_ENV:-${1:-${HERE}/vdska.env}}"

export VDSKA_ENV="${ENV_FILE}"

"${HERE}/1_prepare_server.sh"
"${HERE}/2_issue_certificates.sh"
"${HERE}/3_configure_ocserv.sh"
"${HERE}/4_configure_nginx_https.sh"
"${HERE}/5_configure_network_firewall.sh"
"${HERE}/7_configure_root_ssh_key.sh"
"${HERE}/6_configure_fail2ban.sh"
"${HERE}/9_install_ocservice.sh"
"${HERE}/10_smoke_test.sh"

# Этот шаг намеренно ограничен: он выполняется только при ENABLE_SSH_KEY_ONLY=yes в vdska.env.
if grep -Eq '^ENABLE_SSH_KEY_ONLY="?(yes)"?$' "${ENV_FILE}"; then
  "${HERE}/8_enable_ssh_key_only.sh"
fi

echo "Все автоматические шаги развёртывания завершены."
