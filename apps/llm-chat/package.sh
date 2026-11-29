#!/bin/bash
# Package llm-chat as a .deb for Maemo 5: make -C apps/llm-chat deb
# Output: /project/build/deb/llm-chat_<VERSION>-<REV>_armel.deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"

PKG=llm-chat
VERSION="${VERSION:-0.1.0}"
STAGE="$PROJ/build/deb/stage-$PKG"
HERE="$PROJ/apps/llm-chat"

rm -rf "$STAGE"
mkdir -p "$STAGE/opt/$PKG/llmchat" "$STAGE/opt/$PKG/tests" "$STAGE/usr/bin" "$STAGE/usr/share/applications/hildon" "$STAGE/DEBIAN"
install -m 755 "$HERE/llm-cli" "$HERE/llm-hildon" "$STAGE/opt/$PKG/"
install -m 644 "$HERE"/llmchat/*.py "$STAGE/opt/$PKG/llmchat/"
install -m 644 "$HERE"/tests/*.py "$STAGE/opt/$PKG/tests/"
install -m 644 "$HERE/README.md" "$HERE/LICENSE" "$STAGE/opt/$PKG/"
# the Python of the phone is not the system one
sed -i '1s|.*|#!/opt/python3/bin/python3|' "$STAGE/opt/$PKG/llm-cli"       # (llm-hildon has it already)
for sz in 48 64; do
    mkdir -p "$STAGE/usr/share/icons/hicolor/${sz}x${sz}/apps"
    install -m 644 "$HERE/icons/$sz.png" "$STAGE/usr/share/icons/hicolor/${sz}x${sz}/apps/$PKG.png"
done
ln -s ../../opt/$PKG/llm-cli "$STAGE/usr/bin/llm-cli"
ln -s ../../opt/$PKG/llm-hildon "$STAGE/usr/bin/llm-hildon"
cat > "$STAGE/usr/share/applications/hildon/$PKG.desktop" <<'EOT'
[Desktop Entry]
Encoding=UTF-8
Version=1.0
Type=Application
Name=LLM Chat
Icon=llm-chat
Exec=/usr/bin/llm-hildon
X-Osso-Type=application/x-executable
EOT

SECTION=user/network
DEPENDS="python3.11, python3-hildonlite (>= 0.5.0)"
DISPLAY_NAME="LLM Chat"
SHORT_DESC="A chat with a language model (OpenAI-compatible servers, Anthropic): a touch window and a terminal client, streamed answers, conversations kept offline"
LONG_DESC="LLM Chat (a touch window in the menu) and llm-cli (the terminal) talk to a language model through its API. Two kinds of API are supported: OpenAI-compatible
(OpenAI, Z.AI, OpenRouter, Groq, and Ollama or llama.cpp on your own network) and Anthropic. You keep several profiles (an address, a model and a key) and switch
between them. Answers appear as they arrive and can be cancelled; the conversations, the unsent drafts and the settings stay on the phone, and a conversation
can be exported as a text file to MyDocs/LLMChat. The system prompt asks for plain text, because the phone cannot show Markdown, tables or emoji (it can be turned off).
The keys are kept in ~/.config/llm-chat/config.json with mode 600. Python only, the standard library, no other dependencies. MIT.
Inspired by n900-zai-chat by alexex1993.
Start with: llm-cli add NAME --preset openai (or anthropic, zai, ollama), then llm-cli chat, or open LLM Chat from the menu."
debpack_build
