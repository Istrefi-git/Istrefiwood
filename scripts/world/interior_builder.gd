extends "res://scripts/world/area_builder.gd"
## Inside of a house or shop. Two styles from the area's theme:
##   frost_interior  Frostheim: log walls on a stone base, frosty windows,
##                   pelts and iron, darker planks
##   green_interior  Greenvale: plastered walls in a timber frame, panelled
##                   below, sunny windows with curtains, honey-coloured planks
## and furniture for the house's `interior`:
##   vapen     weapon racks, a display table of blades, shields, an anvil
##   rustning  armour stands, shields, a table of helmets, bolts of cloth
##   alkymist  potion shelves, a bubbling cauldron, hanging herbs, jars
##   vertshus  bar counter, barrels, tables with chairs, a big fire
##   smed      forge, anvil, quench barrel, metal bars, tools
##   hall      the jarl's long hall: pillars, fire pit, throne, banners
##   jakt      a hunter's cabin: pelts, bows, antlers, drying meat
##   studie    a scholar's study: bookcases, a desk, a star globe, runes
##   hjem      a home: hearth, bed, table and chairs, a chest, a shelf
## Every house gets its own layout from its id (seeded), so no two are alike.
## The villagers' spots, the door and a walkway from the door to the first
## villager (the shopkeeper) are kept free.

const NP := preload("res://scripts/world/nordic_props.gd")
const IK := preload("res://scripts/world/interior_kit.gd")
const Kit := preload("res://scripts/world/village_kit.gd")

const WALL_H := 3.6

var _green := false
var _floor: Array = []
var _wall := Color()
var _trim := Color()
var _glass := Color()


func build(area_data: Resource) -> void:
	_begin(area_data)
	_rng.seed = str(area.id).hash()
	_green = str(area.theme) == "green_interior"
	_walkway()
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
		"jakt":
			_hunter()
		"studie":
			_study()
		_:
			_home()
	_finish()


## Keeps a path from the door to the shopkeeper free of furniture.
func _walkway() -> void:
	if area.npcs.is_empty():
		return
	var a: Vector2 = area.start_position
	var b: Vector2 = area.npcs[0]["position"] + Vector2(0, 1.9)
	for k in 6:
		_reserved.append([a.lerp(b, k / 5.0), 0.9])


# -----------------------------------------------------------------------------
# The room itself
# -----------------------------------------------------------------------------

func _room() -> void:
	if _green:
		_environment(Color("0b0907"), Color("b4b4b0"), 1.1, Color(), 0.0, Color("fff4e4"), 0.7)
		_floor = [Color("9a8064"), Color("a58a6c"), Color("8e755a"), Color("ab9172"), Color("94795e")]
		_wall = Color("f0e2c4")
		_trim = Color("6e4a2e")
		_glass = Color("fff1c8")
	else:
		_environment(Color("0a0907"), Color("a4a6b8"), 1.05, Color(), 0.0, Color("ffeedc"), 0.62)
		_floor = [Color("6a5848"), Color("74614f"), Color("625244"), Color("7a6754"), Color("6d5b4b")]
		_wall = Color("7a5638")
		_trim = NP.TIMBER
		_glass = Color("cfe4f6")
	_ground_collider()
	var h := _half
	# Planks of different lengths, in rows, with dark gaps.
	PropFactory.add_box(_nav_region, Vector3(h.x * 2.0, 0.06, h.y * 2.0), Color("2a1d14"), Vector3(0, -0.04, 0))
	var z := -h.y
	while z < h.y - 0.01:
		var x := -h.x - _rng.randf_range(0.0, 1.2)
		while x < h.x:
			var length := _rng.randf_range(1.2, 2.8)
			var x0 := maxf(x, -h.x)
			var x1 := minf(x + length, h.x)
			if x1 - x0 > 0.1:
				var col: Color = _floor[_rng.randi() % _floor.size()]
				PropFactory.add_box(_nav_region, Vector3(x1 - x0 - 0.03, 0.06, 0.39), col, Vector3((x0 + x1) * 0.5, 0.0, z + 0.2))
			x += length
		z += 0.42
	PropFactory.add_box(_nav_region, Vector3(h.x * 2 + 60, 0.05, h.y * 2 + 60), Color("0c0a09"), Vector3(0, -0.12, 0))
	# The two far walls (back = -Z, left = -X).
	_wall_side(Vector3(0, 0, -h.y - 0.3), true, h.x * 2.0)
	_wall_side(Vector3(-h.x - 0.3, 0, 0), false, h.y * 2.0)
	PropFactory.add_box(_nav_region, Vector3(0.6, WALL_H, 0.6), _trim.darkened(0.2), Vector3(-h.x - 0.3, WALL_H * 0.5, -h.y - 0.3))
	# Low rims on the near sides (the camera looks in over them).
	var rim := _trim if _green else NP.STONE_COLD_DARK
	PropFactory.add_box(_nav_region, Vector3(h.x * 2 + 0.6, 0.5, 0.4), rim, Vector3(0, 0.25, h.y + 0.25))
	PropFactory.add_box(_nav_region, Vector3(0.4, 0.5, h.y * 2 + 0.6), rim, Vector3(h.x + 0.25, 0.25, 0))
	PropFactory.add_box(_nav_region, Vector3(h.x * 2 + 0.7, 0.08, 0.5), rim.lightened(0.15), Vector3(0, 0.52, h.y + 0.25))
	PropFactory.add_box(_nav_region, Vector3(0.5, 0.08, h.y * 2 + 0.7), rim.lightened(0.15), Vector3(h.x + 0.25, 0.52, 0))
	# Doormat.
	var mat := Color("8a7a5a") if _green else Color("8a7a66")
	PropFactory.add_box(_nav_region, Vector3(1.6, 0.03, 1.0), mat, Vector3(area.exit_position.x, 0.05, area.exit_position.y - 0.2))


