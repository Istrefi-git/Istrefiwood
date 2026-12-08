extends CanvasLayer
## Attack choice panel. The hero carries at most four attacks.
##
## open_pending(): after a level-up with all four slots full, shows each newly
##   learned attack and lets the player pick which attack it replaces, or keep
##   the current four.
## open_manage(): "Mine angrep" from the game menu: shows the four attacks
##   and lets the player swap in any other attack learned earlier.
##   Phase 10: also trains attacks with skill points (rank 1-5) and opens
##   the path choice ("Retning") from level 15.
##
## Changes are saved right away. Emits `closed` when done and frees itself.

signal closed

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const SkillText := preload("res://scripts/ui/skill_text.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const PathCatalog := preload("res://scripts/data/path_catalog.gd")

const CARD_GAP := 10.0

var _character: RefCounted
var _manage := false
var _came_from_manage := false
var _overlay: ColorRect
var _panel: PanelContainer
var _box: VBoxContainer
var _was_in_dialogue := false


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0.62)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)
	_panel = PanelContainer.new()
	var style := UIStyle.panel(Color(0.1, 0.075, 0.06, 0.97), UIStyle.GOLD, 16, 3)
	style.content_margin_left = 26
	style.content_margin_right = 26
	style.content_margin_top = 18
	style.content_margin_bottom = 20
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_overlay.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	_panel.add_child(_box)
	# Movement and circles are paused while choosing.
	_was_in_dialogue = GameState.in_dialogue
	GameState.in_dialogue = true


func open_pending(character: RefCounted) -> void:
	_character = character
	_manage = false
	_next_pending()


func open_manage(character: RefCounted) -> void:
	_character = character
	_manage = true
	_came_from_manage = true
	_show_overview()


func _close() -> void:
	GameState.in_dialogue = _was_in_dialogue
	closed.emit()
	queue_free()


# -----------------------------------------------------------------------------
# Views
# -----------------------------------------------------------------------------

func _next_pending() -> void:
	if _character.pending_skills.is_empty():
		if _came_from_manage:
			_manage = true
			_show_overview()
			return
		_close()
		return
	_show_choice(_character.pending_skills[0], true)


## Choose which slot `skill_id` goes into. `is_new`: a freshly learned attack.
func _show_choice(skill_id: String, is_new: bool) -> void:
	_clear()
	var skill: Resource = _character.skill_with_rank(skill_id)
	_heading("NYTT ANGREP!" if is_new else "BYTT ANGREP", Color("7dffb2") if is_new else UIStyle.GOLD)
	if is_new:
		_text("Du har lært %s på nivå %d." % [skill.display_name, skill.unlock_level], 17, UIStyle.PARCHMENT)
	var new_card := _skill_card(skill, _wide_width(), true)
	new_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(new_card)
	_text("Du kan bare ha 4 angrep. Trykk på angrepet som skal erstattes:", 16, UIStyle.GOLD)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(CARD_GAP))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_child(row)
	var equipped: Array = _character.get_equipped_skills()
	for i in equipped.size():
		var old: Resource = equipped[i]
		var reason: String = _character.replace_block_reason(i, skill_id)
		var slot := i
		row.add_child(_slot_card(old, i, reason, func() -> void:
			if reason != "":
				_flash_reason(reason)
				return
			_replace(skill_id, slot, is_new)))
	var keep := UIStyle.make_button("Behold dagens angrep" if is_new else "Avbryt", false, 17, Vector2(300, 46))
	keep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	keep.pressed.connect(func() -> void:
		if is_new:
			_character.resolve_pending_skill(skill_id, -1)
			GameState.save_game()
			_next_pending()
		else:
			_show_overview())
	_box.add_child(keep)
	if is_new:
		_text("Du kan bytte senere under Meny > Mine angrep.", 13, Color(1, 1, 1, 0.6))
	_refit()


func _replace(skill_id: String, slot: int, is_new: bool) -> void:
	var old_name: String = _character.get_equipped_skills()[slot].display_name
	if is_new:
		_character.resolve_pending_skill(skill_id, slot)
	else:
		_character.equipped_skills[slot] = skill_id
	GameState.save_game()
	GameState.stats_changed.emit()
	var cls: Resource = _character.get_class_data()
	Events.notification_requested.emit("%s erstattet %s" % [cls.find_skill(skill_id).display_name, old_name])
	if is_new:
		_next_pending()
	else:
		_show_overview()


