extends RefCounted
## All persistent data of one player character, plus the foundation of the
## level system. Converted to/from a Dictionary for saving.

const ClassRegistry := preload("res://scripts/data/class_registry.gd")

const MAX_LEVEL := 50
const BASE_XP := 100
const XP_GROWTH := 1.5
const START_POTIONS := 3
const MAX_POTIONS := 5

var character_name := ""
var class_id := ""
var level := 1
var xp := 0
var xp_to_next_level := BASE_XP
var health := 0
var max_health := 0
var mana := 0
var max_mana := 0
var attack := 0
var defense := 0
var speed := 0
## Health potions carried (usable in battle).
var potions := START_POTIONS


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
	potions = START_POTIONS


func get_class_data() -> Resource:
	return ClassRegistry.find_or_default(class_id)


## XP needed to go from `for_level` to the next level.
static func xp_required_for_level(for_level: int) -> int:
	return int(round(BASE_XP * pow(XP_GROWTH, for_level - 1)))


## Adds XP and applies any level-ups. Returns the number of levels gained.
func add_xp(amount: int) -> int:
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
	health = max_health
	mana = max_mana


func set_health(value: int) -> void:
	health = clampi(value, 0, max_health)


func set_mana(value: int) -> void:
	mana = clampi(value, 0, max_mana)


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
	}


## Loads values from a saved dictionary. Missing or broken values fall back
## to the class's starting stats, so older save files keep working.
func load_dict(data: Dictionary) -> void:
	class_id = str(data.get("class_id", ClassRegistry.DEFAULT_CLASS_ID))
	var cls := get_class_data()
	class_id = cls.id
	setup_new(str(data.get("name", "Helt")), cls)
	level = clampi(int(data.get("level", 1)), 1, MAX_LEVEL)
	xp = maxi(0, int(data.get("xp", 0)))
	xp_to_next_level = maxi(1, int(data.get("xp_to_next_level", xp_required_for_level(level))))
	max_health = maxi(1, int(data.get("max_health", max_health)))
	max_mana = maxi(0, int(data.get("max_mana", max_mana)))
	attack = int(data.get("attack", attack))
	defense = int(data.get("defense", defense))
	speed = int(data.get("speed", speed))
	health = clampi(int(data.get("health", max_health)), 0, max_health)
	mana = clampi(int(data.get("mana", max_mana)), 0, max_mana)
	potions = clampi(int(data.get("potions", START_POTIONS)), 0, MAX_POTIONS)


## Adds potions up to the limit. Returns how many were actually added.
func add_potions(amount: int) -> int:
	var added := clampi(amount, 0, MAX_POTIONS - potions)
	potions += added
	return added
