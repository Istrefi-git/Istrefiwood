extends Camera3D
## Fixed-angle isometric camera that smoothly follows a target.
## Supports zoom with the mouse wheel (PC), two-finger pinch (touch screens)
## and trackpad gestures.

@export var target: Node3D
## Horizontal rotation around the target, in degrees (45 = classic isometric).
@export var yaw_degrees := 45.0
## Downward tilt of the camera, in degrees.
@export var pitch_degrees := 48.0
@export var distance := 25.0
@export var min_distance := 14.0
@export var max_distance := 38.0
## Higher values follow the target more tightly.
@export var follow_smoothing := 5.0
@export var zoom_smoothing := 8.0
@export var focus_height := 1.0
## Starting distance on phones: a little closer, so the small screen still
## shows the characters clearly (pinch to zoom out).
@export var phone_distance := 20.0
## Field of view in landscape (vertical) and upright screens (horizontal).
const LANDSCAPE_FOV := 34.0
const PORTRAIT_FOV := 44.0

## True while two fingers are on the screen (the player ignores taps then).
var pinching := false
var _touches: Dictionary = {}
var _pinch_start_spread := 0.0
var _pinch_start_distance := 0.0

var _focus := Vector3.ZERO
var _target_distance := 0.0


func _ready() -> void:
	near = 0.5
	far = 260.0
	if ScreenScale.phone:
		distance = phone_distance
	_target_distance = distance
	_fit_screen()
	ScreenScale.layout_changed.connect(_fit_screen)
	snap_to_target()


## Sets the starting zoom (used by smaller indoor places).
func set_base_distance(base: float) -> void:
	min_distance = minf(min_distance, base * 0.65)
	distance = base * (phone_distance / 25.0) if ScreenScale.phone else base
	_target_distance = distance
	snap_to_target()


func _fit_screen() -> void:
	ScreenScale.fit_camera(self, LANDSCAPE_FOV, PORTRAIT_FOV)


func snap_to_target() -> void:
	if target:
		_focus = target.global_position + Vector3.UP * focus_height
	_apply_transform()


func _physics_process(delta: float) -> void:
	# Runs after the player (see process_physics_priority in main.tscn) so the
	# camera always uses the player's latest position: no jitter.
	if target:
		var desired := target.global_position + Vector3.UP * focus_height
		_focus = _focus.lerp(desired, 1.0 - exp(-follow_smoothing * delta))
	distance = lerpf(distance, _target_distance, 1.0 - exp(-zoom_smoothing * delta))
	_apply_transform()


func _apply_transform() -> void:
	var offset := Vector3(0.0, 0.0, distance)
	offset = offset.rotated(Vector3.RIGHT, -deg_to_rad(pitch_degrees))
	offset = offset.rotated(Vector3.UP, deg_to_rad(yaw_degrees))
	global_position = _focus + offset
	look_at(_focus, Vector3.UP)
	# Phase 9: tell the world shader where the camera and the player are, so
	# roofs, walls and tree tops between them are cut away (see-through).
	if target:
		RenderingServer.global_shader_parameter_set("see_cam", global_position)
		RenderingServer.global_shader_parameter_set("see_target", target.global_position)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("see_target", Vector3(0, -1000, 0))


func zoom_by(amount: float) -> void:
	_target_distance = clampf(_target_distance + amount, min_distance, max_distance)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(-1.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(1.5)
	elif event is InputEventMagnifyGesture:
		zoom_by((1.0 - event.factor) * 12.0)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		_update_pinch_state()
	elif event is InputEventScreenDrag:
		if _touches.has(event.index):
			_touches[event.index] = event.position
		if pinching and _touches.size() >= 2:
			var spread := _spread()
			if _pinch_start_spread > 10.0 and spread > 10.0:
				# Fingers apart = zoom in (closer camera).
				_target_distance = clampf(_pinch_start_distance * _pinch_start_spread / spread,
					min_distance, max_distance)


func _update_pinch_state() -> void:
	if _touches.size() >= 2:
		if not pinching:
			pinching = true
			_pinch_start_spread = _spread()
			_pinch_start_distance = _target_distance
	elif _touches.is_empty():
		pinching = false


func _spread() -> float:
	var points: Array = _touches.values()
	return (points[0] as Vector2).distance_to(points[1])


## Ground direction the camera is looking at, flattened (for camera-relative movement).
func get_flat_forward() -> Vector3:
	var f := -global_transform.basis.z
	f.y = 0.0
	return f.normalized()


func get_flat_right() -> Vector3:
	var r := global_transform.basis.x
	r.y = 0.0
	return r.normalized()
