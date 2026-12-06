extends Node3D
## Builds the village of Greenvale at runtime.
##
## Layout data (houses, paths, props) lives in the constants below so the
## village can be tweaked without touching the building code. After building,
## static meshes are merged for performance and a navigation mesh is baked
## from the colliders so tap-to-move can path around obstacles.

const PropFactory := preload("res://scripts/world/prop_factory.gd")
const Heartstone := preload("res://scripts/world/heartstone.gd")
const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const GrassShader := preload("res://assets/shaders/grass_ground.gdshader")
const Kit := preload("res://scripts/world/village_kit.gd")
const Foliage := preload("res://scripts/world/foliage.gd")
const WaterShader := preload("res://assets/shaders/water.gdshader")

## Half-size of the walkable village area (metres).
const PLAY_HALF_EXTENT := 23.0
const PLAZA_RADIUS := 5.5
const RANDOM_SEED := 20261205

## pos (x, z), rotation in degrees (0 = door faces +Z), size (width, depth, wall height).
## Phase 9: every house has its own style and extras (house_builder.gd).
const HOUSES := [
	{"pos": Vector2(-8.0, -8.0), "rot": 0.0, "size": Vector3(5.0, 4.5, 2.8), "wall": "f3e3c3", "roof": "c8553d", "shutter": "3d6e8f",
		"style": "timber", "icon": "sverd", "sign": "Torsteins våpen", "barrel": true},
	{"pos": Vector2(-15.5, -8.5), "rot": 0.0, "size": Vector3(4.5, 4.5, 2.6), "wall": "b8b0a2", "roof": "3f6fb5", "shutter": "b5462f",
		"style": "stone", "icon": "skjold", "sign": "Ragnas rustninger"},
	{"pos": Vector2(8.5, -9.0), "rot": 0.0, "size": Vector3(6.0, 5.0, 3.6), "wall": "f1dcb5", "roof": "d9822b", "shutter": "2f6b3a",
		"style": "jetty", "icon": "krus", "sign": "Den gylne kjelen", "balcony": true, "lit": 0.5},
	{"pos": Vector2(16.0, -9.0), "rot": 0.0, "size": Vector3(4.2, 4.2, 2.6), "wall": "c9bfae", "roof": "2f8f83", "shutter": "c8553d",
		"style": "stone", "icon": "flaske", "sign": "Livs urter", "barrel": true},
	{"pos": Vector2(8.5, 9.0), "rot": 180.0, "size": Vector3(5.0, 4.5, 2.8), "wall": "f3e6cf", "roof": "8e5bb5", "shutter": "d9822b",
		"style": "timber", "woodpile": true},
	{"pos": Vector2(-8.5, 9.0), "rot": 180.0, "size": Vector3(4.8, 4.8, 2.8), "wall": "efe2c8", "roof": "5c9e48", "shutter": "8e5bb5",
		"style": "timber", "dormer": true, "barrel": true},
	{"pos": Vector2(-16.0, 9.0), "rot": 180.0, "size": Vector3(4.2, 4.2, 2.6), "wall": "f0e4cc", "roof": "b04a3a", "shutter": "3f6fb5",
		"style": "jetty", "woodpile": true},
]

## Where the villagers stand (main.tscn): kept free of trees and props.
const NPC_SPOTS := [Vector2(2.8, 8.2), Vector2(3.3, 19.4), Vector2(12.2, 3.6), Vector2(-11.4, -3.2), Vector2(-5.0, 11.8),
	Vector2(-8.2, -3.9), Vector2(-15.0, -4.6), Vector2(7.9, -3.0), Vector2(-3.6, 15.2), Vector2(0.6, 9.6)]

const LAMP_POSITIONS := [
	Vector2(-2.1, 7.5), Vector2(2.1, -7.5), Vector2(7.5, 2.0), Vector2(-7.5, -2.0),
	Vector2(-2.1, 15.0), Vector2(2.1, -16.0), Vector2(15.0, 2.0), Vector2(-15.0, -2.0),
]

## Each path: [from (x, z), to (x, z), width].
var _paths: Array = []
## Areas kept clear of random scatter: [centre (x, z), radius].
var _blockers: Array = []
var _rng := RandomNumberGenerator.new()
var _water_material: ShaderMaterial

@onready var _nav_region: NavigationRegion3D = $NavRegion
@onready var _decor: Node3D = $Decor


func _ready() -> void:
	_rng.seed = RANDOM_SEED
	_water_material = ShaderMaterial.new()
	_water_material.shader = WaterShader

	_reserve_entrance_spots()
	_build_ground()
	_build_paths_and_plaza()
	_build_houses()
	_build_landmarks()
	_build_area_entrances()
	_build_decorations()
	_build_trees()
	_build_boundary()

	PropFactory.merge_static_meshes(_nav_region)
	_build_grass_and_flowers()
	_build_ambient_particles()
	_bake_navigation()


