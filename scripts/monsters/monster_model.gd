extends "res://scripts/characters/model_builder.gd"
## Procedural monster models: Goblin, Wolf and the Forest Warden (treant boss).
## Faces local +Z. Call `build(model)` once, then `animate()` every frame.
## `attack_pose` (0..1) is driven by the battle scene for attack gestures.

## Keep in step with monster_data.gd (creature_model.gd builds the rest).
enum Model { GOBLIN, WOLF, TREANT, HUMANOID, SPIRIT, GOLEM, TROLL, SPIDER, DRAKE, MINE_LORD, FALLEN_GUARDIAN }

var model_type: int = Model.GOBLIN
## 0 = rest, 1 = full attack gesture (set by tweens in the battle scene).
var attack_pose := 0.0

var _body: Node3D
var _head: Node3D
var _jaw: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _arm_l: Node3D
var _arm_r: Node3D
var _elbow_l: Node3D
var _elbow_r: Node3D
var _crown: Node3D
var _phase := 0.0
var _time := 0.0
## Colours and extra parts of this monster (monster_data.gd `look`).
var _look: Dictionary = {}


## Colour from the look, or the default.
func _c(key: String, default: String) -> Color:
	return Color(str(_look.get(key, default)))


func build(model: int) -> void:
	model_type = model
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_segments.clear()
	_legs.clear()
	_knees.clear()
	_jaw = null
	_tail = null
	_crown = null
	match model:
		Model.WOLF:
			_build_wolf()
		Model.TREANT:
			_build_treant()
		_:
			_build_goblin()
	merge_all()
	animate(0.0, 0.0)


## Height of the top of the model (for labels and effects).
func get_height() -> float:
	match model_type:
		Model.WOLF:
			return 1.15
		Model.TREANT:
			return 3.6
	return 1.25


# -----------------------------------------------------------------------------
# Goblin
# -----------------------------------------------------------------------------

