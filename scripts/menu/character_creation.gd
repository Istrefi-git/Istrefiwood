extends Node3D
## Character creation screen: choose one of the classes, see its 3D preview,
## description, strengths, weaknesses and starting stats, enter a name and
## press "Opprett karakter". Everything shown comes from the class resources,
## so new classes appear here automatically.

const MenuStage := preload("res://scripts/menu/menu_stage.gd")
const UIStyle := preload("res://scripts/ui/ui_style.gd")
const ClassRegistry := preload("res://scripts/data/class_registry.gd")

const GAME_SCENE := "res://scenes/main.tscn"
const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NAME_MIN := 2
const NAME_MAX := 16

## [label, property, colour]
const STAT_ROWS := [
	["Helse", "max_health", Color("d6413a")],
	["Mana", "max_mana", Color("3f7fe0")],
	["Angrep", "attack", Color("e8892c")],
	["Forsvar", "defense", Color("8fa3b8")],
	["Hastighet", "speed", Color("5cc26a")],
]

var _stage: Node3D
var _ui: Control
var _classes: Array[Resource] = []
var _selected: Resource = null
var _cards: Array[Button] = []
var _name_edit: LineEdit
var _name_error: Label
var _create_button: Button
var _name_is_suggestion := true
var _creating := false

# Info panel widgets.
var _info_name: Label
var _info_epithet: Label
var _info_description: Label
var _stat_bars: Array[ProgressBar] = []
var _stat_values: Array[Label] = []
var _strengths_box: VBoxContainer
var _weaknesses_box: VBoxContainer
var _weapon_label: Label
var _ability_name: Label
var _ability_desc: Label
var _name_regex := RegEx.new()


func _ready() -> void:
	GameState.in_dialogue = false
	_name_regex.compile("^[\\p{L}][\\p{L} '\\-]*$")
	_classes = ClassRegistry.get_all()
	_stage = Node3D.new()
	_stage.set_script(MenuStage)
	add_child(_stage)
	_stage.set("camera_distance", 7.4)
	_stage.set("focus_height", 1.62)
	_build_ui()
	_select_class(0)


func _unhandled_input(event: InputEvent) -> void:
	if _creating or not (event is InputEventKey) or not event.pressed or event.is_echo():
		return
	# While typing a name, the keys belong to the text field (digits and
	# arrows used to switch class and made typing impossible).
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or (_name_edit != null and _name_edit.has_focus()):
		return
	var index := _classes.find(_selected)
	match event.physical_keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			var n: int = event.physical_keycode - KEY_1
			if n < _classes.size():
				_select_class(n)
		KEY_LEFT, KEY_UP:
			_select_class((index - 1 + _classes.size()) % _classes.size())
		KEY_RIGHT, KEY_DOWN:
			_select_class((index + 1) % _classes.size())
		_:
			return
	get_viewport().set_input_as_handled()


# -----------------------------------------------------------------------------
# UI construction
# -----------------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)

	var compact: bool = ScreenScale.compact
	var title := UIStyle.make_label("Skap din helt", 30 if compact else 40, UIStyle.PARCHMENT, 10)
	title.add_theme_color_override("font_outline_color", Color("3a2410"))
	title.anchor_left = 0.5
	title.anchor_right = 0.5
	title.offset_left = -300
	title.offset_right = 300
	title.offset_top = 8 if compact else 16
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(title)
	var hint := UIStyle.make_label("Velg en klasse og gi helten din et navn", 16, UIStyle.GOLD, 5)
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.offset_left = -300
	hint.offset_right = 300
	hint.offset_top = 66
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.visible = not compact
	_ui.add_child(hint)

	var back := UIStyle.make_button("Tilbake", false, 17, Vector2(120, 42))
	back.position = Vector2(10, 10) if compact else Vector2(20, 20)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	_ui.add_child(back)

	_build_class_cards()
	_build_info_panel()
	_build_name_panel()


