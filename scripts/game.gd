extends Node
## Global game state: skills, inventory, flags, saving and audio.

signal skill_gained(skill: String, amount: float, value: float)
signal toast(text: String, color: Color)

const SKILL_ORDER := ["schwert", "bogen", "magie", "parieren", "heilkunde", "zaehigkeit",
	"handwerk", "schmieden", "holzfaellen", "bergbau"]
const SKILL_NAMES := {
	"schwert": "Schwertkampf", "bogen": "Bogenschießen", "magie": "Magie",
	"parieren": "Parieren", "heilkunde": "Heilkunde", "zaehigkeit": "Zähigkeit",
	"handwerk": "Handwerk", "schmieden": "Schmiedekunst", "holzfaellen": "Holzfällen", "bergbau": "Bergbau",
}
const ITEM_NAMES := {
	"gold": "Gold", "holz": "Holz", "kraeuter": "Kräuter", "erz": "Erz",
	"pfeile": "Pfeile", "trank": "Heiltränke", "schluessel": "Schlüssel", "splitter": "Kronensplitter", "pilze": "Moorpilze", "felle": "Felle", "essenz": "Magische Essenz",
}
const RECIPES := [
	{"id": "pfeile", "name": "Pfeile schnitzen", "skill": "handwerk", "cost": {"holz": 1}},
	{"id": "trank", "name": "Heiltrank brauen", "skill": "heilkunde", "cost": {"kraeuter": 2}},
	{"id": "lederkappe", "name": "Lederkappe", "skill": "handwerk", "cost": {"felle": 2}, "min": 5.0},
	{"id": "lederwams", "name": "Lederwams", "skill": "handwerk", "cost": {"felle": 4}, "min": 10.0},
	{"id": "holzschild", "name": "Holzschild", "skill": "handwerk", "cost": {"holz": 4}, "min": 8.0},
	{"id": "langbogen", "name": "Langbogen", "skill": "handwerk", "cost": {"holz": 6, "felle": 1}, "min": 20.0},
	{"id": "klinge", "name": "Klinge schärfen", "skill": "schmieden", "cost": {"erz": 3, "holz": 1}},
	{"id": "eisenhelm", "name": "Eisenhelm", "skill": "schmieden", "cost": {"erz": 4}, "min": 10.0},
	{"id": "langschwert", "name": "Langschwert", "skill": "schmieden", "cost": {"erz": 5, "holz": 1}, "min": 15.0},
	{"id": "eisenschild", "name": "Eisenschild", "skill": "schmieden", "cost": {"erz": 6}, "min": 20.0},
	{"id": "kettenhemd", "name": "Kettenhemd", "skill": "schmieden", "cost": {"erz": 8}, "min": 25.0},
	{"id": "lederstiefel", "name": "Lederstiefel", "skill": "handwerk", "cost": {"felle": 3}, "min": 12.0},
	{"id": "lederhandschuhe", "name": "Lederhandschuhe", "skill": "handwerk", "cost": {"felle": 2}, "min": 6.0},
	{"id": "umhang", "name": "Umhang", "skill": "handwerk", "cost": {"felle": 3, "kraeuter": 1}, "min": 15.0},
	{"id": "kampfstab", "name": "Kampfstab", "skill": "handwerk", "cost": {"holz": 5}, "min": 18.0},
	{"id": "saebel:1", "name": "Stahl-Säbel", "skill": "schmieden", "cost": {"erz": 10, "holz": 2}, "min": 35.0},
	{"id": "kettenhemd:1", "name": "Stahl-Kettenhemd", "skill": "schmieden", "cost": {"erz": 14}, "min": 45.0},
	{"id": "visierhelm:1", "name": "Stahl-Visierhelm", "skill": "schmieden", "cost": {"erz": 10}, "min": 50.0},
	{"id": "langschwert:2", "name": "Mithril-Langschwert", "skill": "schmieden", "cost": {"erz": 20, "holz": 3}, "min": 65.0},
	{"id": "plattenruestung:2", "name": "Mithril-Plattenrüstung", "skill": "schmieden", "cost": {"erz": 30}, "min": 80.0},
	{"id": "langschwert:3", "name": "Runen-Langschwert", "skill": "schmieden", "cost": {"erz": 28, "essenz": 4}, "min": 75.0},
	{"id": "ring:2:baer", "name": "Mithril-Ring des Bären", "skill": "schmieden", "cost": {"erz": 8, "essenz": 3}, "min": 55.0},
	{"id": "amulett:2:eule", "name": "Mithril-Amulett der Eule", "skill": "schmieden", "cost": {"erz": 8, "essenz": 3}, "min": 55.0},
	{"id": "umhang:2:wind", "name": "Mithril-Umhang des Windes", "skill": "handwerk", "cost": {"felle": 12, "essenz": 3}, "min": 60.0},
	{"id": "kompositbogen:2", "name": "Mithril-Kompositbogen", "skill": "handwerk", "cost": {"holz": 15, "felle": 4, "erz": 4}, "min": 70.0},
]
const SAVE_PATH := "user://valdrith_save.json"

