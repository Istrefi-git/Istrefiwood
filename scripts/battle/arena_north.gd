extends "res://scripts/battle/battle_arena.gd"
## Battle backdrops for the places of phase 6 (the encounter's `arena`):
##   "darkforest" - Skyggenes skog: black trees, glowing mushrooms, purple haze
##   "mountain"   - Frostfjellene: snow, snowy pines and peaks, falling snow
##   "snow"       - the open snow around Frostheim (lighter mountain)
##   "ruins"      - De gamle ruinene: broken columns and glowing runes at dusk
##   "mine"       - Den forlatte gruven: timber props, rails, ore and lanterns
##   "temple"     - Skyggetempelet: obsidian floor, pillars, violet fire
##   "isgrotte"   - an ice cave of blue crystals
##   "lava"       - Askelandet (phase 10): a cave of black basalt, lava and embers
##   "obsidian"   - Obsidiantårnet: black glass pillars and red-violet fire
## Every other theme goes to battle_arena.gd (forest, house, cave).

const NP := preload("res://scripts/world/nordic_props.gd")
const SnowShader := preload("res://assets/shaders/snow_ground.gdshader")

const NORTH := ["darkforest", "mountain", "snow", "ruins", "mine", "temple", "isgrotte", "lava", "obsidian"]


func build(boss: bool, theme: String = "forest") -> void:
	if not theme in NORTH:
		super.build(boss, theme)
		return
	_rng.seed = 5151 if boss else 2626
	match theme:
		"darkforest":
			_build_darkforest(boss)
		"mountain", "snow":
			_build_mountain(boss, theme == "snow")
		"ruins":
			_build_ruins(boss)
		"mine":
			_build_mine(boss)
		"temple":
			_build_temple(boss)
		"isgrotte":
			_build_ice_cave(boss)
		"lava":
			_build_lava(boss, false)
		"obsidian":
			_build_lava(boss, true)


# -----------------------------------------------------------------------------
# Shared pieces
# -----------------------------------------------------------------------------

## Outdoor light: sky colour as background, a sun and soft ambient light.
func _outdoor(sky: Color, ambient: Color, ambient_energy: float, fog: Color, fog_density: float,
		sun_color: Color, sun_energy: float) -> void:
	_indoor_environment(sky, ambient, ambient_energy, fog, fog_density, sun_color, sun_energy)


func _flat_ground(color: Color, size: float = 80.0) -> void:
	PropFactory.add_box(self, Vector3(size, 0.1, size), color, Vector3(0, -0.05, -10))


## The circle the fighters stand on.
func _floor_circle(edge: Color, inner: Color) -> void:
	PropFactory.add_cylinder(self, 5.6, 5.6, 0.03, edge, Vector3(0, 0.015, 0), 40).add_to_group(PropFactory.DYNAMIC_GROUP)
	PropFactory.add_cylinder(self, 5.0, 5.0, 0.04, inner, Vector3(0, 0.02, 0), 40).add_to_group(PropFactory.DYNAMIC_GROUP)


## Points in a horseshoe behind and beside the fighters (camera side open).
func _back_point(inner: float, outer: float) -> Vector3:
	for i in 40:
		var a := _rng.randf_range(-PI * 1.05, PI * 0.05)
		var r := _rng.randf_range(inner, outer)
		var p := Vector3(cos(a) * r * 1.3, 0, sin(a) * r)
		if p.z <= 3.0:
			return p
	return Vector3(0, 0, -outer)


func _particles(color: Color, amount: int, falling: bool, size: float = 0.06) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 7.0 if falling else 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(14, 0.5 if falling else 2.0, 8)
	p.position = Vector3(0, 8.0 if falling else 2.0, -3)
	p.direction = Vector3(0.2, -1, 0) if falling else Vector3.UP
	p.spread = 15.0 if falling else 180.0
	p.gravity = Vector3(0, -0.6, 0) if falling else Vector3.ZERO
	p.initial_velocity_min = 0.6 if falling else 0.05
	p.initial_velocity_max = 1.2 if falling else 0.22
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if not falling:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = color
	qm.material = mat
	p.mesh = qm
	add_child(p)


