extends HBoxContainer
## The crafting tab of a smith's or alchemist's window (phase 7): recipes
## on the left (grouped in tabs, known and locked), the chosen recipe on
## the right with a preview of the result, the materials (have / need),
## the gold and the craft button. Crafting goes through GameState.craft(),
## which checks everything again and saves at once.
## Emits `changed(message)` after a craft so the window updates its gold.

signal changed(message: String)

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const ItemIcon := preload("res://scripts/ui/item_icon.gd")
const ItemText := preload("res://scripts/ui/item_text.gd")
const ItemData := preload("res://scripts/data/item_data.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const CraftCatalog := preload("res://scripts/data/craft_catalog.gd")
const Crafting := preload("res://scripts/core/crafting.gd")

var _station := ""
var _max_level := 99
var _group := ""
var _selected := ""
var _only_mine := true
var _busy := false
var _groups_box: HFlowContainer
var _list: VBoxContainer
var _detail: VBoxContainer
var _preview: Control


func setup(station: String, max_level: int) -> void:
	_station = station
	_max_level = max_level
	add_theme_constant_override("separation", 12)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.custom_minimum_size = Vector2(330, 0)
	add_child(left)
	_groups_box = HFlowContainer.new()
	_groups_box.add_theme_constant_override("h_separation", 4)
	_groups_box.add_theme_constant_override("v_separation", 4)
	_groups_box.custom_minimum_size = Vector2(330, 0)
	left.add_child(_groups_box)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(330, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var right_scroll := ScrollContainer.new()
	right_scroll.custom_minimum_size = Vector2(350, 360)
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(right_scroll)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 5)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.add_child(_detail)
	for g: Array in CraftCatalog.GROUPS:
		if g[2] == station and not _recipes_in(str(g[0])).is_empty():
			_group = str(g[0])
			break
	refresh()


func _character() -> RefCounted:
	return GameState.character


## Recipes of a group, hiding other classes' gear when "only mine" is on.
func _recipes_in(group: String) -> Array[String]:
	var c := _character()
	var out: Array[String] = []
	for rid: String in CraftCatalog.for_station(_station, group):
		var item: RefCounted = ItemRegistry.find(str(CraftCatalog.find(rid)["result"]))
		if _only_mine and item != null and item.is_equipment() and not item.classes.is_empty() \
				and not c.class_id in item.classes:
			continue
		out.append(rid)
	return out


func refresh() -> void:
	_fill_groups()
	_fill_list()
	_fill_detail()


func _fill_groups() -> void:
	for child in _groups_box.get_children():
		child.queue_free()
	for g: Array in CraftCatalog.GROUPS:
		if g[2] != _station or _recipes_in(str(g[0])).is_empty():
			continue
		var b := UIStyle.make_button(str(g[1]), g[0] == _group, 14, Vector2(0, 34))
		b.pressed.connect(func() -> void:
			_group = str(g[0])
			_selected = ""
			refresh())
		_groups_box.add_child(b)
	if _station == "smed":
		var mine := UIStyle.make_button("Bare for meg" if _only_mine else "Alle klasser", false, 13, Vector2(0, 34))
		mine.pressed.connect(func() -> void:
			_only_mine = not _only_mine
			refresh())
		_groups_box.add_child(mine)


func _fill_list() -> void:
	for child in _list.get_children():
		child.queue_free()
	var c := _character()
	var ids := _recipes_in(_group)
	if _selected == "" or not _selected in ids:
		_selected = ids[0] if not ids.is_empty() else ""
	for rid: String in ids:
		var rec := CraftCatalog.find(rid)
		var item: RefCounted = ItemRegistry.find(str(rec["result"]))
		var known: bool = c.knows_recipe(rid)
		var ready := Crafting.craft_block_reason(c, rid, _max_level) == ""
		var row := Button.new()
		row.custom_minimum_size = Vector2(0, 50)
		row.focus_mode = Control.FOCUS_NONE
		var sel := rid == _selected
		var style := UIStyle.panel(Color(0.16, 0.12, 0.09, 0.95) if sel else Color(0.08, 0.06, 0.05, 0.9),
			Color.WHITE if sel else Color(item.rarity_color(), 0.6 if known else 0.25), 8, 2 if sel else 1)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			row.add_theme_stylebox_override(state, style)
		row.pressed.connect(func() -> void:
			_selected = rid
			_fill_list()
			_fill_detail())
		_list.add_child(row)
		var h := HBoxContainer.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 5
		h.offset_right = -5
		h.add_theme_constant_override("separation", 8)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(h)
		var icon := ItemIcon.new()
		icon.custom_minimum_size = Vector2(40, 40)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.set_item(item, int(rec["count"]))
		icon.dimmed = not known
		h.add_child(icon)
		var texts := VBoxContainer.new()
		texts.add_theme_constant_override("separation", 0)
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.alignment = BoxContainer.ALIGNMENT_CENTER
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(texts)
		var name_label := UIStyle.make_label(item.display_name, 15,
			item.rarity_color().lightened(0.15) if known else Color(1, 1, 1, 0.45), 3)
		name_label.clip_text = true
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.add_child(name_label)
		var state_text := "Nivå %d" % int(rec["level"])
		var state_color := Color(1, 1, 1, 0.6)
		if not known:
			state_text += "  -  Låst"
			state_color = Color("ff9a8a")
		elif ready:
			state_text += "  -  Klar til å lages"
			state_color = Color("7dffb2")
		var st := UIStyle.make_label(state_text, 12, state_color, 2)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.add_child(st)
	if ids.is_empty():
		_list.add_child(UIStyle.make_label("Ingen oppskrifter her.", 15, Color(1, 1, 1, 0.6), 3))


func _fill_detail() -> void:
	for child in _detail.get_children():
		child.queue_free()
	if _selected == "":
		return
	var c := _character()
	var rec := CraftCatalog.find(_selected)
	var item: RefCounted = ItemRegistry.find(str(rec["result"]))
	var count := int(rec["count"])
	# Preview of what will be made.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	_detail.add_child(top)
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(72, 72)
	icon.set_item(item, count)
	top.add_child(icon)
	_preview = icon
	var head := VBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	_text(head, item.display_name + (" x%d" % count if count > 1 else ""), 19, item.rarity_color().lightened(0.15))
	_text(head, ItemText.type_line(item), 13, Color(1, 1, 1, 0.7))
	if item.is_equipment():
		var block := ""
		if not item.classes.is_empty() and not c.class_id in item.classes:
			block = " (ikke din klasse)"
		_text(head, ItemText.requirement_line(item) + block, 13, Color("ff9a8a") if block != "" else Color(1, 1, 1, 0.7))
	# What it gives.
	if item.is_equipment():
		var worn: RefCounted = c.equipment.item_in(item.category)
		for line: Array in ItemText.compare_lines(item, worn):
			_text(_detail, str(line[0]), 15, line[1])
		for line: Array in ItemText.effect_lines(item):
			_text(_detail, str(line[0]), 14, line[1])
		if worn != null:
			_text(_detail, "(sammenlignet med %s)" % worn.display_name, 12, Color(1, 1, 1, 0.5))
	else:
		_text(_detail, ItemText.short_stats(item), 15, Color("e8e0cc"))
	_text(_detail, item.description, 13, Color(1, 1, 1, 0.6), 330)
	# Materials and gold.
	_text(_detail, "Materialer:", 16, UIStyle.GOLD)
	for m: Dictionary in Crafting.material_status(c, rec["materials"]):
		var mat: RefCounted = ItemRegistry.find(str(m["id"]))
		var ok := int(m["have"]) >= int(m["need"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_detail.add_child(row)
		var mi := ItemIcon.new()
		mi.custom_minimum_size = Vector2(30, 30)
		mi.set_item(mat, 1)
		row.add_child(mi)
		var text := "%s  %d / %d" % [mat.display_name, int(m["have"]), int(m["need"])]
		if not ok:
			text += "  (mangler %d)" % (int(m["need"]) - int(m["have"]))
		var l := UIStyle.make_label(text, 14, Color("7dffb2") if ok else Color("ff8a7a"), 3)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
	var gold_ok: bool = c.gold >= int(rec["gold"])
	_text(_detail, "Pris: %d gull  (du har %d)" % [int(rec["gold"]), c.gold], 15,
		Color("ffd76a") if gold_ok else Color("ff8a7a"))
	var reason := Crafting.craft_block_reason(c, _selected, _max_level)
	if reason != "":
		_text(_detail, reason, 14, Color("ffb08a"), 330)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	_detail.add_child(buttons)
	var verb := "Brygg" if _station == "alkymist" else "Smi"
	var scroll := CraftCatalog.scroll_for(_selected)
	if not c.knows_recipe(_selected) and scroll != "" and c.inventory.count_of(scroll) > 0:
		# The scroll is in the bag: learn it right here.
		var learn := UIStyle.make_button("Lær oppskriften", true, 17, Vector2(190, 48))
		learn.pressed.connect(_learn.bind(scroll))
		buttons.add_child(learn)
	else:
		var b := UIStyle.make_button(verb, reason == "", 18, Vector2(150, 48))
		b.disabled = reason != ""
		b.pressed.connect(_craft)
		buttons.add_child(b)


func _text(parent: Node, text: String, size: int, color: Color, wrap: float = 0.0) -> Label:
	var l := UIStyle.make_label(text, size, color, 3)
	if wrap > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(wrap, 0)
	parent.add_child(l)
	return l


func _learn(scroll: String) -> void:
	var c := _character()
	for i in c.inventory.entries.size():
		if str(c.inventory.entries[i]["id"]) == scroll:
			var result := GameState.use_item(i)
			changed.emit(str(result["text"]))
			refresh()
			return


func _craft() -> void:
	# One craft at a time: fast double clicks cannot craft twice.
	if _busy:
		return
	_busy = true
	var result := GameState.craft(_selected, _max_level)
	if not result["ok"]:
		_busy = false
		changed.emit(str(result["text"]))
		refresh()
		return
	await _celebrate()
	_busy = false
	changed.emit(str(result["text"]))
	refresh()


## A short flash and sparks around the preview when something is made.
func _celebrate() -> void:
	if not is_instance_valid(_preview):
		return
	var icon := _preview
	icon.pivot_offset = icon.size * 0.5
	var flash := ColorRect.new()
	flash.color = Color(1.0, 0.85, 0.4, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.add_child(flash)
	var sparks := CPUParticles2D.new()
	sparks.position = icon.size * 0.5
	sparks.amount = 26
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.lifetime = 0.7
	sparks.spread = 180.0
	sparks.initial_velocity_min = 60.0
	sparks.initial_velocity_max = 150.0
	sparks.gravity = Vector2(0, 180)
	sparks.scale_amount_min = 3.0
	sparks.scale_amount_max = 5.0
	sparks.color = Color("ffd76a")
	icon.add_child(sparks)
	sparks.emitting = true
	var tw := create_tween()
	tw.tween_property(icon, "scale", Vector2.ONE * 1.25, 0.15).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(flash, "color:a", 0.7, 0.12)
	tw.tween_property(icon, "scale", Vector2.ONE, 0.25)
	tw.parallel().tween_property(flash, "color:a", 0.0, 0.3)
	await tw.finished
