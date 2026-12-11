extends SceneTree
func _init() -> void:
	var n: Node = load("res://assets/chars/Knight.glb").instantiate()
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var names := []
	for i in sk.get_bone_count():
		names.append(sk.get_bone_name(i))
	print(names)
	for mi in n.find_children("*", "", true, false):
		if mi is BoneAttachment3D:
			print("BA ", mi.name, " ", mi.bone_name, " children ", mi.get_children())
	quit()
