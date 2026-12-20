PYTHON = /usr/bin/python3
SWIFTC = /usr/bin/swiftc
SOURCES = AltKeysLite.swift OfficeKeys.swift OfficeRibbon.swift OfficeResources.swift
SWIFTFLAGS = -target arm64-apple-macos13.0 -warnings-as-errors -parse-as-library

.PHONY: build test package verify-package release verify-release

build: .build/AltKeysLite

.build/AltKeysLite: $(SOURCES) Makefile
	/bin/mkdir -p .build
	$(SWIFTC) $(SWIFTFLAGS) -O $(SOURCES) -o $@

test:
	/bin/mkdir -p .build
	$(PYTHON) -B tests/test-lookup.py
	$(PYTHON) -B tests/test-runtime.py
	$(PYTHON) -B tests/test-status.py
	$(PYTHON) -B tests/test-guards.py
	$(PYTHON) -B tests/test-stall.py
	$(PYTHON) -B tests/test-ribbon-shortcuts.py
	$(PYTHON) -B tests/test-office.py
	$(PYTHON) -B tests/test-render.py
	$(SWIFTC) $(SWIFTFLAGS) OfficeKeys.swift OfficeResources.swift tests/OfficeResourcesTest.swift -o .build/test-resources
	.build/test-resources
	$(SWIFTC) $(SWIFTFLAGS) OfficeKeys.swift OfficeResources.swift tests/RibbonArtworkTest.swift -o .build/test-ribbon-artwork
	.build/test-ribbon-artwork

package: build
	@echo "Development preview only. Use make release for updates that preserve the Developer ID identity."
	$(PYTHON) -B package/make-package.py

verify-package:
	$(PYTHON) -B package/make-package.py --verify

release: build
	$(PYTHON) -B package/make-package.py --release

verify-release:
	$(PYTHON) -B package/make-package.py --release --verify
