class_name Boss
extends Entity
## Morgrath, der Knochenfürst – end boss of the Gruft von Morvenhall.

var active := false
var phase := 1
var mode := "walk"
var mode_t := 2.5
var charge_dir := Vector2.ZERO
var anim := 0.0
var next_attack := 0
var display_name := "Morgrath, der Knochenfürst"


const VARIANTS := {
	"kaldor": {"name": "Kaldor, der Frostwächter", "hp": 480.0, "tint": Color(0.65, 0.85, 1.3), "flag": "boss3_dead", "drop": "frostklinge", "gold": 120},
	"zirra": {"name": "Zirra, die Sandseherin", "hp": 560.0, "tint": Color(1.25, 1.0, 0.65), "flag": "boss4_dead", "drop": "sonnenamulett", "gold": 150},
	"schatten": {"name": "Der Schattenkönig", "hp": 800.0, "tint": Color(0.55, 0.45, 0.8), "flag": "boss5_dead", "drop": "schattenplatte", "gold": 250},
	"see": {"name": "Nhyra, die Tiefenmutter", "hp": 800.0, "tint": Color(0.5, 0.95, 0.9), "flag": "boss_see_dead", "drop": "", "gold": 600},
	"abgrund": {"name": "Xal'Vereth, der Hungernde Abgrund", "hp": 900.0, "tint": Color(0.45, 0.22, 0.5), "flag": "boss7_dead", "drop": "", "gold": 900},
}
var variant := ""
var tint := Color.WHITE
var dmg_mult := 1.0
var level := 1
var rift_k := -1
## attack mix (empty = classic pattern); phase_sets overrides per phase (final boss)
var attacks: Array = []
var phase_sets: Array = []
var minion := "skeleton" if true else "wisp"
## World bosses: [name, creature body, tint, attacks]
const WORLD := {
	"welt_golem": ["Granitherz, der Wandelnde Berg", "golem", Color(0.8, 0.75, 0.7), ["ground_slam", "leap", "meteor", "charge", "ground_slam"]],
	"welt_spinne": ["Vexa, Mutter der Netze", "spider", Color(0.7, 0.55, 0.9), ["spiral", "summon", "bone_ring", "leap", "spiral"]],
	"welt_baer": ["Grimmfell, der Uralte", "bear", Color(0.75, 0.6, 0.5), ["charge", "leap", "ground_slam", "summon", "charge"]],
	"welt_skorpion": ["Sandkaiser Khet", "scorpion", Color(1.2, 0.9, 0.55), ["spiral", "meteor", "charge", "frost_nova", "bone_ring"]],
}
const HP_FACTOR := {"kaldor": 1.0, "zirra": 1.0, "schatten": 1.9, "abgrund": 2.6, "see": 1.8, "": 0.8}


## Scales a dungeon boss to the area level.
func apply_level(lvl: int) -> void:
	level = lvl
	dmg_mult = 1.0 + 0.17 * (lvl - 1)
	set_meta("hp_override", (300.0 + 70.0 * lvl) * float(HP_FACTOR.get(variant, 1.0)))
	if WORLD.has(variant):
		set_meta("hp_override", (300.0 + 70.0 * lvl) * 2.4 * (1.0 + 0.6 * Net.peers.size()))


## A rift lord of the Endless Rift (every 5th floor).
func setup_tower(floor_n: int, lvl: int) -> void:
	variant = "riss"
	set_meta("tower", floor_n)
	display_name = ["Vorrak", "Esmera", "Thul", "Kazrun", "Mirael", "Ozzgar", "Lysenne", "Dravok"][(floor_n / 5) % 8] + ", Rissfürst der Ebene %d" % floor_n
	tint = Color(0.8 + 0.1 * (floor_n % 3), 0.45, 1.2)
	level = lvl
	dmg_mult = 1.0 + 0.17 * (lvl - 1)
	set_meta("hp_override", (300.0 + 70.0 * lvl) * 0.6)
	attacks = BossSkills.guardian_set((floor_n / 5) % 29, false)


