#!/bin/bash

set -e

PATCH_DIR="${PATH1}/patches"

apply_patch_if_needed() {
	local target="$1"
	local marker="$2"
	local patch_file="$3"

	if [[ -f "${target}" ]] && grep -q "${marker}" "${target}"; then
		patch -p1 < "${patch_file}"
	fi
}

apply_patch_if_needed \
	"feeds/luci/applications/luci-app-ddns/root/usr/share/rpcd/ucode/ddns.uc" \
	"??=" \
	"${PATCH_DIR}/ddns-ucode-compat.patch"

apply_patch_if_needed \
	"package/waynesg/luci-app-quickfile-go/luci-app-quickfile-go/htdocs/luci-static/resources/view/quickfile-go.js" \
	"theme: 'dark'" \
	"${PATCH_DIR}/quickfile-go-theme-sync.patch"

apply_patch_if_needed \
	"feeds/packages/utils/dockerd/Makefile" \
	"PKG_NAME:=dockerd" \
	"${PATCH_DIR}/dockerd-openwrt-cross-compile.patch"

# Slim down the OpenClash sysupgrade keep.d list so the backup fits the 64MB boot
# partition. The stock uci-defaults writes a single "/etc/openclash/" entry, which
# pulls ~136MB (bundled core/Model.bin/GeoIP/GeoSite) into sysupgrade backups; the
# oversized backup cannot be copied to /boot and /etc/shadow is lost on restore,
# clearing the root password. Keep only user-state dirs; binaries ship in the image.
OC_UCI_DEFAULT="feeds/luci/applications/luci-app-openclash/root/etc/uci-defaults/luci-openclash"
if [[ -f "${OC_UCI_DEFAULT}" ]] && grep -q '^/etc/openclash/$' "${OC_UCI_DEFAULT}"; then
	python3 - "${OC_UCI_DEFAULT}" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = 'cat > "/lib/upgrade/keep.d/luci-app-openclash" <<-EOF\n/etc/openclash/\nEOF'
new = ('cat > "/lib/upgrade/keep.d/luci-app-openclash" <<-EOF\n'
       '/etc/openclash/config/\n'
       '/etc/openclash/proxy_provider/\n'
       '/etc/openclash/rule_provider/\n'
       '/etc/openclash/history/\n'
       '/etc/openclash/custom/\n'
       '/etc/openclash/overwrite/\n'
       '/etc/openclash/cache.db\n'
       'EOF')
if old in s:
    open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
    print("openclash keep.d slimmed")
else:
    print("openclash keep.d pattern not found; skipped")
PY
fi
