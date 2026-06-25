#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VDSKA_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENV_FILE="${VDSKA_ENV:-${1:-${VDSKA_DIR}/vdska.env}}"

die() {
  echo "ОШИБКА: $*" >&2
  exit 1
}

need_root() {
  [[ "${EUID}" -eq 0 ]] || die "запустите от root"
}

load_env() {
  [[ -f "${ENV_FILE}" ]] || die "файл окружения не найден: ${ENV_FILE}. Скопируйте ${VDSKA_DIR}/vdska.env.example в ${VDSKA_DIR}/vdska.env"
  # Подавление предупреждения ShellCheck, так как путь к файлу определяется во время выполнения.
  # shellcheck source=/dev/null
  source "${ENV_FILE}"

  : "${SITE_DOMAIN:?}"
  : "${VPN_DOMAIN:?}"
  : "${CERTBOT_EMAIL:?}"
  : "${WAN_IFACE:?}"
  : "${VPN_PORT:?}"
  : "${VPN_SUBNET_CIDR:?}"
  : "${VPN_NETWORK:?}"
  : "${VPN_NETMASK:?}"
  : "${ROOT_AUTHORIZED_KEY_PUB:?}"

  LANDING_ROOT="${LANDING_ROOT:-/var/www/${SITE_DOMAIN}}"
  NGINX_SITE_CONF="${NGINX_SITE_CONF:-/etc/nginx/sites-available/${SITE_DOMAIN}.conf}"
  VPN_INTERFACE_PREFIX="${VPN_INTERFACE_PREFIX:-vpns}"
  ENABLE_SSH_KEY_ONLY="${ENABLE_SSH_KEY_ONLY:-no}"
  CREATE_TEST_USERS="${CREATE_TEST_USERS:-yes}"
  TEST_USER_1="${TEST_USER_1:-vpn-user-1}"
  TEST_USER_2="${TEST_USER_2:-vpn-user-2}"
  TEST_USER_PASSWORDS_FILE="${TEST_USER_PASSWORDS_FILE:-/root/ocserv-test-users.txt}"
  OCSERVICE_USER="${OCSERVICE_USER:-ocservice}"
  OCSERVICE_ALLOWED_FROM="${OCSERVICE_ALLOWED_FROM:-${VPN_SUBNET_CIDR}}"
  OCSERVICE_REPO_URL="${OCSERVICE_REPO_URL:-https://github.com/Ilyntiy/ocservice}"
  OCSERVICE_SRC_DIR="${OCSERVICE_SRC_DIR:-/opt/ocservice-src}"

  export SITE_DOMAIN VPN_DOMAIN CERTBOT_EMAIL WAN_IFACE VPN_PORT VPN_SUBNET_CIDR VPN_NETWORK VPN_NETMASK
  export LANDING_ROOT NGINX_SITE_CONF VPN_INTERFACE_PREFIX OCSERVICE_USER OCSERVICE_ALLOWED_FROM
}

backup_path() {
  local source_path="$1"
  local backup_dir="/root/backups/$(date +%F-%H%M%S)-vdska"
  [[ -e "${source_path}" ]] || return 0
  mkdir -p "${backup_dir}"
  if [[ -d "${source_path}" ]]; then
    tar -C "$(dirname "${source_path}")" -czf "${backup_dir}/$(basename "${source_path}").tgz" "$(basename "${source_path}")"
  else
    cp -a "${source_path}" "${backup_dir}/"
  fi
}

render_template() {
  local source="$1"
  local target="$2"
  install -d -m 0755 "$(dirname "${target}")"
  envsubst '${SITE_DOMAIN} ${VPN_DOMAIN} ${CERTBOT_EMAIL} ${WAN_IFACE} ${VPN_PORT} ${VPN_SUBNET_CIDR} ${VPN_NETWORK} ${VPN_NETMASK} ${LANDING_ROOT} ${NGINX_SITE_CONF} ${VPN_INTERFACE_PREFIX} ${OCSERVICE_USER} ${OCSERVICE_ALLOWED_FROM}' < "${source}" > "${target}"
}
