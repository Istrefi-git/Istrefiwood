extends RefCounted
## Phase 11: the heroes' weapons, one real shape per design (gear_designs.gd).
## Built with the helpers of model_builder.gd on a "weapon frame": the hand
## holds the grip at the origin and the business end points along +Y. The
## flat of blades and heads lies in the frame's XY plane.
##
##   two_hander   kriger: greatswords, flamberge, cleaver, rune and curved
##                blades, axes, hammers, a spiked maul and a glaive
##   one_hander   paladin: swords with many guards, maces, a morning star,
##                a war hammer and an axe
##   staff        magiker: roots, orbs, crystals, skulls, ice, serpents,
##                moons, flames, suns and stars on different shafts
##   bow          jeger: short, long, recurve, horn, crystal, rune, wing,
##                bone, steel, glass, fire, dragon and star bows
##
## Colours come from the worn item (gear_look.gd entry): metal from its
## colour, trim from its rarity, and glowing gems/edges on the better ones.

const STEEL := Color("c9d1da")
const GOLD := Color("e3b448")
const LEATHER := Color("5a3a24")
const LEATHER_DARK := Color("3b2516")
const WOOD := Color("6b4428")
const BONE := Color("e8dcc0")
const FROST := Color("8fd8ff")

## Blade designs: [shape, length, width, guard, pommel, grip length].
const TWO_HAND_BLADES := {
	"storsverd": ["straight", 1.1, 0.13, "swept", "ball", 0.3],
	"flamberge": ["wavy", 1.16, 0.12, "cross", "gem", 0.32],
	"kloyver": ["cleaver", 0.92, 0.2, "bar", "ring", 0.32],
	"runeklinge": ["runic", 1.04, 0.15, "bar", "spike", 0.3],
	"krumsverd": ["curved", 1.06, 0.12, "tsuba", "fishtail", 0.4],
	"ildklinge": ["flame", 1.1, 0.14, "claw", "gem", 0.3],
	"drageklinge": ["serrated", 1.1, 0.15, "skull", "spike", 0.3],
	"stjerneklinge": ["crystal", 1.12, 0.14, "crescent", "gem", 0.3],
}
const ONE_HAND_BLADES := {
	"langsverd": ["straight", 0.8, 0.075, "cross", "ball", 0.17],
	"bredsverd": ["broad", 0.76, 0.11, "swept", "gem", 0.17],
	"vingesverd": ["leaf", 0.8, 0.085, "wings", "gem", 0.17],
	"solklinge": ["straight", 0.86, 0.085, "sun", "gem", 0.17],
	"korssverd": ["straight", 0.82, 0.08, "pattee", "ring", 0.17],
	"ildsverd": ["flame", 0.82, 0.09, "claw", "gem", 0.17],
	"dragesverd": ["serrated", 0.82, 0.095, "skull", "spike", 0.17],
	"stjernesverd": ["crystal", 0.86, 0.09, "crescent", "gem", 0.17],
}


# -----------------------------------------------------------------------------
# Colours
# -----------------------------------------------------------------------------

## Colour of glowing trim: ice-blue for frost gear, else the rarity colour.
static func glow_color(e: Dictionary) -> Color:
	return FROST if e.get("frost", false) else Color(e.get("trim", GOLD)).lightened(0.2)

## Colours and flags of a weapon. `e` is the gear entry (may be empty for
## villagers and the class preview: then the class colours are used).
static func palette(m: Node3D, e: Dictionary, design: String) -> Dictionary:
	var cls: Resource = m.class_data
	var accent: Color = cls.accent_color
	var has := not e.is_empty()
	var col: Color = e.get("col", STEEL)
	var tier: int = int(e.get("tier", 0))
	var level: int = int(e.get("level", 1))
	var steel := STEEL.lerp(col, 0.38).lightened(0.04 * tier) if has else STEEL
	var trim: Color = e.get("trim", accent) if has else accent
	var gem: Color = glow_color(e) if has else cls.aura_color
	var glow: bool = has and (e.get("glow", false) or e.get("frost", false) or tier >= 2)
	var p := {
		"steel": steel, "dark": steel.darkened(0.4), "trim": trim, "gold": GOLD.lerp(trim, 0.3),
		"wood": WOOD.lerp(col, 0.12) if has else WOOD, "grip": LEATHER_DARK, "wrap": LEATHER,
		"gem": gem, "glow": glow, "tier": tier, "level": level,
		"size": 1.0 + 0.1 * clampf((level - 1) / 69.0, 0.0, 1.0),
	}
	if e.get("frost", false):
		p["gem"] = FROST
	# Material families follow the design.
	if design.begins_with("drage") or design in ["beinbue", "hodeskalle"]:
		p["steel"] = BONE.lerp(col, 0.12)
		p["dark"] = Color("5a3e30")
		p["wood"] = Color("4a3428")
	elif design.begins_with("stjerne") or design in ["krystallbue"]:
		p["steel"] = Color("b8c8ec").lerp(col, 0.25)
		p["dark"] = Color("7d90c8")
		p["gem"] = Color("bfe2ff").lerp(gem, 0.3)
		p["glow"] = true
	elif design.begins_with("ild") or design == "flamme":
		p["steel"] = Color("4a3a36").lerp(col, 0.15)
		p["dark"] = Color("2a2020")
		p["gem"] = Color("ff8a3a")
		p["glow"] = true
	elif design.begins_with("glass"):
		p["steel"] = Color("3a2e48")
		p["dark"] = Color("221a2c")
		p["gem"] = Color("c49aff")
		p["glow"] = true
	elif design.begins_with("rune"):
		p["steel"] = steel.darkened(0.25)
		p["glow"] = true
	# Keep metal below white: bright parts would bloom in the game's light.
	for key: String in ["steel", "gold", "wood"]:
		var c: Color = p[key]
		if c.v > 0.8:
			c.v = 0.8
			p[key] = c
	return p


# -----------------------------------------------------------------------------
# Two-handers (kriger)
# -----------------------------------------------------------------------------

static func two_hander(m: Node3D, w: Node3D, design: String, e: Dictionary) -> void:
	var p := palette(m, e, design)
	var s: float = p["size"]
	if TWO_HAND_BLADES.has(design):
		var spec: Array = TWO_HAND_BLADES[design]
		_sword(m, w, spec, p, s, 0.03)
		if design == "stjerneklinge":
			_shards(m, w, Vector3(0, 0.2 + spec[1] * s * 0.55, 0), p, 4)
		elif design == "kloyver":
			# A heavy spine and a hole near the tip.
			var L: float = spec[1] * s
			var y0: float = spec[5] * 0.5 + 0.045
			m._box(w, Vector3(0.03, L * 0.8, 0.05), p["dark"], Vector3(-0.09, y0 + L * 0.48, 0), Vector3(0, 0, -2), true)
			m._cyl(w, 0.03, 0.03, 0.05, Color("1a1416"), Vector3(0.05, y0 + L * 0.8, 0), Vector3(90, 0, 0), false, 10)
			m._cyl(w, 0.038, 0.038, 0.046, p["gold"], Vector3(0.05, y0 + L * 0.8, 0), Vector3(90, 0, 0), true, 10)
		return
	match design:
		"stridsoks":
			_haft(m, w, -0.42, 0.92 * s, 0.03, p, true)
			_axe_head(m, w, Vector3(0, 0.8 * s, 0), 1.3 * s, p, false)
			_prism_dir(m, w, Vector3(0.05, 0.16, 0.05), p["dark"], Vector3(-0.06, 0.8 * s, 0), Vector3(-1, 0, 0), true)
		"dobbeloks":
			_haft(m, w, -0.42, 0.95 * s, 0.032, p, true)
			_axe_head(m, w, Vector3(0, 0.8 * s, 0), 1.15 * s, p, true)
			m._prism(w, Vector3(0.06, 0.18, 0.06), p["steel"], Vector3(0, 1.0 * s, 0), Vector3.ZERO, true)
		"stridshammer":
			_haft(m, w, -0.42, 0.88 * s, 0.034, p, true)
			_hammer_head(m, w, Vector3(0, 0.8 * s, 0), 1.25 * s, p)
		"kolle":
			_haft(m, w, -0.42, 0.55, 0.036, p, false)
			_maul_head(m, w, 0.55, 1.0 * s, p)
		"glefe":
			_haft(m, w, -0.62, 1.12 * s, 0.028, p, true)
			m._cyl(w, 0.042, 0.036, 0.08, p["gold"], Vector3(0, 1.12 * s, 0), Vector3.ZERO, true, 8)
			var blade := _outline("curved", 0.56 * s, 0.12)
			m._shape(w, blade, 0.03, p["steel"], Vector3(-0.02, 1.14 * s, 0), Vector3.ZERO, true, Vector2(0.35, 0.96), 0.2)
			# Back hook and a red tassel under the blade.
			_prism_dir(m, w, Vector3(0.04, 0.16, 0.035), p["dark"], Vector3(-0.08, 1.2 * s, 0), Vector3(-1, 0.5, 0), true)
			m._sph(w, 0.045, Color("b8322a"), Vector3(0, 1.04 * s, 0), Vector3(1, 1.8, 1), false, 8)
			m._prism(w, Vector3(0.04, 0.1, 0.04), p["dark"], Vector3(0, -0.66, 0), Vector3(180, 0, 0), true)
			if p["glow"]:
				_glow_box(m, w, Vector3(0.012, 0.32 * s, 0.036), p["gem"], Vector3(0.0, 1.34 * s, 0))
		_:
			_sword(m, w, TWO_HAND_BLADES["storsverd"], p, s, 0.03)


