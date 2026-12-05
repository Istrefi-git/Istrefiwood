extends "res://scripts/world/area_builder.gd"
## Inside of a Frostheim house (theme "frost_interior"): cold stone walls,
## dark plank floor, a hearth, and furniture for the house's `interior`:
##   vapen     weapon racks for every class and a counter
##   rustning  armour stands, shields on the walls, a counter
##   alkymist  potion shelves, a bubbling cauldron, hanging herbs
##   vertshus  bar counter, barrels, long tables, a big fire
##   smed      forge, anvil, quench barrel, metal bars
##   hall      the jarl's long hall: pillars, fire pit, throne, banners
##   hjem      a simple home: bed, table, loom
## Keep the villagers' spots (area npcs) free: they are reserved by _begin().

const NP := preload("res://scripts/world/nordic_props.gd")

const FLOOR := [Color("6e4e36"), Color("7a573c"), Color("664831"), Color("735239")]
const WALL := Color("8e949e")
const WALL_DARK := Color("666c76")


func build(area_data: Resource) -> void:
	_begin(area_data)
	_room()
	match str(area.interior):
		"vapen":
			_weapons()
		"rustning":
			_armour()
		"alkymist":
			_alchemist()
		"vertshus":
			_inn()
		"smed":
			_smithy()
		"hall":
			_hall()
		_:
			_home()
	_finish()


# -----------------------------------------------------------------------------
# The room itself
# -----------------------------------------------------------------------------

func _room() -> void:
	_environment(Color("0a0907"), Color("8a8090"), 0.95, Color(), 0.0, Color("ffe2c0"), 0.55)
	_ground_collider()
	var h := _half
	var x := -h.x
	var i := 0
	while x < h.x - 0.01:
		var w := minf(1.0, h.x - x)
		PropFactory.add_box(_nav_region, Vector3(w - 0.05, 0.1, h.y * 2.0), FLOOR[i % FLOOR.size()], Vector3(x + w * 0.5, -0.03, 0))
		x += 1.0
		i += 1
	PropFactory.add_box(_nav_region, Vector3(h.x * 2 + 60, 0.05, h.y * 2 + 60), Color("0c0a09"), Vector3(0, -0.12, 0))
	# Far walls: big stone blocks, timber posts and frosty windows.
	var wall_h := 3.8
	for side in 2:
		var along_x := side == 0
		var length := h.x * 2.0 if along_x else h.y * 2.0
		var pos := Vector3(0, 0, -h.y - 0.3) if along_x else Vector3(-h.x - 0.3, 0, 0)
		var size := Vector3(length + 0.6, wall_h, 0.6) if along_x else Vector3(0.6, wall_h, length + 0.6)
		PropFactory.add_box(_nav_region, size, WALL, pos + Vector3(0, wall_h * 0.5, 0))
		for c in 6:
			var y := 0.4 + c * 0.6
			var band := Vector3(size.x * 1.005, 0.05, size.z * 1.05)
			PropFactory.add_box(_nav_region, band, WALL_DARK, pos + Vector3(0, y, 0))
		PropFactory.add_box(_nav_region, Vector3(size.x, 0.3, size.z) * Vector3(1.0, 1, 1.25), NP.TIMBER, pos + Vector3(0, wall_h - 0.15, 0))
		var posts := maxi(2, int(length / 3.0))
		for b in posts + 1:
			var t := -length * 0.5 + b * length / posts
			var bp := pos + (Vector3(t, wall_h * 0.5, 0.15) if along_x else Vector3(0.15, wall_h * 0.5, t))
			PropFactory.add_box(_nav_region, Vector3(0.3, wall_h, 0.5) if along_x else Vector3(0.5, wall_h, 0.3), NP.TIMBER, bp)
		for k in 2:
			var t2 := length * (-0.25 if k == 0 else 0.25)
			var wp := pos + (Vector3(t2, 2.2, 0.32) if along_x else Vector3(0.32, 2.2, t2))
			PropFactory.add_box(_nav_region, Vector3(0.9, 0.8, 0.05) if along_x else Vector3(0.05, 0.8, 0.9), Color("b7d4ee"), wp, Vector3.ZERO, 0.7)
			PropFactory.add_box(_nav_region, Vector3(1.05, 0.12, 0.14) if along_x else Vector3(0.14, 0.12, 1.05), NP.SNOW, wp + Vector3(0, -0.44, 0))
	PropFactory.add_box(_nav_region, Vector3(0.6, wall_h, 0.6), NP.TIMBER_DARK, Vector3(-h.x - 0.3, wall_h * 0.5, -h.y - 0.3))
	# Low rims on the near sides.
	PropFactory.add_box(_nav_region, Vector3(h.x * 2 + 0.6, 0.5, 0.4), WALL_DARK, Vector3(0, 0.25, h.y + 0.25))
	PropFactory.add_box(_nav_region, Vector3(0.4, 0.5, h.y * 2 + 0.6), WALL_DARK, Vector3(h.x + 0.25, 0.25, 0))
	# Fur rug by the door.
	PropFactory.add_box(_nav_region, Vector3(2.4, 0.03, 1.6), Color("8a7a66"), Vector3(area.exit_position.x - 1.6, 0.03, area.exit_position.y - 0.6))


