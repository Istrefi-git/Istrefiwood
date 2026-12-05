extends Node3D
## Visual effects for battles: floating damage numbers, hit flashes, camera
## shake, projectiles, bursts, rings, pillars, shields, claw marks, roots and
## auras. Everything is built from primitive meshes and CPUParticles3D so it
## runs on the Compatibility renderer (web and mobile).

var camera: Camera3D
var _camera_home: Vector3
var _shake := 0.0


func _process(delta: float) -> void:
	if camera == null:
		return
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 2.5)
		camera.position = _camera_home + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.18
	elif camera.position != _camera_home:
		camera.position = _camera_home


func set_camera(cam: Camera3D) -> void:
	camera = cam
	_camera_home = cam.position


func shake(strength: float = 1.0) -> void:
	_shake = maxf(_shake, strength)


# -----------------------------------------------------------------------------
# Materials
# -----------------------------------------------------------------------------

static func glow_material(color: Color, additive: bool = true) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	return mat


func _mesh(mesh: Mesh, color: Color, pos: Vector3, additive: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = glow_material(color, additive)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	add_child(mi)
	return mi


func _fade_and_free(node: Node3D, mat: StandardMaterial3D, duration: float, delay: float = 0.0) -> void:
	var tw := node.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, duration).set_delay(delay)
	tw.tween_callback(node.queue_free)


# -----------------------------------------------------------------------------
# Damage numbers
# -----------------------------------------------------------------------------

