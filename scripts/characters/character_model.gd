extends "res://scripts/characters/model_builder.gd"
## Procedural stylised human hero whose look is driven by a class resource
## (character_class.gd): armour, headgear, weapon and colours.
## Used both in Greenvale (player) and in the character creation preview.
## Faces local +Z. Call `apply_class(cls)` once, then `animate()` every frame.
##
## The body is a small rig of pivots (hips, knees, shoulders, elbows, head).
## After building, the parts of every pivot are merged into one mesh with two
## surfaces (cloth/skin and metal), so a hero costs only a handful of draw calls.

const CharacterClass := preload("res://scripts/data/character_class.gd")
const GearModel := preload("res://scripts/characters/gear_model.gd")
const WeaponModel := preload("res://scripts/characters/weapon_model.gd")

# Shared palette.
const STEEL := Color("c9d1da")
const STEEL_DARK := Color("7d8794")
const GOLD := Color("e3b448")
const LEATHER := Color("5a3a24")
const LEATHER_DARK := Color("3b2516")
const WOOD := Color("6b4428")
const LINEN := Color("e6dcc2")
const FUR := Color("9a7a58")
const SCLERA := Color("fbf8f2")
const PUPIL := Color("1d1622")
const LIP := Color("c4706a")

# Body measurements (metres). Total height is about 1.95 m including hair.
const HIP_Y := 0.98
const THIGH := 0.46
const SHIN := 0.43
const UPPER_ARM := 0.3
const FOREARM := 0.27
const SHOULDER_Y := 0.53
const NECK_Y := 0.6
const HEAD_Y := 0.66
## Head centre relative to the head pivot.
const HC := Vector3(0, 0.13, 0.01)

var class_data: Resource = null
## Worn gear to draw (gear_look.gd): slot -> {col, trim, tier, icon, glow, frost}.
var gear: Dictionary = {}

var _body: Node3D
var _head: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _left_knee: Node3D
var _right_knee: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_elbow: Node3D
var _right_elbow: Node3D
var _cape: Node3D
var _hair_back: Node3D
var _orbit: Node3D
var _phase := 0.0
var _time := 0.0
var _leg_swing_scale := 1.0
## Pose offsets (radians) for arms that hold a weapon.
var _r_shoulder_pose := 0.0
var _r_elbow_pose := -0.18
var _l_shoulder_pose := 0.0
var _l_elbow_pose := -0.18
## Battle: weapons are held ready (the greatsword in hand instead of on the back).
var combat_stance := false
## 0 = rest, 1 = full attack/cast gesture with the weapon arm (battle tweens).
## With an attack_style, 0..-1 is the follow-through after the blow.
var attack_pose := 0.0
## Phase 11: the move of the current attack (battle_scene.gd sets it before
## each attack): see ATTACK_POSES. "" keeps the plain gesture (enemies).
var attack_style := ""
## The pivot in the weapon hand, its rest angle and the weapon's rest angle
## (degrees from straight up, + = towards the enemy).
var _weapon_hand: Node3D
var _weapon_hand_rest := 0.0
var _weapon_rest_deg := 0.0

## Per attack style: the wind-up row and the follow-through row, each
## [right shoulder, right elbow, right arm out, left shoulder, left elbow,
##  left arm out, body lean, body twist, head tilt, stride, weapon angle].
## Angles are radians added to the rest pose; the weapon angle is the blade's
## absolute angle in degrees from straight up (+ = towards the enemy), or NAN
## to let the weapon follow the arm.
const ATTACK_POSES := {
	# Diagonal cut: from high over the right shoulder down across the body.
	"slash": [[-2.0, 0.3, 0.45, -0.3, 0.0, -0.2, -0.08, 0.35, -0.05, 0.1, -80.0],
		[-0.8, 0.45, -0.25, 0.25, 0.0, 0.0, 0.24, -0.3, 0.1, 0.35, 105.0]],
	# Both hands high behind the head, then a chop with a deep lean.
	"overhead": [[-2.75, 0.3, 0.1, -2.5, -0.2, 0.1, -0.2, 0.1, -0.25, 0.05, -110.0],
		[-0.85, 0.15, 0.0, -0.75, 0.0, 0.0, 0.42, -0.05, 0.2, 0.45, 100.0]],
	# Pulled back at the hip, then a straight lunge.
	"thrust": [[0.35, -0.7, 0.2, -0.6, 0.0, -0.15, -0.08, 0.5, 0.0, 0.15, 85.0],
		[-1.35, 0.6, 0.0, 0.35, 0.0, 0.05, 0.3, -0.45, 0.05, 0.55, 88.0]],
	# Arms spread, blade out: the battle scene turns the whole hero around.
	"spin": [[-0.9, 0.7, 1.0, -0.6, 0.3, -0.9, 0.05, 0.7, 0.0, 0.2, 90.0],
		[-0.9, 0.7, 1.0, -0.6, 0.3, -0.9, 0.1, -0.4, 0.0, 0.3, 90.0]],
	# The shield arm drives forward with the shoulder behind it.
	"bash": [[0.25, -0.2, 0.15, 0.3, -0.1, -0.1, -0.05, -0.45, 0.0, 0.15, NAN],
		[0.15, -0.1, 0.2, -0.9, 0.9, 0.1, 0.3, 0.5, 0.05, 0.55, NAN]],
	# Staff drawn back, free hand forward, then the staff points at the foe.
	"cast": [[-0.9, 0.4, 0.15, -1.5, 0.3, -0.15, -0.1, 0.3, -0.05, 0.1, -20.0],
		[-1.3, 0.9, 0.05, -1.6, 0.6, 0.0, 0.18, -0.25, 0.05, 0.35, 55.0]],
	# The free hand is pulled to the shoulder and flung forward.
	"flick": [[-0.6, 0.2, 0.1, 0.2, -1.2, -0.2, -0.05, -0.35, 0.0, 0.1, 0.0],
		[-0.5, 0.2, 0.1, -1.55, 0.7, 0.05, 0.2, 0.35, 0.05, 0.35, 10.0]],
	# Both arms raised to the sky, then brought down.
	"sky": [[-2.6, 0.9, 0.2, -2.5, 0.6, -0.3, -0.2, 0.05, -0.35, 0.0, -5.0],
		[-1.2, 0.6, 0.0, -0.9, 0.3, 0.0, 0.25, -0.05, 0.1, 0.3, 50.0]],
	# The weapon arm alone raised high (the shield stays up).
	"raise": [[-2.6, 0.75, 0.15, 0.0, 0.0, 0.0, -0.15, 0.1, -0.3, 0.0, -5.0],
		[-1.0, 0.5, 0.0, 0.0, 0.0, 0.0, 0.25, -0.1, 0.1, 0.3, 60.0]],
	# Bow: draw to the cheek, then the hand flies back on release.
	"draw": [[-1.3, -0.9, 0.05, -1.0, 0.55, 0.0, -0.03, 0.3, 0.0, 0.1, NAN],
		[-0.95, -1.5, 0.7, -1.0, 0.55, 0.0, 0.0, 0.35, 0.0, 0.1, NAN]],
	# Bow aimed high for a volley.
	"sky_draw": [[-1.9, -0.9, 0.05, -1.6, 0.55, 0.0, -0.2, 0.25, -0.35, 0.0, NAN],
		[-1.6, -1.5, 0.7, -1.6, 0.55, 0.0, -0.18, 0.3, -0.3, 0.0, NAN]],
}


