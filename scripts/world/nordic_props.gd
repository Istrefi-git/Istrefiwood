extends RefCounted
## Props for the northern lands (Frostheim and the wilds around it): snowy
## stone longhouses, torches, braziers, city walls and gates, a warrior
## statue, snowy pines, ice, and shop furniture (weapon racks, armour stands,
## potion shelves, forge, bar, throne). Built like prop_factory.gd: origin on
## the ground, colliders on the world layer, plain parts merged later.

const PF := preload("res://scripts/world/prop_factory.gd")

const SNOW := Color("eef3fa")
const SNOW_SHADE := Color("cfdbea")
const ICE := Color("a9d4f0")
const STONE_COLD := Color("8d939c")
const STONE_COLD_DARK := Color("5f6670")
const TIMBER := Color("4a3324")
const TIMBER_DARK := Color("2f2118")
const FLAME := Color("ffb347")
const IRON := Color("3b3f46")
const STEEL := Color("c4ccd6")
const GOLD := Color("d9a943")


# -----------------------------------------------------------------------------
# Buildings
# -----------------------------------------------------------------------------

## Nordic stone longhouse with a steep, snow-covered roof, carved gable
## heads and a heavy timber door. The door faces local +Z.
## `options`: wall (Color), roof (Color), trim (Color), sign_text (String),
## banner (Color), chimney (bool), lit (bool: glowing windows).
static func create_longhouse(width: float, depth: float, wall_height: float, options: Dictionary = {}) -> Node3D:
	var house := Node3D.new()
	house.name = "Longhouse"
	var wall: Color = options.get("wall", STONE_COLD)
	var roof: Color = options.get("roof", Color("5a3e2c"))
	var trim: Color = options.get("trim", TIMBER)
	var half_w := width * 0.5
	var half_d := depth * 0.5
	var base_h := 0.5
	var top := base_h + wall_height

	# Rough stone base and walls with darker block courses.
	PF.add_box(house, Vector3(width + 0.4, base_h, depth + 0.4), STONE_COLD_DARK, Vector3(0, base_h * 0.5, 0))
	PF.add_box(house, Vector3(width, wall_height, depth), wall, Vector3(0, base_h + wall_height * 0.5, 0))
	var courses := int(wall_height / 0.55)
	for c in courses:
		var y := base_h + 0.3 + c * 0.55
		var shade := wall.darkened(0.08 + 0.04 * (c % 2))
		PF.add_box(house, Vector3(width + 0.03, 0.05, depth + 0.03), shade, Vector3(0, y, 0))
	# Timber corner posts.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			PF.add_box(house, Vector3(0.24, wall_height + 0.2, 0.24), trim, Vector3(sx * half_w, base_h + wall_height * 0.5, sz * half_d))
	PF.add_box(house, Vector3(width + 0.3, 0.22, 0.22), trim, Vector3(0, top, half_d))
	PF.add_box(house, Vector3(width + 0.3, 0.22, 0.22), trim, Vector3(0, top, -half_d))

	# Steep roof: ridge along Z, slabs with a thick snow layer on top.
	var roof_h := width * 0.62
	PF.add_prism(house, Vector3(width, roof_h, depth), trim.darkened(0.1), Vector3(0, top + roof_h * 0.5, 0))
	var angle := atan2(roof_h, half_w)
	var slope_len := sqrt(half_w * half_w + roof_h * roof_h) + 0.7
	var ridge := Vector3(0, top + roof_h, 0)
	var roof_depth := depth + 1.0
	for side: float in [-1.0, 1.0]:
		var dir := Vector3(side * cos(angle), -sin(angle), 0.0)
		var normal := Vector3(side * sin(angle), cos(angle), 0.0)
		var rot := Vector3(0, 0, rad_to_deg(-side * angle))
		PF.add_box(house, Vector3(slope_len, 0.22, roof_depth), roof, ridge + dir * (slope_len * 0.5) + normal * 0.11, rot)
		# Snow: a thick white layer, shorter than the slab so the eaves show.
		PF.add_box(house, Vector3(slope_len * 0.88, 0.2, roof_depth + 0.08), SNOW,
			ridge + dir * (slope_len * 0.44) + normal * 0.31, rot)
		# Icicles along the eave.
		var eave := ridge + dir * slope_len + normal * 0.05
		for k in int(roof_depth / 0.7):
			var z := -roof_depth * 0.5 + 0.35 + k * 0.7
			PF.add_cylinder(house, 0.05, 0.0, 0.3 + (k % 3) * 0.12, ICE, Vector3(eave.x, eave.y - 0.2, z), 4)
	PF.add_box(house, Vector3(0.5, 0.3, roof_depth + 0.12), SNOW, ridge + Vector3(0, 0.32, 0))
	# Carved crossed gable heads (front and back).
	for sz: float in [-1.0, 1.0]:
		var gz := sz * (roof_depth * 0.5 + 0.02)
		for sx: float in [-1.0, 1.0]:
			PF.add_box(house, Vector3(0.16, 1.1, 0.16), trim, ridge + Vector3(sx * 0.3, 0.35, gz), Vector3(0, 0, -sx * 35.0))
			PF.add_sphere(house, 0.13, trim.lightened(0.1), ridge + Vector3(sx * 0.62, 0.78, gz), Vector3(1.4, 0.8, 0.8), 6)
		PF.add_box(house, Vector3(0.14, roof_h * 0.7, 0.1), trim, Vector3(0, top + roof_h * 0.36, sz * (half_d + 0.03)))

	if options.get("chimney", true):
		var chim_h := roof_h * 0.8
		var chim := Vector3(-half_w * 0.4, top + chim_h * 0.5 + 0.2, -half_d * 0.3)
		PF.add_box(house, Vector3(0.7, chim_h, 0.7), STONE_COLD_DARK, chim)
		PF.add_box(house, Vector3(0.82, 0.18, 0.82), SNOW, chim + Vector3(0, chim_h * 0.5 + 0.06, 0))
		house.add_child(PF.create_chimney_smoke(chim + Vector3(0, chim_h * 0.5 + 0.25, 0)))

	# Door: heavy planks, iron bands, stone step and two flanking torches.
	var front := half_d + 0.06
	PF.add_box(house, Vector3(1.5, 2.3, 0.14), trim, Vector3(0, base_h + 1.1, front))
	PF.add_box(house, Vector3(1.2, 2.05, 0.16), Color("6b4a30"), Vector3(0, base_h + 1.0, front + 0.02))
	for y: float in [0.5, 1.5]:
		PF.add_box(house, Vector3(1.22, 0.08, 0.18), IRON, Vector3(0, base_h + y, front + 0.03))
	PF.add_sphere(house, 0.07, GOLD, Vector3(0.38, base_h + 1.0, front + 0.14), Vector3.ONE, 6)
	PF.add_box(house, Vector3(2.0, 0.24, 0.9), STONE_COLD_DARK, Vector3(0, 0.12, half_d + 0.6))
	for sx: float in [-1.0, 1.0]:
		PF.add_box(house, Vector3(0.08, 0.5, 0.08), IRON, Vector3(sx * 1.05, base_h + 1.9, front + 0.14))
		var flame := PF.add_sphere(house, 0.12, FLAME, Vector3(sx * 1.05, base_h + 2.25, front + 0.16), Vector3(1, 1.6, 1), 6, 2.4)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Small warm windows with shutters.
	var lit: bool = options.get("lit", true)
	var win_color := Color("ffcf7a") if lit else Color("3b4a5a")
	for wx: float in [-1.0, 1.0]:
		if half_w < 2.6:
			break
		var p := Vector3(wx * (half_w - 1.2), base_h + 1.5, front)
		PF.add_box(house, Vector3(0.8, 0.7, 0.06), win_color, p, Vector3.ZERO, 1.2 if lit else 0.0)
		PF.add_box(house, Vector3(0.95, 0.1, 0.16), trim, p + Vector3(0, -0.4, 0.04))
		PF.add_box(house, Vector3(0.95, 0.12, 0.2), SNOW, p + Vector3(0, -0.34, 0.06))
	for sx: float in [-1.0, 1.0]:
		var p2 := Vector3(sx * (half_w + 0.05), base_h + 1.5, 0)
		PF.add_box(house, Vector3(0.06, 0.7, 0.8), win_color, p2, Vector3.ZERO, 1.2 if lit else 0.0)

	# Shield and banner decorations.
	var banner: Color = options.get("banner", Color(0, 0, 0, 0))
	if banner.a > 0.0:
		for sx: float in [-1.0, 1.0]:
			PF.add_box(house, Vector3(0.6, 1.4, 0.05), banner, Vector3(sx * (half_w - 0.55), base_h + 1.6, front + 0.04))
			PF.add_prism(house, Vector3(0.6, 0.3, 0.05), banner, Vector3(sx * (half_w - 0.55), base_h + 0.75, front + 0.04), Vector3(0, 0, 180))
			PF.add_box(house, Vector3(0.22, 0.22, 0.06), GOLD, Vector3(sx * (half_w - 0.55), base_h + 1.8, front + 0.07), Vector3(0, 0, 45))

	var sign_text: String = options.get("sign_text", "")
	if sign_text != "":
		var arm_y := base_h + 2.7
		PF.add_box(house, Vector3(0.1, 0.1, 1.2), IRON, Vector3(half_w - 0.7, arm_y, front + 0.55))
		var board := Vector3(half_w - 0.7, arm_y - 0.48, front + 0.95)
		PF.add_box(house, Vector3(1.9, 0.62, 0.1), Color("8a6440"), board)
		PF.add_box(house, Vector3(1.95, 0.1, 0.14), SNOW, board + Vector3(0, 0.34, 0))
		var label := Label3D.new()
		label.text = sign_text
		label.font_size = 40
		label.pixel_size = 0.006
		label.outline_size = 8
		label.modulate = Color("2a1a0e")
		label.outline_modulate = Color("f0dcb0")
		label.position = board + Vector3(0, 0, 0.06)
		label.width = 300
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		house.add_child(label)

	var total_h := top + roof_h
	PF.add_box_collider(house, Vector3(width + 0.6, total_h, depth + 0.6), Vector3(0, total_h * 0.5, 0))
	return house


