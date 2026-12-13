extends CanvasLayer
## In-game HUD: character panel (name, level, health, XP), contextual Talk
## button, location banner, control hints and short notifications.
## Layout uses anchors so it adapts to any screen size / aspect ratio.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const Currency := preload("res://scripts/data/currency.gd")
const SkillChoicePanel := preload("res://scripts/ui/skill_choice_panel.gd")
const InventoryPanel := preload("res://scripts/ui/inventory_panel.gd")
const QuestLogPanel := preload("res://scripts/ui/quest_log_panel.gd")
const ShopPanel := preload("res://scripts/ui/shop_panel.gd")
const RewardPanel := preload("res://scripts/ui/reward_panel.gd")
const WorldMap := preload("res://scripts/ui/world_map.gd")
const QuestRegistry := preload("res://scripts/data/quest_registry.gd")
const QuestLog := preload("res://scripts/core/quest_log.gd")
const Tutorial := preload("res://scripts/core/tutorial.gd")
const TutorialState := preload("res://scripts/core/tutorial_state.gd")
## The tracker shows at most this many active quests.
const TRACKER_MAX := 3
const MENU_SCENE := "res://scenes/menu/main_menu.tscn"

var _portrait: Panel
var _initial: Label
var _name_label: Label
var _class_label: Label
var _level_label: Label
var _hp_bar: ProgressBar
var _hp_text: Label
var _mana_bar: ProgressBar
var _mana_text: Label
var _xp_bar: ProgressBar
var _xp_text: Label
var _potion_label: Label
var _gold_label: Label
var _tracker: VBoxContainer
var _window: CanvasLayer
var _menu: Control
var _talk_box: VBoxContainer
var _talk_hint: Label
var _talk_button: Button
var _toasts: VBoxContainer
var _banner: Control
var _tutorial: Node
var _tutorial_button: Button


func _ready() -> void:
	layer = 5
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_character_panel(root)
	_build_menu_button(root)
	_build_quest_tracker(root)
	_build_talk_button(root)
	_build_toasts(root)
	_build_controls_hint(root)
	_build_location_banner(root)
	_tutorial = Node.new()
	_tutorial.name = "Tutorial"
	_tutorial.set_script(Tutorial)
	add_child(_tutorial)
	_tutorial.call("setup", root)

	GameState.stats_changed.connect(_refresh)
	GameState.character_changed.connect(_refresh.bind(false))
	Events.interactable_changed.connect(_on_interactable_changed)
	Events.notification_requested.connect(show_toast)
	Events.dialogue_started.connect(func() -> void: _talk_box.visible = false)
	Events.dialogue_finished.connect(func(_source: Node) -> void: _talk_box.visible = _talk_hint.text != "")
	GameState.skill_choice_needed.connect(_on_skill_choice_needed)
	GameState.inventory_changed.connect(_refresh)
	GameState.quests_changed.connect(_refresh_tracker)
	Events.quest_reward_requested.connect(_show_reward)
	Events.shop_requested.connect(_open_shop)
	_refresh(false)
	_refresh_tracker()
	# A choice left open (e.g. the game was closed first, or an older save).
	if GameState.character != null and not GameState.character.pending_skills.is_empty():
		get_tree().create_timer(1.2).timeout.connect(_on_skill_choice_needed)


# -----------------------------------------------------------------------------
# Attack choice ("Mine angrep" and new attacks after a level-up)
# -----------------------------------------------------------------------------

var _skill_panel: CanvasLayer


func open_skill_panel(pending: bool) -> void:
	if is_instance_valid(_skill_panel) or GameState.character == null:
		return
	_skill_panel = CanvasLayer.new()
	_skill_panel.set_script(SkillChoicePanel)
	add_child(_skill_panel)
	if pending:
		_skill_panel.call("open_pending", GameState.character)
	else:
		_skill_panel.call("open_manage", GameState.character)


func _on_skill_choice_needed() -> void:
	if GameState.in_dialogue and not is_instance_valid(_window):
		# Wait until the conversation that gave the XP is over.
		await Events.dialogue_finished
		await get_tree().process_frame
	# ... and until a reward screen or other window is closed.
	while is_instance_valid(_window):
		await _window.closed
		await get_tree().process_frame
	if GameState.character != null and not GameState.character.pending_skills.is_empty():
		open_skill_panel(true)


# -----------------------------------------------------------------------------
# Character panel
# -----------------------------------------------------------------------------

