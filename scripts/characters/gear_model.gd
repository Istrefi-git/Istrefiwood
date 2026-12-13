extends RefCounted
## Draws the worn gear on the hero (called by character_model.gd). Every
## equipped slot adds real parts to the body, so it is seen when walking and
## in battle. Phase 11: every piece has a design (gear_designs.gd), so a new
## helmet or amulet changes the silhouette, not just the colour:
##   hjelm        nasal, full, horned, winged, spiked, crowned, visored and
##                dragon helms; hoods, pointed hats, circlets, wolf hoods,
##                feathered hats, crowned hoods and masks
##   brystpanser  plate, chain, scale, surcoat, spiked and ornate plate;
##                robes with runes, fur, stars or sashes; leather vests
##                with studs, fur, scales or a capelet
##   bukser       leg armour (tassets or straps on some)
##   stovler      boots (pointed sabatons or fur cuffs on some)
##   hansker      gauntlets (flared cuffs or claws on some)
##   skjold       heater, kite, round, tower, sun and spiked shields
##   tilbehor     amulets and necklaces with many pendants, or a ring
## `gear` (set by gear_look.gd) per slot: {col, trim, tier 0..2, icon,
## design, level, glow, frost, rarity}. tier: 0 = level 1-15, 1 = 16-30,
## 2 = above 30.

const WeaponModel := preload("res://scripts/characters/weapon_model.gd")

const THIGH := 0.46
const SHIN := 0.43
const UPPER_ARM := 0.3
const FOREARM := 0.27
const FROST := Color("8fd8ff")
const GOLD := Color("e3b448")
const BONE := Color("e8dcc0")
const DARK := Color("15110f")
const FUR := Color("9a7a58")


static func entry(m: Node3D, slot: String) -> Dictionary:
	return m.gear.get(slot, {})


static func has(m: Node3D, slot: String) -> bool:
	return m.gear.has(slot)


## Colour of glowing trim: ice-blue for frost gear, else the rarity colour.
static func glow_color(e: Dictionary) -> Color:
	return FROST if e.get("frost", false) else Color(e.get("trim", GOLD)).lightened(0.2)


static func _glows(e: Dictionary) -> bool:
	return e.get("glow", false) or e.get("frost", false) or int(e.get("tier", 0)) >= 2


## A small variant (0..2) for slots without named designs, by item level.
static func _variant(e: Dictionary) -> int:
	return (int(e.get("level", 1)) / 5) % 3


# -----------------------------------------------------------------------------
# Head
# -----------------------------------------------------------------------------

## A helmet or hood on the head (hair is drawn by the model as usual).
static func head(m: Node3D, c: Vector3) -> void:
	var e := entry(m, "hjelm")
	var col: Color = e["col"]
	var trim: Color = e["trim"]
	var tier: int = e["tier"]
	var design := str(e.get("design", ""))
	if str(e["icon"]) == "hood":
		_hood(m, c, col, trim, tier, e, design)
	else:
		_helm(m, c, col, trim, tier, e, design)


static func _dome(m: Node3D, c: Vector3, col: Color, trim: Color, height: float = 0.82) -> void:
	var h: Node3D = m._head
	m._sph(h, 0.158, col, c + Vector3(0, 0.065, -0.012), Vector3(1.0, height, 1.04), true, 16)
	m._cyl(h, 0.158, 0.158, 0.032, trim, c + Vector3(0, 0.072, -0.01), Vector3.ZERO, true, 16)


static func _cheeks(m: Node3D, c: Vector3, col: Color, trim: Color, tier: int) -> void:
	var h: Node3D = m._head
	for sx: float in [-1.0, 1.0]:
		m._box(h, Vector3(0.03, 0.13, 0.1), col, c + Vector3(sx * 0.14, -0.04, 0.03), Vector3(0, 0, sx * 6.0), true)
		if tier >= 1:
			m._box(h, Vector3(0.02, 0.08, 0.07), trim, c + Vector3(sx * 0.153, -0.01, 0.03), Vector3(0, 0, sx * 6.0), true)


static func _rivets(m: Node3D, c: Vector3, col: Color, y: float, r: float, count: int) -> void:
	for k in count:
		var a := TAU * k / count
		m._sph(m._head, 0.011, col, c + Vector3(sin(a) * r, y, cos(a) * r * 1.03 - 0.01), Vector3.ONE, true, 6)


static func _helm(m: Node3D, c: Vector3, col: Color, trim: Color, tier: int, e: Dictionary, design: String) -> void:
	var h: Node3D = m._head
	var gc := glow_color(e)
	var glow := _glows(e)
	match design:
		"fullhjelm":
			# A closed great helm: eye slit, breaths and a cross on the face.
			m._cyl(h, 0.16, 0.165, 0.27, col, c + Vector3(0, 0.0, 0.0), Vector3.ZERO, true, 16)
			m._sph(h, 0.162, col.lightened(0.05), c + Vector3(0, 0.13, 0), Vector3(1, 0.42, 1), true, 16)
			m._box(h, Vector3(0.21, 0.024, 0.03), DARK, c + Vector3(0, 0.035, 0.155))
			m._box(h, Vector3(0.028, 0.19, 0.022), trim, c + Vector3(0, -0.01, 0.165), Vector3.ZERO, true)
			m._box(h, Vector3(0.25, 0.028, 0.022), trim, c + Vector3(0, 0.075, 0.16), Vector3.ZERO, true)
			m._cyl(h, 0.168, 0.168, 0.028, trim, c + Vector3(0, 0.075, 0), Vector3.ZERO, true, 16)
			for sx: float in [-1.0, 1.0]:
				for k in 3:
					m._sph(h, 0.009, DARK, c + Vector3(sx * 0.06, -0.05 - k * 0.028, 0.158), Vector3.ONE, false, 6)
			if tier >= 1:
				m._box(h, Vector3(0.03, 0.06 + 0.04 * tier, 0.24), trim, c + Vector3(0, 0.2, -0.01), Vector3.ZERO, true)
		"hornhjelm":
			_dome(m, c, col, trim)
			_cheeks(m, c, col, trim, tier)
			m._box(h, Vector3(0.03, 0.12, 0.03), col.lightened(0.08), c + Vector3(0, -0.005, 0.15), Vector3(-5, 0, 0), true)
			for sx: float in [-1.0, 1.0]:
				var pts := [c + Vector3(sx * 0.13, 0.1, 0.0), c + Vector3(sx * 0.24, 0.13, 0.03),
					c + Vector3(sx * 0.31, 0.24, 0.06), c + Vector3(sx * 0.28, 0.36, 0.08)]
				m._tube(h, pts, [0.04, 0.032, 0.02, 0.004], Color("efe4cc").lerp(col, 0.1), false, 7)
				m._cyl(h, 0.045, 0.045, 0.025, trim, c + Vector3(sx * 0.15, 0.105, 0.0), Vector3(0, 0, sx * 70.0), true, 8)
		"vingehjelm":
			_dome(m, c, col, trim, 0.86)
			m._box(h, Vector3(0.03, 0.12, 0.03), col.lightened(0.08), c + Vector3(0, -0.005, 0.15), Vector3(-5, 0, 0), true)
			var wing_col := Color("f2eee4").lerp(trim, 0.25) if tier < 2 else trim.lightened(0.15)
			for sx: float in [-1.0, 1.0]:
				m._shape(h, WeaponModel._wing(1.0, 0.36), 0.018, wing_col, c + Vector3(sx * 0.15, 0.06, 0.02),
					Vector3(0, 90, 0), true, Vector2(0.85, 0.85), 0.5)
		"pigghjelm":
			_dome(m, c, col.darkened(0.15), trim, 0.9)
			_cheeks(m, c, col.darkened(0.15), trim, tier)
			for k in 8:
				var a := TAU * k / 8.0
				var d := Vector3(sin(a) * 0.7, 0.75, cos(a) * 0.7).normalized()
				WeaponModel._cone_dir(m, h, 0.018, 0.08, col.lightened(0.15), c + Vector3(0, 0.08, -0.01) + d * 0.15, d)
			WeaponModel._cone_dir(m, h, 0.03, 0.14, col.lightened(0.15), c + Vector3(0, 0.19, -0.01), Vector3.UP)
		"kronehjelm":
			_dome(m, c, col, trim, 0.86)
			_cheeks(m, c, col, trim, tier)
			var gold := GOLD.lerp(trim, 0.3)
			m._cyl(h, 0.165, 0.17, 0.05, gold, c + Vector3(0, 0.12, -0.01), Vector3.ZERO, true, 16)
			for k in 8:
				var a := TAU * k / 8.0
				m._prism(h, Vector3(0.05, 0.07 + 0.02 * (k % 2), 0.02), gold, c + Vector3(sin(a) * 0.165, 0.18, cos(a) * 0.17 - 0.01),
					Vector3(0, rad_to_deg(a), 0), true)
			if glow:
				m._glow(h, 0.026, gc, c + Vector3(0, 0.12, 0.17), Vector3(1, 1.2, 0.5), 2.2, 8, 4)
			else:
				m._sph(h, 0.024, Color("b8322a"), c + Vector3(0, 0.12, 0.17), Vector3(1, 1.2, 0.5), true, 8)
		"visirhjelm":
			m._sph(h, 0.16, col, c + Vector3(0, 0.055, -0.01), Vector3(1.0, 0.95, 1.06), true, 16)
			# A pointed visor with breathing slits.
			m._prism(h, Vector3(0.2, 0.14, 0.17), col.lightened(0.06), c + Vector3(0, -0.01, 0.15), Vector3(90, 0, 0), true)
			for k in 3:
				m._box(h, Vector3(0.12 - k * 0.025, 0.012, 0.02), DARK, c + Vector3(0, 0.03 - k * 0.03, 0.2 - k * 0.012))
			for sx: float in [-1.0, 1.0]:
				m._cyl(h, 0.03, 0.03, 0.02, trim, c + Vector3(sx * 0.155, 0.02, 0.04), Vector3(0, 0, 90), true, 10)
			m._cyl(h, 0.165, 0.165, 0.025, trim, c + Vector3(0, -0.075, -0.01), Vector3.ZERO, true, 16)
			if tier >= 1:
				m._box(h, Vector3(0.026, 0.05, 0.22), trim, c + Vector3(0, 0.2, -0.02), Vector3.ZERO, true)
		"dragehjelm":
			_dome(m, c, col, trim, 0.9)
			_cheeks(m, c, col, trim, tier)
			# Spine plates along the crown and horns swept back.
			for k in 5:
				var z := 0.1 - k * 0.055
				m._prism(h, Vector3(0.02, 0.08 - absf(k - 1.5) * 0.012, 0.06), trim, c + Vector3(0, 0.2 - absf(k - 1) * 0.012, z),
					Vector3(-15, 0, 0), true)
			for sx: float in [-1.0, 1.0]:
				var pts := [c + Vector3(sx * 0.12, 0.1, -0.05), c + Vector3(sx * 0.16, 0.14, -0.15),
					c + Vector3(sx * 0.15, 0.2, -0.26), c + Vector3(sx * 0.12, 0.3, -0.32)]
				m._tube(h, pts, [0.03, 0.025, 0.016, 0.004], BONE.darkened(0.05), false, 6)
				for k in 2:
					m._prism(h, Vector3(0.02, 0.05, 0.02), BONE, c + Vector3(sx * (0.06 + k * 0.03), -0.11, 0.12), Vector3(180, 0, 0))
			if glow:
				for sx: float in [-1.0, 1.0]:
					m._glow(h, 0.012, gc, c + Vector3(sx * 0.05, 0.05, 0.16), Vector3(1.6, 1, 0.5), 2.2, 6, 3)
		_:
			# nesehjelm: a pointed nasal helm with rivets.
			_dome(m, c, col, trim, 0.86)
			m._cyl(h, 0.0, 0.08, 0.1, col.lightened(0.04), c + Vector3(0, 0.19, -0.012), Vector3.ZERO, true, 12)
			m._box(h, Vector3(0.032, 0.13, 0.03), col.lightened(0.08), c + Vector3(0, -0.01, 0.152), Vector3(-5, 0, 0), true)
			_rivets(m, c, trim.lightened(0.1), 0.072, 0.162, 10)
			if tier >= 1:
				_cheeks(m, c, col, trim, tier)
	if glow and design in ["fullhjelm", "hornhjelm", "nesehjelm", "pigghjelm", "visirhjelm", ""]:
		m._glow(h, 0.022, gc, c + Vector3(0, 0.1, 0.165), Vector3(1, 1.3, 0.5), 2.2, 8, 4)