## Stone wall segment along local X (centred). Snow on top.
static func create_wall(length: float, height: float, thickness: float = 0.9) -> Node3D:
	var wall := Node3D.new()
	wall.name = "Wall"
	PF.add_box(wall, Vector3(length, height, thickness), STONE_COLD, Vector3(0, height * 0.5, 0))
	PF.add_box(wall, Vector3(length + 0.1, 0.25, thickness + 0.15), STONE_COLD_DARK, Vector3(0, 0.12, 0))
	PF.add_box(wall, Vector3(length + 0.05, 0.18, thickness + 0.2), SNOW, Vector3(0, height + 0.09, 0))
	# Crenellations on tall walls.
	if height > 2.0:
		var n := int(length / 1.4)
		for i in n:
			var x := -length * 0.5 + 0.7 + i * 1.4
			PF.add_box(wall, Vector3(0.7, 0.55, thickness), STONE_COLD, Vector3(x, height + 0.27, 0))
			PF.add_box(wall, Vector3(0.74, 0.12, thickness + 0.06), SNOW, Vector3(x, height + 0.6, 0))
	for i in int(length / 2.2):
		var x2 := -length * 0.5 + 1.1 + i * 2.2
		PF.add_box(wall, Vector3(0.05, height * 0.9, thickness + 0.02), STONE_COLD_DARK, Vector3(x2, height * 0.5, 0))
	PF.add_box_collider(wall, Vector3(length, maxf(height, 2.0), thickness), Vector3(0, maxf(height, 2.0) * 0.5, 0))
	return wall


