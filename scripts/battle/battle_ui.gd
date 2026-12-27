extends CanvasLayer
## Battle user interface: fighter cards with health/mana bars, turn banner,
## battle log, action buttons and the victory / defeat screens.
## Purely presentational: the battle scene tells it what to show and
## listens to `action_pressed`.

signal action_pressed(action: String)
signal continue_pressed
## A tap on an enemy's card in a group fight (choose it as the target).
signal target_pressed(index: int)
## The player cancelled choosing a target for an attack.
signal aim_cancelled

const Currency := preload("res://scripts/data/currency.gd")
const UIStyle := preload("res://scripts/ui/ui_style.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const RewardList := preload("res://scripts/ui/reward_list.gd")
const QuestRegistry := preload("res://scripts/data/quest_registry.gd")
const QuestLog := preload("res://scripts/core/quest_log.gd")

## The utility buttons under the attacks (keys 5-8).
const UTILITY_ACTIONS := ["defend", "potion", "mana_potion", "flee"]
const MAX_ATTACK_SLOTS := 4
const LOG_LINES := 3
const LOG_LINES_COMPACT := 2

var _root: Control
var _player_hp: ProgressBar
var _player_hp_text: Label
var _player_mana: ProgressBar
var _player_mana_text: Label
var _player_potions: Label
var _enemy_hp: ProgressBar
var _enemy_hp_text: Label
var _enemy_name: Label
var _enemy_level: Label
## One entry per enemy: {"panel", "style", "hp", "text", "tag", "name"}.
var _enemy_cards: Array = []
var _single_status: HBoxContainer
var _target := -1
var _banner: PanelContainer
var _banner_label: Label
## Choosing a target: the attack waiting for one ("" = not aiming).
var _aiming := ""
var _aim_time := 0.0
var _cancel_button: Button
var _log_box: VBoxContainer
var _buttons: Dictionary = {}
var _button_subtitles: Dictionary = {}
## Action ids of all buttons, in key order ("skill_0".. then utilities).
var actions: Array[String] = []
var _skills: Array = []
var _toast: Label
var _player_sub: Label
## Phase 10: rows of status chips (player card, and one per enemy card).
var _player_status: HBoxContainer
var _class_name := ""
var _player_max_hp := 1
var _player_max_mana := 1
var _enemy_max_hp := 1


func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)


# -----------------------------------------------------------------------------
# Building
# -----------------------------------------------------------------------------

## `enemies`: the monster combatants (combatant.gd, `source` = monster data).
func build(player: RefCounted, cls: Resource, skills: Array, enemies: Array) -> void:
	_skills = skills
	_build_player_card(player, cls)
	if enemies.size() == 1:
		_build_enemy_card(enemies[0], enemies[0].source, player.level)
		_enemy_cards = [{"hp": _enemy_hp, "text": _enemy_hp_text, "status": _single_status}]
	else:
		_build_enemy_list(enemies, player.level)
	_build_banner()
	_build_log_and_actions(skills)
	_build_toast()
	set_player_stats(player.health, player.max_health, player.mana, player.max_mana, player.potions, false)
	for i in enemies.size():
		set_enemy_health(enemies[i].health, enemies[i].max_health, false, i)


func _card(anchor_right: bool) -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := UIStyle.panel()
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	var width := 240.0 if ScreenScale.compact else 340.0
	var margin := 8.0 if ScreenScale.compact else 14.0
	if ScreenScale.compact:
		# Phones: slim cards so the fight itself stays visible.
		style.content_margin_left = 10
		style.content_margin_right = 10
		style.content_margin_top = 4
		style.content_margin_bottom = 5
	panel.custom_minimum_size = Vector2(width, 0)
	if anchor_right:
		panel.anchor_left = 1.0
		panel.anchor_right = 1.0
		panel.offset_left = -width - margin
		panel.offset_right = -margin
		# Long names make the card wider: let it grow towards the centre.
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	else:
		panel.offset_left = margin
		panel.offset_right = width + margin
	panel.offset_top = margin
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2 if ScreenScale.compact else 4)
	panel.add_child(box)
	return box


