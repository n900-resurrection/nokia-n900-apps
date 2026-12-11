# Control of the Maemo 5 development environment (Workshop "n900").
# Runs on the host, the commands execute inside the container. See DOC/workshop-crosscompile.md.
# The shared part (settings from .env, colours, help) lives in mk/common.mk, which also
# describes the conventions. Each application has its own Makefile in apps/<app>/.

include mk/common.mk
include devkit/mk/devkit.mk

# Every directory apps/<app> with a Makefile is a target of the same name (make curl = make -C apps/curl build);
# ACTION selects another target of the application: make curl ACTION=deb. Descriptions: variables below, or a default.
APPS := $(sort $(notdir $(patsubst %/,%,$(dir $(wildcard apps/*/Makefile)))))
ACTION ?= build
TARGETS := help $(DEVKIT_TARGETS) $(APPS) debs repo repo-key repo-key-backup external updates test qemu-smoke qemu-test hildon-test push screenshots distclean
.PHONY: $(TARGETS)

define APP_RULE
$(call uc,$(1)) ?= Build $(1) (more: make -C apps/$(1))
$(1):
	$$(MAKE) -C apps/$(1) $$(ACTION)
endef
$(foreach a,$(APPS),$(eval $(call APP_RULE,$(a))))

# `make debs` builds the .deb of every application that has a package.sh and skips the ones that are up to date (stamps in
# build/stamps; the DEPS of apps/<app>/Makefile are brought up to date first). APP selects some: make debs APP="curl git"
# Preview without building: make -n debs. With INSTALL=1 the packages are also installed on the phone.
# (The command line APP="a b" reaches the sub-makes too; the Makefiles of the applications use `override APP :=` so that it cannot change their APP.)
# An app whose Makefile has a line starting with MANUAL (experimental, large or slow) is skipped by `make debs`, `make repo` and `make test` without APP;
# APP="that-app" builds it.
MANUALAPPS := $(foreach a,$(APPS),$(if $(shell grep -l '^MANUAL' apps/$(a)/Makefile 2>/dev/null),$(a)))
DEBAPPS := $(foreach a,$(or $(APP),$(filter-out $(MANUALAPPS),$(APPS))),$(if $(wildcard apps/$(a)/package.sh),$(a)))
DEBS := Build the .deb packages of all apps (APP="a b" selects; up to date ones are skipped; INSTALL=1 installs too)
REPO := Build the apt repository in ./n900-repository from the current .deb of every app (runs make debs first; see DOC/apt-repo.md)
MANDOC_VERSION := 1.14.6
repo: repo-key debs manlint | ws-ready
	@printf '\n$(BOLD)== repository$(RESET)\n'
	@EXT=$$(python3 -I scripts/external-fetch.py) || exit 1; \
	$(INSIDE) env C_BOLD='$(BOLD)' C_GREEN='$(GREEN)' C_CYAN='$(CYAN)' C_YELLOW='$(YELLOW)' C_PURPLE='$(PURPLE)' C_RESET='$(RESET)' /project/scripts/mkrepo.sh $(foreach a,$(DEBAPPS),build/deb/$(shell $(MAKE) --no-print-directory -s -C apps/$(a) debfile)) $$EXT
	@# signed on the host: the private key never enters the Workshop. mkrepo.sh removes dists/ first, so a stale signature cannot stay
	@python3 -I scripts/repo-key.py sign $(ROOT)/n900-repository/dists/fremantle

# The signing key of the repository (scripts/repo-key.py): the private part is outside git (~/.local/share/n900-repository), its passphrase in the
# keyring of the desktop; the public part goes into the package n900-repository-keyring. `make repo` makes the key when there is none.
REPO-KEY := Make the signing key of the apt repository (only when there is none) and write its public part into the keyring package
repo-key:
	@python3 -I scripts/repo-key.py create

REPO-KEY-BACKUP := Write the private key to FILE=... and show the passphrase, for a password manager
repo-key-backup:
	@test -n "$(FILE)" || { printf 'usage: make repo-key-backup FILE=~/n900-repository-key.asc\n'; exit 1; }
	@python3 -I scripts/repo-key.py backup "$(FILE)"
	@printf 'passphrase: '; python3 -I scripts/repo-key.py passphrase

# The packages of other authors (scripts/external.conf): downloaded from their GitHub releases, the SHA-256 and the control fields are checked (make repo does it too).
EXTERNAL := Fetch and check the packages of other authors listed in scripts/external.conf (into build/external/)
external:
	@python3 -I scripts/external-fetch.py >/dev/null

# `make updates` compares the version of every application with the newest upstream release (sources: scripts/upstream.conf).
# APP selects some applications, ARGS passes options: make updates APP="bat fd" ARGS="--only-new --refresh" (see scripts/upstream-check.py --help)
UPDATES := Compare the used version of every app with its newest upstream release (APP="a b" selects; ARGS="--only-new --refresh --json")
updates:
	@python3 -I $(ROOT)/scripts/upstream-check.py $(if $(APP),--apps "$(APP)") $(ARGS)

debs:
	@for a in $(DEBAPPS); do printf '\n$(BOLD)== %s$(RESET)\n' $$a; $(MAKE) --no-print-directory -C apps/$$a $(if $(INSTALL),install,deb) || exit 1; done

WORDGRINDER := Build WordGrinder (more: make -C apps/wordgrinder)
HTOP := Build htop (more: make -C apps/htop)
CURL := Build curl with TLS 1.3 (more: make -C apps/curl)
GIT := Build git with HTTPS (needs curl, more: make -C apps/git)
CMATRIX := Build cmatrix (more: make -C apps/cmatrix)
CBONSAI := Build cbonsai (more: make -C apps/cbonsai)
SFEED := Build sfeed (more: make -C apps/sfeed)
RANGER := Package ranger, the console file manager (needs python3, more: make -C apps/ranger)
MUTT := Build Mutt (more: make -C apps/mutt)
MUTT-HILDON := Package the Hildon GUI over Mutt (more: make -C apps/mutt-hildon)
CAMEL-LITE := Build camel-lite (Modest mail library) with OpenSSL 3 (more: make -C apps/camel-lite)
PYTHON3 := Cross-build Python 3.11 (more: make -C apps/python3)
QEMU-SMOKE := Smoke tests of the built programs under qemu-user, no phone (APP="jq rsync" selects; kernel 2.6.28, one CPU, 1 MB /tmp)
qemu-smoke: | emu-ready
	$(INSIDE) env APPS="$(APP)" /project/scripts/qemu-smoke.sh

QEMU-TEST := Run the apps/*/qemu-test.sh emulation tests (tmux, openssh), no phone (APP="tmux" selects)
qemu-test: | emu-ready
	@fail=0; for t in $(if $(APP),$(foreach a,$(APP),$(ROOT)/apps/$(a)/qemu-test.sh),$(ROOT)/apps/*/qemu-test.sh); do a=$$(basename $$(dirname $$t)); printf '\n$(BOLD)== %s$(RESET)\n' $$a; $(MAKE) --no-print-directory -C apps/$$a qemu-test || fail=$$((fail+1)); done; if [ $$fail -eq 0 ]; then printf '\n$(GREEN)All emulation tests passed$(RESET)\n'; else printf '\n$(RED)%s emulation test(s) failed$(RESET)\n' $$fail; exit 1; fi

HILDON-TEST := Run the unittest suite of hildonlite (apps/hildonlite/tests/test_hildonlite.py) in the emulator, no phone (the expected tracebacks of the error tests are part of the output)
hildon-test: | emu-ready
	$(INSIDE) /project/scripts/hildon-run.sh /project/apps/hildonlite/tests/test_hildonlite.py

QUICKJS := Cross-build QuickJS, JavaScript runtime for yt-dlp (more: make -C apps/quickjs)
MSMTP := Build msmtp (more: make -C apps/msmtp)
JQ := Build jq (more: make -C apps/jq)
TEST := Run the tests of all apps on the N900 (apps/*/test.sh, not the MANUAL ones); the packages must be installed
test:
	@fail=0; for t in $(ROOT)/apps/*/test.sh; do a=$$(basename $$(dirname $$t)); case " $(MANUALAPPS) " in *" $$a "*) continue;; esac; printf '\n$(BOLD)== %s$(RESET)\n' $$a; $(MAKE) --no-print-directory -C apps/$$a test || fail=$$((fail+1)); done; \
	if [ $$fail -eq 0 ]; then printf '\n$(GREEN)All test suites passed$(RESET)\n'; else printf '\n$(RED)%s test suite(s) failed$(RESET)\n' $$fail; exit 1; fi

MANLINT := Check our own man pages (apps/*/*.[1-8]) with mandoc -T lint; any warning fails (builds mandoc once)
manlint: build/stamps/mandoc-$(MANDOC_VERSION).built
	@printf '\n$(BOLD)== man pages$(RESET)\n'; \
	n=$$(ls apps/*/*.[1-8] 2>/dev/null | wc -l); \
	out=$$($(INSIDE) bash -c 'cd /project && /project/build/out/mandoc-$(MANDOC_VERSION)/root/opt/mandoc/bin/mandoc -T lint -W warning apps/*/*.[1-8]' 2>&1); \
	if [ -z "$$out" ]; then printf '$(GREEN)%s man pages, no warnings$(RESET)\n' $$n; else printf '%s\n$(RED)man pages: warnings above$(RESET)\n' "$$out"; exit 1; fi

build/stamps/mandoc-$(MANDOC_VERSION).built:
	$(MAKE) --no-print-directory mandoc

BF-INTERPRETER := Build the Brainfuck interpreter (more: make -C apps/bf-interpreter)
LLAMA2C := Build llama2.c, the small language model engine (more: make -C apps/llama2c)
MANDOC := Build mandoc, the man page viewer (more: make -C apps/mandoc)
TINY := Build TINY, the quiz robot (waiting for the licence: MANUAL; more: make -C apps/tiny)
TTY-CLOCK := Build tty-clock (more: make -C apps/tty-clock)
OPENSSL := Build static OpenSSL 3 (dependency) (more: make -C apps/openssl)
NTP-SYNC := Check the ntp-sync script (more: make -C apps/ntp-sync)
GO := Download Go and build the Go hello example (more: make -C apps/go)
BASH := Build Bash 5 (more: make -C apps/bash)
BUSYBOX := Build BusyBox 1.37 (more: make -C apps/busybox)
PUSH := Copy FILE to the N900 (creates the target dir): make push [DEVICE=n900] [FILE=build/hello]
push:
	@test -n "$(DEVICE)" || { printf '$(RED)Set DEVICE=user@ip (in .env or on the command line)$(RESET)\n'; exit 1; }
	ssh $(DEVICE) mkdir -p $(DEST)
	scp $(FILE) $(DEVICE):$(DEST)

SCREENSHOTS := Copy new screenshots from the phone into ./screenshots (not in git): make screenshots [DEVICE=n900]
screenshots:
	@test -n "$(DEVICE)" || { printf '$(RED)Set DEVICE=user@ip (in .env or on the command line)$(RESET)\n'; exit 1; }
	scripts/screenshots.sh $(DEVICE) screenshots

DISTCLEAN := Also remove ./sysroot and ./downloads
distclean: clean
	rm -rf sysroot downloads
