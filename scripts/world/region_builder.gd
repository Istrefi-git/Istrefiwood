extends "res://scripts/world/area_builder.gd"
## Builds the big outdoor places at runtime: the snowy city of Frostheim and
## the wilds around it (Skyggenes skog, Frostfjellene, De gamle ruinene) and
## Greenvale's outlands. Layout data (houses, streets) comes from the place's
## `layout` in area_catalog.gd; everything else is scattered with a fixed seed
## so a place always looks the same.

const Kit := preload("res://scripts/world/village_kit.gd")
const NP := preload("res://scripts/world/nordic_props.gd")
const SnowShader := preload("res://assets/shaders/snow_ground.gdshader")

## Streets: [from (x, z), to (x, z), width]. Scatter stays off them.
var _streets: Array = []


func build(area_data: Resource) -> void:
	_begin(area_data)
	match str(area.theme):
		"frostheim":
			_build_frostheim()
		"glodhavn":
			_build_glodhavn()
		_:
			_build_frostheim()
	_finish()


# -----------------------------------------------------------------------------
# Shared outdoor helpers
# -----------------------------------------------------------------------------

func _ground(colors: Array, patch_amount: float, sparkle: float) -> void:
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var plane := PlaneMesh.new()
	plane.size = area.size + Vector2(90, 90)
	ground.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = SnowShader
	mat.set_shader_parameter("color_dark", colors[0])
	mat.set_shader_parameter("color_mid", colors[1])
	mat.set_shader_parameter("color_light", colors[2])
	mat.set_shader_parameter("color_patch", colors[3])
	mat.set_shader_parameter("patch_amount", patch_amount)
	mat.set_shader_parameter("sparkle", sparkle)
	ground.material_override = mat
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	_ground_collider()


## A street or path: border, surface and (phase 9) soft irregular edges.
## In the snow (Frostheim, Frostfjellene) old cobbles show through the
## trodden snow; elsewhere the edges are worn earth.
func _street(from: Vector2, to: Vector2, width: float, color: Color, border: Color) -> void:
	_streets.append([from, to, width])
	var delta := to - from
	var length := delta.length()
	var mid := (from + to) * 0.5
	var rot_y := rad_to_deg(atan2(-delta.y, delta.x))
	PropFactory.add_box(_nav_region, Vector3(length + 0.3, 0.02, width + 0.4), border,
		Vector3(mid.x, 0.01, mid.y), Vector3(0, rot_y, 0))
	PropFactory.add_box(_nav_region, Vector3(length, 0.02, width), color,
		Vector3(mid.x, 0.03, mid.y), Vector3(0, rot_y, 0))
	if length < 0.5:
		return
	var snowy := str(area.theme) in ["frostheim", "frostfjell"]
	var dir := delta / length
	var side := Vector2(-dir.y, dir.x)
	var edge_col := border.lerp(color, 0.45)
	for i in int(length / 0.9) + 1:
		var along := from + dir * minf(length, i * 0.9 + _rng.randf() * 0.4)
		for sd: float in [-1.0, 1.0]:
			var p := along + side * sd * (width * 0.5 + _rng.randf_range(-0.1, 0.15))
			if _is_free(p, 0.2) or not snowy:
				var r := _rng.randf_range(0.3, 0.55)
				PropFactory.add_cylinder(_nav_region, r, r + 0.1, 0.02, edge_col, Vector3(p.x, 0.016, p.y), 8)
	if snowy:
		# Old cobbles showing through the trodden snow.
		for i in int(length * width * 0.35):
			var p := from + dir * _rng.randf() * length + side * _rng.randf_range(-0.42, 0.42) * width
			var c := Color("8a8f98").lerp(Color("a9aeb6"), _rng.randf())
			PropFactory.add_cylinder(_nav_region, _rng.randf_range(0.14, 0.24), 0.26, 0.03, c, Vector3(p.x, 0.04, p.y), 6, Vector3(0, _rng.randf() * 60.0, 0))


func _distance_to_streets(p: Vector2) -> float:
	var best := INF
	for s: Array in _streets:
		var closest := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		best = minf(best, p.distance_to(closest) - float(s[2]) * 0.5)
	return best


## Free of reserved spots and streets.
func _clear(p: Vector2, margin: float) -> bool:
	return _is_free(p, margin) and _distance_to_streets(p) >= margin


