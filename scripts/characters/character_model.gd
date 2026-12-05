extends Node3D
## Procedural low-poly hero model whose look is driven by a class resource
## (character_class.gd): armour, headgear, weapon and colours.
## Used both in Greenvale (player) and in the character creation preview.
## Faces local +Z. Call `apply_class(cls)` once, then `animate()` every frame.

const PropFactory := preload("res://scripts/world/prop_factory.gd")
const CharacterClass := preload("res://scripts/data/character_class.gd")

const STEEL := Color("d7dce2")
const DARK_LEATHER := Color("4a2f1f")
const WOOD := Color("5b3a24")
const EYE := Color("2b2233")
const BLUSH := Color("f5a5a0")

var class_data: Resource = null

var _body: Node3D
var _head: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _cape: Node3D
var _phase := 0.0
var _time := 0.0
## Arm pose offsets (holding a staff/bow keeps the arm slightly forward).
var _right_arm_pose := 0.0
var _left_arm_pose := 0.0


func apply_class(cls: Resource) -> void:
	class_data = cls
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_cape = null
	_right_arm_pose = 0.0
	_left_arm_pose = 0.0
	_build_legs()
	_build_torso()
	_build_head()
	_build_arms()
	if cls.has_cape:
		_build_cape()
	_build_weapon()


func _pivot(pos: Vector3, parent: Node3D) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	parent.add_child(p)
	return p


# -----------------------------------------------------------------------------
# Body parts
# -----------------------------------------------------------------------------

func _build_legs() -> void:
	var cls := class_data
	var leg_color: Color
	var boot_color: Color
	match cls.armor:
		CharacterClass.Armor.HEAVY:
			leg_color = cls.primary_color.darkened(0.25)
			boot_color = cls.primary_color.darkened(0.45)
		CharacterClass.Armor.PLATE:
			leg_color = cls.primary_color
			boot_color = cls.primary_color.darkened(0.2)
		CharacterClass.Armor.ROBE:
			leg_color = cls.secondary_color
			boot_color = DARK_LEATHER
		_:
			leg_color = cls.secondary_color
			boot_color = DARK_LEATHER
	_left_leg = _pivot(Vector3(-0.14 * cls.bulk, 0.78, 0), self)
	_right_leg = _pivot(Vector3(0.14 * cls.bulk, 0.78, 0), self)
	for leg: Node3D in [_left_leg, _right_leg]:
		PropFactory.add_cylinder(leg, 0.1, 0.09, 0.5, leg_color, Vector3(0, -0.25, 0), 8)
		PropFactory.add_box(leg, Vector3(0.21, 0.26, 0.31), boot_color, Vector3(0, -0.6, 0.04))
		if cls.armor == CharacterClass.Armor.PLATE or cls.armor == CharacterClass.Armor.HEAVY:
			PropFactory.add_sphere(leg, 0.1, leg_color.lightened(0.1), Vector3(0, -0.3, 0.05), Vector3(1, 0.8, 0.8), 8)
		else:
			PropFactory.add_box(leg, Vector3(0.23, 0.06, 0.33), boot_color.lightened(0.15), Vector3(0, -0.47, 0.04))


