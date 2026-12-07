extends SceneTree
## Phase 9.5 headless tests: fights against several enemies (target choice,
## area attacks, speed order, dead enemies skipped, rewards per enemy).
##   godot --headless --path . --script res://tests/phase95_test.gd
## NOTE: it creates test characters and therefore OVERWRITES the local save.

const BattleController := preload("res://scripts/battle/battle_controller.gd")
const RunState := preload("res://scripts/core/run_state.gd")
const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const SaveSystem := preload("res://scripts/core/save_system.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")
const QuestRegistry := preload("res://scripts/data/quest_catalog.gd")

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
	_test_runs()
	_test_xp_balance()
	_test_arena()
	_test_fight_layout()
	_test_aim_rule()
	_test_clear_quests()
	_test_class_loot()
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


## A won fight at battle circle `spawn` (as the battle scene reports it).
func _win_spawn(spawn: String) -> Dictionary:
	var gs := _gs()
	var e := _encounter(spawn)
	gs.pending_battle = {"monster_id": str(e["monster"]), "level": int(e["level"]), "spawn_id": spawn}
	var m: Resource = MonsterRegistry.find(str(e["monster"]))
	var rewards := {"xp": CombatRules.monster_xp_reward(m, int(e["level"]), gs.character.level),
		"gold": 10, "potions": 0, "items": [], "kills": [str(e["monster"])]}
	return gs.finish_battle("victory", gs.character.health, gs.character.mana, 0, rewards)


func _encounter(spawn: String) -> Dictionary:
	for a: Resource in AreaRegistry.get_all():
		for e: Dictionary in a.encounters:
			if str(e["id"]) == spawn:
				return e
	return {}