func _build_character_panel(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.name = "CharacterPanel"
	var style := UIStyle.panel()
	style.content_margin_left = 12
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 9
	panel.add_theme_stylebox_override("panel", style)
	var compact: bool = ScreenScale.compact
	if compact:
		style.content_margin_top = 6
		style.content_margin_bottom = 6
	panel.position = Vector2(10, 10) if compact else Vector2(14, 14)
	panel.custom_minimum_size = Vector2(228 if compact else 300, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	# Round portrait in the class colours with the hero's initial.
	_portrait = Panel.new()
	_portrait.custom_minimum_size = Vector2(34, 34) if compact else Vector2(56, 56)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_portrait)
	_initial = UIStyle.make_label("", 20 if compact else 28, UIStyle.PARCHMENT, 6)
	_initial.set_anchors_preset(Control.PRESET_FULL_RECT)
	_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait.add_child(_initial)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0 if compact else 2)
	row.add_child(info)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	info.add_child(name_row)
	_name_label = UIStyle.make_label("", 16 if compact else 19, UIStyle.PARCHMENT, 5)
	name_row.add_child(_name_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(spacer)
	_level_label = UIStyle.make_label("", 14, UIStyle.GOLD, 4)
	_level_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(_level_label)
	_class_label = UIStyle.make_label("", 13, UIStyle.GOLD, 3)
	# Phones: the class line is left out to keep the card small.
	_class_label.visible = not compact
	info.add_child(_class_label)

	var hp := _make_stat_row("Helse", UIStyle.HP_COLOR)
	info.add_child(hp[0])
	_hp_bar = hp[1]
	_hp_text = hp[2]
	var mana := _make_stat_row("Mana", UIStyle.MANA_COLOR)
	info.add_child(mana[0])
	_mana_bar = mana[1]
	_mana_text = mana[2]
	var xp := _make_stat_row("Erfaring", UIStyle.XP_COLOR)
	info.add_child(xp[0])
	_xp_bar = xp[1]
	_xp_text = xp[2]
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	info.add_child(bottom)
	_potion_label = UIStyle.make_label("", 12, Color("ff8f8f"), 3)
	bottom.add_child(_potion_label)
	_gold_label = UIStyle.make_label("", 12, UIStyle.GOLD, 3)
	bottom.add_child(_gold_label)


## Returns [row, bar, value_label].
func _make_stat_row(tag: String, color: Color) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var tag_label := UIStyle.make_label(tag, 12, color.lightened(0.25), 3)
	tag_label.custom_minimum_size = Vector2(50 if ScreenScale.compact else 58, 0)
	row.add_child(tag_label)
	var bar := UIStyle.make_bar(color, 12 if ScreenScale.compact else 15)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var value := UIStyle.make_label("", 11, Color.WHITE, 3)
	value.set_anchors_preset(Control.PRESET_FULL_RECT)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(value)
	return [row, bar, value]


func _refresh(animate: bool = true) -> void:
	var c: RefCounted = GameState.character
	if c == null:
		return
	var cls: Resource = GameState.get_class_data()
	_name_label.text = c.character_name
	_class_label.text = "%s  -  %s" % [cls.display_name, cls.epithet]
	_class_label.add_theme_color_override("font_color", cls.aura_color.lightened(0.3))
	_level_label.text = "Nivå %d" % c.level
	_initial.text = c.character_name.substr(0, 1).to_upper()
	_portrait.add_theme_stylebox_override("panel", UIStyle.panel(cls.primary_color.darkened(0.1), cls.aura_color, 28, 3))
	var max_hp: int = c.get_max_health()
	var max_mp: int = c.get_max_mana()
	_hp_bar.max_value = max_hp
	_mana_bar.max_value = maxi(1, max_mp)
	_xp_bar.max_value = c.xp_to_next_level
	_hp_text.text = "%d / %d" % [c.health, max_hp]
	_mana_text.text = "%d / %d" % [c.mana, max_mp]
	_xp_text.text = "%d / %d" % [c.xp, c.xp_to_next_level]
	_potion_label.text = "Drikker: %d helse, %d mana" % [c.count_category("helsedrikk"), c.count_category("manadrikk")]
	_gold_label.text = Currency.purse_text(c)
	var targets := [[_hp_bar, float(c.health)], [_mana_bar, float(c.mana)], [_xp_bar, float(c.xp)]]
	for pair: Array in targets:
		var bar: ProgressBar = pair[0]
		if animate:
			create_tween().tween_property(bar, "value", pair[1], 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			bar.value = pair[1]


# -----------------------------------------------------------------------------
# Game menu (save / main menu)
# -----------------------------------------------------------------------------

func _build_menu_button(root: Control) -> void:
	# Top right: Oppdrag, Inventar and Meny.
	var row := HBoxContainer.new()
	row.name = "TopButtons"
	row.anchor_left = 1.0
	row.anchor_right = 1.0
	row.offset_left = -440
	row.offset_right = -14
	row.offset_top = 14
	row.offset_bottom = 54
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row)
	# Phones: slimmer buttons so they do not cover the world.
	var c := ScreenScale.compact
	var bh := 34.0 if c else 40.0
	var bf := 15 if c else 16
	if c:
		row.offset_top = 8
		row.offset_right = -8
		row.add_theme_constant_override("separation", 6)
	var map_button := UIStyle.make_button("Kart", false, bf, Vector2(64 if c else 80, bh))
	map_button.name = "MapButton"
	map_button.pressed.connect(open_map)
	row.add_child(map_button)
	var quests := UIStyle.make_button("Oppdrag", false, bf, Vector2(84 if c else 100, bh))
	quests.pressed.connect(open_quest_log)
	row.add_child(quests)
	var bag := UIStyle.make_button("Inventar", false, bf, Vector2(84 if c else 100, bh))
	bag.pressed.connect(open_inventory)
	row.add_child(bag)
	var button := UIStyle.make_button("Meny", false, bf, Vector2(70 if c else 92, bh))
	button.pressed.connect(toggle_menu)
	row.add_child(button)

	_menu = ColorRect.new()
	(_menu as ColorRect).color = Color(0, 0, 0, 0.55)
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu.visible = false
	root.add_child(_menu)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(center)
	var panel := PanelContainer.new()
	var style := UIStyle.panel()
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 20
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := UIStyle.make_label("Meny", 28, UIStyle.GOLD, 5)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var resume := UIStyle.make_button("Fortsett", true, 20, Vector2(280, 52))
	resume.pressed.connect(toggle_menu)
	box.add_child(resume)
	var save := UIStyle.make_button("Lagre spillet", false, 18, Vector2(280, 48))
	save.pressed.connect(func() -> void:
		if GameState.save_game():
			show_toast("Spillet er lagret")
		else:
			show_toast("Kunne ikke lagre spillet"))
	box.add_child(save)
	var skills := UIStyle.make_button("Mine angrep", false, 18, Vector2(280, 48))
	skills.pressed.connect(func() -> void:
		_menu.visible = false
		open_skill_panel(false))
	box.add_child(skills)
	# Phase 8: skip the tutorial, or start it again.
	_tutorial_button = UIStyle.make_button("Opplæring", false, 18, Vector2(280, 48))
	_tutorial_button.pressed.connect(func() -> void:
		_menu.visible = false
		if TutorialState.is_active(GameState.flags):
			_tutorial.call("skip")
			show_toast("Opplæringen er hoppet over")
		else:
			_tutorial.call("restart")
			show_toast("Opplæringen starter på nytt"))
	box.add_child(_tutorial_button)
	var to_menu := UIStyle.make_button("Lagre og gå til hovedmenyen", false, 18, Vector2(280, 48))
	to_menu.pressed.connect(func() -> void:
		GameState.save_game()
		get_tree().change_scene_to_file(MENU_SCENE))
	box.add_child(to_menu)


func toggle_menu() -> void:
	if GameState.in_dialogue and not _menu.visible:
		return
	_menu.visible = not _menu.visible
	if _menu.visible and _tutorial_button != null:
		_tutorial_button.text = "Hopp over opplæringen" if TutorialState.is_active(GameState.flags) else "Start opplæringen på nytt"


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.is_echo()):
		return
	match (event as InputEventKey).physical_keycode:
		KEY_ESCAPE:
			toggle_menu()
		KEY_I:
			open_inventory()
		KEY_J:
			open_quest_log()
		KEY_M:
			open_map()
		_:
			return
	get_viewport().set_input_as_handled()


