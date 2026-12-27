extends "res://scripts/world/area_builder.gd"
## Dungeons and indoor combat places: rooms and halls cut out of solid rock
## on a 1 m grid. Themes (each with its own floor, walls, light and props):
##   gruve      mine: timber frames, rails, ore
##   tempel     temple: pillars, violet rune lines, braziers
##   isgrotte   ice cave: ice spires, blue light
##   leir       goblin camp in a burrow: tents, torches, crates, totems
##   hule       wolf cave: bones, straw dens, torches
##   skyggehule the dark cave of Skyggenes skog: violet glow, bones
##   ruin       ruined halls: broken columns, statues, coffins, green ghost light
##   arena      an arena hall (phase 9.5): sand, pillars, braziers, banners
##   rotkammer  a root chamber under the forest: roots, moss, green light
##   lavagrotte Askelandet (phase 10): black basalt, lava pools, orange glow
##   obsidian   Obsidiantårnet: black glass walls, red-violet runes and fire
##
## area.layout:
##   rooms:   [{id, c: centre, s: size, kind}]   kind: "storage", "ore",
##            "camp", "nest", "boss", "hidden", "hall", "shrine", "tents",
##            "den", "crypt", "statues", "roots", "ice", "lava" (decoration)
##   halls:   [[from, to, width]]                 walkable corridors
##   secrets: [{id, at, axis ("x" = hall runs east-west, "z" = north-south),
##            w, hidden: [room ids], text}]
##            A cracked wall across a hall. Behind it the hidden rooms are
##            covered by darkness until the wall is opened (saved flag
##            "secret_<area>_<id>"); then the navmesh is baked again.
##   rails:   [[from, to]] mine rails       lights: [Vector2] lantern spots
##
## Walls on the near side (south and east of the floor, towards the camera)
## are low so they never hide the hero; the far walls are tall.

const GroundPainter := preload("res://scripts/world/ground_painter.gd")
const NP := preload("res://scripts/world/nordic_props.gd")
const SecretWall := preload("res://scripts/world/secret_wall.gd")

const CELL := 1.0
const WALL_TALL := 2.8
const WALL_LOW := 0.75

const THEMES := {
	"gruve": {
		"env": ["0a0806", "b0a088", 1.05, "1a140e", 0.0, "ffe0b8", 0.6],
		"floor": ["7a6852", "70604c", "84705a"], "wall": "6a5a4a", "wall_top": "4a3f34",
		"light": "ffb060", "glow": "ffb070", "dark": "050403",
	},
	"tempel": {
		"env": ["06050a", "a49cb8", 1.0, "140c20", 0.0, "e6dcf6", 0.55],
		"floor": ["6a6678", "625e70", "767084"], "wall": "6e6884", "wall_top": "4a4262",
		"light": "b070ff", "glow": "c070ff", "dark": "040306",
	},
	"isgrotte": {
		"env": ["060a12", "7a96b8", 0.85, "1a2838", 0.0, "a8ccef", 0.45],
		"floor": ["5e7a96", "56718c", "6884a0"], "wall": "3e5a78", "wall_top": "a8c8e0",
		"light": "9fe0ff", "glow": "9fe0ff", "dark": "04060a",
	},
	"leir": {
		"env": ["0a0705", "b8a890", 1.05, "1c140c", 0.0, "ffe0b8", 0.55],
		"floor": ["6a5a44", "5f503c", "736248"], "wall": "5a4836", "wall_top": "3a2c20",
		"light": "ffb060", "glow": "ffb060", "dark": "050302",
	},
	"hule": {
		"env": ["07080a", "8a8c94", 1.0, "1a1c22", 0.0, "c8d4e6", 0.5],
		"floor": ["5e5248", "554a40", "665a4e"], "wall": "4e443c", "wall_top": "3a322c",
		"light": "ffb060", "glow": "8fd0ff", "dark": "040304",
	},
	"skyggehule": {
		"env": ["06050a", "9a90c8", 1.25, "141022", 0.0, "d0c0ff", 0.6],
		"floor": ["5a5468", "524c60", "625c74"], "wall": "4a4260", "wall_top": "2e5040",
		"light": "b48cff", "glow": "9a7dff", "dark": "030206",
	},
	"ruin": {
		"env": ["080a0a", "9aa8a0", 1.0, "141c1a", 0.0, "d8ffe8", 0.5],
		"floor": ["7a7668", "6e6a5c", "847f70"], "wall": "8a8474", "wall_top": "5a6a4a",
		"light": "9fe8c8", "glow": "7affc8", "dark": "040505",
	},
	"arena": {
		"env": ["0c0a08", "b4aca0", 1.05, "1e1812", 0.0, "fff2e2", 0.62],
		"floor": ["8e8270", "857a68", "978a76"], "wall": "7a6e60", "wall_top": "4e443a",
		"light": "ffcf90", "glow": "ffd890", "dark": "060504",
	},
	"rotkammer": {
		"env": ["050a06", "7a9a80", 1.05, "122016", 0.0, "d0ffd8", 0.5],
		"floor": ["3e4a2e", "36422a", "465434"], "wall": "4a3a28", "wall_top": "3a6b33",
		"light": "7dffb0", "glow": "9affc0", "dark": "030503",
	},
	"lavagrotte": {
		"env": ["0a0504", "c08a70", 1.05, "2a120a", 0.0, "ffb080", 0.55],
		"floor": ["6a5c56", "62544e", "726460"], "wall": "4e4440", "wall_top": "6a3a2a",
		"light": "ff7a2a", "glow": "ff6a1a", "dark": "050202",
	},
	"obsidian": {
		"env": ["070509", "a08aa8", 1.0, "1a0c18", 0.0, "ffb0c0", 0.5],
		"floor": ["5c5666", "544e5e", "645e70"], "wall": "3e3848", "wall_top": "6a3a52",
		"light": "ff5a7a", "glow": "ff4a6a", "dark": "030204",
	},
}