func _build_goblin() -> void:
	var skin := _c("skin", "78a83e")
	var skin_dark := _c("skin_dark", skin.darkened(0.3).to_html(false))
	var cloth := _c("cloth", "6b4a2e")
	var cloth_dark := _c("cloth_dark", cloth.darkened(0.3).to_html(false))
	var eye := _c("eye", "ffd23c")

	var hip_y := 0.44
	for sx: float in [-1.0, 1.0]:
		var hip := _pivot(Vector3(sx * 0.1, hip_y, 0), self)
		var knee := _pivot(Vector3(0, -0.22, 0.02), hip)
		_limb(hip, 0.06, 0.05, 0.22, skin_dark)
		_limb(knee, 0.05, 0.04, 0.2, skin)
		_sph(knee, 0.06, skin_dark, Vector3(0, -0.21, 0.06), Vector3(1.0, 0.55, 1.7), false, 10)
		for k in 3:
			_cyl(knee, 0.0, 0.014, 0.05, Color("e9e0c8"), Vector3((k - 1) * 0.03, -0.22, 0.16), Vector3(80, 0, 0), false, 5)
		_legs.append(hip)
		_knees.append(knee)

	_body = _pivot(Vector3(0, hip_y, 0), self)
	_sph(_body, 0.17, skin, Vector3(0, 0.18, 0.02), Vector3(1.0, 1.05, 0.95), false, 14)
	_sph(_body, 0.13, skin.lightened(0.1), Vector3(0, 0.12, 0.07), Vector3(1.0, 0.9, 0.8), false, 12)
	# Ragged tunic with a belt and a bone trinket.
	_cyl(_body, 0.15, 0.2, 0.22, cloth, Vector3(0, 0.02, 0), Vector3.ZERO, false, 9)
	for i in 7:
		var a := float(i) / 7.0 * TAU
		_prism(_body, Vector3(0.08, 0.08, 0.02), cloth, Vector3(cos(a) * 0.19, -0.12, sin(a) * 0.19),
			Vector3(180, -rad_to_deg(a) + 90.0, 0))
	_cyl(_body, 0.165, 0.165, 0.04, cloth_dark, Vector3(0, 0.11, 0))
	_box(_body, Vector3(0.08, 0.025, 0.02), Color("efe6d0"), Vector3(0.05, 0.1, 0.17), Vector3(0, 0, 20))
	_box(_body, Vector3(0.12, 0.06, 0.02), cloth_dark, Vector3(0, 0.3, 0.14), Vector3(-10, 0, 25))

	_head = _pivot(Vector3(0, 0.36, 0.05), _body)
	_sph(_head, 0.17, skin, Vector3(0, 0.1, 0), Vector3(1.1, 0.95, 1.0), false, 16)
	_sph(_head, 0.12, skin, Vector3(0, 0.02, 0.06), Vector3(1.15, 0.8, 1.0), false, 12)
	# Long pointed ears.
	for sx: float in [-1.0, 1.0]:
		_cyl(_head, 0.0, 0.06, 0.26, skin, Vector3(sx * 0.27, 0.13, -0.03), Vector3(0, sx * 10.0, -sx * 75.0), false, 6)
		_cyl(_head, 0.0, 0.035, 0.18, Color("c77a6a"), Vector3(sx * 0.255, 0.13, -0.015), Vector3(0, sx * 10.0, -sx * 75.0), false, 6)
		# Big yellow eyes with slit pupils and angry brows.
		_sph(_head, 0.045, eye, Vector3(sx * 0.07, 0.13, 0.15), Vector3(1.1, 0.9, 0.6), false, 10)
		_box(_head, Vector3(0.012, 0.05, 0.01), Color("1b1208"), Vector3(sx * 0.07, 0.13, 0.177))
		_box(_head, Vector3(0.08, 0.02, 0.03), skin_dark, Vector3(sx * 0.07, 0.185, 0.15), Vector3(0, 0, sx * -22.0))
	_cyl(_head, 0.0, 0.04, 0.13, skin_dark, Vector3(0, 0.07, 0.21), Vector3(80, 0, 0), false, 8)
	_box(_head, Vector3(0.14, 0.02, 0.02), Color("3a1e14"), Vector3(0, -0.02, 0.165))
	for sx: float in [-1.0, 1.0]:
		_prism(_head, Vector3(0.025, 0.04, 0.015), Color("f2ead2"), Vector3(sx * 0.045, -0.002, 0.172), Vector3(180, 0, 0))
	# Scraggly hair tufts (or headgear).
	if not (_look.has("helmet") or _look.has("crown") or _look.has("hood")):
		for k in 3:
			_cyl(_head, 0.0, 0.025, 0.12, Color("2c2418"), Vector3((k - 1) * 0.05, 0.26, -0.04), Vector3(-20, 0, (k - 1) * 25.0), false, 5)
	_goblin_extras(skin, cloth, eye)

	# Long arms; rusty dagger in the right hand.
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var shoulder := _pivot(Vector3(sx * 0.17, 0.3, 0.03), _body)
		var elbow := _pivot(Vector3(0, -0.2, 0), shoulder)
		_limb(shoulder, 0.045, 0.038, 0.2, skin)
		_limb(elbow, 0.038, 0.032, 0.2, skin)
		_sph(elbow, 0.05, skin_dark, Vector3(0, -0.22, 0.01), Vector3(1, 1.1, 1.1), false, 8)
		if side == 1:
			_arm_r = shoulder
			_elbow_r = elbow
			if _goblin_weapon(elbow):
				continue
			var dagger := _pivot(Vector3(0, -0.23, 0.03), elbow, Vector3(75, 0, 0))
			_cyl(dagger, 0.018, 0.018, 0.1, Color("3a2a1c"), Vector3(0, 0.0, 0), Vector3.ZERO, false, 6)
			_box(dagger, Vector3(0.09, 0.02, 0.03), Color("6b5a44"), Vector3(0, -0.06, 0), Vector3.ZERO, true)
			_box(dagger, Vector3(0.075, 0.32, 0.018), Color("9a9084"), Vector3(0, -0.23, 0), Vector3.ZERO, true)
			_prism(dagger, Vector3(0.075, 0.09, 0.018), Color("9a9084"), Vector3(0, -0.435, 0), Vector3(180, 0, 0), true)
			_box(dagger, Vector3(0.03, 0.22, 0.02), Color("8a4a2a"), Vector3(0.015, -0.24, 0), Vector3.ZERO, true)
		else:
			_arm_l = shoulder
			_elbow_l = elbow
			if _look.get("staff", false):
				var staff := _pivot(Vector3(0, -0.23, 0.03), elbow, Vector3(80, 0, 0))
				_cyl(staff, 0.02, 0.025, 0.95, Color("8a6a4a"), Vector3(0, -0.1, 0), Vector3.ZERO, false, 6)
				_sph(staff, 0.06, Color("efe6d0"), Vector3(0, 0.4, 0), Vector3(1, 1.2, 1), false, 8)
				_glow(staff, 0.045, eye, Vector3(0, 0.47, 0.03), Vector3.ONE, 2.2, 8, 4)


