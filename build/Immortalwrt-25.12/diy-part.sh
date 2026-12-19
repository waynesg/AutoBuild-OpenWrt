#!/bin/bash


# Copyright (c) 2019-2020 P3TERX <https://p3terx.com>
# DIY扩展二合一了，在此处可以增加插件
# 自行拉取插件之前请SSH连接进入固件配置里面确认过没有你要的插件再单独拉取你需要的插件
# 不要一下就拉取别人一个插件包N多插件的，多了没用，增加编译错误，自己需要的才好
# 修改IP项的EOF于EOF之间请不要插入其他扩展代码，可以删除或注释里面原本的代码

TIME() {
[[ -z "$1" ]] && {
	echo -ne " "
} || {
     case $1 in
	r) export Color="\e[31;1m";;
	g) export Color="\e[32;1m";;
	b) export Color="\e[34;1m";;
	y) export Color="\e[33;1m";;
	z) export Color="\e[35;1m";;
	l) export Color="\e[36;1m";;
      esac
	[[ $# -lt 2 ]] && echo -e "\e[36m\e[0m ${1}" || {
		echo -e "\e[36m\e[0m ${Color}${2}\e[0m"
	 }
      }
}
echo 
TIME y "自定义固件版本名字"
# curl -o default-settings https://raw.githubusercontent.com/waynesg/scripts/main/others/default-settings
# cp -f default-settings package/emortal/default-settings/files/99-default-settings

sed -i "/^\. \/etc\/openwrt_release/a\\
sed -i '/DISTRIB_REVISION/d' /etc/openwrt_release\n\
echo \"DISTRIB_REVISION='v\$(date +'%Y.%m.%d')'\" >> /etc/openwrt_release\n\
sed -i '/DISTRIB_RELEASE/d' /etc/openwrt_release\n\
echo \"DISTRIB_RELEASE='v\$(date +'%Y.%m.%d')'\" >> /etc/openwrt_release\n\
 sed -i '/DISTRIB_DESCRIPTION/d' /etc/openwrt_release\n\
 echo \"DISTRIB_DESCRIPTION='AutoBuild Firmware Compiled By @waynesg Build \$(TZ=UTC-8 date \"+%Y.%m.%d\") @ OpenWrt '\" >> /etc/openwrt_release
" package/emortal/default-settings/files/99-default-settings

 curl -fsSL "https://raw.githubusercontent.com/waynesg/scripts/refs/heads/main/others/01_sysinfo" -o "target/linux/x86/base-files/lib/preinit/01_sysinfo"


echo 
TIME y "调整网络诊断地址到www.baidu.com"
sed -i "/exit 0/d" package/emortal/default-settings/files/99-default-settings
cat <<EOF >>package/emortal/default-settings/files/99-default-settings
uci set luci.diag.ping=www.baidu.com
uci set luci.diag.route=www.baidu.com
uci set luci.diag.dns=www.baidu.com
uci commit luci
exit 0
EOF

echo 
TIME y "ttyd自动登录"
sed -i "s?/bin/login?/usr/libexec/login.sh?g" feeds/packages/utils/ttyd/files/ttyd.config

echo
TIME y "修改最大连接数修改为65535"
sed -i '/customized in this file/a net.netfilter.nf_conntrack_max=65535' package/base-files/files/etc/sysctl.conf

echo
TIME y "删除 apk 包管理器登录提示"
if [[ -d package/base-files/files/etc/profile.d ]]; then
	rm -f package/base-files/files/etc/profile.d/apk-cheatsheet.sh
	grep -rl 'OpenWrt recently switched to the "apk" package manager' package/base-files/files/etc/profile.d 2>/dev/null | while IFS= read -r file; do
		rm -f "$file"
	done
fi

echo
TIME y "适配 OpenVPN 服务端"
OPENVPN_SERVER_DIR="feeds/luci/applications/luci-app-openvpn-server"
if [[ -d "${OPENVPN_SERVER_DIR}" ]]; then
	rm -f "${OPENVPN_SERVER_DIR}/root/etc/config/openvpn"
	install -m 0755 "${PATH1}/resources/openvpn-server-defaults.sh" "${OPENVPN_SERVER_DIR}/root/etc/uci-defaults/99-openvpn-server-config"
	[ -f "${OPENVPN_SERVER_DIR}/root/etc/uci-defaults/openvpn" ] && sed -i "s/set network\\.vpn0\\.ifname='tun0'/set network.vpn0.device='tun0'/g" "${OPENVPN_SERVER_DIR}/root/etc/uci-defaults/openvpn"
