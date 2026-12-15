extends "res://tests/progtest.gd"
## Torch light. `-- --test=torchtest`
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
	var c: Array = main.regions[0]["center"]
	tp(int(c[0]) + 20, int(c[1]) + 10)
	main.day_time = 0.8
	await wait(1.5)
	await shot("torch_night_off")
	Game.buffs["fackel"] = 180.0
	await wait(0.6)
	await shot("torch_night_on")
	main.load_map("dg_2", "stairs")
	await wait(1.0)
	await shot("torch_dungeon_on")
	Game.buffs.erase("fackel")
	await wait(0.5)
	await shot("torch_dungeon_off")
	get_tree().quit()
