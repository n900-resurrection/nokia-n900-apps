"""Conversations: one JSON file each (title, turns, the draft that was not sent), the context sent to the model, the TXT export."""
import json
import os
import re
import time
import uuid

CONTEXT_CHARS = 16000          # how much of the earlier talk goes with a question
CONTEXT_TURNS = 8
TITLE_CHARS = 40


class Chat:
    def __init__(self, cid=None):
        self.id = cid or time.strftime("%Y%m%d-%H%M%S-") + uuid.uuid4().hex[:4]
        self.turns = []              # {"q": text, "a": text, "truncated": bool, "model": name}
        self.draft = ""
        self.modified = time.time()

    @property
    def title(self):
        for t in self.turns:
            line = " ".join(t["q"].split())
            return line if len(line) <= TITLE_CHARS else line[:TITLE_CHARS - 1] + "…"
        d = " ".join(self.draft.split())
        return d[:TITLE_CHARS] if d else "New chat"

    def to_dict(self):
        return {"id": self.id, "turns": self.turns, "draft": self.draft, "modified": self.modified}


def valid_id(cid):
    return bool(re.fullmatch(r"[0-9A-Za-z-]{1,40}", cid or ""))


class Store:
    def __init__(self, folder):
        self.folder = folder
        os.makedirs(folder, exist_ok=True)

    def path(self, cid):
        if not valid_id(cid):
            raise ValueError("bad chat id")
        return os.path.join(self.folder, cid + ".json")

    def save(self, chat):
        chat.modified = time.time()
        if not chat.turns and not chat.draft.strip():          # an empty chat is not kept
            self.delete(chat.id)
            return
        path = self.path(chat.id)
        tmp = path + ".tmp"
        fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w") as f:
            json.dump(chat.to_dict(), f, ensure_ascii=False)
        os.replace(tmp, path)

    def load(self, cid):
        try:
            with open(self.path(cid)) as f:
                d = json.load(f)
        except (OSError, ValueError):
            return None
        chat = Chat(cid)
        chat.turns = [t for t in d.get("turns", []) if isinstance(t, dict) and "q" in t and "a" in t]
        chat.draft = d.get("draft", "")
        chat.modified = d.get("modified", 0)
        return chat

    def delete(self, cid):
        try:
            os.remove(self.path(cid))
        except OSError:
            pass

    def list(self):
        """Newest first."""
        chats = []
        for name in os.listdir(self.folder):
            if name.endswith(".json"):
                c = self.load(name[:-5])
                if c:
                    chats.append(c)
        chats.sort(key=lambda c: c.modified, reverse=True)
        return chats


def build_messages(chat, question):
    """The messages for the model: the last turns that fit the budget, then the new question."""
    first = len(chat.turns)
    budget = CONTEXT_CHARS - len(question)
    while first > 0 and len(chat.turns) - first < CONTEXT_TURNS:
        t = chat.turns[first - 1]
        budget -= len(t["q"]) + len(t["a"])
        if budget < 0:
            break
        first -= 1
    msgs = []
    for t in chat.turns[first:]:
        msgs.append({"role": "user", "content": t["q"]})
        msgs.append({"role": "assistant", "content": t["a"]})
    msgs.append({"role": "user", "content": question})
    return msgs


def transcript(chat):
    """The conversation as plain text (what the window shows and the export writes)."""
    out = []
    for t in chat.turns:
        out.append("» " + t["q"].strip())
        out.append(t["a"].strip() + (" […]" if t.get("truncated") else ""))
    return "\n\n".join(out)


def export_txt(chat, folder):
    """Write the conversation to folder/<title>.txt; returns the path."""
    os.makedirs(folder, exist_ok=True)
    name = re.sub(r"[^\w.-]+", "_", chat.title, flags=re.UNICODE).strip("_.") or "chat"
    path = os.path.join(folder, "%s-%s.txt" % (time.strftime("%Y%m%d", time.localtime(chat.modified)), name))
    with open(path, "w", encoding="utf-8") as f:
        f.write(transcript(chat) + "\n")
    return path