## One far wall: the build-up, windows and a top beam.
func _wall_side(pos: Vector3, along_x: bool, length: float) -> void:
	var size := Vector3(length + 0.6, WALL_H, 0.6) if along_x else Vector3(0.6, WALL_H, length + 0.6)
	var inward := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	var dir := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var face := pos + inward * 0.3
	PropFactory.add_box(_nav_region, size, _wall.darkened(0.25), pos + Vector3(0, WALL_H * 0.5, 0))
	if _green:
		# Panelling below, plaster above, timber posts, braces and a beam.
		var panels := int(length / 0.3)
		for k in panels:
			var t := -length * 0.5 + (k + 0.5) * length / panels
			PropFactory.add_box(_nav_region, dir * 0.27 + Vector3(0, 1.0, 0) + inward * 0.06, _floor[k % _floor.size()].darkened(0.1),
				face + dir * t + Vector3(0, 0.5, 0))
		PropFactory.add_box(_nav_region, dir * length + Vector3(0, 0.08, 0) + inward * 0.12, _trim, face + Vector3(0, 1.02, 0))
		PropFactory.add_box(_nav_region, dir * length + Vector3(0, WALL_H - 1.06, 0) + inward * 0.04, _wall, face + Vector3(0, 1.06 + (WALL_H - 1.06) * 0.5, 0))
		var posts := maxi(2, int(length / 2.4))
		for b in posts + 1:
			var t2 := -length * 0.5 + b * length / posts
			PropFactory.add_box(_nav_region, dir * 0.24 + Vector3(0, WALL_H, 0) + inward * 0.14, _trim, face + dir * t2 + Vector3(0, WALL_H * 0.5, 0))
			if b < posts and b % 2 == 0:
				var mid := t2 + length / posts * 0.5
				var ang := rad_to_deg(atan2(WALL_H - 1.1, length / posts))
				var rot := Vector3(0, 0, ang) if along_x else Vector3(-ang, 0, 0)
				PropFactory.add_box(_nav_region, dir * (length / posts * 1.05) + Vector3(0, 0.14, 0) + inward * 0.1, _trim.lightened(0.05),
					face + dir * mid + Vector3(0, 1.1 + (WALL_H - 1.1) * 0.5, 0), rot)
	else:
		# Stone base, logs above.
		PropFactory.add_box(_nav_region, dir * length + Vector3(0, 0.9, 0) + inward * 0.1, NP.STONE_COLD.darkened(0.1), face + Vector3(0, 0.45, 0))
		var x := -length * 0.5
		while x < length * 0.5 - 0.2:
			var bl := _rng.randf_range(0.5, 0.9)
			for row in 2:
				PropFactory.add_box(_nav_region, dir * (bl - 0.05) + Vector3(0, 0.38, 0) + inward * 0.06,
					NP.STONE_COLD.darkened(_rng.randf_range(-0.05, 0.18)), face + inward * 0.05 + dir * (x + bl * 0.5 + row * 0.2) + Vector3(0, 0.22 + row * 0.42, 0))
			x += bl
		var logs := int((WALL_H - 0.9) / 0.32)
		for i in logs:
			var c := _wall.darkened(0.05 * float(i % 3)) if i % 2 == 0 else _wall.lightened(0.05)
			PropFactory.add_cylinder(_nav_region, 0.16, 0.16, length, c, face + Vector3(0, 1.05 + i * 0.32, 0),
				6, Vector3(0, 0, 90) if along_x else Vector3(90, 0, 0))
	PropFactory.add_box(_nav_region, dir * (length + 0.6) + Vector3(0, 0.3, 0) + inward * 0.5, _trim.darkened(0.1), face + Vector3(0, WALL_H - 0.15, 0))
	# Windows.
	var count := 2 if length > 9.0 else 1
	for k2 in count:
		var t3 := length * (-0.22 if k2 == 0 else 0.22) if count == 2 else length * 0.18
		_window(face + dir * t3 + Vector3(0, 2.1, 0), along_x)


