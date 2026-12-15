class_name View3D
extends Node3D
## 3D presentation layer. The game simulation stays 2D (pixels, 16 px per tile);
## this node mirrors it in 3D: 1 tile = 1 unit, 2D (x, y) -> 3D (x, z).

const CH := 16
## Visible ground around the camera target per quality: [half width, ahead (north), behind].
const VIEW_EXT := [[18.0, 13.0, 9.0], [22.0, 17.0, 11.0], [40.0, 40.0, 40.0]]
## Distance (tiles) beyond which static town/progress objects are hidden, per quality.
const CULL_R := [34.0, 46.0, 60.0]
const PX := 1.0 / 16.0
const CAM_OFFSET := Vector3(0, 12.5, 8.6)

var main: Node
var world: World
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var water: MeshInstance3D
var player_light: OmniLight3D
var static_root: Node3D
var chunk_root: Node3D
var chunks := {}
var dirty := {}
var proxies := {}
var dying: Array = []
var scenes := {}
var libs := {}
var mats := {}
var noise := FastNoiseLite.new()
var indoor := false
var theme := ""
var cam_target := Vector3.ZERO
var night := 0.0
var flash_mat: StandardMaterial3D
var progress_root: Node3D
var rift_rings: Array = []
## Intro cinematic: when cine is on, the camera uses cine_eye/cine_look and chunks follow cine_focus.
var cine := false
var cine_focus := Vector3.ZERO
var cine_eye := Vector3(0, 10, 10)
var cine_look := Vector3.ZERO
const VEIL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
varying vec3 wp;
varying float vy;
void vertex() {
	vy = VERTEX.y;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float h = clamp((vy + 1.2) / 2.4, 0.0, 1.0);
	float wave = 0.5 + 0.5 * sin(TIME * 1.7 + wp.x * 1.3 + wp.z * 1.1 + h * 5.0);
	float shimmer = 0.5 + 0.5 * sin(TIME * 3.1 - h * 9.0 + wp.x * 0.7);
	vec3 col = mix(vec3(0.45, 0.12, 0.85), vec3(0.85, 0.45, 1.0), shimmer);
	ALBEDO = col;
	ALPHA = clamp(pow(1.0 - h, 1.4) * (0.25 + 0.35 * wave), 0.0, 0.75);
}
"""

const THEMES := {
	"crypt": {"floor": Color(0.3, 0.28, 0.32), "wall": Color(0.36, 0.34, 0.4), "amb": Color(0.35, 0.33, 0.5), "fog": Color(0.06, 0.05, 0.09)},
	"cave": {"floor": Color(0.3, 0.26, 0.21), "wall": Color(0.33, 0.28, 0.23), "amb": Color(0.45, 0.38, 0.32), "fog": Color(0.07, 0.05, 0.04)},
	"bog": {"floor": Color(0.22, 0.27, 0.2), "wall": Color(0.25, 0.32, 0.25), "amb": Color(0.3, 0.45, 0.35), "fog": Color(0.04, 0.08, 0.06)},
	"ice": {"floor": Color(0.36, 0.42, 0.5), "wall": Color(0.5, 0.6, 0.72), "amb": Color(0.4, 0.5, 0.7), "fog": Color(0.08, 0.1, 0.15)},
	"sand": {"floor": Color(0.38, 0.31, 0.21), "wall": Color(0.5, 0.42, 0.3), "amb": Color(0.55, 0.45, 0.32), "fog": Color(0.1, 0.07, 0.04)},
	"rift": {"floor": Color(0.22, 0.18, 0.3), "wall": Color(0.3, 0.24, 0.42), "amb": Color(0.45, 0.32, 0.65), "fog": Color(0.07, 0.03, 0.12)},
	"house": {"floor": Color(0.42, 0.3, 0.2), "wall": Color(0.55, 0.45, 0.36), "amb": Color(0.62, 0.5, 0.4), "fog": Color(0.09, 0.06, 0.04)},
}

const GROUND := {
	".": Color(0.2, 0.27, 0.13), "T": Color(0.15, 0.21, 0.1), "h": Color(0.2, 0.27, 0.13), "x": Color(0.2, 0.26, 0.13),
	"X": Color(0.2, 0.26, 0.13), "o": Color(0.24, 0.24, 0.22), "F": Color(0.2, 0.27, 0.13),
	"n": Color(0.66, 0.7, 0.77), "p": Color(0.58, 0.62, 0.68), "S": Color(0.56, 0.45, 0.3), "y": Color(0.56, 0.45, 0.3),
	"s": Color(0.5, 0.43, 0.31), "=": Color(0.3, 0.24, 0.17), ":": Color(0.3, 0.29, 0.28), "G": Color(0.3, 0.29, 0.28),
	"W": Color(0.3, 0.29, 0.28), ",": Color(0.17, 0.2, 0.12), "%": Color(0.12, 0.13, 0.09), "q": Color(0.1, 0.11, 0.08),
	"j": Color(0.15, 0.17, 0.1), "m": Color(0.17, 0.2, 0.12), "d": Color(0.17, 0.2, 0.12), "M": Color(0.27, 0.26, 0.25),
	"R": Color(0.3, 0.29, 0.28), "C": Color(0.22, 0.21, 0.2), "Q": Color(0.25, 0.25, 0.23), "~": Color(0.1, 0.12, 0.1),
	"b": Color(0.33, 0.24, 0.15), "H": Color(0.22, 0.19, 0.16), "I": Color(0.22, 0.19, 0.16), "r": Color(0.22, 0.19, 0.16),
	"D": Color(0.22, 0.19, 0.16), "Z": Color(0.3, 0.24, 0.17), "Y": Color(0.3, 0.24, 0.17),
	"u": Color(0.46, 0.31, 0.18), "+": Color(0.2, 0.12, 0.07),
}

# key -> [scene path, scale, tint]
const PROPS := {
	"tree_a": ["res://assets/nature/tree_single_A.gltf", 1.8, Color(0.7, 0.85, 0.65)],
	"tree_b": ["res://assets/nature/tree_single_B.gltf", 1.8, Color(0.65, 0.8, 0.6)],
	"trees": ["res://assets/nature/trees_A_small.gltf", 1.25, Color(0.65, 0.8, 0.6)],
	"pine": ["res://assets/halloween/tree_pine_yellow_large.gltf", 0.34, Color(0.32, 0.55, 0.45)],
	"dead": ["res://assets/halloween/tree_dead_medium.gltf", 0.45, Color(0.6, 0.55, 0.5)],
	"rock_c": ["res://assets/nature/rock_single_C.gltf", 3.2, Color(0.8, 0.78, 0.75)],
	"rock_d": ["res://assets/nature/rock_single_D.gltf", 3.2, Color(0.8, 0.78, 0.75)],
	"rock_e": ["res://assets/nature/rock_single_E.gltf", 3.2, Color(0.8, 0.78, 0.75)],
	"ore": ["res://assets/nature/rock_single_E.gltf", 2.6, Color(0.55, 0.7, 1.2)],
	"logs": ["res://assets/props/resource_lumber.gltf", 1.3, Color(1, 1, 1)],
	"stump": ["res://assets/nature/tree_single_A_cut.gltf", 1.8, Color(1, 1, 1)],
	"herb": ["res://assets/nature/waterplant_B.gltf", 3.5, Color(0.5, 0.7, 1.4)],
	"reeds": ["res://assets/nature/waterplant_A.gltf", 4.0, Color(0.7, 0.8, 0.5)],
	"fence": ["res://assets/buildings/fence_wood_straight.gltf", 0.9, Color(0.8, 0.7, 0.6)],
	"bench": ["res://assets/dungeon/table_medium_decorated_A.gltf.glb", 0.3, Color(1, 1, 1)],
	"brew": ["res://assets/dungeon/barrel_large_decorated.gltf.glb", 0.42, Color(1, 1, 1)],
	"pillar": ["res://assets/dungeon/pillar.gltf.glb", 0.45, Color(1, 1, 1)],
	"chest": ["res://assets/dungeon/chest.glb", 0.42, Color(1, 1, 1)],
	"chest_gold": ["res://assets/dungeon/chest_gold.glb", 0.42, Color(1, 1, 1)],
	"bones": ["res://assets/halloween/bone_A.gltf", 0.8, Color(1, 1, 1)],
	"skull": ["res://assets/halloween/skull.gltf", 0.8, Color(1, 1, 1)],
	"torch_m": ["res://assets/dungeon/torch_mounted.gltf.glb", 0.6, Color(1, 1, 1)],
	"stairs": ["res://assets/dungeon/stairs.gltf.glb", 0.2, Color(1, 1, 1)],
	"gravestone": ["res://assets/halloween/gravestone.gltf", 0.8, Color(1, 1, 1)],
	"bed": ["res://assets/dungeon/bed_decorated.gltf.glb", 0.42, Color(1, 1, 1)],
	"keg": ["res://assets/dungeon/keg_decorated.gltf.glb", 0.42, Color(1, 1, 1)],
	"table": ["res://assets/dungeon/table_medium_tablecloth_decorated_B.gltf.glb", 0.4, Color(1, 1, 1)],
	"shelf": ["res://assets/dungeon/shelf_small_candles.gltf.glb", 0.42, Color(1, 1, 1)],
	"stool": ["res://assets/dungeon/stool.gltf.glb", 0.42, Color(1, 1, 1)],
	"bottles": ["res://assets/dungeon/bottle_A_labeled_green.gltf.glb", 0.42, Color(1, 1, 1)],
}


func _ready() -> void:
	noise.seed = 7
	noise.frequency = 0.08
	flash_mat = StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.albedo_color = Color(1.0, 0.35, 0.3, 0.55)
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_setup_env()
	static_root = Node3D.new()
	add_child(static_root)
	chunk_root = Node3D.new()
	add_child(chunk_root)
	progress_root = Node3D.new()
	add_child(progress_root)
	_make_materials()
	apply_quality()
	Game.gfx_changed.connect(apply_quality)


# ------------------------------------------------------------------ setup
func _setup_env() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.46, 0.62)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.98
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.3, 0.36, 0.48)
	env.fog_density = 0.018
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.22
	env.adjustment_saturation = 0.68
	env.adjustment_brightness = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.92, 0.82)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 34.0
	sun.rotation_degrees = Vector3(-55, 30, 0)
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.5
	cam.far = 90.0
	add_child(cam)
	cam.current = true
	player_light = OmniLight3D.new()  # keep
	player_light.light_color = Color(1.0, 0.78, 0.5)
	player_light.omni_range = 7.0
	player_light.omni_attenuation = 1.4
	add_child(player_light)
	# water plane follows the camera
	water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(110, 110)
	pm.subdivide_depth = 0
	water.mesh = pm
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


func _noise_tex(freq: float, size := 256) -> NoiseTexture2D:
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.width = size
	nt.height = size
	var fn := FastNoiseLite.new()
	fn.frequency = freq
	fn.fractal_octaves = 4
	nt.noise = fn
	return nt


func _make_materials() -> void:
	var nt := _noise_tex(0.02)
	var g := Shader.new()
	g.code = """shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float snow_line = 2.4;
uniform vec3 rock_col = vec3(0.25, 0.24, 0.23);
varying vec3 wpos;
varying vec3 wnrm;
varying vec4 mats;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	mats = CUSTOM0;
}
void fragment() {
	float n = texture(noise_tex, wpos.xz * 0.045).r;
	float n2 = texture(noise_tex, wpos.xz * 0.55).r;
	float n3 = texture(noise_tex, wpos.xz * 2.3).r;
	float n4 = texture(noise_tex, wpos.xz * 7.0).r;
	vec3 base = COLOR.rgb;
	vec3 c = base * (0.72 + n * 0.45) * (0.86 + n2 * 0.22) * (0.92 + n3 * 0.14);
	float rough = 0.93;
	// grass: blades / clover speckles and warm-cold hue drift
	float g = mats.b;
	vec3 gc = c * (0.78 + n4 * 0.45);
	gc = mix(gc, gc * vec3(1.12, 1.05, 0.7), smoothstep(0.55, 0.75, n) * 0.6);
	gc *= 1.0 - smoothstep(0.62, 0.7, n3) * 0.25;
	c = mix(c, gc, g);
	// cobble: irregular stones with dark joints
	vec2 cp = wpos.xz * 2.4;
	cp.x += step(1.0, mod(floor(cp.y), 2.0)) * 0.5;
	vec2 cf = fract(cp) - 0.5;
	float stone = 1.0 - smoothstep(0.32, 0.47, max(abs(cf.x), abs(cf.y)) + (n4 - 0.5) * 0.12);
	vec3 cc = base * (0.75 + hash(floor(cp)) * 0.5) * mix(0.35, 1.0, stone) * (0.85 + n3 * 0.3);
	c = mix(c, cc, mats.r);
	// dirt: pebbles and ruts
	float peb = step(0.78, n4) * 0.35;
	vec3 dc = c * (0.85 + n3 * 0.3) * (1.0 - peb) + vec3(0.06, 0.05, 0.04) * peb * 2.0;
	c = mix(c, dc, mats.g);
	// wet mud: darker and glossy
	c = mix(c, c * 0.55, mats.a);
	rough = mix(rough, 0.25, mats.a);
	float slope = 1.0 - wnrm.y;
	vec3 rock = rock_col * (0.7 + n2 * 0.5) * (0.85 + n3 * 0.3) * (0.9 + n4 * 0.2);
	c = mix(c, rock, smoothstep(0.32, 0.55, slope));
	float snow = smoothstep(snow_line, snow_line + 0.5, wpos.y + n2 * 0.6) * (1.0 - smoothstep(0.55, 0.8, slope));
	c = mix(c, vec3(0.72, 0.76, 0.82) * (0.9 + n3 * 0.15), snow);
	ALBEDO = c;
	ROUGHNESS = rough - snow * 0.25;
	SPECULAR = 0.25 + mats.a * 0.3;
}"""
	var gm := ShaderMaterial.new()
	gm.shader = g
	gm.set_shader_parameter("noise_tex", nt)
	mats["ground"] = gm
	var w := Shader.new()
	w.code = """shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_opaque;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 deep = vec3(0.02, 0.06, 0.1);
uniform vec3 shallow = vec3(0.07, 0.15, 0.2);
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise_tex, wpos.xz * 0.06 + vec2(TIME * 0.012, TIME * 0.008)).r;
	float n2 = texture(noise_tex, wpos.xz * 0.21 - vec2(TIME * 0.02, -TIME * 0.015)).r;
	ALBEDO = mix(deep, shallow, n);
	ROUGHNESS = 0.06 + n2 * 0.08;
	SPECULAR = 0.8;
	NORMAL_MAP = normalize(vec3(n - 0.5, n2 - 0.5, 1.6)) * 0.5 + 0.5;
	ALPHA = 0.86;
}"""
	var wm := ShaderMaterial.new()
	wm.shader = w
	wm.set_shader_parameter("noise_tex", nt)
	mats["water"] = wm
	water.material_override = wm
	var ws := Shader.new()
	ws.code = """shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 col = vec3(0.35, 0.33, 0.38);
