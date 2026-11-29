import contextlib
import io
import os
import shutil
import sys
import tempfile
import time
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fakeserver import KEY, PIECES, Fake  # noqa: E402
from llmchat import chats, cli, config, providers  # noqa: E402
from llmchat.guicore import Reply  # noqa: E402


def tempdir(test):
    d = tempfile.mkdtemp(prefix="llm-")
    test.addCleanup(shutil.rmtree, d, True)
    return d


def profile(fake, kind="openai", key=KEY):
    return {"name": "fake", "kind": kind, "url": fake.url + ("" if kind == "anthropic" else "/v1"), "model": "m-1", "key": key}


class Sse(unittest.TestCase):
    def test_events_and_comments(self):
        lines = [b": hi\n", b"event: a\n", b"data: 1\n", b"data: 2\n", b"\n", b"data: x\n"]
        self.assertEqual(list(providers.sse_events(iter(lines))), [("a", "1\n2"), ("", "x")])

    def test_openai_piece_and_reasoning(self):
        self.assertEqual(providers.parse_event("openai", "", '{"choices":[{"delta":{"content":"ab"}}]}'), ("ab", False, False))
        self.assertEqual(providers.parse_event("openai", "", '{"choices":[{"delta":{"reasoning_content":"hmm"}}]}'), ("", False, False))
        self.assertEqual(providers.parse_event("openai", "", '{"choices":[{"delta":{},"finish_reason":"length"}]}'), ("", False, True))
        self.assertEqual(providers.parse_event("openai", "", "[DONE]"), ("", True, False))

    def test_anthropic_events(self):
        d = '{"type":"content_block_delta","delta":{"type":"text_delta","text":"x"}}'
        self.assertEqual(providers.parse_event("anthropic", "content_block_delta", d), ("x", False, False))
        self.assertEqual(providers.parse_event("anthropic", "", '{"type":"message_delta","delta":{"stop_reason":"max_tokens"}}'), ("", False, True))
        with self.assertRaises(providers.LlmError):
            providers.parse_event("anthropic", "", '{"type":"error","error":{"message":"overloaded"}}')

    def test_error_event_in_openai_stream(self):
        with self.assertRaises(providers.LlmError):
            providers.parse_event("openai", "", '{"error":{"message":"quota"}}')


class Request(unittest.TestCase):
    def test_openai_request(self):
        path, headers, body = providers.request_for({"kind": "openai", "url": "https://x.example/v1/", "model": "m", "key": " k "}, [{"role": "user", "content": "q"}], "sys", 100)
        self.assertEqual(path, "/v1/chat/completions")
        self.assertEqual(headers["Authorization"], "Bearer k")
        import json
        b = json.loads(body)
        self.assertEqual(b["messages"][0], {"role": "system", "content": "sys"})
        self.assertTrue(b["stream"])

    def test_address_without_path_means_v1(self):
        path, _h, _b = providers.request_for({"kind": "openai", "url": "http://192.168.1.84:11434", "model": "m", "key": ""}, [], "s", 1)
        self.assertEqual(path, "/v1/chat/completions")

    def test_anthropic_request(self):
        path, headers, body = providers.request_for({"kind": "anthropic", "url": "https://api.anthropic.com", "model": "m", "key": "k"}, [{"role": "user", "content": "q"}], "sys", 100)
        self.assertEqual(path, "/v1/messages")
        self.assertEqual(headers["x-api-key"], "k")
        self.assertIn("anthropic-version", headers)
        import json
        self.assertEqual(json.loads(body)["system"], "sys")

    def test_no_key_no_header(self):
        _p, headers, _b = providers.request_for({"kind": "openai", "url": "http://h/v1", "model": "m", "key": ""}, [], "s", 1)
        self.assertNotIn("Authorization", headers)

    def test_system_prompt_and_length(self):
        self.assertIn("plain text", providers.system_prompt(True, 0))
        self.assertNotIn("Markdown", providers.system_prompt(False, 2))
        self.assertLess(providers.max_tokens(0), providers.max_tokens(2))


