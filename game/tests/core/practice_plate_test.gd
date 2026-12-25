extends RefCounted

## 请教一页 三 (owner, 2026-12-24; DECISIONS「一行一块牌」), 练习 as a plate has it: how far it goes
## and what bounds it there (PracticeOffer, PracticeLines.note()), what it comes to by oneself with
## the food and water one carries (PracticeEstimate.Rests) — practice.c and heal_up() walked step
## by step beside it —, and every reason it gives no level now, each in its own words (PracticeBar,
## PracticeLines.why()). Looking changes nothing.
## TEST-ONLY fixtures: every body here is set directly.

var _count: int = 0
var _failures: Array[String] = []
var _pacing: PacingDefinition


## A run walked by the command and the tick themselves.
class Walk:
	extends RefCounted
	var practices: int = 0
	var ticks: int = 0
	var rests: int = 0
	var level: int = 0
	var thirsty: bool = false
	var refused: StringName = &""


func run_all() -> Dictionary[String, Variant]:
	# TEST-ONLY: the suites' day stands still.
	_pacing = GameContent.catalog().pacing().copy().with_day_length(24)
	_test_told_is_done()
	_test_without_rest()
	_test_notes()
	_test_reasons()
	return {"assertions": _count, "failures": _failures}


## By oneself the level told is reached, by the command and heal_up() themselves, in the practices,
## the minutes and with the food and water left that were told; the level after it is not, for the
## reason told. Fed at the school the run goes the whole way, and one that carries enough is as good.
func _test_told_is_done() -> void:
	var wrong: Array[String] = []
	var dry: int = 0
	var differ: Array[String] = []
	# [water, food]; 0 food: 精气神 come back and 内力 does not.
	for board: Array in [[300, 300], [90, 300], [40, 40], [12, 200], [3, 3], [200, 6]]:
		for case: Array in [[&"chaos-steps", &"dodge", 6, 9], [&"liuh-ken", &"unarmed", 3, 12], [&"mysterrier", &"dodge", 4, 8]]:
			var state: CharacterState = _body(case[0], case[1], case[2], case[3])
			state.recovery.water = board[0]
			state.recovery.food = board[1]
			var before: Array = _numbers(state, case[0])
			var told: PracticeEstimate = _estimate(state, case[1], case[3], PracticeEstimate.Rests.OWN)
			var fed: PracticeEstimate = _estimate(state, case[1], case[3], PracticeEstimate.Rests.FED)
			if _numbers(state, case[0]) != before:
				wrong.append("%s %s: looking changed the player" % [case[0], board])
			var walk: Walk = _walk(state, case[1], told.level, false)
			var left: int = mini(state.recovery.water, state.recovery.food) if walk.rests > 0 else -1
			if [walk.level, walk.practices, _minutes(walk.ticks), left, walk.thirsty] != [told.level, told.count, told.minutes, told.supplies, false]:
				wrong.append("%s %s: told level %d in %d (%d min, %d left), walked %d in %d (%d min, %d left, thirsty %s, refused %s)" % [case[0], board, told.level, told.count, told.minutes, told.supplies, walk.level, walk.practices, _minutes(walk.ticks), left, walk.thirsty, walk.refused])
			if told.level < case[3]:
				# On from there: not one level more.
				walk = _walk(state, case[1], told.level + 1, false)
				dry += 1 if walk.thirsty else 0
				if walk.level != told.level or walk.thirsty != told.thirsty or walk.refused != told.short_of or told.thirsty == not told.short_of.is_empty():
					wrong.append("%s %s: past %d told thirsty %s, short of %s; walked to %d, thirsty %s, refused %s" % [case[0], board, told.level, told.thirsty, told.short_of, walk.level, walk.thirsty, walk.refused])
			if fed.level != case[3] or fed.thirsty or fed.supplies != -1:
				differ.append("%s %s: fed to %d, thirsty %s, %d left" % [case[0], board, fed.level, fed.thirsty, fed.supplies])
			elif board[0] == 300 and (told.count != fed.count or told.minutes != fed.minutes):
				differ.append("%s: plenty of both is as good as the school's table: %d in %d min, %d in %d" % [case[0], told.count, told.minutes, fed.count, fed.minutes])
	_check(wrong.is_empty() and dry > 3, "told and walked, %d of them thirsty: %s" % [dry, wrong.slice(0, 5)])
	_check(differ.is_empty(), "fed, the whole way: %s" % [differ.slice(0, 5)])
	# With the water low the level it comes to only falls.
	var levels: Array[int] = []
	for water: int in [400, 120, 60, 30, 12, 4]:
		var state: CharacterState = _body(&"liuh-ken", &"unarmed", 3, 14)
		state.recovery.water = water
		state.recovery.food = 400
		levels.append(_estimate(state, &"unarmed", 14, PracticeEstimate.Rests.OWN).level)
	var falling: Array[int] = levels.duplicate()
	falling.sort()
	falling.reverse()
	_check(levels == falling and levels[0] == 14 and levels[-1] < 14, "the less to drink the less far: %s" % [levels])


