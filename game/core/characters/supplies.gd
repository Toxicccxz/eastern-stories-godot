class_name Supplies
extends RefCounted

## Whether the player's water or food runs low or is gone, and what they are told of it (DECISIONS
## 「口渴和饿」). damage.c heal_up(): with no water nothing comes back, neither 精, 气, 神 nor the
## inner powers; with no food none of the inner powers does. ES2 says neither to them.

enum Level { ENOUGH, LOW, OUT }

const WATER: StringName = &"water"
const FOOD: StringName = &"food"
const BOTH: Array[StringName] = [WATER, FOOD]
## At or under this share of what the body holds one is thirsty, or hungry.
const LOW_SHARE: float = 0.1
## The inner powers food keeps coming back, by their stat (data/common/stats_display.json).
const FED_BY_FOOD: Array[StringName] = [&"force", &"mana", &"atman"]

# TRANSLATORS: a short word on the status card: the player's water runs low.
const THIRSTY: String = "口渴"
# TRANSLATORS: as 口渴, in red, on the status card and at the foot of 精气神 on the character page: no water left, nothing recovers any more.
const PARCHED: String = "口渴难耐"
# TRANSLATORS: a short word on the status card: the player's food runs low.
const HUNGRY: String = "饿了"
# TRANSLATORS: as 饿了, in red, on the status card and at the foot of 精气神 on the character page: no food left.
const STARVING: String = "饿得发慌"
# TRANSLATORS: told once as the player's water runs out: from now on nothing recovers.
const WATER_GONE: String = "你口干舌燥，精、气、神都不再恢复：先找水喝。"
# TRANSLATORS: told once as the player's food runs out: {what} the inner powers the character page shows them (内力, or 内力、法力), which no longer recover.
const FOOD_GONE: String = "你饿得发慌，{what}不再恢复：先找点吃的。"


## A ghost neither eats nor drinks.
static func level(state: CharacterState, supply: StringName, body_weight: int) -> Level:
	if state == null or state.ghost:
		return Level.ENOUGH
	var left: int = state.recovery.water if supply == WATER else state.recovery.food
	if left < 1:
		return Level.OUT
	var most: int = CharacterRecovery.maximum_water_capacity(body_weight) if supply == WATER else CharacterRecovery.maximum_food_capacity(body_weight)
	return Level.LOW if float(left) <= float(most) * LOW_SHARE else Level.ENOUGH


## The word for it in the shown language, "" while there is enough.
static func word(supply: StringName, how: Level) -> String:
	match how:
		Level.LOW:
			return TranslationServer.translate(THIRSTY if supply == WATER else HUNGRY)
		Level.OUT:
			return TranslationServer.translate(PARCHED if supply == WATER else STARVING)
	return ""


## What is told as the last of `supply` goes, in the shown language.
static func gone_line(state: CharacterState, supply: StringName, catalog: ContentCatalog) -> String:
	if supply == WATER:
		return TranslationServer.translate(WATER_GONE)
	var powers := PackedStringArray()
	for stat_id: StringName in FED_BY_FOOD:
		if catalog.stat_shown(stat_id, state):
			powers.append(TranslationServer.translate(catalog.stats_display().stat(stat_id).display_name))
	return TranslationServer.translate(FOOD_GONE).format({"what": TranslationServer.translate("、").join(powers)})
