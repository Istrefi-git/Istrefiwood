extends Node3D
## A cracked wall across a dungeon hall (dungeon_builder.gd `secrets`).
## Faint light leaks through the cracks; examining it brings the wall down
## for good (saved flag), lifts the darkness off the hidden rooms behind and
## lets the builder bake the navmesh again.
##
## Interactable contract: interact_radius, interact(player), group
## "interactable" and a tap collider whose meta "interactable" is this node.

const PropFactory := preload("res://scripts/world/prop_factory.gd")
const NPC_LAYER := 4

var interact_radius := 2.8
var display_name := "Sprukken vegg"
var interact_verb := "UNDERSØK"

var _flag := ""
var _text := ""
var _width := 3.0
var _builder: Node = null
var _cover: Node3D = null
var _color := Color("4e4237")
var _opened := false
var _body: StaticBody3D
var _visual: Node3D
var _area: Area3D


func setup(data: Dictionary, flag: String, builder: Node, cover: Node3D, color: Color) -> void:
	_flag = flag
	_text = str(data.get("text", "Veggen raser sammen! En skjult gang åpner seg bak den."))
	_width = float(data.get("w", 3.0)) + 0.4
	_builder = builder
	_cover = cover
	_color = color


func _ready() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_flag)
	# Uneven stacked stones.
	var rows := 4
	for r in rows:
		var x := -_width * 0.5
		while x < _width * 0.5:
			var w := rng.randf_range(0.6, 1.1)
			w = minf(w, _width * 0.5 - x)
			PropFactory.add_box(_visual, Vector3(w - 0.04, 0.62, 0.9), _color.darkened(rng.randf_range(0.0, 0.18)),
				Vector3(x + w * 0.5, 0.33 + r * 0.66, 0))
			x += w
	# Glowing cracks: a hint that something lies behind.
	for k in 4:
		PropFactory.add_box(_visual, Vector3(0.05, rng.randf_range(0.5, 1.1), 0.92), Color("ffd27a"),
			Vector3(rng.randf_range(-_width * 0.35, _width * 0.35), rng.randf_range(0.6, 2.0), 0),
			Vector3(0, 0, rng.randf_range(-35, 35)), 1.6)
	var hint := OmniLight3D.new()
	hint.light_color = Color("ffd27a")
	hint.light_energy = 0.6
	hint.omni_range = 3.0
	hint.position = Vector3(0, 1.2, 0.8)
	add_child(hint)
	_body = PropFactory.add_box_collider(self, Vector3(_width, 3.0, 0.9), Vector3(0, 1.5, 0))
	_area = Area3D.new()
	_area.collision_layer = NPC_LAYER
	_area.collision_mask = 0
	_area.monitoring = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(_width, 2.6, 1.6)
	shape.shape = box
	shape.position = Vector3(0, 1.3, 0)
	_area.add_child(shape)
	_area.set_meta("interactable", self)
	add_child(_area)
	add_to_group("interactable")


func interact(_player: Node3D) -> void:
	if _opened:
		return
	_opened = true
	remove_from_group("interactable")
	_area.collision_layer = 0
	GameState.flags[_flag] = true
	GameState.add_xp(60)
	GameState.save_game()
	Events.notification_requested.emit(_text)
	_dust()
	var tw := create_tween()
	tw.tween_property(_visual, "position:y", -3.2, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if _cover:
		var c := _cover
		tw.parallel().tween_property(c, "position:y", 6.0, 0.9)
		tw.tween_callback(c.queue_free)
	_body.queue_free()
	if is_instance_valid(_builder) and _builder.has_method("reveal"):
		_builder.call("reveal", _flag)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_builder) and _builder.has_method("rebake"):
		_builder.call("rebake")


func _dust() -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 40
	p.lifetime = 1.4
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(_width * 0.5, 1.2, 0.4)
	p.position = Vector3(0, 1.2, 0)
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -3.0, 0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.12
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _color.lightened(0.2)
	mesh.material = mat
	p.mesh = mesh
	add_child(p)
	p.emitting = true
