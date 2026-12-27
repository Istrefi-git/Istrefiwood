extends "res://scripts/battle/arena_stage.gd"
## The battle backdrops of the green lands and the everyday places:
##   "forest"  - a sunny glade by Greenvale (a dusky old wood for the boss),
##   "valley"  - Ravnedalen: golden autumn moor with a ring of standing stones,
##   "house"   - the inside of an old timber house,
##   "cave"    - a den lit by a camp fire, crystals and a gap to the sky.
## The other regions are in arena_north.gd.


func build(boss: bool, theme: String = "forest") -> void:
	_rng.seed = 4242 if boss else 1717
	match theme:
		"house":
			_build_house()
		"cave":
			_build_cave(boss)
		"valley":
			_build_valley(boss)
		_:
			if boss:
				_build_old_wood()
			else:
				_build_glade()


# -----------------------------------------------------------------------------
# Greenvale
# -----------------------------------------------------------------------------

func _build_glade() -> void:
	_stage({
		"haze": Color("aed0b4"), "fog": 0.007,
		"ambient": Color("b9cbe6"), "ambient_energy": 0.55,
		"key": Color("ffeccb"), "key_energy": 0.98,
		"rim": Color("fff0b8"), "rim_energy": 0.55,
		"sky": {
			"sky_top": Color("4a97dc"), "sky_low": Color("d5ecf0"), "sky_height": 0.42,
			"orb_color": Color("fff3cc"), "orb_pos": Vector2(-0.34, 0.2), "orb_size": 0.0, "orb_halo": 0.55, "rays": 0.35,
			"clouds": 0.75, "cloud_color": Color("ffffff"),
			"kind_a": 2, "color_a": Color("7fa3c4"), "size_a": Vector2(0.02, 0.15), "caps": 0.8, "cap_color": Color("f0f6fa"),
			"kind_b": 1, "color_b": Color("6fa56a"), "size_b": Vector2(0.0, 0.1),
			"kind_c": 4, "color_c": Color("3f7f3c"), "size_c": Vector2(-0.015, 0.075), "seed": 2.0,
		},
		"ground": {
			"outer_a": Color("4f8a34"), "outer_b": Color("79b048"), "outer_line": Color("356a2a"),
			"inner_a": Color("a98656"), "inner_b": Color("c8a874"), "inner_line": Color("7f6440"),
			"radius": 4.7, "ragged": 1.5, "path_width": 1.0, "path_bend": 1.8,
		},
	})
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var tree := PropFactory.create_round_tree(_rng) if _rng.randf() < 0.75 else PropFactory.create_pine_tree(_rng)
			_place(tree, _wing_point(side, -4.0), _rng.randf() * 360.0, _rng.randf_range(0.95, 1.35))
		for i in 4:
			_place(PropFactory.create_bush(_rng), _wing_point(side, -2.0, -8.0) * Vector3(0.95, 1, 1), 0.0, _rng.randf_range(0.8, 1.2))
	# The old oak of the glade, a mossy stone and the road past a fence.
	_place(_old_tree(5.4, Color("6b4a30"), [Color("5f9f3a"), Color("79b844"), Color("4d8a33")], 1.15), Vector3(-5.0, 0, -7.2), 10.0)
	_standing_stone(Vector3(4.7, 0, -6.4), 2.1, Color("8f9088"), Color("6d9a45"), Color(0, 0, 0, 0), -5.0)
	add_child(PropFactory.create_fence(Vector3(4.2, 0, -10.0), Vector3(10.2, 0, -11.5)))
	add_child(PropFactory.create_fence(Vector3(4.2, 0, -10.0), Vector3(3.4, 0, -16.0)))
	_place(PropFactory.create_signpost("Greenvale"), Vector3(-1.9, 0, -8.6), 14.0)
	_flowers([Color("ff7d9a"), Color("ffd45c"), Color("ffffff"), Color("b98cff"), Color("ff9a4a")], 90)
	_boulders(Vector3(6.0, 0, -4.2), 3, 0.55, Color("8c8a80"), Color("6d9a45"))
	_boulders(Vector3(-6.4, 0, -2.6), 2, 0.5, Color("8c8a80"))
	_tufts([Color("5aa640"), Color("78bc4c"), Color("4c9638"), Color("93cb5c")], 420, 4.9, 16.0)
	_air("drift", Color(1.0, 0.96, 0.7, 0.7), 34, 0.1)
	_air("leaves", Color(0.62, 0.8, 0.32, 0.9), 9, 0.1)
	_frame_leaves(Color("2f6328"), Color("3f7f32"))


