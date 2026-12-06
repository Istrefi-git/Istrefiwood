extends "res://scripts/world/region_builder.gd"
## The wilds: places with paths, landmarks and lots of nature, built from the
## place's `layout` (area_catalog.gd). Four looks:
##   utmark      Ravnedalen, Greenvale's green outlands: meadows, goblin camp
##   skyggeskog  Skyggenes skog: dark twisted trees, fog, glowing mushrooms,
##               wisps, ruined houses and a hidden grove
##   frostfjell  Frostfjellene: snow, cliffs and passes, a chasm with a
##               bridge, a frozen lake, ice and caves
##   ruiner      De gamle ruinene: columns, temples, statues, runes, obelisks
##
## layout keys: "paths": [[from, to, width]], "landmarks": [{type, pos, ...}],
## "trees": number of trees, "rocks": number of rocks, "props": extra scatter.

const GrassShader := preload("res://assets/shaders/grass_ground.gdshader")
const WaterShader := preload("res://assets/shaders/water.gdshader")

## Look per theme: ground colours (dark, mid, light, patch), path colours,
## environment (background, ambient, ambient energy, fog, fog density, sun,
## sun energy).
const THEMES := {
	"utmark": {"path": Color("c9a874"), "path_edge": Color("9c7f55")},
	"skyggeskog": {
		"ground": [Color("1d2a24"), Color("27362c"), Color("34463a"), Color("3a3048")], "patch": 0.5, "sparkle": 0.0,
		"path": Color("4a4038"), "path_edge": Color("2e2822"),
		"env": [Color("1a1c26"), Color("5a5a7a"), 0.75, Color("2a2c3c"), 0.009, Color("c8b8ff"), 0.55]},
	"frostfjell": {
		"ground": [Color("97a6ba"), Color("b0bdcd"), Color("ccd6e3"), Color("6f7a8a")], "patch": 0.4, "sparkle": 0.8,
		"path": Color("8e98a6"), "path_edge": Color("6a7380"),
		"env": [Color("aabdd4"), Color("8098bc"), 0.5, Color("c4d4e8"), 0.004, Color("e8f0ff"), 0.7]},
	"ruiner": {
		"ground": [Color("6e6858"), Color("857e6a"), Color("9c957e"), Color("5a6a4a")], "patch": 0.5, "sparkle": 0.0,
		"path": Color("b9b09a"), "path_edge": Color("8a8370"),
		"env": [Color("6a5a70"), Color("8a7a98"), 0.55, Color("9a8aa0"), 0.004, Color("ffd2a0"), 0.8]},
}

var _theme: Dictionary = {}
var _water: ShaderMaterial


func build(area_data: Resource) -> void:
	_begin(area_data)
	_theme = THEMES.get(str(area.theme), THEMES["utmark"])
	_water = ShaderMaterial.new()
	_water.shader = WaterShader
	_ground_for_theme()
	var layout: Dictionary = area.layout
	for p: Array in layout.get("paths", []):
		_street(p[0], p[1], float(p[2]), _theme["path"], _theme["path_edge"])
	for lm: Dictionary in layout.get("landmarks", []):
		_landmark(lm)
	_scatter_nature(int(layout.get("trees", 60)), int(layout.get("rocks", 20)), int(layout.get("props", 12)))
	_border()
	_atmosphere()
	_finish()


# -----------------------------------------------------------------------------
# Ground, border and atmosphere
# -----------------------------------------------------------------------------

func _ground_for_theme() -> void:
	if str(area.theme) == "utmark":
		_environment(Color("a8d0f0"), Color("b8c8d8"), 0.7, Color("dfe8d0"), 0.004, Color("fff0d8"), 1.0)
		var ground := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = area.size + Vector2(90, 90)
		ground.mesh = plane
		var mat := ShaderMaterial.new()
		mat.shader = GrassShader
		mat.set_shader_parameter("color_dark", Color(0.27, 0.48, 0.19))
		mat.set_shader_parameter("color_mid", Color(0.35, 0.58, 0.22))
		mat.set_shader_parameter("color_light", Color(0.48, 0.68, 0.28))
		mat.set_shader_parameter("color_dry", Color(0.66, 0.66, 0.32))
		ground.material_override = mat
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ground)
		_ground_collider()
		return
	var env: Array = _theme["env"]
	_environment(env[0], env[1], env[2], env[3], env[4], env[5], env[6])
	var g: Array = _theme["ground"]
	_ground(g, float(_theme["patch"]), float(_theme["sparkle"]))


## Thick nature outside the walkable area so the place never ends in a void.
func _border() -> void:
	var h := _half
	for i in 110:
		var side := i % 4
		var p := Vector2.ZERO
		match side:
			0: p = Vector2(_rng.randf_range(-h.x - 9, h.x + 9), -h.y - _rng.randf_range(1.5, 9.0))
			1: p = Vector2(-h.x - _rng.randf_range(1.5, 9.0), _rng.randf_range(-h.y - 9, h.y + 9))
			2: p = Vector2(_rng.randf_range(-h.x - 9, h.x + 9), h.y + _rng.randf_range(1.5, 6.0))
			_: p = Vector2(h.x + _rng.randf_range(1.5, 6.0), _rng.randf_range(-h.y - 9, h.y + 9))
		# Keep the way in clear (the exit lies near an edge).
		if p.distance_to(area.exit_position) < 7.0:
			continue
		var node: Node3D
		if str(area.theme) == "frostfjell" and side < 2:
			node = _cliff_block(_rng.randf_range(2.5, 4.5), _rng.randf_range(4.0, 9.0))
		elif str(area.theme) == "ruiner" and i % 3 == 0:
			node = _column(_rng.randf() < 0.5)
		else:
			node = _tree()
			node.scale *= _rng.randf_range(1.1, 1.5)
		node.position = Vector3(p.x, 0, p.y)
		node.rotation_degrees.y = _rng.randf() * 360.0
		_nav_region.add_child(node)
	if str(area.theme) == "frostfjell":
		_mountains(10, 56.0, Color("6f7c8e"), Color("f2f6ff"))


func _atmosphere() -> void:
	match str(area.theme):
		"skyggeskog":
			_motes(Color(0.65, 0.5, 1.0, 0.6), 60)
			_fog_sheets(Color(0.55, 0.58, 0.75, 0.09), 14)
		"frostfjell":
			_snowfall(700, Color(1, 1, 1, 0.95), 0.1, 2.2)
		"ruiner":
			_motes(Color(0.75, 0.6, 1.0, 0.55), 50)
		_:
			_motes(Color(1.0, 0.95, 0.6, 0.6), 40)


