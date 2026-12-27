extends RefCounted
## Props for the northern lands (Frostheim and the wilds around it): snowy
## stone longhouses, torches, braziers, city walls and gates, a warrior
## statue, snowy pines, ice, and shop furniture (weapon racks, armour stands,
## potion shelves, forge, bar, throne). Built like prop_factory.gd: origin on
## the ground, colliders on the world layer, plain parts merged later.

const PF := preload("res://scripts/world/prop_factory.gd")
const HB := preload("res://scripts/world/house_builder.gd")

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

## Phase 9: Nordic longhouse. Log walls with crossed corner ends (or a stone
## ground floor for `style` "stone"), a steep shingle roof under a thick
## snow blanket with a soft rounded rim and icicles, carved crossed gable
## heads, a board-clad gable with a small lit window, deep-set windows with
## painted shutters and snowy sills, a porch over the door, snow drifts round
## the base, a woodpile and chimney smoke. The door faces local +Z.
## `options`: wall (Color: stone tone), roof (Color), trim (Color),
## sign_text (String), sign_icon (String, see house_builder icons),
## banner (Color), chimney (bool), lit (bool), style ("log" / "stone"),
## seed (int: per-house variation).
static func create_longhouse(width: float, depth: float, wall_height: float, options: Dictionary = {}) -> Node3D:
	var house := Node3D.new()
	house.name = "Longhouse"
	var rng := RandomNumberGenerator.new()
	rng.seed = int(options.get("seed", int(width * 131.0 + depth * 17.0 + wall_height * 7.0)))
	var stone: Color = options.get("wall", STONE_COLD)
	var roof: Color = options.get("roof", [Color("4a3428"), Color("3e3230"), Color("54392a")][rng.randi() % 3])
	var trim: Color = options.get("trim", TIMBER)
	var style: String = options.get("style", "stone" if options.has("wall") else "log")
	var paint: Color = [Color("9a3a30"), Color("33608f"), Color("3f6e4c"), Color("b8913f")][rng.randi() % 4]
	var wood: Color = [Color("7a5638"), Color("6c4a30"), Color("86603e")][rng.randi() % 3]
	var lit: bool = options.get("lit", true)
	var glow := 1.4 if lit else 0.0
	var glass := Color("ffc86e") if lit else Color("34404c")
	var half_w := width * 0.5
	var half_d := depth * 0.5
	var base_h := 0.45
	var top := base_h + wall_height

	# Plinth of big rounded field stones.
	PF.add_box(house, Vector3(width + 0.3, base_h, depth + 0.3), STONE_COLD_DARK, Vector3(0, base_h * 0.5, 0))
	for side in 4:
		var length := width + 0.3 if side < 2 else depth + 0.3
		var x := -length * 0.5 + 0.25
		while x < length * 0.5 - 0.2:
			var r := rng.randf_range(0.2, 0.3)
			var c := STONE_COLD.darkened(rng.randf_range(0.05, 0.3))
			var p := Vector3(x, base_h * 0.45, 0)
			match side:
				0: p = Vector3(x, p.y, half_d + 0.12)
				1: p = Vector3(x, p.y, -half_d - 0.12)
				2: p = Vector3(half_w + 0.12, p.y, x)
				3: p = Vector3(-half_w - 0.12, p.y, x)
			var bs := Vector3(r * 2.4, r * 1.3, r * 1.1) if side < 2 else Vector3(r * 1.1, r * 1.3, r * 2.4)
			PF.add_box(house, bs, c, p, Vector3(rng.randf_range(-8, 8), rng.randf_range(-12, 12), rng.randf_range(-8, 8)))
			x += r * 2.2

	# Walls: a core block, then logs (or a stone ground floor with logs above).
	PF.add_box(house, Vector3(width - 0.2, wall_height, depth - 0.2), wood.darkened(0.25), Vector3(0, base_h + wall_height * 0.5, 0))
	var log_from := base_h
	if style == "stone":
		var stone_h := minf(wall_height * 0.55, 1.9)
		PF.add_box(house, Vector3(width + 0.1, stone_h, depth + 0.1), stone, Vector3(0, base_h + stone_h * 0.5, 0))
		var rows := int(stone_h / 0.32)
		for row in rows:
			var y := base_h + 0.18 + row * 0.32
			for side in 2:
				var x2 := -half_w + rng.randf_range(0.0, 0.4)
				while x2 < half_w - 0.3:
					var bl := rng.randf_range(0.45, 0.85)
					var sz := (half_d + 0.07) * (1.0 if side == 0 else -1.0)
					PF.add_box(house, Vector3(bl - 0.05, 0.27, 0.1), stone.darkened(rng.randf_range(-0.08, 0.16)), Vector3(x2 + bl * 0.5, y, sz))
					x2 += bl
		# Quoins.
		for sx: float in [-1.0, 1.0]:
			for sz2: float in [-1.0, 1.0]:
				for row2 in rows:
					var big := row2 % 2 == 0
					PF.add_box(house, Vector3(0.5 if big else 0.3, 0.28, 0.3 if big else 0.5), stone.lightened(0.08),
						Vector3(sx * (half_w + 0.02), base_h + 0.18 + row2 * 0.32, sz2 * (half_d + 0.02)))
		log_from = base_h + stone_h
	var log_r := 0.17
	var step := log_r * 2.0
	var count := int((top - log_from) / step)
	for i in count:
		var y := log_from + log_r + i * step
		var c1 := wood.darkened(0.06 * float(i % 3)) if i % 2 == 0 else wood.lightened(0.04)
		for sz: float in [-1.0, 1.0]:
			PF.add_cylinder(house, log_r, log_r, width + 0.55, c1, Vector3(0, y, sz * half_d), 6, Vector3(0, 0, 90))
		var c2 := wood.darkened(0.04 + 0.05 * float((i + 1) % 3))
		for sx: float in [-1.0, 1.0]:
			PF.add_cylinder(house, log_r, log_r, depth + 0.55, c2, Vector3(sx * half_w, y + log_r * 0.5, 0), 6, Vector3(90, 0, 0))
	# Top plates and the cut log ends at the corners (lighter end grain).
	for sz3: float in [-1.0, 1.0]:
		PF.add_box(house, Vector3(width + 0.4, 0.2, 0.36), trim, Vector3(0, top + 0.05, sz3 * half_d))
	for sx3: float in [-1.0, 1.0]:
		for sz4: float in [-1.0, 1.0]:
			PF.add_box(house, Vector3(0.05, top - log_from, 0.05), Color("c9a77a"), Vector3(sx3 * (half_w + 0.28), (top + log_from) * 0.5, sz4 * (half_d + 0.02)))

	# Roof: ridge along Z. Dark shingle slabs, shingle rows at the eaves, a
	# thick snow blanket with a round rim, lumps of snow and icicles.
	var pitch := rng.randf_range(0.58, 0.7)
	var roof_h := width * pitch
	var angle := atan2(roof_h, half_w)
	var slope_len := sqrt(half_w * half_w + roof_h * roof_h) + 0.75
	var ridge := Vector3(0, top + roof_h + 0.1, 0)
	var roof_depth := depth + 1.1
	# Gables: vertical board cladding with a small lit window.
	PF.add_prism(house, Vector3(width - 0.1, roof_h, depth - 0.1), wood.darkened(0.3), Vector3(0, top + 0.1 + roof_h * 0.5, 0))
	for sz5: float in [-1.0, 1.0]:
		var gz := sz5 * (half_d - 0.02)
		var boards := int(width / 0.42)
		for b in boards:
			var bx := -half_w + 0.21 + b * 0.42
			var bh := roof_h * (1.0 - absf(bx) / half_w) - 0.1
			if bh > 0.15:
				PF.add_box(house, Vector3(0.36, bh, 0.06), wood.darkened(0.12 + 0.06 * float(b % 2)), Vector3(bx, top + 0.15 + bh * 0.5, gz + sz5 * 0.03))
		var gw := Vector3(0, top + 0.2 + roof_h * 0.36, gz + sz5 * 0.08)
		PF.add_box(house, Vector3(0.62, 0.62, 0.08), trim, gw)
		PF.add_box(house, Vector3(0.46, 0.46, 0.1), glass, gw, Vector3.ZERO, glow)
		PF.add_box(house, Vector3(0.06, 0.48, 0.12), trim, gw)
		PF.add_box(house, Vector3(0.48, 0.06, 0.12), trim, gw)
	for side: float in [-1.0, 1.0]:
		var dir := Vector3(side * cos(angle), -sin(angle), 0.0)
		var normal := Vector3(side * sin(angle), cos(angle), 0.0)
		var rot := Vector3(0, 0, rad_to_deg(-side * angle))
		PF.add_box(house, Vector3(slope_len, 0.2, roof_depth), roof, ridge + dir * (slope_len * 0.5) + normal * 0.1, rot)
		# Shingle rows near the eave (the snow covers the rest).
		for row3 in 3:
			var along := slope_len - 0.2 - row3 * 0.32
			PF.add_box(house, Vector3(0.36, 0.08, roof_depth + 0.02), roof.lightened(0.05 * float(row3 % 2)).darkened(0.05),
				ridge + dir * along + normal * (0.23 + row3 * 0.02), rot)
		# Snow blanket and its rounded rim.
		var snow_len := slope_len * rng.randf_range(0.7, 0.8)
		PF.add_box(house, Vector3(snow_len, 0.26, roof_depth + 0.1), SNOW, ridge + dir * (snow_len * 0.5) + normal * 0.32, rot)
		var rim := ridge + dir * snow_len + normal * 0.3
		PF.add_cylinder(house, 0.2, 0.2, roof_depth + 0.1, SNOW_SHADE.lightened(0.3), rim, 8, Vector3(90, 0, 0))
		for k2 in int(roof_depth / 1.6):
			var lz := -roof_depth * 0.5 + 0.8 + k2 * 1.6 + rng.randf_range(-0.3, 0.3)
			var lump := ridge + dir * (snow_len * rng.randf_range(0.3, 0.8)) + normal * 0.45
			PF.add_sphere(house, rng.randf_range(0.3, 0.5), SNOW, Vector3(lump.x, lump.y, lz), Vector3(1.6, 0.35, 1.4), 7)
		# Icicles hanging from the eave, varied lengths.
		var eave := ridge + dir * slope_len + normal * 0.02
		var n_ice := int(roof_depth / 0.55)
		for k in n_ice:
			if rng.randf() < 0.25:
				continue
			var z := -roof_depth * 0.5 + 0.3 + k * 0.55 + rng.randf_range(-0.12, 0.12)
			var il := rng.randf_range(0.2, 0.65)
			PF.add_cylinder(house, 0.055, 0.0, il, ICE, Vector3(eave.x, eave.y - il * 0.5, z), 4)
	PF.add_cylinder(house, 0.3, 0.3, roof_depth + 0.14, SNOW, ridge + Vector3(0, 0.32, 0), 8, Vector3(90, 0, 0))
	# Carved crossed gable heads, curling at the top.
	for sz6: float in [-1.0, 1.0]:
		var gz2 := sz6 * (roof_depth * 0.5 + 0.03)
		for sx4: float in [-1.0, 1.0]:
			PF.add_box(house, Vector3(0.18, 1.25, 0.14), trim, ridge + Vector3(sx4 * 0.32, 0.38, gz2), Vector3(0, 0, -sx4 * 34.0))
			PF.add_box(house, Vector3(0.42, 0.16, 0.14), trim, ridge + Vector3(sx4 * 0.78, 0.95, gz2), Vector3(0, 0, sx4 * 25.0))
			PF.add_sphere(house, 0.11, paint, ridge + Vector3(sx4 * 0.98, 0.98, gz2 + sz6 * 0.04), Vector3(1, 1, 0.8), 6)
		# Bargeboards along the gable edges.
		for sx5: float in [-1.0, 1.0]:
			var mid := ridge + Vector3(sx5 * cos(angle), -sin(angle), 0) * (slope_len * 0.5)
			PF.add_box(house, Vector3(slope_len, 0.24, 0.1), trim, Vector3(mid.x, mid.y + 0.12, gz2), Vector3(0, 0, rad_to_deg(-sx5 * angle)))

	if options.get("chimney", true):
		var chim_h := roof_h * 0.85
		var cx := half_w * rng.randf_range(-0.45, 0.45)
		var cz := half_d * (0.3 if rng.randf() < 0.5 else -0.3)
		var chim := Vector3(cx, top + chim_h * 0.5 + 0.35, cz)
		PF.add_box(house, Vector3(0.75, chim_h, 0.75), STONE_COLD_DARK, chim)
		for k3 in 3:
			PF.add_box(house, Vector3(0.79, 0.06, 0.79), STONE_COLD.darkened(0.1), chim + Vector3(0, -chim_h * 0.5 + 0.4 + k3 * 0.45, 0))
		PF.add_box(house, Vector3(0.92, 0.14, 0.92), STONE_COLD_DARK.darkened(0.1), chim + Vector3(0, chim_h * 0.5, 0))
		PF.add_sphere(house, 0.45, SNOW, chim + Vector3(0, chim_h * 0.5 + 0.1, 0), Vector3(1.05, 0.3, 1.05), 7)
		house.add_child(PF.create_chimney_smoke(chim + Vector3(0, chim_h * 0.5 + 0.3, 0)))

	# Door: carved frame, plank door with iron bands, stone steps and a porch.
	var front := half_d + log_r + 0.02
	PF.add_box(house, Vector3(1.6, 2.4, 0.16), trim, Vector3(0, base_h + 1.15, front))
	PF.add_box(house, Vector3(1.2, 2.08, 0.12), Color("5e4029"), Vector3(0, base_h + 1.04, front + 0.06))
	for px: float in [-0.3, 0.0, 0.3]:
		PF.add_box(house, Vector3(0.02, 2.0, 0.13), Color("3e2a1b"), Vector3(px + 0.15, base_h + 1.04, front + 0.07))
	for y2: float in [0.45, 1.6]:
		PF.add_box(house, Vector3(1.22, 0.08, 0.14), IRON, Vector3(0, base_h + y2, front + 0.08))
	PF.add_cylinder(house, 0.09, 0.09, 0.03, GOLD, Vector3(0.38, base_h + 1.0, front + 0.15), 8, Vector3(90, 0, 0))
	PF.add_box(house, Vector3(0.38, 0.16, 0.12), paint, Vector3(0, base_h + 2.25, front + 0.1))
	PF.add_box(house, Vector3(2.0, 0.22, 0.8), STONE_COLD_DARK, Vector3(0, 0.11, front + 0.45))
	PF.add_box(house, Vector3(1.6, 0.18, 0.4), STONE_COLD, Vector3(0, base_h - 0.05, front + 0.2))
	# Porch: two carved posts and a small snowy roof over the door.
	var porch_z := front + 0.95
	var porch_y := base_h + 2.55
	for sx6: float in [-1.0, 1.0]:
		PF.add_box(house, Vector3(0.16, porch_y, 0.16), trim, Vector3(sx6 * 1.05, porch_y * 0.5, porch_z))
		PF.add_box(house, Vector3(0.1, 0.6, 0.1), trim, Vector3(sx6 * 1.05, porch_y - 0.3, porch_z - 0.45), Vector3(-45, 0, 0))
		PF.add_box(house, Vector3(0.2, 0.06, 0.2), paint, Vector3(sx6 * 1.05, 1.0, porch_z))
	for sx7: float in [-1.0, 1.0]:
		var rot2 := Vector3(0, 0, -sx7 * 30.0)
		var pc := Vector3(sx7 * 0.62, porch_y + 0.32, front + 0.45)
		PF.add_box(house, Vector3(1.45, 0.1, 1.25), roof, pc, rot2)
		PF.add_box(house, Vector3(1.3, 0.14, 1.32), SNOW, pc + Vector3(sx7 * 0.06, 0.11, 0), rot2)
	for k4 in 4:
		PF.add_cylinder(house, 0.04, 0.0, 0.25 + 0.1 * float(k4 % 2), ICE, Vector3(-1.2 + k4 * 0.8, porch_y - 0.05, porch_z + 0.25), 4)
	# A lantern hanging under the porch.
	PF.add_box(house, Vector3(0.03, 0.3, 0.03), IRON, Vector3(0.7, porch_y - 0.15, porch_z - 0.1))
	PF.add_box(house, Vector3(0.2, 0.26, 0.2), IRON, Vector3(0.7, porch_y - 0.42, porch_z - 0.1))
	PF.add_box(house, Vector3(0.14, 0.18, 0.22), FLAME, Vector3(0.7, porch_y - 0.42, porch_z - 0.1), Vector3.ZERO, 2.2)

	# Windows: deep frames, cross bars, painted shutters and snowy sills.
	var win_y := base_h + 1.45
	var spots: Array = []
	var per_side := int((half_w - 1.2) / 1.6)
	for k5 in per_side:
		var wx := 1.6 + k5 * 1.7
		if wx < half_w - 0.6:
			spots.append([Vector3(wx, win_y, front - 0.02), 0.0])
			spots.append([Vector3(-wx, win_y, front - 0.02), 0.0])
	var back_n := maxi(1, int(width / 3.2))
	for k6 in back_n:
		var bx2 := -half_w + width * (float(k6) + 0.5) / float(back_n)
		spots.append([Vector3(bx2, win_y, -front + 0.02), 180.0])
	var side_n := maxi(1, int(depth / 3.0))
	for k7 in side_n:
		var sz7 := -half_d + depth * (float(k7) + 0.5) / float(side_n)
		spots.append([Vector3(half_w + log_r, win_y, sz7), 90.0])
		spots.append([Vector3(-half_w - log_r, win_y, sz7), -90.0])
	for s: Array in spots:
		_nordic_window(house, s[0], s[1], trim, paint, glass, glow if rng.randf() < 0.85 else 0.0)

	# Snow drifts against the walls and on the corners of the plinth.
	for k8 in int((width + depth) * 0.45):
		var t := rng.randf()
		var dp := Vector3.ZERO
		if t < 0.35:
			dp = Vector3(rng.randf_range(-half_w, half_w), 0, -half_d - 0.35)
		elif t < 0.65:
			dp = Vector3((half_w + 0.35) * (1.0 if rng.randf() < 0.5 else -1.0), 0, rng.randf_range(-half_d, half_d))
		else:
			var fx := rng.randf_range(1.6, half_w + 0.2) * (1.0 if rng.randf() < 0.5 else -1.0)
			dp = Vector3(fx, 0, half_d + 0.4)
		var dr := rng.randf_range(0.4, 0.8)
		PF.add_sphere(house, dr, SNOW if k8 % 3 else SNOW_SHADE, dp, Vector3(1.4, 0.45, 1.0), 6)

	# A woodpile against one side wall.
	var wp_side := 1.0 if rng.randf() < 0.5 else -1.0
	var wp_x := wp_side * (half_w + 0.55)
	for row4 in 3:
		for k9 in 5 - row4:
			var lz2 := -0.9 + k9 * 0.36 + row4 * 0.18
			PF.add_cylinder(house, 0.16, 0.16, 0.7, wood.lightened(0.1).darkened(0.08 * float((k9 + row4) % 3)),
				Vector3(wp_x, 0.17 + row4 * 0.3, lz2), 6, Vector3(0, 0, 90))
	PF.add_box(house, Vector3(0.9, 0.12, 1.9), SNOW, Vector3(wp_x, 1.0, -0.2))

	# Shield and banner decorations.
	var banner: Color = options.get("banner", Color(0, 0, 0, 0))
	if banner.a > 0.0:
		for sx8: float in [-1.0, 1.0]:
			var bxp := sx8 * (half_w - 0.55)
			PF.add_box(house, Vector3(0.75, 0.08, 0.08), trim, Vector3(bxp, base_h + 2.45, front + 0.08))
			PF.add_box(house, Vector3(0.6, 1.5, 0.05), banner, Vector3(bxp, base_h + 1.65, front + 0.08))
			PF.add_prism(house, Vector3(0.6, 0.3, 0.05), banner, Vector3(bxp, base_h + 0.75, front + 0.08), Vector3(0, 0, 180))
			PF.add_box(house, Vector3(0.24, 0.24, 0.06), GOLD, Vector3(bxp, base_h + 1.85, front + 0.12), Vector3(0, 0, 45))

	var sign_text: String = options.get("sign_text", "")
	var sign_icon: String = options.get("sign_icon", "")
	if sign_text != "":
		var arm_y := base_h + 2.75
		var sx9 := half_w - 0.8
		PF.add_box(house, Vector3(0.1, 0.1, 1.3), IRON, Vector3(sx9, arm_y, front + 0.6))
		PF.add_box(house, Vector3(0.06, 0.55, 0.06), IRON, Vector3(sx9, arm_y - 0.22, front + 0.2), Vector3(-45, 0, 0))
		var board := Vector3(sx9, arm_y - 0.55, front + 1.05)
		PF.add_box(house, Vector3(2.0, 0.8, 0.1), trim, board)
		PF.add_box(house, Vector3(1.86, 0.66, 0.12), Color("9a7448"), board)
		PF.add_box(house, Vector3(2.05, 0.12, 0.16), SNOW, board + Vector3(0, 0.44, 0))
		if sign_icon != "":
			HB.create_icon(house, sign_icon, board + Vector3(-0.68, 0.0, 0.08), 0.9)
		var label := Label3D.new()
		label.text = sign_text
		label.font_size = 40
		label.pixel_size = 0.0055
		label.outline_size = 8
		label.modulate = Color("2a1a0e")
		label.outline_modulate = Color("f0dcb0")
		label.position = board + Vector3(0.18 if sign_icon != "" else 0.0, 0, 0.08)
		label.width = 250 if sign_icon != "" else 310
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		house.add_child(label)

	var total_h := top + roof_h
	PF.add_box_collider(house, Vector3(width + 0.6, total_h, depth + 0.6), Vector3(0, total_h * 0.5, 0))
	return house