fi

echo
TIME y "适配 Subconverter 服务"
SUBCONVERTER_LUCI_DIR="package/waynesg/luci-app-subconverter/luci-app-subconverter"
if [[ -d "${SUBCONVERTER_LUCI_DIR}" ]]; then
	rm -f "${SUBCONVERTER_LUCI_DIR}/root/etc/init.d/subconverter"
	install -m 0755 "${PATH1}/resources/subconverter.init" "feeds/packages/net/subconverter/files/subconverter.init"
fi

echo
TIME y "更换golang版本"
rm -rf feeds/packages/lang/golang
git clone https://github.com/sbwml/packages_lang_golang -b 27.x feeds/packages/lang/golang

#tn-netports调整
#sed -i '/var title = E.*netports-title/,/);/c\var title = E('"'"'div'"'"', { class: '"'"'netports-title'"'"' }, [\n\t\t\t\tE('"'"'div'"'"', { class: '"'"'netports-buttons'"'"' }, buttons),\n\t\t\t\tE('"'"'div'"'"', { class: '"'"'netports-version'"'"' })\n\t\t\t]);' package/waynesg/luci-app-tn-netports/htdocs/luci-static/resources/netports.js


# LuCI 概览页调整：ports 放到 system 下面、network 上面；同时把 network 提前到 memory 上面
INC_LUCI_STATUS="feeds/luci/modules/luci-mod-status/htdocs/luci-static/resources/view/status/include"
# Port status: after 10_system.js, before 18_network.js
[ -f "$INC_LUCI_STATUS/29_ports.js" ] && mv -f "$INC_LUCI_STATUS/29_ports.js" "$INC_LUCI_STATUS/17_ports.js" || true
# Move Network section above Memory
[ -f "$INC_LUCI_STATUS/30_network.js" ] && mv -f "$INC_LUCI_STATUS/30_network.js" "$INC_LUCI_STATUS/18_network.js" || true

sed -i 's/--set=llvm.download-ci-llvm=true/--set=llvm.download-ci-llvm=false/' feeds/packages/lang/rust/Makefile

echo
TIME y "修复 OpenClash 停用时 WAN6 DNS 覆盖 IPv4 DNS"
OPENCLASH_INIT="feeds/luci/applications/luci-app-openclash/root/etc/init.d/openclash"
if [ -f "$OPENCLASH_INIT" ]; then
sed -i 's|echo "# Interface LAN6" > "\$resolv_file"|echo "# Interface LAN6" >> "\$resolv_file"|' "$OPENCLASH_INIT"
fi

echo
TIME b "菜单 调整..."
sed -i 's|/services/|/network/|' feeds/luci/applications/luci-app-3cat/root/usr/share/luci/menu.d/luci-app-3cat.json
sed -i 's|/system/|/nas/|' feeds/luci/applications/luci-app-filemanager/root/usr/share/luci/menu.d/luci-app-filemanager.json
#sed -i 's|/services/|/vpn/|' feeds/luci/applications/luci-app-tailscale-community/root/usr/share/luci/menu.d/luci-app-tailscale-community.json
sed -i 's|/services/|/control/|' feeds/luci/applications/luci-app-wol/root/usr/share/luci/menu.d/luci-app-wol.json
OAF_ROOT="package/waynesg/luci-app-oaf/luci-app-oaf"
for oaf_file in "$OAF_ROOT"/luasrc/controller/oaf*.lua "$OAF_ROOT"/luasrc/view/oaf/*.htm "$OAF_ROOT"/luasrc/view/oaf/*/*.htm; do
  [ -f "$oaf_file" ] || continue
  # Move OAF from Services to Control menu and rename its title to 行为管理.
  # Controllers register the routes; views must use the same base path for
  # every AJAX/API URL and redirect, otherwise all panels render empty.
  sed -i \
    -e 's/"admin", "services", "oaf"/"admin", "control", "oaf"/g' \
    -e "s/'admin', 'services', 'oaf'/'admin', 'control', 'oaf'/g" \
    -e 's|admin/services/oaf|admin/control/oaf|g' \
    -e 's/_("Parental Control")/_("行为管理")/g' \
    "$oaf_file"
