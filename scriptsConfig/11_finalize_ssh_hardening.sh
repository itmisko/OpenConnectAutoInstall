#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${VDSKA_ENV:-${1:-${HERE}/vdska.env}}"

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "Файл окружения не найден: ${ENV_FILE}" >&2
  exit 1
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "Запустите от root." >&2
  exit 1
fi

tmp_file="$(mktemp)"
trap 'rm -f "${tmp_file}"' EXIT

awk '
  BEGIN { updated=0 }
  /^ENABLE_SSH_KEY_ONLY=/ {
    print "ENABLE_SSH_KEY_ONLY=\"yes\""
    updated=1
    next
  }
  { print }
  END {
    if (!updated) {
      print "ENABLE_SSH_KEY_ONLY=\"yes\""
    }
  }
' "${ENV_FILE}" > "${tmp_file}"

cat "${tmp_file}" > "${ENV_FILE}"

exec "${HERE}/8_enable_ssh_key_only.sh" "${ENV_FILE}"
