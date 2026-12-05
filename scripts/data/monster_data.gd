extends Resource
## Definition of a monster type. Stats are given for `base_level` and grow
## per level (see combat_rules.gd: monster_stats_for_level). One .tres per
## monster in res://data/monsters/, listed in monster_registry.gd.
## Phase 6 monsters come from monster_catalog.gd instead and use the
## standard curve (monster_curve.gd): `use_curve` with `curve_mult`.

## Keep in step with monster_model.gd.
enum Model { GOBLIN, WOLF, TREANT, HUMANOID, SPIRIT, GOLEM, TROLL, SPIDER, DRAKE, MINE_LORD, FALLEN_GUARDIAN }

@export var id := ""
@export var display_name := ""
@export_multiline var description := ""
@export var is_boss := false
@export var model: Model = Model.GOBLIN
## Monster family (monster_catalog.gd FAMILY_NAMES): some gear hits harder.
@export var family := ""
## Colours and parts for monster_model.gd (catalogue monsters).
@export var look: Dictionary = {}
## Size of the model compared with the standard for its kind.
@export var model_scale := 1.0

@export_group("Statistikk på grunnivå")
@export var base_level := 1
@export var max_health := 40
@export var attack := 8
@export var defense := 4
@export var speed := 6
@export var xp_reward := 20

@export_group("Standardkurve (fase 6)")
## True: stats come from monster_curve.gd x curve_mult at every level.
@export var use_curve := false
## {hp, atk, def, spd, xp} multipliers of the standard monster.
@export var curve_mult: Dictionary = {}
## Gold x the standard gold of the level (catalogue loot).
@export var gold_mult := 1.0
## Boss phases, shields and helpers (see battle_controller.gd).
@export var boss_rules: Dictionary = {}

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
## Seconds before a beaten battle circle gets its monster back.
@export var respawn_seconds := 60.0
