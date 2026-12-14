class_name BossSkills
extends RefCounted
## Extra attack patterns shared by bosses and rift guardians. Every boss gets its own mix.

const BOSS_POOL := ["charge", "bone_ring", "ground_slam", "leap", "spiral", "meteor", "frost_nova", "summon"]
const WITCH_POOL := ["fan", "vanish", "ring", "spiral", "meteor", "frost_nova", "summon", "ground_slam"]


## Attack set for a rift guardian (deterministic per region).
static func guardian_set(k: int, witch: bool) -> Array:
	var pool: Array = WITCH_POOL if witch else BOSS_POOL
	var out := [pool[k % 2]]  # one signature basic attack
	var i := k * 3 + 1
	while out.size() < (2 if k < 6 else 3 if k < 18 else 4):
		var a: String = pool[i % pool.size()]
		if not out.has(a):
			out.append(a)
		i += 5
	return out


static func _alive(b: Variant) -> bool:
	return is_instance_valid(b) and b.is_inside_tree() and not b.is_queued_for_deletion() and b.hp > 0.0


## Runs a named extra attack; returns how long the boss should stay in "cast".
static func run(b: Node, name: String) -> float:
	match name:
		"ground_slam":
			_ground_slam(b)
			return 1.1
		"leap":
			_leap(b)
			return 1.2
		"spiral":
			_spiral(b)
			return 1.5
		"meteor":
			_meteor(b)
			return 1.3
		"frost_nova":
			_frost_nova(b)
			return 0.9
		"void_pull":
			_void_pull(b)
			return 1.6
		"tentacles":
			_tentacles(b)
			return 1.3
		"eclipse":
			_eclipse(b)
			return 2.4
		"clones":
			_clones(b)
			return 1.0
		"whirl":
			_void_pull(b)
			return 1.6
		"tide":
			_tide(b)
			return 1.4
		"geysers":
			_geysers(b)
			return 1.3
	return 0.6


## Xal'Vereth: drags the hero in, then bursts.
static func _void_pull(b: Node) -> void:
	var main: Node = b.main
	var col: Color = b.get_meta("fxcol", Color(0.9, 0.1, 0.3))
	main.fx.ring(b.position, 60.0, col.lightened(0.2), 30)
	main.fx.mark(b.position, 34.0, 1.2, col)
	Game.play_sfx("roar", 0.1)
	for i in 14:
		if not _alive(b):
			return
		var p: Node2D = main.player
		var to: Vector2 = b.position - p.position
		if to.length() > 20.0 and to.length() < 200.0:
			var step: Vector2 = to.normalized() * 5.0
			if not main.world.blocked(p.position + step, 5.0):
				p.position += step
		await b.get_tree().create_timer(0.08).timeout
	if not _alive(b):
		return
	Game.play_sfx("explode", 0.0)
	main.shake(5.0)
	main.fx.burst(b.position, col.lightened(0.2), 30)
	main.area_hit(b.position, 34.0, 14.0 * b.dmg_mult)


## Xal'Vereth: void tentacles burst from the ground in lines.
static func _tentacles(b: Node) -> void:
	var main: Node = b.main
	var lines := 4 if b.phase < 2 else (6 if b.phase == 2 else 8)
	var off: float = (b.position.direction_to(main.boss_target(b.position).position)).angle()
	var spots := []
	for l in lines:
		var a := off + TAU * l / lines
		for s in range(1, 7):
			var p: Vector2 = b.position + Vector2.from_angle(a) * (18.0 + s * 20.0)
			spots.append([p, s])
			main.fx.mark(p, 11.0, 0.8 + s * 0.08, b.get_meta("fxcol", Color(0.75, 0.1, 0.35)))
	Game.play_sfx("roar", 0.25)
	await b.get_tree().create_timer(0.8).timeout
	for s in range(1, 7):
		if not _alive(b):
			return
		for sp in spots:
			if int(sp[1]) == s:
				main.fx.burst(sp[0], b.get_meta("fxcol", Color("c02050")), 6)
				main.area_hit(sp[0], 12.0, 9.0 * b.dmg_mult)
		Game.play_sfx("hit", 0.3)
		if not _alive(b):
			return
		await b.get_tree().create_timer(0.08).timeout