func _bar_row(parent: Control, tag: String, color: Color, height: float) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6 if ScreenScale.compact else 8)
	parent.add_child(row)
	var label := UIStyle.make_label(tag, 14, color.lightened(0.3), 3)
	label.custom_minimum_size = Vector2(44 if ScreenScale.compact else 52, 0)
	row.add_child(label)
	var bar := UIStyle.make_bar(color, height * (0.8 if ScreenScale.compact else 1.0))
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var text := UIStyle.make_label("", 13, Color.WHITE, 3)
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(text)
	return [bar, text]


func _build_player_card(player: RefCounted, cls: Resource) -> void:
	var box := _card(false)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	var compact := ScreenScale.compact
	var portrait := Panel.new()
	portrait.custom_minimum_size = Vector2(32, 32) if compact else Vector2(46, 46)
	portrait.add_theme_stylebox_override("panel", UIStyle.panel(cls.primary_color.darkened(0.1), cls.aura_color, 24, 3))
	top.add_child(portrait)
	var initial := UIStyle.make_label(player.display_name.substr(0, 1).to_upper(), 18 if compact else 24, UIStyle.PARCHMENT, 5)
	initial.set_anchors_preset(Control.PRESET_FULL_RECT)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait.add_child(initial)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	top.add_child(names)
	names.add_child(UIStyle.make_label(player.display_name, 17 if compact else 21, UIStyle.PARCHMENT, 5))
	_class_name = cls.display_name
	_player_sub = UIStyle.make_label("Nivå %d  %s" % [player.level, cls.display_name], 14, cls.aura_color.lightened(0.3), 3)
	names.add_child(_player_sub)
	var hp := _bar_row(box, "Helse", UIStyle.HP_COLOR, 18)
	_player_hp = hp[0]
	_player_hp_text = hp[1]
	var mana := _bar_row(box, "Mana", UIStyle.MANA_COLOR, 14)
	_player_mana = mana[0]
	_player_mana_text = mana[1]
	_player_status = _status_row(box)
	_player_potions = UIStyle.make_label("", 14, Color("ff9b9b"), 3)
	box.add_child(_player_potions)
	# Phones: the potion count is already on the Helsedrikk button.
	_player_potions.visible = not compact


func _build_enemy_card(enemy: RefCounted, monster: Resource, player_level: int) -> void:
	var box := _card(true)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)
	if monster.is_boss:
		var badge := PanelContainer.new()
		var bs := UIStyle.panel(Color("8a1e14"), Color("ffcf6a"), 8, 2)
		bs.content_margin_left = 8
		bs.content_margin_right = 8
		bs.content_margin_top = 2
		bs.content_margin_bottom = 2
		badge.add_theme_stylebox_override("panel", bs)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_child(UIStyle.make_label("BOSS", 15, Color("ffe08a"), 3))
		top.add_child(badge)
	# Long names (and the BOSS badge) get a smaller font so the card stays narrow.
	var shown_name: String = ("ELITE " if bool(enemy.get("elite")) else "") + str(monster.display_name)
	var name_len: int = shown_name.length() + (5 if monster.is_boss else 0)
	var name_size := 22 if name_len <= 18 else (19 if name_len <= 22 else 16)
	if ScreenScale.compact:
		name_size = 17 if name_len <= 18 else 15
	_enemy_name = UIStyle.make_label(shown_name.to_upper(), name_size,
		Color("ffb060") if bool(enemy.get("elite")) else UIStyle.PARCHMENT, 5)
	top.add_child(_enemy_name)
	_enemy_level = UIStyle.make_label("-  NIVÅ %d" % enemy.level, mini(18, name_size),
		CombatRules.difficulty_color(enemy.level, player_level), 4)
	_enemy_level.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_enemy_level)
	var hp := _bar_row(box, "Helse", Color("c0392b") if monster.is_boss else UIStyle.HP_COLOR, 20)
	_enemy_hp = hp[0]
	_enemy_hp_text = hp[1]
	# Boss phases: thin gold marks on the health bar where the pattern changes.
	var rules: Variant = monster.get("boss_rules")
	if rules is Dictionary:
		for ph: Dictionary in (rules as Dictionary).get("phases", []):
			var mark := ColorRect.new()
			mark.color = Color("ffd27a")
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mark.anchor_left = float(ph.get("below", 0.5))
			mark.anchor_right = mark.anchor_left
			mark.anchor_top = 0.0
			mark.anchor_bottom = 1.0
			mark.offset_left = -1.5
			mark.offset_right = 1.5
			_enemy_hp.add_child(mark)
	_single_status = _status_row(box)
	var desc := UIStyle.make_label(monster.description, 12, Color(1, 1, 1, 0.7), 2)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(280, 0)
	# Phones: no room for the flavour text.
	desc.visible = not ScreenScale.compact
	box.add_child(desc)


