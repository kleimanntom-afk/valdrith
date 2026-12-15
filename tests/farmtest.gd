extends "res://tests/progtest.gd"
## Farm. `-- --test=farmtest`
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("world", "start")
	go()


func face_tile(t: Vector2i) -> void:
	main.player.position = Vector2((t.x + 0.5) * 16.0, (t.y + 1.5) * 16.0)
	main.player.facing = Vector2.UP


func go() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	Game.inv["gold"] = 50000
	Game.flags["home_owned"] = true
	main.home_interact(main.home_door())
	await wait(1.0)
	await skip_dialog()
	print("map ", main.map_name, " guards? ", main.npcs.size())
	# till, plant, water plot 0 row
	var r: Rect2i = Farm.PLOTS[0]
	Game.inv["saat_ruebe"] = 10
	for row in [r.position.y, r.position.y + 1]:
		var t := Vector2i(r.position.x + 1, row)
		face_tile(t)
		main.do_interact()
		main.do_interact()
		main.do_interact()
	print("till ", Farm.data()["till"].size(), " crops ", Farm.data()["crop"].size())
	print(Farm.build(main, "stall"), " / ", Farm.build(main, "huehner"), " / ", Farm.build(main, "glashaus"))
	print(Farm.buy_animal("huhn"), Farm.buy_animal("huhn"), Farm.buy_animal("kuh"), Farm.buy_animal("schaf"))
	main.refresh_farm_animals()
	print(Farm.buy_plot(1))
	main.view.refresh_farm()
	# greenhouse bed
	Game.inv["saat_mondblume"] = 5
	Farm.data()["seed"] = "saat_mondblume"
	face_tile(Vector2i(Farm.GH_PLOT.position.x + 1, Farm.GH_PLOT.position.y))
	main.do_interact()
	main.do_interact()
	print("gh crops ", Farm.data()["crop"].size())
	# days pass (rain off)
	Game.inv["futter"] = 10
	for a in Farm.data()["animals"]:
		Farm.animal_action(a)
	for i in 2:
		Farm.new_day(main)
		for k in Farm.data()["till"]:
			Farm.data()["till"][k] = 2
	print("day ", Farm.day(), " ", Farm.status_line())
	var ripe := 0
	for k in Farm.data()["crop"]:
		if Farm.ripe(Farm.data()["crop"][k]):
			ripe += 1
	print("ripe ", ripe)
	print(Farm.animal_action(Farm.data()["animals"][0]))
	main.view.refresh_farm()
	main.player.position = Vector2(23 * 16.0, 13 * 16.0)
	await wait(1.5)
	await shot("farm1")
	main.player.position = Vector2(10 * 16.0, 12 * 16.0)
	await wait(1.0)
	await shot("farm2")
	main.player.position = Vector2(40 * 16.0, 9 * 16.0)
	await wait(1.0)
	await shot("farm2b")
	# harvest
	face_tile(Vector2i(r.position.x + 1, r.position.y))
	main.do_interact()
	print("ruebe ", Game.inv.get("ruebe", 0))
	for i in 4:
		Farm.new_day(main)
		for k in Farm.data()["till"]:
			Farm.data()["till"][k] = 2
	main.view.refresh_farm()
	main.player.position = Vector2(40 * 16.0, 14 * 16.0)
	await wait(1.0)
	await shot("farm3")
	hud.open_menu("hof")
	await wait(0.5)
	await shot("farm_menu")
	hud.close_menu()
	# into the farmhouse and back
	main.player.position = Vector2((Farm.DOOR.x + 0.5) * 16.0, (Farm.DOOR.y + 1.6) * 16.0)
	main.player.facing = Vector2.UP
	main.on_trigger = false
	await wait(0.5)
	print("in house ", main.map_name)
	await skip_dialog()
	get_tree().quit()
