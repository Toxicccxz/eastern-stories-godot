class_name QinggongRules
extends RefCounted

## One full bar, stored as the fraction spent in millionths. Changing one's
## 基本轻功 changes the length of a stride series, never refills the bar.
const SPENT: String = "qinggong_spent"
const RESERVE: String = "qinggong_reserve"
const FULL: int = 1000000
const EXTRA: int = 200000
var sit_ms: int = 0
var spirit_gain: int = 0
var speed_percent: int = 100
var base_ms: int = 0
var per_level_ms: int = 0
var rest_ms: int = 0
var walk_ms: int = 0


static func from_record(reader: ContentRecordReader) -> QinggongRules:
	var rules := QinggongRules.new()
	rules.sit_ms = reader.required_integer("sit_ms")
	rules.spirit_gain = reader.required_integer("spirit_gain")
	if rules.sit_ms <= 0 or rules.spirit_gain < 0:
		reader.fail("sit_ms", "invalid scenic rest duration or recovery")
	rules.speed_percent = reader.required_integer("speed_percent")
	rules.base_ms = reader.required_integer("base_ms")
	rules.per_level_ms = reader.required_integer("per_level_ms")
	rules.rest_ms = reader.required_integer("rest_ms")
	rules.walk_ms = reader.required_integer("walk_ms")
	reader.finish()
	if rules.base_ms <= 0 or rules.per_level_ms <= 0:
		reader.fail("base_ms", "a glide and the gain per level must have positive durations")
	if rules.rest_ms <= 0 or rules.walk_ms <= rules.rest_ms:
		reader.fail("walk_ms", "walking should recover more slowly than resting")
	return rules


static func valid(counters: Dictionary[String, int]) -> bool:
	if counters.has(RESERVE):
		return not counters.has(SPENT) and counters[RESERVE] > 0 and counters[RESERVE] <= EXTRA
	return not counters.has(SPENT) or (counters[SPENT] > 0 and counters[SPENT] <= FULL)


static func fraction(state: CharacterState) -> float:
	return 1.0 - float(state.counters.get(SPENT, 0)) / FULL


static func reserve(state: CharacterState) -> float:
	return float(state.counters.get(RESERVE, 0)) / FULL


## Once per uninterrupted sit. Never raise the injury ceiling or stack a bonus.
func settle(state: CharacterState) -> void:
	state.counters.erase(SPENT)
	state.counters[RESERVE] = EXTRA
	state.spirit.heal(spirit_gain)


func duration_ms(state: CharacterState) -> int:
	return base_ms + per_level_ms * state.skills.raw_level(SkillIds.DODGE)


func can_glide(state: CharacterState) -> bool:
	return base_ms > 0 and not state.ghost and state.counters.get(SPENT, 0) < FULL


## Only time spent actually travelling under one's own power counts. Idle
## recovery is separate from ES2's food, water, injury and force economy.
func advance(state: CharacterState, delta: float, gliding: bool, running: bool, walking: bool) -> void:
	if running or delta <= 0.0 or base_ms == 0:
		return
	var spent: int = state.counters.get(SPENT, 0)
	if not gliding and spent == 0:
		return
	var ms: int = duration_ms(state) if gliding else (walk_ms if walking else rest_ms)
	var change: int = maxi(1, roundi(delta * 1000.0 * FULL / ms))
	if gliding and state.counters.has(RESERVE):
		var extra: int = state.counters[RESERVE]
		if extra > change:
			state.counters[RESERVE] = extra - change
			return
		state.counters.erase(RESERVE)
		change -= extra
	spent += change if gliding else -change
	if spent <= 0:
		state.counters.erase(SPENT)
	else:
		state.counters[SPENT] = mini(spent, FULL)
