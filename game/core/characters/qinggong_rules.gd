class_name QinggongRules
extends RefCounted

## One full bar, stored as the fraction spent in millionths. Changing one's
## 基本轻功 changes the length of a stride series, never refills the bar.
const SPENT: String = "qinggong_spent"
const FULL: int = 1000000
var speed_percent: int = 100
var base_ms: int = 0
var per_level_ms: int = 0
var rest_ms: int = 0
var walk_ms: int = 0


static func from_record(reader: ContentRecordReader) -> QinggongRules:
	var rules := QinggongRules.new()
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
	return not counters.has(SPENT) or (counters[SPENT] > 0 and counters[SPENT] <= FULL)


static func fraction(state: CharacterState) -> float:
	return 1.0 - float(state.counters.get(SPENT, 0)) / FULL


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
	spent += change if gliding else -change
	if spent <= 0:
		state.counters.erase(SPENT)
	else:
		state.counters[SPENT] = mini(spent, FULL)
