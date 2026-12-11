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
	hud.show_title()
	Game.play_music("title")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test=") and ResourceLoader.exists("res://tests/%s.gd" % a.substr(7)):
			add_child(load("res://tests/%s.gd" % a.substr(7)).new())
	if OS.get_cmdline_user_args().has("--autotest") and ResourceLoader.exists("res://tests/autotest.gd"):
		var at: Node = load("res://tests/autotest.gd").new()
		add_child(at)


# ------------------------------------------------------------------ maps
const THEME_TINT := {
	"crypt": Color(0.82, 0.78, 0.92), "cave": Color(0.85, 0.8, 0.72), "bog": Color(0.72, 0.9, 0.78),
	"ice": Color(0.75, 0.88, 1.0), "sand": Color(1.0, 0.88, 0.7),
}
const NPC_IDS := {"1": "smith", "2": "mage", "3": "elder", "4": "hermit", "5": "merchant",
	"6": "hild", "7": "omarin", "8": "elva", "9": "reinhold"}

var wdata: Dictionary = {}
var world_bytes := PackedByteArray()
var map_level := 1
var map_theme := ""
var dungeon_enemies: Array = []
var spawn_t := 0.0
var discover_t := 0.0


func _load_world_data() -> void:
	if not wdata.is_empty():
		return
	var f := FileAccess.open("res://data/world.json", FileAccess.READ)
	wdata = JSON.parse_string(f.get_as_text())
	world_bytes = FileAccess.get_file_as_bytes("res://data/world.bin")


func is_outdoor() -> bool:
	return map_name == "world"


func map_title(n: String) -> String:
	match n:
		"world":
			return "Valdrith"
		"dungeon":
			return "Gruft von Morvenhall"
		"temple":
			return "Versunkener Tempel"
	return wdata["dungeons"][n]["name"]


## spawn: "start" (Hollerbrunn), "return" (back to the last entrance), "stairs" (dungeon entry),
## or "town:<name>" (Wegstein travel).
func load_map(n: String, spawn: String) -> void:
	_load_world_data()
	for c in entities.get_children():
		c.queue_free()
		entities.remove_child(c)
	npcs.clear()
	boss = null
	fx.clear()
	tile_hits.clear()
	map_name = n
	map_level = 1
	map_theme = ""
	dungeon_enemies = []
	var markers: Array = []
	if n == "world":
		world.load_bytes(int(wdata["w"]), int(wdata["h"]), world_bytes, ".")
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
				map_level = 3
			_:
				var dd: Dictionary = wdata["dungeons"][n]
				text = dd["text"]
				map_theme = dd["theme"]
				map_level = int(dd["level"])
				dungeon_enemies = dd["enemies"]
		markers = world.load_text(text, "_")
		base_tint = THEME_TINT.get(map_theme, Color.WHITE)
		Game.play_music("music_dungeon")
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
	_update_light(0.0)
	player = Player.new()
	player.main = self
	var start := Vector2.ZERO
	for m in markers:
		var pos := Vector2(m["x"] * T + T / 2.0, m["y"] * T + T / 2.0)
		var mc: String = m["c"]
		match mc:
			"@":
				start = pos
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
	else:
		var found := _find_tile("U")
		if found.x >= 0:
			start = Vector2((found.x + 0.5) * T + (8 if world.get_c(found.x + 1, found.y) == "U" else 0), (found.y - 0.7) * T)
		player.facing = Vector2.UP
	player.position = start
	entities.add_child(player)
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
	Game.save_game()


signal map_loaded


func _spawn_boss(n: String, pos: Vector2) -> void:
	var variant := ""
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
	entities.add_child(boss)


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
	return best if bd < 40 else "Wildnis von Valdrith"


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
	var s := Vector2(wdata["start"][0], wdata["start"][1])
	return clampi(1 + int(Vector2(t).distance_to(s) / 55.0), 1, 6)


