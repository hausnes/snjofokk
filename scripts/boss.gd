class_name Boss
extends CharacterBody2D
## Direktør Rabatt i pansra handlevogn.
##
## Kampen går i ring: flytt deg med lokket att -> opne -> angrip -> pust ut.
## Bossen tek berre skade medan lokket er ope.

signal flyer_thrown(start_position: Vector2, direction: Vector2)
signal bomb_thrown(from: Vector2, to: Vector2, flight_time: float)
signal health_changed(ratio: float)
signal defeated(points: int)
signal burst(at: Vector2)  # små eksplosjonar når han går i lufta
signal gone  # heilt ferdig

@export var max_health := 36
@export var points := 5000

## Rekkjefølgja på angrepa. Ho er fast, så spelaren kan lære seg mønsteret.
const CALM_ATTACKS: Array[StringName] = [&"_attack_fan", &"_attack_bombs", &"_attack_charge"]
const ANGRY_ATTACKS: Array[StringName] = [
	&"_attack_bombs", &"_attack_charge", &"_attack_fan", &"_attack_bombs", &"_attack_fan", &"_attack_charge",
]
const HOME_Y := 66.0  # avstand frå toppen av skjermen
const SIDE_MARGIN := 34.0
const SMASH_DISTANCE := 34.0

var arena: Rect2  # skjermen i verdskoordinatar, sett av main.gd
var target: Player

var _health := 0
var _open := false
var _shaking := false
var _defeated := false
var _tween: Tween

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	_health = max_health
	_fight()


func _physics_process(_delta: float) -> void:
	_sprite.offset.x = randi_range(-1, 1) if _shaking else 0
	# Vedstablar i vegen for stormløpet blir knuste.
	for obstacle: Node2D in get_tree().get_nodes_in_group("breakable"):
		if obstacle.global_position.distance_to(global_position) < SMASH_DISTANCE:
			obstacle.queue_free()


## Heile kampen som éi oppskrift. «await» fungerer som i JS.
func _fight() -> void:
	await _move_to(Vector2(arena.get_center().x, arena.position.y + HOME_Y), 1.6)
	health_changed.emit(1.0)
	await _wait(0.5)

	var turn := 0
	var was_angry := false
	while true:
		if _is_angry() and not was_angry:
			was_angry = true
			turn = 0
			await _get_angry()
		var attacks := ANGRY_ATTACKS if was_angry else CALM_ATTACKS

		await _move_to(Vector2(_random_x(), arena.position.y + HOME_Y), 0.6 if was_angry else 0.9)
		_set_open(true)
		await _wait(0.3)
		await call(attacks[turn % attacks.size()])
		await _wait(0.6)  # pustar ut, god sjanse til å treffe
		_set_open(false)
		turn += 1


func _get_angry() -> void:
	_shaking = true
	Sound.play("warning")
	_sprite.self_modulate = Color(1.0, 0.72, 0.68)  # blir raud av sinne
	await _wait(0.8)
	_shaking = false


# --- Angrepa ---

## Bølgjer av lappar i vifte. Annakvar bølgje er forskyvd, så opningane flyttar seg.
func _attack_fan() -> void:
	var count := 11 if _is_angry() else 9
	var spread := deg_to_rad(130.0)
	var gap := spread / (count - 1)
	for wave in (4 if _is_angry() else 3):
		var shift := gap / 2.0 if wave % 2 == 1 else 0.0
		for i in count:
			var angle := -spread / 2.0 + gap * i + shift
			flyer_thrown.emit(global_position + Vector2(0, 12), Vector2.DOWN.rotated(angle))
		await _wait(0.45)


## Kjempesnøballar. Dei siktar dit nissen er på veg, ikkje der han er.
func _attack_bombs() -> void:
	for i in (3 if _is_angry() else 2):
		var aim := target.global_position + target.velocity * 0.35
		aim = aim.clamp(arena.position + Vector2(16, 80), arena.end - Vector2(16, 16))
		bomb_thrown.emit(global_position + Vector2(0, -16), aim, 0.85 if _is_angry() else 1.05)
		await _wait(0.4 if _is_angry() else 0.6)


## Still seg over nissen, rist som åtvaring, og køyr rett ned.
func _attack_charge() -> void:
	var x := clampf(target.global_position.x, arena.position.x + SIDE_MARGIN, arena.end.x - SIDE_MARGIN)
	await _move_to(Vector2(x, position.y), 0.35)
	_shaking = true
	Sound.play("warning")
	await _wait(0.3 if _is_angry() else 0.45)
	_shaking = false
	await _move_to(Vector2(x, arena.end.y - 30.0), 0.5, Tween.EASE_IN)
	await _wait(0.25)
	await _move_to(Vector2(x, arena.position.y + HOME_Y), 0.9)


# --- Skade ---

## Kalla av projectile.gd når ein snøball treffer.
func take_hit(damage := 1) -> void:
	if _defeated:
		return
	if not _open:
		Sound.play("clink")  # snøballen prellar av lokket
		return
	Sound.play("boss_hit")
	_health = maxi(_health - damage, 0)
	health_changed.emit(float(_health) / max_health)
	_flash()
	if _health <= 0:
		_die()


func _flash() -> void:
	# Verdiar over 1 gjer biletet lysare enn originalen.
	modulate = Color(1.8, 1.8, 1.8)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.1)


func _die() -> void:
	_defeated = true
	$CollisionShape2D.set_deferred("disabled", true)
	defeated.emit(points)
	_shaking = true
	# Den nye tweenen stoppar den gamle, og dermed òg _fight().
	var tween := _new_tween()
	for i in 7:
		tween.tween_callback(func() -> void:
			burst.emit(global_position + Vector2(randf_range(-26, 26), randf_range(-20, 20))))
		tween.tween_interval(0.25)
	tween.tween_callback(hide)
	tween.tween_interval(0.8)
	tween.tween_callback(func() -> void:
		gone.emit()
		queue_free())


# --- Hjelparar ---

func _is_angry() -> bool:
	return _health * 2 <= max_health


func _set_open(value: bool) -> void:
	_open = value
	_sprite.frame = 1 if value else 0


func _random_x() -> float:
	return randf_range(arena.position.x + SIDE_MARGIN, arena.end.x - SIDE_MARGIN)


## Éin tween om gongen. Han høyrer til bossen, så han stoppar i pause og når
## bossen blir sletta.
func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	return _tween


func _wait(seconds: float) -> void:
	var tween := _new_tween()
	tween.tween_interval(seconds)
	await tween.finished


func _move_to(point: Vector2, seconds: float, easing := Tween.EASE_IN_OUT) -> void:
	var tween := _new_tween()
	tween.tween_property(self, "position", point, seconds).set_trans(Tween.TRANS_QUAD).set_ease(easing)
	await tween.finished
