# gPodder for the N900: sources and how to proceed (2026-11-05)

**On the phone there is** `gpodder 2.20.2-1` (Python 2.5, PyGTK, Hildon; author Thomas Perl); the subscriptions are in `~/.config/gpodder` (3 channels, `database.sqlite`, `channels.opml`).

## Sources (GitHub gpodder/gpodder)
| What | Where | Note |
|---|---|---|
| gPodder for Maemo 5 | tag `obsolete/maemo5` | version **2.20.3-1** (2012-12-22), newer than on the phone (2.20.2). Python 2.5, fits `python-gtk2`/Hildon. Downloaded to `build/src/gpodder-maemo5`. |
| Maemo 4 | tag `obsolete/maemo4` | for the N8x0, of no interest |
| Modern versions | `master`, tag `3.11.5` (2024-12-19) | Python 3.7+, GTK 3 GUI (not on the N900), but the core and the command `gpo` work without a GUI. The branch `old/gtk2` is the last GTK 2 code. Downloaded to `build/src/gpodder-master`. |

The dependencies of 3.11.5 are pure Python: `podcastparser`, `mygpoclient`, optionally `dbus-python` and `PyGObject` (GUI and D-Bus only). According to Debian the Maemo platforms do not support 3.x and only get version 2.20.x ([README](https://sources.debian.org/src/gpodder/2.20.1-1/README)).

## Package 2.20.3 (built 2026-11-05)
`make -C apps/gpodder deb` downloads the sources of the tag `obsolete/maemo5` (commit `0bfdbc84`), assembles the tree like `setup.py install` does (4 Python packages, scripts, data, 23 translations through `msgfmt`, the D-Bus service)
and produces `build/deb/gpodder_2.20.3-1maemo1_armel.deb` (628 kB, the same dependencies as the original package, `postinst` from upstream). The syntax of all modules passed a check with the real Python 2.5 (from the phone, under qemu).
**Not installed on the phone:** it replaces the running gPodder 2.20.2. Before installing it is sensible to back up `~/.config/gpodder` (channels and database stay; the package does not touch them).
Starting it on the PC (`make hildon-run PY2=1`) got as far as the constructor of the window, then the service `com.nokia.icd` (the connection manager of Maemo) is missing; the window was not drawn on the PC.
`yt-dlp` and `podcastparser` + `mygpoclient` for the modern core are in the Workshop in `build/pylibs`.

## What to do
1. **Right away:** update to 2.20.3 (the package is ready, see above; according to the changelog it fixes downloading from YouTube, bug 1665).
2. **A patched variant:** the problems of 2.20.x are mainly HTTPS (Python 2.5 has TLS 1.0, the same problem as with e-mail) and YouTube. Solution: download through `curl` (TLS 1.3, already on the phone) or through Python 3 and `yt-dlp` ([youtube-n900.md](youtube-n900.md)).
3. **The modern way:** the gPodder 3.11 core + `gpo` on our Python 3.11 (CLI, sync with gpodder.net) and our own Hildon GUI through ctypes ([hildon-python3.md](hildon-python3.md)), with the list of episodes like in mutt-hildon. Needs `podcastparser` and `mygpoclient` (`pip install`, or vendor the sources from git).

Audiobookshelf (on the LAN) can be read as a source in the same way.