func damage_number(pos: Vector3, text: String, color: Color, big: bool = false, subtitle: String = "") -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	label.pixel_size = 0.0055 if big else 0.0042
	label.font_size = 72
	label.outline_size = 18
	label.modulate = color
	label.outline_modulate = Color(0.08, 0.04, 0.02, 1.0)
	label.render_priority = 10
	label.outline_render_priority = 9
	label.position = pos + Vector3(randf_range(-0.25, 0.25), 0, 0)
	add_child(label)
	if subtitle != "":
		var sub := Label3D.new()
		sub.text = subtitle
		sub.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sub.no_depth_test = true
		sub.pixel_size = 0.0032
		sub.font_size = 64
		sub.outline_size = 14
		sub.modulate = Color("ffe08a")
		sub.outline_modulate = Color(0.25, 0.05, 0.0)
		sub.render_priority = 10
		sub.outline_render_priority = 9
		sub.position = Vector3(0, 0.42, 0)
		label.add_child(sub)
	label.scale = Vector3.ONE * (0.4 if big else 0.6)
	var tw := label.create_tween()
	tw.tween_property(label, "scale", Vector3.ONE * (1.25 if big else 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "scale", Vector3.ONE, 0.12)
	var rise := label.create_tween().set_parallel(true)
	rise.tween_property(label, "position:y", label.position.y + 1.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	rise.tween_property(label, "modulate:a", 0.0, 0.45).set_delay(0.9)
	rise.tween_property(label, "outline_modulate:a", 0.0, 0.45).set_delay(0.9)
	rise.chain().tween_callback(label.queue_free)


# -----------------------------------------------------------------------------
# Hit flash
# -----------------------------------------------------------------------------

func flash(model: Node3D, color: Color = Color(1, 1, 1), duration: float = 0.25) -> void:
	var mat := glow_material(Color(color, 0.85))
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(model, meshes)
	for mi in meshes:
		mi.material_overlay = mat
	var tw := model.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_callback(func() -> void:
		for mi in meshes:
			if is_instance_valid(mi) and mi.material_overlay == mat:
				mi.material_overlay = null)


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			out.append(child)
		_collect_meshes(child, out)


# -----------------------------------------------------------------------------
# Particles
# -----------------------------------------------------------------------------

func _particles(pos: Vector3, color: Color, amount: int, size: float, speed: float,
		lifetime: float, gravity: Vector3, spread: float = 180.0, one_shot: bool = true) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.explosiveness = 0.95 if one_shot else 0.0
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = gravity
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := glow_material(color)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = mat
	p.mesh = quad
	add_child(p)
	p.emitting = true
	if one_shot:
		get_tree().create_timer(lifetime + 0.3).timeout.connect(p.queue_free)
	return p


func burst(pos: Vector3, color: Color, amount: int = 18, speed: float = 3.0, size: float = 0.12) -> void:
	_particles(pos, color, amount, size, speed, 0.55, Vector3(0, -5, 0))


func sparkles(pos: Vector3, color: Color, amount: int = 22) -> void:
	var p := _particles(pos, color, amount, 0.1, 1.4, 1.1, Vector3(0, 1.5, 0), 60.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5
	p.explosiveness = 0.5


## Persistent rising aura (e.g. a charging attack). Free it with clear_node().
func aura(pos: Vector3, color: Color, radius: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var p := _particles(Vector3.ZERO, color, 40, 0.16, 1.6, 1.2, Vector3(0, 1.2, 0), 25.0, false)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = radius
	p.emission_ring_inner_radius = radius * 0.6
	p.emission_ring_height = 0.1
	remove_child(p)
	root.add_child(p)
	var disc := TorusMesh.new()
	disc.inner_radius = radius * 0.85
	disc.outer_radius = radius
	var ring := _mesh(disc, Color(color, 0.7), Vector3(0, 0.06, 0))
	remove_child(ring)
	root.add_child(ring)
	var mat: StandardMaterial3D = ring.material_override
	var tw := ring.create_tween().set_loops()
	tw.tween_property(mat, "albedo_color:a", 0.25, 0.5)
	tw.tween_property(mat, "albedo_color:a", 0.8, 0.5)
	return root


func clear_node(node: Node3D) -> void:
	if node == null or not is_instance_valid(node):
		return
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3(1.3, 0.1, 1.3), 0.25)
	tw.tween_callback(node.queue_free)


# -----------------------------------------------------------------------------
# Shapes
# -----------------------------------------------------------------------------

## Expanding ground ring (shockwave).
func ring(pos: Vector3, color: Color, radius: float = 2.0, duration: float = 0.5) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 1.0
	torus.rings = 32
	var mi := _mesh(torus, Color(color, 0.9), pos + Vector3(0, 0.08, 0))
	mi.scale = Vector3(0.2, 0.3, 0.2)
	var mat: StandardMaterial3D = mi.material_override
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, 0.3, radius), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


## Column of light from the sky (Hellig lys).
func pillar(pos: Vector3, color: Color, height: float = 6.0) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.55
	cyl.bottom_radius = 0.75
	cyl.height = height
	cyl.cap_top = false
	cyl.cap_bottom = false
	var mi := _mesh(cyl, Color(color, 0.0), pos + Vector3(0, height * 0.5, 0))
	mi.scale = Vector3(0.2, 1, 0.2)
	var mat: StandardMaterial3D = mi.material_override
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.75, 0.15)
	tw.tween_property(mi, "scale", Vector3(1, 1, 1), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(mat, "albedo_color:a", 0.0, 0.55)
	tw.chain().tween_callback(mi.queue_free)
	var core := CylinderMesh.new()
	core.top_radius = 0.18
	core.bottom_radius = 0.25
	core.height = height
	var cm := _mesh(core, Color(1, 1, 0.95, 0.9), pos + Vector3(0, height * 0.5, 0))
	_fade_and_free(cm, cm.material_override, 0.5, 0.2)
	ring(pos, color, 2.0, 0.6)
	sparkles(pos + Vector3(0, 1.0, 0), color, 30)


## Translucent protective bubble. Free it with clear_node().
func shield(pos: Vector3, color: Color, radius: float = 1.15) -> Node3D:
	var sph := SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	sph.radial_segments = 24
	sph.rings = 12
	var mi := _mesh(sph, Color(color, 0.0), pos)
	var mat: StandardMaterial3D = mi.material_override
	mi.scale = Vector3.ONE * 0.6
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.28, 0.25)
	tw.tween_property(mi, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var pulse := mi.create_tween().set_loops()
	pulse.tween_property(mat, "albedo_color:a", 0.16, 0.7).set_delay(0.3)
	pulse.tween_property(mat, "albedo_color:a", 0.3, 0.7)
	return mi


## Slash streaks across a target. `count` > 1 gives claw marks.
func slash(pos: Vector3, color: Color, count: int = 1, size: float = 1.3, angle_deg: float = 35.0) -> void:
	for i in count:
		var box := BoxMesh.new()
		box.size = Vector3(0.06, size, 0.02)
		var offset := (i - (count - 1) * 0.5) * 0.22
		var mi := _mesh(box, Color(color, 1.0), pos + Vector3(offset, 0, 0.6))
		mi.rotation_degrees = Vector3(0, 0, angle_deg)
		mi.scale = Vector3(1, 0.1, 1)
		var mat: StandardMaterial3D = mi.material_override
		var tw := mi.create_tween()
		tw.tween_property(mi, "scale", Vector3(1, 1, 1), 0.08).set_delay(i * 0.04)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.3)
		tw.tween_callback(mi.queue_free)


## Roots that burst out of the ground around a position.
func roots(pos: Vector3) -> void:
	for i in 7:
		var a := TAU * i / 7.0 + randf_range(-0.2, 0.2)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.12
		cone.height = randf_range(0.9, 1.5)
		cone.radial_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = cone
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("5a3d22")
		mi.material_override = mat
		mi.position = pos + Vector3(cos(a) * 0.6, -0.8, sin(a) * 0.6)
		mi.rotation = Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5)
		add_child(mi)
		var tw := mi.create_tween()
		tw.tween_property(mi, "position:y", pos.y + cone.height * 0.4, 0.18).set_delay(i * 0.03).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.6)
		tw.tween_property(mi, "position:y", pos.y - 1.0, 0.35)
		tw.tween_callback(mi.queue_free)
	burst(pos + Vector3(0, 0.2, 0), Color("8a6a45"), 16, 2.5, 0.14)


