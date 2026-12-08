extends RefCounted
## Chests (area_data.gd `chests`): the six kinds and what is inside them.
## chest.gd shows a chest; GameState.open_chest() opens it.
##
## Kinds ("tier"):
##   vanlig   a plain wooden chest: some gold, potions, maybe gear
##   sjelden  iron-bound: always gear, often good gear
##   magisk   glowing with runes: good gear and often a rare piece
##   skjult   hidden away (secret rooms, off the paths): a rare piece
##   dungeon  deep in a dungeon: good gear, gold, sometimes a set piece
##   boss     opens after the boss of the place is beaten: the boss's
##            treasure (a set piece you do not have yet), once per victory
##
## No duplicates: a chest is marked opened and the game is saved in the same
## step, and the dice are seeded by the chest and the hero, so loading an
## older moment never rolls a chest again with a better result.

const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const GearCatalog := preload("res://scripts/data/gear_catalog.gd")
const Loot := preload("res://scripts/core/loot.gd")
const MonsterCurve := preload("res://scripts/data/monster_curve.gd")
const MaterialDrops := preload("res://scripts/data/material_drops.gd")
const CraftCatalog := preload("res://scripts/data/craft_catalog.gd")

## Per kind:
##   name, color      shown above the chest
##   gold             x the gold of one monster of the chest's level
##   potions          [helsedrikk min, max], mana: chance of a mana potion
##   gear             {chance, rarity weights Vanlig .. Mytisk}
##   rare             chance of a rare piece (gear_catalog.gd RARE) near the level
##   set              chance of a set piece of your class (chests of level 33+)
const TIERS := {
	"vanlig": {"name": "Kiste", "color": "c8a070", "gold": 4.0, "potions": [0, 1], "mana": 0.3,
		"gear": {"chance": 0.4, "rarity": [45, 45, 10, 0, 0]}, "rare": 0.0, "set": 0.0},
	"sjelden": {"name": "Sjelden kiste", "color": "7fb8ff", "gold": 7.0, "potions": [1, 2], "mana": 0.5,
		"gear": {"chance": 1.0, "rarity": [0, 55, 40, 5, 0]}, "rare": 0.1, "set": 0.0},
	"magisk": {"name": "Magisk kiste", "color": "c58cff", "gold": 9.0, "potions": [1, 2], "mana": 1.0,
		"gear": {"chance": 1.0, "rarity": [0, 15, 55, 30, 0]}, "rare": 0.4, "set": 0.1},
	"skjult": {"name": "Skjult kiste", "color": "ffd76a", "gold": 10.0, "potions": [1, 2], "mana": 0.6,
		"gear": {"chance": 0.7, "rarity": [0, 20, 55, 25, 0]}, "rare": 1.0, "set": 0.35},
	"dungeon": {"name": "Gammel kiste", "color": "a8e0a0", "gold": 9.0, "potions": [1, 3], "mana": 0.7,
		"gear": {"chance": 1.0, "rarity": [0, 25, 50, 25, 0]}, "rare": 0.25, "set": 0.3},
	"boss": {"name": "Skattkiste", "color": "ffb347", "gold": 14.0, "potions": [2, 3], "mana": 1.0,
		"gear": {"chance": 1.0, "rarity": [0, 0, 50, 45, 5]}, "rare": 0.5, "set": 0.0},
}

## Boss treasures: monster -> the pieces its chest gives, one you do not
## own yet per victory ("class_set" = the set of your class).
const BOSS_TREASURE := {
	"gruvens_herre": ["gruveherrens_hansker", "gruveherrens_stovler", "gruveherrens_lykt"],
	"den_falne_vokteren": ["class_set", "vokterens_hjerte"],
	# Phase 10: Askelandet. "class_set_60" = the level 60 set of your class,
	# "class_named_<level>" = the named weapon of your class at that level
	# (the level 50 and 70 ones are quest rewards instead).
	"svovelmoren": ["askeringen"],
	"obsidianvokteren": ["class_set_60", "lavahjertet"],
	"askefyrsten": ["dragebeinsamulett", "class_set_60"],
}
## Set pieces start appearing in chests of this level.
const SET_LEVEL := 33
## Phase 10: from this chest level the level 60 sets appear instead.
const SET_LEVEL_60 := 55


