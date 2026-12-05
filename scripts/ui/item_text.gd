extends RefCounted
## Norwegian texts about items: type line, requirements and the comparison
## with what is equipped. Shared by the inventory, reward and battle screens.

const ItemData := preload("res://scripts/data/item_data.gd")
const Equipment := preload("res://scripts/core/equipment.gd")
const ClassRegistry := preload("res://scripts/data/class_registry.gd")
const GearCatalog := preload("res://scripts/data/gear_catalog.gd")

const EFFECT_COLOR := Color("8fd8ff")
const SET_COLOR := Color("7dffb2")
const SET_OFF_COLOR := Color(1, 1, 1, 0.45)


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


## The item's special effects: [[text, color], ...].
static func effect_lines(item: RefCounted) -> Array:
	var out: Array = []
	for t: String in ItemData.effect_texts(item.effects):
		out.append([t, EFFECT_COLOR])
	return out


## The set the item belongs to: name with worn pieces, then each bonus,
## bright when reached. `equipment` may be null.
static func set_lines(item: RefCounted, equipment: RefCounted) -> Array:
	var out: Array = []
	if item.set_id == "":
		return out
	var info: Dictionary = GearCatalog.SETS.get(item.set_id, {})
	var total := GearCatalog.set_items(item.set_id).size()
	var worn: int = int(equipment.set_counts().get(item.set_id, 0)) if equipment != null else 0
	out.append(["Sett: %s (%d/%d)" % [str(info.get("name", item.set_id)), worn, total], SET_COLOR])
	var bonus: Dictionary = info.get("bonus", {})
	var needs: Array = bonus.keys()
	needs.sort()
	for need: int in needs:
		var b: Dictionary = bonus[need]
		var parts: Array[String] = []
		var stats: Dictionary = b.get("stats", {})
		for key: String in ItemData.STAT_KEYS:
			if stats.has(key):
				parts.append("%+d %s" % [int(stats[key]), ItemData.STAT_NAMES[key]])
		parts.append_array(ItemData.effect_texts(b.get("effects", {})))
		out.append(["  %d deler: %s" % [need, ", ".join(parts)], SET_COLOR if worn >= need else SET_OFF_COLOR])
	return out
