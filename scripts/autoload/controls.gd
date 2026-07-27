extends Node
## Single source of truth for input — rebuilds the map every launch.
## Design: SSX-era muscle memory, zero overlapping buttons.

## ── Gamepad (Xbox layout names) ─────────────────────────────────
##  Left stick X     Steer
##  Left stick Y     Lean / tuck (soft, high deadzone)
##  A                Jump
##  RT  (or B)       Boost
##  Right stick X    Spin (air)
##  Right stick Y    Flip (air)
##  X / Y / LB / RB  Grabs: Indy / Mute / Nose / Tail
##  LT               Peak finisher
##  Start            Pause
##
## ── Keyboard ────────────────────────────────────────────────────
##  A/D or ←/→       Steer
##  W/S              Lean
##  Space            Jump
##  Shift            Boost
##  Q/E              Spin
##  R/F              Flip
##  J K U I          Grabs (Indy Mute Nose Tail)
##  P or Ctrl        Peak
##  Esc              Pause


func _ready() -> void:
	_rebuild_map()


func _rebuild_map() -> void:
	var actions := {
		"steer_left": [],
		"steer_right": [],
		"lean_forward": [],
		"lean_back": [],
		"jump": [],
		"boost": [],
		"spin_left": [],
		"spin_right": [],
		"flip_forward": [],
		"flip_back": [],
		"grab_indy": [],
		"grab_mute": [],
		"grab_nose": [],
		"grab_tail": [],
		"peak_trick": [],
		"pause": [],
	}

	# Clear old bindings for our actions only
	for action in actions.keys():
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, 0.2)

	# --- Steer (left stick X + A/D + arrows) ---
	_add_axis("steer_left", JOY_AXIS_LEFT_X, -1.0)
	_add_axis("steer_right", JOY_AXIS_LEFT_X, 1.0)
	_add_key("steer_left", KEY_A)
	_add_key("steer_right", KEY_D)
	_add_key("steer_left", KEY_LEFT)
	_add_key("steer_right", KEY_RIGHT)

	# --- Lean (left stick Y + W/S) — softer use in code ---
	_add_axis("lean_forward", JOY_AXIS_LEFT_Y, -1.0)
	_add_axis("lean_back", JOY_AXIS_LEFT_Y, 1.0)
	_add_key("lean_forward", KEY_W)
	_add_key("lean_back", KEY_S)

	# --- Jump: A / Space only ---
	_add_pad_btn("jump", JOY_BUTTON_A)
	_add_key("jump", KEY_SPACE)

	# --- Boost: RT + B / Shift (two easy options, same action) ---
	_add_axis("boost", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_pad_btn("boost", JOY_BUTTON_B)
	_add_key("boost", KEY_SHIFT)

	# --- Air spin/flip: right stick only (+ keyboard Q/E R/F) ---
	_add_axis("spin_left", JOY_AXIS_RIGHT_X, -1.0)
	_add_axis("spin_right", JOY_AXIS_RIGHT_X, 1.0)
	_add_key("spin_left", KEY_Q)
	_add_key("spin_right", KEY_E)

	_add_axis("flip_forward", JOY_AXIS_RIGHT_Y, -1.0)
	_add_axis("flip_back", JOY_AXIS_RIGHT_Y, 1.0)
	_add_key("flip_forward", KEY_R)
	_add_key("flip_back", KEY_F)

	# --- Grabs: face + shoulders, NO overlap with boost/jump/spin ---
	# X = Indy, Y = Mute, LB = Nose, RB = Tail
	_add_pad_btn("grab_indy", JOY_BUTTON_X)
	_add_pad_btn("grab_mute", JOY_BUTTON_Y)
	_add_pad_btn("grab_nose", JOY_BUTTON_LEFT_SHOULDER)
	_add_pad_btn("grab_tail", JOY_BUTTON_RIGHT_SHOULDER)
	_add_key("grab_indy", KEY_J)
	_add_key("grab_mute", KEY_K)
	_add_key("grab_nose", KEY_U)
	_add_key("grab_tail", KEY_I)

	# --- Peak: LT / P / Ctrl ---
	_add_axis("peak_trick", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_add_key("peak_trick", KEY_P)
	_add_key("peak_trick", KEY_CTRL)

	# --- Pause ---
	_add_pad_btn("pause", JOY_BUTTON_START)
	_add_key("pause", KEY_ESCAPE)

	# Deadzones
	InputMap.action_set_deadzone("steer_left", 0.18)
	InputMap.action_set_deadzone("steer_right", 0.18)
	InputMap.action_set_deadzone("lean_forward", 0.4)
	InputMap.action_set_deadzone("lean_back", 0.4)
	InputMap.action_set_deadzone("spin_left", 0.22)
	InputMap.action_set_deadzone("spin_right", 0.22)
	InputMap.action_set_deadzone("flip_forward", 0.22)
	InputMap.action_set_deadzone("flip_back", 0.22)
	InputMap.action_set_deadzone("boost", 0.15)
	InputMap.action_set_deadzone("peak_trick", 0.35)


func _add_key(action: String, keycode: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = keycode
	InputMap.action_add_event(action, e)


func _add_pad_btn(action: String, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.device = -1
	InputMap.action_add_event(action, e)


func _add_axis(action: String, axis: JoyAxis, axis_value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = axis_value
	e.device = -1
	InputMap.action_add_event(action, e)


## Helpers with intentional deadzones for gameplay
func steer() -> float:
	return _dz(Input.get_axis("steer_left", "steer_right"), 0.15)


func lean() -> float:
	# High deadzone so diagonal stick doesn't yank lean constantly
	return _dz(Input.get_axis("lean_back", "lean_forward"), 0.42)


func spin() -> float:
	return _dz(Input.get_axis("spin_left", "spin_right"), 0.2)


func flip() -> float:
	return _dz(Input.get_axis("flip_back", "flip_forward"), 0.2)


var _peak_was_down: bool = false


func boosting() -> bool:
	# RT axis strength or B / Shift
	if Input.get_action_strength("boost") > 0.2:
		return true
	return Input.is_action_pressed("boost")


func jump_pressed() -> bool:
	return Input.is_action_just_pressed("jump")


func peak_pressed() -> bool:
	# Triggers don't always fire just_pressed — edge-detect LT strength
	var down := Input.get_action_strength("peak_trick") > 0.45 or Input.is_action_pressed("peak_trick")
	var edge := down and not _peak_was_down
	_peak_was_down = down
	return edge


func _dz(v: float, dead: float) -> float:
	if absf(v) < dead:
		return 0.0
	var sign_v := signf(v)
	return sign_v * clampf((absf(v) - dead) / (1.0 - dead), 0.0, 1.0)


func help_gamepad() -> String:
	return "LS steer · A jump · RT/B boost · RS spin/flip · X/Y/LB/RB grabs · LT Peak · Start pause"


func help_keyboard() -> String:
	return "A/D steer · W/S lean · Space jump · Shift boost · Q/E spin · R/F flip · J/K/U/I grabs · P Peak · Esc pause"


func help_short() -> String:
	return "A jump  ·  RT boost  ·  RS tricks  ·  X/Y/LB/RB grabs  ·  LT Peak"
