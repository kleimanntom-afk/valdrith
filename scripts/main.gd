extends Node2D
## Owns the current map, entities, camera and game flow.

const T := 16

var world: World
var entities: Node2D
var fx: Fx
var camera: Camera2D
var hud: Hud
var tint: CanvasModulate
var canopy: Node2D
var lights: Node2D
var player_light: PointLight2D
var ambient: Ambient
var day_time := 0.15
var base_tint := Color.WHITE
const DAY_LENGTH := 480.0
var player: Player
var boss: Entity
var map_name := ""
var npcs: Array = []
var on_trigger := true
var shake_amt := 0.0
var view: View3D
var overlay: Overlay3D
var tile_hits := {}


func _ready() -> void:
	Net.main = self
	Art.build_atlas()
	world = World.new()
	add_child(world)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	fx = Fx.new()
	add_child(fx)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	add_child(camera)
	canopy = World.CanopyLayer.new()
	canopy.world = world
	add_child(canopy)
	lights = Node2D.new()
	add_child(lights)
	player_light = PointLight2D.new()
	player_light.texture = Art.light_tex()
	player_light.texture_scale = 3.2
	player_light.color = Color(1.0, 0.86, 0.62)
	add_child(player_light)
	tint = CanvasModulate.new()
	add_child(tint)
	var amb_layer := CanvasLayer.new()
	amb_layer.layer = 1
	amb_layer.follow_viewport_enabled = true
	add_child(amb_layer)
	ambient = Ambient.new()
	ambient.main = self
	amb_layer.add_child(ambient)
	var vig_layer := CanvasLayer.new()
	vig_layer.layer = 5
	add_child(vig_layer)
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float strength = 0.5;
void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.0, 0.8);
	float v = smoothstep(0.32, 0.78, length(d));
	COLOR = vec4(0.02, 0.0, 0.06, v * strength);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	vig.material = mat
	vig_layer.add_child(vig)
	# --- 3D presentation
	view = View3D.new()
	view.main = self
	add_child(view)
	world.visible = false
	entities.visible = false
	fx.visible = false
	canopy.visible = false
	lights.visible = false
	player_light.visible = false
	tint.visible = false
	var ov_layer := CanvasLayer.new()
	ov_layer.layer = 2
	add_child(ov_layer)
	overlay = Overlay3D.new()
	overlay.main = self
	overlay.view = view
	ov_layer.add_child(overlay)
	map_loaded.connect(view.on_map_loaded)
	var layer := CanvasLayer.new()
	layer.layer = 10
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	hud = Hud.new()
	hud.main = self
	layer.add_child(hud)
	Game.skill_gained.connect(_on_skill_gained)
	load_map("world", "start")
	var testing := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test") or a == "--autotest":
			testing = true
	if not testing:
		Updater.changed.connect(_on_update_state)
		Updater.check()
	if not testing and not Game.intro_seen:
		play_intro(true)
	else:
		hud.show_title()
	Game.play_music("title")
	if Game.migrated:
		Game.migrated = false
		hud.show_dialog("Valdrith 2.0 – Eine neue, größere Welt", [
			"Aetheria ist gewachsen: Die Welt ist jetzt viermal so groß, mit 60 Gebieten, 10 Städten und über 30 Dungeons.",
			"Dein Held kommt mit: Fähigkeiten, Ausrüstung, Gold, Titel, Erfolge, Begleiter, Reittier, Haus und Truhe bleiben dir.",
			"Die Welt selbst beginnt von vorn: Alle Risse sind wieder offen, die Splitter verstreut. Neue Städte, neue Händler und neue Gegner warten.",
			"Ziel: " + current_goal()])
		Game.save_game()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test=") and ResourceLoader.exists("res://tests/%s.gd" % a.substr(7)):
			add_child(load("res://tests/%s.gd" % a.substr(7)).new())
	if OS.get_cmdline_user_args().has("--autotest") and ResourceLoader.exists("res://tests/autotest.gd"):
		var at: Node = load("res://tests/autotest.gd").new()
		add_child(at)


## Plays the opening cinematic. At game start it ends on the title screen, from the menu back in the game.
func play_intro(at_start := false) -> void:
	if map_name != "world":
		Game.toast.emit("Das Intro läuft nur in der Oberwelt.", Color("ffb080"))
		return
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var it := Intro.new()
	it.main = self
	layer.add_child(it)
	# the game world stands still during the intro; only the 3D view keeps drawing the camera flight
	get_tree().paused = true
	view.process_mode = Node.PROCESS_MODE_ALWAYS
	it.finished.connect(func():
		view.process_mode = Node.PROCESS_MODE_INHERIT
		get_tree().paused = false
		layer.queue_free()
		if at_start:
			hud.show_title()
		else:
			Game.play_music("world"))


# ------------------------------------------------------------------ maps
const THEME_TINT := {
	"crypt": Color(0.82, 0.78, 0.92), "cave": Color(0.85, 0.8, 0.72), "bog": Color(0.72, 0.9, 0.78),
	"ice": Color(0.75, 0.88, 1.0), "sand": Color(1.0, 0.88, 0.7), "house": Color(1.0, 0.9, 0.78),
}
const NPC_IDS := {"1": "smith", "2": "mage", "3": "elder", "4": "hermit", "5": "merchant",
	"6": "hild", "7": "omarin", "8": "elva", "9": "reinhold",
	"a": "runa", "b": "kasimir", "c": "berta", "d": "tarek", "e": "jorin"}

var wdata: Dictionary = {}
var world_bytes := PackedByteArray()
var map_level := 1
var map_theme := ""
var dungeon_enemies: Array = []
var spawn_t := 0.0
var discover_t := 0.0


var regions: Array = []
var region_bytes := PackedByteArray()
var region_quests: Array = []
var cur_region := -1
var barrier_t := 0.0
var rift_guardian: Node = null


func _load_world_data() -> void:
	if not wdata.is_empty():
		return
	var f := FileAccess.open("res://data/world.json", FileAccess.READ)
	wdata = JSON.parse_string(f.get_as_text())
	world_bytes = FileAccess.get_file_as_bytes("res://data/world.bin")
	region_bytes = FileAccess.get_file_as_bytes("res://data/regions.bin")
	var rf := FileAccess.open("res://data/regions.json", FileAccess.READ)
	var rj: Dictionary = JSON.parse_string(rf.get_as_text())
	regions = rj["regions"]
	Story.setup_regions(regions, rj.get("req", {}))
	# dungeons per region (for quests and dungeon levels)
	var dung := {}
	for key in wdata["entrances"]:
		var parts := str(key).split(",")
		var r := region_bytes[int(parts[1]) * int(wdata["w"]) + int(parts[0])]
		if not dung.has(r):
			dung[r] = [wdata["entrances"][key]["map"], wdata["entrances"][key]["name"]]
	_dung = dung
	rebuild_quests()


var _dung := {}


func rebuild_quests() -> void:
	region_quests = []
	for k in regions.size():
		region_quests.append(Story.quests(k, regions[k], _dung.get(k, [])))
	wanderer_quests = []


# ------------------------------------------------------------------ god shrines
var shrine_tiles := {}
var trial := {}


func shrine_tile(g: String) -> Vector2i:
	if shrine_tiles.has(g):
		return shrine_tiles[g]
	if map_name != "world":
		return Vector2i(-1, -1)
	var k: int = Shrines.GODS[g]["region"]
	var rp: Array = regions[k]["rift"]
	var t := _walkable_near(Vector2i(int(rp[0]) + 9, int(rp[1]) + 6), k, 2)
	shrine_tiles[g] = t
	return t


func shrine_open(g: String) -> bool:
	return regions_open() > int(Shrines.GODS[g]["region"])


func shrine_near() -> String:
	if map_name != "world":
		return ""
	var pt := Vector2(world.tile_at(player.position))
	for g in Shrines.ORDER:
		if shrine_open(g) and pt.distance_to(Vector2(shrine_tile(g))) < 2.6:
			return g
	return ""


func shrine_interact(g: String) -> void:
	var d: Dictionary = Shrines.GODS[g]
	if not trial.is_empty():
		Game.toast.emit("Du bist schon mitten in einer Prüfung.", Color(0.9, 0.8, 0.7))
		return
	if Shrines.blessed(g):
		Game.flags["blessing"] = "" if Shrines.is_on(g) else g
		view.refresh_progress()
		Game.play_sfx("skill", 0.0)
		fx.burst(player.position, d["col"], 16)
		if Shrines.is_on(g):
			Game.toast.emit("Aktiver Segen: %s" % d["bless"], d["col"])
		else:
			Game.toast.emit("Du legst den Segen von %s ab." % d["name"], Color(0.85, 0.85, 0.85))
		return
	if not Game.flags.get("shrine_seen_" + g, false):
		Game.flags["shrine_seen_" + g] = true
		hud.show_dialog("%s, %s" % [d["name"], d["title"]], d["lines"] + ["Drück erneut Aktion am Schrein, wenn du bereit bist. Belohnung: " + str(d["bless"])])
		return
	_trial_start(g)


func _trial_start(g: String) -> void:
	var d: Dictionary = Shrines.GODS[g]
	var lvl := region_level(int(d["region"])) + 2
	var center := Vector2((shrine_tile(g).x + 0.5) * T, (shrine_tile(g).y + 0.5) * T)
	match str(d["trial"]):
		"offer":
			if int(Game.inv.get("kraeuter", 0)) < 10 or int(Game.inv.get("pilze", 0)) < 5 or int(Game.inv.get("felle", 0)) < 5:
				Game.toast.emit("Gaia verlangt 10 Kräuter, 5 Moorpilze und 5 Felle. (Du hast %d / %d / %d)" % [int(Game.inv.get("kraeuter", 0)), int(Game.inv.get("pilze", 0)), int(Game.inv.get("felle", 0))], Color("c0ffc0"))
				return
			Game.inv["kraeuter"] -= 10
			Game.inv["pilze"] -= 5
			Game.inv["felle"] -= 5
			_trial_won(g)
			return
		"forge":
			var best := ""
			for k in Game.inv:
				var ks := str(k)
				if int(Game.inv[k]) > 0 and Items.is_gear(ks) and int(Items.def(ks).get("quality", -1)) >= 70:
					best = ks
					break
			if best == "":
				Game.toast.emit("Ferrum will ein selbst geschmiedetes Stück mit mindestens 70 % Qualität sehen.", Color("ffc080"))
				return
			Game.inv[best] = int(Game.inv[best]) - 1
			Game.toast.emit("Du opferst: %s" % Items.item_name(best), Color("ffc080"))
			_trial_won(g)
			return
	trial = {"g": g, "t": 0.0, "center": center, "lvl": lvl, "wave": 0, "foes": [], "stones": [], "hits": []}
	match str(d["trial"]):
		"waves":
			_trial_wave()
		"race":
			for i in 4:
				var a := TAU * i / 4.0 + randf() * 0.6
				var st := _walkable_near(shrine_tile(g) + Vector2i(int(cos(a) * 11), int(sin(a) * 11)), int(d["region"]), 0)
				trial["stones"].append(Vector2((st.x + 0.5) * T, (st.y + 0.5) * T))
			trial["limit"] = 40.0
		"shadow":
			var e := spawn_enemy("shade", center + Vector2(0, -40), lvl + 2, "schatten")
			e.make_elite()
			e.max_hp *= 3.0
			e.hp = e.max_hp
			e.display_name = "Dein Schatten"
			trial["foes"] = [e]
			trial["limit"] = 90.0
		"storm":
			trial["limit"] = 40.0
	Game.play_sfx("roar", 0.0)
	hud.banner("Prüfung von %s" % d["name"])


func _trial_wave() -> void:
	trial["wave"] = int(trial["wave"]) + 1
	var foes := []
	var c: Vector2 = trial["center"]
	for i in 3 + int(trial["wave"]):
		var a := TAU * i / (3.0 + int(trial["wave"]))
		var p := c + Vector2.from_angle(a) * 70.0
		if world.blocked(p, 5.0):
			p = c + Vector2.from_angle(a) * 30.0
		var e := spawn_enemy(["shade", "skeleton", "wolf"][i % 3], p, int(trial["lvl"]), "schatten")
		if i == 0 and int(trial["wave"]) == 3:
			e.make_elite()
		foes.append(e)
	trial["foes"] = foes
	Game.toast.emit("Welle %d von 3!" % trial["wave"], Color("ffe080"))


func _trial_tick(delta: float) -> void:
	if trial.is_empty():
		return
	var g: String = trial["g"]
	var c: Vector2 = trial["center"]
	trial["t"] = float(trial["t"]) + delta
	if map_name != "world" or player.position.distance_to(c) > 30.0 * T:
		_trial_fail("Du hast dich zu weit vom Schrein entfernt.")
		return
	if trial.has("limit") and float(trial["t"]) > float(trial["limit"]) and Shrines.GODS[g]["trial"] != "storm":
		_trial_fail("Die Zeit ist abgelaufen.")
		return
	var alive := 0
	for e in trial["foes"]:
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			alive += 1
	match str(Shrines.GODS[g]["trial"]):
		"waves":
			if alive == 0:
				if int(trial["wave"]) >= 3:
					_trial_won(g)
				else:
					_trial_wave()
		"shadow":
			if alive == 0:
				_trial_won(g)
		"race":
			var left := []
			for s in trial["stones"]:
				if player.position.distance_to(s) < 14.0:
					fx.burst(s, Color(0.55, 0.85, 1.0), 12)
					Game.play_sfx("pickup", 0.0)
				else:
					left.append(s)
			trial["stones"] = left
			if left.is_empty():
				_trial_won(g)
				return
			trial["mk"] = float(trial.get("mk", 0.0)) - delta
			if float(trial["mk"]) <= 0.0:
				trial["mk"] = 0.5
				for s in left:
					fx.mark(s, 12.0, 0.55, Color(0.55, 0.85, 1.0))
		"storm":
			trial["mk"] = float(trial.get("mk", 0.0)) - delta
			if float(trial["mk"]) <= 0.0:
				trial["mk"] = maxf(0.35, 0.8 - float(trial["t"]) * 0.01)
				var p := player.position + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 26.0)
				fx.mark(p, 18.0, 1.0, Color(0.85, 0.55, 1.0))
				trial["hits"].append({"p": p, "t": 1.0})
			var keep := []
			for h in trial["hits"]:
				h["t"] = float(h["t"]) - delta
				if float(h["t"]) <= 0.0:
					fx.burst(h["p"], Color(0.85, 0.55, 1.0), 8)
					area_hit(h["p"], 18.0, Game.max_hp() * 0.12)
				else:
					keep.append(h)
			trial["hits"] = keep
			if float(trial["t"]) >= float(trial["limit"]):
				_trial_won(g)


func _trial_fail(msg: String) -> void:
	var g: String = trial["g"]
	for e in trial["foes"]:
		if is_instance_valid(e) and e.get_parent() == entities:
			e.queue_free()
	trial = {}
	Game.toast.emit("Prüfung von %s gescheitert: %s Versuch es erneut am Schrein." % [Shrines.GODS[g]["name"], msg], Color("ff9070"))


func _trial_won(g: String) -> void:
	var d: Dictionary = Shrines.GODS[g]
	trial = {}
	Game.flags["bless_" + g] = true
	Game.flags["blessing"] = g
	Chronik.count("blessings")
	Game.play_sfx("victory", 0.0)
	fx.burst(player.position, d["col"], 30)
	var t := shrine_tile(g)
	spawn_pickup("gold", 100 + 20 * region_level(int(d["region"])), Vector2((t.x + 0.5) * T + 12, (t.y + 1.5) * T))
	spawn_pickup("essenz", 3, Vector2((t.x + 0.5) * T - 12, (t.y + 1.5) * T))
	view.refresh_progress()
	hud.show_dialog("%s, %s" % [d["name"], d["title"]], ["„Du hast meine Prüfung bestanden.“", str(d["bless"]),
		"Der Segen ist jetzt aktiv. Du kannst immer nur einen Segen tragen. An jedem Schrein, dessen Prüfung du bestanden hast, wechselst du ihn mit Aktion."])
	Game.save_game()


# ------------------------------------------------------------------ regions & rifts
func regions_open() -> int:
	if Net.client():
		return Net.host_regions
	return int(Game.flags.get("regions_open", 1))


func update_locks() -> void:
	if map_name != "world":
		return
	var lk := PackedByteArray()
	lk.resize(256)
	var n := regions_open()
	for k in regions.size():
		lk[k] = 1 if k >= n else 0
	world.locked = lk


func region_level(k: int) -> int:
	return int(regions[clampi(k, 0, regions.size() - 1)]["level"]) + Game.ng_bonus()


func region_of_tile(x: int, y: int) -> int:
	var w: int = wdata["w"]
	return region_bytes[clampi(y, 0, int(wdata["h"]) - 1) * w + clampi(x, 0, w - 1)]


func rift_ready(k: int) -> bool:
	for req in Story.RIFT_REQ.get(k, []):
		if not Game.flags.get(req[0], false):
			return false
	return true


func current_goal() -> String:
	var n := regions_open()
	var k := n - 1
	if map_name == Sea.NAME:
		if not Sea.captain_down():
			return "Besiege %s in der Salzherz-Feste (Nordosten)" % Sea.CAPTAIN
		if not Sea.boss_down():
			return "Segle zum Strudel im Südosten und stell dich %s" % Sea.BOSS_NAME
		return "Das Splittermeer gehört dir. Plündere die Inseln!"
	if map_name == Abyss.NAME and not Abyss.done():
		if Abyss.seals() < 3:
			return "Brich die Siegel der drei Kultführer (%d/3)" % Abyss.seals()
		return "Stell dich Xal'Vereth in der Kammer des Abgrunds"
	if Game.flags.get(Story.final_flag(), false) and not Abyss.done():
		return "Kapitel VII: Betritt die Abgrundpforte am Urriss (Stufe %d)" % (region_level(regions.size() - 1) + 3)
	if Game.flags.get(Story.final_flag(), false):
		return "Das Weltenherz ist geheilt und der Abgrund besiegt. Aetheria gehört dir."
	if Game.flags.get("rift_%d" % k, false):
		k = mini(k + 1, regions.size() - 1)
	for req in Story.RIFT_REQ.get(k, []):
		if not Game.flags.get(req[0], false):
			return req[1] + " (Splitter)"
	if k == regions.size() - 1:
		if int(Game.inv.get("splitter", 0)) < 5:
			return "Sammle alle 5 Splitter des Weltenherzens"
		return "Schließe den Urriss in den Schattenlanden"
	return "Schließe den Riss in %s (Stufe %d)" % [regions[k]["name"], region_level(k)]


const REQ_DUNGEON := {"boss_dead": "Gruft von Morvenhall", "boss2_dead": "Versunkener Tempel", "boss4_dead": "Grab der Sandkönigin",
	"boss3_dead": "Frostthron", "boss5_dead": "Schattenzitadelle"}


## Tile the quest arrow points to (-1, -1 = nothing to show on this map).
func goal_tile() -> Vector2i:
	var none := Vector2i(-1, -1)
	if map_name == Sea.NAME:
		if not Sea.captain_down():
			return Sea.CAPTAIN_TILE
		if not Sea.boss_down():
			return Sea.LAIR
		return none
	if map_name != "world" or regions.is_empty():
		return none
	if escort != null and is_instance_valid(escort) and escort.following:
		var et: Vector2i = escort_dest(escort.region_k)["tile"]
		return et
	if Game.flags.get(Story.final_flag(), false):
		return abyss_portal_tile() if not Abyss.done() else none
	var k := regions_open() - 1
	if Game.flags.get("rift_%d" % k, false):
		k = mini(k + 1, regions.size() - 1)
	for req in Story.RIFT_REQ.get(k, []):
		if not Game.flags.get(req[0], false):
			var dn: String = REQ_DUNGEON.get(req[0], "")
			for key in wdata["entrances"]:
				if str(wdata["entrances"][key]["name"]) == dn:
					var xy: PackedStringArray = str(key).split(",")
					return Vector2i(int(xy[0]), int(xy[1]))
	var rp: Array = regions[k]["rift"]
	return Vector2i(int(rp[0]), int(rp[1]))


func chapter_of(k: int) -> int:
	return clampi(k * Story.CHAPTERS.size() / maxi(1, regions.size()), 0, Story.CHAPTERS.size() - 1)


func _check_rift(delta: float) -> void:
	barrier_t -= delta
	var t := world.tile_at(player.position)
	var k := world.region_at(t.x, t.y)
	if k != cur_region and k >= 0:
		cur_region = k
		if in_town(t, 2) == "":
			hud.banner("%s · Stufe %d" % [regions[k]["name"], region_level(k)])
	# barrier hint
	if barrier_t <= 0.0:
		for d in [Vector2i(0, -2), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(2, 0)]:
			if world.is_locked(t.x + d.x, t.y + d.y):
				barrier_t = 6.0
				Game.toast.emit("Ein Rissschleier versperrt den Weg. Ziel: " + current_goal(), Color("c090ff"))
				break
	# rift guardians (in co-op the host spawns them)
	if Net.client():
		return
	for rk in regions_open():
		if Game.flags.get("rift_%d" % rk, false):
			continue
		var rp: Array = regions[rk]["rift"]
		var dist := Vector2(t).distance_to(Vector2(rp[0], rp[1]))
		if dist < 14.0 and (rift_guardian == null or not is_instance_valid(rift_guardian)):
			if not rift_ready(rk):
				if barrier_t <= 0.0:
					barrier_t = 6.0
					Game.toast.emit("Der Riss ist zu stark. " + str(Story.RIFT_REQ[rk][0][1]) + " zuerst.", Color("c090ff"))
				continue
			if rk == regions.size() - 1 and int(Game.inv.get("splitter", 0)) < 5:
				if barrier_t <= 0.0:
					barrier_t = 6.0
					Game.toast.emit("Nur das vereinte Weltenherz kann den Urriss schließen.", Color("c090ff"))
				continue
			if rk == regions.size() - 1:
				rift_closed(rk)
				return
			_spawn_rift_guardian(rk)


