extends Node
## Scripted playtest: run with `godot -- --autotest`. Writes screenshots to /tmp/shots.

var main: Node
var hud: Node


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


func tp(tx: int, ty: int, facing := Vector2.DOWN) -> void:
	main.player.position = Vector2(tx * 16 + 8, ty * 16 + 8)
	main.player.facing = facing
	main.camera.position = main.player.position
	main.camera.reset_smoothing()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("overworld", "start")
	run()


func run() -> void:
	await wait(0.5)
	await shot("01_title")
	await tap(Vector2(240, 135))
	await wait(0.3)
	await shot("02_village")
	await tap(Vector2(1374, 60))
	print("menu via tap (window coords): ", hud.menu != null)
	if hud.menu: hud.close_menu()
	await tap(Vector2(458, 20))
	print("menu via tap (base coords): ", hud.menu != null)
	if hud.menu: hud.close_menu()
	# talk to elder (at 13,30)
	tp(13, 31, Vector2.UP)
	main.do_interact()
	await wait(0.2)
	await shot("03_dialog")
	while hud.dialog_active():
		await tap(Vector2(240, 135))
	# smith
	tp(20, 38, Vector2.UP)
	main.do_interact()
	while hud.dialog_active():
		await tap(Vector2(240, 135))
	print("holz after smith: ", Game.inv["holz"])
	# workbench at (19,36): stand at (19,37) facing up
	tp(19, 37, Vector2.UP)
	await wait(0.1)
	main.do_interact()
	await wait(0.2)
	print("menu open: ", hud.menu != null)
	print(Game.craft("pfeile"), " pfeile=", Game.inv["pfeile"])
	hud.open_menu("gear")
	await wait(0.1)
	await shot("04_menu")
	hud.close_menu()
	Game.inv["gold"] = 400
	Game.add_item("felle", 3, false)
	hud.open_menu("shop", "smith", "Schmied Hagen")
	print(Game.buy("langschwert"), " / ", Game.buy("eisenhelm"))
	Game.equip_item("langschwert")
	Game.equip_item("eisenhelm")
	hud._build_menu()
	await shot("04b_shop")
	hud.menu_tab = "char"
	hud._build_menu()
	await shot("04c_char")
	hud.menu_tab = "craft"
	hud.menu_at_bench = true
	hud._build_menu()
	await shot("04d_craft")
	hud.close_menu()
	print("equip: ", Game.equip, " dmg ", Game.sword_damage(), " def ", Game.defense())
	# herbs + mage
	Game.inv["kraeuter"] = 3
	tp(22, 31, Vector2.UP)
	main.do_interact()
	while hud.dialog_active():
		await tap(Vector2(240, 135))
	print("feuerball: ", Game.flags.get("feuerball", false))
	# chop logs at (14,22): stand at (14,23) facing up
	tp(14, 23, Vector2.UP)
	for i in 6:
		main.player.attack_cd = 0
		main.do_attack()
		await wait(0.05)
	print("holz after chopping: ", Game.inv["holz"], " tile now: ", main.world.get_c(14, 22))
	# fight slimes: spawn some next to player
	tp(20, 12, Vector2.RIGHT)
	for i in 3:
		main.spawn_enemy("slime", main.player.position + Vector2(14 + i * 3, 0))
	await wait(0.1)
	for i in 40:
		main.player.attack_cd = 0
		main.player.facing = Vector2.RIGHT
		main.do_attack()
		await wait(0.08)
	await shot("05_fight")
	main.player.attack_cd = 0
	main.do_shoot()
	await wait(0.1)
	main.player.attack_cd = 0
	main.do_cast()
	await wait(0.05)
	await shot("06_spell")
	print("skills: ", Game.skills)
	# wolves area screenshot
	tp(46, 20)
	await wait(1.0)
	await shot("07_hills")
	# enter cave
	tp(54, 11, Vector2.UP)
	await wait(0.1)
	tp(54, 10, Vector2.UP)
	await wait(0.4)
	print("map: ", main.map_name)
	await shot("08_dungeon")
	# key chest at (11,3): stand (10,3) facing right
	tp(10, 3, Vector2.RIGHT)
	main.do_interact()
	print("key: ", Game.inv["schluessel"])
	tp(32, 15, Vector2.RIGHT)
	main.do_interact()
	print("door tile: ", main.world.get_c(33, 15))
	# boss
	Game.hp = 9999
	tp(33, 7, Vector2.UP)
	await wait(0.3)
	await shot("09_boss_intro")
	while hud.dialog_active():
		await tap(Vector2(240, 135))
	await wait(2.5)
	await shot("10_boss_fight")
	var b = main.boss
	var guard := 0
	while is_instance_valid(b) and guard < 600:
		guard += 1
		Game.hp = Game.max_hp()
		main.player.position = b.position + Vector2(0, 18)
		main.player.facing = Vector2.UP
		main.player.attack_cd = 0
		main.do_attack()
		await wait(0.05)
	print("boss dead: ", Game.flags.get("boss_dead", false), " after ", guard)
	await wait(0.6)
	await shot("11_boss_dead")
	# collect shard
	for p in main.entities.get_children():
		if p is Pickup:
			main.player.position = p.position
			await wait(0.1)
	await wait(0.4)
	await shot("12_victory")
	print("splitter: ", Game.inv["splitter"])
	while hud.dialog_active():
		await tap(Vector2(240, 135))
	# go back up
	tp(6, 29)
	await wait(0.1)
	tp(6, 30)
	await wait(0.4)
	print("map after stairs: ", main.map_name)
	# die test
	Game.hp = 1
	main.player.invuln = 0
	main.player.take_damage(50, Vector2.RIGHT)
	await wait(0.3)
	print("after death map ", main.map_name, " hp ", Game.hp)
	while hud.dialog_active():
		await tap(Vector2(240, 135))
	# --- moor
	tp(17, 45, Vector2.DOWN)
	await wait(0.1)
	tp(17, 46, Vector2.DOWN)
	await wait(0.4)
	print("map moor: ", main.map_name, " player ", main.player.position / 16)
	await wait(1.0)
	await shot("13_moor")
	print("swamp solid w/o boots: ", main.world.is_solid(40, 33))
	tp(9, 13, Vector2.UP)
	main.do_interact()
	while hud.dialog_active():
		await tap(Vector2(240, 135))
	Game.inv["pilze"] = 5
	main.do_interact()
	await shot("14_hermit")
	while hud.dialog_active():
		await tap(Vector2(240, 135))
	print("boots: ", Game.flags.get("moorstiefel", false), " swamp solid: ", main.world.is_solid(40, 33))
	tp(46, 38)
	await wait(1.0)
	await shot("15_island")
	tp(48, 34, Vector2.UP)
	await wait(0.1)
	tp(48, 33, Vector2.UP)
	await wait(0.4)
	print("map temple: ", main.map_name)
	await shot("16_temple")
	tp(4, 13, Vector2.LEFT)
	main.do_interact()
	print("key2: ", Game.inv["schluessel"])
	tp(21, 14, Vector2.UP)
	main.do_interact()
	print("door2 tile: ", main.world.get_c(21, 13))
	tp(21, 8, Vector2.UP)
	await wait(0.3)
	while hud.dialog_active():
		await tap(Vector2(240, 135))
	await wait(3.0)
	await shot("17_witch")
	var w = main.boss
	guard = 0
	while is_instance_valid(w) and guard < 2000:
		guard += 1
		Game.hp = Game.max_hp()
		main.player.position = w.position + Vector2(0, 16)
		main.player.facing = Vector2.UP
		main.player.attack_cd = 0
		main.do_attack()
		await wait(0.05)
	print("witch dead: ", Game.flags.get("boss2_dead", false), " after ", guard)
	await wait(0.5)
	for p2 in main.entities.get_children():
		if p2 is Pickup:
			main.player.position = p2.position
			await wait(0.1)
	await wait(0.3)
	await shot("18_victory2")
	print("splitter: ", Game.inv["splitter"])
	print("AUTOTEST DONE")
	get_tree().quit()
