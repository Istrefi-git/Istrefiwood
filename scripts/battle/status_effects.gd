extends RefCounted
## Phase 10: status effects in battle. Attacks (skill_data.gd `status`,
## `self_status`) and monster attacks (monster_action.gd `status`) can put
## them on a fighter; they last a few of that fighter's own turns.
##
##  Harmful (debuffs):
##    gift      poison: damage at the end of each of the victim's turns
##    brann     fire: stronger damage over fewer turns
##    blodning  bleeding: damage over time (physical)
##    frost     chilled: slower (acts later, dodges less)
##    svekket   weakened: deals less damage
##    sarbar    exposed: takes more damage
##  Helpful (buffs, mostly from the hero's own attacks):
##    raseri    fury: deals more damage
##    steinhud  stone skin: takes less damage
##    fokus     focus: more critical hits
##    hast      haste: faster
##    fornyelse renewal: heals a share of max health each turn
##
## Damage over time is fixed when the effect lands (from the attacker's
## strength against the victim's defense), so it never grows on its own.
## Combatant.statuses holds {id: {"turns": n, "amount": damage per turn}}.

const Combatant := preload("res://scripts/battle/combatant.gd")

## Per effect: name, colour, default turns and what it does:
##   dot (power per turn, like an attack's power), attack / taken / speed
##   (multipliers), crit (added chance), regen (share of max health per turn).
const DEFS := {
	"gift": {"name": "Gift", "short": "GIFT", "color": "8be05a", "turns": 3, "dot": 0.3, "debuff": true,
		"land": "%s er forgiftet!", "tick": "%s tar giftskade.", "end": "Giften slipper taket i %s."},
	"brann": {"name": "Brann", "short": "BRANN", "color": "ff8a3a", "turns": 2, "dot": 0.45, "debuff": true,
		"land": "%s står i brann!", "tick": "%s brenner.", "end": "Flammene rundt %s dør ut."},
	"blodning": {"name": "Blødning", "short": "BLØR", "color": "ff5a5a", "turns": 3, "dot": 0.3, "debuff": true,
		"land": "%s blør!", "tick": "%s blør.", "end": "%s slutter å blø."},
	"frost": {"name": "Nedkjølt", "short": "FROST", "color": "8fd3ff", "turns": 2, "speed": 0.7, "debuff": true,
		"land": "%s er nedkjølt og blir tregere!", "end": "%s er ikke nedkjølt lenger."},
	"svekket": {"name": "Svekket", "short": "SVAK", "color": "c9a0ff", "turns": 2, "attack": 0.8, "debuff": true,
		"land": "%s er svekket og slår svakere!", "end": "%s får kreftene tilbake."},
	"sarbar": {"name": "Sårbar", "short": "SÅRBAR", "color": "ffd166", "turns": 2, "taken": 1.25, "debuff": true,
		"land": "%s er sårbar og tar mer skade!", "end": "%s er ikke sårbar lenger."},
	"raseri": {"name": "Raseri", "short": "RASERI", "color": "ff6a4a", "turns": 3, "attack": 1.3,
		"land": "%s fylles av raseri!", "end": "Raseriet til %s legger seg."},
	"steinhud": {"name": "Steinhud", "short": "STEIN", "color": "c8c0b0", "turns": 3, "taken": 0.7,
		"land": "Huden til %s blir hard som stein!", "end": "Steinhuden til %s smuldrer."},
	"fokus": {"name": "Fokus", "short": "FOKUS", "color": "ffe27a", "turns": 3, "crit": 0.25,
		"land": "%s fokuserer og ser hver svakhet!", "end": "%s mister fokuset."},
	"hast": {"name": "Hast", "short": "HAST", "color": "9affc8", "turns": 3, "speed": 1.35,
		"land": "%s blir lynrask!", "end": "Hasten til %s ebber ut."},
	"fornyelse": {"name": "Fornyelse", "short": "FORNY", "color": "7affa0", "turns": 3, "regen": 0.08,
		"land": "Et varmt lys fornyer %s.", "end": "Fornyelsen rundt %s blekner."},
}

## Bosses shake off control: harmful effects that are not damage over time
## land this much less often on them.
const BOSS_RESIST := 0.5
## Monster attacks land their effects this much less often than written
## (the hero fights many battles in a row; effects should spice them up,
## not decide them).
const MONSTER_CHANCE := 0.6
## Worth of each effect for one turn, in "plain hits" (combat_rules.gd uses it
## to price attacks in mana).
const VALUE_PER_TURN := {
	"frost": 0.12, "svekket": 0.18, "sarbar": 0.22,
	"raseri": 0.22, "steinhud": 0.2, "fokus": 0.12, "hast": 0.1,
}