uniform float brick = 1.0;
varying vec3 wpos;
varying vec3 lnrm;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lnrm = NORMAL; }
void fragment() {
	vec2 uv = abs(lnrm.x) > 0.5 ? wpos.zy : (abs(lnrm.z) > 0.5 ? wpos.xy : wpos.xz);
	vec2 b = uv * vec2(2.0, 3.2);
	b.x += step(1.0, mod(b.y, 2.0)) * 0.5;
	vec2 f = fract(b);
	float mortar = step(0.08, f.x) * step(0.1, f.y);
	float n = texture(noise_tex, uv * 0.35).r;
	float n2 = texture(noise_tex, floor(b) * 0.137).r;
	vec3 c = col * (0.65 + n * 0.45) * (0.8 + n2 * 0.35);
	c *= mix(1.0, mix(0.35, 1.0, mortar), brick);
	float n3 = texture(noise_tex, uv * 1.7).r;
	c *= mix(1.0, 0.6 + n3 * 0.7, 1.0 - brick);
	if (lnrm.y > 0.5) { c = col * 0.55 * (0.7 + n * 0.5); }
	ALBEDO = c;
	ROUGHNESS = 0.9;
}"""
	var wsm := ShaderMaterial.new()
	wsm.shader = ws
	wsm.set_shader_parameter("noise_tex", nt)
	mats["wall"] = wsm


# ------------------------------------------------------------------ helpers
func w3(p: Vector2, lift := 0.0) -> Vector3:
	var x := p.x * PX
	var z := p.y * PX
	return Vector3(x, ground_h(x, z) + lift, z)


func _scene(path: String) -> PackedScene:
	if not scenes.has(path):
		scenes[path] = load(path)
	return scenes[path]


func _inst(path: String) -> Node3D:
	return _scene(path).instantiate()


## Returns [[mesh, local_transform], ...] for a prop key (meshes tinted, cached).
func _lib(key: String) -> Array:
	if libs.has(key):
		return libs[key]
	var out := []
	if PROPS.has(key):
		var d: Array = PROPS[key]
		var root := _inst(d[0])
		var sc: float = d[1]
		var tint: Color = d[2]
		var stack := [[root, Transform3D().scaled(Vector3.ONE * sc)]]
		while not stack.is_empty():
			var it: Array = stack.pop_back()
			var node: Node = it[0]
			var t: Transform3D = it[1]
			if node != root and node is Node3D:
				t = t * (node as Node3D).transform
			if node is MeshInstance3D and (node as MeshInstance3D).mesh:
				var m: Mesh = (node as MeshInstance3D).mesh.duplicate()
				for si in m.get_surface_count():
					var mat := m.surface_get_material(si)
					if mat is BaseMaterial3D:
						var md: BaseMaterial3D = mat.duplicate()
						md.albedo_color = md.albedo_color * tint
						m.surface_set_material(si, md)
				out.append([m, t])
			for c in node.get_children():
				stack.append([c, t])
		root.free()
	else:
		out = _proc_lib(key)
	libs[key] = out
	return out


func _std(c: Color, emit := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.roughness = 0.85
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _proc_lib(key: String) -> Array:
	match key:
		"campfire":
			var stone := _std(Color(0.35, 0.33, 0.32))
			var out := []
			for i in 7:
				var sm := SphereMesh.new()
				sm.radius = 0.11
				sm.height = 0.16
				sm.material = stone
				var a := TAU * i / 7.0
				out.append([sm, Transform3D(Basis(), Vector3(cos(a) * 0.32, 0.06, sin(a) * 0.32))])
			var logm := CylinderMesh.new()
			logm.top_radius = 0.05
			logm.bottom_radius = 0.05
			logm.height = 0.5
			logm.material = _std(Color(0.3, 0.2, 0.12))
			out.append([logm, Transform3D(Basis(Vector3.FORWARD, PI / 2).rotated(Vector3.UP, 0.5), Vector3(0, 0.07, 0))])
			out.append([logm, Transform3D(Basis(Vector3.FORWARD, PI / 2).rotated(Vector3.UP, -0.7), Vector3(0, 0.1, 0))])
			var fl := PrismMesh.new()
			fl.size = Vector3(0.28, 0.45, 0.28)
			fl.material = _std(Color(1.0, 0.55, 0.15), 4.0)
			out.append([fl, Transform3D(Basis(), Vector3(0, 0.3, 0))])
			var fl2 := PrismMesh.new()
			fl2.size = Vector3(0.16, 0.3, 0.16)
			fl2.material = _std(Color(1.0, 0.85, 0.3), 5.0)
			out.append([fl2, Transform3D(Basis(Vector3.UP, 0.8), Vector3(0.05, 0.25, 0.04))])
			return out
		"riftportal":
			var tm := TorusMesh.new()
			tm.inner_radius = 0.55
			tm.outer_radius = 0.72
			tm.material = _std(Color(0.75, 0.35, 1.0), 2.2)
			var disc := CylinderMesh.new()
			disc.top_radius = 0.56
			disc.bottom_radius = 0.56
			disc.height = 0.03
			disc.material = _std(Color(0.1, 0.02, 0.2), 1.2, 0.9)
			var base_m := CylinderMesh.new()
			base_m.top_radius = 0.8
			base_m.bottom_radius = 0.9
			base_m.height = 0.1
			base_m.material = _std(Color(0.25, 0.2, 0.3))
			var up := Basis(Vector3.RIGHT, PI / 2)
			return [[tm, Transform3D(up, Vector3(0, 0.85, 0))], [disc, Transform3D(up, Vector3(0, 0.85, 0))], [base_m, Transform3D(Basis(), Vector3(0, 0.05, 0))]]
		"wallbox":
			var bm := BoxMesh.new()
			bm.size = Vector3(1, 1.7, 1)
			bm.material = mats["wall"]
			return [[bm, Transform3D(Basis(), Vector3(0, 0.85, 0))]]
		"anvil":
			var iron := _std(Color(0.22, 0.22, 0.25))
			var top := BoxMesh.new()
			top.size = Vector3(0.75, 0.16, 0.3)
			top.material = iron
			var horn := PrismMesh.new()
			horn.size = Vector3(0.3, 0.16, 0.24)
			horn.material = iron
			var waist := BoxMesh.new()
			waist.size = Vector3(0.28, 0.3, 0.2)
			waist.material = iron
			var block := BoxMesh.new()
			block.size = Vector3(0.6, 0.22, 0.5)
			block.material = _std(Color(0.35, 0.24, 0.15))
			return [[block, Transform3D(Basis(), Vector3(0, 0.11, 0))], [waist, Transform3D(Basis(), Vector3(0, 0.37, 0))],
				[top, Transform3D(Basis(), Vector3(0, 0.6, 0))], [horn, Transform3D(Basis(Vector3.FORWARD, -PI / 2), Vector3(0.52, 0.6, 0))]]
		"runegate":
			var bars := BoxMesh.new()
			bars.size = Vector3(0.12, 1.7, 0.12)
			bars.material = _std(Color(0.7, 0.35, 1.0), 3.0)
			var frame := BoxMesh.new()
			frame.size = Vector3(1.0, 0.18, 0.3)
			frame.material = _std(Color(0.22, 0.2, 0.26))
			var out := [[frame, Transform3D(Basis(), Vector3(0, 1.75, 0))], [frame, Transform3D(Basis(), Vector3(0, 0.06, 0))]]
			for bx in [-0.32, 0.0, 0.32]:
				out.append([bars, Transform3D(Basis(), Vector3(bx, 0.9, 0))])
			return out
		"switch_off", "switch_on":
			var on := key == "switch_on"
			var ped := CylinderMesh.new()
			ped.top_radius = 0.32
			ped.bottom_radius = 0.4
			ped.height = 0.16
			ped.material = _std(Color(0.3, 0.28, 0.32))
			var rune := CylinderMesh.new()
			rune.top_radius = 0.2
			rune.bottom_radius = 0.2
			rune.height = 0.04
			rune.material = _std(Color(0.4, 1.0, 0.6) if on else Color(0.55, 0.35, 0.9), 4.0 if on else 1.2)
			var crys := PrismMesh.new()
			crys.size = Vector3(0.12, 0.35, 0.12)
			crys.material = _std(Color(0.4, 1.0, 0.6) if on else Color(0.45, 0.3, 0.7), 3.0 if on else 0.4)
			return [[ped, Transform3D(Basis(), Vector3(0, 0.08, 0))], [rune, Transform3D(Basis(), Vector3(0, 0.17, 0))],
				[crys, Transform3D(Basis(), Vector3(0, 0.45, 0))]]
		"door":
			var dm := BoxMesh.new()
			dm.size = Vector3(1, 1.5, 0.25)
			dm.material = _std(Color(0.25, 0.2, 0.17))
			var band := BoxMesh.new()
			band.size = Vector3(1.02, 0.12, 0.28)
			band.material = _std(Color(0.35, 0.35, 0.38))
			return [[dm, Transform3D(Basis(), Vector3(0, 0.75, 0))], [band, Transform3D(Basis(), Vector3(0, 0.45, 0))], [band, Transform3D(Basis(), Vector3(0, 1.1, 0))]]
		"plank":
			var pk := BoxMesh.new()
			pk.size = Vector3(1.0, 0.08, 1.0)
			pk.material = _std(Color(0.34, 0.24, 0.15))
			var rail := BoxMesh.new()
			rail.size = Vector3(0.08, 0.35, 1.0)
			rail.material = _std(Color(0.28, 0.2, 0.12))
			return [[pk, Transform3D(Basis(), Vector3(0, 0.04, 0))]]
		"cactus":
			var cm := CapsuleMesh.new()
			cm.radius = 0.14
			cm.height = 0.95
			cm.material = _std(Color(0.22, 0.38, 0.2))
			var arm := CapsuleMesh.new()
			arm.radius = 0.08
			arm.height = 0.45
			arm.material = cm.material
			return [[cm, Transform3D(Basis(), Vector3(0, 0.47, 0))], [arm, Transform3D(Basis(Vector3.FORWARD, 0.0), Vector3(0.18, 0.6, 0))]]
		"mushroom":
			var st := CylinderMesh.new()
			st.top_radius = 0.035
			st.bottom_radius = 0.045
			st.height = 0.16
			st.material = _std(Color(0.85, 0.8, 0.7))
			var cap := SphereMesh.new()
			cap.radius = 0.1
			cap.height = 0.1
			cap.is_hemisphere = true
			cap.material = _std(Color(0.55, 0.25, 0.8), 0.6)
			return [[st, Transform3D(Basis(), Vector3(0, 0.08, 0))], [cap, Transform3D(Basis(), Vector3(0, 0.15, 0))]]
		"grass":
			var q := QuadMesh.new()
			q.size = Vector2(0.5, 0.32)
			var gm := _std(Color(1, 1, 1))
			gm.cull_mode = BaseMaterial3D.CULL_DISABLED
			gm.albedo_texture = _grass_tex()
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			gm.alpha_scissor_threshold = 0.5
			gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			q.material = gm
			return [[q, Transform3D(Basis(), Vector3(0, 0.1, 0))], [q, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0.1, 0))]]
	return []


func _grass_tex() -> ImageTexture:
	var img := Image.create(64, 40, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for b in 14:
		var x0 := rng.randf_range(6, 58)
		var lean := rng.randf_range(-0.35, 0.35)
		var hgt := rng.randf_range(18, 39)
		var col := Color(0.2, 0.3, 0.12).lerp(Color(0.38, 0.44, 0.18), rng.randf())
		for yy in int(hgt):
			var t := yy / hgt
			var wdt := lerpf(2.2, 0.4, t)
			var cx := x0 + lean * yy
			for xx in range(int(cx - wdt), int(cx + wdt) + 1):
				if xx >= 0 and xx < 64:
					img.set_pixel(xx, 39 - yy, col * (0.7 + t * 0.5))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ terrain
func tile_h(x: int, y: int) -> float:
	var c := world.code(x, y)
	if indoor:
		return 0.0
	match c:
		126:  # ~
			return -0.7
		113:  # q
			return -0.4
		37:  # %
			return -0.32
		106:  # j
			return -0.12
		77, 67, 81:  # M C Q
			var n := (noise.get_noise_2d(x, y) + 1.0) * 0.5
			var hgt := 1.3 + n * 1.3
			if world.code(x + 2, y) == 77 and world.code(x - 2, y) == 77 and world.code(x, y + 2) == 77 and world.code(x, y - 2) == 77:
				hgt += 1.1 + n
				if world.code(x + 4, y) == 77 and world.code(x - 4, y) == 77 and world.code(x, y + 4) == 77 and world.code(x, y - 4) == 77:
					hgt += 1.4
			if c != 77:
				hgt = 0.9
			return hgt
		82:  # R
			return 0.35
		98:  # b
			return -0.05
	return noise.get_noise_2d(x * 3.1, y * 3.1) * 0.06


const CH_COBBLE := ":GWHIrDC"
const CH_DIRT := "=ZYbsu+"
const CH_GRASS := ".ThxXoF,md"
const CH_WET := "%qj~"


func tile_mat(x: int, y: int) -> Color:
	if indoor:
		return Color(1, 0, 0, 0) if theme == "crypt" or theme == "ice" else Color(0, 1, 0, 0)
	var c := String.chr(world.code(x, y))
	return Color(1.0 if CH_COBBLE.contains(c) else 0.0, 1.0 if CH_DIRT.contains(c) else 0.0,
		1.0 if CH_GRASS.contains(c) else 0.0, 1.0 if CH_WET.contains(c) else 0.0)


func _vm(i: int, j: int) -> Color:
	if i % 2 == 1 and j % 2 == 1:
		return tile_mat((i - 1) / 2, (j - 1) / 2)
	var xs: Array = [(i - 1) / 2] if i % 2 == 1 else [i / 2 - 1, i / 2]
	var ys: Array = [(j - 1) / 2] if j % 2 == 1 else [j / 2 - 1, j / 2]
	var s := Color(0, 0, 0, 0)
	var n := 0
	for yy in ys:
		for xx in xs:
			s += tile_mat(xx, yy)
			n += 1
	return s / n


func tile_col(x: int, y: int) -> Color:
	var c := String.chr(world.code(x, y))
	if indoor:
		if main.map_name == Home.NAME:
			return Deco.floor_col()
		var th: Dictionary = THEMES.get(theme, THEMES["crypt"])
		return th["floor"]
	return GROUND.get(c, GROUND["."])


## sub-vertex grid: i, j in half tiles. Even = tile corner, odd = tile center.
func _vh(i: int, j: int) -> float:
	if i % 2 == 1 and j % 2 == 1:
		return tile_h((i - 1) / 2, (j - 1) / 2)
	var xs: Array = [(i - 1) / 2] if i % 2 == 1 else [i / 2 - 1, i / 2]
	var ys: Array = [(j - 1) / 2] if j % 2 == 1 else [j / 2 - 1, j / 2]
	var s := 0.0
	var n := 0
	for yy in ys:
		for xx in xs:
			s += tile_h(xx, yy)
			n += 1
	return s / n


func _vc(i: int, j: int) -> Color:
	if i % 2 == 1 and j % 2 == 1:
		return tile_col((i - 1) / 2, (j - 1) / 2)
	var xs: Array = [(i - 1) / 2] if i % 2 == 1 else [i / 2 - 1, i / 2]
	var ys: Array = [(j - 1) / 2] if j % 2 == 1 else [j / 2 - 1, j / 2]
	var s := Color(0, 0, 0, 0)
	var n := 0
	for yy in ys:
		for xx in xs:
			s += tile_col(xx, yy)
			n += 1
	return s / n


func ground_h(x: float, z: float) -> float:
	if indoor:
		return 0.0
	var u := x * 2.0
	var v := z * 2.0
	var i0 := floori(u)
	var j0 := floori(v)
	var fu := u - i0
	var fv := v - j0
	var a := lerpf(_vh(i0, j0), _vh(i0 + 1, j0), fu)
	var b := lerpf(_vh(i0, j0 + 1), _vh(i0 + 1, j0 + 1), fu)
	return lerpf(a, b, fv)


func _build_chunk(cc: Vector2i) -> Node3D:
	var root := Node3D.new()
	var x0 := cc.x * CH
	var y0 := cc.y * CH
	var n := CH * 2 + 1
	# per-tile samples for tiles x0-1 .. x0+CH (one ring around the chunk), then the sub-vertex grid
	# averages them (same result as _vh/_vc/_vm, ~7x fewer lookups)
	var tn := CH + 2
	var th := PackedFloat32Array()
	th.resize(tn * tn)
	var tcol := PackedColorArray()
	tcol.resize(tn * tn)
	var tmat := PackedColorArray()
	tmat.resize(tn * tn)
	for ty in tn:
		for tx in tn:
			th[ty * tn + tx] = tile_h(x0 - 1 + tx, y0 - 1 + ty)
			tcol[ty * tn + tx] = tile_col(x0 - 1 + tx, y0 - 1 + ty)
			tmat[ty * tn + tx] = tile_mat(x0 - 1 + tx, y0 - 1 + ty)
	var nv := n * n
	var hs := PackedFloat32Array()
	hs.resize(nv)
	var verts := PackedVector3Array()
	verts.resize(nv)
	var cols := PackedColorArray()
	cols.resize(nv)
	var cust := PackedFloat32Array()
	cust.resize(nv * 4)
	var uvs := PackedVector2Array()
	uvs.resize(nv)
	for j in n:
		# tile rows touched by sub-row j (local tile index + 1 for the ring)
		var ya := (j - 1) / 2 + 1 if j % 2 == 1 else j / 2
		var yb := ya if j % 2 == 1 else j / 2 + 1
		for i in n:
			var xa := (i - 1) / 2 + 1 if i % 2 == 1 else i / 2
			var xb := xa if i % 2 == 1 else i / 2 + 1
			var a0 := ya * tn + xa
			var a1 := ya * tn + xb
			var a2 := yb * tn + xa
			var a3 := yb * tn + xb
			var k := j * n + i
			var hh := (th[a0] + th[a1] + th[a2] + th[a3]) * 0.25
			var cc4 := (tcol[a0] + tcol[a1] + tcol[a2] + tcol[a3]) / 4.0
			var mm := (tmat[a0] + tmat[a1] + tmat[a2] + tmat[a3]) / 4.0
			hs[k] = hh
			verts[k] = Vector3(x0 + i * 0.5, hh, y0 + j * 0.5)
			cols[k] = cc4
			cust[k * 4] = mm.r
			cust[k * 4 + 1] = mm.g
			cust[k * 4 + 2] = mm.b
			cust[k * 4 + 3] = mm.a
			uvs[k] = Vector2(i, j)
	var norms := PackedVector3Array()
	norms.resize(nv)
	for j in n:
		for i in n:
			var hl: float = hs[j * n + i - 1] if i > 0 else _vh(x0 * 2 + i - 1, y0 * 2 + j)
			var hr: float = hs[j * n + i + 1] if i < n - 1 else _vh(x0 * 2 + i + 1, y0 * 2 + j)
			var hu: float = hs[(j - 1) * n + i] if j > 0 else _vh(x0 * 2 + i, y0 * 2 + j - 1)
			var hd: float = hs[(j + 1) * n + i] if j < n - 1 else _vh(x0 * 2 + i, y0 * 2 + j + 1)
			norms[j * n + i] = Vector3(hl - hr, 1.0, hu - hd).normalized()
	var idx := PackedInt32Array()
	idx.resize((n - 1) * (n - 1) * 6)
	var q := 0
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			# alternate diagonal for nicer shading
			if (i + j) % 2 == 0:
				idx[q] = a; idx[q + 1] = a + 1; idx[q + 2] = a + n
				idx[q + 3] = a + 1; idx[q + 4] = a + n + 1; idx[q + 5] = a + n
			else:
				idx[q] = a; idx[q + 1] = a + n + 1; idx[q + 2] = a + n
				idx[q + 3] = a; idx[q + 4] = a + 1; idx[q + 5] = a + n + 1
			q += 6
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_CUSTOM0] = cust
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mats["ground"]
	root.add_child(mi)
	# props
	var groups := {}
	for y in range(y0, y0 + CH):
		for x in range(x0, x0 + CH):
			if x >= world.w or y >= world.h:
				continue
			_tile_props(x, y, groups)
	for key in groups:
		var parts := _lib(key)
		var xfs: Array = groups[key]
		for part in parts:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part[0]
			mm.instance_count = xfs.size()
			for k in xfs.size():
				mm.set_instance_transform(k, xfs[k] * part[1])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			if key == "grass" or key == "mushroom" or key == "herb":
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mmi)
	return root


func _hash(x: int, y: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663))


func _add(groups: Dictionary, key: String, t: Transform3D) -> void:
	if not groups.has(key):
		groups[key] = []
	groups[key].append(t)


func _tile_props(x: int, y: int, groups: Dictionary) -> void:
	var c := String.chr(world.code(x, y))
	var hs := _hash(x, y)
	var rot := (hs % 628) / 100.0
	var cx := x + 0.5
	var cz := y + 0.5
	var base := Vector3(cx, tile_h(x, y), cz)
	var jitter := Vector3(((hs >> 3) % 100) / 100.0 - 0.5, 0, ((hs >> 7) % 100) / 100.0 - 0.5) * 0.3
	var sc := 0.85 + ((hs >> 5) % 30) / 100.0
	var b := Basis(Vector3.UP, rot).scaled(Vector3.ONE * sc)
	if indoor:
		match c:
			"#", "t":
				_add(groups, "wallbox", Transform3D(Basis(), base))
				if c == "t":
					_add(groups, "torch_m", Transform3D(Basis(), base + Vector3(0, 1.0, 0.52)))
			"P":
				_add(groups, "pillar", Transform3D(Basis(), base))
			"c":
				_add(groups, "chest", Transform3D(Basis(), base))
			"K", "V":
				_add(groups, "chest_gold", Transform3D(Basis(), base))
			"O":
				_add(groups, "chest", Transform3D(Basis(Vector3.RIGHT, 0.0), base + Vector3(0, -0.12, 0)))
			"L":
				_add(groups, "door", Transform3D(Basis(), base))
			"Q":
				var horiz := world.get_c(x - 1, y) in ["Q", "#", "t"] or world.get_c(x + 1, y) in ["Q", "#", "t"]
				_add(groups, "runegate", Transform3D(Basis(Vector3.UP, 0.0 if horiz else PI / 2), base))
			"{":
				_add(groups, "switch_off", Transform3D(Basis(), base))
			"}":
				_add(groups, "switch_on", Transform3D(Basis(), base))
			">":
				_add(groups, "riftportal", Transform3D(Basis(), base))
			"U":
				if theme == "house":
					return
				_add(groups, "stairs", Transform3D(Basis(Vector3.UP, PI), base + Vector3(0, 0, 0.4)))
			"z":
				_add(groups, "bed", Transform3D(Basis(), base + Vector3(0, 0, 0.3)))
			"J":
				_add(groups, "keg", Transform3D(Basis(Vector3.UP, rot), base))
			"8":
				_add(groups, "table", Transform3D(Basis(), base + Vector3(0.5, 0, 0)))
			"9":
				_add(groups, "shelf", Transform3D(Basis(), base + Vector3(0, 0, -0.3)))
			"W":
				_add(groups, "bench", Transform3D(Basis(), base))
			"&":
				_add(groups, "anvil", Transform3D(Basis(Vector3.UP, 0.3), base))
			"$":
				_add(groups, "brew", Transform3D(Basis(), base))
			"g":
				_add(groups, "bones" if hs % 2 == 0 else "skull", Transform3D(b, base + jitter))
			"_":
				if hs % 41 == 0 and theme != "house":
					_add(groups, "bones", Transform3D(b, base + jitter))
		return
	match c:
		"c":
			_add(groups, "chest", Transform3D(Basis(), base))
		"O":
			_add(groups, "chest", Transform3D(Basis(Vector3.RIGHT, 0.0), base + Vector3(0, -0.12, 0)))
		"T":
			var k := "tree_a" if hs % 3 == 0 else ("tree_b" if hs % 3 == 1 else "trees")
			_add(groups, k, Transform3D(b, base + jitter))
		"p":
			_add(groups, "pine", Transform3D(b, base + jitter * 0.5))
		"d":
			_add(groups, "dead", Transform3D(b, base + jitter))
		"o":
			_add(groups, "ore", Transform3D(b, base))
		"x":
			_add(groups, "logs", Transform3D(Basis(Vector3.UP, rot), base))
		"X":
			_add(groups, "stump", Transform3D(b, base))
		"h":
			_add(groups, "herb", Transform3D(b, base))
		"m":
			_add(groups, "mushroom", Transform3D(b, base + jitter))
			_add(groups, "mushroom", Transform3D(b.scaled(Vector3.ONE * 0.7), base + Vector3(0.2, 0, -0.15)))
		"j":
			_add(groups, "reeds", Transform3D(b, base))
		"y":
			_add(groups, "cactus", Transform3D(b, base + jitter))
		"R":
			_add(groups, ["rock_c", "rock_d", "rock_e"][hs % 3], Transform3D(b.scaled(Vector3.ONE * 0.9), base))
		"M":
			if hs % 9 == 0:
				_add(groups, ["rock_c", "rock_d", "rock_e"][hs % 3], Transform3D(b.scaled(Vector3.ONE * 1.1), base - Vector3(0, 0.15, 0)))
		"F":
			var horiz := world.get_c(x - 1, y) == "F" or world.get_c(x + 1, y) == "F"
			_add(groups, "fence", Transform3D(Basis(Vector3.UP, PI / 2 if horiz else 0.0), base))
		"b":
			var vert := world.get_c(x, y - 1) == "b" or world.get_c(x, y + 1) == "b" or world.get_c(x, y - 1) == "=" or world.get_c(x, y + 1) == "="
			_add(groups, "plank", Transform3D(Basis(Vector3.UP, 0.0 if vert else PI / 2), Vector3(cx, 0.0, cz)))
		"W":
			_add(groups, "bench", Transform3D(Basis(), base))
		"&":
			_add(groups, "anvil", Transform3D(Basis(Vector3.UP, 0.3), base))
		"$":
			_add(groups, "brew", Transform3D(Basis(), base))
		"!":
			_add(groups, "campfire", Transform3D(Basis(), base))
		".", ",":
			if hs % (3 if Game.gfx >= 1 else 9) == 0:
				_add(groups, "grass", Transform3D(b, base + jitter * 2.0))
			if hs % 97 == 0:
				_add(groups, "rock_c", Transform3D(b.scaled(Vector3.ONE * 0.6), base + jitter))
		"n":
			if hs % 61 == 0:
				_add(groups, "rock_d", Transform3D(b.scaled(Vector3.ONE * 0.8), base + jitter))
		"S":
			if hs % 53 == 0:
				_add(groups, "rock_e", Transform3D(b.scaled(Vector3.ONE * 0.8), base + jitter))
			elif hs % 71 == 0:
				_add(groups, "dead", Transform3D(b.scaled(Vector3.ONE * 0.6), base + jitter))


# ------------------------------------------------------------------ map load
func on_map_loaded() -> void:
	world = main.world
	indoor = main.map_name != "world" and not main.map_theme in ["sea", "farm"]
	_parked_boat = null
	theme = main.map_theme
	for c in chunk_root.get_children():
		c.queue_free()
	for c in static_root.get_children():
		c.queue_free()
	chunks.clear()
	dirty.clear()
	_house_seen.clear()
	for k in proxies.keys():
		var px: Dictionary = proxies[k]
		if is_instance_valid(px["node"]):
			px["node"].queue_free()
	proxies.clear()
	for d in dying:
		if is_instance_valid(d["node"]):
			d["node"].queue_free()
	dying.clear()
	if not world.tile_changed.is_connected(_on_tile_changed):
		world.tile_changed.connect(_on_tile_changed)
	water.visible = not indoor
	if indoor:
		var th: Dictionary = THEMES.get(theme, THEMES["crypt"])
		var wc: Color = Deco.wall_col() if main.map_name == Home.NAME else th["wall"]
		mats["wall"].set_shader_parameter("col", Vector3(wc.r, wc.g, wc.b))
		env.background_color = th["fog"]
		env.fog_light_color = th["fog"]
		env.fog_density = 0.035
		env.ambient_light_color = th["amb"]
		env.ambient_light_energy = 1.0
		sun.visible = false
		player_light.light_energy = 3.0
		player_light.omni_range = 10.0
		_pl_base = Vector2(3.0, 10.0)
		mats["wall"].set_shader_parameter("brick", 0.0 if theme in ["cave", "bog", "ice"] else 1.0)
	else:
		sun.visible = true
		env.fog_density = 0.016
		player_light.omni_range = 7.0
	_build_statics()
	refresh_progress()
	refresh_home()
	refresh_farm()
	if main.player:
		cam_target = w3(main.player.position)
	_update_chunks(true)
	_place_camera(1.0)


func _build_statics() -> void:
	if indoor:
		if theme == "house":
			_light(Vector3(world.w / 2.0, 2.2, world.h / 2.0), Color(1.0, 0.75, 0.45), 2.2, 9.0)
		for y in world.h:
			for x in world.w:
				var c := world.get_c(x, y)
				if c == "t":
					_light(Vector3(x + 0.5, 1.4, y + 1.2), Color(1.0, 0.55, 0.22), 3.0, 6.0)
				elif c == "!":
					_light(Vector3(x + 0.5, 0.8, y + 0.5), Color(1.0, 0.55, 0.2), 2.5, 5.0)
				elif c == ">":
					_light(Vector3(x + 0.5, 1.2, y + 0.5), Color(0.7, 0.35, 1.0), 3.0, 6.0)
				elif c == "U":
					if theme == "house":
						_light(Vector3(x + 0.5, 1.2, y + 0.2), Color(1.0, 0.85, 0.6), 1.5, 4.0)
					else:
						_light(Vector3(x + 0.5, 1.2, y + 0.5), Color(0.6, 0.75, 1.0), 1.5, 4.0)
		return
	if main.map_name == Farm.NAME:
		var fh := _inst("res://assets/buildings/building_home_B_blue.gltf")
		var fs := minf(Farm.HOUSE.size.x / 0.85, Farm.HOUSE.size.y / 0.95) * 0.98
		fh.scale = Vector3(fs, fs * 0.9, fs)
		fh.position = Vector3(Farm.HOUSE.position.x + Farm.HOUSE.size.x / 2.0, 0, Farm.HOUSE.position.y + Farm.HOUSE.size.y / 2.0)
		_tint_tree(fh, Color(0.95, 0.85, 0.72))
		static_root.add_child(fh)
		_light(Vector3(Farm.DOOR.x + 0.5, 1.4, Farm.DOOR.y + 1.3), Color(1.0, 0.62, 0.3), 1.4, 4.5)
		_light(Vector3(Farm.FIRE.x + 0.5, 0.8, Farm.FIRE.y + 0.5), Color(1.0, 0.55, 0.2), 2.5, 5.0)
		var mill := _inst("res://assets/buildings/building_windmill_blue.gltf")
		mill.position = Vector3(44.5, 0, 9.0)
		mill.scale = Vector3.ONE * 2.6
		_tint_tree(mill, Color(0.85, 0.78, 0.7))
		static_root.add_child(mill)
		var well := _inst("res://assets/buildings/building_well_blue.gltf")
		well.position = Vector3(14.5, 0, 20.0)
		well.scale = Vector3.ONE * 1.2
		_tint_tree(well, Color(0.85, 0.8, 0.75))
		static_root.add_child(well)
		return
	var wd: Dictionary = main.wdata
	for tw in wd["towns"]:
		for y in range(int(tw["y"]), int(tw["y"]) + int(tw["h"])):
			for x in range(int(tw["x"]), int(tw["x"]) + int(tw["w"])):
				if world.get_c(x, y) == "!":
					_light(Vector3(x + 0.5, 0.8, y + 0.5), Color(1.0, 0.55, 0.2), 2.5, 5.0)
	for key in wd["entrances"]:
		var parts := str(key).split(",")
		var ex := int(parts[0])
		var ey := int(parts[1])
		var crypt := _inst("res://assets/halloween/crypt.gltf")
		var s := 0.34 if wd["entrances"][key]["map"] != "temple" else 0.45
		crypt.scale = Vector3.ONE * s
		crypt.position = Vector3(ex + 0.5, tile_h(ex, ey + 1) - 0.05, ey + 1.0 - 4.0 * s)
		static_root.add_child(crypt)
		_light(Vector3(ex + 0.5, 1.0, ey + 1.6), Color(1.0, 0.5, 0.25), 1.6, 4.0)
	for town in wd["towns"]:
		var stn: Array = town["stone"]
		var sh := _inst("res://assets/halloween/shrine_candles.gltf")
		sh.position = Vector3(stn[0] + 0.5, 0, stn[1] + 0.5)
		sh.scale = Vector3.ONE * 0.9
		static_root.add_child(sh)
		_light(Vector3(stn[0] + 0.5, 1.6, stn[1] + 0.8), Color(0.45, 0.7, 1.0), 2.5, 5.0)
		_build_houses(int(town["x"]) - 2, int(town["y"]) - 2, int(town["w"]) + 4, int(town["h"]) + 4)
	# hand-built Hollerbrunn area + moor (outside the town rect)
	var vl: Array = wd.get("valley", [222, 198, 60, 90])
	_build_houses(int(vl[0]), int(vl[1]), int(vl[2]), int(vl[3]))


## Every scene light except the hero's lantern goes through here, so the quality level can switch them.
func _omni() -> OmniLight3D:
	var l := OmniLight3D.new()
	l.visible = Game.gfx >= 1
	l.add_to_group("gfx_light")
	return l


## Applies Game.gfx: render scale, MSAA, sun shadows, glow, view distance, lights and particles.
func apply_quality() -> void:
	var q: int = Game.gfx
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = [0.6, 0.8, 1.0][q]
	vp.msaa_3d = Viewport.MSAA_DISABLED if q == 0 else Viewport.MSAA_2X
	sun.shadow_enabled = q >= 1
	sun.directional_shadow_max_distance = 22.0 if q == 1 else 34.0
	env.glow_enabled = q >= 1
	cam.far = [55.0, 72.0, 90.0][q]
	for l in get_tree().get_nodes_in_group("gfx_light"):
		(l as Node3D).visible = q >= 1
	if weather_fx:
		_weather_kind = ""
	_cull_t = 0.0
	# grass density changes with quality: rebuild chunks
	for cc in chunks:
		dirty[cc] = true


var _cull_t := 0.0


## Hides static objects (houses, lights, shrines, markers) far from the camera.
func _cull_static(delta: float) -> void:
	_cull_t -= delta
	if _cull_t > 0.0:
		return
	_cull_t = 0.4
	var r: float = CULL_R[Game.gfx]
	var c2 := Vector2(cam_target.x, cam_target.z)
	for root in [static_root, progress_root]:
		for ch in root.get_children():
			var n3 := ch as Node3D
			if n3 == null or n3.position == Vector3.ZERO or n3 == _home_root:
				continue
			var vis := c2.distance_to(Vector2(n3.position.x, n3.position.z)) < r
			if n3 is OmniLight3D:
				vis = vis and Game.gfx >= 1
			n3.visible = vis


func _light(p: Vector3, col: Color, energy: float, rng: float) -> OmniLight3D:
	var l := _omni()
	l.position = p
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.3
	l.distance_fade_enabled = true
	l.distance_fade_begin = 30.0
	l.distance_fade_length = 8.0
	static_root.add_child(l)
	return l


var _house_seen := {}


func _build_houses(x0: int, y0: int, ww: int, hh: int) -> void:
	for y in range(y0, y0 + hh):
		for x in range(x0, x0 + ww):
			var c := world.get_c(x, y)
			if c in ["H", "I", "r", "D"] and not _house_seen.has(Vector2i(x, y)):
				# flood fill the house
				var cells := [Vector2i(x, y)]
				var minp := Vector2i(x, y)
				var maxp := Vector2i(x, y)
				var door := Vector2i(-1, -1)
				_house_seen[Vector2i(x, y)] = true
				var k := 0
				while k < cells.size():
					var p: Vector2i = cells[k]
					k += 1
					minp = Vector2i(mini(minp.x, p.x), mini(minp.y, p.y))
					maxp = Vector2i(maxi(maxp.x, p.x), maxi(maxp.y, p.y))
					if world.get_c(p.x, p.y) == "D":
						door = p
					for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						var q: Vector2i = p + d
						if not _house_seen.has(q) and world.get_c(q.x, q.y) in ["H", "I", "r", "D"]:
							_house_seen[q] = true
							cells.append(q)
				var size := maxp - minp + Vector2i.ONE
				var center := Vector3(minp.x + size.x / 2.0, 0, minp.y + size.y / 2.0)
				var models := ["building_home_A_blue", "building_home_B_blue", "building_tavern_blue", "building_blacksmith_blue", "building_market_blue"]
				var pick: String = models[_hash(minp.x, minp.y) % models.size()]
				var hn := _inst("res://assets/buildings/%s.gltf" % pick)
				var s := minf(size.x / 0.85, size.y / 0.95) * 0.98
				hn.scale = Vector3(s, s * 0.9, s)
				hn.position = center
				_tint_tree(hn, Color(0.78, 0.74, 0.7))
				static_root.add_child(hn)
				if door.x >= 0:
					_light(Vector3(door.x + 0.5, 1.4, door.y + 1.3), Color(1.0, 0.62, 0.3), 1.4, 4.5)


func _tint_tree(n: Node, tint: Color) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		var mat := m.get_active_material(0)
		if mat is BaseMaterial3D:
			var md: BaseMaterial3D = mat.duplicate()
			md.albedo_color = md.albedo_color * tint
			m.material_override = md


func _on_tile_changed(x: int, y: int) -> void:
	var cc := Vector2i(x / CH, y / CH)
	dirty[cc] = true
	# heights of neighbours change at chunk borders
	for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var c2 := Vector2i((x + d.x) / CH, (y + d.y) / CH)
		if c2 != cc:
			dirty[c2] = true


func _update_chunks(force := false) -> void:
	if world == null or main.player == null:
		return
	# load the chunks overlapping the visible ground rect (smaller on lower quality)
	var off: Vector2 = main.camera.offset * PX
	var tx := cam_target.x + off.x
	var tz := cam_target.z + off.y
	var ext: Array = VIEW_EXT[2] if cine else VIEW_EXT[Game.gfx]
	var cx0 := floori((tx - ext[0]) / CH)
	var cx1 := floori((tx + ext[0]) / CH)
	var cz0 := floori((tz - ext[1]) / CH)
	var cz1 := floori((tz + ext[2]) / CH)
	var want := {}
	var built := 0
	for cy in range(cz0, cz1 + 1):
		for cx in range(cx0, cx1 + 1):
			var cc := Vector2i(cx, cy)
			if cc.x < 0 or cc.y < 0 or cc.x * CH >= world.w or cc.y * CH >= world.h:
				continue
			want[cc] = true
			if (not chunks.has(cc)) or dirty.has(cc):
				if not force and built >= (3 if cine else 1):
					continue
				if chunks.has(cc):
					chunks[cc].queue_free()
				var n := _build_chunk(cc)
				chunk_root.add_child(n)
				chunks[cc] = n
				dirty.erase(cc)
				built += 1
	for cc in chunks.keys():
		if not want.has(cc):
			chunks[cc].queue_free()
			chunks.erase(cc)


# ------------------------------------------------------------------ frame
func _process(delta: float) -> void:
	if world == null or main.player == null or not is_instance_valid(main.player):
		return
	var pp: Vector3 = w3(main.player.position)
	if cine:
		cam_target = cine_focus
	else:
		cam_target = cam_target.lerp(pp, clampf(delta * 7.0, 0.0, 1.0))
	_place_camera(delta)
	_update_chunks()
	_cull_static(delta)
	_sync_entities(delta)
	_update_dying(delta)
	_update_lighting()
	water.position = Vector3(cam_target.x, -0.3, cam_target.z)
	player_light.position = pp + Vector3(0, 2.8, 1.2)
	_torch_light(pp)
	for rr in rift_rings:
		if is_instance_valid(rr):
			rr.rotation.z += delta * 0.8
			rr.scale = Vector3.ONE * (1.0 + sin(Time.get_ticks_msec() * 0.003) * 0.06)


var _pl_base := Vector2(0.0, 7.0)
var _torch_ring: MeshInstance3D


## A lit torch (item "fackel"): bright warm flickering light around the hero plus a glow ring on the ground.
func _torch_light(pp: Vector3) -> void:
	var on: bool = Game.buffs.has("fackel") and not cine
	if on:
		var fl := 1.0 + sin(Time.get_ticks_msec() * 0.017) * 0.06 + randf() * 0.05
		player_light.light_energy = maxf(_pl_base.x, 1.2) * 1.5 * fl + 1.2
		player_light.omni_range = _pl_base.y + 6.0
		player_light.light_color = Color(1.0, 0.7, 0.4)
	else:
		player_light.light_energy = _pl_base.x
		player_light.omni_range = _pl_base.y
		player_light.light_color = Color(1.0, 0.78, 0.5)
	if _torch_ring == null:
		_torch_ring = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(9.0, 9.0)
		_torch_ring.mesh = pm
		var sm := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float strength = 0.25;
void fragment() {
	float d = distance(UV, vec2(0.5)) * 2.0;
	float a = smoothstep(1.0, 0.15, d);
	ALBEDO = vec3(1.0, 0.62, 0.3);
	ALPHA = a * strength;
}"""
		sm.shader = sh
		_torch_ring.material_override = sm
		_torch_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_torch_ring)
	_torch_ring.visible = on
	if on:
		_torch_ring.position = Vector3(pp.x, ground_h(pp.x, pp.z) + 0.06, pp.z)
		var dark := clampf(1.0 - (env.ambient_light_energy - 0.3) * 1.6, 0.25, 1.0) if not indoor else 1.0
		(_torch_ring.material_override as ShaderMaterial).set_shader_parameter("strength", 0.22 * dark)


