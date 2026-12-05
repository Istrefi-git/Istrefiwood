extends Node3D
## The battle screen. Builds the arena, the two fighters, the camera, the VFX
## layer and the UI, then drives battle_controller.gd: every controller call
## returns a list of events that this script plays back with animations.
##
## Separation of concerns:
##   battle_controller.gd  turn state machine          combat_rules.gd  all numbers
##   enemy_ai.gd           monster decisions           battle_ui.gd     2D interface
##   battle_vfx.gd         3D effects                  battle_arena.gd  backdrop

const BattleController := preload("res://scripts/battle/battle_controller.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const BattleUI := preload("res://scripts/battle/battle_ui.gd")
const BattleVFX := preload("res://scripts/battle/battle_vfx.gd")
const BattleArena := preload("res://scripts/battle/battle_arena.gd")
const CharacterModel := preload("res://scripts/characters/character_model.gd")
const MonsterModel := preload("res://scripts/monsters/monster_model.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")
const CharacterClass := preload("res://scripts/data/character_class.gd")

const PLAYER_HOME := Vector3(-2.5, 0, 0.3)
const ENEMY_HOME := Vector3(2.5, 0, 0.0)
const BOSS_HOME := Vector3(3.1, 0, -0.4)
const PLAYER_MODEL_SCALE := 1.2
const MONSTER_MODEL_SCALE := 1.35
const ENEMY_TURN_DELAY := 0.75

const COLOR_PLAYER_DAMAGE := Color("ff6b5b")
const COLOR_ENEMY_DAMAGE := Color("fff2c0")
const COLOR_CRIT := Color("ffcf3a")
const COLOR_HEAL := Color("7dffa0")
const COLOR_MISS := Color("c8c8c8")
const COLOR_LOG_ENEMY := Color("ffb4a4")
const COLOR_LOG_PLAYER := Color("f6e7c8")
const COLOR_LOG_INFO := Color("b9d8ff")

var controller: BattleController
var monster: Resource
var cls: Resource
var skill: Resource

var _ui: BattleUI
var _vfx: BattleVFX
var _camera: Camera3D
var _player_root: Node3D
var _enemy_root: Node3D
var _player_model: Node3D
var _enemy_model: Node3D
var _enemy_home := ENEMY_HOME
var _turn_ring: MeshInstance3D
var _turn_ring_mat: StandardMaterial3D
var _shield: Node3D
var _charge_aura: Node3D

var _busy := false
var _finished := false
var _player_move := 0.0
var _enemy_move := 0.0
## What is on screen (bars follow the events, not the controller's final state).
var _shown_player_hp := 0
var _shown_player_mana := 0
var _shown_enemy_hp := 0
## Playback of the current action.
var _current_actor := ""
var _current_effect := ""
var _attacker_out := false
var _hit_index := 0


func _ready() -> void:
	# Running this scene directly (F6 / tests) without a character or battle.
	if not GameState.has_character() and not GameState.load_saved_game():
		GameState.start_new_character("Testhelt", "kriger")
	if GameState.pending_battle.is_empty():
		GameState.pending_battle = {"monster_id": "goblin", "level": 2, "spawn_id": "",
			"return_position": null}
	GameState.in_battle = true
	GameState.in_dialogue = false

	var info: Dictionary = GameState.pending_battle
	monster = MonsterRegistry.find(str(info.get("monster_id", "goblin")))
	if monster == null:
		monster = MonsterRegistry.find("goblin")
	var level := int(info.get("level", monster.base_level))
	cls = GameState.get_class_data()
	skill = cls.skill

	var player := CombatRules.make_player_combatant(GameState.character, skill)
	var enemy := CombatRules.make_monster_combatant(monster, level)
	controller = BattleController.new()
	controller.setup(player, enemy)
	_shown_player_hp = player.health
	_shown_player_mana = player.mana
	_shown_enemy_hp = enemy.health

	var arena := Node3D.new()
	arena.name = "Arena"
	arena.set_script(BattleArena)
	add_child(arena)
	arena.call("build", monster.is_boss, str(GameState.pending_battle.get("arena", "forest")))

	_build_fighters()
	_build_camera()
	_vfx = BattleVFX.new()
	_vfx.name = "VFX"
	add_child(_vfx)
	_vfx.set_camera(_camera)
	_build_turn_ring()

	_ui = BattleUI.new()
	_ui.name = "BattleUI"
	add_child(_ui)
	_ui.build(player, cls, skill, enemy, monster)
	_ui.action_pressed.connect(_on_action_pressed)
	_ui.continue_pressed.connect(_on_continue_pressed)
	_ui.set_actions_enabled(false)

	GameState.fade_in(0.5)
	await get_tree().create_timer(0.7).timeout
	_play(controller.start())


func _process(delta: float) -> void:
	if _player_model:
		_player_model.call("animate", delta, _player_move)
	if _enemy_model:
		_enemy_model.call("animate", delta, _enemy_move)
	if _turn_ring and _turn_ring.visible:
		_turn_ring.rotation.y += delta * 0.8


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var keys := {KEY_1: "attack", KEY_2: "skill", KEY_3: "defend", KEY_4: "potion", KEY_5: "flee"}
		var key: int = (event as InputEventKey).keycode
		if keys.has(key):
			_on_action_pressed(keys[key])
			get_viewport().set_input_as_handled()


# -----------------------------------------------------------------------------
# Scene construction
# -----------------------------------------------------------------------------

func _build_fighters() -> void:
	_player_root = Node3D.new()
	_player_root.name = "Player"
	_player_root.position = PLAYER_HOME
	_player_root.rotation.y = deg_to_rad(68)
	add_child(_player_root)
	_player_model = Node3D.new()
	_player_model.set_script(CharacterModel)
	_player_root.add_child(_player_model)
	_player_model.call("apply_class", cls, true)
	_player_model.scale = Vector3.ONE * PLAYER_MODEL_SCALE

	_enemy_home = BOSS_HOME if monster.is_boss else ENEMY_HOME
	_enemy_root = Node3D.new()
	_enemy_root.name = "Enemy"
	_enemy_root.position = _enemy_home
	_enemy_root.rotation.y = deg_to_rad(-62 if monster.is_boss else -68)
	add_child(_enemy_root)
	_enemy_model = Node3D.new()
	_enemy_model.set_script(MonsterModel)
	_enemy_root.add_child(_enemy_model)
	_enemy_model.call("build", monster.model)
	if not monster.is_boss:
		_enemy_model.scale = Vector3.ONE * MONSTER_MODEL_SCALE


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "BattleCamera"
	add_child(_camera)
	if monster.is_boss:
		_camera.position = Vector3(0.5, 4.4, 10.6)
		_camera.look_at(Vector3(0.5, 1.15, 0), Vector3.UP)
	else:
		_camera.position = Vector3(0, 3.5, 8.4)
		_camera.look_at(Vector3(0, 0.75, 0), Vector3.UP)
	_camera.current = true
	_fit_camera()
	ScreenScale.layout_changed.connect(_fit_camera)


## Landscape: vertical field of view. Upright screens keep both fighters in
## view by fixing the horizontal field of view instead.
func _fit_camera() -> void:
	ScreenScale.fit_camera(_camera, 40.0, 56.0 if monster.is_boss else 52.0)


func _build_turn_ring() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 6
	_turn_ring = MeshInstance3D.new()
	_turn_ring.mesh = torus
	_turn_ring_mat = BattleVFX.glow_material(Color(1, 0.8, 0.3, 0.8))
	_turn_ring.material_override = _turn_ring_mat
	_turn_ring.scale = Vector3(1, 0.25, 1)
	_turn_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_turn_ring.visible = false
	add_child(_turn_ring)
	var tw := _turn_ring.create_tween().set_loops()
	tw.tween_property(_turn_ring_mat, "albedo_color:a", 0.35, 0.6)
	tw.tween_property(_turn_ring_mat, "albedo_color:a", 0.85, 0.6)


func _place_turn_ring(player_turn: bool) -> void:
	_turn_ring.visible = true
	var root := _player_root if player_turn else _enemy_root
	var radius := 0.85 if player_turn else (2.0 if monster.is_boss else 1.0)
	_turn_ring.position = Vector3(root.position.x, 0.07, root.position.z)
	_turn_ring.scale = Vector3(radius, 0.25, radius)
	var c := Color(1.0, 0.82, 0.3) if player_turn else Color(1.0, 0.35, 0.3)
	_turn_ring_mat.albedo_color = Color(c, _turn_ring_mat.albedo_color.a)


# -----------------------------------------------------------------------------
# Input
# -----------------------------------------------------------------------------

func _on_action_pressed(action: String) -> void:
	if _busy or _finished or not controller.is_player_turn():
		return
	var reason := controller.block_reason(action)
	if reason != "":
		_ui.show_toast(reason)
		return
	_ui.hide_banner()
	_play(controller.player_act(action))


func _on_continue_pressed() -> void:
	GameState.return_to_world()


# -----------------------------------------------------------------------------
# Event playback
# -----------------------------------------------------------------------------

func _play(events: Array) -> void:
	_busy = true
	_ui.set_actions_enabled(false)
	var next_turn := ""
	for ev: Dictionary in events:
		var type: String = ev["type"]
		if _attacker_out and not type in ["hit", "miss", "heal", "mana"]:
			await _return_attacker()
		match type:
			"message":
				_ui.add_log(ev["text"], COLOR_LOG_INFO)
				await _wait(0.3)
			"blocked":
				_ui.show_toast(ev["text"])
			"action":
				await _play_action(ev)
			"hit":
				await _play_hit(ev)
			"miss":
				await _play_miss(ev)
			"heal":
				_play_heal(ev)
				await _wait(0.35)
			"mana":
				_shown_player_mana = int(ev["remaining"])
				_refresh_player_bars()
			"defend":
				_ui.add_log(ev["text"], COLOR_LOG_PLAYER)
				_player_model.set("attack_pose", 0.0)
				if _shield == null:
					_shield = _vfx.shield(_player_root.position + Vector3(0, 1.05, 0), Color(0.45, 0.75, 1.0))
				_vfx.sparkles(_player_root.position + Vector3(0, 1.0, 0), Color(0.6, 0.85, 1.0), 14)
				await _wait(0.5)
			"charge":
				await _play_charge(ev)
			"turn":
				next_turn = ev["who"]
				if next_turn == "enemy":
					_ui.set_turn(false, monster.display_name)
					_place_turn_ring(false)
			"victory":
				await _play_victory()
				return
			"defeat":
				await _play_defeat()
				return
			"fled":
				await _play_flee()
				return
	if _attacker_out:
		await _return_attacker()
	# The shield lasts until the attack it protects against has landed.
	if _shield and not controller.player.defending:
		_vfx.clear_node(_shield)
		_shield = null
	_busy = false
	if next_turn == "player":
		_begin_player_turn()
	elif next_turn == "enemy":
		_begin_enemy_turn()


func _begin_player_turn() -> void:
	_ui.set_turn(true, monster.display_name)
	_place_turn_ring(true)
	var availability := {}
	for id: String in BattleUI.ACTIONS:
		availability[id] = controller.block_reason(id)
	_ui.set_actions_enabled(true, availability, skill, controller.player.potions)


func _begin_enemy_turn() -> void:
	_busy = true
	await _wait(ENEMY_TURN_DELAY)
	_play(controller.enemy_act())


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# -----------------------------------------------------------------------------
# Actions
# -----------------------------------------------------------------------------

func _is_melee_player() -> bool:
	return cls.weapon == CharacterClass.Weapon.GREATSWORD or cls.weapon == CharacterClass.Weapon.SWORD_AND_SHIELD


func _play_action(ev: Dictionary) -> void:
	_current_actor = ev["actor"]
	_current_effect = ev["effect"]
	_hit_index = 0
	var is_player := _current_actor == "player"
	_ui.add_log(ev["text"], COLOR_LOG_PLAYER if is_player else COLOR_LOG_ENEMY)
	if is_player:
		await _player_windup(ev)
	else:
		await _enemy_windup(ev)


func _player_windup(ev: Dictionary) -> void:
	var effect: String = ev["effect"]
	match effect:
		"potion":
			_vfx.potion(_player_root.position + Vector3(0, 1.5, 0.3))
			_ui.set_player_stats(_shown_player_hp, controller.player.max_health, _shown_player_mana,
				controller.player.max_mana, controller.player.potions)
			await _wait(0.45)
			return
		"attack", "power_strike":
			if _is_melee_player():
				if effect == "power_strike":
					_vfx.sparkles(_player_root.position + Vector3(0, 1.2, 0), Color(1.0, 0.6, 0.3), 18)
					_ui.show_toast(ev["name"] + "!")
				var target := _enemy_root.position + Vector3(-1.5 - (1.0 if monster.is_boss else 0.0), 0, 0.15)
				await _move_attacker(_player_root, target, 0.24, true)
				return
	# Ranged / magic: step forward and raise the weapon.
	if effect != "attack":
		_ui.show_toast(ev["name"] + "!")
	var glow := Color(1.0, 0.85, 0.5)
	match effect:
		"fireball": glow = Color(1.0, 0.5, 0.15)
		"precise_shot": glow = Color(0.6, 1.0, 0.7)
		"holy_light": glow = Color(1.0, 0.95, 0.6)
	if effect != "attack":
		_vfx.sparkles(_player_root.position + Vector3(0, 1.3, 0), glow, 20)
	await _move_attacker(_player_root, _player_root.position + Vector3(0.45, 0, 0), 0.18, false)
	var tw := create_tween()
	tw.tween_property(_player_model, "attack_pose", 1.0, 0.28 if effect != "precise_shot" else 0.5)
	await tw.finished


func _enemy_windup(ev: Dictionary) -> void:
	var style: String = ev["effect"]
	if _charge_aura:
		_vfx.clear_node(_charge_aura)
		_charge_aura = null
	match style:
		"roots":
			var tw := create_tween()
			tw.tween_property(_enemy_model, "attack_pose", 1.0, 0.35)
			await tw.finished
			return
		"wrath":
			_ui.show_toast(ev["name"] + "!")
			var tw2 := create_tween()
			tw2.tween_property(_enemy_model, "attack_pose", 1.0, 0.45).set_trans(Tween.TRANS_BACK)
			await tw2.finished
			return
	if style in ["heavy_slash", "heavy_bite"]:
		_ui.show_toast(ev["name"] + "!")
		_vfx.sparkles(_enemy_root.position + Vector3(0, 0.9, 0), Color(1.0, 0.4, 0.3), 16)
	var reach := 2.6 if monster.is_boss else 1.35
	var target := _player_root.position + Vector3(reach, 0, -0.1)
	await _move_attacker(_enemy_root, target, 0.2 if monster.model == MonsterModel.Model.WOLF else 0.26, true)


## Moves an attacker forward. With `windup` the attack pose rises on the way.
func _move_attacker(root: Node3D, target: Vector3, duration: float, windup: bool) -> void:
	_attacker_out = true
	var model := _player_model if root == _player_root else _enemy_model
	_set_move(root, 1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(root, "position", target, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if windup:
		tw.tween_property(model, "attack_pose", 1.0, duration)
	await tw.finished
	_set_move(root, 0.0)


func _return_attacker() -> void:
	_attacker_out = false
	var is_player := _current_actor == "player"
	var root := _player_root if is_player else _enemy_root
	var model := _player_model if is_player else _enemy_model
	var home := PLAYER_HOME if is_player else _enemy_home
	_set_move(root, 0.8)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(root, "position", home, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "attack_pose", 0.0, 0.2)
	await tw.finished
	_set_move(root, 0.0)


func _set_move(root: Node3D, value: float) -> void:
	if root == _player_root:
		_player_move = value
	else:
		_enemy_move = value


## The downswing of a melee attack (re-raises first for follow-up hits).
func _strike(model: Node3D) -> void:
	var tw := create_tween()
	if float(model.get("attack_pose")) < 0.5:
		tw.tween_property(model, "attack_pose", 1.0, 0.1)
	tw.tween_property(model, "attack_pose", 0.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished


## Delivers the current action to `target` ("player"/"enemy"): projectile,
## strike or spell. Returns once the moment of impact is reached.
func _deliver(target: String) -> void:
	var is_player := _current_actor == "player"
	var target_root := _player_root if target == "player" else _enemy_root
	var target_pos := target_root.position + Vector3(0, _height(target) * 0.55, 0)
	if is_player:
		match _current_effect:
			"fireball":
				_release_player()
				await _vfx.projectile(_hand_pos(), target_pos, "fireball", 0.42)
			"precise_shot":
				_release_player()
				await _vfx.projectile(_hand_pos(), target_pos, "arrow", 0.18)
			"holy_light":
				_vfx.pillar(Vector3(target_root.position.x, 0, target_root.position.z), Color(1.0, 0.9, 0.5))
				await _wait(0.18)
				_release_player()
			_:
				if _is_melee_player():
					await _strike(_player_model)
				else:
					_release_player()
					var kind := "arrow" if cls.weapon == CharacterClass.Weapon.BOW else "bolt"
					await _vfx.projectile(_hand_pos(), target_pos, kind, 0.22 if kind == "arrow" else 0.3)
	else:
		match _current_effect:
			"roots":
				_vfx.roots(Vector3(_player_root.position.x, 0, _player_root.position.z))
				await _wait(0.2)
				create_tween().tween_property(_enemy_model, "attack_pose", 0.0, 0.3)
			"wrath":
				var tw := create_tween()
				tw.tween_property(_enemy_model, "attack_pose", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				await tw.finished
				_vfx.ring(Vector3(_enemy_root.position.x, 0, _enemy_root.position.z), Color(0.55, 1.0, 0.45), 7.5, 0.55)
				_vfx.shake(1.0)
				await _wait(0.3)
			_:
				await _strike(_enemy_model)


func _release_player() -> void:
	create_tween().tween_property(_player_model, "attack_pose", 0.0, 0.15)


func _hand_pos() -> Vector3:
	return _player_root.position + Vector3(0.5, 1.45, 0.1)


func _height(target: String) -> float:
	if target == "player":
		return 1.8 * PLAYER_MODEL_SCALE
	return float(_enemy_model.call("get_height")) * _enemy_model.scale.y


# -----------------------------------------------------------------------------
# Results of an action
# -----------------------------------------------------------------------------

func _play_hit(ev: Dictionary) -> void:
	var target: String = ev["target"]
	await _deliver(target)
	_hit_index += 1
	var on_player := target == "player"
	var root := _player_root if on_player else _enemy_root
	var model := _player_model if on_player else _enemy_model
	var top := root.position + Vector3(0, _height(target) + 0.1, 0)
	var mid := root.position + Vector3(0, _height(target) * 0.55, 0)
	var crit: bool = ev["crit"]
	var amount := int(ev["amount"])

	# Impact effect for the action.
	var heavy := crit
	match _current_effect:
		"fireball":
			_vfx.explosion(mid)
			heavy = true
		"precise_shot":
			_vfx.burst(mid, Color(0.7, 1.0, 0.75), 20, 3.5)
			_vfx.ring(Vector3(root.position.x, 0, root.position.z), Color(0.6, 1.0, 0.7), 1.6, 0.35)
		"holy_light":
			_vfx.burst(mid, Color(1.0, 0.95, 0.6), 24, 3.0)
		"power_strike":
			_vfx.slash(mid, Color(1.0, 0.75, 0.4), 1, 1.8, 40.0)
			_vfx.ring(Vector3(root.position.x, 0, root.position.z), Color(1.0, 0.7, 0.35), 2.4, 0.4)
			heavy = true
		"claws":
			_vfx.slash(mid, Color(1.0, 0.85, 0.85), 3, 0.9, 25.0)
		"bite", "heavy_bite":
			_vfx.slash(mid, Color(1.0, 0.6, 0.6), 2, 0.6, 90.0)
			heavy = heavy or _current_effect == "heavy_bite"
		"heavy_slash":
			_vfx.slash(mid, Color(1.0, 0.8, 0.6), 1, 1.6, -40.0)
			heavy = true
		"wrath", "roots":
			_vfx.burst(mid, Color(0.6, 0.9, 0.4), 18, 3.0)
			heavy = heavy or _current_effect == "wrath"
		_:
			_vfx.slash(mid, Color(1, 1, 1), 1, 1.2, 35.0 if _current_actor == "player" else -35.0)
	_vfx.burst(mid, Color(1.0, 0.9, 0.7), 10 if not crit else 22, 2.5)

	var color := COLOR_PLAYER_DAMAGE if on_player else COLOR_ENEMY_DAMAGE
	if crit:
		color = COLOR_CRIT
	_vfx.damage_number(top, str(amount), color, crit, "KRITISK!" if crit else "")
	_vfx.flash(model, Color(1.0, 0.35, 0.3) if on_player else Color(1, 1, 1))
	_vfx.shake(0.9 if crit else (0.55 if heavy else 0.22))
	if crit:
		_ui.add_log("Kritisk treff!", COLOR_CRIT)

	# Knock the target back a little.
	var push := Vector3(-0.35 if on_player else 0.35, 0, 0) * (1.6 if heavy else 1.0)
	if monster.is_boss and not on_player:
		push *= 0.4
	var tw := create_tween()
	tw.tween_property(root, "position", root.position + push, 0.07)
	tw.tween_property(root, "position", root.position, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if on_player:
		_shown_player_hp = int(ev["remaining"])
		_refresh_player_bars()
	else:
		_shown_enemy_hp = int(ev["remaining"])
		_ui.set_enemy_health(_shown_enemy_hp, controller.enemy.max_health)
	await _wait(0.45 if not crit else 0.6)


func _play_miss(ev: Dictionary) -> void:
	var target: String = ev["target"]
	await _deliver(target)
	_hit_index += 1
	var root := _player_root if target == "player" else _enemy_root
	_vfx.damage_number(root.position + Vector3(0, _height(target) + 0.1, 0), "Bom!", COLOR_MISS)
	_ui.add_log(ev["text"], COLOR_MISS)
	var tw := create_tween()
	tw.tween_property(root, "position", root.position + Vector3(0, 0, -0.5), 0.1)
	tw.tween_property(root, "position", root.position, 0.25)
	await _wait(0.4)


func _play_heal(ev: Dictionary) -> void:
	var target: String = ev["target"]
	var root := _player_root if target == "player" else _enemy_root
	var amount := int(ev["amount"])
	_vfx.damage_number(root.position + Vector3(0, _height(target) + 0.1, 0), "+%d" % amount, COLOR_HEAL)
	_vfx.sparkles(root.position + Vector3(0, 0.9, 0), COLOR_HEAL, 22)
	if target == "player":
		_shown_player_hp = int(ev["remaining"])
		_refresh_player_bars()
		_ui.add_log("%s får tilbake %d helse." % [controller.player.display_name, amount], COLOR_HEAL)
	else:
		_shown_enemy_hp = int(ev["remaining"])
		_ui.set_enemy_health(_shown_enemy_hp, controller.enemy.max_health)
		_ui.add_log("%s henter seg inn igjen (+%d helse)." % [monster.display_name, amount], COLOR_LOG_ENEMY)


func _play_charge(ev: Dictionary) -> void:
	_ui.add_log(ev["text"], Color("ff8a5a"))
	_ui.show_toast(ev["text"])
	var radius := 1.8 if monster.is_boss else 0.9
	_charge_aura = _vfx.aura(Vector3(_enemy_root.position.x, 0.05, _enemy_root.position.z), Color(1.0, 0.45, 0.2), radius)
	var tw := create_tween()
	tw.tween_property(_enemy_model, "attack_pose", 0.6, 0.4)
	tw.tween_property(_enemy_model, "attack_pose", 0.0, 0.4)
	_vfx.shake(0.3)
	await _wait(0.9)


func _refresh_player_bars() -> void:
	_ui.set_player_stats(_shown_player_hp, controller.player.max_health, _shown_player_mana,
		controller.player.max_mana, controller.player.potions)


# -----------------------------------------------------------------------------
# End of battle
# -----------------------------------------------------------------------------

func _play_victory() -> void:
	_finished = true
	_turn_ring.visible = false
	_ui.hide_banner()
	if _charge_aura:
		_vfx.clear_node(_charge_aura)
	# The monster collapses and sinks into the ground.
	var h := _height("enemy")
	_vfx.flash(_enemy_model, Color(1, 1, 1), 0.6)
	_vfx.burst(_enemy_root.position + Vector3(0, h * 0.5, 0), Color(1.0, 0.95, 0.75), 40 if monster.is_boss else 26, 4.0, 0.16)
	if monster.is_boss:
		_vfx.ring(Vector3(_enemy_root.position.x, 0, _enemy_root.position.z), Color(0.7, 1.0, 0.5), 5.0, 0.8)
		_vfx.shake(1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_enemy_root, "rotation:z", deg_to_rad(-25), 0.6)
	tw.tween_property(_enemy_root, "position:y", -h * 1.1, 1.1).set_delay(0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(0.6)
	# The hero celebrates.
	var cheer := create_tween()
	cheer.tween_property(_player_model, "attack_pose", 1.0, 0.25)
	cheer.tween_property(_player_root, "position:y", 0.25, 0.15)
	cheer.tween_property(_player_root, "position:y", 0.0, 0.15)
	_vfx.sparkles(_player_root.position + Vector3(0, 1.2, 0), Color(1.0, 0.85, 0.4), 30)
	await _wait(0.6)
	var p := controller.player
	var report := GameState.finish_battle("victory", p.health, p.mana, p.potions, controller.rewards)
	_ui.add_log("Du fikk %d XP." % report["xp"], Color("ffd84a"))
	var c: RefCounted = GameState.character
	_ui.set_player_stats(c.health, c.max_health, c.mana, c.max_mana, c.potions)
	_ui.set_player_level(c.level)
	if int(report["levels_gained"]) > 0:
		_vfx.pillar(Vector3(_player_root.position.x, 0, _player_root.position.z), Color(0.5, 1.0, 0.7), 7.0)
	_ui.show_victory(report, monster.display_name, GameState.character)


func _play_defeat() -> void:
	_finished = true
	_turn_ring.visible = false
	_ui.hide_banner()
	if _shield:
		_vfx.clear_node(_shield)
		_shield = null
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_player_root, "rotation:x", -1.35, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_player_root, "position:y", 0.12, 0.7)
	await _wait(1.0)
	var p := controller.player
	GameState.finish_battle("defeat", 0, p.mana, p.potions)
	_ui.show_defeat()


func _play_flee() -> void:
	_finished = true
	_turn_ring.visible = false
	_ui.hide_banner()
	_player_root.rotation.y = deg_to_rad(-90)
	_player_move = 1.0
	var tw := create_tween()
	tw.tween_property(_player_root, "position", PLAYER_HOME + Vector3(-6, 0, 0), 0.8)
	await tw.finished
	var p := controller.player
	GameState.finish_battle("fled", p.health, p.mana, p.potions)
	GameState.return_to_world()
