extends RefCounted
## Draws the worn gear on the hero (called by character_model.gd). Every
## equipped slot adds real parts to the body, so it is seen when walking and
## in battle:
##   hjelm        a helmet or hood instead of the class headgear
##   brystpanser  plate cuirass, robe or leather vest, with shoulder guards
##   bukser       leg armour with knee guards
##   stovler      tall boots
##   hansker      gauntlets
##   skjold       a buckler on the free arm (the paladin's shield changes colour)
##   tilbehor     pendant, amulet or a glowing ring
##   vapen        blade, staff or bow in the colour and size of the weapon
## `gear` (set by gear_look.gd) per slot: {col, trim, tier 0..2, icon, glow,
## frost, rarity}. tier: 0 = level 1-15, 1 = 16-30, 2 = above 30.

const THIGH := 0.46
const SHIN := 0.43
const UPPER_ARM := 0.3
const FOREARM := 0.27
const FROST := Color("8fd8ff")
const GOLD := Color("e3b448")


static func entry(m: Node3D, slot: String) -> Dictionary:
	return m.gear.get(slot, {})


static func has(m: Node3D, slot: String) -> bool:
	return m.gear.has(slot)


## Colour of glowing trim: ice-blue for frost gear, else the rarity colour.
static func glow_color(e: Dictionary) -> Color:
	return FROST if e.get("frost", false) else Color(e.get("trim", GOLD)).lightened(0.2)


# -----------------------------------------------------------------------------
# Head
# -----------------------------------------------------------------------------

## A helmet or hood on the head (hair is drawn by the model as usual).
static func head(m: Node3D, c: Vector3) -> void:
	var e := entry(m, "hjelm")
	var col: Color = e["col"]
	var trim: Color = e["trim"]
	var tier: int = e["tier"]
	if str(e["icon"]) == "hood":
		_hood(m, c, col, trim, tier, e)
	else:
		_helm(m, c, col, trim, tier, e)


static func _helm(m: Node3D, c: Vector3, col: Color, trim: Color, tier: int, e: Dictionary) -> void:
	var h: Node3D = m._head
	m._sph(h, 0.158, col, c + Vector3(0, 0.065, -0.012), Vector3(1.0, 0.8 + 0.04 * tier, 1.04), true, 16)
	m._cyl(h, 0.156, 0.156, 0.03, trim, c + Vector3(0, 0.075, -0.01), Vector3.ZERO, true, 16)
	# Nose guard and cheek plates.
	m._box(h, Vector3(0.03, 0.115, 0.03), col.lightened(0.08), c + Vector3(0, -0.005, 0.148), Vector3(-5, 0, 0), true)
	for sx: float in [-1.0, 1.0]:
		m._box(h, Vector3(0.03, 0.12, 0.1), col, c + Vector3(sx * 0.14, -0.04, 0.03), Vector3(0, 0, sx * 6.0), true)
		if tier >= 1:
			m._box(h, Vector3(0.02, 0.07, 0.07), trim, c + Vector3(sx * 0.152, -0.01, 0.03), Vector3(0, 0, sx * 6.0), true)
	# Crest: a low ridge, a tall plume, or wings.
	if tier == 0:
		m._box(h, Vector3(0.02, 0.04, 0.2), col.darkened(0.12), c + Vector3(0, 0.15, -0.01), Vector3.ZERO, true)
	else:
		m._box(h, Vector3(0.028, 0.07 + 0.03 * tier, 0.26), trim, c + Vector3(0, 0.155, -0.02), Vector3.ZERO, true)
	if tier >= 2:
		for sx: float in [-1.0, 1.0]:
			m._prism(h, Vector3(0.2, 0.17, 0.02), col.lightened(0.1), c + Vector3(sx * 0.2, 0.1, -0.02),
				Vector3(0, 0, -sx * 62.0), true)
			m._prism(h, Vector3(0.14, 0.12, 0.02), trim, c + Vector3(sx * 0.27, 0.15, -0.02), Vector3(0, 0, -sx * 74.0), true)
	if e.get("glow", false) or tier >= 2:
		m._glow(h, 0.028, glow_color(e), c + Vector3(0, 0.1, 0.152), Vector3(1, 1.3, 0.5), 2.2, 8, 4)


