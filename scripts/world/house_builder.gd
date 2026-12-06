extends RefCounted
## Phase 9: the detailed village house, the new visual standard for the
## buildings of Everfall. Built from simple boxes (merged into one mesh by
## prop_factory.merge_static_meshes), but with real architecture: a stone
## plinth of single blocks, timber framing or stone walls, tiled roofs with
## overlapping rows, bargeboards and a ridge, framed windows with sills,
## mullions and shutters, a planked door with iron straps and a little
## canopy, stone steps, a stacked chimney, and optional extras.
##
## The door faces local +Z. The collider is the same box as before (footprint
## + 0.5 m), so paths, navigation and the villagers are not affected.
##
## options:
##   style      "timber" (plaster and timber frame), "stone" (stone walls),
##              "jetty" (stone ground floor, timber upper floor sticking out)
##   trim, shutter, stone (Color); seed (int)
##   sign_text (String), sign_icon ("sverd", "skjold", "flaske", "krus", "hammer", "brod")
##   chimney (bool), balcony (bool), dormer (bool), woodpile (bool),
##   barrel (bool), lit (float: how warmly the windows glow), porch (bool)

const PF := preload("res://scripts/world/prop_factory.gd")

const GLASS := Color("9fcde0")
const GLASS_LIT := Color("ffd98e")
const IRON := Color("2f2c30")


