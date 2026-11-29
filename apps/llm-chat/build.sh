#!/bin/bash
# Pure Python: the syntax and the unit tests (fake servers on localhost); nothing is compiled.
set -euo pipefail
cd /project/apps/llm-chat
for f in llm-cli llm-hildon llmchat/*.py tests/*.py; do
    python3 -I -c "import ast,sys; ast.parse(open('$f').read())"
done
python3 -I -m unittest discover -s tests > /tmp/llm-chat-test.log 2>&1 || { cat /tmp/llm-chat-test.log; exit 1; }
echo "llm-chat: syntax ok, $(grep -o 'Ran [0-9]* tests' /tmp/llm-chat-test.log) passed"