func _test_runs() -> void:
	var gs := _gs()
	gs.start_new_character("Run", "kriger")
	for i in 24:
		gs.character.add_xp(gs.character.xp_to_next_level)
	# Which places share a run.
	check(RunState.root_of("gruvedypet") == "gruve" and RunState.root_of("gruve") == "gruve", "gruva og gruvedypet er én run")
	check(RunState.root_of("helligdom") == "skyggetempel", "helligdommen hører til tempelets run")
	check(RunState.root_of("frostheim") == "" and RunState.root_of("skyggeskog") == "" and RunState.root_of("") == "",
		"byer og villmark har ingen run")
	var spawns: Array = RunState.spawns_of("gruve")
	check(spawns.size() >= 6, "gruva har flere kamper (%d)" % spawns.size())

	# Entering: a new active run with every monster in place.
	gs.current_area = "skyggeskog"
	gs._switch_run("skyggeskog", "gruve")
	gs.current_area = "gruve"
	check(RunState.is_active(gs.runs, "gruve"), "inngang lager en aktiv run")
	var all_there := true
	for sp: String in spawns:
		if not gs.is_spawn_available(sp, 60.0):
			all_there = false
	check(all_there, "alle monstre er på plass ved start")

	# A won fight stays won and pays once.
	var first: String = RunState.spawns_of("gruve").filter(func(x): return _area_of(x) == "gruve")[0]
	var r1 := _win_spawn(first)
	check(int(r1["xp"]) > 0, "første seier gir XP")
	check(not gs.is_spawn_available(first, 1.0), "beseiret monster blir borte (også etter respawn-tid)")
	var r2 := _win_spawn(first)
	check(int(r2["xp"]) == 0 and int(r2["gold"]) == 0, "samme kamp gir ingen ny belønning i samme run")

	# Moving between the levels of the place keeps the run.
	gs._switch_run("gruve", "gruvedypet")
	gs.current_area = "gruvedypet"
	gs._switch_run("gruvedypet", "gruve")
	gs.current_area = "gruve"
	check(RunState.is_active(gs.runs, "gruve") and not gs.is_spawn_available(first, 1.0),
		"rombytte innen stedet beholder runen")

	# Saving and loading in the middle of the run.
	gs.save_game()
	gs.runs = {}
	gs.load_saved_game()
	check(gs.current_area == "gruve" and RunState.is_cleared(gs.runs, "gruve", first), "lagring/lasting midt i run beholder framgang")
	check(int(_win_spawn(first)["xp"]) == 0, "ingen belønning på nytt etter lasting")

	# Leaving early resets the place.
	gs._switch_run("gruve", "skyggeskog")
	gs.current_area = "skyggeskog"
	check(not RunState.is_active(gs.runs, "gruve"), "å forlate stedet avslutter runen")
	gs._switch_run("skyggeskog", "gruve")
	gs.current_area = "gruve"
	check(gs.is_spawn_available(first, 60.0) and RunState.progress(gs.runs, "gruve").x == 0,
		"neste besøk starter på nytt med alle monstre")

	# Clearing the whole place registers the run as completed.
	var done_flag := 0
	var completed_at := -1
	var list: Array = RunState.spawns_of("gruve")
	for i in list.size():
		var rep := _win_spawn(list[i])
		if rep.get("run_completed", false):
			completed_at = i
	check(completed_at == list.size() - 1, "runen fullføres når siste kamp er vunnet")
	check(int(gs.flags.get("run_done_gruve", 0)) == 1, "fullført run registreres")
	check(not gs.is_spawn_available(list[0], 1.0), "monstrene kommer ikke tilbake mens man er inne")
	check(not _win_spawn(list[-1]).get("run_completed", false), "fullføring telles bare én gang")
	gs._switch_run("gruve", "skyggeskog")
	gs._switch_run("skyggeskog", "gruve")
	gs.current_area = "gruve"
	check(gs.is_spawn_available(list[0], 60.0) and not RunState.is_completed(gs.runs, "gruve"),
		"etter fullføring er neste besøk en ny run")
	for sp: String in list:
		_win_spawn(sp)
	check(int(gs.flags.get("run_done_gruve", 0)) == 2, "stedet kan fullføres igjen (ingen tidsgrense)")

	# Defeat: the run is lost, no reward.
	gs._switch_run("gruve", "skyggeskog")
	gs._switch_run("skyggeskog", "gruve")
	gs.current_area = "gruve"
	_win_spawn(list[0])
	gs.pending_battle = {"monster_id": "gruvegoblin", "level": 20, "spawn_id": list[1]}
	var xp_before: int = gs.character.xp
	var lost: Dictionary = gs.finish_battle("defeat", 0, 0, 0, {})
	check(int(lost["xp"]) == 0 and gs.character.xp == xp_before, "tap gir ingen belønning")
	check(not RunState.is_active(gs.runs, "gruve") and gs.current_area != "gruve", "tap nullstiller runen")
	gs.current_area = "skyggeskog"
	gs._switch_run("skyggeskog", "gruve")
	gs.current_area = "gruve"
	check(gs.is_spawn_available(list[0], 60.0), "etter tap er alle monstre tilbake")

	# Loading a save from another place drops stale runs; old saves load.
	gs.save_game()
	var data: Dictionary = SaveSystem.load_game()
	data["area"] = "frostheim"
	SaveSystem.save_game(data)
	gs.load_saved_game()
	check(gs.runs.is_empty(), "runs fra et annet sted forkastes ved lasting")
	data["area"] = "gruvedypet"
	data.erase("runs")
	SaveSystem.save_game(data)
	check(gs.load_saved_game() and RunState.is_active(gs.runs, "gruve"), "gammel lagring uten runs lastes (ny run startes)")
	# Flee: the monster stays, nothing given.
	gs.pending_battle = {"monster_id": "gruvegoblin", "level": 20, "spawn_id": list[0]}
	gs.finish_battle("fled", gs.character.health, gs.character.mana, 0, {})
	check(gs.is_spawn_available(list[0], 60.0), "flukt: monsteret står der fortsatt")


func _area_of(spawn: String) -> String:
	for a: Resource in AreaRegistry.get_all():
		for e: Dictionary in a.encounters:
			if str(e["id"]) == spawn:
				return str(a.id)
	return ""