## Group fights: one small card per enemy down the right side. Tap a card to
## aim at that enemy; the target has a gold frame and "MÅL".
func _build_enemy_list(enemies: Array, player_level: int) -> void:
	var margin := 8.0 if ScreenScale.compact else 14.0
	var width := 210.0 if ScreenScale.compact else 290.0
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4 if ScreenScale.compact else 6)
	list.anchor_left = 1.0
	list.anchor_right = 1.0
	list.offset_left = -width - margin
	list.offset_right = -margin
	list.offset_top = margin
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(list)
	for i in enemies.size():
		var e: RefCounted = enemies[i]
		var m: Resource = e.source
		var panel := PanelContainer.new()
		var style := UIStyle.panel()
		style.content_margin_left = 10
		style.content_margin_right = 10
		style.content_margin_top = 4 if ScreenScale.compact else 6
		style.content_margin_bottom = 5 if ScreenScale.compact else 7
		panel.add_theme_stylebox_override("panel", style)
		panel.custom_minimum_size = Vector2(width, 0)
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.gui_input.connect(_on_card_input.bind(i))
		list.add_child(panel)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(box)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(top)
		var tag := UIStyle.make_label("%d" % (i + 1), 15, UIStyle.GOLD, 3)
		tag.custom_minimum_size = Vector2(18, 0)
		top.add_child(tag)
		var label_text: String = ("BOSS " if m.is_boss else ("ELITE " if bool(e.get("elite")) else "")) + str(m.display_name).to_upper()
		var name_label := UIStyle.make_label(label_text, (14 if ScreenScale.compact else 15) if label_text.length() > 16 else (15 if ScreenScale.compact else 17),
			Color("ffb060") if bool(e.get("elite")) else UIStyle.PARCHMENT, 4)
		top.add_child(name_label)
		var lvl := UIStyle.make_label("NIVÅ %d" % e.level, 14, CombatRules.difficulty_color(e.level, player_level), 3)
		lvl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		top.add_child(lvl)
		var bar := UIStyle.make_bar(Color("c0392b") if m.is_boss else UIStyle.HP_COLOR, 11 if ScreenScale.compact else 15)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(bar)
		var text := UIStyle.make_label("", 12, Color.WHITE, 3)
		text.set_anchors_preset(Control.PRESET_FULL_RECT)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bar.add_child(text)
		var status := _status_row(box)
		_enemy_cards.append({"panel": panel, "style": style, "hp": bar, "text": text, "tag": tag, "name": name_label,
			"status": status})


## An (empty, hidden) row for status chips under a card's bars.
func _status_row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.visible = false
	parent.add_child(row)
	return row


## Phase 10: shows the status effects on the hero (`on_player`) or an enemy.
## `chips`: [[text, colour], ...] (status_effects.gd chips()).
func set_statuses(on_player: bool, index: int, chips: Array) -> void:
	var row: HBoxContainer = _player_status
	if not on_player:
		if index < 0 or index >= _enemy_cards.size():
			return
		row = _enemy_cards[index].get("status")
	if row == null:
		return
	for child in row.get_children():
		child.queue_free()
	for chip: Array in chips:
		var panel := PanelContainer.new()
		var col: Color = chip[1]
		var st := UIStyle.panel(col.darkened(0.7), col, 6, 1)
		st.content_margin_left = 4
		st.content_margin_right = 4
		st.content_margin_top = 0
		st.content_margin_bottom = 0
		panel.add_theme_stylebox_override("panel", st)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(UIStyle.make_label(str(chip[0]), 11 if ScreenScale.compact else 12, col.lightened(0.2), 2))
		row.add_child(panel)
	row.visible = not chips.is_empty()


func _on_card_input(event: InputEvent, index: int) -> void:
	var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if tap:
		target_pressed.emit(index)


