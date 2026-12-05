extends Node3D
## A monster roaming Greenvale. Shows its name and level (coloured by
## difficulty) and, when the player is near, a health bar. Tapping it or
## pressing E starts a battle; most monsters also charge the player when
## they come too close.
##
## Implements the interactable contract used by the player:
##   interact_radius, interact(player), group "interactable", collider meta.

const MonsterModel := preload("res://scripts/monsters/monster_model.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const NPC_LAYER := 4

var monster: Resource
var level := 1
var spawn_id := ""
var display_name := ""
var interact_radius := 2.6
var interact_verb := "KJEMP"

var _model: Node3D
var _home := Vector3.ZERO
var _wander_target := Vector3.ZERO
var _wander_wait := 0.0
var _name_label: Label3D
var _level_label: Label3D
var _bar_root: Node3D
var _bar_fill: MeshInstance3D
var _boss_label: Label3D
var _alert: Label3D
var _chasing := false
var _engaged := false
var _rng := RandomNumberGenerator.new()


func setup(monster_data: Resource, monster_level: int, id: String) -> void:
	monster = monster_data
	level = monster_level
	spawn_id = id
	display_name = "%s (nivå %d)" % [monster.display_name, level]


func _ready() -> void:
	_rng.randomize()
	_home = global_position
	_wander_target = _home
	add_to_group("interactable")
	_model = Node3D.new()
	_model.set_script(MonsterModel)
	add_child(_model)
	_model.call("build", monster.model)
	if not monster.is_boss:
		_model.scale = Vector3.ONE * 1.2
	_build_collider()
	_build_labels()
	GameState.stats_changed.connect(_update_level_color)


func _model_height() -> float:
	return float(_model.call("get_height")) * _model.scale.y


func _build_collider() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = NPC_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	var h := _model_height()
	capsule.radius = 0.55 if not monster.is_boss else 0.9
	capsule.height = maxf(h, capsule.radius * 2.0 + 0.1)
	shape.shape = capsule
	shape.position = Vector3(0, capsule.height * 0.5, 0)
	body.add_child(shape)
	body.set_meta("interactable", self)
	add_child(body)
	if monster.is_boss:
		interact_radius = 3.4


func _make_label(text: String, size: int, y: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.01
	label.position = Vector3(0, y, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	label.modulate = color
	label.outline_size = 14
	label.outline_modulate = Color(0.08, 0.05, 0.03, 0.95)
	label.render_priority = 5
	label.outline_render_priority = 4
	add_child(label)
	return label


func _build_labels() -> void:
	# The camera looks steeply down, so vertical gaps shrink on screen: the
	# label rows are spaced generously in world units.
	var top := _model_height() + 0.55
	_level_label = _make_label("Nivå %d" % level, 54, top, Color.WHITE)
	_name_label = _make_label(monster.display_name.to_upper(), 64, top + 0.95, Color("f6e7c8"))
	if monster.is_boss:
		_boss_label = _make_label("BOSS", 56, top + 1.85, Color("ff5a3c"))
	_update_level_color()

	# Health bar (shown when the player is near).
	_bar_root = Node3D.new()
	_bar_root.position = Vector3(0, top - 0.6, 0)
	add_child(_bar_root)
	_bar_root.add_child(_bar_quad(Vector2(1.34, 0.2), Color(0.12, 0.08, 0.05, 0.9), 0))
	_bar_root.add_child(_bar_quad(Vector2(1.26, 0.13), Color(0.25, 0.05, 0.05, 1.0), 1))
	_bar_fill = _bar_quad(Vector2(1.26, 0.13), Color("d6413a"), 2)
	_bar_root.add_child(_bar_fill)
	_bar_root.visible = false

	_alert = _make_label("!", 110, top + (2.7 if monster.is_boss else 1.9), Color("ffd23c"))
	_alert.visible = false


func _bar_quad(size: Vector2, color: Color, priority: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	mi.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.no_depth_test = true
	mat.render_priority = priority
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _update_level_color() -> void:
	if GameState.character == null or _level_label == null:
		return
	_level_label.modulate = CombatRules.difficulty_color(level, GameState.character.level)


func interact(_player: Node3D) -> void:
	_start_battle()


func _start_battle() -> void:
	if _engaged or GameState.in_battle or GameState.in_dialogue:
		return
	_engaged = true
	var player := GameState.player_node
	var return_pos := global_position
	if is_instance_valid(player):
		# Come back a step away from the monster's spot.
		var away := player.global_position - global_position
		away.y = 0.0
		if away.length() < 0.1:
			away = Vector3(0, 0, 1)
		return_pos = player.global_position + away.normalized() * 1.0
	_alert.visible = true
	GameState.start_battle(monster.id, level, spawn_id, return_pos)


func _process(delta: float) -> void:
	var player := GameState.player_node
	var speed_ratio := 0.0
	var dist := INF
	if is_instance_valid(player):
		dist = global_position.distance_to(player.global_position)
	_bar_root.visible = dist < 9.0
	if _engaged:
		_model.call("animate", delta, 0.0)
		return

	var can_aggro: bool = monster.aggro_radius > 0.0 and not GameState.in_dialogue \
		and Time.get_ticks_msec() > GameState.monster_grace_until and is_instance_valid(player)
	var leash := float(monster.wander_radius) + 4.0
	if can_aggro and dist < monster.aggro_radius and player.global_position.distance_to(_home) < leash:
		_chasing = true
	elif _chasing and (dist > monster.aggro_radius + 2.5 or not can_aggro):
		_chasing = false
	_alert.visible = _chasing

	var target := _wander_target
	var speed: float = monster.move_speed
	if _chasing:
		target = player.global_position
		speed *= 1.35
		if dist < 1.3:
			_start_battle()
			return
	else:
		_wander_wait -= delta
		if global_position.distance_to(_wander_target) < 0.3:
			if _wander_wait <= 0.0:
				var r: float = monster.wander_radius
				_wander_target = _home + Vector3(_rng.randf_range(-r, r), 0, _rng.randf_range(-r, r))
				_wander_wait = _rng.randf_range(2.0, 5.0)
			target = global_position
	var to_target := target - global_position
	to_target.y = 0.0
	if to_target.length() > 0.25 and (_chasing or _wander_wait <= 0.0 or global_position.distance_to(_wander_target) >= 0.3):
		var step := to_target.normalized() * speed * delta
		global_position += step
		var yaw := atan2(to_target.x, to_target.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, yaw, 1.0 - exp(-8.0 * delta))
		speed_ratio = 1.0 if _chasing else 0.6
	elif _chasing or dist < 6.0:
		# Watch the player.
		var look := player.global_position - global_position if is_instance_valid(player) else Vector3.ZERO
		if look.length() > 0.1:
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(look.x, look.z), 1.0 - exp(-4.0 * delta))
	_model.call("animate", delta, speed_ratio)
