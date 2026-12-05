extends "res://scripts/world/circle_node.gd"
## A red battle circle with a monster waiting in it. Its name and level are
## shown above it (the level coloured by difficulty compared with the player).
## Step into the circle, tap it or press the action button to fight. A beaten
## circle turns grey until the monster comes back.

const MonsterModel := preload("res://scripts/monsters/creature_model.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")

var monster: Resource
var level := 1
var encounter_id := ""
var arena := "forest"

var _model: Node3D
var _name_label: Label3D
var _level_label: Label3D
var _boss_label: Label3D
var _beaten_label: Label3D
var _check_timer := 0.0
var _radius := 1.25


func setup(monster_data: Resource, monster_level: int, id: String, arena_name: String) -> void:
	monster = monster_data
	level = monster_level
	encounter_id = id
	arena = arena_name
	interact_verb = "KJEMP"
	display_name = "%s (nivå %d)" % [monster.display_name, level]
	_radius = 2.0 if monster.is_boss else 1.25
	trigger_radius = _radius * 0.7
	interact_radius = _radius + 1.3


func _ready() -> void:
	_build_circle(RuneCircle.COLOR_BATTLE, _radius)
	_model = Node3D.new()
	_model.set_script(MonsterModel)
	add_child(_model)
	_model.call("build_monster", monster)
	if not monster.is_boss:
		_model.scale = Vector3.ONE * 1.2
	_model.rotation.y = deg_to_rad(45)  # faces the camera side
	var top := float(_model.call("get_height")) * _model.scale.y + 0.55
	# Rows spaced generously: the camera looks steeply down.
	_level_label = _make_label("Nivå %d" % level, 54, top, Color.WHITE)
	_name_label = _make_label(str(monster.display_name).to_upper(), 64, top + 0.95, Color("f6e7c8"))
	if monster.is_boss:
		_boss_label = _make_label("BOSS", 56, top + 1.85, Color("ff5a3c"))
	_beaten_label = _make_label("Beseiret", 50, 1.2, Color(0.8, 0.8, 0.8, 0.9))
	_beaten_label.visible = false
	_update_level_color()
	GameState.stats_changed.connect(_update_level_color)
	_refresh_availability()


func _update_level_color() -> void:
	if GameState.character == null or _level_label == null:
		return
	_level_label.modulate = CombatRules.difficulty_color(level, GameState.character.level)


func _refresh_availability() -> void:
	var available := GameState.is_spawn_available(encounter_id, monster.respawn_seconds)
	if available == _enabled and _model.visible == available:
		return
	set_enabled(available)
	_model.visible = available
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
	if not _model.visible:
		return
	# Turn towards the player when they come close.
	var player := GameState.player_node
	if is_instance_valid(player):
		var look := player.global_position - global_position
		look.y = 0.0
		if look.length() < 7.0 and look.length() > 0.1:
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(look.x, look.z), 1.0 - exp(-4.0 * delta))
	_model.call("animate", delta, 0.0)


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
	GameState.start_battle(monster.id, level, encounter_id, return_pos, arena)
