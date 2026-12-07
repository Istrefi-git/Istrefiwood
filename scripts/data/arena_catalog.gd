extends RefCounted
## Arenas (phase 9.5): towers of rooms fought through in one run. Each arena
## is a place (area_registry.gd reads these like the other catalogues) whose
## layout holds "arena": its floors and rooms. arena_room.gd shows one room
## at a time; finishing it opens the gate to the next.
##
## Arena keys (besides the usual place keys):
##   "arena_def": {
##     "level": typical level (rewards), "first_xp": share of a level's XP
##     for the first completion, "repeat_xp": share for later runs,
##     "gold": completion gold, "items": completion items [[id, n]],
##     "floors": [{"name", "rooms": [room, ...]}, ...]}
##   room: {"type", "name", "text" (shown on entering), ...}
##     type "kamp" / "gruppe" / "flere" / "elite" / "boss":
##          "fights": [{"monster", "level", "group": [[id, level(, elite)]],
##                      "elite": bool}]
##     type "kiste":     "chest": {"gold", "items": [[id, n]], "potions"}
##     type "mekanisme": "puzzle": {"stones": [names], "order": [names],
##                       "clue": text on the tablet}
##     type "utforsk":   "hidden": {"at": Vector2, "clue": text}
##     type "tom":       nothing to do (a breather without healing)
## Fights get the ids "<arena>_f<floor>_r<room>_<n>"; the room's fights are
## also listed as the place's encounters so the run (run_state.gd) knows them.

## Where the fights of a room stand (by number of fights in the room).
const FIGHT_SPOTS := {
	1: [Vector2(0, -2.5)],
	2: [Vector2(-3.6, -2.0), Vector2(3.6, -2.0)],
	3: [Vector2(-4.8, -1.0), Vector2(0, -4.2), Vector2(4.8, -1.0)],
}

