class_name Player
extends CharacterBody2D
## Nissen: rørsle, animasjon og kast.
##
## Eit skript i Godot *er* noden det heng på. «extends CharacterBody2D» er som
## «class Player extends CharacterBody2D» i JS, så velocity, position og
## move_and_slide() er arva.

## Nissen lagar ikkje snøballen sjølv, han seier berre frå (som emit i ein
## EventEmitter i JS). main.gd lyttar og lagar snøballen.
signal snowball_thrown(start_position: Vector2, direction: Vector2)
## Kjempesnøball: frå, til og flygetid.
signal giant_thrown(from: Vector2, to: Vector2, flight_time: float)
signal giants_changed(count: int)
## Nissen er treft, eller klemd mellom ei hindring og skjermkanten.
signal died

## @export gjer variabelen redigerbar i Inspector-panelet i Godot.
@export var speed := 90.0  # pikslar per sekund
@export var throw_cooldown := 0.22  # sekund mellom kast
## Knappar må trykkjast innan så mange sekund for å telje som ein kombinasjon.
@export var combo_window := 0.08

const MARGIN := Vector2(8, 10)  # halve storleiken på figuren
const SLIPPERY_GRIP := 150.0  # så fort farten kan endre seg i ein sleip dam
const MAX_LEVEL := 2  # så mange sokkar og vottar har effekt
const SPEED_PER_LEVEL := 18.0
const COOLDOWN_PER_LEVEL := 0.045
const MAX_GIANTS := 3
const GIANT_RANGE := 110.0
const GIANT_FLIGHT := 0.55
const CRUSH_DEPTH := 6.0  # så langt under kanten før nissen er klemd
const THROW_ACTIONS: Array[StringName] = [&"throw_left", &"throw_center", &"throw_right"]

## main.gd set desse to før kvart steg.
var screen_rect := Rect2(0, 0, 224, 256)  # delen av verda som er synleg
var scroll_step := 0  # pikslar kameraet nett flytta seg oppover

var sock_level := 0
var mitten_level := 0
var giants := 0:
	set(value):
		giants = clampi(value, 0, MAX_GIANTS)
		giants_changed.emit(giants)
## Sparken tek støyten for eitt treff.
var has_kicksled := false:
	set(value):
		has_kicksled = value
		$Kicksled.visible = value

var invincible := false  # sann når bossen er slått
var belt_push := Vector2.ZERO  # sett av samlebandet nissen står på
var slippery := false  # sett av dammen nissen står i
var _glide := Vector2.ZERO  # farten nissen gav seg sjølv sist
var _invulnerable_left := 0.0
var _cooldown_left := 0.0
var _celebrating := false
var _held: Array[StringName] = []   # kastknappar nede, eldste fyrst
var _combo: Array[StringName] = []  # dei av knappane som styrer kastet no
var _combo_age := 0.0  # sekund sidan den fyrste knappen i _combo

## @onready ventar til barnenodane finst. $Figure er kortform for
## get_node("Figure"), litt som querySelector i DOM-en.
@onready var _figure: NisseFigure = $Figure
@onready var _hurtbox: Area2D = $Hurtbox


## Godot kallar denne 60 gonger i sekundet. delta er tida sidan sist, i sekund.
func _physics_process(delta: float) -> void:
	if _celebrating:
		return
	_move(delta)
	_figure.walk(not velocity.is_zero_approx() or scroll_step != 0)
	_handle_throw(delta)
	_handle_giant()
	_check_damage(delta)


func _move(delta: float) -> void:
	# get_vector slår saman fire handlingar til éin retning. Lengda er aldri
	# over 1, så det går ikkje fortare på skrå.
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# Nissen følgjer kameraet, så han står i ro på skjermen utan tastetrykk.
	var wanted := direction * (speed + sock_level * SPEED_PER_LEVEL)
	# I ein sleip dam heng den gamle farten i. Elles lystrar nissen med ein gong.
	_glide = _glide.move_toward(wanted, SLIPPERY_GRIP * delta) if slippery else wanted
	slippery = false
	var step := _glide * delta + Vector2.UP * scroll_step
	step += belt_push * delta
	belt_push = Vector2.ZERO  # bandet set han på nytt så lenge nissen står der
	# Avgrens målet til skjermen FØR flyttinga. Å flytte han etterpå kunne ha
	# dytta han inn i eit tre.
	var target := (position + step).clamp(screen_rect.position + MARGIN, screen_rect.end - MARGIN)
	velocity = (target - position) / delta
	move_and_slide()  # flyttar noden, brukar delta sjølv og stoppar ved hindringar


