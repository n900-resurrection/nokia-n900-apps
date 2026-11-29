"""A fake model server for the emulator demo: python3 demoserver.py CONFIG_FOLDER. Writes a config with a profile that points at it, then serves
a made-up answer slowly (so the streaming can be seen). Nothing here is real."""
import json
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fakeserver import KEY, Fake  # noqa: E402

PIECES = ("A lighthouse is a tower with a strong lamp at the top. Ships use its light to know where the coast is, "
          "especially at night or in fog.\n\n1. The lamp turns, so a sailor sees a flash at regular times.\n"
          "2. The pattern of the flashes tells which lighthouse it is.\n3. The tower is tall, so the light is seen far away.\n\n"
          "Would you like to know how the lamp worked before electricity?").split(" ")


def main():
    folder = sys.argv[1]
    fake = Fake(delay=0.12, pieces=[w + " " for w in PIECES])
    os.makedirs(folder, exist_ok=True)
    cfg = {"profiles": [{"name": "Demo", "kind": "openai", "url": fake.url + "/v1", "model": "demo-model", "key": KEY}], "current": "Demo", "length": 1, "plain": True}
    with open(os.path.join(folder, "config.json"), "w") as f:
        json.dump(cfg, f)
    while True:
        time.sleep(3600)


main()
