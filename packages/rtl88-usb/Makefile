#
# Copyright (C) 2026 OpenWrt.org
#
# This is free software, licensed under the GNU General Public License v2.
# See /LICENSE for more information.
#
# Realtek USB Wi-Fi drivers: rtw88 backport from lwfinger/rtw88.
#
# Borrowed from howardzhou888/XG040GMD-plus (rtl88-usb, same commit) per
# user request 2026-12-29: this backport declares mac80211 interface
# combinations (1 STATION + 1 AP, single channel) in main.c, which the
# in-kernel rtw88 does NOT (its TODO still lists concurrent mode), so
# STA+AP coexistence on RTL8811CU/8821CU/8812AU/8814AU USB dongles only
# works with this out-of-tree driver. In-kernel kmod-rtw88-8821cu/
# 8812au/8814au must stay unselected: the module names (rtw_core.ko,
# rtw_usb.ko, rtw_88xx*.ko ...) are identical and would collide.
#
# Covers: RTL8811CU/RTL8821CU, RTL8811AU/RTL8812AU/RTL8821AU, RTL8814AU
# Upstream commit f1dd7c3a5b87478ab23c3dbb1f8f0d6b82f3f71c (2026-10-24),
# reported buildable on the PonWrt AN7581 6.18 base; kernel 7.4
# compatibility is to be verified by this repository's build.

include $(TOPDIR)/rules.mk
include $(INCLUDE_DIR)/kernel.mk

PKG_NAME:=rtl88-usb
PKG_RELEASE:=2

PKG_SOURCE_PROTO:=git
PKG_SOURCE_DATE:=2026-10-24
PKG_SOURCE_URL:=https://github.com/lwfinger/rtw88.git
PKG_SOURCE_VERSION:=f1dd7c3a5b87478ab23c3dbb1f8f0d6b82f3f71c

PKG_BUILD_PARALLEL:=1

STAMP_CONFIGURED_DEPENDS := $(STAGING_DIR)/usr/include/mac80211-backport/backport/autoconf.h

include $(INCLUDE_DIR)/package.mk

define KernelPackage/rtl88usb-default
  SUBMENU:=Wireless Drivers
  TITLE:=Realtek rtw88 USB Wi-Fi driver (backport)
  DEPENDS:=+kmod-mac80211 +kmod-usb-core \
	+@DRIVER_11AC_SUPPORT
endef

define KernelPackage/rtl88usb
  $(KernelPackage/rtl88usb-default)
  TITLE:=Realtek rtw88 USB common
  HIDDEN:=1
  FILES:= \
	$(PKG_BUILD_DIR)/rtw_core.ko \
	$(PKG_BUILD_DIR)/rtw_usb.ko
endef

define KernelPackage/rtl8821cu
  $(KernelPackage/rtl88usb-default)
  TITLE:=Realtek RTL8811CU/RTL8821CU USB support
  DEPENDS+=+kmod-rtl88usb
  FILES:= \
	$(PKG_BUILD_DIR)/rtw_8821c.ko \
	$(PKG_BUILD_DIR)/rtw_8821cu.ko
  AUTOLOAD:=$(call AutoProbe,rtw_8821cu)
endef

define KernelPackage/rtl8821cu/install
	$(INSTALL_DIR) $(1)/lib/firmware/rtw88
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/firmware/rtw8821c_fw.bin $(1)/lib/firmware/rtw88/
endef

define KernelPackage/rtl8812au
  $(KernelPackage/rtl88usb-default)
  TITLE:=Realtek RTL8811AU/RTL8812AU/RTL8821AU USB support
  DEPENDS+=+kmod-rtl88usb
  FILES:= \
	$(PKG_BUILD_DIR)/rtw_88xxa.ko \
	$(PKG_BUILD_DIR)/rtw_8812a.ko \
	$(PKG_BUILD_DIR)/rtw_8821a.ko \
	$(PKG_BUILD_DIR)/rtw_8812au.ko \
	$(PKG_BUILD_DIR)/rtw_8821au.ko
  AUTOLOAD:=$(call AutoProbe,rtw_8812au rtw_8821au)
endef

define KernelPackage/rtl8812au/install
	$(INSTALL_DIR) $(1)/lib/firmware/rtw88
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/firmware/rtw8812a_fw.bin $(1)/lib/firmware/rtw88/
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/firmware/rtw8821a_fw.bin $(1)/lib/firmware/rtw88/
endef

define KernelPackage/rtl8814au
  $(KernelPackage/rtl88usb-default)
  TITLE:=Realtek RTL8814AU USB support
  DEPENDS+=+kmod-rtl88usb
  FILES:= \
	$(PKG_BUILD_DIR)/rtw_8814a.ko \
	$(PKG_BUILD_DIR)/rtw_8814au.ko
  AUTOLOAD:=$(call AutoProbe,rtw_8814au)
endef

define KernelPackage/rtl8814au/install
	$(INSTALL_DIR) $(1)/lib/firmware/rtw88
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/firmware/rtw8814a_fw.bin $(1)/lib/firmware/rtw88/
endef

NOSTDINC_FLAGS := \
	$(KERNEL_NOSTDINC_FLAGS) \
	-I$(PKG_BUILD_DIR) \
	-I$(STAGING_DIR)/usr/include/mac80211-backport/uapi \
	-I$(STAGING_DIR)/usr/include/mac80211-backport \
	-I$(STAGING_DIR)/usr/include/mac80211/uapi \
	-I$(STAGING_DIR)/usr/include/mac80211 \
	-include backport/autoconf.h \
	-include backport/backport.h

NOSTDINC_FLAGS+=-DBUILD_OPENWRT

define Build/Compile
	+$(MAKE) $(PKG_JOBS) -C "$(LINUX_DIR)" \
		$(KERNEL_MAKE_FLAGS) \
		M="$(PKG_BUILD_DIR)" \
		NOSTDINC_FLAGS="$(NOSTDINC_FLAGS)" \
		modules
endef

$(eval $(call KernelPackage,rtl88usb))
$(eval $(call KernelPackage,rtl8821cu))
$(eval $(call KernelPackage,rtl8812au))
$(eval $(call KernelPackage,rtl8814au))
