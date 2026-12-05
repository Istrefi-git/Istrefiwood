extends RefCounted
## All persistent data of one player character, plus the foundation of the
## level system. Converted to/from a Dictionary for saving.

const ClassRegistry := preload("res://scripts/data/class_registry.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")

const MAX_LEVEL := 50
const BASE_XP := 100
const XP_GROWTH := 1.5
const START_POTIONS := 3
const MAX_POTIONS := 5
## The hero carries at most this many attacks into battle.
const MAX_EQUIPPED_SKILLS := 4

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
## Ids of the attacks taken into battle (at most MAX_EQUIPPED_SKILLS).
var equipped_skills: Array[String] = []
## Ids of every attack the hero has learned.
var learned_skills: Array[String] = []
## Newly learned attacks the player still has to place (all slots were full).
var pending_skills: Array[String] = []
## Attacks learned (and equipped right away) by the latest add_xp() call.
var recently_learned: Array[String] = []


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
	learned_skills = class_data.starting_skill_ids()
	equipped_skills = learned_skills.duplicate()
	pending_skills = []
	recently_learned = []


func get_class_data() -> Resource:
	return ClassRegistry.find_or_default(class_id)


## XP needed to go from `for_level` to the next level.
static func xp_required_for_level(for_level: int) -> int:
	return int(round(BASE_XP * pow(XP_GROWTH, for_level - 1)))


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
	health = max_health
	mana = max_mana
	for skill: Resource in cls.skills_unlocked_at(level):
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


## The equipped attacks as skill resources (in slot order).
func get_equipped_skills() -> Array[Resource]:
	var cls := get_class_data()
	var out: Array[Resource] = []
	for id: String in equipped_skills:
		var skill: Resource = cls.find_skill(id)
		if skill != null:
			out.append(skill)
	return out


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
		"skills": equipped_skills.duplicate(),
		"learned_skills": learned_skills.duplicate(),
		"pending_skills": pending_skills.duplicate(),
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
	_load_skills(data)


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
	# Starting attacks and anything unlocked up to this level are known.
	for skill: Resource in cls.skills:
		if int(skill.unlock_level) <= level and not skill.id in learned_skills:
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
	var added := clampi(amount, 0, MAX_POTIONS - potions)
	potions += added
	return added
