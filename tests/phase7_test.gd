extends SceneTree
## Headless test of phase 7: shops, the economy, materials, crafting,
## recipes, upgrades, potions and elixirs.
##   godot --headless --path . --script res://tests/phase7_test.gd
## NOTE: it creates test characters and therefore OVERWRITES the local save.

const CharacterData := preload("res://scripts/core/character_data.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const ItemData := preload("res://scripts/data/item_data.gd")
const ShopCatalog := preload("res://scripts/data/shop_catalog.gd")
const CraftCatalog := preload("res://scripts/data/craft_catalog.gd")
const UpgradeRules := preload("res://scripts/data/upgrade_rules.gd")
const MaterialDrops := preload("res://scripts/data/material_drops.gd")
const Crafting := preload("res://scripts/core/crafting.gd")
const Loot := preload("res://scripts/core/loot.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")
const ChestCatalog := preload("res://scripts/data/chest_catalog.gd")
const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const BattleController := preload("res://scripts/battle/battle_controller.gd")
const CLASSES := ["kriger", "magiker", "jeger", "paladin"]
const MATERIALS := {
	"vanlig": ["jernmalm", "treverk", "laer", "goblinore", "ulveskinn", "ulvetann"],
	"sjelden": ["magisk_krystall", "forsterket_stal", "gammelt_runestov", "mystisk_skinn"],
	"episk": ["bossrelikvie", "eldgammel_krystall", "magisk_essens", "legendariske_metallfragmenter"],
}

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
	c.pending_skills.clear()
	return c


func _run() -> void:
	gs = root.get_node("GameState")
	_test_greenvale_shops()
	_test_buying()
	_test_selling()
	_test_gold()
	_test_materials()
	_test_material_drops()
	_test_recipes_data()
	_test_crafting()
	_test_recipe_unlocks()
	_test_upgrades()
	_test_upgrade_saving()
	_test_potions_in_battle()
	_test_elixirs()
	_test_exploration()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


# -----------------------------------------------------------------------------
# Part 1: shops

func _test_greenvale_shops() -> void:
	for id: String in ["greenvale_vapen", "greenvale_rustning", "greenvale_alkymist", "greenvale_smed"]:
		check(ShopCatalog.exists(id) and not ShopCatalog.wares(id).is_empty(), "Butikk: %s finnes og har varer" % id)
	var classes := {}
	var types := {}
	var too_good: Array = []
	for id: String in ShopCatalog.wares("greenvale_vapen"):
		var item: RefCounted = ItemRegistry.find(id)
		for c: String in item.classes:
			classes[c] = true
		types[item.gear_type] = true
		if item.level_required > 15 or item.rarity > ItemData.Rarity.UNCOMMON:
			too_good.append(id)
	check(classes.size() == 4, "Våpenhandler: våpen for alle fire klasser (%s)" % str(classes.keys()))
	check(types.size() >= 5, "Våpenhandler: flere våpentyper (%d)" % types.size())
	var slots := {}
	for id: String in ShopCatalog.wares("greenvale_rustning"):
		var item: RefCounted = ItemRegistry.find(id)
		slots[item.category] = true
		if item.level_required > 15 or item.rarity > ItemData.Rarity.UNCOMMON:
			too_good.append(id)
	for slot: String in ["hjelm", "brystpanser", "bukser", "hansker", "stovler", "skjold"]:
		check(slots.has(slot), "Rustningshandler: selger %s" % slot)
	check(too_good.is_empty(), "Greenvale selger ikke det beste utstyret (maks nivå 15, uvanlig) %s" % str(too_good))
	var alk: Array = ShopCatalog.wares("greenvale_alkymist")
	for id: String in ["helsedrikk", "helsedrikk_stor", "helsedrikk_overlegen", "manadrikk", "manadrikk_stor",
			"manadrikk_overlegen", "styrkeeliksir", "jerneliksir", "vindeliksir"]:
		check(id in alk, "Alkymist: selger %s" % id)
	check(ShopCatalog.station("greenvale_smed") == "smed" and ShopCatalog.station("greenvale_alkymist") == "alkymist",
		"Smed og alkymist har smi- og bryggemeny")
	check(ShopCatalog.unlock_level("greenvale_vapen", "kriger_vapen_15") > ShopCatalog.unlock_level("greenvale_vapen", "goblinkloyver"),
		"Progresjon: bedre varer låses opp senere")
	# Later towns sell better gear.
	var best_green := 0
	for id: String in ShopCatalog.wares("greenvale_vapen"):
		best_green = maxi(best_green, ItemRegistry.find(id).level_required)
	var best_north := 0
	for id: String in ShopCatalog.wares("frostheim_vapen"):
		best_north = maxi(best_north, ItemRegistry.find(id).level_required)
	check(best_north > best_green, "Frostheim selger bedre våpen enn Greenvale (%d > %d)" % [best_north, best_green])
	# Greenvale has the four shopkeepers (in the scene or in their shops).
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	var shops := {}
	for n in scene.get_children():
		if n.get("shop_id") != null and str(n.get("shop_id")) != "":
			shops[str(n.get("shop_id"))] = str(n.get("display_name"))
	scene.free()
	# Phase 9: most shopkeepers moved into their own shops round the plaza.
	for house: Resource in preload("res://scripts/data/area_registry.gd").children_of(""):
		for n: Dictionary in house.npcs:
			if str(n.get("shop", "")) != "":
				shops[str(n["shop"])] = str(n.get("name", ""))
	for id: String in ["greenvale_vapen", "greenvale_rustning", "greenvale_alkymist", "greenvale_smed"]:
		check(shops.has(id), "Greenvale: %s har en handelsmann (%s)" % [id, str(shops.get(id, "-"))])


func _test_buying() -> void:
	var c := _new("kriger", 3)
	c.gold = 5
	check(ShopCatalog.buy_block_reason(c, "jernstorsverd", "greenvale_vapen") != "", "Kjøp: blokkert uten nok gull")
	check(ShopCatalog.buy(c, "jernstorsverd", "greenvale_vapen") != "" and c.gold == 5, "Kjøp: ingen gull trekkes når det feiler")
	c.gold = 10000
	check(ShopCatalog.buy_block_reason(c, "kriger_vapen_15", "greenvale_vapen").begins_with("Låses opp"),
		"Kjøp: varer over nivået er låst")
	var before: int = c.gold
	check(ShopCatalog.buy(c, "jernstorsverd", "greenvale_vapen") == "" and c.gold == before - 40
		and c.inventory.count_of("jernstorsverd") == 1, "Kjøp: gull trekkes og varen havner i sekken")
	# Full bag: nothing is taken.
	var gear: Array = ShopCatalog.wares("frostheim_rustning")
	var i := 0
	while c.inventory.used_slots() < c.inventory.capacity:
		c.inventory.add(str(gear[i % gear.size()]), 1)
		i += 1
	before = c.gold
	check(ShopCatalog.buy(c, "goblinkloyver", "greenvale_vapen") != "" and c.gold == before,
		"Kjøp: full sekk gir melding og trekker ikke gull")
	# Scrolls cannot be bought twice once learned.
	c = _new("kriger", 15)
	c.gold = 5000
	check(ShopCatalog.buy(c, "oppskrift_smi_ulvebanerens_storsverd", "greenvale_smed") == "", "Kjøp: oppskrift hos smeden")
	var r: Dictionary = c.use_item(c.inventory.entries.size() - 1)
	check(r["ok"] and c.knows_recipe("smi_ulvebanerens_storsverd"), "Oppskrift: lest og lært (%s)" % str(r["text"]))
	check(ShopCatalog.buy_block_reason(c, "oppskrift_smi_ulvebanerens_storsverd", "greenvale_smed") != "",
		"Oppskrift: kan ikke kjøpes igjen når den er lært")


func _test_selling() -> void:
	var c := _new("paladin", 5)
	c.inventory.add("jernbrynje", 1)
	c.inventory.add("solvamulett", 1)
	c.inventory.add("evig_krone", 1)
	var brynje: RefCounted = ItemRegistry.find("jernbrynje")
	check(ShopCatalog.sell_price(brynje) < ShopCatalog.price(brynje), "Salg: salgspris er lavere enn kjøpspris")
	check(ShopCatalog.sell_price(ItemRegistry.find("solvamulett")) == 0, "Salg: oppdragsgjenstander kan ikke selges")
	var gold: int = c.gold
	var bi := 0
	for k in c.inventory.entries.size():
		if c.inventory.entries[k]["id"] == "jernbrynje":
			bi = k
	var got := ShopCatalog.sell(c, bi)
	check(got > 0 and c.gold == gold + got and c.inventory.count_of("jernbrynje") == 0, "Salg: gir gull og fjerner gjenstanden")
	# Worn gear is not in the bag and so cannot be sold by accident.
	c.inventory.add("treskjold", 1)
	var idx := -1
	for k in c.inventory.entries.size():
		if c.inventory.entries[k]["id"] == "treskjold":
			idx = k
	c.equip_from_inventory(idx)
	var listed := false
	for e: Dictionary in c.inventory.entries:
		listed = listed or e["id"] == "treskjold"
	check(not listed and c.equipment.slots["skjold"] == "treskjold", "Salg: utstyr du har på deg vises ikke i salgslisten")
	check(ItemRegistry.find("evig_krone").rarity >= ItemData.Rarity.LEGENDARY, "Salg: mytiske ting finnes (dobbel bekreftelse i UI)")


func _test_gold() -> void:
	var c := _new("jeger", 1)
	c.gold = 50
	check(not c.spend_gold(60) and c.gold == 50, "Gull: kan ikke bruke mer enn du har")
	check(not c.spend_gold(-10) and c.gold == 50, "Gull: negative beløp avvises")
	check(c.spend_gold(50) and c.gold == 0, "Gull: kan bruke alt")
	c.add_gold(-999)
	check(c.gold == 0, "Gull: aldri negativt")
	# Shops pay less than they ask: buying and selling never makes gold.
	var looped := true
	for id: String in ShopCatalog.wares("greenvale_rustning"):
		var item: RefCounted = ItemRegistry.find(id)
		looped = looped and ShopCatalog.sell_price(item) < ShopCatalog.price(item)
	check(looped, "Gull: kjøp + salg gir alltid tap (ingen gull-duplisering)")


# -----------------------------------------------------------------------------
# Part 3: materials

func _test_materials() -> void:
	var icons := {}
	for tier: String in MATERIALS:
		for id: String in MATERIALS[tier]:
			var m: RefCounted = ItemRegistry.find(id)
			check(m != null and m.category == "materiale" and m.description != "" and m.max_stack > 1,
				"Materiale: %s finnes, har beskrivelse og stables" % id)
			if m == null:
				continue
			var want: bool = m.rarity == 0 if tier == "vanlig" else (m.rarity == 2 if tier == "sjelden" else m.rarity >= 3)
			check(want, "Materiale: %s har riktig sjeldenhet (%s)" % [m.display_name, m.rarity_name()])
			icons[m.icon + m.color.to_html()] = true
	check(icons.size() == 14, "Materiale: hvert materiale har sitt eget ikon (%d)" % icons.size())
	check(ItemRegistry.find("ulveskinn").display_name == "Ulvepels", "Materiale: Ulvepels heter Ulvepels")
	var c := _new("kriger", 1)
	c.inventory.add("jernmalm", 15)
	c.inventory.add("jernmalm", 10)
	var stacks := 0
	for e: Dictionary in c.inventory.entries:
		stacks += 1 if e["id"] == "jernmalm" else 0
	check(c.inventory.count_of("jernmalm") == 25 and stacks == 1, "Materiale: stables (25 i én bunke)")
	c.inventory.add("jernmalm", 180)
	stacks = 0
	for e: Dictionary in c.inventory.entries:
		stacks += 1 if e["id"] == "jernmalm" else 0
	check(c.inventory.count_of("jernmalm") == 205 and stacks == 3, "Materiale: 100 i hver bunke (205 i tre bunker)")
	var saved: Dictionary = c.to_dict()
	var c2 := CharacterData.new()
	c2.load_dict(saved)
	check(c2.inventory.count_of("jernmalm") == 205, "Materiale: lagres")


func _drops(monster_id: String, level: int, n: int) -> Dictionary:
	var m: Resource = MonsterRegistry.find(monster_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var out := {}
	var empty := 0
	for i in n:
		var r: Dictionary = Loot.roll(m, level, rng)
		var any := false
		for pair: Array in r["items"]:
			var item: RefCounted = ItemRegistry.find(str(pair[0]))
			if item.category == "materiale":
				out[pair[0]] = int(out.get(pair[0], 0)) + int(pair[1])
				any = true
		if not any:
			empty += 1
	out["_empty"] = empty
	return out


func _test_material_drops() -> void:
	var g := _drops("goblin", 5, 300)
	check(int(g.get("goblinore", 0)) > 100, "Drop: goblins gir goblinøre (%d/300)" % int(g.get("goblinore", 0)))
	var w := _drops("ulv", 5, 300)
	check(int(w.get("ulveskinn", 0)) > 80 and int(w.get("ulvetann", 0)) > 60, "Drop: ulver gir pels og tenner")
	var mine := _drops("gruvegoblin", 22, 300)
	check(int(mine.get("jernmalm", 0)) > 120, "Drop: gruvemonstre gir jernmalm (%d)" % int(mine.get("jernmalm", 0)))
	var magic := _drops("goblinsjaman", 15, 300)
	check(int(magic.get("magisk_krystall", 0)) > 30, "Drop: magiske monstre gir krystaller (%d)" % int(magic.get("magisk_krystall", 0)))
	var boss := _drops("gruvens_herre", 30, 20)
	check(int(boss.get("bossrelikvie", 0)) == 20, "Drop: bosser gir alltid en bossrelikvie")
	var legend := _drops("den_falne_vokteren", 40, 40)
	check(int(legend.get("legendariske_metallfragmenter", 0)) > 10, "Drop: sluttbossen gir legendariske fragmenter")
	check(int(w.get("_empty", 0)) > 20, "Drop: ikke hver kamp gir materialer (%d av 300 uten)" % int(w.get("_empty", 0)))
	# Chests by tier.
	var c := _new("magiker", 30)
	var area: Resource = AreaRegistry.find("ruiner")
	var mats := 0
	var scrolls := 0
	for k in 40:
		var r: Dictionary = ChestCatalog.roll(area, {"id": "t%d" % k, "tier": "magisk"}, c)
		for pair: Array in r["items"]:
			var item: RefCounted = ItemRegistry.find(str(pair[0]))
			if item.category == "materiale":
				mats += 1
			elif item.category == "oppskrift":
				scrolls += 1
	check(mats > 30 and scrolls > 3, "Kister: gir materialer (%d) og iblant oppskrifter (%d)" % [mats, scrolls])
	check(MaterialDrops.BY_FAMILY.has("goblin") and MaterialDrops.CHEST.has("boss"), "Drop: sjansene ligger i data")


# -----------------------------------------------------------------------------
# Part 4: crafting

func _test_recipes_data() -> void:
	var expect := {
		"smi_greenvales_stalsverd": ["kriger", 10, 2, {"jernmalm": 5, "ulvetann": 3, "magisk_krystall": 1}],
		"smi_skogvokterens_bue": ["jeger", 15, 3, {"ulveskinn": 5, "forsterket_stal": 3, "magisk_krystall": 2}],
		"smi_laerlingens_krystallstav": ["magiker", 10, 2, {"jernmalm": 4, "magisk_krystall": 3, "gammelt_runestov": 1}],
		"smi_greenvales_hellige_klinge": ["paladin", 15, 3, {"forsterket_stal": 5, "magisk_krystall": 2, "bossrelikvie": 1}],
	}
	for rid: String in expect:
		var rec := CraftCatalog.find(rid)
		var item: RefCounted = ItemRegistry.find(str(rec.get("result", "")))
		var e: Array = expect[rid]
		check(item != null and item.classes == [e[0]] and int(rec["level"]) == e[1] and item.rarity == e[2]
			and rec["materials"] == e[3], "Oppskrift: %s (%s, nivå %d)" % [item.display_name if item else rid, e[0], e[1]])
	var groups := {}
	var classes := {}
	for rid: String in CraftCatalog.recipes():
		var rec := CraftCatalog.find(rid)
		groups[rec["group"]] = true
		var item: RefCounted = ItemRegistry.find(str(rec["result"]))
		if item == null:
			check(false, "Oppskrift: %s lager noe som finnes" % rid)
		for m: String in rec["materials"]:
			if not ItemRegistry.exists(m):
				check(false, "Oppskrift: %s bruker ukjent materiale %s" % [rid, m])
		if item != null and item.is_equipment():
			for cl: String in item.classes:
				classes[cl + "_" + item.category] = true
			if not item.no_drop:
				check(false, "Laget utstyr dropper ikke fra monstre (%s)" % item.id)
	for g: String in ["vapen", "brystpanser", "hjelm", "bukser", "hansker", "stovler", "skjold", "tilbehor",
			"helsedrikk", "manadrikk", "eliksir"]:
		check(groups.has(g), "Crafting: kategorien %s finnes" % g)
	for cl: String in CLASSES:
		check(classes.has(cl + "_vapen") and classes.has(cl + "_brystpanser"), "Crafting: %s har egne våpen og rustning" % cl)


func _test_crafting() -> void:
	var c := _new("kriger", 10)
	var rid := "smi_greenvales_stalsverd"
	check(Crafting.craft_block_reason(c, rid, 25).begins_with("Mangler"), "Smi: blokkert uten materialer")
	c.inventory.add("jernmalm", 5)
	c.inventory.add("ulvetann", 3)
	c.inventory.add("magisk_krystall", 1)
	c.gold = 100
	check(Crafting.craft_block_reason(c, rid, 25).contains("sølv"), "Smi: blokkert uten nok sølv")
	c.gold = 500
	check(Crafting.craft_block_reason(c, rid, 25) == "", "Smi: klar når alt er der")
	var r: Dictionary = gs.craft(rid, 25)
	check(r["ok"] and c.inventory.count_of("greenvales_stalsverd") == 1 and c.gold == 380
		and c.inventory.count_of("jernmalm") == 0 and c.inventory.count_of("magisk_krystall") == 0,
		"Smi: materialer og gull trekkes, gjenstanden lages (%s)" % str(r["text"]))
	var again: Dictionary = gs.craft(rid, 25)
	check(not again["ok"] and c.inventory.count_of("greenvales_stalsverd") == 1 and c.gold == 380,
		"Smi: kan ikke lage to ganger uten nye materialer")
	# Station limit: Halvard cannot make Brage's gear.
	c = _new("kriger", 35)
	c.learn_recipes("brages_smiebok")
	check(Crafting.craft_block_reason(c, "smi_brages_kriger_brystpanser", 25).contains("avansert"),
		"Smi: Greenvales smed kan ikke lage nordens beste utstyr")
	# Alchemy.
	c = _new("magiker", 12)
	c.potions = 2
	c.inventory.add("ulvetann", 1)
	c.inventory.add("treverk", 1)
	c.gold = 100
	r = gs.craft("brygg_helsedrikk_stor", 20)
	check(r["ok"] and c.inventory.count_of("helsedrikk_stor") == 1 and c.inventory.count_of("helsedrikk") == 0,
		"Brygg: stor helsedrikk av to vanlige")
	# Smelting.
	c.inventory.add("jernmalm", 8)
	c.inventory.add("treverk", 2)
	gs.craft("smelt_forsterket_stal")
	gs.craft("smelt_forsterket_stal")
	check(c.inventory.count_of("forsterket_stal") == 2 and c.inventory.count_of("jernmalm") == 0, "Smelting: jernmalm blir forsterket stål")
	# Never overspent: the last stack must cover the whole recipe.
	c.inventory.add("jernmalm", 3)
	c.inventory.add("treverk", 1)
	check(not gs.craft("smelt_forsterket_stal")["ok"] and c.inventory.count_of("jernmalm") == 3,
		"Materialer brukes aldri mer enn man har")


func _test_recipe_unlocks() -> void:
	var c := _new("jeger", 15)
	check(not c.knows_recipe("smi_skogvokterens_bue"), "Lås: Skogvokterens bue er låst til bossen er beseiret")
	check(Crafting.lock_text(c, "smi_skogvokterens_bue").contains("beseir"), "Lås: viser hvordan den låses opp")
	gs.pending_battle = {"monster_id": "skogvokter", "level": 8, "spawn_id": "test"}
	var rep: Dictionary = gs.finish_battle("victory", 100, 20, 0, {"xp": 0, "gold": 0, "items": []})
	check(c.knows_recipe("smi_skogvokterens_bue") and "smi_skogvokterens_bue" in rep["recipes"], "Lås: boss-seier lærer oppskriften")
	c = _new("paladin", 15)
	gs.flags.erase("boss_skogvokter")
	c.quests.states["skogens_vokter"] = {"state": "completed", "progress": []}
	check(not c.knows_recipe("smi_greenvales_hellige_klinge"), "Lås: oppdragsoppskrift ukjent før synk")
	c.sync_recipe_unlocks(gs.flags)
	check(c.knows_recipe("smi_greenvales_hellige_klinge"), "Lås: gamle lagringer får oppskrifter for fullførte oppdrag")
	var saved: Dictionary = c.to_dict()
	var c2 := CharacterData.new()
	c2.load_dict(saved)
	check(c2.knows_recipe("smi_greenvales_hellige_klinge"), "Lås: lærte oppskrifter lagres permanent")
	check(c2.knows_recipe("smi_greenvales_stalsverd"), "Lås: nivåoppskrifter er alltid kjent")


# -----------------------------------------------------------------------------
# Part 5: upgrades

func _give_upgrade_mats(c: RefCounted) -> void:
	for id: String in ["jernmalm", "laer", "treverk", "forsterket_stal", "magisk_krystall", "gammelt_runestov",
			"legendariske_metallfragmenter", "magisk_essens", "eldgammel_krystall"]:
		c.inventory.add(id, 40)


func _test_upgrades() -> void:
	var c := _new("kriger", 15)
	c.inventory.add("kriger_vapen_15", 1)
	var idx: int = c.inventory.entries.size() - 1
	c.equip_from_inventory(idx)
	_give_upgrade_mats(c)
	c.gold = 100000
	var base_attack: int = c.get_total_stats()["attack"]
	var plain: RefCounted = ItemRegistry.find("kriger_vapen_15")
	var last: int = plain.bonus("attack")
	var gains: Array[int] = []
	var golds: Array[int] = []
	var all_ok := true
	for step in range(1, 11):
		var before_gold: int = c.gold
		var r: Dictionary = gs.upgrade_item({"slot": "vapen"})
		all_ok = all_ok and r["ok"]
		var now: RefCounted = c.equipment.item_in("vapen")
		gains.append(now.bonus("attack") - last)
		golds.append(before_gold - c.gold)
		last = now.bonus("attack")
		if step == 1:
			check(now.display_name.ends_with("+1") and int(now.upgrade) == 1, "Oppgrader: +1 vises i navnet")
	check(all_ok, "Oppgrader: alle ti trinn lykkes alltid")
	check(c.equipment.slots["vapen"] == "kriger_vapen_15+10", "Oppgrader: våpenet er nå +10")
	var small := gains[0] + gains[1] + gains[2]
	var strong := gains[6] + gains[7] + gains[8]
	check(strong > small, "Oppgrader: +7-9 gir mer enn +1-3 (%s)" % str(gains))
	check(gains[9] >= gains[8], "Oppgrader: +10 er det største hoppet")
	check(golds[9] > golds[0] * 5, "Oppgrader: kostnaden stiger (%s)" % str(golds))
	check(c.get_total_stats()["attack"] > base_attack, "Oppgrader: angrepet til helten øker")
	var maxed: Dictionary = gs.upgrade_item({"slot": "vapen"})
	check(not maxed["ok"], "Oppgrader: +10 er maks")
	# Armour gains defense.
	var helm: RefCounted = ItemRegistry.find("kriger_hjelm_15+5")
	check(helm.bonus("defense") >= ItemRegistry.find("kriger_hjelm_15").bonus("defense") + 5, "Oppgrader: rustning får forsvar")
	# Materials are required and never lost on refusal.
	c = _new("jeger", 10)
	c.inventory.add("jeger_brystpanser_10", 1)
	c.gold = 100000
	var where := {"bag": 0}
	for k in c.inventory.entries.size():
		if c.inventory.entries[k]["id"] == "jeger_brystpanser_10":
			where = {"bag": k}
	check(Crafting.upgrade_block_reason(c, where).begins_with("Mangler"), "Oppgrader: krever materialer")
	check(not gs.upgrade_item(where)["ok"] and c.gold == 100000, "Oppgrader: ingenting trekkes når det mangler")
	c.inventory.add("laer", 3)
	var r2: Dictionary = gs.upgrade_item(where)
	check(r2["ok"] and c.inventory.count_of("laer") == 0 and c.inventory.count_of("jeger_brystpanser_10+1") == 1,
		"Oppgrader: i sekken, lær brukes opp, rustningen blir +1")
	# Selling an upgraded piece never pays back what it cost.
	var up: RefCounted = ItemRegistry.find("kriger_vapen_15+10")
	var spent := 0
	for s in range(1, 11):
		spent += UpgradeRules.gold_cost(plain, s)
	check(ShopCatalog.sell_price(up) > ShopCatalog.sell_price(plain) and ShopCatalog.sell_price(up) < spent,
		"Oppgrader: oppgradert utstyr selges for mer, men aldri for mer enn det kostet")
	check(not UpgradeRules.can_upgrade_item(ItemRegistry.find("helsedrikk")) and not ItemRegistry.exists("helsedrikk+1"),
		"Oppgrader: bare utstyr kan oppgraderes")


func _test_upgrade_saving() -> void:
	var c := _new("paladin", 10)
	_give_upgrade_mats(c)
	c.gold = 50000
	c.inventory.add("paladin_skjold_10", 1)
	var k := 0
	for i in c.inventory.entries.size():
		if c.inventory.entries[i]["id"] == "paladin_skjold_10":
			k = i
	for s in 4:
		var r: Dictionary = gs.upgrade_item({"bag": k})
		for i in c.inventory.entries.size():
			if str(c.inventory.entries[i]["id"]).begins_with("paladin_skjold_10"):
				k = i
	check(c.inventory.count_of("paladin_skjold_10+4") == 1, "Oppgrader: skjoldet er +4 i sekken")
	c.equip_from_inventory(k)
	check(c.equipment.slots["skjold"] == "paladin_skjold_10+4", "Oppgrader: +4 følger med når den tas på")
	c.unequip_to_inventory("skjold")
	check(c.inventory.count_of("paladin_skjold_10+4") == 1, "Oppgrader: +4 følger med når den tas av")
	c.equip_from_inventory(c.inventory.entries.size() - 1)
	gs.save_game()
	gs.load_saved_game()
	c = gs.character
	check(c.equipment.slots["skjold"] == "paladin_skjold_10+4", "Oppgrader: lagres og lastes")
	check(ChestCatalog._owns(c, "paladin_skjold_10"), "Kister: oppgradert utstyr regnes som eid")


# -----------------------------------------------------------------------------
# Potions and elixirs

func _test_potions_in_battle() -> void:
	var c := _new("kriger", 20)
	c.potions = 2
	c.inventory.add("helsedrikk_stor", 2)
	c.inventory.add("helsedrikk_overlegen", 1)
	var skills: Array = c.get_equipped_skills()
	var p := CombatRules.make_player_combatant(c, skills)
	check(p.potions == 5, "Kamp: alle helsedrikker telles (%d)" % p.potions)
	p.health = p.max_health - 10
	var pick := CombatRules.pick_potion(p.heal_items, 10, p.max_health)
	check(str(p.heal_items[pick]["id"]) == "helsedrikk", "Kamp: liten skade bruker den svakeste drikken")
	pick = CombatRules.pick_potion(p.heal_items, p.max_health, p.max_health)
	check(str(p.heal_items[pick]["id"]) == "helsedrikk_overlegen", "Kamp: stor skade bruker den sterkeste")
	var m: Resource = MonsterRegistry.find("goblin")
	var ctl := BattleController.new()
	ctl.setup(p, CombatRules.make_monster_combatant(m, 20), 1)
	ctl.state = BattleController.State.PLAYER_TURN
	p.health = 1
	ctl.player_act(BattleController.ACTION_POTION)
	check(p.used_items.get("helsedrikk_overlegen", 0) == 1 and p.potions == 4, "Kamp: drikken som ble brukt, huskes")
	gs.pending_battle = {"monster_id": "goblin", "level": 20, "spawn_id": "t2"}
	gs.finish_battle("fled", p.health, p.mana, p.potions, {}, p.mana_potions, p.used_items)
	check(c.inventory.count_of("helsedrikk_overlegen") == 0 and c.inventory.count_of("helsedrikk") == 2
		and c.inventory.count_of("helsedrikk_stor") == 2, "Kamp: riktig drikk trekkes fra sekken etterpå")


func _test_elixirs() -> void:
	var c := _new("jeger", 10)
	c.inventory.add("styrkeeliksir", 1)
	var plain := CombatRules.make_player_combatant(c, c.get_equipped_skills())
	var r: Dictionary = c.use_item(c.inventory.entries.size() - 1)
	check(r["ok"] and c.buffs.has("attack"), "Eliksir: drukket (%s)" % str(r["text"]))
	var buffed := CombatRules.make_player_combatant(c, c.get_equipped_skills())
	check(buffed.attack > plain.attack, "Eliksir: angrep økt i kamp (%d > %d)" % [buffed.attack, plain.attack])
	var saved: Dictionary = c.to_dict()
	var c2 := CharacterData.new()
	c2.load_dict(saved)
	check(c2.buffs.has("attack") and int(c2.buffs["attack"]["battles"]) == 3, "Eliksir: lagres")
	for i in 3:
		gs.pending_battle = {"monster_id": "goblin", "level": 10, "spawn_id": "t3"}
		gs.finish_battle("fled", c.health, c.mana, c.potions, {}, c.mana_potions, {})
	check(not c.buffs.has("attack"), "Eliksir: varer i 3 kamper")
	c.inventory.add("sterk_styrkeeliksir", 1)
	c.use_item(c.inventory.entries.size() - 1)
	c.inventory.add("styrkeeliksir", 1)
	check(not c.use_item(c.inventory.entries.size() - 1)["ok"], "Eliksir: en svakere kan ikke erstatte en sterkere")


func _test_exploration() -> void:
	var c := _new("magiker", 20)
	var before: int = c.gold
	# Phase 8: the monsters of Ravnedalen live in its goblin camp.
	gs._exploration_reward(AreaRegistry.find("goblinleiren"))
	check(c.gold > before, "Utforsking: nytt område gir gull (+%d)" % (c.gold - before))
	before = c.gold
	gs._exploration_reward(AreaRegistry.find("frostheim"))
	check(c.gold == before, "Utforsking: byer uten monstre gir ikke gull")
