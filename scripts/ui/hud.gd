extends CanvasLayer
## In-game HUD: character panel (name, level, health, XP), contextual Talk
## button, location banner, control hints and short notifications.
## Layout uses anchors so it adapts to any screen size / aspect ratio.

const UIStyle := preload("res://scripts/ui/ui_style.gd")

var _name_label: Label
var _title_label: Label
var _level_label: Label
var _hp_bar: ProgressBar
var _hp_text: Label
var _xp_bar: ProgressBar
var _xp_text: Label
var _talk_box: VBoxContainer
var _talk_hint: Label
var _talk_button: Button
var _toasts: VBoxContainer
var _banner: Control
var _hp_tween: Tween
var _xp_tween: Tween


func _ready() -> void:
	layer = 5
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_character_panel(root)
	_build_talk_button(root)
	_build_toasts(root)
	_build_controls_hint(root)
	_build_location_banner(root)

	GameState.stats_changed.connect(_refresh)
	Events.interactable_changed.connect(_on_interactable_changed)
	Events.notification_requested.connect(show_toast)
	Events.dialogue_started.connect(func() -> void: _talk_box.visible = false)
	Events.dialogue_finished.connect(func(_source: Node) -> void: _talk_box.visible = _talk_hint.text != "")
	_refresh(false)


# -----------------------------------------------------------------------------
# Character panel
# -----------------------------------------------------------------------------

