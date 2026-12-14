extends "res://tests/progtest.gd"
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	Game.new_game()
	main.load_map("world", "start")
	go()
func go() -> void:
	await wait(0.5)
	await tap(Vector2(240, 135))
	await wait(0.5)
	await skip_dialog()
	Game.flags["home_offer"] = true
	Game.flags["regions_open"] = 30
	main.update_locks()
	var ok := 0
	var tot := 0
	for town in main.wdata["towns"]:
		if main.map_name != "world":
			main.load_map("world", "start")
			await wait(0.2)
		var doors := []
		for y in range(int(town["y"]), int(town["y"]) + int(town["h"])):
			for x in range(int(town["x"]), int(town["x"]) + int(town["w"])):
				if main.world.get_c(x, y) == "D":
					doors.append(Vector2i(x, y))
		for d in doors:
			for off in [-2, 0, 2]:
				if main.map_name != "world":
					main.load_map("world", "start")
					await wait(0.2)
				tp(d.x + off, d.y + 2, Vector2.UP)
				await wait(0.1)
				var res := "-"
				for i in 30:
					main.player.facing = Vector2.UP
					main.player.move(Vector2(0, -2))
					main._check_tile_under_player()
					await wait(0.02)
					if main.map_name != "world":
						res = main.map_name
						break
				tot += 1
				if res != "-" or d == main.home_door():
					ok += 1
				else:
					print("FAIL ", town["name"], " door ", d, " off ", off, " at ", main.world.tile_at(main.player.position))
		print(town["name"], " doors ", doors.size())
	print("entered ", ok, "/", tot)
	get_tree().quit()