## Keeps trees and rocks away from the entrance circles of houses and dungeons.
func _reserve_entrance_spots() -> void:
	for p: Vector2 in NPC_SPOTS:
		_blockers.append([p, 1.4])
	for area: Resource in AreaRegistry.children_of(""):
		_blockers.append([area.entrance_position, 3.2])
		_blockers.append([area.return_position, 1.5])


## World position of the player's spawn point.
func get_player_spawn() -> Vector3:
	return Vector3(0.0, 0.0, 17.0)


# -----------------------------------------------------------------------------
# Ground, paths and plaza
# -----------------------------------------------------------------------------

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var plane := PlaneMesh.new()
	plane.size = Vector2(110, 110)
	ground.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = GrassShader
	ground.material_override = mat
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	# The ground collider lives under the nav region so it becomes walkable navmesh.
	PropFactory.add_box_collider(_nav_region, Vector3(120, 1, 120), Vector3(0, -0.5, 0))


func _add_path(from: Vector2, to: Vector2, width: float) -> void:
	_paths.append([from, to, width])
	var delta := to - from
	var length := delta.length()
	var mid := (from + to) * 0.5
	var rot_y := rad_to_deg(atan2(-delta.y, delta.x))
	# Phase 9: a worn dirt road. Darker bed, packed surface, and soft
	# irregular edges (overlapping discs) instead of a straight strip.
	PropFactory.add_box(_nav_region, Vector3(length + 0.3, 0.02, width + 0.2), Color("9c7e52"),
		Vector3(mid.x, 0.01, mid.y), Vector3(0, rot_y, 0))
	PropFactory.add_box(_nav_region, Vector3(length, 0.02, width - 0.1), Color("cfb07c"),
		Vector3(mid.x, 0.03, mid.y), Vector3(0, rot_y, 0))
	var dir := delta / length
	var side := Vector2(-dir.y, dir.x)
	var steps := int(length / 0.8)
	for i in steps + 1:
		var along := from + dir * (float(i) / maxf(1.0, steps) * length)
		for sd: float in [-1.0, 1.0]:
			var p := along + side * sd * (width * 0.5 + _rng.randf_range(-0.15, 0.1))
			var r := _rng.randf_range(0.3, 0.55)
			PropFactory.add_cylinder(_nav_region, r, r + 0.1, 0.02, Color("b99b6a"), Vector3(p.x, 0.014, p.y), 8)
	# Wheel ruts down the middle of the wide roads.
	if width >= 2.3:
		for sd: float in [-0.28, 0.28]:
			var k := 0.0
			while k < length - 1.0:
				var seg := _rng.randf_range(1.0, 2.6)
				var c := from + dir * (k + seg * 0.5) + side * sd * width
				PropFactory.add_box(_nav_region, Vector3(seg, 0.02, 0.16), Color("c3a473"),
					Vector3(c.x, 0.042, c.y), Vector3(0, rot_y, 0))
				k += seg + _rng.randf_range(0.6, 2.0)


func _build_paths_and_plaza() -> void:
	_add_path(Vector2(0, -26), Vector2(0, 26), 2.6)
	_add_path(Vector2(-18.2, 0), Vector2(19.0, 0), 2.4)
	for house: Dictionary in HOUSES:
		var pos: Vector2 = house["pos"]
		var size: Vector3 = house["size"]
		var facing := 1.0 if is_zero_approx(house["rot"]) else -1.0
		var door_z := pos.y + facing * (size.y * 0.5 + 0.4)
		_add_path(Vector2(pos.x, door_z), Vector2(pos.x, facing * -1.0), 1.5)

	# Plaza: round paved square with a darker border.
	PropFactory.add_cylinder(_nav_region, PLAZA_RADIUS + 0.35, PLAZA_RADIUS + 0.35, 0.05, Color("8c8279"), Vector3(0, 0.035, 0), 32)
	PropFactory.add_cylinder(_nav_region, PLAZA_RADIUS, PLAZA_RADIUS, 0.06, Color("c9bfae"), Vector3(0, 0.05, 0), 32)
	PropFactory.add_cylinder(_nav_region, 3.2, 3.2, 0.065, Color("b3a896"), Vector3(0, 0.06, 0), 24)
	_blockers.append([Vector2.ZERO, PLAZA_RADIUS + 0.5])


func _distance_to_paths(p: Vector2) -> float:
	var best := INF
	for path: Array in _paths:
		var a: Vector2 = path[0]
		var b: Vector2 = path[1]
		var closest := Geometry2D.get_closest_point_to_segment(p, a, b)
		best = minf(best, p.distance_to(closest) - float(path[2]) * 0.5)
	return best


func _is_clear(p: Vector2, margin: float) -> bool:
	if _distance_to_paths(p) < margin:
		return false
	for blocker: Array in _blockers:
		var c: Vector2 = blocker[0]
		if p.distance_to(c) < float(blocker[1]) + margin:
			return false
	return true


# -----------------------------------------------------------------------------
# Buildings and landmarks
# -----------------------------------------------------------------------------

