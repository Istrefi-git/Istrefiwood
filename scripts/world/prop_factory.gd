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
# Houses
# -----------------------------------------------------------------------------

## Half-timbered cottage. The door faces local +Z.
## `options` keys: shutter (Color), sign_text (String), chimney (bool).
static func create_house(width: float, depth: float, wall_height: float, wall_color: Color,
		roof_color: Color, options: Dictionary = {}) -> Node3D:
	var house := Node3D.new()
	house.name = "House"
	var trim: Color = options.get("trim", WOOD_DARK)
	var shutter: Color = options.get("shutter", Color("3d6e8f"))
	var base_h := 0.45
	var top := base_h + wall_height
	var half_w := width * 0.5
	var half_d := depth * 0.5

	# Stone foundation and walls.
	add_box(house, Vector3(width + 0.35, base_h, depth + 0.35), STONE, Vector3(0, base_h * 0.5, 0))
	add_box(house, Vector3(width, wall_height, depth), wall_color, Vector3(0, base_h + wall_height * 0.5, 0))

	# Timber frame: corner posts and horizontal beams.
	var t := 0.17
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			add_box(house, Vector3(t, wall_height, t), trim, Vector3(sx * half_w, base_h + wall_height * 0.5, sz * half_d))
	var beam_heights: Array[float] = [top - t * 0.5]
	var two_story := wall_height > 3.0
	if two_story:
		beam_heights.append(base_h + wall_height * 0.5)
	for y in beam_heights:
		add_box(house, Vector3(width + t, t, t), trim, Vector3(0, y, half_d))
		add_box(house, Vector3(width + t, t, t), trim, Vector3(0, y, -half_d))
		add_box(house, Vector3(t, t, depth + t), trim, Vector3(half_w, y, 0))
		add_box(house, Vector3(t, t, depth + t), trim, Vector3(-half_w, y, 0))
	# Diagonal braces on the side walls.
	var brace_len := sqrt(pow(half_d * 0.8, 2) + pow(wall_height * 0.42, 2))
	var brace_angle := rad_to_deg(atan2(wall_height * 0.42, half_d * 0.8))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			add_box(house, Vector3(t * 0.7, t * 0.7, brace_len), trim,
				Vector3(sx * (half_w + 0.01), base_h + wall_height * 0.27, sz * half_d * 0.55),
				Vector3(brace_angle * sz, 0, 0))

	# Gable (wall coloured) and two roof slabs. The ridge runs along Z.
	var roof_h := width * 0.48
	add_prism(house, Vector3(width, roof_h, depth), wall_color, Vector3(0, top + roof_h * 0.5, 0))
	var angle := atan2(roof_h, half_w)
	var slope_len := sqrt(half_w * half_w + roof_h * roof_h) + 0.6
	var thick := 0.2
	var ridge := Vector3(0, top + roof_h, 0)
	var roof_depth := depth + 0.8
	for side: float in [-1.0, 1.0]:
		var dir := Vector3(side * cos(angle), -sin(angle), 0.0)
		var normal := Vector3(side * sin(angle), cos(angle), 0.0)
		var rot := Vector3(0, 0, rad_to_deg(-side * angle))
		var center := ridge + dir * (slope_len * 0.5) + normal * (thick * 0.5)
		add_box(house, Vector3(slope_len, thick, roof_depth), roof_color, center, rot)
		# Shingle rows: thin darker strips across the slab.
		for f: float in [0.3, 0.55, 0.8]:
			var strip := ridge + dir * (slope_len * f) + normal * (thick + 0.015)
			add_box(house, Vector3(0.07, 0.05, roof_depth + 0.02), roof_color.darkened(0.18), strip, rot)
	add_box(house, Vector3(0.34, 0.26, roof_depth + 0.1), roof_color.darkened(0.25), ridge + Vector3(0, thick * 0.9, 0))
	# Small timber cross on the front and back gable.
	for sz: float in [-1.0, 1.0]:
		add_box(house, Vector3(t, roof_h * 0.75, t * 0.6), trim, Vector3(0, top + roof_h * 0.38, sz * (half_d + 0.02)))

	# Chimney.
	if options.get("chimney", true):
		var chim_h := roof_h + 0.5
		var chim_pos := Vector3(half_w * 0.45, top + chim_h * 0.5, -half_d * 0.35)
		add_box(house, Vector3(0.6, chim_h, 0.6), STONE_DARK, chim_pos)
		add_box(house, Vector3(0.72, 0.16, 0.72), STONE, chim_pos + Vector3(0, chim_h * 0.5, 0))
		house.add_child(create_chimney_smoke(chim_pos + Vector3(0, chim_h * 0.5 + 0.2, 0)))

	# Front door with frame, knob, step and lantern.
	var front := half_d + 0.05
	add_box(house, Vector3(1.2, 1.9, 0.1), trim, Vector3(0, base_h + 0.95, front))
	add_box(house, Vector3(0.95, 1.7, 0.12), Color("8a5a35"), Vector3(0, base_h + 0.85, front + 0.02))
	for i in 3:
		add_box(house, Vector3(0.04, 1.6, 0.13), Color("6d4529"), Vector3(-0.3 + i * 0.3, base_h + 0.85, front + 0.025))
	add_sphere(house, 0.06, Color("e3b44c"), Vector3(0.32, base_h + 0.85, front + 0.1), Vector3.ONE, 6)
	add_box(house, Vector3(1.5, 0.22, 0.7), STONE, Vector3(0, 0.11, half_d + 0.5))
	var lantern := add_sphere(house, 0.11, Color("ffcf6b"), Vector3(0.85, base_h + 1.75, front + 0.18), Vector3.ONE, 8, 1.4)
	lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_box(house, Vector3(0.05, 0.05, 0.25), WOOD_DARK, Vector3(0.85, base_h + 1.9, front + 0.1))

	# Windows: front pair, one per side wall, plus an upper row on tall houses.
	var win_y := base_h + 1.35
	var win_x := clampf(half_w - 0.95, 1.1, 2.4)
	_add_window(house, Vector3(-win_x, win_y, front), 0.0, trim, shutter)
	_add_window(house, Vector3(win_x, win_y, front), 0.0, trim, shutter)
	_add_window(house, Vector3(half_w + 0.05, win_y, 0), 90.0, trim, shutter)
	_add_window(house, Vector3(-half_w - 0.05, win_y, 0), -90.0, trim, shutter)
	if two_story:
		var up_y := base_h + wall_height * 0.77
		_add_window(house, Vector3(-win_x, up_y, front), 0.0, trim, shutter, false)
		_add_window(house, Vector3(win_x, up_y, front), 0.0, trim, shutter, false)
		_add_window(house, Vector3(0, up_y, front), 0.0, trim, shutter, false)

	# Optional hanging sign (e.g. the inn).
	var sign_text: String = options.get("sign_text", "")
	if sign_text != "":
		var arm_y := base_h + 2.35
		add_box(house, Vector3(0.08, 0.08, 1.1), WOOD_DARK, Vector3(-half_w + 0.6, arm_y, front + 0.5))
		var board_pos := Vector3(-half_w + 0.6, arm_y - 0.45, front + 0.85)
		add_box(house, Vector3(1.5, 0.6, 0.08), WOOD_LIGHT, board_pos)
		var label := Label3D.new()
		label.text = sign_text
		label.font_size = 44
		label.pixel_size = 0.006
		label.outline_size = 8
		label.modulate = Color("3a2414")
		label.outline_modulate = Color("e9cf9a")
		label.position = board_pos + Vector3(0, 0, 0.05)
		label.width = 240
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		house.add_child(label)

	# Collision covers the whole footprint and roof.
	var total_h := top + roof_h
	add_box_collider(house, Vector3(width + 0.5, total_h, depth + 0.5), Vector3(0, total_h * 0.5, 0))
	return house