## The boss of the woods: dusk, a great dead oak and staring roots.
func _build_old_wood() -> void:
	_stage({
		"haze": Color("c08a5c"), "fog": 0.012,
		"ambient": Color("9aa0c0"), "ambient_energy": 0.5,
		"key": Color("ffd9a8"), "key_energy": 0.95,
		"rim": Color("ff9a4a"), "rim_energy": 0.95,
		"sky": {
			"sky_top": Color("4a4a78"), "sky_low": Color("f0a45c"), "sky_height": 0.4,
			"orb_color": Color("ffcf7a"), "orb_pos": Vector2(0.06, 0.1), "orb_size": 0.055, "orb_halo": 0.7, "rays": 0.5,
			"clouds": 0.55, "cloud_color": Color("ffc08a"),
			"kind_a": 1, "color_a": Color("a0705c"), "size_a": Vector2(0.01, 0.12),
			"kind_b": 3, "color_b": Color("5c4a3e"), "size_b": Vector2(0.0, 0.14),
			"kind_c": 3, "color_c": Color("2f3426"), "size_c": Vector2(-0.02, 0.12), "seed": 5.0,
		},
		"ground": {
			"outer_a": Color("3f5a2c"), "outer_b": Color("6a7a38"), "outer_line": Color("2c3d22"),
			"inner_a": Color("76573a"), "inner_b": Color("957250"), "inner_line": Color("4c3826"),
			"radius": 4.9, "ragged": 2.0,
		},
	})
	for side: float in [-1.0, 1.0]:
		for i in 8:
			var tree := PropFactory.create_pine_tree(_rng) if _rng.randf() < 0.7 else _old_tree(_rng.randf_range(4.0, 5.5), Color("4a382c"), [])
			_place(tree, _wing_point(side, -3.5), _rng.randf() * 360.0, _rng.randf_range(1.1, 1.6))
	_place(_old_tree(7.6, Color("54402f"), []), Vector3(-1.2, 0, -9.5), 20.0)
	_standing_stone(Vector3(-5.2, 0, -5.6), 1.9, Color("7c7868"), Color("5c7a38"), Color("ffc05a"), 8.0)
	_standing_stone(Vector3(5.4, 0, -6.2), 2.3, Color("7c7868"), Color("5c7a38"), Color("ffc05a"), -7.0)
	_boulders(Vector3(3.2, 0, -8.0), 4, 0.7, Color("6f6a5e"), Color("5c7a38"))
	_tufts([Color("5f7a34"), Color("7d8c3c"), Color("4a662c"), Color("a08a40")], 380, 5.0, 16.0)
	_mist(Color(0.95, 0.72, 0.5, 0.22), 8)
	_air("drift", Color(1.0, 0.8, 0.4, 0.8), 34, 0.1)
	_air("leaves", Color(0.8, 0.45, 0.18, 0.95), 16, 0.11)
	_frame_rocks(Color("3c382e"), Color("3c5226"))


# -----------------------------------------------------------------------------
# Ravnedalen
# -----------------------------------------------------------------------------

