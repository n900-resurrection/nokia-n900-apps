# gothi-net: network modules for gothi (who is on the network, speed test, route). Targets and conventions: ../../mk/app.mk
override APP := gothi-net
VERSION ?= 0.1.0
REV     ?= 1maemo1
include ../../mk/app.mk

# the manifests and tests are in subdirectories, which the stamps of app.mk do not look at
$(ROOT)/build/stamps/gothi-net-$(VERSION).built $(ROOT)/build/stamps/gothi-net-$(VERSION)-$(REV).packaged: $(wildcard $(ROOT)/apps/gothi-net/module/*/* $(ROOT)/apps/gothi-net/tests/*.py)
