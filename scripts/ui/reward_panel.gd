extends "res://scripts/ui/modal_panel.gd"
## Reward screen after handing in a quest: XP, gold and the items (with
## icon, rarity and bonuses). Rewards that did not fit in the bag are
## listed as waiting (collect them from the inventory).

const Currency := preload("res://scripts/data/currency.gd")
const QuestRegistry := preload("res://scripts/data/quest_registry.gd")
const RewardList := preload("res://scripts/ui/reward_list.gd")


var _opened_msec := 0


func show_report(report: Dictionary) -> void:
	_opened_msec = Time.get_ticks_msec()
	var quest := QuestRegistry.find(str(report.get("quest", "")))
	# Arenas (phase 9.5) reuse the panel with their own heading and title.
	var heading := UIStyle.make_label(str(report.get("heading", "OPPDRAG FULLFØRT!")), 40, UIStyle.GOLD, 8)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(heading)
	var title := _label(_box, str(report.get("title", quest.get("title", ""))), 22, UIStyle.PARCHMENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var xp := _label(_box, "+%d XP     +%d sølv" % [int(report["xp"]), int(report["gold"])], 28, Color("ffd84a"))
	xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if int(report.get("gold_coins", 0)) > 0:
		var coins := _label(_box, "+%s!" % Currency.gold_text(int(report["gold_coins"])), 26, Color("ffe27a"))
		coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if int(report.get("levels_gained", 0)) > 0:
		var lvl := _label(_box, "NIVÅ OPP!  Du er nå nivå %d" % GameState.character.level, 22, Color("7dffb2"))
		lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for line: String in report.get("notes", []):
		var n := _label(_box, line, 16, Color("9fd0ff"), 460)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not report["items"].is_empty():
		_label(_box, "Gjenstander:", 16, UIStyle.GOLD)
		RewardList.add_rows(_box, report["items"], 50.0, 460.0)
	if not report["pending"].is_empty():
		var note := _label(_box, "Inventaret ditt er fullt! Gjenstandene venter på deg - åpne Inventar og trykk «Hent belønninger».",
			15, Color("ff9b7a"), 460)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ok := UIStyle.make_button("Fortsett", true, 20, Vector2(240, 52))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(close)
	_box.add_child(ok)
	_refit()


func _unhandled_input(event: InputEvent) -> void:
	# Ignore the key that closed the conversation a moment ago.
	if Time.get_ticks_msec() - _opened_msec < 500:
		return
	if event is InputEventKey and event.pressed and not event.is_echo() \
			and event.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE, KEY_E]:
		close()
		get_viewport().set_input_as_handled()
