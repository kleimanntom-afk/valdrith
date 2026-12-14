class_name MonsterAI
## Behaviour of the v2.0 monster families. Each one fights in its own way:
## charges, lunges, ranged kiting, ground slams, shields, summons, dives, spore clouds,
## roots, frost novas, burrowing, fire trails, armoured shells, revival and teleport strikes.

## new kinds -> base stats (level 1). "elem" = element of its attacks.
const TYPES := {
	"keiler": {"hp": 30.0, "speed": 50.0, "dmg": 8.0, "aggro": 120.0, "sprite": "wolf", "gold": 4, "herb": 0.0, "name": "Wildkeiler"},
	"wegelagerer": {"hp": 26.0, "speed": 58.0, "dmg": 7.0, "aggro": 130.0, "sprite": "skeleton", "gold": 10, "herb": 0.0, "name": "Wegelagerer"},
	"schuetze": {"hp": 20.0, "speed": 50.0, "dmg": 7.0, "aggro": 165.0, "sprite": "skeleton", "gold": 9, "herb": 0.0, "name": "Banditenschütze"},
	"barbar": {"hp": 54.0, "speed": 40.0, "dmg": 12.0, "aggro": 120.0, "sprite": "skeleton", "gold": 8, "herb": 0.0, "name": "Hügelbarbar"},
	"knochenritter": {"hp": 50.0, "speed": 33.0, "dmg": 10.0, "aggro": 130.0, "sprite": "skeleton", "gold": 7, "herb": 0.0, "name": "Knochenritter"},
	"beschwoerer": {"hp": 30.0, "speed": 38.0, "dmg": 6.0, "aggro": 170.0, "sprite": "skeleton", "gold": 9, "herb": 0.0, "name": "Totenbeschwörer", "elem": "shadow"},
	"harpyie": {"hp": 22.0, "speed": 70.0, "dmg": 8.0, "aggro": 175.0, "sprite": "bat", "gold": 6, "herb": 0.0, "name": "Sturmharpyie"},
	"pilzling": {"hp": 28.0, "speed": 30.0, "dmg": 6.0, "aggro": 100.0, "sprite": "slime", "gold": 3, "herb": 0.4, "name": "Pilzling", "elem": "poison"},
	"borke": {"hp": 72.0, "speed": 22.0, "dmg": 11.0, "aggro": 130.0, "sprite": "skeleton", "gold": 6, "herb": 0.2, "name": "Borkenwächter"},
	"frostgeist": {"hp": 26.0, "speed": 44.0, "dmg": 7.0, "aggro": 165.0, "sprite": "", "gold": 6, "herb": 0.0, "name": "Frostgeist", "elem": "frost"},
	"sandwurm": {"hp": 50.0, "speed": 72.0, "dmg": 13.0, "aggro": 170.0, "sprite": "slime", "gold": 8, "herb": 0.0, "name": "Sandwurm"},
	"glutwesen": {"hp": 32.0, "speed": 42.0, "dmg": 8.0, "aggro": 165.0, "sprite": "", "gold": 7, "herb": 0.0, "name": "Glutwesen", "elem": "fire"},
	"krabbe": {"hp": 44.0, "speed": 46.0, "dmg": 9.0, "aggro": 115.0, "sprite": "slime", "gold": 6, "herb": 0.0, "name": "Riesenkrabbe"},
	"mumie": {"hp": 40.0, "speed": 30.0, "dmg": 9.0, "aggro": 140.0, "sprite": "skeleton", "gold": 8, "herb": 0.0, "name": "Mumie", "elem": "poison"},
	"phantom": {"hp": 36.0, "speed": 46.0, "dmg": 11.0, "aggro": 175.0, "sprite": "skeleton", "gold": 9, "herb": 0.0, "name": "Phantomritter", "elem": "shadow"},
}
## extra material drops: kind -> [item, chance, amount]
const DROPS := {
	"keiler": ["felle", 0.7, 1], "wegelagerer": ["erz", 0.3, 1], "schuetze": ["eisenpfeile", 0.5, 4], "barbar": ["erz", 0.5, 2],
	"knochenritter": ["erz", 0.4, 1], "beschwoerer": ["essenz", 0.25, 1], "harpyie": ["felle", 0.4, 1], "pilzling": ["pilze", 0.7, 2],
	"borke": ["holz", 0.9, 3], "frostgeist": ["frostkristall", 0.55, 1], "sandwurm": ["chitin", 0.55, 1], "glutwesen": ["sonnenstaub", 0.55, 1],
	"krabbe": ["chitin", 0.5, 1], "mumie": ["spinnenseide", 0.45, 1], "phantom": ["rissglas", 0.2, 1],
}
const NAMES := {"keiler": "Wildkeiler", "wegelagerer": "Wegelagerer", "schuetze": "Banditenschützen", "barbar": "Hügelbarbaren",
	"knochenritter": "Knochenritter", "beschwoerer": "Totenbeschwörer", "harpyie": "Sturmharpyien", "pilzling": "Pilzlinge",
	"borke": "Borkenwächter", "frostgeist": "Frostgeister", "sandwurm": "Sandwürmer", "glutwesen": "Glutwesen", "krabbe": "Riesenkrabben",
	"mumie": "Mumien", "phantom": "Phantomritter"}