static func _hood_base(m: Node3D, c: Vector3, col: Color, trim: Color, tier: int, peak: float = 1.0) -> void:
	var h: Node3D = m._head
	m._sph(h, 0.165, col, c + Vector3(0, 0.045, -0.03), Vector3(1.0, 0.92, 1.1), false, 16)
	m._cyl(h, 0.13, 0.2 + 0.02 * tier, 0.14, col.darkened(0.06), c + Vector3(0, -0.1, -0.05), Vector3.ZERO, false, 14)
	m._prism(h, Vector3(0.16, (0.22 + 0.06 * tier) * peak, 0.1), col.darkened(0.1), c + Vector3(0, 0.08, -0.17), Vector3(-55, 0, 0))
	m._box(h, Vector3(0.22, 0.026, 0.03), trim, c + Vector3(0, 0.1, 0.123), Vector3(-18, 0, 0), true)
	for sx: float in [-1.0, 1.0]:
		m._box(h, Vector3(0.026, 0.19, 0.05), col.lightened(0.05), c + Vector3(sx * 0.14, -0.035, 0.05), Vector3(0, 0, sx * 5.0))
		m._box(h, Vector3(0.014, 0.17, 0.03), trim, c + Vector3(sx * 0.152, -0.035, 0.06), Vector3(0, 0, sx * 5.0), true)