## Extra goblin parts from the look: armour, helmet, crown, hood, mask, lamp.
func _goblin_extras(skin: Color, cloth: Color, eye: Color) -> void:
	var metal := Color("8a8f96")
	if _look.get("armor", false):
		_cyl(_body, 0.19, 0.17, 0.2, metal, Vector3(0, 0.2, 0.01), Vector3.ZERO, true, 10)
		for sx: float in [-1.0, 1.0]:
			_sph(_body, 0.09, metal.darkened(0.15), Vector3(sx * 0.18, 0.31, 0.02), Vector3(1.2, 0.7, 1.1), true, 8)
		_box(_body, Vector3(0.05, 0.05, 0.02), Color("c9a24a"), Vector3(0, 0.22, 0.19), Vector3.ZERO, true)
	if _look.get("helmet", false):
		_sph(_head, 0.19, metal, Vector3(0, 0.17, -0.01), Vector3(1.05, 0.7, 1.05), true, 12)
		_box(_head, Vector3(0.03, 0.1, 0.05), metal.darkened(0.2), Vector3(0, 0.1, 0.17), Vector3.ZERO, true)
		if _look.get("lamp", false):
			_cyl(_head, 0.04, 0.05, 0.05, Color("4a3a2a"), Vector3(0, 0.29, 0.1), Vector3(70, 0, 0), true, 8)
			_glow(_head, 0.035, Color("ffd27a"), Vector3(0, 0.3, 0.14), Vector3.ONE, 3.0, 8, 4)
	if _look.get("crown", false):
		_cyl(_head, 0.15, 0.15, 0.06, Color("c9a24a"), Vector3(0, 0.25, -0.02), Vector3.ZERO, true, 10)
		for k in 6:
			var a := float(k) / 6.0 * TAU
			_prism(_head, Vector3(0.04, 0.09, 0.02), Color("f2ead2"), Vector3(cos(a) * 0.15, 0.32, -0.02 + sin(a) * 0.15),
				Vector3(0, -rad_to_deg(a) + 90.0, 0))
	if _look.get("hood", false):
		_sph(_head, 0.2, cloth, Vector3(0, 0.13, -0.03), Vector3(1.1, 1.0, 1.05), false, 12)
		_cyl(_head, 0.0, 0.08, 0.16, cloth, Vector3(0, 0.3, -0.1), Vector3(-35, 0, 0), false, 6)
	if _look.get("mask", false):
		_box(_head, Vector3(0.2, 0.14, 0.03), Color("e8dcc0"), Vector3(0, 0.12, 0.17))
		for sx: float in [-1.0, 1.0]:
			_glow(_head, 0.025, eye, Vector3(sx * 0.05, 0.13, 0.19), Vector3.ONE, 2.4, 6, 3)
		for k in 5:
			_cyl(_head, 0.0, 0.025, 0.22, [Color("c04a3a"), Color("3a8ac0"), Color("e0b04a")][k % 3],
				Vector3((k - 2) * 0.05, 0.3, -0.06), Vector3(-25, 0, (k - 2) * 18.0), false, 5)


