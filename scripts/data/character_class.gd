extends Resource
## Definition of a playable character class.
##
## One .tres file per class lives in res://data/classes/ and is listed in
## class_registry.gd. Everything class-specific (stats, growth, texts and
## appearance) is kept here, so adding a new class means adding one file.

enum Armor { HEAVY, ROBE, LEATHER, PLATE }
enum Headgear { HORNED_HELM, WIZARD_HAT, HOOD, GREAT_HELM, NONE }
enum Weapon { GREATSWORD, STAFF, BOW, SWORD_AND_SHIELD, PICKAXE }

@export var id := ""
@export var display_name := ""
## Short epithet shown under the name, e.g. "Stålets mester".
@export var epithet := ""
@export_multiline var description := ""
@export var strengths := PackedStringArray()
@export var weaknesses := PackedStringArray()
@export var weapon_name := ""
@export var ability_name := ""
@export_multiline var ability_description := ""
@export var suggested_names := PackedStringArray()

@export_group("Startstatistikk (nivå 1)")
@export var max_health := 100
@export var max_mana := 50
@export var attack := 10
@export var defense := 10
@export var speed := 8

@export_group("Vekst per nivå")
@export var health_per_level := 10
@export var mana_per_level := 5
@export var attack_per_level := 1
@export var defense_per_level := 1
@export var speed_per_level := 0

@export_group("Utseende")
@export var armor: Armor = Armor.LEATHER
@export var headgear: Headgear = Headgear.HOOD
@export var weapon: Weapon = Weapon.BOW
@export var has_cape := true
## Width multiplier of the torso (bulkier classes > 1).
@export var bulk := 1.0
@export var primary_color := Color("2f8f83")
@export var secondary_color := Color("7a4a2a")
@export var accent_color := Color("e0b04a")
@export var cape_color := Color("c0392b")
@export var skin_color := Color("f2c29b")
@export var hair_color := Color("b5562e")
## Colour of magic effects, card highlights and the preview aura.
@export var aura_color := Color("ffd166")


## Starting stats as a dictionary (used by CharacterData and the UI).
func get_start_stats() -> Dictionary:
	return {
		"max_health": max_health,
		"max_mana": max_mana,
		"attack": attack,
		"defense": defense,
		"speed": speed,
	}

@export_group("Kamp")
## The class's signature attack (skill_data.gd), known from the start.
@export var skill: Resource
## Every attack the class can learn (skill_data.gd), in unlock order. The
## ones with unlock_level 1 are known from the start.
@export var skills: Array[Resource] = []


func find_skill(skill_id: String) -> Resource:
	for s: Resource in skills:
		if s.id == skill_id:
			return s
	return null


## Ids of the attacks a new hero starts with.
func starting_skill_ids() -> Array[String]:
	var ids: Array[String] = []
	for s: Resource in skills:
		if int(s.unlock_level) <= 1:
			ids.append(s.id)
	return ids


## True if a hero on `path` learns this attack (phase 10: path attacks
## only for heroes on that path; "" = no path chosen yet).
static func on_path(s: Resource, path: String) -> bool:
	var p := str(s.get("path")) if s.get("path") != null else ""
	return p == "" or p == path


## Attacks learned when reaching exactly this level.
func skills_unlocked_at(level: int, path: String = "") -> Array[Resource]:
	var out: Array[Resource] = []
	for s: Resource in skills:
		if int(s.unlock_level) == level and level > 1 and on_path(s, path):
			out.append(s)
	return out


## The next attack still to learn after `level`, or null.
func next_skill_after(level: int, path: String = "") -> Resource:
	var best: Resource = null
	for s: Resource in skills:
		if int(s.unlock_level) > level and on_path(s, path):
			if best == null or int(s.unlock_level) < int(best.unlock_level):
				best = s
	return best