static func _add_window(house: Node3D, pos: Vector3, rot_y: float, trim: Color, shutter: Color,
		flower_box: bool = true) -> void:
	var win := Node3D.new()
	win.position = pos
	win.rotation_degrees.y = rot_y
	house.add_child(win)
	add_box(win, Vector3(0.95, 0.95, 0.1), trim, Vector3.ZERO)
	add_box(win, Vector3(0.75, 0.75, 0.12), Color("9fd6e8"), Vector3(0, 0, 0.01))
	add_box(win, Vector3(0.06, 0.75, 0.14), trim, Vector3(0, 0, 0.02))
	add_box(win, Vector3(0.75, 0.06, 0.14), trim, Vector3(0, 0, 0.02))
	for sx: float in [-1.0, 1.0]:
		add_box(win, Vector3(0.32, 0.9, 0.06), shutter, Vector3(sx * 0.66, 0, 0.04))
	if flower_box:
		add_box(win, Vector3(1.0, 0.2, 0.28), Color("7a4a2a"), Vector3(0, -0.58, 0.12))
		var colors := [Color("ff6f91"), Color("ffd166"), Color("f8f4ff"), Color("c77dff")]
		for i in 5:
			add_sphere(win, 0.09, colors[i % colors.size()], Vector3(-0.38 + i * 0.19, -0.42, 0.14), Vector3.ONE, 6)
		add_box(win, Vector3(0.95, 0.08, 0.24), Color("4f9a3a"), Vector3(0, -0.47, 0.12))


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

