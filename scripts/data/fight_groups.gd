extends RefCounted
## Fights with several enemies (phase 9.5). Every house, cave and dungeon
## holds 1-4 battle circles, and every circle hides 1-4 enemies.
##
## The places are written in their catalogs as one circle per monster; this
## table folds them into fights. Each fight lists encounter ids: the first
## one keeps its circle (id, position, intro), the others join its group as
## [monster, level]. Their ids are kept in "merged" (same order as "group")
## so old saves and tests can still find where a monster went.
## Places not listed keep their circles as written.

const FIGHTS := {
	"forlatt_hus": [["hus_goblin_1"], ["hus_goblin_2"]],
	"ulvehiet": [["hule_ulv_1", "lund_ulv_1"], ["hule_goblin"], ["hule_ulv_2", "lund_ulv_2"]],
	"gruve": [
		["gr_gob_1", "gr_edd_1"],
		["gr_arb_1", "gr_gob_2"],
		["gr_stein_1", "gr_gob_3", "gr_edd_2"],
		["gr_arb_2", "gr_gob_4", "gr_edd_3"],
	],
	"gruvedypet": [
		["gd_stein_1", "gd_arb_1"],
		["gd_edd_1", "gd_edd_2", "gd_gob_1"],
		["gd_stein_2", "gd_arb_2", "gd_stein_3"],
		["gd_boss"],
	],
	"skyggetempel": [
		["st_prest_1", "st_ridder_1"],
		["st_mag_1", "st_prest_2", "st_vokter_1"],
		["st_ridder_2", "st_mag_2", "st_prest_3"],
	],
	"helligdom": [
		["hd_vokter_1", "hd_ridder_1", "hd_prest_1", "hd_mag_1"],
		["hd_vokter_2", "hd_mag_2", "hd_prest_2"],
		["hd_boss"],
	],
	"goblinleiren": [
		["rd_goblin_1", "rd_goblin_2"],
		["rd_sjaman_1"],
		["rd_kriger_2", "rd_kriger_1", "rd_sjaman_2"],
	],
	"ulvehulen": [["rd_ulv_1"], ["rd_ulv_2", "rd_ulv_3"]],
	"roverskjulet": [["rd_rover_2", "rd_rover_1", "rd_rover_3"]],
	"skyggehulen": [
		["sk_ulv_1", "sk_ulv_2", "sk_ulv_3"],
		["sk_gob_1", "sk_gob_2", "sk_gob_3"],
	],
	"glemte_tempel": [
		["sk_and_1", "sk_and_2"],
		["sk_kriger_1"],
		["sk_jeger_1", "sk_jeger_2"],
		["sk_kriger_3", "sk_kriger_2"],
	],
	# Phase 10: Askelandet
	"svovelgrotta": [
		["sv_kryp_1", "sv_kryp_2"],
		["sv_ulv_1", "sv_ulv_2"],
		["sv_kryp_3", "sv_and_1"],
		["sv_and_2", "sv_kryp_4"],
	],
	"askeleiren": [
		["al_kult_1", "al_kult_2"],
		["al_golem_1"],
		["al_kult_3", "al_and_1", "al_ulv_1"],
		["al_golem_2", "al_kult_4", "al_and_2"],
	],
	"obsidiantarnet": [
		["ot_ridder_1", "ot_prest_1"],
		["ot_kjempe_1", "ot_prest_2", "ot_ridder_2"],
		["ot_ridder_3", "ot_prest_3", "ot_kjempe_2"],
		["ot_boss"],
	],
	"drakeredet": [
		["dr_drake_1", "dr_kult_1", "dr_and_1"],
		["dr_drake_2"],
		["dr_kjempe_1", "dr_and_2"],
		["dr_drake_3", "dr_drake_4"],
	],
	"ildfjellets_hjerte": [
		["ih_ridder_1", "ih_drake_1"],
		["ih_golem_1"],
		["ih_kjempe_1", "ih_prest_1"],
		["ih_boss"],
	],
	"isgrotten": [
		["ff_ulv_1", "ff_ulv_2", "ff_ulv_3"],
		["ff_golem_1"],
		["ff_golem_3", "ff_golem_2"],
	],
	"trollgruven": [
		["ff_ork_1", "ff_ork_2"],
		["ff_ork_3"],
		["ff_troll_1", "ff_troll_2"],
	],
	"ruinhallen": [["ru_ridder_1", "ru_ridder_2"], ["ru_and_1", "ru_and_2"]],
	"runekrypten": [
		["ru_vokter_1", "ru_vokter_2"],
		["ru_konstr_1", "ru_konstr_2"],
		["ru_eld_1"],
		["ru_eld_2"],
	],
}

## Most enemies in one fight, and most fights in one place.
const MAX_ENEMIES := 4
const MAX_FIGHTS := 4


## Folds an area's encounters into its fights (in place on the area).
static func apply(area: Resource) -> void:
	var plan: Array = FIGHTS.get(str(area.id), [])
	if plan.is_empty():
		return
	var by_id := {}
	for e: Dictionary in area.encounters:
		by_id[str(e["id"])] = e
	var out: Array = []
	for fight: Array in plan:
		if not by_id.has(str(fight[0])):
			push_warning("Ukjent kamp i %s: %s" % [area.id, fight[0]])
			continue
		var lead: Dictionary = (by_id[str(fight[0])] as Dictionary).duplicate(true)
		var group: Array = (lead.get("group", []) as Array).duplicate()
		var merged: Array = []
		for i in range(1, fight.size()):
			var member: Dictionary = by_id.get(str(fight[i]), {})
			if member.is_empty():
				push_warning("Ukjent kamp i %s: %s" % [area.id, fight[i]])
				continue
			group.append([str(member["monster"]), int(member["level"])])
			merged.append(str(member["id"]))
		lead["group"] = group
		if not merged.is_empty():
			lead["merged"] = merged
		out.append(lead)
	area.encounters = out


## Where an old encounter id lives now: the circle that holds it.
## Returns {} when the id is unknown.
static func circle_of(encounter_id: String) -> Dictionary:
	for area_id: String in FIGHTS:
		for fight: Array in FIGHTS[area_id]:
			if encounter_id in fight:
				return {"area": area_id, "circle": str(fight[0])}
	return {}
