#
# OpenWrt package: luci-app-nikki-concord (official prebuilt apk)
#
# Registers the official Nikki Concord release
# (https://github.com/user-7392/nikki-concord) as a proper buildroot
# package, so the firmware ships the plugin apk-registered: it shows in
# `apk info` and the LuCI package manager, and survives apk-based
# package management. Previously the payload was merged into the files/
# overlay by nikki/install-nikki.sh, which shipped the same files but
# left the apk database unaware of the package (problem 2 of the R19
# field test, user report 2026-12-28).
#
# The official .apk (apk-tools v3) is a single tar.gz with the file tree
# at its root plus .PKGINFO and lifecycle scripts. The lifecycle scripts
# (.post-install etc.) only act on a live device (IPKG_INSTROOT guard);
# the first-boot logic ships as etc/uci-defaults inside the payload
# (99_init_nikkic, 99_firewall_nikkic), which the target runs on its own,
# so the install step only copies files.
#
# nikki/install-nikki.sh keeps pre-seeding the mihomo GeoIP database
# (Country.mmdb) into files/ -- that file is not part of the release.
#
# The Zashboard entry page is patched at install time with the
# backend-autofill snippet (fixed API secret, user request 2026-12-21)
# via src/inject_autofill.py; the secret constant must stay in sync with
# overlay/etc/uci-defaults/99_z-nikkic-admin-secret ("admin").
#
# Version note: buildroot registers apk versions as
# "$(PKG_VERSION)-r$(PKG_RELEASE)", so PKG_VERSION=0.1.0 + PKG_RELEASE=54
# yields exactly the official version string 0.1.0-r54.
#

PKG_DIR:=$(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))

include $(TOPDIR)/rules.mk
include $(INCLUDE_DIR)/package.mk

PKG_NAME:=luci-app-nikki-concord
PKG_VERSION:=0.1.0
PKG_RELEASE:=54
PKG_MAINTAINER:=zhuchengjie-hash
PKG_LICENSE:=GPL-3.0-or-later
PKG_LICENSE_FILES:=LICENSE

PKG_SOURCE:=luci-app-nikki-concord-$(PKG_VERSION)-r$(PKG_RELEASE).apk
PKG_SOURCE_URL:=https://github.com/user-7392/nikki-concord/releases/download/v$(PKG_VERSION)-r$(PKG_RELEASE)
PKG_HASH:=58937e96eed2a04405882ca4f0d0bf0db30eb0d30e20a77f008845f3949e09b4

define Package/luci-app-nikki-concord
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=3. Applications
  TITLE:=Nikki Concord - LuCI service with the Concord core
  URL:=https://github.com/user-7392/nikki-concord
  DEPENDS:=@aarch64 +luci-base +rpcd-mod-ucode +ucode-mod-uci +ca-bundle +curl +yq \
           +ip-full +jsonfilter +firewall4 +nftables-json \
           +kmod-inet-diag +kmod-nft-socket +kmod-nft-tproxy +kmod-tun +kmod-dummy
  PROVIDES:=luci-app-nikkic
endef

define Package/luci-app-nikki-concord/description
 Nikki Concord bundles the Rust "concord" mihomo-compatible core with its
 LuCI application and the Zashboard dashboard. This package installs the
 official prebuilt release so the plugin is present and apk-registered on
 a fresh flash; after flashing, a subscription plus enable is all that is
 left for the user. The API secret is pinned to a fixed value by a
 uci-default shipped in the files/ overlay (99_z-nikkic-admin-secret).
endef

define Build/Prepare
	$(INSTALL_DIR) $(PKG_BUILD_DIR)
	tar -C $(PKG_BUILD_DIR) -xzf $(DL_DIR)/$(PKG_SOURCE)
endef

define Build/Compile
endef

define Package/luci-app-nikki-concord/conffiles
/etc/config/nikkic
endef

define Package/luci-app-nikki-concord/install
	python3 $(PKG_DIR)/src/inject_autofill.py \
		"$(PKG_BUILD_DIR)/usr/share/nikkic/dashboard/index.html" admin
	$(INSTALL_DIR) $(1)
	tar -C $(PKG_BUILD_DIR) -cf - etc lib usr www | tar -C $(1) -xf -
	[ -f "$(1)/etc/init.d/nikkic" ] || { echo "ERROR: nikkic payload incomplete (init script missing)"; exit 1; }
	[ -s "$(1)/usr/libexec/nikkic/concord.gz" ] || { echo "ERROR: nikkic payload incomplete (concord core missing)"; exit 1; }
	[ -f "$(1)/usr/libexec/nikkic-log" ] || { echo "ERROR: nikkic payload incomplete (nikkic-log missing)"; exit 1; }
	[ -s "$(1)/etc/nikkic/profiles/default.yaml" ] || { echo "ERROR: nikkic payload incomplete (default profile missing)"; exit 1; }
	[ -f "$(1)/usr/share/nikkic/dashboard/index.html" ] || { echo "ERROR: Zashboard missing from nikki payload"; exit 1; }
	grep -q "nikkic-backend-autofill" "$(1)/usr/share/nikkic/dashboard/index.html" || { echo "ERROR: backend autofill not injected into index.html"; exit 1; }
	[ -f "$(1)/etc/uci-defaults/99_init_nikkic" ] || { echo "ERROR: package uci-defaults missing (99_init_nikkic)"; exit 1; }
endef

$(eval $(call BuildPackage,luci-app-nikki-concord))
