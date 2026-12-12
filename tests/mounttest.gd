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
	Game.inv["zuegel"] = 1
	tp(250, 236, Vector2.RIGHT)
	main.toggle_mount()
	await wait(1.0)
	await shot("m01_right")
	main.player.facing = Vector2.DOWN
	await wait(1.0)
	await shot("m02_down")
	get_tree().quit()