func _spawn_rift_guardian(k: int) -> void:
	var g: Array = Story.GUARDIANS[k]
	var b: Node = Witch.new() if g[1] == "witch" else Boss.new()
	b.main = self
	var rp: Array = regions[k]["rift"]
	b.position = Vector2((rp[0] + 0.5) * T, (rp[1] + 0.5) * T)
	b.setup_rift(k, g[0], region_level(k), g[2])
	entities.add_child(b)
	rift_guardian = b
	boss = b
	Game.toast.emit("Aus dem Riss tritt %s!" % str(g[0]).split(",")[0], Color("e0a0ff"))


func rift_closed(k: int) -> void:
	Game.flags["rift_%d" % k] = true
	Game.flags["tp_earned"] = Talents.earned() + 1
	Game.toast.emit("+1 Talentpunkt! (Menü „Talente“)", Color("ffd060"))
	Chronik.count("rifts")
	Factions.add("zirkel", 30 + k)
	Factions.add("garde", 15 + k / 2)
	rift_guardian = null
	Game.add_item("rissglas", 1 + k / 8)
	var lines: Array = [Story.RIFT_LINES[k % Story.RIFT_LINES.size()]]
	if k == 0:
		lines.append("Wo der Riss war, flackert nun ein violettes Tor in die Tiefe: der Endlose Riss. Stell dich davor und drück Aktion, wenn du dich hineinwagst.")
	if k == regions.size() - 1:
		Game.flags["urriss"] = true
		Game.play_music("victory")
		hud.show_dialog("Das Weltenherz", ["Die fünf Splitter steigen aus deiner Tasche auf und verschmelzen über dem Urriss.",
			"Das Weltenherz schlägt wieder. Sein Licht flutet die Schattenlande, und der Urriss schließt sich für immer.",
			"Die Erstgeborenen verneigen sich. Die Fraktionen legen die Waffen nieder. Aetheria atmet auf.",
			"ENDE DER HAUPTGESCHICHTE. Du kannst frei weiterspielen, Aufträge erledigen und deine Fähigkeiten meistern.",
			"Neu freigeschaltet: der Weltenherz-Modus (Menü „Chronik“). Die Welt beginnt von vorn, stärker – mit besserer Beute.",
			"Doch wo der Urriss war, klafft nun ein schwarzer Schlund: die Abgrundpforte. KAPITEL VII beginnt."])
		Game.save_game()
		view.refresh_progress()
		return
	var nk := k + 1
	if regions_open() < nk + 1:
		Game.flags["regions_open"] = nk + 1
	update_locks()
	view.refresh_progress()
	_spawn_wanderers()
	lines.append("Der Weg nach %s ist frei. Die Gegner dort sind stärker (Stufe %d), aber auch die Beute wird besser." % [regions[nk]["name"], region_level(nk)])
	if chapter_of(nk) != chapter_of(k):
		var ch: Dictionary = Story.CHAPTERS[chapter_of(nk)]
		lines.append(ch["title"])
		lines.append_array(ch["lines"])
	hud.show_dialog("Riss geschlossen", lines)
	Game.save_game()


func on_enemy_killed(e: Node) -> void:
	if Talents.bonus("mana_kill") > 0.0:
		Game.mana = minf(Game.max_mana(), Game.mana + Talents.bonus("mana_kill"))
	if e is Enemy:
		Chronik.record_kill(e.kind, e.elite)
		if e.variant != "" and Chronik.LORE.has(e.variant):
			Chronik.record_kill(e.variant, false, false)
	if e.has_meta("arena_champ"):
		_arena_won(int(e.get_meta("arena_champ")))
	if e is Enemy and e.kind == "schneemann" and not egame.is_empty():
		egame["n"] = int(egame["n"]) + 1
	if e.has_meta("sea_captain"):
		_sea_captain_down()
	if e.has_meta("abgrund_lt"):
		_abyss_seal_broken(int(e.get_meta("abgrund_lt")))
	if map_name != "world":
		return
	if e is Enemy and (e.variant == "riss" or e.variant == "schatten") and randf() < 0.5:
		Factions.add("zirkel", 1)
	if e.has_meta("bounty"):
		var bk := int(e.get_meta("bounty"))
		Game.flags["wq_%d_kill" % bk] = true
		bounty_enemy = null
		Game.toast.emit("Kopfgeld erledigt! Kehre zu %s zurück." % str(wanderer_quests[bk]["name"]), Color("a0ffa0"))
	var t := world.tile_at(e.position)
	var k := world.region_at(t.x, t.y)
	if k < 0 or k >= region_quests.size():
		return
	var qs: Array = region_quests[k]
	for i in qs.size():
		var q: Dictionary = qs[i]
		var key := "q_%d_%d" % [k, i]
		if Game.flags.get(key + "_done", false):
			continue
		if (q["type"] == "kill" and e.kind == q["target"]) or (q["type"] == "elite" and e.elite):
			var c := int(Game.flags.get(key, 0)) + 1
			Game.flags[key] = c
			if c == int(q["n"]):
				Game.toast.emit("Auftrag erfüllt: %s (im Menü abgeben)" % q["title"], Color("a0ffa0"))


func quest_progress(k: int, i: int) -> int:
	var q: Dictionary = region_quests[k][i]
	match str(q["type"]):
		"collect":
			return mini(int(Game.inv.get(q["target"], 0)), int(q["n"]))
		"dungeon":
			for f in Game.flags:
				if str(f).begins_with("chest_" + str(q["target"]) + "_"):
					return 1
			return 0
	return mini(int(Game.flags.get("q_%d_%d" % [k, i], 0)), int(q["n"]))


func claim_quest(k: int, i: int) -> String:
	var q: Dictionary = region_quests[k][i]
	var key := "q_%d_%d_done" % [k, i]
	if Game.flags.get(key, false):
		return "Schon abgegeben."
	if quest_progress(k, i) < int(q["n"]):
		return "Der Auftrag ist noch nicht erfüllt."
	if q["type"] == "collect":
		Game.inv[q["target"]] = int(Game.inv[q["target"]]) - int(q["n"])
	Game.flags[key] = true
	Game.inv["gold"] += int(q["gold"])
	Chronik.count("quests")
	Game.train(q["skill"], float(q["xp"]))
	Factions.add(Factions.GIVER.get(str(q["giver"]), ""), 20 + 2 * k)
	var msg := "%s: +%d Gold, %s +%.1f" % [q["giver"], q["gold"], Game.SKILL_NAMES[q["skill"]], q["xp"]]
	if q["item"]:
		var it := Items.roll_loot(region_level(k) + 1, true)
		Game.add_item(it, 1, false)
		msg += ", " + Items.item_name(it)
	Game.play_sfx("victory", 0.0)
	Game.save_game()
	return msg


func is_outdoor() -> bool:
	return map_name == "world" or map_name == Farm.NAME


func map_title(n: String) -> String:
	match n:
		"world":
			return "Valdrith"
		"dungeon":
			return "Gruft von Morvenhall"
		"temple":
			return "Versunkener Tempel"
		"abgrund":
			return "Die Abgrundtiefe"
		"meer":
			return "Das Splittermeer"
		"heim":
			return "Dein Haus"
		"hof":
			return "Dein Hof"
		"arena":
			return "Arena von Westmark"
	if n.begins_with("haus-"):
		return house_info(n)["title"]
	if n.begins_with("riss-"):
		return "Endloser Riss · Ebene %d" % RiftTower.parse(n)[0]
	return wdata["dungeons"][n]["name"]


## spawn: "start" (Hollerbrunn), "return" (back to the last entrance), "stairs" (dungeon entry),
## or "town:<name>" (Wegstein travel).
func load_map(n: String, spawn: String) -> void:
	if map_name.begins_with("riss-") and not n.begins_with("riss-") and Game.flags.has("tower"):
		tower_end(true)
	elif n.begins_with("riss-") and Net.client():
		Game.flags["tower"] = {"floor": RiftTower.parse(n)[0]}
	_load_world_data()
	for c in entities.get_children():
		c.queue_free()
		entities.remove_child(c)
	npcs.clear()
	invasion = {}
	fishing = {}
	wanderers.clear()
	escort = null
	pet = null
	taming = {}
	if n != "world" and player and player.mounted:
		player.set_mounted(false)
	bounty_enemy = null
	boss = null
	rift_guardian = null
	cur_region = -1
	fx.clear()
	hazards = []
	tile_hits.clear()
	map_name = n
	map_level = 1
	map_theme = ""
	dungeon_enemies = []
	var markers: Array = []
	if n == "world":
		world.load_bytes(int(wdata["w"]), int(wdata["h"]), world_bytes, ".")
		world.region = region_bytes
		update_locks()
		for npc_def in wdata["npcs"]:
			markers.append({"c": npc_def[2], "x": int(npc_def[0]), "y": int(npc_def[1])})
		base_tint = Color.WHITE
		Game.play_music("music_overworld")
	else:
		var text: String
		match n:
			"dungeon":
				text = Maps.DUNGEON
				map_theme = "crypt"
				map_level = 2
			"temple":
				text = Maps.TEMPLE
				map_theme = "bog"
			_ when n.begins_with("haus-"):
				text = _house_text(n)
				map_theme = "house"
				map_level = 3
			"arena":
				text = Arena.text()
				map_theme = "sand"
				map_level = region_level(maxi(0, regions_open() - 1))
			"heim":
				text = Home.text()
				map_theme = "house"
				map_level = 3
			"hof":
				text = Farm.text()
				map_theme = "farm"
				map_level = 3
			"meer":
				text = Sea.gen()
				map_theme = "sea"
				map_level = sea_level()
				dungeon_enemies = Sea.ENEMIES.duplicate()
			"abgrund":
				text = Abyss.gen()
				map_theme = "rift"
				map_level = region_level(regions.size() - 1) + 3
				dungeon_enemies = Abyss.ENEMIES.duplicate()
			_ when n.begins_with("riss-"):
				var tp := RiftTower.parse(n)
				text = RiftTower.gen(tp[0], tp[1])
				map_theme = "rift"
				map_level = tower_level(tp[0])
				dungeon_enemies = RiftTower.enemies(tp[0], tp[1])
			_:
				var dd: Dictionary = wdata["dungeons"][n]
				text = dd["text"]
				map_theme = dd["theme"]
				map_level = int(dd["level"])
				dungeon_enemies = dd["enemies"] + MonsterAI.dungeon_extra(str(dd["theme"]), int(dd["level"]))
		# dungeon level follows the region of its entrance
		if Game.flags.has("return_x") and not n.begins_with("riss-") and not n.begins_with("haus-") and n != "abgrund" and n != "meer" and n != "heim" and n != "hof" and n != "arena":
			map_level = region_level(region_of_tile(int(Game.flags["return_x"]), int(Game.flags["return_y"]) - 1)) + 1
		world.region = PackedByteArray()
		markers = world.load_text(text, "_")
		base_tint = THEME_TINT.get(map_theme, Color.WHITE)
		Game.play_music("town" if map_theme in ["house", "farm"] else ("music_overworld" if map_theme == "sea" else "music_dungeon"))
	for l in lights.get_children():
		l.queue_free()
	if n != "world":
		for y in world.h:
			for x in world.w:
				if world.code(x, y) == 116:  # "t"
					var tl := PointLight2D.new()
					tl.texture = Art.light_tex()
					tl.texture_scale = 1.8
					tl.color = Color(1.0, 0.6, 0.25)
					tl.energy = 1.1
					tl.position = Vector2(x * T + 8, y * T + 12)
					lights.add_child(tl)
		if Game.flags.get("door_open_" + n, false) or (n == "dungeon" and Game.flags.get("door_open", false)):
			for y in world.h:
				for x in world.w:
					if world.get_c(x, y) == "L":
						world.set_c(x, y, "_")
		for k in Game.flags.keys():
			var ks := str(k)
			if ks.begins_with("chest_"):
				var parts := ks.split("_")
				if parts.size() == 3 and n == "dungeon":
					world.set_c(int(parts[1]), int(parts[2]), "O")
				elif parts.size() >= 4 and ks.begins_with("chest_" + n + "_"):
					world.set_c(int(parts[parts.size() - 2]), int(parts[parts.size() - 1]), "O")
	if n.begins_with("haus-"):
		_spawn_resident(n)
	if n == Home.NAME:
		Deco.apply(world)
	if n == Farm.NAME:
		Farm.apply(world)
		weather = str(Farm.data().get("weather", "klar"))
	elif n == "world":
		_weather_biome = ""
	if n == Abyss.NAME and not Net.client():
		_spawn_abyss_lieutenants()
	if n == Sea.NAME:
		boat_pos = Vector2((Sea.BOAT_START.x + 0.5) * T, (Sea.BOAT_START.y + 0.5) * T)
		if not Net.client():
			_spawn_sea()
	puzzles = []
	if n.begins_with("dg_"):
		_build_puzzles(n)
		for pz in puzzles:
			if not pz["open"]:
				Game.toast.emit("Runentore versperren den Weg. Tritt auf alle Runensteine, um sie zu öffnen.", Color("d0a0ff"))
				break
	_update_light(0.0)
	player = Player.new()
	player.main = self
	Game.mount_mult = 1.0
	var start := Vector2.ZERO
	for m in markers:
		var pos := Vector2(m["x"] * T + T / 2.0, m["y"] * T + T / 2.0)
		var mc: String = m["c"]
		match mc:
			"@":
				start = pos
			"e", "w", "k", "v", "f", "i", "r" when Net.client():
				pass
			"r":
				var pk2: String = str(dungeon_enemies[randi() % dungeon_enemies.size()]) if not dungeon_enemies.is_empty() else "skeleton"
				var pp2 := pk2.split(":")
				spawn_enemy(pp2[0], pos, map_level, pp2[1] if pp2.size() > 1 else "")
			"A", "B" when Net.client():
				pass
			"e", "w", "k", "v", "f", "i":
				var kind: String = {"e": "slime", "w": "wolf", "k": "skeleton", "v": "bat", "f": "toad", "i": "wisp"}[mc]
				var variant := ""
				for de in dungeon_enemies:
					var parts2: PackedStringArray = str(de).split(":")
					if parts2[0] == kind and parts2.size() > 1:
						variant = parts2[1]
				spawn_enemy(kind, pos, map_level, variant)
			"A":
				var pick: String = str(dungeon_enemies[randi() % dungeon_enemies.size()]) if not dungeon_enemies.is_empty() else "skeleton"
				var pp := pick.split(":")
				var el := spawn_enemy(pp[0], pos, map_level, pp[1] if pp.size() > 1 else "")
				el.make_elite()
			"B":
				_spawn_boss(n, pos)
			_:
				if NPC_IDS.has(mc):
					var npc := Npc.new()
					npc.main = self
					npc.setup(NPC_IDS[mc])
					npc.position = pos
					entities.add_child(npc)
					npcs.append(npc)
	if n == "world":
		SafeZone.build(self)
		SafeZone.spawn_guards(self)
		_spawn_wanderers()
		_spawn_market()
		_spawn_arena_master()
		_spawn_carpenter()
		_clear_doorways()
		var rp: Vector2 = Vector2.ZERO
		if spawn == "return" and Game.flags.has("return_x"):
			rp = Vector2(Game.flags["return_x"], Game.flags["return_y"])
		elif spawn.begins_with("town:"):
			for town in wdata["towns"]:
				if town["name"] == spawn.substr(5):
					rp = Vector2(town["stone"][0], town["stone"][1] + 1)
		else:
			rp = Vector2(wdata["start"][0], wdata["start"][1])
		start = Vector2((rp.x + 0.5) * T, (rp.y + 0.5) * T)
		player.facing = Vector2.DOWN
	elif n == Farm.NAME and spawn == "door":
		start = Vector2((Farm.DOOR.x + 0.5) * T, (Farm.DOOR.y + 1.4) * T)
		player.facing = Vector2.DOWN
	else:
		var found := _find_tile("U")
		if found.x >= 0:
			start = Vector2((found.x + 0.5) * T + (8 if world.get_c(found.x + 1, found.y) == "U" else 0), (found.y - 0.7) * T)
		player.facing = Vector2.UP
	player.position = start
	entities.add_child(player)
	if n == Farm.NAME:
		_farm_spawn()
	on_trigger = true
	var sz := world.pixel_size()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(sz.x)
	camera.limit_bottom = int(sz.y)
	camera.position = player.position
	camera.reset_smoothing()
	hud.banner(_region_name() if n == "world" else map_title(n))
	map_loaded.emit()
	Net.on_map_loaded()
	Game.save_game()


signal map_loaded


func _spawn_boss(n: String, pos: Vector2) -> void:
	var variant := ""
	if n.begins_with("riss-"):
		var b := Boss.new()
		b.main = self
		b.position = pos
		b.setup_tower(RiftTower.parse(n)[0], map_level)
		entities.add_child(b)
		boss = b
		return
	if n == Sea.NAME:
		return
	if n == Abyss.NAME:
		if Abyss.done():
			return
		var ab := Boss.new()
		ab.main = self
		ab.position = pos
		ab.set_variant("abgrund")
		ab.apply_level(map_level)
		entities.add_child(ab)
		boss = ab
		return
	if n == "dungeon":
		if Game.flags.get("boss_dead", false):
			return
		boss = Boss.new()
	elif n == "temple":
		if Game.flags.get("boss2_dead", false):
			return
		boss = Witch.new()
	else:
		variant = wdata["dungeons"][n]["boss"]
		var flag: String = {"kaldor": "boss3_dead", "zirra": "boss4_dead", "schatten": "boss5_dead"}[variant]
		if Game.flags.get(flag, false):
			return
		boss = Witch.new() if variant == "zirra" else Boss.new()
	boss.main = self
	boss.position = pos
	if variant != "":
		boss.set_variant(variant)
	boss.apply_level(map_level)
	entities.add_child(boss)


# ------------------------------------------------------------------ switch puzzles
var puzzles: Array = []

# ------------------------------------------------------------------ houses
const HOUSE_KINDS := [
	["Wohnhaus", "home"], ["Wohnhaus", "home"], ["Taverne", "tavern"], ["Werkstatt", "workshop"], ["Alchemistenstube", "alchemist"]]
const RESIDENTS := ["Witwe Hedda", "Fischer Ole", "Wirt Bodo", "Magd Lene", "Tischler Arno", "Alchemistin Vela", "Schuster Kuno", "Weberin Ida",
	"Bauer Ewald", "Großmutter Trude", "Lehrling Pit", "Zimmermann Gunnar", "Barde Linus", "Kräuterweib Frieda"]
const RESIDENT_LINES := [
	"Seit die Risse aufbrechen, schlafe ich kaum noch. Nachts hört man die Biester bis ins Dorf.",
	"Die Händlerliga zahlt gut für Waren aus den äußeren Gebieten. Schau ins Auftragsbuch!",
	"Am Amboss draußen kann man Waffen schmieden. Mit etwas Übung kommen richtig feine Stücke heraus.",
	"Im Braufass kann man starke Tränke brauen. Stärketränke und Schutztränke haben mir schon das Leben gerettet.",
	"Man erzählt sich, dass Bosse manchmal legendäre Waffen fallen lassen. Rot glänzend, sagt man.",
	"Wenn du ein Bett siehst, ruh dich ruhig aus. Hier drin bist du sicher.",
	"Die Wanderer da draußen brauchen oft Hilfe. Ein gelbes Ausrufezeichen verrät sie.",
	"Fackeln helfen in dunklen Nächten und tiefen Gewölben. Holz und Felle reichen dafür.",
	"Die Runensteine in den Gewölben öffnen versiegelte Kammern. Achte auf die Reihenfolge!",
	"Spezialangriffe lernst du mit genug Übung im Schwert, Bogen oder in der Magie.",
]


func _house_hash(n: String) -> int:
	return absi(hash(n))


func house_info(n: String) -> Dictionary:
	var h := _house_hash(n)
	var kd: Array = HOUSE_KINDS[h % HOUSE_KINDS.size()]
	var res: String = RESIDENTS[(h / 7) % RESIDENTS.size()]
	var t := "%s von %s" % [kd[0], res.split(" ")[res.split(" ").size() - 1]] if kd[1] != "tavern" else "Taverne „Zum %s“" % ["Krummen Krug", "Goldenen Hahn", "Müden Wanderer", "Grauen Bär"][(h / 3) % 4]
	return {"kind": kd[1], "resident": res, "title": t}


