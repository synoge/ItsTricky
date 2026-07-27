extends Node
## Catalog of grabs, flips, spins, and Peak finishers (original IP).

const GRABS := {
	&"indy": {"name": "Indy", "points": 100, "input": "grab_indy"},
	&"mute": {"name": "Mute", "points": 100, "input": "grab_mute"},
	&"nose": {"name": "Nose Grab", "points": 120, "input": "grab_nose"},
	&"tail": {"name": "Tail Grab", "points": 120, "input": "grab_tail"},
	&"method": {"name": "Method", "points": 160, "input": "grab_indy"}, # chord variants later
	&"stalefish": {"name": "Stalefish", "points": 140, "input": "grab_mute"},
}

const PEAK_TRICKS := {
	&"kai": {"name": "Polar Apex", "points": 5000, "min_boost": 0.55, "min_air": 0.8},
	&"nova": {"name": "Neon Spiral", "points": 6200, "min_boost": 0.45, "min_air": 1.0},
	&"rex": {"name": "Redline Crush", "points": 4800, "min_boost": 0.65, "min_air": 0.6},
}

const SPIN_POINTS_PER_180 := 220
const FLIP_POINTS := 520
const COMBO_STEP := 0.35


func grab_display_name(id: StringName) -> String:
	if GRABS.has(id):
		return GRABS[id]["name"]
	return String(id)


func score_air(
	grabs: Array,
	spin_degrees: float,
	flip_degrees: float,
	air_time: float,
	trick_mult: float,
	peak_done: bool,
	peak_id: StringName
) -> Dictionary:
	var grab_pts: int = 0
	var unique: Dictionary = {}
	for g in grabs:
		var gid: StringName = g
		if GRABS.has(gid):
			grab_pts += int(GRABS[gid]["points"])
			unique[gid] = true
		else:
			grab_pts += 80
			unique[gid] = true

	var spin_steps: int = int(abs(spin_degrees) / 180.0)
	var spin_pts: int = spin_steps * SPIN_POINTS_PER_180
	var flip_steps: int = int(abs(flip_degrees) / 160.0)
	var flip_pts: int = flip_steps * FLIP_POINTS

	var unique_moves: int = unique.size() + spin_steps + flip_steps
	if peak_done:
		unique_moves += 2

	var combo_mult: float = 1.0 + COMBO_STEP * float(maxi(0, unique_moves - 1))
	var air_bonus: float = clampf(1.0 + air_time * 0.35, 1.0, 2.5)

	var peak_pts: int = 0
	if peak_done and PEAK_TRICKS.has(peak_id):
		peak_pts = int(PEAK_TRICKS[peak_id]["points"])

	var raw: float = float(grab_pts + spin_pts + flip_pts + peak_pts)
	var total: int = int(raw * combo_mult * air_bonus * trick_mult)

	var label_parts: PackedStringArray = []
	for g in unique.keys():
		label_parts.append(grab_display_name(g))
	if spin_steps > 0:
		label_parts.append("%d" % (spin_steps * 180))
	if flip_steps > 0:
		label_parts.append("Flip x%d" % flip_steps)
	if peak_done and PEAK_TRICKS.has(peak_id):
		label_parts.append(str(PEAK_TRICKS[peak_id]["name"]))

	return {
		"score": total,
		"combo_mult": combo_mult,
		"label": " + ".join(label_parts) if label_parts.size() > 0 else "Air",
		"spin_steps": spin_steps,
		"flip_steps": flip_steps,
	}
