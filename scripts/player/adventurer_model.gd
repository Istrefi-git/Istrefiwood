extends Node3D
## Procedural low-poly adventurer with a simple code-driven walk cycle.
## Faces local +Z. Call `animate(delta, speed_ratio)` every frame.

const PropFactory := preload("res://scripts/world/prop_factory.gd")

const SKIN := Color("f2c29b")
const HAIR := Color("b5562e")
const TUNIC := Color("2f8f83")
const TUNIC_TRIM := Color("e0b04a")
const PANTS := Color("5b4636")
const BOOTS := Color("3b2a20")
const CAPE := Color("c0392b")
const LEATHER := Color("7a4a2a")

var _body: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _cape: Node3D
var _phase := 0.0
var _time := 0.0


func _ready() -> void:
	_build()


func _build() -> void:
	_left_leg = _make_limb_pivot(Vector3(-0.14, 0.78, 0))
	_right_leg = _make_limb_pivot(Vector3(0.14, 0.78, 0))
	for leg: Node3D in [_left_leg, _right_leg]:
		PropFactory.add_cylinder(leg, 0.1, 0.09, 0.5, PANTS, Vector3(0, -0.25, 0), 8)
		PropFactory.add_box(leg, Vector3(0.2, 0.26, 0.3), BOOTS, Vector3(0, -0.6, 0.04))
		PropFactory.add_box(leg, Vector3(0.22, 0.06, 0.32), BOOTS.lightened(0.15), Vector3(0, -0.47, 0.04))

	_body = Node3D.new()
	_body.position = Vector3(0, 0.78, 0)
	add_child(_body)
	# Torso (tunic), belt and collar.
	PropFactory.add_cylinder(_body, 0.24, 0.3, 0.62, TUNIC, Vector3(0, 0.33, 0), 10)
	PropFactory.add_cylinder(_body, 0.32, 0.36, 0.18, TUNIC, Vector3(0, 0.02, 0), 10)
	PropFactory.add_cylinder(_body, 0.31, 0.31, 0.08, LEATHER, Vector3(0, 0.12, 0), 10)
	PropFactory.add_box(_body, Vector3(0.1, 0.1, 0.04), TUNIC_TRIM, Vector3(0, 0.12, 0.31))
	PropFactory.add_cylinder(_body, 0.17, 0.23, 0.07, TUNIC_TRIM, Vector3(0, 0.64, 0), 10)
	# Satchel strap and pouch.
	PropFactory.add_box(_body, Vector3(0.06, 0.75, 0.04), LEATHER, Vector3(0, 0.35, 0.27), Vector3(0, 0, 38))
	PropFactory.add_box(_body, Vector3(0.18, 0.18, 0.1), LEATHER, Vector3(-0.27, 0.05, 0.12))
	# Sheathed sword on the back.
	PropFactory.add_box(_body, Vector3(0.09, 0.85, 0.06), LEATHER.darkened(0.3), Vector3(0.0, 0.32, -0.3), Vector3(0, 0, -30))
	PropFactory.add_box(_body, Vector3(0.3, 0.05, 0.07), Color("c9c3b6"), Vector3(-0.21, 0.72, -0.3), Vector3(0, 0, -30))
	PropFactory.add_cylinder(_body, 0.03, 0.03, 0.2, LEATHER, Vector3(-0.27, 0.83, -0.3), 6, Vector3(0, 0, -30))

	# Head.
	var head := Node3D.new()
	head.position = Vector3(0, 0.92, 0)
	_body.add_child(head)
	PropFactory.add_sphere(head, 0.25, SKIN, Vector3.ZERO, Vector3.ONE, 14)
	PropFactory.add_sphere(head, 0.27, HAIR, Vector3(0, 0.08, -0.05), Vector3(1, 0.85, 1), 12)
	PropFactory.add_box(head, Vector3(0.36, 0.12, 0.2), HAIR, Vector3(0, 0.17, 0.12), Vector3(-15, 0, 0))
	PropFactory.add_sphere(head, 0.12, HAIR, Vector3(0, -0.05, -0.24), Vector3(1, 1.4, 1), 8)
	for sx: float in [-1.0, 1.0]:
		PropFactory.add_sphere(head, 0.035, Color("2b2233"), Vector3(sx * 0.09, 0.02, 0.225), Vector3.ONE, 6)
		PropFactory.add_sphere(head, 0.04, Color("f5a5a0"), Vector3(sx * 0.15, -0.07, 0.19), Vector3(1, 0.6, 0.4), 6)
	PropFactory.add_sphere(head, 0.04, SKIN.darkened(0.05), Vector3(0, -0.03, 0.25), Vector3.ONE, 6)

	# Arms.
	_left_arm = _make_limb_pivot(Vector3(-0.33, 0.62, 0), _body)
	_right_arm = _make_limb_pivot(Vector3(0.33, 0.62, 0), _body)
	for arm: Node3D in [_left_arm, _right_arm]:
		PropFactory.add_sphere(arm, 0.11, TUNIC, Vector3(0, -0.02, 0), Vector3.ONE, 8)
		PropFactory.add_cylinder(arm, 0.08, 0.07, 0.45, TUNIC, Vector3(0, -0.24, 0), 8)
		PropFactory.add_cylinder(arm, 0.08, 0.08, 0.12, LEATHER, Vector3(0, -0.42, 0), 8)
		PropFactory.add_sphere(arm, 0.075, SKIN, Vector3(0, -0.53, 0), Vector3.ONE, 8)

	# Cape hangs from the shoulders and sways.
	_cape = _make_limb_pivot(Vector3(0, 0.62, -0.22), _body)
	PropFactory.add_box(_cape, Vector3(0.56, 0.95, 0.04), CAPE, Vector3(0, -0.47, -0.02))
	PropFactory.add_box(_cape, Vector3(0.6, 0.08, 0.06), CAPE.darkened(0.2), Vector3(0, -0.02, 0))


func _make_limb_pivot(pos: Vector3, parent: Node3D = self) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	parent.add_child(pivot)
	return pivot


## speed_ratio: 0 = standing still, 1 = full walking speed.
func animate(delta: float, speed_ratio: float) -> void:
	_time += delta
	speed_ratio = clampf(speed_ratio, 0.0, 1.2)
	_phase += delta * (4.0 + 6.5 * speed_ratio)
	var swing := sin(_phase) * 0.75 * speed_ratio
	_left_leg.rotation.x = swing
	_right_leg.rotation.x = -swing
	_left_arm.rotation.x = -swing * 0.8
	_right_arm.rotation.x = swing * 0.8
	_left_arm.rotation.z = -0.08
	_right_arm.rotation.z = 0.08
	var bob := absf(sin(_phase)) * 0.07 * speed_ratio
	var breathe := sin(_time * 2.2) * 0.012 * (1.0 - speed_ratio)
	_body.position.y = 0.78 + bob + breathe
	_body.rotation.x = 0.08 * speed_ratio
	_cape.rotation.x = -0.15 - 0.45 * speed_ratio + sin(_time * 3.0 + _phase * 0.5) * 0.06
