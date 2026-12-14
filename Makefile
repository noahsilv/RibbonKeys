SHELL := /bin/sh
APP := .build/RibbonKeys.app
BINARY := .build/RibbonKeys
SWIFTFLAGS := -swift-version 5 -target $(shell uname -m)-apple-macosx13.0 -warnings-as-errors
TESTS := $(sort $(wildcard Tests/test-*.py))

.PHONY: all app check test package notarize
all: app

check:
	/usr/bin/plutil -lint Resources/Info.plist
	/usr/bin/swiftc $(SWIFTFLAGS) -typecheck Sources/RibbonKeys.swift

$(BINARY): Sources/RibbonKeys.swift Makefile
	@mkdir -p .build
	/usr/bin/swiftc $(SWIFTFLAGS) -O $< -o $@

.build/AppIcon.icns: Scripts/RenderIcon.swift
	/usr/bin/swift -warnings-as-errors $< .build/AppIcon.iconset
	/usr/bin/iconutil -c icns -o $@ .build/AppIcon.iconset

$(APP)/Contents/MacOS/RibbonKeys: $(BINARY) .build/AppIcon.icns Resources/Info.plist LICENSE
	@mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp Resources/Info.plist $(APP)/Contents/Info.plist
	cp .build/AppIcon.icns $(APP)/Contents/Resources/AppIcon.icns
	cp LICENSE $(APP)/Contents/Resources/LICENSE.txt
	cp $(BINARY) $@
	/usr/bin/codesign --force --sign - --identifier com.github.noahsilv.RibbonKeys $(APP)

app: $(APP)/Contents/MacOS/RibbonKeys
	/usr/bin/codesign --verify --strict --verbose=2 $(APP)
	@printf 'Ready at %s\n' "$(APP)"

test: check
	/usr/bin/python3 -B Scripts/Shortcuts.py --check
	@set -e; for f in $(TESTS); do \
		printf '\nRunning %s\n' "$$f"; \
		/usr/bin/python3 -B "$$f"; \
	done

package: app
	/usr/bin/python3 -B Scripts/Package.py

notarize: app
	/usr/bin/python3 -B Scripts/Package.py --notarize
