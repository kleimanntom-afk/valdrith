extends SceneTree

func aabb_of(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var stack := [[n, xf]]
	while not stack.is_empty():
		var it = stack.pop_back()
		var node: Node = it[0]
		var t: Transform3D = it[1]
		if node is Node3D:
			t = t * node.transform
		if node is MeshInstance3D and node.mesh:
			var a: AABB = t * node.mesh.get_aabb()
			out = a if first else out.merge(a)
			first = false
		for c in node.get_children():
			stack.append([c, t])
	return out

func _init() -> void:
	for p in OS.get_cmdline_user_args():
		var sc: PackedScene = load(p)
		var n := sc.instantiate()
		var meshes := []
		for c in n.find_children("*", "MeshInstance3D", true, false):
			meshes.append(c.name)
		print(p.get_file(), " aabb=", aabb_of(n, Transform3D()), " meshes=", meshes)
		var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
		if ap and p.contains("Knight") or p.contains("Skeleton_Warrior"):
			print("  anims: ", ap.get_animation_list())
		n.free()
	quit()