static func info(tier: String) -> Dictionary:
	return TIERS.get(tier, TIERS["vanlig"])


## The level of a chest's contents: the monsters of its place.
static func chest_level(area: Resource) -> int:
	if area == null:
		return 1
	var r := AreaRegistry.level_range(area)
	if r.y <= 0:
		return 1
	return roundi((r.x + r.y) * 0.5)


## The monster of the boss encounter a boss chest belongs to ("" if none).
static func boss_monster(area: Resource, chest: Dictionary) -> String:
	var encounter_id := str(chest.get("boss", ""))
	if area == null or encounter_id == "":
		return ""
	for e: Dictionary in area.encounters:
		if str(e.get("id", "")) == encounter_id:
			return str(e["monster"])
	return ""


## "opened" value saved for a chest: true, or for boss chests the number of
## victories over that boss when it was opened.
static func flag_of(chest_id: String) -> String:
	return "chest_" + chest_id


## Can it be opened now? Boss chests need a victory that has not been looted.
static func is_available(area: Resource, chest: Dictionary, flags: Dictionary) -> bool:
	var need := str(chest.get("requires_flag", ""))
	if need != "" and not flags.get(need, false):
		return false
	var opened: Variant = flags.get(flag_of(str(chest.get("id", ""))))
	if str(chest.get("tier", "")) == "boss" or chest.has("boss"):
		var monster := boss_monster(area, chest)
		var wins := int(flags.get("boss_count_" + monster, 0))
		if wins <= 0 and flags.get("boss_" + monster, false):
			wins = 1
		var looted := 0 if opened == null else (1 if typeof(opened) == TYPE_BOOL else int(opened))
		return wins > looted
	return opened == null or not opened


## True if the boss of a boss chest has been beaten at least once.
static func boss_beaten(area: Resource, chest: Dictionary, flags: Dictionary) -> bool:
	return flags.get("boss_" + boss_monster(area, chest), false)


## What opening it gives: {"gold": int, "items": [[id, count], ...]}.
## `open_index`: how many times this chest was opened before (boss chests).
static func roll(area: Resource, chest: Dictionary, character: RefCounted, open_index: int = 0) -> Dictionary:
	var tier := str(chest.get("tier", "vanlig"))
	var t := info(tier)
	var level := chest_level(area)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|%s|%d" % [str(chest.get("id", "")), character.character_name, character.class_id, open_index])
	var items: Array = []
	var gold := roundi(MonsterCurve.gold(level) * float(t["gold"]) * rng.randf_range(0.85, 1.15))

	var p: Array = t["potions"]
	Loot._add(items, "helsedrikk", rng.randi_range(int(p[0]), int(p[1])))
	if rng.randf() < float(t["mana"]):
		Loot._add(items, "manadrikk", 1)

	var g: Dictionary = t["gear"]
	if rng.randf() < float(g["chance"]):
		var id := Loot.pick_level_gear(level, g["rarity"], rng, character)
		if id != "":
			Loot._add(items, id, 1)

	if tier == "boss":
		var treasure := _boss_treasure(boss_monster(area, chest), character)
		if treasure != "":
			Loot._add(items, treasure, 1)
	if level >= SET_LEVEL and rng.randf() < float(t["set"]):
		var piece := _missing_set_piece(character, rng, level)
		if piece != "":
			Loot._add(items, piece, 1)
	if rng.randf() < float(t["rare"]):
		var rare := _rare_near(level, character, rng)
		if rare != "":
			Loot._add(items, rare, 1)
	# Phase 7: crafting materials and sometimes a recipe scroll.
	MaterialDrops.roll_into(items, MaterialDrops.CHEST.get(tier, []), level, rng)
	if rng.randf() < float(MaterialDrops.CHEST_SCROLL.get(tier, 0.0)):
		var scroll := _scroll_near(level, character, rng)
		if scroll != "":
			Loot._add(items, scroll, 1)
	return {"gold": gold, "items": items}


