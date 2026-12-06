extends RefCounted
## Phase 9: small furniture and decorations for the insides of houses and
## shops: shelves with goods, bookcases, chairs, stools, benches, rugs,
## candles, potted plants, pelts, antlers, bow racks, a writing desk, a star
## globe, chests, display tables and wall windows. Built like the other kits:
## origin on the floor, facing local +Z, plain parts merged later, colliders
## only on things big enough to bump into.

const PF := preload("res://scripts/world/prop_factory.gd")

const WOOD := Color("8a603c")
const WOOD_DARK := Color("5e4029")
const WOOD_LIGHT := Color("b08455")
const IRON := Color("3b3f46")
const BRASS := Color("c9a24a")
const CANDLE := Color("f2e6c8")
const FLAME := Color("ffcf6a")


## A tall wall shelf with three boards of goods (`goods`: "potions",
## "books", "jars", "cloth", "food", "tools").
static func shelf(rng: RandomNumberGenerator, goods: String, width: float = 1.8) -> Node3D:
	var n := Node3D.new()
	n.name = "Shelf"
	var wood := WOOD.darkened(rng.randf_range(0.0, 0.15))
	for sx: float in [-1.0, 1.0]:
		PF.add_box(n, Vector3(0.08, 2.2, 0.42), wood, Vector3(sx * width * 0.5, 1.1, 0))
	PF.add_box(n, Vector3(width, 2.2, 0.04), wood.darkened(0.2), Vector3(0, 1.1, -0.19))
	for b in 4:
		var y := 0.12 + b * 0.68
		PF.add_box(n, Vector3(width, 0.05, 0.42), wood.lightened(0.05), Vector3(0, y, 0))
		if b == 3:
			break
		var x := -width * 0.5 + 0.12
		while x < width * 0.5 - 0.12:
			var step := _shelf_item(n, rng, goods, Vector3(x, y + 0.03, 0.02))
			x += step
	PF.add_box_collider(n, Vector3(width + 0.1, 2.0, 0.5), Vector3(0, 1.0, 0))
	return n


static func _shelf_item(n: Node3D, rng: RandomNumberGenerator, goods: String, at: Vector3) -> float:
	match goods:
		"potions":
			var col: Color = [Color("e2433b"), Color("3b7be2"), Color("6dff8a"), Color("b36bff"), Color("ffcf3a")][rng.randi() % 5]
			var h := rng.randf_range(0.18, 0.3)
			PF.add_cylinder(n, 0.06, 0.07, h, col, at + Vector3(0, h * 0.5, 0), 6, Vector3.ZERO, 0.35)
			PF.add_cylinder(n, 0.025, 0.025, 0.06, Color("7a4a2a"), at + Vector3(0, h + 0.03, 0), 5)
			return rng.randf_range(0.14, 0.22)
		"books":
			var w := rng.randf_range(0.05, 0.09)
			var bh := rng.randf_range(0.24, 0.36)
			var col2: Color = [Color("7a2f2f"), Color("2f4a7a"), Color("3f6a3a"), Color("6a4a2a"), Color("5a3a6a"), Color("8a7040")][rng.randi() % 6]
			PF.add_box(n, Vector3(w, bh, 0.26), col2, at + Vector3(0, bh * 0.5, 0), Vector3(0, 0, rng.randf_range(-4, 4) if rng.randf() < 0.85 else 18))
			return w + 0.01
		"jars":
			var r := rng.randf_range(0.07, 0.1)
			PF.add_cylinder(n, r, r, r * 2.2, [Color("c9b48a"), Color("8aa0a8"), Color("a87a5a")][rng.randi() % 3], at + Vector3(0, r * 1.1, 0), 7)
			PF.add_cylinder(n, r * 1.05, r * 1.05, 0.03, Color("6a4a2a"), at + Vector3(0, r * 2.2 + 0.01, 0), 7)
			return r * 2.0 + 0.06
		"cloth":
			var col3: Color = [Color("c0392b"), Color("2f6fb0"), Color("e8dcc0"), Color("3f8a4c"), Color("8a6a48")][rng.randi() % 5]
			PF.add_box(n, Vector3(0.34, 0.1, 0.3), col3, at + Vector3(0, 0.05, 0))
			PF.add_box(n, Vector3(0.32, 0.1, 0.28), col3.darkened(0.15), at + Vector3(0, 0.15, 0))
			return 0.4
		"food":
			if rng.randf() < 0.5:
				PF.add_sphere(n, 0.12, Color("c9873a"), at + Vector3(0, 0.08, 0), Vector3(1.4, 0.7, 1), 7)
			else:
				PF.add_cylinder(n, 0.13, 0.13, 0.1, Color("e8c860"), at + Vector3(0, 0.05, 0), 8)
			return 0.32
		_:
			PF.add_box(n, Vector3(0.05, 0.28, 0.05), WOOD_LIGHT, at + Vector3(0, 0.14, 0), Vector3(0, 0, rng.randf_range(-20, 20)))
			PF.add_box(n, Vector3(0.16, 0.07, 0.06), IRON, at + Vector3(0.02, 0.28, 0))
			return 0.25


