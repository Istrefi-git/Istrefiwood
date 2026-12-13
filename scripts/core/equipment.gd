extends RefCounted
## What the hero wears: one item id per slot (item_data.gd EQUIP_SLOTS).
## Only stores ids and sums up their bonuses; moving items between the bag
## and the slots is done by character_data.gd (equip_from_inventory /
## unequip_to_inventory) so an item is always in exactly one place.

const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const ItemData := preload("res://scripts/data/item_data.gd")
const ClassRegistry := preload("res://scripts/data/class_registry.gd")
const GearCatalog := preload("res://scripts/data/gear_catalog.gd")

## Slot id -> item id ("" = empty).
var slots: Dictionary = {}


func _init() -> void:
	for slot: String in ItemData.EQUIP_SLOTS:
		slots[slot] = ""


func item_in(slot: String) -> RefCounted:
	var id: String = slots.get(slot, "")
	return ItemRegistry.find(id) if id != "" else null


func is_empty(slot: String) -> bool:
	return str(slots.get(slot, "")) == ""


## Sum of all bonuses of the worn items: {stat: int}.
func total_bonuses() -> Dictionary:
	var out := {}
	for key: String in ItemData.STAT_KEYS:
		out[key] = 0
	for slot: String in slots.keys():
		var item := item_in(slot)
		if item == null:
			continue
		for key: String in ItemData.STAT_KEYS:
			out[key] += item.bonus(key)
	for bonus: Dictionary in active_set_bonuses():
		var stats: Dictionary = bonus.get("stats", {})
		for key: String in stats:
			out[key] = int(out.get(key, 0)) + int(stats[key])
	return out


## Worn pieces per set: {set id: count}.
func set_counts() -> Dictionary:
	var out := {}
	for slot: String in slots.keys():
		var item := item_in(slot)
		if item != null and item.set_id != "":
			out[item.set_id] = int(out.get(item.set_id, 0)) + 1
	return out


## The set bonuses reached right now: [{set, pieces, stats, effects}].
func active_set_bonuses() -> Array:
	var out: Array = []
	var counts := set_counts()
	for set_id: String in counts:
		var bonus: Dictionary = GearCatalog.SETS.get(set_id, {}).get("bonus", {})
		for need: int in bonus:
			if int(counts[set_id]) >= need:
				var b: Dictionary = (bonus[need] as Dictionary).duplicate(true)
				b["set"] = set_id
				b["pieces"] = need
				out.append(b)
	return out


## All effects of the worn items and set bonuses added together.
func total_effects() -> Dictionary:
	var out := {}
	for slot: String in slots.keys():
		var item := item_in(slot)
		if item != null:
			add_effects(out, item.effects)
	for bonus: Dictionary in active_set_bonuses():
		add_effects(out, bonus.get("effects", {}))
	return out


static func add_effects(into: Dictionary, fx: Dictionary) -> void:
	for key: String in fx:
		if key == "vs" or key == "on_hit":
			# Dictionaries of shares (family or status effect -> share) add up per key.
			var sub: Dictionary = (into.get(key, {}) as Dictionary).duplicate()
			for k: String in fx[key]:
				sub[k] = float(sub.get(k, 0.0)) + float(fx[key][k])
			into[key] = sub
		else:
			into[key] = float(into.get(key, 0.0)) + float(fx[key])


## Why this character cannot wear the item ("" = it can).
static func block_reason(item: RefCounted, class_id: String, level: int) -> String:
	if item == null or not item.is_equipment():
		return "Dette kan ikke tas på."
	if not item.classes.is_empty() and not class_id in item.classes:
		var names: Array[String] = []
		for c: String in item.classes:
			var cls: Resource = ClassRegistry.find(c)
			names.append(cls.display_name if cls != null else c)
		var kind: String = item.gear_type if item.gear_type != "" else item.category_name()
		return "%s kan bare brukes av %s." % [kind, " og ".join(names)]
	if level < item.level_required:
		return "Krever nivå %d (du er nivå %d)." % [item.level_required, level]
	return ""


func to_dict() -> Dictionary:
	return slots.duplicate()


## Restores from a save, skipping unknown items and items in the wrong slot.
func load_dict(data: Variant) -> void:
	_init()
	if typeof(data) != TYPE_DICTIONARY:
		return
	for slot: String in ItemData.EQUIP_SLOTS:
		var id := str(data.get(slot, ""))
		var item: RefCounted = ItemRegistry.find(id)
		if item != null and item.category == slot:
			slots[slot] = id
		elif item != null and item.category == "ring" and slot == "tilbehor" and str(slots["ring"]) == "":
			# Old saves wore rings in the shared accessory slot.
			slots["ring"] = id
