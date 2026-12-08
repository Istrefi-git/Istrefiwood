extends RefCounted
## Central list of every place behind an entrance circle: the houses and
## dungeons of Greenvale (.tres files), the northern lands (area_catalog.gd)
## and the indoor combat places of phase 8 (combat_area_catalog.gd).
## Places form a tree through their `parent` ("" = Greenvale).

const AreaData := preload("res://scripts/data/area_data.gd")
const AreaCatalog := preload("res://scripts/data/area_catalog.gd")
const CombatAreaCatalog := preload("res://scripts/data/combat_area_catalog.gd")
const ArenaCatalog := preload("res://scripts/data/arena_catalog.gd")
const FightGroups := preload("res://scripts/data/fight_groups.gd")

const AREA_PATHS := [
	"res://data/areas/forlatt_hus.tres",
	"res://data/areas/ulvehiet.tres",
	"res://data/areas/skogvokterens_lund.tres",
]

static var _cache: Array[Resource] = []


static func get_all() -> Array[Resource]:
	if not _cache.is_empty():
		return _cache
	var out: Array[Resource] = []
	for path: String in AREA_PATHS:
		var res := load(path)
		if res:
			out.append(res)
	for id: String in AreaCatalog.AREAS:
		out.append(_from_dict(id, AreaCatalog.AREAS[id]))
	for id: String in CombatAreaCatalog.AREAS:
		out.append(_from_dict(id, CombatAreaCatalog.AREAS[id]))
	var arenas := ArenaCatalog.areas()
	for id: String in arenas:
		out.append(_from_dict(id, arenas[id]))
	_link_doors(out)
	for area in out:
		FightGroups.apply(area)
	_cache = out
	return out


## Houses in a town's layout that name an "area": the door circle stands just
## in front of the door, and the hero comes back out a little further away.
static func _link_doors(areas: Array[Resource]) -> void:
	for town in areas:
		for house: Dictionary in town.layout.get("houses", []):
			var child_id := str(house.get("area", ""))
			if child_id == "":
				continue
			for child in areas:
				if child.id != child_id:
					continue
				var pos: Vector2 = house["pos"]
				var size: Vector3 = house["size"]
				var r := deg_to_rad(float(house.get("rot", 0.0)))
				var out := Vector2(sin(r), cos(r))
				if str(child.parent) == "":
					child.parent = town.id
				if child.entrance_position == Vector2.ZERO:
					child.entrance_position = pos + out * (size.y * 0.5 + 1.6)
				if child.return_position == Vector2.ZERO:
					child.return_position = pos + out * (size.y * 0.5 + 3.0)
				child.door = true


static func _from_dict(id: String, d: Dictionary) -> Resource:
	var area: Resource = AreaData.new()
	area.id = id
	for key: String in d:
		if key == "kind":
			area.kind = AreaData.Kind.get(str(d[key]).to_upper(), AreaData.Kind.HOUSE) if d[key] is String else int(d[key])
		else:
			area.set(key, d[key])
	return area


static func find(id: String) -> Resource:
	if id == "":
		return null
	for area in get_all():
		if area.id == id:
			return area
	return null


## The places whose entrance circle stands in `parent_id` ("" = Greenvale).
static func children_of(parent_id: String) -> Array[Resource]:
	var out: Array[Resource] = []
	for area in get_all():
		if str(area.parent) == parent_id:
			out.append(area)
	return out


## Display name of a place ("" = Greenvale).
static func name_of(id: String) -> String:
	var area := find(id)
	return "Greenvale" if area == null else str(area.display_name)


## The nearest town at or above a place ("" = Greenvale). A defeated hero
## wakes up there.
static func home_town(id: String) -> String:
	var area := find(id)
	var guard := 0
	while area != null and guard < 20:
		if area.is_town:
			return str(area.id)
		area = find(str(area.parent))
		guard += 1
	return ""


## Lowest and highest monster level in a place and every place inside it
## (its caves, camps and boss rooms), as Vector2i(min, max). Since phase 8
## the monsters of the wilds live behind entrances, so a wild area shows
## the levels of its combat places. Places without monsters give (0, 0).
static func level_range(area: Resource) -> Vector2i:
	var lo := 999
	var hi := 0
	var todo: Array[Resource] = [area]
	var guard := 0
	while not todo.is_empty() and guard < 200:
		guard += 1
		var a: Resource = todo.pop_back()
		var r := own_level_range(a)
		if r.y > 0:
			lo = mini(lo, r.x)
			hi = maxi(hi, r.y)
		# A town beyond the place is a hub of its own (phase 10: Glødhavn
		# lies behind De gamle ruinene): its levels are not the place's.
		for child: Resource in children_of(str(a.id)):
			if not child.is_town:
				todo.append(child)
	return Vector2i(lo, hi) if hi > 0 else Vector2i(0, 0)


## Lowest and highest level of the battle circles in this place only.
static func own_level_range(area: Resource) -> Vector2i:
	var lo := 999
	var hi := 0
	for e: Dictionary in area.encounters:
		lo = mini(lo, int(e["level"]))
		hi = maxi(hi, int(e["level"]))
		# The rest of a group fight counts too.
		for g: Array in e.get("group", []):
			lo = mini(lo, int(g[1]))
			hi = maxi(hi, int(g[1]))
	return Vector2i(lo, hi) if hi > 0 else Vector2i(0, 0)


## The place that owns a battle circle ("" if none).
static func owner_of_spawn(spawn_id: String) -> String:
	for a in get_all():
		for e: Dictionary in a.encounters:
			if str(e["id"]) == spawn_id:
				return str(a.id)
	return ""


## Recommended level range text, e.g. "Nivå 20–30" ("" when no monsters).
static func level_text(area: Resource) -> String:
	var r := level_range(area)
	if r.y <= 0:
		return ""
	return "Nivå %d" % r.x if r.x == r.y else "Nivå %d–%d" % [r.x, r.y]


## Kept for older callers: nothing is locked any more ("" = open).
static func lock_reason(_area: Resource, _character: RefCounted, _flags: Dictionary) -> String:
	# No place is locked any more: the player may walk everywhere. The level
	# of a place is only a recommendation (shown on the banner and the sign).
	return ""

static func _quest_title(quest_id: String) -> String:
	var q: Dictionary = preload("res://scripts/data/quest_registry.gd").find(quest_id)
	return str(q.get("title", quest_id))