## Nhyra: a wall of water rolls across the arena, with one gap.
static func _tide(b: Node) -> void:
	var main: Node = b.main
	var target: Vector2 = main.boss_target(b.position).position
	var dir: Vector2 = (target - b.position).normalized()
	var side := dir.orthogonal()
	var gap := randi_range(-2, 2)
	var spots := []
	for row in range(1, 6):
		for k in range(-4, 5):
			if k == gap or k == gap + 1:
				continue
			var p: Vector2 = b.position + dir * (row * 26.0) + side * (k * 18.0)
			spots.append([p, row])
			main.fx.mark(p, 10.0, 0.7 + row * 0.12, Color(0.3, 0.7, 1.0))
	Game.toast.emit("Eine Flutwelle! Such die Lücke!", Color("a0e0ff"))
	await b.get_tree().create_timer(0.7).timeout
	for row in range(1, 6):
		if not _alive(b):
			return
		for sp in spots:
			if int(sp[1]) == row:
				main.fx.burst(sp[0], Color("a0e0ff"), 4)
				main.area_hit(sp[0], 11.0, 10.0 * b.dmg_mult)
		Game.play_sfx("hit", 0.4)
		if not _alive(b):
			return
		await b.get_tree().create_timer(0.12).timeout


## Nhyra: water geysers burst under the hero.
static func _geysers(b: Node) -> void:
	var main: Node = b.main
	var spots := []
	for i in (5 if b.phase < 3 else 8):
		var p: Vector2 = main.boss_target(b.position).position + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(16.0, 56.0))
		spots.append(p)
		main.fx.mark(p, 16.0, 0.9, Color(0.3, 0.75, 1.0))
	Game.play_sfx("fireball", 0.4)
	await b.get_tree().create_timer(0.9).timeout
	for p in spots:
		if not _alive(b):
			return
		main.fx.burst(p, Color("c0f0ff"), 16)
		main.area_hit(p, 18.0, 10.0 * b.dmg_mult)
		Game.play_sfx("explode", 0.3)
		if not _alive(b):
			return
		await b.get_tree().create_timer(0.07).timeout


## Xal'Vereth: darkness everywhere except one circle of light.
static func _eclipse(b: Node) -> void:
	var main: Node = b.main
	var target: Vector2 = main.boss_target(b.position).position
	var safe: Vector2 = target + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 70.0)
	for i in 8:
		if not main.world.blocked(safe, 8.0):
			break
		safe = target + Vector2.from_angle(randf() * TAU) * randf_range(30.0, 70.0)
	main.fx.mark(safe, 26.0, 2.0, Color(1.0, 0.95, 0.7))
	Game.toast.emit("Der Abgrund verschlingt das Licht! Flieh in den hellen Kreis!", Color("ffe0a0"))
	Game.play_sfx("roar", 0.0)
	await b.get_tree().create_timer(2.0).timeout
	if not _alive(b):
		return
	main.shake(7.0)
	Game.play_sfx("explode", 0.0)
	for p in [main.player] + main.get_tree().get_nodes_in_group("allies"):
		if is_instance_valid(p) and p.position.distance_to(safe) > 28.0:
			main.fx.burst(p.position, Color("400818"), 16)
			main.hurt(p, 20.0 * b.dmg_mult, Vector2.ZERO)


