extends "res://scripts/monsters/monster_model.gd"
## The monster kinds of phase 6, on top of goblin, wolf and treant:
##   HUMANOID         - the human model of the heroes (knights, priests, bandits)
##   SPIRIT           - a floating, glowing ghost (forest spirits, grave spirits)
##   GOLEM            - blocky stone or ice (golems, guardians, constructs)
##   TROLL            - a big hunched brute (frost trolls; orcs when "orc")
##   SPIDER           - eight legs and a red-marked abdomen
##   DRAKE            - a young dragon with wings and a long tail
##   MINE_LORD        - boss of the mine: an armoured giant with a hammer
##   FALLEN_GUARDIAN  - boss of the temple: a winged knight of shadow
## Colours and parts come from the monster's `look` (monster_catalog.gd).
## Use build_monster(monster) - it also handles the old kinds and the look.

const ElderModel := preload("res://scripts/npc/elder_model.gd")

var _human: Node3D = null
var _wing_l: Node3D = null
var _wing_r: Node3D = null
var _float: Node3D = null
var _height := 1.25


## Builds the model of a monster_data.gd resource (kind, look and size).
func build_monster(monster: Resource) -> void:
	_look = monster.get("look") if monster.get("look") is Dictionary else {}
	build(int(monster.model))
	var s := float(monster.get("model_scale")) if monster.get("model_scale") != null else 1.0
	if not is_equal_approx(s, 1.0):
		for child in get_children():
			if child is Node3D:
				(child as Node3D).scale *= s
				(child as Node3D).position *= s
	_height *= s


func build(model: int) -> void:
	if model <= Model.TREANT:
		_human = null
		super.build(model)
		_height = super.get_height()
		return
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
	_human = null
	_wing_l = null
	_wing_r = null
	_float = null
	match model:
		Model.HUMANOID:
			_build_humanoid()
		Model.SPIRIT:
			_build_spirit()
		Model.GOLEM:
			_build_golem()
		Model.TROLL:
			_build_troll()
		Model.SPIDER:
			_build_spider()
		Model.DRAKE:
			_build_drake()
		Model.MINE_LORD:
			_build_mine_lord()
		Model.FALLEN_GUARDIAN:
			_build_fallen_guardian()
	merge_all()
	animate(0.0, 0.0)


func get_height() -> float:
	return _height


# -----------------------------------------------------------------------------
# Humanoid: the hero model with a monster's colours
# -----------------------------------------------------------------------------

func _build_humanoid() -> void:
	_human = Node3D.new()
	_human.set_script(ElderModel)
	add_child(_human)
	_human.call("apply_look", _look, true)
	_human.scale = Vector3.ONE
	_height = 1.9
	if _look.has("ghost"):
		var ghost := Color(str(_look["ghost"]))
		_smoke(ghost, 1.0, 14, 0.45)
		_body = _pivot(Vector3.ZERO, self)
		# Glowing eyes in front of the face.
		for sx: float in [-1.0, 1.0]:
			_glow(_body, 0.03, ghost, Vector3(sx * 0.06, 1.66, 0.17), Vector3(1.3, 0.8, 0.5), 3.0, 6, 3)


# -----------------------------------------------------------------------------
# Spirit
# -----------------------------------------------------------------------------

func _build_spirit() -> void:
	var body := _c("body", "6fd08a")
	var core := _c("core", "d8ffb0")
	var wisp := _c("wisps", "a8ff7a")
	_float = _pivot(Vector3(0, 0.35, 0), self)
	_body = _pivot(Vector3(0, 0.0, 0), _float)
	# Robe-like body narrowing into a wisp tail.
	_cyl(_body, 0.34, 0.05, 0.95, body, Vector3(0, 0.45, 0), Vector3.ZERO, false, 12)
	_cyl(_body, 0.22, 0.34, 0.42, body.lightened(0.1), Vector3(0, 1.1, 0), Vector3.ZERO, false, 12)
	# Ragged mantle over the shoulders.
	for i in 9:
		var a := float(i) / 9.0 * TAU
		_prism(_body, Vector3(0.16, 0.34, 0.04), body.darkened(0.18), Vector3(cos(a) * 0.33, 0.98, sin(a) * 0.33),
			Vector3(180, -rad_to_deg(a) + 90.0, 0))
	for i in 6:
		var a := float(i) / 6.0 * TAU
		_cyl(_body, 0.0, 0.06, 0.4, body.darkened(0.1), Vector3(cos(a) * 0.12, 0.1, sin(a) * 0.12),
			Vector3(rad_to_deg(sin(a)) * 0.3, 0, -rad_to_deg(cos(a)) * 0.3), false, 5)
	_glow(_body, 0.12, core, Vector3(0, 0.95, 0.12), Vector3(1, 1.2, 0.6), 2.4, 10, 5)
	_head = _pivot(Vector3(0, 1.35, 0.02), _body)
	_sph(_head, 0.2, body.lightened(0.15), Vector3(0, 0.05, 0), Vector3(1, 1.1, 1), false, 12)
	if _look.get("hood", false):
		_sph(_head, 0.24, body.darkened(0.2), Vector3(0, 0.08, -0.04), Vector3(1.05, 1.15, 1.05), false, 12)
		_cyl(_head, 0.0, 0.1, 0.25, body.darkened(0.2), Vector3(0, 0.3, -0.1), Vector3(-30, 0, 0), false, 6)
	if _look.get("leaves", false):
		for k in 7:
			var a := float(k) / 7.0 * TAU
			_sph(_head, 0.08, [Color("4a9a3a"), Color("7aba4a"), Color("c8a040")][k % 3],
				Vector3(cos(a) * 0.18, 0.2 + sin(k * 1.7) * 0.04, sin(a) * 0.18), Vector3(1.3, 0.5, 1.0), false, 6)
	for sx: float in [-1.0, 1.0]:
		_sph(_head, 0.055, Color("10141a"), Vector3(sx * 0.075, 0.06, 0.16), Vector3(1, 1.3, 0.6), false, 8)
		_glow(_head, 0.035, core, Vector3(sx * 0.075, 0.06, 0.19), Vector3(1, 1.2, 0.5), 3.0, 6, 3)
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var shoulder := _pivot(Vector3(sx * 0.3, 1.22, 0.02), _body, Vector3(0, 0, sx * 25.0))
		var elbow := _pivot(Vector3(0, -0.3, 0), shoulder)
		_limb(shoulder, 0.085, 0.07, 0.3, body)
		_limb(elbow, 0.07, 0.03, 0.32, body.lightened(0.1))
		_glow(elbow, 0.04, wisp, Vector3(0, -0.34, 0), Vector3.ONE, 2.0, 6, 3)
		if side == 0:
			_arm_l = shoulder
			_elbow_l = elbow
		else:
			_arm_r = shoulder
			_elbow_r = elbow
	_smoke(wisp, 0.9, 18, 0.55)
	_height = 1.85


