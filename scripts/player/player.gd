extends CharacterBody3D
## Player controller for the adventurer.
##
## Input sources:
##  * Keyboard (WASD / arrow keys), camera-relative.
##  * Tap / click to move, path-finding around obstacles with NavigationAgent3D.
##    Holding the pointer down keeps walking toward it (comfortable on touch screens).
##    Mobile touches arrive as mouse events (input_devices/pointing/emulate_mouse_from_touch),
##    so one code path serves PC and mobile.
##  * Tap an NPC to walk up to it and start talking; or press E / the Talk button nearby.

const NPC_LAYER_MASK := 4 # physics layer 3
const HOLD_RETARGET_INTERVAL := 0.15
const STUCK_TIME_LIMIT := 0.6
const WORLD_MODEL_SCALE := 1.2

## Walking speed is derived from the character's Hastighet stat in _ready().
@export var move_speed := 5.2
@export var acceleration := 12.0
@export var deceleration := 14.0
@export var turn_speed := 12.0

## Set by main.gd.
var camera: Camera3D

var _has_move_target := false
var _move_target := Vector3.ZERO
var _pending_interactable: Node3D = null
var _nearby_interactable: Node3D = null
var _pointer_down := false
var _pointer_position := Vector2.ZERO
var _hold_timer := 0.0
var _stuck_timer := 0.0
var _tap_marker: MeshInstance3D
var _tap_marker_tween: Tween

@onready var _visual: Node3D = $Visual # character_model.gd
@onready var _nav_agent: NavigationAgent3D = $NavigationAgent3D


func _ready() -> void:
	_apply_character()
	_create_tap_marker()
	GameState.player_node = self
	Events.dialogue_started.connect(_on_dialogue_started)
	Events.interact_button_pressed.connect(try_interact)


func _physics_process(delta: float) -> void:
	var direction := Vector3.ZERO
	var speed_scale := 1.0

	if not GameState.in_dialogue:
		var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if input.length() > 0.1:
			_cancel_move_target()
			direction = _camera_relative(input)
		else:
			if _pointer_down:
				_hold_timer -= delta
				if _hold_timer <= 0.0:
					_hold_timer = HOLD_RETARGET_INTERVAL
					var ground: Variant = _screen_to_ground(_pointer_position)
					if ground != null:
						_set_move_target(ground, false)
			if _has_move_target:
				var result := _follow_move_target()
				direction = result[0]
				speed_scale = result[1]

	# Horizontal velocity with smooth acceleration.
	var target_velocity := direction * move_speed * speed_scale
	var rate := acceleration if direction != Vector3.ZERO else deceleration
	var weight := 1.0 - exp(-rate * delta)
	velocity.x = lerpf(velocity.x, target_velocity.x, weight)
	velocity.z = lerpf(velocity.z, target_velocity.z, weight)
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity", 20.0) * delta
	move_and_slide()

	var horizontal := Vector2(velocity.x, velocity.z)
	var speed := horizontal.length()
	if speed > 0.2:
		var target_yaw := atan2(velocity.x, velocity.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))
	_visual.call("animate", delta, speed / move_speed)

	_update_stuck_detection(delta, direction, speed)
	_update_pending_interaction()
	_update_nearby_interactable()


## Builds the model for the active class and sets the walking speed.
func _apply_character() -> void:
	_visual.call("apply_class", GameState.get_class_data())
	# Slightly larger than life so the hero reads well from the isometric camera.
	_visual.scale = Vector3.ONE * WORLD_MODEL_SCALE
	if GameState.character != null:
		move_speed = speed_from_stat(GameState.character.speed)


## Converts the Hastighet stat into walking speed (m/s). Kept mild so that all
## classes feel good to control: speed 6 -> 4.9 m/s, speed 12 -> 6.1 m/s.
static func speed_from_stat(speed_stat: int) -> float:
	return 3.7 + speed_stat * 0.2


func _exit_tree() -> void:
	if GameState.player_node == self:
		GameState.player_node = null


# -----------------------------------------------------------------------------
# Input
# -----------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if GameState.in_dialogue:
		return
	if event.is_action_pressed("interact") and not event.is_echo():
		try_interact()
		get_viewport().set_input_as_handled()
		return
	if camera and camera.get("pinching"):
		# Two fingers on the screen: that is a zoom, not a walk command.
		_pointer_down = false
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pointer_down = true
			_pointer_position = event.position
			_hold_timer = HOLD_RETARGET_INTERVAL * 2.0
			_handle_tap(event.position)
		else:
			_pointer_down = false
	elif event is InputEventMouseMotion and _pointer_down:
		_pointer_position = event.position


func _handle_tap(screen_pos: Vector2) -> void:
	var npc := _pick_interactable(screen_pos)
	if npc:
		_pending_interactable = npc
		_pointer_down = false
		_set_move_target(npc.global_position, true)
		return
	var ground: Variant = _screen_to_ground(screen_pos)
	if ground != null:
		_pending_interactable = null
		_set_move_target(ground, true)


func _camera_relative(input: Vector2) -> Vector3:
	var forward := Vector3.FORWARD
	var right := Vector3.RIGHT
	if camera and camera.has_method("get_flat_forward"):
		forward = camera.call("get_flat_forward")
		right = camera.call("get_flat_right")
	var dir := right * input.x + forward * -input.y
	return dir.limit_length(1.0)


