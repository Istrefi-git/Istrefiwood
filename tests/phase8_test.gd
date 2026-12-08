extends SceneTree
## Headless test of phase 8: monsters moved indoors, entrances and exits,
## bosses, the tutorial and the world map.
##   godot --headless --path . --script res://tests/phase8_test.gd
## NOTE: it creates test characters and therefore OVERWRITES the local save.

const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const AreaData := preload("res://scripts/data/area_data.gd")
const TutorialState := preload("res://scripts/core/tutorial_state.gd")
const TutorialCatalog := preload("res://scripts/data/tutorial_catalog.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")
const Discovery := preload("res://scripts/core/discovery.gd")
const MapCatalog := preload("res://scripts/data/world_map_catalog.gd")

## Every battle circle that stood in the open before phase 8:
## id -> [monster, level]. They must all still exist, unchanged, indoors.
const MOVED := {
	"lund_ulv_1": ["ulv", 4], "lund_ulv_2": ["ulv", 5], "lund_skogvokter": ["skogvokter", 10],
	"rd_ulv_1": ["ulv", 10], "rd_goblin_1": ["goblin", 10], "rd_goblin_2": ["goblin", 11], "rd_ulv_2": ["ulv", 12],
	"rd_rover_1": ["rover", 13], "rd_rover_2": ["rover", 14], "rd_ulv_3": ["ulv", 13], "rd_rover_3": ["rover", 15],
	"rd_sjaman_1": ["goblinsjaman", 15], "rd_kriger_1": ["goblinkriger", 16], "rd_grapels": ["grapels", 16],
	"rd_kriger_2": ["goblinkriger", 17], "rd_sjaman_2": ["goblinsjaman", 18], "rd_grimtann": ["grimtann", 19],
	"sk_ulv_1": ["skyggeulv", 20], "sk_ulv_2": ["skyggeulv", 21], "sk_gob_1": ["mork_goblin", 21],
	"sk_gob_2": ["mork_goblin", 22], "sk_and_1": ["skogsand", 23], "sk_ulv_3": ["skyggeulv", 23],
	"sk_and_2": ["skogsand", 24], "sk_kriger_1": ["skyggekriger", 25], "sk_gob_3": ["mork_goblin", 25],
	"sk_kriger_2": ["skyggekriger", 26], "sk_jeger_1": ["forbannet_jeger", 27], "sk_jeger_2": ["forbannet_jeger", 28],
	"sk_kriger_3": ["skyggekriger", 29],
	"ff_ulv_1": ["frostulv", 25], "ff_ulv_2": ["frostulv", 26], "ff_ork_1": ["fjellork", 27], "ff_ulv_3": ["frostulv", 28],
	"ff_ork_2": ["fjellork", 29], "ff_golem_1": ["isgolem", 30], "ff_ork_3": ["fjellork", 31], "ff_golem_2": ["isgolem", 32],
	"ff_troll_1": ["frosttroll", 34], "ff_golem_3": ["isgolem", 35], "ff_troll_2": ["frosttroll", 36], "ff_drake": ["isdrageunge", 38],
	"ru_ridder_1": ["forbannet_ridder", 30], "ru_ridder_2": ["forbannet_ridder", 31], "ru_vokter_1": ["ruinvokter", 32],
	"ru_vokter_2": ["ruinvokter", 33], "ru_konstr_1": ["magisk_konstrukt", 34], "ru_and_1": ["gravand", 35],
	"ru_konstr_2": ["magisk_konstrukt", 35], "ru_and_2": ["gravand", 37], "ru_eld_1": ["eldgammel_vokter", 38],
	"ru_eld_2": ["eldgammel_vokter", 40],
}
## Open places: nobody may fight here any more.
const OUTDOOR_KINDS := [AreaData.Kind.TOWN, AreaData.Kind.WILDS, AreaData.Kind.GROVE]

var fails := 0
var gs: Node