static func exists(id: String) -> bool:
	return DEFS.has(id)


static func def(id: String) -> Dictionary:
	return DEFS.get(id, {})


static func display_name(id: String) -> String:
	return str(def(id).get("name", id))


static func color(id: String) -> Color:
	return Color(str(def(id).get("color", "ffffff")))


static func is_debuff(id: String) -> bool:
	return bool(def(id).get("debuff", false))


static func is_dot(id: String) -> bool:
	return def(id).has("dot")


static func default_turns(id: String) -> int:
	return int(def(id).get("turns", 2))


## Worth of an effect that lands with `chance` and lasts `turns`, in plain hits.
static func value(id: String, chance: float, turns: int) -> float:
	if not exists(id):
		return 0.0
	var t := turns if turns > 0 else default_turns(id)
	var d := def(id)
	var v := 0.0
	if d.has("dot"):
		v = float(d["dot"]) * t
	elif d.has("regen"):
		v = float(d["regen"]) * t * 3.0
	else:
		v = float(VALUE_PER_TURN.get(id, 0.15)) * t
	return v * clampf(chance, 0.0, 1.0)


## Chance an effect lands on `target` (bosses resist control effects).
static func chance_against(id: String, chance: float, target: Combatant) -> float:
	if is_debuff(id) and not is_dot(id) and target.source != null and target.source.get("is_boss"):
		return chance * BOSS_RESIST
	return chance


## Puts an effect on `target` (a stronger or longer copy refreshes it).
## `amount` is the damage per turn for damage-over-time effects.
static func apply(target: Combatant, id: String, turns: int = 0, amount: int = 0) -> void:
	if not exists(id) or not target.is_alive():
		return
	var t := turns if turns > 0 else default_turns(id)
	var old: Dictionary = target.statuses.get(id, {})
	target.statuses[id] = {"turns": maxi(t, int(old.get("turns", 0))), "amount": maxi(amount, int(old.get("amount", 0)))}


static func has(c: Combatant, id: String) -> bool:
	return c.statuses.has(id)


static func clear(c: Combatant) -> void:
	c.statuses.clear()


# --- What the effects do (combat_rules.gd reads these) -----------------------

static func _product(c: Combatant, key: String) -> float:
	var f := 1.0
	if c == null:
		return f
	for id: String in c.statuses:
		var d := def(id)
		if d.has(key):
			f *= float(d[key])
	return f


static func attack_mult(c: Combatant) -> float:
	return _product(c, "attack")


static func taken_mult(c: Combatant) -> float:
	return _product(c, "taken")


static func speed_mult(c: Combatant) -> float:
	return _product(c, "speed")


static func crit_bonus(c: Combatant) -> float:
	var b := 0.0
	if c == null:
		return b
	for id: String in c.statuses:
		b += float(def(id).get("crit", 0.0))
	return b


## End of the fighter's own turn: damage over time and renewal take effect,
## then every effect loses a turn. Returns events for the battle scene:
##   status_tick {target, index, id, amount, remaining, max, text}
##   heal {target, index, amount, remaining}
##   status_end {target, index, id, text}
static func tick(c: Combatant) -> Array:
	var events: Array = []
	if c.statuses.is_empty() or not c.is_alive():
		return events
	var who := "player" if c.is_player else "enemy"
	for id: String in c.statuses.keys():
		var d := def(id)
		var e: Dictionary = c.statuses[id]
		if d.has("dot") and c.is_alive():
			var taken := c.take_damage(maxi(1, int(e.get("amount", 1))))
			events.append({"type": "status_tick", "target": who, "index": c.index, "id": id, "amount": taken,
				"remaining": c.health, "max": c.max_health, "text": str(d.get("tick", "%s tar skade.")) % c.display_name})
			if not c.is_alive():
				break
		elif d.has("regen") and c.health < c.max_health:
			var healed := c.heal(maxi(1, roundi(c.max_health * float(d["regen"]))))
			if healed > 0:
				events.append({"type": "heal", "target": who, "index": c.index, "amount": healed, "remaining": c.health})
		e["turns"] = int(e.get("turns", 1)) - 1
		if int(e["turns"]) <= 0:
			c.statuses.erase(id)
			events.append({"type": "status_end", "target": who, "index": c.index, "id": id,
				"text": str(d.get("end", "%s er fri.")) % c.display_name})
	if not c.is_alive():
		c.statuses.clear()
	return events


## Short text for the battle cards: [[label, colour], ...].
static func chips(c: Combatant) -> Array:
	var out: Array = []
	for id: String in c.statuses:
		out.append(["%s %d" % [str(def(id).get("short", id)), int(c.statuses[id].get("turns", 0))], color(id)])
	return out
