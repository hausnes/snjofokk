extends StaticBody2D
## Luka på Overpakkaren. Tek imot snøballane og sender skaden vidare.


func take_hit(damage := 1) -> void:
	get_parent().hit_hatch(damage)