func apply_class(cls: Resource, combat: bool = false) -> void:
	class_data = cls
	gear = cls.get_meta("gear") if cls.has_meta("gear") else {}
	combat_stance = combat
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_segments.clear()
	_cape = null
	_hair_back = null
	_orbit = null
	_r_shoulder_pose = 0.0
	_r_elbow_pose = -0.18
	_l_shoulder_pose = 0.0
	_l_elbow_pose = -0.18
	_weapon_hand = null
	_weapon_rest_deg = 0.0
	_leg_swing_scale = 0.55 if cls.armor == CharacterClass.Armor.ROBE else 1.0

	_build_rig()
	_build_legs()
	_build_torso()
	_build_head()
	_build_arms()
	_in_gear = true
	if gear.has("hansker"):
		GearModel.gloves(self)
	if gear.has("skjold"):
		GearModel.shield(self)
	if gear.has("tilbehor"):
		GearModel.accessory(self)
	_in_gear = false
	if cls.has_cape:
		_build_cape()
	_in_gear = gear.has("vapen")
	_build_weapon()
	_in_gear = false
	if gear_only:
		_drop_marked(self)
	merge_all()
	animate(0.0, 0.0)


# -----------------------------------------------------------------------------
# Rig
# -----------------------------------------------------------------------------

func _build_rig() -> void:
	var b: float = class_data.bulk
	_body = _pivot(Vector3(0, HIP_Y, 0), self)
	_left_leg = _pivot(Vector3(-0.1 * b, HIP_Y - 0.02, 0), self)
	_right_leg = _pivot(Vector3(0.1 * b, HIP_Y - 0.02, 0), self)
	_left_knee = _pivot(Vector3(0, -THIGH, 0), _left_leg)
	_right_knee = _pivot(Vector3(0, -THIGH, 0), _right_leg)
	_head = _pivot(Vector3(0, HEAD_Y, 0), _body)
	_left_arm = _pivot(Vector3(-0.25 * b, SHOULDER_Y, 0), _body)
	_right_arm = _pivot(Vector3(0.25 * b, SHOULDER_Y, 0), _body)
	_left_elbow = _pivot(Vector3(0, -UPPER_ARM, 0), _left_arm)
	_right_elbow = _pivot(Vector3(0, -UPPER_ARM, 0), _right_arm)


# -----------------------------------------------------------------------------
# Legs
# -----------------------------------------------------------------------------

func _build_legs() -> void:
	var cls := class_data
	var armor: int = cls.armor
	var b: float = cls.bulk
	var primary: Color = cls.primary_color
	var secondary: Color = cls.secondary_color
	var accent: Color = cls.accent_color
	for side: int in [0, 1]:
		var hip: Node3D = _left_leg if side == 0 else _right_leg
		var knee: Node3D = _left_knee if side == 0 else _right_knee
		var thigh_r := 0.085 * b
		match armor:
			CharacterClass.Armor.HEAVY:
				_limb(hip, thigh_r, 0.065 * b, THIGH, secondary.darkened(0.35))
				_limb(knee, 0.065 * b, 0.05, SHIN, secondary.darkened(0.35))
				# Steel greaves and knee cop.
				_cyl(knee, 0.07 * b, 0.062, 0.3, primary, Vector3(0, -0.2, 0.005), Vector3.ZERO, true)
				_sph(knee, 0.072 * b, primary.lightened(0.1), Vector3(0, -0.01, 0.025), Vector3(1, 0.9, 0.85), true)
				_cyl(knee, 0.074 * b, 0.074 * b, 0.02, accent, Vector3(0, -0.06, 0.005), Vector3.ZERO, true)
				_boot(knee, LEATHER_DARK, primary, true)
			CharacterClass.Armor.PLATE:
				_limb(hip, thigh_r, 0.068 * b, THIGH, primary, true)
				_cyl(hip, thigh_r + 0.008, thigh_r + 0.008, 0.02, accent, Vector3(0, -0.12, 0), Vector3.ZERO, true)
				_limb(knee, 0.066 * b, 0.052, SHIN, primary, true)
				_sph(knee, 0.078 * b, primary.lightened(0.12), Vector3(0, -0.01, 0.03), Vector3(1, 0.95, 0.9), true)
				_sph(knee, 0.04, accent, Vector3(0, -0.01, 0.095), Vector3(1, 1, 0.5), true, 8)
				_boot(knee, primary.darkened(0.15), accent, true)
			CharacterClass.Armor.ROBE:
				_limb(hip, thigh_r * 0.9, 0.06, THIGH, secondary.darkened(0.2))
				_limb(knee, 0.058, 0.045, SHIN, secondary.darkened(0.2))
				_boot(knee, LEATHER_DARK, accent, false)
			_:
				# Trousers and tall leather boots with folded cuffs.
				_limb(hip, thigh_r, 0.064, THIGH, secondary.darkened(0.15))
				_limb(knee, 0.064, 0.048, SHIN, secondary.darkened(0.15))
				_cyl(knee, 0.066, 0.058, 0.3, LEATHER_DARK, Vector3(0, -0.24, 0))
				_cyl(knee, 0.074, 0.07, 0.06, LEATHER, Vector3(0, -0.08, 0))
				_box(knee, Vector3(0.03, 0.2, 0.02), LEATHER, Vector3(0.05, -0.22, 0.05), Vector3(0, 0, 0))
				_boot(knee, LEATHER_DARK, accent, false)
	_in_gear = true
	if gear.has("bukser"):
		GearModel.legs(self)
	if gear.has("stovler"):
		GearModel.boots(self)
	_in_gear = false


func _boot(knee: Node3D, color: Color, trim: Color, armored: bool) -> void:
	var y := -SHIN
	_cyl(knee, 0.056, 0.064, 0.1, color, Vector3(0, y + 0.03, 0), Vector3.ZERO, armored)
	_sph(knee, 0.066, color, Vector3(0, y + 0.01, 0.07), Vector3(0.95, 0.65, 1.55), armored, 12)
	_box(knee, Vector3(0.12, 0.03, 0.25), color.darkened(0.3), Vector3(0, y - 0.035, 0.05))
	if armored:
		_box(knee, Vector3(0.1, 0.018, 0.05), trim, Vector3(0, y + 0.035, 0.12), Vector3(-25, 0, 0), true)


# -----------------------------------------------------------------------------
# Torso
# -----------------------------------------------------------------------------