## Low drifting fog: big soft transparent discs just above the ground.
func _fog_sheets(color: Color, count: int) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in count:
		var mi := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = _rng.randf_range(4.0, 8.0)
		mesh.bottom_radius = mesh.top_radius
		mesh.height = 0.01
		mesh.radial_segments = 20
		mesh.rings = 1
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(_rng.randf_range(-_half.x, _half.x), _rng.randf_range(0.35, 0.9), _rng.randf_range(-_half.y, _half.y))
		mi.scale = Vector3(1.0, 1.0, _rng.randf_range(0.5, 0.9))
		add_child(mi)
		var tw := mi.create_tween().set_loops()
		var drift := Vector3(_rng.randf_range(-2.0, 2.0), 0, _rng.randf_range(-2.0, 2.0))
		tw.tween_property(mi, "position", mi.position + drift, _rng.randf_range(8.0, 14.0)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(mi, "position", mi.position, _rng.randf_range(8.0, 14.0)).set_trans(Tween.TRANS_SINE)


# -----------------------------------------------------------------------------
# Nature for each theme
# -----------------------------------------------------------------------------

func _tree() -> Node3D:
	match str(area.theme):
		"skyggeskog":
			return _dark_tree()
		"frostfjell":
			return NP.create_snowy_pine(_rng)
		"ruiner":
			return _dead_tree() if _rng.randf() < 0.45 else PropFactory.create_pine_tree(_rng)
	return PropFactory.create_round_tree(_rng) if _rng.randf() < 0.6 else PropFactory.create_pine_tree(_rng)


## A twisted black tree with a heavy dark canopy (Skyggenes skog).
func _dark_tree() -> Node3D:
	var tree := Node3D.new()
	tree.name = "DarkTree"
	var s := _rng.randf_range(0.9, 1.4)
	var trunk := Color("2a2226")
	var h := 2.4 * s
	PropFactory.add_cylinder(tree, 0.16 * s, 0.32 * s, h, trunk, Vector3(0, h * 0.5, 0), 6, Vector3(0, 0, _rng.randf_range(-6, 6)))
	for k in 3:
		var a := _rng.randf() * TAU
		PropFactory.add_cylinder(tree, 0.03 * s, 0.09 * s, 1.1 * s, trunk, Vector3(cos(a) * 0.35 * s, h * 0.8, sin(a) * 0.35 * s), 5,
			Vector3(rad_to_deg(sin(a)) * 0.7, 0, -rad_to_deg(cos(a)) * 0.7))
	for k in 3:
		var a := cos(k * 2.1) * s
		PropFactory.add_cylinder(tree, 0.0, 0.14 * s, 0.9 * s, trunk, Vector3(a * 0.3, 0.15, sin(k * 2.1) * 0.3 * s), 5, Vector3(60 * sin(k * 2.1), 0, -60 * cos(k * 2.1)))
	var canopy := [Color("2a4a44"), Color("2e3c50"), Color("3a3454"), Color("26443e")]
	for k in _rng.randi_range(3, 4):
		var c: Color = canopy[_rng.randi() % canopy.size()]
		PropFactory.add_sphere(tree, _rng.randf_range(0.65, 0.95) * s, c,
			Vector3(_rng.randf_range(-0.6, 0.6) * s, h + _rng.randf_range(0.0, 0.9) * s, _rng.randf_range(-0.6, 0.6) * s), Vector3(1.2, 0.75, 1.1), 7)
	PropFactory.add_cylinder_collider(tree, 0.45 * s, 2.2, Vector3(0, 1.1, 0))
	return tree


func _dead_tree() -> Node3D:
	var tree := Node3D.new()
	tree.name = "DeadTree"
	var s := _rng.randf_range(0.9, 1.3)
	var bark := Color("6a5a4a")
	PropFactory.add_cylinder(tree, 0.12 * s, 0.26 * s, 2.6 * s, bark, Vector3(0, 1.3 * s, 0), 6)
	for k in 4:
		var a := k * TAU / 4.0 + _rng.randf_range(-0.4, 0.4)
		PropFactory.add_cylinder(tree, 0.02 * s, 0.08 * s, 1.2 * s, bark.darkened(0.1),
			Vector3(cos(a) * 0.35 * s, (1.8 + k * 0.2) * s, sin(a) * 0.35 * s), 5,
			Vector3(rad_to_deg(sin(a)) * 0.9, 0, -rad_to_deg(cos(a)) * 0.9))
	PropFactory.add_cylinder_collider(tree, 0.35 * s, 2.2, Vector3(0, 1.1, 0))
	return tree


## Glowing mushroom cluster (kept separate: it glows).
func _glow_mushrooms() -> Node3D:
	var m := Node3D.new()
	m.name = "GlowShrooms"
	var col: Color = [Color("6af0ff"), Color("b07aff"), Color("7aff9a")][_rng.randi() % 3]
	for k in _rng.randi_range(3, 6):
		var p := Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.4, 0.4))
		var hgt := _rng.randf_range(0.12, 0.35)
		PropFactory.add_cylinder(m, 0.025, 0.035, hgt, Color("d8d0e0"), p + Vector3(0, hgt * 0.5, 0), 5)
		PropFactory.add_sphere(m, _rng.randf_range(0.07, 0.14), col, p + Vector3(0, hgt, 0), Vector3(1, 0.5, 1), 7, 2.2)
	return m


func _scatter_nature(trees: int, rocks: int, props: int) -> void:
	var placed := 0
	var tries := 0
	var tree_margin := 2.6 if str(area.theme) == "skyggeskog" else 1.9
	while placed < trees and tries < trees * 12:
		tries += 1
		var spot: Variant = _clear_spot(1.5, tree_margin, 1)
		if spot == null:
			continue
		var p: Vector2 = spot
		_place(_tree(), p, _rng.randf() * 360.0, 1.5)
		placed += 1
	placed = 0
	tries = 0
	while placed < rocks and tries < rocks * 12:
		tries += 1
		var spot2: Variant = _clear_spot(1.2, 1.2, 1)
		if spot2 == null:
			continue
		var p2: Vector2 = spot2
		var rock := PropFactory.create_rock(_rng, _rng.randf_range(0.6, 1.4))
		if str(area.theme) == "frostfjell":
			PropFactory.add_sphere(rock, 0.45, NP.SNOW, Vector3(0, 0.45, 0), Vector3(1.2, 0.4, 1.1), 7)
		_place(rock, p2, 0.0, 1.0)
		placed += 1
	# Theme details without colliders (walkable): grass tufts, flowers,
	# mushrooms, snow drifts, rubble.
	for i in props * 3:
		var spot3: Variant = _clear_spot(1.0, 0.4, 2)
		if spot3 == null:
			continue
		var p3: Vector2 = spot3
		var node: Node3D
		match str(area.theme):
			"skyggeskog":
				node = _glow_mushrooms() if i % 2 == 0 else PropFactory.create_bush(_rng)
				if i % 2 == 1:
					for child in node.get_children():
						if child is MeshInstance3D:
							(child as MeshInstance3D).material_override = PropFactory.material(Color("23362f"))
			"frostfjell":
				node = NP.create_snow_pile(_rng, _rng.randf_range(0.6, 1.2))
			"ruiner":
				node = _rubble()
			_:
				node = PropFactory.create_bush(_rng)
		node.position = Vector3(p3.x, 0, p3.y)
		node.rotation_degrees.y = _rng.randf() * 360.0
		if node.name == "GlowShrooms":
			add_child(node)
		else:
			_nav_region.add_child(node)