# -----------------------------------------------------------------------------
# Golem (stone, ice, constructs)
# -----------------------------------------------------------------------------

func _build_golem() -> void:
	var body := _c("body", "8a8a7a")
	var dark := _c("dark", body.darkened(0.3).to_html(false))
	var core := _c("core", "9affd0")
	var floating: bool = _look.get("floating", false)
	var gap := 0.12 if floating else 0.0
	var hip_y := 0.85
	if not floating:
		for sx: float in [-1.0, 1.0]:
			var hip := _pivot(Vector3(sx * 0.3, hip_y, 0), self)
			var knee := _pivot(Vector3(0, -0.42, 0.02), hip)
			_box(hip, Vector3(0.3, 0.45, 0.32), dark, Vector3(0, -0.2, 0), Vector3(0, 0, 0))
			_box(knee, Vector3(0.34, 0.42, 0.38), body, Vector3(0, -0.2, 0.02))
			_box(knee, Vector3(0.38, 0.12, 0.48), dark, Vector3(0, -0.4, 0.06))
			_legs.append(hip)
			_knees.append(knee)
	else:
		_float = _pivot(Vector3(0, 0.0, 0), self)
	var parent: Node3D = _float if floating else self
	_body = _pivot(Vector3(0, hip_y + gap, 0), parent)
	_box(_body, Vector3(0.8, 0.3, 0.55), dark, Vector3(0, 0.12, 0))
	_box(_body, Vector3(1.0, 0.62, 0.66), body, Vector3(0, 0.6 + gap, 0), Vector3(4, 0, 0))
	_box(_body, Vector3(0.7, 0.3, 0.6), body.lightened(0.06), Vector3(0, 1.0 + gap * 1.5, -0.04))
	# Core in the chest and runes.
	_glow(_body, 0.11, core, Vector3(0, 0.62 + gap, 0.33), Vector3(1, 1, 0.5), 1.1, 10, 5)
	var runes := _c("runes", core.to_html(false))
	if _look.has("runes") or _look.has("gold"):
		for k in 4:
			_glow(_body, 0.03, runes, Vector3(-0.36 + k * 0.24, 0.85 + gap, 0.34), Vector3(1, 2.2, 0.3), 0.9, 6, 3)
	if _look.get("gold", false):
		_box(_body, Vector3(1.04, 0.06, 0.7), Color("c9a24a"), Vector3(0, 0.32 + gap, 0), Vector3.ZERO, true)
		_box(_body, Vector3(0.74, 0.05, 0.64), Color("c9a24a"), Vector3(0, 1.16 + gap * 1.5, -0.04), Vector3.ZERO, true)
	if _look.has("moss"):
		var moss := _c("moss", "5d8a34")
		for p: Vector3 in [Vector3(0.35, 1.2, 0.1), Vector3(-0.4, 0.9, 0.2), Vector3(0.1, 1.17, -0.25)]:
			_sph(_body, 0.14, moss, p, Vector3(1.4, 0.45, 1.1), false, 8)
	if _look.has("crystals") or _look.get("ice", false):
		var cr := _c("crystals", "c8f0ff")
		for p: Vector3 in [Vector3(0.42, 1.25, -0.1), Vector3(0.3, 1.3, -0.2), Vector3(-0.38, 1.22, -0.15), Vector3(0, 1.32, -0.3)]:
			_cyl(_body, 0.0, 0.08, 0.38, cr, p + Vector3(0, gap, 0), Vector3(randf_range(-25, 25), 0, randf_range(-25, 25)), false, 5)
	_head = _pivot(Vector3(0, 1.22 + gap * 2.0, 0.08), _body)
	_box(_head, Vector3(0.36, 0.3, 0.34), body, Vector3(0, 0.1, 0))
	_box(_head, Vector3(0.4, 0.08, 0.1), dark, Vector3(0, 0.2, 0.15))
	for sx: float in [-1.0, 1.0]:
		_glow(_head, 0.04, core, Vector3(sx * 0.09, 0.11, 0.18), Vector3(1.4, 0.7, 0.5), 1.4, 6, 3)
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var shoulder := _pivot(Vector3(sx * (0.62 + gap), 1.0 + gap, 0), _body, Vector3(0, 0, sx * 8.0))
		var elbow := _pivot(Vector3(0, -0.5 - gap, 0), shoulder)
		_box(shoulder, Vector3(0.42, 0.36, 0.42), dark, Vector3(0, 0.02, 0))
		_box(shoulder, Vector3(0.3, 0.45, 0.32), body, Vector3(0, -0.28, 0))
		_box(elbow, Vector3(0.32, 0.42, 0.34), body.lightened(0.04), Vector3(0, -0.15, 0.02))
		_box(elbow, Vector3(0.42, 0.34, 0.42), dark, Vector3(0, -0.48 - gap, 0.04))
		if side == 0:
			_arm_l = shoulder
			_elbow_l = elbow
		else:
			_arm_r = shoulder
			_elbow_r = elbow
	if floating or _look.get("ice", false):
		_smoke(core, 0.8, 10, 0.6)
	_height = 2.25 + gap * 2.0