func _hearth(p: Vector2, size: float = 1.0) -> void:
	var fp := Vector3(p.x, 0, p.y)
	PropFactory.add_box(_nav_region, Vector3(2.2, 2.6, 0.9) * Vector3(size, 1, 1), NP.STONE_COLD, fp + Vector3(0, 1.3, 0))
	PropFactory.add_box(_nav_region, Vector3(1.3 * size, 1.0, 0.45), Color("120d0a"), fp + Vector3(0, 0.6, 0.25))
	PropFactory.add_box(_nav_region, Vector3(2.4 * size, 0.22, 1.1), NP.STONE_COLD_DARK, fp + Vector3(0, 2.6, 0.05))
	PropFactory.add_box_collider(_nav_region, Vector3(2.2 * size, 2, 1.3), fp + Vector3(0, 1, 0.2))
	_reserved.append([Vector2(p.x, p.y + 0.4), 1.7 * size])
	_fire(fp + Vector3(0, 0.25, 0.35), 1.3 * size)


func _lanterns(points: Array) -> void:
	for lp: Vector3 in points:
		PropFactory.add_sphere(_nav_region, 0.15, Color("ffc46a"), lp, Vector3(1, 1.3, 1), 8, 1.6)
		var l := _light(lp, Color(1.0, 0.76, 0.48), 1.8, 9.0)
		_flicker(l, 1.8)


## Places a prop against the far wall (z = back) or the left wall (x = left).
func _back(node: Node3D, x: float, depth: float = 0.6, reserve: float = 1.2) -> Node3D:
	return _place(node, Vector2(x, -_half.y + depth), 0.0, reserve)


func _left(node: Node3D, z: float, depth: float = 0.6, reserve: float = 1.2) -> Node3D:
	return _place(node, Vector2(-_half.x + depth, z), 90.0, reserve)


func _scatter(kinds: Array, count: int) -> void:
	for k in count:
		var spot: Variant = _free_spot(1.0, 0.8)
		if spot == null:
			continue
		var p: Vector2 = spot
		var node: Node3D
		match str(kinds[k % kinds.size()]):
			"barrel":
				node = PropFactory.create_barrel()
				PropFactory.add_cylinder_collider(node, 0.4, 1.0, Vector3(0, 0.5, 0))
			"crate":
				node = PropFactory.create_crate(_rng.randf_range(0.55, 0.8))
				PropFactory.add_cylinder_collider(node, 0.45, 1.0, Vector3(0, 0.5, 0))
			"pile":
				node = PropFactory.create_storage_pile(_rng)
			_:
				node = NP.create_wood_pile()
		_place(node, p, _rng.randf() * 360.0, 0.9)


# -----------------------------------------------------------------------------
# Interiors
# -----------------------------------------------------------------------------

func _counter_for_keeper() -> void:
	# The shopkeeper stands behind a counter (the first villager of the place).
	if area.npcs.is_empty():
		return
	var keeper: Vector2 = area.npcs[0]["position"]
	var c := NP.create_counter(3.2)
	_place(c, keeper + Vector2(0, 1.1), 0.0, 0.0)


func _weapons() -> void:
	_hearth(Vector2(_half.x - 2.2, -_half.y + 0.5))
	_counter_for_keeper()
	_back(NP.create_weapon_rack(), -_half.x + 2.0)
	_back(NP.create_weapon_rack(), -_half.x + 5.0)
	_left(NP.create_weapon_rack(), 0.5)
	_left(NP.create_weapon_rack(), 3.2)
	for k in 3:
		var shield := NP.create_wall_shield([Color("2f5a8a"), Color("8a2f2f"), Color("3a6a3a")][k])
		shield.position = Vector3(-_half.x + 2.0 + k * 1.6, 2.8, -_half.y + 0.05)
		_nav_region.add_child(shield)
	_place(NP.create_anvil(), Vector2(_half.x - 2.0, 1.0), 30.0, 0.9)
	_scatter(["crate", "barrel"], 4)
	_lanterns([Vector3(-2, 2.6, -1), Vector3(2.5, 2.6, 1.5)])
	_motes(Color(1.0, 0.9, 0.75, 0.4), 24)