func _house_text(n: String) -> String:
	var info := house_info(n)
	var rows := [
		"##############",
		"#9__________9#",
		"#____________#",
		"#____________#",
		"#____________#",
		"#____________#",
		"#____________#",
		"######UU######"]
	var g := []
	for r in rows:
		g.append(r.split(""))
	var put := func(x: int, y: int, c: String) -> void:
		g[y][x] = c
	match str(info["kind"]):
		"home":
			put.call(9, 1, "!")
			put.call(2, 1, "z")
			put.call(11, 2, "c")
			put.call(6, 3, "8")
			put.call(1, 5, "J")
		"tavern":
			put.call(3, 2, "8")
			put.call(8, 2, "8")
			put.call(3, 5, "8")
			put.call(8, 5, "8")
			put.call(12, 1, "J")
			put.call(12, 2, "J")
			put.call(6, 1, "!")
			put.call(1, 6, "z")
		"workshop":
			put.call(2, 1, "W")
			put.call(6, 1, "&")
			put.call(11, 2, "c")
			put.call(1, 5, "J")
			put.call(12, 5, "J")
		"alchemist":
			put.call(3, 1, "$")
			put.call(6, 1, "W")
			put.call(11, 1, "9")
			put.call(11, 3, "c")
			put.call(6, 4, "8")
	put.call(1, 1, "t") if info["kind"] != "tavern" else null
	var out := ""
	for r in g:
		out += "".join(r) + "\n"
	return out


func _spawn_resident(n: String) -> void:
	var info := house_info(n)
	var npc := Npc.new()
	npc.main = self
	npc.setup_resident(str(info["resident"]), _house_hash(n))
	npc.position = Vector2(10.5 * T, 4.5 * T)
	entities.add_child(npc)
	npcs.append(npc)


func resident_dialog(npc: Npc) -> Array:
	var h: int = npc.seed_i
	var lines: Array = ["Willkommen in meinem Heim, Wanderer. Mach es dir bequem."]
	if house_info(map_name)["kind"] == "tavern":
		lines = ["Willkommen in der Taverne! Setz dich, wärm dich auf.", "Lust auf ein Spiel? An den Tischen wird um Gold gewürfelt und Runenkarten gespielt. Drück Aktion an einem Tisch."]
		if not Game.flags.get("tavern_meal_" + map_name, false):
			Game.flags["tavern_meal_" + map_name] = true
			Game.hp = Game.max_hp()
			lines.append("Hier, eine warme Suppe aufs Haus. (Leben voll)")
	lines.append(RESIDENT_LINES[(h + int(Time.get_ticks_msec() / 4000)) % RESIDENT_LINES.size()])
	return lines


# ------------------------------------------------------------------ wandering NPCs (fetch / escort / bounty)
var wanderer_quests: Array = []
var wanderers := {}
var escort: Npc = null
## tamed companion (Tierkunde)
var pet: Companion = null
var pet_rest := 0.0
var taming := {}
var chronik_t := 3.0
var escort_start_d := 0.0
var escort_ambush := false
var bounty_enemy: Node = null
var wander_t := 0.0
var _bounty_req_t := -99999

# ------------------------------------------------------------------ rift invasions (Kult des Abgrunds)
var invasion := {}
var invasion_t := 300.0


func _invasion_tick(delta: float) -> void:
	if Net.client():
		return
	if invasion.is_empty():
		invasion_t -= delta
		if invasion_t > 0.0:
			return
		invasion_t = randf_range(420.0, 720.0)
		# pick a freed region close to the player
		var t := world.tile_at(player.position)
		var best := -1
		var bd := 1e9
		for k in regions_open():
			if not Game.flags.get("rift_%d" % k, false) or k == regions.size() - 1:
				continue
			var rp: Array = regions[k]["rift"]
			var d := Vector2(t).distance_to(Vector2(rp[0], rp[1]))
			if d < bd and d > 20.0:
				bd = d
				best = k
		if best < 0 or bd > 160.0:
			return
		invasion = {"k": best, "wave": 0, "t": 480.0, "alive": [], "started": false}
		view.refresh_progress()
		Game.toast.emit("Der Kult des Abgrunds reißt den Riss in %s wieder auf! (Karte)" % regions[best]["name"], Color("ff7070"))
		Game.play_sfx("roar", 0.0)
		return
	var k: int = invasion["k"]
	invasion["t"] = float(invasion["t"]) - delta
	var rp2: Array = regions[k]["rift"]
	var rpos := Vector2((rp2[0] + 0.5) * T, (rp2[1] + 0.5) * T)
	var near := player.position.distance_to(rpos) < 14.0 * T
	if not invasion["started"]:
		if float(invasion["t"]) <= 0.0:
			Game.toast.emit("Der Riss in %s hat sich von selbst wieder geschlossen." % regions[k]["name"], Color("c0a0ff"))
			invasion = {}
			view.refresh_progress()
			return
		if near:
			invasion["started"] = true
			Game.toast.emit("Kultisten strömen aus dem Riss! Halte 3 Wellen stand!", Color("ff8070"))
			_invasion_wave()
		return
	var alive: Array = invasion["alive"].filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
	invasion["alive"] = alive
	if alive.is_empty():
		if int(invasion["wave"]) >= 3:
			_invasion_won(k, rpos)
		else:
			_invasion_wave()
	elif player.position.distance_to(rpos) > 40.0 * T:
		Game.toast.emit("Du bist vor der Invasion geflohen. Der Riss schließt sich.", Color("c0a0ff"))
		for e in alive:
			e.queue_free()
		invasion = {}
		view.refresh_progress()


func _invasion_wave() -> void:
	var k: int = invasion["k"]
	invasion["wave"] = int(invasion["wave"]) + 1
	var w: int = invasion["wave"]
	var rp: Array = regions[k]["rift"]
	var rpos := Vector2((rp[0] + 0.5) * T, (rp[1] + 0.5) * T)
	var lvl := maxi(region_level(k), region_level(regions_open() - 1) - 2)
	var fam := Story.region_monsters(k, str(regions[k]["biome"]))
	var n := 3 + w + k / 8
	var alive: Array = []
	for i in n:
		var f: Array = fam[i % fam.size()]
		var kind: String = "skeleton" if i % 2 == 0 else str(f[0])
		var e := spawn_enemy(kind, rpos + Vector2.from_angle(TAU * i / n) * 24.0, lvl, "kult")
		alive.append(e)
	if w == 3:
		var boss_e := spawn_enemy("skeleton", rpos, lvl + 2, "kult")
		boss_e.make_elite()
		boss_e.max_hp *= 2.0
		boss_e.hp = boss_e.max_hp
		boss_e.draw_scale = 1.7
		boss_e.display_name = "Kultführer des Abgrunds"
		alive.append(boss_e)
	invasion["alive"] = alive
	fx.ring(rpos, 40.0, Color("ff5050"), 30)
	shake(4.0)
	if w > 1:
		Game.toast.emit("Welle %d von 3!" % w, Color("ff9070"))


func _invasion_won(k: int, rpos: Vector2) -> void:
	var lvl := region_level(regions_open() - 1)
	invasion = {}
	Chronik.count("invasions")
	view.refresh_progress()
	Game.play_sfx("victory", 0.0)
	spawn_pickup("gold", 40 + 15 * lvl, rpos + Vector2(10, 0))
	spawn_pickup("essenz", 2 + lvl / 6, rpos + Vector2(-10, 0))
	spawn_pickup("rissglas", 1 + lvl / 8, rpos + Vector2(0, 10))
	spawn_pickup(Items.roll_loot(lvl + 2, true), 1, rpos + Vector2(0, -10))
	spawn_pickup(Items.roll_gem(lvl), 1, rpos + Vector2(-10, -10))
	if randf() < 0.25:
		spawn_pickup(Items.roll_set(lvl + 1), 1, rpos + Vector2(10, 10))
	var lid := Items.roll_legendary(lvl + 1, 0.06)
	if lid != "":
		spawn_pickup(lid, 1, rpos)
		hud.add_toast("✦ Legendär: " + str(Items.def(lid)["name"]) + "!", Items.RARITY_COLORS[4])
	Factions.add("garde", 40 + k)
	Factions.add("zirkel", 20 + k / 2)
	Game.toast.emit("Die Invasion ist zurückgeschlagen! Der Riss in %s schließt sich wieder." % regions[k]["name"], Color("a0ffa0"))
	Game.save_game()


# ------------------------------------------------------------------ fishing
var fishing := {}


func _fish_start(bob: Vector2) -> void:
	if int(Game.inv.get("angel", 0)) <= 0:
		Game.toast.emit("Du brauchst eine Angel (2 Holz + 1 Fell, überall herstellbar, oder bei Krämerin Lotte).", Color("d0d0d0"))
		return
	var sk: float = Game.skills["angeln"]
	fishing = {"state": "wait", "t": randf_range(2.0, 5.5) * (1.0 - sk / 250.0), "bob": bob, "from": player.position, "rip": 0.0}
	view.on_action("shoot")
	Game.play_sfx("arrow", 0.2)
	Game.toast.emit("Du wirfst die Angel aus... Warte auf den Biss und drück dann Aktion!", Color("a0d0ff"))


func _fishing_tick(delta: float) -> void:
	if fishing.is_empty():
		return
	if player.position.distance_to(fishing["from"]) > 6.0:
		fishing = {}
		Game.toast.emit("Du holst die Angel ein.", Color("c0c0c0"))
		return
	fishing["t"] = float(fishing["t"]) - delta
	fishing["rip"] = float(fishing["rip"]) - delta
	if float(fishing["rip"]) <= 0.0:
		fishing["rip"] = 0.7 if fishing["state"] == "wait" else 0.15
		fx.ring(fishing["bob"], 6.0 if fishing["state"] == "wait" else 12.0, Color(0.7, 0.85, 1.0), 10)
	if float(fishing["t"]) > 0.0:
		return
	if fishing["state"] == "wait":
		fishing["state"] = "bite"
		fishing["t"] = 0.9 + Game.skills["angeln"] * 0.006
		Game.play_sfx("select", 0.0)
		fx.text(player.position + Vector2(0, -26), "!", Color("ffe040"))
		Game.toast.emit("Ein Biss! Schnell, Aktion!", Color("ffe040"))
	else:
		fishing = {}
		Game.toast.emit("Der Fisch hat sich losgerissen.", Color("ffb080"))


func _fish_pull() -> void:
	var st: String = fishing["state"]
	fishing = {}
	if st != "bite":
		Game.toast.emit("Zu früh gezogen! Der Fisch ist weg.", Color("ffb080"))
		return
	var sk: float = Game.skills["angeln"]
	Game.use_skill("angeln")
	if not Mastery.on("angeln") and randf() > 0.6 + sk * 0.004:
		Game.toast.emit("Der Fisch zappelt sich frei.", Color("ffb080"))
		return
	var t := world.tile_at(player.position)
	var rk := world.region_at(t.x, t.y)
	var biome: String = regions[rk]["biome"] if rk >= 0 else "meadow"
	var fish: String = Game.FISH.get(biome, "forelle")
	if randf() < (0.04 + sk / 800.0) * (3.0 if Mastery.on("angeln") else 1.0):
		fish = "riesenhecht"
	Game.add_item(fish, 1)
	Chronik.count("fish")
	Game.play_sfx("pickup", 0.0)
	fx.burst(player.position + player.facing * 14.0, Color(0.6, 0.8, 1.0), 10)
	Game.toast.emit("Gefangen: %s!" % Game.ITEM_NAMES[fish], Color("a0ffa0") if fish != "riesenhecht" else Color("ffd860"))


# ------------------------------------------------------------------ weather & night
const WEATHER_NAMES := {"klar": "Klar", "regen": "Regen", "nebel": "Nebel", "schnee": "Schneefall", "sturm": "Schneesturm",
	"sand": "Sandsturm", "asche": "Aschenregen"}
const WEATHER_TABLE := {
	"meadow": [["klar", 55], ["regen", 30], ["nebel", 15]], "forest": [["klar", 50], ["regen", 35], ["nebel", 15]],
	"moor": [["nebel", 60], ["regen", 30], ["klar", 10]], "snow": [["schnee", 45], ["sturm", 25], ["klar", 30]],
	"desert": [["klar", 60], ["sand", 40]], "shadow": [["nebel", 50], ["asche", 50]],
}
var weather := "klar"
var weather_t := 20.0
var _weather_biome := ""
var _was_night := false


func is_night() -> bool:
	return map_name == "world" and day_time > 0.66 and day_time < 0.92


func _roll_weather(biome: String) -> void:
	var tbl: Array = WEATHER_TABLE.get(biome, WEATHER_TABLE["meadow"])
	var total := 0
	for w in tbl:
		total += int(w[1])
	var r := randi() % total
	for w in tbl:
		r -= int(w[1])
		if r < 0:
			weather = w[0]
			break
	weather_t = randf_range(150.0, 300.0)


func _weather_tick(delta: float) -> void:
	var t := world.tile_at(player.position)
	var rk := world.region_at(t.x, t.y)
	var biome: String = regions[rk]["biome"] if rk >= 0 else "meadow"
	if not Net.client():
		weather_t -= delta
		if biome != _weather_biome or weather_t <= 0.0:
			var old := weather
			_weather_biome = biome
			_roll_weather(biome)
			if weather != old and weather != "klar":
				Game.toast.emit({"regen": "Es beginnt zu regnen. Blitze treffen härter, Feuer brennt schwächer.",
					"nebel": "Nebel zieht auf. Monster bemerken dich später.",
					"schnee": "Schnee fällt. Frost trifft härter.",
					"sturm": "Ein Schneesturm! Du kommst langsamer voran.",
					"sand": "Ein Sandsturm! Pfeile fliegen ungenauer.",
					"asche": "Asche regnet aus dem Riss. Schattenwesen werden stärker."}[weather], Color("c8d8f0"))
	Game.weather_speed = weather_mult("speed")
	Game.weather_bow = weather_mult("bow")
	var night := is_night()
	if night != _was_night:
		_was_night = night
		if night:
			Game.toast.emit("Die Nacht bricht herein: mehr und stärkere Monster, aber bessere Beute.", Color("a0b0ff"))
		else:
			Game.toast.emit("Der Morgen dämmert.", Color("ffe0a0"))


## Weather modifiers for gameplay.
func weather_mult(kind: String) -> float:
	if map_name != "world":
		return 1.0
	match kind:
		"lightning":
			return 1.2 if weather == "regen" else 1.0
		"fire":
			return 0.85 if weather == "regen" else (1.1 if weather == "sand" else 1.0)
		"frost":
			return 1.2 if weather in ["schnee", "sturm"] else 1.0
		"bow":
			return 0.85 if weather == "sand" else 1.0
		"speed":
			return 0.88 if weather == "sturm" else 1.0
		"aggro":
			return 0.7 if weather == "nebel" else (1.15 if is_night() else 1.0)
		"shadow":
			return 1.15 if weather == "asche" else 1.0
	return 1.0


func _wq_state(k: int) -> int:
	return int(Game.flags.get("wq_%d" % k, 0))


## true if tile t is in front of a house door (the door's "porch": 3 tiles down, 2 to each side).
func _near_door(t: Vector2i) -> bool:
	for dy in range(1, 5):
		for dx in range(-2, 3):
			if world.get_c(t.x + dx, t.y - dy) == "D":
				return true
	return false


## Moves standing NPCs out of doorways so they don't block house entrances.
func _clear_doorways() -> void:
	var taken: Array = []
	for n in npcs:
		if is_instance_valid(n):
			taken.append(world.tile_at(n.position))
	for n in npcs:
		if not is_instance_valid(n) or n.following:
			continue
		var t := world.tile_at(n.position)
		if not _near_door(t):
			continue
		var best := t
		var found := false
		for r in range(1, 10):
			for i in 16:
				var a := TAU * i / 16.0
				var c := t + Vector2i(roundi(cos(a) * r), roundi(sin(a) * r))
				if _solid_tile(c) or world.get_c(c.x, c.y) in ["~", "b", "U", "Q"] or _near_door(c) or taken.has(c):
					continue
				var open := true
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if _solid_tile(c + d):
						open = false
				if open:
					best = c
					found = true
					break
			if found:
				break
		if found:
			taken.append(best)
			n.position = Vector2((best.x + 0.5) * T, (best.y + 0.5) * T)
			n.home = n.position


## Solid by terrain only (ignores region locks), for placing things in not-yet-open towns.
func _solid_tile(t: Vector2i) -> bool:
	if t.x < 0 or t.y < 0 or t.x >= world.w or t.y >= world.h:
		return true
	return world.solid_lut[world.code(t.x, t.y)] == 1


func _walkable_near(c: Vector2i, k: int, min_r := 0) -> Vector2i:
	for r in range(min_r, 40):
		for i in 24:
			var a := TAU * i / 24.0 + r * 0.7
			var x := c.x + int(round(cos(a) * r))
			var y := c.y + int(round(sin(a) * r))
			if x < 2 or y < 2 or x >= world.w - 2 or y >= world.h - 2:
				continue
			if world.is_solid(x, y) or world.region_at(x, y) != k:
				continue
			var ch := world.get_c(x, y)
			if ch in ["~", "b", "=", "U", "Q"] or in_town(Vector2i(x, y), 2) != "":
				continue
			var open := true
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if world.is_solid(x + d.x, y + d.y):
					open = false
			if open:
				return Vector2i(x, y)
	return c


var _dest_cache := {}
var _bounty_cache := {}


func escort_dest(k: int) -> Dictionary:
	if _dest_cache.has(k):
		return _dest_cache[k]
	if map_name != "world":
		var pc: Array = regions[maxi(k - 1, 0)]["center"]
		return {"name": str(regions[maxi(k - 1, 0)]["name"]), "tile": Vector2i(int(pc[0]), int(pc[1]))}
	_dest_cache[k] = _escort_dest(k)
	return _dest_cache[k]


func _escort_dest(k: int) -> Dictionary:
	var pk := maxi(k - 1, 0)
	var town: String = regions[pk]["town"]
	if town != "":
		for tw in wdata["towns"]:
			if tw["name"] == town:
				return {"name": town, "tile": Vector2i(int(tw["stone"][0]), int(tw["stone"][1]) + 2)}
	var c: Array = regions[pk]["center"]
	return {"name": "das Lager in " + str(regions[pk]["name"]), "tile": _walkable_near(Vector2i(int(c[0]), int(c[1])), pk)}


func _spawn_wanderers() -> void:
	if map_name != "world":
		return
	if wanderer_quests.is_empty():
		for k in regions.size():
			wanderer_quests.append(Story.wanderer_quest(k, regions[k]))
	for k in regions_open():
		if wanderers.has(k) and is_instance_valid(wanderers[k]):
			continue
		var q: Dictionary = wanderer_quests[k]
		var c: Array = regions[k]["center"]
		var home := _walkable_near(Vector2i(int(c[0]) + 6, int(c[1]) + 4), k)
		var npc := Npc.new()
		npc.main = self
		var pos := Vector2((home.x + 0.5) * T, (home.y + 0.5) * T)
		npc.setup_wanderer(k, q, pos)
		if q["type"] == "escort" and _wq_state(k) >= 2:
			var dt: Vector2i = escort_dest(k)["tile"]
			npc.position = Vector2((dt.x + 1.5) * T, (dt.y + 0.5) * T)
		entities.add_child(npc)
		npcs.append(npc)
		wanderers[k] = npc


func wanderer_dialog(n: Npc) -> Array:
	var k: int = n.region_k
	var q: Dictionary = n.quest
	var st := _wq_state(k)
	var key := "wq_%d" % k
	if st >= 2:
		return ["Danke noch einmal für deine Hilfe, Wanderer. Mögen die Götter über dich wachen."]
	match str(q["type"]):
		"fetch":
			if st == 0:
				Game.flags[key] = 1
				Game.toast.emit("Neue Bitte: " + str(q["title"]), Color("ffe080"))
				return (q["ask"] as Array).duplicate()
			var have := int(Game.inv.get(q["target"], 0))
			if have >= int(q["n"]):
				Game.inv[q["target"]] = have - int(q["n"])
				return [str(q["thanks"]), _wq_reward(k)]
			return ["Du hast %d von %d %s. Ich warte hier auf dich." % [have, q["n"], Story.GOOD_NAMES[q["target"]]]]
		"escort":
			var dest := escort_dest(k)
			if st == 0 or not n.following:
				if escort and is_instance_valid(escort) and escort != n:
					return ["Du begleitest doch schon jemanden. Bring erst diese Person ans Ziel."]
				Game.flags[key] = 1
				_start_escort(n)
				var lines: Array = (q["ask"] as Array).duplicate() if st == 0 else ["Weiter geht's! Ich bleibe dicht hinter dir."]
				lines.append("Unser Ziel: %s. Ich folge dir." % dest["name"])
				return lines
			return ["Wir müssen nach %s. Ich bleibe dicht hinter dir!" % dest["name"]]
		"bounty":
			if st == 0:
				Game.flags[key] = 1
				Game.toast.emit("Neue Bitte: " + str(q["title"]), Color("ffe080"))
				var lines2: Array = (q["ask"] as Array).duplicate()
				lines2.append("Es streift %s von hier umher." % _dir_name(_bounty_tile(k) - world.tile_at(n.position)))
				return lines2
			if Game.flags.get(key + "_kill", false):
				return [str(q["thanks"]), _wq_reward(k)]
			return ["%s lebt noch. Es streift %s von hier umher." % [q["boss_name"], _dir_name(_bounty_tile(k) - world.tile_at(n.position))]]
	return ["..."]


func _dir_name(d: Vector2i) -> String:
	var a := rad_to_deg(Vector2(d).angle())
	var names := ["im Osten", "im Südosten", "im Süden", "im Südwesten", "im Westen", "im Nordwesten", "im Norden", "im Nordosten"]
	return names[int(round(fposmod(a, 360.0) / 45.0)) % 8]


