extends SceneTree
## Headless test of the battle rules: turn order, mana, skills, defend,
## potions, enemy specials, victory/level-up, defeat and saving.
##   godot --headless --path . --script res://tests/battle_rules_test.gd
## NOTE: it creates test characters and therefore OVERWRITES the local save.

const BattleController := preload("res://scripts/battle/battle_controller.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")
const ClassRegistry := preload("res://scripts/data/class_registry.gd")

var fails := 0


func check(cond: bool, label: String) -> void:
	print(("OK   " if cond else "FAIL ") + label)
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _make(cls_id: String, monster_id: String, level: int, seed_value: int = 1) -> BattleController:
	var gs: Node = root.get_node("GameState")
	gs.start_new_character("Test", cls_id)
	var cls: Resource = gs.get_class_data()
	var p := CombatRules.make_player_combatant(gs.character, gs.character.get_equipped_skills())
	var e := CombatRules.make_monster_combatant(MonsterRegistry.find(monster_id), level)
	var c := BattleController.new()
	c.setup(p, e, seed_value)
	return c


func _types(events: Array) -> Array:
	return events.map(func(ev: Dictionary) -> String: return ev["type"])


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	# 1-3: every monster can be fought to the end.
	for id in ["goblin", "ulv", "skogvokter"]:
		var m: Resource = MonsterRegistry.find(id)
		check(m != null, "monster %s finnes" % id)
		var c := _make("kriger", id, m.base_level)
		c.start()
		var guard := 0
		while not c.is_over() and guard < 200:
			guard += 1
			if c.is_player_turn():
				c.player_act("attack")
			else:
				c.enemy_act()
		check(c.is_over(), "%s: kampen ender (%s)" % [id, BattleController.State.keys()[c.state]])

	# 4: turn order by speed.
	var c4 := _make("kriger", "ulv", 4)  # kriger speed < wolf speed
	c4.start()
	check(c4.state == BattleController.State.ENEMY_TURN, "ulv (raskere) starter")
	var c4b := _make("jeger", "goblin", 2)
	c4b.start()
	check(c4b.state == BattleController.State.PLAYER_TURN, "jeger (raskere) starter mot goblin")
	check(c4b.enemy_act().is_empty(), "fienden kan ikke handle i spillerens tur")
	c4b.player_act("attack")
	check(c4b.player_act("attack").is_empty(), "spilleren kan ikke handle to ganger")

	# 5: basic attack costs no mana.
	var c5 := _make("magiker", "goblin", 2)
	c5.start()
	if not c5.is_player_turn(): c5.enemy_act()
	var mana_before := c5.player.mana
	c5.player_act("attack")
	check(c5.player.mana == mana_before, "angrep koster ikke mana")

	# 6-7: all four skills, mana cost, blocked without mana.
	for cls_id in ["kriger", "magiker", "jeger", "paladin"]:
		var c6 := _make(cls_id, "skogvokter", 10, 7)
		c6.start()
		if not c6.is_player_turn(): c6.enemy_act()
		var sk: Resource = c6.player.skills[1]
		var cost := CombatRules.skill_mana_cost(sk)
		var before := c6.player.mana
		var hp_before := c6.enemy.health
		var ev := c6.player_act("skill_1")
		check(c6.player.mana == before - cost, "%s: %s trekker %d mana" % [cls_id, sk.display_name, cost])
		var hit := _types(ev).has("hit") or _types(ev).has("miss")
		check(hit and c6.enemy.health <= hp_before, "%s: ferdigheten gjør skade" % cls_id)
		if cls_id == "paladin":
			c6.player.health -= 40
			c6.enemy_act()
			c6.player.health = mini(c6.player.health, c6.player.max_health - 40)
			var hb := c6.player.health
			c6.player_act("skill_1")
			check(c6.player.health > hb, "paladin: Hellig lys helbreder litt")
		var c7 := _make(cls_id, "goblin", 2)
		c7.start()
		if not c7.is_player_turn(): c7.enemy_act()
		c7.player.mana = cost - 1
		var r := c7.block_reason("skill_1")
		check(r.begins_with("Ikke nok mana"), "%s: blokkert uten mana (\"%s\")" % [cls_id, r])
		check(_types(c7.player_act("skill_1")) == ["blocked"], "%s: handling uten mana gir bare melding" % cls_id)
		check(c7.is_player_turn(), "%s: fortsatt spillerens tur etter blokkering" % cls_id)

	# 8: defend reduces damage (average over many rolls).
	var normal := 0
	var defended := 0
	for i in 300:
		var a := _make("kriger", "ulv", 4, i)
		a.state = BattleController.State.ENEMY_TURN
		var hp := a.player.health
		a.enemy_act()
		normal += hp - a.player.health
		var b := _make("kriger", "ulv", 4, i)
		b.state = BattleController.State.PLAYER_TURN
		b.player_act("defend")
		hp = b.player.health
		b.enemy_act()
		defended += hp - b.player.health
	check(defended < normal * 0.7, "forsvar reduserer skade (%d vs %d)" % [defended, normal])

	# 9: potions are limited.
	var c9 := _make("kriger", "goblin", 2)
	c9.start()
	check(c9.player.potions == 3, "starter med 3 helsedrikker")
	var used := 0
	for i in 6:
		c9.state = BattleController.State.PLAYER_TURN
		c9.player.health = 10
		var ev9 := c9.player_act("potion")
		if _types(ev9).has("heal"):
			used += 1
	check(used == 3 and c9.player.potions == 0, "kun 3 drikker kan brukes (%d)" % used)
	check(c9.block_reason("potion") == "Du har ingen helsedrikker igjen!", "melding når drikkene er tomme")

	# 10: enemy specials happen (and the boss charge is announced first).
	var seen := {}
	for i in 200:
		var c10 := _make("paladin", ["goblin", "ulv", "skogvokter"][i % 3], [2, 4, 10][i % 3], i)
		c10.player.max_health = 99999
		c10.player.health = 99999
		c10.round_number = 3
		for t in 6:
			c10.state = BattleController.State.ENEMY_TURN
			for ev10: Dictionary in c10.enemy_act():
				if ev10["type"] == "action" and ev10["actor"] == "enemy":
					seen[ev10["id"]] = true
				if ev10["type"] == "charge":
					seen["charge"] = true
	for id in ["villt_hogg", "kraftig_bitt", "klorsveip", "rotfangst", "skogens_vrede", "charge"]:
		check(seen.has(id), "spesialangrep sett: %s" % id)

	# 11-12: victory gives XP, level-up raises stats and restores HP/mana, saves.
	gs.start_new_character("Seier", "kriger")
	gs.pending_battle = {"monster_id": "skogvokter", "spawn_id": "skogvokter"}
	var c: RefCounted = gs.character
	c.set_health(20)
	var report: Dictionary = gs.finish_battle("victory", 20, 5, 1, {"xp": 100, "potions": 2})
	check(report["xp"] == 100 and c.level == 2, "seier gir XP og nivå opp (nivå %d)" % c.level)
	check(report["levels_gained"] == 1 and report["new_stats"]["attack"] > report["old_stats"]["attack"], "nivå opp øker stats")
	check(c.health == c.max_health and c.mana == c.max_mana, "nivå opp fyller helse og mana")
	check(c.potions == 3, "funnet drikker legges til (%d)" % c.potions)
	check(not gs.is_spawn_available("skogvokter", 240), "beseiret monster respawner ikke med en gang")
	var save: Dictionary = preload("res://scripts/core/save_system.gd").load_game()
	check(int(save.get("character", {}).get("level", 0)) == 2, "nivå lagret")

	# 13: defeat keeps progress, no XP, wakes up with half health in the village.
	gs.start_new_character("Tap", "magiker")
	c = gs.character
	c.add_xp(50)
	var xp_before: int = c.xp
	gs.pending_battle = {"monster_id": "ulv", "spawn_id": "ulv_ost_2"}
	gs.spawn_position = Vector3(19, 0, 5)
	report = gs.finish_battle("defeat", 0, 3, 2)
	check(c.xp == xp_before and c.level == 1, "tap beholder XP (ingen ny)")
	check(c.health == roundi(c.max_health * 0.5), "våkner med halv helse")
	check(gs.spawn_position == null, "tilbake til landsbyen etter tap")
	check(c.potions == 2, "brukte drikker forblir brukt")
	save = preload("res://scripts/core/save_system.gd").load_game()
	check(int(save.get("character", {}).get("health", -1)) == c.health, "tap lagret")

	# Difficulty colours.
	check(CombatRules.difficulty(1, 2) == CombatRules.Difficulty.EASY, "grønn: lavere nivå")
	check(CombatRules.difficulty(3, 2) == CombatRules.Difficulty.EVEN, "gul: +1")
	check(CombatRules.difficulty(5, 2) == CombatRules.Difficulty.HARD, "oransje: +3")
	check(CombatRules.difficulty(6, 2) == CombatRules.Difficulty.DEADLY, "rød: +4")
	# Damage is never zero.
	var weak := _make("magiker", "skogvokter", 30)
	var rng := RandomNumberGenerator.new()
	var min_dmg := 9999
	for i in 500:
		var r: Dictionary = CombatRules.roll_damage(weak.player, weak.enemy, 0.5, rng, false, 5.0, 0.0, 0.0)
		min_dmg = mini(min_dmg, r["damage"])
	check(min_dmg >= 1, "skade alltid minst 1 (%d)" % min_dmg)

	_test_skills()
	print("FAILS: ", fails)
	quit()