## Rift veils at sealed region borders and open rift portals (outdoor only).
func _add_shrine(g: String) -> void:
	var st: Vector2i = main.shrine_tile(g)
	if st.x < 0:
		return
	var col: Color = Shrines.GODS[g]["col"]
	var sh := Node3D.new()
	sh.position = Vector3(st.x + 0.5, tile_h(st.x, st.y), st.y + 0.5)
	progress_root.add_child(sh)
	var stone := Color(0.42, 0.4, 0.38)
	for i in 3:
		var step := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.25 - i * 0.35
		cm.bottom_radius = 1.3 - i * 0.35
		cm.height = 0.18
		cm.radial_segments = 8
		step.mesh = cm
		step.position.y = 0.09 + i * 0.18
		step.material_override = _std(stone.darkened(i * 0.08))
		sh.add_child(step)
	var pillar := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.22
	pm.bottom_radius = 0.3
	pm.height = 1.1
	pm.radial_segments = 6
	pillar.mesh = pm
	pillar.position.y = 1.08
	pillar.material_override = _std(stone.lightened(0.1))
	sh.add_child(pillar)
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.32
	sm.height = 0.64
	orb.mesh = sm
	orb.position.y = 1.95
	orb.material_override = _std(col, 4.0 if Shrines.blessed(g) else 1.6)
	sh.add_child(orb)
	var l := _omni()
	l.light_color = col
	l.light_energy = 2.2 if Shrines.is_on(g) else 1.2
	l.omni_range = 5.0
	l.position.y = 2.0
	sh.add_child(l)


func refresh_progress() -> void:
	for c in progress_root.get_children():
		c.queue_free()
	rift_rings.clear()
	if indoor or main.regions.is_empty() or main.map_name != "world":
		return
	var mp: Vector2 = main.market_pos()
	if mp != Vector2.ZERO:
		var sc: Color = Events.SEASONS[Events.season()]["col"]
		for prop in [["res://assets/props/crate_A_big.gltf", Vector2(-1.2, -0.6)], ["res://assets/props/barrel.gltf", Vector2(1.1, -0.7)],
				["res://assets/props/flag_red.gltf", Vector2(-1.4, 0.6)], ["res://assets/props/crate_open.gltf", Vector2(1.3, 0.5)]]:
			var pn := _inst(str(prop[0]))
			var off: Vector2 = prop[1]
			pn.position = Vector3(mp.x * PX + off.x, ground_h(mp.x * PX + off.x, mp.y * PX + off.y), mp.y * PX + off.y)
			progress_root.add_child(pn)
		var ml := _omni()
		ml.light_color = sc
		ml.light_energy = 1.6
		ml.omni_range = 5.0
		ml.position = Vector3(mp.x * PX, ground_h(mp.x * PX, mp.y * PX) + 2.0, mp.y * PX)
		progress_root.add_child(ml)
	if main.sea_dock_open():
		var dt: Vector2i = main.sea_dock_tile()
		var wt := dt
		for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			if world.get_c(dt.x + d.x, dt.y + d.y) == "~":
				wt = dt + d
				break
		var db := _ship_node(Color(0.92, 0.88, 0.78), false)
		db.position = Vector3(wt.x + 0.5, -0.42, wt.y + 0.5)
		db.rotation.y = 0.6
		progress_root.add_child(db)
		var sign := _std(Color(0.45, 0.32, 0.2))
		var post := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		pbm.size = Vector3(0.12, 1.2, 0.12)
		post.mesh = pbm
		post.material_override = sign
		post.position = Vector3(dt.x + 0.5, tile_h(dt.x, dt.y) + 0.6, dt.y + 0.5)
		progress_root.add_child(post)
		var flag := _inst("res://assets/props/flag_yellow.gltf")
		flag.position = Vector3(dt.x + 0.5, tile_h(dt.x, dt.y), dt.y + 0.5)
		progress_root.add_child(flag)
	var w: int = world.w
	var h: int = world.h
	var rb: PackedByteArray = main.region_bytes
	var n_open: int = main.regions_open()
	var xf: Array = []
	if n_open < main.regions.size():
		for y in range(1, h - 1):
			var row := y * w
			for x in range(1, w - 1):
				var r := rb[row + x]
				if r < n_open:
					continue
				# a sealed tile that touches an open, walkable tile
				var touch := false
				for o in [-1, 1, -w, w]:
					if rb[row + x + o] < n_open:
						touch = true
						break
				if not touch:
					continue
				var c := world.code(x, y)
				if world.solid_lut[c] == 1 and c != 84 and c != 112:  # trees/pines still get a veil
					continue
				xf.append(Transform3D(Basis(), Vector3(x + 0.5, tile_h(x, y) + 1.1, y + 0.5)))
	if not xf.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, 2.4, 1.0)
		mm.mesh = bm
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, xf[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var sm := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = VEIL_SHADER
		sm.shader = sh
		mi.material_override = sm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		progress_root.add_child(mi)
	if main.tower_open():
		var tp: Vector2i = main.tower_portal_tile()
		var th := Node3D.new()
		th.position = Vector3(tp.x + 0.5, tile_h(tp.x, tp.y), tp.y + 0.5)
		progress_root.add_child(th)
		for part in _lib("riftportal"):
			var mi2 := MeshInstance3D.new()
			mi2.mesh = part[0]
			mi2.transform = part[1]
			th.add_child(mi2)
		th.scale = Vector3.ONE * 1.6
		var tl := _omni()
		tl.light_color = Color(0.7, 0.35, 1.0)
		tl.light_energy = 2.5
		tl.omni_range = 6.0
		tl.position.y = 1.5
		th.add_child(tl)
	for g in Shrines.ORDER:
		if main.shrine_open(g):
			_add_shrine(g)
	if Abyss.unlocked():
		var ap: Vector2i = main.abyss_portal_tile()
		var ah := Node3D.new()
		ah.position = Vector3(ap.x + 0.5, tile_h(ap.x, ap.y), ap.y + 0.5)
		progress_root.add_child(ah)
		var pmats := [_std(Color(0.95, 0.12, 0.3), 2.4), _std(Color(0.03, 0.0, 0.02), 0.4, 0.95), _std(Color(0.18, 0.12, 0.14))]
		var pi := 0
		for part in _lib("riftportal"):
			var mi3 := MeshInstance3D.new()
			mi3.mesh = part[0]
			mi3.transform = part[1]
			mi3.material_override = pmats[mini(pi, 2)]
			pi += 1
			ah.add_child(mi3)
		ah.scale = Vector3.ONE * 2.0
		var al2 := _omni()
		al2.light_color = Color(1.0, 0.15, 0.3)
		al2.light_energy = 3.0
		al2.omni_range = 7.0
		al2.position.y = 1.5
		ah.add_child(al2)
	for k in n_open:
		var invaded: bool = not main.invasion.is_empty() and int(main.invasion["k"]) == k
		if Game.flags.get("rift_%d" % k, false) and not invaded:
			continue
		var rp: Array = main.regions[k]["rift"]
		var base := Vector3(rp[0] + 0.5, tile_h(int(rp[0]), int(rp[1])), rp[1] + 0.5)
		var holder := Node3D.new()
		holder.position = base + Vector3(0, 1.5, 0)
		progress_root.add_child(holder)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.95
		tm.outer_radius = 1.2
		ring.mesh = tm
		ring.rotation.x = PI / 2
		ring.material_override = _std(Color(0.75, 0.35, 1.0), 5.0)
		var spin := Node3D.new()
		holder.add_child(spin)
		spin.add_child(ring)
		rift_rings.append(spin)
		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.95
		cm.bottom_radius = 0.95
		cm.height = 0.04
		disc.mesh = cm
		disc.rotation.x = PI / 2
		disc.material_override = _std(Color(0.08, 0.02, 0.15), 0.6, 0.85)
		holder.add_child(disc)
		for i in 3:
			var shard := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.25, 0.7, 0.2)
			shard.mesh = pm
			shard.material_override = _std(Color(0.6, 0.3, 0.95), 2.5)
			var a := TAU * i / 3.0 + k
			shard.position = base + Vector3(cos(a) * 2.0, 0.3, sin(a) * 2.0)
			shard.rotation = Vector3(0.3, a, 0.2)
			progress_root.add_child(shard)
		var l := _omni()
		l.light_color = Color(0.7, 0.35, 1.0)
		l.light_energy = 3.0
		l.omni_range = 8.0
		l.position = base + Vector3(0, 1.6, 0.8)
		progress_root.add_child(l)


func _place_camera(_delta: float) -> void:
	if cine:
		cam.position = cine_eye
		cam.look_at(cine_look, Vector3.UP)
		sun.position = cam_target
		return
	var off: Vector2 = main.camera.offset * PX
	cam.position = cam_target + CAM_OFFSET + Vector3(off.x, 0, off.y)
	cam.look_at(cam_target + Vector3(off.x, 0.6, off.y), Vector3.UP)
	sun.position = cam_target


func _update_lighting() -> void:
	if indoor:
		if weather_fx:
			weather_fx.emitting = false
			_weather_kind = ""
		return
	var dt: float = main.day_time
	var nt := 0.0
	if dt < 0.6:
		nt = 0.0
	elif dt < 0.7:
		nt = (dt - 0.6) / 0.1
	elif dt < 0.9:
		nt = 1.0
	else:
		nt = 1.0 - (dt - 0.9) / 0.1
	night = nt
	var day_sun := Color(1.0, 0.9, 0.78)
	var dusk_sun := Color(1.0, 0.55, 0.35)
	var night_sun := Color(0.45, 0.55, 0.9)
	var sc := day_sun.lerp(dusk_sun, clampf(nt * 2.0, 0.0, 1.0)).lerp(night_sun, clampf(nt * 2.0 - 1.0, 0.0, 1.0))
	sun.light_color = sc
	sun.light_energy = lerpf(1.0, 0.28, nt)
	env.ambient_light_color = Color(0.42, 0.48, 0.62).lerp(Color(0.25, 0.3, 0.55), nt)
	env.ambient_light_energy = lerpf(0.6, 0.35, nt) + (0.22 * nt if Game.gfx == 0 else 0.0)  # no lamps on Niedrig
	env.fog_light_color = Color(0.32, 0.38, 0.5).lerp(Color(0.06, 0.08, 0.16), nt)
	env.background_color = env.fog_light_color * 0.5
	player_light.light_energy = nt * 1.8
	player_light.omni_range = 7.0
	_pl_base = Vector2(nt * 1.8, 7.0)
	# local biome mood
	var t: Vector2i = world.tile_at(main.player.position)
	var under := world.get_c(t.x, t.y)
	var fogd := 0.016
	if under in [",", "%", "j", "m", "q", "d"]:
		fogd = 0.04
	elif under in ["n", "p"]:
		fogd = 0.028
	var wt: String = main.weather
	match wt:
		"nebel":
			fogd = maxf(fogd, 0.06)
		"sturm":
			fogd = maxf(fogd, 0.05)
			env.fog_light_color = env.fog_light_color.lerp(Color(0.75, 0.8, 0.9), 0.6)
		"sand":
			fogd = maxf(fogd, 0.045)
			env.fog_light_color = env.fog_light_color.lerp(Color(0.75, 0.55, 0.3), 0.7)
		"regen":
			fogd = maxf(fogd, 0.026)
			sun.light_energy *= 0.7
		"asche":
			fogd = maxf(fogd, 0.035)
			env.fog_light_color = env.fog_light_color.lerp(Color(0.25, 0.15, 0.2), 0.6)
			sun.light_energy *= 0.75
	env.fog_density = lerpf(env.fog_density, fogd, 0.02)
	_update_weather_fx(wt)


var weather_fx: CPUParticles3D
var _weather_kind := ""


func _update_weather_fx(wt: String) -> void:
	if weather_fx == null:
		weather_fx = CPUParticles3D.new()
		weather_fx.local_coords = false
		add_child(weather_fx)
	weather_fx.position = cam_target + (Vector3(-8, 4, 2) if wt in ["sturm", "sand"] else Vector3(0, 7, 2))
	if wt == _weather_kind:
		return
	_weather_kind = wt
	if wt == "klar" or wt == "nebel":
		weather_fx.emitting = false
		return
	var qm := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	qm.material = mat
	var p := weather_fx
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(13, 0.5, 10)
	p.gravity = Vector3.ZERO
	p.direction = Vector3(0, -1, 0)
	p.spread = 4.0
	match wt:
		"regen":
			qm.size = Vector2(0.025, 0.45)
			p.amount = 700
			p.lifetime = 0.9
			p.initial_velocity_min = 10.0
			p.initial_velocity_max = 13.0
			p.color = Color(0.7, 0.8, 1.0, 0.45)
		"schnee":
			qm.size = Vector2(0.08, 0.08)
			p.amount = 500
			p.lifetime = 5.0
			p.initial_velocity_min = 1.3
			p.initial_velocity_max = 2.0
			p.spread = 25.0
			p.color = Color(1, 1, 1, 0.85)
		"sturm":
			qm.size = Vector2(0.07, 0.07)
			p.amount = 1100
			p.lifetime = 2.2
			p.direction = Vector3(1, -0.6, 0.2)
			p.initial_velocity_min = 6.0
			p.initial_velocity_max = 9.0
			p.color = Color(1, 1, 1, 0.8)
		"sand":
			qm.size = Vector2(0.06, 0.04)
			p.amount = 900
			p.lifetime = 2.0
			p.direction = Vector3(1, -0.25, 0.1)
			p.initial_velocity_min = 7.0
			p.initial_velocity_max = 10.0
			p.color = Color(0.85, 0.65, 0.4, 0.6)
		"asche":
			qm.size = Vector2(0.06, 0.06)
			p.amount = 450
			p.lifetime = 5.0
			p.spread = 30.0
			p.initial_velocity_min = 0.9
			p.initial_velocity_max = 1.6
			p.color = Color(0.3, 0.25, 0.3, 0.8)
	if wt == "sturm" or wt == "sand":
		p.emission_box_extents = Vector3(13, 4, 10)
	p.amount = maxi(60, int(p.amount * [0.3, 0.65, 1.0][Game.gfx]))
	p.mesh = qm
	p.emitting = true