## Turns this boss into the guardian of a region's rift.
func setup_rift(k: int, nm: String, lvl: int, col: Color) -> void:
	rift_k = k
	variant = "riss"
	display_name = nm
	tint = col
	level = lvl
	dmg_mult = 1.0 + 0.17 * (lvl - 1)
	set_meta("hp_override", (300.0 + 70.0 * lvl) * (0.45 if k < 29 else 1.0))
	attacks = BossSkills.guardian_set(k, false)


func set_variant(v: String) -> void:
	variant = v
	if WORLD.has(v):
		var wd: Array = WORLD[v]
		display_name = wd[0]
		tint = wd[2]
		attacks = wd[3]
		minion = {"golem": "golem", "spider": "spider", "bear": "wolf", "scorpion": "scorpion"}[wd[1]]
		set_meta("world_boss", true)
		return
	if not VARIANTS.has(v):
		return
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
		"see":
			naval = true
			set_meta("bullet", "wasser")
			set_meta("fxcol", Color(0.3, 0.75, 1.0))
			phase_sets = [["tentacles", "bone_ring", "tide"], ["whirl", "tentacles", "geysers", "tide"],
				["geysers", "whirl", "tentacles", "spiral", "tide", "geysers"]]
			attacks = phase_sets[0]
		"abgrund":
			minion = "shade"
			set_meta("bullet", "void")
			phase_sets = [["void_pull", "tentacles", "bone_ring", "tentacles"],
				["eclipse", "tentacles", "summon", "void_pull", "spiral"],
				["eclipse", "clones", "tentacles", "meteor", "void_pull", "tentacles", "spiral"]]
			attacks = phase_sets[0]


func _ready() -> void:
	max_hp = 260.0
	if has_meta("hp_override"):
		max_hp = get_meta("hp_override")
	hp = max_hp
	radius = 10.0 if variant not in ["abgrund", "see"] else 13.0
	draw_scale = 2.0
	tex = Art.sprite("boss")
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
	var spd := 30.0 if phase == 1 else (44.0 if phase == 2 else 58.0)
	match mode:
		"walk":
			move((to_p.normalized() * spd + knock) * delta)
			bob = -absf(sin(anim * 5.0)) * 2.0
			if mode_t <= 0.0:
				_pick_attack()
		"telegraph":
			bob = sin(anim * 40.0) * 1.5
			if mode_t <= 0.0:
				mode = "charge"
				mode_t = 0.75
				charge_dir = to_p.normalized()
				Game.play_sfx("roar", 0.1)
		"charge":
			var hit_wall := move(charge_dir * (175.0 if phase == 1 else 210.0) * delta)
			if hit_wall or mode_t <= 0.0:
				if hit_wall:
					main.shake(5.0)
					Game.play_sfx("explode")
				mode = "stunned"
				mode_t = 1.1 if phase == 1 else 0.7
		"stunned":
			bob = 0.0
			move(knock * delta)
			if mode_t <= 0.0:
				mode = "walk"
				mode_t = 1.6
		"cast":
			if bob > -10.0:
				bob = -3.0
			if mode_t <= 0.0:
				mode = "walk"
				mode_t = 2.0 if phase == 1 else (1.4 if phase == 2 else 0.9)
	if to_p.x != 0.0:
		flip = to_p.x < 0.0
	if d < radius + float(p.get("radius")) + 4.0:
		main.hurt(p, (10.0 if mode == "charge" else 7.0) * dmg_mult, to_p.normalized())
	queue_redraw()


