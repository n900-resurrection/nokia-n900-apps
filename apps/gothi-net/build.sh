#!/bin/bash
# Pure Python and manifests: syntax, manifests and unit tests (made-up data); nothing is compiled.
set -euo pipefail
cd /project/apps/gothi-net
python3 -I -c "import ast; ast.parse(open('net.py').read())"
for m in module/*/module.json; do python3 -I -c "import json; d = json.load(open('$m')); assert d['title'] and d['type'] in ('action', 'ask') and d['run']"; done
python3 -I -m unittest discover -s tests
