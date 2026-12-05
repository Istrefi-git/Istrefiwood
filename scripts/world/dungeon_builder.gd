extends "res://scripts/world/area_builder.gd"
## Dungeons (themes "gruve", "tempel", "isgrotte"): rooms and halls cut out
## of solid rock on a 1 m grid.
##
## area.layout:
##   rooms:   [{id, c: centre, s: size, kind}]   kind: "storage", "ore",
##            "camp", "nest", "boss", "hidden", "hall", "shrine" (decoration)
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
		"env": ["06050a", "9a8ac0", 1.0, "140c20", 0.0, "d0bcff", 0.55],
		"floor": ["625a74", "5a526c", "6a6280"], "wall": "6e6488", "wall_top": "4a4262",
		"light": "b070ff", "glow": "c070ff", "dark": "040306",
	},
	"isgrotte": {
		"env": ["060a12", "9abcdc", 1.0, "1a2838", 0.0, "bfe4ff", 0.55],
		"floor": ["8aa8c4", "7e9cba", "94b2cc"], "wall": "6a8aa8", "wall_top": "c8e0f2",
		"light": "9fe0ff", "glow": "9fe0ff", "dark": "04060a",
	},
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
			PropFactory.add_box(_nav_region, Vector3(length, 0.06, CELL), Color(floors[z % floors.size()]),
				Vector3(cx, 0.0, zc))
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
	# Craggy rocks along the tall walls.
	for i in int(area.size.x * area.size.y / 30.0):
		var cx2 := _rng.randi_range(0, _cols - 1)
		var cz2 := _rng.randi_range(0, _rows - 1)
		if _wall_kind(cx2, cz2) != 2:
			continue
		var c := _cell_center(cx2, cz2)
		var rock := PropFactory.create_rock(_rng, _rng.randf_range(0.6, 1.2), false)
		rock.position = Vector3(c.x, WALL_TALL - 0.4, c.y)
		_nav_region.add_child(rock)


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
		"tempel":
			_temple_halls()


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
		"boss":
			return _bones() if theme != "tempel" else _brazier()
		"shrine":
			return _brazier() if i % 2 == 0 else NP.create_statue()
	if theme == "gruve":
		return PropFactory.create_rock(_rng, _rng.randf_range(0.4, 0.8), true) if i % 2 == 0 else PropFactory.create_crate(0.6)
	if theme == "tempel":
		return _pillar() if i % 2 == 0 else _rubble_pile()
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
		var light := _light(Vector3(p.x, 2.0, p.y), color, 2.2, 11.0)
		_flicker(light, 2.2)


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
