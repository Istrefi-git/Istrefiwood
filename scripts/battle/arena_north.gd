extends "res://scripts/battle/battle_arena.gd"
## Battle backdrops for the outer regions (the encounter's `arena`), built on
## arena_stage.gd:
##   "darkforest" - Skyggenes skog: moonlit bog, crooked trees, glowing fungi
##   "mountain"   - Frostfjellene: a high pass under sharp peaks, driving snow
##   "snow"       - the bright snow round Frostheim: palisade, banners, runestone
##   "ruins"      - De gamle ruinene: a paved court at sunset, a broken arch
##   "mine"       - Den forlatte gruven: timber frames, rails, ore and lanterns
##   "temple"     - Skyggetempelet: ring paving, gilded pillars, the shadow gate
##   "isgrotte"   - an ice cave with a frozen fall and a blue light behind it
##   "lava"       - under Askelandet: basalt columns, lava falls and pools
##   "ash"        - out on the ash plains, with the burning mountain behind
##   "obsidian"   - Obsidiantårnet: black glass, a violet heart, a red storm
## Every other theme goes to battle_arena.gd.

const NP := preload("res://scripts/world/nordic_props.gd")

const NORTH := ["darkforest", "mountain", "snow", "ruins", "mine", "temple", "isgrotte", "lava", "ash", "obsidian"]


func build(boss: bool, theme: String = "forest") -> void:
	if not theme in NORTH:
		super.build(boss, theme)
		return
	_rng.seed = 5151 if boss else 2626
	match theme:
		"darkforest":
			_build_darkforest(boss)
		"mountain":
			_build_mountain(boss)
		"snow":
			_build_snow(boss)
		"ruins":
			_build_ruins(boss)
		"mine":
			_build_mine(boss)
		"temple":
			_build_temple(boss)
		"isgrotte":
			_build_ice_cave(boss)
		"lava":
			_build_lava(boss)
		"ash":
			_build_ash(boss)
		"obsidian":
			_build_obsidian(boss)


# -----------------------------------------------------------------------------
# Skyggenes skog
# -----------------------------------------------------------------------------

func _build_darkforest(boss: bool) -> void:
	_stage({
		"haze": Color("34565f") if not boss else Color("5a4a80"), "fog": 0.016, "saturation": 0.98,
		"ambient": Color("8fa4cc"), "ambient_energy": 0.55,
		"key": Color("d8e4ff"), "key_energy": 0.72,
		"rim": Color("7affe0") if not boss else Color("c08aff"), "rim_energy": 0.85,
		"vignette": 0.6,
		"sky": {
			"sky_top": Color("131c38"), "sky_low": Color("4a8a92") if not boss else Color("7a5aa8"), "sky_height": 0.42,
			"orb_color": Color("eaf6ff"), "orb_pos": Vector2(0.17, 0.15), "orb_size": 0.075, "orb_halo": 0.5, "rays": 0.25,
			"clouds": 0.45, "cloud_color": Color("7ea6b8"), "stars": 0.9,
			"kind_a": 3, "color_a": Color("3a6470"), "size_a": Vector2(0.02, 0.16),
			"kind_b": 3, "color_b": Color("254450"), "size_b": Vector2(0.0, 0.18),
			"kind_c": 4, "color_c": Color("132630"), "size_c": Vector2(-0.02, 0.09), "seed": 11.0,
		},
		"ground": {
			"outer_a": Color("2c4a3e"), "outer_b": Color("44685a"), "outer_line": Color("1c3230"),
			"inner_a": Color("5c564a"), "inner_b": Color("787060"), "inner_line": Color("2e3630"),
			"radius": 4.7, "ragged": 2.2,
			"liquid": 0.4, "liquid_a": Color("0f3a40"), "liquid_b": Color("2a7a78"),
			"haze_range": Vector2(11, 30),
		},
	})
	var bark := Color("3a3038")
	var crowns := [Color("2a5450"), Color("34466a"), Color("4a3c6a"), Color("2f6456")]
	for side: float in [-1.0, 1.0]:
		for i in 6:
			_place(_old_tree(_rng.randf_range(4.2, 6.2), bark, crowns if i % 3 != 0 else [], 1.05), _wing_point(side, -3.5, -13.0), _rng.randf() * 360.0)
		for i in 3:
			_boulders(_wing_point(side, -2.0, -8.0), 2, 0.6, Color("4a5460"), Color("3e6a50"))
	# The watching tree: two lights deep in its hollow.
	_place(_old_tree(7.4, Color("463844"), []), Vector3(-1.0, 0, -9.2))
	PropFactory.add_sphere(self, 0.42, Color("120e16"), Vector3(-1.0, 1.9, -8.55), Vector3(1.0, 1.35, 0.5), 9)
	for sx: float in [-0.15, 0.15]:
		PropFactory.add_sphere(self, 0.075, Color("ffe06a") if not boss else Color("ff5a7a"), Vector3(-1.0 + sx, 2.0, -8.32), Vector3(1.2, 0.8, 0.6), 6, 2.6)
	# Tall glowing mushrooms in family groups.
	var caps := [Color("5af0e0"), Color("b07aff"), Color("7aff9a")]
	for g in 7:
		var c: Vector3 = [Vector3(-5.4, 0, -4.2), Vector3(5.6, 0, -4.8), Vector3(2.6, 0, -8.4), Vector3(-6.8, 0, -1.2), Vector3(7.2, 0, -1.8), Vector3(-3.4, 0, -7.6), Vector3(5.0, 0, -8.2)][g]
		for k in 5:
			var hgt := _rng.randf_range(0.25, 1.25) if k > 0 else 1.45
			_mushroom(c + Vector3(_rng.randf_range(-0.8, 0.8), 0, _rng.randf_range(-0.5, 0.5)), hgt, caps[g % 3])
	_torch_light(Vector3(-5.2, 1.5, -3.6), Color(0.45, 1.0, 0.9), 1.4, 7.0)
	_torch_light(Vector3(5.4, 1.5, -4.0), Color(0.75, 0.55, 1.0), 1.5, 7.0)
	_tufts([Color("3a6a58"), Color("4a8068"), Color("2c5450"), Color("5a5a88")], 320, 4.9, 14.0, 0.5)
	_mist(Color(0.55, 0.85, 0.88, 0.16), 10)
	_air("drift", Color(0.6, 1.0, 0.75, 0.9), 40, 0.12)
	_frame_rocks(Color("1c242a"), Color("23423a"))


