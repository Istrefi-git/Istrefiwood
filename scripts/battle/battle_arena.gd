extends Node3D
## The battle backdrop, matching the place the fight started in:
##   "forest": a clearing with a trodden dirt circle (darker for the boss),
##   "house":  the inside of the abandoned house,
##   "cave":   the wolves' den, lit by torches and crystals.

const PropFactory := preload("res://scripts/world/prop_factory.gd")
const EnvironmentBuilder := preload("res://scripts/world/environment_builder.gd")
const GrassShader := preload("res://assets/shaders/grass_ground.gdshader")

var _rng := RandomNumberGenerator.new()


func build(boss: bool, theme: String = "forest") -> void:
	_rng.seed = 4242 if boss else 1717
	if theme == "house":
		_build_house()
		return
	if theme == "cave":
		_build_cave()
		return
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
	PropFactory.add_cylinder(self, 5.6, 5.6, 0.03, dirt.darkened(0.15), Vector3(0, 0.015, 0), 40).add_to_group(PropFactory.DYNAMIC_GROUP)
	PropFactory.add_cylinder(self, 5.0, 5.0, 0.04, dirt, Vector3(0, 0.02, 0), 40).add_to_group(PropFactory.DYNAMIC_GROUP)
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


# -----------------------------------------------------------------------------
# Indoor themes
# -----------------------------------------------------------------------------

func _indoor_environment(bg: Color, ambient: Color, ambient_energy: float, fog: Color,
		fog_density: float, sun_color: Color, sun_energy: float) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	if fog_density > 0.0:
		env.fog_enabled = true
		env.fog_light_color = fog
		env.fog_density = fog_density
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-55.0, -20.0, 0.0)
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)