const ARENAS := {
	# =====================================================================
	# GREENVALE - Prøvearenaen (test arena, 3 floors x 5 rooms, level 2-9)
	# =====================================================================
	"provearenaen": {
		"display_name": "Prøvearenaen",
		"subtitle": "~ tre etasjer, femten rom, én mester ~",
		"kind": "dungeon", "theme": "arena",
		"parent": "", "entrance_position": Vector2(-18.5, -15.5), "return_position": Vector2(-16.6, -13.8),
		"size": Vector2(24, 28), "camera_distance": 21.0,
		"exit_position": Vector2(0, 12.2), "start_position": Vector2(0, 10.2),
		"arena": "forest",
		"layout": {
			"levels": "Nivå 2-9",
			"rooms": [
				{"id": "sal", "c": Vector2(0, -1.0), "s": Vector2(19, 19), "kind": "arena"},
				{"id": "port", "c": Vector2(0, 11.0), "s": Vector2(6, 4), "kind": ""},
			],
			"halls": [[Vector2(0, 9.6), Vector2(0, 8.0), 4.0]],
			"lights": [Vector2(-7.5, -8.5), Vector2(7.5, -8.5), Vector2(-7.5, 6.5), Vector2(7.5, 6.5)],
			"arena": true,
		},
		"arena_def": {
			"level": 6, "first_xp": 1.2, "repeat_xp": 0.35, "gold": 220,
			"items": [["helsedrikk", 2], ["arenamerke", 3]],
			"floors": [
				{"name": "Sandgropen", "rooms": [
					{"type": "kamp", "name": "Oppvarming",
						"text": "En goblin venter på sanden. Publikum vil se blod.",
						"fights": [{"monster": "goblin", "level": 2}]},
					{"type": "gruppe", "name": "Flokken",
						"text": "En ulv og en goblin har gått sammen. Velg hvem du slår først.",
						"fights": [{"monster": "ulv", "level": 3, "group": [["goblin", 2]]}]},
					{"type": "utforsk", "name": "Den skjulte spaken",
						"text": "Porten er låst. En innskrift sier at nøkkelen er skjult i rommet.",
						"hidden": {"at": Vector2(-7.6, -6.4),
							"clue": "«Der den knuste søylen kaster skygge mot nordvest, venter spaken.»"}},
					{"type": "flere", "name": "To ringer",
						"text": "To kamper venter. Du får ikke hvile mellom dem.",
						"fights": [{"monster": "goblin", "level": 3, "group": [["goblin", 3]]},
							{"monster": "ulv", "level": 4}]},
					{"type": "elite", "name": "Sandulven",
						"text": "En elite-ulv med arr over hele snuten. Den har drept mange før deg.",
						"fights": [{"monster": "ulv", "level": 4, "elite": true}]},
				]},
				{"name": "Steinsalen", "rooms": [
					{"type": "gruppe", "name": "Ulvetrioen",
						"text": "Tre ulver sirkler rundt deg. Et angrep som treffer alle kan redde deg.",
						"fights": [{"monster": "ulv", "level": 5, "group": [["ulv", 4], ["ulv", 4]]}]},
					{"type": "mekanisme", "name": "Himmelsteinene",
						"text": "Fire steiner med tegn står i ring. Tavlen ved porten forteller rekkefølgen.",
						"puzzle": {"stones": ["Måne", "Sol", "Stjerne", "Ild"], "order": ["Sol", "Ild", "Måne", "Stjerne"],
							"clue": "«Først stiger solen og tenner ilden. Når ilden har brent ut, kommer månen, og sist våkner stjernene.»"}},
					{"type": "elite", "name": "Goblinhøvdingens livvakt",
						"text": "En elite-goblinkriger og en sjaman som helbreder ham. Stopp sjamanen først?",
						"fights": [{"monster": "goblinkriger", "level": 6, "elite": true, "group": [["goblinsjaman", 5]]}]},
					{"type": "kiste", "name": "Skattkammeret",
						"text": "En kiste står midt i rommet. Ta det du trenger, veien videre blir hardere.",
						"chest": {"gold": 60, "potions": 1, "items": [["manadrikk", 1], ["arenamerke", 1]]}},
					{"type": "flere", "name": "Tre ringer",
						"text": "Tre grupper venter i hver sin ring. Spar på drikkene.",
						"fights": [{"monster": "rover", "level": 5, "group": [["rover", 5]]},
							{"monster": "goblinsjaman", "level": 6, "group": [["goblin", 5]]},
							{"monster": "ulv", "level": 6, "group": [["ulv", 5]]}]},
				]},
				{"name": "Tronsalen", "rooms": [
					{"type": "gruppe", "name": "Kjemperne",
						"text": "Fire arenakjempere går inn på sanden samtidig.",
						"fights": [{"monster": "arenakjemper", "level": 7,
							"group": [["arenakjemper", 6], ["rover", 7], ["goblinsjaman", 6]]}]},
					{"type": "elite", "name": "Tvillingene",
						"text": "To elite-kjempere som alltid kjemper side om side.",
						"fights": [{"monster": "arenakjemper", "level": 7, "elite": true, "group": [["arenakjemper", 7, true]]}]},
					{"type": "mekanisme", "name": "Mesterens segl",
						"text": "Mesteren slipper ingen inn uten å kjenne seglene. Les tavlen nøye.",
						"puzzle": {"stones": ["Skjold", "Krone", "Sverd", "Ild"], "order": ["Sverd", "Skjold", "Ild", "Krone"],
							"clue": "«Med sverdet vinner du kampen, med skjoldet overlever du den. Gjennom ilden blir du herdet, og først da bærer du kronen.»"}},
					{"type": "gruppe", "name": "Siste prøve",
						"text": "Fem fiender på én gang. Den som overlever dette, møter mesteren.",
						"fights": [{"monster": "goblinkriger", "level": 7,
							"group": [["ulv", 7], ["goblinsjaman", 7], ["rover", 7], ["ulv", 8]]}]},
					{"type": "boss", "name": "Arenamesteren",
						"text": "Arenamesteren trer fram. «Du har kommet langt. Her slutter veien.»",
						"fights": [{"monster": "arenamester", "level": 9}]},
				]},
			],
		},
	},
}

static var _built: Dictionary = {}


## The arenas as place dictionaries (with their fights as encounters).
static func areas() -> Dictionary:
	if not _built.is_empty():
		return _built
	for id: String in ARENAS:
		var d: Dictionary = (ARENAS[id] as Dictionary).duplicate(true)
		var def: Dictionary = d["arena_def"]
		d.erase("arena_def")
		d["layout"]["arena"] = def
		var encounters: Array = []
		for f in (def["floors"] as Array).size():
			var rooms: Array = def["floors"][f]["rooms"]
			for r in rooms.size():
				var fights: Array = rooms[r].get("fights", [])
				var spots: Array = FIGHT_SPOTS[clampi(fights.size(), 1, 3)]
				for k in fights.size():
					var ft: Dictionary = fights[k]
					var e := {"id": fight_id(id, f, r, k), "monster": ft["monster"], "level": int(ft["level"]),
						"position": spots[k], "group": ft.get("group", []), "elite": bool(ft.get("elite", false))}
					encounters.append(e)
		d["encounters"] = encounters
		_built[id] = d
	return _built


static func fight_id(arena_id: String, floor_i: int, room_i: int, k: int) -> String:
	return "%s_f%d_r%d_%d" % [arena_id, floor_i, room_i, k]
