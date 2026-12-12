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
}
var variant := ""
var tint := Color.WHITE
var dmg_mult := 1.0
var level := 1
var rift_k := -1
const HP_FACTOR := {"kaldor": 1.0, "zirra": 1.0, "schatten": 1.25, "": 0.8}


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


func set_variant(v: String) -> void:
	variant = v
	var d: Dictionary = VARIANTS[v]
	display_name = d["name"]
	tint = d["tint"]
	dmg_mult = 1.0 + (d["hp"] - 400.0) / 500.0
	set_meta("hp_override", d["hp"])


func _ready() -> void:
	max_hp = 260.0
	if has_meta("hp_override"):
		max_hp = get_meta("hp_override")
	hp = max_hp
	radius = 10.0
	draw_scale = 2.0
	tex = Art.sprite("boss")
	add_to_group("enemies")


func _process(delta: float) -> void:
	tick_common(delta)
	anim += delta
	var p: Player = main.player
	var to_p := p.position - position
	var d := to_p.length()
	if not active:
		if d < 120.0:
			active = true
			main.boss_intro(self)
		queue_redraw()
		return
	mode_t -= delta
	var spd := 30.0 if phase == 1 else 44.0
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
			bob = -3.0
			if mode_t <= 0.0:
				mode = "walk"
				mode_t = 2.0 if phase == 1 else 1.4
	if to_p.x != 0.0:
		flip = to_p.x < 0.0
	if d < radius + p.radius + 4.0:
		p.take_damage((10.0 if mode == "charge" else 7.0) * dmg_mult, to_p.normalized())
	queue_redraw()


func _pick_attack() -> void:
	next_attack += 1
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


func take_hit(dmg: float, kb: Vector2, crit := false) -> void:
	if is_queued_for_deletion() or hp <= 0.0:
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
	if phase == 1 and hp < max_hp * 0.5:
		phase = 2
		Game.toast.emit(display_name.split(",")[0] + " rast vor Zorn!", Color("ff6060"))
		Game.play_sfx("roar", 0.0)
		main.shake(6.0)
	if hp <= 0.0:
		die()


func die() -> void:
	Game.play_sfx("explode")
	Game.play_sfx("roar", 0.0)
	main.shake(8.0)
	for i in 4:
		main.fx.burst(position + Vector2(randf_range(-12, 12), randf_range(-16, 8)), Color("e8e0c8") if i % 2 == 0 else Color("a060ff"), 20)
	if rift_k >= 0:
		main.spawn_pickup("gold", 20 + 12 * level, position + Vector2(12, 0))
		main.spawn_pickup(Items.roll_loot(level + 1, true), 1, position + Vector2(-12, 0))
		main.spawn_pickup(Items.roll_loot(level, true), 1, position + Vector2(0, 12))
		main.spawn_pickup("essenz", 1 + level / 6, position + Vector2(0, -12))
		main.boss_defeated()
		main.rift_closed(rift_k)
		queue_free()
		return
	var vd: Dictionary = VARIANTS.get(variant, {"flag": "boss_dead", "drop": "ring_leben", "gold": 50})
	Game.flags[vd["flag"]] = true
	main.spawn_pickup("splitter", 1, position)
	main.spawn_pickup("gold", vd["gold"], position + Vector2(12, 0))
	main.spawn_pickup(vd["drop"], 1, position + Vector2(-12, 0))
	main.boss_defeated()
	queue_free()


func _draw() -> void:
	if mode == "telegraph" and int(anim * 16.0) % 2 == 0:
		draw_circle(Vector2(0, 4), 16.0, Color(1, 0.2, 0.2, 0.25))
	if mode == "stunned":
		for i in 3:
			var a := anim * 4.0 + TAU * i / 3.0
			draw_circle(Vector2(cos(a) * 10.0, -30 + sin(a) * 3.0), 1.5, Color("ffe060"))
	draw_sprite(tint)
