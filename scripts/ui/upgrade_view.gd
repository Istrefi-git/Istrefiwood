extends HBoxContainer
## The upgrade tab of the smith's window (phase 7): pick a piece (worn or in
## the bag) on the left; the right side shows its level (+0 .. +10), the
## stats now and after the next step side by side, the materials (have /
## need), the gold and the button. Upgrades always succeed.
## Emits `changed(message)` after an upgrade so the window updates its gold.

signal changed(message: String)

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const ItemIcon := preload("res://scripts/ui/item_icon.gd")
const ItemData := preload("res://scripts/data/item_data.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const UpgradeRules := preload("res://scripts/data/upgrade_rules.gd")
const Crafting := preload("res://scripts/core/crafting.gd")

const UP_COLOR := Color("7dffb2")

## {"slot": id} or {"bag": index}; {} = nothing chosen.
var _where: Dictionary = {}
var _busy := false
var _list: VBoxContainer
var _detail: VBoxContainer
var _big_icon: Control


func setup() -> void:
	add_theme_constant_override("separation", 12)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(300, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var right := ScrollContainer.new()
	right.custom_minimum_size = Vector2(380, 400)
	right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(right)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 6)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(_detail)
	refresh()


func _character() -> RefCounted:
	return GameState.character


## Every piece that could be upgraded: worn first, then the bag.
func _candidates() -> Array:
	var c := _character()
	var out: Array = []
	for slot: String in ItemData.EQUIP_SLOTS:
		if c.equipment.item_in(slot) != null:
			out.append({"slot": slot})
	for i in c.inventory.entries.size():
		var item: RefCounted = c.inventory.item_at(i)
		if UpgradeRules.can_upgrade_item(item):
			out.append({"bag": i})
	return out


func refresh() -> void:
	var list := _candidates()
	if _where.is_empty() or Crafting.item_at(_character(), _where) == null or not _where in list:
		_where = list[0] if not list.is_empty() else {}
	_fill_list(list)
	_fill_detail()


func _fill_list(list: Array) -> void:
	for child in _list.get_children():
		child.queue_free()
	var c := _character()
	if list.is_empty():
		_list.add_child(UIStyle.make_label("Du har ikke noe utstyr å oppgradere.", 15, Color(1, 1, 1, 0.6), 3))
		return
	for where: Dictionary in list:
		var item: RefCounted = Crafting.item_at(c, where)
		var sel: bool = where == _where
		var row := Button.new()
		row.custom_minimum_size = Vector2(0, 50)
		row.focus_mode = Control.FOCUS_NONE
		var style := UIStyle.panel(Color(0.16, 0.12, 0.09, 0.95) if sel else Color(0.08, 0.06, 0.05, 0.9),
			Color.WHITE if sel else Color(item.rarity_color(), 0.55), 8, 2 if sel else 1)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			row.add_theme_stylebox_override(state, style)
		row.pressed.connect(func() -> void:
			_where = where
			_fill_list(_candidates())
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
		icon.set_item(item, 1)
		icon.equipped = where.has("slot")
		h.add_child(icon)
		var texts := VBoxContainer.new()
		texts.add_theme_constant_override("separation", 0)
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.alignment = BoxContainer.ALIGNMENT_CENTER
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(texts)
		var name_label := UIStyle.make_label(item.display_name, 15, item.rarity_color().lightened(0.15), 3)
		name_label.clip_text = true
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.add_child(name_label)
		var where_text := "På deg  -  %s" % ItemData.SLOT_NAMES[item.category] if where.has("slot") else "I sekken"
		if int(item.upgrade) >= UpgradeRules.MAX_UPGRADE:
			where_text += "  -  MAKS"
		var wl := UIStyle.make_label(where_text, 12, Color(1, 1, 1, 0.6), 2)
		wl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.add_child(wl)


func _fill_detail() -> void:
	for child in _detail.get_children():
		child.queue_free()
	var c := _character()
	var item: RefCounted = Crafting.item_at(c, _where) if not _where.is_empty() else null
	if item == null:
		return
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	_detail.add_child(top)
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(72, 72)
	icon.set_item(item, 1)
	top.add_child(icon)
	_big_icon = icon
	var head := VBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	_text(head, item.display_name, 19, item.rarity_color().lightened(0.15))
	_text(head, "%s  -  %s" % [item.rarity_name(), ItemData.SLOT_NAMES[item.category]], 13, Color(1, 1, 1, 0.7))
	_pips(head, int(item.upgrade))

	var next := UpgradeRules.next_step(item)
	if not next["ok"]:
		_text(_detail, str(next["reason"]), 16, Color("ffd76a"), 360)
		_stat_table(item, null)
		return
	var step := int(next["step"])
	var after: RefCounted = ItemRegistry.find(UpgradeRules.id_for(item.plain_id(), step))
	_text(_detail, "Neste trinn: +%d  (%s)" % [step, UpgradeRules.BAND_NAMES[step]], 16, UIStyle.GOLD)
	_stat_table(item, after)
	_text(_detail, "Materialer:", 16, UIStyle.GOLD)
	for m: Dictionary in Crafting.material_status(c, next["materials"]):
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
		var l := UIStyle.make_label(text, 14, UP_COLOR if ok else Color("ff8a7a"), 3)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
	var gold := int(next["gold"])
	_text(_detail, "Pris: %d gull  (du har %d)" % [gold, c.gold], 15, Color("ffd76a") if c.gold >= gold else Color("ff8a7a"))
	_text(_detail, "Oppgraderingen lykkes alltid. Ingenting kan gå i stykker.", 12, Color(1, 1, 1, 0.55), 360)
	var reason := Crafting.upgrade_block_reason(c, _where)
	if reason != "":
		_text(_detail, reason, 14, Color("ffb08a"), 360)
	var b := UIStyle.make_button("Oppgrader til +%d" % step, reason == "", 18, Vector2(220, 50))
	b.disabled = reason != ""
	b.pressed.connect(_upgrade)
	_detail.add_child(b)


## Ten little boxes: filled up to the current level.
func _pips(parent: Node, level: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	parent.add_child(row)
	for i in UpgradeRules.MAX_UPGRADE:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(16, 12)
		var on := i < level
		var color := Color("ffd76a") if i < 9 else Color("ff9a2e")
		pip.add_theme_stylebox_override("panel", UIStyle.panel(color if on else Color(0.2, 0.16, 0.12, 0.9),
			color.darkened(0.4), 3, 1))
		row.add_child(pip)
	var t := UIStyle.make_label("+%d / +%d" % [level, UpgradeRules.MAX_UPGRADE], 13, Color("ffd76a"), 3)
	row.add_child(t)


## Stat | Nå | Etter: the comparison, gains in green.
func _stat_table(now: RefCounted, after: RefCounted) -> void:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 2)
	_detail.add_child(grid)
	for h: String in ["", "Nå", "Etter" if after != null else "", ""]:
		grid.add_child(UIStyle.make_label(h, 14, UIStyle.GOLD, 3))
	for key: String in ItemData.STAT_KEYS:
		var a: int = now.bonus(key)
		var b: int = after.bonus(key) if after != null else a
		if a == 0 and b == 0:
			continue
		grid.add_child(UIStyle.make_label(ItemData.STAT_NAMES[key], 15, UIStyle.PARCHMENT, 3))
		grid.add_child(UIStyle.make_label("%+d" % a, 15, Color("e8e0cc"), 3))
		grid.add_child(UIStyle.make_label("%+d" % b if after != null else "", 15, UP_COLOR if b > a else Color("e8e0cc"), 3))
		grid.add_child(UIStyle.make_label("(+%d)" % (b - a) if b > a else "", 14, UP_COLOR, 3))


func _text(parent: Node, text: String, size: int, color: Color, wrap: float = 0.0) -> Label:
	var l := UIStyle.make_label(text, size, color, 3)
	if wrap > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(wrap, 0)
	parent.add_child(l)
	return l


func _upgrade() -> void:
	if _busy:
		return
	_busy = true
	var result := GameState.upgrade_item(_where)
	if result["ok"] and _where.has("bag"):
		# Keep the same piece selected (its slot may have moved).
		var c := _character()
		for i in c.inventory.entries.size():
			if str(c.inventory.entries[i]["id"]) == str(result["item"]):
				_where = {"bag": i}
				break
	if result["ok"]:
		await _celebrate()
	_busy = false
	changed.emit(str(result["text"]))
	refresh()


func _celebrate() -> void:
	if not is_instance_valid(_big_icon):
		return
	var icon := _big_icon
	icon.pivot_offset = icon.size * 0.5
	var sparks := CPUParticles2D.new()
	sparks.position = icon.size * 0.5
	sparks.amount = 30
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.lifetime = 0.7
	sparks.spread = 180.0
	sparks.initial_velocity_min = 70.0
	sparks.initial_velocity_max = 160.0
	sparks.gravity = Vector2(0, 200)
	sparks.scale_amount_min = 3.0
	sparks.scale_amount_max = 5.0
	sparks.color = Color("ffb347")
	icon.add_child(sparks)
	sparks.emitting = true
	var tw := create_tween()
	tw.tween_property(icon, "scale", Vector2.ONE * 1.3, 0.15).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(icon, "modulate", Color(1.6, 1.4, 1.0), 0.15)
	tw.tween_property(icon, "scale", Vector2.ONE, 0.25)
	tw.parallel().tween_property(icon, "modulate", Color.WHITE, 0.3)
	await tw.finished