## A random clear spot inside the place, at least `edge` from the border.
func _clear_spot(edge: float, margin: float, tries: int = 60) -> Variant:
	for i in tries:
		var p := Vector2(_rng.randf_range(-_half.x + edge, _half.x - edge), _rng.randf_range(-_half.y + edge, _half.y - edge))
		if _clear(p, margin):
			return p
	return null


func _snowfall(amount: int, color: Color = Color(1, 1, 1, 0.9), size: float = 0.09, fall: float = 1.2) -> void:
	var p := CPUParticles3D.new()
	p.name = "Snowfall"
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(_half.x + 6, 0.5, _half.y + 6)
	p.position = Vector3(0, 10.0, 0)
	p.direction = Vector3(0.3, -1, 0.15)
	p.spread = 15.0
	p.gravity = Vector3(0, -0.05, 0)
	p.initial_velocity_min = fall * 0.8
	p.initial_velocity_max = fall * 1.2
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	quad.material = mat
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


## Phase 10: volcanoes far away (Askelandet): dark cones with a glowing
## crater and a plume of smoke.
func _volcanoes(count: int, distance: float) -> void:
	for i in count:
		var t := float(i) / float(maxi(1, count))
		var a := lerpf(PI * 0.95, PI * 1.55, t) + _rng.randf_range(-0.04, 0.04)
		var r := distance + _rng.randf_range(0.0, 14.0)
		var pos := Vector3(cos(a) * r * (_half.x / 30.0), 0, sin(a) * r * (_half.y / 30.0))
		var h := _rng.randf_range(16.0, 30.0)
		var radius := h * _rng.randf_range(0.8, 1.1)
		var top := radius * 0.22
		PropFactory.add_cylinder(self, top, radius, h, Color("2e2624").darkened(_rng.randf_range(0.0, 0.2)), pos + Vector3(0, h * 0.5 - 1.0, 0), 8)
		if i % 2 == 0:
			PropFactory.add_cylinder(self, top * 0.8, top * 0.8, 0.3, Color("ff5a1a"), pos + Vector3(0, h - 0.95, 0), 8, Vector3.ZERO, 3.0)
			for k in 4:
				PropFactory.add_box(self, Vector3(0.8, h * 0.5, 0.6), Color("ff6a2a"),
					pos + Vector3(cos(k * 1.7) * radius * 0.35, h * 0.62, sin(k * 1.7) * radius * 0.35),
					Vector3(0, -rad_to_deg(k * 1.7), 12.0 * (1 if k % 2 == 0 else -1)), 1.6)
			var smoke := PropFactory.add_sphere(self, top * 2.2, Color(0.25, 0.22, 0.22), pos + Vector3(0, h + top * 2.0, 0), Vector3(1.6, 1.0, 1.4), 8)
			smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Snow-capped mountains far outside the walls (only seen in the distance).
func _mountains(count: int, distance: float, color: Color, snow: Color) -> void:
	for i in count:
		var t := float(i) / float(count)
		# Only behind the far sides (-X and -Z): the camera looks that way.
		var a := lerpf(PI * 0.95, PI * 1.55, t) + _rng.randf_range(-0.04, 0.04)
		var r := distance + _rng.randf_range(0.0, 14.0)
		var pos := Vector3(cos(a) * r * (_half.x / 30.0), 0, sin(a) * r * (_half.y / 30.0))
		var h := _rng.randf_range(16.0, 30.0)
		var radius := h * _rng.randf_range(0.7, 1.0)
		PropFactory.add_cylinder(self, 0.0, radius, h, color.darkened(_rng.randf_range(0.0, 0.15)), pos + Vector3(0, h * 0.5 - 1.0, 0), 7)
		PropFactory.add_cylinder(self, 0.0, radius * 0.38, h * 0.38, snow, pos + Vector3(0, h * 0.81 - 1.0, 0), 7)


