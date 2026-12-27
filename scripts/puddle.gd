class_name Puddle
extends Area2D
## Sleip dam. Gjer ingen skade, men nissen får dårleg grep.
##
## Som samlebandet flyttar ikkje dammen nokon sjølv. Han seier berre frå.

const FADE_TIME := 0.6

## 0 tyder at han aldri tørkar. Sett før noden kjem inn i treet.
var lifetime := 0.0


func _ready() -> void:
	if lifetime > 0.0:
		var tween := create_tween()
		tween.tween_interval(lifetime)
		tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
		tween.tween_callback(queue_free)


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if "slippery" in body:
			body.slippery = true