class Streaming(unittest.TestCase):
    def setUp(self):
        self.fake = Fake()
        self.addCleanup(self.fake.close)

    def test_openai_stream(self):
        got = []
        text, cut = providers.Completion(profile(self.fake), [{"role": "user", "content": "hi"}], "sys", 100).run(got.append)
        self.assertEqual(text, "".join(PIECES))
        self.assertEqual(got, PIECES)
        self.assertFalse(cut)
        path, _h, body = self.fake.requests[0]
        self.assertEqual(path, "/v1/chat/completions")
        self.assertEqual(body["model"], "m-1")

    def test_anthropic_stream(self):
        text, cut = providers.Completion(profile(self.fake, "anthropic"), [{"role": "user", "content": "hi"}], "sys", 100).run()
        self.assertEqual(text, "".join(PIECES))
        self.assertEqual(self.fake.requests[0][0], "/v1/messages")

    def test_truncated(self):
        self.fake.finish = "length"
        _t, cut = providers.Completion(profile(self.fake), [{"role": "user", "content": "hi"}], "s", 1).run()
        self.assertTrue(cut)

    def test_bad_key(self):
        with self.assertRaises(providers.LlmError) as cm:
            providers.Completion(profile(self.fake, key="wrong"), [{"role": "user", "content": "hi"}], "s", 1).run()
        self.assertIn("API key", str(cm.exception))

    def test_server_error_status(self):
        for status, word in ((429, "rate limit"), (404, "not found"), (500, "HTTP 500")):
            self.fake.status = status
            with self.assertRaises(providers.LlmError) as cm:
                providers.Completion(profile(self.fake), [{"role": "user", "content": "hi"}], "s", 1).run()
            self.assertIn(word, str(cm.exception))

    def test_no_server(self):
        p = profile(self.fake)
        self.fake.close()
        with self.assertRaises(providers.LlmError) as cm:
            providers.Completion(p, [{"role": "user", "content": "hi"}], "s", 1, timeout=3).run()
        self.assertIn("No connection", str(cm.exception))

    def test_bad_scheme(self):
        with self.assertRaises(providers.LlmError):
            providers.Completion({"name": "x", "kind": "openai", "url": "ftp://h", "model": "m"}, [], "s", 1).run()


class Replies(unittest.TestCase):
    def wait(self, r, limit=10):
        end = time.time() + limit
        out = ""
        while not r.done and time.time() < end:
            out += r.poll()[0]
            time.sleep(0.02)
        out += r.poll()[0]
        return out

    def test_reply_collects_text(self):
        fake = Fake(delay=0.01)
        self.addCleanup(fake.close)
        chat = chats.Chat()
        r = Reply(profile(fake), chat, "hi", 1, True)
        self.assertEqual(self.wait(r), "".join(PIECES))
        self.assertEqual(r.text, "".join(PIECES))
        self.assertIsNone(r.error)

    def test_reply_error_is_text(self):
        fake = Fake()
        self.addCleanup(fake.close)
        r = Reply(profile(fake, key="wrong"), chats.Chat(), "hi", 1, True)
        self.wait(r)
        self.assertIn("API key", r.error)

    def test_cancel_stops_a_slow_answer(self):
        fake = Fake(delay=0.5)
        self.addCleanup(fake.close)
        r = Reply(profile(fake), chats.Chat(), "hi", 1, True)
        time.sleep(0.8)
        t0 = time.time()
        r.cancel()
        self.wait(r, 3)
        self.assertTrue(r.done)
        self.assertLess(time.time() - t0, 2)
        self.assertTrue(r.cancelled)
        self.assertIsNone(r.error)


class Chats(unittest.TestCase):
    def test_save_load_list_delete(self):
        store = chats.Store(tempdir(self))
        c = chats.Chat()
        c.turns.append({"q": "What is a lighthouse?", "a": "A tower.", "truncated": False})
        store.save(c)
        self.assertEqual(oct(os.stat(store.path(c.id)).st_mode & 0o777), "0o600")
        again = store.load(c.id)
        self.assertEqual(again.turns[0]["a"], "A tower.")
        self.assertEqual(again.title, "What is a lighthouse?")
        self.assertEqual([x.id for x in store.list()], [c.id])
        store.delete(c.id)
        self.assertIsNone(store.load(c.id))

    def test_empty_chat_is_not_kept_but_a_draft_is(self):
        store = chats.Store(tempdir(self))
        c = chats.Chat()
        store.save(c)
        self.assertEqual(store.list(), [])
        c.draft = "unsent words"
        store.save(c)
        self.assertEqual(store.load(c.id).draft, "unsent words")

    def test_bad_id_and_broken_file(self):
        store = chats.Store(tempdir(self))
        with self.assertRaises(ValueError):
            store.path("../x")
        with open(os.path.join(store.folder, "bad.json"), "w") as f:
            f.write("{not json")
        self.assertEqual(store.list(), [])

    def test_context_limits_turns_and_size(self):
        c = chats.Chat()
        for i in range(20):
            c.turns.append({"q": "q%d" % i, "a": "a%d" % i})
        msgs = chats.build_messages(c, "new")
        self.assertEqual(len(msgs), chats.CONTEXT_TURNS * 2 + 1)
        self.assertEqual(msgs[-1], {"role": "user", "content": "new"})
        self.assertEqual(msgs[0]["content"], "q12")
        big = chats.Chat()
        big.turns = [{"q": "x" * 9000, "a": "y" * 9000}, {"q": "short", "a": "short"}]
        self.assertEqual(len(chats.build_messages(big, "n")), 3)          # the big old turn does not fit

    def test_export_txt(self):
        c = chats.Chat()
        c.turns = [{"q": "Why / how?", "a": "Because.", "truncated": True}]
        path = chats.export_txt(c, tempdir(self))
        with open(path, encoding="utf-8") as f:
            text = f.read()
        self.assertIn("» Why / how?", text)
        self.assertIn("Because. […]", text)
        self.assertNotIn("/", os.path.basename(path))


