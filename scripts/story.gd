class_name Story
extends RefCounted
## Story, chapters, rift guardians and region quests (lore after Tom's "Aetheria" design).

const CHAPTERS := [
	{"title": "Kapitel I – Die Risse erwachen", "lines": [
		"Vor Zeitaltern schuf das Weltenherz die Welt Aetheria aus der Leere. Es war die Quelle aller Magie.",
		"Dann kam die Große Zersplitterung. Das Herz zerbrach, die Magie wurde wild, Reiche fielen.",
		"Jetzt reißen überall Risse auf. Violette Schleier aus Leere-Licht legen sich um die Täler von Valdrith.",
		"Nur wer den Riss eines Gebiets schließt, löst seine Schleier. Beginne im Hollerbrunner Tal."]},
	{"title": "Kapitel II – Verlorene Städte", "lines": [
		"Hinter den Schleiern liegen die Ruinen der alten Städte. Die Königsgarde hält Westmark nur mit Mühe.",
		"Hauptmann Reinhold sucht Freiwillige: Wer die Risse schließt, gibt den Menschen ihre Straßen zurück."]},
	{"title": "Kapitel III – Krieg der Fraktionen", "lines": [
		"In der Frostmark streiten der Arkane Zirkel und der Kult des Abgrunds um die Splitter.",
		"Der Zirkel will das Weltenherz heilen. Der Kult will es endgültig zerbrechen und die Leere hereinlassen."]},
	{"title": "Kapitel IV – Rückkehr der Erstgeborenen", "lines": [
		"Die Erstgeborenen, uralte Wesen, die einst Magie und Wirklichkeit verstanden, sind zurück.",
		"Doch die Risse haben sie verändert. Die Waldhüter von Tannfurt fürchten, dass sie die Leere selbst anbeten."]},
	{"title": "Kapitel V – Das Weltenherz", "lines": [
		"Omarin von der Händlerliga hat alte Karten gefunden: Die Splitter rufen einander.",
		"Wer alle fünf vereint, kann das Weltenherz neu schmieden. Oder es für immer vernichten."]},
	{"title": "Kapitel VI – Jenseits der Wirklichkeit", "lines": [
		"Die Wahrheit liegt offen: Das Weltenherz zerbrach durch Verrat. Ein Erstgeborener wollte seine Macht allein.",
		"Man nennt ihn heute den Schattenkönig. Seine Zitadelle steht dort, wo der Urriss klafft."]},
]

