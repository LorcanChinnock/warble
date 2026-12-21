ARGS ?=
ONLY ?=
TEST_ACTION ?= test
XCODEBUILD := scripts/xcodebuild.sh
DESTINATION := -destination 'platform=macOS,arch=$(shell uname -m)'

.PHONY: build build-tests test e2e test-install test-uninstall coverage test-linux perf lint strings bundle run stop dist dmg notarize icon clean

build:
	$(XCODEBUILD) -scheme Warble -configuration Debug $(DESTINATION) -quiet build $(ARGS)

build-tests:
	$(XCODEBUILD) -scheme Warble $(DESTINATION) build-for-testing $(ARGS)

test:
	$(XCODEBUILD) -scheme Warble $(DESTINATION) $(TEST_ACTION) $(if $(ONLY),-only-testing:'$(ONLY)') $(ARGS)

e2e:
	scripts/e2e.sh $(APP)

test-install:
	scripts/test-install.sh

test-uninstall:
	scripts/test-uninstall.sh

coverage:
	scripts/coverage.sh $(ARGS)

perf:
	$(XCODEBUILD) -scheme Warble $(DESTINATION) -testPlan Perf $(TEST_ACTION) -only-testing:WarbleCoreTests/PerfTests $(ARGS)

test-linux:
	docker run --rm -v "$(CURDIR)":/src -w /src swift:6.3 swift test --scratch-path .build/linux

lint:
	scripts/lint.sh
ifeq ($(shell uname),Darwin)
	$(MAKE) build
	scripts/strings.sh --check
endif

strings: build
	scripts/strings.sh

bundle:
	scripts/bundle.sh

APP_ARGS ?=
run:
	scripts/dev.sh run $(APP_ARGS)

stop:
	scripts/dev.sh stop

dist: export WARBLE_RELEASE = 1
dist: bundle
	ditto -c -k --keepParent build/Warble.app build/Warble.zip
	ditto -c -k --norsrc --noextattr --keepParent build/Warble.xcarchive/dSYMs build/Warble-dSYMs.zip
	@echo "Wrote build/Warble.zip and build/Warble-dSYMs.zip"
	scripts/dmg.sh build/Warble.app

dmg:
	scripts/dmg.sh build/Warble.app

notarize:
	scripts/notarize.sh build/Warble.app
	ditto -c -k --keepParent build/Warble.app build/Warble.zip
	scripts/dmg.sh build/Warble.app
	scripts/notarize.sh build/Warble.dmg

icon:
	mkdir -p build
	cat Sources/WarbleModel/Design/IconBars.swift scripts/make-icon.swift > build/make-icon.swift
	swift build/make-icon.swift .

clean:
	rm -rf .build build