static func _hood(m: Node3D, c: Vector3, col: Color, trim: Color, tier: int, e: Dictionary) -> void:
	var h: Node3D = m._head
	m._sph(h, 0.165, col, c + Vector3(0, 0.045, -0.03), Vector3(1.0, 0.92, 1.1), false, 16)
	# Drape over the neck and shoulders and a peak behind.
	m._cyl(h, 0.13, 0.2 + 0.02 * tier, 0.14, col.darkened(0.06), c + Vector3(0, -0.1, -0.05), Vector3.ZERO, false, 14)
	m._prism(h, Vector3(0.16, 0.22 + 0.06 * tier, 0.1), col.darkened(0.1), c + Vector3(0, 0.08, -0.17), Vector3(-55, 0, 0))
	# Face opening: a trimmed rim across the brow and down the cheeks.
	m._box(h, Vector3(0.22, 0.026, 0.03), trim, c + Vector3(0, 0.1, 0.123), Vector3(-18, 0, 0), true)
	for sx: float in [-1.0, 1.0]:
		m._box(h, Vector3(0.026, 0.19, 0.05), col.lightened(0.05), c + Vector3(sx * 0.14, -0.035, 0.05), Vector3(0, 0, sx * 5.0))
		m._box(h, Vector3(0.014, 0.17, 0.03), trim, c + Vector3(sx * 0.152, -0.035, 0.06), Vector3(0, 0, sx * 5.0), true)
	if tier >= 1:
		m._glow(h, 0.022, glow_color(e), c + Vector3(0, 0.125, 0.128), Vector3(1, 1.2, 0.5), 2.0, 8, 4)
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
	var b: float = m.class_data.bulk
	var body: Node3D = m._body
	match str(e["icon"]):
		"robe":
			m._cyl(body, 0.17 * b, 0.36, 1.0, col, Vector3(0, -0.42, 0), Vector3.ZERO, false, 16)
			m._cyl(body, 0.36, 0.365, 0.05, trim, Vector3(0, -0.92, 0), Vector3.ZERO, true, 16)
			m._cyl(body, 0.125, 0.3 * b, 0.22, col.lightened(0.06), Vector3(0, 0.5, 0), Vector3.ZERO, false, 16)
			m._cyl(body, 0.3 * b, 0.3 * b, 0.025, trim, Vector3(0, 0.4, 0), Vector3.ZERO, true, 16)
			m._box(body, Vector3(0.14, 1.0, 0.02), trim.darkened(0.2), Vector3(0, -0.42, 0.275), Vector3(-9.4, 0, 0), true)
			m._cyl(body, 0.18 * b, 0.18 * b, 0.07, trim.darkened(0.3), Vector3(0, 0.08, 0), Vector3.ZERO, false, 14)
			if tier >= 1:
				for sx: float in [-1.0, 1.0]:
					m._sph(body, 0.075, col.lightened(0.1), Vector3(sx * 0.26 * b, 0.56, 0), Vector3(1.2, 0.6, 1.1), false, 10)
			if tier >= 2:
				m._cyl(body, 0.33 * b, 0.33 * b, 0.03, glow_color(e), Vector3(0, 0.3, 0), Vector3.ZERO, true, 16)
		"vest":
			m._sph(body, 0.215, col, Vector3(0, 0.39, 0.012), Vector3(1.0 * b, 0.85, 0.8), false, 16)
			m._cyl(body, 0.166 * b, 0.182 * b, 0.24, col, Vector3(0, 0.17, 0.0), Vector3.ZERO, false, 14)
			m._cyl(body, 0.18 * b, 0.22 * b, 0.2, col.darkened(0.12), Vector3(0, -0.05, 0.0), Vector3.ZERO, false, 14)
			for i in 4:
				m._box(body, Vector3(0.2, 0.014, 0.012), trim.darkened(0.2), Vector3(0, 0.48 - i * 0.08, 0.182), Vector3(-6, 0, 0))
			m._box(body, Vector3(0.05, 0.4, 0.03), col.darkened(0.25), Vector3(0, 0.35, 0.18), Vector3(-6, 0, 0))
			m._cyl(body, 0.19 * b, 0.19 * b, 0.05, trim.darkened(0.35), Vector3(0, 0.08, 0), Vector3.ZERO, false, 14)
			m._box(body, Vector3(0.07, 0.06, 0.035), trim, Vector3(0, 0.08, 0.19 * b), Vector3.ZERO, true)
			if tier >= 1:
				_shoulders(m, col, trim, tier, false)
		_:
			# Plate cuirass.
			m._sph(body, 0.218, col, Vector3(0, 0.4, 0.014), Vector3(1.03 * b, 0.88, 0.84), true, 18)
			for i in 3:
				m._cyl(body, (0.168 + i * 0.012) * b, (0.176 + i * 0.012) * b, 0.06, col.darkened(0.07 * (i % 2)),
					Vector3(0, 0.2 - i * 0.065, 0.006), Vector3.ZERO, true, 14)
			m._box(body, Vector3(0.04, 0.3, 0.03), trim, Vector3(0, 0.4, 0.185), Vector3(-8, 0, 0), true)
			m._cyl(body, 0.182 * b, 0.182 * b, 0.032, trim, Vector3(0, 0.255, 0), Vector3.ZERO, true, 14)
			if tier >= 1:
				m._cyl(body, 0.1, 0.16 * b, 0.07, col.lightened(0.05), Vector3(0, 0.57, 0), Vector3.ZERO, true, 14)
				for sx: float in [-1.0, 1.0]:
					m._box(body, Vector3(0.012, 0.26, 0.012), trim, Vector3(sx * 0.1, 0.4, 0.19), Vector3(-8, 0, sx * 6.0), true)
			if tier >= 2 or e.get("glow", false):
				m._glow(body, 0.04, glow_color(e), Vector3(0, 0.42, 0.205), Vector3(1, 1, 0.5), 2.2, 8, 4)
			_shoulders(m, col, trim, tier, true)