func _build_torso() -> void:
	var cls := class_data
	var b: float = cls.bulk
	_body = _pivot(Vector3(0, 0.78, 0), self)
	PropFactory.add_cylinder(_body, 0.24 * b, 0.3 * b, 0.62, cls.primary_color, Vector3(0, 0.33, 0), 10)

	match cls.armor:
		CharacterClass.Armor.HEAVY:
			# Battle skirt, fur collar and belt.
			PropFactory.add_cylinder(_body, 0.31 * b, 0.4 * b, 0.32, cls.secondary_color, Vector3(0, -0.02, 0), 10)
			PropFactory.add_cylinder(_body, 0.32 * b, 0.32 * b, 0.1, DARK_LEATHER, Vector3(0, 0.13, 0), 10)
			PropFactory.add_box(_body, Vector3(0.14, 0.12, 0.05), cls.accent_color, Vector3(0, 0.13, 0.32 * b))
			PropFactory.add_cylinder(_body, 0.2 * b, 0.34 * b, 0.14, Color("8a6a4a"), Vector3(0, 0.64, 0), 10)
			PropFactory.add_box(_body, Vector3(0.36 * b, 0.36, 0.05), cls.primary_color.lightened(0.15), Vector3(0, 0.36, 0.27 * b))
		CharacterClass.Armor.PLATE:
			# Plate skirt, white tabard with a golden emblem.
			PropFactory.add_cylinder(_body, 0.31 * b, 0.38 * b, 0.28, cls.primary_color.darkened(0.08), Vector3(0, -0.0, 0), 10)
			PropFactory.add_box(_body, Vector3(0.32 * b, 0.78, 0.04), cls.secondary_color, Vector3(0, 0.18, 0.29 * b), Vector3(-6, 0, 0))
			PropFactory.add_box(_body, Vector3(0.06, 0.26, 0.05), cls.accent_color, Vector3(0, 0.36, 0.31 * b))
			PropFactory.add_box(_body, Vector3(0.2, 0.06, 0.05), cls.accent_color, Vector3(0, 0.4, 0.31 * b))
			PropFactory.add_cylinder(_body, 0.31 * b, 0.31 * b, 0.07, cls.accent_color, Vector3(0, 0.13, 0), 10)
			PropFactory.add_cylinder(_body, 0.17, 0.24 * b, 0.08, cls.accent_color, Vector3(0, 0.64, 0), 10)
		CharacterClass.Armor.ROBE:
			# Long robe reaching the ground, sash and high collar.
			PropFactory.add_cylinder(_body, 0.3 * b, 0.47, 0.82, cls.primary_color, Vector3(0, -0.36, 0), 12)
			PropFactory.add_cylinder(_body, 0.475, 0.48, 0.07, cls.accent_color, Vector3(0, -0.74, 0), 12)
			PropFactory.add_cylinder(_body, 0.3 * b, 0.3 * b, 0.09, cls.secondary_color, Vector3(0, 0.13, 0), 10)
			PropFactory.add_box(_body, Vector3(0.07, 0.9, 0.03), cls.accent_color, Vector3(0, -0.2, 0.36), Vector3(-12, 0, 0))
			PropFactory.add_cylinder(_body, 0.2, 0.18, 0.14, cls.secondary_color, Vector3(0, 0.66, 0), 10)
		_:
			# Leather vest, belt with pouches.
			PropFactory.add_cylinder(_body, 0.32 * b, 0.36 * b, 0.18, cls.primary_color, Vector3(0, 0.02, 0), 10)
			PropFactory.add_box(_body, Vector3(0.34 * b, 0.42, 0.05), cls.secondary_color, Vector3(0, 0.36, 0.26 * b))
			PropFactory.add_cylinder(_body, 0.31 * b, 0.31 * b, 0.08, DARK_LEATHER, Vector3(0, 0.12, 0), 10)
			PropFactory.add_box(_body, Vector3(0.1, 0.1, 0.04), cls.accent_color, Vector3(0, 0.12, 0.31 * b))
			PropFactory.add_box(_body, Vector3(0.16, 0.16, 0.1), DARK_LEATHER, Vector3(-0.27 * b, 0.05, 0.12))
			PropFactory.add_box(_body, Vector3(0.12, 0.12, 0.08), DARK_LEATHER, Vector3(0.28 * b, 0.06, 0.1))
			PropFactory.add_box(_body, Vector3(0.06, 0.75, 0.04), DARK_LEATHER, Vector3(0, 0.36, 0.27 * b), Vector3(0, 0, -38))


