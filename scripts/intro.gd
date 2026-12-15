class_name Intro
extends Control
## Opening cinematic (~42 s): the Weltenherz shatters in its own small 3D scene, then the camera of the
## real world flies along a rift veil and over Hollerbrunn down to the hero. Tap / any key skips.

signal finished

const LEN := 42.0
## [start, end, text] story captions (seconds)
const CAPTIONS := [
	[1.5, 6.5, "Einst schlug im Herzen von Aetheria das Weltenherz."],
	[7.0, 11.8, "Sein Licht hielt die Welt zusammen: Götter, Völker und Land."],
	[12.3, 16.7, "Doch der Kult des Abgrunds zerschlug es in fünf Splitter."],
	[18.0, 25.0, "Risse brachen auf, und aus ihnen kroch das Grauen."],
	[26.0, 32.5, "Nur in Hollerbrunn glimmt noch Hoffnung."],
	[33.5, 40.5, "Die Splitter warten. Dein Weg beginnt."],
]
const SHATTER_T := 12.4
const WORLD_T := 16.8

var main: Node
var t := 0.0
var done := false
var first_time := true

# heart scene
var sv: SubViewport
var tex: TextureRect
var hcam: Camera3D
var crystal: Node3D
var core_light: OmniLight3D
var shards: Array = []
var motes: CPUParticles3D
var fg: Control

# world part
var veil_a := Vector3.ZERO
var veil_b := Vector3.ZERO
var has_veil := false
var town := Vector3.ZERO
var hero := Vector3.ZERO
var spawned: Array = []
var _day := 0.0
var _world_on := false
var _vo: AudioStreamPlayer
var _vo_next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_heart()
	fg = Control.new()
	fg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fg)
	fg.draw.connect(_draw_fg)
	_plan_world()
	main.hud.visible = false
	main.overlay.visible = false
	_day = main.day_time
	Game.play_music("title")
	_vo = AudioStreamPlayer.new()
	_vo.process_mode = Node.PROCESS_MODE_ALWAYS
	_vo.volume_db = 2.0
	add_child(_vo)


# ------------------------------------------------------------------ heart scene
func _build_heart() -> void:
	tex = TextureRect.new()
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tex)
	sv = SubViewport.new()
	var ws := DisplayServer.window_get_size()
	var k := 1.0 if Game.gfx >= 1 else 0.6
	sv.size = Vector2i(maxi(320, roundi(ws.x * k)), maxi(180, roundi(ws.y * k)))
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_2X if Game.gfx >= 1 else Viewport.MSAA_DISABLED
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	tex.texture = sv.get_texture()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.006, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.3, 0.55)
	env.ambient_light_energy = 0.5
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	hcam = Camera3D.new()
	hcam.fov = 40.0
	sv.add_child(hcam)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 40, 0)
	key.light_color = Color(0.8, 0.75, 1.0)
	key.light_energy = 0.6
	sv.add_child(key)
	crystal = Node3D.new()
	sv.add_child(crystal)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.3, 0.95)
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.3, 1.0)
	mat.emission_energy_multiplier = 0.9
	mat.metallic = 0.5
	mat.roughness = 0.15
	for up in [1.0, -1.0]:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.75
		cm.height = 1.5 if up > 0.0 else 1.0
		cm.radial_segments = 6
		cm.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = mat
		mi.position.y = cm.height * 0.5 * up
		if up < 0.0:
			mi.rotation_degrees.x = 180.0
		crystal.add_child(mi)
	# a few smaller crystals around the heart
	for i in 6:
		var a := TAU * i / 6.0
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.0
		cm2.bottom_radius = 0.16
		cm2.height = 0.7
		cm2.radial_segments = 5
		var m2 := MeshInstance3D.new()
		m2.mesh = cm2
		m2.material_override = mat
		m2.position = Vector3(cos(a) * 1.5, sin(a * 2.0) * 0.25, sin(a) * 1.5)
		m2.rotation = Vector3(0.4 * sin(a), a, 0.3)
		crystal.add_child(m2)
	core_light = OmniLight3D.new()
	core_light.light_color = Color(0.7, 0.45, 1.0)
	core_light.light_energy = 3.0
	core_light.omni_range = 9.0
	sv.add_child(core_light)
	# floating motes
	motes = CPUParticles3D.new()
	motes.amount = 160 if Game.gfx >= 1 else 70
	motes.lifetime = 6.0
	motes.preprocess = 6.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 5.0
	motes.gravity = Vector3(0, 0.08, 0)
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.2
	motes.direction = Vector3(0, 1, 0)
	motes.spread = 180.0
	var qm := QuadMesh.new()
	qm.size = Vector2(0.05, 0.05)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.albedo_color = Color(0.8, 0.6, 1.0, 0.8)
	qm.material = pm
	motes.mesh = qm
	sv.add_child(motes)
	# ground ring (an old altar circle) far below
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.6
	tm.outer_radius = 2.75
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(0.9, 0.7, 0.35)
	ring.material_override = rm
	ring.position.y = -1.9
	crystal.add_child(ring)


