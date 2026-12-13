extends RefCounted
## The two currencies of the game.
##   Sølvmynter ("silver", saved as `gold` in character_data.gd for old saves):
##     the everyday money: loot, quests, shops, inns, crafting, upgrades.
##   Gullmynter ("gold coins", `gold_coins`): extremely rare. Only a few big
##     bosses drop one (tiny chance) and the story's finale pays one. They buy
##     the exclusive wares (`gold_price` in item_catalog.gd).
##   (Buying gold coins for real money is a later feature: not built yet.)

const SILVER := "sølv"
const GOLD := "gull"

## Bosses from this level can drop a gold coin.
const BOSS_FROM_LEVEL := 30
## Chance per boss kill: 1 % at level 30, plus 0.2 % per level (9 % at 70).
const BOSS_BASE_CHANCE := 0.01
const BOSS_CHANCE_PER_LEVEL := 0.002


static func boss_coin_chance(level: int) -> float:
	if level < BOSS_FROM_LEVEL:
		return 0.0
	return BOSS_BASE_CHANCE + BOSS_CHANCE_PER_LEVEL * float(level - BOSS_FROM_LEVEL)


## "12 sølv" / "1 gullmynt" / "3 gullmynter".
static func silver_text(amount: int) -> String:
	return "%d sølv" % amount


## The purse: "120 sølv  ·  2 gullmynter" (gold coins only when you have any).
static func purse_text(character: RefCounted) -> String:
	var text := silver_text(int(character.gold))
	if int(character.gold_coins) > 0:
		text += "  ·  " + gold_text(int(character.gold_coins))
	return text


static func gold_text(amount: int) -> String:
	return "%d gullmynt" % amount if amount == 1 else "%d gullmynter" % amount
