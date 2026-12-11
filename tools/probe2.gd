extends SceneTree
func _init() -> void:
	for p in ["res://assets/buildings/building_home_A_blue.gltf", "res://assets/nature/tree_single_A.gltf", "res://assets/nature/rock_single_C.gltf"]:
		var n: Node = load(p).instantiate()
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi
			print(p.get_file(), " ", m.name, " surfaces=", m.mesh.get_surface_count(), " mat0=", m.mesh.surface_get_material(0), " active=", m.get_active_material(0), " override=", m.get_surface_override_material(0))
			var mat = m.get_active_material(0)
			if mat is BaseMaterial3D:
				print("   albedo ", mat.albedo_color, " tex ", mat.albedo_texture, " transp ", mat.transparency, " cull ", mat.cull_mode)
		n.free()
	quit()
