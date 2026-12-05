extends Node3D
## An item lying in a house or dungeon (area_data.gd `pickups`). It glows
## and can be tapped / used with the action button to pick it up.
## Quest pickups only appear while their quest is active and still needs
## the item; each pickup can be taken once (saved flag "picked_<id>").
##
## Interactable contract: interact_radius, interact(player), group
## "interactable" and a tap collider whose meta "interactable" is this node.

const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const NPC_LAYER := 4

var pickup_id := ""
var item_id := ""
var count := 1
var quest_id := ""
var interact_radius := 2.0
var display_name := ""
var interact_verb := "PLUKK OPP"

var _visual: Node3D
var _area: Area3D
var _time := 0.0
var _taken := false


func setup(data: Dictionary) -> void:
	pickup_id = str(data.get("id", ""))
	item_id = str(data.get("item", ""))
	count = maxi(1, int(data.get("count", 1)))
	quest_id = str(data.get("quest", ""))


func _ready() -> void:
	var item: RefCounted = ItemRegistry.find(item_id)
	if item == null:
		queue_free()
		return
	display_name = item.display_name
	_build(item)
	GameState.quests_changed.connect(_refresh)
	_refresh()


func is_available() -> bool:
	if _taken or GameState.character == null:
		return false
	if pickup_id != "" and GameState.get_flag("picked_" + pickup_id):
		return false
	if quest_id != "":
		var c: RefCounted = GameState.character
		return c.quests.is_active(quest_id) and c.quests.needs_item(item_id, c)
	return true


func _refresh() -> void:
	var on := is_available()
	visible = on
	if _area:
		_area.collision_layer = NPC_LAYER if on else 0
	if on:
		add_to_group("interactable")
	else:
		remove_from_group("interactable")


func interact(_player: Node3D) -> void:
	if not is_available():
		return
	if GameState.pick_up_item(item_id, count, pickup_id):
		_taken = true
		_refresh()


func _build(item: RefCounted) -> void:
	var color: Color = item.color
	_visual = Node3D.new()
	add_child(_visual)
	# A small glowing gem/trinket floating above a light pool.
	var gem := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	mesh.radial_segments = 8
	mesh.rings = 4
	gem.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.2
	gem.material_override = mat
	gem.position = Vector3(0, 0.55, 0)
	gem.scale = Vector3(1, 1.3, 0.6)
	_visual.add_child(gem)
	var glow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.7
	disc.bottom_radius = 0.7
	disc.height = 0.01
	glow.mesh = disc
	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.albedo_color = Color(color, 0.35)
	glow.material_override = gmat
	glow.position = Vector3(0, 0.03, 0)
	add_child(glow)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.2
	light.omni_range = 2.5
	light.position = Vector3(0, 0.8, 0)
	add_child(light)
	var label := Label3D.new()
	label.text = item.display_name
	label.font_size = 44
	label.pixel_size = 0.01
	label.position = Vector3(0, 1.3, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = item.rarity_color().lightened(0.3)
	label.outline_size = 12
	label.outline_modulate = Color(0.08, 0.05, 0.03, 0.95)
	add_child(label)
	# Tap collider.
	var area := Area3D.new()
	_area = area
	area.collision_layer = NPC_LAYER
	area.collision_mask = 0
	area.monitoring = false
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.7
	cyl.height = 1.2
	shape.shape = cyl
	shape.position = Vector3(0, 0.6, 0)
	area.add_child(shape)
	area.set_meta("interactable", self)
	add_child(area)


func _process(delta: float) -> void:
	if not visible or _visual == null:
		return
	_time += delta
	_visual.position.y = sin(_time * 2.5) * 0.08
	_visual.rotation.y += delta * 1.5
