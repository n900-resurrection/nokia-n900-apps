# PumpkinOS

[PumpkinOS](https://github.com/migueletto/PumpkinOS) (GPL v3) is a re-implementation of Palm OS: it runs Palm applications and needs no ROM. This package builds
our [fork](https://github.com/n900-resurrection/PumpkinOS/tree/n900). **Experimental**: it sometimes crashes, and not every application runs.

```bash
make -C apps/pumpkinos deb       # build the package (needs the libsdl2 package: make sdl2)
make -C apps/pumpkinos install   # install it on the phone
make -C apps/pumpkinos test      # tests on the phone
```

## Use

- Start **PumpkinOS** from the menu. It opens in portrait with the Graffiti area; `pumpkinos --landscape` in a terminal gives the wide layout.
- Put `.prc` and `.pdb` files into `MyDocs/palm/`; they are installed at the next start. [palmget](../palmdb/README.md) does it from PalmDB.
- Ctrl+H or the house icon returns to the Launcher.
- Its data is in `/home/user/.pumpkinos` (delete it to start afresh). Removing the package keeps it.

Notes about the port and what runs: [DOC/palmos.md](../../DOC/palmos.md).

![The Launcher with a few installed applications](docs/portrait-apps.png)