func _window(at: Vector3, along_x: bool) -> void:
	var inward := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	var dir := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	PropFactory.add_box(_nav_region, dir * 1.2 + Vector3(0, 1.1, 0) + inward * 0.12, _trim, at + inward * 0.06)
	PropFactory.add_box(_nav_region, dir * 1.0 + Vector3(0, 0.9, 0) + inward * 0.06, _glass, at + inward * 0.1, Vector3.ZERO, 0.9)
	PropFactory.add_box(_nav_region, dir * 0.06 + Vector3(0, 0.92, 0) + inward * 0.1, _trim, at + inward * 0.14)
	PropFactory.add_box(_nav_region, dir * 1.0 + Vector3(0, 0.06, 0) + inward * 0.1, _trim, at + inward * 0.14)
	PropFactory.add_box(_nav_region, dir * 1.35 + Vector3(0, 0.08, 0) + inward * 0.3, _trim.lightened(0.1), at + inward * 0.2 + Vector3(0, -0.58, 0))
	if _green:
		var cloth: Color = [Color("c0392b"), Color("2f6fb0"), Color("3f8a4c"), Color("d9822b")][_rng.randi() % 4]
		for s: float in [-1.0, 1.0]:
			PropFactory.add_box(_nav_region, dir * 0.3 + Vector3(0, 1.2, 0) + inward * 0.05, cloth, at + inward * 0.22 + dir * s * 0.72 + Vector3(0, 0.0, 0))
		PropFactory.add_box(_nav_region, dir * 1.7 + Vector3(0, 0.05, 0) + inward * 0.05, _trim.darkened(0.2), at + inward * 0.22 + Vector3(0, 0.64, 0))
		if _rng.randf() < 0.6:
			var pot := IK.plant(_rng)
			pot.scale = Vector3.ONE * 0.6
			pot.position = at + inward * 0.25 + Vector3(0, -0.54, 0)
			_nav_region.add_child(pot)
	else:
		PropFactory.add_box(_nav_region, dir * 1.0 + Vector3(0, 0.1, 0) + inward * 0.06, NP.SNOW, at + inward * 0.09 + Vector3(0, -0.4, 0))
		if _rng.randf() < 0.6:
			IK.candle(_nav_region, at + inward * 0.25 + Vector3(0, -0.54, 0))


func _hearth(p: Vector2, size: float = 1.0) -> void:
	var fp := Vector3(p.x, 0, p.y)
	var stone := Color("a59a8a") if _green else NP.STONE_COLD
	PropFactory.add_box(_nav_region, Vector3(2.2, 2.6, 0.9) * Vector3(size, 1, 1), stone, fp + Vector3(0, 1.3, 0))
	for row in 6:
		for k in 4:
			PropFactory.add_box(_nav_region, Vector3(0.5 * size, 0.38, 0.06), stone.darkened(_rng.randf_range(-0.05, 0.15)),
				fp + Vector3((-0.75 + k * 0.5 + (0.25 if row % 2 else 0.0)) * size, 0.22 + row * 0.42, 0.46))
	PropFactory.add_box(_nav_region, Vector3(1.3 * size, 1.0, 0.5), Color("120d0a"), fp + Vector3(0, 0.6, 0.27))
	PropFactory.add_box(_nav_region, Vector3(2.5 * size, 0.2, 1.15), _trim, fp + Vector3(0, 1.6, 0.12))
	PropFactory.add_box(_nav_region, Vector3(2.4 * size, 0.22, 1.1), stone.darkened(0.2), fp + Vector3(0, 2.6, 0.05))
	# Things on the mantel: a pot, candles.
	PropFactory.add_cylinder(_nav_region, 0.12, 0.1, 0.22, Color("8a5a3a"), fp + Vector3(-0.6 * size, 1.82, 0.2), 8)
	IK.candle(_nav_region, fp + Vector3(0.5 * size, 1.7, 0.2))
	PropFactory.add_box(_nav_region, Vector3(1.6 * size, 0.04, 0.9), Color("1a1410"), fp + Vector3(0, 0.03, 0.95))
	PropFactory.add_box_collider(_nav_region, Vector3(2.2 * size, 2, 1.3), fp + Vector3(0, 1, 0.2))
	_reserved.append([Vector2(p.x, p.y + 0.4), 1.7 * size])
	_fire(fp + Vector3(0, 0.25, 0.35), 1.3 * size)


