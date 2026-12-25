class_name Pickup
extends Area2D
## Noko nissen kan plukke opp. main.gd avgjer kva som skjer.

signal collected(kind: Kind)

## Same rekkjefølgje som ikona i pickups.png.
enum Kind { SOCKS, MITTENS, KICKSLED, COCOA, GIANT }

var kind := Kind.SOCKS


func _ready() -> void:
	$Sprite2D.frame = kind
	body_entered.connect(_on_body_entered)
	# Duv opp og ned for å bli lagt merke til.
	var tween := create_tween().set_loops()
	tween.tween_property($Sprite2D, "position:y", -2.0, 0.4)
	tween.tween_property($Sprite2D, "position:y", 0.0, 0.4)


func _on_body_entered(_body: Node2D) -> void:
	collected.emit(kind)
	queue_free()
