extends Node
## Held greie på om spelaren brukar tastatur eller handkontroll. Autoload.
##
## Godot finn kontrollane sjølv. Denne avgjer berre kva namn hjelpa skal vise,
## og seier frå når ein kontroll kjem eller forsvinn.

signal changed  # spelaren bytte frå tastatur til kontroll, eller omvendt
signal pad_connected
signal pad_lost  # kontrollen som var i bruk, fall ut

enum Kind { KEYBOARD, XBOX, PLAYSTATION, NINTENDO }

const STICK_THRESHOLD := 0.5  # ein slark i stikka skal ikkje telje som bruk
## Same plassering på kontrollen, men ulike namn på knappane. BUTTON_ er nøklar i ordlista.
const LABELS := {
	Kind.KEYBOARD: {
		"move": "BUTTON_ARROWS", "throw_left": "Z", "throw_center": "X", "throw_right": "C",
		"throw_giant": "BUTTON_SPACE", "back": "ESC", "language": "L",
	},
	Kind.XBOX: {
		"move": "BUTTON_STICK", "throw_left": "X", "throw_center": "A", "throw_right": "B",
		"throw_giant": "Y", "back": "START", "language": "LB",
	},
	Kind.PLAYSTATION: {
		"move": "BUTTON_STICK", "throw_left": "BUTTON_SQUARE", "throw_center": "BUTTON_CROSS",
		"throw_right": "BUTTON_CIRCLE", "throw_giant": "BUTTON_TRIANGLE", "back": "OPTIONS",
		"language": "L1",
	},
	Kind.NINTENDO: {
		"move": "BUTTON_STICK", "throw_left": "Y", "throw_center": "B", "throw_right": "A",
		"throw_giant": "X", "back": "+", "language": "L",
	},
}

const SETTINGS_PATH := "user://controls.cfg"
## Hending -> [lett motor, tung motor, sekund]. Styrken går frå 0 til 1.
const RUMBLES := {
	"throw_giant": [0.3, 0.0, 0.1],
	"shield": [0.5, 0.3, 0.2],
	"hurt": [0.6, 0.9, 0.35],
	"blast": [0.3, 0.6, 0.25],
	"burst": [0.4, 0.2, 0.15],
}

var vibration := true
var kind := Kind.KEYBOARD
var _rumble_strength := 0.0
var _rumble_until := 0  # millisekund
var _pad := -1  # nummeret på kontrollen i bruk, -1 er ingen


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	var settings := ConfigFile.new()
	settings.load(SETTINGS_PATH)  # gjer ingenting om fila ikkje finst enno
	vibration = settings.get_value("pad", "vibration", true)
	# Er ein kontroll alt tilkopla, vil spelaren truleg bruke han.
	if has_pad():
		_use_pad(Input.get_connected_joypads()[0])


func has_pad() -> bool:
	return not Input.get_connected_joypads().is_empty()


## Namnet på knappen for ei handling, slik det står på det spelaren brukar.
func label(action: String) -> String:
	return tr(LABELS[kind][action])  # bokstavar står ikkje i ordlista, og kjem uendra attende


## Rist kontrollen. Ingenting skjer om spelaren brukar tastatur, eller om
## kontrollen eller nettlesaren ikkje støttar vibrasjon.
func rumble(event: String) -> void:
	if not vibration or _pad == -1:
		return
	var light: float = RUMBLES[event][0]
	var heavy: float = RUMBLES[event][1]
	var seconds: float = RUMBLES[event][2]
	var now := Time.get_ticks_msec()
	# Ei ny risting avbryt den gamle, så ei svak får ikkje stoppe ei sterk.
	if now < _rumble_until and light + heavy < _rumble_strength:
		return
	_rumble_strength = light + heavy
	_rumble_until = now + int(seconds * 1000)
	Input.start_joy_vibration(_pad, light, heavy, seconds)


func toggle_vibration() -> void:
	vibration = not vibration
	var settings := ConfigFile.new()
	settings.set_value("pad", "vibration", vibration)
	settings.save(SETTINGS_PATH)
	if vibration:
		rumble("blast")  # ein smakebit
	elif _pad != -1:
		Input.stop_joy_vibration(_pad)


## Alle tastetrykk og knappar kjem innom her, òg dei andre nodar brukar.
func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		_use_pad(event.device)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > STICK_THRESHOLD:
		_use_pad(event.device)
	elif event is InputEventKey and event.pressed:
		_pad = -1
		_set_kind(Kind.KEYBOARD)


func _use_pad(id: int) -> void:
	_pad = id
	_set_kind(kind_from_name(Input.get_joy_name(id)))


func _set_kind(new_kind: Kind) -> void:
	if new_kind != kind:
		kind = new_kind
		changed.emit()


## Ukjende kontrollar får Xbox-namn, som er det vanlegaste.
static func kind_from_name(pad_name: String) -> Kind:
	var text := pad_name.to_lower()
	for word in ["playstation", "dualsense", "dualshock", "sony", "ps3", "ps4", "ps5"]:
		if word in text:
			return Kind.PLAYSTATION
	for word in ["nintendo", "switch", "joy-con", "joycon"]:
		if word in text:
			return Kind.NINTENDO
	return Kind.XBOX


func _on_joy_connection_changed(id: int, connected: bool) -> void:
	if connected:
		pad_connected.emit()
	elif id == _pad:
		_pad = -1
		_set_kind(Kind.KEYBOARD)
		pad_lost.emit()