func _house_from(data: Dictionary) -> void:
	var size: Vector3 = data["size"]
	var options := {"sign_text": str(data.get("sign", "")), "lit": data.get("lit", true)}
	if data.has("banner"):
		options["banner"] = Color(str(data["banner"]))
	if data.has("wall"):
		options["wall"] = Color(str(data["wall"]))
	if data.has("roof"):
		options["roof"] = Color(str(data["roof"]))
	# Phase 9: shop icons on the signs, per-house variation, stone ground
	# floors on the hall and the smithy.
	var icons := {"frostheim_vapen": "sverd", "frostheim_rustning": "skjold", "frostheim_alkymist": "flaske",
		"frostheim_vertshus": "krus", "frostheim_smie": "hammer"}
	# Phase 10: Glødhavn's houses look like Frostheim's of the same trade.
	var target := str(data.get("area", "")).replace("glodhavn_", "frostheim_")
	options["sign_icon"] = icons.get(target, "")
	var at: Vector2 = data["pos"]
	options["seed"] = int(at.x * 37.0 + at.y * 101.0 + 5000.0)
	if target in ["frostheim_hall", "frostheim_smie", "frostheim_rustning"]:
		options["style"] = "stone"
	elif not data.has("wall"):
		options["style"] = "log"
	var house := NP.create_longhouse(size.x, size.y, size.z, options)
	var pos: Vector2 = data["pos"]
	_place(house, pos, float(data.get("rot", 0.0)), Vector2(size.x, size.y).length() * 0.5 + 0.8)
	# A short path from the door to the street.
	var r := deg_to_rad(float(data.get("rot", 0.0)))
	var out := Vector2(sin(r), cos(r))
	var door := pos + out * (size.y * 0.5 + 0.5)
	var reach := float(data.get("path", 3.0))
	var ashy := str(area.theme) == "glodhavn"
	_street(door, door + out * reach, 1.6, Color("5e5650") if ashy else Color("858b94"), Color("3e3834") if ashy else Color("5c626b"))
	_shop_front(target, pos, float(data.get("rot", 0.0)), size)


## Phase 9: each Frostheim shop shows its trade outside the door, beside
## the path so the entrance stays clear.
func _shop_front(target: String, pos: Vector2, rot: float, size: Vector3) -> void:
	var hw := size.x * 0.5
	var front := size.y * 0.5 + 1.5
	var r := deg_to_rad(rot)
	var to_world := func(local: Vector2) -> Vector2:
		return pos + Vector2(local.x * cos(r) + local.y * sin(r), -local.x * sin(r) + local.y * cos(r))
	match target:
		"frostheim_vapen":
			_place(NP.create_weapon_rack(), to_world.call(Vector2(-(hw - 1.3), front)), rot, 1.3)
			var barrel := PropFactory.create_barrel()
			_place(barrel, to_world.call(Vector2(hw - 1.0, front - 0.3)), rot, 0.5)
			PropFactory.add_cylinder_collider(barrel, 0.4, 1.0, Vector3(0, 0.5, 0))
			Kit.sword(barrel, Vector3(0.1, 1.1, 0), Vector3(0, 0, 12))
			Kit.axe(barrel, Vector3(-0.12, 1.0, 0.05), Vector3(0, 30, -10))
		"frostheim_rustning":
			_place(Kit.armour_stand(NP.STEEL, Color("2f5a8a")), to_world.call(Vector2(-(hw - 1.0), front)), rot, 0.6)
			_place(Kit.armour_stand(Color("8a8f98"), Color("8a2f2f")), to_world.call(Vector2(-(hw - 2.1), front)), rot, 0.6)
		"frostheim_alkymist":
			var pot := NP.create_cauldron(Color("7dff9a"))
			pot.add_child(Kit._steam(Vector3(0, 1.1, 0), Color(0.75, 1.0, 0.8, 0.5)))
			_place(pot, to_world.call(Vector2(-(hw - 1.2), front)), rot, 0.9)
		"frostheim_smie":
			var hearth := NP.create_brazier()
			hearth.add_child(Kit.sparks(Vector3(0, 1.3, 0)))
			var hp: Vector2 = to_world.call(Vector2(-(hw - 1.1), front))
			_place(hearth, hp, rot, 0.8)
			_flicker(_light(Vector3(hp.x, 1.6, hp.y), Color(1.0, 0.55, 0.25), 1.4, 6.0), 1.4)
			_place(NP.create_anvil(), to_world.call(Vector2(-(hw - 2.5), front + 0.2)), rot + 20.0, 0.7)
		"frostheim_vertshus":
			for sx: float in [-1.0, 1.0]:
				_place(Kit.inn_table(_rng), to_world.call(Vector2(sx * (hw - 1.6), front + 0.3)), rot, 1.1)
		"frostheim_hall":
			for sx2: float in [-1.0, 1.0]:
				_place(NP.create_brazier(), to_world.call(Vector2(sx2 * 2.3, front + 0.2)), 0.0, 0.7)


# -----------------------------------------------------------------------------
# Frostheim
# -----------------------------------------------------------------------------

