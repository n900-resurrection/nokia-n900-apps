# PumpkinOS (a re-implementation of Palm OS) for the N900, built from our fork. Targets and conventions: ../../mk/app.mk
# Experimental (random crashes), so `make debs` / `make repo` skip it until it is stable: make -C apps/pumpkinos deb
MANUAL := 1
override APP := pumpkinos
VERSION ?= 0.1.0
REV     ?= 1maemo1
DEPS    := sdl2
RUN_CMD := su user -c 'DISPLAY=:0 /usr/bin/pumpkinos'
include ../../mk/app.mk
