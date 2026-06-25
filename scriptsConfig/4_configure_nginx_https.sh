#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/common.sh" "$@"
need_root
load_env

backup_path "${NGINX_SITE_CONF}"

render_template "${VDSKA_DIR}/files/nginx-https.conf.tpl" "${NGINX_SITE_CONF}"

install -d -m 0755 /etc/letsencrypt/renewal-hooks/deploy
install -m 0755 "${VDSKA_DIR}/files/reload-nginx-ocserv.sh" /etc/letsencrypt/renewal-hooks/deploy/reload-nginx-ocserv.sh

nginx -t
systemctl reload nginx

echo "HTTPS-сайт nginx для ${SITE_DOMAIN} и обработчик обновления сертификатов настроены."