func _glow_crystals(at: Vector3, color: Color, count: int, light: bool) -> void:
	for k in count:
		var h := _rng.randf_range(0.5, 1.4)
		PropFactory.add_prism(self, Vector3(0.24, h, 0.24), color,
			at + Vector3(_rng.randf_range(-0.45, 0.45), h * 0.4, _rng.randf_range(-0.45, 0.45)),
			Vector3(_rng.randf_range(-25, 25), 0, _rng.randf_range(-25, 25)), 1.5)
	if light:
		_torch_light(at + Vector3(0, 1.0, 0), color, 1.4, 7.0)


func _column(stone: Color, broken: bool) -> Node3D:
	var col := Node3D.new()
	var hgt := _rng.randf_range(1.6, 2.6) if broken else _rng.randf_range(3.6, 5.0)
	PropFactory.add_box(col, Vector3(1.1, 0.4, 1.1), stone.darkened(0.1), Vector3(0, 0.2, 0))
	PropFactory.add_cylinder(col, 0.38, 0.42, hgt, stone, Vector3(0, 0.4 + hgt * 0.5, 0), 10)
	for k in 6:
		var a := k * TAU / 6.0
		PropFactory.add_box(col, Vector3(0.06, hgt * 0.95, 0.06), stone.darkened(0.14), Vector3(cos(a) * 0.4, 0.4 + hgt * 0.5, sin(a) * 0.4))
	if not broken:
		PropFactory.add_box(col, Vector3(1.0, 0.35, 1.0), stone.lightened(0.05), Vector3(0, 0.55 + hgt, 0))
	return col


# -----------------------------------------------------------------------------
# Skyggenes skog
# -----------------------------------------------------------------------------

func _build_darkforest(boss: bool) -> void:
	_outdoor(Color("141a24"), Color("6a7890"), 0.5, Color("222a36"), 0.03 if boss else 0.02,
		Color("b0b8ff"), 0.45)
	_flat_ground(Color("27332c"))
	_floor_circle(Color("1e2620"), Color("3a3a34"))
	for i in 46:
		var p := _back_point(8.0, 20.0)
		var tree := Node3D.new()
		var s := _rng.randf_range(1.0, 1.6)
		var trunk := Color("2a2226")
		var h := 2.6 * s
		PropFactory.add_cylinder(tree, 0.16 * s, 0.34 * s, h, trunk, Vector3(0, h * 0.5, 0), 6, Vector3(0, 0, _rng.randf_range(-7, 7)))
		for k in 3:
			var a := _rng.randf() * TAU
			PropFactory.add_cylinder(tree, 0.03 * s, 0.1 * s, 1.2 * s, trunk, Vector3(cos(a) * 0.35 * s, h * 0.8, sin(a) * 0.35 * s), 5,
				Vector3(rad_to_deg(sin(a)) * 0.7, 0, -rad_to_deg(cos(a)) * 0.7))
		var canopy := [Color("2a4a44"), Color("2e3c50"), Color("3a3454"), Color("26443e")]
		for k in 4:
			PropFactory.add_sphere(tree, _rng.randf_range(0.8, 1.2) * s, canopy[_rng.randi() % canopy.size()],
				Vector3(_rng.randf_range(-0.6, 0.6) * s, h + _rng.randf_range(0.0, 1.0) * s, _rng.randf_range(-0.6, 0.6) * s), Vector3(1.2, 0.75, 1.1), 7)
		tree.position = p
		tree.rotation.y = _rng.randf() * TAU
		add_child(tree)
	for i in 14:
		var p := _ring_point(5.6, 12.0)
		var col: Color = [Color("6af0ff"), Color("b07aff"), Color("7aff9a")][i % 3]
		for k in _rng.randi_range(3, 5):
			var q := p + Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.4, 0.4))
			var hgt := _rng.randf_range(0.12, 0.35)
			PropFactory.add_cylinder(self, 0.025, 0.035, hgt, Color("d8d0e0"), q + Vector3(0, hgt * 0.5, 0), 5)
			PropFactory.add_sphere(self, _rng.randf_range(0.07, 0.14), col, q + Vector3(0, hgt, 0), Vector3(1, 0.5, 1), 7, 2.0)
	for p: Vector3 in [Vector3(-6, 0.6, -4), Vector3(6.5, 0.6, -5)]:
		_torch_light(p, Color(0.6, 0.45, 1.0), 1.2, 9.0)
	for i in 10:
		var rock := PropFactory.create_rock(_rng, _rng.randf_range(0.5, 1.1), false)
		rock.position = _ring_point(6.0, 13.0)
		add_child(rock)
	_particles(Color(0.7, 0.5, 1.0, 0.6), 50, false)


