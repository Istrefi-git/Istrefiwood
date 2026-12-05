extends Resource
## A combat skill (one per class). Numbers are read by combat_rules.gd;
## `effect` selects the visual effect in the battle scene.

enum DamageType { PHYSICAL, MAGIC }

@export var id := ""
@export var display_name := ""
@export_multiline var description := ""
@export var mana_cost := 10
## Damage multiplier on top of the attacker's attack (or spell power).
@export var power := 1.5
@export var damage_type: DamageType = DamageType.PHYSICAL
## Hit chance before evasion (1.0 or more = never misses).
@export var accuracy := 0.95
## Added to the attacker's critical hit chance.
@export var crit_bonus := 0.0
## Fraction of the target's defense that is ignored (0..1).
@export_range(0.0, 1.0) var defense_ignore := 0.0
## Heals the user by this fraction of their max health.
@export_range(0.0, 1.0) var heal_percent := 0.0
## Visual effect: "power_strike", "fireball", "precise_shot" or "holy_light".
@export var effect := ""
