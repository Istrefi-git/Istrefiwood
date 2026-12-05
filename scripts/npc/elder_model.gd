extends Node3D
## Procedural model for Elder Maren, keeper of the Heartstone. Faces local +Z.

const PropFactory := preload("res://scripts/world/prop_factory.gd")

const ROBE := Color("3b4fa0")
const ROBE_TRIM := Color("e0b04a")
const SKIN := Color("eab48f")
const HAIR := Color("e6e2dc")
const STAFF := Color("6b4226")
const GEM := Color("7dffb2")

var _body: Node3D
var _time := 0.0


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	# Long robe with golden hem and sash.
	PropFactory.add_cylinder(_body, 0.24, 0.46, 1.25, ROBE, Vector3(0, 0.625, 0), 12)
	PropFactory.add_cylinder(_body, 0.47, 0.48, 0.08, ROBE_TRIM, Vector3(0, 0.05, 0), 12)
	PropFactory.add_cylinder(_body, 0.29, 0.31, 0.1, ROBE_TRIM, Vector3(0, 0.82, 0), 12)
	PropFactory.add_box(_body, Vector3(0.08, 1.15, 0.03), ROBE_TRIM, Vector3(0, 0.62, 0.36), Vector3(-11, 0, 0))
	# Shawl / hood resting on the shoulders.
	PropFactory.add_cylinder(_body, 0.2, 0.36, 0.25, Color("2c3b7a"), Vector3(0, 1.2, 0), 12)
	# Head with grey hair bun.
	PropFactory.add_sphere(_body, 0.22, SKIN, Vector3(0, 1.48, 0.02), Vector3.ONE, 14)
	PropFactory.add_sphere(_body, 0.235, HAIR, Vector3(0, 1.55, -0.04), Vector3(1, 0.8, 1), 12)
	PropFactory.add_sphere(_body, 0.12, HAIR, Vector3(0, 1.68, -0.16), Vector3.ONE, 8)
	for sx: float in [-1.0, 1.0]:
		PropFactory.add_sphere(_body, 0.03, Color("2b2233"), Vector3(sx * 0.08, 1.5, 0.215), Vector3.ONE, 6)
		PropFactory.add_sphere(_body, 0.035, Color("f2a3a0"), Vector3(sx * 0.13, 1.43, 0.18), Vector3(1, 0.6, 0.4), 6)
	# Arms holding the staff.
	PropFactory.add_cylinder(_body, 0.08, 0.1, 0.55, ROBE, Vector3(0.3, 1.0, 0.12), 8, Vector3(-35, 0, 15))
	PropFactory.add_sphere(_body, 0.07, SKIN, Vector3(0.38, 0.82, 0.3), Vector3.ONE, 8)
	PropFactory.add_cylinder(_body, 0.08, 0.1, 0.5, ROBE, Vector3(-0.3, 1.0, 0.05), 8, Vector3(-10, 0, -12))
	# Staff with a glowing gem.
	PropFactory.add_cylinder(_body, 0.035, 0.045, 2.0, STAFF, Vector3(0.4, 1.0, 0.32), 6)
	PropFactory.add_cylinder(_body, 0.0, 0.1, 0.15, STAFF, Vector3(0.4, 2.05, 0.32), 6, Vector3(180, 0, 0))
	var gem := PropFactory.add_sphere(_body, 0.1, GEM, Vector3(0.4, 2.12, 0.32), Vector3(1, 1.3, 1), 8, 2.5)
	gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func animate(delta: float) -> void:
	_time += delta
	_body.position.y = sin(_time * 1.8) * 0.015
	_body.rotation.z = sin(_time * 0.9) * 0.02