static func create_round_tree(rng: RandomNumberGenerator) -> Node3D:
	var tree := Node3D.new()
	tree.name = "Tree"
	var s := rng.randf_range(0.85, 1.3)
	var trunk_h := 1.6 * s
	add_cylinder(tree, 0.17 * s, 0.28 * s, trunk_h, Color("6e4b2f"), Vector3(0, trunk_h * 0.5, 0), 7)
	var base := _pick(rng, [Color("4f9a3a"), Color("5fae45"), Color("3f8a35"), Color("6dbb4e"), Color("7cc254")])
	var blobs := rng.randi_range(3, 5)
	for i in blobs:
		var r := rng.randf_range(0.75, 1.1) * s
		var offset := Vector3(rng.randf_range(-0.55, 0.55) * s, trunk_h + 0.4 * s + i * 0.32 * s,
			rng.randf_range(-0.55, 0.55) * s)
		var shade := rng.randf_range(-0.12, 0.12)
		var color := base.lightened(shade) if shade > 0.0 else base.darkened(-shade)
		add_sphere(tree, r, color, offset, Vector3(1.0, 0.9, 1.0), 9)
	# Occasional fruit / blossom tree.
	if rng.randf() < 0.25:
		var fruit := _pick(rng, [Color("e63946"), Color("ffb4c8"), Color("ffd166")])
		for i in 6:
			var a := rng.randf() * TAU
			add_sphere(tree, 0.1 * s, fruit, Vector3(cos(a) * 0.95 * s, trunk_h + rng.randf_range(0.3, 1.2) * s, sin(a) * 0.95 * s), Vector3.ONE, 6)
	add_cylinder_collider(tree, 0.4 * s, 2.2, Vector3(0, 1.1, 0))
	return tree


static func create_pine_tree(rng: RandomNumberGenerator) -> Node3D:
	var tree := Node3D.new()
	tree.name = "Pine"
	var s := rng.randf_range(0.9, 1.45)
	var trunk_h := 1.0 * s
	add_cylinder(tree, 0.14 * s, 0.24 * s, trunk_h, Color("5c3d26"), Vector3(0, trunk_h * 0.5, 0), 7)
	var color := _pick(rng, [Color("2f7a4a"), Color("3a8a52"), Color("2b6e45")])
	for i in 4:
		var r := (1.35 - i * 0.28) * s
		var h := 1.25 * s
		var y := trunk_h * 0.7 + i * 0.75 * s + h * 0.5
		add_cylinder(tree, 0.0, r, h, color.lightened(i * 0.04), Vector3(0, y, 0), 8)
	add_cylinder_collider(tree, 0.4 * s, 2.2, Vector3(0, 1.1, 0))
	return tree