## A simple chair (back towards local -Z).
static func chair(color: Color = WOOD) -> Node3D:
	var n := Node3D.new()
	n.name = "Chair"
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			PF.add_box(n, Vector3(0.06, 0.45, 0.06), color.darkened(0.15), Vector3(sx * 0.2, 0.22, sz * 0.2))
	PF.add_box(n, Vector3(0.5, 0.06, 0.5), color, Vector3(0, 0.47, 0))
	PF.add_box(n, Vector3(0.5, 0.5, 0.05), color, Vector3(0, 0.75, -0.22))
	return n


static func stool(color: Color = WOOD) -> Node3D:
	var n := Node3D.new()
	n.name = "Stool"
	PF.add_cylinder(n, 0.2, 0.2, 0.06, color, Vector3(0, 0.46, 0), 8)
	for i in 3:
		var a := i * TAU / 3.0
		PF.add_box(n, Vector3(0.05, 0.45, 0.05), color.darkened(0.2), Vector3(cos(a) * 0.12, 0.22, sin(a) * 0.12))
	return n


## A small round or square table with things on it (`things`: "tea",
## "food", "candle", "cards", "mugs").
static func table(rng: RandomNumberGenerator, things: String, round_top: bool = true) -> Node3D:
	var n := Node3D.new()
	n.name = "Table"
	if round_top:
		PF.add_cylinder(n, 0.6, 0.6, 0.07, WOOD_LIGHT, Vector3(0, 0.76, 0), 12)
		PF.add_cylinder(n, 0.08, 0.12, 0.72, WOOD_DARK, Vector3(0, 0.38, 0), 6)
		PF.add_cylinder(n, 0.32, 0.32, 0.05, WOOD_DARK, Vector3(0, 0.03, 0), 8)
	else:
		PF.add_box(n, Vector3(1.3, 0.07, 0.85), WOOD_LIGHT, Vector3(0, 0.76, 0))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				PF.add_box(n, Vector3(0.07, 0.72, 0.07), WOOD_DARK, Vector3(sx * 0.55, 0.36, sz * 0.34))
	var top := 0.8
	match things:
		"tea":
			PF.add_cylinder(n, 0.1, 0.12, 0.16, Color("e8e0d0"), Vector3(0.1, top + 0.08, 0), 8)
			PF.add_box(n, Vector3(0.12, 0.04, 0.03), Color("e8e0d0"), Vector3(0.24, top + 0.12, 0))
			for k in 2:
				PF.add_cylinder(n, 0.05, 0.045, 0.08, Color("f2ead8"), Vector3(-0.2 + k * 0.1, top + 0.04, 0.25 - k * 0.45), 7)
		"food":
			PF.add_cylinder(n, 0.22, 0.2, 0.04, Color("d8cfb8"), Vector3(0, top + 0.02, 0), 10)
			PF.add_sphere(n, 0.13, Color("c9873a"), Vector3(0, top + 0.1, 0), Vector3(1.3, 0.7, 1), 7)
			PF.add_sphere(n, 0.06, Color("c0392b"), Vector3(0.3, top + 0.05, 0.15), Vector3.ONE, 6)
		"cards":
			for k2 in 5:
				PF.add_box(n, Vector3(0.1, 0.01, 0.14), Color("f2ead8"), Vector3(rng.randf_range(-0.3, 0.3), top + 0.01, rng.randf_range(-0.2, 0.2)), Vector3(0, rng.randf() * 180.0, 0))
			for k3 in 4:
				PF.add_cylinder(n, 0.035, 0.035, 0.015, BRASS, Vector3(0.25, top + 0.01 + k3 * 0.016, -0.2), 8)
		"mugs":
			for k4 in 3:
				var p := Vector3(cos(k4 * 2.1) * 0.3, top + 0.08, sin(k4 * 2.1) * 0.3)
				PF.add_cylinder(n, 0.07, 0.07, 0.16, Color("8a603c"), p, 7)
				PF.add_cylinder(n, 0.065, 0.065, 0.02, Color("fff6e0"), p + Vector3(0, 0.08, 0), 7)
		_:
			pass
	candle(n, Vector3(-0.25 if things != "" else 0.0, top, -0.1))
	PF.add_cylinder_collider(n, 0.6, 1.0, Vector3(0, 0.5, 0))
	return n


