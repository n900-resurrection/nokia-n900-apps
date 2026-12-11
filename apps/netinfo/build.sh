#!/bin/bash
# Pure Python: the syntax, the manifest and the unit tests (made-up network data); nothing is compiled.
set -euo pipefail
cd /project/apps/netinfo
python3 -I -c "import ast; ast.parse(open('netinfo').read())"
python3 -I -c "import json; d = json.load(open('module.json')); assert d['type'] == 'action' and d['run'].startswith('/usr/bin/netinfo')"
python3 -I -m unittest discover -s tests