## Small deep-set window facing local +Z turned by `rot_y`: thick frame,
## cross bars, painted shutters and a sill with snow on it.
static func _nordic_window(house: Node3D, at: Vector3, rot_y: float, trim: Color, paint: Color, glass: Color, glow: float) -> void:
	var w := Node3D.new()
	w.position = at
	w.rotation_degrees.y = rot_y
	house.add_child(w)
	PF.add_box(w, Vector3(0.95, 0.95, 0.14), trim, Vector3(0, 0, 0.04))
	PF.add_box(w, Vector3(0.7, 0.72, 0.1), glass if glow > 0.0 else Color("34404c"), Vector3(0, 0, 0.08), Vector3.ZERO, glow)
	PF.add_box(w, Vector3(0.06, 0.74, 0.14), trim, Vector3(0, 0, 0.1))
	PF.add_box(w, Vector3(0.72, 0.06, 0.14), trim, Vector3(0, 0.04, 0.1))
	for sx: float in [-1.0, 1.0]:
		PF.add_box(w, Vector3(0.36, 0.86, 0.05), paint, Vector3(sx * 0.68, 0, 0.1), Vector3(0, sx * -18.0, 0))
		PF.add_box(w, Vector3(0.3, 0.05, 0.06), paint.lightened(0.25), Vector3(sx * 0.68, 0.0, 0.13), Vector3(0, sx * -18.0, 0))
	PF.add_box(w, Vector3(1.1, 0.09, 0.26), trim, Vector3(0, -0.5, 0.12))
	PF.add_box(w, Vector3(1.0, 0.1, 0.24), SNOW, Vector3(0, -0.42, 0.14))
	PF.add_box(w, Vector3(1.05, 0.12, 0.2), trim.darkened(0.1), Vector3(0, 0.52, 0.1))
	PF.add_box(w, Vector3(1.0, 0.08, 0.22), SNOW, Vector3(0, 0.62, 0.11))


