# PumpkinOS (a re-implementation of Palm OS) for the N900, built from our fork. Targets and conventions: ../../mk/app.mk
# Experimental: slow on the N900 and some Palm applications do not run.
override APP := pumpkinos
VERSION ?= 0.1.0
REV     ?= 1maemo2
DEPS    := sdl2
RUN_CMD := su user -c 'DISPLAY=:0 /usr/bin/pumpkinos'
include ../../mk/app.mk