func _build_valley(boss: bool) -> void:
	_stage({
		"haze": Color("cfc4b4") if not boss else Color("b08a7c"), "fog": 0.009, "saturation": 1.0,
		"ambient": Color("b4b8d4"), "ambient_energy": 0.52,
		"key": Color("ffe4b8"), "key_energy": 1.05 if not boss else 0.85,
		"rim": Color("ffcf80"), "rim_energy": 0.75,
		"sky": {
			"sky_top": Color("6a8fc0") if not boss else Color("54507c"), "sky_low": Color("f8dcae") if not boss else Color("e09c78"), "sky_height": 0.4,
			"orb_color": Color("ffe9b0"), "orb_pos": Vector2(0.2, 0.13), "orb_size": 0.035, "orb_halo": 0.6, "rays": 0.35,
			"clouds": 0.7, "cloud_color": Color("fff0d8"),
			"kind_a": 2, "color_a": Color("9a90ac"), "size_a": Vector2(0.03, 0.17), "caps": 0.35,
			"kind_b": 1, "color_b": Color("b88a5c"), "size_b": Vector2(0.01, 0.12),
			"kind_c": 1, "color_c": Color("8a6a38"), "size_c": Vector2(-0.02, 0.09), "seed": 8.0,
		},
		"ground": {
			"outer_a": Color("8a7a3c"), "outer_b": Color("b89c50"), "outer_line": Color("7c4a5c"),
			"inner_kind": 1, "inner_a": Color("8d8272"), "inner_b": Color("b0a48e"), "inner_line": Color("6e6040"), "inner_scale": 1.5,
			"radius": 4.5, "ragged": 1.8, "path_width": 0.9, "path_bend": -2.0,
		},
	})
	var gold := [Color("e0a030"), Color("d47a28"), Color("ecc048"), Color("b85a24")]
	for side: float in [-1.0, 1.0]:
		for i in 4:
			_place(_old_tree(_rng.randf_range(3.6, 4.8), Color("d8d0c0") if i % 2 == 0 else Color("6e5038"), gold, 0.95), _wing_point(side, -4.5, -13.0), _rng.randf() * 360.0)
		for i in 5:
			PropFactory.add_lumpy(self, _rng, _rng.randf_range(0.4, 0.7), [Color("8a5470"), Color("a86a80"), Color("9a7a3a")][i % 3],
				_wing_point(side, -1.5, -8.0) * Vector3(0.92, 1, 1) + Vector3(0, 0.15, 0), Vector3(1.3, 0.7, 1.1), 8)
	# The ring of stones the ravens keep.
	var spots := [Vector3(-4.6, 0, -6.4), Vector3(-2.5, 0, -8.6), Vector3(0.3, 0, -9.6), Vector3(3.0, 0, -8.7), Vector3(4.9, 0, -6.2)]
	for i in spots.size():
		_standing_stone(spots[i], [2.2, 2.7, 3.1, 2.4, 2.0][i], Color("8e8a86"), Color("9a8a3c"), Color("9fd8ff") if boss else Color(0, 0, 0, 0), [6.0, -3.0, 1.0, -12.0, 5.0][i])
	PropFactory.add_box(self, Vector3(3.5, 0.5, 0.85), Color("85817c"), Vector3(-1.1, 2.95, -9.1), Vector3(0, 19, 4))
	for at: Vector3 in [Vector3(0.45, 3.38, -9.5), Vector3(4.9, 2.18, -6.1), Vector3(-2.0, 3.3, -8.9)]:
		_raven(at)
	_boulders(Vector3(-6.6, 0, -2.4), 3, 0.5, Color("8e8a86"))
	_boulders(Vector3(6.7, 0, -2.8), 3, 0.5, Color("8e8a86"))
	_tufts([Color("c8a040"), Color("dcb858"), Color("a88434"), Color("b8743c")], 460, 4.8, 16.0, 0.42)
	_air("leaves", Color(0.9, 0.52, 0.16, 0.95), 24, 0.11)
	_air("drift", Color(1.0, 0.9, 0.6, 0.5), 20, 0.09)
	_frame_rocks(Color("5a5650"), Color("7a6a30"))


func _raven(pos: Vector3) -> void:
	var r := Node3D.new()
	var black := Color("1c1c26")
	PropFactory.add_sphere(r, 0.13, black, Vector3(0, 0.15, 0), Vector3(1.5, 0.9, 0.9), 8)
	PropFactory.add_sphere(r, 0.08, black, Vector3(0.18, 0.27, 0), Vector3.ONE, 8)
	PropFactory.add_cylinder(r, 0.0, 0.035, 0.14, Color("4a4238"), Vector3(0.3, 0.26, 0), 5, Vector3(0, 0, -95))
	PropFactory.add_box(r, Vector3(0.26, 0.03, 0.12), black, Vector3(-0.25, 0.12, 0), Vector3(0, 0, 14))
	r.position = pos
	r.rotation_degrees.y = _rng.randf_range(-40, 220)
	add_child(r)


# -----------------------------------------------------------------------------
# Small outdoor helpers
# -----------------------------------------------------------------------------