func _strs(list: Array) -> Array[String]:
	var out: Array[String] = []
	for v: Variant in list:
		out.append(str(v))
	return out


func _test_skills() -> void:
	var gs: Node = root.get_node("GameState")
	var ClassReg := ClassRegistry
	print("--- Angrep: styrke og mana (nivå, klasse-mana på det nivået) ---")
	for cls: Resource in ClassReg.get_all():
		var base_count := 0
		for sk: Resource in cls.skills:
			if str(sk.path) == "":
				base_count += 1
		check(base_count == 8, "%s har 8 grunnangrep" % cls.id)
		check(cls.skills.size() == 18, "%s har 10 retningsangrep i tillegg" % cls.id)
		var free := 0
		for sk: Resource in cls.skills:
			var cost := CombatRules.skill_mana_cost(sk)
			var lvl := int(sk.unlock_level)
			var pool: int = cls.max_mana + cls.mana_per_level * (lvl - 1)
			print("  %-8s nv %2d  %-18s styrke %.2f  mana %2d  (av %d)" % [cls.id, lvl, sk.display_name,
				CombatRules.skill_value(sk), cost, pool])
			if cost == 0:
				free += 1
			check(cost <= pool, "%s: %s har råd ved nivå %d" % [cls.id, sk.display_name, lvl])
		check(free >= 2, "%s har minst 2 gratis angrep" % cls.id)
	# Stronger attacks cost more.
	var kr: Resource = ClassReg.find("kriger")
	check(CombatRules.skill_mana_cost(kr.find_skill("jordskjelv")) > CombatRules.skill_mana_cost(kr.find_skill("kraftslag")),
		"sterkere angrep koster mer mana")
	check(CombatRules.skill_mana_cost(kr.find_skill("angrep")) == 0, "Angrep er gratis")

	# New hero: two attacks; levels 2 and 3 fill the slots, level 4 waits.
	gs.start_new_character("Test", "kriger")
	var c: RefCounted = gs.character
	check(c.equipped_skills == ["angrep", "kraftslag"], "ny kriger har Angrep + Kraftslag")
	c.add_xp(c.xp_to_next_level)
	check(c.level == 2 and c.equipped_skills.size() == 3 and c.recently_learned == ["dobbelthugg"], "nivå 2: Dobbelthugg lagt til")
	c.add_xp(c.xp_to_next_level)
	check(c.equipped_skills.size() == 4 and c.pending_skills.is_empty(), "nivå 3: fire angrep")
	c.add_xp(c.xp_to_next_level)
	check(c.level == 4 and c.pending_skills == ["lammende_slag"] and c.equipped_skills.size() == 4, "nivå 4: må velge (venter)")
	check(c.resolve_pending_skill("lammende_slag", 1), "kan erstatte Kraftslag")
	check(c.equipped_skills[1] == "lammende_slag" and c.pending_skills.is_empty(), "Lammende slag på plass 2")
	check(c.learned_skills.has("kraftslag"), "Kraftslag er fortsatt lært")
	# Must keep a free attack: make every other slot cost mana.
	c.equipped_skills = _strs(["angrep", "kraftslag", "rustningsknuser", "lammende_slag"])
	check(c.replace_block_reason(0, "virvelvind") != "", "kan ikke erstatte siste gratis angrep med et mana-angrep")
	check(c.replace_block_reason(0, "dobbelthugg") == "", "kan erstatte gratis med gratis")
	check(c.replace_block_reason(1, "virvelvind") == "", "kan erstatte et mana-angrep")
	# Skip keeps the current attacks.
	c.pending_skills = _strs(["virvelvind"])
	check(c.resolve_pending_skill("virvelvind", -1) and c.equipped_skills[1] == "kraftslag", "behold dagens angrep")

	# Save / load round trip.
	c.pending_skills = _strs(["jernvern"])
	var data: Dictionary = c.to_dict()
	var c2: RefCounted = c.get_script().new()
	c2.load_dict(data)
	check(c2.equipped_skills == c.equipped_skills and c2.pending_skills == ["jernvern"], "angrep lagres og lastes")
	# Old save without attacks, level 5: first four equipped, the fifth waits.
	var old := {"name": "Gammel", "class_id": "jeger", "level": 5}
	var c3: RefCounted = c.get_script().new()
	c3.load_dict(old)
	check(c3.equipped_skills == ["angrep", "presisjonsskudd", "hurtigskudd", "fellepil"], "gammel lagring: fire første angrep")
	check(c3.pending_skills == ["gjennomboring"], "gammel lagring: nivå 4-angrepet venter på valg")

	# Battle: multi-hit, stun, guard.
	gs.start_new_character("Test", "kriger")
	var p := CombatRules.make_player_combatant(gs.character, [kr.find_skill("virvelvind"), kr.find_skill("lammende_slag"), kr.find_skill("jernvern")])
	p.mana = 999
	var e := CombatRules.make_monster_combatant(MonsterRegistry.find("skogvokter"), 10)
	var b := BattleController.new()
	b.setup(p, e, 3)
	b.state = BattleController.State.PLAYER_TURN
	var ev: Array = b.player_act("skill_0")
	var strikes := _types(ev).filter(func(t: String) -> bool: return t == "hit" or t == "miss").size()
	check(strikes == 3, "Virvelvind: 3 treff/bom (%d)" % strikes)
	var stunned := 0
	for i in 60:
		b.state = BattleController.State.PLAYER_TURN
		b.enemy.stunned = false
		b.enemy.stun_immune = false
		b.enemy.health = b.enemy.max_health
		if _types(b.player_act("skill_1")).has("stun"):
			stunned += 1
	check(stunned > 3 and stunned < 25, "Lammende slag lammer av og til (boss: halv sjanse) (%d/60)" % stunned)
	b.state = BattleController.State.ENEMY_TURN
	b.enemy.stunned = true
	var hp := b.player.health
	var sev: Array = b.enemy_act()
	check(_types(sev).has("stunned") and b.player.health == hp, "lammet fiende mister turen")
	check(b.state == BattleController.State.PLAYER_TURN and b.enemy.stun_immune, "kan ikke lammes to turer på rad")
	b.player_act("skill_2")
	check(b.player.defending, "Jernvern gir forsvar etter angrepet")
