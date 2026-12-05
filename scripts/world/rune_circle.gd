extends Node3D
## A glowing rune circle on the ground: a bright ring, a soft inner glow,
## slowly turning rune marks and rising sparks. Used for entrances and exits
## (gold) and battle circles (red). Built from primitives, so it runs on the
## Compatibility renderer.

const COLOR_PORTAL := Color("ffc23d")
const COLOR_BATTLE := Color("ff3b2f")
const COLOR_DORMANT := Color("8a8a8a")

var radius := 1.3
var color := COLOR_PORTAL

var _ring_mat: StandardMaterial3D
var _inner_ring_mat: StandardMaterial3D
var _glow_mat: StandardMaterial3D
var _rune_mat: StandardMaterial3D
var _runes: Node3D
var _sparks: CPUParticles3D
var _time := 0.0
var _active := true


func setup(circle_color: Color, circle_radius: float) -> void:
	color = circle_color
	radius = circle_radius
	for child in get_children():
		child.queue_free()
	_build()
	_apply_color()


func _process(delta: float) -> void:
	_time += delta
	if _runes:
		_runes.rotation.y += delta * (0.35 if _active else 0.08)
	if _glow_mat:
		var pulse := 0.5 + 0.5 * sin(_time * 2.4)
		var strength := 1.0 if _active else 0.35
		_glow_mat.albedo_color.a = (0.28 + 0.2 * pulse) * strength
		_ring_mat.albedo_color.a = (0.75 + 0.25 * pulse) * strength


## Active circles glow and spark; dormant ones are dim and grey.
func set_active(active: bool) -> void:
	_active = active
	_apply_color()


func _apply_color() -> void:
	if _ring_mat == null:
		return
	var c := color if _active else COLOR_DORMANT
	_ring_mat.albedo_color = Color(c.lightened(0.15), _ring_mat.albedo_color.a)
	_inner_ring_mat.albedo_color = Color(c, 0.7 if _active else 0.25)
	_glow_mat.albedo_color = Color(c, _glow_mat.albedo_color.a)
	_rune_mat.albedo_color = Color(c.lightened(0.3), 0.95 if _active else 0.3)
	_sparks.emitting = _active
	(_sparks.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(c.lightened(0.3), 0.9)


## Additive materials glow; the rings and runes use normal blending so their
## colour stays clear on bright grass.
func _glow_material(additive: bool = true) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(color, 1.0)
	return mat


func _mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _build() -> void:
	# Soft round glow filling the circle (radial gradient texture).
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.9))
	gradient.add_point(0.55, Color(1, 1, 1, 0.35))
	gradient.set_color(gradient.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 128
	tex.height = 128
	_glow_mat = _glow_material()
	_glow_mat.albedo_texture = tex
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.4
	_mesh(plane, _glow_mat, Vector3(0, 0.04, 0))

	# Bright outer ring and a thinner inner ring.
	_ring_mat = _glow_material(false)
	var ring := TorusMesh.new()
	ring.inner_radius = radius * 0.9
	ring.outer_radius = radius
	ring.rings = 48
	ring.ring_segments = 6
	_mesh(ring, _ring_mat, Vector3(0, 0.06, 0)).scale = Vector3(1, 0.25, 1)
	_inner_ring_mat = _glow_material(false)
	var inner := TorusMesh.new()
	inner.inner_radius = radius * 0.6
	inner.outer_radius = radius * 0.64
	inner.rings = 40
	inner.ring_segments = 4
	_mesh(inner, _inner_ring_mat, Vector3(0, 0.055, 0)).scale = Vector3(1, 0.2, 1)

	# Rune marks between the rings, slowly turning.
	_runes = Node3D.new()
	add_child(_runes)
	_rune_mat = _glow_material(false)
	var count := 8
	for i in count:
		var a := TAU * i / count
		var mark := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(radius * 0.16, 0.02, radius * 0.05) if i % 2 == 0 else Vector3(radius * 0.07, 0.02, radius * 0.16)
		mark.mesh = box
		mark.material_override = _rune_mat
		mark.position = Vector3(cos(a), 0, sin(a)) * radius * 0.77 + Vector3(0, 0.07, 0)
		mark.rotation.y = -a
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_runes.add_child(mark)

	# Sparks rising from the ring.
	_sparks = CPUParticles3D.new()
	_sparks.amount = 16 if radius < 1.6 else 26
	_sparks.lifetime = 1.6
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_sparks.emission_ring_axis = Vector3.UP
	_sparks.emission_ring_radius = radius * 0.95
	_sparks.emission_ring_inner_radius = radius * 0.6
	_sparks.emission_ring_height = 0.05
	_sparks.direction = Vector3.UP
	_sparks.spread = 10.0
	_sparks.gravity = Vector3(0, 0.6, 0)
	_sparks.initial_velocity_min = 0.4
	_sparks.initial_velocity_max = 0.9
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	_sparks.scale_amount_curve = curve
	var quad := QuadMesh.new()
	quad.size = Vector2(0.08, 0.08)
	var spark_mat := _glow_material()
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = spark_mat
	_sparks.mesh = quad
	_sparks.position = Vector3(0, 0.1, 0)
	add_child(_sparks)