func _flowers(colors: Array, count: int) -> void:
	for i in count:
		var p := _ring_point(4.9, 11.0)
		var h := _rng.randf_range(0.16, 0.32)
		PropFactory.add_sphere(self, 0.075, colors[(i / 5) % colors.size()], p + Vector3(0, h, 0), Vector3(1.1, 0.7, 1.1), 6)
		PropFactory.add_cylinder(self, 0.012, 0.018, h, Color("4c8a34"), p + Vector3(0, h * 0.5, 0), 4)


## Leafy corners nearest the camera.
func _frame_leaves(dark: Color, light: Color) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 6:
			PropFactory.add_lumpy(self, _rng, _rng.randf_range(0.55, 0.95), dark if i % 2 == 0 else light,
				Vector3(side * _rng.randf_range(6.8, 8.6), _rng.randf_range(0.2, 0.7), _rng.randf_range(0.6, 2.8)), Vector3(1.1, 0.85, 1), 8)


# -----------------------------------------------------------------------------
# Indoors
# -----------------------------------------------------------------------------

func _build_house() -> void:
	_stage({
		"haze": Color("1a120c"), "fog": 0.002,
		"ambient": Color("a08c80"), "ambient_energy": 0.5,
		"key": Color("ffe2bc"), "key_energy": 0.62,
		"rim": Color("ff9a50"), "rim_energy": 0.55,
		"vignette": 0.62,
		"sky": {"sky_top": Color("120c08"), "sky_low": Color("1a120c"), "orb_size": 0.0, "orb_halo": 0.0},
		"ground": {
			"outer_kind": 4, "outer_a": Color("6c452a"), "outer_b": Color("946640"), "outer_line": Color("2a1a10"),
			"inner_kind": 4, "inner_a": Color("6c452a"), "inner_b": Color("946640"), "inner_line": Color("2a1a10"),
			"radius": 0.1, "ragged": 0.0, "haze_range": Vector2(20, 30),
		},
	})
	var timber := Color("553823")
	var plaster := Color("cdb58c")
	# A woven rug under the fighters.
	for k in 4:
		PropFactory.add_box(self, Vector3(8.4 - k * 0.9, 0.02, 4.6 - k * 0.7), [Color("6e2a24"), Color("c08a3e"), Color("8c3a2e"), Color("3d5560")][k], Vector3(0, 0.012 + k * 0.012, 0.1))
	for i in 7:
		PropFactory.add_box(self, Vector3(0.5, 0.02, 0.5), Color("d8b060"), Vector3(-2.4 + i * 0.8, 0.065, 0.1), Vector3(0, 45, 0))
	for sx: float in [-1.0, 1.0]:
		for i in 12:
			PropFactory.add_box(self, Vector3(0.3, 0.015, 0.05), Color("d8c090"), Vector3(sx * 4.32, 0.012, -2.0 + i * 0.38))
	# Walls: stone foot, plaster and timber frame with braces.
	PropFactory.add_box(self, Vector3(26, 6.6, 0.4), plaster, Vector3(0, 3.3, -6.7))
	PropFactory.add_box(self, Vector3(26, 0.9, 0.55), Color("7d756c"), Vector3(0, 0.45, -6.6))
	for i in 18:
		PropFactory.add_box(self, Vector3(_rng.randf_range(0.7, 1.2), 0.36, 0.1), Color("8d857a").darkened(_rng.randf_range(0.0, 0.2)), Vector3(-10.5 + i * 1.25, 0.24 + (i % 2) * 0.4, -6.3))
	for side: float in [-1.0, 1.0]:
		PropFactory.add_box(self, Vector3(0.4, 6.6, 14), plaster.darkened(0.08), Vector3(side * 9.6, 3.3, 0))
		PropFactory.add_box(self, Vector3(0.6, 0.3, 14), timber, Vector3(side * 9.5, 3.3, 0))
		for z: float in [-4.0, -0.5, 3.0]:
			PropFactory.add_box(self, Vector3(0.6, 6.6, 0.35), timber, Vector3(side * 9.5, 3.3, z))
	for x: float in [-8.6, -5.8, -2.6, 2.6, 5.8, 8.6]:
		PropFactory.add_box(self, Vector3(0.36, 6.6, 0.55), timber, Vector3(x, 3.3, -6.5))
	PropFactory.add_box(self, Vector3(26, 0.36, 0.6), timber, Vector3(0, 3.95, -6.5))
	for sx: float in [-1.0, 1.0]:
		PropFactory.add_box(self, Vector3(0.26, 2.6, 0.45), timber.lightened(0.05), Vector3(sx * 7.2, 5.1, -6.5), Vector3(0, 0, sx * 48))
	# Roof: open rafters high above (no shadow, or the room would go dark).
	var roof := Node3D.new()
	roof.add_to_group(PropFactory.DYNAMIC_GROUP)
	add_child(roof)
	PropFactory.add_box(roof, Vector3(26, 0.2, 16), Color("3a281a"), Vector3(0, 6.6, 0))
	for i in 5:
		PropFactory.add_box(roof, Vector3(20, 0.34, 0.34), timber.darkened(0.15), Vector3(0, 5.4, -5.4 + i * 2.6))
	for mi: MeshInstance3D in roof.get_children():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The hearth: a stone breast with a mantel, pots and a live fire.
	var stone := Color("8a8178")
	PropFactory.add_box(self, Vector3(3.4, 6.6, 1.0), stone.darkened(0.1), Vector3(0, 3.3, -6.1))
	for row in 6:
		for c in 5:
			PropFactory.add_box(self, Vector3(0.62, 0.42, 0.1), stone.lightened(_rng.randf_range(-0.12, 0.1)), Vector3(-1.32 + c * 0.66 + (row % 2) * 0.08, 2.35 + row * 0.5, -5.58))
	for sx: float in [-1.0, 1.0]:
		PropFactory.add_box(self, Vector3(0.7, 1.9, 1.5), stone, Vector3(sx * 1.35, 0.95, -5.7))
	PropFactory.add_box(self, Vector3(3.8, 0.24, 1.7), timber.lightened(0.08), Vector3(0, 2.0, -5.65))
	PropFactory.add_box(self, Vector3(2.0, 1.85, 0.2), Color("17100c"), Vector3(0, 0.95, -5.55))
	for i in 3:
		_limb(self, Vector3(-0.6, 0.12 + i * 0.1, -5.2 + i * 0.08), Vector3(0.6, 0.12 + (2 - i) * 0.1, -5.1), 0.1, 0.09, Color("4a2f1f"))
	_fire(Vector3(0, 0.3, -5.1), 1.7, Color("ff8a30"), 9.0)
	for i in 4:
		PropFactory.add_cylinder(self, 0.13, 0.1, 0.34, [Color("a85a38"), Color("5c7a80"), Color("c8a868"), Color("7a4a30")][i], Vector3(-1.3 + i * 0.85, 2.29, -5.4), 8)
	# Windows with evening light, shutters and curtains.
	for x: float in [-4.2, 4.2]:
		PropFactory.add_box(self, Vector3(1.7, 1.6, 0.1), Color("8fb4e8"), Vector3(x, 2.45, -6.46), Vector3.ZERO, 0.75)
		for d: float in [-0.9, 0.0, 0.9]:
			PropFactory.add_box(self, Vector3(0.12, 1.8, 0.16), timber, Vector3(x + d, 2.45, -6.4))
		for d: float in [-0.85, 0.0, 0.85]:
			PropFactory.add_box(self, Vector3(1.9, 0.12, 0.16), timber, Vector3(x, 2.45 + d, -6.4))
		for d: float in [-1.15, 1.15]:
			PropFactory.add_box(self, Vector3(0.42, 2.0, 0.12), Color("7c3a34"), Vector3(x + d, 2.42, -6.32))
	# Shelf, shields, barrels, a table laid for two.
	PropFactory.add_box(self, Vector3(1.8, 0.1, 0.4), timber.lightened(0.06), Vector3(7.2, 2.3, -6.2))
	for i in 6:
		PropFactory.add_cylinder(self, 0.08, 0.1, _rng.randf_range(0.25, 0.42), [Color("6fae8a"), Color("b85a4a"), Color("d8b060")][i % 3], Vector3(6.5 + i * 0.28, 2.5, -6.2), 7)
	for p: Vector3 in [Vector3(7.4, 0, -4.6), Vector3(8.2, 0, -3.9), Vector3(-8.4, 0, -2.0), Vector3(-7.8, 0, -4.9)]:
		_place(PropFactory.create_barrel(), p, 0.0, 1.25)
	_place(PropFactory.create_crate(0.85), Vector3(6.2, 0, -5.4), 15.0)
	_place(PropFactory.create_crate(0.6), Vector3(6.2, 0.85, -5.4), 40.0)
	var table := Node3D.new()
	PropFactory.add_box(table, Vector3(2.4, 0.12, 1.1), Color("8a5e3a"), Vector3(0, 0.9, 0))
	for c: Vector2 in [Vector2(-1.0, -0.4), Vector2(1.0, -0.4), Vector2(-1.0, 0.4), Vector2(1.0, 0.4)]:
		PropFactory.add_box(table, Vector3(0.13, 0.9, 0.13), timber, Vector3(c.x, 0.45, c.y))
	PropFactory.add_cylinder(table, 0.07, 0.08, 0.3, Color("efe4c8"), Vector3(0, 1.1, 0), 8)
	PropFactory.add_sphere(table, 0.06, Color("ffd070"), Vector3(0, 1.32, 0), Vector3(1, 1.7, 1), 6, 2.4)
	for sx: float in [-0.7, 0.7]:
		PropFactory.add_cylinder(table, 0.22, 0.16, 0.06, Color("b8a890"), Vector3(sx, 0.99, 0.1), 10)
		PropFactory.add_cylinder(table, 0.09, 0.08, 0.2, Color("8a5a34"), Vector3(sx + 0.3, 1.06, -0.15), 8)
	_place(table, Vector3(-5.7, 0, -4.3), 8.0)
	_place(PropFactory.create_bench(), Vector3(-5.6, 0, -3.2), 188.0)
	for p: Vector3 in [Vector3(-5.0, 3.3, -3.0), Vector3(5.0, 3.3, -3.0)]:
		_limb(self, p + Vector3(0, 0.2, 0), p + Vector3(0, 2.2, 0), 0.02, 0.02, Color("2c2420"), 4)
		PropFactory.add_cylinder(self, 0.05, 0.22, 0.2, Color("3a3230"), p + Vector3(0, 0.22, 0), 6)
		PropFactory.add_sphere(self, 0.15, Color("ffc46a"), p, Vector3(1, 1.3, 1), 8, 2.0)
		_torch_light(p, Color(1.0, 0.8, 0.55), 0.9, 8.0)
	_air("drift", Color(1.0, 0.88, 0.62, 0.45), 26, 0.07)


