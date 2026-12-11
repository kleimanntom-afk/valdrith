extends Node3D
## Look test for the 3D dark-fantasy style.

func inst(path: String, pos: Vector3, rot_y := 0.0, s := 1.0) -> Node3D:
	var n: Node3D = load(path).instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * s
	add_child(n)
	return n


func find_anim(n: Node) -> AnimationPlayer:
	for c in n.get_children():
		if c is AnimationPlayer:
			return c
		var r := find_anim(c)
		if r:
			return r
	return null


func show_only(n: Node, hide_names: Array) -> void:
	for c in n.get_children():
		if c is Node3D and c.name in hide_names:
			c.visible = false
		show_only(c, hide_names)


func _ready() -> void:
	# --- environment
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.6)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.fog_enabled = true
	env.fog_light_color = Color(0.32, 0.38, 0.5)
	env.fog_density = 0.03
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.3
	env.adjustment_saturation = 0.55
	env.adjustment_brightness = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.72, 0.8, 1.0)
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.rotation_degrees = Vector3(-52, 35, 0)
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	# --- ground
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	ground.mesh = pm
	var sh := Shader.new()
	sh.code = """shader_type spatial;
uniform sampler2D noise_tex : repeat_enable;
void fragment() {
	vec2 uv = UV * 8.0;
	float n = texture(noise_tex, uv * 0.25).r;
	float n2 = texture(noise_tex, uv * 1.9).r;
	vec3 snow = vec3(0.62, 0.66, 0.72);
	vec3 dirt = vec3(0.13, 0.115, 0.105);
	float m = smoothstep(0.40, 0.62, n + (n2 - 0.5) * 0.3);
	ALBEDO = mix(dirt, snow, m) * (0.85 + n2 * 0.25);
	ROUGHNESS = mix(0.95, 0.65, m);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.width = 256
	nt.height = 256
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	nt.noise = fn
	mat.set_shader_parameter("noise_tex", nt)
	ground.material_override = mat
	add_child(ground)
	# --- broken plank floor
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 14:
		var p := Vector3(rng.randf_range(-6, 8), 0.02 + i * 0.004, rng.randf_range(-8, 2))
		inst("res://assets/dungeon/floor_wood_large_dark.gltf.glb" if i % 3 else "res://assets/dungeon/floor_wood_large.gltf.glb", p, rng.randf_range(-0.5, 0.5) + 0.6, 1.0)
	# --- props
	for i in 9:
		inst("res://assets/halloween/fence.gltf", Vector3(-10 + i * 2.6, 0, -11), 0.0)
	inst("res://assets/halloween/fence_broken.gltf", Vector3(13.4, 0, -11), 0.2)
	for p in [Vector3(-9, 0, -6), Vector3(10, 0, -3), Vector3(-12, 0, 4), Vector3(12, 0, 7)]:
		inst("res://assets/halloween/tree_dead_large.gltf", p, rng.randf() * TAU, 1.6)
	inst("res://assets/halloween/tree_dead_medium.gltf", Vector3(4, 0, -12), 0.5, 1.5)
	inst("res://assets/buildings/building_destroyed.gltf", Vector3(-7, 0, -14), 0.3, 3.0)
	inst("res://assets/halloween/grave_A.gltf", Vector3(-5, 0, 6), 0.2)
	inst("res://assets/halloween/gravestone.gltf", Vector3(-3, 0, 7), -0.3)
	inst("res://assets/halloween/grave_A_destroyed.gltf", Vector3(-7, 0, 8), 0.4)
	for p in [Vector3(6, 0, 4), Vector3(7.2, 0, 4.6), Vector3(6.4, 0, 5.8)]:
		inst("res://assets/dungeon/barrel_large.gltf.glb", p, rng.randf() * TAU)
	inst("res://assets/dungeon/crates_stacked.gltf.glb", Vector3(-4, 0, -5), 0.4)
	inst("res://assets/dungeon/rubble_half.gltf.glb", Vector3(4, 0, -6), 0.8, 0.6)
	inst("res://assets/dungeon/chest.glb", Vector3(-1.5, 0, -6.5), 0.3)
	for p in [Vector3(-2.5, 0, 1.5), Vector3(5, 0, -8)]:
		inst("res://assets/halloween/post_lantern.gltf", p, 0.0)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.3)
		l.light_energy = 4.0
		l.omni_range = 9.0
		l.shadow_enabled = true
		l.position = p + Vector3(0.3, 2.2, 0.3)
		add_child(l)
	# --- characters
	var knight := inst("res://assets/chars/Knight.glb", Vector3(0, 0, 0), 0.5)
	show_only(knight, ["1H_Sword_Offhand", "Badge_Shield", "Rectangle_Shield", "Spike_Shield", "2H_Sword"])
	var ap := find_anim(knight)
	if ap:
		ap.play("1H_Melee_Attack_Slice_Diagonal")
		ap.seek(0.35, true)
		ap.pause()
	for p in [Vector3(2.6, 0, -1.6), Vector3(-2.2, 0, -2.6)]:
		var sk := inst("res://assets/skel/Skeleton_Warrior.glb" if p.x > 0 else "res://assets/skel/Skeleton_Minion.glb", p, atan2(-p.x, -p.z) + PI)
		var sa := find_anim(sk)
		if sa:
			sa.play("2H_Melee_Idle" if p.x > 0 else "Unarmed_Idle")
	# --- camera
	var cam := Camera3D.new()
	cam.fov = 38
	cam.position = Vector3(0, 17, 14)
	add_child(cam)
	cam.look_at(Vector3(0, 0.8, -1.2))
	if OS.get_cmdline_user_args().has("--shot"):
		await get_tree().create_timer(1.5).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png("/tmp/look.png")
		get_tree().quit()