func _lanterns(points: Array) -> void:
	for lp: Vector3 in points:
		PropFactory.add_box(_nav_region, Vector3(0.03, 3.6 - lp.y, 0.03), NP.IRON, Vector3(lp.x, (3.6 + lp.y) * 0.5, lp.z))
		PropFactory.add_box(_nav_region, Vector3(0.26, 0.32, 0.26), NP.IRON, lp)
		PropFactory.add_box(_nav_region, Vector3(0.2, 0.24, 0.28), Color("ffc46a"), lp, Vector3.ZERO, 1.8)
		var l := _light(lp, Color(1.0, 0.88, 0.7), 1.3, 9.0)
		_flicker(l, 1.3)


## Places a prop against the far wall (z = back) or the left wall (x = left).
func _back(node: Node3D, x: float, depth: float = 0.6, reserve: float = 1.2) -> Node3D:
	return _place(node, Vector2(x, -_half.y + depth), 0.0, reserve)


func _left(node: Node3D, z: float, depth: float = 0.6, reserve: float = 1.2) -> Node3D:
	return _place(node, Vector2(-_half.x + depth, z), 90.0, reserve)


## Hangs a wall decoration on the back wall (x) or the left wall (z).
func _hang_back(node: Node3D, x: float, y: float) -> void:
	node.position = Vector3(x, y, -_half.y + 0.06)
	_nav_region.add_child(node)


func _hang_left(node: Node3D, z: float, y: float) -> void:
	node.position = Vector3(-_half.x + 0.06, y, z)
	node.rotation_degrees.y = 90.0
	_nav_region.add_child(node)


## Puts a node on a free spot (away from walls), if there is one.
func _somewhere(node: Node3D, margin: float, reserve: float, rot := -1.0) -> bool:
	var spot: Variant = _free_spot(1.2, margin)
	if spot == null:
		node.free()
		return false
	_place(node, spot, _rng.randf() * 360.0 if rot < 0.0 else rot, reserve)
	return true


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
			"sacks":
				node = IK.sacks(_rng)
			"chest":
				node = IK.chest()
			"plant":
				node = IK.plant(_rng)
			_:
				node = NP.create_wood_pile(false)
		_place(node, p, _rng.randf() * 360.0, 0.9)


## A rug in the middle of the room in the house's colours.
func _centre_rug(at: Vector2, size: Vector2) -> void:
	var fields := [Color("8a3a2a"), Color("2f4a6a"), Color("4a6a3a"), Color("7a5a2a")] if _green \
		else [Color("6a2f2f"), Color("2f3f5a"), Color("5a4a3a"), Color("3f4a3a")]
	var f: Color = fields[_rng.randi() % fields.size()]
	_place(IK.rug(size, f, Color("d8c8a0") if _green else Color("c9b48a"), _rng.randf() < 0.5), at, 0.0, 0.0)


# -----------------------------------------------------------------------------
# Interiors
# -----------------------------------------------------------------------------

func _counter_for_keeper() -> void:
	# The shopkeeper stands behind a counter (the first villager of the place).
	if area.npcs.is_empty():
		return
	var keeper: Vector2 = area.npcs[0]["position"]
	var c := NP.create_counter(3.2)
	# Things on the counter: a ledger, a scale and a candle.
	PropFactory.add_box(c, Vector3(0.4, 0.05, 0.3), Color("6a3a2a"), Vector3(-0.9, 1.13, 0), Vector3(0, 12, 0))
	PropFactory.add_box(c, Vector3(0.36, 0.02, 0.26), Color("f2ead8"), Vector3(-0.9, 1.16, 0), Vector3(0, 12, 0))
	PropFactory.add_cylinder(c, 0.03, 0.03, 0.4, IK.BRASS, Vector3(0.9, 1.3, 0), 6)
	PropFactory.add_box(c, Vector3(0.5, 0.03, 0.03), IK.BRASS, Vector3(0.9, 1.5, 0))
	for s: float in [-1.0, 1.0]:
		PropFactory.add_cylinder(c, 0.1, 0.08, 0.04, IK.BRASS, Vector3(0.9 + s * 0.24, 1.38, 0), 8)
	IK.candle(c, Vector3(0.2, 1.1, -0.1))
	_place(c, keeper + Vector2(0, 1.1), 0.0, 0.0)
	_reserved.append([keeper + Vector2(0, 1.1), 1.8])


