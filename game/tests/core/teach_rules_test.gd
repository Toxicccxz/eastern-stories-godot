extends RefCounted

## 请教一页 一 (owner, 2026-12-24; DECISIONS「请教的价钱是准的」「学会就用上」「跟师父学不看手里拿什么」
## 「练完是歇好的」), the rules by themselves: a lesson that adds learn.c's average (SteadyLesson) gives
## over any stretch what ES2's draw gives on average, and nothing is drawn; a stand-in of a
## character takes the same lessons and leaves the character alone (LessonTrial), so the price it
## counts is the price paid; a first level puts the art to use where a use stands empty and it
## costs nothing (LearnedArt); a lent hand asks no weapon and keeps every other rule; the rests of
## a run are reckoned to its end (RestLedger), tick for tick as heal_up() gives them; a run with
## no rest to take is told as far as what is at hand pays. The four knobs are on in pacing.json
## and ES2's when left out.
## TEST-ONLY fixtures, marked where used: attributes, levels, potential and 内力 set directly.

const TEACHER: StringName = &"teacher.test"
const FAMILY: StringName = &"family.fonxan"


## TEST-ONLY: learn.c's draw from a seed.
class Seeded extends WorldInteractionRandomSource:
	var _random := RandomNumberGenerator.new()

	func _init(seed_value: int) -> void:
		_random.seed = seed_value

	func next_below(exclusive_upper_bound: int) -> int:
		return _random.randi_range(0, exclusive_upper_bound - 1)

var _count: int = 0
var _failures: Array[String] = []


func run_all() -> Dictionary[String, Variant]:
	_test_knobs()
	_test_total()
	_test_amounts()
	_test_steady_lessons()
	_test_stand_in()
	_test_trial_is_the_price()
	_test_trial_across_an_attribute()
	_test_trial_takes_up()
	_test_trial_without_rest()
	_test_price_grid()
	_test_learned_art()
	_test_lent_hand()
	_test_rest_ledger()
	_test_rest_ticks()
	_test_rest_brings_stores()
	_test_pay_at_once()
	_test_practice_without_rest()
	return {"assertions": _count, "failures": _failures}


func _test_knobs() -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	_check(pacing.learn_steady_gain and pacing.learned_art_enables and pacing.teacher_lends_hand and pacing.training_ends_rested, "pacing.json: all four on")
	var errors: Array[String] = []
	var left_out: PacingDefinition = PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000}, "pacing", errors))
	_check(errors.is_empty() and not (left_out.learn_steady_gain or left_out.learned_art_enables or left_out.teacher_lends_hand or left_out.training_ends_rested), "left out: ES2's")
	var bare := PacingDefinition.new(1000)
	_check(not (bare.learn_steady_gain or bare.learned_art_enables or bare.teacher_lends_hand or bare.training_ends_rested), "constructed without them: ES2's")
	var broken: Array[String] = []
	PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000, "training_ends_rested": true}, "p", broken))
	_check(broken.size() == 1 and broken[0].contains("training_ends_rested"), "ending rested needs 自动歇: %s" % [broken])
	var copy: PacingDefinition = left_out.copy().with_teaching(true, false, true, false).copy()
	_check(copy.learn_steady_gain and not copy.learned_art_enables and copy.teacher_lends_hand and not copy.training_ends_rested, "a copy keeps each")
	var kept: Array[bool] = TestTeaching.es2()
	_check(not (pacing.learn_steady_gain or pacing.learned_art_enables or pacing.teacher_lends_hand or pacing.training_ends_rested), "the suites' fixture: ES2's")
	TestTeaching.restore(kept)
	_check(pacing.learn_steady_gain and pacing.training_ends_rested, "and back")


## The closed form is improve_skill()'s share of every draw, summed.
func _test_total() -> void:
	var wrong: Array[String] = []
	for bound: int in [-3, 0, 1, 2, 3, 7, 29, 30, 31, 45, 60, 100, 137, 1030]:
		for spirituality: int in [0, 1, 5, 15, 30, 45]:
			for learning: int in [0, 1, 5, 14, 15, 16, 17, 30, 31, 33, 40, 60, 75]:
				var sum: int = 0
				for draw: int in maxi(1, bound):
					sum += CharacterSkillState.shared_improvement(draw, spirituality, learning)
				if SteadyLesson.total(bound, spirituality, learning) != sum:
					wrong.append("%d/%d/%d: %d, summed %d" % [bound, spirituality, learning, SteadyLesson.total(bound, spirituality, learning), sum])
	_check(wrong.is_empty(), "total() is the sum of the shares: %s" % [wrong.slice(0, 5)])


## One lesson after another: the whole parts of the average's running sum.
func _test_amounts() -> void:
	var wrong: Array[String] = []
	for bound: int in [1, 7, 30, 34, 61, 137]:
		for spirituality: int in [5, 30]:
			for learning: int in [0, 7, 31, 36, 52]:
				var sum: int = SteadyLesson.total(bound, spirituality, learning)
				var given: int = 0
				var least: int = 1 << 30
				var most: int = 0
				for taken: int in 300:
					var amount: int = SteadyLesson.amount(bound, spirituality, learning, taken)
					given += amount
					least = mini(least, amount)
					most = maxi(most, amount)
					# improve_skill() makes of the roll what the lesson is to add.
					if CharacterSkillState.shared_improvement(SteadyLesson.roll(bound, spirituality, learning, taken), spirituality, learning) != amount:
						wrong.append("%d/%d/%d lesson %d: the roll does not come back to %d" % [bound, spirituality, learning, taken, amount])
				@warning_ignore("integer_division")
				var whole: int = 300 * sum / bound
				@warning_ignore("integer_division")
				if given != whole or least < maxi(1, sum / bound) or most > sum / bound + 1:
					wrong.append("%d/%d/%d: %d given for %d, each %d to %d" % [bound, spirituality, learning, given, whole, least, most])
	_check(wrong.is_empty(), "300 lessons give 300 times the average, each its floor or one more: %s" % [wrong.slice(0, 5)])
	# A stretch begun anywhere in a life is within a point of the average.
	var sum: int = SteadyLesson.total(34, 30, 0)
	var stretch: int = 0
	for taken: int in range(1234, 1234 + 40):
		stretch += SteadyLesson.amount(34, 30, 0, taken)
	_check(absf(stretch - 40.0 * sum / 34.0) < 1.0, "forty lessons from the 1234th: %d for %.2f" % [stretch, 40.0 * sum / 34.0])
	# The mean LearnEstimate reckons with is the same average (learn.c's bound: int + exp / (1000 + exp / 1000)).
	var student: CharacterState = _student(4, 30, 30)
	@warning_ignore("integer_division")
	var bound: int = 30 + 4000 / (1000 + 4000 / 1000)
	_check(is_equal_approx(LearnEstimate.mean_gain(student, &"sword"), float(SteadyLesson.total(bound, 30, 0)) / bound), "LearnEstimate's mean is this average: %.3f" % LearnEstimate.mean_gain(student, &"sword"))