static func create(width: float, depth: float, wall_height: float, wall_color: Color,
		roof_color: Color, options: Dictionary = {}) -> Node3D:
	var house := Node3D.new()
	house.name = "House"
	var rng := RandomNumberGenerator.new()
	rng.seed = int(options.get("seed", int(width * 1013.0 + depth * 97.0 + wall_height * 31.0 + roof_color.r * 7919.0)))
	var style: String = options.get("style", "timber")
	var trim: Color = options.get("trim", PF.WOOD_DARK)
	var shutter: Color = options.get("shutter", Color("3d6e8f"))
	var stone: Color = options.get("stone", PF.STONE)
	var lit: float = options.get("lit", 0.0)
	var base_h := 0.45
	var top := base_h + wall_height
	var hw := width * 0.5
	var hd := depth * 0.5
	var two_story := wall_height > 3.0

	# --- Plinth: a solid core with a course of single stone blocks.
	PF.add_box(house, Vector3(width + 0.28, base_h, depth + 0.28), stone.darkened(0.2), Vector3(0, base_h * 0.5, 0))
	_block_course(house, rng, width + 0.36, depth + 0.36, base_h * 0.5, base_h * 0.82, stone)

	# --- Walls.
	var lower_h := wall_height
	if style == "jetty":
		lower_h = minf(wall_height * 0.48, 1.9)
	if style == "stone" or style == "jetty":
		var wall_stone: Color = wall_color if style == "stone" else stone.lightened(0.08)
		PF.add_box(house, Vector3(width, lower_h, depth), wall_stone, Vector3(0, base_h + lower_h * 0.5, 0))
		_stone_facade(house, rng, width, depth, base_h, lower_h, wall_stone)
		_quoins(house, width, depth, base_h, lower_h, wall_stone.lightened(0.12))
	else:
		PF.add_box(house, Vector3(width, wall_height, depth), wall_color, Vector3(0, base_h + wall_height * 0.5, 0))
		_timber_frame(house, width, depth, base_h, wall_height, trim, two_story)
	if style == "jetty":
		# Upper floor: plaster and timber, sticking out over the stone floor.
		var up_y := base_h + lower_h
		var up_h := wall_height - lower_h
		var jut := 0.22
		PF.add_box(house, Vector3(width + jut * 2.0, 0.18, depth + jut * 2.0), trim, Vector3(0, up_y + 0.09, 0))
		for i in int(width / 0.55):
			var x := -hw + 0.3 + i * 0.55
			PF.add_box(house, Vector3(0.12, 0.14, 0.3), trim, Vector3(x, up_y - 0.05, hd + 0.12))
		PF.add_box(house, Vector3(width + jut * 2.0, up_h - 0.18, depth + jut * 2.0), wall_color, Vector3(0, up_y + 0.18 + (up_h - 0.18) * 0.5, 0))
		_timber_frame(house, width + jut * 2.0, depth + jut * 2.0, up_y + 0.18, up_h - 0.18, trim, false)

	# --- Roof.
	var roof_w := width + (0.44 if style == "jetty" else 0.0)
	var roof_h := roof_w * 0.5
	_roof(house, rng, roof_w, depth + (0.44 if style == "jetty" else 0.0), top, roof_h, wall_color if style != "stone" else wall_color.darkened(0.04), roof_color, trim)

	# --- Chimney.
	if options.get("chimney", true):
		_chimney(house, rng, Vector3(hw * 0.42, top, -hd * 0.35), roof_h, stone)

	# --- Door, steps, canopy, lantern.
	_door(house, rng, Vector3(0, base_h, hd + 0.02), trim, roof_color)

	# --- Windows.
	var win_y := base_h + minf(1.35, lower_h * 0.62)
	var win_x := clampf(hw - 0.95, 1.1, 2.4)
	var flowers := style != "stone" or rng.randf() < 0.5
	_window(house, rng, Vector3(-win_x, win_y, hd + 0.03), 0.0, trim, shutter, flowers, lit)
	_window(house, rng, Vector3(win_x, win_y, hd + 0.03), 0.0, trim, shutter, flowers, lit)
	_window(house, rng, Vector3(hw + 0.03, win_y, -hd * 0.25), 90.0, trim, shutter, flowers, lit)
	_window(house, rng, Vector3(-hw - 0.03, win_y, -hd * 0.25), -90.0, trim, shutter, flowers, lit)
	# Back wall (seen when the door faces away from the camera).
	_window(house, rng, Vector3(-win_x * 0.8, win_y, -hd - 0.03), 180.0, trim, shutter, flowers, lit)
	_window(house, rng, Vector3(win_x * 0.8, win_y, -hd - 0.03), 180.0, trim, shutter, false, lit)
	if two_story:
		var up_y := base_h + wall_height * 0.76
		var jut := 0.22 if style == "jetty" else 0.0
		var balcony: bool = options.get("balcony", false)
		_window(house, rng, Vector3(-win_x, up_y, hd + jut + 0.03), 0.0, trim, shutter, false, lit)
		_window(house, rng, Vector3(win_x, up_y, hd + jut + 0.03), 0.0, trim, shutter, false, lit)
		if balcony:
			_balcony_door(house, Vector3(0, base_h + lower_h + 0.18 if style == "jetty" else up_y - 0.75, hd + jut + 0.03), trim, lit)
			_balcony(house, rng, Vector3(0, (base_h + lower_h + 0.18) if style == "jetty" else (up_y - 0.8), hd + jut), minf(width * 0.5, 2.6), trim)
		else:
			_window(house, rng, Vector3(0, up_y, hd + jut + 0.03), 0.0, trim, shutter, false, lit)
		_window(house, rng, Vector3(hw + jut + 0.03, up_y, -hd * 0.25), 90.0, trim, shutter, false, lit)
	# Little round window in the front gable.
	_gable_window(house, Vector3(0, top + roof_h * 0.42, hd + (0.22 if style == "jetty" else 0.0) + 0.05), trim, lit)
	if options.get("dormer", false):
		_dormer(house, rng, Vector3(hw * 0.5, top + roof_h * 0.45, hd * 0.25), roof_h / (roof_w * 0.5), roof_color, wall_color, trim, lit)

	# --- Extras.
	if options.get("woodpile", false):
		_lean_to_woodpile(house, rng, Vector3(hw + (0.22 if style == "jetty" else 0.0), 0, -hd * 0.45), roof_color)
	if options.get("barrel", false):
		var barrel := PF.create_barrel()
		barrel.position = Vector3(-hw - 0.5, 0, hd - 0.5)
		house.add_child(barrel)
		PF.add_box(house, Vector3(0.08, 0.08, 0.6), IRON.lightened(0.2), Vector3(-hw - 0.15, top - 0.2, hd - 0.5))
	var icon: String = options.get("sign_icon", "")
	var sign_text: String = options.get("sign_text", "")
	if icon != "" or sign_text != "":
		_hanging_sign(house, Vector3(-hw + 0.55, base_h + 2.35, hd + 0.05), icon, sign_text, trim)

	var total_h := top + roof_h
	PF.add_box_collider(house, Vector3(width + 0.5, total_h, depth + 0.5), Vector3(0, total_h * 0.5, 0))
	return house


# -----------------------------------------------------------------------------
# Walls
# -----------------------------------------------------------------------------

static func _vary(rng: RandomNumberGenerator, c: Color, amount: float) -> Color:
	var j := rng.randf_range(-amount, amount)
	return c.lightened(j) if j > 0.0 else c.darkened(-j)


