class_name Companion
extends Enemy
## A tamed animal that follows the hero and fights for them (skill Tierkunde).

const TAME := {"wolf": 0.0, "toad": 5.0, "bat": 10.0, "spider": 20.0, "scorpion": 35.0, "bear": 50.0}
const NAMES := {
	"wolf": ["Asch", "Fenno", "Grauzahn", "Silva", "Rauhreif"],
	"toad": ["Quabbel", "Moosmaul", "Pfütz", "Warzenkönig"],
	"bat": ["Flatter", "Nachtauge", "Zwielicht", "Pip"],
	"spider": ["Webra", "Achtbein", "Seidfaden", "Nyx"],
	"scorpion": ["Stachel", "Sandläufer", "Kral", "Dorn"],
	"bear": ["Brummbart", "Honigtatz", "Eichenpelz", "Bruno"],
}

var pet_name := ""
var bite_cd := 0.0
var foe: Node2D = null


static func can_tame(e: Node) -> bool:
	return e is Enemy and not (e is Companion) and TAME.has(e.kind) and not (e.variant in ["riss", "schatten", "kult"]) and not e.has_meta("bounty") and not e.mirror


static func difficulty(e: Enemy) -> float:
	return float(TAME[e.kind]) + (20.0 if e.elite else 0.0) + e.level * 0.4


static func chance(e: Enemy) -> float:
	return clampf(0.4 + (Game.skills["tierkunde"] - difficulty(e)) / 60.0, 0.05, 0.92)


## Level of the pet: grows with Tierkunde, never below the level it was tamed at.
static func pet_level() -> int:
	var pd: Dictionary = Game.flags.get("pet", {})
	return maxi(int(pd.get("level", 1)), 2 + int(Game.skills["tierkunde"] * 0.6))


func setup_pet(pd: Dictionary) -> void:
	var lvl := pet_level()
	setup(str(pd["kind"]), lvl, "")
	remove_from_group("enemies")
	add_to_group("allies")
	pet_name = str(pd.get("name", "Begleiter"))
	display_name = pet_name
	max_hp = cfg["hp"] * 1.6 * (1.0 + Game.skills["tierkunde"] / 200.0)
	hp = max_hp
	cfg["dmg"] = cfg["dmg"] * 1.25 * (1.0 + Game.skills["tierkunde"] / 150.0) * (1.3 if Mastery.on("tierkunde") else 1.0) * (1.0 + Talents.bonus("pet"))
	cfg["speed"] = maxf(cfg["speed"], 70.0)
	tint = Color(0.9, 1.0, 0.9)


func _process(delta: float) -> void:
	tick_common(delta)
	anim += delta
	bite_cd -= delta
	var pl: Node2D = main.player
	if pl == null:
		return
	if position.distance_to(pl.position) > 360.0:
		position = pl.position + Vector2(-14, 10)
	if foe == null or not is_instance_valid(foe) or foe.is_queued_for_deletion() or foe.position.distance_to(pl.position) > 170.0:
		foe = null
		var bd := 130.0
		for e in main.get_enemies():
			var dd: float = e.position.distance_to(pl.position)
			if dd < bd:
				bd = dd
				foe = e
	var goal := pl.position + Vector2(-16, 10)
	var speed: float = cfg["speed"] * 1.15
	if pl is Player and pl.mounted:
		speed *= 1.8
	if foe != null:
		goal = foe.position
	var to_g := goal - position
	var d := to_g.length()
	dir = Vector2.ZERO
	if foe != null and d < radius + float(foe.get("radius")) + 4.0:
		if bite_cd <= 0.0:
			bite_cd = 0.9
			foe.take_hit(float(cfg["dmg"]), to_g.normalized() * 60.0, false)
			if randf() < 0.25:
				Game.use_skill("tierkunde")
	elif d > (6.0 if foe != null else 14.0):
		dir = to_g.normalized()
		if foe == null and d > 60.0:
			speed *= 1.6
	if dir.x != 0.0:
		flip = dir.x < 0.0
	bob = -absf(sin(anim * 9.0)) * 1.2 if dir != Vector2.ZERO else 0.0
	move((dir * speed + knock) * delta)
	queue_redraw()


## Monsters hurt the pet; it never takes hits from the hero.
func take_hit(dmg: float, kb: Vector2, _crit := false) -> void:
	pass


func hurt_pet(dmg: float, kb: Vector2) -> void:
	if hp <= 0.0 or is_queued_for_deletion():
		return
	hp -= dmg * 0.8
	flash = 0.15
	knock = kb * 80.0
	main.fx.text(position + Vector2(0, -14), "%d" % roundi(dmg), Color("ff9090"))
	if hp <= 0.0:
		die()


func die() -> void:
	main.fx.burst(position, Color("a0ffa0"), 10)
	Game.toast.emit("%s ist erschöpft und zieht sich zurück. (kommt in 45 s wieder)" % pet_name, Color("ffc080"))
	main.pet_rest = 45.0
	main.pet = null
	queue_free()