## learn.c with the knob: no source to draw from, the same lessons every time, ES2's gates kept.
func _test_steady_lessons() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var sword: SkillDefinition = catalog.skill(&"sword")
	var first: CharacterState = _student(4, 30, 30)
	var again: CharacterState = _student(4, 30, 30)
	var expected: int = 0
	var level: int = 4
	for lesson: int in 60:
		var before: int = first.progression.potential_spent
		var result: LearnResult = LearnService.learn(first, _context(&"sword"), sword, DefaultSkillLearnPolicy.new(&"sword"), null, null, true)
		LearnService.learn(again, _context(&"sword"), sword, DefaultSkillLearnPolicy.new(&"sword"), null, null, true)
		_refill(first)
		_refill(again)
		if not _check_quiet(result.success and result.failure_reason == LearnResult.FailureReason.NONE and first.progression.potential_spent == before + 1, "lesson %d taken: %d" % [lesson, result.failure_reason]):
			break
		# improve_skill() counts the skills being learned before this one's own entry.
		expected += SteadyLesson.amount(result.random_upper_bound, 30, 1, before)
		if expected > (level + 1) * (level + 1):
			level += 1
			expected = 0
	_check(first.skills.raw_level(&"sword") == level and first.skills.learned_progress(&"sword") == expected and level > 6, "sixty lessons add what SteadyLesson says, levels by improve_skill()'s own rule: %d + %d" % [first.skills.raw_level(&"sword"), first.skills.learned_progress(&"sword")])
	_check(again.skills.raw_level(&"sword") == first.skills.raw_level(&"sword") and again.skills.learned_progress(&"sword") == first.skills.learned_progress(&"sword"), "and the same for the same student")
	# Against ES2's draw over many lives: the same on average.
	var drawn: int = 0
	var lives: int = 40
	for life: int in lives:
		var other: CharacterState = _student(4, 30, 30)
		var source := Seeded.new(900 + life)
		for lesson: int in 60:
			LearnService.learn(other, _context(&"sword"), sword, DefaultSkillLearnPolicy.new(&"sword"), null, source)
			_refill(other)
		drawn += _progress_in_all(other, &"sword", 4)
	var steady: int = _progress_in_all(first, &"sword", 4)
	_check(absf(float(drawn) / lives - steady) < steady * 0.05, "ES2's draw over %d lives comes to the same: %.1f drawn, %d steady" % [lives, float(drawn) / lives, steady])
	# The gates stand: no potential, no lesson; 实战经验 short, no progress and nothing spent of it.
	var spent_up: CharacterState = _student(4, 30, 30)
	spent_up.progression.potential_spent = spent_up.progression.potential # TEST-ONLY
	var refused: LearnResult = LearnService.learn(spent_up, _context(&"sword"), sword, DefaultSkillLearnPolicy.new(&"sword"), null, null, true)
	_check(not refused.success and refused.failure_reason == LearnResult.FailureReason.POTENTIAL_EXHAUSTED, "no potential: refused as ever")
	var green: CharacterState = _student(40, 30, 30)
	green.progression.combat_experience = 100 # TEST-ONLY: 40³ / 10 asks 6400
	var gated: LearnResult = LearnService.learn(green, _context(&"sword"), sword, DefaultSkillLearnPolicy.new(&"sword"), null, null, true)
	_check(gated.completion == LearnResult.Completion.NO_PROGRESS_COMBAT_EXPERIENCE and green.progression.potential_spent == 0 and green.skills.learned_progress(&"sword") == 0, "实战经验 short: learn.c's gate as ever")


## Everything a character has is the stand-in's too; what a lesson writes is its own.
func _test_stand_in() -> void:
	var state: CharacterState = _student(12, 30, 30)
	state.marks["一件事"] = 3
	state.journal["snow.newcomer/woke"] = 1
	state.skills.set_raw_level(&"fonxansword", 3)
	state.skills.map_skill(&"sword", &"fonxansword")
	state.recovery.inner_force.maximum = 80
	state.recovery.inner_force.current = 55
	var other: CharacterState = state.stand_in()
	var missing: Array[String] = []
	for property: Dictionary in state.get_property_list():
		if not int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var name: StringName = property["name"]
		var own: bool = CharacterState.STAND_IN_OWN.has(name)
		var mine: Variant = state.get(name)
		var theirs: Variant = other.get(name)
		if typeof(mine) == TYPE_OBJECT:
			if (mine == theirs) == own:
				missing.append("%s %s" % [name, "shared" if own else "not carried"])
		elif mine != theirs:
			missing.append("%s differs" % name)
	_check(missing.is_empty(), "every member is carried, seven are its own: %s" % [missing])
	_check(other.skills.raw_level(&"sword") == 12 and other.skills.mapped_skill(&"sword") == &"fonxansword" and other.recovery.inner_force.current == 55 and other.progression.potential == state.progression.potential and other.attributes.spirituality == 30 and other.essence.current == state.essence.current, "and they hold the same")
	other.skills.set_raw_level(&"sword", 40)
	other.skills.unmap_skill(&"sword")
	other.attributes.intelligence += 2
	other.essence.current = 1
	other.vitality.current = 2
	other.spirit.current = 3
	other.progression.potential_spent += 9
	other.recovery.inner_force.current = 0
	_check(state.skills.raw_level(&"sword") == 12 and state.skills.mapped_skill(&"sword") == &"fonxansword" and state.attributes.intelligence == 30 and state.essence.current == 100 and state.progression.potential_spent == 0 and state.recovery.inner_force.current == 55, "what is done to it is not done to the character")
	_check(state.vitality.current == state.vitality.maximum and state.spirit.current == state.spirit.maximum and state.vitality.current > 2 and state.spirit.current > 3, "its 气 and 神 are its own too (a run reckoned on it leaves the character's alone)")


## The lessons counted on a stand-in are the lessons the character then takes.
func _test_trial_is_the_price() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var wrong: Array[String] = []
	for case: Array in [[&"sword", 0, 6, 200], [&"sword", 12, 15, 300], [&"unarmed", 7, 11, 300], [&"force", 3, 9, 25], [&"literate", 0, 12, 500], [&"sword", 20, 21, 3]]:
		var skill_id: StringName = case[0]
		var state: CharacterState = _student(0, 24, 31)
		if int(case[1]) > 0:
			state.skills.set_raw_level(skill_id, case[1]) # TEST-ONLY
			state.skills.set_learned_progress(skill_id, 5)
		# TEST-ONLY: other skills being learned share the gain (spirituality 31, 34 of them).
		for other: int in 34:
			state.skills.set_learned_progress(StringName("other.%d" % other), 1)
		state.progression.potential = case[3]
		state.progression.potential_spent = 17
		state.progression.potential += 17
		var before: Array = _numbers(state, skill_id)
		var trial := LessonTrial.new(state, catalog, _policies(false), null, _context)
		var told: int = trial.take_to(skill_id, case[2], case[3])
		var told_level: int = trial.student.skills.raw_level(skill_id)
		if _numbers(state, skill_id) != before:
			wrong.append("%s: the trial changed the character: %s" % [skill_id, _numbers(state, skill_id)])
		# The run itself: the same rule on the character, rested where a lesson could not be paid.
		var taken: int = 0
		var skill: SkillDefinition = catalog.skill(skill_id)
		while state.skills.raw_level(skill_id) < int(case[2]) and taken < int(case[3]):
			_refill(state)
			var result: LearnResult = LearnService.learn(state, _context(skill_id), skill, _policies(false).policy_for(skill_id), null, null, true)
			if not LessonTrial.progressed(result):
				break
			taken += 1
		if taken != told or state.skills.raw_level(skill_id) != told_level or state.skills.learned_progress(skill_id) != trial.student.skills.learned_progress(skill_id) or state.attributes.intelligence != trial.student.attributes.intelligence:
			wrong.append("%s %d to %d: told %d lessons to %d, took %d to %d" % [skill_id, case[1], case[2], told, told_level, taken, state.skills.raw_level(skill_id)])
		if told <= 0 or trial.lessons != told or trial.essence < told * trial.dearest / 2 or trial.dearest <= 0:
			wrong.append("%s: counted %d lessons, 精 %d, dearest %d" % [skill_id, trial.lessons, trial.essence, trial.dearest])
	_check(wrong.is_empty(), "told is taken, skill by skill: %s" % [wrong])
	# A lesson the teacher has not: nothing; a budget of none: nothing.
	var state: CharacterState = _student(0, 24, 31)
	var trial := LessonTrial.new(state, catalog, _policies(false), null, func(_skill_id: StringName) -> TeachingContext: return null)
	_check(trial.take(&"sword") == null and trial.take_to(&"sword", 5, 100) == 0, "no such lesson: none taken")
	var none := LessonTrial.new(state, catalog, _policies(false), null, _context)
	_check(none.take_to(&"sword", 5, 0) == 0 and none.student.progression.potential_spent == 0, "a budget of nothing")


