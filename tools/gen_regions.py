"""Splits the generated world into 60 progression regions (v2.0: 1024x1024 world).
Walkable tiles are grown from k-means seeds (geodesic BFS) so every region is
reachable on foot; regions are then ordered into a chain starting at Hollerbrunn.
Writes data/regions.bin (byte per tile = progression index) and data/regions.json."""
import json, math, random
from collections import deque

import numpy as np
N = 60
DATA = __import__("sys").argv[1] if len(__import__("sys").argv) > 1 else "data"
SOLID = set("TR~oxHrDWFM#cOLPtIKdqpyG&$")
d = json.load(open(DATA + "/world.json"))
w, h = d["w"], d["h"]
grid = open(DATA + "/world.bin", "rb").read()
walk = bytearray(w * h)
for i, c in enumerate(grid):
    walk[i] = 0 if chr(c) in SOLID else 1
# trees are solid but forests must belong somewhere: count trees as "land" for the seed sampling
land = [i for i in range(w * h) if chr(grid[i]) != "~"]
rnd = random.Random(7)

# keep only the walkable component that contains the start
sx, sy = d["start"]
comp = bytearray(w * h)
q = deque([sy * w + sx]); comp[sy * w + sx] = 1
while q:
    i = q.popleft(); x, y = i % w, i // w
    for nx, ny in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
        if 0 <= nx < w and 0 <= ny < h:
            j = ny * w + nx
            if walk[j] and not comp[j]:
                comp[j] = 1; q.append(j)