var skills := {}
var inv := {}
var flags := {}
var hp := 40.0
var mana := 20.0
var weapon_bonus := 0
var equip := {}
var explored := PackedByteArray()

var _sfx := {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next := 0
var music_player: AudioStreamPlayer
var _music_name := ""
var _music_players: Array[AudioStreamPlayer] = []
var _music_track := ""
const MUSIC_VOL := -7.0
## Orchestral tracks by Tanner Helland (CC BY 4.0), see music/LICENSE*.
const MUSIC_SETS := {
	"title": ["find_you"],
	"world": ["home", "the_journey", "from_here", "remember", "forest_awakes"],
	"town": ["home", "remember"],
	"night": ["hidden_tears", "the_haunting"],
	"snow": ["the_journey", "hidden_tears"],
	"desert": ["nevermore", "cyarons_gate"],
	"moor": ["the_haunting", "nevermore"],
	"dungeon": ["halls_of_despair", "the_haunting"],
	"boss": ["dark_knight", "mist_castle"],
	"final": ["zargansk"],
	"victory": ["now_or_never"],
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reset_state()
	load_game()
	for n in ["swing", "hit", "arrow", "fireball", "explode", "pickup", "hurt", "skill", "door",
			"chest", "roar", "enemy_die", "craft", "select", "victory"]:
		_sfx[n] = load("res://audio/%s.wav" % n)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)
	for i in 2:
		var mp := AudioStreamPlayer.new()
		mp.volume_db = -80.0
		add_child(mp)
		mp.finished.connect(_on_music_finished.bind(mp))
		_music_players.append(mp)
	music_player = _music_players[0]


func reset_state() -> void:
	skills = {}
	for k in SKILL_ORDER:
		skills[k] = 0.0
	skills["schwert"] = 5.0
	skills["bogen"] = 2.0
	equip = {"waffe": "kurzschwert", "bogen": "kurzbogen"}
	explored = PackedByteArray()
	explored.resize(4096)
	inv = {"gold": 0, "holz": 0, "kraeuter": 0, "erz": 0, "pfeile": 15, "trank": 2, "schluessel": 0, "splitter": 0, "pilze": 0, "felle": 0}
	flags = {}
	weapon_bonus = 0
	hp = max_hp()
	mana = max_mana()


# ------------------------------------------------------------------ skills
func gear_stat(stat: String) -> float:
	var total := 0.0
	for slot in equip:
		var id: String = equip[slot]
		total += float(Items.def(id).get(stat, 0))
	return total


func max_hp() -> float:
	return 40.0 + skills["zaehigkeit"] * 0.6 + gear_stat("hp")


func crit_chance() -> float:
	return skills["schwert"] / 300.0 + gear_stat("crit")


func move_speed() -> float:
	return 78.0 + gear_stat("speed")


func max_mana() -> float:
	return 20.0 + skills["magie"] * 0.4 + gear_stat("mana")


func defense() -> float:
	return gear_stat("def")


func block_chance() -> float:
	if not equip.has("schild"):
		return 0.0
	return 0.08 + gear_stat("block") + skills["parieren"] * 0.004


func sword_damage() -> float:
	return 4.0 + skills["schwert"] * 0.14 + weapon_bonus + gear_stat("atk")


func bow_damage() -> float:
	return 3.5 + skills["bogen"] * 0.15 + gear_stat("bow")


func potion_heal() -> float:
	return 30.0 + skills["heilkunde"] * 0.5


func spell_damage() -> float:
	return 8.0 + skills["magie"] * 0.18 + gear_stat("spell") * 1.5


func spell_cost() -> float:
	return maxf(3.0, 7.0 - skills["magie"] * 0.04)


func damage_taken(d: float) -> float:
	return d * (1.0 - skills["zaehigkeit"] * 0.004) * (1.0 - minf(0.6, defense() * 0.03))


# ------------------------------------------------------------------ gear & trade
func equip_item(id: String) -> void:
	if not Items.is_gear(id) or int(inv.get(id, 0)) <= 0:
		return
	var slot: String = Items.def(id)["slot"]
	if equip.has(slot):
		add_item(equip[slot], 1, false)
	inv[id] -= 1
	equip[slot] = id
	hp = minf(hp, max_hp())


func unequip(slot: String) -> void:
	if equip.has(slot) and slot != "waffe" and slot != "bogen":
		add_item(equip[slot], 1, false)
		equip.erase(slot)
		hp = minf(hp, max_hp())


func buy(id: String) -> String:
	var p := Items.price(id)
	if int(inv["gold"]) < p:
		return "Nicht genug Gold."
	inv["gold"] -= p
	if id == "pfeile":
		add_item("pfeile", 10, false)
		return "10 Pfeile gekauft."
	add_item(id, 1, false)
	return "%s gekauft." % Items.item_name(id)


func sell(id: String) -> String:
	if int(inv.get(id, 0)) <= 0:
		return ""
	inv[id] -= 1
	var g := maxi(1, int(Items.price(id) * 0.4))
	inv["gold"] += g
	return "%s für %d Gold verkauft." % [Items.item_name(id), g]


const METAL_BASES := ["dolch", "kurzschwert", "saebel", "langschwert", "streitkolben", "kriegsaxt", "zweihaender",
	"kettenhemd", "schuppenpanzer", "plattenruestung", "eisenhelm", "visierhelm", "eisenschild", "turmschild",
	"panzerhandschuhe", "panzerstiefel", "armbrust"]
const WOOD_BASES := ["kampfstab", "zauberstab", "kurzbogen", "jagdbogen", "langbogen", "kompositbogen", "holzschild", "rundschild"]


## What salvaging an item yields: {material: amount}.
func salvage_yield(id: String) -> Dictionary:
	var d := Items.def(id)
	if d.is_empty():
		return {}
	var base: String = str(d.get("base", ""))
	var tier := int(d.get("tier", 0))
	var rarity := int(d.get("rarity", 0))
	var mat := "felle"
	if base in METAL_BASES or (base == "" and d["slot"] in ["waffe", "ruestung", "helm", "schild", "handschuhe"]):
		mat = "erz"
	elif base in WOOD_BASES or d["slot"] == "bogen":
		mat = "holz"
	elif d["slot"] in ["ring", "amulett"]:
		mat = "erz"
	var out := {mat: 1 + tier + int(skills["schmieden"] / 40.0)}
	if rarity > 0:
		out["essenz"] = rarity + (2 if rarity >= 3 else 0)
	return out


func salvage(id: String) -> String:
	if int(inv.get(id, 0)) <= 0 or not Items.is_gear(id):
		return "Nichts zum Zerlegen."
	var y := salvage_yield(id)
	inv[id] -= 1
	if inv[id] <= 0:
		inv.erase(id)
	var parts := []
	for k in y:
		inv[k] = int(inv.get(k, 0)) + int(y[k])
		parts.append("%d %s" % [y[k], ITEM_NAMES.get(k, k)])
	use_skill("schmieden")
	return "%s zerlegt: %s" % [Items.item_name(id), ", ".join(parts)]


func salvage_all_junk() -> String:
	## Salvages every unequipped plain (no affix) item.
	var n := 0
	for k in inv.keys():
		if Items.is_gear(k) and int(Items.def(k).get("rarity", 0)) == 0:
			while int(inv.get(k, 0)) > 0:
				salvage(k)
				n += 1
	return "%d einfache Gegenstände zerlegt." % n if n > 0 else "Keine einfachen Gegenstände im Gepäck."


func sellables() -> Array:
	var out := []
	for k in inv:
		if int(inv[k]) > 0 and (Items.is_gear(k) or k in ["holz", "erz", "felle", "kraeuter", "pilze", "essenz"]):
			out.append(k)
	return out


## Use-based learning: the lower the skill, the higher the chance to improve.
func use_skill(s: String) -> void:
	var v: float = skills[s]
	if v >= 100.0:
		return
	var chance := 0.55 * (1.0 - v / 100.0) + 0.06
	if randf() > chance:
		return
	var amount := snappedf(maxf(0.1, (100.0 - v) / 45.0 * randf_range(0.4, 1.0)), 0.1)
	skills[s] = minf(100.0, v + amount)
	skill_gained.emit(s, amount, skills[s])
	play_sfx("skill", 0.0)


# ------------------------------------------------------------------ items
func add_item(id: String, n: int, announce := true) -> void:
	inv[id] = int(inv.get(id, 0)) + n
	if announce:
		toast.emit("+%d %s" % [n, ITEM_NAMES.get(id, id)], Color("f0e0a0"))


func has_cost(cost: Dictionary) -> bool:
	for k in cost:
		if int(inv.get(k, 0)) < int(cost[k]):
			return false
	return true


func craft(id: String) -> String:
	var r: Dictionary = {}
	for rec in RECIPES:
		if rec["id"] == id:
			r = rec
	if r.is_empty() or not has_cost(r["cost"]):
		return "Dir fehlen die Materialien."
	var sk: String = r["skill"]
	var h: float = skills[sk]
	var need: float = r.get("min", 0.0)
	for k in r["cost"]:
		inv[k] -= r["cost"][k]
	use_skill(sk)
	match id:
		"pfeile":
			var n := 3 + int(h / 12.0)
			inv["pfeile"] += n
			return "Du schnitzt %d Pfeile." % n
		"trank":
			if randf() < 0.6 + h * 0.004:
				inv["trank"] += 1
				return "Der Heiltrank gelingt!"
			return "Der Trank misslingt und verdampft."
		"klinge":
			if weapon_bonus >= 12:
				inv["erz"] += 3
				inv["holz"] += 1
				return "Deine Klinge ist bereits meisterhaft."
			if randf() < 0.35 + h * 0.008:
				weapon_bonus += 2
				return "Die Klinge wird schärfer! (Schärfe +%d)" % weapon_bonus
			return "Das Metall bricht. Übung macht den Meister."
	# gear recipes: success depends on how far the skill exceeds the minimum
	var chance := clampf(0.3 + (h - need) * 0.03, 0.05, 0.95)
	if randf() < chance:
		add_item(id, 1, false)
		return "Du stellst %s her! (Erfolgschance %d%%)" % [Items.item_name(id), roundi(chance * 100.0)]
	return "Misslungen. (Erfolgschance %d%%) Die Materialien sind verloren." % roundi(chance * 100.0)


# ------------------------------------------------------------------ save
func save_game() -> void:
	var data := {"skills": skills, "inv": inv, "flags": flags, "weapon_bonus": weapon_bonus, "hp": hp, "equip": equip, "explored": Marshalls.raw_to_base64(explored)}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return false
	for k in data.get("skills", {}):
		skills[k] = float(data["skills"][k])
	for k in data.get("inv", {}):
		inv[k] = int(data["inv"][k])
	flags = data.get("flags", {})
	weapon_bonus = int(data.get("weapon_bonus", 0))
	if data.has("explored"):
		var ex := Marshalls.base64_to_raw(str(data["explored"]))
		if ex.size() == 4096:
			explored = ex
	var eq = data.get("equip", null)
	if typeof(eq) == TYPE_DICTIONARY:
		equip = {}
		for k in eq:
			equip[k] = str(eq[k])
	hp = clampf(float(data.get("hp", max_hp())), 1.0, max_hp())
	mana = max_mana()
	return true


func new_game() -> void:
	reset_state()
	save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


# ------------------------------------------------------------------ audio
func play_sfx(n: String, pitch_var := 0.08) -> void:
	if not _sfx.has(n):
		return
	var p := _sfx_players[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	p.stream = _sfx[n]
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


func play_music(n: String, _pitch := 1.0) -> void:
	# legacy names
	n = {"music_overworld": "world", "music_dungeon": "dungeon"}.get(n, n)
	if not MUSIC_SETS.has(n):
		return
	if n == _music_name and music_player.playing:
		return
	_music_name = n
	var tracks: Array = MUSIC_SETS[n]
	var pick: String = tracks[randi() % tracks.size()]
	if tracks.has(_music_track) and tracks.size() == 1:
		pick = _music_track
	_crossfade(pick)


func _crossfade(track: String) -> void:
	_music_track = track
	var old := music_player
	var nw: AudioStreamPlayer = _music_players[1] if old == _music_players[0] else _music_players[0]
	nw.stream = load("res://music/%s.ogg" % track)
	nw.volume_db = -40.0
	nw.play()
	music_player = nw
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(nw, "volume_db", MUSIC_VOL, 1.8)
	if old.playing:
		tw.tween_property(old, "volume_db", -60.0, 1.8)
		tw.chain().tween_callback(old.stop)


func _on_music_finished(p: AudioStreamPlayer) -> void:
	if p != music_player:
		return
	if _music_name == "victory":
		_music_name = "dungeon"
	var tracks: Array = MUSIC_SETS.get(_music_name, ["home"])
	var pick: String = tracks[randi() % tracks.size()]
	if tracks.size() > 1 and pick == _music_track:
		pick = tracks[(tracks.find(pick) + 1) % tracks.size()]
	_crossfade(pick)
