extends Node3D
## Main menu: continue the saved adventure or start a new game.
## Starting a new game when a save exists asks for confirmation first; the
## old save is only replaced once the new character is actually created.

const MenuStage := preload("res://scripts/menu/menu_stage.gd")
const UIStyle := preload("res://scripts/ui/ui_style.gd")
const ClassRegistry := preload("res://scripts/data/class_registry.gd")

const GAME_SCENE := "res://scenes/main.tscn"
const CREATION_SCENE := "res://scenes/menu/character_creation.tscn"
const SHOWCASE_INTERVAL := 4.0

var _stage: Node3D
var _ui: Control
var _confirm: Control
var _summary: Dictionary = {}
var _showcase_index := 0
var _showcase_timer := 0.0


func _ready() -> void:
	GameState.in_dialogue = false
	_stage = Node3D.new()
	_stage.set_script(MenuStage)
	add_child(_stage)
	_stage.set("camera_distance", 7.7)
	_stage.set("focus_height", 1.4)
	_summary = GameState.get_save_summary()
	if _summary.is_empty():
		_stage.call("show_class", ClassRegistry.get_all()[0], false)
	else:
		_stage.call("show_class", ClassRegistry.find_or_default(_summary["class_id"]), false)
	_build_ui()


func _process(delta: float) -> void:
	# Without a save, cycle through the classes as a showcase.
	if not _summary.is_empty():
		return
	_showcase_timer += delta
	if _showcase_timer >= SHOWCASE_INTERVAL:
		_showcase_timer = 0.0
		var classes := ClassRegistry.get_all()
		_showcase_index = (_showcase_index + 1) % classes.size()
		_stage.call("show_class", classes[_showcase_index])


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)

	var compact: bool = ScreenScale.compact
	# Title.
	var title_box := VBoxContainer.new()
	title_box.anchor_left = 0.5
	title_box.anchor_right = 0.5
	title_box.offset_left = -400
	title_box.offset_right = 400
	title_box.offset_top = 6 if compact else 28
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(title_box)
	var title := UIStyle.make_label("EVERFALL", 56 if compact else 78, Color("f6e7c8"), 14)
	title.add_theme_color_override("font_outline_color", Color("3a2410"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(title)
	var subtitle := UIStyle.make_label("~ der bladene aldri slutter å falle ~", 20, UIStyle.GOLD, 6)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(subtitle)

	# Buttons at the bottom.
	var menu := VBoxContainer.new()
	menu.anchor_left = 0.5
	menu.anchor_right = 0.5
	menu.anchor_top = 1.0
	menu.anchor_bottom = 1.0
	menu.offset_left = -190
	menu.offset_right = 190
	menu.offset_top = -230
	menu.offset_bottom = -14 if compact else -30
	menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	menu.alignment = BoxContainer.ALIGNMENT_END
	menu.add_theme_constant_override("separation", 8 if compact else 12)
	_ui.add_child(menu)

	if not _summary.is_empty():
		var info := UIStyle.make_label("%s  -  %s, nivå %d" % [_summary["name"], _summary["class_name"], _summary["level"]],
			18, UIStyle.PARCHMENT, 5)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		menu.add_child(info)
		var cont := UIStyle.make_button("Fortsett eventyret", true, 24, Vector2(340, 54) if compact else Vector2(380, 62))
		cont.pressed.connect(_on_continue)
		menu.add_child(cont)
		var new_game := UIStyle.make_button("Nytt spill", false, 20, Vector2(340, 46) if compact else Vector2(380, 52))
		new_game.pressed.connect(_on_new_game)
		menu.add_child(new_game)
	else:
		var start := UIStyle.make_button("Nytt spill", true, 26, Vector2(340, 56) if compact else Vector2(380, 66))
		start.pressed.connect(_on_new_game)
		menu.add_child(start)

	var version := UIStyle.make_label("Prototype %s" % ProjectSettings.get_setting("application/config/version", ""), 13, Color(1, 1, 1, 0.6), 3)
	version.anchor_left = 1.0
	version.anchor_right = 1.0
	version.anchor_top = 1.0
	version.anchor_bottom = 1.0
	version.offset_left = -200
	version.offset_right = -16
	version.offset_top = -30
	version.offset_bottom = -10
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ui.add_child(version)


func _on_continue() -> void:
	if not GameState.load_saved_game():
		_summary = {}
		get_tree().reload_current_scene()
		return
	var area: Resource = preload("res://scripts/data/area_registry.gd").find(GameState.current_area)
	_go_to(GameState.location_scene(), "Laster %s ..." % (str(area.display_name) if area else "Greenvale"))


func _on_new_game() -> void:
	if _summary.is_empty():
		_go_to(CREATION_SCENE, "")
	else:
		_show_confirm()


func _show_confirm() -> void:
	if _confirm:
		return
	_confirm = ColorRect.new()
	(_confirm as ColorRect).color = Color(0, 0, 0, 0.6)
	_confirm.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.add_child(_confirm)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.add_child(center)
	var panel := PanelContainer.new()
	var style := UIStyle.panel()
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var heading := UIStyle.make_label("Starte et nytt spill?", 26, UIStyle.GOLD, 5)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	var text := UIStyle.make_label(
		"Du har allerede en lagret karakter: %s (%s, nivå %d).\n\nNår du oppretter en ny karakter, blir den lagrede karakteren erstattet. En sikkerhetskopi av den gamle lagringen tas vare på. Hvis du går tilbake uten å opprette en ny karakter, beholdes den gamle." \
			% [_summary["name"], _summary["class_name"], _summary["level"]], 17, UIStyle.PARCHMENT, 3)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(500, 0)
	box.add_child(text)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	var cancel := UIStyle.make_button("Avbryt", false, 20, Vector2(200, 52))
	cancel.pressed.connect(func() -> void:
		_confirm.queue_free()
		_confirm = null)
	buttons.add_child(cancel)
	var ok := UIStyle.make_button("Ja, nytt spill", true, 20, Vector2(200, 52))
	ok.pressed.connect(func() -> void: _go_to(CREATION_SCENE, ""))
	buttons.add_child(ok)


func _go_to(scene: String, loading_text: String) -> void:
	if loading_text != "":
		_ui.add_child(UIStyle.make_loading_overlay(loading_text))
		# Let the overlay render before the (blocking) scene load.
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().change_scene_to_file(scene)
