"""Talking to a language model: streamed chat completions of two kinds of API.

  openai     OpenAI-compatible (/chat/completions): OpenAI, Z.AI, OpenRouter, Groq, a local Ollama or llama.cpp server, ...
  anthropic  Anthropic Messages API (/v1/messages)

A profile is a dict: name, kind, url (the base address), model, key (may be empty for a server on your own network).
Only the standard library: http.client with the TLS of the Python of the phone."""
import http.client
import json
import ssl
import threading
import urllib.parse

PRESETS = [
    {"label": "OpenAI", "kind": "openai", "url": "https://api.openai.com/v1", "model": "gpt-5-mini"},
    {"label": "Anthropic Claude", "kind": "anthropic", "url": "https://api.anthropic.com", "model": "claude-sonnet-5-5"},
    {"label": "Z.AI Coding Plan", "kind": "openai", "url": "https://api.z.ai/api/coding/paas/v4", "model": "glm-5.3-flash"},
    {"label": "Ollama on my network", "kind": "openai", "url": "http://192.168.1.10:11434/v1", "model": "llama3.2"},
    {"label": "Other (OpenAI-compatible)", "kind": "openai", "url": "https://", "model": ""},
]

# how long an answer should be: (instruction for the model, max tokens)
LENGTH_RULES = [
    ("Aim for about 80 words, usually two to four sentences.", 1024),
    ("Usually stay within 250 words.", 2048),
    ("Give explanations and examples as useful, aiming for up to 800 words.", 4096),
]

# The phone shows plain text only: no Markdown, tables, emoji (the fonts lack them).
PLAIN_POLICY = (
    "You are a helpful assistant in a compact text-only mobile chat. Reply in the user's language. "
    "Always answer only in plain text that this chat can display. Use short paragraphs, blank lines, "
    "and simple numbered or hyphen lists. Do not use Markdown headings or emphasis, backticks or "
    "code fences, tables, HTML, LaTeX, diagrams, ASCII art, box-drawing characters, emoji, or decorative symbols. "
    "When asked for an image, drawing, diagram, or table, explain it in words or a simple list. "
    "If code is needed, use plain indented text without formatting markers.")
PLAIN_SYSTEM = "You are a helpful assistant in a compact mobile chat. Reply in the user's language."


class LlmError(Exception):
    """A problem to show to the user (text without technical noise)."""


def system_prompt(plain, length):
    return (PLAIN_POLICY if plain else PLAIN_SYSTEM) + " " + LENGTH_RULES[max(0, min(length, 2))][0]


def max_tokens(length):
    return LENGTH_RULES[max(0, min(length, 2))][1]


def request_for(profile, messages, system, tokens):
    """(path, headers, body bytes) of a streamed request for the profile; messages are {"role", "content"} dicts without the system one."""
    base = urllib.parse.urlsplit(profile["url"]).path.rstrip("/")
    key = (profile.get("key") or "").strip()
    headers = {"Content-Type": "application/json", "Accept": "text/event-stream", "Accept-Encoding": "identity", "Connection": "close",
               "User-Agent": "llm-chat"}
    if profile["kind"] == "anthropic":
        path = base + "/v1/messages"
        headers["anthropic-version"] = "2023-06-01"
        if key:
            headers["x-api-key"] = key
        body = {"model": profile["model"], "max_tokens": tokens, "stream": True, "system": system, "messages": messages}
    else:
        path = (base or "/v1") + "/chat/completions"       # an address without a path (http://host:11434) means /v1, as in Ollama and llama.cpp
        if key:
            headers["Authorization"] = "Bearer " + key
        body = {"model": profile["model"], "max_tokens": tokens, "stream": True,
                "messages": [{"role": "system", "content": system}] + messages}
    return path, headers, json.dumps(body).encode()


def http_problem(status, body, profile):
    """A short explanation of an HTTP error status."""
    detail = ""
    try:
        data = json.loads(body.decode("utf-8", "replace"))
        err = data.get("error", data)
        detail = err.get("message", "") if isinstance(err, dict) else str(err)
    except (ValueError, AttributeError):
        detail = body.decode("utf-8", "replace").strip()[:200]
    who = profile.get("name", "the server")
    if status in (401, 403):
        text = "%s refused access (%d). Check the API key." % (who, status)
    elif status == 404:
        text = "%s: not found (404). Check the address (OpenAI-compatible ones end with /v1) and the model name." % who
    elif status == 429:
        text = "%s: rate limit or no credit left (429). Try again later." % who
    elif status in (400, 422):
        text = "%s rejected the request (%d). Check the model name." % (who, status)
    else:
        text = "%s returned HTTP %d." % (who, status)
    return text + (" " + detail[:200] if detail else "")


