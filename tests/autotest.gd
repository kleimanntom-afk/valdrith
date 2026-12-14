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


func run() -> void:
	await wait(0.5)
	await shot("01_title")
	await tap(Vector2(240, 135))
	await wait(0.5)
	await shot("02_village")
	# elder 237,230
	tp(237, 231, Vector2.UP)
	main.do_interact()
	await wait(0.2)
	await shot("03_dialog")
	await skip_dialog()
	tp(244, 238, Vector2.UP)
	main.do_interact()
	await skip_dialog()
	print("holz after smith: ", Game.inv["holz"])
	Game.inv["gold"] = 5000
	for i in 12:
		Game.add_item(Items.roll_loot(1 + i % 6, i % 3 == 0), 1, false)
	hud.open_menu("shop", "smith", "Schmied Hagen")
	print(Game.buy("langschwert"), " / ", Game.buy("panzerstiefel"))
	Game.equip_item("langschwert")
	Game.equip_item("panzerstiefel")
	hud._build_menu()
	await shot("04_shop")
	hud.menu_tab = "gear"
	hud._build_menu()
	await shot("05_gear")
	for k in Game.inv:
		if Items.is_gear(k) and int(Items.def(k).get("rarity", 0)) > 0 and Game.inv[k] > 0:
			hud.menu_sel = k
			break
	hud._build_menu()
	await shot("05b_detail")
	print(Game.salvage(hud.menu_sel), " | ", Game.salvage_all_junk())
	Game.equip_item("plattenruestung:3") if Game.inv.has("plattenruestung:3") else null
	Game.inv["zweihaender:4:wolf"] = 1
	Game.equip_item("zweihaender:4:wolf")
	Game.inv["turmschild:2"] = 1
	Game.equip_item("turmschild:2")
	Game.inv["kettenhemd:2"] = 1
	Game.equip_item("kettenhemd:2")
	Game.inv["visierhelm:1"] = 1
	Game.equip_item("visierhelm:1")
	hud.menu_tab = "char"
	hud._build_menu()
	await shot("06_char")
	hud.menu_tab = "map"
	hud._build_menu()
	await shot("07_map")
	hud.close_menu()
	# wegstein
	var st: Array = main.wdata["towns"][0]["stone"]
	tp(int(st[0]), int(st[1]) + 1, Vector2.UP)
	main.do_interact()
	await wait(0.1)
	print("travel menu: ", hud.menu != null, " tab ", hud.menu_tab)
	await shot("08_travel")
	hud.close_menu()
	# walk around the world: each town gets discovered by teleport
	var i := 0
	for town in main.wdata["towns"]:
		i += 1
		tp(int(town["stone"][0]), int(town["stone"][1]) + 2)
		await wait(1.2)
		await shot("09_town_%d" % i)
	print("towns flags: ", Game.flags.keys().filter(func(k): return str(k).begins_with("town_")))
	# biome samples
	for sample in [[260, 120, "snow"], [250, 380, "desert"], [180, 230, "forest"], [300, 300, "swamp"]]:
		var t := Vector2i(sample[0], sample[1])
		var guard := 0
		while main.world.is_solid(t.x, t.y) and guard < 200:
			guard += 1
			t += Vector2i(1, 1)
		tp(t.x, t.y)
		await wait(3.0)
		print("biome ", sample[2], " enemies ", main.get_enemies().size(), " lvl ", main.world_level(t))
		await shot("10_biome_" + sample[2])
	# fight spawned enemies
	Game.hp = 9999
	for k in 60:
		var es: Array = main.get_enemies()
		if es.is_empty():
			break
		var e = es[0]
		main.player.position = e.position + Vector2(-14, 0)
		main.player.facing = Vector2.RIGHT
		main.player.attack_cd = 0
		main.do_attack()
		await wait(0.05)
	print("skills: ", Game.skills)
	# travel via wegstein
	main.travel_to("Eisenwacht")
	await wait(0.4)
	print("after travel at ", main.world.tile_at(main.player.position))
	tp(263, 71, Vector2.UP)
	main.do_interact()
	await skip_dialog()
	main.do_interact()
	await wait(0.1)
	await shot("11_hild_shop")
	hud.close_menu()
	# generated dungeon with chest
	await enter("dg_2")
	await wait(0.6)
	await shot("12_cave")
	var c: Vector2i = main._find_tile("c")
	print("chest at ", c)
	if c.x >= 0:
		tp(c.x, c.y + 1, Vector2.UP)
		main.do_interact()
		await wait(0.3)
		await shot("13_chest")
	await leave()
	# boss dungeon kaldor
	Game.inv["splitter"] = 2
	await enter("dg_11")
	await wait(0.4)
	await shot("14_frost")
	var b: Vector2i = Vector2i(-1, -1)
	if main.boss:
		b = main.world.tile_at(main.boss.position)
		tp(b.x, b.y + 4, Vector2.UP)
		await wait(0.2)
		main.boss.take_hit(1.0, Vector2.ZERO)
		await skip_dialog()
		await wait(1.5)
		await shot("15_kaldor")
		await kill_boss()
		await skip_dialog()
	print("boss3: ", Game.flags.get("boss3_dead", false), " splitter ", Game.inv["splitter"])
	await shot("16_after_kaldor")
	await leave()
	# old crypt
	await enter("dungeon")
	await shot("17_crypt")
	await leave()
	await enter("dg_7")
	await wait(1.0)
	await shot("18_citadel")
	# death
	Game.hp = 1
	main.player.invuln = 0
	main.player.take_damage(50, Vector2.RIGHT)
	await wait(0.3)
	print("after death map ", main.map_name, " hp ", Game.hp)
	await skip_dialog()
	Game.save_game()
	print("AUTOTEST DONE")
	get_tree().quit()
