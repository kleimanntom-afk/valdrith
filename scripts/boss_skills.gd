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


static func _alive(b: Node) -> bool:
	return is_instance_valid(b) and not b.is_queued_for_deletion() and b.hp > 0.0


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
	return 0.6


static func _ground_slam(b: Node) -> void:
	var main: Node = b.main
	var target: Vector2 = main.player.position
	main.fx.mark(target, 30.0, 0.7, Color(1.0, 0.4, 0.2))
	Game.play_sfx("roar", 0.2)
	await b.get_tree().create_timer(0.7).timeout
	if not _alive(b):
		return
	Game.play_sfx("explode", 0.1)
	main.shake(5.0)
	main.fx.ring(target, 30.0, Color("ffa060"), 30)
	if main.player.position.distance_to(target) < 32.0:
		main.player.take_damage(11.0 * b.dmg_mult, main.player.position - target)
	for i in 8:
		main.spawn_projectile("bone", target, Vector2.from_angle(TAU * i / 8.0) * 90.0, 5.0 * b.dmg_mult, "enemy", "")


static func _leap(b: Node) -> void:
	var main: Node = b.main
	var target: Vector2 = main.player.position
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
	if main.player.position.distance_to(target) < 28.0:
		main.player.take_damage(13.0 * b.dmg_mult, main.player.position - target)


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
		var p: Vector2 = main.player.position + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(18.0, 60.0))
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
		if main.player.position.distance_to(p) < 20.0:
			main.player.take_damage(10.0 * b.dmg_mult, main.player.position - p)
		await b.get_tree().create_timer(0.08).timeout


static func _frost_nova(b: Node) -> void:
	var main: Node = b.main
	main.fx.ring(b.position, 20.0, Color("a0e0ff"), 24)
	Game.play_sfx("fireball", 0.4)
	var n := 12 if b.phase < 2 else 16
	var off := randf() * TAU
	for i in n:
		main.spawn_projectile("ice", b.position, Vector2.from_angle(off + TAU * i / n) * 85.0, 5.0 * b.dmg_mult, "enemy", "")
