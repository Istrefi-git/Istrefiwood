extends RefCounted
## One fighter in a battle (the player or a monster). Plain data; all rules
## live in combat_rules.gd and battle_controller.gd.

var display_name := ""
var level := 1
var is_player := false
var max_health := 1
var health := 1
var max_mana := 0
var mana := 0
var attack := 1
var defense := 0
var speed := 1
## Player only: health potions carried.
var potions := 0
## True after choosing "Forsvar": the next enemy attack is reduced.
var defending := false
## Player: skill_data.gd of the class. Monster: monster_data.gd.
var source: Resource = null


func is_alive() -> bool:
	return health > 0


func health_ratio() -> float:
	return float(health) / float(maxi(1, max_health))


## Applies damage and returns the damage actually taken.
func take_damage(amount: int) -> int:
	var taken := mini(amount, health)
	health -= taken
	return taken


## Heals and returns the amount actually restored.
func heal(amount: int) -> int:
	var restored := mini(amount, max_health - health)
	health += restored
	return restored