## A course of single blocks round the plinth (`w` x `d` footprint).
static func _block_course(house: Node3D, rng: RandomNumberGenerator, w: float, d: float, y: float, h: float, col: Color) -> void:
	for side in 4:
		var length := w if side < 2 else d
		var x := -length * 0.5
		while x < length * 0.5 - 0.05:
			var bl := minf(rng.randf_range(0.42, 0.78), length * 0.5 - x)
			var c := _vary(rng, col, 0.1)
			var mid := x + bl * 0.5
			var bh := h * rng.randf_range(0.88, 1.0)
			match side:
				0: PF.add_box(house, Vector3(bl - 0.04, bh, 0.16), c, Vector3(mid, y, d * 0.5))
				1: PF.add_box(house, Vector3(bl - 0.04, bh, 0.16), c, Vector3(mid, y, -d * 0.5))
				2: PF.add_box(house, Vector3(0.16, bh, bl - 0.04), c, Vector3(w * 0.5, y, mid))
				3: PF.add_box(house, Vector3(0.16, bh, bl - 0.04), c, Vector3(-w * 0.5, y, mid))
			x += bl


## Scattered stones standing out of a stone wall, so it reads as masonry.
static func _stone_facade(house: Node3D, rng: RandomNumberGenerator, w: float, d: float, y0: float, h: float, col: Color) -> void:
	var rows := int(h / 0.34)
	for side in 4:
		var length := w if side < 2 else d
		for r in rows:
			var y := y0 + 0.17 + r * 0.34
			var x := -length * 0.5 + (0.0 if r % 2 == 0 else 0.3)
			while x < length * 0.5 - 0.3:
				var bl := rng.randf_range(0.4, 0.75)
				if rng.randf() < 0.42:
					var c := _vary(rng, col, 0.12)
					var mid := minf(x + bl * 0.5, length * 0.5 - bl * 0.5)
					match side:
						0: PF.add_box(house, Vector3(bl - 0.05, 0.29, 0.06), c, Vector3(mid, y, d * 0.5 + 0.01))
						1: PF.add_box(house, Vector3(bl - 0.05, 0.29, 0.06), c, Vector3(mid, y, -d * 0.5 - 0.01))
						2: PF.add_box(house, Vector3(0.06, 0.29, bl - 0.05), c, Vector3(w * 0.5 + 0.01, y, mid))
						3: PF.add_box(house, Vector3(0.06, 0.29, bl - 0.05), c, Vector3(-w * 0.5 - 0.01, y, mid))
				x += bl


## Big corner stones, alternating long and short.
static func _quoins(house: Node3D, w: float, d: float, y0: float, h: float, col: Color) -> void:
	var rows := int(h / 0.38)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for r in rows:
				var long := r % 2 == 0
				var y := y0 + 0.19 + r * 0.38
				PF.add_box(house, Vector3(0.6 if long else 0.34, 0.32, 0.1), col, Vector3(sx * (w * 0.5 - (0.3 if long else 0.17)), y, sz * (d * 0.5 + 0.03)))
				PF.add_box(house, Vector3(0.1, 0.32, 0.34 if long else 0.6), col, Vector3(sx * (w * 0.5 + 0.03), y, sz * (d * 0.5 - (0.17 if long else 0.3))))


## Timber framing on all four walls: posts, sill, rails and braces.
static func _timber_frame(house: Node3D, w: float, d: float, y0: float, h: float, trim: Color, two_story: bool) -> void:
	var t := 0.16
	var hw := w * 0.5
	var hd := d * 0.5
	var y1 := y0 + h
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			PF.add_box(house, Vector3(t, h, t), trim, Vector3(sx * hw, y0 + h * 0.5, sz * hd))
	var rails: Array[float] = [y0 + t * 0.5, y1 - t * 0.5]
	if two_story:
		rails.append(y0 + h * 0.5)
	for y in rails:
		PF.add_box(house, Vector3(w + t, t, t * 0.8), trim, Vector3(0, y, hd + 0.02))
		PF.add_box(house, Vector3(w + t, t, t * 0.8), trim, Vector3(0, y, -hd - 0.02))
		PF.add_box(house, Vector3(t * 0.8, t, d + t), trim, Vector3(hw + 0.02, y, 0))
		PF.add_box(house, Vector3(t * 0.8, t, d + t), trim, Vector3(-hw - 0.02, y, 0))
	# Studs between the openings of the front wall, and on the sides.
	var storey := h * 0.5 if two_story else h
	for level in (2 if two_story else 1):
		var ya := y0 + level * storey
		var mid := ya + storey * 0.5
		for x: float in [-hw * 0.48, hw * 0.48]:
			PF.add_box(house, Vector3(t * 0.8, storey, t * 0.7), trim, Vector3(x * 0.55 + signf(x) * 0.2, mid, hd + 0.025))
		for z: float in [-hd * 0.62, hd * 0.55]:
			PF.add_box(house, Vector3(t * 0.7, storey, t * 0.8), trim, Vector3(hw + 0.025, mid, z))
			PF.add_box(house, Vector3(t * 0.7, storey, t * 0.8), trim, Vector3(-hw - 0.025, mid, z))
		# Braces: from the corners towards the middle.
		var bl := sqrt(pow(storey * 0.8, 2) + pow(0.9, 2))
		var ang := rad_to_deg(atan2(storey * 0.8, 0.9))
		for sx: float in [-1.0, 1.0]:
			PF.add_box(house, Vector3(bl, t * 0.65, t * 0.6), trim, Vector3(sx * (hw - 0.45), mid, hd + 0.03), Vector3(0, 0, -sx * ang))
			for sz: float in [-1.0, 1.0]:
				PF.add_box(house, Vector3(t * 0.6, t * 0.65, bl), trim, Vector3(sx * (hw + 0.03), mid, sz * (hd - 0.45)), Vector3(sz * ang, 0, 0))


