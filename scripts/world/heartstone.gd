extends Node3D
## The Heartstone: a floating magical crystal on a stone shrine in the
## village square. The crystal slowly spins, bobs and pulses with light.

const PropFactory := preload("res://scripts/world/prop_factory.gd")

const CRYSTAL_COLOR := Color("5ff2e0")
const RUNE_COLOR := Color("8ffcff")

var _crystal: Node3D
var _light: OmniLight3D
var _runes: Array[MeshInstance3D] = []
var _time := 0.0


func _ready() -> void:
	_build_shrine()
	_build_crystal()
	_build_sparkles()


func _process(delta: float) -> void:
	_time += delta
	_crystal.rotation.y += delta * 0.6
	_crystal.position.y = 3.05 + sin(_time * 1.6) * 0.12
	var pulse := 0.5 + 0.5 * sin(_time * 2.2)
	_light.light_energy = 1.6 + pulse * 0.8
	for i in _runes.size():
		var rune_pulse := 0.5 + 0.5 * sin(_time * 2.2 + i * 1.3)
		_runes[i].transparency = 0.15 + (1.0 - rune_pulse) * 0.45


func _build_shrine() -> void:
	# Tiered round platform.
	PropFactory.add_cylinder(self, 2.3, 2.4, 0.25, PropFactory.STONE_DARK, Vector3(0, 0.125, 0), 16)
	PropFactory.add_cylinder(self, 1.75, 1.85, 0.25, PropFactory.STONE, Vector3(0, 0.375, 0), 16)
	# Pedestal.
	PropFactory.add_cylinder(self, 0.55, 0.85, 1.1, PropFactory.STONE, Vector3(0, 1.05, 0), 8)
	PropFactory.add_cylinder(self, 0.8, 0.6, 0.25, PropFactory.STONE_DARK, Vector3(0, 1.72, 0), 8)
	# Four small rune pillars around the pedestal.
	for i in 4:
		var a := float(i) / 4.0 * TAU + PI * 0.25
		var p := Vector3(cos(a) * 1.45, 0, sin(a) * 1.45)
		PropFactory.add_box(self, Vector3(0.32, 1.1, 0.32), PropFactory.STONE, p + Vector3(0, 1.05, 0))
		PropFactory.add_box(self, Vector3(0.42, 0.14, 0.42), PropFactory.STONE_DARK, p + Vector3(0, 1.65, 0))
		var rune := PropFactory.add_box(self, Vector3(0.12, 0.45, 0.34), RUNE_COLOR,
			p + Vector3(0, 1.05, 0), Vector3(0, -rad_to_deg(a), 0), 1.2)
		rune.material_override = rune.material_override.duplicate()
		rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rune.add_to_group(PropFactory.DYNAMIC_GROUP)
		_runes.append(rune)
		var orb := PropFactory.add_sphere(self, 0.1, RUNE_COLOR, p + Vector3(0, 1.85, 0), Vector3.ONE, 8, 1.2)
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PropFactory.add_cylinder_collider(self, 1.9, 2.0, Vector3(0, 1.0, 0))


func _build_crystal() -> void:
	_crystal = Node3D.new()
	_crystal.name = "Crystal"
	_crystal.add_to_group(PropFactory.DYNAMIC_GROUP)
	_crystal.position = Vector3(0, 3.05, 0)
	add_child(_crystal)
	var top := PropFactory.add_cylinder(_crystal, 0.0, 0.45, 0.95, CRYSTAL_COLOR, Vector3(0, 0.475, 0), 6, Vector3.ZERO, 0.9)
	var bottom := PropFactory.add_cylinder(_crystal, 0.45, 0.0, 0.7, CRYSTAL_COLOR.darkened(0.15), Vector3(0, -0.35, 0), 6, Vector3.ZERO, 0.9)
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bottom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Small orbiting shards.
	for i in 3:
		var a := float(i) / 3.0 * TAU
		var shard := PropFactory.add_cylinder(_crystal, 0.0, 0.12, 0.35, CRYSTAL_COLOR.lightened(0.2),
			Vector3(cos(a) * 0.85, 0.1 * i, sin(a) * 0.85), 4, Vector3(0, 0, 15), 1.2)
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_light = OmniLight3D.new()
	_light.light_color = CRYSTAL_COLOR
	_light.light_energy = 2.0
	_light.omni_range = 7.0
	_light.position = Vector3(0, 3.0, 0)
	_light.add_to_group(PropFactory.DYNAMIC_GROUP)
	add_child(_light)


func _build_sparkles() -> void:
	var sparkles := CPUParticles3D.new()
	sparkles.add_to_group(PropFactory.DYNAMIC_GROUP)
	sparkles.position = Vector3(0, 2.2, 0)
	sparkles.amount = 28
	sparkles.lifetime = 2.6
	sparkles.preprocess = 2.6
	sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparkles.emission_sphere_radius = 1.0
	sparkles.direction = Vector3.UP
	sparkles.spread = 25.0
	sparkles.gravity = Vector3(0, 0.6, 0)
	sparkles.initial_velocity_min = 0.2
	sparkles.initial_velocity_max = 0.6
	sparkles.scale_amount_min = 0.5
	sparkles.scale_amount_max = 1.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.7, 1.0, 0.98, 0.0))
	ramp.add_point(0.25, Color(0.7, 1.0, 0.98, 1.0))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.7, 1.0, 0.98, 0.0))
	sparkles.color_ramp = ramp
	sparkles.mesh = create_glow_quad(0.14)
	sparkles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparkles)


## A soft round billboard quad used for magic particles.
static func create_glow_quad(size: float) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	mesh.material = mat
	return mesh
