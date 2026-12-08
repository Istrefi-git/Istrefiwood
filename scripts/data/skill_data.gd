extends Resource
## One attack the player can use in battle. Each class has its own list of
## attacks (character_class.gd `skills`); new ones unlock as the hero levels
## up, and the hero carries at most four of them.
##
## The mana cost is NOT typed in by hand: combat_rules.gd works it out from
## the numbers below (stronger attack = more mana). See skill_mana_cost().

enum DamageType { PHYSICAL, MAGIC }

@export var id := ""
@export var display_name := ""
@export_multiline var description := ""
## Character level at which the attack is learned (1 = from the start).
@export var unlock_level := 1
## Damage multiplier on top of the attacker's attack (or spell power), per hit.
@export var power := 1.0
## Number of separate hits (each one rolls hit and crit on its own).
@export var hits := 1
@export var damage_type: DamageType = DamageType.PHYSICAL
## Hit chance before evasion (1.0 or more = never misses).
@export var accuracy := 0.95
## Added to the attacker's critical hit chance.
@export var crit_bonus := 0.0
## Fraction of the target's defense that is ignored (0..1).
@export_range(0.0, 1.0) var defense_ignore := 0.0
## Heals the user by this fraction of their max health.
@export_range(0.0, 1.0) var heal_percent := 0.0
## Chance to stun the enemy: it loses its next turn (and a charged attack).
@export_range(0.0, 1.0) var stun_chance := 0.0
## The user also takes a defensive stance (like "Forsvar") after attacking.
@export var guard := false
## Area attack: hits every enemy in a group fight (each rolled on its own).
@export var aoe := false
## Phase 10: status effect put on every enemy the attack hits
## (status_effects.gd id, e.g. "gift", "brann", "svekket"), its chance and
## how many of the victim's turns it lasts (0 = the effect's default).
@export var status := ""
@export_range(0.0, 1.0) var status_chance := 0.0
@export var status_turns := 0
## Phase 10: a helpful effect the user gets ("raseri", "steinhud", "fokus",
## "hast", "fornyelse"), and for how many turns (0 = default).
@export var self_status := ""
@export var self_status_turns := 0
## Phase 10: skill rank (raised with skill points, character_data.gd). Each
## rank above 1 adds RANK_POWER to the attack's power. Set on the copy the
## hero carries into battle, never on the shared resource.
@export var rank := 1
## Phase 10: the specialisation (character_data.gd path) the attack belongs
## to ("" = every hero of the class learns it).
@export var path := ""
## Visual effect in the battle scene (see battle_scene.gd SKILL_FX).
@export var effect := "attack"


func is_magic() -> bool:
	return damage_type == DamageType.MAGIC
