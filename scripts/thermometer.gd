class_name Thermometer
extends Scanner
## Febertermometeret: kvikksølvet stig, og på toppen kjem strålen.


func _act(delta: float) -> void:
	super(delta)
	_sprite.frame = clampi(3 - int(_shot_left / interval * 4.0), 0, 3)