## Rift guardians, picked per biome in region order: [name, body ("boss"/"witch"), tint]
const GUARDIAN_POOLS := {
	"meadow": [
		["Grauzahn, der Rissling", "boss", Color(0.85, 0.8, 1.0)],
		["Vargrim, der Waldtyrann", "boss", Color(0.7, 1.0, 0.65)],
		["Sirra, die Dornenweberin", "witch", Color(0.8, 1.1, 0.6)],
		["Brakkus, der Moosriese", "boss", Color(0.6, 0.9, 0.55)],
		["Borkhild, die Rindenmutter", "witch", Color(0.85, 0.75, 0.55)],
		["Varek, der gefallene Hauptmann", "boss", Color(0.9, 0.85, 0.75)],
		["Melisande, die Blütenhexe", "witch", Color(1.2, 0.8, 1.0)],
		["Ulfrik, der Wolfskönig", "boss", Color(0.75, 0.75, 0.8)],
		["Die Aschenwitwe", "witch", Color(0.6, 0.55, 0.6)],
		["Gorrak, der Hügelbrecher", "boss", Color(1.0, 0.8, 0.6)],
		["Ilsa, die Verlorene", "witch", Color(0.8, 0.8, 1.1)],
		["Tarrok, der Hügeltroll", "boss", Color(0.7, 0.85, 0.6)],
		["Die Graue Äbtissin", "witch", Color(0.8, 0.8, 0.85)],
		["Sir Aldric, der Eidbrecher", "boss", Color(0.95, 0.9, 1.1)],
		["Wenna, die Krähenruferin", "witch", Color(0.5, 0.5, 0.6)],
		["Raggar, der Keilerfürst", "boss", Color(0.9, 0.7, 0.55)],
		["Magister Corvin, der Abtrünnige", "witch", Color(0.75, 0.6, 1.2)],
		["Hroldar, Kultführer des Abgrunds", "boss", Color(0.6, 0.45, 0.8)],
		["Die Flüsternde im Hain", "witch", Color(0.6, 1.0, 0.8)],
		["Brom, der Steinmetz der Leere", "boss", Color(0.75, 0.7, 0.9)],
		["Isolde, die Spiegelmagierin", "witch", Color(0.9, 1.0, 1.25)],
		["Eldrion, der Erste Jäger", "boss", Color(1.0, 0.95, 0.7)],
		["Nymara, die Erstgeborene", "witch", Color(1.1, 0.9, 1.2)],
		["Durgan, der Erzschmied", "boss", Color(1.1, 0.8, 0.6)],
		["Fenja, die Sturmjägerin", "witch", Color(0.75, 0.95, 1.2)],
		["Kael, der Splitterwächter", "boss", Color(0.7, 0.9, 1.2)],
		["Ossira, die Zeitweberin", "witch", Color(1.2, 1.1, 0.7)],
		["Faolan, Hüter des Hains", "boss", Color(0.7, 1.1, 0.7)],
		["Lyria, die Lichtlose", "witch", Color(0.5, 0.45, 0.7)],
		["Kommandant Ashkar", "boss", Color(1.1, 0.75, 0.55)],
		["Die Stimme Umbras", "witch", Color(0.5, 0.4, 0.8)],
		["Der Namenlose Ritter", "boss", Color(0.55, 0.55, 0.65)],
		["Orlok, der Grabwächter", "boss", Color(0.7, 0.7, 0.6)],
		["Die Dornenkrone", "witch", Color(0.7, 1.0, 0.55)],
		["Hagen Eisenfaust, der Verräter", "boss", Color(0.85, 0.85, 0.95)],
		["Die Herrin der Lichtung", "witch", Color(1.1, 1.15, 0.8)],
	],
	"snow": [
		["Frostfang", "boss", Color(0.7, 0.9, 1.3)],
		["Die Weiße Seherin", "witch", Color(0.9, 0.95, 1.3)],
		["Thrym, der Eisriese", "boss", Color(0.6, 0.85, 1.3)],
		["Skadi, die Firnhexe", "witch", Color(0.8, 0.95, 1.25)],
		["Jarnvald, der Eisherzog", "boss", Color(0.75, 0.8, 1.2)],
		["Die Gletscherbraut", "witch", Color(0.85, 1.0, 1.3)],
		["Hrimgar, der Frostwurm", "boss", Color(0.6, 0.95, 1.2)],
		["Vintra, die Nordlichtweberin", "witch", Color(0.7, 1.2, 1.0)],
		["Kalmar, der Schneeschlächter", "boss", Color(0.9, 0.9, 1.1)],
		["Ymira, die Sturmkönigin", "witch", Color(0.7, 0.9, 1.3)],
		["Bjarn, der Hagelfürst", "boss", Color(0.8, 0.85, 1.0)],
		["Ysolde, die Eiszeitige", "witch", Color(0.95, 1.0, 1.35)],
	],
	"desert": [
		["Sethra, die Dünenwandlerin", "witch", Color(1.25, 1.0, 0.6)],
		["Zahir, der Dünenreiter", "boss", Color(1.2, 0.95, 0.65)],
		["Khepra, die Skarabäenkönigin", "witch", Color(0.8, 1.1, 0.9)],
		["Ashur, der Glutsteinwächter", "boss", Color(1.2, 0.7, 0.5)],
		["Die Sandmutter", "witch", Color(1.2, 1.05, 0.75)],
		["Glutherz, der Flammenfürst", "boss", Color(1.3, 0.7, 0.4)],
		["Nefari, die Fata Morgana", "witch", Color(1.1, 0.9, 1.2)],
		["Rashk, der Skorpionfürst", "boss", Color(1.0, 0.6, 0.45)],
		["Die Salzkönigin", "witch", Color(1.25, 1.2, 1.15)],
		["Azhul, der Sonnenfresser", "boss", Color(1.3, 1.0, 0.5)],
		["Malika, die Aschenseherin", "witch", Color(0.8, 0.7, 0.7)],
		["Oszar, der Sonnenschmied", "boss", Color(1.3, 0.9, 0.55)],
	],
	"moor": [
		["Die Nebelmutter", "witch", Color(0.7, 0.95, 0.9)],
		["Morwen, die Sumpfhexe", "witch", Color(0.55, 0.8, 0.5)],
		["Ghul Barthel, der Moorwächter", "boss", Color(0.6, 0.75, 0.55)],
		["Die Krötenkönigin", "witch", Color(0.6, 1.0, 0.5)],
		["Grimmholt, der Ertrunkene", "boss", Color(0.55, 0.7, 0.75)],
		["Die Irrlichtkönigin", "witch", Color(0.7, 1.2, 1.0)],
	],
}
const FINAL_GUARDIAN := ["Der Wächter der Leere", "boss", Color(0.45, 0.35, 0.75)]

