extends Node3D
## Scene for the inside of a house or dungeon (GameState.current_area).
## Builds the place from its AreaData and connects player, camera and HUD,
## like main.gd does for Greenvale.

const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const AreaBuilder := preload("res://scripts/world/area_builder.gd")
const AreaEntrance := preload("res://scripts/world/area_entrance.gd")
const EncounterCircle := preload("res://scripts/world/encounter_circle.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")
const WorldPickup := preload("res://scripts/world/world_pickup.gd")

@onready var _player: CharacterBody3D = $Player
@onready var _camera: Camera3D = $IsoCamera


func _ready() -> void:
	if not GameState.has_character() and not GameState.load_saved_game():
		GameState.start_new_character("Testhelt", "kriger")
	var area: Resource = AreaRegistry.find(GameState.current_area)
	if area == null:
		# Nothing to show here: back to the village.
		GameState.current_area = ""
		get_tree().change_scene_to_file.call_deferred(GameState.WORLD_SCENE)
		return

	var builder := Node3D.new()
	builder.name = "Area"
	builder.set_script(AreaBuilder)
	add_child(builder)
	move_child(builder, 0)
	builder.call("build", area)

	var exit := Node3D.new()
	exit.set_script(AreaEntrance)
	exit.name = "Exit"
	exit.call("setup", area, true)
	var ep: Vector2 = area.exit_position
	exit.position = Vector3(ep.x, 0, ep.y)
	add_child(exit)

	for e: Dictionary in area.encounters:
		var monster: Resource = MonsterRegistry.find(str(e["monster"]))
		if monster == null:
			push_warning("Ukjent monster i %s: %s" % [area.id, e["monster"]])
			continue
		var circle := Node3D.new()
		circle.set_script(EncounterCircle)
		circle.name = "Encounter_" + str(e["id"])
		circle.call("setup", monster, int(e["level"]), str(e["id"]), str(area.arena))
		var p: Vector2 = e["position"]
		circle.position = Vector3(p.x, 0, p.y)
		add_child(circle)

	for pk: Dictionary in area.pickups:
		var pickup := Node3D.new()
		pickup.set_script(WorldPickup)
		pickup.name = "Pickup_" + str(pk.get("id", ""))
		pickup.call("setup", pk)
		var pp: Vector2 = pk["position"]
		pickup.position = Vector3(pp.x, 0, pp.y)
		add_child(pickup)

	var spawn: Vector3 = builder.call("get_player_spawn")
	if GameState.spawn_position is Vector3:
		spawn = GameState.spawn_position
	_player.global_position = spawn
	_player.camera = _camera
	_camera.target = _player
	_camera.call("set_base_distance", float(area.camera_distance))

	if GameState.returning_from_battle:
		GameState.returning_from_battle = false
		GameState.fade_in(0.5)