def sse_events(lines):
    """Server-sent events from an iterator of byte lines: yields (event name or "", data text)."""
    name, data = "", []
    for raw in lines:
        line = raw.rstrip(b"\r\n").decode("utf-8", "replace")
        if line == "":
            if data:
                yield name, "\n".join(data)
            name, data = "", []
        elif line.startswith(":"):
            continue
        elif line.startswith("event:"):
            name = line[6:].strip()
        elif line.startswith("data:"):
            data.append(line[5:].lstrip(" "))
    if data:
        yield name, "\n".join(data)


def parse_event(kind, name, data):
    """One event of the stream -> (text piece, finished, truncated). Raises LlmError for an error event."""
    if data.strip() == "[DONE]":
        return "", True, False
    try:
        obj = json.loads(data)
    except ValueError:
        return "", False, False
    if not isinstance(obj, dict):
        return "", False, False
    if obj.get("error") and kind == "openai":
        err = obj["error"]
        raise LlmError(err.get("message", "error") if isinstance(err, dict) else str(err))
    if kind == "anthropic":
        t = obj.get("type", name)
        if t == "error":
            raise LlmError((obj.get("error") or {}).get("message", "error"))
        if t == "content_block_delta":
            d = obj.get("delta") or {}
            return (d.get("text", "") if d.get("type") == "text_delta" else ""), False, False
        if t == "message_delta":
            return "", False, (obj.get("delta") or {}).get("stop_reason") == "max_tokens"
        if t == "message_stop":
            return "", True, False
        return "", False, False
    choices = obj.get("choices") or []
    if not choices:
        return "", False, False
    ch = choices[0]
    text = (ch.get("delta") or {}).get("content") or ""        # reasoning_content (the thinking of some models) is left out on purpose
    reason = ch.get("finish_reason")
    return text, False, reason == "length"


class Completion:
    """One streamed answer. run(on_text) blocks (use a thread), calls on_text(piece) for every piece and returns (text, truncated).
    cancel() from another thread stops it at once."""

    def __init__(self, profile, messages, system, tokens, timeout=60):
        self.profile, self.messages, self.system, self.tokens, self.timeout = profile, messages, system, tokens, timeout
        self._cancel = threading.Event()
        self._conn = None

    def cancel(self):
        self._cancel.set()
        c = self._conn
        if c is not None:
            try:
                if c.sock:
                    c.sock.shutdown(2)
            except OSError:
                pass

    def _connect(self):
        parts = urllib.parse.urlsplit(self.profile["url"])
        if parts.scheme == "https":
            return http.client.HTTPSConnection(parts.hostname, parts.port or 443, timeout=self.timeout, context=ssl.create_default_context())
        if parts.scheme == "http":
            return http.client.HTTPConnection(parts.hostname, parts.port or 80, timeout=self.timeout)
        raise LlmError("The address must start with http:// or https://.")

    def run(self, on_text=None):
        path, headers, body = request_for(self.profile, self.messages, self.system, self.tokens)
        text, truncated = [], False
        conn = self._conn = self._connect()
        try:
            try:
                conn.request("POST", path, body, headers)
                resp = conn.getresponse()
                if resp.status != 200:
                    raise LlmError(http_problem(resp.status, resp.read(4096), self.profile))
                for name, data in sse_events(iter(resp.readline, b"")):
                    piece, finished, cut = parse_event(self.profile["kind"], name, data)
                    truncated = truncated or cut
                    if piece:
                        text.append(piece)
                        if on_text:
                            on_text(piece)
                    if finished or self._cancel.is_set():
                        break
            except LlmError:
                raise
            except (OSError, http.client.HTTPException, ssl.SSLError) as e:
                if self._cancel.is_set():
                    return "".join(text), truncated
                raise LlmError("No connection to %s: %s" % (self.profile.get("name", "the server"), e.__class__.__name__ + " " + str(e)[:120]))
        finally:
            conn.close()
        return "".join(text), truncated