# ------------------------------------------------------------------ entities
func _find_ap(n: Node) -> AnimationPlayer:
	var r := n.find_children("*", "AnimationPlayer", true, false)
	return r[0] if not r.is_empty() else null


func _loopify(ap: AnimationPlayer) -> void:
	for a in ["Idle", "Running_A", "Running_B", "Walking_A", "Walking_B", "Walking_D_Skeletons", "2H_Melee_Idle", "Unarmed_Idle", "Spellcasting", "Idle_Combat", "Blocking", "Sit_Floor_Idle", "Sit_Chair_Idle"]:
		if ap.has_animation(a):
			ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR


func _hide_meshes(n: Node, names: Array) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if mi.name in names:
			mi.visible = false


func _attach(n: Node3D, path: String, bone := "handslot.r", xf := Transform3D()) -> Node3D:
	var sks := n.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk: Skeleton3D = sks[0]
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	sk.add_child(ba)
	var w := _inst(path)
	w.transform = xf
	ba.add_child(w)
	return w


func _humanoid(path: String, s: float, tint := Color.WHITE) -> Dictionary:
	var n := _inst(path)
	var root := Node3D.new()
	n.scale = Vector3.ONE * s
	root.add_child(n)
	if tint != Color.WHITE:
		_tint_tree(n, tint)
	if path.contains("Rogue"):
		_rogue_recolor(n)
	var ap := _find_ap(n)
	if ap:
		_loopify(ap)
	return {"node": root, "model": n, "ap": ap, "anim": "", "oneshot": 0.0, "human": true}


func _creature(kind: String, tint: Color) -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var px := {"node": root, "body": body, "ap": null, "anim": "", "oneshot": 0.0, "human": false, "parts": {}}
	match kind:
		"bear":
			var bpx := _creature("wolf", tint * Color(1.25, 0.85, 0.6))
			bpx["bear"] = true
			return bpx
		"spider":
			var sb := _std(Color(0.16, 0.13, 0.12) * tint)
			var ab := MeshInstance3D.new()
			var abm := SphereMesh.new()
			abm.radius = 0.24
			abm.height = 0.36
			ab.mesh = abm
			ab.material_override = sb
			ab.position = Vector3(0, 0.3, -0.18)
			body.add_child(ab)
			var hd := MeshInstance3D.new()
			var hdm := SphereMesh.new()
			hdm.radius = 0.14
			hdm.height = 0.24
			hd.mesh = hdm
			hd.material_override = sb
			hd.position = Vector3(0, 0.26, 0.14)
			body.add_child(hd)
			for sx in [-0.05, 0.05, -0.09, 0.09]:
				var ey := MeshInstance3D.new()
				var eym := SphereMesh.new()
				eym.radius = 0.025
				eym.height = 0.05
				ey.mesh = eym
				ey.material_override = _std(Color(1.0, 0.2, 0.1), 3.0)
				ey.position = Vector3(sx, 0.32 if absf(sx) < 0.07 else 0.29, 0.26)
				body.add_child(ey)
			var si := 0
			for side in [-1, 1]:
				for j in 4:
					var piv := Node3D.new()
					piv.position = Vector3(0.1 * side, 0.28, 0.12 - j * 0.09)
					piv.rotation.y = (0.6 - j * 0.4) * side
					body.add_child(piv)
					var lg := MeshInstance3D.new()
					var lgm := BoxMesh.new()
					lgm.size = Vector3(0.42, 0.035, 0.035)
					lg.mesh = lgm
					lg.material_override = sb
					lg.position = Vector3(0.2 * side, -0.1, 0)
					lg.rotation.z = -0.5 * side
					piv.add_child(lg)
					px["parts"]["sleg%d" % si] = piv
					si += 1
		"golem":
			var stone := _std(Color(0.45, 0.43, 0.4) * tint)
			var glow := _std(Color(1.0, 0.6, 0.2) if tint.b < 1.1 else Color(0.4, 0.8, 1.0), 4.0)
			var parts_def := [[Vector3(0, 0.75, 0), Vector3(0.62, 0.6, 0.42)], [Vector3(0, 1.15, 0.05), Vector3(0.32, 0.26, 0.3)],
				[Vector3(-0.42, 0.7, 0), Vector3(0.22, 0.55, 0.24)], [Vector3(0.42, 0.7, 0), Vector3(0.22, 0.55, 0.24)],
				[Vector3(-0.16, 0.25, 0), Vector3(0.22, 0.42, 0.24)], [Vector3(0.16, 0.25, 0), Vector3(0.22, 0.42, 0.24)]]
			var gi := 0
			for pd in parts_def:
				var gm := MeshInstance3D.new()
				var gbm := BoxMesh.new()
				gbm.size = pd[1]
				gm.mesh = gbm
				gm.material_override = stone
				gm.position = pd[0]
				gm.rotation = Vector3(0.05 * gi, 0.1 * gi, -0.04 * gi)
				body.add_child(gm)
				if gi >= 2:
					px["parts"]["glimb%d" % (gi - 2)] = gm
				gi += 1
			var core := MeshInstance3D.new()
			var crm := SphereMesh.new()
			crm.radius = 0.1
			crm.height = 0.2
			core.mesh = crm
			core.material_override = glow
			core.position = Vector3(0, 0.82, 0.21)
			body.add_child(core)
			for sx in [-0.07, 0.07]:
				var ge := MeshInstance3D.new()
				var gem := SphereMesh.new()
				gem.radius = 0.035
				gem.height = 0.07
				ge.mesh = gem
				ge.material_override = glow
				ge.position = Vector3(sx, 1.18, 0.2)
				body.add_child(ge)
		"scorpion":
			var sh := _std(Color(0.55, 0.3, 0.15) * tint)
			var seg_z := [0.15, -0.05, -0.22]
			for z in seg_z:
				var sg := MeshInstance3D.new()
				var sgm := SphereMesh.new()
				sgm.radius = 0.17
				sgm.height = 0.2
				sg.mesh = sgm
				sg.material_override = sh
				sg.position = Vector3(0, 0.18, z)
				body.add_child(sg)
			var tail_piv := Node3D.new()
			tail_piv.position = Vector3(0, 0.2, -0.32)
			body.add_child(tail_piv)
			for i in 4:
				var tsg := MeshInstance3D.new()
				var tsm := SphereMesh.new()
				tsm.radius = 0.08 - i * 0.008
				tsm.height = tsm.radius * 2.0
				tsg.mesh = tsm
				tsg.material_override = sh
				tsg.position = Vector3(0, 0.1 + i * 0.13, -0.08 + i * 0.06)
				tail_piv.add_child(tsg)
			var sting := MeshInstance3D.new()
			var stm := PrismMesh.new()
			stm.size = Vector3(0.08, 0.16, 0.08)
			sting.mesh = stm
			sting.material_override = _std(Color(1.0, 0.5, 0.15), 2.0)
			sting.position = Vector3(0, 0.62, 0.22)
			sting.rotation.x = 2.2
			tail_piv.add_child(sting)
			px["parts"]["tail"] = tail_piv
			for side in [-1, 1]:
				var cl := MeshInstance3D.new()
				var clm := BoxMesh.new()
				clm.size = Vector3(0.1, 0.07, 0.24)
				cl.mesh = clm
				cl.material_override = sh
				cl.position = Vector3(0.2 * side, 0.16, 0.36)
				cl.rotation.y = -0.4 * side
				body.add_child(cl)
				px["parts"]["claw%d" % side] = cl
				for j in 3:
					var sl := MeshInstance3D.new()
					var slm := BoxMesh.new()
					slm.size = Vector3(0.28, 0.03, 0.03)
					sl.mesh = slm
					sl.material_override = sh
					sl.position = Vector3(0.2 * side, 0.1, 0.1 - j * 0.14)
					sl.rotation.z = -0.4 * side
					body.add_child(sl)
		"shade":
			var cloak := MeshInstance3D.new()
			var cm2 := CylinderMesh.new()
			cm2.top_radius = 0.12
			cm2.bottom_radius = 0.34
			cm2.height = 1.0
			cloak.mesh = cm2
			cloak.material_override = _std(Color(0.12, 0.08, 0.2), 0.4, 0.75)
			cloak.position.y = 0.85
			body.add_child(cloak)
			var hood := MeshInstance3D.new()
			var hm2 := SphereMesh.new()
			hm2.radius = 0.17
			hm2.height = 0.34
			hood.mesh = hm2
			hood.material_override = _std(Color(0.1, 0.06, 0.16), 0.3, 0.85)
			hood.position.y = 1.42
			body.add_child(hood)
			for sx in [-0.06, 0.06]:
				var se := MeshInstance3D.new()
				var sem := SphereMesh.new()
				sem.radius = 0.03
				sem.height = 0.06
				se.mesh = sem
				se.material_override = _std(Color(0.8, 0.4, 1.0), 5.0)
				se.position = Vector3(sx, 1.42, 0.14)
				body.add_child(se)
			var shl := _omni()
			shl.light_color = Color(0.6, 0.3, 1.0)
			shl.light_energy = 1.2
			shl.omni_range = 2.5
			shl.position.y = 1.3
			body.add_child(shl)
		"slime":
			var m := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.32
			sm.height = 0.44
			m.mesh = sm
			var col := Color(0.35, 0.75, 0.3) * tint
			m.material_override = _std(col, 0.25, 0.8)
			m.position.y = 0.2
			body.add_child(m)
			for sx in [-0.1, 0.1]:
				var e := MeshInstance3D.new()
				var em := SphereMesh.new()
				em.radius = 0.045
				em.height = 0.09
				e.mesh = em
				e.material_override = _std(Color(0.05, 0.05, 0.05))
				e.position = Vector3(sx, 0.3, 0.26)
				body.add_child(e)
		"toad":
			var m2 := MeshInstance3D.new()
			var sm2 := SphereMesh.new()
			sm2.radius = 0.3
			sm2.height = 0.36
			m2.mesh = sm2
			m2.material_override = _std(Color(0.32, 0.4, 0.18) * tint)
			m2.position.y = 0.18
			body.add_child(m2)
			for sx in [-0.13, 0.13]:
				var e2 := MeshInstance3D.new()
				var em2 := SphereMesh.new()
				em2.radius = 0.07
				em2.height = 0.14
				e2.mesh = em2
				e2.material_override = _std(Color(0.9, 0.75, 0.2), 0.6)
				e2.position = Vector3(sx, 0.36, 0.15)
				body.add_child(e2)
		"wisp":
			var core := MeshInstance3D.new()
			var cm := SphereMesh.new()
			cm.radius = 0.12
			cm.height = 0.24
			core.mesh = cm
			core.material_override = _std(Color(0.6, 0.95, 1.0), 4.0)
			core.position.y = 0.9
			body.add_child(core)
			var halo := MeshInstance3D.new()
			var hm := SphereMesh.new()
			hm.radius = 0.3
			hm.height = 0.6
			halo.mesh = hm
			halo.material_override = _std(Color(0.4, 0.8, 1.0), 1.5, 0.25)
			halo.position.y = 0.9
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(halo)
			var l := _omni()
			l.light_color = Color(0.5, 0.9, 1.0)
			l.light_energy = 1.5
			l.omni_range = 3.0
			l.position.y = 0.9
			body.add_child(l)
		"bat":
			var bm := MeshInstance3D.new()
			var bs := SphereMesh.new()
			bs.radius = 0.12
			bs.height = 0.22
			bm.mesh = bs
			bm.material_override = _std(Color(0.2, 0.15, 0.22) * tint)
			bm.position.y = 1.0
			body.add_child(bm)
			for side in [-1, 1]:
				var pivot := Node3D.new()
				pivot.position = Vector3(0.08 * side, 1.02, 0)
				body.add_child(pivot)
				var wmi := MeshInstance3D.new()
				var wb := BoxMesh.new()
				wb.size = Vector3(0.38, 0.02, 0.22)
				wmi.mesh = wb
				wmi.material_override = _std(Color(0.25, 0.15, 0.25) * tint)
				wmi.position = Vector3(0.19 * side, 0, 0)
				pivot.add_child(wmi)
				px["parts"]["wing%d" % side] = pivot
			for sx in [-0.05, 0.05]:
				var be := MeshInstance3D.new()
				var bem := SphereMesh.new()
				bem.radius = 0.025
				bem.height = 0.05
				be.mesh = bem
				be.material_override = _std(Color(1.0, 0.2, 0.2), 3.0)
				be.position = Vector3(sx, 1.04, 0.1)
				body.add_child(be)
		"wolf":
			var fur := _std(Color(0.36, 0.35, 0.37) * tint)
			var dark := _std(Color(0.2, 0.19, 0.2) * tint)
			var torso := MeshInstance3D.new()
			var tm := CapsuleMesh.new()
			tm.radius = 0.16
			tm.height = 0.72
			torso.mesh = tm
			torso.material_override = fur
			torso.rotation.x = PI / 2
			torso.position = Vector3(0, 0.42, 0)
			body.add_child(torso)
			var head := MeshInstance3D.new()
			var hb := BoxMesh.new()
			hb.size = Vector3(0.24, 0.22, 0.26)
			head.mesh = hb
			head.material_override = fur
			head.position = Vector3(0, 0.56, 0.4)
			body.add_child(head)
			var snout := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(0.12, 0.1, 0.16)
			snout.mesh = sb
			snout.material_override = dark
			snout.position = Vector3(0, 0.5, 0.58)
			body.add_child(snout)
			for sx in [-0.07, 0.07]:
				var ear := MeshInstance3D.new()
				var pm := PrismMesh.new()
				pm.size = Vector3(0.08, 0.12, 0.05)
				ear.mesh = pm
				ear.material_override = dark
				ear.position = Vector3(sx, 0.72, 0.36)
				body.add_child(ear)
				var eye := MeshInstance3D.new()
				var esm := SphereMesh.new()
				esm.radius = 0.025
				esm.height = 0.05
				eye.mesh = esm
				eye.material_override = _std(Color(1.0, 0.8, 0.2), 3.0)
				eye.position = Vector3(sx, 0.6, 0.53)
				body.add_child(eye)
			var li := 0
			for lp in [Vector3(-0.1, 0.3, 0.25), Vector3(0.1, 0.3, 0.25), Vector3(-0.1, 0.3, -0.25), Vector3(0.1, 0.3, -0.25)]:
				var piv := Node3D.new()
				piv.position = lp
				body.add_child(piv)
				var leg := MeshInstance3D.new()
				var lb := BoxMesh.new()
				lb.size = Vector3(0.07, 0.3, 0.08)
				leg.mesh = lb
				leg.material_override = dark
				leg.position = Vector3(0, -0.15, 0)
				piv.add_child(leg)
				px["parts"]["leg%d" % li] = piv
				li += 1
			var tail := MeshInstance3D.new()
			var tlm := CapsuleMesh.new()
			tlm.radius = 0.05
			tlm.height = 0.36
			tail.mesh = tlm
			tail.material_override = fur
			tail.rotation.x = -0.9
			tail.position = Vector3(0, 0.5, -0.45)
			body.add_child(tail)
	return px


func _make_proxy(e: Node) -> Dictionary:
	if e is Player:
		var px := _humanoid("res://assets/chars/Rogue.glb", 0.55)
		px["gear_key"] = ""
		px["body_path"] = "res://assets/chars/Rogue.glb"
		return px
	if e is RemotePlayer:
		var pxr := _humanoid("res://assets/chars/Rogue.glb", 0.55)
		pxr["gear_key"] = ""
		pxr["body_path"] = "res://assets/chars/Rogue.glb"
		return pxr
	if e is FarmAnimal:
		return _farm_animal(e.kind)
	if e is Npc and not e.quest.is_empty():
		var bodies := ["res://assets/chars/Barbarian.glb", "res://assets/chars/Rogue.glb", "res://assets/chars/Rogue_Hooded.glb", "res://assets/chars/Mage.glb", "res://assets/chars/Knight.glb"]
		var wq: Dictionary = e.quest
		var pxw := _humanoid(bodies[int(wq["body"]) % bodies.size()], 0.55)
		_hide_npc_weapons(pxw["model"], "wanderer")
		_npc_style(pxw, hash(str(e.display_name)) ^ int(e.seed_i) ^ hash(str(e.npc_id)))
		return pxw
	if e is Npc:
		var id: String = e.npc_id
		var defs := {
			"elder": ["res://assets/chars/Mage.glb", Color(0.75, 0.72, 0.7)],
			"markt": ["res://assets/chars/Rogue_Hooded.glb", Color(1.2, 0.75, 0.7)],
			"arena": ["res://assets/chars/Knight.glb", Color(1.15, 0.85, 0.6)],
			"greta": ["res://assets/chars/Rogue_Hooded.glb", Color(1.1, 0.95, 0.7)],
			"zimmermann": ["res://assets/chars/Barbarian.glb", Color(1.1, 0.9, 0.7)],
			"wache": ["res://assets/chars/Knight.glb", Color(0.78, 0.82, 0.9)],
			"mage": ["res://assets/chars/Mage.glb", Color(1, 1, 1)],
			"smith": ["res://assets/chars/Barbarian.glb", Color(0.9, 0.85, 0.8)],
			"merchant": ["res://assets/chars/Rogue.glb", Color(1.0, 0.9, 0.75)],
			"hermit": ["res://assets/chars/Rogue_Hooded.glb", Color(0.7, 0.8, 0.65)],
			"hild": ["res://assets/chars/Barbarian.glb", Color(0.8, 0.85, 1.0)],
			"omarin": ["res://assets/chars/Rogue.glb", Color(1.1, 0.9, 0.6)],
			"elva": ["res://assets/chars/Rogue_Hooded.glb", Color(0.8, 1.0, 0.75)],
			"reinhold": ["res://assets/chars/Knight.glb", Color(0.9, 0.9, 1.0)],
			"runa": ["res://assets/chars/Barbarian.glb", Color(0.85, 0.95, 1.15)],
			"kasimir": ["res://assets/chars/Mage.glb", Color(0.7, 0.6, 0.95)],
			"berta": ["res://assets/chars/Rogue_Hooded.glb", Color(0.75, 0.95, 0.6)],
			"tarek": ["res://assets/chars/Barbarian.glb", Color(1.2, 0.75, 0.55)],
			"jorin": ["res://assets/chars/Rogue.glb", Color(1.05, 0.95, 0.75)],
		}
		var d: Array = defs.get(id, defs["elder"])
		var unique := ["zimmermann", "greta", "wache", "elder", "markt", "arena", "hild", "omarin", "elva", "reinhold", "runa", "kasimir", "berta", "tarek", "jorin"]
		var px2 := _humanoid(d[0], 0.55, d[1] if unique.has(id) else Color.WHITE)
		_hide_npc_weapons(px2["model"], id)
		if not unique.has(id):
			_npc_style(px2, hash(id) ^ (int(e.position.x / 16.0) * 7919) ^ (int(e.position.y / 16.0) * 104729), id == "smith")
		return px2
	if e is Boss or e is Witch:
		var v: String = e.variant
		var px3: Dictionary
		if v == "riss":
			var etint: Color = e.tint
			var rk: int = e.rift_k
			if e is Witch:
				px3 = _humanoid(["res://assets/chars/Mage.glb", "res://assets/chars/Rogue_Hooded.glb"][rk % 2], 0.95, etint)
				_hide_meshes(px3["model"], ["Spellbook", "Spellbook_open", "1H_Wand"])
			else:
				var bodies := ["res://assets/skel/Skeleton_Warrior.glb", "res://assets/chars/Barbarian.glb", "res://assets/chars/Knight.glb", "res://assets/skel/Skeleton_Rogue.glb"]
				px3 = _humanoid(bodies[rk % bodies.size()], 1.05 + (0.2 if rk == Story.LAST else 0.0), etint)
				if rk % bodies.size() == 0 or rk % bodies.size() == 3:
					_attach(px3["model"], "res://assets/skel/Skeleton_Axe.gltf")
			var rl := _omni()
			rl.light_color = Color(0.75, 0.35, 1.0)
			rl.light_energy = 2.2
			rl.omni_range = 6.0
			rl.position.y = 2.0
			px3["node"].add_child(rl)
			return px3
		if e is Witch:
			if v == "zirra":
				px3 = _humanoid("res://assets/chars/Mage.glb", 0.95, Color(1.25, 1.0, 0.6))
			else:
				px3 = _humanoid("res://assets/chars/Mage.glb", 0.9, Color(0.55, 0.85, 0.5))
			_hide_meshes(px3["model"], ["Spellbook", "Spellbook_open", "1H_Wand"])
		elif v == "kaldor":
			px3 = _humanoid("res://assets/chars/Knight.glb", 1.0, Color(0.6, 0.8, 1.3))
			_hide_meshes(px3["model"], ["1H_Sword", "1H_Sword_Offhand", "Badge_Shield", "Rectangle_Shield", "Round_Shield", "Spike_Shield"])
		elif v == "schatten":
			px3 = _humanoid("res://assets/skel/Skeleton_Warrior.glb", 1.55, Color(0.5, 0.4, 0.75))
			_attach(px3["model"], "res://assets/skel/Skeleton_Axe.gltf")
		elif v == "see":
			return _sea_serpent()
		elif Boss.WORLD.has(v):
			var wd: Array = Boss.WORLD[v]
			var wpx := _creature(str(wd[1]), wd[2])
			wpx["node"].scale = Vector3.ONE * (2.6 if wd[1] != "golem" else 2.0)
			wpx["ckind"] = wd[1]
			var wl := _omni()
			wl.light_color = Color(1.0, 0.75, 0.4)
			wl.light_energy = 1.5
			wl.omni_range = 4.0
			wl.position.y = 1.5
			wpx["node"].add_child(wl)
			return wpx
		elif v == "abgrund":
			px3 = _humanoid("res://assets/skel/Skeleton_Mage.glb", 1.75, Color(1.15, 0.75, 1.05))
			_attach(px3["model"], "res://assets/skel/Skeleton_Staff.gltf")
			var aura := MeshInstance3D.new()
			var at := TorusMesh.new()
			at.inner_radius = 1.1
			at.outer_radius = 1.35
			aura.mesh = at
			aura.position.y = 0.08
			aura.material_override = _std(Color(0.9, 0.1, 0.3), 3.5)
			px3["node"].add_child(aura)
			var al := _omni()
			al.light_color = Color(1.0, 0.5, 0.65)
			al.light_energy = 5.0
			al.omni_range = 10.0
			al.position = Vector3(0, 3.2, 1.2)
			px3["node"].add_child(al)
		else:
			px3 = _humanoid("res://assets/skel/Skeleton_Mage.glb", 1.0, Color(0.9, 0.85, 1.0))
			_attach(px3["model"], "res://assets/skel/Skeleton_Staff.gltf")
		var bl := _omni()
		bl.light_color = Color(0.7, 0.4, 1.0) if v != "kaldor" else Color(0.5, 0.8, 1.0)
		bl.light_energy = 2.0
		bl.omni_range = 6.0
		bl.position.y = 2.0
		px3["node"].add_child(bl)
		return px3
	if e is Enemy:
		var k: String = e.kind
		var tint: Color = e.tint
		if k == "pirate":
			var ppx := _humanoid(["res://assets/chars/Rogue.glb", "res://assets/chars/Barbarian.glb"][e.get_instance_id() % 2], 0.5, tint * Color(1.0, 0.75, 0.7))
			_attach(ppx["model"], "res://assets/weapons/sword_1handed.gltf")
			return ppx
		if k == "schneemann":
			var snpx := {"node": Node3D.new(), "body": Node3D.new(), "ap": null, "anim": "", "oneshot": 0.0, "human": false, "parts": {}}
			snpx["node"].add_child(snpx["body"])
			var snow := _std(Color(0.95, 0.97, 1.0))
			var ys := [0.25, 0.62, 0.92]
			var rs := [0.28, 0.2, 0.14]
			for si in 3:
				var ball := MeshInstance3D.new()
				var bm2 := SphereMesh.new()
				bm2.radius = rs[si]
				bm2.height = rs[si] * 2.0
				ball.mesh = bm2
				ball.material_override = snow
				ball.position.y = ys[si]
				snpx["body"].add_child(ball)
			var nose := MeshInstance3D.new()
			var nm2 := CylinderMesh.new()
			nm2.top_radius = 0.0
			nm2.bottom_radius = 0.035
			nm2.height = 0.16
			nose.mesh = nm2
			nose.material_override = _std(Color(1.0, 0.5, 0.1))
			nose.rotation.x = PI / 2
			nose.position = Vector3(0, 0.92, 0.18)
			snpx["body"].add_child(nose)
			for sx in [-0.05, 0.05]:
				var eye := MeshInstance3D.new()
				var em2 := SphereMesh.new()
				em2.radius = 0.022
				em2.height = 0.044
				eye.mesh = em2
				eye.material_override = _std(Color(0.05, 0.05, 0.05))
				eye.position = Vector3(sx, 0.97, 0.12)
				snpx["body"].add_child(eye)
			var hat := MeshInstance3D.new()
			var hm2 := CylinderMesh.new()
			hm2.top_radius = 0.09
			hm2.bottom_radius = 0.09
			hm2.height = 0.14
			hat.mesh = hm2
			hat.material_override = _std(Color(0.12, 0.1, 0.1))
			hat.position.y = 1.1
			snpx["body"].add_child(hat)
			return snpx
		if k == "schiff":
			var spx := {"node": Node3D.new(), "body": Node3D.new(), "ap": null, "anim": "", "oneshot": 0.0, "human": false, "parts": {}}
			spx["node"].add_child(spx["body"])
			spx["body"].add_child(_ship_node(Color(0.12, 0.1, 0.12), true))
			spx["body"].scale = Vector3.ONE * 1.3
			return spx
		if k == "skeleton":
			var pick: String = ["res://assets/skel/Skeleton_Minion.glb", "res://assets/skel/Skeleton_Warrior.glb", "res://assets/skel/Skeleton_Rogue.glb"][e.get_instance_id() % 3]
			var px4 := _humanoid(pick, 0.5, tint)
			_attach(px4["model"], "res://assets/skel/Skeleton_Blade.gltf")
			return px4
		if MonsterAI.is_new(k):
			return _monster_v2(e, k, tint)
		return _creature(k, tint)
	if e is Projectile:
		return _projectile_proxy(e.kind)
	if e is Pickup:
		return _pickup_proxy(e.kind)
	return {}


