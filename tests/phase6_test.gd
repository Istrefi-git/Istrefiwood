extends SceneTree
## Headless test of phase 6: places and travel, XP curve, monsters, bosses,
## gear effects, shops, quests, chests and saving.
##   godot --headless --path . --script res://tests/phase6_test.gd
## NOTE: it creates test characters and therefore OVERWRITES the local save.

const CharacterData := preload("res://scripts/core/character_data.gd")
const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const AreaData := preload("res://scripts/data/area_data.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")
const MonsterCatalog := preload("res://scripts/data/monster_catalog.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const BattleController := preload("res://scripts/battle/battle_controller.gd")
const GearBudget := preload("res://scripts/data/gear_budget.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const LootTables := preload("res://scripts/data/loot_tables.gd")
const Loot := preload("res://scripts/core/loot.gd")
const CLASSES := ["kriger", "magiker", "jeger", "paladin"]

var fails := 0
var gs: Node


func check(cond: bool, label: String) -> void:
	print(("OK   " if cond else "FAIL ") + label)
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _new(cls_id: String, level: int = 1) -> RefCounted:
	gs.start_new_character("Test", cls_id)
	var c: RefCounted = gs.character
	c.pending_skills.clear()
	for i in level - 1:
		c.add_xp(c.xp_to_next_level)
	c.pending_skills.clear()
	return c


func _run() -> void:
	gs = root.get_node("GameState")
	_test_xp_curve()
	_test_areas()
	_test_wilds()
	_test_monsters()
	_test_balance()
	_test_bosses()
	_test_boss_persistence()
	_test_dungeons()
	_test_gear()
	_test_effects_and_sets()
	_test_shops()
	_test_quests()
	_test_chests()
	_test_free_roaming()
	_test_gear_look()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


# -----------------------------------------------------------------------------

func _test_xp_curve() -> void:
	check(CharacterData.xp_required_for_level(1) == 100, "XP: nivå 1 krever 100")
	var total := 0
	for l in range(1, 40):
		total += CharacterData.xp_required_for_level(l)
	check(total > 150000 and total < 400000, "XP: nivå 1-40 krever %d XP (oppnåelig)" % total)
	var last := 0
	var rising := true
	for l in range(1, 50):
		var v := CharacterData.xp_required_for_level(l)
		rising = rising and v > last
		last = v
	check(rising, "XP: kurven stiger for hvert nivå")
	# Old save (phase 5, x1.5 curve): level and stats kept, bar recalculated.
	var old := {"name": "Gammel", "class_id": "kriger", "level": 12, "xp": 30000, "xp_to_next_level": 8650,
		"health": 300, "max_health": 315, "mana": 70, "max_mana": 73, "attack": 37, "defense": 36, "speed": 7,
		"save_version": 2, "gold": 450, "inventory": [{"id": "helsedrikk", "count": 4}]}
	var m := CharacterData.new()
	m.load_dict(old)
	check(m.level == 12 and m.max_health == 315 and m.attack == 37, "XP: gammel lagring beholder nivå og statistikk")
	check(m.xp_to_next_level == CharacterData.xp_required_for_level(12), "XP: XP-krav regnes om etter ny kurve")
	check(m.xp < m.xp_to_next_level, "XP: lagret XP gir ikke gratis nivåer")
	check(m.gold == 450 and m.potions == 4, "XP: gull og drikker beholdes")


func _test_areas() -> void:
	var c := _new("kriger", 5)
	var fh := AreaRegistry.find("frostheim")
	check(fh != null and fh.kind == AreaData.Kind.TOWN and fh.is_town, "Område: Frostheim finnes og er en by")
	check(fh.size.x * fh.size.y > 46.0 * 46.0, "Område: Frostheim er større enn Greenvale")
	check(str(fh.parent) == "" and AreaRegistry.children_of("").has(fh), "Område: veien til Frostheim går fra Greenvale")
	check(gs.area_lock_reason("frostheim") == "", "Område: Frostheim er åpen også på nivå 5 (ingen nivålås)")
	check(gs.area_lock_reason("forlatt_hus") == "", "Område: gamle steder er fortsatt åpne")
	c = _new("kriger", 18)
	check(gs.area_lock_reason("frostheim") == "", "Område: Frostheim åpnes på nivå 18")
	var houses := ["frostheim_vapen", "frostheim_rustning", "frostheim_alkymist", "frostheim_vertshus", "frostheim_smie", "frostheim_hall"]
	var ok := true
	for id: String in houses:
		var h := AreaRegistry.find(id)
		ok = ok and h != null and str(h.parent) == "frostheim" and h.door and h.entrance_position != Vector2.ZERO
		ok = ok and h.entrance_position.distance_to(h.return_position) > 1.0
		ok = ok and not h.npcs.is_empty()
	check(ok, "Område: alle seks hus i Frostheim har dør, innside og folk")
	check(AreaRegistry.home_town("frostheim_vapen") == "frostheim", "Område: tap inne i Frostheim gir oppvåkning i Frostheim")
	check(AreaRegistry.home_town("ulvehiet") == "", "Område: tap i Greenvale gir oppvåkning i Greenvale")
	check(AreaRegistry.name_of("") == "Greenvale" and AreaRegistry.name_of("frostheim") == "Frostheim", "Område: navn på foreldreområder")
	# Every place's exit, start and circles lie inside it.
	var inside := true
	var bad := ""
	for a in AreaRegistry.get_all():
		var half: Vector2 = a.size * 0.5
		var pts: Array = [a.exit_position, a.start_position]
		for e: Dictionary in a.encounters:
			pts.append(e["position"])
		for n: Dictionary in a.npcs:
			pts.append(n["position"])
		for ch in AreaRegistry.children_of(str(a.id)):
			pts.append(ch.entrance_position)
		for p: Vector2 in pts:
			if absf(p.x) > half.x - 0.5 or absf(p.y) > half.y - 0.5:
				inside = false
				bad = "%s %s" % [a.id, p]
	check(inside, "Område: alle sirkler og folk står innenfor stedet " + bad)
	# Defeat inside Frostheim wakes the hero in Frostheim (not Greenvale).
	gs.current_area = "frostheim_smie"
	gs.pending_battle = {"monster_id": "goblin", "level": 1, "spawn_id": "t"}
	gs.finish_battle("defeat", 0, c.mana, c.potions, {}, c.mana_potions)
	check(gs.current_area == "frostheim" and c.health > 0, "Område: tap i nord - våkner i Frostheim")
	gs.current_area = ""
	# Unlocked places are remembered in the save.
	gs.flags["unlocked_frostheim"] = true
	gs.save_game()
	gs.load_saved_game()
	check(gs.get_flag("unlocked_frostheim"), "Område: opplåste steder lagres")


func _test_wilds() -> void:
	var expect := {"ravnedalen": Vector2i(10, 19), "skyggeskog": Vector2i(20, 30), "frostfjell": Vector2i(25, 40), "ruiner": Vector2i(30, 40)}
	for id: String in expect:
		var a := AreaRegistry.find(id)
		var r := AreaRegistry.level_range(a)
		var want: Vector2i = expect[id]
		check(a != null and r.x >= want.x and r.y <= want.y and r.y - r.x >= 6,
			"Villmark: %s har nivå %d-%d (ønsket %d-%d)" % [id, r.x, r.y, want.x, want.y])
	check(str(AreaRegistry.find("ravnedalen").parent) == "", "Villmark: Ravnedalen nås fra Greenvale")
	for id2: String in ["skyggeskog", "frostfjell", "ruiner"]:
		check(str(AreaRegistry.find(id2).parent) == "frostheim", "Villmark: %s nås fra Frostheim" % id2)
	var c := _new("kriger", 24)
	check(gs.area_lock_reason("skyggeskog") == "" and gs.area_lock_reason("frostfjell") == "" and gs.area_lock_reason("ruiner") == "",
		"Villmark: alle områdene er åpne uansett nivå")
	c = _new("kriger", 30)
	check(gs.area_lock_reason("frostfjell") == "", "Villmark: nivå 30 slipper inn i fjellet")


# -----------------------------------------------------------------------------
# Monsters, loot and balance
# -----------------------------------------------------------------------------

func _test_monsters() -> void:
	# Every encounter in every area has a real monster, and its level fits the area.
	var missing := []
	for a in AreaRegistry.get_all():
		for e: Dictionary in a.encounters:
			if MonsterRegistry.find(str(e["monster"])) == null:
				missing.append("%s:%s" % [a.id, e["monster"]])
	check(missing.is_empty(), "Monstre: alle monstre i områdene finnes " + str(missing))
	var wanted := {
		"skyggeskog": ["skyggeulv", "mork_goblin", "skogsand", "skyggekriger", "forbannet_jeger"],
		"frostfjell": ["frostulv", "isgolem", "fjellork", "frosttroll", "isdrageunge"],
		"ruiner": ["forbannet_ridder", "ruinvokter", "magisk_konstrukt", "gravand", "eldgammel_vokter"],
	}
	for area_id: String in wanted:
		# Phase 8: the monsters of a wild area live in the caves and ruins
		# inside it, so its whole tree of places counts.
		var present := {}
		var todo: Array = [AreaRegistry.find(area_id)]
		while not todo.is_empty():
			var place: Resource = todo.pop_back()
			for e: Dictionary in place.encounters:
				present[str(e["monster"])] = true
			todo.append_array(AreaRegistry.children_of(str(place.id)))
		var lacking: Array = wanted[area_id].filter(func(id: String) -> bool: return not present.has(id))
		check(lacking.is_empty(), "Monstre: %s har alle sine monstre %s" % [area_id, lacking])
	# Each catalogue monster is complete: name, level stats, XP, gold, loot, look.
	var bad := []
	for id: String in MonsterCatalog.all():
		var m := MonsterRegistry.find(id)
		var st := CombatRules.monster_stats_for_level(m, 30)
		var ok: bool = m.display_name != "" and m.description != "" and m.family != "" and m.actions.size() >= 2
		ok = ok and st["max_health"] > 0 and st["attack"] > 0 and st["xp_reward"] > 0
		ok = ok and not m.look.is_empty()
		var table := LootTables.find(id)
		ok = ok and table.has("gold_mult") and not table.get("drops", []).is_empty()
		for d: Dictionary in table.get("drops", []):
			ok = ok and ItemRegistry.exists(str(d["item"]))
		if not ok:
			bad.append(id)
	check(bad.is_empty(), "Monstre: alle %d nye monstre har navn, statistikk, XP, gull, loot og utseende %s" % [MonsterCatalog.all().size(), bad])
	# The level comes from the area: the same monster at the same level is
	# equally strong whatever the hero's level is.
	var m1 := MonsterRegistry.find("frostulv")
	_new("kriger", 20)
	var a1 := CombatRules.make_monster_combatant(m1, 28)
	_new("kriger", 38)
	var a2 := CombatRules.make_monster_combatant(m1, 28)
	check(a1.max_health == a2.max_health and a1.attack == a2.attack, "Monstre: nivå bestemmes av området, ikke av spilleren")
	var s25 := CombatRules.monster_stats_for_level(m1, 25)
	var s35 := CombatRules.monster_stats_for_level(m1, 35)
	check(s35["max_health"] > s25["max_health"] and s35["attack"] > s25["attack"] and s35["xp_reward"] > s25["xp_reward"],
		"Monstre: høyere nivå gir sterkere monster og mer XP")
	# XP: weak monsters give little.
	var full := CombatRules.monster_xp_reward(m1, 28, 28)
	check(CombatRules.monster_xp_reward(m1, 28, 30) == full, "XP: to nivåer under gir full XP")
	check(CombatRules.monster_xp_reward(m1, 28, 32) < full * 0.8, "XP: fire nivåer under gir mindre XP")
	check(CombatRules.monster_xp_reward(m1, 28, 40) <= ceili(full * 0.1), "XP: langt under spilleren gir nesten ingen XP")
	var goblin := MonsterRegistry.find("goblin")
	check(CombatRules.monster_xp_reward(goblin, 2, 30) <= 3, "XP: en goblin på nivå 2 gir nesten ingenting på nivå 30")
	check(CombatRules.monster_xp_reward(MonsterRegistry.find("isgolem"), 30, 30) > CombatRules.monster_xp_reward(MonsterRegistry.find("frostulv"), 30, 30),
		"XP: tøffere monstre gir mer XP")
	var boss := MonsterRegistry.find("isdrageunge")
	check(CombatRules.monster_xp_reward(boss, 38, 38) > full * 2, "XP: Isdrageungen gir mye XP")
	# Difficulty colours (unchanged rules).
	check(CombatRules.difficulty(29, 30) == CombatRules.Difficulty.EASY and CombatRules.difficulty(31, 30) == CombatRules.Difficulty.EVEN
		and CombatRules.difficulty(33, 30) == CombatRules.Difficulty.HARD and CombatRules.difficulty(34, 30) == CombatRules.Difficulty.DEADLY,
		"Farger: grønn, gul, oransje og rød som før")
	# Loot: gold grows with the level, drops are real items.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var c := _new("jeger", 30)
	var gold_low := 0
	var gold_high := 0
	var items := {}
	for i in 400:
		gold_low += int(Loot.roll(m1, 25, rng, c)["gold"])
		var l := Loot.roll(m1, 35, rng, c)
		gold_high += int(l["gold"])
		for pair: Array in l["items"]:
			items[pair[0]] = int(items.get(pair[0], 0)) + int(pair[1])
	check(gold_high > gold_low and gold_low > 400 * 20, "Loot: gull etter nivå (%d / %d per kamp)" % [gold_low / 400, gold_high / 400])
	check(int(items.get("frostpels", 0)) > 150 and int(items.get("frostpels", 0)) < 290, "Loot: frostpels faller ofte (%d av 400)" % int(items.get("frostpels", 0)))


## The hero for balance runs: a level-`level` character of `cls_id` in a
## full set of Uvanlig gear of `gear_level` (gear_budget.gd), with its four
## best attacks, 5 health potions and 3 mana potions.
func _hero(cls_id: String, level: int, gear_level: int) -> RefCounted:
	var c := _new(cls_id, level)
	var learned: Array[String] = c.learned_skills.duplicate()
	c.equipped_skills = learned.slice(maxi(0, learned.size() - 4))
	var p := CombatRules.make_player_combatant(c, c.get_equipped_skills())
	var g := GearBudget.full_set(cls_id, gear_level, 1)
	p.max_health += roundi(g["max_health"])
	p.health = p.max_health
	p.max_mana += roundi(g["max_mana"])
	p.mana = p.max_mana
	p.attack += roundi(g["attack"])
	p.defense += roundi(g["defense"])
	p.speed += roundi(g["speed"])
	p.potions = 5
	p.mana_potions = 3
	return p


## Simple sensible player: potion when low, otherwise the attack with the
## best expected damage it can pay for.
func _player_choice(bc: RefCounted) -> String:
	var p = bc.player
	var boss: bool = bc.monster != null and bc.monster.is_boss
	if p.health < p.max_health * (0.4 if boss else 0.33) and p.potions > 0:
		return "potion"
	# A charged blow is announced a turn ahead: brace for it.
	if bc.enemy_charging() and p.health < p.max_health * 0.85:
		return "defend"
	var best := "attack"
	var best_value := -1.0
	for i in p.skills.size():
		var sk: Resource = p.skills[i]
		var action: String = BattleController.skill_action(i)
		if bc.block_reason(action) != "":
			continue
		var v := CombatRules.expected_damage(p, bc.enemy, float(sk.power), sk.is_magic(), float(sk.defense_ignore)) \
			* maxi(1, int(sk.hits)) * minf(1.0, float(sk.accuracy))
		if float(sk.heal_percent) > 0.0 and p.health < p.max_health * 0.7:
			v += p.max_health * float(sk.heal_percent)
		v -= CombatRules.skill_mana_cost(sk) * 0.15
		if v > best_value:
			best_value = v
			best = action
	if best == "attack" and p.mana < p.max_mana * 0.15 and p.mana_potions > 0:
		return "mana_potion"
	return best


## Runs `n` fights. Returns {win, turns, lost (share of health), potions}.
func _simulate(cls_id: String, monster_id: String, mlevel: int, hlevel: int, n: int, seed0: int = 0) -> Dictionary:
	var m := MonsterRegistry.find(monster_id)
	var wins := 0
	var turns := 0
	var lost := 0.0
	var potions := 0
	var template := _hero(cls_id, hlevel, hlevel)
	for i in n:
		var p = CombatRules.make_player_combatant(gs.character, template.skills)
		for k in ["max_health", "max_mana", "attack", "defense", "speed", "potions", "mana_potions"]:
			p.set(k, template.get(k))
		p.health = p.max_health
		p.mana = p.max_mana
		var bc := BattleController.new()
		bc.setup(p, CombatRules.make_monster_combatant(m, mlevel), seed0 + i)
		bc.start()
		var guard := 0
		while not bc.is_over() and guard < 300:
			guard += 1
			if bc.is_player_turn():
				bc.player_act(_player_choice(bc))
			else:
				bc.enemy_act()
		if bc.state == BattleController.State.VICTORY:
			wins += 1
			turns += bc.round_number
			lost += 1.0 - float(p.health) / float(p.max_health)
			potions += 5 - p.potions
	return {"win": float(wins) / n, "turns": float(turns) / maxi(1, wins), "lost": lost / maxi(1, wins),
		"potions": float(potions) / maxi(1, wins)}


func _test_balance() -> void:
	var n := 60
	var normals := ["skyggeulv", "mork_goblin", "skogsand", "skyggekriger", "forbannet_jeger", "frostulv", "fjellork",
		"isgolem", "frosttroll", "forbannet_ridder", "ruinvokter", "magisk_konstrukt", "gravand", "rover",
		"goblinsjaman", "goblinkriger", "gruvegoblin", "grotteedderkopp", "mork_gruvearbeider", "steinmonster",
		"skyggeprest", "mork_magiker", "tempelvokter"]
	var worst_win := 1.0
	var worst := ""
	var turns_sum := 0.0
	var lost_sum := 0.0
	var count := 0
	var lines := []
	for cls_id: String in CLASSES:
		for i in normals.size():
			var id: String = normals[i]
			var lv: int = 14 if id in ["rover", "goblinsjaman", "goblinkriger"] else [24, 28, 34, 38][i % 4]
			var r := _simulate(cls_id, id, lv, lv, n, i * 1000)
			turns_sum += r["turns"]
			lost_sum += r["lost"]
			count += 1
			if r["win"] < worst_win:
				worst_win = r["win"]
				worst = "%s mot %s nv %d" % [cls_id, id, lv]
			if r["win"] < 0.97 or r["lost"] > 0.55:
				lines.append("  %s/%s nv%d: seier %.0f%%, %.1f runder, %.0f%% helse" % [cls_id, id, lv, r["win"] * 100, r["turns"], r["lost"] * 100])
	for l: String in lines:
		print(l)
	print("  Snitt likt nivå: %.1f runder, %.0f%% helse tapt" % [turns_sum / count, lost_sum / count * 100])
	check(worst_win >= 0.9, "Balanse: alle klasser vinner over vanlige monstre på samme nivå (verst %.0f%%: %s)" % [worst_win * 100, worst])
	check(turns_sum / count > 3.0 and turns_sum / count < 7.5, "Balanse: en vanlig kamp tar 3-7 runder (%.1f)" % (turns_sum / count))
	check(lost_sum / count > 0.12 and lost_sum / count < 0.45, "Balanse: en vanlig kamp koster litt helse (%.0f%%)" % (lost_sum / count * 100))
	# Colours mean something: orange is risky, red is really dangerous.
	var even := 0.0
	var orange := 0.0
	var red := 0.0
	var even_lost := 0.0
	var orange_lost := 0.0
	for cls_id: String in CLASSES:
		for id: String in ["frostulv", "skyggekriger", "isgolem"]:
			var e := _simulate(cls_id, id, 30, 30, n, 7)
			var o := _simulate(cls_id, id, 33, 30, n, 7)
			var r := _simulate(cls_id, id, 35, 30, n, 7)
			even += e["win"]
			orange += o["win"]
			red += r["win"]
			even_lost += e["lost"]
			orange_lost += o["lost"]
	print("  Seier likt/oransje/rødt: %.0f%% / %.0f%% / %.0f%%" % [even / 12 * 100, orange / 12 * 100, red / 12 * 100])
	check(orange_lost > even_lost * 1.3, "Balanse: oransje monstre koster mer helse enn gule")
	check(red / 12 < even / 12 - 0.15, "Balanse: røde monstre er virkelig farlige (%.0f%% seier)" % (red / 12 * 100))


# -----------------------------------------------------------------------------
# Del 4-5: bosses, dungeons and secrets
# -----------------------------------------------------------------------------

func _boss_fight(monster_id: String, level: int, cls_id: String = "kriger") -> RefCounted:
	var template := _hero(cls_id, level, level)
	var p = CombatRules.make_player_combatant(gs.character, template.skills)
	for k in ["max_health", "max_mana", "attack", "defense", "speed", "potions", "mana_potions"]:
		p.set(k, template.get(k))
	p.health = p.max_health
	p.mana = p.max_mana
	var bc := BattleController.new()
	bc.setup(p, CombatRules.make_monster_combatant(MonsterRegistry.find(monster_id), level), 42)
	bc.start()
	if not bc.is_player_turn():
		bc.enemy_act()
	return bc


func _types(events: Array) -> Array:
	var out := []
	for e: Dictionary in events:
		out.append(str(e.get("type", "")))
	return out


func _test_bosses() -> void:
	# Gruvens herre: a helper at 2/3 health, rage below 1/3.
	var bc := _boss_fight("gruvens_herre", 30)
	var base_attack: int = bc.enemy.attack
	bc.player.health = bc.player.max_health * 10
	bc.player.max_health = bc.player.health
	bc.enemy.health = int(bc.enemy.max_health * 0.62)
	var ev: Array = bc.player_act(BattleController.ACTION_ATTACK)
	check("phase" in _types(ev) and "summon" in _types(ev), "Gruvens herre: fase 2 ved 2/3 helse kaller inn en gruvegoblin")
	var helper_hits := 0
	var gone := false
	for i in 4:
		if bc.is_over():
			break
		var ev2: Array = bc.enemy_act()
		if "summon_attack" in _types(ev2):
			helper_hits += 1
		if "summon_gone" in _types(ev2):
			gone = true
		if bc.is_player_turn():
			bc.player_act(BattleController.ACTION_DEFEND)
	check(helper_hits == 3 and gone, "Gruvens herre: hjelperen angriper i 3 runder og forsvinner (%d)" % helper_hits)
	bc.enemy.health = int(bc.enemy.max_health * 0.3)
	if not bc.is_player_turn():
		bc.enemy_act()
	ev = bc.player_act(BattleController.ACTION_DEFEND)
	ev = bc.enemy_act()
	if bc.is_player_turn():
		ev = bc.player_act(BattleController.ACTION_ATTACK)
	check(bc.enemy.attack >= base_attack * 1.15, "Gruvens herre: blir farligere under 1/3 helse (%d -> %d)" % [base_attack, bc.enemy.attack])

	# Den falne vokteren: a shield that eats damage first.
	bc = _boss_fight("den_falne_vokteren", 40, "magiker")
	bc.player.max_health *= 10
	bc.player.health = bc.player.max_health
	bc.enemy.health = int(bc.enemy.max_health * 0.65)
	ev = bc.player_act(BattleController.ACTION_ATTACK)
	check("shield_up" in _types(ev) and bc.shield_left() > 0, "Den falne vokteren: skjold i fase 2 (%d)" % bc.shield_left())
	var shield_before: int = bc.shield_left()
	var hp_before: int = bc.enemy.health
	if not bc.is_player_turn():
		bc.enemy_act()
	if bc.is_player_turn() and bc.shield_left() > 0:
		shield_before = bc.shield_left()
		ev = bc.player_act(BattleController.ACTION_ATTACK)
		if "shield_hit" in _types(ev):
			check(bc.shield_left() < shield_before, "Den falne vokteren: skjoldet tar skaden først")
			check(bc.enemy.health == hp_before or bc.shield_left() == 0, "Den falne vokteren: helsen er urørt så lenge skjoldet holder")
	# The shield fades after a few turns even if it is not broken.
	var faded := false
	for i in 6:
		if bc.is_over():
			break
		if bc.is_player_turn():
			bc.player_act(BattleController.ACTION_DEFEND)
		else:
			if "shield_down" in _types(bc.enemy_act()):
				faded = true
	check(faded or bc.shield_left() == 0, "Den falne vokteren: skjoldet forsvinner etter noen runder")

	# Bosses are a real fight for a hero of their level, but winnable.
	for boss: Array in [["gruvens_herre", 30], ["den_falne_vokteren", 40]]:
		var win := 0.0
		var worst := 1.0
		var turns := 0.0
		for cls_id: String in CLASSES:
			var r := _simulate(cls_id, boss[0], boss[1], boss[1], 40, 300)
			win += r["win"]
			worst = minf(worst, r["win"])
			turns += r["turns"]
			print("  %s nv%d mot %s: seier %.0f%%, %.1f runder, %.0f%% helse, %.1f drikker" % [cls_id, boss[1], boss[0],
				r["win"] * 100, r["turns"], r["lost"] * 100, r["potions"]])
		check(win / 4.0 >= 0.7 and worst >= 0.45, "Boss %s: kan vinnes av alle klasser på riktig nivå (snitt %.0f%%, verst %.0f%%)" % [boss[0], win / 4.0 * 100, worst * 100])
		check(win / 4.0 < 1.0, "Boss %s: er en ekte utfordring (ikke 100%% seier for alle)" % boss[0])
		check(turns / 4.0 >= 8.0, "Boss %s: en lang kamp (%.1f runder)" % [boss[0], turns / 4.0])


func _test_boss_persistence() -> void:
	_new("kriger", 30)
	var m := MonsterRegistry.find("gruvens_herre")
	check(m.is_boss and m.respawn_seconds >= 600, "Gruvens herre er en boss som kommer tilbake etter lang tid")
	check(gs.is_spawn_available("gd_boss", m.respawn_seconds), "Bossen er der før den er slått")
	gs.pending_battle = {"monster_id": "gruvens_herre", "level": 30, "spawn_id": "gd_boss",
		"return_position": Vector3.ZERO, "arena": "mine"}
	gs.in_battle = true
	gs.finish_battle("victory", 100, 20, 2, {"xp": 10, "gold": 5, "items": []})
	gs.in_battle = false
	check(gs.get_flag("boss_gruvens_herre"), "Seier gir flagget boss_gruvens_herre")
	check(not gs.is_spawn_available("gd_boss", m.respawn_seconds), "Bossen er borte rett etter seieren")
	gs.save_game()
	gs.defeated_spawns.clear()
	gs.load_saved_game()
	check(gs.get_flag("boss_gruvens_herre") and int(gs.flags.get("boss_count_gruvens_herre", 0)) == 1,
		"Bossflagg og antall overlever lagring og lasting")
	check(not gs.is_spawn_available("gd_boss", m.respawn_seconds), "Bossen kommer ikke tilbake ved å laste spillet på nytt")
	check(gs.boss_respawn_left("gd_boss", m.respawn_seconds) > m.respawn_seconds - 60, "Tid til bossen er tilbake telles")
	gs.flags["boss_time_gd_boss"] = Time.get_unix_time_from_system() - m.respawn_seconds - 5
	check(gs.is_spawn_available("gd_boss", m.respawn_seconds), "Bossen kommer tilbake når tiden er ute")
	check(gs.get_flag("boss_gruvens_herre"), "Flagget for slått boss blir stående for alltid")


func _test_dungeons() -> void:
	var Builder := load("res://scripts/world/dungeon_builder.gd")
	var ranges := {"gruve": [20, 30], "gruvedypet": [20, 30], "skyggetempel": [30, 40], "helligdom": [30, 40]}
	for id: String in ranges:
		var area: Resource = AreaRegistry.find(id)
		check(area != null, "Dungeon %s finnes" % id)
		if area == null:
			continue
		var b: Node3D = Builder.new()
		b.set("area", area)
		var spots := {"start": area.start_position, "utgang": area.exit_position}
		for e: Dictionary in area.encounters:
			spots["kamp " + str(e["id"])] = e["position"]
		for c: Dictionary in area.chests:
			spots["kiste " + str(c["id"])] = c["position"]
		for pk: Dictionary in area.pickups:
			spots["ting " + str(pk["id"])] = pk["position"]
		for n: Dictionary in area.npcs:
			spots["npc " + str(n["id"])] = n["position"]
		for ch in AreaRegistry.children_of(id):
			spots["inngang " + str(ch.id)] = ch.entrance_position
		var bad := []
		for key: String in spots:
			if not b.call("is_walkable", spots[key]):
				bad.append(key)
		check(bad.is_empty(), "%s: alt ligger på gulvet (%s)" % [id, str(bad)])
		var secrets: Array = area.layout.get("secrets", [])
		check(secrets.size() >= 1, "%s har en hemmelig vegg" % id)
		for sc: Dictionary in secrets:
			check(b.call("is_walkable", sc["at"]), "%s: hemmelig vegg %s står i en gang" % [id, sc["id"]])
			var hidden_has_chest := false
			for c: Dictionary in area.chests:
				for r: Dictionary in area.layout["rooms"]:
					if str(r["id"]) in sc["hidden"] and Rect2(Vector2(r["c"]) - Vector2(r["s"]) * 0.5, r["s"]).has_point(c["position"]):
						hidden_has_chest = true
			check(hidden_has_chest, "%s: det skjulte rommet bak %s har en kiste" % [id, sc["id"]])
		# Monster levels belong to the place, not to the hero.
		var lo := 99
		var hi := 0
		for e: Dictionary in area.encounters:
			lo = mini(lo, int(e["level"]))
			hi = maxi(hi, int(e["level"]))
		check(lo >= ranges[id][0] and hi <= ranges[id][1], "%s: monsternivå %d-%d passer stedet (%d-%d)" % [id, lo, hi, ranges[id][0], ranges[id][1]])
		b.free()
	var deep: Resource = AreaRegistry.find("gruvedypet")
	var has_boss := false
	var boss_chest := false
	for e: Dictionary in deep.encounters:
		if str(e["monster"]) == "gruvens_herre":
			has_boss = true
	for c: Dictionary in deep.chests:
		if str(c.get("tier", "")) == "boss" and str(c.get("boss", "")) == "gd_boss":
			boss_chest = true
	check(has_boss and boss_chest, "Gruvedypet: Gruvens herre har bosshall og bosskiste")
	check(str(deep.parent) == "gruve" and str(AreaRegistry.find("gruve").parent) == "skyggeskog",
		"Gruven nås fra Skyggenes skog, og dypet fra gruven")
	check(int(deep.requires_level) > int(AreaRegistry.find("gruve").requires_level), "Gruvedypet krever høyere nivå enn gruven")
	var inner: Resource = AreaRegistry.find("helligdom")
	var temple_boss := false
	var temple_chest := false
	for e: Dictionary in inner.encounters:
		if str(e["monster"]) == "den_falne_vokteren" and int(e["level"]) == 40:
			temple_boss = true
	for c: Dictionary in inner.chests:
		if str(c.get("tier", "")) == "boss" and str(c.get("boss", "")) == "hd_boss":
			temple_chest = true
	check(temple_boss and temple_chest, "Den indre helligdommen: Den falne vokteren (nivå 40) med bosskiste")
	check(str(inner.parent) == "skyggetempel" and str(AreaRegistry.find("skyggetempel").parent) == "ruiner",
		"Skyggetempelet nås fra De gamle ruinene, og helligdommen fra tempelet")
	check(str(AreaRegistry.find("skyggetempel").theme) == "tempel" and str(AreaRegistry.find("gruve").theme) == "gruve",
		"Gruven og tempelet har hvert sitt utseende")
	# Secret walls: the flag is saved, and an opened wall stays open.
	_new("kriger", 22)
	gs.flags["secret_gruve_lagervegg"] = true
	gs.save_game()
	gs.flags.clear()
	gs.load_saved_game()
	check(gs.get_flag("secret_gruve_lagervegg"), "En åpnet hemmelig vegg huskes etter lasting")


# -----------------------------------------------------------------------------
# Del 6: gear, effects, sets and shops
# -----------------------------------------------------------------------------

func _test_gear() -> void:
	var ItemRegistry := load("res://scripts/data/item_registry.gd")
	var ItemCatalog := load("res://scripts/data/item_catalog.gd")
	var GearCatalog := load("res://scripts/data/gear_catalog.gd")
	var missing := []
	var weaker := []
	for class_id: String in CLASSES:
		var slots: Array = GearCatalog.CLASS_GEAR[class_id].keys()
		for slot: String in slots:
			var last := -1
			for level: int in [10, 15, 20, 25, 30, 35, 40]:
				var item = ItemRegistry.find("%s_%s_%d" % [class_id, slot, level])
				if item == null:
					missing.append("%s_%s_%d" % [class_id, slot, level])
					continue
				var power := 0
				for k: String in ["attack", "defense", "max_health", "max_mana", "speed"]:
					power += item.bonus(k)
				if power <= last:
					weaker.append(item.id)
				last = power
	check(missing.is_empty(), "Utstyr: alle klasser har alle plasser på nivå 10-40 (%s)" % str(missing))
	check(weaker.is_empty(), "Utstyr: hvert nivå er sterkere enn det forrige (%s)" % str(weaker))
	var named := ["Frostbitt", "Isstormens storsverd", "Fjellknuseren", "Vinterens arkanstav", "Frostkrystallens stav",
		"Nordlyssepteret", "Vintervindens bue", "Isjegeren", "Den hvite ørns bue", "Frostlysets klinge",
		"Den evige vokters sverd", "Nordlysets hellige klinge"]
	var found := 0
	for item in ItemRegistry.get_all():
		if item.display_name in named and item.category == "vapen" and not item.effects.is_empty():
			found += 1
	check(found == named.size(), "Utstyr: alle %d navngitte våpen finnes, med effekter (%d)" % [named.size(), found])
	# Nothing above level 70, and new gear is not old gear with a new name.
	var old_names := {}
	var old_stats := {}
	for id: String in ItemCatalog.ITEMS:
		old_names[str(ItemCatalog.ITEMS[id]["name"])] = true
		if ItemCatalog.ITEMS[id].has("stats"):
			old_stats[str(ItemCatalog.ITEMS[id]["cat"]) + str(ItemCatalog.ITEMS[id]["stats"])] = id
	var too_high := []
	var copies := []
	var names := {}
	var dup_names := []
	for id: String in GearCatalog.items():
		var d: Dictionary = GearCatalog.items()[id]
		if int(d["level"]) > 70:  # phase 10: Askelandet goes to 70
			too_high.append(id)
		if old_names.has(str(d["name"])) or old_stats.has(str(d["cat"]) + str(d["stats"])):
			copies.append(id)
		if names.has(str(d["name"])):
			dup_names.append(str(d["name"]))
		names[str(d["name"])] = true
	check(too_high.is_empty(), "Utstyr: ingenting over nivå 70")
	check(copies.is_empty(), "Utstyr: ingen gjenbruk av Greenvale-utstyr med nytt navn (%s)" % str(copies))
	check(dup_names.is_empty(), "Utstyr: alle navn er unike (%s)" % str(dup_names))
	# Greenvale stays capped: no monster up to level 20 drops gear above 20,
	# and named, set and rare gear never drops at random.
	var Loot := load("res://scripts/core/loot.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var over := 0
	var special := 0
	for i in 400:
		var lv := 10 + i % 11
		var id: String = Loot.pick_level_gear(lv, [10, 40, 30, 15, 5], rng, null)
		var item = ItemRegistry.find(id) if id != "" else null
		if item != null and item.level_required > lv:
			over += 1
		var lv2 := 20 + i % 21
		var id2: String = Loot.pick_level_gear(lv2, [10, 40, 30, 15, 5], rng, null)
		var item2 = ItemRegistry.find(id2) if id2 != "" else null
		if item2 != null and item2.no_drop:
			special += 1
	check(over == 0, "Utstyr: monstre slipper aldri utstyr over sitt eget nivå (Greenvale maks 20)")
	check(special == 0, "Utstyr: navngitte våpen og sett slippes bare av bosser og kister")
	# The mine boss always gives a piece of Gruveherrens arv.
	var m := MonsterRegistry.find("gruvens_herre")
	var arv := 0
	for i in 20:
		rng.seed = 500 + i
		var r: Dictionary = CombatRules.roll_rewards(m, 30, rng, _new("kriger", 30))
		for pair: Array in r["items"]:
			if str(pair[0]).begins_with("gruveherrens_") and str(pair[0]) != "gruveherrens_hjerte":
				arv += 1
	check(arv == 20, "Gruvens herre gir alltid en del av Gruveherrens arv (%d/20)" % arv)


func _test_effects_and_sets() -> void:
	var c := _new("kriger", 35)
	var m := MonsterRegistry.find("frosttroll")
	var e = CombatRules.make_monster_combatant(m, 35)
	var plain = CombatRules.make_player_combatant(c, c.get_equipped_skills())
	var base_dmg := CombatRules.expected_damage(plain, e, 1.0)
	c.equipment.slots["vapen"] = "fjellknuseren"
	var p = CombatRules.make_player_combatant(c, c.get_equipped_skills())
	check(float(p.effects.get("crit", 0.0)) > 0.0, "Effekt: kritisk treff fra Fjellknuseren")
	var with_fx := CombatRules.expected_damage(p, e, 1.0)
	var fx_only: float = CombatRules.gear_damage_factor(p, e, false)
	check(absf(fx_only - 1.2) < 0.01 and with_fx > base_dmg, "Effekt: Fjellknuseren gjør +20 %% mot kjemper (faktor %.2f)" % fx_only)
	var wolf = CombatRules.make_monster_combatant(MonsterRegistry.find("frostulv"), 35)
	check(absf(CombatRules.gear_damage_factor(p, wolf, false) - 1.0) < 0.01, "Effekt: bonusen gjelder bare riktig monstertype")
	# Frost and magic.
	var mg := _new("magiker", 35)
	mg.equipment.slots["vapen"] = "vinterens_arkanstav"
	var pm = CombatRules.make_player_combatant(mg, mg.get_equipped_skills())
	check(absf(CombatRules.gear_damage_factor(pm, wolf, true) - 1.15) < 0.01 and absf(CombatRules.gear_damage_factor(pm, wolf, false) - 1.05) < 0.01,
		"Effekt: frostskade på alle treff, magisk skade bare på magi")
	# Lifesteal heals in battle.
	var pal := _new("paladin", 35)
	pal.equipment.slots["vapen"] = "frostlysets_klinge"
	var pp = CombatRules.make_player_combatant(pal, pal.get_equipped_skills())
	pp.health = pp.max_health / 2
	var bc := BattleController.new()
	bc.setup(pp, CombatRules.make_monster_combatant(MonsterRegistry.find("frostulv"), 30), 3)
	bc.start()
	if not bc.is_player_turn():
		bc.enemy_act()
	var healed := false
	for i in 6:
		if bc.is_over():
			break
		if bc.is_player_turn():
			for ev: Dictionary in bc.player_act(BattleController.ACTION_ATTACK):
				if str(ev["type"]) == "heal" and str(ev["target"]) == "player":
					healed = true
		else:
			bc.enemy_act()
	check(healed, "Effekt: Frostlysets klinge leger ved treff")
	# Extra defense.
	var def_before: int = CombatRules.make_player_combatant(pal, pal.get_equipped_skills()).defense
	pal.equipment.slots["vapen"] = "nordlysets_hellige_klinge"
	var def_after: int = CombatRules.make_player_combatant(pal, pal.get_equipped_skills()).defense
	check(def_after > def_before, "Effekt: ekstra forsvar (%d -> %d)" % [def_before, def_after])
	# Sets: two pieces give stats, four give effects.
	var k := _new("kriger", 35)
	var before: Dictionary = k.get_total_stats()
	k.equipment.slots["hjelm"] = "isstorm_hjelm"
	var one: Dictionary = k.get_total_stats()
	k.equipment.slots["brystpanser"] = "isstorm_brystpanser"
	var two: Dictionary = k.get_total_stats()
	var item_bonus: int = load("res://scripts/data/item_registry.gd").find("isstorm_brystpanser").bonus("attack")
	check(int(two["attack"]) - int(one["attack"]) == item_bonus + 10, "Sett: 2 deler gir +10 angrep")
	check(k.get_effects().is_empty(), "Sett: ingen effekt før 4 deler")
	k.equipment.slots["hansker"] = "isstorm_hansker"
	k.equipment.slots["vapen"] = "isstormens_storsverd"
	var fx: Dictionary = k.get_effects()
	check(float(fx.get("frost", 0.0)) >= 0.24 and float(fx.get("crit", 0.0)) >= 0.09, "Sett: 4 deler gir frost og kritisk treff (%s)" % str(fx))
	check(int(before["attack"]) < int(two["attack"]), "Sett: bonusen vises i stats")
	# Sets and effects survive saving.
	gs.character = k
	gs.save_game()
	gs.load_saved_game()
	check(float(gs.character.get_effects().get("frost", 0.0)) >= 0.24, "Sett og effekter overlever lagring og lasting")


func _test_shops() -> void:
	var ShopCatalog := load("res://scripts/data/shop_catalog.gd")
	var ItemRegistry := load("res://scripts/data/item_registry.gd")
	var bad := []
	var counts := {}
	for shop_id: String in ["frostheim_vapen", "frostheim_rustning", "frostheim_smed", "frostheim_alkymist", "frostheim_vertshus"]:
		var wares: Array = ShopCatalog.wares(shop_id)
		counts[shop_id] = wares.size()
		for id: String in wares:
			var item = ItemRegistry.find(id)
			if item.level_required > 40 or item.no_drop or (item.is_equipment() and item.level_required < 20):
				bad.append(id)
	check(bad.is_empty(), "Butikk: Frostheims butikker selger bare nivå 20-40, aldri boss- eller settutstyr (%s)" % str(bad))
	check(counts["frostheim_vapen"] == 20 and counts["frostheim_rustning"] == 105 and counts["frostheim_smed"] == 30,
		"Butikk: våpen, rustning og smie har varer for alle klasser (%s)" % str(counts))
	check(counts["frostheim_alkymist"] >= 2, "Butikk: alkymisten selger drikker")
	# The shopkeepers are linked to their shops.
	var linked := 0
	for area_id: String in ["frostheim_vapen", "frostheim_rustning", "frostheim_alkymist", "frostheim_vertshus", "frostheim_smie"]:
		for n: Dictionary in AreaRegistry.find(area_id).npcs:
			if ShopCatalog.exists(str(n.get("shop", ""))):
				linked += 1
	check(linked == 5, "Butikk: alle fem butikkene i Frostheim har en handelsmann (%d)" % linked)
	# Buying and selling.
	var c := _new("jeger", 26)
	c.gold = 0
	check(ShopCatalog.buy(c, "jeger_vapen_25") != "", "Butikk: kan ikke kjøpe uten gull")
	var price: int = ShopCatalog.price(ItemRegistry.find("jeger_vapen_25"))
	c.gold = price + 5
	check(ShopCatalog.buy(c, "jeger_vapen_25") == "" and c.gold == 5 and c.inventory.count_of("jeger_vapen_25") == 1,
		"Butikk: kjøp trekker gull og legger varen i sekken")
	gs.save_game()
	gs.load_saved_game()
	c = gs.character
	check(c.gold == 5 and c.inventory.count_of("jeger_vapen_25") == 1, "Butikk: kjøpet er lagret (kan ikke angres eller dobles ved lasting)")
	var idx := -1
	for i in c.inventory.entries.size():
		if str(c.inventory.entries[i]["id"]) == "jeger_vapen_25":
			idx = i
	var got: int = ShopCatalog.sell(c, idx)
	check(got > 0 and got < price and c.inventory.count_of("jeger_vapen_25") == 0 and c.gold == 5 + got,
		"Butikk: salg gir en fjerdedel av verdien (%d av %d)" % [got, price])
	c.gold = 1000
	c.potions = c.MAX_POTIONS
	check(ShopCatalog.buy(c, "helsedrikk") != "", "Butikk: kan ikke bære mer enn %d helsedrikker" % c.MAX_POTIONS)
	c.set_health(1)
	check(ShopCatalog.rest(c, "frostheim_vertshus") == "" and c.health == c.get_max_health(), "Vertshus: et rom gir full helse")
	check(ShopCatalog.rest(c, "frostheim_vapen") != "", "Bare vertshuset har senger")


func _test_quests() -> void:
	var QuestRegistry := load("res://scripts/data/quest_registry.gd")
	var QuestCatalog := load("res://scripts/data/quest_catalog.gd")
	var phase6: Array = ["graapels_jakt", "grimtanns_fall", "veien_nordover", "skygger_i_skogen",
		"den_savnede_gruvearbeideren", "malm_til_smia", "gruvens_herre", "ulvepels_til_vinteren",
		"trollet_ved_passet", "isdragens_unge", "solveigs_essens", "runene_i_ruinene", "templets_siste_vokter"]
	var missing := []
	for id: String in phase6:
		if QuestRegistry.find(id).is_empty():
			missing.append(id)
	check(missing.is_empty() and phase6.size() >= 10, "Oppdrag: %d nye oppdrag i fase 6 (mangler %s)" % [phase6.size(), str(missing)])
	# Every person, monster, item and place a quest names exists.
	var npc_ids := {"maren": true}
	var main_scene := FileAccess.get_file_as_string("res://scenes/main.tscn")
	for id: String in ["vakt", "jeger", "smed", "ingrid"]:
		if main_scene.contains('npc_id = "%s"' % id):
			npc_ids[id] = true
	for area: Resource in AreaRegistry.get_all():
		for n: Dictionary in area.npcs:
			npc_ids[str(n.get("id", ""))] = true
	var bad := []
	var dialogue_ok := true
	for id: String in QuestRegistry.all_ids():
		var q: Dictionary = QuestRegistry.find(id)
		for who: String in [str(q["giver"]), str(q.get("turn_in", q["giver"]))]:
			if not npc_ids.has(who) or not QuestCatalog.NPC_NAMES.has(who):
				bad.append("%s: person %s" % [id, who])
		for o: Dictionary in q["objectives"]:
			match str(o["type"]):
				"kill":
					if MonsterRegistry.find(str(o["monster"])) == null:
						bad.append("%s: monster %s" % [id, o["monster"]])
				"collect":
					if ItemRegistry.find(str(o["item"])) == null:
						bad.append("%s: item %s" % [id, o["item"]])
				"talk":
					if not npc_ids.has(str(o["npc"])):
						bad.append("%s: talk %s" % [id, o["npc"]])
				"visit":
					if AreaRegistry.find(str(o["area"])) == null:
						bad.append("%s: area %s" % [id, o["area"]])
				"clear":
					# Must be a place that holds a run of its own (its root).
					var RunState: GDScript = load("res://scripts/core/run_state.gd")
					if AreaRegistry.find(str(o["area"])) == null or RunState.root_of(str(o["area"])) != str(o["area"]):
						bad.append("%s: clear %s" % [id, o["area"]])
				_:
					bad.append("%s: type %s" % [id, o["type"]])
		var r: Dictionary = q.get("rewards", {})
		for pair: Array in r.get("items", []):
			if ItemRegistry.find(str(pair[0])) == null:
				bad.append("%s: reward %s" % [id, pair[0]])
		for cls: String in r.get("class_items", {}):
			var it = ItemRegistry.find(str(r["class_items"][cls]))
			if it == null or not (it.classes.is_empty() or cls in it.classes):
				bad.append("%s: class reward %s" % [id, r["class_items"][cls]])
		for key: String in ["offer", "accept", "progress", "complete"]:
			if q.get(key, []).is_empty():
				dialogue_ok = false
		for req: String in q.get("requires", []):
			if QuestRegistry.find(req).is_empty():
				bad.append("%s: requires %s" % [id, req])
	check(bad.is_empty(), "Oppdrag: alle personer, monstre, gjenstander og steder finnes (%s)" % str(bad))
	check(dialogue_ok, "Oppdrag: alle oppdrag har tilbud, svar, fremdrift og avslutning")
	# The quest chain of Frostheim: locked until level and earlier quests.
	var c := _new("paladin", 20)
	check(c.quests.status("veien_nordover", c) == "locked", "Oppdrag: Veien nordover er låst før Skogens vokter")
	c.quests.states["skogens_vokter"] = {"state": "completed", "progress": [1]}
	check(c.quests.status("veien_nordover", c) == "available", "Oppdrag: Veien nordover tilbys etter Skogens vokter")
	check(c.quests.status("templets_siste_vokter", c) == "locked", "Oppdrag: templets oppdrag er låst på nivå 20")
	# Visit + talk.
	check(gs.accept_quest("veien_nordover"), "Oppdrag: kan ta imot Veien nordover")
	check(c.quests.record_visit("ravnedalen").is_empty(), "Oppdrag: feil sted teller ikke")
	check(c.quests.record_visit("frostheim") == ["veien_nordover"], "Oppdrag: besøk i Frostheim teller")
	check(c.quests.record_visit("frostheim").is_empty(), "Oppdrag: et besøk teller bare én gang")
	check(c.quests.status("veien_nordover", c) == "active", "Oppdrag: snakk-målet gjenstår")
	gs.record_talk("torvik")
	check(c.quests.status("veien_nordover", c) == "ready", "Oppdrag: klar til innlevering etter samtalen med Torvik")
	gs.save_game()
	gs.load_saved_game()
	c = gs.character
	check(c.quests.status("veien_nordover", c) == "ready", "Oppdrag: besøk og samtale er lagret")
	var gold_before: int = c.gold
	var report: Dictionary = gs.turn_in_quest("veien_nordover")
	check(not report.is_empty() and c.gold == gold_before + 150, "Oppdrag: belønningen gis ved innlevering")
	gs.load_saved_game()
	c = gs.character
	check(gs.turn_in_quest("veien_nordover").is_empty() and c.gold == gold_before + 150,
		"Oppdrag: belønningen kan ikke hentes på nytt etter lasting")
	# Collect quest: items are taken at hand-in.
	for i in 2:
		c.add_xp(c.xp_to_next_level)
	check(gs.accept_quest("malm_til_smia"), "Oppdrag: kan ta imot Malm til smia")
	c.inventory.add("jernmalm", 8)
	check(c.quests.status("malm_til_smia", c) == "active", "Oppdrag: sølvmalmen mangler fortsatt")
	c.inventory.add("solvmalm", 3)
	check(c.quests.status("malm_til_smia", c) == "ready", "Oppdrag: malmen er samlet")
	gs.turn_in_quest("malm_til_smia")
	check(c.inventory.count_of("jernmalm") == 0 and c.inventory.count_of("solvmalm") == 1, "Oppdrag: malmen tas ved innlevering, resten beholdes")
	# Boss quest gives the class weapon once.
	c.quests.states["den_savnede_gruvearbeideren"] = {"state": "completed", "progress": [1, 1]}
	for i in 2:
		c.add_xp(c.xp_to_next_level)
	check(gs.accept_quest("gruvens_herre"), "Oppdrag: Håkon gir oppdraget om Gruvens herre")
	c.quests.record_kill("gruvens_herre")
	gs.turn_in_quest("gruvens_herre")
	gs.turn_in_quest("gruvens_herre")
	check(c.inventory.count_of("frostlysets_klinge") == 1, "Oppdrag: paladinen får Frostlysets klinge én gang")


func _test_chests() -> void:
	var ChestCatalog := load("res://scripts/data/chest_catalog.gd")
	var tiers := {}
	var bad := []
	var count := 0
	for area: Resource in AreaRegistry.get_all():
		for chest: Dictionary in area.chests:
			count += 1
			var tier := str(chest.get("tier", ""))
			tiers[tier] = true
			if not ChestCatalog.TIERS.has(tier):
				bad.append("%s: %s" % [chest["id"], tier])
			if tier == "boss" and ChestCatalog.boss_monster(area, chest) == "":
				bad.append("%s: ingen boss" % chest["id"])
	check(bad.is_empty(), "Kister: alle kister har en gyldig type (%s)" % str(bad))
	check(tiers.size() == 6, "Kister: alle seks typene finnes i verden (%s)" % str(tiers.keys()))
	check(count >= 25, "Kister: %d kister i villmarken og dungeonene" % count)

	# Opening a plain chest: gold and items, then never again (also after loading).
	var c := _new("magiker", 26)
	gs.current_area = "skyggeskog"
	var gold0: int = c.gold
	var report: Dictionary = gs.open_chest("skyggeskog", "sk_kiste_hus")
	check(not report.is_empty() and c.gold > gold0, "Kister: en vanlig kiste gir gull (%s)" % str(report.get("gold", 0)))
	check(gs.open_chest("skyggeskog", "sk_kiste_hus").is_empty(), "Kister: en åpnet kiste kan ikke åpnes igjen")
	var gold1: int = c.gold
	gs.load_saved_game()
	c = gs.character
	check(c.gold == gold1 and gs.open_chest("skyggeskog", "sk_kiste_hus").is_empty(),
		"Kister: åpningen er lagret, innholdet kan ikke tas på nytt ved å laste spillet")

	# The same chest gives the same contents to the same hero (no re-rolling).
	var area: Resource = AreaRegistry.find("ruiner")
	var chest: Dictionary = area.chests[2]
	var a: Dictionary = ChestCatalog.roll(area, chest, c, 0)
	var b: Dictionary = ChestCatalog.roll(area, chest, c, 0)
	check(a == b, "Kister: innholdet er bestemt på forhånd (ingen ny trekning)")

	# Contents fit the place: gear never far above the monsters there.
	var too_high := []
	for ar: Resource in AreaRegistry.get_all():
		for ch: Dictionary in ar.chests:
			var lvl: int = ChestCatalog.chest_level(ar)
			for i in 6:
				for pair: Array in ChestCatalog.roll(ar, ch, c, i)["items"]:
					var it = ItemRegistry.find(str(pair[0]))
					if it.is_equipment() and it.level_required > maxi(lvl + 3, 40 if ch.get("tier") == "boss" else 0):
						too_high.append("%s: %s (%d)" % [ch["id"], it.id, it.level_required])
	check(too_high.is_empty(), "Kister: utstyret passer områdets level (%s)" % str(too_high.slice(0, 4)))

	# Boss chests: hidden before the boss falls, one opening per victory,
	# each time a boss piece the hero does not have yet.
	c = _new("kriger", 30)
	gs.current_area = "gruvedypet"
	var ga: Resource = AreaRegistry.find("gruvedypet")
	var boss_chest: Dictionary = {}
	for ch: Dictionary in ga.chests:
		if ch.has("boss"):
			boss_chest = ch
	check(not ChestCatalog.is_available(ga, boss_chest, gs.flags) and gs.open_chest("gruvedypet", "gd_kiste_boss").is_empty(),
		"Kister: bosskisten er stengt før Gruvens herre er beseiret")
	gs._record_boss("gruvens_herre", "gd_boss")
	var r1: Dictionary = gs.open_chest("gruvedypet", "gd_kiste_boss")
	var got1 := []
	for pair: Array in r1.get("items", []):
		if str(pair[0]).begins_with("gruveherrens_"):
			got1.append(pair[0])
	check(got1.size() == 1, "Kister: bosskisten gir en del av Gruveherrens arv (%s)" % str(got1))
	check(gs.open_chest("gruvedypet", "gd_kiste_boss").is_empty(), "Kister: bosskisten er tom til bossen er beseiret igjen")
	gs.load_saved_game()
	check(gs.open_chest("gruvedypet", "gd_kiste_boss").is_empty(), "Kister: bosskisten kan ikke åpnes igjen etter lasting")
	gs._record_boss("gruvens_herre", "gd_boss")
	var r2: Dictionary = gs.open_chest("gruvedypet", "gd_kiste_boss")
	var got2 := []
	for pair: Array in r2.get("items", []):
		if str(pair[0]).begins_with("gruveherrens_"):
			got2.append(pair[0])
	check(got2.size() == 1 and got2 != got1, "Kister: ny seier gir en ny del (%s, så %s)" % [str(got1), str(got2)])

	# The temple boss chest gives the hero's own set.
	c = _new("jeger", 40)
	gs.current_area = "helligdom"
	gs._record_boss("den_falne_vokteren", "hd_boss")
	var r3: Dictionary = gs.open_chest("helligdom", "hd_kiste_boss")
	var set_piece := false
	for pair: Array in r3.get("items", []):
		var it = ItemRegistry.find(str(pair[0]))
		if it.set_id == "isjeger":
			set_piece = true
	check(set_piece, "Kister: Den falne vokterens kiste gir en del av jegerens sett")


func _test_free_roaming() -> void:
	# Nothing is locked by level or quest any more.
	var c := _new("kriger", 1)
	var locked := []
	for area: Resource in AreaRegistry.get_all():
		if gs.area_lock_reason(str(area.id)) != "":
			locked.append(area.id)
	check(locked.is_empty(), "Fri ferdsel: ingen steder er låst for nivå 1 (%s)" % str(locked))
	# Leaving a place makes its monsters (bosses too) come back at once.
	gs.defeated_spawns["gd_boss"] = 1
	gs.defeated_spawns["gd_stein_1"] = 1
	gs.defeated_spawns["sk_ulv_1"] = 1
	gs.flags["boss_time_gd_boss"] = Time.get_unix_time_from_system()
	gs.flags["boss_gruvens_herre"] = true
	check(not gs.is_spawn_available("gd_boss", 600.0), "Respawn: bossen er borte rett etter seieren")
	gs._respawn_place("gruvedypet")
	check(gs.is_spawn_available("gd_boss", 600.0) and gs.is_spawn_available("gd_stein_1", 600.0),
		"Respawn: monstre og boss er tilbake når man forlater stedet")
	check(not gs.is_spawn_available("sk_ulv_1", 600.0), "Respawn: andre steder påvirkes ikke")
	check(gs.flags.get("boss_gruvens_herre", false), "Respawn: bossseieren huskes fortsatt (kister, oppdrag)")


func _test_gear_look() -> void:
	var GearLook := load("res://scripts/characters/gear_look.gd")
	var CharacterModel := load("res://scripts/characters/character_model.gd")
	for cls: String in CLASSES:
		var c := _new(cls, 40)
		var before: String = GearLook.key_for(c)
		var look: Resource = GearLook.look_for(c)
		check(look.get_meta("gear").is_empty(), "Utseende: %s uten utstyr har ingen utstyrsdeler" % cls)
		var worn := 0
		for slot: String in ["vapen", "hjelm", "brystpanser", "bukser", "stovler", "hansker", "skjold", "tilbehor"]:
			var id := "%s_%s_35" % [cls, slot]
			if ItemRegistry.find(id) != null:
				c.inventory.add(id, 1)
		for i in range(c.inventory.entries.size() - 1, -1, -1):
			var it = c.inventory.item_at(i)
			if it != null and it.is_equipment() and c.equip_from_inventory(i) == "":
				worn += 1
		look = GearLook.look_for(c)
		check(GearLook.key_for(c) != before and look.get_meta("gear").size() == worn and worn >= 6,
			"Utseende: %s viser %d utstyrsdeler på figuren" % [cls, worn])
		# The model builds with every piece (no script errors, parts exist).
		var model := Node3D.new()
		model.set_script(CharacterModel)
		root.add_child(model)
		model.call("apply_class", look, true)
		check(model.get_child_count() > 0, "Utseende: modellen til %s bygges med fullt utstyr" % cls)
		model.queue_free()