# -----------------------------------------------------------------------------
# Frostfjellene (and the snow round Frostheim)
# -----------------------------------------------------------------------------

func _build_mountain(boss: bool, light: bool) -> void:
	_outdoor(Color("7a90ac") if not boss else Color("62769a"), Color("8a9ab4"), 0.32, Color("9aaac0"),
		0.006 if not boss else 0.012, Color("fff0e0"), 0.62)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(90, 90)
	ground.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = SnowShader
	mat.set_shader_parameter("color_dark", Color("8a98ac"))
	mat.set_shader_parameter("color_mid", Color("a8b6c8"))
	mat.set_shader_parameter("color_light", Color("c4d0de"))
	mat.set_shader_parameter("color_patch", Color("8a8f94") if not light else Color("9aa27a"))
	mat.set_shader_parameter("patch_amount", 0.12)
	mat.set_shader_parameter("sparkle", 0.6)
	ground.material_override = mat
	ground.position = Vector3(0, 0, -10)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	_floor_circle(Color("7e8a9a"), Color("9aa6b6"))
	for i in (30 if light else 40):
		var tree := NP.create_snowy_pine(_rng, boss)
		tree.position = _back_point(8.5, 20.0)
		tree.scale = Vector3.ONE * _rng.randf_range(1.0, 1.6)
		add_child(tree)
	for i in 12:
		var rock := PropFactory.create_rock(_rng, _rng.randf_range(0.6, 1.4), false)
		rock.position = _ring_point(6.0, 13.0)
		PropFactory.add_sphere(rock, 0.45, NP.SNOW, Vector3(0, 0.45, 0), Vector3(1.2, 0.4, 1.1), 7)
		add_child(rock)
	for i in 8:
		var pile := NP.create_snow_pile(_rng, _rng.randf_range(0.8, 1.6))
		pile.position = _ring_point(5.8, 12.0)
		add_child(pile)
	# Peaks far behind.
	for i in 7:
		var x := -40.0 + i * 13.0 + _rng.randf_range(-3, 3)
		var h := _rng.randf_range(14.0, 24.0)
		var r := _rng.randf_range(9.0, 13.0)
		var z := -38.0 - _rng.randf_range(0, 8)
		PropFactory.add_cylinder(self, 0.0, r, h, Color("7a8aa0"), Vector3(x, h * 0.5 - 1.0, z), 6)
		PropFactory.add_cylinder(self, 0.0, r * 0.42, h * 0.42, NP.SNOW, Vector3(x, h * 0.79 - 1.0, z), 6)
	if boss:
		for p: Vector3 in [Vector3(-7, 0, -5), Vector3(7, 0, -6)]:
			_glow_crystals(p, Color("9fe0ff"), 5, true)
	_particles(Color(1, 1, 1, 0.85), 90 if not light else 60, true, 0.08)


# -----------------------------------------------------------------------------
# De gamle ruinene
# -----------------------------------------------------------------------------

