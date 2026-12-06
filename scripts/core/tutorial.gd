extends Node
## TutorialManager (phase 8): runs the tutorial through the normal dialogue
## box. Created by the HUD in every place; the guide only walks around in
## Greenvale (that is where every step is explained). The progress lives in
## the save (tutorial_state.gd), so it survives battles, travel and reloads.
##
## Flow of a step: the guide explains it (dialogue) -> the hint panel shows
## the task -> the player tries it -> the next step is explained.

const TutorialState := preload("res://scripts/core/tutorial_state.gd")
const TutorialCatalog := preload("res://scripts/data/tutorial_catalog.gd")
const UIStyle := preload("res://scripts/ui/ui_style.gd")
const NpcScene := preload("res://scenes/npc/npc.tscn")
const GuideScript := preload("res://scripts/npc/guide.gd")
const AreaRegistry := preload("res://scripts/data/area_registry.gd")

var guide: Node3D = null
var _hint: PanelContainer
var _hint_title: Label
var _hint_text: Label
var _arrow: Node3D
var _arrow_target := ""
var _timer := 0.0
var _speaking := false
var _choice := -1
## Where the player stood when the walking step was explained.
var _move_from: Variant = null
var _moved := 0.0
var _last_pos: Variant = null
## A short pause after a task is done before the guide speaks again.
var _cooldown := 0.0


func setup(ui_root: Control) -> void:
	add_to_group("tutorial")
	_build_hint(ui_root)
	Events.dialogue_finished.connect(_on_dialogue_finished)
	Events.dialogue_choice_made.connect(_on_choice_made)
	Events.tutorial_event.connect(func(_id: String) -> void: _timer = 0.0)
	_spawn_guide.call_deferred()
	_refresh_hint()


func _flags() -> Dictionary:
	return GameState.flags


func _in_greenvale() -> bool:
	return GameState.current_area == "" and get_tree().current_scene != null \
		and get_tree().current_scene.has_node("Greenvale")


# -----------------------------------------------------------------------------
# The guide
# -----------------------------------------------------------------------------

func _spawn_guide() -> void:
	if not _in_greenvale() or GameState.character == null:
		return
	guide = NpcScene.instantiate()
	guide.set_script(GuideScript)
	guide.name = "NPC_veileder"
	guide.set("display_name", TutorialCatalog.GUIDE_NAME)
	guide.set("npc_id", TutorialCatalog.GUIDE_ID)
	guide.set("look", TutorialCatalog.GUIDE_LOOK)
	guide.set("first_lines", PackedStringArray())
	guide.set("repeat_lines", PackedStringArray(["God tur, {navn}!"]))
	guide.set("tutorial", self)
	guide.set("home", TutorialCatalog.GUIDE_HOME)
	var start: Vector3 = TutorialCatalog.GUIDE_HOME
	var flags := _flags()
	var player := GameState.player_node
	if TutorialState.is_active(flags):
		if TutorialState.step(flags) == 0 and not TutorialState.is_shown(flags):
			start = TutorialCatalog.GUIDE_ARRIVE_FROM
		elif is_instance_valid(player):
			start = player.global_position + Vector3(1.6, 0, 1.6)
	get_tree().current_scene.add_child(guide)
	guide.global_position = start
	_update_guide_mode()


func _update_guide_mode() -> void:
	if not is_instance_valid(guide):
		return
	var player := GameState.player_node
	if TutorialState.is_active(_flags()) and is_instance_valid(player):
		guide.set("follow_target", player)
	else:
		guide.set("follow_target", null)
		if guide.global_position.distance_to(TutorialCatalog.GUIDE_HOME) > 0.5:
			guide.set("walk_to", TutorialCatalog.GUIDE_HOME)
	guide.call("update_marker")


## Called by guide.gd when the player talks to the guide.
func talk_to_guide(npc: Node3D) -> void:
	var flags := _flags()
	var player := GameState.player_node
	if TutorialState.is_active(flags):
		if not TutorialState.is_shown(flags):
			_present()
			return
		var lines := PackedStringArray(TutorialState.step_data(flags).get("lines", []))
		_speak(lines, PackedStringArray(["Fortsett", "Hopp over opplæringen"]), "repeat")
		return
	var lines2 := PackedStringArray(["Hei igjen, {navn}! Har du lyst til å gå gjennom det viktigste en gang til?"])
	if not TutorialState.is_active(flags) and not flags.has("tutorial_done") and not flags.has("tutorial_skipped"):
		lines2 = PackedStringArray(["Hei, {navn}! Jeg er Rune. Jeg viser nye eventyrere det viktigste.",
			"Vil du at jeg viser deg rundt?"])
	_speak(lines2, PackedStringArray(["Start opplæringen", "Nei takk"]), "offer")
	npc.set("_talk_target", player)


