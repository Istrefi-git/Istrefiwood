extends RefCounted
## Progress of the tutorial (phase 8), kept in GameState.flags so it is saved
## with the character. Pure functions on the flags dictionary (easy to test).
##
##   tutorial_active   true while the tutorial runs (set for new characters)
##   tutorial_step     index of the current step (tutorial_catalog.gd STEPS)
##   tutorial_shown    index of the last step the guide has explained
##   tutorial_done     the player finished it
##   tutorial_skipped  the player chose «Hopp over»
##   tut_ev_<event>    the player has done this (only noted while active)
##
## Characters from before phase 8 have none of these flags: the tutorial is
## not active for them and never starts by itself (they can start it from
## the menu or by talking to the guide).

const TutorialCatalog := preload("res://scripts/data/tutorial_catalog.gd")

## Things the player can do that steps wait for.
const EVENTS := ["quests", "battle", "inventory", "shop", "craft", "map"]


static func begin(flags: Dictionary) -> void:
	for key: String in flags.keys():
		if key.begins_with("tut_ev_"):
			flags.erase(key)
	flags["tutorial_active"] = true
	flags["tutorial_step"] = 0
	flags["tutorial_shown"] = -1
	flags.erase("tutorial_done")
	flags.erase("tutorial_skipped")


static func is_active(flags: Dictionary) -> bool:
	return bool(flags.get("tutorial_active", false))


static func step(flags: Dictionary) -> int:
	return int(flags.get("tutorial_step", 0))


static func step_data(flags: Dictionary) -> Dictionary:
	var i := step(flags)
	return TutorialCatalog.STEPS[i] if i >= 0 and i < TutorialCatalog.STEPS.size() else {}


static func count() -> int:
	return TutorialCatalog.STEPS.size()


## True once the guide has explained the current step.
static func is_shown(flags: Dictionary) -> bool:
	return int(flags.get("tutorial_shown", -1)) >= step(flags)


static func mark_shown(flags: Dictionary) -> void:
	flags["tutorial_shown"] = step(flags)


## On to the next step (the tutorial ends after the last one).
static func advance(flags: Dictionary) -> void:
	if not is_active(flags):
		return
	var next := step(flags) + 1
	if next >= count():
		finish(flags)
		return
	flags["tutorial_step"] = next


static func finish(flags: Dictionary) -> void:
	flags["tutorial_active"] = false
	flags["tutorial_done"] = true
	flags.erase("tutorial_skipped")


static func skip(flags: Dictionary) -> void:
	flags["tutorial_active"] = false
	flags["tutorial_skipped"] = true


static func record_event(flags: Dictionary, event: String) -> void:
	if is_active(flags):
		flags["tut_ev_" + event] = true


## Is the task of the current step done? ("move" is measured by tutorial.gd.)
static func task_done(flags: Dictionary, character: RefCounted) -> bool:
	var done: Dictionary = step_data(flags).get("done", {})
	match str(done.get("type", "")):
		"":
			return true
		"flag":
			return bool(flags.get(str(done["flag"]), false))
		"event":
			return bool(flags.get("tut_ev_" + str(done["event"]), false))
		"quest":
			return has_taken_quest(character) and bool(flags.get("tut_ev_" + str(done["event"]), false))
	return false


static func has_taken_quest(character: RefCounted) -> bool:
	if character == null:
		return false
	for quest_id: String in character.quests.states.keys():
		if character.quest_status(quest_id) != "available":
			return true
	return false


## "Opplæring 3/8" style progress (the welcome and the goodbye do not count).
static func progress_text(flags: Dictionary) -> String:
	return "OPPLÆRING  %d / %d" % [clampi(step(flags), 1, count() - 2), count() - 2]
