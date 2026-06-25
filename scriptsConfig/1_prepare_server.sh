#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/common.sh" "$@"
need_root
load_env

backup_path /etc/ocserv/ocserv.conf
backup_path /etc/nginx

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  ocserv nginx certbot python3-certbot-nginx fail2ban git ufw gettext-base openssl

install -d -m 0755 "${LANDING_ROOT}"
install -m 0644 "${VDSKA_DIR}/files/landing.index.html" "${LANDING_ROOT}/index.html"

render_template "${VDSKA_DIR}/files/nginx-http.conf.tpl" "${NGINX_SITE_CONF}"
rm -f /etc/nginx/sites-enabled/default
ln -sfn "${NGINX_SITE_CONF}" "/etc/nginx/sites-enabled/$(basename "${NGINX_SITE_CONF}")"

nginx -t
systemctl enable --now nginx
systemctl reload nginx

echo "Пакеты, лендинг и HTTP-конфигурация nginx для ${SITE_DOMAIN} подготовлены."