func _hide_npc_weapons(model: Node, id: String) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var nm := str(mi.name)
		var weapon := false
		for w in ["Sword", "Shield", "Axe", "Crossbow", "Dagger", "Wand", "Spellbook", "Mug", "Knife", "Throwable", "Staff"]:
			if nm.contains(w):
				weapon = true
		if id == "wache" and (nm == "1H_Sword" or nm == "Badge_Shield"):
			weapon = false
		if id == "mage" and nm == "2H_Staff":
			weapon = false
		if id == "smith" and nm.contains("Axe") and nm.begins_with("1H"):
			weapon = false
		if weapon:
			mi.visible = false


func _projectile_proxy(kind: String) -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	if kind.begins_with("arrow"):
		var a := _inst("res://assets/weapons/arrow.gltf")
		a.rotation.x = PI / 2
		a.scale = Vector3.ONE * 0.9
		body.add_child(a)
		var acol: Color = {"arrow_fire": Color(1.0, 0.5, 0.15), "arrow_frost": Color(0.5, 0.85, 1.0),
			"arrow_poison": Color(0.5, 1.0, 0.3), "arrow_pierce": Color(0.85, 0.85, 0.95)}.get(kind, Color.BLACK)
		if acol != Color.BLACK:
			var al := _omni()
			al.light_color = acol
			al.light_energy = 1.4
			al.omni_range = 2.2
			body.add_child(al)
			var am := MeshInstance3D.new()
			var asm := SphereMesh.new()
			asm.radius = 0.06
			asm.height = 0.12
			am.mesh = asm
			am.material_override = _std(acol, 4.0)
			body.add_child(am)
		return {"node": root, "body": body, "ap": null, "anim": "", "oneshot": 0.0, "human": false}
	match kind:
		"frostlanze":
			var fm := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.16, 0.6, 0.16)
			fm.mesh = pm
			fm.rotation.x = PI / 2
			fm.material_override = _std(Color(0.6, 0.9, 1.0), 4.0)
			fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(fm)
			var fl := _omni()
			fl.light_color = Color(0.5, 0.85, 1.0)
			fl.light_energy = 2.0
			fl.omni_range = 3.5
			body.add_child(fl)
		"bone":
			var b := _inst("res://assets/halloween/bone_A.gltf")
			b.scale = Vector3.ONE * 1.2
			body.add_child(b)
		_:
			var col: Color = {"fireball": Color(1.0, 0.5, 0.15), "poison": Color(0.5, 1.0, 0.3), "orb": Color(0.5, 0.9, 1.0), "ice": Color(0.7, 0.95, 1.0), "void": Color(0.9, 0.15, 0.35), "kugel": Color(0.12, 0.12, 0.14), "schnee": Color(1.0, 1.0, 1.0), "wasser": Color(0.3, 0.75, 1.0),
				"schattenbolzen": Color(0.65, 0.3, 1.0), "eissplitter": Color(0.6, 0.9, 1.0), "glut": Color(1.0, 0.45, 0.1), "binde": Color(0.9, 0.85, 0.7),
				"sand": Color(0.9, 0.75, 0.45), "spore": Color(0.6, 1.0, 0.3)}.get(kind, Color.WHITE)
			var m := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.14 if kind == "fireball" else 0.1
			sm.height = sm.radius * 2.0
			m.mesh = sm
			m.material_override = _std(col, 5.0)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(m)
			var l := _omni()
			l.light_color = col
			l.light_energy = 2.5 if kind == "fireball" else 1.2
			l.omni_range = 4.0 if kind == "fireball" else 2.5
			body.add_child(l)
	return {"node": root, "body": body, "ap": null, "anim": "", "oneshot": 0.0, "human": false}


func _pickup_proxy(kind: String) -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var path := ""
	var s := 0.4
	var glow := Color(1.0, 0.85, 0.4)
	if Items.is_gear(kind):
		var slot: String = Items.def(kind)["slot"]
		path = {"waffe": "res://assets/weapons/sword_1handed.gltf", "bogen": "res://assets/weapons/crossbow_1handed.gltf",
			"schild": "res://assets/weapons/shield_round.gltf", "amulett": "res://assets/dungeon/coin.gltf.glb",
			"ring": "res://assets/dungeon/coin.gltf.glb"}.get(slot, "res://assets/props/sack.gltf")
		s = 0.35
		glow = Items.rarity_color(kind)
	else:
		match kind:
			"gold":
				path = "res://assets/dungeon/coin_stack_small.gltf.glb"
				s = 0.32
			"trank":
				path = "res://assets/dungeon/bottle_A_labeled_green.gltf.glb"
				s = 0.5
				glow = Color(1.0, 0.3, 0.3)
			"pfeile":
				path = "res://assets/weapons/arrow_bundle.gltf"
				s = 0.5
			"schluessel":
				path = "res://assets/dungeon/key.gltf.glb"
				s = 0.6
			"holz":
				path = "res://assets/props/resource_lumber.gltf"
				s = 0.8
			"erz":
				path = "res://assets/props/resource_stone.gltf"
				s = 0.8
			"kraeuter":
				path = "res://assets/nature/waterplant_B.gltf"
				s = 2.5
				glow = Color(0.4, 0.6, 1.0)
			"splitter":
				glow = Color(0.6, 0.9, 1.0)
			"frostkristall", "sonnenstaub", "rissglas", "golemkern", "essenz", "giftdruese", "spinnenseide", "chitin":
				glow = {"frostkristall": Color(0.5, 0.85, 1.0), "sonnenstaub": Color(1.0, 0.85, 0.3), "rissglas": Color(0.8, 0.4, 1.0),
					"golemkern": Color(1.0, 0.55, 0.2), "essenz": Color(0.6, 0.5, 1.0), "giftdruese": Color(0.5, 1.0, 0.3),
					"spinnenseide": Color(0.9, 0.9, 0.95), "chitin": Color(0.8, 0.45, 0.2)}[kind]
			_ when Items.is_gem(kind):
				glow = Items.GEMS.get(kind.split(":")[1], {"col": Color.WHITE})["col"]
			_:
				path = "res://assets/props/sack.gltf"
				s = 0.45
	if Items.is_gem(kind):
		var gm := MeshInstance3D.new()
		var sm2 := SphereMesh.new()
		sm2.radius = 0.12
		sm2.height = 0.3
		sm2.radial_segments = 6
		sm2.rings = 2
		gm.mesh = sm2
		gm.material_override = _std(glow, 3.0)
		gm.position.y = 0.3
		body.add_child(gm)
	elif kind in ["splitter", "frostkristall", "sonnenstaub", "rissglas", "golemkern", "essenz", "giftdruese", "spinnenseide", "chitin"]:
		var m := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.25, 0.5, 0.12) if kind == "splitter" else Vector3(0.16, 0.28, 0.1)
		m.mesh = pm
		m.material_override = _std(glow, 4.0 if kind == "splitter" else 2.0)
		m.position.y = 0.4 if kind == "splitter" else 0.25
		body.add_child(m)
	elif path != "" and ResourceLoader.exists(path):
		var n := _inst(path)
		n.scale = Vector3.ONE * s
		body.add_child(n)
	var l := _omni()
	l.light_color = glow
	l.light_energy = 1.3 if (Items.is_gear(kind) or kind == "splitter") else 0.5
	l.omni_range = 2.2
	l.position.y = 0.5
	body.add_child(l)
	return {"node": root, "body": body, "ap": null, "anim": "", "oneshot": 0.0, "human": false}


func _play(px: Dictionary, a: String, oneshot := false, speed := 1.0) -> void:
	var ap: AnimationPlayer = px["ap"]
	if ap == null or not ap.has_animation(a):
		return
	if oneshot:
		ap.play(a, 0.08, speed)
		ap.seek(0.0, true)
		px["oneshot"] = ap.get_animation(a).length / speed * 0.92
		px["anim"] = a
		return
	if px["oneshot"] > 0.0:
		return
	if px["anim"] != a:
		ap.play(a, 0.15, speed)
		px["anim"] = a
	else:
		ap.speed_scale = 1.0


const TIER_TINT := [Color(1, 1, 1), Color(0.86, 0.9, 1.0), Color(0.72, 0.88, 1.15), Color(1.15, 0.95, 0.55),
	Color(1.1, 0.78, 0.68), Color(0.85, 0.7, 1.2), Color(0.7, 1.15, 1.2), Color(1.1, 0.6, 1.25), Color(0.95, 0.85, 0.7), Color(1.25, 1.1, 0.8)]
const WEAPON_MODELS := {
	"dolch": ["res://assets/weapons/dagger.gltf", 1.0], "kurzschwert": ["res://assets/weapons/sword_1handed.gltf", 0.8],
	"saebel": ["res://assets/skel/Skeleton_Blade.gltf", 1.0], "langschwert": ["res://assets/weapons/sword_1handed.gltf", 1.0],
	"streitkolben": ["res://assets/weapons/axe_1handed.gltf", 1.0], "kriegsaxt": ["res://assets/weapons/axe_2handed.gltf", 1.0],
	"zweihaender": ["res://assets/weapons/sword_2handed.gltf", 1.0], "kampfstab": ["res://assets/weapons/staff.gltf", 1.0],
	"zauberstab": ["res://assets/weapons/wand.gltf", 1.2], "runenklinge": ["res://assets/weapons/sword_2handed_color.gltf", 0.85],
	"frostklinge": ["res://assets/weapons/sword_2handed.gltf", 1.1],
	"glutklinge": ["res://assets/weapons/sword_1handed.gltf", 1.1], "eiszahn": ["res://assets/weapons/sword_2handed.gltf", 1.05],
	"weltenschneide": ["res://assets/weapons/sword_2handed_color.gltf", 1.0],
}
const PROC_TINT := {"feuerball": Color(1.4, 0.65, 0.3), "frostlanze": Color(0.6, 0.9, 1.45), "kettenblitz": Color(1.3, 1.25, 0.55)}
const SHIELD_MODELS := {
	"holzschild": "res://assets/weapons/shield_round.gltf", "rundschild": "res://assets/weapons/shield_round_color.gltf",
	"eisenschild": "res://assets/weapons/shield_badge.gltf", "turmschild": "res://assets/weapons/shield_square.gltf",
}


var _eq: Dictionary = {}


func _body_for_gear() -> String:
	var abase := Items.base_of(str(_eq.get("ruestung", "")))
	var hbase := Items.base_of(str(_eq.get("helm", "")))
	if abase == "robe" or hbase in ["knochenkrone"] and abase == "":
		return "res://assets/chars/Mage.glb"
	if abase in ["lederwams", "nietenleder"] or (abase == "" and hbase == "kapuze"):
		return "res://assets/chars/Rogue_Hooded.glb" if hbase == "kapuze" else "res://assets/chars/Rogue.glb"
	if abase in ["kettenhemd", "schuppenpanzer"]:
		return "res://assets/chars/Barbarian.glb"
	if abase in ["plattenruestung", "schattenplatte"]:
		return "res://assets/chars/Knight.glb"
	return "res://assets/chars/Rogue.glb"


func _slot_node(model: Node, nm: String) -> Node3D:
	var r := model.find_children(nm, "BoneAttachment3D", true, false)
	return r[0] if not r.is_empty() else null


var _brown_tex: Texture2D


## KayKit's rogue outfit is green; recolour it to leather brown so our hero looks like no one else's.
func _rogue_recolor(model: Node) -> void:
	if _brown_tex == null:
		_brown_tex = load("res://assets/chars/rogue_texture_brown.png")
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		var mat := m.material_override if m.material_override else m.mesh.surface_get_material(0)
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture and str((mat as BaseMaterial3D).albedo_texture.resource_path).contains("rogue"):
			var md: BaseMaterial3D = mat.duplicate()
			md.albedo_texture = _brown_tex
			m.material_override = md


func _tint_mesh(m: MeshInstance3D, tint: Color, emit := 0.0) -> void:
	if m.mesh == null:
		return
	var base_mat := m.mesh.surface_get_material(0)
	if base_mat is BaseMaterial3D:
		var md: BaseMaterial3D = base_mat.duplicate()
		if _brown_tex and md.albedo_texture and str(md.albedo_texture.resource_path).contains("rogue"):
			md.albedo_texture = _brown_tex
		md.albedo_color = tint
		if emit > 0.0:
			md.emission_enabled = true
			md.emission = tint * 0.6
			md.emission_energy_multiplier = emit
		m.material_override = md


## Builds a stand-alone 3D figure of the hero with the current gear (inventory preview).
func make_preview() -> Dictionary:
	_eq = Game.equip
	var body := _body_for_gear()
	var px := _humanoid(body, 1.0)
	px["body_path"] = body
	px["gear_key"] = ""
	_update_player_gear(px)
	var m: Node3D = px["model"]
	m.scale = Vector3.ONE
	_play(px, "Idle", false)
	return px


func _update_player_gear(px: Dictionary, eq: Variant = null) -> void:
	_eq = Game.equip if eq == null else eq
	var look: Dictionary = _eq["_look"] if _eq.has("_look") and typeof(_eq["_look"]) == TYPE_DICTIONARY else Looks.get_look()
	var key := str(_eq) + str(look)
	if key == px.get("gear_key", ""):
		return
	px["gear_key"] = key
	var body := _body_for_gear()
	if px.get("body_path", "") != body:
		px["body_path"] = body
		var old: Node3D = px["model"]
		old.queue_free()
		var n := _inst(body)
		n.scale = old.scale
		px["node"].add_child(n)
		px["model"] = n
		px["ap"] = _find_ap(n)
		if px["ap"]:
			_loopify(px["ap"])
		px["anim"] = ""
		px["oneshot"] = 0.0
		px["flashing"] = false
	var model: Node3D = px["model"]
	var hbase := Items.base_of(str(_eq.get("helm", "")))
	# hide every built-in prop, then show what is equipped
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var nm := str(mi.name)
		var parent_name := str(mi.get_parent().name)
		if parent_name.begins_with("handslot") or nm in ["Mug", "Throwable"]:
			mi.visible = false
		elif nm.contains("Helmet") or nm.contains("Hat"):
			mi.visible = _eq.has("helm") and hbase != "kapuze"
		elif nm.contains("Cape"):
			mi.visible = _eq.has("umhang")
	for k in ["weapon_node", "shield_node"]:
		if px.has(k) and is_instance_valid(px[k]):
			px[k].queue_free()
		px.erase(k)
	var wid := str(_eq.get("waffe", "kurzschwert"))
	var wdef := Items.def(wid)
	var wkey := wid if WEAPON_MODELS.has(wid) else Items.base_of(wid)
	var wm: Array = WEAPON_MODELS.get(wkey, WEAPON_MODELS["langschwert"])
	var rs := _slot_node(model, "handslot_r")
	if rs:
		var w := _inst(wm[0])
		w.scale = Vector3.ONE * float(wm[1])
		rs.add_child(w)
		px["weapon_node"] = w
		var wt := int(wdef.get("tier", 0))
		var wtint: Color = TIER_TINT[wt]
		if wid == "frostklinge":
			wtint = Color(0.6, 0.85, 1.4)
		elif wid == "runenklinge":
			wtint = Color(1.1, 0.9, 1.2)
		var glow := 0.0
		if wt >= 4 or int(wdef.get("rarity", 0)) >= 3:
			glow = 0.6
		if wdef.has("proc"):
			wtint = PROC_TINT.get(str(wdef["proc"]), wtint)
			glow = 1.4
		if wdef.get("legendary", false):
			wtint = Color(1.5, 0.55, 0.5)
			glow = 1.1
		if wtint != Color(1, 1, 1) or glow > 0.0:
			for m in w.find_children("*", "MeshInstance3D", true, false):
				_tint_mesh(m, wtint, glow)
	var sid := str(_eq.get("schild", ""))
	var ls := _slot_node(model, "handslot_l")
	if sid != "" and ls:
		var sp: String = SHIELD_MODELS.get(Items.base_of(sid), "res://assets/weapons/shield_spikes.gltf")
		var sh := _inst(sp)
		ls.add_child(sh)
		px["shield_node"] = sh
		var st := int(Items.def(sid).get("tier", 0))
		if st > 0:
			for m2 in sh.find_children("*", "MeshInstance3D", true, false):
				_tint_mesh(m2, TIER_TINT[st])
	# armor colour by material tier (and dark plate for the unique)
	if body.contains("Rogue"):
		_rogue_recolor(model)
	var aid := str(_eq.get("ruestung", ""))
	var at := int(Items.def(aid).get("tier", 0))
	var tint: Color = TIER_TINT[at]
	if aid == "schattenplatte":
		tint = Color(0.5, 0.42, 0.72)
	elif aid == "":
		tint = Color(0.72, 0.6, 0.5)
	if Items.base_of(aid) in ["lederwams", "nietenleder"]:
		tint = tint * Color(1.0, 0.85, 0.72)
	for mi2 in model.find_children("*", "MeshInstance3D", true, false):
		var nm2 := str(mi2.name)
		if nm2.contains("Body") or nm2.contains("Arm") or nm2.contains("Leg") or nm2.contains("Helmet") or nm2.contains("Cape") or nm2.contains("Hooded"):
			_tint_mesh(mi2, tint, 0.35 if at >= 4 else 0.0)
	apply_look(px, look)


func _sync_entities(delta: float) -> void:
	var seen := {}
	for e in main.entities.get_children():
		if e.is_queued_for_deletion():
			continue
		var id: int = e.get_instance_id()
		seen[id] = true
		if not proxies.has(id):
			var px := _make_proxy(e)
			if px.is_empty():
				continue
			px["last"] = e.position
			px["ent"] = e
			px["t"] = randf() * 10.0
			add_child(px["node"])
			proxies[id] = px
		_update_proxy(proxies[id], e, delta)
	for id in proxies.keys():
		if not seen.has(id):
			var px2: Dictionary = proxies[id]
			proxies.erase(id)
			var ent = px2["ent"]
			var died: bool = is_instance_valid(ent) and ent is Entity and ent.hp <= 0.0 and not (ent is Pickup or ent is Projectile)
			if not is_instance_valid(ent):
				died = px2.get("was_enemy", false) and px2.get("hp", 1.0) <= 0.0
			if died:
				px2["die_t"] = 0.0
				if px2["ap"]:
					px2["oneshot"] = 0.0
					_play(px2, "Death_A", true)
				dying.append(px2)
			else:
				px2["node"].queue_free()


func _update_dying(delta: float) -> void:
	for d in dying:
		d["die_t"] += delta
		var n: Node3D = d["node"]
		if not d["human"]:
			n.scale = Vector3.ONE * maxf(0.01, 1.0 - d["die_t"] * 3.0)
		elif d["die_t"] > 1.4:
			n.position.y -= delta * 0.6
	var keep := []
	for d2 in dying:
		if d2["die_t"] < (2.2 if d2["human"] else 0.35):
			keep.append(d2)
		else:
			d2["node"].queue_free()
	dying = keep


