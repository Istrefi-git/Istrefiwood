extends RefCounted
## Central list of the houses and dungeons reachable from Greenvale.

const AREA_PATHS := [
	"res://data/areas/forlatt_hus.tres",
	"res://data/areas/ulvehiet.tres",
	"res://data/areas/skogvokterens_lund.tres",
]


static func get_all() -> Array[Resource]:
	var out: Array[Resource] = []
	for path: String in AREA_PATHS:
		var res := load(path)
		if res:
			out.append(res)
	return out


static func find(id: String) -> Resource:
	if id == "":
		return null
	for area in get_all():
		if area.id == id:
			return area
	return null


## Lowest and highest monster level in a place, as Vector2i(min, max).
static func level_range(area: Resource) -> Vector2i:
	var lo := 999
	var hi := 0
	for e: Dictionary in area.encounters:
		lo = mini(lo, int(e["level"]))
		hi = maxi(hi, int(e["level"]))
	return Vector2i(lo, hi) if hi > 0 else Vector2i(1, 1)