func _place(node: Node3D, pos: Vector2, rot_deg: float = 0.0, block_radius: float = 0.0) -> Node3D:
	node.position = Vector3(pos.x, 0, pos.y)
	node.rotation_degrees.y = rot_deg
	_nav_region.add_child(node)
	if block_radius > 0.0:
		_blockers.append([pos, block_radius])
	return node


func _build_houses() -> void:
	for data: Dictionary in HOUSES:
		var size: Vector3 = data["size"]
		var options := {"shutter": Color(data["shutter"]), "style": data.get("style", "timber"),
			"balcony": data.get("balcony", false), "dormer": data.get("dormer", false),
			"woodpile": data.get("woodpile", false), "barrel": data.get("barrel", false),
			"lit": data.get("lit", 0.0), "sign_icon": data.get("icon", "")}
		if data.has("sign"):
			options["sign_text"] = data["sign"]
		var house := PropFactory.create_house(size.x, size.y, size.z, Color(data["wall"]), Color(data["roof"]), options)
		_place(house, data["pos"], data["rot"], Vector2(size.x, size.y).length() * 0.5 + 0.6)


func _build_landmarks() -> void:
	var heart := Node3D.new()
	heart.name = "Heartstone"
	heart.set_script(Heartstone)
	_place(heart, Vector2.ZERO)

	_place(PropFactory.create_well(), Vector2(-5.2, 4.6), 0.0, 1.6)
	# Phase 9: the stalls show what they sell: Livs drikker (east) and
	# Torsteins våpen (west).
	_place(Kit.potion_stall(_rng), Vector2(5.6, -3.7), 0.0, 1.8)
	_place(Kit.weapon_stall(_rng), Vector2(-5.6, -3.7), 0.0, 1.8)
	_place(Kit.armour_display(_rng), Vector2(-18.6, -5.0), 0.0, 1.6)
	_place(Kit.smithy(_rng), Vector2(-12.2, -4.75), 0.0, 1.9)
	_place(PropFactory.create_village_gate("GREENVALE"), Vector2(0, 21.5), 0.0, 0.0)
	_blockers.append([Vector2(-2.2, 21.5), 0.8])
	_blockers.append([Vector2(2.2, 21.5), 0.8])
	_place(PropFactory.create_pond(3.0, _water_material, _rng), Vector2(15.5, 15.0), 0.0, 4.0)
	_place(PropFactory.create_garden(_rng, Vector2(7.0, 5.0)), Vector2(-15.0, 16.5), 180.0, 4.6)
	_place(Kit.creek([Vector2(17.6, 17.4), Vector2(19.6, 19.6), Vector2(21.0, 22.6), Vector2(22.4, 27.0)], 1.1, _water_material, _rng), Vector2.ZERO)
	for p: Vector2 in [Vector2(19.6, 19.6), Vector2(21.0, 22.6)]:
		_blockers.append([p, 1.6])