func _armour() -> void:
	_hearth(Vector2(_half.x - 2.2, -_half.y + 0.5))
	_counter_for_keeper()
	var metals := [NP.STEEL, Color("b08a50"), Color("6f7a5a"), Color("9fb8d0")]
	for k in 4:
		_place(NP.create_armor_stand(metals[k]), Vector2(-_half.x + 1.4 + k * 1.6, -_half.y + 1.0), 0.0, 1.0)
	for k2 in 2:
		_place(NP.create_armor_stand(metals[(k2 + 2) % 4]), Vector2(-_half.x + 1.0, 0.5 + k2 * 2.2), 90.0, 1.0)
	for k3 in 4:
		var shield := NP.create_wall_shield([Color("2f5a8a"), Color("8a2f2f"), Color("c9a24a"), Color("3a6a3a")][k3])
		shield.position = Vector3(-_half.x + 0.05, 2.7, -_half.y + 2.0 + k3 * 1.6)
		shield.rotation_degrees.y = 90.0
		_nav_region.add_child(shield)
	_scatter(["crate", "pile"], 3)
	_lanterns([Vector3(-2, 2.6, -1), Vector3(2.5, 2.6, 1.5)])
	_motes(Color(1.0, 0.9, 0.75, 0.4), 24)


func _alchemist() -> void:
	_counter_for_keeper()
	_back(NP.create_potion_shelf(_rng), -_half.x + 1.6)
	_back(NP.create_potion_shelf(_rng), -_half.x + 4.0)
	_left(NP.create_potion_shelf(_rng), 1.5)
	var cauldron := NP.create_cauldron()
	_place(cauldron, Vector2(_half.x - 2.6, -1.0), 0.0, 1.3)
	var glow := _light(Vector3(_half.x - 2.6, 1.4, -1.0), Color(0.45, 1.0, 0.55), 1.6, 6.0)
	_flicker(glow, 1.6)
	# Bubbles over the cauldron.
	var bubbles := CPUParticles3D.new()
	bubbles.position = Vector3(_half.x - 2.6, 1.05, -1.0)
	bubbles.amount = 14
	bubbles.lifetime = 1.4
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 0.35
	bubbles.direction = Vector3.UP
	bubbles.gravity = Vector3(0, 0.4, 0)
	bubbles.initial_velocity_min = 0.1
	bubbles.initial_velocity_max = 0.3
	var mesh := SphereMesh.new()
	mesh.radius = 0.05
	mesh.height = 0.1
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = PropFactory.material(Color("8dffa0"), 2.0)
	bubbles.mesh = mesh
	add_child(bubbles)
	# Herbs hanging from a beam.
	PropFactory.add_box(_nav_region, Vector3(_half.x * 1.6, 0.14, 0.14), NP.TIMBER, Vector3(0, 3.2, -1.5))
	for k in 9:
		var x := -_half.x * 0.7 + k * _half.x * 0.18
		PropFactory.add_cylinder(_nav_region, 0.12, 0.02, 0.5, [Color("5a8a3a"), Color("8a6a3a"), Color("6a3a7a")][k % 3], Vector3(x, 2.85, -1.5), 5)
	_scatter(["crate", "barrel"], 3)
	_lanterns([Vector3(-2.5, 2.6, 0.5)])
	_motes(Color(0.6, 1.0, 0.7, 0.45), 30)


func _inn() -> void:
	_hearth(Vector2(-_half.x + 2.6, -_half.y + 0.5), 1.25)
	_counter_for_keeper()
	for k in 4:
		var barrel := PropFactory.create_barrel()
		barrel.scale = Vector3.ONE * 1.3
		_place(barrel, Vector2(_half.x - 1.0, -_half.y + 1.0 + k * 1.0), 0.0, 0.0)
	PropFactory.add_box_collider(_nav_region, Vector3(1.2, 1.2, 4.2), Vector3(_half.x - 1.0, 0.6, -_half.y + 2.5))
	_place(NP.create_long_table(4.0), Vector2(-2.5, 1.6), 0.0, 2.0)
	_place(NP.create_long_table(3.0), Vector2(2.6, 2.4), 90.0, 1.8)
	for k2 in 2:
		var shield := NP.create_wall_shield([Color("8a2f2f"), Color("2f5a8a")][k2])
		shield.position = Vector3(1.0 + k2 * 2.2, 2.7, -_half.y + 0.05)
		_nav_region.add_child(shield)
	# Antlers over the door to the kitchen.
	PropFactory.add_sphere(_nav_region, 0.25, Color("e9e2d2"), Vector3(-1.0, 3.0, -_half.y + 0.1), Vector3(1.6, 0.8, 0.6), 8)
	_scatter(["barrel", "crate"], 3)
	_lanterns([Vector3(-2.5, 2.6, 1.6), Vector3(2.6, 2.6, 2.4), Vector3(0, 2.6, -2.0)])
	_motes(Color(1.0, 0.85, 0.6, 0.45), 30)


