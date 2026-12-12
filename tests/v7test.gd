extends "res://tests/progtest.gd"
## v0.7 checks: `-- --test=v7test`


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("world", "start")
	run7()


func near_npc(n: Node) -> void:
	main.player.position = n.position + Vector2(0, 14)
	main.player.facing = Vector2.UP
	main.camera.position = main.player.position
	main.camera.reset_smoothing()
	await wait(0.15)


func run7() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	Game.flags["regions_open"] = 6
	main.update_locks()
	main._spawn_wanderers()
	await wait(0.2)
	print("wanderers: ", main.wanderers.size())
	for k in 6:
		var q: Dictionary = main.wanderer_quests[k]
		print("  w", k, " ", q["name"], " ", q["type"], " ", q["title"], " at ", main.world.tile_at(main.wanderers[k].position))
	# --- fetch (region 0)
	var w0: Node = main.wanderers[0]
	await near_npc(w0)
	await shot("v01_wanderer")
	main.do_interact()
	await wait(0.2)
	await shot("v02_wanderer_dialog")
	await skip_dialog()
	var q0: Dictionary = main.wanderer_quests[0]
	Game.inv[q0["target"]] = int(q0["n"])
	var gold0: int = Game.inv["gold"]
	main.do_interact()
	await wait(0.2)
	await skip_dialog()
	print("fetch done: ", Game.flags.get("wq_0", 0), " gold +", Game.inv["gold"] - gold0)
	# --- escort (region 1)
	var w1: Node = main.wanderers[1]
	await near_npc(w1)
	main.do_interact()
	await wait(0.2)
	await skip_dialog()
	print("escort following: ", w1.following, " dest ", main.escort_dest(1))
	var dt: Vector2i = main.escort_dest(1)["tile"]
	var dest := Vector2((dt.x + 0.5) * 16, (dt.y + 0.5) * 16)
	var guard := 0
	var hurt := false
	while main.escort != null and guard < 400:
		guard += 1
		Game.hp = Game.max_hp()
		if hud.dialog_active():
			await skip_dialog()
		var dir: Vector2 = (dest - main.player.position)
		var step := minf(dir.length(), 40.0)
		main.player.position += dir.normalized() * step
		main.camera.position = main.player.position
		await wait(0.12)
		if w1.hp < w1.max_hp:
			hurt = true
		if guard == 20:
			await shot("v03_escort")
	await skip_dialog()
	print("escort result: state ", Game.flags.get("wq_1", 0), " steps ", guard, " npc hurt ", hurt, " ambush ", main.escort_ambush)
	# --- bounty (region 2)
	var w2: Node = main.wanderers[2]
	await near_npc(w2)
	main.do_interact()
	await wait(0.2)
	await skip_dialog()
	var bt: Vector2i = main._bounty_tile(2)
	tp(bt.x, bt.y + 8)
	await wait(1.5)
	print("bounty spawned: ", main.bounty_enemy != null)
	if main.bounty_enemy:
		await shot("v04_bounty")
		var g2 := 0
		while is_instance_valid(main.bounty_enemy) and main.bounty_enemy != null and g2 < 600:
			g2 += 1
			Game.hp = Game.max_hp()
			var be: Node = main.bounty_enemy
			main.player.position = be.position + Vector2(0, 14)
			main.player.facing = Vector2.UP
			main.player.attack_cd = 0
			main.do_attack()
			await wait(0.03)
		print("bounty kill flag: ", Game.flags.get("wq_2_kill", false), " hits ", g2)
	await near_npc(w2)
	main.do_interact()
	await wait(0.2)
	await skip_dialog()
	print("bounty state: ", Game.flags.get("wq_2", 0))
	# --- houses in Hollerbrunn
	var doors := []
	for y in range(215, 250):
		for x in range(225, 260):
			if main.world.get_c(x, y) == "D":
				doors.append(Vector2i(x, y))
	print("doors: ", doors)
	for di in mini(doors.size(), 4):
		var dpos: Vector2i = doors[di]
		tp(dpos.x, dpos.y + 1, Vector2.UP)
		await wait(0.1)
		main.player.move(Vector2(0, -6))
		main.player.facing = Vector2.UP
		await wait(0.4)
		print("house ", di, ": ", main.map_name, " ", main.map_title(main.map_name), " npcs ", main.npcs.size())
		if main.map_name.begins_with("haus-"):
			await shot("v11_house_%d" % di)
			var r: Node = main.npcs[0]
			await near_npc(r)
			main.do_interact()
			await wait(0.2)
			print("  resident: ", r.display_name)
			await skip_dialog()
			await leave()
	# --- legendary items
	var lid := Items.roll_legendary(20, 1.0)
	print("legendary: ", lid, " -> ", Items.item_name(lid), " rarity ", Items.def(lid)["rarity"])
	Game.add_item(lid, 1, false)
	Game.add_item("leg:sonnenbrecher:20", 1, false)
	Game.equip["waffe"] = "leg:sonnenbrecher:20"
	# --- menus
	hud.open_menu("gear")
	await wait(0.5)
	await shot("v05_inventory_preview")
	hud.close_menu()
	hud.open_menu("quest")
	await wait(0.3)
	await shot("v06_quests")
	hud.close_menu()
	hud.open_menu("options")
	await wait(0.3)
	await shot("v07_options")
	hud.close_menu()
	Game.inv["erz"] = 20
	Game.inv["holz"] = 20
	hud.open_menu("craft", "", "", "anvil")
	await wait(0.3)
	await shot("v08_craft_anvil")
	hud.close_menu()
	print("craft basic anywhere: ", Game.craft("trank_klein") if Game.inv.get("kraeuter", 0) > 0 else "no herbs", " / ", Game.craft("pfeile"))
	# quality spread
	Game.skills["schmieden"] = 40.0
	var qs := []
	for i in 6:
		Game.inv["erz"] = 20
		Game.inv["holz"] = 20
		var msg := Game.craft("langschwert")
		qs.append(msg)
	print("craft rolls: ", qs)
	# specials
	Game.skills["schwert"] = 80.0
	for s in range(3):
		var sp := Game.cycle_special()
		main.player.special_cd.clear()
		main.do_special()
		await wait(0.4)
		print("special ", sp)
	await shot("v09_special")
	# --- final boss with legendary chance
	Game.flags["regions_open"] = 30
	main.update_locks()
	await enter("dg_7")
	await wait(0.5)
	await skip_dialog()
	print("boss: ", main.boss.variant if main.boss else "none")
	await kill_boss()
	await skip_dialog()
	await shot("v10_boss_dead")
	var legs := 0
	for k in Game.inv:
		if str(k).begins_with("leg:"):
			legs += 1
	print("legendaries in bag: ", legs)
	print("AUTOTEST DONE")
	get_tree().quit()