func guide_has_news() -> bool:
	var flags := _flags()
	return TutorialState.is_active(flags) and not TutorialState.is_shown(flags)


# -----------------------------------------------------------------------------
# Steps
# -----------------------------------------------------------------------------

var _speak_kind := ""


func _speak(lines: PackedStringArray, choices: PackedStringArray, kind: String) -> void:
	if not is_instance_valid(guide) or GameState.in_dialogue:
		return
	_speaking = true
	_speak_kind = kind
	_choice = -1
	guide.call("say_lines", lines, choices, GameState.player_node)


func _present() -> void:
	var data := TutorialState.step_data(_flags())
	if data.is_empty():
		return
	_speak(PackedStringArray(data.get("lines", [])), PackedStringArray(data.get("choices", [])), "step")


func _on_choice_made(source: Node, index: int) -> void:
	if source == guide:
		_choice = index


func _on_dialogue_finished(source: Node) -> void:
	if source != guide or not _speaking:
		return
	_speaking = false
	var flags := _flags()
	match _speak_kind:
		"step":
			TutorialState.mark_shown(flags)
			var data := TutorialState.step_data(flags)
			if data.has("choices"):
				if _choice == 1:
					TutorialState.skip(flags)
					Events.notification_requested.emit("Opplæringen er hoppet over")
				else:
					TutorialState.advance(flags)
			elif not data.has("done"):
				TutorialState.advance(flags)
				if not TutorialState.is_active(flags):
					Events.notification_requested.emit("Opplæringen er fullført!")
			if str(data.get("done", {}).get("type", "")) == "move":
				_move_from = GameState.player_node.global_position if is_instance_valid(GameState.player_node) else null
				_moved = 0.0
		"repeat":
			if _choice == 1:
				TutorialState.skip(flags)
				Events.notification_requested.emit("Opplæringen er hoppet over")
		"offer":
			if _choice == 0:
				restart()
				return
	GameState.save_game()
	_update_guide_mode()
	_refresh_hint()


## Starts the tutorial again (menu or guide). Characters from before phase 8
## only get it this way.
func restart() -> void:
	TutorialState.begin(_flags())
	TutorialState.mark_shown(_flags())  # the welcome is not asked again
	TutorialState.advance(_flags())
	GameState.save_game()
	_update_guide_mode()
	_refresh_hint()
	if not _in_greenvale():
		Events.notification_requested.emit("Opplæring: Eventyrer Rune venter på deg i Greenvale")


func skip() -> void:
	TutorialState.skip(_flags())
	GameState.save_game()
	_update_guide_mode()
	_refresh_hint()


func _process(delta: float) -> void:
	_track_walking()
	_cooldown -= delta
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.3
	var flags := _flags()
	if not TutorialState.is_active(flags) or GameState.character == null:
		return
	if not TutorialState.is_shown(flags):
		if _can_present() and _cooldown <= 0.0:
			# The very first greeting waits until the guide has walked over.
			var player := GameState.player_node
			if TutorialState.step(flags) == 0 and is_instance_valid(player) and guide.global_position.distance_to(player.global_position) > 3.4:
				guide.set("walk_to", player.global_position + (guide.global_position - player.global_position).normalized() * 2.2)
				return
			_present()
		return
	var done := false
	var data := TutorialState.step_data(flags)
	if str(data.get("done", {}).get("type", "")) == "move":
		done = _moved >= float(data["done"].get("distance", 6.0))
	else:
		done = TutorialState.task_done(flags, GameState.character)
	if done:
		TutorialState.advance(flags)
		GameState.save_game()
		_cooldown = 1.6
		Events.notification_requested.emit("Opplæring: Bra! Rune har mer å vise deg")
		_refresh_hint()
		guide_marker_refresh()


