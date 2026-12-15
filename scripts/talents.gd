class_name Talents
## Talentbaum: every closed rift gives one talent point (flags.tp_earned, kept in New Game+).
## Three branches; a talent row opens once enough points sit in that branch.
## Plus Fertigkeits-Boni: at skill 25 / 50 / 75 you pick one of two bonuses for that skill.

const RESPEC_GOLD := 150   ## per spent point
const ROW_NEED := [0, 3, 6, 10]

## id: [branch, row, name, stat, value per rank, max rank, text ("%s" = total value)]
const LIST := {
	# --- Krieger
	"k_klinge": ["krieger", 0, "Klingenkunst", "atk", 2.0, 5, "Angriff +%s"],
	"k_haut": ["krieger", 0, "Eisenhaut", "def", 3.0, 5, "Rüstung +%s"],
	"k_blut": ["krieger", 0, "Zähes Blut", "hp", 8.0, 5, "Leben +%s"],
	"k_wucht": ["krieger", 1, "Wuchtige Hiebe", "crit", 0.02, 3, "Kritisch +%s"],
	"k_wall": ["krieger", 1, "Schildwall", "block", 0.03, 3, "Block +%s"],
	"k_feuer": ["krieger", 1, "Feuerfest", "res_fire", 0.06, 3, "Feuerresistenz +%s"],
	"k_rausch": ["krieger", 2, "Kampfrausch", "leech", 0.01, 3, "Lebensraub +%s"],
	"k_stand": ["krieger", 2, "Standhaft", "res_all", 0.03, 3, "Alle Resistenzen +%s"],
	"k_berserk": ["krieger", 2, "Berserker", "berserk", 0.2, 1, "Unter 40 %% Leben +%s Schaden"],
	"k_sturm": ["krieger", 3, "Klingensturm", "special_dmg", 0.1, 3, "Spezialattacken +%s Schaden"],
	"k_unbeugsam": ["krieger", 3, "Unbeugsam", "laststand", 1.0, 1, "Überlebe einmal pro Minute einen tödlichen Treffer"],
	"k_herr": ["krieger", 3, "Kriegsherr", "atk_pct", 0.05, 2, "Schwertschaden +%s"],
	# --- Waldläufer
	"w_auge": ["waldlaeufer", 0, "Scharfes Auge", "bow", 2.0, 5, "Bogen +%s"],
	"w_fuss": ["waldlaeufer", 0, "Leichtfuß", "speed", 2.0, 5, "Tempo +%s"],
	"w_instinkt": ["waldlaeufer", 0, "Jägerinstinkt", "crit", 0.01, 5, "Kritisch +%s"],
	"w_gift": ["waldlaeufer", 1, "Giftkunde", "res_poison", 0.06, 3, "Giftresistenz +%s"],
	"w_rolle": ["waldlaeufer", 1, "Ausweichkünstler", "dodge_cd", 0.1, 3, "Ausweichen lädt %s schneller"],
	"w_sammler": ["waldlaeufer", 1, "Sammler", "gather", 0.1, 3, "%s Chance auf doppelten Ertrag"],
	"w_durch": ["waldlaeufer", 2, "Durchschlag", "pierce", 0.1, 3, "%s Chance, dass Pfeile durchschlagen"],
	"w_frost": ["waldlaeufer", 2, "Frostfell", "res_frost", 0.06, 3, "Frostresistenz +%s"],
	"w_tier": ["waldlaeufer", 2, "Tierfreund", "pet", 0.1, 3, "Gefährte +%s Schaden"],
	"w_hagel": ["waldlaeufer", 3, "Pfeilhagel", "bow_pct", 0.05, 3, "Bogenschaden +%s"],
	"w_glueck": ["waldlaeufer", 3, "Glückspilz", "luck", 0.05, 3, "Beuteglück +%s"],
	"w_meister": ["waldlaeufer", 3, "Sparsamer Schütze", "arrow_save", 0.15, 1, "%s Chance, keinen Pfeil zu verbrauchen"],
	# --- Magier
	"m_macht": ["magier", 0, "Arkane Macht", "spell", 2.0, 5, "Magie +%s"],
	"m_quell": ["magier", 0, "Tiefer Quell", "mana", 8.0, 5, "Mana +%s"],
	"m_konz": ["magier", 0, "Konzentration", "regen", 0.3, 5, "Manaregen +%s"],
	"m_schatten": ["magier", 1, "Schattenschild", "res_shadow", 0.06, 3, "Schattenresistenz +%s"],
	"m_spar": ["magier", 1, "Sparsamkeit", "spell_cost", 0.05, 3, "Zauber kosten %s weniger"],
	"m_heil": ["magier", 1, "Heilkundig", "potion", 0.08, 3, "Tränke heilen %s mehr"],
	"m_zeit": ["magier", 2, "Zeitfluss", "cdr", 0.04, 3, "Abklingzeit −%s"],
	"m_durst": ["magier", 2, "Manadurst", "mana_kill", 2.0, 3, "Jeder Sieg gibt %s Mana"],
	"m_elem": ["magier", 2, "Elementarschild", "res_all", 0.03, 3, "Alle Resistenzen +%s"],
	"m_erz": ["magier", 3, "Erzmagier", "spell_pct", 0.05, 3, "Zauberschaden +%s"],
	"m_echo": ["magier", 3, "Zauberecho", "spell_free", 0.1, 2, "%s Chance, dass ein Zauber nichts kostet"],
	"m_funke": ["magier", 3, "Weltenherz-Funke", "res_all", 0.04, 1, "Alle Resistenzen +%s"],
}
const BRANCHES := {"krieger": "Krieger", "waldlaeufer": "Waldläufer", "magier": "Magier"}
const PCT := ["crit", "block", "res_fire", "res_frost", "res_poison", "res_shadow", "res_all", "leech", "berserk", "special_dmg",
	"atk_pct", "dodge_cd", "gather", "pierce", "pet", "bow_pct", "luck", "arrow_save", "spell_cost", "potion", "cdr", "spell_pct", "spell_free"]