func _shatter() -> void:
	crystal.visible = false
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.35, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.65, 0.35, 1.0)
	mat.emission_energy_multiplier = 1.0
	var n := 46 if Game.gfx >= 1 else 26
	for i in n:
		var big := i < 5
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.32 if big else randf_range(0.05, 0.14)
		cm.height = 0.9 if big else randf_range(0.12, 0.35)
		cm.radial_segments = 5 if big else 3
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = mat
		mi.position = Vector3(randf_range(-0.3, 0.3), randf_range(-0.4, 0.6), randf_range(-0.3, 0.3))
		sv.add_child(mi)
		var dir: Vector3
		if big:
			# the five shards fly out in a star, towards the camera's edges
			var a := TAU * i / 5.0 + 0.3
			dir = Vector3(cos(a), 0.35 + 0.25 * sin(a * 3.0), sin(a)).normalized() * 3.2
			var sl := OmniLight3D.new()
			sl.light_color = Color(0.75, 0.5, 1.0)
			sl.light_energy = 1.6
			sl.omni_range = 2.5
			mi.add_child(sl)
		else:
			dir = Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized() * randf_range(2.0, 6.0)
		shards.append({"n": mi, "v": dir, "spin": Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))})
	Game.play_sfx("explode", 0.0)
	Game.play_sfx("roar", 0.0)


# ------------------------------------------------------------------ world part
func _plan_world() -> void:
	var pp: Vector2i = main.world.tile_at(main.player.position)
	hero = Vector3(pp.x + 0.5, 0.0, pp.y + 0.5)
	town = hero
	for tw in main.wdata["towns"]:
		if tw["name"] == "Hollerbrunn":
			town = Vector3(float(tw["x"]) + float(tw["w"]) * 0.5, 0.0, float(tw["y"]) + float(tw["h"]) * 0.5)
	if main.map_name != "world":
		return
	# nearest sealed border (veil) to the hero, searched on a coarse ring
	var rb: PackedByteArray = main.region_bytes
	var w: int = main.world.w
	var n_open: int = main.regions_open()
	if n_open >= main.regions.size() or rb.is_empty():
		return
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for y in range(maxi(1, pp.y - 90), mini(main.world.h - 1, pp.y + 90), 2):
		for x in range(maxi(1, pp.x - 90), mini(w - 1, pp.x + 90), 2):
			if rb[y * w + x] >= n_open and (rb[y * w + x - 2] < n_open or rb[y * w + x + 2] < n_open):
				var d := Vector2(x - pp.x, y - pp.y).length_squared()
				if d < bd:
					bd = d
					best = Vector2i(x, y)
	if best.x < 0:
		return
	has_veil = true
	# the border runs roughly perpendicular to the way back to the hero
	var to_hero := Vector2(pp - best).normalized()
	var side := Vector2(-to_hero.y, to_hero.x)
	var inside := Vector2(best) + to_hero * 4.0
	veil_a = Vector3(inside.x - side.x * 9.0, 0.0, inside.y - side.y * 9.0)
	veil_b = Vector3(inside.x + side.x * 9.0, 0.0, inside.y + side.y * 9.0)
	# a few monsters guarding the rift (cosmetic, removed afterwards)
	var kinds := ["barbar", "knochenritter", "harpyie", "phantom"]
	for i in kinds.size():
		var p := Vector2(best) + to_hero * (5.0 + (i % 2) * 2.0) + side * (-4.5 + i * 3.0)
		var e: Node = main.spawn_enemy(kinds[i], p * 16.0, 1, "")
		if e:
			e.cfg["aggro"] = 0.0
			spawned.append(e)


