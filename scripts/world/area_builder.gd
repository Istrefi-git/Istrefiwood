extends Node3D
## Builds the inside of a house or dungeon (area_data.gd) at runtime: floor,
## walls, props, lighting and a baked navigation mesh for tap-to-move.
##
## The isometric camera looks from the +X/+Z corner, so the walls on the far
## sides (-X and -Z) are tall and the near sides only have a low rim (their
## colliders are full height).

const PropFactory := preload("res://scripts/world/prop_factory.gd")
const AreaData := preload("res://scripts/data/area_data.gd")

var area: Resource
var _rng := RandomNumberGenerator.new()
var _nav_region: NavigationRegion3D
var _half := Vector2(7, 6)
## Spots kept free of props: [centre (x, z), radius].
var _reserved: Array = []


func build(area_data: Resource) -> void:
	_begin(area_data)
	match area.kind:
		AreaData.Kind.CAVE:
			_build_cave()
		AreaData.Kind.GROVE:
			_build_grove()
		_:
			_build_house()
	_finish()


## Shared start: navigation region and the spots kept free of props (exit,
## start, battle circles, items, villagers, chests and inner entrances).
func _begin(area_data: Resource) -> void:
	area = area_data
	_rng.seed = hash(str(area.id))
	_half = area.size * 0.5
	_nav_region = NavigationRegion3D.new()
	_nav_region.name = "NavRegion"
	add_child(_nav_region)
	_reserved.append([area.exit_position, 2.2])
	_reserved.append([area.start_position, 1.6])
	for e: Dictionary in area.encounters:
		_reserved.append([e["position"], 2.8])
	for pk: Dictionary in area.pickups:
		_reserved.append([pk["position"], 1.4])
	for n: Dictionary in area.npcs:
		_reserved.append([n["position"], 1.5])
	for c: Dictionary in area.chests:
		_reserved.append([c["position"], 1.4])
	for child: Resource in preload("res://scripts/data/area_registry.gd").children_of(str(area.id)):
		_reserved.append([child.entrance_position, 2.2])


## Shared end: signposts, invisible walls, mesh merging and the navmesh.
func _finish() -> void:
	for sg: Dictionary in area.signs:
		_place(PropFactory.create_signpost(str(sg["text"])), sg["position"], float(sg.get("rot", 0.0)), 0.7)
	_build_bounds()
	PropFactory.merge_static_meshes(_nav_region)
	_bake_navigation()


func get_player_spawn() -> Vector3:
	var p: Vector2 = area.start_position
	return Vector3(p.x, 0, p.y)


# -----------------------------------------------------------------------------
# Shared helpers
# -----------------------------------------------------------------------------

func _environment(bg: Color, ambient: Color, ambient_energy: float, fog: Color, fog_density: float,
		sun_color: Color, sun_energy: float) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.78
	env.tonemap_white = 1.3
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
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.14
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -36.0, 0.0)
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)


func _light(pos: Vector3, color: Color, energy: float, light_range: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 1.2
	add_child(light)
	return light


## Phase 10: Askelandet reuses the northern props, but their snow is ash:
## every mesh in snow colours is given an ash colour instead.
func _ash_over_snow(root: Node, ash: Color = Color("6e6660"), ash_shade: Color = Color("57504b")) -> void:
	var NP := preload("res://scripts/world/nordic_props.gd")
	var snow := [NP.SNOW.to_html(), NP.SNOW_SHADE.to_html(), NP.SNOW_SHADE.lightened(0.3).to_html()]
	var ice := NP.ICE.to_html()
	for child in root.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var mat := mi.material_override as StandardMaterial3D
			if mat != null:
				var html := mat.albedo_color.to_html()
				if html == snow[0]:
					mi.material_override = PropFactory.material(ash)
				elif html == snow[1] or html == snow[2]:
					mi.material_override = PropFactory.material(ash_shade)
				elif html == ice:
					mi.material_override = PropFactory.material(Color("3a2e2a"))
		_ash_over_snow(child, ash, ash_shade)


func _flicker(light: OmniLight3D, base: float) -> void:
	var tw := light.create_tween().set_loops()
	tw.tween_property(light, "light_energy", base * 1.15, 0.13 + _rng.randf() * 0.1)
	tw.tween_property(light, "light_energy", base * 0.85, 0.11 + _rng.randf() * 0.1)


func _fire(pos: Vector3, scale_factor: float = 1.0) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 18
	p.lifetime = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.08 * scale_factor
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, 1.5, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.7
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.85, 0.4))
	gradient.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	p.color_ramp = gradient
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16) * scale_factor
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	p.mesh = quad
	add_child(p)
	var light := _light(pos + Vector3(0, 0.3, 0), Color(1.0, 0.6, 0.25), 1.6 * scale_factor, 6.0 * scale_factor)
	_flicker(light, light.light_energy)


