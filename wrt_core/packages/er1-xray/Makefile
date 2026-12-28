# SPDX-License-Identifier: GPL-2.0-only
include $(TOPDIR)/rules.mk

PKG_NAME:=er1-xray
PKG_VERSION:=26.12.22
PKG_RELEASE:=1
PKG_SOURCE:=Xray-$(PKG_VERSION)-linux-arm64-v8a.zip
PKG_SOURCE_URL:=https://github.com/XTLS/Xray-core/releases/download/v$(PKG_VERSION)
PKG_SOURCE_URL_FILE:=Xray-linux-arm64-v8a.zip
PKG_HASH:=8285bb6947cd549abdee391ec022860bdf1230a410b4fc57bd2ecbedbe9c4bd6
PKG_LICENSE:=MPL-2.0

include $(INCLUDE_DIR)/package.mk

# Keep upstream binaries intact. Keep each data file in a single APK.
RSTRIP:=:

define Package/xray-core
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Xray for ER1
  DEPENDS:=@aarch64 +ca-bundle
endef

define Package/v2ray-geoip
  SECTION:=net
  CATEGORY:=Network
  TITLE:=GeoIP data from the pinned Xray release
  PKGARCH:=all
endef

define Package/v2ray-geosite
  SECTION:=net
  CATEGORY:=Network
  TITLE:=GeoSite data from the pinned Xray release
  PKGARCH:=all
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	unzip -oq $(DL_DIR)/$(PKG_SOURCE) xray geoip.dat geosite.dat LICENSE -d $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

define Package/xray-core/install
	$(INSTALL_DIR) $(1)/usr/bin $(1)/usr/share/licenses/xray-core
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/xray $(1)/usr/bin/xray
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/LICENSE $(1)/usr/share/licenses/xray-core/
endef

define InstallGeo
	$(INSTALL_DIR) $(1)/usr/share/xray $(1)/usr/share/v2ray
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/$(2).dat $(1)/usr/share/v2ray/
	$(LN) ../v2ray/$(2).dat $(1)/usr/share/xray/$(2).dat
endef

define Package/v2ray-geoip/install
	$(call InstallGeo,$(1),geoip)
endef

define Package/v2ray-geosite/install
	$(call InstallGeo,$(1),geosite)
endef

$(eval $(call BuildPackage,xray-core))
$(eval $(call BuildPackage,v2ray-geoip))
$(eval $(call BuildPackage,v2ray-geosite))
