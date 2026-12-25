class_name Blast
extends Area2D
## Eksplosjonen. Knuser vedstablar, og skadar anten nissen eller fiendane.

const DANGER_TIME := 0.2
const FRAME_TIME := 0.08

const DAMAGE := 4  # vanlege snøballar gjer 1

var dangerous := true
var friendly := false  # sann når nissen kasta

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	if friendly:
		collision_layer = 0  # nissen toler sin eigen eksplosjon
		collision_mask = 1 + 4  # hindringar og fiendar
	if dangerous:
		body_entered.connect(_on_body_entered)
		create_tween().tween_callback(_stop_danger).set_delay(DANGER_TIME)
	else:
		_stop_danger()
	var tween := create_tween()
	tween.tween_property(_sprite, "frame", 3, FRAME_TIME * 3)
	tween.tween_interval(FRAME_TIME)
	tween.tween_callback(queue_free)


func _stop_danger() -> void:
	collision_layer = 0  # nissen ser etter lag 5, så no er eksplosjonen ufarleg
	collision_mask = 0


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("breakable"):
		body.queue_free()
	elif body.has_method("take_hit"):
		body.take_hit(DAMAGE)
