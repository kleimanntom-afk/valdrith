class_name Player
extends Entity

var facing := Vector2.DOWN
var speed := 78.0
var attack_cd := 0.0
var swing_t := 0.0
var invuln := 0.0
var walk_t := 0.0
var tex_down: Texture2D
var tex_up: Texture2D
var tex_side: Texture2D


func _ready() -> void:
	radius = 5.0
	tex_down = Art.sprite("hero_down")
	tex_up = Art.sprite("hero_up")
	tex_side = Art.sprite("hero_side")
	tex = tex_down


var _look_key := ""

const ARMOR_COLORS := {"lederwams": Color("8a5a2a"), "nietenleder": Color("6a4a2a"), "kettenhemd": Color("8a94a4"), "schuppenpanzer": Color("7a8a7a"), "plattenruestung": Color("d0d8e4"), "robe": Color("4a2a6a"), "schattenplatte": Color("3a2a4a")}
const HELM_COLORS := {"lederkappe": Color("6a4020"), "eisenhelm": Color("a0a8b8"), "visierhelm": Color("c0c8d8"), "kapuze": Color("3a3a4a"), "knochenkrone": Color("e8e0c8")}


func _update_look() -> void:
	var key := str(Game.equip.get("ruestung", "")) + "|" + str(Game.equip.get("helm", ""))
	if key == _look_key:
		return
	_look_key = key
	var ov := {}
	var arm: String = Items.base_of(str(Game.equip.get("ruestung", "")))
	if ARMOR_COLORS.has(arm):
		ov["u"] = ARMOR_COLORS[arm]
	var helm: String = Items.base_of(str(Game.equip.get("helm", "")))
	if HELM_COLORS.has(helm):
		ov["h"] = HELM_COLORS[helm]
	tex_down = Art.sprite("hero_down", ov)
	tex_up = Art.sprite("hero_up", ov)
	tex_side = Art.sprite("hero_side", ov)


func _process(delta: float) -> void:
	tick_common(delta)
	_update_look()
	attack_cd = maxf(0.0, attack_cd - delta)
	swing_t = maxf(0.0, swing_t - delta)
	invuln = maxf(0.0, invuln - delta)
	var inp: Vector2 = main.get_move_input()
	if inp.length() > 0.15:
		if swing_t <= 0.0:
			facing = inp.normalized()
		var prev := sin(walk_t)
		walk_t += delta * 10.0
		bob = -absf(sin(walk_t)) * 1.5
		if signf(prev) != signf(sin(walk_t)):
			main.fx.puff(position + Vector2(0, 4))
	else:
		bob = 0.0
	move((inp * Game.move_speed() * (0.55 if swing_t > 0.0 else 1.0) + knock) * delta)
	# sprite orientation
	if absf(facing.x) > absf(facing.y):
		tex = tex_side
		flip = facing.x < 0.0
	else:
		tex = tex_up if facing.y < 0.0 else tex_down
		flip = false
	# regeneration
	Game.mana = minf(Game.max_mana(), Game.mana + (0.9 + Game.skills["magie"] * 0.02 + Game.gear_stat("regen")) * delta)
	Game.hp = minf(Game.max_hp(), Game.hp + 0.25 * delta)
	queue_redraw()


func attack() -> void:
	if attack_cd > 0.0:
		return
	attack_cd = 0.32
	swing_t = 0.18
	Game.play_sfx("swing")
	var center := position + facing * 11.0
	var hit_any := false
	for e in main.get_enemies():
		if e.position.distance_to(center) < 13.0 + e.radius:
			var dmg := Game.sword_damage()
			var crit: bool = randf() < Game.crit_chance()
			if crit:
				dmg *= 1.8
			e.take_hit(dmg, facing * 140.0, crit)
			hit_any = true
	if hit_any:
		var wid: String = Game.equip.get("waffe", "")
		if wid != "" and randf() < Items.proc_chance(wid):
			main.cast_spell(str(Items.def(wid)["proc"]), position, facing, Game.spell_damage() * 0.75, true)
		Game.use_skill("schwert")
		main.shake(1.5)
		main.hitstop(0.045)
	else:
		main.hit_tile(center)