func _spawner(delta: float) -> void:
	spawn_t -= delta
	if spawn_t > 0.0:
		return
	spawn_t = 0.6
	var enemies := get_enemies()
	for e in enemies:
		if e.position.distance_to(player.position) > 520.0 and e is Enemy:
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
		var kind := "slime"
		var variant := ""
		var r := randf()
		match c:
			"n":
				kind = "wolf" if r < 0.6 else "skeleton"
				variant = "frost"
			"S":
				kind = "skeleton" if r < 0.5 else ("slime" if r < 0.85 else "bat")
				variant = "sand" if kind != "bat" else ""
			",", "j", "m", "%":
				kind = "toad" if r < 0.5 else ("wisp" if r < 0.8 else "slime")
			_:
				kind = "slime" if r < 0.4 else ("wolf" if r < 0.8 else "bat")
		if night and randf() < 0.35:
			kind = "skeleton"
		var lvl := world_level(t)
		var e := spawn_enemy(kind, p, lvl, variant)
		if randf() < 0.03 * lvl:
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
			var cx := clampi(t.x / 8 + dx, 0, 63)
			var cy := clampi(t.y / 8 + dy, 0, 63)
			Game.explored[cy * 64 + cx] = 1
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
	var ex := Game.explored
	for cy in 64:
		for cx in 64:
			if ex[cy * 64 + cx] == 0:
				img.fill_rect(Rect2i(cx * 8, cy * 8, 8, 8), Color("0a0a12"))
	for key in wdata["entrances"]:
		var parts := str(key).split(",")
		if Game.flags.get("found_" + key, false):
			img.fill_rect(Rect2i(int(parts[0]) - 2, int(parts[1]) - 2, 5, 5), Color("ff8a30"))
	for town in wdata["towns"]:
		if Game.flags.get("town_" + str(town["name"]), false) or town["name"] == "Hollerbrunn":
			img.fill_rect(Rect2i(int(town["x"]), int(town["y"]), int(town["w"]), int(town["h"])), Color("60b0ff"))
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


func spawn_enemy(kind: String, pos: Vector2, level := 1, variant := "") -> Enemy:
	var e := Enemy.new()
	e.main = self
	e.setup(kind, level, variant)
	e.position = pos
	entities.add_child(e)
	return e


func spawn_projectile(kind: String, pos: Vector2, vel: Vector2, dmg: float, team: String, skill: String) -> void:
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
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		k.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		k.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		k.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		k.y += 1
	if k != Vector2.ZERO:
		v = k.normalized()
	return v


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
	if map_name == "world" and player:
		_spawner(delta)
		_discover(delta)


func _check_tile_under_player() -> void:
	var t := world.tile_at(player.position)
	var c := world.get_c(t.x, t.y)
	if c == "h" or c == "m":
		world.set_c(t.x, t.y, "." if map_name == "world" and c == "h" else ("," if c == "m" else world.base))
		Game.add_item("kraeuter" if c == "h" else "pilze", 1)
		Game.play_sfx("pickup")
	var trig := false
	if map_name == "world":
		# entrances are solid-looking cave tiles; trigger when touching from below
		var front := world.tile_at(player.position + Vector2(0, -12))
		var key := "%d,%d" % [front.x, front.y]
		if wdata["entrances"].has(key):
			trig = true
			if not on_trigger:
				on_trigger = true
				Game.flags["return_x"] = front.x
				Game.flags["return_y"] = front.y + 1
				Game.play_sfx("door")
				load_map(wdata["entrances"][key]["map"], "stairs")
				return
	elif c == "U":
		trig = true
		if not on_trigger:
			on_trigger = true
			Game.play_sfx("door")
			load_map("world", "return")
			return
	if not trig:
		on_trigger = false


func _update_light(delta: float) -> void:
	var outdoor := is_outdoor()
	var night := 0.0
	if outdoor:
		day_time = fmod(day_time + delta / DAY_LENGTH, 1.0)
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
	player.attack()


func do_shoot() -> void:
	player.shoot()
	view.on_action("shoot")


func do_cast() -> void:
	player.cast()
	view.on_action("cast")


func do_potion() -> void:
	player.drink()
	view.on_action("drink")


func do_interact() -> void:
	var front := player.position + player.facing * 12.0
	for p in [front, player.position + player.facing * 17.0, player.position + player.facing * 6.0]:
		var t := world.tile_at(p)
		var c := world.get_c(t.x, t.y)
		match c:
			"W":
				hud.open_menu("craft")
				return
			"c", "K":
				world.set_c(t.x, t.y, "O")
				Game.flags["chest_%s_%d_%d" % [map_name, t.x, t.y]] = true
				Game.play_sfx("chest", 0.0)
				if c == "K":
					Game.add_item("schluessel", 1)
					Game.add_item("pfeile", 10)
				elif map_name.begins_with("dg_"):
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
			var n := 1 + (1 if randf() < Game.skills["holzfaellen"] / 60.0 else 0)
			Game.add_item("holz", n)
			Game.use_skill("holzfaellen")
		if tile_hits[key] >= 6:
			world.set_c(t.x, t.y, "X")
	else:
		fx.burst(center, Color("f0c040"), 6)
		if tile_hits[key] % 3 == 0:
			Game.add_item("erz", 1 + (1 if randf() < Game.skills["bergbau"] / 80.0 else 0))
			Game.use_skill("bergbau")
		if tile_hits[key] >= 9:
			world.set_c(t.x, t.y, "R")