func _build_decorations() -> void:
	for p: Vector2 in LAMP_POSITIONS:
		_place(Kit.lantern_post(), p, 0.0 if p.x < 0.0 else 180.0, 0.5)
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		_place(PropFactory.create_flower_planter(_rng), Vector2(cos(a), sin(a)) * 4.4, 0.0, 0.0)
	_place(PropFactory.create_bench(), Vector2(5.2, 5.0), -135.0, 1.0)
	_place(PropFactory.create_bench(), Vector2(-4.0, -6.9), 0.0, 1.0)
	_place(PropFactory.create_signpost("Everfall-skogen"), Vector2(-2.4, -15.8), 0.0, 0.6)
	_place(PropFactory.create_storage_pile(_rng), Vector2(-12.4, -7.3), -10.0, 1.2)
	_place(_create_anvil(), Vector2(-12.9, -2.4), 20.0, 0.8)
	_place(PropFactory.create_storage_pile(_rng), Vector2(11.8, 6.4), 190.0, 1.2)
	_place(PropFactory.create_storage_pile(_rng), Vector2(3.2, -5.6), 5.0, 1.2)
	# Phase 9: village life.
	_place(Kit.inn_table(_rng), Vector2(12.3, -4.9), 90.0, 1.2)
	_place(PropFactory.create_barrel(), Vector2(5.0, -6.0), 0.0, 0.5)
	_place(PropFactory.create_barrel(), Vector2(5.6, -6.2), 0.0, 0.5)
	_place(Kit.sacks(_rng), Vector2(3.9, -6.4), 0.0, 0.7)
	_place(Kit.cart(_rng, "hay"), Vector2(4.8, 13.4), 25.0, 1.5)
	_place(Kit.hay_bale(), Vector2(-10.0, 14.9), 10.0, 0.7)
	_place(Kit.hay_bale(), Vector2(-9.7, 16.0), 75.0, 0.7)
	# Back yards with fences, flower beds, wood and washing.
	_nav_region.add_child(Kit.picket_fence(Vector3(-10.4, 0, -10.9), Vector3(-10.4, 0, -13.6)))
	_nav_region.add_child(Kit.picket_fence(Vector3(-10.4, 0, -13.6), Vector3(-5.6, 0, -13.6)))
	_nav_region.add_child(Kit.picket_fence(Vector3(-5.6, 0, -13.6), Vector3(-5.6, 0, -10.9)))
	_place(Kit.laundry_line(_rng, 3.0), Vector2(-8.0, -12.4), 0.0, 1.8)
	_place(Kit.flower_bed(_rng, Vector2(2.6, 0.9)), Vector2(8.5, 12.4), 0.0, 1.6)
	_nav_region.add_child(Kit.picket_fence(Vector3(5.8, 0, 11.6), Vector3(5.8, 0, 13.6)))
	_nav_region.add_child(Kit.picket_fence(Vector3(5.8, 0, 13.6), Vector3(11.2, 0, 13.6)))
	_nav_region.add_child(Kit.picket_fence(Vector3(11.2, 0, 13.6), Vector3(11.2, 0, 11.6)))
	_blockers.append([Vector2(8.5, 12.6), 2.8])
	_blockers.append([Vector2(-8.0, -12.3), 2.8])
	_place(Kit.wood_stack(_rng, 1.8), Vector2(-11.6, 11.6), 90.0, 1.2)
	_place(Kit.stone_wall(_rng, 4.4), Vector2(16.0, -12.2), 0.0, 0.0)
	_blockers.append([Vector2(16.0, -12.2), 2.4])
	_place(Kit.cart(_rng, "barrels"), Vector2(19.2, -6.0), -70.0, 1.5)
	_place(Kit.flower_bed(_rng, Vector2(1.4, 1.4)), Vector2(-3.3, 5.4), 0.0, 1.0)
	_place(Kit.flower_bed(_rng, Vector2(1.4, 1.4)), Vector2(3.3, -9.6), 0.0, 1.0)

	# Bushes hugging the houses.
	for data: Dictionary in HOUSES:
		var pos: Vector2 = data["pos"]
		var size: Vector3 = data["size"]
		var facing := 1.0 if is_zero_approx(data["rot"]) else -1.0
		for sx: float in [-1.0, 1.0]:
			var p := pos + Vector2(sx * (size.x * 0.5 + 0.2), facing * (size.y * 0.5 + 0.55))
			_place(PropFactory.create_bush(_rng), p, _rng.randf() * 360.0)

	# Scattered rocks and bushes in open spaces.
	var placed := 0
	var attempts := 0
	while placed < 26 and attempts < 400:
		attempts += 1
		var p := Vector2(_rng.randf_range(-21, 21), _rng.randf_range(-21, 21))
		if not _is_clear(p, 1.4):
			continue
		if p.distance_to(Vector2(0, 17)) < 3.0 or p.distance_to(Vector2(2.6, 8.2)) < 2.5:
			continue
		if _rng.randf() < 0.45:
			_place(PropFactory.create_rock(_rng, _rng.randf_range(0.5, 1.1)), p, 0.0, 0.9)
		else:
			_place(PropFactory.create_bush(_rng, true), p, _rng.randf() * 360.0, 0.9)
		placed += 1


## The smith's anvil on a stump, with a glowing ember bucket.
func _create_anvil() -> Node3D:
	var anvil := Node3D.new()
	anvil.name = "Anvil"
	PropFactory.add_cylinder(anvil, 0.32, 0.38, 0.55, Color("6b4a2b"), Vector3(0, 0.275, 0), 10)
	PropFactory.add_box(anvil, Vector3(0.62, 0.16, 0.28), Color("3a3d42"), Vector3(0, 0.63, 0))
	PropFactory.add_box(anvil, Vector3(0.3, 0.14, 0.22), Color("3a3d42"), Vector3(0, 0.5, 0))
	PropFactory.add_box(anvil, Vector3(0.22, 0.1, 0.16), Color("4a4e55"), Vector3(0.38, 0.66, 0))
	PropFactory.add_cylinder(anvil, 0.2, 0.17, 0.32, Color("2e2a28"), Vector3(0.75, 0.16, 0.35), 10)
	PropFactory.add_sphere(anvil, 0.15, Color("ff7a2a"), Vector3(0.75, 0.32, 0.35), Vector3(1, 0.4, 1), 8, 2.5)
	PropFactory.add_box_collider(anvil, Vector3(0.8, 0.8, 0.8), Vector3(0, 0.4, 0))
	return anvil