func _motes(color: Color, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(_half.x, 1.2, _half.y)
	p.position = Vector3(0, 1.5, 0)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.2
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = color
	quad.material = mat
	p.mesh = quad
	add_child(p)


func _is_free(p: Vector2, margin: float) -> bool:
	for r: Array in _reserved:
		if p.distance_to(r[0]) < float(r[1]) + margin:
			return false
	return true


## A random free spot inside the room, at least `edge` from the walls.
func _free_spot(edge: float, margin: float) -> Variant:
	for i in 40:
		var p := Vector2(_rng.randf_range(-_half.x + edge, _half.x - edge), _rng.randf_range(-_half.y + edge, _half.y - edge))
		if _is_free(p, margin):
			return p
	return null


func _place(node: Node3D, p: Vector2, rot_deg: float = 0.0, reserve: float = 0.0) -> Node3D:
	node.position = Vector3(p.x, 0, p.y)
	node.rotation_degrees.y = rot_deg
	_nav_region.add_child(node)
	if reserve > 0.0:
		_reserved.append([p, reserve])
	return node


func _ground_collider() -> void:
	PropFactory.add_box_collider(_nav_region, Vector3(area.size.x + 6, 1, area.size.y + 6), Vector3(0, -0.5, 0))


## Invisible walls on all four sides.
func _build_bounds() -> void:
	var h := _half
	PropFactory.add_box_collider(_nav_region, Vector3(h.x * 2 + 2, 4, 1), Vector3(0, 2, -h.y - 0.5))
	PropFactory.add_box_collider(_nav_region, Vector3(h.x * 2 + 2, 4, 1), Vector3(0, 2, h.y + 0.5))
	PropFactory.add_box_collider(_nav_region, Vector3(1, 4, h.y * 2 + 2), Vector3(-h.x - 0.5, 2, 0))
	PropFactory.add_box_collider(_nav_region, Vector3(1, 4, h.y * 2 + 2), Vector3(h.x + 0.5, 2, 0))


func _bake_navigation() -> void:
	var nav_mesh := NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_collision_mask = PropFactory.WORLD_LAYER
	nav_mesh.agent_radius = 0.5
	nav_mesh.agent_height = 1.75
	nav_mesh.agent_max_climb = 0.25
	nav_mesh.cell_size = 0.25
	nav_mesh.cell_height = 0.25
	nav_mesh.region_min_size = 2.0
	nav_mesh.filter_baking_aabb = AABB(Vector3(-_half.x, -1.0, -_half.y), Vector3(_half.x * 2.0, 4.0, _half.y * 2.0))
	_nav_region.navigation_mesh = nav_mesh
	_nav_region.bake_navigation_mesh(false)


# -----------------------------------------------------------------------------
# House
# -----------------------------------------------------------------------------

func _build_house() -> void:
	_environment(Color("0d0a08"), Color("6b5a4a"), 0.55, Color(), 0.0, Color("ffdcb0"), 0.35)
	_ground_collider()
	var h := _half
	# Plank floor: strips in slightly different browns.
	var planks := [Color("6e4a2e"), Color("7a5334"), Color("664328"), Color("71492b")]
	var strip := 0.9
	var x := -h.x
	var i := 0
	while x < h.x - 0.01:
		var w := minf(strip, h.x - x)
		PropFactory.add_box(_nav_region, Vector3(w - 0.04, 0.1, h.y * 2.0), planks[i % planks.size()], Vector3(x + w * 0.5, -0.03, 0))
		x += strip
		i += 1
	PropFactory.add_box(_nav_region, Vector3(h.x * 2 + 0.6, 0.08, h.y * 2 + 0.6), Color("3b2618"), Vector3(0, -0.06, 0))
	PropFactory.add_box(_nav_region, Vector3(h.x * 2 + 60, 0.05, h.y * 2 + 60), Color("140e0a"), Vector3(0, -0.12, 0))

	# Far walls: stone base, plaster, timber beams.
	var wall_h := 3.4
	for side in 2:
		var along_x := side == 0
		var length := h.x * 2.0 if along_x else h.y * 2.0
		var pos := Vector3(0, 0, -h.y - 0.2) if along_x else Vector3(-h.x - 0.2, 0, 0)
		var size := Vector3(length + 0.4, wall_h, 0.4) if along_x else Vector3(0.4, wall_h, length + 0.4)
		var base := Vector3(size.x, 0.7, size.z)
		PropFactory.add_box(_nav_region, size, Color("d8c7a4"), pos + Vector3(0, wall_h * 0.5, 0))
		PropFactory.add_box(_nav_region, base * Vector3(1.02, 1, 1.15), Color("7d756c"), pos + Vector3(0, 0.35, 0))
		PropFactory.add_box(_nav_region, Vector3(size.x, 0.22, size.z) * Vector3(1.01, 1, 1.2), Color("4a2f1f"), pos + Vector3(0, wall_h - 0.1, 0))
		var beams := int(length / 2.4)
		for b in beams + 1:
			var t := -length * 0.5 + b * length / beams
			var bp := pos + (Vector3(t, wall_h * 0.5, 0.05) if along_x else Vector3(0.05, wall_h * 0.5, t))
			PropFactory.add_box(_nav_region, Vector3(0.22, wall_h, 0.5) if along_x else Vector3(0.5, wall_h, 0.22), Color("4a2f1f"), bp)
		# Two dim moonlit windows per wall.
		for k in 2:
			var t2 := length * (-0.22 if k == 0 else 0.22)
			var wp := pos + (Vector3(t2, 1.9, 0.22) if along_x else Vector3(0.22, 1.9, t2))
			PropFactory.add_box(_nav_region, Vector3(1.0, 0.9, 0.06) if along_x else Vector3(0.06, 0.9, 1.0), Color("7fa8d8"), wp, Vector3.ZERO, 0.9)
			PropFactory.add_box(_nav_region, Vector3(1.15, 0.12, 0.12) if along_x else Vector3(0.12, 0.12, 1.15), Color("4a2f1f"), wp)
	# Corner post.
	PropFactory.add_box(_nav_region, Vector3(0.5, wall_h, 0.5), Color("3e2719"), Vector3(-h.x - 0.2, wall_h * 0.5, -h.y - 0.2))
	# Low rims on the near sides (the camera looks over them).
	PropFactory.add_box(_nav_region, Vector3(h.x * 2 + 0.4, 0.45, 0.35), Color("7d756c"), Vector3(0, 0.22, h.y + 0.2))
	PropFactory.add_box(_nav_region, Vector3(0.35, 0.45, h.y * 2 + 0.4), Color("7d756c"), Vector3(h.x + 0.2, 0.22, 0))

	# Fireplace in the far corner.
	var fp := Vector3(-h.x + 1.3, 0, -h.y + 0.6)
	PropFactory.add_box(_nav_region, Vector3(2.0, 2.4, 0.8), Color("8a8279"), fp + Vector3(0, 1.2, 0))
	PropFactory.add_box(_nav_region, Vector3(1.2, 0.9, 0.4), Color("1a1410"), fp + Vector3(0, 0.55, 0.25))
	PropFactory.add_box(_nav_region, Vector3(2.2, 0.2, 1.0), Color("6d665e"), fp + Vector3(0, 2.4, 0.05))
	PropFactory.add_box_collider(_nav_region, Vector3(2.0, 2, 1.2), fp + Vector3(0, 1, 0.2))
	_reserved.append([Vector2(fp.x, fp.z + 0.4), 1.6])
	_fire(fp + Vector3(0, 0.25, 0.3), 1.3)

	# Rug, table and stools, a bed, crates and barrels.
	PropFactory.add_box(_nav_region, Vector3(3.2, 0.03, 2.2), Color("8c3a2e"), Vector3(-0.5, 0.03, 0.2))
	PropFactory.add_box(_nav_region, Vector3(2.8, 0.035, 1.8), Color("b5833a"), Vector3(-0.5, 0.04, 0.2))
	_furniture_table(Vector2(h.x - 2.4, -h.y + 2.2))
	_furniture_bed(Vector2(-h.x + 1.1, h.y - 2.4))
	for k in 7:
		var spot: Variant = _free_spot(0.9, 0.8)
		if spot == null:
			continue
		var p: Vector2 = spot
		var node: Node3D
		match k % 3:
			0: node = PropFactory.create_crate(_rng.randf_range(0.55, 0.8))
			1: node = PropFactory.create_barrel()
			_: node = PropFactory.create_storage_pile(_rng)
		_place(node, p, _rng.randf() * 360.0, 0.8)
		if k % 3 != 2:
			PropFactory.add_cylinder_collider(node, 0.45, 1.0, Vector3(0, 0.5, 0))
	# Scattered junk: bones and broken planks.
	for k in 10:
		var spot2: Variant = _free_spot(0.5, 0.2)
		if spot2 != null:
			var p2: Vector2 = spot2
			if k % 2 == 0:
				PropFactory.add_box(_nav_region, Vector3(0.9, 0.05, 0.14), Color("5c3d26"), Vector3(p2.x, 0.04, p2.y), Vector3(0, _rng.randf() * 180.0, 0))
			else:
				PropFactory.add_cylinder(_nav_region, 0.04, 0.04, 0.4, Color("e8e0cc"), Vector3(p2.x, 0.05, p2.y), 6)
	# Hanging lanterns.
	for lp: Vector3 in [Vector3(-2.5, 2.4, -1.5), Vector3(2.5, 2.4, 1.5), Vector3(-3.0, 2.4, 3.6)]:
		PropFactory.add_sphere(_nav_region, 0.14, Color("ffc46a"), lp, Vector3(1, 1.3, 1), 8)
		var l := _light(lp, Color(1.0, 0.75, 0.45), 1.3, 7.0)
		_flicker(l, 1.3)
	_motes(Color(1.0, 0.9, 0.7, 0.5), 30)


func _furniture_table(p: Vector2) -> void:
	var t := Node3D.new()
	PropFactory.add_box(t, Vector3(1.8, 0.1, 1.0), Color("7a5334"), Vector3(0, 0.8, 0))
	for c in [Vector2(-0.8, -0.4), Vector2(0.8, -0.4), Vector2(-0.8, 0.4), Vector2(0.8, 0.4)]:
		PropFactory.add_box(t, Vector3(0.1, 0.8, 0.1), Color("4a2f1f"), Vector3(c.x, 0.4, c.y))
	PropFactory.add_cylinder(t, 0.08, 0.1, 0.25, Color("c9a26a"), Vector3(0.4, 0.98, 0.1), 8)
	PropFactory.add_cylinder(t, 0.18, 0.18, 0.04, Color("b8b0a0"), Vector3(-0.3, 0.87, -0.1), 10)
	# A knocked-over stool.
	PropFactory.add_cylinder(t, 0.25, 0.25, 0.08, Color("6e4a2e"), Vector3(1.4, 0.25, 0.6), 10)
	PropFactory.add_box_collider(t, Vector3(1.9, 1.0, 1.1), Vector3(0, 0.5, 0))
	_place(t, p, 10.0, 1.4)


func _furniture_bed(p: Vector2) -> void:
	var b := Node3D.new()
	PropFactory.add_box(b, Vector3(1.4, 0.45, 2.4), Color("5c3d26"), Vector3(0, 0.22, 0))
	PropFactory.add_box(b, Vector3(1.25, 0.18, 2.1), Color("c9b48c"), Vector3(0, 0.52, 0.05))
	PropFactory.add_box(b, Vector3(1.0, 0.16, 0.45), Color("e6dcc2"), Vector3(0, 0.66, -0.8))
	PropFactory.add_box(b, Vector3(1.3, 0.1, 1.2), Color("7a3b55"), Vector3(0, 0.63, 0.45), Vector3(0, 0, 6))
	PropFactory.add_box_collider(b, Vector3(1.5, 1.0, 2.5), Vector3(0, 0.5, 0))
	_place(b, p, 0.0, 1.5)


# -----------------------------------------------------------------------------
# Cave
# -----------------------------------------------------------------------------

func _build_cave() -> void:
	_environment(Color("07090c"), Color("7d8ca3"), 1.15, Color("1b2533"), 0.012, Color("b4c6e6"), 0.55)
	_ground_collider()
	var h := _half
	PropFactory.add_box(_nav_region, Vector3(area.size.x + 60, 0.1, area.size.y + 60), Color("5e5248"), Vector3(0, -0.05, 0))
	# Darker and lighter patches on the floor.
	for k in 26:
		var p := Vector2(_rng.randf_range(-h.x, h.x), _rng.randf_range(-h.y, h.y))
		var r := _rng.randf_range(0.8, 2.2)
		var shade := Color("4d433b") if k % 2 == 0 else Color("6e6155")
		PropFactory.add_cylinder(_nav_region, r, r, 0.02, shade, Vector3(p.x, 0.01 + k * 0.0005, p.y), 9)

	# Rock walls: big boulders around the edge, tall on the far sides.
	var perimeter := []
	var step := 1.6
	var t := -h.x
	while t <= h.x:
		perimeter.append([Vector2(t, -h.y - 0.6), true])
		perimeter.append([Vector2(t, h.y + 0.6), false])
		t += step
	t = -h.y
	while t <= h.y:
		perimeter.append([Vector2(-h.x - 0.6, t), true])
		perimeter.append([Vector2(h.x + 0.6, t), false])
		t += step
	for entry: Array in perimeter:
		var p: Vector2 = entry[0]
		var far: bool = entry[1]
		var rock := PropFactory.create_rock(_rng, _rng.randf_range(2.2, 3.2) if far else _rng.randf_range(0.8, 1.3), false)
		if far:
			rock.scale = Vector3(1.0, _rng.randf_range(2.2, 3.4), 1.0)
		_place(rock, p + Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3)), _rng.randf() * 360.0)

	# Stalagmites with colliders.
	for k in 9:
		var spot: Variant = _free_spot(1.5, 1.0)
		if spot == null:
			continue
		var p2: Vector2 = spot
		var s := Node3D.new()
		var height := _rng.randf_range(0.9, 2.0)
		PropFactory.add_cylinder(s, 0.0, 0.32, height, Color("6b5f55"), Vector3(0, height * 0.5, 0), 7)
		PropFactory.add_cylinder(s, 0.0, 0.2, height * 0.6, Color("7a6e62"), Vector3(0.3, height * 0.3, 0.15), 6)
		PropFactory.add_cylinder_collider(s, 0.4, 1.5, Vector3(0, 0.75, 0))
		_place(s, p2, 0.0, 0.9)

	# Glowing crystal clusters (with light) along the far walls.
	var crystal_spots := [Vector2(-h.x + 1.2, -h.y + 2.5), Vector2(-2.0, -h.y + 1.0), Vector2(h.x - 3.0, -h.y + 1.2), Vector2(-h.x + 1.0, 3.0)]
	for cp: Vector2 in crystal_spots:
		var c := Node3D.new()
		for k in 5:
			var ch := _rng.randf_range(0.5, 1.3)
			var tilt := Vector3(_rng.randf_range(-25, 25), 0, _rng.randf_range(-25, 25))
			PropFactory.add_prism(c, Vector3(0.22, ch, 0.22), Color("6fd8ff"), Vector3(_rng.randf_range(-0.35, 0.35), ch * 0.4, _rng.randf_range(-0.35, 0.35)), tilt, 1.6)
		_place(c, cp)
		_light(Vector3(cp.x, 1.0, cp.y), Color(0.45, 0.8, 1.0), 1.4, 6.5)
	# Torches on poles.
	for k in 4:
		var torch_spot: Variant = _free_spot(2.0, 0.6)
		if torch_spot == null:
			continue
		var tp: Vector2 = torch_spot
		_reserved.append([tp, 0.6])
		PropFactory.add_cylinder(_nav_region, 0.06, 0.08, 1.6, Color("4a2f1f"), Vector3(tp.x, 0.8, tp.y), 6)
		PropFactory.add_cylinder_collider(_nav_region, 0.25, 1.6, Vector3(tp.x, 0.8, tp.y))
		_fire(Vector3(tp.x, 1.65, tp.y), 0.9)
	# Bones.
	for k in 14:
		var spot3: Variant = _free_spot(0.8, 0.2)
		if spot3 != null:
			var p3: Vector2 = spot3
			PropFactory.add_cylinder(_nav_region, 0.035, 0.035, _rng.randf_range(0.3, 0.55), Color("ddd5c2"),
				Vector3(p3.x, 0.04, p3.y), 6).rotation_degrees = Vector3(90, _rng.randf() * 180.0, 0)
	_motes(Color(0.6, 0.85, 1.0, 0.5), 40)


