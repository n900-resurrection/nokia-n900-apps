# Games to port to the N900 (research, 2026-11-23)

It starts from a list made by another tool (the text was pasted into the conversation) and from what our build can do (Maemo 5, a GCC 13 cross compiler, glibc 2.5 with shims, `maemo-g++`
for C++17, SDL 1.2 in the sysroot, GTK 2.14/Hildon, ncurses 5.7). **None of it was built or tried then.** What I could not verify is marked **check**
(web search gave no reliable sources, so the statements about the SDL versions of the projects are from memory).

## What holds for the phone and our environment (and the pasted text misses)

- **We had no SDL 2.** The sysroot had only SDL 1.2.13 (`libsdl1.2-dev`); `SDL_mixer`, `SDL_image` and `SDL_ttf` 1.2 are in the SDK index, not yet in our mirror
  (they are added on first use, see `make sysroot`). Most current versions of games want SDL 2: **either an older release on SDL 1.2, or first a separate
  piece of work, "SDL 2 for Maemo 5"** (X11 and a software renderer without GLES; the item about Neverball in `TODO.md` names the same obstacle).
- **The SDK has no `libvorbis`, `libogg`, `physfs`, `lua`, `boost`, `openal`, nor EGL/GLES headers** (checked in the index: `fetch_sysroot.py --list`). Games with Vorbis music,
  Lua scripts or GLES have to build those dependencies themselves (like the other applications in `build/deps`); GLES headers would come from Nokia's catalogue (see Neverball).
- **Already existing for Maemo 5** (from `TODO.md` and the Maemo wiki): `openttd`, `openjazz`, `wolf3d`, `opendune`, `frogatto`, `scummvm`, `freeciv`, `supertux`, `fheroes2`,
  `prboom`, `quake2`, `wesnoth` (1.6.x), roguelikes from extras-devel. Porting old ones makes sense only for a newer version or for dependencies that
  cannot be installed any more; games nobody has built come first.
- **GLES on the phone is 1.1/2.0 through the PowerVR SGX**, but without headers in the sysroot and without SDL 2 the 3D games cannot be built; so they are further down.

## Corrections of the pasted list

| Claim | Fact |
|---|---|
| QuakeSpasm has a software renderer | It does not, it is OpenGL only. The software one is **TyrQuake** (SW and GL) or `sdlquake`. Quake 1 also only makes sense with GLES. |
| ioquake3 / OpenArena on the N900 | Unrealistic: 256 MB RAM, ~10 MB free, Cortex-A8 600 MHz. Leave out. |
| Chocolate Doom / PrBoom+ | Chocolate Doom 2.x is the last on SDL 1.2, from 3.0 (2017) SDL 2. PrBoom+ just check. `prboom` already exists for Maemo 5. |
| NXEngine-evo | Wants SDL 2 (+ `SDL_ttf`, `SDL_mixer`, libpng, libjpeg). The original **NXEngine** (SDL 1.2) is the better first step. |
| Abuse "public domain" | The sources of the SDL port are public domain/GPL2/WTFPL (according to packagers), the shareware data are free; the SDL 2 branch is a fork, the original (0.8) is SDL 1.2. Read the licences in `COPYING`. |
| DevilutionX "wants SDL 2" | It has `-DUSE_SDL1=ON` (SDL 1.2 for weak consoles), but without scaling and full screen. **Check** upstream, not only a fork. |
| OpenLara "runs on the GBA" | Only its own GBA port runs there; the SDL 2/GLES 2 version wants EGL and the data of the original. Hard. |
| ScummVM / OpenTTD: SDL 1.2 | Could not confirm from which version SDL 1.2 was dropped (for OpenTTD and ScummVM it is from memory and forums). **Check** in `configure`/CMake before working. |

## Priority: games nobody has built for Maemo 5 come first

