extends RefCounted
## Central list of every place behind an entrance circle: the houses and
## dungeons of Greenvale (.tres files) and the northern lands (area_catalog.gd).
## Places form a tree through their `parent` ("" = Greenvale).

const AreaData := preload("res://scripts/data/area_data.gd")
const AreaCatalog := preload("res://scripts/data/area_catalog.gd")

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
	_link_doors(out)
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


## Lowest and highest monster level in a place, as Vector2i(min, max).
## Places without battle circles give Vector2i(0, 0).
static func level_range(area: Resource) -> Vector2i:
	var lo := 999
	var hi := 0
	for e: Dictionary in area.encounters:
		lo = mini(lo, int(e["level"]))
		hi = maxi(hi, int(e["level"]))
	return Vector2i(lo, hi) if hi > 0 else Vector2i(0, 0)


## Recommended level range text, e.g. "Nivå 20–30" ("" when no monsters).
static func level_text(area: Resource) -> String:
	var r := level_range(area)
	if r.y <= 0:
		return ""
	return "Nivå %d" % r.x if r.x == r.y else "Nivå %d–%d" % [r.x, r.y]


## Why the hero may not go in ("" = open). `character`: character_data.gd.
## A place that was opened once stays open (flag "unlocked_<id>").
static func lock_reason(area: Resource, character: RefCounted, flags: Dictionary) -> String:
	if area == null or character == null:
		return ""
	if flags.get("unlocked_" + str(area.id), false):
		return ""
	var parts: Array[String] = []
	if int(area.requires_level) > 0 and character.level < int(area.requires_level):
		parts.append("nivå %d" % int(area.requires_level))
	var quest_id := str(area.requires_quest)
	if quest_id != "" and character.quests.status(quest_id) != "completed":
		parts.append("oppdraget «%s»" % _quest_title(quest_id))
	var started := str(area.requires_quest_started)
	if started != "" and not character.quests.status(started) in ["active", "ready", "completed"]:
		parts.append("oppdraget «%s»" % _quest_title(started))
	if parts.is_empty():
		return ""
	if str(area.locked_text) != "":
		return str(area.locked_text)
	return "Krever " + " og ".join(parts) + "."


static func _quest_title(quest_id: String) -> String:
	var q: Dictionary = preload("res://scripts/data/quest_registry.gd").find(quest_id)
	return str(q.get("title", quest_id))