## Whoever the student is — a level from 0 to 59, 悟性 10 to 40, no 实战经验 or a hundred thousand
## (learn.c's gate for a martial skill included), few skills being learned or more than 灵性 spares —
## the lessons counted are the lessons taken, to the same level and progress.
func _test_price_grid() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var sword: SkillDefinition = catalog.skill(&"sword")
	var budget: int = 150
	var wrong: Array[String] = []
	var cases: int = 0
	var lessons: int = 0
	var gated: int = 0
	var capped: int = 0
	for level: int in [0, 1, 5, 20, 40, 59]:
		for intelligence: int in [10, 24, 40]:
			for experience: int in [0, 4000, 100000]:
				for others: int in [0, 34, 80]:
					var state: CharacterState = _student(level, intelligence, 31)
					state.progression.combat_experience = experience # TEST-ONLY
					for other: int in others:
						state.skills.set_learned_progress(StringName("other.%d" % other), 1)
					state.progression.potential_spent = 7 * level + others # TEST-ONLY: lessons taken before
					state.progression.potential += state.progression.potential_spent
					var trial := LessonTrial.new(state, catalog, _policies(false), null, _context)
					var told: int = trial.take_to(&"sword", level + 2, budget)
					var taken: int = 0
					while state.skills.raw_level(&"sword") < level + 2 and taken < budget:
						_refill(state)
						if not LessonTrial.progressed(LearnService.learn(state, _context(&"sword"), sword, DefaultSkillLearnPolicy.new(&"sword"), null, null, true)):
							break
						taken += 1
					cases += 1
					lessons += taken
					gated += 1 if taken == 0 else 0
					capped += 1 if taken == budget else 0
					if told != taken or trial.student.skills.raw_level(&"sword") != state.skills.raw_level(&"sword") or trial.student.skills.learned_progress(&"sword") != state.skills.learned_progress(&"sword"):
						wrong.append("level %d, 悟性 %d, 经验 %d, %d others: told %d to %d, took %d to %d" % [level, intelligence, experience, others, told, trial.student.skills.raw_level(&"sword"), taken, state.skills.raw_level(&"sword")])
	_check(wrong.is_empty(), "told is taken over the grid: %s" % [wrong.slice(0, 5)])
	_check(cases == 162 and lessons > 3000 and gated > 10 and capped > 10 and gated + capped < cases - 40, "the grid has all three kinds: %d cases, %d lessons, %d gated, %d stopped by the budget" % [cases, lessons, gated, capped])


## 学会就用上: an art's first level goes onto the uses that stand empty; never over another art,
## never at the cost of 内力.
func _test_learned_art() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var blade: SkillDefinition = catalog.skill(&"fonxansword")
	# Both of its uses empty, both basic skills known.
	var state: CharacterState = _student(0, 24, 31)
	for skill_id: StringName in [&"sword", &"parry", &"fonxansword"]:
		state.skills.set_raw_level(skill_id, 1) # TEST-ONLY
	var taken: LearnedArt = LearnedArt.take_up(state, catalog, blade)
	_check(_uses(taken.enabled) == [&"sword", &"parry"] and taken.held.is_empty() and taken.any() and state.skills.mapped_skill(&"sword") == &"fonxansword" and state.skills.mapped_skill(&"parry") == &"fonxansword", "封山剑法 goes onto 剑法 and 招架: %s" % [_uses(taken.enabled)])
	_check(ColoredLine.texts(TrainingLines.taken_up(taken)) == ["「封山剑法」用上了：剑法、招架。"], "said in a line: %s" % [ColoredLine.texts(TrainingLines.taken_up(taken))])
	# A use that has an art keeps it; a basic skill not known is not enable.c's to give.
	state = _student(0, 24, 31)
	for skill_id: StringName in [&"sword", &"liuh-ken", &"unarmed", &"fonxansword"]:
		state.skills.set_raw_level(skill_id, 1) # TEST-ONLY
	state.skills.set_raw_level(&"parry", 1)
	state.skills.map_skill(&"parry", &"liuh-ken") # TEST-ONLY: 柳家拳 on 招架 already
	taken = LearnedArt.take_up(state, catalog, blade)
	_check(_uses(taken.enabled) == [&"sword"] and state.skills.mapped_skill(&"parry") == &"liuh-ken", "招架 keeps 柳家拳: %s" % [_uses(taken.enabled)])
	state = _student(0, 24, 31)
	state.skills.set_raw_level(&"fonxansword", 1) # TEST-ONLY: the art before its basic skills
	taken = LearnedArt.take_up(state, catalog, blade)
	_check(not taken.any() and state.skills.mapped_skill(&"sword").is_empty(), "no basic skill under it yet: nothing")
	# The basic skill learned afterwards takes the art that waited for it; the best known of two.
	state.skills.set_raw_level(&"sword", 1) # TEST-ONLY
	taken = LearnedArt.take_up(state, catalog, catalog.skill(&"sword"))
	_check(_uses(taken.enabled) == [&"sword"] and taken.enabled[0].skill == blade and state.skills.mapped_skill(&"sword") == &"fonxansword", "基本剑法's first level takes it up")
	state = _student(0, 24, 31)
	for entry: Array in [[&"unarmed", 1], [&"liuh-ken", 3], [&"celestial", 8]]:
		state.skills.set_raw_level(entry[0], entry[1]) # TEST-ONLY
	var fists: Array[StringName] = []
	for skill_id: StringName in [&"liuh-ken", &"celestial"]:
		if catalog.skill(skill_id) != null and catalog.skill(skill_id).can_enable_for(&"unarmed"):
			fists.append(skill_id)
	taken = LearnedArt.take_up(state, catalog, catalog.skill(&"unarmed"))
	_check(not fists.is_empty() and state.skills.mapped_skill(&"unarmed") == fists[-1], "of the arts known for a use, the one known best: %s of %s" % [state.skills.mapped_skill(&"unarmed"), fists])
	# 内功: with no 内力 it is put to use; with some, enabling would take it, and it is left.
	var inner: SkillDefinition = catalog.skill(&"fonxanforce")
	state = _student(0, 24, 31)
	for skill_id: StringName in [&"force", &"fonxanforce"]:
		state.skills.set_raw_level(skill_id, 1) # TEST-ONLY
	taken = LearnedArt.take_up(state, catalog, inner)
	_check(_uses(taken.enabled) == [&"force"] and state.skills.mapped_skill(&"force") == &"fonxanforce", "封山派内功 on 内功 while there is no 内力")
	state.skills.unmap_skill(&"force") # TEST-ONLY: taken off, the 内力 kept
	state.recovery.inner_force.maximum = 40
	state.recovery.inner_force.current = 25
	taken = LearnedArt.take_up(state, catalog, inner)
	_check(taken.enabled.is_empty() and _uses(taken.held) == [&"force"] and state.skills.mapped_skill(&"force").is_empty() and state.recovery.inner_force.current == 25, "with 内力 to lose it is left to the player")
	_check(ColoredLine.texts(TrainingLines.taken_up(taken)) == ["「封山派内功」还没用上：换内功会把内力清零。想换，去武学页。"], "and said: %s" % [ColoredLine.texts(TrainingLines.taken_up(taken))])
	_check(TrainingLines.taken_up(null).is_empty() and TrainingLines.taken_up(LearnedArt.new()).is_empty(), "nothing taken up: nothing said")
	# No level, no skill: nothing.
	state = _student(0, 24, 31)
	_check(not LearnedArt.take_up(state, catalog, blade).any() and not LearnedArt.take_up(state, catalog, null).any(), "not learned: nothing")