## A scroll for a "chest" recipe of about this level that the hero neither
## knows nor carries ("" = none left).
static func _scroll_near(level: int, character: RefCounted, rng: RandomNumberGenerator) -> String:
	var pool: Array = []
	for rid: String in CraftCatalog.recipes():
		var rec: Dictionary = CraftCatalog.recipes()[rid]
		if str(rec["unlock"].get("type", "")) != "chest" or int(rec["level"]) > level + 5:
			continue
		var made: RefCounted = ItemRegistry.find(str(rec["result"]))
		if made != null and not made.classes.is_empty() and not character.class_id in made.classes:
			continue
		var scroll := CraftCatalog.scroll_for(rid)
		if scroll == "" or not ItemRegistry.exists(scroll) or character.knows_recipe(rid) or _owns(character, scroll):
			continue
		pool.append(scroll)
	if pool.is_empty():
		return ""
	return str(pool[rng.randi() % pool.size()])


## Owned in any form: in the bag or worn, plain or upgraded ("+N").
static func _owns(character: RefCounted, item_id: String) -> bool:
	for e: Dictionary in character.inventory.entries:
		var bag_item: RefCounted = ItemRegistry.find(str(e["id"]))
		if bag_item != null and bag_item.plain_id() == item_id:
			return true
	var item: RefCounted = ItemRegistry.find(item_id)
	if item == null:
		return false
	var worn: RefCounted = character.equipment.item_in(item.category)
	return worn != null and worn.plain_id() == item_id


## The next boss piece the hero does not have ("" = has them all).
static func _boss_treasure(monster: String, character: RefCounted) -> String:
	for entry: String in BOSS_TREASURE.get(monster, []):
		if entry == "class_set" or entry == "class_set_60":
			var set_id := _class_set(character.class_id) if entry == "class_set" else _class_set_60(character.class_id)
			for id: String in GearCatalog.set_items(set_id):
				if not _owns(character, id):
					return id
		elif entry.begins_with("class_named_"):
			var named := _class_named(character.class_id, int(entry.trim_prefix("class_named_")))
			if named != "" and not _owns(character, named):
				return named
		elif ItemRegistry.exists(entry) and not _owns(character, entry) and Loot.usable(entry, character):
			return entry
	return ""


static func _class_set(class_id: String) -> String:
	var s: Array = GearCatalog.CLASS_SETS.get(class_id, [])
	return str(s[0]) if not s.is_empty() else ""


## Phase 10: the level 60 set of a class ("" if none).
static func _class_set_60(class_id: String) -> String:
	var s: Array = GearCatalog.CLASS_SETS_60.get(class_id, [])
	return str(s[0]) if not s.is_empty() else ""


## Phase 10: the named weapon of a class at a level ("" if none).
static func _class_named(class_id: String, level: int) -> String:
	for id: String in GearCatalog.NAMED:
		var n: Dictionary = GearCatalog.NAMED[id]
		if str(n["class"]) == class_id and int(n["level"]) == level:
			return id
	return ""


## Set pieces of a chest: the level 35 set, from level 55 the level 60 set.
static func _missing_set_piece(character: RefCounted, rng: RandomNumberGenerator, level: int = 0) -> String:
	var missing: Array = []
	var set_id := _class_set_60(character.class_id) if level >= SET_LEVEL_60 else _class_set(character.class_id)
	for id: String in GearCatalog.set_items(set_id):
		if not _owns(character, id):
			missing.append(id)
	if missing.is_empty():
		return ""
	return str(missing[rng.randi() % missing.size()])


## A rare piece of about this level that the hero does not have yet.
static func _rare_near(level: int, character: RefCounted, rng: RandomNumberGenerator) -> String:
	var pool: Array = []
	for id: String in GearCatalog.RARE:
		var r: Dictionary = GearCatalog.RARE[id]
		var l := int(r["level"])
		if r.has("set") or l > level + 3 or l < level - 12 or _owns(character, id):
			continue
		if not Loot.usable(id, character):
			continue
		pool.append(id)
	if pool.is_empty():
		return ""
	return str(pool[rng.randi() % pool.size()])