func _rubble() -> Node3D:
	var r := Node3D.new()
	r.name = "Rubble"
	for k in _rng.randi_range(2, 4):
		var s := _rng.randf_range(0.2, 0.45)
		PropFactory.add_box(r, Vector3(s * 1.4, s, s), Color("a59e88").darkened(_rng.randf_range(0.0, 0.2)),
			Vector3(_rng.randf_range(-0.5, 0.5), s * 0.5, _rng.randf_range(-0.5, 0.5)), Vector3(0, _rng.randf() * 90.0, _rng.randf_range(-15, 15)))
	return r


# -----------------------------------------------------------------------------
# Landmarks
# -----------------------------------------------------------------------------

func _landmark(lm: Dictionary) -> void:
	var pos: Vector2 = lm.get("pos", Vector2.ZERO)
	var rot := float(lm.get("rot", 0.0))
	match str(lm["type"]):
		"camp": _lm_camp(pos, float(lm.get("radius", 7.0)), rot)
		"ruin_house": _lm_ruin_house(pos, rot)
		"tower": _lm_tower(pos)
		"pond": _place(PropFactory.create_pond(float(lm.get("radius", 3.0)), _water, _rng), pos, 0.0, float(lm.get("radius", 3.0)) + 1.0)
		"den": _lm_den(pos, rot)
		"shrine": _lm_shrine(pos)
		"arch": _lm_arch(pos, rot)
		"mine_mouth": _lm_mine_mouth(pos, rot)
		"cliff": _lm_cliff(lm["from"], lm["to"], float(lm.get("height", 5.0)), float(lm.get("thickness", 3.0)))
		"chasm": _lm_chasm(float(lm["z"]), float(lm.get("width", 4.0)), lm.get("bridges", []))
		"lake": _lm_lake(pos, float(lm.get("radius", 5.0)))
		"cave_mouth": _lm_cave_mouth(pos, rot)
		"columns": _lm_columns(lm["from"], lm["to"], float(lm.get("spacing", 4.0)), float(lm.get("offset", 2.6)))
		"temple": _lm_temple(pos, lm.get("size", Vector2(12, 9)), rot, bool(lm.get("stairs", false)))
		"statue": _lm_statue(pos, rot, bool(lm.get("broken", false)))
		"runes": _lm_runes(pos, float(lm.get("radius", 2.5)), Color(str(lm.get("color", "b07aff"))))
		"obelisk": _lm_obelisk(pos)
		"walls": _lm_walls(pos, lm.get("size", Vector2(8, 8)), lm.get("gaps", []), float(lm.get("height", 2.4)))
		"grove": _lm_grove(pos, float(lm.get("radius", 5.0)), rot)
		"fence": _place(PropFactory.create_fence(Vector3(0, 0, 0), Vector3(float(lm.get("length", 6.0)), 0, 0)), pos, rot, 0.0)
		"wisps": _lm_wisps(pos, int(lm.get("count", 4)))
		"campfire": _lm_campfire(pos)


func _lm_campfire(p: Vector2) -> void:
	var fire := Node3D.new()
	for k in 7:
		var a := k * TAU / 7.0
		PropFactory.add_sphere(fire, 0.16, PropFactory.STONE_DARK, Vector3(cos(a) * 0.5, 0.08, sin(a) * 0.5), Vector3(1, 0.7, 1), 6)
	for k in 3:
		PropFactory.add_cylinder(fire, 0.06, 0.06, 0.8, PropFactory.WOOD_DARK, Vector3(0, 0.15, 0), 5, Vector3(80, k * 60.0, 0))
	PropFactory.add_cylinder_collider(fire, 0.6, 1.0, Vector3(0, 0.5, 0))
	_place(fire, p, 0.0, 1.0)
	_fire(Vector3(p.x, 0.2, p.y), 1.3)


## Goblin camp: a palisade ring with an opening facing `gap_deg`, tents,
## a bonfire, a totem and loot piles.
func _lm_camp(c: Vector2, radius: float, gap_deg: float) -> void:
	var gap := deg_to_rad(gap_deg)
	var stakes := int(TAU * radius / 0.55)
	for i in stakes:
		var a := float(i) / stakes * TAU
		var diff := absf(wrapf(a - gap, -PI, PI))
		if diff < 0.32:
			continue
		var p := c + Vector2(sin(a), cos(a)) * radius
		var hgt := _rng.randf_range(1.7, 2.3)
		PropFactory.add_cylinder(_nav_region, 0.13, 0.16, hgt, Color("6b4a2e"), Vector3(p.x, hgt * 0.5, p.y), 6)
		PropFactory.add_cylinder(_nav_region, 0.0, 0.13, 0.35, Color("5a3d24"), Vector3(p.x, hgt + 0.17, p.y), 6)
	# Palisade colliders: short segments round the ring, leaving the gap open.
	var segs := 24
	for i in segs:
		var a2 := (float(i) + 0.5) / segs * TAU
		if absf(wrapf(a2 - gap, -PI, PI)) < 0.4:
			continue
		var p2 := c + Vector2(sin(a2), cos(a2)) * radius
		PropFactory.add_box_collider(_nav_region, Vector3(TAU * radius / segs + 0.3, 2.0, 0.5), Vector3(p2.x, 1.0, p2.y), rad_to_deg(a2))
	# Torches at the gate.
	for s: float in [-1.0, 1.0]:
		var ga := gap + s * 0.42
		var gp := c + Vector2(sin(ga), cos(ga)) * radius
		_place(NP.create_torch_post(), gp + Vector2(sin(gap), cos(gap)) * 0.8, 0.0, 0.0)
	# Tents round the inside.
	var tent_colors := [Color("8a6a4a"), Color("6a5a3a"), Color("7a4a3a")]
	for k in 4:
		var a3 := gap + PI + (k - 1.5) * 0.75
		var tp := c + Vector2(sin(a3), cos(a3)) * (radius - 2.0)
		if not _is_free(tp, 0.6):
			continue
		var tent := Node3D.new()
		PropFactory.add_prism(tent, Vector3(2.4, 1.8, 2.6), tent_colors[k % 3], Vector3(0, 0.9, 0))
		PropFactory.add_box(tent, Vector3(0.7, 1.0, 0.05), Color("2a1a10"), Vector3(0, 0.5, 1.31))
		PropFactory.add_box_collider(tent, Vector3(2.4, 1.8, 2.6), Vector3(0, 0.9, 0))
		_place(tent, tp, rad_to_deg(a3) + 180.0, 1.8)
	# Bonfire and totem.
	var fire_at := c + Vector2(sin(gap), cos(gap)) * 2.0
	if _is_free(fire_at, 0.4):
		_lm_campfire(fire_at)
	var totem := Node3D.new()
	PropFactory.add_cylinder(totem, 0.22, 0.26, 3.2, Color("5a3d24"), Vector3(0, 1.6, 0), 7)
	for k2 in 3:
		PropFactory.add_sphere(totem, 0.28, [Color("e8e0cc"), Color("8a2f2f"), Color("4a7a3a")][k2], Vector3(0, 1.2 + k2 * 0.8, 0.18), Vector3(1, 0.9, 0.6), 7)
	PropFactory.add_box(totem, Vector3(1.4, 0.12, 0.12), Color("5a3d24"), Vector3(0, 2.9, 0))
	PropFactory.add_cylinder_collider(totem, 0.35, 2.0, Vector3(0, 1.0, 0))
	_place(totem, c + Vector2(sin(gap + PI), cos(gap + PI)) * 1.0, rad_to_deg(gap), 0.8)
	_place(PropFactory.create_storage_pile(_rng), c + Vector2(sin(gap + 2.2), cos(gap + 2.2)) * (radius - 1.4), 0.0, 1.2)