pts = [(i % w, i // w) for i in range(w * h) if comp[i]]
print("walkable main component", len(pts))

# k-means on walkable tiles (subsampled)
sample = rnd.sample(pts, 40000)
S = np.array(sample, dtype=float)
C = np.array(rnd.sample(sample, N), dtype=float)
for it in range(40):
    dd2 = ((S[:, None, :] - C[None, :, :]) ** 2).sum(-1)
    lab = dd2.argmin(1)
    for k in range(N):
        m = S[lab == k]
        if len(m):
            C[k] = m.mean(0)
cent = [tuple(c) for c in C]
# snap centroids to nearest walkable tile
seeds = []
for cx, cy in cent:
    j = int(((S - np.array([cx, cy])) ** 2).sum(1).argmin())
    seeds.append(sample[j])

# geodesic multi-source BFS
reg = [255] * (w * h)
dist = [10**9] * (w * h)
q = deque()
for k, (x, y) in enumerate(seeds):
    reg[y*w+x] = k; dist[y*w+x] = 0; q.append(y*w+x)
while q:
    i = q.popleft(); x, y = i % w, i // w
    for nx, ny in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
        if 0 <= nx < w and 0 <= ny < h:
            j = ny*w+nx
            if comp[j] and reg[j] == 255:
                reg[j] = reg[i]; dist[j] = dist[i] + 1; q.append(j)
# non-walkable tiles: nearest assigned tile (BFS through everything)
q = deque(i for i in range(w*h) if reg[i] != 255)
while q:
    i = q.popleft(); x, y = i % w, i // w
    for nx, ny in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
        if 0 <= nx < w and 0 <= ny < h:
            j = ny*w+nx
            if reg[j] == 255:
                reg[j] = reg[i]; q.append(j)

# walkable adjacency
adj = [dict() for _ in range(N)]
for y in range(h):
    for x in range(w - 1):
        for (i, j) in ((y*w+x, y*w+x+1),) + (((y*w+x, (y+1)*w+x),) if y < h-1 else ()):
            if comp[i] and comp[j] and reg[i] != reg[j]:
                a, b = reg[i], reg[j]
                adj[a][b] = adj[a].get(b, 0) + 1; adj[b][a] = adj[b].get(a, 0) + 1

start = reg[sy*w+sx]
order = [start]; done = {start}
def cdist(a, b): return math.hypot(seeds[a][0]-seeds[b][0], seeds[a][1]-seeds[b][1])
while len(order) < N:
    last = order[-1]
    cand = [b for b in adj[last] if b not in done and adj[last][b] >= 4]
    if cand:
        # sweep: prefer the neighbour closest to the start (spiral outwards)
        nxt = min(cand, key=lambda b: cdist(b, start) + 0.35 * cdist(b, last))
    else:
        front = {b for a in done for b in adj[a] if b not in done and adj[a][b] >= 4}
        nxt = min(front, key=lambda b: cdist(b, last))
    order.append(nxt); done.add(nxt)
# story: the Schattenzitadelle (dg_7) must be the very last region
boss_ent = {v["boss"]: k for k, v in ((kk, d["dungeons"].get(vv["map"], {})) for kk, vv in d["entrances"].items()) if v.get("boss")}
ex, ey = map(int, boss_ent["schatten"].split(","))
fin = reg[(ey+1)*w+ex]
if order[-1] != fin:
    order.remove(fin); order.append(fin)
rank = {r: k for k, r in enumerate(order)}
out = bytearray(rank[r] for r in reg)

# biome + names
BIOME = {}
for i, c in enumerate(grid):
    ch = chr(c); r = out[i]
    b = "snow" if ch in "np" else "desert" if ch in "Sy" else "moor" if ch in ",%jmqd" else "forest" if ch == "T" else "meadow" if ch in ".:=b" else None
    if b:
        BIOME.setdefault(r, {}); BIOME[r][b] = BIOME[r].get(b, 0) + 1
NAMES = {
    "meadow": ["Hollerbrunner Tal", "Kornfeldauen", "Ginsterhöhen", "Lerchenweide", "Sonnhang", "Windmühlenland", "Weidenbruch", "Hirtenmark", "Silberbachtal", "Heidekamm", "Rabenfeld", "Steinkreuzflur", "Apfelauen", "Distelmark", "Kupferhügel",
               "Mohnwiesen", "Brunnenau", "Schäferhöhe", "Glockenfeld", "Wiesengrund", "Kleehang", "Hügelland", "Goldähren", "Lindenweite", "Sternbachaue"],
    "forest": ["Grünhain", "Moosgrund", "Eichenwacht", "Dämmerforst", "Farnschlucht", "Hirschwald", "Wurzeltiefe", "Nebelhain", "Harzwald", "Altbaumhain", "Wolfsforst", "Eulenholz", "Dornenhag", "Bärenklamm", "Schwarztann",
               "Buchenrund", "Flüsterwald", "Hexenholz", "Kiefernkamm", "Rotwildforst", "Efeuschlucht", "Uralthain", "Pilzwald", "Fuchsbau", "Mooswacht"],
    "snow": ["Frostmark", "Weißgrat", "Eiszahnpass", "Raureifebene", "Gletscherzunge", "Sturmfirn", "Schneewehen", "Kristallklamm", "Nordwacht", "Eisspiegel", "Firnhang", "Polarsteig", "Weißdorntal", "Hagelfeld"],
    "desert": ["Goldwüste", "Dünenmeer", "Glutsenke", "Sonnenschlund", "Aschesand", "Skorpionsgrat", "Salzpfanne", "Fata-Morgana-Ebene", "Kupferdünen", "Brennende Ebene", "Oasenrand", "Staubtal", "Sandsteinbögen", "Sonnenfeuer"],
    "moor": ["Nebelmoor", "Schattenmoor", "Krötengrund", "Faulwasser", "Irrlichtmoor", "Totenbruch", "Schilfwüste", "Modergrund", "Sumpfauge", "Graunebel", "Brackwasser", "Unkenteich", "Fahlmoor", "Wisperried"],
}
NAMES["green"] = [n for pair in zip(NAMES["meadow"], NAMES["forest"]) for n in pair]
NAMES["green"].remove("Hollerbrunner Tal")
used = {k: 0 for k in NAMES}
regions = []
tiles = {}
for i in range(w*h):
    if comp[i]:
        tiles.setdefault(out[i], []).append(i)
towns = {}
for t in d["towns"]:
    towns[out[t["stone"][1]*w + t["stone"][0]]] = t["name"]
for k in range(N):
    bc = BIOME.get(k, {"meadow": 1})
    # forests count less (trees are everywhere in the green)
    score = {b: v * (1.6 if b == "forest" else 1.0) * (3.0 if b in ("snow", "desert", "moor") else 1.0) for b, v in bc.items()}
    biome = max(score, key=score.get)
    pool = "green" if biome in ("meadow", "forest") else biome
    nm = NAMES[pool][used[pool] % len(NAMES[pool])]
    used[pool] += 1
    if k == 0:
        used[pool] -= 1
        nm, biome = "Hollerbrunner Tal", "meadow"
    if k == N - 1:
        nm, biome = "Schattenlande", "shadow"
    # entry border = walkable tiles touching an earlier region
    ts = tiles[k]
    tset = set(ts)
    q = deque(); dd = {}
    for i in ts:
        x, y = i % w, i // w
        for nx, ny in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            if 0 <= nx < w and 0 <= ny < h and comp[ny*w+nx] and out[ny*w+nx] < k:
                if i not in dd:
                    dd[i] = 0; q.append(i)
    if k == 0:
        dd = {sy*w+sx: 0}; q = deque([sy*w+sx])
    while q:
        i = q.popleft(); x, y = i % w, i // w
        for nx, ny in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            j = ny*w+nx
            if j in tset and j not in dd:
                dd[j] = dd[i] + 1; q.append(j)
    def open_ok(i):
        x, y = i % w, i // w
        for oy in range(-2, 3):
            for ox in range(-2, 3):
                j = (y+oy)*w + x+ox
                if not (0 <= j < w*h) or not walk[j] or chr(grid[j]) in "~=b":
                    return False
        for t in d["towns"]:
            if t["x"]-6 <= x <= t["x"]+t["w"]+6 and t["y"]-6 <= y <= t["y"]+t["h"]+6:
                return False
        for e in d["entrances"]:
            ex2, ey2 = map(int, e.split(","))
            if abs(ex2-x) + abs(ey2-y) < 8:
                return False
        return True
    cands = sorted((v, i) for i, v in dd.items() if open_ok(i))
    if not cands:
        cands = sorted((v, i) for i, v in dd.items())
    v, ri = cands[int(len(cands) * 0.9)]
    cx = sum(i % w for i in ts) / len(ts); cy = sum(i // w for i in ts) / len(ts)
    regions.append({"name": nm, "biome": biome, "level": 1 + k // 2, "rift": [ri % w, ri // w],
                    "center": [round(cx), round(cy)], "size": len(ts), "town": towns.get(k, "")})
# story requirements: a boss must be beaten before the rift with this index closes
# (scaled from the original 30-region layout, never before the region holding the dungeon)
want = {"boss_dead": round(4 / 29 * (N - 1)), "boss2_dead": round(4 / 29 * (N - 1)), "zirra": round(21 / 29 * (N - 1)),
        "kaldor": round(28 / 29 * (N - 1)), "schatten": N - 1}
flag = {"zirra": "boss4_dead", "kaldor": "boss3_dead", "schatten": "boss5_dead"}
req = {}
for key, v in d["entrances"].items():
    x, y = map(int, key.split(","))
    r_here = out[(y+1)*w+x] if comp[(y+1)*w+x] else out[y*w+x]
    m = v["map"]
    if m == "dungeon":
        req["boss_dead"] = max(want["boss_dead"], r_here)
    elif m == "temple":
        req["boss2_dead"] = max(want["boss2_dead"], r_here)
    else:
        b = d["dungeons"].get(m, {}).get("boss", "")
        if b in flag:
            req[flag[b]] = max(want[b], r_here)
json.dump({"regions": regions, "req": req}, open(DATA + "/regions.json", "w"), ensure_ascii=False, indent=1)
open(DATA + "/regions.bin", "wb").write(out)
print("req", req)
for k, r in enumerate(regions):
    print(k, r["name"], r["biome"], r["size"], r["rift"], r["town"])
for k, v in d["entrances"].items():
    x, y = map(int, k.split(","))
    print(k, v["map"], v["name"], "region", out[y*w+x])
# preview
try:
    from PIL import Image
    img = Image.new("RGB", (w, h))
    px = img.load()
    for i in range(w*h):
        r = out[i]
        col = ((r * 83) % 200 + 40, (r * 151) % 200 + 40, (r * 47) % 200 + 40)
        if not comp[i]:
            col = tuple(c // 3 for c in col)
        px[i % w, i // w] = col
    for k, r in enumerate(regions):
        x, y = r["rift"]
        for oy in range(-3, 4):
            for ox in range(-3, 4):
                px[x+ox, y+oy] = (255, 0, 255)
    img.save("/tmp/regions.png")
except Exception as e:
    print("no preview", e)
