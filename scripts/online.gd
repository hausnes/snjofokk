extends Node
## Den globale rekordlista, i Firestore frå Firebase. Autoload.
##
## Firebase har ikkje noko eige bibliotek for Godot, men Firestore kan nåast med
## vanlege HTTPS-kall. Det er nok her, og verkar likt på nett, Mac og Windows.
##
## Spelet skal aldri vente på nettet: refresh() og submit() kjem attende med ein
## gong, og signalet changed seier frå når det er noko nytt å vise.

signal changed

enum Status { LOADING, READY, FAILED }

## Fyll inn desse frå Firebase-konsollen (sjå README). Dei er ikkje hemmelege:
## det er reglane i firestore.rules som vernar lista. Tom PROJECT_ID slår av
## heile den globale lista.
const PROJECT_ID := "snjofokk"
const API_KEY := "AIzaSyBSS14hDfCDFGlJ3zG_58xAeKcs-_Mdov0"

const MAX_ENTRIES := 8
const MAX_PENDING := 20
const ID_LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"

var active := false
var status := Status.LOADING
var top: Array[Dictionary] = []  # {"id", "name", "score", "level", "time"}, best fyrst
var last_id := ""  # den siste rekorden frå denne maskina, så han kan lyse i lista

# Testane byter desse, så dei snakkar med ein falsk tenar.
var base_url := "https://firestore.googleapis.com"
var project := PROJECT_ID
var pending_path := "user://pending_scores.json"

var _http := HTTPRequest.new()
var _busy := false
var _again := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # sluttskjermen er i pause
	_http.timeout = 8.0
	_http.accept_gzip = false  # nettlesaren pakkar ut sjølv
	add_child(_http)
	# Køyrer spelet med --script, er det ein test. Han skal aldri røre den ekte lista.
	active = PROJECT_ID != "" and get_tree().get_script() == null
	if active and not _read_pending().is_empty():
		refresh()  # noko vart ikkje sendt førre gong


## Legg ein rekord i kø og send han. Er nettet nede, ligg han der til neste gong.
func submit(initials: String, score: int, level: int) -> void:
	if not active:
		return
	last_id = _new_id()
	var pending := _read_pending()
	pending.append({"id": last_id, "name": initials, "score": score, "level": level})
	_write_pending(pending.slice(-MAX_PENDING))
	refresh()


## Send det som ventar, og hent lista på nytt.
func refresh() -> void:
	if not active:
		return
	if _busy:
		_again = true  # ta ein runde til når denne er ferdig
		return
	_busy = true
	status = Status.LOADING
	changed.emit()
	_again = true
	while _again:
		_again = false
		await _send_pending()
		await _load_top()
	_busy = false
	changed.emit()


func _send_pending() -> void:
	for row in _read_pending():
		var answer := await _post("commit", {"writes": [_to_write(row)]})
		var code: int = answer.code
		if code == 0 or code == 408 or code == 429 or code >= 500:
			return  # nettet eller tenaren er nede: prøv att seinare
		# 409 tyder at rekorden alt ligg der, fordi berre svaret kom bort sist.
		if code != 200 and code != 409:
			push_warning("Firestore avviste rekorden (%d). Er firestore.rules publisert?" % code)
		# Les på nytt: det kan ha kome ein ny rekord medan me venta.
		_write_pending(_read_pending().filter(func(other): return other.id != row.id))


func _load_top() -> void:
	var answer := await _post("runQuery", {"structuredQuery": {
		"from": [{"collectionId": "scores"}],
		"orderBy": [{"field": {"fieldPath": "score"}, "direction": "DESCENDING"}],
		"limit": MAX_ENTRIES,
	}})
	if answer.code != 200 or not answer.data is Array:
		status = Status.FAILED
		return
	top.clear()
	for item in answer.data:
		if item is Dictionary and item.has("document"):  # ei tom liste gir ei rad utan
			top.append(_from_document(item.document))
	# Ved likt står den eldste øvst, som i den lokale lista.
	top.sort_custom(func(a, b): return a.score > b.score or (a.score == b.score and a.time < b.time))
	status = Status.READY


# --- Omsetjing til og frå formatet til Firestore ---

## Kvart felt må seie kva type det er, og heiltal blir sende som tekst.
func _to_write(row: Dictionary) -> Dictionary:
	return {
		"update": {
			"name": "projects/%s/databases/(default)/documents/scores/%s" % [project, row.id],
			"fields": {
				"name": {"stringValue": row.name},
				"score": {"integerValue": str(int(row.score))},
				"level": {"integerValue": str(int(row.level))},
			},
		},
		# Tenaren set klokka, så ingen kan juksa med tida.
		"updateTransforms": [{"fieldPath": "time", "setToServerValue": "REQUEST_TIME"}],
		"currentDocument": {"exists": false},
	}


func _from_document(document: Dictionary) -> Dictionary:
	var fields: Dictionary = document.get("fields", {})
	return {
		"id": str(document.get("name", "")).get_file(),
		"name": str(fields.get("name", {}).get("stringValue", "???")).left(3),
		"score": int(fields.get("score", {}).get("integerValue", 0)),
		"level": int(fields.get("level", {}).get("integerValue", 1)),
		"time": str(fields.get("time", {}).get("timestampValue", "")),
	}


# --- Hjelparar ---

## Gir {"code", "data"}. Koden er 0 når me ikkje fekk kontakt.
func _post(method: String, body: Dictionary) -> Dictionary:
	var url := "%s/v1/projects/%s/databases/(default)/documents:%s?key=%s" % [base_url, project, method, API_KEY]
	var headers := PackedStringArray(["Content-Type: application/json"])
	if _http.request(url, headers, HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		return {"code": 0, "data": null}
	var answer: Array = await _http.request_completed  # [resultat, kode, hovud, innhald]
	if answer[0] != HTTPRequest.RESULT_SUCCESS:
		return {"code": 0, "data": null}
	var json := JSON.new()
	json.parse(answer[3].get_string_from_utf8())
	return {"code": answer[1], "data": json.data}


## Spelet lagar id-en sjølv. Då kan same rekord sendast to gonger utan å bli dobbel.
func _new_id() -> String:
	var id := ""
	for i in 20:
		id += ID_LETTERS[randi() % ID_LETTERS.length()]
	return id


func _read_pending() -> Array:
	if not FileAccess.file_exists(pending_path):
		return []
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(pending_path)) != OK or not json.data is Array:
		return []
	return json.data.filter(func(row): return row is Dictionary and row.has_all(["id", "name", "score", "level"]))


func _write_pending(rows: Array) -> void:
	var file := FileAccess.open(pending_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(rows))