static func create_bush(rng: RandomNumberGenerator, with_collision: bool = false) -> Node3D:
	var bush := Node3D.new()
	bush.name = "Bush"
	var color := _pick(rng, [Color("4c9a3d"), Color("5aa846"), Color("3e8a3a")])
	var s := rng.randf_range(0.7, 1.2)
	for i in rng.randi_range(2, 3):
		add_sphere(bush, rng.randf_range(0.45, 0.6) * s, color.lightened(rng.randf_range(0.0, 0.12)),
			Vector3(rng.randf_range(-0.4, 0.4) * s, 0.35 * s, rng.randf_range(-0.4, 0.4) * s), Vector3(1, 0.8, 1), 8)
	if rng.randf() < 0.45:
		var berry := _pick(rng, [Color("ff5d73"), Color("ffffff"), Color("ffd166"), Color("b388ff")])
		for i in 5:
			var a := rng.randf() * TAU
			add_sphere(bush, 0.07, berry, Vector3(cos(a) * 0.45 * s, rng.randf_range(0.35, 0.7) * s, sin(a) * 0.45 * s), Vector3.ONE, 6)
	if with_collision:
		add_cylinder_collider(bush, 0.6 * s, 1.0, Vector3(0, 0.5, 0))
	return bush


static func create_rock(rng: RandomNumberGenerator, size: float = 1.0, with_collision: bool = true) -> Node3D:
	var rock := Node3D.new()
	rock.name = "Rock"
	var color := _pick(rng, [Color("8f8c87"), Color("a19d96"), Color("7d7a76")])
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 3
	var sc := Vector3(rng.randf_range(0.9, 1.4), rng.randf_range(0.55, 0.85), rng.randf_range(0.8, 1.2)) * size
	add_mesh(rock, mesh, color, Vector3(0, sc.y * 0.3, 0), Vector3(0, rng.randf() * 360.0, rng.randf_range(-8, 8)), sc)
	if rng.randf() < 0.5:
		add_mesh(rock, mesh, color.darkened(0.1), Vector3(sc.x * 0.45, sc.y * 0.15, sc.z * 0.2),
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

## Merges every plain (opaque, non-emissive StandardMaterial3D) MeshInstance3D
## below `root` into a single vertex-coloured mesh. Nodes in the "dynamic" group
## (and their children) are left untouched. Also applies a cheap fake ambient
## occlusion that darkens geometry near the ground.
static func merge_static_meshes(root: Node3D) -> MeshInstance3D:
	var meshes: Array[MeshInstance3D] = []
	_collect_mergeable(root, meshes)

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var root_inv := root.global_transform.affine_inverse()

	for mi in meshes:
		var mat := mi.material_override as StandardMaterial3D
		# Vertex colours are stored in linear space (the Compatibility renderer
		# does not honour vertex_color_is_srgb), so convert from sRGB here.
		var base_color := mat.albedo_color.srgb_to_linear()
		var xform: Transform3D = root_inv * mi.global_transform
		var normal_basis := xform.basis.inverse().transposed()
		var tall := mi.mesh.get_aabb().size.y * mi.global_transform.basis.get_scale().y > 0.3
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
				if tall:
					ao = lerpf(0.68, 1.0, clampf(p.y / 0.9, 0.0, 1.0))
				colors.append(Color(base_color.r * ao, base_color.g * ao, base_color.b * ao))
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
	arrays[Mesh.ARRAY_INDEX] = indices
	var array_mesh := ArrayMesh.new()
	array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	array_mesh.surface_set_material(0, mat)
	merged.mesh = array_mesh
	root.add_child(merged)
	for mi in meshes:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	return merged


static func _collect_mergeable(node: Node, out: Array[MeshInstance3D]) -> void:
	if node.is_in_group(DYNAMIC_GROUP):
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mat := mi.material_override as StandardMaterial3D
		if mi.mesh != null and mat != null and not mat.emission_enabled \
				and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			out.append(mi)
	for child in node.get_children():
		_collect_mergeable(child, out)
