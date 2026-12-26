class_name Highscores
## Rekordlista. All lagring skjer her, så ho kan bytast ut med ein nettstad
## seinare utan å røre resten av spelet.
##
## Alt er static: det finst berre éi liste, og ingen treng lage eit objekt.
## Fila ligg i user://. I nettlesaren er det lagringsplassen til nettlesaren.

const MAX_ENTRIES := 8

## Testane byter denne, så dei aldri rører den ekte lista.
static var path := "user://highscores.json"


## Lista, best fyrst. Kvar rad er {"name": "NIS", "score": 4200, "level": 1}.
static func entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return result
	var json := JSON.new()
	# Ei øydelagd fil skal gje tom liste, ikkje krasje spelet.
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Array:
		return result
	for row in json.data:
		if row is Dictionary and row.has_all(["name", "score", "level"]):
			# JSON kjenner berre desimaltal, så int() må til.
			result.append({"name": str(row.name).left(3), "score": int(row.score), "level": int(row.level)})
	return result


## Plassen poenga ville fått (0 er best), eller -1 om dei ikkje når opp.
static func rank_for(score: int) -> int:
	if score <= 0:
		return -1
	var list := entries()
	for i in list.size():
		if score > list[i].score:  # ved likt står den eldste øvst
			return i
	return list.size() if list.size() < MAX_ENTRIES else -1


## Legg inn ein rekord, lagre, og gje attende plassen.
static func add(initials: String, score: int, level: int) -> int:
	var rank := rank_for(score)
	if rank == -1:
		return -1
	var list := entries()
	list.insert(rank, {"name": initials, "score": score, "level": level})
	list.resize(mini(list.size(), MAX_ENTRIES))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Kunne ikkje lagre rekordlista: %s" % error_string(FileAccess.get_open_error()))
		return rank
	file.store_string(JSON.stringify(list, "\t"))
	return rank