func _build_frostheim() -> void:
	# Phase 9: cold, clear winter light. A low warm-white sun, blue sky
	# light in the shadows; the warm windows and fires stand out against it.
	_environment(Color("a6c0dc"), Color("7f9cd0"), 0.62, Color("cfdcec"), 0.0032, Color("fff0dc"), 0.98)
	_ground([Color("b9c7da"), Color("d0dbe8"), Color("e8eef6"), Color("9fb0c6")], 0.3, 0.8)
	var h := _half
	var layout: Dictionary = area.layout
	var plaza: Vector2 = layout.get("plaza", Vector2(0, -4))
	var plaza_r := float(layout.get("plaza_radius", 8.5))
	var street := Color("858b94")
	var street_edge := Color("5c626b")

	# Streets: the long road from the south gate to the north gate and the
	# cross street between the west and east gates.
	_street(Vector2(0, h.y + 2), Vector2(0, -h.y - 2), 3.8, street, street_edge)
	_street(Vector2(-h.x - 2, plaza.y), Vector2(h.x + 2, plaza.y), 3.4, street, street_edge)
	# Plaza: wide paved circle with a darker ring and a snowy statue.
	PropFactory.add_cylinder(_nav_region, plaza_r + 0.4, plaza_r + 0.4, 0.05, street_edge, Vector3(plaza.x, 0.035, plaza.y), 40)
	PropFactory.add_cylinder(_nav_region, plaza_r, plaza_r, 0.06, Color("b3bac4"), Vector3(plaza.x, 0.05, plaza.y), 40)
	PropFactory.add_cylinder(_nav_region, plaza_r * 0.55, plaza_r * 0.55, 0.065, Color("a2a9b3"), Vector3(plaza.x, 0.06, plaza.y), 32)
	# Phase 9: rings of flagstones (each a little different) and snow
	# drifted along the rim.
	var ring_r := 2.9
	while ring_r < plaza_r - 0.3:
		var n_slabs := int(TAU * ring_r / 1.05)
		var turn := _rng.randf() * TAU
		for k in n_slabs:
			var a := turn + k * TAU / n_slabs
			var sp := plaza + Vector2(cos(a), sin(a)) * ring_r
			var shade := Color("b3bac4").darkened(_rng.randf_range(-0.06, 0.14))
			PropFactory.add_box(_nav_region, Vector3(0.9, 0.04, TAU * ring_r / n_slabs - 0.08), shade,
				Vector3(sp.x, 0.09, sp.y), Vector3(0, -rad_to_deg(a), 0))
		ring_r += 1.0
	for k2 in 14:
		var a2 := _rng.randf() * TAU
		var dp := plaza + Vector2(cos(a2), sin(a2)) * (plaza_r + 0.2)
		if _distance_to_streets(dp) > 0.8:
			PropFactory.add_sphere(_nav_region, _rng.randf_range(0.5, 0.9), NP.SNOW, Vector3(dp.x, 0.0, dp.y), Vector3(1.5, 0.4, 1.0), 6)
	_reserved.append([plaza, 2.6])
	_place(NP.create_statue(), plaza, 20.0)
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		var bp := plaza + Vector2(cos(a), sin(a)) * (plaza_r * 0.62)
		_place(NP.create_brazier(), bp, 0.0, 0.9)
		var light := _light(Vector3(bp.x, 1.9, bp.y), Color(1.0, 0.62, 0.3), 1.6, 8.0)
		_flicker(light, 1.6)
	var stalls := [
		[plaza + Vector2(-5.6, -4.6), 35.0, Color("2f5a8a"), [Color("e2433b"), Color("ffcf3a"), Color("c4ccd6")]],
		[plaza + Vector2(5.6, -4.6), -35.0, Color("8a2f2f"), [Color("8fd0ff"), Color("eee6d2"), Color("7dbb5a")]],
		[plaza + Vector2(-5.8, 4.6), 145.0, Color("5a7a3a"), [Color("b36bff"), Color("ff9a2e"), Color("e8dcc0")]],
	]
	for s: Array in stalls:
		_place(NP.create_stall(s[2], s[3]), s[0], s[1], 1.9)

	for data: Dictionary in layout.get("houses", []):
		_house_from(data)

	_frostheim_walls()

	# Torches along the streets, banners on the main road.
	for z in range(int(h.y) - 4, -int(h.y) + 2, -8):
		for sx: float in [-1.0, 1.0]:
			var tp := Vector2(sx * 2.9, float(z))
			if _is_free(tp, 0.3) and absf(z - plaza.y) > plaza_r + 1.0:
				_place(NP.create_torch_post(), tp, 0.0, 0.4)
	for x in range(-int(h.x) + 5, int(h.x) - 3, 8):
		for sz: float in [-1.0, 1.0]:
			var tp2 := Vector2(float(x), plaza.y + sz * 2.7)
			if _is_free(tp2, 0.3) and absf(x - plaza.x) > plaza_r + 1.0:
				_place(NP.create_torch_post(), tp2, 0.0, 0.4)
	for z2: float in [h.y - 9.0, h.y - 17.0, -h.y + 9.0]:
		for sx2: float in [-1.0, 1.0]:
			var bp2 := Vector2(sx2 * 3.4, z2)
			if _is_free(bp2, 0.3):
				_place(NP.create_banner_pole(Color("2f5a8a") if sx2 < 0 else Color("8a2f2f")), bp2, 90.0 if sx2 < 0 else -90.0, 0.4)

	# Ice on the streets (the frozen gutters), wood piles, carts and barrels.
	for k in 10:
		var ip := Vector2(_rng.randf_range(-1.2, 1.2), _rng.randf_range(-h.y + 4, h.y - 4))
		if k % 2 == 1:
			ip = Vector2(_rng.randf_range(-h.x + 4, h.x - 4), plaza.y + _rng.randf_range(-1.0, 1.0))
		if ip.distance_to(plaza) > plaza_r + 1.0:
			var ice := NP.create_ice_patch(Vector2(_rng.randf_range(1.2, 2.4), _rng.randf_range(0.8, 1.6)))
			ice.position = Vector3(ip.x, 0, ip.y)
			ice.rotation_degrees.y = _rng.randf() * 180.0
			add_child(ice)
	var props := 0
	var tries := 0
	while props < 30 and tries < 500:
		tries += 1
		var spot: Variant = _clear_spot(2.0, 1.2, 1)
		if spot == null:
			continue
		var p: Vector2 = spot
		var node: Node3D
		match props % 6:
			0: node = NP.create_wood_pile()
			1: node = NP.create_cart()
			2: node = PropFactory.create_storage_pile(_rng)
			3: node = NP.create_snow_pile(_rng, _rng.randf_range(0.9, 1.5))
			4: node = PropFactory.create_barrel()
			_: node = NP.create_snow_pile(_rng, 1.0)
		_place(node, p, _rng.randf() * 360.0, 1.2)
		if props % 6 == 4:
			PropFactory.add_cylinder_collider(node, 0.4, 1.0, Vector3(0, 0.5, 0))
		props += 1
	# Phase 9: winter life: sleds and snowmen, dry grass, twigs and stones
	# poking out of the snow along the walls and streets.
	var extras := 0
	tries = 0
	while extras < 7 and tries < 300:
		tries += 1
		var spot3: Variant = _clear_spot(2.5, 1.4, 1)
		if spot3 == null:
			continue
		var p3: Vector2 = spot3
		var thing: Node3D = NP.create_snowman(_rng) if extras % 3 == 0 else NP.create_sled(_rng)
		_place(thing, p3, _rng.randf_range(-40.0, 40.0) if extras % 3 == 0 else _rng.randf() * 360.0, 1.2)
		extras += 1
	var Foliage := preload("res://scripts/world/foliage.gd")
	var keep := func(q: Vector2) -> bool:
		return absf(q.x) < h.x - 1.0 and absf(q.y) < h.y - 1.0 and _clear(q, 0.3)
	var pick := func() -> Variant:
		return Vector2(_rng.randf_range(-h.x + 2, h.x - 2), _rng.randf_range(-h.y + 2, h.y - 2))
	var dry := Foliage.clumps(pick, 70, Vector2i(3, 7), 0.9, _rng, keep)
	Foliage.scatter(self, "snow_grass", dry, _rng, [Color("b8a878"), Color("a6996a"), Color("c9bb8a"), Color("8f9a6a")], Vector2(0.8, 1.3))
	var bits := Foliage.clumps(pick, 50, Vector2i(1, 3), 1.2, _rng, keep)
	Foliage.scatter(self, "twig", bits.slice(0, bits.size() / 2), _rng, [Color.WHITE], Vector2(0.7, 1.1), 0.0)
	Foliage.scatter(self, "pebble", bits.slice(bits.size() / 2), _rng, [Color("8d939c"), Color("6f7782"), Color("a2a8b1")], Vector2(0.8, 1.6), 0.0)
	# Snowy pines in the gaps between houses.
	var pines := 0
	tries = 0
	while pines < 26 and tries < 600:
		tries += 1
		var spot2: Variant = _clear_spot(2.5, 2.0, 1)
		if spot2 == null:
			continue
		var p2: Vector2 = spot2
		if p2.distance_to(plaza) < plaza_r + 3.0:
			continue
		_place(NP.create_snowy_pine(_rng), p2, _rng.randf() * 360.0, 1.6)
		pines += 1

	# Pines and mountains outside the walls.
	for i in 40:
		var t := float(i) / 40.0
		var outside := Vector2.ZERO
		if t < 0.5:
			outside = Vector2(_rng.randf_range(-h.x - 10, h.x + 6), -h.y - _rng.randf_range(3.0, 10.0))
		else:
			outside = Vector2(-h.x - _rng.randf_range(3.0, 10.0), _rng.randf_range(-h.y - 8, h.y + 6))
		var pine := NP.create_snowy_pine(_rng)
		pine.scale = Vector3.ONE * _rng.randf_range(1.2, 1.8)
		pine.position = Vector3(outside.x, 0, outside.y)
		_nav_region.add_child(pine)
	_mountains(12, 62.0, Color("7d8a9c"), Color("f4f8ff"))
	_snowfall(520)