Decided 2026-11-23. There is no complete list of Maemo 5 packages (Extras, extras-devel, Garage), so for every game the maemo.org wiki and forums ("<game> maemo",
"<game> n900") and the repository indexes are searched **before the work**. According to what I found or did not find:
- **A. Nobody has built it (not found, check):** DevilutionX, NXEngine-evo, CorsixTH, OpenLara, Brogue CE, C-Dogs SDL, Abuse, Simon Tatham's Puzzles, Chocolate Doom 3, TyrQuake.
- **B. An old version already exists (an own build makes sense only for a newer version):** ScummVM, OpenTTD, fheroes2, prboom, Wesnoth, supertux, wolf3d, quake2, NetHack and other roguelikes from extras-devel.
Order of work: **SDL 2** (opens the whole group A except the games that do not need it) → games of group A by risk (table below) → B.

## Candidates, from the cheapest

| # | Game | Dependencies and data | Licence | Estimate | Note |
|---|---|---|---|---|---|
| 1 ✓ | **Simon Tatham's Puzzles** (~40 logic games; **done 2026-11-23, `apps/sgt-puzzles`**, the GTK 2 front end works, it only needed shims for `tgmath.h`, `GDK_KEY_*` and `gtk_widget_set_can_default`) | C, **GTK 2** (we have 2.14), CMake, `halibut` only for the documentation (not needed) | MIT | small | Needs neither SDL nor data. The GTK 2 front end is upstream (**check** that the new CMake can still use it). Touch = a mouse click; replace the right button with the keyboard or a long press. Can be wrapped as a Hildon window. |
| 2 | **NetHack 3.7**, **Angband 4.2**, **Brogue CE** (**done 2026-11-23, `apps/brogue-ce`**: SDL 2 and terminal in one program, `--no-gpu`; the older Brogue 1.7 over libtcod ran on the N900 according to the forum) | C, ncurses 5.7 (we have it) | NGPL / GPL2 / AGPL | small | An 80×24 terminal with a physical keyboard is ideal for a roguelike. NetHack and Angband were in extras-devel already (old versions). Brogue CE: check the build option without SDL (`TERMINAL=YES`). DCSS is heavy (C++, Lua, SQLite), later. |
| 3 | **Abuse** (SDL 1.2 branch 0.8) | C++, SDL 1.2, `SDL_mixer`; the shareware data are free | PD / GPL | medium | Without SDL 2. Check whether the older 0.8 source builds with GCC 13 (C++ of the year 2000). |
| 4 | **NXEngine** (original, SDL 1.2) | C++, SDL 1.2, `SDL_mixer`; **the player supplies the game Cave Story (freeware)** | GPL | medium | NXEngine-evo waits for SDL 2. The least risk among the action games. |
| 5 | **C-Dogs SDL** (older branch on SDL 1.2) | C, SDL 1.2, `SDL_mixer` | GPL2 | medium | Newer versions want SDL 2: **check** which series still works on SDL 1.2. |
| 6 | **Commander Genius** (Keen 1–6, older series) | C++, SDL 1.2 | GPL2 | medium | 3.x is SDL 2 (**check**). Data: the shareware Keen 1 is free. |
| 7 | **ScummVM** newer than the Maemo 5 version | C++11, SDL 1.2 (**check**) | GPL2 | large | Exists already (old), worthwhile only for more engines and games. Free: *Beneath a Steel Sky*, *Flight of the Amazon Queen*. The binary is big, `/opt` has only 57 MB, install into `/home/opt`. |
| 8 | **OpenTTD** newer | C++, SDL 1.2 (**check**), OpenGFX/OpenSFX (free) | GPL2 | large | Exists already (`openttd`). |
| 9 | **DevilutionX** | C++20, `-DUSE_SDL1=ON`, data from Diablo (the shareware `spawn.mpq` is free) | check | large | RAM is at the limit, **check** the size at run time. |

## SDL 2 for Maemo 5: trial of 2026-11-23 (it works)