func _weapons() -> void:
	_hearth(Vector2(_half.x - 2.2, -_half.y + 0.5))
	_counter_for_keeper()
	_back(NP.create_weapon_rack(), -_half.x + 2.0)
	_back(NP.create_weapon_rack(), -_half.x + 4.8)
	_left(NP.create_weapon_rack(), 0.2)
	_left(IK.shelf(_rng, "tools", 1.6), 2.8, 0.4)
	for k in 3:
		var shield := NP.create_wall_shield([Color("2f5a8a"), Color("8a2f2f"), Color("3a6a3a")][(k + _rng.randi()) % 3])
		_hang_back(shield, -_half.x + 2.0 + k * 1.4, 2.95)
	_hang_left(NP.create_wall_shield(Color("c9a24a")), -2.2, 2.9)
	_centre_rug(Vector2(-1.5, 1.0), Vector2(3.0, 2.0))
	_place(IK.display_table(_rng, "weapons", Color("6a2f2f") if not _green else Color("2f4a6a")), Vector2(-2.6, 1.0), 8.0, 1.4)
	var barrel := PropFactory.create_barrel()
	PropFactory.add_cylinder_collider(barrel, 0.4, 1.0, Vector3(0, 0.5, 0))
	Kit.sword(barrel, Vector3(0.1, 1.1, 0), Vector3(0, 0, 12))
	Kit.sword(barrel, Vector3(-0.1, 1.1, 0.05), Vector3(0, 40, -10))
	Kit.axe(barrel, Vector3(0, 1.0, -0.12), Vector3(0, 70, 8))
	_somewhere(barrel, 0.9, 0.8)
	_place(NP.create_anvil(), Vector2(_half.x - 1.8, 0.8), 30.0, 0.9)
	_scatter(["crate", "chest", "barrel"], 3)
	_lanterns([Vector3(-2.0, 2.6, -0.8), Vector3(2.4, 2.6, 1.6)])
	_motes(Color(1.0, 0.9, 0.75, 0.4), 20)


func _armour() -> void:
	_hearth(Vector2(_half.x - 2.2, -_half.y + 0.5))
	_counter_for_keeper()
	var metals := [NP.STEEL, Color("b08a50"), Color("6f7a5a"), Color("9fb8d0")]
	for k in 3:
		_place(NP.create_armor_stand(metals[(k + _rng.randi()) % 4]), Vector2(-_half.x + 1.4 + k * 1.5, -_half.y + 1.0), 0.0, 1.0)
	_place(Kit.armour_stand(NP.STEEL, Color("2f5a8a") if _green else Color("8a2f2f")), Vector2(-_half.x + 1.0, 0.4), 90.0, 1.0)
	_left(IK.shelf(_rng, "cloth", 1.7), 2.6, 0.4)
	for k3 in 3:
		var shield := NP.create_wall_shield([Color("2f5a8a"), Color("8a2f2f"), Color("c9a24a"), Color("3a6a3a")][(k3 + 1) % 4])
		_hang_left(shield, -_half.y + 2.2 + k3 * 1.5, 2.8)
	_centre_rug(Vector2(-1.0, 1.2), Vector2(3.2, 2.0))
	_place(IK.display_table(_rng, "armour", Color("3f4a5a")), Vector2(-1.8, 1.4), -6.0, 1.4)
	_scatter(["crate", "chest", "sacks"], 3)
	_lanterns([Vector3(-2.0, 2.6, -0.8), Vector3(2.4, 2.6, 1.6)])
	_motes(Color(1.0, 0.9, 0.75, 0.4), 20)


func _alchemist() -> void:
	_counter_for_keeper()
	_back(NP.create_potion_shelf(_rng), -_half.x + 1.6)
	_back(IK.shelf(_rng, "jars", 1.8), -_half.x + 3.9, 0.4)
	_left(NP.create_potion_shelf(_rng), 1.0)
	_left(IK.shelf(_rng, "potions", 1.6), 3.2, 0.4)
	var cx := _half.x - 2.4
	var cauldron := NP.create_cauldron()
	_place(cauldron, Vector2(cx, -1.2), 0.0, 1.3)
	var glow := _light(Vector3(cx, 1.4, -1.2), Color(0.45, 1.0, 0.55), 1.4, 6.0)
	_flicker(glow, 1.4)
	var bubbles := CPUParticles3D.new()
	bubbles.position = Vector3(cx, 1.05, -1.2)
	bubbles.amount = 12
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
	add_child(Kit._steam(Vector3(cx, 1.3, -1.2), Color(0.75, 1.0, 0.8, 0.4)))
	var herbs := IK.hanging_bunches(_rng, _half.x * 1.2, [Color("5a8a3a"), Color("8a6a3a"), Color("6a3a7a"), Color("9a9a4a")])
	herbs.position = Vector3(-_half.x * 0.2, 3.2, -_half.y + 1.6)
	_nav_region.add_child(herbs)
	_centre_rug(Vector2(-1.5, 1.4), Vector2(2.6, 1.8))
	_place(IK.display_table(_rng, "potions", Color("4a3a6a")), Vector2(-2.4, 1.6), 4.0, 1.4)
	if _green:
		_scatter(["plant", "sacks", "crate"], 3)
	else:
		_scatter(["sacks", "crate", "barrel"], 3)
	_lanterns([Vector3(-2.5, 2.6, 0.5)])
	_motes(Color(0.6, 1.0, 0.7, 0.45), 26)


