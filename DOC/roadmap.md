# Plan: modern TLS, e-mail, feeds and podcasts, radio and audiobooks (Audiobookshelf) on the N900

State as of 2026-11-04. Research and a plan, nothing of it was implemented then. Marks: **[verified]** = found in the indexes
of repositories, in sources, or by direct measurement (on the phone or from a server); **[estimate]** = my conclusion without a trial;
**[check]** = has to be tried. Related: [packaging.md](packaging.md), [mirror.md](mirror.md), [../TODO.md](../TODO.md).

## 0. Decisions (2026-11-04)

| Decision | Consequence |
|---|---|
| **Modern TLS on the phone is a high priority** | Phase 1. Everything else stands on it |
| **Calendar and contacts are dropped for now** | SyncEvolution, Radicale and CalDAV/CardDAV are out of the plan (they remain only as an idea for the future) |
| **No "gateway" on a home server that pre-chews things** | The IMAP relay, the podcast server and the radio proxy are dropped. The phone has to make secure connections **itself** |
| **Accounts: Centrum and @tul.cz** | The concrete servers and TLS requirements are in section 2 |
| **Audiobookshelf is added** | A client for Audiobookshelf is in phase 4 |
| Terminal tools wherever possible, and a GUI for the weak hardware | Still holds |

Limits of the device **[verified]**: Cortex-A8 600 MHz, **245 MB RAM**, swap 786 MB, 62 MB free on the root partition, 1.1 GB free on
`/home`, Python 2.5.4, glibc 2.5, kernel 2.6.28, OpenSSL 0.9.8n, OpenSSH 5.1.

## 1. Goals

(a) e-mail from `@centrum.cz` and `@tul.cz`, (b) feeds and podcasts, (c) internet radio, audiobooks and podcasts including
**Audiobookshelf**, all of it **reasonably securely, directly from the phone**.

## 2. State of TLS at the providers in use [verified by measurement]

Tested from my computer (OpenSSL 3, `@SECLEVEL=0`) and from the phone (our `curl` with mbedTLS, certificate verification on):

| Server | TLS 1.0 / 1.1 | TLS 1.2 | TLS 1.3 | From the phone with our `curl` |
|---|---|---|---|---|
| `imap.centrum.cz:993` | **refuses** | yes | yes | **TLS 1.3 OK**, certificate verified |
| `smtp.centrum.cz:465` | **refuses** | yes | yes | **TLS 1.3 OK**, certificate verified |
| `mbox.tul.cz:993` (IMAP) | **refuses** | yes | no | **TLS 1.2 OK**, certificate verified |
| `smtp.tul.cz:587` (STARTTLS) | **accepts** (ECDHE-AES256-SHA) | yes | yes | from the phone `Connection refused` (see below) |
| `smtp.tul.cz:465` | | | | from the phone `Connection refused` |

- With the **system OpenSSL of the phone** (0.9.8n, TLS 1.0 only) `imap.centrum.cz` reports `tlsv1 alert protocol version` at once.
  So the old applications **cannot connect** to Centrum, nor to the IMAP of TUL.