static func _hood(m: Node3D, c: Vector3, col: Color, trim: Color, tier: int, e: Dictionary, design: String) -> void:
	var h: Node3D = m._head
	var gc := glow_color(e)
	var glow := _glows(e)
	match design:
		"spisshatt":
			# A tall pointed hat with a bent tip and a wide brim.
			m._cyl(h, 0.27, 0.27, 0.022, col.darkened(0.05), c + Vector3(0, 0.095, -0.01), Vector3(-4, 0, 0), false, 18)
			var pts := [c + Vector3(0, 0.1, -0.01), c + Vector3(0, 0.24, -0.03), c + Vector3(0, 0.38, -0.08),
				c + Vector3(0.03, 0.47, -0.17), c + Vector3(0.05, 0.49, -0.24)]
			m._tube(h, pts, [0.15, 0.105, 0.06, 0.025, 0.006], col, false, 12)
			m._cyl(h, 0.152, 0.156, 0.035, trim, c + Vector3(0, 0.125, -0.012), Vector3.ZERO, true, 16)
			if glow:
				m._shape(h, WeaponModel._star(5, 0.04, 0.017), 0.012, gc, c + Vector3(0, 0.13, 0.155), Vector3.ZERO, false,
					Vector2(0.6, 0.6), 0.3, 2.0)
			else:
				m._sph(h, 0.02, trim.lightened(0.1), c + Vector3(0, 0.125, 0.155), Vector3(1, 1, 0.6), true, 8)
		"pannebånd":
			# A circlet with a stone over the brow.
			var ring := []
			for k in 16:
				var a := TAU * k / 16.0
				ring.append(c + Vector3(sin(a) * 0.15, 0.075 - cos(a) * 0.012, cos(a) * 0.155 - 0.015))
			m._tube(h, ring, [0.012], GOLD.lerp(trim, 0.4), true, 5, Vector3.ZERO, Vector3.ZERO, true)
			m._prism(h, Vector3(0.05, 0.06, 0.02), GOLD.lerp(trim, 0.4), c + Vector3(0, 0.11, 0.14), Vector3(-12, 0, 0), true)
			if glow:
				m._glow(h, 0.022, gc, c + Vector3(0, 0.09, 0.15), Vector3(1, 1.3, 0.6), 2.2, 8, 4)
			else:
				m._sph(h, 0.02, col, c + Vector3(0, 0.09, 0.15), Vector3(1, 1.3, 0.6), true, 8)
			for sx: float in [-1.0, 1.0]:
				m._shape(h, WeaponModel._wing(1.0, 0.12), 0.01, GOLD.lerp(trim, 0.4), c + Vector3(sx * 0.15, 0.07, -0.02),
					Vector3(0, 90, 0), true, Vector2(0.8, 0.8), 0.5)
		"ulvehette":
			# A wolf pelt: the head on top, ears and a fur drape.
			var fur: Color = FUR.lerp(col, 0.45)
			_hood_base(m, c, fur, fur.darkened(0.25), tier, 0.6)
			m._sph(h, 0.12, fur.lightened(0.05), c + Vector3(0, 0.15, 0.0), Vector3(1.05, 0.6, 1.2), false, 12)
			m._box(h, Vector3(0.09, 0.07, 0.13), fur.lightened(0.08), c + Vector3(0, 0.14, 0.15), Vector3(10, 0, 0))
			m._sph(h, 0.022, DARK, c + Vector3(0, 0.15, 0.22), Vector3(1.2, 0.9, 0.8), false, 6)
			for sx: float in [-1.0, 1.0]:
				m._prism(h, Vector3(0.06, 0.08, 0.03), fur.darkened(0.1), c + Vector3(sx * 0.07, 0.24, -0.02), Vector3(0, 0, sx * -12.0))
				m._sph(h, 0.012, Color("ffd84a") if not glow else gc, c + Vector3(sx * 0.04, 0.18, 0.12), Vector3.ONE, false, 6)
				for k in 3:
					m._prism(h, Vector3(0.012, 0.03, 0.012), BONE, c + Vector3(sx * (0.012 + k * 0.014), 0.095, 0.2 - k * 0.02), Vector3(180, 0, 0))
		"fjærhatt":
			# A hunter's hat with a long feather.
			m._cyl(h, 0.2, 0.21, 0.02, col.darkened(0.1), c + Vector3(0, 0.09, -0.01), Vector3(-6, 0, 4), false, 16)
			m._cyl(h, 0.115, 0.14, 0.12, col, c + Vector3(0, 0.155, -0.02), Vector3(-6, 0, 0), false, 14)
			m._sph(h, 0.115, col, c + Vector3(0, 0.21, -0.025), Vector3(1, 0.35, 1), false, 12)
			m._cyl(h, 0.142, 0.142, 0.025, trim, c + Vector3(0, 0.11, -0.015), Vector3(-6, 0, 0), true, 14)
			var feather := Color("e84a3a") if tier == 0 else (Color("f2eee4") if not glow else gc)
			WeaponModel._feather(m, h, c + Vector3(0.13, 0.12, -0.04), 1.0, 0.3, feather)
		"kronehette":
			_hood_base(m, c, col, trim, tier)
			var gold := GOLD.lerp(trim, 0.3)
			m._cyl(h, 0.15, 0.155, 0.035, gold, c + Vector3(0, 0.15, -0.02), Vector3(-10, 0, 0), true, 14)
			for k in 5:
				var a := deg_to_rad(-60.0 + k * 30.0)
				m._prism(h, Vector3(0.04, 0.06 + 0.02 * (k % 2), 0.015), gold, c + Vector3(sin(a) * 0.15, 0.2, cos(a) * 0.15 - 0.02),
					Vector3(-10, rad_to_deg(a), 0), true)
			m._glow(h, 0.02, gc if glow else trim, c + Vector3(0, 0.155, 0.135), Vector3(1, 1.2, 0.5), 2.0, 8, 4)
		"maske":
			_hood_base(m, c, col.darkened(0.15), trim, tier)
			# A cloth mask over the mouth and nose.
			m._sph(h, 0.115, col.lerp(trim, 0.25).lightened(0.12), c + Vector3(0, -0.085, 0.05), Vector3(1.0, 0.5, 0.88), false, 12)
			m._box(h, Vector3(0.19, 0.014, 0.03), trim, c + Vector3(0, -0.05, 0.125), Vector3.ZERO, true)
			if glow:
				for sx: float in [-1.0, 1.0]:
					m._glow(h, 0.008, gc, c + Vector3(sx * 0.047, 0.0, 0.14), Vector3(1.8, 1, 0.6), 2.2, 6, 3)
		_:
			_hood_base(m, c, col, trim, tier)
			if tier >= 1:
				m._glow(h, 0.022, gc, c + Vector3(0, 0.125, 0.128), Vector3(1, 1.2, 0.5), 2.0, 8, 4)
			if tier >= 2:
				for sx: float in [-1.0, 1.0]:
					m._prism(h, Vector3(0.05, 0.16, 0.02), trim, c + Vector3(sx * 0.1, 0.17, -0.02), Vector3(0, 0, -sx * 20.0), true)


# -----------------------------------------------------------------------------
# Body
# -----------------------------------------------------------------------------

static func chest(m: Node3D) -> void:
	var e := entry(m, "brystpanser")
	var col: Color = e["col"]
	var trim: Color = e["trim"]
	var tier: int = e["tier"]
	var design := str(e.get("design", ""))
	match str(e["icon"]):
		"robe":
			_robe(m, e, col, trim, tier, design)
		"vest":
			_vest(m, e, col, trim, tier, design)
		_:
			_plate(m, e, col, trim, tier, design)


static func _cuirass(m: Node3D, col: Color, trim: Color, b: float) -> void:
	var body: Node3D = m._body
	m._sph(body, 0.218, col, Vector3(0, 0.4, 0.014), Vector3(1.03 * b, 0.88, 0.84), true, 18)
	for i in 3:
		m._cyl(body, (0.168 + i * 0.012) * b, (0.176 + i * 0.012) * b, 0.06, col.darkened(0.07 * (i % 2)),
			Vector3(0, 0.2 - i * 0.065, 0.006), Vector3.ZERO, true, 14)
	m._cyl(body, 0.182 * b, 0.182 * b, 0.032, trim, Vector3(0, 0.255, 0), Vector3.ZERO, true, 14)