## The goblin's right-hand weapon from the look. Returns false for the dagger.
func _goblin_weapon(elbow: Node3D) -> bool:
	var kind := str(_look.get("weapon", "dagger"))
	if kind == "dagger":
		return false
	var w := _pivot(Vector3(0, -0.23, 0.03), elbow, Vector3(75, 0, 0))
	var wood := Color("5a3a24")
	var steel := Color("9aa0a8")
	match kind:
		"axe":
			_cyl(w, 0.025, 0.025, 0.7, wood, Vector3(0, -0.25, 0), Vector3.ZERO, false, 6)
			_box(w, Vector3(0.28, 0.24, 0.04), steel, Vector3(0.11, -0.52, 0), Vector3(0, 90, 0), true)
		"cleaver":
			_cyl(w, 0.025, 0.025, 0.25, wood, Vector3(0, -0.05, 0), Vector3.ZERO, false, 6)
			_box(w, Vector3(0.05, 0.62, 0.26), steel.darkened(0.15), Vector3(0, -0.48, 0.06), Vector3.ZERO, true)
			_box(w, Vector3(0.06, 0.62, 0.04), Color("d8dde4"), Vector3(0, -0.48, 0.2), Vector3.ZERO, true)
		"pick":
			_cyl(w, 0.018, 0.02, 0.6, wood, Vector3(0, -0.2, 0), Vector3.ZERO, false, 6)
			_cyl(w, 0.0, 0.03, 0.42, steel, Vector3(0, -0.5, 0), Vector3(0, 0, 90), true, 6)
	return true


# -----------------------------------------------------------------------------
# Wolf
# -----------------------------------------------------------------------------

