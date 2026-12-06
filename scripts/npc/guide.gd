extends "res://scripts/npc/npc.gd"
## The tutorial guide (phase 8): an experienced adventurer in Greenvale.
## A normal villager (same model, name, marker and dialogue box) who can
## also walk: on the first start the guide comes over to the player, and
## while the tutorial runs the guide follows the player around the village.
## Talking to the guide is handled by tutorial.gd (repeat the current step,
## skip, or start the tutorial again).

## Walk next to this node (null = stand still at `home`).
var follow_target: Node3D = null
## Walk to this point (used for the first greeting), then stop.
var walk_to: Variant = null
var home := Vector3.ZERO
var tutorial: Node = null

const WALK_SPEED := 4.6
const FOLLOW_DISTANCE := 2.6

var _speed := 0.0
var _repath := 0.0
var _path: PackedVector3Array = PackedVector3Array()


func interact(player: Node3D) -> void:
	_talk_target = player
	if is_instance_valid(tutorial):
		tutorial.call("talk_to_guide", self)


## The guide's marker: "!" when there is something new to explain.
func marker_state() -> String:
	if is_instance_valid(tutorial) and bool(tutorial.call("guide_has_news")):
		return "new"
	return ""


## Lets tutorial.gd speak through the guide (so the guide turns to the player).
func say_lines(lines: PackedStringArray, choices: PackedStringArray, player: Node3D) -> void:
	_talk_target = player
	_say(lines, {"type": "none"}, choices)


func _process(delta: float) -> void:
	_time += delta
	_marker.position.y = MARKER_Y + sin(_time * 3.0) * 0.08
	var goal: Variant = null
	if walk_to is Vector3:
		goal = walk_to
	elif is_instance_valid(follow_target):
		var to_me := global_position - follow_target.global_position
		to_me.y = 0.0
		if to_me.length() > FOLLOW_DISTANCE + 0.6:
			goal = follow_target.global_position + to_me.normalized() * FOLLOW_DISTANCE
	var moving := false
	if goal is Vector3 and not GameState.in_dialogue:
		moving = _walk(goal, delta)
	elif walk_to is Vector3 and global_position.distance_to(walk_to) < 0.4:
		walk_to = null
	_speed = lerpf(_speed, WALK_SPEED if moving else 0.0, 1.0 - exp(-8.0 * delta))
	_visual.call("animate", delta, _speed / 5.2)
	# Face where we walk, the player while talking, else the player nearby.
	var desired := _visual.rotation.y
	var look_at: Variant = null
	if _talk_target and GameState.in_dialogue:
		look_at = _talk_target.global_position
	elif not moving and is_instance_valid(follow_target):
		look_at = follow_target.global_position
	if look_at is Vector3:
		var to := (look_at as Vector3) - global_position
		desired = atan2(to.x, to.z) - rotation.y
	_visual.rotation.y = lerp_angle(_visual.rotation.y, desired, 1.0 - exp(-8.0 * delta))


## One step along a navmesh path to `goal`. Returns true while moving.
func _walk(goal: Vector3, delta: float) -> bool:
	var flat := goal - global_position
	flat.y = 0.0
	if flat.length() < 0.35:
		if walk_to is Vector3:
			walk_to = null
		return false
	_repath -= delta
	if _repath <= 0.0 or _path.is_empty():
		_repath = 0.4
		var map := get_world_3d().navigation_map
		_path = NavigationServer3D.map_get_path(map, global_position, goal, true)
	var next := goal
	while _path.size() > 1 and Vector2(_path[0].x - global_position.x, _path[0].z - global_position.z).length() < 0.3:
		_path.remove_at(0)
	if _path.size() > 0:
		next = _path[0]
		if Vector2(next.x - global_position.x, next.z - global_position.z).length() < 0.3 and _path.size() > 1:
			next = _path[1]
	var dir := next - global_position
	dir.y = 0.0
	if dir.length() < 0.01:
		return false
	dir = dir.normalized()
	global_position += dir * minf(WALK_SPEED * delta, flat.length())
	global_position.y = 0.0
	_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(dir.x, dir.z) - rotation.y, 1.0 - exp(-10.0 * delta))
	return true
