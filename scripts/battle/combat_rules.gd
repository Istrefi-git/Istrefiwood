extends RefCounted
## ALL combat numbers live here: damage, hit and crit chances, defense,
## potions, monster scaling by level, rewards and difficulty colours.
## Tune the constants below to balance the game.

const Combatant := preload("res://scripts/battle/combatant.gd")
const Loot := preload("res://scripts/core/loot.gd")
const MonsterCurve := preload("res://scripts/data/monster_curve.gd")
const StatusEffects := preload("res://scripts/battle/status_effects.gd")

## Higher = defense matters less. Damage is multiplied by K / (K + defense).
const DEFENSE_CONSTANT := 30.0
## Magic attacks only face this fraction of the target's defense.
const MAGIC_DEFENSE_FACTOR := 0.5
## Monster spells face this share of the hero's defense (heroes have much
## more defense than monsters, so half would make every spell deadly).
const MONSTER_MAGIC_DEFENSE_FACTOR := 0.75
## Level gap (phase 6 monsters): for every level a monster is ABOVE the hero
## it deals this much more damage and takes LEVEL_GAP_TAKEN less; below the
## hero the other way round. This is what makes orange and red circles
## dangerous. The monster's level itself still comes from the area.
const LEVEL_GAP_DEALT := 0.08
const LEVEL_GAP_TAKEN := 0.05
const LEVEL_GAP_MAX := 6
## "Forsvar" against an area attack (boss slams) only softens it this much.
const DEFEND_FACTOR_AOE := 0.7
## Random spread of every hit (+/- 10 %).
const DAMAGE_VARIANCE := 0.1
const BASE_CRIT_CHANCE := 0.05
## Extra crit chance per point of speed.
const CRIT_PER_SPEED := 0.004
const CRIT_MULTIPLIER := 1.6
## "Forsvar" multiplies incoming damage by this.
const DEFEND_FACTOR := 0.45
## Chance to dodge per point the defender is faster than the attacker (max 10 %).
const EVADE_PER_SPEED := 0.01
const MAX_EVADE := 0.1

const BASIC_ATTACK_POWER := 1.0
const BASIC_ATTACK_ACCURACY := 0.95

## --- Mana cost of attacks (see skill_value / skill_mana_cost) ---
## Mana per unit of value above a plain attack: an attack worth 2x a normal
## hit costs 15 mana, one worth 3x costs 30.
const MANA_PER_VALUE := 15.0
## Attacks worth at most this much (compared with a plain hit) are free.
const FREE_VALUE_LIMIT := 1.12
## Value of the extras an attack can have, in "plain hits":
const VALUE_PER_HEAL := 3.0        # healing 10 % of max health = 0.3 hits
const VALUE_PER_STUN := 1.0        # a 30 % stun chance = 0.3 hits
const VALUE_OF_GUARD := 0.35       # attacking and defending in one turn
const VALUE_PER_PIERCE := 0.35     # ignoring all defense = +35 % damage
const VALUE_OF_MAGIC := 1.15       # magic faces only half the defense
const VALUE_NEVER_MISS := 1.03     # cannot be dodged

## Bosses resist stuns: the chance is multiplied by this.
const BOSS_STUN_FACTOR := 0.5

const POTION_HEAL_PERCENT := 0.35
const POTION_MIN_HEAL := 30
const MANA_POTION_PERCENT := 0.4
const MANA_POTION_MIN := 20
const MAX_POTIONS := 100
const START_POTIONS := 3

## Monster XP grows by this fraction per level above the monster's base level.
const XP_GROWTH_PER_LEVEL := 0.15
## Monsters far below the hero give little XP: from this many levels below,
## every further level takes XP_PENALTY_PER_LEVEL away (never below the floor).
const XP_PENALTY_FROM := 3
const XP_PENALTY_PER_LEVEL := 0.18
const XP_PENALTY_FLOOR := 0.1
## After a defeat the player returns with this share of health and mana.
const DEFEAT_RECOVERY := 0.5

enum Difficulty { EASY, EVEN, HARD, DEADLY }
const DIFFICULTY_COLORS := {
	Difficulty.EASY: Color("6fdc6a"),
	Difficulty.EVEN: Color("ffd84a"),
	Difficulty.HARD: Color("ff9a3c"),
	Difficulty.DEADLY: Color("ff4d4d"),
}


# -----------------------------------------------------------------------------
# Damage
# -----------------------------------------------------------------------------

