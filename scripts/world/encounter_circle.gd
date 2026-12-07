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
## Phase 9.5: companions that fight with the leader, [[monster id, level], ...].
var group: Array = []
## Phase 9.5: the leader is an elite monster.
var elite := false
var _companions: Array[Node3D] = []

var _model: Node3D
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
	display_name = "%s (nivå %d)" % [monster.display_name, level]
	if not group.is_empty():
		display_name = "%s og %d til (nivå %s)" % [monster.display_name, group.size(), _level_span()]
	_radius = 2.0 if monster.is_boss or group.size() >= 2 else (1.6 if group.size() == 1 else 1.25)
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
	_build_companions()
	# Rows spaced generously: the camera looks steeply down.
	var title := str(monster.display_name).to_upper()
	if not group.is_empty():
		title += "  +%d" % group.size()
	_level_label = _make_label("Nivå %s" % _level_span(), 54, top, Color.WHITE)
	_name_label = _make_label(title, 64, top + 0.95, Color("f6e7c8"))
	if monster.is_boss:
		_boss_label = _make_label("BOSS", 56, top + 1.85, Color("ff5a3c"))
	elif elite or _has_elite():
		_boss_label = _make_label("ELITE" if group.is_empty() else "ELITE · %d FIENDER" % (group.size() + 1), 50, top + 1.8, Color("ff9a2a"))
	elif group.size() >= 1:
		_boss_label = _make_label("GRUPPE: %d FIENDER" % (group.size() + 1), 44, top + 1.8, Color("ffb070"))
	_beaten_label = _make_label("Beseiret", 50, 1.2, Color(0.8, 0.8, 0.8, 0.9))
	_beaten_label.visible = false
	_update_level_color()
	GameState.stats_changed.connect(_update_level_color)
	_refresh_availability()


func _has_elite() -> bool:
	for g: Array in group:
		if g.size() > 2 and bool(g[2]):
			return true
	return false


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


## Smaller models of the companions around the leader.
func _build_companions() -> void:
	var MonsterRegistry := preload("res://scripts/data/monster_registry.gd")
	var n := group.size()
	for i in n:
		var m: Resource = MonsterRegistry.find(str(group[i][0]))
		if m == null:
			continue
		var model := Node3D.new()
		model.set_script(MonsterModel)
		add_child(model)
		model.call("build_monster", m)
		model.scale = Vector3.ONE * 0.95
		var tall := float(model.call("get_height")) * model.scale.y
		if tall > 2.0:
			model.scale *= 2.0 / tall
		var angle := PI * 0.75 + TAU * float(i) / float(maxi(n, 2)) * (0.5 if n <= 2 else 1.0)
		model.position = Vector3(cos(angle), 0, sin(angle)) * (_radius * 0.62)
		model.rotation.y = deg_to_rad(45)
		_companions.append(model)


func _update_level_color() -> void:
	if GameState.character == null or _level_label == null:
		return
	_level_label.modulate = CombatRules.difficulty_color(_highest_level(), GameState.character.level)


func _refresh_availability() -> void:
	var available := GameState.is_spawn_available(encounter_id, monster.respawn_seconds)
	if available == _enabled and _model.visible == available:
		return
	set_enabled(available)
	_model.visible = available
	for c in _companions:
		c.visible = available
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
	for c in _companions:
		c.call("animate", delta, 0.0)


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