## How the floor of each theme is painted (world_ground.gdshader).
const FLOORS := {
	"gruve": {"land_kind": 1, "land_scale": 1.0},
	"tempel": {"land_kind": 2, "land_scale": 0.95, "patch_amount": 0.15},
	"isgrotte": {"land_kind": 5, "land_scale": 0.55, "land_line": Color("bfe6fa"), "sparkle": 0.5},
	"leir": {"land_kind": 0}, "hule": {"land_kind": 0},
	"skyggehule": {"land_kind": 5, "land_scale": 0.7},
	"ruin": {"land_kind": 2, "land_scale": 1.0, "patch_color": Color("5c6a48"), "patch_amount": 0.6},
	"arena": {"land_kind": 0}, "rotkammer": {"land_kind": 0, "patch_color": Color("5a7a38"), "patch_amount": 0.6},
	"lavagrotte": {"land_kind": 5, "land_scale": 0.75},
	"obsidian": {"land_kind": 2, "land_scale": 0.9, "patch_amount": 0.1},
}

var _theme: Dictionary
var _cols := 0
var _rows := 0
var _walk: PackedByteArray
var _secret_nodes: Array[Node3D] = []
## flag -> {"rects": [Rect2], "nodes": [Node3D]} for walls not yet opened.
var _hidden := {}


func build(area_data: Resource) -> void:
	_begin(area_data)
	_theme = THEMES.get(str(area.theme), THEMES["gruve"])
	var e: Array = _theme["env"]
	_environment(Color(e[0]), Color(e[1]), float(e[2]), Color(e[3]), float(e[4]), Color(e[5]), float(e[6]))
	_grid()
	_floor_and_walls()
	_decorate()
	_lights()
	_motes(Color(_theme["glow"]).lightened(0.3), 24)
	if str(area.theme) in ["lavagrotte", "obsidian"]:
		_ash_over_snow(self)
	_finish()


## Like area_builder's, but the secret walls are added after mesh merging
## (they must stay separate so they can open).
func _finish() -> void:
	for sg: Dictionary in area.signs:
		_place(PropFactory.create_signpost(str(sg["text"])), sg["position"], float(sg.get("rot", 0.0)), 0.7)
	_build_bounds()
	PropFactory.merge_static_meshes(_nav_region)
	_secrets()
	_bake_navigation()


## Bakes the navmesh again (after a secret wall has opened).
func rebake() -> void:
	_nav_region.bake_navigation_mesh(false)


# -----------------------------------------------------------------------------
# Grid
# -----------------------------------------------------------------------------

func _grid() -> void:
	_cols = int(ceil(area.size.x / CELL))
	_rows = int(ceil(area.size.y / CELL))
	_walk = PackedByteArray()
	_walk.resize(_cols * _rows)
	for z in _rows:
		for x in _cols:
			_walk[z * _cols + x] = 1 if is_walkable(_cell_center(x, z)) else 0


func _cell_center(x: int, z: int) -> Vector2:
	return Vector2(-_half.x + (x + 0.5) * CELL, -_half.y + (z + 0.5) * CELL)


func _w(x: int, z: int) -> bool:
	if x < 0 or z < 0 or x >= _cols or z >= _rows:
		return false
	return _walk[z * _cols + x] == 1


