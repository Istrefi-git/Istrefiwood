extends RefCounted
## Rows of won items (icon, name in rarity colour, type and bonuses), used
## by the quest reward screen and the battle victory screen.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const ItemIcon := preload("res://scripts/ui/item_icon.gd")
const ItemText := preload("res://scripts/ui/item_text.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")


## Adds one row per [item id, count] to `parent`. `icon_size` in pixels.
static func add_rows(parent: Control, items: Array, icon_size: float = 46.0, width: float = 420.0) -> void:
	for pair: Array in items:
		var item: RefCounted = ItemRegistry.find(str(pair[0]))
		if item == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		parent.add_child(row)
		var icon := ItemIcon.new()
		icon.custom_minimum_size = Vector2(icon_size, icon_size)
		icon.set_item(item, int(pair[1]))
		row.add_child(icon)
		var text := VBoxContainer.new()
		text.add_theme_constant_override("separation", -2)
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text.custom_minimum_size = Vector2(width - icon_size - 10, 0)
		row.add_child(text)
		var name_text: String = item.display_name + (" x%d" % int(pair[1]) if int(pair[1]) > 1 else "")
		text.add_child(UIStyle.make_label(name_text, 17, item.rarity_color().lightened(0.15), 3))
		var detail: String = ItemText.type_line(item)
		var stats: String = ItemText.short_stats(item)
		if stats != "":
			detail += "   " + stats
		var detail_label := UIStyle.make_label(detail, 12, Color(1, 1, 1, 0.72), 2)
		detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(detail_label)