## Phase 9: stone city wall along local X (centred). Hewn blocks standing
## out of the faces, a snow cap with a rounded rim and icicles, and on tall
## walls crenellations, buttresses and hanging shields on the town side
## (local +Z).
static func create_wall(length: float, height: float, thickness: float = 0.9) -> Node3D:
	var wall := Node3D.new()
	wall.name = "Wall"
	var rng := RandomNumberGenerator.new()
	rng.seed = int(length * 97.0 + height * 13.0)
	PF.add_box(wall, Vector3(length, height, thickness), STONE_COLD.darkened(0.08), Vector3(0, height * 0.5, 0))
	PF.add_box(wall, Vector3(length + 0.1, 0.3, thickness + 0.25), STONE_COLD_DARK, Vector3(0, 0.15, 0))
	# Hewn blocks on both faces (staggered courses, some missing).
	var course := 0.42
	var rows := int(height / course)
	for row in rows:
		var y := 0.3 + course * (row + 0.5)
		if y > height - 0.1:
			break
		for sz: float in [-1.0, 1.0]:
			var x := -length * 0.5 + (0.0 if row % 2 == 0 else 0.35)
			while x < length * 0.5 - 0.2:
				var bl := rng.randf_range(0.55, 0.95)
				if rng.randf() < 0.7:
					var c := STONE_COLD.darkened(rng.randf_range(-0.06, 0.14))
					PF.add_box(wall, Vector3(minf(bl, length * 0.5 - x) - 0.05, course - 0.05, 0.08), c,
						Vector3(x + minf(bl, length * 0.5 - x) * 0.5, y, sz * (thickness * 0.5 + 0.03)))
				x += bl
	# Snow cap with a soft rounded rim and a few icicles on both faces.
	PF.add_box(wall, Vector3(length + 0.05, 0.2, thickness + 0.2), SNOW, Vector3(0, height + 0.1, 0))
	for sz2: float in [-1.0, 1.0]:
		PF.add_cylinder(wall, 0.12, 0.12, length + 0.05, SNOW_SHADE.lightened(0.3), Vector3(0, height + 0.06, sz2 * (thickness * 0.5 + 0.08)), 6, Vector3(0, 0, 90))
		for k in int(length / 1.1):
			if rng.randf() < 0.45:
				var il := rng.randf_range(0.15, 0.45)
				PF.add_cylinder(wall, 0.04, 0.0, il, ICE, Vector3(-length * 0.5 + 0.5 + k * 1.1, height - il * 0.5, sz2 * (thickness * 0.5 + 0.12)), 4)
	if height > 2.0:
		var n := int(length / 1.4)
		for i in n:
			var x2 := -length * 0.5 + 0.7 + i * 1.4
			PF.add_box(wall, Vector3(0.7, 0.55, thickness), STONE_COLD, Vector3(x2, height + 0.27, 0))
			PF.add_box(wall, Vector3(0.78, 0.14, thickness + 0.08), SNOW, Vector3(x2, height + 0.61, 0))
		# Buttresses and hanging shields on the town side.
		var bn := int(length / 6.0)
		for b in bn:
			var bx := -length * 0.5 + 3.0 + b * 6.0
			PF.add_box(wall, Vector3(0.8, height * 0.75, 0.6), STONE_COLD.darkened(0.05), Vector3(bx, height * 0.375, thickness * 0.5 + 0.3))
			PF.add_prism(wall, Vector3(0.8, 0.6, 0.6), STONE_COLD.darkened(0.05), Vector3(bx, height * 0.75 + 0.3, thickness * 0.5 + 0.3))
			PF.add_box(wall, Vector3(0.84, 0.12, 0.66), SNOW, Vector3(bx, height * 0.75 + 0.1, thickness * 0.5 + 0.32))
			var sx := bx + 3.0
			if sx < length * 0.5 - 1.0:
				var col: Color = [Color("2f5a8a"), Color("8a2f2f"), Color("c9a24a"), Color("3f6e4c")][(b + int(length)) % 4]
				PF.add_cylinder(wall, 0.42, 0.42, 0.08, col, Vector3(sx, height * 0.6, thickness * 0.5 + 0.06), 10, Vector3(90, 0, 0))
				PF.add_cylinder(wall, 0.44, 0.44, 0.05, IRON, Vector3(sx, height * 0.6, thickness * 0.5 + 0.04), 10, Vector3(90, 0, 0))
				PF.add_sphere(wall, 0.1, GOLD, Vector3(sx, height * 0.6, thickness * 0.5 + 0.12), Vector3(1, 1, 0.6), 6)
	PF.add_box_collider(wall, Vector3(length, maxf(height, 2.0), thickness), Vector3(0, maxf(height, 2.0) * 0.5, 0))
	return wall


