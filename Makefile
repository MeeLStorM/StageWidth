SOURCES := $(wildcard Sources/*.swift)
FLAGS := -module-cache-path build/modules
TARGET := $(shell uname -m)-apple-macos15.0
.PHONY: all test release icon
all:
	bash tools/build.sh local
test:
	mkdir -p build
	swiftc $(FLAGS) -target $(TARGET) Sources/WidthHistory.swift Sources/MonitorSchedule.swift Tests/main.swift -o build/WidthTests
	build/WidthTests
	plutil -lint Info.plist Resources/*.lproj/*.strings
release: test
	bash tools/build.sh release
icon:
	bash tools/icon.sh