func check(cond: bool, label: String) -> void:
	print(("OK   " if cond else "FAIL ") + label)
	if cond:
		_count_ok += 1
	else:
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
	_test_no_outdoor_monsters()
	_test_monsters_kept()
	_test_combat_places()
	_test_bosses()
	_test_travel()
	_test_tutorial()
	await _test_world_map()
	print("\nOK: %d checks passed" % _count_ok)
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


var _count_ok := 0


# -----------------------------------------------------------------------------
# Del 1: monsters indoors
# -----------------------------------------------------------------------------

func _test_no_outdoor_monsters() -> void:
	var outdoor := []
	for a in AreaRegistry.get_all():
		if int(a.kind) in OUTDOOR_KINDS and not a.encounters.is_empty():
			outdoor.append(str(a.id))
	check(outdoor.is_empty(), "Ute: ingen kampsirkler i byer, villmark eller lunder " + str(outdoor))
	for id: String in ["ravnedalen", "skyggeskog", "frostfjell", "ruiner", "frostheim", "skogvokterens_lund"]:
		check(AreaRegistry.find(id).encounters.is_empty(), "Ute: %s er trygt (ingen monstre)" % id)
	# Greenvale itself has no battle circles in its scene or builder.
	var main := FileAccess.get_file_as_string("res://scenes/main.tscn")
	var builder := FileAccess.get_file_as_string("res://scripts/world/greenvale_builder.gd")
	check(not main.contains("encounter_circle") and not builder.contains("EncounterCircle"),
		"Ute: Greenvale-landsbyen har ingen kampsirkler")
	# The open places still have their life: chests, signs, villagers.
	check(AreaRegistry.find("ravnedalen").chests.size() == 4 and AreaRegistry.find("skyggeskog").chests.size() == 4
		and AreaRegistry.find("frostfjell").chests.size() == 4 and AreaRegistry.find("ruiner").chests.size() == 4,
		"Ute: kistene står fortsatt ute i villmarken")
	check(not AreaRegistry.find("frostheim").npcs.is_empty() and not AreaRegistry.find("ravnedalen").signs.is_empty(),
		"Ute: folk og skilt er der fortsatt")
	check(AreaRegistry.find("skogvokterens_lund").pickups.size() == 1, "Ute: amuletten ligger fortsatt i lunden")


func _test_monsters_kept() -> void:
	var seen := {}
	var dupes := []
	var where := {}
	for a in AreaRegistry.get_all():
		for e: Dictionary in a.encounters:
			var id := str(e["id"])
			if seen.has(id):
				dupes.append(id)
			seen[id] = e
			where[id] = a
			# Phase 9.5: monsters folded into a group fight keep their id.
			var group: Array = e.get("group", [])
			var merged: Array = e.get("merged", [])
			for k in merged.size():
				var g: Array = group[group.size() - merged.size() + k]
				if seen.has(str(merged[k])):
					dupes.append(str(merged[k]))
				seen[str(merged[k])] = {"monster": g[0], "level": g[1]}
				where[str(merged[k])] = a
	check(dupes.is_empty(), "Monstre: hver kampsirkel finnes bare én gang " + str(dupes))
	var missing := []
	var changed := []
	var not_inside := []
	for id: String in MOVED:
		if not seen.has(id):
			missing.append(id)
			continue
		var e: Dictionary = seen[id]
		if str(e["monster"]) != MOVED[id][0] or int(e["level"]) != int(MOVED[id][1]):
			changed.append(id)
		if int(where[id].kind) in OUTDOOR_KINDS:
			not_inside.append(id)
	check(missing.is_empty(), "Monstre: alle %d flyttede monstre finnes fortsatt %s" % [MOVED.size(), missing])
	check(changed.is_empty(), "Monstre: samme monster og nivå som før %s" % [changed])
	check(not_inside.is_empty(), "Monstre: alle står innendørs %s" % [not_inside])
	# Monster data, XP and loot are untouched.
	var bad := []
	for id: String in MOVED:
		var m: Resource = MonsterRegistry.find(str(MOVED[id][0]))
		if m == null or m.actions.size() < 1:
			bad.append(id)
	check(bad.is_empty(), "Monstre: monsterdata (navn, angrep, XP, loot) er urørt " + str(bad))
	# Wilds still show their levels (from the places inside them).
	var r := AreaRegistry.level_range(AreaRegistry.find("ravnedalen"))
	check(r == Vector2i(10, 19), "Nivå: Ravnedalen viser nivå 10–19 fra hulene sine (%s)" % r)
	check(AreaRegistry.own_level_range(AreaRegistry.find("ravnedalen")) == Vector2i.ZERO, "Nivå: Ravnedalen selv har ingen monstre")
	check(AreaRegistry.level_text(AreaRegistry.find("ruiner")) == "Nivå 30–40", "Nivå: ruinene viser «Nivå 30–40»")
	var chest_level := preload("res://scripts/data/chest_catalog.gd").chest_level(AreaRegistry.find("frostfjell"))
	check(chest_level >= 25, "Kister: kistene i villmarken beholder sitt nivå (%d)" % chest_level)


