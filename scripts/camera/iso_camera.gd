extends Camera3D
## Fixed-angle isometric camera that smoothly follows a target.
## Supports zoom with the mouse wheel (PC) and pinch / trackpad gestures.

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

var _focus := Vector3.ZERO
var _target_distance := 0.0


func _ready() -> void:
	fov = 34.0
	near = 0.5
	far = 260.0
	_target_distance = distance
	snap_to_target()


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


## Ground direction the camera is looking at, flattened (for camera-relative movement).
func get_flat_forward() -> Vector3:
	var f := -global_transform.basis.z
	f.y = 0.0
	return f.normalized()


func get_flat_right() -> Vector3:
	var r := global_transform.basis.x
	r.y = 0.0
	return r.normalized()
