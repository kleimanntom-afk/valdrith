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
	var layer := CanvasLayer.new()
	layer.layer = 10
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	hud = Hud.new()
	hud.main = self
	layer.add_child(hud)
	Game.skill_gained.connect(_on_skill_gained)
	load_map("overworld", "start")
	hud.show_title()
	if OS.get_cmdline_user_args().has("--autotest") and ResourceLoader.exists("res://tests/autotest.gd"):
		var at: Node = load("res://tests/autotest.gd").new()
		add_child(at)


# ------------------------------------------------------------------ maps
const MAPS := {
	"overworld": {"base": ".", "music": "music_overworld", "tint": Color(1, 1, 1), "title": "Hollerbrunn-Tal"},
	"dungeon": {"base": "_", "music": "music_dungeon", "tint": Color(0.82, 0.78, 0.92), "title": "Gruft von Morvenhall"},
	"moor": {"base": ",", "music": "music_overworld", "tint": Color(0.82, 0.92, 0.82), "title": "Nebelmoor"},
	"temple": {"base": "_", "music": "music_dungeon", "tint": Color(0.72, 0.9, 0.78), "title": "Versunkener Tempel"},
}
## trigger tile per map -> [target map, spawn id]
const EXITS := {
	"overworld": {"C": ["dungeon", "stairs"], "Z": ["moor", "north"]},
	"dungeon": {"U": ["overworld", "cave"]},
	"moor": {"Y": ["overworld", "south"], "Q": ["temple", "stairs"]},
	"temple": {"U": ["moor", "temple"]},
}
## spawn id -> [tile char to look for, tile offset]
const SPAWNS := {
	"cave": ["C", Vector2(0, 1)], "south": ["Z", Vector2(0.5, -1.2)], "stairs": ["U", Vector2(0.5, -1.2)],
	"north": ["Y", Vector2(0.5, 2)], "temple": ["Q", Vector2(0, 1.2)],
}


func _map_text(n: String) -> String:
	match n:
		"dungeon":
			return Maps.DUNGEON
		"moor":
			return Maps.MOOR
		"temple":
			return Maps.TEMPLE
	return Maps.OVERWORLD


func load_map(n: String, spawn: String) -> void:
	for c in entities.get_children():
		c.queue_free()
		entities.remove_child(c)
	npcs.clear()
	boss = null
	fx.clear()
	tile_hits.clear()
	map_name = n
	var info: Dictionary = MAPS[n]
	var markers: Array = world.load_text(_map_text(n), info["base"])
	base_tint = info["tint"]
	for l in lights.get_children():
		l.queue_free()
	for y in world.h:
		for x in world.w:
			if world.get_c(x, y) == "t":
				var tl := PointLight2D.new()
				tl.texture = Art.light_tex()
				tl.texture_scale = 1.8
				tl.color = Color(1.0, 0.6, 0.25)
				tl.energy = 1.1
				tl.position = Vector2(x * T + 8, y * T + 12)
				lights.add_child(tl)
	_update_light(0.0)
	Game.play_music(info["music"])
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
			elif parts.size() == 4 and parts[1] == n:
				world.set_c(int(parts[2]), int(parts[3]), "O")
	player = Player.new()
	player.main = self
	var start := Vector2.ZERO
	for m in markers:
		var pos := Vector2(m["x"] * T + T / 2.0, m["y"] * T + T / 2.0)
		match m["c"]:
			"@":
				start = pos
			"e":
				spawn_enemy("slime", pos)
			"w":
				spawn_enemy("wolf", pos)
			"k":
				spawn_enemy("skeleton", pos)
			"v":
				spawn_enemy("bat", pos)
			"f":
				spawn_enemy("toad", pos)
			"i":
				spawn_enemy("wisp", pos)
			"B":
				if n == "dungeon" and not Game.flags.get("boss_dead", false):
					boss = Boss.new()
				elif n == "temple" and not Game.flags.get("boss2_dead", false):
					boss = Witch.new()
				if boss != null:
					boss.main = self
					boss.position = pos
					entities.add_child(boss)
			"1", "2", "3", "4", "5":
				var npc := Npc.new()
				npc.main = self
				npc.setup({"1": "smith", "2": "mage", "3": "elder", "4": "hermit", "5": "merchant"}[m["c"]])
				npc.position = pos
				entities.add_child(npc)
				npcs.append(npc)
	if SPAWNS.has(spawn):
		var sp: Array = SPAWNS[spawn]
		var found := _find_tile(sp[0])
		if found.x >= 0:
			var off: Vector2 = sp[1]
			start = Vector2((found.x + 0.5 + off.x) * T, (found.y + 0.5 + off.y) * T)
		player.facing = Vector2.UP if off_is_up(sp[1]) else Vector2.DOWN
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
	hud.banner(info["title"])
	Game.flags["last_map"] = n
	Game.save_game()