## Power used by magic attacks. Players: half their attack plus a tenth of
## their max mana (so mana-rich classes hit hardest with spells).
static func spell_power(c: Combatant) -> float:
	if not c.is_player:
		return float(c.attack)
	return c.attack * 0.5 + c.max_mana * 0.1


static func crit_chance(c: Combatant, bonus: float = 0.0) -> float:
	return clampf(BASE_CRIT_CHANCE + c.speed * CRIT_PER_SPEED + bonus + StatusEffects.crit_bonus(c), 0.0, 0.75)


## Speed after status effects (frost slows, haste speeds up): used for turn
## order and dodging.
static func speed_of(c: Combatant) -> int:
	if c.statuses.is_empty():
		return c.speed
	return maxi(1, roundi(c.speed * StatusEffects.speed_mult(c)))


static func hit_chance(attacker: Combatant, defender: Combatant, accuracy: float) -> float:
	var evade := clampf((speed_of(defender) - speed_of(attacker)) * EVADE_PER_SPEED, 0.0, MAX_EVADE)
	return accuracy - evade


## Resolves one hit. Returns {"hit": bool, "damage": int, "crit": bool}.
## `magic` uses spell power and halves the defense; `defense_ignore` removes
## a share of the defense; a defending target takes reduced damage.
static func roll_damage(attacker: Combatant, defender: Combatant, power: float, rng: RandomNumberGenerator,
		magic: bool = false, accuracy: float = BASIC_ATTACK_ACCURACY, crit_bonus: float = 0.0,
		defense_ignore: float = 0.0, aoe: bool = false) -> Dictionary:
	if rng.randf() > hit_chance(attacker, defender, accuracy):
		return {"hit": false, "damage": 0, "crit": false}
	var crit := rng.randf() < crit_chance(attacker, crit_bonus + float(attacker.effects.get("crit", 0.0)))
	var amount := expected_damage(attacker, defender, power, magic, defense_ignore)
	amount *= rng.randf_range(1.0 - DAMAGE_VARIANCE, 1.0 + DAMAGE_VARIANCE)
	if crit:
		amount *= CRIT_MULTIPLIER
	if defender.defending:
		amount *= DEFEND_FACTOR_AOE if aoe else DEFEND_FACTOR
	return {"hit": true, "damage": maxi(1, roundi(amount)), "crit": crit}


## Average damage before variance, crits and defending (also used by tests).
static func expected_damage(attacker: Combatant, defender: Combatant, power: float,
		magic: bool = false, defense_ignore: float = 0.0) -> float:
	var atk := spell_power(attacker) if magic else float(attacker.attack)
	var def := defender.defense * (1.0 - defense_ignore)
	if magic:
		def *= MAGIC_DEFENSE_FACTOR if attacker.is_player else MONSTER_MAGIC_DEFENSE_FACTOR
	return maxf(1.0, atk * power * DEFENSE_CONSTANT / (DEFENSE_CONSTANT + maxf(0.0, def)) * level_gap_factor(attacker, defender)
		* gear_damage_factor(attacker, defender, magic)
		* StatusEffects.attack_mult(attacker) * StatusEffects.taken_mult(defender))


## Damage per turn of a damage-over-time effect, fixed when it lands: the
## attacker's blow at the effect's power against half the victim's defense
## (ignoring buffs and debuffs, so it does not snowball).
static func dot_amount(attacker: Combatant, defender: Combatant, status_id: String) -> int:
	var d := StatusEffects.def(status_id)
	if not d.has("dot"):
		return 0
	var atk := spell_power(attacker) if attacker.is_player else float(attacker.attack)
	var def := defender.defense * 0.5
	return maxi(1, roundi(atk * float(d["dot"]) * DEFENSE_CONSTANT / (DEFENSE_CONSTANT + maxf(0.0, def))
		* level_gap_factor(attacker, defender)))


## Extra damage from the hero's gear effects: frost on every hit, magic
## damage for spells and bonus damage against the monster's family.
static func gear_damage_factor(attacker: Combatant, defender: Combatant, magic: bool) -> float:
	# Phase 10: the hero's magic resistance ("resist" on gear) against spells.
	if magic and defender.is_player and not attacker.is_player:
		return 1.0 - clampf(float(defender.effects.get("resist", 0.0)), 0.0, MAX_RESIST)
	var fx: Dictionary = attacker.effects
	if fx.is_empty():
		return 1.0
	var f := 1.0 + float(fx.get("frost", 0.0))
	if magic:
		f += float(fx.get("magic", 0.0))
	var family: String = str(defender.source.get("family")) if defender.source != null else ""
	if family != "":
		f += float((fx.get("vs", {}) as Dictionary).get(family, 0.0))
	return f