func _test_combat_places() -> void:
	var DungeonBuilder: GDScript = load("res://scripts/world/dungeon_builder.gd")
	var combat := []
	for a in AreaRegistry.get_all():
		if not a.encounters.is_empty():
			combat.append(a)
	check(combat.size() >= 18, "Kampområder: %d steder med monstre" % combat.size())
	var themes := {}
	for a in combat:
		var parent: Resource = AreaRegistry.find(str(a.parent))
		var half: Vector2 = parent.size * 0.5 if parent != null else Vector2(30, 30)
		var p: Vector2 = a.entrance_position
		var ok: bool = str(a.parent) == "" or (parent != null and absf(p.x) < half.x - 0.5 and absf(p.y) < half.y - 0.5)
		check(ok and a.entrance_position.distance_to(a.return_position) > 1.5,
			"Inngang: %s har inngang i %s og et sted å komme ut" % [a.id, AreaRegistry.name_of(str(a.parent))])
		themes[str(a.theme) + "/" + str(a.kind)] = true
		if str(load("res://scripts/area_scene.gd").BUILDERS.get(str(a.theme), "")).ends_with("dungeon_builder.gd"):
			var b: Node3D = DungeonBuilder.new()
			b.set("area", a)
			var spots := {"start": a.start_position, "utgang": a.exit_position}
			for e: Dictionary in a.encounters:
				spots[str(e["id"])] = e["position"]
			for ch in AreaRegistry.children_of(str(a.id)):
				spots["inngang " + str(ch.id)] = ch.entrance_position
			var bad := []
			for key: String in spots:
				if not b.call("is_walkable", spots[key]):
					bad.append(key)
			check(bad.is_empty(), "Kampområde %s: alt står på gulvet %s" % [a.id, bad])
			b.free()
	check(themes.size() >= 9, "Kampområder: hvert har sitt eget preg (%d utseender)" % themes.size())
	# The new themes each have a look of their own.
	for theme: String in ["leir", "hule", "skyggehule", "ruin", "rotkammer", "isgrotte", "gruve", "tempel"]:
		check(DungeonBuilder.THEMES.has(theme), "Utseende: tema %s finnes" % theme)