func _build_character_panel(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.name = "CharacterPanel"
	panel.add_theme_stylebox_override("panel", UIStyle.panel())
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(330, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)

	# Round portrait with the hero's initial and a level badge.
	var portrait := Panel.new()
	portrait.custom_minimum_size = Vector2(68, 68)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var portrait_style := UIStyle.panel(Color("2f8f83"), UIStyle.GOLD, 34, 3)
	portrait.add_theme_stylebox_override("panel", portrait_style)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)
	var initial := UIStyle.make_label(GameState.player_name.substr(0, 1), 34, UIStyle.PARCHMENT, 6)
	initial.set_anchors_preset(Control.PRESET_FULL_RECT)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait.add_child(initial)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", UIStyle.panel(Color("6b2a1a"), UIStyle.GOLD, 12, 2))
	badge.position = Vector2(40, 46)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.add_child(badge)
	_level_label = UIStyle.make_label("1", 14, UIStyle.PARCHMENT, 3)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(_level_label)
	var badge_style := badge.get_theme_stylebox("panel") as StyleBoxFlat
	badge_style.content_margin_left = 7
	badge_style.content_margin_right = 7
	badge_style.content_margin_top = 0
	badge_style.content_margin_bottom = 0

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	var name_row := HBoxContainer.new()
	info.add_child(name_row)
	_name_label = UIStyle.make_label(GameState.player_name, 22, UIStyle.PARCHMENT, 5)
	name_row.add_child(_name_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(spacer)
	_title_label = UIStyle.make_label("", 13, UIStyle.GOLD, 3)
	_title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(_title_label)

	var hp := _make_stat_row("HP", UIStyle.HP_COLOR)
	info.add_child(hp[0])
	_hp_bar = hp[1]
	_hp_text = hp[2]
	var xp := _make_stat_row("XP", UIStyle.XP_COLOR)
	info.add_child(xp[0])
	_xp_bar = xp[1]
	_xp_text = xp[2]


## Returns [row, bar, value_label].
func _make_stat_row(tag: String, color: Color) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var tag_label := UIStyle.make_label(tag, 13, color, 3)
	tag_label.custom_minimum_size = Vector2(24, 0)
	row.add_child(tag_label)
	var bar := UIStyle.make_bar(color)
	row.add_child(bar)
	var value := UIStyle.make_label("", 12, Color.WHITE, 3)
	value.set_anchors_preset(Control.PRESET_FULL_RECT)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(value)
	return [row, bar, value]


func _refresh(animate: bool = true) -> void:
	_name_label.text = GameState.player_name
	_title_label.text = GameState.player_title
	_level_label.text = "Nv %d" % GameState.level
	_hp_bar.max_value = GameState.max_health
	_xp_bar.max_value = GameState.xp_to_next_level
	_hp_text.text = "%d / %d" % [GameState.health, GameState.max_health]
	_xp_text.text = "%d / %d" % [GameState.xp, GameState.xp_to_next_level]
	if animate:
		if _hp_tween:
			_hp_tween.kill()
		if _xp_tween:
			_xp_tween.kill()
		_hp_tween = create_tween()
		_hp_tween.tween_property(_hp_bar, "value", float(GameState.health), 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_xp_tween = create_tween()
		_xp_tween.tween_property(_xp_bar, "value", float(GameState.xp), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_hp_bar.value = GameState.health
		_xp_bar.value = GameState.xp


# -----------------------------------------------------------------------------
# Talk button (mainly for touch screens; E / Space also works on PC)
# -----------------------------------------------------------------------------

func _build_talk_button(root: Control) -> void:
	_talk_box = VBoxContainer.new()
	_talk_box.name = "TalkBox"
	_talk_box.anchor_left = 1.0
	_talk_box.anchor_right = 1.0
	_talk_box.anchor_top = 1.0
	_talk_box.anchor_bottom = 1.0
	_talk_box.offset_left = -240
	_talk_box.offset_right = -24
	_talk_box.offset_top = -150
	_talk_box.offset_bottom = -24
	_talk_box.alignment = BoxContainer.ALIGNMENT_END
	_talk_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk_box.visible = false
	root.add_child(_talk_box)

	_talk_hint = UIStyle.make_label("", 16, UIStyle.PARCHMENT, 5)
	_talk_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_talk_box.add_child(_talk_hint)

	_talk_button = Button.new()
	_talk_button.text = "SNAKK"
	_talk_button.custom_minimum_size = Vector2(216, 72)
	_talk_button.focus_mode = Control.FOCUS_NONE
	_talk_button.add_theme_font_size_override("font_size", 28)
	_talk_button.add_theme_color_override("font_color", UIStyle.TEXT_DARK)
	_talk_button.add_theme_color_override("font_hover_color", UIStyle.TEXT_DARK)
	_talk_button.add_theme_color_override("font_pressed_color", UIStyle.TEXT_DARK)
	_talk_button.add_theme_stylebox_override("normal", UIStyle.panel(UIStyle.GOLD, Color("fff2c4"), 36, 3))
	_talk_button.add_theme_stylebox_override("hover", UIStyle.panel(UIStyle.GOLD.lightened(0.15), Color.WHITE, 36, 3))
	_talk_button.add_theme_stylebox_override("pressed", UIStyle.panel(UIStyle.GOLD_DARK, Color("fff2c4"), 36, 3))
	_talk_button.pressed.connect(func() -> void: Events.interact_button_pressed.emit())
	_talk_box.add_child(_talk_button)


func _on_interactable_changed(interactable: Node) -> void:
	if interactable == null:
		_talk_hint.text = ""
		_talk_box.visible = false
		return
	var label: String = interactable.get("display_name") if "display_name" in interactable else "Snakk"
	var key_hint := "" if _is_touch() else "  [E]"
	_talk_hint.text = label + key_hint
	_talk_box.visible = not GameState.in_dialogue
	_talk_box.scale = Vector2(0.85, 0.85)
	_talk_box.pivot_offset = Vector2(216, 126)
	create_tween().tween_property(_talk_box, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# -----------------------------------------------------------------------------
# Notifications, hints and banner
# -----------------------------------------------------------------------------

func _build_toasts(root: Control) -> void:
	_toasts = VBoxContainer.new()
	_toasts.anchor_left = 0.5
	_toasts.anchor_right = 0.5
	_toasts.offset_left = -260
	_toasts.offset_right = 260
	_toasts.offset_top = 150
	_toasts.offset_bottom = 300
	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toasts)


func show_toast(text: String) -> void:
	var label := UIStyle.make_label(text, 24, UIStyle.XP_COLOR.lightened(0.3), 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.modulate.a = 0.0
	_toasts.add_child(label)
	var tween := create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 0.25)
	tween.tween_interval(2.2)
	tween.tween_property(label, "modulate:a", 0.0, 0.6)
	tween.tween_callback(label.queue_free)


func _build_controls_hint(root: Control) -> void:
	var text := "Trykk på bakken for å gå  -  Trykk på en landsbyboer for å snakke" if _is_touch() \
		else "WASD / piltaster: Gå    Klikk: Gå dit    E / Mellomrom: Snakk    Musehjul: Zoom"
	var hint := UIStyle.make_label(text, 14, Color(1, 1, 1, 0.85), 4)
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 18
	hint.offset_top = -36
	hint.offset_right = 900
	hint.offset_bottom = -12
	root.add_child(hint)


func _build_location_banner(root: Control) -> void:
	_banner = VBoxContainer.new()
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.offset_left = -300
	_banner.offset_right = 300
	_banner.offset_top = 40
	_banner.offset_bottom = 140
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_banner)
	var title := UIStyle.make_label("GREENVALE", 46, UIStyle.PARCHMENT, 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_child(title)
	var subtitle := UIStyle.make_label("~ en fredelig landsby under Hjertesteinen ~", 18, UIStyle.GOLD, 5)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_child(subtitle)
	_banner.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(0.6)
	tween.tween_property(_banner, "modulate:a", 1.0, 1.2)
	tween.tween_interval(3.0)
	tween.tween_property(_banner, "modulate:a", 0.0, 1.5)


func _is_touch() -> bool:
	return DisplayServer.is_touchscreen_available()
