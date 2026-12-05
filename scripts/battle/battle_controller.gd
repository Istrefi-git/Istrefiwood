extends RefCounted
## Turn-based battle state machine. Knows nothing about graphics: every call
## returns a list of event dictionaries that the battle scene plays back with
## animations (and that tests can inspect directly).
##
## Flow:  start() -> PLAYER_TURN or ENEMY_TURN
##        player_act(action) (only in PLAYER_TURN) -> ENEMY_TURN | VICTORY | FLED
##        enemy_act()        (only in ENEMY_TURN)  -> PLAYER_TURN | DEFEAT
##
## Event types:
##   message {text}                     turn {who: "player"/"enemy"}
##   action {actor, id, name, effect, text}
##   hit {target, amount, crit, remaining}    miss {target}
##   heal {target, amount, remaining}   mana {target, amount, remaining}
##   defend {actor}                     charge {actor, name, text}
##   blocked {text}                     victory {rewards}   defeat {}   fled {}

const Combatant := preload("res://scripts/battle/combatant.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const EnemyAI := preload("res://scripts/battle/enemy_ai.gd")

enum State { NOT_STARTED, PLAYER_TURN, ENEMY_TURN, VICTORY, DEFEAT, FLED }

const ACTION_ATTACK := "attack"
const ACTION_SKILL := "skill"
const ACTION_DEFEND := "defend"
const ACTION_POTION := "potion"
const ACTION_FLEE := "flee"

var state: State = State.NOT_STARTED
var player: Combatant
var enemy: Combatant
var monster: Resource
var skill: Resource
var rng := RandomNumberGenerator.new()
## Counts full rounds (one player action + one enemy action).
var round_number := 1
## Rewards decided at victory: {"xp": int, "potions": int}.
var rewards: Dictionary = {}

var _cooldowns: Dictionary = {}
var _charging: Resource = null


func setup(p: Combatant, e: Combatant, seed_value: int = -1) -> void:
	player = p
	enemy = e
	monster = e.source
	skill = p.source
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


## Why an action cannot be used right now ("" = allowed).
func block_reason(action: String) -> String:
	match action:
		ACTION_SKILL:
			if skill == null:
				return "Du har ingen ferdighet."
			if player.mana < int(skill.mana_cost):
				return "Ikke nok mana til %s! (%d trengs)" % [skill.display_name, skill.mana_cost]
		ACTION_POTION:
			if player.potions <= 0:
				return "Du har ingen helsedrikker igjen!"
			if player.health >= player.max_health:
				return "Helsen din er allerede full."
	return ""


func player_act(action: String) -> Array:
	if state != State.PLAYER_TURN:
		return []
	var reason := block_reason(action)
	if reason != "":
		return [{"type": "blocked", "text": reason}]
	var events: Array = []
	player.defending = false
	match action:
		ACTION_ATTACK:
			events.append({"type": "action", "actor": "player", "id": ACTION_ATTACK, "name": "Angrep", "effect": "attack",
				"text": "%s angriper!" % player.display_name})
			_resolve_hit(events, player, enemy, CombatRules.BASIC_ATTACK_POWER, false,
				CombatRules.BASIC_ATTACK_ACCURACY, 0.0, 0.0)
		ACTION_SKILL:
			player.mana -= int(skill.mana_cost)
			events.append({"type": "action", "actor": "player", "id": ACTION_SKILL, "name": skill.display_name,
				"effect": skill.effect, "text": "%s bruker %s!" % [player.display_name, skill.display_name]})
			events.append({"type": "mana", "target": "player", "amount": -int(skill.mana_cost), "remaining": player.mana})
			var magic: bool = skill.damage_type == 1
			_resolve_hit(events, player, enemy, skill.power, magic, skill.accuracy, skill.crit_bonus, skill.defense_ignore)
			if skill.heal_percent > 0.0 and player.health < player.max_health:
				var healed := player.heal(CombatRules.skill_heal_amount(player, skill.heal_percent))
				if healed > 0:
					events.append({"type": "heal", "target": "player", "amount": healed, "remaining": player.health})
		ACTION_DEFEND:
			player.defending = true
			events.append({"type": "defend", "actor": "player",
				"text": "%s inntar forsvarsstilling. Neste angrep gjør mindre skade." % player.display_name})
		ACTION_POTION:
			player.potions -= 1
			var healed := player.heal(CombatRules.potion_heal_amount(player))
			events.append({"type": "action", "actor": "player", "id": ACTION_POTION, "name": "Helsedrikk", "effect": "potion",
				"text": "%s drikker en helsedrikk. (%d igjen)" % [player.display_name, player.potions]})
			events.append({"type": "heal", "target": "player", "amount": healed, "remaining": player.health})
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
	var action: Resource = _charging
	if action != null:
		_charging = null
	else:
		action = EnemyAI.choose_action(enemy, monster, round_number, _cooldowns, rng)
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
	for i in maxi(1, int(action.hits)):
		_resolve_hit(events, enemy, player, action.power, false, action.accuracy, action.crit_bonus, 0.0)
		if not player.is_alive():
			break
	if was_defending:
		events.append({"type": "message", "text": "Forsvaret ditt dempet angrepet!"})
	player.defending = false
	if action.heal_self_percent > 0.0 and enemy.is_alive():
		var healed := enemy.heal(roundi(enemy.max_health * float(action.heal_self_percent)))
		if healed > 0:
			events.append({"type": "heal", "target": "enemy", "amount": healed, "remaining": enemy.health})

	if not player.is_alive():
		state = State.DEFEAT
		events.append({"type": "message", "text": "%s faller om ..." % player.display_name})
		events.append({"type": "defeat"})
		return events
	_end_enemy_turn(events)
	return events


# -----------------------------------------------------------------------------

func _resolve_hit(events: Array, attacker: Combatant, defender: Combatant, power: float, magic: bool,
		accuracy: float, crit_bonus: float, defense_ignore: float) -> void:
	var target := "enemy" if defender == enemy else "player"
	var result := CombatRules.roll_damage(attacker, defender, power, rng, magic, accuracy, crit_bonus, defense_ignore)
	if not result["hit"]:
		events.append({"type": "miss", "target": target, "text": "%s bommer!" % attacker.display_name})
		return
	var taken := defender.take_damage(result["damage"])
	events.append({"type": "hit", "target": target, "amount": taken, "crit": result["crit"], "remaining": defender.health})


func _win(events: Array) -> void:
	state = State.VICTORY
	rewards = CombatRules.roll_rewards(monster, enemy.level, rng)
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