## Fertigkeits-Boni: skill -> [[name A, stat, value], [name B, stat, value]] (value per chosen step)
const PERKS := {
	"schwert": [["Wucht", "atk", 3.0], ["Präzision", "crit", 0.02]],
	"bogen": [["Zugkraft", "bow", 3.0], ["Adlerauge", "crit", 0.02]],
	"magie": [["Machtwort", "spell", 3.0], ["Manafluss", "regen", 0.5]],
	"parieren": [["Schildarm", "block", 0.03], ["Gepanzert", "def", 4.0]],
	"heilkunde": [["Heilende Hände", "potion", 0.1], ["Gegengift", "res_poison", 0.06]],
	"zaehigkeit": [["Robust", "hp", 12.0], ["Abgehärtet", "res_all", 0.02]],
	"handwerk": [["Geschickt", "craft", 0.03], ["Sparsam", "gather", 0.05]],
	"schmieden": [["Feuerhände", "res_fire", 0.06], ["Hammerarm", "atk", 2.0]],
	"holzfaellen": [["Holzkenner", "gather", 0.06], ["Waldluft", "res_poison", 0.05]],
	"bergbau": [["Erzader", "gather", 0.06], ["Steinhaut", "def", 3.0]],
	"angeln": [["Geduld", "regen", 0.3], ["Eisangler", "res_frost", 0.06]],
	"kochen": [["Feinschmecker", "hp", 8.0], ["Würzkunde", "mana", 8.0]],
	"tierkunde": [["Rudelführer", "pet", 0.1], ["Wildes Herz", "speed", 2.0]],
	"landwirtschaft": [["Grüner Daumen", "gather", 0.05], ["Bauernkraft", "hp", 10.0]],
}
const PERK_AT := [25.0, 50.0, 75.0]


static func earned() -> int:
	return int(Game.flags.get("tp_earned", 0))


static func ranks() -> Dictionary:
	var d: Dictionary = Game.flags.get("talents", {})
	return d


static func rank(id: String) -> int:
	return int(ranks().get(id, 0))


static func spent() -> int:
	var n := 0
	for k in ranks():
		n += int(ranks()[k])
	return n


static func free_points() -> int:
	return maxi(0, earned() - spent())


static func in_branch(b: String) -> int:
	var n := 0
	for k in ranks():
		if LIST.has(k) and LIST[k][0] == b:
			n += int(ranks()[k])
	return n


static func row_open(b: String, row: int) -> bool:
	return in_branch(b) >= ROW_NEED[row]


static func can_learn(id: String) -> bool:
	var t: Array = LIST[id]
	return free_points() > 0 and rank(id) < int(t[5]) and row_open(t[0], int(t[1]))