# -----------------------------------------------------------------------------
# Troll and orc
# -----------------------------------------------------------------------------

func _build_troll() -> void:
	var skin := _c("skin", "a8bccc")
	var skin_dark := _c("skin_dark", skin.darkened(0.25).to_html(false))
	var cloth := _c("cloth", "6a5a4a")
	var orc: bool = _look.get("orc", false)
	var hip_y := 1.0
	for sx: float in [-1.0, 1.0]:
		var hip := _pivot(Vector3(sx * 0.28, hip_y, 0), self)
		var knee := _pivot(Vector3(0, -0.48, 0.04), hip)
		_limb(hip, 0.17, 0.14, 0.48, skin_dark)
		_limb(knee, 0.14, 0.12, 0.46, skin)
		_box(knee, Vector3(0.26, 0.1, 0.36), skin_dark, Vector3(0, -0.47, 0.08))
		_legs.append(hip)
		_knees.append(knee)
	_body = _pivot(Vector3(0, hip_y, 0), self)
	_cyl(_body, 0.36, 0.42, 0.3, cloth, Vector3(0, 0.02, 0), Vector3.ZERO, false, 10)
	_sph(_body, 0.48, skin, Vector3(0, 0.55, 0.05), Vector3(1.0, 0.95, 0.85), false, 14)
	_sph(_body, 0.4, skin.lightened(0.08), Vector3(0, 0.42, 0.18), Vector3(1.0, 0.9, 0.8), false, 12)
	_sph(_body, 0.42, skin_dark, Vector3(0, 0.88, -0.12), Vector3(1.25, 0.7, 0.9), false, 12)
	if orc:
		_box(_body, Vector3(0.12, 0.7, 0.04), Color("4a3020"), Vector3(0.1, 0.6, 0.4), Vector3(0, 0, -35))
		for sx: float in [-1.0, 1.0]:
			_sph(_body, 0.15, Color("6a6a6a"), Vector3(sx * 0.42, 0.95, 0.0), Vector3(1.2, 0.8, 1.1), true, 8)
	_head = _pivot(Vector3(0, 0.98, 0.32), _body)
	_sph(_head, 0.22, skin, Vector3(0, 0.05, 0.02), Vector3(1.1, 0.95, 1.0), false, 12)
	_sph(_head, 0.1, skin.lightened(0.05), Vector3(0, 0.0, 0.2), Vector3(1.0, 0.9, 1.1), false, 8)
	_box(_head, Vector3(0.32, 0.06, 0.08), skin_dark, Vector3(0, 0.13, 0.15), Vector3(-10, 0, 0))
	for sx: float in [-1.0, 1.0]:
		_glow(_head, 0.03, _c("eye", "ffd23c" if not orc else "ff4a2a"), Vector3(sx * 0.08, 0.08, 0.2), Vector3.ONE, 2.2, 6, 3)
		if orc or _look.get("tusks", false):
			_cyl(_head, 0.0, 0.03, 0.14, Color("f2ead2"), Vector3(sx * 0.08, -0.07, 0.2), Vector3(-15, 0, sx * -10.0), false, 6)
		_cyl(_head, 0.0, 0.05, 0.14, skin, Vector3(sx * 0.22, 0.08, 0.0), Vector3(0, 0, -sx * 70.0), false, 6)
	_jaw = _pivot(Vector3(0, -0.08, 0.05), _head)
	_box(_jaw, Vector3(0.26, 0.08, 0.2), skin_dark, Vector3(0, -0.02, 0.08))
	if _look.has("beard"):
		var beard := _c("beard", "e8f0f8")
		for k in 5:
			_cyl(_jaw, 0.05, 0.0, 0.3, beard, Vector3((k - 2) * 0.05, -0.18, 0.1), Vector3(10, 0, (k - 2) * 6.0), false, 5)
	if _look.get("frost", false):
		for p: Vector3 in [Vector3(0.3, 1.0, -0.2), Vector3(-0.25, 1.05, -0.25), Vector3(0, 1.1, -0.3)]:
			_cyl(_body, 0.0, 0.07, 0.3, Color("cfeeff"), p, Vector3(-20, 0, p.x * 50.0), false, 5)
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var shoulder := _pivot(Vector3(sx * 0.5, 0.85, 0.05), _body, Vector3(0, 0, sx * 12.0))
		var elbow := _pivot(Vector3(0, -0.5, 0), shoulder)
		_limb(shoulder, 0.16, 0.13, 0.5, skin)
		_limb(elbow, 0.13, 0.11, 0.5, skin.lightened(0.05))
		_sph(elbow, 0.15, skin_dark, Vector3(0, -0.55, 0.02), Vector3(1.1, 1.0, 1.2), false, 8)
		if side == 1:
			_arm_r = shoulder
			_elbow_r = elbow
			var w := _pivot(Vector3(0, -0.58, 0.05), elbow, Vector3(35, 0, -15))
			match str(_look.get("weapon", "club")):
				"axe":
					_cyl(w, 0.035, 0.035, 1.1, Color("5a3a24"), Vector3(0, -0.4, 0), Vector3.ZERO, false, 6)
					_box(w, Vector3(0.42, 0.36, 0.04), Color("8a9098"), Vector3(0.18, -0.85, 0), Vector3.ZERO, true)
				_:
					_cyl(w, 0.05, 0.14, 1.3, Color("6b4a2e"), Vector3(0, -0.55, 0), Vector3.ZERO, false, 7)
					for k in 3:
						_cyl(w, 0.0, 0.04, 0.12, Color("3a2a1a"), Vector3(0.12, -0.8 - k * 0.15, 0), Vector3(0, 0, -90), false, 4)
		else:
			_arm_l = shoulder
			_elbow_l = elbow
	_height = 2.55