func _build_ruins(boss: bool) -> void:
	_outdoor(Color("5a5a70"), Color("9a9088"), 0.35, Color("6a6058"), 0.008, Color("ffc890"), 0.6)
	_flat_ground(Color("5a5a44"))
	# Old flagstones.
	for i in 60:
		var p := _ring_point(0.0, 9.0)
		var s := _rng.randf_range(0.8, 1.4)
		PropFactory.add_box(self, Vector3(s, 0.06, s * _rng.randf_range(0.7, 1.0)), Color("847e6a").darkened(_rng.randf_range(0.0, 0.2)),
			p + Vector3(0, 0.02, 0), Vector3(0, _rng.randf() * 90.0, 0))
	_floor_circle(Color("625c4c"), Color("8a836e"))
	# Rune ring around the fighters.
	for i in 12:
		var a := TAU * i / 12.0
		PropFactory.add_box(self, Vector3(0.18, 0.02, 0.5), Color("9affd0"), Vector3(cos(a) * 5.3, 0.05, sin(a) * 5.3 * 0.8),
			Vector3(0, -rad_to_deg(a), 0), 0.6)
	var stone := Color("9a937e")
	for i in 14:
		var col := _column(stone.darkened(_rng.randf_range(0.0, 0.12)), _rng.randf() < 0.45)
		col.position = _back_point(7.5, 16.0)
		add_child(col)
	for i in 5:
		var fallen := Node3D.new()
		PropFactory.add_cylinder(fallen, 0.42, 0.42, 3.6, stone.darkened(0.08), Vector3(0, 0.42, 0), 10, Vector3(0, 0, 90))
		fallen.position = _back_point(7.0, 13.0)
		fallen.rotation.y = _rng.randf() * TAU
		add_child(fallen)
	# A broken arch behind.
	var arch := Node3D.new()
	for sx: float in [-1.0, 1.0]:
		PropFactory.add_box(arch, Vector3(1.2, 5.0, 1.2), stone, Vector3(sx * 2.4, 2.5, 0))
	PropFactory.add_box(arch, Vector3(4.2, 0.9, 1.2), stone.darkened(0.06), Vector3(-0.6, 5.3, 0), Vector3(0, 0, -6))
	arch.position = Vector3(1.0, 0, -11)
	add_child(arch)
	for i in 14:
		var r := Node3D.new()
		var s := _rng.randf_range(0.25, 0.5)
		PropFactory.add_box(r, Vector3(s * 1.4, s, s), Color("a59e88").darkened(_rng.randf_range(0.0, 0.2)), Vector3(0, s * 0.5, 0),
			Vector3(0, _rng.randf() * 90.0, _rng.randf_range(-15, 15)))
		r.position = _ring_point(5.8, 12.0)
		add_child(r)
	if boss:
		for p: Vector3 in [Vector3(-6, 0, -4), Vector3(6, 0, -5)]:
			var br := NP.create_brazier()
			br.position = p
			add_child(br)
			_torch_light(p + Vector3(0, 1.4, 0), Color(1.0, 0.8, 0.45), 1.6, 9.0)
	_particles(Color(0.6, 1.0, 0.85, 0.5), 36, false)


# -----------------------------------------------------------------------------
# Den forlatte gruven
# -----------------------------------------------------------------------------

func _build_mine(boss: bool) -> void:
	_indoor_environment(Color("0a0806"), Color("6a5a4a"), 0.6, Color("2a2018"), 0.02, Color("ffd8a8"), 0.3)
	_flat_ground(Color("4a3e34"), 50.0)
	_floor_circle(Color("3a3028"), Color("5a4c3e"))
	# Rock walls.
	for i in 44:
		var a := _rng.randf_range(-PI * 1.08, PI * 0.08)
		var r := _rng.randf_range(8.5, 13.0)
		var p := Vector3(cos(a) * r * 1.25, 0, sin(a) * r * 0.75 - 1.0)
		if p.z > 2.5:
			continue
		var rock := PropFactory.create_rock(_rng, _rng.randf_range(2.0, 3.4), false)
		rock.position = p
		rock.scale = Vector3(1, _rng.randf_range(1.6, 3.0), 1)
		add_child(rock)
	# Timber props holding up the roof, and rails.
	for x: float in [-6.0, -2.0, 2.0, 6.0]:
		var z := -6.5 + absf(x) * 0.15
		for sx: float in [-0.9, 0.9]:
			PropFactory.add_box(self, Vector3(0.3, 3.4, 0.3), NP.TIMBER, Vector3(x + sx, 1.7, z))
		PropFactory.add_box(self, Vector3(2.3, 0.3, 0.36), NP.TIMBER_DARK, Vector3(x, 3.45, z))
	for sx: float in [-0.5, 0.5]:
		PropFactory.add_box(self, Vector3(0.08, 0.08, 18), NP.IRON, Vector3(8.5 + sx, 0.06, -3), Vector3(0, 12, 0))
	for k in 12:
		PropFactory.add_box(self, Vector3(1.4, 0.06, 0.2), NP.TIMBER_DARK, Vector3(8.5 + (k - 6) * 0.2, 0.03, -3 + (k - 6) * 1.4), Vector3(0, 12, 0))
	var cart := NP.create_cart()
	cart.position = Vector3(8.2, 0, -5)
	cart.rotation_degrees.y = 12
	add_child(cart)
	# Ore veins and lanterns.
	for p: Vector3 in [Vector3(-7.5, 0, -3.5), Vector3(4.5, 0, -7.0)]:
		_glow_crystals(p, Color("ffb070"), 4, false)
	for p: Vector3 in [Vector3(-4.0, 2.6, -6.3), Vector3(4.0, 2.6, -6.6), Vector3(-8.0, 2.4, -1.5)]:
		PropFactory.add_sphere(self, 0.16, Color("ffc46a"), p, Vector3(1, 1.3, 1), 8, 2.2)
		_torch_light(p, Color(1.0, 0.7, 0.4), 1.5 if not boss else 1.2, 8.0)
	if boss:
		# The lord's hoard: piles of ore and a broken throne of crates.
		for p: Vector3 in [Vector3(-3, 0, -7), Vector3(3.5, 0, -7.5)]:
			for k in 4:
				var crate := PropFactory.create_crate(_rng.randf_range(0.6, 0.9))
				crate.position = p + Vector3(_rng.randf_range(-0.8, 0.8), 0, _rng.randf_range(-0.5, 0.5))
				crate.rotation.y = _rng.randf() * TAU
				add_child(crate)
		_torch_light(Vector3(0, 1.0, -3), Color(1.0, 0.4, 0.2), 1.2, 10.0)
	_particles(Color(1.0, 0.85, 0.6, 0.45), 40, false)