func _wq_reward(k: int) -> String:
	var q: Dictionary = wanderer_quests[k]
	Game.flags["wq_%d" % k] = 2
	Chronik.count("quests")
	Game.inv["gold"] += int(q["gold"])
	Factions.add({"fetch": "liga", "escort": "waldhueter", "bounty": "garde"}[str(q["type"])], 35 + 2 * k)
	Game.train(q["skill"], float(q["xp"]))
	var it := Items.roll_loot(int(q["lvl"]) + 2, true)
	Game.add_item(it, 1, false)
	Game.play_sfx("victory", 0.0)
	Game.save_game()
	return "Belohnung: %d Gold, %s +%.1f und %s." % [q["gold"], Game.SKILL_NAMES[q["skill"]], q["xp"], Items.item_name(it)]


func _start_escort(n: Npc) -> void:
	escort = n
	n.following = true
	n.hp = n.max_hp
	var dt: Vector2i = escort_dest(n.region_k)["tile"]
	escort_start_d = n.position.distance_to(Vector2((dt.x + 0.5) * T, (dt.y + 0.5) * T))
	escort_ambush = false


func escort_failed(n: Npc) -> void:
	n.following = false
	n.hp = n.max_hp
	n.position = n.home
	escort = null
	Game.flags["wq_%d" % n.region_k] = 0
	Game.toast.emit("%s ist schwer verletzt und flieht zurück. Eskorte gescheitert!" % n.display_name, Color("ff7060"))


func _bounty_tile(k: int) -> Vector2i:
	if _bounty_cache.has(k):
		return _bounty_cache[k]
	if map_name != "world":
		return Vector2i(int(regions[k]["center"][0]), int(regions[k]["center"][1]))
	_bounty_cache[k] = _bounty_tile_calc(k)
	return _bounty_cache[k]


func _bounty_tile_calc(k: int) -> Vector2i:
	var c: Array = regions[k]["center"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (k + 3)
	var a := rng.randf() * TAU
	var base := Vector2i(int(c[0] + cos(a) * 22.0), int(c[1] + sin(a) * 22.0))
	return _walkable_near(base, k)


## Who a monster goes after: the escorted NPC when it is closer than the player.
func enemy_target(pos: Vector2) -> Node2D:
	var best: Node2D = boss_target(pos)
	if pet and is_instance_valid(pet) and pos.distance_to(pet.position) < pos.distance_to(best.position) - 12.0:
		best = pet
	if escort and is_instance_valid(escort) and escort.following:
		if pos.distance_to(escort.position) < pos.distance_to(best.position) - 10.0:
			return escort
	return best


## Nearest player (local or co-op partner on this map).
func boss_target(pos: Vector2) -> Node2D:
	var best: Node2D = player
	if Net.active and Net.is_host:
		var bd := pos.distance_to(player.position)
		for id in Net.remotes:
			var r: Node2D = Net.remotes[id]
			if is_instance_valid(r) and pos.distance_to(r.position) < bd:
				bd = pos.distance_to(r.position)
				best = r
	return best


## Damage from a monster to a target: partners take damage on their own machine.
func hurt(p: Node2D, dmg: float, dir: Vector2) -> void:
	if p is Player:
		(p as Player).take_damage(dmg, dir)


## Area attack (boss slams, meteors): hits the local player and partners.
func area_hit(pos: Vector2, r: float, dmg: float) -> void:
	if player.position.distance_to(pos) < r:
		player.take_damage(dmg, player.position - pos)
	Net.share_area(pos, r, dmg)


## Client: recreate a monster the host reports.
func make_mirror(row: Array) -> Node:
	var pos := Vector2(row[1], row[2])
	var typ := str(row[5])
	var m: Node = null
	if typ == "e":
		var e := spawn_enemy(str(row[6]), pos, int(row[8]), str(row[7]))
		if bool(row[9]):
			e.make_elite()
		e.display_name = str(row[10])
		e.draw_scale = float(row[11])
		if int(row[12]) >= 0:
			e.set_meta("bounty", int(row[12]))
		m = e
	else:
		var b: Node = Witch.new() if typ == "w" else Boss.new()
		b.main = self
		b.position = pos
		var rk := int(row[7])
		if rk >= 0:
			var g: Array = Story.GUARDIANS[rk]
			b.setup_rift(rk, g[0], int(row[8]), g[2])
			rift_guardian = b
		elif str(row[6]) != "":
			b.set_variant(str(row[6]))
		b.apply_level(int(row[8]))
		entities.add_child(b)
		boss = b
		m = b
	m.mirror = true
	m.position = pos
	m.net_pos = pos
	return m


## Client: follow the host to a map.
func net_goto(map: String, pos: Vector2) -> void:
	if map != map_name:
		if map == "world":
			load_map("world", "return" if Game.flags.has("return_x") else "start")
		else:
			load_map(map, "stairs")
	player.position = pos + Vector2(14, 10)
	if world.blocked(player.position, player.radius):
		player.position = pos
	camera.position = player.position
	camera.reset_smoothing()


func _wanderer_tick(delta: float) -> void:
	if map_name != "world":
		return
	wander_t -= delta
	if escort and is_instance_valid(escort) and escort.following:
		var k := escort.region_k
		var dt: Vector2i = escort_dest(k)["tile"]
		var dp := Vector2((dt.x + 0.5) * T, (dt.y + 0.5) * T)
		var d := escort.position.distance_to(dp)
		if not escort_ambush and d < escort_start_d * 0.55:
			escort_ambush = true
			var fam := Story.region_monsters(k, str(regions[k]["biome"]))
			for i in 3 + k / 10:
				var f: Array = fam[i % fam.size()]
				var ang := randf() * TAU
				if Net.client():
					Net.request_spawn(f[0], escort.position + Vector2.from_angle(ang) * 110.0, region_level(k), f[1], false, -1, "")
					continue
				var e := spawn_enemy(f[0], escort.position + Vector2.from_angle(ang) * 110.0, region_level(k), f[1])
				e.position = escort.position + Vector2.from_angle(ang) * 110.0
			Game.toast.emit("Ein Hinterhalt! Beschütze %s!" % escort.display_name, Color("ff9060"))
		if d < 6.0 * T:
			var n := escort
			n.following = false
			escort = null
			hud.show_dialog(n.display_name, [str(n.quest["thanks"]), _wq_reward(k)])
	if wander_t > 0.0:
		return
	wander_t = 1.0
	# bounty monsters appear when the player comes close to their lair
	if bounty_enemy and is_instance_valid(bounty_enemy):
		return
	bounty_enemy = null
	for k in regions_open():
		var q: Dictionary = wanderer_quests[k] if k < wanderer_quests.size() else {}
		if q.is_empty() or q["type"] != "bounty" or _wq_state(k) != 1 or Game.flags.get("wq_%d_kill" % k, false):
			continue
		var bt := _bounty_tile(k)
		var bp := Vector2((bt.x + 0.5) * T, (bt.y + 0.5) * T)
		if bp.distance_to(player.position) < 26.0 * T and Net.client():
			for mm in get_enemies():
				if int(mm.get_meta("bounty", -1)) == k:
					return
			if Time.get_ticks_msec() - _bounty_req_t > 8000:
				_bounty_req_t = Time.get_ticks_msec()
				Net.request_spawn(str(q["target"]), bp, region_level(k) + 2, "riss" if k >= 20 else "", true, k, str(q["boss_name"]))
			return
		if bp.distance_to(player.position) < 26.0 * T:
			var e := spawn_enemy(str(q["target"]), bp, region_level(k) + 2, "riss" if k >= 20 else "")
			e.make_elite()
			e.max_hp *= 2.2
			e.hp = e.max_hp
			e.draw_scale = 1.6
			e.display_name = str(q["boss_name"])
			e.set_meta("bounty", k)
			bounty_enemy = e
			Game.toast.emit("%s wittert dich!" % q["boss_name"], Color("ffb060"))
			return


## Seals two rooms with rune gates: the first opens with 2 rune stones elsewhere in the dungeon,
## the second (farther) one with 3 rune stones inside the first room that must be stepped on in order.
func _build_puzzles(n: String) -> void:
	var u := _find_tile("U")
	if u.x < 0:
		return
	var w := world.w
	var hh := world.h
	var dist := {}
	dist[u] = 0
	var q := [u]
	var qi := 0
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while qi < q.size():
		var c: Vector2i = q[qi]
		qi += 1
		for d in dirs:
			var nb: Vector2i = c + d
			if nb.x < 0 or nb.y < 0 or nb.x >= w or nb.y >= hh or dist.has(nb) or world.is_solid(nb.x, nb.y):
				continue
			dist[nb] = int(dist[c]) + 1
			q.append(nb)
	# corridor tiles: floor runs of at most 3 tiles across
	var corr := {}
	for c in q:
		if _run(c, Vector2i(1, 0)) <= 3 or _run(c, Vector2i(0, 1)) <= 3:
			corr[c] = true
	var comp := {}
	var comps := []
	for c in q:
		if comp.has(c) or corr.has(c):
			continue
		var cid := comps.size()
		var cs := [c]
		comp[c] = cid
		var k := 0
		while k < cs.size():
			var a: Vector2i = cs[k]
			k += 1
			for d in dirs:
				var nb2: Vector2i = a + d
				if dist.has(nb2) and not comp.has(nb2) and not corr.has(nb2):
					comp[nb2] = cid
					cs.append(nb2)
		comps.append(cs)
	var ucomp := -1
	for dy in range(-3, 1):
		for dx in range(-3, 4):
			var uc := u + Vector2i(dx, dy)
			if comp.has(uc):
				ucomp = comp[uc]
	var rooms := []
	for cid in comps.size():
		var cs2: Array = comps[cid]
		if cid == ucomp or cs2.size() < 30:
			continue
		var gates := {}
		var sum := 0
		for a in cs2:
			sum += int(dist[a])
			for d in dirs:
				var nb3: Vector2i = a + d
				if dist.has(nb3) and not comp.has(nb3):
					gates[nb3] = true
		if gates.size() > 8 or gates.is_empty():
			continue
		rooms.append({"tiles": cs2, "gates": gates.keys(), "avg": float(sum) / cs2.size()})
	if rooms.size() < 1:
		return
	rooms.sort_custom(func(x, y): return x["avg"] > y["avg"])
	var far: Dictionary = rooms[0]
	var near: Dictionary = rooms[1] if rooms.size() > 1 else {}
	var blocked := {}
	for r in rooms.slice(0, 2):
		for c in r["tiles"]:
			blocked[c] = true
		for c in r["gates"]:
			blocked[c] = true
	var defs := []
	if not near.is_empty():
		var pool := []
		for c in q:
			if not blocked.has(c) and int(dist[c]) > 5 and world.get_c(c.x, c.y) == "_":
				pool.append(c)
		defs.append([near, _spread(pool, 2, near["gates"][0]), false])
		var pool2 := []
		for c in near["tiles"]:
			if world.get_c(c.x, c.y) == "_":
				pool2.append(c)
		defs.append([far, _spread(pool2, 3, far["gates"][0]), true])
	else:
		var pool3 := []
		for c in q:
			if not blocked.has(c) and int(dist[c]) > 5 and world.get_c(c.x, c.y) == "_":
				pool3.append(c)
		defs.append([far, _spread(pool3, 3, far["gates"][0]), true])
	for gi in defs.size():
		var room: Dictionary = defs[gi][0]
		var sw: Array = defs[gi][1]
		if sw.size() < 2:
			continue
		var key := "pz_%s_%d" % [n, gi]
		var opened: bool = Game.flags.get(key, false)
		for c in room["gates"]:
			world.set_c(c.x, c.y, "_" if opened else "Q")
		for c in sw:
			world.set_c(c.x, c.y, "}" if opened else "{")
		# a treasure chest in the middle of every sealed room
		var tiles: Array = room["tiles"]
		var mid := Vector2.ZERO
		for c in tiles:
			mid += Vector2(c)
		mid /= tiles.size()
		var best: Vector2i = tiles[0]
		for c in tiles:
			if Vector2(c).distance_to(mid) < Vector2(best).distance_to(mid) and world.get_c(c.x, c.y) == "_" and not sw.has(c):
				best = c
		world.set_c(best.x, best.y, "O" if Game.flags.has("chest_%s_%d_%d" % [n, best.x, best.y]) else "c")
		puzzles.append({"gate": room["gates"], "switches": sw, "ordered": defs[gi][2], "next": 0, "key": key, "open": opened})


func _run(c: Vector2i, d: Vector2i) -> int:
	var n := 1
	var i := 1
	while not world.is_solid(c.x + d.x * i, c.y + d.y * i) and i < 8:
		n += 1
		i += 1
	i = 1
	while not world.is_solid(c.x - d.x * i, c.y - d.y * i) and i < 8:
		n += 1
		i += 1
	return n


func _spread(pool: Array, need: int, anchor: Vector2i) -> Array:
	var sw := []
	if pool.size() < need:
		return sw
	for k in need:
		var bc: Vector2i = pool[0]
		var bs := -1.0
		for c in pool:
			if sw.has(c):
				continue
			var sc: float = minf(Vector2(c).distance_to(Vector2(anchor)), 20.0) * 0.3
			var mn := 1e9
			for o in sw:
				mn = minf(mn, Vector2(c).distance_to(Vector2(o)))
			if not sw.is_empty():
				sc += minf(mn, 25.0) * 2.0
			var nbs := 0
			for d2 in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not world.is_solid(c.x + d2.x, c.y + d2.y):
					nbs += 1
			if nbs <= 3:
				sc += 3.0
			if sc > bs:
				bs = sc
				bc = c
		sw.append(bc)
	return sw


func _step_switch(t: Vector2i) -> void:
	for pz in puzzles:
		if pz["open"]:
			continue
		var idx: int = pz["switches"].find(t)
		if idx < 0:
			continue
		if world.get_c(t.x, t.y) != "{":
			return
		if pz["ordered"] and idx != pz["next"]:
			# wrong order: everything resets
			for c in pz["switches"]:
				world.set_c(c.x, c.y, "{")
			pz["next"] = 0
			Game.play_sfx("hurt", 0.2)
			shake(2.0)
			Game.toast.emit("Falsche Reihenfolge! Die Runen erlöschen. (Achte auf die Zeichen I, II, III)", Color("ff9070"))
			return
		world.set_c(t.x, t.y, "}")
		pz["next"] = int(pz["next"]) + 1
		Game.play_sfx("select", 0.0)
		fx.burst(Vector2((t.x + 0.5) * T, (t.y + 0.5) * T), Color("80ffa0"), 12)
		var left := 0
		for c in pz["switches"]:
			if world.get_c(c.x, c.y) == "{":
				left += 1
		if left == 0:
			pz["open"] = true
			Game.flags[pz["key"]] = true
			for c in pz["gate"]:
				world.set_c(c.x, c.y, "_")
				fx.burst(Vector2((c.x + 0.5) * T, (c.y + 0.5) * T), Color("c080ff"), 16)
			Game.play_sfx("door", 0.0)
			shake(3.0)
			Game.use_skill("magie")
			Game.toast.emit("Ein Runentor öffnet sich!", Color("d0a0ff"))
			Game.save_game()
		else:
			Game.toast.emit("Rune aktiviert. Noch %d." % left, Color("b0f0c0"))
		return


func _region_name() -> String:
	if player == null:
		return "Valdrith"
	var t := world.tile_at(player.position)
	var best := "Wildnis von Valdrith"
	var bd := 1e9
	for town in wdata["towns"]:
		var cx: float = town["x"] + town["w"] / 2.0
		var cy: float = town["y"] + town["h"] / 2.0
		var d := Vector2(cx, cy).distance_to(Vector2(t))
		if d < bd:
			bd = d
			best = town["name"]
	if bd < 25:
		return best
	var k := world.region_at(t.x, t.y)
	return str(regions[k]["name"]) if k >= 0 else "Wildnis von Valdrith"


func _find_tile(ch: String) -> Vector2i:
	for y in world.h:
		for x in world.w:
			if world.get_c(x, y) == ch:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func in_town(t: Vector2i, margin := 4) -> String:
	for town in wdata["towns"]:
		if t.x >= town["x"] - margin and t.x <= town["x"] + town["w"] + margin and t.y >= town["y"] - margin and t.y <= town["y"] + town["h"] + margin:
			return town["name"]
	return ""


func world_level(t: Vector2i) -> int:
	return region_level(region_of_tile(t.x, t.y))


func _spawner(delta: float) -> void:
	if Net.client():
		return
	spawn_t -= delta
	if spawn_t > 0.0:
		return
	spawn_t = 0.6
	var enemies := get_enemies()
	for e in enemies:
		if e.position.distance_to(player.position) > 520.0 and e is Enemy and not e.has_meta("bounty"):
			e.queue_free()
	var night := day_time > 0.65 and day_time < 0.92
	if enemies.size() >= (9 if night else 7):
		return
	for attempt in 6:
		var p := player.position + Vector2.from_angle(randf() * TAU) * randf_range(230.0, 330.0)
		var t := world.tile_at(p)
		if world.is_solid(t.x, t.y) or in_town(t, 6) != "":
			continue
		var c := world.get_c(t.x, t.y)
		if c == "~" or c == "b" or c == "=" and randf() < 0.7:
			continue
		var lvl := world_level(t)
		var rk := world.region_at(t.x, t.y)
		var biome: String = regions[rk]["biome"] if rk >= 0 else "meadow"
		var fam := Story.region_monsters(maxi(rk, 0), biome)
		var total := 0
		for f in fam:
			total += int(f[2])
		var pick := randi() % maxi(total, 1)
		var kind := "slime"
		var variant := ""
		for f in fam:
			pick -= int(f[2])
			if pick < 0:
				kind = f[0]
				variant = f[1]
				break
		if night and randf() < 0.3:
			kind = "skeleton"
			variant = "schatten" if biome == "shadow" else ""
		if rk >= 10 and variant == "" and randf() < 0.1 + rk * 0.008:
			variant = "riss"
		var e := spawn_enemy(kind, p, lvl, variant)
		if randf() < (0.02 + 0.004 * lvl) * (2.0 if night else 1.0):
			e.make_elite()
		return


func _discover(delta: float) -> void:
	discover_t -= delta
	if discover_t > 0.0:
		return
	discover_t = 0.5
	var t := world.tile_at(player.position)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var cx := clampi(t.x / 8 + dx, 0, Game.EXP_N - 1)
			var cy := clampi(t.y / 8 + dy, 0, Game.EXP_N - 1)
			Game.explored[cy * Game.EXP_N + cx] = 1
	var town := in_town(t, 8)
	_update_music_context(t, town)
	if town != "" and not Game.flags.get("town_" + town, false):
		Game.flags["town_" + town] = true
		hud.banner(town)
		Game.toast.emit("Neuer Ort entdeckt: " + town, Color("a0e0ff"))
	for key in wdata["entrances"]:
		var parts := str(key).split(",")
		var ep := Vector2i(int(parts[0]), int(parts[1]))
		if ep.distance_to(t) < 12.0 and not Game.flags.get("found_" + key, false):
			Game.flags["found_" + key] = true
			Game.toast.emit("Dungeon entdeckt: " + str(wdata["entrances"][key]["name"]), Color("ffb080"))


const MAP_COLORS := {
	".": Color("4a7a3a"), "T": Color("2a5a2a"), "p": Color("2a4a3a"), "~": Color("2a4a8a"), "b": Color("8a6a3a"),
	"=": Color("a08a5a"), ":": Color("9a9a9a"), "#": Color("5a5a5a"), "M": Color("6a6a6a"), "n": Color("e8eef4"),
	"S": Color("d8c080"), "y": Color("6a8a3a"), ",": Color("4a5a3a"), "%": Color("3a5a4a"), "j": Color("3a4a3a"),
	"H": Color("8a3a2a"), "F": Color("8a6a4a"), "r": Color("7a7a7a"),
}
var _map_img: Image
var _map_tex: ImageTexture


func map_texture() -> ImageTexture:
	var w: int = wdata["w"]
	var h: int = wdata["h"]
	if _map_img == null:
		_map_img = Image.create(w, h, false, Image.FORMAT_RGB8)
		var lut := {}
		for k in MAP_COLORS:
			lut[k.unicode_at(0)] = MAP_COLORS[k]
		for y in h:
			for x in w:
				var c := world_bytes[y * w + x]
				_map_img.set_pixel(x, y, lut.get(c, Color("4a7a3a")))
	var img := _map_img.duplicate() as Image
	# sealed regions are darkened with a violet veil
	var n_open := regions_open()
	if n_open < regions.size():
		for y in range(0, h, 2):
			for x in range(0, w, 2):
				if region_bytes[y * w + x] >= n_open:
					var c0 := img.get_pixel(x, y).lerp(Color(0.18, 0.08, 0.28), 0.65)
					img.fill_rect(Rect2i(x, y, 2, 2), c0)
	var ex := Game.explored
	for cy in Game.EXP_N:
		for cx in Game.EXP_N:
			if ex[cy * Game.EXP_N + cx] == 0:
				img.fill_rect(Rect2i(cx * 8, cy * 8, 8, 8), Color("0a0a12"))
	for key in wdata["entrances"]:
		var parts := str(key).split(",")
		if Game.flags.get("found_" + key, false):
			img.fill_rect(Rect2i(int(parts[0]) - 2, int(parts[1]) - 2, 5, 5), Color("ff8a30"))
	for town in wdata["towns"]:
		if Game.flags.get("town_" + str(town["name"]), false) or town["name"] == "Hollerbrunn":
			img.fill_rect(Rect2i(int(town["x"]), int(town["y"]), int(town["w"]), int(town["h"])), Color("60b0ff"))
	for rk in n_open:
		if not Game.flags.get("rift_%d" % rk, false):
			var rp: Array = regions[rk]["rift"]
			img.fill_rect(Rect2i(int(rp[0]) - 3, int(rp[1]) - 3, 7, 7), Color("d060ff"))
	if not invasion.is_empty():
		var ip: Array = regions[int(invasion["k"])]["rift"]
		img.fill_rect(Rect2i(int(ip[0]) - 4, int(ip[1]) - 4, 9, 9), Color("ff3030"))
	for k in (mini(n_open, wanderer_quests.size()) if map_name == "world" else 0):
		var st := _wq_state(k)
		var wq: Dictionary = wanderer_quests[k]
		if st == 0 and wanderers.has(k) and is_instance_valid(wanderers[k]):
			var wt := world.tile_at(wanderers[k].position)
			img.fill_rect(Rect2i(wt.x - 2, wt.y - 2, 5, 5), Color("ffd040"))
		elif st == 1 and wq["type"] == "bounty" and not Game.flags.get("wq_%d_kill" % k, false):
			var bt := _bounty_tile(k)
			img.fill_rect(Rect2i(bt.x - 3, bt.y - 3, 7, 7), Color("ff3030"))
		elif st == 1 and wq["type"] == "escort":
			var et: Vector2i = escort_dest(k)["tile"]
			img.fill_rect(Rect2i(et.x - 3, et.y - 3, 7, 7), Color("60ff80"))
	if map_name == "world":
		var t := world.tile_at(player.position)
		img.fill_rect(Rect2i(t.x - 3, t.y - 3, 7, 7), Color.WHITE)
	elif Game.flags.has("return_x"):
		img.fill_rect(Rect2i(int(Game.flags["return_x"]) - 3, int(Game.flags["return_y"]) - 3, 7, 7), Color.WHITE)
	_map_tex = ImageTexture.create_from_image(img)
	return _map_tex


func _update_music_context(t: Vector2i, town: String) -> void:
	if hud.title:
		Game.play_music("title")
		return
	var ctx := "world"
	var c := world.get_c(t.x, t.y)
	if town != "":
		ctx = "town"
	elif day_time > 0.66 and day_time < 0.92:
		ctx = "night"
	elif c in ["n", "p"]:
		ctx = "snow"
	elif c in ["S", "y"]:
		ctx = "desert"
	elif c in [",", "%", "j", "m", "q", "d"]:
		ctx = "moor"
	if Game._music_name in ["victory"] and Game.music_player.playing:
		return
	Game.play_music(ctx)


func travel_to(town_name: String) -> void:
	Game.play_sfx("victory", 0.0)
	load_map("world", "town:" + town_name)


# ------------------------------------------------------------------ ground hazards (spore clouds, roots, fire)
var hazards: Array = []


## A danger zone on the ground. delay > 0: warning first. life == 0: one hit when it triggers,
## otherwise it hurts every half second while it lasts. slow: seconds of slow on hit.
func add_hazard(pos: Vector2, r: float, life: float, dmg: float, elem: String, col: Color, delay := 0.0, slow := 0.0) -> void:
	fx.mark(pos, r, maxf(0.3, delay + life), col)
	hazards.append({"p": pos, "r": r, "life": life, "dmg": dmg, "elem": elem, "col": col, "delay": delay, "slow": slow, "tick": 0.0, "fired": false})


func _hazard_tick(delta: float) -> void:
	if hazards.is_empty() or player == null:
		return
	var keep: Array = []
	for hz in hazards:
		if hz["delay"] > 0.0:
			hz["delay"] -= delta
			keep.append(hz)
			continue
		var inside: bool = player.position.distance_to(hz["p"]) < float(hz["r"]) + player.radius
		if float(hz["life"]) <= 0.0:
			if not hz["fired"]:
				hz["fired"] = true
				fx.burst(hz["p"], hz["col"], 14)
				if inside:
					player.take_damage(float(hz["dmg"]), Vector2.ZERO, str(hz["elem"]))
					if float(hz["slow"]) > 0.0:
						player.slow_t = maxf(player.slow_t, float(hz["slow"]))
						fx.text(player.position + Vector2(0, -24), "Festgehalten!", Color("c0a070"))
			continue
		hz["life"] -= delta
		hz["tick"] -= delta
		if hz["tick"] <= 0.0:
			hz["tick"] = 0.5
			fx.burst(hz["p"] + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * float(hz["r"]) * 0.6, hz["col"], 3)
			if inside:
				player.take_damage(float(hz["dmg"]), Vector2.ZERO, str(hz["elem"]))
		if hz["life"] > 0.0:
			keep.append(hz)
	hazards = keep


func spawn_enemy(kind: String, pos: Vector2, level := 1, variant := "") -> Enemy:
	var e := Enemy.new()
	e.main = self
	e.setup(kind, level, variant)
	e.position = pos
	entities.add_child(e)
	return e


func spawn_projectile(kind: String, pos: Vector2, vel: Vector2, dmg: float, team: String, skill: String) -> Projectile:
	var p := Projectile.new()
	p.main = self
	p.kind = kind
	p.vel = vel
	p.dmg = dmg
	p.team = team
	p.skill = skill
	p.position = pos + Vector2(0, -3)
	if kind == "fireball":
		p.life = 1.2
	entities.add_child(p)
	if Net.active and team != "ghost":
		Net.share_projectile(kind, pos, vel, team, dmg)
	return p


## Casts a spell (from the player or as an on-hit effect of a hybrid weapon).
func cast_spell(id: String, origin: Vector2, dir: Vector2, dmg: float, from_proc: bool) -> void:
	dmg *= weather_mult({"feuerball": "fire", "feuersturm": "fire", "frostlanze": "frost", "kettenblitz": "lightning"}.get(id, ""))
	match id:
		"feuerball":
			Game.play_sfx("fireball")
			spawn_projectile("fireball", origin + dir * 6.0, dir * 150.0, dmg, "player", "")
		"frostlanze":
			Game.play_sfx("fireball", 0.3)
			spawn_projectile("frostlanze", origin + dir * 6.0, dir * 200.0, dmg * 0.9, "player", "")
		"kettenblitz":
			Game.play_sfx("explode", 0.3)
			var hit := []
			var from := origin
			var cur_dmg := dmg * 0.85
			for jump in 4:
				var best: Node = null
				var bd := 130.0 if jump == 0 else 80.0
				for e in combat_targets():
					if hit.has(e):
						continue
					var dv: Vector2 = e.position - from
					var dd := dv.length()
					if jump == 0 and dd > 20.0 and dv.normalized().dot(dir) < 0.2:
						continue
					if dd < bd:
						bd = dd
						best = e
				if best == null:
					break
				fx.bolt(from, best.position, Color("a0c8ff"))
				fx.burst(best.position, Color("c0e0ff"), 8)
				best.take_hit(cur_dmg, (best.position - from).normalized() * 60.0)
				hit.append(best)
				from = best.position
				cur_dmg *= 0.85
			if hit.is_empty():
				fx.bolt(origin, origin + dir * 60.0, Color("a0c8ff"))
		"heilung":
			var heal: float = 18.0 + Game.skills["magie"] * 0.6 + Game.skills["heilkunde"] * 0.4 + Game.gear_stat("spell") * 1.5
			Game.hp = minf(Game.max_hp(), Game.hp + heal)
			Game.play_sfx("pickup")
			fx.text(player.position + Vector2(0, -16), "+%d" % roundi(heal), Color("60ff80"))
			fx.ring(player.position, 14.0, Color("80ffa0"), 18)
			Game.use_skill("heilkunde")
		"feuersturm":
			Game.play_sfx("explode")
			shake(4.0)
			fx.ring(origin, 50.0, Color("ff8a30"), 40)
			fx.ring(origin, 30.0, Color("ffd040"), 24)
			for e in combat_targets():
				if e.position.distance_to(origin) < 56.0:
					e.take_hit(dmg * 1.25, (e.position - origin).normalized() * 120.0)
					if is_instance_valid(e):
						e.apply_status("fire", dmg)
	if not from_proc:
		view.on_action("cast")


func spawn_pickup(kind: String, amount: int, pos: Vector2) -> void:
	var p := Pickup.new()
	p.main = self
	p.kind = kind
	p.amount = amount
	p.position = pos
	entities.add_child(p)


func get_enemies() -> Array:
	var out := []
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion() and e.get_parent() == entities:
			out.append(e)
	return out


func count_enemies() -> int:
	return get_enemies().size()


# ------------------------------------------------------------------ loop
func get_move_input() -> Vector2:
	var v := hud.joy_vec
	var k := Vector2.ZERO
	if not hud.typing():
		if Game.key_down("left"):
			k.x -= 1
		if Game.key_down("right"):
			k.x += 1
		if Game.key_down("up"):
			k.y -= 1
		if Game.key_down("down"):
			k.y += 1
	if k != Vector2.ZERO:
		v = k.normalized()
	# game controller: left stick or d-pad
	for dev in Input.get_connected_joypads():
		var j := Vector2(Input.get_joy_axis(dev, JOY_AXIS_LEFT_X), Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y))
		if Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_LEFT): j.x = -1.0
		if Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_RIGHT): j.x = 1.0
		if Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_UP): j.y = -1.0
		if Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_DOWN): j.y = 1.0
		if j.length() > 0.22:
			v = j.limit_length(1.0)
			break
	return v


