extends Node3D
## Entry scene: sets up lighting and connects the player, camera and world.

const EnvironmentBuilder := preload("res://scripts/world/environment_builder.gd")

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