func _build_class_cards() -> void:
	var column := VBoxContainer.new()
	var compact: bool = ScreenScale.compact
	var card_size := Vector2(270, 84) if compact else Vector2(300, 96)
	column.position = Vector2(10, 62) if compact else Vector2(20, 104)
	column.custom_minimum_size = Vector2(card_size.x, 0)
	column.add_theme_constant_override("separation", 6 if compact else 10)
	_ui.add_child(column)
	for i in _classes.size():
		var cls := _classes[i]
		var card := Button.new()
		card.custom_minimum_size = card_size
		card.focus_mode = Control.FOCUS_NONE
		card.toggle_mode = false
		card.pressed.connect(_select_class.bind(i))
		column.add_child(card)
		_cards.append(card)

		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 14
		row.offset_right = -10
		row.add_theme_constant_override("separation", 14)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)

		var emblem := Panel.new()
		emblem.custom_minimum_size = Vector2(58, 58)
		emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		emblem.add_theme_stylebox_override("panel", UIStyle.panel(cls.primary_color.darkened(0.1), cls.aura_color, 29, 3))
		emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(emblem)
		var letter := UIStyle.make_label(cls.display_name.substr(0, 1), 28, Color.WHITE, 6)
		letter.set_anchors_preset(Control.PRESET_FULL_RECT)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		emblem.add_child(letter)

		var texts := VBoxContainer.new()
		texts.alignment = BoxContainer.ALIGNMENT_CENTER
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.add_theme_constant_override("separation", 0)
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(texts)
		texts.add_child(UIStyle.make_label(cls.display_name, 23, UIStyle.PARCHMENT, 4))
		texts.add_child(UIStyle.make_label(cls.epithet, 14, cls.aura_color.lightened(0.2), 3))
		texts.add_child(UIStyle.make_label("Helse %d   Mana %d" % [cls.max_health, cls.max_mana], 13, Color(1, 1, 1, 0.75), 3))


