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
const BattleArena := preload("res://scripts/battle/arena_north.gd")
const SkillChoicePanel := preload("res://scripts/ui/skill_choice_panel.gd")
const CharacterModel := preload("res://scripts/characters/character_model.gd")
const MonsterModel := preload("res://scripts/monsters/creature_model.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")
const CharacterClass := preload("res://scripts/data/character_class.gd")
const StatusEffects := preload("res://scripts/battle/status_effects.gd")
const Combatant := preload("res://scripts/battle/combatant.gd")
const PropFactory := preload("res://scripts/world/prop_factory.gd")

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
## Monster attack styles of phase 6 (monster_action.gd `style`):
##   kind "ranged" (projectile from the monster), "slam" (ground shock),
##   "sky" (struck from above), "breath" (a stream of shards).
const MONSTER_FX := {
	"spell": {"kind": "ranged", "projectile": "bolt", "color": Color(0.55, 1.0, 0.6)},
	"shadow": {"kind": "ranged", "projectile": "fireball", "color": Color(0.62, 0.38, 1.0)},
	"frost": {"kind": "ranged", "projectile": "bolt", "color": Color(0.6, 0.9, 1.0)},
	"arrow": {"kind": "ranged", "projectile": "arrow", "color": Color(0.65, 1.0, 0.7)},
	"rock": {"kind": "ranged", "projectile": "fireball", "color": Color(0.62, 0.55, 0.48)},
	"breath": {"kind": "breath", "projectile": "bolt", "color": Color(0.75, 0.95, 1.0)},
	"smite": {"kind": "sky", "color": Color(1.0, 0.85, 0.45)},
	"slam": {"kind": "slam", "color": Color(0.85, 0.72, 0.55)},
}
## Element colours for the spell styles (monster_action.gd `element`).
const ELEMENT_COLORS := {
	"frost": Color(0.6, 0.9, 1.0),
	"gift": Color(0.55, 1.0, 0.35),
	"natur": Color(0.55, 1.0, 0.5),
	"arkan": Color(0.5, 0.75, 1.0),
	"ild": Color(1.0, 0.5, 0.15),
}

## Look of each attack effect (skill_data.gd `effect`), see _fx().
const SKILL_FX := {
	# Kriger
	"power_strike": {"kind": "melee", "color": Color(1.0, 0.65, 0.35), "impact": "heavy_slash"},
	"double_strike": {"kind": "melee", "color": Color(1.0, 1.0, 1.0), "impact": "slash"},
	"armor_break": {"kind": "melee", "color": Color(0.7, 0.85, 1.0), "impact": "shatter"},
	"stun_strike": {"kind": "melee", "color": Color(1.0, 0.9, 0.4), "impact": "heavy_slash"},
	"whirlwind": {"kind": "melee", "color": Color(0.85, 0.95, 1.0), "impact": "whirl"},
	"guard_strike": {"kind": "melee", "color": Color(0.5, 0.8, 1.0), "impact": "slash"},
	"earthquake": {"kind": "ground", "color": Color(0.95, 0.65, 0.3), "impact": "quake"},
	# Magiker
	"fireball": {"kind": "projectile", "projectile": "fireball", "color": Color(1.0, 0.5, 0.15), "impact": "explosion"},
	"spark": {"kind": "projectile", "projectile": "bolt", "color": Color(1.0, 0.95, 0.5), "impact": "burst"},
	"frost": {"kind": "projectile", "projectile": "bolt", "color": Color(0.6, 0.9, 1.0), "impact": "ice"},
	"lightning": {"kind": "sky", "color": Color(0.75, 0.75, 1.0), "impact": "big"},
	"drain": {"kind": "projectile", "projectile": "holy", "color": Color(0.75, 0.4, 1.0), "impact": "drain"},
	"ice_storm": {"kind": "projectile", "projectile": "bolt", "color": Color(0.7, 0.95, 1.0), "impact": "ice", "from_sky": true},
	"meteor": {"kind": "meteor", "color": Color(1.0, 0.45, 0.1), "impact": "explosion"},
	# Jeger
	"precise_shot": {"kind": "projectile", "projectile": "arrow", "color": Color(0.7, 1.0, 0.75), "impact": "ring"},
	"quick_shot": {"kind": "projectile", "projectile": "arrow", "color": Color(0.85, 1.0, 0.85), "impact": "burst"},
	"snare_shot": {"kind": "projectile", "projectile": "arrow", "color": Color(1.0, 0.9, 0.4), "impact": "quake"},
	"pierce_shot": {"kind": "projectile", "projectile": "arrow", "color": Color(0.75, 0.85, 1.0), "impact": "shatter"},
	"volley": {"kind": "projectile", "projectile": "arrow", "color": Color(0.8, 1.0, 0.7), "impact": "burst", "from_sky": true},
	"cover_shot": {"kind": "projectile", "projectile": "arrow", "color": Color(0.5, 0.8, 1.0), "impact": "burst"},
	"dragon_arrow": {"kind": "projectile", "projectile": "fireball", "color": Color(1.0, 0.3, 0.1), "impact": "explosion"},
	# Paladin
	"holy_light": {"kind": "sky", "color": Color(1.0, 0.9, 0.5), "impact": "burst"},
	"shield_bash": {"kind": "melee", "color": Color(1.0, 0.9, 0.4), "impact": "ring"},
	"smite": {"kind": "melee", "color": Color(1.0, 0.85, 0.45), "impact": "heavy_slash"},
	"guard_smite": {"kind": "melee", "color": Color(0.6, 0.85, 1.0), "impact": "slash"},
	"judgement": {"kind": "sky", "color": Color(1.0, 1.0, 0.9), "impact": "big"},
	"healing_light": {"kind": "sky", "color": Color(0.55, 1.0, 0.6), "impact": "burst"},
	"divine_wrath": {"kind": "sky", "color": Color(1.0, 0.8, 0.3), "impact": "big"},
}

## Phase 11: the hero's move for each attack (character_model.gd ATTACK_POSES).
const SKILL_STYLE := {
	"power_strike": "overhead", "double_strike": "slash", "armor_break": "thrust", "stun_strike": "overhead",
	"whirlwind": "spin", "guard_strike": "thrust", "earthquake": "overhead",
	"fireball": "cast", "spark": "flick", "frost": "cast", "lightning": "sky", "drain": "cast",
	"ice_storm": "sky", "meteor": "sky",
	"precise_shot": "draw", "quick_shot": "draw", "snare_shot": "draw", "pierce_shot": "draw",
	"volley": "sky_draw", "cover_shot": "draw", "dragon_arrow": "draw",
	"holy_light": "raise", "shield_bash": "bash", "smite": "overhead", "guard_smite": "thrust",
	"judgement": "raise", "healing_light": "raise", "divine_wrath": "raise",
}
## Attacks where the hero leaps and lands with the blow.
const LEAP_SKILLS := ["power_strike", "earthquake", "smite"]

## The hero's equipped attacks (skill_data.gd).
var skills: Array = []
## Phase 11: plain attacks cycle through the weapon's moves.
var _attack_count := 0
var _settle_tween: Tween
var _cast_circle: Node3D

## Where the enemies stand, by group size (x: right of the hero, z: towards
## the camera). The leader (index 0) takes the first place.
const FORMATIONS := {
	1: [Vector3(2.5, 0, 0.0)],
	2: [Vector3(2.0, 0, 0.55), Vector3(3.2, 0, -1.0)],
	3: [Vector3(1.8, 0, 0.6), Vector3(2.8, 0, -1.3), Vector3(3.8, 0, 0.2)],
	4: [Vector3(1.6, 0, 0.75), Vector3(2.6, 0, -1.3), Vector3(3.6, 0, 0.45), Vector3(4.5, 0, -1.5)],
	5: [Vector3(1.4, 0, 0.8), Vector3(2.3, 0, -1.35), Vector3(3.3, 0, 0.55), Vector3(4.3, 0, -1.55), Vector3(5.1, 0, 0.35)],
}