func _build_trees() -> void:
	# Trees inside the village, in open spaces.
	var placed := 0
	var attempts := 0
	while placed < 34 and attempts < 600:
		attempts += 1
		var p := Vector2(_rng.randf_range(-21.5, 21.5), _rng.randf_range(-21.5, 21.5))
		if not _is_clear(p, 2.0):
			continue
		if p.distance_to(Vector2(0, 17)) < 3.5 or p.distance_to(Vector2(2.6, 8.2)) < 3.0:
			continue
		var tree := PropFactory.create_pine_tree(_rng) if _rng.randf() < 0.3 else PropFactory.create_round_tree(_rng)
		_place(tree, p, _rng.randf() * 360.0, 1.6)
		placed += 1

	# Dense forest ring that frames the village.
	for i in 150:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(PLAY_HALF_EXTENT + 1.5, PLAY_HALF_EXTENT + 12.0)
		var p := Vector2(cos(a), sin(a)) * r
		# Keep the square corners filled too.
		p = p.clamp(Vector2(-36, -36), Vector2(36, 36))
		if absf(p.x) < 2.0 and p.y < -PLAY_HALF_EXTENT:
			continue # leave the north road visible into the woods
		var tree := PropFactory.create_round_tree(_rng, true) if _rng.randf() < 0.45 else PropFactory.create_pine_tree(_rng)
		tree.scale = Vector3.ONE * _rng.randf_range(1.1, 1.5)
		_place(tree, p, _rng.randf() * 360.0)
	for i in 50:
		var p := Vector2(_rng.randf_range(-34, 34), _rng.randf_range(-34, 34))
		if maxf(absf(p.x), absf(p.y)) < PLAY_HALF_EXTENT + 1.0:
			continue
		var tree := PropFactory.create_pine_tree(_rng)
		tree.scale = Vector3.ONE * _rng.randf_range(1.1, 1.6)
		_place(tree, p, _rng.randf() * 360.0)


