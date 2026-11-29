"""A fake language model server for the tests: the OpenAI-compatible and the Anthropic streams, on localhost. The answers are made up."""
import json
import threading
import time
from http.server import BaseHTTPRequestHandler, HTTPServer

KEY = "key-fictional-123"
PIECES = ["Hello", ", ", "this is ", "a made-up ", "answer."]


class Fake:
    def __init__(self, delay=0.0, pieces=None, finish="stop"):
        self.requests = []                    # (path, headers dict, body dict) of every request
        self.delay, self.pieces, self.finish = delay, pieces or PIECES, finish
        self.status = 200
        owner = self

        class H(BaseHTTPRequestHandler):
            protocol_version = "HTTP/1.0"

            def log_message(self, *a):
                pass

            def do_POST(self):
                body = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))) or b"{}")
                headers = {k.lower(): v for k, v in self.headers.items()}
                owner.requests.append((self.path, headers, body))
                if owner.status != 200:
                    data = json.dumps({"error": {"message": "fake failure"}}).encode()
                    self.send_response(owner.status)
                    self.send_header("Content-Type", "application/json")
                    self.send_header("Content-Length", str(len(data)))
                    self.end_headers()
                    self.wfile.write(data)
                    return
                anthropic = self.path.endswith("/v1/messages")
                authorized = headers.get("x-api-key") == KEY if anthropic else headers.get("authorization") == "Bearer " + KEY
                if not authorized and KEY:
                    data = b'{"error": {"message": "bad key"}}'
                    self.send_response(401)
                    self.send_header("Content-Length", str(len(data)))
                    self.end_headers()
                    self.wfile.write(data)
                    return
                self.send_response(200)
                self.send_header("Content-Type", "text/event-stream")
                self.end_headers()
                try:
                    for ev in owner.events(anthropic):
                        self.wfile.write(ev)
                        self.wfile.flush()
                        time.sleep(owner.delay)
                except OSError:
                    pass

        self.httpd = HTTPServer(("127.0.0.1", 0), H)
        self.port = self.httpd.server_address[1]
        threading.Thread(target=self.httpd.serve_forever, daemon=True).start()

    @property
    def url(self):
        return "http://127.0.0.1:%d" % self.port

    def events(self, anthropic):
        if anthropic:
            yield b'event: message_start\ndata: {"type":"message_start"}\n\n'
            for p in self.pieces:
                yield ("event: content_block_delta\ndata: " + json.dumps({"type": "content_block_delta", "delta": {"type": "text_delta", "text": p}}) + "\n\n").encode()
            yield ("event: message_delta\ndata: " + json.dumps({"type": "message_delta", "delta": {"stop_reason": "max_tokens" if self.finish == "length" else "end_turn"}}) + "\n\n").encode()
            yield b'event: message_stop\ndata: {"type":"message_stop"}\n\n'
        else:
            yield b": keep-alive\n\n"
            yield ("data: " + json.dumps({"choices": [{"delta": {"reasoning_content": "thinking..."}}]}) + "\n\n").encode()
            for p in self.pieces:
                yield ("data: " + json.dumps({"choices": [{"delta": {"content": p}}]}) + "\n\n").encode()
            yield ("data: " + json.dumps({"choices": [{"delta": {}, "finish_reason": self.finish}]}) + "\n\n").encode()
            yield b"data: [DONE]\n\n"

    def close(self):
        self.httpd.shutdown()
        self.httpd.server_close()
