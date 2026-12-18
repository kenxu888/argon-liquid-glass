#!/bin/sh
# ==============================================================================
# OpenWrt Argon Liquid Glass — Lossless Uninstaller
# Restores original Argon templates, UCI wallpaper setting, and removes assets.
# ==============================================================================

set -eu

ARGON_TPL_DIR="/usr/share/ucode/luci/template/themes/argon"
ARGON_WWW_DIR="/www/luci-static/argon"
STATE_DIR="/etc/argon-liquid-glass"
BACKUP_DIR="${STATE_DIR}/backup"

info() { printf '\033[1;34m[INFO]\033[0m  %s\n' "$*"; }
ok()   { printf '\033[1;32m[OK]\033[0m    %s\n' "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m  %s\n' "$*"; }
err()  { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; }

if [ "$(id -u)" -ne 0 ]; then
	err "Please run as root."
	exit 1
fi

RESTORED=0
if [ -d "${BACKUP_DIR}" ]; then
	for f in head.ut header.ut header_login.ut sysauth.ut; do
		if [ -f "${BACKUP_DIR}/${f}" ] && [ -d "${ARGON_TPL_DIR}" ]; then
			cp -p "${BACKUP_DIR}/${f}" "${ARGON_TPL_DIR}/${f}"
			chmod 644 "${ARGON_TPL_DIR}/${f}"
			info "Restored ${ARGON_TPL_DIR}/${f}"
			RESTORED=$((RESTORED + 1))
		fi
	done

	if [ -f "${BACKUP_DIR}/uci_online_wallpaper" ] && command -v uci >/dev/null 2>&1 && [ -f /etc/config/argon ]; then
		OLD_ONLINE="$(cat "${BACKUP_DIR}/uci_online_wallpaper")"
		if [ -n "${OLD_ONLINE}" ]; then
			uci set argon.@global[0].online_wallpaper="${OLD_ONLINE}"
			uci commit argon
			info "Restored Argon online_wallpaper='${OLD_ONLINE}'"
		fi
	fi
else
	warn "No backup directory found at ${BACKUP_DIR}; removing theme assets only."
fi

for asset in \
	"${ARGON_WWW_DIR}/css/argon-liquid-glass-login.css" \
	"${ARGON_WWW_DIR}/css/argon-liquid-glass-dashboard.css" \
	"${ARGON_WWW_DIR}/img/openwrt-icon.svg" \
	"${ARGON_WWW_DIR}/background/openwrt-gold-4k.jpg"; do
	if [ -f "${asset}" ]; then
		rm -f "${asset}"
		info "Removed ${asset}"
	fi
done

rm -rf "${STATE_DIR}"
rm -rf /tmp/luci-indexcache* /tmp/luci-modulecache/* 2>/dev/null || true

echo ""
ok "OpenWrt Argon Liquid Glass uninstalled (restored ${RESTORED} template(s))."
info "Hard-refresh your browser (Ctrl + F5 / Cmd + Shift + R) to return to stock Argon."