func _build_wolf() -> void:
	var fur := _c("fur", "858891")
	var fur_dark := _c("fur_dark", "50535c")
	var belly := _c("belly", "d3cdc2")
	var eye := _c("eye", "ffb02e")

	_body = _pivot(Vector3(0, 0.72, 0), self)
	_sph(_body, 0.3, fur, Vector3(0, 0, -0.05), Vector3(0.85, 0.85, 1.75), false, 16)
	_sph(_body, 0.27, fur, Vector3(0, 0.04, 0.32), Vector3(1.0, 1.05, 1.0), false, 14)
	_sph(_body, 0.22, belly, Vector3(0, -0.1, 0.22), Vector3(0.9, 0.7, 1.4), false, 12)
	_sph(_body, 0.2, fur_dark, Vector3(0, 0.17, -0.05), Vector3(0.7, 0.4, 2.2), false, 12)
	# Neck ruff.
	for i in 8:
		var a := float(i) / 8.0 * TAU
		_sph(_body, 0.09, fur.lightened(0.06 * (i % 2)), Vector3(cos(a) * 0.2, 0.05 + sin(a) * 0.2, 0.45), Vector3(1, 1, 0.8), false, 8)

	_head = _pivot(Vector3(0, 0.18, 0.55), _body)
	_sph(_head, 0.17, fur, Vector3(0, 0.05, 0.05), Vector3(1.0, 0.9, 1.1), false, 14)
	_box(_head, Vector3(0.15, 0.1, 0.24), fur, Vector3(0, -0.0, 0.24), Vector3(8, 0, 0))
	_box(_head, Vector3(0.13, 0.07, 0.2), belly, Vector3(0, -0.04, 0.24), Vector3(8, 0, 0))
	_sph(_head, 0.035, Color("1a1a1e"), Vector3(0, 0.03, 0.36), Vector3(1.2, 0.9, 1), false, 8)
	for sx: float in [-1.0, 1.0]:
		_prism(_head, Vector3(0.1, 0.16, 0.05), fur_dark, Vector3(sx * 0.09, 0.2, -0.01), Vector3(-10, 0, sx * -12.0))
		_prism(_head, Vector3(0.05, 0.1, 0.02), Color("c48c82"), Vector3(sx * 0.09, 0.19, 0.012), Vector3(-10, 0, sx * -12.0))
		_glow(_head, 0.026, eye, Vector3(sx * 0.075, 0.09, 0.17), Vector3(1.2, 0.8, 0.6), 1.4, 8, 4)
		_box(_head, Vector3(0.07, 0.018, 0.03), fur_dark, Vector3(sx * 0.07, 0.125, 0.17), Vector3(0, 0, sx * -15.0))
	_jaw = _pivot(Vector3(0, -0.05, 0.14), _head)
	_box(_jaw, Vector3(0.12, 0.04, 0.2), belly.darkened(0.1), Vector3(0, -0.02, 0.1), Vector3(5, 0, 0))
	for sx: float in [-1.0, 1.0]:
		_prism(_jaw, Vector3(0.022, 0.045, 0.02), Color("f4efe2"), Vector3(sx * 0.045, 0.02, 0.17))
		_prism(_head, Vector3(0.022, 0.05, 0.02), Color("f4efe2"), Vector3(sx * 0.05, -0.07, 0.31), Vector3(180, 0, 0))

	# Legs: front pair under the chest, back pair under the hips.
	var leg_pos := [Vector3(-0.15, -0.08, 0.36), Vector3(0.15, -0.08, 0.36), Vector3(-0.15, -0.05, -0.42), Vector3(0.15, -0.05, -0.42)]
	for i in 4:
		var hip := _pivot(leg_pos[i], _body)
		var knee := _pivot(Vector3(0, -0.32, 0.0), hip)
		_limb(hip, 0.075, 0.05, 0.32, fur if i < 2 else fur_dark)
		_limb(knee, 0.045, 0.035, 0.3, fur)
		_sph(knee, 0.055, fur_dark, Vector3(0, -0.31, 0.04), Vector3(1, 0.6, 1.5), false, 8)
		_legs.append(hip)
		_knees.append(knee)

	_tail = _pivot(Vector3(0, 0.12, -0.55), _body, Vector3(-35, 0, 0))
	_sph(_tail, 0.08, fur, Vector3(0, 0.0, -0.1), Vector3(1, 1, 1.6), false, 10)
	_sph(_tail, 0.09, fur, Vector3(0, -0.06, -0.26), Vector3(1, 1, 1.7), false, 10)
	_sph(_tail, 0.07, belly, Vector3(0, -0.11, -0.42), Vector3(1, 1, 1.4), false, 10)
	if _look.get("frost", false):
		# Ice spikes along the back.
		for k in 6:
			_prism(_body, Vector3(0.07, 0.16 - abs(k - 2.5) * 0.02, 0.07), Color("cfeeff"), Vector3(0, 0.28, 0.35 - k * 0.14), Vector3(0, 45, 0))
	if _look.get("scars", false):
		for k in 3:
			_box(_body, Vector3(0.02, 0.18, 0.02), Color("6a3a3a"), Vector3(0.24, 0.05, 0.1 - k * 0.07), Vector3(0, 0, 20))
	if _look.get("shadow", false):
		_smoke(Color(str(_look.get("eye", "c070ff"))).darkened(0.3), 0.6)


## Drifting smoke or motes around a monster (shadow and spirit creatures).
func _smoke(color: Color, height: float, amount: int = 16, radius: float = 0.5) -> void:
	var motes := CPUParticles3D.new()
	motes.amount = amount
	motes.lifetime = 2.2
	motes.position = Vector3(0, height, 0)
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = radius
	motes.gravity = Vector3(0, 0.3, 0)
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.15
	motes.scale_amount_min = 0.6
	motes.scale_amount_max = 1.4
	var mesh := SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.12
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color, 0.55)
	mesh.material = mat
	motes.mesh = mesh
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)


