#!/usr/bin/env python3
"""Generates the overworld and dungeon maps and writes scripts/maps.gd."""
import random, sys
from collections import deque

SOLID = set("TR~oxHrDWFM#cOLPtIK")

def overworld():
    W, H = 64, 48
    rnd = random.Random(7)
    g = [['.'] * W for _ in range(H)]

    def put(x, y, c):
        if 0 <= x < W and 0 <= y < H:
            g[y][x] = c

    def rect(x1, y1, x2, y2, c):
        for y in range(y1, y2 + 1):
            for x in range(x1, x2 + 1):
                put(x, y, c)

    # west forest
    for y in range(2, 24):
        for x in range(2, 14):
            if rnd.random() < 0.34:
                put(x, y, 'T')
    # scattered trees in south / east meadows
    for _ in range(70):
        put(rnd.randrange(2, W - 2), rnd.randrange(24, H - 2), 'T')
    for _ in range(40):
        put(rnd.randrange(36, W - 2), rnd.randrange(14, 30), 'T')
    # north-east mountains
    for y in range(0, 16):
        for x in range(40, W):
            edge = 40 + int(4 * abs(((y * 7) % 11) / 11 - 0.5)) + (15 - y) // 4 * 0
            if x >= edge and y <= 12 + ((x * 5) % 4):
                put(x, y, 'M')
    # cave
    cx, cy = 54, 10
    rect(cx - 1, cy + 1, cx + 1, cy + 3, '.')
    put(cx, cy, 'C')
    # rocks & ore in the hills
    for _ in range(18):
        put(rnd.randrange(38, W - 3), rnd.randrange(13, 22), 'R')
    for (x, y) in [(44, 15), (49, 17), (58, 16), (41, 19), (60, 20), (52, 19)]:
        put(x, y, 'o')
    # river with lake
    for y in range(0, 31):
        dx = int(1.5 * ((y // 6) % 2))
        put(32 + dx, y, '~'); put(33 + dx, y, '~')
        if y > 0 and ((y - 1) // 6) % 2 != (y // 6) % 2:
            put(32, y, '~'); put(33, y, '~'); put(34, y, '~')
    for y in range(29, 40):
        for x in range(26, 41):
            if ((x - 33) / 7.0) ** 2 + ((y - 34) / 5.0) ** 2 < 1.0:
                put(x, y, '~')
    # sand around lake
    for y in range(28, 41):
        for x in range(25, 42):
            if g[y][x] != '~' and ((x - 33) / 8.2) ** 2 + ((y - 34) / 6.2) ** 2 < 1.0:
                put(x, y, 's')
    # village area cleared
    rect(9, 25, 25, 40, '.')
    # houses: roof rows then wall row with door
    def house(x, y, w, door_dx, window=True):
        rect(x, y, x + w - 1, y + 1, 'r')
        rect(x, y + 2, x + w - 1, y + 3, 'H')
        put(x + door_dx, y + 3, 'D')
        if window:
            put(x + 1 if door_dx != 1 else x + w - 2, y + 2, 'I')
            put(x + w - 2 if door_dx != w - 2 else x + 1, y + 2, 'I')
    house(10, 26, 5, 2)          # elder
    house(20, 26, 5, 2)          # mage
    house(10, 34, 6, 3)          # smith
    # paths
    rect(9, 31, 31, 32, '=')      # main east-west road
    rect(17, 26, 18, 40, '=')     # north-south road
    rect(12, 30, 12, 30, '=')
    rect(22, 30, 22, 30, '=')
    rect(13, 38, 13, 38, '=')
    # workbench near smith
    put(17 - 0, 36, '.')
    put(15, 39, '=')
    put(19, 36, 'W')
    # fences around village
    for x in range(8, 27):
        if x not in (17, 18):
            put(x, 24, 'F')
            put(x, 42, 'F')
    for y in range(24, 43):
        if y not in (31, 32):
            put(8, y, 'F')
            put(26, y, 'F')
    # road from village to bridge to cave
    rect(26, 31, 31, 32, '=')
    rect(30, 17, 31, 32, '=')
    for y in range(17, 19):
        for x in range(30, 38):
            put(x, y, 'b' if g[y][x] == '~' else '=')
    rect(36, 12, 37, 18, '=')
    rect(36, 12, 54, 13, '=')
    rect(54, 11, 54, 13, '=')
    # log piles near forest edge and village
    for (x, y) in [(14, 22), (6, 25), (4, 30), (22, 22), (28, 26), (5, 37)]:
        put(x, y, 'x')
    # herbs
    herbs = 0
    while herbs < 22:
        x, y = rnd.randrange(2, 30), rnd.randrange(2, H - 2)
        if g[y][x] == '.' and not (8 <= x <= 26 and 24 <= y <= 42):
            put(x, y, 'h'); herbs += 1
    # border of dense trees / mountains
    for x in range(W):
        for y in (0, 1, H - 2, H - 1):
            if g[y][x] not in 'M~':
                put(x, y, 'T')
    for y in range(H):
        for x in (0, 1, W - 2, W - 1):
            if g[y][x] not in 'M~':
                put(x, y, 'T')
    # river exits are water at map edge: keep
    # NPCs and start
    put(13, 30, '3')   # elder in front of his house
    put(22, 30, '2')   # mage
    put(20, 37, '1')   # smith beside workbench
    put(18, 33, '@')
    # enemies
    def spawn(c, n, x1, y1, x2, y2):
        k = 0
        tries = 0
        while k < n and tries < 2000:
            tries += 1
            x, y = rnd.randrange(x1, x2), rnd.randrange(y1, y2)
            if g[y][x] == '.':
                put(x, y, c); k += 1
    spawn('e', 7, 2, 2, 14, 24)     # slimes in the west forest
    spawn('e', 3, 2, 26, 8, 46)
    spawn('e', 3, 27, 2, 31, 24)
    spawn('w', 6, 36, 13, 62, 30)   # wolves in the east hills
    spawn('w', 2, 42, 32, 62, 46)
    spawn('v', 2, 44, 6, 60, 14)
    return W, H, g


def dungeon():
    W, H = 44, 34
    g = [['#'] * W for _ in range(H)]

    def rect(x1, y1, x2, y2, c='_'):
        for y in range(y1, y2 + 1):
            for x in range(x1, x2 + 1):
                g[y][x] = c

    rect(2, 26, 11, 31)            # R1 entry
    rect(6, 20, 7, 25)             # corridor
    rect(2, 12, 13, 19)            # R2 hall
    rect(14, 15, 19, 16)           # corridor east
    rect(20, 10, 29, 20)           # R3 bat cave
    rect(6, 6, 7, 11)              # corridor north
    rect(2, 2, 12, 5)              # R4 key room
    rect(30, 15, 33, 16)           # corridor to locked door
    rect(34, 13, 41, 18)           # R5 antechamber
    rect(37, 9, 38, 12)            # corridor north
    rect(24, 1, 42, 8)             # R6 boss arena
    g[15][33] = 'L'; g[16][33] = 'L'
    g[30][6] = 'U'; g[30][7] = 'U'
    g[29][6] = '@'
    # pillars
    for (x, y) in [(4, 14), (11, 14), (4, 17), (11, 17), (26, 2), (40, 2), (26, 7), (40, 7), (30, 4), (36, 4)]:
        g[y][x] = 'P'
    # chests
    g[3][11] = 'K'
    g[11][28] = 'c'
    g[14][40] = 'c'
    # torches on walls adjacent to floor
    for (x, y) in [(4, 25), (9, 25), (2, 11), (12, 11), (22, 9), (27, 9), (29, 0), (37, 0), (34, 12), (40, 12), (5, 1), (9, 1)]:
        if g[y][x] == '#':
            g[y][x] = 't'
    # bones decor
    rnd = random.Random(3)
    for _ in range(30):
        x, y = rnd.randrange(W), rnd.randrange(H)
        if g[y][x] == '_':
            g[y][x] = 'g'
    # enemies
    for (x, y, c) in [(9, 28, 'e'), (3, 13, 'k'), (12, 18, 'k'), (8, 16, 'v'),
                      (23, 12, 'v'), (27, 18, 'v'), (25, 15, 'v'), (28, 13, 'k'),
                      (4, 3, 'k'), (9, 4, 'k'), (36, 15, 'k'), (39, 17, 'k'), (35, 17, 'e')]:
        g[y][x] = c
    g[4][33] = 'B'
    return W, H, g


def check(name, W, H, g, passable_extra=""):
    start = None
    for y in range(H):
        for x in range(W):
            if g[y][x] == '@':
                start = (x, y)
    seen = {start}
    q = deque([start])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in seen:
                c = g[ny][nx]
                if c not in SOLID or c in passable_extra:
                    seen.add((nx, ny)); q.append((nx, ny))
    bad = []
    for y in range(H):
        for x in range(W):
            c = g[y][x]
            if c in "CUBe wkv123h".replace(' ', ''):
                if (x, y) not in seen:
                    bad.append((c, x, y))
            if c in "cKW":  # must have reachable neighbour
                if not any((x + dx, y + dy) in seen for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    bad.append((c, x, y))
    print(name, "unreachable:", bad, file=sys.stderr)
    return bad


def main(out):
    W, H, g = overworld()
    bad = check("overworld", W, H, g)
    # remove unreachable spawns/herbs
    for (c, x, y) in bad:
        if c in "ewvh":
            g[y][x] = '.'
    bad = check("overworld", W, H, g)
    assert not bad, bad
    W2, H2, d = dungeon()
    assert not check("dungeon", W2, H2, d, passable_extra="L")
    ow = "\n".join("".join(r) for r in g)
    dg = "\n".join("".join(r) for r in d)
    with open(out, "w") as f:
        f.write("# Generated by tools/gen_maps.py\nclass_name Maps\n\n")
        f.write('const OVERWORLD := """\n' + ow + '\n"""\n\n')
        f.write('const DUNGEON := """\n' + dg + '\n"""\n')
    print(ow); print(); print(dg)


if __name__ == "__main__":
    main(sys.argv[1])