# -----------------------------------------------------------------------------
# One-handers (paladin)
# -----------------------------------------------------------------------------

static func one_hander(m: Node3D, w: Node3D, design: String, e: Dictionary) -> void:
	var p := palette(m, e, design)
	var s: float = p["size"]
	if ONE_HAND_BLADES.has(design):
		var spec: Array = ONE_HAND_BLADES[design]
		_sword(m, w, spec, p, s, 0.022)
		if design == "stjernesverd":
			_shards(m, w, Vector3(0, 0.15 + spec[1] * s * 0.5, 0), p, 3)
		return
	match design:
		"stridskolbe":
			_haft(m, w, -0.12, 0.5, 0.022, p, false)
			m._cyl(w, 0.03, 0.03, 0.2, p["dark"], Vector3(0, 0.56, 0), Vector3.ZERO, true, 8)
			var fin := PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.05, -0.07), Vector2(0.085, 0.0),
				Vector2(0.07, 0.07), Vector2(0.0, 0.1)])
			for k in 6:
				m._shape(w, fin, 0.022, p["steel"], Vector3(0, 0.56 * s, 0), Vector3(0, k * 60.0, 0), true, Vector2(0.7, 0.9), 0.4)
			m._sph(w, 0.035, p["gold"], Vector3(0, 0.68 * s, 0), Vector3(1, 1.2, 1), true, 8)
			m._cyl(w, 0.04, 0.04, 0.02, p["gold"], Vector3(0, 0.47, 0), Vector3.ZERO, true, 8)
		"morgenstjerne":
			_haft(m, w, -0.12, 0.48, 0.022, p, false)
			var c := Vector3(0, 0.56 * s, 0)
			m._sph(w, 0.08 * s, p["dark"], c, Vector3.ONE, true, 12)
			m._cyl(w, 0.084 * s, 0.084 * s, 0.022, p["gold"], c, Vector3.ZERO, true, 12)
			for d: Vector3 in _sphere_dirs(14):
				_cone_dir(m, w, 0.022, 0.08, p["steel"], c + d * 0.07 * s, d)
		"krigshammer":
			_haft(m, w, -0.12, 0.58, 0.022, p, false)
			var hc := Vector3(0, 0.56 * s, 0)
			m._shape(w, _octagon(0.11, 0.055, 0.025), 0.1, p["steel"], hc + Vector3(0.03, 0, 0), Vector3.ZERO, true, Vector2(0.86, 0.8), 0.6)
			m._cyl(w, 0.058, 0.058, 0.03, p["dark"], hc + Vector3(0.145, 0, 0), Vector3(0, 0, 90), true, 8)
			_prism_dir(m, w, Vector3(0.05, 0.17, 0.045), p["steel"], hc + Vector3(-0.15, -0.03, 0), Vector3(-1, -0.35, 0), true)
			m._prism(w, Vector3(0.04, 0.1, 0.04), p["gold"], hc + Vector3(0, 0.1, 0), Vector3.ZERO, true)
		"handoks":
			_haft(m, w, -0.12, 0.6, 0.022, p, false)
			_axe_head(m, w, Vector3(0, 0.5 * s, 0), 0.72 * s, p, false)
		_:
			_sword(m, w, ONE_HAND_BLADES["langsverd"], p, s, 0.022)


# -----------------------------------------------------------------------------
# Swords
# -----------------------------------------------------------------------------

## spec: [shape, length, width, guard, pommel, grip length].
static func _sword(m: Node3D, w: Node3D, spec: Array, p: Dictionary, s: float, depth: float) -> void:
	var shape: String = spec[0]
	var length: float = spec[1] * s
	var width: float = spec[2] * (1.0 + 0.08 * int(p["tier"]))
	var grip: float = spec[5]
	var y_guard := grip * 0.5 + 0.02
	var y_blade := y_guard + 0.025
	var outline := _outline(shape, length, width)
	m._shape(w, outline, depth * 1.4, p["steel"], Vector3(0, y_blade, 0), Vector3.ZERO, true, Vector2(0.28, 0.97), 0.16)
	# Fuller (or rune line) down the middle.
	if shape in ["straight", "broad", "leaf", "wavy"]:
		m._box(w, Vector3(width * 0.16, length * 0.55, depth * 1.4 + 0.006), p["dark"],
			Vector3(0, y_blade + length * 0.33, 0), Vector3.ZERO, true)
	if p["glow"]:
		match shape:
			"runic":
				for k in 4:
					_glow_box(m, w, Vector3(width * 0.3, 0.035, depth * 1.4 + 0.01), p["gem"],
						Vector3(0, y_blade + length * (0.14 + 0.15 * k), 0), Vector3(0, 0, 20.0 if k % 2 == 0 else -20.0))
			"flame", "crystal":
				_glow_box(m, w, Vector3(width * 0.12, length * 0.62, depth * 1.4 + 0.008), p["gem"], Vector3(0, y_blade + length * 0.4, 0))
			"curved", "cleaver", "serrated":
				pass
			_:
				_glow_box(m, w, Vector3(width * 0.1, length * 0.6, depth * 1.4 + 0.01), p["gem"], Vector3(0, y_blade + length * 0.36, 0))
	_guard(m, w, spec[3], y_guard, width, p, grip > 0.25)
	_grip(m, w, -grip * 0.5, grip * 0.5, 0.024 if grip < 0.25 else 0.028, p)
	_pommel(m, w, spec[4], -grip * 0.5, p)