func _build_info_panel() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	var compact: bool = ScreenScale.compact
	panel.offset_left = -360 if compact else -400
	panel.offset_right = -10 if compact else -20
	panel.offset_top = 62 if compact else 104
	panel.offset_bottom = -10 if compact else -20
	var style := UIStyle.panel(Color(0.1, 0.08, 0.07, 0.88))
	style.content_margin_left = 16 if compact else 20
	style.content_margin_right = 16 if compact else 20
	style.content_margin_top = 10 if compact else 16
	style.content_margin_bottom = 10 if compact else 16
	panel.add_theme_stylebox_override("panel", style)
	_ui.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	scroll.add_child(box)

	_info_name = UIStyle.make_label("", 30, UIStyle.PARCHMENT, 6)
	box.add_child(_info_name)
	_info_epithet = UIStyle.make_label("", 16, UIStyle.GOLD, 3)
	box.add_child(_info_epithet)
	_info_description = UIStyle.make_label("", 14, Color(1, 1, 1, 0.88), 2)
	_info_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_description.custom_minimum_size = Vector2(300 if compact else 320, 0)
	box.add_child(_info_description)

	box.add_child(_section_heading("Startstatistikk"))
	for row_def: Array in STAT_ROWS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		var label := UIStyle.make_label(row_def[0], 15, UIStyle.PARCHMENT, 3)
		label.custom_minimum_size = Vector2(86, 0)
		row.add_child(label)
		var bar := UIStyle.make_bar(row_def[2], 14)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.max_value = ClassRegistry.max_stat(row_def[1])
		row.add_child(bar)
		_stat_bars.append(bar)
		var value := UIStyle.make_label("", 15, Color.WHITE, 3)
		value.custom_minimum_size = Vector2(40, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		_stat_values.append(value)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	box.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	left.add_child(_section_heading("Styrker"))
	_strengths_box = VBoxContainer.new()
	_strengths_box.add_theme_constant_override("separation", 0)
	left.add_child(_strengths_box)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	right.add_child(_section_heading("Svakheter"))
	_weaknesses_box = VBoxContainer.new()
	_weaknesses_box.add_theme_constant_override("separation", 0)
	right.add_child(_weaknesses_box)

	box.add_child(_section_heading("Utstyr og evne"))
	_weapon_label = UIStyle.make_label("", 15, UIStyle.PARCHMENT, 2)
	box.add_child(_weapon_label)
	_ability_name = UIStyle.make_label("", 16, UIStyle.GOLD, 3)
	box.add_child(_ability_name)
	_ability_desc = UIStyle.make_label("", 13, Color(1, 1, 1, 0.8), 2)
	_ability_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability_desc.custom_minimum_size = Vector2(300 if ScreenScale.compact else 320, 0)
	box.add_child(_ability_desc)


func _section_heading(text: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 3)
	box.add_child(spacer)
	box.add_child(UIStyle.make_label(text.to_upper(), 13, UIStyle.GOLD.darkened(0.1), 2))
	var line := ColorRect.new()
	line.color = Color(UIStyle.GOLD, 0.35)
	line.custom_minimum_size = Vector2(0, 1)
	box.add_child(line)
	return box


func _build_name_panel() -> void:
	var panel := PanelContainer.new()
	var compact: bool = ScreenScale.compact
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	if compact:
		# Fill the gap between the class list and the info panel.
		panel.anchor_left = 0.0
		panel.anchor_right = 1.0
		panel.offset_left = 290
		panel.offset_right = -370
		panel.offset_top = -150
		panel.offset_bottom = -10
	else:
		panel.anchor_left = 0.5
		panel.anchor_right = 0.5
		panel.offset_left = -225
		panel.offset_right = 225
		panel.offset_top = -170
		panel.offset_bottom = -20
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var style := UIStyle.panel(Color(0.1, 0.08, 0.07, 0.9))
	style.content_margin_left = 18
	style.content_margin_right = 18
	panel.add_theme_stylebox_override("panel", style)
	_ui.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(UIStyle.make_label("Karakternavn", 15, UIStyle.GOLD, 3))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_name_edit = LineEdit.new()
	_name_edit.max_length = NAME_MAX
	_name_edit.placeholder_text = "Skriv inn et navn"
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size = Vector2(0, 42)
	_name_edit.add_theme_font_size_override("font_size", 20)
	_name_edit.add_theme_color_override("font_color", UIStyle.TEXT_DARK)
	_name_edit.add_theme_color_override("font_placeholder_color", Color(0.3, 0.22, 0.15, 0.5))
	_name_edit.add_theme_color_override("caret_color", UIStyle.TEXT_DARK)
	var edit_style := UIStyle.panel(UIStyle.PARCHMENT, UIStyle.GOLD_DARK, 8, 2)
	edit_style.content_margin_top = 4
	edit_style.content_margin_bottom = 4
	_name_edit.add_theme_stylebox_override("normal", edit_style)
	var focus_style := edit_style.duplicate() as StyleBoxFlat
	focus_style.border_color = UIStyle.GOLD
	_name_edit.add_theme_stylebox_override("focus", focus_style)
	_name_edit.virtual_keyboard_enabled = true
	_name_edit.context_menu_enabled = false
	_name_edit.select_all_on_focus = false
	_name_edit.text_changed.connect(_on_name_changed)
	_name_edit.text_submitted.connect(func(_t: String) -> void: _on_create_pressed())
	row.add_child(_name_edit)
	var dice := UIStyle.make_button("Tilfeldig", false, 15, Vector2(96, 42))
	dice.pressed.connect(_suggest_name)
	row.add_child(dice)

	_name_error = UIStyle.make_label("", 13, Color("ff8a7a"), 2)
	_name_error.custom_minimum_size = Vector2(0, 16)
	box.add_child(_name_error)
	_create_button = UIStyle.make_button("Opprett karakter", true, 22, Vector2(0, 46 if compact else 52))
	_create_button.pressed.connect(_on_create_pressed)
	box.add_child(_create_button)


# -----------------------------------------------------------------------------
# Behaviour
# -----------------------------------------------------------------------------

func _select_class(index: int) -> void:
	var cls := _classes[index]
	if cls == _selected:
		return
	_selected = cls
	_stage.call("show_class", cls)
	_update_cards()
	_update_info()
	if _name_is_suggestion:
		_suggest_name()


func _update_cards() -> void:
	for i in _cards.size():
		var cls := _classes[i]
		var selected := cls == _selected
		var card := _cards[i]
		var normal := UIStyle.panel(Color(0.1, 0.08, 0.07, 0.82), UIStyle.GOLD_DARK.darkened(0.2), 14, 2)
		var hover := UIStyle.panel(Color(0.16, 0.12, 0.1, 0.9), UIStyle.GOLD_DARK, 14, 2)
		if selected:
			normal = UIStyle.panel(Color(0.22, 0.16, 0.11, 0.95), cls.aura_color, 14, 3)
			normal.shadow_color = Color(cls.aura_color, 0.45)
			normal.shadow_size = 12
			normal.shadow_offset = Vector2.ZERO
			hover = normal
		card.add_theme_stylebox_override("normal", normal)
		card.add_theme_stylebox_override("hover", hover)
		card.add_theme_stylebox_override("pressed", normal)
		var target := Vector2(1.04, 1.04) if selected else Vector2.ONE
		card.pivot_offset = card.custom_minimum_size * 0.5
		create_tween().tween_property(card, "scale", target, 0.15)


func _update_info() -> void:
	var cls := _selected
	_info_name.text = cls.display_name
	_info_name.add_theme_color_override("font_color", cls.aura_color.lightened(0.35))
	_info_epithet.text = cls.epithet
	_info_description.text = cls.description
	for i in STAT_ROWS.size():
		var value: int = cls.get(STAT_ROWS[i][1])
		_stat_values[i].text = str(value)
		create_tween().tween_property(_stat_bars[i], "value", float(value), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_fill_list(_strengths_box, cls.strengths, "+ ", Color("9be38f"))
	_fill_list(_weaknesses_box, cls.weaknesses, "- ", Color("ff9c8a"))
	_weapon_label.text = "Våpen: %s" % cls.weapon_name
	_ability_name.text = "Spesialevne: %s" % cls.ability_name
	_ability_desc.text = cls.ability_description


func _fill_list(box: VBoxContainer, items: PackedStringArray, prefix: String, color: Color) -> void:
	for child in box.get_children():
		child.queue_free()
	for item in items:
		var label := UIStyle.make_label(prefix + item, 14, color, 2)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(140 if ScreenScale.compact else 150, 0)
		box.add_child(label)


func _suggest_name() -> void:
	var names: PackedStringArray = _selected.suggested_names
	if names.is_empty():
		return
	var pick := names[randi() % names.size()]
	if names.size() > 1:
		while pick == _name_edit.text:
			pick = names[randi() % names.size()]
	_name_edit.text = pick
	_name_is_suggestion = true
	_name_error.text = ""


func _on_name_changed(_text: String) -> void:
	_name_is_suggestion = false
	_name_error.text = ""


## Returns an error message, or "" if the name is valid.
func _validate_name(character_name: String) -> String:
	if character_name.length() < NAME_MIN or character_name.length() > NAME_MAX:
		return "Navnet må være mellom %d og %d tegn." % [NAME_MIN, NAME_MAX]
	if _name_regex.search(character_name) == null:
		return "Navnet kan bare inneholde bokstaver, mellomrom og bindestrek."
	return ""


func _on_create_pressed() -> void:
	if _creating:
		return
	var character_name := _name_edit.text.strip_edges()
	while character_name.contains("  "):
		character_name = character_name.replace("  ", " ")
	var error := _validate_name(character_name)
	if error != "":
		_name_error.text = error
		var tween := create_tween()
		var base_x := _name_edit.position.x
		for offset: float in [6.0, -6.0, 4.0, -4.0, 0.0]:
			tween.tween_property(_name_edit, "position:x", base_x + offset, 0.04)
		return
	_creating = true
	_create_button.disabled = true
	GameState.start_new_character(character_name, _selected.id)
	_ui.add_child(UIStyle.make_loading_overlay("%s drar til Greenvale ..." % character_name))
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(GAME_SCENE)