## "Mine angrep": the four equipped attacks and the others learned, skill
## points to train them and the path (phase 10).
func _show_overview() -> void:
	_clear()
	var cls: Resource = _character.get_class_data()
	_heading("MINE ANGREP", UIStyle.GOLD)
	_path_line()
	var free: int = _character.skill_points_free()
	_text("Ferdighetspoeng: %d ledige  -  tren et angrep for mer kraft (rang 1-%d)" % [free, CombatRules.MAX_RANK],
		15, Color("7dffb2") if free > 0 else Color(1, 1, 1, 0.65))
	_text("Disse fire angrepene tar du med i kamp:", 16, UIStyle.PARCHMENT)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(CARD_GAP))
	_box.add_child(row)
	for skill: Resource in _character.get_equipped_skills():
		row.add_child(_with_train(_skill_card(skill, _slot_width(), false), skill.id))
	var others: Array[Resource] = []
	for id: String in _character.learned_skills:
		if not id in _character.equipped_skills:
			var s: Resource = _character.skill_with_rank(id)
			if s != null:
				others.append(s)
	if others.is_empty():
		_text("Du har ingen andre angrep ennå.", 15, Color(1, 1, 1, 0.65))
	else:
		_text("Andre angrep du kan. Trykk på et for å bytte det inn:", 16, UIStyle.GOLD)
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", int(CARD_GAP))
		grid.add_theme_constant_override("v_separation", int(CARD_GAP))
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_box.add_child(grid)
		for s: Resource in others:
			var id: String = s.id
			grid.add_child(_with_train(_slot_card(s, -1, "", func() -> void: _show_choice(id, false)), id))
	var next: Resource = cls.next_skill_after(_character.level, _character.path)
	if next != null:
		_text("Neste nye angrep: %s på nivå %d" % [next.display_name, next.unlock_level], 14, Color("7dffb2"))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	_box.add_child(buttons)
	if not _character.skill_ranks.is_empty():
		var reset := UIStyle.make_button("Glem trening", false, 16, Vector2(200, 48))
		reset.pressed.connect(func() -> void:
			_character.reset_ranks()
			GameState.save_game()
			Events.notification_requested.emit("Alle ferdighetspoengene er tilbake.")
			_show_overview())
		buttons.add_child(reset)
	var done := UIStyle.make_button("Lukk", true, 18, Vector2(220, 48))
	done.pressed.connect(_close)
	buttons.add_child(done)
	_refit()


## The path line at the top of the overview, with its button.
func _path_line() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	_box.add_child(row)
	var text := ""
	var color := Color(1, 1, 1, 0.65)
	if _character.path != "":
		var p: Dictionary = _character.path_data()
		text = "Retning: %s  (%s)" % [p["name"], p["bonus_text"]]
		color = Color(str(p["color"]))
	elif _character.path_unlocked():
		text = "Du kan velge retning!"
		color = Color("7dffb2")
	else:
		text = "Retning: velges på nivå %d" % PathCatalog.PATH_LEVEL
	var label := UIStyle.make_label(text, 17, color, 3)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var b := UIStyle.make_button("Velg retning" if _character.path_ready() else "Retninger", _character.path_ready(), 15, Vector2(150, 38))
	b.pressed.connect(_show_paths)
	row.add_child(b)


## A card with its rank and a "Tren" button under it.
func _with_train(card: Control, skill_id: String) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.add_child(card)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rank: int = _character.rank_of(skill_id)
	var reason: String = _character.rank_up_block_reason(skill_id)
	var label := "Rang %d/%d" % [rank, CombatRules.MAX_RANK]
	if rank < CombatRules.MAX_RANK:
		label += "  -  Tren (%d p)" % _character.rank_cost_from(rank)
	var b := UIStyle.make_button(label, reason == "", 13, Vector2(_slot_width(), 32))
	b.disabled = reason != "" and rank < CombatRules.MAX_RANK and _character.skill_points_free() <= 0
	b.pressed.connect(func() -> void:
		var why: String = _character.rank_up(skill_id)
		if why != "":
			_flash_reason(why)
			return
		GameState.save_game()
		GameState.stats_changed.emit()
		Events.notification_requested.emit("%s er nå rang %d!" % [_character.skill_with_rank(skill_id).display_name, _character.rank_of(skill_id)])
		_show_overview())
	col.add_child(b)
	return col