## Xal'Vereth: vanishes and leaves shadow copies of itself.
static func _clones(b: Node) -> void:
	var main: Node = b.main
	main.fx.burst(b.position, Color("400818"), 24)
	if main.count_enemies() < 8:
		for i in 3:
			var p: Vector2 = b.position + Vector2.from_angle(TAU * i / 3.0) * 40.0
			if main.world.blocked(p, 6.0):
				continue
			var e: Node = main.spawn_enemy("shade", p, b.level, "schatten")
			e.display_name = "Abgrundschatten"
			main.fx.burst(p, Color("c02050"), 14)
	var target: Vector2 = main.boss_target(b.position).position
	for i in 10:
		var np: Vector2 = target + Vector2.from_angle(randf() * TAU) * randf_range(50.0, 80.0)
		if not main.world.blocked(np, b.radius):
			b.position = np
			break
	main.fx.burst(b.position, Color("c02050"), 24)


static func _ground_slam(b: Node) -> void:
	var main: Node = b.main
	var target: Vector2 = main.boss_target(b.position).position
	main.fx.mark(target, 30.0, 0.7, Color(1.0, 0.4, 0.2))
	Game.play_sfx("roar", 0.2)
	await b.get_tree().create_timer(0.7).timeout
	if not _alive(b):
		return
	Game.play_sfx("explode", 0.1)
	main.shake(5.0)
	main.fx.ring(target, 30.0, Color("ffa060"), 30)
	main.area_hit(target, 32.0, 11.0 * b.dmg_mult)
	for i in 8:
		main.spawn_projectile("bone", target, Vector2.from_angle(TAU * i / 8.0) * 90.0, 5.0 * b.dmg_mult, "enemy", "")


static func _leap(b: Node) -> void:
	var main: Node = b.main
	var target: Vector2 = main.boss_target(b.position).position
	main.fx.mark(target, 24.0, 0.6, Color(1.0, 0.2, 0.2))
	b.bob = -14.0
	await b.get_tree().create_timer(0.6).timeout
	if not _alive(b):
		return
	if not main.world.blocked(target, b.radius):
		b.position = target
	b.bob = 0.0
	Game.play_sfx("explode", 0.0)
	main.shake(6.0)
	main.fx.ring(target, 26.0, Color("e0d0c0"), 26)
	main.area_hit(target, 28.0, 13.0 * b.dmg_mult)


static func _spiral(b: Node) -> void:
	var main: Node = b.main
	var off := randf() * TAU
	var n := 18 if b.phase < 2 else 26
	for i in n:
		if not _alive(b):
			return
		var a := off + i * 0.55
		main.spawn_projectile(b.get_meta("bullet", "orb"), b.position, Vector2.from_angle(a) * 95.0, 4.5 * b.dmg_mult, "enemy", "")
		if i % 3 == 0:
			Game.play_sfx("arrow", 0.3)
		await b.get_tree().create_timer(0.06).timeout


static func _meteor(b: Node) -> void:
	var main: Node = b.main
	var spots := []
	var n := 4 if b.phase < 2 else 6
	for i in n:
		var p: Vector2 = main.boss_target(b.position).position + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(18.0, 60.0))
		spots.append(p)
		main.fx.mark(p, 18.0, 0.9, Color(1.0, 0.55, 0.1))
	Game.play_sfx("fireball", 0.2)
	await b.get_tree().create_timer(0.9).timeout
	for p in spots:
		if not _alive(b):
			return
		Game.play_sfx("explode", 0.2)
		main.fx.burst(p, Color("ff8a30"), 18)
		main.shake(2.0)
		main.area_hit(p, 20.0, 10.0 * b.dmg_mult)
		await b.get_tree().create_timer(0.08).timeout


static func _frost_nova(b: Node) -> void:
	var main: Node = b.main
	main.fx.ring(b.position, 20.0, Color("a0e0ff"), 24)
	Game.play_sfx("fireball", 0.4)
	var n := 12 if b.phase < 2 else 16
	var off := randf() * TAU
	for i in n:
		main.spawn_projectile("ice", b.position, Vector2.from_angle(off + TAU * i / n) * 85.0, 5.0 * b.dmg_mult, "enemy", "")