## Stone tower block with hewn blocks and corner quoins (centre at x).
static func _tower(gate: Node3D, rng: RandomNumberGenerator, at: Vector3, w: float, h: float) -> void:
	PF.add_box(gate, Vector3(w, h, w), STONE_COLD.darkened(0.06), at + Vector3(0, h * 0.5, 0))
	PF.add_box(gate, Vector3(w + 0.35, 0.45, w + 0.35), STONE_COLD_DARK, at + Vector3(0, 0.22, 0))
	var rows := int(h / 0.45)
	for row in rows:
		var y := 0.45 + row * 0.45 + 0.2
		if y > h - 0.2:
			break
		for side in 4:
			if rng.randf() < 0.35:
				continue
			var off := rng.randf_range(-w * 0.3, w * 0.3)
			var bl := rng.randf_range(0.5, 0.9)
			var c := STONE_COLD.darkened(rng.randf_range(-0.06, 0.14))
			match side:
				0: PF.add_box(gate, Vector3(bl, 0.4, 0.08), c, at + Vector3(off, y, w * 0.5 + 0.03))
				1: PF.add_box(gate, Vector3(bl, 0.4, 0.08), c, at + Vector3(off, y, -w * 0.5 - 0.03))
				2: PF.add_box(gate, Vector3(0.08, 0.4, bl), c, at + Vector3(w * 0.5 + 0.03, y, off))
				3: PF.add_box(gate, Vector3(0.08, 0.4, bl), c, at + Vector3(-w * 0.5 - 0.03, y, off))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var big := row % 2 == 0
				PF.add_box(gate, Vector3(0.5 if big else 0.3, 0.4, 0.3 if big else 0.5), STONE_COLD.lightened(0.06),
					at + Vector3(sx * (w * 0.5 + 0.02), y, sz * (w * 0.5 + 0.02)))