func _mushroom(pos: Vector3, hgt: float, color: Color) -> void:
	PropFactory.add_cylinder(self, hgt * 0.05, hgt * 0.09, hgt, Color("d8d0e0"), pos + Vector3(0, hgt * 0.5, 0), 6)
	PropFactory.add_cylinder(self, hgt * 0.06, hgt * 0.34, hgt * 0.26, color.darkened(0.12), pos + Vector3(0, hgt * 1.06, 0), 9, Vector3.ZERO, 0.75)
	PropFactory.add_cylinder(self, hgt * 0.33, hgt * 0.22, hgt * 0.05, color.lightened(0.4), pos + Vector3(0, hgt * 0.92, 0), 9, Vector3.ZERO, 1.2)


# -----------------------------------------------------------------------------
# Frostheim and Frostfjellene
# -----------------------------------------------------------------------------

func _build_snow(boss: bool) -> void:
	_stage({
		"haze": Color("b9cfe4"), "fog": 0.008,
		"ambient": Color("9fb2d8"), "ambient_energy": 0.42,
		"key": Color("ffeacc"), "key_energy": 0.78,
		"rim": Color("ffd6a0"), "rim_energy": 0.45,
		"sky": {
			"sky_top": Color("4a86c4"), "sky_low": Color("dbe9f2"), "sky_height": 0.42,
			"orb_color": Color("fff0cc"), "orb_pos": Vector2(0.24, 0.17), "orb_size": 0.034, "orb_halo": 0.5, "rays": 0.2,
			"clouds": 0.6, "cloud_color": Color("ffffff"),
			"kind_a": 2, "color_a": Color("6f8db4"), "size_a": Vector2(0.03, 0.2), "caps": 1.0, "cap_color": Color("eef5fc"),
			"kind_b": 3, "color_b": Color("51708c"), "size_b": Vector2(0.0, 0.1),
			"kind_c": 3, "color_c": Color("2f4c5c"), "size_c": Vector2(-0.025, 0.1), "seed": 4.0,
		},
		"ground": {
			"outer_a": Color("9fb4d0"), "outer_b": Color("d2dfec"), "outer_line": Color("86a0c2"),
			"inner_kind": 1, "inner_a": Color("78808e"), "inner_b": Color("99a2ae"), "inner_line": Color("c4d2e2"), "inner_scale": 1.35,
			"tone": 0.8, "radius": 4.6, "ragged": 2.0, "path_width": 0.95, "path_bend": 1.4,
		},
	})
	for side: float in [-1.0, 1.0]:
		for i in 6:
			_place(NP.create_snowy_pine(_rng, boss), _wing_point(side, -4.0, -14.0), 0.0, _rng.randf_range(0.8, 1.15))
		for i in 3:
			_place(NP.create_snow_pile(_rng, _rng.randf_range(0.6, 1.0)), _wing_point(side, -1.5, -7.0) * Vector3(0.95, 1, 1))
	# The outer palisade of the town: sharpened logs, snow on top, a gap for the road.
	for i in 26:
		var x := -9.6 + i * 0.52
		if x > 0.1:
			x += 2.6
		var h := _rng.randf_range(2.1, 2.6)
		var z := -10.2 + sin(i * 0.4) * 0.12
		PropFactory.add_cylinder(self, 0.24, 0.26, h, NP.TIMBER.lightened(_rng.randf_range(0.02, 0.14)), Vector3(x, h * 0.5, z), 7)
		PropFactory.add_cylinder(self, 0.0, 0.24, 0.5, Color("e4ecf6"), Vector3(x, h + 0.22, z), 7)
	for x: float in [0.0, 2.55]:
		PropFactory.add_cylinder(self, 0.3, 0.36, 3.7, NP.TIMBER, Vector3(x, 1.85, -10.1), 8)
		PropFactory.add_lumpy(self, _rng, 0.36, NP.SNOW, Vector3(x, 3.75, -10.1), Vector3(1.1, 0.5, 1.1), 7)
	_limb(self, Vector3(-0.5, 3.3, -10.0), Vector3(3.05, 3.3, -10.0), 0.17, 0.17, NP.TIMBER_DARK)
	for x: float in [-0.75, 3.3]:
		_banner(Vector3(x, 0, -9.3), 2.3, Color("2f5a94"), Color("e2c070"))
	_standing_stone(Vector3(-4.8, 0, -6.6), 2.6, Color("7e8896"), NP.SNOW, Color("8fdcff"), 4.0)
	_place(NP.create_brazier(), Vector3(5.0, 0, -5.8), 0.0, 1.1)
	_fire(Vector3(5.0, 1.45, -5.8), 1.4)
	_place(NP.create_wood_pile(), Vector3(-7.4, 0, -4.6), 30.0)
	_boulders(Vector3(6.8, 0, -3.0), 3, 0.6, Color("7e8896"), NP.SNOW)
	_boulders(Vector3(-6.7, 0, -1.8), 2, 0.55, Color("7e8896"), NP.SNOW)
	_air("snow", Color(1, 1, 1, 0.9), 70, 0.09)
	_frame_rocks(Color("5a6678"), Color("c8d6e8"))