static func _plate(m: Node3D, e: Dictionary, col: Color, trim: Color, tier: int, design: String) -> void:
	var b: float = m.class_data.bulk
	var body: Node3D = m._body
	var gc := glow_color(e)
	var glow := _glows(e)
	match design:
		"kjedebrynje":
			# Chain mail: rings of alternating shade down to the hips, a belt
			# and leather shoulder guards.
			m._sph(body, 0.216, col, Vector3(0, 0.4, 0.012), Vector3(1.02 * b, 0.88, 0.82), true, 16)
			for i in 6:
				var y := 0.5 - i * 0.085
				var r := (0.17 + 0.012 * maxf(0.0, i - 3)) * b
				m._cyl(body, r + 0.004, r + 0.008, 0.045, col.darkened(0.12 if i % 2 == 0 else 0.0),
					Vector3(0, y - 0.2, 0.004), Vector3.ZERO, true, 14)
			m._cyl(body, 0.2 * b, 0.24 * b, 0.14, col.darkened(0.08), Vector3(0, -0.1, 0), Vector3.ZERO, true, 14)
			m._cyl(body, 0.182 * b, 0.182 * b, 0.05, Color("3b2516"), Vector3(0, 0.08, 0), Vector3.ZERO, false, 14)
			m._box(body, Vector3(0.07, 0.06, 0.03), trim, Vector3(0, 0.08, 0.185 * b), Vector3.ZERO, true)
			_shoulders(m, Color("5a3a24").lerp(col, 0.2), trim, tier, "round")
		"skjellbrynje":
			_cuirass(m, col.darkened(0.08), trim, b)
			# Rows of overlapping scales on the chest.
			for row in 4:
				var y := 0.52 - row * 0.075
				var n := 5 - (row % 2)
				for k in n:
					var x := (k - (n - 1) * 0.5) * 0.065 * b
					var z := 0.19 * b + 0.012 - absf(x) * 0.35
					m._sph(body, 0.036, col.darkened(0.05 + 0.08 * ((k + row) % 2)), Vector3(x, y, z),
						Vector3(1.0, 1.15, 0.3), true, 8)
			_shoulders(m, col, trim, tier, "layered")
		"våpenkjole":
			_cuirass(m, col, trim, b)
			# A surcoat with the item's colours and an emblem.
			var cloth: Color = trim.darkened(0.25) if tier >= 1 else col.darkened(0.35)
			m._cloth(body, 0.2 * b, 0.26 * b, 0.72, cloth, Vector3(0, 0.52, 0.182 * b), 0.03, Vector3(-4, 0, 0), 0.06)
			m._cloth(body, 0.22 * b, 0.26 * b, 0.62, cloth, Vector3(0, 0.44, -0.176 * b), -0.03, Vector3(4, 0, 0), -0.05)
			m._shape(body, PackedVector2Array([Vector2(0, -0.07), Vector2(0.05, 0), Vector2(0, 0.07), Vector2(-0.05, 0)]), 0.012,
				GOLD.lerp(trim, 0.3), Vector3(0, 0.36, 0.2 * b + 0.01), Vector3(-4, 0, 0), true, Vector2(0.7, 0.7), 0.4)
			m._cyl(body, 0.184 * b, 0.184 * b, 0.05, Color("3b2516"), Vector3(0, 0.09, 0), Vector3.ZERO, false, 14)
			_shoulders(m, col, trim, tier, "plate")
		"piggplate":
			var dark := col.darkened(0.28)
			_cuirass(m, dark, trim, b)
			m._cyl(body, 0.1, 0.17 * b, 0.08, dark.lightened(0.05), Vector3(0, 0.575, 0), Vector3.ZERO, true, 14)
			for k in 3:
				WeaponModel._cone_dir(m, body, 0.02, 0.07, col.lightened(0.1), Vector3(0, 0.46 - k * 0.09, 0.2 * b), Vector3(0, 0.2, 1))
			if glow:
				m._glow(body, 0.035, gc, Vector3(0, 0.36, 0.205 * b), Vector3(1, 1, 0.5), 2.2, 8, 4)
			_shoulders(m, dark, trim, tier, "spike")
		"ornat":
			_cuirass(m, col.lightened(0.04), trim, b)
			var gold := GOLD.lerp(trim, 0.35)
			# Gold filigree on the breastplate and a large centre stone.
			for sx: float in [-1.0, 1.0]:
				var pts := [Vector3(0, 0.52, 0.19 * b), Vector3(sx * 0.06 * b, 0.46, 0.2 * b), Vector3(sx * 0.1 * b, 0.38, 0.195 * b),
					Vector3(sx * 0.07 * b, 0.3, 0.19 * b)]
				m._tube(body, pts, [0.01], gold, true, 4)
			m._cyl(body, 0.045, 0.045, 0.02, gold, Vector3(0, 0.42, 0.2 * b), Vector3(80, 0, 0), true, 12)
			if glow:
				m._glow(body, 0.032, gc, Vector3(0, 0.42, 0.212 * b), Vector3(1, 1.2, 0.5), 2.2, 8, 4)
			else:
				m._sph(body, 0.03, trim, Vector3(0, 0.42, 0.212 * b), Vector3(1, 1.2, 0.5), true, 8)
			m._cyl(body, 0.1, 0.16 * b, 0.07, col.lightened(0.08), Vector3(0, 0.57, 0), Vector3.ZERO, true, 14)
			_shoulders(m, col.lightened(0.04), gold, tier, "ornate")
		_:
			# brynje: a plate cuirass with a ridge, gorget and pauldrons.
			_cuirass(m, col, trim, b)
			m._box(body, Vector3(0.04, 0.3, 0.03), trim, Vector3(0, 0.4, 0.185), Vector3(-8, 0, 0), true)
			if tier >= 1:
				m._cyl(body, 0.1, 0.16 * b, 0.07, col.lightened(0.05), Vector3(0, 0.57, 0), Vector3.ZERO, true, 14)
				for sx: float in [-1.0, 1.0]:
					m._box(body, Vector3(0.012, 0.26, 0.012), trim, Vector3(sx * 0.1, 0.4, 0.19), Vector3(-8, 0, sx * 6.0), true)
			if glow:
				m._glow(body, 0.04, gc, Vector3(0, 0.42, 0.205), Vector3(1, 1, 0.5), 2.2, 8, 4)
			_shoulders(m, col, trim, tier, "plate")


static func _robe(m: Node3D, e: Dictionary, col: Color, trim: Color, tier: int, design: String) -> void:
	var b: float = m.class_data.bulk
	var body: Node3D = m._body
	var gc := glow_color(e)
	var glow := _glows(e)
	var hem := 0.36
	m._cyl(body, 0.17 * b, hem, 1.0, col, Vector3(0, -0.42, 0), Vector3.ZERO, false, 16)
	m._cyl(body, hem, hem + 0.005, 0.05, trim, Vector3(0, -0.92, 0), Vector3.ZERO, true, 16)
	m._cyl(body, 0.125, 0.3 * b, 0.22, col.lightened(0.06), Vector3(0, 0.5, 0), Vector3.ZERO, false, 16)
	m._cyl(body, 0.3 * b, 0.3 * b, 0.025, trim, Vector3(0, 0.4, 0), Vector3.ZERO, true, 16)
	m._box(body, Vector3(0.14, 1.0, 0.02), trim.darkened(0.2), Vector3(0, -0.42, 0.275), Vector3(-9.4, 0, 0), true)
	m._cyl(body, 0.18 * b, 0.18 * b, 0.07, trim.darkened(0.3), Vector3(0, 0.08, 0), Vector3.ZERO, false, 14)
	match design:
		"runekappe":
			# Glowing runes down the front panel.
			for k in 5:
				var y := -0.1 - k * 0.15
				var z := 0.29 + k * 0.025
				var rc := gc if glow else trim.lightened(0.2)
				m._shape(body, _rune(k), 0.008, rc, Vector3(0, y, z), Vector3(-9.4, 0, 0), false, Vector2(1, 1), 1.0,
					1.8 if glow else 0.0)
			m._cyl(body, 0.12, 0.09, 0.14, col.darkened(0.1), Vector3(0, 0.64, -0.02), Vector3.ZERO, false, 14)
		"pelskappe":
			var fur: Color = FUR.lerp(Color.WHITE, 0.3)
			for i in 12:
				var a := float(i) / 12.0 * TAU
				m._sph(body, 0.06, fur.darkened(0.08 * (i % 2)), Vector3(cos(a) * 0.24 * b, 0.53, sin(a) * 0.2), Vector3.ONE, false, 8)
			for i in 14:
				var a := float(i) / 14.0 * TAU
				m._sph(body, 0.05, fur.darkened(0.08 * (i % 2)), Vector3(cos(a) * hem, -0.9, sin(a) * hem), Vector3(1, 0.8, 1), false, 8)
			m._cyl(body, 0.025, 0.025, 0.02, trim, Vector3(0, 0.5, 0.16), Vector3(80, 0, 0), true, 8)
		"stjernekappe":
			# Stars on the cloth and a high collar with a crescent clasp.
			m._cyl(body, 0.13, 0.095, 0.16, col.darkened(0.15), Vector3(0, 0.64, -0.03), Vector3.ZERO, false, 14)
			m._cyl(body, 0.133, 0.133, 0.015, trim, Vector3(0, 0.72, -0.03), Vector3.ZERO, true, 14)
			var star_col := gc if glow else Color("f2e6a8")
			var spots := [Vector2(-0.24, -0.3), Vector2(0.22, -0.5), Vector2(-0.18, -0.7), Vector2(0.26, -0.2), Vector2(-0.3, -0.55),
				Vector2(0.12, -0.78), Vector2(-0.1, -0.45)]
			for sp: Vector2 in spots:
				var y := sp.y
				var r := lerpf(0.17 * b, hem, clampf((0.08 - y) / 1.0, 0.0, 1.0)) + 0.004
				var a := asin(clampf(sp.x / r, -1.0, 1.0))
				m._shape(body, WeaponModel._star(4, 0.03, 0.01), 0.006, star_col, Vector3(sin(a) * r, y, cos(a) * r),
					Vector3(-9, rad_to_deg(a), 0), false, Vector2(1, 1), 1.0, 1.6 if glow else 0.0)
			m._shape(body, WeaponModel.arc_outline(0.04, 140.0, -0.018), 0.01, GOLD.lerp(trim, 0.3), Vector3(0, 0.56, 0.16),
				Vector3(-20, 0, -90), true, Vector2(0.8, 0.8), 0.5)
		"bandkappe":
			# Crossed sashes and hanging banner tails.
			for sx: float in [-1.0, 1.0]:
				m._box(body, Vector3(0.06, 0.6, 0.015), trim.darkened(0.15), Vector3(0, 0.3, 0.19 * b), Vector3(-6, 0, sx * 32.0))
			m._sph(body, 0.03, GOLD.lerp(trim, 0.3), Vector3(0, 0.3, 0.205 * b), Vector3(1, 1, 0.5), true, 8)
			for sx: float in [-1.0, 1.0]:
				m._cloth(body, 0.1, 0.08, 0.5, trim.darkened(0.3), Vector3(sx * 0.12, 0.04, 0.2), 0.0, Vector3(-8, 0, 0), 0.04)
				m._prism(body, Vector3(0.08, 0.06, 0.01), trim.darkened(0.3), Vector3(sx * 0.12, -0.49, 0.25), Vector3(180 - 8, 0, 0))
	if tier >= 1 and design != "pelskappe":
		for sx: float in [-1.0, 1.0]:
			m._sph(body, 0.075, col.lightened(0.1), Vector3(sx * 0.26 * b, 0.56, 0), Vector3(1.2, 0.6, 1.1), false, 10)
	if tier >= 2 and design in ["kappe", ""]:
		m._cyl(body, 0.33 * b, 0.33 * b, 0.03, gc, Vector3(0, 0.3, 0), Vector3.ZERO, true, 16)