## Phase 10: Glødhavn, the ash-grey fortress town of Askelandet. Built like
## Frostheim (streets, plaza, houses, walls and four gates) but in basalt and
## ash under a red sky, with a lava fountain on the plaza.
func _build_glodhavn() -> void:
	_environment(Color("4a3c3a"), Color("988e94"), 0.62, Color("5a4e4c"), 0.004, Color("ffe2cc"), 0.95)
	_ground([Color("3e3a38"), Color("4e4946"), Color("5e5854"), Color("4a3c36")], 0.35, 0.0)
	var h := _half
	var layout: Dictionary = area.layout
	var plaza: Vector2 = layout.get("plaza", Vector2(0, -3))
	var plaza_r := float(layout.get("plaza_radius", 8.0))
	var street := Color("5e5650")
	var street_edge := Color("3e3834")
	_street(Vector2(0, h.y + 2), Vector2(0, -h.y - 2), 3.8, street, street_edge)
	_street(Vector2(-h.x - 2, plaza.y), Vector2(h.x + 2, plaza.y), 3.4, street, street_edge)
	PropFactory.add_cylinder(_nav_region, plaza_r + 0.4, plaza_r + 0.4, 0.05, Color("2e2826"), Vector3(plaza.x, 0.035, plaza.y), 40)
	PropFactory.add_cylinder(_nav_region, plaza_r, plaza_r, 0.06, Color("6a625c"), Vector3(plaza.x, 0.05, plaza.y), 40)
	var ring_r := 3.4
	while ring_r < plaza_r - 0.3:
		var n_slabs := int(TAU * ring_r / 1.05)
		var turn := _rng.randf() * TAU
		for k in n_slabs:
			var a := turn + k * TAU / n_slabs
			var sp := plaza + Vector2(cos(a), sin(a)) * ring_r
			PropFactory.add_box(_nav_region, Vector3(0.9, 0.04, TAU * ring_r / n_slabs - 0.08), Color("5a524c").darkened(_rng.randf_range(-0.08, 0.15)),
				Vector3(sp.x, 0.09, sp.y), Vector3(0, -rad_to_deg(a), 0))
		ring_r += 1.0
	# The lava fountain: a stone basin with glowing lava and a black obelisk.
	_reserved.append([plaza, 3.0])
	var fountain := Node3D.new()
	PropFactory.add_cylinder(fountain, 2.6, 2.8, 0.7, Color("3a3430"), Vector3(0, 0.35, 0), 20)
	PropFactory.add_cylinder(fountain, 2.2, 2.2, 0.72, Color("f0480c"), Vector3(0, 0.38, 0), 20, Vector3.ZERO, 1.5)
	PropFactory.add_cylinder(fountain, 0.9, 1.1, 0.9, Color("2a2422"), Vector3(0, 0.6, 0), 10)
	PropFactory.add_prism(fountain, Vector3(0.9, 3.6, 0.9), Color("15121a"), Vector3(0, 2.8, 0), Vector3(0, 45, 0))
	PropFactory.add_box(fountain, Vector3(0.06, 2.0, 0.06), Color("ffb04a"), Vector3(0, 2.6, 0.32), Vector3(0, 0, 0), 2.4)
	PropFactory.add_cylinder_collider(fountain, 2.8, 2.0, Vector3(0, 1.0, 0))
	_place(fountain, plaza, 0.0)
	var glow := _light(Vector3(plaza.x, 1.6, plaza.y), Color(1.0, 0.45, 0.15), 2.6, 12.0)
	_flicker(glow, 2.6)
	for i in 4:
		var a2 := PI * 0.25 + i * PI * 0.5
		var bp := plaza + Vector2(cos(a2), sin(a2)) * (plaza_r * 0.66)
		_place(NP.create_brazier(), bp, 0.0, 0.9)
		var light := _light(Vector3(bp.x, 1.9, bp.y), Color(1.0, 0.55, 0.25), 1.5, 8.0)
		_flicker(light, 1.5)
	var stalls := [
		[plaza + Vector2(-5.6, -4.6), 35.0, Color("6a2a1a"), [Color("ff7a2a"), Color("e8d8b0"), Color("8a8a8a")]],
		[plaza + Vector2(5.6, -4.6), -35.0, Color("2a2a3a"), [Color("ff4a6a"), Color("ffcf3a"), Color("c8c0b0")]],
		[plaza + Vector2(5.8, 4.6), -145.0, Color("5a4a2a"), [Color("d8d06a"), Color("ff9a2e"), Color("a0a0a0")]],
	]
	for st: Array in stalls:
		_place(NP.create_stall(st[2], st[3]), st[0], st[1], 1.9)
	for data: Dictionary in layout.get("houses", []):
		_house_from(data)
	_frostheim_walls()
	for z in range(int(h.y) - 4, -int(h.y) + 2, -8):
		for sx: float in [-1.0, 1.0]:
			var tp := Vector2(sx * 2.9, float(z))
			if _is_free(tp, 0.3) and absf(z - plaza.y) > plaza_r + 1.0:
				_place(NP.create_torch_post(), tp, 0.0, 0.4)
	for x in range(-int(h.x) + 5, int(h.x) - 3, 8):
		for sz: float in [-1.0, 1.0]:
			var tp2 := Vector2(float(x), plaza.y + sz * 2.7)
			if _is_free(tp2, 0.3) and absf(x - plaza.x) > plaza_r + 1.0:
				_place(NP.create_torch_post(), tp2, 0.0, 0.4)
	for z2: float in [h.y - 9.0, h.y - 17.0, -h.y + 9.0]:
		for sx2: float in [-1.0, 1.0]:
			var bp2 := Vector2(sx2 * 3.4, z2)
			if _is_free(bp2, 0.3):
				_place(NP.create_banner_pole(Color("8a2a1a") if sx2 < 0 else Color("2a2430")), bp2, 90.0 if sx2 < 0 else -90.0, 0.4)
	var props := 0
	var tries := 0
	while props < 30 and tries < 500:
		tries += 1
		var spot: Variant = _clear_spot(2.0, 1.2, 1)
		if spot == null:
			continue
		var p: Vector2 = spot
		var node: Node3D
		match props % 5:
			0: node = NP.create_wood_pile()
			1: node = NP.create_cart()
			2: node = PropFactory.create_storage_pile(_rng)
			3: node = PropFactory.create_rock(_rng, _rng.randf_range(0.6, 1.0))
			_: node = PropFactory.create_barrel()
		_place(node, p, _rng.randf() * 360.0, 1.2)
		if props % 5 == 4:
			PropFactory.add_cylinder_collider(node, 0.4, 1.0, Vector3(0, 0.5, 0))
		props += 1
	var Foliage := preload("res://scripts/world/foliage.gd")
	var keep := func(q: Vector2) -> bool:
		return absf(q.x) < h.x - 1.0 and absf(q.y) < h.y - 1.0 and _clear(q, 0.3)
	var pick := func() -> Variant:
		return Vector2(_rng.randf_range(-h.x + 2, h.x - 2), _rng.randf_range(-h.y + 2, h.y - 2))
	var dry := Foliage.clumps(pick, 50, Vector2i(3, 6), 0.9, _rng, keep)
	Foliage.scatter(self, "snow_grass", dry, _rng, [Color("6a6048"), Color("5a5240"), Color("7a6a50")], Vector2(0.8, 1.2))
	var bits := Foliage.clumps(pick, 50, Vector2i(1, 3), 1.2, _rng, keep)
	Foliage.scatter(self, "pebble", bits, _rng, [Color("2e2826"), Color("3e3632"), Color("5a3a2a")], Vector2(0.8, 1.6), 0.0)
	# Glowing cracks between the houses.
	for k3 in 24:
		var spot4: Variant = _clear_spot(2.0, 0.8, 1)
		if spot4 == null:
			continue
		var p4: Vector2 = spot4
		PropFactory.add_box(self, Vector3(_rng.randf_range(0.6, 1.4), 0.03, 0.07), Color("ff5a1a"), Vector3(p4.x, 0.03, p4.y),
			Vector3(0, _rng.randf() * 180.0, 0), 1.5)
	# Charred trees and volcanoes outside the walls.
	for i in 36:
		var t := float(i) / 36.0
		var outside := Vector2.ZERO
		if t < 0.5:
			outside = Vector2(_rng.randf_range(-h.x - 10, h.x + 6), -h.y - _rng.randf_range(3.0, 10.0))
		else:
			outside = Vector2(-h.x - _rng.randf_range(3.0, 10.0), _rng.randf_range(-h.y - 8, h.y + 6))
		var tree := Node3D.new()
		var sc := _rng.randf_range(1.0, 1.6)
		PropFactory.add_cylinder(tree, 0.1 * sc, 0.3 * sc, 3.0 * sc, Color("1e1918"), Vector3(0, 1.5 * sc, 0), 6)
		for k4 in 3:
			var a4 := k4 * TAU / 3.0 + _rng.randf()
			PropFactory.add_cylinder(tree, 0.02 * sc, 0.08 * sc, 1.3 * sc, Color("1e1918"),
				Vector3(cos(a4) * 0.35 * sc, 2.0 * sc, sin(a4) * 0.35 * sc), 5, Vector3(rad_to_deg(sin(a4)) * 0.9, 0, -rad_to_deg(cos(a4)) * 0.9))
		tree.position = Vector3(outside.x, 0, outside.y)
		_nav_region.add_child(tree)
	_volcanoes(10, 60.0)
	_snowfall(360, Color(0.42, 0.4, 0.38, 0.85), 0.07, 0.45)
	_motes(Color(1.0, 0.5, 0.15, 0.85), 60)
	_ash_over_snow(self)