## True if the point is inside a room or a hall.
func is_walkable(p: Vector2) -> bool:
	for r: Dictionary in area.layout.get("rooms", []):
		var c: Vector2 = r["c"]
		var s: Vector2 = r["s"]
		if absf(p.x - c.x) <= s.x * 0.5 and absf(p.y - c.y) <= s.y * 0.5:
			return true
	for h: Array in area.layout.get("halls", []):
		var a: Vector2 = h[0]
		var b: Vector2 = h[1]
		var half_w := float(h[2]) * 0.5
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
		var q := a + ab * t
		# Square ends: measure along and across the hall separately.
		var d := (p - q)
		if absf(ab.x) >= absf(ab.y):
			if absf(d.y) <= half_w and p.x >= minf(a.x, b.x) - half_w and p.x <= maxf(a.x, b.x) + half_w:
				return true
		else:
			if absf(d.x) <= half_w and p.y >= minf(a.y, b.y) - half_w and p.y <= maxf(a.y, b.y) + half_w:
				return true
	return false


# -----------------------------------------------------------------------------
# Floor, walls and solid rock
# -----------------------------------------------------------------------------

func _floor_and_walls() -> void:
	# Darkness under everything (seen between the walls).
	PropFactory.add_box(self, Vector3(area.size.x + 40, 0.1, area.size.y + 40), Color(_theme["dark"]), Vector3(0, -0.08, 0))
	_ground_collider()
	var floors: Array = _theme["floor"]
	var wall := Color(_theme["wall"])
	var top := Color(_theme["wall_top"])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for z in _rows:
		var zc := -_half.y + (z + 0.5) * CELL
		# Floor runs.
		var x := 0
		while x < _cols:
			if not _w(x, z):
				x += 1
				continue
			var start := x
			while x < _cols and _w(x, z):
				x += 1
			var length := (x - start) * CELL
			var cx := -_half.x + start * CELL + length * 0.5
			_floor_quad(st, cx, zc, length)
		# Solid rock runs (colliders) and visible wall runs.
		x = 0
		while x < _cols:
			if _w(x, z):
				x += 1
				continue
			var s2 := x
			while x < _cols and not _w(x, z):
				x += 1
			var len2 := (x - s2) * CELL
			PropFactory.add_box_collider(_nav_region, Vector3(len2, 3.0, CELL),
				Vector3(-_half.x + s2 * CELL + len2 * 0.5, 1.5, zc))
		x = 0
		while x < _cols:
			var kind := _wall_kind(x, z)
			if kind == 0:
				x += 1
				continue
			var s3 := x
			while x < _cols and _wall_kind(x, z) == kind:
				x += 1
			var len3 := (x - s3) * CELL
			var h := WALL_TALL if kind == 2 else WALL_LOW
			var p := Vector3(-_half.x + s3 * CELL + len3 * 0.5, h * 0.5, zc)
			PropFactory.add_box(_nav_region, Vector3(len3, h, CELL), wall.darkened(_rng.randf_range(0.0, 0.12)), p)
			PropFactory.add_box(_nav_region, Vector3(len3 + 0.02, 0.08, CELL + 0.02), top, p + Vector3(0, h * 0.5, 0))
	# Phase 12: one painted floor (cobbles, slabs, trodden earth, cracked ice)
	# instead of coloured rows.
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "Floor"
	floor_mesh.mesh = st.commit()
	var fa := Color(floors[1])
	var fb := Color(floors[2])
	var look := {"land_a": fa.darkened(0.14), "land_b": fb.lightened(0.06), "land_line": fa.darkened(0.42),
		"patch_color": Color(_theme.get("patch", floors[0])), "patch_amount": 0.4}
	look.merge(FLOORS.get(str(area.theme), {}), true)
	floor_mesh.material_override = GroundPainter.material(look)
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mesh)
	# Craggy rocks along the tall walls.
	for i in int(area.size.x * area.size.y / 30.0):
		var cx2 := _rng.randi_range(0, _cols - 1)
		var cz2 := _rng.randi_range(0, _rows - 1)
		if _wall_kind(cx2, cz2) != 2:
			continue
		var c := _cell_center(cx2, cz2)
		match str(area.theme):
			"leir":
				# Sharpened palisade stakes on top of the earth walls.
				var hgt := _rng.randf_range(0.8, 1.4)
				PropFactory.add_cylinder(_nav_region, 0.12, 0.15, hgt, Color("6b4a2e"), Vector3(c.x, WALL_TALL + hgt * 0.5, c.y), 6)
				PropFactory.add_cylinder(_nav_region, 0.0, 0.12, 0.3, Color("5a3d24"), Vector3(c.x, WALL_TALL + hgt + 0.15, c.y), 6)
			"isgrotte":
				PropFactory.add_cylinder(_nav_region, 0.0, _rng.randf_range(0.25, 0.45), _rng.randf_range(0.8, 1.6), NP.ICE,
					Vector3(c.x, WALL_TALL + 0.5, c.y), 5, Vector3.ZERO, 0.3)
			"rotkammer":
				PropFactory.add_sphere(_nav_region, _rng.randf_range(0.5, 0.9), Color("3a6b33"), Vector3(c.x, WALL_TALL, c.y), Vector3(1.3, 0.6, 1.2), 8)
			_:
				var rock := PropFactory.create_rock(_rng, _rng.randf_range(0.6, 1.2), false)
				rock.position = Vector3(c.x, WALL_TALL - 0.4, c.y)
				_nav_region.add_child(rock)