## City gate: two stone towers with a timber upper storey under snowy
## pyramid roofs, a carved gate beam with dragon heads, open iron-banded
## doors, torches and banners. The opening (along local X) is `opening`
## metres wide.
static func create_city_gate(title: String, opening: float = 4.6, low: bool = false) -> Node3D:
	if low:
		return _create_low_gate(title, opening)
	var gate := Node3D.new()
	gate.name = "CityGate"
	var rng := RandomNumberGenerator.new()
	rng.seed = title.hash()
	var tx := opening * 0.5 + 1.0
	var wood := Color("6c4a30")
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * tx, 0, 0)
		_tower(gate, rng, c, 2.0, 4.4)
		# Timber upper storey: logs round the top, overhanging a little.
		for i in 3:
			var y := 4.55 + i * 0.3
			for sz: float in [-1.0, 1.0]:
				PF.add_cylinder(gate, 0.15, 0.15, 2.6, wood.darkened(0.05 * float(i % 2)), c + Vector3(0, y, sz * 1.15), 6, Vector3(0, 0, 90))
			for sx2: float in [-1.0, 1.0]:
				PF.add_cylinder(gate, 0.15, 0.15, 2.6, wood.darkened(0.08), c + Vector3(sx2 * 1.15, y + 0.15, 0), 6, Vector3(90, 0, 0))
		PF.add_box(gate, Vector3(2.2, 0.9, 2.2), wood.darkened(0.3), c + Vector3(0, 4.85, 0))
		PF.add_box(gate, Vector3(0.45, 0.4, 0.08), Color("ffc86e"), c + Vector3(0, 4.9, 1.32), Vector3.ZERO, 1.4)
		# Snowy pyramid roof with a finial.
		PF.add_cylinder(gate, 0.0, 2.1, 1.8, Color("4a3428"), c + Vector3(0, 6.35, 0), 4, Vector3(0, 45, 0))
		PF.add_cylinder(gate, 0.0, 1.75, 1.5, SNOW, c + Vector3(0, 6.55, 0), 4, Vector3(0, 45, 0))
		PF.add_cylinder(gate, 0.04, 0.04, 0.7, IRON, c + Vector3(0, 7.55, 0), 4)
		PF.add_sphere(gate, 0.1, GOLD, c + Vector3(0, 7.9, 0), Vector3.ONE, 6)
		# Banner and torch on the town side.
		PF.add_box(gate, Vector3(1.0, 0.08, 0.1), wood, c + Vector3(0, 3.65, 1.1))
		PF.add_box(gate, Vector3(0.9, 2.2, 0.05), Color("2f5a8a"), c + Vector3(0, 2.5, 1.08))
		PF.add_prism(gate, Vector3(0.9, 0.35, 0.05), Color("2f5a8a"), c + Vector3(0, 1.22, 1.08), Vector3(0, 0, 180))
		PF.add_box(gate, Vector3(0.32, 0.32, 0.07), GOLD, c + Vector3(0, 2.8, 1.12), Vector3(0, 0, 45))
		var tz := sx * (opening * 0.5 - 0.1)
		PF.add_box(gate, Vector3(0.1, 0.6, 0.1), IRON, Vector3(tz, 2.6, 0.9))
		PF.add_cylinder(gate, 0.14, 0.08, 0.2, IRON, Vector3(tz, 2.95, 0.9), 6)
		var flame := PF.add_sphere(gate, 0.18, FLAME, Vector3(tz, 3.15, 0.9), Vector3(1, 1.6, 1), 6, 2.6)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# An open door leaf swung against the tower.
		var leaf := Vector3(sx * (opening * 0.5 - 0.05), 1.6, 0.75)
		PF.add_box(gate, Vector3(0.12, 3.1, 1.4), Color("5e4029"), leaf)
		for y2: float in [-1.0, 0.0, 1.0]:
			PF.add_box(gate, Vector3(0.14, 0.1, 1.42), IRON, leaf + Vector3(0, y2, 0))
		PF.add_box_collider(gate, Vector3(2.0, 5.0, 2.0), Vector3(sx * tx, 2.5, 0))
	# Gate beam with carved dragon heads and a snowy top.
	PF.add_box(gate, Vector3(opening + 1.2, 0.7, 1.2), TIMBER, Vector3(0, 3.9, 0))
	PF.add_box(gate, Vector3(opening + 0.6, 0.12, 1.25), Color("9a3a30"), Vector3(0, 3.65, 0))
	for k in int(opening / 0.6):
		PF.add_box(gate, Vector3(0.08, 0.3, 0.06), GOLD, Vector3(-opening * 0.5 + 0.3 + k * 0.6, 3.9, 0.62))
	PF.add_box(gate, Vector3(opening + 1.3, 0.22, 1.35), SNOW, Vector3(0, 4.35, 0))
	for sz3: float in [-1.0, 1.0]:
		PF.add_box(gate, Vector3(0.18, 0.18, 0.8), TIMBER, Vector3(0, 4.1, sz3 * 0.85), Vector3(sz3 * 20.0, 0, 0))
		PF.add_box(gate, Vector3(0.22, 0.3, 0.3), TIMBER, Vector3(0, 4.3, sz3 * 1.25), Vector3(sz3 * 30.0, 0, 0))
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
## with snow caps, carved wooden finials and fire baskets, so the way out is
## never hidden behind tall towers.
static func _create_low_gate(title: String, opening: float) -> Node3D:
	var gate := Node3D.new()
	gate.name = "LowGate"
	var rng := RandomNumberGenerator.new()
	rng.seed = int(opening * 31.0) + title.hash()
	var tx := opening * 0.5 + 0.6
	for sx: float in [-1.0, 1.0]:
		_tower(gate, rng, Vector3(sx * tx, 0, 0), 1.2, 1.6)
		PF.add_box(gate, Vector3(1.4, 0.16, 1.4), STONE_COLD_DARK, Vector3(sx * tx, 1.66, 0))
		PF.add_sphere(gate, 0.7, SNOW, Vector3(sx * tx, 1.74, 0), Vector3(1.05, 0.28, 1.05), 7)
		PF.add_cylinder(gate, 0.07, 0.07, 0.6, IRON, Vector3(sx * tx, 2.1, 0), 6)
		PF.add_cylinder(gate, 0.2, 0.1, 0.22, IRON, Vector3(sx * tx, 2.4, 0), 8)
		var flame := PF.add_sphere(gate, 0.18, FLAME, Vector3(sx * tx, 2.6, 0), Vector3(1, 1.6, 1), 6, 2.6)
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