static func _shoulders(m: Node3D, col: Color, trim: Color, tier: int, plated: bool) -> void:
	var b: float = m.class_data.bulk
	for side: int in [0, 1]:
		var sh: Node3D = m._left_arm if side == 0 else m._right_arm
		var sx := -1.0 if side == 0 else 1.0
		if plated:
			m._pauldron(sh, sx, col, trim, b * (1.0 + 0.05 * tier), tier >= 2)
		else:
			m._sph(sh, 0.088, col, Vector3(sx * 0.01, 0.0, 0), Vector3(1.15, 0.75, 1.1), false, 12)
			m._sph(sh, 0.082, col.darkened(0.12), Vector3(sx * 0.016, -0.05, 0), Vector3(1.1, 0.5, 1.05), false, 12)


# -----------------------------------------------------------------------------
# Legs and feet
# -----------------------------------------------------------------------------

static func legs(m: Node3D) -> void:
	var e := entry(m, "bukser")
	var col: Color = e["col"]
	var trim: Color = e["trim"]
	var tier: int = e["tier"]
	var b: float = m.class_data.bulk
	for side: int in [0, 1]:
		var hip: Node3D = m._left_leg if side == 0 else m._right_leg
		var knee: Node3D = m._left_knee if side == 0 else m._right_knee
		m._cyl(hip, 0.1 * b, 0.079 * b, THIGH, col, Vector3(0, -THIGH * 0.5, 0), Vector3.ZERO, tier > 0, 12)
		m._cyl(hip, 0.102 * b, 0.102 * b, 0.025, trim, Vector3(0, -0.04, 0), Vector3.ZERO, true, 12)
		m._cyl(knee, 0.078 * b, 0.06, SHIN * 0.85, col.darkened(0.04), Vector3(0, -SHIN * 0.45, 0), Vector3.ZERO, tier > 0, 12)
		m._sph(knee, 0.082 * b, col.lightened(0.1), Vector3(0, -0.01, 0.03), Vector3(1, 0.95, 0.9), true, 10)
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
	for side: int in [0, 1]:
		var knee: Node3D = m._left_knee if side == 0 else m._right_knee
		var y := -SHIN
		m._cyl(knee, 0.074 + 0.004 * tier, 0.066, 0.22 + 0.04 * tier, col, Vector3(0, y + 0.1, 0), Vector3.ZERO, tier > 0, 12)
		m._cyl(knee, 0.086, 0.082, 0.04, trim, Vector3(0, y + 0.2 + 0.04 * tier, 0), Vector3.ZERO, true, 12)
		m._sph(knee, 0.075, col, Vector3(0, y + 0.012, 0.075), Vector3(0.98, 0.68, 1.62), tier > 0, 12)
		m._box(knee, Vector3(0.13, 0.034, 0.27), col.darkened(0.3), Vector3(0, y - 0.037, 0.055))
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
	for side: int in [0, 1]:
		var elbow: Node3D = m._left_elbow if side == 0 else m._right_elbow
		var y := -FOREARM - 0.045
		m._cyl(elbow, 0.066, 0.056, 0.19, col, Vector3(0, -FOREARM * 0.66, 0), Vector3.ZERO, tier > 0, 12)
		m._cyl(elbow, 0.07, 0.07, 0.024, trim, Vector3(0, -FOREARM * 0.66 + 0.09, 0), Vector3.ZERO, true, 12)
		m._box(elbow, Vector3(0.064, 0.1, 0.085), col, Vector3(0, y, 0.005), Vector3.ZERO, tier > 0)
		m._box(elbow, Vector3(0.06, 0.04, 0.08), col.lightened(0.1), Vector3(0, y - 0.05, 0.015), Vector3(-15, 0, 0), tier > 0)
		if tier >= 1:
			m._box(elbow, Vector3(0.06, 0.016, 0.03), trim, Vector3(0, y + 0.03, 0.05), Vector3.ZERO, true)
		if tier >= 2:
			for k in 3:
				m._prism(elbow, Vector3(0.016, 0.04, 0.016), trim, Vector3((k - 1) * 0.02, y + 0.07, 0.05), Vector3(0, 0, 0), true)