const PROJ_ELEM := {"poison": "poison", "orb": "shadow", "ice": "frost", "schnee": "frost", "schattenbolzen": "shadow",
	"eissplitter": "frost", "glut": "fire", "binde": "poison", "spore": "poison"}


static func is_new(kind: String) -> bool:
	return TYPES.has(kind)


static func _face(e: Enemy, v: Vector2) -> void:
	if v.x != 0.0:
		e.flip = v.x < 0.0


## Contact or area hit on the player / pet / escort.
static func hit_target(e: Enemy, p: Node2D, mult: float, dir: Vector2, elem := "") -> void:
	if p is Player:
		(p as Player).take_damage(e.cfg["dmg"] * mult, dir, elem)
	elif p is Npc:
		p.call("take_hit", float(e.cfg["dmg"]) * mult, Vector2.ZERO)
	elif p is Companion:
		(p as Companion).hurt_pet(float(e.cfg["dmg"]) * mult, dir)


## Area attack centred on pos: hits every valid target inside r.
static func area(e: Enemy, pos: Vector2, r: float, mult: float, elem := "") -> void:
	var main: Node = e.main
	var tgts: Array = [main.player]
	if main.pet and is_instance_valid(main.pet):
		tgts.append(main.pet)
	if main.escort and is_instance_valid(main.escort) and main.escort.following:
		tgts.append(main.escort)
	for t in tgts:
		if t.position.distance_to(pos) < r + float(t.get("radius")):
			hit_target(e, t, mult, (t.position - pos).normalized(), elem)


