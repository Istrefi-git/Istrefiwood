extends RefCounted
## Central list of all monster types.

const MONSTER_PATHS := [
	"res://data/monsters/goblin.tres",
	"res://data/monsters/ulv.tres",
	"res://data/monsters/skogvokter.tres",
]


static func get_all() -> Array[Resource]:
	var out: Array[Resource] = []
	for path: String in MONSTER_PATHS:
		var res := load(path)
		if res:
			out.append(res)
	return out


static func find(id: String) -> Resource:
	for m in get_all():
		if m.id == id:
			return m
	return null
