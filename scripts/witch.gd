class_name Witch
extends Entity
## Ulgra, die Moorhexe – end boss of the Versunkener Tempel.

var active := false
var phase := 1
var mode := "float"
var mode_t := 2.0
var anim := 0.0
var next_attack := 0
var alpha := 1.0
var orbit := 1.0
var display_name := "Ulgra, die Moorhexe"


const VARIANTS := {
	"kaldor": {"name": "Kaldor, der Frostwächter", "hp": 480.0, "tint": Color(0.65, 0.85, 1.3), "flag": "boss3_dead", "drop": "frostklinge", "gold": 120},
	"zirra": {"name": "Zirra, die Sandseherin", "hp": 560.0, "tint": Color(1.25, 1.0, 0.65), "flag": "boss4_dead", "drop": "sonnenamulett", "gold": 150},
	"schatten": {"name": "Der Schattenkönig", "hp": 800.0, "tint": Color(0.55, 0.45, 0.8), "flag": "boss5_dead", "drop": "schattenplatte", "gold": 250},
}
var variant := ""
var tint := Color.WHITE
var dmg_mult := 1.0
var level := 1
var rift_k := -1
## attack mix (empty = classic pattern); phase_sets overrides per phase (final boss)
var attacks: Array = []
var phase_sets: Array = []
var minion := "skeleton" if false else "wisp"
const HP_FACTOR := {"kaldor": 1.0, "zirra": 1.0, "schatten": 1.9, "": 0.9}


## Scales a dungeon boss to the area level.
func apply_level(lvl: int) -> void:
	level = lvl
	dmg_mult = 1.0 + 0.17 * (lvl - 1)
	set_meta("hp_override", (300.0 + 70.0 * lvl) * float(HP_FACTOR.get(variant, 1.0)))


## Turns this boss into the guardian of a region's rift.
func setup_rift(k: int, nm: String, lvl: int, col: Color) -> void:
	rift_k = k
	variant = "riss"
	display_name = nm
	tint = col
	level = lvl
	dmg_mult = 1.0 + 0.17 * (lvl - 1)
	set_meta("hp_override", (300.0 + 70.0 * lvl) * (0.45 if k < 29 else 1.0))
	attacks = BossSkills.guardian_set(k, true)


func set_variant(v: String) -> void:
	variant = v
	var d: Dictionary = VARIANTS[v]
	display_name = d["name"]
	tint = d["tint"]
	dmg_mult = 1.0 + (d["hp"] - 400.0) / 500.0
	set_meta("hp_override", d["hp"])
	match v:
		"kaldor":
			attacks = ["charge", "frost_nova", "leap", "ground_slam"]
			set_meta("bullet", "ice")
		"zirra":
			attacks = ["fan", "spiral", "vanish", "meteor"]
		"schatten":
			minion = "shade"
			phase_sets = [["charge", "spiral", "bone_ring"], ["meteor", "leap", "summon", "spiral"],
				["meteor", "spiral", "frost_nova", "leap", "ground_slam", "charge"]]
			attacks = phase_sets[0]


func _ready() -> void:
	max_hp = 320.0
	if has_meta("hp_override"):
		max_hp = get_meta("hp_override")
	hp = max_hp
	radius = 9.0
	draw_scale = 2.0
	tex = Art.sprite("witch")
	add_to_group("enemies")


func _process(delta: float) -> void:
	tick_common(delta)
	anim += delta
	if mirror:
		mirror_move(delta)
		var lp: Player = main.player
		if active and position.distance_to(lp.position) < radius + lp.radius + 4.0:
			lp.take_damage(8.0 * dmg_mult, (lp.position - position).normalized())
		queue_redraw()
		return
	var p: Node2D = main.boss_target(position)
	var to_p := p.position - position
	var d := to_p.length()
	if not active:
		if d < 120.0:
			active = true
			main.boss_intro(self)
		queue_redraw()
		return
	mode_t -= delta
	bob = sin(anim * 3.0) * 3.0 - 4.0
	match mode:
		"float":
			# keep distance and circle around the player
			var want := to_p.normalized() * (d - 70.0) * 0.8
			var side := to_p.normalized().orthogonal() * orbit * (30.0 if phase == 1 else 45.0)
			if move((want + side + knock) * delta):
				orbit = -orbit
			if mode_t <= 0.0:
				_pick_attack()
		"vanish":
			alpha = clampf(mode_t / 0.4, 0.0, 1.0)
			if mode_t <= 0.0:
				_reappear()
		"appear":
			alpha = 1.0 - clampf(mode_t / 0.3, 0.0, 1.0)
			if mode_t <= 0.0:
				alpha = 1.0
				_ring()
				mode = "float"
				mode_t = 1.8 if phase == 1 else 1.2
		"cast":
			if mode_t <= 0.0:
				mode = "float"
				mode_t = 1.8 if phase == 1 else 1.2
	flip = to_p.x < 0.0
	if alpha > 0.5 and d < radius + float(p.get("radius")) + 3.0:
		main.hurt(p, 8.0 * dmg_mult, to_p.normalized())
	queue_redraw()