static func learn(id: String) -> String:
	if not LIST.has(id):
		return ""
	if not can_learn(id):
		return "Dafür fehlen dir Talentpunkte." if free_points() <= 0 else ("Schon voll ausgebaut." if rank(id) >= int(LIST[id][5]) else "Diese Reihe ist noch gesperrt.")
	var d: Dictionary = ranks().duplicate()
	d[id] = rank(id) + 1
	Game.flags["talents"] = d
	invalidate()
	Game.play_sfx("skill", 0.0)
	return "%s (Rang %d)" % [LIST[id][2], int(d[id])]


static func respec_cost() -> int:
	return spent() * RESPEC_GOLD


static func respec() -> String:
	if spent() <= 0:
		return "Du hast noch keine Talente gelernt."
	var c := respec_cost()
	if int(Game.inv.get("gold", 0)) < c:
		return "Neu verteilen kostet %d Gold." % c
	Game.inv["gold"] = int(Game.inv["gold"]) - c
	Game.flags["talents"] = {}
	invalidate()
	return "Alle Talentpunkte sind wieder frei (−%d Gold)." % c


static func value_text(stat: String, v: float) -> String:
	if PCT.has(stat):
		return "%d %%" % roundi(v * 100.0)
	if stat == "regen":
		return "%.1f" % v
	return "%d" % roundi(v)


static func describe(id: String, r := -1) -> String:
	var t: Array = LIST[id]
	var n := r if r >= 0 else maxi(1, rank(id))
	return str(t[6]) % value_text(str(t[3]), float(t[4]) * n) if str(t[6]).contains("%s") else str(t[6])


## Sum of a stat from talents and chosen skill bonuses (cached per frame).
static var _cache := {}
static var _cache_frame := -1


static func bonus(stat: String) -> float:
	var fr := Engine.get_process_frames()
	if fr != _cache_frame:
		_cache_frame = fr
		_cache = {}
	if _cache.has(stat):
		return _cache[stat]
	var v := 0.0
	var rk := ranks()
	for k in rk:
		if LIST.has(k) and LIST[k][3] == stat:
			v += float(LIST[k][4]) * int(rk[k])
	var pk: Dictionary = Game.flags.get("perks", {})
	for s in pk:
		if not PERKS.has(s):
			continue
		for ch in pk[s]:
			var c := str(ch)
			if c == "a" or c == "b":
				var p: Array = PERKS[s][0 if c == "a" else 1]
				if p[1] == stat:
					v += float(p[2])
	_cache[stat] = v
	return v


static func invalidate() -> void:
	_cache_frame = -1


# ------------------------------------------------------------------ skill bonuses
static func perk_choices(skill: String) -> Array:
	var pk: Dictionary = Game.flags.get("perks", {})
	var a: Array = pk.get(skill, ["", "", ""])
	return a


## Index of the next step that can be chosen now (-1 = none).
static func perk_open(skill: String) -> int:
	if not PERKS.has(skill):
		return -1
	var ch := perk_choices(skill)
	for i in PERK_AT.size():
		if str(ch[i]) == "" and float(Game.skills.get(skill, 0.0)) >= PERK_AT[i]:
			return i
	return -1


static func perks_pending() -> int:
	var n := 0
	for s in PERKS:
		if perk_open(s) >= 0:
			n += 1
	return n


static func choose_perk(skill: String, ab: String) -> String:
	var i := perk_open(skill)
	if i < 0:
		return ""
	var pk: Dictionary = Game.flags.get("perks", {}).duplicate()
	var a: Array = perk_choices(skill).duplicate()
	a[i] = ab
	pk[skill] = a
	Game.flags["perks"] = pk
	invalidate()
	Game.play_sfx("skill", 0.0)
	var p: Array = PERKS[skill][0 if ab == "a" else 1]
	return "%s: %s (%s +%s)" % [Game.SKILL_NAMES[skill], p[0], stat_name(str(p[1])), value_text(str(p[1]), float(p[2]))]


static func stat_name(stat: String) -> String:
	return {"atk": "Angriff", "bow": "Bogen", "spell": "Magie", "def": "Rüstung", "hp": "Leben", "mana": "Mana", "regen": "Manaregen",
		"crit": "Kritisch", "block": "Block", "speed": "Tempo", "potion": "Tränke", "res_poison": "Giftresistenz", "res_fire": "Feuerresistenz",
		"res_frost": "Frostresistenz", "res_all": "Alle Resistenzen", "craft": "Herstellen", "gather": "Ertrag", "pet": "Gefährte"}.get(stat, stat)