## A house fallen to ruin: broken walls, a collapsed roof, rubble.
func _lm_ruin_house(c: Vector2, rot: float) -> void:
	var dark: bool = str(area.theme) == "skyggeskog"
	var wall_col := Color("6a6870") if dark else Color("b8ab8f")
	var ruin := Node3D.new()
	var w := 6.0
	var d := 5.0
	var heights := [2.4, 1.2, 2.0, 0.8]
	PropFactory.add_box(ruin, Vector3(w, 2.4, 0.4), wall_col, Vector3(0, 1.2, -d * 0.5))
	PropFactory.add_box(ruin, Vector3(0.4, heights[1], d), wall_col.darkened(0.05), Vector3(-w * 0.5, heights[1] * 0.5, 0))
	PropFactory.add_box(ruin, Vector3(0.4, heights[2], d * 0.6), wall_col, Vector3(w * 0.5, heights[2] * 0.5, -d * 0.2))
	PropFactory.add_box(ruin, Vector3(w * 0.35, heights[3], 0.4), wall_col.darkened(0.08), Vector3(-w * 0.32, heights[3] * 0.5, d * 0.5))
	PropFactory.add_box(ruin, Vector3(0.3, 0.3, d + 1.5), Color("4a3424"), Vector3(0.6, 1.0, 0.2), Vector3(25, 10, 0))
	PropFactory.add_box(ruin, Vector3(0.3, 0.3, d + 1.2), Color("4a3424"), Vector3(-1.2, 0.6, 0.4), Vector3(15, -20, 0))
	PropFactory.add_box(ruin, Vector3(2.2, 0.15, 1.8), Color("5a4a3a"), Vector3(1.0, 0.25, 0.8), Vector3(0, 30, 12))
	for k in 6:
		PropFactory.add_box(ruin, Vector3(0.4, 0.3, 0.3), wall_col.darkened(0.15), Vector3(_rng.randf_range(-2.5, 2.5), 0.15, _rng.randf_range(-2, 2.5)), Vector3(0, _rng.randf() * 90, 0))
	PropFactory.add_box_collider(ruin, Vector3(w, 2.4, 0.5), Vector3(0, 1.2, -d * 0.5))
	PropFactory.add_box_collider(ruin, Vector3(0.5, 2.0, d), Vector3(-w * 0.5, 1.0, 0))
	PropFactory.add_box_collider(ruin, Vector3(0.5, 2.0, d * 0.6), Vector3(w * 0.5, 1.0, -d * 0.2))
	PropFactory.add_box_collider(ruin, Vector3(w * 0.35, 1.0, 0.5), Vector3(-w * 0.32, 0.5, d * 0.5))
	if dark:
		for k2 in 3:
			var vine := Vector3(_rng.randf_range(-2.5, 2.5), 1.8, -d * 0.5 + 0.22)
			PropFactory.add_box(ruin, Vector3(0.12, 1.4, 0.05), Color("2a4a3a"), vine)
	_place(ruin, c, rot, 4.0)


func _lm_tower(c: Vector2) -> void:
	var t := Node3D.new()
	var col := Color("9a9484") if str(area.theme) != "skyggeskog" else Color("5a5864")
	PropFactory.add_cylinder(t, 1.6, 1.9, 0.5, col.darkened(0.1), Vector3(0, 0.25, 0), 10)
	PropFactory.add_cylinder(t, 1.4, 1.6, 4.5, col, Vector3(0, 2.7, 0), 10)
	for k in 5:
		var a := k * TAU / 5.0
		var hgt := _rng.randf_range(0.4, 1.4)
		PropFactory.add_box(t, Vector3(0.6, hgt, 0.5), col, Vector3(cos(a) * 1.3, 4.95 + hgt * 0.5, sin(a) * 1.3), Vector3(0, -rad_to_deg(a), 0))
	PropFactory.add_box(t, Vector3(0.7, 1.4, 0.1), Color("1a1410"), Vector3(0, 1.0, 1.55))
	PropFactory.add_box(t, Vector3(0.4, 0.6, 0.1), Color("ffc46a") if str(area.theme) == "utmark" else Color("1a1410"), Vector3(0, 3.4, 1.42))
	for k2 in 5:
		PropFactory.add_box(t, Vector3(0.6, 0.4, 0.5), col.darkened(0.2), Vector3(_rng.randf_range(-2.5, 2.5), 0.2, _rng.randf_range(1.8, 3.0)), Vector3(0, _rng.randf() * 90, 10))
	PropFactory.add_cylinder_collider(t, 1.8, 3.0, Vector3(0, 1.5, 0))
	_place(t, c, _rng.randf() * 360.0, 3.0)


