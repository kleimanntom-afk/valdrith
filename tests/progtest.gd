extends Node
## Scripted playtest for the big world: `godot -- --autotest`. Screenshots to /tmp/shots.

var main: Node
var hud: Node
const OX := 480
const OY := 456


func shot(n: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	img.save_png("/tmp/shots/%s.png" % n)
	print("SHOT ", n)


func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func tap(pos: Vector2, idx := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var e2 := InputEventScreenTouch.new()
	e2.index = idx
	e2.position = pos
	e2.pressed = false
	Input.parse_input_event(e2)
	await get_tree().process_frame


func skip_dialog() -> void:
	var g := 0
	while hud.dialog_active() and g < 30:
		g += 1
		await tap(Vector2(240, 135))


func tp(tx: int, ty: int, facing := Vector2.DOWN) -> void:
	main.player.position = Vector2(tx * 16 + 8, ty * 16 + 8)
	main.player.facing = facing
	main.camera.position = main.player.position
	main.camera.reset_smoothing()


func kill_boss() -> void:
	Game.hp = 9999
	var b = main.boss
	var guard := 0
	while is_instance_valid(b) and guard < 3000:
		guard += 1
		Game.hp = Game.max_hp()
		if hud.dialog_active():
			await skip_dialog()
		main.player.position = b.position + Vector2(0, 16)
		main.player.facing = Vector2.UP
		main.player.attack_cd = 0
		main.do_attack()
		await wait(0.03)
	print("boss killed after ", guard)
	await wait(0.5)
	for p in main.entities.get_children():
		if p is Pickup:
			main.player.position = p.position
			await wait(0.08)
	await wait(0.3)


func enter(map_id: String) -> void:
	for key in main.wdata["entrances"]:
		if main.wdata["entrances"][key]["map"] == map_id:
			var parts: PackedStringArray = str(key).split(",")
			tp(int(parts[0]), int(parts[1]) + 2, Vector2.UP)
			await wait(0.1)
			tp(int(parts[0]), int(parts[1]) + 1, Vector2.UP)
			await wait(0.4)
			print("entered ", map_id, " -> ", main.map_name)
			return


func leave() -> void:
	var u: Vector2i = main._find_tile("U")
	tp(u.x, u.y - 2)
	await wait(0.1)
	tp(u.x, u.y)
	await wait(0.4)
	print("left dungeon -> ", main.map_name, " at ", main.world.tile_at(main.player.position))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("world", "start")
	run()


func near_free(t: Vector2i) -> Vector2i:
	for r in range(0, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if not main.world.is_solid(t.x + dx, t.y + dy):
					return t + Vector2i(dx, dy)
	return t


func run() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	print("goal: ", main.current_goal())
	print("region at start: ", main.world.region_at(242, 234), " lvl ", main.world_level(Vector2i(242, 234)))
	await shot("p01_start")
	# find a veil tile near the start
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for y in range(150, 320):
		for x in range(150, 330):
			if main.world.is_locked(x, y) and not main.world.is_locked(x, y + 3) and not main.world.is_solid(x, y + 3):
				var d := Vector2(x, y).distance_to(Vector2(242, 234))
				if d < bd:
					bd = d
					best = Vector2i(x, y)
	print("veil near ", best)
	tp(best.x, best.y + 3, Vector2.UP)
	await wait(1.5)
	await shot("p02_veil")
	# walk into the veil: must be blocked
	var before: Vector2 = main.player.position
	main.player.move(Vector2(0, -60))
	print("veil blocks: ", main.player.position.y > best.y * 16 + 15, " pos ", main.player.position / 16.0)
	# rift 0
	var rp: Array = main.regions[0]["rift"]
	var rt := near_free(Vector2i(rp[0], rp[1] + 5))
	tp(rt.x, rt.y, Vector2.UP)
	await wait(1.0)
	await shot("p03_rift")
	print("guardian: ", main.rift_guardian != null, " ", main.boss.display_name if main.boss else "")
	await wait(0.3)
	await shot("p04_guardian")
	await kill_boss()
	await shot("p05_rift_closed")
	await skip_dialog()
	print("regions open: ", main.regions_open(), " goal: ", main.current_goal())
	# spells
	Game.flags["feuerball"] = true
	for sp in ["frostlanze", "kettenblitz", "heilung", "feuersturm"]:
		Game.flags["spell_" + sp] = true
	Game.skills["magie"] = 40.0
	Game.mana = 999
	var here: Vector2i = main.world.tile_at(main.player.position)
	for kind in ["spider", "golem", "scorpion", "bear", "shade"]:
		var e: Enemy = main.spawn_enemy(kind, main.player.position + Vector2(randf_range(-50, 50), -50 + randf_range(-10, 10)), 3, "")
		e.cfg["aggro"] = 0.0
	await wait(0.6)
	await shot("p06_monsters")
	for sp in Game.SPELL_ORDER:
		Game.flags["spell_sel"] = sp
		Game.mana = 999
		main.player.attack_cd = 0
		main.player.facing = Vector2.UP
		main.do_cast()
		await wait(0.12)
		await shot("p07_spell_" + sp)
		print("cast ", sp, " enemies left ", main.get_enemies().size())
	# arrows
	Game.inv["feuerpfeile"] = 10
	Game.inv["frostpfeile"] = 10
	print("arrow cycle: ", Game.cycle_arrow(), " ", Game.cycle_arrow())
	for i in 3:
		main.player.attack_cd = 0
		main.do_shoot()
		await wait(0.1)
	await shot("p08_arrows")
	# hybrid weapon
	Game.inv["kurzschwert:1:glut"] = 1
	Game.equip_item("kurzschwert:1:glut")
	print("hybrid: ", Items.item_name("kurzschwert:1:glut"), " | ", Items.describe("kurzschwert:1:glut"))
	var procs := 0
	for i in 40:
		var e2: Enemy = main.spawn_enemy("golem", main.player.position + Vector2(0, -14), 1, "")
		e2.cfg["aggro"] = 0.0
		e2.hp = 9999
		main.player.attack_cd = 0
		var nproj := 0
		main.do_attack()
		for c in main.entities.get_children():
			if c is Projectile and c.kind == "fireball":
				nproj += 1
		if nproj > 0:
			procs += 1
		e2.queue_free()
		await wait(0.02)
	print("hybrid procs in 40 hits: ", procs)
	await shot("p09_hybrid")
	# crafting
	Game.inv["frostkristall"] = 10
	Game.inv["essenz"] = 10
	Game.inv["holz"] = 20
	Game.inv["erz"] = 20
	Game.skills["handwerk"] = 20.0
	print(Game.craft("eisenpfeile"), " | ", Game.craft("rolle_frostlanze"), " | ", Game.craft("langschwert:1"))
	hud.open_menu("craft")
	await shot("p10_craft")
	# quests
	var q0: Array = main.region_quests[0]
	print("quests r0: ", q0.map(func(q): return q["title"]))
	hud.menu_tab = "quest"
	hud._build_menu()
	await shot("p11_quests")
	Game.flags["q_0_0"] = 99
	print("claim: ", main.claim_quest(0, 0))
	hud.menu_tab = "map"
	hud._build_menu()
	await shot("p12_map")
	hud.close_menu()
	# puzzle dungeon
	Game.flags["regions_open"] = 30
	main.update_locks()
	for dg in ["dg_8"]:
		await enter(dg)
		print(dg, " puzzles: ", main.puzzles.size(), " ", main.puzzles.map(func(p): return [p["gate"].size(), p["switches"].size(), p["ordered"]]))
		break
	Game.hp = 9999
	await shot("p13_dungeon")
	for pz in main.puzzles:
		var g: Vector2i = pz["gate"][0]
		tp(g.x, g.y + 1)
		await wait(0.4)
		await shot("p14_gate_%s" % str(pz["ordered"]))
		var sws: Array = pz["switches"]
		if pz["ordered"]:
			# wrong first, then right order
			tp(sws[1].x, sws[1].y)
			await wait(0.2)
			print("after wrong: next ", pz["next"])
			tp(sws[1].x, sws[1].y - 1) if not main.world.is_solid(sws[1].x, sws[1].y - 1) else tp(sws[1].x + 1, sws[1].y)
			await wait(0.1)
		for c in sws:
			tp(c.x, c.y)
			await wait(0.25)
			if c == sws[0]:
				await shot("p15_switch")
			tp(c.x, c.y - 1) if not main.world.is_solid(c.x, c.y - 1) else tp(c.x + 1, c.y)
			await wait(0.1)
		print("puzzle open: ", pz["open"], " gate tile ", main.world.get_c(g.x, g.y))
		tp(g.x, g.y + 1)
		await wait(0.4)
		await shot("p16_open_%s" % str(pz["ordered"]))
	await leave()
	# late region sample
	Game.flags["regions_open"] = 30
	main.load_map("world", "start")
	for rk in [12, 22, 29]:
		var r: Dictionary = main.regions[rk]
		var c2 := near_free(Vector2i(r["rift"][0] - 20, r["rift"][1]))
		tp(c2.x, c2.y)
		for k in 12:
			await wait(0.3)
			await skip_dialog()
		print("region ", rk, " ", r["name"], " lvl ", main.world_level(c2), " enemies ", main.get_enemies().map(func(e): return e.display_name))
		await shot("p17_region_%d" % rk)
	print("AUTOTEST DONE")
	get_tree().quit()
