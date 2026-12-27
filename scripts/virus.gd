class_name Virus
extends Robot
## Viruset: oppfører seg som robotnissen, men smittar. Når det blir slått, deler
## det seg i to små.

const SMALL := "v"  # teiknet for lite virus i level_3.gd
const SPREAD := 5.0


func take_hit(damage := 1) -> void:
	var was_defeated := _defeated
	super(damage)
	if _defeated and not was_defeated:
		# Fysikken er midt i ei utrekning, så dei nye må vente til ho er ferdig.
		_split.call_deferred()


func _split() -> void:
	for side in [-SPREAD, SPREAD]:
		minion_released.emit(SMALL, position + Vector2(side, 0))
