extends Node3D
## Base for procedural low-poly models (heroes and monsters): helpers that add
## primitive parts to pivots, and a merge step that turns the parts of every
## pivot into a single mesh with a cloth surface and a metal surface, so a
## model costs only a handful of draw calls.

static var _cloth_material: StandardMaterial3D
static var _metal_material: StandardMaterial3D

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


## Merges the parts of all pivots (call once after building).
func merge_all() -> void:
	for seg in _segments:
		_merge_segment(seg)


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
				if arrays[Mesh.ARRAY_INDEX] != null:
					var src_i: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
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
