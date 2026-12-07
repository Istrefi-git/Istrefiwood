extends RefCounted
## Rolls the loot of a beaten monster from loot_tables.gd.

const LootTables := preload("res://scripts/data/loot_tables.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const MonsterCurve := preload("res://scripts/data/monster_curve.gd")
const MaterialDrops := preload("res://scripts/data/material_drops.gd")

## Gear the hero's class can wear is this many times as likely in a pool.
## (Phase 9.5: gear for other classes no longer drops at all, see usable().)
const CLASS_BIAS := 3.0
## Level-based gear drops ("gear" in catalogue loot) pick items whose level
## is at most this many levels below the monster (and never above it).
const GEAR_LEVEL_WINDOW := 6


## Returns {"gold": int, "items": [[item id, count], ...]}.
## `character` (optional) decides quest drops and the class bias.
static func roll(monster: Resource, level: int, rng: RandomNumberGenerator, character: RefCounted = null) -> Dictionary:
	var table := LootTables.find(str(monster.id))
	var result := {"gold": 0, "items": []}
	if table.is_empty():
		return result
	if table.has("gold_mult"):
		result["gold"] = maxi(1, roundi(MonsterCurve.gold(level) * float(table["gold_mult"]) * rng.randf_range(0.8, 1.25)))
	else:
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
		if not usable(item_id, character):
			continue
		var count_range: Array = drop.get("count", [1, 1])
		_add(result["items"], item_id, rng.randi_range(int(count_range[0]), int(count_range[1])))

	for gear_roll: Dictionary in table.get("gear_rolls", []):
		if rng.randf() >= float(gear_roll.get("chance", 0.0)):
			continue
		var picked := _pick(gear_roll.get("pool", []), rng, character)
		if picked != "":
			_add(result["items"], picked, 1)
	var gear: Dictionary = table.get("gear", {})
	if not gear.is_empty() and rng.randf() < float(gear.get("chance", 0.0)):
		var found := pick_level_gear(level, gear.get("rarity", [1]), rng, character)
		if found != "":
			_add(result["items"], found, 1)
	# Crafting materials (phase 7), rolled after everything else.
	MaterialDrops.roll_into(result["items"],
		MaterialDrops.for_monster(str(monster.id), str(monster.get("family")), bool(monster.get("is_boss"))), level, rng)
	return result


## One piece of gear for a monster of `level`: rarity by `rarity_weights`
## (index = rarity), then an item of that rarity from the level window,
## with the hero's class three times as likely. Items marked "no_drop"
## (shop wares and quest rewards) never drop. Falls back to lower rarities.
static func pick_level_gear(level: int, rarity_weights: Array, rng: RandomNumberGenerator,
		character: RefCounted = null) -> String:
	var total := 0.0
	for w in rarity_weights:
		total += float(w)
	if total <= 0.0:
		return ""
	var r := rng.randf() * total
	var rarity := 0
	for i in rarity_weights.size():
		r -= float(rarity_weights[i])
		if r < 0.0:
			rarity = i
			break
	while rarity >= 0:
		var pool: Array = []
		for item: RefCounted in ItemRegistry.get_all():
			if not item.is_equipment() or item.rarity != rarity or item.get("no_drop"):
				continue
			if item.level_required > level or item.level_required < level - GEAR_LEVEL_WINDOW:
				continue
			pool.append([item.id, 1.0])
		if not pool.is_empty():
			return _pick(pool, rng, character)
		rarity -= 1
	return ""


## True if the hero can wear this item (anything that is not gear, and gear
## without a class list, counts as usable). Without a hero: always true.
## Loot only ever hands out gear the hero's own class can use, so the bag
## does not fill up with swords for a mage.
static func usable(item_id: String, character: RefCounted) -> bool:
	if character == null:
		return true
	var item: RefCounted = ItemRegistry.find(item_id)
	if item == null or not item.is_equipment() or item.classes.is_empty():
		return true
	return str(character.class_id) in item.classes


static func _pick(pool: Array, rng: RandomNumberGenerator, character: RefCounted) -> String:
	var weights: Array[float] = []
	var total := 0.0
	for entry: Array in pool:
		var w := float(entry[1])
		var item: RefCounted = ItemRegistry.find(str(entry[0]))
		if item == null or not usable(str(entry[0]), character):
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
