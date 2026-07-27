class_name CharacterData
extends RefCounted
## Runtime multipliers derived from roster stats.

var id: StringName = &"kai"
var display_name: String = "Kai Frost"
var color: Color = Color(0.25, 0.55, 1.0)
var peak_name: String = "Polar Apex"

var speed_mult: float = 1.0
var edge_mult: float = 1.0
var air_mult: float = 1.0
var trick_mult: float = 1.0
var boost_gain_mult: float = 1.0
var boost_power_mult: float = 1.0


static func from_id(character_id: StringName) -> CharacterData:
	var raw: Dictionary = GameState.get_character(character_id)
	var c := CharacterData.new()
	c.id = raw.get("id", &"kai")
	c.display_name = raw.get("display_name", "Rider")
	c.color = raw.get("color", Color.WHITE)
	c.peak_name = raw.get("peak_name", "Peak")
	c.speed_mult = GameState.stat_mult(int(raw.get("speed", 3)), 0.14)
	c.edge_mult = GameState.stat_mult(int(raw.get("edge", 3)), 0.12)
	c.air_mult = GameState.stat_mult(int(raw.get("air", 3)), 0.15)
	c.trick_mult = GameState.stat_mult(int(raw.get("tricks", 3)), 0.16)
	c.boost_gain_mult = GameState.stat_mult(int(raw.get("boost", 3)), 0.12)
	c.boost_power_mult = GameState.stat_mult(int(raw.get("speed", 3)), 0.08)
	return c