## Landmarks behind the entrance circles: the abandoned house (west), the
## wolves' cave (east) and the gate into the guardian's grove (north).
func _build_area_entrances() -> void:
	# Abandoned house: grey and worn, door facing the village (+X).
	var house := PropFactory.create_house(5.0, 4.2, 2.7, Color("a99f8b"), Color("5b4a3d"), {"shutter": Color("3b2f26"), "trim": Color("33261c")})
	_place(house, Vector2(-20.4, 0), 90.0, 3.4)
	_place(PropFactory.create_fence(Vector3(0, 0, 0), Vector3(0, 0, 2.2)), Vector2(-17.4, 2.6), 0.0)
	_place(PropFactory.create_storage_pile(_rng), Vector2(-18.0, -3.2), 30.0, 0.9)
	for k in 6:
		var p := Vector2(-17.6 + _rng.randf_range(-0.6, 0.6), _rng.randf_range(-2.8, 2.8))
		if absf(p.y) > 1.3:
			PropFactory.add_box(_nav_region, Vector3(0.7, 0.05, 0.12), Color("5c3d26"), Vector3(p.x, 0.04, p.y), Vector3(0, _rng.randf() * 180.0, 0))

	# Cave mouth: boulders piled into a dark arch facing west.
	var cave := Node3D.new()
	cave.name = "CaveMouth"
	PropFactory.add_sphere(cave, 1.0, Color("0b0907"), Vector3(-0.2, 0.9, 0), Vector3(0.6, 1.5, 1.6), 12)
	var rock_spots := [
		[Vector3(0.6, 0.0, -2.0), 2.4], [Vector3(0.6, 0.0, 2.0), 2.4], [Vector3(0.9, 1.6, -1.2), 1.9],
		[Vector3(0.9, 1.6, 1.2), 1.9], [Vector3(0.8, 2.4, 0.0), 2.2], [Vector3(1.6, 0.0, 0.0), 3.0],
		[Vector3(0.2, 0.0, -3.4), 1.6], [Vector3(0.2, 0.0, 3.4), 1.6], [Vector3(1.8, 1.2, -2.6), 2.2], [Vector3(1.8, 1.2, 2.6), 2.2],
	]
	for spot: Array in rock_spots:
		var rock := PropFactory.create_rock(_rng, spot[1], false)
		rock.position = spot[0]
		rock.rotation_degrees.y = _rng.randf() * 360.0
		cave.add_child(rock)
	for k in 2:  # torches and skulls flanking the mouth
		var z := -2.3 if k == 0 else 2.3
		PropFactory.add_cylinder(cave, 0.06, 0.08, 1.5, Color("4a2f1f"), Vector3(-1.2, 0.75, z), 6)
		PropFactory.add_sphere(cave, 0.16, Color("ff9a3c"), Vector3(-1.2, 1.6, z), Vector3(1, 1.5, 1), 8, 2.0)
		PropFactory.add_sphere(cave, 0.16, Color("e8e0cc"), Vector3(-1.0, 0.12, z * 0.75), Vector3(1, 0.85, 1), 8)
	PropFactory.add_box_collider(cave, Vector3(3.0, 4, 8.0), Vector3(1.3, 2, 0))
	_place(cave, Vector2(21.3, 0), 0.0, 4.0)

	# Grove gate: two weathered stone pillars with a rune lintel between old pines.
	var gate := Node3D.new()
	gate.name = "GroveGate"
	for sx: float in [-1.0, 1.0]:
		PropFactory.add_box(gate, Vector3(0.9, 0.4, 0.9), PropFactory.STONE_DARK, Vector3(sx * 2.0, 0.2, 0))
		PropFactory.add_box(gate, Vector3(0.65, 3.4, 0.65), Color("8f9a8c"), Vector3(sx * 2.0, 1.9, 0), Vector3(0, 0, sx * 2.0))
		PropFactory.add_box(gate, Vector3(0.7, 0.3, 0.7), Color("4f7a3e"), Vector3(sx * 2.0, 2.6, 0))
		PropFactory.add_box(gate, Vector3(0.08, 0.9, 0.02), Color("7dffb0"), Vector3(sx * 2.0, 1.7, 0.34), Vector3.ZERO, 1.4)
		PropFactory.add_box_collider(gate, Vector3(0.9, 3.6, 0.9), Vector3(sx * 2.0, 1.8, 0))
		var tree := PropFactory.create_pine_tree(_rng)
		tree.scale = Vector3.ONE * 1.9
		tree.position = Vector3(sx * 4.0, 0, -0.6)
		gate.add_child(tree)
	PropFactory.add_box(gate, Vector3(5.0, 0.5, 0.75), Color("7e887b"), Vector3(0, 3.75, 0), Vector3(0, 0, 2.5))
	for k in 5:
		PropFactory.add_box(gate, Vector3(0.22, 0.22, 0.02), Color("7dffb0"), Vector3(-1.2 + k * 0.6, 3.75, 0.39), Vector3(0, 0, 45), 1.4)
	_place(gate, Vector2(0, -21.6), 0.0, 0.0)
	_blockers.append([Vector2(-2.0, -21.6), 1.0])
	_blockers.append([Vector2(2.0, -21.6), 1.0])
	_blockers.append([Vector2(-4.0, -22.2), 1.2])
	_blockers.append([Vector2(4.0, -22.2), 1.2])


	# Phase 6: the trail into Ravnedalen (north-east): a timber gate with a
	# carved sign, torches and a worn path towards the village.
	var rd: Resource = AreaRegistry.find("ravnedalen")
	if rd != null:
		var at: Vector2 = rd.entrance_position
		var trail := Node3D.new()
		trail.name = "RavnedalGate"
		for sx: float in [-1.0, 1.0]:
			PropFactory.add_cylinder(trail, 0.16, 0.2, 3.2, PropFactory.WOOD_DARK, Vector3(sx * 1.9, 1.6, 0), 7)
			PropFactory.add_cylinder(trail, 0.0, 0.18, 0.4, PropFactory.WOOD_DARK, Vector3(sx * 1.9, 3.4, 0), 7)
			PropFactory.add_box_collider(trail, Vector3(0.5, 3.0, 0.5), Vector3(sx * 1.9, 1.5, 0))
			PropFactory.add_sphere(trail, 0.15, Color("ff9a3c"), Vector3(sx * 1.9, 2.8, 0.25), Vector3(1, 1.5, 1), 8, 2.0)
		PropFactory.add_box(trail, Vector3(4.4, 0.3, 0.3), PropFactory.WOOD, Vector3(0, 3.0, 0))
		var sign := Label3D.new()
		sign.text = "RAVNEDALEN"
		sign.font_size = 44
		sign.pixel_size = 0.008
		sign.outline_size = 8
		sign.modulate = Color("3a2414")
		sign.outline_modulate = Color("e9cf9a")
		PropFactory.add_box(trail, Vector3(2.6, 0.6, 0.1), PropFactory.WOOD_LIGHT, Vector3(0, 2.45, 0.1))
		sign.position = Vector3(0, 2.45, 0.17)
		trail.add_child(sign)
		# Facing the village centre.
		_place(trail, at + (at.normalized() * 1.2), rad_to_deg(atan2(-at.x, -at.y)), 0.0)
		_add_path(rd.return_position, rd.return_position.lerp(Vector2(4.5, -9.0), 0.55), 1.6)


func _build_boundary() -> void:
	# Invisible walls keep the player inside the village.
	var e := PLAY_HALF_EXTENT
	PropFactory.add_box_collider(_nav_region, Vector3(e * 2.0 + 2.0, 4, 1), Vector3(0, 2, -e - 0.5))
	PropFactory.add_box_collider(_nav_region, Vector3(e * 2.0 + 2.0, 4, 1), Vector3(0, 2, e + 0.5))
	PropFactory.add_box_collider(_nav_region, Vector3(1, 4, e * 2.0 + 2.0), Vector3(-e - 0.5, 2, 0))
	PropFactory.add_box_collider(_nav_region, Vector3(1, 4, e * 2.0 + 2.0), Vector3(e + 0.5, 2, 0))


# -----------------------------------------------------------------------------
# Grass, flowers, cobblestones (MultiMesh for performance)
# -----------------------------------------------------------------------------

func _make_multimesh(mesh: Mesh, transforms: Array[Transform3D], colors: Array[Color], node_name: String) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	mesh.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i].srgb_to_linear())
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_decor.add_child(mmi)


