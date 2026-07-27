extends Node
## Global run state: selected rider, last race results, settings.

signal character_changed(character_id: StringName)
signal race_finished(result: Dictionary)

const CHARACTERS := {
	&"kai": {
		"id": &"kai",
		"display_name": "Kai Frost",
		"tagline": "All-mountain balance",
		"color": Color(0.25, 0.55, 1.0),
		"speed": 3,
		"edge": 3,
		"air": 3,
		"tricks": 3,
		"boost": 3,
		"peak_name": "Polar Apex",
	},
	&"nova": {
		"id": &"nova",
		"display_name": "Nova Voss",
		"tagline": "Style over everything",
		"color": Color(0.95, 0.3, 0.75),
		"speed": 2,
		"edge": 3,
		"air": 4,
		"tricks": 5,
		"boost": 4,
		"peak_name": "Neon Spiral",
	},
	&"rex": {
		"id": &"rex",
		"display_name": "Rex Calder",
		"tagline": "Speed is a personality",
		"color": Color(1.0, 0.45, 0.15),
		"speed": 5,
		"edge": 2,
		"air": 2,
		"tricks": 2,
		"boost": 3,
		"peak_name": "Redline Crush",
	},
}

var selected_character_id: StringName = &"kai"
var last_result: Dictionary = {}
var practice_mode: bool = false


func get_character(id: StringName = selected_character_id) -> Dictionary:
	if CHARACTERS.has(id):
		return CHARACTERS[id]
	return CHARACTERS[&"kai"]


func select_character(id: StringName) -> void:
	if not CHARACTERS.has(id):
		return
	selected_character_id = id
	character_changed.emit(id)


func character_ids() -> Array:
	return CHARACTERS.keys()


## Map 1–5 stat to gameplay multiplier around 1.0
func stat_mult(stat: int, strength: float = 0.12) -> float:
	return 1.0 + (float(stat) - 3.0) * strength


func record_finish(result: Dictionary) -> void:
	last_result = result
	race_finished.emit(result)
