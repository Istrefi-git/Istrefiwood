extends Resource
## Definition of a monster type. Stats are given for `base_level` and grow
## per level (see combat_rules.gd: monster_stats_for_level). One .tres per
## monster in res://data/monsters/, listed in monster_registry.gd.

enum Model { GOBLIN, WOLF, TREANT }

@export var id := ""
@export var display_name := ""
@export_multiline var description := ""
@export var is_boss := false
@export var model: Model = Model.GOBLIN

@export_group("Statistikk på grunnivå")
@export var base_level := 1
@export var max_health := 40
@export var attack := 8
@export var defense := 4
@export var speed := 6
@export var xp_reward := 20

@export_group("Vekst per nivå")
@export var health_per_level := 8.0
@export var attack_per_level := 1.5
@export var defense_per_level := 1.0
@export var speed_per_level := 0.3

@export_group("Belønning")
## Chance of dropping health potions after a victory.
@export_range(0.0, 1.0) var potion_drop_chance := 0.25
@export var potion_drop_count := 1

@export_group("Kamp")
@export var actions: Array[Resource] = []

@export_group("I verden")
## Seconds before a defeated monster reappears in the world.
@export var respawn_seconds := 60.0
## Distance at which the monster notices and charges the player (0 = never).
@export var aggro_radius := 3.0
@export var wander_radius := 3.0
@export var move_speed := 2.0
