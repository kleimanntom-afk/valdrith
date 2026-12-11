extends Node
var main: Node
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	run()
func snap(n: String) -> void:
	await get_tree().create_timer(0.4).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/g_%s.png" % n)
func run() -> void:
	Game.new_game()
	main.hud.title = false
	get_tree().paused = false
	main.player.position = Vector2(242 * 16 + 8, 236 * 16 + 8)
	await get_tree().create_timer(0.5).timeout
	var v: View3D = main.view
	var sets := [
		{"waffe": "kurzschwert", "bogen": "kurzbogen"},
		{"waffe": "kriegsaxt:1", "bogen": "kurzbogen", "ruestung": "kettenhemd:1", "helm": "eisenhelm", "schild": "rundschild"},
		{"waffe": "zauberstab:2", "bogen": "kurzbogen", "ruestung": "robe:2", "helm": "kapuze", "umhang": "umhang"},
		{"waffe": "zweihaender:4", "bogen": "kurzbogen", "ruestung": "plattenruestung:4", "helm": "visierhelm:4", "umhang": "umhang:4"},
		{"waffe": "frostklinge", "bogen": "kurzbogen", "ruestung": "schattenplatte", "helm": "visierhelm", "schild": "turmschild:3"},
		{"waffe": "dolch:2", "bogen": "kurzbogen", "ruestung": "lederwams:3", "helm": "kapuze"},
	]
	var i := 0
	for st in sets:
		Game.equip = st
		await get_tree().create_timer(0.3).timeout
		v.set_process(false)
		var pp := v.w3(main.player.position)
		v.cam.position = pp + Vector3(1.2, 1.6, 2.6)
		v.cam.look_at(pp + Vector3(0, 0.6, 0))
		await snap(str(i))
		v.set_process(true)
		i += 1
	get_tree().quit()