## Plaza statue: a cloaked warrior with a horned helm, a braided beard, a
## raised axe and a painted round shield, on a stepped octagonal plinth with
## a band of softly glowing runes. Snow on the shoulders, helm and plinth.
static func create_statue() -> Node3D:
	var s := Node3D.new()
	s.name = "Statue"
	var stone := Color("a9b0ba")
	PF.add_cylinder(s, 2.3, 2.45, 0.3, STONE_COLD_DARK, Vector3(0, 0.15, 0), 8, Vector3(0, 22.5, 0))
	PF.add_cylinder(s, 1.95, 2.05, 0.3, STONE_COLD.darkened(0.08), Vector3(0, 0.45, 0), 8, Vector3(0, 22.5, 0))
	PF.add_cylinder(s, 1.5, 1.6, 1.0, STONE_COLD, Vector3(0, 1.1, 0), 8, Vector3(0, 22.5, 0))
	var runes := PF.add_cylinder(s, 1.56, 1.56, 0.07, Color("7fb8e0"), Vector3(0, 1.1, 0), 8, Vector3(0, 22.5, 0), 0.5)
	runes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PF.add_cylinder(s, 1.7, 1.65, 0.14, STONE_COLD.lightened(0.05), Vector3(0, 1.66, 0), 8, Vector3(0, 22.5, 0))
	PF.add_cylinder(s, 1.6, 1.7, 0.1, SNOW, Vector3(0, 1.77, 0), 8, Vector3(0, 22.5, 0))
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		PF.add_sphere(s, 0.5, SNOW, Vector3(cos(a) * 2.1, 0.32, sin(a) * 2.1), Vector3(1.4, 0.4, 1.0), 6)
	# Boots, legs and the hem of the tunic.
	for sx: float in [-1.0, 1.0]:
		PF.add_box(s, Vector3(0.48, 0.3, 0.7), stone.darkened(0.1), Vector3(sx * 0.32, 1.97, 0.08))
		PF.add_box(s, Vector3(0.42, 1.2, 0.46), stone, Vector3(sx * 0.32, 2.65, 0))
		PF.add_box(s, Vector3(0.46, 0.08, 0.5), stone.darkened(0.12), Vector3(sx * 0.32, 2.5, 0))
	PF.add_cylinder(s, 0.62, 0.72, 0.6, stone.darkened(0.04), Vector3(0, 3.4, 0), 8)
	# Body, belt, cloak and shoulders.
	PF.add_box(s, Vector3(1.15, 1.25, 0.72), stone, Vector3(0, 4.25, 0))
	PF.add_box(s, Vector3(1.2, 0.16, 0.76), stone.darkened(0.18), Vector3(0, 3.72, 0))
	PF.add_box(s, Vector3(0.26, 0.22, 0.06), GOLD.darkened(0.3), Vector3(0, 3.72, 0.4))
	PF.add_box(s, Vector3(1.4, 2.3, 0.2), stone.darkened(0.1), Vector3(0, 3.6, -0.46), Vector3(-6, 0, 0))
	PF.add_box(s, Vector3(1.6, 0.14, 0.3), stone.darkened(0.12), Vector3(0, 2.45, -0.62), Vector3(-6, 0, 0))
	for sx2: float in [-1.0, 1.0]:
		PF.add_sphere(s, 0.34, stone.lightened(0.04), Vector3(sx2 * 0.66, 4.8, 0), Vector3(1.1, 0.8, 1.1), 8)
		PF.add_sphere(s, 0.3, SNOW, Vector3(sx2 * 0.66, 5.02, -0.05), Vector3(1.1, 0.35, 1.1), 7)
	# Head: face, braided beard, horned helm with a nose guard.
	PF.add_sphere(s, 0.36, stone.lightened(0.06), Vector3(0, 5.3, 0.04), Vector3(0.95, 1.05, 1), 10)
	PF.add_box(s, Vector3(0.44, 0.5, 0.25), stone.darkened(0.06), Vector3(0, 5.0, 0.24))
	PF.add_box(s, Vector3(0.14, 0.4, 0.14), stone.darkened(0.06), Vector3(0, 4.62, 0.3))
	PF.add_sphere(s, 0.42, stone.darkened(0.1), Vector3(0, 5.48, 0), Vector3(1, 0.72, 1), 10)
	PF.add_box(s, Vector3(0.08, 0.32, 0.08), stone.darkened(0.1), Vector3(0, 5.3, 0.4))
	PF.add_sphere(s, 0.32, SNOW, Vector3(0, 5.72, 0), Vector3(1, 0.3, 1), 7)
	for sx3: float in [-1.0, 1.0]:
		PF.add_cylinder(s, 0.11, 0.14, 0.4, Color("e9e2d2"), Vector3(sx3 * 0.5, 5.6, 0), 6, Vector3(0, 0, -sx3 * 70.0))
		PF.add_cylinder(s, 0.0, 0.11, 0.45, Color("e9e2d2"), Vector3(sx3 * 0.72, 5.95, 0), 6, Vector3(0, 0, -sx3 * 15.0))
	# Right arm raising a bearded axe.
	PF.add_box(s, Vector3(0.32, 1.1, 0.32), stone, Vector3(0.82, 5.2, 0.1), Vector3(0, 0, -25))
	PF.add_sphere(s, 0.17, stone.lightened(0.05), Vector3(1.02, 5.75, 0.1), Vector3.ONE, 6)
	PF.add_cylinder(s, 0.06, 0.06, 2.4, Color("6c4a30").lightened(0.15), Vector3(1.1, 6.05, 0.1), 6, Vector3(0, 0, -10))
	PF.add_box(s, Vector3(0.1, 0.85, 0.55), stone.lightened(0.14), Vector3(1.25, 7.0, 0.32), Vector3(0, 0, -10))
	PF.add_prism(s, Vector3(0.1, 0.35, 0.55), stone.lightened(0.14), Vector3(1.2, 6.5, 0.32), Vector3(180, 0, -10))
	# Left arm with a painted round shield: boss, rim and quartered paint.
	PF.add_box(s, Vector3(0.3, 0.95, 0.3), stone, Vector3(-0.75, 4.25, 0.25), Vector3(20, 0, 15))
	var sc := Vector3(-0.92, 4.05, 0.55)
	PF.add_cylinder(s, 0.8, 0.8, 0.12, Color("8a4a3a"), sc, 14, Vector3(80, 0, 12))
	PF.add_cylinder(s, 0.82, 0.82, 0.08, IRON, sc + Vector3(0, 0, -0.03), 14, Vector3(80, 0, 12))
	for k2 in 2:
		PF.add_box(s, Vector3(1.5, 0.22, 0.03), Color("d8cfb8"), sc + Vector3(0, 0.0, 0.08), Vector3(80, 0, 12 + k2 * 90))
	PF.add_sphere(s, 0.18, GOLD, sc + Vector3(0.02, 0.0, 0.12), Vector3(1, 1, 0.6), 8)
	PF.add_cylinder_collider(s, 1.9, 3.0, Vector3(0, 1.5, 0))
	return s


