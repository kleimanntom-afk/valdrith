"""Places an anvil (&) and a brewing barrel ($) next to every town workbench (W) in data/world.bin.
Run after gen_world.py."""
import json
d = json.load(open("data/world.json")); w = d["w"]
b = bytearray(open("data/world.bin", "rb").read())
for i, c in enumerate(list(b)):
    if c == ord("W"):
        x, y = i % w, i // w
        b[y * w + x + 2] = ord("&")
        b[y * w + x + 4] = ord("$")
        print("stations at", x, y)
open("data/world.bin", "wb").write(b)
# v0.8: a campfire (!) for cooking near every workbench (run once; see git history)