## Marks the enemy the player's attacks will hit (group fights).
func set_target(index: int) -> void:
	_target = index
	for i in _enemy_cards.size():
		var card: Dictionary = _enemy_cards[i]
		if not card.has("style"):
			continue
		var style: StyleBoxFlat = card["style"]
		var chosen := i == index
		style.border_color = Color("ffd24a") if chosen else UIStyle.GOLD.darkened(0.45)
		style.set_border_width_all(3 if chosen else 1)
		var tag: Label = card["tag"]
		tag.text = "▶" if chosen else "%d" % (i + 1)


## Starts (or ends, with "") choosing a target for an attack: the banner
## asks for an enemy, every living enemy card glows and the chosen attack's
## button stays lit while the others dim.
func set_aiming(action: String, attack_name: String = "", living: Array = []) -> void:
	_aiming = action
	_aim_time = 0.0
	_cancel_button.visible = action != ""
	for id: String in actions:
		var button: Button = _buttons[id]
		if action == "":
			continue
		button.modulate = Color(1.25, 1.1, 0.7) if id == action else Color(0.7, 0.7, 0.7, 0.55)
	if action == "":
		set_target(_target)
		return
	_banner.visible = true
	_banner_label.text = "Velg fiende: %s" % attack_name
	_banner_label.add_theme_color_override("font_color", Color("ffd24a"))
	for i in _enemy_cards.size():
		var card: Dictionary = _enemy_cards[i]
		if card.has("tag") and i in living:
			(card["tag"] as Label).text = "%d" % (i + 1)


func is_aiming() -> bool:
	return _aiming != ""


func _process(delta: float) -> void:
	if _aiming == "":
		return
	# Living enemy cards pulse while the player picks one; the suggested
	# target (keyboard) pulses brightest.
	_aim_time += delta
	var glow := 0.5 + 0.5 * sin(_aim_time * 6.0)
	for i in _enemy_cards.size():
		var card: Dictionary = _enemy_cards[i]
		if not card.has("style") or bool(card.get("down", false)):
			continue
		var style: StyleBoxFlat = card["style"]
		var chosen := i == _target
		style.border_color = Color("ffd24a").lerp(Color("ff6a3a"), glow) if chosen else Color("ffd24a").darkened(0.5 - 0.4 * glow)
		style.set_border_width_all(4 if chosen else 2)
		(card["tag"] as Label).text = "▶" if chosen else "%d" % (i + 1)


## A fallen enemy: its card fades and says so.
func set_enemy_down(index: int) -> void:
	if index < 0 or index >= _enemy_cards.size():
		return
	var card: Dictionary = _enemy_cards[index]
	if card.has("panel"):
		var panel: Control = card["panel"]
		create_tween().tween_property(panel, "modulate", Color(0.6, 0.6, 0.6, 0.55), 0.4)
		(card["text"] as Label).text = "Beseiret"
		(card["tag"] as Label).text = "✕"
		card["down"] = true


func _build_banner() -> void:
	_banner = PanelContainer.new()
	var style := UIStyle.panel(Color(0.1, 0.07, 0.05, 0.85), UIStyle.GOLD, 18, 2)
	style.content_margin_left = 16 if ScreenScale.compact else 26
	style.content_margin_right = 16 if ScreenScale.compact else 26
	style.content_margin_top = 2 if ScreenScale.compact else 6
	style.content_margin_bottom = 2 if ScreenScale.compact else 6
	_banner.add_theme_stylebox_override("panel", style)
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.offset_top = 10 if ScreenScale.compact else 18
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_banner)
	_banner_label = UIStyle.make_label("", 19 if ScreenScale.compact else 26, UIStyle.GOLD, 5)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_child(_banner_label)
	_banner.visible = false
	# Shown under the banner while the player picks a target.
	_cancel_button = UIStyle.make_button("Avbryt", false, 16 if ScreenScale.compact else 20,
		Vector2(120, 34) if ScreenScale.compact else Vector2(150, 44))
	_cancel_button.anchor_left = 0.5
	_cancel_button.anchor_right = 0.5
	_cancel_button.offset_left = -60 if ScreenScale.compact else -75
	_cancel_button.offset_right = 60 if ScreenScale.compact else 75
	_cancel_button.offset_top = (44 if ScreenScale.compact else 80)
	_cancel_button.visible = false
	_cancel_button.pressed.connect(func() -> void: aim_cancelled.emit())
	_root.add_child(_cancel_button)


