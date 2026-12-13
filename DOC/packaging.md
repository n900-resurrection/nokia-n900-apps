# Packages for Maemo 5: repository layout, dependencies, .deb and hosting

State as of 2026-11-04. The general context is in [../README.md](../README.md). A proposal, not a finished implementation,
unless said otherwise. What is verified is marked **verified**.

## 1. Findings from the first real backport (WordGrinder 0.8)

**Verified:** [../apps/wordgrinder/build.sh](../apps/wordgrinder/build.sh) builds WordGrinder 0.8 from scratch,
the binary (681 kB stripped) runs on the N900 (`--help`, conversion txt → html). What was needed:

| Problem | Solution |
|---|---|
| The upstream `Makefile` builds a helper Lua with the target `$(CC)` | a separate host Lua, passed through `LUA_INTERPRETER` |
| `symbol stat64 is already defined` (headers of glibc 2.5 + gnu99) | `-fgnu89-inline` in the wrapper `scripts/maemo-gcc` |
| `get_wch` not found | the wide character header is in `usr/include/ncursesw/` |
| `cannot open libm.so` | absolute symlinks in the sysroot → `fetch_sysroot.py` rewrites them to relative ones |
| `strip: Unable to recognise the format` | `WANT_STRIPPED_BINARIES=no`, strip with `arm-linux-gnueabi-strip` |
| **The phone has no `libncursesw.so.5`** (only libc, libm, libz) | ncursesw **static** (`libncursesw.a` is in the sysroot) |

The lesson: the sysroot (Fremantle SDK) does not mean the same libraries are on the device. The SDK is a development set,
the phone has only the run time libraries, and not all of them.

## 2. Proposed layout of the repository

```
N900/
├── apps/<application>/    # one folder = one application
│   ├── build.sh           # the build (upstream tag, own steps), run in the Workshop
│   ├── patches/           # patches against upstream (if any)
│   ├── debian/            # metadata for the .deb (control, postinst, icon…), later
│   └── README.md          # what it is, the version, what had to be solved
├── src/                   # own sources by language: c/, go/, python3/, rust/ (hello.c in c/hello)
├── scripts/               # shared: maemo-gcc, fetch_sysroot.py, (later) mkdeb.sh
├── DOC/                   # notes and analyses
├── repo/                  # the APT repository of our packages (in .gitignore, generated)
├── build/                 # upstream sources, objects, outputs (in .gitignore)
└── sysroot/ downloads/    # restorable by a script (in .gitignore)
```

- **Do not copy** upstream sources into the repository: `build.sh` downloads them by tag. Only
  `build.sh` and `patches/` belong in git. It is small and traceable.
- Version of the package = upstream version + our suffix, for example `0.8-1maemo1` (to tell it from
  possible packages of Extras).
- Shared things (compiler flags, sysroot) only in `scripts/`, not in every application.
- While the repository has no git, the layout can be changed for free. I recommend `git init` before more applications.

## 3. What we can afford to depend on (shared libraries)

The rule: **depend on the system only where the library is part of Maemo 5 and does not change.**
Everything else goes into the binary or into a private folder of the application.

| Category | Example | Approach |
|---|---|---|
| Base of the system | `libc6` (2.5), `libm`, `libpthread`, `libdl` | a dependency, but **watch the highest symbol `GLIBC_2.4`/2.5** with a script |
| Commonly present libraries | `libz1`, `libssl0.9.8`, GTK2/Hildon/glib on devices with a UI | a dependency, **verify on the phone** (`ldd`, `dpkg -l`) |
| Missing on the device | `libncursesw5` | static linking (`-Bstatic`), as with WordGrinder |
| Newer than the system | OpenSSL ≥ 1.1, a newer libstdc++ | static, or a private copy in `/opt/<app>/lib` with `RPATH=$ORIGIN/../lib` |
| The application's own libraries | Lua, minizip… | bundled by upstream, do nothing |