func _ground(p: Vector3) -> Vector3:
	var v = main.view
	return Vector3(p.x, v.ground_h(p.x, p.z), p.z)


## Camera for the world shots: returns [eye, look_at].
func _world_cam(tt: float) -> Array:
	if tt < 25.5 and has_veil:
		var u := smoothstep(WORLD_T, 25.5, tt)
		var f := _ground(veil_a.lerp(veil_b, u))
		var back := (hero - f).normalized()
		return [f + back * 7.0 + Vector3(0, 3.2, 0), f - back * 4.0 + Vector3(0, 1.2, 0)]
	if tt < 25.5:
		var u0 := smoothstep(WORLD_T, 25.5, tt)
		var c0 := _ground(town)
		var a0 := lerpf(-0.6, 0.4, u0)
		return [c0 + Vector3(sin(a0) * 26.0, 14.0, cos(a0) * 26.0), c0]
	if tt < 33.0:
		var u1 := smoothstep(25.5, 33.0, tt)
		var c := _ground(town)
		var a := lerpf(0.9, 2.4, u1)
		var r := lerpf(24.0, 15.0, u1)
		return [c + Vector3(sin(a) * r, lerpf(15.0, 9.0, u1), cos(a) * r), c + Vector3(0, 0.5, 0)]
	var u2 := smoothstep(33.0, 40.0, tt)
	var h := _ground(hero)
	var c2 := _ground(town)
	var start: Vector3 = c2 + Vector3(sin(2.4) * 15.0, 9.0, cos(2.4) * 15.0)
	var end: Vector3 = h + main.view.CAM_OFFSET
	return [start.lerp(end, u2), c2.lerp(h + Vector3(0, 0.6, 0), u2)]


func _focus_for(tt: float) -> Vector3:
	if tt < 25.5 and has_veil:
		return veil_a.lerp(veil_b, smoothstep(WORLD_T, 25.5, tt))
	if tt < 33.0:
		return town
	return town.lerp(hero, smoothstep(33.0, 40.0, tt))


func _start_world() -> void:
	_world_on = true
	tex.visible = false
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var v = main.view
	v.cine = true
	v.cine_focus = _focus_for(t)
	v.cam_target = v.cine_focus
	v._update_chunks(true)
	main.day_time = 0.64


# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	if done:
		return
	t += delta
	# narration: a dark male voice reads each caption as it appears
	if _vo_next < CAPTIONS.size() and t >= float(CAPTIONS[_vo_next][0]):
		var path := "res://audio/intro_vo_%d.ogg" % (_vo_next + 1)
		if ResourceLoader.exists(path):
			_vo.stream = load(path)
			_vo.play()
		_vo_next += 1
	if t < WORLD_T:
		var a := t * 0.25
		var dist := lerpf(8.5, 6.2, clampf(t / SHATTER_T, 0.0, 1.0))
		hcam.position = Vector3(sin(a) * dist, 2.2 + 0.4 * sin(t * 0.5), cos(a) * dist)
		if t > SHATTER_T:
			hcam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.08 * maxf(0.0, 1.0 - (t - SHATTER_T))
		hcam.look_at(Vector3(0, -0.6, 0), Vector3.UP)
		crystal.rotation.y = t * 0.6
		crystal.position.y = sin(t * 1.3) * 0.12
		var pulse := 0.5 + 0.5 * sin(t * 2.6)
		core_light.light_energy = (1.2 + pulse * 1.0) * (1.0 + 2.5 * smoothstep(SHATTER_T - 1.5, SHATTER_T, t))
		if t > SHATTER_T and shards.is_empty():
			_shatter()
		for s in shards:
			var n: MeshInstance3D = s["n"]
			n.position += (s["v"] as Vector3) * delta
			s["v"] = (s["v"] as Vector3) * (1.0 - 0.35 * delta)
			n.rotation += (s["spin"] as Vector3) * delta
		if t > SHATTER_T:
			core_light.light_energy = maxf(0.0, 8.0 * (1.0 - (t - SHATTER_T) / 1.5))
	else:
		if not _world_on:
			_start_world()
		var v = main.view
		v.cine_focus = _focus_for(t)
		var ce: Array = _world_cam(t)
		v.cine_eye = ce[0]
		v.cine_look = ce[1]
		main.day_time = lerpf(0.64, 0.58, smoothstep(WORLD_T, LEN, t))
	fg.queue_redraw()
	if t >= LEN:
		finish()