func _smithy() -> void:
	var forge := NP.create_forge()
	_place(forge, Vector2(-_half.x + 3.2, -_half.y + 1.0), 0.0, 2.4)
	_fire(Vector3(-_half.x + 3.2, 1.1, -_half.y + 1.0), 1.4)
	_counter_for_keeper()
	_place(NP.create_anvil(), Vector2(-_half.x + 3.0, -_half.y + 3.2), 15.0, 0.9)
	var quench := PropFactory.create_barrel()
	quench.scale = Vector3(1.4, 0.8, 1.4)
	_place(quench, Vector2(-_half.x + 1.2, -_half.y + 3.4), 0.0, 0.8)
	PropFactory.add_cylinder_collider(quench, 0.5, 1.0, Vector3(0, 0.5, 0))
	_left(NP.create_weapon_rack(), 2.5)
	for k in 5:
		PropFactory.add_box(_nav_region, Vector3(0.8, 0.12, 0.2), Color("8a9098"), Vector3(_half.x - 2.0, 0.08 + k * 0.12, -_half.y + 1.2 + (k % 2) * 0.1))
	_scatter(["crate", "wood", "barrel"], 4)
	_lanterns([Vector3(1.5, 2.6, 0.5)])
	_motes(Color(1.0, 0.55, 0.25, 0.55), 36)


func _hall() -> void:
	var h := _half
	# Two rows of carved pillars down the long hall.
	# (Only on the far side: pillars on the near side would hide the hall.)
	for sx: float in [-1.0]:
		for k in 4:
			var p := Vector2(sx * (h.x - 3.0), -h.y + 2.5 + k * 3.0)
			PropFactory.add_cylinder(_nav_region, 0.32, 0.38, 4.0, NP.TIMBER, Vector3(p.x, 2.0, p.y), 8)
			PropFactory.add_cylinder(_nav_region, 0.45, 0.45, 0.3, NP.TIMBER_DARK, Vector3(p.x, 3.85, p.y), 8)
			PropFactory.add_cylinder_collider(_nav_region, 0.45, 2.0, Vector3(p.x, 1.0, p.y))
			_reserved.append([p, 0.9])
	# Long fire pit in the middle.
	PropFactory.add_box(_nav_region, Vector3(1.6, 0.3, 5.0), NP.STONE_COLD_DARK, Vector3(0, 0.15, 0.5))
	PropFactory.add_box(_nav_region, Vector3(1.0, 0.1, 4.4), Color("ff6a2a"), Vector3(0, 0.33, 0.5), Vector3.ZERO, 2.2)
	PropFactory.add_box_collider(_nav_region, Vector3(1.8, 1.0, 5.2), Vector3(0, 0.5, 0.5))
	_reserved.append([Vector2(0, 0.5), 1.4])
	for z: float in [-1.2, 0.5, 2.2]:
		_fire(Vector3(0, 0.4, z), 1.0)
	# The throne on its dais at the far end, banners behind it.
	_place(NP.create_throne(), Vector2(0, -h.y + 1.6), 0.0, 2.2)
	for sx2: float in [-1.0, 1.0]:
		PropFactory.add_box(_nav_region, Vector3(1.0, 2.6, 0.05), Color("2f5a8a"), Vector3(sx2 * 2.6, 2.3, -h.y + 0.05))
		PropFactory.add_box(_nav_region, Vector3(0.36, 0.36, 0.06), NP.GOLD, Vector3(sx2 * 2.6, 2.7, -h.y + 0.09), Vector3(0, 0, 45))
	for k2 in 4:
		var shield := NP.create_wall_shield([Color("2f5a8a"), Color("8a2f2f"), Color("c9a24a"), Color("3a6a3a")][k2])
		shield.position = Vector3(-h.x + 0.05, 2.6, -h.y + 2.0 + k2 * 2.6)
		shield.rotation_degrees.y = 90.0
		_nav_region.add_child(shield)
	_place(NP.create_long_table(3.6), Vector2(-h.x + 2.0, 2.0), 90.0, 0.0)
	PropFactory.add_box(_nav_region, Vector3(3.0, 0.03, 6.0), Color("5a2a2a"), Vector3(0, 0.03, -h.y + 5.0))
	_lanterns([Vector3(-3, 3.0, -2), Vector3(3, 3.0, 2)])
	_motes(Color(1.0, 0.8, 0.5, 0.45), 40)


func _home() -> void:
	_hearth(Vector2(-_half.x + 2.0, -_half.y + 0.5))
	_place(NP.create_bed(), Vector2(_half.x - 1.6, -_half.y + 1.6), 0.0, 1.4)
	_furniture_table(Vector2(0.0, -0.8))
	_scatter(["barrel", "crate", "wood"], 3)
	_lanterns([Vector3(0, 2.6, 0)])
	_motes(Color(1.0, 0.9, 0.7, 0.4), 20)