func _build_mountain(boss: bool) -> void:
	_stage({
		"haze": Color("8fa8c8") if not boss else Color("7484b0"), "fog": 0.012,
		"ambient": Color("93a6d0"), "ambient_energy": 0.46,
		"key": Color("ffe9d6"), "key_energy": 0.76 if not boss else 0.66,
		"rim": Color("a8d4ff"), "rim_energy": 0.7,
		"sky": {
			"sky_top": Color("33507e") if not boss else Color("2a3058"), "sky_low": Color("c2d2e4") if not boss else Color("a49ac8"), "sky_height": 0.4,
			"orb_color": Color("ffe6d0"), "orb_pos": Vector2(-0.2, 0.12), "orb_size": 0.028, "orb_halo": 0.45, "rays": 0.3,
			"clouds": 0.8, "cloud_color": Color("dfe8f2"),
			"kind_a": 2, "color_a": Color("7288aa"), "size_a": Vector2(0.06, 0.24), "caps": 1.0, "cap_color": Color("eaf2fb"),
			"kind_b": 2, "color_b": Color("4c617f"), "size_b": Vector2(0.01, 0.17),
			"kind_c": 8, "color_c": Color("334560"), "size_c": Vector2(-0.02, 0.07), "seed": 6.0,
		},
		"ground": {
			"outer_a": Color("8fa4c4"), "outer_b": Color("c6d4e6"), "outer_line": Color("7690b8"),
			"inner_kind": 5, "inner_a": Color("7d9ab8"), "inner_b": Color("a4c0d8"), "inner_line": Color("d8eaf8"), "inner_scale": 0.62,
			"tone": 0.76, "radius": 4.8, "ragged": 2.2, "gloss": 0.5,
		},
	})
	var cliff := Color("6a7484")
	for side: float in [-1.0, 1.0]:
		for i in 4:
			_boulders(_wing_point(side, -4.0, -12.0) + Vector3(side * 1.4, 0, 0), 3, _rng.randf_range(1.2, 2.0), cliff, NP.SNOW, _rng.randf_range(1.2, 2.0))
		for i in 3:
			_place(NP.create_snowy_pine(_rng, true), _wing_point(side, -3.5, -9.0), 0.0, _rng.randf_range(0.7, 1.0))
		_spikes(Vector3(side * 5.7, 0, -4.4), 6, 1.7, Color("8cc8f0"), 0.1 if not boss else 0.5)
	# A cairn at the top of the pass, with wind-torn flags on a line.
	for k in 6:
		PropFactory.add_lumpy(self, _rng, 0.85 - k * 0.12, cliff.lightened(0.04 * (k % 2)), Vector3(1.7 + _rng.randf_range(-0.05, 0.05), 0.3 + k * 0.42, -8.6), Vector3(1.15, 0.5, 1.0), 7, 0.14)
	PropFactory.add_lumpy(self, _rng, 0.3, NP.SNOW, Vector3(1.7, 2.75, -8.6), Vector3(1.1, 0.5, 1), 7)
	_limb(self, Vector3(1.7, 2.6, -8.6), Vector3(1.75, 4.4, -8.6), 0.07, 0.05, NP.TIMBER)
	_limb(self, Vector3(-4.6, 0, -8.0), Vector3(-4.75, 3.7, -8.0), 0.1, 0.06, NP.TIMBER)
	var a := Vector3(-4.75, 3.65, -8.0)
	var b := Vector3(1.75, 4.35, -8.6)
	var last := a
	for i in range(1, 13):
		var t := i / 12.0
		var at := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.75, 0)
		_limb(self, last, at, 0.018, 0.018, Color("4a4038"), 4)
		PropFactory.add_prism(self, Vector3(0.36, 0.42, 0.03), [Color("c04a3a"), Color("e0b050"), Color("3f78b0"), Color("ece8dc")][i % 4],
			(last + at) * 0.5 - Vector3(0, 0.24, 0), Vector3(0, 0, 180 + _rng.randf_range(4, 22)))
		last = at
	if boss:
		_torch_light(Vector3(-5.4, 1.2, -3.8), Color(0.55, 0.85, 1.0), 1.5, 7.0)
		_torch_light(Vector3(5.4, 1.2, -3.8), Color(0.55, 0.85, 1.0), 1.5, 7.0)
	_mist(Color(0.9, 0.95, 1.0, 0.28), 9)
	_air("snow", Color(1, 1, 1, 0.95), 120, 0.1)
	_frame_rocks(Color("4c586c"), Color("bccce2"))


# -----------------------------------------------------------------------------
# De gamle ruinene
# -----------------------------------------------------------------------------

func _build_ruins(boss: bool) -> void:
	_stage({
		"haze": Color("c89c8c") if not boss else Color("7a6a9c"), "fog": 0.01, "saturation": 1.04,
		"ambient": Color("a8a4cc"), "ambient_energy": 0.52,
		"key": Color("ffe0b4") if not boss else Color("dcdcff"), "key_energy": 0.95 if not boss else 0.72,
		"rim": Color("ff9e5c") if not boss else Color("7affd0"), "rim_energy": 0.95,
		"sky": {
			"sky_top": Color("5a4c8c") if not boss else Color("1c1e44"), "sky_low": Color("ffb878") if not boss else Color("8a78b8"), "sky_height": 0.42,
			"orb_color": Color("ffe0a0") if not boss else Color("e8f4ff"), "orb_pos": Vector2(0.07, 0.115), "orb_size": 0.06, "orb_halo": 0.65, "rays": 0.4,
			"clouds": 0.7, "cloud_color": Color("ffb49c") if not boss else Color("8e86b8"), "stars": 0.0 if not boss else 0.8,
			"kind_a": 1, "color_a": Color("b87c7c"), "size_a": Vector2(0.02, 0.1),
			"kind_b": 6, "color_b": Color("8a6470"), "size_b": Vector2(0.0, 0.15),
			"kind_c": 4, "color_c": Color("58503c"), "size_c": Vector2(-0.03, 0.07), "seed": 9.0,
		},
		"ground": {
			"outer_a": Color("5c7040"), "outer_b": Color("82904e"), "outer_line": Color("4e5a34"),
			"inner_kind": 3, "inner_a": Color("8a868a"), "inner_b": Color("aeaaa8"), "inner_line": Color("5c6444"),
			"radius": 5.1, "ragged": 1.3, "path_width": 1.25, "path_bend": 0.0,
			"rune_color": Color("6affd0"), "rune_radius": 4.1, "rune_glow": 0.55 if not boss else 1.3,
		},
	})
	var stone := Color("b0a794")
	# The great arch at the end of the paved way, one side fallen in.
	for sx: float in [-1.0, 1.0]:
		for k in 5 if sx < 0 else 4:
			PropFactory.add_box(self, Vector3(1.25, 0.84, 1.25), stone.darkened(_rng.randf_range(0.0, 0.12)), Vector3(0.7 + sx * 2.3, 0.42 + k * 0.86, -11.0), Vector3(0, _rng.randf_range(-3, 3), 0))
	for k in 6:
		var a := PI - k * 0.33
		PropFactory.add_box(self, Vector3(0.95, 0.85, 1.2), stone.lightened(_rng.randf_range(-0.1, 0.06)),
			Vector3(0.7 + cos(a) * 2.3, 4.15 + sin(a) * 1.35, -11.0), Vector3(0, 0, rad_to_deg(a) - 90.0))
	_pillar(Vector3(-4.2, 0, -7.4), 3.7, stone, false)
	_pillar(Vector3(-6.6, 0, -5.0), 4.0, stone, false)
	_pillar(Vector3(-8.8, 0, -8.6), 2.2, stone, true)
	_pillar(Vector3(4.7, 0, -7.2), 1.7, stone, true)
	_pillar(Vector3(7.0, 0, -4.8), 3.8, stone, false)
	_pillar(Vector3(8.6, 0, -8.8), 3.4, stone, true)
	PropFactory.add_box(self, Vector3(3.6, 0.55, 1.0), stone.darkened(0.08), Vector3(-5.4, 4.95, -6.2), Vector3(0, 45, 0))
	# A fallen column across the grass and stones left behind.
	for k in 4:
		PropFactory.add_cylinder(self, 0.5, 0.5, 0.95, stone.darkened(0.05 * k), Vector3(3.7 + k * 1.02, 0.44, -5.4 + k * 0.3), 12, Vector3(0, -16, 90))
	for i in 12:
		var s := _rng.randf_range(0.25, 0.6)
		var p := _ring_point(5.4, 10.0)
		PropFactory.add_box(self, Vector3(s * 1.4, s, s), stone.darkened(_rng.randf_range(0.0, 0.25)), p + Vector3(0, s * 0.35, 0), Vector3(_rng.randf_range(-14, 14), _rng.randf() * 90.0, _rng.randf_range(-14, 14)))
	# Ivy and bushes taking it all back.
	for p: Vector3 in [Vector3(-4.2, 3.9, -6.9), Vector3(-6.6, 4.4, -4.5), Vector3(7.0, 4.3, -4.3), Vector3(-1.6, 4.0, -10.4), Vector3(4.7, 1.8, -6.7)]:
		for k in 6:
			PropFactory.add_lumpy(self, _rng, _rng.randf_range(0.2, 0.36), [Color("5c7c34"), Color("7a8e3e")][k % 2], p + Vector3(_rng.randf_range(-0.45, 0.45), -k * 0.36, _rng.randf_range(-0.05, 0.15)), Vector3(1.1, 1.0, 0.7), 7)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			_place(PropFactory.create_bush(_rng), _wing_point(side, -2.0, -9.0))
		_place(_old_tree(4.8, Color("5c4634"), [Color("8a8a3c"), Color("a87c34")]), Vector3(side * 10.4, 0, -8.0))
	_tufts([Color("8a9044"), Color("a89c50"), Color("6c7c38")], 380, 5.1, 15.0)
	if boss:
		for p: Vector3 in [Vector3(-3.2, 0, -5.4), Vector3(3.0, 0, -6.4)]:
			_place(NP.create_brazier(), p, 0.0, 1.15)
			_fire(p + Vector3(0, 1.5, 0), 1.6, Color("4affb8"), 8.0)
	_air("drift", Color(1.0, 0.85, 0.55, 0.6) if not boss else Color(0.5, 1.0, 0.85, 0.8), 34, 0.09)
	_frame_rocks(Color("5c5348"), Color("4e5a30"))