func _test_xp_balance() -> void:
	var gs := _gs()
	var QuestLog = load("res://scripts/core/quest_log.gd")
	var QuestCatalog = load("res://scripts/data/quest_catalog.gd")
	var NPCScript = load("res://scripts/npc/npc.gd")
	# Talking gives no XP.
	var npc: Node = NPCScript.new()
	check(int(npc.get("xp_reward")) == 0, "samtale gir 0 XP som standard")
	npc.free()
	var talk_xp := 0
	for a: Resource in AreaRegistry.get_all():
		for n: Dictionary in a.npcs:
			talk_xp += int(n.get("xp", 0)) + int(n.get("story_xp", 0))
	check(talk_xp == 0, "ingen NPC gir XP for å snakke (%d)" % talk_xp)
	# Quest XP follows level and kind.
	var no_tier: Array = []
	for id: String in QuestCatalog.QUESTS:
		if QuestLog.quest_tier(id) == "":
			no_tier.append(id)
	check(no_tier.is_empty(), "alle oppdrag har en XP-type (%s)" % str(no_tier))
	check(QuestLog.quest_xp("templets_siste_vokter") > QuestLog.quest_xp("isdragens_unge")
		and QuestLog.quest_xp("isdragens_unge") > QuestLog.quest_xp("ulvepels_til_vinteren"),
		"hovedoppdrag > vanskelig > enkelt")
	check(QuestLog.quest_xp("gruvens_herre") > QuestLog.quest_xp("den_savnede_gruvearbeideren") * 2,
		"slutten av en kjede gir bonus")
	check(QuestLog.quest_xp("ulveproblemet") > QuestLog.quest_xp("et_nytt_ansikt"), "XP stiger med nivå")
	var CD = load("res://scripts/core/character_data.gd")
	var kill: float = CD.xp_required_for_level(4) / 12.0
	check(QuestLog.quest_xp("ulveproblemet") >= kill * 4, "et enkelt oppdrag er verdt flere kamper")
	# Accepting gives nothing; handing in pays once (also after save/load).
	gs.start_new_character("Xp", "jeger")
	var xp0: int = gs.character.xp
	gs.accept_quest("et_nytt_ansikt")
	check(gs.character.xp == xp0 and gs.character.level == 1, "å ta et oppdrag gir ingen XP")
	gs.record_talk("vakt")
	var rep: Dictionary = gs.turn_in_quest("et_nytt_ansikt")
	check(int(rep.get("xp", 0)) == QuestLog.quest_xp("et_nytt_ansikt"), "levering gir oppdragets XP")
	var after: int = gs.character.xp
	check(gs.turn_in_quest("et_nytt_ansikt").is_empty() and gs.character.xp == after, "kan ikke levere to ganger")
	gs.load_saved_game()
	check(gs.turn_in_quest("et_nytt_ansikt").is_empty() and gs.character.xp == after, "ingen ny belønning etter lasting")