func _build_log_and_actions(skills: Array) -> void:
	# Phase 12: a soft dark band, so the panel reads on snow and sunny grass too.
	var fade := Gradient.new()
	fade.set_color(0, Color(0.03, 0.025, 0.04, 0.0))
	fade.set_color(1, Color(0.03, 0.025, 0.04, 0.82))
	var fade_tex := GradientTexture2D.new()
	fade_tex.gradient = fade
	fade_tex.fill_to = Vector2(0, 1)
	fade_tex.width = 8
	fade_tex.height = 64
	var band := TextureRect.new()
	band.texture = fade_tex
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	band.offset_top = -150 if ScreenScale.compact else -270
	_root.add_child(band)
	var bottom := VBoxContainer.new()
	bottom.anchor_left = 0.5
	bottom.anchor_right = 0.5
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	var compact := ScreenScale.compact
	var half_width := minf(430.0, ScreenScale.ui_size.x * 0.5 - 10.0)
	bottom.offset_left = -half_width
	bottom.offset_right = half_width
	bottom.offset_top = -140 if compact else -262
	bottom.offset_bottom = -6 if compact else -14
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.add_theme_constant_override("separation", 4 if compact else 8)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bottom)

	var log_panel := PanelContainer.new()
	var ls := UIStyle.panel(Color(0.08, 0.06, 0.05, 0.66), UIStyle.GOLD_DARK.darkened(0.2), 10, 1)
	ls.content_margin_top = 4 if compact else 5
	ls.content_margin_bottom = 4 if compact else 6
	log_panel.add_theme_stylebox_override("panel", ls)
	log_panel.custom_minimum_size = Vector2(0, 40 if compact else 82)
	log_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(log_panel)
	_log_box = VBoxContainer.new()
	_log_box.add_theme_constant_override("separation", 2)
	_log_box.alignment = BoxContainer.ALIGNMENT_END
	log_panel.add_child(_log_box)

	# Row 1: the (up to) four attacks. Row 2: Forsvar, Helsedrikk, Manadrikk, Flykt.
	var attack_row := HBoxContainer.new()
	attack_row.alignment = BoxContainer.ALIGNMENT_CENTER
	attack_row.add_theme_constant_override("separation", 8)
	bottom.add_child(attack_row)
	var util_row := HBoxContainer.new()
	util_row.alignment = BoxContainer.ALIGNMENT_CENTER
	util_row.add_theme_constant_override("separation", 8)
	bottom.add_child(util_row)

	actions = []
	var attack_width := (half_width * 2.0 - 8.0 * (MAX_ATTACK_SLOTS - 1)) / MAX_ATTACK_SLOTS
	for i in mini(skills.size(), MAX_ATTACK_SLOTS):
		var skill: Resource = skills[i]
		var id := "skill_%d" % i
		_add_button(attack_row, id, "%d  %s" % [i + 1, skill.display_name], true,
			Vector2(attack_width, 42 if compact else 70), skill.description)
	var util_titles := {"defend": "Forsvar", "potion": "Helsedrikk", "mana_potion": "Manadrikk", "flee": "Flykt"}
	var util_width := (half_width * 2.0 - 8.0 * (UTILITY_ACTIONS.size() - 1)) / UTILITY_ACTIONS.size()
	for i in UTILITY_ACTIONS.size():
		var id: String = UTILITY_ACTIONS[i]
		_add_button(util_row, id, "%d  %s" % [MAX_ATTACK_SLOTS + i + 1, util_titles[id]], false,
			Vector2(util_width, 30 if compact else 50), "")
	_button_subtitles["defend"].text = "Mindre skade"
	_button_subtitles["flee"].text = "Forlat"


func _add_button(row: HBoxContainer, id: String, title_text: String, dark: bool, min_size: Vector2,
		tooltip: String) -> void:
	actions.append(id)
	var button := Button.new()
	button.custom_minimum_size = min_size
	UIStyle.style_button(button, dark, 19)
	button.text = ""
	button.tooltip_text = tooltip
	button.pressed.connect(func() -> void: action_pressed.emit(id))
	row.add_child(button)
	var box: BoxContainer = VBoxContainer.new() if dark else HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", (-4 if ScreenScale.compact else -2) if dark else 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(box)
	var size := 19 if title_text.length() <= 14 else (17 if title_text.length() <= 18 else 15)
	if not dark:
		size = 17
	if ScreenScale.compact:
		size = 15 if title_text.length() <= 16 else 14
	var title := UIStyle.make_label(title_text, size, UIStyle.TEXT_DARK if dark else UIStyle.PARCHMENT, 0 if dark else 3)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(title)
	var subtitle := UIStyle.make_label("", 13, Color(0.25, 0.16, 0.08) if dark else Color(1, 1, 1, 0.7), 0 if dark else 2)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	_buttons[id] = button
	_button_subtitles[id] = subtitle