func _build_head() -> void:
	var cls := class_data
	_head = _pivot(Vector3(0, 0.92, 0), _body)
	PropFactory.add_sphere(_head, 0.25, cls.skin_color, Vector3.ZERO, Vector3.ONE, 14)

	var face_visible: bool = cls.headgear != CharacterClass.Headgear.GREAT_HELM
	if face_visible:
		for sx: float in [-1.0, 1.0]:
			PropFactory.add_sphere(_head, 0.035, EYE, Vector3(sx * 0.09, 0.02, 0.225), Vector3.ONE, 6)
			PropFactory.add_sphere(_head, 0.04, BLUSH, Vector3(sx * 0.15, -0.07, 0.19), Vector3(1, 0.6, 0.4), 6)
		PropFactory.add_sphere(_head, 0.04, cls.skin_color.darkened(0.05), Vector3(0, -0.03, 0.25), Vector3.ONE, 6)

	var dark: Color = cls.primary_color.darkened(0.2)
	match cls.headgear:
		CharacterClass.Headgear.HORNED_HELM:
			PropFactory.add_sphere(_head, 0.27, dark, Vector3(0, 0.07, -0.01), Vector3(1, 0.82, 1), 12)
			PropFactory.add_cylinder(_head, 0.28, 0.28, 0.06, cls.accent_color, Vector3(0, 0.05, 0), 12)
			PropFactory.add_box(_head, Vector3(0.05, 0.16, 0.05), dark, Vector3(0, 0.03, 0.26))
			for sx: float in [-1.0, 1.0]:
				PropFactory.add_cylinder(_head, 0.0, 0.07, 0.3, Color("efe6d0"), Vector3(sx * 0.3, 0.17, 0), 8, Vector3(0, 0, -sx * 55.0))
			# Braided beard.
			PropFactory.add_sphere(_head, 0.15, cls.hair_color, Vector3(0, -0.17, 0.12), Vector3(1.1, 0.9, 0.8), 8)
			PropFactory.add_cylinder(_head, 0.06, 0.03, 0.18, cls.hair_color, Vector3(0, -0.3, 0.15), 6)
		CharacterClass.Headgear.WIZARD_HAT:
			PropFactory.add_sphere(_head, 0.26, cls.hair_color, Vector3(0, 0.02, -0.07), Vector3(1, 1, 1), 12)
			PropFactory.add_cylinder(_head, 0.44, 0.44, 0.04, cls.primary_color, Vector3(0, 0.17, 0), 16)
			PropFactory.add_cylinder(_head, 0.2, 0.25, 0.07, cls.accent_color, Vector3(0, 0.22, 0), 12)
			PropFactory.add_cylinder(_head, 0.06, 0.24, 0.42, cls.primary_color, Vector3(0, 0.45, -0.03), 12, Vector3(-10, 0, 0))
			PropFactory.add_cylinder(_head, 0.0, 0.07, 0.24, cls.primary_color, Vector3(0, 0.74, -0.12), 8, Vector3(-38, 0, 0))
			PropFactory.add_sphere(_head, 0.05, cls.accent_color, Vector3(0, 0.82, -0.2), Vector3.ONE, 6, 1.5)
			PropFactory.add_sphere(_head, 0.13, cls.hair_color, Vector3(0, -0.17, 0.14), Vector3(1.1, 1.0, 0.7), 8)
			PropFactory.add_cylinder(_head, 0.08, 0.0, 0.22, cls.hair_color, Vector3(0, -0.33, 0.15), 6)
		CharacterClass.Headgear.HOOD:
			PropFactory.add_sphere(_head, 0.3, dark, Vector3(0, 0.05, -0.09), Vector3(1, 1, 1.05), 12)
			PropFactory.add_cylinder(_head, 0.0, 0.12, 0.3, dark, Vector3(0, 0.0, -0.37), 8, Vector3(-75, 0, 0))
			PropFactory.add_box(_head, Vector3(0.3, 0.08, 0.1), cls.hair_color, Vector3(0, 0.16, 0.16), Vector3(-20, 0, 0))
			PropFactory.add_cylinder(_head, 0.3, 0.34, 0.12, dark, Vector3(0, -0.24, -0.02), 12)
		CharacterClass.Headgear.GREAT_HELM:
			PropFactory.add_cylinder(_head, 0.27, 0.27, 0.42, cls.primary_color, Vector3(0, 0.0, 0), 12)
			PropFactory.add_sphere(_head, 0.27, cls.primary_color, Vector3(0, 0.2, 0), Vector3(1, 0.6, 1), 12)
			PropFactory.add_box(_head, Vector3(0.32, 0.045, 0.06), Color("1c1c24"), Vector3(0, 0.04, 0.255))
			PropFactory.add_box(_head, Vector3(0.05, 0.36, 0.06), cls.accent_color, Vector3(0, 0.02, 0.265))
			PropFactory.add_cylinder(_head, 0.28, 0.28, 0.05, cls.accent_color, Vector3(0, -0.19, 0), 12)
			PropFactory.add_sphere(_head, 0.1, cls.cape_color, Vector3(0, 0.36, -0.06), Vector3(0.6, 1.4, 1.6), 8)


