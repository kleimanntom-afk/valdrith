class_name Tavern
## Tavern games: "Knochenwürfel" (dice poker) and "Runenkarten" (own card game with the gods as suits).

const STAKES := [10, 50, 200, 1000]
const RANK_NAMES := ["Nichts", "Ein Paar", "Zwei Paare", "Drilling", "Kleine Straße", "Große Straße", "Full House", "Vierling", "Fünfling"]
const SUITS := ["solis", "umbra", "gaia", "ferrum"]
const SUIT_NAMES := {"solis": "Solis", "umbra": "Umbra", "gaia": "Gaia", "ferrum": "Ferrum"}
const SUIT_COLS := {"solis": Color("ffd860"), "umbra": Color("b090ff"), "gaia": Color("80e070"), "ferrum": Color("ff9a50")}
## each suit beats the next one in this circle: Solis > Umbra > Gaia > Ferrum > Solis
const BEATS := {"solis": "umbra", "umbra": "gaia", "gaia": "ferrum", "ferrum": "solis"}
const OPPONENTS := ["Würfel-Grete", "Alter Fenn", "Söldner Brakk", "Händlerin Mira", "Kartenhai Lusk", "Bruder Anselm"]


static func roll(n := 5, rng: RandomNumberGenerator = null) -> Array:
	var out := []
	for i in n:
		out.append(rng.randi_range(1, 6) if rng else randi_range(1, 6))
	return out


## [rank, tiebreak...] – bigger is better, compare lexicographically.
static func score(d: Array) -> Array:
	var cnt := {}
	for v in d:
		cnt[v] = int(cnt.get(v, 0)) + 1
	var groups := []
	for v in cnt:
		groups.append([int(cnt[v]), int(v)])
	groups.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] > b[1]))
	var s := d.duplicate()
	s.sort()
	var rank := 0
	if groups[0][0] == 5:
		rank = 8
	elif groups[0][0] == 4:
		rank = 7
	elif groups[0][0] == 3 and groups[1][0] == 2:
		rank = 6
	elif s == [2, 3, 4, 5, 6]:
		rank = 5
	elif s == [1, 2, 3, 4, 5]:
		rank = 4
	elif groups[0][0] == 3:
		rank = 3
	elif groups[0][0] == 2 and groups[1][0] == 2:
		rank = 2
	elif groups[0][0] == 2:
		rank = 1
	var out := [rank]
	for g in groups:
		out.append(g[1])
	return out


## 1 = a wins, -1 = b wins, 0 = draw
static func compare(a: Array, b: Array) -> int:
	for i in mini(a.size(), b.size()):
		if a[i] > b[i]:
			return 1
		if a[i] < b[i]:
			return -1
	return 0


static func rank_name(d: Array) -> String:
	return RANK_NAMES[int(score(d)[0])]


## NPC reroll: keeps groups, rerolls singles (keeps straights).
static func npc_keep(d: Array) -> Array:
	var sc := score(d)
	if int(sc[0]) in [4, 5, 6, 8]:
		return [true, true, true, true, true]
	var cnt := {}
	for v in d:
		cnt[v] = int(cnt.get(v, 0)) + 1
	var keep := []
	for v in d:
		keep.append(int(cnt[v]) >= 2 or (int(sc[0]) == 0 and int(v) == 6))
	return keep


# ------------------------------------------------------------------ Runenkarten
static func deck(rng: RandomNumberGenerator) -> Array:
	var d := []
	for s in SUITS:
		for v in range(1, 10):
			d.append([s, v])
	for i in range(d.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = d[i]
		d[i] = d[j]
		d[j] = tmp
	return d


## 1 = a wins, -1 = b wins, 0 = draw
static func card_vs(a: Array, b: Array) -> int:
	if BEATS[a[0]] == b[0]:
		return 1
	if BEATS[b[0]] == a[0]:
		return -1
	if int(a[1]) > int(b[1]):
		return 1
	if int(a[1]) < int(b[1]):
		return -1
	return 0


static func card_name(c: Array) -> String:
	return "%s %d" % [SUIT_NAMES[c[0]], int(c[1])]


## NPC card choice: try to win cheaply, otherwise throw the weakest card.
static func npc_card(hand: Array, vs: Array) -> int:
	var best := -1
	var best_v := 99
	for i in hand.size():
		if card_vs(hand[i], vs) > 0 and int(hand[i][1]) < best_v:
			best = i
			best_v = int(hand[i][1])
	if best >= 0:
		return best
	var low := 0
	for i in hand.size():
		if int(hand[i][1]) < int(hand[low][1]):
			low = i
	return low