## Phase 10: the most magic damage gear can take away.
const MAX_RESIST := 0.4
## The mage's "Manaskjold" (from level 41): a share of every blow is paid
## with mana instead of health, growing by MANA_SHIELD_PER_LEVEL up to the max.
const MANA_SHIELD_FROM := 40
const MANA_SHIELD_PER_LEVEL := 0.02
const MANA_SHIELD_MAX := 0.3


static func mage_mana_shield(character: RefCounted) -> float:
	if str(character.get("class_id")) != "magiker":
		return 0.0
	return clampf((int(character.level) - MANA_SHIELD_FROM) * MANA_SHIELD_PER_LEVEL, 0.0, MANA_SHIELD_MAX)


## Damage factor from the level gap between hero and a phase 6 monster
## (1.0 for the phase 1-5 monsters, which are balanced by hand).
static func level_gap_factor(attacker: Combatant, defender: Combatant) -> float:
	var monster := defender if attacker.is_player else attacker
	if monster.source == null or not monster.source.get("use_curve"):
		return 1.0
	var gap := clampi(monster.level - (attacker.level if attacker.is_player else defender.level), -LEVEL_GAP_MAX, LEVEL_GAP_MAX)
	if attacker.is_player:
		return 1.0 - LEVEL_GAP_TAKEN * gap
	return 1.0 + LEVEL_GAP_DEALT * gap


## Who acts first: the faster fighter; ties go to the player.
static func player_goes_first(player: Combatant, enemy: Combatant) -> bool:
	return speed_of(player) >= speed_of(enemy)


static func potion_heal_amount(c: Combatant) -> int:
	return maxi(POTION_MIN_HEAL, roundi(c.max_health * POTION_HEAL_PERCENT))


static func mana_potion_amount(c: Combatant) -> int:
	return maxi(MANA_POTION_MIN, roundi(c.max_mana * MANA_POTION_PERCENT))


static func skill_heal_amount(c: Combatant, heal_percent: float) -> int:
	return maxi(1, roundi(c.max_health * heal_percent))


# -----------------------------------------------------------------------------
# Attacks: value and mana cost
# -----------------------------------------------------------------------------

## How much an attack is worth compared with a plain "Angrep" (= 1.0):
## damage per turn (power x hits, adjusted for hit chance, crits, defense
## ignored and magic) plus the worth of its extras (healing, stun, guard).
static func skill_value(skill: Resource) -> float:
	var accuracy := float(skill.accuracy)
	var hit_factor := minf(accuracy, 1.0) / BASIC_ATTACK_ACCURACY
	if accuracy >= 1.0:
		hit_factor *= VALUE_NEVER_MISS
	var crit_factor := 1.0 + float(skill.crit_bonus) * (CRIT_MULTIPLIER - 1.0)
	var pierce_factor := 1.0 + float(skill.defense_ignore) * VALUE_PER_PIERCE
	var magic_factor := VALUE_OF_MAGIC if skill.is_magic() else 1.0
	var damage := float(skill.power) * maxi(1, int(skill.hits)) * hit_factor * crit_factor * pierce_factor * magic_factor
	var extras := float(skill.heal_percent) * VALUE_PER_HEAL + float(skill.stun_chance) * VALUE_PER_STUN
	if skill.guard:
		extras += VALUE_OF_GUARD
	# Phase 10: status effects on the enemy (area attacks spread them to
	# everyone, which the area spread already accounts for) and on the user.
	var st := str(skill.get("status")) if skill.get("status") != null else ""
	if st != "":
		extras += StatusEffects.value(st, float(skill.status_chance), int(skill.status_turns))
	var own := str(skill.get("self_status")) if skill.get("self_status") != null else ""
	if own != "":
		extras += StatusEffects.value(own, 1.0, int(skill.self_status_turns))
	return damage + extras


## Phase 10: power of an attack at its rank. Every rank above 1 adds
## RANK_POWER of the base power; the mana cost stays that of rank 1, so
## training an attack makes it better value.
const RANK_POWER := 0.08
const MAX_RANK := 5


static func skill_power(skill: Resource) -> float:
	var rank := int(skill.get("rank")) if skill.get("rank") != null else 1
	return float(skill.power) * (1.0 + RANK_POWER * float(clampi(rank, 1, MAX_RANK) - 1))


## Mana cost: free for attacks no better than a plain hit, otherwise
## MANA_PER_VALUE per unit of value above 1.0, rounded to an even number.
static func skill_mana_cost(skill: Resource) -> int:
	if skill == null:
		return 0
	var value := skill_value(skill)
	if value <= FREE_VALUE_LIMIT:
		return 0
	return maxi(4, roundi((value - 1.0) * MANA_PER_VALUE / 2.0) * 2)


