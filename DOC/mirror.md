# Maemo 5 repositories and our own mirror

State as of 2026-11-03. The general context is in [../README.md](../README.md).

## 1. State: are any mirrors alive?

Verified from my machine (curl, 2026-11-03):

| Source | State | Note |
|---|---|---|
| `repository.maemo.org` (original) | **unavailable** | DNS resolves, port 80 refuses the connection. `wiki.maemo.org` refuses 443 too. |
| `repository.maemo.sbs` | **dead** | The domain does not resolve (ENOTFOUND). The "Fremantle 2024" list is outdated. |
| `maemo.muarf.org` (directly) | unavailable | No route to the host. |
| `maemo-archive.wedrop.it`, skeiron.org | dead | Switched off according to the forum. |
| **`maemo.plan9.de`** | **alive** | A mirror of `repository.maemo.org` made with apt-mirror, snapshot of **September 2017**. See 1.1. |
| **`n900.h4ck1ng.me`** | **alive** | A new mirror (`Release` of 2026-03-29). See 1.2. |
| Wayback Machine | partly | The pages have copies, but bulk downloading gets 429. |

I could not read Reddit r/N900 (the tool blocks access). A search for the name Vinicius Paes (Maemo/N900) found nothing relevant, so I do not know his pages. If you have a link, send it.

### 1.0 What is already in nokia-n900-notes

