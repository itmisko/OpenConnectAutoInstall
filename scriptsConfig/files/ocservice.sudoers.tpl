${OCSERVICE_USER} ALL=(ALL) NOPASSWD: /usr/bin/occtl
${OCSERVICE_USER} ALL=(ALL) NOPASSWD: /usr/bin/ocpasswd
${OCSERVICE_USER} ALL=(ALL) NOPASSWD: /usr/bin/journalctl
${OCSERVICE_USER} ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart ocserv
${OCSERVICE_USER} ALL=(ALL) NOPASSWD: /usr/bin/systemctl reload ocserv
${OCSERVICE_USER} ALL=(ALL) NOPASSWD: /bin/systemctl restart ocserv
${OCSERVICE_USER} ALL=(ALL) NOPASSWD: /bin/systemctl reload ocserv
