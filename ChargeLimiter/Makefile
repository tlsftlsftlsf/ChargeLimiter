export THEOS ?= /opt/theos
export THEOS_DEVICE_IP ?= 127.0.0.1
export THEOS_DEVICE_PORT ?= 22
ARCHS = arm64

_THEOS_PLATFORM_DPKG_DEB = dpkg-deb
THEOS_PLATFORM_DEB_COMPRESSION_TYPE = gzip
THEOS_PLATFORM_DEB_COMPRESSION_LEVEL = 9

include $(THEOS)/makefiles/common.mk

TOOL_NAME = ChargeLimiter ChargeLimiterDaemon

ChargeLimiter_FILES = ui.mm utils.mm
ChargeLimiter_CODESIGN_FLAGS = -SChargeLimiter.entitlements
ChargeLimiter_CFLAGS = -fobjc-arc -std=c++11 -Wno-objc-property-no-attribute -F/opt/framework
ChargeLimiter_LDFLAGS = -lz BackBoardServices.tbd -lz IOKit.tbd -lz GraphicsServices.tbd 
ChargeLimiter_LDFLAGS += -F/opt/framework -framework GCDWebServers -framework CoreServices -lxml2
ChargeLimiter_INSTALL_PATH = /Applications/ChargeLimiter.app

ChargeLimiterDaemon_FILES = daemon.mm utils.mm
ChargeLimiterDaemon_CODESIGN_FLAGS = -SChargeLimiter.entitlements
ChargeLimiterDaemon_CFLAGS = -fobjc-arc -std=c++11 -Wno-objc-property-no-attribute -F/opt/framework
ChargeLimiterDaemon_LDFLAGS = -lz BackBoardServices.tbd -lz IOKit.tbd -lz GraphicsServices.tbd 
ChargeLimiterDaemon_LDFLAGS += -F/opt/framework -framework GCDWebServers -framework CoreServices -lxml2
ChargeLimiterDaemon_INSTALL_PATH = /Applications/ChargeLimiter.app

include $(THEOS_MAKE_PATH)/tool.mk