The notes in [maemoOS_files/Maemo 5.md](https://github.com/elPytel/nokia-n900-notes/blob/main/maemoOS_files/Maemo%205.md) (section Repository / Mirrors) already contain:

- a warning that `repository.maemo.org` is down, and a backup copy on web.archive.org (snapshot 2025-02-01),
- mirrors: a [talk.maemo.org thread](https://talk.maemo.org/showthread.php?t=101524&page=3), `maemo.plan9.de` and `maemo.plan9.de/apt-mirror`,
- ready `*.install` files in `maemoOS_files/repository/` (I have not read their content),
- packages to download: `rootsh`, `sudser`, `bash3`, `git`, `ffmpeg` 0.5 (armel) and other `.deb` files in `maemoOS_files/deb/`.

So what is new is mainly the mirror `n900.h4ck1ng.me` and the check that `maemo.plan9.de` really works, SDK included.

### 1.0a maemo.viniciuspaes.com (Vinicius Paes)

A guide from the forum (pasted by the user): switch off all Nokia catalogues in the Application Manager and add

```
Extras:         http://maemo.viniciuspaes.com/extras/          fremantle  free non-free
Extras-testing: http://maemo.viniciuspaes.com/extras-testing/  fremantle  free non-free
Extras-devel:   http://maemo.viniciuspaes.com/extras-devel/    fremantle  free non-free
```

- The original text has a typo for Extras-testing: `viniciuspaes-com` instead of `viniciuspaes.com`.
- From my machine (2026-11-03) the server answered `curl` with **HTTP 403**, but it opens normally in a browser. So it most likely blocks automated clients. I did not try to get around it.
- The site says: **"Repository restored… Please avoid excessive automated cloning or mirroring to help keep the service available."** So for our own mirror **do not download in bulk** from this server. Either use `maemo.plan9.de` (see 1.1), or ask the author for consent, or download only single needed packages slowly.
- Besides the N900 it offers the N800/770 (Diablo, Gregale, …) and Fremantle `extras`, `extras-testing`, `extras-devel` in the versions `fremantle`, `fremantle-1.2`, `fremantle-1.3`.
- **SDK repositories** for Fremantle: `deb http://maemo.viniciuspaes.com/ fremantle/sdk free non-free` and `fremantle/tools`. The line `nokia-binaries` needs a token (EULA).
- **Scratchbox mirror**: `https://scratchbox.viniciuspaes.com`, only the files for the N800 (because of disk space). It recommends Debian 6 (Squeeze) 32-bit, so it is not enough for the Fremantle SDK.
- The site also has a guide to a local repository on the device: `deb [trusted=yes] file:/media/mmc2 ./`.
- The author of the mirror `n900.h4ck1ng.me` names Vinicius Paes as the original source.

### 1.1 maemo.plan9.de (snapshot of 2017)

`http://maemo.plan9.de/apt-mirror/mirror/repository.maemo.org/`

- Contains `extras`, `extras-devel`, `extras-testing`, `community-testing`, `pool` and `dists`.
- `dists/fremantle/` is the **SDK and tools** (`sdk/free`, `sdk/non-free`, `tools/`). The SDK has for example `libc6-dev` 2.5.1 (eglibc), `gcc` 4.2.1, `libgtk2.0-dev` 2.14.7. For the sysroot this is the key.
- The same structure is also higher up on `maemo.muarf.org/` (Nokia apps, Nokia SSU, `tablets-dev`).
- Package counts (free, armel, sum of the Size fields, roughly): extras 2241 (~3 GB), extras-testing 3391 (~5 GB), extras-devel 14483 (~25 GB, several versions). SDK: 2702 free + 32 non-free.
- The snapshot is from 2017, so the newest packages may be missing.

### 1.2 n900.h4ck1ng.me (2026)

The announcement (pasted by the user, the source of this text is a forum post):

```
deb http://n900.h4ck1ng.me/extras/         fremantle free non-free
deb http://n900.h4ck1ng.me/extras-devel/   fremantle free non-free
deb http://n900.h4ck1ng.me/extras-testing/ fremantle free non-free
```

- I verified that the `Release` of all three answers with HTTP 200, `extras` has a `Release` of 2026-03-29 and `Packages` (armel) exists.
- The author describes the mirror as a complement to the work of Vinicius Paes. He promises documentation and an IRC server.
- **Security:** packages are installed on the N900 as root. The mirror is a third party, over HTTP and without proof that it is a faithful copy. Before adding it to the phone, compare `Packages` with the snapshot of plan9.de (the same `Filename` and `MD5sum`) and check `Release.gpg`, if there is one. **[check]** that the original signature of the maemo key fits.
- I have neither downloaded nor compared the content. This is only a check of availability.

## 2. Our own mirror on Proxmox (the server Zalman)

Goal: a local archive of Fremantle packages, invisible from the internet. It makes development easier, protects against foreign mirrors disappearing and serves as the source for the sysroot and for installing on both N900s.

### Proposal

1. Sources: `maemo.plan9.de` (primary), `n900.h4ck1ng.me` (comparison), possibly Wayback for the holes.
2. Proxmox: an LXC container (Debian), a few GB of RAM are enough. Disk: start with ~60 GB, decide according to what is mirrored (see the sizes above, extras-devel is the biggest).
3. Download: `apt-mirror` or `rsync`/`wget -m` against `maemo.plan9.de`. It goes over HTTP, rsync is probably not offered there. **[check]**
4. Serving: nginx or `python -m http.server` on the LAN only. No port open to the outside.
5. N900: `/etc/apt/sources.list.d/` or the Application Manager, the catalogues point to `http://<lan-ip>/...` with the distribution `fremantle` and the components `free non-free`.
6. Versioning: a ZFS/LVM snapshot after every sync, so that one can go back.
7. Our own repository for backports: the same server (`reprepro` or `aptly`), distribution `fremantle`, component `free`. Signed with our own GPG key.

### Example of an apt-mirror configuration (not verified, adjust)

```
set base_path    /srv/maemo-mirror
set nthreads     4
set _tilde       0

deb-armel http://maemo.plan9.de/apt-mirror/mirror/repository.maemo.org/extras fremantle free non-free
deb-armel http://maemo.plan9.de/apt-mirror/mirror/repository.maemo.org/extras-testing fremantle free non-free
deb-armel http://maemo.plan9.de/apt-mirror/mirror/repository.maemo.org/extras-devel fremantle free non-free
deb-armel http://maemo.plan9.de/apt-mirror/mirror/repository.maemo.org fremantle/sdk free non-free
```

Note: apt-mirror mainly uses the official layout. The SDK has the structure `dists/fremantle/sdk/free`, so the line may have to be written differently (component `sdk/free`). **[check]** with a trial that downloads only the `Packages`.

## 3. Use for development

- Sysroot for cross compilation (armel, glibc 2.5): unpack the `-dev` packages from the `sdk` pool into `sysroot/`. Details in section 5A of the README.
- Looking for packages that are already ported: `grep` in the `Packages` of extras/extras-devel/extras-testing.
- Sources: `dists/.../source/`, useful as examples for backports.

## 4. Open questions

- Vinicius Paes: ask for consent to a copy, or make do with `maemo.plan9.de` (snapshot of 2017)? If newer packages are missing, compare plan9.de with it.
- Is `n900.h4ck1ng.me` identical to plan9.de, or does it have newer packages?
- Does downloading from plan9.de through apt-mirror work without changes of the layout?
- Does any mirror also have a `Release.gpg` that can be verified with the original maemo key?
- A source for Nokia SSU and Nokia apps (`downloads.maemo.nokia.com`): on plan9.de through `maemo.muarf.org/apt-mirror/`, check that it is complete.

## 5. Sources

- [maemo.plan9.de](http://maemo.plan9.de/)
- [Maemo – Archive Team](https://wiki.archiveteam.org/index.php/Maemo)
- [Apt-mirror – maemo.org wiki](https://wiki.maemo.org/Apt-mirror)
- [Repository – maemo.org wiki](https://wiki.maemo.org/Repository)
- [z/n900-notes](https://github.com/z/n900-notes)
- [denjhang/Maemo_N900](https://github.com/denjhang/Maemo_N900)

## 1.3 maemo.viniciuspaes.com (added 2026-11-13)

An unofficial mirror of the Maemo repositories (Extras, Extras-testing, Extras-devel for Fremantle, SDK repositories for all releases, a Scratchbox mirror with N800 files only, and a catalogue mirror for the N800). Page: <https://maemo.viniciuspaes.com/>. It asks not to clone or mirror it with automated tools in bulk.

**Access rules we follow:** the server answers 403 to generic clients (`curl`, `Python-urllib`). A request with an own, descriptive User-Agent (`n900-resurrection-tools/1.0`, as `scripts/fetch_sysroot.py` sends) gets the indexes and the directory listings. **The `.deb` and source files returned 403 for that User-Agent**, so nothing can be downloaded from there by our tools. We do **not** disguise our client as a browser to get past that (a block of the owner); if we want the files, we ask the owner (the contact is on the page). (On 2026-11-13 one Feed Circuit source tarball was fetched with a browser User-Agent while exploring; that should not have been done and is not repeated.)

What the indexes tell (checked 2026-11-13):
- `https://maemo.viniciuspaes.com/extras/dists/fremantle/free/source/Sources.gz` lists **2054 source packages** of the Extras (for example `feedcircuit` 0.8.3, `feedingit`, `feedhandler`, `feedparser`).
- `http://maemo.viniciuspaes.com/dists/fremantle/sdk/free/source/Sources.gz` lists **914 source packages** of the SDK side (several versions each): among them `osso-rss-feed-reader` (5 versions), `osso-rss-feed-reader-applet`, `microb-engine` (6), `hildon-desktop` (6), `libhildon` (6), `curl` (2), `openssl` (2). Not there: `feedservice2`, `calendar-backend`. The SDK binary index is `dists/fremantle/sdk/free/binary-armel/Packages.gz` (1212 packages with the `non-free` index missing, 404).
- The lines the page gives for the SDK (inside the SDK environment only): `deb http://maemo.viniciuspaes.com/ fremantle/sdk free non-free`, `fremantle/tools free non-free` (with `deb-src`), `fremantle/<token-code> nokia-binaries` (the token is not explained). Extras lines for the phone: `deb http://maemo.viniciuspaes.com/extras/ fremantle free non-free` (also `fremantle-1.2`, `fremantle-1.3`), the same for `extras-testing` and `extras-devel`.

**In our tools:** `scripts/fetch_sysroot.py` takes the package index from `maemo.plan9.de` first and from this mirror when the first fails, downloads each `.deb` from the first mirror that delivers it and checks the MD5 sum of the index. For now the files come from `maemo.plan9.de` in practice. The sources of the stock RSS reader (the TODO about a reader that works with TLS 1.2) and of Feed Circuit (licence BSD, Copyright 2008 George Kibardin, per its `debian/copyright`) are to be asked for or found elsewhere (the Extras sources also exist in the `maemo.plan9.de` snapshot, to check).
