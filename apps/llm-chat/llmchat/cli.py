"""llm-cli: the terminal side of llm-chat (same profiles and conversations as the window)."""
import argparse
import getpass
import os
import sys
import time

from llmchat import __version__, config
from llmchat.chats import Chat, Store, export_txt, transcript
from llmchat.guicore import Reply
from llmchat.providers import PRESETS, LlmError

KINDS = ("openai", "anthropic")


def _out(text):
    sys.stdout.write(text)
    sys.stdout.flush()


def _profile(cfg, name=None):
    if name:
        for p in cfg["profiles"]:
            if p["name"] == name:
                return p
        raise LlmError("No profile called %s (llm-cli profiles)." % name)
    p = config.current(cfg)
    if not p:
        raise LlmError("No profile yet. Add one: llm-cli add NAME --preset openai|anthropic|zai|ollama (llm-cli presets), or --kind, --url and --model.")
    return p


def cmd_presets(args, cfg):
    for i, p in enumerate(PRESETS):
        _out("%-10s %-26s %-10s %s  %s\n" % (("openai", "anthropic", "zai", "ollama", "other")[i], p["label"], p["kind"], p["url"], p["model"]))


def cmd_add(args, cfg):
    names = ("openai", "anthropic", "zai", "ollama", "other")
    base = dict(PRESETS[names.index(args.preset)]) if args.preset else {}
    p = {"name": args.name, "kind": args.kind or base.get("kind", "openai"),
         "url": args.url or base.get("url", ""), "model": args.model or base.get("model", ""), "key": ""}
    if not p["url"] or not p["model"] or p["kind"] not in KINDS:
        raise LlmError("A profile needs --kind (openai or anthropic), --url and --model, or a --preset.")
    key = os.environ.get("LLM_KEY")
    if key is None and not args.no_key:
        key = getpass.getpass("API key for %s (empty for none): " % p["name"]) if sys.stdin.isatty() else sys.stdin.readline().strip()
    p["key"] = (key or "").strip()
    config.put_profile(cfg, p)
    config.save(cfg)
    _out("Profile %s saved and in use.\n" % p["name"])


def cmd_profiles(args, cfg):
    cur = config.current(cfg)
    for p in cfg["profiles"]:
        _out("%s %-14s %-9s %s  %s%s\n" % ("*" if p is cur else " ", p["name"], p["kind"], p["url"], p["model"], "" if p.get("key") else "  (no key)"))
    if not cfg["profiles"]:
        _out("No profiles. Add one with: llm-cli add NAME --preset openai\n")


def cmd_use(args, cfg):
    p = _profile(cfg, args.name)
    cfg["current"] = p["name"]
    config.save(cfg)
    _out("Using %s.\n" % p["name"])


def cmd_rmprofile(args, cfg):
    _profile(cfg, args.name)
    config.remove_profile(cfg, args.name)
    config.save(cfg)


def _ask(chat, store, cfg, profile, question):
    reply = Reply(profile, chat, question, cfg["length"], cfg["plain"])
    try:
        while not reply.done:
            new, _d = reply.poll()
            _out(new)
            time.sleep(0.03)
        new, _d = reply.poll()
        _out(new)
    except KeyboardInterrupt:
        reply.cancel()
        _out("\n[cancelled]\n")
        return False
    _out("\n")
    if reply.error:
        raise LlmError(reply.error)
    chat.turns.append({"q": question, "a": reply.text, "truncated": reply.truncated, "model": profile["name"]})
    chat.draft = ""
    store.save(chat)
    return True


def cmd_ask(args, cfg):
    store = Store(config.data_dir())
    chat = (store.load(args.chat) if args.chat else None) or Chat()
    _ask(chat, store, cfg, _profile(cfg, args.profile), " ".join(args.question))
    if not args.chat:
        _out("(conversation %s)\n" % chat.id)


