extends RefCounted
## Phase 9: the props that make Greenvale feel lived in. Shop displays that
## show what is sold (weapons, armour, potions, the smithy), the inn's
## outdoor seating, picket fences, woodpiles, carts, sacks, hay, flower beds,
## a creek with a little bridge and a nicer lantern. Built like
## prop_factory.gd: origin on the ground, colliders on the world layer,
## plain parts merged later; glowing parts glow through the merged mesh.

const PF := preload("res://scripts/world/prop_factory.gd")
const HB := preload("res://scripts/world/house_builder.gd")

const STEEL := Color("c4ccd6")
const STEEL_DARK := Color("8a939e")
const LEATHER := Color("7a4a2a")
const IRON := Color("2f2c30")
const GOLD := Color("e3b44c")


# -----------------------------------------------------------------------------
# Small weapons and armour pieces (used by the displays)
# -----------------------------------------------------------------------------

static func sword(parent: Node3D, at: Vector3, rot: Vector3, length: float = 0.9) -> void:
	var s := Node3D.new()
	s.position = at
	s.rotation_degrees = rot
	parent.add_child(s)
	PF.add_box(s, Vector3(0.07, length, 0.02), STEEL, Vector3(0, length * 0.5 + 0.18, 0))
	PF.add_box(s, Vector3(0.3, 0.05, 0.06), GOLD, Vector3(0, 0.17, 0))
	PF.add_box(s, Vector3(0.05, 0.16, 0.05), LEATHER, Vector3(0, 0.07, 0))
	PF.add_sphere(s, 0.04, GOLD, Vector3(0, -0.02, 0), Vector3.ONE, 5)


static func axe(parent: Node3D, at: Vector3, rot: Vector3) -> void:
	var s := Node3D.new()
	s.position = at
	s.rotation_degrees = rot
	parent.add_child(s)
	PF.add_box(s, Vector3(0.05, 0.9, 0.05), PF.WOOD, Vector3(0, 0.45, 0))
	PF.add_box(s, Vector3(0.26, 0.2, 0.03), STEEL_DARK, Vector3(0.12, 0.78, 0))
	PF.add_box(s, Vector3(0.05, 0.28, 0.035), STEEL, Vector3(0.25, 0.78, 0))


static func shield(parent: Node3D, at: Vector3, rot: Vector3, color: Color, round_shield: bool = true) -> void:
	var s := Node3D.new()
	s.position = at
	s.rotation_degrees = rot
	parent.add_child(s)
	if round_shield:
		PF.add_cylinder(s, 0.34, 0.34, 0.05, color, Vector3.ZERO, 10, Vector3(90, 0, 0))
		PF.add_cylinder(s, 0.36, 0.36, 0.03, STEEL_DARK, Vector3(0, 0, -0.01), 10, Vector3(90, 0, 0))
		PF.add_sphere(s, 0.08, STEEL, Vector3(0, 0, 0.03), Vector3(1, 1, 0.6), 6)
	else:
		PF.add_box(s, Vector3(0.5, 0.42, 0.05), color, Vector3(0, 0.08, 0))
		PF.add_box(s, Vector3(0.35, 0.35, 0.05), color, Vector3(0, -0.14, 0), Vector3(0, 0, 45))
		PF.add_box(s, Vector3(0.07, 0.6, 0.06), GOLD, Vector3(0, -0.02, 0.01))
		PF.add_box(s, Vector3(0.44, 0.07, 0.06), GOLD, Vector3(0, 0.12, 0.01))


static func helmet(parent: Node3D, at: Vector3, metal: Color = STEEL) -> void:
	PF.add_sphere(parent, 0.17, metal, at, Vector3(1, 0.9, 1), 8)
	PF.add_box(parent, Vector3(0.04, 0.16, 0.05), metal.darkened(0.2), at + Vector3(0, -0.05, 0.16))
	PF.add_cylinder(parent, 0.19, 0.19, 0.04, metal.darkened(0.15), at + Vector3(0, -0.06, 0), 8)


## A wooden mannequin wearing armour.
static func armour_stand(metal: Color = STEEL, cloth: Color = Color("8a2f2f")) -> Node3D:
	var n := Node3D.new()
	n.name = "ArmourStand"
	PF.add_cylinder(n, 0.3, 0.34, 0.08, PF.WOOD_DARK, Vector3(0, 0.04, 0), 8)
	PF.add_box(n, Vector3(0.08, 1.0, 0.08), PF.WOOD, Vector3(0, 0.55, 0))
	PF.add_box(n, Vector3(0.62, 0.62, 0.34), metal, Vector3(0, 1.3, 0))
	PF.add_box(n, Vector3(0.66, 0.08, 0.36), metal.darkened(0.25), Vector3(0, 1.05, 0))
	PF.add_box(n, Vector3(0.5, 0.36, 0.3), cloth, Vector3(0, 0.84, 0))
	for sx: float in [-1.0, 1.0]:
		PF.add_sphere(n, 0.17, metal.lightened(0.08), Vector3(sx * 0.36, 1.55, 0), Vector3(1, 0.8, 1), 7)
	helmet(n, Vector3(0, 1.82, 0), metal)
	PF.add_box(n, Vector3(0.05, 0.05, 0.36), GOLD, Vector3(0, 1.35, 0.01))
	PF.add_box_collider(n, Vector3(0.7, 1.9, 0.6), Vector3(0, 0.95, 0))
	return n


