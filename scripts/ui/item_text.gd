extends RefCounted
## Norwegian texts about items: type line, requirements and the comparison
## with what is equipped. Shared by the inventory, reward and battle screens.

const ItemData := preload("res://scripts/data/item_data.gd")
const Equipment := preload("res://scripts/core/equipment.gd")
const ClassRegistry := preload("res://scripts/data/class_registry.gd")


## "Sjelden  -  Våpen (Stav)".
static func type_line(item: RefCounted) -> String:
	var kind: String = item.category_name()
	if item.gear_type != "" and item.gear_type != kind:
		kind += " (%s)" % item.gear_type
	return "%s  -  %s" % [item.rarity_name(), kind]


## "Krever nivå 4  -  Kriger, Paladin" (only for gear).
static func requirement_line(item: RefCounted) -> String:
	if not item.is_equipment():
		return ""
	var who := "Alle klasser"
	if not item.classes.is_empty():
		var names: Array[String] = []
		for c: String in item.classes:
			var cls: Resource = ClassRegistry.find(c)
			names.append(cls.display_name if cls != null else c)
		who = ", ".join(names)
	return "Krever nivå %d  -  %s" % [item.level_required, who]


## Per stat: the item's bonus and the change compared with `other`
## (the item worn in the same slot, or null). Returns [[text, color], ...].
static func compare_lines(item: RefCounted, other: RefCounted) -> Array:
	var out: Array = []
	for key: String in ItemData.STAT_KEYS:
		var mine: int = item.bonus(key)
		var theirs: int = other.bonus(key) if other != null else 0
		if mine == 0 and theirs == 0:
			continue
		var text := "%+d %s" % [mine, ItemData.STAT_NAMES[key]]
		var color := Color("e8e0cc")
		if other != null and other != item:
			var diff := mine - theirs
			if diff > 0:
				text += "   (+%d)" % diff
				color = Color("7dffb2")
			elif diff < 0:
				text += "   (%d)" % diff
				color = Color("ff8a7a")
			else:
				text += "   (lik)"
		out.append([text, color])
	return out


## "+12 Angrep, +3 Forsvar" in one line ("" for items without bonuses).
static func short_stats(item: RefCounted) -> String:
	if item.is_consumable():
		return item.use_text()
	return item.bonus_text(", ")