var _was_safe := false


func _process(delta: float) -> void:
	if player == null:
		return
	camera.position = player.position
	canopy.player_pos = player.position
	_update_light(delta)
	shake_amt = maxf(0.0, shake_amt - delta * 12.0)
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt
	var vs := get_viewport_rect().size
	world.view_rect = Rect2(camera.get_screen_center_position() - vs / 2.0, vs)
	_check_tile_under_player()
	var now_safe := SafeZone.safe_at(self, player.position)
	if now_safe != _was_safe:
		_was_safe = now_safe
		if now_safe:
			Game.toast.emit("Sichere Zone: %s" % in_town(world.tile_at(player.position), 0), Color("a0e0a0"))
	if map_name == "world" and player:
		_spawner(delta)
		_discover(delta)
		_check_rift(delta)
		_wanderer_tick(delta)
		_weather_tick(delta)
		_invasion_tick(delta)
		_fishing_tick(delta)
	_pet_tick(delta)
	_trial_tick(delta)
	_wboss_tick(delta)
	_egame_tick(delta)
	_duel_tick(delta)
	_hazard_tick(delta)
	chronik_t -= delta
	if chronik_t <= 0.0:
		chronik_t = 4.0
		if map_name == Home.NAME:
			view.refresh_home()
		Chronik.check()
	if map_name != "world":
		Game.weather_speed = 1.0
		Game.weather_bow = 1.0
	if player:
		Game.area_level = map_level if map_name != "world" else maxi(1, world_level(world.tile_at(player.position)))


func _check_tile_under_player() -> void:
	var t := world.tile_at(player.position)
	var c := world.get_c(t.x, t.y)
	if c == "h" or c == "m":
		world.set_c(t.x, t.y, "." if map_name == "world" and c == "h" else ("," if c == "m" else world.base))
		Game.add_item("kraeuter" if c == "h" else "pilze", 2 if Shrines.is_on("gaia") else 1)
		Game.play_sfx("pickup")
	var trig := false
	if map_name == Farm.NAME:
		var ft := world.tile_at(player.position + Vector2(0, -12))
		if player.facing.y < -0.3 and Rect2i(Farm.HOUSE.position.x, Farm.DOOR.y, Farm.HOUSE.size.x, 1).has_point(ft) and absi(ft.x - Farm.DOOR.x) <= 2:
			trig = true
			if not on_trigger:
				on_trigger = true
				Game.play_sfx("door")
				load_map(Home.NAME, "stairs")
				if not Game.flags.get("home_seen", false):
					Game.flags["home_seen"] = true
					hud.show_dialog("Dein Haus", ["Willkommen daheim! Das Bett speichert, heilt dich und lässt dich bis zum Morgen schlafen.",
						"Die Truhen oben bewahren Gegenstände sicher auf. Links stehen Sockel für Trophäen besiegter Bosse: Jede Trophäe gibt dir +2 Leben.",
						"Unten liegt dein Kräutergarten: Pflanze Kräuter oder Pilze und ernte nach einer Viertelstunde das Mehrfache."])
				return
	if map_name == "world":
		# entrances are solid-looking cave tiles; trigger when touching from below
		var front := world.tile_at(player.position + Vector2(0, -12))
		var key := "%d,%d" % [front.x, front.y]
		# the whole front wall of a house leads to its door, so you don't have to hit the door tile exactly
		var hd := house_door_of(front) if player.facing.y < -0.3 else Vector2i(-1, -1)
		if hd.x >= 0:
			front = hd
		if hd.x >= 0:
			trig = true
			if not on_trigger:
				on_trigger = true
				if front == home_door():
					home_interact(front, false)
					return
				Game.flags["return_x"] = front.x
				Game.flags["return_y"] = front.y + 1
				Game.play_sfx("door")
				load_map("haus-%d-%d" % [front.x, front.y], "stairs")
				return
		if wdata["entrances"].has(key) and Net.client():
			trig = true
			if not on_trigger:
				on_trigger = true
				Game.toast.emit("Im Koop führt der Gastgeber die Gruppe in Gewölbe. Du folgst automatisch.", Color("c0d0ff"))
		elif wdata["entrances"].has(key):
			trig = true
			if not on_trigger:
				on_trigger = true
				Game.flags["return_x"] = front.x
				Game.flags["return_y"] = front.y + 1
				Game.play_sfx("door")
				load_map(wdata["entrances"][key]["map"], "stairs")
				return
	elif c == "{":
		_step_switch(t)
	elif c == ">":
		trig = true
		if not on_trigger:
			on_trigger = true
			if Net.client():
				Game.toast.emit("Der Gastgeber führt die Gruppe tiefer in den Riss.", Color("c0d0ff"))
			else:
				tower_descend()
				return
	elif c == "U" and map_name == Home.NAME:
		trig = true
		if not on_trigger:
			on_trigger = true
			Game.play_sfx("door")
			load_map(Farm.NAME, "door")
			return
	elif c == "U" and Net.client() and not map_name.begins_with("haus-") and map_name != Farm.NAME:
		trig = true
		if not on_trigger:
			on_trigger = true
			Game.toast.emit("Der Gastgeber führt die Gruppe wieder hinaus.", Color("c0d0ff"))
	elif c == "U":
		trig = true
		if not on_trigger:
			on_trigger = true
			if map_name.begins_with("riss-"):
				tower_end(true)
			Game.play_sfx("door")
			load_map("world", "return")
			return
	if not trig:
		on_trigger = false


func _update_light(delta: float) -> void:
	var outdoor := is_outdoor()
	var night := 0.0
	if outdoor:
		var prev_t := day_time
		day_time = fmod(day_time + delta / DAY_LENGTH, 1.0)
		if day_time < prev_t and Game.flags.has("farm"):
			Farm.new_day(self)
		# 0..0.6 day, 0.6..0.7 dusk, 0.7..0.9 night, 0.9..1 dawn
		if day_time < 0.6:
			night = 0.0
		elif day_time < 0.7:
			night = (day_time - 0.6) / 0.1
		elif day_time < 0.9:
			night = 1.0
		else:
			night = 1.0 - (day_time - 0.9) / 0.1
		var dusk := Color(1.0, 0.78, 0.66)
		var night_col := Color(0.32, 0.36, 0.62)
		var c := base_tint
		if night > 0.0:
			c = base_tint * (dusk.lerp(night_col, clampf(night * 1.3 - 0.3, 0.0, 1.0)) if night < 1.0 else night_col)
		tint.color = c
		player_light.energy = night * 0.9
		var under := world.get_c(world.tile_at(player.position).x, world.tile_at(player.position).y) if player else "."
		ambient.set_mode("moor" if under in [",", "j", "m", "%"] else ("snow" if under in ["n", "p"] else ("night" if night > 0.6 else "day")))
	else:
		tint.color = Color(0.32, 0.3, 0.42) * base_tint
		player_light.energy = 1.15
		ambient.set_mode("dungeon")
	if Game.buffs.has("fackel"):
		player_light.energy = maxf(player_light.energy, 1.0) * 1.4
	player_light.enabled = player_light.energy > 0.02
	if player:
		player_light.position = player.position + Vector2(0, -6)
	for l in lights.get_children():
		l.energy = 1.0 + sin(Time.get_ticks_msec() * 0.013 + l.position.x) * 0.12 + randf() * 0.08


func hitstop(dur: float) -> void:
	Engine.time_scale = 0.08
	await get_tree().create_timer(dur, true, false, true).timeout
	Engine.time_scale = 1.0


func shake(a: float) -> void:
	shake_amt = maxf(shake_amt, a)


# ------------------------------------------------------------------ actions
func do_attack() -> void:
	_dismount_for_action()
	player.attack()


func do_shoot() -> void:
	_dismount_for_action()
	player.shoot()
	view.on_action("shoot")


func do_cast() -> void:
	_dismount_for_action()
	player.cast()


func do_special() -> void:
	_dismount_for_action()
	player.special()


func _dismount_for_action() -> void:
	if player.mounted:
		player.set_mounted(false)


## Mount: a riding wolf, only outdoors. Fighting makes you jump off.
func toggle_mount() -> void:
	if int(Game.inv.get("zuegel", 0)) <= 0:
		Game.toast.emit("Du hast kein Reittier. Zügel gibt es bei Händlern.", Color(0.9, 0.8, 0.7))
		return
	if player.sailing:
		Game.toast.emit("Auf dem Boot kannst du nicht reiten.", Color(0.9, 0.8, 0.7))
		return
	if not player.mounted and map_name != "world":
		Game.toast.emit("Hier drinnen kannst du nicht reiten.", Color(0.9, 0.8, 0.7))
		return
	player.set_mounted(not player.mounted)
	if player.mounted:
		Chronik.count("rides")


# ------------------------------------------------------------------ companion
func _pet_tick(delta: float) -> void:
	if not taming.is_empty():
		_taming_tick(delta)
	var pd: Dictionary = Game.flags.get("pet", {})
	if pd.is_empty() or map_name.begins_with("haus"):
		if pet and is_instance_valid(pet) and map_name.begins_with("haus"):
			pet.queue_free()
			pet = null
		return
	if pet != null and not is_instance_valid(pet):
		pet = null
	if pet == null:
		pet_rest -= delta
		if pet_rest <= 0.0:
			_spawn_pet()


func _spawn_pet() -> void:
	var pd: Dictionary = Game.flags.get("pet", {})
	if pd.is_empty():
		return
	var c := Companion.new()
	c.main = self
	c.setup_pet(pd)
	c.position = player.position + Vector2(-14, 10)
	if world.blocked(c.position, 4.0):
		c.position = player.position
	entities.add_child(c)
	pet = c


func release_pet() -> void:
	if pet and is_instance_valid(pet):
		fx.burst(pet.position, Color("a0ffa0"), 10)
		pet.queue_free()
	pet = null
	Game.flags.erase("pet")


func _try_tame() -> bool:
	var best: Enemy = null
	var bd := 30.0
	for e in get_enemies():
		if Companion.can_tame(e) and e.position.distance_to(player.position) < bd:
			best = e
			bd = e.position.distance_to(player.position)
	if best == null:
		return false
	if best.hp > best.max_hp * 0.5:
		Game.toast.emit("%s ist noch zu wild. Schwäche es zuerst (unter 50 %% Leben)." % best.display_name, Color(0.9, 0.85, 0.7))
		return true
	taming = {"e": best, "t": 2.5}
	best.calm_t = 3.0
	Game.toast.emit("Du redest beruhigend auf %s ein … (Chance %d %%)" % [best.display_name, roundi(Companion.chance(best) * 100.0)], Color("c0ffc0"))
	return true


func _taming_tick(delta: float) -> void:
	var eo: Variant = taming.get("e")
	if eo == null or not is_instance_valid(eo) or (eo as Node).is_queued_for_deletion():
		taming = {}
		return
	var e: Enemy = eo
	if e.position.distance_to(player.position) > 44.0:
		Game.toast.emit("Zu weit weg – das Zähmen bricht ab.", Color("ffb080"))
		e.calm_t = 0.0
		taming = {}
		return
	e.calm_t = maxf(e.calm_t, 0.3)
	if int(taming["t"] * 4.0) != int((taming["t"] - delta) * 4.0):
		fx.burst(e.position + Vector2(0, -8), Color("a0ffa0"), 3)
	taming["t"] = float(taming["t"]) - delta
	if taming["t"] > 0.0:
		return
	taming = {}
	Game.use_skill("tierkunde")
	if randf() < Companion.chance(e):
		Game.use_skill("tierkunde")
		var names: Array = Companion.NAMES.get(e.kind, ["Begleiter"])
		var old: Dictionary = Game.flags.get("pet", {})
		if not old.is_empty():
			Game.toast.emit("%s verabschiedet sich und kehrt in die Wildnis zurück." % str(old.get("name", "")), Color(0.8, 0.8, 0.8))
			release_pet()
		Game.flags["pet"] = {"kind": e.kind, "name": names[randi() % names.size()], "level": e.level}
		Chronik.count("tames")
		fx.burst(e.position, Color("a0ffa0"), 18)
		Game.play_sfx("victory", 0.0)
		Game.toast.emit("Gezähmt! %s (%s) folgt dir nun." % [Game.flags["pet"]["name"], Enemy.TYPES[e.kind]["name"]], Color("a0ffa0"))
		var pos := e.position
		e.queue_free()
		pet_rest = 0.0
		_spawn_pet()
		if pet:
			pet.position = pos
	else:
		e.calm_t = 0.0
		e.cfg["speed"] = float(e.cfg["speed"]) * 1.15
		Game.toast.emit("%s reißt sich los und wird wütend!" % e.display_name, Color("ff9070"))