## Takes the snow off a prop that stands indoors.
static func without_snow(prop: Node3D) -> Node3D:
	for child in prop.get_children():
		if child is MeshInstance3D:
			var mat := (child as MeshInstance3D).material_override as StandardMaterial3D
			if mat != null and (mat.albedo_color == SNOW or mat.albedo_color == SNOW_SHADE):
				prop.remove_child(child)
				child.queue_free()
	return prop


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


## Phase 9: Nordic market stall: a log frame with carved post tops, a
## striped canopy under thick snow with icicles, furs hanging at the side,
## a plank counter with baskets of goods, crates and a lantern.
static func create_stall(cloth: Color, goods: Array) -> Node3D:
	var stall := Node3D.new()
	stall.name = "MarketStall"
	var wood := Color("6c4a30")
	var light := Color("e8dcc0")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var ph := 2.45 if sz < 0 else 2.05
			PF.add_cylinder(stall, 0.09, 0.1, ph, wood, Vector3(sx * 1.3, ph * 0.5, sz * 0.65), 6)
			PF.add_sphere(stall, 0.12, wood.lightened(0.1), Vector3(sx * 1.3, ph + 0.05, sz * 0.65), Vector3(1, 1.3, 1), 6)
	# Counter of planks with a front panel in the stall's colour.
	for k in 4:
		PF.add_box(stall, Vector3(2.75, 0.05, 0.32), wood.lightened(0.12 + 0.04 * float(k % 2)), Vector3(0, 0.97, -0.45 + k * 0.32))
	PF.add_box(stall, Vector3(2.6, 0.85, 0.08), cloth, Vector3(0, 0.45, 0.62))
	PF.add_box(stall, Vector3(2.62, 0.1, 0.1), wood, Vector3(0, 0.88, 0.64))
	for x: float in [-0.9, 0.0, 0.9]:
		PF.add_box(stall, Vector3(0.36, 0.36, 0.04), light, Vector3(x, 0.47, 0.67), Vector3(0, 0, 45))
	# Striped canopy sloping to the front, snow on top, icicles at the edge.
	var stripes := 6
	for i in stripes:
		var x2 := -1.45 + (2.9 / stripes) * (i + 0.5)
		PF.add_box(stall, Vector3(2.9 / stripes, 0.06, 1.8), cloth if i % 2 == 0 else light, Vector3(x2, 2.3, 0.05), Vector3(13, 0, 0))
		PF.add_box(stall, Vector3(2.9 / stripes, 0.22, 0.05), light if i % 2 == 0 else cloth, Vector3(x2, 1.98, 0.93))
	PF.add_box(stall, Vector3(2.85, 0.16, 1.6), SNOW, Vector3(0, 2.43, 0.0), Vector3(13, 0, 0))
	PF.add_cylinder(stall, 0.1, 0.1, 2.85, SNOW, Vector3(0, 2.2, 0.83), 6, Vector3(0, 0, 90))
	for k2 in 5:
		PF.add_cylinder(stall, 0.035, 0.0, 0.18 + 0.1 * float(k2 % 2), ICE, Vector3(-1.2 + k2 * 0.6, 1.8, 0.95), 4)
	# Furs hanging on the side rail.
	PF.add_box(stall, Vector3(0.06, 0.06, 1.3), wood, Vector3(1.38, 1.8, 0))
	for k3 in 2:
		var fur: Color = [Color("8a6a4a"), Color("d8d2c4"), Color("5a4a3a")][(k3 + goods.size()) % 3]
		PF.add_box(stall, Vector3(0.05, 0.8, 0.45), fur, Vector3(1.42, 1.38, -0.3 + k3 * 0.55), Vector3(0, 0, 4))
	# Goods in baskets.
	for i in goods.size():
		var gx := -0.9 + i * 0.9
		PF.add_cylinder(stall, 0.32, 0.26, 0.2, Color("c49a5c"), Vector3(gx, 1.1, 0.05), 10)
		var col: Color = goods[i]
		for j in 5:
			PF.add_sphere(stall, 0.1, col.lightened(j * 0.03), Vector3(gx + (j % 3 - 1) * 0.14, 1.26 + (j / 3) * 0.08, (j % 2) * 0.1), Vector3.ONE, 6)
	# Crates behind, a lantern on the front post.
	PF.add_box(stall, Vector3(0.6, 0.5, 0.5), wood.lightened(0.15), Vector3(-0.8, 0.25, -1.0))
	PF.add_box(stall, Vector3(0.62, 0.08, 0.52), SNOW, Vector3(-0.8, 0.54, -1.0))
	PF.add_box(stall, Vector3(0.18, 0.24, 0.18), IRON, Vector3(-1.3, 1.75, 0.82))
	PF.add_box(stall, Vector3(0.12, 0.16, 0.2), FLAME, Vector3(-1.3, 1.75, 0.82), Vector3.ZERO, 2.2)
	PF.add_box_collider(stall, Vector3(2.9, 2.0, 1.6), Vector3(0, 1.0, 0))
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


