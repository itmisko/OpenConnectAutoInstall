auth = "plain[passwd=/etc/ocserv/ocpasswd]"
config-per-user = /etc/ocserv/config-per-user

tcp-port = ${VPN_PORT}
udp-port = 0

run-as-user = nobody
run-as-group = daemon
socket-file = /run/ocserv.socket
use-occtl = true

server-cert = /etc/letsencrypt/live/${SITE_DOMAIN}/fullchain.pem
server-key = /etc/letsencrypt/live/${SITE_DOMAIN}/privkey.pem
ca-cert = /etc/letsencrypt/live/${SITE_DOMAIN}/chain.pem

isolate-workers = true
max-clients = 128
max-same-clients = 2
keepalive = 300
dpd = 60
mobile-dpd = 300
try-mtu-discovery = false

auth-timeout = 240
idle-timeout = 1200
mobile-idle-timeout = 1800
cookie-timeout = 300

default-domain = ${VPN_DOMAIN}
ipv4-network = ${VPN_NETWORK}
ipv4-netmask = ${VPN_NETMASK}
tunnel-all-dns = true
dns = 1.1.1.1
dns = 8.8.8.8
route = default

device = ${VPN_INTERFACE_PREFIX}
predictable-ips = true