func do_potion() -> void:
	player.drink()
	view.on_action("drink")


func do_interact() -> void:
	if not fishing.is_empty():
		_fish_pull()
		return
	if map_name == "world" and taming.is_empty() and _try_tame():
		return
	if map_name == Sea.NAME and sea_interact():
		return
	if map_name == "world" and sea_dock_open() and Vector2(world.tile_at(player.position)).distance_to(Vector2(sea_dock_tile())) < 2.6:
		dock_interact()
		return
	var sg := shrine_near()
	if sg != "":
		shrine_interact(sg)
		return
	if map_name == "world" and Abyss.unlocked() and Vector2(world.tile_at(player.position)).distance_to(Vector2(abyss_portal_tile())) < 2.6:
		enter_abyss()
		return
	if map_name == "world" and tower_open() and Vector2(world.tile_at(player.position)).distance_to(Vector2(tower_portal_tile())) < 2.6:
		enter_tower()
		return
	var front := player.position + player.facing * 12.0
	if map_name == Farm.NAME and _farm_interact(front):
		return
	for p in [front, player.position + player.facing * 17.0, player.position + player.facing * 6.0]:
		var t := world.tile_at(p)
		var c := world.get_c(t.x, t.y)
		match c:
			"W", "&", "$", "!":
				hud.open_menu("craft", "", "", {"W": "bench", "&": "anvil", "$": "brew", "!": "fire"}[c])
				return
			"c", "K":
				world.set_c(t.x, t.y, "O")
				Game.flags["chest_%s_%d_%d" % [map_name, t.x, t.y]] = true
				Game.play_sfx("chest", 0.0)
				if c == "K":
					Game.add_item("schluessel", 1)
					Game.add_item("pfeile", 10)
				elif map_name == Sea.NAME:
					Game.add_item("gold", 30 * map_level + randi() % 60)
					if randf() < 0.5:
						Game.add_item("perle", 1 + randi() % 2)
					if randf() < 0.4:
						spawn_pickup(Items.roll_gem(map_level), 1, player.position + player.facing * 10.0 + Vector2(-6, 0))
					spawn_pickup(Items.roll_loot(map_level + 1, true), 1, player.position + player.facing * 10.0)
				elif map_name.begins_with("dg_") or map_name == Abyss.NAME:
					var fur := Deco.roll_loot(0.08)
					if fur != "":
						spawn_pickup(fur, 1, player.position + player.facing * 10.0 + Vector2(0, 8))
					if randf() < 0.35:
						spawn_pickup(Items.roll_gem(map_level), 1, player.position + player.facing * 10.0 + Vector2(-6, 0))
					Game.add_item("trank", 1)
					Game.add_item("gold", 15 * map_level + randi() % 20)
					spawn_pickup(Items.roll_loot(map_level, true), 1, player.position + player.facing * 10.0)
					if randf() < 0.5:
						spawn_pickup(Items.roll_loot(map_level), 1, player.position + player.facing * 10.0 + Vector2(6, 0))
				else:
					Game.add_item("trank", 1)
					Game.add_item("pfeile", 5)
					Game.add_item("gold", 15)
				Game.save_game()
				return
			"z":
				Game.hp = Game.max_hp()
				Game.mana = Game.max_mana()
				var slept := false
				if map_name == Home.NAME and day_time > 0.45:
					day_time = 0.05
					Farm.new_day(self)
					slept = true
				Game.save_game()
				Game.play_sfx("select", 0.0)
				if slept:
					hud.show_dialog("", ["Du schläfst bis zum nächsten Morgen.", "Auf dem Hof beginnt %s. Leben und Mana sind wieder voll, das Spiel wurde gespeichert." % Farm.status_line()])
				else:
					hud.show_dialog("", ["Du legst dich kurz hin und ruhst dich aus.", "Leben und Mana sind wieder voll. Das Spiel wurde gespeichert.", "Ab dem Abend kannst du hier bis zum nächsten Morgen schlafen."])
				return
			"D" when map_name == "world" and t == home_door():
				home_interact(t)
				return
			"V":
				hud.open_menu("stash")
				return
			"8" when map_name.begins_with("haus-") and house_info(map_name)["kind"] == "tavern":
				hud.open_menu("tavern")
				return
			"^":
				_trophy_interact(t)
				return
			"*":
				_garden_interact(t)
				return
			"H", "I" when map_name == "world" and house_door_of(t).x >= 0:
				var hd2 := house_door_of(t)
				if hd2 == home_door():
					home_interact(hd2)
				else:
					Game.flags["return_x"] = hd2.x
					Game.flags["return_y"] = hd2.y + 1
					Game.play_sfx("door")
					load_map("haus-%d-%d" % [hd2.x, hd2.y], "stairs")
				return
			"D" when map_name == "world":
				Game.flags["return_x"] = t.x
				Game.flags["return_y"] = t.y + 1
				Game.play_sfx("door")
				load_map("haus-%d-%d" % [t.x, t.y], "stairs")
				return
			"G":
				hud.open_menu("travel")
				Game.play_sfx("select")
				return
			"L":
				if Game.inv["schluessel"] > 0:
					Game.inv["schluessel"] -= 1
					Game.flags["door_open_" + map_name] = true
					for y in world.h:
						for x in world.w:
							if world.get_c(x, y) == "L":
								world.set_c(x, y, "_")
					Game.play_sfx("door", 0.0)
					Game.toast.emit("Die Tür öffnet sich knarrend...", Color("f0e0a0"))
				else:
					Game.toast.emit("Verschlossen. Irgendwo muss ein Schlüssel sein.", Color("ff9070"))
				return
	for n in npcs:
		if n.near(player.position) and n.npc_id == "markt":
			hud.open_menu("event")
			return
		if n.near(player.position) and n.npc_id == "arena":
			hud.open_menu("arena")
			return
		if n.near(player.position) and n.npc_id == "greta":
			hud.open_menu("hof")
			return
		if n.near(player.position) and n.npc_id == "zimmermann":
			hud.open_menu("zimmermann")
			return
		if n.near(player.position):
			var shop_id: String = n.npc_id
			if Items.SHOPS.has(shop_id) and Game.flags.get(shop_id + "_talk", false):
				hud.open_menu("shop", shop_id, n.display_name)
				return
			hud.show_dialog(n.display_name, n.dialog())
			Game.play_sfx("select")
			return
	for p in [front, player.position + player.facing * 17.0]:
		var t := world.tile_at(p)
		match world.get_c(t.x, t.y):
			"x", "o":
				Game.toast.emit("Schlag mit dem Schwert darauf.", Color("d0d0d0"))
				return
			"D":
				Game.toast.emit("Die Tür ist verriegelt.", Color("d0d0d0"))
				return
	if map_name == Home.NAME:
		var dt := world.tile_at(front)
		if Deco.can_place(world, dt):
			hud.deco_tile = dt
			hud.open_menu("deko")
			return
	if map_name == "world":
		for p2 in [player.position + player.facing * 14.0, player.position + player.facing * 24.0]:
			var wt := world.tile_at(p2)
			if world.get_c(wt.x, wt.y) == "~":
				_fish_start(Vector2((wt.x + 0.5) * T, (wt.y + 0.5) * T))
				return
	Game.toast.emit("Hier gibt es nichts zu tun.", Color(0.8, 0.8, 0.8, 0.8))


func hit_tile(p: Vector2) -> void:
	var t := world.tile_at(p)
	var c := world.get_c(t.x, t.y)
	if c != "x" and c != "o":
		return
	var key := "%d_%d" % [t.x, t.y]
	tile_hits[key] = int(tile_hits.get(key, 0)) + 1
	Game.play_sfx("hit")
	shake(1.0)
	var center := Vector2(t.x * T + 8, t.y * T + 8)
	if c == "x":
		fx.burst(center, Color("a87440"), 6)
		if tile_hits[key] % 2 == 0:
			var n := (1 + (1 if randf() < Game.skills["holzfaellen"] / 60.0 else 0)) * (2 if Mastery.on("holzfaellen") else 1) * (2 if randf() < Talents.bonus("gather") else 1)
			Game.add_item("holz", n)
			Game.use_skill("holzfaellen")
		if tile_hits[key] >= 6:
			world.set_c(t.x, t.y, "X")
	else:
		fx.burst(center, Color("f0c040"), 6)
		if tile_hits[key] % 3 == 0:
			Game.add_item("erz", (1 + (1 if randf() < Game.skills["bergbau"] / 80.0 else 0)) * (2 if Mastery.on("bergbau") else 1) * (2 if randf() < Talents.bonus("gather") else 1))
			Game.use_skill("bergbau")
			if randf() < (0.05 + Game.skills["bergbau"] / 2000.0) * (2.0 if Mastery.on("bergbau") else 1.0):
				var rk := region_of_tile(t.x, t.y) if map_name == "world" else 0
				Game.add_item(Items.roll_gem(region_level(maxi(rk, 0))), 1)
		if tile_hits[key] >= 9:
			world.set_c(t.x, t.y, "R")


# ------------------------------------------------------------------ events
func _on_skill_gained(s: String, amount: float, value: float) -> void:
	hud.add_toast("%s +%.1f  (%.1f)" % [Game.SKILL_NAMES[s], amount, value], Color("ffe080"))


func boss_intro(b: Entity) -> void:
	Game.play_sfx("roar", 0.0)
	Game.play_music("final" if b.variant in ["schatten", "abgrund"] else "boss")
	shake(4.0)
	var bv: String = b.variant
	if Boss.WORLD.has(bv):
		hud.banner(str(b.display_name).split(",")[0])
		Game.toast.emit("%s greift an! Ruft eure Gefährten." % b.display_name, Color("ffb080"))
	elif bv == "riss":
		var taunts := ["Du wagst es, den Riss zu stören? Die Leere wird dich verschlingen!",
			"Noch ein Narr, der glaubt, er könne heilen, was zerbrochen ist.",
			"Der Riss nährt mich. Und bald nährst du ihn.",
			"Das Weltenherz bleibt zerbrochen. Dafür sorge ich."]
		hud.show_dialog(str(b.display_name).split(",")[0], [taunts[b.rift_k % taunts.size()]])
	elif bv == "kaldor":
		hud.show_dialog("Kaldor", ["Kälte... Stille... und dann kommst DU.", "Der Splitter hält mein Eis am Leben. Du wirst hier erfrieren wie alle vor dir!"])
	elif bv == "zirra":
		hud.show_dialog("Zirra", ["Ich habe dich kommen sehen, Wanderer. Im Sand, in den Sternen.", "Und ich sah auch dein Ende. Hier. Heute."])
	elif bv == "see":
		hud.show_dialog("Nhyra", ["Das Meer gehört MIR. Jedes Schiff, jeder Seemann, jeder Tropfen.", "Salzherz fütterte mich mit Gefangenen. Heute fütterst DU mich."])
	elif bv == "abgrund":
		hud.show_dialog("Xal'Vereth", ["Endlich. Der kleine Held, der mein Werkzeug zerbrach.",
			"Der Schattenkönig, der Kult, die Risse – alles war nur Hunger. MEIN Hunger.", "Komm näher. Ich verschlinge Welten. Du bist nur ein Bissen."])
	elif bv == "schatten":
		hud.show_dialog("Der Schattenkönig", ["Vier Splitter... Du hast sie mir gebracht. Wie aufmerksam.", "Ich habe das Weltenherz zerbrochen, und ich werde es auch besitzen. MIR!"])
	elif b is Witch:
		hud.show_dialog("Ulgra", ["Hihihi... Frisches Fleisch für meinen Sumpf!",
			"Morgrath war ein Narr. Mein Splitter bleibt hier unten, bei mir und meinen Irrlichtern!"])
	else:
		hud.show_dialog("Morgrath", ["Wer wagt es, meinen Schlaf zu stören?",
			"Der Splitter des Weltenherzens gehört MIR. Deine Knochen werden meine Gruft schmücken!"])


func boss_phase(b: Node, ph: int) -> void:
	Game.play_sfx("roar", 0.0)
	shake(8.0)
	if b.variant == "see":
		hud.show_dialog("Nhyra", ["Die Flut steigt!"] if ph == 2 else ["Ich ziehe dich hinab in die Tiefe, wo das Licht stirbt!"])
		if ph == 3:
			Game.play_music("final")
			b.dmg_mult *= 1.2
		return
	if b.variant == "abgrund":
		if ph == 2:
			hud.show_dialog("Xal'Vereth", ["Du schmeckst nach Licht. Wie widerlich.", "Dann eben Dunkelheit. Nur ein Kreis wird dich noch schützen."])
		else:
			Game.play_music("final")
			hud.show_dialog("Xal'Vereth", ["NEIN! Ich war vor der Welt, und ich werde nach ihr sein!", "Der ganze Abgrund erhebt sich!"])
			b.tint = Color(0.6, 0.1, 0.2)
			b.dmg_mult *= 1.25
		return
	if ph == 2:
		hud.show_dialog(str(b.display_name), ["Du bist stärker, als ich dachte...", "Doch die Schatten gehorchen MIR. Steht auf, meine Diener!"])
	else:
		Game.play_music("final")
		hud.show_dialog(str(b.display_name), ["GENUG! Ich bin älter als die Welt selbst!", "Ich war ein Erstgeborener. Ich zerbrach das Herz, und ich zerbreche DICH!"])
		b.tint = Color(0.35, 0.2, 0.6)
		b.dmg_mult *= 1.2


func boss_defeated() -> void:
	Game.play_music("victory")
	Game.toast.emit(boss.display_name.split(",")[0] + " ist besiegt!" if is_instance_valid(boss) else "Besiegt!", Color("ffe080"))
	Game.save_game()


func shard_collected() -> void:
	Game.play_sfx("victory", 0.0)
	Game.save_game()
	var ns := int(Game.inv["splitter"])
	var lines := ["Splitter %d von 5! Er pulsiert in warmem Licht, als würde er atmen." % ns]
	match ns:
		1:
			lines.append("Ein Splitter des Weltenherzens. Bertolt in Hollerbrunn wird wissen wollen, was du gefunden hast.")
		2:
			lines.append("Beide Splitter verschmelzen mit hellem Klang. Jetzt ist der Riss im Nebelmoor schwach genug, um ihn zu schließen.")
		3:
			lines.append("Die Splitter rufen einander. Du spürst einen Zug nach Norden, zum Frostthron.")
		4:
			lines.append("Vier Splitter. Der fünfte liegt beim Schattenkönig, im Herzen der Schattenlande.")
		_:
			lines.append("Alle fünf Splitter sind vereint! Trag sie zum Urriss in den Schattenlanden und schließe ihn.")
	lines.append("Ziel: " + current_goal())
	hud.show_dialog("Weltenherz-Splitter", lines)


## Weltenherz-Modus: the world starts over, stronger. You keep skills, gear, gold, titles, pets.
func can_start_ng() -> bool:
	return Game.flags.get("rift_%d" % (regions.size() - 1), false)


func start_ng() -> void:
	if not can_start_ng() or Net.client():
		return
	if player and player.mounted:
		player.set_mounted(false)
	for k in Game.flags.keys():
		var ks := str(k)
		for pre in ["rift_", "q_", "wq_", "boss", "chest_", "door_open", "tavern_meal_", "abgrund_"]:
			if ks.begins_with(pre):
				Game.flags.erase(k)
				break
	Game.flags["regions_open"] = 1
	Game.flags["ng"] = Game.ng() + 1
	Game.inv["splitter"] = 0
	invasion = {}
	rebuild_quests()
	Chronik.count("ng")
	load_map("world", "start")
	view.refresh_progress()
	hud.show_dialog("Weltenherz-Modus · Zyklus %d" % Game.ng(), [
		"Das Weltenherz pulsiert – doch aus seinem Licht bricht ein neuer, tieferer Riss hervor.",
		"Die Splitter zerspringen erneut und verstreuen sich über Valdrith. Alle Risse öffnen sich wieder.",
		"Die Monster sind jetzt %d Stufen stärker. Dafür gibt es neue Ausrüstungsstufen (Ewigkeits-, Sternenherz-, Ursprungs-), neue Eigenschaften wie Lebensraub, Abklingzeit und Beuteglück und eine %d %% höhere Chance auf legendäre Beute." % [Game.ng_bonus(), roundi((Game.ng_legend_mult() - 1.0) * 100.0)],
		"Fähigkeiten, Ausrüstung, Gold, Ruf, Titel, Begleiter und Reittier behältst du. Ziel: " + current_goal()])
	Game.save_game()


# ------------------------------------------------------------------ the endless rift
func tower_level(floor_n: int) -> int:
	return region_level(regions_open() - 1) + 1 + floor_n


# ------------------------------------------------------------------ arena, duels and trading
var duel := {}
var duel_in := -1
var trade_in := {}
var trade_price := 0
var trade_out := {"items": {}, "price": 0, "peer": -1}
var _arena_pos := Vector2.ZERO


func arena_master_pos() -> Vector2:
	if _arena_pos != Vector2.ZERO or map_name != "world":
		return _arena_pos
	for town in wdata["towns"]:
		if town["name"] == "Westmark":
			var st := Vector2i(int(town["stone"][0]), int(town["stone"][1]))
			var t := _walkable_near(st + Vector2i(-4, 2), world.region_at(st.x, st.y), 0)
			_arena_pos = Vector2((t.x + 0.5) * T, (t.y + 0.5) * T)
	return _arena_pos


func _spawn_arena_master() -> void:
	var npc := Npc.new()
	npc.main = self
	npc.setup_special("arena", "Arenameister Daran")
	npc.position = arena_master_pos()
	entities.add_child(npc)
	npcs.append(npc)


func arena_fight(i: int) -> void:
	if i > Arena.rank() or Net.client():
		return
	var mp := world.tile_at(arena_master_pos())
	Game.flags["return_x"] = mp.x
	Game.flags["return_y"] = mp.y + 1
	if player.mounted:
		player.set_mounted(false)
	load_map(Arena.NAME, "stairs")
	var cd: Array = Arena.CHAMPIONS[i]
	var e := spawn_enemy(str(cd[1]), Vector2(11 * T, 4 * T), map_level + int(cd[3]), str(cd[2]))
	e.make_elite()
	e.max_hp *= float(cd[4])
	e.hp = e.max_hp
	e.display_name = str(cd[0])
	e.set_meta("arena_champ", i)
	hud.banner("Arena: " + str(cd[0]).split(",")[0])
	Game.play_sfx("roar", 0.0)


func _arena_won(i: int) -> void:
	var reward: int = Arena.PRICE_RANK[i + 1]
	Game.add_item("gold", reward)
	if i == Arena.rank():
		Game.flags["arena_rank"] = i + 1
	Chronik.count("arena")
	Game.play_sfx("victory", 0.0)
	hud.banner("Sieg! Arena-Rang %d" % Arena.rank())
	Game.toast.emit("Der Arenameister zahlt dir %d Gold. Geh die Treppe hinunter, um die Arena zu verlassen." % reward, Color("ffe080"))
	Game.save_game()


## Monsters plus the duel partner (if a duel runs on this map).
func combat_targets() -> Array:
	var out := get_enemies()
	if not duel.is_empty() and duel["state"] == "on":
		var rn: Node = Net.remotes.get(int(duel["peer"]), null)
		if rn and is_instance_valid(rn):
			out.append(rn)
	return out


func duel_with(pid: int) -> bool:
	return not duel.is_empty() and duel["state"] == "on" and int(duel["peer"]) == pid


func duel_invite(pid: int) -> void:
	duel = {"peer": pid, "state": "wait", "t": 120.0}
	Net.send_game(pid, {"t": "duel"})


func duel_answer(accept: bool) -> void:
	if duel_in < 0:
		return
	var pid := duel_in
	duel_in = -1
	if not accept:
		Net.send_game(pid, {"t": "duel_no"})
		return
	Net.send_game(pid, {"t": "duel_ok"})
	_duel_start(pid)


func _duel_start(pid: int) -> void:
	duel = {"peer": pid, "state": "on", "t": 90.0}
	Game.hp = Game.max_hp()
	hud.banner("Duell gegen %s!" % Net.peer_name(pid))
	Game.play_sfx("roar", 0.0)


func _duel_tick(delta: float) -> void:
	if duel.is_empty():
		return
	duel["t"] = float(duel["t"]) - delta
	if float(duel["t"]) <= 0.0:
		if duel["state"] == "on":
			Game.toast.emit("Das Duell endet unentschieden.", Color("e0e0e0"))
		duel = {}


func _duel_hit(pid: int, d: float) -> void:
	if not duel_with(pid) or player.dodge_t > 0.0:
		return
	Game.hp -= d
	player.flash = 0.15
	fx.text(player.position + Vector2(0, -16), "%d" % roundi(d), Color("ff8080"))
	if Game.hp <= Game.max_hp() * 0.15:
		Game.hp = Game.max_hp()
		Net.send_game(pid, {"t": "dend"})
		duel = {}
		hud.banner("Duell verloren")


