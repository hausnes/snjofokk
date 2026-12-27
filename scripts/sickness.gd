class_name Sickness
extends Boss
## Omgangssjuka på porselenstoalett. Boss på brett 3.
##
## Ho kjem i tre omgangar. Kvar tredel av helsa opnar ein ny, med nye angrep.

const STREAM_SCENE := preload("res://scenes/stream.tscn")
const MOUTH := Vector2(0, 6)
const BOWL := Vector2(0, 22)
const SIDE_MARGIN := 40.0
const MAX_ROLLS := 3
const SMASH_DISTANCE := 36.0
const NAMES: Array[String] = ["BOSS_3_ROUND_1", "BOSS_3_ROUND_2", "BOSS_3_ROUND_3"]
const ATTACKS := [
	[&"_attack_spew", &"_attack_puddles"],
	[&"_attack_drive", &"_attack_rolls", &"_attack_spew"],
	[&"_attack_both_ends", &"_attack_puddles", &"_attack_drive", &"_attack_both_ends", &"_attack_rolls"],
]
## Strålen dekkjer vinklane frå WIDE på den eine sida til PAST på den andre.
## Resten av skjermen er alltid trygg.
const WIDE := deg_to_rad(62.0)
const PAST := deg_to_rad(14.0)
const PULL := 24.0  # så hardt toalettet syg

var _round := 0  # 1 til 3 når kampen er i gang
var _flushing := false
var _warned_side := 0.0  # sida strålen kjem til å dekkje, 0 er ingen
var _stream: Stream

@onready var _sprite: Sprite2D = $Sprite2D


func _physics_process(delta: float) -> void:
	super(delta)
	_sprite.offset.x = randi_range(-1, 1) if _shaking else 0
	if _flushing:
		target.belt_push = target.global_position.direction_to(global_position) * PULL
	for obstacle: Node2D in get_tree().get_nodes_in_group("breakable"):
		if obstacle.global_position.distance_to(global_position) < SMASH_DISTANCE:
			obstacle.queue_free()


## Ho har omgangar i staden for eitt sinne ved halv helse.
func _is_angry() -> bool:
	return false


func _attacks(_angry: bool) -> Array[StringName]:
	var attacks: Array[StringName] = []
	attacks.assign(ATTACKS[_round - 1])
	return attacks


func _reposition(_angry: bool) -> void:
	var due := clampi(1 + int((1.0 - _health_ratio()) * 3.0), 1, 3)
	if due > _round:
		_round = due
		announced.emit(tr("BOSS_3_ROUND") % _round + "\n" + tr(NAMES[_round - 1]))
		Sound.play("flush")
		_shaking = true
		await _wait(1.3)
		_shaking = false
	var x := randf_range(arena.position.x + SIDE_MARGIN, arena.end.x - SIDE_MARGIN)
	await _move_to(Vector2(x, arena.position.y + HOME_Y), 0.8)


func _show_open(value: bool) -> void:
	if value:
		Sound.play("burp")


## Kolonnen er andletet, og rada er omgangen.
func _update_look() -> void:
	_sprite.frame_coords = Vector2i(2 if _is_hurting() else 1 if _open else 0, maxi(_round - 1, 0))


func _die() -> void:
	_flushing = false
	_warn(0.0)
	if is_instance_valid(_stream):
		_stream.queue_free()
	super()


# --- Angrepa ---

## Klattar i vifte. Annakvar bølgje er forskyvd, så opningane flyttar seg.
func _attack_spew() -> void:
	var count := 7 + _round
	var gap := deg_to_rad(124.0) / (count - 1)
	for wave in 3:
		var shift := gap / 2.0 if wave % 2 == 1 else 0.0
		for i in count:
			var angle := gap * (i - (count - 1) / 2.0) + shift
			flyer_thrown.emit(global_position + MOUTH, Vector2.DOWN.rotated(angle))
		await _wait(0.55)


## Gørr i boge. Kvar klatt legg att ein sleip dam.
func _attack_puddles() -> void:
	for i in 3:
		var aim := target.global_position + target.velocity * 0.35
		aim = aim.clamp(arena.position + Vector2(20, 110), arena.end - Vector2(20, 16))
		bomb_thrown.emit(global_position + MOUTH, aim, 1.0)
		await _wait(0.55)


## Køyrer ein runde langs kanten. Midten av golvet er trygg.
func _attack_drive() -> void:
	var left := arena.position.x + SIDE_MARGIN - 8.0
	var right := arena.end.x - SIDE_MARGIN + 8.0
	var top := arena.position.y + HOME_Y
	var bottom := arena.end.y - 34.0
	# Ho tek alltid den sida av skjermen nissen ikkje er på, fyrst.
	var first := right if target.global_position.x < arena.get_center().x else left
	var last := left if first == right else right
	await _move_to(Vector2(first, top), 0.45)
	_shaking = true
	Sound.play("warning")
	await _wait(0.55)
	_shaking = false
	await _move_to(Vector2(first, bottom), 0.65, Tween.EASE_IN)
	await _move_to(Vector2(last, bottom), 0.8)
	await _move_to(Vector2(last, top), 0.8)


## Dorullar frå båe sider, men aldri fleire enn MAX_ROLLS på ein gong.
func _attack_rolls() -> void:
	for x in [arena.position.x + 12.0, arena.end.x - 12.0]:
		if get_tree().get_node_count_in_group("tape_rolls") < MAX_ROLLS:
			minion_released.emit("O", Vector2(x, arena.position.y + 100.0))
		await _wait(0.7)
	await _wait(0.8)


## Ein brei stråle sveiper over det eine sida av golvet, så den andre, medan
## toalettet syg nissen til seg.
func _attack_both_ends() -> void:
	await _move_to(Vector2(arena.get_center().x, arena.position.y + HOME_Y), 0.4)
	# Byrj på den sida nissen står, så han må flytte seg.
	var side := -1.0 if target.global_position.x < global_position.x else 1.0
	for sweep in 2:
		_warn(side)
		Sound.play("warning")
		await _wait(1.0)
		_warn(0.0)
		Sound.play("flush")
		_flushing = true
		_stream = STREAM_SCENE.instantiate()
		_stream.position = MOUTH
		_stream.rotation = _stream_angle(side * WIDE)
		add_child(_stream)
		var tween := _new_tween()
		tween.tween_property(_stream, "rotation", _stream_angle(-side * PAST), 1.5)
		await tween.finished
		_stream.queue_free()
		_flushing = false
		# Den andre enden: ein klatt opp av skåla, mot der nissen står no.
		bomb_thrown.emit(global_position + BOWL, target.global_position, 1.1)
		side = -side
		await _wait(0.35)


## Gjer om frå «grader til høgre for rett ned» til rotasjonen til strålen,
## som peikar mot høgre når rotation er 0.
func _stream_angle(from_down: float) -> float:
	return PI / 2.0 - from_down


func _warn(side: float) -> void:
	_warned_side = side
	queue_redraw()


## Raud vifte over området strålen kjem til å dekkje.
func _draw() -> void:
	if _warned_side == 0.0:
		return
	var points := PackedVector2Array([MOUTH])
	for i in 9:
		var angle := lerpf(_warned_side * WIDE, -_warned_side * PAST, i / 8.0)
		points.append(MOUTH + Vector2.from_angle(_stream_angle(angle)) * Stream.LENGTH)
	draw_colored_polygon(points, Color(0.9, 0.2, 0.25, 0.3))