- **TUL does not use Microsoft 365**: the MX is `bubo.tul.cz` (backup `tul.cesnet.cz`), own servers. So OAuth2 is probably
  not needed, only a name and a password **[estimate, check with the IT centre of TUL]**. An older page
  [liane.tul.cz/en/e-mail](https://liane.tul.cz/en/e-mail) gives IMAP `mbox.tul.cz:993` and SMTP `smtp.tul.cz:587`.
- Centrum: IMAP `imap.centrum.cz:993`, SMTP `smtp.centrum.cz:465` (SSL) or `587` (STARTTLS), login with the whole address and
  a password. I found no mention of application passwords **[check in the account settings]**.
- **Warning:** `smtp.tul.cz` answers `Connection refused` to the phone, although it answered from the computer before. I tried it
  in quick succession (four TLS handshakes from one IP), so I **may have got it blocked temporarily** (typically fail2ban). **[estimate]**
  I will not try it further; before another attempt repeat it by hand after some time or from another network.

## 3. How TLS works on the phone and what follows [verified on the phone]

| Component | Which TLS library | Note |
|---|---|---|
| **Modest** (system e-mail, 3.4.8) | **NSS** (`libssl3.so`, `libnss3.so` of the package `libnss3 20100401-1.9.2`, shipped with the MicroB browser), through `libcamel-lite-1.2` and `libtinymail-camel` | **Not OpenSSL.** Fixing the system OpenSSL does not help Modest |
| MicroB (browser) | NSS | The community says fixing OpenSSL does not help, it is another library |
| `wget`, `libcurl3`, `openssl`, `ssh` | OpenSSL 0.9.8n (`libssl0.9.8`) | Fixing OpenSSL would help these |
| **Our `curl` 8.23 and `git` 2.56** | mbedTLS 3.6.7, **static** | TLS 1.2/1.3 already works today |

Ways to get modern TLS into applications:

| Way | What it is | Assessment |
|---|---|---|
| **A. New own programs with static TLS** (like `curl`, `git`) | Build OpenSSL 3 or mbedTLS into every program | **Recommended.** Safe, independent of the system, the procedure is verified |
| **B. Rebuild finished GUI applications of Extras** (`claws-mail 3.7.3`, `alpine`, `mutt`) with new TLS | The source packages are in the mirror | Good for GUI e-mail (`claws-mail` in GTK is light). Mind `libetpan` (the TLS layer of Claws) |
| **C. Replace NSS in the system** (new `libnss3`/`libssl3`) | The only way to fix **Modest** and MicroB at once | **Very risky** **[estimate]**: new NSS needs C++11 and the gyp/ninja build system; the ABI has to fit Gecko 1.9.2 and camel-lite. A mistake breaks the browser and the mail. Postpone |
| **D. Rebuild `libcamel-lite`/`libtinymail-camel` (Modest) with OpenSSL** | Modest would speak modern TLS | Sources of Modest and camel-lite: `github.com/maemo-leste/modest` (branch `PR1.3`), but Leste is a port to a newer Debian. Difficult, **[check]** the feasibility only after A and B |
| **E. Fix the system OpenSSL** (a drop-in `libssl.so.0.9.8`) | Helps `wget`, `ssh`, `openssl` | A community procedure exists (CSSU-devel, OpenSSL 1.1.0h from Debian built for Fremantle and hosted in the CSSU repository) **[verified from a discussion, not on a device]**. Saves only programs that use OpenSSL |

**Conclusion:** way **A** for new tools (quick and safe) and **B** for GUI mail. Modest (way D or C) is an optional
goal only after phase 2. In the long run E is worth exploring as a bonus.

## 4. What already exists [verified in the indexes of the Fremantle repositories]

Source: `extras`, `extras-testing`, `extras-devel` on `maemo.plan9.de`. The source packages are all in
`dists/fremantle/free/source/Sources.gz` (2,054 in `extras`), so the code can be read and rebuilt.

| Area | Terminal | GUI | Note |
|---|---|---|---|
| **E-mail** | `mutt 1.5.20`, `alpine 2.00`, `offlineimap 6.2.1` | Modest 3.4.8 (system), **`claws-mail 3.7.3`** | All on old TLS. `msmtp`, `isync`, `neomutt` are not in the repository |
| **Feeds and podcasts** | **nothing for the terminal** | `gpodder 2.20.2`, `feedingit 0.9.1`, `feedcircuit`, `cutenews` | |
| **Radio and audiobooks** | `cmus 2.4.0`, `mpg123 1.12.1`, `mpc`, `ncmpc`, `mplayer` | Media Player (MAFW), `internetradioplayer`, `msoma`, `mediabox`, **`panucci 0.99.3`**, `nqaap` | `ogg-support` extends GStreamer; `mpd`, `vlc` are missing |
| **Languages** | | `python3 3.4.0`, `python-hildon 0.9.0` | Python 3.4 is in Extras |

On the phone **[verified]**: PulseAudio 0.9.15 (Nokia modules), GStreamer 0.10 (including `ffmpeg`), `gst-launch-0.10`, `aplay`, `paplay`,
ALSA, `libhildon1 2.2.23`, GTK 2.14.7. **`jq` is missing**, and any JSON tool (Python 2.5 has no module `json`).

### Sources

| Source | What is in it |
|---|---|
| The Extras mirror: `pool/fremantle/free/source/<letter>/<package>` | gpodder (2.3, 2.20), panucci, claws-mail, alpine, cmus, mediabox, nqaap and hundreds more |
| GitHub `maemo-leste/*` | Hildon and the system: `libhildon`, `hildon-desktop`, `hildon-application-manager`, `modest` (branch `PR1.3`), `calendar-backend`, `libconic`, `connui-*` |
| GitHub `gpodder/gpodder` | The current gPodder. The Maemo 5 version 2.x is in the Extras sources |
| maemo.org wiki *Maemo 5 Developer Guide* | Documentation of application development |

`thp/gpodder` and `thp/panucci` **do not exist** on GitHub; the Fremantle versions are in the source packages of the mirror.

## 5. Audiobookshelf [verified from the API documentation]

[Audiobookshelf](https://www.audiobookshelf.org) is a self-hosted server with a REST API. From the [API documentation](https://api.audiobookshelf.org):

| What | Endpoint |
|---|---|
| Login | `POST /login` with `{"username","password"}`, the token in `user.token`. Then the header `Authorization: Bearer <token>`; for GET also `?token=<token>` |
| Check of the token | `GET /api/authorize` |
| Libraries | `GET /api/libraries` |
| Items | `GET /api/libraries/<id>/items` (sorting, filter, paging), `GET /api/items/<id>?expanded=1&include=progress` |
| Playback | `POST /api/items/<id>/play` (body: `forceDirectPlay`, `supportedMimeTypes`, …) returns a **session** with `audioTracks[]` (`contentUrl`, `duration`, `startOffset`, `mimeType`) |
| File stream | `contentUrl` of the form `/s/item/<libraryItemId>/<file>` (add the token) |
| Cover | `GET /api/items/<id>/cover` |
| State | `GET /status`, `GET /ping`, `GET /healthcheck` |
| RSS | opening an RSS feed of an item, collection or series (path not found) |

**Not found out** (I did not finish reading parts of the documentation): the paths for **synchronising and closing a session** and for **saving the progress** (`POST /api/session/<id>/sync`,
`…/close`, `PATCH /api/me/progress/<id>` are my guesses from the known API, **[check against the server]**).

### Proposal of a client

1. **Login and token** through our `curl` (TLS 1.2/1.3), store the token with mode 600.
2. **JSON:** the phone has neither `jq` nor the Python `json`. Solution: build **`jq`** statically (C, one binary) **[estimate]**,
   or write the client in C with a small parser (cJSON/jsmn).
3. **Playback:** the trouble is the format. Audiobooks tend to be **MP3** (`mpg123` handles it) or **M4B/AAC** (an MP4 container, `moov` often
   at the end of the file, needs seeking). MP4 cannot be played from a pipe (`curl … | player`). Options:
   a) download the file/chapter to `/home` and play it locally (`gst-launch`/`mplayer`/`panucci`, GStreamer on the phone knows AAC),
   b) force MP3 from the server (`supportedMimeTypes`; ABS transcodes unsupported formats into HLS, which GStreamer 0.10 cannot play),
   c) HTTP Range through `curl` into a file the player reads. **[check with a concrete book from the server]**