## Phase 10: the two paths of the class side by side.
func _show_paths() -> void:
	_clear()
	_heading("VELG RETNING", UIStyle.GOLD)
	if _character.path_unlocked():
		var cost: int = _character.path_change_cost()
		_text("Retningen gir deg fem nye angrep (nivå 15-60) og en varig bonus." +
			("" if cost == 0 else "  Å bytte koster %d gull (du har %d). Treningen i den gamle retningens angrep går tapt." % [cost, _character.gold]),
			15, UIStyle.PARCHMENT)
	else:
		_text("Du kan velge retning på nivå %d. Slik ser de ut:" % PathCatalog.PATH_LEVEL, 15, UIStyle.PARCHMENT)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	_box.add_child(row)
	for p: Dictionary in PathCatalog.paths_of(_character.class_id):
		row.add_child(_path_card(p))
	var back := UIStyle.make_button("Tilbake", false, 17, Vector2(220, 46))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_show_overview)
	_box.add_child(back)
	_refit()


func _path_card(p: Dictionary) -> Control:
	var width := _slot_width() * 2.0
	var color := Color(str(p["color"]))
	var mine: bool = _character.path == str(p["id"])
	var card := PanelContainer.new()
	var style := UIStyle.panel(Color(0.16, 0.12, 0.09, 0.97), color if mine else color.darkened(0.35), 12, 3 if mine else 2)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size = Vector2(width, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	card.add_child(vb)
	var title := UIStyle.make_label(str(p["name"]).to_upper() + ("  (DIN)" if mine else ""), 26, color, 5)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var desc := UIStyle.make_label(str(p["desc"]), 14, Color(1, 1, 1, 0.85), 2)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(width - 30.0, 0)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(desc)
	var bonus := UIStyle.make_label("Bonus: " + str(p["bonus_text"]), 15, Color("7dffb2"), 3)
	bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(bonus)
	for s: Resource in PathCatalog.skills_for_path(str(p["id"])):
		var line := UIStyle.make_label("Nivå %d: %s  -  %s" % [s.unlock_level, s.display_name, SkillText.tags(s)], 13,
			UIStyle.PARCHMENT if int(s.unlock_level) <= _character.level else Color(1, 1, 1, 0.55), 2)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size = Vector2(width - 30.0, 0)
		vb.add_child(line)
	if not mine:
		var reason: String = _character.choose_path_block_reason(str(p["id"]))
		var cost: int = _character.path_change_cost()
		var b := UIStyle.make_button(("Velg %s" % p["name"]) if cost == 0 else ("Bytt til %s (%d gull)" % [p["name"], cost]),
			reason == "", 16, Vector2(width - 30.0, 44))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var pid := str(p["id"])
		b.pressed.connect(func() -> void:
			var why: String = _character.choose_path(pid)
			if why != "":
				_flash_reason(why)
				return
			GameState.save_game()
			GameState.stats_changed.emit()
			Events.notification_requested.emit("Du valgte retningen %s!" % p["name"])
			var cls: Resource = _character.get_class_data()
			for id: String in _character.recently_learned:
				Events.notification_requested.emit("Nytt angrep: %s" % cls.find_skill(id).display_name)
			if not _character.pending_skills.is_empty():
				_manage = false
				_next_pending_then_overview()
				return
			_show_overview())
		vb.add_child(b)
	return card


## After picking a path with full slots: place the new attacks, then back
## to the overview.
func _next_pending_then_overview() -> void:
	if _character.pending_skills.is_empty():
		_show_overview()
		return
	_show_choice(_character.pending_skills[0], true)


# -----------------------------------------------------------------------------
# Building blocks
# -----------------------------------------------------------------------------

func _clear() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()


func _wide_width() -> float:
	return _slot_width() * 2.0 + CARD_GAP


func _slot_width() -> float:
	return 205.0


func _heading(text: String, color: Color) -> void:
	var label := UIStyle.make_label(text, 38, color, 7)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(label)


func _text(text: String, size: int, color: Color) -> Label:
	var label := UIStyle.make_label(text, size, color, 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(_slot_width() * 4.0 + CARD_GAP * 3.0, 0)
	_box.add_child(label)
	return label


## The labels describing an attack, added to `parent`.
func _fill_skill_info(parent: VBoxContainer, skill: Resource, big: bool, width: float) -> void:
	var name_label := UIStyle.make_label(skill.display_name, 22 if big else 18, UIStyle.PARCHMENT, 4)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(name_label)
	var cost_color := Color("9fd0ff") if CombatRules.skill_mana_cost(skill) > 0 else Color("7dffb2")
	var cost := UIStyle.make_label("%s   -   %s" % [SkillText.cost_text(skill), SkillText.strength_text(skill)], 15, cost_color, 3)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(cost)
	var tag_text := SkillText.tags(skill)
	if tag_text != "":
		var tags := UIStyle.make_label(tag_text, 13, UIStyle.GOLD, 2)
		tags.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tags.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tags.custom_minimum_size = Vector2(width - 20.0, 0)
		parent.add_child(tags)
	var desc := UIStyle.make_label(skill.description, 13 if not big else 14, Color(1, 1, 1, 0.82), 2)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(width - 20.0, 0)
	parent.add_child(desc)


func _skill_card(skill: Resource, width: float, highlight: bool) -> PanelContainer:
	var card := PanelContainer.new()
	var style := UIStyle.panel(Color(0.2, 0.16, 0.1, 0.95) if highlight else Color(0.15, 0.12, 0.09, 0.95),
		Color("7dffb2") if highlight else UIStyle.GOLD_DARK, 10, 2)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size = Vector2(width, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	card.add_child(vb)
	_fill_skill_info(vb, skill, highlight, width)
	return card


## A clickable attack card that grows with its text. `slot` >= 0 shows the
## slot number and "Erstatt". Calls `on_press` when tapped.
func _slot_card(skill: Resource, slot: int, reason: String, on_press: Callable) -> Control:
	var card := PanelContainer.new()
	var normal := UIStyle.panel(Color(0.15, 0.12, 0.09, 0.95), UIStyle.GOLD_DARK, 10, 2)
	var hover := UIStyle.panel(Color(0.24, 0.18, 0.11, 0.98), UIStyle.GOLD, 10, 3)
	for st: StyleBoxFlat in [normal, hover]:
		st.content_margin_left = 8
		st.content_margin_right = 8
		st.content_margin_top = 6
		st.content_margin_bottom = 6
	card.add_theme_stylebox_override("panel", normal)
	card.custom_minimum_size = Vector2(_slot_width(), 0)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)
	if slot >= 0:
		var num := UIStyle.make_label("Plass %d" % (slot + 1), 12, Color(1, 1, 1, 0.55), 2)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(num)
	_fill_skill_info(vb, skill, false, _slot_width())
	if reason != "":
		card.modulate = Color(1, 1, 1, 0.45)
	elif slot >= 0:
		var hint := UIStyle.make_label("Erstatt", 15, Color("ff9b6a"), 3)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(hint)
	for child in vb.get_children():
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	# An invisible button over the whole card catches taps and clicks.
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, empty)
	button.mouse_entered.connect(func() -> void: card.add_theme_stylebox_override("panel", hover))
	button.mouse_exited.connect(func() -> void: card.add_theme_stylebox_override("panel", normal))
	button.pressed.connect(on_press)
	card.add_child(button)
	return card


func _flash_reason(reason: String) -> void:
	Events.notification_requested.emit(reason)
	var label := _text(reason, 15, Color("ff9b6a"))
	_box.move_child(label, 1)
	get_tree().create_timer(2.2).timeout.connect(func() -> void:
		if is_instance_valid(label):
			label.queue_free()
			_refit())
	_refit()


## Shrinks the panel to fit small screens once it is laid out.
func _refit() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(_panel):
		return
	_panel.reset_size()
	await get_tree().process_frame
	var avail := get_viewport().get_visible_rect().size - Vector2(16, 16)
	var fit := minf(1.0, minf(avail.x / _panel.size.x, avail.y / _panel.size.y))
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2.ONE * fit
	_panel.modulate.a = 1.0