func _pick_attack() -> void:
	next_attack += 1
	if not attacks.is_empty():
		var list: Array = attacks if phase_sets.is_empty() else phase_sets[mini(phase - 1, phase_sets.size() - 1)]
		_do_attack(str(list[next_attack % list.size()]))
		return
	if phase == 2 and next_attack % 4 == 0 and main.count_enemies() < 5:
		mode = "cast"
		mode_t = 0.8
		for i in 2:
			var off := Vector2.from_angle(randf() * TAU) * 24.0
			main.spawn_enemy("wisp", position + off, level)
			main.fx.burst(position + off, Color("a0f0ff"), 12)
		Game.play_sfx("roar", 0.3)
		return
	if next_attack % 3 == 0 or (phase == 2 and next_attack % 2 == 0):
		mode = "vanish"
		mode_t = 0.4
		Game.play_sfx("fireball", 0.3)
		return
	mode = "cast"
	mode_t = 0.6
	var p: Node2D = main.boss_target(position)
	var base := (p.position - position).angle()
	var n := 3 if phase == 1 else 5
	for i in n:
		var a := base + (i - (n - 1) / 2.0) * 0.28
		main.spawn_projectile("poison", position + Vector2(0, -6), Vector2.from_angle(a) * 120.0, 6.0 * dmg_mult, "enemy", "")
	Game.play_sfx("arrow", 0.2)


func _do_attack(a: String) -> void:
	match a:
		"vanish":
			mode = "vanish"
			mode_t = 0.4
			Game.play_sfx("fireball", 0.3)
		"ring":
			mode = "cast"
			mode_t = 0.6
			_ring()
		"summon":
			mode = "cast"
			mode_t = 0.8
			if main.count_enemies() < 6:
				for i in 2:
					var off := Vector2.from_angle(randf() * TAU) * 24.0
					main.spawn_enemy(minion, position + off, level)
					main.fx.burst(position + off, Color("a0f0ff"), 12)
			Game.play_sfx("roar", 0.3)
		"fan":
			mode = "cast"
			mode_t = 0.6
			var p: Node2D = main.boss_target(position)
			var base := (p.position - position).angle()
			var n := 3 if phase == 1 else 5
			for i in n:
				var ang := base + (i - (n - 1) / 2.0) * 0.28
				main.spawn_projectile(get_meta("bullet", "poison"), position + Vector2(0, -6), Vector2.from_angle(ang) * 120.0, 6.0 * dmg_mult, "enemy", "")
			Game.play_sfx("arrow", 0.2)
		_:
			mode = "cast"
			mode_t = BossSkills.run(self, a)


func _reappear() -> void:
	var p: Node2D = main.boss_target(position)
	for i in 20:
		var cand := p.position + Vector2.from_angle(randf() * TAU) * randf_range(55.0, 100.0)
		if not main.world.blocked(cand, radius + 2.0):
			position = cand
			break
	mode = "appear"
	mode_t = 0.3
	main.fx.burst(position, Color("90e060"), 16)


func _ring() -> void:
	var n := 8 if phase == 1 else 12
	var off := randf() * TAU
	for i in n:
		main.spawn_projectile("orb", position, Vector2.from_angle(off + TAU * i / n) * 80.0, 5.0 * dmg_mult, "enemy", "")


