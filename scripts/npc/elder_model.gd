extends "res://scripts/characters/character_model.gd"
## Elder Maren, keeper of the Heartstone. Uses the same human model as the
## heroes, with an elder's robe, white hair in a bun and a glowing staff.

const CharacterClassScript := preload("res://scripts/data/character_class.gd")


func _ready() -> void:
	var look: Resource = CharacterClassScript.new()
	look.armor = CharacterClassScript.Armor.ROBE
	look.headgear = CharacterClassScript.Headgear.NONE
	look.weapon = CharacterClassScript.Weapon.STAFF
	look.has_cape = false
	look.bulk = 0.92
	look.primary_color = Color("3b4fa0")
	look.secondary_color = Color("2c3b7a")
	look.accent_color = Color("e0b04a")
	look.skin_color = Color("e6b493")
	look.hair_color = Color("ece8e2")
	look.aura_color = Color("7dffb2")
	apply_class(look)
	scale = Vector3.ONE * 1.2 # same world scale as the player