## Phase 9: a wooden sled with curled runners and a bundle on it.
static func create_sled(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.name = "Sled"
	var wood := Color("7a5236")
	for sx: float in [-1.0, 1.0]:
		PF.add_box(n, Vector3(0.06, 0.06, 1.6), IRON, Vector3(sx * 0.32, 0.04, 0))
		PF.add_box(n, Vector3(0.06, 0.06, 0.35), IRON, Vector3(sx * 0.32, 0.15, 0.9), Vector3(-45, 0, 0))
		for z: float in [-0.5, 0.0, 0.5]:
			PF.add_box(n, Vector3(0.05, 0.22, 0.05), wood.darkened(0.2), Vector3(sx * 0.32, 0.16, z))
	for k in 6:
		PF.add_box(n, Vector3(0.78, 0.05, 0.22), wood.lightened(0.04 * float(k % 2)), Vector3(0, 0.29, -0.6 + k * 0.24))
	PF.add_box(n, Vector3(0.6, 0.35, 0.7), [Color("8a6a48"), Color("6e7a5a"), Color("8a4a3a")][rng.randi() % 3], Vector3(0, 0.48, -0.15))
	PF.add_box(n, Vector3(0.62, 0.08, 0.72), SNOW, Vector3(0, 0.68, -0.15))
	PF.add_box_collider(n, Vector3(0.9, 0.8, 1.8), Vector3(0, 0.4, 0))
	return n


## Phase 9: a snowman with a carrot nose, coal eyes and a scarf.
static func create_snowman(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.name = "Snowman"
	PF.add_sphere(n, 0.5, SNOW, Vector3(0, 0.42, 0), Vector3(1, 0.9, 1), 10)
	PF.add_sphere(n, 0.36, SNOW, Vector3(0, 1.05, 0), Vector3.ONE, 10)
	PF.add_sphere(n, 0.26, SNOW, Vector3(0, 1.55, 0), Vector3.ONE, 10)
	var scarf: Color = [Color("c0392b"), Color("2f6fb0"), Color("3f8a4c")][rng.randi() % 3]
	PF.add_cylinder(n, 0.27, 0.3, 0.12, scarf, Vector3(0, 1.32, 0), 10)
	PF.add_box(n, Vector3(0.12, 0.4, 0.05), scarf, Vector3(0.14, 1.12, 0.28), Vector3(0, 0, 12))
	PF.add_cylinder(n, 0.0, 0.05, 0.26, Color("f08a24"), Vector3(0, 1.56, 0.36), 6, Vector3(90, 0, 0))
	for sx: float in [-1.0, 1.0]:
		PF.add_sphere(n, 0.035, Color("1e1e22"), Vector3(sx * 0.09, 1.64, 0.23), Vector3.ONE, 5)
		PF.add_box(n, Vector3(0.5, 0.04, 0.04), TIMBER, Vector3(sx * 0.55, 1.15, 0), Vector3(0, 0, sx * 30.0))
	for k in 3:
		PF.add_sphere(n, 0.035, Color("1e1e22"), Vector3(0, 0.95 + k * 0.13, 0.34), Vector3.ONE, 5)
	PF.add_cylinder(n, 0.16, 0.16, 0.22, Color("2a2a30"), Vector3(0, 1.84, 0), 8)
	PF.add_cylinder(n, 0.24, 0.24, 0.03, Color("2a2a30"), Vector3(0, 1.74, 0), 8)
	PF.add_cylinder_collider(n, 0.45, 1.8, Vector3(0, 0.9, 0))
	return n