## Blade outlines from the base (y = 0) to the tip (y = length).
static func _outline(shape: String, length: float, width: float) -> PackedVector2Array:
	var h := width * 0.5
	var L := length
	match shape:
		"broad":
			return PackedVector2Array([Vector2(-h, 0), Vector2(h, 0), Vector2(h * 1.04, L * 0.86), Vector2(0, L),
				Vector2(-h * 1.04, L * 0.86)])
		"leaf":
			return PackedVector2Array([Vector2(-h * 0.7, 0), Vector2(h * 0.7, 0), Vector2(h * 1.2, L * 0.58),
				Vector2(h * 0.8, L * 0.84), Vector2(0, L), Vector2(-h * 0.8, L * 0.84), Vector2(-h * 1.2, L * 0.58)])
		"wavy", "flame":
			var right := PackedVector2Array()
			var left := PackedVector2Array()
			var n := 12
			var amp := h * (0.3 if shape == "wavy" else 0.5)
			for i in n + 1:
				var y := L * 0.1 + L * 0.74 * float(i) / n
				var taper := 1.0 - 0.3 * y / L
				var wave := sin(float(i) * PI * 0.5)
				right.append(Vector2(h * taper + amp * wave, y))
				var lw := wave if shape == "wavy" else sin(float(i) * PI * 0.5 + 1.2)
				left.append(Vector2(-(h * taper + amp * lw), y))
			var out := PackedVector2Array([Vector2(-h * 0.8, 0), Vector2(h * 0.8, 0)])
			out.append_array(right)
			out.append(Vector2(h * 0.35 if shape == "flame" else 0.0, L))
			left.reverse()
			out.append_array(left)
			return out
		"curved":
			var r := PackedVector2Array()
			var l := PackedVector2Array()
			var n := 8
			for i in n + 1:
				var t := float(i) / n
				var y := t * L * 0.9
				var c := width * 1.5 * t * t
				r.append(Vector2(c + h * (1.0 + 0.45 * t), y))
				l.append(Vector2(c - h * 0.8, y))
			var out := PackedVector2Array()
			out.append_array(r)
			out.append(Vector2(width * 1.5 + h * 0.1, L))
			l.reverse()
			out.append_array(l)
			return out
		"cleaver":
			return PackedVector2Array([Vector2(-h * 0.7, 0), Vector2(h * 0.7, 0), Vector2(h * 0.9, L * 0.22),
				Vector2(h * 1.55, L * 0.88), Vector2(h * 1.2, L), Vector2(-h * 0.95, L * 0.96), Vector2(-h * 0.95, L * 0.2)])
		"serrated":
			var out := PackedVector2Array([Vector2(-h, 0), Vector2(h, 0)])
			for i in 7:
				var y := L * (0.08 + 0.11 * i)
				var x := h * (1.0 - 0.3 * y / L)
				out.append(Vector2(x, y))
				out.append(Vector2(x + h * 0.45, y + L * 0.07))
				out.append(Vector2(x, y + L * 0.06))
			out.append(Vector2(0, L))
			out.append(Vector2(-h * 0.7, L * 0.84))
			out.append(Vector2(-h * 1.05, L * 0.42))
			return out
		"crystal":
			return PackedVector2Array([Vector2(-h * 0.8, 0), Vector2(h * 0.8, 0), Vector2(h * 1.3, L * 0.3),
				Vector2(h * 0.85, L * 0.48), Vector2(h * 1.18, L * 0.7), Vector2(0, L), Vector2(-h * 1.08, L * 0.72),
				Vector2(-h * 0.74, L * 0.52), Vector2(-h * 1.22, L * 0.32)])
		"runic":
			return PackedVector2Array([Vector2(-h, 0), Vector2(h, 0), Vector2(h, L * 0.8), Vector2(h * 0.15, L),
				Vector2(-h, L * 0.88), Vector2(-h, L * 0.58), Vector2(-h * 0.4, L * 0.52), Vector2(-h, L * 0.46)])
	# straight
	return PackedVector2Array([Vector2(-h, 0), Vector2(h, 0), Vector2(h * 0.86, L * 0.84), Vector2(0, L),
		Vector2(-h * 0.86, L * 0.84)])


static func _guard(m: Node3D, w: Node3D, kind: String, y: float, width: float, p: Dictionary, big: bool) -> void:
	var gw := maxf(width * 2.4, 0.2 if big else 0.17)
	var gold: Color = p["gold"]
	match kind:
		"swept":
			m._box(w, Vector3(gw * 0.36, 0.06, 0.06), gold, Vector3(0, y, 0), Vector3.ZERO, true)
			for sx: float in [-1.0, 1.0]:
				m._box(w, Vector3(gw * 0.42, 0.042, 0.05), gold, Vector3(sx * gw * 0.3, y + 0.035, 0), Vector3(0, 0, sx * 28.0), true)
				m._sph(w, 0.03, gold, Vector3(sx * gw * 0.5, y + 0.08, 0), Vector3.ONE, true, 8)
			_gem(m, w, Vector3(0, y, 0), 0.03, p)
		"bar":
			m._box(w, Vector3(gw, 0.075, 0.085), p["dark"], Vector3(0, y, 0), Vector3.ZERO, true)
			m._box(w, Vector3(gw + 0.01, 0.022, 0.092), gold, Vector3(0, y + 0.012, 0), Vector3.ZERO, true)
			for sx: float in [-1.0, 1.0]:
				_prism_dir(m, w, Vector3(0.05, 0.08, 0.05), p["steel"], Vector3(sx * (gw * 0.5 + 0.03), y, 0), Vector3(sx, 0.4, 0), true)
		"tsuba":
			m._cyl(w, gw * 0.32, gw * 0.32, 0.03, p["dark"], Vector3(0, y, 0), Vector3.ZERO, true, 10)
			m._cyl(w, gw * 0.33, gw * 0.33, 0.012, gold, Vector3(0, y + 0.012, 0), Vector3.ZERO, true, 10)
		"wings":
			m._box(w, Vector3(gw * 0.3, 0.05, 0.05), gold, Vector3(0, y, 0), Vector3.ZERO, true)
			for sx: float in [-1.0, 1.0]:
				m._shape(w, _wing(sx, gw * 0.95), 0.022, gold, Vector3(sx * 0.025, y - 0.01, 0), Vector3.ZERO, true, Vector2(0.8, 0.8), 0.5)
			_gem(m, w, Vector3(0, y, 0), 0.026, p)
		"sun":
			m._cyl(w, gw * 0.22, gw * 0.22, 0.04, gold, Vector3(0, y + 0.02, 0), Vector3(90, 0, 0), true, 14)
			for k in 10:
				var a := deg_to_rad(k * 36.0)
				var d := Vector3(cos(a), sin(a), 0)
				_prism_dir(m, w, Vector3(0.035, 0.07, 0.025), gold, Vector3(0, y + 0.02, 0) + d * (gw * 0.25), d, true)
			_gem(m, w, Vector3(0, y + 0.02, 0), 0.035, p)
		"pattee":
			m._box(w, Vector3(gw * 1.1, 0.04, 0.05), gold, Vector3(0, y, 0), Vector3.ZERO, true)
			for sx: float in [-1.0, 1.0]:
				m._shape(w, PackedVector2Array([Vector2(0, -0.02), Vector2(0.05, -0.045), Vector2(0.05, 0.045), Vector2(0, 0.02)]),
					0.05, gold, Vector3(sx * gw * 0.55, y, 0), Vector3(0, 0 if sx > 0 else 180, 0), true, Vector2(0.8, 0.8), 0.5)
			m._cyl(w, 0.05, 0.05, 0.05, gold, Vector3(0, y, 0), Vector3(90, 0, 0), true, 12)
			_gem(m, w, Vector3(0, y, 0), 0.028, p)
		"claw":
			m._box(w, Vector3(gw * 0.4, 0.05, 0.06), p["dark"], Vector3(0, y, 0), Vector3.ZERO, true)
			for sx: float in [-1.0, 1.0]:
				var pts := [Vector3(sx * 0.03, y, 0), Vector3(sx * gw * 0.32, y + 0.02, 0), Vector3(sx * gw * 0.42, y + 0.09, 0),
					Vector3(sx * gw * 0.3, y + 0.17, 0)]
				m._tube(w, pts, [0.026, 0.022, 0.016, 0.004], p["dark"], true, 6)
			_gem(m, w, Vector3(0, y, 0), 0.028, p)
		"skull":
			var bone: Color = BONE if p["steel"].v < 0.7 else p["steel"].lightened(0.05)
			m._sph(w, 0.055, bone, Vector3(0, y, 0), Vector3(1.0, 0.9, 0.85), false, 10)
			m._box(w, Vector3(0.06, 0.03, 0.07), bone.darkened(0.1), Vector3(0, y - 0.045, 0.0))
			for sz: float in [-1.0, 1.0]:
				for sx: float in [-1.0, 1.0]:
					m._sph(w, 0.013, Color("1a1214"), Vector3(sx * 0.02, y + 0.005, sz * 0.042), Vector3.ONE, false, 6)
			for sx: float in [-1.0, 1.0]:
				var pts := [Vector3(sx * 0.04, y + 0.02, 0), Vector3(sx * 0.12, y + 0.03, 0), Vector3(sx * 0.18, y + 0.1, 0),
					Vector3(sx * 0.16, y + 0.18, 0)]
				m._tube(w, pts, [0.024, 0.02, 0.012, 0.003], p["dark"], false, 6)
			if p["glow"]:
				for sz: float in [-1.0, 1.0]:
					m._glow(w, 0.012, p["gem"], Vector3(0, y + 0.005, sz * 0.046), Vector3(2.4, 1, 0.5), 2.0, 6, 3)
		"crescent":
			var arc := []
			var radii := []
			for i in 9:
				var a := deg_to_rad(lerpf(195.0, 345.0, i / 8.0))
				arc.append(Vector3(cos(a) * gw * 0.45, y + 0.06 + sin(a) * gw * 0.3, 0))
				radii.append(0.022 - absf(i - 4) * 0.003)
			m._tube(w, arc, radii, p["gold"], true, 6)
			_gem(m, w, Vector3(0, y - 0.01, 0), 0.032, p)
		_:
			# cross
			m._box(w, Vector3(gw, 0.042, 0.05), gold, Vector3(0, y, 0), Vector3.ZERO, true)
			for sx: float in [-1.0, 1.0]:
				m._sph(w, 0.028, gold, Vector3(sx * gw * 0.5, y, 0), Vector3.ONE, true, 8)
			_gem(m, w, Vector3(0, y, 0), 0.024, p)