# -----------------------------------------------------------------------------
# Shop displays
# -----------------------------------------------------------------------------

## Market stall rebuilt as a weapon stall: swords, axes and shields on show,
## a rack behind and a crossed-swords sign on top.
static func weapon_stall(rng: RandomNumberGenerator) -> Node3D:
	var stall := _stall_frame(Color("3f6fb5"), Color("f3e3c3"))
	# Counter: blades lying on cloth.
	PF.add_box(stall, Vector3(2.5, 0.04, 1.1), Color("6b2f2f"), Vector3(0, 1.03, 0.05))
	for i in 3:
		sword(stall, Vector3(-0.8 + i * 0.65, 1.07, 0.05), Vector3(-90, 0, 90 + rng.randf_range(-8, 8)), 0.75)
	axe(stall, Vector3(0.95, 1.06, 0.0), Vector3(-90, 0, 80))
	# Rack at the back.
	PF.add_box(stall, Vector3(2.4, 0.08, 0.1), PF.WOOD_DARK, Vector3(0, 1.75, -0.6))
	PF.add_box(stall, Vector3(2.4, 0.08, 0.1), PF.WOOD_DARK, Vector3(0, 1.15, -0.6))
	for i in 4:
		sword(stall, Vector3(-0.9 + i * 0.6, 1.1, -0.55), Vector3(0, 0, rng.randf_range(-4, 4)), 0.65)
	shield(stall, Vector3(-1.35, 1.3, 0.3), Vector3(0, -80, 0), Color("b5462f"))
	shield(stall, Vector3(1.35, 1.3, 0.3), Vector3(0, 80, 0), Color("2f6b3a"), false)
	# Sign on the roof.
	PF.add_box(stall, Vector3(0.9, 0.5, 0.06), PF.WOOD_DARK, Vector3(0, 2.75, 0.55))
	PF.add_box(stall, Vector3(0.8, 0.42, 0.08), Color("e2c48c"), Vector3(0, 2.75, 0.55))
	HB.create_icon(stall, "sverd", Vector3(0, 2.75, 0.6), 0.9)
	return stall


## Potion stall: shelves of coloured bottles, hanging herbs and a cauldron
## that bubbles and steams.
static func potion_stall(rng: RandomNumberGenerator) -> Node3D:
	var stall := _stall_frame(Color("8e5bb5"), Color("f3e3c3"))
	var colors := [Color("ff4d6d"), Color("4d8dff"), Color("6dff8a"), Color("ffd84a"), Color("c77dff"), Color("ff9f43")]
	for i in 9:
		var c: Color = colors[rng.randi() % colors.size()]
		var x := -1.05 + i * 0.26
		PF.add_cylinder(stall, 0.07, 0.09, 0.2, c, Vector3(x, 1.12, 0.25 + rng.randf_range(-0.08, 0.08)), 6, Vector3.ZERO, 0.6)
		PF.add_cylinder(stall, 0.025, 0.025, 0.08, Color("e8e0cc"), Vector3(x, 1.26, 0.25), 4)
	# Shelf at the back.
	for y: float in [1.3, 1.75]:
		PF.add_box(stall, Vector3(2.3, 0.06, 0.3), PF.WOOD_DARK, Vector3(0, y, -0.55))
		for i in 7:
			var c: Color = colors[rng.randi() % colors.size()]
			PF.add_sphere(stall, 0.08, c, Vector3(-0.95 + i * 0.32, y + 0.1, -0.55), Vector3(1, 1.2, 1), 6, 0.5)
	# Herbs drying under the roof.
	for i in 6:
		var x := -1.0 + i * 0.4
		PF.add_box(stall, Vector3(0.02, 0.25, 0.02), Color("d9c79e"), Vector3(x, 1.95, 0.5))
		PF.add_box(stall, Vector3(0.12, 0.22, 0.08), [Color("6f9a46"), Color("9a7ab5"), Color("c9b44a")][i % 3], Vector3(x, 1.75, 0.5))
	# Cauldron beside the stall.
	var pot := Node3D.new()
	pot.position = Vector3(1.85, 0, 0.3)
	stall.add_child(pot)
	for i in 3:
		var a := float(i) / 3.0 * TAU
		PF.add_box(pot, Vector3(0.05, 0.4, 0.05), IRON, Vector3(cos(a) * 0.3, 0.2, sin(a) * 0.3))
	PF.add_sphere(pot, 0.36, IRON, Vector3(0, 0.52, 0), Vector3(1, 0.8, 1), 9)
	PF.add_cylinder(pot, 0.3, 0.3, 0.03, Color("6dff8a"), Vector3(0, 0.78, 0), 9, Vector3.ZERO, 1.2)
	PF.add_sphere(pot, 0.16, Color("ff7a2a"), Vector3(0, 0.08, 0), Vector3(1.3, 0.5, 1.3), 6, 2.0)
	pot.add_child(_steam(Vector3(0, 0.85, 0), Color(0.6, 1.0, 0.7, 0.45)))
	PF.add_cylinder_collider(pot, 0.45, 1.0, Vector3(0, 0.5, 0))
	PF.add_box(stall, Vector3(0.9, 0.5, 0.06), PF.WOOD_DARK, Vector3(0, 2.75, 0.55))
	PF.add_box(stall, Vector3(0.8, 0.42, 0.08), Color("e2c48c"), Vector3(0, 2.75, 0.55))
	HB.create_icon(stall, "flaske", Vector3(0, 2.75, 0.6), 0.9)
	return stall