## A pile of boulders with a dark hollow (the wolves' den).
func _lm_den(c: Vector2, rot: float) -> void:
	var den := Node3D.new()
	PropFactory.add_sphere(den, 1.0, Color("120e0c"), Vector3(0, 0.8, -0.4), Vector3(1.4, 1.0, 0.6), 10)
	for spot: Array in [[Vector3(-1.8, 0, -0.6), 2.2], [Vector3(1.8, 0, -0.6), 2.2], [Vector3(0, 1.4, -1.0), 2.4], [Vector3(-2.9, 0, 0.6), 1.5], [Vector3(2.9, 0, 0.6), 1.5], [Vector3(0, 0, -2.2), 3.0]]:
		var rock := PropFactory.create_rock(_rng, spot[1], false)
		rock.position = spot[0]
		den.add_child(rock)
	for k in 5:
		PropFactory.add_cylinder(den, 0.03, 0.03, 0.4, Color("e8e0cc"), Vector3(_rng.randf_range(-1.5, 1.5), 0.04, _rng.randf_range(0.4, 1.8)), 5, Vector3(90, _rng.randf() * 180, 0))
	PropFactory.add_box_collider(den, Vector3(6.4, 3.0, 2.6), Vector3(0, 1.5, -1.0))
	_place(den, c, rot, 3.6)


## Stone ring with glowing runes and drifting wisps.
func _lm_shrine(c: Vector2) -> void:
	for k in 6:
		var a := k * TAU / 6.0
		var p := c + Vector2(cos(a), sin(a)) * 3.0
		var stone := Node3D.new()
		var hgt := _rng.randf_range(1.4, 2.4)
		PropFactory.add_box(stone, Vector3(0.7, hgt, 0.5), Color("5a5a66"), Vector3(0, hgt * 0.5, 0), Vector3(0, 0, _rng.randf_range(-6, 6)))
		PropFactory.add_box(stone, Vector3(0.25, 0.25, 0.04), Color("8affd8"), Vector3(0, hgt * 0.6, 0.27), Vector3(0, 0, 45), 2.0)
		PropFactory.add_box_collider(stone, Vector3(0.7, hgt, 0.5), Vector3(0, hgt * 0.5, 0))
		_place(stone, p, -rad_to_deg(a) + 90.0, 0.8)
	_lm_runes(c, 1.8, Color("8affd8"))
	_lm_wisps(c, 4)


func _lm_wisps(c: Vector2, count: int) -> void:
	for k in count:
		var wisp := Node3D.new()
		wisp.name = "Wisp"
		var col: Color = [Color("8affd8"), Color("b07aff"), Color("ffe08a")][k % 3]
		var orb := PropFactory.add_sphere(wisp, 0.14, col, Vector3.ZERO, Vector3.ONE, 8, 3.0)
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var light := OmniLight3D.new()
		light.light_color = col
		light.light_energy = 0.9
		light.omni_range = 4.0
		wisp.add_child(light)
		var start := Vector3(c.x + _rng.randf_range(-2.5, 2.5), _rng.randf_range(1.0, 2.0), c.y + _rng.randf_range(-2.5, 2.5))
		wisp.position = start
		add_child(wisp)
		var tw := wisp.create_tween().set_loops()
		tw.tween_property(wisp, "position", start + Vector3(_rng.randf_range(-1.5, 1.5), 0.6, _rng.randf_range(-1.5, 1.5)), _rng.randf_range(2.5, 4.0)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(wisp, "position", start, _rng.randf_range(2.5, 4.0)).set_trans(Tween.TRANS_SINE)


func _lm_arch(c: Vector2, rot: float) -> void:
	var arch := Node3D.new()
	var col := Color("5a5864") if str(area.theme) == "skyggeskog" else Color("aaa28c")
	for sx: float in [-1.0, 1.0]:
		PropFactory.add_box(arch, Vector3(0.8, 3.4, 0.8), col, Vector3(sx * 1.8, 1.7, 0))
		PropFactory.add_box_collider(arch, Vector3(0.8, 3.4, 0.8), Vector3(sx * 1.8, 1.7, 0))
	PropFactory.add_box(arch, Vector3(4.6, 0.6, 0.9), col.darkened(0.08), Vector3(0, 3.6, 0), Vector3(0, 0, 4))
	PropFactory.add_box(arch, Vector3(0.24, 0.24, 0.05), Color("b07aff"), Vector3(0, 3.6, 0.47), Vector3(0, 0, 45), 2.0)
	_place(arch, c, rot, 0.0)


## The way into the old mine: a timber frame set into a rocky hill, rails
## running out of it and a lantern.
func _lm_mine_mouth(c: Vector2, rot: float) -> void:
	var m := Node3D.new()
	for spot: Array in [[Vector3(-3.2, 0, -1.2), 3.2], [Vector3(3.2, 0, -1.2), 3.2], [Vector3(0, 1.8, -2.2), 4.2], [Vector3(-5.0, 0, -0.2), 2.4], [Vector3(5.0, 0, -0.2), 2.4]]:
		var rock := PropFactory.create_rock(_rng, spot[1], false)
		rock.position = spot[0]
		m.add_child(rock)
	PropFactory.add_box(m, Vector3(2.8, 2.8, 0.6), Color("0c0a08"), Vector3(0, 1.4, -0.9))
	for sx: float in [-1.0, 1.0]:
		PropFactory.add_box(m, Vector3(0.3, 3.0, 0.3), Color("5a3d24"), Vector3(sx * 1.5, 1.5, -0.4))
	PropFactory.add_box(m, Vector3(3.6, 0.35, 0.4), Color("5a3d24"), Vector3(0, 3.0, -0.4))
	for sx2: float in [-0.45, 0.45]:
		PropFactory.add_box(m, Vector3(0.08, 0.06, 4.0), Color("6a6e74"), Vector3(sx2, 0.05, 1.2))
	for k in 6:
		PropFactory.add_box(m, Vector3(1.3, 0.06, 0.18), Color("4a3424"), Vector3(0, 0.03, -0.5 + k * 0.6))
	var lantern := PropFactory.add_sphere(m, 0.14, Color("ffc46a"), Vector3(1.5, 2.6, 0.0), Vector3(1, 1.3, 1), 8, 2.0)
	lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PropFactory.add_box_collider(m, Vector3(11.0, 4.0, 2.6), Vector3(0, 2.0, -2.2))
	_place(m, c, rot, 0.0)
	var light := _light(Vector3(c.x, 2.4, c.y), Color(1.0, 0.7, 0.4), 1.4, 7.0)
	_flicker(light, 1.4)


## A snowy rock outcrop (used for cliffs and the mountain border).
func _cliff_block(radius: float, height: float) -> Node3D:
	var b := Node3D.new()
	b.name = "Cliff"
	var rock := Color("6f7480").darkened(_rng.randf_range(0.0, 0.15))
	PropFactory.add_cylinder(b, radius * 0.55, radius, height, rock, Vector3(0, height * 0.5, 0), 6, Vector3(0, _rng.randf() * 60.0, 0))
	PropFactory.add_cylinder(b, radius * 0.35, radius * 0.6, height * 0.35, rock.lightened(0.08), Vector3(radius * 0.3, height * 0.85, 0), 5)
	PropFactory.add_cylinder(b, radius * 0.45, radius * 0.58, 0.35, NP.SNOW, Vector3(0, height + 0.05, 0), 6)
	PropFactory.add_cylinder(b, radius * 0.92, radius * 1.02, 0.2, NP.SNOW_SHADE, Vector3(0, 0.08, 0), 8)
	PropFactory.add_cylinder_collider(b, radius * 0.85, 3.0, Vector3(0, 1.5, 0))
	return b


## A wall of cliffs from `a` to `b` (blocks movement: forms passes).
func _lm_cliff(a: Vector2, b: Vector2, height: float, thickness: float) -> void:
	var length := a.distance_to(b)
	var n := maxi(2, int(length / (thickness * 0.9)))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n) + Vector2(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.4, 0.4))
		var block := _cliff_block(thickness * _rng.randf_range(0.5, 0.65), height * _rng.randf_range(0.75, 1.15))
		_place(block, p, 0.0, thickness * 0.75)
	_streets.append([a, b, thickness * 0.8])