## Stone walls round the city with gaps for the four gates. The far walls
## (north and west) are tall; the near ones stay low so the camera sees over.
func _frostheim_walls() -> void:
	var h := _half
	var layout: Dictionary = area.layout
	var plaza: Vector2 = layout.get("plaza", Vector2(0, -4))
	var gap := 3.4
	# North (far): two segments around the north gate.
	for sx: float in [-1.0, 1.0]:
		var length := h.x - gap
		var wall := NP.create_wall(length, 3.2)
		_place(wall, Vector2(sx * (gap + length * 0.5), -h.y - 0.4), 0.0)
	# South (near, low).
	for sx: float in [-1.0, 1.0]:
		var length2 := h.x - gap
		_place(NP.create_wall(length2, 0.9, 0.7), Vector2(sx * (gap + length2 * 0.5), h.y + 0.4), 0.0)
	# West (far, tall) and east (near, low) with gaps at the cross street.
	var north_len := (plaza.y - gap) - (-h.y)
	var south_len := h.y - (plaza.y + gap)
	_place(NP.create_wall(north_len, 3.2), Vector2(-h.x - 0.4, -h.y + north_len * 0.5), 90.0)
	_place(NP.create_wall(south_len, 3.2), Vector2(-h.x - 0.4, h.y - south_len * 0.5), 90.0)
	_place(NP.create_wall(north_len, 0.9, 0.7), Vector2(h.x + 0.4, -h.y + north_len * 0.5), 90.0)
	_place(NP.create_wall(south_len, 0.9, 0.7), Vector2(h.x + 0.4, h.y - south_len * 0.5), 90.0)
	# Gates.
	var gates: Dictionary = layout.get("gates", {})
	_place(NP.create_city_gate(str(gates.get("north", "NORD"))), Vector2(0, -h.y - 0.4), 0.0)
	_place(NP.create_city_gate("", 4.6, true), Vector2(0, h.y + 0.4), 0.0)
	_place(NP.create_city_gate(str(gates.get("west", "VEST"))), Vector2(-h.x - 0.4, plaza.y), 90.0)
	_place(NP.create_city_gate(str(gates.get("east", "ØST")), 4.6, true), Vector2(h.x + 0.4, plaza.y), -90.0)
	for gp: Vector2 in [Vector2(0, -h.y), Vector2(0, h.y), Vector2(-h.x, plaza.y), Vector2(h.x, plaza.y)]:
		var light := _light(Vector3(gp.x, 3.2, gp.y), Color(1.0, 0.65, 0.35), 1.4, 9.0)
		_flicker(light, 1.4)