static func _stall_frame(cloth_a: Color, cloth_b: Color) -> Node3D:
	var stall := Node3D.new()
	stall.name = "ShopStall"
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var h := 2.45 if sz < 0 else 2.05
			PF.add_box(stall, Vector3(0.14, h, 0.14), PF.WOOD, Vector3(sx * 1.3, h * 0.5, sz * 0.65))
			PF.add_box(stall, Vector3(0.2, 0.08, 0.2), PF.WOOD_DARK, Vector3(sx * 1.3, h, sz * 0.65))
	PF.add_box(stall, Vector3(2.7, 0.12, 1.3), PF.WOOD_LIGHT, Vector3(0, 0.95, 0))
	for i in 5:
		PF.add_box(stall, Vector3(0.5, 0.86, 0.06), PF.WOOD if i % 2 == 0 else PF.WOOD_LIGHT, Vector3(-1.04 + i * 0.52, 0.47, 0.63))
	var stripes := 6
	for i in stripes:
		var x := -1.4 + (2.8 / stripes) * (i + 0.5)
		PF.add_box(stall, Vector3(2.8 / stripes, 0.06, 1.75), cloth_a if i % 2 == 0 else cloth_b, Vector3(x, 2.3, 0.05), Vector3(14, 0, 0))
		PF.add_box(stall, Vector3(2.8 / stripes, 0.22, 0.05), cloth_b if i % 2 == 0 else cloth_a, Vector3(x, 1.98, 0.9))
	PF.add_box_collider(stall, Vector3(2.9, 2.0, 1.6), Vector3(0, 1.0, 0))
	return stall


static func _steam(at: Vector3, color: Color) -> CPUParticles3D:
	var p := PF.create_chimney_smoke(at)
	p.amount = 6
	p.lifetime = 2.5
	p.preprocess = 2.5
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.6
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = ramp
	return p


