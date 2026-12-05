extends Node3D
## Entry scene: sets up lighting and connects the player, camera and world.

const EnvironmentBuilder := preload("res://scripts/world/environment_builder.gd")
const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const AreaEntrance := preload("res://scripts/world/area_entrance.gd")

@onready var _world: Node3D = $Greenvale
@onready var _player: CharacterBody3D = $Player
@onready var _camera: Camera3D = $IsoCamera


func _ready() -> void:
	# Running this scene directly (e.g. F6 in the editor) without a character:
	# load the saved one, or create a temporary test hero.
	if not GameState.has_character() and not GameState.load_saved_game():
		GameState.start_new_character("Testhelt", "kriger")
	EnvironmentBuilder.build(self)
	var spawn: Vector3 = _world.call("get_player_spawn")
	if GameState.spawn_position is Vector3:
		spawn = GameState.spawn_position
	_player.global_position = spawn
	_player.camera = _camera
	_camera.target = _player
	_camera.call("snap_to_target")

	# Monsters live inside houses and dungeons; Greenvale only has the
	# glowing entrance circles that lead to them.
	for area: Resource in AreaRegistry.children_of(""):
		var entrance := Node3D.new()
		entrance.set_script(AreaEntrance)
		entrance.name = "Entrance_" + str(area.id)
		entrance.call("setup", area, false)
		var p: Vector2 = area.entrance_position
		entrance.position = Vector3(p.x, 0, p.y)
		add_child(entrance)

	if GameState.returning_from_battle:
		GameState.returning_from_battle = false
		GameState.fade_in(0.5)
	else:
		_check_test_battle()


## Test shortcut: start a battle right away with `?kamp=goblin:2` in the web
## address, or `-- --kamp=ulv:3` on the command line. Used once per session.
static var _test_battle_used := false

func _check_test_battle() -> void:
	if _test_battle_used:
		return
	_test_battle_used = true
	var request := ""
	if OS.has_feature("web"):
		var value: Variant = JavaScriptBridge.eval(
			"new URLSearchParams(window.location.search).get('kamp') || ''", true)
		request = str(value) if value != null else ""
	else:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--kamp="):
				request = arg.substr(7)
	if request == "":
		return
	var parts := request.split(":")
	var monster_id := parts[0].strip_edges().to_lower()
	var level := int(parts[1]) if parts.size() > 1 else 0
	var monster: Resource = preload("res://scripts/data/monster_registry.gd").find(monster_id)
	if monster == null:
		push_warning("Ukjent monster i kamp-test: %s" % monster_id)
		return
	# Level and backdrop: where the monster lives (its first battle circle).
	var arena := "forest"
	var home_level := int(monster.base_level)
	for a in preload("res://scripts/data/area_registry.gd").get_all():
		for e: Dictionary in a.encounters:
			if str(e["monster"]) == monster_id:
				home_level = int(e["level"])
				arena = str(a.arena)
				break
		if home_level != int(monster.base_level):
			break
	if level <= 0:
		level = home_level
	await get_tree().create_timer(0.6).timeout
	GameState.start_battle(monster_id, clampi(level, 1, 50), "test", _player.global_position, arena)