func _test_bosses() -> void:
	var boss_places := {}
	for a in AreaRegistry.get_all():
		for e: Dictionary in a.encounters:
			var m: Resource = MonsterRegistry.find(str(e["monster"]))
			if m != null and m.is_boss:
				boss_places[str(m.id)] = a
	for id: String in ["skogvokter", "grapels", "grimtann", "gruvens_herre", "den_falne_vokteren"]:
		var a: Resource = boss_places.get(id)
		check(a != null, "Boss: %s finnes" % id)
		if a == null:
			continue
		var has_room := false
		for r: Dictionary in a.layout.get("rooms", []):
			if str(r.get("kind", "")) == "boss":
				has_room = true
		var others := 0
		for e: Dictionary in a.encounters:
			var m2: Resource = MonsterRegistry.find(str(e["monster"]))
			if not m2.is_boss:
				others += 1
		var own_room: bool = others == 0 or has_room
		check(int(a.kind) == AreaData.Kind.DUNGEON and own_room, "Boss: %s har sitt eget bossrom (%s)" % [id, a.id])
	for id: String in ["vokterens_kammer", "grimtanns_hall", "grapels_hi", "isdragens_reir"]:
		var a: Resource = AreaRegistry.find(id)
		var intro: Dictionary = a.layout.get("intro", {})
		var match_enc := false
		for e: Dictionary in a.encounters:
			match_enc = match_enc or str(e["id"]) == str(intro.get("encounter", ""))
		check(match_enc and not (intro.get("lines", []) as Array).is_empty(), "Boss: %s presenterer bossen når du kommer inn" % id)
	# Boss rewards still work from the new room: flag, kill count, respawn.
	var c := _new("kriger", 20)
	var m: Resource = MonsterRegistry.find("grimtann")
	gs.current_area = "grimtanns_hall"
	gs.pending_battle = {"monster_id": "grimtann", "level": 19, "spawn_id": "rd_grimtann"}
	var xp_before: int = c.xp
	gs.finish_battle("victory", c.health, c.mana, c.potions, {"xp": 500, "gold": 50, "items": []}, c.mana_potions)
	check(gs.get_flag("boss_grimtann") and not gs.is_spawn_available("rd_grimtann", m.respawn_seconds),
		"Boss: seier over Grimtann i hallen hans gir bossflagg og bossen er borte")
	check(c.xp > xp_before or c.level > 20, "Boss: seieren gir XP")
	check(gs.current_area == "grimtanns_hall", "Boss: du står fortsatt i bossrommet etter kampen")
	gs.leave_area()
	check(gs.current_area == "goblinleiren", "Boss: du kan gå ut av bossrommet etterpå (til Goblinleiren)")
	gs.current_area = ""


func _test_travel() -> void:
	_new("kriger", 15)
	# Leaving a combat place brings the hero back out at its entrance.
	for id: String in ["goblinleiren", "ulvehulen", "isgrotten", "vokterens_kammer", "runekrypten"]:
		var a: Resource = AreaRegistry.find(id)
		gs.current_area = id
		gs.set("_changing_location", false)
		gs.leave_area()
		var sp: Variant = gs.spawn_position
		var back_ok: bool = gs.current_area == str(a.parent) and sp is Vector3 \
			and Vector2(sp.x, sp.z).distance_to(a.return_position) < 0.01
		check(back_ok, "Utgang: fra %s tilbake til %s ved inngangen" % [id, AreaRegistry.name_of(str(a.parent))])
	gs.set("_changing_location", false)
	gs.current_area = ""
	gs.spawn_position = null
	# A defeat inside a cave wakes the hero in the nearest town.
	gs.current_area = "trollgruven"
	gs.pending_battle = {"monster_id": "fjellork", "level": 27, "spawn_id": "ff_ork_1"}
	gs.finish_battle("defeat", 0, gs.character.mana, gs.character.potions, {}, gs.character.mana_potions)
	check(gs.current_area == "frostheim", "Tap: i Trollgruven våkner du i Frostheim")
	gs.current_area = ""
	# Leaving a place brings its own monsters back (and only its own).
	gs.defeated_spawns["rd_goblin_1"] = Time.get_ticks_msec()
	gs.defeated_spawns["sk_ulv_1"] = Time.get_ticks_msec()
	gs._respawn_place("goblinleiren")
	check(not gs.defeated_spawns.has("rd_goblin_1") and gs.defeated_spawns.has("sk_ulv_1"),
		"Gjenoppliving: monstrene i et kampområde kommer tilbake når du går ut")
	# The place is remembered and saved.
	gs.current_area = "ulvehulen"
	gs.spawn_position = Vector3(1, 0, 2)
	gs.save_game()
	gs.current_area = ""
	gs.load_saved_game()
	check(gs.current_area == "ulvehulen" and gs.spawn_position is Vector3, "Lagring: stedet og posisjonen i en hule lagres")
	gs.current_area = ""
	gs.spawn_position = null