## A deep crack across the place at z, with wooden bridges at the given x
## positions. Walls on both edges stop the hero except on the bridges.
func _lm_chasm(z: float, width: float, bridges: Array) -> void:
	var h := _half
	var dark := Color("0e131c")
	PropFactory.add_box(_nav_region, Vector3(h.x * 2 + 30, 0.04, width), dark, Vector3(0, 0.07, z))
	for sz: float in [-1.0, 1.0]:
		PropFactory.add_box(_nav_region, Vector3(h.x * 2 + 30, 0.05, 0.6), NP.SNOW_SHADE.darkened(0.25), Vector3(0, 0.08, z + sz * (width * 0.5 + 0.2)))
	PropFactory.add_box(_nav_region, Vector3(h.x * 2 + 30, 0.045, width * 0.5), Color("2a3a55"), Vector3(0, 0.08, z), Vector3.ZERO)
	# Blocking walls along the chasm, interrupted by the bridges.
	var x := -h.x - 2.0
	var sorted := bridges.duplicate()
	sorted.sort()
	var spans: Array = []
	for bx: float in sorted:
		spans.append([x, float(bx) - 1.6])
		x = float(bx) + 1.6
	spans.append([x, h.x + 2.0])
	for s: Array in spans:
		var len := float(s[1]) - float(s[0])
		if len <= 0.1:
			continue
		PropFactory.add_box_collider(_nav_region, Vector3(len, 2.0, width), Vector3((float(s[0]) + float(s[1])) * 0.5, 1.0, z))
	for bx2: float in sorted:
		var bridge := Node3D.new()
		var planks := int((width + 2.0) / 0.45)
		for k in planks:
			PropFactory.add_box(bridge, Vector3(2.8, 0.1, 0.38), Color("7a5636").darkened(0.06 * (k % 2)), Vector3(0, 0.12, -width * 0.5 - 1.0 + k * 0.45 + 0.2))
		for sx: float in [-1.0, 1.0]:
			PropFactory.add_box(bridge, Vector3(0.12, 0.12, width + 2.2), Color("5a3d24"), Vector3(sx * 1.45, 0.9, 0))
			for k2 in 4:
				PropFactory.add_box(bridge, Vector3(0.14, 1.0, 0.14), Color("5a3d24"), Vector3(sx * 1.45, 0.5, -width * 0.5 - 1.0 + k2 * (width + 2.0) / 3.0))
			PropFactory.add_box_collider(bridge, Vector3(0.25, 1.6, width + 2.2), Vector3(sx * 1.55, 0.8, 0))
		_place(bridge, Vector2(bx2, z), 0.0, 0.0)
		_reserved.append([Vector2(bx2, z - width * 0.5 - 1.5), 1.6])
		_reserved.append([Vector2(bx2, z + width * 0.5 + 1.5), 1.6])
	_streets.append([Vector2(-h.x - 2, z), Vector2(h.x + 2, z), width + 1.2])


func _lm_lake(c: Vector2, radius: float) -> void:
	PropFactory.add_cylinder(_nav_region, radius + 0.6, radius + 0.8, 0.04, NP.SNOW_SHADE, Vector3(c.x, 0.02, c.y), 24)
	var ice := NP.create_ice_patch(Vector2(radius * 2.0, radius * 2.0))
	ice.position = Vector3(c.x, 0.02, c.y)
	add_child(ice)
	for k in int(radius * 3):
		var a := float(k) / int(radius * 3) * TAU
		var rock := PropFactory.create_rock(_rng, _rng.randf_range(0.4, 0.8), false)
		PropFactory.add_sphere(rock, 0.3, NP.SNOW, Vector3(0, 0.3, 0), Vector3(1.2, 0.4, 1.1), 6)
		rock.position = Vector3(c.x + cos(a) * (radius + 0.6), 0, c.y + sin(a) * (radius + 0.6))
		_nav_region.add_child(rock)
	_reserved.append([c, radius + 0.8])


func _lm_cave_mouth(c: Vector2, rot: float) -> void:
	var snowy: bool = str(area.theme) == "frostfjell"
	var m := Node3D.new()
	PropFactory.add_sphere(m, 1.2, Color("0a0c12"), Vector3(0, 1.0, -0.4), Vector3(1.3, 1.2, 0.6), 10)
	for spot: Array in [[Vector3(-2.2, 0, -0.8), 2.6], [Vector3(2.2, 0, -0.8), 2.6], [Vector3(0, 1.9, -1.2), 3.0], [Vector3(-3.6, 0, 0.2), 1.8], [Vector3(3.6, 0, 0.2), 1.8]]:
		var rock := PropFactory.create_rock(_rng, spot[1], false)
		if snowy:
			PropFactory.add_sphere(rock, 0.5, NP.SNOW, Vector3(0, spot[1] * 0.45, 0), Vector3(1.3, 0.35, 1.1), 7)
		else:
			PropFactory.add_sphere(rock, 0.45, Color("2a4a3a"), Vector3(0, spot[1] * 0.45, 0), Vector3(1.3, 0.3, 1.1), 7)
		rock.position = spot[0]
		m.add_child(rock)
	for k in 5:
		if snowy:
			PropFactory.add_cylinder(m, 0.07, 0.0, _rng.randf_range(0.4, 0.9), NP.ICE, Vector3(-1.0 + k * 0.5, 2.2, 0.05), 4)
		else:
			PropFactory.add_box(m, Vector3(0.1, _rng.randf_range(0.6, 1.2), 0.04), Color("2a4a3a"), Vector3(-1.0 + k * 0.5, 1.9, 0.1))
	if not snowy:
		var glow := PropFactory.add_sphere(m, 0.12, Color("b48cff"), Vector3(1.6, 1.6, 0.2), Vector3(1, 1, 1), 8, 2.0)
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PropFactory.add_box_collider(m, Vector3(8.0, 3.5, 2.4), Vector3(0, 1.75, -1.4))
	_place(m, c, rot, 0.0)