func guide_marker_refresh() -> void:
	if is_instance_valid(guide):
		guide.call("update_marker")


func _can_present() -> bool:
	return is_instance_valid(guide) and _in_greenvale() and not GameState.in_dialogue and not GameState.in_battle \
		and not _speaking


func _track_walking() -> void:
	var player := GameState.player_node
	if not is_instance_valid(player) or GameState.in_dialogue:
		_last_pos = null
		return
	var p: Vector3 = player.global_position
	if _last_pos is Vector3:
		var step := p.distance_to(_last_pos)
		if step < 2.0:  # not a teleport
			_moved += step
	_last_pos = p


# -----------------------------------------------------------------------------
# Hint panel and arrow
# -----------------------------------------------------------------------------

func _build_hint(root: Control) -> void:
	_hint = PanelContainer.new()
	_hint.name = "TutorialHint"
	var style := UIStyle.panel(Color(0.08, 0.06, 0.05, 0.78), UIStyle.GOLD, 10, 2)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 8
	_hint.add_theme_stylebox_override("panel", style)
	_hint.offset_left = 14
	_hint.offset_top = 166
	_hint.offset_right = 314
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hint)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_child(box)
	_hint_title = UIStyle.make_label("", 13, UIStyle.GOLD, 3)
	box.add_child(_hint_title)
	_hint_text = UIStyle.make_label("", 16, UIStyle.PARCHMENT, 3)
	_hint_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_text.custom_minimum_size = Vector2(276, 0)
	box.add_child(_hint_text)


func _refresh_hint() -> void:
	if _hint == null:
		return
	var flags := _flags()
	var active := TutorialState.is_active(flags) and GameState.character != null
	var data := TutorialState.step_data(flags) if active else {}
	var text := ""
	if active:
		if TutorialState.is_shown(flags) and data.has("task"):
			text = str(data["task"])
		elif not _in_greenvale():
			text = "Gå tilbake til Greenvale. Rune har mer å vise deg."
		elif TutorialState.step(flags) > 0:
			text = "Snakk med Eventyrer Rune (!)"
	_hint.visible = text != ""
	_hint_title.text = TutorialState.progress_text(flags)
	_hint_text.text = text
	_hint.reset_size()
	_point_at(str(data.get("target", "")) if active and TutorialState.is_shown(flags) else "")


## A bouncing golden arrow over the villager the step is about.
func _point_at(npc_id: String) -> void:
	if npc_id == _arrow_target and (npc_id == "" or is_instance_valid(_arrow)):
		return
	_arrow_target = npc_id
	if is_instance_valid(_arrow):
		_arrow.queue_free()
	_arrow = null
	if npc_id == "" or not is_inside_tree():
		return
	var holder: Node3D = null
	for npc in get_tree().get_nodes_in_group("npc"):
		if str(npc.get("npc_id")) == npc_id:
			holder = npc
			break
	if holder == null:
		# Phase 9: the villager is inside a house: point at its door circle.
		for a: Resource in AreaRegistry.get_all():
			for n: Dictionary in a.npcs:
				if str(n.get("id", "")) == npc_id and get_tree().current_scene != null:
					holder = get_tree().current_scene.find_child("Entrance_" + str(a.id), true, false) as Node3D
		if holder == null:
			# The door circles are made a moment after the scene loads: look again.
			_arrow_target = ""
			if _in_greenvale():
				get_tree().create_timer(0.5).timeout.connect(_refresh_hint)
			return
	for npc: Node3D in [holder]:
		_arrow = Node3D.new()
		_arrow.name = "TutorialArrow"
		var mesh := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.32
		cone.bottom_radius = 0.0
		cone.height = 0.6
		mesh.mesh = cone
		var mat := StandardMaterial3D.new()
		mat.albedo_color = UIStyle.GOLD
		mat.emission_enabled = true
		mat.emission = UIStyle.GOLD
		mat.emission_energy_multiplier = 1.4
		mesh.material_override = mat
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arrow.add_child(mesh)
		npc.add_child(_arrow)
		_arrow.position = Vector3(0, 4.1, 0)
		var tw := _arrow.create_tween().set_loops()
		tw.tween_property(_arrow, "position:y", 4.45, 0.45).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_arrow, "position:y", 4.1, 0.45).set_trans(Tween.TRANS_SINE)
		return