static func stun_chance_against(skill: Resource, target: Combatant) -> float:
	var chance := float(skill.stun_chance)
	if target.source != null and target.source.get("is_boss"):
		chance *= BOSS_STUN_FACTOR
	return chance


# -----------------------------------------------------------------------------
# Monsters and levels
# -----------------------------------------------------------------------------

## Stats of a monster type at a given level (linear growth from its base level).
static func monster_stats_for_level(monster: Resource, level: int) -> Dictionary:
	level = maxi(1, level)
	if monster.get("use_curve"):
		var cs := MonsterCurve.stats(level, monster.curve_mult)
		return {"level": level, "max_health": cs["max_health"], "attack": cs["attack"],
			"defense": cs["defense"], "speed": cs["speed"], "xp_reward": cs["xp"]}
	var d := float(level - int(monster.base_level))
	return {
		"level": level,
		"max_health": maxi(1, roundi(monster.max_health + monster.health_per_level * d)),
		"attack": maxi(1, roundi(monster.attack + monster.attack_per_level * d)),
		"defense": maxi(0, roundi(monster.defense + monster.defense_per_level * d)),
		"speed": maxi(1, roundi(monster.speed + monster.speed_per_level * d)),
		"xp_reward": monster_xp_reward(monster, level),
	}


## XP for beating `monster` at `level`. With `player_level` the XP shrinks
## for monsters far below the hero (see xp_penalty).
static func monster_xp_reward(monster: Resource, level: int, player_level: int = 0) -> int:
	var xp := 0.0
	if monster.get("use_curve"):
		xp = float(MonsterCurve.stats(level, monster.curve_mult)["xp"])
	else:
		var d := float(level - int(monster.base_level))
		xp = monster.xp_reward * (1.0 + XP_GROWTH_PER_LEVEL * d)
	return maxi(1, roundi(xp * xp_penalty(level, player_level)))


## Share of the XP kept when the hero is far above the monster's level.
static func xp_penalty(monster_level: int, player_level: int) -> float:
	var below := player_level - monster_level
	if player_level <= 0 or below < XP_PENALTY_FROM:
		return 1.0
	return maxf(XP_PENALTY_FLOOR, 1.0 - XP_PENALTY_PER_LEVEL * float(below - XP_PENALTY_FROM + 1))


## Standard gold of a catalogue monster at `level` (before its gold_mult).
static func standard_gold(level: int) -> float:
	return MonsterCurve.gold(level)


## Phase 9.5: elite monsters. Clearly stronger (not just more health) and
## worth more: more XP, more gold and an extra loot roll.
const ELITE_HP := 1.6
const ELITE_ATK := 1.2
const ELITE_DEF := 1.15
const ELITE_SPD := 1.1
const ELITE_XP := 2.5
const ELITE_GOLD := 2.0


## Group fights (phase 9.5): every enemy in a fight of n hits a bit softer and
## has a bit less health, so one fight against four is a hard fight, not four
## fights in a row without a breather. Index = number of enemies.
const GROUP_ATK := [1.0, 1.0, 0.8, 0.68, 0.6]
const GROUP_HP := [1.0, 1.0, 0.85, 0.75, 0.68]


static func apply_group_scale(c: Combatant, count: int) -> void:
	var i := clampi(count, 1, GROUP_ATK.size() - 1)
	if i <= 1:
		return
	c.max_health = maxi(1, roundi(c.max_health * float(GROUP_HP[i])))
	c.health = mini(c.health, c.max_health) if c.health < c.max_health else c.max_health
	c.attack = maxi(1, roundi(c.attack * float(GROUP_ATK[i])))


static func make_elite(c: Combatant) -> Combatant:
	if c.elite:
		return c
	c.elite = true
	c.display_name = "%s (elite)" % c.display_name
	c.max_health = roundi(c.max_health * ELITE_HP)
	c.health = c.max_health
	c.attack = roundi(c.attack * ELITE_ATK)
	c.defense = roundi(c.defense * ELITE_DEF)
	c.speed = roundi(c.speed * ELITE_SPD)
	return c


static func make_monster_combatant(monster: Resource, level: int) -> Combatant:
	var stats := monster_stats_for_level(monster, level)
	var c := Combatant.new()
	c.display_name = monster.display_name
	c.level = stats["level"]
	c.max_health = stats["max_health"]
	c.health = c.max_health
	c.attack = stats["attack"]
	c.defense = stats["defense"]
	c.speed = stats["speed"]
	c.source = monster
	return c


