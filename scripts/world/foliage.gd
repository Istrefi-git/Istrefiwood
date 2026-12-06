extends RefCounted
## Phase 9: ground plants and small ground details, drawn with MultiMesh
## (one draw call per kind and chunk) and foliage.gdshader (wind).
## The meshes are tiny hand-built ArrayMeshes: a grass tuft is five
## triangles, a flower nine, so thousands of them stay cheap on phones.
##
## Use: `Foliage.scatter(parent, kind, points, rng, palette)` where points
## are ground positions (Vector2, x/z). Kinds: grass, tall_grass, clover,
## flower, tulip, fern, mushroom, pebble, twig, reed, snow_grass, heather.

const SHADER := preload("res://assets/shaders/foliage.gdshader")
const CHUNK := 26.0

static var _meshes := {}
static var _materials := {}


## Builds a plant mesh from triangles: each entry [a, b, c, color, mask]
## (mask in UV.x: 1 = takes the instance colour, 0 = the kind's stem colour).
static func _tri_mesh(tris: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	for t: Array in tris:
		var col: Color = t[3]
		var lin := col.srgb_to_linear()
		var n := ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3)).normalized()
		if n.y < 0.0:
			n = -n
		for k in 3:
			verts.append(t[k])
			cols.append(lin)
			norms.append(n)
			uvs.append(Vector2(float(t[4]), 0.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _blade(base: Vector3, dir: Vector2, h: float, w: float, lean: float, col: Color, mask: float) -> Array:
	var side := Vector3(-dir.y, 0, dir.x) * w
	var tip := base + Vector3(dir.x * lean, h, dir.y * lean)
	return [base - side, base + side, tip, col, mask]


## The mesh of a kind (built once, then shared).
static func mesh(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var tris: Array = []
	var white := Color.WHITE
	match kind:
		"grass", "snow_grass", "heather":
			var h := 0.34 if kind == "grass" else 0.26
			for i in 5:
				var a := float(i) / 5.0 * TAU + 0.4
				var d := Vector2(cos(a), sin(a))
				tris.append(_blade(Vector3(d.x, 0, d.y) * 0.05, d, h * (0.8 + 0.4 * float(i % 3) / 2.0), 0.035, 0.12, white, 1.0))
		"tall_grass":
			for i in 7:
				var a := float(i) / 7.0 * TAU
				var d := Vector2(cos(a), sin(a))
				tris.append(_blade(Vector3(d.x, 0, d.y) * 0.08, d, 0.55 + 0.2 * float(i % 3) / 2.0, 0.04, 0.22, white, 1.0))
		"reed":
			for i in 5:
				var a := float(i) / 5.0 * TAU
				var d := Vector2(cos(a), sin(a))
				tris.append(_blade(Vector3(d.x, 0, d.y) * 0.06, d, 0.95 + 0.25 * float(i % 2), 0.03, 0.08, Color("6f9a46"), 0.0))
			tris.append(_blade(Vector3(0, 0.85, 0), Vector2(1, 0), 0.3, 0.05, 0.0, Color("7a4a2a"), 0.0))
		"clover":
			# Three round leaves lying flat, with a tiny flower on some.
			for i in 3:
				var a := float(i) / 3.0 * TAU
				var c := Vector3(cos(a), 0, sin(a)) * 0.07 + Vector3(0, 0.05, 0)
				for k in 3:
					var b := a + float(k) / 3.0 * TAU
					var b2 := b + TAU / 3.0
					tris.append([c, c + Vector3(cos(b), 0.01, sin(b)) * 0.07, c + Vector3(cos(b2), 0.01, sin(b2)) * 0.07, white, 1.0])
		"flower", "tulip":
			var stem := Color("4f8f36")
			var h := 0.32 if kind == "flower" else 0.38
			tris.append(_blade(Vector3.ZERO, Vector2(1, 0), h, 0.02, 0.0, stem, 0.0))
			tris.append(_blade(Vector3(0, 0.05, 0), Vector2(0.7, 0.7), 0.14, 0.05, 0.12, stem.lightened(0.1), 0.0))
			var top := Vector3(0, h, 0)
			if kind == "flower":
				for i in 5:
					var a := float(i) / 5.0 * TAU
					var a2 := a + 0.55
					tris.append([top, top + Vector3(cos(a), 0.03, sin(a)) * 0.1, top + Vector3(cos(a2), 0.03, sin(a2)) * 0.1, white, 1.0])
				tris.append([top + Vector3(-0.025, 0.02, -0.02), top + Vector3(0.025, 0.02, -0.02), top + Vector3(0, 0.025, 0.03), Color("ffd84a"), 0.0])
			else:
				for i in 4:
					var a := float(i) / 4.0 * TAU
					var d := Vector3(cos(a), 0, sin(a))
					tris.append([top + d * 0.03 - Vector3(0, 0.02, 0), top + d.rotated(Vector3.UP, 1.2) * 0.03 - Vector3(0, 0.02, 0), top + d * 0.05 + Vector3(0, 0.1, 0), white, 1.0])
		"fern":
			var green := Color("3f7d32")
			for i in 6:
				var a := float(i) / 6.0 * TAU + 0.2
				var d := Vector3(cos(a), 0, sin(a))
				var mid := d * 0.28 + Vector3(0, 0.3, 0)
				var tip := d * 0.55 + Vector3(0, 0.18, 0)
				var side := Vector3(-d.z, 0, d.x) * 0.09
				tris.append([Vector3.ZERO, mid + side, mid - side, white, 1.0])
				tris.append([mid + side, tip, mid - side, green.lightened(0.15), 0.4])
		"mushroom":
			var stalk := Color("f0e6cf")
			for i in 3:
				var a := float(i) / 3.0 * TAU
				tris.append(_blade(Vector3.ZERO, Vector2(cos(a), sin(a)), 0.13, 0.025, 0.0, stalk, 0.0))
			var cap := Vector3(0, 0.15, 0)
			for i in 6:
				var a := float(i) / 6.0 * TAU
				var a2 := a + TAU / 6.0
				tris.append([cap + Vector3(0, 0.05, 0), cap + Vector3(cos(a), 0, sin(a)) * 0.09, cap + Vector3(cos(a2), 0, sin(a2)) * 0.09, white, 1.0])
		"pebble":
			var c := Vector3(0, 0.05, 0)
			for i in 5:
				var a := float(i) / 5.0 * TAU
				var a2 := a + TAU / 5.0
				tris.append([c, Vector3(cos(a), 0.0, sin(a)) * 0.1, Vector3(cos(a2), 0.0, sin(a2)) * 0.1, white, 1.0])
		"twig":
			var bark := Color("6b4a2e")
			tris.append([Vector3(-0.3, 0.02, -0.015), Vector3(0.3, 0.02, -0.015), Vector3(0.3, 0.04, 0.015), bark, 0.0])
			tris.append([Vector3(-0.3, 0.02, -0.015), Vector3(0.3, 0.04, 0.015), Vector3(-0.3, 0.04, 0.015), bark, 0.0])
			tris.append([Vector3(0.05, 0.03, 0), Vector3(0.12, 0.03, 0.02), Vector3(0.22, 0.04, 0.16), bark.lightened(0.1), 0.0])
	var m := _tri_mesh(tris)
	_meshes[kind] = m
	return m


static func material(kind: String) -> ShaderMaterial:
	var key := kind
	if _materials.has(key):
		return _materials[key]
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	var h: float = {"tall_grass": 0.7, "reed": 1.1, "fern": 0.4, "flower": 0.35, "tulip": 0.42}.get(kind, 0.32)
	mat.set_shader_parameter("height", h)
	var still := kind in ["pebble", "twig", "mushroom", "clover"]
	mat.set_shader_parameter("wind", 0.0 if still else 1.0)
	var stems := {"flower": Color("4f8f36"), "tulip": Color("4f8f36"), "mushroom": Color("f0e6cf"), "fern": Color("3f7d32"), "reed": Color("6f9a46")}
	if stems.has(kind):
		mat.set_shader_parameter("use_stem", 1.0)
		mat.set_shader_parameter("stem_color", stems[kind])
	_materials[key] = mat
	return mat


## Scatters one kind on the given points. `palette`: colours picked per
## instance. Each instance gets a random turn and a size in `scale_range`.
## Split in chunks so off-screen plants are culled.
static func scatter(parent: Node3D, kind: String, points: Array, rng: RandomNumberGenerator,
		palette: Array, scale_range := Vector2(0.75, 1.3), y := 0.0) -> void:
	if points.is_empty():
		return
	var buckets := {}
	for p: Vector2 in points:
		var key := Vector2i(floori(p.x / CHUNK), floori(p.y / CHUNK))
		if not buckets.has(key):
			buckets[key] = []
		(buckets[key] as Array).append(p)
	var m := mesh(kind)
	for key: Vector2i in buckets:
		var pts: Array = buckets[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = m
		mm.instance_count = pts.size()
		for i in pts.size():
			var p: Vector2 = pts[i]
			var s := rng.randf_range(scale_range.x, scale_range.y)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.2), s))
			mm.set_instance_transform(i, Transform3D(basis, Vector3(p.x, y, p.y)))
			var col: Color = palette[rng.randi() % palette.size()]
			var jitter := rng.randf_range(-0.06, 0.06)
			col = col.lightened(jitter) if jitter > 0.0 else col.darkened(-jitter)
			mm.set_instance_color(i, col.srgb_to_linear())
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Foliage_%s_%d_%d" % [kind, key.x, key.y]
		mmi.multimesh = mm
		mmi.material_override = material(kind)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)


## Points in clumps: `clumps` centres from `pick` (a Callable returning a
## Vector2 or null), each with `per` points within `radius`.
static func clumps(pick: Callable, clumps_count: int, per: Vector2i, radius: float,
		rng: RandomNumberGenerator, keep: Callable) -> Array:
	var out: Array = []
	for i in clumps_count:
		var c: Variant = pick.call()
		if c == null:
			continue
		for k in rng.randi_range(per.x, per.y):
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * radius
			var p: Vector2 = (c as Vector2) + Vector2(cos(a), sin(a)) * r
			if keep.call(p):
				out.append(p)
	return out


## Common palettes.
const GRASS_GREEN := [Color("5aa640"), Color("6dbb4e"), Color("4c9638"), Color("86c95a"), Color("9ccf5e"), Color("78b84a")]
const FLOWERS := [Color("ff6f91"), Color("ffd166"), Color("ffffff"), Color("c77dff"), Color("ff9f43"), Color("7ecbff"), Color("ff4d6d")]
const MUSHROOMS := [Color("d9483b"), Color("e8b04a"), Color("c98a5a"), Color("f2e8d8")]
const PEBBLES := [Color("a9a39a"), Color("8f8a82"), Color("bfb8ac"), Color("9b8f7f")]