## Index of the last region (Schattenlande, Urriss); set from data/regions.json.
static var LAST := 59
static var GUARDIANS: Array = []
## Extra requirements before a region's rift can be closed: region -> [[flag, hint], ...]
static var RIFT_REQ := {}
const REQ_TEXT := {
	"boss_dead": "Besiege Morgrath in der Gruft von Morvenhall",
	"boss2_dead": "Besiege Ulgra im Versunkenen Tempel",
	"boss4_dead": "Besiege Zirra im Grab der Sandkönigin",
	"boss3_dead": "Besiege Kaldor im Frostthron",
	"boss5_dead": "Besiege den Schattenkönig in der Schattenzitadelle",
}


## Builds guardians and rift requirements for the loaded region list.
static func setup_regions(regions: Array, req: Dictionary) -> void:
	LAST = regions.size() - 1
	GUARDIANS = []
	var used := {}
	for k in regions.size():
		if k == LAST:
			GUARDIANS.append(FINAL_GUARDIAN)
			continue
		var b := str(regions[k]["biome"])
		if not GUARDIAN_POOLS.has(b):
			b = "meadow"
		var pool: Array = GUARDIAN_POOLS[b]
		var i: int = used.get(b, 0)
		used[b] = i + 1
		var g: Array = pool[i % pool.size()].duplicate()
		if i >= pool.size():
			g[0] = str(g[0]) + " der Wiedergekehrte"
		GUARDIANS.append(g)
	RIFT_REQ = {}
	for f in req:
		var rk := int(req[f])
		if not RIFT_REQ.has(rk):
			RIFT_REQ[rk] = []
		RIFT_REQ[rk].append([str(f), REQ_TEXT.get(str(f), "Besiege den Wächter")])


## Name of the flag set when the final rift (Urriss) is closed.
static func final_flag() -> String:
	return "rift_%d" % LAST


const RIFT_LINES := [
	"Der Riss schließt sich mit einem Donnerschlag. Die Luft wird still.",
	"Das Leere-Licht erlischt. Irgendwo hinter dir löst sich ein Schleier auf.",
	"Die Ränder des Risses glühen ein letztes Mal und fallen in sich zusammen.",
	"Der Boden bebt, dann ist der Riss fort. Nur ein Splitter Rissglas bleibt zurück.",
]