# -----------------------------------------------------------------------------
# Spider
# -----------------------------------------------------------------------------

func _build_spider() -> void:
	var body := _c("body", "4a3a3a")
	var dark := _c("dark", "2a201e")
	var marks := _c("marks", "c04a3a")
	var eye := _c("eye", "ff4a3a")
	_body = _pivot(Vector3(0, 0.55, 0), self)
	_sph(_body, 0.28, body, Vector3(0, 0.0, 0.18), Vector3(1.0, 0.8, 1.1), false, 12)
	_sph(_body, 0.42, dark, Vector3(0, 0.12, -0.42), Vector3(1.0, 0.85, 1.25), false, 14)
	_box(_body, Vector3(0.1, 0.04, 0.3), marks, Vector3(0, 0.46, -0.4), Vector3(-10, 0, 0))
	_box(_body, Vector3(0.3, 0.04, 0.1), marks, Vector3(0, 0.45, -0.42), Vector3(-10, 0, 0))
	_head = _pivot(Vector3(0, 0.02, 0.42), _body)
	_sph(_head, 0.16, body, Vector3(0, 0, 0.02), Vector3(1.1, 0.85, 1.0), false, 10)
	for k in 4:
		var sx := -1.0 if k % 2 == 0 else 1.0
		var row := float(k / 2)
		_glow(_head, 0.035 - row * 0.008, eye, Vector3(sx * (0.05 + row * 0.04), 0.07 + row * 0.03, 0.14 - row * 0.03), Vector3.ONE, 3.0, 6, 3)
	_jaw = _pivot(Vector3(0, -0.06, 0.14), _head)
	for sx: float in [-1.0, 1.0]:
		_cyl(_jaw, 0.03, 0.0, 0.16, Color("1a1410"), Vector3(sx * 0.05, -0.06, 0.04), Vector3(30, 0, sx * 15.0), false, 5)
	for i in 8:
		var side := -1.0 if i < 4 else 1.0
		var k := i % 4
		var z := 0.32 - k * 0.14
		var hip := _pivot(Vector3(side * 0.2, 0.0, z), _body, Vector3(0, side * (-50.0 + k * 33.0), side * 108.0))
		var knee := _pivot(Vector3(0, -0.42, 0), hip, Vector3(0, 0, side * -88.0))
		_limb(hip, 0.05, 0.04, 0.42, body)
		_limb(knee, 0.04, 0.015, 0.58, dark)
		_legs.append(hip)
		_knees.append(knee)
	_height = 0.95


# -----------------------------------------------------------------------------
# Drake
# -----------------------------------------------------------------------------