func trade_send(pid: int) -> void:
	if trade_out["items"].is_empty():
		return
	trade_out["peer"] = pid
	Net.send_game(pid, {"t": "trade", "items": trade_out["items"], "price": int(trade_out["price"])})
	hud.menu_msg = "Angebot an %s geschickt." % Net.peer_name(pid)


func trade_answer(accept: bool) -> void:
	if trade_in.is_empty():
		return
	var ti := trade_in
	trade_in = {}
	if accept and int(Game.inv["gold"]) < int(ti["price"]):
		hud.menu_msg = "Du hast nicht genug Gold."
		accept = false
	if accept:
		trade_price = int(ti["price"])
	Net.send_game(int(ti["peer"]), {"t": "trade_ok" if accept else "trade_no"})


# ------------------------------------------------------------------ save transfer over a co-op connection
var save_in := {}
var _save_parts := {}
const SAVE_CHUNK := 12000


func send_save(pid: int) -> void:
	Game.save_game()
	var code := Game.export_code()
	var n := ceili(float(code.length()) / SAVE_CHUNK)
	for i in n:
		Net.send_game(pid, {"t": "save_part", "i": i, "n": n, "d": code.substr(i * SAVE_CHUNK, SAVE_CHUNK)})


func _on_save_part(pid: int, msg: Dictionary) -> void:
	if not _save_parts.has(pid):
		_save_parts[pid] = {}
	var parts: Dictionary = _save_parts[pid]
	parts[int(msg["i"])] = str(msg["d"])
	var n := int(msg["n"])
	if parts.size() < n:
		return
	var code := ""
	for i in n:
		code += str(parts.get(i, ""))
	_save_parts.erase(pid)
	var d := Game.decode_code(code)
	if d.is_empty():
		Game.toast.emit("Der empfangene Spielstand ist beschädigt.", Color("ff9070"))
		return
	save_in = {"peer": pid, "data": d}
	Game.toast.emit("%s hat dir einen Spielstand geschickt. Menü → Spieler." % Net.peer_name(pid), Color("ffe080"))


## Replaces the game with a transferred save and restarts in the world.
func apply_transfer(d: Dictionary) -> void:
	if Net.active:
		Net.leave_game()
	if not Game.import_save(d):
		hud.menu_msg = "Der Spielstand konnte nicht geladen werden."
		return
	_market_pos = Vector2.ZERO
	_arena_pos = Vector2.ZERO
	hud.close_menu()
	load_map("world", "start")
	hud.banner("Spielstand übernommen")
	Game.play_sfx("chest", 0.0)


func on_trade_msg(pid: int, msg: Dictionary) -> void:
	match str(msg["t"]):
		"trade":
			trade_in = {"peer": pid, "items": msg["items"], "price": int(msg["price"])}
			Game.toast.emit("%s bietet dir einen Handel an. Menü → Spieler." % Net.peer_name(pid), Color("ffe080"))
		"trade_no":
			hud.menu_msg = "%s hat den Handel abgelehnt." % Net.peer_name(pid)
		"trade_ok":
			# hand over what we still have
			var give := {}
			for id in trade_out["items"]:
				var n := mini(int(trade_out["items"][id]), int(Game.inv.get(id, 0)))
				if n > 0:
					Game.inv[id] = int(Game.inv[id]) - n
					give[id] = n
			trade_out = {"items": {}, "price": 0, "peer": -1}
			Net.send_game(pid, {"t": "trade_give", "items": give})
			Game.toast.emit("Handel mit %s abgeschlossen." % Net.peer_name(pid), Color("a0ffa0"))
		"trade_give":
			for id in msg["items"]:
				Game.add_item(str(id), int(msg["items"][id]))
			var price := mini(trade_price, int(Game.inv["gold"]))
			trade_price = 0
			Game.inv["gold"] = int(Game.inv["gold"]) - price
			if price > 0:
				Net.send_game(pid, {"t": "trade_pay", "g": price})
			Game.toast.emit("Handel abgeschlossen.", Color("a0ffa0"))
			Chronik.count("trades")
			Game.save_game()
		"trade_pay":
			Game.add_item("gold", int(msg["g"]))
			Chronik.count("trades")
			Game.save_game()


# ------------------------------------------------------------------ daily / weekly tasks + festivals
var egame := {}
var market_npc: Node = null


var _market_pos := Vector2.ZERO


func market_pos() -> Vector2:
	if _market_pos != Vector2.ZERO:
		return _market_pos
	if map_name != "world":
		return Vector2.ZERO
	for town in wdata["towns"]:
		if town["name"] == "Hollerbrunn":
			var st := Vector2i(int(town["stone"][0]), int(town["stone"][1]))
			var t := _walkable_near(st + Vector2i(4, 2), world.region_at(st.x, st.y), 0)
			_market_pos = Vector2((t.x + 0.5) * T, (t.y + 0.5) * T)
			return _market_pos
	return Vector2.ZERO


func _spawn_market() -> void:
	var sd: Dictionary = Events.SEASONS[Events.season()]
	var npc := Npc.new()
	npc.main = self
	npc.setup_market(str(sd["npc"]))
	npc.position = market_pos()
	entities.add_child(npc)
	npcs.append(npc)
	market_npc = npc


func claim_task(weekly: bool, i: int) -> String:
	var t: Dictionary = Events.tasks(weekly)[i]
	if t["claimed"] or Events.progress(t) < int(t["goal"]):
		return ""
	t["claimed"] = true
	var lvl := region_level(maxi(0, regions_open() - 1))
	if weekly:
		Game.add_item("gold", 800 + 40 * lvl)
		Game.add_item("essenz", 6)
		Game.add_item("festmarke", 8)
		Game.add_item(Items.roll_gem(lvl + 2), 1)
	else:
		Game.add_item("gold", 120 + 15 * lvl)
		Game.add_item("essenz", 2)
		Game.add_item("festmarke", 2)
	Chronik.count("tasks")
	Game.play_sfx("victory", 0.0)
	Game.save_game()
	return "Belohnung erhalten: %s" % ("%d Gold, 6 Essenz, Edelstein, 8 Festmarken" % (800 + 40 * lvl) if weekly else "%d Gold, 2 Essenz, 2 Festmarken" % (120 + 15 * lvl))


func buy_event(id: String, price: int) -> String:
	if Events.tokens() < price:
		return "Nicht genug Festmarken."
	var lvl := region_level(maxi(0, regions_open() - 1))
	var sd: Dictionary = Events.SEASONS[Events.season()]
	match id:
		"essenz5":
			Game.add_item("essenz", 5)
		"gem":
			Game.add_item(Items.roll_gem(lvl + 2), 1)
		"set":
			Game.add_item(Items.roll_set(lvl + 1), 1)
		"title":
			var tl: Array = Game.flags.get("event_titles", [])
			if tl.has(sd["title"]):
				return "Den Titel hast du schon."
			tl.append(sd["title"])
			Game.flags["event_titles"] = tl
	Game.inv["festmarke"] = Events.tokens() - price
	Game.play_sfx("pickup", 0.0)
	return "Gekauft!"


func start_event_game() -> void:
	if not egame.is_empty() or map_name != "world":
		return
	var season := Events.season()
	var c := market_pos()
	if season == "winter":
		egame = {"kind": "snow", "t": 90.0, "n": 0, "goal": 15, "foes": []}
	else:
		egame = {"kind": "collect", "t": 90.0, "n": 0, "goal": 10, "start": int(Game.inv.get("festgut", 0))}
		for i in 12:
			for tries in 10:
				var p := c + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 150.0)
				if not world.blocked(p, 5.0):
					spawn_pickup("festgut", 1, p)
					break
	hud.banner(str(Events.SEASONS[season]["game"]))
	Game.play_sfx("select", 0.0)


func _egame_tick(delta: float) -> void:
	if egame.is_empty():
		return
	egame["t"] = float(egame["t"]) - delta
	if egame["kind"] == "snow":
		var alive := 0
		for f in egame["foes"]:
			if is_instance_valid(f) and not f.is_queued_for_deletion():
				alive += 1
		if alive < 4 and not Net.client():
			var c := market_pos()
			for tries in 8:
				var p := c + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 100.0)
				if not world.blocked(p, 5.0):
					egame["foes"].append(spawn_enemy("schneemann", p, 1))
					break
	else:
		egame["n"] = int(Game.inv.get("festgut", 0)) - int(egame["start"])
	if int(egame["n"]) >= int(egame["goal"]):
		_egame_end(true)
	elif float(egame["t"]) <= 0.0 or map_name != "world":
		_egame_end(false)


func _egame_end(won: bool) -> void:
	var g := egame
	egame = {}
	if g["kind"] == "snow":
		for f in g["foes"]:
			if is_instance_valid(f):
				f.queue_free()
	else:
		Game.inv["festgut"] = 0
		for e in entities.get_children():
			if e is Pickup and e.kind == "festgut":
				e.queue_free()
	if won:
		Game.add_item("festmarke", 5)
		Chronik.count("festivals")
		Game.play_sfx("victory", 0.0)
		hud.banner("Gewonnen! +5 Festmarken")
	else:
		Game.toast.emit("Die Zeit ist um (%d/%d). Versuch es gleich noch einmal!" % [int(g["n"]), int(g["goal"])], Color("ffb080"))


# ------------------------------------------------------------------ world bosses (random, made for co-op)
var wboss: Node = null
var wboss_t := 600.0
var wboss_life := 0.0
var wboss_info := ""


func _wboss_tick(delta: float) -> void:
	if Net.client():
		return
	if wboss and is_instance_valid(wboss):
		if map_name == "world":
			wboss_life -= delta
			if wboss_life <= 0.0 and not wboss.active:
				wboss.queue_free()
				wboss = null
				wboss_info = ""
				wboss_t = randf_range(1200.0, 1800.0)
				Game.toast.emit("Der Weltboss zieht sich zurück …", Color("ffb080"))
				Net.announce_wboss("", "Der Weltboss zieht sich zurück …")
		return
	if wboss_info != "" and map_name == "world":
		wboss_info = ""
	if map_name != "world":
		return
	wboss_t -= delta
	if wboss_t <= 0.0:
		spawn_world_boss()


func spawn_world_boss(kind := "") -> void:
	var n := regions_open()
	var k := randi_range(maxi(0, n - 4), n - 1)
	var rp: Array = regions[k]["rift"]
	# away from the rift guardian and from towns, but inside the region
	var rc := Vector2i(int(rp[0]), int(rp[1]))
	var t := rc
	for tries in 20:
		var off := Vector2.from_angle(randf() * TAU) * randf_range(24.0, 42.0)
		t = _walkable_near(rc + Vector2i(roundi(off.x), roundi(off.y)), k, 4)
		if in_town(t, 8) == "" and Vector2(t - rc).length() > 18.0 and world.region_at(t.x, t.y) == k:
			break
	if kind == "":
		kind = Boss.WORLD.keys()[randi() % Boss.WORLD.size()]
	var b := Boss.new()
	b.main = self
	b.position = Vector2((t.x + 0.5) * T, (t.y + 0.5) * T)
	b.set_variant(kind)
	b.apply_level(region_level(k) + 2)
	entities.add_child(b)
	wboss = b
	wboss_life = 600.0
	wboss_t = randf_range(1200.0, 1800.0)
	var nm: String = str(b.display_name).split(",")[0]
	var pt := world.tile_at(player.position)
	var dirs := ["Osten", "Südosten", "Süden", "Südwesten", "Westen", "Nordwesten", "Norden", "Nordosten"]
	var ang := Vector2(t - pt).angle()
	var dname: String = dirs[posmod(roundi(ang / (PI / 4.0)), 8)]
	wboss_info = "Weltboss %s · %s (%s)" % [nm, regions[k]["name"], dname]
	hud.banner("Ein Weltboss erscheint!")
	var msg := "%s ist in %s aufgetaucht, im %s! Gemeinsam seid ihr stärker." % [b.display_name, regions[k]["name"], dname]
	Game.toast.emit(msg, Color("ffb080"))
	Game.play_sfx("roar", 0.0)
	Net.announce_wboss("Weltboss %s · %s" % [nm, regions[k]["name"]], msg)


func world_boss_down(b: Node) -> void:
	Chronik.count("worldbosses")
	Factions.add("garde", 25)
	wboss_info = ""
	if b == wboss:
		wboss = null
	if not Net.client():
		Net.announce_wboss("", "")


# ------------------------------------------------------------------ tavern games against players
## {peer, g, stake, seed, idx, mine, theirs, state}
var pvp := {}
var pvp_invite_in := {}


func pvp_invite(pid: int, g: String, stake: int) -> void:
	if int(Game.inv["gold"]) < stake:
		Game.toast.emit("Du hast nicht genug Gold für diesen Einsatz.", Color("ffb080"))
		return
	pvp = {"peer": pid, "g": g, "stake": stake, "seed": randi(), "idx": 0, "mine": {}, "theirs": {}, "state": "wait"}
	Net.send_game(pid, {"t": "invite", "g": g, "stake": stake, "seed": pvp["seed"]})
	hud.menu_msg = "Herausforderung gesendet. Warte auf %s …" % Net.peer_name(pid)


func pvp_answer(accept: bool) -> void:
	if pvp_invite_in.is_empty():
		return
	var inv := pvp_invite_in
	pvp_invite_in = {}
	if not accept or int(Game.inv["gold"]) < int(inv["stake"]):
		Net.send_game(int(inv["peer"]), {"t": "decline"})
		if accept:
			hud.menu_msg = "Du hast nicht genug Gold für den Einsatz."
		return
	pvp = {"peer": int(inv["peer"]), "g": inv["g"], "stake": int(inv["stake"]), "seed": int(inv["seed"]), "idx": 1, "mine": {}, "theirs": {}, "state": "play"}
	Net.send_game(pvp["peer"], {"t": "accept"})
	_pvp_begin()


func _pvp_begin() -> void:
	if pvp["g"] == "dice":
		var d := Tavern.roll()
		pvp["mine"][0] = d
		Net.send_game(pvp["peer"], {"t": "move", "r": 0, "v": d})
		_pvp_check()


func pvp_hand() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pvp["seed"])
	var dk := Tavern.deck(rng)
	return dk.slice(int(pvp["idx"]) * 5, int(pvp["idx"]) * 5 + 5)


func pvp_play_card(i: int) -> void:
	var r: int = pvp["mine"].size()
	if r >= 3 or pvp["mine"].size() > pvp["theirs"].size():
		return
	var used: Array = pvp["mine"].values()
	var hand := pvp_hand()
	var c: Array = hand[i]
	if used.has(c):
		return
	pvp["mine"][r] = c
	Net.send_game(pvp["peer"], {"t": "move", "r": r, "v": c})
	_pvp_check()


func on_game_msg(pid: int, msg: Dictionary) -> void:
	match str(msg.get("t", "")):
		"duel":
			duel_in = pid
			Game.toast.emit("%s fordert dich zum Duell! Menü → Spieler." % Net.peer_name(pid), Color("ffb080"))
		"duel_no":
			duel = {}
			hud.menu_msg = "%s lehnt das Duell ab." % Net.peer_name(pid)
		"duel_ok":
			_duel_start(pid)
		"dhit":
			_duel_hit(pid, float(msg["d"]))
		"dend":
			if duel_with(pid):
				duel = {}
				Chronik.count("duels")
				Game.play_sfx("victory", 0.0)
				hud.banner("Duell gewonnen!")
		"trade", "trade_no", "trade_ok", "trade_give", "trade_pay":
			on_trade_msg(pid, msg)
		"save_part":
			_on_save_part(pid, msg)
		"invite":
			pvp_invite_in = {"peer": pid, "g": msg["g"], "stake": int(msg["stake"]), "seed": int(msg["seed"])}
			Game.toast.emit("%s fordert dich zu %s heraus (Einsatz %d Gold). Menü → Taverne." % [Net.peer_name(pid), "Knochenwürfeln" if msg["g"] == "dice" else "Runenkarten", int(msg["stake"])], Color("ffe080"))
		"decline":
			pvp = {}
			hud.menu_msg = "%s hat abgelehnt." % Net.peer_name(pid)
		"accept":
			if pvp.is_empty() or int(pvp["peer"]) != pid:
				return
			pvp["state"] = "play"
			_pvp_begin()
		"move":
			if pvp.is_empty() or int(pvp["peer"]) != pid:
				return
			pvp["theirs"][int(msg["r"])] = msg["v"]
			_pvp_check()
	if hud.menu and hud.menu_tab == "tavern":
		hud._build_menu()


func _pvp_check() -> void:
	var res := 0
	if pvp["g"] == "dice":
		if not (pvp["mine"].has(0) and pvp["theirs"].has(0)):
			return
		res = Tavern.compare(Tavern.score(pvp["mine"][0]), Tavern.score(pvp["theirs"][0]))
	else:
		if pvp["mine"].size() < 3 or pvp["theirs"].size() < 3:
			return
		var w := 0
		for r in 3:
			w += Tavern.card_vs(pvp["mine"][r], pvp["theirs"][r])
		res = signi(w)
	if pvp["state"] == "done":
		return
	pvp["state"] = "done"
	pvp["result"] = res
	pvp["roll_t"] = TavernView.now()
	Game.play_sfx("dice" if pvp["g"] == "dice" else "card", 0.05)
	var st: int = pvp["stake"]
	if res > 0:
		Game.inv["gold"] += st
		Chronik.count("tavern_wins")
		Game.play_sfx("victory", 0.0)
	elif res < 0:
		Game.inv["gold"] = maxi(0, int(Game.inv["gold"]) - st)


# ------------------------------------------------------------------ own house
var _home_door := Vector2i(-2, -2)


func home_door() -> Vector2i:
	if _home_door.x > -2:
		return _home_door
	if map_name != "world":
		return Vector2i(-1, -1)
	var st := Vector2i(int(wdata["towns"][0]["stone"][0]), int(wdata["towns"][0]["stone"][1]))
	for town in wdata["towns"]:
		if town["name"] == "Hollerbrunn":
			st = Vector2i(int(town["stone"][0]), int(town["stone"][1]))
	var best := Vector2i(-1, -1)
	var bd := 9999.0
	for y in range(st.y - 25, st.y + 26):
		for x in range(st.x - 25, st.x + 26):
			if world.get_c(x, y) == "D":
				var dd := Vector2(x - st.x, y - st.y).length()
				# not the closest one (that is usually the elder's), the second ring
				if dd > 6.0 and dd < bd:
					bd = dd
					best = Vector2i(x, y)
	_home_door = best
	return best


## For a tile of a house's front wall (H/I/D), the door of that house; (-1, -1) otherwise.
func house_door_of(t: Vector2i) -> Vector2i:
	if map_name != "world" or not world.get_c(t.x, t.y) in ["H", "I", "D"]:
		return Vector2i(-1, -1)
	# only the bottom wall row (the one with the door) counts
	if world.get_c(t.x, t.y + 1) in ["H", "I", "D"]:
		return Vector2i(-1, -1)
	for dir in [0, -1, 1]:
		var x := t.x
		for i in 8:
			var c := world.get_c(x, t.y)
			if c == "D":
				return Vector2i(x, t.y)
			if not c in ["H", "I"] or dir == 0:
				break
			x += dir
	return Vector2i(-1, -1)


func home_interact(t: Vector2i, buy_ok := true) -> void:
	if not Home.owned():
		if not buy_ok and Game.flags.get("home_offer", false):
			Game.toast.emit("Zu verkaufen: %d Gold. Drück Aktion an der Tür, um das Haus zu kaufen." % Home.PRICE, Color("ffe080"))
			return
		if not Game.flags.get("home_offer", false):
			Game.flags["home_offer"] = true
			hud.show_dialog("Ein leerstehendes Haus", ["An der Tür hängt ein Schild: „Zu verkaufen. %d Gold. Anfragen bei Ältester Bertolt.“" % Home.PRICE,
				"Ein eigenes Heim mit Vorratstruhen, Platz für Trophäen deiner Siege und einem Kräutergarten.",
				"Drück erneut Aktion an der Tür, um das Haus zu kaufen."])
			return
		if int(Game.inv["gold"]) < Home.PRICE:
			Game.toast.emit("Das Haus kostet %d Gold. Du hast %d." % [Home.PRICE, int(Game.inv["gold"])], Color("ffb080"))
			return
		Game.inv["gold"] -= Home.PRICE
		Game.flags["home_owned"] = true
		Chronik.count("home")
		Game.play_sfx("victory", 0.0)
		Game.toast.emit("Das Haus gehört jetzt dir!", Color("ffe080"))
	Game.flags["return_x"] = t.x
	Game.flags["return_y"] = t.y + 1
	Game.play_sfx("door")
	load_map(Farm.NAME, "stairs")
	Farm.data()
	if not Game.flags.get("farm_seen", false):
		Game.flags["farm_seen"] = true
		hud.show_dialog("Dein Hof", ["Hinter dem Haus wartet dein eigener Hof! Bäuerin Greta hilft dir beim Anfang.",
			"Das erste Feld gehört dir schon. Stell dich davor und drück Aktion: einmal zum Umgraben, einmal zum Säen und dann jeden Tag zum Gießen.",
			"Jede Pflanze wächst nur in ihrer Jahreszeit. Bei Greta kaufst du Saatgut, weitere Felder, Stall, Hühnerstall, Gewächshaus und Tiere."])