func _build_arms() -> void:
	var cls := class_data
	var b: float = cls.bulk
	_left_arm = _pivot(Vector3(-0.33 * b, 0.62, 0), _body)
	_right_arm = _pivot(Vector3(0.33 * b, 0.62, 0), _body)
	var sleeve: Color = cls.primary_color
	var hand: Color = cls.skin_color
	var armored: bool = cls.armor == CharacterClass.Armor.PLATE or cls.armor == CharacterClass.Armor.HEAVY
	if armored:
		hand = cls.primary_color.darkened(0.15)
	for arm: Node3D in [_left_arm, _right_arm]:
		if cls.armor == CharacterClass.Armor.ROBE:
			PropFactory.add_cylinder(arm, 0.08, 0.14, 0.48, sleeve, Vector3(0, -0.25, 0), 8)
			PropFactory.add_cylinder(arm, 0.145, 0.145, 0.05, cls.accent_color, Vector3(0, -0.48, 0), 8)
		else:
			PropFactory.add_cylinder(arm, 0.08, 0.07, 0.45, sleeve, Vector3(0, -0.24, 0), 8)
			PropFactory.add_cylinder(arm, 0.085, 0.085, 0.12, DARK_LEATHER if not armored else cls.accent_color, Vector3(0, -0.42, 0), 8)
		PropFactory.add_sphere(arm, 0.075, hand, Vector3(0, -0.53, 0), Vector3.ONE, 8)
		# Shoulder piece.
		if armored:
			PropFactory.add_sphere(arm, 0.16 * b, cls.primary_color.lightened(0.08), Vector3(0, 0.0, 0), Vector3(1, 0.75, 1), 10)
			PropFactory.add_cylinder(arm, 0.17 * b, 0.17 * b, 0.04, cls.accent_color, Vector3(0, -0.05, 0), 10)
			if cls.armor == CharacterClass.Armor.HEAVY:
				PropFactory.add_cylinder(arm, 0.0, 0.05, 0.16, Color("efe6d0"), Vector3(0, 0.15, 0), 6)
		else:
			PropFactory.add_sphere(arm, 0.11, sleeve, Vector3(0, -0.02, 0), Vector3.ONE, 8)


func _build_cape() -> void:
	var cls := class_data
	_cape = _pivot(Vector3(0, 0.62, -0.24 * cls.bulk), _body)
	PropFactory.add_box(_cape, Vector3(0.58 * cls.bulk, 1.0, 0.04), cls.cape_color, Vector3(0, -0.5, -0.02))
	PropFactory.add_box(_cape, Vector3(0.62 * cls.bulk, 0.08, 0.06), cls.accent_color, Vector3(0, -0.02, 0))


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