class Config(unittest.TestCase):
    def test_profiles_and_mode(self):
        path = os.path.join(tempdir(self), "c", "config.json")
        cfg = config.load(path)
        config.put_profile(cfg, {"name": "a", "kind": "openai", "url": "u", "model": "m", "key": "secret"})
        config.put_profile(cfg, {"name": "b", "kind": "anthropic", "url": "u", "model": "m", "key": ""})
        config.save(cfg, path)
        self.assertEqual(os.stat(path).st_mode & 0o777, 0o600)
        cfg = config.load(path)
        self.assertEqual(config.current(cfg)["name"], "b")
        config.put_profile(cfg, {"name": "a2", "kind": "openai", "url": "u", "model": "m", "key": ""}, old_name="a")
        self.assertEqual([p["name"] for p in cfg["profiles"]], ["a2", "b"])
        config.remove_profile(cfg, "a2")
        self.assertEqual(config.current(cfg)["name"], "b")


class Cli(unittest.TestCase):
    def setUp(self):
        d = tempdir(self)
        self.old = {k: os.environ.get(k) for k in ("LLM_CONFIG", "LLM_DATA", "LLM_EXPORT", "LLM_KEY")}
        os.environ.update(LLM_CONFIG=os.path.join(d, "config.json"), LLM_DATA=os.path.join(d, "data"), LLM_EXPORT=os.path.join(d, "out"), LLM_KEY=KEY)
        self.addCleanup(self.restore)
        self.fake = Fake()
        self.addCleanup(self.fake.close)

    def restore(self):
        for k, v in self.old.items():
            if v is None:
                os.environ.pop(k, None)
            else:
                os.environ[k] = v

    def run_cli(self, *argv):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = cli.main(list(argv))
        return code, out.getvalue(), err.getvalue()

    def test_add_ask_show_export(self):
        code, out, _e = self.run_cli("add", "home", "--kind", "openai", "--url", self.fake.url + "/v1", "--model", "m-1")
        self.assertEqual(code, 0)
        code, out, _e = self.run_cli("profiles")
        self.assertIn("home", out)
        self.assertNotIn(KEY, out)
        code, out, _e = self.run_cli("ask", "Tell", "me", "something")
        self.assertEqual(code, 0)
        self.assertIn("".join(PIECES), out)
        cid = out.split("(conversation ")[1].split(")")[0]
        code, out, _e = self.run_cli("ls")
        self.assertIn("Tell me something", out)
        code, out, _e = self.run_cli("ask", "--chat", cid, "and", "more")
        self.assertEqual(len(self.fake.requests[-1][2]["messages"]), 4)       # system + the first pair + the new question
        code, out, _e = self.run_cli("show", cid)
        self.assertEqual(out.count("»"), 2)
        code, out, _e = self.run_cli("export", cid)
        self.assertTrue(os.path.exists(out.strip()))

    def test_no_profile_message(self):
        code, _o, err = self.run_cli("ask", "hi")
        self.assertEqual(code, 1)
        self.assertIn("No profile yet", err)

    def test_bad_key_is_a_message(self):
        self.run_cli("add", "home", "--kind", "openai", "--url", self.fake.url + "/v1", "--model", "m")
        os.environ["LLM_KEY"] = "wrong"
        self.run_cli("add", "home", "--kind", "openai", "--url", self.fake.url + "/v1", "--model", "m")
        code, _o, err = self.run_cli("ask", "hi")
        self.assertEqual(code, 1)
        self.assertIn("API key", err)

    def test_set_length_and_plain(self):
        self.run_cli("add", "a", "--preset", "anthropic")
        self.run_cli("set", "--length", "long", "--plain", "off")
        self.assertEqual(config.load()["length"], 2)
        self.assertFalse(config.load()["plain"])


if __name__ == "__main__":
    unittest.main()