# -----------------------------------------------------------------------------
# Den forlatte gruven
# -----------------------------------------------------------------------------

func _build_mine(boss: bool) -> void:
	_stage({
		"haze": Color("33261c"), "fog": 0.014,
		"ambient": Color("948c98"), "ambient_energy": 0.55,
		"key": Color("ffe6c4"), "key_energy": 0.62,
		"rim": Color("ffb060"), "rim_energy": 0.8,
		"vignette": 0.62,
		"sky": {
			"sky_top": Color("120d0a"), "sky_low": Color("6a4a2c"), "sky_height": 0.22,
			"orb_color": Color("ffc070"), "orb_pos": Vector2(0.07, 0.06), "orb_size": 0.0, "orb_halo": 0.6, "rays": 0.35,
			"kind_a": 5, "color_a": Color("5a4636"), "size_a": Vector2(0.0, 0.13),
			"kind_b": 8, "color_b": Color("3a2c24"), "size_b": Vector2(-0.02, 0.11),
			"kind_c": 5, "color_c": Color("201814"), "size_c": Vector2(-0.03, 0.08),
			"ceiling": 0.4, "ceiling_color": Color("17110e"), "seed": 7.0,
		},
		"ground": {
			"outer_a": Color("4c4038"), "outer_b": Color("6a5a4c"), "outer_line": Color("302722"),
			"inner_kind": 1, "inner_a": Color("665748"), "inner_b": Color("85735e"), "inner_line": Color("40342a"), "inner_scale": 1.1,
			"radius": 4.7, "ragged": 2.0, "haze_range": Vector2(12, 26),
		},
	})
	var stone := Color("6e6056")
	for side: float in [-1.0, 1.0]:
		for i in 5:
			_boulders(_wing_point(side, -2.0, -11.0) + Vector3(side * 1.4, 0, 0), 3, _rng.randf_range(1.1, 1.9), stone, Color(0, 0, 0, 0), _rng.randf_range(1.2, 2.1))
	# Timber frames marching into the dark tunnel, one behind the other.
	for k in 4:
		var z := -7.0 - k * 2.6
		var w := 2.3 - k * 0.08
		var x0 := 0.9 + k * 0.12
		for sx: float in [-1.0, 1.0]:
			PropFactory.add_box(self, Vector3(0.36, 3.7, 0.36), NP.TIMBER.lightened(0.16 - k * 0.03), Vector3(x0 + sx * w, 1.85, z), Vector3(0, 0, sx * 3.0))
			PropFactory.add_box(self, Vector3(0.24, 1.3, 0.24), NP.TIMBER.lightened(0.1), Vector3(x0 + sx * (w - 0.5), 3.2, z), Vector3(0, 0, sx * 42.0))
		PropFactory.add_box(self, Vector3(w * 2.0 + 1.0, 0.38, 0.42), NP.TIMBER.lightened(0.08), Vector3(x0, 3.8, z))
	PropFactory.add_sphere(self, 0.17, Color("ffc46a"), Vector3(0.9, 3.1, -6.9), Vector3(1, 1.3, 1), 8, 2.4)
	_limb(self, Vector3(0.9, 3.25, -6.9), Vector3(0.9, 3.7, -6.9), 0.02, 0.02, NP.IRON, 4)
	_torch_light(Vector3(0.9, 2.9, -6.4), Color(1.0, 0.75, 0.45), 1.7, 8.5)
	_torch_light(Vector3(1.2, 2.4, -12.5), Color(1.0, 0.65, 0.35), 1.8, 8.0)
	# Rails out of the tunnel, a cart heaped with ore.
	for sx: float in [-0.5, 0.5]:
		_limb(self, Vector3(1.15 + sx, 0.09, -18.0), Vector3(0.85 + sx, 0.09, -6.4), 0.05, 0.05, Color("8a8e96"), 4)
		_limb(self, Vector3(0.85 + sx, 0.09, -6.4), Vector3(4.6 + sx, 0.09, -4.2), 0.05, 0.05, Color("8a8e96"), 4)
	for k in 12:
		PropFactory.add_box(self, Vector3(1.6, 0.07, 0.24), NP.TIMBER, Vector3(1.12 - k * 0.02, 0.03, -17.0 + k * 0.9))
	_cart(Vector3(3.5, 0, -4.9), -58.0, Color("ffb84a"))
	for p: Vector3 in [Vector3(-5.6, 0, -5.4), Vector3(6.6, 0, -4.4), Vector3(-7.6, 0, -2.2)]:
		_boulders(p, 3, 0.75, stone.darkened(0.1))
		for k in 7:
			PropFactory.add_lumpy(self, _rng, _rng.randf_range(0.08, 0.17), Color("ffc24a"), p + Vector3(_rng.randf_range(-0.9, 0.9), _rng.randf_range(0.25, 0.85), _rng.randf_range(0.3, 0.7)), Vector3.ONE, 5, 0.25).material_override = PropFactory.material(Color("ffb63a"), 0.6)
	_spikes(Vector3(-4.6, 0, -6.6), 5, 1.4, Color("e88430"), 0.5)
	# Tools somebody left.
	for i in 2:
		var at := Vector3(-3.0 + i * 0.7, 0, -6.9)
		_limb(self, at, at + Vector3(0.25, 1.35, -0.25), 0.045, 0.04, Color("8a6440"), 5)
		_limb(self, at + Vector3(-0.18, 1.2, -0.25), at + Vector3(0.68, 1.36, -0.25), 0.03, 0.05, Color("9aa0a8"), 4)
	_place(PropFactory.create_barrel(), Vector3(-3.9, 0, -7.2), 0.0, 1.2)
	_place(PropFactory.create_crate(0.8), Vector3(-6.4, 0, -6.4), 24.0)
	_fire(Vector3(-6.6, 1.95, -3.4), 0.8, Color("ff9a3a"), 7.5)
	_limb(self, Vector3(-6.75, 0, -3.5), Vector3(-6.6, 1.9, -3.4), 0.07, 0.06, NP.TIMBER, 5)
	if boss:
		# The lord's hoard.
		for i in 40:
			var a := _rng.randf() * TAU
			var r := _rng.randf() * 1.7
			PropFactory.add_cylinder(self, 0.11, 0.11, 0.04, Color("ffcf4a"), Vector3(-1.6 + cos(a) * r, 0.05 + (1.7 - r) * 0.42, -7.6 + sin(a) * r * 0.6), 8, Vector3(_rng.randf_range(-50, 50), 0, _rng.randf_range(-50, 50)), 0.25)
		PropFactory.add_lumpy(self, _rng, 1.5, Color("c8902c"), Vector3(-1.6, 0.0, -7.6), Vector3(1.2, 0.5, 0.75), 9, 0.08)
		_torch_light(Vector3(-1.6, 1.4, -6.4), Color(1.0, 0.75, 0.35), 1.4, 5.0)
	_air("drift", Color(1.0, 0.8, 0.5, 0.45), 34, 0.07)
	_frame_rocks(Color("2a211c"))


