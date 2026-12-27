class_name Boss
extends CharacterBody2D
## Det alle bossar har felles: gangen i kampen, helse og hjelpefunksjonar.
##
## Kampen går i ring: flytt deg -> opne -> angrip -> pust ut -> lukk.
## Bossen tek berre skade medan han er open. Kvar boss arvar herifrå og fyller
## inn dei tomme funksjonane, på same måte som fiendane gjer med Enemy.

signal flyer_thrown(start_position: Vector2, direction: Vector2)
signal bomb_thrown(from: Vector2, to: Vector2, flight_time: float)
signal gift_dropped(start_position: Vector2)
signal minion_released(symbol: String, at: Vector2)
signal health_changed(ratio: float)
signal defeated(points: int)
signal burst(at: Vector2)  # små eksplosjonar når han går i lufta
signal announced(text: String)  # kort melding på skjermen
signal gone  # heilt ferdig

@export var display_name := ""
@export var max_health := 36
@export var points := 5000
@export var burst_area := Vector2(26, 20)  # kor vidt eksplosjonane spreier seg

const HURT_TIME := 0.18
const SMOKE_RATIO := 0.35  # han byrjar å ryke under denne delen av helsa
const HOME_Y := 66.0  # avstand frå toppen av skjermen

var arena: Rect2  # skjermen i verdskoordinatar, sett av main.gd
var target: Player

var _health := 0
var _open := false
var _shaking := false
var _defeated := false
var _hurt_left := 0.0  # så lenge skal han vise at han vart treft
var _tween: Tween


func _ready() -> void:
	_health = max_health
	_fight()


# --- Kvar boss fyller inn desse ---

func _attacks(_angry: bool) -> Array[StringName]:
	return []


func _reposition(_angry: bool) -> void:
	pass


func _show_open(_value: bool) -> void:
	pass


func _on_angry() -> void:
	pass


## Vel bilete ut frå tilstanden. Kalla i kvart steg.
func _update_look() -> void:
	pass


func _physics_process(delta: float) -> void:
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	_update_look()


## Sann rett etter eit treff, og heile vegen når han går i lufta.
func _is_hurting() -> bool:
	return _hurt_left > 0.0 or _defeated


func _health_ratio() -> float:
	return float(_health) / max_health


# --- Gangen i kampen ---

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
			_on_angry()
			_shaking = true
			Sound.play("warning")
			await _wait(0.8)
			_shaking = false

		await _reposition(was_angry)
		_set_open(true)
		await _wait(0.3)
		var attacks := _attacks(was_angry)
		await call(attacks[turn % attacks.size()])
		await _wait(0.6)  # pustar ut, god sjanse til å treffe
		_set_open(false)
		turn += 1


# --- Skade ---

## Kalla av projectile.gd når ein snøball treffer.
func take_hit(damage := 1) -> void:
	if _defeated:
		return
	if not _open:
		Sound.play("clink")  # snøballen prellar av
		return
	Sound.play("boss_hit")
	_health = maxi(_health - damage, 0)
	_hurt_left = HURT_TIME
	health_changed.emit(_health_ratio())
	if _health_ratio() <= SMOKE_RATIO:
		_start_smoke()
	# Verdiar over 1 gjer biletet lysare enn originalen.
	modulate = Color(1.8, 1.8, 1.8)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.1)
	if _health <= 0:
		_die()


func _die() -> void:
	_defeated = true
	$CollisionShape2D.set_deferred("disabled", true)
	defeated.emit(points)
	_shaking = true
	# Den nye tweenen stoppar den gamle, og dermed òg _fight().
	var tween := _new_tween()
	for i in 7:
		tween.tween_callback(func() -> void:
			var offset := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * burst_area
			burst.emit(global_position + offset))
		tween.tween_interval(0.25)
	tween.tween_callback(hide)
	tween.tween_interval(0.8)
	tween.tween_callback(func() -> void:
		gone.emit()
		queue_free())


func _start_smoke() -> void:
	for child in get_children():
		if child.is_in_group("smoke"):
			child.emitting = true


# --- Hjelparar ---

func _is_angry() -> bool:
	return _health * 2 <= max_health


func _set_open(value: bool) -> void:
	_open = value
	_show_open(value)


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