func shoot() -> void:
	if attack_cd > 0.0:
		return
	var ammo := Game.current_arrow()
	if int(Game.inv.get(ammo, 0)) <= 0:
		Game.toast.emit("Keine Pfeile! Schnitze welche an der Werkbank.", Color("ff9070"))
		attack_cd = 0.4
		return
	Game.inv[ammo] = int(Game.inv[ammo]) - 1
	attack_cd = 0.42
	Game.play_sfx("arrow")
	var ad: Array = Game.ARROWS[ammo]
	var kind := "arrow" if ad[1] == "" else "arrow_" + str(ad[1])
	var pr: Projectile = main.spawn_projectile(kind, position + facing * 6.0, facing * (190.0 + Game.skills["bogen"] * 1.5),
			Game.bow_damage() * float(ad[2]), "player", "bogen")
	var bid: String = Game.equip.get("bogen", "")
	if bid != "" and Items.def(bid).has("proc"):
		pr.proc = str(Items.def(bid)["proc"])
		pr.proc_chance = Items.proc_chance(bid)


func cast() -> void:
	if attack_cd > 0.0:
		return
	if not Game.flags.get("feuerball", false):
		Game.toast.emit("Du kennst noch keinen Zauber. Sprich mit Ysara.", Color("c0a0ff"))
		attack_cd = 0.4
		return
	var sp := Game.current_spell()
	var cost := Game.spell_cost_of(sp)
	if Game.mana < cost:
		Game.toast.emit("Nicht genug Mana.", Color("8090ff"))
		attack_cd = 0.4
		return
	Game.mana -= cost
	attack_cd = 0.55 if sp != "feuersturm" else 0.9
	Game.use_skill("magie")
	main.cast_spell(sp, position, facing, Game.spell_damage(), false)


func drink() -> void:
	if Game.inv["trank"] <= 0:
		Game.toast.emit("Keine Heiltränke.", Color("ff9070"))
		return
	if Game.hp >= Game.max_hp() - 0.5:
		Game.toast.emit("Du bist unverletzt.", Color("d0d0d0"))
		return
	Game.inv["trank"] -= 1
	var heal := Game.potion_heal()
	Game.hp = minf(Game.max_hp(), Game.hp + heal)
	Game.use_skill("heilkunde")
	Game.play_sfx("pickup")
	main.fx.text(position + Vector2(0, -16), "+%d" % roundi(heal), Color("60ff80"))
	main.fx.burst(position, Color("60ff80"), 10)


func take_damage(d: float, dir: Vector2) -> void:
	if invuln > 0.0 or Game.hp <= 0.0:
		return
	var dmg := Game.damage_taken(d)
	if Game.equip.has("schild"):
		Game.use_skill("parieren")
		if randf() < Game.block_chance():
			dmg *= 0.2
			main.fx.text(position + Vector2(0, -24), "Pariert!", Color("a0d0ff"))
			Game.play_sfx("hit", 0.3)
	Game.hp -= dmg
	invuln = 0.9
	flash = 0.2
	knock = dir.normalized() * 160.0
	Game.play_sfx("hurt")
	Game.use_skill("zaehigkeit")
	main.fx.text(position + Vector2(0, -16), "-%d" % roundi(dmg), Color("ff6060"))
	main.shake(3.0)
	if Game.hp <= 0.0:
		main.player_died()


func _draw() -> void:
	var col := Color.WHITE
	if invuln > 0.0 and int(invuln * 20.0) % 2 == 0:
		col = Color(1, 1, 1, 0.4)
	var behind := facing.y < -0.5
	if behind and swing_t > 0.0:
		_draw_sword()
	if swing_t > 0.0:
		draw_set_transform(facing * 2.0, 0.0, Vector2.ONE)
	draw_sprite(col)
	if not behind and swing_t > 0.0:
		_draw_sword()


func _draw_sword() -> void:
	var p := 1.0 - swing_t / 0.18
	var ang := facing.angle() + lerpf(-1.3, 1.3, p)
	var dir := Vector2.from_angle(ang)
	var o := Vector2(0, -4) + dir * 3.0
	draw_line(o, o + dir * 15.0, Color("1a1424"), 3.0)
	draw_line(o, o + dir * 14.0, Color("e0e8f0"), 1.5)
	draw_line(o - dir.orthogonal() * 3.0, o + dir.orthogonal() * 3.0, Color("e8c040"), 2.0)
	# swoosh
	for i in 4:
		var a2 := ang - 0.25 * (i + 1)
		var d2 := Vector2.from_angle(a2)
		draw_line(o + d2 * 8.0, o + d2 * 15.0, Color(1, 1, 1, 0.25 - i * 0.05), 2.0)
