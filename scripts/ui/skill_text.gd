extends RefCounted
## Norwegian texts describing an attack (skill_data.gd): mana cost, strength
## and its special properties. Used by the attack choice panel.

const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const StatusEffects := preload("res://scripts/battle/status_effects.gd")


static func cost_text(skill: Resource) -> String:
	var cost := CombatRules.skill_mana_cost(skill)
	return "Gratis" if cost == 0 else "%d mana" % cost


## "Styrke 2,4x": the attack's worth compared with a plain attack.
static func strength_text(skill: Resource) -> String:
	# Trained attacks (phase 10 ranks) hit harder than their base value.
	var rank_factor := CombatRules.skill_power(skill) / maxf(0.01, float(skill.power))
	return "Styrke %sx" % _decimal(CombatRules.skill_value(skill) * rank_factor)


## Short list of what is special about the attack.
static func tags(skill: Resource) -> String:
	var out: Array[String] = []
	if skill.is_magic():
		out.append("Magi")
	if int(skill.hits) > 1:
		out.append("%d treff" % int(skill.hits))
	if float(skill.accuracy) >= 1.0:
		out.append("Bommer aldri")
	if float(skill.crit_bonus) >= 0.1:
		out.append("Ofte kritisk")
	if float(skill.defense_ignore) > 0.0:
		out.append("Overser %d %% forsvar" % roundi(skill.defense_ignore * 100.0))
	if float(skill.stun_chance) > 0.0:
		out.append("Lammer %d %%" % roundi(skill.stun_chance * 100.0))
	if float(skill.heal_percent) > 0.0:
		out.append("Helbreder %d %%" % roundi(skill.heal_percent * 100.0))
	if skill.guard:
		out.append("Gir forsvar")
	if bool(skill.aoe):
		out.append("Treffer alle")
	var st := str(skill.get("status")) if skill.get("status") != null else ""
	if st != "" and float(skill.status_chance) > 0.0:
		out.append("%s %d %%" % [StatusEffects.display_name(st), roundi(skill.status_chance * 100.0)])
	var own := str(skill.get("self_status")) if skill.get("self_status") != null else ""
	if own != "":
		out.append("Gir %s" % StatusEffects.display_name(own).to_lower())
	var rank := int(skill.get("rank")) if skill.get("rank") != null else 1
	if rank > 1:
		out.append("Rang %d" % rank)
	return "  -  ".join(out)


static func _decimal(value: float) -> String:
	return ("%.1f" % value).replace(".", ",")
