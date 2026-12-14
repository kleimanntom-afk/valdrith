class_name RemotePlayer
extends Entity
## A co-op partner as seen on this machine. Moves to the positions it reports.

var peer_id := 0
var pname := ""
var equip := {}
var facing := Vector2.DOWN
var swing_t := 0.0
var target := Vector2.ZERO
var hp_ratio := 1.0
var mounted := false
var sailing := false


func _ready() -> void:
	radius = 5.0
	tex = Art.sprite("hero_down")


func _process(delta: float) -> void:
	var mv := target - position
	if mv.length() > 120.0:
		position = target
	else:
		position = position.lerp(target, clampf(delta * 14.0, 0.0, 1.0))
	if absf(mv.x) > 0.5:
		flip = mv.x < 0.0


## Duel: our hits on the partner are sent to their machine.
func take_hit(dmg: float, _kb: Vector2, crit := false) -> void:
	if not main.duel_with(peer_id):
		return
	flash = 0.15
	Game.play_sfx("hit")
	main.fx.text(position + Vector2(0, -14), ("%d!" if crit else "%d") % roundi(dmg * 0.5), Color("ffe060") if crit else Color.WHITE)
	Net.send_game(peer_id, {"t": "dhit", "d": dmg * 0.5})


func apply_status(_s: String, _v: float) -> void:
	pass


## Partners take monster damage on their own machine.
func take_damage(_d: float, _dir: Vector2, _elem := "") -> void:
	pass


func _draw() -> void:
	draw_sprite()