func _trophy_interact(t: Vector2i) -> void:
	var i := Home.TROPHY_TILES.find(t)
	if i < 0:
		return
	var tr: Array = Home.TROPHIES[i]
	if Game.flags.get(tr[0], false):
		Game.toast.emit("%s (+2 Leben). Trophäen: %d/%d" % [tr[1], Home.trophy_count(), Home.TROPHIES.size()], tr[2])
	else:
		Game.toast.emit("Ein leerer Sockel. Besiege einen großen Gegner, um ihn zu füllen.", Color(0.8, 0.8, 0.8))


func _garden_interact(t: Vector2i) -> void:
	var i := Home.BED_TILES.find(t)
	if i < 0:
		return
	var key := "garden_%d" % i
	var g := Home.growth(i)
	if g < 0.0:
		for seed in ["kraeuter", "pilze"]:
			if int(Game.inv.get(seed, 0)) > 0:
				Game.inv[seed] = int(Game.inv[seed]) - 1
				Game.flags[key] = {"seed": seed, "t": Time.get_unix_time_from_system()}
				Game.play_sfx("pickup", 0.0)
				Game.toast.emit("Du pflanzt %s. Erntereif in etwa %d Minuten." % [Items.item_name(seed), roundi(Home.GROW_SECS / 60.0 * (0.5 if Shrines.is_on("gaia") else 1.0))], Color("a0ffa0"))
				view.refresh_home()
				Game.save_game()
				return
		Game.toast.emit("Du brauchst Kräuter oder Moorpilze zum Pflanzen.", Color(0.9, 0.8, 0.7))
		return
	if g < 1.0:
		Game.toast.emit("Wächst noch … %d %%" % roundi(g * 100.0), Color("c0f0c0"))
		return
	var sd: Array = Home.SEEDS[str(Home.bed(i)["seed"])]
	var n := randi_range(int(sd[1]), int(sd[2])) * (2 if Shrines.is_on("gaia") else 1)
	Game.add_item(str(sd[0]), n)
	Game.flags.erase(key)
	Chronik.count("harvests")
	Game.use_skill("kochen")
	Game.play_sfx("pickup", 0.0)
	Game.toast.emit("Ernte: %d× %s" % [n, Items.item_name(str(sd[0]))], Color("a0ffa0"))
	view.refresh_home()
	Game.save_game()


# ------------------------------------------------------------------ seafaring
var boat_pos := Vector2.ZERO
var _dock_tile := Vector2i(-1, -1)


func sandhafen_stone() -> Vector2i:
	for town in wdata["towns"]:
		if town["name"] == "Sandhafen":
			return Vector2i(int(town["stone"][0]), int(town["stone"][1]))
	return Vector2i(-1, -1)


## Land tile at the shore next to Sandhafen where the harbor master waits.
func sea_dock_tile() -> Vector2i:
	if _dock_tile.x >= 0:
		return _dock_tile
	var st := sandhafen_stone()
	if map_name != "world" or st.x < 0:
		return Vector2i(-1, -1)
	var best := Vector2i(-1, -1)
	var bd := 9999.0
	for y in range(st.y - 30, st.y + 31):
		for x in range(st.x - 30, st.x + 31):
			if world.code(x, y) != 126:
				continue
			var land := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var c2 := world.get_c(x + d.x, y + d.y)
				if not world.is_solid(x + d.x, y + d.y) and c2 != "~":
					land = true
			if not land:
				continue
			var dd := Vector2(x - st.x, y - st.y).length()
			if dd < bd:
				bd = dd
				best = Vector2i(x, y)
	if best.x < 0:
		_dock_tile = _walkable_near(st + Vector2i(5, 3), world.region_at(st.x, st.y), 2)
		return _dock_tile
	for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		var t: Vector2i = best + d
		if not world.is_solid(t.x, t.y) and world.get_c(t.x, t.y) != "~":
			_dock_tile = t
			return t
	_dock_tile = best
	return best


func sea_dock_open() -> bool:
	var st := sandhafen_stone()
	return st.x >= 0 and world.region_at(st.x, st.y) < regions_open()


func sea_level() -> int:
	return region_level(maxi(0, regions_open() - 1)) + 2


func dock_interact() -> void:
	if Sea.has_boat():
		enter_sea()
		return
	if not Game.flags.get("boat_offer", false):
		Game.flags["boat_offer"] = true
		hud.show_dialog("Hafenmeisterin Jorna", ["Willkommen am Hafen von Sandhafen! Draußen liegt das Splittermeer: Inseln, Schätze – und Piraten.",
			"Kapitän Drakkon Salzherz und seine Bande plündern jedes Schiff. Und tief im Meer schläft etwas Uraltes.",
			"Ein eigenes Segelboot kostet %d Gold. Drück erneut Aktion hier am Steg, um es zu kaufen." % Sea.BOAT_PRICE])
		return
	if int(Game.inv["gold"]) < Sea.BOAT_PRICE:
		Game.toast.emit("Ein Segelboot kostet %d Gold. Du hast %d." % [Sea.BOAT_PRICE, int(Game.inv["gold"])], Color("ffb080"))
		return
	Game.inv["gold"] -= Sea.BOAT_PRICE
	Game.add_item("boot", 1)
	Game.play_sfx("victory", 0.0)
	hud.show_dialog("Hafenmeisterin Jorna", ["Sie gehört dir! Pass gut auf sie auf.",
		"Am Steg steigst du mit Aktion ein. Auf dem Wasser fährst du schneller. An einer Küste steigst du mit Aktion wieder aus.",
		"Drück noch einmal Aktion am Steg, um in See zu stechen."])
	Game.save_game()


func enter_sea() -> void:
	if Net.client():
		Game.toast.emit("Im Koop sticht der Gastgeber mit der Gruppe in See.", Color("c0d0ff"))
		return
	if player.mounted:
		player.set_mounted(false)
	var dt := sea_dock_tile()
	Game.flags["return_x"] = dt.x
	Game.flags["return_y"] = dt.y
	Game.play_sfx("door")
	load_map(Sea.NAME, "stairs")
	if not Game.flags.get("sea_seen", false):
		Game.flags["sea_seen"] = true
		hud.show_dialog("Das Splittermeer", ["Salzwind, Möwen, endloses Blau. Am Ende des Stegs wartet dein Boot.",
			"Geh über den Steg und drück Aktion am Boot, um einzusteigen. Mit Aktion an einer Küste gehst du an Land.",
			"Im Nordosten liegt die Salzherz-Feste der Piraten. Ihr Kapitän soll eine Karte zu einem Ungeheuer besitzen."])


func _spawn_sea() -> void:
	for st in Sea.SHIPS:
		var e := spawn_enemy("schiff", Vector2((st.x + 0.5) * T, (st.y + 0.5) * T), map_level)
		e.naval = true
	if not Sea.captain_down():
		var t: Vector2i = Sea.CAPTAIN_TILE
		var c := spawn_enemy("pirate", Vector2((t.x + 0.5) * T, (t.y + 0.5) * T), map_level + 2)
		c.make_elite()
		c.max_hp *= 5.0
		c.hp = c.max_hp
		c.display_name = Sea.CAPTAIN
		c.set_meta("sea_captain", true)
	elif not Sea.boss_down():
		_spawn_sea_boss()


func _spawn_sea_boss() -> void:
	var b := Boss.new()
	b.main = self
	b.position = Vector2((Sea.LAIR.x + 0.5) * T, (Sea.LAIR.y + 0.5) * T)
	b.set_variant("see")
	b.apply_level(map_level + 2)
	entities.add_child(b)
	boss = b


func _sea_captain_down() -> void:
	Game.flags["sea_captain"] = true
	Game.add_item("seekarte", 1)
	Chronik.count("pirates_boss")
	Factions.add("liga", 60)
	Game.play_sfx("victory", 0.0)
	hud.show_dialog(Sea.CAPTAIN, ["„Arrgh... Die Karte... nimm sie... aber SIE wird dich holen...“",
		"Du findest Salzherz' Seekarte. Ein Strudel im Südosten ist rot umkreist: „Hier schläft die Tiefenmutter.“",
		"Die Händlerliga wird von deinem Sieg hören. Segle zum Strudel, wenn du bereit bist."])
	if not Net.client():
		_spawn_sea_boss()
	Game.save_game()


func sea_boss_down() -> void:
	Game.flags["boss_see_dead"] = true
	Chronik.count("seaboss")
	Factions.add("liga", 100)
	Game.add_item("perle", 5)
	hud.show_dialog("Die Tiefenmutter", ["Nhyra sinkt mit einem letzten Schrei in die Tiefe. Das Meer wird still und klar.",
		"Die Händlerliga kann wieder frei segeln. Die Piraten verlieren ihre Furcht – und ihre Beute.",
		"Das Splittermeer bleibt offen für dich: Schiffe, Inseln und Schätze erneuern sich bei jedem Besuch."])
	Game.save_game()


## Board, land or leave. Returns true if the action was used.
func sea_interact() -> bool:
	var pt := world.tile_at(player.position)
	if player.sailing:
		for dist in [14.0, 22.0, 30.0, 9.0]:
			var lp: Vector2 = player.position + player.facing * dist
			var lt := world.tile_at(lp)
			var lc := world.get_c(lt.x, lt.y)
			if lc != "~" and not world.is_solid(lt.x, lt.y) and not world.blocked(lp, player.radius):
				boat_pos = player.position
				player.set_sailing(false)
				player.position = lp
				Game.toast.emit("Du gehst an Land. Dein Boot wartet hier.", Color("c0e0ff"))
				return true
		# try every direction
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP * 2.0, Vector2.DOWN * 2.0, Vector2.LEFT * 2.0, Vector2.RIGHT * 2.0]:
			var lp2: Vector2 = player.position + d * 16.0
			var lt2 := world.tile_at(lp2)
			if world.get_c(lt2.x, lt2.y) != "~" and not world.blocked(lp2, player.radius):
				boat_pos = player.position
				player.set_sailing(false)
				player.position = lp2
				Game.toast.emit("Du gehst an Land. Dein Boot wartet hier.", Color("c0e0ff"))
				return true
		Game.toast.emit("Hier ist keine Küste zum Anlegen.", Color(0.9, 0.8, 0.7))
		return true
	if player.position.distance_to(boat_pos) < 2.4 * T:
		player.set_sailing(true)
		player.position = boat_pos
		Chronik.count("voyages")
		Game.toast.emit("Leinen los! Aktion an einer Küste: an Land gehen.", Color("c0e0ff"))
		return true
	if Vector2(pt).distance_to(Vector2(Sea.HARBOR)) < 2.6:
		Game.play_sfx("door")
		load_map("world", "return")
		return true
	return false


# ------------------------------------------------------------------ chapter VII: the abyss
func abyss_portal_tile() -> Vector2i:
	var rp: Array = regions[regions.size() - 1]["rift"]
	return Vector2i(int(rp[0]), int(rp[1]))


func enter_abyss() -> void:
	if Net.client():
		Game.toast.emit("Im Koop führt der Gastgeber die Gruppe in die Abgrundtiefe.", Color("c0d0ff"))
		return
	if player.mounted:
		player.set_mounted(false)
	var tp := abyss_portal_tile()
	Game.flags["return_x"] = tp.x
	Game.flags["return_y"] = tp.y + 2
	Game.play_sfx("door")
	load_map(Abyss.NAME, "stairs")
	if not Game.flags.get("abgrund_seen", false):
		Game.flags["abgrund_seen"] = true
		hud.banner(Abyss.CHAPTER["title"])
		hud.show_dialog(Abyss.CHAPTER["title"], Abyss.CHAPTER["lines"])
	elif Abyss.done():
		Game.toast.emit("Die Kultisten sind zurückgekehrt. Xal'Vereth schweigt – bis zum Weltenherz-Modus.", Color("ff8080"))


func _spawn_abyss_lieutenants() -> void:
	for i in Abyss.LIEUTENANTS.size():
		if Game.flags.get("abgrund_lt%d" % i, false):
			continue
		var ld: Array = Abyss.LIEUTENANTS[i]
		var t: Vector2i = ld[2]
		var e := spawn_enemy(str(ld[1]), Vector2((t.x + 0.5) * T, (t.y + 0.5) * T), map_level + 2, "kult")
		e.make_elite()
		e.max_hp *= 5.0
		e.hp = e.max_hp
		e.display_name = str(ld[0])
		e.set_meta("abgrund_lt", i)


func _abyss_seal_broken(i: int) -> void:
	Game.flags["abgrund_lt%d" % i] = true
	var n := Abyss.seals()
	Game.play_sfx("roar", 0.0)
	shake(4.0)
	Game.toast.emit("%s ist gefallen. Ein Siegel bricht! (%d/3)" % [str(Abyss.LIEUTENANTS[i][0]).split(",")[0], n], Color("ff9090"))
	if n >= 3:
		Game.flags["door_open_" + Abyss.NAME] = true
		for y in world.h:
			for x in world.w:
				if world.get_c(x, y) == "L":
					world.set_c(x, y, "_")
					fx.burst(Vector2((x + 0.5) * T, (y + 0.5) * T), Color("ff4060"), 14)
		Game.play_sfx("door", 0.0)
		hud.banner("Das Tor zur Kammer ist offen")
	Game.save_game()


func abyss_boss_down() -> void:
	Game.flags["boss7_dead"] = true
	Chronik.count("abyss")
	Factions.add("garde", 80)
	Factions.add("zirkel", 80)
	Factions.add("waldhueter", 60)
	Factions.add("liga", 60)
	Game.play_sfx("victory", 0.0)
	hud.banner("Kapitel VII abgeschlossen")
	hud.show_dialog("Der Abgrund schweigt", Abyss.EPILOGUE)
	Game.save_game()


func tower_portal_tile() -> Vector2i:
	var rp: Array = regions[0]["rift"]
	return Vector2i(int(rp[0]), int(rp[1]))


func tower_open() -> bool:
	return Game.flags.get("rift_0", false) or Game.ng() > 0


func enter_tower() -> void:
	if Net.client():
		Game.toast.emit("Im Koop öffnet der Gastgeber den Endlosen Riss.", Color("c0d0ff"))
		return
	if player.mounted:
		player.set_mounted(false)
	for k in Game.flags.keys():
		if str(k).begins_with("chest_riss-"):
			Game.flags.erase(k)
	var sd := randi() % 900000 + 1000
	Game.flags["tower"] = {"seed": sd, "floor": 1}
	var tp := tower_portal_tile()
	Game.flags["return_x"] = tp.x
	Game.flags["return_y"] = tp.y + 2
	Game.play_sfx("door")
	load_map(RiftTower.map_name(1, sd), "stairs")
	hud.show_dialog("Der Endlose Riss", ["Du trittst durch das flackernde Tor. Unter dir öffnet sich eine Tiefe ohne Boden.",
		"Jede Ebene ist anders und gefährlicher als die letzte. Das violette Tor führt tiefer, die Treppe zurück nach oben.",
		"Alle 5 Ebenen wartet ein Rissfürst. Wie tief kommst du?"])


func tower_floor() -> int:
	if not map_name.begins_with("riss-"):
		return 0
	return RiftTower.parse(map_name)[0]


func tower_descend() -> void:
	var tp := RiftTower.parse(map_name)
	var f: int = tp[0]
	if RiftTower.is_boss_floor(f) and boss != null and is_instance_valid(boss):
		Game.toast.emit("Das Tor ist versiegelt, solange der Rissfürst lebt.", Color("ffb080"))
		return
	var lvl := tower_level(f)
	Game.inv["gold"] = int(Game.inv["gold"]) + 15 * lvl
	Game.add_item("essenz", 1 + f / 4)
	Game.toast.emit("Ebene %d geschafft! +%d Gold" % [f, 15 * lvl], Color("ffd860"))
	Game.flags["tower"] = {"seed": tp[1], "floor": f + 1}
	_tower_record(f, false)
	Game.play_sfx("door")
	load_map(RiftTower.map_name(f + 1, tp[1]), "stairs")
	hud.banner("Endloser Riss · Ebene %d" % (f + 1))


func tower_boss_down(f: int) -> void:
	Game.toast.emit("Der Rissfürst der Ebene %d ist gefallen! Das Tor in die Tiefe öffnet sich." % f, Color("ffe080"))
	Game.play_music("victory")


## A run ends (way back up or death). Writes the leaderboard.
func tower_end(left: bool) -> void:
	var f := tower_floor()
	if f <= 0:
		return
	_tower_record(f, true)
	Game.flags.erase("tower")
	if left:
		Game.toast.emit("Du verlässt den Endlosen Riss. Erreicht: Ebene %d." % f, Color("c0d0ff"))


func _tower_record(f: int, finished: bool) -> void:
	if f > int(Game.flags.get("tower_best", 0)):
		Game.flags["tower_best"] = f
		Chronik.check()
	if not finished:
		return
	var party: Array = []
	for pid in Net.peers:
		party.append(str(Net.peers[pid].get("name", "?")))
	var d := Time.get_date_dict_from_system()
	var entry := {"n": Net.my_name, "f": f, "c": Game.ng(), "p": ", ".join(party), "d": "%02d.%02d.%d" % [d["day"], d["month"], d["year"]]}
	board_merge([entry])
	Net.share_board()


## Top 10 runs, merged from everybody you played co-op with.
func board() -> Array:
	return Game.flags.get("riss_board", [])


func board_merge(entries: Array) -> void:
	var all: Array = board().duplicate()
	for e in entries:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var dup := false
		for o in all:
			if str(o["n"]) == str(e["n"]) and int(o["f"]) == int(e["f"]) and str(o["d"]) == str(e["d"]) and int(o.get("c", 0)) == int(e.get("c", 0)):
				dup = true
				break
		if not dup:
			all.append(e)
	all.sort_custom(func(a, b): return int(a["f"]) + 1000 * int(a.get("c", 0)) > int(b["f"]) + 1000 * int(b.get("c", 0)))
	Game.flags["riss_board"] = all.slice(0, 10)


func player_died() -> void:
	if not trial.is_empty():
		_trial_fail("Du bist gefallen.")
	if map_name.begins_with("riss-"):
		tower_end(false)
		Game.toast.emit("Der Riss spuckt dich aus.", Color("ffb080"))
	Game.hp = Game.max_hp()
	Game.mana = Game.max_mana()
	if Net.client():
		Net.follow_host_after_death()
		hud.show_dialog("", ["Alles wird schwarz...", "Deine Gefährten ziehen dich aus dem Kampf. Du erwachst bei der Gruppe."])
		return
	var lost := int(Game.inv["gold"] / 2)
	Game.inv["gold"] -= lost
	load_map("world", "start")
	hud.show_dialog("", ["Alles wird schwarz...",
		"Du erwachst in Hollerbrunn. Deine Fähigkeiten hast du behalten%s." % (", aber %d Gold verloren" % lost if lost > 0 else "")])


# ------------------------------------------------------------------ v2.2 farm
func _farm_spawn() -> void:
	var g := Npc.new()
	g.main = self
	g.setup_special("greta", "Bäuerin Greta")
	g.position = Vector2((Farm.GRETA.x + 0.5) * T, (Farm.GRETA.y + 0.5) * T)
	entities.add_child(g)
	npcs.append(g)
	var arr: Array = Farm.data()["animals"]
	for i in arr.size():
		var k := str(arr[i]["k"])
		var a := FarmAnimal.new()
		a.main = self
		a.setup(k, i, Farm.BUILDINGS[Farm.ANIMALS[k][3]]["pen"])
		entities.add_child(a)


func refresh_farm_animals() -> void:
	for c in entities.get_children():
		if c is FarmAnimal:
			c.queue_free()
	var arr: Array = Farm.data()["animals"]
	for i in arr.size():
		var k := str(arr[i]["k"])
		var a := FarmAnimal.new()
		a.main = self
		a.setup(k, i, Farm.BUILDINGS[Farm.ANIMALS[k][3]]["pen"])
		entities.add_child(a)


func _farm_interact(front: Vector2) -> bool:
	for e in entities.get_children():
		if e is FarmAnimal and (e.near(front) or e.near(player.position)):
			var info: Dictionary = e.info()
			if not info.is_empty():
				Game.toast.emit(Farm.animal_action(info), Color("f0e0b0"))
				e.flash = 0.15
				return true
	for p in [front, player.position + player.facing * 6.0]:
		if Farm.interact(self, world.tile_at(p)):
			return true
	return false


# ------------------------------------------------------------------ v2.2 carpenter
var _carp_pos := Vector2.ZERO


func carpenter_pos() -> Vector2:
	if _carp_pos != Vector2.ZERO or map_name != "world":
		return _carp_pos
	for town in wdata["towns"]:
		if town["name"] == "Hollerbrunn":
			var st := Vector2i(int(town["stone"][0]), int(town["stone"][1]))
			# open square in the south-east of the village, inside the palisade
			var t := st + Vector2i(7, 10)
			if _solid_tile(t):
				t = _walkable_near(t, world.region_at(st.x, st.y), 0)
			_carp_pos = Vector2((t.x + 0.5) * T, (t.y + 0.5) * T)
	return _carp_pos


func _spawn_carpenter() -> void:
	var npc := Npc.new()
	npc.main = self
	npc.setup_special("zimmermann", "Zimmermann Anselm")
	npc.position = carpenter_pos()
	entities.add_child(npc)
	npcs.append(npc)


func _on_update_state() -> void:
	if Updater.state == "available" and not _update_told:
		_update_told = true
		Game.toast.emit("Update: Valdrith %s ist da! Installieren unter Optionen › Spiel." % str(Updater.info.get("name", "")), Color("ffe080"))
	if hud.menu != null and hud.menu_tab == "options":
		hud._build_menu()


var _update_told := false
