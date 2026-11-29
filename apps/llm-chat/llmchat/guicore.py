"""What the windows need besides the widgets: an answer that is received in a thread and read by a timer of the main loop."""
import threading

from llmchat.chats import build_messages
from llmchat.providers import Completion, LlmError, max_tokens, system_prompt


class Reply:
    """One question in flight. The window calls poll() every 200 ms: it returns the new text since the last call and, at the end, the result."""

    def __init__(self, profile, chat, question, length, plain):
        self.question = question
        self._lock = threading.Lock()
        self._pending = []
        self.done = False
        self.error = None
        self.truncated = False
        self.text = ""
        self._cancelled = False
        self._c = Completion(profile, build_messages(chat, question), system_prompt(plain, length), max_tokens(length))
        threading.Thread(target=self._run, daemon=True).start()

    def _run(self):
        try:
            text, cut = self._c.run(self._piece)
            with self._lock:
                self.text, self.truncated = text, cut
        except LlmError as e:
            self.error = str(e)
        except Exception as e:                       # a bug must show up as a message, not freeze the window
            self.error = "%s: %s" % (e.__class__.__name__, e)
        self.done = True

    def _piece(self, piece):
        with self._lock:
            self._pending.append(piece)

    def poll(self):
        """-> (new text, done). After done: .error, .text (the whole answer), .truncated."""
        with self._lock:
            new, self._pending = "".join(self._pending), []
        return new, self.done

    def cancel(self):
        self._cancelled = True
        self._c.cancel()

    @property
    def cancelled(self):
        return self._cancelled