static func _grip(m: Node3D, w: Node3D, y0: float, y1: float, r: float, p: Dictionary) -> void:
	m._cyl(w, r, r, y1 - y0, p["grip"], Vector3(0, (y0 + y1) * 0.5, 0), Vector3.ZERO, false, 8)
	var wraps := int((y1 - y0) / 0.045)
	for k in wraps:
		m._cyl(w, r + 0.004, r + 0.004, 0.013, p["wrap"], Vector3(0, y0 + 0.025 + k * 0.045, 0), Vector3.ZERO, false, 8)


static func _pommel(m: Node3D, w: Node3D, kind: String, y: float, p: Dictionary) -> void:
	var gold: Color = p["gold"]
	match kind:
		"gem":
			m._cyl(w, 0.03, 0.04, 0.04, gold, Vector3(0, y - 0.02, 0), Vector3.ZERO, true, 8)
			if p["glow"]:
				m._glow(w, 0.034, p["gem"], Vector3(0, y - 0.06, 0), Vector3(1, 1.2, 1), 2.0, 8, 4)
			else:
				m._sph(w, 0.034, p["trim"], Vector3(0, y - 0.06, 0), Vector3(1, 1.2, 1), true, 8)
		"spike":
			m._cyl(w, 0.034, 0.03, 0.03, gold, Vector3(0, y - 0.015, 0), Vector3.ZERO, true, 8)
			m._prism(w, Vector3(0.045, 0.11, 0.045), p["dark"], Vector3(0, y - 0.085, 0), Vector3(180, 0, 0), true)
		"ring":
			var ring := []
			for i in 10:
				var a := TAU * i / 10.0
				ring.append(Vector3(sin(a) * 0.04, y - 0.045 - cos(a) * 0.04, 0))
			m._tube(w, ring, [0.012], gold, true, 5, Vector3.ZERO, Vector3.ZERO, true)
		"fishtail":
			for sx: float in [-1.0, 1.0]:
				_prism_dir(m, w, Vector3(0.04, 0.08, 0.03), gold, Vector3(sx * 0.025, y - 0.035, 0), Vector3(sx * 0.7, -1, 0), true)
		_:
			m._sph(w, 0.042, gold, Vector3(0, y - 0.03, 0), Vector3(1, 1.15, 0.85), true, 10)


## A gem on both faces of a guard: glowing on special weapons.
static func _gem(m: Node3D, w: Node3D, pos: Vector3, r: float, p: Dictionary) -> void:
	if p["glow"]:
		m._glow(w, r, p["gem"], pos, Vector3(1, 1, 1.6), 2.0, 8, 4)
	else:
		m._sph(w, r, Color("b8322a") if p["tier"] == 0 else p["trim"], pos, Vector3(1, 1, 1.5), true, 8)


## Floating crystal shards beside a blade.
static func _shards(m: Node3D, w: Node3D, c: Vector3, p: Dictionary, count: int) -> void:
	for k in count:
		var sx := -1.0 if k % 2 == 0 else 1.0
		var pos := c + Vector3(sx * (0.15 + 0.03 * k), (k - count * 0.5) * 0.16, 0)
		m._glow(w, 0.026, p["gem"].lightened(0.2), pos, Vector3(0.7, 1.8, 0.7), 1.8, 4, 2)


# -----------------------------------------------------------------------------
# Hafted heads
# -----------------------------------------------------------------------------

static func _haft(m: Node3D, w: Node3D, y0: float, y1: float, r: float, p: Dictionary, long_grip: bool) -> void:
	var metal: bool = int(p["tier"]) >= 2
	var shaft: Color = p["dark"] if metal else p["wood"]
	m._cyl(w, r * 0.92, r, y1 - y0, shaft, Vector3(0, (y0 + y1) * 0.5, 0), Vector3.ZERO, metal, 8)
	# Leather grip around the hand, metal bands and a butt cap.
	var g0 := -0.16 if long_grip else -0.1
	_grip(m, w, g0, 0.12, r + 0.004, p)
	for y: float in [0.2, y1 - 0.18]:
		m._cyl(w, r + 0.008, r + 0.008, 0.024, p["gold"], Vector3(0, y, 0), Vector3.ZERO, true, 8)
	m._cyl(w, r + 0.006, r + 0.012, 0.05, p["gold"], Vector3(0, y0 - 0.02, 0), Vector3.ZERO, true, 8)


## A bearded axe head with its edge along +X (and -X when `double`).
static func _axe_head(m: Node3D, w: Node3D, c: Vector3, s: float, p: Dictionary, double: bool) -> void:
	var base := [Vector2(0.0, -0.08), Vector2(0.07, -0.065), Vector2(0.14, -0.19), Vector2(0.24, -0.25),
		Vector2(0.29, -0.13), Vector2(0.31, 0.02), Vector2(0.28, 0.15), Vector2(0.21, 0.23), Vector2(0.15, 0.16),
		Vector2(0.08, 0.06), Vector2(0.0, 0.07)]
	var sides: Array = [1.0, -1.0] if double else [1.0]
	for sx: float in sides:
		var pts := PackedVector2Array()
		for v: Vector2 in base:
			pts.append(Vector2(v.x * sx * s, v.y * s))
		m._shape(w, pts, 0.05 * s, p["steel"], c, Vector3.ZERO, true, Vector2(0.5, 0.85), 0.12)
		if p["glow"]:
			_glow_box(m, w, Vector3(0.016, 0.24 * s, 0.052 * s), p["gem"], c + Vector3(sx * 0.2 * s, 0, 0))
	# Socket around the haft.
	m._cyl(w, 0.046, 0.046, 0.18 * s, p["dark"], c, Vector3.ZERO, true, 8)
	m._cyl(w, 0.05, 0.05, 0.025, p["gold"], c + Vector3(0, 0.09 * s, 0), Vector3.ZERO, true, 8)
	m._cyl(w, 0.05, 0.05, 0.025, p["gold"], c + Vector3(0, -0.09 * s, 0), Vector3.ZERO, true, 8)