func _draw_fg() -> void:
	var s := fg.size
	# letterbox bars
	var bar := s.y * 0.11
	if t > LEN - 2.0:
		bar *= clampf((LEN - t) / 2.0, 0.0, 1.0)
	fg.draw_rect(Rect2(0, 0, s.x, bar), Color.BLACK)
	fg.draw_rect(Rect2(0, s.y - bar, s.x, bar), Color.BLACK)
	# fades: in from black, white flash at the shatter, black dip into the world, out at the end
	var fade := 1.0 - clampf(t / 1.5, 0.0, 1.0)
	if t > WORLD_T - 0.8 and t < WORLD_T + 1.2:
		fade = maxf(fade, 1.0 - absf(t - WORLD_T) / (0.8 if t < WORLD_T else 1.2))
	if fade > 0.0:
		fg.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, fade))
	if t > SHATTER_T and t < SHATTER_T + 0.9:
		fg.draw_rect(Rect2(Vector2.ZERO, s), Color(1, 0.92, 1, 0.85 * (1.0 - (t - SHATTER_T) / 0.9)))
	# logo over the heart
	var tf := Ui.title_font()
	if t > 3.0 and t < 11.8:
		var la := clampf((t - 3.0) / 1.5, 0.0, 1.0) * clampf((11.8 - t) / 1.0, 0.0, 1.0)
		var tw := tf.get_string_size("VALDRITH", HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		fg.draw_string_outline(tf, Vector2((s.x - tw) / 2.0, bar + 34), "VALDRITH", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 5, Color(0, 0, 0, 0.6 * la))
		fg.draw_string(tf, Vector2((s.x - tw) / 2.0, bar + 34), "VALDRITH", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(Ui.GOLD.r, Ui.GOLD.g, Ui.GOLD.b, la))
	# captions
	var bf := Ui.body_font()
	for c in CAPTIONS:
		if t >= float(c[0]) and t <= float(c[1]):
			var ca := clampf((t - float(c[0])) / 0.8, 0.0, 1.0) * clampf((float(c[1]) - t) / 0.8, 0.0, 1.0)
			var txt: String = c[2]
			var fs := 12
			var w := bf.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var y := s.y - bar - 14.0
			fg.draw_string_outline(bf, Vector2((s.x - w) / 2.0, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.85 * ca))
			fg.draw_string(bf, Vector2((s.x - w) / 2.0, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.92, 0.85, ca))
	# skip hint
	if t > 1.0:
		var hint := "Tippen zum Überspringen"
		var hw := bf.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		fg.draw_string(bf, Vector2(s.x - hw - 8, s.y - 6), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 1, 1, 0.45))


func _gui_input(ev: InputEvent) -> void:
	if t < 0.6 or done:
		return
	if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
		accept_event()
		finish()


func _unhandled_input(ev: InputEvent) -> void:
	if t < 0.6 or done:
		return
	if (ev is InputEventKey and ev.pressed and not ev.echo) or (ev is InputEventJoypadButton and ev.pressed):
		get_viewport().set_input_as_handled()
		finish()


func finish() -> void:
	if done:
		return
	done = true
	if _vo:
		_vo.stop()
	for e in spawned:
		if is_instance_valid(e):
			e.queue_free()
	var v = main.view
	v.cine = false
	v.cam_target = v.w3(main.player.position)
	main.day_time = _day
	main.hud.visible = true
	main.overlay.visible = true
	Game.intro_seen = true
	Game.save_settings()
	finished.emit()
	queue_free()
