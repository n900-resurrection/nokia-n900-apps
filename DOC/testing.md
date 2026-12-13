# Tests on the phone

The tests run **on the N900** (the package must be installed) and the computer starts them over SSH. Nothing is installed on the phone for them:
the computer sends `tests/lib.sh` + `apps/<app>/test.sh` in one session into a shell (`ssh -q n900 sh -s`).

## Running
```sh
make test                    # all applications with apps/*/test.sh, a summary at the end
make -C apps/curl test       # one application
make -C apps/busybox test TEST_SHELL=bash5     # another shell for the test (default sh = busybox ash)
```
A failing test gives a non-zero exit code (`make` ends with an error), so it can be used in scripts.

## How to write a test (`apps/<app>/test.sh`)
The file is a plain POSIX shell script; it does not include `lib.sh` (that is put in front of it) and ends with `summary`.
```sh
TEST_NAME=jq
need_pkg jq                                   # the package is installed (dpkg -s)
contains version "jq-1.8" jq --version        # the output contains the text
t filter-map '[2,4]' sh -c 'echo "{\"a\":[1,2]}" | jq -c ".a|map(.*2)"'   # the output is exactly equal
ok  config-installed test -r /etc/ntp-sync.conf                            # the command ends with 0
tmpdir                                        # a clean working directory (in /home/user, /tmp has only 1 MB)
skip bash5-interplay "bash5 is not installed" # skipped, with the reason
summary
```
The helper functions and their description are in [tests/lib.sh](../tests/lib.sh).

## Principles
- A test must be **safe**: no logging into accounts, no sending of mail, no changing of the time or of system files.
  Connections to servers are checked only by the greeting of the server (IMAP `* OK`, SMTP `220`), without a password.
- A test must run **repeatedly** and clean up after itself (`tmpdir` + `summary`).
- Network tests need Wi-Fi and the right time (`ntp-sync`), otherwise the certificate check fails.
- `need_pkg` first, so that a missing installation is seen at once, not dozens of other errors.

## Screenshots of the phone

The built-in screenshot of Fremantle (the shortcut the user presses on the phone) saves PNG files, 800x480, into
`/home/user/MyDocs/.images/Screenshots/Screenshot-YYYYMMDD-HHMMSS.png` (on the PC: `scp n900:/home/user/MyDocs/.images/Screenshots/<file> .`).
They show what the user sees (menu, Application Manager, running tasks), which logs do not. They are personal: keep them out of the repository
(scratchpad only), and use anonymized data when a screenshot is meant for the docs.

## State (2026-11-05)
| Application | Tests | Result |
|---|---|---|
| bash5 | 17 | passed |
| busybox37 | 21 | passed |
| curl | 9 | passed |
| git | 6 | passed |
| jq | 9 | passed |
| ntp-sync | 6 | passed |
| wget | 7 | passed |
| htop3 | 6 | passed |
| cmatrix | 5 | passed |
| cbonsai | 5 | passed |
| tty-clock | 5 | passed |
| wordgrinder | 4 | passed |
| mutt | 15 | passed |
| sfeed | 11 | passed |
| mutt-hildon | 8 | passed |
| camel-lite-ssl3 | 9 | passed |
| python3 | 30 | passed |
| apt-transport-curl | 12 | passed |
| msmtp | 7 | passed |

Applications with a terminal interface (htop3, cmatrix, cbonsai, tty-clock, wordgrinder) have only smoke tests: package, link, icon, `--help`/`--version`, missing libraries. The look and the controls in the terminal cannot be tested. While writing them we ran into: `/tmp` is a 1 MB tmpfs (a git clone failed),
`readlink /proc/$$/exe` in a `bash -c` with a single command reports itself (bash runs the command with `exec`), `jq` returns 5 for bad JSON.

## Testing without the phone: emulation (2026-11-09)
The emulator itself (the desktop, `qemu-n900`, `emu-test`, `emu-shots`) is part of the development kit: see [devkit/docs/emulator.md](../devkit/docs/emulator.md); this section is about how the tests of this repository use it.
Everything runs INSIDE the Workshop with `qemu-user` (and the package `qemu-user-static`, which the chroot needs; it is in the `toolchain` action of `.workshop/n900.yaml`).
Four levels, from the cheapest:

