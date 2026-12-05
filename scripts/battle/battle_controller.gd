extends RefCounted
## Turn-based battle state machine. Knows nothing about graphics: every call
## returns a list of event dictionaries that the battle scene plays back with
## animations (and that tests can inspect directly).
##
## Flow:  start() -> PLAYER_TURN or ENEMY_TURN
##        player_act(action) (only in PLAYER_TURN) -> ENEMY_TURN | VICTORY | FLED
##        enemy_act()        (only in ENEMY_TURN)  -> PLAYER_TURN | DEFEAT
##
## Player actions: "skill_0".."skill_3" (the equipped attacks), "defend",
## "potion", "mana_potion", "flee". ("attack" = the plain attack, kept for tests.)
##
## Event types:
##   message {text}                     turn {who: "player"/"enemy"}
##   action {actor, id, name, effect, text, hits}
##   stun {target, text}                stunned {target, text}  (turn lost)
##   hit {target, amount, crit, remaining}    miss {target}
##   heal {target, amount, remaining}   mana {target, amount, remaining}
##   defend {actor}                     charge {actor, name, text}
##   blocked {text}                     victory {rewards}   defeat {}   fled {}
##   Bosses (monster_data.gd boss_rules):
##   phase {index, text}                shield_up {amount, text}
##   shield_hit {absorbed, remaining}   shield_down {text}
##   summon {name, text, turns}         summon_attack {name, text}
##   summon_gone {text}

