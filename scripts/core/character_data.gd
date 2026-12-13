extends RefCounted
## All persistent data of one player character, plus the foundation of the
## level system. Converted to/from a Dictionary for saving.

const ClassRegistry := preload("res://scripts/data/class_registry.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const Inventory := preload("res://scripts/core/inventory.gd")
const Equipment := preload("res://scripts/core/equipment.gd")
const QuestLog := preload("res://scripts/core/quest_log.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const ItemData := preload("res://scripts/data/item_data.gd")
const CraftCatalog := preload("res://scripts/data/craft_catalog.gd")
const PathCatalog := preload("res://scripts/data/path_catalog.gd")

## Phase 10: raised from 50 (the new region and gear go up to level 70).
const MAX_LEVEL := 70
## XP to the next level: BASE_XP + XP_LINEAR * (L-1) + XP_SQUARE * (L-1)^2.
## (Phase 6: replaces the old x1.5 curve, which made level 40 unreachable.)
const BASE_XP := 100
const XP_LINEAR := 50
const XP_SQUARE := 12
const START_POTIONS := 3
## Health potions are "helsedrikk" items in the bag (one stack).
const MAX_POTIONS := 100
const HEALTH_POTION_ID := "helsedrikk"
const MANA_POTION_ID := "manadrikk"
## Version of the saved character layout (2 = inventory, gear, gold, quests,
## 3 = new XP curve: the XP bar is recalculated from the level on loading).
const SAVE_VERSION := 3
## The hero carries at most this many attacks into battle.
const MAX_EQUIPPED_SKILLS := 4

var character_name := ""
## The bag, worn gear and quests (see their scripts).
var inventory := Inventory.new()
var equipment := Equipment.new()
var quests := QuestLog.new()
## Sølvmynter, the everyday money (kept under the name `gold` for old saves).
var gold := 0
## Gullmynter: extremely rare, for exclusive wares only (currency.gd).
var gold_coins := 0
## Items won while the bag was full, waiting to be collected: [[id, count]].
var pending_rewards: Array = []
var class_id := ""
var level := 1
var xp := 0
var xp_to_next_level := BASE_XP
var health := 0
## BASE stats from class and level (gear is added on top: get_total_stats()).
var max_health := 0
var mana := 0
var max_mana := 0
var attack := 0
var defense := 0
var speed := 0
## Health potions carried (the "helsedrikk" items in the bag).
var potions: int:
	get:
		return inventory.count_of(HEALTH_POTION_ID)
	set(value):
		_set_item_count(HEALTH_POTION_ID, clampi(value, 0, MAX_POTIONS))
## Mana potions carried (the "manadrikk" items in the bag).
var mana_potions: int:
	get:
		return inventory.count_of(MANA_POTION_ID)
	set(value):
		_set_item_count(MANA_POTION_ID, maxi(0, value))
## Ids of the attacks taken into battle (at most MAX_EQUIPPED_SKILLS).
var equipped_skills: Array[String] = []
## Ids of every attack the hero has learned.
var learned_skills: Array[String] = []
## Newly learned attacks the player still has to place (all slots were full).
var pending_skills: Array[String] = []
## Attacks learned (and equipped right away) by the latest add_xp() call.
var recently_learned: Array[String] = []
## Phase 7: recipes (and recipe books) learned from quests, bosses, chests
## and shops. Recipes unlocked by level are known without being listed.
var learned_recipes: Array[String] = []
## Active elixirs: stat key -> {"pct": share, "battles": battles left}.
var buffs: Dictionary = {}
## Phase 10: bag upgrades bought (0-3, +BAG_STEP slots each) and the town
## storage ("Lager"), shared by every town.
var bag_upgrades := 0
var stash := Inventory.new()
const BAG_STEP := 10
const MAX_BAG_UPGRADES := 4
const STASH_CAPACITY := 60

## Phase 10: the chosen specialisation (path_catalog.gd id, "" = none yet).
var path := ""
## Phase 10: trained attacks {skill id: rank (2..MAX_RANK)}. Rank 1 is not stored.
var skill_ranks: Dictionary = {}


## Initialises a brand new level 1 character of the given class.
func setup_new(new_name: String, class_data: Resource) -> void:
	character_name = new_name
	class_id = class_data.id
	level = 1
	xp = 0
	xp_to_next_level = xp_required_for_level(1)
	var stats: Dictionary = class_data.get_start_stats()
	max_health = stats["max_health"]
	max_mana = stats["max_mana"]
	attack = stats["attack"]
	defense = stats["defense"]
	speed = stats["speed"]
	health = max_health
	mana = max_mana
	inventory = Inventory.new()
	equipment = Equipment.new()
	quests = QuestLog.new()
	gold = 0
	gold_coins = 0
	pending_rewards = []
	potions = START_POTIONS
	learned_skills = class_data.starting_skill_ids()
	equipped_skills = learned_skills.duplicate()
	pending_skills = []
	recently_learned = []
	learned_recipes = []
	buffs = {}
	path = ""
	skill_ranks = {}
	bag_upgrades = 0
	stash = Inventory.new()
	stash.capacity = STASH_CAPACITY


func get_class_data() -> Resource:
	return ClassRegistry.find_or_default(class_id)


## XP needed to go from `for_level` to the next level.
static func xp_required_for_level(for_level: int) -> int:
	var n := maxi(0, for_level - 1)
	return BASE_XP + XP_LINEAR * n + XP_SQUARE * n * n


## Adds XP and applies any level-ups. Returns the number of levels gained.
func add_xp(amount: int) -> int:
	recently_learned = []
	if amount <= 0 or level >= MAX_LEVEL:
		return 0
	xp += amount
	var gained := 0
	while xp >= xp_to_next_level and level < MAX_LEVEL:
		xp -= xp_to_next_level
		_level_up()
		gained += 1
	if level >= MAX_LEVEL:
		xp = 0
	return gained


func _level_up() -> void:
	var cls := get_class_data()
	level += 1
	xp_to_next_level = xp_required_for_level(level)
	max_health += cls.health_per_level
	max_mana += cls.mana_per_level
	attack += cls.attack_per_level
	defense += cls.defense_per_level
	speed += cls.speed_per_level
	health = get_max_health()
	mana = get_max_mana()
	for skill: Resource in cls.skills_unlocked_at(level, path):
		_learn_skill(skill.id)


# -----------------------------------------------------------------------------
# Attacks
# -----------------------------------------------------------------------------

## Learns an attack: equipped right away if a slot is free, otherwise it
## waits in pending_skills until the player decides what to replace.
func _learn_skill(skill_id: String) -> void:
	if skill_id in learned_skills:
		return
	learned_skills.append(skill_id)
	if equipped_skills.size() < MAX_EQUIPPED_SKILLS:
		equipped_skills.append(skill_id)
		recently_learned.append(skill_id)
	elif not skill_id in pending_skills:
		pending_skills.append(skill_id)


## The equipped attacks as skill resources (in slot order). Trained attacks
## come as copies carrying their rank (the shared resources never change).
func get_equipped_skills() -> Array[Resource]:
	var out: Array[Resource] = []
	for id: String in equipped_skills:
		var skill := skill_with_rank(id)
		if skill != null:
			out.append(skill)
	return out


## The attack `id` at the hero's rank (a copy when trained), or null.
func skill_with_rank(id: String) -> Resource:
	var skill: Resource = get_class_data().find_skill(id)
	if skill == null:
		return null
	var r := rank_of(id)
	if r > 1:
		skill = skill.duplicate()
		skill.rank = r
	return skill


# -----------------------------------------------------------------------------
# Phase 10: skill points and ranks
# -----------------------------------------------------------------------------

## One skill point per level after the first.
func skill_points_total() -> int:
	return maxi(0, level - 1)


func skill_points_spent() -> int:
	var n := 0
	for id: String in skill_ranks:
		var r := int(skill_ranks[id])
		for k in range(1, r):
			n += rank_cost_from(k)
	return n


func skill_points_free() -> int:
	return maxi(0, skill_points_total() - skill_points_spent())


func rank_of(id: String) -> int:
	return clampi(int(skill_ranks.get(id, 1)), 1, CombatRules.MAX_RANK)


## Points to go from rank `r` to r + 1 (1, 2, 3, 4).
static func rank_cost_from(r: int) -> int:
	return r


## Why `id` cannot be trained now ("" = it can).
func rank_up_block_reason(id: String) -> String:
	if not id in learned_skills:
		return "Du kan ikke det angrepet."
	var r := rank_of(id)
	if r >= CombatRules.MAX_RANK:
		return "Angrepet er allerede på høyeste rang."
	if skill_points_free() < rank_cost_from(r):
		return "Du trenger %d ferdighetspoeng." % rank_cost_from(r)
	return ""


func rank_up(id: String) -> String:
	var reason := rank_up_block_reason(id)
	if reason == "":
		skill_ranks[id] = rank_of(id) + 1
	return reason


## Takes back every skill point (ranks back to 1).
func reset_ranks() -> void:
	skill_ranks = {}


# -----------------------------------------------------------------------------
# Phase 10: paths (specialisations)
# -----------------------------------------------------------------------------

func path_unlocked() -> bool:
	return level >= PathCatalog.PATH_LEVEL


## True when the hero may pick a path but has not done so yet.
func path_ready() -> bool:
	return path_unlocked() and path == ""


func path_data() -> Dictionary:
	return PathCatalog.find_path(path) if path != "" else {}


## Gold to switch to the other path (choosing the first one is free).
func path_change_cost() -> int:
	return 0 if path == "" else level * 40


func choose_path_block_reason(path_id: String) -> String:
	if not path_unlocked():
		return "Du kan velge retning på nivå %d." % PathCatalog.PATH_LEVEL
	if PathCatalog.class_of_path(path_id) != class_id:
		return "Den retningen hører ikke til klassen din."
	if path_id == path:
		return "Du har allerede valgt den retningen."
	if gold < path_change_cost():
		return "Du trenger %d sølv for å bytte retning." % path_change_cost()
	return ""


## Picks (or switches to) a path: the old path's attacks and their ranks are
## forgotten, the new path's attacks up to this level are learned.
func choose_path(path_id: String) -> String:
	var reason := choose_path_block_reason(path_id)
	if reason != "":
		return reason
	gold -= path_change_cost()
	var cls := get_class_data()
	if path != "":
		for s: Resource in PathCatalog.skills_for_path(path):
			learned_skills.erase(s.id)
			pending_skills.erase(s.id)
			skill_ranks.erase(s.id)
			var slot := equipped_skills.find(s.id)
			if slot >= 0:
				equipped_skills.remove_at(slot)
	path = path_id
	recently_learned = []
	for s: Resource in cls.skills:
		if str(s.path) == path_id and int(s.unlock_level) <= level:
			_learn_skill(s.id)
	_keep_free_attack()
	health = mini(health, get_max_health())
	mana = mini(mana, get_max_mana())
	return ""


## The path's lasting bonus {"stats": {..}, "effects": {..}}.
func path_bonus() -> Dictionary:
	return path_data().get("bonus", {})


## Always keep one attack that costs no mana among the equipped ones.
func _keep_free_attack() -> void:
	var cls := get_class_data()
	if equipped_skills.is_empty():
		equipped_skills = cls.starting_skill_ids()
	for skill: Resource in get_equipped_skills():
		if CombatRules.skill_mana_cost(skill) == 0:
			return
	var free_id: String = cls.starting_skill_ids()[0]
	if not free_id in equipped_skills:
		if equipped_skills.size() < MAX_EQUIPPED_SKILLS:
			equipped_skills.append(free_id)
		else:
			equipped_skills[equipped_skills.size() - 1] = free_id


## Why `new_id` may not go into `slot` ("" = allowed). The hero must always
## keep at least one attack that costs no mana, so a fight can never end
## with nothing to attack with.
func replace_block_reason(slot: int, new_id: String) -> String:
	if slot < 0 or slot >= equipped_skills.size():
		return "Ugyldig plass."
	var cls := get_class_data()
	for i in equipped_skills.size():
		var id: String = new_id if i == slot else equipped_skills[i]
		if CombatRules.skill_mana_cost(cls.find_skill(id)) == 0:
			return ""
	return "Du må beholde minst ett angrep som ikke koster mana."


## Puts a pending attack in `slot` (replacing the attack there), or keeps the
## current attacks with slot = -1. Returns false if not allowed.
func resolve_pending_skill(skill_id: String, slot: int) -> bool:
	if not skill_id in pending_skills:
		return false
	if slot >= 0:
		if replace_block_reason(slot, skill_id) != "":
			return false
		equipped_skills[slot] = skill_id
	pending_skills.erase(skill_id)
	return true


func set_health(value: int) -> void:
	health = clampi(value, 0, get_max_health())


func set_mana(value: int) -> void:
	mana = clampi(value, 0, get_max_mana())


func to_dict() -> Dictionary:
	return {
		"name": character_name,
		"class_id": class_id,
		"level": level,
		"xp": xp,
		"xp_to_next_level": xp_to_next_level,
		"health": health,
		"max_health": max_health,
		"mana": mana,
		"max_mana": max_mana,
		"attack": attack,
		"defense": defense,
		"speed": speed,
		"potions": potions,
		"skills": equipped_skills.duplicate(),
		"learned_skills": learned_skills.duplicate(),
		"pending_skills": pending_skills.duplicate(),
		"save_version": SAVE_VERSION,
		"gold": gold,
		"gold_coins": gold_coins,
		"inventory": inventory.to_array(),
		"equipment": equipment.to_dict(),
		"quests": quests.to_dict(),
		"pending_rewards": pending_rewards.duplicate(true),
		"learned_recipes": learned_recipes.duplicate(),
		"buffs": buffs.duplicate(true),
		"path": path,
		"skill_ranks": skill_ranks.duplicate(),
		"bag_upgrades": bag_upgrades,
		"stash": stash.to_array(),
	}


## Loads values from a saved dictionary. Missing or broken values fall back
## to the class's starting stats, so older save files keep working.
func load_dict(data: Dictionary) -> void:
	class_id = str(data.get("class_id", ClassRegistry.DEFAULT_CLASS_ID))
	var cls := get_class_data()
	class_id = cls.id
	setup_new(str(data.get("name", "Helt")), cls)
	level = clampi(int(data.get("level", 1)), 1, MAX_LEVEL)
	# The XP bar always follows the current curve (older saves used another
	# one): the level is kept, progress inside it is capped.
	xp_to_next_level = xp_required_for_level(level)
	xp = clampi(int(data.get("xp", 0)), 0, xp_to_next_level - 1)
	max_health = maxi(1, int(data.get("max_health", max_health)))
	max_mana = maxi(0, int(data.get("max_mana", max_mana)))
	attack = int(data.get("attack", attack))
	defense = int(data.get("defense", defense))
	speed = int(data.get("speed", speed))
	_load_items(data)
	_load_path(data)
	health = clampi(int(data.get("health", get_max_health())), 0, get_max_health())
	mana = clampi(int(data.get("mana", get_max_mana())), 0, get_max_mana())
	_load_skills(data)
	_load_ranks(data)
	_load_crafting(data)


## Phase 10: the chosen path (only one of the hero's own class counts).
func _load_path(data: Dictionary) -> void:
	path = str(data.get("path", ""))
	if path != "" and (PathCatalog.class_of_path(path) != class_id or not path_unlocked()):
		path = ""


## Phase 10: trained attacks. Unknown attacks and impossible ranks are
## dropped; if more points were spent than the hero has, all are refunded.
func _load_ranks(data: Dictionary) -> void:
	skill_ranks = {}
	var saved: Variant = data.get("skill_ranks", {})
	if typeof(saved) == TYPE_DICTIONARY:
		for key: Variant in saved:
			var id := str(key)
			var r := clampi(int(saved[key]), 1, CombatRules.MAX_RANK)
			if r > 1 and id in learned_skills:
				skill_ranks[id] = r
	if skill_points_spent() > skill_points_total():
		skill_ranks = {}


## Learned recipes and active elixirs (both missing in older saves).
func _load_crafting(data: Dictionary) -> void:
	learned_recipes = []
	var saved: Variant = data.get("learned_recipes", [])
	if typeof(saved) == TYPE_ARRAY:
		for v: Variant in saved:
			var key := str(v)
			if not key in learned_recipes and (CraftCatalog.exists(key) or CraftCatalog.BOOKS.has(key)):
				learned_recipes.append(key)
	buffs = {}
	var b: Variant = data.get("buffs", {})
	if typeof(b) == TYPE_DICTIONARY:
		for key: Variant in b:
			var e: Variant = b[key]
			if str(key) in ItemData.STAT_KEYS and typeof(e) == TYPE_DICTIONARY and int(e.get("battles", 0)) > 0:
				buffs[str(key)] = {"pct": clampf(float(e.get("pct", 0.0)), 0.0, 0.5), "battles": mini(int(e["battles"]), 10)}


## Reads gold, bag, gear, quests and waiting rewards. Saves from before the
## inventory (no "inventory" key) keep their health potions: they become
## "helsedrikk" items in an otherwise empty bag.
func _load_items(data: Dictionary) -> void:
	inventory = Inventory.new()
	# Phase 10: bigger bags and the town storage (missing in older saves).
	bag_upgrades = clampi(int(data.get("bag_upgrades", 0)), 0, MAX_BAG_UPGRADES)
	inventory.capacity = Inventory.DEFAULT_CAPACITY + BAG_STEP * bag_upgrades
	stash = Inventory.new()
	stash.capacity = STASH_CAPACITY
	stash.load_array(data.get("stash", []))
	equipment = Equipment.new()
	quests = QuestLog.new()
	gold = maxi(0, int(data.get("gold", 0)))
	gold_coins = maxi(0, int(data.get("gold_coins", 0)))
	if data.has("inventory"):
		inventory.load_array(data["inventory"])
	else:
		potions = clampi(int(data.get("potions", START_POTIONS)), 0, MAX_POTIONS)
	equipment.load_dict(data.get("equipment", {}))
	quests.load_dict(data.get("quests", {}))
	pending_rewards = []
	var saved: Variant = data.get("pending_rewards", [])
	if typeof(saved) == TYPE_ARRAY:
		for pair: Variant in saved:
			if typeof(pair) == TYPE_ARRAY and pair.size() == 2 and ItemRegistry.exists(str(pair[0])) and int(pair[1]) > 0:
				pending_rewards.append([str(pair[0]), int(pair[1])])


## Reads the attacks from a save. Saves from before the attack system (no
## "skills" key) get every attack up to their level: the first four are
## equipped and the rest wait for the player's choice.
func _load_skills(data: Dictionary) -> void:
	var cls := get_class_data()
	var valid := func(list: Variant) -> Array[String]:
		var out: Array[String] = []
		if typeof(list) == TYPE_ARRAY:
			for v: Variant in list:
				var id := str(v)
				if cls.find_skill(id) != null and not id in out:
					out.append(id)
		return out
	if data.has("skills"):
		learned_skills = valid.call(data.get("learned_skills", []))
		equipped_skills = valid.call(data.get("skills", []))
		pending_skills = valid.call(data.get("pending_skills", []))
	else:
		learned_skills = []
		equipped_skills = []
		pending_skills = []
	# Attacks of another path (or before a path was chosen) are not known.
	for list: Array in [learned_skills, equipped_skills, pending_skills]:
		for id: String in (list as Array).duplicate():
			var s: Resource = cls.find_skill(id)
			if s != null and not cls.on_path(s, path):
				(list as Array).erase(id)
	# Starting attacks and anything unlocked up to this level are known.
	for skill: Resource in cls.skills:
		if int(skill.unlock_level) <= level and not skill.id in learned_skills and cls.on_path(skill, path):
			_learn_skill(skill.id)
	recently_learned = []
	for id: String in equipped_skills:
		if not id in learned_skills:
			learned_skills.append(id)
	if equipped_skills.size() > MAX_EQUIPPED_SKILLS:
		equipped_skills.resize(MAX_EQUIPPED_SKILLS)
	for id: String in pending_skills.duplicate():
		if id in equipped_skills:
			pending_skills.erase(id)
	if equipped_skills.is_empty():
		equipped_skills = cls.starting_skill_ids()
	# Always keep one attack that costs no mana.
	var has_free := false
	for skill: Resource in get_equipped_skills():
		has_free = has_free or CombatRules.skill_mana_cost(skill) == 0
	if not has_free:
		equipped_skills[equipped_skills.size() - 1] = cls.starting_skill_ids()[0]


## Adds potions up to the limit. Returns how many were actually added.
func add_potions(amount: int) -> int:
	var added := clampi(amount, 0, mini(MAX_POTIONS - potions, inventory.space_for(HEALTH_POTION_ID)))
	inventory.add(HEALTH_POTION_ID, added)
	return added


func _set_item_count(item_id: String, value: int) -> void:
	var have := inventory.count_of(item_id)
	if value > have:
		inventory.add(item_id, value - have)
	elif value < have:
		inventory.remove(item_id, have - value)


# -----------------------------------------------------------------------------
# Stats: base (class + level) + gear = total
# -----------------------------------------------------------------------------

## The ONE place where the hero's real stats are worked out: the base stats
## from class and level plus the bonuses of everything worn. Gear never
## changes the base values, so taking it off always gives them back.
## Phase 10: the path's bonus multiplies the total (base + gear).
func get_total_stats() -> Dictionary:
	var bonus := equipment.total_bonuses()
	var pct: Dictionary = path_bonus().get("stats", {})
	var f := func(key: String) -> float: return 1.0 + float(pct.get(key, 0.0))
	return {
		"max_health": maxi(1, roundi((max_health + int(bonus["max_health"])) * f.call("max_health"))),
		"max_mana": maxi(0, roundi((max_mana + int(bonus["max_mana"])) * f.call("max_mana"))),
		"attack": maxi(1, roundi((attack + int(bonus["attack"])) * f.call("attack"))),
		"defense": maxi(0, roundi((defense + int(bonus["defense"])) * f.call("defense"))),
		"speed": maxi(1, roundi((speed + int(bonus["speed"])) * f.call("speed"))),
	}


## Special effects of the worn gear and set bonuses (gear_catalog.gd), plus
## the path's effects (phase 10).
func get_effects() -> Dictionary:
	var fx: Dictionary = equipment.total_effects()
	var extra: Dictionary = path_bonus().get("effects", {})
	if extra.is_empty():
		return fx
	fx = fx.duplicate(true)
	for key: String in extra:
		fx[key] = float(fx.get(key, 0.0)) + float(extra[key])
	return fx


func get_base_stats() -> Dictionary:
	return {"max_health": max_health, "max_mana": max_mana, "attack": attack, "defense": defense, "speed": speed}


func get_max_health() -> int:
	return int(get_total_stats()["max_health"])


func get_max_mana() -> int:
	return int(get_total_stats()["max_mana"])


## Health and mana never exceed the (new) maximum after a gear change.
func _clamp_to_totals() -> void:
	health = clampi(health, 0, get_max_health())
	mana = clampi(mana, 0, get_max_mana())


# -----------------------------------------------------------------------------
# Gear
# -----------------------------------------------------------------------------

## Why the item in bag slot `index` cannot be worn ("" = it can).
func equip_block_reason(index: int) -> String:
	var item := inventory.item_at(index)
	if item == null:
		return "Ingen gjenstand her."
	return Equipment.block_reason(item, class_id, level)


## Wears the item in bag slot `index`. Whatever was in that equipment slot
## goes back into the bag in its place, so nothing is ever lost or copied.
## Returns "" on success, otherwise the reason.
func equip_from_inventory(index: int) -> String:
	var reason := equip_block_reason(index)
	if reason != "":
		return reason
	var item := inventory.item_at(index)
	var slot: String = item.category
	var old_id: String = equipment.slots[slot]
	inventory.remove_at(index, 1)
	if old_id != "":
		inventory.entries.insert(mini(index, inventory.entries.size()), {"id": old_id, "count": 1})
	equipment.slots[slot] = item.id
	_clamp_to_totals()
	return ""


## Takes off the item in `slot` and puts it in the bag. Returns "" on
## success, otherwise the reason (e.g. the bag is full).
func unequip_to_inventory(slot: String) -> String:
	var id: String = equipment.slots.get(slot, "")
	if id == "":
		return "Ingenting å ta av."
	if inventory.space_for(id) <= 0:
		return "Inventaret er fullt."
	inventory.add(id, 1)
	equipment.slots[slot] = ""
	_clamp_to_totals()
	return ""


# -----------------------------------------------------------------------------
# Consumables, gold and rewards
# -----------------------------------------------------------------------------

## Drinks the potion in bag slot `index` outside battle. Returns a message
## for the player; `ok` in the result says whether it was used.
func use_item(index: int) -> Dictionary:
	var item := inventory.item_at(index)
	if item == null or not item.is_consumable():
		return {"ok": false, "text": "Denne gjenstanden kan ikke brukes."}
	match item.use_effect:
		"heal":
			if health >= get_max_health():
				return {"ok": false, "text": "Helsen din er allerede full."}
			var before := health
			set_health(health + maxi(item.use_min, roundi(get_max_health() * item.use_percent)))
			inventory.remove_at(index, 1)
			return {"ok": true, "text": "+%d helse" % (health - before)}
		"mana":
			if mana >= get_max_mana():
				return {"ok": false, "text": "Manaen din er allerede full."}
			var before := mana
			set_mana(mana + maxi(item.use_min, roundi(get_max_mana() * item.use_percent)))
			inventory.remove_at(index, 1)
			return {"ok": true, "text": "+%d mana" % (mana - before)}
		"buff":
			var now: Dictionary = buffs.get(item.buff, {})
			if float(now.get("pct", 0.0)) > item.buff_pct:
				return {"ok": false, "text": "Du har allerede en sterkere eliksir for %s." % str(ItemData.STAT_NAMES[item.buff]).to_lower()}
			buffs[item.buff] = {"pct": item.buff_pct, "battles": item.buff_battles}
			inventory.remove_at(index, 1)
			return {"ok": true, "text": "%s: %s" % [item.display_name, item.use_text()]}
		"bag":
			if bag_upgrades >= item.bag_tier:
				return {"ok": false, "text": "Sekken din er allerede minst like stor."}
			if bag_upgrades < item.bag_tier - 1:
				return {"ok": false, "text": "Du må ha den mindre sekken først."}
			inventory.remove_at(index, 1)
			bag_upgrades = item.bag_tier
			inventory.capacity = Inventory.DEFAULT_CAPACITY + BAG_STEP * bag_upgrades
			return {"ok": true, "text": "Sekken har nå %d plasser!" % inventory.capacity}
		"recipe":
			var learned := learn_recipes(item.recipe)
			if learned.is_empty():
				return {"ok": false, "text": "Du kan allerede denne oppskriften."}
			inventory.remove_at(index, 1)
			return {"ok": true, "text": "Ny oppskrift: %s" % ", ".join(recipe_names(learned))}
	return {"ok": false, "text": "Denne gjenstanden kan ikke brukes."}


## Income (loot, quests, selling). Gold never goes below zero.
func add_gold(amount: int) -> void:
	gold = maxi(0, gold + amount)


## Gold coins (rare): income and the one way they are spent.
func add_gold_coins(amount: int) -> void:
	gold_coins = maxi(0, gold_coins + amount)


func spend_gold_coins(amount: int) -> bool:
	if amount < 0 or amount > gold_coins:
		return false
	gold_coins -= amount
	return true


## The ONE way silver is spent (shops, crafting, upgrades, inn): takes it only
## if there is enough. Returns false and changes nothing otherwise.
func spend_gold(amount: int) -> bool:
	if amount < 0 or amount > gold:
		return false
	gold -= amount
	return true


# -----------------------------------------------------------------------------
# Elixirs
# -----------------------------------------------------------------------------

## Multiplier for a stat from active elixirs (1.0 = none).
func buff_mult(stat: String) -> float:
	var e: Dictionary = buffs.get(stat, {})
	return 1.0 + float(e.get("pct", 0.0)) if int(e.get("battles", 0)) > 0 else 1.0


## One battle has been fought: every elixir has one battle less left.
func tick_buffs() -> void:
	for key: String in buffs.keys():
		buffs[key]["battles"] = int(buffs[key]["battles"]) - 1
		if int(buffs[key]["battles"]) <= 0:
			buffs.erase(key)


## "+12 % angrep (3 kamper)" per active elixir.
func buff_texts() -> Array[String]:
	var out: Array[String] = []
	for key: String in ItemData.STAT_KEYS:
		if buffs.has(key):
			var e: Dictionary = buffs[key]
			out.append("+%d %% %s (%d %s)" % [roundi(float(e["pct"]) * 100.0), str(ItemData.STAT_NAMES[key]).to_lower(),
				int(e["battles"]), "kamp" if int(e["battles"]) == 1 else "kamper"])
	return out


## All health (or mana) potions in the bag, of every strength.
func count_category(category: String) -> int:
	var n := 0
	for e: Dictionary in inventory.entries:
		var item := ItemRegistry.find(str(e["id"]))
		if item != null and item.category == category:
			n += int(e["count"])
	return n


# -----------------------------------------------------------------------------
# Recipes
# -----------------------------------------------------------------------------

func knows_recipe(recipe_id: String) -> bool:
	var rec := CraftCatalog.find(recipe_id)
	if rec.is_empty():
		return false
	var u: Dictionary = rec["unlock"]
	if str(u.get("type", "level")) == "level":
		return true
	return recipe_id in learned_recipes or (u.has("book") and str(u["book"]) in learned_recipes)


## True if every recipe a scroll (recipe or book id) teaches is known.
func knows_all_taught(key: String) -> bool:
	for rid: String in CraftCatalog.taught_by(key):
		if not knows_recipe(rid):
			return false
	return true


## Learns a recipe or a whole book (a scroll's `recipe`). Returns the recipe
## ids that were new.
func learn_recipes(key: String) -> Array[String]:
	var new_ones: Array[String] = []
	for rid: String in CraftCatalog.taught_by(key):
		if not knows_recipe(rid):
			new_ones.append(rid)
	if new_ones.is_empty():
		return new_ones
	if CraftCatalog.BOOKS.has(key):
		learned_recipes.append(key)
	else:
		for rid: String in new_ones:
			learned_recipes.append(rid)
	return new_ones


## Learns the recipes a quest or a boss unlocks (`kind` "quest" / "boss").
func learn_unlocked_by(kind: String, id: String) -> Array[String]:
	var out: Array[String] = []
	for rid: String in CraftCatalog.recipes():
		var u: Dictionary = CraftCatalog.recipes()[rid]["unlock"]
		if str(u.get("type", "")) == kind and str(u.get("quest" if kind == "quest" else "monster", "")) == id:
			out.append_array(learn_recipes(rid))
	return out


## Brings recipes in line with what the hero has already done (quests handed
## in and bosses beaten before phase 7), so no unlock is ever missed.
func sync_recipe_unlocks(flags: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for rid: String in CraftCatalog.recipes():
		var u: Dictionary = CraftCatalog.recipes()[rid]["unlock"]
		match str(u.get("type", "")):
			"quest":
				if quests.is_completed(str(u["quest"])):
					out.append_array(learn_recipes(rid))
			"boss":
				if flags.get("boss_" + str(u["monster"]), false):
					out.append_array(learn_recipes(rid))
	return out


static func recipe_names(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for rid: String in ids:
		var item := ItemRegistry.find(str(CraftCatalog.find(rid).get("result", "")))
		out.append(item.display_name if item != null else rid)
	return out


## Puts won items in the bag. What does not fit is kept in pending_rewards
## (never lost). Returns {"added": [[id, n]], "pending": [[id, n]]}.
func receive_items(items: Array) -> Dictionary:
	var report := {"added": [], "pending": []}
	for pair: Array in items:
		var id := str(pair[0])
		var count := int(pair[1])
		if not ItemRegistry.exists(id) or count <= 0:
			continue
		var added := inventory.add(id, count)
		if added > 0:
			report["added"].append([id, added])
		if count - added > 0:
			report["pending"].append([id, count - added])
			_add_pending(id, count - added)
	return report


func _add_pending(id: String, count: int) -> void:
	for pair: Array in pending_rewards:
		if pair[0] == id:
			pair[1] += count
			return
	pending_rewards.append([id, count])


func pending_count() -> int:
	var n := 0
	for pair: Array in pending_rewards:
		n += int(pair[1])
	return n


## Moves waiting rewards into the bag as far as there is room.
## Returns the [[id, n]] that were collected.
func collect_pending_rewards() -> Array:
	var collected: Array = []
	for pair: Array in pending_rewards:
		var added := inventory.add(str(pair[0]), int(pair[1]))
		if added > 0:
			collected.append([pair[0], added])
			pair[1] = int(pair[1]) - added
	pending_rewards = pending_rewards.filter(func(p: Array) -> bool: return int(p[1]) > 0)
	return collected


# -----------------------------------------------------------------------------
# Quests
# -----------------------------------------------------------------------------

func quest_status(quest_id: String) -> String:
	return quests.status(quest_id, self)


func accept_quest(quest_id: String) -> bool:
	return quests.accept(quest_id, self)


## Hands in a ready quest and gives its rewards. Returns {} if the quest is
## not ready (so the rewards can only ever be received once), otherwise
## {"quest", "xp", "gold", "items" (all), "added", "pending", "levels_gained"}.
func turn_in_quest(quest_id: String) -> Dictionary:
	if not quests.complete(quest_id, self):
		return {}
	var rewards := QuestLog.rewards_for(quest_id, class_id)
	add_gold(int(rewards["gold"]))
	add_gold_coins(int(rewards.get("gold_coins", 0)))
	var got := receive_items(rewards["items"])
	var levels := add_xp(int(rewards["xp"]))
	return {"quest": quest_id, "xp": rewards["xp"], "gold": rewards["gold"], "gold_coins": int(rewards.get("gold_coins", 0)), "items": rewards["items"],
		"added": got["added"], "pending": got["pending"], "levels_gained": levels,
		"recipes": learn_unlocked_by("quest", quest_id)}