# -----------------------------------------------------------------------------
# Roof and chimney
# -----------------------------------------------------------------------------

## Gabled roof with the ridge along Z: gable fill, a base slab, rows of
## overlapping tiles (each row in a few pieces of slightly different colour),
## bargeboards along the gables, fascia boards and a ridge cap.
static func _roof(house: Node3D, rng: RandomNumberGenerator, w: float, d: float, top: float, roof_h: float,
		gable_color: Color, roof_color: Color, trim: Color) -> void:
	var hw := w * 0.5
	PF.add_prism(house, Vector3(w, roof_h, d), gable_color, Vector3(0, top + roof_h * 0.5, 0))
	var angle := atan2(roof_h, hw)
	var overhang := 0.5
	var slope_len := sqrt(hw * hw + roof_h * roof_h) + overhang
	var ridge := Vector3(0, top + roof_h, 0)
	var roof_d := d + 0.9
	var rows := maxi(4, int(slope_len / 0.36))
	var step := slope_len / rows
	var pieces := maxi(2, int(roof_d / 1.3))
	for side: float in [-1.0, 1.0]:
		var dir := Vector3(side * cos(angle), -sin(angle), 0.0)
		var normal := Vector3(side * sin(angle), cos(angle), 0.0)
		var rot := Vector3(0, 0, rad_to_deg(-side * angle))
		# Base slab under the tiles (also closes the roof from below).
		PF.add_box(house, Vector3(slope_len, 0.1, roof_d), roof_color.darkened(0.35), ridge + dir * (slope_len * 0.5) + normal * 0.05, rot)
		# Tile rows from the eave up, each lifted a little at its lower edge.
		for r in rows:
			var dist := slope_len - (r + 0.5) * step
			var tilt := Vector3(0, 0, rad_to_deg(-side * (angle + 0.07)))
			var lift := normal * (0.13 + 0.006 * r)
			for k in pieces:
				var z := -roof_d * 0.5 + roof_d * (k + 0.5) / pieces
				var c := _vary(rng, roof_color, 0.07)
				if (r + k) % 5 == 0:
					c = c.darkened(0.08)
				PF.add_box(house, Vector3(step * 1.18, 0.07, roof_d / pieces - 0.02), c, ridge + dir * dist + lift + Vector3(0, 0, z), tilt)
		# Fascia board along the eave.
		var eave := ridge + dir * slope_len + normal * 0.06
		PF.add_box(house, Vector3(0.1, 0.2, roof_d + 0.05), trim, eave + Vector3(0, -0.08, 0))
	# Bargeboards on both gables, and a small carved finial at the peak.
	for sz: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]:
			var dir := Vector3(side * cos(angle), -sin(angle), 0.0)
			var normal := Vector3(side * sin(angle), cos(angle), 0.0)
			PF.add_box(house, Vector3(slope_len, 0.24, 0.1), trim, ridge + dir * (slope_len * 0.5) + normal * 0.1 + Vector3(0, 0, sz * (roof_d * 0.5 + 0.04)), Vector3(0, 0, rad_to_deg(-side * angle)))
		PF.add_box(house, Vector3(0.14, 0.55, 0.14), trim, ridge + Vector3(0, 0.3, sz * (roof_d * 0.5 + 0.04)))
		PF.add_box(house, Vector3(0.22, 0.12, 0.22), trim.lightened(0.15), ridge + Vector3(0, 0.6, sz * (roof_d * 0.5 + 0.04)), Vector3(0, 45, 0))
	# Ridge cap.
	PF.add_box(house, Vector3(0.26, 0.26, roof_d + 0.1), roof_color.darkened(0.28), ridge + Vector3(0, 0.16, 0), Vector3(0, 0, 45))