func _build_greatsword() -> void:
	var cls := class_data
	var sword := _pivot(Vector3(0, 0.36, -0.36 * cls.bulk), _body)
	sword.rotation_degrees = Vector3(0, 0, -32)
	PropFactory.add_box(sword, Vector3(0.14, 1.25, 0.035), STEEL, Vector3(0, -0.05, 0))
	PropFactory.add_box(sword, Vector3(0.04, 1.1, 0.04), STEEL.darkened(0.15), Vector3(0, -0.05, 0))
	PropFactory.add_prism(sword, Vector3(0.14, 0.14, 0.035), STEEL, Vector3(0, -0.74, 0), Vector3(180, 0, 0))
	PropFactory.add_box(sword, Vector3(0.44, 0.07, 0.08), cls.accent_color, Vector3(0, 0.6, 0))
	PropFactory.add_cylinder(sword, 0.035, 0.035, 0.3, DARK_LEATHER, Vector3(0, 0.78, 0), 6)
	PropFactory.add_sphere(sword, 0.06, cls.accent_color, Vector3(0, 0.95, 0), Vector3.ONE, 6)
	# Leather strap across the chest.
	PropFactory.add_box(_body, Vector3(0.07, 0.8, 0.04), DARK_LEATHER, Vector3(0, 0.36, 0.28 * cls.bulk), Vector3(0, 0, 38))


func _build_staff() -> void:
	var cls := class_data
	_right_arm_pose = -0.35
	var staff := _pivot(Vector3(0, -0.53, 0.02), _right_arm)
	staff.rotation_degrees = Vector3(20, 0, 0)
	PropFactory.add_cylinder(staff, 0.035, 0.045, 1.8, WOOD, Vector3(0, 0.2, 0), 6)
	PropFactory.add_cylinder(staff, 0.06, 0.04, 0.12, cls.accent_color, Vector3(0, 1.05, 0), 8)
	for i in 3:
		var a := float(i) / 3.0 * TAU
		PropFactory.add_cylinder(staff, 0.0, 0.025, 0.24, cls.accent_color,
			Vector3(cos(a) * 0.08, 1.2, sin(a) * 0.08), 4, Vector3(sin(a) * 25.0, 0, -cos(a) * 25.0))
	var orb := PropFactory.add_sphere(staff, 0.1, cls.aura_color, Vector3(0, 1.24, 0), Vector3.ONE, 10, 2.2)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A small spellbook on the belt.
	PropFactory.add_box(_body, Vector3(0.16, 0.2, 0.07), Color("7a2a2a"), Vector3(-0.28, 0.06, 0.14), Vector3(0, 30, 0))


func _build_bow() -> void:
	var cls := class_data
	_left_arm_pose = -0.3
	var bow := _pivot(Vector3(0, -0.53, 0.04), _left_arm)
	bow.rotation_degrees = Vector3(15, 0, 0)
	var radius := 0.55
	var points: Array[Vector3] = []
	for i in 7:
		var a := deg_to_rad(-65.0 + i * (130.0 / 6.0))
		points.append(Vector3(0, sin(a) * radius, cos(a) * radius - radius * 0.75))
	for i in points.size() - 1:
		var a := points[i]
		var c := points[i + 1]
		var d := c - a
		var seg := PropFactory.add_cylinder(bow, 0.028, 0.028, d.length() + 0.02, WOOD.lightened(0.15), (a + c) * 0.5, 6)
		seg.rotation.x = atan2(d.z, d.y)
	var top := points[0]
	var bottom := points[points.size() - 1]
	PropFactory.add_cylinder(bow, 0.006, 0.006, top.distance_to(bottom), Color("efe6d0"), (top + bottom) * 0.5, 4)
	PropFactory.add_cylinder(bow, 0.035, 0.035, 0.14, DARK_LEATHER, points[3], 6)
	# Quiver with arrows on the back.
	var quiver := _pivot(Vector3(0.12, 0.38, -0.3), _body)
	quiver.rotation_degrees = Vector3(0, 0, -18)
	PropFactory.add_cylinder(quiver, 0.1, 0.09, 0.55, cls.secondary_color, Vector3.ZERO, 8)
	PropFactory.add_cylinder(quiver, 0.105, 0.105, 0.04, cls.accent_color, Vector3(0, 0.26, 0), 8)
	for i in 4:
		var off := Vector3((i % 2 - 0.5) * 0.08, 0.38, (i / 2 - 0.5) * 0.07)
		PropFactory.add_cylinder(quiver, 0.01, 0.01, 0.3, WOOD, off, 4)
		PropFactory.add_box(quiver, Vector3(0.06, 0.09, 0.01), Color("f4efe4"), off + Vector3(0, 0.13, 0))
	PropFactory.add_box(_body, Vector3(0.06, 0.78, 0.04), DARK_LEATHER, Vector3(0, 0.36, -0.27), Vector3(0, 0, 35))