func _build_toast() -> void:
	_toast = UIStyle.make_label("", 22, Color("ffcf6a"), 6)
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.anchor_top = 1.0
	_toast.anchor_bottom = 1.0
	_toast.offset_left = -400
	_toast.offset_right = 400
	_toast.offset_top = -236 if ScreenScale.compact else -314
	_toast.offset_bottom = -198 if ScreenScale.compact else -274
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	_root.add_child(_toast)


# -----------------------------------------------------------------------------
# Updates
# -----------------------------------------------------------------------------

func set_player_stats(hp: int, max_hp: int, mana: int, max_mana: int, potions: int, animated: bool = true) -> void:
	_player_max_hp = max_hp
	_player_max_mana = maxi(1, max_mana)
	_player_hp.max_value = max_hp
	_player_mana.max_value = _player_max_mana
	_player_hp_text.text = "%d / %d" % [hp, max_hp]
	_player_mana_text.text = "%d / %d" % [mana, max_mana]
	_player_potions.text = "Helsedrikker: %d" % potions
	_set_bar(_player_hp, hp, animated)
	_set_bar(_player_mana, mana, animated)


func set_player_level(level: int) -> void:
	_player_sub.text = "Nivå %d  %s" % [level, _class_name]


func set_enemy_health(hp: int, max_hp: int, animated: bool = true, index: int = 0) -> void:
	if index < 0 or index >= _enemy_cards.size():
		return
	var card: Dictionary = _enemy_cards[index]
	var bar: ProgressBar = card["hp"]
	bar.max_value = max_hp
	(card["text"] as Label).text = "%d / %d" % [hp, max_hp] if hp > 0 or not card.has("panel") else "Beseiret"
	_set_bar(bar, hp, animated)