func _floor_quad(st: SurfaceTool, cx: float, cz: float, length: float) -> void:
	var a := Vector3(cx - length * 0.5, 0.03, cz - CELL * 0.5)
	var b := Vector3(cx + length * 0.5, 0.03, cz + CELL * 0.5)
	for v: Vector3 in [a, Vector3(b.x, a.y, a.z), b, a, b, Vector3(a.x, a.y, b.z)]:
		st.add_vertex(v)


## 0 = floor or deep rock, 1 = low wall (near side), 2 = tall wall.
func _wall_kind(x: int, z: int) -> int:
	if _w(x, z):
		return 0
	var near := _w(x, z - 1) or _w(x - 1, z) or _w(x - 1, z - 1)
	var far := _w(x, z + 1) or _w(x + 1, z) or _w(x + 1, z + 1) or _w(x - 1, z + 1) or _w(x + 1, z - 1)
	if far:
		return 2
	if near:
		return 1
	return 0


# -----------------------------------------------------------------------------
# Decoration
# -----------------------------------------------------------------------------

func _decorate() -> void:
	for r: Dictionary in area.layout.get("rooms", []):
		_room_props(r)
	match str(area.theme):
		"gruve":
			_mine_halls()
		"tempel", "obsidian":
			_temple_halls()
		"lavagrotte":
			_temple_halls()
		"leir":
			_hall_props(func() -> Node3D: return NP.create_torch_post(), 6.0)
		"ruin":
			_hall_props(func() -> Node3D: return _broken_column(), 5.0)
		"rotkammer":
			_hall_props(func() -> Node3D: return _root_arch(), 4.0)


func _room_props(r: Dictionary) -> void:
	var c: Vector2 = r["c"]
	var s: Vector2 = r["s"]
	var kind := str(r.get("kind", ""))
	var count := int(s.x * s.y / 14.0)
	for i in count:
		var spot: Variant = _edge_spot(c, s)
		if spot == null:
			continue
		var p: Vector2 = spot
		var node: Node3D = _room_prop(kind, i)
		if node == null:
			continue
		_place(node, p, _rng.randf() * 360.0, 0.9)


## A free spot near the walls of a room (props stay off the paths).
func _edge_spot(c: Vector2, s: Vector2) -> Variant:
	for i in 20:
		var side := _rng.randi() % 4
		var p := c
		match side:
			0: p += Vector2(_rng.randf_range(-s.x * 0.45, s.x * 0.45), -s.y * 0.5 + 0.9)
			1: p += Vector2(_rng.randf_range(-s.x * 0.45, s.x * 0.45), s.y * 0.5 - 0.9)
			2: p += Vector2(-s.x * 0.5 + 0.9, _rng.randf_range(-s.y * 0.45, s.y * 0.45))
			3: p += Vector2(s.x * 0.5 - 0.9, _rng.randf_range(-s.y * 0.45, s.y * 0.45))
		if not is_walkable(p) or not _is_free(p, 1.0) or _near_hall_mouth(p):
			continue
		return p
	return null


## Keeps hall openings clear.
func _near_hall_mouth(p: Vector2) -> bool:
	for h: Array in area.layout.get("halls", []):
		for end: Vector2 in [h[0], h[1]]:
			if p.distance_to(end) < float(h[2]) * 0.5 + 1.6:
				return true
	return false