func _column(fallen: bool) -> Node3D:
	var col := Node3D.new()
	col.name = "Column"
	var stone := Color("b5ad96").darkened(_rng.randf_range(0.0, 0.12))
	if fallen:
		PropFactory.add_cylinder(col, 0.42, 0.42, 3.6, stone, Vector3(0, 0.42, 0), 10, Vector3(0, 0, 90))
		PropFactory.add_box(col, Vector3(1.1, 0.9, 1.1), stone.darkened(0.08), Vector3(2.0, 0.45, 0.2), Vector3(0, 20, 8))
		PropFactory.add_box_collider(col, Vector3(4.0, 1.0, 1.0), Vector3(0.2, 0.5, 0))
		return col
	var hgt := _rng.randf_range(2.6, 4.6)
	PropFactory.add_box(col, Vector3(1.1, 0.4, 1.1), stone.darkened(0.1), Vector3(0, 0.2, 0))
	PropFactory.add_cylinder(col, 0.38, 0.42, hgt, stone, Vector3(0, 0.4 + hgt * 0.5, 0), 10)
	for k in 6:
		var a := k * TAU / 6.0
		PropFactory.add_box(col, Vector3(0.06, hgt * 0.95, 0.06), stone.darkened(0.12), Vector3(cos(a) * 0.4, 0.4 + hgt * 0.5, sin(a) * 0.4))
	if hgt > 3.6:
		PropFactory.add_box(col, Vector3(1.0, 0.35, 1.0), stone.lightened(0.05), Vector3(0, 0.55 + hgt, 0))
	PropFactory.add_cylinder_collider(col, 0.6, 3.0, Vector3(0, 1.5, 0))
	return col


func _lm_columns(a: Vector2, b: Vector2, spacing: float, offset: float) -> void:
	var length := a.distance_to(b)
	var dir := (b - a).normalized()
	var side := Vector2(-dir.y, dir.x)
	var n := int(length / spacing)
	for i in n + 1:
		var p := a + dir * (i * spacing)
		for s: float in [-1.0, 1.0]:
			if not _is_free(p + side * s * offset, 0.5):
				continue
			var fallen := _rng.randf() < 0.22
			var col := _column(fallen)
			_place(col, p + side * s * offset, rad_to_deg(atan2(dir.x, dir.y)) + (90.0 if fallen else 0.0), 0.9)


## A temple ruin: stepped platform, columns round it, a broken roof, an
## altar, and (with `stairs`) a dark stairway down in the middle.
func _lm_temple(c: Vector2, size: Vector2, rot: float, stairs: bool) -> void:
	var t := Node3D.new()
	var stone := Color("b0a891")
	var hw := size.x * 0.5
	var hd := size.y * 0.5
	# Low platform with steps at the front (+Z): walkable (no collider).
	PropFactory.add_box(t, Vector3(size.x + 1.2, 0.16, size.y + 1.2), stone.darkened(0.15), Vector3(0, 0.08, 0))
	PropFactory.add_box(t, Vector3(size.x, 0.2, size.y), stone.darkened(0.05), Vector3(0, 0.18, 0))
	# Columns along the long sides and the back.
	var cols_x := maxi(2, int(size.x / 2.6))
	for i in cols_x + 1:
		var x := -hw + i * size.x / cols_x
		var col := _column(_rng.randf() < 0.18)
		col.position = Vector3(x, 0.2, -hd)
		t.add_child(col)
	var cols_z := maxi(2, int(size.y / 2.8))
	for i in range(1, cols_z + 1):
		var z := -hd + i * size.y / cols_z
		for sx: float in [-1.0, 1.0]:
			if z > hd - 1.0 and absf(sx) > 0.0 and i == cols_z:
				pass
			var col2 := _column(_rng.randf() < 0.2)
			col2.position = Vector3(sx * hw, 0.2, z)
			t.add_child(col2)
	# Broken roof beams over the back half.
	PropFactory.add_box(t, Vector3(size.x + 0.6, 0.5, 1.2), stone.lightened(0.04), Vector3(0, 4.5, -hd), Vector3(0, 0, 2))
	PropFactory.add_prism(t, Vector3(size.x * 0.5, 1.6, 1.0), stone, Vector3(-hw * 0.4, 5.4, -hd), Vector3(0, 0, 0))
	# Altar with runes at the back.
	PropFactory.add_box(t, Vector3(2.4, 1.0, 1.2), stone.darkened(0.1), Vector3(0, 0.7, -hd + 1.6))
	PropFactory.add_box(t, Vector3(1.6, 0.06, 0.6), Color("b07aff"), Vector3(0, 1.23, -hd + 1.6), Vector3.ZERO, 2.2)
	PropFactory.add_box_collider(t, Vector3(2.4, 1.4, 1.2), Vector3(0, 0.7, -hd + 1.6))
	if stairs:
		PropFactory.add_box(t, Vector3(3.2, 0.06, 3.2), Color("07060a"), Vector3(0, 0.29, 0.6))
		for k in 4:
			PropFactory.add_box(t, Vector3(3.2, 0.08, 0.4), stone.darkened(0.3 + k * 0.1), Vector3(0, 0.27, -0.6 + k * 0.4 + 0.2))
		for sx2: float in [-1.0, 1.0]:
			PropFactory.add_box(t, Vector3(0.4, 0.7, 3.4), stone.darkened(0.08), Vector3(sx2 * 1.8, 0.45, 0.6))
	_place(t, c, rot, 0.0)


