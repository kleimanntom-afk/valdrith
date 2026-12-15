extends "res://tests/progtest.gd"
## Intro cinematic. `-- --test=introtest`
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
	Game.set_gfx(int(OS.get_environment("GFX")) if OS.get_environment("GFX") != "" else 2)
	main.play_intro(true)
	var it: Intro = null
	for c in main.find_children("*", "Control", true, false):
		if c is Intro:
			it = c
	for at in [4.5, 9.0, 13.0, 14.5, 19.0, 23.0, 28.0, 31.0, 36.0, 39.5]:
		while is_instance_valid(it) and it.t < at:
			await get_tree().process_frame
		if not is_instance_valid(it):
			print("intro gone before ", at)
			break
		print("t ", at, " cam ", main.view.cam.global_position, " chunks ", main.view.chunks.size(), " veil ", it.has_veil)
		await shot("intro_%02d" % int(at * 10))
	while is_instance_valid(it):
		await get_tree().process_frame
	await wait(0.3)
	print("after: title ", hud.title, " hud ", hud.visible, " cine ", main.view.cine, " intro_seen ", Game.intro_seen, " enemies ", main.get_enemies().size())
	await shot("intro_end")
	get_tree().quit()