## Returns true when the monster moved itself this frame.
static func tick(e: Enemy, delta: float, p: Node2D, to_p: Vector2, d: float, aggro: float) -> bool:
	var main: Node = e.main
	var spd: float = e.cfg["speed"]
	var n := to_p.normalized() if d > 0.01 else Vector2.RIGHT
	e.ai_t -= delta
	e.ai_cd -= delta
	match e.kind:
		"keiler":
			match e.ai:
				"wind":
					e.bob = sin(e.anim * 40.0) * 1.2
					if e.ai_t <= 0.0:
						e.ai = "charge"
						e.ai_t = 0.75
						Game.play_sfx("roar", 0.3)
					return true
				"charge":
					var blocked := e.move((e.ai_v * spd * 3.4 + e.knock) * delta)
					if int(e.anim * 30.0) % 3 == 0:
						main.fx.puff(e.position + Vector2(0, 4))
					if d < e.radius + 8.0 and e.ai_n == 0:
						e.ai_n = 1
						hit_target(e, p, 1.5, e.ai_v)
					if blocked or e.ai_t <= 0.0:
						e.ai = "stun" if blocked else "rest"
						e.ai_t = 1.3 if blocked else 0.7
						if blocked:
							main.fx.text(e.position + Vector2(0, -16), "Betäubt!", Color("ffe080"))
							main.shake(1.5)
					return true
				"stun", "rest":
					e.bob = 0.0
					if e.ai_t <= 0.0:
						e.ai = ""
						e.ai_cd = randf_range(1.0, 2.0)
					return true
			if d < aggro and d < 110.0 and e.ai_cd <= 0.0:
				e.ai = "wind"
				e.ai_t = 0.6
				e.ai_v = n
				e.ai_n = 0
				_face(e, n)
				main.fx.mark(p.position, 10.0, 0.6, Color(1.0, 0.6, 0.3))
				return true
			return false
		"wegelagerer":
			if e.ai == "lunge":
				e.move((e.ai_v * spd * 3.2 + e.knock) * delta)
				if d < e.radius + 9.0 and e.ai_n == 0:
					e.ai_n = 1
					hit_target(e, p, 1.2, e.ai_v)
					if p is Player:
						var steal := mini(int(Game.inv.get("gold", 0)), 4 + e.level * 2)
						if steal > 0:
							Game.inv["gold"] = int(Game.inv["gold"]) - steal
							e.stolen += steal
							main.fx.text(e.position + Vector2(0, -22), "-%d Gold" % steal, Color("ffd860"))
							Game.toast.emit("Der Wegelagerer stiehlt %d Gold! Hol es dir zurück." % steal, Color("ffd860"))
				if e.ai_t <= 0.0:
					e.ai = "back"
					e.ai_t = 0.6
				return true
			if e.ai == "back":
				e.move((-n * spd * 1.2 + e.knock) * delta)
				if e.ai_t <= 0.0:
					e.ai = ""
				return true
			if d < aggro:
				# circle at a knife's distance, then lunge
				var side := n.orthogonal() * (1.0 if e.get_instance_id() % 2 == 0 else -1.0)
				var want := (n * (1.0 if d > 46.0 else -0.4) + side * 0.8).normalized()
				e.move((want * spd + e.knock) * delta)
				_face(e, n)
				if d < 58.0 and e.ai_cd <= 0.0:
					e.ai = "lunge"
					e.ai_t = 0.28
					e.ai_v = n
					e.ai_n = 0
					e.ai_cd = randf_range(1.6, 2.4)
				return true
			return false
		"schuetze":
			if d >= aggro:
				return false
			if e.ai == "aim":
				_face(e, n)
				if e.ai_t <= 0.0:
					e.ai = ""
					main.spawn_projectile("arrow_bolt", e.position, n * 175.0, e.cfg["dmg"] * 0.95, "enemy", "")
					Game.play_sfx("arrow", 0.2)
				return true
			var mv := Vector2.ZERO
			if d < 75.0:
				mv = -n
			elif d > 125.0:
				mv = n
			else:
				mv = n.orthogonal() * (1.0 if int(e.anim) % 4 < 2 else -1.0) * 0.6
			e.move((mv * spd + e.knock) * delta)
			_face(e, n)
			if e.ai_cd <= 0.0 and d < 150.0:
				e.ai = "aim"
				e.ai_t = 0.45
				e.ai_cd = randf_range(2.0, 2.8)
				main.fx.text(e.position + Vector2(0, -18), "!", Color("ff9070"))
			return true
		"barbar":
			if e.ai == "slam":
				e.bob = -absf(sin(e.ai_t * 9.0)) * 3.0
				if e.ai_t <= 0.0:
					e.ai = "recover"
					e.ai_t = 0.7
					area(e, e.ai_p, 34.0, 1.7)
					main.fx.ring(e.ai_p, 34.0, Color("c8a070"), 22)
					main.fx.burst(e.ai_p, Color("8a6a40"), 14)
					main.shake(4.0)
					Game.play_sfx("explode", 0.2)
				return true
			if e.ai == "recover":
				if e.ai_t <= 0.0:
					e.ai = ""
				return true
			if d < 40.0 and e.ai_cd <= 0.0:
				e.ai = "slam"
				e.ai_t = 0.85
				e.ai_p = e.position + n * 12.0
				e.ai_cd = randf_range(2.8, 3.6)
				main.fx.mark(e.ai_p, 34.0, 0.85, Color(1.0, 0.35, 0.2))
				Game.play_sfx("roar", 0.4)
				return true
			return false
		"knochenritter":
			e.shield_dir = n
			if e.ai == "bash":
				e.move((e.ai_v * spd * 3.6 + e.knock) * delta)
				if d < e.radius + 9.0 and e.ai_n == 0:
					e.ai_n = 1
					hit_target(e, p, 1.3, e.ai_v)
					if p is Player:
						(p as Player).knock = e.ai_v * 260.0
				if e.ai_t <= 0.0:
					e.ai = ""
				return true
			if d < 70.0 and d > 24.0 and e.ai_cd <= 0.0:
				e.ai = "bash"
				e.ai_t = 0.3
				e.ai_v = n
				e.ai_n = 0
				e.ai_cd = randf_range(3.5, 4.5)
				return true
			return false
		"beschwoerer":
			if d >= aggro:
				return false
			var mv2 := Vector2.ZERO
			if d < 80.0:
				mv2 = -n
			elif d > 130.0:
				mv2 = n
			e.move((mv2 * spd + e.knock) * delta)
			_face(e, n)
			if e.ai_cd <= 0.0:
				e.ai_cd = randf_range(2.2, 3.0)
				main.spawn_projectile("schattenbolzen", e.position, n * 100.0, e.cfg["dmg"] * 1.1, "enemy", "")
			if e.ai_t <= 0.0:
				e.ai_t = randf_range(7.0, 9.0)
				e.summons = e.summons.filter(func(s): return is_instance_valid(s))
				if e.summons.size() < 3 and not Net.client():
					for i in 2:
						var sp: Vector2 = e.position + Vector2.from_angle(randf() * TAU) * 22.0
						main.fx.ring(sp, 12.0, Color("a070ff"), 10)
						var mk := "skeleton" if i == 0 else "bat"
						var m: Enemy = main.spawn_enemy(mk, sp, maxi(1, e.level - 2), "schatten")
						e.summons.append(m)
					main.fx.text(e.position + Vector2(0, -22), "Erhebt euch!", Color("c090ff"))
					e.ai_n += 1
			return true
		"harpyie":
			e.bob = sin(e.anim * 6.0) * 2.0 - 8.0
			if d >= aggro:
				return false
			match e.ai:
				"dive":
					e.move((e.ai_v * spd * 3.0 + e.knock) * delta)
					e.bob = -2.0
					if d < e.radius + 9.0 and e.ai_n == 0:
						e.ai_n = 1
						hit_target(e, p, 1.4, e.ai_v)
					if e.ai_t <= 0.0:
						e.ai = "rise"
						e.ai_t = 0.7
					return true
				"rise":
					e.move((-n * spd * 1.4 + e.knock) * delta)
					if e.ai_t <= 0.0:
						e.ai = ""
						e.ai_cd = randf_range(1.8, 2.8)
					return true
			# circle overhead, then swoop
			var orbit := n.orthogonal() * (1.0 if e.get_instance_id() % 2 == 0 else -1.0)
			var radial := n * clampf((d - 85.0) / 30.0, -1.0, 1.0)
			e.move(((orbit + radial).normalized() * spd + e.knock) * delta)
			_face(e, n)
			if e.ai_cd <= 0.0 and d < 120.0:
				e.ai = "dive"
				e.ai_t = 0.45
				e.ai_v = n
				e.ai_n = 0
				main.fx.text(e.position + Vector2(0, -20), "Kreisch!", Color("e0e0ff"))
				Game.play_sfx("swing", 0.3)
			return true
		"pilzling":
			if d < 46.0 and e.ai_cd <= 0.0:
				e.ai_cd = randf_range(4.0, 5.0)
				main.add_hazard(e.position, 26.0, 3.2, e.cfg["dmg"] * 0.45, "poison", Color(0.5, 0.95, 0.3), 0.0)
				main.fx.burst(e.position, Color("a0e060"), 16)
				main.fx.text(e.position + Vector2(0, -16), "Puff!", Color("a0e060"))
			return false
		"borke":
			if d < aggro and e.ai_cd <= 0.0 and d < 140.0:
				e.ai_cd = randf_range(3.2, 4.2)
				# roots burst out under the target after a short warning
				main.add_hazard(p.position, 16.0, 0.0, e.cfg["dmg"] * 1.1, "", Color(0.55, 0.4, 0.2), 0.9, 2.2)
				main.fx.text(e.position + Vector2(0, -22), "Wurzeln!", Color("c0a070"))
			return false
		"frostgeist":
			e.bob = sin(e.anim * 3.0) * 2.0 - 6.0
			if d >= aggro:
				return false
			if e.ai == "nova":
				if e.ai_t <= 0.0:
					e.ai = ""
					area(e, e.position, 44.0, 1.3, "frost")
					main.fx.ring(e.position, 44.0, Color("c0f0ff"), 26)
					Game.play_sfx("explode", 0.4)
				return true
			var orb := n.orthogonal() * (1.0 if e.get_instance_id() % 2 == 0 else -1.0)
			var rad := n * clampf((d - 70.0) / 30.0, -1.0, 1.0)
			e.move(((orb * 0.7 + rad).normalized() * spd + e.knock) * delta)
			if d < 42.0 and e.ai_t <= 0.0:
				e.ai = "nova"
				e.ai_t = 0.7
				main.fx.mark(e.position, 44.0, 0.7, Color(0.6, 0.85, 1.0))
				return true
			if e.ai_cd <= 0.0:
				e.ai_cd = randf_range(2.6, 3.4)
				for a in [-0.25, 0.0, 0.25]:
					main.spawn_projectile("eissplitter", e.position, n.rotated(a) * 120.0, e.cfg["dmg"] * 0.8, "enemy", "")
			return true
		"sandwurm":
			match e.ai:
				"", "under":
					e.ai = "under"
					e.burrowed = true
					e.bob = 0.0
					if int(e.anim * 12.0) % 2 == 0:
						main.fx.puff(e.position + Vector2(0, 3))
					if d < aggro:
						e.move((n * spd + e.knock * 0.0) * delta)
						_face(e, n)
						if d < 12.0 and e.ai_cd <= 0.0:
							e.ai = "emerge"
							e.ai_t = 0.65
							e.ai_p = e.position
							main.fx.mark(e.position, 26.0, 0.65, Color(0.95, 0.75, 0.4))
					else:
						e.move((Vector2.from_angle(e.anim * 0.7) * spd * 0.4) * delta)
					return true
				"emerge":
					if e.ai_t <= 0.0:
						e.ai = "surface"
						e.ai_t = 2.6
						e.burrowed = false
						area(e, e.ai_p, 26.0, 1.5)
						main.fx.burst(e.ai_p, Color("d8c080"), 20)
						main.shake(3.0)
						Game.play_sfx("roar", 0.3)
					return true
				"surface":
					_face(e, n)
					if e.ai_n == 0 and e.ai_t < 1.6:
						e.ai_n = 1
						for a in [-0.3, 0.0, 0.3]:
							main.spawn_projectile("sand", e.position, n.rotated(a) * 110.0, e.cfg["dmg"] * 0.6, "enemy", "")
					if e.ai_t <= 0.0:
						e.ai = "under"
						e.ai_n = 0
						e.ai_cd = 1.0
						main.fx.burst(e.position, Color("d8c080"), 10)
					return true
			return true
		"glutwesen":
			e.bob = sin(e.anim * 5.0) * 1.5 - 3.0
			if d >= aggro:
				return false
			var mv3 := Vector2.ZERO
			if d < 70.0:
				mv3 = -n
			elif d > 120.0:
				mv3 = n
			else:
				mv3 = n.orthogonal() * 0.5
			e.move((mv3 * spd + e.knock) * delta)
			_face(e, n)
			if e.ai_cd <= 0.0:
				e.ai_cd = randf_range(2.0, 2.6)
				main.spawn_projectile("glut", e.position, n * 115.0, e.cfg["dmg"] * 1.0, "enemy", "")
			# enraged below half life: leaves burning ground behind
			if e.hp < e.max_hp * 0.5 and e.ai_t <= 0.0:
				e.ai_t = 0.8
				main.add_hazard(e.position, 11.0, 2.4, e.cfg["dmg"] * 0.35, "fire", Color(1.0, 0.45, 0.15), 0.0)
			return true
		"krabbe":
			if e.ai == "snap":
				if e.ai_t <= 0.0:
					e.ai = "open"
					e.ai_t = 1.3
					area(e, e.position + e.ai_v * 12.0, 18.0, 1.4)
					main.fx.burst(e.position + e.ai_v * 12.0, Color("ff8060"), 8)
					Game.play_sfx("hit", 0.3)
				return true
			if e.ai == "open":
				if e.ai_t <= 0.0:
					e.ai = ""
				return true
			if d < aggro:
				var side2 := n.orthogonal() * (1.0 if int(e.anim * 0.8) % 2 == 0 else -1.0)
				e.move(((n * 0.6 + side2 * 0.8).normalized() * spd + e.knock) * delta)
				if d < 30.0 and e.ai_cd <= 0.0:
					e.ai = "snap"
					e.ai_t = 0.5
					e.ai_v = n
					e.ai_cd = randf_range(2.0, 2.8)
					main.fx.text(e.position + Vector2(0, -16), "Klack!", Color("ff9070"))
				return true
			return false
		"mumie":
			if e.ai == "rise":
				e.bob = 0.0
				if e.ai_t <= 0.0:
					e.ai = ""
				return true
			if d < 120.0 and d > 30.0 and e.ai_cd <= 0.0:
				e.ai_cd = randf_range(2.8, 3.6)
				main.spawn_projectile("binde", e.position, n * 95.0, e.cfg["dmg"] * 0.8, "enemy", "")
			return false
		"phantom":
			match e.ai:
				"fade":
					if e.ai_t <= 0.0:
						# reappear behind the target
						var pf: Vector2 = p.get("facing") if p is Player else -n
						var dest: Vector2 = p.position - pf.normalized() * 22.0
						if main.world.blocked(dest, e.radius):
							dest = p.position + n.orthogonal() * 22.0
						e.position = dest
						main.fx.ring(e.position, 14.0, Color("a080ff"), 12)
						e.ai = "strike"
						e.ai_t = 0.4
						e.ai_p = p.position
						main.fx.mark(p.position, 20.0, 0.4, Color(0.6, 0.3, 1.0))
					return true
				"strike":
					_face(e, p.position - e.position)
					if e.ai_t <= 0.0:
						e.ai = ""
						area(e, e.ai_p, 20.0, 1.5, "shadow")
						main.fx.burst(e.ai_p, Color("a070ff"), 14)
						Game.play_sfx("swing", 0.2)
					return true
			if d < aggro and d < 140.0 and e.ai_cd <= 0.0:
				e.ai = "fade"
				e.ai_t = 0.5
				e.ai_cd = randf_range(4.5, 5.5)
				main.fx.puff(e.position)
				main.fx.text(e.position + Vector2(0, -20), "…", Color("c0a0ff"))
				return true
			return false
	return false


