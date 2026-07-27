extends CanvasLayer
## In-race HUD: speed, boost, combo, time, messages, results.

@onready var speed_label: Label = %SpeedLabel
@onready var boost_bar: ProgressBar = %BoostBar
@onready var combo_label: Label = %ComboLabel
@onready var time_label: Label = %TimeLabel
@onready var message_label: Label = %MessageLabel
@onready var countdown_label: Label = %CountdownLabel
@onready var results_panel: PanelContainer = %ResultsPanel
@onready var results_label: Label = %ResultsLabel
@onready var character_label: Label = %CharacterLabel

var _message_timer: float = 0.0
var _rider: Node = null
var _hint_label: Label
var _hint_timer: float = 12.0


func _ready() -> void:
	results_panel.visible = false
	combo_label.text = ""
	countdown_label.text = ""
	message_label.text = ""
	var ch: Dictionary = GameState.get_character()
	character_label.text = str(ch.get("display_name", "Rider"))
	character_label.modulate = ch.get("color", Color.WHITE)
	_build_control_hint()


func _build_control_hint() -> void:
	_hint_label = Label.new()
	_hint_label.name = "ControlHint"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 16)
	_hint_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_hint_label.text = Controls.help_short()
	var root := get_node_or_null("Root") as Control
	if root:
		_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_hint_label.offset_top = -48.0
		_hint_label.offset_bottom = -12.0
		_hint_label.offset_left = 24.0
		_hint_label.offset_right = -24.0
		root.add_child(_hint_label)


func _process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			message_label.text = ""
	if _hint_label and _hint_timer > 0.0:
		_hint_timer -= delta
		if _hint_timer <= 0.0:
			_hint_label.visible = false
		else:
			_hint_label.modulate.a = clampf(_hint_timer / 3.0, 0.0, 1.0)


func bind_rider(rider: Node) -> void:
	_rider = rider
	if rider.has_signal("speed_changed"):
		rider.speed_changed.connect(_on_speed)
	if rider.has_signal("boost_changed"):
		rider.boost_changed.connect(_on_boost)
	var ts: Node = rider.get_node_or_null("TrickSystem")
	if ts:
		if ts.has_signal("combo_updated"):
			ts.combo_updated.connect(_on_combo)
		if ts.has_signal("landed"):
			ts.landed.connect(_on_landed)
		if ts.has_signal("wiped_out"):
			ts.wiped_out.connect(_on_wipeout)
		if ts.has_signal("trick_named"):
			ts.trick_named.connect(_on_trick_named)
		if ts.has_signal("peak_performed"):
			ts.peak_performed.connect(_on_peak)


func _on_speed(kmh: float) -> void:
	speed_label.text = "%d km/h" % int(kmh)


func _on_boost(ratio: float) -> void:
	boost_bar.value = ratio * 100.0


func _on_combo(score: int, mult: float, label: String) -> void:
	if score <= 0:
		combo_label.text = ""
		return
	combo_label.text = "%s\n%d  x%.2f" % [label, score, mult]


func _on_landed(grade: String, points: int) -> void:
	var col := Color(0.4, 1.0, 0.55)
	if grade == "Sick":
		col = Color(1.0, 0.35, 0.85)
	elif grade == "Sloppy":
		col = Color(1.0, 0.75, 0.3)
	flash_message("%s   +%d" % [grade.to_upper(), points], col, 1.35)
	combo_label.text = ""


func _on_wipeout() -> void:
	flash_message("WIPEOUT!", Color(1.0, 0.25, 0.35), 1.2)
	combo_label.text = ""


func _on_trick_named(text: String) -> void:
	flash_message(text, Color(1.0, 0.92, 0.35), 0.55)


func _on_peak(peak_name: String) -> void:
	flash_message("★ PEAK — %s ★" % peak_name, Color(1.0, 0.25, 0.95), 1.8)


func set_time(seconds: float) -> void:
	var m := int(seconds) / 60
	var s := fmod(seconds, 60.0)
	time_label.text = "%d:%05.2f" % [m, s]


func show_countdown(n: int) -> void:
	if n <= 0:
		countdown_label.text = "DROP!"
		var tree := get_tree()
		if tree:
			tree.create_timer(0.65).timeout.connect(func(): countdown_label.text = "", CONNECT_ONE_SHOT)
	else:
		countdown_label.text = str(n)


func flash_message(text: String, color: Color = Color.WHITE, duration: float = 1.2) -> void:
	message_label.text = text
	message_label.modulate = color
	_message_timer = duration


func show_results(result: Dictionary) -> void:
	results_panel.visible = true
	var t: float = float(result.get("time", 0.0))
	var m := int(t) / 60
	var s := fmod(t, 60.0)
	results_label.text = "FINISHED — Alpine Rush\nTime  %d:%05.2f\nTricks  %d\n\nA / Enter — Menu" % [
		m, s, int(result.get("trick_score", 0))
	]


func _unhandled_input(event: InputEvent) -> void:
	if results_panel.visible and event.is_action_pressed("ui_accept"):
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
