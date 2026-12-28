# SPDX-License-Identifier: GPL-2.0-only
include $(TOPDIR)/rules.mk

PKG_NAME:=er1-sing-box
PKG_VERSION:=1.14.11
PKG_RELEASE:=1
PKG_SOURCE:=sing-box-$(PKG_VERSION)-linux-arm64-musl.tar.gz
PKG_SOURCE_URL:=https://github.com/SagerNet/sing-box/releases/download/v$(PKG_VERSION)
PKG_HASH:=e3baa266d0cdc3e893802c49464455fc043cf0e2712946ea438d01aad2a0624a
PKG_BUILD_DIR:=$(BUILD_DIR)/sing-box-$(PKG_VERSION)-linux-arm64-musl
PKG_LICENSE:=GPL-3.0-or-later

include $(INCLUDE_DIR)/package.mk

RSTRIP:=:

define Package/sing-box
  SECTION:=net
  CATEGORY:=Network
  TITLE:=sing-box for ER1
  DEPENDS:=@aarch64 +ca-bundle +kmod-tun
endef

define Build/Compile
endef

define Package/sing-box/install
	$(INSTALL_DIR) $(1)/usr/bin $(1)/usr/share/licenses/sing-box
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/sing-box $(1)/usr/bin/sing-box
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/LICENSE $(1)/usr/share/licenses/sing-box/
endef

$(eval $(call BuildPackage,sing-box))