func _test_arena() -> void:
	var gs := _gs()
	var ArenaRun = load("res://scripts/core/arena_run.gd")
	gs.start_new_character("Arena", "kriger")
	for i in 7:
		gs.character.add_xp(gs.character.xp_to_next_level)
	var id := "provearenaen"
	check(ArenaRun.is_arena(id) and not ArenaRun.is_arena("gruve"), "Prøvearenaen er en arena")
	var all: Array = ArenaRun.rooms(id)
	var floors: Array = ArenaRun.def_of(id)["floors"]
	check(floors.size() == 3 and all.size() == 15, "testarenaen har 3 etasjer x 5 rom (%d/%d)" % [floors.size(), all.size()])
	var types := {}
	for r: Dictionary in all:
		types[str(r["def"]["type"])] = true
	for t in ["kamp", "gruppe", "flere", "elite", "boss", "kiste", "mekanisme", "utforsk"]:
		check(types.has(t), "romtype finnes: %s" % t)
	# Enter: a new run at room 1.
	gs.current_area = ""
	gs._switch_run("", id)
	gs.current_area = id
	var inf: Dictionary = gs.arena_info()
	check(inf["index"] == 0 and inf["floor"] == 0 and not inf["done"], "arenaen starter i etasje 1, rom 1")
	check(not ArenaRun.advance(gs.runs, id), "kan ikke gå videre før rommet er ferdig")
	check(gs.in_arena(), "i arena: ingen automatisk helse mellom rom")
	gs.character.set_health(10)
	gs._regenerate() if not gs.in_arena() else null
	check(gs.character.health == 10, "helsen fylles ikke opp av seg selv i arenaen")
	# Play through every room.
	var floor_bonus := 0
	var completed := false
	var xp_first := 0
	for i in all.size():
		inf = gs.arena_info()
		check(int(inf["index"]) == i, "rom %d i rekkefølge" % (i + 1)) if i < 2 else null
		var fights: Array = inf["fights"]
		if fights.is_empty():
			gs.arena_mark_done()
		else:
			for f: String in fights:
				_win_spawn(f)
		check(gs.arena_info()["done"], "rom %d blir ferdig" % (i + 1)) if i < 3 else null
		var rep: Dictionary = gs.arena_room_finished()
		if str(rep.get("heading", "")) == "ETASJE FULLFØRT!":
			floor_bonus += 1
		if str(rep.get("heading", "")) == "ARENAEN FULLFØRT!":
			completed = true
			xp_first = int(rep["xp"])
		check(gs.arena_room_finished().is_empty(), "rombelønning gis bare én gang") if i == 4 else null
		if i < all.size() - 1:
			ArenaRun.advance(gs.runs, id)
	check(floor_bonus == 2 and completed, "etasjebonus for etasje 1-2 og fullføring på slutten (%d)" % floor_bonus)
	check(xp_first > 0 and int(gs.flags.get("run_done_" + id, 0)) == 1, "første fullføring gir XP og registreres")
	check(not ArenaRun.advance(gs.runs, id), "ingen rom etter det siste")
	# A dungeon-style check must not complete the arena early.
	check(not gs._check_run_done(id), "arenaen fullføres rom for rom, ikke av kampene alene")
	# Replay: fresh run, less XP.
	gs._switch_run(id, "")
	gs.current_area = ""
	gs._switch_run("", id)
	gs.current_area = id
	check(int(gs.arena_info()["index"]) == 0, "ny run starter i rom 1 igjen")
	var xp_repeat := 0
	for i in all.size():
		var fights: Array = gs.arena_info()["fights"]
		if fights.is_empty():
			gs.arena_mark_done()
		else:
			for f: String in fights:
				_win_spawn(f)
		var rep: Dictionary = gs.arena_room_finished()
		if str(rep.get("heading", "")) == "ARENAEN FULLFØRT!":
			xp_repeat = int(rep["xp"])
		ArenaRun.advance(gs.runs, id)
	check(xp_repeat > 0 and xp_repeat < xp_first, "gjentatt arena gir mindre XP (%d < %d)" % [xp_repeat, xp_first])
	check(int(gs.flags.get("run_done_" + id, 0)) == 2, "arenaen kan gjentas uten grense")
	# Leaving early resets.
	gs._switch_run(id, "")
	gs._switch_run("", id)
	gs.current_area = id
	_win_spawn(gs.arena_info()["fights"][0])
	ArenaRun.advance(gs.runs, id)
	check(int(gs.arena_info()["index"]) == 1, "andre rom etter første kamp")
	gs.save_game()
	gs.load_saved_game()
	check(gs.current_area == id and int(gs.arena_info()["index"]) == 1, "lagring/lasting midt i arenaen beholder rommet")
	gs._switch_run(id, "")
	gs.current_area = ""
	gs._switch_run("", id)
	gs.current_area = id
	check(int(gs.arena_info()["index"]) == 0 and not gs.arena_info()["done"], "å gå ut tidlig nullstiller arenaen")
	# Elites are stronger and pay more.
	var m: Resource = MonsterRegistry.find("ulv")
	var normal := CombatRules.make_monster_combatant(m, 4)
	var elite := CombatRules.make_elite(CombatRules.make_monster_combatant(m, 4))
	check(elite.max_health > normal.max_health and elite.attack > normal.attack and elite.elite, "elite er sterkere")
	var c1 := BattleController.new()
	c1.setup(CombatRules.make_player_combatant(gs.character, gs.character.get_equipped_skills()), [elite], 1)
	elite.health = 0
	c1.state = BattleController.State.PLAYER_TURN
	c1._win([])
	check(int(c1.rewards["xp"]) > CombatRules.monster_xp_reward(m, 4, gs.character.level), "elite gir mer XP")


