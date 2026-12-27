class_name PaperRoll
extends TapeRoll
## Dorullen: rullar som teiprullen, med papiret flagrande etter seg.
## Papiret er berre pynt og gjer ingen skade.

const TRAIL_POINTS := 26

var _trail := PackedVector2Array()  # i verdskoordinatar, eldste fyrst


func _act(delta: float) -> void:
	super(delta)
	_trail.append(global_position)
	if _trail.size() > TRAIL_POINTS:
		_trail.remove_at(0)
	queue_redraw()


func _draw() -> void:
	for i in range(1, _trail.size()):
		# Sinus gir papiret ei bølgje på tvers.
		var wave := Vector2(0, sin(i * 0.7 + _walk_time * 9.0) * 1.5)
		draw_line(to_local(_trail[i - 1]) + wave, to_local(_trail[i]) + wave, Color(0.94, 0.96, 0.98), 4.0)
