#!/bin/sh
# ==============================================================================
# OpenWrt Argon Liquid Glass — Universal Installer (Argon 2.x & 3.x)
# Supports: OpenWrt 23.05 / 24.10 / 25.12+, ImmortalWrt, iStoreOS (ucode LuCI)
# License:  Apache-2.0
# ==============================================================================

set -eu

REPO="${REPO:-kenxu888/argon-liquid-glass}"
BRANCH="${BRANCH:-main}"
MIRROR="${MIRROR:-}"
RAW_BASE="${RAW_BASE:-${MIRROR}https://raw.githubusercontent.com/${REPO}/${BRANCH}}"

ARGON_TPL_DIR="/usr/share/ucode/luci/template/themes/argon"
ARGON_WWW_DIR="/www/luci-static/argon"
STATE_DIR="/etc/argon-liquid-glass"
BACKUP_DIR="${STATE_DIR}/backup"
VER_TAG="$(date +%Y%m%d%H%M%S 2>/dev/null || echo 1)"

INSTALL_WALLPAPER=1
KEEP_ONLINE_BG=0
CUSTOM_BRAND=""
TMP_DIR=""

usage() {
	cat <<'EOF'
OpenWrt Argon Liquid Glass Installer

Usage:
  sh install.sh [options]

Options:
  --no-wallpaper    Do not install the bundled 4K OpenWrt black-gold wallpaper
  --keep-online-bg  Keep existing Argon online wallpaper setting (e.g. Bing)
  --brand "TEXT"    Use a custom brand title instead of router hostname (default: system hostname)
  -h, --help        Show this help message

Environment variables (for remote one-line install):
  REPO    GitHub repository (owner/name)
  BRANCH  Git branch or tag (default: main)
  MIRROR  Optional URL prefix mirror (e.g. https://gh-proxy.com/)
EOF
}

while [ $# -gt 0 ]; do
	case "$1" in
		--no-wallpaper) INSTALL_WALLPAPER=0 ;;
		--keep-online-bg) KEEP_ONLINE_BG=1 ;;
		--brand)
			shift
			[ $# -gt 0 ] || { echo "[ERROR] --brand requires a value" >&2; exit 1; }
			CUSTOM_BRAND="$1"
			;;
		-h|--help)
			usage
			exit 0
			;;
		*)
			echo "[ERROR] Unknown option: $1" >&2
			usage >&2
			exit 1
			;;
	esac
	shift
done

info()  { printf '\033[1;34m[INFO]\033[0m  %s\n' "$*"; }
ok()    { printf '\033[1;32m[OK]\033[0m    %s\n' "$*"; }
warn()  { printf '\033[1;33m[WARN]\033[0m  %s\n' "$*"; }
err()   { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; }

cleanup() {
	[ -n "${TMP_DIR}" ] && [ -d "${TMP_DIR}" ] && rm -rf "${TMP_DIR}" || true
}
trap cleanup EXIT

# 1. Verify root & Argon presence
if [ "$(id -u)" -ne 0 ]; then
	err "Please run as root."
	exit 1
fi

if [ ! -d "${ARGON_TPL_DIR}" ] || [ ! -d "${ARGON_WWW_DIR}" ]; then
	if [ -d "/usr/lib/lua/luci/view/themes/argon" ]; then
		err "Detected legacy Lua-based Argon (OpenWrt 22.03 or older). This package targets ucode-based LuCI Argon (OpenWrt 23.05 / 24.10 / 25.12+ / ImmortalWrt / iStoreOS)."
	else
		err "luci-theme-argon is not installed (${ARGON_TPL_DIR} not found)."
		err "Install luci-theme-argon first, then re-run this script."
	fi
	exit 1
fi

# 2. Detect Argon major generation (3.x vs 2.x)
ARGON_SERIES=""
if [ -f "${ARGON_TPL_DIR}/head.ut" ]; then
	ARGON_SERIES="argon-3.x"