# -----------------------------------------------------------------------------
# Skyggetempelet
# -----------------------------------------------------------------------------

func _build_temple(boss: bool) -> void:
	_indoor_environment(Color("08060c"), Color("5a4a78"), 0.65, Color("1a1028"), 0.02, Color("c8b0ff"), 0.35)
	# Obsidian tiles.
	for x in range(-10, 11, 2):
		for z in range(-14, 5, 2):
			var dark := (x + z) % 4 == 0
			PropFactory.add_box(self, Vector3(1.96, 0.1, 1.96), Color("2a2434") if dark else Color("3a3446"), Vector3(x, -0.05, z))
	_floor_circle(Color("4a3a20"), Color("2a2234"))
	for i in 16:
		var a := TAU * i / 16.0
		PropFactory.add_box(self, Vector3(0.14, 0.02, 0.6), Color("b080ff"), Vector3(cos(a) * 5.2, 0.05, sin(a) * 5.2),
			Vector3(0, -rad_to_deg(a), 0), 1.4)
	# Pillars with violet fire.
	for x: float in [-9.0, -5.0, 5.0, 9.0]:
		var z := -7.0 + absf(x) * 0.25
		PropFactory.add_box(self, Vector3(1.2, 0.4, 1.2), Color("3a3446"), Vector3(x, 0.2, z))
		PropFactory.add_box(self, Vector3(0.9, 6.0, 0.9), Color("2e2838"), Vector3(x, 3.2, z))
		PropFactory.add_box(self, Vector3(1.0, 0.12, 1.0), NP.GOLD, Vector3(x, 1.6, z))
		PropFactory.add_box(self, Vector3(1.0, 0.12, 1.0), NP.GOLD, Vector3(x, 5.6, z))
		PropFactory.add_cylinder(self, 0.4, 0.25, 0.4, Color("3a3446"), Vector3(x, 0.6, z + 1.0), 8)
		PropFactory.add_sphere(self, 0.28, Color("b070ff"), Vector3(x, 1.0, z + 1.0), Vector3(1, 1.4, 1), 8, 2.4)
		_torch_light(Vector3(x, 1.4, z + 1.0), Color(0.7, 0.45, 1.0), 1.4, 8.0)
	# Back wall with the guardian's sigil.
	PropFactory.add_box(self, Vector3(26, 8, 0.6), Color("221c2c"), Vector3(0, 4, -11))
	PropFactory.add_cylinder(self, 1.6, 1.6, 0.1, NP.GOLD, Vector3(0, 4.2, -10.65), 24, Vector3(90, 0, 0))
	PropFactory.add_cylinder(self, 1.2, 1.2, 0.12, Color("b080ff"), Vector3(0, 4.2, -10.6), 24, Vector3(90, 0, 0), 1.4)
	for sx: float in [-1.0, 1.0]:
		var st := NP.create_statue()
		st.position = Vector3(sx * 3.5, 0, -9.5)
		add_child(st)
	if boss:
		_torch_light(Vector3(0, 3.0, -6), Color(0.6, 0.3, 1.0), 1.5, 12.0)
	_particles(Color(0.75, 0.55, 1.0, 0.55), 50, false)


# -----------------------------------------------------------------------------
# Isgrotte
# -----------------------------------------------------------------------------