func _build_sword_and_shield() -> void:
	var cls := class_data
	# Sword in the right hand, pointing forward and down.
	var sword := _pivot(Vector3(0, -0.53, 0.03), _right_arm)
	sword.rotation_degrees = Vector3(70, 0, 0)
	PropFactory.add_cylinder(sword, 0.03, 0.03, 0.16, DARK_LEATHER, Vector3(0, 0.0, 0), 6)
	PropFactory.add_box(sword, Vector3(0.28, 0.05, 0.06), cls.accent_color, Vector3(0, -0.1, 0))
	PropFactory.add_box(sword, Vector3(0.08, 0.72, 0.03), STEEL, Vector3(0, -0.47, 0))
	PropFactory.add_prism(sword, Vector3(0.08, 0.1, 0.03), STEEL, Vector3(0, -0.88, 0), Vector3(180, 0, 0))
	PropFactory.add_sphere(sword, 0.045, cls.accent_color, Vector3(0, 0.1, 0), Vector3.ONE, 6)
	# Kite shield on the left arm, facing outward.
	var shield := _pivot(Vector3(-0.1, -0.3, 0.04), _left_arm)
	shield.rotation_degrees = Vector3(0, -80, 0)
	PropFactory.add_box(shield, Vector3(0.5, 0.52, 0.06), cls.secondary_color, Vector3(0, 0.06, 0))
	PropFactory.add_prism(shield, Vector3(0.5, 0.3, 0.06), cls.secondary_color, Vector3(0, -0.35, 0), Vector3(180, 0, 0))
	PropFactory.add_box(shield, Vector3(0.56, 0.05, 0.08), cls.accent_color, Vector3(0, 0.33, 0))
	for sx: float in [-1.0, 1.0]:
		PropFactory.add_box(shield, Vector3(0.05, 0.56, 0.08), cls.accent_color, Vector3(sx * 0.26, 0.06, 0))
	PropFactory.add_cylinder(shield, 0.12, 0.12, 0.03, cls.accent_color, Vector3(0, 0.08, 0.04), 12, Vector3(90, 0, 0))
	PropFactory.add_box(shield, Vector3(0.05, 0.4, 0.03), cls.cape_color, Vector3(0, 0.0, 0.06))
	PropFactory.add_box(shield, Vector3(0.3, 0.05, 0.03), cls.cape_color, Vector3(0, 0.1, 0.06))


# -----------------------------------------------------------------------------
# Animation
# -----------------------------------------------------------------------------

## speed_ratio: 0 = standing still, 1 = full walking speed.
func animate(delta: float, speed_ratio: float) -> void:
	if _body == null:
		return
	_time += delta
	speed_ratio = clampf(speed_ratio, 0.0, 1.2)
	_phase += delta * (4.0 + 6.5 * speed_ratio)
	var swing := sin(_phase) * 0.75 * speed_ratio
	_left_leg.rotation.x = swing
	_right_leg.rotation.x = -swing
	var arm_swing := swing * 0.8
	_left_arm.rotation.x = _left_arm_pose + (-arm_swing * (0.4 if _left_arm_pose != 0.0 else 1.0))
	_right_arm.rotation.x = _right_arm_pose + (arm_swing * (0.4 if _right_arm_pose != 0.0 else 1.0))
	_left_arm.rotation.z = -0.1
	_right_arm.rotation.z = 0.1
	var bob := absf(sin(_phase)) * 0.07 * speed_ratio
	var breathe := sin(_time * 2.2) * 0.012 * (1.0 - speed_ratio)
	_body.position.y = 0.78 + bob + breathe
	_body.rotation.x = 0.08 * speed_ratio
	if _cape:
		_cape.rotation.x = -0.15 - 0.45 * speed_ratio + sin(_time * 3.0 + _phase * 0.5) * 0.06