## A big war hammer head: bevelled block, round striking face, back spike.
static func _hammer_head(m: Node3D, w: Node3D, c: Vector3, s: float, p: Dictionary) -> void:
	m._shape(w, _octagon(0.16 * s, 0.09 * s, 0.035 * s), 0.17 * s, p["steel"], c, Vector3.ZERO, true, Vector2(0.86, 0.82), 0.62)
	for sx: float in [-1.0, 1.0]:
		m._box(w, Vector3(0.02, 0.19 * s, 0.19 * s), p["gold"], c + Vector3(sx * 0.09 * s, 0, 0), Vector3.ZERO, true)
	m._cyl(w, 0.085 * s, 0.09 * s, 0.05, p["dark"], c + Vector3(0.18 * s, 0, 0), Vector3(0, 0, 90), true, 8)
	_prism_dir(m, w, Vector3(0.07, 0.2, 0.07), p["dark"], c + Vector3(-0.24 * s, 0, 0), Vector3(-1, 0, 0), true)
	m._prism(w, Vector3(0.06, 0.14, 0.06), p["steel"], c + Vector3(0, 0.15 * s, 0), Vector3.ZERO, true)
	if p["glow"]:
		m._glow(w, 0.03, p["gem"], c + Vector3(0, 0, 0.09 * s), Vector3(1, 1, 0.4), 2.2, 8, 4)
		m._glow(w, 0.03, p["gem"], c + Vector3(0, 0, -0.09 * s), Vector3(1, 1, 0.4), 2.2, 8, 4)


## A spiked maul: a heavy tapered head with iron bands and spikes.
static func _maul_head(m: Node3D, w: Node3D, y: float, s: float, p: Dictionary) -> void:
	var h := 0.4 * s
	var c := Vector3(0, y + h * 0.5, 0)
	m._cyl(w, 0.12 * s, 0.075 * s, h, p["dark"], c, Vector3.ZERO, true, 10)
	m._sph(w, 0.12 * s, p["dark"], c + Vector3(0, h * 0.5, 0), Vector3(1, 0.5, 1), true, 10)
	for t: float in [-0.35, 0.05, 0.4]:
		var r := lerpf(0.075, 0.12, t + 0.5) * s + 0.006
		m._cyl(w, r, r, 0.03, p["gold"], c + Vector3(0, t * h, 0), Vector3.ZERO, true, 10)
	for ring in 2:
		var yy := c.y + (-0.12 + ring * 0.26) * h * 1.6
		var r2 := lerpf(0.075, 0.12, (yy - y) / h) * s
		for k in 6:
			var a := deg_to_rad(k * 60.0 + ring * 30.0)
			var d := Vector3(sin(a), 0, cos(a))
			_cone_dir(m, w, 0.03 * s, 0.1 * s, p["steel"], Vector3(0, yy, 0) + d * r2, d)
	_cone_dir(m, w, 0.035 * s, 0.12 * s, p["steel"], c + Vector3(0, h * 0.5 + 0.05, 0), Vector3.UP)
	if p["glow"]:
		m._glow(w, 0.04, p["gem"], c + Vector3(0, 0, 0.1 * s), Vector3(1, 1.3, 0.5), 2.0, 8, 4)


# -----------------------------------------------------------------------------
# Staffs (magiker)
# -----------------------------------------------------------------------------