func _inn() -> void:
	_hearth(Vector2(-_half.x + 2.6, -_half.y + 0.5), 1.25)
	_counter_for_keeper()
	for k in 4:
		var barrel := PropFactory.create_barrel()
		barrel.scale = Vector3.ONE * 1.3
		_place(barrel, Vector2(_half.x - 1.0, -_half.y + 1.0 + k * 1.0), 0.0, 0.0)
	PropFactory.add_box_collider(_nav_region, Vector3(1.2, 1.2, 4.2), Vector3(_half.x - 1.0, 0.6, -_half.y + 2.5))
	_back(IK.shelf(_rng, "food" if _green else "jars", 2.0), 1.2, 0.4)
	# Tables with chairs or stools.
	var spots := [Vector2(-2.8, 1.4), Vector2(0.2, 2.6), Vector2(-4.2, -1.6)]
	var things := ["tea", "mugs", "food", "cards"]
	for i in spots.size():
		var p: Vector2 = spots[i]
		if not _is_free(p, 0.6):
			continue
		if _green or i > 0:
			_place(IK.table(_rng, things[(i + _rng.randi()) % things.size()], i % 2 == 0), p, _rng.randf() * 40.0, 1.2)
			for c in 3:
				var a := c * TAU / 3.0 + 0.3
				var seat: Node3D = IK.chair() if _green else IK.stool(NP.TIMBER.lightened(0.2))
				seat.position = Vector3(p.x + cos(a) * 0.95, 0, p.y + sin(a) * 0.95)
				seat.rotation.y = -a - PI * 0.5
				_nav_region.add_child(seat)
		else:
			_place(NP.create_long_table(3.6), p, 0.0, 1.8)
	if not area.npcs.is_empty():
		var bar: Vector2 = area.npcs[0]["position"] + Vector2(0, 1.9)
		for k2 in 3:
			var st := IK.stool()
			st.position = Vector3(bar.x - 1.0 + k2 * 1.0, 0, bar.y + 0.3)
			_nav_region.add_child(st)
	if _green:
		_hang_left(IK.antlers(), -1.0, 2.8)
		_centre_rug(Vector2(-1.2, 1.8), Vector2(3.6, 2.4))
	else:
		_hang_back(IK.antlers(), -1.0, 2.9)
		for k3 in 2:
			_hang_back(NP.create_wall_shield([Color("8a2f2f"), Color("2f5a8a")][k3]), 1.6 + k3 * 2.2, 2.7)
		_place(IK.pelt(Color("8a6a4a")), Vector2(-1.4, 1.8), 20.0, 0.0)
	_scatter(["barrel", "crate"], 2)
	_lanterns([Vector3(-2.5, 2.6, 1.6), Vector3(2.6, 2.6, 2.4)])
	_motes(Color(1.0, 0.85, 0.6, 0.45), 26)


func _smithy() -> void:
	var forge := NP.create_forge()
	_place(forge, Vector2(-_half.x + 3.2, -_half.y + 1.0), 0.0, 2.4)
	_fire(Vector3(-_half.x + 3.2, 1.1, -_half.y + 1.0), 1.4)
	add_child(Kit.sparks(Vector3(-_half.x + 3.0, 1.2, -_half.y + 3.2)))
	_counter_for_keeper()
	_place(NP.create_anvil(), Vector2(-_half.x + 3.0, -_half.y + 3.2), 15.0, 0.9)
	var quench := PropFactory.create_barrel()
	quench.scale = Vector3(1.4, 0.8, 1.4)
	_place(quench, Vector2(-_half.x + 1.2, -_half.y + 3.4), 0.0, 0.8)
	PropFactory.add_cylinder_collider(quench, 0.5, 1.0, Vector3(0, 0.5, 0))
	_left(NP.create_weapon_rack(), 2.5)
	_back(IK.shelf(_rng, "tools", 1.8), _half.x - 2.0, 0.4)
	for k in 5:
		PropFactory.add_box(_nav_region, Vector3(0.8, 0.12, 0.2), Color("8a9098"), Vector3(_half.x - 3.6, 0.08 + k * 0.12, -_half.y + 1.4 + (k % 2) * 0.1))
	_hang_back(NP.create_wall_shield(Color("8a2f2f")), 0.2, 2.8)
	_place(IK.display_table(_rng, "weapons", Color("3f3a36")), Vector2(-1.6, 1.8), 0.0, 1.4)
	_scatter(["crate", "wood", "barrel"], 3)
	_lanterns([Vector3(1.5, 2.6, 0.5)])
	_motes(Color(1.0, 0.55, 0.25, 0.55), 30)


