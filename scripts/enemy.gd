class_name Enemy
extends Entity

const TYPES := {
	"slime": {"hp": 10.0, "speed": 40.0, "dmg": 4.0, "aggro": 90.0, "sprite": "slime", "gold": 2, "herb": 0.3, "name": "Schleim"},
	"wolf": {"hp": 18.0, "speed": 60.0, "dmg": 6.0, "aggro": 115.0, "sprite": "wolf", "gold": 3, "herb": 0.0, "name": "Grauwolf"},
	"skeleton": {"hp": 24.0, "speed": 34.0, "dmg": 7.0, "aggro": 130.0, "sprite": "skeleton", "gold": 5, "herb": 0.0, "name": "Gerippe"},
	"toad": {"hp": 16.0, "speed": 55.0, "dmg": 5.0, "aggro": 110.0, "sprite": "toad", "gold": 3, "herb": 0.0, "name": "Moorkröte"},
	"wisp": {"hp": 10.0, "speed": 45.0, "dmg": 4.0, "aggro": 150.0, "sprite": "", "gold": 2, "herb": 0.0, "name": "Irrlicht"},
	"bat": {"hp": 7.0, "speed": 56.0, "dmg": 3.0, "aggro": 140.0, "sprite": "bat", "gold": 1, "herb": 0.0, "name": "Gruftflatterer"},
}

var kind := "slime"
var cfg: Dictionary
var dir := Vector2.ZERO
var state_t := 0.0
var move_t := 0.0
var throw_cd := 2.0
var anim := 0.0
var level := 1
var variant := ""
var elite := false
var tint := Color.WHITE
var display_name := ""

const VARIANTS := {
	"frost": {"tint": Color(0.7, 0.85, 1.25), "prefix": "Frost"},
	"sand": {"tint": Color(1.2, 1.0, 0.7), "prefix": "Wüsten"},
}


func setup(k: String, lvl := 1, var_name := "") -> void:
	kind = k
	level = lvl
	variant = var_name
	cfg = TYPES[k].duplicate()
	var mult := 1.0 + 0.45 * (level - 1)
	cfg["hp"] = cfg["hp"] * mult
	cfg["dmg"] = cfg["dmg"] * (1.0 + 0.3 * (level - 1))
	cfg["gold"] = int(cfg["gold"] * (1.0 + 0.5 * (level - 1)))
	display_name = cfg["name"]
	if VARIANTS.has(variant):
		tint = VARIANTS[variant]["tint"]
		display_name = VARIANTS[variant]["prefix"] + display_name.to_lower()
	max_hp = cfg["hp"]
	hp = max_hp
	if cfg["sprite"] != "":
		tex = Art.sprite(cfg["sprite"])
	radius = 5.0
	state_t = randf() * 1.5
	add_to_group("enemies")


func make_elite() -> void:
	elite = true
	max_hp *= 2.5
	hp = max_hp
	cfg["dmg"] = cfg["dmg"] * 1.5
	cfg["gold"] = cfg["gold"] * 4
	cfg["speed"] = cfg["speed"] * 1.1
	draw_scale = 1.35
	radius = 6.5
	tint = tint * Color(1.25, 0.85, 0.85)
	display_name = "Elite-" + display_name


