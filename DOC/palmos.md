# Palm OS applications on the N900 - notes (material for a blog post)

Status (2026-12-13): **PumpkinOS runs on the test phone** as the experimental package [`pumpkinos`](../apps/pumpkinos/README.md), and [palmdb](https://github.com/n900-resurrection/palmdb) (a touch application and the terminal tool palmget) installs applications from PalmDB into it. It is slow and sometimes crashes. Garnet VM was not tried. Items marked *[unverified]* were not checked by us.

## Garnet VM (the official emulator from Access)

A virtual machine with the Palm OS 5.5 (Garnet) userland for Nokia's Linux tablets.

- **November 2007:** released free of charge for the N770, N800 and N810, with a video of it running on an N800. [palmhelp.cz, 15 November 2007, in Czech](http://www.palmhelp.cz/html/modules.php?name=News&file=article&sid=1464), [OSNews](https://www.osnews.com/story/18925/access-palm-os-now-available-for-nokia/), [TechCrunch](https://techcrunch.com/2007/11/13/palm-garnet-on-your-nokia-tablet/).
- **December 2009:** the OS2008 package was reported working on the N900 when installed as root with `dpkg -i garnet*.deb` (the normal installer failed). Quit with the power button and "End current task"; switch tasks with Ctrl + left arrow. Commenters ran SplashID, DocumentsToGo 8 and others; BugMe, PalmPegs and Pocket Tunes did not work. [Palm Infocenter: Garnet VM working on the Nokia N900](https://www.palminfocenter.com/news/6668/garnet-vm-working-on-the-nokia-n900/).
- **January 2010:** another user could not install the N800 package on the N900 (`maemo-select-menu-location: not found`). [maemo-users](https://lists.maemo.org/pipermail/maemo-users/2010-January/015266.html).
- **June 2010:** Access released an **official N900 version**, Garnet VM Beta 6 1.05b (dated 27 May 2010); the changelog lists only stability improvements. A later comment reports DateBook6 and Bejeweled 2 running. [Palm Infocenter: Updated Garnet VM for Nokia N900](https://www.palminfocenter.com/news/6416/updated-garnet-vm-for-nokia-n900/).
- **Availability today:** Access no longer offers it. [OSNews, 2017](https://www.osnews.com/story/29602/the-elusive-palm-os-55-garnet-emulator-for-windowslinux/) says copies are easy to find and calls their legality questionable. We have not found the N900 package file yet.
- [PalmDB: Garnet VM](https://palmdb.net/app/garnet-vm) has `gvm_dev_kit.zip` (21 MB, includes a Palm OS 5.5 ROM) with **Windows and Linux PC** binaries, not an N900 package.

## Other emulators

[PalmDB: emulators](https://palmdb.net/category/tools-emu) lists CloudPilot, Garnet VM, Mu (Palm m515), POSE, Palm Simulator, PalmDOSBox, PumpkinOS, StyleTap, TinyELF and uARM. The site treats its files as abandonware, to be used at one's own risk.

## PumpkinOS on the N900

[PumpkinOS](https://github.com/migueletto/PumpkinOS) (GPL v3) is a re-implementation of Palm OS, not an emulator of a device: **no ROM is needed**, and it runs 68k applications. It has its own 68k and ARM emulation inside.

Our changes are on top of upstream commit 9d2bdb4. They are also in our fork, branch [`n900`](https://github.com/n900-resurrection/PumpkinOS/tree/n900) (build script and notes in `n900/`). The fork stays thin; fixes are to be offered back upstream (not done yet).

It builds in the Workshop for armel, against glibc 2.5 and our SDL2 package (`/opt/sdl2`). The first changes needed (the later ones are described below):

- Compile as `gnu99` with `-D_GNU_SOURCE -DCLOCK_MONOTONIC_RAW=4`.
- Remove the `pthread_setname_np` call in `libpit/sys.c` (needs glibc 2.12).
- In `script/pumpkin.lua`: `width = 800`, `height = 480`, `software = true`, `fullscreen = true`. Without `software = true` it asks SDL for an accelerated renderer, gets none and exits without any message.

Result: the Launcher appears with the Command and Preferences applications (the Launcher window is 640x480 in the middle of the screen). The start-up warning "External ARM emulator not found" is harmless: the built-in ARM emulator is used.

Open:

- The first release build ended with a segmentation fault after about 10 to 30 seconds. The debug build ran 45 seconds without one. Cause unknown.
- The debug build is slow: opening Preferences took about 4 seconds.
- A third build (`-O2 -g -fno-strict-aliasing -fno-tree-vectorize -mno-unaligned-access`, debug output muted) ran 245 seconds and ended normally (exit code 0), so it may have fixed the crash; one run only. It did not feel faster than the debug build. The package uses these options.
- While idle it used about a quarter of the CPU, with the clock mostly at 250 MHz and no swapping. Pinning 600 MHz did not help: Preferences still took about 4 seconds.
- **Cause of the slow start (measured in the debug build):** `WinEraseWindow` in `libpumpkin/Window.c` needs 5.5 s to clear the 640x480 Launcher window. It draws every pixel through the generic `WinPutBitDisplay` path (window fields, clipping, dirty region for each pixel). The 320x320 Preferences window has a third of the pixels, which matches its 2 s gap in the log. Fixed by a fast path for solid horizontal lines (`fill_hline`): the erase went down from 5.5 s to 0.38 s (320x320: 0.23 s), debug build. The first `FntInitModule` also took 2.3 s once.
- The debug build also ended once with a segmentation fault (in about 25 s), so the crash is intermittent and not only a matter of optimisation.
- The Preferences window has no close button in its Date & Time panel and the N900 has no Home key, so a Ctrl + H shortcut was added to `liblsdl2.c` (works; Ctrl + Backspace is taken by the Maemo task switcher).
- Memory: one instance takes a large part of the 245 MB of RAM (PumpkinOS reserves a 64 MB heap of its own). Two instances at once made the phone freeze.
- A package with a menu icon is in [apps/pumpkinos](../apps/pumpkinos/README.md) (experimental); it is in the apt repository, as is `palmdb`.

### Portrait layout with the Graffiti area

Works, checked by screenshot: the classic Palm look with a 320x320 application area and the Graffiti pad and buttons below it, scaled by 1.5 to the 480x800 screen.

- Start script [pumpkin_n900_portrait.lua](https://github.com/n900-resurrection/PumpkinOS/blob/n900/script/pumpkin_n900_portrait.lua): `width = 320`, `height = 544`, `dia = true`, `fullrefresh = true` (without it the input area stays black after the screen rotates).
- [portrait.py](https://github.com/n900-resurrection/PumpkinOS/blob/n900/n900/portrait.py) sets the Hildon portrait properties on the window after it appears.
- Real use (speed with the full refresh, pen input, Graffiti) is not judged yet.
- Idea: choose the layout at start from the keyboard slide (closed: portrait with Graffiti; open: landscape). Switching while running would need more work.

### Installing Palm applications

Copy `.prc` files to `vfs/app_install` and restart PumpkinOS (they are installed at start). Installed this way: [Acid Freecell](https://palmdb.net/app/acid-freecell) (`AcidFreecell.prc`, has ARM code); its icon appears in the Launcher, but it does not run: both variants stop within a second with `Fatal Alert: Can't Find ADB` (the screen just stays white).

eReader 2.6.3 first stopped with `PinsDispatch selector 21 not mapped` (white, then black screen). After adding `SysGetOrientationTriggerState` to `emulation/pinstrap.c` it opens its welcome screen. The books of `eReader-samples.zip` were copied to `vfs/app_install`. A book from them (The Art of War) opened, slowly.

A fatal error in an application shows no dialog here: the screen stays blank and the process spins at 100 % CPU. The debug log names the error.

Also installed, icons appear, not tried yet: Pocket Tunes Deluxe 5.0.0 (with its Winamp skin and Ogg/WAV plugins), RealPlayer, Opera Mini 4.0.9800 (its page says it needs a Java VM, which is not installed).

![Launcher with the installed applications](../apps/pumpkinos/docs/portrait-apps.png)

[lite.palmdb.net/file/](http://lite.palmdb.net/file/) is a plain directory listing of the same categories, handy for simple downloading, but it has no HTTPS (an HTTPS request is redirected to HTTP). The files we took came from `https://palmdb.net/content/files/`, so the downloader should use HTTPS there.

[palmdb](https://github.com/n900-resurrection/palmdb) (submodule `apps/palmdb`) is the PalmDB downloader of [issue #19](https://github.com/n900-resurrection/nokia-n900-apps/issues/19): library, terminal tool `palmget` and the Hildon application `palmdb-hildon`.

## Questions

1. Which Palm applications are wanted? 68k programs suit PumpkinOS; Palm OS 5 ARM programs may work better in Garnet VM.
2. Is it worth looking for the N900 package of Garnet VM? It is closed software from an unofficial source and would be installed as root.