func _torch_light(pos: Vector3, color: Color, energy: float, light_range: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	add_child(light)
	var tw := light.create_tween().set_loops()
	tw.tween_property(light, "light_energy", energy * 1.15, 0.14)
	tw.tween_property(light, "light_energy", energy * 0.88, 0.12)


func _build_house() -> void:
	_indoor_environment(Color("0d0a08"), Color("6b5f55"), 0.45, Color(), 0.0, Color("ffe2c0"), 0.4)
	# Plank floor.
	var planks := [Color("6e4a2e"), Color("7a5334"), Color("664328"), Color("71492b")]
	for i in 26:
		var x := -13.0 + i
		PropFactory.add_box(self, Vector3(0.96, 0.1, 22.0), planks[i % planks.size()], Vector3(x, -0.04, -2.0))
	PropFactory.add_box(self, Vector3(4.6, 0.03, 3.2), Color("8c3a2e"), Vector3(0, 0.03, 0))
	PropFactory.add_box(self, Vector3(4.1, 0.035, 2.7), Color("b5833a"), Vector3(0, 0.04, 0))
	# Back wall and side walls with timber framing.
	var wall_h := 4.2
	PropFactory.add_box(self, Vector3(26, wall_h, 0.4), Color("d8c7a4"), Vector3(0, wall_h * 0.5, -6.5))
	PropFactory.add_box(self, Vector3(26, 0.8, 0.5), Color("7d756c"), Vector3(0, 0.4, -6.45))
	for side: float in [-1.0, 1.0]:
		PropFactory.add_box(self, Vector3(0.4, wall_h, 12), Color("cdbb97"), Vector3(side * 9.5, wall_h * 0.5, -1.0))
	for i in 9:
		PropFactory.add_box(self, Vector3(0.3, wall_h, 0.5), Color("4a2f1f"), Vector3(-12.0 + i * 3.0, wall_h * 0.5, -6.25))
	PropFactory.add_box(self, Vector3(26, 0.3, 0.6), Color("4a2f1f"), Vector3(0, wall_h - 0.15, -6.25))
	# Windows with moonlight.
	for x: float in [-4.5, 4.5]:
		PropFactory.add_box(self, Vector3(1.4, 1.1, 0.06), Color("7fa8d8"), Vector3(x, 2.3, -6.27), Vector3.ZERO, 0.9)
		PropFactory.add_box(self, Vector3(0.12, 1.2, 0.12), Color("4a2f1f"), Vector3(x, 2.3, -6.22))
	# Fireplace in the back.
	PropFactory.add_box(self, Vector3(2.6, 3.0, 1.0), Color("8a8279"), Vector3(0, 1.5, -5.9))
	PropFactory.add_box(self, Vector3(1.5, 1.1, 0.4), Color("1a1410"), Vector3(0, 0.6, -5.4))
	PropFactory.add_sphere(self, 0.35, Color("ff9a3c"), Vector3(0, 0.35, -5.35), Vector3(1.3, 0.8, 0.6), 8, 2.5)
	_torch_light(Vector3(0, 1.0, -4.8), Color(1.0, 0.6, 0.3), 1.3, 7.0)
	# Furniture along the walls.
	for x: float in [-7.0, -5.8, 6.4]:
		var crate := PropFactory.create_crate(_rng.randf_range(0.6, 0.85))
		crate.position = Vector3(x, 0, -5.4 + _rng.randf_range(-0.2, 0.3))
		crate.rotation.y = _rng.randf() * TAU
		add_child(crate)
	for p: Vector3 in [Vector3(7.6, 0, -4.8), Vector3(-8.2, 0, -2.0), Vector3(8.0, 0, -1.5)]:
		var barrel := PropFactory.create_barrel()
		barrel.position = p
		add_child(barrel)
	var table := Node3D.new()
	PropFactory.add_box(table, Vector3(2.0, 0.1, 1.0), Color("7a5334"), Vector3(0, 0.85, 0))
	for c: Vector2 in [Vector2(-0.9, -0.4), Vector2(0.9, -0.4), Vector2(-0.9, 0.4), Vector2(0.9, 0.4)]:
		PropFactory.add_box(table, Vector3(0.1, 0.85, 0.1), Color("4a2f1f"), Vector3(c.x, 0.42, c.y))
	table.position = Vector3(-5.5, 0, -2.8)
	table.rotation_degrees.y = 12.0
	add_child(table)
	# Lanterns.
	for p: Vector3 in [Vector3(-4.0, 3.0, -2.0), Vector3(4.0, 3.0, -2.0)]:
		PropFactory.add_sphere(self, 0.16, Color("ffc46a"), p, Vector3(1, 1.3, 1), 8, 2.0)
		_torch_light(p, Color(1.0, 0.78, 0.5), 0.8, 7.0)
	_dust(Color(1.0, 0.9, 0.7, 0.5))


func _build_cave() -> void:
	_indoor_environment(Color("07090c"), Color("566478"), 0.65, Color("1b2533"), 0.025, Color("9fb4d8"), 0.3)
	PropFactory.add_box(self, Vector3(40, 0.1, 30), Color("4a4038"), Vector3(0, -0.05, -3))
	PropFactory.add_cylinder(self, 5.6, 5.6, 0.03, Color("3b332d"), Vector3(0, 0.015, 0), 40)
	PropFactory.add_cylinder(self, 5.0, 5.0, 0.04, Color("5a4f45"), Vector3(0, 0.02, 0), 40)
	# Rock walls behind and beside.
	for i in 40:
		var a := _rng.randf_range(-PI * 1.08, PI * 0.08)
		var r := _rng.randf_range(8.5, 13.0)
		var p := Vector3(cos(a) * r * 1.25, 0, sin(a) * r * 0.75 - 1.0)
		if p.z > 2.5:
			continue
		var rock := PropFactory.create_rock(_rng, _rng.randf_range(2.0, 3.4), false)
		rock.position = p
		rock.scale = Vector3(1, _rng.randf_range(1.6, 3.0), 1)
		add_child(rock)
	# Stalagmites and bones.
	for i in 10:
		var p := _ring_point(6.0, 11.0)
		var height := _rng.randf_range(0.9, 2.2)
		PropFactory.add_cylinder(self, 0.0, 0.34, height, Color("6b5f55"), p + Vector3(0, height * 0.5, 0), 7)
	for i in 12:
		var p := _ring_point(5.4, 9.0)
		PropFactory.add_cylinder(self, 0.035, 0.035, 0.45, Color("ddd5c2"), p + Vector3(0, 0.05, 0), 6,
			Vector3(90, _rng.randf() * 180.0, 0))
	# Glowing crystals and torches.
	for p: Vector3 in [Vector3(-6.5, 0, -4.5), Vector3(5.5, 0, -5.5), Vector3(-9.0, 0, 0.5)]:
		for k in 5:
			var h := _rng.randf_range(0.6, 1.5)
			PropFactory.add_prism(self, Vector3(0.25, h, 0.25), Color("6fd8ff"),
				p + Vector3(_rng.randf_range(-0.4, 0.4), h * 0.4, _rng.randf_range(-0.4, 0.4)),
				Vector3(_rng.randf_range(-25, 25), 0, _rng.randf_range(-25, 25)), 1.6)
		_torch_light(p + Vector3(0, 1.0, 0), Color(0.45, 0.8, 1.0), 1.6, 7.0)
	for p: Vector3 in [Vector3(-3.5, 0, -6.0), Vector3(3.0, 0, -6.5), Vector3(8.5, 0, -1.5)]:
		PropFactory.add_cylinder(self, 0.06, 0.08, 1.8, Color("4a2f1f"), p + Vector3(0, 0.9, 0), 6)
		PropFactory.add_sphere(self, 0.18, Color("ff9a3c"), p + Vector3(0, 1.9, 0), Vector3(1, 1.5, 1), 8, 2.5)
		_torch_light(p + Vector3(0, 2.0, 0), Color(1.0, 0.6, 0.3), 1.8, 8.0)
	_dust(Color(0.6, 0.85, 1.0, 0.5))


func _dust(color: Color) -> void:
	var motes := CPUParticles3D.new()
	motes.amount = 36
	motes.lifetime = 6.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(9, 2, 5)
	motes.position = Vector3(0, 2.0, -2)
	motes.direction = Vector3.UP
	motes.spread = 180.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.06, 0.06)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = color
	qm.material = mat
	motes.mesh = qm
	add_child(motes)