const BIOME_ENEMIES := {
	"meadow": ["slime", "wolf", "bat"], "forest": ["wolf", "slime", "bat"], "snow": ["wolf", "skeleton"],
	"desert": ["skeleton", "slime"], "moor": ["toad", "wisp", "slime"], "shadow": ["skeleton", "wisp", "wolf"],
}
const BIOME_GOODS := {
	"meadow": [["holz", "holzfaellen"], ["kraeuter", "heilkunde"], ["felle", "handwerk"]],
	"forest": [["holz", "holzfaellen"], ["felle", "handwerk"], ["kraeuter", "heilkunde"]],
	"snow": [["frostkristall", "magie"], ["golemkern", "schmieden"], ["felle", "handwerk"]],
	"desert": [["sonnenstaub", "magie"], ["chitin", "handwerk"], ["essenz", "schmieden"]],
	"moor": [["pilze", "heilkunde"], ["giftdruese", "handwerk"], ["spinnenseide", "handwerk"]],
	"shadow": [["rissglas", "magie"], ["essenz", "schmieden"], ["erz", "bergbau"]],
}
## Monster families per region: [kind, variant, weight]
static func region_monsters(k: int, biome: String) -> Array:
	return _old_monsters(k, biome) + MonsterAI.region_extra(k, biome)


static func _old_monsters(k: int, biome: String) -> Array:
	k = k / 2
	match biome:
		"snow":
			return [["wolf", "frost", 3], ["skeleton", "frost", 2], ["golem", "frost", 1 + k / 12]]
		"desert":
			return [["scorpion", "", 3], ["skeleton", "sand", 2], ["slime", "sand", 1], ["golem", "sand", 1]]
		"moor":
			return [["toad", "", 3], ["wisp", "", 2], ["spider", "", 2], ["slime", "", 1]]
		"shadow":
			return [["shade", "", 3], ["skeleton", "schatten", 2], ["wolf", "schatten", 2], ["golem", "schatten", 1]]
	if k <= 1:
		return [["slime", "", 3], ["wolf", "", 2], ["bat", "", 1]]
	if k <= 3:
		return [["slime", "", 2], ["wolf", "", 2], ["spider", "", 2], ["bat", "", 1]]
	if k <= 9:
		return [["wolf", "", 2], ["spider", "", 2], ["bat", "", 1], ["bear", "", 1 + k / 7]]
	return [["bear", "", 2], ["spider", "", 2], ["golem", "", 2], ["wolf", "riss", 1], ["shade", "", k / 20]]


const KIND_NAMES := {"slime": "Schleime", "wolf": "Wölfe", "bat": "Flatterer", "skeleton": "Gerippe", "toad": "Moorkröten", "wisp": "Irrlichter",
	"spider": "Höhlenspinnen", "golem": "Steingolems", "scorpion": "Glutskorpione", "bear": "Grizzlys", "shade": "Schemen"}
const GOOD_NAMES := {"holz": "Holz", "kraeuter": "Kräuter", "felle": "Felle", "frostkristall": "Frostkristalle", "erz": "Erz",
	"sonnenstaub": "Sonnenstaub", "essenz": "Magische Essenz", "pilze": "Moorpilze", "giftdruese": "Giftdrüsen", "rissglas": "Rissglas",
	"spinnenseide": "Spinnenseide", "golemkern": "Golemkerne", "chitin": "Chitinplatten"}
const COMBAT := ["schwert", "bogen", "magie"]
const MONSTER_ONE := {"keiler": "Hauerzahn", "wegelagerer": "Messer-Jost", "schuetze": "Bolzen-Bert", "barbar": "Felsfaust", "knochenritter": "Der Rostige",
	"beschwoerer": "Grabflüsterer", "harpyie": "Sturmkralle", "pilzling": "Sporenvater", "borke": "Altborke", "frostgeist": "Eiswisper",
	"sandwurm": "Dünenschlund", "glutwesen": "Aschenherz", "krabbe": "Scherenkönig", "mumie": "Der Verhüllte", "phantom": "Nachtklinge"}


static func kind_names(kind: String) -> String:
	return str(KIND_NAMES.get(kind, MonsterAI.NAMES.get(kind, kind)))


