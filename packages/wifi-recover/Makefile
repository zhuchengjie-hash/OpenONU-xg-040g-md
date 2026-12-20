#
# Copyright (C) 2026 OpenONU project
#
# This is free software, licensed under the GNU General Public License v2.
#

include $(TOPDIR)/rules.mk

PKG_NAME:=wifi-recover
PKG_VERSION:=1.0
PKG_RELEASE:=1

include $(INCLUDE_DIR)/package.mk

define Package/wifi-recover
  SECTION:=base
  CATEGORY:=Base system
  TITLE:=Boot-time wireless device recovery for netifd
  DEPENDS:=+ubus +libubus
  PKGARCH:=all
endef

define Package/wifi-recover/description
  netifd's wireless handler registration (handler_load -> mac80211.sh dump)
  can silently fail during early boot, leaving the network.wireless device
  list empty: the radio is never set up and no AP ever starts.
  This init script (S99) waits 45s after boot, checks whether any wireless
  device is up, and restarts netifd (up to 3 tries) to rebuild the list.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

define Package/wifi-recover/install
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/etc/init.d/wifi-recover $(1)/etc/init.d/wifi-recover
endef

$(eval $(call BuildPackage,wifi-recover))
