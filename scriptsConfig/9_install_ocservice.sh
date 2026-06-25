#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/common.sh" "$@"
need_root
load_env

id -u "${OCSERVICE_USER}" >/dev/null 2>&1 || adduser --disabled-password --gecos '' "${OCSERVICE_USER}"

install -d -m 0700 -o "${OCSERVICE_USER}" -g "${OCSERVICE_USER}" "/home/${OCSERVICE_USER}/.ssh"
printf 'from="%s",no-agent-forwarding,no-port-forwarding,no-X11-forwarding %s\n' \
  "${OCSERVICE_ALLOWED_FROM}" "${ROOT_AUTHORIZED_KEY_PUB}" > "/home/${OCSERVICE_USER}/.ssh/authorized_keys"
chown "${OCSERVICE_USER}:${OCSERVICE_USER}" "/home/${OCSERVICE_USER}/.ssh/authorized_keys"
chmod 600 "/home/${OCSERVICE_USER}/.ssh/authorized_keys"

if [[ -d "${OCSERVICE_SRC_DIR}/.git" ]]; then
  git -C "${OCSERVICE_SRC_DIR}" pull --ff-only
else
  rm -rf "${OCSERVICE_SRC_DIR}"
  git clone "${OCSERVICE_REPO_URL}" "${OCSERVICE_SRC_DIR}"
fi

install -d -m 0755 -o "${OCSERVICE_USER}" -g "${OCSERVICE_USER}" \
  "/home/${OCSERVICE_USER}/bin/ocservice" \
  "/home/${OCSERVICE_USER}/vpn-clients"

install -m 0755 "${OCSERVICE_SRC_DIR}/bin/ocservice" "/home/${OCSERVICE_USER}/bin/ocservice/ocservice"
install -m 0755 "${OCSERVICE_SRC_DIR}/bin/gen-login" "/home/${OCSERVICE_USER}/bin/ocservice/gen-login"
install -m 0755 "${OCSERVICE_SRC_DIR}/bin/user-center" "/home/${OCSERVICE_USER}/bin/ocservice/user-center"
install -m 0755 "${OCSERVICE_SRC_DIR}/bin/ocnames" "/home/${OCSERVICE_USER}/bin/ocservice/ocnames"
install -m 0644 "${OCSERVICE_SRC_DIR}/names" "/home/${OCSERVICE_USER}/bin/ocservice/names"

ln -sfn "/home/${OCSERVICE_USER}/bin/ocservice/ocservice" /usr/local/bin/ocservice

install -d -m 2775 -o root -g "${OCSERVICE_USER}" /etc/ocserv/config-per-user
touch /etc/ocserv/ocpasswd
chgrp "${OCSERVICE_USER}" /etc/ocserv/ocpasswd
chmod 640 /etc/ocserv/ocpasswd

install -m 0755 "${VDSKA_DIR}/files/ocpasswd-ocservice" /usr/local/bin/ocpasswd-ocservice
render_template "${VDSKA_DIR}/files/ocservice.conf.tpl" "/home/${OCSERVICE_USER}/bin/ocservice/ocservice.conf"
render_template "${VDSKA_DIR}/files/ocservice.sudoers.tpl" /etc/sudoers.d/ocservice
chmod 0440 /etc/sudoers.d/ocservice
visudo -c -f /etc/sudoers.d/ocservice

touch "/home/${OCSERVICE_USER}/bin/ocservice/user-history.log" "/home/${OCSERVICE_USER}/bin/ocservice/names_used"
chown -R "${OCSERVICE_USER}:${OCSERVICE_USER}" "/home/${OCSERVICE_USER}/bin" "/home/${OCSERVICE_USER}/vpn-clients"

echo "ocservice установлен для пользователя ${OCSERVICE_USER}; SSH-доступ ограничен ${OCSERVICE_ALLOWED_FROM}."