func _build_grass_and_flowers() -> void:
	# Phase 9: ground plants from foliage.gd (cheap instanced meshes that
	# sway in the wind): grass everywhere, tall grass by fences and the
	# forest edge, clover, wild flowers in patches, ferns and mushrooms
	# under the trees, pebbles and twigs.
	var keep := func(p: Vector2) -> bool: return _is_clear(p, 0.25)
	var keep_loose := func(p: Vector2) -> bool: return _is_clear(p, 0.05)
	var anywhere := func() -> Variant: return Vector2(_rng.randf_range(-31, 31), _rng.randf_range(-31, 31))
	var village := func() -> Variant: return Vector2(_rng.randf_range(-22, 22), _rng.randf_range(-22, 22))
	var grass: Array = []
	for i in 5200:
		var p: Vector2 = anywhere.call()
		if keep.call(p):
			grass.append(p)
	Foliage.scatter(_decor, "grass", grass, _rng, Foliage.GRASS_GREEN, Vector2(0.6, 1.1))
	# Path edges: a fringe of grass along both sides of every road.
	var fringe: Array = []
	for path: Array in _paths:
		var a: Vector2 = path[0]
		var b: Vector2 = path[1]
		var w: float = path[2]
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		for k in int(a.distance_to(b) / 0.35):
			for sd: float in [-1.0, 1.0]:
				var p := a + dir * (k * 0.35 + _rng.randf() * 0.3) + side * sd * (w * 0.5 + _rng.randf_range(0.0, 0.45))
				if p.length() > PLAZA_RADIUS + 0.4 and _rng.randf() < 0.75:
					fringe.append(p)
	Foliage.scatter(_decor, "grass", fringe, _rng, [Color("6dbb4e"), Color("86c95a"), Color("5aa640")], Vector2(0.7, 1.2))
	var tall: Array = []
	for i in 900:
		var a := _rng.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * _rng.randf_range(PLAY_HALF_EXTENT - 2.5, PLAY_HALF_EXTENT + 8.0)
		if keep.call(p):
			tall.append(p)
	Foliage.scatter(_decor, "tall_grass", tall, _rng, [Color("6aa848"), Color("7fb552"), Color("8fbf5a"), Color("5e9a40")], Vector2(0.8, 1.3))
	Foliage.scatter(_decor, "clover", Foliage.clumps(village, 70, Vector2i(6, 14), 0.9, _rng, keep_loose), _rng,
		[Color("4f9a3a"), Color("5fae45"), Color("468f3a")], Vector2(0.9, 1.5))
	Foliage.scatter(_decor, "flower", Foliage.clumps(village, 75, Vector2i(5, 11), 0.8, _rng, keep), _rng, Foliage.FLOWERS, Vector2(0.8, 1.2))
	Foliage.scatter(_decor, "tulip", Foliage.clumps(village, 22, Vector2i(4, 8), 0.5, _rng, keep), _rng,
		[Color("ff4d6d"), Color("ffd166"), Color("ff9f43"), Color("f8f4ff")], Vector2(0.9, 1.2))
	var edge := func() -> Variant:
		var a := _rng.randf() * TAU
		return Vector2(cos(a), sin(a)) * _rng.randf_range(PLAY_HALF_EXTENT - 1.5, PLAY_HALF_EXTENT + 6.0)
	Foliage.scatter(_decor, "fern", Foliage.clumps(edge, 60, Vector2i(2, 5), 1.0, _rng, keep), _rng,
		[Color("4c8f3a"), Color("5a9e44"), Color("3f7d32")], Vector2(0.8, 1.4))
	Foliage.scatter(_decor, "mushroom", Foliage.clumps(edge, 26, Vector2i(2, 5), 0.5, _rng, keep_loose), _rng, Foliage.MUSHROOMS, Vector2(0.7, 1.3))
	Foliage.scatter(_decor, "twig", Foliage.clumps(edge, 30, Vector2i(1, 2), 0.8, _rng, keep_loose), _rng, [Color.WHITE], Vector2(0.7, 1.2))
	var pebbles: Array = []
	for path: Array in _paths:
		var a: Vector2 = path[0]
		var b: Vector2 = path[1]
		var w: float = path[2]
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		for k in int(a.distance_to(b) / 1.1):
			var sd := -1.0 if _rng.randf() < 0.5 else 1.0
			pebbles.append(a + dir * (k * 1.1 + _rng.randf()) + side * sd * (w * 0.5 + _rng.randf_range(-0.1, 0.25)))
	Foliage.scatter(_decor, "pebble", pebbles, _rng, Foliage.PEBBLES, Vector2(0.8, 1.8))

	# Cobblestones sprinkled along every path and around the plaza.
	var cobble := CylinderMesh.new()
	cobble.top_radius = 0.2
	cobble.bottom_radius = 0.22
	cobble.height = 0.05
	cobble.radial_segments = 6
	cobble.rings = 1
	var cobble_xf: Array[Transform3D] = []
	var cobble_col: Array[Color] = []
	var stone_colors := [Color("b8afa2"), Color("a59c90"), Color("c9c0b2"), Color("968d82")]
	for path: Array in _paths:
		var a: Vector2 = path[0]
		var b: Vector2 = path[1]
		var width: float = path[2]
		var length := a.distance_to(b)
		var dir := (b - a) / length
		var side := Vector2(-dir.y, dir.x)
		var count := int(length * width * 0.9)
		for i in count:
			var p := a + dir * _rng.randf() * length + side * _rng.randf_range(-0.45, 0.45) * width
			if p.length() < PLAZA_RADIUS:
				continue
			var s := _rng.randf_range(0.7, 1.4)
			var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, 1, s * _rng.randf_range(0.7, 1.0)))
			cobble_xf.append(Transform3D(basis, Vector3(p.x, 0.045, p.y)))
			cobble_col.append(stone_colors[_rng.randi() % stone_colors.size()])
	for i in 140:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * (PLAZA_RADIUS - 0.3)
		if r < 2.5:
			continue
		var s := _rng.randf_range(0.9, 1.5)
		var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, 1, s))
		cobble_xf.append(Transform3D(basis, Vector3(cos(a) * r, 0.075, sin(a) * r)))
		cobble_col.append(stone_colors[_rng.randi() % stone_colors.size()].darkened(0.08))
	_make_multimesh(cobble, cobble_xf, cobble_col, "Cobblestones")


