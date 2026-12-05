extends Node3D
## Base for rune circles the player uses by stepping into them, tapping them
## or pressing the action button nearby: entrances, exits and battle circles.
##
## Implements the interactable contract used by the player:
##   interact_radius, interact(player), group "interactable", and a tap
##   collider (an Area3D, so the player can walk onto the circle) whose meta
##   "interactable" points back here.

const RuneCircle := preload("res://scripts/world/rune_circle.gd")
const NPC_LAYER := 4

var interact_radius := 2.4
var display_name := ""
var interact_verb := "GÅ INN"
## Distance from the centre that counts as stepping into the circle.
var trigger_radius := 0.8

var circle: Node3D
var _area: Area3D
## The player must be outside the circle once before it can trigger, so
## arriving on top of a circle (e.g. after a battle) does nothing.
var _armed := false
var _triggered := false
var _enabled := true


func _build_circle(color: Color, radius: float) -> void:
	circle = Node3D.new()
	circle.set_script(RuneCircle)
	add_child(circle)
	circle.call("setup", color, radius)
	_area = Area3D.new()
	_area.collision_layer = NPC_LAYER
	_area.collision_mask = 0
	_area.monitoring = false
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = 0.6
	shape.shape = cyl
	shape.position = Vector3(0, 0.3, 0)
	_area.add_child(shape)
	_area.set_meta("interactable", self)
	add_child(_area)
	add_to_group("interactable")


func set_enabled(enabled: bool) -> void:
	_enabled = enabled
	if circle:
		circle.call("set_active", enabled)
	if enabled:
		add_to_group("interactable")
	else:
		remove_from_group("interactable")


func _process(_delta: float) -> void:
	var player := GameState.player_node
	if not is_instance_valid(player) or _triggered:
		return
	var offset := player.global_position - global_position
	offset.y = 0.0
	var d := offset.length()
	if not _armed:
		_armed = d > trigger_radius + 0.4
		return
	if _enabled and d < trigger_radius and not GameState.in_dialogue and not GameState.in_battle:
		# Walking through a circle on the way to somewhere else does not count.
		if player.has_method("is_walking_past") and player.call("is_walking_past", global_position, trigger_radius + 0.6):
			return
		_fire()


func interact(_player: Node3D) -> void:
	if _enabled and not _triggered and not GameState.in_battle:
		_fire()


func _fire() -> void:
	_triggered = true
	_trigger()


## Override: what happens when the circle is used.
func _trigger() -> void:
	pass


func _make_label(text: String, size: int, y: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.01
	label.position = Vector3(0, y, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = color
	label.outline_size = 14
	label.outline_modulate = Color(0.08, 0.05, 0.03, 0.95)
	label.render_priority = 5
	label.outline_render_priority = 4
	add_child(label)
	return label
