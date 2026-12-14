class_name Enemy
extends Entity

const TYPES := {
	"slime": {"hp": 10.0, "speed": 40.0, "dmg": 4.0, "aggro": 90.0, "sprite": "slime", "gold": 2, "herb": 0.3, "name": "Schleim"},
	"wolf": {"hp": 18.0, "speed": 60.0, "dmg": 6.0, "aggro": 115.0, "sprite": "wolf", "gold": 3, "herb": 0.0, "name": "Grauwolf"},
	"skeleton": {"hp": 24.0, "speed": 34.0, "dmg": 7.0, "aggro": 130.0, "sprite": "skeleton", "gold": 5, "herb": 0.0, "name": "Gerippe"},
	"toad": {"hp": 16.0, "speed": 55.0, "dmg": 5.0, "aggro": 110.0, "sprite": "toad", "gold": 3, "herb": 0.0, "name": "Moorkröte"},
	"wisp": {"hp": 10.0, "speed": 45.0, "dmg": 4.0, "aggro": 150.0, "sprite": "", "gold": 2, "herb": 0.0, "name": "Irrlicht"},
	"bat": {"hp": 7.0, "speed": 56.0, "dmg": 3.0, "aggro": 140.0, "sprite": "bat", "gold": 1, "herb": 0.0, "name": "Gruftflatterer"},
	"spider": {"hp": 14.0, "speed": 64.0, "dmg": 5.0, "aggro": 125.0, "sprite": "slime", "gold": 3, "herb": 0.0, "name": "Höhlenspinne"},
	"golem": {"hp": 46.0, "speed": 26.0, "dmg": 11.0, "aggro": 100.0, "sprite": "skeleton", "gold": 7, "herb": 0.0, "name": "Steingolem"},
	"scorpion": {"hp": 22.0, "speed": 50.0, "dmg": 7.0, "aggro": 120.0, "sprite": "slime", "gold": 5, "herb": 0.0, "name": "Glutskorpion"},
	"bear": {"hp": 38.0, "speed": 48.0, "dmg": 9.0, "aggro": 110.0, "sprite": "wolf", "gold": 4, "herb": 0.0, "name": "Grizzly"},
	"shade": {"hp": 16.0, "speed": 44.0, "dmg": 6.0, "aggro": 160.0, "sprite": "", "gold": 4, "herb": 0.0, "name": "Schemen"},
	"pirate": {"hp": 26.0, "speed": 52.0, "dmg": 8.0, "aggro": 130.0, "sprite": "skeleton", "gold": 9, "herb": 0.0, "name": "Pirat"},
	"schneemann": {"hp": 4.0, "speed": 22.0, "dmg": 1.0, "aggro": 150.0, "sprite": "slime", "gold": 0, "herb": 0.0, "name": "Lebender Schneemann"},
	"schiff": {"hp": 70.0, "speed": 34.0, "dmg": 9.0, "aggro": 170.0, "sprite": "", "gold": 18, "herb": 0.0, "name": "Piratenschiff"},
}

## Region loot: material each monster family drops (needed for higher crafting tiers).
const MATERIAL := {"spider": ["spinnenseide", 0.45], "golem": ["golemkern", 0.35], "scorpion": ["chitin", 0.45],
	"bear": ["felle", 0.9], "shade": ["rissglas", 0.15], "wolf": ["felle", 0.6]}

var kind := "slime"
## v2.0 behaviour state (see MonsterAI)
var ai := ""
var ai_t := 0.0
var ai_cd := 1.0
var ai_v := Vector2.ZERO
var ai_p := Vector2.ZERO
var ai_n := 0
var stolen := 0
var burrowed := false
var revived := false
var shield_dir := Vector2.DOWN
var summons: Array = []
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
## being calmed by a tamer: stands still
var calm_t := 0.0

const VARIANTS := {
	"frost": {"tint": Color(0.7, 0.85, 1.25), "prefix": "Frost"},
	"sand": {"tint": Color(1.2, 1.0, 0.7), "prefix": "Wüsten"},
	"riss": {"tint": Color(1.15, 0.7, 1.3), "prefix": "Riss"},
	"schatten": {"tint": Color(0.5, 0.45, 0.75), "prefix": "Schatten"},
	"kult": {"tint": Color(1.1, 0.45, 0.45), "prefix": "Kult-"},
}


