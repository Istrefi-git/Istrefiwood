extends Node3D
## A villager the player can talk to.
##
## Interactable contract (used by the player):
##   * member `interact_radius: float`
##   * method `interact(player: Node3D)`
##   * the node is in the "interactable" group
##   * its click/tap collider carries meta "interactable" pointing back to this node

@export var display_name := "Eldste Maren"
## Used for the saved "met_<id>" flag.
@export var npc_id := "maren"
@export var interact_radius := 2.6
@export var xp_reward := 25
@export var first_lines := PackedStringArray([
	"Å, et nytt ansikt i Greenvale! Velkommen, reisende. Veien må ha vært lang.",
	"En {klasse}, ser jeg! Det er lenge siden en slik helt har gått gjennom porten vår.",
	"Jeg er Maren, vokter av Hjertesteinen - krystallen du ser lyse på torget.",
	"I tre hundre år har lyset dens holdt dalen vår grønn, mens landene bak fjellene ble grå.",
	"I det siste har den imidlertid flimret om natten ... og bladene i Everfall-skogen faller uten stans.",
	"Men det er en bekymring for en annen dag. Hvil, utforsk og føl deg hjemme, {navn}.",
])
@export var repeat_lines := PackedStringArray([
	"Velkommen tilbake, {navn}. Hjertesteinen durer stille i dag. Kan du høre den?",
	"Gamle Brannoc på Den gylne kjelen lager landsbyens beste honningte. Slå gjerne innom.",
])

var _has_talked := false
var _talk_target: Node3D = null
var _rest_yaw := 0.0
var _time := 0.0

@onready var _visual: Node3D = $Visual # elder_model.gd (human character model)
@onready var _marker: Label3D = $QuestMarker
@onready var _name_label: Label3D = $NameLabel
@onready var _body: StaticBody3D = $Body


func _ready() -> void:
	add_to_group("interactable")
	_body.set_meta("interactable", self)
	_name_label.text = display_name
	_rest_yaw = _visual.rotation.y
	Events.dialogue_finished.connect(_on_dialogue_finished)
	if GameState.get_flag("met_" + npc_id):
		_has_talked = true
		_set_marker_met()


func interact(player: Node3D) -> void:
	_talk_target = player
	var lines := repeat_lines if _has_talked else first_lines
	Events.dialogue_requested.emit(display_name, _personalise(lines), self)


## Replaces {navn} and {klasse} with the player's name and class.
func _personalise(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	var player_name := "reisende"
	var class_name_lower := "eventyrer"
	if GameState.character != null:
		player_name = GameState.character.character_name
		class_name_lower = GameState.get_class_data().display_name.to_lower()
	for line in lines:
		out.append(line.replace("{navn}", player_name).replace("{klasse}", class_name_lower))
	return out


func _set_marker_met() -> void:
	_marker.text = "..."
	_marker.modulate = Color(0.85, 0.9, 1.0, 0.8)
	_marker.font_size = 72


func _process(delta: float) -> void:
	_time += delta
	_visual.call("animate", delta, 0.0)
	_marker.position.y = 3.15 + sin(_time * 3.0) * 0.08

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
		_set_marker_met()
		GameState.set_flag("met_" + npc_id)
		GameState.add_xp(xp_reward)
		Events.notification_requested.emit("+%d XP  -  Møtte %s" % [xp_reward, display_name])
