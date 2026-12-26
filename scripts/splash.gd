class_name Splash
extends CPUParticles2D
## Sprut når noko treffer. Startar av seg sjølv og ryddar opp etter seg.


## Kalla før noden kjem inn i treet. Utan retning sprutar det til alle kantar.
func setup(hit_direction: Vector2, base_color: Color, count: int) -> void:
	amount = count
	# Tilfeldig farge mellom kvitt og grunnfargen. Berre kvitt ville ha
	# forsvunne mot snøen.
	var shades := Gradient.new()
	shades.set_color(0, Color.WHITE)
	shades.set_color(1, base_color.darkened(0.15))
	color_initial_ramp = shades
	if hit_direction == Vector2.ZERO:
		spread = 180.0
	else:
		direction = -hit_direction  # attende dit kastet kom frå
		spread = 65.0


func _ready() -> void:
	emitting = true
	create_tween().tween_callback(queue_free).set_delay(lifetime + 0.1)