func _build_torso() -> void:
	var cls := class_data
	var b: float = cls.bulk
	var primary: Color = cls.primary_color
	var secondary: Color = cls.secondary_color
	var accent: Color = cls.accent_color
	var skin: Color = cls.skin_color

	# Neck.
	_cyl(_body, 0.048, 0.055, 0.14, skin, Vector3(0, NECK_Y, 0.0))

	match cls.armor:
		CharacterClass.Armor.HEAVY:
			# Red tunic under a steel breastplate, fur collar, tassets and kilt.
			_body_shape(secondary, b, false)
			_sph(_body, 0.205, primary, Vector3(0, 0.4, 0.01), Vector3(1.02 * b, 0.86, 0.8), true, 16)
			_box(_body, Vector3(0.035, 0.26, 0.03), accent, Vector3(0, 0.4, 0.165), Vector3(-8, 0, 0), true)
			_sph(_body, 0.045, Color("b8322a"), Vector3(0, 0.44, 0.175), Vector3(1, 1, 0.5), true, 8)
			for i in 2:
				var y := 0.22 - i * 0.075
				_cyl(_body, (0.16 - i * 0.004) * b, (0.165 - i * 0.002) * b, 0.07, primary.darkened(0.08 * i),
					Vector3(0, y, 0.005), Vector3.ZERO, true)
			_cyl(_body, 0.17 * b, 0.17 * b, 0.06, LEATHER_DARK, Vector3(0, 0.08, 0))
			_box(_body, Vector3(0.09, 0.07, 0.03), accent, Vector3(0, 0.08, 0.17 * b), Vector3.ZERO, true)
			_cyl(_body, 0.17 * b, 0.235 * b, 0.27, secondary, Vector3(0, -0.07, 0))
			for a: float in [-55.0, 0.0, 55.0]:
				var dir := Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a)))
				var plate := _pivot_static(Vector3(dir.x * 0.19 * b, 0.02, dir.z * 0.19 * b), Vector3(0, a, 0))
				_box(plate, Vector3(0.15, 0.2, 0.025), primary, Vector3(0, -0.08, 0), Vector3(-12, 0, 0), true)
				_box(plate, Vector3(0.15, 0.022, 0.03), accent, Vector3(0, -0.175, 0.02), Vector3(-12, 0, 0), true)
			# Fur collar.
			_cyl(_body, 0.11, 0.22 * b, 0.08, FUR, Vector3(0, 0.555, -0.005), Vector3.ZERO, false, 14)
			for i in 9:
				var a := float(i) / 9.0 * TAU
				_sph(_body, 0.05, FUR.lightened(0.08 * (i % 2)), Vector3(cos(a) * 0.17 * b, 0.57, sin(a) * 0.13), Vector3.ONE, false, 8)
		CharacterClass.Armor.PLATE:
			# Polished plate with a white tabard, golden trim and a blue sun emblem.
			_body_shape(primary, b, true)
			_sph(_body, 0.208, primary.lightened(0.05), Vector3(0, 0.41, 0.01), Vector3(1.0 * b, 0.86, 0.82), true, 16)
			for i in 3:
				_cyl(_body, (0.158 + i * 0.012) * b, (0.166 + i * 0.012) * b, 0.06, primary.darkened(0.06 * (i % 2)),
					Vector3(0, 0.2 - i * 0.065, 0), Vector3.ZERO, true)
			_cyl(_body, 0.172 * b, 0.172 * b, 0.035, accent, Vector3(0, 0.255, 0), Vector3.ZERO, true)
			# Tabard front and back.
			_cloth(_body, 0.2 * b, 0.26 * b, 0.72, secondary, Vector3(0, 0.5, 0.175 * b), 0.03, Vector3(-4, 0, 0), 0.06)
			_cloth(_body, 0.2 * b + 0.03, 0.26 * b + 0.03, 0.74, accent, Vector3(0, 0.5, 0.175 * b - 0.006), 0.03, Vector3(-4, 0, 0), 0.06)
			_cloth(_body, 0.22 * b, 0.26 * b, 0.62, secondary, Vector3(0, 0.42, -0.17 * b), -0.03, Vector3(4, 0, 0), -0.05)
			_cloth(_body, 0.22 * b + 0.03, 0.26 * b + 0.03, 0.64, accent, Vector3(0, 0.42, -0.17 * b + 0.006), -0.03, Vector3(4, 0, 0), -0.05)
			_cyl(_body, 0.065, 0.065, 0.012, cls.cape_color, Vector3(0, 0.34, 0.175 * b + 0.055), Vector3(84, 0, 0), false, 16)
			for i in 8:
				var a := float(i) / 8.0 * 360.0
				_box(_body, Vector3(0.014, 0.05, 0.012), accent,
					Vector3(cos(deg_to_rad(a)) * 0.085, 0.34 + sin(deg_to_rad(a)) * 0.085, 0.175 * b + 0.058), Vector3(-6, 0, a - 90.0))
			_cyl(_body, 0.03, 0.03, 0.014, accent, Vector3(0, 0.34, 0.175 * b + 0.064), Vector3(84, 0, 0), true, 12)
			# Gorget with gold rim.
			_cyl(_body, 0.09, 0.15 * b, 0.08, primary, Vector3(0, 0.575, 0), Vector3.ZERO, true, 14)
			_cyl(_body, 0.152 * b, 0.152 * b, 0.02, accent, Vector3(0, 0.54, 0), Vector3.ZERO, true, 14)
			_cyl(_body, 0.17 * b, 0.17 * b, 0.05, LEATHER_DARK, Vector3(0, 0.07, 0))
			_box(_body, Vector3(0.08, 0.06, 0.03), accent, Vector3(0, 0.07, 0.175 * b), Vector3.ZERO, true)
		CharacterClass.Armor.ROBE:
			# Layered mage robe: long skirt with a trimmed front panel, sash,
			# shoulder mantle and a high collar.
			_body_shape(primary, b, false)
			_cyl(_body, 0.165 * b, 0.34, 0.98, primary, Vector3(0, -0.42, 0), Vector3.ZERO, false, 16)
			_cyl(_body, 0.343, 0.35, 0.05, accent, Vector3(0, -0.89, 0), Vector3.ZERO, true, 16)
			_box(_body, Vector3(0.16, 0.98, 0.02), secondary, Vector3(0, -0.42, 0.262), Vector3(-9.4, 0, 0))
			for sx: float in [-1.0, 1.0]:
				_box(_body, Vector3(0.018, 0.98, 0.024), accent, Vector3(sx * 0.08, -0.42, 0.266), Vector3(-9.4, 0, 0), true)
			for i in 3:
				_sph(_body, 0.022, accent, Vector3(0, -0.15 - i * 0.22, 0.24 + i * 0.035), Vector3(1, 1, 0.5), true, 8)
			# Sash with hanging tails.
			_cyl(_body, 0.172 * b, 0.172 * b, 0.07, secondary, Vector3(0, 0.08, 0))
			_cyl(_body, 0.174 * b, 0.174 * b, 0.015, accent, Vector3(0, 0.115, 0), Vector3.ZERO, true)
			_box(_body, Vector3(0.06, 0.34, 0.015), secondary, Vector3(0.09, -0.11, 0.19), Vector3(-10, 0, 6))
			_box(_body, Vector3(0.05, 0.28, 0.015), secondary.lightened(0.1), Vector3(0.15, -0.08, 0.17), Vector3(-10, 0, -4))
			# Mantle and collar.
			_cyl(_body, 0.12, 0.28 * b, 0.2, secondary, Vector3(0, 0.5, 0), Vector3.ZERO, false, 16)
			_cyl(_body, 0.282 * b, 0.282 * b, 0.025, accent, Vector3(0, 0.4, 0), Vector3.ZERO, true, 16)
			_cyl(_body, 0.11, 0.085, 0.13, secondary, Vector3(0, 0.64, -0.02), Vector3.ZERO, false, 14)
			_cyl(_body, 0.113, 0.113, 0.015, accent, Vector3(0, 0.705, -0.02), Vector3.ZERO, true, 14)
			# Amulet.
			_cyl(_body, 0.11, 0.11, 0.008, accent, Vector3(0, 0.47, 0.06), Vector3(-30, 0, 0), true, 16)
			_glow(_body, 0.03, cls.aura_color, Vector3(0, 0.41, 0.2), Vector3(1, 1.3, 0.6), 2.0, 6, 4)
			# Spellbook on the hip.
			_box(_body, Vector3(0.15, 0.19, 0.06), Color("7a2a3a"), Vector3(-0.2, 0.02, 0.12), Vector3(0, 35, 0))
			_box(_body, Vector3(0.152, 0.03, 0.062), accent, Vector3(-0.2, 0.02, 0.12), Vector3(0, 35, 0), true)
		_:
			# Linen shirt, green leather jerkin with lacing, belt with pouches,
			# shoulder guard on the drawing arm.
			_body_shape(LINEN, b, false)
			_sph(_body, 0.204, primary, Vector3(0, 0.39, 0.005), Vector3(0.99 * b, 0.84, 0.76), false, 16)
			_cyl(_body, 0.158 * b, 0.175 * b, 0.22, primary, Vector3(0, 0.17, 0))
			_cyl(_body, 0.172 * b, 0.215 * b, 0.22, primary.darkened(0.12), Vector3(0, -0.06, 0))
			_box(_body, Vector3(0.05, 0.4, 0.02), LINEN, Vector3(0, 0.36, 0.165), Vector3(-6, 0, 0))
			for i in 4:
				var y := 0.47 - i * 0.075
				for sx: float in [-1.0, 1.0]:
					_box(_body, Vector3(0.07, 0.01, 0.01), LEATHER_DARK, Vector3(0, y, 0.172 + i * 0.002), Vector3(-6, 0, sx * 28.0))
			_cyl(_body, 0.18 * b, 0.18 * b, 0.055, LEATHER, Vector3(0, 0.075, 0))
			_box(_body, Vector3(0.07, 0.06, 0.03), accent, Vector3(0, 0.075, 0.18 * b), Vector3.ZERO, true)
			_box(_body, Vector3(0.11, 0.11, 0.07), LEATHER, Vector3(-0.17 * b, 0.02, 0.1))
			_box(_body, Vector3(0.09, 0.09, 0.06), LEATHER_DARK, Vector3(0.18 * b, 0.03, 0.08))
			# Hunting knife on the belt.
			var knife := _pivot_static(Vector3(0.17 * b, 0.03, -0.06), Vector3(0, 0, 20))
			_box(knife, Vector3(0.035, 0.18, 0.025), LEATHER_DARK, Vector3(0, -0.06, 0))
			_cyl(knife, 0.014, 0.014, 0.08, WOOD, Vector3(0, 0.07, 0))
			_box(knife, Vector3(0.06, 0.015, 0.02), STEEL, Vector3(0, 0.03, 0), Vector3.ZERO, true)
			# Hooded capelet.
			_cyl(_body, 0.11, 0.25 * b, 0.18, cls.cape_color, Vector3(0, 0.52, -0.005), Vector3.ZERO, false, 16)
			for i in 6:
				var a := deg_to_rad(-150.0 + i * 24.0)
				_prism(_body, Vector3(0.09, 0.08, 0.015), cls.cape_color,
					Vector3(cos(a) * 0.235 * b, 0.4, sin(a) * 0.2), Vector3(180, -rad_to_deg(a) - 90.0, 0))
			_cyl(_body, 0.02, 0.02, 0.02, accent, Vector3(0, 0.56, 0.12), Vector3(80, 0, 0), true, 10)
	if gear.has("brystpanser"):
		_in_gear = true
		GearModel.chest(self)
		_in_gear = false


