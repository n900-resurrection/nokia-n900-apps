# Name: LLM Chat (llm-hildon)
# Sourced by scripts/hildon-run.sh (INSIDE the Workshop) for: make hildon-run APP=llm-chat. A fake model server on localhost (tests/demoserver.py),
# no network, nothing real.
RUN_SCRIPT=/project/apps/llm-chat/llm-hildon
DEMO=/tmp/llm-demo
pkill -f demoserver.py 2>/dev/null || true
rm -rf "$DEMO"
mkdir -p "$DEMO/home"
(setsid python3 /project/apps/llm-chat/tests/demoserver.py "$DEMO/cfg" >"$DEMO/server.log" 2>&1 &)
for _ in $(seq 1 40); do [ -f "$DEMO/cfg/config.json" ] && break; sleep 0.25; done
export PYTHONPATH=/project/apps/hildonlite${PYTHONPATH:+:$PYTHONPATH}      # the hildonlite of this repository (the one in the sysroot is the released version)
export LLM_CONFIG=$DEMO/cfg/config.json LLM_DATA=$DEMO/data LLM_EXPORT=$DEMO/out
if [ -f /project/build/llm-env ]; then . /project/build/llm-env; fi