# ------------------------------------------------------------------ events
func _on_skill_gained(s: String, amount: float, value: float) -> void:
	hud.add_toast("%s +%.1f  (%.1f)" % [Game.SKILL_NAMES[s], amount, value], Color("ffe080"))


func boss_intro(b: Entity) -> void:
	Game.play_sfx("roar", 0.0)
	Game.play_music("final" if b.variant == "schatten" else "boss")
	shake(4.0)
	var bv: String = b.variant
	if bv == "kaldor":
		hud.show_dialog("Kaldor", ["Kälte... Stille... und dann kommst DU.", "Der Splitter hält mein Eis am Leben. Du wirst hier erfrieren wie alle vor dir!"])
	elif bv == "zirra":
		hud.show_dialog("Zirra", ["Ich habe dich kommen sehen, Wanderer. Im Sand, in den Sternen.", "Und ich sah auch dein Ende. Hier. Heute."])
	elif bv == "schatten":
		hud.show_dialog("Der Schattenkönig", ["Vier Splitter... Du hast sie mir gebracht. Wie aufmerksam.", "Die Krone gehört dem, der sie zerbrochen hat. MIR!"])
	elif b is Witch:
		hud.show_dialog("Ulgra", ["Hihihi... Frisches Fleisch für meinen Sumpf!",
			"Morgrath war ein Narr. Mein Splitter bleibt hier unten, bei mir und meinen Irrlichtern!"])
	else:
		hud.show_dialog("Morgrath", ["Wer wagt es, meinen Schlaf zu stören?",
			"Der Splitter der Krone gehört MIR. Deine Knochen werden meine Gruft schmücken!"])


func boss_defeated() -> void:
	Game.play_music("victory")
	Game.toast.emit(boss.display_name.split(",")[0] + " ist besiegt!" if is_instance_valid(boss) else "Besiegt!", Color("ffe080"))
	Game.save_game()


func shard_collected() -> void:
	Game.play_sfx("victory", 0.0)
	Game.save_game()
	var ns := int(Game.inv["splitter"])
	if ns >= 5:
		hud.show_dialog("Kronensplitter", ["Der letzte Splitter! Die fünf Teile fügen sich zusammen, und die Krone von Valdrith erstrahlt in voller Pracht.",
			"DAS SPIEL IST GESCHAFFT! Bring die Krone zu Bertolt nach Hollerbrunn.",
			"Valdrith bleibt offen: Erkunde weiter, sammle seltene Ausrüstung und meistere alle Fähigkeiten."])
	elif ns >= 3:
		hud.show_dialog("Kronensplitter", ["Splitter Nummer %d! Er verschmilzt mit den anderen." % ns,
			"Noch %d Splitter fehlen. Schau auf die Karte, welche Dungeons du noch nicht kennst." % (5 - ns)])
	elif ns >= 2:
		hud.show_dialog("Kronensplitter", ["Der zweite Splitter! Als er den ersten berührt, verschmelzen beide mit einem hellen Klang.",
			"KAPITEL 2 ABGESCHLOSSEN! Bring Bertolt die Nachricht nach Hollerbrunn.",
			"Du kannst weiterspielen und deine Fähigkeiten verbessern."])
	else:
		hud.show_dialog("Kronensplitter", ["Du hältst den ersten Splitter der Krone von Valdrith in Händen. Er pulsiert in kaltem Licht.",
			"KAPITEL 1 ABGESCHLOSSEN! Kehre zum Ältesten Bertolt nach Hollerbrunn zurück.",
			"Du kannst weiterspielen und deine Fähigkeiten verbessern."])


func player_died() -> void:
	Game.hp = Game.max_hp()
	Game.mana = Game.max_mana()
	var lost := int(Game.inv["gold"] / 2)
	Game.inv["gold"] -= lost
	load_map("world", "start")
	hud.show_dialog("", ["Alles wird schwarz...",
		"Du erwachst in Hollerbrunn. Deine Fähigkeiten hast du behalten%s." % (", aber %d Gold verloren" % lost if lost > 0 else "")])