## 跟师父学不看手里拿什么: the two weapon rules step aside, every other rule of valid_learn() stays.
func _test_lent_hand() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var bare: CharacterState = _student(0, 24, 31)
	for skill_id: StringName in [&"force", &"fonxanforce", &"sword", &"unarmed"]:
		bare.skills.set_raw_level(skill_id, 20) # TEST-ONLY
	bare.skills.map_skill(&"force", &"fonxanforce") # TEST-ONLY: 封山剑法 asks its 内功 enabled
	bare.recovery.inner_force.maximum = 500
	var armed: CharacterState = bare.stand_in()
	armed.equipment = EquipmentState.new()
	armed.equipment.wield(EquippedWeaponRef.new(&"t.sword", catalog.item(&"es2:d/snow/obj/bamboo_sword").weapon_definition()), false) # TEST-ONLY
	var own: SkillLearnPolicyRegistry = _policies(false)
	var lent: SkillLearnPolicyRegistry = _policies(true)
	_check(own.policy_for(&"fonxansword").evaluate(bare).status != SkillLearnPolicyResult.Status.ALLOWED and own.policy_for(&"fonxansword").evaluate(armed).status == SkillLearnPolicyResult.Status.ALLOWED, "封山剑法 by itself asks a sword in the hand")
	_check(own.policy_for(&"liuh-ken").evaluate(armed).status != SkillLearnPolicyResult.Status.ALLOWED and own.policy_for(&"liuh-ken").evaluate(bare).status == SkillLearnPolicyResult.Status.ALLOWED, "柳家拳 by itself asks empty hands")
	for skill_id: StringName in [&"fonxansword", &"liuh-ken"]:
		for student: CharacterState in [bare, armed]:
			_check(lent.policy_for(skill_id).evaluate(student).status == SkillLearnPolicyResult.Status.ALLOWED, "a lent hand: %s whatever is held" % skill_id)
	# Every rule that is not about the hands stands: where the verdicts differ, the art's own
	# refusal was about the hands, and nothing the art allows is refused.
	var hands: Array[int] = [
		SkillLearnPolicyResult.Reason.WEAPON_REFERENCES_NOT_EMPTY, SkillLearnPolicyResult.Reason.PRIMARY_WEAPON_MISSING,
		SkillLearnPolicyResult.Reason.PRIMARY_WEAPON_SKILL_TYPE_MISMATCH,
	]
	var eased: Array[StringName] = []
	var wrong: Array[String] = []
	var refused_still: int = 0
	for skill_id: StringName in catalog.skill_ids():
		# A skill with no valid_learn() of its own has none in either.
		if own.policy_for(skill_id) == null or lent.policy_for(skill_id) == null:
			if own.policy_for(skill_id) != lent.policy_for(skill_id):
				wrong.append("%s: a rule in one registry only" % skill_id)
			continue
		for student: CharacterState in [bare, armed]:
			var plain: SkillLearnPolicyResult = own.policy_for(skill_id).evaluate(student)
			var with_hand: SkillLearnPolicyResult = lent.policy_for(skill_id).evaluate(student)
			if plain.status == with_hand.status and plain.reason == with_hand.reason:
				if plain.status != SkillLearnPolicyResult.Status.ALLOWED:
					refused_still += 1
			elif not hands.has(plain.reason):
				wrong.append("%s: %d/%d became %d/%d" % [skill_id, plain.status, plain.reason, with_hand.status, with_hand.reason])
			elif not eased.has(skill_id):
				eased.append(skill_id)
	_check(wrong.is_empty() and eased.size() >= 7 and eased.has(&"fonxansword") and eased.has(&"liuh-ken") and refused_still > 10, "only the rules about the hands give way (%s), %d other refusals stand: %s" % [eased, refused_still, wrong])
	# 封山剑法's other rules are asked as ever: its 内功 enabled, 内力 50.
	var unready: CharacterState = bare.stand_in()
	unready.skills.unmap_skill(&"force")
	_check(lent.policy_for(&"fonxansword").evaluate(unready).reason == SkillLearnPolicyResult.Reason.MAPPED_SKILL_MISMATCH, "a lent hand does not waive 封山剑法's 内功")
	# Practice (practice_skill()'s own weapon check, where an art has one: 天师剑法's): the weapon is
	# not asked, what it costs is.
	var practice: VitalityInnerForcePracticePolicy = catalog.skill(&"scratching").practice_policy() as VitalityInnerForcePracticePolicy
	var easy: VitalityInnerForcePracticePolicy = practice.hands_lent() as VitalityInnerForcePracticePolicy
	_check(practice.required_weapon_skill_type == &"sword" and easy.required_weapon_skill_type.is_empty() and easy != practice, "天师剑法's practice: no sword asked beside a teacher")
	_check([easy.vitality_cost, easy.required_vitality, easy.spirit_cost, easy.required_spirit, easy.inner_force_cost, easy.required_inner_force, easy.mana_cost, easy.required_mana, easy.spirit_first] == [practice.vitality_cost, practice.required_vitality, practice.spirit_cost, practice.required_spirit, practice.inner_force_cost, practice.required_inner_force, practice.mana_cost, practice.required_mana, practice.spirit_first], "what it takes is the same")
	_check(practice.refuses_weapon(bare) and not easy.refuses_weapon(bare), "and its own refusal for the hands is gone")
	var plain_fist: PracticePolicy = catalog.skill(&"liuh-ken").practice_policy()
	_check(plain_fist.hands_lent() != null, "a practice with nothing to lend is itself or its like")