elif [ -f "${ARGON_TPL_DIR}/header.ut" ] && [ -f "${ARGON_TPL_DIR}/header_login.ut" ]; then
	ARGON_SERIES="argon-2.x"
else
	err "Unrecognized Argon template layout in ${ARGON_TPL_DIR}."
	exit 1
fi
info "Detected luci-theme-argon layout: ${ARGON_SERIES}"

# 3. Determine source root (local clone vs remote fetch)
SCRIPT_DIR=""
if [ -n "${0:-}" ] && [ -f "$0" ]; then
	SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
fi

if [ -n "${SCRIPT_DIR}" ] && [ -f "${SCRIPT_DIR}/themes/${ARGON_SERIES}/argon-liquid-glass-dashboard.css" ]; then
	SRC_DIR="${SCRIPT_DIR}"
	info "Installing from local directory: ${SRC_DIR}"
else
	TMP_DIR="$(mktemp -d /tmp/argon-liquid-glass.XXXXXX)"
	SRC_DIR="${TMP_DIR}"
	mkdir -p "${SRC_DIR}/themes/${ARGON_SERIES}" "${SRC_DIR}/assets"
	info "Fetching assets from ${RAW_BASE} ..."

	fetch_file() {
		rel="$1"
		dst="${SRC_DIR}/${rel}"
		url="${RAW_BASE}/${rel}"
		if command -v curl >/dev/null 2>&1; then
			curl -fsSL --connect-timeout 15 --max-time 60 -o "${dst}" "${url}"
		elif command -v wget >/dev/null 2>&1; then
			wget -q -T 30 -O "${dst}" "${url}"
		else
			err "Neither curl nor wget is available."
			exit 1
		fi
	}

	fetch_file "themes/${ARGON_SERIES}/argon-liquid-glass-login.css"
	fetch_file "themes/${ARGON_SERIES}/argon-liquid-glass-dashboard.css"
	fetch_file "assets/openwrt-icon.svg"
	if [ "${INSTALL_WALLPAPER}" -eq 1 ]; then
		fetch_file "assets/openwrt-gold-4k.jpg"
	fi
fi

# 4. Safe backup of untouched upstream templates
mkdir -p "${BACKUP_DIR}"
backup_tpl() {
	fname="$1"
	live="${ARGON_TPL_DIR}/${fname}"
	bak="${BACKUP_DIR}/${fname}"
	[ -f "${live}" ] || return 0
	# Refresh backup only on first install, or if upstream opkg/apk replaced the file cleanly
	if [ ! -f "${bak}" ] || ! grep -q "argon-liquid-glass" "${live}" 2>/dev/null; then
		cp -p "${live}" "${bak}"
		info "Backed up original ${fname} -> ${bak}"
	fi
}

