extends Control
## Title screen with pipeline art: logo, key art, character cards.

@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var character_name: Label = %CharacterName
@onready var character_tag: Label = %CharacterTag
@onready var stats_label: Label = %StatsLabel
@onready var preview: ColorRect = %PreviewColor
@onready var start_button: Button = %StartButton
@onready var left_btn: Button = %LeftBtn
@onready var right_btn: Button = %RightBtn
@onready var quit_button: Button = %QuitButton

var _ids: Array = []
var _index: int = 0
var _card_rect: TextureRect
var _bg_rect: TextureRect
var _logo_rect: TextureRect


func _ready() -> void:
	_ids = GameState.character_ids()
	for i in _ids.size():
		if _ids[i] == GameState.selected_character_id:
			_index = i
			break
	_setup_art()
	_refresh()
	start_button.pressed.connect(_on_start)
	left_btn.pressed.connect(func(): _cycle(-1))
	right_btn.pressed.connect(func(): _cycle(1))
	quit_button.pressed.connect(func(): get_tree().quit())
	left_btn.grab_focus()
	if title_label:
		title_label.text = "ItsTricky"
	if subtitle_label:
		subtitle_label.text = "Carve hard. Grab everything. Boost is earned in the air."
	var help := get_node_or_null("Margin/VBox/Help") as Label
	if help:
		help.text = Controls.help_gamepad() + "\n" + Controls.help_keyboard()


func _setup_art() -> void:
	# Full-bleed key art behind UI
	_bg_rect = TextureRect.new()
	_bg_rect.name = "KeyArtBG"
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key: Texture2D = ArtLibrary.tex(ArtLibrary.PATH_KEYART)
	if key:
		_bg_rect.texture = key
	else:
		_bg_rect.modulate = Color(0.08, 0.05, 0.14)
	add_child(_bg_rect)
	move_child(_bg_rect, 0)

	# Darken for readability
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.02, 0.1, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	move_child(dim, 1)

	# Logo mark
	_logo_rect = TextureRect.new()
	_logo_rect.custom_minimum_size = Vector2(96, 96)
	_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var logo: Texture2D = ArtLibrary.tex(ArtLibrary.PATH_LOGO)
	if logo:
		_logo_rect.texture = logo
	if title_label and title_label.get_parent():
		title_label.get_parent().add_child(_logo_rect)
		title_label.get_parent().move_child(_logo_rect, 0)

	# Character art preview replaces flat color swatch
	if preview:
		preview.color = Color(0, 0, 0, 0.35)
		_card_rect = TextureRect.new()
		_card_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_card_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_card_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_card_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview.add_child(_card_rect)
		preview.custom_minimum_size = Vector2(0, 280)


func _cycle(dir: int) -> void:
	_index = wrapi(_index + dir, 0, _ids.size())
	GameState.select_character(_ids[_index])
	_refresh()


func _refresh() -> void:
	var c: Dictionary = GameState.get_character()
	character_name.text = str(c.get("display_name", "?"))
	character_name.modulate = c.get("color", Color.WHITE)
	character_tag.text = str(c.get("tagline", ""))
	if preview:
		preview.color = Color(c.get("color", Color.WHITE)).darkened(0.7)
		preview.color.a = 0.4
	if _card_rect:
		_card_rect.texture = ArtLibrary.character_card(c.get("id", &"kai"))
	stats_label.text = "SPD %d   EDGE %d   AIR %d\nTRICK %d   BOOST %d\nPeak: %s" % [
		int(c.get("speed", 3)),
		int(c.get("edge", 3)),
		int(c.get("air", 3)),
		int(c.get("tricks", 3)),
		int(c.get("boost", 3)),
		str(c.get("peak_name", "Peak")),
	]


func _on_start() -> void:
	get_tree().change_scene_to_file("res://scenes/race.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("steer_left") or event.is_action_pressed("ui_left"):
		_cycle(-1)
	elif event.is_action_pressed("steer_right") or event.is_action_pressed("ui_right"):
		_cycle(1)