func _room_prop(kind: String, i: int) -> Node3D:
	var theme := str(area.theme)
	match kind:
		"storage":
			return PropFactory.create_crate(_rng.randf_range(0.6, 0.9)) if i % 3 != 0 else PropFactory.create_barrel()
		"ore", "hidden":
			return _crystals(Color(_theme["glow"]) if kind == "ore" else Color("ffe08a"))
		"nest":
			return _web() if i % 2 == 0 else _bones()
		"camp":
			return NP.create_wood_pile(false) if i % 3 == 0 else PropFactory.create_crate(0.7)
		"shrine":
			return _brazier() if i % 2 == 0 else NP.without_snow(NP.create_statue())
		"tents":
			return _tent() if i % 3 != 2 else PropFactory.create_storage_pile(_rng)
		"den":
			return _straw_den() if i % 2 == 0 else _bones()
		"crypt":
			return _coffin() if i % 2 == 0 else _rubble_pile()
		"statues":
			return NP.without_snow(NP.create_statue()) if i % 2 == 0 else _broken_column()
		"roots":
			return _root_arch() if i % 2 == 0 else _glow_mushrooms()
		"ice":
			return _ice_spire() if i % 3 != 2 else _crystals(Color(_theme["glow"]))
		"lava":
			return _lava_pool() if i % 2 == 0 else _crystals(Color(_theme["glow"]))
	if kind == "arena":
		match i % 4:
			0: return _pillar()
			1: return _brazier()
			2: return NP.create_banner_pole(Color("8a1e14") if i % 8 < 4 else Color("c9a24a"))
			_: return PropFactory.create_crate(0.7) if i % 8 < 4 else PropFactory.create_barrel()
	if kind == "boss":
		match theme:
			"leir": return _totem() if i % 3 == 0 else _bones()
			"ruin", "tempel", "obsidian": return _brazier() if i % 2 == 0 else _broken_column()
			"lavagrotte": return _lava_pool() if i % 2 == 0 else _brazier()
			"rotkammer": return _standing_stone() if i % 2 == 0 else _glow_mushrooms()
			"isgrotte": return _ice_spire()
			_: return _bones()
	match theme:
		"leir": return PropFactory.create_crate(0.7) if i % 2 == 0 else NP.create_wood_pile(false)
		"hule", "skyggehule": return PropFactory.create_rock(_rng, _rng.randf_range(0.5, 0.9), true) if i % 2 == 0 else _bones()
		"ruin": return _broken_column() if i % 2 == 0 else _rubble_pile()
		"rotkammer": return _root_arch() if i % 2 == 0 else _glow_mushrooms()
		"isgrotte": return _ice_spire() if i % 2 == 0 else _crystals(Color(_theme["glow"]))
	if theme == "gruve":
		return PropFactory.create_rock(_rng, _rng.randf_range(0.4, 0.8), true) if i % 2 == 0 else PropFactory.create_crate(0.6)
	if theme == "tempel" or theme == "obsidian":
		return _pillar() if i % 2 == 0 else _rubble_pile()
	if theme == "lavagrotte":
		return PropFactory.create_rock(_rng, _rng.randf_range(0.5, 0.9), true) if i % 3 == 0 else (_lava_pool() if i % 3 == 1 else _crystals(Color(_theme["glow"])))
	return _crystals(Color(_theme["glow"]))