What is really installed on the test N900 (`dpkg -l`, verified 2026-11-04): `libc6 2.5.1`,
`libstdc++6 4.2.1`, `libssl0.9.8 0.9.8n`, `libncurses5 5.7` (**without w**), `libgtk2.0-0 2.14.7`, `libhildon1 2.2.23`,
`libsdl1.2 1.2.13` (+ image, mixer), `libzip1`, `libzbar0`; zlib is available as `libz.so.1`.

### ncurses: static library or dependency? (decided 2026-11-04)

The phone has only `libncurses5` 5.7 (**without** wide characters); `libncursesw` is not on it. The SDK has it (297 kB shared,
487 kB static), the same version 5.7. Measured effects (stripped):

| Program | Needs | Chosen solution | Size of the binary |
|---|---|---|---|
| tty-clock, cmatrix | plain ncurses | **dynamic, `Depends: libncurses5 (>= 5.7)`** (the system one) | 18 kB, 14 kB |
| cbonsai | wide characters (`cchar_t`) | **static** ncursesw + panelw | 156 kB |
| WordGrinder | wide characters | **static** ncursesw | 681 kB (about 150 kB of it ncursesw) |
| htop 3 | wide characters (Unicode) | **static** ncursesw | 394 kB |

The rule:
1. If plain ncurses is enough, **depend on the system `libncurses5`**: it is on every phone, nothing is
   hosted and the binary is small.
2. If wide characters are needed, **static ncursesw** in the binary. The price is about 150 kB per program.

Why not a shared package `libncursesw5`: it would save about 150 kB × 4 programs ≈ 0.6 MB, but would need one more package in our
repository (taken over from the SDK repository, ncurses has a free licence), an installation order and watching of versions.
With the size of the storage (1.2 GB free on `/home`) it is not worth the complexity. It makes sense to come back to it when
there is our own repository and more applications with ncursesw (in the order of 10 or more).

Recommendations:
- **Never replace system libraries** (`libc`, `libstdc++6`, `libssl0.9.8`). It would break Maemo.
- Prefer **static linking** for anything that is not guaranteed on the device. The price is size
  (WordGrinder: +150 kB for ncursesw), the gain is no dependencies in `Depends`.
- Private shared libraries only when several applications use them, otherwise static.
- Install applications into **`/opt/<app>`**. On the phone `/opt` is a bind mount of `/home/opt` (ext3, ~1.3 GB
  free), while the root partition is small. **Verified** (`mount`, `df`). Only small wrappers/links go into `/usr`.
