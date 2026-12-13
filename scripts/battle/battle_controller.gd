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
##   Phase 10 status effects (status_effects.gd):
##   status {target, index, id, name, turns, text}
##   status_tick {target, index, id, amount, remaining, max, text}
##   status_end {target, index, id, text}

const Currency := preload("res://scripts/data/currency.gd")
const Combatant := preload("res://scripts/battle/combatant.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const EnemyAI := preload("res://scripts/battle/enemy_ai.gd")
const StatusEffects := preload("res://scripts/battle/status_effects.gd")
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
## Every monster in the fight (phase 9.5: 1-5 enemies), in screen order.
var enemies: Array = []
## The monster data of the first enemy (the leader of the group).
var monster: Resource
var rng := RandomNumberGenerator.new()
## Counts rounds: in a duel one player + one enemy action, in a group fight
## everyone alive acting once.
var round_number := 1
## Rewards decided at victory: {"xp", "potions", "gold", "items", "kills"}.
var rewards: Dictionary = {}
## The hero's character_data.gd (optional): quest drops and class-biased loot.
var character: RefCounted = null
## The enemy the player's single-target attacks hit (index into `enemies`).
var target := 0
## The enemy whose turn it is (in ENEMY_TURN).
var active := 0

## Who has acted this round: "p" for the player, enemy indices for monsters.
var _acted: Dictionary = {}

## Extra share of the XP per extra enemy in a group fight.
const GROUP_XP_BONUS := 0.1
## Area attacks spread out: each enemy takes this share when there are several.
const AOE_SPREAD := 0.8

## The current target (kept as `enemy` so 1-on-1 code and tests read as before).
var enemy: Combatant:
	get:
		if enemies.is_empty():
			return null
		if target >= 0 and target < enemies.size() and enemies[target].is_alive():
			return enemies[target]
		for e: Combatant in enemies:
			if e.is_alive():
				return e
		return enemies[clampi(target, 0, enemies.size() - 1)]


## `e`: one enemy combatant or an Array of them (a group).
func setup(p: Combatant, e: Variant, seed_value: int = -1) -> void:
	player = p
	enemies = []
	if e is Array:
		for c: Combatant in e:
			enemies.append(c)
	else:
		enemies.append(e)
	for i in enemies.size():
		var c: Combatant = enemies[i]
		c.index = i
		CombatRules.apply_group_scale(c, enemies.size())
		c.base_attack = c.attack
		c.base_speed = c.speed
	monster = enemies[0].source
	target = 0
	active = 0
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()


func is_player_turn() -> bool:
	return state == State.PLAYER_TURN


func is_over() -> bool:
	return state == State.VICTORY or state == State.DEFEAT or state == State.FLED


func living_enemies() -> Array:
	var out: Array = []
	for e: Combatant in enemies:
		if e.is_alive():
			out.append(e)
	return out


func all_enemies_down() -> bool:
	return living_enemies().is_empty()


## Chooses who the player's attacks hit. Dead enemies cannot be chosen.
func select_target(index: int) -> bool:
	if index < 0 or index >= enemies.size() or not enemies[index].is_alive():
		return false
	target = index
	return true


## Moves the target to the next (dir 1) or previous (dir -1) living enemy.
func cycle_target(dir: int = 1) -> int:
	if enemies.is_empty():
		return target
	for step in range(1, enemies.size() + 1):
		var i := posmod(target + dir * step, enemies.size())
		if enemies[i].is_alive():
			target = i
			break
	return target


func _fix_target() -> void:
	if target < 0 or target >= enemies.size() or not enemies[target].is_alive():
		for i in enemies.size():
			if enemies[i].is_alive():
				target = i
				return


func start() -> Array:
	var events: Array = []
	if enemies.size() == 1:
		var title: String = "Bossen %s" % enemy.display_name if monster.is_boss else "En vill %s" % enemy.display_name.to_lower()
		events.append({"type": "message", "text": "%s (nivå %d) dukker opp!" % [title, enemy.level]})
	else:
		var names: Array = []
		for e: Combatant in enemies:
			names.append("%s (nivå %d)" % [e.display_name, e.level])
		var listed := ", ".join(names.slice(0, names.size() - 1)) + " og " + str(names[-1])
		events.append({"type": "message", "text": "%d fiender dukker opp: %s!" % [enemies.size(), listed]})
	_acted.clear()
	_pick_next()
	if state == State.PLAYER_TURN:
		events.append({"type": "message", "text": "Du er raskest og handler først."})
	else:
		events.append({"type": "message", "text": "%s er raskere og angriper først!" % enemies[active].display_name})
	events.append(_turn_event())
	return events


## Who acts next. One enemy left: strict back and forth (as in 1-on-1).
## Several: everyone alive acts once per round, fastest first (the hero wins
## ties); dead enemies are skipped.
func _pick_next() -> void:
	var alive := living_enemies()
	if alive.is_empty():
		return
	if alive.size() == 1 and not _acted.is_empty():
		var last_was_player: bool = str(_acted.get("last", "")) == "p"
		if last_was_player:
			state = State.ENEMY_TURN
			active = (alive[0] as Combatant).index
		else:
			state = State.PLAYER_TURN
		return
	var best: Variant = null
	var best_speed := -1
	for e: Combatant in alive:
		if _acted.has(e.index):
			continue
		var sp := CombatRules.speed_of(e)
		if sp > best_speed:
			best = e
			best_speed = sp
	var player_free := not _acted.has("p")
	if not player_free and best == null:
		# Everyone has acted: a new round.
		var last: Variant = _acted.get("last", "")
		_acted.clear()
		_acted["last"] = last
		round_number += 1
		_pick_next()
		return
	if player_free and (best == null or CombatRules.speed_of(player) >= best_speed):
		state = State.PLAYER_TURN
	else:
		state = State.ENEMY_TURN
		active = (best as Combatant).index


func _mark_acted(who: Variant) -> void:
	_acted[who] = true
	_acted["last"] = str(who)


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


## True if the attack hits every enemy.
static func is_area_skill(skill: Resource) -> bool:
	return skill != null and bool(skill.get("aoe"))


## True if the action strikes one enemy the player must pick: an attack or a
## single-target skill while more than one enemy still stands.
func needs_target(action: String) -> bool:
	if not (action == ACTION_ATTACK or action.begins_with(ACTION_SKILL_PREFIX)):
		return false
	if living_enemies().size() < 2:
		return false
	return not is_area_skill(skill_for(action))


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


## `target_index` >= 0 picks the enemy a single-target attack hits.
func player_act(action: String, target_index: int = -1) -> Array:
	if state != State.PLAYER_TURN:
		return []
	var reason := block_reason(action)
	if reason != "":
		return [{"type": "blocked", "text": reason}]
	if target_index >= 0:
		select_target(target_index)
	_fix_target()
	var events: Array = []
	player.defending = false
	var skill := skill_for(action)
	if skill != null:
		_use_skill(events, skill, action)
	else:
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

	if all_enemies_down():
		_win(events)
		return events
	for e: Combatant in living_enemies():
		_check_phases(events, e)
	# Phase 10: poison, fire and the like hurt at the end of the hero's turn.
	events.append_array(StatusEffects.tick(player))
	if not player.is_alive():
		_lose(events)
		return events
	_mark_acted("p")
	_fix_target()
	_pick_next()
	events.append(_turn_event())
	return events


func enemy_act() -> Array:
	if state != State.ENEMY_TURN:
		return []
	if active < 0 or active >= enemies.size() or not enemies[active].is_alive():
		var alive := living_enemies()
		if alive.is_empty():
			return []
		active = (alive[0] as Combatant).index
	var e: Combatant = enemies[active]
	var m: Resource = e.source
	var events: Array = []
	e.stun_immune = false
	if e.stunned:
		# Stunned: the turn is lost, and so is an attack that was charging.
		e.stunned = false
		e.stun_immune = true
		var text := "%s er lammet og mister turen!" % e.display_name
		if e.charging != null:
			text = "%s er lammet! %s ble avbrutt." % [e.display_name, e.charging.display_name]
			e.charging = null
		events.append({"type": "stunned", "target": "enemy", "index": e.index, "text": text})
		_drop_guard()
		_end_enemy_turn(events, e)
		return events
	var action: Resource = e.charging
	if action != null:
		e.charging = null
	else:
		action = EnemyAI.choose_action(e, m, maxi(round_number, e.turns + 1), e.cooldowns, rng, e.weight_overrides)
		if action.charge:
			# Announce the charged attack; it is unleashed on this enemy's next turn.
			e.charging = action
			_set_cooldown(e, action)
			events.append({"type": "charge", "actor": "enemy", "index": e.index, "name": action.display_name,
				"text": action.charge_message % e.display_name})
			_end_enemy_turn(events, e)
			return events
		_set_cooldown(e, action)

	events.append({"type": "action", "actor": "enemy", "index": e.index, "id": action.id, "name": action.display_name,
		"effect": action.style, "text": action.message % e.display_name})
	var was_defending := player.defending
	# An announced (charged) blow can be braced for fully, even an area attack.
	var aoe: bool = bool(action.aoe) and not (action.charge and was_defending)
	var landed := false
	for i in maxi(1, int(action.hits)):
		if _resolve_hit(events, e, player, action.power, bool(action.magic), action.accuracy, action.crit_bonus,
				action.pierce, aoe):
			landed = true
		if not player.is_alive():
			break
	var st := str(action.get("status")) if action.get("status") != null else ""
	if landed and st != "" and player.is_alive() \
			and rng.randf() < float(action.status_chance) * StatusEffects.MONSTER_CHANCE:
		_put_status(events, e, player, st, int(action.status_turns))
	if was_defending:
		events.append({"type": "message", "text": "Forsvaret ditt dempet angrepet!"})
	_drop_guard()
	if action.heal_self_percent > 0.0 and e.is_alive():
		var healed := e.heal(roundi(e.max_health * float(action.heal_self_percent)))
		if healed > 0:
			events.append({"type": "heal", "target": "enemy", "index": e.index, "amount": healed, "remaining": e.health})

	if player.is_alive():
		_boss_helpers(events, e)
	if not player.is_alive():
		_lose(events)
		return events
	_end_enemy_turn(events, e)
	return events


func _lose(events: Array) -> void:
	state = State.DEFEAT
	events.append({"type": "message", "text": "%s faller om ..." % player.display_name})
	events.append({"type": "defeat"})


## Puts a status effect on `target` and reports it. Damage over time is
## worked out from `source` now (combat_rules.gd dot_amount).
func _put_status(events: Array, source: Combatant, target: Combatant, id: String, turns: int) -> void:
	if not StatusEffects.exists(id) or not target.is_alive():
		return
	StatusEffects.apply(target, id, turns, CombatRules.dot_amount(source, target, id))
	var who := "player" if target.is_player else "enemy"
	events.append({"type": "status", "target": who, "index": target.index, "id": id,
		"name": StatusEffects.display_name(id), "turns": int(target.statuses[id]["turns"]),
		"text": str(StatusEffects.def(id).get("land", "%s er rammet!")) % target.display_name})


## "Forsvar" lasts for one enemy attack in a duel, and for the whole round
## (until the hero acts again) against a group.
func _drop_guard() -> void:
	if living_enemies().size() <= 1:
		player.defending = false


# -----------------------------------------------------------------------------
# Bosses: phases, shields and helpers (monster_data.gd boss_rules)
#   phases: [{below (health share), text, atk, speed, shield (share of max
#            health), shield_turns, summon (bool), weights {action id: w}}]
#   summon: {name, power, turns, text}
# -----------------------------------------------------------------------------

func _rules(e: Combatant) -> Dictionary:
	var r: Variant = e.source.get("boss_rules") if e.source != null else null
	return r if r is Dictionary else {}


## Starts every phase whose health threshold has been passed.
func _check_phases(events: Array, e: Combatant) -> void:
	var phases: Array = _rules(e).get("phases", [])
	while e.phases_done < phases.size() and e.health_ratio() < float(phases[e.phases_done].get("below", 0.0)):
		var ph: Dictionary = phases[e.phases_done]
		e.phases_done += 1
		events.append({"type": "phase", "index": e.index, "phase": e.phases_done, "text": str(ph.get("text", ""))})
		if ph.has("atk"):
			e.attack = roundi(e.base_attack * float(ph["atk"]))
		if ph.has("speed"):
			e.speed = roundi(e.base_speed * float(ph["speed"]))
		if ph.has("weights"):
			e.weight_overrides = (ph["weights"] as Dictionary).duplicate()
		if float(ph.get("shield", 0.0)) > 0.0:
			e.shield_hp = roundi(e.max_health * float(ph["shield"]))
			e.shield_turns = int(ph.get("shield_turns", 3))
			events.append({"type": "shield_up", "index": e.index, "amount": e.shield_hp,
				"text": "%s er beskyttet av et skjold (%d)." % [e.display_name, e.shield_hp]})
		if ph.get("summon", false):
			var sm: Dictionary = _rules(e).get("summon", {})
			e.summon_turns = int(sm.get("turns", 3))
			events.append({"type": "summon", "index": e.index, "name": str(sm.get("name", "Hjelper")), "turns": e.summon_turns,
				"text": "%s kommer til unnsetning!" % str(sm.get("name", "En hjelper"))})


## After a boss has acted: its helper strikes, and the shield fades.
func _boss_helpers(events: Array, e: Combatant) -> void:
	if e.summon_turns > 0:
		var sm: Dictionary = _rules(e).get("summon", {})
		events.append({"type": "summon_attack", "index": e.index, "name": str(sm.get("name", "Hjelper")),
			"text": str(sm.get("text", "Hjelperen angriper!"))})
		_resolve_hit(events, e, player, float(sm.get("power", 0.4)), false, 0.9, 0.0, 0.0)
		e.summon_turns -= 1
		if e.summon_turns == 0:
			events.append({"type": "summon_gone", "index": e.index,
				"text": "%s flykter inn i mørket." % str(sm.get("name", "Hjelperen"))})
	if e.shield_hp > 0:
		e.shield_turns -= 1
		if e.shield_turns <= 0:
			e.shield_hp = 0
			events.append({"type": "shield_down", "index": e.index, "text": "Skjoldet rundt %s blekner bort." % e.display_name})


## True while a living enemy is winding up a charged attack (the hero should defend).
func enemy_charging() -> bool:
	for e: Combatant in living_enemies():
		if e.charging != null:
			return true
	return false


## Shield left on an enemy (the current target by default), for the UI.
func shield_left(index: int = -1) -> int:
	var e: Combatant = enemy if index < 0 or index >= enemies.size() else enemies[index]
	return e.shield_hp if e != null else 0


# -----------------------------------------------------------------------------

## The player's attack: pay mana, roll every hit, then heal / stun / guard.
## Area attacks (skill `aoe`) hit every living enemy, each rolled separately.
func _use_skill(events: Array, skill: Resource, action: String) -> void:
	var cost := CombatRules.skill_mana_cost(skill)
	var hits := maxi(1, int(skill.hits))
	var text := "%s angriper!" % player.display_name
	if skill != BASIC_ATTACK and skill.id != BASIC_ATTACK.id:
		text = "%s bruker %s!" % [player.display_name, skill.display_name]
	var targets: Array = [enemy]
	var area := is_area_skill(skill) and living_enemies().size() > 1
	if area:
		targets = living_enemies()
	var indices: Array = []
	for t: Combatant in targets:
		indices.append(t.index)
	events.append({"type": "action", "actor": "player", "id": action, "name": skill.display_name,
		"effect": skill.effect, "text": text, "hits": hits, "targets": indices, "area": area})
	if cost > 0:
		player.mana -= cost
		events.append({"type": "mana", "target": "player", "amount": -cost, "remaining": player.mana})
	var power: float = CombatRules.skill_power(skill) * (AOE_SPREAD if area else 1.0)
	var landed := {}
	for i in hits:
		for t: Combatant in targets:
			if not t.is_alive():
				continue
			if _resolve_hit(events, player, t, power, skill.is_magic(), skill.accuracy,
					skill.crit_bonus, skill.defense_ignore):
				landed[t.index] = true
		if all_enemies_down():
			break
		if not area and not targets[0].is_alive():
			break
	if float(skill.heal_percent) > 0.0 and player.health < player.max_health:
		var healed := player.heal(CombatRules.skill_heal_amount(player, skill.heal_percent))
		if healed > 0:
			events.append({"type": "heal", "target": "player", "amount": healed, "remaining": player.health})
	if float(skill.stun_chance) > 0.0:
		for t: Combatant in targets:
			if not landed.has(t.index) or not t.is_alive():
				continue
			if t.stun_immune:
				continue  # was just stunned: cannot be stunned two turns in a row
			if rng.randf() < CombatRules.stun_chance_against(skill, t):
				t.stunned = true
				events.append({"type": "stun", "target": "enemy", "index": t.index, "text": "%s er lammet!" % t.display_name})
	var st := str(skill.get("status")) if skill.get("status") != null else ""
	if st != "" and float(skill.status_chance) > 0.0:
		for t: Combatant in targets:
			if landed.has(t.index) and t.is_alive() \
					and rng.randf() < StatusEffects.chance_against(st, float(skill.status_chance), t):
				_put_status(events, player, t, st, int(skill.status_turns))
	# Phase 10: gear that sets enemies on fire, poisons them, ... on a hit.
	var on_hit: Dictionary = player.effects.get("on_hit", {})
	for gear_status: String in on_hit:
		for t: Combatant in targets:
			if landed.has(t.index) and t.is_alive() and not StatusEffects.has(t, gear_status) \
					and rng.randf() < StatusEffects.chance_against(gear_status, float(on_hit[gear_status]), t):
				_put_status(events, player, t, gear_status, 0)
	var own := str(skill.get("self_status")) if skill.get("self_status") != null else ""
	if own != "" and not all_enemies_down():
		_put_status(events, player, player, own, int(skill.self_status_turns))
	if skill.guard and not all_enemies_down():
		player.defending = true
		events.append({"type": "defend", "actor": "player",
			"text": "%s går i forsvarsstilling." % player.display_name})


## Rolls one hit. Returns true if it landed.
func _resolve_hit(events: Array, attacker: Combatant, defender: Combatant, power: float, magic: bool,
		accuracy: float, crit_bonus: float, defense_ignore: float, aoe: bool = false) -> bool:
	var on_enemy := not defender.is_player
	var who := "enemy" if on_enemy else "player"
	var idx := defender.index if on_enemy else attacker.index
	var result := CombatRules.roll_damage(attacker, defender, power, rng, magic, accuracy, crit_bonus, defense_ignore, aoe)
	if not result["hit"]:
		events.append({"type": "miss", "target": who, "index": idx, "text": "%s bommer!" % attacker.display_name})
		return false
	var damage: int = result["damage"]
	if on_enemy and defender.shield_hp > 0:
		var absorbed := mini(damage, defender.shield_hp)
		defender.shield_hp -= absorbed
		damage -= absorbed
		events.append({"type": "shield_hit", "index": idx, "absorbed": absorbed, "remaining": defender.shield_hp})
		if defender.shield_hp <= 0:
			events.append({"type": "shield_down", "index": idx, "text": "Skjoldet rundt %s brister!" % defender.display_name})
		if damage <= 0:
			return true
	# The mage's mana shield: part of every blow is paid with mana instead of health.
	var shield_share := float(defender.effects.get("mana_shield", 0.0)) if defender.is_player else 0.0
	var mana_paid := 0
	if shield_share > 0.0 and defender.mana > 0:
		mana_paid = mini(defender.mana, roundi(damage * shield_share))
		defender.mana -= mana_paid
		damage -= mana_paid
	var taken := defender.take_damage(damage)
	if mana_paid > 0:
		events.append({"type": "mana", "remaining": defender.mana, "absorbed": mana_paid})
	events.append({"type": "hit", "target": who, "index": idx, "amount": taken, "crit": result["crit"],
		"remaining": defender.health, "max": defender.max_health,
		"frost": attacker.is_player and float(attacker.effects.get("frost", 0.0)) > 0.0})
	if on_enemy and not defender.is_alive():
		events.append({"type": "down", "index": idx, "text": "%s faller!" % defender.display_name})
	# Gear that heals on hit (lifesteal).
	var steal := float(attacker.effects.get("lifesteal", 0.0)) if attacker.is_player else 0.0
	if steal > 0.0 and taken > 0 and attacker.is_alive():
		var healed := attacker.heal(maxi(1, roundi(taken * steal)))
		if healed > 0:
			events.append({"type": "heal", "target": "player", "amount": healed, "remaining": attacker.health})
	return true


## Victory: every enemy is down. Each one gives its own XP and loot; a group
## gives a little extra XP for the harder fight.
func _win(events: Array) -> void:
	state = State.VICTORY
	rewards = {"xp": 0, "potions": 0, "gold": 0, "gold_coins": 0, "items": [], "kills": []}
	for e: Combatant in enemies:
		var r := CombatRules.roll_rewards(e.source, e.level, rng, character)
		if e.elite:
			# Elites: more XP and gold, and a second loot roll.
			r["xp"] = roundi(int(r["xp"]) * CombatRules.ELITE_XP)
			r["gold"] = roundi(int(r["gold"]) * CombatRules.ELITE_GOLD)
			(r["items"] as Array).append_array(CombatRules.roll_rewards(e.source, e.level, rng, character)["items"])
		rewards["xp"] += int(r["xp"])
		rewards["potions"] += int(r["potions"])
		rewards["gold"] += int(r["gold"])
		(rewards["items"] as Array).append_array(r["items"])
		(rewards["kills"] as Array).append(str(e.source.id))
		# Gold coins are extremely rare: only a big boss can drop one (currency.gd).
		if e.source.is_boss and rng.randf() < Currency.boss_coin_chance(e.level):
			rewards["gold_coins"] += 1
	if enemies.size() > 1:
		rewards["xp"] = roundi(rewards["xp"] * (1.0 + GROUP_XP_BONUS * (enemies.size() - 1)))
		events.append({"type": "message", "text": "Alle fiendene er beseiret!"})
	else:
		events.append({"type": "message", "text": "%s er beseiret!" % enemies[0].display_name})
	events.append({"type": "victory", "rewards": rewards})


func _end_enemy_turn(events: Array, e: Combatant) -> void:
	# Phase 10: status effects on this enemy tick at the end of its turn.
	if e.is_alive() and not e.statuses.is_empty():
		events.append_array(StatusEffects.tick(e))
		if not e.is_alive():
			events.append({"type": "down", "index": e.index, "text": "%s faller!" % e.display_name})
			if all_enemies_down():
				_win(events)
				return
	for id: String in e.cooldowns.keys():
		e.cooldowns[id] = maxi(0, int(e.cooldowns[id]) - 1)
	e.turns += 1
	if living_enemies().size() <= 1:
		round_number += 1  # a duel: every enemy turn ends a round
	_mark_acted(e.index)
	_pick_next()
	events.append(_turn_event())


func _set_cooldown(e: Combatant, action: Resource) -> void:
	if int(action.cooldown) > 0:
		# +1 because the countdown runs at the end of this same turn.
		e.cooldowns[action.id] = int(action.cooldown) + 1


func _turn_event() -> Dictionary:
	if state == State.PLAYER_TURN:
		return {"type": "turn", "who": "player"}
	return {"type": "turn", "who": "enemy", "index": active}