# -----------------------------------------------------------------------------
# Inventory, quest log and rewards
# -----------------------------------------------------------------------------

func _can_open_window() -> bool:
	return GameState.character != null and not GameState.in_dialogue and not is_instance_valid(_window) \
		and not _menu.visible


func open_inventory() -> void:
	if _can_open_window():
		_open_window(InventoryPanel)
		GameState.note_tutorial("inventory")


func open_quest_log() -> void:
	if _can_open_window():
		_open_window(QuestLogPanel)
		GameState.note_tutorial("quests")


## The world map (phase 8). It tells the tutorial itself that it was opened.
func open_map() -> void:
	if _can_open_window():
		_open_window(WorldMap)


func _open_window(script: GDScript) -> CanvasLayer:
	_window = CanvasLayer.new()
	_window.set_script(script)
	add_child(_window)
	return _window


func _open_shop(shop_id: String, keeper: String) -> void:
	await get_tree().process_frame
	if not _can_open_window():
		return
	var panel := _open_window(ShopPanel)
	panel.call("setup", shop_id, keeper)


func _show_reward(report: Dictionary) -> void:
	await get_tree().process_frame
	if is_instance_valid(_window):
		_window.queue_free()
	var panel := _open_window(RewardPanel)
	panel.call("show_report", report)


