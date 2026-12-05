extends RefCounted
## Lists every playable class. To add a class: create a .tres file in
## res://data/classes/ (using character_class.gd) and add its path here.

const CLASS_PATHS := [
	"res://data/classes/kriger.tres",
	"res://data/classes/magiker.tres",
	"res://data/classes/jeger.tres",
	"res://data/classes/paladin.tres",
]
const DEFAULT_CLASS_ID := "kriger"

static var _classes: Array[Resource] = []


static func get_all() -> Array[Resource]:
	if _classes.is_empty():
		for path: String in CLASS_PATHS:
			var res := load(path)
			if res == null:
				push_error("Fant ikke klassefil: %s" % path)
				continue
			_classes.append(res)
	return _classes


static func find(class_id: String) -> Resource:
	for cls in get_all():
		if cls.id == class_id:
			return cls
	return null


static func find_or_default(class_id: String) -> Resource:
	var cls := find(class_id)
	return cls if cls != null else find(DEFAULT_CLASS_ID)


## Highest value of a stat across all classes (for scaling stat bars).
static func max_stat(stat: String) -> int:
	var best := 1
	for cls in get_all():
		best = maxi(best, int(cls.get(stat)))
	return best