# -----------------------------------------------------------------------------
# Forest Warden (treant boss)
# -----------------------------------------------------------------------------

func _build_treant() -> void:
	var bark := Color("5e4029")
	var bark_dark := Color("3d2918")
	var bark_light := Color("7d5a3c")
	var moss := Color("5d8a34")
	var leaf_colors := [Color("3f7d2c"), Color("56982f"), Color("d9822b"), Color("c4512f"), Color("e0b04a")]
	var glow := Color("8dff6a")

	# Root legs.
	for sx: float in [-1.0, 1.0]:
		var hip := _pivot(Vector3(sx * 0.32, 1.05, 0), self)
		var knee := _pivot(Vector3(0, -0.5, 0.03), hip)
		_limb(hip, 0.2, 0.16, 0.5, bark)
		_limb(knee, 0.16, 0.2, 0.52, bark)
		for k in 4:
			var a := deg_to_rad(-60.0 + k * 40.0) + (0.0 if sx > 0 else PI)
			_cyl(knee, 0.0, 0.08, 0.42, bark_dark, Vector3(cos(a) * 0.2, -0.5, sin(a) * 0.2 + 0.05),
				Vector3(rad_to_deg(sin(a)) * 1.1, 0, -rad_to_deg(cos(a)) * 1.1), false, 6)
		_legs.append(hip)
		_knees.append(knee)

	_body = _pivot(Vector3(0, 1.05, 0), self)
	_cyl(_body, 0.48, 0.42, 1.5, bark, Vector3(0, 0.72, 0), Vector3.ZERO, false, 12)
	_sph(_body, 0.44, bark, Vector3(0, 0.02, 0), Vector3(1.0, 0.6, 0.95), false, 12)
	for i in 10:
		var a := float(i) / 10.0 * TAU
		_box(_body, Vector3(0.07, 1.3 - (i % 3) * 0.2, 0.06), bark_dark if i % 2 == 0 else bark_light,
			Vector3(cos(a) * 0.45, 0.72, sin(a) * 0.45), Vector3(0, -rad_to_deg(a), 0))
	for p: Vector3 in [Vector3(0.3, 1.2, 0.3), Vector3(-0.38, 0.5, 0.2), Vector3(0.2, 0.2, -0.38), Vector3(-0.15, 1.35, -0.35)]:
		_sph(_body, 0.17, moss, p, Vector3(1.2, 0.5, 1.0), false, 10)
	# Mushrooms on the trunk.
	for p: Vector3 in [Vector3(0.43, 0.35, 0.15), Vector3(0.4, 0.45, 0.25), Vector3(-0.44, 0.95, -0.05)]:
		_cyl(_body, 0.012, 0.016, 0.06, Color("efe6d0"), p, Vector3(0, 0, -70 if p.x > 0 else 70), false, 6)
		_sph(_body, 0.05, Color("c4412f"), p + Vector3(signf(p.x) * 0.04, 0.03, 0), Vector3(1, 0.5, 1), false, 8)
	# Face: brow ridge, glowing eyes in dark hollows, craggy mouth.
	_box(_body, Vector3(0.62, 0.1, 0.16), bark_dark, Vector3(0, 1.08, 0.42), Vector3(10, 0, 0))
	for sx: float in [-1.0, 1.0]:
		_sph(_body, 0.1, Color("1a120a"), Vector3(sx * 0.16, 0.96, 0.43), Vector3(1.2, 0.9, 0.5), false, 10)
		_glow(_body, 0.055, glow, Vector3(sx * 0.16, 0.96, 0.48), Vector3(1.2, 0.85, 0.5), 2.6, 10, 5)
	_box(_body, Vector3(0.34, 0.12, 0.1), Color("1a120a"), Vector3(0, 0.66, 0.44))
	for k in 4:
		_prism(_body, Vector3(0.05, 0.07, 0.04), bark_light, Vector3(-0.12 + k * 0.08, 0.7, 0.49), Vector3(180, 0, 0))
	_glow(_body, 0.09, glow.darkened(0.2), Vector3(0, 0.66, 0.43), Vector3(1.6, 0.4, 0.3), 1.2, 8, 4)

	# Crown of branches and leaves.
	_crown = _pivot(Vector3(0, 1.45, 0), _body)
	for i in 6:
		var a := float(i) / 6.0 * TAU + 0.3
		var tilt := 30.0 + (i % 2) * 15.0
		var dir := Vector3(cos(a) * sin(deg_to_rad(tilt)), cos(deg_to_rad(tilt)), sin(a) * sin(deg_to_rad(tilt)))
		_cyl(_crown, 0.04, 0.09, 0.7, bark, dir * 0.35, Vector3(rad_to_deg(sin(a)) * tilt / 57.3, 0, -rad_to_deg(cos(a)) * tilt / 57.3), false, 6)
		var tip := dir * 0.75
		_sph(_crown, 0.3 + (i % 3) * 0.05, leaf_colors[i % leaf_colors.size()], tip + Vector3(0, 0.12, 0), Vector3(1.2, 0.85, 1.2), false, 10)
	_sph(_crown, 0.42, leaf_colors[0], Vector3(0, 0.65, 0), Vector3(1.4, 0.8, 1.3), false, 12)
	_sph(_crown, 0.32, leaf_colors[2], Vector3(0.2, 0.9, -0.1), Vector3(1.2, 0.8, 1.1), false, 10)

	# Branch arms with twig fingers.
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var shoulder := _pivot(Vector3(sx * 0.52, 1.25, 0.05), _body, Vector3(0, 0, sx * 18.0))
		var elbow := _pivot(Vector3(0, -0.62, 0), shoulder)
		_limb(shoulder, 0.14, 0.11, 0.62, bark)
		_sph(shoulder, 0.2, leaf_colors[(side + 1) % 2], Vector3(sx * 0.08, 0.12, 0), Vector3(1.2, 0.8, 1.1), false, 10)
		_limb(elbow, 0.11, 0.08, 0.6, bark_light)
		for k in 4:
			var a := deg_to_rad(-50.0 + k * 33.0)
			_cyl(elbow, 0.0, 0.045, 0.3, bark_dark, Vector3(sin(a) * 0.08, -0.72, cos(a) * 0.08),
				Vector3(rad_to_deg(cos(a)) * 0.4, 0, rad_to_deg(sin(a)) * 0.6), false, 5)
		_sph(elbow, 0.12, moss, Vector3(0, -0.25, 0.05), Vector3(1.3, 0.6, 1.2), false, 8)
		if side == 0:
			_arm_l = shoulder
			_elbow_l = elbow
		else:
			_arm_r = shoulder
			_elbow_r = elbow

	# Drifting green motes.
	var motes := CPUParticles3D.new()
	motes.amount = 18
	motes.lifetime = 3.0
	motes.position = Vector3(0, 2.0, 0)
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 1.2
	motes.gravity = Vector3(0, 0.25, 0)
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.2
	var mesh := SphereMesh.new()
	mesh.radius = 0.035
	mesh.height = 0.07
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = glow
	mat.emission_enabled = true
	mat.emission = glow
	mat.emission_energy_multiplier = 2.0
	mesh.material = mat
	motes.mesh = mesh
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)


