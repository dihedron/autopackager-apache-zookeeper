# Package the upstream release with nFPM.
# Override the release with: make VERSION=x.y.z
ifndef VERSION
VERSION := $(shell curl -fsSL https://downloads.apache.org/zookeeper/stable/ | grep -o 'apache-zookeeper-[0-9.]*-bin' | head -n 1 | grep -o '[0-9][0-9.]*[0-9]')
endif
FILE = apache-zookeeper-$(VERSION)-bin.tar.gz
URL = https://archive.apache.org/dist/zookeeper/zookeeper-$(VERSION)/$(FILE)
NFPM_VERSION = v2.49.0
NFPM ?= bin/nfpm
CURL = curl -fsSL

.PHONY: all latest download setup-tools packages clean deb rpm apk
all: packages

latest:
	@echo "$(VERSION)"

$(NFPM):
	GOBIN=$(CURDIR)/bin go install github.com/goreleaser/nfpm/v2/cmd/nfpm@$(NFPM_VERSION)

setup-tools: $(NFPM)

# the file gets its final name only once verified
$(FILE):
	@test -n "$(VERSION)" || { echo "VERSION is empty" >&2; exit 1; }
	$(CURL) -o $@.part "$(URL)"
	echo "$$($(CURL) https://downloads.apache.org/zookeeper/zookeeper-$(VERSION)/$(FILE).sha512 | cut -d' ' -f1)  $@.part" | sha512sum -c -
	mv $@.part $@

download: $(FILE)

deb rpm apk: $(FILE) $(NFPM)
	rm -rf pkgroot && mkdir pkgroot
	tar -xf $(FILE) -C pkgroot --strip-components=1
	VERSION=$(VERSION) $(NFPM) package --packager $@ --target .
	rm -rf pkgroot

packages: deb rpm apk

clean:
	rm -rf *.deb *.rpm *.apk *.part *.minisig pkgroot apache-zookeeper-*-bin.tar.gz
