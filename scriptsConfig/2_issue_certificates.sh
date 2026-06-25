#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/common.sh" "$@"
need_root
load_env

certbot certonly \
  --webroot \
  -w "${LANDING_ROOT}" \
  -d "${SITE_DOMAIN}" \
  -d "${VPN_DOMAIN}" \
  --non-interactive \
  --agree-tos \
  -m "${CERTBOT_EMAIL}" \
  --keep-until-expiring

echo "Сертификаты Let's Encrypt для ${SITE_DOMAIN} и ${VPN_DOMAIN} выпущены или переиспользованы."
