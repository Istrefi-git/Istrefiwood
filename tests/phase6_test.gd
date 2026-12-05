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
	check(gs.area_lock_reason("frostheim") != "", "Område: Frostheim er låst på nivå 5")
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
	check(gs.area_lock_reason("skyggeskog") == "" and gs.area_lock_reason("frostfjell") != "" and gs.area_lock_reason("ruiner") != "",
		"Villmark: nivå 24 slipper inn i skogen, men ikke fjellet eller ruinene")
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
		var present := {}
		for e: Dictionary in AreaRegistry.find(area_id).encounters:
			present[str(e["monster"])] = true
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
