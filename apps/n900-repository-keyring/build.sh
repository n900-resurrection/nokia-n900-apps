#!/bin/bash
# Nothing to compile: check that the public key is there and is a PUBLIC key with the id of the keyid file.
set -euo pipefail
cd /project/apps/n900-repository-keyring
[ -s n900-repository.gpg ] && [ -s n900-repository.keyid ] || { echo "no public key yet: run 'make repo-key' in the root of the repository"; exit 1; }
out=$(HOME=$(mktemp -d) gpg --batch --show-keys --with-colons n900-repository.gpg)
echo "$out" | grep -q '^pub:' || { echo "no public key in n900-repository.gpg"; exit 1; }
echo "$out" | grep -q '^sec' && { echo "n900-repository.gpg holds a SECRET key, it must never be packaged"; exit 1; }
echo "$out" | grep -q "$(cat n900-repository.keyid)" || { echo "the keyid file does not match the key"; exit 1; }
echo "n900-repository-keyring: public key $(cat n900-repository.keyid)"