func _pick_attack() -> void:
	next_attack += 1
	if not attacks.is_empty():
		var list: Array = attacks if phase_sets.is_empty() else phase_sets[mini(phase - 1, phase_sets.size() - 1)]
		_do_attack(str(list[next_attack % list.size()]))
		return
	if phase == 2 and next_attack % 3 == 0 and main.count_enemies() < 5:
		mode = "cast"
		mode_t = 0.8
		for i in 2:
			var off := Vector2.from_angle(randf() * TAU) * 28.0
			main.spawn_enemy("skeleton", position + off, level)
			main.fx.burst(position + off, Color("a060ff"), 14)
		Game.play_sfx("roar", 0.2)
		return
	if next_attack % 2 == 0:
		mode = "telegraph"
		mode_t = 0.65
		flash = 0.65
	else:
		mode = "cast"
		mode_t = 0.6
		var n := 10 if phase == 1 else 14
		var off := randf() * TAU
		for i in n:
			var a := off + TAU * i / n
			main.spawn_projectile("bone", position, Vector2.from_angle(a) * (85.0 if phase == 1 else 105.0), 6.0 * dmg_mult, "enemy", "")
		Game.play_sfx("fireball", 0.1)


func _do_attack(a: String) -> void:
	match a:
		"charge":
			mode = "telegraph"
			mode_t = 0.65 if phase < 3 else 0.45
			flash = 0.65
		"bone_ring":
			mode = "cast"
			mode_t = 0.6
			var n := 10 if phase == 1 else 14
			var off := randf() * TAU
			for i in n:
				main.spawn_projectile(get_meta("bullet", "bone"), position, Vector2.from_angle(off + TAU * i / n) * (85.0 if phase == 1 else 105.0), 6.0 * dmg_mult, "enemy", "")
			Game.play_sfx("fireball", 0.1)
		"summon":
			mode = "cast"
			mode_t = 0.8
			if main.count_enemies() < 6:
				for i in 2:
					var off2 := Vector2.from_angle(randf() * TAU) * 28.0
					if main.world.blocked(position + off2, 5.0):
						continue
					main.spawn_enemy(minion, position + off2, level, "schatten" if minion == "shade" else "")
					main.fx.burst(position + off2, Color("a060ff"), 14)
			Game.play_sfx("roar", 0.2)
		_:
			mode = "cast"
			mode_t = BossSkills.run(self, a) * (0.7 if phase >= 3 else 1.0)


func take_hit(dmg: float, kb: Vector2, crit := false) -> void:
	if is_queued_for_deletion() or hp <= 0.0:
		return
	if mirror:
		Net.send_hit(self, dmg, kb, crit)
		flash = 0.12
		Game.play_sfx("hit")
		main.fx.text(position + Vector2(0, -30), ("%d!" if crit else "%d") % roundi(dmg), Color("ffe060") if crit else Color.WHITE)
		return
	if not active:
		active = true
		main.boss_intro(self)
	var mult := 1.5 if mode == "stunned" else 1.0
	hp -= dmg * mult
	flash = 0.12
	knock = kb * 0.25
	Game.play_sfx("hit")
	main.fx.text(position + Vector2(0, -30), ("%d!" if crit or mult > 1.0 else "%d") % roundi(dmg * mult), Color("ffe060") if crit or mult > 1.0 else Color.WHITE)
	if not phase_sets.is_empty() and phase == 2 and hp < max_hp * 0.33:
		phase = 3
		main.boss_phase(self, 3)
	if not phase_sets.is_empty() and phase == 1 and hp < max_hp * 0.66:
		phase = 2
		main.boss_phase(self, 2)
	elif phase == 1 and hp < max_hp * 0.5 and phase_sets.is_empty():
		phase = 2
		Game.toast.emit(display_name.split(",")[0] + " rast vor Zorn!", Color("ff6060"))
		Game.play_sfx("roar", 0.0)
		main.shake(6.0)
	if hp <= 0.0:
		die()