## No rest to take (a timed errand): what is at hand pays, and it says so; `long` where the level
## would ask a rest on the way of one who is whole as well.
func _test_without_rest() -> void:
	var state: CharacterState = _body(&"liuh-ken", &"unarmed", 3, 20)
	var whole: PracticeEstimate = _estimate(state, &"unarmed", 20, PracticeEstimate.Rests.NONE)
	_check(whole.tired and whole.minutes == 0 and whole.supplies == -1 and whole.count == 3 and whole.level >= 3, "气 100, 30 a time: three practices, and no time (%d, to %d)" % [whole.count, whole.level])
	state = _body(&"liuh-ken", &"unarmed", 1, 10)
	state.vitality.current = 35
	var spent: PracticeEstimate = _estimate(state, &"unarmed", 2, PracticeEstimate.Rests.NONE)
	_check(spent.tired and not spent.long and spent.level == 1 and spent.count == 1, "tired, at a level that one who is whole pays in one go")
	state = _body(&"liuh-ken", &"unarmed", 18, 20)
	spent = _estimate(state, &"unarmed", 19, PracticeEstimate.Rests.NONE)
	_check(spent.tired and spent.long and spent.level == 18, "and one that asks a rest on the way whatever")


## What bounds the level on the plate, in its own words.
func _test_notes() -> void:
	var state: CharacterState = _body(&"liuh-ken", &"unarmed", 3, 12)
	_check(_plate(state, &"liuh-ken", PracticeEstimate.Rests.FED) == ["练到 12 级", "练习可练到 12 级（基本拳脚的等级）"], "its basic skill: %s" % [_plate(state, &"liuh-ken", PracticeEstimate.Rests.FED)])
	state.recovery.water = 12
	var plate: Array = _plate(state, &"liuh-ken", PracticeEstimate.Rests.OWN)
	_check(plate.size() == 2 and plate[1] == "%s 级就口干舌燥了：喝过水再接着来" % String(plate[0]).trim_prefix("练").trim_suffix(" 级"), "the water: %s" % [plate])
	state = _body(&"liuh-ken", &"unarmed", 3, 12)
	state.vitality.maximum = 900
	state.vitality.effective = 900
	state.vitality.current = 900
	plate = _plate(state, &"liuh-ken", PracticeEstimate.Rests.NONE)
	_check(plate.size() == 2 and plate[1] == "歇不得：只够练" + String(plate[0]).trim_prefix("练"), "no rest to take: %s" % [plate])
	# Beside a teacher whose place does not feed the player the 内力 at hand is all there is.
	state = _body(&"chaos-steps", &"dodge", 6, 12)
	state.recovery.inner_force.current = 120
	plate = _plate(state, &"chaos-steps", PracticeEstimate.Rests.PLAIN)
	_check(plate.size() == 2 and plate[1] == "内力只够练" + String(plate[0]).trim_prefix("练"), "the 内力 at hand: %s" % [plate])
	state = _body(&"necromancy", &"spells", 6, 12)
	state.recovery.mana.current = 180
	plate = _plate(state, &"necromancy", PracticeEstimate.Rests.PLAIN)
	_check(plate.size() == 2 and plate[1] == "法力只够练" + String(plate[0]).trim_prefix("练"), "the 法力 at hand: %s" % [plate])


