"""Device memory or memory card: where the downloaded files are, and moving them from one to the other.

A move is done in three steps, so that it can be interrupted at any time: the Mover copies (the originals stay and are still used), the caller
saves the new setting, delete_sources() removes the originals that have a complete copy."""
import os
import threading

CARD = os.environ.get("N900_CARD", "/media/mmc1")        # where Maemo mounts the microSD card
CHUNK = 256 * 1024
MARGIN = 10 * 1024 * 1024                                # space that stays free on the destination
PART = ".moving"


class Cancelled(Exception):
    pass


def card_present():
    return os.path.ismount(CARD)


def on_card(path):
    return path == CARD or path.startswith(CARD + os.sep)


def usable(path):
    """False for a folder on the card while the card is not mounted (writing there would fill the small root file system)."""
    return not on_card(path) or card_present()


def free_bytes(path):
    """The free space of the file system that has (or will have) this folder."""
    while not os.path.isdir(path) and os.path.dirname(path) != path:
        path = os.path.dirname(path)
    st = os.statvfs(path)
    return st.f_bavail * st.f_frsize


def tree(src, dst):
    """[(file below src, the same place below dst)]."""
    out = []
    for folder, _dirs, names in os.walk(src):
        for n in sorted(names):
            p = os.path.join(folder, n)
            if not n.endswith(PART):
                out.append((p, os.path.join(dst, os.path.relpath(p, src))))
    return out


def _copied(src, dst):
    try:
        a, b = os.stat(src), os.stat(dst)
    except OSError:
        return False
    return a.st_size == b.st_size and abs(a.st_mtime - b.st_mtime) <= 2        # vfat keeps the time in steps of 2 s


def size_of(pairs):
    return sum(os.path.getsize(s) for s, _d in pairs if os.path.exists(s))


class Mover:
    """Copy the pairs in a thread; poll() -> (finished, fraction 0..1, error text or None). error "cancelled" after cancel()."""

    def __init__(self, pairs):
        self.pairs = list(pairs)
        self.total = size_of(self.pairs) or 1
        self.done = 0
        self.error = None
        self.finished = False
        self._cancel = threading.Event()
        self._thread = threading.Thread(target=self._run, daemon=True)
        self._thread.start()

    def cancel(self):
        self._cancel.set()

    def join(self, timeout=None):
        self._thread.join(timeout)

    def poll(self):
        return self.finished, min(1.0, self.done / self.total), self.error

    def _run(self):
        try:
            todo = [(s, d) for s, d in self.pairs if not _copied(s, d)]
            need = size_of(todo)
            if todo and need + MARGIN > free_bytes(os.path.dirname(todo[0][1])):
                raise OSError("not enough free space (%d MB needed)" % ((need + MARGIN) // 1048576 + 1))
            self.done = self.total - need if need < self.total else 0
            for s, d in todo:
                self._copy(s, d)
        except Cancelled:
            self.error = "cancelled"
        except OSError as e:
            self.error = str(e)
        self.finished = True

    def _copy(self, src, dst):
        if not usable(dst) or not usable(src):
            raise OSError("the memory card is not available")
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        st = os.stat(src)
        part = dst + PART
        try:
            with open(src, "rb") as a, open(part, "wb") as b:
                while True:
                    if self._cancel.is_set():
                        raise Cancelled()
                    data = a.read(CHUNK)
                    if not data:
                        break
                    b.write(data)
                    self.done += len(data)
                b.flush()
                os.fsync(b.fileno())
            os.replace(part, dst)
            try:
                os.utime(dst, (st.st_atime, st.st_mtime))        # the pruning of a cache goes by the time
            except OSError:
                pass
        finally:
            if os.path.exists(part):
                os.remove(part)


def delete_sources(pairs, stop):
    """Remove the originals that have a complete copy, and the folders below stop that became empty. Returns how many files were removed."""
    n, folders = 0, set()
    for s, d in pairs:
        if os.path.realpath(s) != os.path.realpath(d) and _copied(s, d):
            try:
                os.remove(s)
            except OSError:
                continue
            n += 1
            folder = os.path.dirname(s)
            while folder.startswith(stop.rstrip(os.sep) + os.sep):
                folders.add(folder)
                folder = os.path.dirname(folder)
    for folder in sorted(folders, key=len, reverse=True):
        try:
            os.rmdir(folder)                                   # fails (and stays) when something else is in it
        except OSError:
            pass
    return n
