extends Node
## Global game state: skills, inventory, flags, saving and audio.

signal skill_gained(skill: String, amount: float, value: float)
signal toast(text: String, color: Color)

const SKILL_ORDER := ["schwert", "bogen", "magie", "handwerk", "zaehigkeit"]
const SKILL_NAMES := {
	"schwert": "Schwertkampf", "bogen": "Bogenschießen", "magie": "Magie",
	"handwerk": "Handwerk", "zaehigkeit": "Zähigkeit",
}
const ITEM_NAMES := {
	"gold": "Gold", "holz": "Holz", "kraeuter": "Kräuter", "erz": "Erz",
	"pfeile": "Pfeile", "trank": "Heiltränke", "schluessel": "Schlüssel", "splitter": "Kronensplitter", "pilze": "Moorpilze",
}
const RECIPES := [
	{"id": "pfeile", "name": "Pfeile schnitzen", "cost": {"holz": 1}},
	{"id": "trank", "name": "Heiltrank brauen", "cost": {"kraeuter": 2}},
	{"id": "klinge", "name": "Klinge schmieden", "cost": {"erz": 3, "holz": 1}},
]
const SAVE_PATH := "user://valdrith_save.json"

var skills := {}
var inv := {}
var flags := {}
var hp := 40.0
var mana := 20.0
var weapon_bonus := 0

var _sfx := {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next := 0
var music_player: AudioStreamPlayer
var _music_name := ""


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
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -6.0
	add_child(music_player)
	music_player.finished.connect(func(): music_player.play())


func reset_state() -> void:
	skills = {"schwert": 5.0, "bogen": 2.0, "magie": 0.0, "handwerk": 0.0, "zaehigkeit": 0.0}
	inv = {"gold": 0, "holz": 0, "kraeuter": 0, "erz": 0, "pfeile": 15, "trank": 2, "schluessel": 0, "splitter": 0, "pilze": 0}
	flags = {}
	weapon_bonus = 0
	hp = max_hp()
	mana = max_mana()


# ------------------------------------------------------------------ skills
func max_hp() -> float:
	return 40.0 + skills["zaehigkeit"] * 0.6


func max_mana() -> float:
	return 20.0 + skills["magie"] * 0.4


func sword_damage() -> float:
	return 4.0 + skills["schwert"] * 0.14 + weapon_bonus


func bow_damage() -> float:
	return 3.5 + skills["bogen"] * 0.15


func spell_damage() -> float:
	return 8.0 + skills["magie"] * 0.18


func spell_cost() -> float:
	return maxf(3.0, 7.0 - skills["magie"] * 0.04)


func damage_taken(d: float) -> float:
	return d * (1.0 - skills["zaehigkeit"] * 0.004)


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
	for k in r["cost"]:
		inv[k] -= r["cost"][k]
	var h: float = skills["handwerk"]
	use_skill("handwerk")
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
				return "Die Klinge wird schärfer! (Schaden +%d)" % weapon_bonus
			return "Das Metall bricht. Übung macht den Meister."
	return ""


# ------------------------------------------------------------------ save
func save_game() -> void:
	var data := {"skills": skills, "inv": inv, "flags": flags, "weapon_bonus": weapon_bonus, "hp": hp}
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


func play_music(n: String, pitch := 1.0) -> void:
	music_player.pitch_scale = pitch
	if n == _music_name and music_player.playing:
		return
	_music_name = n
	music_player.stream = load("res://audio/%s.wav" % n)
	music_player.play()
