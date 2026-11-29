# llm-chat

A chat with a language model for the Nokia N900 (Maemo 5) and the PC: a touch window (**LLM Chat**, Hildon) and a terminal client (`llm-cli`).
Python 3, **standard library only**, no pip, so the same files run on the phone and on a computer.

It is not tied to one provider. A **profile** is an address, a model name and a key, and two kinds of API are understood:

| kind | works with |
|---|---|
| `openai` (OpenAI-compatible `/chat/completions`) | OpenAI, Z.AI Coding Plan, OpenRouter, Groq, **Ollama or llama.cpp on your own network**, ... |
| `anthropic` (Messages API) | Claude |

`llm-cli presets` lists ready-made settings (the model names are examples, use the ones your account has).

## What it does
- Answers **stream** in as they are written; **Cancel** stops the request and puts the question back in the box.
- Conversations, unsent drafts and settings are kept on the phone; **Export as text** writes a conversation to `MyDocs/LLMChat/`.
- The context sent to the model is the last 8 turns within 16 000 characters, so a long chat does not grow the request without a limit.
- The system prompt asks for **plain text** (no Markdown, tables, emoji: the phone fonts cannot show them); switch it off in the menu if your model is used for code.
- Answer length: short, medium, long (an instruction and a token limit).
- Every view is a window of the native stack (the Back arrow works), `Ctrl+Enter` sends.

## Terminal
```bash
llm-cli add home --preset ollama --url http://192.168.1.10:11434/v1 --model llama3.2 --no-key
llm-cli add claude --preset anthropic        # asks for the key (hidden), or LLM_KEY=... in the environment
llm-cli ask "What is a lighthouse?"
llm-cli chat                                 # a conversation in the terminal; llm-cli ls, show ID, export ID
```
The key is never taken from a command line (it would be seen in `ps`). The config file `~/.config/llm-chat/config.json` has mode 600.

## Install on the N900
After adding the repository of https://n900-resurrection.github.io: `apt-get install llm-chat`, then start **LLM Chat** from the menu.
Python 3.11 with a current OpenSSL is in the package `python3.11`, so TLS 1.2 and 1.3 work without anything bundled.

## Tests
`python3 -m unittest discover -s tests` runs 28 tests against **fake servers** that speak both protocols (streams, errors, a cancel in the middle of an answer, the key header,
the context limit, the files with their modes). In the cross-build environment: `make -C apps/llm-chat test`, `make -C apps/llm-chat deb`.

## Inspiration
[n900-zai-chat](https://github.com/alexex1993/n900-zai-chat) by alexex1993, a native Qt client for Z.AI GLM on the N900, gave the ideas of the plain-text system prompt,
the limited context, drafts and the text export. No code was taken from it; this one is written from scratch in Python and talks to any model.

License: MIT.