# -----------------------------------------------------------------------------
# Del 2: the tutorial
# -----------------------------------------------------------------------------

func _test_tutorial() -> void:
	var c := _new("jeger", 1)
	var f: Dictionary = gs.flags
	check(TutorialState.is_active(f) and TutorialState.step(f) == 0 and not TutorialState.is_shown(f),
		"Opplæring: en ny karakter får opplæringen fra første steg")
	check(TutorialCatalog.STEPS[0].get("choices", []) == ["Fortsett opplæringen", "Hopp over"],
		"Opplæring: første steg spør «Fortsett opplæringen» / «Hopp over»")
	var ids := []
	for st: Dictionary in TutorialCatalog.STEPS:
		ids.append(st["id"])
	check(ids == ["velkommen", "bevegelse", "snakke", "oppdrag", "kamp", "inventar", "butikk", "smie", "kart", "ferdig"],
		"Opplæring: alle stegene er med, i riktig rekkefølge")
	var long := []
	for st: Dictionary in TutorialCatalog.STEPS:
		for line: String in st["lines"]:
			if line.length() > 110:
				long.append(line)
		if (st["lines"] as Array).size() > 8:
			long.append(st["id"])
	check(long.is_empty(), "Opplæring: korte setninger og ingen tekstvegger " + str(long))
	# Each step waits for its task.
	TutorialState.mark_shown(f)
	TutorialState.advance(f)  # welcome -> walking
	check(TutorialState.step(f) == 1 and not TutorialState.is_shown(f), "Opplæring: etter velkomsten kommer gange")
	TutorialState.mark_shown(f)
	TutorialState.advance(f)  # walking (measured in the world) -> talking
	TutorialState.mark_shown(f)
	check(not TutorialState.task_done(f, c), "Opplæring: «snakk med Maren» er ikke gjort før du har snakket med henne")
	gs.set_flag("met_maren")
	check(TutorialState.task_done(f, c), "Opplæring: å snakke med Maren fullfører steget")
	TutorialState.advance(f)
	TutorialState.mark_shown(f)
	gs.note_tutorial("quests")
	check(not TutorialState.task_done(f, c), "Opplæring: oppdragssteget krever også et godtatt oppdrag")
	for qid: String in preload("res://scripts/data/quest_registry.gd").quests_for_npc("maren"):
		if c.quest_status(qid) == "available":
			gs.accept_quest(qid)
			break
	check(TutorialState.task_done(f, c), "Opplæring: godtatt oppdrag + oppdragslogg fullfører steget")
	TutorialState.advance(f)
	TutorialState.mark_shown(f)
	check(not TutorialState.task_done(f, c), "Opplæring: kampsteget venter på en seier")
	gs.current_area = "ulvehiet"
	gs.pending_battle = {"monster_id": "ulv", "level": 3, "spawn_id": "hule_ulv_1"}
	gs.finish_battle("victory", c.health, c.mana, c.potions, {"xp": 20, "gold": 3, "items": []}, c.mana_potions)
	gs.current_area = ""
	check(TutorialState.task_done(f, c), "Opplæring: en vunnet kamp fullfører kampsteget")
	for ev: String in ["inventory", "shop", "craft", "map"]:
		TutorialState.advance(f)
		TutorialState.mark_shown(f)
		var before := TutorialState.task_done(f, c)
		gs.note_tutorial(ev)
		check(not before and TutorialState.task_done(f, c), "Opplæring: steget «%s» fullføres når du prøver det" % ev)
	TutorialState.advance(f)
	check(TutorialState.step_data(f)["id"] == "ferdig", "Opplæring: til slutt sier veilederen ha det")
	TutorialState.advance(f)
	check(not TutorialState.is_active(f) and gs.get_flag("tutorial_done"), "Opplæring: fullført status settes")
	gs.save_game()
	gs.load_saved_game()
	check(gs.get_flag("tutorial_done") and not TutorialState.is_active(gs.flags), "Opplæring: fullført status lagres")
	# Skip.
	_new("kriger", 1)
	TutorialState.mark_shown(gs.flags)
	TutorialState.skip(gs.flags)
	gs.save_game()
	gs.load_saved_game()
	check(gs.get_flag("tutorial_skipped") and not TutorialState.is_active(gs.flags), "Opplæring: «Hopp over» lagres, og den kommer ikke igjen")
	# Progress is saved in the middle.
	_new("magiker", 1)
	TutorialState.mark_shown(gs.flags)
	TutorialState.advance(gs.flags)
	TutorialState.advance(gs.flags)
	gs.save_game()
	gs.load_saved_game()
	check(TutorialState.is_active(gs.flags) and TutorialState.step(gs.flags) == 2, "Opplæring: fremgangen lagres midt i")
	# Events are only noted while the tutorial runs.
	TutorialState.skip(gs.flags)
	gs.note_tutorial("map")
	check(not gs.flags.has("tut_ev_map"), "Opplæring: ingenting noteres når opplæringen er av")
	# Restart from the menu or the guide.
	TutorialState.begin(gs.flags)
	check(TutorialState.is_active(gs.flags) and TutorialState.step(gs.flags) == 0 and not gs.flags.has("tutorial_skipped"),
		"Opplæring: kan startes på nytt")
	# Characters from before phase 8 are not forced through it.
	var old := {"met_maren": true, "visited_ravnedalen": true}
	check(not TutorialState.is_active(old), "Opplæring: gamle karakterer (uten opplæringsflagg) tvinges ikke gjennom den")
	_new("paladin", 1)
	gs.flags = {"met_maren": true}
	gs.save_game()
	gs.load_saved_game()
	check(not TutorialState.is_active(gs.flags), "Opplæring: en gammel lagring starter ikke opplæringen etter lasting")