func _check_damage(delta: float) -> void:
	if invincible:
		_figure.visible = true
		return

	# Står noko i vegen når skjermen skrollar, blir nissen hengande att under kanten.
	if position.y > screen_rect.end.y - MARGIN.y + CRUSH_DEPTH:
		died.emit()
		return

	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)
	# Blink medan nissen er usårbar.
	_figure.visible = int(_invulnerable_left * 12.0) % 2 == 0
	if _invulnerable_left > 0.0:
		return
	if not _hurtbox.has_overlapping_bodies() and not _hurtbox.has_overlapping_areas():
		return
	if has_kicksled:
		has_kicksled = false
		_invulnerable_left = 1.5
		_figure.act("hurt")
		Sound.play("clink")
		Device.rumble("shield")
	else:
		died.emit()


## Mist eitt hakk av kvar oppgradering når du mistar eit liv.
func lose_upgrades() -> void:
	sock_level = maxi(sock_level - 1, 0)
	mitten_level = maxi(mitten_level - 1, 0)
	has_kicksled = false


## Set nissen inn att på ein ny stad, usårbar ei lita stund.
func respawn(new_position: Vector2, invulnerable_time := 2.0) -> void:
	position = new_position
	_invulnerable_left = invulnerable_time
	_figure.act("hurt")


## Hopp av glede når nissen plukkar opp noko.
func cheer() -> void:
	_figure.act("cheer")


## Siste livet er brukt. Animasjonen går sjølv om spelet er i pause.
func collapse() -> void:
	_figure.collapse()


## Gå fram på golvet og dans halling. await player.celebrate(...) ventar til
## nissen har dansa ein heil runde.
func celebrate(stage: Vector2) -> void:
	_celebrating = true
	$Kicksled.hide()  # berre biletet; nissen har framleis sparken på neste brett
	_figure.visible = true
	_figure.walk(true)
	var tween := create_tween()
	tween.tween_property(self, "position", stage, maxf(position.distance_to(stage) / speed, 0.05))
	tween.tween_callback(_figure.dance)
	tween.tween_interval(_figure.dance_length())
	await tween.finished


func _handle_throw(delta: float) -> void:
	_update_combo(delta)  # må følgje med på knappane òg medan me ventar
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if _cooldown_left > 0.0:
		return

	var directions := get_throw_directions(
		_combo.has(&"throw_left"),
		_combo.has(&"throw_center"),
		_combo.has(&"throw_right")
	)
	if directions.is_empty():
		return

	for direction in directions:
		snowball_thrown.emit(global_position + direction * 10.0, direction)
	_figure.throw(directions)
	_cooldown_left = throw_cooldown - mitten_level * COOLDOWN_PER_LEVEL


func _handle_giant() -> void:
	if giants == 0 or not Input.is_action_just_pressed("throw_giant"):
		return
	giants -= 1
	var aim := global_position + Vector2.UP * GIANT_RANGE
	aim.y = maxf(aim.y, screen_rect.position.y + 30.0)  # land alltid på skjermen
	_figure.act("throw_giant")
	Device.rumble("throw_giant")
	giant_thrown.emit(global_position, aim, GIANT_FLIGHT)


## Finn ut kva knappar som styrer kastet. Held du X og trykkjer Z litt seinare,
## byter du til Z. Berre knappar trykte omtrent samtidig blir ein kombinasjon.
func _update_combo(delta: float) -> void:
	_combo_age += delta
	for action in THROW_ACTIONS:
		var is_down := Input.is_action_pressed(action)
		if is_down and not _held.has(action):
			_held.append(action)
			if _combo.is_empty() or _combo_age > combo_window:
				_combo.clear()
				_combo_age = 0.0
			_combo.append(action)
		elif not is_down:
			_held.erase(action)
			_combo.erase(action)

	# Slepte du Z medan X framleis er nede? Gå attende til X.
	if _combo.is_empty() and not _held.is_empty():
		_combo.append(_held.back())


## Gjer knappekombinasjonar om til kastretningar. Funksjonen er static og utan
## sideeffektar, så han er lett å teste. Hugs at y peikar NEDOVER i Godot:
## Vector2.UP er (0, -1).
static func get_throw_directions(left: bool, center: bool, right: bool) -> Array[Vector2]:
	var up_left := Vector2(-1, -1).normalized()
	var up_right := Vector2(1, -1).normalized()

	if left and center and right:
		return [up_left, Vector2.UP, up_right]
	if left and right:
		return [up_left, up_right]
	if left and center:
		return [Vector2.LEFT]
	if right and center:
		return [Vector2.RIGHT]
	if left:
		return [up_left]
	if right:
		return [up_right]
	if center:
		return [Vector2.UP]
	return []