## A simple rune: a vertical stroke with a branch (k picks the branch).
static func _rune(k: int) -> PackedVector2Array:
	var w := 0.012
	match k % 3:
		0:
			return PackedVector2Array([Vector2(-w, -0.05), Vector2(w, -0.05), Vector2(w, 0.0), Vector2(0.04, 0.03), Vector2(0.03, 0.045),
				Vector2(w, 0.025), Vector2(w, 0.05), Vector2(-w, 0.05)])
		1:
			return PackedVector2Array([Vector2(-w, -0.05), Vector2(w, -0.05), Vector2(w, 0.05), Vector2(-w, 0.05), Vector2(-w, 0.02),
				Vector2(-0.04, 0.0), Vector2(-0.03, -0.015), Vector2(-w, 0.0)])
	return PackedVector2Array([Vector2(0, -0.05), Vector2(0.035, 0), Vector2(0, 0.05), Vector2(-0.035, 0)])


static func _vest(m: Node3D, e: Dictionary, col: Color, trim: Color, tier: int, design: String) -> void:
	var b: float = m.class_data.bulk
	var body: Node3D = m._body
	var glow := _glows(e)
	m._sph(body, 0.215, col, Vector3(0, 0.39, 0.012), Vector3(1.0 * b, 0.85, 0.8), false, 16)
	m._cyl(body, 0.166 * b, 0.182 * b, 0.24, col, Vector3(0, 0.17, 0.0), Vector3.ZERO, false, 14)
	m._cyl(body, 0.18 * b, 0.22 * b, 0.2, col.darkened(0.12), Vector3(0, -0.05, 0.0), Vector3.ZERO, false, 14)
	m._cyl(body, 0.19 * b, 0.19 * b, 0.05, trim.darkened(0.35), Vector3(0, 0.08, 0), Vector3.ZERO, false, 14)
	m._box(body, Vector3(0.07, 0.06, 0.035), trim, Vector3(0, 0.08, 0.19 * b), Vector3.ZERO, true)
	match design:
		"naglevest":
			# Studded leather.
			for row in 4:
				for k in 5:
					var x := (k - 2) * 0.06 * b
					m._sph(body, 0.011, GOLD.lerp(trim, 0.3).darkened(0.1), Vector3(x, 0.5 - row * 0.08, 0.17 * b + 0.02 - absf(x) * 0.3),
						Vector3(1, 1, 0.6), true, 6)
			_shoulders(m, col.darkened(0.1), trim, tier, "round")
		"pelsvest":
			var fur: Color = FUR.lerp(col, 0.25)
			for i in 11:
				var a := float(i) / 11.0 * TAU
				m._sph(body, 0.055, fur.darkened(0.08 * (i % 2)), Vector3(cos(a) * 0.17 * b, 0.56, sin(a) * 0.14), Vector3.ONE, false, 8)
			for i in 10:
				var a := float(i) / 10.0 * TAU
				m._sph(body, 0.04, fur.darkened(0.08 * (i % 2)), Vector3(cos(a) * 0.22 * b, -0.14, sin(a) * 0.2 * b), Vector3(1, 0.7, 1), false, 8)
			m._box(body, Vector3(0.1, 0.1, 0.06), Color("3b2516"), Vector3(-0.17 * b, 0.02, 0.12))
		"skjellvest":
			for row in 3:
				var n := 4 - (row % 2)
				for k in n:
					var x := (k - (n - 1) * 0.5) * 0.06 * b
					m._prism(body, Vector3(0.055, 0.07, 0.01), trim.darkened(0.15).lerp(col, 0.4).lightened(0.05 * ((k + row) % 2)),
						Vector3(x, 0.5 - row * 0.07, 0.172 * b + 0.012 - absf(x) * 0.3), Vector3(180 - 12, -x * 120.0, 0), true)
			_shoulders(m, col, trim, tier, "round")
		"kappevest":
			# A short hooded capelet in the item colours.
			var cape: Color = col.darkened(0.2)
			m._cyl(body, 0.12, 0.27 * b, 0.2, cape, Vector3(0, 0.51, -0.005), Vector3.ZERO, false, 16)
			for i in 7:
				var a := deg_to_rad(-160.0 + i * 23.0)
				m._prism(body, Vector3(0.1, 0.09, 0.015), cape, Vector3(cos(a) * 0.255 * b, 0.38, sin(a) * 0.22),
					Vector3(180, -rad_to_deg(a) - 90.0, 0))
			m._sph(body, 0.1, cape.darkened(0.08), Vector3(0, 0.56, -0.13), Vector3(1.1, 0.6, 0.7), false, 10)
			m._cyl(body, 0.022, 0.022, 0.02, trim, Vector3(0, 0.55, 0.13), Vector3(80, 0, 0), true, 8)
		_:
			for i in 4:
				m._box(body, Vector3(0.2, 0.014, 0.012), trim.darkened(0.2), Vector3(0, 0.48 - i * 0.08, 0.182), Vector3(-6, 0, 0))
			m._box(body, Vector3(0.05, 0.4, 0.03), col.darkened(0.25), Vector3(0, 0.35, 0.18), Vector3(-6, 0, 0))
			if tier >= 1:
				_shoulders(m, col, trim, tier, "round")
	if glow:
		m._glow(body, 0.022, glow_color(e), Vector3(0, 0.08, 0.205 * b), Vector3(1, 1, 0.5), 2.0, 6, 3)


static func _shoulders(m: Node3D, col: Color, trim: Color, tier: int, style: String) -> void:
	var b: float = m.class_data.bulk
	for side: int in [0, 1]:
		var sh: Node3D = m._left_arm if side == 0 else m._right_arm
		var sx := -1.0 if side == 0 else 1.0
		match style:
			"round":
				m._sph(sh, 0.088, col, Vector3(sx * 0.01, 0.0, 0), Vector3(1.15, 0.75, 1.1), false, 12)
				m._sph(sh, 0.082, col.darkened(0.12), Vector3(sx * 0.016, -0.05, 0), Vector3(1.1, 0.5, 1.05), false, 12)
			"layered":
				for k in 3:
					m._sph(sh, (0.112 - k * 0.006) * b, col.darkened(0.06 * k), Vector3(sx * (0.02 + k * 0.01), 0.02 - k * 0.05, 0),
						Vector3(1.12, 0.5, 1.1), true, 14)
				m._cyl(sh, 0.13 * b, 0.13 * b, 0.014, trim, Vector3(sx * 0.03, -0.11, 0), Vector3(0, 0, sx * 10.0), true, 14)
			"spike":
				m._pauldron(sh, sx, col, trim, b * (1.05 + 0.05 * tier), true)
				WeaponModel._cone_dir(m, sh, 0.03, 0.14, col.lightened(0.25), Vector3(sx * 0.08, 0.06, 0), Vector3(sx * 0.6, 1, 0))
			"ornate":
				m._pauldron(sh, sx, col, trim, b * (1.12 + 0.04 * tier), false)
				m._cyl(sh, 0.06, 0.06, 0.02, trim, Vector3(sx * 0.13, 0.0, 0), Vector3(0, 0, 90), true, 12)
				m._sph(sh, 0.028, trim.lightened(0.2), Vector3(sx * 0.145, 0.0, 0), Vector3(0.5, 1, 1), true, 8)
			_:
				m._pauldron(sh, sx, col, trim, b * (1.0 + 0.05 * tier), tier >= 2)


# -----------------------------------------------------------------------------
# Legs and feet
# -----------------------------------------------------------------------------

