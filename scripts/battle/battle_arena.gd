extends Node3D
## The battle backdrop: a forest clearing outside Greenvale with a trodden dirt
## circle in the middle. The boss fight takes place in a darker, deeper part
## of the forest.

const PropFactory := preload("res://scripts/world/prop_factory.gd")
const EnvironmentBuilder := preload("res://scripts/world/environment_builder.gd")
const GrassShader := preload("res://assets/shaders/grass_ground.gdshader")

var _rng := RandomNumberGenerator.new()


func build(boss: bool) -> void:
	_rng.seed = 4242 if boss else 1717
	EnvironmentBuilder.build(self)
	if boss:
		var env: Environment = ($WorldEnvironment as WorldEnvironment).environment
		env.fog_light_color = Color("9fb7a2")
		env.fog_density = 0.02
		env.adjustment_brightness = 0.92
		($Sun as DirectionalLight3D).light_color = Color("ffe2b8")
	_build_ground(boss)
	_build_trees(boss)
	_build_scatter(boss)


func _build_ground(boss: bool) -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	ground.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = GrassShader
	ground.material_override = mat
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	# Trodden dirt circle where the fighters stand.
	var dirt := Color("8a6a45") if boss else Color("b08d5e")
	PropFactory.add_cylinder(self, 5.6, 5.6, 0.03, dirt.darkened(0.15), Vector3(0, 0.015, 0), 40)
	PropFactory.add_cylinder(self, 5.0, 5.0, 0.04, dirt, Vector3(0, 0.02, 0), 40)
	# Stepping stones around the edge.
	for i in 14:
		var a := TAU * i / 14.0 + _rng.randf_range(-0.1, 0.1)
		var stone := PropFactory.create_rock(_rng, _rng.randf_range(0.25, 0.4), false)
		stone.position = Vector3(cos(a) * 5.4, 0, sin(a) * 5.4 * 0.8)
		add_child(stone)


func _build_trees(boss: bool) -> void:
	# A horseshoe of trees behind and beside the clearing; the camera side stays open.
	var count := 70 if boss else 55
	var placed := 0
	var tries := 0
	while placed < count and tries < 800:
		tries += 1
		var a := _rng.randf_range(-PI * 1.05, PI * 0.05)  # mostly behind (negative z)
		var r := _rng.randf_range(8.0, 20.0)
		var p := Vector3(cos(a) * r * 1.3, 0, sin(a) * r)
		if p.z > 3.0:
			continue
		var pine_chance := 0.75 if boss else 0.35
		var tree := PropFactory.create_pine_tree(_rng) if _rng.randf() < pine_chance else PropFactory.create_round_tree(_rng)
		tree.position = p
		tree.rotation.y = _rng.randf() * TAU
		tree.scale = Vector3.ONE * _rng.randf_range(1.0, 1.5) * (1.25 if boss else 1.0)
		add_child(tree)
		placed += 1


func _build_scatter(boss: bool) -> void:
	for i in 12:
		var p := _ring_point(6.2, 12.0)
		var bush := PropFactory.create_bush(_rng)
		bush.position = p
		add_child(bush)
	for i in 8:
		var rock := PropFactory.create_rock(_rng, _rng.randf_range(0.5, 1.2), false)
		rock.position = _ring_point(6.0, 13.0)
		add_child(rock)
	# Grass tufts (one multimesh).
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.045
	blade.height = 0.36
	blade.radial_segments = 4
	blade.rings = 1
	blade.cap_top = false
	blade.cap_bottom = false
	var grass := [Color("5aa640"), Color("6dbb4e"), Color("4c9638"), Color("86c95a")]
	if boss:
		grass = [Color("3f7a35"), Color("4a8a3c"), Color("37692f"), Color("5b8f45")]
	var xf: Array[Transform3D] = []
	var cols: Array[Color] = []
	for i in 700:
		var p := _ring_point(5.3, 18.0)
		var col: Color = grass[_rng.randi() % grass.size()]
		var s := _rng.randf_range(0.7, 1.3)
		for k in 3:
			var basis := Basis.from_euler(Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf() * TAU, _rng.randf_range(-0.35, 0.35)))
			basis = basis.scaled(Vector3(s, s, s))
			xf.append(Transform3D(basis, p + Vector3(_rng.randf_range(-0.1, 0.1), 0.15 * s, _rng.randf_range(-0.1, 0.1))))
			cols.append(col)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	blade.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i].srgb_to_linear())
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# Flowers (not in the boss forest).
	if not boss:
		var palette := [Color("ff6f91"), Color("ffd166"), Color("ffffff"), Color("c77dff")]
		for i in 40:
			var p := _ring_point(5.5, 12.0)
			PropFactory.add_sphere(self, 0.08, palette[_rng.randi() % palette.size()], p + Vector3(0, 0.2, 0), Vector3.ONE, 6)
	# Floating motes for atmosphere.
	var motes := CPUParticles3D.new()
	motes.amount = 40
	motes.lifetime = 6.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(10, 2, 6)
	motes.position = Vector3(0, 2.2, -2)
	motes.direction = Vector3(0, 1, 0)
	motes.spread = 180.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.25
	var qm := QuadMesh.new()
	qm.size = Vector2(0.06, 0.06)
	var mm_mat := StandardMaterial3D.new()
	mm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm_mat.albedo_color = Color(0.7, 1.0, 0.6, 0.8) if boss else Color(1.0, 0.95, 0.7, 0.7)
	qm.material = mm_mat
	motes.mesh = qm
	add_child(motes)


func _ring_point(inner: float, outer: float) -> Vector3:
	for i in 30:
		var p := Vector3(_rng.randf_range(-outer, outer), 0, _rng.randf_range(-outer * 0.8, outer * 0.5))
		var d := Vector2(p.x, p.z / 0.85).length()
		if d >= inner and d <= outer:
			return p
	return Vector3(outer, 0, 0)