static func _chimney(house: Node3D, rng: RandomNumberGenerator, base: Vector3, roof_h: float, stone: Color) -> void:
	var h := roof_h + 0.7
	var y := base.y
	var layers := int(h / 0.3)
	PF.add_box(house, Vector3(0.62, h, 0.62), stone.darkened(0.25), base + Vector3(0, h * 0.5, 0))
	for i in layers:
		var c := _vary(rng, stone, 0.12)
		var off := 0.03 if i % 2 == 0 else -0.03
		PF.add_box(house, Vector3(0.68, 0.26, 0.68), c, Vector3(base.x + off, y + 0.15 + i * 0.3, base.z - off))
	var cap_y := y + h
	PF.add_box(house, Vector3(0.82, 0.14, 0.82), stone.lightened(0.1), Vector3(base.x, cap_y, base.z))
	PF.add_cylinder(house, 0.13, 0.15, 0.32, Color("b5653a"), Vector3(base.x + 0.12, cap_y + 0.22, base.z + 0.1), 8)
	PF.add_cylinder(house, 0.11, 0.13, 0.24, Color("a85a32"), Vector3(base.x - 0.15, cap_y + 0.18, base.z - 0.1), 8)
	house.add_child(PF.create_chimney_smoke(Vector3(base.x + 0.12, cap_y + 0.5, base.z + 0.1)))


# -----------------------------------------------------------------------------
# Door, windows and details
# -----------------------------------------------------------------------------

static func _door(house: Node3D, rng: RandomNumberGenerator, at: Vector3, trim: Color, roof_color: Color) -> void:
	var y := at.y
	var z := at.z
	# Frame and lintel.
	for sx: float in [-1.0, 1.0]:
		PF.add_box(house, Vector3(0.16, 2.0, 0.16), trim, Vector3(sx * 0.6, y + 1.0, z + 0.04))
	PF.add_box(house, Vector3(1.5, 0.2, 0.2), trim, Vector3(0, y + 2.05, z + 0.05))
	# Planks of slightly different tones.
	var wood := Color("8a5a35")
	for i in 5:
		PF.add_box(house, Vector3(0.2, 1.85, 0.08), _vary(rng, wood, 0.08), Vector3(-0.4 + i * 0.2, y + 0.94, z + 0.02))
	# Iron straps, a ring handle and a peephole.
	for hy: float in [0.45, 1.45]:
		PF.add_box(house, Vector3(0.7, 0.07, 0.03), IRON, Vector3(-0.15, y + hy, z + 0.08))
	PF.add_cylinder(house, 0.07, 0.07, 0.03, Color("d1a54a"), Vector3(0.3, y + 0.95, z + 0.1), 8, Vector3(90, 0, 0))
	PF.add_box(house, Vector3(0.16, 0.12, 0.03), IRON, Vector3(0, y + 1.6, z + 0.08))
	# Canopy on two brackets.
	for sx: float in [-1.0, 1.0]:
		PF.add_box(house, Vector3(0.08, 0.08, 0.55), trim, Vector3(sx * 0.7, y + 2.3, z + 0.27), Vector3(-30, 0, 0))
	PF.add_box(house, Vector3(1.75, 0.08, 0.75), roof_color.darkened(0.08), Vector3(0, y + 2.42, z + 0.36), Vector3(18, 0, 0))
	# Stone steps.
	PF.add_box(house, Vector3(1.6, 0.16, 0.5), PF.STONE.lightened(0.05), Vector3(0, 0.08, z + 0.6))
	PF.add_box(house, Vector3(1.4, 0.16, 0.36), PF.STONE.lightened(0.12), Vector3(0, 0.24, z + 0.32))
	# Lantern on an iron arm (it glows; merged with the rest).
	PF.add_box(house, Vector3(0.05, 0.05, 0.3), IRON, Vector3(0.95, y + 1.95, z + 0.15))
	PF.add_box(house, Vector3(0.18, 0.05, 0.18), IRON, Vector3(0.95, y + 1.9, z + 0.3))
	PF.add_box(house, Vector3(0.12, 0.2, 0.12), Color("ffcf6b"), Vector3(0.95, y + 1.76, z + 0.3), Vector3.ZERO, 1.6)
	PF.add_box(house, Vector3(0.16, 0.04, 0.16), IRON, Vector3(0.95, y + 1.64, z + 0.3))