# -----------------------------------------------------------------------------
# Grove (deep forest)
# -----------------------------------------------------------------------------

func _build_grove() -> void:
	_environment(Color("0a140f"), Color("6b8f72"), 0.9, Color("27402f"), 0.01, Color("d8e6ff"), 0.6)
	_ground_collider()
	var h := _half
	PropFactory.add_box(_nav_region, Vector3(area.size.x + 60, 0.1, area.size.y + 60), Color("2f5a2c"), Vector3(0, -0.05, 0))
	for k in 30:
		var p := Vector2(_rng.randf_range(-h.x, h.x), _rng.randf_range(-h.y, h.y))
		var r := _rng.randf_range(0.8, 2.4)
		var shade := Color("3a6b33") if k % 3 else Color("4a3a28")
		PropFactory.add_cylinder(_nav_region, r, r, 0.02, shade, Vector3(p.x, 0.01 + k * 0.0005, p.y), 9)

	# Giant old trees on the far sides, bushes on the near sides.
	var t := -h.x
	while t <= h.x + 0.1:
		_big_tree(Vector2(t, -h.y - 1.0 + _rng.randf_range(-0.6, 0.6)))
		_place(PropFactory.create_bush(_rng), Vector2(t + 0.8, h.y + 0.5))
		t += 2.6
	t = -h.y
	while t <= h.y + 0.1:
		_big_tree(Vector2(-h.x - 1.0 + _rng.randf_range(-0.6, 0.6), t))
		_place(PropFactory.create_bush(_rng), Vector2(h.x + 0.5, t + 0.8))
		t += 2.6
	# Low bushes and mossy rocks inside (no tall trees: they would hide the
	# player and the monsters from the camera).
	for k in 10:
		var spot: Variant = _free_spot(1.5, 1.0)
		if spot != null:
			var node := PropFactory.create_bush(_rng, true) if k % 2 else PropFactory.create_rock(_rng, _rng.randf_range(0.7, 1.1))
			_place(node, spot, _rng.randf() * 360.0, 1.0)

	# Standing stones around the way down to the guardian's chamber (since
	# phase 8 the guardian waits below, in its own room).
	for child: Resource in preload("res://scripts/data/area_registry.gd").children_of(str(area.id)):
		var c: Vector2 = child.entrance_position
		for k in 7:
			var a := TAU * k / 7.0 + 0.3
			var sp := c + Vector2(cos(a), sin(a)) * 3.3
			var stone := Node3D.new()
			var sh := _rng.randf_range(1.2, 2.0)
			PropFactory.add_box(stone, Vector3(0.55, sh, 0.4), Color("8f9a8c"), Vector3(0, sh * 0.5, 0), Vector3(_rng.randf_range(-6, 6), 0, _rng.randf_range(-6, 6)))
			PropFactory.add_box(stone, Vector3(0.58, 0.18, 0.43), Color("4f7a3e"), Vector3(0, sh * 0.85, 0))
			PropFactory.add_box(stone, Vector3(0.1, 0.5, 0.02), Color("7dffb0"), Vector3(0, sh * 0.5, 0.21), Vector3.ZERO, 1.4)
			PropFactory.add_box_collider(stone, Vector3(0.6, 2, 0.5), Vector3(0, 1, 0))
			_place(stone, sp, rad_to_deg(-a) + 90.0)
		# A dark hollow between the roots where the stairs go down.
		PropFactory.add_cylinder(_nav_region, 1.5, 1.7, 0.04, Color("1a140e"), Vector3(c.x, 0.02, c.y), 14)
		_light(Vector3(c.x, 2.0, c.y), Color(0.5, 1.0, 0.6), 1.6, 8.0)

	# Glowing mushrooms.
	for k in 8:
		var spot2: Variant = _free_spot(1.0, 0.4)
		if spot2 == null:
			continue
		var p2: Vector2 = spot2
		for m in 3:
			var o := Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3))
			var mh := _rng.randf_range(0.15, 0.35)
			PropFactory.add_cylinder(_nav_region, 0.03, 0.04, mh, Color("e8e0cc"), Vector3(p2.x, mh * 0.5, p2.y) + o, 6)
			PropFactory.add_sphere(_nav_region, 0.11, Color("9a7dff") if k % 2 else Color("6fffd0"),
				Vector3(p2.x, mh, p2.y) + o, Vector3(1, 0.55, 1), 8, 1.5)
		if k % 3 == 0:
			_light(Vector3(p2.x, 0.6, p2.y), Color(0.6, 0.7, 1.0), 0.8, 4.0)
	_motes(Color(0.75, 1.0, 0.55, 0.8), 50)


func _big_tree(p: Vector2) -> void:
	var tree := PropFactory.create_round_tree(_rng) if _rng.randf() < 0.4 else PropFactory.create_pine_tree(_rng)
	tree.scale = Vector3.ONE * _rng.randf_range(1.7, 2.3)
	_place(tree, p, _rng.randf() * 360.0)
