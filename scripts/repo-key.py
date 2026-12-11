#!/usr/bin/env python3
"""The signing key of the apt repository. Runs on the HOST (not in the Workshop): the private key and its passphrase never enter it.

    repo-key.py create               make the key unless there is one (RSA 3072, 10 years, no e-mail), write the public key into the keyring package
    repo-key.py sign DIR             write DIR/Release.gpg (detached signature of DIR/Release) and check it
    repo-key.py passphrase           print the passphrase (to copy it into a password manager)
    repo-key.py backup FILE          write the private key (still locked by the passphrase) to FILE, mode 600

The private key lives outside git, in ~/.local/share/n900-repository/gnupg (N900_REPO_GNUPGHOME). The passphrase is kept in the keyring of the
desktop session (Secret Service, the one GNOME's "Passwords and Keys" shows); N900_REPO_PASSFILE replaces the keyring with a file (tests)."""
import getpass
import os
import secrets
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAME = "N900 Resurrection repository"
LABEL = "N900 apt repository signing key"
PUBLIC_DIR = os.environ.get("N900_REPO_PUBLIC_DIR") or os.path.join(ROOT, "apps", "n900-repository-keyring")
PUBLIC_KEY = os.path.join(PUBLIC_DIR, "n900-repository.gpg")
KEY_ID = os.path.join(PUBLIC_DIR, "n900-repository.keyid")


def gnupghome():
    return os.environ.get("N900_REPO_GNUPGHOME") or os.path.join(os.path.expanduser("~"), ".local", "share", "n900-repository", "gnupg")


def gpg(args, passphrase=None, check=True):
    cmd = ["gpg", "--homedir", gnupghome(), "--batch", "--no-tty"]
    if passphrase is not None:
        cmd += ["--pinentry-mode", "loopback", "--passphrase-fd", "0"]
    p = subprocess.run(cmd + args, input=None if passphrase is None else (passphrase + "\n").encode(), capture_output=True)
    if check and p.returncode:
        sys.exit("gpg failed: " + p.stderr.decode(errors="replace").strip())
    return p


def fingerprint():
    """The fingerprint of the repository key, None when there is none."""
    if not os.path.isdir(gnupghome()):
        return None
    out = gpg(["--list-secret-keys", "--with-colons"], check=False).stdout.decode(errors="replace")
    secret = False
    for line in out.splitlines():
        f = line.split(":")
        if f[0] == "sec":
            secret = True
        elif f[0] == "fpr" and secret:
            return f[9]
    return None


def _schema():
    import gi
    gi.require_version("Secret", "1")
    from gi.repository import Secret
    return Secret, Secret.Schema.new("org.n900resurrection.repository", Secret.SchemaFlags.NONE, {"fingerprint": Secret.SchemaAttributeType.STRING})


def store_passphrase(fpr, value):
    path = os.environ.get("N900_REPO_PASSFILE")
    if path:
        with os.fdopen(os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f:
            f.write(value)
        return
    Secret, schema = _schema()
    if not Secret.password_store_sync(schema, {"fingerprint": fpr}, Secret.COLLECTION_DEFAULT, LABEL, value, None):
        sys.exit("the passphrase could not be stored in the keyring")


def load_passphrase(fpr):
    path = os.environ.get("N900_REPO_PASSFILE")
    if path:
        try:
            with open(path) as f:
                return f.read()
        except OSError:
            return None
    try:
        Secret, schema = _schema()
        return Secret.password_lookup_sync(schema, {"fingerprint": fpr}, None)
    except Exception as e:                      # no desktop session (ssh): ask instead
        print("keyring not available: %s" % e, file=sys.stderr)
        return None


def passphrase_or_ask(fpr):
    value = load_passphrase(fpr)
    if value:
        return value
    if sys.stdin.isatty():
        return getpass.getpass("Passphrase of the repository key: ")
    sys.exit("no passphrase in the keyring and no terminal to ask on")


def new_passphrase():
    if sys.stdin.isatty():
        first = getpass.getpass("Passphrase for the new key (empty = make a random one): ")
        if first:
            if getpass.getpass("Again: ") != first:
                sys.exit("the passphrases differ")
            return first
    return secrets.token_urlsafe(32)


def export_public(fpr):
    os.makedirs(PUBLIC_DIR, exist_ok=True)
    data = gpg(["--export-options", "export-minimal", "--export", fpr]).stdout
    if not os.path.exists(PUBLIC_KEY) or open(PUBLIC_KEY, "rb").read() != data:
        with open(PUBLIC_KEY, "wb") as f:
            f.write(data)
    with open(KEY_ID, "w") as f:
        f.write(fpr[-8:] + "\n")


def create():
    fpr = fingerprint()
    if fpr:
        export_public(fpr)
        print("repository key %s exists" % fpr)
        return 0
    if os.path.exists(PUBLIC_KEY):
        sys.exit("%s exists but there is no private key in %s: restore the key from its backup, or delete the public key on purpose to make a NEW one "
                 "(every phone then needs the new keyring package)" % (PUBLIC_KEY, gnupghome()))
    os.makedirs(gnupghome(), mode=0o700, exist_ok=True)
    value = new_passphrase()
    gpg(["--quick-generate-key", NAME, "rsa3072", "sign", "10y"], passphrase=value)
    fpr = fingerprint()
    store_passphrase(fpr, value)
    export_public(fpr)
    print("new repository key %s\n  private: %s (outside git)\n  passphrase: in the keyring (make repo-key-backup shows how to copy both away)\n  public: %s"
          % (fpr, gnupghome(), PUBLIC_KEY))
    return 0


def sign(folder):
    fpr = fingerprint()
    if not fpr:
        sys.exit("no repository key: make repo-key")
    release, signature = os.path.join(folder, "Release"), os.path.join(folder, "Release.gpg")
    # SHA256 and a detached binary signature: what the gpgv 1.4 of the phone and its apt 0.7 understand (no InRelease there)
    gpg(["--yes", "--local-user", fpr, "--digest-algo", "SHA256", "--output", signature, "--detach-sign", release], passphrase=passphrase_or_ask(fpr))
    gpg(["--verify", signature, release])
    print("signed: %s (key %s)" % (signature, fpr[-8:]))
    return 0


def main(argv):
    if argv == ["create"]:
        return create()
    if len(argv) == 2 and argv[0] == "sign":
        return sign(argv[1])
    fpr = fingerprint()
    if argv == ["passphrase"] and fpr:
        print(passphrase_or_ask(fpr))
        return 0
    if len(argv) == 2 and argv[0] == "backup" and fpr:
        data = gpg(["--armor", "--export-secret-keys", fpr], passphrase=passphrase_or_ask(fpr)).stdout
        with os.fdopen(os.open(argv[1], os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "wb") as f:
            f.write(data)
        print("private key (locked by the passphrase) written to %s: put it into the password manager, then delete the file" % argv[1])
        return 0
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