## Shared base: pelvis, waist and chest.
func _body_shape(color: Color, b: float, metal: bool) -> void:
	_sph(_body, 0.15, color, Vector3(0, 0.02, 0), Vector3(1.12 * b, 0.75, 0.85), metal, 14)
	_cyl(_body, 0.15 * b, 0.155 * b, 0.24, color, Vector3(0, 0.15, 0), Vector3.ZERO, metal)
	_sph(_body, 0.2, color, Vector3(0, 0.39, 0), Vector3(0.98 * b, 0.86, 0.74), metal, 16)


## A non-animated sub-node of the torso (merged together with its parts).
func _pivot_static(pos: Vector3, rot_deg: Vector3) -> Node3D:
	return _pivot(pos, _body, rot_deg)


# -----------------------------------------------------------------------------
# Head
# -----------------------------------------------------------------------------

func _build_head() -> void:
	var cls := class_data
	var skin: Color = cls.skin_color
	var hair: Color = cls.hair_color
	var c := HC

	# Skull and a softer, narrower jaw give a human head shape.
	_sph(_head, 0.132, skin, c, Vector3(0.94, 1.04, 1.02), false, 18)
	_sph(_head, 0.1, skin, c + Vector3(0, -0.058, 0.026), Vector3(1.0, 0.92, 1.0), false, 16)
	for sx: float in [-1.0, 1.0]:
		_sph(_head, 0.03, skin.darkened(0.04), c + Vector3(sx * 0.122, -0.005, -0.005), Vector3(0.45, 1.0, 0.75), false, 8)
	_face(c, skin, hair, cls.aura_color.darkened(0.35))

	if gear.has("hjelm"):
		# A worn helmet or hood replaces the class headgear.
		_hair_cap(c, hair)
		_bangs(c, hair, 4)
		_in_gear = true
		GearModel.head(self, c)
		_in_gear = false
		return
	match cls.headgear:
		CharacterClass.Headgear.HORNED_HELM:
			_hair_cap(c, hair)
			_hair_back = _pivot(c + Vector3(0, 0.0, -0.1), _head)
			_box(_hair_back, Vector3(0.18, 0.24, 0.06), hair, Vector3(0, -0.1, -0.01), Vector3(12, 0, 0))
			# Short beard and moustache.
			_sph(_head, 0.06, hair, c + Vector3(0, -0.118, 0.068), Vector3(1.35, 0.85, 0.9), false, 10)
			for sx: float in [-1.0, 1.0]:
				_box(_head, Vector3(0.03, 0.1, 0.04), hair, c + Vector3(sx * 0.085, -0.075, 0.07), Vector3(0, 0, sx * 12.0))
				_box(_head, Vector3(0.045, 0.014, 0.02), hair, c + Vector3(sx * 0.026, -0.058, 0.128), Vector3(0, 0, -sx * 14.0))
			_helm_horned(c, cls)
		CharacterClass.Headgear.WIZARD_HAT:
			_hair_cap(c, hair)
			# Long flowing silver hair.
			_hair_back = _pivot(c + Vector3(0, 0.02, -0.1), _head)
			_box(_hair_back, Vector3(0.24, 0.46, 0.06), hair, Vector3(0, -0.2, -0.06), Vector3(22, 0, 0))
			_prism(_hair_back, Vector3(0.24, 0.12, 0.06), hair, Vector3(0, -0.47, -0.16), Vector3(202, 0, 0))
			for sx: float in [-1.0, 1.0]:
				_box(_head, Vector3(0.04, 0.26, 0.05), hair, c + Vector3(sx * 0.115, -0.1, 0.04), Vector3(0, 0, sx * 4.0))
			_bangs(c, hair, 5)
			_hat_wizard(c, cls)
		CharacterClass.Headgear.HOOD:
			_hair_cap(c, hair)
			_bangs(c, hair, 4)
			_hood(c, cls)
		CharacterClass.Headgear.GREAT_HELM:
			_hair_cap(c, hair)
			_hair_back = _pivot(c + Vector3(0, -0.02, -0.11), _head)
			_box(_hair_back, Vector3(0.2, 0.2, 0.05), hair, Vector3(0, -0.08, 0), Vector3(10, 0, 0))
			_bangs(c, hair, 3)
			_helm_paladin(c, cls)
		_:
			# Bare head: hair gathered in a bun with loose side locks.
			_hair_cap(c, hair)
			_bangs(c, hair, 4)
			_sph(_head, 0.075, hair, c + Vector3(0, 0.1, -0.12), Vector3.ONE, false, 12)
			_cyl(_head, 0.05, 0.05, 0.03, cls.accent_color, c + Vector3(0, 0.07, -0.1), Vector3(-50, 0, 0), true, 10)
			for sx: float in [-1.0, 1.0]:
				_box(_head, Vector3(0.035, 0.2, 0.045), hair, c + Vector3(sx * 0.118, -0.08, 0.035), Vector3(0, 0, sx * 4.0))