func take_hit(dmg: float, kb: Vector2, crit := false) -> void:
	if is_queued_for_deletion() or hp <= 0.0:
		return
	if mirror:
		Net.send_hit(self, dmg, kb, crit)
		flash = 0.12
		Game.play_sfx("hit")
		main.fx.text(position + Vector2(0, -30), ("%d!" if crit else "%d") % roundi(dmg), Color("ffe060") if crit else Color.WHITE)
		return
	if alpha < 0.5:
		return
	if not active:
		active = true
		main.boss_intro(self)
	hp -= dmg
	flash = 0.12
	knock = kb * 0.3
	Game.play_sfx("hit")
	main.fx.text(position + Vector2(0, -30), ("%d!" if crit else "%d") % roundi(dmg), Color("ffe060") if crit else Color.WHITE)
	if not phase_sets.is_empty() and phase == 2 and hp < max_hp * 0.33:
		phase = 3
		main.boss_phase(self, 3)
	if not phase_sets.is_empty() and phase == 1 and hp < max_hp * 0.66:
		phase = 2
		main.boss_phase(self, 2)
	elif phase == 1 and hp < max_hp * 0.5 and phase_sets.is_empty():
		phase = 2
		Game.toast.emit(display_name.split(",")[0] + " kreischt vor Wut!", Color("a0ff80"))
		Game.play_sfx("roar", 0.0)
		main.shake(6.0)
	if hp <= 0.0:
		die()


func die() -> void:
	Net.on_killed(self)
	Chronik.record_boss(display_name)
	if rift_k < 0:
		Chronik.count("bosses")
	Game.play_sfx("explode")
	main.shake(8.0)
	for i in 4:
		main.fx.burst(position + Vector2(randf_range(-12, 12), randf_range(-16, 8)), Color("90e060") if i % 2 == 0 else Color("a0f0ff"), 20)
	if rift_k >= 0:
		main.spawn_pickup("gold", 20 + 12 * level, position + Vector2(12, 0))
		main.spawn_pickup(Items.roll_loot(level + 1, true), 1, position + Vector2(-12, 0))
		main.spawn_pickup(Items.roll_loot(level, true), 1, position + Vector2(0, 12))
		main.spawn_pickup("essenz", 1 + level / 6, position + Vector2(0, -12))
		_drop_legendary(0.5 if rift_k == Story.LAST else 0.1 + 0.004 * level)
		main.boss_defeated()
		main.rift_closed(rift_k)
		queue_free()
		return
	var vd: Dictionary = VARIANTS.get(variant, {"flag": "boss2_dead", "drop": "runenklinge", "gold": 80})
	Game.flags[vd["flag"]] = true
	main.spawn_pickup("splitter", 1, position)
	main.spawn_pickup("gold", vd["gold"], position + Vector2(12, 0))
	if randf() < 0.6:
		main.spawn_pickup(vd["drop"], 1, position + Vector2(-12, 0))
	else:
		main.spawn_pickup(Items.roll_loot(level + 2, true), 1, position + Vector2(-12, 0))
	_drop_legendary(0.45 if variant == "schatten" else 0.3)
	main.boss_defeated()
	queue_free()


## Legendary gear: can drop, but does not have to. Gems always, set pieces sometimes.
func _drop_legendary(chance: float) -> void:
	chance = minf(0.95, chance * Game.ng_legend_mult())
	main.spawn_pickup(Items.roll_gem(level + 2), 1, position + Vector2(-16, 0))
	if randf() < (0.2 if rift_k >= 0 else 0.3):
		main.spawn_pickup(Items.roll_set(maxi(level, 1) + 1), 1, position + Vector2(16, 8))
	var lid := Items.roll_legendary(maxi(level, 1) + 1, chance)
	if lid == "":
		return
	main.spawn_pickup(lid, 1, position + Vector2(0, 16))
	main.hud.add_toast("✦ Legendär: " + str(Items.def(lid)["name"]) + "!", Items.RARITY_COLORS[4])
	main.fx.ring(position, 40.0, Color("ff4a5a"), 24)


func _draw() -> void:
	if mode == "vanish" or mode == "appear":
		draw_circle(Vector2(0, 0), 14.0 * (1.0 - alpha) + 4.0, Color(0.5, 0.9, 0.4, 0.25))
	draw_sprite(Color(tint.r, tint.g, tint.b, alpha))