## The rests of a run, reckoned: a rest where a step cannot be paid, one more at the end.
func _test_rest_ledger() -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing().copy().with_day_length(24)
	var state: CharacterState = _student(0, 24, 31)
	state.attributes.constitution = 30 # TEST-ONLY: heal_up() gives 10 a tick, times the gain
	var tick: int = 10 * maxi(1, pacing.player_recovery_gain)
	var minutes_a_tick: float = LearnEstimate.MEAN_TICK_BEATS * pacing.heart_beat_seconds * DayClock.DAY_MINUTES / (24.0 * 60.0)
	# Nine lessons of 11 from 100: all paid from what is at hand, one rest at the end.
	var ledger: RestLedger = RestLedger.of(state, pacing)
	ledger.pay(Vector3i(11, 0, 0), Vector3i(12, 0, 0), 9)
	_check(ledger.rests == 0 and ledger.minutes(pacing) == 0, "nine lessons of 11 from 100: no rest on the way")
	ledger.finish()
	_check(ledger.rests == 1 and ledger.minutes(pacing) == floori(ceilf(99.0 / tick) * minutes_a_tick), "and one at the end, 99 to bring back: %d minutes" % ledger.minutes(pacing))
	ledger.finish()
	_check(ledger.rests == 1, "whole already: no rest")
	# The tenth cannot be paid (1 left): a rest first.
	ledger = RestLedger.of(state, pacing)
	ledger.pay(Vector3i(11, 0, 0), Vector3i(12, 0, 0), 10)
	_check(ledger.rests == 1, "the tenth lesson waits for a rest")
	ledger.finish()
	_check(ledger.rests == 2 and ledger.minutes(pacing) == floori((ceilf(99.0 / tick) + ceilf(11.0 / tick)) * minutes_a_tick), "then the end's: %d minutes" % ledger.minutes(pacing))
	# Practice takes 气: the slowest of what is short sets the rest; a wound is mended in the first.
	state.vitality.effective = 60 # TEST-ONLY
	state.vitality.current = 60
	ledger = RestLedger.of(state, pacing)
	ledger.pay(Vector3i(0, 30, 0), Vector3i(0, 30, 0), 3)
	_check(ledger.rests == 1, "气 60 pays two practices of 30, then a rest")
	# heal_up() brings 气 up to what the wound left (60, from the 0 two practices leave), and the
	# tick that reaches it begins to mend: the two are added.
	var mend: float = ceilf(40.0 / maxi(1, pacing.player_recovery_gain))
	ledger.finish()
	_check(ledger.minutes(pacing) == floori((ceilf(60.0 / tick) + mend + ceilf(30.0 / tick)) * minutes_a_tick), "the wound's forty after the first rest's refill: %d minutes" % ledger.minutes(pacing))
	# A day that stands still tells no time.
	_check(RestLedger.of(state, pacing.copy().with_day_length(0)).minutes(pacing.copy().with_day_length(0)) == 0, "no day length: no minutes")


## The ledger's rest is heal_up()'s own count of ticks (CharacterRecovery.apply_tick()): what is
## short brought up, and a wound mended after it, a tick for each `gain` of it.
func _test_rest_ticks() -> void:
	var wrong: Array[String] = []
	var random := RandomNumberGenerator.new()
	random.seed = 20261224
	# [精, 气, 神] as [current, effective]; of 100.
	var cases: Array = [
		[[1, 100], [100, 100], [100, 100]], # short, unhurt
		[[100, 100], [0, 91], [100, 100]], # short and hurt: the refill, then the wound
		[[100, 100], [60, 60], [100, 100]], # hurt only: the wound, and a tick for what it left
		[[3, 100], [0, 91], [40, 55]],
		[[100, 100], [100, 100], [100, 100]],
	]
	for _case: int in 40:
		var drawn: Array = []
		for _which: int in 3:
			var sound: int = random.randi_range(1, 100)
			drawn.append([random.randi_range(0, sound), sound])
		cases.append(drawn)
	for gain: int in [1, 3]:
		# TEST-ONLY: a pacing of its own with heal_up() times `gain`.
		var pacing: PacingDefinition = PacingDefinition.new(1000, PacingDefinition.ES2_ROOM_RESET_SECONDS, PacingDefinition.ES2_GAIN, gain).with_day_length(24)
		for case: Array in cases:
			for constitution: int in [9, 30]:
				var state: CharacterState = _student(0, 24, 31)
				state.attributes.constitution = constitution # TEST-ONLY: heal_up() gives con / 3 a tick
				var resources: Array[CharacterResourceState] = [state.essence, state.vitality, state.spirit]
				for which: int in 3:
					resources[which].current = case[which][0]
					resources[which].effective = case[which][1]
				var ledger: RestLedger = RestLedger.of(state, pacing)
				ledger.finish()
				var ticks: int = 0
				while not RestRules.rested(state) and ticks < 1000:
					CharacterRecovery.apply_tick(state, RecoverySkillLevels.new(), true, false, gain, 1, true)
					ticks += 1
				if ledger.ticks() != ticks or ledger.rests != (1 if ticks > 0 else 0):
					wrong.append("%s con %d gain %d: reckoned %d ticks in %d rests, heal_up() took %d" % [case, constitution, gain, ledger.ticks(), ledger.rests, ticks])
	_check(wrong.is_empty(), "a rest is as long as heal_up() makes it, %d of them: %s" % [cases.size() * 4, wrong.slice(0, 6)])
	# A step that asks more than a rest brings: the run rests once and stops there.
	var pacing: PacingDefinition = GameContent.catalog().pacing().copy().with_day_length(24)
	var state: CharacterState = _student(0, 24, 31)
	state.vitality.current = 40 # TEST-ONLY
	var ledger: RestLedger = RestLedger.of(state, pacing)
	ledger.pay(Vector3i(0, 150, 0), Vector3i(0, 150, 0), 5)
	var after_one: int = ledger.ticks()
	ledger.pay(Vector3i(0, 10, 0), Vector3i(0, 10, 0), 50)
	ledger.finish()
	_check(ledger.rests == 1 and after_one > 0 and ledger.ticks() == after_one, "气 150 asked of 100: one rest, then nothing more is reckoned: %d rests" % ledger.rests)