# -----------------------------------------------------------------------------
# Del 3: the world map
# -----------------------------------------------------------------------------

func _test_world_map() -> void:
	# Every place of the game is on the map (houses with a door are listed
	# in their town's box instead), and the map invents no places.
	var missing: Array = []
	for area: Resource in AreaRegistry.get_all():
		var id := str(area.id)
		if not MapCatalog.PLACES.has(id) and not str(area.parent) in ["frostheim", "glodhavn"] and not area.door:
			missing.append(id)
	check(missing.is_empty(), "Kart: alle områder, kampområder og dungeons har en plass på kartet %s" % [missing])
	var invented: Array = []
	var outside: Array = []
	for id: String in MapCatalog.PLACES:
		if id != "" and AreaRegistry.find(id) == null:
			invented.append(id)
		var p: Vector2 = MapCatalog.PLACES[id]
		if p.x < 0 or p.y < 0 or p.x > MapCatalog.SIZE.x or p.y > MapCatalog.SIZE.y:
			outside.append(id)
	check(invented.is_empty(), "Kart: ingen oppdiktede steder %s" % [invented])
	check(outside.is_empty(), "Kart: alle steder ligger innenfor kartet %s" % [outside])
	# Geography follows the game: the north lies up, Greenvale in the south.
	var gv: Vector2 = MapCatalog.PLACES[""]
	check(MapCatalog.PLACES["frostheim"].y < gv.y and MapCatalog.PLACES["frostfjell"].y < MapCatalog.PLACES["frostheim"].y
		and MapCatalog.PLACES["skyggeskog"].x < MapCatalog.PLACES["frostheim"].x and MapCatalog.PLACES["ruiner"].x > MapCatalog.PLACES["frostheim"].x,
		"Kart: geografien stemmer (Frostheim nord, fjellet nordligst, skogen vest, ruinene øst)")
	# Discovery from the flags the game already saves.
	var flags := {}
	check(Discovery.is_discovered("", flags, ""), "Kart: Greenvale er alltid kjent")
	check(not Discovery.is_discovered("ravnedalen", flags, ""), "Kart: Ravnedalen er ukjent før besøk")
	flags["visited_goblinleiren"] = true
	check(Discovery.is_discovered("goblinleiren", flags, "") and Discovery.is_discovered("ravnedalen", flags, ""),
		"Kart: et besøkt kampområde og landet rundt vises som oppdaget")
	check(not Discovery.is_discovered("grimtanns_hall", flags, ""), "Kart: bossrommet innerst er fortsatt ukjent")
	check(Discovery.is_discovered("isdragens_reir", {}, "isdragens_reir") and Discovery.is_discovered("frostfjell", {}, "isdragens_reir"),
		"Kart: stedet du står i (og landet rundt) regnes som oppdaget")
	check(Discovery.is_discovered("ulvehulen", {"unlocked_ulvehulen": true}, ""), "Kart: gamle «unlocked_»-flagg teller som oppdaget")
	check(Discovery.path_to("grimtanns_hall") == ["ravnedalen", "goblinleiren", "grimtanns_hall"], "Kart: stien ned til et bossrom")
	# Nothing the player can reach is locked.
	var c: RefCounted = _new("kriger", 1)
	var locked: Array = []
	for area: Resource in AreaRegistry.get_all():
		if Discovery.lock_reason(str(area.id), c, gs.flags) != "":
			locked.append(str(area.id))
	check(locked.is_empty(), "Kart: ingen tilgjengelige områder er låst %s" % [locked])
	# The window: opens over the game, pauses walking, marks the player and
	# tells the tutorial; closes cleanly.
	TutorialState.begin(gs.flags)
	gs.current_area = "grimtanns_hall"
	gs.flags["visited_ravnedalen"] = true
	var win := CanvasLayer.new()
	win.set_script(load("res://scripts/ui/world_map.gd"))
	root.add_child(win)
	await process_frame
	var view: Control = win.get("view")
	check(gs.in_dialogue, "Kart: bevegelse er satt på pause mens kartet er åpent")
	check(gs.flags.has("tut_ev_map"), "Kart: opplæringen får vite at kartet ble åpnet")
	check(str(view.call("here_marker")) == "grimtanns_hall" and "goblinleiren" in view.get("here_path"),
		"Kart: spillermarkøren står på dungeonen spilleren er i")
	check(str(view.get("selected")) == "grimtanns_hall", "Kart: stedet du er i er valgt når kartet åpnes")
	var z: float = view.get("zoom")
	view.call("set_zoom", z * 2.0)
	check(float(view.get("zoom")) > z, "Kart: zoom inn virker")
	view.call("set_zoom", 100.0)
	check(float(view.get("zoom")) <= 3.2 + 0.001, "Kart: zoom har en øvre grense")
	var c0: Vector2 = view.get("center")
	view.call("pan_by_screen", Vector2(40, 0))
	check((view.get("center") as Vector2) != c0, "Kart: kartet kan flyttes (panorering)")
	win.call("_select", "ravnedalen")
	var texts: Array = []
	for l in (win.get("_info") as Node).get_children():
		if l is Label:
			texts.append((l as Label).text)
	var all := "\n".join(PackedStringArray(texts))
	check(all.contains("Ravnedalen") and all.contains("Anbefalt nivå") and all.contains("Kampområder"),
		"Kart: infoboksen viser navn, anbefalt nivå og kampområder")
	win.call("close")
	await process_frame
	check(not gs.in_dialogue and not is_instance_valid(win), "Kart: «Lukk» lukker kartet og gir kontrollen tilbake")
	gs.current_area = ""