## Armour display for Ragna: two mannequins in front of a rack of shields,
## and a little table with helmets. About 2.4 m wide.
static func armour_display(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.name = "ArmourDisplay"
	var a := armour_stand(STEEL)
	a.position = Vector3(-0.6, 0, 0.1)
	n.add_child(a)
	var b := armour_stand(Color("b08d57"), Color("2f5a8a"))
	b.position = Vector3(0.55, 0, 0.15)
	b.rotation_degrees.y = -12.0
	n.add_child(b)
	for sx: float in [-1.15, 1.15]:
		PF.add_box(n, Vector3(0.12, 1.7, 0.12), PF.WOOD_DARK, Vector3(sx, 0.85, -0.55))
	PF.add_box(n, Vector3(2.45, 0.1, 0.12), PF.WOOD, Vector3(0, 1.6, -0.55))
	PF.add_box(n, Vector3(2.45, 0.1, 0.12), PF.WOOD, Vector3(0, 0.75, -0.55))
	var cols := [Color("b5462f"), Color("3f6fb5"), Color("2f6b3a")]
	for i in 3:
		shield(n, Vector3(-0.75 + i * 0.75, 1.2, -0.47), Vector3(0, 0, rng.randf_range(-6, 6)), cols[i], i % 2 == 0)
	helmet(n, Vector3(-0.85, 1.82, -0.55))
	helmet(n, Vector3(0.85, 1.82, -0.55), Color("b08d57"))
	PF.add_box_collider(n, Vector3(2.5, 1.9, 1.0), Vector3(0, 0.95, -0.2))
	return n


## A washing line between two posts with clothes drying in the wind.
static func laundry_line(rng: RandomNumberGenerator, length: float = 3.0) -> Node3D:
	var n := Node3D.new()
	n.name = "LaundryLine"
	for sx: float in [-1.0, 1.0]:
		PF.add_box(n, Vector3(0.1, 1.9, 0.1), PF.WOOD, Vector3(sx * length * 0.5, 0.95, 0))
		PF.add_box(n, Vector3(0.08, 0.08, 0.4), PF.WOOD, Vector3(sx * length * 0.5, 1.85, 0))
	PF.add_box(n, Vector3(length, 0.02, 0.02), Color("e8e0cc"), Vector3(0, 1.82, 0))
	var cloth := [Color("f2ead8"), Color("c8553d"), Color("3f6fb5"), Color("e9c46a"), Color("8e5bb5")]
	var x := -length * 0.5 + 0.35
	while x < length * 0.5 - 0.4:
		var w := rng.randf_range(0.35, 0.6)
		var h := rng.randf_range(0.4, 0.7)
		PF.add_box(n, Vector3(w, h, 0.03), cloth[rng.randi() % cloth.size()], Vector3(x + w * 0.5, 1.8 - h * 0.5, 0))
		x += w + 0.12
	for sx: float in [-1.0, 1.0]:
		PF.add_cylinder_collider(n, 0.2, 1.9, Vector3(sx * length * 0.5, 0.95, 0))
	return PF.mark_sway(n, 1.0)


## Halvard's smithy: an open shed with a roof on posts, a stone forge with
## glowing coals and a chimney, bellows, a grindstone, a tool wall, finished
## blades and a coal heap. Sparks fly from the forge.
static func smithy(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.name = "Smithy"
	var w := 3.4
	var d := 2.0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			PF.add_box(n, Vector3(0.18, 2.6, 0.18), PF.WOOD_DARK, Vector3(sx * w * 0.5, 1.3, sz * d * 0.5))
	PF.add_box(n, Vector3(w + 0.2, 0.16, 0.16), PF.WOOD_DARK, Vector3(0, 2.55, d * 0.5))
	PF.add_box(n, Vector3(w + 0.2, 0.16, 0.16), PF.WOOD_DARK, Vector3(0, 2.75, -d * 0.5))
	# Slanted plank roof, sloping to the front.
	for i in 8:
		var x := -w * 0.5 - 0.2 + (w + 0.4) * (i + 0.5) / 8.0
		PF.add_box(n, Vector3((w + 0.4) / 8.0 - 0.02, 0.07, d + 0.8), Color("7a5134").lightened(0.06 * (i % 2)), Vector3(x, 2.85, 0), Vector3(-6, 0, 0))
	# Back wall of planks.
	for i in 7:
		PF.add_box(n, Vector3(w / 7.0 - 0.02, 2.5, 0.08), PF.WOOD.darkened(0.08 * (i % 2)), Vector3(-w * 0.5 + w * (i + 0.5) / 7.0, 1.25, -d * 0.5 - 0.05))
	# Tools hanging on the back wall.
	for i in 5:
		var x := -1.1 + i * 0.35
		PF.add_box(n, Vector3(0.04, 0.5, 0.03), PF.WOOD, Vector3(x, 1.7, -d * 0.5 + 0.03))
		PF.add_box(n, Vector3(0.14, 0.08, 0.04), IRON.lightened(0.15), Vector3(x, 1.95, -d * 0.5 + 0.04))
	# Forge: stone hearth, coals, hood and chimney.
	var f := Vector3(0.9, 0, -0.35)
	PF.add_box(n, Vector3(1.2, 0.9, 1.0), PF.STONE_DARK, f + Vector3(0, 0.45, 0))
	for i in 6:
		PF.add_box(n, Vector3(0.38, 0.22, 0.06), PF.STONE.lightened(rng.randf_range(-0.05, 0.1)), f + Vector3(-0.4 + (i % 3) * 0.4, 0.2 + (i / 3) * 0.3, 0.51))
	PF.add_box(n, Vector3(0.9, 0.06, 0.7), Color("2a1d17"), f + Vector3(0, 0.92, 0))
	PF.add_box(n, Vector3(0.7, 0.08, 0.5), Color("ff6a1a"), f + Vector3(0, 0.96, 0), Vector3.ZERO, 3.0)
	for i in 6:
		PF.add_sphere(n, 0.08, Color("ffb347"), f + Vector3(rng.randf_range(-0.3, 0.3), 1.0, rng.randf_range(-0.2, 0.2)), Vector3(1, 0.6, 1), 5, 2.5)
	PF.add_box(n, Vector3(1.1, 0.5, 0.9), PF.STONE, f + Vector3(0, 1.9, -0.05))
	PF.add_box(n, Vector3(0.5, 1.6, 0.5), PF.STONE_DARK, f + Vector3(0, 2.9, -0.15))
	PF.add_box(n, Vector3(0.6, 0.12, 0.6), PF.STONE, f + Vector3(0, 3.72, -0.15))
	n.add_child(PF.create_chimney_smoke(f + Vector3(0, 3.9, -0.15)))
	# Bellows.
	PF.add_box(n, Vector3(0.5, 0.18, 0.7), LEATHER, f + Vector3(-0.85, 0.7, 0), Vector3(0, 0, 10))
	PF.add_box(n, Vector3(0.08, 0.08, 0.5), PF.WOOD, f + Vector3(-1.15, 0.8, 0))
	n.add_child(sparks(f + Vector3(0, 1.05, 0)))
	# Quench trough, coal heap and finished blades.
	PF.add_box(n, Vector3(0.9, 0.45, 0.45), PF.WOOD_DARK, Vector3(-1.0, 0.23, -0.55))
	PF.add_box(n, Vector3(0.8, 0.04, 0.36), Color("3c6f8f"), Vector3(-1.0, 0.44, -0.55))
	for i in 7:
		PF.add_sphere(n, rng.randf_range(0.1, 0.16), Color("1d1b1d"), Vector3(-1.85 + rng.randf_range(-0.25, 0.25), 0.08, 0.55 + rng.randf_range(-0.25, 0.25)), Vector3(1, 0.7, 1), 5)
	for i in 3:
		sword(n, Vector3(-0.2 + i * 0.25, 0.0, -d * 0.5 + 0.12), Vector3(-12, 0, rng.randf_range(-6, 6)), 0.75)
	# Grindstone.
	PF.add_box(n, Vector3(0.1, 0.7, 0.5), PF.WOOD_DARK, Vector3(-1.4, 0.35, 0.45))
	PF.add_cylinder(n, 0.32, 0.32, 0.12, Color("a59c90"), Vector3(-1.25, 0.65, 0.45), 10, Vector3(0, 0, 90))
	# Sign.
	PF.add_box(n, Vector3(0.95, 0.5, 0.06), PF.WOOD_DARK, Vector3(-0.8, 2.35, d * 0.5 + 0.1))
	PF.add_box(n, Vector3(0.85, 0.42, 0.08), Color("e2c48c"), Vector3(-0.8, 2.35, d * 0.5 + 0.1))
	HB.create_icon(n, "hammer", Vector3(-0.8, 2.35, d * 0.5 + 0.16), 0.9)
	PF.add_box_collider(n, Vector3(w + 0.3, 3.0, 1.1), Vector3(0, 1.5, -0.55))
	return n


## The inn's outdoor seating: a table with two benches, mugs and a candle.
static func inn_table(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.name = "InnTable"
	PF.add_box(n, Vector3(1.6, 0.08, 0.8), PF.WOOD_LIGHT, Vector3(0, 0.78, 0))
	for sx: float in [-0.6, 0.6]:
		PF.add_box(n, Vector3(0.08, 0.76, 0.6), PF.WOOD_DARK, Vector3(sx, 0.38, 0))
	for sz: float in [-0.65, 0.65]:
		PF.add_box(n, Vector3(1.6, 0.07, 0.3), PF.WOOD, Vector3(0, 0.45, sz))
		for sx: float in [-0.6, 0.6]:
			PF.add_box(n, Vector3(0.07, 0.44, 0.24), PF.WOOD_DARK, Vector3(sx, 0.22, sz))
	for i in 3:
		var p := Vector3(rng.randf_range(-0.6, 0.6), 0.9, rng.randf_range(-0.25, 0.25))
		PF.add_cylinder(n, 0.06, 0.06, 0.16, Color("c99a4a"), p, 7)
		PF.add_cylinder(n, 0.065, 0.065, 0.04, Color("fff6e0"), p + Vector3(0, 0.09, 0), 7)
	PF.add_cylinder(n, 0.03, 0.03, 0.12, Color("f2ead8"), Vector3(0, 0.88, 0), 5)
	PF.add_sphere(n, 0.03, Color("ffcf6b"), Vector3(0, 0.97, 0), Vector3(1, 1.6, 1), 5, 2.0)
	PF.add_box_collider(n, Vector3(1.7, 0.9, 1.6), Vector3(0, 0.45, 0))
	return n


# -----------------------------------------------------------------------------
# Village life
# -----------------------------------------------------------------------------

## White picket fence from a to b (local ground positions).
static func picket_fence(a: Vector3, b: Vector3, color: Color = Color("f2ead8")) -> Node3D:
	var f := Node3D.new()
	f.name = "PicketFence"
	var delta := b - a
	var length := Vector2(delta.x, delta.z).length()
	f.position = (a + b) * 0.5
	f.rotation.y = atan2(-delta.z, delta.x)
	var n := maxi(2, int(length / 0.22))
	for i in n:
		var x := -length * 0.5 + (i + 0.5) * length / n
		PF.add_box(f, Vector3(0.09, 0.75, 0.04), color, Vector3(x, 0.38, 0))
		PF.add_box(f, Vector3(0.06, 0.06, 0.045), color, Vector3(x, 0.77, 0), Vector3(0, 0, 45))
	for y: float in [0.25, 0.58]:
		PF.add_box(f, Vector3(length, 0.07, 0.04), color.darkened(0.12), Vector3(0, y, -0.03))
	var posts := maxi(2, int(length / 1.8) + 1)
	for i in posts:
		var x := -length * 0.5 + length * float(i) / (posts - 1)
		PF.add_box(f, Vector3(0.13, 0.9, 0.13), color.darkened(0.08), Vector3(x, 0.45, 0))
	PF.add_box_collider(f, Vector3(length + 0.1, 1.0, 0.3), Vector3(0, 0.5, 0))
	return f


static func wood_stack(rng: RandomNumberGenerator, length: float = 1.6) -> Node3D:
	var n := Node3D.new()
	n.name = "WoodStack"
	var rows := 4
	var per := int(length / 0.26)
	for r in rows:
		for k in per - (r % 2):
			var z := -length * 0.5 + 0.13 + k * 0.26 + (0.13 if r % 2 == 1 else 0.0)
			var y := 0.12 + r * 0.22
			var c := Color("8a5f3c").lightened(rng.randf_range(-0.06, 0.08))
			PF.add_cylinder(n, 0.11, 0.11, 0.75, c, Vector3(0, y, z), 6, Vector3(0, 0, 90))
			PF.add_cylinder(n, 0.085, 0.085, 0.02, Color("d9b07a"), Vector3(0.38, y, z), 6, Vector3(0, 0, 90))
	PF.add_cylinder(n, 0.28, 0.32, 0.45, Color("7a5537"), Vector3(0.8, 0.22, 0.3), 8)
	PF.add_box(n, Vector3(0.05, 0.5, 0.05), PF.WOOD, Vector3(0.8, 0.6, 0.3), Vector3(0, 0, 25))
	PF.add_box(n, Vector3(0.2, 0.1, 0.04), STEEL_DARK, Vector3(0.9, 0.8, 0.3), Vector3(0, 0, 25))
	PF.add_box_collider(n, Vector3(1.0, 1.0, length), Vector3(0, 0.5, 0))
	return n


static func cart(rng: RandomNumberGenerator, cargo: String = "hay") -> Node3D:
	var n := Node3D.new()
	n.name = "Cart"
	PF.add_box(n, Vector3(1.0, 0.12, 1.9), PF.WOOD_LIGHT, Vector3(0, 0.62, 0))
	for sx: float in [-1.0, 1.0]:
		PF.add_box(n, Vector3(0.06, 0.38, 1.9), PF.WOOD, Vector3(sx * 0.5, 0.86, 0))
		PF.add_cylinder(n, 0.42, 0.42, 0.08, PF.WOOD_DARK, Vector3(sx * 0.6, 0.42, -0.3), 10, Vector3(0, 0, 90))
		PF.add_cylinder(n, 0.1, 0.1, 0.1, IRON, Vector3(sx * 0.6, 0.42, -0.3), 6, Vector3(0, 0, 90))
		PF.add_box(n, Vector3(0.06, 0.06, 1.4), PF.WOOD, Vector3(sx * 0.3, 0.5, 1.5), Vector3(-12, 0, 0))
	PF.add_box(n, Vector3(0.06, 0.38, 1.0), PF.WOOD, Vector3(0, 0.86, -0.95), Vector3(0, 90, 0))
	match cargo:
		"hay":
			PF.add_box(n, Vector3(0.9, 0.5, 1.7), Color("e0c060"), Vector3(0, 1.0, 0))
			PF.add_sphere(n, 0.55, Color("d9b84f"), Vector3(0, 1.2, 0), Vector3(0.8, 0.5, 1.5), 7)
		"sacks":
			for i in 4:
				PF.add_sphere(n, 0.26, Color("c9b38a").darkened(rng.randf_range(0, 0.1)), Vector3(-0.2 + (i % 2) * 0.4, 0.9, -0.5 + (i / 2) * 0.6), Vector3(1, 0.8, 1.2), 7)
		_:
			for i in 3:
				PF.add_cylinder(n, 0.22, 0.2, 0.5, PF.WOOD_LIGHT, Vector3(0, 0.95, -0.55 + i * 0.55), 8)
	PF.add_box_collider(n, Vector3(1.3, 1.4, 2.2), Vector3(0, 0.7, 0))
	return n


static func sacks(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.name = "Sacks"
	for i in rng.randi_range(2, 4):
		var p := Vector3(rng.randf_range(-0.35, 0.35), 0.26, rng.randf_range(-0.3, 0.3))
		PF.add_sphere(n, 0.28, Color("c9b38a").darkened(rng.randf_range(0, 0.12)), p, Vector3(1, 0.95, 0.85), 7)
		PF.add_box(n, Vector3(0.12, 0.12, 0.12), Color("a8916a"), p + Vector3(0, 0.27, 0))
	PF.add_cylinder_collider(n, 0.55, 0.8, Vector3(0, 0.4, 0))
	return n


static func hay_bale() -> Node3D:
	var n := Node3D.new()
	n.name = "HayBale"
	PF.add_cylinder(n, 0.45, 0.45, 0.9, Color("e0c060"), Vector3(0, 0.45, 0), 10, Vector3(0, 0, 90))
	PF.add_cylinder(n, 0.38, 0.38, 0.92, Color("caa94a"), Vector3(0, 0.45, 0), 10, Vector3(0, 0, 90))
	PF.add_box_collider(n, Vector3(0.95, 0.9, 0.9), Vector3(0, 0.45, 0))
	return n


## A raised flower bed edged with stones.
static func flower_bed(rng: RandomNumberGenerator, size: Vector2) -> Node3D:
	var n := Node3D.new()
	n.name = "FlowerBed"
	PF.add_box(n, Vector3(size.x, 0.18, size.y), Color("5b3a24"), Vector3(0, 0.09, 0))
	var per_x := int(size.x / 0.3)
	var per_z := int(size.y / 0.3)
	for i in per_x:
		for sz: float in [-1.0, 1.0]:
			PF.add_box(n, Vector3(0.27, 0.2, 0.16), PF.STONE.lightened(rng.randf_range(-0.08, 0.1)), Vector3(-size.x * 0.5 + 0.15 + i * 0.3, 0.1, sz * size.y * 0.5))
	for i in per_z:
		for sx: float in [-1.0, 1.0]:
			PF.add_box(n, Vector3(0.16, 0.2, 0.27), PF.STONE.lightened(rng.randf_range(-0.08, 0.1)), Vector3(sx * size.x * 0.5, 0.1, -size.y * 0.5 + 0.15 + i * 0.3))
	var colors := [Color("ff6f91"), Color("ffd166"), Color("ffffff"), Color("c77dff"), Color("ff9f43"), Color("ff4d6d")]
	var count := int(size.x * size.y * 7.0)
	for i in count:
		var p := Vector3(rng.randf_range(-0.4, 0.4) * size.x, 0.25, rng.randf_range(-0.4, 0.4) * size.y)
		PF.add_sphere(n, rng.randf_range(0.11, 0.16), Color("4f9a3a").darkened(rng.randf_range(0, 0.15)), p, Vector3(1, 0.8, 1), 5)
		PF.add_sphere(n, 0.06, colors[rng.randi() % colors.size()], p + Vector3(0, 0.13, 0), Vector3.ONE, 5)
	PF.add_box_collider(n, Vector3(size.x, 0.5, size.y), Vector3(0, 0.25, 0))
	return PF.mark_sway(n, 1.5)


## Lamp post with a four-sided lantern; the glass glows (merged).
static func lantern_post() -> Node3D:
	var n := Node3D.new()
	n.name = "LanternPost"
	PF.add_box(n, Vector3(0.48, 0.24, 0.48), PF.STONE_DARK, Vector3(0, 0.12, 0))
	PF.add_box(n, Vector3(0.34, 0.22, 0.34), PF.STONE, Vector3(0, 0.33, 0))
	PF.add_cylinder(n, 0.06, 0.08, 2.4, IRON, Vector3(0, 1.6, 0), 8)
	PF.add_box(n, Vector3(0.55, 0.05, 0.05), IRON, Vector3(0.25, 2.7, 0))
	PF.add_box(n, Vector3(0.05, 0.3, 0.05), IRON, Vector3(0.08, 2.55, 0), Vector3(0, 0, -40))
	var l := Vector3(0.47, 2.4, 0)
	PF.add_box(n, Vector3(0.3, 0.06, 0.3), IRON, l + Vector3(0, 0.22, 0))
	PF.add_prism(n, Vector3(0.34, 0.14, 0.34), IRON, l + Vector3(0, 0.32, 0))
	PF.add_box(n, Vector3(0.22, 0.32, 0.22), Color("ffd47a"), l, Vector3.ZERO, 1.8)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			PF.add_box(n, Vector3(0.03, 0.34, 0.03), IRON, l + Vector3(sx * 0.12, 0, sz * 0.12))
	PF.add_box(n, Vector3(0.28, 0.05, 0.28), IRON, l - Vector3(0, 0.18, 0))
	PF.add_cylinder_collider(n, 0.3, 2.0, Vector3(0, 1.0, 0))
	return n


## A short stone wall with moss, along local X.
static func stone_wall(rng: RandomNumberGenerator, length: float, height: float = 0.7) -> Node3D:
	var n := Node3D.new()
	n.name = "StoneWall"
	var rows := int(height / 0.24)
	for r in rows:
		var x := -length * 0.5 + (0.0 if r % 2 == 0 else 0.2)
		while x < length * 0.5 - 0.1:
			var bl := minf(rng.randf_range(0.35, 0.6), length * 0.5 - x)
			PF.add_box(n, Vector3(bl - 0.04, 0.22, 0.45 - r * 0.04), PF.STONE.lightened(rng.randf_range(-0.12, 0.1)), Vector3(x + bl * 0.5, 0.12 + r * 0.24, 0), Vector3(0, rng.randf_range(-3, 3), 0))
			x += bl
	for i in int(length / 0.8):
		PF.add_sphere(n, rng.randf_range(0.12, 0.2), Color("5f8f3a"), Vector3(-length * 0.5 + 0.4 + i * 0.8, rows * 0.24 + 0.02, rng.randf_range(-0.1, 0.1)), Vector3(1.4, 0.4, 1), 5)
	PF.add_box_collider(n, Vector3(length, height + 0.3, 0.55), Vector3(0, (height + 0.3) * 0.5, 0))
	return n


## A little wooden footbridge along local Z (for the creek).
static func footbridge(length: float, width: float = 1.6) -> Node3D:
	var n := Node3D.new()
	n.name = "Footbridge"
	var planks := int(length / 0.3)
	for i in planks:
		var z := -length * 0.5 + (i + 0.5) * length / planks
		var y := 0.22 + sin(float(i) / (planks - 1) * PI) * 0.25
		PF.add_box(n, Vector3(width, 0.08, length / planks - 0.03), PF.WOOD_LIGHT.darkened(0.06 * (i % 3)), Vector3(0, y, z))
	for sx: float in [-1.0, 1.0]:
		for k in 3:
			var z := -length * 0.5 + length * k / 2.0
			var y := 0.22 + sin(float(k) / 2.0 * PI) * 0.25
			PF.add_box(n, Vector3(0.1, 0.8, 0.1), PF.WOOD_DARK, Vector3(sx * width * 0.5, y + 0.3, z))
		PF.add_box(n, Vector3(0.08, 0.08, length * 0.55), PF.WOOD, Vector3(sx * width * 0.5, 0.95, -length * 0.25), Vector3(-17, 0, 0))
		PF.add_box(n, Vector3(0.08, 0.08, length * 0.55), PF.WOOD, Vector3(sx * width * 0.5, 0.95, length * 0.25), Vector3(17, 0, 0))
	return n


## A winding creek (water ribbon with stony banks and reeds) through points.
static func creek(points: Array, width: float, water_material: Material, rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.name = "Creek"
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var mid := (a + b) * 0.5
		var length := a.distance_to(b)
		var rot := rad_to_deg(atan2(-(b - a).y, (b - a).x))
		PF.add_box(n, Vector3(length + width * 0.6, 0.04, width + 0.9), Color("8f7a58"), Vector3(mid.x, 0.02, mid.y), Vector3(0, rot, 0))
		var water := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(length + width * 0.5, 0.05, width)
		water.mesh = box
		water.material_override = water_material
		water.position = Vector3(mid.x, 0.05, mid.y)
		water.rotation_degrees.y = rot
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(water)
		var dir := (b - a) / length
		var side := Vector2(-dir.y, dir.x)
		for k in int(length / 0.7):
			var p := a + dir * (k * 0.7 + rng.randf() * 0.4)
			for sd: float in [-1.0, 1.0]:
				var q := p + side * sd * (width * 0.5 + 0.3 + rng.randf_range(0, 0.2))
				var r := PF.create_rock(rng, rng.randf_range(0.28, 0.45), false)
				r.position = Vector3(q.x, -0.04, q.y)
				n.add_child(r)
		PF.add_box_collider(n, Vector3(length, 1.2, width + 0.4), Vector3(mid.x, 0.6, mid.y), rot)
	return n


## Forge sparks (a few hot specks jumping up and falling).
static func sparks(at: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.add_to_group(PF.DYNAMIC_GROUP)
	p.position = at
	p.amount = 10
	p.lifetime = 0.9
	p.explosiveness = 0.2
	p.direction = Vector3(0, 1, 0.3)
	p.spread = 35.0
	p.gravity = Vector3(0, -3.0, 0)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.2
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var smesh := SphereMesh.new()
	smesh.radius = 0.025
	smesh.height = 0.05
	smesh.radial_segments = 4
	smesh.rings = 2
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color("ffc35a")
	smat.emission_enabled = true
	smat.emission = Color("ff9a2a")
	smat.emission_energy_multiplier = 3.0
	smesh.material = smat
	p.mesh = smesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
