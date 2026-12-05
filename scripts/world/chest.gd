extends Node3D
## A chest in a place (area_data.gd `chests`, kinds in chest_catalog.gd).
## Closed chests can be tapped / used with the action button; the lid
## swings open, GameState.open_chest() hands out the contents and saves,
## and the chest stays open. A boss chest only appears once the boss of the
## place has been beaten, and fills up again after every new victory.
##
## Interactable contract: interact_radius, interact(player), group
## "interactable" and a tap collider whose meta "interactable" is this node.

const ChestCatalog := preload("res://scripts/data/chest_catalog.gd")
const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const PropFactory := preload("res://scripts/world/prop_factory.gd")
const NPC_LAYER := 4

var interact_radius := 2.2
var display_name := "Kiste"
var interact_verb := "ÅPNE"

var _data: Dictionary = {}
var _tier := "vanlig"
var _area: Resource = null
var _lid: Node3D
var _tap: Area3D
var _body: StaticBody3D
var _light: OmniLight3D
var _label: Label3D
var _glow: Node3D
var _time := 0.0


func setup(data: Dictionary) -> void:
	_data = data
	_tier = str(data.get("tier", "vanlig"))
	if not ChestCatalog.TIERS.has(_tier):
		_tier = "vanlig"


func _ready() -> void:
	_area = AreaRegistry.find(GameState.current_area)
	var t := ChestCatalog.info(_tier)
	display_name = str(t["name"])
	_build(Color(str(t["color"])))
	_refresh()


func _available() -> bool:
	return GameState.character != null and ChestCatalog.is_available(_area, _data, GameState.flags)


func _is_boss() -> bool:
	return _data.has("boss")


func _refresh() -> void:
	var can_open := _available()
	# A boss chest is not there at all until the boss has fallen.
	var shown := can_open or not _is_boss() or ChestCatalog.boss_beaten(_area, _data, GameState.flags)
	if not shown:
		visible = false
	_body.collision_layer = PropFactory.WORLD_LAYER if shown else 0
	_tap.collision_layer = NPC_LAYER if can_open else 0
	if can_open:
		add_to_group("interactable")
	else:
		remove_from_group("interactable")
	_lid.rotation.x = 0.0 if can_open else -1.95
	_label.visible = can_open
	if _glow:
		_glow.visible = can_open
	if _light:
		_light.light_energy = _light.get_meta("energy", 1.0) if can_open else 0.15