func _update_proxy(px: Dictionary, e: Node, delta: float) -> void:
	var n: Node3D = px["node"]
	px["t"] += delta
	var t: float = px["t"]
	var moved: Vector2 = e.position - px["last"]
	px["last"] = e.position
	var spd := moved.length() / maxf(delta, 0.0001)
	if e is Entity:
		px["hp"] = e.hp
	px["was_enemy"] = e is Enemy or e is Boss or e is Witch
	px["oneshot"] = maxf(0.0, px["oneshot"] - delta)
	var pos := w3(e.position)
	n.position = pos
	if e is Entity and e.naval:
		n.position.y = maxf(pos.y, -0.45) + sin(t * 2.0 + e.position.x * 0.05) * 0.04
	if e is Projectile:
		var v: Vector2 = e.vel
		n.position.y += 0.7
		if v.length() > 0.1:
			n.rotation.y = atan2(v.x, v.y)
		if e.kind == "bone":
			px["body"].rotation.z = t * 14.0
		return
	if e is Pickup:
		px["body"].position.y = 0.12 + sin(t * 3.0) * 0.06
		px["body"].rotation.y = t * 1.6
		return
	# facing
	var face := Vector2.ZERO
	if e is Player or e is RemotePlayer:
		face = e.facing
	elif spd > 4.0:
		face = moved.normalized()
	elif e is Npc and main.player and e.position.distance_to(main.player.position) < 40.0:
		face = (main.player.position - e.position).normalized()
	elif (e is Boss or e is Witch or e is Enemy) and main.player:
		face = (main.player.position - e.position).normalized()
	if face != Vector2.ZERO:
		var target_yaw := atan2(face.x, face.y)
		n.rotation.y = lerp_angle(n.rotation.y, target_yaw, clampf(delta * 14.0, 0.0, 1.0))
	# hit flash
	var fl: float = e.flash if e is Entity else 0.0
	var flashing := fl > 0.0
	if flashing != px.get("flashing", false):
		px["flashing"] = flashing
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = flash_mat if flashing else null
		if flashing and px["human"] and not (e is Player) and not (e is RemotePlayer) and px["oneshot"] <= 0.0:
			_play(px, "Hit_A", true, 1.4)
	if e is Witch:
		n.visible = e.alpha > 0.35
	var scale_k: float = e.draw_scale if e is Enemy else 1.0
	if px["human"]:
		if e is Enemy:
			n.scale = Vector3.ONE * scale_k
		if e is Player or e is RemotePlayer:
			var geq: Dictionary = Game.equip if e is Player else e.equip
			_update_player_gear(px, geq)
			_update_mount(px, bool(e.get("mounted")), spd, t)
			_update_boat(px, bool(e.get("sailing")))
			if e.swing_t > px.get("swing", 0.0) + 0.01:
				var wb := Items.base_of(str(geq.get("waffe", "")))
				var atk := "2H_Melee_Attack_Slice" if wb in ["zweihaender", "kriegsaxt"] else ("1H_Melee_Attack_Slice_Diagonal" if randf() < 0.5 else "1H_Melee_Attack_Slice_Horizontal")
				_play(px, atk, true, 1.8)
			px["swing"] = e.swing_t
		if e is Enemy and MonsterAI.is_new(e.kind):
			var eai: String = e.ai
			if eai != px.get("last_ai", ""):
				px["last_ai"] = eai
				var an: String = {"slam": "2H_Melee_Attack_Chop", "lunge": "1H_Melee_Attack_Stab", "aim": "1H_Ranged_Shoot",
					"bash": "1H_Melee_Attack_Chop", "strike": "2H_Melee_Attack_Slice", "rise": "Lie_StandUp", "fade": "Dodge_Backward"}.get(eai, "")
				if an != "":
					_play(px, an, true, 1.0)
			if e.kind == "beschwoerer" and int(px.get("sn", 0)) != int(e.ai_n):
				px["sn"] = int(e.ai_n)
				_play(px, "Spellcast_Summon", true, 1.2)
			n.visible = not (e.kind == "phantom" and eai == "fade")
		if (e is Boss or e is Witch) and px["oneshot"] <= 0.0:
			var md: String = e.mode
			if md in ["telegraph", "cast", "ring", "summon"]:
				_play(px, "Spellcast_Long" if e is Witch else "2H_Melee_Attack_Spin", true, 1.0)
			elif md == "stunned":
				_play(px, "Hit_B", true, 0.6)
		if px.has("mount"):
			_play(px, "Sit_Chair_Idle", false)
			if px["ap"] and px["oneshot"] <= 0.0:
				px["ap"].speed_scale = 1.0
			return
		if spd > 8.0:
			_play(px, "Running_A", false)
			var ap: AnimationPlayer = px["ap"]
			if ap and px["oneshot"] <= 0.0:
				ap.speed_scale = clampf(spd / 70.0, 0.6, 1.6)
		else:
			_play(px, "Idle" if not (e is Enemy or e is Boss) else ("Idle_Combat" if px["ap"] and px["ap"].has_animation("Idle_Combat") else "Idle"), false)
		return
	# procedural creatures
	var body: Node3D = px["body"]
	body.scale = Vector3.ONE * scale_k * (1.45 if px.get("bear", false) else 1.0)
	var bob: float = e.bob if e is Entity else 0.0
	if px.get("serpent", false):
		var hd: Node3D = px["parts"]["head"]
		hd.rotation.x = sin(t * 1.7) * 0.15
		body.rotation.z = sin(t * 0.9) * 0.08
		for i in 3:
			var cl: Node3D = px["parts"]["coil%d" % i]
			cl.position.y = -0.1 + sin(t * 2.0 + i * 1.2) * 0.15
		return
	if px.has("fkind"):
		var walk := spd > 3.0
		var sw4 := sin(t * (16.0 if px["fkind"] == "huhn" else 9.0)) * 0.5 if walk else 0.0
		for i in 4:
			if px["parts"].has("leg%d" % i):
				(px["parts"]["leg%d" % i] as Node3D).rotation.x = sw4 * (1.0 if i in [0, 3] else -1.0)
		if px["parts"].has("head"):
			var hd2: Node3D = px["parts"]["head"]
			hd2.rotation.x = (0.6 if fmod(t + float(e.idx), 6.0) < 1.2 else 0.0) if not walk else sin(t * 16.0) * 0.15
		body.position.y = absf(sin(t * 16.0)) * 0.03 if walk else 0.0
		return
	if px.has("ckind") and _animate_v2(px, e, t, spd, body, scale_k):
		return
	match px.get("ckind", e.kind if e is Enemy else ""):
		"slime", "toad":
			body.position.y = -bob * PX * 1.2
			var sq := 1.0 + bob * 0.04
			body.scale = Vector3(scale_k / sqrt(maxf(sq, 0.3)), scale_k * sq, scale_k / sqrt(maxf(sq, 0.3)))
		"bat":
			body.position.y = sin(t * 3.0) * 0.12
			var flap := sin(t * 22.0) * 0.8
			if px["parts"].has("wing-1"):
				px["parts"]["wing-1"].rotation.z = -flap
				px["parts"]["wing1"].rotation.z = flap
		"wisp", "shade":
			body.position.y = sin(t * 2.5) * 0.15
		"spider":
			var sw2 := sin(t * 24.0) * 0.35 if spd > 8.0 else 0.0
			for i in 8:
				var lg2: Node3D = px["parts"]["sleg%d" % i]
				lg2.rotation.x = sw2 * (1.0 if i % 2 == 0 else -1.0)
		"golem":
			var sw3 := sin(t * 6.0) * 0.35 if spd > 4.0 else 0.0
			for i in 4:
				var gl: Node3D = px["parts"]["glimb%d" % i]
				gl.rotation.x = sw3 * (1.0 if i in [0, 3] else -1.0)
			body.position.y = absf(sin(t * 6.0)) * 0.05 if spd > 4.0 else 0.0
		"scorpion":
			px["parts"]["tail"].rotation.x = sin(t * 3.0) * 0.15
			body.position.y = absf(sin(t * 18.0)) * 0.02 if spd > 8.0 else 0.0
		"wolf", "bear":
			var sw := sin(t * 14.0) * 0.6 if spd > 8.0 else 0.0
			for i in 4:
				var leg: Node3D = px["parts"]["leg%d" % i]
				leg.rotation.x = sw * (1.0 if i in [0, 3] else -1.0)
			body.position.y = absf(sin(t * 14.0)) * 0.04 if spd > 8.0 else 0.0


var _parked_boat: Node3D
var _home_root: Node3D


## Trophies and garden in your own house (rebuilt when they change).
func refresh_home() -> void:
	if _home_root and is_instance_valid(_home_root):
		_home_root.queue_free()
	_home_root = null
	if main.map_name != Home.NAME:
		return
	_home_root = Node3D.new()
	static_root.add_child(_home_root)
	_place_deco()
	var stone := _std(Color(0.5, 0.47, 0.44))
	for i in Home.TROPHY_TILES.size():
		var tt: Vector2i = Home.TROPHY_TILES[i]
		var ped := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.3
		pm.bottom_radius = 0.38
		pm.height = 0.7
		pm.radial_segments = 8
		ped.mesh = pm
		ped.material_override = stone
		ped.position = Vector3(tt.x + 0.5, 0.35, tt.y + 0.5)
		_home_root.add_child(ped)
		var tr: Array = Home.TROPHIES[i]
		if not Game.flags.get(tr[0], false):
			continue
		var col: Color = tr[2]
		var item: Node3D
		var gem := MeshInstance3D.new()
		if i % 2 == 0:
			var sph := SphereMesh.new()
			sph.radius = 0.2
			sph.height = 0.4
			gem.mesh = sph
		else:
			var pr := PrismMesh.new()
			pr.size = Vector3(0.3, 0.45, 0.3)
			gem.mesh = pr
		gem.material_override = _std(col, 2.5)
		item = gem
		item.position = Vector3(tt.x + 0.5, 0.95, tt.y + 0.5)
		_home_root.add_child(item)
		var l := _omni()
		l.light_color = col
		l.light_energy = 0.9
		l.omni_range = 2.2
		l.position = Vector3(tt.x + 0.5, 1.4, tt.y + 0.5)
		_home_root.add_child(l)
	var soil := _std(Color(0.26, 0.17, 0.1))
	for i in Home.BED_TILES.size():
		var bt: Vector2i = Home.BED_TILES[i]
		var bed := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.9, 0.22, 0.9)
		bed.mesh = bm
		bed.material_override = soil
		bed.position = Vector3(bt.x + 0.5, 0.11, bt.y + 0.5)
		_home_root.add_child(bed)
		var g: float = Home.growth(i)
		if g < 0.0:
			continue
		var herb: bool = str(Home.bed(i)["seed"]) == "kraeuter"
		for k in 3:
			var pl := MeshInstance3D.new()
			var sm := SphereMesh.new()
			var r := 0.06 + 0.12 * g
			sm.radius = r
			sm.height = r * (2.4 if herb else 1.2)
			pl.mesh = sm
			pl.material_override = _std(Color(0.3, 0.75, 0.3) if herb else Color(0.75, 0.35, 0.3), 0.6 if g >= 1.0 else 0.0)
			pl.position = Vector3(bt.x + 0.25 + k * 0.25, 0.22 + r * 0.8, bt.y + 0.5 + (0.15 if k == 1 else -0.1))
			_home_root.add_child(pl)


## Nhyra, the sea mother: a huge serpent whose coils break the surface.
func _sea_serpent() -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var skin := _std(Color(0.12, 0.42, 0.45))
	var belly := _std(Color(0.55, 0.75, 0.6))
	var px := {"node": root, "body": body, "ap": null, "anim": "", "oneshot": 0.0, "human": false, "parts": {}, "serpent": true}
	for i in 3:
		var coil := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.55 - i * 0.08
		tm.outer_radius = 0.95 - i * 0.1
		coil.mesh = tm
		coil.material_override = skin
		coil.rotation.z = PI / 2
		coil.position = Vector3(0, -0.1, -1.0 - i * 1.3)
		body.add_child(coil)
		px["parts"]["coil%d" % i] = coil
	var neck := MeshInstance3D.new()
	var nm := CylinderMesh.new()
	nm.top_radius = 0.35
	nm.bottom_radius = 0.55
	nm.height = 2.2
	neck.mesh = nm
	neck.material_override = skin
	neck.position = Vector3(0, 1.0, 0)
	neck.rotation.x = 0.25
	body.add_child(neck)
	var throat := MeshInstance3D.new()
	var thm := CylinderMesh.new()
	thm.top_radius = 0.28
	thm.bottom_radius = 0.42
	thm.height = 2.0
	throat.mesh = thm
	throat.material_override = belly
	throat.position = Vector3(0, 0.95, 0.12)
	throat.rotation.x = 0.25
	body.add_child(throat)
	var head := Node3D.new()
	head.position = Vector3(0, 2.2, 0.35)
	body.add_child(head)
	px["parts"]["head"] = head
	var skull := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.5
	hm.height = 0.8
	skull.mesh = hm
	skull.material_override = skin
	skull.scale = Vector3(1.0, 0.8, 1.4)
	head.add_child(skull)
	var jaw := MeshInstance3D.new()
	var jm := PrismMesh.new()
	jm.size = Vector3(0.7, 0.3, 0.8)
	jaw.mesh = jm
	jaw.material_override = belly
	jaw.rotation.x = PI
	jaw.position = Vector3(0, -0.2, 0.45)
	head.add_child(jaw)
	for sx in [-0.5, 0.5]:
		var fin := MeshInstance3D.new()
		var fm := PrismMesh.new()
		fm.size = Vector3(0.1, 0.7, 0.6)
		fin.mesh = fm
		fin.material_override = _std(Color(0.2, 0.6, 0.6), 0.6)
		fin.position = Vector3(sx, 0.35, -0.1)
		fin.rotation.z = -sx * 0.8
		head.add_child(fin)
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.08
		em.height = 0.16
		eye.mesh = em
		eye.material_override = _std(Color(1.0, 0.85, 0.2), 6.0)
		eye.position = Vector3(sx * 0.6, 0.1, 0.45)
		head.add_child(eye)
	var gl := _omni()
	gl.light_color = Color(0.4, 0.9, 1.0)
	gl.light_energy = 3.0
	gl.omni_range = 8.0
	gl.position.y = 2.5
	root.add_child(gl)
	return px


## A small sailing ship built from primitives (no ship models in the asset kits).
func _ship_node(sail_col: Color, pirate: bool) -> Node3D:
	var root := Node3D.new()
	var wood := _std(Color(0.42, 0.28, 0.17) if not pirate else Color(0.2, 0.15, 0.12))
	var hull := MeshInstance3D.new()
	var hm := PrismMesh.new()
	hm.size = Vector3(1.1, 0.5, 2.2)
	hull.mesh = hm
	hull.material_override = wood
	hull.rotation.x = PI
	hull.position.y = 0.25
	root.add_child(hull)
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.95, 0.12, 1.9)
	deck.mesh = dm
	deck.material_override = _std(Color(0.55, 0.4, 0.25) if not pirate else Color(0.3, 0.22, 0.16))
	deck.position.y = 0.48
	root.add_child(deck)
	var bow := MeshInstance3D.new()
	var bm := PrismMesh.new()
	bm.size = Vector3(0.95, 0.5, 0.6)
	bow.mesh = bm
	bow.material_override = wood
	bow.rotation.x = PI / 2
	bow.position = Vector3(0, 0.42, 1.2)
	root.add_child(bow)
	var mast := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.04
	mm.bottom_radius = 0.06
	mm.height = 2.0 if pirate else 1.6
	mast.mesh = mm
	mast.material_override = wood
	mast.position = Vector3(0, 0.5 + mm.height / 2.0, 0.1)
	root.add_child(mast)
	var sail := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(1.1 if pirate else 0.9, 1.0 if pirate else 0.8, 0.03)
	sail.mesh = sm
	sail.material_override = _std(sail_col)
	sail.position = Vector3(0, 1.35 if pirate else 1.2, 0.05)
	root.add_child(sail)
	if pirate:
		var fl := _inst("res://assets/props/flag_red.gltf")
		fl.position = Vector3(0, 2.4, 0.1)
		fl.scale = Vector3.ONE * 0.6
		root.add_child(fl)
		for sx in [-0.5, 0.5]:
			var cn := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.07
			cm.bottom_radius = 0.09
			cm.height = 0.4
			cn.mesh = cm
			cn.material_override = _std(Color(0.1, 0.1, 0.11))
			cn.rotation.z = PI / 2
			cn.position = Vector3(sx, 0.55, -0.2)
			root.add_child(cn)
	return root


## The hero's boat: under the hero while sailing, parked at the shore otherwise (sea map only).
func _update_boat(px: Dictionary, on: bool) -> void:
	var has: bool = px.has("boat")
	if on and not has:
		var bt := _ship_node(Color(0.92, 0.88, 0.78), false)
		bt.position.y = -0.1
		px["node"].add_child(bt)
		px["boat"] = bt
	elif not on and has:
		px["boat"].queue_free()
		px.erase("boat")
	var model: Node3D = px["model"]
	if on:
		model.position.y = 0.4
	elif not px.has("mount"):
		model.position.y = 0.0
	if main.map_name != Sea.NAME or main.player == null:
		return
	if not on and main.player.sailing == false:
		if _parked_boat == null or not is_instance_valid(_parked_boat):
			_parked_boat = _ship_node(Color(0.92, 0.88, 0.78), false)
			static_root.add_child(_parked_boat)
		_parked_boat.visible = true
		var bp: Vector2 = main.boat_pos
		_parked_boat.position = Vector3(bp.x * PX, -0.42 + sin(Time.get_ticks_msec() * 0.002) * 0.04, bp.y * PX)
	elif _parked_boat and is_instance_valid(_parked_boat):
		_parked_boat.visible = false


## Riding wolf under the hero: a big dark wolf, the hero sits higher.
func _update_mount(px: Dictionary, on: bool, spd: float, t: float) -> void:
	var has: bool = px.has("mount")
	if on and not has:
		var mp := _creature("wolf", Color(0.55, 0.5, 0.6))
		mp["node"].scale = Vector3.ONE * 1.45
		px["node"].add_child(mp["node"])
		px["mount"] = mp
	elif not on and has:
		px["mount"]["node"].queue_free()
		px.erase("mount")
	var model: Node3D = px["model"]
	model.position.y = 0.5 if on else 0.0
	if on:
		var mp2: Dictionary = px["mount"]
		var sw := sin(t * 12.0) * 0.6 if spd > 8.0 else 0.0
		for i in 4:
			var leg: Node3D = mp2["parts"]["leg%d" % i]
			leg.rotation.x = sw * (1.0 if i in [0, 3] else -1.0)
		mp2["body"].position.y = absf(sin(t * 12.0)) * 0.03 if spd > 8.0 else 0.0


func on_action(a: String) -> void:
	if main.player == null:
		return
	if a != "hurt":
		Net.share_action(a)
	_action_on(main.player, a)


func on_remote_action(n: Node, a: String) -> void:
	_action_on(n, a)


func _action_on(e: Node, a: String) -> void:
	var id: int = e.get_instance_id()
	if not proxies.has(id):
		return
	match a:
		"shoot":
			_play(proxies[id], "1H_Ranged_Shoot", true, 1.8)
		"cast":
			_play(proxies[id], "Spellcast_Shoot", true, 1.6)
		"drink":
			_play(proxies[id], "Use_Item", true, 1.5)
		"spin":
			_play(proxies[id], "2H_Melee_Attack_Spin", true, 1.8)
		"dash":
			_play(proxies[id], "Dodge_Forward", true, 1.6)
		"dodge":
			_play(proxies[id], "Dodge_Forward", true, 2.2)
		"heavy":
			_play(proxies[id], "2H_Melee_Attack_Chop", true, 1.4)
		"hurt":
			if proxies[id]["oneshot"] <= 0.0:
				_play(proxies[id], "Hit_A", true, 1.6)


# ------------------------------------------------------------------ screen projection for 2D overlay
func to_screen(p: Vector2, lift := 0.0) -> Vector2:
	return cam.unproject_position(w3(p, lift))


func on_screen(p: Vector2) -> bool:
	return not cam.is_position_behind(w3(p))


# ------------------------------------------------------------------ individual NPC looks
const NPC_CLOTH := [Color("a8483a"), Color("4a6fa8"), Color("5f9447"), Color("9a7038"), Color("7a4a9a"), Color("3a8a88"),
	Color("b09a48"), Color("80808a"), Color("b46a80"), Color("4a4a5a"), Color("c88a48"), Color("4a8a6a"),
	Color("8a3050"), Color("6a8ab0"), Color("a0a070"), Color("604030")]
const NPC_SKIN := [Color(1, 1, 1), Color(1.06, 0.94, 0.86), Color(0.86, 0.72, 0.62), Color(0.68, 0.53, 0.44), Color(1.08, 1.02, 0.97), Color(0.95, 0.82, 0.7)]
const NPC_HATS := {"Barbarian_Hat": "res://assets/chars/Barbarian.glb", "Mage_Hat": "res://assets/chars/Mage.glb", "Knight_Helmet": "res://assets/chars/Knight.glb"}
const NPC_CAPES := {"Barbarian_Cape": "res://assets/chars/Barbarian.glb", "Mage_Cape": "res://assets/chars/Mage.glb", "Knight_Cape": "res://assets/chars/Knight.glb", "Rogue_Cape": "res://assets/chars/Rogue.glb"}
var _gray_tex := {}
var _part_cache := {}


## Desaturated copy of a character texture so clothes can take any colour.
func _gray_of(tex: Texture2D) -> Texture2D:
	var key := str(tex.resource_path) if tex.resource_path != "" else str(tex.get_rid())
	if _gray_tex.has(key):
		return _gray_tex[key]
	var img := tex.get_image()
	if img == null:
		return tex
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			l = clampf(0.3 + l * 0.95, 0.0, 1.0)
			img.set_pixel(x, y, Color(lerpf(l, c.r, 0.15), lerpf(l, c.g, 0.15), lerpf(l, c.b, 0.15), c.a))
	var it := ImageTexture.create_from_image(img)
	_gray_tex[key] = it
	return it


func _part_mesh(path: String, nm: String) -> Array:
	var key := path + "|" + nm
	if not _part_cache.has(key):
		var src := _inst(path)
		var found: Array = []
		for mi in src.find_children(nm, "MeshInstance3D", true, false):
			found = [mi.mesh, (mi as MeshInstance3D).transform]
			break
		src.free()
		_part_cache[key] = found
	return _part_cache[key]


func _recolor(m: MeshInstance3D, col: Color) -> void:
	if m.mesh == null:
		return
	var mat := m.material_override if m.material_override else m.mesh.surface_get_material(0)
	if not (mat is BaseMaterial3D):
		return
	var md: BaseMaterial3D = mat.duplicate()
	if md.albedo_texture:
		md.albedo_texture = _gray_of(md.albedo_texture)
	md.albedo_color = col
	m.material_override = md