# -----------------------------------------------------------------------------
# Atmosphere
# -----------------------------------------------------------------------------

func _build_ambient_particles() -> void:
	# Floating magic motes drifting over the village.
	var motes := CPUParticles3D.new()
	motes.name = "MagicMotes"
	motes.amount = 70
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.position = Vector3(0, 1.6, 0)
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(22, 1.4, 22)
	motes.direction = Vector3.UP
	motes.spread = 180.0
	motes.gravity = Vector3(0, 0.05, 0)
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.25
	motes.scale_amount_min = 0.6
	motes.scale_amount_max = 1.3
	var mote_ramp := Gradient.new()
	mote_ramp.set_color(0, Color(1.0, 0.95, 0.6, 0.0))
	mote_ramp.add_point(0.5, Color(1.0, 0.95, 0.6, 0.9))
	mote_ramp.set_color(mote_ramp.get_point_count() - 1, Color(1.0, 0.95, 0.6, 0.0))
	motes.color_ramp = mote_ramp
	motes.mesh = Heartstone.create_glow_quad(0.16)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_decor.add_child(motes)

	# Gently falling leaves and petals ("Everfall").
	var leaves := CPUParticles3D.new()
	leaves.name = "FallingLeaves"
	leaves.amount = 40
	leaves.lifetime = 11.0
	leaves.preprocess = 11.0
	leaves.position = Vector3(0, 8, 0)
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = Vector3(22, 0.5, 22)
	leaves.direction = Vector3(1, -0.2, 0.3)
	leaves.spread = 30.0
	leaves.gravity = Vector3(0.25, -0.75, 0.15)
	leaves.initial_velocity_min = 0.2
	leaves.initial_velocity_max = 0.5
	leaves.angular_velocity_min = -120.0
	leaves.angular_velocity_max = 120.0
	leaves.angle_min = 0.0
	leaves.angle_max = 360.0
	leaves.scale_amount_min = 0.7
	leaves.scale_amount_max = 1.2
	var leaf_colors := Gradient.new()
	leaf_colors.set_color(0, Color("ffb4c8"))
	leaf_colors.add_point(0.4, Color("ffd166"))
	leaf_colors.add_point(0.7, Color("f08a24"))
	leaf_colors.set_color(leaf_colors.get_point_count() - 1, Color("ffffff"))
	leaves.color_initial_ramp = leaf_colors
	var leaf_mesh := QuadMesh.new()
	leaf_mesh.size = Vector2(0.18, 0.11)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	leaf_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	leaf_mat.vertex_color_use_as_albedo = true
	leaf_mesh.material = leaf_mat
	leaves.mesh = leaf_mesh
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_decor.add_child(leaves)


# -----------------------------------------------------------------------------
# Navigation
# -----------------------------------------------------------------------------

func _bake_navigation() -> void:
	var nav_mesh := NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_collision_mask = PropFactory.WORLD_LAYER
	nav_mesh.agent_radius = 0.5
	nav_mesh.agent_height = 1.75
	nav_mesh.agent_max_climb = 0.25
	nav_mesh.cell_size = 0.25
	nav_mesh.cell_height = 0.25
	nav_mesh.region_min_size = 4.0
	nav_mesh.filter_baking_aabb = AABB(Vector3(-PLAY_HALF_EXTENT, -1.0, -PLAY_HALF_EXTENT),
		Vector3(PLAY_HALF_EXTENT * 2.0, 4.0, PLAY_HALF_EXTENT * 2.0))
	_nav_region.navigation_mesh = nav_mesh
	_nav_region.bake_navigation_mesh(false)