static func _window(house: Node3D, rng: RandomNumberGenerator, pos: Vector3, rot_y: float, trim: Color,
		shutter: Color, flower_box: bool, lit: float) -> void:
	var win := Node3D.new()
	win.position = pos
	win.rotation_degrees.y = rot_y
	house.add_child(win)
	var glass_lit := lit > 0.0 and rng.randf() < 0.75
	PF.add_box(win, Vector3(0.98, 1.0, 0.08), trim, Vector3.ZERO)
	if glass_lit:
		PF.add_box(win, Vector3(0.78, 0.8, 0.1), GLASS_LIT, Vector3(0, 0, 0.01), Vector3.ZERO, lit)
	else:
		PF.add_box(win, Vector3(0.78, 0.8, 0.1), GLASS, Vector3(0, 0, 0.01))
		PF.add_box(win, Vector3(0.3, 0.3, 0.105), GLASS.lightened(0.35), Vector3(-0.2, 0.2, 0.012))
	PF.add_box(win, Vector3(0.06, 0.8, 0.13), trim, Vector3(0, 0, 0.02))
	PF.add_box(win, Vector3(0.78, 0.06, 0.13), trim, Vector3(0, 0.05, 0.02))
	# Sill and lintel.
	PF.add_box(win, Vector3(1.15, 0.08, 0.22), trim.lightened(0.12), Vector3(0, -0.54, 0.08))
	PF.add_box(win, Vector3(1.12, 0.12, 0.14), trim, Vector3(0, 0.56, 0.04))
	# Plank shutters with a Z brace.
	for sx: float in [-1.0, 1.0]:
		PF.add_box(win, Vector3(0.34, 0.94, 0.05), shutter, Vector3(sx * 0.68, 0, 0.03))
		for k in 2:
			PF.add_box(win, Vector3(0.02, 0.94, 0.06), shutter.darkened(0.25), Vector3(sx * 0.68 + (k - 0.5) * 0.11, 0, 0.035))
		PF.add_box(win, Vector3(0.32, 0.05, 0.065), shutter.darkened(0.15), Vector3(sx * 0.68, 0.3, 0.04))
		PF.add_box(win, Vector3(0.32, 0.05, 0.065), shutter.darkened(0.15), Vector3(sx * 0.68, -0.3, 0.04))
		PF.add_box(win, Vector3(0.05, 0.62, 0.065), shutter.darkened(0.15), Vector3(sx * 0.68, 0, 0.04), Vector3(0, 0, sx * 28.0))
	if flower_box:
		PF.add_box(win, Vector3(1.0, 0.2, 0.26), Color("7a4a2a"), Vector3(0, -0.7, 0.16))
		PF.add_box(win, Vector3(0.95, 0.08, 0.22), Color("4f9a3a"), Vector3(0, -0.58, 0.16))
		var colors := [Color("ff6f91"), Color("ffd166"), Color("f8f4ff"), Color("c77dff"), Color("ff4d6d")]
		var col: Color = colors[rng.randi() % colors.size()]
		var col2: Color = colors[rng.randi() % colors.size()]
		for i in 6:
			PF.add_sphere(win, rng.randf_range(0.07, 0.1), col if i % 2 == 0 else col2,
				Vector3(-0.4 + i * 0.16, -0.5 + rng.randf_range(0, 0.06), 0.16 + rng.randf_range(-0.05, 0.05)), Vector3.ONE, 5)
		# Trailing leaves over the edge.
		for i in 3:
			PF.add_box(win, Vector3(0.1, 0.24, 0.04), Color("3f8a35"), Vector3(-0.3 + i * 0.3, -0.86, 0.3), Vector3(0, 0, rng.randf_range(-15, 15)))


static func _gable_window(house: Node3D, pos: Vector3, trim: Color, lit: float) -> void:
	PF.add_cylinder(house, 0.32, 0.32, 0.08, trim, pos, 10, Vector3(90, 0, 0))
	if lit > 0.0:
		PF.add_cylinder(house, 0.24, 0.24, 0.1, GLASS_LIT, pos + Vector3(0, 0, 0.01), 10, Vector3(90, 0, 0), lit)
	else:
		PF.add_cylinder(house, 0.24, 0.24, 0.1, GLASS, pos + Vector3(0, 0, 0.01), 10, Vector3(90, 0, 0))
	PF.add_box(house, Vector3(0.48, 0.05, 0.12), trim, pos + Vector3(0, 0, 0.02))
	PF.add_box(house, Vector3(0.05, 0.48, 0.12), trim, pos + Vector3(0, 0, 0.02))


static func _balcony_door(house: Node3D, pos: Vector3, trim: Color, lit: float) -> void:
	PF.add_box(house, Vector3(0.9, 1.5, 0.08), trim, pos + Vector3(0, 0.75, 0))
	if lit > 0.0:
		PF.add_box(house, Vector3(0.7, 1.3, 0.1), GLASS_LIT, pos + Vector3(0, 0.75, 0.01), Vector3.ZERO, lit)
	else:
		PF.add_box(house, Vector3(0.7, 1.3, 0.1), GLASS, pos + Vector3(0, 0.75, 0.01))
	PF.add_box(house, Vector3(0.06, 1.3, 0.13), trim, pos + Vector3(0, 0.75, 0.02))