## Gives an NPC its own clothes colours, skin tone, hat, cape and build (stable per seed).
func _npc_style(px: Dictionary, seed_v: int, allow_helmet := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var model: Node3D = px["model"]
	var c1: Color = NPC_CLOTH[rng.randi() % NPC_CLOTH.size()]
	var c2: Color = NPC_CLOTH[rng.randi() % NPC_CLOTH.size()]
	var c3: Color = NPC_CLOTH[rng.randi() % NPC_CLOTH.size()]
	c2 = c2.darkened(0.25)
	var skin: Color = NPC_SKIN[rng.randi() % NPC_SKIN.size()]
	var head_node: Node3D = null
	var chest_node: Node3D = null
	for n in model.find_children("*", "BoneAttachment3D", true, false):
		if str(n.name) == "head":
			head_node = n
		elif str(n.name) == "chest":
			chest_node = n
	var hat_roll := rng.randf()
	var cape_roll := rng.randf()
	var hat_pick: String = ["Barbarian_Hat", "Mage_Hat", "Knight_Helmet" if allow_helmet else "Barbarian_Hat"][rng.randi() % 3]
	var cape_pick: String = NPC_CAPES.keys()[rng.randi() % NPC_CAPES.size()]
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		var nm := str(m.name)
		if nm.contains("Head"):
			if skin != Color(1, 1, 1):
				var mat := m.material_override if m.material_override else (m.mesh.surface_get_material(0) if m.mesh else null)
				if mat is BaseMaterial3D:
					var md: BaseMaterial3D = mat.duplicate()
					md.albedo_color = md.albedo_color * skin
					m.material_override = md
		elif nm.ends_with("_Body"):
			_recolor(m, c1 * 1.25)
		elif nm.contains("Arm"):
			_recolor(m, c1.lightened(0.15) * 1.2)
		elif nm.contains("Leg"):
			_recolor(m, c2 * 1.3)
		elif nm.ends_with("_Hat") or nm.ends_with("_Helmet"):
			if hat_roll < 0.4:
				m.visible = false
			else:
				_recolor(m, c3 * 1.3)
		elif nm.ends_with("_Cape"):
			if cape_roll < 0.35:
				m.visible = false
			else:
				_recolor(m, c3 * 1.2)
	# borrowed hat for bare heads (Rogue models have none of their own)
	var has_hat := false
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var nm2 := str(mi.name)
		if (nm2.ends_with("_Hat") or nm2.ends_with("_Helmet")) and mi.visible:
			has_hat = true
	var hooded := false
	for mi in model.find_children("*Hooded*", "MeshInstance3D", true, false):
		hooded = true
	if not has_hat and not hooded and head_node and hat_roll > 0.7:
		var pm := _part_mesh(NPC_HATS[hat_pick], hat_pick)
		if not pm.is_empty():
			var h := MeshInstance3D.new()
			h.mesh = pm[0]
			h.transform = pm[1]
			head_node.add_child(h)
			_recolor(h, c3 * 1.3)
	var has_cape := false
	for mi in model.find_children("*_Cape", "MeshInstance3D", true, false):
		if mi.visible:
			has_cape = true
	if not has_cape and chest_node and cape_roll > 0.75:
		var pc := _part_mesh(NPC_CAPES[cape_pick], cape_pick)
		if not pc.is_empty():
			var cp := MeshInstance3D.new()
			cp.mesh = pc[0]
			cp.transform = pc[1]
			chest_node.add_child(cp)
			_recolor(cp, c3 * 1.2)
	# build: height and width
	var s := rng.randf_range(0.9, 1.1)
	var wdt := rng.randf_range(0.9, 1.12)
	model.scale = Vector3(model.scale.x * s * wdt, model.scale.y * s, model.scale.z * s * wdt)


# ------------------------------------------------------------------ v2.0 monsters
func _only_weapons(model: Node, keep: Array) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var par := str(mi.get_parent().name)
		if par.begins_with("handslot"):
			mi.visible = keep.has(str(mi.name))


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	m.scale = scl
	parent.add_child(m)
	return m


func _sphere(r: float, h := -1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 if h < 0.0 else h
	s.radial_segments = 16
	s.rings = 8
	return s


func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b


func _cone(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 10
	return c


func _monster_v2(e: Node, k: String, tint: Color) -> Dictionary:
	match k:
		"wegelagerer":
			var px := _humanoid("res://assets/chars/Rogue_Hooded.glb", 0.5, tint * Color(0.8, 0.75, 0.7))
			_only_weapons(px["model"], ["Knife", "Knife_Offhand"])
			return px
		"schuetze":
			var px2 := _humanoid("res://assets/chars/Rogue.glb", 0.5, tint * Color(0.85, 0.8, 0.75))
			_only_weapons(px2["model"], ["1H_Crossbow"])
			return px2
		"barbar":
			var px3 := _humanoid("res://assets/chars/Barbarian.glb", 0.62, tint * Color(1.0, 0.85, 0.75))
			_only_weapons(px3["model"], ["2H_Axe"])
			return px3
		"knochenritter":
			var px4 := _humanoid("res://assets/skel/Skeleton_Warrior.glb", 0.56, tint * Color(0.85, 0.85, 0.95))
			_attach(px4["model"], "res://assets/skel/Skeleton_Blade.gltf")
			_attach(px4["model"], "res://assets/skel/Skeleton_Shield_Large_A.gltf", "handslot.l")
			return px4
		"beschwoerer":
			var px5 := _humanoid("res://assets/skel/Skeleton_Mage.glb", 0.52, tint * Color(0.9, 0.8, 1.1))
			_attach(px5["model"], "res://assets/skel/Skeleton_Staff.gltf")
			var gl := _omni()
			gl.light_color = Color(0.6, 0.3, 1.0)
			gl.light_energy = 1.3
			gl.omni_range = 2.5
			gl.position.y = 1.4
			px5["node"].add_child(gl)
			return px5
		"mumie":
			var px6 := _humanoid("res://assets/skel/Skeleton_Minion.glb", 0.52, tint * Color(1.25, 1.1, 0.8))
			# bandage wraps
			var band := _std(Color(0.85, 0.78, 0.6) * tint)
			var root6: Node3D = px6["node"]
			for i in 5:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.17
				ring.outer_radius = 0.21
				_mesh(root6, ring, band, Vector3(0, 0.35 + i * 0.16, 0), Vector3(0.25 * (i % 2 - 0.5), 0, 0.2 * (i % 3 - 1)))
			return px6
		"phantom":
			var px7 := _humanoid("res://assets/chars/Knight.glb", 0.55, Color(0.45, 0.35, 0.8))
			_only_weapons(px7["model"], ["2H_Sword"])
			for mi in px7["model"].find_children("*", "MeshInstance3D", true, false):
				var m: MeshInstance3D = mi
				var mat := m.material_override if m.material_override else (m.mesh.surface_get_material(0) if m.mesh else null)
				if mat is BaseMaterial3D:
					var md: BaseMaterial3D = mat.duplicate()
					md.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					md.albedo_color = Color(0.5, 0.4, 0.95, 0.55)
					md.emission_enabled = true
					md.emission = Color(0.35, 0.2, 0.8)
					md.emission_energy_multiplier = 0.6
					m.material_override = md
			var pl := _omni()
			pl.light_color = Color(0.55, 0.3, 1.0)
			pl.light_energy = 1.4
			pl.omni_range = 2.6
			pl.position.y = 1.2
			px7["node"].add_child(pl)
			return px7
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var px := {"node": root, "body": body, "ap": null, "anim": "", "oneshot": 0.0, "human": false, "parts": {}, "ckind": k}
	match k:
		"keiler":
			var fur := _std(Color(0.38, 0.26, 0.18) * tint)
			var dark := _std(Color(0.2, 0.14, 0.1) * tint)
			var tusk := _std(Color(0.95, 0.92, 0.82))
			_mesh(body, _box(Vector3(0.42, 0.38, 0.72)), fur, Vector3(0, 0.42, 0))
			_mesh(body, _box(Vector3(0.36, 0.2, 0.5)), dark, Vector3(0, 0.66, -0.02))   # bristly back
			var head := Node3D.new()
			head.position = Vector3(0, 0.42, 0.42)
			body.add_child(head)
			_mesh(head, _box(Vector3(0.32, 0.3, 0.3)), fur, Vector3.ZERO)
			_mesh(head, _box(Vector3(0.18, 0.14, 0.12)), _std(Color(0.55, 0.38, 0.32)), Vector3(0, -0.04, 0.2))
			for sx in [-1, 1]:
				_mesh(head, _cone(0.03, 0.18), tusk, Vector3(0.09 * sx, -0.04, 0.2), Vector3(-0.6, 0, 0.5 * sx))
				_mesh(head, _sphere(0.025), _std(Color(1.0, 0.3, 0.1), 3.0), Vector3(0.1 * sx, 0.06, 0.15))
				_mesh(head, PrismMesh.new(), dark, Vector3(0.11 * sx, 0.2, -0.05), Vector3.ZERO, Vector3(0.08, 0.1, 0.05))
			px["parts"]["head"] = head
			var li := 0
			for lp in [Vector3(-0.13, 0.26, 0.24), Vector3(0.13, 0.26, 0.24), Vector3(-0.13, 0.26, -0.24), Vector3(0.13, 0.26, -0.24)]:
				var piv := Node3D.new()
				piv.position = lp
				body.add_child(piv)
				_mesh(piv, _box(Vector3(0.09, 0.26, 0.1)), dark, Vector3(0, -0.13, 0))
				px["parts"]["leg%d" % li] = piv
				li += 1
		"harpyie":
			var feather := _std(Color(0.55, 0.5, 0.62) * tint)
			var skin := _std(Color(0.85, 0.72, 0.62) * tint)
			_mesh(body, _sphere(0.2, 0.46), feather, Vector3(0, 0.9, 0))
			_mesh(body, _sphere(0.13), skin, Vector3(0, 1.22, 0.04))
			_mesh(body, _cone(0.1, 0.22), _std(Color(0.85, 0.75, 0.9) * tint), Vector3(0, 1.38, -0.02), Vector3(-0.3, 0, 0))
			for sx in [-1, 1]:
				_mesh(body, _sphere(0.025), _std(Color(1.0, 0.85, 0.2), 3.0), Vector3(0.05 * sx, 1.24, 0.12))
				var wpiv := Node3D.new()
				wpiv.position = Vector3(0.16 * sx, 1.0, 0)
				body.add_child(wpiv)
				_mesh(wpiv, _box(Vector3(0.6, 0.04, 0.34)), feather, Vector3(0.3 * sx, 0, -0.05), Vector3(0, 0, 0.1 * sx))
				_mesh(wpiv, _box(Vector3(0.3, 0.03, 0.2)), _std(Color(0.35, 0.3, 0.45) * tint), Vector3(0.62 * sx, -0.02, -0.12))
				px["parts"]["wing%d" % sx] = wpiv
				_mesh(body, _cone(0.03, 0.3), _std(Color(0.3, 0.25, 0.2)), Vector3(0.07 * sx, 0.6, 0.02), Vector3(PI, 0, 0))
			_mesh(body, _box(Vector3(0.22, 0.03, 0.3)), feather, Vector3(0, 0.78, -0.25), Vector3(0.5, 0, 0))
		"pilzling":
			var cap := _std(Color(0.75, 0.2, 0.18) * tint)
			var stem := _std(Color(0.92, 0.88, 0.78) * tint)
			_mesh(body, CylinderMesh.new(), stem, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(0.22, 0.3, 0.22))
			var capm := _sphere(0.36, 0.4)
			_mesh(body, capm, cap, Vector3(0, 0.66, 0), Vector3.ZERO, Vector3(1, 0.75, 1))
			for i in 7:
				var a := TAU * i / 7.0
				_mesh(body, _sphere(0.05), _std(Color(0.98, 0.96, 0.9)), Vector3(cos(a) * 0.24, 0.74, sin(a) * 0.24))
			for sx in [-1, 1]:
				_mesh(body, _sphere(0.035), _std(Color(0.1, 0.1, 0.1)), Vector3(0.07 * sx, 0.42, 0.2))
				var arm := Node3D.new()
				arm.position = Vector3(0.22 * sx, 0.36, 0)
				body.add_child(arm)
				_mesh(arm, _box(Vector3(0.06, 0.18, 0.06)), stem, Vector3(0, -0.09, 0))
				px["parts"]["leg%d" % (0 if sx < 0 else 1)] = arm
			var sl := _omni()
			sl.light_color = Color(0.6, 1.0, 0.4)
			sl.light_energy = 0.6
			sl.omni_range = 1.6
			sl.position.y = 0.6
			body.add_child(sl)
		"borke":
			var bark := _std(Color(0.36, 0.26, 0.17) * tint)
			var leaf := _std(Color(0.28, 0.5, 0.22) * tint)
			_mesh(body, CylinderMesh.new(), bark, Vector3(0, 0.75, 0), Vector3.ZERO, Vector3(0.36, 0.75, 0.32))
			_mesh(body, _sphere(0.5), leaf, Vector3(0, 1.65, 0), Vector3.ZERO, Vector3(1.1, 0.8, 1.0))
			_mesh(body, _sphere(0.32), leaf, Vector3(0.3, 1.9, -0.1))
			for sx in [-1, 1]:
				_mesh(body, _sphere(0.045), _std(Color(1.0, 0.85, 0.3), 4.0), Vector3(0.1 * sx, 1.2, 0.3))
				var arm := Node3D.new()
				arm.position = Vector3(0.34 * sx, 1.15, 0)
				body.add_child(arm)
				_mesh(arm, _box(Vector3(0.12, 0.6, 0.12)), bark, Vector3(0.08 * sx, -0.28, 0), Vector3(0, 0, 0.3 * sx))
				_mesh(arm, _box(Vector3(0.22, 0.05, 0.05)), bark, Vector3(0.2 * sx, -0.58, 0.04))
				px["parts"]["glimb%d" % (0 if sx < 0 else 1)] = arm
				var leg := Node3D.new()
				leg.position = Vector3(0.16 * sx, 0.3, 0)
				body.add_child(leg)
				_mesh(leg, _box(Vector3(0.16, 0.34, 0.18)), bark, Vector3(0, -0.17, 0))
				px["parts"]["glimb%d" % (2 if sx < 0 else 3)] = leg
			_mesh(body, _box(Vector3(0.3, 0.06, 0.04)), _std(Color(0.1, 0.06, 0.03)), Vector3(0, 1.0, 0.32))
		"frostgeist":
			var ice := _std(Color(0.65, 0.88, 1.0) * tint, 0.6, 0.75)
			var core := _std(Color(0.8, 0.95, 1.0), 4.0)
			_mesh(body, _sphere(0.14), core, Vector3(0, 1.0, 0))
			for i in 6:
				var a := TAU * i / 6.0
				var shard := _mesh(body, PrismMesh.new(), ice, Vector3(cos(a) * 0.25, 1.0 + sin(a * 2.0) * 0.08, sin(a) * 0.25),
					Vector3(0.3, -a, 0.4), Vector3(0.12, 0.42, 0.1))
				px["parts"]["shard%d" % i] = shard
			_mesh(body, _cone(0.2, 0.5), ice, Vector3(0, 0.6, 0), Vector3(PI, 0, 0))
			_mesh(body, _cone(0.16, 0.34), ice, Vector3(0, 1.32, 0))
			var fl := _omni()
			fl.light_color = Color(0.6, 0.85, 1.0)
			fl.light_energy = 1.4
			fl.omni_range = 3.0
			fl.position.y = 1.0
			body.add_child(fl)
		"sandwurm":
			var hide := _std(Color(0.72, 0.58, 0.38) * tint)
			var plate := _std(Color(0.55, 0.42, 0.26) * tint)
			var worm := Node3D.new()
			body.add_child(worm)
			for i in 5:
				_mesh(worm, _sphere(0.32 - i * 0.04), hide if i % 2 == 0 else plate, Vector3(0, 0.25 + i * 0.26, -i * 0.06))
			var mouth := Node3D.new()
			mouth.position = Vector3(0, 1.35, 0.05)
			worm.add_child(mouth)
			_mesh(mouth, _sphere(0.2), _std(Color(0.35, 0.08, 0.08)), Vector3(0, 0, 0.12), Vector3.ZERO, Vector3(1, 1, 0.4))
			for i in 6:
				var a := TAU * i / 6.0
				_mesh(mouth, _cone(0.035, 0.18), _std(Color(0.95, 0.92, 0.82)), Vector3(cos(a) * 0.17, sin(a) * 0.17, 0.12), Vector3(PI / 2, 0, 0))
			px["parts"]["worm"] = worm
			var mound := _mesh(root, _sphere(0.4, 0.3), _std(Color(0.78, 0.66, 0.45)), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1.2, 0.6, 1.2))
			px["parts"]["mound"] = mound
		"glutwesen":
			var rock := _std(Color(0.2, 0.15, 0.13) * tint)
			var fire := _std(Color(1.0, 0.45, 0.1), 5.0)
			var core2 := _mesh(body, _sphere(0.24), fire, Vector3(0, 0.95, 0))
			px["parts"]["core"] = core2
			for i in 7:
				var a := TAU * i / 7.0
				var rk := _mesh(body, _box(Vector3(0.16, 0.14, 0.12)), rock, Vector3(cos(a) * 0.3, 0.95 + sin(a * 3.0) * 0.12, sin(a) * 0.3), Vector3(a, a * 0.5, 0))
				px["parts"]["shard%d" % i] = rk
			_mesh(body, _cone(0.18, 0.5), _std(Color(1.0, 0.75, 0.2), 4.0, 0.8), Vector3(0, 1.35, 0))
			var gl2 := _omni()
			gl2.light_color = Color(1.0, 0.5, 0.15)
			gl2.light_energy = 2.2
			gl2.omni_range = 3.5
			gl2.position.y = 1.0
			body.add_child(gl2)
		"krabbe":
			var shell := _std(Color(0.75, 0.25, 0.15) * tint)
			var pale := _std(Color(0.95, 0.75, 0.6) * tint)
			_mesh(body, _sphere(0.4, 0.36), shell, Vector3(0, 0.36, 0), Vector3.ZERO, Vector3(1.25, 0.8, 1.0))
			for sx in [-1, 1]:
				_mesh(body, CylinderMesh.new(), pale, Vector3(0.1 * sx, 0.6, 0.28), Vector3.ZERO, Vector3(0.03, 0.08, 0.03))
				_mesh(body, _sphere(0.045), _std(Color(0.05, 0.05, 0.05)), Vector3(0.1 * sx, 0.68, 0.28))
				var claw := Node3D.new()
				claw.position = Vector3(0.42 * sx, 0.36, 0.3)
				body.add_child(claw)
				_mesh(claw, _box(Vector3(0.1, 0.1, 0.3)), shell, Vector3(0, 0, 0.1))
				_mesh(claw, _box(Vector3(0.2, 0.14, 0.2)), shell, Vector3(0.03 * sx, 0.02, 0.3))
				_mesh(claw, _box(Vector3(0.05, 0.05, 0.18)), pale, Vector3(0.1 * sx, -0.05, 0.42))
				px["parts"]["claw%d" % sx] = claw
				for j in 3:
					var lg := Node3D.new()
					lg.position = Vector3(0.36 * sx, 0.3, 0.1 - j * 0.18)
					body.add_child(lg)
					_mesh(lg, _box(Vector3(0.32, 0.05, 0.05)), shell, Vector3(0.14 * sx, -0.1, 0), Vector3(0, 0, -0.6 * sx))
					px["parts"]["sleg%d" % (j * 2 + (0 if sx < 0 else 1))] = lg
	return px


func _animate_v2(px: Dictionary, e: Node, t: float, spd: float, body: Node3D, scale_k: float) -> bool:
	var k: String = px.get("ckind", "")
	match k:
		"keiler":
			var fast: bool = e.ai == "charge"
			var sw := sin(t * (26.0 if fast else 14.0)) * 0.7 if spd > 8.0 or fast else 0.0
			for i in 4:
				px["parts"]["leg%d" % i].rotation.x = sw * (1.0 if i in [0, 3] else -1.0)
			px["parts"]["head"].rotation.x = (0.35 if e.ai == "wind" else 0.0) + (sin(t * 30.0) * 0.1 if e.ai == "wind" else 0.0)
			body.position.y = absf(sin(t * 14.0)) * 0.04 if spd > 8.0 else 0.0
		"harpyie":
			var flap := sin(t * (20.0 if e.ai == "rise" else 11.0)) * 0.7
			px["parts"]["wing-1"].rotation.z = -flap
			px["parts"]["wing1"].rotation.z = flap
			body.position.y = 0.6 + sin(t * 3.0) * 0.12 - (0.5 if e.ai == "dive" else 0.0)
			body.rotation.x = 0.6 if e.ai == "dive" else 0.0
		"pilzling":
			var w := sin(t * 8.0) * 0.4 if spd > 4.0 else 0.0
			px["parts"]["leg0"].rotation.x = w
			px["parts"]["leg1"].rotation.x = -w
			var pf := 1.0 + (0.12 * absf(sin(t * 10.0)) if e.ai_cd > 3.8 else 0.0)
			body.scale = Vector3(scale_k * pf, scale_k / pf, scale_k * pf)
			body.position.y = absf(sin(t * 8.0)) * 0.05 if spd > 4.0 else 0.0
		"borke":
			var sw3 := sin(t * 3.0) * 0.3 if spd > 3.0 else sin(t * 1.2) * 0.05
			for i in 4:
				px["parts"]["glimb%d" % i].rotation.x = sw3 * (1.0 if i in [0, 3] else -1.0)
		"frostgeist":
			body.position.y = 0.3 + sin(t * 2.5) * 0.12
			body.rotation.y = t * 1.2
			var pulse := 1.0 + (0.3 * sin(t * 30.0) if e.ai == "nova" else 0.0)
			for i in 6:
				var sh: Node3D = px["parts"]["shard%d" % i]
				var a := TAU * i / 6.0
				sh.position = Vector3(cos(a) * 0.25 * pulse, 1.0 + sin(t * 3.0 + i) * 0.08, sin(a) * 0.25 * pulse)
		"sandwurm":
			var under: bool = e.burrowed
			var worm: Node3D = px["parts"]["worm"]
			var target_y := -1.6 if under else 0.0
			if e.ai == "emerge":
				target_y = -0.9 + sin(t * 40.0) * 0.05
			worm.position.y = lerpf(worm.position.y, target_y, 0.2)
			worm.visible = worm.position.y > -1.5
			worm.rotation.z = sin(t * 2.0) * 0.12
			px["parts"]["mound"].visible = under or e.ai == "emerge"
			px["parts"]["mound"].scale = Vector3(1.2, 0.5 + 0.15 * sin(t * 12.0), 1.2)
		"glutwesen":
			body.position.y = 0.2 + sin(t * 3.0) * 0.08
			var cs := 1.0 + 0.12 * sin(t * 9.0)
			px["parts"]["core"].scale = Vector3.ONE * cs
			for i in 7:
				var a := TAU * i / 7.0 + t * 1.5
				px["parts"]["shard%d" % i].position = Vector3(cos(a) * 0.32, 0.95 + sin(t * 4.0 + i) * 0.1, sin(a) * 0.32)
		"krabbe":
			var sw4 := sin(t * 20.0) * 0.4 if spd > 6.0 else 0.0
			for i in 6:
				px["parts"]["sleg%d" % i].rotation.y = sw4 * (1.0 if i % 2 == 0 else -1.0)
			var snap := -0.7 if e.ai == "snap" else (0.3 if e.ai == "open" else sin(t * 2.0) * 0.1)
			px["parts"]["claw-1"].rotation.x = snap
			px["parts"]["claw1"].rotation.x = snap
			body.rotation.z = 0.15 if e.ai == "open" else 0.0
		_:
			return false
	return true


# ------------------------------------------------------------------ v2.2 hero look
const LOOK_SHADER := """shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D tex : source_color, filter_linear;
uniform sampler2D mask : filter_nearest;
uniform vec3 hair_col : source_color;
uniform vec3 eye_col : source_color;
uniform vec3 skin_mul = vec3(1.0);
uniform vec3 ref = vec3(0.5, 0.78, 0.13);
uniform vec3 tint = vec3(1.0);
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	vec3 m = texture(mask, UV).rgb;
	vec3 s = pow(c, vec3(1.0 / 2.2));
	float l = dot(s, vec3(0.3, 0.59, 0.11));
	vec3 hc = hair_col * clamp(l / ref.x, 0.55, 1.4);
	vec3 sc = c * pow(skin_mul, vec3(2.2));
	vec3 ec = eye_col * 0.8;
	c = mix(c, hc, m.r);
	c = mix(c, sc, m.g);
	c = mix(c, ec, m.b);
	ALBEDO = c * tint;
	ROUGHNESS = 0.85;
}"""
var _look_shader: Shader
var _head_cache := {}


func _head_src(model_name: String) -> Array:
	if not _head_cache.has(model_name):
		var src := _inst("res://assets/chars/%s.glb" % model_name)
		var found: Array = []
		for mi in src.find_children("*Head*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi
			if not str(m.name).contains("Hooded"):
				found = [m.mesh, m.skin, m.transform]
				break
		src.free()
		_head_cache[model_name] = found
	return _head_cache[model_name]


func _look_mat(texname: String, look: Dictionary) -> ShaderMaterial:
	if _look_shader == null:
		_look_shader = Shader.new()
		_look_shader.code = LOOK_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = _look_shader
	sm.set_shader_parameter("tex", load("res://assets/chars/%s_texture.png" % texname))
	sm.set_shader_parameter("mask", load("res://assets/chars/look_mask_%s.png" % texname))
	var hc: Color = Looks.HAIR_COLS[clampi(int(look["hair_col"]), 0, Looks.HAIR_COLS.size() - 1)][1]
	var ec: Color = Looks.EYE_COLS[clampi(int(look["eye"]), 0, Looks.EYE_COLS.size() - 1)][1]
	var sk: Color = Looks.SKINS[clampi(int(look["skin"]), 0, Looks.SKINS.size() - 1)][1]
	var base := Color(1.0, 0.86, 0.76)
	sm.set_shader_parameter("hair_col", Vector3(hc.r, hc.g, hc.b))
	sm.set_shader_parameter("eye_col", Vector3(ec.r, ec.g, ec.b))
	sm.set_shader_parameter("skin_mul", Vector3(sk.r / base.r, sk.g / base.g, sk.b / base.b))
	sm.set_shader_parameter("ref", Looks.REF[texname])
	return sm


## Applies the character-creation look to a hero model (own hero, preview or a co-op partner).
func apply_look(px: Dictionary, look: Dictionary) -> void:
	var model: Node3D = px["model"]
	var skel: Skeleton3D = null
	for s in model.find_children("*", "Skeleton3D", true, false):
		skel = s
		break
	if skel == null:
		return
	for old in model.find_children("LookPart*", "Node3D", true, false):
		old.free()
	var hair: Array = Looks.HAIR[clampi(int(look["hair"]), 0, Looks.HAIR.size() - 1)]
	var hooded := false
	var helmet := false
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var nm := str(mi.name)
		if nm.contains("Head_Hooded"):
			hooded = mi.visible
			if hooded:
				(mi as MeshInstance3D).material_override = _look_mat("rogue", look)
		elif nm.ends_with("_Head") and not nm.begins_with("LookPart"):
			mi.visible = false
		elif (nm.ends_with("_Helmet") or nm.ends_with("_Hat")) and mi.visible:
			helmet = true
	if not hooded:
		var hs := _head_src(hair[2])
		if not hs.is_empty():
			var hm := MeshInstance3D.new()
			hm.name = "LookPartHead"
			hm.mesh = hs[0]
			hm.skin = hs[1]
			hm.transform = hs[2]
			skel.add_child(hm)
			hm.skeleton = NodePath("..")
			hm.material_override = _look_mat(str(hair[2]).to_lower(), look)
	# extra parts follow the head bone
	var ba := BoneAttachment3D.new()
	ba.name = "LookPartBone"
	ba.bone_name = "head"
	skel.add_child(ba)
	var hc: Color = Looks.HAIR_COLS[clampi(int(look["hair_col"]), 0, Looks.HAIR_COLS.size() - 1)][1]
	var sk: Color = Looks.SKINS[clampi(int(look["skin"]), 0, Looks.SKINS.size() - 1)][1]
	var hmat := _std(hc * 0.85)
	hmat.roughness = 0.8
	if not hooded and not helmet:
		match str(hair[3]):
			"zopf":
				for i in 4:
					_mesh(ba, _sphere(0.13 - i * 0.015, 0.22), hmat, Vector3(0, 0.78 - i * 0.17, -0.5 - i * 0.05))
			"zoepfe":
				for side in [-1.0, 1.0]:
					for i in 4:
						_mesh(ba, _sphere(0.09, 0.16), hmat, Vector3(side * (0.5 + i * 0.02), 0.45 - i * 0.14, -0.1 - i * 0.04))
			"irokese":
				for i in 5:
					_mesh(ba, _box(Vector3(0.15, 0.42, 0.24)), hmat, Vector3(0, 1.2 - absf(i - 1.5) * 0.04, 0.36 - i * 0.2), Vector3(0.35 - i * 0.14, 0, 0))
	var dark := _std(Color(sk.r * 0.55, sk.g * 0.32, sk.b * 0.3))
	match int(look["scar"]):
		1:
			_mesh(ba, _box(Vector3(0.04, 0.2, 0.02)), dark, Vector3(0.22, 0.3, 0.53), Vector3(0, 0, 0.5))
		2:
			_mesh(ba, _box(Vector3(0.035, 0.32, 0.02)), dark, Vector3(-0.22, 0.47, 0.54), Vector3(0, 0, -0.12))
		3:
			_mesh(ba, _box(Vector3(0.035, 0.22, 0.02)), dark, Vector3(0.2, 0.3, 0.52), Vector3(0, 0, 0.7))
			_mesh(ba, _box(Vector3(0.035, 0.22, 0.02)), dark, Vector3(0.2, 0.3, 0.52), Vector3(0, 0, -0.7))
		4:
			_mesh(ba, _box(Vector3(0.16, 0.035, 0.02)), dark, Vector3(0.05, 0.08, 0.5), Vector3(0, 0, 0.2))
	if str(look["sex"]) == "m" and hair[2] != "Barbarian":
		match int(look["beard"]):
			1:
				var st := _std(Color(hc.r, hc.g, hc.b, 1.0) * 0.8)
				st.albedo_color.a = 0.45
				st.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				_mesh(ba, _sphere(0.3, 0.6), st, Vector3(0, 0.12, 0.3), Vector3.ZERO, Vector3(1.05, 0.42, 0.72))
			2:
				_mesh(ba, _sphere(0.1, 0.2), hmat, Vector3(0, 0.02, 0.48), Vector3.ZERO, Vector3(1.0, 1.3, 0.8))
			3:
				for side in [-1.0, 1.0]:
					_mesh(ba, _sphere(0.08, 0.16), hmat, Vector3(side * 0.08, 0.2, 0.53), Vector3(0, 0, side * 0.35), Vector3(1.4, 0.45, 0.6))
			4:
				_mesh(ba, _sphere(0.3, 0.6), hmat, Vector3(0, 0.04, 0.33), Vector3.ZERO, Vector3(1.05, 0.62, 0.62))
				for side2 in [-1.0, 1.0]:
					_mesh(ba, _sphere(0.08, 0.16), hmat, Vector3(side2 * 0.08, 0.2, 0.54), Vector3(0, 0, side2 * 0.35), Vector3(1.4, 0.45, 0.6))
	if str(look["sex"]) == "f":
		var gold := _std(Color(1.0, 0.8, 0.3), 0.4)
		gold.metallic = 0.9
		gold.roughness = 0.3
		for side in [-1.0, 1.0]:
			match int(look["ear"]):
				1:
					_mesh(ba, _sphere(0.045, 0.09), gold, Vector3(side * 0.56, 0.3, 0.02))
				2:
					var tm := TorusMesh.new()
					tm.inner_radius = 0.06
					tm.outer_radius = 0.09
					_mesh(ba, tm, gold, Vector3(side * 0.57, 0.22, 0.02), Vector3(0, 0, PI / 2))
				3:
					_mesh(ba, _sphere(0.035, 0.07), gold, Vector3(side * 0.56, 0.3, 0.02))
					_mesh(ba, _cone(0.06, 0.16), gold, Vector3(side * 0.56, 0.16, 0.02), Vector3(PI, 0, 0))
	# build
	var base_s: Vector3 = px.get("base_scale", model.scale)
	px["base_scale"] = base_s
	if str(look["sex"]) == "f":
		model.scale = Vector3(base_s.x * 0.93, base_s.y * 0.97, base_s.z * 0.95)
	else:
		model.scale = base_s


# ------------------------------------------------------------------ v2.2 farm
var _farm_root: Node3D
var _farm_mats := {}
var _farm_meshes := {}


func _fmat(c: Color, emit := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var k := "%s|%f|%f" % [c.to_html(), emit, alpha]
	if not _farm_mats.has(k):
		_farm_mats[k] = _std(c, emit, alpha)
	return _farm_mats[k]


func _fmesh(k: String, make: Callable) -> Mesh:
	if not _farm_meshes.has(k):
		_farm_meshes[k] = make.call()
	return _farm_meshes[k]


func refresh_farm() -> void:
	if _farm_root and is_instance_valid(_farm_root):
		_farm_root.queue_free()
	_farm_root = null
	if main.map_name != Farm.NAME:
		return
	_farm_root = Node3D.new()
	static_root.add_child(_farm_root)
	var wood := _fmat(Color(0.45, 0.32, 0.2))
	# buildings / building lots
	var models := {"stall": "building_home_B_blue", "huehner": "building_home_A_blue"}
	for b in Farm.BUILDINGS:
		var lot: Rect2i = Farm.BUILDINGS[b]["lot"]
		var center := Vector3(lot.position.x + lot.size.x / 2.0, 0, lot.position.y + lot.size.y / 2.0)
		if not Farm.built(b):
			var sc := _inst("res://assets/buildings/building_scaffolding.gltf")
			sc.position = center
			sc.scale = Vector3.ONE * minf(lot.size.x, lot.size.y) * 0.45
			_farm_root.add_child(sc)
			_sign(Vector3(lot.position.x + 0.5, 0, lot.end.y + 0.3), Color(0.95, 0.8, 0.3))
			continue
		if b == "glashaus":
			_greenhouse(lot)
			continue
		var hn := _inst("res://assets/buildings/%s.gltf" % models[b])
		var s := minf(lot.size.x / 0.85, lot.size.y / 0.95) * 0.98
		hn.scale = Vector3(s, s * 0.9, s)
		hn.position = center
		_tint_tree(hn, Color(1.05, 0.62, 0.5) if b == "stall" else Color(1.0, 0.85, 0.6))
		_farm_root.add_child(hn)
		# feeding trough in the pen
		var pen: Rect2i = Farm.BUILDINGS[b]["pen"]
		var tr := _mesh(_farm_root, _fmesh("trough", func(): return _box(Vector3(1.4, 0.3, 0.45))), wood, Vector3(pen.end.x - 1.2, 0.15, pen.position.y + 0.6))
		tr.name = "trough"
	# for-sale signs on the fields
	for i in Farm.PLOTS.size():
		if not Farm.plot_owned(i):
			var r: Rect2i = Farm.PLOTS[i]
			_sign(Vector3(r.position.x + r.size.x / 2.0, 0, r.position.y + r.size.y / 2.0), Color(0.95, 0.8, 0.3))
	# crops
	var d := Farm.data()
	for k in d["crop"]:
		var c: Dictionary = d["crop"][k]
		var t := Farm.tile_of(k)
		_crop(Vector3(t.x + 0.5, tile_h(t.x, t.y), t.y + 0.5), str(c["k"]), float(c["g"]) / float(Farm.CROPS[str(c["k"])][0]), _hash(t.x, t.y))


func _sign(p: Vector3, col: Color) -> void:
	var post := _fmat(Color(0.4, 0.28, 0.18))
	_mesh(_farm_root, _fmesh("post", func(): return _box(Vector3(0.08, 0.8, 0.08))), post, p + Vector3(0, 0.4, 0))
	_mesh(_farm_root, _fmesh("board", func(): return _box(Vector3(0.6, 0.36, 0.06))), _fmat(col.darkened(0.3)), p + Vector3(0, 0.75, 0.05))
	_mesh(_farm_root, _fmesh("coin", func(): return _sphere(0.09)), _fmat(col, 1.2), p + Vector3(0, 0.75, 0.1))


func _greenhouse(lot: Rect2i) -> void:
	var frame := _fmat(Color(0.55, 0.57, 0.55))
	var glass := _fmat(Color(0.7, 0.9, 1.0), 0.0, 0.13)
	var x0 := float(lot.position.x) + 0.5
	var x1 := float(lot.end.x) - 0.5
	var z0 := float(lot.position.y) + 0.5
	var z1 := float(lot.end.y) - 0.5
	for p in [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x0, 0, z1), Vector3(x1, 0, z1)]:
		_mesh(_farm_root, _fmesh("ghpost", func(): return _box(Vector3(0.14, 2.2, 0.14))), frame, p + Vector3(0, 1.1, 0))
	var w := x1 - x0
	var dd := z1 - z0
	var roof := _mesh(_farm_root, _box(Vector3(w + 0.3, 0.06, dd * 0.56)), glass, Vector3((x0 + x1) / 2.0, 2.45, z0 + dd * 0.25), Vector3(-0.45, 0, 0))
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var roof2 := _mesh(_farm_root, _box(Vector3(w + 0.3, 0.06, dd * 0.56)), glass, Vector3((x0 + x1) / 2.0, 2.45, z1 - dd * 0.25), Vector3(0.45, 0, 0))
	roof2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh(_farm_root, _box(Vector3(w + 0.3, 0.08, 0.08)), frame, Vector3((x0 + x1) / 2.0, 2.68, (z0 + z1) / 2.0))
	for zz in [z0, z1]:
		_mesh(_farm_root, _box(Vector3(w, 0.06, 0.06)), frame, Vector3((x0 + x1) / 2.0, 2.2, zz))
	var gl := _omni()
	gl.light_color = Color(0.9, 1.0, 0.85)
	gl.light_energy = 0.8
	gl.omni_range = 4.0
	gl.position = Vector3((x0 + x1) / 2.0, 2.0, (z0 + z1) / 2.0)
	_farm_root.add_child(gl)


func _crop(p: Vector3, k: String, g: float, hs: int) -> void:
	var leaf := _fmat(Color(0.28, 0.62, 0.25) if k != "frostbeere" else Color(0.35, 0.6, 0.6))
	var fc: Color = Farm.CROPS[k][3]
	var rot := float(hs % 628) / 100.0
	if g <= 0.01:
		_mesh(_farm_root, _fmesh("mound", func(): return _sphere(0.16, 0.12)), _fmat(Color(0.25, 0.16, 0.09)), p + Vector3(0, 0.03, 0))
		_mesh(_farm_root, _fmesh("sprout", func(): return _cone(0.05, 0.14)), leaf, p + Vector3(0, 0.1, 0))
		return
	var ripe := g >= 1.0
	var sz := clampf(0.35 + g * 0.65, 0.35, 1.0)
	match k:
		"mais":
			for i in 3:
				var o := Vector3(cos(rot + i * 2.1), 0, sin(rot + i * 2.1)) * 0.16
				_mesh(_farm_root, _fmesh("stalk", func(): return _cone(0.05, 1.0)), leaf, p + o + Vector3(0, 0.5 * sz, 0), Vector3.ZERO, Vector3(1, sz, 1))
				if ripe:
					_mesh(_farm_root, _fmesh("cob", func(): return _sphere(0.07, 0.26)), _fmat(fc), p + o + Vector3(0.05, 0.6, 0))
		"kuerbis", "melone", "kohl":
			_mesh(_farm_root, _fmesh("bush", func(): return _sphere(0.26, 0.3)), leaf, p + Vector3(0, 0.12 * sz, 0), Vector3.ZERO, Vector3.ONE * sz)
			if g > 0.5:
				var fr := (0.17 if k != "kohl" else 0.2) * (g if not ripe else 1.25)
				_mesh(_farm_root, _sphere(fr, fr * (1.6 if k == "kuerbis" else 1.9)), _fmat(fc, 0.25 if ripe else 0.0), p + Vector3(0.08, fr * 0.8, 0.1))
		"tomate", "erdbeere", "frostbeere":
			if k == "tomate":
				_mesh(_farm_root, _fmesh("stake", func(): return _box(Vector3(0.04, 0.9, 0.04))), _fmat(Color(0.5, 0.38, 0.22)), p + Vector3(0, 0.45, 0))
			var bh := 0.5 if k == "tomate" else 0.18
			_mesh(_farm_root, _fmesh("bush_" + k, func(): return _sphere(0.2, 0.22 if k != "tomate" else 0.55)), leaf, p + Vector3(0, bh * sz, 0), Vector3.ZERO, Vector3.ONE * sz)
			if ripe:
				for i in 4:
					var o2 := Vector3(cos(rot + i * 1.6) * 0.17, bh * (0.6 + 0.25 * (i % 2)) + 0.05, sin(rot + i * 1.6) * 0.17)
					_mesh(_farm_root, _fmesh("berry", func(): return _sphere(0.055)), _fmat(fc, 0.5), p + o2)
		"mondblume":
			_mesh(_farm_root, _fmesh("fstem", func(): return _cone(0.03, 0.7)), leaf, p + Vector3(0, 0.35 * sz, 0), Vector3.ZERO, Vector3(1, sz, 1))
			if g > 0.6:
				var bloom := _mesh(_farm_root, _fmesh("bloom", func(): return _sphere(0.14, 0.12)), _fmat(fc, 0.9 if ripe else 0.3), p + Vector3(0, 0.72 * sz, 0))
				bloom.name = "bloom"
		_:
			# root crops: leafy tuft, coloured top shows when ripe
			for i in 3:
				var o3 := Vector3(cos(rot + i * 2.1), 0, sin(rot + i * 2.1)) * 0.08
				_mesh(_farm_root, _fmesh("tuft", func(): return _cone(0.07, 0.34)), leaf, p + o3 + Vector3(0, 0.17 * sz, 0), Vector3(0.4 * o3.z * 5.0, 0, -0.4 * o3.x * 5.0), Vector3.ONE * sz)
			if ripe:
				_mesh(_farm_root, _fmesh("root_" + k, func(): return _sphere(0.14, 0.18)), _fmat(fc), p + Vector3(0, 0.08, 0))
	if ripe:
		# a soft sparkle shows what is ready
		_mesh(_farm_root, _fmesh("ripe", func(): return _sphere(0.035)), _fmat(Color(1.0, 0.95, 0.6), 3.0), p + Vector3(0, 0.95 if k == "mais" else 0.55, 0))


func _farm_animal(kind: String) -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var px := {"node": root, "body": body, "ap": null, "anim": "", "oneshot": 0.0, "human": false, "parts": {}, "fkind": kind}
	var white := _fmat(Color(0.92, 0.9, 0.85))
	var dark := _fmat(Color(0.15, 0.13, 0.12))
	match kind:
		"huhn":
			var b := _mesh(body, _sphere(0.16, 0.26), white, Vector3(0, 0.24, 0))
			b.scale = Vector3(1, 1, 1.25)
			var hd := Node3D.new()
			hd.position = Vector3(0, 0.38, 0.14)
			body.add_child(hd)
			_mesh(hd, _sphere(0.09), white, Vector3.ZERO)
			_mesh(hd, _cone(0.03, 0.08), _fmat(Color(0.95, 0.7, 0.2)), Vector3(0, -0.01, 0.1), Vector3(PI / 2, 0, 0))
			_mesh(hd, _box(Vector3(0.03, 0.07, 0.09)), _fmat(Color(0.85, 0.15, 0.15)), Vector3(0, 0.1, 0))
			_mesh(hd, _sphere(0.015), dark, Vector3(0.05, 0.02, 0.05))
			_mesh(hd, _sphere(0.015), dark, Vector3(-0.05, 0.02, 0.05))
			_mesh(body, _box(Vector3(0.05, 0.14, 0.12)), white, Vector3(0, 0.3, -0.2), Vector3(-0.5, 0, 0))
			px["parts"]["head"] = hd
			for i in 2:
				var lg := Node3D.new()
				lg.position = Vector3(-0.05 + i * 0.1, 0.12, 0)
				body.add_child(lg)
				_mesh(lg, _box(Vector3(0.025, 0.12, 0.025)), _fmat(Color(0.95, 0.7, 0.2)), Vector3(0, -0.06, 0))
				px["parts"]["leg%d" % i] = lg
		"kuh", "schaf":
			var cow := kind == "kuh"
			var coat := white if cow else _fmat(Color(0.95, 0.93, 0.88))
			if cow:
				_mesh(body, _box(Vector3(0.42, 0.36, 0.78)), coat, Vector3(0, 0.55, 0))
				for sp in [Vector3(0.21, 0.6, 0.1), Vector3(-0.21, 0.5, -0.2), Vector3(0.1, 0.74, -0.25)]:
					_mesh(body, _box(Vector3(0.02, 0.16, 0.2)) if absf(sp.x) > 0.15 else _box(Vector3(0.2, 0.02, 0.16)), dark, sp)
			else:
				for i in 5:
					_mesh(body, _sphere(0.22), coat, Vector3(sin(i * 1.3) * 0.12, 0.5 + (i % 2) * 0.08, -0.24 + i * 0.12))
			var hd3 := Node3D.new()
			hd3.position = Vector3(0, 0.68 if cow else 0.58, 0.46 if cow else 0.38)
			body.add_child(hd3)
			_mesh(hd3, _box(Vector3(0.26, 0.24, 0.3)) if cow else _box(Vector3(0.16, 0.18, 0.22)), white if cow else dark, Vector3.ZERO)
			if cow:
				_mesh(hd3, _box(Vector3(0.22, 0.12, 0.08)), _fmat(Color(0.9, 0.65, 0.65)), Vector3(0, -0.06, 0.16))
				_mesh(hd3, _cone(0.03, 0.12), _fmat(Color(0.9, 0.85, 0.7)), Vector3(0.12, 0.15, -0.05), Vector3(0, 0, -0.6))
				_mesh(hd3, _cone(0.03, 0.12), _fmat(Color(0.9, 0.85, 0.7)), Vector3(-0.12, 0.15, -0.05), Vector3(0, 0, 0.6))
			_mesh(hd3, _sphere(0.025), dark if cow else white, Vector3(0.08, 0.05, 0.13 if cow else 0.1))
			_mesh(hd3, _sphere(0.025), dark if cow else white, Vector3(-0.08, 0.05, 0.13 if cow else 0.1))
			px["parts"]["head"] = hd3
			for i in 4:
				var lg2 := Node3D.new()
				lg2.position = Vector3(-0.14 + (i % 2) * 0.28, 0.37 if cow else 0.32, 0.26 * (1.0 if i < 2 else -1.0))
				body.add_child(lg2)
				_mesh(lg2, _box(Vector3(0.09, 0.36 if cow else 0.3, 0.09)), white if cow else dark, Vector3(0, -0.18 if cow else -0.15, 0))
				px["parts"]["leg%d" % i] = lg2
	return px


# ------------------------------------------------------------------ v2.2 house furniture
func _place_deco() -> void:
	var pl: Dictionary = Deco.placed()
	for key in pl:
		var e: Dictionary = pl[key]
		var k := str(e["k"])
		if not Deco.LIST.has(k):
			continue
		var p := str(key).split(",")
		var x := int(p[0])
		var y := int(p[1])
		var d: Array = Deco.LIST[k]
		var rot := float(int(e["r"])) * PI / 2.0
		if str(d[1]) == "rug":
			var col: Color = Deco.RUG_COL.get(k, Color(0.5, 0.2, 0.2))
			var rug := _mesh(_home_root, _box(Vector3(1.0, 0.02, 1.0)), _std(col), Vector3(x + 0.5, 0.012, y + 0.5))
			rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# border pattern, where the neighbour is not the same rug
			var edge := _std(col.lightened(0.35) if k != "teppich_gold" else Color(0.95, 0.85, 0.5), 0.3 if k == "teppich_gold" else 0.0)
			for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nb: Dictionary = pl.get("%d,%d" % [x + dv.x, y + dv.y], {})
				if str(nb.get("k", "")) == k:
					continue
				var ep := Vector3(x + 0.5 + dv.x * 0.42, 0.026, y + 0.5 + dv.y * 0.42)
				_mesh(_home_root, _box(Vector3(0.08 if dv.x != 0 else 0.9, 0.012, 0.9 if dv.x != 0 else 0.08)), edge, ep)
			_mesh(_home_root, _box(Vector3(0.3, 0.012, 0.3)), edge, Vector3(x + 0.5, 0.026, y + 0.5), Vector3(0, PI / 4, 0))
			continue
		var n := _inst(str(d[1]))
		n.scale = Vector3.ONE * float(d[2])
		n.rotation.y = rot
		n.position = Vector3(x + 0.5, 0, y + 0.5)
		if int(e.get("w", 0)) != 0:
			_tint_tree(n, Deco.wood_tint(e))
		_home_root.add_child(n)
		if bool(d[6]):
			var l := _omni()
			l.light_color = Color(1.0, 0.7, 0.4) if k != "schaedelkerze" else Color(0.6, 1.0, 0.7)
			l.light_energy = 1.1
			l.omni_range = 3.5
			l.position = Vector3(x + 0.5, 1.0, y + 0.5)
			_home_root.add_child(l)