## Small list of the active quests under the buttons (tap to open the log).
func _build_quest_tracker(root: Control) -> void:
	var holder := PanelContainer.new()
	holder.name = "QuestTracker"
	var style := UIStyle.panel(Color(0.08, 0.06, 0.05, 0.62), Color(UIStyle.GOLD_DARK, 0.7), 10, 1)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 7
	holder.add_theme_stylebox_override("panel", style)
	holder.anchor_left = 1.0
	holder.anchor_right = 1.0
	holder.offset_left = -270
	holder.offset_right = -14
	holder.offset_top = 48 if ScreenScale.compact else 62
	holder.offset_bottom = 62
	holder.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	holder.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			open_quest_log())
	root.add_child(holder)
	_tracker = VBoxContainer.new()
	_tracker.add_theme_constant_override("separation", 1)
	_tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_tracker)


func _refresh_tracker() -> void:
	if _tracker == null:
		return
	for child in _tracker.get_children():
		_tracker.remove_child(child)
		child.queue_free()
	var c: RefCounted = GameState.character
	var holder := _tracker.get_parent() as Control
	if c == null:
		holder.visible = false
		return
	var active: Array = c.quests.ids_with_status("active", c)
	var compact: bool = ScreenScale.compact
	var shown := 0
	_add_run_lines()
	for id: String in active:
		if shown >= (2 if compact else TRACKER_MAX):
			break
		shown += 1
		var q := QuestRegistry.find(id)
		var ready: bool = c.quest_status(id) == "ready"
		_tracker.add_child(UIStyle.make_label(str(q["title"]), 14, UIStyle.GOLD, 3))
		if ready:
			var who := QuestRegistry.npc_name(QuestRegistry.turn_in_npc(q))
			_tracker.add_child(UIStyle.make_label("  Klar! Lever til %s" % who, 12, Color("7dffb2"), 3))
			continue
		var objectives: Array = q["objectives"]
		for i in objectives.size():
			var o: Dictionary = objectives[i]
			var needed := QuestLog.objective_needed(o)
			var have: int = c.quests.objective_progress(id, i, c)
			var text := "  %d / %d %s" % [have, needed, o["text"]] if not o["type"] in ["talk", "visit"] else "  " + str(o["text"])
			_tracker.add_child(UIStyle.make_label(text, 12, Color("7dffb2") if have >= needed else Color(1, 1, 1, 0.85), 3))
	if active.size() > shown:
		_tracker.add_child(UIStyle.make_label("  + %d til (J)" % (active.size() - shown), 11, Color(1, 1, 1, 0.55), 2))
	if not c.pending_rewards.is_empty():
		_tracker.add_child(UIStyle.make_label("Belønninger venter i Inventar!", 12, Color("ff9b7a"), 3))
	holder.visible = _tracker.get_child_count() > 0
	holder.offset_bottom = holder.offset_top
	holder.reset_size()


## Phase 9.5: the run through the dungeon or arena the hero is in.
func _add_run_lines() -> void:
	var lines: Array = GameState.run_lines() if GameState.has_method("run_lines") else []
	for i in lines.size():
		var line: Array = lines[i]
		_tracker.add_child(UIStyle.make_label(str(line[0]), 14 if i == 0 else 12, line[1], 3))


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
	_talk_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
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
	_talk_button.text = str(interactable.get("interact_verb")) if "interact_verb" in interactable else "SNAKK"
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
	var text := "Trykk på bakken for å gå  -  Trykk på noen for å snakke  -  To fingre: zoom" if _is_touch() \
		else "WASD / piltaster: Gå    Klikk: Gå dit    E / Mellomrom: Snakk    I: Inventar    J: Oppdrag    M: Kart    Musehjul: Zoom"
	var hint := UIStyle.make_label(text, 14, Color(1, 1, 1, 0.85), 4)
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 18
	hint.offset_top = -36
	hint.offset_right = 900
	hint.offset_bottom = -12
	root.add_child(hint)


func _build_location_banner(root: Control) -> void:
	var location: String = GameState.current_area
	# Coming back from a battle to the same place does not show it again.
	if location == GameState.last_banner_location:
		return
	GameState.last_banner_location = location
	var name_text := "GREENVALE"
	var subtitle_text := "~ en fredelig landsby under Hjertesteinen ~"
	var area: Resource = preload("res://scripts/data/area_registry.gd").find(location)
	if area != null:
		name_text = str(area.display_name).to_upper()
		subtitle_text = str(area.subtitle)
	_banner = VBoxContainer.new()
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.offset_left = -300
	_banner.offset_right = 300
	_banner.offset_top = 40
	_banner.offset_bottom = 140
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_banner)
	var title := UIStyle.make_label(name_text, 46, UIStyle.PARCHMENT, 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_child(title)
	var subtitle := UIStyle.make_label(subtitle_text, 18, UIStyle.GOLD, 5)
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
