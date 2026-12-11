extends Node2D
## Owns the current map, entities, camera and game flow.

const T := 16

var world: World
var entities: Node2D
var fx: Fx
var camera: Camera2D
var hud: Hud
var tint: CanvasModulate
var player: Player
var boss: Boss
var map_name := ""
var npcs: Array = []
var on_trigger := true
var shake_amt := 0.0
var tile_hits := {}
var cave_pos := Vector2i(54, 10)
var stairs_pos := Vector2i(6, 30)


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
	tint = CanvasModulate.new()
	add_child(tint)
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
func load_map(n: String, spawn: String) -> void:
	for c in entities.get_children():
		c.queue_free()
		entities.remove_child(c)
	npcs.clear()
	boss = null
	fx.clear()
	tile_hits.clear()
	map_name = n
	var markers: Array
	if n == "overworld":
		markers = world.load_text(Maps.OVERWORLD, ".")
		tint.color = Color.WHITE
		Game.play_music("music_overworld")
	else:
		markers = world.load_text(Maps.DUNGEON, "_")
		tint.color = Color(0.82, 0.78, 0.92)
		Game.play_music("music_dungeon")
		if Game.flags.get("door_open", false):
			for y in world.h:
				for x in world.w:
					if world.get_c(x, y) == "L":
						world.set_c(x, y, "_")
		for k in Game.flags.keys():
			if str(k).begins_with("chest_"):
				var parts := str(k).split("_")
				world.set_c(int(parts[1]), int(parts[2]), "O")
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
			"B":
				if not Game.flags.get("boss_dead", false):
					boss = Boss.new()
					boss.main = self
					boss.position = pos
					entities.add_child(boss)
			"1", "2", "3":
				var npc := Npc.new()
				npc.main = self
				npc.setup({"1": "smith", "2": "mage", "3": "elder"}[m["c"]])
				npc.position = pos
				entities.add_child(npc)
				npcs.append(npc)
	if spawn == "cave":
		start = Vector2(cave_pos.x * T + 8, (cave_pos.y + 1) * T + 10)
		player.facing = Vector2.DOWN
	elif spawn == "stairs":
		start = Vector2(stairs_pos.x * T + 16, (stairs_pos.y - 1) * T + 6)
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
	hud.banner("Hollerbrunn-Tal" if n == "overworld" else "Gruft von Morvenhall")
	Game.save_game()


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
	shake_amt = maxf(0.0, shake_amt - delta * 12.0)
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt
	var vs := get_viewport_rect().size
	world.view_rect = Rect2(camera.get_screen_center_position() - vs / 2.0, vs)
	_check_tile_under_player()


func _check_tile_under_player() -> void:
	var t := world.tile_at(player.position)
	var c := world.get_c(t.x, t.y)
	if c == "h":
		world.set_c(t.x, t.y, ".")
		Game.add_item("kraeuter", 1)
		Game.play_sfx("pickup")
	var trig := c == "C" or c == "U"
	if trig and not on_trigger:
		on_trigger = true
		Game.play_sfx("door")
		if c == "C":
			load_map("dungeon", "stairs")
		else:
			load_map("overworld", "cave")
		return
	if not trig:
		on_trigger = false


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
				hud.open_menu(true)
				return
			"c", "K":
				world.set_c(t.x, t.y, "O")
				Game.flags["chest_%d_%d" % [t.x, t.y]] = true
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
					Game.flags["door_open"] = true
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
			var n := 1 + (1 if randf() < Game.skills["handwerk"] / 100.0 else 0)
			Game.add_item("holz", n)
			Game.use_skill("handwerk")
		if tile_hits[key] >= 6:
			world.set_c(t.x, t.y, "X")
	else:
		fx.burst(center, Color("f0c040"), 6)
		if tile_hits[key] % 3 == 0:
			Game.add_item("erz", 1)
			Game.use_skill("handwerk")
		if tile_hits[key] >= 9:
			world.set_c(t.x, t.y, "R")


# ------------------------------------------------------------------ events
func _on_skill_gained(s: String, amount: float, value: float) -> void:
	hud.add_toast("%s +%.1f  (%.1f)" % [Game.SKILL_NAMES[s], amount, value], Color("ffe080"))


func boss_intro(b: Boss) -> void:
	Game.play_sfx("roar", 0.0)
	Game.play_music("music_dungeon", 1.25)
	shake(4.0)
	hud.show_dialog("Morgrath", ["Wer wagt es, meinen Schlaf zu stören?",
		"Der Splitter der Krone gehört MIR. Deine Knochen werden meine Gruft schmücken!"])


func boss_defeated() -> void:
	Game.play_music("music_dungeon", 1.0)
	Game.toast.emit("Morgrath zerfällt zu Staub!", Color("ffe080"))
	Game.save_game()


func shard_collected() -> void:
	Game.play_sfx("victory", 0.0)
	Game.save_game()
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