func _build_drake() -> void:
	var body := _c("body", "8fc8f0")
	var dark := _c("dark", "4a7ab0")
	var belly := _c("belly", "e0f4ff")
	var wing := _c("wing", "6aa0d8")
	var eye := _c("eye", "ffffff")
	_body = _pivot(Vector3(0, 0.8, 0), self)
	_sph(_body, 0.36, body, Vector3(0, 0, -0.05), Vector3(0.9, 0.85, 1.6), false, 14)
	_sph(_body, 0.28, belly, Vector3(0, -0.12, 0.05), Vector3(0.9, 0.7, 1.4), false, 12)
	for k in 6:
		_prism(_body, Vector3(0.04, 0.14, 0.12), dark, Vector3(0, 0.32, 0.35 - k * 0.15), Vector3(0, 90, 0))
	# Neck and head.
	var neck := _pivot(Vector3(0, 0.15, 0.45), _body, Vector3(-35, 0, 0))
	_cyl(neck, 0.14, 0.2, 0.5, body, Vector3(0, 0.22, 0), Vector3.ZERO, false, 10)
	_head = _pivot(Vector3(0, 0.5, 0), neck, Vector3(40, 0, 0))
	_sph(_head, 0.18, body, Vector3(0, 0.04, 0), Vector3(1, 0.9, 1.1), false, 12)
	_box(_head, Vector3(0.18, 0.12, 0.3), body, Vector3(0, -0.01, 0.22), Vector3(6, 0, 0))
	for sx: float in [-1.0, 1.0]:
		_cyl(_head, 0.0, 0.05, 0.3, belly, Vector3(sx * 0.1, 0.2, -0.12), Vector3(-55, 0, sx * -15.0), false, 6)
		_glow(_head, 0.03, eye, Vector3(sx * 0.09, 0.08, 0.14), Vector3(1.3, 0.8, 0.5), 3.0, 6, 3)
		_prism(_head, Vector3(0.02, 0.05, 0.02), Color("ffffff"), Vector3(sx * 0.06, -0.08, 0.33), Vector3(180, 0, 0))
	_jaw = _pivot(Vector3(0, -0.06, 0.1), _head)
	_box(_jaw, Vector3(0.16, 0.05, 0.26), belly, Vector3(0, -0.02, 0.12), Vector3(4, 0, 0))
	# Legs.
	var leg_pos := [Vector3(-0.22, -0.12, 0.32), Vector3(0.22, -0.12, 0.32), Vector3(-0.24, -0.1, -0.38), Vector3(0.24, -0.1, -0.38)]
	for i in 4:
		var hip := _pivot(leg_pos[i], _body)
		var knee := _pivot(Vector3(0, -0.32, 0.02), hip)
		_limb(hip, 0.1, 0.07, 0.32, body)
		_limb(knee, 0.07, 0.05, 0.32, dark)
		for c in 3:
			_cyl(knee, 0.0, 0.02, 0.08, Color("f2f4f8"), Vector3((c - 1) * 0.04, -0.34, 0.07), Vector3(80, 0, 0), false, 4)
		_legs.append(hip)
		_knees.append(knee)
	# Wings.
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var w := _pivot(Vector3(sx * 0.25, 0.25, 0.15), _body)
		_cyl(w, 0.03, 0.025, 0.8, dark, Vector3(sx * 0.4, 0.15, 0), Vector3(0, 0, sx * -70.0), false, 5)
		for k in 3:
			_box(w, Vector3(0.7 - k * 0.15, 0.02, 0.32), wing, Vector3(sx * (0.38 - k * 0.04), 0.08 - k * 0.04, -0.15 - k * 0.22),
				Vector3(0, sx * (8.0 + k * 10.0), sx * -12.0))
		if side == 0:
			_wing_l = w
		else:
			_wing_r = w
	_tail = _pivot(Vector3(0, 0.05, -0.6), _body, Vector3(-15, 0, 0))
	_cyl(_tail, 0.16, 0.08, 0.6, body, Vector3(0, 0, -0.28), Vector3(90, 0, 0), false, 8)
	_cyl(_tail, 0.08, 0.02, 0.55, dark, Vector3(0, -0.04, -0.82), Vector3(95, 0, 0), false, 6)
	_prism(_tail, Vector3(0.22, 0.2, 0.03), dark, Vector3(0, -0.06, -1.1), Vector3(90, 0, 0))
	_height = 1.75


# -----------------------------------------------------------------------------
# Bosses
# -----------------------------------------------------------------------------

