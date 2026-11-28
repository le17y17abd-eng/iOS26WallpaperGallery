TARGET := iphone:clang:latest:15.0
ARCHS = arm64
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = iOS26WallpaperGallery
iOS26WallpaperGallery_FILES = Tweak.xm
iOS26WallpaperGallery_CFLAGS = -fobjc-arc
iOS26WallpaperGallery_FRAMEWORKS = UIKit PhotosUI

include $(THEOS_MAKE_PATH)/tweak.mk