func _build_ice_cave(boss: bool) -> void:
	_indoor_environment(Color("060a12"), Color("7aa0c8"), 0.8, Color("1a2838"), 0.02, Color("bfe4ff"), 0.4)
	_flat_ground(Color("8aa8c4"), 50.0)
	_floor_circle(Color("6a8aa8"), Color("b8d4ea"))
	for i in 40:
		var a := _rng.randf_range(-PI * 1.08, PI * 0.08)
		var r := _rng.randf_range(8.5, 13.0)
		var p := Vector3(cos(a) * r * 1.25, 0, sin(a) * r * 0.75 - 1.0)
		if p.z > 2.5:
			continue
		var h := _rng.randf_range(3.0, 7.0)
		PropFactory.add_cylinder(self, _rng.randf_range(0.3, 0.8), _rng.randf_range(1.4, 2.4), h, Color("9cc4e4"), p + Vector3(0, h * 0.5, 0), 6)
	for p: Vector3 in [Vector3(-6.5, 0, -4.5), Vector3(5.5, 0, -5.5), Vector3(-9.0, 0, 0.5), Vector3(9.0, 0, -1.0)]:
		_glow_crystals(p, Color("9fe0ff"), 5, true)
	_particles(Color(0.8, 0.95, 1.0, 0.6), 50, false)


# -----------------------------------------------------------------------------
# Askelandet (phase 10)
# -----------------------------------------------------------------------------

## Black basalt, glowing lava cracks and pools, embers in the air. The
## obsidian tower is the same with glass pillars and a violet-red glow.
func _build_lava(boss: bool, obsidian: bool) -> void:
	var glow := Color("ff6a1a") if not obsidian else Color("ff4a6a")
	_indoor_environment(Color("0c0605"), Color("c08060") if not obsidian else Color("a07090"), 0.8,
		Color("2a1008"), 0.025 if boss else 0.018, Color("ffb070"), 0.45)
	_flat_ground(Color("2e2624") if not obsidian else Color("1e1a22"), 50.0)
	_floor_circle(Color("1a1412"), Color("4a3c36") if not obsidian else Color("3a3040"))
	# Glowing cracks in the floor around the circle.
	for k in 18:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(5.8, 11.0)
		var p := Vector3(cos(a) * r * 1.2, 0.02, sin(a) * r * 0.8 - 1.0)
		if p.z > 2.5:
			continue
		PropFactory.add_box(self, Vector3(_rng.randf_range(0.8, 2.2), 0.03, 0.08), glow, p, Vector3(0, _rng.randf() * 180.0, 0), 2.5)
	# Rock walls (or obsidian pillars) behind.
	for i in 38:
		var a2 := _rng.randf_range(-PI * 1.08, PI * 0.08)
		var r2 := _rng.randf_range(8.5, 13.5)
		var p2 := Vector3(cos(a2) * r2 * 1.25, 0, sin(a2) * r2 * 0.75 - 1.0)
		if p2.z > 2.5:
			continue
		var h := _rng.randf_range(3.0, 7.5)
		if obsidian:
			PropFactory.add_prism(self, Vector3(_rng.randf_range(0.8, 1.6), h, _rng.randf_range(0.8, 1.6)), Color("181420"),
				p2 + Vector3(0, h * 0.5, 0), Vector3(_rng.randf_range(-8, 8), _rng.randf() * 90.0, _rng.randf_range(-8, 8)))
		else:
			PropFactory.add_cylinder(self, _rng.randf_range(0.4, 0.9), _rng.randf_range(1.5, 2.6), h, Color("3a302c").darkened(_rng.randf() * 0.3),
				p2 + Vector3(0, h * 0.5, 0), 6)
	# Lava pools with light.
	for p3: Vector3 in [Vector3(-7.5, 0, -4.0), Vector3(6.5, 0, -5.0), Vector3(-10.0, 0, 1.0), Vector3(10.0, 0, -0.5)]:
		var pr := _rng.randf_range(1.0, 1.8)
		PropFactory.add_cylinder(self, pr + 0.35, pr + 0.45, 0.12, Color("1a1210"), p3 + Vector3(0, 0.03, 0), 14)
		PropFactory.add_cylinder(self, pr, pr, 0.13, glow, p3 + Vector3(0, 0.06, 0), 14, Vector3.ZERO, 2.2)
		_torch_light(p3 + Vector3(0, 1.0, 0), glow, 1.6, 7.0)
	if obsidian:
		for p4: Vector3 in [Vector3(-5.5, 0, -6.5), Vector3(5.0, 0, -7.0)]:
			_glow_crystals(p4, Color("c070ff"), 4, true)
	_particles(Color(1.0, 0.55, 0.2, 0.75), 70, false, 0.05)
	_particles(Color(0.35, 0.32, 0.3, 0.7), 40, true, 0.07)