func _build_mine_lord() -> void:
	var skin := _c("skin", "8a7a6a")
	var armor := _c("armor", "5a5048")
	var metal := _c("metal", "9aa0a8")
	var eye := _c("eye", "ff7a2a")
	var hip_y := 1.25
	for sx: float in [-1.0, 1.0]:
		var hip := _pivot(Vector3(sx * 0.38, hip_y, 0), self)
		var knee := _pivot(Vector3(0, -0.6, 0.04), hip)
		_limb(hip, 0.22, 0.19, 0.6, armor)
		_limb(knee, 0.2, 0.17, 0.58, metal, true)
		_box(knee, Vector3(0.36, 0.14, 0.5), armor.darkened(0.2), Vector3(0, -0.6, 0.1), Vector3.ZERO, true)
		_legs.append(hip)
		_knees.append(knee)
	_body = _pivot(Vector3(0, hip_y, 0), self)
	_cyl(_body, 0.5, 0.56, 0.35, armor, Vector3(0, 0.05, 0), Vector3.ZERO, false, 12)
	_sph(_body, 0.62, skin, Vector3(0, 0.75, 0.04), Vector3(1.05, 0.95, 0.85), false, 14)
	# Iron chest plate, chains and a lantern.
	_sph(_body, 0.5, metal, Vector3(0, 0.8, 0.2), Vector3(1.15, 0.9, 0.72), true, 12)
	_box(_body, Vector3(0.12, 0.5, 0.1), Color("c9a24a"), Vector3(0, 0.82, 0.55), Vector3(6, 0, 0), true)
	_cyl(_body, 0.58, 0.6, 0.12, Color("3a2a1a"), Vector3(0, 0.38, 0.02), Vector3.ZERO, true, 12)
	_box(_body, Vector3(0.22, 0.18, 0.08), Color("c9a24a"), Vector3(0, 0.38, 0.58), Vector3.ZERO, true)
	for k in 5:
		_sph(_body, 0.05, Color("6a6a6a"), Vector3(-0.5 + k * 0.25, 1.05 - absf(k - 2) * 0.08, 0.5), Vector3(1.4, 1, 0.7), true, 6)
	for sx: float in [-1.0, 1.0]:
		_sph(_body, 0.3, metal.darkened(0.1), Vector3(sx * 0.65, 1.15, 0.0), Vector3(1.2, 0.75, 1.1), true, 10)
		for k in 3:
			_cyl(_body, 0.0, 0.05, 0.22, metal.lightened(0.2), Vector3(sx * (0.55 + k * 0.1), 1.38, -0.05), Vector3(0, 0, -sx * 20.0), true, 5)
	_head = _pivot(Vector3(0, 1.3, 0.3), _body)
	_sph(_head, 0.28, skin, Vector3(0, 0.05, 0.02), Vector3(1.1, 0.95, 1.0), false, 12)
	_sph(_head, 0.31, metal, Vector3(0, 0.18, -0.02), Vector3(1.05, 0.65, 1.05), true, 12)
	_cyl(_head, 0.07, 0.09, 0.08, Color("3a2a1a"), Vector3(0, 0.33, 0.18), Vector3(70, 0, 0), true, 8)
	_glow(_head, 0.06, _c("lamp", "ffcc66"), Vector3(0, 0.35, 0.24), Vector3.ONE, 3.5, 8, 4)
	for sx: float in [-1.0, 1.0]:
		_glow(_head, 0.04, eye, Vector3(sx * 0.1, 0.04, 0.25), Vector3(1.3, 0.8, 0.5), 3.0, 6, 3)
		_cyl(_head, 0.0, 0.045, 0.2, Color("f2ead2"), Vector3(sx * 0.1, -0.12, 0.24), Vector3(-15, 0, sx * -12.0), false, 6)
	_jaw = _pivot(Vector3(0, -0.1, 0.06), _head)
	_box(_jaw, Vector3(0.34, 0.1, 0.24), skin.darkened(0.2), Vector3(0, -0.03, 0.1))
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var shoulder := _pivot(Vector3(sx * 0.68, 1.05, 0.05), _body, Vector3(0, 0, sx * 14.0))
		var elbow := _pivot(Vector3(0, -0.6, 0), shoulder)
		_limb(shoulder, 0.2, 0.17, 0.6, skin)
		_limb(elbow, 0.17, 0.15, 0.56, metal, true)
		_sph(elbow, 0.2, armor, Vector3(0, -0.62, 0.02), Vector3(1.1, 1.0, 1.2), true, 8)
		if side == 1:
			_arm_r = shoulder
			_elbow_r = elbow
			# A great maul held out in front of the fist, head forward.
			var hammer := _pivot(Vector3(0, -0.66, 0.08), elbow, Vector3(-62, 0, -6))
			_cyl(hammer, 0.055, 0.055, 1.6, Color("4a3020"), Vector3(0, -0.5, 0), Vector3.ZERO, false, 7)
			_sph(hammer, 0.08, metal.darkened(0.3), Vector3(0, 0.3, 0), Vector3.ONE, true, 6)
			_box(hammer, Vector3(0.78, 0.42, 0.42), metal.darkened(0.25), Vector3(0, -1.25, 0), Vector3.ZERO, true)
			for hx: float in [-0.24, 0.24]:
				_box(hammer, Vector3(0.08, 0.46, 0.46), Color("c9a24a"), Vector3(hx, -1.25, 0), Vector3.ZERO, true)
			_glow(hammer, 0.1, eye, Vector3(0, -1.25, 0.22), Vector3(1.4, 1.0, 0.3), 1.6, 8, 4)
		else:
			_arm_l = shoulder
			_elbow_l = elbow
	_smoke(Color("6a5a4a"), 0.3, 12, 0.9)
	_height = 3.25