rollback_all() {
	warn "Rolling back templates from ${BACKUP_DIR} ..."
	for f in head.ut header.ut header_login.ut sysauth.ut; do
		if [ -f "${BACKUP_DIR}/${f}" ]; then
			cp -p "${BACKUP_DIR}/${f}" "${ARGON_TPL_DIR}/${f}"
		fi
	done
	rm -rf /tmp/luci-indexcache* /tmp/luci-modulecache/* 2>/dev/null || true
}

# 5. Copy static assets
mkdir -p "${ARGON_WWW_DIR}/css" "${ARGON_WWW_DIR}/img" "${ARGON_WWW_DIR}/background"
cp "${SRC_DIR}/themes/${ARGON_SERIES}/argon-liquid-glass-login.css" "${ARGON_WWW_DIR}/css/argon-liquid-glass-login.css"
cp "${SRC_DIR}/themes/${ARGON_SERIES}/argon-liquid-glass-dashboard.css" "${ARGON_WWW_DIR}/css/argon-liquid-glass-dashboard.css"
cp "${SRC_DIR}/assets/openwrt-icon.svg" "${ARGON_WWW_DIR}/img/openwrt-icon.svg"
chmod 644 \
	"${ARGON_WWW_DIR}/css/argon-liquid-glass-login.css" \
	"${ARGON_WWW_DIR}/css/argon-liquid-glass-dashboard.css" \
	"${ARGON_WWW_DIR}/img/openwrt-icon.svg"

if [ "${INSTALL_WALLPAPER}" -eq 1 ] && [ -f "${SRC_DIR}/assets/openwrt-gold-4k.jpg" ]; then
	cp "${SRC_DIR}/assets/openwrt-gold-4k.jpg" "${ARGON_WWW_DIR}/background/openwrt-gold-4k.jpg"
	chmod 644 "${ARGON_WWW_DIR}/background/openwrt-gold-4k.jpg"
	ok "Installed 4K OpenWrt black-gold wallpaper"

	if [ "${KEEP_ONLINE_BG}" -eq 0 ] && command -v uci >/dev/null 2>&1 && [ -f /etc/config/argon ]; then
		CUR_ONLINE="$(uci -q get argon.@global[0].online_wallpaper 2>/dev/null || true)"
		if [ -n "${CUR_ONLINE}" ] && [ "${CUR_ONLINE}" != "none" ]; then
			if [ ! -f "${BACKUP_DIR}/uci_online_wallpaper" ]; then
				printf '%s\n' "${CUR_ONLINE}" > "${BACKUP_DIR}/uci_online_wallpaper"
			fi
			uci set argon.@global[0].online_wallpaper='none'
			uci commit argon
			info "Switched Argon online_wallpaper from '${CUR_ONLINE}' to 'none' (saved for uninstall)"
		fi
	fi
fi

# 6. Escape optional custom brand text safely for HTML
BRAND_EXPR="{{ hostname }}"
if [ -n "${CUSTOM_BRAND}" ]; then
	ESC_BRAND="$(printf '%s' "${CUSTOM_BRAND}" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g')"
	BRAND_EXPR="${ESC_BRAND}"
fi

# 7. Surgical template patching (always starts from clean upstream backup)
PATCHED_FILES=""

if [ "${ARGON_SERIES}" = "argon-3.x" ]; then
	backup_tpl "head.ut"
	backup_tpl "sysauth.ut"

	# Patch head.ut: inject login/dashboard Liquid Glass CSS right after cascade.css
	awk -v ver="${VER_TAG}" '
		{
			print
			if (!done && $0 ~ /<link[^>]*css\/cascade\.css/) {
				print "\t<!-- argon-liquid-glass:start -->"
				print "\t{% if (is_login): %}"
				print "\t<link rel=\"stylesheet\" href=\"{{ media }}/css/argon-liquid-glass-login.css?v=" ver "\">"
				print "\t{% endif %}"
				print "\t{% if (!is_login): %}"
				print "\t<link rel=\"stylesheet\" href=\"{{ media }}/css/argon-liquid-glass-dashboard.css?v=" ver "\">"
				print "\t{% endif %}"
				print "\t<!-- argon-liquid-glass:end -->"
				done = 1
			}
		}
		END { if (!done) exit 42 }
	' "${BACKUP_DIR}/head.ut" > "${ARGON_TPL_DIR}/head.ut.new"
	mv "${ARGON_TPL_DIR}/head.ut.new" "${ARGON_TPL_DIR}/head.ut"
	chmod 644 "${ARGON_TPL_DIR}/head.ut"
	PATCHED_FILES="${PATCHED_FILES} head.ut"

	# Patch sysauth.ut: point default icon to openwrt-icon.svg (keep custom branding.logo priority)
	if [ -f "${BACKUP_DIR}/sysauth.ut" ]; then
		awk -v ver="${VER_TAG}" -v brand="${BRAND_EXPR}" '
			BEGIN { patched = 0 }
			{
				line = $0
				if (index(line, "/img/argon.svg") > 0 && index(line, "data-fallback") == 0) {
					sub(/\/img\/argon\.svg/, "/img/openwrt-icon.svg?v=" ver, line)
					patched = 1
				}
				if (brand != "{{ hostname }}" && index(line, "<span class=\"brand-text\">") > 0) {
					sub(/<span class="brand-text">[^<]*<\/span>/, "<span class=\"brand-text\">" brand "</span>", line)
				}
				print line
			}
			END {
				if (patched == 0) {
					print "<!-- argon-liquid-glass:sysauth -->"
				} else {
					print "<!-- argon-liquid-glass:sysauth -->"
				}
			}
		' "${BACKUP_DIR}/sysauth.ut" > "${ARGON_TPL_DIR}/sysauth.ut.new"
		mv "${ARGON_TPL_DIR}/sysauth.ut.new" "${ARGON_TPL_DIR}/sysauth.ut"
		chmod 644 "${ARGON_TPL_DIR}/sysauth.ut"
		PATCHED_FILES="${PATCHED_FILES} sysauth.ut"
	fi

else
	# Argon 2.x (2.4.x / 2.3.x ucode)
	backup_tpl "header_login.ut"
	backup_tpl "header.ut"
	backup_tpl "sysauth.ut"

	# Patch header_login.ut: inject login Liquid Glass CSS before </head>
	awk -v ver="${VER_TAG}" '
		/<\/head>/ && !done {
			print "\t<!-- argon-liquid-glass:start -->"
			print "\t<link rel=\"stylesheet\" href=\"{{ media }}/css/argon-liquid-glass-login.css?v=" ver "\">"
			print "\t<!-- argon-liquid-glass:end -->"
			done = 1
		}
		{ print }
		END { if (!done) exit 42 }
	' "${BACKUP_DIR}/header_login.ut" > "${ARGON_TPL_DIR}/header_login.ut.new"
	mv "${ARGON_TPL_DIR}/header_login.ut.new" "${ARGON_TPL_DIR}/header_login.ut"
	chmod 644 "${ARGON_TPL_DIR}/header_login.ut"
	PATCHED_FILES="${PATCHED_FILES} header_login.ut"

	# Patch header.ut: inject mode init script, dashboard CSS, and light/dark/auto toggle orb
	awk -v ver="${VER_TAG}" -v brand="${BRAND_EXPR}" '
		{
			line = $0
			if (!html_done && line ~ /<html[[:space:]]/) {
				if (index(line, "data-glass-mode") == 0) {
					sub(/>/, " data-glass-mode=\"{{ mode || '\''normal'\'' }}\">", line)
				}
				html_done = 1
			}
			if (brand != "{{ hostname }}" && index(line, "class=\"brand\"") > 0) {
				gsub(/\{\{[[:space:]]*hostname[[:space:]]*\}\}/, brand, line)
			}
			if (!css_done && line ~ /<link[^>]*css\/cascade\.css/) {
				print "\t<!-- argon-liquid-glass:mode-init -->"
				print "\t<script>(function(){try{var m=localStorage.getItem(\"argon-glass-mode\");if(m===\"light\"||m===\"dark\"||m===\"normal\"){document.documentElement.setAttribute(\"data-glass-mode\",m);}}catch(e){}})();</script>"
				print line
				css_done = 1
				next
			}
			if (!dash_done && line ~ /<\/head>/) {
				print "\t<!-- argon-liquid-glass:start -->"
				print "\t<link rel=\"stylesheet\" href=\"{{ media }}/css/argon-liquid-glass-dashboard.css?v=" ver "\">"
				print "\t<!-- argon-liquid-glass:end -->"
				print line
				dash_done = 1
				next
			}
			print line
			if (!btn_done && line ~ /id="indicators"/) {
				print "\t\t\t\t\t\t<!-- argon-liquid-glass:toggle -->"
				print "\t\t\t\t\t\t<button type=\"button\" id=\"glass-mode-btn\" title=\"Light / Dark / Auto\" aria-label=\"Toggle Theme Mode\">&#9680;</button>"
				btn_done = 1
			}
			if (!js_done && line ~ /<\/header>/) {
				print "\t\t\t<script>(function(){var b=document.getElementById(\"glass-mode-btn\");if(!b)return;var icons={normal:\"\\u25d0\",light:\"\\u2600\",dark:\"\\u263e\"};var tips={normal:\"Auto (System) - click for Light\",light:\"Light Crystal Glass - click for Dark\",dark:\"Dark Obsidian Gold - click for Auto\"};function cur(){return document.documentElement.getAttribute(\"data-glass-mode\")||\"normal\";}function sync(){var m=cur();b.textContent=icons[m]||icons.normal;b.title=tips[m]||tips.normal;}b.addEventListener(\"click\",function(){var o=[\"normal\",\"light\",\"dark\"];var n=o[(o.indexOf(cur())+1)%3];document.documentElement.setAttribute(\"data-glass-mode\",n);try{localStorage.setItem(\"argon-glass-mode\",n);}catch(e){}sync();});sync();})();</script>"
				js_done = 1
			}
		}
		END { if (!dash_done) exit 42 }
	' "${BACKUP_DIR}/header.ut" > "${ARGON_TPL_DIR}/header.ut.new"
	mv "${ARGON_TPL_DIR}/header.ut.new" "${ARGON_TPL_DIR}/header.ut"
	chmod 644 "${ARGON_TPL_DIR}/header.ut"
	PATCHED_FILES="${PATCHED_FILES} header.ut"

	# Patch sysauth.ut: insert OpenWrt Liquid Glass icon + brand text
	awk -v ver="${VER_TAG}" -v brand="${BRAND_EXPR}" '
		BEGIN { in_brand = 0; replaced = 0 }
		{
			if (!replaced && $0 ~ /<a[[:space:]]+class="brand"/) {
				in_brand = 1
				print "\t\t\t<!-- argon-liquid-glass:start -->"
				print "\t\t\t<a class=\"brand\" href=\"/\"><img src=\"{{ media }}/img/openwrt-icon.svg?v=" ver "\" class=\"icon\" alt=\"\"><span class=\"brand-text\">" brand "</span></a>"
				print "\t\t\t<!-- argon-liquid-glass:end -->"
				replaced = 1
				if ($0 ~ /<\/a>/) {
					in_brand = 0
				}
				next
			}
			if (in_brand) {
				if ($0 ~ /<\/a>/) {
					in_brand = 0
				}
				next
			}
			print
		}
		END { if (!replaced) exit 42 }
	' "${BACKUP_DIR}/sysauth.ut" > "${ARGON_TPL_DIR}/sysauth.ut.new"
	mv "${ARGON_TPL_DIR}/sysauth.ut.new" "${ARGON_TPL_DIR}/sysauth.ut"
	chmod 644 "${ARGON_TPL_DIR}/sysauth.ut"
	PATCHED_FILES="${PATCHED_FILES} sysauth.ut"
fi

# 8. Compile-check every modified ucode template; auto-rollback on any error
if command -v ucode >/dev/null 2>&1; then
	for f in ${PATCHED_FILES}; do
		if ! ucode -T -c "${ARGON_TPL_DIR}/${f}" >/dev/null 2>&1; then
			err "ucode syntax check failed on ${f}!"
			rollback_all
			exit 1
		fi
	done
	ok "All modified templates passed ucode -T -c syntax verification"
fi

# 9. Record installed metadata & clear LuCI cache
printf 'SERIES=%s\nVERSION=%s\nWALLPAPER=%s\n' "${ARGON_SERIES}" "${VER_TAG}" "${INSTALL_WALLPAPER}" > "${STATE_DIR}/installed.env"
rm -rf /tmp/luci-indexcache* /tmp/luci-modulecache/* 2>/dev/null || true

echo ""
ok "OpenWrt Argon Liquid Glass installed successfully (${ARGON_SERIES})!"
info "Hard-refresh your browser (Ctrl + F5 / Cmd + Shift + R) to see the new Liquid Glass UI."
info "To restore the original Argon theme at any time, run: sh uninstall.sh"
