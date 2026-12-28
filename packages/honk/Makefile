#
# OpenWrt package: honk (prebuilt binary from official releases)
#
# Installs the official static musl aarch64 "full" build of honk-core
# (https://github.com/daeuniverse/honk) instead of compiling the Rust/eBPF
# sources inside the buildroot. The release binary embeds its eBPF objects
# and the doona dashboard, so it only needs the kernel pieces (TC/veth/
# nftables-queue kmods) and kernel BTF at runtime. OpenONU builds its kernel
# with CONFIG_KERNEL_DEBUG_INFO_BTF=y, and the vendored vmlinux-btf-builtin
# package satisfies the +vmlinux-btf dependency of the upstream packaging.
#
# Init script, UCI configuration and default config are taken unchanged
# from the daeuniverse/openwrt-packages honk package. A hotplug script
# (95-honk-wan-up) is added on top: it restarts honk when a WAN interface
# comes up, covering the cold-boot race (honk START=99 starts before the
# wireless-relay WAN is associated) and USB adapter replug recovery.
#

PKG_DIR:=$(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))

include $(TOPDIR)/rules.mk

PKG_NAME:=honk
# apk version format: dots are not allowed inside the pre-release suffix,
# so upstream tag v0.1.0-beta.8 becomes package version 0.1.0_beta8
# (same translation as the upstream daeuniverse packaging).
PKG_VERSION:=0.1.0_beta8
PKG_RELEASE:=1

HONK_UPSTREAM_TAG:=v0.1.0-beta.8
PKG_SOURCE:=honk-core-$(HONK_UPSTREAM_TAG)-aarch64-unknown-linux-musl-full.tar.gz
PKG_SOURCE_URL:=https://github.com/daeuniverse/honk/releases/download/$(HONK_UPSTREAM_TAG)
PKG_HASH:=059d86d444758e4dd2aa5840a55de3523be7fc1a887e27bfebf572a2771db8a8

# IMPORTANT: must match the top-level directory inside the release tarball.
# The buildroot unpack runs `tar -C $(BUILD_DIR)`, so the extracted directory
# becomes PKG_BUILD_DIR itself; a mismatch leaves PKG_BUILD_DIR empty.
PKG_BUILD_DIR:=$(BUILD_DIR)/honk-core-$(HONK_UPSTREAM_TAG)-aarch64-unknown-linux-musl-full

PKG_MAINTAINER:=zhuchengjie-hash
PKG_LICENSE:=GPL-3.0-only
PKG_LICENSE_FILES:=LICENSE

include $(INCLUDE_DIR)/package.mk

define Package/honk
  SECTION:=net
  CATEGORY:=Network
  SUBMENU:=Web Servers/Proxies
  TITLE:=eBPF transparent proxy engine (honk-core, official prebuilt binary)
  URL:=https://github.com/daeuniverse/honk
  # The release binary is a static aarch64 musl build with the eBPF datapath
  # and the doona UI embedded. Runtime needs: TC-bpf + a veth pair (dae0/daens),
  # nftables queue expressions, conntrack, kernel BTF, and the geo data files
  # from the OpenWrt packages feed (linked into /usr/share/honk).
  DEPENDS:=@aarch64 +kmod-veth +kmod-sched-core +kmod-sched-bpf \
           +kmod-nft-core +kmod-nft-queue +kmod-nfnetlink-queue \
           +kmod-nf-conntrack +vmlinux-btf-builtin +v2ray-geoip +v2ray-geosite
endef

define Package/honk/description
 honk is an eBPF transparent proxy engine inspired by dae and sing-box, with
 dae-style routing syntax and a Clash-compatible API. This package installs
 the official release binary (full build: Clash API + native API + embedded
 doona dashboard) as /usr/bin/honk-core together with the daeuniverse procd
 init script and default configuration. The service does not start at boot
 by default; enable it under Services -> honk after adding nodes and rules.
 When boot autostart is on, a hotplug script restarts honk as soon as the
 WAN interface is actually up (default route present), so cold boots and
 USB adapter replugs recover without manual intervention; the default
 config.dae also retries the subscription hourly as a fallback.
endef

define Build/Compile
endef

define Package/honk/conffiles
/etc/config/honk
/etc/honk/config.dae
endef

define Package/honk/install
	$(INSTALL_DIR) $(1)/usr/bin
	if [ -f "$(PKG_BUILD_DIR)/honk-core" ]; then \
		$(INSTALL_BIN) "$(PKG_BUILD_DIR)/honk-core" "$(1)/usr/bin/honk-core"; \
	else \
		bin=$$$$(find "$(PKG_BUILD_DIR)" -type f -name 'honk-core*' | head -n1); \
		if [ -z "$$$$bin" ]; then \
			echo "ERROR: honk-core binary not found in $(PKG_BUILD_DIR)"; \
			ls -la "$(PKG_BUILD_DIR)"; \
			exit 1; \
		fi; \
		$(INSTALL_BIN) "$$$$bin" "$(1)/usr/bin/honk-core"; \
	fi
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) $(PKG_DIR)/files/honk.init $(1)/etc/init.d/honk
	$(INSTALL_DIR) $(1)/etc/hotplug.d/iface
	$(INSTALL_BIN) $(PKG_DIR)/files/honk-wan-up.hotplug $(1)/etc/hotplug.d/iface/95-honk-wan-up
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) $(PKG_DIR)/files/honk.config $(1)/etc/config/honk
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) $(PKG_DIR)/files/honk.uci-defaults $(1)/etc/uci-defaults/90-honk-autostart
	$(INSTALL_DIR) $(1)/etc/honk
	$(INSTALL_CONF) $(PKG_DIR)/files/config.dae $(1)/etc/honk/config.dae
	$(INSTALL_DIR) $(1)/lib/upgrade/keep.d
	printf '%s\n' '/etc/honk/data/' > $(1)/lib/upgrade/keep.d/honk
	# v2ray-geoip/geosite install the files under /usr/share/v2ray. honk's
	# find_dat looks in /usr/share/honk before the dae locations.
	$(INSTALL_DIR) $(1)/usr/share/honk
	$(LN) ../v2ray/geoip.dat $(1)/usr/share/honk/geoip.dat
	$(LN) ../v2ray/geosite.dat $(1)/usr/share/honk/geosite.dat
endef

$(eval $(call BuildPackage,honk))