## A buckler on the arm that holds no weapon (the paladin's own shield just
## takes the colours of the item, see character_model.gd).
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
	var r := 0.15 + 0.02 * tier
	var mount: Node3D = m._pivot(Vector3(sx * 0.085, -0.14, 0.02), elbow, Vector3.ZERO)
	m._cyl(mount, r, r, 0.035, col, Vector3.ZERO, Vector3(0, 0, 90), true, 18)
	m._cyl(mount, r + 0.012, r + 0.012, 0.045, trim, Vector3(sx * -0.004, 0, 0), Vector3(0, 0, 90), true, 18)
	m._cyl(mount, r - 0.015, r - 0.015, 0.045, col.darkened(0.1), Vector3(sx * 0.003, 0, 0), Vector3(0, 0, 90), true, 18)
	m._sph(mount, 0.05, trim, Vector3(sx * 0.03, 0, 0), Vector3(0.5, 1, 1), true, 10)
	if tier >= 1:
		for k in 4:
			var a := k * 90.0 + 45.0
			m._box(mount, Vector3(0.02, 0.02, r * 0.75), trim, Vector3(sx * 0.024, 0, 0), Vector3(a, 0, 0), true)
	if e.get("glow", false):
		m._glow(mount, 0.025, glow_color(e), Vector3(sx * 0.045, 0, 0), Vector3(0.5, 1, 1), 2.2, 8, 4)


