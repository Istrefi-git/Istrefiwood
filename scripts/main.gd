extends Node3D
## Entry scene: sets up lighting and connects the player, camera and world.

const EnvironmentBuilder := preload("res://scripts/world/environment_builder.gd")

@onready var _world: Node3D = $Greenvale
@onready var _player: CharacterBody3D = $Player
@onready var _camera: Camera3D = $IsoCamera


func _ready() -> void:
	EnvironmentBuilder.build(self)
	_player.global_position = _world.call("get_player_spawn")
	_player.camera = _camera
	_camera.target = _player
	_camera.call("snap_to_target")