static func legs(m: Node3D) -> void:
	var e := entry(m, "bukser")
	var col: Color = e["col"]
	var trim: Color = e["trim"]
	var tier: int = e["tier"]
	var v := _variant(e)
	var b: float = m.class_data.bulk
	for side: int in [0, 1]:
		var hip: Node3D = m._left_leg if side == 0 else m._right_leg
		var knee: Node3D = m._left_knee if side == 0 else m._right_knee
		var sx := -1.0 if side == 0 else 1.0
		m._cyl(hip, 0.1 * b, 0.079 * b, THIGH, col, Vector3(0, -THIGH * 0.5, 0), Vector3.ZERO, tier > 0, 12)
		m._cyl(hip, 0.102 * b, 0.102 * b, 0.025, trim, Vector3(0, -0.04, 0), Vector3.ZERO, true, 12)
		m._cyl(knee, 0.078 * b, 0.06, SHIN * 0.85, col.darkened(0.04), Vector3(0, -SHIN * 0.45, 0), Vector3.ZERO, tier > 0, 12)
		m._sph(knee, 0.082 * b, col.lightened(0.1), Vector3(0, -0.01, 0.03), Vector3(1, 0.95, 0.9), true, 10)
		match v:
			1:
				# Tassets: plates hanging over the thigh.
				m._box(hip, Vector3(0.15 * b, 0.16, 0.025), col.lightened(0.05), Vector3(sx * 0.01, -0.07, 0.085 * b), Vector3(-8, 0, 0), true)
				m._box(hip, Vector3(0.15 * b, 0.02, 0.03), trim, Vector3(sx * 0.01, -0.15, 0.095 * b), Vector3(-8, 0, 0), true)
			2:
				# Leather straps around the thigh and shin.
				for y: float in [-0.16, -0.3]:
					m._cyl(hip, 0.096 * b, 0.096 * b, 0.022, Color("3b2516"), Vector3(0, y, 0), Vector3.ZERO, false, 12)
				m._cyl(knee, 0.075 * b, 0.075 * b, 0.022, Color("3b2516"), Vector3(0, -0.2, 0), Vector3.ZERO, false, 12)
		if tier >= 1:
			m._box(knee, Vector3(0.05, 0.07, 0.02), trim, Vector3(0, -0.01, 0.1), Vector3(-10, 0, 0), true)
			m._cyl(knee, 0.08 * b, 0.08 * b, 0.022, trim, Vector3(0, -0.26, 0), Vector3.ZERO, true, 12)
		if tier >= 2:
			m._prism(knee, Vector3(0.05, 0.08, 0.03), trim, Vector3(0, 0.0, 0.12), Vector3(-90, 0, 0), true)


static func boots(m: Node3D) -> void:
	var e := entry(m, "stovler")
	var col: Color = e["col"]
	var trim: Color = e["trim"]
	var tier: int = e["tier"]
	var v := _variant(e)
	for side: int in [0, 1]:
		var knee: Node3D = m._left_knee if side == 0 else m._right_knee
		var y := -SHIN
		m._cyl(knee, 0.074 + 0.004 * tier, 0.066, 0.22 + 0.04 * tier, col, Vector3(0, y + 0.1, 0), Vector3.ZERO, tier > 0, 12)
		m._cyl(knee, 0.086, 0.082, 0.04, trim, Vector3(0, y + 0.2 + 0.04 * tier, 0), Vector3.ZERO, true, 12)
		m._box(knee, Vector3(0.13, 0.034, 0.27), col.darkened(0.3), Vector3(0, y - 0.037, 0.055))
		match v:
			1:
				# Pointed sabatons with layered toe plates.
				for k in 3:
					m._box(knee, Vector3(0.11 - k * 0.012, 0.05, 0.06), col.lightened(0.05 * (k % 2)), Vector3(0, y + 0.0, 0.06 + k * 0.05),
						Vector3(-8 - k * 4, 0, 0), true)
				m._prism(knee, Vector3(0.08, 0.08, 0.04), col, Vector3(0, y - 0.005, 0.22), Vector3(90, 0, 0), true)
			2:
				# Fur cuffs.
				for k in 8:
					var a := TAU * k / 8.0
					m._sph(knee, 0.035, FUR.lerp(col, 0.2).darkened(0.08 * (k % 2)), Vector3(sin(a) * 0.08, y + 0.22 + 0.04 * tier, cos(a) * 0.08),
						Vector3.ONE, false, 6)
				m._sph(knee, 0.075, col, Vector3(0, y + 0.012, 0.075), Vector3(0.98, 0.68, 1.62), tier > 0, 12)
			_:
				m._sph(knee, 0.075, col, Vector3(0, y + 0.012, 0.075), Vector3(0.98, 0.68, 1.62), tier > 0, 12)
		if tier >= 1:
			m._box(knee, Vector3(0.1, 0.02, 0.06), trim, Vector3(0, y + 0.04, 0.13), Vector3(-25, 0, 0), true)
		if tier >= 2:
			for sx: float in [-1.0, 1.0]:
				m._prism(knee, Vector3(0.025, 0.1, 0.07), trim, Vector3(sx * 0.085, y + 0.12, -0.02), Vector3(0, 0, -sx * 14.0), true)


# -----------------------------------------------------------------------------
# Arms
# -----------------------------------------------------------------------------

static func gloves(m: Node3D) -> void:
	var e := entry(m, "hansker")
	var col: Color = e["col"]
	var trim: Color = e["trim"]
	var tier: int = e["tier"]
	var v := _variant(e)
	for side: int in [0, 1]:
		var elbow: Node3D = m._left_elbow if side == 0 else m._right_elbow
		var y := -FOREARM - 0.045
		var cuff_top := 0.07 if v != 1 else 0.095
		m._cyl(elbow, cuff_top, 0.056, 0.19, col, Vector3(0, -FOREARM * 0.66, 0), Vector3.ZERO, tier > 0, 12)
		m._cyl(elbow, cuff_top + 0.004, cuff_top + 0.004, 0.024, trim, Vector3(0, -FOREARM * 0.66 + 0.09, 0), Vector3.ZERO, true, 12)
		m._box(elbow, Vector3(0.064, 0.1, 0.085), col, Vector3(0, y, 0.005), Vector3.ZERO, tier > 0)
		m._box(elbow, Vector3(0.06, 0.04, 0.08), col.lightened(0.1), Vector3(0, y - 0.05, 0.015), Vector3(-15, 0, 0), tier > 0)
		match v:
			2:
				# Claws over the fingers.
				for k in 3:
					m._prism(elbow, Vector3(0.014, 0.05, 0.014), BONE.lerp(trim, 0.2), Vector3((k - 1) * 0.02, y - 0.09, 0.03),
						Vector3(180, 0, 0), true)
			1:
				m._box(elbow, Vector3(0.07, 0.016, 0.06), trim, Vector3(0, y + 0.01, 0.03), Vector3.ZERO, true)
		if tier >= 1:
			m._box(elbow, Vector3(0.06, 0.016, 0.03), trim, Vector3(0, y + 0.03, 0.05), Vector3.ZERO, true)
		if tier >= 2:
			for k in 3:
				m._prism(elbow, Vector3(0.016, 0.04, 0.016), trim, Vector3((k - 1) * 0.02, y + 0.07, 0.05), Vector3.ZERO, true)


# -----------------------------------------------------------------------------
# Shields
# -----------------------------------------------------------------------------

## A buckler on the arm that holds no weapon (the paladin's own shield is
## drawn big by character_model.gd with shield_face()).
static func shield(m: Node3D) -> void:
	var e := entry(m, "skjold")
	if m.class_data.weapon == 3:  # Weapon.SWORD_AND_SHIELD: handled by the model
		return
	var col: Color = e["col"]
	var trim: Color = e["trim"]
	var tier: int = e["tier"]
	# The bow hand is the left one, so the buckler goes on the right arm then.
	var left_free: bool = m.class_data.weapon != 2  # Weapon.BOW
	var elbow: Node3D = m._left_elbow if left_free else m._right_elbow
	var sx := -1.0 if left_free else 1.0
	var mount: Node3D = m._pivot(Vector3(sx * 0.085, -0.14, 0.02), elbow, Vector3(0, sx * 90.0, 0))
	shield_face(m, mount, str(e.get("design", "rund")), 0.36 + 0.04 * tier, col, trim, trim.darkened(0.3), e)