## The staff in frame `w` (hand at the origin, +Y up). Sets m._orbit for
## floating shards that the model turns every frame.
static func staff(m: Node3D, w: Node3D, design: String, e: Dictionary) -> void:
	var p := palette(m, e, design)
	var accent: Color = p["gold"]
	var gem: Color = p["gem"]
	var top := 0.72
	var head := Vector3(0, 0.98, 0)
	var shards := 3 + int(p["tier"]) * 2
	match design:
		"rot":
			_knotted_shaft(m, w, -1.1, top + 0.05, Color("5a3a22"), p)
			# Roots twist up into a cage that holds a green stone, with leaves.
			for k in 4:
				var a := TAU * k / 4.0
				var pts := []
				for i in 6:
					var t := i / 5.0
					var r := sin(t * PI) * 0.11 + 0.02
					var ang := a + t * 1.6
					pts.append(Vector3(cos(ang) * r, top + t * 0.36, sin(ang) * r))
				m._tube(w, pts, [0.026, 0.022, 0.018, 0.014, 0.01, 0.004], Color("5a3a22"), false, 5)
			gem = Color("8aff8a").lerp(gem, 0.3)
			_crystal(m, w, head + Vector3(0, -0.06, 0), 0.06, gem)
			for k in 5:
				var a := TAU * k / 5.0 + 0.4
				m._shape(w, _leaf(0.09), 0.01, Color("5f9a3a").lerp(p["steel"], 0.1), Vector3(cos(a) * 0.08, top + 0.04 + (k % 2) * 0.12, sin(a) * 0.08),
					Vector3(0, -rad_to_deg(a), -60.0 + (k % 3) * 20.0), false, Vector2(0.7, 0.9), 0.3)
		"kule":
			_banded_shaft(m, w, -1.1, top, p)
			m._cyl(w, 0.045, 0.03, 0.1, accent, Vector3(0, top + 0.04, 0), Vector3.ZERO, true, 10)
			for k in 4:
				var a := TAU * k / 4.0 + PI * 0.25
				var pts := [Vector3(cos(a) * 0.03, top + 0.08, sin(a) * 0.03), Vector3(cos(a) * 0.11, top + 0.16, sin(a) * 0.11),
					Vector3(cos(a) * 0.12, top + 0.28, sin(a) * 0.12), Vector3(cos(a) * 0.06, top + 0.36, sin(a) * 0.06)]
				m._tube(w, pts, [0.02, 0.018, 0.014, 0.006], accent, true, 5)
			m._glow(w, 0.095 + 0.01 * p["tier"], gem, Vector3(0, top + 0.24, 0), Vector3.ONE, 2.4, 12, 6)
			head = Vector3(0, top + 0.24, 0)
		"hodeskalle", "drageskalle":
			_twisted_shaft(m, w, -1.1, top + 0.04, Color("3a2a24"), p)
			var big := design == "drageskalle"
			var hc := Vector3(0, top + 0.17, 0)
			var bone: Color = BONE.lerp(p["steel"], 0.2)
			m._sph(w, 0.1 if big else 0.085, bone, hc, Vector3(1.0, 0.92, 1.05 if not big else 1.25), false, 12)
			m._box(w, Vector3(0.09, 0.05, 0.12 if not big else 0.2), bone.darkened(0.08), hc + Vector3(0, -0.07, 0.03 if not big else 0.07))
			if big:
				for k in 4:
					m._prism(w, Vector3(0.015, 0.03, 0.015), Color("f6efe0"), hc + Vector3(-0.03 + k * 0.02, -0.1, 0.12), Vector3(180, 0, 0))
			for sx: float in [-1.0, 1.0]:
				m._sph(w, 0.022, Color("1a1214"), hc + Vector3(sx * 0.035, 0.0, 0.075 if not big else 0.09), Vector3.ONE, false, 6)
				m._glow(w, 0.014, gem, hc + Vector3(sx * 0.035, 0.0, 0.09 if not big else 0.105), Vector3.ONE, 2.4, 6, 3)
				var horn := [hc + Vector3(sx * 0.07, 0.04, -0.02), hc + Vector3(sx * 0.15, 0.08, -0.06),
					hc + Vector3(sx * 0.18, 0.18, -0.1), hc + Vector3(sx * 0.14, 0.27, -0.08)]
				m._tube(w, horn, [0.03, 0.024, 0.014, 0.003] if big else [0.022, 0.018, 0.01, 0.003], p["dark"].lightened(0.1), false, 6)
			# Hanging trinkets.
			for sx: float in [-1.0, 1.0]:
				m._cyl(w, 0.004, 0.004, 0.14, Color("3b2516"), hc + Vector3(sx * 0.07, -0.14, 0), Vector3.ZERO, false, 4)
				m._sph(w, 0.018, accent, hc + Vector3(sx * 0.07, -0.22, 0), Vector3.ONE, true, 6)
			head = hc + Vector3(0, 0.08, 0)
		"isspir", "glasspir":
			_banded_shaft(m, w, -1.1, top, p)
			var ice: Color = p["steel"].lightened(0.1) if design == "isspir" else p["steel"]
			if design == "isspir":
				ice = Color("cfeeff").lerp(p["steel"], 0.2)
			m._cyl(w, 0.05, 0.035, 0.08, accent, Vector3(0, top + 0.03, 0), Vector3.ZERO, true, 8)
			_crystal(m, w, Vector3(0, top + 0.26, 0), 0.07, ice, 2.6)
			for k in 5:
				var a := TAU * k / 5.0
				var d := Vector3(cos(a) * 0.55, 1.0, sin(a) * 0.55).normalized()
				_crystal_dir(m, w, Vector3(cos(a) * 0.04, top + 0.1, sin(a) * 0.04) + d * 0.06, d, 0.035, ice)
			m._glow(w, 0.045, gem, Vector3(0, top + 0.18, 0), Vector3.ONE, 2.4, 8, 4)
			head = Vector3(0, top + 0.22, 0)
		"slange":
			_banded_shaft(m, w, -1.1, top + 0.1, p)
			var snake: Color = Color("4a8a4a").lerp(p["steel"], 0.35)
			var coil := []
			var radii := []
			for i in 22:
				var t := i / 21.0
				var a := t * TAU * 2.2
				coil.append(Vector3(cos(a) * 0.05, top - 0.25 + t * 0.48, sin(a) * 0.05))
				radii.append(lerpf(0.012, 0.026, sin(t * PI * 0.9)))
			m._tube(w, coil, radii, snake, false, 6)
			var hd: Vector3 = coil[coil.size() - 1] + Vector3(0, 0.05, 0.03)
			m._sph(w, 0.04, snake, hd, Vector3(0.9, 0.7, 1.4), false, 8)
			for sx: float in [-1.0, 1.0]:
				m._sph(w, 0.008, Color("ffd84a"), hd + Vector3(sx * 0.024, 0.016, 0.03), Vector3.ONE, false, 4)
			# Fangs over a gem held in the mouth.
			m._glow(w, 0.04, gem, hd + Vector3(0, -0.01, 0.075), Vector3.ONE, 2.4, 8, 4)
			head = hd + Vector3(0, 0, 0.07)
		"nordlys":
			_banded_shaft(m, w, -1.1, top + 0.04, p, true)
			var ring := []
			for i in 16:
				var a := TAU * i / 16.0
				ring.append(Vector3(sin(a) * 0.15, top + 0.26 + cos(a) * 0.15, 0))
			m._tube(w, ring, [0.016], accent, true, 6, Vector3.ZERO, Vector3.ZERO, true)
			for sx: float in [-1.0, 1.0]:
				m._shape(w, _wing(sx, 0.2), 0.016, accent, Vector3(sx * 0.13, top + 0.2, 0), Vector3(0, 0, sx * -10.0), true, Vector2(0.8, 0.8), 0.5)
			m._glow(w, 0.07, gem, Vector3(0, top + 0.26, 0), Vector3.ONE, 2.4, 10, 5)
			head = Vector3(0, top + 0.26, 0)
		"halvmane":
			_banded_shaft(m, w, -1.1, top, p)
			var moon := arc_outline(0.19, 140.0, -0.08)
			m._shape(w, moon, 0.03, Color("e8e4f6").lerp(p["steel"], 0.3), Vector3(0, top + 0.2, 0), Vector3(0, 0, -90), true, Vector2(0.75, 0.75), 0.4)
			m._cyl(w, 0.04, 0.03, 0.12, accent, Vector3(0, top + 0.04, 0), Vector3.ZERO, true, 8)
			m._glow(w, 0.055, gem, Vector3(0, top + 0.2, 0), Vector3.ONE, 2.4, 10, 5)
			head = Vector3(0, top + 0.2, 0)
		"flamme":
			_banded_shaft(m, w, -1.1, top, p, true)
			# A small brazier cage with fire inside.
			var cup := Vector3(0, top + 0.1, 0)
			m._cyl(w, 0.09, 0.05, 0.08, p["dark"], cup, Vector3.ZERO, true, 10)
			m._cyl(w, 0.095, 0.095, 0.02, accent, cup + Vector3(0, 0.04, 0), Vector3.ZERO, true, 10)
			for k in 4:
				var a := TAU * k / 4.0
				var pts := [cup + Vector3(cos(a) * 0.09, 0.04, sin(a) * 0.09), cup + Vector3(cos(a) * 0.1, 0.16, sin(a) * 0.1),
					cup + Vector3(cos(a) * 0.03, 0.27, sin(a) * 0.03)]
				m._tube(w, pts, [0.012, 0.01, 0.006], p["dark"], true, 5)
			var fire := Color("ff9a3a")
			m._glow(w, 0.07, fire, cup + Vector3(0, 0.1, 0), Vector3(1, 1.3, 1), 2.6, 8, 4)
			m._glow(w, 0.045, Color("ffe08a"), cup + Vector3(0, 0.16, 0), Vector3(1, 1.5, 1), 2.6, 8, 4)
			gem = fire
			head = cup + Vector3(0, 0.12, 0)
		"sol":
			_banded_shaft(m, w, -1.1, top, p, true)
			var sc := Vector3(0, top + 0.22, 0)
			m._shape(w, _star(12, 0.17, 0.11), 0.025, accent, sc, Vector3.ZERO, true, Vector2(0.75, 0.75), 0.4)
			m._cyl(w, 0.1, 0.1, 0.035, p["steel"].lightened(0.1), sc, Vector3(90, 0, 0), true, 14)
			m._glow(w, 0.06, gem.lerp(Color("ffe08a"), 0.5), sc, Vector3(1, 1, 0.8), 2.4, 10, 5)
			m._cyl(w, 0.04, 0.03, 0.12, accent, Vector3(0, top + 0.04, 0), Vector3.ZERO, true, 8)
			head = sc
		"stjerne":
			_banded_shaft(m, w, -1.1, top, p, true)
			var stc := Vector3(0, top + 0.24, 0)
			m._shape(w, _star(5, 0.17, 0.07), 0.04, p["steel"], stc, Vector3.ZERO, true, Vector2(0.6, 0.6), 0.3)
			m._glow(w, 0.06, gem, stc, Vector3(1, 1, 1), 2.6, 10, 5)
			var ring := []
			for i in 16:
				var a := TAU * i / 16.0
				ring.append(Vector3(sin(a) * 0.2, cos(a) * 0.2, 0))
			m._tube(w, ring, [0.008], accent, true, 4, stc, Vector3(0, 0, 0), true)
			m._cyl(w, 0.04, 0.03, 0.12, accent, Vector3(0, top + 0.04, 0), Vector3.ZERO, true, 8)
			head = stc
			shards += 2
		_:
			# krystall: a crescent cradle around a floating crystal.
			_banded_shaft(m, w, -1.1, top - 0.03, p)
			m._cyl(w, 0.05, 0.03, 0.12, accent, Vector3(0, 0.74, 0), Vector3.ZERO, true, 10)
			var arc := []
			var radii := []
			for i in 11:
				var a := deg_to_rad(160.0 + i * 22.0)
				arc.append(Vector3(cos(a) * 0.15, 0.98 + sin(a) * 0.15, 0))
				radii.append(0.024 - absf(i - 5) * 0.0025)
			m._tube(w, arc, radii, accent, true, 6)
			for k in int(p["tier"]) + 1:
				var ang := deg_to_rad(90.0 + (k - p["tier"] * 0.5) * 70.0)
				m._prism(w, Vector3(0.05, 0.14 + 0.03 * p["tier"], 0.03), accent, Vector3(cos(ang) * 0.2, 0.98 + sin(ang) * 0.2, 0),
					Vector3(0, 0, rad_to_deg(ang) - 90.0), true)
			_crystal(m, w, head, 0.06 + 0.012 * p["tier"], gem, 2.4)
	# Floating shards around the head (turned by the model).
	var orbit := Node3D.new()
	orbit.position = head
	w.add_child(orbit)
	m._orbit = orbit
	for k in shards:
		var a := float(k) / float(shards) * TAU
		m._glow(orbit, 0.016, gem.lightened(0.3), Vector3(cos(a) * 0.14, sin(a * 2.0) * 0.03, sin(a) * 0.14), Vector3.ONE, 2.0, 6, 4)