func setup(k: String, lvl := 1, var_name := "") -> void:
	kind = k
	level = lvl
	variant = var_name
	cfg = (TYPES[k] if TYPES.has(k) else MonsterAI.TYPES[k]).duplicate()
	var mult := Game.level_power(level)
	cfg["hp"] = cfg["hp"] * mult
	cfg["dmg"] = cfg["dmg"] * (1.0 + 0.17 * (level - 1))
	cfg["gold"] = int(cfg["gold"] * (1.0 + 0.4 * (level - 1)))
	cfg["speed"] = cfg["speed"] * (1.0 + 0.006 * (level - 1))
	display_name = cfg["name"]
	if VARIANTS.has(variant):
		tint = VARIANTS[variant]["tint"]
		display_name = VARIANTS[variant]["prefix"] + display_name.to_lower()
		if variant == "riss" or variant == "schatten" or variant == "kult":
			cfg["hp"] = cfg["hp"] * 1.2
		if variant == "kult":
			display_name = "Kult-" + cfg["name"]
			cfg["dmg"] = cfg["dmg"] * 1.1
	max_hp = cfg["hp"]
	hp = max_hp
	if cfg["sprite"] != "":
		tex = Art.sprite(cfg["sprite"])
	radius = 5.0
	if k == "schiff":
		naval = true
		radius = 9.0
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
	if mirror:
		mirror_move(delta)
		bob = -absf(sin(anim * 9.0)) * 1.2
		var lp: Player = main.player
		if position.distance_to(lp.position) < radius + lp.radius + 3.0:
			lp.take_damage(cfg["dmg"], (lp.position - position).normalized())
		queue_redraw()
		return
	if calm_t > 0.0:
		calm_t -= delta
		bob = 0.0
		move(knock * delta)
		queue_redraw()
		return
	var p: Node2D = main.enemy_target(position)
	var to_p := p.position - position
	var d := to_p.length()
	var aggro: float = cfg["aggro"] * main.weather_mult("aggro")
	var speed: float = cfg["speed"]
	var moving := true
	if MonsterAI.is_new(kind) and MonsterAI.tick(self, delta, p, to_p, d, aggro):
		if d < radius + float(p.get("radius")) + 3.0 and not burrowed and ai in ["", "open", "recover", "rest"]:
			MonsterAI.hit_target(self, p, 1.0, to_p.normalized(), str(cfg.get("elem", "")))
		queue_redraw()
		return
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
				main.spawn_projectile("poison", position, to_p.normalized() * 95.0, cfg["dmg"] * 0.8, "enemy", "")
		"bat", "wisp", "shade":
			if (kind == "wisp" or kind == "shade") and d < 110.0 and throw_cd <= 0.0:
				throw_cd = randf_range(2.5, 3.5)
				main.spawn_projectile("orb", position, to_p.normalized() * 80.0, cfg["dmg"] * 0.8, "enemy", "")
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
			if kind == "spider" and d < 90.0 and d > 30.0 and throw_cd <= 0.0:
				throw_cd = randf_range(2.5, 4.0)
				main.spawn_projectile("poison", position, to_p.normalized() * 100.0, cfg["dmg"] * 0.7, "enemy", "")
			if kind == "schneemann" and d < 120.0 and throw_cd <= 0.0:
				throw_cd = randf_range(1.6, 2.6)
				main.spawn_projectile("schnee", position, to_p.normalized() * 110.0, 0.5, "enemy", "")
			if kind == "pirate" and d < 110.0 and d > 30.0 and throw_cd <= 0.0:
				throw_cd = randf_range(2.4, 3.6)
				main.spawn_projectile("kugel", position, to_p.normalized() * 150.0, cfg["dmg"] * 0.8, "enemy", "")
				Game.play_sfx("explode", 0.4)
			if kind == "schiff":
				# ships keep their distance and fire broadsides
				if d < 70.0:
					dir = -to_p.normalized()
				elif d < aggro:
					dir = to_p.normalized().rotated(PI / 2.5)
				if d < 150.0 and throw_cd <= 0.0:
					throw_cd = randf_range(2.6, 3.8)
					for sa in [-0.25, 0.0, 0.25]:
						main.spawn_projectile("kugel", position, to_p.normalized().rotated(sa) * 120.0, cfg["dmg"] * 0.8, "enemy", "")
					main.fx.burst(position, Color("e0e0e0"), 8)
					Game.play_sfx("explode", 0.3)
			if kind == "skeleton" and d < 120.0 and d > 34.0 and throw_cd <= 0.0:
				throw_cd = randf_range(2.2, 3.4)
				main.spawn_projectile("bone", position, to_p.normalized() * 110.0, cfg["dmg"] * 0.7, "enemy", "")
				if d < 90.0:
					dir = Vector2.ZERO
	if dir.x != 0.0:
		flip = dir.x < 0.0
	if moving:
		move((dir * speed + knock) * delta)
	else:
		move(knock * delta)
	if d < radius + float(p.get("radius")) + 3.0 and not burrowed:
		if p is Player:
			(p as Player).take_damage(cfg["dmg"], to_p.normalized(), str(cfg.get("elem", "")))
		elif p is Npc:
			p.call("take_hit", float(cfg["dmg"]), Vector2.ZERO)
		elif p is Companion:
			(p as Companion).hurt_pet(float(cfg["dmg"]), to_p.normalized())
	queue_redraw()


