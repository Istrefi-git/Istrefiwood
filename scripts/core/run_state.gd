extends RefCounted
## Runs through dungeons and arenas (phase 9.5). A "run" is one visit to a
## combat place: it starts when the hero walks in, remembers every fight won
## and every reward given while it lasts, and ends when the hero walks out,
## falls, or clears the whole place.
##
##   - A won fight stays won for the rest of the run (moving between the
##     rooms and levels of the same place, saving and loading included).
##   - Its reward is given once: the fight cannot be started again in the run.
##   - Leaving early, or being defeated, throws the run away: the next visit
##     starts from the beginning with every monster back.
##   - Clearing every fight registers the run as completed ("run_done_<id>"
##     counts completions); the next visit is a fresh, replayable run.
##
## A place's run covers the place and the combat places below it (the mine
## and its depths share one run). The data lives in GameState.runs (saved):
##   runs[root id] = {"id": n, "status": "active" | "completed",
##                    "cleared": {spawn id: true}, "rewarded": {key: true},
##                    "started": unix time, + arena keys (arena_run.gd)}

const AreaRegistry := preload("res://scripts/data/area_registry.gd")

static var _root_cache: Dictionary = {}
static var _spawn_cache: Dictionary = {}


## The place whose run an area belongs to ("" = no run: towns, wilds,
## houses without monsters, Greenvale).
static func root_of(area_id: String) -> String:
	if area_id == "":
		return ""
	if _root_cache.has(area_id):
		return _root_cache[area_id]
	var area := AreaRegistry.find(area_id)
	var root := ""
	if area != null and _fights_here(area):
		root = area_id
		var parent := AreaRegistry.find(str(area.parent))
		while parent != null and _fights_here(parent):
			root = str(parent.id)
			parent = AreaRegistry.find(str(parent.parent))
	_root_cache[area_id] = root
	return root


## True for places with battles (arenas count too).
static func _fights_here(area: Resource) -> bool:
	return not area.encounters.is_empty() or (area.layout is Dictionary and (area.layout as Dictionary).has("arena"))


## The run place of a battle circle ("" if it is in no run).
static func root_of_spawn(spawn_id: String) -> String:
	if _spawn_cache.is_empty():
		for a: Resource in AreaRegistry.get_all():
			for e: Dictionary in a.encounters:
				_spawn_cache[str(e["id"])] = str(a.id)
	var area_id: String = _spawn_cache.get(spawn_id, "")
	return root_of(area_id) if area_id != "" else ""


## Every battle circle of a run place (the place and the places below it).
static func spawns_of(root: String) -> Array:
	var out: Array = []
	for a: Resource in AreaRegistry.get_all():
		if root_of(str(a.id)) == root:
			for e: Dictionary in a.encounters:
				out.append(str(e["id"]))
	return out


static func is_active(runs: Dictionary, root: String) -> bool:
	return runs.has(root) and typeof(runs[root]) == TYPE_DICTIONARY


## Starts a fresh run unless one is already going. Returns true if new.
static func begin(runs: Dictionary, root: String, counter: int = 0) -> bool:
	if root == "" or is_active(runs, root):
		return false
	runs[root] = {"id": counter, "status": "active", "cleared": {}, "rewarded": {},
		"started": int(Time.get_unix_time_from_system())}
	return true


static func is_cleared(runs: Dictionary, root: String, spawn_id: String) -> bool:
	return is_active(runs, root) and (runs[root]["cleared"] as Dictionary).has(spawn_id)


## A fight won in the run. Returns false if it was already won (no reward
## may be given twice).
static func clear(runs: Dictionary, root: String, spawn_id: String) -> bool:
	if not is_active(runs, root):
		return false
	var cleared: Dictionary = runs[root]["cleared"]
	if cleared.has(spawn_id):
		return false
	cleared[spawn_id] = true
	(runs[root]["rewarded"] as Dictionary)[spawn_id] = true
	return true


## Marks a one-off reward of the run (an arena chest, a room bonus) as given.
## Returns false if it was given already in this run.
static func give_once(runs: Dictionary, root: String, key: String) -> bool:
	if not is_active(runs, root):
		return false
	var rewarded: Dictionary = runs[root]["rewarded"]
	if rewarded.has(key):
		return false
	rewarded[key] = true
	return true


## Fights won / fights in the place.
static func progress(runs: Dictionary, root: String) -> Vector2i:
	var all := spawns_of(root)
	var done := 0
	if is_active(runs, root):
		var cleared: Dictionary = runs[root]["cleared"]
		for s: String in all:
			if cleared.has(s):
				done += 1
	return Vector2i(done, all.size())


## Fights still to win in the run.
static func remaining(runs: Dictionary, root: String) -> Array:
	var out: Array = []
	for s: String in spawns_of(root):
		if not is_cleared(runs, root, s):
			out.append(s)
	return out


## True once every fight of the place is won in this run.
static func all_cleared(runs: Dictionary, root: String) -> bool:
	var p := progress(runs, root)
	return p.y > 0 and p.x >= p.y


## Marks the run completed (once). Returns true the first time.
static func complete(runs: Dictionary, root: String) -> bool:
	if not is_active(runs, root) or str(runs[root]["status"]) == "completed":
		return false
	runs[root]["status"] = "completed"
	return true


static func is_completed(runs: Dictionary, root: String) -> bool:
	return is_active(runs, root) and str(runs[root]["status"]) == "completed"


## Ends the run (left, defeated or done): the next visit starts fresh.
static func finish(runs: Dictionary, root: String) -> void:
	runs.erase(root)


## Cleans a loaded save: drops runs of places that no longer exist.
static func sanitize(data: Variant) -> Dictionary:
	var out := {}
	if typeof(data) != TYPE_DICTIONARY:
		return out
	for root: Variant in data:
		var r: Variant = data[root]
		if typeof(r) != TYPE_DICTIONARY or AreaRegistry.find(str(root)) == null:
			continue
		var run: Dictionary = (r as Dictionary).duplicate(true)
		if typeof(run.get("cleared")) != TYPE_DICTIONARY:
			run["cleared"] = {}
		if typeof(run.get("rewarded")) != TYPE_DICTIONARY:
			run["rewarded"] = {}
		if not run.has("status"):
			run["status"] = "active"
		out[str(root)] = run
	return out