## A projectile flying from `from` to `to`. Await it to wait for impact.
## kind: "fireball", "arrow", "bolt", "holy". `tint` (if not transparent)
## recolours the glow and the trail.
func projectile(from: Vector3, to: Vector3, kind: String, duration: float = 0.35, tint: Color = Color(0, 0, 0, 0)) -> void:
	var node := Node3D.new()
	node.position = from
	add_child(node)
	var trail_color := Color("ffb347")
	match kind:
		"fireball":
			var core := SphereMesh.new()
			core.radius = 0.22
			core.height = 0.44
			var outer := SphereMesh.new()
			outer.radius = 0.36
			outer.height = 0.72
			_attach(node, _mesh(core, Color(1.0, 0.95, 0.6, 1.0), Vector3.ZERO))
			_attach(node, _mesh(outer, Color(tint, 0.6) if tint.a > 0.0 else Color(1.0, 0.45, 0.1, 0.6), Vector3.ZERO))
			trail_color = tint if tint.a > 0.0 else Color("ff7a1a")
		"arrow":
			var shaft := BoxMesh.new()
			shaft.size = Vector3(0.025, 0.025, 0.7)
			var mi := MeshInstance3D.new()
			mi.mesh = shaft
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("6b4428")
			mi.material_override = m
			node.add_child(mi)
			var tip := _mesh(SphereMesh.new(), Color(tint, 0.9) if tint.a > 0.0 else Color(0.7, 1.0, 0.8, 0.9), Vector3(0, 0, 0.35))
			tip.scale = Vector3.ONE * 0.12
			_attach(node, tip)
			trail_color = tint if tint.a > 0.0 else Color("b8ffcc")
		"holy":
			var s := SphereMesh.new()
			s.radius = 0.2
			s.height = 0.4
			_attach(node, _mesh(s, Color(tint, 1.0) if tint.a > 0.0 else Color(1.0, 0.95, 0.7, 1.0), Vector3.ZERO))
			trail_color = tint if tint.a > 0.0 else Color("fff2b0")
		_:
			var s2 := SphereMesh.new()
			s2.radius = 0.16
			s2.height = 0.32
			_attach(node, _mesh(s2, Color(tint, 1.0) if tint.a > 0.0 else Color(0.6, 0.85, 1.0, 1.0), Vector3.ZERO))
			trail_color = tint if tint.a > 0.0 else Color("8fd0ff")
	var trail := _particles(Vector3.ZERO, trail_color, 36, 0.16, 0.3, 0.35, Vector3.ZERO, 180.0, false)
	trail.local_coords = false
	remove_child(trail)
	node.add_child(trail)
	node.look_at_from_position(from, to, Vector3.UP)
	var tw := node.create_tween()
	var arc := from.lerp(to, 0.5) + Vector3(0, 0.6 if kind == "fireball" else 0.15, 0)
	tw.tween_method(func(t: float) -> void:
		var a := from.lerp(arc, t)
		var b := arc.lerp(to, t)
		node.position = a.lerp(b, t), 0.0, 1.0, duration)
	await tw.finished
	trail.emitting = false
	for child in node.get_children():
		if child is MeshInstance3D:
			child.visible = false
	get_tree().create_timer(0.5).timeout.connect(node.queue_free)


func _attach(parent: Node3D, mi: MeshInstance3D) -> void:
	remove_child(mi)
	parent.add_child(mi)


## Fire explosion at the target.
func explosion(pos: Vector3) -> void:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	var mi := _mesh(s, Color(1.0, 0.6, 0.15, 0.85), pos)
	mi.scale = Vector3.ONE * 0.3
	var mat: StandardMaterial3D = mi.material_override
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 2.4, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color", Color(0.6, 0.15, 0.05, 0.0), 0.4)
	tw.chain().tween_callback(mi.queue_free)
	burst(pos, Color("ffb347"), 30, 5.0, 0.16)
	burst(pos, Color("ff5a1a"), 20, 3.5, 0.22)


## A potion (red = health, blue = mana) that rises, then bursts into sparkles.
func potion(pos: Vector3, mana: bool = false) -> void:
	var flask := Node3D.new()
	flask.position = pos
	add_child(flask)
	var body := SphereMesh.new()
	body.radius = 0.14
	body.height = 0.28
	_attach(flask, _mesh(body, Color(0.25, 0.5, 1.0, 0.95) if mana else Color(1.0, 0.2, 0.3, 0.95), Vector3.ZERO, false))
	var neck := CylinderMesh.new()
	neck.top_radius = 0.04
	neck.bottom_radius = 0.05
	neck.height = 0.12
	_attach(flask, _mesh(neck, Color(0.9, 0.95, 1.0, 0.8), Vector3(0, 0.17, 0), false))
	var tw := flask.create_tween()
	tw.tween_property(flask, "position:y", pos.y + 0.6, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(flask, "rotation:z", 0.8, 0.35)
	tw.tween_callback(func() -> void:
		burst(flask.position, Color("8ab8ff") if mana else Color("ff7a8a"), 16, 2.0, 0.1)
		flask.queue_free())
