extends Node3D
## A villager the player can talk to.
##
## Interactable contract (used by the player):
##   * member `interact_radius: float`
##   * method `interact(player: Node3D)`
##   * the node is in the "interactable" group
##   * its click/tap collider carries meta "interactable" pointing back to this node

@export var display_name := "Elder Maren"
@export var interact_radius := 2.6
@export var xp_reward := 25
@export var first_lines := PackedStringArray([
	"Ah, a new face in Greenvale! Welcome, traveler. The road must have been long.",
	"I am Maren, keeper of the Heartstone - the crystal you see shining in the village square.",
	"For three hundred years its light has kept our valley green, even while the lands beyond the mountains grew grey.",
	"Lately, though, it flickers at night... and the leaves in the Everfall Woods fall without end.",
	"But that is a worry for another day. Rest, explore, and make yourself at home, Rowan.",
])
@export var repeat_lines := PackedStringArray([
	"The Heartstone hums softly today. Can you hear it?",
	"Old Brannoc at the Amber Kettle brews the finest honey tea in the valley. Do pay him a visit.",
])

var _has_talked := false
var _talk_target: Node3D = null
var _rest_yaw := 0.0
var _time := 0.0

@onready var _visual: Node3D = $Visual # elder_model.gd
@onready var _marker: Label3D = $QuestMarker
@onready var _name_label: Label3D = $NameLabel
@onready var _body: StaticBody3D = $Body


func _ready() -> void:
	add_to_group("interactable")
	_body.set_meta("interactable", self)
	_name_label.text = display_name
	_rest_yaw = _visual.rotation.y
	Events.dialogue_finished.connect(_on_dialogue_finished)


func interact(player: Node3D) -> void:
	_talk_target = player
	var lines := repeat_lines if _has_talked else first_lines
	Events.dialogue_requested.emit(display_name, lines, self)


func _process(delta: float) -> void:
	_time += delta
	_visual.call("animate", delta)
	_marker.position.y = 2.75 + sin(_time * 3.0) * 0.08

	# Turn to face the player while talking, then ease back to the resting pose.
	var desired_yaw := _rest_yaw
	if _talk_target and GameState.in_dialogue:
		var to_player := _talk_target.global_position - global_position
		desired_yaw = atan2(to_player.x, to_player.z) - rotation.y
	_visual.rotation.y = lerp_angle(_visual.rotation.y, desired_yaw, 1.0 - exp(-6.0 * delta))


func _on_dialogue_finished(source: Node) -> void:
	if source != self:
		return
	_talk_target = null
	if not _has_talked:
		_has_talked = true
		_marker.text = "..."
		_marker.modulate = Color(0.85, 0.9, 1.0, 0.8)
		_marker.font_size = 72
		GameState.add_xp(xp_reward)
		Events.notification_requested.emit("+%d XP  -  Met %s" % [xp_reward, display_name])