func _set_bar(bar: ProgressBar, value: float, animated: bool) -> void:
	if animated:
		create_tween().tween_property(bar, "value", value, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		bar.value = value


func set_turn(player_turn: bool, enemy_name: String) -> void:
	_banner.visible = true
	if player_turn:
		_banner_label.text = "Din tur!"
		_banner_label.add_theme_color_override("font_color", UIStyle.GOLD)
	else:
		_banner_label.text = "%s sin tur" % enemy_name
		_banner_label.add_theme_color_override("font_color", Color("ff7a6a"))
	_banner.pivot_offset = _banner.size * 0.5
	_banner.scale = Vector2(1.15, 1.15)
	create_tween().tween_property(_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_banner() -> void:
	_banner.visible = false


func add_log(text: String, color: Color = UIStyle.PARCHMENT) -> void:
	var line := UIStyle.make_label(text, 14 if ScreenScale.compact else 16, color, 3)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_box.add_child(line)
	while _log_box.get_child_count() > (LOG_LINES_COMPACT if ScreenScale.compact else LOG_LINES):
		var old := _log_box.get_child(0)
		_log_box.remove_child(old)
		old.queue_free()
	for i in _log_box.get_child_count():
		var c := _log_box.get_child(i) as Label
		c.modulate.a = lerpf(0.45, 1.0, float(i + 1) / _log_box.get_child_count())
	line.modulate.a = 0.0
	create_tween().tween_property(line, "modulate:a", 1.0, 0.2)


## Enables the buttons for the player's turn (with per-action availability).
## `availability`: action -> "" (allowed) or a short reason.
func set_actions_enabled(enabled: bool, availability: Dictionary = {}, potions: int = -1, mana_potions: int = -1) -> void:
	for id: String in actions:
		var button: Button = _buttons[id]
		var reason: String = availability.get(id, "")
		# Unavailable actions stay clickable but dimmed: pressing one explains why.
		button.disabled = not enabled
		button.modulate = Color(1, 1, 1, 1) if enabled and reason == "" else Color(0.74, 0.72, 0.7, 0.9)
	for i in _skills.size():
		var id := "skill_%d" % i
		if not _button_subtitles.has(id):
			continue
		var cost := CombatRules.skill_mana_cost(_skills[i])
		var sub: Label = _button_subtitles[id]
		if cost == 0:
			sub.text = "Gratis"
		elif availability.get(id, "") == "":
			sub.text = "%d mana" % cost
		else:
			sub.text = "%d mana - for lite" % cost
		if bool(_skills[i].get("aoe")):
			sub.text += " · alle"
	if potions >= 0:
		var psub: Label = _button_subtitles["potion"]
		psub.text = "x%d" % potions if potions > 0 else "tom"
	if mana_potions >= 0:
		var msub: Label = _button_subtitles["mana_potion"]
		msub.text = "x%d" % mana_potions if mana_potions > 0 else "tom"


func show_toast(text: String) -> void:
	_toast.text = text
	var tween := create_tween()
	tween.tween_property(_toast, "modulate:a", 1.0, 0.15)
	tween.tween_interval(1.6)
	tween.tween_property(_toast, "modulate:a", 0.0, 0.4)


# -----------------------------------------------------------------------------
# Result screens
# -----------------------------------------------------------------------------

func _result_panel(title: String, color: Color) -> VBoxContainer:
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.0)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(overlay)
	create_tween().tween_property(overlay, "color:a", 0.55, 0.4)
	var panel := PanelContainer.new()
	var style := UIStyle.panel(Color(0.1, 0.075, 0.06, 0.95), color, 16, 3)
	style.content_margin_left = 36
	style.content_margin_right = 36
	style.content_margin_top = 22
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(520, 0)
	# Anchored at the centre and growing both ways, so a panel taller than a
	# phone screen stays centred and _pop_in() can shrink it to fit.
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var heading := UIStyle.make_label(title, 52, color, 8)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	panel.modulate.a = 0.0
	_pop_in(panel)
	return box


## Shows a result panel once its content is laid out, shrunk to fit small screens.
func _pop_in(panel: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var avail := get_viewport().get_visible_rect().size - Vector2(20, 20)
	var fit := minf(1.0, minf(avail.x / panel.size.x, avail.y / panel.size.y))
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2.ONE * fit * 0.7
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE * fit, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.25)


func _centered(box: VBoxContainer, text: String, size: int, color: Color) -> Label:
	var label := UIStyle.make_label(text, size, color, 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(440, 0)
	box.add_child(label)
	return label


func _continue_button(box: VBoxContainer) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	box.add_child(spacer)
	# Back to where the fight started (after a defeat that is always Greenvale).
	var place := "Greenvale"
	var area: Resource = preload("res://scripts/data/area_registry.gd").find(GameState.current_area)
	if area != null:
		place = str(area.display_name).to_lower() if str(area.display_name).begins_with("Det ") else str(area.display_name)
	var label := "Tilbake til %s" % place
	if GameState.character and not GameState.character.pending_skills.is_empty():
		label = "Velg plass for nytt angrep"
	var button := UIStyle.make_button(label, true, 22, Vector2(340, 58))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void:
		button.disabled = true
		continue_pressed.emit())
	box.add_child(button)


func show_victory(report: Dictionary, monster_name: String, character: RefCounted) -> void:
	set_actions_enabled(false)
	hide_banner()
	var box := _result_panel("SEIER!", UIStyle.GOLD)
	_centered(box, "Du beseiret %s!" % monster_name, 20, UIStyle.PARCHMENT)
	_centered(box, "+%d XP" % report["xp"], 34, Color("ffd84a"))
	if int(report.get("gold", 0)) > 0:
		_centered(box, "+%d sølv" % int(report["gold"]), 22, UIStyle.GOLD)
	if int(report.get("gold_coins", 0)) > 0:
		_centered(box, "+%s!" % Currency.gold_text(int(report["gold_coins"])), 26, Color("ffe27a"))
	var found: int = report["potions_found"]
	var loot: Array = report.get("loot_added", []).duplicate()
	if found > 0:
		loot.push_front(["helsedrikk", found])
	if loot.is_empty() and report.get("loot_pending", []).is_empty():
		_centered(box, "Ingen gjenstander funnet.", 16, Color(1, 1, 1, 0.65))
	else:
		RewardList.add_rows(box, loot, 40.0 if ScreenScale.compact else 44.0, 440.0)
	if found > int(report["potions_added"]):
		_centered(box, "Du kan bare bære %d helsedrikker." % character.MAX_POTIONS, 14, Color("ff9b9b"))
	if not report.get("loot_pending", []).is_empty():
		_centered(box, "Inventaret er fullt! %d gjenstand(er) venter på deg i Inventar." % report["loot_pending"].size(),
			15, Color("ff9b7a"))
	for quest_id: String in report.get("quests_progressed", []):
		_centered(box, _quest_progress_text(quest_id, character), 16, Color("9fd0ff"))
	# XP progress towards the next level.
	var xp_row := HBoxContainer.new()
	xp_row.add_theme_constant_override("separation", 8)
	box.add_child(xp_row)
	xp_row.add_child(UIStyle.make_label("Erfaring", 14, UIStyle.XP_COLOR, 3))
	var bar := UIStyle.make_bar(UIStyle.XP_COLOR, 16)
	bar.max_value = character.xp_to_next_level
	bar.value = 0
	xp_row.add_child(bar)
	var xp_text := UIStyle.make_label("%d / %d" % [character.xp, character.xp_to_next_level], 13, Color.WHITE, 3)
	xp_row.add_child(xp_text)
	create_tween().tween_property(bar, "value", float(character.xp), 0.9).set_delay(0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if int(report["levels_gained"]) > 0:
		var old: Dictionary = report["old_stats"]
		var new: Dictionary = report["new_stats"]
		var lvl := _centered(box, "NIVÅ OPP!  Du er nå nivå %d" % new["level"], 28, Color("7dffb2"))
		lvl.pivot_offset = Vector2(220, 18)
		var pulse := create_tween().set_loops(3)
		pulse.tween_property(lvl, "scale", Vector2(1.08, 1.08), 0.25)
		pulse.tween_property(lvl, "scale", Vector2.ONE, 0.25)
		var names := {"max_health": "Helse", "max_mana": "Mana", "attack": "Angrep", "defense": "Forsvar", "speed": "Hastighet"}
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 30)
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(grid)
		for key: String in names.keys():
			if int(new[key]) == int(old[key]):
				continue
			grid.add_child(UIStyle.make_label(names[key], 16, UIStyle.PARCHMENT, 3))
			grid.add_child(UIStyle.make_label("%d  ->  %d" % [old[key], new[key]], 16, Color("7dffb2"), 3))
		_centered(box, "Helse og mana er fullt gjenopprettet.", 15, Color(1, 1, 1, 0.8))
		var cls: Resource = character.get_class_data()
		for id: String in report.get("skills_learned", []):
			_centered(box, "Nytt angrep: %s  (lagt til)" % cls.find_skill(id).display_name, 19, Color("9fd0ff"))
		for id: String in report.get("skills_pending", []):
			_centered(box, "Nytt angrep: %s  -  velg plass etter kampen" % cls.find_skill(id).display_name, 19, Color("9fd0ff"))
	_continue_button(box)


## "Problemer i skogen: 3 / 5 Gobliner beseiret" (or ready to hand in).
func _quest_progress_text(quest_id: String, character: RefCounted) -> String:
	var q: Dictionary = QuestRegistry.find(quest_id)
	if character.quest_status(quest_id) == "ready":
		return "Oppdrag: %s - klart til å leveres!" % q["title"]
	var objectives: Array = q["objectives"]
	for i in objectives.size():
		var o: Dictionary = objectives[i]
		if o["type"] == "kill":
			return "Oppdrag: %s - %d / %d %s" % [q["title"], character.quests.objective_progress(quest_id, i, character),
				QuestLog.objective_needed(o), o["text"]]
	return "Oppdrag: %s" % q["title"]


func show_defeat() -> void:
	set_actions_enabled(false)
	hide_banner()
	var box := _result_panel("BESEIRET", Color("ff5a4a"))
	_centered(box, "Du ble slått bevisstløs ...", 20, UIStyle.PARCHMENT)
	_centered(box, "Eldste Maren fant deg og bar deg tilbake til Greenvale. Du har ikke mistet noe av fremgangen din, og du våkner med halv helse.", 16, Color(1, 1, 1, 0.85))
	_centered(box, "Ingen XP for denne kampen.", 16, Color("ff9b9b"))
	_continue_button(box)
