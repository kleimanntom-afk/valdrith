"""Splits the generated world into ~30 progression regions.
Walkable tiles are grown from k-means seeds (geodesic BFS) so every region is
reachable on foot; regions are then ordered into a chain starting at Hollerbrunn.
Writes data/regions.bin (byte per tile = progression index) and data/regions.json."""
import json, math, random
from collections import deque

N = 30
SOLID = set("TR~oxHrDWFM#cOLPtIKdqpyG&$")
d = json.load(open("data/world.json"))
w, h = d["w"], d["h"]
grid = open("data/world.bin", "rb").read()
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
sample = rnd.sample(pts, 12000)
cent = rnd.sample(sample, N)
for it in range(25):
    acc = [[0, 0, 0] for _ in range(N)]
    for (x, y) in sample:
        bi = min(range(N), key=lambda k: (x-cent[k][0])**2 + (y-cent[k][1])**2)
        a = acc[bi]; a[0] += x; a[1] += y; a[2] += 1
    cent = [(a[0]/a[2], a[1]/a[2]) if a[2] else cent[k] for k, a in enumerate(acc)]
# snap centroids to nearest walkable tile
seeds = []
for cx, cy in cent:
    seeds.append(min(sample, key=lambda p: (p[0]-cx)**2 + (p[1]-cy)**2))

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
ex, ey = 442, 342
fin = reg[ey*w+ex]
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
    "meadow": ["Hollerbrunner Tal", "Kornfeldauen", "Ginsterhöhen", "Lerchenweide", "Sonnhang", "Windmühlenland", "Weidenbruch", "Hirtenmark", "Silberbachtal", "Heidekamm", "Rabenfeld", "Steinkreuzflur", "Apfelauen", "Distelmark", "Kupferhügel"],
    "forest": ["Grünhain", "Moosgrund", "Eichenwacht", "Dämmerforst", "Farnschlucht", "Hirschwald", "Wurzeltiefe", "Nebelhain", "Harzwald", "Altbaumhain", "Wolfsforst", "Eulenholz", "Dornenhag", "Bärenklamm", "Schwarztann"],
    "snow": ["Frostmark", "Weißgrat", "Eiszahnpass", "Raureifebene", "Gletscherzunge", "Sturmfirn", "Schneewehen", "Kristallklamm"],
    "desert": ["Goldwüste", "Dünenmeer", "Glutsenke", "Sonnenschlund", "Aschesand", "Skorpionsgrat", "Salzpfanne", "Fata-Morgana-Ebene"],
    "moor": ["Nebelmoor", "Schattenmoor", "Krötengrund", "Faulwasser", "Irrlichtmoor", "Totenbruch", "Schilfwüste", "Modergrund"],
}
NAMES["green"] = [n for pair in zip(NAMES["meadow"], NAMES["forest"]) for n in pair]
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
            ex, ey = map(int, e.split(","))
            if abs(ex-x) + abs(ey-y) < 8:
                return False
        return True
    cands = sorted((v, i) for i, v in dd.items() if open_ok(i))
    if not cands:
        cands = sorted((v, i) for i, v in dd.items())
    v, ri = cands[int(len(cands) * 0.9)]
    cx = sum(i % w for i in ts) / len(ts); cy = sum(i // w for i in ts) / len(ts)
    regions.append({"name": nm, "biome": biome, "level": k + 1, "rift": [ri % w, ri // w],
                    "center": [round(cx), round(cy)], "size": len(ts), "town": towns.get(k, "")})
json.dump({"regions": regions}, open("data/regions.json", "w"), ensure_ascii=False, indent=1)
open("data/regions.bin", "wb").write(out)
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
