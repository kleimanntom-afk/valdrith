extends "res://tests/progtest.gd"
## v0.9 checks: `-- --test=v9test`

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("world", "start")
	run9()

func run9() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	Game.inv["gold"] = 20000
	Game.inv["essenz"] = 50
	# gems + sockets
	var sw := "langschwert:3:sharp"
	if Items.def(sw).is_empty():
		sw = Items.roll_loot(20, true)
	sw = Items.with_sockets(Items.split_sockets(sw)[0], PackedStringArray(["_"]))
	print("sw ", sw, " -> ", Items.item_name(sw), " atk ", Items.def(sw).get("atk", 0))
	Game.add_item(sw, 1, false)
	Game.equip_item(sw)
	var atk0 := Game.gear_stat("atk")
	Game.add_item("gem:rubin:3", 1, false)
	print("socket: ", Game.socket_gem(sw, "gem:rubin:3", "waffe"))
	print("weapon now ", Game.equip["waffe"], " atk ", atk0, " -> ", Game.gear_stat("atk"))
	print("add_socket: ", Game.add_socket(str(Game.equip["waffe"]), "waffe"))
	print("weapon now ", Game.equip["waffe"])
	print(Items.describe(str(Game.equip["waffe"])))
	# gem cutting
	Game.inv["gem:saphir:1"] = 3
	Game.skills["schnitzen"] = 60.0
	print("cut: ", Game.craft("gem:saphir:2"), " have ", Game.inv.get("gem:saphir:2", 0))
	# mining gems
	var g0 := 0
	for k in Game.inv:
		if Items.is_gem(str(k)): g0 += int(Game.inv[k])
	print("gems held ", g0, " sellables has gem: ", Game.sellables().any(func(x): return Items.is_gem(str(x))))
	# sets
	var pieces := []
	for slot in Items.SETS["wolfsrudel"]["slots"]:
		pieces.append("set:wolfsrudel:%s:20" % slot)
	var hp0 := Game.max_hp()
	for p in pieces:
		if Items.def(p).is_empty():
			print("BAD set id ", p)
			continue
		Game.add_item(p, 1, false)
		Game.equip_item(p)
		print("equip ", Items.item_name(p), " counts ", Game.set_counts(), " hp ", Game.max_hp())
	print("set hp ", hp0, " -> ", Game.max_hp(), " atk ", Game.gear_stat("atk"))
	print(Items.describe(pieces[0]))
	for i in 5:
		var r := Items.roll_set(25)
		print("roll_set ", r, " ", Items.item_name(r))
	hud.open_menu("gear")
	hud.menu_sel = pieces[0]
	hud._build_menu()
	await wait(0.4)
	await shot("x01_inv_set")
	hud.menu_sel = str(Game.equip["waffe"])
	hud.menu_sel_slot = "waffe"
	hud._build_menu()
	await wait(0.3)
	await shot("x02_inv_socket")
	hud.close_menu()
	# gem pickup visual
	main.spawn_pickup("gem:smaragd:2", 1, main.player.position + Vector2(20, 0))
	await wait(0.5)
	await shot("x03_gem_pickup")
	# taming
	Game.skills["tierkunde"] = 40.0
	var pp: Vector2 = main.player.position
	var tamed := false
	for attempt in 6:
		var w: Enemy = main.spawn_enemy("wolf", pp + Vector2(18, 0), 3)
		w.hp = w.max_hp * 0.3
		await wait(0.1)
		print("tame chance ", Companion.chance(w))
		main.do_interact()
		print("taming ", main.taming, " paused ", get_tree().paused, " menu ", hud.menu)
		var q := 0
		while not main.taming.is_empty() and q < 100:
			await wait(0.1)
			q += 1
		if not Game.flags.get("pet", {}).is_empty():
			tamed = true
			break
		if is_instance_valid(w):
			w.queue_free()
	print("tamed ", tamed, " pet ", Game.flags.get("pet", {}), " node ", main.pet)
	await shot("x04_pet")
	# pet fights
	var foe: Enemy = main.spawn_enemy("slime", pp + Vector2(-40, 20), 2)
	var t0 := 0
	while is_instance_valid(foe) and t0 < 300:
		await wait(0.1)
		t0 += 1
	print("pet killed slime: ", not is_instance_valid(foe), " in ", t0)
	# mount
	Game.inv["zuegel"] = 1
	var sp0 := Game.move_speed()
	main.toggle_mount()
	await wait(0.6)
	print("mounted ", main.player.mounted, " speed ", sp0, " -> ", Game.move_speed())
	await shot("x05_mount")
	tp(242, 240, Vector2.RIGHT)
	await wait(0.6)
	await shot("x06_mount_side")
	main.do_attack()
	print("after attack mounted ", main.player.mounted)
	# achievements + bestiary
	for i in 12:
		Chronik.record_kill("wolf", false)
	Chronik.record_kill("bear", true)
	Chronik.record_boss("Kaldor, der Frostriese")
	Chronik.check()
	print("ach ", Game.flags.get("ach", {}).keys(), " titles ", Chronik.titles(), " lore wolf ", Chronik.lore_mult("wolf"))
	Game.flags["title"] = "Tierfreund"
	hud.open_menu("chronik")
	await wait(0.4)
	await shot("x07_chronik")
	hud.open_menu("char")
	await wait(0.3)
	await shot("x08_char")
	hud.close_menu()
	Game.save_game()
	print("AUTOTEST DONE")
	get_tree().quit()
