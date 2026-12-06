extends RefCounted
## DiscoveryManager (phase 8): which places the player has found. Built on
## the flags the game already saves when a place is entered ("visited_<id>"
## since phase 7, "unlocked_<id>" since phase 6), so older saves show the
## places they have already been to. Greenvale is always known.

const AreaRegistry := preload("res://scripts/data/area_registry.gd")


## True if the player has been in this place, or in a place inside it, or
## stands in it (or inside it) right now.
static func is_discovered(id: String, flags: Dictionary, current_area: String) -> bool:
	if id == "":
		return true
	if flags.has("visited_" + id) or flags.has("unlocked_" + id):
		return true
	if id in path_to(current_area):
		return true
	for child in AreaRegistry.children_of(id):
		if is_discovered(str(child.id), flags, ""):
			return true
	return false


## The chain of places from the top down to `area_id` (Greenvale not
## included), e.g. "grimtanns_hall" -> ["ravnedalen", "goblinleiren", "grimtanns_hall"].
static func path_to(area_id: String) -> Array:
	var out: Array = []
	var area: Resource = AreaRegistry.find(area_id)
	var guard := 0
	while area != null and guard < 20:
		out.push_front(str(area.id))
		area = AreaRegistry.find(str(area.parent))
		guard += 1
	return out


## The lock reason of a place ("" = open). No place is locked today; the map
## still shows a lock if the game ever closes one.
static func lock_reason(id: String, character: RefCounted, flags: Dictionary) -> String:
	var area: Resource = AreaRegistry.find(id)
	if area == null or character == null:
		return ""
	return AreaRegistry.lock_reason(area, character, flags)


## How many of these places are discovered.
static func count_discovered(ids: Array, flags: Dictionary, current_area: String) -> int:
	var n := 0
	for id: String in ids:
		if is_discovered(id, flags, current_area):
			n += 1
	return n
