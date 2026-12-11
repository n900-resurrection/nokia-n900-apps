"""python3 -m unittest discover -s scripts/tests  -- a throw-away key in a temporary directory, a file instead of the keyring; nothing of the real key is touched."""
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

SCRIPT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "repo-key.py")


@unittest.skipUnless(shutil.which("gpg") and shutil.which("gpgv"), "gpg is not installed")
class RepoKey(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.d = tempfile.mkdtemp(prefix="repokey-")
        cls.env = dict(os.environ, N900_REPO_GNUPGHOME=cls.d + "/gnupg", N900_REPO_PASSFILE=cls.d + "/pass", N900_REPO_PUBLIC_DIR=cls.d + "/public")
        cls.first = cls.run_script("create")

    @classmethod
    def tearDownClass(cls):
        subprocess.run(["gpgconf", "--homedir", cls.d + "/gnupg", "--kill", "all"], capture_output=True)
        shutil.rmtree(cls.d, True)

    @classmethod
    def run_script(cls, *args):
        return subprocess.run([sys.executable, SCRIPT] + list(args), env=cls.env, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=300)

    def test_create_once_with_a_random_passphrase_and_no_email(self):
        self.assertEqual(self.first.returncode, 0, self.first.stderr)
        with open(self.d + "/pass") as f:
            phrase = f.read()
        self.assertGreaterEqual(len(phrase), 40)
        self.assertNotIn(phrase, self.first.stdout + self.first.stderr)             # never printed by create
        self.assertEqual(os.stat(self.d + "/gnupg").st_mode & 0o777, 0o700)
        uids = subprocess.run(["gpg", "--homedir", self.d + "/gnupg", "--list-keys", "--with-colons"], capture_output=True, text=True).stdout
        self.assertIn("N900 Resurrection repository", uids)
        self.assertNotIn("@", uids)
        again = self.run_script("create")
        self.assertIn("exists", again.stdout)

    def test_the_signature_verifies_with_the_public_key_only_and_not_after_a_change(self):
        folder = tempfile.mkdtemp(dir=self.d)
        with open(folder + "/Release", "w") as f:
            f.write("Suite: test\n")
        done = self.run_script("sign", folder)
        self.assertEqual(done.returncode, 0, done.stderr)
        gpgv = ["gpgv", "--keyring", self.d + "/public/n900-repository.gpg", folder + "/Release.gpg", folder + "/Release"]
        self.assertEqual(subprocess.run(gpgv, capture_output=True).returncode, 0)
        with open(folder + "/Release", "a") as f:
            f.write("changed\n")
        self.assertNotEqual(subprocess.run(gpgv, capture_output=True).returncode, 0)

    def test_a_public_key_without_the_private_one_is_not_replaced(self):
        env = dict(self.env, N900_REPO_GNUPGHOME=self.d + "/empty")
        done = subprocess.run([sys.executable, SCRIPT, "create"], env=env, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=60)
        self.assertNotEqual(done.returncode, 0)
        self.assertIn("restore the key", done.stderr)


if __name__ == "__main__":
    unittest.main()