func _hall() -> void:
	var h := _half
	# A row of carved pillars on the far side (pillars on the near side would
	# hide the hall).
	for k in 4:
		var p := Vector2(-(h.x - 3.0), -h.y + 2.5 + k * 3.0)
		PropFactory.add_cylinder(_nav_region, 0.32, 0.38, 4.0, NP.TIMBER, Vector3(p.x, 2.0, p.y), 8)
		PropFactory.add_cylinder(_nav_region, 0.45, 0.45, 0.3, NP.TIMBER_DARK, Vector3(p.x, 3.85, p.y), 8)
		for b in 3:
			PropFactory.add_cylinder(_nav_region, 0.4, 0.4, 0.06, NP.GOLD.darkened(0.3), Vector3(p.x, 0.8 + b * 1.2, p.y), 8)
		PropFactory.add_cylinder_collider(_nav_region, 0.45, 2.0, Vector3(p.x, 1.0, p.y))
		_reserved.append([p, 0.9])
	# Long fire pit in the middle.
	PropFactory.add_box(_nav_region, Vector3(1.6, 0.3, 5.0), NP.STONE_COLD_DARK, Vector3(0, 0.15, 0.5))
	PropFactory.add_box(_nav_region, Vector3(1.0, 0.1, 4.4), Color("ff6a2a"), Vector3(0, 0.33, 0.5), Vector3.ZERO, 2.2)
	PropFactory.add_box_collider(_nav_region, Vector3(1.8, 1.0, 5.2), Vector3(0, 0.5, 0.5))
	_reserved.append([Vector2(0, 0.5), 1.4])
	for z: float in [-1.2, 2.2]:
		_fire(Vector3(0, 0.4, z), 1.0)
	# The throne on its dais at the far end, banners behind it.
	_place(NP.create_throne(), Vector2(0, -h.y + 1.6), 0.0, 2.2)
	for sx2: float in [-1.0, 1.0]:
		PropFactory.add_box(_nav_region, Vector3(1.0, 2.6, 0.05), Color("2f5a8a"), Vector3(sx2 * 2.6, 2.3, -h.y + 0.05))
		PropFactory.add_prism(_nav_region, Vector3(1.0, 0.4, 0.05), Color("2f5a8a"), Vector3(sx2 * 2.6, 0.8, -h.y + 0.05), Vector3(0, 0, 180))
		PropFactory.add_box(_nav_region, Vector3(0.36, 0.36, 0.06), NP.GOLD, Vector3(sx2 * 2.6, 2.7, -h.y + 0.09), Vector3(0, 0, 45))
		IK.candle(_nav_region, Vector3(sx2 * 1.4, 0.0, -h.y + 0.8), 0.9)
	for k2 in 4:
		_hang_left(NP.create_wall_shield([Color("2f5a8a"), Color("8a2f2f"), Color("c9a24a"), Color("3a6a3a")][k2]), -h.y + 2.0 + k2 * 2.6, 2.6)
	_place(NP.create_long_table(3.6), Vector2(-h.x + 2.0, 2.0), 90.0, 0.0)
	_place(IK.rug(Vector2(3.0, 6.0), Color("5a2a2a"), Color("c9a24a"), false), Vector2(0, -h.y + 5.0), 0.0, 0.0)
	_place(IK.pelt(Color("d8d2c4")), Vector2(-2.6, -h.y + 3.0), 30.0, 0.0)
	_place(IK.chest(NP.TIMBER), Vector2(h.x - 1.4, -h.y + 1.0), 0.0, 1.0)
	_lanterns([Vector3(-3, 3.0, -2)])
	_motes(Color(1.0, 0.8, 0.5, 0.45), 36)


func _hunter() -> void:
	_hearth(Vector2(-_half.x + 2.2, -_half.y + 0.5))
	_hang_back(IK.antlers(), 1.2, 2.9)
	_hang_back(IK.bow_rack(_rng), -_half.x + 5.2, 1.9)
	_hang_left(IK.pelt(Color("8a6a4a"), true), 0.5, 2.0)
	_hang_left(IK.pelt(Color("d8d2c4"), true), 3.0, 2.1)
	_place(IK.pelt(Color("5a4a3a")), Vector2(-0.8, 0.8), 15.0, 0.0)
	var meat := IK.hanging_bunches(_rng, 3.0, [Color("8a3a2a"), Color("a0503a"), Color("6a4a2a")])
	meat.position = Vector3(_half.x - 3.0, 3.1, -_half.y + 1.4)
	_nav_region.add_child(meat)
	_place(IK.table(_rng, "food", false), Vector2(_half.x - 2.6, -0.6), 0.0, 1.2)
	_place(IK.stool(), Vector2(_half.x - 2.6, 0.4), 0.0, 0.0)
	_place(NP.create_bed(), Vector2(_half.x - 1.4, -_half.y + 1.6), 0.0, 1.4)
	_place(IK.display_table(_rng, "furs", Color("5a4a3a")), Vector2(-_half.x + 1.4, 2.4), 90.0, 1.2)
	_scatter(["wood", "chest", "sacks"], 3)
	_lanterns([Vector3(0, 2.6, 0)])
	_motes(Color(1.0, 0.9, 0.7, 0.4), 18)


