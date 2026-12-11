# libpcap as a static build dependency of tcpdump, arp-scan and iftop (not a package). Targets: ../../mk/common.mk
include ../../mk/common.mk

VERSION ?= 1.9.1
TARGETS := help build clean
.PHONY: $(TARGETS) stamp

BUILD := Build static libpcap $(VERSION) into build/deps/ in the workshop
build:
	$(INSIDE) bash -c 'VERSION=$(VERSION) /project/apps/libpcap/build.sh'
	@mkdir -p $(ROOT)/build/stamps && touch $(STAMP) $(ROOT)/build/stamps/libpcap.built

# Same stamp interface as mk/app.mk (other applications list libpcap in DEPS).
STAMP := $(ROOT)/build/stamps/libpcap-$(VERSION).built
$(STAMP): $(wildcard $(ROOT)/apps/libpcap/*.sh)
	$(MAKE) build
stamp: $(STAMP)

CLEAN := Remove libpcap from build/
clean:
	rm -rf $(ROOT)/build/stamps/libpcap*.built $(ROOT)/build/deps/libpcap-*
