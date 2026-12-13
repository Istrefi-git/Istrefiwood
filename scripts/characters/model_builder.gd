extends Node3D
## Base for procedural low-poly models (heroes and monsters): helpers that add
## primitive parts to pivots, and a merge step that turns the parts of every
## pivot into a single mesh with a cloth surface and a metal surface, so a
## model costs only a handful of draw calls.

static var _cloth_material: StandardMaterial3D
static var _metal_material: StandardMaterial3D
static var _glow_material: ShaderMaterial
## Glowing parts are merged into one unshaded mesh per pivot; their colour is
## stored divided by this and multiplied back in the shader (bright = blooms).
const GLOW_SCALE := 1.6

## Every pivot created with _pivot(); merged by merge_all().
var _segments: Array[Node3D] = []
## Gear icons (gear_icons.gd): keep only the parts built while _in_gear is
## set (the worn gear), drop the body, hair, cape and class weapon.
var gear_only := false
var _in_gear := false


func _pivot(pos: Vector3, parent: Node3D, rot_deg: Vector3 = Vector3.ZERO) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	p.rotation_degrees = rot_deg
	parent.add_child(p)
	_segments.append(p)
	return p


# -----------------------------------------------------------------------------
# Part helpers
# -----------------------------------------------------------------------------

func _add(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot_deg: Vector3,
		scl: Vector3, metal: bool, emission: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.set_meta("metal", metal)
	mi.set_meta("glow", emission > 0.0)
	if gear_only and not _in_gear:
		mi.set_meta("drop", true)
	parent.add_child(mi)
	return mi


## Removes every part marked "drop" (gear_only models), before merging.
func _drop_marked(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and child.get_meta("drop", false):
			node.remove_child(child)
			child.free()
		else:
			_drop_marked(child)


func _box(parent: Node3D, size: Vector3, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, metal: bool = false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, mesh, color, pos, rot_deg, Vector3.ONE, metal, 0.0)


func _cyl(parent: Node3D, top: float, bottom: float, height: float, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, metal: bool = false, segments: int = 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	return _add(parent, mesh, color, pos, rot_deg, Vector3.ONE, metal, 0.0)


func _sph(parent: Node3D, radius: float, color: Color, pos: Vector3,
		scl: Vector3 = Vector3.ONE, metal: bool = false, segments: int = 14) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = maxi(4, segments / 2)
	return _add(parent, mesh, color, pos, Vector3.ZERO, scl, metal, 0.0)


func _prism(parent: Node3D, size: Vector3, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, metal: bool = false) -> MeshInstance3D:
	var mesh := PrismMesh.new()
	mesh.size = size
	return _add(parent, mesh, color, pos, rot_deg, Vector3.ONE, metal, 0.0)


## An unshaded-looking glowing part (kept as its own mesh, not merged).
func _glow(parent: Node3D, radius: float, color: Color, pos: Vector3, scl: Vector3 = Vector3.ONE,
		energy: float = 2.0, segments: int = 12, rings: int = 6) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = rings
	var mi := _add(parent, mesh, color, pos, Vector3.ZERO, scl, false, energy)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A capsule-like limb segment from `top` going down `length`.
func _limb(parent: Node3D, top_r: float, bottom_r: float, length: float, color: Color,
		metal: bool = false, y0: float = 0.0) -> void:
	_cyl(parent, top_r, bottom_r, length, color, Vector3(0, y0 - length * 0.5, 0), Vector3.ZERO, metal)
	_sph(parent, top_r, color, Vector3(0, y0, 0), Vector3.ONE, metal, 10)


## A curved, double-sided cloth panel hanging down from the origin (capes, tabards).
func _cloth(parent: Node3D, top_w: float, bottom_w: float, length: float, color: Color,
		pos: Vector3, curve: float, rot_deg: Vector3 = Vector3.ZERO, flare: float = 0.0) -> MeshInstance3D:
	var cols := 8
	var rows := 5
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for r in rows + 1:
		var t := float(r) / rows
		var w := lerpf(top_w, bottom_w, t)
		for c in cols + 1:
			var u := float(c) / cols * 2.0 - 1.0
			var z := curve * (1.0 - u * u) + flare * t * t
			verts.append(Vector3(u * w * 0.5, -t * length, z))
			normals.append(Vector3(0, 0, 1))
	var stride := cols + 1
	for r in rows:
		for c in cols:
			var i := r * stride + c
			indices.append_array([i, i + stride, i + 1, i + 1, i + stride, i + stride + 1])
	# Back side: duplicate vertices with flipped normals and winding.
	var n := verts.size()
	for i in n:
		verts.append(verts[i])
		normals.append(Vector3(0, 0, -1))
	for r in rows:
		for c in cols:
			var i := n + r * stride + c
			indices.append_array([i, i + 1, i + stride, i + 1, i + stride + 1, i + stride])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _add(parent, mesh, color, pos, rot_deg, Vector3.ONE, false, 0.0)


## A flat shape cut from a plate: `outline` (2D points in the local XY plane,
## either winding, no self-crossing) is extruded along Z with bevelled faces.
## The outline is the sharp rim (thickness depth * edge); both faces are the
## outline scaled by `bevel` around its centre at +-depth/2, so blades get a
## ridge and axe heads a cutting edge. Flat shaded. Used for blades, axe and
## hammer heads, guards, leaves, stars, crescents, feathers and gems.
func _shape(parent: Node3D, outline: PackedVector2Array, depth: float, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, metal: bool = false, bevel: Vector2 = Vector2(0.45, 0.94),
		edge: float = 0.2, emission: float = 0.0) -> MeshInstance3D:
	var mesh := shape_mesh(outline, depth, bevel, edge)
	if mesh == null:
		return null
	return _add(parent, mesh, color, pos, rot_deg, Vector3.ONE, metal, emission)


static func shape_mesh(outline: PackedVector2Array, depth: float, bevel: Vector2 = Vector2(0.45, 0.94),
		edge: float = 0.2) -> ArrayMesh:
	var n := outline.size()
	if n < 3:
		return null
	var tris := Geometry2D.triangulate_polygon(outline)
	if tris.is_empty():
		return null
	var c := Vector2.ZERO
	for p in outline:
		c += p
	c /= float(n)
	var area := 0.0
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		area += a.x * b.y - b.x * a.y
	var hf := depth * 0.5
	var he := depth * 0.5 * clampf(edge, 0.0, 1.0)
	var inner := PackedVector2Array()
	for p in outline:
		inner.append(c + (p - c) * bevel)
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	# Faces.
	for k in range(0, tris.size(), 3):
		var a := inner[tris[k]]
		var b := inner[tris[k + 1]]
		var d := inner[tris[k + 2]]
		_tri(v, nm, Vector3(a.x, a.y, hf), Vector3(b.x, b.y, hf), Vector3(d.x, d.y, hf), Vector3(0, 0, 1))
		_tri(v, nm, Vector3(a.x, a.y, -hf), Vector3(b.x, b.y, -hf), Vector3(d.x, d.y, -hf), Vector3(0, 0, -1))
	# Bevels and rim.
	for i in n:
		var j := (i + 1) % n
		var p := outline[i]
		var q := outline[j]
		var e := q - p
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		out = out.normalized()
		for s: float in [1.0, -1.0]:
			var a3 := Vector3(p.x, p.y, he * s)
			var b3 := Vector3(q.x, q.y, he * s)
			var c3 := Vector3(inner[j].x, inner[j].y, hf * s)
			var d3 := Vector3(inner[i].x, inner[i].y, hf * s)
			var fn := (b3 - a3).cross(d3 - a3)
			if fn.length_squared() < 1e-12:
				fn = (c3 - b3).cross(d3 - b3)
			fn = fn.normalized()
			if fn.dot(Vector3(out.x, out.y, s)) < 0.0:
				fn = -fn
			_tri(v, nm, a3, b3, c3, fn)
			_tri(v, nm, a3, c3, d3, fn)
		if he > 0.0002:
			var on := Vector3(out.x, out.y, 0)
			_tri(v, nm, Vector3(p.x, p.y, he), Vector3(q.x, q.y, he), Vector3(q.x, q.y, -he), on)
			_tri(v, nm, Vector3(p.x, p.y, he), Vector3(q.x, q.y, -he), Vector3(p.x, p.y, -he), on)
	return _array_mesh(v, nm)


## A smooth tube through `pts` with a radius per point (bow limbs, horns,
## roots, twisted staffs, chains, serpents). `closed` joins the ends (rings).
func _tube(parent: Node3D, pts: Array, radii: Array, color: Color, metal: bool = false,
		sides: int = 6, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO,
		closed: bool = false, emission: float = 0.0) -> MeshInstance3D:
	var mesh := tube_mesh(pts, radii, sides, closed)
	if mesh == null:
		return null
	return _add(parent, mesh, color, pos, rot_deg, Vector3.ONE, metal, emission)


static func tube_mesh(pts: Array, radii: Array, sides: int = 6, closed: bool = false) -> ArrayMesh:
	var count := pts.size()
	if count < 2:
		return null
	var tangents: Array[Vector3] = []
	for i in count:
		var a: Vector3 = pts[maxi(i - 1, 0)] if not closed else pts[(i - 1 + count) % count]
		var b: Vector3 = pts[mini(i + 1, count - 1)] if not closed else pts[(i + 1) % count]
		tangents.append((b - a).normalized())
	# Parallel-transported frames, so the tube does not twist.
	var normal := tangents[0].cross(Vector3.UP)
	if normal.length_squared() < 0.01:
		normal = tangents[0].cross(Vector3.RIGHT)
	normal = normal.normalized()
	var rings: Array = []
	for i in count:
		var t := tangents[i]
		normal = (normal - t * normal.dot(t)).normalized()
		var binormal := t.cross(normal)
		var r: float = radii[i] if i < radii.size() else radii[radii.size() - 1]
		var ring: Array = []
		for s in sides:
			var ang := TAU * float(s) / sides
			var dir := normal * cos(ang) + binormal * sin(ang)
			ring.append([pts[i] + dir * r, dir])
		rings.append(ring)
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var segs := count if closed else count - 1
	for i in segs:
		var r0: Array = rings[i]
		var r1: Array = rings[(i + 1) % count]
		for s in sides:
			var s1 := (s + 1) % sides
			var fn: Vector3 = (r0[s][1] + r0[s1][1] + r1[s][1] + r1[s1][1]).normalized()
			_tri_s(v, nm, r0[s], r1[s], r1[s1], fn)
			_tri_s(v, nm, r0[s], r1[s1], r0[s1], fn)
	if not closed:
		for end: int in [0, count - 1]:
			var ring: Array = rings[end]
			var cn: Vector3 = -tangents[0] if end == 0 else tangents[count - 1]
			var cp: Vector3 = pts[end]
			for s in sides:
				_tri(v, nm, cp, ring[s][0], ring[(s + 1) % sides][0], cn)
	return _array_mesh(v, nm)


## Adds one flat triangle facing `fn` (Godot draws clockwise triangles as front faces).
static func _tri(v: PackedVector3Array, nm: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, fn: Vector3) -> void:
	if (b - a).cross(c - a).dot(fn) > 0.0:
		var t := b
		b = c
		c = t
	v.append_array([a, b, c])
	nm.append_array([fn, fn, fn])


## Adds one smooth triangle: each corner is [position, normal].
static func _tri_s(v: PackedVector3Array, nm: PackedVector3Array, a: Array, b: Array, c: Array, fn: Vector3) -> void:
	if (b[0] - a[0]).cross(c[0] - a[0]).dot(fn) > 0.0:
		var t := b
		b = c
		c = t
	v.append_array([a[0], b[0], c[0]])
	nm.append_array([a[1], b[1], c[1]])


static func _array_mesh(v: PackedVector3Array, nm: PackedVector3Array) -> ArrayMesh:
	var idx := PackedInt32Array()
	idx.resize(v.size())
	for i in v.size():
		idx[i] = i
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nm
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Points along an arc in the XY plane (for crescents, hooks, rings).
static func arc_points(center: Vector2, radius: float, from_deg: float, to_deg: float, steps: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + 1:
		var a := deg_to_rad(lerpf(from_deg, to_deg, float(i) / steps))
		out.append(center + Vector2(cos(a), sin(a)) * radius)
	return out


## Merges the parts of all pivots (call once after building).
func merge_all() -> void:
	for seg in _segments:
		_merge_segment(seg)
		_merge_glows(seg)


## Merges the glowing parts of `seg` into one unshaded mesh without shadows.
func _merge_glows(seg: Node3D) -> void:
	var glows: Array[MeshInstance3D] = []
	for child in seg.get_children():
		var mi := child as MeshInstance3D
		if mi != null and mi.get_meta("glow", false):
			glows.append(mi)
	if glows.is_empty():
		return
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for mi in glows:
		var mat := mi.material_override as StandardMaterial3D
		var energy: float = mat.emission_energy_multiplier if mat.emission_enabled else 1.0
		var lin := mat.albedo_color.srgb_to_linear() * clampf(energy * 0.62, 0.9, 1.5) / GLOW_SCALE
		lin.a = 1.0
		var xform := mi.transform
		var nbasis := xform.basis.inverse().transposed()
		for s_idx in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s_idx)
			var src_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var src_n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var offset := verts.size()
			for i in src_v.size():
				verts.append(xform * src_v[i])
				normals.append((nbasis * src_n[i]).normalized())
				colors.append(lin)
			var src_i = arrays[Mesh.ARRAY_INDEX]
			if src_i != null and src_i.size() > 0:
				for idx in src_i:
					indices.append(offset + idx)
			else:
				for i in src_v.size():
					indices.append(offset + i)
	var out_arrays := []
	out_arrays.resize(Mesh.ARRAY_MAX)
	out_arrays[Mesh.ARRAY_VERTEX] = verts
	out_arrays[Mesh.ARRAY_NORMAL] = normals
	out_arrays[Mesh.ARRAY_COLOR] = colors
	out_arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out_arrays)
	mesh.surface_set_material(0, glow_mat())
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	seg.add_child(out)
	for mi in glows:
		seg.remove_child(mi)
		mi.queue_free()


static func glow_mat() -> ShaderMaterial:
	if _glow_material == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	ALBEDO = COLOR.rgb * %.2f;
}
""" % GLOW_SCALE
		_glow_material = ShaderMaterial.new()
		_glow_material.shader = sh
	return _glow_material


# -----------------------------------------------------------------------------
# Mesh merging
# -----------------------------------------------------------------------------

## Merges the direct MeshInstance children of `seg` into one mesh with a cloth
## surface and a metal surface. Glowing parts stay separate.
func _merge_segment(seg: Node3D) -> void:
	var parts: Array[MeshInstance3D] = []
	for child in seg.get_children():
		var mi := child as MeshInstance3D
		if mi != null and not mi.get_meta("glow", true):
			parts.append(mi)
	if parts.is_empty():
		return
	var mesh := ArrayMesh.new()
	for metal: bool in [false, true]:
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		for mi in parts:
			if mi.get_meta("metal", false) != metal:
				continue
			var mat := mi.material_override as StandardMaterial3D
			var color := mat.albedo_color.srgb_to_linear()
			var xform := mi.transform
			var nbasis := xform.basis.inverse().transposed()
			for s_idx in mi.mesh.get_surface_count():
				var arrays := mi.mesh.surface_get_arrays(s_idx)
				var src_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var src_n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				var offset := verts.size()
				for i in src_v.size():
					verts.append(xform * src_v[i])
					normals.append((nbasis * src_n[i]).normalized())
					colors.append(color)
				var src_i = arrays[Mesh.ARRAY_INDEX]
				if src_i != null and src_i.size() > 0:
					for idx in src_i:
						indices.append(offset + idx)
				else:
					for i in src_v.size():
						indices.append(offset + i)
		if verts.is_empty():
			continue
		var out_arrays := []
		out_arrays.resize(Mesh.ARRAY_MAX)
		out_arrays[Mesh.ARRAY_VERTEX] = verts
		out_arrays[Mesh.ARRAY_NORMAL] = normals
		out_arrays[Mesh.ARRAY_COLOR] = colors
		out_arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out_arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _metal() if metal else _cloth_mat())
	var out := MeshInstance3D.new()
	out.mesh = mesh
	seg.add_child(out)
	for mi in parts:
		seg.remove_child(mi)
		mi.queue_free()


static func _cloth_mat() -> StandardMaterial3D:
	if _cloth_material == null:
		_cloth_material = StandardMaterial3D.new()
		_cloth_material.vertex_color_use_as_albedo = true
		_cloth_material.roughness = 0.8
	return _cloth_material


static func _metal() -> StandardMaterial3D:
	if _metal_material == null:
		_metal_material = StandardMaterial3D.new()
		_metal_material.vertex_color_use_as_albedo = true
		_metal_material.metallic = 0.25
		_metal_material.roughness = 0.35
		_metal_material.metallic_specular = 0.8
		_metal_material.rim_enabled = true
		_metal_material.rim = 0.25
		_metal_material.rim_tint = 0.6
	return _metal_material
