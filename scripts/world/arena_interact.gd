extends "res://scripts/world/circle_node.gd"
## Things to use in an arena room (phase 9.5): the gate to the next room,
## a chest, a rune stone of a puzzle and a hidden lever. Used with the
## action button / a tap (the gate also by stepping into it). arena_room.gd
## gives each one a callback.

const PropFactory := preload("res://scripts/world/prop_factory.gd")

## "gate", "chest", "stone", "lever".
var kind := "gate"
var on_use: Callable
var _label: Label3D
var _sub: Label3D
var _glow: MeshInstance3D
var _glow_mat: StandardMaterial3D
var _lit := false
var _time := 0.0
var _lid: Node3D
var _handle: Node3D


func setup(what: String, title: String, callback: Callable) -> void:
	kind = what
	display_name = title
	on_use = callback
	match kind:
		"gate":
			interact_verb = "GÅ VIDERE"
			trigger_radius = 0.9
			interact_radius = 2.6
		"chest":
			interact_verb = "ÅPNE"
			trigger_radius = -1.0
			interact_radius = 2.2
		"stone":
			interact_verb = "BERØR"
			trigger_radius = -1.0
			interact_radius = 1.9
		"lever":
			interact_verb = "TREKK"
			trigger_radius = -1.0
			interact_radius = 1.8


func _ready() -> void:
	match kind:
		"gate":
			_build_circle(RuneCircle.COLOR_PORTAL, 1.3)
			_label = _make_label(display_name.to_upper(), 60, 2.4, Color("f6e7c8"))
			_sub = _make_label("", 40, 1.7, Color(1, 1, 1, 0.8))
		"chest":
			_build_circle(Color("ffd27a"), 0.9)
			circle.visible = false
			_build_chest()
			_label = _make_label(display_name, 44, 1.6, Color("ffe08a"))
		"stone":
			_build_circle(Color("9fd0ff"), 0.75)
			circle.visible = false
			_build_stone()
			_label = _make_label(display_name.to_upper(), 50, 2.3, Color("dfeaff"))
		"lever":
			_build_circle(Color("ffd27a"), 0.6)
			circle.visible = false
			_build_lever()


func set_subtitle(text: String) -> void:
	if _sub:
		_sub.text = text


## Rune stones light up when pressed in the right order.
func set_lit(lit: bool) -> void:
	_lit = lit
	if _glow_mat:
		_glow_mat.emission_energy_multiplier = 2.6 if lit else 0.35
		_glow_mat.albedo_color = Color("ffe08a") if lit else Color("7aa6d8")
		_glow_mat.emission = _glow_mat.albedo_color


func open_lid() -> void:
	if _lid:
		create_tween().tween_property(_lid, "rotation_degrees:x", -105.0, 0.45).set_trans(Tween.TRANS_BACK)


func pull() -> void:
	if _handle:
		create_tween().tween_property(_handle, "rotation_degrees:z", -40.0, 0.3).set_trans(Tween.TRANS_BACK)


func _process(delta: float) -> void:
	super._process(delta)
	_time += delta
	if kind == "lever" and _glow_mat and _enabled:
		_glow_mat.emission_energy_multiplier = 0.6 + 0.5 * sin(_time * 3.0)


func _trigger() -> void:
	# Chests, stones and levers can be used again until they are done.
	if kind != "gate":
		_triggered = false
	if on_use.is_valid():
		on_use.call(self)


func _build_chest() -> void:
	var body := PropFactory.add_box(self, Vector3(1.0, 0.55, 0.65), Color("7a4a26"), Vector3(0, 0.28, 0))
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for x in [-0.42, 0.42]:
		PropFactory.add_box(self, Vector3(0.08, 0.58, 0.68), Color("c9a24a"), Vector3(x, 0.29, 0))
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.55, -0.32)
	add_child(_lid)
	PropFactory.add_box(_lid, Vector3(1.04, 0.22, 0.68), Color("8a5a2e"), Vector3(0, 0.11, 0.32))
	PropFactory.add_box(_lid, Vector3(1.06, 0.06, 0.1), Color("c9a24a"), Vector3(0, 0.2, 0.64))
	_glow = PropFactory.add_sphere(self, 0.12, Color("ffe08a"), Vector3(0, 0.75, 0.0), Vector3(1, 1, 1), 8, 2.0)
	_collider(Vector3(1.1, 0.8, 0.8))


func _build_stone() -> void:
	PropFactory.add_box(self, Vector3(0.8, 0.25, 0.8), Color("5a5650"), Vector3(0, 0.12, 0))
	var stone := PropFactory.add_box(self, Vector3(0.6, 1.5, 0.45), Color("6e6a62"), Vector3(0, 1.0, 0))
	stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var quad := BoxMesh.new()
	quad.size = Vector3(0.34, 0.34, 0.04)
	_glow = MeshInstance3D.new()
	_glow.mesh = quad
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.emission_enabled = true
	_glow.material_override = _glow_mat
	_glow.position = Vector3(0, 1.25, 0.24)
	add_child(_glow)
	set_lit(false)
	_collider(Vector3(0.8, 1.8, 0.6))


func _build_lever() -> void:
	PropFactory.add_box(self, Vector3(0.5, 0.3, 0.35), Color("4a4640"), Vector3(0, 0.15, 0))
	_handle = Node3D.new()
	_handle.position = Vector3(0, 0.3, 0)
	_handle.rotation_degrees.z = 35.0
	add_child(_handle)
	PropFactory.add_box(_handle, Vector3(0.07, 0.7, 0.07), Color("6a5a48"), Vector3(0, 0.35, 0))
	var knob := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.18
	knob.mesh = sphere
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.albedo_color = Color("ffd27a")
	_glow_mat.emission_enabled = true
	_glow_mat.emission = Color("ffd27a")
	knob.material_override = _glow_mat
	knob.position = Vector3(0, 0.72, 0)
	_handle.add_child(knob)


func _collider(size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0, size.y * 0.5, 0)
	body.add_child(shape)
	add_child(body)
