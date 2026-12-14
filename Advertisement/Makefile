TARGET := iphone:clang:latest:13.0
ARCHS := arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME := Advertisement
Advertisement_FILES := Tweak.xm
Advertisement_FRAMEWORKS := UIKit Foundation QuartzCore
Advertisement_CFLAGS := -fobjc-arc -Wall -Wextra -Wno-deprecated-declarations

include $(THEOS_MAKE_PATH)/tweak.mk