func _cart(pos: Vector3, rot_y: float, ore: Color) -> void:
	var c := Node3D.new()
	PropFactory.add_box(c, Vector3(1.0, 0.7, 1.5), Color("6a4c34"), Vector3(0, 0.75, 0))
	for y: float in [0.46, 1.08]:
		PropFactory.add_box(c, Vector3(1.08, 0.1, 1.58), NP.IRON.lightened(0.12), Vector3(0, y, 0))
	for z: float in [-0.5, 0.0, 0.5]:
		PropFactory.add_box(c, Vector3(1.06, 0.66, 0.08), NP.IRON.lightened(0.06), Vector3(0, 0.76, z))
	for sx: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			PropFactory.add_cylinder(c, 0.24, 0.24, 0.09, NP.IRON, Vector3(sx, 0.27, z), 10, Vector3(0, 0, 90))
	for i in 9:
		PropFactory.add_lumpy(c, _rng, _rng.randf_range(0.17, 0.28), ore if i % 2 == 0 else Color("7a6a5c"), Vector3(_rng.randf_range(-0.32, 0.32), _rng.randf_range(1.08, 1.32), _rng.randf_range(-0.55, 0.55)), Vector3.ONE, 5, 0.25)
	_place(c, pos, rot_y)


# -----------------------------------------------------------------------------
# Skyggetempelet
# -----------------------------------------------------------------------------

func _build_temple(boss: bool) -> void:
	_stage({
		"saturation": 1.0, "haze": Color("2c2644"), "fog": 0.01,
		"ambient": Color("948cc0"), "ambient_energy": 0.52,
		"key": Color("f4e6ff"), "key_energy": 0.62,
		"rim": Color("b07aff") if not boss else Color("ff6a9a"), "rim_energy": 1.0,
		"vignette": 0.6,
		"sky": {
			"sky_top": Color("0e0a1a"), "sky_low": Color("5a3c8c"), "sky_height": 0.3,
			"orb_color": Color("c49aff"), "orb_pos": Vector2(0.0, 0.1), "orb_size": 0.0, "orb_halo": 0.5, "rays": 0.3,
			"kind_a": 6, "color_a": Color("4a3a72"), "size_a": Vector2(0.04, 0.3),
			"kind_b": 6, "color_b": Color("2c2248"), "size_b": Vector2(0.0, 0.36), "seed": 12.0,
		},
		"ground": {
			"outer_kind": 2, "outer_a": Color("3c3a4c"), "outer_b": Color("565266"), "outer_line": Color("1c182a"),
			"inner_kind": 3, "inner_a": Color("66627a"), "inner_b": Color("8a8498"), "inner_line": Color("c09a4a"),
			"radius": 5.0, "ragged": 0.0, "gloss": 0.55,
			"rune_color": Color("b884ff") if not boss else Color("ff6a94"), "rune_radius": 4.35, "rune_glow": 1.1,
			"haze_range": Vector2(13, 28),
		},
	})
	var stone := Color("7c7690")
	var gold := Color("d9a943")
	for p: Vector3 in [Vector3(-4.4, 0, -6.6), Vector3(4.4, 0, -6.6), Vector3(-7.0, 0, -3.4), Vector3(7.0, 0, -3.4), Vector3(-5.6, 0, -11.0), Vector3(5.6, 0, -11.0)]:
		_pillar(p, 5.2, stone, false, gold, 1.15)
	# Steps up to the shadow gate: a tall frame filled with violet light.
	for k in 4:
		PropFactory.add_box(self, Vector3(6.6 - k * 0.8, 0.28, 3.4 - k * 0.6), stone.lightened(0.03 * k), Vector3(0, 0.14 + k * 0.28, -10.4))
		PropFactory.add_box(self, Vector3(6.6 - k * 0.8, 0.05, 0.05), gold, Vector3(0, 0.27 + k * 0.28, -8.69 - k * 0.3))
	for sx: float in [-1.0, 1.0]:
		PropFactory.add_box(self, Vector3(0.7, 3.8, 0.8), stone.darkened(0.12), Vector3(sx * 1.55, 3.0, -10.8))
		PropFactory.add_box(self, Vector3(0.12, 3.8, 0.1), gold, Vector3(sx * 1.16, 3.0, -10.38))
		PropFactory.add_prism(self, Vector3(0.7, 1.0, 0.8), stone.darkened(0.12), Vector3(sx * 1.55, 5.4, -10.8))
		_banner(Vector3(sx * 2.9, 1.2, -9.9), 2.5, Color("4a2a7a") if not boss else Color("7a2048"), gold, false)
	PropFactory.add_box(self, Vector3(3.8, 0.6, 0.9), stone.darkened(0.12), Vector3(0, 5.1, -10.8))
	PropFactory.add_box(self, Vector3(0.6, 0.6, 0.12), gold, Vector3(0, 5.1, -10.3), Vector3(0, 0, 45))
	PropFactory.add_sphere(self, 0.19, Color("c89aff") if not boss else Color("ff7aa0"), Vector3(0, 5.1, -10.22), Vector3(1, 1, 0.5), 10, 2.2)
	_curtain(Vector3(0, 3.0, -10.75), Vector2(2.4, 3.8), Color("3a1880") if not boss else Color("7a1444"), Color("c49aff") if not boss else Color("ff9ab8"), 0.35, 1.25)
	_torch_light(Vector3(0, 2.6, -9.0), Color(0.7, 0.45, 1.0) if not boss else Color(1.0, 0.4, 0.6), 1.2, 8.0)
	for p: Vector3 in [Vector3(-3.2, 0, -5.4), Vector3(3.2, 0, -5.4)]:
		PropFactory.add_cylinder(self, 0.16, 0.34, 1.0, stone.darkened(0.2), p + Vector3(0, 0.5, 0), 8)
		PropFactory.add_cylinder(self, 0.5, 0.24, 0.32, gold.darkened(0.1), p + Vector3(0, 1.12, 0), 10)
		_fire(p + Vector3(0, 1.35, 0), 1.35, Color("a860ff") if not boss else Color("ff5a8a"), 7.0)
	for sx: float in [-1.0, 1.0]:
		_boulders(Vector3(sx * 6.0, 0, -5.0), 2, 0.4, stone)
	_mist(Color(0.65, 0.5, 0.95, 0.15), 8, 0.35)
	_air("rise", Color(0.8, 0.6, 1.0, 0.75), 30, 0.09)