# -----------------------------------------------------------------------------
# Animation
# -----------------------------------------------------------------------------

func animate(delta: float, speed_ratio: float) -> void:
	if _body == null:
		return
	_time += delta
	speed_ratio = clampf(speed_ratio, 0.0, 1.3)
	match model_type:
		Model.WOLF:
			_animate_wolf(delta, speed_ratio)
		Model.TREANT:
			_animate_treant(delta, speed_ratio)
		_:
			_animate_goblin(delta, speed_ratio)


func _animate_goblin(delta: float, speed_ratio: float) -> void:
	_phase += delta * (5.0 + 8.0 * speed_ratio)
	var s := sin(_phase)
	var swing := s * 0.7 * speed_ratio
	_legs[0].rotation.x = -0.25 - swing
	_legs[1].rotation.x = -0.25 + swing
	_knees[0].rotation.x = 0.45 + maxf(0.0, sin(_phase + 1.2)) * 0.8 * speed_ratio
	_knees[1].rotation.x = 0.45 + maxf(0.0, sin(_phase + 1.2 + PI)) * 0.8 * speed_ratio
	var idle := sin(_time * 2.6)
	_body.position.y = 0.4 + absf(s) * 0.05 * speed_ratio + idle * 0.01
	_body.rotation.x = 0.28 + 0.1 * speed_ratio - attack_pose * 0.25
	_head.rotation.x = -0.25 + idle * 0.04
	_head.rotation.z = sin(_time * 1.3) * 0.08
	_arm_l.rotation.x = swing * 0.8 - 0.2
	_arm_l.rotation.z = -0.2
	_elbow_l.rotation.x = -0.4
	_arm_r.rotation.x = -swing * 0.8 - 0.4 - attack_pose * 2.4
	_arm_r.rotation.z = 0.25
	_elbow_r.rotation.x = -0.6 + attack_pose * 0.5