## 歇的时候内力也回来 (请教一页 二; DECISIONS): a fed rest brings 内力 and 法力 back as heal_up() does
## (half the raw 基本内功 and 咒术 a tick, CharacterRecovery.apply_tick()), and the ledger with it,
## tick for tick; with nothing to eat, it reckons none. A practice that asks 内力 is paid with what
## the rests before it brought back; where a rest brings none the run stops there, and the ledger
## says for what.
func _test_rest_brings_stores() -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing().copy().with_day_length(24)
	var gain: int = maxi(1, pacing.player_recovery_gain)
	var wrong: Array[String] = []
	# [raw 基本内功, raw 咒术, 内力 at hand, its most, 法力 at hand, its most, 气 at hand] (TEST-ONLY states).
	for case: Array in [[10, 0, 2, 50, 0, 0, 40], [4, 6, 0, 600, 10, 300, 1], [1, 1, 0, 50, 0, 50, 40], [0, 9, 2, 50, 3, 40, 40], [30, 30, 199, 200, 38, 40, 99], [10, 10, 50, 50, 40, 40, 100]]:
		var state: CharacterState = _student(0, 24, 31)
		state.skills.set_raw_level(&"force", case[0])
		state.skills.set_raw_level(&"spells", case[1])
		state.recovery.inner_force.current = case[2]
		state.recovery.inner_force.maximum = case[3]
		state.recovery.mana.current = case[4]
		state.recovery.mana.maximum = case[5]
		state.vitality.current = case[6]
		var levels: RecoverySkillLevels = RecoverySkillLevelsAdapter.create_snapshot(state.skills)
		var fed: RestLedger = RestLedger.of(state, pacing)
		var plain: RestLedger = _hungry(state, pacing)
		@warning_ignore("integer_division")
		var a_tick: Array[int] = [(case[0] / 2 * gain) if case[3] > 0 else 0, (case[1] / 2 * gain) if case[5] > 0 else 0]
		if [fed.brings(&"force"), fed.brings(&"mana")] != a_tick or plain.brings(&"force") != 0 or plain.brings(&"mana") != 0:
			wrong.append("%s: a tick brings %d / %d (fed), %d / %d (hungry)" % [case, fed.brings(&"force"), fed.brings(&"mana"), plain.brings(&"force"), plain.brings(&"mana")])
		fed.finish()
		plain.finish()
		var ticks: int = 0
		while not RestRules.rested(state) and ticks < 1000:
			CharacterRecovery.apply_tick(state, levels, true, false, gain, 1, true)
			ticks += 1
		var reckoned: CharacterState = _student(0, 24, 31)
		fed.put_on(reckoned)
		var left: CharacterState = _student(0, 24, 31)
		plain.put_on(left)
		if fed.ticks() != ticks or reckoned.recovery.inner_force.current != state.recovery.inner_force.current or reckoned.recovery.mana.current != state.recovery.mana.current:
			wrong.append("%s: reckoned %d ticks, 内力 %d, 法力 %d; heal_up() %d ticks, %d, %d" % [case, fed.ticks(), reckoned.recovery.inner_force.current, reckoned.recovery.mana.current, ticks, state.recovery.inner_force.current, state.recovery.mana.current])
		if left.recovery.inner_force.current != case[2] or left.recovery.mana.current != case[4]:
			wrong.append("%s: hungry, yet 内力 %d and 法力 %d after the rest" % [case, left.recovery.inner_force.current, left.recovery.mana.current])
	_check(wrong.is_empty(), "a fed rest brings 内力 and 法力 back as heal_up() does, a hungry one none: %s" % [wrong.slice(0, 6)])
	# Twenty practices of 气 30 and 内力 3, with 内力 2 of 50 and 气 40 at hand (TEST-ONLY states).
	var cost := Vector3i(0, 30, 0)
	var store := Vector3i(0, 3, 0)
	var disciple: CharacterState = _student(0, 24, 31)
	disciple.skills.set_raw_level(&"force", 10)
	disciple.recovery.inner_force.maximum = 50
	disciple.recovery.inner_force.current = 2
	disciple.vitality.current = 40
	var ledger: RestLedger = RestLedger.of(disciple, pacing)
	ledger.pay(cost, cost, 20, store, store)
	_check(not ledger.stopped() and ledger.rests >= 6 and ledger.stopped_for.is_empty(), "fed: the rests on the way bring the 内力 back, all twenty are paid (%d rests)" % ledger.rests)
	# Nothing to eat: the same run stops at its first practice, rested for nothing, and it is the 内力 it wants.
	ledger = _hungry(disciple, pacing)
	ledger.pay(cost, cost, 20, store, store)
	_check(ledger.stopped() and ledger.rests == 1 and ledger.stopped_for == &"force", "hungry: one rest, then stopped for the 内力 (%d rests, for %s)" % [ledger.rests, ledger.stopped_for])
	# Fed and whole in 精, 气 and 神, with nothing to rest for: no rest is taken, it stops at once.
	disciple.vitality.current = 100
	ledger = RestLedger.of(disciple, pacing)
	ledger.pay(cost, cost, 20, store, store)
	_check(ledger.stopped() and ledger.rests == 0 and ledger.stopped_for == &"force", "rested and short of 内力: stopped at once, no rest (%d rests)" % ledger.rests)
	# A practice that asks more than the most there is: no rest brings it.
	disciple.vitality.current = 40
	ledger = RestLedger.of(disciple, pacing)
	ledger.pay(cost, cost, 5, Vector3i(0, 60, 0), Vector3i(0, 60, 0))
	_check(ledger.stopped() and ledger.rests == 1 and ledger.stopped_for == &"force", "内力 60 asked of 50: one rest, then stopped (%d rests)" % ledger.rests)
	# 法力 the same way, named after 内力 is paid.
	disciple.skills.set_raw_level(&"spells", 0)
	disciple.recovery.mana.maximum = 30
	disciple.recovery.mana.current = 1
	disciple.recovery.inner_force.current = 50
	ledger = RestLedger.of(disciple, pacing)
	ledger.pay(cost, cost, 5, Vector3i(0, 0, 2), Vector3i(0, 0, 2))
	_check(ledger.stopped() and ledger.stopped_for == &"mana", "no 咒术: the 法力 does not come back, stopped for it (%s)" % ledger.stopped_for)


## The steps between two rests are paid at once (a run may be tens of thousands of them): the same
## in every number as one after another, whatever a step takes and asks; fed, on what one carries, or
## with nothing to eat (nothing brought back but 精, 气 and 神).
func _test_pay_at_once() -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing().copy().with_day_length(24)
	var random := RandomNumberGenerator.new()
	random.seed = 20261225
	var wrong: Array[String] = []
	var seen: Array[int] = [0, 0, 0] # rested on the way, stopped, dry
	for case: int in 300:
		# TEST-ONLY states.
		var state: CharacterState = _student(0, 24, 31)
		for resource: CharacterResourceState in [state.essence, state.vitality, state.spirit]:
			resource.effective = random.randi_range(40, 100)
			resource.current = random.randi_range(0, resource.effective)
		state.skills.set_raw_level(&"force", random.randi_range(0, 30))
		state.skills.set_raw_level(&"spells", random.randi_range(0, 30))
		for store: CharacterInternalResourceState in [state.recovery.inner_force, state.recovery.mana]:
			store.maximum = random.randi_range(0, 90)
			store.current = random.randi_range(0, store.maximum * 2)
		state.recovery.water = random.randi_range(0, 60)
		state.recovery.food = random.randi_range(0, 60) if case % 3 == 2 else 0
		var cost := Vector3i(random.randi_range(0, 1) * random.randi_range(1, 20), random.randi_range(0, 30), random.randi_range(0, 1) * random.randi_range(1, 30))
		var needs: Vector3i = cost + Vector3i(random.randi_range(0, 1), random.randi_range(0, 30), 0)
		var store_cost := Vector3i(0, random.randi_range(0, 6), random.randi_range(0, 1) * random.randi_range(1, 10))
		var store_needs: Vector3i = store_cost + Vector3i(0, random.randi_range(0, 1) * random.randi_range(0, 9), 0)
		var times: int = random.randi_range(1, 60)
		var paid: Array[RestLedger] = []
		for _way: int in 2:
			var ledger: RestLedger = RestLedger.of(state, pacing)
			if case % 3 != 1:
				ledger.on_own_board(state)
			paid.append(ledger)
		paid[0].pay(cost, needs, times, store_cost, store_needs)
		for _step: int in times:
			paid[1].pay(cost, needs, 1, store_cost, store_needs)
		if paid[0].mark() != paid[1].mark():
			wrong.append("%d of %s asking %s, %s asking %s: at once %s, one by one %s" % [times, cost, needs, store_cost, store_needs, paid[0].mark(), paid[1].mark()])
		seen[0] += 1 if paid[0].rests > 1 else 0
		seen[1] += 1 if paid[0].stopped() and not paid[0].dry() else 0
		seen[2] += 1 if paid[0].dry() else 0
	_check(wrong.is_empty() and seen.min() > 10, "paid at once as one by one (%s rested, stopped, dry): %s" % [seen, wrong.slice(0, 4)])


