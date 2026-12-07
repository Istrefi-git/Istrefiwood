extends "res://scripts/world/circle_node.gd"
## A red battle circle. What waits in it is a surprise: no monster is shown,
## only how dangerous the fight is (its level span, coloured by difficulty
## compared with the player) and a warning for bosses. Step into the circle,
## tap it or press the action button to fight. A beaten circle turns grey
## until the fight comes back.

const CombatRules := preload("res://scripts/battle/combat_rules.gd")

var monster: Resource
var level := 1
var encounter_id := ""
var arena := "forest"
## Phase 9.5: companions that fight with the leader, [[monster id, level], ...].
var group: Array = []
## Phase 9.5: the leader is an elite monster.
var elite := false

var _mark: Label3D
var _mark_time := 0.0
var _name_label: Label3D
var _level_label: Label3D
var _boss_label: Label3D
var _beaten_label: Label3D
var _check_timer := 0.0
var _radius := 1.25


func setup(monster_data: Resource, monster_level: int, id: String, arena_name: String, companions: Array = [],
		is_elite: bool = false) -> void:
	monster = monster_data
	elite = is_elite
	level = monster_level
	encounter_id = id
	arena = arena_name
	group = companions.duplicate(true)
	interact_verb = "KJEMP"
	display_name = "Ukjent fare (nivå %s)" % _level_span()
	# Same size for every fight, so the circle does not tell how many wait.
	_radius = 2.0 if monster.is_boss else 1.6
	trigger_radius = _radius * 0.7
	interact_radius = _radius + 1.3


func _ready() -> void:
	_build_circle(RuneCircle.COLOR_BATTLE, _radius)
	# A floating mark instead of the monsters: what is inside stays hidden.
	var top := 1.6
	_mark = _make_label("!" if not monster.is_boss else "!!", 120, top - 0.4, Color("ff5a3c"))
	_level_label = _make_label("Nivå %s" % _level_span(), 54, top + 0.75, Color.WHITE)
	_name_label = _make_label("UKJENT FARE", 60, top + 1.65, Color("f6e7c8"))
	if monster.is_boss:
		_boss_label = _make_label("STERK FIENDE", 50, top + 2.5, Color("ff5a3c"))
	_beaten_label = _make_label("Beseiret", 50, 1.2, Color(0.8, 0.8, 0.8, 0.9))
	_beaten_label.visible = false
	_update_level_color()
	GameState.stats_changed.connect(_update_level_color)
	_refresh_availability()


## "5" or "4-6" for a group.
func _level_span() -> String:
	var lo := level
	var hi := level
	for g: Array in group:
		lo = mini(lo, int(g[1]))
		hi = maxi(hi, int(g[1]))
	return str(lo) if lo == hi else "%d-%d" % [lo, hi]


func _highest_level() -> int:
	var hi := level
	for g: Array in group:
		hi = maxi(hi, int(g[1]))
	return hi


func _update_level_color() -> void:
	if GameState.character == null or _level_label == null:
		return
	_level_label.modulate = CombatRules.difficulty_color(_highest_level(), GameState.character.level)


func _refresh_availability() -> void:
	var available := GameState.is_spawn_available(encounter_id, monster.respawn_seconds)
	if available == _enabled and _mark.visible == available:
		return
	set_enabled(available)
	_mark.visible = available
	_level_label.visible = available
	_name_label.visible = available
	if _boss_label:
		_boss_label.visible = available
	_beaten_label.visible = not available


func _process(delta: float) -> void:
	super._process(delta)
	_check_timer += delta
	if _check_timer >= 1.0:
		_check_timer = 0.0
		_refresh_availability()
	if not _mark.visible:
		return
	# The mark bobs gently so the circle reads as "something waits here".
	_mark_time += delta
	_mark.position.y = 1.2 + sin(_mark_time * 2.4) * 0.12


func _trigger() -> void:
	var return_pos := global_position + Vector3(0, 0, _radius + 1.0)
	var player := GameState.player_node
	if is_instance_valid(player):
		# Come back just outside the circle, on the side the player came from.
		var away := player.global_position - global_position
		away.y = 0.0
		if away.length() < 0.1:
			away = Vector3(0, 0, 1)
		return_pos = global_position + away.normalized() * (_radius + 1.0)
	GameState.start_battle(monster.id, level, encounter_id, return_pos, arena, group, elite)