var _ui: BattleUI
var _vfx: BattleVFX
var _camera: Camera3D
var _player_root: Node3D
var _player_model: Node3D
## One per enemy (same order as controller.enemies).
var _enemy_roots: Array[Node3D] = []
var _enemy_models: Array[Node3D] = []
var _enemy_homes: Array[Vector3] = []
var _enemy_moves: Array[float] = []
var _enemy_bars: Array[Node3D] = []
var _shown_enemy_hp: Array[int] = []
var _down: Dictionary = {}
var _turn_ring: MeshInstance3D
var _turn_ring_mat: StandardMaterial3D
var _target_marker: Node3D
var _shield: Node3D
## Per enemy: its charge aura and its boss shield bubble.
var _charge_auras: Dictionary = {}
var _enemy_shields: Dictionary = {}
var _helper: Node3D
## True when a shield hit already played the strike for the next "hit".
var _skip_deliver := false

var _busy := false
## Phase 9.5: the attack chosen first, waiting for the player to pick an enemy.
var _aim_action := ""
var _finished := false
var _player_move := 0.0
## What is on screen (bars follow the events, not the controller's final state).
var _shown_player_hp := 0
var _shown_player_mana := 0
## Playback of the current action.
var _current_actor := ""
var _actor_index := 0
var _current_effect := ""
var _current_area := false
var _delivered: Dictionary = {}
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
	skills = GameState.character.get_equipped_skills()

	var player := CombatRules.make_player_combatant(GameState.character, skills)
	var foes: Array = [CombatRules.make_monster_combatant(monster, level)]
	if bool(info.get("elite", false)):
		CombatRules.make_elite(foes[0])
	# Phase 9.5: companions fight alongside the leader ([[monster id, level(, elite)], ...]).
	for g: Variant in info.get("group", []):
		if foes.size() >= 5:
			break
		var gm: Resource = MonsterRegistry.find(str(g[0])) if g is Array else null
		if gm != null:
			var foe := CombatRules.make_monster_combatant(gm, int(g[1]))
			if (g as Array).size() > 2 and bool(g[2]):
				CombatRules.make_elite(foe)
			foes.append(foe)
	controller = BattleController.new()
	controller.character = GameState.character
	controller.setup(player, foes)
	_shown_player_hp = player.health
	_shown_player_mana = player.mana
	for e in foes:
		_shown_enemy_hp.append(e.health)

	var arena := Node3D.new()
	arena.name = "Arena"
	arena.set_script(BattleArena)
	add_child(arena)
	arena.call("build", monster.is_boss, str(GameState.pending_battle.get("arena", "forest")))
	# Phase 11: one faceted, wind-swayed mesh for the backdrop (fewer draw calls).
	PropFactory.merge_static_meshes(arena)

	_build_fighters()
	_build_camera()
	_vfx = BattleVFX.new()
	_vfx.name = "VFX"
	add_child(_vfx)
	_vfx.set_camera(_camera)
	_build_turn_ring()
	_build_target_marker()

	_ui = BattleUI.new()
	_ui.name = "BattleUI"
	add_child(_ui)
	_ui.build(player, cls, skills, foes)
	_ui.action_pressed.connect(_on_action_pressed)
	_ui.continue_pressed.connect(_on_continue_pressed)
	_ui.target_pressed.connect(_choose_target)
	_ui.aim_cancelled.connect(_cancel_aim)
	_ui.set_actions_enabled(false)
	_ui.set_target(-1)

	GameState.fade_in(0.5)
	var hero: RefCounted = GameState.character
	if hero != null and hero.has_method("buff_texts"):
		for t: String in hero.buff_texts():
			_ui.add_log("Eliksir: " + t, Color("ffb070"))
	await get_tree().create_timer(0.7).timeout
	_play(controller.start())


func _group() -> bool:
	return controller.enemies.size() > 1


func _process(delta: float) -> void:
	if _player_model:
		_player_model.call("animate", delta, _player_move)
	for i in _enemy_models.size():
		if not _down.has(i):
			_enemy_models[i].call("animate", delta, _enemy_moves[i])
	if _helper:
		_helper.call("animate", delta, 0.0)
	if _turn_ring and _turn_ring.visible:
		_turn_ring.rotation.y += delta * 0.8
	if _camera:
		var basis := _camera.global_transform.basis
		for bar in _enemy_bars:
			bar.global_transform.basis = basis
	if _target_marker and _target_marker.visible:
		var t := Time.get_ticks_msec() * 0.001
		_target_marker.get_child(0).position.y = 0.12 * sin(t * 4.0)
		_target_marker.rotation.y += delta * 1.5


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		# While choosing a target: Tab / arrows / Q-E move between the
		# enemies, Enter / Space strike the marked one, Esc cancels.
		if _aim_action != "":
			if key in [KEY_TAB, KEY_RIGHT, KEY_LEFT, KEY_E, KEY_Q, KEY_UP, KEY_DOWN]:
				var back := key in [KEY_LEFT, KEY_Q, KEY_UP] or (key == KEY_TAB and (event as InputEventKey).shift_pressed)
				controller.cycle_target(-1 if back else 1)
				_ui.set_target(controller.target)
				_place_target_marker()
				get_viewport().set_input_as_handled()
				return
			if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				_choose_target(controller.target)
				get_viewport().set_input_as_handled()
				return
			if key == KEY_ESCAPE:
				_cancel_aim()
				get_viewport().set_input_as_handled()
				return
		# Keys 1-4: the attacks, 5 Forsvar, 6 Helsedrikk, 7 Manadrikk, 8 Flykt.
		var index: int = key - KEY_1
		if _ui and index >= 0 and index < _ui.actions.size():
			_on_action_pressed(_ui.actions[index])
			get_viewport().set_input_as_handled()
	# Tap / click on a monster: strike it with the chosen attack.
	var tap_pos: Variant = null
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tap_pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		tap_pos = event.position
	if tap_pos != null and _group() and not _finished:
		var picked := _enemy_at(tap_pos)
		if picked >= 0:
			_choose_target(picked)
			get_viewport().set_input_as_handled()


## The living enemy under a screen point (-1 = none).
func _enemy_at(screen_pos: Vector2) -> int:
	var best := -1
	var best_d := 1e9
	for i in _enemy_roots.size():
		if _down.has(i) or _camera.is_position_behind(_enemy_roots[i].global_position):
			continue
		var h := _height_of(i)
		var a := _camera.unproject_position(_enemy_roots[i].global_position)
		var b := _camera.unproject_position(_enemy_roots[i].global_position + Vector3(0, h, 0))
		var mid := (a + b) * 0.5
		var reach := maxf(50.0, (a - b).length() * 0.65)
		var d := screen_pos.distance_to(mid)
		if d < reach and d < best_d:
			best = i
			best_d = d
	return best


## An enemy was picked (card, model or keyboard). It is struck with the
## attack chosen first; without one the player is told to choose an attack.
func _choose_target(index: int) -> void:
	if _finished or _busy or not controller.is_player_turn():
		return
	if _aim_action == "":
		_ui.show_toast("Velg et angrep først, så fienden.")
		return
	if not controller.select_target(index):
		return
	var action := _aim_action
	_end_aim()
	_fire(action)


## Step two of an attack in a group fight: the attack is chosen, now the
## player picks which enemy it hits.
func _start_aim(action: String) -> void:
	_aim_action = action
	controller._fix_target()
	var skill: Resource = controller.skill_for(action)
	var living: Array = []
	for e in controller.living_enemies():
		living.append(e.index)
	_ui.set_target(controller.target)
	_ui.set_aiming(action, str(skill.display_name) if skill != null else "Angrep", living)
	_place_target_marker()


func _end_aim() -> void:
	_aim_action = ""
	_ui.set_aiming("")
	_ui.set_target(-1)
	_target_marker.visible = false