def cmd_chat(args, cfg):
    store = Store(config.data_dir())
    chat = (store.load(args.chat) if args.chat else None) or Chat()
    p = _profile(cfg, args.profile)
    if chat.turns:
        _out(transcript(chat) + "\n\n")
    _out("%s (%s). An empty line or Ctrl+D ends.\n" % (p["name"], p["model"]))
    while True:
        try:
            q = input("» ").strip()
        except EOFError:
            break
        if not q:
            break
        try:
            _ask(chat, store, cfg, p, q)
        except LlmError as e:
            _out("%s\n" % e)
    _out("(conversation %s)\n" % chat.id)


def cmd_ls(args, cfg):
    for c in Store(config.data_dir()).list():
        _out("%s  %3d  %s\n" % (c.id, len(c.turns), c.title))


def cmd_show(args, cfg):
    c = Store(config.data_dir()).load(args.chat)
    if not c:
        raise LlmError("No such conversation.")
    _out(transcript(c) + "\n")


def cmd_export(args, cfg):
    c = Store(config.data_dir()).load(args.chat)
    if not c:
        raise LlmError("No such conversation.")
    _out(export_txt(c, args.to or config.export_dir()) + "\n")


def cmd_rm(args, cfg):
    Store(config.data_dir()).delete(args.chat)


def cmd_set(args, cfg):
    if args.length:
        cfg["length"] = config.LENGTHS.index(args.length)
    if args.plain:
        cfg["plain"] = args.plain == "on"
    config.save(cfg)
    _out("length: %s, plain text: %s\n" % (config.LENGTHS[cfg["length"]], "on" if cfg["plain"] else "off"))


def build_parser():
    ap = argparse.ArgumentParser(prog="llm-cli", description="Chat with a language model (OpenAI-compatible APIs and Anthropic).")
    ap.add_argument("--version", action="version", version="llm-cli " + __version__)
    sub = ap.add_subparsers(dest="cmd")

    def add(name, fn, help_):
        p = sub.add_parser(name, help=help_)
        p.set_defaults(fn=fn)
        return p
    add("presets", cmd_presets, "the ready-made provider settings")
    p = add("add", cmd_add, "add a profile (the key is asked for, or LLM_KEY, or the first line of stdin)")
    p.add_argument("name")
    p.add_argument("--preset", choices=("openai", "anthropic", "zai", "ollama", "other"))
    p.add_argument("--kind", choices=KINDS)
    p.add_argument("--url")
    p.add_argument("--model")
    p.add_argument("--no-key", action="store_true", help="a server on your own network that needs no key")
    add("profiles", cmd_profiles, "list the profiles")
    p = add("use", cmd_use, "choose the profile")
    p.add_argument("name")
    p = add("rmprofile", cmd_rmprofile, "delete a profile")
    p.add_argument("name")
    p = add("ask", cmd_ask, "one question (a new conversation, or --chat ID to go on)")
    p.add_argument("question", nargs="+")
    p.add_argument("--chat")
    p.add_argument("--profile")
    p = add("chat", cmd_chat, "talk in the terminal")
    p.add_argument("--chat")
    p.add_argument("--profile")
    add("ls", cmd_ls, "list the conversations")
    p = add("show", cmd_show, "print a conversation")
    p.add_argument("chat")
    p = add("export", cmd_export, "save a conversation as a TXT file")
    p.add_argument("chat")
    p.add_argument("--to", help="folder (default: MyDocs/LLMChat)")
    p = add("rm", cmd_rm, "delete a conversation")
    p.add_argument("chat")
    p = add("set", cmd_set, "answer length and plain text")
    p.add_argument("--length", choices=config.LENGTHS)
    p.add_argument("--plain", choices=("on", "off"))
    return ap


def main(argv=None):
    ap = build_parser()
    args = ap.parse_args(argv)
    if not getattr(args, "fn", None):
        ap.print_help()
        return 0
    try:
        args.fn(args, config.load())
    except LlmError as e:
        sys.stderr.write("llm-cli: %s\n" % e)
        return 1
    return 0