## Each thing that keeps practice from giving a level, judged and said.
func _test_reasons() -> void:
	var state: CharacterState = _body(&"liuh-ken", &"unarmed", 5, 10)
	_says(state, &"liuh-ken", PracticeEstimate.Rests.FED, PracticeBar.Why.NONE, "")
	state.skills.unmap_skill(&"unarmed")
	_says(state, &"liuh-ken", PracticeEstimate.Rests.FED, PracticeBar.Why.NOT_ENABLED, "还没激发：到武学页激发了才练得动")
	state = _body(&"liuh-ken", &"unarmed", 10, 10)
	_says(state, &"liuh-ken", PracticeEstimate.Rests.FED, PracticeBar.Why.BASIC, "和基本拳脚一样高了：基本拳脚先往上，它才练得动")
	state = _body(&"fonxanforce", &"force", 5, 10)
	_says(state, &"fonxanforce", PracticeEstimate.Rests.FED, PracticeBar.Why.NEVER, "封山派内功只能用学的，或是从运用中增加熟练度。")
	# valid_learn() is asked of a practice too: 倒乱七星步法 wants a maximum 内力 of 50.
	state = _body(&"chaos-steps", &"dodge", 5, 10)
	state.recovery.inner_force.maximum = 20
	state.recovery.inner_force.current = 20
	_says(state, &"chaos-steps", PracticeEstimate.Rests.FED, PracticeBar.Why.POLICY, "")
	# No weapon in the hand: the art's own word.
	state = _body(&"spring-blade", &"blade", 5, 10)
	_says(state, &"spring-blade", PracticeEstimate.Rests.FED, PracticeBar.Why.REFUSED, "你必须先找一把刀，才能练刀法。")
	# 气 gone and no rest to take: worn; a level no 气 there is would pay in one go: long.
	state = _body(&"liuh-ken", &"unarmed", 1, 10)
	state.vitality.current = 10
	_says(state, &"liuh-ken", PracticeEstimate.Rests.NONE, PracticeBar.Why.TIRED, "累了：歇过才往上得去")
	state = _body(&"liuh-ken", &"unarmed", 18, 20)
	_says(state, &"liuh-ken", PracticeEstimate.Rests.NONE, PracticeBar.Why.TIRED, "这一级一口气上不去：中途得歇")
	state.vitality.current = 10
	state.recovery.water = 2
	_says(state, &"liuh-ken", PracticeEstimate.Rests.OWN, PracticeBar.Why.THIRSTY, "口干舌燥，歇不回来：喝过水再来")
	# 内力 and 法力 at hand, where nothing brings them back; what one practice asks where they would.
	state = _body(&"chaos-steps", &"dodge", 5, 10)
	state.recovery.inner_force.current = 1
	var bar: PracticeBar = _says(state, &"chaos-steps", PracticeEstimate.Rests.PLAIN, PracticeBar.Why.FORCE_SPENT, "内力不够往上练：要 %d（现在 1）")
	_check(bar.need > 3 and bar.need % 3 == 0 and bar.have == 1, "the 内力 of the whole level: %d" % bar.need)
	state = _body(&"necromancy", &"spells", 5, 10)
	state.recovery.mana.current = 4
	bar = _says(state, &"necromancy", PracticeEstimate.Rests.PLAIN, PracticeBar.Why.MANA_SPENT, "法力不够往上练：要 %d（现在 4）")
	_check(bar.need > 10 and bar.need % 10 == 0, "the 法力 of the whole level: %d" % bar.need)
	# The maximum itself under what one practice asks (nothing refused before that is looked at).
	state = _body(&"chaos-steps", &"dodge", 5, 10)
	state.recovery.inner_force.maximum = 2
	bar = PracticeBar.of(state, GameContent.catalog(), &"chaos-steps", null, null)
	_check(bar.why == PracticeBar.Why.FORCE_MOST and PracticeLines.why(bar, GameContent.catalog()) == "练它要内力上限 3（现在 2）", "the most of 内力: %s" % PracticeLines.why(bar, GameContent.catalog()))
	state = _body(&"necromancy", &"spells", 5, 10)
	state.recovery.mana.maximum = 9
	bar = PracticeBar.of(state, GameContent.catalog(), &"necromancy", null, null)
	_check(bar.why == PracticeBar.Why.MANA_MOST and PracticeLines.why(bar, GameContent.catalog()) == "练它要法力上限 10（现在 9）", "and of 法力: %s" % PracticeLines.why(bar, GameContent.catalog()))


## TEST-ONLY: one who knows `art` to `level` and what it goes by (`use`) to `basic`, the one enabled
## on the other, whole and fed, 内力 and 法力 60 of 60 with 基本内功 and 咒术 12 behind them.
func _body(art: StringName, use: StringName, level: int, basic: int) -> CharacterState:
	var state := CharacterState.new()
	for resource: CharacterResourceState in [state.essence, state.vitality, state.spirit]:
		resource.maximum = 100
		resource.effective = 100
		resource.current = 100
	state.attributes.intelligence = 24
	state.attributes.spirituality = 24
	state.attributes.constitution = 24
	state.recovery.inner_force.maximum = 200
	state.recovery.inner_force.current = 200
	state.recovery.mana.maximum = 200
	state.recovery.mana.current = 200
	state.recovery.water = 300
	state.recovery.food = 300
	state.progression.combat_experience = 100000
	for skill_id: StringName in [&"force", &"spells"]:
		state.skills.set_raw_level(skill_id, 12)
	# What 步玄七诀 and 茅山道术 ask of one who practises them.
	for skill_id: StringName in [&"mystforce", &"music", &"taoism"]:
		state.skills.set_raw_level(skill_id, 60)
	state.skills.map_skill(&"force", &"mystforce")
	state.skills.set_raw_level(use, basic)
	state.skills.set_raw_level(art, level)
	state.skills.map_skill(use, art)
	return state


