extends CanvasLayer
## Dialogue window with a typewriter effect.
## Opens on Events.dialogue_requested. Advance with a click/tap anywhere on
## screen, or with E / Space / Enter. While open, GameState.in_dialogue is true.
## Events.dialogue_choice_requested adds answer buttons after the last line
## (keys 1 / 2 also pick them); the answer is sent with dialogue_choice_made.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const CHARS_PER_SECOND := 50.0
const MAX_WIDTH := 860.0

var _lines := PackedStringArray()
var _index := 0
var _source: Node = null
var _visible_chars := 0.0
var _opened_frame := -1

var _blocker: Control
var _panel: PanelContainer
var _name_label: Label
var _text_label: Label
var _continue_label: Label
var _choice_row: HBoxContainer
var _choices := PackedStringArray()
var _time := 0.0


func _ready() -> void:
	layer = 10
	_build_ui()
	_blocker.visible = false
	Events.dialogue_requested.connect(open)
	Events.dialogue_choice_requested.connect(func(speaker: String, lines: PackedStringArray,
			choices: PackedStringArray, source: Node) -> void: open(speaker, lines, source, choices))
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()


func _build_ui() -> void:
	# Full-screen invisible blocker: catches taps so the player doesn't walk while talking.
	_blocker = Control.new()
	_blocker.name = "Blocker"
	_blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_blocker.gui_input.connect(_on_blocker_input)
	add_child(_blocker)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	var style := UIStyle.panel(Color(0.97, 0.91, 0.78, 0.97), UIStyle.GOLD_DARK, 14, 3)
	style.content_margin_left = 26
	style.content_margin_right = 26
	style.content_margin_top = 18
	style.content_margin_bottom = 16
	_panel.add_theme_stylebox_override("panel", style)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blocker.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(vbox)

	_name_label = UIStyle.make_label("", 22, Color("7a3b12"), 0)
	vbox.add_child(_name_label)

	_text_label = UIStyle.make_label("", 20, UIStyle.TEXT_DARK, 0)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.custom_minimum_size = Vector2(0, 84)
	_text_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	vbox.add_child(_text_label)

	_continue_label = UIStyle.make_label("", 14, Color("8a5a2a"), 0)
	_continue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vbox.add_child(_continue_label)

	_choice_row = HBoxContainer.new()
	_choice_row.alignment = BoxContainer.ALIGNMENT_END
	_choice_row.add_theme_constant_override("separation", 12)
	_choice_row.visible = false
	vbox.add_child(_choice_row)


func _update_layout() -> void:
	var view_width := get_viewport().get_visible_rect().size.x
	var width := minf(MAX_WIDTH, view_width - 32.0)
	_panel.offset_left = -width * 0.5
	_panel.offset_right = width * 0.5
	_panel.offset_top = -210
	_panel.offset_bottom = -20
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN


func open(speaker: String, lines: PackedStringArray, source: Node, choices: PackedStringArray = PackedStringArray()) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_choices = choices
	_choice_row.visible = false
	_index = 0
	_source = source
	_name_label.text = speaker
	_opened_frame = Engine.get_process_frames()
	GameState.in_dialogue = true
	_blocker.visible = true
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(1, 0.9)
	_panel.pivot_offset = Vector2(_panel.size.x * 0.5, _panel.size.y)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_panel, "modulate:a", 1.0, 0.18)
	tween.tween_property(_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_show_line()
	Events.dialogue_started.emit()


## Picks an answer button (only once the last line is fully shown).
func choose(index: int) -> void:
	if not is_open() or _choices.is_empty() or not _choice_row.visible:
		return
	if index < 0 or index >= _choices.size():
		return
	var source := _source
	_choices = PackedStringArray()
	Events.dialogue_choice_made.emit(source, index)
	close()


func _show_choices() -> void:
	for child in _choice_row.get_children():
		child.queue_free()
	for i in _choices.size():
		var button := UIStyle.make_button("%d  %s" % [i + 1, _choices[i]], i == 0, 18, Vector2(190, 46))
		button.pressed.connect(choose.bind(i))
		_choice_row.add_child(button)
	_choice_row.visible = true


func has_choices() -> bool:
	return not _choices.is_empty()


func close() -> void:
	_choice_row.visible = false
	_blocker.visible = false
	GameState.in_dialogue = false
	var source := _source
	_source = null
	Events.dialogue_finished.emit(source)


func is_open() -> bool:
	return _blocker.visible


func _show_line() -> void:
	_text_label.text = _lines[_index]
	_text_label.visible_characters = 0
	_visible_chars = 0.0
	_continue_label.text = ""


func _is_typing() -> bool:
	return _text_label.visible_characters >= 0 and _text_label.visible_characters < _text_label.text.length()


func _advance() -> void:
	# Ignore the same input that opened the window.
	if Engine.get_process_frames() == _opened_frame:
		return
	if _is_typing():
		_text_label.visible_characters = -1
		return
	if _index >= _lines.size() - 1 and has_choices():
		return  # an answer button must be picked
	_index += 1
	if _index >= _lines.size():
		close()
	else:
		_show_line()


func _process(delta: float) -> void:
	if not is_open():
		return
	_time += delta
	if _is_typing():
		_visible_chars += CHARS_PER_SECOND * delta
		_text_label.visible_characters = int(_visible_chars)
	else:
		var last := _index >= _lines.size() - 1
		if last and has_choices():
			_continue_label.text = ""
			if not _choice_row.visible:
				_show_choices()
			return
		var hint := "Lukk" if last else "Fortsett"
		_continue_label.text = ("%s  >" % hint) if fmod(_time, 1.0) < 0.7 else ("%s   " % hint)


func _on_blocker_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		_blocker.accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	if _choice_row.visible and event is InputEventKey and event.pressed and not event.is_echo():
		var index: int = (event as InputEventKey).keycode - KEY_1
		if index >= 0 and index < _choices.size():
			choose(index)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("interact") and not event.is_echo():
		_advance()
		get_viewport().set_input_as_handled()