## Three quests per region. Deterministic so they survive saving.
static func quests(k: int, reg: Dictionary, dungeon: Array) -> Array:
	var biome: String = reg["biome"]
	var lvl: int = int(reg["level"]) + Game.ng_bonus()
	var out := []
	var fam := region_monsters(k, biome)
	var kind: String = fam[k % fam.size()][0]
	var n := 6 + k / 3
	out.append({"type": "kill", "target": kind, "n": n, "giver": "Königsgarde",
		"title": "Jagd: %d %s" % [n, kind_names(kind)],
		"text": "Die Königsgarde bittet: Erlege %d %s in %s." % [n, kind_names(kind), reg["name"]],
		"gold": 15 * lvl + 10, "skill": COMBAT[k % 3], "xp": 1.2 + lvl * 0.05, "item": k % 2 == 1})
	var goods: Array = BIOME_GOODS.get(biome, BIOME_GOODS["meadow"])
	var g: Array = goods[k % goods.size()]
	var gn := 4 + k / 4
	if g[0] in ["essenz", "rissglas", "golemkern"]:
		gn = 2 + k / 10
	out.append({"type": "collect", "target": g[0], "n": gn, "giver": "Händlerliga",
		"title": "Lieferung: %d %s" % [gn, GOOD_NAMES[g[0]]],
		"text": "Die Händlerliga zahlt gut für %d %s." % [gn, GOOD_NAMES[g[0]]],
		"gold": 25 * lvl + 20, "skill": g[1], "xp": 1.5 + lvl * 0.05, "item": false})
	if not dungeon.is_empty():
		out.append({"type": "dungeon", "target": dungeon[0], "n": 1, "giver": "Arkaner Zirkel",
			"title": "Erkundung: %s" % dungeon[1],
			"text": "Der Arkane Zirkel will wissen, was in %s lauert. Öffne dort eine Truhe." % dungeon[1],
			"gold": 30 * lvl, "skill": ["parieren", "zaehigkeit"][k % 2], "xp": 2.0 + lvl * 0.05, "item": true})
	else:
		out.append({"type": "elite", "target": "", "n": 1 + k / 12, "giver": "Waldhüter",
			"title": "Bedrohung: Elite-Gegner",
			"text": "Die Waldhüter melden eine Bestie in %s. Besiege %d Elite-Gegner dort." % [reg["name"], 1 + k / 12],
			"gold": 30 * lvl, "skill": ["parieren", "zaehigkeit"][k % 2], "xp": 2.0 + lvl * 0.05, "item": true})
	return out


## ------------------------------------------------------------------ wandering NPCs
## One per region: [name, model, tint]. Model index into Npc.WANDER_BODIES.
const WANDERERS := [
	["Hirtin Wiebke", 1, Color(1.0, 0.9, 0.75)], ["Pilger Anselm", 3, Color(0.9, 0.85, 0.7)], ["Bäuerin Grete", 1, Color(1.0, 0.85, 0.65)],
	["Kräuterfrau Ilse", 2, Color(0.8, 1.0, 0.75)], ["Torfstecher Jost", 0, Color(0.75, 0.7, 0.6)], ["Novizin Liesel", 3, Color(0.85, 0.8, 1.0)],
	["Kartograf Edrik", 1, Color(1.0, 0.95, 0.8)], ["Waldläuferin Svea", 2, Color(0.75, 0.95, 0.7)], ["Spielmann Fiete", 1, Color(1.0, 0.75, 0.75)],
	["Köhler Bruno", 0, Color(0.6, 0.55, 0.5)], ["Pelzhändler Ragnar", 0, Color(0.85, 0.9, 1.0)], ["Eisfischerin Tove", 2, Color(0.8, 0.9, 1.1)],
	["Bergführer Halvar", 4, Color(0.9, 0.95, 1.05)], ["Gardistin Brann", 4, Color(0.95, 0.95, 1.0)], ["Runenleser Oddvar", 3, Color(0.75, 0.85, 1.1)],
	["Froschfänger Mats", 1, Color(0.8, 0.9, 0.7)], ["Winzerin Rosa", 1, Color(1.05, 0.85, 0.8)], ["Steinmetz Gerold", 0, Color(0.8, 0.8, 0.8)],
	["Heilerin Almut", 3, Color(1.0, 1.0, 0.9)], ["Imker Detlef", 1, Color(1.1, 1.0, 0.6)], ["Wurzelhexe Morla", 2, Color(0.6, 0.8, 0.55)],
	["Karawanenführer Sadik", 1, Color(1.1, 0.95, 0.7)], ["Sternendeuterin Nailah", 3, Color(1.0, 0.9, 1.1)], ["Söldner Varek", 4, Color(0.9, 0.8, 0.7)],
	["Archäologin Fenja", 2, Color(1.05, 0.95, 0.75)], ["Salzsieder Kasim", 1, Color(1.1, 1.0, 0.85)], ["Ordensritter Leomar", 4, Color(1.0, 1.0, 1.1)],
	["Kristallsucher Yorr", 0, Color(0.75, 0.85, 1.15)], ["Sturmrufer Eskil", 3, Color(0.85, 0.9, 1.15)], ["Abtrünnige Sera", 2, Color(0.7, 0.6, 0.9)],
]
const KIND_ONE := {"slime": "Schleimer", "wolf": "Graufang", "bat": "Nachtflügel", "skeleton": "Knochenmann", "toad": "Sumpfmaul", "wisp": "Irrschein",
	"spider": "Spinnmutter", "golem": "Felsenherz", "scorpion": "Glutstachel", "bear": "Pranke", "shade": "Schemen"}
