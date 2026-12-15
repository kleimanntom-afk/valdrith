extends Node
func _ready() -> void:
	for p in ["Rogue", "Barbarian", "Knight", "Mage", "Rogue_Hooded"]:
		var n: Node3D = load("res://assets/chars/%s.glb" % p).instantiate()
		add_child(n)
		var names := []
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi
			if str(m.name).contains("Head"): names.append("%s %s %s" % [m.name, str(m.get_aabb().position.snapped(Vector3.ONE * 0.01)), str(m.get_aabb().size.snapped(Vector3.ONE * 0.01))])
		print(p, ": ", names)
		for b in n.find_children("*", "BoneAttachment3D", true, false):
			if str(b.name) == "head":
				print("  head at ", (b as Node3D).global_position)
	get_tree().quit()
