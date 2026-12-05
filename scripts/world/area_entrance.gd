extends "res://scripts/world/circle_node.gd"
## A gold rune circle that leads into a house or dungeon (in Greenvale), or
## back out to Greenvale (inside a place). Shows the place's name and its
## monster levels, coloured by difficulty compared with the player.

const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")

var area: Resource
var is_exit := false

var _level_label: Label3D


func setup(area_data: Resource, exit: bool) -> void:
	area = area_data
	is_exit = exit
	trigger_radius = 0.85
	interact_radius = 2.3
	interact_verb = "GÅ UT" if exit else "GÅ INN"
	display_name = "Til Greenvale" if exit else str(area.display_name)


func _ready() -> void:
	_build_circle(RuneCircle.COLOR_PORTAL, 1.35)
	if is_exit:
		_make_label("TIL GREENVALE", 56, 1.7, Color("f6e7c8"))
	else:
		_make_label(str(area.display_name).to_upper(), 60, 2.6, Color("f6e7c8"))
		var levels := AreaRegistry.level_range(area)
		var text := "Nivå %d" % levels.x if levels.x == levels.y else "Nivå %d–%d" % [levels.x, levels.y]
		_level_label = _make_label(text, 50, 1.7, Color.WHITE)
		_update_level_color()
		GameState.stats_changed.connect(_update_level_color)


func _update_level_color() -> void:
	if _level_label == null or GameState.character == null:
		return
	var levels := AreaRegistry.level_range(area)
	# Coloured by the toughest monster inside.
	_level_label.modulate = CombatRules.difficulty_color(levels.y, GameState.character.level)


func _trigger() -> void:
	if is_exit:
		GameState.leave_area()
	else:
		GameState.enter_area(area.id)
