extends RefCounted
## Builds stylized low-poly village props from primitive meshes.
##
## Every prop is returned as a Node3D whose origin sits on the ground at the
## centre of its footprint. Props add their own StaticBody3D colliders on the
## WORLD physics layer, so they block the player and carve the navigation mesh.
##
## Plain (non-emissive, opaque) parts are later merged into one vertex-coloured
## mesh by `merge_static_meshes`, which keeps draw calls low on mobile devices.

const WORLD_LAYER := 1
const DYNAMIC_GROUP := &"dynamic"

const WOOD_DARK := Color("4a2f1f")
const WOOD := Color("7a5134")
const WOOD_LIGHT := Color("a8774b")
const STONE := Color("9a968f")
const STONE_DARK := Color("6f6b66")

static var _material_cache: Dictionary = {}


# -----------------------------------------------------------------------------
# Low-level helpers
# -----------------------------------------------------------------------------

static func material(color: Color, emission: float = 0.0, roughness: float = 0.85) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [color.to_html(), emission, roughness]
	if _material_cache.has(key):
		return _material_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	_material_cache[key] = mat
	return mat


static func add_mesh(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, scale: Vector3 = Vector3.ONE, emission: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material(color, emission)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scale
	parent.add_child(mi)
	return mi


static func add_box(parent: Node3D, size: Vector3, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, emission: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add_mesh(parent, mesh, color, pos, rot_deg, Vector3.ONE, emission)


static func add_cylinder(parent: Node3D, top_radius: float, bottom_radius: float, height: float,
		color: Color, pos: Vector3, segments: int = 10, rot_deg: Vector3 = Vector3.ZERO,
		emission: float = 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	return add_mesh(parent, mesh, color, pos, rot_deg, Vector3.ONE, emission)


static func add_sphere(parent: Node3D, radius: float, color: Color, pos: Vector3,
		scale: Vector3 = Vector3.ONE, segments: int = 10, emission: float = 0.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = maxi(3, segments / 2)
	return add_mesh(parent, mesh, color, pos, Vector3.ZERO, scale, emission)


static func add_prism(parent: Node3D, size: Vector3, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, emission: float = 0.0) -> MeshInstance3D:
	var mesh := PrismMesh.new()
	mesh.size = size
	return add_mesh(parent, mesh, color, pos, rot_deg, Vector3.ONE, emission)


static func add_box_collider(parent: Node3D, size: Vector3, center: Vector3, rot_y_deg: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	body.position = center
	body.rotation_degrees.y = rot_y_deg
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	return body


static func add_cylinder_collider(parent: Node3D, radius: float, height: float, center: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	body.position = center
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	shape.shape = cyl
	body.add_child(shape)
	parent.add_child(body)
	return body


static func _pick(rng: RandomNumberGenerator, colors: Array) -> Color:
	return colors[rng.randi() % colors.size()]


# -----------------------------------------------------------------------------
# Phase 11: low-poly nature shapes (faceted by world_static.gdshader)
# -----------------------------------------------------------------------------

static var _shape_cache: Dictionary = {}


static func _hash3(v: Vector3, variant: int) -> float:
	var d := v.x * 12.9898 + v.y * 78.233 + v.z * 37.719 + float(variant) * 17.17
	return fposmod(sin(d) * 43758.5453, 1.0)


## A unit-diameter sphere with its vertices pushed in and out, for crowns,
## bushes and boulders. Shared vertices move together, so the surface stays
## closed. Cached per (segments, variant, jitter).
static func lumpy_sphere(segments: int, variant: int, jitter: float = 0.16) -> ArrayMesh:
	var key := "lumpy|%d|%d|%.2f" % [segments, variant % 6, jitter]
	if _shape_cache.has(key):
		return _shape_cache[key]
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = segments
	sm.rings = maxi(3, segments / 2)
	var arrays := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var v := verts[i]
		var k := Vector3(snappedf(v.x, 0.002), snappedf(v.y, 0.002), snappedf(v.z, 0.002))
		verts[i] = v * (1.0 + (_hash3(k, variant % 6) - 0.5) * 2.0 * jitter)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_shape_cache[key] = mesh
	return mesh


## A drooping pine tier: a cone whose rim alternates long and short points
## (a jagged, needly edge), with a shallow underside. Unit radius and height.
static func jagged_cone(points: int, variant: int) -> ArrayMesh:
	var key := "cone|%d|%d" % [points, variant % 4]
	if _shape_cache.has(key):
		return _shape_cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var apex := Vector3(0, 0.5, 0)
	var under := Vector3(0, -0.3, 0)
	var ring: Array[Vector3] = []
	for i in points * 2:
		var a := TAU * i / (points * 2) + float(variant % 4) * 0.4
		var tip := i % 2 == 0
		var r := 1.0 if tip else 0.7
		r *= 1.0 + (_hash3(Vector3(i, variant, 1), variant) - 0.5) * 0.16
		ring.append(Vector3(cos(a) * r, -0.5 if tip else -0.36, sin(a) * r))
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		_face(st, apex, a, b, Vector3.UP)
		_face(st, under, b, a, Vector3.DOWN)
	st.generate_normals()
	var mesh := st.commit()
	_shape_cache[key] = mesh
	return mesh


## Adds a triangle wound so its front faces `outward` (Godot: clockwise).
static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var n := (b - a).cross(c - a)
	var centre := (a + b + c) / 3.0
	var out := outward if outward.y != 0.0 else centre
	if n.dot(out + centre * 0.001) > 0.0:
		var t := b
		b = c
		c = t
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func add_lumpy(parent: Node3D, rng: RandomNumberGenerator, radius: float, color: Color, pos: Vector3,
		squash: Vector3 = Vector3.ONE, segments: int = 7, jitter: float = 0.16) -> MeshInstance3D:
	return add_mesh(parent, lumpy_sphere(segments, rng.randi() % 6, jitter), color, pos,
		Vector3(0, rng.randf() * 360.0, 0), squash * radius * 2.0)


# -----------------------------------------------------------------------------
# Houses
# -----------------------------------------------------------------------------

## Village house (phase 9: built by house_builder.gd, see the options there).
## The door faces local +Z.
static func create_house(width: float, depth: float, wall_height: float, wall_color: Color,
		roof_color: Color, options: Dictionary = {}) -> Node3D:
	return load("res://scripts/world/house_builder.gd").create(width, depth, wall_height, wall_color, roof_color, options)


static func create_chimney_smoke(pos: Vector3) -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.add_to_group(DYNAMIC_GROUP)
	smoke.position = pos
	smoke.amount = 8
	smoke.lifetime = 4.0
	smoke.preprocess = 4.0
	smoke.direction = Vector3(0.2, 1, 0.1)
	smoke.spread = 12.0
	smoke.gravity = Vector3(0.15, 0.25, 0.05)
	smoke.initial_velocity_min = 0.3
	smoke.initial_velocity_max = 0.6
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 1.6))
	smoke.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.55))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	smoke.color_ramp = ramp
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.44
	mesh.radial_segments = 8
	mesh.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("dcdcdc")
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	smoke.mesh = mesh
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return smoke


# -----------------------------------------------------------------------------
# Vegetation
# -----------------------------------------------------------------------------

## Phase 9: four kinds of leafy tree (oak, birch, fruit tree, poplar) with
## shaded crowns (darker underneath, sunlit on top), root flares and a few
## branches. Crowns sway in the wind once merged. `simple` = fewer parts
## (for the forest far from the paths).
static func create_round_tree(rng: RandomNumberGenerator, simple: bool = false) -> Node3D:
	var roll := rng.randf()
	if roll < 0.18:
		return _birch(rng, simple)
	if roll < 0.3:
		return _poplar(rng)
	return _oak(rng, simple, roll < 0.42)


static func _leaf_color(rng: RandomNumberGenerator) -> Color:
	return _pick(rng, [Color("4f9a3a"), Color("5fae45"), Color("3f8a35"), Color("6dbb4e"), Color("468f3a"), Color("7aa83f")])


static func _oak(rng: RandomNumberGenerator, simple: bool, fruit: bool) -> Node3D:
	var tree := Node3D.new()
	tree.name = "Tree"
	var s := rng.randf_range(0.9, 1.35)
	var trunk_h := 1.7 * s
	var bark := _pick(rng, [Color("6e4b2f"), Color("5e3f28"), Color("7a5537")])
	add_cylinder(tree, 0.16 * s, 0.3 * s, trunk_h, bark, Vector3(0, trunk_h * 0.5, 0), 7)
	if not simple:
		for i in 3:
			var a := rng.randf() * TAU
			add_cylinder(tree, 0.02, 0.13 * s, 0.6 * s, bark.darkened(0.1), Vector3(cos(a) * 0.22 * s, 0.12 * s, sin(a) * 0.22 * s), 5, Vector3(cos(a) * 55.0, 0, -sin(a) * 55.0))
		for i in 2:
			var a := rng.randf() * TAU
			add_cylinder(tree, 0.04 * s, 0.08 * s, 1.0 * s, bark, Vector3(cos(a) * 0.32 * s, trunk_h * 0.92, sin(a) * 0.32 * s), 5, Vector3(sin(a) * 40.0, 0, -cos(a) * 40.0))
	var base := _leaf_color(rng)
	var blobs := 4 if simple else rng.randi_range(6, 8)
	var crown_y := trunk_h + 0.55 * s
	# Lower, darker layer, then a sunlit top.
	for i in blobs:
		var a := float(i) / blobs * TAU + rng.randf_range(-0.3, 0.3)
		var ring := 0.0 if i == 0 else rng.randf_range(0.55, 0.85) * s
		var y := crown_y + (0.75 * s if i == 0 else rng.randf_range(-0.15, 0.35) * s)
		var r := rng.randf_range(0.62, 0.85) * s
		var col := base.darkened(0.12) if y < crown_y + 0.2 * s else base.lightened(0.04)
		add_lumpy(tree, rng, r, col, Vector3(cos(a) * ring, y, sin(a) * ring), Vector3(1.0, 0.82, 1.0))
	add_lumpy(tree, rng, 0.7 * s, base.lightened(0.12), Vector3(rng.randf_range(-0.2, 0.2) * s, crown_y + 1.05 * s, rng.randf_range(-0.2, 0.2) * s), Vector3(1.0, 0.8, 1.0))
	if fruit:
		var fc := _pick(rng, [Color("e63946"), Color("ffb4c8"), Color("ffd166"), Color("f8f4ff")])
		for i in 8:
			var a := rng.randf() * TAU
			add_sphere(tree, 0.09 * s, fc, Vector3(cos(a) * 1.05 * s, crown_y + rng.randf_range(-0.1, 1.0) * s, sin(a) * 1.05 * s), Vector3.ONE, 5)
	add_cylinder_collider(tree, 0.4 * s, 2.2, Vector3(0, 1.1, 0))
	return mark_sway(tree, crown_y + 1.4 * s)


static func _birch(rng: RandomNumberGenerator, simple: bool) -> Node3D:
	var tree := Node3D.new()
	tree.name = "Birch"
	var s := rng.randf_range(0.9, 1.25)
	var trunk_h := 2.9 * s
	add_cylinder(tree, 0.09 * s, 0.17 * s, trunk_h, Color("ece8df"), Vector3(0, trunk_h * 0.5, 0), 7)
	if not simple:
		for i in 6:
			var y := rng.randf_range(0.3, trunk_h - 0.3)
			add_box(tree, Vector3(0.22 * s, 0.05, 0.22 * s), Color("2f2c2a"), Vector3(0, y, 0), Vector3(rng.randf_range(-10, 10), rng.randf() * 90.0, 0))
	var base := _pick(rng, [Color("8cc152"), Color("a3c94f"), Color("7db544"), Color("c9c34a")])
	for i in (3 if simple else 6):
		var a := rng.randf() * TAU
		var y := trunk_h * 0.65 + rng.randf_range(0.0, 1.3) * s
		add_lumpy(tree, rng, rng.randf_range(0.42, 0.6) * s, base.lightened(rng.randf_range(-0.08, 0.1)),
			Vector3(cos(a) * 0.45 * s, y, sin(a) * 0.45 * s), Vector3(1, 1.15, 1), 6)
	add_cylinder_collider(tree, 0.3 * s, 2.2, Vector3(0, 1.1, 0))
	return mark_sway(tree, trunk_h + 1.3 * s)


static func _poplar(rng: RandomNumberGenerator) -> Node3D:
	var tree := Node3D.new()
	tree.name = "Poplar"
	var s := rng.randf_range(0.9, 1.25)
	add_cylinder(tree, 0.12 * s, 0.22 * s, 1.2 * s, Color("6a4a30"), Vector3(0, 0.6 * s, 0), 6)
	var base := _leaf_color(rng).darkened(0.05)
	for i in 4:
		add_lumpy(tree, rng, (0.75 - i * 0.12) * s, base.lightened(i * 0.05), Vector3(0, 1.6 * s + i * 0.9 * s, 0), Vector3(1, 1.7, 1))
	add_cylinder_collider(tree, 0.35 * s, 2.2, Vector3(0, 1.1, 0))
	return mark_sway(tree, 5.0 * s)


## Pine: drooping tiers of needles, each darker underneath, with a pointed top.
static func create_pine_tree(rng: RandomNumberGenerator) -> Node3D:
	var tree := Node3D.new()
	tree.name = "Pine"
	var s := rng.randf_range(0.9, 1.45)
	var trunk_h := 1.0 * s
	add_cylinder(tree, 0.12 * s, 0.24 * s, trunk_h + 1.5 * s, Color("5c3d26"), Vector3(0, (trunk_h + 1.5 * s) * 0.5, 0), 6)
	var color := _pick(rng, [Color("2f7a4a"), Color("3a8a52"), Color("2b6e45"), Color("356f3f")])
	var tiers := 5
	for i in tiers:
		var r := (1.45 - i * 0.25) * s
		var h := (1.0 - i * 0.05) * s
		var y := trunk_h * 0.75 + i * 0.68 * s + h * 0.5
		var tier := jagged_cone(7 if i < 3 else 6, rng.randi())
		add_mesh(tree, tier, color.lightened(i * 0.035), Vector3(0, y, 0), Vector3(0, rng.randf() * 360.0, 0), Vector3(r, h, r))
	add_cylinder(tree, 0.0, 0.22 * s, 0.6 * s, color.lightened(0.18), Vector3(0, trunk_h * 0.75 + tiers * 0.68 * s + 0.35 * s, 0), 6)
	add_cylinder_collider(tree, 0.4 * s, 2.2, Vector3(0, 1.1, 0))
	return mark_sway(tree, trunk_h + tiers * 0.7 * s + 0.6)


static func create_bush(rng: RandomNumberGenerator, with_collision: bool = false) -> Node3D:
	var bush := Node3D.new()
	bush.name = "Bush"
	var color := _pick(rng, [Color("4c9a3d"), Color("5aa846"), Color("3e8a3a"), Color("6aa83f")])
	var s := rng.randf_range(0.7, 1.2)
	var n := rng.randi_range(3, 5)
	for i in n:
		var a := float(i) / n * TAU
		var ring := 0.0 if i == 0 else 0.38 * s
		var y := (0.42 if i == 0 else 0.3) * s
		add_lumpy(bush, rng, rng.randf_range(0.36, 0.5) * s, color.lightened(0.1) if i == 0 else color.darkened(rng.randf_range(0.0, 0.12)),
			Vector3(cos(a) * ring, y, sin(a) * ring), Vector3(1, 0.85, 1), 6, 0.2)
	if rng.randf() < 0.45:
		var berry := _pick(rng, [Color("ff5d73"), Color("ffffff"), Color("ffd166"), Color("b388ff")])
		for i in 7:
			var a := rng.randf() * TAU
			add_sphere(bush, 0.065, berry, Vector3(cos(a) * 0.48 * s, rng.randf_range(0.3, 0.75) * s, sin(a) * 0.48 * s), Vector3.ONE, 5)
	if with_collision:
		add_cylinder_collider(bush, 0.6 * s, 1.0, Vector3(0, 0.5, 0))
	return mark_sway(bush, 2.4 * s)


static func create_rock(rng: RandomNumberGenerator, size: float = 1.0, with_collision: bool = true) -> Node3D:
	var rock := Node3D.new()
	rock.name = "Rock"
	var color := _pick(rng, [Color("8f8c87"), Color("a19d96"), Color("7d7a76"), Color("8a8478")])
	var mesh := lumpy_sphere(6, rng.randi() % 6, 0.24)
	var sc := Vector3(rng.randf_range(0.9, 1.4), rng.randf_range(0.55, 0.85), rng.randf_range(0.8, 1.2)) * size
	add_mesh(rock, mesh, color, Vector3(0, sc.y * 0.3, 0), Vector3(0, rng.randf() * 360.0, rng.randf_range(-8, 8)), sc)
	# A cap of moss on some of the stones.
	if rng.randf() < 0.4:
		add_mesh(rock, lumpy_sphere(6, rng.randi() % 6, 0.2), Color("5d7a3a").lerp(color, 0.2),
			Vector3(0, sc.y * 0.52, 0), Vector3(0, rng.randf() * 360.0, 0), Vector3(sc.x * 0.75, sc.y * 0.3, sc.z * 0.75))
	if rng.randf() < 0.5:
		add_mesh(rock, lumpy_sphere(5, rng.randi() % 6, 0.25), color.darkened(0.1), Vector3(sc.x * 0.45, sc.y * 0.15, sc.z * 0.2),
			Vector3(0, rng.randf() * 360.0, 0), sc * 0.5)
	if with_collision and size > 0.6:
		add_cylinder_collider(rock, 0.5 * maxf(sc.x, sc.z), 1.0, Vector3(0, 0.5, 0))
	return rock


# -----------------------------------------------------------------------------
# Village decorations
# -----------------------------------------------------------------------------

## A fence from `a` to `b` (ground positions in the parent's space).
static func create_fence(a: Vector3, b: Vector3) -> Node3D:
	var fence := Node3D.new()
	fence.name = "Fence"
	var delta := b - a
	var length := Vector2(delta.x, delta.z).length()
	fence.position = (a + b) * 0.5
	fence.rotation.y = atan2(-delta.z, delta.x)
	var posts := maxi(2, int(ceil(length / 1.5)) + 1)
	for i in posts:
		var x := -length * 0.5 + length * float(i) / float(posts - 1)
		add_box(fence, Vector3(0.16, 1.0, 0.16), WOOD, Vector3(x, 0.5, 0))
		add_box(fence, Vector3(0.2, 0.08, 0.2), WOOD_DARK, Vector3(x, 1.02, 0))
	for y: float in [0.4, 0.75]:
		add_box(fence, Vector3(length, 0.1, 0.07), WOOD_LIGHT, Vector3(0, y, 0.06))
	add_box_collider(fence, Vector3(length + 0.2, 1.2, 0.35), Vector3(0, 0.6, 0))
	return fence


static func create_lamp_post() -> Node3D:
	var lamp := Node3D.new()
	lamp.name = "LampPost"
	add_box(lamp, Vector3(0.45, 0.3, 0.45), STONE, Vector3(0, 0.15, 0))
	add_cylinder(lamp, 0.06, 0.08, 2.5, Color("2d2a33"), Vector3(0, 1.5, 0), 8)
	add_box(lamp, Vector3(0.5, 0.06, 0.06), Color("2d2a33"), Vector3(0.22, 2.65, 0))
	add_box(lamp, Vector3(0.3, 0.08, 0.3), Color("2d2a33"), Vector3(0.42, 2.58, 0))
	add_box(lamp, Vector3(0.24, 0.05, 0.24), Color("2d2a33"), Vector3(0.42, 2.2, 0))
	var glow := add_sphere(lamp, 0.13, Color("ffd47a"), Vector3(0.42, 2.38, 0), Vector3(1, 1.3, 1), 8, 1.4)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_cylinder_collider(lamp, 0.25, 2.0, Vector3(0, 1.0, 0))
	return lamp


static func create_well() -> Node3D:
	var well := Node3D.new()
	well.name = "Well"
	add_cylinder(well, 1.0, 1.05, 0.85, STONE, Vector3(0, 0.425, 0), 14)
	add_cylinder(well, 1.12, 1.12, 0.14, STONE_DARK.lightened(0.15), Vector3(0, 0.88, 0), 14)
	add_cylinder(well, 0.78, 0.78, 0.04, Color("3c7fa8"), Vector3(0, 0.96, 0), 14)
	for sx: float in [-1.0, 1.0]:
		add_box(well, Vector3(0.16, 2.2, 0.16), WOOD, Vector3(sx * 0.95, 1.1, 0))
	add_cylinder(well, 0.07, 0.07, 2.1, WOOD_DARK, Vector3(0, 1.85, 0), 8, Vector3(0, 0, 90))
	add_cylinder(well, 0.02, 0.02, 0.7, Color("d9c79e"), Vector3(0, 1.45, 0), 4)
	add_cylinder(well, 0.17, 0.14, 0.28, WOOD_LIGHT, Vector3(0, 1.05, 0), 8)
	add_prism(well, Vector3(1.7, 0.75, 2.6), Color("b5462f"), Vector3(0, 2.55, 0), Vector3(0, 90, 0))
	add_cylinder_collider(well, 1.15, 2.0, Vector3(0, 1.0, 0))
	return well


static func create_barrel() -> Node3D:
	var barrel := Node3D.new()
	barrel.name = "Barrel"
	add_cylinder(barrel, 0.32, 0.3, 0.85, WOOD_LIGHT, Vector3(0, 0.425, 0), 10)
	for y: float in [0.15, 0.7]:
		add_cylinder(barrel, 0.335, 0.335, 0.06, Color("3e3b40"), Vector3(0, y, 0), 10)
	add_cylinder(barrel, 0.28, 0.28, 0.02, WOOD, Vector3(0, 0.86, 0), 10)
	return barrel


static func create_crate(size: float = 0.7) -> Node3D:
	var crate := Node3D.new()
	crate.name = "Crate"
	add_box(crate, Vector3.ONE * size, Color("b98a55"), Vector3(0, size * 0.5, 0))
	for sz: float in [-1.0, 1.0]:
		add_box(crate, Vector3(size * 1.02, 0.08, 0.04), WOOD, Vector3(0, size * 0.5, sz * size * 0.5))
		add_box(crate, Vector3(0.08, size * 1.02, 0.04), WOOD, Vector3(0, size * 0.5, sz * size * 0.5))
	return crate


## A cluster of barrels and crates with one shared collider.
static func create_storage_pile(rng: RandomNumberGenerator) -> Node3D:
	var pile := Node3D.new()
	pile.name = "StoragePile"
	var b := create_barrel()
	b.position = Vector3(-0.45, 0, 0)
	pile.add_child(b)
	var c := create_crate()
	c.position = Vector3(0.45, 0, 0.1)
	c.rotation.y = rng.randf_range(-0.3, 0.3)
	pile.add_child(c)
	if rng.randf() < 0.6:
		var c2 := create_crate(0.5)
		c2.position = Vector3(0.45, 0.7, 0.1)
		c2.rotation.y = rng.randf_range(-0.6, 0.6)
		pile.add_child(c2)
	add_box_collider(pile, Vector3(1.7, 1.2, 1.0), Vector3(0, 0.6, 0))
	return pile


static func create_market_stall(cloth_a: Color, cloth_b: Color, goods: Array) -> Node3D:
	var stall := Node3D.new()
	stall.name = "MarketStall"
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			add_box(stall, Vector3(0.14, 2.4 if sz < 0 else 2.0, 0.14), WOOD,
				Vector3(sx * 1.3, (2.4 if sz < 0 else 2.0) * 0.5, sz * 0.65))
	add_box(stall, Vector3(2.7, 0.12, 1.3), WOOD_LIGHT, Vector3(0, 0.95, 0))
	add_box(stall, Vector3(2.6, 0.85, 0.08), cloth_a, Vector3(0, 0.45, 0.62))
	# Striped awning sloping toward the front.
	var stripes := 6
	for i in stripes:
		var x := -1.4 + (2.8 / stripes) * (i + 0.5)
		add_box(stall, Vector3(2.8 / stripes, 0.06, 1.7), cloth_a if i % 2 == 0 else cloth_b,
			Vector3(x, 2.25, 0.05), Vector3(14, 0, 0))
	# Scalloped front edge.
	for i in stripes:
		var x := -1.4 + (2.8 / stripes) * (i + 0.5)
		add_box(stall, Vector3(2.8 / stripes, 0.2, 0.05), cloth_b if i % 2 == 0 else cloth_a, Vector3(x, 1.95, 0.88))
	# Goods: baskets of fruit/vegetables.
	for i in goods.size():
		var x := -0.9 + i * 0.9
		add_cylinder(stall, 0.32, 0.26, 0.2, Color("c49a5c"), Vector3(x, 1.11, 0.05), 10)
		var col: Color = goods[i]
		for j in 5:
			add_sphere(stall, 0.1, col.lightened(j * 0.03), Vector3(x + (j % 3 - 1) * 0.14, 1.27 + (j / 3) * 0.08, 0.05 + (j % 2) * 0.1 - 0.05), Vector3.ONE, 6)
	add_box_collider(stall, Vector3(2.9, 2.0, 1.6), Vector3(0, 1.0, 0))
	return stall


static func create_bench() -> Node3D:
	var bench := Node3D.new()
	bench.name = "Bench"
	add_box(bench, Vector3(1.8, 0.1, 0.5), WOOD_LIGHT, Vector3(0, 0.48, 0))
	add_box(bench, Vector3(1.8, 0.35, 0.08), WOOD_LIGHT, Vector3(0, 0.78, -0.22))
	for sx: float in [-0.75, 0.75]:
		add_box(bench, Vector3(0.1, 0.48, 0.45), WOOD_DARK, Vector3(sx, 0.24, 0))
	add_box_collider(bench, Vector3(1.9, 0.9, 0.6), Vector3(0, 0.45, 0))
	return bench


static func create_flower_planter(rng: RandomNumberGenerator) -> Node3D:
	var planter := Node3D.new()
	planter.name = "Planter"
	add_cylinder(planter, 0.55, 0.45, 0.5, STONE, Vector3(0, 0.25, 0), 10)
	add_cylinder(planter, 0.5, 0.5, 0.06, Color("5b3a24"), Vector3(0, 0.5, 0), 10)
	add_sphere(planter, 0.42, Color("4f9a3a"), Vector3(0, 0.62, 0), Vector3(1, 0.6, 1), 8)
	var colors := [Color("ff6f91"), Color("ffd166"), Color("ffffff"), Color("c77dff"), Color("ff9f43")]
	for i in 8:
		var a := float(i) / 8.0 * TAU
		add_sphere(planter, 0.08, colors[rng.randi() % colors.size()], Vector3(cos(a) * 0.3, 0.8, sin(a) * 0.3), Vector3.ONE, 6)
	add_cylinder_collider(planter, 0.6, 1.0, Vector3(0, 0.5, 0))
	return planter


static func create_signpost(text: String) -> Node3D:
	var post := Node3D.new()
	post.name = "Signpost"
	add_box(post, Vector3(0.14, 1.8, 0.14), WOOD, Vector3(0, 0.9, 0))
	add_box(post, Vector3(1.4, 0.45, 0.08), WOOD_LIGHT, Vector3(0, 1.45, 0.08))
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.006
	label.outline_size = 6
	label.modulate = Color("3a2414")
	label.outline_modulate = Color("e9cf9a")
	label.position = Vector3(0, 1.45, 0.13)
	post.add_child(label)
	add_cylinder_collider(post, 0.2, 2.0, Vector3(0, 1.0, 0))
	return post


## Stone archway with the village name, used at the road entrance.
static func create_village_gate(title: String) -> Node3D:
	var gate := Node3D.new()
	gate.name = "VillageGate"
	for sx: float in [-1.0, 1.0]:
		add_box(gate, Vector3(0.8, 0.4, 0.8), STONE_DARK, Vector3(sx * 2.2, 0.2, 0))
		add_box(gate, Vector3(0.6, 3.2, 0.6), STONE, Vector3(sx * 2.2, 1.8, 0))
		add_box(gate, Vector3(0.75, 0.25, 0.75), STONE_DARK, Vector3(sx * 2.2, 3.45, 0))
		var flame := add_sphere(gate, 0.14, Color("ffc46b"), Vector3(sx * 2.2, 3.75, 0), Vector3(1, 1.4, 1), 8, 1.6)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_box_collider(gate, Vector3(0.9, 3.6, 0.9), Vector3(sx * 2.2, 1.8, 0))
	add_box(gate, Vector3(5.2, 0.35, 0.5), WOOD_DARK, Vector3(0, 3.2, 0))
	add_box(gate, Vector3(3.2, 0.7, 0.12), WOOD_LIGHT, Vector3(0, 2.75, 0.2))
	for sx: float in [-1.0, 1.0]:
		add_box(gate, Vector3(0.05, 0.3, 0.05), Color("3e3b40"), Vector3(sx * 1.2, 3.05, 0.2))
	var label := Label3D.new()
	label.text = title
	label.font_size = 64
	label.pixel_size = 0.0065
	label.outline_size = 10
	label.modulate = Color("3a2414")
	label.outline_modulate = Color("f2dca8")
	label.position = Vector3(0, 2.75, 0.28)
	gate.add_child(label)
	return gate


static func create_scarecrow() -> Node3D:
	var s := Node3D.new()
	s.name = "Scarecrow"
	add_box(s, Vector3(0.1, 2.0, 0.1), WOOD, Vector3(0, 1.0, 0))
	add_box(s, Vector3(1.4, 0.09, 0.09), WOOD, Vector3(0, 1.45, 0))
	add_box(s, Vector3(0.6, 0.65, 0.3), Color("c0563a"), Vector3(0, 1.3, 0))
	add_sphere(s, 0.24, Color("e8cf8a"), Vector3(0, 1.9, 0), Vector3.ONE, 8)
	add_cylinder(s, 0.0, 0.42, 0.4, Color("d9b45a"), Vector3(0, 2.2, 0), 10)
	add_cylinder(s, 0.5, 0.5, 0.04, Color("d9b45a"), Vector3(0, 2.02, 0), 10)
	add_cylinder_collider(s, 0.3, 2.0, Vector3(0, 1.0, 0))
	return s


## Fenced vegetable garden. Size in metres; the gate gap is on the +Z side.
static func create_garden(rng: RandomNumberGenerator, size: Vector2) -> Node3D:
	var garden := Node3D.new()
	garden.name = "Garden"
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	garden.add_child(create_fence(Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz)))
	garden.add_child(create_fence(Vector3(-hx, 0, -hz), Vector3(-hx, 0, hz)))
	garden.add_child(create_fence(Vector3(hx, 0, -hz), Vector3(hx, 0, hz)))
	garden.add_child(create_fence(Vector3(-hx, 0, hz), Vector3(-0.9, 0, hz)))
	garden.add_child(create_fence(Vector3(0.9, 0, hz), Vector3(hx, 0, hz)))
	var rows := int(size.x / 1.3)
	for r in rows:
		var x := -hx + 0.9 + r * 1.3
		if absf(x) < 0.5:
			continue
		add_box(garden, Vector3(0.75, 0.16, size.y - 1.4), Color("6b4a2e"), Vector3(x, 0.08, -0.3))
		var crop := r % 3
		var count := int((size.y - 1.8) / 0.6)
		for i in count:
			var z := -hz + 0.9 + i * 0.6
			match crop:
				0:
					add_sphere(garden, 0.22, Color("78c257"), Vector3(x, 0.3, z), Vector3(1, 0.8, 1), 8)
				1:
					add_sphere(garden, 0.24, Color("f08a24"), Vector3(x, 0.28, z), Vector3(1.1, 0.75, 1.1), 8)
					add_cylinder(garden, 0.02, 0.03, 0.15, Color("4f7a2a"), Vector3(x, 0.48, z), 5)
				_:
					for k in 3:
						add_cylinder(garden, 0.0, 0.05, 0.35, Color("5fae45"), Vector3(x + (k - 1) * 0.08, 0.32, z), 4, Vector3(0, 0, (k - 1) * 18.0))
	var crow := create_scarecrow()
	crow.position = Vector3(0, 0, -hz + 1.0)
	garden.add_child(crow)
	return garden


static func create_pond(radius: float, water_material: Material, rng: RandomNumberGenerator) -> Node3D:
	var pond := Node3D.new()
	pond.name = "Pond"
	add_cylinder(pond, radius + 0.6, radius + 0.7, 0.04, Color("cdb98a"), Vector3(0, 0.02, 0), 20)
	var water := MeshInstance3D.new()
	var water_mesh := CylinderMesh.new()
	water_mesh.top_radius = radius
	water_mesh.bottom_radius = radius
	water_mesh.height = 0.06
	water_mesh.radial_segments = 28
	water_mesh.rings = 1
	water.mesh = water_mesh
	water.material_override = water_material
	water.position = Vector3(0, 0.05, 0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pond.add_child(water)
	# Rocks around the shore.
	var count := int(radius * 4.0)
	for i in count:
		var a := float(i) / count * TAU + rng.randf_range(-0.15, 0.15)
		var rock := create_rock(rng, rng.randf_range(0.35, 0.6), false)
		rock.position = Vector3(cos(a) * (radius + 0.25), 0, sin(a) * (radius + 0.25))
		pond.add_child(rock)
	# Reeds and lily pads.
	for i in 10:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * (radius - 0.15)
		for k in 3:
			add_cylinder(pond, 0.015, 0.03, rng.randf_range(0.7, 1.1), Color("5c8f3a"),
				p + Vector3((k - 1) * 0.08, 0.4, rng.randf_range(-0.05, 0.05)), 4)
		if i % 2 == 0:
			add_cylinder(pond, 0.03, 0.03, 0.18, Color("7a4a2a"), p + Vector3(0, 0.95, 0), 5)
	for i in 6:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.6, radius - 0.7)
		var pad := Vector3(cos(a) * d, 0.09, sin(a) * d)
		add_cylinder(pond, 0.28, 0.28, 0.02, Color("4f9a3a"), pad, 10)
		if i % 2 == 0:
			add_sphere(pond, 0.08, Color("ffb4d2"), pad + Vector3(0.05, 0.06, 0), Vector3.ONE, 6)
	add_cylinder_collider(pond, radius + 0.1, 1.2, Vector3(0, 0.6, 0))
	return pond


# -----------------------------------------------------------------------------
# Mesh merging
# -----------------------------------------------------------------------------

## Merges every plain StandardMaterial3D MeshInstance3D below `root` into a
## single vertex-coloured mesh drawn with world_static.gdshader (one draw call).
## Nodes in the "dynamic" group (and their children) are left untouched.
## Phase 9: glowing parts (emissive materials) are merged too, as long as no
## script owns them (UV2.y = glow), and parts under a node with the meta
## "sway" (its height in metres) bend in the wind (UV2.x = sway weight).
## Also applies a cheap fake ambient occlusion that darkens geometry near the
## ground.
##
## The result is split into square chunks (`chunk` metres), so the parts off
## screen are culled instead of drawing the whole place every frame.
static func merge_static_meshes(root: Node3D, chunk: float = 16.0) -> MeshInstance3D:
	var meshes: Array[MeshInstance3D] = []
	_collect_mergeable(root, meshes, false)
	var buckets := {}
	for mi in meshes:
		var c := mi.global_transform * mi.mesh.get_aabb().get_center()
		var key := Vector2i(floori(c.x / chunk), floori(c.z / chunk))
		if not buckets.has(key):
			buckets[key] = [] as Array[MeshInstance3D]
		(buckets[key] as Array[MeshInstance3D]).append(mi)
	var first: MeshInstance3D = null
	for key: Vector2i in buckets:
		var merged := _merge_group(root, buckets[key])
		merged.name = "MergedStatic_%d_%d" % [key.x, key.y]
		if first == null:
			first = merged
	for mi in meshes:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	if first == null:
		first = MeshInstance3D.new()
		first.name = "MergedStatic"
	return first


static func _merge_group(root: Node3D, meshes: Array[MeshInstance3D]) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()
	var root_inv := root.global_transform.affine_inverse()

	for mi in meshes:
		var mat := mi.material_override as StandardMaterial3D
		# Phase 12: colours go in exactly as written. The Compatibility renderer
		# shades in display space; converting to linear here (as was done since
		# the first prototype) drew every merged prop far too dark.
		var base_color := mat.albedo_color
		var glow := mat.emission_energy_multiplier if mat.emission_enabled else 0.0
		var xform: Transform3D = root_inv * mi.global_transform
		var normal_basis := xform.basis.inverse().transposed()
		var tall := mi.mesh.get_aabb().size.y * mi.global_transform.basis.get_scale().y > 0.3
		# Wind: find the plant this part belongs to.
		var sway_node := _sway_owner(mi, root)
		var sway_h := 0.0
		var to_plant := Transform3D()
		if sway_node != null:
			sway_h = maxf(0.5, float(sway_node.get_meta("sway")) * sway_node.global_transform.basis.get_scale().y)
			to_plant = sway_node.global_transform.affine_inverse() * mi.global_transform
		var plant_scale := sway_node.global_transform.basis.get_scale().y if sway_node != null else 1.0
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var src_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var src_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var src_indices := PackedInt32Array()
			if arrays[Mesh.ARRAY_INDEX] != null:
				src_indices = arrays[Mesh.ARRAY_INDEX]
			var offset := verts.size()
			for i in src_verts.size():
				var p: Vector3 = xform * src_verts[i]
				verts.append(p)
				normals.append((normal_basis * src_normals[i]).normalized())
				var ao := 1.0
				if tall and glow <= 0.0:
					ao = lerpf(0.68, 1.0, clampf(p.y / 0.9, 0.0, 1.0))
				colors.append(Color(base_color.r * ao, base_color.g * ao, base_color.b * ao))
				var sway := 0.0
				if sway_node != null:
					var h := (to_plant * src_verts[i]).y * plant_scale / sway_h
					sway = pow(clampf(h, 0.0, 1.0), 1.6) * clampf(sway_h / 3.0, 0.6, 1.6)
				uv2.append(Vector2(sway, glow))
			if src_indices.is_empty():
				for i in src_verts.size():
					indices.append(offset + i)
			else:
				for idx in src_indices:
					indices.append(offset + idx)

	var merged := MeshInstance3D.new()
	merged.name = "MergedStatic"
	if verts.is_empty():
		return merged
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = indices
	var array_mesh := ArrayMesh.new()
	array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	array_mesh.surface_set_material(0, static_material())
	merged.mesh = array_mesh
	root.add_child(merged)
	return merged


static var _static_material: ShaderMaterial = null

## The shared material of all merged meshes (world_static.gdshader).
static func static_material() -> ShaderMaterial:
	if _static_material == null:
		_static_material = ShaderMaterial.new()
		_static_material.shader = load("res://assets/shaders/world_static.gdshader")
	return _static_material


## Marks a plant (tree, bush, reeds) so it sways in the wind once merged.
static func mark_sway(plant: Node3D, height: float) -> Node3D:
	plant.set_meta("sway", height)
	return plant


static func _sway_owner(node: Node, root: Node) -> Node3D:
	var n := node
	while n != null and n != root:
		if n.has_meta("sway"):
			return n as Node3D
		n = n.get_parent()
	return null


static func _collect_mergeable(node: Node, out: Array[MeshInstance3D], scripted: bool) -> void:
	if node.is_in_group(DYNAMIC_GROUP):
		return
	if node.get_script() != null:
		scripted = true
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mat := mi.material_override as StandardMaterial3D
		if mi.mesh != null and mat != null and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
				and not mat.vertex_color_use_as_albedo and mat.albedo_texture == null \
				and (not mat.emission_enabled or not scripted):
			out.append(mi)
	for child in node.get_children():
		_collect_mergeable(child, out, scripted)
