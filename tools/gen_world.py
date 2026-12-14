#!/usr/bin/env python3
"""Generates the big world of Valdrith (1024x1024) plus procedural dungeons.

Output (in data/):
  world.bin     raw tile bytes (w*h), row-major
  world.json    towns, NPCs, entrances, dungeon layouts
  worldmap.png  1 px per tile overview map
The handmade Hollerbrunn valley and Nebelmoor (tools/gen_maps.py) are stamped in.
"""
import json, os, random, sys
from collections import deque
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import gen_maps  # noqa: E402

W = H = 1024
F = W / 512  # scale factor against the original 512 world
SEED = 1337
SOLID = set("TR~oxHrDWFM#cOLPtIKdqpyG%")
rng = random.Random(SEED)
nrng = np.random.default_rng(SEED)


# ------------------------------------------------------------------ noise
def value_noise(scale, octaves=5, persistence=0.5):
    total = np.zeros((H, W))
    amp, norm = 1.0, 0.0
    for o in range(octaves):
        cells = max(2, int(scale * 2 ** o))
        lattice = nrng.random((cells + 2, cells + 2))
        ys = np.linspace(0, cells, H, endpoint=False)
        xs = np.linspace(0, cells, W, endpoint=False)
        y0 = ys.astype(int); x0 = xs.astype(int)
        fy = ys - y0; fx = xs - x0
        fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
        a = lattice[np.ix_(y0, x0)]; b = lattice[np.ix_(y0, x0 + 1)]
        c = lattice[np.ix_(y0 + 1, x0)]; d = lattice[np.ix_(y0 + 1, x0 + 1)]
        top = a + (b - a) * fx[None, :]
        bot = c + (d - c) * fx[None, :]
        total += (top + (bot - top) * fy[:, None]) * amp
        norm += amp
        amp *= persistence
    return total / norm