func _build_cave(boss: bool) -> void:
	_stage({
		"haze": Color("2c3f55"), "fog": 0.012,
		"ambient": Color("8494b4"), "ambient_energy": 0.55,
		"key": Color("ffe8cc"), "key_energy": 0.62,
		"rim": Color("7fc4ff"), "rim_energy": 0.85,
		"vignette": 0.62,
		"sky": {
			"sky_top": Color("16202e"), "sky_low": Color("5c86a8"), "sky_height": 0.24,
			"orb_color": Color("cfeaff"), "orb_pos": Vector2(0.12, 0.1), "orb_size": 0.0, "orb_halo": 0.75, "rays": 0.7,
			"kind_a": 5, "color_a": Color("48617c"), "size_a": Vector2(-0.01, 0.13),
			"kind_b": 5, "color_b": Color("2e4056"), "size_b": Vector2(-0.02, 0.1),
			"kind_c": 8, "color_c": Color("1a2432"), "size_c": Vector2(-0.03, 0.09),
			"ceiling": 0.42, "ceiling_color": Color("121a26"), "seed": 3.0,
		},
		"ground": {
			"outer_a": Color("4a4a50"), "outer_b": Color("66625e"), "outer_line": Color("2c2c34"),
			"inner_a": Color("6e5c4a"), "inner_b": Color("8c7860"), "inner_line": Color("42362c"),
			"radius": 4.7, "ragged": 1.8, "liquid": 0.27, "liquid_a": Color("1c4a66"), "liquid_b": Color("3f86a4"),
			"haze_range": Vector2(12, 26),
		},
	})
	var stone := Color("7e7a78")
	for side: float in [-1.0, 1.0]:
		for i in 5:
			_boulders(_wing_point(side, -2.0, -11.0) + Vector3(side * 1.2, 0, 0), 3, _rng.randf_range(1.1, 1.9), stone, Color(0, 0, 0, 0), _rng.randf_range(1.3, 2.2))
		for i in 4:
			var h := _rng.randf_range(1.0, 2.8)
			var p := _wing_point(side, -4.0, -9.0) * Vector3(0.88, 1, 1)
			PropFactory.add_cylinder(self, 0.04, h * 0.2, h, stone.lightened(0.06), p + Vector3(0, h * 0.5, 0), 7)
			PropFactory.add_cylinder(self, 0.02, h * 0.13, h * 0.5, stone.darkened(0.08), p + Vector3(0.4, h * 0.25, 0.2), 6)
	_spikes(Vector3(-5.6, 0, -5.2), 7, 2.0, Color("3fb4e6"), 0.55)
	_torch_light(Vector3(-5.4, 1.2, -4.4), Color(0.45, 0.8, 1.0), 1.6, 7.0)
	_spikes(Vector3(7.4, 0, -3.4), 5, 1.4, Color("4fbce8"), 0.55)
	# The camp of whoever lives here: fire, hides on a frame, bones, stakes.
	for i in 8:
		var a := TAU * i / 8.0
		PropFactory.add_lumpy(self, _rng, 0.2, stone.darkened(0.1), Vector3(3.6 + cos(a) * 0.62, 0.1, -5.8 + sin(a) * 0.55), Vector3.ONE, 6)
	for i in 4:
		_limb(self, Vector3(3.6 + cos(i * 1.6) * 0.45, 0.06, -5.8 + sin(i * 1.6) * 0.4), Vector3(3.6, 0.5, -5.8), 0.08, 0.05, Color("4a2f1f"), 5)
	_fire(Vector3(3.6, 0.35, -5.8), 1.6, Color("ff8a30"), 9.0)
	for sx: float in [-0.9, 0.9]:
		_limb(self, Vector3(-1.6 + sx - 0.25, 0, -8.4), Vector3(-1.6 + sx, 2.3, -8.4), 0.07, 0.05, Color("5a3d28"), 5)
		_limb(self, Vector3(-1.6 + sx + 0.25, 0, -8.4), Vector3(-1.6 + sx, 2.3, -8.4), 0.07, 0.05, Color("5a3d28"), 5)
	_limb(self, Vector3(-2.9, 2.2, -8.4), Vector3(-0.3, 2.2, -8.4), 0.06, 0.05, Color("5a3d28"), 5)
	PropFactory.add_box(self, Vector3(1.5, 1.4, 0.06), Color("8c5a3c"), Vector3(-1.6, 1.45, -8.36), Vector3(4, 0, 2))
	PropFactory.add_box(self, Vector3(1.0, 1.0, 0.07), Color("a87850"), Vector3(-1.6, 1.4, -8.34), Vector3(4, 0, 2))
	for i in 9:
		var p := _ring_point(4.6, 7.0)
		_limb(self, p + Vector3(0, 0.06, 0), p + Vector3(_rng.randf_range(-0.4, 0.4), 0.08, _rng.randf_range(-0.3, 0.3)), 0.04, 0.05, Color("ded6c0"), 5)
	for p: Vector3 in [Vector3(-4.0, 0.16, -3.9), Vector3(5.2, 0.16, -3.6)]:
		PropFactory.add_sphere(self, 0.2, Color("e4dcc8"), p, Vector3(0.9, 0.9, 1.05), 8)
		for sx: float in [-0.07, 0.07]:
			PropFactory.add_sphere(self, 0.055, Color("1a1614"), p + Vector3(sx, 0.02, 0.18), Vector3.ONE, 6)
	if boss:
		for p: Vector3 in [Vector3(-4.6, 0, -7.4), Vector3(0.9, 0, -9.0), Vector3(5.8, 0, -7.2)]:
			for sx: float in [-0.3, 0.3]:
				_limb(self, p + Vector3(sx, 0, 0), p + Vector3(-sx * 0.4, 2.6, 0.1), 0.1, 0.02, Color("6a4830"), 5)
			PropFactory.add_sphere(self, 0.24, Color("e4dcc8"), p + Vector3(0, 1.9, 0.2), Vector3(0.9, 0.95, 1), 8)
		_banner(Vector3(-2.9, 0, -7.4), 2.4, Color("7a2420"), Color("c8a050"))
	_mist(Color(0.5, 0.7, 0.9, 0.13), 7)
	_air("drift", Color(0.65, 0.88, 1.0, 0.55), 30, 0.08)
	_frame_rocks(Color("2c2b30"))