## Draws a shield in `parent`'s XY plane, its face toward +Z. `size` is the
## width; `emblem` the colour of the sign on the field.
static func shield_face(m: Node3D, parent: Node3D, design: String, size: float, face: Color, trim: Color,
		emblem: Color, e: Dictionary) -> void:
	var w := size
	var glow := _glows(e)
	var gc := glow_color(e)
	var gold := GOLD.lerp(trim, 0.35)
	var outline := PackedVector2Array()
	match design:
		"rund", "solskjold", "pigg":
			for k in 20:
				var a := TAU * k / 20.0
				outline.append(Vector2(cos(a), sin(a)) * w * 0.5)
		"kite":
			outline.append_array(m.arc_points(Vector2(0, w * 0.2), w * 0.5, 0.0, 180.0, 8))
			outline.append(Vector2(-w * 0.42, -w * 0.25))
			outline.append(Vector2(0, -w * 1.25))
			outline.append(Vector2(w * 0.42, -w * 0.25))
		"tårn":
			outline.append_array(m.arc_points(Vector2(0, w * 0.55), w * 0.53, 20.0, 160.0, 6))
			outline.append_array(PackedVector2Array([Vector2(-w * 0.5, w * 0.55), Vector2(-w * 0.5, -w * 0.85), Vector2(0, -w * 0.95),
				Vector2(w * 0.5, -w * 0.85), Vector2(w * 0.5, w * 0.55)]))
		_:
			# heater
			outline = PackedVector2Array([Vector2(-w * 0.5, w * 0.62), Vector2(-w * 0.5, w * 0.0), Vector2(-w * 0.38, -w * 0.48),
				Vector2(0, -w * 0.9), Vector2(w * 0.38, -w * 0.48), Vector2(w * 0.5, w * 0.0), Vector2(w * 0.5, w * 0.62)])
	var depth := 0.04 * w / 0.46 + 0.012
	m._shape(parent, outline, depth, face, Vector3.ZERO, Vector3.ZERO, true, Vector2(0.94, 0.95), 0.55)
	# Rim following the outline.
	var rim := []
	for p in outline:
		rim.append(Vector3(p.x, p.y, depth * 0.3))
	m._tube(parent, rim, [0.016 * w / 0.46 + 0.006], gold, true, 5, Vector3.ZERO, Vector3.ZERO, true)
	var z := depth * 0.5 + 0.004
	match design:
		"rund":
			# Planks and an iron boss.
			for k in 4:
				m._box(parent, Vector3(0.006, w * 0.9, 0.006), face.darkened(0.25), Vector3((k - 1.5) * w * 0.22, 0, z))
			m._sph(parent, w * 0.16, gold, Vector3(0, 0, z), Vector3(1, 1, 0.6), true, 12)
			if glow:
				m._glow(parent, w * 0.06, gc, Vector3(0, 0, z + w * 0.08), Vector3(1, 1, 0.5), 2.2, 8, 4)
		"solskjold":
			m._shape(parent, WeaponModel._star(12, w * 0.32, w * 0.2), 0.012, gold, Vector3(0, 0, z), Vector3.ZERO, true, Vector2(0.8, 0.8), 0.5)
			m._cyl(parent, w * 0.16, w * 0.16, 0.02, emblem.lightened(0.3), Vector3(0, 0, z + 0.006), Vector3(90, 0, 0), true, 14)
			m._glow(parent, w * 0.08, gc if glow else Color("ffe08a"), Vector3(0, 0, z + 0.016), Vector3(1, 1, 0.5), 2.0, 8, 4)
		"pigg":
			m._sph(parent, w * 0.15, face.darkened(0.3), Vector3(0, 0, z), Vector3(1, 1, 0.7), true, 10)
			WeaponModel._cone_dir(m, parent, w * 0.07, w * 0.4, gold, Vector3(0, 0, z + w * 0.05), Vector3(0, 0, 1))
			for k in 8:
				var a := TAU * k / 8.0
				var d := Vector3(cos(a), sin(a), 0)
				WeaponModel._cone_dir(m, parent, w * 0.03, w * 0.12, gold, d * w * 0.5, d)
		"kite":
			m._box(parent, Vector3(w * 0.16, w * 1.25, 0.012), emblem, Vector3(0, -w * 0.3, z))
			m._box(parent, Vector3(w * 0.82, w * 0.14, 0.012), emblem, Vector3(0, w * 0.1, z))
			_shield_gem(m, parent, Vector3(0, w * 0.1, z + 0.008), w * 0.07, gold, glow, gc)
		"tårn":
			for y: float in [w * 0.45, -w * 0.15, -w * 0.65]:
				m._box(parent, Vector3(w * 1.0, w * 0.06, 0.012), gold, Vector3(0, y, z), Vector3.ZERO, true)
			for sx2: float in [-1.0, 1.0]:
				for y: float in [w * 0.45, -w * 0.15, -w * 0.65]:
					m._sph(parent, w * 0.03, gold.lightened(0.15), Vector3(sx2 * w * 0.38, y, z + 0.008), Vector3(1, 1, 0.6), true, 6)
			_shield_gem(m, parent, Vector3(0, w * 0.15, z + 0.006), w * 0.09, gold, glow, gc)
		_:
			# heater: a cross and a sun.
			m._box(parent, Vector3(w * 0.22, w * 1.3, 0.012), emblem, Vector3(0, -w * 0.12, z))
			m._box(parent, Vector3(w * 0.96, w * 0.2, 0.012), emblem, Vector3(0, w * 0.25, z))
			m._cyl(parent, w * 0.15, w * 0.15, 0.02, gold, Vector3(0, w * 0.25, z + 0.006), Vector3(90, 0, 0), true, 16)
			for k in 8:
				var a := k * 45.0
				m._box(parent, Vector3(w * 0.035, w * 0.13, 0.012), gold,
					Vector3(cos(deg_to_rad(a)) * w * 0.22, w * 0.25 + sin(deg_to_rad(a)) * w * 0.22, z + 0.008), Vector3(0, 0, a - 90.0), true)
			_shield_gem(m, parent, Vector3(0, w * 0.25, z + 0.016), w * 0.065, Color("f6f2e8"), glow, gc)


static func _shield_gem(m: Node3D, parent: Node3D, pos: Vector3, r: float, col: Color, glow: bool, gc: Color) -> void:
	if glow:
		m._glow(parent, r, gc, pos, Vector3(1, 1, 0.6), 2.2, 8, 4)
	else:
		m._sph(parent, r, col, pos, Vector3(1, 1, 0.6), true, 8)


# -----------------------------------------------------------------------------
# Jewellery
# -----------------------------------------------------------------------------

