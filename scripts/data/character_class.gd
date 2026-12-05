extends Resource
## Definition of a playable character class.
##
## One .tres file per class lives in res://data/classes/ and is listed in
## class_registry.gd. Everything class-specific (stats, growth, texts and
## appearance) is kept here, so adding a new class means adding one file.

enum Armor { HEAVY, ROBE, LEATHER, PLATE }
enum Headgear { HORNED_HELM, WIZARD_HAT, HOOD, GREAT_HELM, NONE }
enum Weapon { GREATSWORD, STAFF, BOW, SWORD_AND_SHIELD }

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
## The class's combat skill (skill_data.gd).
@export var skill: Resource
