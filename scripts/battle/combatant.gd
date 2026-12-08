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
## Player only: mana potions carried.
var mana_potions := 0
## Player only (phase 7): the potions in the bag by strength, weakest first:
## [{"id", "count", "percent", "min", "name"}], and what was drunk {id: n}.
var heal_items: Array = []
var mana_items: Array = []
var used_items: Dictionary = {}
## True after choosing "Forsvar": the next enemy attack is reduced.
var defending := false
## Stunned: loses the next turn.
var stunned := false
## Was stunned last turn and cannot be stunned again right away.
var stun_immune := false
## Player only: the equipped attacks (skill_data.gd, up to 4).
var skills: Array = []
## Player: effects of the worn gear (gear_catalog.gd: frost, crit, magic,
## lifesteal, defense_pct, vs {family: share}).
var effects: Dictionary = {}
## Monster: its monster_data.gd.
var source: Resource = null

## Phase 10: active status effects {id: {"turns", "amount"}} (status_effects.gd).
var statuses: Dictionary = {}

## Phase 9.5: an elite monster (stronger, pays more; combat_rules.gd make_elite).
var elite := false

## Monster battle state (battle_controller.gd), one set per enemy so a group
## of monsters keeps separate cooldowns, charged attacks and boss phases.
## Place in the enemy group (0 = the first / leader).
var index := 0
## Own turns taken (the monster AI's "round").
var turns := 0
var cooldowns: Dictionary = {}
var charging: Resource = null
var phases_done := 0
var shield_hp := 0
var shield_turns := 0
var summon_turns := 0
var weight_overrides: Dictionary = {}
var base_attack := 0
var base_speed := 0


func is_alive() -> bool:
	return health > 0


func health_ratio() -> float:
	return float(health) / float(maxi(1, max_health))


## Applies damage and returns the damage actually taken.
func take_damage(amount: int) -> int:
	var taken := mini(amount, health)
	health -= taken
	return taken


## Restores mana and returns the amount actually restored.
func restore_mana(amount: int) -> int:
	var restored := mini(amount, max_mana - mana)
	mana += restored
	return restored


## Heals and returns the amount actually restored.
func heal(amount: int) -> int:
	var restored := mini(amount, max_health - health)
	health += restored
	return restored