## A small wooden balcony with turned posts and flower pots.
static func _balcony(house: Node3D, rng: RandomNumberGenerator, at: Vector3, width: float, trim: Color) -> void:
	var depth := 0.8
	PF.add_box(house, Vector3(width, 0.12, depth), trim.lightened(0.15), at + Vector3(0, 0, depth * 0.5))
	for sx: float in [-1.0, 1.0]:
		PF.add_box(house, Vector3(0.1, 0.1, 0.9), trim, at + Vector3(sx * (width * 0.5 - 0.15), -0.3, 0.35), Vector3(45, 0, 0))
	var rail_y := at.y + 0.85
	PF.add_box(house, Vector3(width, 0.08, 0.1), trim, Vector3(at.x, rail_y, at.z + depth))
	for sx: float in [-1.0, 1.0]:
		PF.add_box(house, Vector3(0.1, 0.08, depth), trim, Vector3(at.x + sx * width * 0.5, rail_y, at.z + depth * 0.5))
	var n := int(width / 0.22)
	for i in n + 1:
		var x := -width * 0.5 + width * float(i) / n
		PF.add_box(house, Vector3(0.05, 0.8, 0.05), trim.lightened(0.08), Vector3(at.x + x, at.y + 0.45, at.z + depth))
	for sx: float in [-1.0, 1.0]:
		PF.add_cylinder(house, 0.13, 0.1, 0.22, Color("b5653a"), Vector3(at.x + sx * (width * 0.5 - 0.25), at.y + 0.17, at.z + depth - 0.2), 8)
		PF.add_sphere(house, 0.16, Color("4f9a3a"), Vector3(at.x + sx * (width * 0.5 - 0.25), at.y + 0.38, at.z + depth - 0.2), Vector3(1, 0.8, 1), 6)
		PF.add_sphere(house, 0.07, [Color("ff6f91"), Color("ffd166")][rng.randi() % 2], Vector3(at.x + sx * (width * 0.5 - 0.25), at.y + 0.5, at.z + depth - 0.12), Vector3.ONE, 5)


## A dormer window sitting on the +X roof slope.
static func _dormer(house: Node3D, rng: RandomNumberGenerator, at: Vector3, slope: float, roof_color: Color, wall: Color, trim: Color, lit: float) -> void:
	var d := Node3D.new()
	d.position = at
	house.add_child(d)
	PF.add_box(d, Vector3(0.9, 0.9, 1.1), wall, Vector3(0, 0.1, 0))
	PF.add_prism(d, Vector3(1.3, 0.5, 1.2), roof_color.darkened(0.05), Vector3(0.05, 0.8, 0), Vector3(0, 90, 0))
	var win := Node3D.new()
	win.position = Vector3(0.46, 0.15, 0)
	win.rotation_degrees.y = 90.0
	d.add_child(win)
	PF.add_box(win, Vector3(0.6, 0.6, 0.06), trim, Vector3.ZERO)
	if lit > 0.0:
		PF.add_box(win, Vector3(0.44, 0.44, 0.08), GLASS_LIT, Vector3(0, 0, 0.01), Vector3.ZERO, lit)
	else:
		PF.add_box(win, Vector3(0.44, 0.44, 0.08), GLASS, Vector3(0, 0, 0.01))
	PF.add_box(win, Vector3(0.04, 0.44, 0.1), trim, Vector3(0, 0, 0.02))


## A lean-to roof over a stack of split logs, against the +X wall.
static func _lean_to_woodpile(house: Node3D, rng: RandomNumberGenerator, at: Vector3, roof_color: Color) -> void:
	var w := Node3D.new()
	w.position = at
	house.add_child(w)
	for z: float in [-0.75, 0.75]:
		PF.add_box(w, Vector3(0.1, 1.6, 0.1), PF.WOOD_DARK, Vector3(0.95, 0.8, z))
	PF.add_box(w, Vector3(1.3, 0.07, 1.9), roof_color.darkened(0.1), Vector3(0.55, 1.75, 0), Vector3(0, 0, -16))
	for row in 4:
		for k in 5:
			var z := -0.6 + k * 0.3
			var y := 0.13 + row * 0.24
			var log_col := _vary(rng, Color("8a5f3c"), 0.08)
			PF.add_cylinder(w, 0.11, 0.11, 0.9, log_col, Vector3(0.5, y, z + (0.0 if row % 2 == 0 else 0.15) - 0.07), 6, Vector3(0, 0, 90))
			PF.add_cylinder(w, 0.085, 0.085, 0.02, Color("d9b07a"), Vector3(0.96, y, z + (0.0 if row % 2 == 0 else 0.15) - 0.07), 6, Vector3(0, 0, 90))
	PF.add_box_collider(w, Vector3(1.0, 1.6, 1.8), Vector3(0.55, 0.8, 0))


