extends RefCounted
## Chooses what a monster does on its turn: a weighted random pick among the
## monster's actions, respecting cooldowns and earliest rounds. Below 40 %
## health actions use their enrage weight (bosses get more aggressive).

const ENRAGE_THRESHOLD := 0.4


## `cooldowns`: action id -> turns left. Returns a monster_action.gd resource.
## `overrides`: action id -> weight (boss phases change the pattern).
static func choose_action(enemy: RefCounted, monster: Resource, round_number: int,
		cooldowns: Dictionary, rng: RandomNumberGenerator, overrides: Dictionary = {}) -> Resource:
	var enraged: bool = enemy.health_ratio() < ENRAGE_THRESHOLD
	var options: Array[Resource] = []
	var weights: Array[float] = []
	for action: Resource in monster.actions:
		if int(cooldowns.get(action.id, 0)) > 0 or round_number < int(action.min_round):
			continue
		var w: float = action.weight
		if enraged and action.enrage_weight > 0.0:
			w = action.enrage_weight
		if overrides.has(action.id):
			w = float(overrides[action.id])
		if w <= 0.0:
			continue
		options.append(action)
		weights.append(w)
	if options.is_empty():
		return monster.actions[0]
	var total := 0.0
	for w in weights:
		total += w
	var roll := rng.randf() * total
	for i in options.size():
		roll -= weights[i]
		if roll <= 0.0:
			return options[i]
	return options[options.size() - 1]
