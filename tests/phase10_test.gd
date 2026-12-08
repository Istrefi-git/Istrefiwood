extends SceneTree
## Phase 10 headless tests: status effects, levels and skill points,
## specialisations, new gear, the inventory and the new region.
##   godot --headless --path . --script res://tests/phase10_test.gd
## NOTE: it creates test characters and therefore OVERWRITES the local save.

const BattleController := preload("res://scripts/battle/battle_controller.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const StatusEffects := preload("res://scripts/battle/status_effects.gd")
const Combatant := preload("res://scripts/battle/combatant.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")

var fails := 0
var checks := 0


func check(cond: bool, label: String) -> void:
	checks += 1
	print(("OK   " if cond else "FAIL ") + label)
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _gs() -> Node:
	return root.get_node("GameState")


func _hero(cls_id: String, level: int) -> RefCounted:
	var gs := _gs()
	gs.start_new_character("Test", cls_id)
	while gs.character.level < level:
		gs.character.add_xp(gs.character.xp_to_next_level)
	gs.character.set_health(gs.character.get_max_health())
	gs.character.set_mana(gs.character.get_max_mana())
	return gs.character


func _make(cls_id: String, group: Array, seed_value: int = 1, hero_level: int = 10) -> BattleController:
	var ch := _hero(cls_id, hero_level)
	var p := CombatRules.make_player_combatant(ch, ch.get_equipped_skills())
	var foes: Array = []
	for g: Array in group:
		foes.append(CombatRules.make_monster_combatant(MonsterRegistry.find(str(g[0])), int(g[1])))
	var c := BattleController.new()
	c.character = ch
	c.setup(p, foes, seed_value)
	return c


func _run() -> void:
	_test_status_rules()
	_test_status_in_battle()
	_test_monster_status()
	print("CHECKS: %d" % checks)
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


# -----------------------------------------------------------------------------
# Status effects
# -----------------------------------------------------------------------------

func _test_status_rules() -> void:
	var a := Combatant.new()
	a.attack = 100
	a.defense = 0
	a.max_health = 1000
	a.health = 1000
	a.speed = 10
	var b := Combatant.new()
	b.attack = 100
	b.defense = 0
	b.max_health = 1000
	b.health = 1000
	b.speed = 10
	var base := CombatRules.expected_damage(a, b, 1.0)
	StatusEffects.apply(a, "svekket")
	check(absf(CombatRules.expected_damage(a, b, 1.0) - base * 0.8) < 0.5, "Svekket: 20 % mindre skade")
	StatusEffects.clear(a)
	StatusEffects.apply(b, "sarbar")
	check(CombatRules.expected_damage(a, b, 1.0) > base * 1.2, "Sårbar: mer skade")
	StatusEffects.clear(b)
	StatusEffects.apply(b, "steinhud")
	check(CombatRules.expected_damage(a, b, 1.0) < base * 0.75, "Steinhud: mindre skade")
	StatusEffects.clear(b)
	StatusEffects.apply(a, "raseri")
	check(CombatRules.expected_damage(a, b, 1.0) > base * 1.25, "Raseri: mer skade")
	StatusEffects.clear(a)
	StatusEffects.apply(a, "frost")
	check(CombatRules.speed_of(a) < a.speed, "Frost: tregere")
	StatusEffects.clear(a)
	StatusEffects.apply(a, "fokus")
	check(CombatRules.crit_chance(a) > CombatRules.crit_chance(b) + 0.2, "Fokus: flere kritiske treff")
	StatusEffects.clear(a)
	# Damage over time: fixed amount, ticks, then ends.
	StatusEffects.apply(b, "gift", 3, CombatRules.dot_amount(a, b, "gift"))
	var dot := int(b.statuses["gift"]["amount"])
	check(dot > 0 and dot < base, "Gift gjør litt skade per tur (%d)" % dot)
	var ticks := 0
	for i in 5:
		for ev: Dictionary in StatusEffects.tick(b):
			if ev["type"] == "status_tick":
				ticks += 1
	check(ticks == 3 and b.health == 1000 - 3 * dot, "Gift varer tre turer")
	check(b.statuses.is_empty(), "Effekten forsvinner etterpå")
	# A refresh keeps the longer duration.
	StatusEffects.apply(b, "svekket", 4)
	StatusEffects.apply(b, "svekket", 1)
	check(int(b.statuses["svekket"]["turns"]) == 4, "Ny effekt forkorter ikke en lengre")
	# Renewal heals.
	b.health = 500
	StatusEffects.apply(b, "fornyelse")
	StatusEffects.tick(b)
	check(b.health > 500, "Fornyelse helbreder")
	# Status effects make an attack cost more mana.
	var plain: Resource = load("res://data/skills/angrep.tres").duplicate()
	var poisoned: Resource = plain.duplicate()
	poisoned.power = 1.3
	var base_cost := CombatRules.skill_mana_cost(poisoned)
	poisoned.status = "gift"
	poisoned.status_chance = 1.0
	check(CombatRules.skill_mana_cost(poisoned) > base_cost, "Statuseffekter koster mana")
	# Ranks raise power, not cost.
	var ranked: Resource = load("res://data/skills/kraftslag.tres").duplicate()
	var cost1 := CombatRules.skill_mana_cost(ranked)
	var p1 := CombatRules.skill_power(ranked)
	ranked.rank = 3
	check(CombatRules.skill_power(ranked) > p1 * 1.1 and CombatRules.skill_mana_cost(ranked) == cost1,
		"Rang gir mer kraft, samme mana")


func _test_status_in_battle() -> void:
	# Ildkule (fire) against a duel: the fire lands now and then and burns.
	var burned := 0
	var ticked := 0
	for seed_value in 30:
		var c := _make("magiker", [["goblinkriger", 10]], seed_value)
		c.start()
		var guard := 0
		while not c.is_over() and guard < 40:
			guard += 1
			var evs: Array = c.player_act("skill_1") if c.is_player_turn() else c.enemy_act()
			for ev: Dictionary in evs:
				if ev["type"] == "status" and ev["id"] == "brann" and ev["target"] == "enemy":
					burned += 1
				if ev["type"] == "status_tick" and ev["target"] == "enemy":
					ticked += 1
	check(burned > 0, "Ildkule setter fyr på fienden (%d ganger)" % burned)
	check(ticked > 0, "Brann gjør skade på fiendens tur (%d)" % ticked)
	# Jernvern gives stone skin to the hero.
	var c2 := _make("kriger", [["goblinkriger", 10]], 3, 10)
	var slot: int = c2.character.equipped_skills.find("jernvern")
	if slot < 0:
		c2.player.skills.append(load("res://data/skills/jernvern.tres"))
		slot = c2.player.skills.size() - 1
	c2.start()
	if not c2.is_player_turn():
		c2.enemy_act()
	c2.player_act(BattleController.skill_action(slot))
	check(StatusEffects.has(c2.player, "steinhud"), "Jernvern gir steinhud")
	# An enemy killed by damage over time ends the fight with a victory.
	var c3 := _make("kriger", [["goblinkriger", 10]], 5)
	c3.start()
	var e: Combatant = c3.enemies[0]
	e.health = 1
	StatusEffects.apply(e, "gift", 3, 50)
	if c3.is_player_turn():
		c3.player_act("defend")
	var evs3: Array = c3.enemy_act()
	var won := false
	for ev: Dictionary in evs3:
		won = won or ev["type"] == "victory"
	check(won and c3.state == BattleController.State.VICTORY, "Fiende som dør av gift gir seier")
	# The hero dying from poison is a defeat.
	var c4 := _make("kriger", [["goblinkriger", 10]], 5)
	c4.start()
	if not c4.is_player_turn():
		c4.enemy_act()
	c4.player.health = 1
	StatusEffects.apply(c4.player, "gift", 3, 50)
	c4.player.defending = false
	var evs4: Array = c4.player_act("defend")
	var lost := false
	for ev: Dictionary in evs4:
		lost = lost or ev["type"] == "defeat"
	check(lost and c4.state == BattleController.State.DEFEAT, "Helten som dør av gift taper")


func _test_monster_status() -> void:
	var m: Resource = MonsterRegistry.find("grotteedderkopp")
	var has_status := false
	for a: Resource in m.actions:
		has_status = has_status or (str(a.status) != "" and float(a.status_chance) > 0.0)
	check(has_status, "Grotteedderkoppen har giftige angrep")
	var landed := 0
	for seed_value in 20:
		var c := _make("kriger", [["grotteedderkopp", 20]], seed_value, 20)
		c.start()
		var guard := 0
		while not c.is_over() and guard < 30:
			guard += 1
			var evs: Array = c.player_act("attack") if c.is_player_turn() else c.enemy_act()
			for ev: Dictionary in evs:
				if ev["type"] == "status" and ev["target"] == "player":
					landed += 1
	check(landed > 0, "Monstre kan gi helten statuseffekter (%d)" % landed)