## Damage modifiers on incoming hits; returns the factor (0 = immune right now).
static func hit_factor(e: Enemy, kb: Vector2) -> float:
	match e.kind:
		"sandwurm":
			if e.burrowed:
				return 0.0
		"phantom":
			if e.ai == "fade":
				return 0.0
		"mumie":
			if e.ai == "rise":
				return 0.0
		"knochenritter":
			# the shield faces the target: frontal hits are mostly blocked
			if e.ai != "bash" and kb.length() > 1.0 and kb.normalized().dot(-e.shield_dir) > 0.35:
				return 0.3
		"krabbe":
			if e.ai == "open":
				return 1.6
			return 0.55
	return 1.0


## Some monsters refuse to die the first time.
static func on_death(e: Enemy) -> bool:
	if e.kind == "mumie" and not e.revived:
		e.revived = true
		e.hp = e.max_hp * 0.45
		e.ai = "rise"
		e.ai_t = 1.6
		e.main.fx.text(e.position + Vector2(0, -20), "Erhebt sich erneut!", Color("e0d0a0"))
		e.main.fx.burst(e.position, Color("e0d0a0"), 14)
		return true
	return false


# ------------------------------------------------------------------ where they live
## Extra monster families per biome and progress (merged into Story.region_monsters).
static func region_extra(k: int, biome: String) -> Array:
	var n := float(k)
	match biome:
		"snow":
			return [["frostgeist", "", 2], ["harpyie", "frost", 1 + k / 30], ["barbar", "frost", 1]]
		"desert":
			return [["sandwurm", "", 2], ["glutwesen", "", 1 + k / 30], ["mumie", "", 1], ["schuetze", "sand", 1]]
		"moor":
			return [["pilzling", "", 3], ["krabbe", "", 1], ["beschwoerer", "", 1]]
		"shadow":
			return [["phantom", "", 3], ["knochenritter", "schatten", 2], ["beschwoerer", "schatten", 1]]
	var out := [["keiler", "", 2]]
	if n >= 2:
		out.append(["wegelagerer", "", 2])
	if n >= 4:
		out.append(["schuetze", "", 1])
		out.append(["pilzling", "", 1])
	if n >= 8:
		out.append(["barbar", "", 1])
		out.append(["borke", "", 1])
	if n >= 14:
		out.append(["harpyie", "", 1])
		out.append(["krabbe", "", 1])
	if n >= 24:
		out.append(["knochenritter", "", 1])
		out.append(["phantom", "", 1])
	return out


## Dungeon monster list by theme (keeps the old ones, adds the new families).
static func dungeon_extra(theme: String, level: int) -> Array:
	match theme:
		"crypt":
			return ["knochenritter", "beschwoerer"] + (["phantom"] if level >= 14 else [])
		"ice":
			return ["frostgeist", "frostgeist", "barbar:frost"]
		"sand":
			return ["mumie", "mumie", "sandwurm", "glutwesen"]
		"bog":
			return ["pilzling", "pilzling", "krabbe"]
		"cave":
			var c := ["pilzling", "knochenritter"]
			if level >= 6:
				c.append("beschwoerer")
			if level >= 10:
				c.append("glutwesen")
			if level >= 16:
				c.append("phantom")
			return c
	return []
