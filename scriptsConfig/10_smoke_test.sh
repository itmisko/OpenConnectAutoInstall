#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/common.sh" "$@"
need_root
load_env

# Проверка локальных сервисов без зависимости от внешнего DNS на самом сервере.
curl -I --max-time 10 --resolve "${SITE_DOMAIN}:80:127.0.0.1" "http://${SITE_DOMAIN}"
curl -Ik --max-time 10 --resolve "${SITE_DOMAIN}:443:127.0.0.1" "https://${SITE_DOMAIN}"
curl -vk --max-time 10 --resolve "${VPN_DOMAIN}:${VPN_PORT}:127.0.0.1" "https://${VPN_DOMAIN}:${VPN_PORT}" 2>&1 | sed -n '1,80p'

ss -lntup | grep -E ":(22|80|443|${VPN_PORT})\\b" || true
systemctl --no-pager -l status nginx ocserv fail2ban
ufw status verbose
iptables -t nat -vnL POSTROUTING
sysctl net.ipv4.ip_forward

echo "Проверочный тест завершён."
