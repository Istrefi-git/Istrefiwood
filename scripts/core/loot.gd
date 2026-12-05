extends RefCounted
## Rolls the loot of a beaten monster from loot_tables.gd.

const LootTables := preload("res://scripts/data/loot_tables.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")

## Gear the hero's class can wear is this many times as likely in a pool.
const CLASS_BIAS := 3.0


## Returns {"gold": int, "items": [[item id, count], ...]}.
## `character` (optional) decides quest drops and the class bias.
static func roll(monster: Resource, level: int, rng: RandomNumberGenerator, character: RefCounted = null) -> Dictionary:
	var table := LootTables.find(str(monster.id))
	var result := {"gold": 0, "items": []}
	if table.is_empty():
		return result
	var gold_range: Array = table.get("gold", [0, 0])
	var extra := float(table.get("gold_per_level", 0.0)) * maxi(0, level - int(monster.base_level))
	result["gold"] = rng.randi_range(int(gold_range[0]), int(gold_range[1])) + roundi(extra)

	for drop: Dictionary in table.get("drops", []):
		var item_id := str(drop["item"])
		if drop.has("quest"):
			if character == null or not character.quests.is_active(str(drop["quest"])) \
					or not character.quests.needs_item(item_id, character):
				continue
		if rng.randf() >= float(drop.get("chance", 0.0)):
			continue
		var count_range: Array = drop.get("count", [1, 1])
		_add(result["items"], item_id, rng.randi_range(int(count_range[0]), int(count_range[1])))

	for gear_roll: Dictionary in table.get("gear_rolls", []):
		if rng.randf() >= float(gear_roll.get("chance", 0.0)):
			continue
		var picked := _pick(gear_roll.get("pool", []), rng, character)
		if picked != "":
			_add(result["items"], picked, 1)
	return result


static func _pick(pool: Array, rng: RandomNumberGenerator, character: RefCounted) -> String:
	var weights: Array[float] = []
	var total := 0.0
	for entry: Array in pool:
		var w := float(entry[1])
		var item: RefCounted = ItemRegistry.find(str(entry[0]))
		if item == null:
			w = 0.0
		elif character != null and (item.classes.is_empty() or character.class_id in item.classes):
			w *= CLASS_BIAS
		weights.append(w)
		total += w
	if total <= 0.0:
		return ""
	var r := rng.randf() * total
	for i in pool.size():
		r -= weights[i]
		if r < 0.0:
			return str(pool[i][0])
	return str(pool[pool.size() - 1][0])


static func _add(items: Array, item_id: String, count: int) -> void:
	if count <= 0:
		return
	for pair: Array in items:
		if pair[0] == item_id:
			pair[1] += count
			return
	items.append([item_id, count])