func _crystals(color: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "Crystals"
	for k in _rng.randi_range(3, 5):
		var h := _rng.randf_range(0.4, 1.1)
		PropFactory.add_prism(n, Vector3(0.22, h, 0.22), color, Vector3(_rng.randf_range(-0.35, 0.35), h * 0.4, _rng.randf_range(-0.35, 0.35)),
			Vector3(_rng.randf_range(-25, 25), 0, _rng.randf_range(-25, 25)), 1.1)
	return n


func _web() -> Node3D:
	var n := Node3D.new()
	for k in 6:
		var a := k * PI / 6.0
		PropFactory.add_box(n, Vector3(1.6, 0.02, 0.02), Color("d8d4cc"), Vector3(0, 1.2, 0), Vector3(0, 0, rad_to_deg(a)))
	for r in [0.3, 0.55, 0.8]:
		PropFactory.add_cylinder(n, r, r, 0.02, Color("cfcac0"), Vector3(0, 1.2, 0), 8, Vector3(90, 0, 0))
	return n


func _bones() -> Node3D:
	var n := Node3D.new()
	for k in _rng.randi_range(3, 6):
		PropFactory.add_cylinder(n, 0.035, 0.035, _rng.randf_range(0.3, 0.55), Color("ddd5c2"),
			Vector3(_rng.randf_range(-0.4, 0.4), 0.04, _rng.randf_range(-0.4, 0.4)), 6, Vector3(90, _rng.randf() * 180.0, 0))
	PropFactory.add_sphere(n, 0.12, Color("e6dfcc"), Vector3(0.1, 0.1, 0.1), Vector3(1, 0.9, 1.1), 8)
	return n


func _brazier() -> Node3D:
	var n := NP.create_brazier()
	return n


func _pillar() -> Node3D:
	var n := Node3D.new()
	PropFactory.add_box(n, Vector3(1.0, 0.3, 1.0), Color("6a6284"), Vector3(0, 0.15, 0))
	PropFactory.add_box(n, Vector3(0.7, 2.6, 0.7), Color("5a5274"), Vector3(0, 1.6, 0))
	PropFactory.add_box(n, Vector3(0.8, 0.1, 0.8), NP.GOLD, Vector3(0, 1.2, 0))
	PropFactory.add_box_collider(n, Vector3(0.9, 2.8, 0.9), Vector3(0, 1.4, 0))
	return n


func _rubble_pile() -> Node3D:
	var n := Node3D.new()
	for k in _rng.randi_range(2, 4):
		var s := _rng.randf_range(0.2, 0.45)
		PropFactory.add_box(n, Vector3(s * 1.4, s, s), Color("6a6284").darkened(_rng.randf_range(0.0, 0.2)),
			Vector3(_rng.randf_range(-0.5, 0.5), s * 0.5, _rng.randf_range(-0.5, 0.5)), Vector3(0, _rng.randf() * 90.0, 0))
	return n


## A prop every `spacing` metres along both sides of every hall.
func _hall_props(make: Callable, spacing: float) -> void:
	for h: Array in area.layout.get("halls", []):
		var a: Vector2 = h[0]
		var b: Vector2 = h[1]
		var w := float(h[2])
		var length := a.distance_to(b)
		if length < spacing:
			continue
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		var n := int(length / spacing)
		for k in range(1, n + 1):
			var p := a + dir * (k * length / float(n + 1))
			var s := 1.0 if k % 2 == 0 else -1.0
			var q := p + side * s * (w * 0.5 - 0.35)
			if not _is_free(q, 0.3):
				continue
			var node: Node3D = make.call()
			_place(node, q, _rng.randf() * 360.0, 0.5)


func _tent() -> Node3D:
	var tent := Node3D.new()
	var colors := [Color("8a6a4a"), Color("6a5a3a"), Color("7a4a3a")]
	PropFactory.add_prism(tent, Vector3(2.0, 1.6, 2.2), colors[_rng.randi() % 3], Vector3(0, 0.8, 0))
	PropFactory.add_box(tent, Vector3(0.6, 0.9, 0.05), Color("2a1a10"), Vector3(0, 0.45, 1.11))
	PropFactory.add_cylinder(tent, 0.05, 0.05, 2.0, Color("4a3424"), Vector3(0, 1.0, 0), 5)
	PropFactory.add_box_collider(tent, Vector3(2.0, 1.6, 2.2), Vector3(0, 0.8, 0))
	return tent


func _totem() -> Node3D:
	var totem := Node3D.new()
	PropFactory.add_cylinder(totem, 0.22, 0.26, 3.0, Color("5a3d24"), Vector3(0, 1.5, 0), 7)
	for k in 3:
		PropFactory.add_sphere(totem, 0.28, [Color("e8e0cc"), Color("8a2f2f"), Color("4a7a3a")][k], Vector3(0, 1.1 + k * 0.75, 0.18), Vector3(1, 0.9, 0.6), 7)
	PropFactory.add_box(totem, Vector3(1.3, 0.12, 0.12), Color("5a3d24"), Vector3(0, 2.8, 0))
	PropFactory.add_cylinder_collider(totem, 0.35, 2.0, Vector3(0, 1.0, 0))
	return totem


func _straw_den() -> Node3D:
	var n := Node3D.new()
	PropFactory.add_cylinder(n, 0.9, 1.0, 0.18, Color("a08a50"), Vector3(0, 0.09, 0), 10)
	PropFactory.add_cylinder(n, 0.55, 0.7, 0.1, Color("6e5a34"), Vector3(0, 0.17, 0), 10)
	for k in 4:
		PropFactory.add_cylinder(n, 0.03, 0.03, 0.4, Color("ddd5c2"), Vector3(_rng.randf_range(-0.8, 0.8), 0.06, _rng.randf_range(-0.8, 0.8)), 5, Vector3(90, _rng.randf() * 180.0, 0))
	return n


func _coffin() -> Node3D:
	var n := Node3D.new()
	var stone := Color(_theme["wall"]).darkened(0.1)
	PropFactory.add_box(n, Vector3(0.9, 0.6, 2.0), stone, Vector3(0, 0.3, 0))
	PropFactory.add_box(n, Vector3(1.0, 0.12, 2.1), stone.lightened(0.1), Vector3(0.12, 0.66, 0.1), Vector3(0, 8, 0))
	PropFactory.add_box(n, Vector3(0.12, 0.02, 0.8), Color(_theme["glow"]), Vector3(0.12, 0.73, 0.1), Vector3(0, 8, 0), 1.2)
	PropFactory.add_box_collider(n, Vector3(1.0, 0.8, 2.1), Vector3(0, 0.4, 0))
	return n


func _broken_column() -> Node3D:
	var n := Node3D.new()
	var stone := Color(_theme["wall"]).lightened(0.05)
	var hgt := _rng.randf_range(0.8, 2.4)
	PropFactory.add_box(n, Vector3(1.0, 0.3, 1.0), stone.darkened(0.15), Vector3(0, 0.15, 0))
	PropFactory.add_cylinder(n, 0.34, 0.38, hgt, stone, Vector3(0, 0.3 + hgt * 0.5, 0), 9)
	PropFactory.add_box(n, Vector3(0.5, 0.35, 0.4), stone.darkened(0.1), Vector3(0.7, 0.18, 0.4), Vector3(0, 30, 12))
	PropFactory.add_box(n, Vector3(0.4, 0.05, 0.3), Color(_theme["wall_top"]), Vector3(0, 0.32 + hgt, 0))
	PropFactory.add_cylinder_collider(n, 0.5, 2.0, Vector3(0, 1.0, 0))
	return n


func _root_arch() -> Node3D:
	var n := Node3D.new()
	var bark := Color("4a3424")
	for k in 3:
		var a := _rng.randf_range(-0.6, 0.6)
		PropFactory.add_cylinder(n, 0.06, 0.16, 2.2, bark.darkened(k * 0.1), Vector3(_rng.randf_range(-0.4, 0.4), 0.9, _rng.randf_range(-0.4, 0.4)), 6,
			Vector3(_rng.randf_range(-35, 35), 0, rad_to_deg(a)))
	PropFactory.add_sphere(n, 0.35, Color(_theme["wall_top"]), Vector3(0, 0.15, 0), Vector3(1.4, 0.4, 1.2), 8)
	PropFactory.add_cylinder_collider(n, 0.45, 1.5, Vector3(0, 0.75, 0))
	return n


func _glow_mushrooms() -> Node3D:
	var n := Node3D.new()
	for m in 3:
		var o := Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3))
		var mh := _rng.randf_range(0.15, 0.35)
		PropFactory.add_cylinder(n, 0.03, 0.04, mh, Color("e8e0cc"), Vector3(0, mh * 0.5, 0) + o, 6)
		PropFactory.add_sphere(n, 0.11, Color(_theme["glow"]), Vector3(0, mh, 0) + o, Vector3(1, 0.55, 1), 8, 1.5)
	return n


