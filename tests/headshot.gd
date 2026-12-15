extends Node3D
func _ready() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(3.0, 1.9, 4.2)
	add_child(cam)
	cam.look_at(Vector3(3.0, 1.75, 0), Vector3.UP)
	cam.fov = 40
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-30, 20, 0)
	add_child(l)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.3, 0.3, 0.35)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6
	we.environment = env
	add_child(we)
	var i := 0
	for p in ["Rogue", "Barbarian", "Knight", "Mage", "Rogue_Hooded"]:
		for rot in [0.0, PI * 0.5]:
			var n: Node3D = load("res://assets/chars/%s.glb" % p).instantiate()
			n.position = Vector3(i * 0.68, 0, 0)
			n.scale = Vector3.ONE * 0.55
			n.rotation.y = rot
			add_child(n)
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				if not str(mi.name).contains("Head"):
					mi.visible = false
				elif OS.get_environment("PV") != "":
					var t: String = {"Rogue": "rogue", "Rogue_Hooded": "rogue", "Barbarian": "barbarian", "Knight": "knight", "Mage": "mage"}[p]
					var img := Image.load_from_file("/tmp/headwork/pv_%s.png" % t)
					var md: StandardMaterial3D = (mi as MeshInstance3D).mesh.surface_get_material(0).duplicate()
					md.albedo_texture = ImageTexture.create_from_image(img)
					(mi as MeshInstance3D).material_override = md
			i += 1
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/shots/heads.png")
	get_tree().quit()