# -----------------------------------------------------------------------------
# Accessory
# -----------------------------------------------------------------------------

static func accessory(m: Node3D) -> void:
	var e := entry(m, "tilbehor")
	var col: Color = e["col"]
	var trim: Color = e["trim"]
	var tier: int = e["tier"]
	var gc := glow_color(e).darkened(0.1) if (e.get("glow", false) or e.get("frost", false)) else trim
	var body: Node3D = m._body
	var b: float = m.class_data.bulk
	if str(e["icon"]) == "ring":
		# A band with a bright stone on the sword hand, and a thin halo.
		var elbow: Node3D = m._right_elbow
		var y := -FOREARM - 0.045
		m._cyl(elbow, 0.036, 0.036, 0.02, trim, Vector3(0, y + 0.03, 0.005), Vector3.ZERO, true, 10)
		m._glow(elbow, 0.016 + 0.003 * tier, gc, Vector3(0, y + 0.03, 0.05), Vector3.ONE, 1.6, 8, 4)
		return
	# Pendant on a chain: amulet, necklace, relic.
	for sx: float in [-1.0, 1.0]:
		m._box(body, Vector3(0.012, 0.22, 0.012), trim, Vector3(sx * 0.07 * b, 0.51, 0.185), Vector3(-10, 0, sx * -28.0), true)
	m._cyl(body, 0.058 + 0.01 * tier, 0.058 + 0.01 * tier, 0.02, trim, Vector3(0, 0.42, 0.205), Vector3(90, 0, 0), true, 14)
	m._glow(body, 0.028 + 0.005 * tier, gc, Vector3(0, 0.42, 0.222), Vector3(1, 1.15, 0.6), 1.5, 10, 6)
	if tier >= 2:
		for k in 4:
			var a := k * 90.0
			m._box(body, Vector3(0.012, 0.045, 0.012), trim, Vector3(cos(deg_to_rad(a)) * 0.085, 0.42 + sin(deg_to_rad(a)) * 0.085, 0.21),
				Vector3(0, 0, a - 90.0), true)


# -----------------------------------------------------------------------------
# Weapon helpers (used by the weapon builders of character_model.gd)
# -----------------------------------------------------------------------------

## Colour of the metal of the held weapon.
static func blade_color(m: Node3D, base: Color) -> Color:
	var e := entry(m, "vapen")
	if e.is_empty():
		return base
	return base.lerp(e["col"], 0.55).lightened(0.05 * int(e["tier"]))


## Length / width factors of the blade by tier.
static func blade_scale(m: Node3D) -> Vector2:
	var e := entry(m, "vapen")
	var tier: int = 0 if e.is_empty() else e["tier"]
	return Vector2(1.0 + 0.1 * tier, 1.0 + 0.18 * tier)


## A glowing edge along a blade (runes / frost) when the weapon is special.
static func blade_glow(m: Node3D, parent: Node3D, length: float, width: float, thick: float, mid: float) -> void:
	var e := entry(m, "vapen")
	if e.is_empty() or not (e.get("glow", false) or e.get("frost", false) or int(e["tier"]) >= 2):
		return
	var c := glow_color(e)
	for sx: float in [-1.0, 1.0]:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.012, length * 0.92, thick + 0.006)
		var mi: MeshInstance3D = m._add(parent, mesh, c, Vector3(sx * width * 0.5, mid, 0), Vector3.ZERO, Vector3.ONE, false, 2.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m._glow(parent, 0.03, c, Vector3(0, mid + length * 0.28, thick * 0.5 + 0.01), Vector3(1.1, 1.8, 0.4), 2.2, 6, 4)
