TEST_NAME=n900-repository-keyring
need_pkg n900-repository-keyring
ok key-file test -s /usr/share/keyrings/n900-repository.gpg
contains in-apt "N900 Resurrection repository" sh -c 'apt-key list 2>/dev/null'
summary