func _study() -> void:
	_back(IK.shelf(_rng, "books", 1.8), -_half.x + 1.4, 0.4)
	_back(IK.shelf(_rng, "books", 1.8), -_half.x + 3.4, 0.4)
	_left(IK.shelf(_rng, "books", 1.8), 1.0, 0.4)
	_left(IK.shelf(_rng, "jars", 1.6), 3.0, 0.4)
	_hearth(Vector2(_half.x - 2.2, -_half.y + 0.5))
	_place(IK.desk(_rng), Vector2(-0.6, -1.2), 0.0, 1.3)
	_place(IK.chair(), Vector2(-0.6, -2.0), 180.0, 0.0)
	_place(IK.globe(), Vector2(1.6, -1.6), 0.0, 0.7)
	_centre_rug(Vector2(-0.4, 0.6), Vector2(3.4, 2.2))
	# Rune stones that glow softly, and piles of books and scrolls.
	for k in 3:
		var st := Node3D.new()
		PropFactory.add_box(st, Vector3(0.5, 0.7, 0.25), Color("6a6470"), Vector3(0, 0.35, 0))
		var r := PropFactory.add_box(st, Vector3(0.2, 0.2, 0.03), Color("8fd0ff"), Vector3(0, 0.45, 0.14), Vector3(0, 0, 45), 1.4)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_place(st, Vector2(_half.x - 1.2, 1.0 + k * 0.8), -90.0 + _rng.randf_range(-15, 15), 0.6)
	for k2 in 2:
		var pile := Node3D.new()
		for b in _rng.randi_range(3, 6):
			PropFactory.add_box(pile, Vector3(0.36, 0.08, 0.26), [Color("7a2f2f"), Color("2f4a7a"), Color("3f6a3a"), Color("6a4a2a")][b % 4],
				Vector3(0, 0.04 + b * 0.08, 0), Vector3(0, _rng.randf_range(-20, 20), 0))
		_somewhere(pile, 0.6, 0.5)
	_scatter(["chest", "crate"], 2)
	_lanterns([Vector3(-0.6, 2.6, -0.4)])
	_motes(Color(0.8, 0.9, 1.0, 0.4), 22)


func _home() -> void:
	_hearth(Vector2(-_half.x + 2.2, -_half.y + 0.5))
	_place(NP.create_bed(), Vector2(_half.x - 1.6, -_half.y + 1.6), 0.0, 1.4)
	_place(IK.chest(), Vector2(_half.x - 1.6, -_half.y + 3.4), 0.0, 0.9)
	_back(IK.shelf(_rng, "food", 1.6), 0.4, 0.4)
	var tp := Vector2(-0.6, 0.6)
	_place(IK.table(_rng, "tea", false), tp, 0.0, 1.3)
	for s: float in [-1.0, 1.0]:
		var ch := IK.chair()
		ch.position = Vector3(tp.x + s * 0.95, 0, tp.y)
		ch.rotation_degrees.y = -s * 90.0
		_nav_region.add_child(ch)
	if _green:
		_place(IK.rug(Vector2(2.6, 1.8), Color("8a3a2a"), Color("d8c8a0")), tp, 0.0, 0.0)
		_scatter(["plant", "barrel", "sacks"], 3)
	else:
		_place(IK.pelt(Color("8a6a4a")), tp + Vector2(0, 0.2), 0.0, 0.0)
		_scatter(["wood", "barrel", "sacks"], 3)
	# A loom in the corner.
	var loom := Node3D.new()
	for sx: float in [-1.0, 1.0]:
		PropFactory.add_box(loom, Vector3(0.08, 1.6, 0.6), IK.WOOD, Vector3(sx * 0.6, 0.8, 0))
	PropFactory.add_box(loom, Vector3(1.3, 0.08, 0.08), IK.WOOD, Vector3(0, 1.5, 0))
	PropFactory.add_box(loom, Vector3(1.1, 0.9, 0.02), [Color("c0392b"), Color("2f6fb0"), Color("d8c8a0")][_rng.randi() % 3], Vector3(0, 1.0, 0))
	PropFactory.add_box_collider(loom, Vector3(1.3, 1.6, 0.6), Vector3(0, 0.8, 0))
	_left(loom, 2.6, 0.5, 1.0)
	_lanterns([Vector3(0, 2.6, 0)])
	_motes(Color(1.0, 0.9, 0.7, 0.4), 18)
