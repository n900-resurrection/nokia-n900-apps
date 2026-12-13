# PumpkinOS

[PumpkinOS](https://github.com/migueletto/PumpkinOS) (GPL v3) is a re-implementation of Palm OS: it runs Palm applications and needs no ROM. This package builds
our [fork](https://github.com/n900-resurrection/PumpkinOS/tree/n900). **Experimental**: it sometimes crashes, and not every application runs.

```bash
make -C apps/pumpkinos deb       # build the package (needs the libsdl2 package: make sdl2)
make -C apps/pumpkinos install   # install it on the phone
make -C apps/pumpkinos test      # tests on the phone
```

## Try it on the PC

`hildon-run.sh` starts the ARM build in the [emulator](../../devkit/docs/emulator.md), without a phone. Good for behaviour (input, switching applications), not for speed.
Inside the Workshop, on a portrait screen with a window manager (without one the window does not fill the screen):

```sh
Xvfb :98 -screen 0 480x800x24 &
DISPLAY=:98 matchbox-window-manager -use_titlebar no -use_desktop_mode plain &
APP=pumpkinos DESKTOP=0 XDISPLAY=:98 scripts/hildon-run.sh
```

Screenshots with `import -window root`, taps and typing with `xdotool`, both with `DISPLAY=:98`. The Launcher takes about half a minute to appear.

## Use

- Start **PumpkinOS** from the menu. It opens in portrait with the Graffiti area; `pumpkinos --landscape` in a terminal gives the wide layout.
- Put `.prc` and `.pdb` files into `MyDocs/palm/`; they are installed at the next start. [palmget](../palmdb/README.md) does it from PalmDB. A file is installed again only when it changes; delete `~/.pumpkinos/installed` to install everything again.
- Ctrl+H or the house icon returns to the Launcher.
- Its data is in `/home/user/.pumpkinos` (delete it to start afresh). Removing the package keeps it.

Notes about the port and what runs: [DOC/palmos.md](../../DOC/palmos.md).

![The Launcher with a few installed applications](docs/portrait-apps.png)