const Combatant := preload("res://scripts/battle/combatant.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const EnemyAI := preload("res://scripts/battle/enemy_ai.gd")
## The plain attack (also used for the "attack" action in tests).
const BASIC_ATTACK := preload("res://data/skills/angrep.tres")

enum State { NOT_STARTED, PLAYER_TURN, ENEMY_TURN, VICTORY, DEFEAT, FLED }

const ACTION_ATTACK := "attack"
const ACTION_SKILL_PREFIX := "skill_"
const ACTION_DEFEND := "defend"
const ACTION_POTION := "potion"
const ACTION_MANA_POTION := "mana_potion"
const ACTION_FLEE := "flee"

var state: State = State.NOT_STARTED
var player: Combatant
var enemy: Combatant
var monster: Resource
var rng := RandomNumberGenerator.new()
## Counts full rounds (one player action + one enemy action).
var round_number := 1
## Rewards decided at victory: {"xp", "potions", "gold", "items"}.
var rewards: Dictionary = {}
## The hero's character_data.gd (optional): quest drops and class-biased loot.
var character: RefCounted = null

var _cooldowns: Dictionary = {}
var _charging: Resource = null

## Boss state (boss_rules): phases reached, shield, helper and weights.
var _phases_done := 0
var _shield_hp := 0
var _shield_turns := 0
var _summon_turns := 0
var _weight_overrides: Dictionary = {}
var _base_attack := 0
var _base_speed := 0


func setup(p: Combatant, e: Combatant, seed_value: int = -1) -> void:
	player = p
	enemy = e
	monster = e.source
	_base_attack = e.attack
	_base_speed = e.speed
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()


func is_player_turn() -> bool:
	return state == State.PLAYER_TURN


func is_over() -> bool:
	return state == State.VICTORY or state == State.DEFEAT or state == State.FLED


func start() -> Array:
	var events: Array = []
	var title: String = "Bossen %s" % enemy.display_name if monster.is_boss else "En vill %s" % enemy.display_name.to_lower()
	events.append({"type": "message", "text": "%s (nivå %d) dukker opp!" % [title, enemy.level]})
	if CombatRules.player_goes_first(player, enemy):
		events.append({"type": "message", "text": "Du er raskest og handler først."})
		state = State.PLAYER_TURN
	else:
		events.append({"type": "message", "text": "%s er raskere og angriper først!" % enemy.display_name})
		state = State.ENEMY_TURN
	events.append(_turn_event())
	return events


## The attack behind an action ("skill_2" -> third equipped attack), or null.
func skill_for(action: String) -> Resource:
	if action == ACTION_ATTACK:
		return BASIC_ATTACK
	if action.begins_with(ACTION_SKILL_PREFIX):
		var index := int(action.substr(ACTION_SKILL_PREFIX.length()))
		if index >= 0 and index < player.skills.size():
			return player.skills[index]
	return null


static func skill_action(index: int) -> String:
	return ACTION_SKILL_PREFIX + str(index)


## Why an action cannot be used right now ("" = allowed).
func block_reason(action: String) -> String:
	if action == ACTION_ATTACK or action.begins_with(ACTION_SKILL_PREFIX):
		var skill := skill_for(action)
		if skill == null:
			return "Du har ikke noe angrep her."
		var cost := CombatRules.skill_mana_cost(skill)
		if player.mana < cost:
			return "Ikke nok mana til %s! (%d trengs)" % [skill.display_name, cost]
		return ""
	match action:
		ACTION_POTION:
			if player.potions <= 0:
				return "Du har ingen helsedrikker igjen!"
			if player.health >= player.max_health:
				return "Helsen din er allerede full."
		ACTION_MANA_POTION:
			if player.mana_potions <= 0:
				return "Du har ingen manadrikker!"
			if player.mana >= player.max_mana:
				return "Manaen din er allerede full."
	return ""


func player_act(action: String) -> Array:
	if state != State.PLAYER_TURN:
		return []
	var reason := block_reason(action)
	if reason != "":
		return [{"type": "blocked", "text": reason}]
	var events: Array = []
	player.defending = false
	var skill := skill_for(action)
	if skill != null:
		_use_skill(events, skill, action)
		if not enemy.is_alive():
			_win(events)
		else:
			_check_phases(events)
			state = State.ENEMY_TURN
			events.append(_turn_event())
		return events
	match action:
		ACTION_DEFEND:
			player.defending = true
			events.append({"type": "defend", "actor": "player",
				"text": "%s inntar forsvarsstilling. Neste angrep gjør mindre skade." % player.display_name})
		ACTION_POTION:
			var amount := CombatRules.potion_heal_amount(player)
			var drink_name := "helsedrikk"
			var pick := CombatRules.pick_potion(player.heal_items, player.max_health - player.health, player.max_health)
			if pick >= 0:
				var entry: Dictionary = player.heal_items[pick]
				amount = CombatRules.stock_amount(entry, player.max_health)
				drink_name = str(entry["name"]).to_lower()
				entry["count"] = int(entry["count"]) - 1
				player.used_items[entry["id"]] = int(player.used_items.get(entry["id"], 0)) + 1
			player.potions -= 1
			var healed := player.heal(amount)
			events.append({"type": "action", "actor": "player", "id": ACTION_POTION, "name": "Helsedrikk", "effect": "potion",
				"text": "%s drikker en %s. (%d igjen)" % [player.display_name, drink_name, player.potions]})
			events.append({"type": "heal", "target": "player", "amount": healed, "remaining": player.health})
		ACTION_MANA_POTION:
			var amount := CombatRules.mana_potion_amount(player)
			var drink_name := "manadrikk"
			var pick := CombatRules.pick_potion(player.mana_items, player.max_mana - player.mana, player.max_mana)
			if pick >= 0:
				var entry: Dictionary = player.mana_items[pick]
				amount = CombatRules.stock_amount(entry, player.max_mana)
				drink_name = str(entry["name"]).to_lower()
				entry["count"] = int(entry["count"]) - 1
				player.used_items[entry["id"]] = int(player.used_items.get(entry["id"], 0)) + 1
			player.mana_potions -= 1
			var restored := player.restore_mana(amount)
			events.append({"type": "action", "actor": "player", "id": ACTION_MANA_POTION, "name": "Manadrikk", "effect": "mana_potion",
				"text": "%s drikker en %s. (%d igjen)" % [player.display_name, drink_name, player.mana_potions]})
			events.append({"type": "mana", "target": "player", "amount": restored, "remaining": player.mana})
		ACTION_FLEE:
			state = State.FLED
			events.append({"type": "message", "text": "%s flykter fra kampen!" % player.display_name})
			events.append({"type": "fled"})
			return events
		_:
			return []

	if not enemy.is_alive():
		_win(events)
	else:
		state = State.ENEMY_TURN
		events.append(_turn_event())
	return events


func enemy_act() -> Array:
	if state != State.ENEMY_TURN:
		return []
	var events: Array = []
	enemy.stun_immune = false
	if enemy.stunned:
		# Stunned: the turn is lost, and so is an attack that was charging.
		enemy.stunned = false
		enemy.stun_immune = true
		var text := "%s er lammet og mister turen!" % enemy.display_name
		if _charging != null:
			text = "%s er lammet! %s ble avbrutt." % [enemy.display_name, _charging.display_name]
			_charging = null
		events.append({"type": "stunned", "target": "enemy", "text": text})
		player.defending = false
		_end_enemy_turn(events)
		return events
	var action: Resource = _charging
	if action != null:
		_charging = null
	else:
		action = EnemyAI.choose_action(enemy, monster, round_number, _cooldowns, rng, _weight_overrides)
		if action.charge:
			# Announce the charged attack; it is unleashed on the next enemy turn.
			_charging = action
			_set_cooldown(action)
			events.append({"type": "charge", "actor": "enemy", "name": action.display_name,
				"text": action.charge_message % enemy.display_name})
			_end_enemy_turn(events)
			return events
		_set_cooldown(action)

	events.append({"type": "action", "actor": "enemy", "id": action.id, "name": action.display_name,
		"effect": action.style, "text": action.message % enemy.display_name})
	var was_defending := player.defending
	# An announced (charged) blow can be braced for fully, even an area attack.
	var aoe: bool = bool(action.aoe) and not (action.charge and was_defending)
	for i in maxi(1, int(action.hits)):
		_resolve_hit(events, enemy, player, action.power, bool(action.magic), action.accuracy, action.crit_bonus,
			action.pierce, aoe)
		if not player.is_alive():
			break
	if was_defending:
		events.append({"type": "message", "text": "Forsvaret ditt dempet angrepet!"})
	player.defending = false
	if action.heal_self_percent > 0.0 and enemy.is_alive():
		var healed := enemy.heal(roundi(enemy.max_health * float(action.heal_self_percent)))
		if healed > 0:
			events.append({"type": "heal", "target": "enemy", "amount": healed, "remaining": enemy.health})

	if player.is_alive():
		_boss_helpers(events)
	if not player.is_alive():
		state = State.DEFEAT
		events.append({"type": "message", "text": "%s faller om ..." % player.display_name})
		events.append({"type": "defeat"})
		return events
	_end_enemy_turn(events)
	return events


# -----------------------------------------------------------------------------
# Bosses: phases, shields and helpers (monster_data.gd boss_rules)
#   phases: [{below (health share), text, atk, speed, shield (share of max
#            health), shield_turns, summon (bool), weights {action id: w}}]
#   summon: {name, power, turns, text}
# -----------------------------------------------------------------------------

func _rules() -> Dictionary:
	var r: Variant = monster.get("boss_rules") if monster != null else null
	return r if r is Dictionary else {}


## Starts every phase whose health threshold has been passed.
func _check_phases(events: Array) -> void:
	var phases: Array = _rules().get("phases", [])
	while _phases_done < phases.size() and enemy.health_ratio() < float(phases[_phases_done].get("below", 0.0)):
		var ph: Dictionary = phases[_phases_done]
		_phases_done += 1
		events.append({"type": "phase", "index": _phases_done, "text": str(ph.get("text", ""))})
		if ph.has("atk"):
			enemy.attack = roundi(_base_attack * float(ph["atk"]))
		if ph.has("speed"):
			enemy.speed = roundi(_base_speed * float(ph["speed"]))
		if ph.has("weights"):
			_weight_overrides = (ph["weights"] as Dictionary).duplicate()
		if float(ph.get("shield", 0.0)) > 0.0:
			_shield_hp = roundi(enemy.max_health * float(ph["shield"]))
			_shield_turns = int(ph.get("shield_turns", 3))
			events.append({"type": "shield_up", "amount": _shield_hp,
				"text": "%s er beskyttet av et skjold (%d)." % [enemy.display_name, _shield_hp]})
		if ph.get("summon", false):
			var sm: Dictionary = _rules().get("summon", {})
			_summon_turns = int(sm.get("turns", 3))
			events.append({"type": "summon", "name": str(sm.get("name", "Hjelper")), "turns": _summon_turns,
				"text": "%s kommer til unnsetning!" % str(sm.get("name", "En hjelper"))})


## After the boss has acted: its helper strikes, and the shield fades.
func _boss_helpers(events: Array) -> void:
	if _summon_turns > 0:
		var sm: Dictionary = _rules().get("summon", {})
		events.append({"type": "summon_attack", "name": str(sm.get("name", "Hjelper")),
			"text": str(sm.get("text", "Hjelperen angriper!"))})
		_resolve_hit(events, enemy, player, float(sm.get("power", 0.4)), false, 0.9, 0.0, 0.0)
		_summon_turns -= 1
		if _summon_turns == 0:
			events.append({"type": "summon_gone", "text": "%s flykter inn i mørket." % str(sm.get("name", "Hjelperen"))})
	if _shield_hp > 0:
		_shield_turns -= 1
		if _shield_turns <= 0:
			_shield_hp = 0
			events.append({"type": "shield_down", "text": "Skjoldet rundt %s blekner bort." % enemy.display_name})


## True while the enemy is winding up a charged attack (the hero should defend).
func enemy_charging() -> bool:
	return _charging != null


## Shield left on the boss (for the UI).
func shield_left() -> int:
	return _shield_hp


# -----------------------------------------------------------------------------

## The player's attack: pay mana, roll every hit, then heal / stun / guard.
func _use_skill(events: Array, skill: Resource, action: String) -> void:
	var cost := CombatRules.skill_mana_cost(skill)
	var hits := maxi(1, int(skill.hits))
	var text := "%s angriper!" % player.display_name
	if skill != BASIC_ATTACK and skill.id != BASIC_ATTACK.id:
		text = "%s bruker %s!" % [player.display_name, skill.display_name]
	events.append({"type": "action", "actor": "player", "id": action, "name": skill.display_name,
		"effect": skill.effect, "text": text, "hits": hits})
	if cost > 0:
		player.mana -= cost
		events.append({"type": "mana", "target": "player", "amount": -cost, "remaining": player.mana})
	var landed := 0
	for i in hits:
		if _resolve_hit(events, player, enemy, skill.power, skill.is_magic(), skill.accuracy,
				skill.crit_bonus, skill.defense_ignore):
			landed += 1
		if not enemy.is_alive():
			break
	if float(skill.heal_percent) > 0.0 and player.health < player.max_health:
		var healed := player.heal(CombatRules.skill_heal_amount(player, skill.heal_percent))
		if healed > 0:
			events.append({"type": "heal", "target": "player", "amount": healed, "remaining": player.health})
	if landed > 0 and enemy.is_alive() and float(skill.stun_chance) > 0.0:
		if enemy.stun_immune:
			pass  # was just stunned: cannot be stunned two turns in a row
		elif rng.randf() < CombatRules.stun_chance_against(skill, enemy):
			enemy.stunned = true
			events.append({"type": "stun", "target": "enemy", "text": "%s er lammet!" % enemy.display_name})
	if skill.guard and enemy.is_alive():
		player.defending = true
		events.append({"type": "defend", "actor": "player",
			"text": "%s går i forsvarsstilling." % player.display_name})


## Rolls one hit. Returns true if it landed.
func _resolve_hit(events: Array, attacker: Combatant, defender: Combatant, power: float, magic: bool,
		accuracy: float, crit_bonus: float, defense_ignore: float, aoe: bool = false) -> bool:
	var target := "enemy" if defender == enemy else "player"
	var result := CombatRules.roll_damage(attacker, defender, power, rng, magic, accuracy, crit_bonus, defense_ignore, aoe)
	if not result["hit"]:
		events.append({"type": "miss", "target": target, "text": "%s bommer!" % attacker.display_name})
		return false
	var damage: int = result["damage"]
	if defender == enemy and _shield_hp > 0:
		var absorbed := mini(damage, _shield_hp)
		_shield_hp -= absorbed
		damage -= absorbed
		events.append({"type": "shield_hit", "absorbed": absorbed, "remaining": _shield_hp})
		if _shield_hp <= 0:
			events.append({"type": "shield_down", "text": "Skjoldet rundt %s brister!" % enemy.display_name})
		if damage <= 0:
			return true
	var taken := defender.take_damage(damage)
	events.append({"type": "hit", "target": target, "amount": taken, "crit": result["crit"], "remaining": defender.health,
		"frost": attacker.is_player and float(attacker.effects.get("frost", 0.0)) > 0.0})
	# Gear that heals on hit (lifesteal).
	var steal := float(attacker.effects.get("lifesteal", 0.0)) if attacker.is_player else 0.0
	if steal > 0.0 and taken > 0 and attacker.is_alive():
		var healed := attacker.heal(maxi(1, roundi(taken * steal)))
		if healed > 0:
			events.append({"type": "heal", "target": "player", "amount": healed, "remaining": attacker.health})
	return true


func _win(events: Array) -> void:
	state = State.VICTORY
	rewards = CombatRules.roll_rewards(monster, enemy.level, rng, character)
	events.append({"type": "message", "text": "%s er beseiret!" % enemy.display_name})
	events.append({"type": "victory", "rewards": rewards})


func _end_enemy_turn(events: Array) -> void:
	for id: String in _cooldowns.keys():
		_cooldowns[id] = maxi(0, int(_cooldowns[id]) - 1)
	round_number += 1
	state = State.PLAYER_TURN
	events.append(_turn_event())


func _set_cooldown(action: Resource) -> void:
	if int(action.cooldown) > 0:
		# +1 because the countdown runs at the end of this same turn.
		_cooldowns[action.id] = int(action.cooldown) + 1


func _turn_event() -> Dictionary:
	return {"type": "turn", "who": "player" if state == State.PLAYER_TURN else "enemy"}