# -----------------------------------------------------------------------------
# Every fight indoors, 1-4 fights per place and 1-4 enemies per fight
# -----------------------------------------------------------------------------

func _test_fight_layout() -> void:
	var too_many_fights := []
	var bad_groups := []
	var outdoors := []
	var unknown := []
	var total := 0
	var groups := 0
	for a in AreaRegistry.get_all():
		if a.encounters.is_empty():
			continue
		# Wilds (kind 4) and towns (kind 3) hold no fights.
		if int(a.kind) in [3, 4]:
			outdoors.append(a.id)
		var arena: bool = a.layout.get("arena") is Dictionary
		if not arena and a.encounters.size() > 4:
			too_many_fights.append("%s:%d" % [a.id, a.encounters.size()])
		for e: Dictionary in a.encounters:
			var n: int = 1 + (e.get("group", []) as Array).size()
			total += 1
			if n > 1:
				groups += 1
			if n < 1 or n > 4:
				bad_groups.append("%s:%d" % [e["id"], n])
			if MonsterRegistry.find(str(e["monster"])) == null:
				unknown.append(e["id"])
			for g: Array in e.get("group", []):
				if MonsterRegistry.find(str(g[0])) == null:
					unknown.append("%s/%s" % [e["id"], g[0]])
	check(too_many_fights.is_empty(), "hvert hus/hule/dungeon har 1-4 kamper %s" % [too_many_fights])
	check(bad_groups.is_empty(), "hver kamp har 1-4 fiender %s" % [bad_groups])
	check(outdoors.is_empty(), "ingen kamper ute i villmark eller by %s" % [outdoors])
	check(unknown.is_empty(), "alle fiender i gruppene finnes %s" % [unknown])
	check(groups * 2 >= total, "de fleste kampene har flere fiender (%d av %d)" % [groups, total])
	# Variety: not every place has the same number of fights.
	var counts := {}
	for a in AreaRegistry.get_all():
		if not a.encounters.is_empty() and not (a.layout.get("arena") is Dictionary):
			counts[a.encounters.size()] = true
	check(counts.size() >= 3, "antall kamper varierer mellom stedene %s" % [counts.keys()])


## Attack first, then the enemy: single-target attacks need a target only
## while two or more enemies stand; area attacks and utilities never do.
func _test_aim_rule() -> void:
	var gs := _gs()
	gs.start_new_character("Sikt", "kriger")
	var p := CombatRules.make_player_combatant(gs.character, gs.character.get_equipped_skills())
	var foes := [CombatRules.make_monster_combatant(MonsterRegistry.find("goblin"), 3),
		CombatRules.make_monster_combatant(MonsterRegistry.find("ulv"), 3)]
	var bc := BattleController.new()
	bc.setup(p, foes, 7)
	check(bc.needs_target("attack") and bc.needs_target("skill_0"), "angrep mot én fiende krever valg av fiende i gruppekamp")
	check(not bc.needs_target("defend") and not bc.needs_target("potion") and not bc.needs_target("flee"),
		"forsvar, drikker og flukt krever ikke mål")
	foes[1].health = 0
	check(not bc.needs_target("attack"), "med én fiende igjen angripes den direkte")
	var solo := BattleController.new()
	solo.setup(CombatRules.make_player_combatant(gs.character, gs.character.get_equipped_skills()),
		CombatRules.make_monster_combatant(MonsterRegistry.find("goblin"), 3), 7)
	check(not solo.needs_target("attack"), "en-mot-en-kamp: ingen målvalg")
	var aoe: Resource = load("res://data/skills/virvelvind.tres")
	check(BattleController.is_area_skill(aoe), "virvelvind treffer alle og trenger ikke mål")