## A candle on a brass holder (the flame glows once merged).
static func candle(parent: Node3D, at: Vector3, tall: float = 0.18) -> void:
	PF.add_cylinder(parent, 0.07, 0.08, 0.03, BRASS, at + Vector3(0, 0.015, 0), 8)
	PF.add_cylinder(parent, 0.03, 0.03, tall, CANDLE, at + Vector3(0, 0.03 + tall * 0.5, 0), 6)
	var f := PF.add_sphere(parent, 0.03, FLAME, at + Vector3(0, 0.07 + tall, 0), Vector3(1, 1.8, 1), 5, 3.0)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A woven rug: a field, a border and a pattern of stripes or diamonds.
static func rug(size: Vector2, field: Color, border: Color, diamonds: bool = true) -> Node3D:
	var n := Node3D.new()
	n.name = "Rug"
	PF.add_box(n, Vector3(size.x, 0.02, size.y), border, Vector3(0, 0.03, 0))
	PF.add_box(n, Vector3(size.x - 0.3, 0.025, size.y - 0.3), field, Vector3(0, 0.035, 0))
	if diamonds:
		var count := maxi(1, int(size.x / 0.9))
		for i in count:
			var x := -size.x * 0.5 + (i + 0.5) * size.x / count
			PF.add_box(n, Vector3(0.4, 0.028, 0.4), border.lightened(0.15), Vector3(x, 0.04, 0), Vector3(0, 45, 0))
	else:
		for sz: float in [-1.0, 1.0]:
			PF.add_box(n, Vector3(size.x - 0.3, 0.03, 0.08), border.lightened(0.2), Vector3(0, 0.04, sz * (size.y * 0.5 - 0.35)))
	for sx: float in [-1.0, 1.0]:
		for k in int(size.y / 0.15):
			PF.add_box(n, Vector3(0.1, 0.015, 0.03), field.lightened(0.3), Vector3(sx * (size.x * 0.5 + 0.05), 0.025, -size.y * 0.5 + 0.08 + k * 0.15))
	return n