func take_hit(dmg: float, kb: Vector2, crit := false) -> void:
	if is_queued_for_deletion() or hp <= 0.0:
		return
	dmg *= Chronik.lore_mult(kind) * (Chronik.lore_mult(variant) if variant != "" else 1.0)
	if MonsterAI.is_new(kind):
		var hf := MonsterAI.hit_factor(self, kb)
		if hf <= 0.0:
			main.fx.text(position + Vector2(0, -14), "Kein Treffer", Color(0.7, 0.7, 0.7))
			return
		if hf < 0.5 and randf() < 0.5:
			main.fx.text(position + Vector2(0, -22), "Geblockt" if kind == "knochenritter" else "Panzer", Color("c0c0d0"))
		dmg *= hf
	if variant in ["riss", "schatten", "kult"] and Shrines.is_on("solis"):
		dmg *= 1.15
	if mirror:
		Net.send_hit(self, dmg, kb, crit)
		flash = 0.15
		Game.play_sfx("hit")
		main.fx.text(position + Vector2(0, -14), ("%d!" if crit else "%d") % roundi(dmg), Color("ffe060") if crit else Color.WHITE)
		return
	hp -= dmg
	flash = 0.15
	knock = kb * (0.3 if kind in ["borke", "barbar", "knochenritter"] else 1.0)
	Game.play_sfx("hit")
	main.fx.text(position + Vector2(0, -14), ("%d!" if crit else "%d") % roundi(dmg), Color("ffe060") if crit else Color.WHITE)
	if hp <= 0.0:
		if MonsterAI.is_new(kind) and MonsterAI.on_death(self):
			return
		die()


func die() -> void:
	if kind == "schneemann":
		Game.play_sfx("hit", 0.3)
		main.fx.burst(position, Color.WHITE, 18)
		main.on_enemy_killed(self)
		Net.on_killed(self)
		queue_free()
		return
	Game.play_sfx("enemy_die")
	var bc := {"skeleton": Color("e8e0c8"), "slime": Color("78c850"), "toad": Color("78c850"), "wisp": Color("a0f0ff")}
	main.fx.burst(position, bc.get(kind, Color("9090a0")), 12)
	var g: int = int(cfg["gold"] * (1.5 if main.is_night() else 1.0))
	if randf() < 0.7:
		main.spawn_pickup("gold", randi_range(1, g), position)
	if randf() < cfg["herb"]:
		main.spawn_pickup("kraeuter", 1, position + Vector2(4, 0))
	if randf() < 0.08:
		main.spawn_pickup("trank", 1, position + Vector2(-4, 0))
	if kind == "schiff":
		main.spawn_pickup("holz", 3, position + Vector2(-4, 4))
		if randf() < 0.35:
			main.spawn_pickup("perle", 1, position + Vector2(4, -4))
	if kind == "pirate" and randf() < 0.12:
		main.spawn_pickup("perle", 1, position + Vector2(4, -4))
	if MonsterAI.DROPS.has(kind):
		var dr: Array = MonsterAI.DROPS[kind]
		if randf() < float(dr[1]) * (2.0 if elite else 1.0):
			main.spawn_pickup(str(dr[0]), int(dr[2]), position + Vector2(-3, 3))
	if stolen > 0:
		main.spawn_pickup("gold", stolen, position + Vector2(5, -2))
		Game.toast.emit("Du holst dir dein Gold zurück!", Color("ffd860"))
	if MATERIAL.has(kind) and randf() < float(MATERIAL[kind][1]) * (2.0 if elite else 1.0):
		main.spawn_pickup(MATERIAL[kind][0], 2 if kind == "bear" else 1, position + Vector2(-3, 3))
	if kind == "golem" and randf() < 0.5:
		main.spawn_pickup("erz", 1 + level / 6, position + Vector2(3, 3))
	if randf() < (0.6 if elite else (0.13 if main.is_night() else 0.08)) * (1.0 + Game.gear_stat("luck")):
		main.spawn_pickup(Items.roll_loot(level, elite), 1, position + Vector2(0, -4))
	if kind == "toad" and randf() < 0.35:
		main.spawn_pickup("pilze", 1, position + Vector2(4, 4))
	if kind == "skeleton" and randf() < 0.4:
		main.spawn_pickup("pfeile", 3, position + Vector2(0, 4))
	# region resources for arrows and scrolls
	if variant == "frost" and randf() < 0.35:
		main.spawn_pickup("frostkristall", 1, position + Vector2(-4, 4))
	if variant == "sand" and randf() < 0.35:
		main.spawn_pickup("sonnenstaub", 1, position + Vector2(-4, 4))
	if (kind == "toad" or kind == "slime" and level >= 4) and randf() < 0.3:
		main.spawn_pickup("giftdruese", 1, position + Vector2(4, -4))
	if (variant == "riss" or variant == "schatten") and randf() < 0.12:
		main.spawn_pickup("rissglas", 1, position + Vector2(4, -4))
	if randf() < (0.35 if elite else 0.03):
		main.spawn_pickup("essenz", 1, position + Vector2(-4, -4))
	if randf() < (0.12 if elite else 0.006):
		main.spawn_pickup(Items.roll_gem(level), 1, position + Vector2(4, 4))
	if elite and randf() < 0.03:
		main.spawn_pickup(Items.roll_set(level), 1, position + Vector2(-6, 6))
	main.on_enemy_killed(self)
	Net.on_killed(self)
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