func _build_fallen_guardian() -> void:
	var armor := _c("armor", "3a3448")
	var trim := _c("trim", "c9a24a")
	var glow := _c("glow", "a070ff")
	var eye := _c("eye", "e0c8ff")
	_float = _pivot(Vector3(0, 0.25, 0), self)
	var hip_y := 1.25
	for sx: float in [-1.0, 1.0]:
		var hip := _pivot(Vector3(sx * 0.24, hip_y, 0), _float)
		var knee := _pivot(Vector3(0, -0.6, 0.02), hip)
		_limb(hip, 0.15, 0.13, 0.6, armor, true)
		_limb(knee, 0.13, 0.1, 0.56, armor.darkened(0.15), true)
		_box(knee, Vector3(0.18, 0.06, 0.12), trim, Vector3(0, -0.02, 0.12), Vector3.ZERO, true)
		_legs.append(hip)
		_knees.append(knee)
	_body = _pivot(Vector3(0, hip_y, 0), _float)
	# Tattered tabard and plate.
	_cloth(_body, 0.5, 0.62, 1.0, Color("2a1a3a"), Vector3(0, 0.1, 0.22), 0.06)
	_cyl(_body, 0.34, 0.3, 0.75, armor, Vector3(0, 0.5, 0), Vector3.ZERO, true, 10)
	_box(_body, Vector3(0.62, 0.5, 0.2), armor.lightened(0.08), Vector3(0, 0.62, 0.22), Vector3(4, 0, 0), true)
	_box(_body, Vector3(0.08, 0.5, 0.22), trim, Vector3(0, 0.62, 0.24), Vector3(4, 0, 0), true)
	_glow(_body, 0.1, glow, Vector3(0, 0.66, 0.34), Vector3(1, 1, 0.4), 3.0, 8, 4)
	for sx: float in [-1.0, 1.0]:
		_sph(_body, 0.24, armor.lightened(0.05), Vector3(sx * 0.45, 0.95, 0), Vector3(1.2, 0.8, 1.1), true, 10)
		_box(_body, Vector3(0.3, 0.04, 0.3), trim, Vector3(sx * 0.45, 1.06, 0), Vector3(0, 0, sx * -15.0), true)
	_head = _pivot(Vector3(0, 1.08, 0.04), _body)
	_cyl(_head, 0.17, 0.19, 0.38, armor, Vector3(0, 0.12, 0), Vector3.ZERO, true, 10)
	_box(_head, Vector3(0.3, 0.05, 0.05), Color("0a0810"), Vector3(0, 0.14, 0.18))
	_glow(_head, 0.06, eye, Vector3(0, 0.14, 0.19), Vector3(2.4, 0.5, 0.4), 3.5, 8, 4)
	_cyl(_head, 0.0, 0.05, 0.32, trim, Vector3(0, 0.45, -0.02), Vector3.ZERO, true, 6)
	for sx: float in [-1.0, 1.0]:
		_cyl(_head, 0.0, 0.05, 0.35, trim, Vector3(sx * 0.22, 0.32, -0.04), Vector3(0, 0, -sx * 35.0), true, 6)
	# Shadow wings.
	var wing := _c("wings", "2a2234")
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var w := _pivot(Vector3(sx * 0.2, 0.9, -0.22), _body)
		_cyl(w, 0.04, 0.03, 1.2, armor.darkened(0.2), Vector3(sx * 0.55, 0.35, 0), Vector3(0, 0, sx * -55.0), true, 5)
		for k in 5:
			_box(w, Vector3(0.18, 1.1 - k * 0.12, 0.03), wing.lerp(glow, 0.1 * k), Vector3(sx * (0.35 + k * 0.17), 0.2 - k * 0.08, -0.05 - k * 0.03),
				Vector3(0, sx * 10.0, sx * (10.0 + k * 9.0)))
		if side == 0:
			_wing_l = w
		else:
			_wing_r = w
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var shoulder := _pivot(Vector3(sx * 0.48, 0.9, 0.02), _body, Vector3(0, 0, sx * 10.0))
		var elbow := _pivot(Vector3(0, -0.45, 0), shoulder)
		_limb(shoulder, 0.12, 0.1, 0.45, armor, true)
		_limb(elbow, 0.1, 0.09, 0.42, armor.lightened(0.05), true)
		if side == 1:
			_arm_r = shoulder
			_elbow_r = elbow
			var sword := _pivot(Vector3(0, -0.48, 0.04), elbow, Vector3(40, 0, -10))
			_cyl(sword, 0.03, 0.03, 0.3, Color("2a2030"), Vector3(0, -0.02, 0), Vector3.ZERO, false, 6)
			_box(sword, Vector3(0.4, 0.06, 0.08), trim, Vector3(0, -0.18, 0), Vector3.ZERO, true)
			_box(sword, Vector3(0.14, 1.5, 0.04), Color("4a3a5a"), Vector3(0, -0.95, 0), Vector3.ZERO, true)
			_glow(sword, 0.05, glow, Vector3(0, -0.95, 0.025), Vector3(1.2, 14.0, 0.3), 2.2, 6, 3)
		else:
			_arm_l = shoulder
			_elbow_l = elbow
	_smoke(glow, 1.2, 22, 0.9)
	_height = 3.4


# -----------------------------------------------------------------------------
# Animation
# -----------------------------------------------------------------------------