## Quests that ask for a whole place to be cleared count only a full clear.
func _test_clear_quests() -> void:
	var gs := _gs()
	gs.start_new_character("Rydder", "kriger")
	var c: RefCounted = gs.character
	for i in 3:
		c.add_xp(c.xp_to_next_level)
	c.quests.states["problemer_i_skogen"] = {"state": "completed", "progress": [5]}
	check(c.quests.status("huset_ma_ryddes", c) == "available", "rydde-oppdraget tilbys etter goblinoppdraget")
	check(c.quests.accept("huset_ma_ryddes", c), "rydde-oppdraget kan godtas")
	gs.runs = {}
	RunState.begin(gs.runs, "forlatt_hus")
	var spawns: Array = RunState.spawns_of("forlatt_hus")
	RunState.clear(gs.runs, "forlatt_hus", str(spawns[0]))
	check(not gs._check_run_done("forlatt_hus"), "én kamp vunnet er ikke ryddet")
	check(c.quests.status("huset_ma_ryddes", c) == "active", "halvveis teller ikke")
	for sp in spawns:
		RunState.clear(gs.runs, "forlatt_hus", str(sp))
	check(gs._check_run_done("forlatt_hus"), "alle kamper vunnet: huset er ryddet")
	check(c.quests.status("huset_ma_ryddes", c) == "ready", "rydde-oppdraget er klart til levering")
	check(c.quests.record_clear("ulvehiet").is_empty(), "et annet sted teller ikke")
	# Arenas count when the last room is done.
	c.quests.states["arenaens_prove"] = {"state": "active", "progress": [0]}
	check(c.quests.record_clear("provearenaen") == ["arenaens_prove"], "fullført arena teller for arenaoppdraget")
	# Every clear quest names a place with fights of its own.
	var places := 0
	for id: String in QuestRegistry.QUESTS:
		for o: Dictionary in QuestRegistry.QUESTS[id]["objectives"]:
			if str(o["type"]) == "clear":
				places += 1
				check(not RunState.spawns_of(str(o["area"])).is_empty(), "%s: %s har kamper" % [id, o["area"]])
	check(places >= 8, "mange oppdrag handler om å rydde steder (%d)" % places)


## Loot never hands out gear the hero's class cannot wear.
func _test_class_loot() -> void:
	var gs := _gs()
	gs.start_new_character("Mag", "magiker")
	var c: RefCounted = gs.character
	var Loot: GDScript = load("res://scripts/core/loot.gd")
	var ItemRegistry: GDScript = load("res://scripts/data/item_registry.gd")
	check(not Loot.usable("jernstorsverd", c) and Loot.usable("manesolvstav", c), "magikeren kan ikke bruke storsverd, men stav")
	check(Loot.usable("helsedrikk", c), "drikker passer alle")
	var rng := RandomNumberGenerator.new()
	var wrong := []
	var gear := 0
	for i in 400:
		rng.seed = i
		var id: String = Loot.pick_level_gear(10 + i % 30, [1, 1, 1], rng, c)
		if id == "":
			continue
		gear += 1
		if not Loot.usable(id, c):
			wrong.append(id)
	check(gear > 100, "det faller fortsatt utstyr (%d)" % gear)
	check(wrong.is_empty(), "bare utstyr for egen klasse faller %s" % [wrong.slice(0, 5)])
	var m: Resource = MonsterRegistry.find("goblin")
	for i in 200:
		rng.seed = 1000 + i
		for pair: Array in Loot.roll(m, 3, rng, c)["items"]:
			if not Loot.usable(str(pair[0]), c):
				wrong.append(pair[0])
	check(wrong.is_empty(), "goblin-loot gir ikke krigerutstyr til magikeren %s" % [wrong.slice(0, 5)])