static func _banded_shaft(m: Node3D, w: Node3D, y0: float, y1: float, p: Dictionary, metal: bool = false) -> void:
	var col: Color = p["dark"] if metal else p["wood"]
	m._cyl(w, 0.026, 0.032, y1 - y0, col, Vector3(0, (y0 + y1) * 0.5, 0), Vector3.ZERO, metal, 8)
	for y: float in [y0 + 0.1, -0.55, -0.12, 0.12, y1 - 0.25]:
		m._cyl(w, 0.036, 0.036, 0.03, p["gold"], Vector3(0, y, 0), Vector3.ZERO, true, 8)
	m._cyl(w, 0.02, 0.035, 0.06, p["gold"], Vector3(0, y0, 0), Vector3.ZERO, true, 8)


## A crooked wooden shaft with knots.
static func _knotted_shaft(m: Node3D, w: Node3D, y0: float, y1: float, col: Color, p: Dictionary) -> void:
	var pts := []
	var radii := []
	var n := 9
	for i in n + 1:
		var t := float(i) / n
		pts.append(Vector3(sin(t * 9.0) * 0.018, lerpf(y0, y1, t), cos(t * 7.0) * 0.015))
		radii.append(lerpf(0.026, 0.034, t) + (0.008 if i % 3 == 1 else 0.0))
	m._tube(w, pts, radii, col, false, 6)
	for i in [2, 5, 7]:
		m._sph(w, 0.034, col.darkened(0.15), pts[i], Vector3(1, 0.7, 1), false, 6)
	m._cyl(w, 0.036, 0.036, 0.1, p["wrap"], Vector3(0, 0, 0), Vector3.ZERO, false, 8)


## Two strands twisted around each other.
static func _twisted_shaft(m: Node3D, w: Node3D, y0: float, y1: float, col: Color, p: Dictionary) -> void:
	for strand in 2:
		var pts := []
		var n := 24
		for i in n + 1:
			var t := float(i) / n
			var a := t * TAU * 3.0 + strand * PI
			pts.append(Vector3(cos(a) * 0.016, lerpf(y0, y1, t), sin(a) * 0.016))
		m._tube(w, pts, [0.02], col.lightened(0.06 * strand), false, 5)
	m._cyl(w, 0.036, 0.036, 0.12, p["wrap"], Vector3(0, 0, 0), Vector3.ZERO, false, 8)
	m._cyl(w, 0.03, 0.03, 0.03, p["gold"], Vector3(0, y1, 0), Vector3.ZERO, true, 8)


## A glowing double-pointed crystal.
static func _crystal(m: Node3D, w: Node3D, pos: Vector3, r: float, col: Color, energy: float = 2.4) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 4
	mesh.rings = 2
	m._add(w, mesh, col, pos, Vector3(0, 45, 0), Vector3(1, 1.7, 1), false, energy)


static func _crystal_dir(m: Node3D, w: Node3D, pos: Vector3, dir: Vector3, r: float, col: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 4
	mesh.rings = 2
	m._add(w, mesh, col, pos, _euler_to(dir), Vector3(1, 2.2, 1), false, 1.6)


# -----------------------------------------------------------------------------
# Bows (jeger)
# -----------------------------------------------------------------------------

## The bow in frame `w` (the bow hand; limbs along Y, the string toward -Z).
static func bow(m: Node3D, w: Node3D, design: String, e: Dictionary) -> void:
	var p := palette(m, e, design)
	var accent: Color = p["gold"]
	var gem: Color = p["gem"]
	var half := 0.6
	var bend := 0.13
	var recurve := 0.0
	var r0 := 0.032
	var r1 := 0.014
	var col: Color = WOOD.lightened(0.12)
	if not e.is_empty():
		col = col.lerp(e["col"], 0.45)
	match design:
		"kortbue":
			half = 0.46; bend = 0.11; r0 = 0.03
		"langbue":
			half = 0.8; bend = 0.11; r0 = 0.03; r1 = 0.012
		"recurve", "runebue":
			recurve = 0.9
		"hornbue":
			half = 0.52; bend = 0.16; recurve = 1.5; r0 = 0.038
			col = Color("3a2a22").lerp(col, 0.25)
		"krystallbue", "glassbue":
			recurve = 0.7; col = p["steel"]
		"vingebue":
			half = 0.62; recurve = 0.5; col = Color("f0ece2").lerp(col, 0.3)
		"beinbue":
			half = 0.58; recurve = 0.6; col = BONE.lerp(col, 0.15)
		"stalbue":
			recurve = 1.0; col = p["steel"]; r0 = 0.028
		"ildbue":
			recurve = 0.9; col = Color("3a2a26").lerp(col, 0.2)
		"dragebue":
			half = 0.66; bend = 0.15; recurve = 1.2; r0 = 0.038; col = Color("6a2a22").lerp(col, 0.3)
		"stjernebue":
			half = 0.64; recurve = 0.8; col = GOLD.lerp(col, 0.35)
	var pts := []
	var radii := []
	var steps := 9
	for i in steps * 2 + 1:
		var t := float(i - steps) / steps
		var y := t * half
		var z := bend * (1.0 - t * t) - bend * 0.85
		var at := absf(t)
		if recurve > 0.0 and at > 0.72:
			z += (at - 0.72) * (at - 0.72) * 4.0 * recurve * 0.25 + (at - 0.72) * recurve * 0.25
		pts.append(Vector3(0, y, z))
		radii.append(lerpf(r0, r1, at))
	var metal := design in ["stalbue", "stjernebue", "krystallbue", "glassbue"]
	m._tube(w, pts, radii, col, metal, 6)
	var mid: Vector3 = pts[steps]
	var top: Vector3 = pts[pts.size() - 1]
	var bottom: Vector3 = pts[0]
	# Grip with brass bands.
	m._cyl(w, 0.033, 0.033, 0.15, LEATHER_DARK, mid, Vector3.ZERO, false, 8)
	for y: float in [-0.085, 0.085]:
		m._cyl(w, 0.036, 0.036, 0.016, accent, mid + Vector3(0, y, 0), Vector3.ZERO, true, 8)
	# String.
	m._cyl(w, 0.004, 0.004, top.distance_to(bottom), Color("f3ecd8"), (top + bottom) * 0.5,
		Vector3(rad_to_deg(atan2(top.z - bottom.z, top.y - bottom.y)), 0, 0), false, 4)
	# Tips and decoration per design.
	for end: int in [0, pts.size() - 1]:
		var tip: Vector3 = pts[end]
		var up := 1.0 if end > 0 else -1.0
		match design:
			"beinbue", "dragebue":
				_cone_dir(m, w, 0.018, 0.09, BONE, tip, Vector3(0, up, 0.6).normalized())
			"krystallbue", "glassbue", "stjernebue":
				if design == "stjernebue":
					m._shape(w, _star(5, 0.06, 0.025), 0.02, accent, tip + Vector3(0, up * 0.03, 0), Vector3(0, 90, 0), true, Vector2(0.6, 0.6), 0.3)
				m._glow(w, 0.026, gem, tip + Vector3(0, up * 0.03, 0), Vector3(1, 1.6, 1), 2.4, 6, 3)
			"ildbue":
				m._glow(w, 0.03, Color("ff9a3a"), tip, Vector3(1, 1.8, 1), 2.6, 6, 3)
			"vingebue":
				_feather(m, w, tip + Vector3(0, -up * 0.02, 0.02), up, 0.13, Color("f6f2e8"))
			_:
				m._sph(w, 0.016, accent, tip, Vector3.ONE, true, 6)
				if p["glow"]:
					m._glow(w, 0.024, gem, tip, Vector3.ONE, 2.2, 6, 3)
	match design:
		"hornbue":
			for k in [-6, -3, 3, 6]:
				var q: Vector3 = pts[steps + k]
				m._cyl(w, 0.034, 0.034, 0.02, BONE, q, Vector3.ZERO, false, 6)
		"runebue":
			for k in [-6, -4, 4, 6]:
				var q: Vector3 = pts[steps + k]
				if p["glow"]:
					m._glow(w, 0.014, gem, q + Vector3(0, 0, 0.02), Vector3(1, 1.6, 0.6), 2.2, 6, 3)
				else:
					m._box(w, Vector3(0.02, 0.03, 0.01), accent, q + Vector3(0, 0, 0.024), Vector3.ZERO, true)
		"krystallbue", "glassbue":
			for k in [-5, 5]:
				_crystal_dir(m, w, pts[steps + k] + Vector3(0, 0, 0.03), Vector3(0, signf(k), 0.8).normalized(), 0.03, col.lightened(0.15))
			m._glow(w, 0.03, gem, mid + Vector3(0, 0, 0.04), Vector3.ONE, 2.4, 8, 4)
		"vingebue":
			for k in [-7, -5, -3, 3, 5, 7]:
				var q: Vector3 = pts[steps + k]
				_feather(m, w, q + Vector3(0, 0, 0.02), signf(k), 0.11 + absf(k) * 0.008, Color("f6f2e8").lerp(p["trim"], 0.15))
		"beinbue":
			for k in [-6, -3, 0, 3, 6]:
				m._sph(w, 0.03, BONE.darkened(0.08), pts[steps + k], Vector3(1, 0.8, 1), false, 6)
		"stalbue":
			m._cyl(w, 0.07, 0.07, 0.02, accent, mid + Vector3(0, 0, 0.03), Vector3(90, 0, 0), true, 10)
			for k in [-6, 6]:
				_prism_dir(m, w, Vector3(0.025, 0.06, 0.025), p["dark"], pts[steps + k] + Vector3(0, 0, 0.03), Vector3(0, 0, 1), true)
		"ildbue":
			for k in [-6, -3, 3, 6]:
				var q: Vector3 = pts[steps + k]
				m._shape(w, _flame(0.07), 0.012, Color("ff7a2a"), q + Vector3(0, 0, 0.03), Vector3(0, -90, signf(k) * -30.0), false,
					Vector2(0.7, 0.7), 0.3, 1.8)
		"dragebue":
			for k in [-7, -5, -3, 3, 5, 7]:
				var q: Vector3 = pts[steps + k]
				_prism_dir(m, w, Vector3(0.022, 0.06, 0.02), BONE, q + Vector3(0, 0, 0.03), Vector3(0, signf(k) * 0.6, 1).normalized(), false)
			m._sph(w, 0.045, col.darkened(0.1), mid + Vector3(0, 0, 0.04), Vector3(0.8, 1.1, 1.2), false, 8)
			for sx: float in [-1.0, 1.0]:
				m._glow(w, 0.01, Color("ffb84a"), mid + Vector3(sx * 0.02, 0.02, 0.085), Vector3.ONE, 2.4, 4, 2)
		"stjernebue":
			m._glow(w, 0.035, gem, mid + Vector3(0, 0, 0.04), Vector3.ONE, 2.4, 8, 4)


static func _feather(m: Node3D, w: Node3D, pos: Vector3, up: float, length: float, col: Color) -> void:
	var outline := PackedVector2Array([Vector2(0, 0), Vector2(0.025, length * 0.3), Vector2(0.03, length * 0.75),
		Vector2(0.0, length), Vector2(-0.01, length * 0.6)])
	m._shape(w, outline, 0.008, col, pos, Vector3(0, -90, 0) if up > 0.0 else Vector3(180, -90, 0), false, Vector2(0.8, 0.9), 0.5)


# -----------------------------------------------------------------------------
# Small shapes
# -----------------------------------------------------------------------------

static func _octagon(hx: float, hy: float, chamfer: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-hx + chamfer, -hy), Vector2(hx - chamfer, -hy), Vector2(hx, -hy + chamfer),
		Vector2(hx, hy - chamfer), Vector2(hx - chamfer, hy), Vector2(-hx + chamfer, hy), Vector2(-hx, hy - chamfer),
		Vector2(-hx, -hy + chamfer)])


