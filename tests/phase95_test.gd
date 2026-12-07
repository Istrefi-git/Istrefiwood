extends SceneTree
## Phase 9.5 headless tests: fights against several enemies (target choice,
## area attacks, speed order, dead enemies skipped, rewards per enemy).
##   godot --headless --path . --script res://tests/phase95_test.gd
## NOTE: it creates test characters and therefore OVERWRITES the local save.

const BattleController := preload("res://scripts/battle/battle_controller.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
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


func _skill(id: String) -> Resource:
	return load("res://data/skills/%s.tres" % id)


func _gs() -> Node:
	return root.get_node("GameState")


## A battle against `group` ([[monster id, level], ...]).
func _make(cls_id: String, group: Array, seed_value: int = 1, hero_level: int = 5) -> BattleController:
	var gs := _gs()
	gs.start_new_character("Test", cls_id)
	while gs.character.level < hero_level:
		gs.character.add_xp(gs.character.xp_to_next_level)
	gs.character.set_health(gs.character.get_max_health())
	gs.character.set_mana(gs.character.get_max_mana())
	var p := CombatRules.make_player_combatant(gs.character, gs.character.get_equipped_skills())
	var foes: Array = []
	for g: Array in group:
		foes.append(CombatRules.make_monster_combatant(MonsterRegistry.find(str(g[0])), int(g[1])))
	var c := BattleController.new()
	c.character = gs.character
	c.setup(p, foes, seed_value)
	return c


func _run() -> void:
	_test_full_fights()
	_test_single_target()
	_test_area_attack()
	_test_speed_order()
	_test_dead_skipped()
	_test_rewards()
	_test_flee_and_defeat()
	_test_duel_unchanged()
	print("CHECKS: %d" % checks)
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


## Plays a fight to the end with simple choices. Checks the invariants on
## every event: dead enemies never act, nobody acts twice in a round, the
## fight only ends when all enemies (or the hero) are down.
func _play_out(c: BattleController, label: String, use_area: bool = false) -> Dictionary:
	var stats := {"ok": true, "dead_acted": false, "double": false, "early_end": false, "turns": 0}
	var events: Array = c.start()
	var acted_this_round := {}
	var last_round := c.round_number
	var guard := 0
	while not c.is_over() and guard < 400:
		guard += 1
		if c.round_number != last_round:
			acted_this_round.clear()
			last_round = c.round_number
		if c.is_player_turn():
			var action := "skill_0"
			if use_area:
				for i in c.player.skills.size():
					if BattleController.is_area_skill(c.player.skills[i]) and c.block_reason("skill_%d" % i) == "":
						action = "skill_%d" % i
			if c.block_reason(action) != "":
				action = "attack"
			if c.player.health < c.player.max_health * 0.35 and c.block_reason("potion") == "":
				action = "potion"
			events = c.player_act(action)
		else:
			var who := c.active
			if not c.enemies[who].is_alive():
				stats["dead_acted"] = true
			if c.living_enemies().size() > 1 and acted_this_round.has(who):
				stats["double"] = true
			acted_this_round[who] = true
			events = c.enemy_act()
			for ev: Dictionary in events:
				if ev["type"] == "action" and ev["actor"] == "enemy" and int(ev["index"]) != who:
					stats["dead_acted"] = true
		stats["turns"] += 1
		for ev: Dictionary in events:
			if ev["type"] == "victory" and not c.all_enemies_down():
				stats["early_end"] = true
			if ev["type"] == "defeat" and c.player.is_alive():
				stats["early_end"] = true
	stats["over"] = c.is_over()
	return stats


func _test_full_fights() -> void:
	var groups := {
		1: [["goblin", 3]],
		2: [["goblin", 3], ["ulv", 3]],
		3: [["goblin", 3], ["ulv", 3], ["ulv", 3]],
		5: [["goblin", 2], ["ulv", 2], ["goblin", 2], ["ulv", 2], ["goblin", 2]],
	}
	for n: int in groups:
		var won := 0
		var bad := 0
		for s in 20:
			var c := _make("kriger", groups[n], 100 + s, 8)
			check(c.enemies.size() == n, "%d fiender i kampen" % n) if s == 0 else null
			var st := _play_out(c, "%d" % n, s % 2 == 0)
			if st["dead_acted"] or st["double"] or st["early_end"] or not st["over"]:
				bad += 1
			if c.state == BattleController.State.VICTORY:
				won += 1
				if c.living_enemies().size() != 0:
					bad += 1
		check(bad == 0, "%d fiender: ingen døde angriper, ingen dobbeltur, ingen for tidlig slutt (%d feil)" % [n, bad])
		check(won > 0, "%d fiender: kampen kan vinnes (%d/20)" % [n, won])


func _test_single_target() -> void:
	var c := _make("kriger", [["goblin", 3], ["goblin", 3], ["goblin", 3]], 7, 10)
	c.start()
	c.state = BattleController.State.PLAYER_TURN
	var before := [c.enemies[0].health, c.enemies[1].health, c.enemies[2].health]
	var hit_others := false
	var hit_target := false
	for t in 6:
		c.state = BattleController.State.PLAYER_TURN
		c.enemies[2].health = c.enemies[2].max_health
		for ev: Dictionary in c.player_act("attack", 2):
			if ev["type"] in ["hit", "miss"] and ev["target"] == "enemy":
				if int(ev["index"]) == 2:
					hit_target = true
				else:
					hit_others = true
	check(hit_target and not hit_others, "enkeltangrep treffer bare valgt mål")
	check(c.enemies[0].health == before[0] and c.enemies[1].health == before[1], "de andre fiendene er urørt")
	# The target moves on when the chosen enemy falls.
	c.enemies[2].health = 0
	c.state = BattleController.State.PLAYER_TURN
	c.player_act("attack", 2)
	check(c.target != 2 and c.enemies[c.target].is_alive(), "mål byttes når valgt fiende er død")
	check(not c.select_target(2), "kan ikke velge en død fiende")
	check(c.select_target(1) and c.target == 1, "kan velge levende fiende")
	c.target = 0
	check(c.cycle_target(1) == 1, "bla til neste mål")
	check(c.cycle_target(1) == 0, "døde fiender hoppes over når man blar")


func _test_area_attack() -> void:
	var whirl: Resource = _skill("virvelvind")
	check(whirl != null and BattleController.is_area_skill(whirl), "Virvelvind er et områdeangrep")
	for id in ["isstorm", "meteor", "pileregn", "jordskjelv", "guddommelig_vrede"]:
		check(BattleController.is_area_skill(_skill(id)), "%s treffer alle" % id)
	check(not BattleController.is_area_skill(_skill("kraftslag")), "Kraftslag er enkeltangrep")
	var c := _make("kriger", [["goblin", 3], ["ulv", 3], ["goblin", 3]], 11, 12)
	c.player.skills = [whirl]
	c.player.mana = 999
	c.start()
	c.state = BattleController.State.PLAYER_TURN
	var hit_idx := {}
	for ev: Dictionary in c.player_act("skill_0", 1):
		if ev["type"] == "hit" and ev["target"] == "enemy":
			hit_idx[int(ev["index"])] = int(hit_idx.get(int(ev["index"]), 0)) + 1
		if ev["type"] == "action" and ev["actor"] == "player":
			check(ev["area"] and (ev["targets"] as Array).size() == 3, "områdeangrep sikter på alle tre")
	check(hit_idx.size() == 3, "områdeangrep treffer alle fiender (%s)" % str(hit_idx))
	var hurt := 0
	for e in c.enemies:
		if e.health < e.max_health:
			hurt += 1
	check(hurt == 3, "hver fiende tar egen skade")
	# Kills along the way: a dead enemy is not hit again by later hits.
	var c2 := _make("kriger", [["goblin", 2], ["goblin", 2]], 3, 30)
	c2.player.skills = [whirl]
	c2.player.mana = 999
	c2.enemies[0].health = 1
	c2.start()
	c2.state = BattleController.State.PLAYER_TURN
	var after_down := false
	var downed := false
	for ev: Dictionary in c2.player_act("skill_0"):
		if ev["type"] == "down" and int(ev["index"]) == 0:
			downed = true
		elif downed and ev["type"] in ["hit", "miss"] and ev["target"] == "enemy" and int(ev["index"]) == 0:
			after_down = true
	check(downed and not after_down, "en død fiende treffes ikke av resten av områdeangrepet")
	# Status (stun) is rolled per enemy.
	var stun_seen := {}
	var quake: Resource = _skill("jordskjelv")
	for s in 40:
		var c3 := _make("kriger", [["goblin", 2], ["goblin", 2], ["goblin", 2]], 50 + s, 30)
		for e in c3.enemies:
			e.max_health = 99999
			e.health = 99999
		c3.player.skills = [quake]
		c3.player.mana = 999
		c3.start()
		c3.state = BattleController.State.PLAYER_TURN
		for ev: Dictionary in c3.player_act("skill_0"):
			if ev["type"] == "stun":
				stun_seen[int(ev["index"])] = true
	check(stun_seen.size() >= 2, "lamming rulles per fiende (%s)" % str(stun_seen.keys()))


func _test_speed_order() -> void:
	var c := _make("kriger", [["goblin", 3], ["goblin", 3], ["goblin", 3]], 5, 10)
	for e in c.enemies:
		e.max_health = 99999
		e.health = 99999
	c.player.max_health = 99999
	c.player.health = 99999
	c.player.speed = 10
	c.enemies[0].speed = 15
	c.enemies[1].speed = 5
	c.enemies[2].speed = 12
	c.start()
	var order: Array = []
	for step in 8:
		if c.is_player_turn():
			order.append("P")
			c.player_act("defend")
		else:
			order.append("E%d" % c.active)
			c.enemy_act()
	check(order.slice(0, 8) == ["E0", "E2", "P", "E1", "E0", "E2", "P", "E1"],
		"turrekkefølge etter fart (%s)" % ", ".join(order))
	# The hero wins ties.
	var t := _make("kriger", [["goblin", 3], ["goblin", 3]], 5, 10)
	t.player.speed = 9
	t.enemies[0].speed = 9
	t.enemies[1].speed = 3
	t.start()
	check(t.is_player_turn(), "helten vinner lik fart")


func _test_dead_skipped() -> void:
	# Order E0 (fast), P, E1 (slow): E1 dies on the hero's turn and never acts.
	var c := _make("kriger", [["goblin", 3], ["goblin", 3]], 9, 20)
	c.player.speed = 10
	c.enemies[0].speed = 20
	c.enemies[1].speed = 1
	c.enemies[0].max_health = 99999
	c.enemies[0].health = 99999
	c.player.max_health = 99999
	c.player.health = 99999
	c.start()
	check(c.state == BattleController.State.ENEMY_TURN and c.active == 0, "rask fiende først")
	c.enemy_act()
	check(c.is_player_turn(), "så helten")
	c.enemies[1].health = 1
	c.enemies[1].defense = 0
	var ev := c.player_act("attack", 1)
	var tries := 0
	while c.enemies[1].is_alive() and tries < 20:
		# Missed: try again on the next player turn.
		tries += 1
		if not c.is_player_turn():
			c.enemy_act()
		if c.is_player_turn():
			ev = c.player_act("attack", 1)
	check(not c.enemies[1].is_alive(), "treg fiende faller")
	check(c.state == BattleController.State.ENEMY_TURN and c.active == 0, "død fiende hoppes over i turrekkefølgen")
	for step in 6:
		if c.is_player_turn():
			c.player_act("defend")
		else:
			check(c.active == 0, "bare levende fiende handler") if step < 2 else null
			c.enemy_act()
	check(not c.is_over(), "kampen fortsetter mens én fiende lever")


func _test_rewards() -> void:
	var gs := _gs()
	var c := _make("kriger", [["goblin", 3], ["ulv", 3], ["ulv", 3]], 21, 3)
	for e in c.enemies:
		e.health = 1
		e.defense = 0
	c.player.skills = [_skill("virvelvind")]
	c.player.mana = 999
	c.start()
	var g := 0
	while not c.is_over() and g < 30:
		g += 1
		if c.is_player_turn():
			c.player_act("skill_0")
		else:
			c.enemy_act()
	check(c.state == BattleController.State.VICTORY, "gruppa beseiret")
	var single := 0
	for e in c.enemies:
		single += CombatRules.monster_xp_reward(e.source, e.level, 3)
	var expected := roundi(single * (1.0 + BattleController.GROUP_XP_BONUS * 2))
	check(int(c.rewards["xp"]) == expected, "XP = summen av fiendene + gruppebonus (%d / %d)" % [c.rewards["xp"], expected])
	check((c.rewards["kills"] as Array) == ["goblin", "ulv", "ulv"], "alle drap registreres")
	# Quest progress counts every monster in the group, once.
	gs.pending_battle = {"monster_id": "goblin", "spawn_id": "t_group", "level": 3}
	var report: Dictionary = gs.finish_battle("victory", c.player.health, c.player.mana, c.player.potions, c.rewards)
	check(int(report["xp"]) == expected, "rapporten gir gruppe-XP én gang")
	var report2: Dictionary = gs.finish_battle("fled", c.player.health, c.player.mana, c.player.potions, {})
	check(int(report2["xp"]) == 0, "ingen XP for å flykte")


func _test_flee_and_defeat() -> void:
	var c := _make("kriger", [["goblin", 3], ["ulv", 3]], 2, 5)
	c.start()
	c.state = BattleController.State.PLAYER_TURN
	var ev := c.player_act("flee")
	check(c.state == BattleController.State.FLED and c.rewards.is_empty(), "flukt: ingen belønning")
	var d := _make("kriger", [["ulv", 8], ["ulv", 8], ["ulv", 8]], 4, 1)
	d.player.health = 1
	var st := _play_out(d, "tap")
	check(d.state == BattleController.State.DEFEAT and d.rewards.is_empty(), "tap: ingen belønning for ubeseirede fiender")
	check(not st["early_end"], "tap kommer bare når helten faller")


func _test_duel_unchanged() -> void:
	# 1-on-1 alternates strictly, as before phase 9.5.
	var c := _make("kriger", [["ulv", 3]], 6, 2)
	c.start()
	var seq: Array = []
	for i in 8:
		if c.is_over():
			break
		seq.append("P" if c.is_player_turn() else "E")
		if c.is_player_turn():
			c.player_act("defend")
		else:
			c.enemy_act()
	var alternates := true
	for i in range(1, seq.size()):
		if seq[i] == seq[i - 1]:
			alternates = false
	check(alternates, "duell: vekselvis tur (%s)" % "".join(seq))
	check(c.enemy == c.enemies[0], "duell: `enemy` er den ene fienden")
