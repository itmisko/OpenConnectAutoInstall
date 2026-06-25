#!/bin/sh
set -eu
systemctl reload nginx
systemctl restart ocserv