static func accessory(m: Node3D) -> void:
	var e := entry(m, "tilbehor")
	var col: Color = e["col"]
	var trim: Color = e["trim"]
	var tier: int = e["tier"]
	var design := str(e.get("design", ""))
	var gc := glow_color(e).darkened(0.1) if _glows(e) else trim
	var body: Node3D = m._body
	var b: float = m.class_data.bulk
	if str(e["icon"]) == "ring":
		_ring(m, design, trim, gc, tier)
		return
	var necklace := str(e["icon"]) == "necklace"
	var metal: Color = GOLD.lerp(trim, 0.35) if not necklace else Color("4a3424")
	# The chain or cord: from the sides of the neck down to the pendant.
	var p := Vector3(0, 0.42, 0.212 * b)
	for sx: float in [-1.0, 1.0]:
		var pts := [Vector3(sx * 0.075 * b, 0.57, 0.12), Vector3(sx * 0.07 * b, 0.52, 0.175 * b), Vector3(sx * 0.04, 0.46, 0.2 * b),
			p + Vector3(0, 0.035, 0)]
		m._tube(body, pts, [0.007], metal, not necklace, 4)
	var s := 1.0 + 0.15 * tier
	match design:
		"dråpe":
			m._cyl(body, 0.016, 0.016, 0.02, metal, p + Vector3(0, 0.02, 0), Vector3.ZERO, true, 8)
			var drop := PackedVector2Array([Vector2(0, 0.0), Vector2(0.03, -0.035), Vector2(0.033, -0.06), Vector2(0.02, -0.08),
				Vector2(0, -0.087), Vector2(-0.02, -0.08), Vector2(-0.033, -0.06), Vector2(-0.03, -0.035)])
			m._shape(body, _scaled(drop, s), 0.025, gc, p + Vector3(0, 0.01, 0), Vector3.ZERO, false, Vector2(0.6, 0.7), 0.3, 1.8)
		"stjerne":
			m._shape(body, WeaponModel._star(5, 0.05 * s, 0.022 * s), 0.014, metal, p, Vector3.ZERO, true, Vector2(0.6, 0.6), 0.3)
			m._glow(body, 0.016 * s, gc, p + Vector3(0, 0, 0.01), Vector3(1, 1, 0.6), 1.8, 6, 3)
		"tann":
			if necklace:
				for k in 5:
					var a := deg_to_rad(-40.0 + k * 20.0)
					WeaponModel._cone_dir(m, body, 0.012, 0.055, BONE, p + Vector3(sin(a) * 0.08, 0.07 - cos(a) * 0.03, 0),
						Vector3(sin(a) * 0.3, -1, 0.1))
			else:
				m._cyl(body, 0.016, 0.016, 0.02, metal, p + Vector3(0, 0.02, 0), Vector3.ZERO, true, 8)
				WeaponModel._cone_dir(m, body, 0.02 * s, 0.09 * s, BONE, p + Vector3(0, 0.01, 0), Vector3(0.15, -1, 0.15))
		"halvmåne":
			m._shape(body, WeaponModel.arc_outline(0.045 * s, 140.0, -0.02 * s), 0.012, Color("dcd8ec").lerp(metal, 0.3), p,
				Vector3(0, 0, -90), true, Vector2(0.8, 0.8), 0.5)
			m._glow(body, 0.014, gc, p + Vector3(0, -0.005, 0.008), Vector3(1, 1, 0.6), 1.8, 6, 3)
		"hodeskalle":
			m._sph(body, 0.032 * s, BONE, p, Vector3(1, 0.95, 0.8), false, 10)
			m._box(body, Vector3(0.035, 0.02, 0.03) * s, BONE.darkened(0.08), p + Vector3(0, -0.028 * s, 0.004))
			for sx: float in [-1.0, 1.0]:
				m._glow(body, 0.008, gc, p + Vector3(sx * 0.012 * s, 0.002, 0.024 * s), Vector3.ONE, 2.0, 6, 3)
		"rune":
			m._shape(body, WeaponModel._octagon(0.035 * s, 0.045 * s, 0.012), 0.016, Color("8a8680").lerp(col, 0.2), p, Vector3.ZERO,
				false, Vector2(0.85, 0.85), 0.5)
			m._shape(body, _scaled(_rune(tier), 0.8), 0.006, gc, p + Vector3(0, 0, 0.011), Vector3.ZERO, false, Vector2(1, 1), 1.0, 2.0)
		"solhjul":
			var ring := []
			for k in 14:
				var a := TAU * k / 14.0
				ring.append(p + Vector3(cos(a) * 0.045 * s, sin(a) * 0.045 * s, 0))
			m._tube(body, ring, [0.007], metal, true, 4, Vector3.ZERO, Vector3.ZERO, true)
			for k in 6:
				var a := k * 30.0
				m._box(body, Vector3(0.006, 0.088 * s, 0.006), metal, p, Vector3(0, 0, a), true)
			m._glow(body, 0.016 * s, gc, p + Vector3(0, 0, 0.006), Vector3(1, 1, 0.6), 1.8, 6, 3)
		"øye":
			var eye := PackedVector2Array()
			for k in 8:
				var a := PI * k / 7.0
				eye.append(Vector2(cos(a) * 0.05 * s, sin(a) * 0.025 * s))
			for k in range(1, 7):
				var a := PI + PI * k / 7.0
				eye.append(Vector2(cos(a) * 0.05 * s, sin(a) * 0.025 * s))
			m._shape(body, eye, 0.014, metal, p, Vector3.ZERO, true, Vector2(0.8, 0.8), 0.5)
			m._glow(body, 0.016 * s, gc, p + Vector3(0, 0, 0.008), Vector3(1, 1, 0.5), 2.2, 8, 4)
			m._sph(body, 0.007, DARK, p + Vector3(0, 0, 0.016), Vector3(0.6, 1.4, 0.5), false, 6)
		"krystall":
			for sx: float in [-1.0, 1.0]:
				WeaponModel._prism_dir(m, body, Vector3(0.01, 0.04, 0.01), metal, p + Vector3(sx * 0.014, 0.01, 0), Vector3(sx * 0.4, 1, 0), true)
			WeaponModel._crystal(m, body, p + Vector3(0, -0.02, 0.004), 0.022 * s, gc, 1.8)
		"fjær":
			for k in 3:
				var a := deg_to_rad(-25.0 + k * 25.0)
				m._shape(body, PackedVector2Array([Vector2(0, 0), Vector2(0.012, -0.03), Vector2(0.01, -0.07), Vector2(0, -0.085),
					Vector2(-0.008, -0.05)]), 0.006, Color("f2eee4").lerp(trim, 0.2 * k), p + Vector3(sin(a) * 0.03, 0.02, 0),
					Vector3(0, 0, rad_to_deg(a)), false, Vector2(0.8, 0.9), 0.5)
			m._sph(body, 0.012, gc, p + Vector3(0, 0.02, 0.006), Vector3.ONE, true, 6)
		"klo":
			for k in 3:
				var x := (k - 1) * 0.03
				var pts := [p + Vector3(x, 0.03, 0), p + Vector3(x * 1.2, -0.01, 0.01), p + Vector3(x * 1.1 + 0.012, -0.04, 0.02)]
				m._tube(body, pts, [0.01, 0.008, 0.002], BONE.darkened(0.1), false, 5)
			m._sph(body, 0.012, gc, p + Vector3(0, 0.03, 0.006), Vector3.ONE, true, 6)
		_:
			# skive: a disc with a stone.
			m._cyl(body, 0.058 * s, 0.058 * s, 0.02, metal, p, Vector3(90, 0, 0), true, 14)
			m._glow(body, 0.028 * s, gc, p + Vector3(0, 0, 0.014), Vector3(1, 1.15, 0.6), 1.5, 10, 6)
			if tier >= 2:
				for k in 4:
					var a := k * 90.0
					m._box(body, Vector3(0.012, 0.045, 0.012), metal,
						p + Vector3(cos(deg_to_rad(a)) * 0.085, sin(deg_to_rad(a)) * 0.085, -0.005), Vector3(0, 0, a - 90.0), true)


## A ring on the weapon hand.
static func _ring(m: Node3D, design: String, trim: Color, gc: Color, tier: int) -> void:
	var elbow: Node3D = m._right_elbow
	var y := -FOREARM - 0.045 + 0.03
	var band := GOLD.lerp(trim, 0.35)
	var top := Vector3(0, y, 0.05)
	match design:
		"dobbel":
			for k in 2:
				m._cyl(elbow, 0.036, 0.036, 0.014, band.darkened(0.15 * k), Vector3(0, y + 0.012 - k * 0.022, 0.005), Vector3.ZERO, true, 10)
			m._glow(elbow, 0.012 + 0.002 * tier, gc, top + Vector3(0, 0.01, 0), Vector3.ONE, 1.6, 6, 3)
			m._glow(elbow, 0.01, gc.lightened(0.2), top + Vector3(0, -0.012, 0), Vector3.ONE, 1.6, 6, 3)
		"krone":
			m._cyl(elbow, 0.036, 0.036, 0.02, band, Vector3(0, y, 0.005), Vector3.ZERO, true, 10)
			for k in 4:
				var a := TAU * k / 4.0 + PI * 0.25
				m._prism(elbow, Vector3(0.008, 0.02, 0.008), band, top + Vector3(cos(a) * 0.016, sin(a) * 0.016, 0.004), Vector3(90, 0, 0), true)
			m._glow(elbow, 0.016 + 0.003 * tier, gc, top + Vector3(0, 0, 0.008), Vector3.ONE, 1.8, 8, 4)
		"slange":
			var coil := []
			for k in 14:
				var a := TAU * k / 13.0 * 1.15
				coil.append(Vector3(cos(a) * 0.037, y + (k - 7) * 0.002, sin(a) * 0.037 + 0.005))
			m._tube(elbow, coil, [0.007], Color("5a8a4a").lerp(band, 0.5), true, 4)
			m._sph(elbow, 0.012, Color("5a8a4a").lerp(band, 0.5), top + Vector3(0.01, 0.005, -0.004), Vector3(1, 0.8, 1.4), true, 6)
			m._glow(elbow, 0.006, gc, top + Vector3(0.016, 0.01, 0.006), Vector3.ONE, 2.0, 4, 2)
		"krystall":
			m._cyl(elbow, 0.036, 0.036, 0.02, band, Vector3(0, y, 0.005), Vector3.ZERO, true, 10)
			WeaponModel._crystal_dir(m, elbow, top + Vector3(0, 0, 0.012), Vector3(0, 0, 1), 0.014 + 0.003 * tier, gc)
		_:
			# stein: a band with a bright stone.
			m._cyl(elbow, 0.036, 0.036, 0.02, band, Vector3(0, y, 0.005), Vector3.ZERO, true, 10)
			m._cyl(elbow, 0.02, 0.02, 0.012, band, top + Vector3(0, 0, -0.006), Vector3(90, 0, 0), true, 8)
			m._glow(elbow, 0.016 + 0.003 * tier, gc, top, Vector3.ONE, 1.6, 8, 4)


static func _scaled(pts: PackedVector2Array, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p * s)
	return out