func _standing_stone() -> Node3D:
	var n := Node3D.new()
	var sh := _rng.randf_range(1.3, 2.1)
	PropFactory.add_box(n, Vector3(0.55, sh, 0.4), Color("8f9a8c"), Vector3(0, sh * 0.5, 0), Vector3(_rng.randf_range(-6, 6), 0, _rng.randf_range(-6, 6)))
	PropFactory.add_box(n, Vector3(0.58, 0.18, 0.43), Color("4f7a3e"), Vector3(0, sh * 0.85, 0))
	PropFactory.add_box(n, Vector3(0.1, 0.5, 0.02), Color("7dffb0"), Vector3(0, sh * 0.5, 0.21), Vector3.ZERO, 1.4)
	PropFactory.add_box_collider(n, Vector3(0.6, 2, 0.5), Vector3(0, 1, 0))
	return n


func _ice_spire() -> Node3D:
	var n := Node3D.new()
	for k in _rng.randi_range(2, 4):
		var h := _rng.randf_range(0.9, 2.2)
		PropFactory.add_cylinder(n, 0.0, _rng.randf_range(0.2, 0.35), h, NP.ICE, Vector3(_rng.randf_range(-0.35, 0.35), h * 0.5, _rng.randf_range(-0.35, 0.35)), 5,
			Vector3(_rng.randf_range(-12, 12), 0, _rng.randf_range(-12, 12)), 0.4)
	PropFactory.add_cylinder_collider(n, 0.5, 1.8, Vector3(0, 0.9, 0))
	return n


## Mine: timber frames along the halls and rails.
func _mine_halls() -> void:
	for h: Array in area.layout.get("halls", []):
		var a: Vector2 = h[0]
		var b: Vector2 = h[1]
		var w := float(h[2])
		var length := a.distance_to(b)
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		var n := int(length / 5.0)
		for k in range(1, n + 1):
			var p := a + dir * (k * length / float(n + 1))
			for s: float in [-1.0, 1.0]:
				var q := p + side * s * (w * 0.5 - 0.2)
				PropFactory.add_box(_nav_region, Vector3(0.28, 2.6, 0.28), NP.TIMBER, Vector3(q.x, 1.3, q.y))
			var beam_rot := rad_to_deg(atan2(side.x, side.y))
			PropFactory.add_box(_nav_region, Vector3(0.3, 0.28, w), NP.TIMBER_DARK, Vector3(p.x, 2.6, p.y), Vector3(0, beam_rot, 0))
	for r: Array in area.layout.get("rails", []):
		var a2: Vector2 = r[0]
		var b2: Vector2 = r[1]
		var mid := (a2 + b2) * 0.5
		var d := b2 - a2
		var rot := rad_to_deg(atan2(d.x, d.y))
		var length2 := d.length()
		var side2 := Vector2(-d.normalized().y, d.normalized().x)
		for s2: float in [-0.45, 0.45]:
			var q2 := mid + side2 * s2
			PropFactory.add_box(_nav_region, Vector3(0.08, 0.06, length2), NP.IRON, Vector3(q2.x, 0.07, q2.y), Vector3(0, rot, 0))
		for k in int(length2 / 0.7):
			var q3 := a2 + d.normalized() * (k * 0.7 + 0.35)
			PropFactory.add_box(_nav_region, Vector3(1.3, 0.05, 0.18), NP.TIMBER_DARK, Vector3(q3.x, 0.04, q3.y), Vector3(0, rot, 0))