| Level | Command | What it is |
|---|---|---|
| phone-like limits | `scripts/qemu-n900 PROGRAM...` | qemu-arm with `QEMU_UNAME=2.6.28` (the kernel version the program sees), one CPU (`taskset -c 0`), a private **1 MB `/tmp`** (tmpfs in a user namespace: "No space left on device" like the phone), glibc 2.5 of the sysroot. Switches: `--no-uname`, `--no-cpu`, `--no-tmp`, `--no-limits`. Not emulated: RAM (qemu-user cannot cap the resident memory of the guest) and the speed of the CPU |
| smoke tests | `make qemu-smoke [APP="jq age"]` | `scripts/qemu-smoke.sh`: version and one real function of each built program (jq, ripgrep, fd, fzf, age with an encrypt/decrypt round trip, ncdu, htop, links, ...). No packaging, no phone, no network |
| per-app tests | `make qemu-test [APP=tmux]` | `apps/<app>/qemu-test.sh` (tmux: sessions, UTF-8 through `send-keys`/`capture-pane`, panes; openssh: sshd/ssh/sftp over loopback) |
| the test suites of the phone | `make emu-test [APP="jq tmux"]` | `scripts/emu-test.sh`: the real `tests/lib.sh` + `apps/<app>/test.sh` in a **chroot of an emulated phone** (`build/emu-root`, 370 MB, not in git: the SDK sysroot, busybox 1.37 with its applets, `/etc/passwd`, a `dpkg` and a `ldd` stand-in). The `.deb` of the app and of our packages it depends on are unpacked into it; the shell reads the script from stdin (`sh -s`) as on the phone. The chroot has the same limits (kernel 2.6.28, one CPU, 1 MB `/tmp`) and the network of the Workshop. `RESET=1` builds the root again; `scripts/emu-test.sh --scripts` also runs the `postinst` |

Result of the first full run of `make emu-test` (all 50 suites, 1 min 50 s): 26 suites pass completely (age, amfora, bat, cbonsai, cmatrix, dialog, fd, file, fzf, gurk, jq, links, micro, nano, ncdu,
ranger 21 checks, ripgrep, rsync, screen, signal-bridge, tig, tmux, tty-clock, whiptail, wireguard-go, wordgrinder); with the network added (the resolver configuration of the host is copied into the root)
also curl (TLS 1.3 to GitHub), git (clone over HTTPS), wget, sfeed, msmtp and ntp-sync. The rest fails for reasons of the emulation, not of the packages:
- tests that assume the **stock packages of the phone** (`system-htop-untouched`, `system-bash-untouched`, `system-busybox-untouched`, `system-python-untouched`, `system-vim-untouched`),
- **maintainer scripts that are not run** by default (diversions: apt-transport-curl, microb-nss, camel-lite; `haze.manager`: libsignal-purple, purple-echo; `.bashrc`: terminfo-256color; host keys: openssh),
- **ptrace** does not work through qemu-user (strace),
- things that need the real system: the phone address book, `cmcli` (ca-certs-n900), the apt database of the phone (apt-n900), Python 2.5 (mutt-hildon).
Known limit of qemu-user: a local `rsync` copy fails in the receiver (`change_dir ... No such file or directory`), although the same copy passes on the phone.
`make test` on the phone stays the reference; the emulation finds a program that does not start, a missing library or a broken feature before the package goes to the phone.
`scripts/locale-overlay.sh` (`make locale-overlay`) copies the locale archive of the phone into the sysroot (UTF-8 locales for tmux and others). `scripts/qemu-binfmt.sh` makes sure that the kernel uses the static qemu-arm (flag F).

## Batch screenshots of the emulated desktop (2026-11-09)
`make emu-shots [APP=mutt-hildon]` (`scripts/emu-shots.sh`) takes a series of screenshots of an application in the emulated desktop (800x480 with the top bar) from a
timeline `apps/<app>/shots.txt`, one line per step: `SECONDS ACTION [ARGS]` counted from the start of the program. Actions: `shot NAME` (to `build/shots/<app>/NAME.png`),
`click X Y`, `key KEYSYM` (`F4` = Menu, `Escape` = Back), `type TEXT`. The program starts fresh for every run on the demo data of `apps/<app>/hildon-run.sh`, so the images are
reproducible; `build/shots/<app>/contact-sheet.png` shows all of them at once. `COMPARE=dir` (or `--compare dir`) compares each image with `dir/<app>/<name>.png` and prints the number of
differing pixels, so a changed look (broken frames, a moved button) is noticed. Used for the articles and READMEs, never with real data.
Quirks of the emulator found on the way: the popup menu (a window of our own) is not closed by `Escape` or by a tap outside, only by choosing an item; the Back button of the bar closes the
whole application. The example scenario is `apps/mutt-hildon/shots.txt` (list, menu, settings, message, list again; 40 s). Real screenshots of the phone stay `make screenshots`.