func off_is_up(v: Vector2) -> bool:
	return v.y < 0.0


func _find_tile(ch: String) -> Vector2i:
	for y in world.h:
		for x in world.w:
			if world.get_c(x, y) == ch:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func spawn_enemy(kind: String, pos: Vector2) -> Enemy:
	var e := Enemy.new()
	e.main = self
	e.setup(kind)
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


func _check_tile_under_player() -> void:
	var t := world.tile_at(player.position)
	var c := world.get_c(t.x, t.y)
	if c == "h" or c == "m":
		world.set_c(t.x, t.y, world.base)
		Game.add_item("kraeuter" if c == "h" else "pilze", 1)
		Game.play_sfx("pickup")
	var exits: Dictionary = EXITS.get(map_name, {})
	var trig := exits.has(c)
	if trig and not on_trigger:
		on_trigger = true
		Game.play_sfx("door")
		var ex: Array = exits[c]
		load_map(ex[0], ex[1])
		return
	if not trig:
		on_trigger = false


func _update_light(delta: float) -> void:
	var outdoor := map_name == "overworld" or map_name == "moor"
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
		ambient.set_mode("moor" if map_name == "moor" else ("night" if night > 0.6 else "day"))
	else:
		var dark := Color(0.30, 0.28, 0.42) if map_name == "dungeon" else Color(0.26, 0.36, 0.32)
		tint.color = dark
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


func do_cast() -> void:
	player.cast()


func do_potion() -> void:
	player.drink()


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
				else:
					Game.add_item("trank", 1)
					Game.add_item("pfeile", 5)
					Game.add_item("gold", 15)
				Game.save_game()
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
			if (shop_id == "smith" and Game.flags.get("smith_talk", false)) or (shop_id == "merchant" and Game.flags.get("merchant_talk", false)):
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
	Game.play_music("music_dungeon", 1.25)
	shake(4.0)
	if b is Witch:
		hud.show_dialog("Ulgra", ["Hihihi... Frisches Fleisch für meinen Sumpf!",
			"Morgrath war ein Narr. Mein Splitter bleibt hier unten, bei mir und meinen Irrlichtern!"])
	else:
		hud.show_dialog("Morgrath", ["Wer wagt es, meinen Schlaf zu stören?",
			"Der Splitter der Krone gehört MIR. Deine Knochen werden meine Gruft schmücken!"])


func boss_defeated() -> void:
	Game.play_music("music_dungeon", 1.0)
	Game.toast.emit("Ulgra vergeht in grünem Nebel!" if map_name == "temple" else "Morgrath zerfällt zu Staub!", Color("ffe080"))
	Game.save_game()


func shard_collected() -> void:
	Game.play_sfx("victory", 0.0)
	Game.save_game()
	if Game.inv["splitter"] >= 2:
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
	load_map("overworld", "start")
	hud.show_dialog("", ["Alles wird schwarz...",
		"Du erwachst in Hollerbrunn. Deine Fähigkeiten hast du behalten%s." % (", aber %d Gold verloren" % lost if lost > 0 else "")])