# -----------------------------------------------------------------------------
# Isgrotte
# -----------------------------------------------------------------------------

func _build_ice_cave(boss: bool) -> void:
	_stage({
		"haze": Color("4e86b8") if not boss else Color("5a68b8"), "fog": 0.014,
		"ambient": Color("9cb4e0"), "ambient_energy": 0.5,
		"key": Color("fff4ea"), "key_energy": 0.66,
		"rim": Color("8ae4ff"), "rim_energy": 0.9,
		"vignette": 0.55,
		"sky": {
			"sky_top": Color("16365c"), "sky_low": Color("a8e2f8"), "sky_height": 0.26,
			"orb_color": Color("d8f8ff"), "orb_pos": Vector2(-0.05, 0.09), "orb_size": 0.0, "orb_halo": 0.6, "rays": 0.6,
			"kind_a": 8, "color_a": Color("6cb0d8"), "size_a": Vector2(0.0, 0.17),
			"kind_b": 8, "color_b": Color("3a78ac"), "size_b": Vector2(-0.02, 0.14),
			"kind_c": 8, "color_c": Color("1c466e"), "size_c": Vector2(-0.03, 0.1),
			"ceiling": 0.44, "ceiling_color": Color("123050"), "seed": 13.0,
		},
		"ground": {
			"outer_a": Color("7ca6cc"), "outer_b": Color("aecbe2"), "outer_line": Color("5a88b4"),
			"inner_kind": 5, "inner_a": Color("5e94c0"), "inner_b": Color("86b8d8"), "inner_line": Color("d4f0ff"), "inner_scale": 0.55,
			"line_glow": Color("6ad8ff"), "inner_glow": 0.22 if not boss else 0.7,
			"tone": 0.72, "radius": 4.9, "ragged": 1.8, "gloss": 0.85,
			"liquid": 0.26, "liquid_a": Color("1a5a8c"), "liquid_b": Color("4aa4cc"), "haze_range": Vector2(12, 28),
		},
	})
	var ice := Color("8cc4e8")
	for side: float in [-1.0, 1.0]:
		for i in 4:
			_spikes(_wing_point(side, -3.0, -11.0) + Vector3(side * 0.8, 0, 0), 6, _rng.randf_range(2.6, 4.4), ice)
		for i in 3:
			_boulders(_wing_point(side, -2.0, -9.0), 3, 0.8, Color("6a90b4"), NP.SNOW)
	_spikes(Vector3(-5.2, 0, -4.8), 7, 1.9, Color("44b8e8"), 0.55)
	_spikes(Vector3(5.6, 0, -5.4), 7, 2.2, Color("5a94ec"), 0.55)
	_torch_light(Vector3(-5.0, 1.3, -4.0), Color(0.45, 0.85, 1.0), 1.5, 7.0)
	_torch_light(Vector3(5.4, 1.3, -4.6), Color(0.55, 0.7, 1.0), 1.5, 7.0)
	# The frozen fall between two shoulders of rock.
	for sx: float in [-1.0, 1.0]:
		_boulders(Vector3(-0.6 + sx * 3.1, 0, -10.6), 4, 1.7, Color("4e7498"), NP.SNOW, 1.7)
	for k in 5:
		_curtain(Vector3(-2.2 + k * 0.8, 2.6 - (k % 2) * 0.3, -10.2 - (k % 2) * 0.35), Vector2(1.15, 5.4 - (k % 2) * 0.6), Color("5cb0e0"), Color("e6faff"), 0.0, 0.95)
	_place(NP.create_snow_pile(_rng, 1.6), Vector3(-0.6, 0, -9.5))
	if boss:
		# Something was frozen here long ago: a shield and a blade in the ice.
		_limb(self, Vector3(2.3, 0, -7.6), Vector3(2.6, 2.4, -7.8), 0.09, 0.05, Color("c8d4e0"), 4)
		PropFactory.add_box(self, Vector3(0.7, 0.12, 0.14), NP.GOLD, Vector3(2.5, 1.75, -7.72), Vector3(0, 0, -7))
	_mist(Color(0.75, 0.93, 1.0, 0.2), 9)
	_air("snow", Color(0.9, 0.97, 1.0, 0.8), 40, 0.07)
	_frame_rocks(Color("1e4468"), Color("6c9cc4"))


# -----------------------------------------------------------------------------
# Askelandet
# -----------------------------------------------------------------------------