func _cancel_aim() -> void:
	if _aim_action == "":
		return
	_end_aim()
	_begin_player_turn()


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
	_player_model.call("apply_class", preload("res://scripts/characters/gear_look.gd").look_for(GameState.character), true)
	_player_model.scale = Vector3.ONE * PLAYER_MODEL_SCALE

	var n := controller.enemies.size()
	var slots: Array = FORMATIONS[clampi(n, 1, 5)]
	for i in n:
		var m: Resource = controller.enemies[i].source
		var home: Vector3 = slots[i]
		if n == 1 and m.is_boss:
			home = BOSS_HOME
		elif m.is_boss:
			home += Vector3(0.6, 0, -0.5)
		var root := Node3D.new()
		root.name = "Enemy%d" % i
		root.position = home
		root.rotation.y = deg_to_rad(-62 if m.is_boss else -68)
		add_child(root)
		var model := Node3D.new()
		model.set_script(MonsterModel)
		root.add_child(model)
		model.call("build_monster", m)
		var scale := MONSTER_MODEL_SCALE if n <= 2 else 1.15
		if not m.is_boss:
			model.scale = Vector3.ONE * scale
		if controller.enemies[i].elite:
			model.scale *= 1.12
		# Big monsters (trolls, golems, giants) are shrunk to fit the screen.
		var limit := (4.3 if m.is_boss else 2.9) * (1.0 if n <= 2 else 0.85)
		var tall := float(model.call("get_height")) * model.scale.y
		if tall > limit:
			model.scale *= limit / tall
		_enemy_roots.append(root)
		_enemy_models.append(model)
		_enemy_homes.append(home)
		_enemy_moves.append(0.0)
		if n > 1:
			_enemy_bars.append(_make_bar(root, float(model.call("get_height")) * model.scale.y + 0.35))