func _face(c: Vector3, skin: Color, hair: Color, iris: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		var e := c + Vector3(sx * 0.047, -0.005, 0.0)
		_sph(_head, 0.026, SCLERA, e + Vector3(0, 0, 0.118), Vector3(1.0, 1.2, 0.5), false, 10)
		_sph(_head, 0.019, iris, e + Vector3(sx * -0.002, -0.002, 0.126), Vector3(1.0, 1.28, 0.5), false, 10)
		_sph(_head, 0.009, PUPIL, e + Vector3(sx * -0.002, -0.002, 0.132), Vector3(1, 1.2, 0.5), false, 6)
		_glow(_head, 0.0055, Color.WHITE, e + Vector3(sx * -0.008, 0.01, 0.135), Vector3.ONE, 0.6, 6, 4)
		# Upper lash line and eyebrow.
		_box(_head, Vector3(0.058, 0.009, 0.012), PUPIL, e + Vector3(0, 0.03, 0.128), Vector3(0, 0, -sx * 8.0))
		_box(_head, Vector3(0.05, 0.011, 0.014), hair.darkened(0.15), e + Vector3(sx * 0.004, 0.058, 0.13), Vector3(0, 0, sx * 10.0))
	# Nose, mouth and a hint of cheeks.
	_sph(_head, 0.017, skin.darkened(0.06), c + Vector3(0, -0.035, 0.13), Vector3(0.75, 1.1, 0.9), false, 8)
	_box(_head, Vector3(0.034, 0.008, 0.01), LIP, c + Vector3(0, -0.078, 0.122))
	for sx: float in [-1.0, 1.0]:
		_sph(_head, 0.022, skin.lerp(LIP, 0.35), c + Vector3(sx * 0.07, -0.045, 0.098), Vector3(1, 0.6, 0.4), false, 8)


func _hair_cap(c: Vector3, hair: Color) -> void:
	_sph(_head, 0.142, hair, c + Vector3(0, 0.04, -0.03), Vector3(0.96, 0.98, 1.0), false, 16)
	for sx: float in [-1.0, 1.0]:
		_box(_head, Vector3(0.03, 0.09, 0.05), hair, c + Vector3(sx * 0.124, -0.01, 0.05), Vector3(0, 0, sx * 6.0))


## Anime-style fringe: a row of pointed locks over the forehead.
func _bangs(c: Vector3, hair: Color, count: int) -> void:
	for i in count:
		var u := (float(i) / (count - 1) - 0.5) if count > 1 else 0.0
		var x := u * 0.17
		_cyl(_head, 0.034, 0.0, 0.08, hair, c + Vector3(x, 0.098, 0.112 - absf(u) * 0.04),
			Vector3(-28, 0, -u * 50.0), false, 6)


func _helm_horned(c: Vector3, cls: Resource) -> void:
	var steel: Color = cls.primary_color
	var accent: Color = cls.accent_color
	_sph(_head, 0.152, steel, c + Vector3(0, 0.07, -0.01), Vector3(0.98, 0.75, 1.0), true, 16)
	_cyl(_head, 0.15, 0.15, 0.03, accent, c + Vector3(0, 0.08, -0.01), Vector3.ZERO, true, 16)
	_box(_head, Vector3(0.028, 0.1, 0.03), steel, c + Vector3(0, 0.0, 0.148), Vector3(-6, 0, 0), true)
	for sx: float in [-1.0, 1.0]:
		_box(_head, Vector3(0.03, 0.11, 0.09), steel, c + Vector3(sx * 0.14, -0.04, 0.03), Vector3(0, 0, sx * 6.0), true)
		# Curved horns made of three tapering segments.
		var base := c + Vector3(sx * 0.14, 0.07, 0.0)
		var r := 0.042
		var ang := 70.0
		var pos := base
		for k in 3:
			var length := 0.09 - k * 0.012
			var dir := Vector3(sx * sin(deg_to_rad(ang)), cos(deg_to_rad(ang)), 0)
			_cyl(_head, r * 0.72, r, length, Color("efe4cc").darkened(k * 0.06),
				pos + dir * length * 0.5, Vector3(0, 0, -sx * ang), false, 8)
			pos += dir * length
			r *= 0.72
			ang -= 32.0
	# Crest ridge.
	_box(_head, Vector3(0.024, 0.06, 0.24), accent, c + Vector3(0, 0.15, -0.01), Vector3.ZERO, true)


func _hat_wizard(c: Vector3, cls: Resource) -> void:
	var col: Color = cls.primary_color
	var accent: Color = cls.accent_color
	var hat := _pivot(c + Vector3(0, 0.1, -0.01), _head, Vector3(-6, 0, 0))
	_cyl(hat, 0.33, 0.33, 0.022, col, Vector3.ZERO, Vector3.ZERO, false, 20)
	_cyl(hat, 0.335, 0.335, 0.012, accent, Vector3(0, -0.006, 0), Vector3.ZERO, true, 20)
	_cyl(hat, 0.13, 0.155, 0.08, col, Vector3(0, 0.05, 0), Vector3.ZERO, false, 16)
	_cyl(hat, 0.158, 0.16, 0.035, accent, Vector3(0, 0.035, 0), Vector3.ZERO, true, 16)
	_cyl(hat, 0.075, 0.13, 0.2, col, Vector3(0, 0.18, -0.015), Vector3(-8, 0, 0), false, 14)
	_cyl(hat, 0.03, 0.075, 0.16, col, Vector3(0, 0.34, -0.06), Vector3(-26, 0, 0), false, 12)
	_cyl(hat, 0.0, 0.03, 0.14, col, Vector3(0, 0.44, -0.14), Vector3(-62, 0, 0), false, 10)
	_glow(hat, 0.028, accent, Vector3(0, 0.47, -0.21), Vector3.ONE, 1.6, 8, 4)
	# A golden star on the band.
	for k in 5:
		_box(hat, Vector3(0.012, 0.05, 0.008), accent, Vector3(0, 0.04, 0.162), Vector3(0, 0, k * 72.0), true)


func _hood(c: Vector3, cls: Resource) -> void:
	var col: Color = cls.cape_color
	_sph(_head, 0.165, col, c + Vector3(0, 0.015, -0.055), Vector3(1.0, 1.02, 1.0), false, 16)
	# Pointed tip hanging down the back.
	_cyl(_head, 0.1, 0.0, 0.26, col, c + Vector3(0, -0.06, -0.2), Vector3(-28, 0, 0), false, 10)
	# Smooth folded rim around the face opening.
	var pts: Array[Vector3] = []
	for i in 10:
		var a := deg_to_rad(-25.0 + i * 25.5)
		pts.append(c + Vector3(cos(a) * 0.128, sin(a) * 0.145 + 0.01, 0.075 + sin(a) * 0.01))
	for i in pts.size() - 1:
		var p := pts[i]
		var q := pts[i + 1]
		var d := q - p
		_cyl(_head, 0.022, 0.022, d.length() + 0.02, col.darkened(0.08), (p + q) * 0.5,
			Vector3(0, 0, -rad_to_deg(atan2(d.x, d.y))), false, 8)


func _helm_paladin(c: Vector3, cls: Resource) -> void:
	var steel: Color = cls.primary_color
	var accent: Color = cls.accent_color
	# Open-faced helm with cheek guards, a golden brow band and a blue plume.
	_sph(_head, 0.152, steel, c + Vector3(0, 0.075, -0.012), Vector3(0.98, 0.78, 1.02), true, 18)
	_cyl(_head, 0.15, 0.15, 0.03, accent, c + Vector3(0, 0.085, -0.012), Vector3.ZERO, true, 18)
	_prism(_head, Vector3(0.05, 0.05, 0.02), accent, c + Vector3(0, 0.115, 0.14), Vector3.ZERO, true)
	for sx: float in [-1.0, 1.0]:
		_box(_head, Vector3(0.026, 0.13, 0.1), steel, c + Vector3(sx * 0.14, -0.04, 0.035), Vector3(0, 0, sx * 5.0), true)
		_box(_head, Vector3(0.027, 0.13, 0.012), accent, c + Vector3(sx * 0.141, -0.04, 0.085), Vector3(0, 0, sx * 5.0), true)
		# Small wings on the sides.
		for k in 3:
			_box(_head, Vector3(0.012, 0.035, 0.11 - k * 0.025), Color("f6f2e8"),
				c + Vector3(sx * 0.155, 0.07 + k * 0.035, -0.04 - k * 0.012), Vector3(-20 - k * 12.0, 0, sx * -10.0))
	_box(_head, Vector3(0.03, 0.04, 0.26), accent, c + Vector3(0, 0.16, -0.02), Vector3.ZERO, true)
	var plume := _pivot(c + Vector3(0, 0.18, -0.05), _head)
	for k in 4:
		_sph(plume, 0.05 - k * 0.006, cls.cape_color.lightened(k * 0.05), Vector3(0, 0.02 - k * 0.025, -0.05 - k * 0.06),
			Vector3(0.5, 0.9, 1.3), false, 10)


# -----------------------------------------------------------------------------
# Arms
# -----------------------------------------------------------------------------

func _build_arms() -> void:
	var cls := class_data
	var b: float = cls.bulk
	var primary: Color = cls.primary_color
	var secondary: Color = cls.secondary_color
	var accent: Color = cls.accent_color
	var skin: Color = cls.skin_color
	for side: int in [0, 1]:
		var shoulder: Node3D = _left_arm if side == 0 else _right_arm
		var elbow: Node3D = _left_elbow if side == 0 else _right_elbow
		var sx := -1.0 if side == 0 else 1.0
		match cls.armor:
			CharacterClass.Armor.HEAVY:
				_limb(shoulder, 0.062 * b, 0.052 * b, UPPER_ARM, secondary)
				_limb(elbow, 0.052 * b, 0.042, FOREARM, skin)
				_cyl(elbow, 0.06 * b, 0.05, 0.16, primary, Vector3(0, -0.14, 0), Vector3.ZERO, true)
				_cyl(elbow, 0.062 * b, 0.062 * b, 0.018, accent, Vector3(0, -0.07, 0), Vector3.ZERO, true)
				_hand(elbow, primary.darkened(0.1), true)
				_pauldron(shoulder, sx, primary, accent, b, true)
			CharacterClass.Armor.PLATE:
				_limb(shoulder, 0.064 * b, 0.054 * b, UPPER_ARM, primary, true)
				_sph(elbow, 0.06 * b, primary.lightened(0.1), Vector3(0, 0, -0.01), Vector3(1, 1, 1.1), true, 10)
				_limb(elbow, 0.054 * b, 0.045, FOREARM, primary, true)
				_cyl(elbow, 0.058 * b, 0.058 * b, 0.02, accent, Vector3(0, -0.2, 0), Vector3.ZERO, true)
				_hand(elbow, primary.darkened(0.08), true)
				_pauldron(shoulder, sx, primary, accent, b, false)
			CharacterClass.Armor.ROBE:
				_limb(shoulder, 0.058, 0.055, UPPER_ARM, primary)
				_sph(elbow, 0.055, primary, Vector3.ZERO, Vector3.ONE, false, 10)
				_cyl(elbow, 0.058, 0.115, FOREARM, primary, Vector3(0, -FOREARM * 0.5, 0), Vector3.ZERO, false, 14)
				_cyl(elbow, 0.118, 0.118, 0.025, cls.accent_color, Vector3(0, -FOREARM + 0.01, 0), Vector3.ZERO, true, 14)
				_cyl(elbow, 0.035, 0.04, 0.08, skin, Vector3(0, -FOREARM + 0.0, 0))
				_hand(elbow, skin, false)
			_:
				_limb(shoulder, 0.058 * b, 0.05, UPPER_ARM, LINEN)
				_limb(elbow, 0.05, 0.04, FOREARM, LINEN)
				_cyl(elbow, 0.052, 0.046, 0.15, LEATHER, Vector3(0, -0.16, 0))
				for k in 3:
					_box(elbow, Vector3(0.006, 0.012, 0.11), LEATHER_DARK, Vector3(0, -0.11 - k * 0.04, 0.0), Vector3(0, 90, 0))
				_hand(elbow, skin, false)
				if side == 1:
					# Leather shoulder guard on the drawing arm.
					_sph(shoulder, 0.085, LEATHER, Vector3(0.01, 0.0, 0), Vector3(1.1, 0.8, 1.1), false, 12)
					_sph(shoulder, 0.08, LEATHER_DARK, Vector3(0.015, -0.045, 0), Vector3(1.1, 0.5, 1.05), false, 12)
				else:
					_sph(shoulder, 0.07, primary, Vector3(0, 0.0, 0), Vector3.ONE, false, 10)


func _hand(elbow: Node3D, color: Color, armored: bool) -> void:
	var y := -FOREARM - 0.045
	_box(elbow, Vector3(0.05, 0.085, 0.07), color, Vector3(0, y, 0.005), Vector3.ZERO, armored)
	_box(elbow, Vector3(0.045, 0.05, 0.065), color.darkened(0.08), Vector3(0, y - 0.05, 0.012), Vector3(-15, 0, 0), armored)
	_sph(elbow, 0.018, color, Vector3(0, y + 0.01, 0.045), Vector3(1, 1.4, 1), armored, 6)
	if armored:
		_cyl(elbow, 0.05, 0.044, 0.05, color.lightened(0.08), Vector3(0, y + 0.04, 0), Vector3.ZERO, true)


func _pauldron(shoulder: Node3D, sx: float, steel: Color, accent: Color, b: float, spiked: bool) -> void:
	var o := Vector3(sx * 0.02, 0.02, 0)
	_sph(shoulder, 0.115 * b, steel.lightened(0.06), o, Vector3(1.15, 0.78, 1.12), true, 14)
	_sph(shoulder, 0.112 * b, steel, o + Vector3(sx * 0.012, -0.055, 0), Vector3(1.12, 0.55, 1.1), true, 14)
	_sph(shoulder, 0.106 * b, steel.darkened(0.06), o + Vector3(sx * 0.02, -0.1, 0), Vector3(1.08, 0.45, 1.06), true, 14)
	_cyl(shoulder, 0.13 * b, 0.13 * b, 0.016, accent, o + Vector3(sx * 0.012, -0.065, 0), Vector3(0, 0, sx * 10.0), true, 14)
	if spiked:
		for k in 2:
			_cyl(shoulder, 0.0, 0.028, 0.11, Color("efe4cc"), o + Vector3(sx * 0.03, 0.1, -0.03 + k * 0.06),
				Vector3(0, 0, -sx * 18.0), false, 6)
	else:
		_sph(shoulder, 0.03, accent, o + Vector3(sx * 0.105, 0.0, 0), Vector3(0.5, 1, 1), true, 8)


# -----------------------------------------------------------------------------
# Cape
# -----------------------------------------------------------------------------

func _build_cape() -> void:
	var cls := class_data
	var b: float = cls.bulk
	_cape = _pivot(Vector3(0, 0.56, -0.15 * b), _body)
	var length := 0.82 if cls.armor == CharacterClass.Armor.HEAVY else 1.08
	_cloth(_cape, 0.36 * b, 0.62 * b, length, cls.cape_color, Vector3(0, 0, -0.01), -0.07, Vector3.ZERO, -0.08)
	_cyl(_cape, 0.035, 0.035, 0.025, cls.accent_color, Vector3(-0.17 * b, -0.01, 0.03), Vector3(90, 0, 0), true, 10)
	_cyl(_cape, 0.035, 0.035, 0.025, cls.accent_color, Vector3(0.17 * b, -0.01, 0.03), Vector3(90, 0, 0), true, 10)
	_box(_cape, Vector3(0.62 * b, 0.025, 0.01), cls.accent_color.darkened(0.1), Vector3(0, -length + 0.02, -0.09), Vector3.ZERO, true)


# -----------------------------------------------------------------------------
# Weapons
# -----------------------------------------------------------------------------

func _build_weapon() -> void:
	match class_data.weapon:
		CharacterClass.Weapon.GREATSWORD:
			_build_greatsword()
		CharacterClass.Weapon.STAFF:
			_build_staff()
		CharacterClass.Weapon.BOW:
			_build_bow()
		CharacterClass.Weapon.SWORD_AND_SHIELD:
			_build_sword_and_shield()
		CharacterClass.Weapon.PICKAXE:
			_build_pickaxe()


## A pivot at the hand, rotated so its local +Y points straight up in the
## weapon pose (forearm angle = shoulder pose + elbow pose).
func _hand_pivot(elbow: Node3D, forearm_angle: float) -> Node3D:
	return _pivot(Vector3(0, -FOREARM - 0.05, 0.01), elbow, Vector3(-rad_to_deg(forearm_angle), 0, 0))


func _build_greatsword() -> void:
	var cls := class_data
	var b: float = cls.bulk
	var accent: Color = cls.accent_color
	var design := _weapon_design("storsverd")
	var w: Node3D
	if combat_stance:
		# Held ready in the weapon hand: blade up and forward, its flat turned
		# to the side so the battle camera sees the shape.
		_r_shoulder_pose = -0.3
		_r_elbow_pose = -0.9
		var hand := _hand_pivot(_right_elbow, _r_shoulder_pose + _r_elbow_pose)
		_set_weapon_hand(hand, 25.0)
		var tilt := _pivot(Vector3.ZERO, hand, Vector3(25, 0, 0))
		w = _pivot(Vector3.ZERO, tilt, Vector3(0, -90, 0))
	elif WeaponModel.TWO_HAND_BLADES.has(design):
		# On the back, hilt over the left shoulder.
		w = _pivot(Vector3(-0.2, 0.815, -0.27 * b), _body, Vector3(180, 0, -22))
	else:
		# Axes, hammers and the glaive: head up over the left shoulder.
		w = _pivot(Vector3(0.05, 0.12, -0.27 * b), _body, Vector3(0, 0, 22))
	WeaponModel.two_hander(self, w, design, gear.get("vapen", {}))
	# Carrying straps across the chest (not part of the weapon's icon).
	var kept := _in_gear
	_in_gear = false
	_box(_body, Vector3(0.05, 0.62, 0.02), LEATHER, Vector3(0.0, 0.33, 0.165 * b), Vector3(-6, 0, -36))
	_box(_body, Vector3(0.05, 0.62, 0.02), LEATHER, Vector3(0.0, 0.33, -0.17 * b), Vector3(6, 0, 36))
	_box(_body, Vector3(0.06, 0.06, 0.025), accent, Vector3(-0.02, 0.36, 0.175 * b), Vector3(0, 0, -36), true)
	_in_gear = kept


## Remembers the weapon hand so attacks can turn the wrist.
func _set_weapon_hand(hand: Node3D, rest_deg: float) -> void:
	_weapon_hand = hand
	_weapon_hand_rest = hand.rotation.x
	_weapon_rest_deg = rest_deg


## The design of the worn weapon (gear_designs.gd), or the class default.
func _weapon_design(fallback: String) -> String:
	var e: Dictionary = gear.get("vapen", {})
	var d := str(e.get("design", ""))
	return d if d != "" else fallback


## Miners (villagers and the mine's monsters): a pickaxe in hand.
func _build_pickaxe() -> void:
	_r_shoulder_pose = -0.25
	_r_elbow_pose = -0.85
	var hand := _hand_pivot(_right_elbow, _r_shoulder_pose + _r_elbow_pose)
	var pick := _pivot(Vector3(0, 0.0, 0.03), hand, Vector3(10, 0, 0))
	_cyl(pick, 0.026, 0.03, 0.95, WOOD, Vector3(0, 0.28, 0), Vector3.ZERO, false, 8)
	_box(pick, Vector3(0.07, 0.08, 0.07), STEEL_DARK, Vector3(0, 0.74, 0), Vector3.ZERO, true)
	# Curved iron head: two tapering spikes.
	for sz: float in [-1.0, 1.0]:
		_box(pick, Vector3(0.05, 0.05, 0.22), STEEL, Vector3(0, 0.72, sz * 0.14), Vector3(sz * 14.0, 0, 0), true)
		_prism(pick, Vector3(0.05, 0.12, 0.05), STEEL, Vector3(0, 0.68, sz * 0.28), Vector3(sz * -76.0, 0, 0), true)


func _build_staff() -> void:
	_r_shoulder_pose = -0.12
	_r_elbow_pose = -1.1
	var hand := _hand_pivot(_right_elbow, _r_shoulder_pose + _r_elbow_pose)
	_set_weapon_hand(hand, 0.0)
	# Turned so the flat ornaments face the sides (and the battle camera).
	var w := _pivot(Vector3.ZERO, hand, Vector3(0, -90, 0))
	WeaponModel.staff(self, w, _weapon_design("krystall"), gear.get("vapen", {}))


func _build_bow() -> void:
	var cls := class_data
	var accent: Color = cls.accent_color
	_l_shoulder_pose = -0.1
	_l_elbow_pose = -0.62
	var bow := _hand_pivot(_left_elbow, _l_shoulder_pose + _l_elbow_pose)
	WeaponModel.bow(self, bow, _weapon_design("recurve"), gear.get("vapen", {}))
	var kept := _in_gear
	_in_gear = false
	# Quiver with fletched arrows on the back.
	var quiver := _pivot(Vector3(0.08, 0.34, -0.2 * cls.bulk), _body, Vector3(0, 0, -20))
	_cyl(quiver, 0.07, 0.06, 0.5, LEATHER, Vector3.ZERO, Vector3.ZERO, false, 10)
	_cyl(quiver, 0.075, 0.075, 0.03, accent, Vector3(0, 0.24, 0), Vector3.ZERO, true, 10)
	_cyl(quiver, 0.065, 0.065, 0.025, accent, Vector3(0, -0.2, 0), Vector3.ZERO, true, 10)
	_box(quiver, Vector3(0.02, 0.36, 0.01), LEATHER_DARK, Vector3(0, -0.01, 0.066))
	var fletch := [Color("e9e2d0"), Color("b8322a"), Color("e9e2d0"), Color("3e6a8a"), Color("e9e2d0")]
	for i in 5:
		var off := Vector3((i % 3 - 1) * 0.03, 0.36, (i / 3 - 0.5) * 0.04)
		_cyl(quiver, 0.006, 0.006, 0.26, WOOD, off + Vector3(0, -0.06, 0), Vector3.ZERO, false, 4)
		_box(quiver, Vector3(0.04, 0.07, 0.004), fletch[i], off + Vector3(0, 0.04, 0))
		_box(quiver, Vector3(0.004, 0.07, 0.04), fletch[i], off + Vector3(0, 0.04, 0))
	_box(_body, Vector3(0.04, 0.62, 0.02), LEATHER_DARK, Vector3(0.0, 0.33, 0.17 * cls.bulk), Vector3(-6, 0, 34))
	_box(_body, Vector3(0.04, 0.62, 0.02), LEATHER_DARK, Vector3(0.0, 0.33, -0.17 * cls.bulk), Vector3(6, 0, -34))
	_in_gear = kept


func _build_sword_and_shield() -> void:
	var cls := class_data
	var accent: Color = cls.accent_color
	var blue: Color = cls.cape_color
	# One-handed weapon in the right hand, resting forward and down, its flat
	# turned to the side.
	_r_shoulder_pose = -0.08
	_r_elbow_pose = -0.5
	var hand := _hand_pivot(_right_elbow, _r_shoulder_pose + _r_elbow_pose)
	_set_weapon_hand(hand, 115.0)
	var holder := _pivot(Vector3.ZERO, hand, Vector3(115, 0, 0))
	var weapon := _pivot(Vector3.ZERO, holder, Vector3(0, -90, 0))
	WeaponModel.one_hander(self, weapon, _weapon_design("langsverd"), gear.get("vapen", {}))

	# Heater shield strapped to the left forearm.
	_l_shoulder_pose = 0.05
	_l_elbow_pose = -1.3
	var mount := _pivot(Vector3(-0.07, -0.14, 0.0), _left_elbow,
		Vector3(-rad_to_deg(_l_shoulder_pose + _l_elbow_pose), 0, 0))
	var shield := _pivot(Vector3.ZERO, mount, Vector3(0, -78, 0))
	# Gear icons: the shield is its own item, separate from the sword.
	var sword_kept := _in_gear
	_in_gear = gear.has("skjold")
	var e: Dictionary = gear.get("skjold", {})
	var face: Color = e.get("col", cls.secondary_color)
	var trim: Color = e.get("trim", accent)
	var design := str(e.get("design", ""))
	GearModel.shield_face(self, shield, design if design != "" else "heater", 0.46, face, trim, blue, e)
	_in_gear = sword_kept


# -----------------------------------------------------------------------------
# Animation
# -----------------------------------------------------------------------------

## speed_ratio: 0 = standing still, 1 = full walking speed.
func animate(delta: float, speed_ratio: float) -> void:
	if _body == null:
		return
	_time += delta
	speed_ratio = clampf(speed_ratio, 0.0, 1.2)
	_phase += delta * (4.0 + 6.0 * speed_ratio)
	var s := sin(_phase)
	var swing := s * 0.62 * speed_ratio * _leg_swing_scale
	_left_leg.rotation.x = -swing
	_right_leg.rotation.x = swing
	# Knees bend while the leg travels forward (and a little at rest).
	_left_knee.rotation.x = 0.05 + maxf(0.0, sin(_phase + 1.2)) * 0.95 * speed_ratio * _leg_swing_scale
	_right_knee.rotation.x = 0.05 + maxf(0.0, sin(_phase + 1.2 + PI)) * 0.95 * speed_ratio * _leg_swing_scale

	var idle := sin(_time * 1.8)
	var arm_swing := s * 0.55 * speed_ratio
	var l_free := _l_elbow_pose > -0.3
	var r_free := _r_elbow_pose > -0.3
	_left_arm.rotation.x = _l_shoulder_pose + arm_swing * (1.0 if l_free else 0.25)
	_right_arm.rotation.x = _r_shoulder_pose - arm_swing * (1.0 if r_free else 0.25)
	_left_elbow.rotation.x = _l_elbow_pose - (maxf(0.0, -arm_swing) * 0.5 if l_free else 0.0)
	_right_elbow.rotation.x = _r_elbow_pose - (maxf(0.0, arm_swing) * 0.5 if r_free else 0.0)
	var styled := ATTACK_POSES.has(attack_style)
	if attack_pose > 0.0 and not styled:
		if class_data.weapon == CharacterClass.Weapon.BOW:
			_left_arm.rotation.x -= attack_pose * 1.0
			_left_elbow.rotation.x += attack_pose * 0.55
			_right_arm.rotation.x -= attack_pose * 1.3
			_right_elbow.rotation.x -= attack_pose * 0.9
		else:
			_right_arm.rotation.x -= attack_pose * 1.7
			_right_elbow.rotation.x += attack_pose * 0.5
	_left_arm.rotation.z = -0.07 - idle * 0.015 * (1.0 - speed_ratio)
	_right_arm.rotation.z = 0.07 + idle * 0.015 * (1.0 - speed_ratio)

	var bob := absf(s) * 0.045 * speed_ratio
	var breathe := idle * 0.008 * (1.0 - speed_ratio)
	_body.position.y = HIP_Y + bob + breathe
	_left_leg.position.y = HIP_Y - 0.02 + bob
	_right_leg.position.y = HIP_Y - 0.02 + bob
	_body.rotation.x = 0.06 * speed_ratio + (attack_pose * 0.12 if not styled else 0.0)
	_body.rotation.y = s * 0.08 * speed_ratio
	_head.rotation.y = -s * 0.06 * speed_ratio + sin(_time * 0.5) * 0.06 * (1.0 - speed_ratio)
	_head.rotation.x = -0.04 * speed_ratio
	if _weapon_hand:
		_weapon_hand.rotation.x = _weapon_hand_rest
	if styled and attack_pose != 0.0:
		_apply_attack_pose()
	if _cape:
		_cape.rotation.x = 0.1 + 0.4 * speed_ratio + sin(_time * 2.6 + _phase * 0.5) * 0.05
	if _hair_back:
		_hair_back.rotation.x = 0.06 + 0.15 * speed_ratio + sin(_time * 2.2) * 0.03
	if _orbit:
		_orbit.rotation.y = _time * 1.6


## Blends the current attack style's wind-up (attack_pose > 0) or
## follow-through (attack_pose < 0) onto the rest pose.
func _apply_attack_pose() -> void:
	var rows: Array = ATTACK_POSES[attack_style]
	var row: Array = rows[0] if attack_pose > 0.0 else rows[1]
	var k := absf(attack_pose)
	_right_arm.rotation.x += row[0] * k
	_right_elbow.rotation.x += row[1] * k
	_right_arm.rotation.z += row[2] * k
	_left_arm.rotation.x += row[3] * k
	_left_elbow.rotation.x += row[4] * k
	_left_arm.rotation.z += row[5] * k
	_body.rotation.x += row[6] * k
	_body.rotation.y += row[7] * k
	_head.rotation.x += row[8] * k
	var stride: float = row[9] * k
	_left_leg.rotation.x -= stride
	_right_leg.rotation.x += stride * 0.7
	_left_knee.rotation.x += stride * 0.5
	_right_knee.rotation.x += stride * 0.35
	var angle: float = row[10]
	if _weapon_hand and not is_nan(angle):
		# Turn the wrist so the weapon reaches its angle, whatever the arm does.
		var wrist: float = deg_to_rad(angle - _weapon_rest_deg) - (float(row[0]) + float(row[1]))
		_weapon_hand.rotation.x = _weapon_hand_rest + wrist * k