func _policy(state: CharacterState, use_id: StringName) -> PracticePolicy:
	return GameContent.catalog().skill(state.skills.mapped_skill(use_id)).practice_policy()


func _estimate(state: CharacterState, use_id: StringName, target: int, rests: PracticeEstimate.Rests) -> PracticeEstimate:
	return PracticeEstimate.of(state, use_id, target, _policy(state, use_id), 100, _pacing, -1, false, Vector2i(-1, -1), rests)


## What practice <use> would do now, nothing changed.
func _look(state: CharacterState, use_id: StringName) -> PracticeResult:
	return _practise(state, use_id, true)


func _practise(state: CharacterState, use_id: StringName, preview: bool = false) -> PracticeResult:
	return PracticeService.practice(
		state, use_id, _policy(state, use_id), MartialSteps.rules().policy_for(state.skills.mapped_skill(use_id)),
		false, true, null, func(most: int) -> int: return most - 1, "", true, preview,
	)


## [the plate's word, the line under it], or [] where there is none.
func _plate(state: CharacterState, art: StringName, rests: PracticeEstimate.Rests) -> Array:
	var look := func(use_id: StringName) -> PracticeResult: return _look(state, use_id)
	var offer: PracticeOffer = PracticeOffer.of_skill(state, GameContent.catalog(), art, look, func(_use_id: StringName) -> int: return 100, rests)
	return [] if offer == null else [PracticeLines.plate(offer.ceiling), PracticeLines.note(offer, GameContent.catalog())]


## `art` gives no level for `why`, in the words `told` ("": any words, but for NONE; a %d in it: what
## the bar asks); no plate stands then.
func _says(state: CharacterState, art: StringName, rests: PracticeEstimate.Rests, why: PracticeBar.Why, told: String) -> PracticeBar:
	var catalog: ContentCatalog = GameContent.catalog()
	var look := func(use_id: StringName) -> PracticeResult: return _look(state, use_id)
	var here := func(_use_id: StringName) -> int: return 100
	var bar: PracticeBar = PracticeBar.of(state, catalog, art, PracticeOffer.refused(state, catalog, art, look, rests), PracticeOffer.next_level(state, catalog, art, look, here, rests))
	var words: String = PracticeLines.why(bar, catalog)
	var wanted: String = told % bar.need if told.contains("%d") else told
	_check(bar.why == why and (words == wanted if not wanted.is_empty() or why == PracticeBar.Why.NONE else not words.is_empty()), "%s: %s, 「%s」 (wanted %s, 「%s」)" % [art, PracticeBar.Why.find_key(bar.why), words, PracticeBar.Why.find_key(why), wanted])
	_check((_plate(state, art, rests).is_empty()) == (why != PracticeBar.Why.NONE), "%s: a plate only where there is a level to be had: %s" % [art, _plate(state, art, rests)])
	return bar


## The same run by the command itself, a rest (heal_up() till whole) wherever one mends the refusal.
func _walk(state: CharacterState, use_id: StringName, target: int, fed: bool) -> Walk:
	var walk := Walk.new()
	var art: StringName = state.skills.mapped_skill(use_id)
	var levels: RecoverySkillLevels = RecoverySkillLevelsAdapter.create_snapshot(state.skills)
	while state.skills.raw_level(art) < target and walk.practices < 5000:
		var next: PracticeResult = _look(state, use_id)
		if next.success or next.failure_reason == PracticeResult.FailureReason.NONE:
			_practise(state, use_id)
			walk.practices += 1
			continue
		if not TrainingRun.rest_mends_practice(next, true):
			walk.refused = next.refusal
			break
		walk.rests += 1
		while not RestRules.rested(state):
			if state.recovery.water <= 0 and not fed:
				walk.thirsty = true
				break
			CharacterRecovery.apply_tick(state, levels, true, false, _pacing.player_recovery_gain, 1, fed)
			walk.ticks += 1
		if walk.thirsty:
			break
		if not _look(state, use_id).success and _look(state, use_id).failure_reason != PracticeResult.FailureReason.NONE:
			walk.refused = _look(state, use_id).refusal
			break
	walk.level = state.skills.raw_level(art)
	return walk


func _minutes(ticks: int) -> int:
	return floori(ticks * LearnEstimate.MEAN_TICK_BEATS * _pacing.heart_beat_seconds * DayClock.DAY_MINUTES / (24.0 * 60.0))


func _numbers(state: CharacterState, art: StringName) -> Array:
	return [
		state.skills.raw_level(art), state.skills.learned_progress(art), state.vitality.current, state.spirit.current,
		state.recovery.inner_force.current, state.recovery.water, state.recovery.food,
	]


func _check(ok: bool, label: String) -> bool:
	_count += 1
	if not ok:
		_failures.append("practice plate: " + label)
	return ok