## An animal pelt lying flat (rug) or hanging on a wall (`hanging`).
static func pelt(color: Color, hanging: bool = false) -> Node3D:
	var n := Node3D.new()
	n.name = "Pelt"
	var rot := Vector3(90, 0, 0) if hanging else Vector3.ZERO
	var body := Node3D.new()
	body.rotation_degrees = rot
	n.add_child(body)
	PF.add_box(body, Vector3(1.0, 0.03, 1.4), color, Vector3(0, 0.03, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			PF.add_box(body, Vector3(0.4, 0.025, 0.2), color.darkened(0.1), Vector3(sx * 0.62, 0.03, sz * 0.5), Vector3(0, sx * sz * 25.0, 0))
	PF.add_sphere(body, 0.2, color.lightened(0.05), Vector3(0, 0.06, -0.78), Vector3(1, 0.4, 1.2), 6)
	PF.add_box(body, Vector3(0.12, 0.02, 0.4), color.darkened(0.15), Vector3(0, 0.03, 0.85))
	return n


## Antlers on a wooden plaque (for a wall, facing +Z).
static func antlers() -> Node3D:
	var n := Node3D.new()
	n.name = "Antlers"
	var bone := Color("e9e2d2")
	PF.add_box(n, Vector3(0.4, 0.5, 0.06), WOOD_DARK, Vector3(0, 0, 0.03))
	PF.add_sphere(n, 0.14, Color("8a6a4a"), Vector3(0, -0.02, 0.12), Vector3(0.9, 1.2, 1), 6)
	for sx: float in [-1.0, 1.0]:
		PF.add_box(n, Vector3(0.05, 0.55, 0.05), bone, Vector3(sx * 0.25, 0.25, 0.12), Vector3(0, 0, -sx * 40.0))
		PF.add_box(n, Vector3(0.04, 0.3, 0.04), bone, Vector3(sx * 0.42, 0.45, 0.12), Vector3(0, 0, sx * 10.0))
		PF.add_box(n, Vector3(0.04, 0.25, 0.04), bone, Vector3(sx * 0.3, 0.52, 0.12), Vector3(0, 0, -sx * 5.0))
	return n


## A rack of bows and a quiver on the wall (facing +Z).
static func bow_rack(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.name = "BowRack"
	PF.add_box(n, Vector3(1.6, 0.08, 0.12), WOOD_DARK, Vector3(0, 0.6, 0.06))
	PF.add_box(n, Vector3(1.6, 0.08, 0.12), WOOD_DARK, Vector3(0, -0.4, 0.06))
	for k in 3:
		var x := -0.5 + k * 0.5
		var col := WOOD.lightened(rng.randf_range(-0.1, 0.15))
		for s: float in [-1.0, 1.0]:
			PF.add_box(n, Vector3(0.05, 0.75, 0.05), col, Vector3(x + s * 0.06, s * 0.35, 0.14), Vector3(0, 0, s * 12.0))
		PF.add_box(n, Vector3(0.01, 1.4, 0.01), Color("e8dcc0"), Vector3(x - 0.08, 0, 0.14))
	PF.add_cylinder(n, 0.1, 0.08, 0.6, Color("7a4a2a"), Vector3(0.75, -0.1, 0.16), 7, Vector3(0, 0, -10))
	for k2 in 4:
		PF.add_box(n, Vector3(0.02, 0.2, 0.02), Color("e8e0d0"), Vector3(0.72 + k2 * 0.03, 0.3, 0.16), Vector3(0, 0, -10))
	return n


## A writing desk with an open book, scrolls, an inkwell and a candle.
static func desk(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.name = "Desk"
	PF.add_box(n, Vector3(1.6, 0.08, 0.8), WOOD_DARK.lightened(0.1), Vector3(0, 0.78, 0))
	for sx: float in [-1.0, 1.0]:
		PF.add_box(n, Vector3(0.4, 0.74, 0.74), WOOD_DARK, Vector3(sx * 0.58, 0.37, 0))
	PF.add_box(n, Vector3(0.5, 0.04, 0.36), Color("f2ead8"), Vector3(-0.1, 0.84, 0.05), Vector3(0, 8, 0))
	PF.add_box(n, Vector3(0.02, 0.05, 0.36), Color("6a3a2a"), Vector3(-0.1, 0.85, 0.05), Vector3(0, 8, 0))
	for k in 3:
		PF.add_cylinder(n, 0.04, 0.04, 0.4, Color("e8dcb8"), Vector3(0.45, 0.86 + k * 0.03, -0.2 + k * 0.08), 6, Vector3(0, 0, 90))
	PF.add_cylinder(n, 0.04, 0.05, 0.07, Color("1e1e22"), Vector3(0.3, 0.86, 0.22), 6)
	PF.add_box(n, Vector3(0.01, 0.25, 0.01), Color("f2ead8"), Vector3(0.32, 0.98, 0.22), Vector3(0, 0, -20))
	candle(n, Vector3(-0.6, 0.82, -0.2), 0.22)
	PF.add_box_collider(n, Vector3(1.6, 1.0, 0.8), Vector3(0, 0.5, 0))
	return n


## A star globe on a stand.
static func globe() -> Node3D:
	var n := Node3D.new()
	n.name = "Globe"
	PF.add_cylinder(n, 0.25, 0.3, 0.06, WOOD_DARK, Vector3(0, 0.03, 0), 8)
	PF.add_cylinder(n, 0.04, 0.05, 0.8, WOOD_DARK, Vector3(0, 0.45, 0), 6)
	PF.add_sphere(n, 0.32, Color("2f4a7a"), Vector3(0, 1.1, 0), Vector3.ONE, 10)
	PF.add_cylinder(n, 0.36, 0.36, 0.03, BRASS, Vector3(0, 1.1, 0), 12, Vector3(70, 0, 20))
	for k in 5:
		var a := k * 1.3
		PF.add_sphere(n, 0.03, Color("ffe9a0"), Vector3(cos(a) * 0.26, 1.1 + sin(a * 1.7) * 0.15, sin(a) * 0.26), Vector3.ONE, 4, 1.5)
	PF.add_cylinder_collider(n, 0.35, 1.4, Vector3(0, 0.7, 0))
	return n


## A wooden chest with iron bands.
static func chest(color: Color = WOOD) -> Node3D:
	var n := Node3D.new()
	n.name = "StorageChest"
	PF.add_box(n, Vector3(1.0, 0.5, 0.6), color, Vector3(0, 0.25, 0))
	PF.add_cylinder(n, 0.3, 0.3, 1.0, color.lightened(0.05), Vector3(0, 0.5, 0), 8, Vector3(0, 0, 90))
	for sx: float in [-0.35, 0.35]:
		PF.add_box(n, Vector3(0.06, 0.82, 0.64), IRON, Vector3(sx, 0.4, 0))
	PF.add_box(n, Vector3(0.12, 0.14, 0.04), BRASS, Vector3(0, 0.48, 0.31))
	PF.add_box_collider(n, Vector3(1.0, 0.8, 0.6), Vector3(0, 0.4, 0))
	return n


## A potted plant (Greenvale) with a few leaves.
static func plant(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.name = "Plant"
	PF.add_cylinder(n, 0.22, 0.16, 0.36, Color("b5653d"), Vector3(0, 0.18, 0), 8)
	PF.add_cylinder(n, 0.2, 0.2, 0.03, Color("4a3424"), Vector3(0, 0.35, 0), 8)
	for k in 7:
		var a := k * TAU / 7.0 + rng.randf() * 0.3
		var g := Color("4f8f36").lightened(rng.randf_range(-0.1, 0.15))
		PF.add_box(n, Vector3(0.1, 0.04, 0.38), g, Vector3(cos(a) * 0.16, 0.5 + rng.randf() * 0.15, sin(a) * 0.16), Vector3(-35, -rad_to_deg(a) + 90.0, 0))
	if rng.randf() < 0.5:
		PF.add_sphere(n, 0.06, Color("ff6f91"), Vector3(0, 0.66, 0), Vector3.ONE, 6)
	return n


## A display table with goods laid out for sale (`goods`: "weapons",
## "armour", "potions", "furs", "bread").
static func display_table(rng: RandomNumberGenerator, goods: String, cloth: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "DisplayTable"
	PF.add_box(n, Vector3(1.8, 0.08, 0.9), WOOD, Vector3(0, 0.8, 0))
	PF.add_box(n, Vector3(1.85, 0.3, 0.95), cloth, Vector3(0, 0.68, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			PF.add_box(n, Vector3(0.08, 0.76, 0.08), WOOD_DARK, Vector3(sx * 0.8, 0.38, sz * 0.38))
	var top := 0.84
	match goods:
		"weapons":
			for k in 3:
				var x := -0.55 + k * 0.55
				PF.add_box(n, Vector3(0.08, 0.02, 0.7), Color("c4ccd6"), Vector3(x, top + 0.01, 0.0), Vector3(0, 10 - k * 10, 0))
				PF.add_box(n, Vector3(0.24, 0.04, 0.05), BRASS, Vector3(x, top + 0.03, 0.28))
		"armour":
			PF.add_sphere(n, 0.2, Color("aab4c0"), Vector3(-0.5, top + 0.12, 0), Vector3(1, 0.9, 1), 8)
			PF.add_box(n, Vector3(0.6, 0.12, 0.5), Color("8a6a48"), Vector3(0.3, top + 0.06, 0))
			PF.add_box(n, Vector3(0.5, 0.06, 0.4), Color("aab4c0"), Vector3(0.3, top + 0.15, 0))
		"potions":
			for k2 in 7:
				var col: Color = [Color("e2433b"), Color("3b7be2"), Color("6dff8a"), Color("b36bff")][k2 % 4]
				PF.add_cylinder(n, 0.06, 0.07, 0.22, col, Vector3(-0.7 + k2 * 0.23, top + 0.11, rng.randf_range(-0.2, 0.2)), 6, Vector3.ZERO, 0.4)
		"furs":
			for k3 in 3:
				PF.add_box(n, Vector3(1.5, 0.06, 0.75), [Color("8a6a4a"), Color("d8d2c4"), Color("5a4a3a")][k3], Vector3(0, top + 0.03 + k3 * 0.06, 0), Vector3(0, k3 * 8.0, 0))
		_:
			for k4 in 6:
				PF.add_sphere(n, 0.12, Color("c9873a").lightened(rng.randf_range(-0.1, 0.1)), Vector3(-0.6 + k4 * 0.24, top + 0.07, rng.randf_range(-0.2, 0.2)), Vector3(1.4, 0.7, 1), 7)
	PF.add_box_collider(n, Vector3(1.9, 1.0, 1.0), Vector3(0, 0.5, 0))
	return n


## Sacks of grain or herbs leaning together.
static func sacks(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.name = "Sacks"
	for k in 3:
		var c := Color("c9b48a").darkened(rng.randf_range(0.0, 0.15))
		var p := Vector3(-0.3 + k * 0.32, 0.3, rng.randf_range(-0.12, 0.12))
		PF.add_sphere(n, 0.28, c, p, Vector3(1, 1.25, 0.9), 7)
		PF.add_cylinder(n, 0.08, 0.12, 0.14, c.darkened(0.1), p + Vector3(0, 0.38, 0), 6)
	PF.add_cylinder_collider(n, 0.55, 0.8, Vector3(0, 0.4, 0))
	return n


## Hanging bunches of drying herbs (or sausages) along a beam (local X).
static func hanging_bunches(rng: RandomNumberGenerator, length: float, colors: Array) -> Node3D:
	var n := Node3D.new()
	n.name = "Hanging"
	PF.add_box(n, Vector3(length, 0.12, 0.12), WOOD_DARK, Vector3(0, 0, 0))
	var count := int(length / 0.35)
	for k in count:
		var x := -length * 0.5 + 0.2 + k * 0.35
		var col: Color = colors[rng.randi() % colors.size()]
		PF.add_box(n, Vector3(0.01, 0.2, 0.01), Color("c9b48a"), Vector3(x, -0.1, 0))
		PF.add_cylinder(n, 0.08, 0.02, 0.35, col, Vector3(x, -0.38, 0), 5, Vector3(180, 0, 0))
	return n
