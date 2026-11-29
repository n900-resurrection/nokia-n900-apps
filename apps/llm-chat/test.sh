TEST_NAME=llm-chat
need_pkg llm-chat
ok in-path sh -c 'command -v llm-cli'
contains runs "llm-cli" sh -c 'llm-cli --help'
contains version "0.1.0" sh -c 'llm-cli --version'
ok desktop-entry test -r /usr/share/applications/hildon/llm-chat.desktop
ok modules sh -c '/opt/python3/bin/python3 -c "import hildonlite as h; h.PickerButton, h.PannableArea, h.TextView, h.ListView"'
ok gui-syntax /opt/python3/bin/python3 -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" /opt/llm-chat/llm-hildon
# the unit tests, with the Python of the phone: fake servers on localhost speak both protocols, so the TLS-free path and the streaming are tried here
contains unit-tests "OK" sh -c 'cd /opt/llm-chat && /opt/python3/bin/python3 -m unittest discover -s tests 2>&1 | tail -3'
# TLS with the Python of the phone: a real handshake to a public server (only the handshake and the certificate check, no data is sent to a model)
contains tls "tls-ok" sh -c '/opt/python3/bin/python3 -c "
import socket, ssl
c = ssl.create_default_context()
s = c.wrap_socket(socket.create_connection((\"api.openai.com\", 443), 15), server_hostname=\"api.openai.com\")
print(\"tls-ok\", s.version()); s.close()" 2>&1 | tail -1'