## A level that raises an attribute on the way (literate's 59 gives 悟性 to one below a quarter of
## it) changes every lesson after it, its 精 and what it adds: the trial follows.
func _test_trial_across_an_attribute() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var skill: SkillDefinition = catalog.skill(&"literate")
	var state: CharacterState = _student(0, 10, 31)
	state.skills.set_raw_level(&"literate", 58) # TEST-ONLY
	state.skills.set_learned_progress(&"literate", 3470)
	state.progression.potential = 5000
	var cost_before: int = LearnService.base_essence_cost(30, state.attributes.intelligence)
	var trial := LessonTrial.new(state, catalog, _policies(false), null, _context)
	var told: int = trial.take_to(&"literate", 60, 5000)
	_check(trial.student.attributes.intelligence == 12 and state.attributes.intelligence == 10 and trial.student.skills.raw_level(&"literate") == 60, "读书识字 59 gave the stand-in 悟性: %d, the character still %d" % [trial.student.attributes.intelligence, state.attributes.intelligence])
	_check(trial.dearest == cost_before and trial.essence < told * cost_before, "and the lessons after it cost less 精: %d in %d lessons, the dearest %d" % [trial.essence, told, trial.dearest])
	var taken: int = 0
	var essence: int = 0
	while state.skills.raw_level(&"literate") < 60 and taken < 5000:
		_refill(state)
		var result: LearnResult = LearnService.learn(state, _context(&"literate"), skill, _policies(false).policy_for(&"literate"), null, null, true)
		if not LessonTrial.progressed(result):
			break
		taken += 1
		essence += result.actual_essence_cost
	_check(taken == told and essence == trial.essence and told > 100 and state.attributes.intelligence == 12 and state.skills.learned_progress(&"literate") == trial.student.skills.learned_progress(&"literate"), "told is taken across it: %d lessons and %d 精, took %d and %d" % [told, trial.essence, taken, essence])


## 学会就用上 inside the trial: the art a first level puts to use opens the lesson that asks it
## (封山剑法 wants 封山派内功 on 内功), on the stand-in as in the run, the character left alone.
func _test_trial_takes_up() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var state: CharacterState = _student(5, 24, 31)
	for skill_id: StringName in [&"force", &"parry"]:
		state.skills.set_raw_level(skill_id, 3) # TEST-ONLY
	state.recovery.inner_force.maximum = 50 # TEST-ONLY: 封山剑法 asks 内力 50; none at hand to lose
	state.recovery.inner_force.current = 0
	var trial := LessonTrial.new(state, catalog, _policies(true), null, _context)
	trial.enables = true
	var art: int = trial.take_to(&"fonxanforce", 1, 2000)
	_check(art > 0 and trial.student.skills.mapped_skill(&"force") == &"fonxanforce" and state.skills.mapped_skill(&"force").is_empty() and not state.skills.has_raw_level(&"fonxanforce"), "the stand-in has 封山派内功 in use after %d lessons, the character nothing" % art)
	var blade: int = trial.take_to(&"fonxansword", 2, 2000)
	_check(blade > 0 and trial.student.skills.raw_level(&"fonxansword") == 2 and trial.student.skills.mapped_skill(&"sword") == &"fonxansword", "and 封山剑法 follows: %d lessons to %d" % [blade, trial.student.skills.raw_level(&"fonxansword")])
	# Without the knob the same lessons stop at the art that is not in use.
	var plain := LessonTrial.new(state, catalog, _policies(true), null, _context)
	_check(plain.take_to(&"fonxanforce", 1, 2000) == art and plain.take_to(&"fonxansword", 2, 2000) == 0 and plain.student.skills.mapped_skill(&"force").is_empty(), "enable by hand: 封山剑法 is refused")
	# The run: the same rule on the character (TeacherService.request_learn()).
	var taken: Array[int] = [0, 0]
	var goals: Array = [[&"fonxanforce", 1], [&"fonxansword", 2]]
	for which: int in 2:
		var skill_id: StringName = goals[which][0]
		var skill: SkillDefinition = catalog.skill(skill_id)
		while state.skills.raw_level(skill_id) < int(goals[which][1]):
			_refill(state)
			var result: LearnResult = LearnService.learn(state, _context(skill_id), skill, _policies(true).policy_for(skill_id), null, null, true)
			if not LessonTrial.progressed(result):
				break
			taken[which] += 1
			if result.student_raw_before == 0 and state.skills.raw_level(skill_id) > 0:
				LearnedArt.take_up(state, catalog, skill)
	_check(taken == [art, blade] and state.skills.learned_progress(&"fonxansword") == trial.student.skills.learned_progress(&"fonxansword"), "told is taken: %s, told %s" % [taken, [art, blade]])


## A run with no rest to take (a timed errand, no water): the lessons the 精 at hand pays, the run
## looking before each (TrainingRun.look_at_learn()) and stopping where it is short; one whose
## rests last while the water does is the run's own only while it needs none.
func _test_trial_without_rest() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var pacing: PacingDefinition = catalog.pacing().copy().with_day_length(24)
	var wrong: Array[String] = []
	var stopped: int = 0
	# [skill, level, progress, target, 精 at hand]
	for case: Array in [[&"sword", 12, 5, 20, 100], [&"sword", 0, 0, 5, 100], [&"literate", 3, 0, 9, 37], [&"sword", 12, 160, 13, 100], [&"sword", 12, 160, 13, 8], [&"unarmed", 9, 80, 11, 64]]:
		var skill_id: StringName = case[0]
		var state: CharacterState = _student(0, 24, 31)
		if int(case[1]) > 0:
			state.skills.set_raw_level(skill_id, case[1]) # TEST-ONLY
			state.skills.set_learned_progress(skill_id, case[2])
		state.essence.current = case[4]
		var trial := LessonTrial.new(state, catalog, _policies(false), null, _context)
		trial.resting = LessonTrial.Rests.NONE
		trial.bar = "why"
		var told: LearnEstimate = LearnEstimate.by_trial(state, trial, skill_id, case[3], 2000, pacing)
		if state.essence.current != int(case[4]) or state.progression.potential_spent != 0:
			wrong.append("%s: the trial changed the character" % [case])
		var skill: SkillDefinition = catalog.skill(skill_id)
		var policy: SkillLearnPolicy = _policies(false).policy_for(skill_id)
		var taken: int = 0
		var tired: bool = false
		while state.skills.raw_level(skill_id) < int(case[3]):
			if LearnPreview.next(state, _context(skill_id), skill, policy).completion == LearnResult.Completion.NO_PROGRESS_INSUFFICIENT_ESSENCE:
				tired = true
				break
			if not LessonTrial.progressed(LearnService.learn(state, _context(skill_id), skill, policy, null, null, true)):
				break
			taken += 1
		stopped += 1 if tired else 0
		if told.lessons != taken or told.level != state.skills.raw_level(skill_id) or told.tired != tired or not told.exact or told.minutes != 0 or (told.bar == "why") != tired or trial.student.essence.current != state.essence.current:
			wrong.append("%s: told %d lessons to %d (tired %s, exact %s, %d minutes, 「%s」), took %d to %d (tired %s)" % [case, told.lessons, told.level, told.tired, told.exact, told.minutes, told.bar, taken, state.skills.raw_level(skill_id), tired])
	_check(wrong.is_empty() and stopped == 4, "told is taken with no rest to take, %d of them stopped short: %s" % [stopped, wrong])
	# Rests that last while the water does: sure only for what needs none.
	var state: CharacterState = _student(12, 24, 31)
	state.skills.set_learned_progress(&"sword", 160) # TEST-ONLY: a lesson short of 13
	state.recovery.water = 400
	state.recovery.food = 400
	var by: Dictionary = {}
	for resting: LessonTrial.Rests in [LessonTrial.Rests.SURE, LessonTrial.Rests.LIKELY]:
		for target: int in [13, 20]:
			var trial := LessonTrial.new(state, catalog, _policies(false), null, _context)
			trial.resting = resting
			by[[resting, target]] = LearnEstimate.by_trial(state, trial, &"sword", target, 2000, pacing)
	var near: LearnEstimate = by[[LessonTrial.Rests.LIKELY, 13]]
	var far: LearnEstimate = by[[LessonTrial.Rests.LIKELY, 20]]
	var sure: LearnEstimate = by[[LessonTrial.Rests.SURE, 20]]
	_check(near.exact and near.lessons == 1 and near.level == 13 and not near.tired, "likely rests, none needed: the run's own")
	_check(not far.exact and sure.exact and far.lessons == sure.lessons and far.level == 20 and far.minutes == sure.minutes and far.minutes > 0 and not far.tired, "likely rests, some needed: the same numbers, said as likely: %d lessons" % far.lessons)
	# With little to drink the levels it lasts for, whole ones, and what is left is not half a level.
	state.recovery.water = 30
	var parched := LessonTrial.new(state, catalog, _policies(false), null, _context)
	parched.resting = LessonTrial.Rests.LIKELY
	var dry: LearnEstimate = LearnEstimate.by_trial(state, parched, &"sword", 20, 2000, pacing, true)
	_check(dry.level > 13 and dry.level < 20 and parched.missed == LessonTrial.Miss.THIRSTY and parched.student.skills.learned_progress(&"sword") == 0 and dry.lessons < far.lessons and parched.ledger.supplies() > 0, "thirty draughts: to %d and no further, %d of them left" % [dry.level, parched.ledger.supplies()])
	state.recovery.water = 400
	# Where the run does not end rested, or the day stands still (no time told), the same.
	var still: PacingDefinition = pacing.copy().with_day_length(0).with_teaching(true, true, true, false)
	var unsure := LessonTrial.new(state, catalog, _policies(false), null, _context)
	unsure.resting = LessonTrial.Rests.LIKELY
	var quiet: LearnEstimate = LearnEstimate.by_trial(state, unsure, &"sword", 20, 2000, still)
	_check(not quiet.exact and quiet.minutes == 0 and quiet.lessons == far.lessons, "judged by the rests it needs, not by the time told")