## Returns the point on the ground plane (y = 0) under a screen position, or null.
func _screen_to_ground(screen_pos: Vector2) -> Variant:
	if camera == null:
		return null
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	return Plane(Vector3.UP, 0.0).intersects_ray(origin, dir)


func _pick_interactable(screen_pos: Vector2) -> Node3D:
	if camera == null:
		return null
	var origin := camera.project_ray_origin(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + camera.project_ray_normal(screen_pos) * 200.0, NPC_LAYER_MASK)
	query.collide_with_areas = true  # rune circles are walkable areas
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var collider: Object = hit["collider"]
	if collider and collider.has_meta("interactable"):
		return collider.get_meta("interactable") as Node3D
	return null


# -----------------------------------------------------------------------------
# Tap-to-move
# -----------------------------------------------------------------------------

func _set_move_target(point: Vector3, show_marker: bool) -> void:
	point.y = 0.0
	_move_target = point
	_has_move_target = true
	_stuck_timer = 0.0
	_nav_agent.target_position = point
	if show_marker and _pending_interactable == null:
		_show_tap_marker(point)


func _cancel_move_target() -> void:
	_has_move_target = false
	_pending_interactable = null


## Returns [direction: Vector3, speed_scale: float].
func _follow_move_target() -> Array:
	var next := _nav_agent.get_next_path_position()
	var path := _nav_agent.get_current_navigation_path()
	if path.is_empty():
		# Navigation not ready (or no path): walk straight; collisions still apply.
		next = _move_target
	elif _nav_agent.is_navigation_finished():
		_has_move_target = false
		return [Vector3.ZERO, 1.0]

	var to_next := next - global_position
	to_next.y = 0.0
	var to_final := _move_target - global_position
	to_final.y = 0.0
	if to_final.length() < 0.15 or (path.is_empty() and to_final.length() < 0.3):
		_has_move_target = false
		return [Vector3.ZERO, 1.0]
	if to_next.length() < 0.01:
		return [to_final.normalized(), 1.0]
	# Ease in when approaching the final destination.
	var speed_scale := clampf(to_final.length() / 1.2, 0.35, 1.0)
	return [to_next.normalized(), speed_scale]


func _update_stuck_detection(delta: float, direction: Vector3, speed: float) -> void:
	if not _has_move_target or direction == Vector3.ZERO:
		_stuck_timer = 0.0
		return
	if speed < move_speed * 0.15:
		_stuck_timer += delta
		if _stuck_timer > STUCK_TIME_LIMIT and not _pointer_down:
			_cancel_move_target()
	else:
		_stuck_timer = 0.0


# -----------------------------------------------------------------------------
# Interaction
# -----------------------------------------------------------------------------

func try_interact() -> void:
	if GameState.in_dialogue:
		return
	if _nearby_interactable and is_instance_valid(_nearby_interactable):
		_start_interaction(_nearby_interactable)


func _start_interaction(target: Node3D) -> void:
	_cancel_move_target()
	_pointer_down = false
	var to_target := target.global_position - global_position
	_visual.rotation.y = atan2(to_target.x, to_target.z)
	target.call("interact", self)


func _update_pending_interaction() -> void:
	if _pending_interactable == null or GameState.in_dialogue:
		return
	if not is_instance_valid(_pending_interactable):
		_pending_interactable = null
		return
	var radius: float = _pending_interactable.get("interact_radius")
	if global_position.distance_to(_pending_interactable.global_position) <= radius - 0.4:
		var target := _pending_interactable
		_pending_interactable = null
		_start_interaction(target)


func _update_nearby_interactable() -> void:
	var best: Node3D = null
	var best_dist := INF
	for node in get_tree().get_nodes_in_group("interactable"):
		var n := node as Node3D
		if n == null:
			continue
		var d := global_position.distance_to(n.global_position)
		var radius: float = n.get("interact_radius")
		if d <= radius and d < best_dist:
			best = n
			best_dist = d
	if best != _nearby_interactable:
		_nearby_interactable = best
		Events.interactable_changed.emit(best)


func _on_dialogue_started() -> void:
	_cancel_move_target()
	_pointer_down = false


# -----------------------------------------------------------------------------
# Tap marker feedback
# -----------------------------------------------------------------------------

func _create_tap_marker() -> void:
	_tap_marker = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.28
	ring.outer_radius = 0.4
	ring.rings = 24
	ring.ring_segments = 6
	_tap_marker.mesh = ring
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.9, 0.5, 0.0)
	_tap_marker.material_override = mat
	_tap_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tap_marker.scale = Vector3(1, 0.15, 1)
	_tap_marker.top_level = true
	_tap_marker.visible = false
	add_child(_tap_marker)


func _show_tap_marker(point: Vector3) -> void:
	_tap_marker.global_position = point + Vector3(0, 0.08, 0)
	_tap_marker.visible = true
	var mat := _tap_marker.material_override as StandardMaterial3D
	if _tap_marker_tween:
		_tap_marker_tween.kill()
	_tap_marker.scale = Vector3(1.4, 0.15, 1.4)
	mat.albedo_color.a = 0.95
	_tap_marker_tween = create_tween().set_parallel(true)
	_tap_marker_tween.tween_property(_tap_marker, "scale", Vector3(0.6, 0.15, 0.6), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tap_marker_tween.tween_property(mat, "albedo_color:a", 0.0, 0.6).set_delay(0.15)
	_tap_marker_tween.chain().tween_callback(func() -> void: _tap_marker.visible = false)