elev = value_noise(5 * F)
moist = value_noise(4 * F)
detail = value_noise(24 * F, 3)
yy, xx = np.mgrid[0:H, 0:W]
dist = np.sqrt(((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2)
elev = 0.62 * elev + 0.38 * (1 - np.clip(dist, 0, 1.2) ** 2.4) + 0.08 * (detail - 0.5)
ridge = 1 - np.abs(2 * value_noise(5 * F, 4) - 1)
temp = 1 - yy / H + (value_noise(3 * F, 3) - 0.5) * 0.18

g = [['.'] * W for _ in range(H)]


def biome(x, y):
    t = temp[y, x]
    if t > 0.80:
        return "snow"
    if t < 0.19:
        return "desert"
    if moist[y, x] > 0.66 and elev[y, x] < 0.56:
        return "swamp"
    return "temperate"


for y in range(H):
    for x in range(W):
        e = elev[y, x]
        m = moist[y, x]
        r = rng.random()
        b = biome(x, y)
        if e < 0.40:
            c = '~'
        elif e < 0.425:
            c = 'n' if b == "snow" else 's'
        elif e > 0.80 or (ridge[y, x] > 0.94 and e > 0.47):
            c = 'M'
        elif ridge[y, x] > 0.90 and e > 0.47 and r < 0.35 and b == "temperate":
            c = 'R' if r > 0.05 else 'o'
        elif b == "snow":
            c = 'p' if (m > 0.5 and r < 0.38) or r < 0.04 else 'n'
        elif b == "desert":
            c = 'y' if r < 0.02 else 'S'
        elif b == "swamp":
            c = 'q' if detail[y, x] > 0.6 else ('d' if r < 0.08 else ('j' if r < 0.14 else (',' if r > 0.012 else 'm')))
        else:
            if m > 0.6 and r < 0.55:
                c = 'T'
            elif m > 0.48 and r < 0.18:
                c = 'T'
            elif e > 0.72 and r < 0.10:
                c = 'R'
            elif e > 0.72 and r < 0.12:
                c = 'o'
            elif r < 0.008:
                c = 'h'
            elif r < 0.011 and m > 0.45:
                c = 'x'
            elif r < 0.02:
                c = 'R' if e > 0.6 else 'T'
            else:
                c = '.'
        g[y][x] = c

protected = []  # rects that roads must not cut through


def clear(x1, y1, x2, y2, c):
    for y in range(max(0, y1), min(H, y2 + 1)):
        for x in range(max(0, x1), min(W, x2 + 1)):
            g[y][x] = c


def ground_for(x, y):
    b = biome(x, y)
    return {"snow": 'n', "desert": 'S', "swamp": ','}.get(b, '.')


# ------------------------------------------------------------------ Hollerbrunn + Nebelmoor stamp
_, _, ow = gen_maps.overworld()
_, _, mo = gen_maps.moor()
SX, SY = 480, 456
clear(SX - 8, SY - 8, SX + 64 + 8, SY + 96 + 8, '.')
npcs = []
start = None
special_entrances = {}
clear(SX - 8, SY + 48, SX + 64 + 8, SY + 96 + 8, ',')
for y in range(SY + 40, SY + 110):
    for x in range(SX - 16, SX + 80):
        if g[y][x] in ".T" and rng.random() < 0.35 * (1 if SY + 48 <= y else 0.4):
            g[y][x] = rng.choice("dj,,,q")
for (stamp, oy) in ((ow, 0), (mo, 48)):
    for y, row in enumerate(stamp):
        for x, c in enumerate(row):
            border = x < 2 or x > 61 or y < 2 or y > 45
            if border and c in "Tdj":
                continue
            wx, wy = SX + x, SY + oy + y
            if c in "ewvfik":
                c = '.' if oy == 0 else ','
            elif c in "Z" or c in "Y":
                c = '='
            elif c in "12345":
                npcs.append([wx, wy, c])
                c = '.' if oy == 0 else ','
            elif c == '@':
                if oy == 0:
                    start = [wx, wy + 1]
                c = '.' if oy == 0 else ','
            elif c == 'C':
                special_entrances["%d,%d" % (wx, wy)] = {"map": "dungeon", "name": "Gruft von Morvenhall"}
            elif c == 'Q':
                special_entrances["%d,%d" % (wx, wy)] = {"map": "temple", "name": "Versunkener Tempel"}
            g[wy][wx] = c
protected.append((SX, SY, SX + 63, SY + 95))
# open the valley: west road, east road, north road, moor west path
clear(SX, SY + 31, SX + 9, SY + 32, '=')
clear(SX + 37, SY + 17, SX + 63, SY + 18, '=')
clear(SX + 17, SY, SX + 18, SY + 24, '=')
clear(SX, SY + 48 + 10, SX + 10, SY + 48 + 11, '=')
clear(SX + 30, SY + 48 + 11, SX + 31, SY + 95, '=')   # moor south road
hollerbrunn_gates = {"W": (SX - 1, SY + 31), "E": (SX + 64, SY + 17), "N": (SX + 17, SY - 1),
                     "MW": (SX - 1, SY + 58), "MS": (SX + 30, SY + 96)}


# ------------------------------------------------------------------ towns
def build_town(cfg):
    tw, th = 30, 22
    ox, oy = cfg["x"], cfg["y"]
    gr = cfg["ground"]
    clear(ox - 10, oy - 10, ox + tw + 10, oy + th + 10, gr)
    t = [[gr] * tw for _ in range(th)]
    for x in range(tw):
        t[0][x] = t[th - 1][x] = 'F'
    for y in range(th):
        t[y][0] = t[y][tw - 1] = 'F'
    cx, cy = tw // 2, th // 2
    for y in range(th):
        t[y][cx - 1] = t[y][cx] = ':'
    for x in range(tw):
        t[cy - 1][x] = t[cy][x] = ':'
    for y in range(th):
        for x in range(tw):
            if (x - cx + 0.5) ** 2 + (y - cy + 0.5) ** 2 < 14:
                t[y][x] = ':'
    t[cy + 3][cx + 3] = 'G'
    for (hx, hy, hw) in cfg["houses"]:
        for x in range(hx, hx + hw):
            t[hy][x] = t[hy + 1][x] = 'r'
            t[hy + 2][x] = t[hy + 3][x] = 'H'
        t[hy + 3][hx + hw // 2] = 'D'
        t[hy + 2][hx + 1] = 'I'
        t[hy + 2][hx + hw - 2] = 'I'
        t[hy + 4][hx + hw // 2] = ':'
    if "bench" in cfg:
        bx, by = cfg["bench"]
        t[by][bx] = 'W'
    for (dx, dy) in cfg.get("deco", []):
        t[dy][dx] = cfg["tree"]
    for (nx, ny, d) in cfg["npcs"]:
        npcs.append([ox + nx, oy + ny, d])
    for y in range(th):
        for x in range(tw):
            g[oy + y][ox + x] = t[y][x]
    protected.append((ox, oy, ox + tw - 1, oy + th - 1))
    return {"name": cfg["name"], "x": ox, "y": oy, "w": tw, "h": th,
            "stone": [ox + cx + 3, oy + cy + 3],
            "gates": {"N": (ox + cx - 1, oy - 1), "S": (ox + cx - 1, oy + th), "W": (ox - 1, oy + cy - 1), "E": (ox + tw, oy + cy - 1)}}


TOWNS_CFG = [
    {"name": "Eisenwacht", "x": 482, "y": 104, "ground": 'n', "tree": 'p',
     "houses": [(3, 2, 6), (19, 2, 7), (3, 13, 6), (20, 13, 6)], "bench": (9, 16),
     "npcs": [(22, 18, '6')], "deco": [(11, 3), (12, 5), (25, 8), (4, 8)]},
    {"name": "Sandhafen", "x": 482, "y": 848, "ground": 'S', "tree": 'y',
     "houses": [(3, 2, 7), (19, 2, 6), (3, 13, 6), (19, 13, 7)], "bench": (10, 17),
     "npcs": [(9, 9, '7')], "deco": [(12, 3), (26, 8), (4, 18), (25, 19)]},
    {"name": "Tannfurt", "x": 830, "y": 470, "ground": '.', "tree": 'T',
     "houses": [(2, 2, 6), (18, 2, 6), (2, 13, 7), (19, 14, 6)], "bench": (24, 9),
     "npcs": [(7, 9, '8')], "deco": [(10, 4), (11, 6), (26, 18), (10, 18), (25, 3)]},
    {"name": "Westmark", "x": 170, "y": 492, "ground": '.', "tree": 'T',
     "houses": [(3, 2, 7), (19, 2, 7), (3, 13, 7), (19, 13, 7)], "bench": (11, 9),
     "npcs": [(20, 9, '9')], "deco": [(12, 4), (26, 18), (12, 18)]},
    # v2.0: five more towns for the bigger world
    {"name": "Frostheim", "x": 760, "y": 150, "ground": 'n', "tree": 'p',
     "houses": [(3, 2, 6), (19, 2, 6), (3, 13, 7), (19, 13, 6)], "bench": (10, 17),
     "npcs": [(22, 9, 'a')], "deco": [(12, 3), (26, 8), (4, 9)]},
    {"name": "Rabenfels", "x": 210, "y": 200, "ground": '.', "tree": 'T',
     "houses": [(2, 2, 7), (19, 2, 6), (3, 13, 6), (19, 13, 7)], "bench": (24, 9),
     "npcs": [(8, 9, 'b')], "deco": [(11, 4), (26, 18), (11, 18)]},
    {"name": "Moorwacht", "x": 220, "y": 770, "ground": ',', "tree": 'T',
     "houses": [(3, 2, 6), (19, 2, 7), (3, 13, 7), (20, 13, 6)], "bench": (11, 9),
     "npcs": [(21, 9, 'c')], "deco": [(12, 4), (25, 18)]},
    {"name": "Glutstein", "x": 780, "y": 830, "ground": 'S', "tree": 'y',
     "houses": [(3, 2, 7), (19, 2, 6), (3, 13, 6), (19, 13, 7)], "bench": (10, 17),
     "npcs": [(9, 9, 'd')], "deco": [(12, 3), (26, 8), (25, 19)]},
    {"name": "Lindenau", "x": 640, "y": 650, "ground": '.', "tree": 'T',
     "houses": [(2, 2, 6), (18, 2, 6), (2, 13, 7), (19, 14, 6)], "bench": (24, 9),
     "npcs": [(7, 9, 'e')], "deco": [(10, 4), (26, 18), (10, 18)]},
]
towns = [{"name": "Hollerbrunn", "x": SX + 8, "y": SY + 24, "w": 19, "h": 19, "stone": None, "gates": {}}]
for cfg in TOWNS_CFG:
    towns.append(build_town(cfg))
# Wegstein for Hollerbrunn on the village square
g[SY + 29][SX + 15] = 'G'
towns[0]["stone"] = [SX + 15, SY + 29]


# ------------------------------------------------------------------ roads
def in_protected(x, y, allow=None):
    for r in protected:
        if r is allow:
            continue
        if r[0] <= x <= r[2] and r[1] <= y <= r[3]:
            return True
    return False


def carve(a, b, width=2, trail=False):
    x, y = a
    bx, by = b
    steps = 0
    while (x, y) != (bx, by) and steps < 8000:
        steps += 1
        dx, dy = bx - x, by - y
        if dx and (not dy or rng.random() < abs(dx) / (abs(dx) + abs(dy)) + rng.uniform(-0.15, 0.15)):
            x += 1 if dx > 0 else -1
        else:
            y += 1 if dy > 0 else -1
        for ox in range(width):
            for oy in range(width):
                px, py = x + ox, y + oy
                if not (0 <= px < W and 0 <= py < H) or in_protected(px, py):
                    continue
                c = g[py][px]
                if c in "~q":
                    g[py][px] = 'b'
                elif c in "TRMoxdyp%Fjh":
                    g[py][px] = '=' if not trail else ground_for(px, py)
                elif c in ".,nS" and not trail:
                    g[py][px] = '='


hb = hollerbrunn_gates
T = {t["name"]: t for t in towns}
carve(hb["N"], T["Eisenwacht"]["gates"]["S"])
carve(hb["W"], T["Westmark"]["gates"]["E"])
carve(hb["E"], T["Tannfurt"]["gates"]["W"])
carve(hb["MS"], T["Sandhafen"]["gates"]["N"])
carve(hb["MW"], (300, 660))
carve((300, 660), T["Westmark"]["gates"]["S"])
carve(T["Eisenwacht"]["gates"]["E"], T["Frostheim"]["gates"]["W"])
carve(T["Frostheim"]["gates"]["S"], T["Tannfurt"]["gates"]["N"])
carve(T["Tannfurt"]["gates"]["S"], T["Lindenau"]["gates"]["E"])
carve(T["Lindenau"]["gates"]["S"], T["Glutstein"]["gates"]["N"])
carve(T["Glutstein"]["gates"]["W"], T["Sandhafen"]["gates"]["E"])
carve(T["Lindenau"]["gates"]["W"], hb["MS"])
carve(T["Westmark"]["gates"]["N"], T["Rabenfels"]["gates"]["S"])
carve(T["Rabenfels"]["gates"]["E"], T["Eisenwacht"]["gates"]["W"])
carve(T["Sandhafen"]["gates"]["W"], T["Moorwacht"]["gates"]["E"])
carve(T["Moorwacht"]["gates"]["N"], (300, 660))


# ------------------------------------------------------------------ reachability
def walkable(c):
    return c not in SOLID


def bfs(sx, sy):
    seen = np.zeros((H, W), dtype=bool)
    seen[sy, sx] = True
    q = deque([(sx, sy)])
    while q:
        x, y = q.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < W and 0 <= ny < H and not seen[ny, nx] and walkable(g[ny][nx]):
                seen[ny, nx] = True
                q.append((nx, ny))
    return seen


# ------------------------------------------------------------------ dungeon entrances
def near_town(x, y, d):
    for t in towns:
        if t["x"] - d <= x <= t["x"] + t["w"] + d and t["y"] - d <= y <= t["y"] + t["h"] + d:
            return True
    return SX - d <= x <= SX + 64 + d and SY - d <= y <= SY + 96 + d


cands = []
for y in range(8, H - 8):
    for x in range(8, W - 8):
        if g[y][x] == 'M' and g[y + 1][x] not in SOLID and g[y + 1][x] not in "~b" and g[y - 1][x] == 'M':
            cands.append((x, y))
rng.shuffle(cands)
entrances_pos = []
for (x, y) in cands:
    if near_town(x, y, 18):
        continue
    if all((x - ex) ** 2 + (y - ey) ** 2 > 48 ** 2 for ex, ey in entrances_pos):
        entrances_pos.append((x, y))
    if len(entrances_pos) >= 34:
        break
# not enough mountains? add caves in rock outcrops
while len(entrances_pos) < 32:
    x, y = rng.randrange(30, W - 30), rng.randrange(30, H - 30)
    if g[y][x] in ".nS," and not near_town(x, y, 18) and all((x - ex) ** 2 + (y - ey) ** 2 > 40 ** 2 for ex, ey in entrances_pos):
        clear(x - 1, y - 2, x + 1, y, 'M')
        g[y + 1][x] = ground_for(x, y + 1)
        entrances_pos.append((x, y))
for (x, y) in entrances_pos:
    g[y][x] = 'C'

# connect every entrance to the road network
reach = bfs(*start)
for (x, y) in entrances_pos:
    if reach[y + 1, x]:
        continue
    # nearest reachable tile
    best, bd = None, 1e9
    ys, xs = np.nonzero(reach[max(0, y - 160):y + 160, max(0, x - 160):x + 160])
    for py, px in zip(ys + max(0, y - 160), xs + max(0, x - 160)):
        d = (px - x) ** 2 + (py - y) ** 2
        if d < bd:
            bd, best = d, (px, py)
    if best is None:
        best = tuple(start)
    carve((x, y + 1), best, width=1)
    reach = bfs(*start)

for t in towns:
    s = t["stone"]
    assert any(reach[s[1] + dy, s[0] + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))), t["name"]
for (x, y, d) in npcs:
    assert reach[y, x], (x, y, d)
for (x, y) in entrances_pos:
    assert reach[y + 1, x], (x, y)
for k in special_entrances:
    x, y = map(int, k.split(","))
    assert special_entrances[k]["map"] == "temple" or reach[y + 1, x] or reach[y - 1, x], k

# ------------------------------------------------------------------ dungeons
THEMES = {
    "snow": ("ice", "Eishöhle", ["wolf:frost", "skeleton:frost", "bat"]),
    "desert": ("sand", "Sandgruft", ["skeleton:sand", "slime:sand", "bat"]),
    "swamp": ("bog", "Moorgrotte", ["toad", "wisp", "slime"]),
    "temperate": ("cave", "Höhle", ["wolf", "bat", "slime", "skeleton"]),
}
NAMES = ["Dunkelklamm", "Rabenschlund", "Wispernde Tiefe", "Graufels", "Schattengrund", "Hohlstein",
         "Kaltes Loch", "Aschengrund", "Knochenschacht", "Nebelgang", "Wurzelkluft", "Stillgrab",
         "Eulenhöhle", "Silbergrube", "Blutmoos", "Felsenmaul",
         "Krähenkluft", "Bernsteingrotte", "Sturmloch", "Mondbruch", "Kesselschlund", "Wolfsrachen",
         "Glimmerstollen", "Moderkeller", "Dornengang", "Hallende Tiefe", "Salzstollen", "Bleiche Gruft",
         "Ahnenhöhle", "Spiegelgrotte", "Funkenschacht", "Eisige Kehle", "Uhrwerkstollen", "Natternbau"]
MARK = {"slime": 'e', "wolf": 'w', "skeleton": 'k', "bat": 'v', "toad": 'f', "wisp": 'i'}


def make_dungeon(drng, boss):
    DW, DH = 52, 40
    d = [['#'] * DW for _ in range(DH)]
    rooms = []
    tries = 0
    target = 9 if not boss else 8
    while len(rooms) < target and tries < 600:
        tries += 1
        w_, h_ = drng.randint(6, 11), drng.randint(5, 8)
        if boss and len(rooms) == target - 1:
            w_, h_ = 18, 10
        x_, y_ = drng.randint(2, DW - w_ - 2), drng.randint(2, DH - h_ - 2)
        if any(x_ - 2 < r[0] + r[2] and r[0] - 2 < x_ + w_ and y_ - 2 < r[1] + r[3] and r[1] - 2 < y_ + h_ for r in rooms):
            continue
        rooms.append((x_, y_, w_, h_))
    for (x_, y_, w_, h_) in rooms:
        for y in range(y_, y_ + h_):
            for x in range(x_, x_ + w_):
                d[y][x] = '_'
    for i in range(1, len(rooms)):
        ax, ay = rooms[i - 1][0] + rooms[i - 1][2] // 2, rooms[i - 1][1] + rooms[i - 1][3] // 2
        bx, by = rooms[i][0] + rooms[i][2] // 2, rooms[i][1] + rooms[i][3] // 2
        x, y = ax, ay
        while x != bx:
            d[y][x] = d[y + 1][x] = '_' if d[y][x] == '#' or d[y][x] == '_' else d[y][x]
            x += 1 if bx > x else -1
        while y != by:
            d[y][x] = d[y][x + 1] = '_'
            y += 1 if by > y else -1
    return d, rooms


dungeons = {}
entrances = dict(special_entrances)
order = sorted(entrances_pos, key=lambda p: p[1])
north = order[0]
south = order[-1]
east = max(entrances_pos, key=lambda p: p[0] - abs(p[1] - H / 2) * 0.5)
for i, (x, y) in enumerate(entrances_pos):
    did = "dg_%d" % i
    b = biome(x, y + 1)
    theme, label, enemies = THEMES[b]
    dist_ = ((x - start[0]) ** 2 + (y - start[1]) ** 2) ** 0.5
    level = int(min(6, 1 + dist_ / (55 * F)))
    boss = ""
    if (x, y) == north:
        boss, level, theme, enemies = "kaldor", max(level, 4), "ice", THEMES["snow"][2]
    elif (x, y) == south:
        boss, level, theme, enemies = "zirra", max(level, 4), "sand", THEMES["desert"][2]
    elif (x, y) == east:
        boss, level = "schatten", max(level, 6)
        theme, enemies = "crypt", ["skeleton", "bat", "wisp", "skeleton:frost"]
    drng = random.Random(SEED * 100 + i)
    d, rooms = make_dungeon(drng, bool(boss))
    r0 = rooms[0]
    sx_, sy_ = r0[0] + r0[2] // 2, r0[1] + r0[3] - 1
    d[sy_][sx_] = 'U'
    d[sy_ - 1][sx_] = '@'
    for ri, (rx, ry, rw, rh) in enumerate(rooms[1:], start=1):
        n = drng.randint(1, 3) + (1 if level > 3 else 0)
        last = ri == len(rooms) - 1
        for _ in range(n):
            ex, ey = drng.randint(rx, rx + rw - 1), drng.randint(ry, ry + rh - 1)
            if d[ey][ex] == '_':
                d[ey][ex] = MARK[drng.choice(enemies).split(":")[0]]
        if last:
            cx_, cy_ = rx + rw // 2, ry + rh // 2
            d[cy_][cx_] = 'B' if boss else 'A'
            if boss:
                for (px, py) in [(rx + 2, ry + 2), (rx + rw - 3, ry + 2), (rx + 2, ry + rh - 3), (rx + rw - 3, ry + rh - 3)]:
                    d[py][px] = 'P'
        elif drng.random() < 0.45:
            ex, ey = rx + rw - 1, ry
            if d[ey][ex] == '_':
                d[ey][ex] = 'c'
        if rw >= 9 and rh >= 7 and not last and drng.random() < 0.5:
            d[ry + 2][rx + 2] = 'P'
            d[ry + 2][rx + rw - 3] = 'P'
    # torches & bones
    for _ in range(40):
        tx, ty = drng.randint(1, 50), drng.randint(1, 38)
        if d[ty][tx] == '#' and d[ty + 1][tx] == '_':
            d[ty][tx] = 't'
    for _ in range(25):
        tx, ty = drng.randint(1, 50), drng.randint(1, 38)
        if d[ty][tx] == '_':
            d[ty][tx] = 'g'
    # verify
    st = (sx_, sy_ - 1)
    seen = {st}
    q = deque([st])
    while q:
        cx2, cy2 = q.popleft()
        for nx, ny in ((cx2 + 1, cy2), (cx2 - 1, cy2), (cx2, cy2 + 1), (cx2, cy2 - 1)):
            if (nx, ny) not in seen and 0 <= nx < 52 and 0 <= ny < 40 and d[ny][nx] not in SOLID:
                seen.add((nx, ny)); q.append((nx, ny))
    for yy2 in range(40):
        for xx2 in range(52):
            if d[yy2][xx2] in "ewkvfiAB":
                assert (xx2, yy2) in seen, (did, xx2, yy2)
            if d[yy2][xx2] == 'c' and not any((xx2 + a, yy2 + b2) in seen for a, b2 in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                d[yy2][xx2] = '_'
    name = {"kaldor": "Frostthron", "zirra": "Grab der Sandkönigin", "schatten": "Schattenzitadelle"}.get(boss, NAMES[i % len(NAMES)])
    if not boss:
        name = "%s (%s)" % (name, label)
    dungeons[did] = {"name": name, "theme": theme, "level": level, "boss": boss, "enemies": enemies,
                     "text": "\n".join("".join(r) for r in d)}
    entrances["%d,%d" % (x, y)] = {"map": did, "name": name}

# ------------------------------------------------------------------ output
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
with open(os.path.join(out, "world.bin"), "wb") as f:
    f.write(bytes(ord(c) for row in g for c in row))
with open(os.path.join(out, "world.json"), "w", encoding="utf-8") as f:
    json.dump({"w": W, "h": H, "start": start, "npcs": npcs, "valley": [SX - 2, SY - 2, 68, 100],
               "towns": [{k: v for k, v in t.items() if k != "gates"} for t in towns],
               "entrances": entrances, "dungeons": dungeons}, f, ensure_ascii=False)
COL = {'.': (74, 154, 60), 'T': (40, 100, 40), '~': (58, 112, 200), 's': (224, 204, 144), 'M': (122, 106, 90),
       'n': (236, 240, 248), 'p': (60, 110, 80), 'S': (226, 196, 130), 'y': (120, 160, 70), ',': (74, 106, 58),
       'q': (42, 74, 58), 'd': (70, 60, 40), 'j': (100, 120, 60), '=': (200, 168, 112), 'b': (160, 112, 64),
       ':': (170, 160, 150), 'H': (216, 176, 128), 'r': (184, 58, 42), 'C': (20, 10, 20), 'R': (130, 130, 140),
       'F': (120, 80, 40), '%': (70, 94, 70)}
img = Image.new("RGB", (W, H))
px = img.load()
for y in range(H):
    for x in range(W):
        px[x, y] = COL.get(g[y][x], (74, 154, 60))
img.save(os.path.join(out, "worldmap.png"))
print("entrances", len(entrances), "dungeons", len(dungeons), "towns", [t["name"] for t in towns], "start", start)
print("bosses", {k: v["boss"] for k, v in dungeons.items() if v["boss"]})
