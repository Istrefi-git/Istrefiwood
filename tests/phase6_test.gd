extends SceneTree
## Headless test of phase 6: places and travel, XP curve, monsters, bosses,
## gear effects, shops, quests, chests and saving.
##   godot --headless --path . --script res://tests/phase6_test.gd
## NOTE: it creates test characters and therefore OVERWRITES the local save.

const CharacterData := preload("res://scripts/core/character_data.gd")
const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const AreaData := preload("res://scripts/data/area_data.gd")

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
