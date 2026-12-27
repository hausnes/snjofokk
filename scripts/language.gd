extends Node
## Vel språk og hugsar valet. Autoload.
##
## Alle tekstane ligg i assets/tekstar.csv, med ei kolonne per språk. Koden og
## scenene brukar berre nøklane, og tr("NØKKEL") gir teksten på rett språk.
##
## Fyrste gong gjettar spelet: eitt norsk teikn på maskina er nok til å få norsk.
## Alle andre får engelsk. Ingenting av dette blir sendt nokon stad.

signal changed

const NORWEGIAN := "nn"
const ENGLISH := "en"
## Mange nordmenn har alt på engelsk, men klokka er nesten alltid rett.
const TIME_ZONES: Array[String] = ["Europe/Oslo", "Arctic/Longyearbyen", "Atlantic/Jan_Mayen"]

## Testane byter denne.
var path := "user://language.cfg"
var current := NORWEGIAN


func _ready() -> void:
	# Køyrer spelet med --script, er det ein test. Han skal gi same svar på alle maskiner.
	if get_tree().get_script() == null:
		current = _load_choice()
	TranslationServer.set_locale(current)


## Byt til det andre språket, og hugs det.
func toggle() -> void:
	current = other()
	var settings := ConfigFile.new()
	settings.set_value("language", "current", current)
	settings.save(path)
	TranslationServer.set_locale(current)
	changed.emit()


func other() -> String:
	return ENGLISH if current == NORWEGIAN else NORWEGIAN


## Det spelaren har valt sjølv, går framfor alt anna.
func _load_choice() -> String:
	var settings := ConfigFile.new()
	settings.load(path)  # gjer ingenting om fila ikkje finst enno
	var saved: String = settings.get_value("language", "current", "")
	if saved in [NORWEGIAN, ENGLISH]:
		return saved
	return _guess_in_browser() if OS.has_feature("web") else guess(_system_locales(), _system_time_zone())


## Gjett språket ut frå språkkodar som "nb-NO" og tidssona. link er det som står
## etter ?lang= i adressa, og går framfor resten.
static func guess(locales: Array, time_zone: String, link := "") -> String:
	if link != "":
		return NORWEGIAN if _is_norwegian(link) else ENGLISH
	if time_zone in TIME_ZONES or locales.any(_is_norwegian):
		return NORWEGIAN
	return ENGLISH


## "nn", "nb" og "no" er språk, og "NO" til slutt er landet, som i "en-NO".
static func _is_norwegian(locale: String) -> bool:
	var parts := locale.to_lower().replace("_", "-").split("-")
	return parts[0] in ["nn", "nb", "no"] or "no" in parts.slice(1)


func _guess_in_browser() -> String:
	var answer: Variant = JavaScriptBridge.eval("""JSON.stringify({
		locales: Array.from(navigator.languages || [navigator.language]),
		zone: Intl.DateTimeFormat().resolvedOptions().timeZone || "",
		link: new URLSearchParams(location.search).get("lang") || ""
	})""", true)
	var signs: Variant = JSON.parse_string(answer) if answer is String else null
	if not signs is Dictionary:
		return ENGLISH
	return guess(signs.locales, signs.zone, signs.link)


## Språket i systemet, og tastaturoppsetta. Eit norsk tastatur er eit godt teikn
## på maskiner der alt anna er på engelsk.
func _system_locales() -> Array:
	var locales := [OS.get_locale()]
	for i in DisplayServer.keyboard_get_layout_count():
		locales.append(DisplayServer.keyboard_get_layout_language(i))
	return locales


## På Mac og Linux peikar /etc/localtime på ei fil som heiter det same som tidssona.
## Windows har ikkje noko eige namn for Oslo, så der får me ikkje vite det.
func _system_time_zone() -> String:
	var folder := DirAccess.open("/etc") if OS.get_name() in ["macOS", "Linux"] else null
	if folder == null or not folder.is_link("localtime"):
		return ""
	return folder.read_link("localtime").get_slice("zoneinfo/", 1)
