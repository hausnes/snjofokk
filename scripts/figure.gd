class_name NisseFigure
extends Node2D
## Utsjånaden til nissen. player.gd seier kva som skjer, og denne vel animasjon.
##
## Beina og overkroppen er kvar sin AnimatedSprite2D, så nissen kan gå og kaste
## samtidig. Animasjonane ligg i assets/player_frames.tres.

var _moving := false
var _full_body := false  # sann når dans eller fall styrer heile kroppen
var _right_arm := false

@onready var _legs: AnimatedSprite2D = $Legs
@onready var _body: AnimatedSprite2D = $Body


func _ready() -> void:
	# Når ei handling er ferdig, går overkroppen attende til gåing eller kvile.
	_body.animation_finished.connect(_play_base)
	walk(false)


func walk(moving: bool) -> void:
	if _full_body:
		return
	_moving = moving
	_legs.play("legs_walk" if moving else "legs_idle")
	# Animasjonar som går i ring, er grunnrørsler og kan bytast når som helst.
	if _body.sprite_frames.get_animation_loop(_body.animation):
		_play_base()


## Spel ei handling éin gong, frå byrjinga.
func act(animation: StringName) -> void:
	if _full_body:
		return
	_body.play(animation)
	_body.set_frame_and_progress(0, 0.0)


## Kast i same retning som snøballane. Å bli treft er viktigare enn å kaste.
func throw(directions: Array[Vector2]) -> void:
	if _body.animation == &"hurt" and _body.is_playing():
		return
	if directions.size() > 1:
		act("throw_both")
		return
	var direction := directions[0]
	if is_zero_approx(direction.x):
		_right_arm = not _right_arm  # byt arm for kvart kast
		act("throw_up_right" if _right_arm else "throw_up_left")
		return
	var side := "left" if direction.x < 0 else "right"
	act("throw_%s" % side if direction.y < 0 else "throw_side_%s" % side)


func dance() -> void:
	_play_full_body("dance")


## Lengda på éin runde av dansen, i sekund.
func dance_length() -> float:
	var frames := _body.sprite_frames
	return frames.get_frame_count("dance") / frames.get_animation_speed("dance")


func collapse() -> void:
	_play_full_body("defeat")


func _play_full_body(animation: StringName) -> void:
	_full_body = true
	visible = true
	_legs.hide()  # desse bileta har beina med
	process_mode = Node.PROCESS_MODE_ALWAYS  # hald fram når spelet er i pause
	_body.play(animation)


func _play_base() -> void:
	if not _full_body:
		_body.play("walk" if _moving else "idle")