func die() -> void:
	Net.on_killed(self)
	if has_meta("tower"):
		Chronik.count("riftlords")
	else:
		Chronik.record_boss(display_name)
	if rift_k < 0 and not has_meta("tower"):
		Chronik.count("bosses")
	Game.play_sfx("explode")
	Game.play_sfx("roar", 0.0)
	main.shake(8.0)
	for i in 4:
		main.fx.burst(position + Vector2(randf_range(-12, 12), randf_range(-16, 8)), Color("e8e0c8") if i % 2 == 0 else Color("a060ff"), 20)
	if has_meta("tower"):
		main.spawn_pickup("gold", 30 + 15 * level, position + Vector2(12, 0))
		main.spawn_pickup(Items.roll_loot(level + 2, true), 1, position + Vector2(-12, 0))
		main.spawn_pickup("essenz", 2 + level / 5, position + Vector2(0, -12))
		_drop_legendary(0.12 + 0.01 * int(get_meta("tower")))
		main.tower_boss_down(int(get_meta("tower")))
		main.boss = null
		queue_free()
		return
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
	if WORLD.has(variant):
		main.spawn_pickup("gold", 200 + 25 * level, position + Vector2(14, 0))
		main.spawn_pickup(Items.roll_loot(level + 2, true), 1, position + Vector2(-14, 0))
		main.spawn_pickup(Items.roll_loot(level + 1, true), 1, position + Vector2(0, 14))
		main.spawn_pickup("essenz", 4, position + Vector2(0, -14))
		_drop_legendary(0.25)
		main.boss_defeated()
		main.world_boss_down(self)
		queue_free()
		return
	if variant == "see":
		main.spawn_pickup("gold", 600 + 30 * level, position + Vector2(14, 0))
		main.spawn_pickup(Items.roll_loot(level + 2, true), 1, position + Vector2(-14, 0))
		main.spawn_pickup("essenz", 5, position + Vector2(0, -14))
		_drop_legendary(0.5)
		main.boss_defeated()
		main.sea_boss_down()
		queue_free()
		return
	if variant == "abgrund":
		main.spawn_pickup("gold", 900 + 40 * level, position + Vector2(14, 0))
		main.spawn_pickup(Items.roll_loot(level + 3, true), 1, position + Vector2(-14, 0))
		main.spawn_pickup(Items.roll_loot(level + 3, true), 1, position + Vector2(0, 14))
		main.spawn_pickup("essenz", 8, position + Vector2(0, -14))
		main.spawn_pickup("rissglas", 5, position + Vector2(10, -10))
		_drop_legendary(0.65)
		main.boss_defeated()
		main.abyss_boss_down()
		queue_free()
		return
	var vd: Dictionary = VARIANTS.get(variant, {"flag": "boss_dead", "drop": "ring_leben", "gold": 50})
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
	var fur := Deco.roll_loot(0.25)
	if fur != "":
		main.spawn_pickup(fur, 1, position + Vector2(-16, 14))
	if randf() < (0.2 if rift_k >= 0 else 0.3):
		main.spawn_pickup(Items.roll_set(maxi(level, 1) + 1), 1, position + Vector2(16, 8))
	var lid := Items.roll_legendary(maxi(level, 1) + 1, chance)
	if lid == "":
		return
	main.spawn_pickup(lid, 1, position + Vector2(0, 16))
	main.hud.add_toast("✦ Legendär: " + str(Items.def(lid)["name"]) + "!", Items.RARITY_COLORS[4])
	main.fx.ring(position, 40.0, Color("ff4a5a"), 24)


func _draw() -> void:
	if mode == "telegraph" and int(anim * 16.0) % 2 == 0:
		draw_circle(Vector2(0, 4), 16.0, Color(1, 0.2, 0.2, 0.25))
	if mode == "stunned":
		for i in 3:
			var a := anim * 4.0 + TAU * i / 3.0
			draw_circle(Vector2(cos(a) * 10.0, -30 + sin(a) * 3.0), 1.5, Color("ffe060"))
	draw_sprite(tint)
