"""The settings: profiles (a model behind an address), the current one, the answer length. The file has mode 600 because it holds API keys."""
import json
import os

LENGTHS = ("short", "medium", "long")


def config_path():
    return os.environ.get("LLM_CONFIG") or os.path.join(os.path.expanduser("~"), ".config", "llm-chat", "config.json")


def data_dir():
    """Where the conversations are (one JSON file each)."""
    base = os.environ.get("LLM_DATA") or os.path.join(os.path.expanduser("~"), ".local", "share", "llm-chat")
    path = os.path.join(base, "chats")
    os.makedirs(path, exist_ok=True)
    return path


def export_dir():
    """TXT exports go where the file manager sees them: MyDocs on the phone, the home folder otherwise."""
    base = os.environ.get("LLM_EXPORT")
    if not base:
        docs = os.path.join(os.path.expanduser("~"), "MyDocs")
        base = os.path.join(docs, "LLMChat") if os.path.isdir(docs) else os.path.join(os.path.expanduser("~"), "llm-chat-export")
    os.makedirs(base, exist_ok=True)
    return base


def load(path=None):
    try:
        with open(path or config_path()) as f:
            cfg = json.load(f)
    except (OSError, ValueError):
        cfg = {}
    cfg.setdefault("profiles", [])
    cfg.setdefault("length", 1)
    cfg.setdefault("plain", True)
    return cfg


def save(cfg, path=None):
    path = path or config_path()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f:
        json.dump(cfg, f, indent=1)
    os.replace(tmp, path)


def current(cfg):
    """The profile in use: the one named in cfg["current"], else the first."""
    for p in cfg["profiles"]:
        if p["name"] == cfg.get("current"):
            return p
    return cfg["profiles"][0] if cfg["profiles"] else None


def put_profile(cfg, profile, old_name=None):
    """Add a profile or replace the one called old_name; it becomes the current one."""
    names = [p["name"] for p in cfg["profiles"]]
    if old_name in names:
        cfg["profiles"][names.index(old_name)] = profile
    elif profile["name"] in names:
        cfg["profiles"][names.index(profile["name"])] = profile
    else:
        cfg["profiles"].append(profile)
    cfg["current"] = profile["name"]


def remove_profile(cfg, name):
    cfg["profiles"] = [p for p in cfg["profiles"] if p["name"] != name]
    if cfg.get("current") == name:
        cfg.pop("current", None)