func _animate_wolf(delta: float, speed_ratio: float) -> void:
	_phase += delta * (4.0 + 9.0 * speed_ratio)
	var s := sin(_phase)
	var amp := 0.6 * speed_ratio
	# Diagonal pairs move together (front-left with back-right).
	_legs[0].rotation.x = s * amp
	_legs[3].rotation.x = s * amp
	_legs[1].rotation.x = -s * amp
	_legs[2].rotation.x = -s * amp
	for i in 4:
		var k := maxf(0.0, -sin(_phase + (0.0 if i == 0 or i == 3 else PI))) * 0.7 * speed_ratio
		_knees[i].rotation.x = (-k if i < 2 else k)
	var breathe := sin(_time * 2.4)
	_body.position.y = 0.72 + absf(s) * 0.04 * speed_ratio + breathe * 0.008
	_body.rotation.x = attack_pose * 0.15
	_head.rotation.x = 0.1 + breathe * 0.03 + attack_pose * 0.35 - 0.1 * speed_ratio
	_head.rotation.y = sin(_time * 0.7) * 0.15 * (1.0 - speed_ratio)
	_jaw.rotation.x = 0.08 + attack_pose * 0.7 + maxf(0.0, sin(_time * 3.1)) * 0.05
	_tail.rotation.x = -0.6 + sin(_time * 5.0) * 0.08 + speed_ratio * 0.4
	_tail.rotation.y = sin(_time * 3.0) * 0.3


func _animate_treant(delta: float, speed_ratio: float) -> void:
	_phase += delta * (2.0 + 3.5 * speed_ratio)
	var s := sin(_phase)
	_legs[0].rotation.x = -s * 0.35 * speed_ratio
	_legs[1].rotation.x = s * 0.35 * speed_ratio
	_knees[0].rotation.x = maxf(0.0, sin(_phase + 1.2)) * 0.5 * speed_ratio
	_knees[1].rotation.x = maxf(0.0, -sin(_phase + 1.2)) * 0.5 * speed_ratio
	var sway := sin(_time * 1.1)
	_body.position.y = 1.05 + sway * 0.02
	_body.rotation.z = sway * 0.03
	_body.rotation.x = -attack_pose * 0.15
	_crown.rotation.z = sin(_time * 1.6) * 0.05
	_crown.rotation.x = sin(_time * 1.3) * 0.04
	_arm_l.rotation.x = sin(_time * 1.2) * 0.08 - attack_pose * 2.2
	_arm_r.rotation.x = -sin(_time * 1.2) * 0.08 - attack_pose * 2.2
	_elbow_l.rotation.x = -0.35 - attack_pose * 0.4
	_elbow_r.rotation.x = -0.35 - attack_pose * 0.4