## City gate: two square towers and a timber arch with the city's name.
## The opening (along local X) is `opening` metres wide.
static func create_city_gate(title: String, opening: float = 4.6, low: bool = false) -> Node3D:
	if low:
		return _create_low_gate(title, opening)
	var gate := Node3D.new()
	gate.name = "CityGate"
	var tx := opening * 0.5 + 1.0
	for sx: float in [-1.0, 1.0]:
		PF.add_box(gate, Vector3(2.0, 5.2, 2.0), STONE_COLD, Vector3(sx * tx, 2.6, 0))
		PF.add_box(gate, Vector3(2.3, 0.4, 2.3), STONE_COLD_DARK, Vector3(sx * tx, 0.2, 0))
		PF.add_prism(gate, Vector3(2.5, 1.6, 2.5), Color("4d3626"), Vector3(sx * tx, 6.0, 0))
		PF.add_prism(gate, Vector3(2.1, 0.7, 2.6), SNOW, Vector3(sx * tx, 6.35, 0))
		PF.add_box(gate, Vector3(0.3, 0.8, 0.06), Color("ffcf7a"), Vector3(sx * tx, 3.8, 1.03), Vector3.ZERO, 1.1)
		var flame := PF.add_sphere(gate, 0.18, FLAME, Vector3(sx * (opening * 0.5 - 0.1), 3.0, 0.9), Vector3(1, 1.6, 1), 6, 2.6)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		PF.add_box(gate, Vector3(0.1, 0.6, 0.1), IRON, Vector3(sx * (opening * 0.5 - 0.1), 2.6, 0.9))
		PF.add_box(gate, Vector3(0.9, 2.2, 0.06), Color("2f5a8a"), Vector3(sx * tx, 2.2, 1.04))
		PF.add_box(gate, Vector3(0.3, 0.3, 0.07), GOLD, Vector3(sx * tx, 2.6, 1.07), Vector3(0, 0, 45))
		PF.add_box_collider(gate, Vector3(2.0, 5.0, 2.0), Vector3(sx * tx, 2.5, 0))
	PF.add_box(gate, Vector3(opening + 1.2, 0.8, 1.2), TIMBER, Vector3(0, 4.6, 0))
	PF.add_box(gate, Vector3(opening + 1.3, 0.22, 1.35), SNOW, Vector3(0, 5.1, 0))
	var label := Label3D.new()
	label.text = title
	label.font_size = 72
	label.pixel_size = 0.01
	label.outline_size = 12
	label.modulate = Color("f2e2b8")
	label.outline_modulate = Color("1e140c")
	label.position = Vector3(0, 5.6, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.no_depth_test = true
	label.render_priority = 3
	gate.add_child(label)
	return gate


## Gate on the near side of a town (towards the camera): low stone posts
## with torches, so the way out is never hidden behind tall towers.
static func _create_low_gate(title: String, opening: float) -> Node3D:
	var gate := Node3D.new()
	gate.name = "LowGate"
	var tx := opening * 0.5 + 0.6
	for sx: float in [-1.0, 1.0]:
		PF.add_box(gate, Vector3(1.2, 1.6, 1.2), STONE_COLD, Vector3(sx * tx, 0.8, 0))
		PF.add_box(gate, Vector3(1.35, 0.2, 1.35), SNOW, Vector3(sx * tx, 1.7, 0))
		PF.add_cylinder(gate, 0.07, 0.07, 0.6, IRON, Vector3(sx * tx, 2.1, 0), 6)
		var flame := PF.add_sphere(gate, 0.18, FLAME, Vector3(sx * tx, 2.5, 0), Vector3(1, 1.6, 1), 6, 2.6)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		PF.add_box_collider(gate, Vector3(1.2, 2.0, 1.2), Vector3(sx * tx, 1.0, 0))
	if title == "":
		return gate
	var label := Label3D.new()
	label.text = title
	label.font_size = 64
	label.pixel_size = 0.01
	label.outline_size = 12
	label.modulate = Color("f2e2b8")
	label.outline_modulate = Color("1e140c")
	label.position = Vector3(0, 3.4, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	gate.add_child(label)
	return gate


## Large warrior statue on a plinth for the plaza (does not merge its runes).
static func create_statue() -> Node3D:
	var s := Node3D.new()
	s.name = "Statue"
	PF.add_cylinder(s, 2.2, 2.4, 0.4, STONE_COLD_DARK, Vector3(0, 0.2, 0), 16)
	PF.add_cylinder(s, 1.5, 1.7, 1.2, STONE_COLD, Vector3(0, 1.0, 0), 8)
	PF.add_cylinder(s, 1.75, 1.75, 0.15, SNOW, Vector3(0, 1.65, 0), 16)
	var stone := Color("a6acb5")
	# Legs, body, cloak, head with horned helm, raised axe and round shield.
	for sx: float in [-1.0, 1.0]:
		PF.add_box(s, Vector3(0.45, 1.6, 0.5), stone, Vector3(sx * 0.3, 2.5, 0))
	PF.add_box(s, Vector3(1.2, 1.6, 0.75), stone, Vector3(0, 3.95, 0))
	PF.add_box(s, Vector3(1.35, 1.9, 0.2), stone.darkened(0.08), Vector3(0, 3.6, -0.45))
	PF.add_box(s, Vector3(1.55, 0.45, 0.85), stone.lightened(0.05), Vector3(0, 4.7, 0))
	PF.add_sphere(s, 0.42, stone, Vector3(0, 5.25, 0), Vector3(1, 1.05, 1), 10)
	PF.add_sphere(s, 0.46, stone.darkened(0.06), Vector3(0, 5.38, 0), Vector3(1, 0.7, 1), 10)
	for sx: float in [-1.0, 1.0]:
		PF.add_cylinder(s, 0.0, 0.11, 0.7, Color("e9e2d2"), Vector3(sx * 0.55, 5.65, 0), 6, Vector3(0, 0, -sx * 50.0))
	PF.add_box(s, Vector3(0.32, 1.3, 0.32), stone, Vector3(0.82, 5.0, 0.1), Vector3(0, 0, -20))
	PF.add_cylinder(s, 0.07, 0.07, 2.4, stone.darkened(0.12), Vector3(1.1, 6.0, 0.1), 6, Vector3(0, 0, -10))
	PF.add_box(s, Vector3(0.12, 0.9, 0.7), stone.lightened(0.08), Vector3(1.3, 7.0, 0.1), Vector3(0, 0, -10))
	PF.add_cylinder(s, 0.75, 0.75, 0.16, stone.darkened(0.04), Vector3(-0.85, 3.9, 0.35), 14, Vector3(90, 0, 15))
	PF.add_sphere(s, 0.16, stone.lightened(0.1), Vector3(-0.85, 3.9, 0.45), Vector3(1, 1, 0.5), 8)
	PF.add_box(s, Vector3(1.2, 0.1, 0.5), SNOW, Vector3(0, 4.95, 0))
	PF.add_cylinder_collider(s, 1.9, 3.0, Vector3(0, 1.5, 0))
	return s


# -----------------------------------------------------------------------------
# Street props
# -----------------------------------------------------------------------------

## Torch on an iron post (emissive flame; lights are added by the builder).
static func create_torch_post() -> Node3D:
	var t := Node3D.new()
	t.name = "Torch"
	PF.add_box(t, Vector3(0.4, 0.25, 0.4), STONE_COLD_DARK, Vector3(0, 0.12, 0))
	PF.add_cylinder(t, 0.06, 0.08, 2.2, TIMBER, Vector3(0, 1.3, 0), 6)
	PF.add_cylinder(t, 0.18, 0.1, 0.3, IRON, Vector3(0, 2.45, 0), 8)
	var flame := PF.add_sphere(t, 0.16, FLAME, Vector3(0, 2.7, 0), Vector3(1, 1.7, 1), 6, 2.6)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var core := PF.add_sphere(t, 0.08, Color("fff0b0"), Vector3(0, 2.66, 0), Vector3(1, 1.4, 1), 6, 3.5)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PF.add_cylinder_collider(t, 0.25, 2.0, Vector3(0, 1.0, 0))
	return t


## Iron fire basket on three legs with glowing coals.
static func create_brazier() -> Node3D:
	var b := Node3D.new()
	b.name = "Brazier"
	for i in 3:
		var a := i * TAU / 3.0
		PF.add_box(b, Vector3(0.08, 1.0, 0.08), IRON, Vector3(cos(a) * 0.35, 0.5, sin(a) * 0.35), Vector3(sin(a) * 12.0, 0, -cos(a) * 12.0))
	PF.add_cylinder(b, 0.55, 0.35, 0.4, IRON, Vector3(0, 1.05, 0), 10)
	var coals := PF.add_cylinder(b, 0.5, 0.5, 0.06, Color("ff6a2a"), Vector3(0, 1.24, 0), 10, Vector3.ZERO, 2.5)
	coals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flame := PF.add_sphere(b, 0.32, FLAME, Vector3(0, 1.55, 0), Vector3(1, 1.5, 1), 8, 2.4)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PF.add_cylinder_collider(b, 0.6, 1.4, Vector3(0, 0.7, 0))
	return b


static func create_snow_pile(rng: RandomNumberGenerator, size: float = 1.0) -> Node3D:
	var pile := Node3D.new()
	pile.name = "SnowPile"
	for i in rng.randi_range(2, 4):
		var r := rng.randf_range(0.4, 0.75) * size
		var p := Vector3(rng.randf_range(-0.5, 0.5) * size, r * 0.15, rng.randf_range(-0.5, 0.5) * size)
		PF.add_sphere(pile, r, SNOW if i % 2 == 0 else SNOW_SHADE, p, Vector3(1.3, 0.55, 1.2), 8)
	return pile


## Pine heavy with snow.
static func create_snowy_pine(rng: RandomNumberGenerator, dark: bool = false) -> Node3D:
	var tree := Node3D.new()
	tree.name = "SnowPine"
	var s := rng.randf_range(0.95, 1.5)
	var trunk_h := 1.0 * s
	PF.add_cylinder(tree, 0.13 * s, 0.24 * s, trunk_h + 1.6 * s, Color("4a3020"), Vector3(0, (trunk_h + 1.6 * s) * 0.5, 0), 6)
	var green := Color("24503a") if not dark else Color("1b2e2a")
	# Phase 9: drooping tiers, each with a thick cap of snow and a snowy rim.
	for i in 5:
		var r := (1.4 - i * 0.25) * s
		var h := (1.05 - i * 0.05) * s
		var y := trunk_h * 0.7 + i * 0.66 * s + h * 0.5
		PF.add_cylinder(tree, r * 0.9, r * 0.96, 0.12 * s, green.darkened(0.25), Vector3(0, y - h * 0.5 + 0.05, 0), 8)
		PF.add_cylinder(tree, 0.0, r, h, green.lightened(i * 0.03), Vector3(0, y, 0), 8, Vector3(0, i * 20.0, 0))
		PF.add_cylinder(tree, 0.0, r * 0.82, h * 0.42, SNOW, Vector3(0, y + h * 0.24, 0), 8, Vector3(0, i * 20.0 + 10.0, 0))
		PF.add_cylinder(tree, r * 0.86, r * 0.92, 0.06 * s, SNOW_SHADE, Vector3(0, y - h * 0.5 + 0.12, 0), 8)
	PF.add_cylinder(tree, 0.0, 0.2 * s, 0.5 * s, SNOW, Vector3(0, trunk_h * 0.7 + 5 * 0.66 * s + 0.2 * s, 0), 6)
	PF.add_cylinder(tree, 1.1 * s, 1.3 * s, 0.08, SNOW_SHADE, Vector3(0, 0.03, 0), 10)
	PF.add_cylinder_collider(tree, 0.4 * s, 2.2, Vector3(0, 1.1, 0))
	return PF.mark_sway(tree, trunk_h + 4.0 * s)


## Flat patch of glossy ice (kept separate: not merged, it shines).
static func create_ice_patch(size: Vector2) -> Node3D:
	var patch := Node3D.new()
	patch.name = "Ice"
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.5
	mesh.bottom_radius = 0.5
	mesh.height = 0.02
	mesh.radial_segments = 14
	mesh.rings = 1
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.86, 0.97, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.metallic_specular = 0.9
	mi.material_override = mat
	mi.scale = Vector3(size.x, 1, size.y)
	mi.position = Vector3(0, 0.05, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.add_child(mi)
	return patch


static func create_wood_pile(snow := true) -> Node3D:
	var pile := Node3D.new()
	pile.name = "WoodPile"
	for row in 3:
		for k in 4 - row:
			var x := -0.6 + k * 0.4 + row * 0.2
			PF.add_cylinder(pile, 0.17, 0.17, 1.4, Color("7a5230").darkened(0.05 * ((k + row) % 2)),
				Vector3(x, 0.18 + row * 0.3, 0), 7, Vector3(90, 0, 0))
	if snow:
		PF.add_box(pile, Vector3(1.6, 0.12, 1.5), SNOW, Vector3(0.0, 1.05, 0))
	PF.add_box_collider(pile, Vector3(1.7, 1.1, 1.5), Vector3(0, 0.55, 0))
	return pile


static func create_cart() -> Node3D:
	var cart := Node3D.new()
	cart.name = "Cart"
	PF.add_box(cart, Vector3(1.8, 0.12, 1.1), Color("7a5230"), Vector3(0, 0.7, 0))
	for sz: float in [-1.0, 1.0]:
		PF.add_box(cart, Vector3(1.8, 0.4, 0.08), Color("6b4428"), Vector3(0, 0.95, sz * 0.52))
		PF.add_cylinder(cart, 0.42, 0.42, 0.1, TIMBER, Vector3(0.2, 0.42, sz * 0.62), 10, Vector3(90, 0, 0))
	PF.add_box(cart, Vector3(0.08, 0.08, 1.8), TIMBER, Vector3(-1.3, 0.6, 0), Vector3(0, 90, 10))
	PF.add_box(cart, Vector3(1.5, 0.15, 0.9), SNOW, Vector3(0, 1.12, 0))
	PF.add_box_collider(cart, Vector3(2.2, 1.2, 1.4), Vector3(0, 0.6, 0))
	return cart


static func create_banner_pole(color: Color) -> Node3D:
	var pole := Node3D.new()
	pole.name = "Banner"
	PF.add_cylinder(pole, 0.06, 0.08, 4.0, TIMBER, Vector3(0, 2.0, 0), 6)
	PF.add_box(pole, Vector3(0.9, 0.08, 0.08), TIMBER, Vector3(0.35, 3.85, 0))
	PF.add_box(pole, Vector3(0.75, 1.8, 0.04), color, Vector3(0.42, 2.85, 0))
	PF.add_prism(pole, Vector3(0.75, 0.35, 0.04), color, Vector3(0.42, 1.78, 0), Vector3(0, 0, 180))
	PF.add_box(pole, Vector3(0.28, 0.28, 0.05), GOLD, Vector3(0.42, 3.1, 0.01), Vector3(0, 0, 45))
	PF.add_cylinder_collider(pole, 0.2, 2.0, Vector3(0, 1.0, 0))
	return pole


static func create_stall(cloth: Color, goods: Array) -> Node3D:
	var stall := PF.create_market_stall(cloth, Color("e8dcc0"), goods)
	PF.add_box(stall, Vector3(2.7, 0.12, 1.9), SNOW, Vector3(0, 2.42, 0))
	return stall


# -----------------------------------------------------------------------------
# Shop and hall furniture (interiors)
# -----------------------------------------------------------------------------

static func create_counter(length: float) -> Node3D:
	var c := Node3D.new()
	c.name = "Counter"
	PF.add_box(c, Vector3(length, 1.0, 0.8), Color("6b4a30"), Vector3(0, 0.5, 0))
	PF.add_box(c, Vector3(length + 0.15, 0.1, 0.95), Color("8a6440"), Vector3(0, 1.05, 0))
	for i in int(length / 1.0):
		PF.add_box(c, Vector3(0.06, 0.85, 0.04), TIMBER_DARK, Vector3(-length * 0.5 + 0.5 + i, 0.48, 0.41))
	PF.add_box_collider(c, Vector3(length, 1.1, 0.9), Vector3(0, 0.55, 0))
	return c


## Wall rack with weapons of every class: swords, axes, staffs and bows.
static func create_weapon_rack() -> Node3D:
	var r := Node3D.new()
	r.name = "WeaponRack"
	PF.add_box(r, Vector3(2.4, 0.12, 0.3), TIMBER, Vector3(0, 0.4, 0))
	PF.add_box(r, Vector3(2.4, 0.12, 0.3), TIMBER, Vector3(0, 1.6, 0))
	for sx: float in [-1.0, 1.0]:
		PF.add_box(r, Vector3(0.12, 2.0, 0.3), TIMBER_DARK, Vector3(sx * 1.15, 1.0, 0))
	for i in 5:
		var x := -0.9 + i * 0.45
		match i % 4:
			0:
				PF.add_box(r, Vector3(0.08, 1.5, 0.02), STEEL, Vector3(x, 1.15, 0.1))
				PF.add_box(r, Vector3(0.3, 0.06, 0.06), GOLD, Vector3(x, 0.45, 0.1))
			1:
				PF.add_cylinder(r, 0.03, 0.03, 1.5, Color("6b4428"), Vector3(x, 1.0, 0.1), 5)
				PF.add_box(r, Vector3(0.35, 0.3, 0.04), STEEL, Vector3(x + 0.12, 1.65, 0.1))
			2:
				PF.add_cylinder(r, 0.03, 0.04, 1.8, Color("5a3a24"), Vector3(x, 1.0, 0.1), 5)
				PF.add_sphere(r, 0.09, Color("8fd0ff"), Vector3(x, 1.95, 0.1), Vector3.ONE, 6, 1.6)
			_:
				PF.add_box(r, Vector3(0.05, 1.6, 0.05), Color("8a5a2e"), Vector3(x, 1.0, 0.1), Vector3(0, 0, 4))
				PF.add_box(r, Vector3(0.01, 1.5, 0.01), Color("e8e0cc"), Vector3(x + 0.12, 1.0, 0.1))
	PF.add_box_collider(r, Vector3(2.5, 2.0, 0.6), Vector3(0, 1.0, 0))
	return r


## Wooden mannequin wearing a coat of plates and a helm.
static func create_armor_stand(metal: Color = STEEL) -> Node3D:
	var a := Node3D.new()
	a.name = "ArmorStand"
	PF.add_cylinder(a, 0.35, 0.4, 0.12, TIMBER, Vector3(0, 0.06, 0), 8)
	PF.add_cylinder(a, 0.05, 0.05, 1.1, TIMBER, Vector3(0, 0.65, 0), 6)
	PF.add_box(a, Vector3(0.6, 0.7, 0.35), metal, Vector3(0, 1.45, 0))
	PF.add_box(a, Vector3(0.62, 0.12, 0.37), GOLD, Vector3(0, 1.15, 0))
	for sx: float in [-1.0, 1.0]:
		PF.add_sphere(a, 0.17, metal.darkened(0.08), Vector3(sx * 0.36, 1.75, 0), Vector3(1.1, 0.8, 1), 8)
	PF.add_sphere(a, 0.18, metal, Vector3(0, 2.0, 0), Vector3(1, 1.1, 1), 8)
	PF.add_box(a, Vector3(0.05, 0.16, 0.03), Color("1a1a1e"), Vector3(0, 2.0, 0.17))
	PF.add_cylinder_collider(a, 0.45, 2.0, Vector3(0, 1.0, 0))
	return a


## Shelf full of coloured bottles and jars (alchemist).
static func create_potion_shelf(rng: RandomNumberGenerator) -> Node3D:
	var s := Node3D.new()
	s.name = "PotionShelf"
	PF.add_box(s, Vector3(2.0, 2.2, 0.45), Color("5a3e2a"), Vector3(0, 1.1, -0.05))
	var colors := [Color("e2433b"), Color("3f7fe0"), Color("5fd35a"), Color("b36bff"), Color("ffcf3a"), Color("7dffe0")]
	for row in 3:
		var y := 0.45 + row * 0.65
		PF.add_box(s, Vector3(2.0, 0.06, 0.5), Color("7a5636"), Vector3(0, y - 0.05, 0.05))
		for k in 5:
			var col: Color = colors[rng.randi() % colors.size()]
			var x := -0.75 + k * 0.38 + rng.randf_range(-0.05, 0.05)
			PF.add_cylinder(s, 0.07, 0.09, 0.22, col, Vector3(x, y + 0.12, 0.15), 6, Vector3.ZERO, 0.8)
	PF.add_box_collider(s, Vector3(2.1, 2.2, 0.6), Vector3(0, 1.1, 0))
	return s


## Bubbling cauldron on a fire.
static func create_cauldron(liquid: Color = Color("6dff8a")) -> Node3D:
	var c := Node3D.new()
	c.name = "Cauldron"
	PF.add_sphere(c, 0.6, IRON, Vector3(0, 0.6, 0), Vector3(1, 0.85, 1), 12)
	PF.add_cylinder(c, 0.5, 0.5, 0.04, liquid, Vector3(0, 0.98, 0), 12, Vector3.ZERO, 1.8)
	PF.add_cylinder(c, 0.58, 0.58, 0.08, IRON.darkened(0.2), Vector3(0, 1.0, 0), 12)
	for i in 3:
		var a := i * TAU / 3.0
		PF.add_box(c, Vector3(0.08, 0.35, 0.08), IRON, Vector3(cos(a) * 0.45, 0.15, sin(a) * 0.45))
	PF.add_sphere(c, 0.22, Color("ff7a2a"), Vector3(0, 0.08, 0), Vector3(1.5, 0.4, 1.5), 8, 2.0)
	PF.add_cylinder_collider(c, 0.7, 1.1, Vector3(0, 0.55, 0))
	return c


## Smith's forge: stone hearth with glowing coals, chimney hood and bellows.
static func create_forge() -> Node3D:
	var f := Node3D.new()
	f.name = "Forge"
	PF.add_box(f, Vector3(2.2, 1.0, 1.4), STONE_COLD_DARK, Vector3(0, 0.5, 0))
	PF.add_box(f, Vector3(1.6, 0.1, 0.9), Color("ff5a1e"), Vector3(0, 1.02, 0), Vector3.ZERO, 2.6)
	PF.add_box(f, Vector3(1.8, 1.4, 1.2), STONE_COLD, Vector3(0, 2.6, -0.1))
	PF.add_box(f, Vector3(0.8, 1.6, 0.8), STONE_COLD, Vector3(0, 4.0, -0.2))
	PF.add_box(f, Vector3(0.9, 0.4, 0.7), Color("7a5230"), Vector3(1.5, 0.7, 0.2), Vector3(0, 0, 15))
	PF.add_box(f, Vector3(0.62, 0.16, 0.28), Color("3a3d42"), Vector3(-1.9, 0.9, 0.6))
	PF.add_box(f, Vector3(0.3, 0.6, 0.22), Color("3a3d42"), Vector3(-1.9, 0.5, 0.6))
	PF.add_box_collider(f, Vector3(4.2, 2.0, 1.6), Vector3(-0.2, 1.0, 0.1))
	return f


static func create_anvil() -> Node3D:
	var a := Node3D.new()
	a.name = "Anvil"
	PF.add_cylinder(a, 0.32, 0.38, 0.55, Color("6b4a2b"), Vector3(0, 0.275, 0), 10)
	PF.add_box(a, Vector3(0.62, 0.16, 0.28), Color("3a3d42"), Vector3(0, 0.63, 0))
	PF.add_box(a, Vector3(0.3, 0.14, 0.22), Color("3a3d42"), Vector3(0, 0.5, 0))
	PF.add_box(a, Vector3(0.22, 0.1, 0.16), Color("4a4e55"), Vector3(0.38, 0.66, 0))
	PF.add_box_collider(a, Vector3(0.8, 0.8, 0.8), Vector3(0, 0.4, 0))
	return a


static func create_long_table(length: float) -> Node3D:
	var t := Node3D.new()
	t.name = "LongTable"
	PF.add_box(t, Vector3(length, 0.12, 1.1), Color("7a5636"), Vector3(0, 0.8, 0))
	for sx: float in [-1.0, 1.0]:
		PF.add_box(t, Vector3(0.14, 0.8, 0.9), TIMBER, Vector3(sx * (length * 0.5 - 0.3), 0.4, 0))
		PF.add_box(t, Vector3(length, 0.1, 0.35), Color("6b4a30"), Vector3(0, 0.45, sx * 0.85))
	for i in int(length / 1.2):
		var x := -length * 0.5 + 0.6 + i * 1.2
		PF.add_cylinder(t, 0.08, 0.07, 0.2, Color("b08a50"), Vector3(x, 0.96, 0.2), 6)
		PF.add_cylinder(t, 0.16, 0.16, 0.03, Color("c0b8a8"), Vector3(x + 0.3, 0.88, -0.2), 8)
	PF.add_box_collider(t, Vector3(length, 1.0, 2.0), Vector3(0, 0.5, 0))
	return t


static func create_throne() -> Node3D:
	var t := Node3D.new()
	t.name = "Throne"
	PF.add_box(t, Vector3(3.6, 0.4, 2.6), STONE_COLD_DARK, Vector3(0, 0.2, 0))
	PF.add_box(t, Vector3(3.0, 0.3, 2.0), STONE_COLD, Vector3(0, 0.55, 0))
	PF.add_box(t, Vector3(1.3, 0.5, 1.0), Color("5a3a24"), Vector3(0, 0.95, 0))
	PF.add_box(t, Vector3(1.3, 2.0, 0.25), Color("5a3a24"), Vector3(0, 1.9, -0.45))
	PF.add_box(t, Vector3(1.0, 1.4, 0.06), Color("2f5a8a"), Vector3(0, 1.9, -0.31))
	for sx: float in [-1.0, 1.0]:
		PF.add_box(t, Vector3(0.18, 0.7, 1.0), Color("5a3a24"), Vector3(sx * 0.6, 1.3, 0))
		PF.add_sphere(t, 0.14, GOLD, Vector3(sx * 0.62, 3.0, -0.45), Vector3.ONE, 8)
	PF.add_box_collider(t, Vector3(3.6, 1.2, 2.6), Vector3(0, 0.6, 0))
	return t


static func create_wall_shield(color: Color) -> Node3D:
	var s := Node3D.new()
	s.name = "WallShield"
	PF.add_cylinder(s, 0.5, 0.5, 0.08, color, Vector3.ZERO, 14, Vector3(90, 0, 0))
	PF.add_cylinder(s, 0.15, 0.15, 0.1, STEEL, Vector3(0, 0, 0.04), 10, Vector3(90, 0, 0))
	PF.add_box(s, Vector3(0.95, 0.08, 0.09), TIMBER_DARK, Vector3(0, 0, 0.02))
	return s


static func create_bed() -> Node3D:
	var b := Node3D.new()
	b.name = "Bed"
	PF.add_box(b, Vector3(1.2, 0.4, 2.2), TIMBER, Vector3(0, 0.2, 0))
	PF.add_box(b, Vector3(1.1, 0.18, 2.0), Color("d8ccb4"), Vector3(0, 0.48, 0))
	PF.add_box(b, Vector3(1.12, 0.2, 1.3), Color("8a3a3a"), Vector3(0, 0.55, 0.35))
	PF.add_box(b, Vector3(0.9, 0.16, 0.4), Color("eee6d6"), Vector3(0, 0.62, -0.75))
	PF.add_box(b, Vector3(1.2, 1.0, 0.12), TIMBER_DARK, Vector3(0, 0.5, -1.05))
	PF.add_box_collider(b, Vector3(1.3, 0.8, 2.3), Vector3(0, 0.4, 0))
	return b
