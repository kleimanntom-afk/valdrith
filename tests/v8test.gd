extends "res://tests/progtest.gd"
## v0.8 checks: `-- --test=v8test`

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("world", "start")
	run8()

func run8() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	# factions
	Factions.add("liga", 320)
	Factions.add("garde", 750)
	print("ranks: liga ", Factions.rank("liga"), " garde ", Factions.rank("garde"), " title ", Factions.title())
	print("def bonus ", Game.defense(), " buy price trank ", Game.buy_price("trank"), " vs ", Items.price("trank"))
	Game.inv["gold"] = 5000
	hud.open_menu("rep")
	await wait(0.3)
	await shot("w01_rep")
	hud.close_menu()
	# weather
	for wt in ["regen", "nebel", "sturm", "sand"]:
		main.weather = wt
		main.weather_t = 999
		await wait(1.2)
		await shot("w02_weather_" + wt)
	main.weather = "klar"
	main.day_time = 0.75
	await wait(1.0)
	print("night: ", main.is_night())
	await shot("w03_night")
	main.day_time = 0.2
	# fishing: find water near Hollerbrunn
	var best := Vector2i(-1, -1)
	for r in range(2, 60):
		for a in 36:
			var x := 242 + int(cos(TAU * a / 36.0) * r)
			var y := 234 + int(sin(TAU * a / 36.0) * r)
			if main.world.get_c(x, y) == "~" and not main.world.is_solid(x, y + 1) and main.world.get_c(x, y + 1) != "~" and not main.world.is_locked(x, y + 1):
				best = Vector2i(x, y)
				break
		if best.x >= 0:
			break
	print("water at ", best)
	Game.inv["holz"] = 5
	Game.inv["felle"] = 5
	print(Game.craft("angel"))
	var caught := 0
	for i in 6:
		tp(best.x, best.y + 1, Vector2.UP)
		await wait(0.2)
		main.do_interact()
		var g := 0
		while not main.fishing.is_empty() and main.fishing["state"] == "wait" and g < 200:
			g += 1
			await wait(0.05)
		if i == 0:
			await shot("w04_fishing")
		main.do_interact()
		await wait(0.1)
	var fish := []
	for k in ["forelle", "aal", "eisfisch", "goldkarpfen", "schattenfisch", "riesenhecht"]:
		if int(Game.inv.get(k, 0)) > 0:
			fish.append("%s x%d" % [k, Game.inv[k]])
	print("fish: ", fish, " angeln ", Game.skills["angeln"])
	# cooking at the campfire
	Game.inv["forelle"] = int(Game.inv.get("forelle", 0)) + 2
	hud.open_menu("craft", "", "", "fire")
	await wait(0.3)
	await shot("w05_cook")
	hud.close_menu()
	print(Game.craft("bratfisch"))
	print(Game.use_item("bratfisch"), " buffs ", Game.buffs.keys())
	# invasion
	Game.flags["regions_open"] = 4
	Game.flags["rift_0"] = true
	Game.flags["rift_1"] = true
	main.update_locks()
	main.invasion_t = 0.0
	var rp: Array = main.regions[1]["rift"]
	tp(int(rp[0]) + 30, int(rp[1]))
	await wait(1.5)
	print("invasion: ", main.invasion)
	if not main.invasion.is_empty():
		var ik: int = main.invasion["k"]
		var ip: Array = main.regions[ik]["rift"]
		tp(int(ip[0]), int(ip[1]) + 4)
		await wait(1.0)
		await shot("w06_invasion")
		var g2 := 0
		while not main.invasion.is_empty() and g2 < 1500:
			g2 += 1
			Game.hp = Game.max_hp()
			var es: Array = main.invasion.get("alive", [])
			var tgt: Node = null
			for e in es:
				if is_instance_valid(e):
					tgt = e
					break
			if tgt:
				main.player.position = tgt.position + Vector2(0, 12)
				main.player.facing = Vector2.UP
				main.player.attack_cd = 0
				main.do_attack()
			await wait(0.03)
		print("invasion done after ", g2, " rep garde ", Factions.rep("garde"))
		await shot("w07_invasion_won")
	print("AUTOTEST DONE")
	get_tree().quit()