const BOUNTY_TITLES := ["der Schlächter", "die Bestie", "der Graue", "die Alte", "der Unhold", "die Plage", "der Wilde", "der Verfluchte"]


## The wanderer quest of region k. type: fetch / escort / bounty.
static func wanderer_quest(k: int, reg: Dictionary) -> Dictionary:
	var w: Array = WANDERERS[k % WANDERERS.size()]
	var lvl := int(reg["level"]) + Game.ng_bonus()
	var biome: String = reg["biome"]
	var q := {"name": w[0], "body": w[1], "tint": w[2], "gold": 40 * lvl + 40, "xp": 2.5 + lvl * 0.08, "lvl": lvl}
	match k % 3:
		0:
			var goods: Array = BIOME_GOODS.get(biome, BIOME_GOODS["meadow"])
			var g: Array = goods[(k + 1) % goods.size()]
			var n := 3 + k / 5
			if g[0] in ["essenz", "rissglas", "golemkern"]:
				n = 1 + k / 12
			q.merge({"type": "fetch", "target": g[0], "n": n, "skill": g[1],
				"title": "%s: %d %s" % [w[0], n, GOOD_NAMES[g[0]]],
				"ask": ["Bitte, ich brauche dringend %d %s. Ohne sie überstehe ich die nächsten Tage nicht." % [n, GOOD_NAMES[g[0]]],
					"Bring sie mir, und ich zahle dich gut. Ich warte hier."],
				"thanks": "Du bist ein Segen! Nimm das, du hast es dir verdient."})
		1:
			q.merge({"type": "escort", "skill": COMBAT[k % 3],
				"title": "Eskorte: %s" % w[0],
				"ask": ["Die Wege sind voller Bestien, seit der Riss aufgebrochen ist. Allein komme ich nicht durch.",
					"Begleite mich bis zum Ziel. Bleib in meiner Nähe und halte mir die Biester vom Leib!"],
				"thanks": "Wir haben es geschafft! Ohne dich wäre ich jetzt Wolfsfutter. Hier, dein Lohn."})
		_:
			var fam := region_monsters(k, biome)
			var kind: String = fam[(k / 3) % fam.size()][0]
			var bname := "%s %s" % [KIND_ONE.get(kind, MONSTER_ONE.get(kind, "Biest")), BOUNTY_TITLES[k % BOUNTY_TITLES.size()]]
			q.merge({"type": "bounty", "target": kind, "boss_name": bname, "skill": COMBAT[(k + 1) % 3],
				"title": "Kopfgeld: %s" % bname,
				"ask": ["Ein Ungeheuer streift hier umher, man nennt es %s. Es hat schon drei Reisende gerissen." % bname,
					"Es haust nicht weit von hier. Erlege es, und das Kopfgeld gehört dir."],
				"thanks": "Es ist tot? Endlich können wir wieder ruhig schlafen! Hier ist das Kopfgeld."})
	return q
