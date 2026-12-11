extends Node
## Visual check of the 3D view at several places. `-- --test=viewtest`
var main: Node
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	run()
func snap(n: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/v_%s.png" % n)
func go(tx: int, ty: int) -> void:
	main.player.position = Vector2(tx * 16 + 8, ty * 16 + 8)
	main.view.cam_target = main.view.w3(main.player.position)
	await get_tree().create_timer(1.5).timeout
func run() -> void:
	Game.new_game()
	await get_tree().create_timer(0.3).timeout
	main.hud.title = false
	get_tree().paused = false
	var spots: Array = [["village", 242, 236], ["north", 259, 78], ["forest", 300, 200], ["desert", 259, 448], ["moor", 240, 262], ["mountain", 285, 213]]
	for s in spots:
		var t := Vector2i(s[1], s[2])
		var g := 0
		while main.world.is_solid(t.x, t.y) and g < 50:
			t += Vector2i(1, 0)
			g += 1
		await go(t.x, t.y)
		await snap(s[0])
	main.load_map("dg_2", "stairs")
	await get_tree().create_timer(1.5).timeout
	await snap("cave")
	main.load_map("dungeon", "stairs")
	await get_tree().create_timer(1.5).timeout
	await snap("crypt")
	get_tree().quit()