func _build_lava(boss: bool) -> void:
	_stage({
		"haze": Color("4a2018"), "fog": 0.012,
		"saturation": 1.02, "ambient": Color("a08c98"), "ambient_energy": 0.52,
		"key": Color("ffe8d0"), "key_energy": 0.62,
		"rim": Color("ff7a34"), "rim_energy": 1.25,
		"vignette": 0.6,
		"sky": {
			"sky_top": Color("180c0e"), "sky_low": Color("c44a1c"), "sky_height": 0.2,
			"orb_color": Color("ffa04a"), "orb_pos": Vector2(0.05, 0.03), "orb_size": 0.0, "orb_halo": 0.65, "rays": 0.35,
			"kind_a": 5, "color_a": Color("7c3424"), "size_a": Vector2(0.0, 0.16),
			"kind_b": 5, "color_b": Color("43201e"), "size_b": Vector2(-0.01, 0.13),
			"kind_c": 8, "color_c": Color("1e1214"), "size_c": Vector2(-0.03, 0.09),
			"ceiling": 0.42, "ceiling_color": Color("160d10"), "seed": 15.0,
		},
		"ground": {
			"outer_kind": 5, "outer_a": Color("3a3034"), "outer_b": Color("54464a"), "outer_line": Color("241a1c"), "outer_scale": 0.7,
			"line_glow": Color("ff5a14"), "outer_glow": 1.1,
			"inner_kind": 5, "inner_a": Color("5a4e50"), "inner_b": Color("766866"), "inner_line": Color("342a2c"), "inner_scale": 0.8,
			"inner_glow": 0.0 if not boss else 0.55,
			"radius": 4.8, "ragged": 1.8,
			"liquid": 0.42, "liquid_a": Color("e8400c"), "liquid_b": Color("ffb43a"), "liquid_glow": 1.15,
			"haze_range": Vector2(13, 30),
		},
	})
	var rock := Color("66606a")
	for p: Vector3 in [Vector3(-7.4, 0, -4.6), Vector3(7.6, 0, -4.8), Vector3(-5.2, 0, -9.6), Vector3(5.6, 0, -10.0), Vector3(-10.4, 0, -8.4), Vector3(10.6, 0, -8.8)]:
		_basalt(p, 11, _rng.randf_range(3.2, 5.0), rock)
	_basalt(Vector3(-5.0, 0, -5.4), 6, 1.4, rock)
	_basalt(Vector3(5.4, 0, -5.8), 6, 1.7, rock)
	# Lava pouring over a ledge into the lake behind the stage.
	_basalt(Vector3(-2.4, 0, -12.6), 14, 4.8, rock.darkened(0.1))
	_basalt(Vector3(3.0, 0, -12.8), 14, 4.4, rock.darkened(0.1))
	_curtain(Vector3(0.3, 2.3, -12.2), Vector2(2.1, 5.0), Color("d8380a"), Color("ffd060"), 0.55, 1.35)
	_curtain(Vector3(-7.6, 1.8, -8.4), Vector2(0.8, 4.0), Color("d8380a"), Color("ffc850"), 0.5, 1.3, 18.0)
	_torch_light(Vector3(0.3, 1.8, -10.4), Color(1.0, 0.5, 0.2), 1.5, 9.0)
	_torch_light(Vector3(-6.4, 0.9, -4.0), Color(1.0, 0.45, 0.15), 1.6, 6.5)
	_torch_light(Vector3(6.6, 0.9, -4.2), Color(1.0, 0.45, 0.15), 1.6, 6.5)
	# Broken chains from an old forge road.
	for sx: float in [-1.0, 1.0]:
		var foot := Vector3(sx * 3.4, 0, -7.6)
		PropFactory.add_box(self, Vector3(0.7, 0.5, 0.7), rock.darkened(0.25), foot + Vector3(0, 0.25, 0))
		PropFactory.add_box(self, Vector3(0.42, 2.0, 0.42), rock.darkened(0.12), foot + Vector3(0, 1.4, 0))
		PropFactory.add_cylinder(self, 0.4, 0.2, 0.28, NP.IRON, foot + Vector3(0, 2.5, 0), 8)
		_fire(foot + Vector3(0, 2.7, 0), 1.2, Color("ff7a24"), 0.0)
	for i in 9:
		var t := i / 8.0
		PropFactory.add_box(self, Vector3(0.26, 0.09, 0.12), NP.IRON.lightened(0.1), Vector3(lerpf(-3.2, 3.2, t), 2.1 - sin(t * PI) * 0.9, -7.6), Vector3(90.0 * (i % 2), 0, cos(t * PI) * -26.0))
	if boss:
		_spikes(Vector3(-4.4, 0, -7.0), 6, 2.2, Color("ff6a2a"), 1.0)
		_spikes(Vector3(4.6, 0, -7.6), 6, 2.4, Color("ff6a2a"), 1.0)
	_air("rise", Color(1.0, 0.6, 0.22, 1.0), 64, 0.09)
	_air("drift", Color(1.0, 0.5, 0.2, 0.35), 16, 0.12)
	_frame_rocks(Color("20161a"))


func _build_ash(boss: bool) -> void:
	_stage({
		"haze": Color("8c7470") if not boss else Color("803a30"), "fog": 0.012,
		"ambient": Color("aaa4bc"), "ambient_energy": 0.52,
		"key": Color("ffe4c8"), "key_energy": 0.85 if not boss else 0.7,
		"rim": Color("ff8a48"), "rim_energy": 1.0,
		"sky": {
			"sky_top": Color("3c3044"), "sky_low": Color("e08a5c") if not boss else Color("c84a2c"), "sky_height": 0.36,
			"orb_color": Color("ff9a4a"), "orb_pos": Vector2(0.09, 0.2), "orb_size": 0.0, "orb_halo": 0.65,
			"clouds": 0.95, "cloud_color": Color("8c6668"),
			"kind_a": 7, "color_a": Color("6a4a50"), "size_a": Vector2(0.01, 0.19), "glow_color": Color("ff6a1e"),
			"kind_b": 2, "color_b": Color("54393e"), "size_b": Vector2(-0.01, 0.09),
			"kind_c": 5, "color_c": Color("33262a"), "size_c": Vector2(-0.03, 0.055), "seed": 17.0,
		},
		"ground": {
			"outer_a": Color("55525a"), "outer_b": Color("76727a"), "outer_line": Color("403638"),
			"inner_kind": 5, "inner_a": Color("66626a"), "inner_b": Color("86828a"), "inner_line": Color("483c3c"), "inner_scale": 0.75,
			"line_glow": Color("ff5a1c"), "inner_glow": 0.0 if not boss else 0.6,
			"radius": 4.7, "ragged": 2.2,
			"liquid": 0.3, "liquid_a": Color("e0420e"), "liquid_b": Color("ffb040"), "liquid_glow": 1.1,
		},
	})
	var rock := Color("5e5254")
	for side: float in [-1.0, 1.0]:
		for i in 4:
			_place(_old_tree(_rng.randf_range(3.2, 5.0), Color("38302f"), []), _wing_point(side, -4.0, -12.0), _rng.randf() * 360.0)
		for i in 3:
			_boulders(_wing_point(side, -2.0, -9.0), 3, 0.8, rock, Color("8c807c"))
		_basalt(Vector3(side * 8.0, 0, -6.4), 8, 2.6, rock)
	# The rib cage of something huge, half buried in the ash.
	for i in 5:
		for sx: float in [-1.0, 1.0]:
			var x := -4.6 + i * 0.95
			var h := 2.7 - absf(i - 1.6) * 0.38
			var bone := Color("d8ccb6").darkened(i * 0.03)
			_limb(self, Vector3(x, 0, -8.4 + sx * 1.35), Vector3(x + 0.1, h * 0.62, -8.4 + sx * 1.5), 0.17, 0.14, bone, 6)
			_limb(self, Vector3(x + 0.1, h * 0.62, -8.4 + sx * 1.5), Vector3(x + 0.22, h, -8.4 + sx * 0.75), 0.14, 0.05, bone, 6)
	_boulders(Vector3(4.6, 0, -7.0), 4, 0.8, rock, Color("8c807c"))
	_torch_light(Vector3(6.0, 0.8, -4.5), Color(1.0, 0.45, 0.18), 1.4, 6.5)
	_torch_light(Vector3(-6.4, 0.8, -4.0), Color(1.0, 0.45, 0.18), 1.4, 6.5)
	_tufts([Color("7a6a54"), Color("5c5048"), Color("94805c")], 160, 5.0, 14.0, 0.4)
	_mist(Color(0.75, 0.55, 0.5, 0.2), 8)
	_air("snow", Color(0.55, 0.5, 0.5, 0.85), 60, 0.08)
	_air("rise", Color(1.0, 0.6, 0.25, 0.95), 30, 0.08)
	_frame_rocks(Color("2c2428"), Color("5c5254"))