## 练习 with no rest to take: the practices the 气 at hand pays, and no time.
func _test_practice_without_rest() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var pacing: PacingDefinition = catalog.pacing().copy().with_day_length(24)
	var policy := catalog.skill(&"liuh-ken").practice_policy() as VitalityInnerForcePracticePolicy
	if not _check(policy != null and policy.vitality_cost > 0, "柳家拳's practice takes 气"):
		return
	var state: CharacterState = _student(0, 24, 31)
	state.skills.set_raw_level(&"unarmed", 20) # TEST-ONLY
	state.skills.set_raw_level(&"liuh-ken", 12)
	state.skills.map_skill(&"unarmed", &"liuh-ken")
	state.recovery.inner_force.maximum = 600
	state.recovery.inner_force.current = 600
	var rested: PracticeEstimate = PracticeEstimate.of(state, &"unarmed", 14, policy, 100, pacing)
	var strong: CharacterState = state.stand_in()
	for resource: CharacterResourceState in [strong.vitality, strong.spirit]:
		resource.maximum = 1000000
		resource.effective = 1000000
		resource.current = 1000000
	var ample: PracticeEstimate = PracticeEstimate.of(strong, &"unarmed", 14, policy, 100, pacing, PracticeEstimate.Rests.NONE)
	_check(rested.level == 14 and ample.level == 14 and ample.count == rested.count and not ample.tired and ample.minutes == 0 and rested.minutes > 0, "气 enough: the same practices, and no time: %d" % ample.count)
	@warning_ignore("integer_division")
	var paid: int = (100 - policy.required_vitality) / policy.vitality_cost + 1
	var short: PracticeEstimate = PracticeEstimate.of(state, &"unarmed", 14, policy, 100, pacing, PracticeEstimate.Rests.NONE)
	_check(paid < rested.count and short.tired and short.count == paid and short.level < 14 and short.short_of.is_empty() and short.minutes == 0, "气 100: %d practices of %d, to %d, and it stops there" % [short.count, rested.count, short.level])
	# The practices themselves, one by one.
	var taken: int = 0
	while policy.refusal(state).is_empty() and taken < 1000:
		policy.practice(state)
		taken += 1
	_check(taken == paid, "practice_skill() pays for as many: %d" % taken)


## TEST-ONLY: a 封山 disciple with `sword` at `level`, 精气神 100, 潜能 2000, nothing spent.
func _student(level: int, intelligence: int, spirituality: int) -> CharacterState:
	var student := CharacterState.new()
	for resource: CharacterResourceState in [student.essence, student.vitality, student.spirit]:
		resource.maximum = 100
		resource.effective = 100
		resource.current = 100
	student.attributes.intelligence = intelligence
	student.attributes.spirituality = spirituality
	student.attributes.constitution = 30
	student.progression.combat_experience = 4000
	student.progression.potential = 2000
	student.progression.potential_spent = 0
	student.family = FamilyState.new(FAMILY, 14)
	student.apprenticeship = ApprenticeshipState.new(TEACHER, "柳淳风", 0)
	if level > 0:
		student.skills.set_raw_level(&"sword", level)
	return student


## The rests of `state` with water enough and nothing to eat.
func _hungry(state: CharacterState, pacing: PacingDefinition) -> RestLedger:
	var hungry: CharacterState = state.stand_in()
	hungry.recovery.water = 5000
	hungry.recovery.food = 0
	var ledger: RestLedger = RestLedger.of(hungry, pacing)
	ledger.on_own_board(hungry)
	return ledger


func _refill(student: CharacterState) -> void:
	student.essence.current = student.essence.maximum


## A lesson of `skill_id` by the student's own master (learn.c's private direct path), who knows it to 100.
func _context(skill_id: StringName) -> TeachingContext:
	return TeachingContext.new(
		TEACHER, TeachingOffer.new(skill_id), 100, 30, 100, FAMILY, 13, -1, "柳淳风",
		true, true, true, false, false, false, false, 1,
		TeacherRecognitionPolicy.new(), TeacherPreventionPolicy.new(),
	)


func _policies(lent: bool) -> SkillLearnPolicyRegistry:
	var registry := SkillLearnPolicyRegistry.new()
	registry.hands_lent = lent
	registry.register_known_legacy_policies()
	return registry


## The learning progress `skill_id` has gathered since level `from`, levels included.
func _progress_in_all(student: CharacterState, skill_id: StringName, from: int) -> int:
	var sum: int = student.skills.learned_progress(skill_id)
	for level: int in range(from, student.skills.raw_level(skill_id)):
		sum += (level + 1) * (level + 1) + 1
	return sum


func _numbers(state: CharacterState, skill_id: StringName) -> Array:
	return [
		state.skills.raw_level(skill_id), state.skills.learned_progress(skill_id), state.skills.learning_count(), state.essence.current,
		state.progression.potential_spent, state.attributes.intelligence, state.attributes.spirituality,
	]


func _uses(taken: Array[LearnedArt.Use]) -> Array[StringName]:
	var out: Array[StringName] = []
	for use: LearnedArt.Use in taken:
		out.append(use.use_id)
	return out


func _check(ok: bool, label: String) -> bool:
	_count += 1
	if not ok:
		_failures.append("teach rules: " + label)
	return ok


## Counted only when it fails (asked in a loop).
func _check_quiet(ok: bool, label: String) -> bool:
	if not ok:
		_failures.append("teach rules: " + label)
	return ok
