# YouTube on the N900: state of the clients (research of 2026-11-05)

**Verified in the Workshop (2026-11-05):** `yt-dlp` 2026.10.26 (from PyPI, `pip install --target build/pylibs yt-dlp yt-dlp-ejs`) with our **QuickJS** (`apps/quickjs`, under `qemu-arm`)
lists the formats of a video and downloads the file: `[youtube] [jsc:quickjs] Solving JS challenges using quickjs`, the result is a valid MP4 (format 18, H.264 + AAC, 240p to 360p).
It has not run on the phone itself yet. The web sources about the old clients are from 2010 to 2014; I found no current threads.
The command in the Workshop: `PYTHONPATH=build/pylibs python3 -m yt_dlp --js-runtimes quickjs:/project/build/bin/qjs -f 18 URL` (`build/bin/qjs` is a wrapper of `qemu-arm -L sysroot qjs`).

## Earlier clients
| Client | State |
|---|---|
| **cuteTube** (Qt, by marxoft; [thread](https://talk.maemo.org/showthread.php?t=65854), sources on the GitHub of marxoft: qyoutube and cutetube2) | The best client for Maemo 5. It depends on the library qyoutube, which deciphers the video addresses from the `base.js` of the player. YouTube changes it, so it broke again and again (fixes: pull requests #1 to #4 of qyoutube, the regular expression for deciphering had to change). Probably does not work today. |
| **MediaBox** (YouTube plugin) | In newer threads reported as "nothing works (YouTube, MediaBox, cuteTube)". I did not find the source of the plugin. |
| **Minitube**, **MyTube**, Flash in the web browser | From 2010 to 2011, through removed APIs or Flash. Dead. |

## Sources and patching
Yes, both cuteTube and qyoutube have their sources on GitHub (marxoft). A fix is not a one-off, though: today YouTube requires running the JavaScript
of the player (the `n`/`sig` challenges) and tokens. It makes no sense to repair an outdated Qt library for that, because the maintenance is an endless race.

## The realistic way: yt-dlp + a player
**yt-dlp** does the extraction and is updated several times a week; only the player stays on the phone (mpv, mplayer, gst are on the phone):
- yt-dlp needs **Python 3.10+** today (we have 3.11.18 with `pip`, `ssl` with TLS 1.3, `ctypes`, `lzma`) and for YouTube an **external JavaScript runtime** (Deno, Node 20+, Bun, or QuickJS) plus the package `yt-dlp-ejs`.
  There is no Deno, Node or Bun for armel with glibc 2.5. **QuickJS** is a small program in C that can be built the same way as the other applications (candidate for `make quickjs`).
- The N900 reliably plays only H.264 up to 480p (DSP). yt-dlp is steered with the format, for example `-f "best[height<=480][ext=mp4]"`.
- Interface: a script in the style of mutt-hildon (Hildon, search, list, playback), or no interface at all, just a link from the browser into `yt-dlp` and mpv.
- An alternative without JavaScript: an **Invidious** or **Piped** instance on a home server as the source (not YouTube directly); an HTTPS client would be enough then. I have not verified how reliable these projects are in 2026.

## Proposed steps
1. ~~Verify yt-dlp with QuickJS~~ done in the Workshop. Next: install `quickjs` and yt-dlp (`pip` of our Python 3.11, about 5 MB) on the phone and download a test video there.
2. ~~Build QuickJS~~ done (`make quickjs`).
3. Play 480p through mpv/mplayer and check that it is smooth.
4. A Hildon interface through ctypes ([hildon-python3.md](hildon-python3.md)).


## gPodder 2.20.3 with yt-dlp (2026-11-06)
The old YouTube code of gPodder (get_video_info) no longer works and the Python 2.5 of the N900 speaks TLS 1.0 only, so `apps/gpodder/ytdlp.patch` adds the module `gpodder/ytdlp.py`:
- **HTTPS through curl 8** (`/opt/curl/bin/curl`, package `curl`): feeds (`feedcore.py`) and downloads of episodes (`download.py`, with resume and progress for the GUI). Plain HTTP stays with urllib.
- **YouTube through yt-dlp** (`~/.local/bin/yt-dlp --js-runtimes quickjs:/usr/bin/qjs`, format `18/b[height<=480][ext=mp4]/...`): `youtube.py` resolves a watch link to the direct URL; a download then goes through curl. Links with `https://`, `youtu.be`, `shorts` are recognised.
- yt-dlp writes temporary files while it solves the JavaScript challenge; the `/tmp` of the phone is a 1 MB tmpfs ("No space left on device"), so `TMPDIR=~/.gpodder/tmp` is set for it.
- Checked on the phone (Python 2.5, without installing the package): the https feed of a YouTube channel (atom10, parsed by feedparser), resolving a video and downloading it (MP4, 629 kB). Checked in the emulator (`make emulator`) the same plus the GUI start.
- Not done: streaming (the media player cannot use the https URL, so download first and then play), playing the downloaded file (MAFW is mocked in the emulator, so only the real phone can tell), the "Add podcast" dialog with a YouTube URL in the GUI.

## Decision: YouTube on the phone stays minimal (2026-11-06)
Measured on the N900 (256 MB RAM, ARM Cortex-A8): yt-dlp needs **257 s and 260 s** to resolve one video, because QuickJS solves the JavaScript challenge of YouTube and holds over 110 MB (the phone swaps).
A cache (`--cache-dir`) does not help: the second run took as long and no cache files appeared. Clients that need no JavaScript do not work today (checked on the PC with yt-dlp 2026.10.26):
`android_vr` returns a URL (itag 18) that YouTube refuses with HTTP 403, even for yt-dlp itself; `ios`, `mweb`, `web_safari` return "No video formats found"; `tv` returns "page needs to be reloaded".
So the phone does not stream YouTube any more: the stream through the local curl proxy works for podcasts and any https media, but resolving a YouTube link would freeze gPodder for minutes.
- **gPodder 2.20.3-2maemo4:** playing a YouTube episode that is not downloaded shows "Resolving a YouTube link takes several minutes on this device. Please download the video first and play it afterwards." and does nothing else.
- **Downloading works** in the background (download threads of gPodder); slow, but it needs no attention. The downloaded MP4 plays in the media player.
- **Further plan:** no more YouTube development on the phone. YouTube goes to a server (yt-dlp downloads channels into the Jellyfin library) and the phone plays from Jellyfin, see [TODO.md](../TODO.md).