## Hanging sign on an iron arm, with a painted icon and/or a name.
static func _hanging_sign(house: Node3D, at: Vector3, icon: String, text: String, trim: Color) -> void:
	PF.add_box(house, Vector3(0.08, 0.08, 1.1), IRON, at + Vector3(0, 0, 0.5))
	PF.add_box(house, Vector3(0.06, 0.5, 0.06), IRON, at + Vector3(0, -0.2, 0.15), Vector3(-45, 0, 0))
	var board := at + Vector3(0, -0.5, 0.85)
	for sx: float in [-0.45, 0.45]:
		PF.add_box(house, Vector3(0.02, 0.18, 0.02), IRON, board + Vector3(sx, 0.38, 0))
	PF.add_box(house, Vector3(1.15, 0.72, 0.08), trim, board)
	PF.add_box(house, Vector3(1.02, 0.6, 0.1), Color("e2c48c"), board)
	var face := board + Vector3(0, 0.04 if text != "" else 0.0, 0.06)
	create_icon(house, icon, face, 1.0)
	if text != "":
		var label := Label3D.new()
		label.text = text
		label.font_size = 40
		label.pixel_size = 0.005
		label.outline_size = 6
		label.modulate = Color("3a2414")
		label.outline_modulate = Color("f2dca8")
		label.position = board + Vector3(0, -0.2 if icon != "" else 0.0, 0.07)
		label.width = 260
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		house.add_child(label)


## Small painted icons for signs, made of boxes (facing +Z).
static func create_icon(parent: Node3D, icon: String, at: Vector3, s: float) -> void:
	var steel := Color("b9c3cc")
	var dark := Color("3a2414")
	match icon:
		"sverd":
			for sx: float in [-1.0, 1.0]:
				PF.add_box(parent, Vector3(0.06, 0.44, 0.02) * s, steel, at + Vector3(sx * 0.06, 0.02, 0) * s, Vector3(0, 0, sx * 35.0))
				PF.add_box(parent, Vector3(0.16, 0.04, 0.025) * s, dark, at + Vector3(sx * -0.09, -0.12, 0) * s, Vector3(0, 0, sx * 35.0))
		"skjold":
			PF.add_box(parent, Vector3(0.3, 0.26, 0.02) * s, Color("3f6fb5"), at + Vector3(0, 0.04, 0) * s)
			PF.add_box(parent, Vector3(0.2, 0.2, 0.02) * s, Color("3f6fb5"), at + Vector3(0, -0.1, 0) * s, Vector3(0, 0, 45))
			PF.add_box(parent, Vector3(0.05, 0.36, 0.025) * s, Color("e3b44c"), at + Vector3(0, -0.02, 0) * s)
		"flaske":
			PF.add_sphere(parent, 0.13 * s, Color("8a3fc0"), at + Vector3(0, -0.06, 0) * s, Vector3(1, 1, 0.3), 8)
			PF.add_box(parent, Vector3(0.07, 0.14, 0.03) * s, Color("8a3fc0"), at + Vector3(0, 0.12, 0) * s)
			PF.add_box(parent, Vector3(0.09, 0.04, 0.035) * s, Color("7a4a2a"), at + Vector3(0, 0.2, 0) * s)
		"krus":
			PF.add_box(parent, Vector3(0.2, 0.26, 0.02) * s, Color("c99a4a"), at + Vector3(-0.03, -0.02, 0) * s)
			PF.add_box(parent, Vector3(0.22, 0.06, 0.03) * s, Color("fff6e0"), at + Vector3(-0.03, 0.12, 0) * s)
			PF.add_box(parent, Vector3(0.06, 0.14, 0.02) * s, Color("c99a4a"), at + Vector3(0.11, -0.02, 0) * s)
		"hammer":
			PF.add_box(parent, Vector3(0.05, 0.36, 0.02) * s, Color("7a5134"), at + Vector3(0, -0.04, 0) * s, Vector3(0, 0, -20))
			PF.add_box(parent, Vector3(0.24, 0.1, 0.03) * s, Color("4a4e55"), at + Vector3(0.05, 0.14, 0) * s, Vector3(0, 0, -20))
		"brod":
			PF.add_sphere(parent, 0.16 * s, Color("c9873a"), at, Vector3(1.2, 0.7, 0.3), 8)
			for i in 3:
				PF.add_box(parent, Vector3(0.03, 0.12, 0.03) * s, Color("8a5a25"), at + Vector3(-0.08 + i * 0.08, 0.02, 0.04) * s, Vector3(0, 0, 25))