4. **Progress:** after closing the session send `currentTime` back to the server, so that the progress matches the mobile application.
5. **GUI:** the existing **Panucci** and **nqaap** handle local files and remember the position, it is enough to feed them downloaded chapters. An own
   Hildon application connected to Audiobookshelf is the goal of phase 5.

What I need to know: **where Audiobookshelf runs** (address, HTTPS?, own certificate?), in which formats the books are and whether the
server is reachable from the mobile network or only at home. Without credentials I cannot try anything.

## 6. Terminal tools: choice and feasibility

The common base is a **modern TLS library** (phase 1).

### E-mail

| Tool | TLS | Verdict |
|---|---|---|
| **mutt 2.x** | OpenSSL or GnuTLS; has IMAP and SMTP built in | **Recommended.** One binary, no external fetcher. Needs OpenSSL 3 static |
| **claws-mail 3.7.3** (GUI, GTK) | through `libetpan` (OpenSSL) | **The GUI way (B):** rebuild with new TLS, the source is in the mirror |
| alpine 2.00 | OpenSSL (old) | In the repository, rebuilding is enough |
| neomutt | OpenSSL/GnuTLS | Similar to mutt, more dependencies **[estimate]** |
| aerc | Go | **No** (today's Go needs a newer kernel) **[estimate]** |
| msmtp, isync | OpenSSL/GnuTLS | Only if mutt is not enough |
| **curl with IMAP/SMTP** | mbedTLS (we have it) | **A quick bonus:** our `curl` was built with `--disable-imap --disable-smtp`. Enabling them costs a few kB and allows scripts (`curl imaps://…`) |

Password: Centrum and TUL use **a name and a password**. The phone **does not encrypt its storage**, so saving a password into a file is a risk.
Recommendation: a file with mode 600 only if it is an application/one-off password, otherwise ask for the password at start (mutt can).
The school password (TUL) is probably the same as for the university systems, so I would **not** put it into a file.

### Feeds and podcasts

| Tool | Verdict |
|---|---|
| **sfeed** (+ `sfeed_curses`) | **Recommended.** Small C programs with no dependencies besides libc and ncurses; our `curl` downloads the feed **[estimate, check]** |
| newsboat | Needs **Rust** (currently ≥ 1.90) **[verified in the changelog]**, cross compiling for armv7 with kernel 2.6.28 is unrealistic |
| podcasts | `sfeed` + `curl` (enclosures) + `mpg123`/`cmus`; a shell script for the queue and the position |

### Radio and audiobooks

| Tool | Verdict |
|---|---|
| **mpg123** (new) | HTTPS radio: `curl -s URL \| mpg123 -`. Output through PulseAudio **[check]** |
| **cmus** (2.4 → 2.12) | A console player with a library, 2.4.0 is in the repository |
| GStreamer | Already on the phone: `gst-launch-0.10 fdsrc ! decodebin ! pulsesink` behind `curl`, decoders from Nokia (AAC, WMA) **[check]** |
| mpd + ncmpc | Needlessly heavy for a phone **[estimate]** |

## 7. A native application with Hildon

| Choice | For | Against |
|---|---|---|
| **C + GTK 2.14 + Hildon (`libhildon-1` 2.2)** | Smallest, fastest, the `-dev` packages are in the sysroot (`libhildon1-dev`, `libgtk2.0-dev`) | Manual memory management |
| Vala → C | Nicer to write | Needs Vala and a vapi for `hildon-1` **[check]** |
| Python 2.5 + `python-hildon` | Quick development | Python 2.5 is dead, more memory, TLS 1.0 |
| Qt 4.7 (Maemo 5) | QtMobility, a modern API | Heavier at run time; I did not find Qt in the Extras index **[check]** |

**Recommendation:** C + GTK2 + Hildon. The static `libcurl` of our build (`apps/curl`) does TLS, so the application connects by itself.

The development loop in the Workshop **[check]**: build with our `maemo-gcc` against the sysroot (`PKG_CONFIG_SYSROOT_DIR`), try it in
**Xephyr + qemu-user**, package with `scripts/debpack.sh`.

## 8. Plan by phases

Estimate of the work: **S** = hours, **M** = a day, **L** = several days. **[estimate]**

### Phase 1: modern TLS (priority)

| # | Task | Work | Result |
|---|---|---|---|
| 1.1 | **OpenSSL 3.x static** as a reusable dependency (`build/deps/openssl-*`), cross build with `maemo-gcc` | M | The base for mutt, alpine, claws, ssh |
| 1.2 | **curl: enable IMAP/SMTP/POP3** and rebuild | S | `curl imaps://…` on the phone, a quick test of both accounts |
| 1.3 | **CA bundle:** regular updates (script + `curl`), stored in one place | S | `cacert.pem` can be renewed with one command |
| 1.4 | **Test of both accounts** with `curl` (TLS, certificate, login): Centrum and TUL | S | Certainty that the connection from the phone works (without storing passwords) |
| 1.5 | **Study of the system TLS:** Modest over NSS (ways C/D), system OpenSSL (way E), what CSSU-devel does | M | A decision whether it is worth it |

### Phase 2: e-mail from the phone

| # | Task | Work |
|---|---|---|
| 2.1 | **mutt 2.x** with static OpenSSL, configuration templates for Centrum and TUL | M |
| 2.2 | **claws-mail** again with new TLS (GUI), dependencies `libetpan` and so on | L |
| 2.3 | alpine rebuilt | S to M |
| 2.4 | (optional) Modest through camel-lite with OpenSSL | L |

### Phase 3: feeds and podcasts

| # | Task | Work |
|---|---|---|
| 3.1 | **sfeed** + a shell script for podcasts (download of enclosures, queue) | S |
| 3.2 | Decide about gPodder 2.20 (in the repository, old TLS only) | S |

### Phase 4: audio, audiobooks and Audiobookshelf

| # | Task | Work |
|---|---|---|
| 4.1 | New **mpg123** and **cmus**, check the output through PulseAudio and radio over HTTPS | S to M |
| 4.2 | **jq** static (or a parser in C) | S |
| 4.3 | **Audiobookshelf client (terminal):** login, list of books, download and playback, saving the progress. First find out the format of the books | M to L |
| 4.4 | Hook up to **Panucci**/**nqaap** (downloaded chapters) | S |

### Phase 5: an own native application in Hildon

| # | Task | Work |
|---|---|---|
| 5.1 | "Hello Hildon" in `apps/`, built against the sysroot, tried in Xephyr + qemu, a package with an icon | M |
| 5.2 | **Audiobookshelf client with a Hildon GUI** (list of books, playback through GStreamer, progress sync) | L |
| 5.3 | (optional) a feed reader over `sfeed` | L |

### Principles across the phases

- **Security:** certificate verification always on, the CA bundle from the package `curl`. The phone has no storage encryption and runs an outdated
  kernel: treat it as an **untrusted device**, keep stored passwords to a minimum (application passwords, tokens with limited validity).
- Every application in `apps/<app>/` with `mk/app.mk`, a package through `scripts/debpack.sh`, verification on the phone and `<app>.md`.
- **Nothing is installed without permission** and how to revert it is always written down.

## 9. Open questions

1. **Audiobookshelf:** address of the server, HTTPS/certificate, formats of the books, reachability outside home.
2. **TUL:** is the login really only a name and a password (no OAuth, no two factors)? Is `smtp.tul.cz` reachable from the network?
3. **Centrum:** does it support application passwords?
4. **Order within phase 2:** terminal mutt, or the GUI Claws Mail first?
5. **Modest:** worth a try (ways C/D), or do we give up for now?

## 10. Sources

- Indexes of the Fremantle repositories and source packages: [maemo.plan9.de](http://maemo.plan9.de/apt-mirror/mirror/repository.maemo.org/)
- [Audiobookshelf API](https://api.audiobookshelf.org), [Audiobookshelf](https://www.audiobookshelf.org)
- [Centrum.cz IMAP/SMTP (Mailbird)](https://www.getmailbird.com/setup/access-centrum-cz-via-imap-smtp), [TUL e-mail (LIANE)](https://liane.tul.cz/en/e-mail)
- [Resurrect a Nokia N900 (TLS)](https://dt.iki.fi/nokia-n900-resurrect), [Idea: N900 security update (openssl, browser) – talk.maemo.org](http://talk.maemo.com/showthread.php?t=96106&page=6),
  [QT and OpenSSL 1.1.0h](https://talk.maemo.org/showthread.php?t=100352), [Full guide to stock S/W on N900 that is using OpenSSL](https://talk.maemo.org/showthread.php?t=96288)
- [maemo-leste on GitHub](https://github.com/maemo-leste)
- [Maemo 5 Developer Guide: writing an application](https://wiki.maemo.org/Documentation/Maemo_5_Developer_Guide/Application_Development/Writing_a_new_maemo_application)
- [Qt 4.7 on Maemo 5](https://doc.qt.io/archives/qt-4.7/platform-notes-maemo5.html)
- [newsboat CHANGELOG (Rust)](https://github.com/newsboat/newsboat/blob/master/CHANGELOG.md)

## 11. Refinement of the task (2026-11-05)

- **Audiobookshelf** runs on the LAN only, without TLS: `http://192.168.1.101:13378` (a container on the docker runner, `GET /ping` returns `{"success":true}`). The start page with links is `http://192.168.1.101:3000/`. For now only as a **source**: download episodes/books to the N900 and play them locally (mpg123/cmus/native player). Without progress sync. Plain HTTP on the LAN is therefore enough and TLS is not a blocker for ABS. Tests of the login will need an account; nothing is deleted or changed (read only).
- **Podcasts:** the user's postmarketOS setup uses `gpodder-adaptive` and the command `gpo` (notes `doc/pmos_podcasts.md` in nokia-n900-notes). It is Python 3 (gPodder 3.11: podcastparser, mygpoclient, requests), so porting it needs Python 3 + the libraries on Maemo 5. Alternatives: gPodder 2.20.2 from the Fremantle repository (Python 2, has a GUI), or `sfeed` + a curl script (small, no Python). Recommendation: start with `sfeed` + a script, `gpo` once our own Python 3 is there.
- **E-mail in a GUI.** First account Centrum. **TUL postponed** (because of a possible ban by `smtp.tul.cz`, do not try).
- **Claws Mail** is too big for 800x480 → consider the native Modest (see DOC/roadmap section 3, the sources maemo-leste/modest, tinymail, camel-lite) and its TLS problem (NSS).
- **Mutt** added to TODO: a native binary with static OpenSSL 3; possibly a simple Hildon frontend over it that calls the commands of the terminal tool.

### State of phase 1 (2026-11-05)
- 1.1 done: static OpenSSL 3.5.9 (apps/openssl, build/deps/openssl-3.5.9/lib). Only built so far; no program that links it has been tried on the device yet.
- 1.2 done: curl 8.23.0 with imap/imaps/smtp/smtps/pop3/pop3s. Verified on the phone: TLS connection and greeting of the server without logging in: `imaps://imap.centrum.cz` ("BalaIMAP server ready") and `smtps://smtp.centrum.cz:465` (220). Login not tried yet, the .deb was neither repackaged nor installed (the test binary is in /home/user/apps/curl-mail-test).
