#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/common.sh" "$@"
need_root
load_env

backup_path /etc/ocserv/ocserv.conf

install -d -m 0755 /etc/ocserv
install -d -m 2775 -o root -g root /etc/ocserv/config-per-user
touch /etc/ocserv/ocpasswd
chmod 600 /etc/ocserv/ocpasswd

render_template "${VDSKA_DIR}/files/ocserv.conf.tpl" /etc/ocserv/ocserv.conf

systemctl enable --now ocserv
systemctl restart ocserv

if [[ "${CREATE_TEST_USERS}" == "yes" ]]; then
  pw1="$(openssl rand -base64 18 | tr -d '\n')"
  pw2="$(openssl rand -base64 18 | tr -d '\n')"
  printf '%s\n%s\n' "${pw1}" "${pw1}" | ocpasswd -c /etc/ocserv/ocpasswd "${TEST_USER_1}"
  printf '%s\n%s\n' "${pw2}" "${pw2}" | ocpasswd -c /etc/ocserv/ocpasswd "${TEST_USER_2}"
  umask 077
  {
    printf '%s:%s\n' "${TEST_USER_1}" "${pw1}"
    printf '%s:%s\n' "${TEST_USER_2}" "${pw2}"
  } > "${TEST_USER_PASSWORDS_FILE}"
  echo "Тестовые VPN-пользователи созданы, пароли сохранены в ${TEST_USER_PASSWORDS_FILE}."
fi

echo "ocserv настроен на ${VPN_DOMAIN}:${VPN_PORT}."