func _process(delta: float) -> void:
	tick_common(delta)
	anim += delta
	state_t -= delta
	throw_cd -= delta
	var p: Player = main.player
	var to_p := p.position - position
	var d := to_p.length()
	var aggro: float = cfg["aggro"]
	var speed: float = cfg["speed"]
	var moving := true
	match kind:
		"slime", "toad":
			if state_t <= 0.0:
				state_t = randf_range(0.9, 1.4)
				move_t = 0.45
				dir = to_p.normalized() if d < aggro else Vector2.from_angle(randf() * TAU)
			move_t -= delta
			moving = move_t > 0.0
			bob = -sin(clampf(move_t / 0.45, 0.0, 1.0) * PI) * 4.0 if moving else 0.0
			if kind == "toad" and not moving and d < 100.0 and throw_cd <= 0.0:
				throw_cd = randf_range(2.0, 3.2)
				main.spawn_projectile("poison", position, to_p.normalized() * 95.0, 5.0, "enemy", "")
		"bat", "wisp":
			if kind == "wisp" and d < 110.0 and throw_cd <= 0.0:
				throw_cd = randf_range(2.5, 3.5)
				main.spawn_projectile("orb", position, to_p.normalized() * 80.0, 4.0, "enemy", "")
			if state_t <= 0.0:
				state_t = 0.3
				var jitter := Vector2.from_angle(randf() * TAU) * 0.9
				dir = ((to_p.normalized() if d < aggro else Vector2.ZERO) + jitter).normalized()
			bob = sin(anim * 14.0) * 2.0 - 4.0
		_:
			if d < aggro:
				dir = to_p.normalized()
			elif state_t <= 0.0:
				state_t = randf_range(1.0, 2.5)
				dir = Vector2.from_angle(randf() * TAU) if randf() < 0.6 else Vector2.ZERO
			bob = -absf(sin(anim * 9.0)) * 1.2 if dir != Vector2.ZERO else 0.0
			if kind == "skeleton" and d < 120.0 and d > 34.0 and throw_cd <= 0.0:
				throw_cd = randf_range(2.2, 3.4)
				main.spawn_projectile("bone", position, to_p.normalized() * 110.0, 5.0, "enemy", "")
				if d < 90.0:
					dir = Vector2.ZERO
	if dir.x != 0.0:
		flip = dir.x < 0.0
	if moving:
		move((dir * speed + knock) * delta)
	else:
		move(knock * delta)
	if d < radius + p.radius + 3.0:
		p.take_damage(cfg["dmg"], to_p.normalized())
	queue_redraw()


func take_hit(dmg: float, kb: Vector2, crit := false) -> void:
	hp -= dmg
	flash = 0.15
	knock = kb
	Game.play_sfx("hit")
	main.fx.text(position + Vector2(0, -14), ("%d!" if crit else "%d") % roundi(dmg), Color("ffe060") if crit else Color.WHITE)
	if hp <= 0.0:
		die()


func die() -> void:
	Game.play_sfx("enemy_die")
	var bc := {"skeleton": Color("e8e0c8"), "slime": Color("78c850"), "toad": Color("78c850"), "wisp": Color("a0f0ff")}
	main.fx.burst(position, bc.get(kind, Color("9090a0")), 12)
	var g: int = cfg["gold"]
	if randf() < 0.7:
		main.spawn_pickup("gold", randi_range(1, g), position)
	if randf() < cfg["herb"]:
		main.spawn_pickup("kraeuter", 1, position + Vector2(4, 0))
	if randf() < 0.08:
		main.spawn_pickup("trank", 1, position + Vector2(-4, 0))
	if kind == "wolf" and randf() < 0.6:
		main.spawn_pickup("felle", 1, position + Vector2(-3, 3))
	if randf() < (0.5 if elite else 0.07):
		main.spawn_pickup(Items.roll_loot(level, elite), 1, position + Vector2(0, -4))
	if kind == "toad" and randf() < 0.35:
		main.spawn_pickup("pilze", 1, position + Vector2(4, 4))
	if kind == "skeleton" and randf() < 0.4:
		main.spawn_pickup("pfeile", 3, position + Vector2(0, 4))
	queue_free()


func _draw() -> void:
	if kind == "wisp":
		var r := 4.0 + sin(anim * 8.0) * 0.8
		var c := Color(1.0, 0.4, 0.4) if flash > 0.0 else Color("a0f0ff")
		draw_circle(Vector2(0, bob), r * 2.2, Color(c.r, c.g, c.b, 0.18))
		draw_circle(Vector2(0, bob), r, c)
		draw_circle(Vector2(0, bob), r * 0.45, Color.WHITE)
	else:
		draw_sprite(tint)
	if elite:
		draw_arc(Vector2(0, 4), 9.0, 0, TAU, 16, Color(1, 0.5, 0.2, 0.6), 1.0)
	if hp < max_hp:
		draw_rect(Rect2(-7, -15, 14, 2), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-7, -15, 14.0 * hp / max_hp, 2), Color("e04040"))