## Phase 10: a small pool of glowing lava in a black stone rim (blocks
## the way like a barrel would).
func _lava_pool() -> Node3D:
	var n := Node3D.new()
	n.name = "LavaPool"
	var r := _rng.randf_range(0.5, 0.9)
	PropFactory.add_cylinder(n, r + 0.25, r + 0.35, 0.12, Color("1a1210"), Vector3(0, 0.06, 0), 12)
	PropFactory.add_cylinder(n, r, r, 0.13, Color(_theme["glow"]), Vector3(0, 0.08, 0), 12, Vector3.ZERO, 2.4)
	for k in 3:
		var a := _rng.randf() * TAU
		PropFactory.add_sphere(n, _rng.randf_range(0.12, 0.22), Color("2a2220"), Vector3(cos(a) * (r + 0.2), 0.1, sin(a) * (r + 0.2)), Vector3(1.3, 0.7, 1.1), 6)
	PropFactory.add_cylinder_collider(n, r + 0.3, 0.6, Vector3(0, 0.3, 0))
	return n


## Temple: violet rune lines along the halls.
func _temple_halls() -> void:
	for h: Array in area.layout.get("halls", []):
		var a: Vector2 = h[0]
		var b: Vector2 = h[1]
		var d := b - a
		var mid := (a + b) * 0.5
		PropFactory.add_box(self, Vector3(0.12, 0.02, d.length()), Color(_theme["glow"]), Vector3(mid.x, 0.05, mid.y),
			Vector3(0, rad_to_deg(atan2(d.x, d.y)), 0), 0.8)


func _lights() -> void:
	var spots: Array = area.layout.get("lights", [])
	var color := Color(_theme["light"])
	for p: Vector2 in spots:
		var lamp := PropFactory.add_sphere(self, 0.15, color, Vector3(p.x, 2.2, p.y), Vector3(1, 1.3, 1), 8, 2.2)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The lamp glows in the theme's colour; its light is paler, so floors
		# and people keep colours of their own.
		var light := _light(Vector3(p.x, 2.0, p.y), color.lerp(Color("fff4e6"), 0.5), 1.7, 11.0)
		_flicker(light, 1.7)


# -----------------------------------------------------------------------------
# Secrets
# -----------------------------------------------------------------------------

func _secrets() -> void:
	for sc: Dictionary in area.layout.get("secrets", []):
		var flag := "secret_%s_%s" % [area.id, sc["id"]]
		if GameState.get_flag(flag):
			continue
		var cover := Node3D.new()
		cover.name = "Darkness_" + str(sc["id"])
		add_child(cover)
		for rid: String in sc.get("hidden", []):
			for r: Dictionary in area.layout.get("rooms", []):
				if str(r["id"]) == rid:
					var c: Vector2 = r["c"]
					var s: Vector2 = r["s"]
					PropFactory.add_box(cover, Vector3(s.x + 2.2, 0.2, s.y + 2.2), Color(_theme["wall_top"]).darkened(0.4),
						Vector3(c.x, WALL_TALL + 0.1, c.y))
		var rects: Array[Rect2] = []
		for rid: String in sc.get("hidden", []):
			for r: Dictionary in area.layout.get("rooms", []):
				if str(r["id"]) == rid:
					rects.append(Rect2(Vector2(r["c"]) - Vector2(r["s"]) * 0.5, r["s"]).grow(0.5))
		_hidden[flag] = {"rects": rects, "nodes": []}
		var wall := Node3D.new()
		wall.set_script(SecretWall)
		wall.name = "Secret_" + str(sc["id"])
		wall.call("setup", sc, flag, self, cover, Color(_theme["wall"]))
		var at: Vector2 = sc["at"]
		wall.position = Vector3(at.x, 0, at.y)
		wall.rotation_degrees.y = 90.0 if str(sc.get("axis", "z")) == "x" else 0.0
		_nav_region.add_child(wall)
		_secret_nodes.append(wall)


## Called by area_scene for each circle, chest and item: things inside a room
## behind an unopened secret wall stay out of sight until it opens.
func register_hidden(node: Node3D) -> void:
	var p := Vector2(node.position.x, node.position.z)
	for flag: String in _hidden:
		for rect: Rect2 in _hidden[flag]["rects"]:
			if rect.has_point(p):
				node.visible = false
				_hidden[flag]["nodes"].append(node)
				return


## Called by the secret wall when it opens.
func reveal(flag: String) -> void:
	var entry: Dictionary = _hidden.get(flag, {})
	for node: Node3D in entry.get("nodes", []):
		if is_instance_valid(node):
			node.visible = true
	_hidden.erase(flag)
