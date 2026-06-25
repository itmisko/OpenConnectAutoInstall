#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/common.sh" "$@"
need_root
load_env

install -m 0644 "${VDSKA_DIR}/files/99-ocserv-forward.conf" /etc/sysctl.d/99-ocserv-forward.conf
sysctl -w net.ipv4.ip_forward=1
sysctl --system >/tmp/vdska-sysctl.log

backup_path /etc/default/ufw
if grep -q '^DEFAULT_FORWARD_POLICY=' /etc/default/ufw; then
  sed -i 's/^DEFAULT_FORWARD_POLICY=.*/DEFAULT_FORWARD_POLICY="ACCEPT"/' /etc/default/ufw
else
  printf '%s\n' 'DEFAULT_FORWARD_POLICY="ACCEPT"' >> /etc/default/ufw
fi

backup_path /etc/ufw/before.rules
tmp_before="$(mktemp)"
awk '
  /# vdska nat start/ { skip=1; next }
  /# vdska nat end/ { skip=0; next }
  !skip { print }
' /etc/ufw/before.rules > "${tmp_before}"
{
  printf '%s\n' '# vdska nat start'
  printf '%s\n' '*nat'
  printf '%s\n' ':POSTROUTING ACCEPT [0:0]'
  printf '%s\n' "-A POSTROUTING -s ${VPN_SUBNET_CIDR} -o ${WAN_IFACE} -j MASQUERADE"
  printf '%s\n' 'COMMIT'
  printf '%s\n' '# vdska nat end'
  printf '\n'
  cat "${tmp_before}"
} > /etc/ufw/before.rules
rm -f "${tmp_before}"

ufw allow OpenSSH
ufw allow 80/tcp
ufw allow 443/tcp
ufw allow "${VPN_PORT}/tcp"
ufw --force enable
ufw route allow in on "${VPN_INTERFACE_PREFIX}" out on "${WAN_IFACE}" || true
ufw reload

while [[ "$(iptables-save -t nat | grep -c -- "-A POSTROUTING -s ${VPN_SUBNET_CIDR} -o ${WAN_IFACE} -j MASQUERADE" || true)" -gt 1 ]]; do
  iptables -t nat -D POSTROUTING -s "${VPN_SUBNET_CIDR}" -o "${WAN_IFACE}" -j MASQUERADE
done

echo "IP-форвардинг, NAT и UFW настроены."
