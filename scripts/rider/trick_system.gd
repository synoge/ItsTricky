class_name TrickSystem
extends Node
## Arcade trick chain — snappy grabs, easy combos, juicy Peak finishers.

signal trick_named(text: String)
signal combo_updated(score: int, mult: float, label: String)
signal landed(grade: String, points: int)
signal wiped_out()
signal boost_gained(amount: float)
signal peak_performed(name: String)

enum AirState { GROUNDED, AIR }

var character: CharacterData

var air_state: AirState = AirState.GROUNDED
var air_time: float = 0.0
var spin_degrees: float = 0.0
var flip_degrees: float = 0.0
var active_grabs: Array[StringName] = []
var grab_hold: Dictionary = {}
var peak_done: bool = false
var current_air_score: int = 0
var total_trick_score: int = 0
var last_label: String = ""
var combo_mult: float = 1.0

# Snappy rates — board should whip when you push stick
var _spin_rate: float = 420.0
var _flip_rate: float = 360.0


func setup(char_data: CharacterData) -> void:
	character = char_data
	grab_hold = {
		"grab_indy": &"indy",
		"grab_mute": &"mute",
		"grab_nose": &"nose",
		"grab_tail": &"tail",
	}


func reset_run() -> void:
	total_trick_score = 0
	_reset_air()
	air_state = AirState.GROUNDED


func _reset_air() -> void:
	air_time = 0.0
	spin_degrees = 0.0
	flip_degrees = 0.0
	active_grabs.clear()
	peak_done = false
	current_air_score = 0
	last_label = ""
	combo_mult = 1.0


func enter_air() -> void:
	if air_state == AirState.AIR:
		return
	air_state = AirState.AIR
	_reset_air()


func process_air(delta: float, spin_input: float, flip_input: float, boost_ratio: float) -> Vector2:
	if air_state != AirState.AIR:
		return Vector2.ZERO

	air_time += delta
	var air_scale: float = character.air_mult if character else 1.0
	# Deadzone then snap — stick should feel sticky/responsive
	if absf(spin_input) > 0.15:
		spin_degrees += spin_input * _spin_rate * air_scale * delta
	if absf(flip_input) > 0.15:
		flip_degrees += flip_input * _flip_rate * air_scale * delta

	for action in grab_hold.keys():
		var gid: StringName = grab_hold[action]
		if Input.is_action_pressed(str(action)):
			if not active_grabs.has(gid):
				active_grabs.append(gid)
				trick_named.emit(TrickLibrary.grab_display_name(gid))

	if Controls.peak_pressed() and not peak_done:
		_try_peak(boost_ratio)

	_recompute_preview()
	return Vector2(spin_degrees, flip_degrees)


func _try_peak(boost_ratio: float) -> void:
	if character == null:
		return
	var peak: Dictionary = TrickLibrary.PEAK_TRICKS.get(character.id, {})
	if peak.is_empty():
		return
	# Easier thresholds so Peak is a real goal mid-run
	var min_boost: float = float(peak.get("min_boost", 0.5)) * 0.75
	var min_air: float = float(peak.get("min_air", 0.8)) * 0.7
	if boost_ratio < min_boost:
		return
	if air_time < min_air:
		return
	peak_done = true
	# Auto-add a big spin visual kick
	spin_degrees += 540.0 * signf(spin_degrees) if absf(spin_degrees) > 1.0 else 540.0
	flip_degrees += 360.0
	var pname: String = str(peak.get("name", character.peak_name))
	peak_performed.emit(pname)
	trick_named.emit(pname)
	_recompute_preview()


func _recompute_preview() -> void:
	var result: Dictionary = TrickLibrary.score_air(
		active_grabs,
		spin_degrees,
		flip_degrees,
		air_time,
		character.trick_mult if character else 1.0,
		peak_done,
		character.id if character else &"kai"
	)
	current_air_score = int(result["score"])
	combo_mult = float(result["combo_mult"])
	last_label = str(result["label"])
	combo_updated.emit(current_air_score, combo_mult, last_label)


func land(board_pitch_error: float, board_roll_error: float, vertical_speed: float) -> Dictionary:
	if air_state == AirState.GROUNDED:
		return {"grade": "none", "points": 0, "wipeout": false, "boost_gain": 0.0}

	var result: Dictionary = TrickLibrary.score_air(
		active_grabs,
		spin_degrees,
		flip_degrees,
		air_time,
		character.trick_mult if character else 1.0,
		peak_done,
		character.id if character else &"kai"
	)

	var attitude_err: float = absf(board_pitch_error) + absf(board_roll_error)
	var impact: float = absf(vertical_speed)

	var grade: String = "Clean"
	var wipeout: bool = false
	var mult: float = 1.0

	# Very arcade: only nuke yourself on catastrophic landings
	if attitude_err > 1.6 or impact > 38.0:
		grade = "Slam"
		wipeout = true
		mult = 0.0
	elif attitude_err > 1.0 or impact > 26.0:
		grade = "Sloppy"
		mult = 0.6
	elif (
		attitude_err < 0.55
		and (
			int(result["spin_steps"]) + int(result["flip_steps"]) + active_grabs.size() >= 1
			or peak_done
		)
	):
		grade = "Sick"
		mult = 1.4
	else:
		grade = "Clean"
		mult = 1.0

	# Always score something if you rotated or grabbed
	var points: int = int(float(result["score"]) * mult)
	if points <= 0 and (active_grabs.size() > 0 or absf(spin_degrees) > 90.0):
		points = 80
		grade = "Clean"
		wipeout = false

	total_trick_score += points

	var boost_gain: float = 0.0
	if not wipeout and points > 0:
		boost_gain = clampf(float(points) / 5500.0, 0.08, 0.55)
		if character:
			boost_gain *= character.boost_gain_mult
		boost_gained.emit(boost_gain)

	if wipeout:
		wiped_out.emit()
	else:
		landed.emit(grade, points)

	air_state = AirState.GROUNDED
	_reset_air()
	return {
		"grade": grade,
		"points": points,
		"wipeout": wipeout,
		"boost_gain": boost_gain,
		"label": result["label"],
	}