## Builds the player's combatant from the saved character (character_data.gd),
## with the TOTAL stats (base + gear, see get_total_stats()).
## `skills`: the attacks the hero carries (skill_data.gd, at most 4).
static func make_player_combatant(character: RefCounted, skills: Array) -> Combatant:
	var stats: Dictionary = character.get_total_stats()
	var c := Combatant.new()
	c.is_player = true
	c.display_name = character.character_name
	c.level = character.level
	c.max_health = stats["max_health"]
	c.health = clampi(character.health, 1, c.max_health)
	c.max_mana = stats["max_mana"]
	c.mana = clampi(character.mana, 0, c.max_mana)
	c.attack = stats["attack"]
	c.defense = stats["defense"]
	c.speed = stats["speed"]
	c.potions = character.potions
	c.mana_potions = character.mana_potions
	if character.has_method("count_category"):
		c.heal_items = potion_stock(character, "helsedrikk")
		c.mana_items = potion_stock(character, "manadrikk")
		c.potions = stock_total(c.heal_items)
		c.mana_potions = stock_total(c.mana_items)
	c.skills = skills.duplicate()
	if character.has_method("get_effects"):
		c.effects = character.get_effects()
		var shield := mage_mana_shield(character)
		if shield > 0.0:
			c.effects = c.effects.duplicate(true)
			c.effects["mana_shield"] = shield
		c.defense = roundi(c.defense * (1.0 + float(c.effects.get("defense_pct", 0.0))))
	# Elixirs (phase 7) last a few battles.
	if character.has_method("buff_mult"):
		c.attack = roundi(c.attack * character.buff_mult("attack"))
		c.defense = roundi(c.defense * character.buff_mult("defense"))
		c.speed = roundi(c.speed * character.buff_mult("speed"))
	return c


## The potions of one category in the bag, weakest first.
static func potion_stock(character: RefCounted, category: String) -> Array:
	var ItemRegistry: GDScript = load("res://scripts/data/item_registry.gd")
	var by_id := {}
	for e: Dictionary in character.inventory.entries:
		var item: RefCounted = ItemRegistry.find(str(e["id"]))
		if item == null or item.category != category:
			continue
		if not by_id.has(item.id):
			by_id[item.id] = {"id": item.id, "count": 0, "percent": item.use_percent, "min": item.use_min,
				"name": item.display_name}
		by_id[item.id]["count"] += int(e["count"])
	var out: Array = by_id.values()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["min"]) < int(b["min"]))
	return out


static func stock_total(stock: Array) -> int:
	var n := 0
	for s: Dictionary in stock:
		n += int(s["count"])
	return n


static func stock_amount(entry: Dictionary, max_value: int) -> int:
	return maxi(int(entry["min"]), roundi(max_value * float(entry["percent"])))


## Which potion to drink: the weakest one that fills what is missing, or the
## strongest if none does (so strong potions are kept for real danger).
## Returns the index in `stock` (-1 = none left).
static func pick_potion(stock: Array, missing: int, max_value: int) -> int:
	var best := -1
	for i in stock.size():
		if int(stock[i]["count"]) <= 0:
			continue
		if stock_amount(stock[i], max_value) >= missing:
			return i
		best = i
	return best


## Rewards for beating a monster: {"xp", "potions", "gold", "items": [[id, n]]}.
## Gold and items come from loot_tables.gd; `character` (optional) allows
## quest drops and makes gear for the hero's class more likely.
static func roll_rewards(monster: Resource, level: int, rng: RandomNumberGenerator,
		character: RefCounted = null) -> Dictionary:
	var potions := 0
	if rng.randf() < float(monster.potion_drop_chance):
		potions = int(monster.potion_drop_count)
	var loot := Loot.roll(monster, level, rng, character)
	var player_level: int = character.level if character != null else 0
	return {"xp": monster_xp_reward(monster, level, player_level), "potions": potions,
		"gold": loot["gold"], "items": loot["items"]}


static func difficulty(monster_level: int, player_level: int) -> Difficulty:
	var diff := monster_level - player_level
	if diff < 0:
		return Difficulty.EASY
	if diff <= 1:
		return Difficulty.EVEN
	if diff <= 3:
		return Difficulty.HARD
	return Difficulty.DEADLY


static func difficulty_color(monster_level: int, player_level: int) -> Color:
	return DIFFICULTY_COLORS[difficulty(monster_level, player_level)]