SDL 2.30.11 built with `scripts/maemo-gcc` against the sysroot (static library, 9.8 MB, without GL/GLES/Vulkan/joystick/D-Bus/udev) and a small program ran it
in the emulator (qemu-user + Xvfb 800×480×16, glibc 2.5 from the sysroot): `video=x11`, window 800×480, window surface `RGB565`, drawing and `SDL_UpdateWindowSurface` work.
What was found on the way:
- **Joystick:** the headers of kernel 2.6.28 do not have `input_absinfo.resolution`, so it was off at first. Games initialise it, though (Abuse ends with "SDL not built with joystick support"), so it is on and the single use of `resolution` in the source is replaced by zero (`apps/sdl2/build.sh`).
- **Sound was not verified at that point:** only the `dummy` driver was built (the ALSA and PulseAudio headers were not in our sysroot; `libasound2-dev` and `libpulse-dev` 0.9.15 are in the SDK index and get added to the mirror). SDL 1.2 sound works on the phone, so ALSA (`default`) or PulseAudio is to be tried there.
- **X11 is loaded at run time** (`x11(dynamic)`); the optional extensions (XRandr, Xcursor, XInput2) can be switched off or taken from the `-dev` packages of the SDK.
- In the emulator `LC_ALL=C` is needed (as with the other programs).
- **Left for the phone:** full screen under hildon-desktop (`_NET_WM_STATE_FULLSCREEN`), input from keyboard and touch, real speed (the window surface is direct, `SDL_Renderer` adds a copy: measure on the Cortex-A8) and sound.
- Packaging: SDL 2 and `SDL2_mixer/image/ttf` as our own package (`/opt/sdl2`) or statically in every game (like the other applications); this does not solve GLES (Neverball and OpenLara would need EGL).

**Done (2026-11-23): `apps/sdl2`**, package `libsdl2` 2.30.11-1maemo1 (487 kB, `/opt/sdl2/lib`, highest glibc symbol 2.4): video drivers x11, offscreen, dummy; audio ALSA, PulseAudio, dummy;
the tool `sdl2-info` (`--window` draws, `--beep` plays a tone); 8 tests in the emulator (`make emu-test APP=sdl2`), an 800×480 RGB565 window under Xvfb. The headers for building games are in `build/out/sdl2-<version>/root/opt/sdl2`
(`MAEMO_DEPS`, `-Wl,-rpath,/opt/sdl2/lib`). Also done: `apps/sdl2-image` 2.8.8 (PNG/JPEG through stb_image, GIF, BMP, XPM, LBM, QOI, XCF; without TIFF, WebP, AVIF, JXL, SVG), `apps/sdl2-mixer` 2.8.1 (WAV, AIFF, VOC, Ogg through stb_vorbis, MP3 through minimp3,
FLAC through dr_flac; without MOD, MIDI, Opus, WavPack) and `apps/sdl2-ttf` 2.24.0 (FreeType from the tarball, without HarfBuzz), all without foreign libraries and with `-Wl,-rpath,/opt/sdl2/lib`; the packages `libsdl2-image/-mixer/-ttf` depend on `libsdl2 (>= 2.30)`.
Tried in the emulator: loading PNG and JPG, WAV and the initialisation of Ogg/MP3/FLAC (dummy audio), text with Czech diacritics. Left: a trial on the phone and possibly MIDI (timidity + a sound font, or fluidsynth).

## Waiting for "SDL 2 for Maemo 5" (one piece of work unlocks several games)

NXEngine-evo, OpenLara, fheroes2 (current), Chocolate Doom 3, CorsixTH, DevilutionX (without `USE_SDL1`), Neverball 1.6, Wesnoth ≥ 1.15 (which also needs Boost and a lot of RAM).
Task: SDL 2.0.x, X11 video driver and software renderer, ALSA/PulseAudio sound, shims for glibc 2.5; check against `apps/vlak` and `apps/nplay`.

## Not recommended

- **ioquake3 / OpenArena / EDuke32 (Polymost)**: performance and memory.
- **Hedgewars** (Haskell + Free Pascal), **Warmux** (abandoned, many libraries), **Stratagus/Wargus** (Lua, tolua++, conversion of the Warcraft II data), **VCMI**.
- **OpenXcom** is done on the second computer (it is recorded there); the player supplies the data of the original.

## A note on data

Deliver nothing that is someone's copyrighted work: the packages contain only the engine, the player adds the data (Doom: Freedoom, Keen: shareware, Cave Story: freeware, Diablo: shareware or the own disc).