func _build_obsidian(boss: bool) -> void:
	_stage({
		"saturation": 0.98, "haze": Color("3a2438"), "fog": 0.01,
		"ambient": Color("9a90b8"), "ambient_energy": 0.5,
		"key": Color("ffe6ee"), "key_energy": 0.62,
		"rim": Color("ff4a78"), "rim_energy": 1.25,
		"vignette": 0.6,
		"sky": {
			"sky_top": Color("120a1e"), "sky_low": Color("a0284a"), "sky_height": 0.34,
			"orb_color": Color("ff8aa8"), "orb_pos": Vector2(-0.13, 0.15), "orb_size": 0.05, "orb_halo": 0.55, "rays": 0.35,
			"clouds": 0.85, "cloud_color": Color("8a3458"), "stars": 0.4,
			"kind_a": 7, "color_a": Color("4c2a4a"), "size_a": Vector2(-0.01, 0.12), "glow_color": Color("ff4a5a"),
			"kind_b": 8, "color_b": Color("351a38"), "size_b": Vector2(-0.01, 0.17),
			"kind_c": 8, "color_c": Color("180e20"), "size_c": Vector2(-0.03, 0.1), "seed": 19.0,
		},
		"ground": {
			"outer_kind": 2, "outer_a": Color("2e2a3a"), "outer_b": Color("464054"), "outer_line": Color("120e1a"),
			"line_glow": Color("ff3a5a"), "outer_glow": 0.35,
			"inner_kind": 3, "inner_a": Color("4a4458"), "inner_b": Color("686078"), "inner_line": Color("ff4a68"), "inner_glow": 0.4,
			"radius": 5.0, "ragged": 0.0, "gloss": 0.55,
			"rune_color": Color("ff6a8a") if not boss else Color("d07aff"), "rune_radius": 4.35, "rune_glow": 1.2,
			"haze_range": Vector2(13, 28),
		},
	})
	var glass := Color("3c3050")
	for side: float in [-1.0, 1.0]:
		for i in 3:
			_spikes(_wing_point(side, -4.5, -11.0) + Vector3(side * 0.8, 0, 0), 6, _rng.randf_range(3.0, 4.8), glass)
		_spikes(Vector3(side * 5.6, 0, -4.6), 6, 1.7, Color("e83a6a"), 0.6)
		_torch_light(Vector3(side * 5.4, 1.2, -4.0), Color(1.0, 0.45, 0.55), 0.8, 6.5)
		# Pylons with a burning seam.
		for z: float in [-7.4, -10.4]:
			var p := Vector3(side * 3.7, 0, z)
			PropFactory.add_box(self, Vector3(1.3, 0.4, 1.3), glass.darkened(0.2), p + Vector3(0, 0.2, 0))
			PropFactory.add_cylinder(self, 0.32, 0.72, 4.2, glass, p + Vector3(0, 2.4, 0), 4, Vector3(0, 45, 0))
			PropFactory.add_cylinder(self, 0.0, 0.32, 0.6, glass.lightened(0.1), p + Vector3(0, 4.8, 0), 4, Vector3(0, 45, 0))
			PropFactory.add_box(self, Vector3(0.09, 3.0, 0.06), Color("ff5a7a"), p + Vector3(0, 2.3, 0.4), Vector3(-5, 0, 0), 1.7)
	# The heart of the tower hangs over its cradle.
	for k in 3:
		PropFactory.add_cylinder(self, 1.9 - k * 0.4, 2.1 - k * 0.4, 0.3, glass.lightened(0.04 * k), Vector3(0, 0.15 + k * 0.3, -9.0), 8)
	for k in 6:
		var a := TAU * k / 6.0 + 0.26
		var foot := Vector3(cos(a) * 1.05, 0.9, -9.0 + sin(a) * 1.05)
		_limb(self, foot, foot + Vector3(cos(a) * 0.35, 1.1, sin(a) * 0.35), 0.15, 0.09, glass, 5)
		_limb(self, foot + Vector3(cos(a) * 0.35, 1.1, sin(a) * 0.35), foot + Vector3(-cos(a) * 0.35, 1.9, -sin(a) * 0.35), 0.09, 0.02, glass, 5)
	var heart := Node3D.new()
	heart.add_to_group(PropFactory.DYNAMIC_GROUP)
	heart.position = Vector3(0, 2.6, -9.0)
	add_child(heart)
	var core := Color("ff6a9a") if not boss else Color("c07aff")
	PropFactory.add_cylinder(heart, 0.0, 0.5, 0.95, core, Vector3(0, 0.47, 0), 6, Vector3.ZERO, 1.6)
	PropFactory.add_cylinder(heart, 0.5, 0.0, 0.7, core, Vector3(0, -0.35, 0), 6, Vector3.ZERO, 1.6)
	var tw := heart.create_tween().set_loops()
	tw.tween_property(heart, "rotation:y", TAU, 9.0).from(0.0)
	_torch_light(Vector3(0, 2.6, -7.6), Color(1.0, 0.45, 0.65) if not boss else Color(0.75, 0.45, 1.0), 1.0, 8.0)
	_mist(Color(0.75, 0.3, 0.5, 0.16), 8, 0.35)
	_air("rise", Color(1.0, 0.5, 0.6, 0.9), 44, 0.09)
	_frame_rocks(Color("1c1426"))
