extends RefCounted
## ALL combat numbers live here: damage, hit and crit chances, defense,
## potions, monster scaling by level, rewards and difficulty colours.
## Tune the constants below to balance the game.

const Combatant := preload("res://scripts/battle/combatant.gd")
const Loot := preload("res://scripts/core/loot.gd")

## Higher = defense matters less. Damage is multiplied by K / (K + defense).
const DEFENSE_CONSTANT := 30.0
## Magic attacks only face this fraction of the target's defense.
const MAGIC_DEFENSE_FACTOR := 0.5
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
const MAX_POTIONS := 10
const START_POTIONS := 3

## Monster XP grows by this fraction per level above the monster's base level.
const XP_GROWTH_PER_LEVEL := 0.15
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
	return clampf(BASE_CRIT_CHANCE + c.speed * CRIT_PER_SPEED + bonus, 0.0, 0.75)


static func hit_chance(attacker: Combatant, defender: Combatant, accuracy: float) -> float:
	var evade := clampf((defender.speed - attacker.speed) * EVADE_PER_SPEED, 0.0, MAX_EVADE)
	return accuracy - evade


## Resolves one hit. Returns {"hit": bool, "damage": int, "crit": bool}.
## `magic` uses spell power and halves the defense; `defense_ignore` removes
## a share of the defense; a defending target takes reduced damage.
static func roll_damage(attacker: Combatant, defender: Combatant, power: float, rng: RandomNumberGenerator,
		magic: bool = false, accuracy: float = BASIC_ATTACK_ACCURACY, crit_bonus: float = 0.0,
		defense_ignore: float = 0.0) -> Dictionary:
	if rng.randf() > hit_chance(attacker, defender, accuracy):
		return {"hit": false, "damage": 0, "crit": false}
	var crit := rng.randf() < crit_chance(attacker, crit_bonus)
	var amount := expected_damage(attacker, defender, power, magic, defense_ignore)
	amount *= rng.randf_range(1.0 - DAMAGE_VARIANCE, 1.0 + DAMAGE_VARIANCE)
	if crit:
		amount *= CRIT_MULTIPLIER
	if defender.defending:
		amount *= DEFEND_FACTOR
	return {"hit": true, "damage": maxi(1, roundi(amount)), "crit": crit}


## Average damage before variance, crits and defending (also used by tests).
static func expected_damage(attacker: Combatant, defender: Combatant, power: float,
		magic: bool = false, defense_ignore: float = 0.0) -> float:
	var atk := spell_power(attacker) if magic else float(attacker.attack)
	var def := defender.defense * (1.0 - defense_ignore)
	if magic:
		def *= MAGIC_DEFENSE_FACTOR
	return maxf(1.0, atk * power * DEFENSE_CONSTANT / (DEFENSE_CONSTANT + maxf(0.0, def)))


## Who acts first: the faster fighter; ties go to the player.
static func player_goes_first(player: Combatant, enemy: Combatant) -> bool:
	return player.speed >= enemy.speed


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
	return damage + extras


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
	var d := float(level - int(monster.base_level))
	return {
		"level": level,
		"max_health": maxi(1, roundi(monster.max_health + monster.health_per_level * d)),
		"attack": maxi(1, roundi(monster.attack + monster.attack_per_level * d)),
		"defense": maxi(0, roundi(monster.defense + monster.defense_per_level * d)),
		"speed": maxi(1, roundi(monster.speed + monster.speed_per_level * d)),
		"xp_reward": monster_xp_reward(monster, level),
	}


static func monster_xp_reward(monster: Resource, level: int) -> int:
	var d := float(level - int(monster.base_level))
	return maxi(1, roundi(monster.xp_reward * (1.0 + XP_GROWTH_PER_LEVEL * d)))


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
	c.skills = skills.duplicate()
	return c


## Rewards for beating a monster: {"xp", "potions", "gold", "items": [[id, n]]}.
## Gold and items come from loot_tables.gd; `character` (optional) allows
## quest drops and makes gear for the hero's class more likely.
static func roll_rewards(monster: Resource, level: int, rng: RandomNumberGenerator,
		character: RefCounted = null) -> Dictionary:
	var potions := 0
	if rng.randf() < float(monster.potion_drop_chance):
		potions = int(monster.potion_drop_count)
	var loot := Loot.roll(monster, level, rng, character)
	return {"xp": monster_xp_reward(monster, level), "potions": potions,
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
