extends "res://scripts/ui/modal_panel.gd"
## The quest log: tabs for active, available and completed quests, a list
## on the left and the chosen quest on the right (giver, description,
## objectives with progress bars and the rewards).

const QuestRegistry := preload("res://scripts/data/quest_registry.gd")
const Currency := preload("res://scripts/data/currency.gd")
const QuestLog := preload("res://scripts/core/quest_log.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const ItemIcon := preload("res://scripts/ui/item_icon.gd")

const TABS := [["active", "Aktive"], ["available", "Tilgjengelige"], ["completed", "Fullførte"]]
const DETAIL_WIDTH := 470.0

var _tab := "active"
var _selected := ""


func _ready() -> void:
	super._ready()
	GameState.quests_changed.connect(func() -> void:
		if not _closing:
			_build())
	# Open on the tab that has something to show.
	if _ids("active").is_empty() and not _ids("available").is_empty():
		_tab = "available"
	_build()


func _ids(tab: String) -> Array:
	var c: RefCounted = GameState.character
	if tab == "available":
		var out: Array = []
		for id: String in QuestRegistry.all_ids():
			var s: String = c.quest_status(id)
			if s == "available" or s == "locked":
				out.append(id)
		return out
	return c.quests.ids_with_status(tab, c)


func _build() -> void:
	_clear(_box)
	var header := _header("Oppdrag")
	_close_button(header)
	_box.add_child(header)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_box.add_child(tabs)
	for t: Array in TABS:
		var id: String = t[0]
		var tab := UIStyle.make_button("%s (%d)" % [t[1], _count(id)], id == _tab, 16, Vector2(170, 40))
		tab.pressed.connect(func() -> void:
			_tab = id
			_selected = ""
			_build())
		tabs.add_child(tab)

	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	_box.add_child(content)
	# The list scrolls (phase 10: many more quests), so the window keeps
	# its size instead of shrinking to fit a long list.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(264, 360)
	content.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.custom_minimum_size = Vector2(250, 0)
	scroll.add_child(list)
	var ids := _ids(_tab)
	if ids.is_empty():
		_label(list, _empty_text(), 16, Color(1, 1, 1, 0.65), 240)
	elif not _selected in ids:
		_selected = ids[0]
	for id: String in ids:
		list.add_child(_list_button(id))
	var detail := PanelContainer.new()
	var style := UIStyle.panel(Color(0.06, 0.045, 0.035, 0.85), UIStyle.GOLD_DARK, 12, 1)
	style.content_margin_left = 16
	style.content_margin_right = 16
	detail.add_theme_stylebox_override("panel", style)
	detail.custom_minimum_size = Vector2(DETAIL_WIDTH + 32, 360)
	content.add_child(detail)
	if _selected != "":
		_build_detail(detail, _selected)
	_refit()


func _count(tab: String) -> int:
	if tab == "available":
		var c: RefCounted = GameState.character
		return _ids("available").filter(func(id: String) -> bool: return c.quest_status(id) == "available").size()
	return _ids(tab).size()


func _empty_text() -> String:
	match _tab:
		"active":
			return "Du har ingen aktive oppdrag. Se etter gule ! over hodene til folk i Greenvale."
		"completed":
			return "Ingen fullførte oppdrag ennå."
	return "Ingen nye oppdrag akkurat nå."


func _list_button(id: String) -> Button:
	var q := QuestRegistry.find(id)
	var c: RefCounted = GameState.character
	var status: String = c.quest_status(id)
	var button := UIStyle.make_button("", id == _selected, 15, Vector2(250, 52))
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", -2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(box)
	var title_color := UIStyle.TEXT_DARK if id == _selected else UIStyle.PARCHMENT
	var title := UIStyle.make_label(str(q["title"]), 16, title_color, 0 if id == _selected else 3)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub_text := ""
	var sub_color := Color(1, 1, 1, 0.7)
	match status:
		"ready":
			sub_text = "Klar til å leveres!"
			sub_color = Color("7dffb2")
		"active":
			sub_text = _short_progress(id)
		"available":
			sub_text = "Nytt - snakk med %s" % QuestRegistry.npc_name(str(q["giver"]))
			sub_color = Color("ffd84a")
		"locked":
			sub_text = _lock_reason(id)
			sub_color = Color(1, 1, 1, 0.45)
		"completed":
			sub_text = "Fullført"
	if id == _selected:
		sub_color = Color(0.25, 0.16, 0.08)
	var sub := UIStyle.make_label(sub_text, 12, sub_color, 0 if id == _selected else 2)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	button.pressed.connect(func() -> void:
		_selected = id
		_build())
	return button


func _short_progress(id: String) -> String:
	var c: RefCounted = GameState.character
	var objectives: Array = QuestRegistry.find(id)["objectives"]
	var o: Dictionary = objectives[0]
	return "%d / %d %s" % [c.quests.objective_progress(id, 0, c), QuestLog.objective_needed(o), o["text"]]


func _lock_reason(id: String) -> String:
	var q := QuestRegistry.find(id)
	var c: RefCounted = GameState.character
	if c.level < int(q.get("min_level", 1)):
		return "Krever nivå %d" % int(q["min_level"])
	for req: String in q.get("requires", []):
		if c.quest_status(req) != "completed":
			return "Fullfør først: %s" % QuestRegistry.find(req)["title"]
	return ""


func _build_detail(parent: Control, id: String) -> void:
	var q := QuestRegistry.find(id)
	var c: RefCounted = GameState.character
	var status: String = c.quest_status(id)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	parent.add_child(col)
	_label(col, str(q["title"]), 24, UIStyle.GOLD)
	var giver := QuestRegistry.npc_name(str(q["giver"]))
	var turn_in := QuestRegistry.npc_name(QuestRegistry.turn_in_npc(q))
	var who := "Gitt av: %s" % giver
	if turn_in != giver:
		who += "   -   Lever til: %s" % turn_in
	_label(col, who, 14, Color(1, 1, 1, 0.75), DETAIL_WIDTH)
	_label(col, "Anbefalt nivå %d" % int(q.get("level", 1)), 13, Color(1, 1, 1, 0.6))
	_label(col, str(q["description"]), 15, Color(1, 1, 1, 0.88), DETAIL_WIDTH)

	_label(col, "Mål", 17, UIStyle.GOLD)
	var objectives: Array = q["objectives"]
	for i in objectives.size():
		var o: Dictionary = objectives[i]
		var needed := QuestLog.objective_needed(o)
		var have: int = c.quests.objective_progress(id, i, c)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		col.add_child(row)
		var text := "%d / %d %s" % [have, needed, o["text"]] if not o["type"] in ["talk", "visit"] else str(o["text"])
		var done := have >= needed
		var label := UIStyle.make_label(text, 15, Color("7dffb2") if done else UIStyle.PARCHMENT, 3)
		label.custom_minimum_size = Vector2(250, 0)
		row.add_child(label)
		var bar := UIStyle.make_bar(Color("7dffb2") if done else UIStyle.XP_COLOR, 14)
		bar.max_value = needed
		bar.value = have
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
	# A clue that points the way without giving the solution.
	if str(q.get("hint", "")) != "" and status != "completed":
		_label(col, "Hint: " + str(q["hint"]), 14, Color("ffd9a0"), DETAIL_WIDTH)
	match status:
		"ready":
			_label(col, "Klar! Gå til %s for å levere." % turn_in, 15, Color("7dffb2"), DETAIL_WIDTH)
		"available":
			_label(col, "Snakk med %s for å ta oppdraget." % giver, 15, Color("ffd84a"), DETAIL_WIDTH)
		"locked":
			_label(col, _lock_reason(id), 15, Color("ff8a7a"), DETAIL_WIDTH)
		"completed":
			_label(col, "Fullført - belønningen er mottatt.", 15, Color(1, 1, 1, 0.6), DETAIL_WIDTH)

	_label(col, "Belønning", 17, UIStyle.GOLD)
	var rewards := QuestLog.rewards_for(id, c.class_id)
	_label(col, "%d XP   -   %d sølv%s" % [rewards["xp"], rewards["gold"], ("   -   " + Currency.gold_text(int(rewards["gold_coins"]))) if int(rewards.get("gold_coins", 0)) > 0 else ""], 15, Color("ffd84a"))
	for pair: Array in rewards["items"]:
		var item: RefCounted = ItemRegistry.find(str(pair[0]))
		if item == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		col.add_child(row)
		var icon := ItemIcon.new()
		icon.custom_minimum_size = Vector2(40, 40)
		icon.set_item(item, int(pair[1]))
		row.add_child(icon)
		var name_text: String = item.display_name + (" x%d" % int(pair[1]) if int(pair[1]) > 1 else "")
		var stats: String = item.bonus_text("  ")
		var label := UIStyle.make_label(name_text + ("   " + stats if stats != "" else ""), 14, item.rarity_color().lightened(0.15), 3)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(label)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo() \
			and (event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_J):
		close()
		get_viewport().set_input_as_handled()