done
#sed -i 's|/services/|/nas/|' feeds/luci/applications/luci-app-alist/root/usr/share/luci/menu.d/luci-app-alist.json
sed -i '/"title": "SmartDNS",/a \        "order": 22,' feeds/luci/applications/luci-app-smartdns/root/usr/share/luci/menu.d/luci-app-smartdns.json
#sed -i '/"title": "Nikki",/a \        "order": -9,' package/waynesg/luci-app-nikki/luci-app-nikki/root/usr/share/luci/menu.d/luci-app-nikki.json
sed -i 's/("OpenClash"), 50)/("OpenClash"), -10)/g' feeds/luci/applications/luci-app-openclash/luasrc/controller/openclash.lua
#sed -i 's/("Pass Wall"), -1)/("Pass Wall"), -9)/g' package/waynesg/luci-app-passwall/luasrc/controller/passwall.lua
PASSWALL2_CONTROLLER="package/waynesg/luci-app-passwall2/luci-app-passwall2/luasrc/controller/passwall2.lua"
if [[ -f "${PASSWALL2_CONTROLLER}" ]]; then
	sed -i 's/_("PassWall 2")/_("Passwall")/g' "${PASSWALL2_CONTROLLER}"
fi
sed -i 's/"网络存储"/"存储"/g' `grep "网络存储" -rl ./`
sed -i 's/"软件包"/"软件管理"/g' `grep "软件包" -rl ./`
sed -i 's/"进程"/"进程管理"/g' `grep "进程" -rl ./`

echo             
TIME b "插件 重命名..."
echo "重命名系统菜单"
# Keep Dockerman as a standalone top-level Docker menu on 25.12.
DOCKERMAN_MENU="feeds/luci/applications/luci-app-dockerman/root/usr/share/luci/menu.d/luci-app-dockerman.json"
if [ -f "${DOCKERMAN_MENU}" ]; then
	sed -i 's#admin/services/dockerman#admin/docker#g; s#"Dockerman JS"#"Docker"#g' "${DOCKERMAN_MENU}"
fi
#status menu
sed -i 's/"概况"/"系统概览"/g' feeds/luci/modules/luci-base/po/zh_Hans/base.po
sed -i 's/"路由"/"路由映射"/g' feeds/luci/modules/luci-base/po/zh_Hans/base.po
#system menu
#sed -i 's/"系统"/"系统设置"/g' feeds/luci/modules/luci-base/po/zh_Hans/base.po
sed -i 's/"管理权"/"权限管理"/g' feeds/luci/modules/luci-base/po/zh_Hans/base.po
sed -i 's/"重启"/"立即重启"/g' feeds/luci/modules/luci-base/po/zh_Hans/base.po
sed -i 's/"备份与更新"/"备份更新"/g' feeds/luci/modules/luci-base/po/zh_Hans/base.po
sed -i 's/"挂载点"/"挂载路径"/g' feeds/luci/modules/luci-base/po/zh_Hans/base.po
sed -i 's/"启动项"/"启动管理"/g' feeds/luci/modules/luci-base/po/zh_Hans/base.po
sed -i 's/"软件包"/"软件管理"/g' feeds/luci/modules/luci-base/po/zh_Hans/base.po
mkdir -p files/etc/uci-defaults
cat > files/etc/uci-defaults/97-rename-ttyd-menu <<'EOF'
#!/bin/sh

