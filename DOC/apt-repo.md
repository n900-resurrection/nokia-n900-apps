# Package repository (apt) for the N900

`make repo` builds the directory `n900-repository/` from the current `.deb` of every app (it runs `make debs` first, so everything
that is up to date is skipped). The directory is meant to become a separate git repository (a GitHub repository in the
`n900-resurrection` organisation); the main project only produces its content.

```
n900-repository/pool/main/<package>/<package>_<version>_armel.deb
n900-repository/dists/fremantle/main/binary-armel/Packages, Packages.gz
n900-repository/dists/fremantle/Release        (MD5Sum, SHA1, SHA256)
```
Script: [scripts/mkrepo.sh](../scripts/mkrepo.sh). One directory per package holds all its versions, only `.deb` files (sources stay in the main repository;
the layout follows the Maemo repositories, without the one-letter directories and the free/non-free split). `pool/` is **kept** between builds: a new `.deb` is added to it and older versions of
every package stay, so the user can go back (`apt-get install gpodder=2.20.3-2maemo2`); only `dists/` is regenerated, from all of `pool/`
(`dpkg-scanpackages -m` lists every version, apt installs the highest). Nothing is pruned for now; a package or an old version is removed by
deleting its file from `pool/main/<package>`. Whether to keep only the last few versions is to be decided later (size limit of GitHub Pages about 1 GB). The old apt of the phone reads only `Packages.gz` (no xz) and knows only MD5/SHA1,
so `Release` carries all three sums.

## Use on the phone
Put this into `/etc/apt/sources.list.d/n900.list`:
```
deb http://ADDRESS fremantle main
```
then `apt-get update` and `apt-get install quickjs`. The Application Manager lists the packages too. Verified on 2026-11-06 with the
repository served by `python3 -m http.server` from the PC (`apt-get update`, `apt-cache policy`, `apt-get install --force-yes camel-lite-ssl3`).

## Signing

`make repo` signs `dists/fremantle/Release` (`Release.gpg`, detached, SHA256) on the host with `scripts/repo-key.py`; when there is no key yet it makes one
(RSA 3072, 10 years, `N900 Resurrection repository`, no e-mail). The private key is in `~/.local/share/n900-repository/gnupg`, outside git, its
passphrase in the keyring of the desktop. Back both up once: `make repo-key-backup FILE=~/n900-repository-key.asc`, put the file and the passphrase into
a password manager, delete the file. Without the backup a lost disk means a new key and a new keyring package on every phone.

The public key is the package `n900-repository-keyring`. The first time it is installed without verification (`apt-get --force-yes install
n900-repository-keyring`). Tried with the apt 0.7.20 of the phone on a copy of the repository: with the key a signed list is accepted, a changed one is
refused (`BADSIG`), an unsigned one is only ignored as before; without the key apt warns `NO_PUBKEY` and still loads the list. Limit: this apt checks
only the MD5/SHA1 sums that `Release` lists.

## Known limits
- **Install with `apt-get` in a terminal, not with the Application Manager.** On the phone the Application Manager hangs (2026-11-07) while refreshing the
  lists and while preparing an installation ("Preparing installation, please wait", `apt-worker` idle, dpkg lock held, nothing installed). `apt-get update && apt-get upgrade`
  works. Investigation and fix: [TODO.md](../TODO.md).
- **No signature yet** (`Release.gpg` is missing: apt prints `Ign ... Release.gpg` and needs `--force-yes` to install). Plan: [issue n900-repository#1](https://github.com/n900-resurrection/n900-repository/issues/1).
- **HTTPS:** the apt of the phone speaks TLS 1.0 only, GitHub (Pages and raw) requires TLS 1.2. Solution: the package `apt-transport-curl`
  ([description](../apps/apt-transport-curl/README.md)), whose `https` method runs curl 8. Verified against an HTTPS server on the PC
  and against github.com; a real repository on GitHub Pages has not been tried yet. The first installation (bootstrap) is done by hand
  with `dpkg -i` or over HTTP.
- The version of a package follows `VERSION` and `REV` in `apps/<app>/Makefile`; raise `REV` to make an update visible to users.

## Verified on GitHub Pages (2026-11-06)
`https://n900-resurrection.github.io/n900-repository` (Pages from branch `main`): `apt-get update`, `apt-cache policy` and the download of a
package work on the phone through `apt-transport-curl` (TLS 1.3). The Application Manager catalogue can be added with
`n900-repository/n900-repository.install` (`[install]` with `catalogues` and `package`, a section with `name`, `uri`, `dist`, `components`).

## Epochs for packages that have the name of a community package (2026-11-14)
apt compares the **epoch** of a version first (`1:4.8.14` is greater than `4.8.33`, because a missing epoch is `0:`). The community repositories (Extras, Extras-testing, Extras-devel) carry packages of the same name as ours with an epoch `1:` (`mc 1:4.8.14-0maemo1`, `git 1:1.8.3.2-1-maemo3`, `openssh 1:5.1p1-6.maemo5`), so apt and the Fast Application Manager (which lists only Extras) took those old packages for the *newer* ones and offered them as an update (`mc` failed with `libncursesw5 ... not installable`; with extras-devel enabled a plain `apt-get upgrade` could replace ours). Checked with a comparison of the whole `pool/` against the indexes of the community repositories (the SDK index has none of our names).

Fix: `EPOCH ?= 1` in `apps/<app>/Makefile` (supported by `mk/app.mk` and `scripts/debpack.sh`; the file name of the `.deb` has no epoch, so `pool/` and `make repo` stay as they are) for **mc, git, openssh and smb** (`smb 3.5.6-maemo1` of extras-devel has no epoch, ours was only `0.1`), all as revision `1maemo2`: `1:4.8.33-1maemo2`, `1:2.56.0-1maemo2`, `1:10.6p2-1maemo2`, `1:0.1-1maemo2`. The epoch can never be dropped again; set it for a new package only when a package of that name exists in a community repository. Other packages of ours (htop3, sfeed, ranger, ...) have no namesake there. To use our repository in the Fast Application Manager add the line `deb https://n900-resurrection.github.io/n900-repository fremantle main` to its repositories (it keeps its own list in `/root/.fapman/repos.list`, not the system one).

## Packages of other authors (`scripts/external.conf`)
Some packages are built by their authors and published as `.deb` files in a GitHub release (for example MaeShare). They are not built here: the central index
`scripts/external.conf` has one line per package (one repository of the author, one package): `NAME REPO TAG ASSET SHA256 [license=..] [note=..]`.
`scripts/external-fetch.py` (`make external`, run by `make repo` too) downloads the asset from `https://github.com/REPO/releases/download/TAG/ASSET` into
`build/external/`, **verifies the SHA-256** (a release that was replaced later is refused) and the control fields (`Package` = NAME, `Architecture` armel), and
`mkrepo.sh` copies the file into `pool/main/NAME/` like our own packages, so the history of versions stays in the repository. Before a package is added: check its licence,
the maintainer scripts and the dependencies on a phone (`dpkg -i`, start it). To update a package, read the new release and change TAG, ASSET and SHA256; `make updates APP=NAME`
(a line with `ver=scripts/external.conf:...` in `scripts/upstream.conf`) tells that a newer release exists.
