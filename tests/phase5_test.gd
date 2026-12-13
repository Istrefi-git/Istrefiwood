extends SceneTree
## Headless test of phase 5: quests, inventory, equipment, loot, gold and
## saving (tests 1-25 of the phase 5 plan).
##   godot --headless --path . --script res://tests/phase5_test.gd
## NOTE: it creates test characters and therefore OVERWRITES the local save.

const CharacterData := preload("res://scripts/core/character_data.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const BattleController := preload("res://scripts/battle/battle_controller.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")
const QuestRegistry := preload("res://scripts/data/quest_registry.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const ItemCatalog := preload("res://scripts/data/item_catalog.gd")
const QuestCatalog := preload("res://scripts/data/quest_catalog.gd")
const LootTables := preload("res://scripts/data/loot_tables.gd")
const Loot := preload("res://scripts/core/loot.gd")
const SaveSystem := preload("res://scripts/core/save_system.gd")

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
	for i in level - 1:
		c.add_xp(c.xp_to_next_level)
	return c


## Wins a battle against `monster_id` through GameState (like the battle scene).
func _win(monster_id: String, rewards: Dictionary = {}) -> Dictionary:
	gs.pending_battle = {"monster_id": monster_id, "level": 2, "spawn_id": "test_" + monster_id}
	var c: RefCounted = gs.character
	var r := {"xp": 0, "potions": 0, "gold": 0, "items": []}
	r.merge(rewards, true)
	return gs.finish_battle("victory", c.health, c.mana, c.potions, r, c.mana_potions)


func _count_everywhere(c: RefCounted, item_id: String) -> int:
	var n: int = c.inventory.count_of(item_id)
	for slot: String in c.equipment.slots.keys():
		if c.equipment.slots[slot] == item_id:
			n += 1
	return n


func _run() -> void:
	gs = root.get_node("GameState")
	_test_data()
	_test_quests()
	_test_inventory()
	_test_equipment()
	_test_loot()
	_test_gold_and_full_bag()
	_test_saving()
	_test_battle()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


func _test_data() -> void:
	var bad := 0
	for id: String in ItemCatalog.ITEMS.keys():
		var item: RefCounted = ItemRegistry.find(id)
		if item == null or item.display_name == "" or item.description == "":
			bad += 1
	check(bad == 0, "alle %d gjenstander har navn og beskrivelse" % ItemCatalog.ITEMS.size())
	var missing := 0
	for monster_id: String in LootTables.TABLES.keys():
		for d: Dictionary in LootTables.TABLES[monster_id]["drops"]:
			missing += 0 if ItemRegistry.exists(d["item"]) else 1
		for r: Dictionary in LootTables.TABLES[monster_id]["gear_rolls"]:
			for e: Array in r["pool"]:
				missing += 0 if ItemRegistry.exists(e[0]) else 1
	for q_id: String in QuestCatalog.QUESTS.keys():
		var rw: Dictionary = QuestRegistry.find(q_id).get("rewards", {})
		for pair: Array in rw.get("items", []):
			missing += 0 if ItemRegistry.exists(pair[0]) else 1
		for item_id: String in rw.get("class_items", {}).values():
			missing += 0 if ItemRegistry.exists(item_id) else 1
	check(missing == 0, "loot-tabeller og belønninger peker på ekte gjenstander")
	check(QuestCatalog.QUESTS.size() >= 5, "minst 5 oppdrag (%d)" % QuestCatalog.QUESTS.size())
	var names := {}
	var dupes := 0
	for id: String in ItemCatalog.ITEMS.keys():
		var n: String = ItemCatalog.ITEMS[id]["name"]
		dupes += 1 if names.has(n) else 0
		names[n] = true
	check(dupes == 0, "ingen to gjenstander har samme navn")


func _test_quests() -> void:
	# 1: receive a quest.
	var c := _new("kriger")
	check(c.quest_status("problemer_i_skogen") == "available", "1: Problemer i skogen tilbys på nivå 1")
	check(gs.accept_quest("problemer_i_skogen"), "1: oppdraget kan godtas")
	check(c.quest_status("problemer_i_skogen") == "active", "1: oppdraget er aktivt")
	check(not gs.accept_quest("problemer_i_skogen"), "1: kan ikke godtas to ganger")
	check(c.quest_status("ulveproblemet") == "locked", "ulveproblemet er låst på nivå 1")

	# 2: kills count only the right monster.
	_win("ulv")
	check(c.quests.objective_progress("problemer_i_skogen", 0, c) == 0, "2: ulv teller ikke som goblin")
	for i in 3:
		_win("goblin")
	check(c.quests.objective_progress("problemer_i_skogen", 0, c) == 3, "2: 3 / 5 gobliner etter tre seire")
	var report := _win("goblin")
	check("problemer_i_skogen" in report["quests_progressed"], "2: kamprapporten viser oppdragsfremgang")
	_win("goblin")
	_win("goblin")
	check(c.quests.objective_progress("problemer_i_skogen", 0, c) == 5, "2: fremgangen stopper på 5 / 5")
	check(c.quest_status("problemer_i_skogen") == "ready", "2: oppdraget er klart til levering")

	# 4 + 5: hand in to the right NPC, rewards only once.
	check(QuestRegistry.turn_in_npc(QuestRegistry.find("problemer_i_skogen")) == "vakt", "4: leveres til landsbyvakten")
	check("problemer_i_skogen" in QuestRegistry.quests_for_npc("vakt"), "4: landsbyvakten kjenner oppdraget")
	check(not "problemer_i_skogen" in QuestRegistry.quests_for_npc("smed"), "4: smeden har ikke oppdraget")
	var gold_before: int = c.gold
	var xp_level := [c.level, c.xp]
	var potions_before: int = c.potions
	var first: Dictionary = gs.turn_in_quest("problemer_i_skogen")
	check(not first.is_empty(), "5: oppdraget leveres")
	check(c.gold == gold_before + 40, "5: 40 gull mottatt (%d)" % (c.gold - gold_before))
	check(c.potions == potions_before + 2, "5: 2 helsedrikker mottatt")
	check(c.level > xp_level[0] or c.xp > xp_level[1], "5: XP mottatt")
	var second: Dictionary = gs.turn_in_quest("problemer_i_skogen")
	check(second.is_empty() and c.gold == gold_before + 40, "5: kan ikke leveres to ganger")
	check(c.quest_status("problemer_i_skogen") == "completed", "6: status er fullført")

	# 6: quest log lists.
	check("problemer_i_skogen" in c.quests.ids_with_status("completed", c), "6: står under fullførte")
	gs.accept_quest("et_nytt_ansikt")
	check("et_nytt_ansikt" in c.quests.ids_with_status("active", c), "6: står under aktive")

	# talk quest.
	check(c.quest_status("et_nytt_ansikt") == "active", "snakk-oppdrag er aktivt")
	gs.record_talk("smed")
	check(c.quest_status("et_nytt_ansikt") == "active", "å snakke med feil person teller ikke")
	gs.record_talk("vakt")
	check(c.quest_status("et_nytt_ansikt") == "ready", "å snakke med landsbyvakten gjør det klart")

	# 3: collect quest (items from monsters / the world, taken at hand-in).
	c = _new("magiker", 2)
	check(c.quest_status("forsyninger_til_smeden") == "available", "3: smedens oppdrag tilbys på nivå 2")
	gs.accept_quest("forsyninger_til_smeden")
	check(c.quests.needs_item("metallbit", c), "3: oppdraget trenger metallbiter")
	_win("goblin", {"items": [["metallbit", 2]]})
	check(c.quests.objective_progress("forsyninger_til_smeden", 0, c) == 2, "3: 2 / 3 metallbiter fra goblin")
	gs.pick_up_item("metallbit", 1, "test_skrap")
	check(c.quest_status("forsyninger_til_smeden") == "ready", "3: tredje bit plukket opp i verden")
	check(gs.get_flag("picked_test_skrap"), "3: plukket gjenstand huskes")
	check(not c.quests.needs_item("metallbit", c), "3: trenger ikke flere metallbiter")
	gs.turn_in_quest("forsyninger_til_smeden")
	check(c.inventory.count_of("metallbit") == 0, "3: metallbitene ble levert (tatt fra inventaret)")

	# requirements chain.
	c = _new("jeger", 6)
	check(c.quest_status("skogens_vokter") == "locked", "Skogens vokter krever Ulveproblemet")
	gs.accept_quest("ulveproblemet")
	for i in 3:
		_win("ulv")
	var wolf: Dictionary = gs.turn_in_quest("ulveproblemet")
	check(["ulvehylsbue", 1] in wolf["items"], "Ulveproblemet gir jegeren en bue")
	check(c.quest_status("skogens_vokter") == "available", "Skogens vokter blir tilgjengelig")


func _test_inventory() -> void:
	var c := _new("kriger")
	# 7: add and stack.
	c.inventory.entries.clear()
	check(c.inventory.add("goblinore", 25) == 25, "7: 25 goblinører lagt til")
	check(c.inventory.used_slots() == 1, "7: 25 stables i én bunke på 100 (%d plasser)" % c.inventory.used_slots())
	c.inventory.add("goblinore", 90)
	check(c.inventory.used_slots() == 2 and c.inventory.count_of("goblinore") == 115, "7: 115 stables i 100 + 15")
	c.inventory.remove("goblinore", 90)
	c.inventory.add("goblinkloyver", 2)
	check(c.inventory.used_slots() == 3, "7: utstyr tar én plass per gjenstand")
	# 8: use a consumable.
	c.potions = 3
	c.set_health(10)
	var index := -1
	for i in c.inventory.entries.size():
		if c.inventory.entries[i]["id"] == "helsedrikk":
			index = i
	var result: Dictionary = gs.use_item(index)
	check(result["ok"] and c.health > 10 and c.potions == 2, "8: helsedrikk brukt (%s)" % result["text"])
	c.mana_potions = 1
	c.set_mana(0)
	for i in c.inventory.entries.size():
		if c.inventory.entries[i]["id"] == "manadrikk":
			index = i
	result = gs.use_item(index)
	check(result["ok"] and c.mana > 0 and c.mana_potions == 0, "8: manadrikk brukt")
	c.set_health(c.get_max_health())
	for i in c.inventory.entries.size():
		if c.inventory.entries[i]["id"] == "helsedrikk":
			index = i
	check(not gs.use_item(index)["ok"] and c.potions == 2, "8: drikk brukes ikke med full helse")
	# 9: quest items cannot be thrown away.
	c.inventory.add("metallbit", 1)
	for i in c.inventory.entries.size():
		if c.inventory.entries[i]["id"] == "metallbit":
			index = i
	check(gs.discard_item(index) != "" and c.inventory.count_of("metallbit") == 1, "9: oppdragsgjenstand kan ikke kastes")
	for i in c.inventory.entries.size():
		if c.inventory.entries[i]["id"] == "goblinore":
			index = i
	var ears: int = c.inventory.count_of("goblinore")
	check(gs.discard_item(index, 5) == "" and c.inventory.count_of("goblinore") == ears - 5, "9: vanlige gjenstander kan kastes")


func _find(c: RefCounted, item_id: String) -> int:
	for i in c.inventory.entries.size():
		if c.inventory.entries[i]["id"] == item_id:
			return i
	return -1


func _test_equipment() -> void:
	# 10: equip.
	var c := _new("paladin")
	var base: Dictionary = c.get_base_stats()
	c.inventory.add("vaktsverd", 1)
	check(gs.equip_item(_find(c, "vaktsverd")) == "", "10: paladin tar på vaktsverd")
	check(c.get_total_stats()["attack"] == base["attack"] + 3, "10: angrep +3 fra sverdet")
	check(c.attack == base["attack"], "10: grunnverdien er uendret")
	check(_find(c, "vaktsverd") == -1 and c.equipment.slots["vapen"] == "vaktsverd", "10: sverdet ligger i våpenplassen")
	# 11: class restriction.
	c.inventory.add("eikekvist", 1)
	var reason: String = gs.equip_item(_find(c, "eikekvist"))
	check(reason.contains("Magiker"), "11: paladin kan ikke bruke stav (%s)" % reason)
	c.inventory.add("ulveskinnsvest", 1)
	reason = gs.equip_item(_find(c, "ulveskinnsvest"))
	check(reason.contains("Jeger"), "11: lett rustning er for jegere (%s)" % reason)
	# 12: level requirement.
	c.inventory.add("morgenlys", 1)
	reason = gs.equip_item(_find(c, "morgenlys"))
	check(reason.contains("nivå 4"), "12: krever nivå 4 (%s)" % reason)
	check(c.equipment.slots["vapen"] == "vaktsverd", "12: våpenet ble ikke byttet")
	# 13: swap updates stats, no duplicates.
	for i in 3:
		c.add_xp(c.xp_to_next_level)
	base = c.get_base_stats()
	check(gs.equip_item(_find(c, "morgenlys")) == "", "13: nivå 4 kan bruke Morgenlysets klinge")
	check(c.get_total_stats()["attack"] == base["attack"] + 8, "13: angrep følger det nye våpenet")
	check(c.get_total_stats()["defense"] == base["defense"] + 2, "13: forsvar +2 fra klingen")
	check(_count_everywhere(c, "vaktsverd") == 1 and _count_everywhere(c, "morgenlys") == 1, "13: ingen duplisering ved bytte")
	# 14: unequip restores base stats.
	c.inventory.add("tarnskjold", 1)
	gs.equip_item(_find(c, "tarnskjold"))
	check(c.get_max_health() == base["max_health"] + 10, "14: skjold gir +10 helse")
	c.set_health(c.get_max_health())
	check(gs.unequip_item("skjold") == "", "14: skjoldet tas av")
	check(c.get_max_health() == base["max_health"] and c.health == base["max_health"], "14: helse tilbake til grunnverdi")
	gs.unequip_item("vapen")
	check(c.get_total_stats() == c.get_base_stats(), "14: uten utstyr er total = grunnverdi")
	# full bag: cannot take off.
	gs.equip_item(_find(c, "morgenlys"))
	while not c.inventory.is_full():
		c.inventory.add("goblinkloyver", 1)
	check(gs.unequip_item("vapen") != "" and c.equipment.slots["vapen"] == "morgenlys", "kan ikke ta av med fullt inventar")


func _test_loot() -> void:
	var c := _new("kriger")
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var goblin: Resource = MonsterRegistry.find("goblin")
	var n := 2000
	var ears := 0
	var gear := 0
	var metal := 0
	var gold_ok := true
	for i in n:
		var loot := Loot.roll(goblin, 2, rng, c)
		gold_ok = gold_ok and loot["gold"] >= 3 and loot["gold"] <= 7
		for pair: Array in loot["items"]:
			var item: RefCounted = ItemRegistry.find(pair[0])
			if pair[0] == "goblinore":
				ears += 1
			elif pair[0] == "metallbit":
				metal += 1
			elif item.is_equipment():
				gear += 1
	# 15 + 16: drops and chances.
	check(gold_ok, "15: goblingull mellom 3 og 7 på grunnivå")
	check(absf(ears / float(n) - 0.6) < 0.05, "16: goblinøre ~60 %% (%.2f)" % (ears / float(n)))
	check(absf(gear / float(n) - 0.14) < 0.03, "16: utstyr ~14 %% (%.2f)" % (gear / float(n)))
	check(metal == 0, "16: metallbit faller bare med oppdraget aktivt")
	c = _new("kriger", 2)
	gs.accept_quest("forsyninger_til_smeden")
	metal = 0
	for i in 200:
		for pair: Array in Loot.roll(goblin, 2, rng, c)["items"]:
			metal += 1 if pair[0] == "metallbit" else 0
	check(metal > 70, "16: metallbit faller med oppdraget (%d / 200)" % metal)
	# 17: boss rewards are better.
	var boss: Resource = MonsterRegistry.find("skogvokter")
	var always_gear := true
	var epic := 0
	var best := 0
	for i in 400:
		var loot := Loot.roll(boss, 10, rng, c)
		var pieces := 0
		for pair: Array in loot["items"]:
			var item: RefCounted = ItemRegistry.find(pair[0])
			if item.is_equipment():
				pieces += 1
				best = maxi(best, item.rarity)
				epic += 1 if item.rarity >= 3 else 0
		always_gear = always_gear and pieces >= 1 and loot["gold"] >= 60
	check(always_gear, "17: Skogvokteren gir alltid gull og utstyr")
	check(epic > 60 and epic < 200, "17: episk utstyr i ca. 30 %% av bosskampene (%d / 400)" % epic)
	# Class bias: a warrior mostly finds gear they can wear.
	var usable := 0
	var total := 0
	for i in 600:
		for pair: Array in Loot.roll(goblin, 2, rng, c)["items"]:
			var item: RefCounted = ItemRegistry.find(pair[0])
			if item.is_equipment():
				total += 1
				usable += 1 if item.classes.is_empty() or "kriger" in item.classes else 0
	check(total > 0 and usable / float(total) > 0.6, "utstyr for egen klasse er mer vanlig (%d / %d)" % [usable, total])


func _test_gold_and_full_bag() -> void:
	# 18: gold from battles.
	var c := _new("jeger")
	var r := _win("ulv", {"gold": 7})
	check(c.gold == 7 and r["gold"] == 7, "18: gull fra kamp registreres")
	# 19: full bag - nothing is lost.
	while not c.inventory.is_full():
		c.inventory.add("askebue", 1)
	r = _win("ulv", {"items": [["ulveskinn", 2], ["seigtrebue", 1]]})
	check(r["loot_pending"].size() == 2 and c.pending_count() == 3, "19: loot venter når inventaret er fullt")
	gs.discard_item(0, 99)
	var got: Array = gs.collect_pending_rewards()
	check(got.size() == 1 and c.pending_count() == 1, "19: én ledig plass gir én gjenstand")
	gs.discard_item(0, 99)
	gs.collect_pending_rewards()
	check(c.pending_count() == 0 and c.inventory.count_of("ulveskinn") == 2, "19: alt hentet etterpå")
	# quest reward with a full bag.
	c = _new("kriger", 3)
	gs.accept_quest("ulveproblemet")
	for i in 3:
		_win("ulv")
	while not c.inventory.is_full():
		c.inventory.add("goblinkloyver", 1)
	var rep: Dictionary = gs.turn_in_quest("ulveproblemet")
	check(rep["pending"] == [["ulvebaneoks", 1]] and c.pending_count() == 1, "19: oppdragsbelønning venter ved fullt inventar")


func _test_saving() -> void:
	# 20-22: quests, inventory, gear and gold are saved.
	var c := _new("paladin", 4)
	gs.accept_quest("problemer_i_skogen")
	_win("goblin")
	_win("goblin")
	gs.accept_quest("et_nytt_ansikt")
	gs.record_talk("vakt")
	gs.turn_in_quest("et_nytt_ansikt")
	c.inventory.add("morgenlys", 1)
	gs.equip_item(_find(c, "morgenlys"))
	c.inventory.add("goblinore", 4)
	c.add_gold(55)
	c.pending_rewards = [["ulvetann", 2]]
	gs.save_game()
	var saved: Dictionary = c.to_dict()
	check(gs.load_saved_game(), "20: lagringen kan lastes")
	var l: RefCounted = gs.character
	check(l.quest_status("problemer_i_skogen") == "active" and l.quests.objective_progress("problemer_i_skogen", 0, l) == 2,
		"20: oppdragsfremgang lagret (2 / 5)")
	check(l.quest_status("et_nytt_ansikt") == "completed", "20: fullført oppdrag lagret")
	check(l.inventory.count_of("goblinore") == 4 and l.potions == c.potions, "21: inventar og antall lagret")
	check(l.equipment.slots["vapen"] == "morgenlys", "21: utstyr lagret")
	check(l.gold == c.gold and l.pending_count() == 2, "22: gull og ventende belønninger lagret")
	check(l.get_total_stats() == c.get_total_stats(), "22: samme totale statistikk etter lasting")
	check(gs.turn_in_quest("et_nytt_ansikt").is_empty(), "22: fullført oppdrag kan ikke leveres igjen etter lasting")
	check(JSON.stringify(l.to_dict()) == JSON.stringify(saved), "22: lagring - lasting - lagring gir samme data")

	# 23: safe migration of a phase 4 save.
	var old := {"name": "Gammel", "class_id": "kriger", "level": 5, "xp": 77, "xp_to_next_level": 506,
		"health": 150, "max_health": 190, "mana": 40, "max_mana": 70, "attack": 30, "defense": 22, "speed": 9,
		"potions": 4, "skills": ["angrep", "kraftslag", "dobbelthugg", "rustningsknuser"],
		"learned_skills": ["angrep", "kraftslag", "dobbelthugg", "rustningsknuser", "lammende_slag"],
		"pending_skills": []}
	var m := CharacterData.new()
	m.load_dict(old)
	check(m.level == 5 and m.xp == 77 and m.max_health == 190 and m.attack == 30 and m.defense == 22,
		"23: gammel lagring beholder nivå, XP og statistikk")
	check(m.health == 150 and m.mana == 40, "23: helse og mana beholdes")
	check(m.equipped_skills.size() == 4 and "lammende_slag" in m.learned_skills, "23: angrep beholdes")
	check(m.potions == 4 and m.inventory.count_of("helsedrikk") == 4, "23: helsedrikker flyttes til inventaret")
	check(m.gold == 0 and m.quests.states.is_empty() and m.equipment.total_bonuses()["attack"] == 0,
		"23: tomt utstyr, 0 gull og ingen oppdrag")
	# A broken save does not create items.
	var broken := old.duplicate()
	broken["inventory"] = [{"id": "finnes_ikke", "count": 3}, {"id": "helsedrikk", "count": 999}, "tull"]
	broken["equipment"] = {"vapen": "jernbrynje", "hjelm": "laerhette"}
	m.load_dict(broken)
	# (Phase 10: the bag holds 40 slots.)
	var cap: int = m.inventory.capacity
	check(m.inventory.count_of("helsedrikk") == mini(999, cap * 100) and m.inventory.used_slots() == mini(10, cap),
		"23: ødelagte stabler deles opp og kan aldri overstige plassene")
	check(m.equipment.slots["vapen"] == "" and m.equipment.slots["hjelm"] == "laerhette", "23: gjenstand i feil plass ignoreres")


func _test_battle() -> void:
	# 24: the battle uses total stats; mana potions work.
	var c := _new("magiker")
	c.inventory.add("eikekvist", 1)
	gs.equip_item(_find(c, "eikekvist"))
	c.mana_potions = 2
	var p := CombatRules.make_player_combatant(c, c.get_equipped_skills())
	check(p.attack == c.attack + 2 and p.max_mana == c.max_mana + 10, "24: kampen bruker total statistikk")
	check(p.mana_potions == 2, "24: manadrikker tas med i kamp")
	var e := CombatRules.make_monster_combatant(MonsterRegistry.find("goblin"), 1)
	var bc := BattleController.new()
	bc.character = c
	bc.setup(p, e, 3)
	bc.state = BattleController.State.PLAYER_TURN
	p.mana = p.max_mana
	check(bc.block_reason("mana_potion") == "Manaen din er allerede full.", "24: manadrikk sperret med full mana")
	p.mana = 0
	var events := bc.player_act("mana_potion")
	check(p.mana > 0 and p.mana_potions == 1, "24: manadrikk gir mana i kamp")
	check(events.any(func(ev: Dictionary) -> bool: return ev["type"] == "mana"), "24: mana-hendelse vises")
	gs.pending_battle = {"monster_id": "goblin", "level": 1, "spawn_id": "x"}
	gs.finish_battle("fled", p.health, p.mana, p.potions, {}, p.mana_potions)
	check(c.mana_potions == 1, "24: brukte manadrikker blir borte etter kampen")
	# Victory rewards include gold and items.
	var rewards := CombatRules.roll_rewards(MonsterRegistry.find("skogvokter"), 10, bc.rng, c)
	check(rewards.has("gold") and rewards.has("items") and rewards["gold"] >= 60, "25: seier gir gull og gjenstander")