static func _star(points: int, outer: float, inner: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points * 2:
		var a := PI * 0.5 + PI * i / points
		var r := outer if i % 2 == 0 else inner
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


static func _leaf(length: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, 0), Vector2(length * 0.35, length * 0.35), Vector2(length * 0.25, length * 0.75),
		Vector2(0, length), Vector2(-length * 0.25, length * 0.75), Vector2(-length * 0.35, length * 0.35)])


static func _flame(length: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-0.02, 0), Vector2(0.025, 0), Vector2(0.03, length * 0.45), Vector2(0.01, length * 0.6),
		Vector2(0.015, length), Vector2(-0.01, length * 0.65), Vector2(-0.025, length * 0.4)])


## A feathered wing reaching out to side `sx` (for guards and scepters).
static func _wing(sx: float, span: float) -> PackedVector2Array:
	var base := [Vector2(0, -0.02), Vector2(0.35, -0.06), Vector2(0.75, 0.05), Vector2(1.0, 0.32), Vector2(0.8, 0.26),
		Vector2(0.85, 0.42), Vector2(0.62, 0.3), Vector2(0.62, 0.45), Vector2(0.4, 0.28), Vector2(0.3, 0.38), Vector2(0.12, 0.16)]
	var out := PackedVector2Array()
	for v: Vector2 in base:
		out.append(Vector2(v.x * sx * span * 0.5, v.y * span * 0.5))
	return out


## A crescent moon (horns toward -X before turning): the outer arc of a
## circle and the arc of a second circle shifted by `shift` (< 0) that meets
## it at the horn tips.
static func arc_outline(r_outer: float, half_angle: float, shift: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var steps := 12
	for i in steps + 1:
		var a := deg_to_rad(lerpf(-half_angle, half_angle, float(i) / steps))
		out.append(Vector2(cos(a), sin(a)) * r_outer)
	var tip := out[steps]
	var c2 := Vector2(shift, 0)
	var r2 := (tip - c2).length()
	var b := atan2(tip.y, tip.x - shift)
	for i in range(1, steps):
		var a := lerpf(b, -b, float(i) / steps)
		out.append(c2 + Vector2(cos(a), sin(a)) * r2)
	return out


## A glowing bar (rune lines, glowing edges).
static func _glow_box(m: Node3D, w: Node3D, size: Vector3, col: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi: MeshInstance3D = m._add(w, mesh, col, pos, rot, Vector3.ONE, false, 2.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A prism (pointing along its +Y) turned to point along `dir`.
static func _prism_dir(m: Node3D, w: Node3D, size: Vector3, col: Color, pos: Vector3, dir: Vector3, metal: bool) -> void:
	m._prism(w, size, col, pos, _euler_to(dir.normalized()), metal)


## A cone (spike) from `pos` pointing along `dir`.
static func _cone_dir(m: Node3D, w: Node3D, r: float, length: float, col: Color, pos: Vector3, dir: Vector3) -> void:
	var d := dir.normalized()
	m._cyl(w, 0.0, r, length, col, pos + d * length * 0.5, _euler_to(d), true, 6)


## Euler angles (degrees, Godot's YXZ order) that turn +Y to `d`.
static func _euler_to(d: Vector3) -> Vector3:
	d = d.normalized()
	var pitch := acos(clampf(d.y, -1.0, 1.0))
	var yaw := atan2(d.x, d.z)
	return Vector3(rad_to_deg(pitch), rad_to_deg(yaw), 0)


## Evenly spread directions on a sphere.
static func _sphere_dirs(count: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var golden := PI * (3.0 - sqrt(5.0))
	for i in count:
		var y := 1.0 - (float(i) + 0.5) / count * 2.0
		var r := sqrt(1.0 - y * y)
		var a := golden * i
		out.append(Vector3(cos(a) * r, y, sin(a) * r))
	return out