## A small health bar floating over a monster in a group fight.
func _make_bar(root: Node3D, height: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = Vector3(0, height, 0)
	root.add_child(holder)
	for k in 2:
		var quad := QuadMesh.new()
		quad.size = Vector2(1.0, 0.12) if k == 0 else Vector2(0.94, 0.07)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.no_depth_test = true
		mat.render_priority = 10 + k
		mat.albedo_color = Color(0.08, 0.05, 0.04, 0.85) if k == 0 else Color("e0473a")
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "Back" if k == 0 else "Fill"
		holder.add_child(mi)
	return holder


func _update_bar(index: int) -> void:
	if index >= _enemy_bars.size():
		return
	var e: RefCounted = controller.enemies[index]
	var ratio := clampf(float(_shown_enemy_hp[index]) / float(maxi(1, e.max_health)), 0.0, 1.0)
	var fill: MeshInstance3D = _enemy_bars[index].get_node("Fill")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(fill, "scale:x", maxf(0.001, ratio), 0.35)
	tw.tween_property(fill, "position:x", -0.47 * (1.0 - ratio), 0.35)
	if ratio <= 0.0:
		_enemy_bars[index].visible = false


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "BattleCamera"
	add_child(_camera)
	# Phase 12: a lower camera, so the landscape behind the fighters shows. The
	# aim point keeps their feet above the log and the buttons.
	var n := controller.enemies.size()
	if n >= 3:
		var far_x: float = (FORMATIONS[clampi(n, 1, 5)] as Array)[-1].x
		var cx := (PLAYER_HOME.x + far_x) * 0.5 + 0.45
		_camera.position = Vector3(cx, 3.5 + 0.25 * (n - 3), 10.9 + 0.8 * (n - 3))
		_camera.look_at(Vector3(cx, 0.95, 0), Vector3.UP)
	elif n == 2:
		_camera.position = Vector3(0.35, 2.95, 9.5)
		_camera.look_at(Vector3(0.35, 0.95, 0), Vector3.UP)
	elif monster.is_boss:
		_camera.position = Vector3(0.5, 3.1, 11.0)
		_camera.look_at(Vector3(0.5, 1.4, 0), Vector3.UP)
	else:
		_camera.position = Vector3(0, 2.6, 8.6)
		_camera.look_at(Vector3(0, 0.95, 0), Vector3.UP)
	_camera.current = true
	_fit_camera()
	ScreenScale.layout_changed.connect(_fit_camera)


## Landscape: vertical field of view. Upright screens keep the fighters in
## view by fixing the horizontal field of view instead.
func _fit_camera() -> void:
	var n := controller.enemies.size()
	ScreenScale.fit_camera(_camera, 40.0, 56.0 if monster.is_boss or n >= 2 else 52.0)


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


## The gold arrow over the chosen target (group fights, on the hero's turn).
func _build_target_marker() -> void:
	_target_marker = Node3D.new()
	_target_marker.name = "TargetMarker"
	_target_marker.visible = false
	add_child(_target_marker)
	var arrow := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.22
	cone.bottom_radius = 0.0
	cone.height = 0.38
	cone.radial_segments = 4
	arrow.mesh = cone
	var mat := BattleVFX.glow_material(Color(1.0, 0.82, 0.25, 0.95))
	mat.no_depth_test = true
	arrow.material_override = mat
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_target_marker.add_child(arrow)


func _place_target_marker() -> void:
	if _aim_action == "" or not _group() or _finished or not controller.is_player_turn() or _busy:
		_target_marker.visible = false
		return
	var i := controller.target
	if i < 0 or i >= _enemy_roots.size() or _down.has(i):
		_target_marker.visible = false
		return
	_target_marker.visible = true
	_target_marker.position = _enemy_roots[i].position + Vector3(0, _height_of(i) + 0.85, 0)


func _place_turn_ring(player_turn: bool, index: int = 0) -> void:
	_turn_ring.visible = true
	var root := _player_root if player_turn else _eroot(index)
	var boss: bool = not player_turn and _emonster(index).is_boss
	var radius := 0.85 if player_turn else (2.0 if boss else 1.0)
	_turn_ring.position = Vector3(root.position.x, 0.07, root.position.z)
	_turn_ring.scale = Vector3(radius, 0.25, radius)
	var c := Color(1.0, 0.82, 0.3) if player_turn else Color(1.0, 0.35, 0.3)
	_turn_ring_mat.albedo_color = Color(c, _turn_ring_mat.albedo_color.a)


func _eroot(i: int) -> Node3D:
	return _enemy_roots[clampi(i, 0, _enemy_roots.size() - 1)]


func _emodel(i: int) -> Node3D:
	return _enemy_models[clampi(i, 0, _enemy_models.size() - 1)]


func _emonster(i: int) -> Resource:
	return controller.enemies[clampi(i, 0, controller.enemies.size() - 1)].source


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
	if _aim_action != "":
		# The same attack again (key or button): strike the marked enemy.
		if action == _aim_action:
			_choose_target(controller.target)
			return
		_end_aim()
	# Attacks on one enemy in a group fight: choose the enemy next.
	if controller.needs_target(action):
		_start_aim(action)
		return
	_fire(action)


func _fire(action: String) -> void:
	_ui.hide_banner()
	_target_marker.visible = false
	_play(controller.player_act(action, controller.target))


func _on_continue_pressed() -> void:
	# New attacks with all four slots full: choose before leaving.
	if GameState.character and not GameState.character.pending_skills.is_empty():
		var panel := CanvasLayer.new()
		panel.set_script(SkillChoicePanel)
		add_child(panel)
		panel.call("open_pending", GameState.character)
		await panel.closed
	GameState.return_to_world()


# -----------------------------------------------------------------------------
# Event playback
# -----------------------------------------------------------------------------

func _play(events: Array) -> void:
	_busy = true
	_ui.set_actions_enabled(false)
	var next_turn := ""
	var next_index := 0
	for ev: Dictionary in events:
		var type: String = ev["type"]
		var idx := int(ev.get("index", 0))
		if _attacker_out and not type in ["hit", "miss", "heal", "mana", "down", "shield_hit", "shield_down"]:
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
			"down":
				_play_down(idx, str(ev.get("text", "")))
				await _wait(0.25)
			"heal":
				_play_heal(ev)
				await _wait(0.35)
			"mana":
				_shown_player_mana = int(ev["remaining"])
				_refresh_player_bars()
				if int(ev.get("absorbed", 0)) > 0:
					_vfx.damage_number(_player_root.position + Vector3(0.9, 1.3, 0), "-%d" % int(ev["absorbed"]),
						Color(0.45, 0.7, 1.0), false, "MANASKJOLD")
			"defend":
				_ui.add_log(ev["text"], COLOR_LOG_PLAYER)
				_player_model.set("attack_pose", 0.0)
				if _shield == null:
					_shield = _vfx.shield(_player_root.position + Vector3(0, 1.05, 0), Color(0.45, 0.75, 1.0))
				_vfx.sparkles(_player_root.position + Vector3(0, 1.0, 0), Color(0.6, 0.85, 1.0), 14)
				await _wait(0.5)
			"charge":
				await _play_charge(ev)
			"stun":
				_play_stun(ev)
				await _wait(0.45)
			"stunned":
				_ui.add_log(ev["text"], Color("ffe27a"))
				_ui.show_toast(ev["text"])
				_vfx.sparkles(_eroot(idx).position + Vector3(0, _height_of(idx) + 0.2, 0), Color(1.0, 0.9, 0.4), 18)
				_clear_charge(idx)
				await _wait(0.8)
			"status", "status_tick", "status_end":
				await _play_status(ev)
			"phase":
				await _play_phase(ev)
			"shield_up":
				_ui.add_log(ev["text"], Color("b9a8ff"))
				if not _enemy_shields.has(idx):
					_enemy_shields[idx] = _vfx.shield(_eroot(idx).position + Vector3(0, _height_of(idx) * 0.5, 0),
						Color(0.65, 0.45, 1.0), maxf(1.3, _height_of(idx) * 0.6))
				_vfx.sparkles(_eroot(idx).position + Vector3(0, _height_of(idx) * 0.6, 0), Color(0.75, 0.6, 1.0), 24)
				await _wait(0.6)
			"shield_hit":
				await _deliver("enemy", idx)
				_skip_deliver = true
				var top := _eroot(idx).position + Vector3(0, _height_of(idx) + 0.1, 0)
				_vfx.damage_number(top, "-%d" % int(ev["absorbed"]), Color(0.7, 0.6, 1.0), false, "SKJOLD")
				_vfx.sparkles(_eroot(idx).position + Vector3(0, _height_of(idx) * 0.55, 0), Color(0.75, 0.6, 1.0), 10)
				await _wait(0.35)
			"shield_down":
				_ui.add_log(ev["text"], Color("b9a8ff"))
				if _enemy_shields.has(idx):
					_vfx.clear_node(_enemy_shields[idx])
					_enemy_shields.erase(idx)
				_vfx.burst(_eroot(idx).position + Vector3(0, _height_of(idx) * 0.55, 0), Color(0.7, 0.55, 1.0), 26, 4.0)
				await _wait(0.4)
			"summon":
				_ui.add_log(ev["text"], COLOR_LOG_ENEMY)
				_ui.show_toast(ev["text"])
				_spawn_helper(str(ev["name"]), idx)
				await _wait(0.7)
			"summon_attack":
				_ui.add_log(ev["text"], COLOR_LOG_ENEMY)
				_current_actor = "enemy"
				_actor_index = idx
				_current_effect = "slash"
				await _helper_lunge()
			"summon_gone":
				_ui.add_log(ev["text"], COLOR_LOG_INFO)
				if _helper:
					var h := _helper
					_helper = null
					var tw := create_tween()
					tw.tween_property(h, "position", h.position + Vector3(3.0, 0, -3.0), 0.5)
					tw.tween_callback(h.queue_free)
				await _wait(0.3)
			"turn":
				next_turn = ev["who"]
				next_index = idx
				if next_turn == "enemy":
					_ui.set_turn(false, controller.enemies[idx].display_name)
					_place_turn_ring(false, idx)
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
	# The shield lasts until the attacks it protects against have landed.
	if _shield and not controller.player.defending:
		_vfx.clear_node(_shield)
		_shield = null
	_busy = false
	if next_turn == "player":
		_begin_player_turn()
	elif next_turn == "enemy":
		_begin_enemy_turn()


func _begin_player_turn() -> void:
	_ui.set_turn(true, "")
	_place_turn_ring(true)
	_ui.set_target(-1)
	_target_marker.visible = false
	var availability := {}
	for id: String in _ui.actions:
		availability[id] = controller.block_reason(id)
	_ui.set_actions_enabled(true, availability, controller.player.potions, controller.player.mana_potions)


func _begin_enemy_turn() -> void:
	_busy = true
	_target_marker.visible = false
	await _wait(ENEMY_TURN_DELAY if not _group() else ENEMY_TURN_DELAY * 0.7)
	_play(controller.enemy_act())


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# -----------------------------------------------------------------------------
# Actions
# -----------------------------------------------------------------------------

func _is_melee_player() -> bool:
	return cls.weapon == CharacterClass.Weapon.GREATSWORD or cls.weapon == CharacterClass.Weapon.SWORD_AND_SHIELD


func _play_action(ev: Dictionary) -> void:
	_skip_deliver = false
	_current_actor = ev["actor"]
	_actor_index = int(ev.get("index", 0))
	_current_effect = ev["effect"]
	_current_area = bool(ev.get("area", false))
	_delivered = {}
	_hit_index = 0
	var is_player := _current_actor == "player"
	_ui.add_log(ev["text"], COLOR_LOG_PLAYER if is_player else COLOR_LOG_ENEMY)
	if is_player:
		var targets: Array = ev.get("targets", [controller.target])
		await _player_windup(ev, int(targets[0]) if not targets.is_empty() else 0)
	else:
		await _enemy_windup(ev)


func _player_windup(ev: Dictionary, target_index: int) -> void:
	var effect: String = ev["effect"]
	if effect == "potion" or effect == "mana_potion":
		_vfx.potion(_player_root.position + Vector3(0, 1.5, 0.3), effect == "mana_potion")
		_refresh_player_bars()
		await _wait(0.45)
		return
	var fx := _fx(effect)
	var special := effect != "attack"
	_stop_settle()
	var style := _choose_style(effect)
	_player_model.set("attack_style", style)
	var leap: bool = effect in LEAP_SKILLS
	if special:
		_ui.show_toast(ev["name"] + "!")
		_vfx.sparkles(_player_root.position + Vector3(0, 1.3, 0), fx["color"], 20)
	if fx["kind"] == "melee":
		var aim := _eroot(target_index).position
		if _current_area:
			aim = _group_centre()
		var boss: bool = _emonster(target_index).is_boss and not _current_area
		var target := aim + Vector3(-1.5 - (1.0 if boss else 0.0), 0, 0.15)
		if leap:
			_hop(0.9, 0.3)
		await _move_attacker(_player_root, target, 0.24 if not leap else 0.3, true)
		return
	# Ranged, magic or ground attacks: step forward and raise the weapon.
	# Spells draw a glowing circle under the caster's feet.
	if style in ["cast", "flick", "sky", "raise"]:
		_clear_cast_circle()
		_cast_circle = _vfx.magic_circle(Vector3(_player_root.position.x + 0.45, 0, _player_root.position.z),
			fx["color"], 1.0 if style != "sky" else 1.35)
	await _move_attacker(_player_root, _player_root.position + Vector3(0.45, 0, 0), 0.18, false)
	var tw := create_tween()
	var raise_time := 0.28
	if effect == "precise_shot" or style in ["sky", "raise"]:
		raise_time = 0.45
	tw.tween_property(_player_model, "attack_pose", 1.0, raise_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if leap:
		tw.parallel().tween_property(_player_model, "position:y", 0.9, raise_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished


## The move for an attack: a skill's own style, or for plain attacks the
## weapon's moves in turn.
func _choose_style(effect: String) -> String:
	if SKILL_STYLE.has(effect):
		return SKILL_STYLE[effect]
	var moves: Array = ["slash"]
	match cls.weapon:
		CharacterClass.Weapon.GREATSWORD:
			var design := str(_player_model.call("_weapon_design", "storsverd"))
			if CharacterModel.WeaponModel.TWO_HAND_BLADES.has(design):
				moves = ["slash", "overhead", "thrust"]
			else:
				moves = ["overhead", "slash"]
		CharacterClass.Weapon.SWORD_AND_SHIELD:
			moves = ["slash", "thrust", "overhead"]
		CharacterClass.Weapon.STAFF:
			moves = ["cast", "flick"]
		CharacterClass.Weapon.BOW:
			moves = ["draw"]
	_attack_count += 1
	return moves[(_attack_count - 1) % moves.size()]


## The hero jumps (the model rises inside its root) for leap attacks.
func _hop(height: float, duration: float) -> void:
	var tw := create_tween()
	tw.tween_property(_player_model, "position:y", height, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _stop_settle() -> void:
	if _settle_tween and _settle_tween.is_valid():
		_settle_tween.kill()
	_settle_tween = null


func _clear_cast_circle() -> void:
	if _cast_circle:
		_vfx.clear_node(_cast_circle)
		_cast_circle = null


## The hero's blow: wind up (again) if needed, then swing through to the
## follow-through with a weapon trail; spins turn the hero around, leaps land.
func _player_strike() -> void:
	var m := _player_model
	_stop_settle()
	var style := str(m.get("attack_style"))
	if _current_effect == "double_strike":
		style = "slash" if _hit_index % 2 == 0 else "thrust"
		m.set("attack_style", style)
	var tw := create_tween()
	if float(m.get("attack_pose")) < 0.5:
		tw.tween_property(m, "attack_pose", 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_swing_fx.bind(style))
	var spin := style == "spin"
	tw.tween_property(m, "attack_pose", -1.0, 0.13 if not spin else 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if spin:
		tw.parallel().tween_property(m, "rotation:y", -TAU, 0.24).from(0.0)
	var airborne := m.position.y > 0.05
	if airborne:
		tw.parallel().tween_property(m, "position:y", 0.0, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	m.rotation.y = 0.0
	if airborne:
		_vfx.dust(Vector3(_player_root.position.x + 0.5, 0, _player_root.position.z), 2.2)
		_vfx.shake(0.5)
	_settle_tween = create_tween()
	_settle_tween.tween_property(m, "attack_pose", 0.0, 0.3).set_delay(0.12)


## The weapon trail of a swing, in the hero's own frame.
func _swing_fx(style: String) -> void:
	var color: Color = _fx(_current_effect)["color"]
	var basis := _player_root.global_transform.basis.orthonormalized()
	var fwd := basis.z
	var right := basis.x
	var feet := _player_root.global_position
	var s := PLAYER_MODEL_SCALE
	match style:
		"slash":
			_vfx.swoosh(feet + Vector3(0, 1.25 * s, 0) + fwd * 0.3, fwd, (Vector3.UP * 0.9 + right * 0.4).normalized(),
				1.35 * s, 150.0, -50.0, color, 0.5)
		"overhead":
			_vfx.swoosh(feet + Vector3(0, 1.2 * s, 0) + fwd * 0.25, fwd, Vector3.UP, 1.5 * s, 170.0, -55.0, color, 0.6)
		"thrust":
			var from := feet + Vector3(0, 1.15 * s, 0) + fwd * 0.4
			_vfx.streak(from, from + fwd * 1.9, color)
		"spin":
			_vfx.swoosh(feet + Vector3(0, 1.05 * s, 0), fwd, right, 1.55 * s, 0.0, 360.0, color, 0.45, 0.35)
		"bash":
			_vfx.burst(feet + Vector3(0, 1.1 * s, 0) + fwd * 0.9, color, 16, 3.0)
			_vfx.ring(feet + fwd * 0.9, color, 1.2, 0.25)


## The middle of the living enemies (area attacks aim there).
func _group_centre() -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for i in _enemy_roots.size():
		if not _down.has(i):
			sum += _enemy_roots[i].position
			n += 1
	return sum / maxf(1.0, float(n)) if n > 0 else _enemy_roots[0].position


## How an attack looks: kind ("melee", "projectile", "sky", "ground",
## "meteor"), colour, projectile and impact. The plain attack depends on the
## class's weapon.
func _fx(effect: String) -> Dictionary:
	if effect == "attack" or not SKILL_FX.has(effect):
		if _is_melee_player():
			return {"kind": "melee", "color": Color(1, 1, 1), "impact": "slash"}
		var bow: bool = cls.weapon == CharacterClass.Weapon.BOW
		return {"kind": "projectile", "color": Color("b8ffcc") if bow else Color("8fd0ff"),
			"projectile": "arrow" if bow else "bolt", "impact": "burst"}
	return SKILL_FX[effect]


func _enemy_windup(ev: Dictionary) -> void:
	var style: String = ev["effect"]
	var i := _actor_index
	var model := _emodel(i)
	var m := _emonster(i)
	_clear_charge(i)
	match style:
		"roots":
			var tw := create_tween()
			tw.tween_property(model, "attack_pose", 1.0, 0.35)
			await tw.finished
			return
		"wrath":
			_ui.show_toast(ev["name"] + "!")
			var tw2 := create_tween()
			tw2.tween_property(model, "attack_pose", 1.0, 0.45).set_trans(Tween.TRANS_BACK)
			await tw2.finished
			return
	if MONSTER_FX.has(style):
		var mfx: Dictionary = MONSTER_FX[style]
		if mfx["kind"] != "slam" or m.is_boss:
			# Spells, arrows, breath and smites are cast from where the monster stands.
			if mfx["kind"] in ["breath", "sky"] or m.is_boss:
				_ui.show_toast(ev["name"] + "!")
			_vfx.sparkles(_eroot(i).position + Vector3(0, _height_of(i) * 0.7, 0), _monster_color(style, m), 14)
			var tw3 := create_tween()
			tw3.tween_property(model, "attack_pose", 1.0, 0.3).set_trans(Tween.TRANS_BACK)
			await tw3.finished
			return
	if style in ["heavy_slash", "heavy_bite"]:
		_ui.show_toast(ev["name"] + "!")
		_vfx.sparkles(_eroot(i).position + Vector3(0, 0.9, 0), Color(1.0, 0.4, 0.3), 16)
	var reach := 2.6 if m.is_boss else 1.35
	var target := _player_root.position + Vector3(reach, 0, -0.1)
	await _move_attacker(_eroot(i), target, 0.2 if m.model == MonsterModel.Model.WOLF else 0.26, true)


func _clear_charge(i: int) -> void:
	if _charge_auras.has(i):
		_vfx.clear_node(_charge_auras[i])
		_charge_auras.erase(i)


## Moves an attacker forward. With `windup` the attack pose rises on the way.
func _move_attacker(root: Node3D, target: Vector3, duration: float, windup: bool) -> void:
	_attacker_out = true
	var model := _player_model if root == _player_root else _emodel(_actor_index)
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
	var root := _player_root if is_player else _eroot(_actor_index)
	var model := _player_model if is_player else _emodel(_actor_index)
	var home := PLAYER_HOME if is_player else _enemy_homes[_actor_index]
	_set_move(root, 0.8)
	if is_player:
		_stop_settle()
		_clear_cast_circle()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(root, "position", home, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "attack_pose", 0.0, 0.2)
	if is_player and model.position.y != 0.0:
		tw.tween_property(model, "position:y", 0.0, 0.2)
	await tw.finished
	_set_move(root, 0.0)


func _set_move(root: Node3D, value: float) -> void:
	if root == _player_root:
		_player_move = value
	else:
		var i := _enemy_roots.find(root)
		if i >= 0:
			_enemy_moves[i] = value


## The downswing of a melee attack (re-raises first for follow-up hits).
func _strike(model: Node3D) -> void:
	var tw := create_tween()
	if float(model.get("attack_pose")) < 0.5:
		tw.tween_property(model, "attack_pose", 1.0, 0.1)
	tw.tween_property(model, "attack_pose", 0.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished


## Delivers the current action to `target` ("player"/"enemy" number `index`):
## projectile, strike or spell. Returns once the moment of impact is reached.
func _deliver(target: String, index: int = 0) -> void:
	var is_player := _current_actor == "player"
	var target_root := _player_root if target == "player" else _eroot(index)
	var target_pos := target_root.position + Vector3(0, _height(target, index) * 0.55, 0)
	if is_player:
		var fx := _fx(_current_effect)
		var color: Color = fx["color"]
		var ground := Vector3(target_root.position.x, 0, target_root.position.z)
		# An area attack's big effect plays once; later targets only get their hit.
		var repeat: bool = _current_area and _delivered.has(-1) and fx["kind"] in ["ground", "meteor"]
		_delivered[-1] = true
		match fx["kind"]:
			"melee":
				await _player_strike()
			"projectile":
				_release_player()
				var kind: String = fx.get("projectile", "bolt")
				var from := _hand_pos()
				if fx.get("from_sky", false):
					from = target_pos + Vector3(randf_range(-1.6, -0.6), 6.0, randf_range(-0.5, 0.5))
				var duration := 0.42 if kind == "fireball" else (0.2 if kind == "arrow" else 0.3)
				if _current_area and _delivered.has(index):
					duration *= 0.7
				_delivered[index] = true
				await _vfx.projectile(from, target_pos, kind, duration, color)
			"sky":
				_vfx.pillar(ground, color)
				await _wait(0.18 if not _current_area else 0.1)
				_release_player()
			"ground":
				_release_player()
				if not repeat:
					var centre := _group_centre() if _current_area else Vector3(_player_root.position.x, 0, _player_root.position.z)
					_vfx.ring(Vector3(centre.x, 0, centre.z), color, 6.0 if not _current_area else 7.5, 0.5)
					_vfx.shake(0.6)
					await _wait(0.25)
			"meteor":
				_release_player()
				if not repeat:
					await _vfx.projectile(target_pos + Vector3(-3.0, 9.0, 0), target_pos, "fireball", 0.6, color)
				else:
					await _vfx.projectile(target_pos + Vector3(-1.5, 6.0, 0), target_pos, "fireball", 0.3, color)
	elif MONSTER_FX.has(_current_effect):
		await _deliver_monster_fx(target_pos, target_root)
	else:
		var model := _emodel(_actor_index)
		match _current_effect:
			"roots":
				_vfx.roots(Vector3(_player_root.position.x, 0, _player_root.position.z))
				await _wait(0.2)
				create_tween().tween_property(model, "attack_pose", 0.0, 0.3)
			"wrath":
				var tw := create_tween()
				tw.tween_property(model, "attack_pose", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				await tw.finished
				var r := _eroot(_actor_index)
				_vfx.ring(Vector3(r.position.x, 0, r.position.z), Color(0.55, 1.0, 0.45), 7.5, 0.55)
				_vfx.shake(1.0)
				await _wait(0.3)
			_:
				await _strike(model)


## The phase 6 monster styles (MONSTER_FX): spells, arrows, breath, smites
## and ground slams.
func _deliver_monster_fx(target_pos: Vector3, target_root: Node3D) -> void:
	var i := _actor_index
	var model := _emodel(i)
	var m := _emonster(i)
	var mfx: Dictionary = MONSTER_FX[_current_effect]
	var color := _monster_color(_current_effect, m)
	var from := _eroot(i).position + Vector3(-0.4, _height_of(i) * 0.62, 0.1)
	var ground := Vector3(target_root.position.x, 0, target_root.position.z)
	match str(mfx["kind"]):
		"ranged":
			var kind: String = mfx.get("projectile", "bolt")
			await _vfx.projectile(from, target_pos, kind, 0.22 if kind == "arrow" else 0.34, color)
			create_tween().tween_property(model, "attack_pose", 0.0, 0.2)
		"breath":
			for k in 4:
				_vfx.projectile(from, target_pos + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), 0), "bolt", 0.3, color)
				await _wait(0.06)
			await _wait(0.24)
			create_tween().tween_property(model, "attack_pose", 0.0, 0.25)
		"sky":
			_vfx.pillar(ground, color)
			await _wait(0.2)
			create_tween().tween_property(model, "attack_pose", 0.0, 0.25)
		"slam":
			var tw := create_tween()
			tw.tween_property(model, "attack_pose", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await tw.finished
			var r := _eroot(i)
			var centre := Vector3(r.position.x, 0, r.position.z)
			_vfx.ring(centre, color, 7.0 if m.is_boss else 4.5, 0.5)
			_vfx.burst(centre + Vector3(0, 0.3, 0), color.darkened(0.2), 20, 3.0)
			_vfx.shake(1.0 if m.is_boss else 0.6)
			await _wait(0.22)


## Colour of a monster attack: its element, else its style.
func _monster_color(style: String, m: Resource = null) -> Color:
	if m == null:
		m = monster
	var element := ""
	var action: Resource = null
	for a: Resource in m.actions:
		if a.style == style and a.display_name != "":
			action = a
			break
	if action != null:
		element = str(action.get("element"))
	if ELEMENT_COLORS.has(element):
		return ELEMENT_COLORS[element]
	return MONSTER_FX.get(style, {}).get("color", Color(1, 1, 1))


## A boss changes phase: big announcement, flash and shake.
func _play_phase(ev: Dictionary) -> void:
	var i := int(ev.get("index", 0))
	var text := str(ev["text"])
	_ui.add_log(text, Color("ffb07a"))
	_ui.show_toast(text)
	_vfx.flash(_emodel(i), Color(1.0, 0.4, 0.3), 0.5)
	_vfx.ring(Vector3(_eroot(i).position.x, 0, _eroot(i).position.z), Color(1.0, 0.5, 0.3), 6.0, 0.6)
	_vfx.shake(0.8)
	await _wait(1.1)


## A small helper (summoned by a boss) at the boss's side.
func _spawn_helper(helper_name: String, index: int = 0) -> void:
	if _helper:
		return
	var helper_monster: Resource = null
	for m in MonsterRegistry.get_all():
		if m.display_name == helper_name:
			helper_monster = m
			break
	if helper_monster == null:
		helper_monster = MonsterRegistry.find("gruvegoblin")
	_helper = Node3D.new()
	_helper.set_script(MonsterModel)
	add_child(_helper)
	_helper.call("build_monster", helper_monster)
	_helper.scale = Vector3.ONE * 1.2
	var home := _eroot(index).position + Vector3(-0.9, 0, 1.6)
	_helper.position = home + Vector3(2.5, 0, -2.5)
	_helper.rotation.y = deg_to_rad(-70)
	_helper.set_meta("home", home)
	var tw := create_tween()
	tw.tween_property(_helper, "position", home, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_vfx.burst(home + Vector3(0, 0.5, 0), Color(0.8, 0.7, 0.5), 16, 2.5)


## The helper runs at the hero and strikes (the hit event follows).
func _helper_lunge() -> void:
	if _helper == null:
		return
	var home: Vector3 = _helper.get_meta("home")
	var target := _player_root.position + Vector3(1.1, 0, 0.4)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_helper, "position", target, 0.22).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_helper, "attack_pose", 1.0, 0.22)
	await tw.finished
	var back := create_tween().set_parallel(true)
	back.tween_property(_helper, "attack_pose", 0.0, 0.15).set_delay(0.12)
	back.tween_property(_helper, "position", home, 0.3).set_delay(0.25)


## Ranged attacks and spells let go: the follow-through, then rest. A
## leaping hero lands with a puff of dust.
func _release_player() -> void:
	_clear_cast_circle()
	_stop_settle()
	var m := _player_model
	_settle_tween = create_tween()
	_settle_tween.tween_property(m, "attack_pose", -1.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if m.position.y > 0.05:
		_settle_tween.parallel().tween_property(m, "position:y", 0.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_settle_tween.tween_callback(func() -> void:
			_vfx.dust(Vector3(_player_root.position.x + 0.4, 0, _player_root.position.z), 2.4))
	_settle_tween.tween_property(m, "attack_pose", 0.0, 0.35).set_delay(0.15)


func _hand_pos() -> Vector3:
	return _player_root.position + Vector3(0.5, 1.45, 0.1)


func _height(target: String, index: int = 0) -> float:
	if target == "player":
		return 1.8 * PLAYER_MODEL_SCALE
	return _height_of(index)


func _height_of(index: int) -> float:
	var model := _emodel(index)
	return float(model.call("get_height")) * model.scale.y


# -----------------------------------------------------------------------------
# Results of an action
# -----------------------------------------------------------------------------

func _play_hit(ev: Dictionary) -> void:
	var target: String = ev["target"]
	var idx := int(ev.get("index", 0))
	var on_player := target == "player"
	if _skip_deliver and not on_player:
		_skip_deliver = false
	else:
		await _deliver(target, idx)
	_hit_index += 1
	var root := _player_root if on_player else _eroot(idx)
	var model := _player_model if on_player else _emodel(idx)
	var top := root.position + Vector3(0, _height(target, idx) + 0.1, 0)
	var mid := root.position + Vector3(0, _height(target, idx) * 0.55, 0)
	var crit: bool = ev["crit"]
	var amount := int(ev["amount"])
	var attacker_m := _emonster(_actor_index)

	# Impact effect for the action.
	var heavy := crit
	if _current_actor == "player":
		heavy = _player_impact(mid, Vector3(root.position.x, 0, root.position.z)) or crit
	else:
		match _current_effect:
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
			"spell", "shadow", "frost", "arrow", "rock", "breath", "smite", "slam":
				var c := _monster_color(_current_effect, attacker_m)
				_vfx.burst(mid, c, 20, 3.2)
				_vfx.sparkles(mid, c, 12)
				heavy = heavy or _current_effect in ["breath", "smite", "slam"]
			_:
				_vfx.slash(mid, Color(1, 1, 1), 1, 1.2, -35.0)
	_vfx.burst(mid, Color(1.0, 0.9, 0.7), 10 if not crit else 22, 2.5)

	var color := COLOR_PLAYER_DAMAGE if on_player else COLOR_ENEMY_DAMAGE
	if crit:
		color = COLOR_CRIT
	_vfx.damage_number(top, str(amount), color, crit, "KRITISK!" if crit else "")
	_vfx.flash(model, Color(1.0, 0.35, 0.3) if on_player else Color(1, 1, 1))
	_vfx.shake(0.9 if crit else (0.55 if heavy else 0.22))
	if crit:
		_ui.add_log("Kritisk treff!", COLOR_CRIT)

	# Knock the target back a little (from where it stands now).
	var push := Vector3(-0.35 if on_player else 0.35, 0, 0) * (1.6 if heavy else 1.0)
	if not on_player and _emonster(idx).is_boss:
		push *= 0.4
	var base := root.position
	var tw := create_tween()
	tw.tween_property(root, "position", base + push, 0.07)
	tw.tween_property(root, "position", base, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if on_player:
		_shown_player_hp = int(ev["remaining"])
		_refresh_player_bars()
	else:
		_shown_enemy_hp[idx] = int(ev["remaining"])
		_ui.set_enemy_health(_shown_enemy_hp[idx], controller.enemies[idx].max_health, true, idx)
		_update_bar(idx)
	# Area attacks keep a brisk pace over many targets.
	var pause := 0.45 if not crit else 0.6
	if _current_area:
		pause *= 0.55
	await _wait(pause)


## An enemy falls: it collapses and sinks, its card greys out.
func _play_down(index: int, text: String) -> void:
	if _down.has(index):
		return
	_down[index] = true
	if text != "" and _group():
		_ui.add_log(text, COLOR_LOG_INFO)
	if _group():
		_ui.set_enemy_down(index)
	_clear_charge(index)
	if _enemy_shields.has(index):
		_vfx.clear_node(_enemy_shields[index])
		_enemy_shields.erase(index)
	var root := _eroot(index)
	var h := _height_of(index)
	var boss: bool = _emonster(index).is_boss
	_vfx.flash(_emodel(index), Color(1, 1, 1), 0.6)
	_vfx.burst(root.position + Vector3(0, h * 0.5, 0), Color(1.0, 0.95, 0.75), 40 if boss else 26, 4.0, 0.16)
	if boss:
		_vfx.ring(Vector3(root.position.x, 0, root.position.z), Color(0.7, 1.0, 0.5), 5.0, 0.8)
		_vfx.shake(1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(root, "rotation:z", deg_to_rad(-25), 0.6)
	tw.tween_property(root, "position:y", -h * 1.1, 1.1).set_delay(0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if index < _enemy_bars.size():
		_enemy_bars[index].visible = false


## The player's impact effect. Returns true for heavy hits (bigger shake).
func _player_impact(mid: Vector3, ground: Vector3) -> bool:
	var fx := _fx(_current_effect)
	var color: Color = fx["color"]
	match fx["impact"]:
		"slash":
			var angle := 35.0 if _hit_index % 2 == 1 else -35.0
			_vfx.slash(mid, color, 1, 1.2, angle)
		"heavy_slash":
			_vfx.slash(mid, color, 1, 1.8, 40.0)
			_vfx.ring(ground, color, 2.4, 0.4)
			return true
		"whirl":
			_vfx.slash(mid, color, 2, 1.4, 70.0 * (_hit_index % 3) - 70.0)
			_vfx.ring(ground, color, 1.8, 0.3)
		"shatter":
			_vfx.slash(mid, color, 1, 1.6, 50.0)
			_vfx.burst(mid, Color(0.75, 0.8, 0.9), 26, 4.0, 0.1)
			return true
		"explosion":
			_vfx.explosion(mid)
			return true
		"ice":
			_vfx.burst(mid, color, 24, 3.2)
			_vfx.ring(ground, color, 1.8, 0.4)
		"quake":
			_vfx.ring(ground, color, 4.0 if not _current_area else 2.2, 0.6)
			_vfx.burst(ground + Vector3(0, 0.3, 0), Color("8a6a45"), 30, 4.0, 0.16)
			_vfx.roots(ground)
			return true
		"drain":
			_vfx.burst(mid, color, 22, 3.0)
			_vfx.sparkles(_player_root.position + Vector3(0, 1.0, 0), color, 18)
		"ring":
			_vfx.burst(mid, color, 20, 3.5)
			_vfx.ring(ground, color, 1.8, 0.35)
		"big":
			_vfx.burst(mid, color, 34, 4.5, 0.15)
			_vfx.ring(ground, color, 3.5, 0.5)
			return true
		_:
			_vfx.burst(mid, color, 22, 3.0)
	return bool(fx.get("heavy", false))


func _play_stun(ev: Dictionary) -> void:
	var i := int(ev.get("index", 0))
	_ui.add_log(ev["text"], Color("ffe27a"))
	var top := _eroot(i).position + Vector3(0, _height_of(i) + 0.1, 0)
	_vfx.damage_number(top + Vector3(0, 0.5, 0), "Lammet!", Color("ffe27a"))
	_vfx.ring(Vector3(_eroot(i).position.x, _height_of(i) + 0.15, _eroot(i).position.z), Color(1.0, 0.9, 0.4), 0.9, 0.6)
	_vfx.sparkles(top, Color(1.0, 0.9, 0.4), 20)


func _play_miss(ev: Dictionary) -> void:
	var target: String = ev["target"]
	var idx := int(ev.get("index", 0))
	await _deliver(target, idx)
	_hit_index += 1
	var root := _player_root if target == "player" else _eroot(idx)
	_vfx.damage_number(root.position + Vector3(0, _height(target, idx) + 0.1, 0), "Bom!", COLOR_MISS)
	_ui.add_log(ev["text"], COLOR_MISS)
	var base := root.position
	var tw := create_tween()
	tw.tween_property(root, "position", base + Vector3(0, 0, -0.5), 0.1)
	tw.tween_property(root, "position", base, 0.25)
	await _wait(0.4 if not _current_area else 0.25)


func _play_heal(ev: Dictionary) -> void:
	var target: String = ev["target"]
	var idx := int(ev.get("index", 0))
	var root := _player_root if target == "player" else _eroot(idx)
	var amount := int(ev["amount"])
	_vfx.damage_number(root.position + Vector3(0, _height(target, idx) + 0.1, 0), "+%d" % amount, COLOR_HEAL)
	_vfx.empower(Vector3(root.position.x, 0, root.position.z), COLOR_HEAL, _height(target, idx))
	if target == "player":
		_shown_player_hp = int(ev["remaining"])
		_refresh_player_bars()
		_ui.add_log("%s får tilbake %d helse." % [controller.player.display_name, amount], COLOR_HEAL)
	else:
		_shown_enemy_hp[idx] = int(ev["remaining"])
		_ui.set_enemy_health(_shown_enemy_hp[idx], controller.enemies[idx].max_health, true, idx)
		_update_bar(idx)
		_ui.add_log("%s henter seg inn igjen (+%d helse)." % [controller.enemies[idx].display_name, amount], COLOR_LOG_ENEMY)


## Phase 10: a status effect lands, hurts (damage over time) or wears off.
func _play_status(ev: Dictionary) -> void:
	var target: String = ev["target"]
	var idx := int(ev.get("index", 0))
	var on_player := target == "player"
	var root := _player_root if on_player else _eroot(idx)
	var top := root.position + Vector3(0, _height(target, idx) + 0.1, 0)
	var id := str(ev.get("id", ""))
	var col := StatusEffects.color(id)
	var c: Combatant = controller.player if on_player else controller.enemies[idx]
	match str(ev["type"]):
		"status":
			_ui.add_log(ev["text"], col)
			_vfx.damage_number(top + Vector3(0, 0.4, 0), "%s!" % str(ev.get("name", "")), col)
			if bool(StatusEffects.def(id).get("debuff", false)):
				_vfx.sparkles(root.position + Vector3(0, _height(target, idx) * 0.6, 0), col, 16)
			else:
				_vfx.empower(Vector3(root.position.x, 0, root.position.z), col, _height(target, idx))
			_ui.set_statuses(on_player, idx, StatusEffects.chips(c))
			await _wait(0.4)
		"status_tick":
			_ui.add_log("%s (-%d)" % [str(ev["text"]), int(ev["amount"])], col)
			_vfx.damage_number(top, str(int(ev["amount"])), col, false, StatusEffects.display_name(id).to_upper())
			_vfx.burst(root.position + Vector3(0, _height(target, idx) * 0.5, 0), col, 12, 2.0)
			if on_player:
				_shown_player_hp = int(ev["remaining"])
				_refresh_player_bars()
			else:
				_shown_enemy_hp[idx] = int(ev["remaining"])
				_ui.set_enemy_health(_shown_enemy_hp[idx], controller.enemies[idx].max_health, true, idx)
				_update_bar(idx)
			await _wait(0.4)
		"status_end":
			_ui.add_log(ev["text"], Color(col, 0.75))
			_ui.set_statuses(on_player, idx, StatusEffects.chips(c))
			await _wait(0.15)


func _play_charge(ev: Dictionary) -> void:
	var i := int(ev.get("index", 0))
	_ui.add_log(ev["text"], Color("ff8a5a"))
	_ui.show_toast(ev["text"])
	var radius := 1.8 if _emonster(i).is_boss else 0.9
	_clear_charge(i)
	_charge_auras[i] = _vfx.aura(Vector3(_eroot(i).position.x, 0.05, _eroot(i).position.z), Color(1.0, 0.45, 0.2), radius)
	var tw := create_tween()
	tw.tween_property(_emodel(i), "attack_pose", 0.6, 0.4)
	tw.tween_property(_emodel(i), "attack_pose", 0.0, 0.4)
	_vfx.shake(0.3)
	await _wait(0.9)


func _refresh_player_bars() -> void:
	_ui.set_player_stats(_shown_player_hp, controller.player.max_health, _shown_player_mana,
		controller.player.max_mana, controller.player.potions)


## "Goblin" / "Goblin og Ulv" / "Goblin og 2 andre" for the result screen.
func _foe_names() -> String:
	var n := controller.enemies.size()
	if n == 1:
		return monster.display_name
	if n == 2:
		return "%s og %s" % [controller.enemies[0].display_name, controller.enemies[1].display_name]
	return "%s og %d andre" % [controller.enemies[0].display_name, n - 1]


# -----------------------------------------------------------------------------
# End of battle
# -----------------------------------------------------------------------------

func _play_victory() -> void:
	_finished = true
	_turn_ring.visible = false
	_target_marker.visible = false
	_ui.hide_banner()
	for i in _enemy_roots.size():
		_play_down(i, "")
	await _wait(0.6)
	# The hero celebrates.
	var cheer := create_tween()
	cheer.tween_property(_player_model, "attack_pose", 1.0, 0.25)
	cheer.tween_property(_player_root, "position:y", 0.25, 0.15)
	cheer.tween_property(_player_root, "position:y", 0.0, 0.15)
	_vfx.sparkles(_player_root.position + Vector3(0, 1.2, 0), Color(1.0, 0.85, 0.4), 30)
	await _wait(0.6)
	var p := controller.player
	var report := GameState.finish_battle("victory", p.health, p.mana, p.potions, controller.rewards, p.mana_potions, p.used_items)
	_ui.add_log("Du fikk %d XP." % report["xp"], Color("ffd84a"))
	var c: RefCounted = GameState.character
	for recipe_name: String in c.recipe_names(report.get("recipes", [])):
		_ui.add_log("Ny oppskrift: %s!" % recipe_name, Color("7dffb2"))
	_ui.set_player_stats(c.health, c.get_max_health(), c.mana, c.get_max_mana(), c.count_category("helsedrikk"))
	_ui.set_player_level(c.level)
	if int(report["levels_gained"]) > 0:
		_vfx.pillar(Vector3(_player_root.position.x, 0, _player_root.position.z), Color(0.5, 1.0, 0.7), 7.0)
	_ui.show_victory(report, _foe_names(), GameState.character)


func _play_defeat() -> void:
	_finished = true
	_turn_ring.visible = false
	_target_marker.visible = false
	_ui.hide_banner()
	if _shield:
		_vfx.clear_node(_shield)
		_shield = null
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_player_root, "rotation:x", -1.35, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_player_root, "position:y", 0.12, 0.7)
	await _wait(1.0)
	var p := controller.player
	GameState.finish_battle("defeat", 0, p.mana, p.potions, {}, p.mana_potions, p.used_items)
	_ui.show_defeat()


func _play_flee() -> void:
	_finished = true
	_turn_ring.visible = false
	_target_marker.visible = false
	_ui.hide_banner()
	_player_root.rotation.y = deg_to_rad(-90)
	_player_move = 1.0
	var tw := create_tween()
	tw.tween_property(_player_root, "position", PLAYER_HOME + Vector3(-6, 0, 0), 0.8)
	await tw.finished
	var p := controller.player
	GameState.finish_battle("fled", p.health, p.mana, p.potions, {}, p.mana_potions, p.used_items)
	GameState.return_to_world()
