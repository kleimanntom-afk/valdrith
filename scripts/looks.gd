class_name Looks
## Hero appearance (character creation): stored in Game.flags["look"], drawn by View3D.apply_look.

const SEX := [["m", "Männlich"], ["f", "Weiblich"]]
## [id, name, head model, extra hair piece, who may pick it ("" = both)]
const HAIR := [
	["kurz", "Kurz", "Knight", "", ""],
	["lang", "Lang", "Rogue", "", ""],
	["dutt", "Dutt", "Mage", "", ""],
	["zopf", "Pferdeschwanz", "Knight", "zopf", ""],
	["zoepfe", "Zwei Zöpfe", "Rogue", "zoepfe", ""],
	["irokese", "Irokese", "Knight", "irokese", ""],
	["glatze", "Glatze & Rauschebart", "Barbarian", "", "m"],
]
const HAIR_COLS := [
	["Braun", Color(0.42, 0.25, 0.14)], ["Schwarz", Color(0.1, 0.09, 0.1)], ["Blond", Color(0.9, 0.72, 0.38)],
	["Rot", Color(0.7, 0.24, 0.1)], ["Grau", Color(0.6, 0.6, 0.62)], ["Weiß", Color(0.93, 0.92, 0.9)],
	["Kupfer", Color(0.78, 0.42, 0.2)], ["Violett", Color(0.45, 0.25, 0.65)],
]
const EYE_COLS := [
	["Braun", Color(0.38, 0.22, 0.1)], ["Blau", Color(0.2, 0.45, 0.9)], ["Grün", Color(0.2, 0.62, 0.3)],
	["Grau", Color(0.55, 0.58, 0.62)], ["Bernstein", Color(0.85, 0.55, 0.12)], ["Violett", Color(0.6, 0.3, 0.9)],
]
const SKINS := [
	["Hell", Color(1.0, 0.86, 0.76)], ["Rosig", Color(1.0, 0.78, 0.7)], ["Oliv", Color(0.86, 0.68, 0.5)],
	["Gebräunt", Color(0.75, 0.52, 0.36)], ["Braun", Color(0.56, 0.37, 0.24)], ["Dunkel", Color(0.36, 0.23, 0.15)],
]
const SCARS := [["keine", "Keine"], ["wange", "Wange"], ["auge", "Über dem Auge"], ["kreuz", "Kreuz"], ["kinn", "Kinn"]]
const BEARDS := [["keiner", "Keiner"], ["stoppel", "Stoppeln"], ["kinn", "Kinnbart"], ["schnurr", "Schnurrbart"], ["voll", "Vollbart"]]
const EARRINGS := [["keine", "Keine"], ["stecker", "Stecker"], ["ringe", "Ringe"], ["haenger", "Hänger"]]

## mean brightness of the original hair / skin / eye texels per KayKit texture (for recolouring)
const REF := {"rogue": Vector3(0.45, 0.766, 0.132), "barbarian": Vector3(0.5, 0.788, 0.121),
	"knight": Vector3(0.678, 0.8, 0.121), "mage": Vector3(0.179, 0.792, 0.132)}


static func default_look() -> Dictionary:
	return {"sex": "m", "hair": 0, "hair_col": 0, "eye": 0, "skin": 0, "scar": 0, "beard": 0, "ear": 0}


static func get_look() -> Dictionary:
	var l: Dictionary = default_look()
	var s = Game.flags.get("look", {})
	if typeof(s) == TYPE_DICTIONARY:
		for k in s:
			l[k] = s[k]
	return l


static func has_look() -> bool:
	return Game.flags.has("look")


## Options of one field that fit the chosen sex: Array of [index, name].
static func options(field: String, sex: String) -> Array:
	var out := []
	match field:
		"sex":
			for i in SEX.size():
				out.append([i, SEX[i][1]])
		"hair":
			for i in HAIR.size():
				if HAIR[i][4] == "" or HAIR[i][4] == sex:
					out.append([i, HAIR[i][1]])
		"hair_col":
			for i in HAIR_COLS.size():
				out.append([i, HAIR_COLS[i][0]])
		"eye":
			for i in EYE_COLS.size():
				out.append([i, EYE_COLS[i][0]])
		"skin":
			for i in SKINS.size():
				out.append([i, SKINS[i][0]])
		"scar":
			for i in SCARS.size():
				out.append([i, SCARS[i][1]])
		"beard":
			if sex == "m":
				for i in BEARDS.size():
					out.append([i, BEARDS[i][1]])
		"ear":
			if sex == "f":
				for i in EARRINGS.size():
					out.append([i, EARRINGS[i][1]])
	return out


const FIELDS := [["sex", "Geschlecht"], ["hair", "Frisur"], ["hair_col", "Haarfarbe"], ["eye", "Augenfarbe"],
	["skin", "Hautfarbe"], ["scar", "Narbe"], ["beard", "Bart"], ["ear", "Ohrringe"]]


## Steps the field by d (wrapping), skipping options the sex cannot use.
static func step(l: Dictionary, field: String, d: int) -> void:
	if field == "sex":
		l["sex"] = "f" if l["sex"] == "m" else "m"
		fix(l)
		return
	var opts := options(field, str(l["sex"]))
	if opts.is_empty():
		return
	var cur := 0
	for i in opts.size():
		if int(opts[i][0]) == int(l.get(field, 0)):
			cur = i
	l[field] = int(opts[posmod(cur + d, opts.size())][0])


static func value_name(l: Dictionary, field: String) -> String:
	if field == "sex":
		return "Männlich" if l["sex"] == "m" else "Weiblich"
	for o in options(field, str(l["sex"])):
		if int(o[0]) == int(l.get(field, 0)):
			return o[1]
	return "–"


## Keeps a look consistent after a sex change.
static func fix(l: Dictionary) -> void:
	var h: Array = HAIR[clampi(int(l["hair"]), 0, HAIR.size() - 1)]
	if h[4] != "" and h[4] != l["sex"]:
		l["hair"] = 1 if l["sex"] == "f" else 0
	if l["sex"] == "f":
		l["beard"] = 0
	else:
		l["ear"] = 0


static func randomize_look(l: Dictionary) -> void:
	var sex: String = str(l["sex"])
	for f in FIELDS:
		if f[0] == "sex":
			continue
		var opts := options(f[0], sex)
		if not opts.is_empty():
			l[f[0]] = int(opts[randi() % opts.size()][0])
	if randf() < 0.5:
		l["scar"] = 0


static func save_look(l: Dictionary) -> void:
	Game.flags["look"] = l.duplicate()