func animate(delta: float, speed_ratio: float) -> void:
	if model_type <= Model.TREANT:
		super.animate(delta, speed_ratio)
		return
	_time += delta
	speed_ratio = clampf(speed_ratio, 0.0, 1.3)
	match model_type:
		Model.HUMANOID:
			if _human:
				_human.set("attack_pose", attack_pose)
				_human.call("animate", delta, speed_ratio)
		Model.SPIRIT:
			_animate_float(delta, speed_ratio, 0.35, 0.08)
		Model.SPIDER:
			_animate_spider(delta, speed_ratio)
		Model.DRAKE:
			_animate_drake(delta, speed_ratio)
		Model.GOLEM:
			if _float:
				_animate_float(delta, speed_ratio, 0.0, 0.06)
			else:
				_animate_biped(delta, speed_ratio, 0.85, 3.5, 0.3)
		Model.TROLL:
			_animate_biped(delta, speed_ratio, 1.0, 4.0, 0.35)
		Model.MINE_LORD:
			_animate_biped(delta, speed_ratio, 1.25, 3.0, 0.3)
		Model.FALLEN_GUARDIAN:
			_float.position.y = 0.25 + sin(_time * 1.6) * 0.08
			_animate_biped(delta, speed_ratio * 0.4, 1.25, 2.5, 0.2)
			_animate_wings(1.2, 0.18)


## Walk cycle for two-legged brutes; attacks raise the right arm (or both).
func _animate_biped(delta: float, speed_ratio: float, hip_y: float, rate: float, amp: float) -> void:
	if _body == null:
		return
	_phase += delta * (rate + 6.0 * speed_ratio)
	var s := sin(_phase)
	if _legs.size() >= 2:
		_legs[0].rotation.x = -s * amp * speed_ratio * 1.6
		_legs[1].rotation.x = s * amp * speed_ratio * 1.6
		_knees[0].rotation.x = maxf(0.0, sin(_phase + 1.2)) * 0.6 * speed_ratio
		_knees[1].rotation.x = maxf(0.0, -sin(_phase + 1.2)) * 0.6 * speed_ratio
	var breathe := sin(_time * 1.8)
	_body.position.y = hip_y + absf(s) * 0.04 * speed_ratio + breathe * 0.015
	_body.rotation.x = 0.08 - attack_pose * 0.12
	if _head:
		_head.rotation.x = breathe * 0.03
	if _jaw:
		_jaw.rotation.x = 0.05 + attack_pose * 0.3
	if _arm_l:
		_arm_l.rotation.x = s * 0.4 * speed_ratio + breathe * 0.04 - attack_pose * 0.6
		_elbow_l.rotation.x = -0.35
	if _arm_r:
		_arm_r.rotation.x = -s * 0.4 * speed_ratio - breathe * 0.04 - attack_pose * 2.4
		_elbow_r.rotation.x = -0.4 + attack_pose * 0.3


## Hovering bob for spirits and floating constructs.
func _animate_float(delta: float, speed_ratio: float, base_y: float, bob: float) -> void:
	if _float:
		_float.position.y = base_y + sin(_time * 2.0) * bob
		_float.rotation.x = 0.12 * speed_ratio - attack_pose * 0.1
	if _body and _float == null:
		_body.position.y = base_y + sin(_time * 2.0) * bob
	if _head:
		_head.rotation.z = sin(_time * 1.3) * 0.06
	var sway := sin(_time * 1.7)
	if _arm_l:
		_arm_l.rotation.x = sway * 0.15 - attack_pose * 1.6
		_elbow_l.rotation.x = -0.3 - attack_pose * 0.3
	if _arm_r:
		_arm_r.rotation.x = -sway * 0.15 - attack_pose * 2.0
		_elbow_r.rotation.x = -0.3 - attack_pose * 0.3


func _animate_spider(delta: float, speed_ratio: float) -> void:
	_phase += delta * (6.0 + 12.0 * speed_ratio)
	for i in _legs.size():
		var offset := (0.0 if (i % 2 == 0) == (i < 4) else PI)
		_legs[i].rotation.x = sin(_phase + offset) * 0.35 * speed_ratio + sin(_time * 2.0 + i) * 0.03
	_body.position.y = 0.55 + absf(sin(_phase)) * 0.03 * speed_ratio + sin(_time * 2.5) * 0.01
	_body.rotation.x = -attack_pose * 0.35
	if _jaw:
		_jaw.rotation.x = attack_pose * 0.6 + sin(_time * 6.0) * 0.05


func _animate_drake(delta: float, speed_ratio: float) -> void:
	_phase += delta * (4.0 + 8.0 * speed_ratio)
	var s := sin(_phase)
	var amp := 0.5 * speed_ratio
	_legs[0].rotation.x = s * amp
	_legs[3].rotation.x = s * amp
	_legs[1].rotation.x = -s * amp
	_legs[2].rotation.x = -s * amp
	var breathe := sin(_time * 2.0)
	_body.position.y = 0.8 + absf(s) * 0.04 * speed_ratio + breathe * 0.01
	_body.rotation.x = -attack_pose * 0.15
	_head.rotation.x = 0.7 + breathe * 0.04 - attack_pose * 0.5
	_jaw.rotation.x = 0.06 + attack_pose * 0.6
	_tail.rotation.y = sin(_time * 2.2) * 0.3
	_animate_wings(2.4, 0.25 + attack_pose * 0.4)


func _animate_wings(rate: float, amp: float) -> void:
	if _wing_l == null:
		return
	var f := sin(_time * rate) * amp
	_wing_l.rotation.z = -(0.45 + f)
	_wing_r.rotation.z = 0.45 + f
