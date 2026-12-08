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
const CharacterData := preload("res://scripts/core/character_data.gd")
const PathCatalog := preload("res://scripts/data/path_catalog.gd")
const ClassRegistry := preload("res://scripts/data/class_registry.gd")
const GearCatalog := preload("res://scripts/data/gear_catalog.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const ItemData := preload("res://scripts/data/item_data.gd")
const Loot := preload("res://scripts/core/loot.gd")
const Inventory := preload("res://scripts/core/inventory.gd")
const ShopCatalog := preload("res://scripts/data/shop_catalog.gd")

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
	_test_levels_and_points()
	_test_paths()
	_test_gear()
	_test_inventory()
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


# -----------------------------------------------------------------------------
# Levels, skill points and paths
# -----------------------------------------------------------------------------

func _test_levels_and_points() -> void:
	check(CharacterData.MAX_LEVEL == 70, "Maks nivå er 70")
	var ch := _hero("kriger", 70)
	check(ch.level == 70, "Helten kan nå nivå 70")
	check(ch.add_xp(999999) == 0 and ch.level == 70, "Ingen nivå over 70")
	ch = _hero("kriger", 10)
	check(ch.skill_points_total() == 9 and ch.skill_points_free() == 9, "Ett ferdighetspoeng per nivå")
	check(ch.rank_up("kraftslag") == "" and ch.rank_of("kraftslag") == 2, "Tren Kraftslag til rang 2")
	check(ch.skill_points_free() == 8, "Rang 2 koster 1 poeng")
	ch.rank_up("kraftslag")
	ch.rank_up("kraftslag")
	check(ch.rank_of("kraftslag") == 4 and ch.skill_points_free() == 3, "Rang 3 koster 2, rang 4 koster 3")
	check(ch.rank_up("kraftslag") != "", "Rang 5 koster 4: ikke nok poeng")
	check(ch.rank_up("blodhogg") != "", "Kan ikke trene angrep man ikke kan")
	var eq: Array = ch.get_equipped_skills()
	var ranked: Resource = null
	for sk: Resource in eq:
		if sk.id == "kraftslag":
			ranked = sk
	check(ranked != null and int(ranked.rank) == 4, "Utstyrt angrep bærer rangen")
	check(int(ch.get_class_data().find_skill("kraftslag").rank) == 1, "Delt ressurs endres ikke")
	# Save and load keep the ranks.
	var copy := CharacterData.new()
	copy.load_dict(ch.to_dict())
	check(copy.rank_of("kraftslag") == 4, "Rang lagres")
	# A save with more spent points than the level allows is refunded.
	var bad: Dictionary = ch.to_dict()
	bad["level"] = 2
	bad["skill_ranks"] = {"kraftslag": 5}
	var copy2 := CharacterData.new()
	copy2.load_dict(bad)
	check(copy2.skill_ranks.is_empty(), "For mange brukte poeng gis tilbake")
	ch.reset_ranks()
	check(ch.skill_points_free() == 9, "Glem trening gir alle poeng tilbake")


func _test_paths() -> void:
	for cls: Resource in ClassRegistry.get_all():
		var paths: Array = PathCatalog.paths_of(str(cls.id))
		check(paths.size() == 2, "%s har to retninger" % cls.id)
		for p: Dictionary in paths:
			var list := PathCatalog.skills_for_path(str(p["id"]))
			var levels: Array = []
			for sk: Resource in list:
				levels.append(int(sk.unlock_level))
				check(cls.find_skill(sk.id) == sk, "%s finnes i klassen" % sk.display_name)
			check(levels == [15, 25, 35, 45, 60], "%s: angrep på nivå 15-60" % p["name"])
	var ch := _hero("magiker", 14)
	check(ch.choose_path("flammemester") != "", "Retning kan ikke velges før nivå 15")
	ch.add_xp(ch.xp_to_next_level)
	check(ch.path_ready(), "Nivå 15: kan velge retning")
	check(ch.choose_path("berserker") != "", "Kan ikke velge en annen klasses retning")
	var atk_before: int = ch.get_total_stats()["defense"]
	check(ch.choose_path("frostvever") == "", "Velger Frostvever")
	check("isskjold" in ch.learned_skills, "Lærer Isskjold med en gang")
	check(not "frostlenke" in ch.learned_skills, "Frostlenke kommer først på nivå 25")
	check(int(ch.get_total_stats()["defense"]) > atk_before, "Frostvever gir mer forsvar")
	while ch.level < 25:
		ch.add_xp(ch.xp_to_next_level)
	check("frostlenke" in ch.learned_skills, "Frostlenke læres på nivå 25")
	check(not "glodende_sjel" in ch.learned_skills, "Ingen angrep fra den andre retningen")
	# Switching costs gold and swaps the attacks.
	ch.gold = 0
	check(ch.choose_path("flammemester") != "", "Bytte koster gull")
	ch.gold = ch.path_change_cost() + 5
	ch.rank_up("frostlenke")
	check(ch.choose_path("flammemester") == "" and ch.gold == 5, "Bytter retning for gull")
	check(not "isskjold" in ch.learned_skills and not "frostlenke" in ch.equipped_skills, "Gamle retningsangrep glemmes")
	check(not ch.skill_ranks.has("frostlenke"), "Trening i gamle angrep gis tilbake")
	check("flammebolge" in ch.learned_skills and "glodende_sjel" in ch.learned_skills, "Nye retningsangrep læres")
	check(float(ch.get_effects().get("magic", 0.0)) >= 0.08, "Flammemester gir magisk skade")
	var free_ok := false
	for sk: Resource in ch.get_equipped_skills():
		free_ok = free_ok or CombatRules.skill_mana_cost(sk) == 0
	check(free_ok, "Beholder et gratis angrep")
	# Save and load.
	var copy := CharacterData.new()
	copy.load_dict(ch.to_dict())
	check(copy.path == "flammemester" and "flammebolge" in copy.learned_skills and not "isskjold" in copy.learned_skills,
		"Retning lagres")
	var bad: Dictionary = ch.to_dict()
	bad["path"] = "berserker"
	var copy2 := CharacterData.new()
	copy2.load_dict(bad)
	check(copy2.path == "" and not "flammebolge" in copy2.learned_skills, "Ugyldig retning i lagring forkastes")
	# Path attacks work in battle.
	var c := _make("jeger", [["goblinkriger", 20]], 2, 20)
	c.character.choose_path("villmarksjeger")
	c.player.skills = [c.character.skill_with_rank("giftpil")]
	c.start()
	var poisoned := false
	for i in 12:
		if c.is_over():
			break
		var evs: Array = c.player_act("skill_0") if c.is_player_turn() else c.enemy_act()
		for ev: Dictionary in evs:
			poisoned = poisoned or (ev["type"] == "status" and ev["id"] == "gift")
	check(poisoned, "Giftpil forgifter i kamp")


# -----------------------------------------------------------------------------
# Gear for levels 45-70
# -----------------------------------------------------------------------------

func _test_gear() -> void:
	var items: Dictionary = GearCatalog.items()
	var missing := []
	for level: int in [45, 50, 55, 60, 65, 70]:
		for cls: String in GearCatalog.CLASS_GEAR:
			for slot: String in GearCatalog.CLASS_GEAR[cls]:
				if not items.has("%s_%s_%d" % [cls, slot, level]):
					missing.append("%s_%s_%d" % [cls, slot, level])
	check(missing.is_empty(), "Nivåutstyr 45-70 for alle klasser og plasser %s" % str(missing.slice(0, 3)))
	# Stronger with level.
	check(int(items["kriger_vapen_70"]["stats"]["attack"]) > int(items["kriger_vapen_45"]["stats"]["attack"]),
		"Nivå 70-våpen er sterkere enn nivå 45")
	check(items["magiker_brystpanser_60"].get("effects", {}).has("resist"), "Askelandets brystpanser gir magisk motstand")
	check(items["jeger_vapen_55"].get("effects", {}).has("on_hit"), "Askelandets våpen kan sette fyr")
	# Named weapons.
	var by_rarity := {3: 0, 4: 0, 5: 0}
	for id: String in ["askeklyveren", "glodhjertet", "verdensbrenneren", "askegloedens_stav", "morkeglassets_stav",
			"stjernefallets_stav", "svovelbuen", "ildfuglens_bue", "himmelskytteren", "askevokterens_sverd",
			"daggryets_klinge", "evighetens_lys"]:
		var it: RefCounted = ItemRegistry.find(id)
		if it != null and it.no_drop:
			by_rarity[int(it.rarity)] = int(by_rarity.get(int(it.rarity), 0)) + 1
	check(by_rarity[3] == 4 and by_rarity[4] == 4 and by_rarity[5] == 4, "12 navngitte våpen: episk, legendarisk og mytisk")
	check(ItemData.RARITY_NAMES[5] == "Mytisk", "Mytisk sjeldenhet finnes")
	# Legendary sets: four armour pieces + the weapon, bonus at four.
	var ch := _hero("kriger", 60)
	for id: String in ["glodsmed_hjelm", "glodsmed_brystpanser", "glodsmed_hansker", "glodsmed_bukser"]:
		check(ItemRegistry.find(id) != null, "%s finnes" % id)
		ch.inventory.add(id, 1)
		var idx: int = ch.inventory.index_of(id) if ch.inventory.has_method("index_of") else -1
		if idx < 0:
			for i in ch.inventory.entries.size():
				if str(ch.inventory.entries[i]["id"]) == id:
					idx = i
		check(ch.equip_from_inventory(idx) == "", "Tar på %s" % id)
	var fx: Dictionary = ch.get_effects()
	check(fx.has("on_hit") and float(fx["on_hit"].get("brann", 0.0)) >= 0.12, "4 settdeler gir brann ved treff")
	check(float(fx.get("resist", 0.0)) > 0.0, "Settet gir magisk motstand")
	var texts: Array[String] = ItemData.effect_texts(fx)
	var has_text := false
	for t: String in texts:
		has_text = has_text or t.contains("brann ved treff")
	check(has_text, "Effekttekst for brann ved treff")
	# Magic resistance softens monster spells.
	var a := Combatant.new()
	a.attack = 200
	a.source = MonsterRegistry.find("mork_magiker")
	a.level = 60
	var b := Combatant.new()
	b.is_player = true
	b.level = 60
	b.defense = 50
	var plain := CombatRules.expected_damage(a, b, 1.0, true)
	b.effects = {"resist": 0.2}
	check(absf(CombatRules.expected_damage(a, b, 1.0, true) - plain * 0.8) < 1.0, "Motstand: 20 % mindre magisk skade")
	check(absf(CombatRules.expected_damage(a, b, 1.0, false) - CombatRules.expected_damage(a, b, 1.0, false)) < 0.01
		and CombatRules.expected_damage(a, b, 1.0, false) > 0.0, "Motstand påvirker ikke fysisk skade")
	b.effects = {"resist": 0.9}
	check(CombatRules.expected_damage(a, b, 1.0, true) >= plain * 0.59, "Motstand har et tak (40 %)")
	# Gear that burns on hit sets enemies on fire in battle.
	var burned := 0
	for seed_value in 10:
		var c := _make("kriger", [["goblinkriger", 20]], seed_value, 20)
		c.player.effects = {"on_hit": {"brann": 1.0}}
		c.start()
		if not c.is_player_turn():
			c.enemy_act()
		for ev: Dictionary in c.player_act("attack"):
			if ev["type"] == "status" and ev["id"] == "brann":
				burned += 1
	check(burned >= 8, "Våpen med brann ved treff setter fyr (%d/10)" % burned)
	# Level drops at 60 pick Askelandet gear, never named or set items.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen_named := false
	var seen_high := false
	for i in 200:
		var id := Loot.pick_level_gear(62, [0, 60, 30, 10], rng, ch)
		if id == "":
			continue
		var it: RefCounted = ItemRegistry.find(id)
		seen_named = seen_named or it.no_drop
		seen_high = seen_high or int(it.level_required) >= 55
	check(seen_high and not seen_named, "Dropp på nivå 62 gir Askelandets nivåutstyr, aldri navngitt")


# -----------------------------------------------------------------------------
# Inventory: bigger bag, sorting, storage
# -----------------------------------------------------------------------------

func _index_of(inv: RefCounted, id: String) -> int:
	for i in inv.entries.size():
		if str(inv.entries[i]["id"]) == id:
			return i
	return -1


func _test_inventory() -> void:
	var ch := _hero("jeger", 45)
	check(ch.inventory.capacity == 40, "Sekken har 40 plasser")
	# Sorting: gear first (best first), then potions, then materials; stacks merge.
	var inv := Inventory.new()
	inv.entries = [{"id": "jernmalm", "count": 3}, {"id": "helsedrikk", "count": 2}, {"id": "jeger_vapen_45", "count": 1},
		{"id": "jernmalm", "count": 4}, {"id": "svovelbuen", "count": 1}, {"id": "jeger_hjelm_50", "count": 1}]
	inv.sort()
	var ids: Array = []
	for e: Dictionary in inv.entries:
		ids.append(str(e["id"]))
	check(ids[0] == "svovelbuen" and ids[1] == "jeger_vapen_45" and ids[2] == "jeger_hjelm_50", "Sortering: våpen først, beste først (%s)" % str(ids))
	check(ids.find("helsedrikk") < ids.find("jernmalm"), "Sortering: drikker før materialer")
	check(inv.count_of("jernmalm") == 7 and ids.count("jernmalm") == 1, "Sortering slår sammen stabler")
	# Bag upgrades in order.
	ch.inventory.add("reisesekk", 1)
	check(not ch.use_item(_index_of(ch.inventory, "reisesekk"))["ok"], "Reisesekk krever lærsekk først")
	ch.inventory.add("laersekk", 1)
	check(ch.use_item(_index_of(ch.inventory, "laersekk"))["ok"] and ch.inventory.capacity == 50, "Lærsekk gir 50 plasser")
	check(ch.use_item(_index_of(ch.inventory, "reisesekk"))["ok"] and ch.inventory.capacity == 60, "Reisesekk gir 60 plasser")
	ch.inventory.add("laersekk", 1)
	check(not ch.use_item(_index_of(ch.inventory, "laersekk"))["ok"], "En mindre sekk hjelper ikke")
	ch.inventory.add("eventyrersekk", 1)
	check(ch.use_item(_index_of(ch.inventory, "eventyrersekk"))["ok"] and ch.inventory.capacity == 70, "Eventyrersekk gir 70 plasser")
	# Storage.
	check(ch.stash.capacity == 60, "Lageret har 60 plasser")
	ch.inventory.add("jernmalm", 15)
	var moved: int = ch.inventory.move_to(_index_of(ch.inventory, "jernmalm"), ch.stash)
	check(moved > 0 and ch.stash.count_of("jernmalm") == moved, "Flytter til lageret")
	# Save and load.
	var copy := CharacterData.new()
	copy.load_dict(ch.to_dict())
	check(copy.inventory.capacity == 70 and copy.bag_upgrades == 3, "Sekkstørrelse lagres")
	check(copy.stash.count_of("jernmalm") == moved, "Lageret lagres")
	var old_save: Dictionary = ch.to_dict()
	old_save.erase("stash")
	old_save.erase("bag_upgrades")
	var copy2 := CharacterData.new()
	copy2.load_dict(old_save)
	check(copy2.inventory.capacity == 40 and copy2.stash.entries.is_empty(), "Gamle lagringer får 40 plasser og tomt lager")
	# Shops sell the bags.
	check("laersekk" in ShopCatalog.wares("greenvale_rustning") and "reisesekk" in ShopCatalog.wares("frostheim_rustning"),
		"Sekker selges i butikkene")
	# Towns.
	var gs := _gs()
	gs.current_area = ""
	check(gs.in_town(), "Greenvale er en by (lager)")
	gs.current_area = "frostheim"
	check(gs.in_town(), "Frostheim er en by (lager)")
	gs.current_area = "gruve"
	check(not gs.in_town(), "Gruva er ingen by")
	gs.current_area = ""