- C++: `scripts/maemo-g++` (like `maemo-gcc` for C, in the Workshop): the headers and the static `libstdc++` of the Ubuntu cross g++ 13 (C++17 including `<filesystem>`, `<thread>`, `<regex>`; the system one is 4.2.1) against glibc 2.5. **Verified 2026-11-22 on `n900` (kernel 2.6.28) and in qemu-user**, the binaries need at most `GLIBC_2.4`. The Ubuntu `libstdc++.a` is built for glibc 2.39 with a 64-bit `time_t`, though, so `scripts/maemo-cxx-compat.{c,h}` adds: symbols newer than glibc 2.5 (`secure_getenv`, `__isoc23_*`, `getentropy`, `arc4random`, `aligned_alloc`, `quick_exit`, `pthread_cond_clockwait`, `pthread_mutex_clocklock`, `timespec_get`), the `*l` functions for `long double` (on ARM the same as `double`, glibc 2.5 does not declare them) and the translation of 64-bit time: `__clock_gettime64`, `__nanosleep64`, `__gettimeofday64`, `__utimensat64`, `__fstat64_time64`, `__stat64_time64`, `__lstat64_time64`, `__fstatat64_time64` (a `stat` structure of 112 bytes, the layout measured with the Ubuntu headers). Test: `scripts/cxx-selftest.sh` (in the Workshop, `DEVICE=n900` runs it on the phone too), sources in `maemo-toolchain/tests/cxx/`. **The wrappers `maemo-gcc`, `maemo-g++`, both `maemo-*compat*`, `maemo-endian.h` and the self test have been in a separate repository [maemo-toolchain](https://github.com/n900-resurrection/maemo-toolchain) since 2026-11-22 (submodule `maemo-toolchain/`); `scripts/maemo-*` are symbolic links to them, so the paths in `build.sh` stayed.** `MAEMO_DEPS` works as with `maemo-gcc`. **Not covered:** `<random>` with `random_device` (tested), locales of `std::locale` other than "C", `std::format` with time zones, other `*64` functions that no program has needed yet (after adding a new program they show up as `undefined reference` at link time; add them to the shim).
- A check in CI or a script: `readelf -d` (only `NEEDED` from a whitelist) and `objdump -T | grep GLIBC` (at most 2.5).

## 4. From a binary to a .deb

**Not verified, a proposal.** An `armel` package, `Architecture: armel`.

```
Package: wordgrinder
Version: 0.8-1maemo1
Architecture: armel
Section: user/office           # Maemo 5: section "user/<category>" for the Application Manager
Depends: libc6 (>= 2.5), zlib1g
Maintainer: …
Description: Console word processor
 …
```

- The Maemo 5 Application Manager wants a section `user/…` in `control`, and for the icon and the displayed name the fields
  `XB-Maemo-Display-Name`, `XB-Maemo-Icon-26` (base64). **[check]** in the Maemo 5 packaging documentation.
- Contents: `/opt/wordgrinder/bin/wordgrinder`, a symlink `/usr/bin/wordgrinder` (in `postinst`), a `.desktop`
  in `/usr/share/applications/hildon/` for a terminal application with `exec` through `osso-xterm`. **[check]**
- Packaging: `dpkg-deb --build` in the Workshop (dpkg-dev is there). `lintian` goes beyond that, Maemo has its own requirements.
- Try installing and removing on the phone before hosting (`dpkg -i`, `dpkg -r`, `dpkg -P`).

## 5. A local repository on Proxmox

A proposal (a plan, none of it has been built):

- An LXC container (Debian) on Zalman: **nginx** (HTTP, LAN only) + **reprepro** or **aptly** for
  our own packages.
- Two separate parts:
  1. **A copy of `maemo.plan9.de`** (`extras`, `extras-testing`, `extras-devel`, `sdk`): downloaded once
     and then only updated, see [mirror.md](mirror.md).
  2. **Our own repository `n900dev`**: `dists/fremantle/free/binary-armel/` + `pool/`. On the phone it is added
     as another catalogue (`deb http://<server>/n900dev/ fremantle free`).
- **I recommend our own repository as a separate catalogue**, not mixing packages into the copy. The copy stays
  clean (it can be restored from the original any time) and our packages are not overwritten by a synchronisation. Mixing them
  into `extras-devel` is possible, but the administration is more complex (generating `Packages` over a foreign tree).
- Signature: our own GPG key, `Release.gpg`. The apt of the phone (0.7.20.2maemo13.1) has the methods `http`, `https`,
  `gpgv`, `ssh`. How the old Application Manager behaves with an unsigned repository is **not verified**.
  Include the variant without a signature in the tests. `[trusted=yes]` works with newer apt,
  here **most likely not** (apt 0.7.20).
- Clock: in my test the phone had the date **1 January 2009**. apt does not care about a `Release` with a `Date:` in the future,
  but HTTPS and order in general need the clock set. To be solved outside the packages.

## 6. Hosting packages on GitHub: feasibility

**Verified on the phone (2026-11-04):** `wget https://github.com` ends with
`SSL23_GET_SERVER_HELLO: tlsv1 alert protocol version`, `raw.githubusercontent.com` likewise
(`unknown protocol`). The N900 has **OpenSSL 0.9.8n** (SSL/TLS 1.0 only), GitHub requires TLS 1.2+.
`apt` on the phone does have the `https` method, but it cannot be used against GitHub.

| What | Usable directly from the phone? | Note |
|---|---|---|
| GitHub Pages as an APT repository | **no** | HTTPS only (cannot be turned off for `*.github.io`) |
| `raw.githubusercontent.com` | **no** | HTTPS only |
| GitHub Releases (assets) | **no** | HTTPS only |
| sources, issues, history | yes, but from a computer | normal use |
| **GitHub Actions** (CI) | yes, as a builder | careful, needs a Workshop-like environment, see below |

Realistically:
- GitHub **yes** as storage of sources, `build.sh`, patches, documentation, possibly an **archive of the built
  `.deb` files in Releases** (limit about 2 GB per file) as a backup.
- GitHub **no** as the server the phone installs from. The phone has to read from an **HTTP** source on the LAN
  (the Proxmox) or from something with HTTP (a VPS with nginx). An own server solves it and fits the wish
  that the repository is not public.
- Pipeline: `git push` → (optionally GitHub Actions build the `.deb`) → pull on the local server →
  `reprepro includedeb` → `apt-get update` on the phone. The first version can do without Actions: build in the Workshop,
  `make deb`, `make publish` (scp to the server).
- Licences: a package with GPL software requires offering the sources (a link to the upstream tag + our
  patches is enough). WordGrinder is MIT (+ bundled components under BSD/MIT), keeping the licence texts is enough there.
  If the repository stays private and on the LAN this does not matter; for public publishing it does.
- An alternative for the public: an HTTP-only mirror on an own domain (similar to what
  `maemo.viniciuspaes.com` and `n900.h4ck1ng.me` do). They are run by volunteers, do not put load on them.

## 7. Proposed next steps

1. Decide on the layout (section 2) and do `git init`.
2. `make deb` for WordGrinder and try installing/removing it on the N900 (shows mainly the requirements of the Application Manager).
3. An LXC on Proxmox: nginx + reprepro, import WordGrinder, add the catalogue on the phone.
4. Only then a copy of the plan9 mirror (disk, time).
5. More applications into `apps/`, each with its own `build.sh` and README.

## 8. Open questions

- Maemo 5 packaging: the exact `control` fields for the Application Manager, the icon, `.desktop` for terminal applications.
- How the old apt/Application Manager behaves with an unsigned or self-signed repository.
- Which libraries are really on the device (`dpkg -l` on the phone) and so what can go into `Depends`.
- The clock of the phone: set it and keep it (RTC battery?).

## Which packages have a newer upstream release (`make updates`)
`make updates` runs `scripts/upstream-check.py` on the host: for every `apps/<app>` it reads the used version (`VERSION` in the Makefile) and asks the upstream
source for the newest release, then prints a table sorted by what needs attention (`NEW`, errors, unknown, `ahead`, `pinned`, `ok`, own packages) and a summary.
The sources (GitHub releases or tags, GitLab, crates.io, Go proxy, PyPI, directory listings of release servers) are listed in `scripts/upstream.conf`, one line per app,
with optional `series=` (stay on a branch such as OpenSSL 3.5 or Python 3.11), `re=` (how to read the version from a tag or file name) and `note=` (why we stay behind).
When a new app is added, add its line there (an app without a line is shown as unknown). `make updates APP="bat fd"` checks some apps,
`ARGS="--only-new"` hides the rest, `ARGS="--json"` prints machine readable output, `ARGS="--refresh"` ignores the one hour cache in `build/upstream-cache.json`.
GitHub allows 60 anonymous requests an hour: set `GITHUB_TOKEN` or run `gh auth login` for more. A `NEW` row only says that a release exists: whether it builds on
Maemo (old kernel and glibc, for example age 1.3 needs Go 1.25) is for the person who updates the package; record such cases in `note=`.