func interact(_player: Node3D) -> void:
	if not _available():
		return
	remove_from_group("interactable")
	_tap.collision_layer = 0
	_label.visible = false
	var report: Dictionary = GameState.open_chest(GameState.current_area, str(_data.get("id", "")))
	if report.is_empty():
		_refresh()
		return
	var tw := create_tween()
	tw.tween_property(_lid, "rotation:x", -1.95, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sparkle()
	if _glow:
		_glow.visible = false
	if _light:
		tw.parallel().tween_property(_light, "light_energy", 0.15, 1.2)


func _process(delta: float) -> void:
	if _glow and _glow.visible:
		_time += delta
		_glow.rotation.y = _time * 0.6
		_glow.scale = Vector3.ONE * (1.0 + 0.06 * sin(_time * 2.5))


# -----------------------------------------------------------------------------
# Looks

func _build(accent: Color) -> void:
	var big := _tier == "boss"
	var s := 1.35 if big else 1.0
	var w := 1.0 * s
	var d := 0.66 * s
	var h := 0.5 * s
	var lid_h := 0.24 * s
	var wood := Color("7a5230")
	var band := Color("4e4a46")
	match _tier:
		"sjelden":
			wood = Color("5e3d24")
			band = Color("aeb8c4")
		"magisk":
			wood = Color("3e2c60")
			band = Color("8a6cc0")
		"skjult":
			wood = Color("5c5638")
			band = Color("c9a24a")
		"dungeon":
			wood = Color("6a6670")
			band = Color("7a9a78")
		"boss":
			wood = Color("6a2424")
			band = Color("e0b04a")
	var root := Node3D.new()
	add_child(root)
	# Body with metal bands, feet and a lock at the front (+z).
	PropFactory.add_box(root, Vector3(w, h, d), wood, Vector3(0, h * 0.5 + 0.04, 0))
	for x: float in [-w * 0.38, w * 0.38]:
		PropFactory.add_box(root, Vector3(0.08 * s, h + 0.01, d + 0.03), band, Vector3(x, h * 0.5 + 0.04, 0))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		PropFactory.add_box(root, Vector3(0.12, 0.06, 0.12) * s, band.darkened(0.3),
			Vector3(corner.x * (w * 0.5 - 0.06 * s), 0.03, corner.y * (d * 0.5 - 0.06 * s)))
	PropFactory.add_box(root, Vector3(0.16, 0.18, 0.05) * s, band.lightened(0.15), Vector3(0, h - 0.02, d * 0.5 + 0.02))
	# Lid on a hinge at the back.
	_lid = Node3D.new()
	_lid.position = Vector3(0, h + 0.04, -d * 0.5)
	root.add_child(_lid)
	PropFactory.add_box(_lid, Vector3(w + 0.04, lid_h, d + 0.04), wood.lightened(0.06), Vector3(0, lid_h * 0.5, d * 0.5))
	PropFactory.add_box(_lid, Vector3(w * 0.8, 0.07 * s, d * 0.8), wood.lightened(0.12), Vector3(0, lid_h + 0.03, d * 0.5))
	for x: float in [-w * 0.38, w * 0.38]:
		PropFactory.add_box(_lid, Vector3(0.08 * s, lid_h + 0.09 * s, d + 0.07), band, Vector3(x, lid_h * 0.5 + 0.02, d * 0.5))
	# Treasure that shows when the lid is up.
	PropFactory.add_box(root, Vector3(w * 0.82, 0.05, d * 0.78), Color("ffd24a"), Vector3(0, h + 0.0, 0), Vector3.ZERO, 0.6)

	match _tier:
		"magisk":
			for k in 3:
				PropFactory.add_box(root, Vector3(0.06, 0.18, 0.02), accent, Vector3(-0.22 + k * 0.22, h * 0.5 + 0.04, d * 0.5 + 0.02),
					Vector3(0, 0, 18 - k * 18), 2.0)
		"skjult":
			# Moss and dust: it has lain untouched for a long time.
			PropFactory.add_box(root, Vector3(w * 0.5, 0.04, d * 0.6), Color("4f6a34"), Vector3(-w * 0.2, h + lid_h + 0.08, -0.05))
		"boss":
			PropFactory.add_sphere(root, 0.09 * s, band.lightened(0.2), Vector3(0, h * 0.62, d * 0.5 + 0.05), Vector3.ONE, 10, 0.8)

	_light = OmniLight3D.new()
	_light.light_color = accent
	var energy := {"vanlig": 0.5, "sjelden": 0.8, "magisk": 1.6, "skjult": 1.0, "dungeon": 0.9, "boss": 1.8}
	_light.set_meta("energy", float(energy.get(_tier, 0.6)))
	_light.light_energy = float(energy.get(_tier, 0.6))
	_light.omni_range = 3.0 * s
	_light.position = Vector3(0, 1.1 * s, 0.4)
	add_child(_light)
	if _tier in ["magisk", "skjult", "boss"]:
		_glow = Node3D.new()
		add_child(_glow)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.72 * s
		torus.outer_radius = 0.8 * s
		torus.rings = 24
		torus.ring_segments = 4
		ring.mesh = torus
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(accent, 0.55)
		ring.material_override = mat
		ring.position = Vector3(0, 0.03, 0)
		_glow.add_child(ring)

	_label = Label3D.new()
	_label.text = display_name
	_label.font_size = 40
	_label.pixel_size = 0.01
	_label.outline_size = 10
	_label.modulate = accent.lightened(0.35)
	_label.position = Vector3(0, 1.25 * s, 0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	add_child(_label)

	_body = PropFactory.add_box_collider(self, Vector3(w, 0.9, d), Vector3(0, 0.45, 0))
	_tap = Area3D.new()
	_tap.collision_layer = NPC_LAYER
	_tap.collision_mask = 0
	_tap.monitoring = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w + 0.4, 1.4, d + 0.5)
	shape.shape = box
	shape.position = Vector3(0, 0.7, 0)
	_tap.add_child(shape)
	_tap.set_meta("interactable", self)
	add_child(_tap)


func _sparkle() -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 30
	p.lifetime = 1.2
	p.explosiveness = 0.85
	p.position = Vector3(0, 0.7, 0)
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.2
	p.gravity = Vector3(0, -2.5, 0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.07
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffd24a")
	mat.emission_enabled = true
	mat.emission = Color("ffd24a")
	mat.emission_energy_multiplier = 2.0
	mesh.material = mat
	p.mesh = mesh
	add_child(p)
	p.emitting = true