menu_file=/usr/share/luci/menu.d/luci-app-ttyd.json
if [ -f "$menu_file" ]; then
	sed -i 's/"title": "Terminal"/"title": "命令终端"/g' "$menu_file"
	rm -f /tmp/luci-indexcache /tmp/luci-modulecache/* 2>/dev/null
fi

exit 0
EOF
chmod 0755 files/etc/uci-defaults/97-rename-ttyd-menu
sed -i 's/"QuickFile-Go"/"文件管理"/g' package/waynesg/luci-app-quickfile-go/luci-app-quickfile-go/root/usr/share/luci/menu.d/luci-app-quickfile-go.json

# echo "重命名服务菜单"

#services menu
sed -i 's/"解除网易云音乐播放限制"/"网易音乐"/g' feeds/luci/applications/luci-app-unblockneteasemusic/root/usr/share/luci/menu.d/luci-app-unblockneteasemusic.json
#sed -i 's/"Vlmcsd KMS 服务器"/"KMS服务"/g' $(grep "KMS 服务器" -rl ./)
sed -i 's/"title": "subconverter"/"title": "节点订阅"/g'  package/waynesg/luci-app-subconverter/luci-app-subconverter/root/usr/share/luci/menu.d/luci-app-subconverter.json

echo "重命名网络菜单"
#network
#sed -i 's/"主机名"/"主机名称"/g' `grep "主机名" -rl ./`
sed -i 's/"接口"/"网络接口"/g' `grep "接口" -rl ./`
#sed -i 's/"Socat"/"端口转发"/g'  package/waynesg/luci-app-socat/luasrc/controller/socat.lua
sed -i 's/DHCP\/DNS/DNS设定/g' feeds/luci/modules/luci-base/po/zh_Hans/base.po
sed -i 's/"title": "DNS"/"title": "DNS设定"/g' feeds/luci/modules/luci-mod-network/root/usr/share/luci/menu.d/luci-mod-network.json
sed -i 's/"USB 打印服务器"/"打印服务"/g' $(grep "USB 打印服务器" -rl ./)
sed -i 's/msgstr "UPnP IGD 和 PCP"/msgstr "UPnP服务"/g' feeds/luci/applications/luci-app-upnp/po/zh_Hans/upnp.po
sed -i 's|/services/|/network/|' feeds/luci/applications/luci-app-upnp/root/usr/share/luci/menu.d/luci-app-upnp.json
sed -i 's/"title": "3cat"/"title": "端口转发"/g' feeds/luci/applications/luci-app-3cat/root/usr/share/luci/menu.d/luci-app-3cat.json
#sed -i 's/"Bandix 流量监控"/"流量监控"/g' package/waynesg/luci-app-bandix/luci-app-bandix/po/zh_Hans/bandix.po

#echo "重命名管控菜单"
#Control
#sed -i '$a\msgid "Control"\nmsgstr "管控"' package/waynesg/luci-app-oaf/luci-app-oaf/po/zh_Hans/oaf.po
sed -i '1a\  "admin/control": {\n    "title": "Control",\n    "order": 50,\n    "action": {\n      "type": "firstchild"\n    },\n    "acl": [ "read" ]\n  },' package/waynesg/luci-app-timecontrol/luci-app-timecontrol/root/usr/share/luci/menu.d/luci-app-timecontrol.json

echo "重命名存储菜单"
#sed -i 's/"Alist 文件列表"/"Alist列表"/g' package/waynesg/luci-app-alist/luci-app-alist/po/zh_Hans/alist.po
sed -i 's/"USB 打印服务器"/"打印服务"/g' feeds/luci/applications/luci-app-usb-printer/po/zh_Hans/luci-app-usb-printer.po
sed -i 's/"FTP 服务器"/"FTP 服务"/g' feeds/luci/applications/luci-app-vsftpd/po/zh_Hans/vsftpd.po
sed -i 's/"文件管理器"/"文件管理"/g' feeds/luci/applications/luci-app-filemanager/po/zh_Hans/filemanager.po

echo "重命名VPN菜单"
#vpn
#sed -i 's/"Cloudflare 零信任隧道"/"Cloudflare 云隧道"/g' feeds/luci/applications/luci-app-cloudflared/po/zh_Hans/cloudflared.po
sed -i 's/"ZeroTier"/"ZeroTier虚拟网络"/g' feeds/luci/applications/luci-app-zerotier/root/usr/share/luci/menu.d/luci-app-zerotier.json
sed -i 's/"OpenVPN"/"OpenVPN 客户端"/g' feeds/luci/applications/luci-app-openvpn/luasrc/controller/openvpn.lua
#sed -i 's/"IPSec VPN Server"/"IPSec VPN 服务器"/g' feeds/luci/applications/luci-app-ipsec-vpnd/root/usr/share/luci/menu.d/luci-app-ipsec-vpnd.json
#sed -i 's/"Tailscale"/"TailScale虚拟网络"/g' feeds/luci/applications/luci-app-tailscale-community/root/usr/share/luci/menu.d/luci-app-tailscale-community.json

TIME y "调整 VPN 菜单顺序"
sed -i 's/"order": 90,/"order": 10,/' feeds/luci/applications/luci-app-zerotier/root/usr/share/luci/menu.d/luci-app-zerotier.json
#sed -i 's/"order": 90,/"order": 20,/' feeds/luci/applications/luci-app-tailscale-community/root/usr/share/luci/menu.d/luci-app-tailscale-community.json

TIME y "ZeroTier 启动延迟 10 秒"
ZT_INIT_PATH="$(find feeds package -path '*/etc/init.d/zerotier' 2>/dev/null | head -n 1)"
if [ -n "$ZT_INIT_PATH" ] && [ -f "$ZT_INIT_PATH" ]; then
sed -i '/^start_service() {/a\
	sleep 10' "$ZT_INIT_PATH"
fi
TIME b "重命名 完成"

rm -rf package/feeds/packages/exim
rm -rf package/feeds/luci/luci-app-radicale
rm -rf package/feeds/packages/onionshare-cli

echo
chmod -R 755 package/waynesg
echo
TIME g "配置更新完成"