func _lm_statue(c: Vector2, rot: float, broken: bool) -> void:
	var s := Node3D.new()
	var stone := Color("a8a290")
	PropFactory.add_box(s, Vector3(1.8, 1.0, 1.8), stone.darkened(0.12), Vector3(0, 0.5, 0))
	PropFactory.add_box(s, Vector3(0.9, 1.6, 0.6), stone, Vector3(0, 1.8, 0))
	PropFactory.add_box(s, Vector3(1.3, 0.4, 0.7), stone, Vector3(0, 2.6, 0))
	if not broken:
		PropFactory.add_sphere(s, 0.34, stone, Vector3(0, 3.1, 0), Vector3.ONE, 8)
		PropFactory.add_box(s, Vector3(0.2, 2.6, 0.12), stone.darkened(0.05), Vector3(0.7, 2.8, 0.25))
		PropFactory.add_box(s, Vector3(0.6, 0.1, 0.14), stone.darkened(0.05), Vector3(0.7, 1.7, 0.25))
	else:
		PropFactory.add_sphere(s, 0.34, stone.darkened(0.1), Vector3(1.4, 0.3, 0.8), Vector3.ONE, 8)
	PropFactory.add_box(s, Vector3(0.3, 0.3, 0.05), Color("b07aff"), Vector3(0, 0.6, 0.91), Vector3(0, 0, 45), 1.8)
	PropFactory.add_box_collider(s, Vector3(1.8, 2.0, 1.8), Vector3(0, 1.0, 0))
	_place(s, c, rot, 1.4)


## A glowing rune circle on the ground (walkable).
func _lm_runes(c: Vector2, radius: float, color: Color) -> void:
	var r := Node3D.new()
	r.name = "Runes"
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - 0.12
	mesh.outer_radius = radius
	mesh.rings = 32
	mesh.ring_segments = 4
	var ring := PropFactory.add_mesh(r, mesh, color, Vector3(0, 0.07, 0), Vector3.ZERO, Vector3(1, 0.15, 1), 1.3)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 8:
		var a := k * TAU / 8.0
		var g := PropFactory.add_box(r, Vector3(0.3, 0.02, 0.12), color, Vector3(cos(a) * (radius - 0.5), 0.07, sin(a) * (radius - 0.5)), Vector3(0, -rad_to_deg(a) + 90.0, 0), 1.3)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.position = Vector3(c.x, 0, c.y)
	add_child(r)
	var light := _light(Vector3(c.x, 0.8, c.y), color, 0.9, radius * 2.5)
	var tw := light.create_tween().set_loops()
	tw.tween_property(light, "light_energy", 1.4, 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(light, "light_energy", 0.6, 1.8).set_trans(Tween.TRANS_SINE)


func _lm_obelisk(c: Vector2) -> void:
	var o := Node3D.new()
	PropFactory.add_box(o, Vector3(1.4, 0.4, 1.4), Color("6a6470"), Vector3(0, 0.2, 0))
	PropFactory.add_cylinder(o, 0.25, 0.55, 4.4, Color("4a4654"), Vector3(0, 2.6, 0), 4)
	PropFactory.add_cylinder(o, 0.0, 0.25, 0.6, Color("4a4654"), Vector3(0, 5.1, 0), 4)
	for k in 4:
		PropFactory.add_box(o, Vector3(0.18, 0.18, 0.04), Color("b07aff"), Vector3(0, 1.4 + k * 0.8, 0.42 - k * 0.04), Vector3(0, 0, 45), 2.2)
	PropFactory.add_cylinder_collider(o, 0.7, 3.0, Vector3(0, 1.5, 0))
	_place(o, c, 45.0, 1.0)


## A walled courtyard (centre, size) with openings: gaps = list of sides
## ("n", "s", "w", "e") that get a 3 m opening.
func _lm_walls(c: Vector2, size: Vector2, gaps: Array, height: float) -> void:
	var stone := Color("a59e88") if str(area.theme) == "ruiner" else Color("6a6870")
	var hw := size.x * 0.5
	var hd := size.y * 0.5
	var sides := {"n": [Vector2(-hw, -hd), Vector2(hw, -hd)], "s": [Vector2(-hw, hd), Vector2(hw, hd)],
		"w": [Vector2(-hw, -hd), Vector2(-hw, hd)], "e": [Vector2(hw, -hd), Vector2(hw, hd)]}
	for key: String in sides:
		var a: Vector2 = sides[key][0]
		var b: Vector2 = sides[key][1]
		# Near sides (s and e) stay low so the camera sees inside.
		var hgt := height if key in ["n", "w"] else 1.0
		var segments: Array = [[a, b]]
		if key in gaps:
			var mid := (a + b) * 0.5
			var dir := (b - a).normalized()
			segments = [[a, mid - dir * 1.5], [mid + dir * 1.5, b]]
		for seg: Array in segments:
			var s0: Vector2 = seg[0]
			var s1: Vector2 = seg[1]
			var length := s0.distance_to(s1)
			if length < 0.2:
				continue
			var m := (s0 + s1) * 0.5 + c
			var horizontal := absf(s1.y - s0.y) < 0.01
			var box := Vector3(length + 0.6, hgt, 0.6) if horizontal else Vector3(0.6, hgt, length + 0.6)
			PropFactory.add_box(_nav_region, box, stone, Vector3(m.x, hgt * 0.5, m.y))
			PropFactory.add_box(_nav_region, box * Vector3(1.02, 0.12, 1.1), stone.darkened(0.1), Vector3(m.x, hgt, m.y))
			PropFactory.add_box_collider(_nav_region, Vector3(box.x, 2.0, box.z), Vector3(m.x, 1.0, m.y))
	_reserved.append([c, maxf(hw, hd) * 0.4])


## A ring of dense trees round a hidden clearing; the only way in is a
## narrow gap facing `gap_deg`.
func _lm_grove(c: Vector2, radius: float, gap_deg: float) -> void:
	var gap := deg_to_rad(gap_deg)
	var n := int(TAU * radius / 1.5)
	for i in n:
		var a := float(i) / n * TAU
		if absf(wrapf(a - gap, -PI, PI)) < 0.26:
			continue
		for ring in 2:
			var p := c + Vector2(sin(a), cos(a)) * (radius + ring * 1.4) + Vector2(_rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.2, 0.2))
			var tree := _tree()
			tree.scale = Vector3.ONE * _rng.randf_range(0.95, 1.25)
			_place(tree, p, _rng.randf() * 360.0, 0.0)
		var a2 := (float(i) + 0.5) / n * TAU
		if absf(wrapf(a2 - gap, -PI, PI)) < 0.3:
			continue
		var p2 := c + Vector2(sin(a2), cos(a2)) * radius
		PropFactory.add_box_collider(_nav_region, Vector3(1.8, 2.0, 1.0), Vector3(p2.x, 1.0, p2.y), rad_to_deg(a2))
	_reserved.append([c, radius + 2.4])
	var ga := c + Vector2(sin(gap), cos(gap)) * (radius + 2.6)
	_reserved.append([ga, 1.6])
