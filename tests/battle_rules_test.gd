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
	var p := CombatRules.make_player_combatant(gs.character, cls.skill)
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
		var cost := int(c6.skill.mana_cost)
		var before := c6.player.mana
		var hp_before := c6.enemy.health
		var ev := c6.player_act("skill")
		check(c6.player.mana == before - cost, "%s: %s trekker %d mana" % [cls_id, c6.skill.display_name, cost])
		var hit := _types(ev).has("hit") or _types(ev).has("miss")
		check(hit and c6.enemy.health <= hp_before, "%s: ferdigheten gjør skade" % cls_id)
		if cls_id == "paladin":
			c6.player.health -= 40
			c6.enemy_act()
			c6.player.health = mini(c6.player.health, c6.player.max_health - 40)
			var hb := c6.player.health
			c6.player_act("skill")
			check(c6.player.health > hb, "paladin: Hellig lys helbreder litt")
		var c7 := _make(cls_id, "goblin", 2)
		c7.start()
		if not c7.is_player_turn(): c7.enemy_act()
		c7.player.mana = cost - 1
		var r := c7.block_reason("skill")
		check(r.begins_with("Ikke nok mana"), "%s: blokkert uten mana (\"%s\")" % [cls_id, r])
		check(_types(c7.player_act("skill")) == ["blocked"], "%s: handling uten mana gir bare melding" % cls_id)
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

	print("FAILS: ", fails)
	quit()
